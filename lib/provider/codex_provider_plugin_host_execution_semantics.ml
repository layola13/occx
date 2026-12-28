(* Completeness deepening round 49 (2026-12-25): plugin-host
   bounded IPC / process lifetime execution本体, semantic 1:1
   at 52baeae.  Transcribes plugin-host/src whole — lib.rs
   (helper argument, READY banner, MAX_INSTANCES), framing.rs
   (little-endian u32 length-delimited codec, 1 MiB max frame,
   executed encode/decode over partial buffers), protocol.rs
   (packet envelope, host/runtime messages deny-unknown-fields
   camelCase tags, returnMode, snake_case error codes, script
   error redacted Debug, size/pending/in-flight limits and the
   const assert), process.rs (spawn ladder: absolute gate,
   canonicalize, background command, process group, env_clear,
   parent cwd, piped stdio, kill_on_drop, pre-spawn cancel,
   stderr tail drain 16 KiB executed over chunks, backpressure
   boundary 1, READY handshake exact match, biased cancel,
   handshake failure closes then reports, close idempotent
   group-terminate/reap/stderr-join, drop terminate+abort,
   PluginExit redacted Debug, error Display/source shapes).
   Process/pipe primitives are host callbacks with the same
   ordering.  Overlap registered only: JSON from Codex_json;
   nothing replaced.  ococ overlap unchanged. *)

module J = Codex_json

let registry =
  [
    "lib helper argument codex ui plugin process";
    "lib ready banner codex ui plugin process slash 3";
    "lib max instances 32";
    "framing max frame one mib";
    "framing codec little endian length field four";
    "framing encode u32 le prefix payload";
    "framing decode partial header waits";
    "framing decode partial payload waits";
    "framing decode oversized frame rejected";
    "framing decode multiple frames one buffer";
    "framing decode empty frame allowed";
    "protocol max source 128 kib";
    "protocol max result 64 kib";
    "protocol max method 1024";
    "protocol max pending promises 1024";
    "protocol max in flight turns 8";
    "protocol max script error bytes 16 kib";
    "protocol const assert source escaping fits frame";
    "protocol packet instance plus message envelope";
    "protocol packet deny unknown fields";
    "protocol host initialize source camel tag";
    "protocol host dispatch id export return mode";
    "protocol host close tag only";
    "protocol runtime initialized tag only";
    "protocol runtime pending id";
    "protocol runtime reply id value";
    "protocol runtime error code script error nullable";
    "protocol runtime closed tag only";
    "protocol messages deny unknown fields";
    "protocol return mode sync maybe async camel";
    "protocol error codes six snake case";
    "protocol script error message line column truncated";
    "protocol script error debug redacted";
    "process stderr tail bytes 16 kib";
    "process exit debug omits raw stderr tail length only";
    "process error launch display is io error";
    "process error handshake display source plus status";
    "process error handshake group cleanup failure suffix";
    "process error handshake close failure wording";
    "process error source launch and handshake inner";
    "process spawn relative program invalid input wording";
    "process spawn canonicalize failure is launch";
    "process spawn background command process group zero";
    "process spawn helper arg env clear parent cwd";
    "process spawn invalid helper path no parent";
    "process spawn stdio all piped kill on drop";
    "process spawn canceled before spawn interrupted wording";
    "process spawn missing stdin stdout stderr wording";
    "process spawn stderr drain from startup chunk 4096";
    "process stderr tail keeps last 16 kib overflow drain";
    "process stderr read error kind retained tail kept";
    "process input backpressure boundary one frame";
    "process handshake first frame must equal ready";
    "process handshake eof unexpected eof";
    "process handshake invalid data wording";
    "process handshake cancel biased wins ready";
    "process handshake failure closes before reporting";
    "process pipes borrow input sink output stream";
    "process close cached exit returned same report";
    "process close terminate group then kill reap wait";
    "process close group error retained status kept";
    "process close kill or wait error propagates no cache";
    "process close missing stderr capture wording";
    "process close stderr join panic other empty tail";
    "process close canceled retry may lose group error";
    "process drop terminates group aborts stderr";
    "process windows job object without breakaway terminate";
  ]

