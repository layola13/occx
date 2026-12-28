(* Completeness deepening round 20 (sandbox): shared sandbox
   launcher bodies (2026-12-25).

   Census at f11ebb90 vs upstream 52baeae: remaining plan-only 0
   (round 4); a function-name sweep over the sandbox crates plus
   cli sandbox/proxy files found cli/src/shared_sandbox_
   launcher.rs (461 lines, the private stdio supervisor that
   gives each helper launch its own host sandbox + network
   proxy) absent from this track: controller_eof,
   controller_stdin, controller_stdout, copy_output and
   buffered_bytes by name, and run/start_process/send only as
   unrelated same-name fragments.  This module transcribes all
   8 bodies semantic 1:1 under upstream names, with the
   Request/Start/Process/ProcessExitStatus/Finished shapes, the
   ready/started/output/stdinConsumed/stdinClosed/exited/error
   wire events (protocolVersion 4, outputWindow 64,
   stdinWindow 1), the 16 MiB message bound, the 256-byte id
   bound, base64 stdin/stdout framing, the output-credit
   semaphore discipline, the post-exit buffered-bytes drain
   budget, and the controller-loss shutdown sequence.

   The tokio task graph is modelled as an explicit supervisor
   state machine: dispatch of one request line or one Finished
   (the select! arms), stdin-task and copy_output steps, and
   shutdown draining.  Host effects (controller fd type probe,
   AsyncFd readiness, start_command_under_host_sandbox, child
   stdio write/read, FIONREAD ioctl, semaphore/channel sends)
   enter as injected inputs at the upstream call boundary;
   validation order, wording, event shapes, credit accounting
   and drain arithmetic execute for real.  macOS seatbelt arm
   (allow_unix_sockets/log_denials) executes via the
   [on_macos] parameter and remains unverified on this Linux
   host (platform_verified = false).  Approximations
   registered: serde error text inside "invalid sandbox
   launcher request: .." comes from the reused JSON parser;
   HashMap iteration in shutdown is insertion order here;
   base64 decode is strict STANDARD (padding required, no
   whitespace) as upstream.  ococ overlap registered only: no
   ococ sandbox launcher; JSON and base64 encode reused
   copy-style from existing occx modules. *)

module J = Codex_standalone_proxy_config_semantics
module B64 = Codex_proxy_launch_decision_semantics

let platform_verified = false
let deepened_count = 8

let max_message_bytes = 16 * 1024 * 1024
let output_window = 64
let protocol_version = 4
let stdin_window = 1
let copy_buffer_bytes = 16 * 1024
let out_channel_capacity = 32
let stdin_channel_capacity = 1
let stop_channel_capacity = 1

(* ---- wire shapes ---- *)

type start = {
  start_id : string;
  start_cwd : string;
  start_command : string list;
  start_config_overrides : string list;
  start_allow_unix_sockets : string list;
}

type request =
  | Request_start of start
  | Request_write of { id : string; data : string }
  | Request_close_stdin of { id : string }
  | Request_terminate of { id : string }
  | Request_output_consumed of { id : string }

type process_exit_status =
  | Exit of { code : int }
  | Signal of { signal : int; core_dumped : bool }

type finished = {
  finished_id : string;
  finished_status : (process_exit_status, string) result;
}

(* Process: stdin/stop channel occupancy + output credits.
   [output_closed] is Semaphore::close (acquire then fails). *)
type process = {
  process_id : string;
  mutable stdin_queued : string option option;
  (* None = empty slot; Some None = CloseStdin queued;
     Some (Some data) = Write queued.  Capacity 1. *)
  mutable stop_queued : bool;
  mutable output_permits : int;
  mutable output_closed : bool;
}

let new_process id =
  { process_id = id; stdin_queued = None; stop_queued = false;
    output_permits = output_window; output_closed = false }

(* ---- events (json! shapes, field order upstream) ---- *)

let event method_ params =
  J.Jobject
    [ ("method", J.Jstring method_); ("params", J.Jobject params) ]

let ready_event =
  event "ready"
    [ ("protocolVersion", J.Jint (Int64.of_int protocol_version));
      ("outputWindow", J.Jint (Int64.of_int output_window));
      ("stdinWindow", J.Jint (Int64.of_int stdin_window)) ]

let error_event id message =
  event "error"
    [ ("id", J.Jstring id); ("message", J.Jstring message) ]

let started_event id pid =
  event "started"
    [ ("id", J.Jstring id); ("pid", J.Jint (Int64.of_int pid)) ]

