(* Terminal layer: inline viewport frame model, ANSI paint,
   notifications, clipboard, frame-rate limiting.
   Upstream: codex-rs/tui/src/tui.rs (inline viewport, not
   alternate screen by default), custom_terminal.rs,
   insert_history.rs (scrollback insertion above viewport),
   tui/frame_rate_limiter.rs (MIN_FRAME_INTERVAL),
   tui/alternate_screen.rs, notifications/{mod,bel,osc}.rs
   (OSC 9 / OSC 777 / BEL, tmux wrapping), clipboard_copy.rs
   (OSC52_MAX_RAW_BYTES=100_000, UNCONFIRMED_COPY_MESSAGE),
   terminal_palette.rs DEFAULT_COLOR_QUERY.
   ococ reuse: lib/mini.ml split-footer scrollback+footer is
   the same model (engine, wiring target); lib/tui_notty.ml
   vendored notty paints cells. This module transcribes the
   codex frame/sequence shapes as pure data for goldens.
   Depth pass: real tty IO (raw mode, winsize, SIGWINCH),
   input parsing (CSI/SS3/kitty/bracketed paste/focus).
   Remaining: image protocols (sixel/kitty graphics),
   terminal capability probing replies —
   terminal_capabilities/. *)

(* Escape sequences (crossterm shapes) *)
type alt_screen_mode = Alt_auto | Alt_always | Alt_never

(* determine_alt_screen_mode (lib.rs): --no-alt-screen
   always wins; Always/Never follow config; Auto uses
   the alternate screen unless the terminal probe
   prefers inline (native scrollback). *)
let determine_alt_screen_mode ~no_alt_screen mode
    ~prefer_inline_screen =
  if no_alt_screen then false
  else
    match mode with
    | Alt_always -> true
    | Alt_never -> false
    | Alt_auto -> not prefer_inline_screen

let enter_alternate_screen = "\x1b[?1049h"
let leave_alternate_screen = "\x1b[?1049l"
let enable_bracketed_paste = "\x1b[?2004h"
let disable_bracketed_paste = "\x1b[?2004l"
let enable_mouse_capture = "\x1b[?1000h\x1b[?1002h\x1b[?1003h\x1b[?1006h"
let disable_mouse_capture = "\x1b[?1006l\x1b[?1003l\x1b[?1002l\x1b[?1000l"
let hide_cursor = "\x1b[?25l"
let show_cursor = "\x1b[?25h"
let clear_line = "\r\x1b[2K"
let default_color_query = "\x1b]10;?\x1b\\\x1b]11;?\x1b\\"

let move_up n = if n <= 0 then "" else Printf.sprintf "\x1b[%dA" n
let move_down n = if n <= 0 then "" else Printf.sprintf "\x1b[%dB" n

(* Frame: committed scrollback lines are inserted above the
   inline viewport; viewport lines repaint in place. *)
type frame = {
  insert_lines : string list; (* new scrollback, ANSI-ready *)
  viewport_lines : string list;
  cursor_row : int; (* within viewport *)
  cursor_col : int;
}

(* Paint diff between previous viewport height and new frame:
   move to viewport top, clear+write each line, clear leftover
   lines, position cursor. Pure string builder. *)
let paint ~prev_viewport_height frame =
  let buf = Buffer.create 1024 in
  if prev_viewport_height > 1 then
    Buffer.add_string buf (move_up (prev_viewport_height - 1));
  Buffer.add_string buf "\r";
  List.iter
    (fun l ->
      Buffer.add_string buf "\x1b[2K";
      Buffer.add_string buf l;
      Buffer.add_string buf "\r\n")
    frame.insert_lines;
  let total = List.length frame.viewport_lines in
  List.iteri
    (fun i l ->
      Buffer.add_string buf "\x1b[2K";
      Buffer.add_string buf l;
      if i < total - 1 then Buffer.add_string buf "\r\n")
    frame.viewport_lines;
  let leftover = prev_viewport_height - total in
  if leftover > 0 then
    for _ = 1 to leftover do
      Buffer.add_string buf "\r\n\x1b[2K"
    done;
  (* cursor back up to cursor_row *)
  let from_bottom =
    max total prev_viewport_height - 1 - frame.cursor_row
  in
  if from_bottom > 0 then Buffer.add_string buf (move_up from_bottom);
  Buffer.add_string buf "\r";
  if frame.cursor_col > 0 then
    Buffer.add_string buf (Printf.sprintf "\x1b[%dC" frame.cursor_col);
  Buffer.contents buf