let registry_count = List.length registry

(* ---------- lib.rs ---------- *)

let helper_argument = "--codex-ui-plugin-process"
let ready = "codex-ui-plugin-process/3"
let max_instances = 32

(* ---------- framing.rs ---------- *)

let max_frame = 1024 * 1024
let length_field_length = 4
let length_field_little_endian = true

let frame_encode payload =
  let n = String.length payload in
  let buf = Buffer.create (4 + n) in
  for i = 0 to 3 do
    Buffer.add_char buf (Char.chr ((n lsr (8 * i)) land 0xff))
  done;
  Buffer.add_string buf payload;
  Buffer.contents buf

type frame_decode =
  | Frame of string * string (* payload, remaining buffer *)
  | Need_more
  | Frame_too_large of int

(* LengthDelimitedCodec decode: wait for the full 4-byte header,
   reject lengths over max_frame_length, wait for the payload. *)
let frame_decode buffer =
  let n = String.length buffer in
  if n < 4 then Need_more
  else
    let len =
      Char.code buffer.[0]
      lor (Char.code buffer.[1] lsl 8)
      lor (Char.code buffer.[2] lsl 16)
      lor (Char.code buffer.[3] lsl 24)
    in
    if len > max_frame then Frame_too_large len
    else if n < 4 + len then Need_more
    else
      Frame
        ( String.sub buffer 4 len,
          String.sub buffer (4 + len) (n - 4 - len) )

let frame_decode_all buffer =
  let rec go buf acc =
    match frame_decode buf with
    | Frame (payload, rest) -> go rest (payload :: acc)
    | Need_more -> Ok (List.rev acc, buf)
    | Frame_too_large len -> Error len
  in
  go buffer []

(* ---------- protocol.rs ---------- *)

let max_source = 128 * 1024
let max_result = 64 * 1024
let max_method = 1024
let max_pending_promises = 1024
let max_in_flight_turns = 8
let max_script_error_bytes = 16 * 1024

(* const _: () = assert!(MAX_SOURCE * 6 + 1024 <= MAX_FRAME) *)
let source_escape_assert_holds = max_source * 6 + 1024 <= max_frame

type return_mode = Sync | Maybe_async

let return_mode_wire = function
  | Sync -> "sync"
  | Maybe_async -> "maybeAsync"

let return_mode_of_wire = function
  | "sync" -> Some Sync
  | "maybeAsync" -> Some Maybe_async
  | _ -> None

type error_code =
  | Invalid_program
  | Invalid_result
  | Execution_failed
  | Execution_timed_out
  | Quota_exceeded
  | Instance_closed

let error_code_wire = function
  | Invalid_program -> "invalid_program"
  | Invalid_result -> "invalid_result"
  | Execution_failed -> "execution_failed"
  | Execution_timed_out -> "execution_timed_out"
  | Quota_exceeded -> "quota_exceeded"
  | Instance_closed -> "instance_closed"

let error_code_of_wire = function
  | "invalid_program" -> Some Invalid_program
  | "invalid_result" -> Some Invalid_result
  | "execution_failed" -> Some Execution_failed
  | "execution_timed_out" -> Some Execution_timed_out
  | "quota_exceeded" -> Some Quota_exceeded
  | "instance_closed" -> Some Instance_closed
  | _ -> None

type script_error = {
  se_message : string;
  se_line : int option;
  se_column : int option;
  se_truncated : bool;
}

(* Debug is deliberately redacted: raw script text never logs. *)
let script_error_debug _ = "PluginScriptError([redacted])"

let opt_int = function None -> J.null | Some i -> J.int i

let script_error_json e =
  J.obj
    [ ("message", J.str e.se_message);
      ("line", opt_int e.se_line);
      ("column", opt_int e.se_column);
      ("truncated", J.bool e.se_truncated) ]

type host_message =
  | Initialize of string
  | Dispatch of { id : int; export : string; return_mode : return_mode }
  | Close