let output_event id stream data =
  event "output"
    [ ("id", J.Jstring id); ("stream", J.Jstring stream);
      ("data", J.Jstring (B64.base64_encode data)) ]

let stdin_consumed_event id =
  event "stdinConsumed" [ ("id", J.Jstring id) ]

let stdin_closed_event id = event "stdinClosed" [ ("id", J.Jstring id) ]

let exit_status_json = function
  | Exit { code } ->
      J.Jobject
        [ ("type", J.Jstring "exit");
          ("code", J.Jint (Int64.of_int code)) ]
  | Signal { signal; core_dumped } ->
      J.Jobject
        [ ("type", J.Jstring "signal");
          ("signal", J.Jint (Int64.of_int signal));
          ("coreDumped", J.Jbool core_dumped) ]

let exited_event id status =
  event "exited"
    [ ("id", J.Jstring id); ("status", exit_status_json status) ]

(* Writer task: serde_json::to_vec + b'\n', write_all, flush;
   a serialization/write error ends the writer with that error
   (awaited and discarded at shutdown). *)
let writer_line value = J.json_to_string value ^ "\n"

(* send: queue a protocol event; a closed controller will stop
   the supervisor on stdin EOF, so send failure is ignored. *)
let send queue_open value = if queue_open then Some value else None

(* ---- base64 STANDARD, strict decode ---- *)

let base64_decode_strict data =
  let value c =
    if c >= 'A' && c <= 'Z' then Char.code c - Char.code 'A'
    else if c >= 'a' && c <= 'z' then Char.code c - Char.code 'a' + 26
    else if c >= '0' && c <= '9' then Char.code c - Char.code '0' + 52
    else if c = '+' then 62
    else if c = '/' then 63
    else -1
  in
  let n = String.length data in
  if n mod 4 <> 0 then None
  else
    let padding =
      if n >= 2 && data.[n - 1] = '=' && data.[n - 2] = '=' then 2
      else if n >= 1 && data.[n - 1] = '=' then 1
      else 0
    in
    let rec valid i =
      i >= n - padding || (value data.[i] >= 0 && valid (i + 1))
    in
    if not (valid 0) then None
    else
      let buf = Buffer.create (n / 4 * 3) in
      let rec go i =
        if i >= n then Some (Buffer.contents buf)
        else
          let v j = if data.[j] = '=' then 0 else value data.[j] in
          let triple =
            (v i lsl 18) lor (v (i + 1) lsl 12) lor (v (i + 2) lsl 6)
            lor v (i + 3)
          in
          Buffer.add_char buf (Char.chr ((triple lsr 16) land 255));
          if data.[i + 2] <> '=' then
            Buffer.add_char buf (Char.chr ((triple lsr 8) land 255));
          if data.[i + 3] <> '=' then
            Buffer.add_char buf (Char.chr (triple land 255));
          go (i + 4)
      in
      go 0

(* ---- Request decoding (serde tag=method content=params,
   rename_all camelCase; Start deny_unknown_fields) ---- *)

let assoc name = function
  | J.Jobject members -> List.assoc_opt name members
  | _ -> None

let as_string = function J.Jstring s -> Some s | _ -> None

let as_string_list = function
  | J.Jarray items ->
      List.fold_right
        (fun item acc ->
          match (as_string item, acc) with
          | Some s, Some rest -> Some (s :: rest)
          | _ -> None)
        items (Some [])
  | _ -> None

let decode_start params =
  match params with
  | J.Jobject members ->
      let known =
        [ "id"; "cwd"; "command"; "configOverrides";
          "allowUnixSockets" ]
      in
      if List.exists (fun (name, _) -> not (List.mem name known)) members
      then Error "unknown field"
      else
        let field name = List.assoc_opt name members in
        (match
           ( Option.bind (field "id") as_string,
             Option.bind (field "cwd") as_string,
             Option.bind (field "command") as_string_list )
         with
         | Some id, Some cwd, Some command ->
             let overrides =
               match field "configOverrides" with
               | None -> Some []
               | Some value -> as_string_list value
             in
             let sockets =
               match field "allowUnixSockets" with
               | None -> Some []
               | Some value -> as_string_list value
             in
             (match (overrides, sockets) with
              | Some config_overrides, Some allow_unix_sockets ->
                  Ok
                    { start_id = id; start_cwd = cwd;
                      start_command = command;
                      start_config_overrides = config_overrides;
                      start_allow_unix_sockets = allow_unix_sockets }
              | _ -> Error "invalid type")
         | _ -> Error "missing field")
  | _ -> Error "invalid type"