(* frame_rate_limiter.rs MIN_FRAME_INTERVAL =
   8_333_334ns (~120fps); ms model rounds to 8. *)
let min_frame_interval_ns = 8_333_334
let min_frame_interval_ms = 8

type frame_limiter = { last_draw_ms : int option }

let limiter = { last_draw_ms = None }

let should_draw lim ~now_ms =
  match lim.last_draw_ms with
  | None -> true
  | Some t -> now_ms - t >= min_frame_interval_ms

let mark_drawn _lim ~now_ms = { last_draw_ms = Some now_ms }

(* notifications: method selection + sequences *)
type notification_method = Auto | Osc9 | Osc777 | Bel

let bel_sequence = "\x07"

(* notifications/osc.rs PostNotification::write_ansi: control
   chars become spaces (never terminate/escape the OSC body);
   for OSC 777 an ASCII ';' would delimit fields, so it is
   widened to the fullwidth semicolon.  A body longer than
   max_body_bytes truncates at a char boundary leaving room
   for the ellipsis, which is appended. *)
let sanitize_notification_body ~osc777 ~max_body_bytes message =
  let buf = Buffer.create (String.length message) in
  List.iter
    (fun cp ->
      if osc777 && cp = Char.code ';' then
        Buffer.add_string buf "\xef\xbc\x9b" (* fullwidth ; *)
      else if cp < 0x20 || (cp >= 0x7F && cp < 0xA0) then
        Buffer.add_char buf ' '
      else Codex_fuzzy_match.encode_cp buf cp)
    (Codex_fuzzy_match.codepoints message);
  let body = Buffer.contents buf in
  if String.length body <= max_body_bytes then body
  else
    let budget = max 0 (max_body_bytes - 3) in
    let rec floor_boundary i =
      if i <= 0 then 0
      else if i >= String.length body then String.length body
      else if Char.code body.[i] land 0xC0 = 0x80 then
        floor_boundary (i - 1)
      else i
    in
    String.sub body 0 (floor_boundary budget)
    ^ "\xe2\x80\xa6" (* ellipsis *)

let osc9_sequence ?(max_body_bytes = max_int) message =
  "\x1b]9;"
  ^ sanitize_notification_body ~osc777:false ~max_body_bytes message
  ^ "\x07"

(* OSC 777 terminates with ST (ESC backslash), not BEL;
   upstream title is fixed "Codex" at the call site. *)
let osc777_sequence ?(max_body_bytes = max_int) ~title message =
  "\x1b]777;notify;" ^ title ^ ";"
  ^ sanitize_notification_body ~osc777:true ~max_body_bytes message
  ^ "\x1b\\"

(* tmux passthrough wrapping (notifications/osc.rs): DCS
   tmux; <esc doubled> ST *)
let wrap_tmux seq =
  let buf = Buffer.create (String.length seq + 16) in
  Buffer.add_string buf "\x1bPtmux;";
  String.iter
    (fun c ->
      if c = '\x1b' then Buffer.add_string buf "\x1b\x1b"
      else Buffer.add_char buf c)
    seq;
  Buffer.add_string buf "\x1b\\";
  Buffer.contents buf

(* Auto: OSC9 for terminals known to support it
   (Ghostty/iTerm2/Kitty/Warp/WezTerm, notifications
   mod.rs), BEL otherwise. *)