type runtime_message =
  | Initialized
  | Pending of int
  | Reply of { id : int; value : string }
  | Error_msg of { code : error_code; script_error : script_error option }
  | Closed

let host_message_json = function
  | Initialize source ->
      J.obj [ ("type", J.str "initialize"); ("source", J.str source) ]
  | Dispatch { id; export; return_mode } ->
      J.obj
        [ ("type", J.str "dispatch");
          ("id", J.int id);
          ("export", J.str export);
          ("returnMode", J.str (return_mode_wire return_mode)) ]
  | Close -> J.obj [ ("type", J.str "close") ]

let runtime_message_json = function
  | Initialized -> J.obj [ ("type", J.str "initialized") ]
  | Pending id ->
      J.obj [ ("type", J.str "pending"); ("id", J.int id) ]
  | Reply { id; value } ->
      J.obj
        [ ("type", J.str "reply"); ("id", J.int id);
          ("value", J.str value) ]
  | Error_msg { code; script_error } ->
      J.obj
        [ ("type", J.str "error");
          ("code", J.str (error_code_wire code));
          ( "scriptError",
            match script_error with
            | None -> J.null
            | Some e -> script_error_json e ) ]
  | Closed -> J.obj [ ("type", J.str "closed") ]

let packet_json ~instance message_json =
  J.obj [ ("instance", J.int instance); ("message", message_json) ]

(* deny_unknown_fields + tagged enum decode.  Returns None on
   any unknown field, missing field, wrong type, unknown tag. *)
let fields_exact json allowed =
  match json with
  | J.Obj fields ->
      List.for_all (fun (k, _) -> List.mem k allowed) fields
      && List.length fields = List.length allowed
  | _ -> false

let host_message_of_json json =
  match J.get_string "type" json with
  | Some "initialize" when fields_exact json [ "type"; "source" ] ->
      Option.map (fun s -> Initialize s) (J.get_string "source" json)
  | Some "dispatch"
    when fields_exact json [ "type"; "id"; "export"; "returnMode" ] ->
      (match
         ( J.get_int "id" json,
           J.get_string "export" json,
           Option.bind (J.get_string "returnMode" json)
             return_mode_of_wire )
       with
       | Some id, Some export, Some return_mode ->
           Some (Dispatch { id; export; return_mode })
       | _ -> None)
  | Some "close" when fields_exact json [ "type" ] -> Some Close
  | _ -> None

let script_error_of_json json =
  if not (fields_exact json [ "message"; "line"; "column"; "truncated" ])
  then None
  else
    match
      ( J.get_string "message" json,
        J.get "line" json,
        J.get "column" json,
        J.get_bool "truncated" json )
    with
    | Some se_message, Some line, Some column, Some se_truncated ->
        let opt = function
          | J.Null -> Some None
          | J.Num _ as n -> (
              match J.as_string n with
              | _ -> (
                  match n with
                  | J.Num s -> (
                      match int_of_string_opt s with
                      | Some i -> Some (Some i)
                      | None -> None)
                  | _ -> None))
          | _ -> None
        in
        (match (opt line, opt column) with
         | Some se_line, Some se_column ->
             Some { se_message; se_line; se_column; se_truncated }
         | _ -> None)
    | _ -> None

let runtime_message_of_json json =
  match J.get_string "type" json with
  | Some "initialized" when fields_exact json [ "type" ] ->
      Some Initialized
  | Some "pending" when fields_exact json [ "type"; "id" ] ->
      Option.map (fun id -> Pending id) (J.get_int "id" json)
  | Some "reply" when fields_exact json [ "type"; "id"; "value" ] ->
      (match (J.get_int "id" json, J.get_string "value" json) with
       | Some id, Some value -> Some (Reply { id; value })
       | _ -> None)
  | Some "error"
    when fields_exact json [ "type"; "code"; "scriptError" ] ->
      (match
         ( Option.bind (J.get_string "code" json) error_code_of_wire,
           J.get "scriptError" json )
       with
       | Some code, Some J.Null ->
           Some (Error_msg { code; script_error = None })
       | Some code, Some se -> (
           match script_error_of_json se with
           | Some script_error ->
               Some (Error_msg { code; script_error = Some script_error })
           | None -> None)
       | _ -> None)
  | Some "closed" when fields_exact json [ "type" ] -> Some Closed
  | _ -> None