let decode_request line =
  match J.json_parse line with
  | Error message -> Error message
  | Ok value -> (
      match
        ( Option.bind (assoc "method" value) as_string,
          assoc "params" value )
      with
      | Some "start", Some params -> (
          match decode_start params with
          | Ok start -> Ok (Request_start start)
          | Error _ as e -> e)
      | Some "write", Some params -> (
          match
            ( Option.bind (assoc "id" params) as_string,
              Option.bind (assoc "data" params) as_string )
          with
          | Some id, Some data -> Ok (Request_write { id; data })
          | _ -> Error "missing field")
      | Some "closeStdin", Some params -> (
          match Option.bind (assoc "id" params) as_string with
          | Some id -> Ok (Request_close_stdin { id })
          | None -> Error "missing field")
      | Some "terminate", Some params -> (
          match Option.bind (assoc "id" params) as_string with
          | Some id -> Ok (Request_terminate { id })
          | None -> Error "missing field")
      | Some "outputConsumed", Some params -> (
          match Option.bind (assoc "id" params) as_string with
          | Some id -> Ok (Request_output_consumed { id })
          | None -> Error "missing field")
      | Some _, _ -> Error "unknown variant"
      | None, _ -> Error "missing field `method`")

(* ---- controller fd classification ---- *)

type fd_kind = Fd_fifo | Fd_socket | Fd_other

type controller_stream =
  | Controller_pipe
  | Controller_unix_stream

(* controller_stdin / controller_stdout: clone fd, probe type;
   fifo -> tokio pipe endpoint, socket -> nonblocking UnixStream,
   anything else is the verbatim io error.  Socket set_nonblocking
   / from_std failures propagate as-is (injected). *)
let controller_stream ~which kind =
  match kind with
  | Fd_fifo -> Ok Controller_pipe
  | Fd_socket -> Ok Controller_unix_stream
  | Fd_other ->
      Error
        (Printf.sprintf
           "sandbox launcher %s must be a pipe or Unix socket" which)

let controller_stdin kind = controller_stream ~which:"stdin" kind
let controller_stdout kind = controller_stream ~which:"stdout" kind

(* controller_eof: loop readable(); read-closed readiness ends
   the supervisor even with unread requests buffered, any other
   readiness is cleared and re-armed. *)
type readiness = Read_closed | Readable_data | Readiness_error of string