let auto_method () =
  let program =
    String.lowercase_ascii
      (Option.value (Sys.getenv_opt "TERM_PROGRAM") ~default:"")
  in
  let term =
    String.lowercase_ascii
      (Option.value (Sys.getenv_opt "TERM") ~default:"")
  in
  let contains hay needle =
    let n = String.length hay and m = String.length needle in
    let rec go i =
      i + m <= n && (String.sub hay i m = needle || go (i + 1))
    in
    go 0
  in
  if
    List.exists (contains program)
      [ "ghostty"; "iterm"; "kitty"; "warp"; "wezterm" ]
    || contains term "kitty" || contains term "wezterm"
    || contains term "ghostty"
  then Osc9
  else Bel

let notify_sequence ?in_tmux ?max_body_bytes method_ ~title message =
  let in_tmux =
    match in_tmux with
    | Some v -> v
    | None -> Sys.getenv_opt "TMUX" <> None
  in
  let method_ = match method_ with Auto -> auto_method () | m -> m in
  let seq =
    match method_ with
    | Bel -> bel_sequence
    | Osc9 | Auto -> osc9_sequence ?max_body_bytes message
    | Osc777 -> osc777_sequence ?max_body_bytes ~title message
  in
  if in_tmux && method_ <> Bel then wrap_tmux seq else seq

(* clipboard_copy.rs *)
let osc52_max_raw_bytes = 100_000

let unconfirmed_copy_message =
  "Try pasting. If the text isn\xe2\x80\x99t there, use /export to save the chat."

let base64_encode s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then
      let a = Char.code s.[i] in
      let b = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf (if i + 2 < n then alphabet.[c land 63] else '=');
      go (i + 3)
  in
  go 0;
  Buffer.contents buf

type copy_result = Copied_osc52 of string | Too_large of int

let osc52_copy text =
  let n = String.length text in
  if n > osc52_max_raw_bytes then Too_large n
  else Copied_osc52 ("\x1b]52;c;" ^ base64_encode text ^ "\x07")

(* --- depth pass: real tty IO + input parsing ---
   Upstream: tui.rs terminal lifecycle (raw mode,
   bracketed paste, mouse capture, kitty keyboard
   enhancement push/pop, focus tracking), crossterm event
   decoding. ococ reuse: lib/tui.ml raw loop shape
   (tcgetattr/tcsetattr field set), lib/tui_notty.ml
   vendored notty winsize at wiring; here winsize comes
   from `stty size` on the tty with COLUMNS/LINES fallback
   (lib/tui.ml terminal_size fallback order). *)

let enable_focus_tracking = "\x1b[?1004h"
let disable_focus_tracking = "\x1b[?1004l"
let push_kitty_keyboard = "\x1b[>7u"
let pop_kitty_keyboard = "\x1b[<u"
let query_kitty_keyboard = "\x1b[?u"
let query_device_attributes = "\x1b[c"
let cursor_position_query = "\x1b[6n"
let sync_output_begin = "\x1b[?2026h"
let sync_output_end = "\x1b[?2026l"

type tty = {
  fd_in : Unix.file_descr;
  fd_out : Unix.file_descr;
  original : Unix.terminal_io option;
}

let modify_other_keys_reset = "\x1b[>4;0m"
let disable_alternate_scroll = "\x1b[?1007l"
let enable_alternate_scroll = "\x1b[?1007h"

(* OSC 0 title (terminal_title.rs): spinner frame prefix
   while working, plain name when idle; sanitised by the
   caller (Codex_terminal_title_status). *)
let title_sequence title = "\x1b]0;" ^ title ^ "\x07"

(* OSC 7501 program status (terminal_program_status.rs):
   state=idle|working:app=codex, ST-terminated. *)
let program_status_sequence state =
  "\x1b]7501;state=" ^ state ^ ":app=codex\x1b\\"

