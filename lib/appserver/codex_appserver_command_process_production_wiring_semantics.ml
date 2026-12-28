(* Completeness deepening round 77 (appserver line, dispatch
   round 76): blocked-arm re-audit plus command/process
   production wiring.

   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry again this round): daemon windows backend (4,
   transitive backend/mod.rs cfg(windows) mod windows),
   prepare-install windows (2, transitive cfg(windows) mod
   windows in prepare_install.rs, junction test repeats it),
   process-exec console exit (1, cfg(windows) on the test),
   managed preferences (1, cfg(target_os = "macos") on test
   and loader), feedback sandbox log (1, cfg(target_os =
   "windows") on test and helper), permission validation
   before provisioning (5, cfg(target_os = "windows") on the
   fn).  All fourteen stay Blocked (13 windows / 1 macOS);
   none is fake-converted and the rescan criteria in the
   verdict registry are unchanged.

   Wiring layer: the command/exec and process/* production
   arms were fail-open at decode (serde derive in
   app-server-protocol v2/{command_exec,process}.rs runs
   before any processor body upstream):
   - argv was filter_map-dropped: ["echo", 42, "hi"] ran
     echo hi, a truncated command the client never sent.
   - processId/processHandle wrong types became absent:
     process/spawn invented a handle (upstream requires
     processHandle, rejects empty and duplicates, answers
     {}), write/kill/resize read the wrong field name
     (processId) and reported missing field for valid
     processHandle requests, unknown handles reported a
     bare "process not found" instead of the upstream
     no-active wording.
   - tty/streamStdin/streamStdoutStderr/disableOutputCap/
     disableTimeout/closeStdin wrong types became false, so
     a malformed streaming request ran buffered (or a
     malformed closeStdin silently kept stdin open).
   - outputBytesCap/timeoutMs wrong-typed, fractional or
     negative became absent; the both-set combinations
     (cap+disableOutputCap, timeoutMs+disableTimeout,
     sandboxPolicy+permissionProfile), size-without-tty and
     negative-timeout validations transcribed in earlier
     decision cores were never wired, so contradictory
     requests executed.
   - cwd wrong-typed or nonexistent was ignored and the
     command ran in the server cwd; env overrides were
     dropped entirely (a null unset never unset); process
     cwd (required AbsolutePathBuf) was not read at all.
   - size rows/cols missing, wrong-typed or >u16 became 0 /
     absent instead of rejecting at decode, and resize
     looked the session up before validating the size
     (upstream converts the size first).
   - deltaBase64 wrong type became absent and invalid
     base64 was leniently skipped char-by-char, writing
     different bytes than the client sent; process
     writeStdin had no delta/close requirement and no
     stdin-streaming gate.
   Decisions transcribed here, wired fail-closed in
   codex_processors.ml, negative probes resident in
   codex_selftest.ml.  Timeout enforcement, PTY allocation,
   sandbox/permission-profile resolution and the
   non-inheritable env name list stay behind these
   decisions (registered, not fake-wired).  ococ overlap:
   pipe-runner argv/env shapes only; registered, no code
   copied. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/command_exec.rs", 0);
    ("app-server-protocol/src/protocol/v2/process.rs", 0);
    ("app-server/src/request_processors/command_exec_processor.rs", 0);
    ("app-server/src/request_processors/process_exec_processor.rs", 0);
    ("app-server/src/command_exec.rs", 0);
  ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

(* ---- shared strict decode primitives ---- *)

let required_string params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

(* serde(default) bool: absent is false, explicit null or a
   wrong type rejects. *)
let defaulted_bool params name =
  match J.find name params with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

let integer_of_json name expected = function
  | J.Number text -> (
      match int_of_string_opt text with
      | Some n -> Ok n
      | None -> Error (type_error name expected))
  | _ -> Error (type_error name expected)

let optional_usize params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some value -> (
      match integer_of_json name "usize" value with
      | Ok n when n >= 0 -> Ok (Some n)
      | Ok _ | Error _ -> Error (type_error name "usize"))

let optional_i64 params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some value -> (
      match integer_of_json name "i64" value with
      | Ok n -> Ok (Some n)
      | Error _ -> Error (type_error name "i64"))

(* Option<Option<T>> with deserialize_double_option: absent
   is None (server default), explicit null is Some None
   (disabled), a value is Some (Some v). *)
let double_optional params name decode =
  match J.find name params with
  | None -> Ok None
  | Some J.Null -> Ok (Some None)
  | Some value -> (
      match decode value with
      | Ok n -> Ok (Some (Some n))
      | Error message -> Error message)

let usize_value name value =
  match integer_of_json name "usize" value with
  | Ok n when n >= 0 -> Ok n
  | Ok _ | Error _ -> Error (type_error name "usize")

let i64_value name value =
  match integer_of_json name "i64" value with
  | Ok n -> Ok n
  | Error _ -> Error (type_error name "i64")

(* Vec<String>: every entry must be a string; nothing is
   dropped from the argv the client sent. *)
let command_of_params params =
  match J.find "command" params with
  | None -> Error "missing field `command`"
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | J.String value :: rest -> go (value :: acc) rest
        | _ :: _ -> Error (type_error "command" "a sequence of strings")
      in
      go [] items
  | Some _ -> Error (type_error "command" "a sequence")

(* Option<HashMap<String, Option<String>>>: values are a
   string (set) or null (unset); anything else rejects
   instead of vanishing from the merged environment. *)
let env_of_params params =
  match J.find "env" params with
  | None | Some J.Null -> Ok []
  | Some (J.Object fields) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | (key, J.String value) :: rest -> go ((key, Some value) :: acc) rest
        | (key, J.Null) :: rest -> go ((key, None) :: acc) rest
        | _ :: _ -> Error (type_error "env" "a map of string to string")
      in
      go [] fields
  | Some _ -> Error (type_error "env" "a map")

(* Option<TerminalSize>: rows/cols are required u16. *)
let size_of_params params =
  match J.find "size" params with
  | None | Some J.Null -> Ok None
  | Some (J.Object _ as size) -> (
      let dim name =
        match J.find name size with
        | None -> Error (Printf.sprintf "missing field `%s`" name)
        | Some value -> (
            match integer_of_json name "u16" value with
            | Ok n when n >= 0 && n <= 65535 -> Ok n
            | Ok _ | Error _ -> Error (type_error name "u16"))
      in
      match (dim "rows", dim "cols") with
      | Ok rows, Ok cols -> Ok (Some (rows, cols))
      | Error message, _ | _, Error message -> Error message)
  | Some _ -> Error (type_error "size" "a map")

let required_size_of_params params =
  match J.find "size" params with
  | None -> Error "missing field `size`"
  | Some _ -> (
      match size_of_params params with
      | Ok (Some dims) -> Ok dims
      | Ok None -> Error (type_error "size" "a map")
      | Error message -> Error message)

(* Strict STANDARD base64 (padding required, no skipped
   characters): invalid input rejects instead of writing
   different bytes.  Returns the decoded bytes. *)
let base64_decode_strict text =
  let value c =
    match c with
    | 'A' .. 'Z' -> Char.code c - Char.code 'A'
    | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let len = String.length text in
  if len mod 4 <> 0 then Error "invalid length"
  else
    let padding =
      if len >= 2 && text.[len - 1] = '=' && text.[len - 2] = '=' then 2
      else if len >= 1 && text.[len - 1] = '=' then 1
      else 0
    in
    let rec valid i =
      i >= len - padding || (value text.[i] >= 0 && valid (i + 1))
    in
    if not (valid 0) then Error "invalid symbol"
    else
      let buf = Buffer.create (len * 3 / 4) in
      let acc = ref 0 and bits = ref 0 in
      for i = 0 to len - padding - 1 do
        acc := (!acc lsl 6) lor value text.[i];
        bits := !bits + 6;
        if !bits >= 8 then begin
          bits := !bits - 8;
          Buffer.add_char buf (Char.chr ((!acc lsr !bits) land 0xff))
        end
      done;
      Ok (Buffer.contents buf)

(* ---- command/exec ---- *)

type command_exec = {
  command : string list;
  process_id : string option;
  tty : bool;
  stream_stdin : bool;
  stream_stdout_stderr : bool;
  output_bytes_cap : int option;
  disable_output_cap : bool;
  disable_timeout : bool;
  timeout_ms : int option;
  cwd : string option;
  env : (string * string option) list;
  size : (int * int) option;
  has_sandbox_policy : bool;
  permission_profile : string option;
}

let command_exec_of_params params =
  match
    ( command_of_params params,
      optional_string params "processId",
      defaulted_bool params "tty",
      defaulted_bool params "streamStdin",
      defaulted_bool params "streamStdoutStderr",
      optional_usize params "outputBytesCap",
      defaulted_bool params "disableOutputCap",
      defaulted_bool params "disableTimeout",
      optional_i64 params "timeoutMs",
      optional_string params "cwd",
      env_of_params params,
      size_of_params params,
      (match J.find "sandboxPolicy" params with
       | None | Some J.Null -> Ok false
       | Some (J.Object _) -> Ok true
       | Some _ -> Error (type_error "sandboxPolicy" "a map")),
      optional_string params "permissionProfile" )
  with
  | ( Ok command, Ok process_id, Ok tty, Ok stream_stdin,
      Ok stream_stdout_stderr, Ok output_bytes_cap,
      Ok disable_output_cap, Ok disable_timeout, Ok timeout_ms,
      Ok cwd, Ok env, Ok size, Ok has_sandbox_policy,
      Ok permission_profile ) ->
      Ok
        {
          command;
          process_id;
          tty;
          stream_stdin;
          stream_stdout_stderr;
          output_bytes_cap;
          disable_output_cap;
          disable_timeout;
          timeout_ms;
          cwd;
          env;
          size;
          has_sandbox_policy;
          permission_profile;
        }
  | Error message, _, _, _, _, _, _, _, _, _, _, _, _, _
  | _, Error message, _, _, _, _, _, _, _, _, _, _, _, _
  | _, _, Error message, _, _, _, _, _, _, _, _, _, _, _
  | _, _, _, Error message, _, _, _, _, _, _, _, _, _, _
  | _, _, _, _, Error message, _, _, _, _, _, _, _, _, _
  | _, _, _, _, _, Error message, _, _, _, _, _, _, _, _
  | _, _, _, _, _, _, Error message, _, _, _, _, _, _, _
  | _, _, _, _, _, _, _, Error message, _, _, _, _, _, _
  | _, _, _, _, _, _, _, _, Error message, _, _, _, _, _
  | _, _, _, _, _, _, _, _, _, Error message, _, _, _, _
  | _, _, _, _, _, _, _, _, _, _, Error message, _, _, _
  | _, _, _, _, _, _, _, _, _, _, _, Error message, _, _
  | _, _, _, _, _, _, _, _, _, _, _, _, Error message, _
  | _, _, _, _, _, _, _, _, _, _, _, _, _, Error message ->
      Error message

(* command_exec_processor.rs validation order (unit
   round 30): empty command and sandbox/permission
   combination invalid_request, size-requires-tty, cap
   combination, timeout combination and the timeout
   sign invalid_params, in that order.  The zero size
   dims conversion runs later, after policy admission. *)
let validate_command_exec (input : command_exec) =
  Codex_appserver_unit_command_exec_guard_value_semantics.exec_guard
    ~command:input.command
    ~has_sandbox_policy:input.has_sandbox_policy
    ~permission_profile:input.permission_profile ~tty:input.tty
    ~size:input.size ~disable_output_cap:input.disable_output_cap
    ~output_bytes_cap:input.output_bytes_cap
    ~disable_timeout:input.disable_timeout
    ~timeout_ms:input.timeout_ms

(* terminal_size_from_protocol, after policy admission
   upstream and before the manager start arms. *)
let validate_command_exec_size (input : command_exec) =
  match input.size with
  | None -> Ok ()
  | Some (rows, cols) -> (
      match
        Codex_appserver_unit_command_exec_guard_value_semantics
        .terminal_size ~rows ~cols
      with
      | Ok _ -> Ok ()
      | Error _ as error -> error)

(* cwd resolves against the server cwd upstream
   (config.cwd.join(cwd)); an absolute cwd stands alone. *)
let resolve_command_cwd ~server_cwd = function
  | None -> server_cwd
  | Some dir when String.length dir > 0 && dir.[0] = '/' -> dir
  | Some dir -> Filename.concat server_cwd dir

(* ---- command/exec/write|terminate|resize ---- *)

type command_write = {
  write_process_id : string;
  delta : string option;
  close_stdin : bool;
}

(* Decode, then the delta/close requirement, then strict
   base64 -- all before the session lookup upstream. *)
let command_write_of_params params =
  match
    ( required_string params "processId",
      optional_string params "deltaBase64",
      defaulted_bool params "closeStdin" )
  with
  | Ok write_process_id, Ok delta_base64, Ok close_stdin -> (
      (* unit round 30: presence guard before decode/lookup *)
      match
        Codex_appserver_unit_command_exec_guard_value_semantics
        .write_guard ~has_delta:(delta_base64 <> None) ~close_stdin
      with
      | Error (_, message) -> Error message
      | Ok () ->
        match delta_base64 with
        | None -> Ok { write_process_id; delta = None; close_stdin }
        | Some encoded -> (
            match base64_decode_strict encoded with
            | Ok delta ->
                Ok { write_process_id; delta = Some delta; close_stdin }
            | Error reason ->
                Error ("invalid deltaBase64: " ^ reason)))
  | Error message, _, _ | _, Error message, _ | _, _, Error message ->
      Error message

let command_terminate_of_params params =
  required_string params "processId"

(* Size conversion (rows/cols > 0) runs before the session
   lookup upstream. *)
let command_resize_of_params params =
  match
    (required_string params "processId", required_size_of_params params)
  with
  | Ok process_id, Ok (rows, cols) -> (
      (* unit round 30: terminal_size_from_protocol *)
      match
        Codex_appserver_unit_command_exec_guard_value_semantics
        .terminal_size ~rows ~cols
      with
      | Ok dims -> Ok (process_id, dims)
      | Error (_, message) -> Error message)
  | Error message, _ | _, Error message -> Error message

(* ---- process/spawn|writeStdin|kill|resizePty ---- *)

type process_spawn = {
  spawn_command : string list;
  process_handle : string;
  spawn_cwd : string;
  spawn_tty : bool;
  spawn_stream_stdin : bool;
  spawn_stream_stdout_stderr : bool;
  spawn_output_bytes_cap : int option option;
  spawn_timeout_ms : int option option;
  spawn_env : (string * string option) list;
  spawn_size : (int * int) option;
}

let absolute_path_error =
  "Invalid request: AbsolutePathBuf deserialized without a base path"

let process_spawn_of_params params =
  match
    ( command_of_params params,
      required_string params "processHandle",
      required_string params "cwd",
      defaulted_bool params "tty",
      defaulted_bool params "streamStdin",
      defaulted_bool params "streamStdoutStderr",
      double_optional params "outputBytesCap"
        (usize_value "outputBytesCap"),
      double_optional params "timeoutMs" (i64_value "timeoutMs"),
      env_of_params params,
      size_of_params params )
  with
  | ( Ok spawn_command, Ok process_handle, Ok spawn_cwd, Ok spawn_tty,
      Ok spawn_stream_stdin, Ok spawn_stream_stdout_stderr,
      Ok spawn_output_bytes_cap, Ok spawn_timeout_ms, Ok spawn_env,
      Ok spawn_size ) ->
      if String.length spawn_cwd = 0 || spawn_cwd.[0] <> '/' then
        Error absolute_path_error
      else
        Ok
          {
            spawn_command;
            process_handle;
            spawn_cwd;
            spawn_tty;
            spawn_stream_stdin;
            spawn_stream_stdout_stderr;
            spawn_output_bytes_cap;
            spawn_timeout_ms;
            spawn_env;
            spawn_size;
          }
  | Error message, _, _, _, _, _, _, _, _, _
  | _, Error message, _, _, _, _, _, _, _, _
  | _, _, Error message, _, _, _, _, _, _, _
  | _, _, _, Error message, _, _, _, _, _, _
  | _, _, _, _, Error message, _, _, _, _, _
  | _, _, _, _, _, Error message, _, _, _, _
  | _, _, _, _, _, _, Error message, _, _, _
  | _, _, _, _, _, _, _, Error message, _, _
  | _, _, _, _, _, _, _, _, Error message, _
  | _, _, _, _, _, _, _, _, _, Error message ->
      Error message

(* process_exec_processor.rs order (unit round 29):
   empty command and empty handle invalid_request,
   size-requires-tty, timeout sign and zero size dims
   invalid_params, in that order.  Duplicate active
   handles reject at registration, after every guard. *)
let validate_process_spawn (input : process_spawn) =
  Codex_appserver_unit_process_spawn_guard_value_semantics.spawn_guard
    ~command:input.spawn_command
    ~process_handle:input.process_handle ~tty:input.spawn_tty
    ~size:input.spawn_size ~timeout_ms:input.spawn_timeout_ms

let duplicate_handle_error handle =
  Printf.sprintf "duplicate active process handle: %s"
    (J.to_string (J.String handle))

let no_active_process_error handle =
  Printf.sprintf "no active process for process handle %s"
    (J.to_string (J.String handle))

type process_write = {
  write_process_handle : string;
  process_delta : string option;
  process_close_stdin : bool;
}

let process_write_of_params params =
  match
    ( required_string params "processHandle",
      optional_string params "deltaBase64",
      defaulted_bool params "closeStdin" )
  with
  | Ok write_process_handle, Ok delta_base64, Ok process_close_stdin
    -> (
      (* unit round 29: presence guard before decode/lookup *)
      match
        Codex_appserver_unit_process_spawn_guard_value_semantics
        .write_stdin_guard ~has_delta:(delta_base64 <> None)
          ~close_stdin:process_close_stdin
      with
      | Error (_, message) -> Error message
      | Ok () ->
        match delta_base64 with
        | None ->
            Ok
              {
                write_process_handle;
                process_delta = None;
                process_close_stdin;
              }
        | Some encoded -> (
            match base64_decode_strict encoded with
            | Ok delta ->
                Ok
                  {
                    write_process_handle;
                    process_delta = Some delta;
                    process_close_stdin;
                  }
            | Error reason ->
                Error ("invalid deltaBase64: " ^ reason)))
  | Error message, _, _ | _, Error message, _ | _, _, Error message ->
      Error message

let process_kill_of_params params =
  required_string params "processHandle"

let process_resize_of_params params =
  match
    ( required_string params "processHandle",
      required_size_of_params params )
  with
  | Ok handle, Ok (rows, cols) -> (
      (* unit round 29: terminal_size_from_protocol *)
      match
        Codex_appserver_unit_process_spawn_guard_value_semantics
        .terminal_size ~rows ~cols
      with
      | Ok dims -> Ok (handle, dims)
      | Error (_, message) -> Error message)
  | Error message, _ | _, Error message -> Error message

(* Env merge: overrides over the inherited environment, a
   null value unsets.  Applied at spawn so a requested
   unset/set is never silently dropped. *)
let merged_environment overrides =
  let base =
    Array.to_list (Unix.environment ())
    |> List.filter_map (fun entry ->
           match String.index_opt entry '=' with
           | Some i ->
               Some
                 ( String.sub entry 0 i,
                   String.sub entry (i + 1)
                     (String.length entry - i - 1) )
           | None -> None)
  in
  let env = ref base in
  List.iter
    (fun (key, value) ->
      env := List.filter (fun (name, _) -> name <> key) !env;
      match value with
      | Some value -> env := (key, value) :: !env
      | None -> ())
    overrides;
  (* unit round 14: non-inheritable vars are retained out
     after the override merge, so neither inheritance nor
     an explicit override can pass one to the child
     (command_exec/process_exec processors). *)
  Array.of_list
    (List.map
       (fun (key, value) -> key ^ "=" ^ value)
       (Codex_appserver_unit_command_exec_policy_semantics
        .scrub_env_pairs !env))