let controller_eof_step = function
  | Read_closed -> `Eof
  | Readable_data -> `Clear_ready_and_retry
  | Readiness_error message -> `Error message

(* buffered_bytes: ioctl(FIONREAD) into one c_int; negative
   return is last_os_error, a negative count fails the usize
   conversion as io::Error::other. *)
let buffered_bytes ioctl_result =
  match ioctl_result with
  | Error message -> Error message
  | Ok bytes ->
      if bytes < 0 then
        Error "out of range integral type conversion attempted"
      else Ok bytes

(* ---- start_process ---- *)

type host_sandbox_command = {
  (* linux only *)
  cmd_transparent_tcp : bool;
  cmd_sandbox_state_default : bool;
  cmd_permissions_profile : string option;
  cmd_config_profile : string option;
  cmd_cwd : string option;
  cmd_include_managed_config : bool;
  (* macos only *)
  cmd_allow_unix_sockets : string list;
  cmd_log_denials : bool;
  cmd_config_overrides : string list;
  cmd_command : string list;
}

type start_host = {
  (* std::fs::canonicalize, context "resolve helper cwd" *)
  canonicalize : string -> (string, string) result;
  (* start_command_under_host_sandbox(command, exe,
     LoaderOverrides::default(), piped=true); returns pid and
     which stdio handles were taken successfully. *)
  start_under_host_sandbox :
    host_sandbox_command ->
    codex_linux_sandbox_exe:string option ->
    (int * bool * bool * bool, string) result;
}

let is_absolute_path path =
  String.length path > 0 && path.[0] = '/'

(* Validation order upstream: cwd absolute, canonicalize,
   command non-empty, linux unix-socket rejection; then the
   host command shape, launch, pid, stdin take, stdout take,
   stderr take, started event.  Any failure is the error event
   message for that id (anyhow Display, context included). *)
let start_process host ~on_macos start codex_linux_sandbox_exe =
  if not (is_absolute_path start.start_cwd) then
    Error "helper cwd must be absolute"
  else
    match host.canonicalize start.start_cwd with
    | Error message -> Error ("resolve helper cwd: " ^ message)
    | Ok cwd ->
        if start.start_command = [] then
          Error "helper command must not be empty"
        else if (not on_macos) && start.start_allow_unix_sockets <> []
        then
          Error "Unix socket allowances are only supported on macOS"
        else
          let command =
            { cmd_transparent_tcp = false;
              cmd_sandbox_state_default = true;
              cmd_permissions_profile = None;
              cmd_config_profile = None; cmd_cwd = Some cwd;
              cmd_include_managed_config = false;
              cmd_allow_unix_sockets =
                (if on_macos then start.start_allow_unix_sockets
                 else []);
              cmd_log_denials = false;
              cmd_config_overrides = start.start_config_overrides;
              cmd_command = start.start_command }
          in
          (match
             host.start_under_host_sandbox command
               ~codex_linux_sandbox_exe
           with
           | Error message -> Error message
           | Ok (pid, has_stdin, has_stdout, has_stderr) ->
               if pid <= 0 then Error "helper has no process id"
               else if not has_stdin then
                 Error "helper stdin missing"
               else if not has_stdout then
                 Error "helper stdout missing"
               else if not has_stderr then
                 Error "helper stderr missing"
               else Ok (command, pid))

(* stdin task step: while let Some(Some(data)) = recv: write_all
   failure -> stdinClosed and break; success -> stdinConsumed.
   CloseStdin (None) or channel close ends the task silently. *)
type stdin_task_step =
  | Stdin_write of string
  | Stdin_task_done

let stdin_task_next queued =
  match queued with
  | Some (Some data) -> Stdin_write data
  | Some None | None -> Stdin_task_done

let stdin_write_outcome id write_result =
  match write_result with
  | Ok () -> (stdin_consumed_event id, `Continue)
  | Error _ -> (stdin_closed_event id, `Break)

(* ---- copy_output drain discipline ---- *)

type copy_state = {
  mutable copy_remaining : int option;
  (* snapshot of buffered bytes at direct-child exit *)
}

let new_copy_state () = { copy_remaining = None }

type copy_action =
  | Copy_read of int (* capacity *)
  | Copy_done
  | Copy_error of string

(* One loop head: snapshot remaining on first observing exit
   (buffered_bytes error propagates), capacity is the min of
   remaining (or buffer) and 16 KiB, zero capacity breaks. *)
let copy_output_head state ~exited ~buffered =
  if state.copy_remaining = None && exited then
    match buffered_bytes buffered with
    | Error message -> Copy_error message
    | Ok bytes ->
        state.copy_remaining <- Some bytes;
        let capacity = min bytes copy_buffer_bytes in
        if capacity = 0 then Copy_done else Copy_read capacity
  else
    let capacity =
      min
        (Option.value state.copy_remaining ~default:copy_buffer_bytes)
        copy_buffer_bytes
    in
    if capacity = 0 then Copy_done else Copy_read capacity

(* After a read: count 0 breaks; remaining decrements; one
   credit is acquired (closed semaphore breaks) and forgotten
   only after the output event queues (send failure breaks). *)
type copy_after_read =
  | Copy_emit of J.json
  | Copy_break

let copy_output_after_read state process ~id ~stream data =
  let count = String.length data in
  if count = 0 then Copy_break
  else begin
    (match state.copy_remaining with
     | Some remaining -> state.copy_remaining <- Some (remaining - count)
     | None -> ());
    if process.output_closed || process.output_permits <= 0 then
      Copy_break
    else begin
      process.output_permits <- process.output_permits - 1;
      Copy_emit (output_event id stream data)
    end
  end

(* Exit watcher completion: stdin task aborted, launch (and
   its proxy) dropped before joining output tasks, first
   output error wins over wait status, then code / signal /
   unknown mapping. *)
let finished_status ~stdout_result ~stderr_result ~wait_result =
  let error =
    List.find_map
      (function Ok () -> None | Error message -> Some message)
      [ stdout_result; stderr_result ]
  in
  match (error, wait_result) with
  | Some message, _ -> Error message
  | None, Error message -> Error message
  | None, Ok (Some code, _, _) -> Ok (Exit { code })
  | None, Ok (None, Some signal, core_dumped) ->
      Ok (Signal { signal; core_dumped })
  | None, Ok (None, None, _) -> Error "unknown helper exit status"

(* ---- supervisor (run) ---- *)

type supervisor = {
  mutable processes : process list;
  (* insertion order; HashMap upstream *)
  mutable writer_aborted : bool;
  mutable out_closed : bool;
}

let new_supervisor () =
  { processes = []; writer_aborted = false; out_closed = false }

let find_process supervisor id =
  List.find_opt (fun p -> p.process_id = id) supervisor.processes

type dispatch_outcome =
  | Dispatch_continue of J.json list
  | Dispatch_break of J.json list
  | Dispatch_error of string

(* One dispatch select arm over a request line.  EOF (None)
   breaks Ok; oversize and decode/base64 failures break with
   the anyhow error; per-process failures are error events and
   continue.  [start] is start_process bound to the host. *)
let dispatch_line supervisor ~start line =
  match line with
  | None -> Dispatch_break []
  | Some line ->
      if String.length line > max_message_bytes then
        Dispatch_error "sandbox launcher message too large"
      else
        (match decode_request line with
         | Error message ->
             Dispatch_error
               ("invalid sandbox launcher request: " ^ message)
         | Ok (Request_start start_req) ->
             let id = start_req.start_id in
             if
               id = "" || String.length id > 256
               || find_process supervisor id <> None
             then
               Dispatch_continue
                 [ error_event id "invalid or duplicate process id" ]
             else
               (match start start_req with
                | Ok pid ->
                    supervisor.processes <-
                      supervisor.processes @ [ new_process id ];
                    Dispatch_continue [ started_event id pid ]
                | Error message ->
                    Dispatch_continue [ error_event id message ])
         | Ok (Request_write { id; data }) -> (
             match find_process supervisor id with
             | None -> Dispatch_continue []
             | Some process -> (
                 match base64_decode_strict data with
                 | None -> Dispatch_error "invalid stdin data"
                 | Some decoded ->
                     if process.stdin_queued <> None then
                       Dispatch_continue
                         [ error_event id
                             "helper stdin window exceeded or closed"
                         ]
                     else begin
                       process.stdin_queued <- Some (Some decoded);
                       Dispatch_continue []
                     end))
         | Ok (Request_close_stdin { id }) -> (
             match find_process supervisor id with
             | None -> Dispatch_continue []
             | Some process ->
                 if process.stdin_queued <> None then
                   Dispatch_continue
                     [ error_event id
                         "helper stdin window exceeded or closed" ]
                 else begin
                   process.stdin_queued <- Some None;
                   Dispatch_continue []
                 end)
         | Ok (Request_terminate { id }) -> (
             match find_process supervisor id with
             | None -> Dispatch_continue []
             | Some process ->
                 process.output_closed <- true;
                 process.stop_queued <- true;
                 Dispatch_continue [])
         | Ok (Request_output_consumed { id }) -> (
             match find_process supervisor id with
             | None -> Dispatch_continue []
             | Some process ->
                 if process.output_permits < output_window then
                   process.output_permits <-
                     process.output_permits + 1;
                 Dispatch_continue []))

(* The done_rx select arm: remove, then exited/error event. *)
let dispatch_finished supervisor finished =
  supervisor.processes <-
    List.filter
      (fun p -> p.process_id <> finished.finished_id)
      supervisor.processes;
  match finished.finished_status with
  | Ok status -> exited_event finished.finished_id status
  | Error message -> error_event finished.finished_id message

(* Shutdown after the loop breaks (controller EOF, request EOF
   or dispatch error): writer aborted first, every process's
   output closed and stop signalled, then Finished drained
   until empty or the channel closes, out_tx dropped, writer
   awaited (result discarded), loop result returned.  Losing
   the private controller must not leave helpers or their
   proxies resident. *)
let shutdown_begin supervisor =
  supervisor.writer_aborted <- true;
  List.iter
    (fun process ->
      process.output_closed <- true;
      process.stop_queued <- true)
    supervisor.processes

let shutdown_drain supervisor finished_list =
  shutdown_begin supervisor;
  let rec go = function
    | [] -> ()
    | finished :: rest ->
        supervisor.processes <-
          List.filter
            (fun p -> p.process_id <> finished.finished_id)
            supervisor.processes;
        if supervisor.processes <> [] then go rest
  in
  go finished_list;
  supervisor.out_closed <- true;
  supervisor.processes = []

(* run's outer select: controller_eof wins the race against a
   pending dispatch; its io error becomes the run error. *)
type run_step =
  | Run_controller_eof
  | Run_controller_error of string
  | Run_dispatch of dispatch_outcome

let run_select ~controller ~dispatch =
  match controller with
  | Some `Eof -> Run_controller_eof
  | Some (`Error message) -> Run_controller_error message
  | _ -> Run_dispatch dispatch

let body_names =
  [ "run"; "controller_eof"; "controller_stdin";
    "controller_stdout"; "start_process"; "copy_output";
    "buffered_bytes"; "send" ]