let clear_program_status_sequence = "\x1b]7501;state=clear\x1b\\"

(* Enter raw mode + terminal modes in oracle byte order
   (raw startup capture, differential scan entry 47):
   bracketed paste, modify-other-keys reset, kitty push,
   focus, CPR + OSC 10/11 colour queries, kitty flags +
   DA queries; then, for the alternate screen, sync begin,
   hide cursor, 1049, modify-other-keys reset, kitty push,
   alternate-scroll off, mouse capture, hide cursor.
   Returns state for [restore]. Non-tty fds untouched. *)
let enter ?(alternate_screen = true) ?(mouse = true) fd_in fd_out =
  let original =
    if Unix.isatty fd_in then
      let orig = Unix.tcgetattr fd_in in
      Unix.tcsetattr fd_in Unix.TCSANOW
        { orig with
          Unix.c_icanon = false;
          c_echo = false;
          c_isig = false;
          c_ixon = false;
          c_icrnl = false;
          c_opost = false;
          c_vmin = 1;
          c_vtime = 0 };
      Some orig
    else None
  in
  (* Keyboard enhancement flags are the pinned
     keymap/terminal decision (iTerm/Ghostty/tmux
     suppress REPORT_EVENT_TYPES; disable env var
     suppresses the push entirely), wired live here. *)
  let enhancement_push =
    Codex_keymap_terminal_theme_statusline_wiring
    .keyboard_enhancement_push
      (Codex_keymap_terminal_theme_statusline_wiring
       .terminal_env ())
  in
  let buf = Buffer.create 256 in
  Buffer.add_string buf enable_bracketed_paste;
  Buffer.add_string buf modify_other_keys_reset;
  Option.iter (Buffer.add_string buf) enhancement_push;
  Buffer.add_string buf enable_focus_tracking;
  Buffer.add_string buf cursor_position_query;
  Buffer.add_string buf default_color_query;
  Buffer.add_string buf query_kitty_keyboard;
  Buffer.add_string buf query_device_attributes;
  if alternate_screen then (
    Buffer.add_string buf sync_output_begin;
    Buffer.add_string buf hide_cursor;
    Buffer.add_string buf enter_alternate_screen;
    Buffer.add_string buf modify_other_keys_reset;
    Option.iter (Buffer.add_string buf) enhancement_push;
    Buffer.add_string buf disable_alternate_scroll;
    if mouse then Buffer.add_string buf enable_mouse_capture;
    Buffer.add_string buf hide_cursor)
  else if mouse then Buffer.add_string buf enable_mouse_capture;
  ignore (Unix.write fd_out (Bytes.of_string (Buffer.contents buf)) 0
            (Buffer.length buf));
  { fd_in; fd_out; original }

(* Restore in reverse: clear title/program status, show
   cursor, leave alternate screen, mouse off, kitty pop,
   focus/paste off, then termios. First-error precedence
   upstream; here best-effort so a dead tty cannot mask
   the original exit path (panic restore, entry 46). *)
let restore ?(alternate_screen = true) tty =
  let buf = Buffer.create 256 in
  Buffer.add_string buf (title_sequence "");
  Buffer.add_string buf clear_program_status_sequence;
  Buffer.add_string buf show_cursor;
  if alternate_screen then Buffer.add_string buf leave_alternate_screen;
  Buffer.add_string buf disable_mouse_capture;
  Buffer.add_string buf disable_alternate_scroll;
  Buffer.add_string buf "\x1b[?1015l";
  Buffer.add_string buf
    Codex_keymap_terminal_theme_statusline_wiring
    .keyboard_enhancement_reset;
  Buffer.add_string buf disable_focus_tracking;
  Buffer.add_string buf disable_bracketed_paste;
  (try
     ignore
       (Unix.write tty.fd_out (Bytes.of_string (Buffer.contents buf)) 0
          (Buffer.length buf))
   with Unix.Unix_error _ -> ());
  match tty.original with
  | Some orig -> (
      try Unix.tcsetattr tty.fd_in Unix.TCSANOW orig
      with Unix.Unix_error _ -> ())
  | None -> ()