let packet_of_json json =
  if not (fields_exact json [ "instance"; "message" ]) then None
  else
    match (J.get_int "instance" json, J.get "message" json) with
    | Some instance, Some message -> Some (instance, message)
    | _ -> None

(* ---------- process.rs ---------- *)

let stderr_tail_bytes = 16 * 1024
let stderr_read_chunk = 4096
let input_backpressure_boundary = 1

type plugin_exit = {
  status : string;
  group_termination_error : string option;
  stderr_tail : string;
  stderr_read_error : string option;
}

(* Debug carries the tail length only, never raw stderr. *)
let plugin_exit_debug e =
  Printf.sprintf
    "PluginExit { status: %s, group_termination_error: %s, \
     stderr_tail_bytes: %d, stderr_read_error: %s }"
    e.status
    (match e.group_termination_error with
     | None -> "None"
     | Some err -> Printf.sprintf "Some(%s)" err)
    (String.length e.stderr_tail)
    (match e.stderr_read_error with
     | None -> "None"
     | Some kind -> Printf.sprintf "Some(%s)" kind)

type plugin_process_error =
  | Launch of string
  | Handshake of { source : string; close_result : (plugin_exit, string) result }

let plugin_process_error_display = function
  | Launch error -> error
  | Handshake { source; close_result = Ok exit } ->
      let base = Printf.sprintf "%s (%s)" source exit.status in
      (match exit.group_termination_error with
       | Some error ->
           Printf.sprintf "%s; process-group cleanup failed: %s" base
             error
       | None -> base)
  | Handshake { source; close_result = Error error } ->
      Printf.sprintf "%s; process cleanup failed: %s" source error

let plugin_process_error_source = function
  | Launch error -> error
  | Handshake { source; _ } -> source

(* Stderr drain executed over supplied chunks: keep at most the
   last 16 KiB, overflow drained from the front per chunk; a
   read error returns the tail so far with its kind. *)
let stderr_tail_of_chunks chunks =
  let tail = ref "" in
  let rec go = function
    | [] -> (!tail, None)
    | Error kind :: _ -> (!tail, Some kind)
    | Ok chunk :: rest ->
        let combined = !tail ^ chunk in
        let overflow =
          max 0 (String.length combined - stderr_tail_bytes)
        in
        tail :=
          String.sub combined overflow
            (String.length combined - overflow);
        go rest
  in
  go chunks

type spawn_plan = {
  program : string;
  args : string list;
  env_clear : bool;
  current_dir : string;
  process_group_zero : bool;
  kill_on_drop : bool;
  stdin_piped : bool;
  stdout_piped : bool;
  stderr_piped : bool;
}

let is_absolute_path p =
  String.length p > 0 && (p.[0] = '/' || p.[0] = '\\')
  || (String.length p >= 3
      && p.[1] = ':'
      && (p.[2] = '/' || p.[2] = '\\'))

let parent_dir p =
  match String.rindex_opt p '/' with
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub p 0 i)
  | None -> None

(* Spawn ladder up to the plan: absolute gate, canonicalize via
   callback, parent cwd, pre-spawn cancellation. *)
let spawn_plan ~canonicalize ~canceled program =
  if not (is_absolute_path program) then
    Error (Launch "plugin helper must be absolute")
  else
    match canonicalize program with
    | Error e -> Error (Launch e)
    | Ok program -> (
        match parent_dir program with
        | None -> Error (Launch "invalid helper path")
        | Some current_dir ->
            if canceled then
              Error (Launch "plugin startup canceled")
            else
              Ok
                { program;
                  args = [ helper_argument ];
                  env_clear = true;
                  current_dir;
                  process_group_zero = true;
                  kill_on_drop = true;
                  stdin_piped = true;
                  stdout_piped = true;
                  stderr_piped = true })

