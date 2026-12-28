(* Copyright (c) 2016-2017 David Kaloper Meršinjak. All rights reserved.
   See LICENSE.md.

   Vendored into ococ (see ../VENDOR.md).  Local changes, all guarded
   by [Sys.os_type = "Win32"] so POSIX behavior is upstream-identical:
   console VT mode instead of termios, ANSI capability without TERM,
   and size polling instead of SIGWINCH. *)

open Notty

external c_winsize : Unix.file_descr -> int = "caml_notty_winsize" [@@noalloc]
external winch_number : unit -> int = "caml_notty_winch_number" [@@noalloc]
external c_console_setup : Unix.file_descr -> bool -> int
  = "caml_notty_console_setup" [@@noalloc]
external c_console_restore : unit -> unit
  = "caml_notty_console_restore" [@@noalloc]
external c_console_input_available : Unix.file_descr -> int
  = "caml_notty_console_input_available" [@@noalloc]

let is_win32 = Sys.os_type = "Win32"

let iter f = function Some x -> f x | _ -> ()
let value x = function Some a -> a | _ -> x

let winsize fd = match c_winsize fd with
  | 0  -> None
  | wh -> Some (wh lsr 16, wh lsr 1 land 0x7fff)

module Private = struct

  let once f = let v = lazy (f ()) in fun () -> Lazy.force v

  let cap_for_fd =
    let open Cap in
    match Sys.getenv "TERM" with
    | exception Not_found when is_win32 ->
        (* Windows consoles have no TERM but do speak ANSI once VT
           processing is enabled (setup_tcattr below). *)
        fun fd -> if Unix.isatty fd then ansi else dumb
    | exception Not_found -> fun _ -> dumb
    | (""|"dumb")         -> fun _ -> dumb
    | _                   -> fun fd -> if Unix.isatty fd then ansi else dumb

  let setup_tcattr ~nosig fd =
    if is_win32 then begin
      (* No termios: enable console VT input/output, echo/line input
         off (and processed input off when [nosig], the c_isig
         counterpart).  Revert restores the saved console modes. *)
      ignore (c_console_setup fd nosig);
      `Revert (once @@ fun _ -> c_console_restore ())
    end else
    let open Unix in try
      let tc = tcgetattr fd in
      let tc1 = { tc with c_icanon = false; c_echo = false } in
      tcsetattr fd TCSANOW
        ( if nosig then { tc1 with c_isig = false; c_ixon = false } else tc1 );
      `Revert (once @@ fun _ -> tcsetattr fd TCSANOW tc)
    with Unix_error (ENOTTY, _, _) -> `Revert ignore

  let set_winch_handler f =
    if is_win32 then
      (* No SIGWINCH on Windows: [Term.Winch.add] polls the console
         size itself, so there is no global handler to install. *)
      `Revert ignore
    else
    let signum = winch_number () in
    let old_hdl = Sys.(signal signum (Signal_handle (fun _ -> f ()))) in
    `Revert (once @@ fun () -> Sys.set_signal signum old_hdl)

  module Gen_output (O : sig
    type fd
    type k
    val def   : fd
    val to_fd : fd -> Unix.file_descr
    val write : fd -> Buffer.t -> k
  end) = struct

    let scratch = lazy (Buffer.create 4096)

    let output ?cap ?(fd = O.def) f =
      let cap = cap |> value (cap_for_fd (O.to_fd fd)) in
      let buf = Lazy.force scratch in
      Buffer.reset buf; f buf cap fd; O.write fd buf

    let output_image_size ?cap ?fd f =
      output ?cap ?fd @@ fun buf cap fd ->
        let size = winsize (O.to_fd fd) in
        let i = f (value (80, 24) size) in
        let dim = match size with
          | Some (w, _) -> I.(w, height i)
          | None        -> I.(width i, height i) in
        Render.to_buffer buf cap (0, 0) dim i

    let show_cursor ?cap ?fd x =
      output ?cap ?fd @@ fun buf cap _ -> Direct.show_cursor buf cap x

    let move_cursor ?cap ?fd x =
      output ?cap ?fd @@ fun buf cap _ -> Direct.move_cursor buf cap x

    let output_image ?cap ?fd i = output_image_size ?cap ?fd (fun _ -> i)

    let eol i = I.(i <-> void 0 1)
  end
end

open Private

module Term = struct

  module Winch = struct

    let h  = Hashtbl.create 3
    and id = ref 0

    let add fd f =
      let n = !id in
      set_winch_handler (fun () -> Hashtbl.iter (fun _ f -> f ()) h) |> ignore;
      Hashtbl.add h n (fun () -> winsize fd |> iter f); incr id;
      if is_win32 then begin
        (* Size polling in place of SIGWINCH: notify [f] whenever the
           console size changes, until the revert function runs.
           Note [Term.event] blocked in [Unix.read] only observes the
           resize on the next input byte; callers with their own poll
           loop (ococ's reader) see it via the callback flag. *)
        let alive = ref true in
        let last = ref (winsize fd) in
        ignore (Thread.create (fun () ->
          while !alive do
            Thread.delay 0.2;
            if !alive then begin
              let cur = winsize fd in
              if cur <> !last then begin
                last := cur;
                cur |> iter f
              end
            end
          done) ());
        `Revert (fun () -> alive := false; Hashtbl.remove h n)
      end else
        `Revert (fun () -> Hashtbl.remove h n)
  end

  module Input = struct

    type t = {
      fd      : Unix.file_descr
    ; flt     : Unescape.t
    ; ibuf    : bytes
    ; cleanup : unit -> unit
    }

    let bsize = 1024

    let create ~nosig fd =
      let flt  = Unescape.create ()
      and ibuf = Bytes.create bsize
      and `Revert cleanup = setup_tcattr ~nosig fd in
      { fd; flt; ibuf; cleanup }

    let rec event t =
      match Unescape.next t.flt with
      | #Unescape.event | `End as r -> r
      | `Await ->
          let n = Unix.read t.fd t.ibuf 0 bsize in
          Unescape.input t.flt t.ibuf 0 n; event t
  end

  type t = {
    output   : out_channel
  ; trm      : Tmachine.t
  ; buf      : Buffer.t
  ; input    : Input.t
  ; fds      : Unix.file_descr * Unix.file_descr
  ; unwinch  : (unit -> unit) Lazy.t
  ; mutable winched : bool
  }

  let write t =
    Buffer.clear t.buf;
    Tmachine.output t.trm t.buf;
    Buffer.output_buffer t.output t.buf; flush t.output

  let set_size t dim = Tmachine.set_size t.trm dim
  let refresh t      = Tmachine.refresh t.trm; write t
  let image t image  = Tmachine.image t.trm image; write t
  let cursor t curs  = Tmachine.cursor t.trm curs; write t
  let size t         = Tmachine.size t.trm

  let release t =
    if Tmachine.release t.trm then
      ( Lazy.force t.unwinch ();
        t.input.Input.cleanup ();
        write t )

  let create ?(dispose=true) ?(nosig=true) ?(mouse=true) ?(bpaste=true)
             ?(input=Unix.stdin) ?(output=Unix.stdout) () =
    let rec t = {
        output  = Unix.out_channel_of_descr output
      ; trm     = Tmachine.create ~mouse ~bpaste (cap_for_fd input)
      ; buf     = Buffer.create 4096
      ; input   = Input.create ~nosig input
      ; fds     = (input, output)
      ; winched = false
      ; unwinch = lazy (
          let `Revert f = Winch.add output @@ fun dim ->
            Buffer.reset t.buf; t.winched <- true; set_size t dim in f)
    } in
    winsize output |> iter (set_size t);
    (Lazy.force t.unwinch |> ignore) [@ocaml.warning "-5"];
    if dispose then at_exit (fun () -> release t);
    write t;
    t

  let rec event = function
    | t when Tmachine.dead t.trm -> `End
    | t when t.winched -> t.winched <- false; `Resize (size t)
    | t when is_win32 ->
        (* No SIGWINCH to interrupt a blocking read: poll console
           input readiness in slices so the Winch size-polling
           thread's resize is delivered without waiting for the
           next key.  POSIX keeps the blocking read below. *)
        if Unescape.pending t.input.Input.flt
           || c_console_input_available (fst t.fds) <> 0
        then Unix.(try Input.event t.input with Unix_error (EINTR, _, _) -> event t)
        else begin Thread.delay 0.05; event t end
    | t -> Unix.(try Input.event t.input with Unix_error (EINTR, _, _) -> event t)

  let pending t =
    not (Tmachine.dead t.trm) &&
    (t.winched || Unescape.pending t.input.Input.flt
     || (is_win32 && c_console_input_available (fst t.fds) <> 0))

  let fds t = t.fds
end

include Gen_output (struct
  type fd = out_channel and k = unit
  let def   = stdout
  and to_fd = Unix.descr_of_out_channel
  and write = Buffer.output_buffer
end)