let write_all fd s =
  let b = Bytes.of_string s in
  let rec go off =
    if off < Bytes.length b then
      go (off + Unix.write fd b off (Bytes.length b - off))
  in
  go 0

(* Live winsize: `stty size` with the tty as stdin (rows
   cols), else COLUMNS/LINES, else 80x24. The fd must be
   stty's stdin; inheriting the process stdin measures the
   wrong terminal when stdin is redirected. *)
let terminal_size fd =
  let from_stty () =
    try
      if not (Unix.isatty fd) then None
      else
        let rd, wr = Unix.pipe () in
        let pid =
          Unix.create_process "stty" [| "stty"; "size" |] fd wr
            Unix.stderr
        in
        Unix.close wr;
        let ic = Unix.in_channel_of_descr rd in
        let line = try input_line ic with End_of_file -> "" in
        close_in ic;
        ignore (Unix.waitpid [] pid);
        match String.split_on_char ' ' (String.trim line) with
        | [ rows; cols ] ->
            let r = int_of_string rows and c = int_of_string cols in
            if r > 0 && c > 0 then Some (c, r) else None
        | _ -> None
    with _ -> None
  in
  let env_int name fallback =
    match Sys.getenv_opt name with
    | Some v -> (try int_of_string v with _ -> fallback)
    | None -> fallback
  in
  match from_stty () with
  | Some size -> size
  | None -> (env_int "COLUMNS" 80, env_int "LINES" 24)

(* SIGWINCH: handler flips a flag the event loop polls
   (crossterm Resize event upstream). *)
let resize_pending = ref false

let sigwinch = 28 (* Linux; Sys has no sigwinch in 4.14 *)

let install_resize_handler () =
  Sys.set_signal sigwinch
    (Sys.Signal_handle (fun _ -> resize_pending := true))

let take_resize () =
  if !resize_pending then (
    resize_pending := false;
    true)
  else false

(* --- input event parsing (crossterm shapes) --- *)
type input_event =
  | Key of Codex_key.event
  | Paste of string (* bracketed paste body *)
  | Resize
  | Focus_gained
  | Focus_lost
  | Mouse of string (* raw SGR sequence, decoded at wiring *)
  | Unknown of string

let mods_of_param p =
  (* xterm modifier param: 1 + shift(1) alt(2) ctrl(4) super(8) *)
  let m = max 0 (p - 1) in
  { Codex_key.ctrl = m land 4 <> 0;
    alt = m land 2 <> 0;
    shift = m land 1 <> 0;
    super_ = m land 8 <> 0 }

let key code modifiers : input_event =
  Key { Codex_key.code; modifiers }

(* Parse one event from the head of [s]; returns
   (event, bytes consumed) or None when [s] is an
   incomplete sequence and more bytes are needed. *)