let missing_pipe_error = function
  | "stdin" -> "missing helper stdin"
  | "stdout" -> "missing helper stdout"
  | _ -> "missing helper stderr"

type handshake_outcome =
  | Ready_ok
  | Handshake_failed of string

(* First frame must be exactly READY; EOF is UnexpectedEof,
   anything else InvalidData.  Biased select: cancellation is
   polled first and wins over a simultaneously-ready frame. *)
let handshake ~canceled first_frame =
  if canceled then Handshake_failed "plugin startup canceled"
  else
    match first_frame with
    | None -> Handshake_failed "failed to fill whole buffer"
    | Some bytes when bytes = ready -> Ready_ok
    | Some _ -> Handshake_failed "invalid plugin handshake"

(* Handshake failure closes the process before reporting, and
   the close outcome rides inside the error. *)
let handshake_error ~close source =
  Handshake { source; close_result = close () }

type close_state = {
  cached_exit : plugin_exit option;
  stderr_capture_present : bool;
}

(* Close executed over callbacks in upstream order: cached
   report short-circuits; terminate group (error retained),
   kill+wait (errors propagate, nothing cached), join stderr
   (panic -> empty tail + Other), cache and return. *)
let close_process ~terminate_group ~kill_and_wait ~join_stderr state =
  match state.cached_exit with
  | Some exit -> Ok (exit, state)
  | None -> (
      let group_termination_error =
        match terminate_group () with Ok () -> None | Error e -> Some e
      in
      match kill_and_wait () with
      | Error e -> Error e
      | Ok status ->
          if not state.stderr_capture_present then
            Error "missing stderr capture"
          else
            let stderr_tail, stderr_read_error =
              match join_stderr () with
              | Ok pair -> pair
              | Error _ -> ("", Some "Other")
            in
            let exit =
              { status;
                group_termination_error;
                stderr_tail;
                stderr_read_error }
            in
            Ok
              ( exit,
                { cached_exit = Some exit;
                  stderr_capture_present = false } ))

(* Drop: terminate the group (result ignored), abort stderr. *)
let drop_process ~terminate_group ~abort_stderr ~stderr_present () =
  let _ = terminate_group () in
  if stderr_present then abort_stderr ()

let production_agrees () =
  frame_decode (frame_encode ready) = Frame (ready, "")
  && frame_decode "\x05\x00" = Need_more
  && frame_decode (frame_encode "abc" ^ frame_encode "de")
     = Frame ("abc", frame_encode "de")
  && (match frame_decode_all (frame_encode "a" ^ "\x02\x00") with
      | Ok ([ "a" ], rest) -> rest = "\x02\x00"
      | _ -> false)
  && host_message_of_json
       (host_message_json
          (Dispatch { id = 7; export = "run"; return_mode = Maybe_async }))
     = Some (Dispatch { id = 7; export = "run"; return_mode = Maybe_async })
  && host_message_of_json
       (J.obj
          [ ("type", J.str "close"); ("extra", J.int 1) ])
     = None
  && runtime_message_of_json
       (runtime_message_json
          (Error_msg { code = Quota_exceeded; script_error = None }))
     = Some (Error_msg { code = Quota_exceeded; script_error = None })
  && script_error_debug
       { se_message = "secret"; se_line = Some 1; se_column = None;
         se_truncated = false }
     = "PluginScriptError([redacted])"
  && source_escape_assert_holds
  && handshake ~canceled:true (Some ready)
     = Handshake_failed "plugin startup canceled"
  && handshake ~canceled:false (Some "nope")
     = Handshake_failed "invalid plugin handshake"
  && fst
       (stderr_tail_of_chunks
          [ Ok (String.make 20000 'x'); Ok "tail" ])
     = String.make (stderr_tail_bytes - 4) 'x' ^ "tail"
  && plugin_process_error_display
       (Handshake
          { source = "invalid plugin handshake";
            close_result =
              Ok
                { status = "exit status: 1";
                  group_termination_error = Some "denied";
                  stderr_tail = "raw";
                  stderr_read_error = None } })
     = "invalid plugin handshake (exit status: 1); process-group \
        cleanup failed: denied"