let parse_input s =
  let n = String.length s in
  if n = 0 then None
  else
    let open Codex_key in
    match s.[0] with
    | '\r' | '\n' -> Some (key Enter no_mods, 1)
    | '\t' -> Some (key Tab no_mods, 1)
    | '\x7f' | '\x08' -> Some (key Backspace no_mods, 1)
    | c when Char.code c >= 1 && Char.code c <= 26 && c <> '\t' ->
        (* ctrl-a..ctrl-z (ctrl-i = tab, ctrl-m = enter above) *)
        Some
          ( key
              (Char (Char.chr (Char.code c + Char.code 'a' - 1)))
              ctrl,
            1 )
    | '\x1b' ->
        if n = 1 then None (* maybe Esc, maybe sequence: wait *)
        else if
          s.[1] = ']' || s.[1] = 'P' || s.[1] = 'X' || s.[1] = '^'
          || s.[1] = '_'
        then
          (* OSC/DCS/SOS/PM/APC string sequence: terminal
             replies to our OSC 10/11 colour queries land
             here and must be skipped whole, not decoded
             as Alt+']' keystrokes into the composer.
             Terminators: BEL (OSC only) or ST (ESC \). *)
          let rec scan i =
            if i >= n then None
            else if s.[1] = ']' && s.[i] = '\x07' then Some (i + 1)
            else if s.[i] = '\x1b' then
              if i + 1 >= n then None
              else if s.[i + 1] = '\\' then Some (i + 2)
              else scan (i + 1)
            else scan (i + 1)
          in
          (match scan 2 with
           | None -> None
           | Some consumed ->
               Some (Unknown (String.sub s 0 consumed), consumed))
        else if s.[1] = '[' then (
          (* CSI: params/intermediates until final byte 0x40-0x7e *)
          let rec scan i =
            if i >= n then None
            else
              let c = Char.code s.[i] in
              if c >= 0x40 && c <= 0x7e then Some i else scan (i + 1)
          in
          match scan 2 with
          | None -> None
          | Some final ->
              let params = String.sub s 2 (final - 2) in
              let consumed = final + 1 in
              let nums =
                String.split_on_char ';' params
                |> List.map (fun p ->
                       (* kitty sub-params ride after ':'
                          (event type, shifted codepoint);
                          the head value is the parameter *)
                       let head =
                         match String.index_opt p ':' with
                         | Some i -> String.sub p 0 i
                         | None -> p
                       in
                       if head = "" then 0
                       else
                         try int_of_string (String.trim head)
                         with _ -> 0)
              in
              (* kitty event type: second sub-param of the
                 modifier parameter, 3 = key release *)
              let kitty_release =
                match String.split_on_char ';' params with
                | _ :: mods :: _ -> (
                    match String.split_on_char ':' mods with
                    | _ :: "3" :: _ -> true
                    | _ -> false)
                | _ -> false
              in
              let nth i d =
                match List.nth_opt nums i with Some v -> v | None -> d
              in
              let ev =
                match s.[final] with
                | 'A' -> key Up (mods_of_param (nth 1 1))
                | 'B' -> key Down (mods_of_param (nth 1 1))
                | 'C' -> key Right (mods_of_param (nth 1 1))
                | 'D' -> key Left (mods_of_param (nth 1 1))
                | 'H' -> key Home (mods_of_param (nth 1 1))
                | 'F' -> key End (mods_of_param (nth 1 1))
                | 'Z' -> key Back_tab shift
                | 'I' -> Focus_gained
                | 'O' -> Focus_lost
                | 'M' | 'm' when String.length params > 0
                                   && params.[0] = '<' ->
                    Mouse (String.sub s 0 consumed)
                | '~' -> (
                    match nth 0 0 with
                    | 1 | 7 -> key Home (mods_of_param (nth 1 1))
                    | 2 -> key Insert (mods_of_param (nth 1 1))
                    | 3 -> key Delete (mods_of_param (nth 1 1))
                    | 4 | 8 -> key End (mods_of_param (nth 1 1))
                    | 5 -> key Page_up (mods_of_param (nth 1 1))
                    | 6 -> key Page_down (mods_of_param (nth 1 1))
                    | 11 -> key (F 1) (mods_of_param (nth 1 1))
                    | 12 -> key (F 2) (mods_of_param (nth 1 1))
                    | 13 -> key (F 3) (mods_of_param (nth 1 1))
                    | 14 -> key (F 4) (mods_of_param (nth 1 1))
                    | 15 -> key (F 5) (mods_of_param (nth 1 1))
                    | 17 -> key (F 6) (mods_of_param (nth 1 1))
                    | 18 -> key (F 7) (mods_of_param (nth 1 1))
                    | 19 -> key (F 8) (mods_of_param (nth 1 1))
                    | 20 -> key (F 9) (mods_of_param (nth 1 1))
                    | 21 -> key (F 10) (mods_of_param (nth 1 1))
                    | 23 -> key (F 11) (mods_of_param (nth 1 1))
                    | 24 -> key (F 12) (mods_of_param (nth 1 1))
                    | 200 ->
                        (* bracketed paste start: body is read
                           by [read_event], here report marker *)
                        Unknown "paste-start"
                    | _ -> Unknown (String.sub s 0 consumed))
                | 'u' ->
                    (* kitty keyboard: CSI codepoint;mods u.
                       Release events (push flags 7 asks for
                       them) are not key presses: drop, or
                       every key would fire twice. *)
                    let cp = nth 0 0 in
                    let mods = mods_of_param (nth 1 1) in
                    if kitty_release then
                      Unknown (String.sub s 0 consumed)
                    else if cp = 27 then key Esc mods
                    else if cp = 13 then key Enter mods
                    else if cp = 9 then key Tab mods
                    else if cp = 127 then key Backspace mods
                    else if cp >= 32 && cp < 127 then
                      key (Char (Char.chr cp)) mods
                    else Unknown (String.sub s 0 consumed)
                | _ -> Unknown (String.sub s 0 consumed)
              in
              Some (ev, consumed))
        else if s.[1] = 'O' then
          if n < 3 then None
          else
            let ev =
              match s.[2] with
              | 'A' -> key Up no_mods
              | 'B' -> key Down no_mods
              | 'C' -> key Right no_mods
              | 'D' -> key Left no_mods
              | 'H' -> key Home no_mods
              | 'F' -> key End no_mods
              | 'P' -> key (F 1) no_mods
              | 'Q' -> key (F 2) no_mods
              | 'R' -> key (F 3) no_mods
              | 'S' -> key (F 4) no_mods
              | _ -> Unknown (String.sub s 0 3)
            in
            Some (ev, 3)
        else if s.[1] = '\x1b' then Some (key Esc no_mods, 1)
        else
          (* Alt+char *)
          let len = Codex_textarea.char_len_at s 1 in
          if 1 + len > n then None
          else if len = 1 then Some (key (Char s.[1]) alt, 2)
          else Some (key (Text (String.sub s 1 len)) alt, 1 + len)
    | c ->
        let len = Codex_textarea.char_len_at s 0 in
        if len > n then None
        else if len = 1 then
          Some
            ( key (Char c)
                (if c >= 'A' && c <= 'Z' then shift else no_mods),
              1 )
        else Some (key (Text (String.sub s 0 len)) no_mods, len)

let paste_start = "\x1b[200~"
let paste_end = "\x1b[201~"

(* Buffered input reader. One read(2) routinely carries a
   whole typing/paste burst or several escape sequences;
   bytes past the first event stay in [pending] for the
   next call instead of being dropped (the previous
   one-shot read_event discarded them, losing typed text
   whenever the terminal coalesced input). *)
type reader = {
  fd : Unix.file_descr;
  mutable pending : string;
  mutable eof : bool;
}

let create_reader fd = { fd; pending = ""; eof = false }

let find_substring s needle =
  let n = String.length s and m = String.length needle in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = needle then Some i
    else go (i + 1)
  in
  go 0

(* Try to take one complete event out of [pending] without
   IO. [flush_lone_esc] is set once the caller has waited
   and no continuation byte arrived. *)
let take_pending reader ~flush_lone_esc =
  let s = reader.pending in
  if s = "" then None
  else if
    String.length s >= String.length paste_start
    && String.sub s 0 (String.length paste_start) = paste_start
  then
    match find_substring s paste_end with
    | Some idx ->
        let body_start = String.length paste_start in
        reader.pending <-
          String.sub s
            (idx + String.length paste_end)
            (String.length s - idx - String.length paste_end);
        Some (Paste (String.sub s body_start (idx - body_start)))
    | None ->
        if reader.eof then (
          reader.pending <- "";
          Some (Paste s))
        else None
  else
    match parse_input s with
    | Some (ev, consumed) ->
        reader.pending <-
          String.sub s consumed (String.length s - consumed);
        Some ev
    | None ->
        if s = "\x1b" && flush_lone_esc then (
          reader.pending <- "";
          Some (Key (Codex_key.plain Codex_key.Esc)))
        else if reader.eof then (
          reader.pending <- "";
          Some (Unknown s))
        else None

(* Read one event, waiting at most [timeout_ms] for the
   first byte (None on timeout, so the loop can tick the
   spinner / notice resize). Once bytes are flowing, a
   short grace poll assembles split escape sequences and
   decides lone-Esc. EOF synthesises Ctrl-D once, then
   keeps returning it so the loop exits through its
   normal quit path instead of spinning. *)
let read_event_timeout reader ~timeout_ms =
  if take_resize () then Some Resize
  else
    match take_pending reader ~flush_lone_esc:false with
    | Some ev -> Some ev
    | None ->
        if reader.eof then
          Some (Key (Codex_key.with_ctrl (Char 'd')))
        else
          let chunk = Bytes.create 4096 in
          let fill wait_s =
            match
              (try Unix.select [ reader.fd ] [] [] wait_s
               with Unix.Unix_error (Unix.EINTR, _, _) -> ([], [], []))
            with
            | [], _, _ -> false
            | _ -> (
                match
                  try Unix.read reader.fd chunk 0 (Bytes.length chunk)
                  with Unix.Unix_error (Unix.EINTR, _, _) -> -1
                with
                | 0 ->
                    reader.eof <- true;
                    true
                | got when got > 0 ->
                    reader.pending <-
                      reader.pending ^ Bytes.sub_string chunk 0 got;
                    true
                | _ -> false)
          in
          if not (fill (float_of_int timeout_ms /. 1000.0)) then
            if take_resize () then Some Resize else None
          else
            let rec assemble () =
              match take_pending reader ~flush_lone_esc:false with
              | Some ev -> Some ev
              | None ->
                  if reader.eof then
                    match take_pending reader ~flush_lone_esc:true with
                    | Some ev -> Some ev
                    | None ->
                        Some (Key (Codex_key.with_ctrl (Char 'd')))
                  else if fill 0.05 then assemble ()
                  else take_pending reader ~flush_lone_esc:true
            in
            assemble ()

(* Blocking compat wrapper (one reader per fd, kept in a
   table so pending bytes survive across calls). *)
let readers : (Unix.file_descr, reader) Hashtbl.t = Hashtbl.create 4

let read_event fd =
  let reader =
    match Hashtbl.find_opt readers fd with
    | Some r -> r
    | None ->
        let r = create_reader fd in
        Hashtbl.replace readers fd r;
        r
  in
  let rec go () =
    match read_event_timeout reader ~timeout_ms:250 with
    | Some ev -> ev
    | None -> go ()
  in
  go ()

(* SGR mouse decode (ESC [< b;x;y M/m): button code, 1-based
   column/row, press vs release. Wheel buttons 64/65. *)
type mouse_event = {
  button : int;
  column : int;
  row : int;
  pressed : bool;
}

let decode_mouse raw =
  let n = String.length raw in
  if n < 6 || String.sub raw 0 3 <> "\x1b[<" then None
  else
    let pressed = raw.[n - 1] = 'M' in
    let body = String.sub raw 3 (n - 4) in
    match
      List.map int_of_string_opt (String.split_on_char ';' body)
    with
    | [ Some button; Some column; Some row ] ->
        Some { button; column; row; pressed }
    | _ -> None

let mouse_wheel_delta m =
  if not m.pressed then 0
  else if m.button land 64 <> 0 then
    if m.button land 1 <> 0 then 1 else -1
  else 0
