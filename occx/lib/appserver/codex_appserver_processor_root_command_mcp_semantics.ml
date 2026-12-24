(* Completeness deepening round 5 (overall round 4, appserver line):
   behavioral 1:1 transcription of generic-note Partial modules
   request_processors.rs (root), command_exec.rs and
   request_processors/mcp_processor.rs (openai/codex 52baeae).
   Synchronous validation order, error wording, session/queue state
   machines and pagination/decision tables behind the async shells;
   live core, process/pty, MCP transport and OAuth backends stay in
   COVERAGE.md. *)

module J = Codex_json
module E = Codex_appserver_core_small_module_semantics

let transcribed_modules =
  [
    ("app-server/src/request_processors.rs", 766);
    ("app-server/src/command_exec.rs", 1109);
    ("app-server/src/request_processors/mcp_processor.rs", 957);
  ]

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let dedupe_preserving_order items =
  let seen = ref [] in
  List.filter
    (fun item ->
      if List.mem item !seen then false
      else (
        seen := item :: !seen;
        true))
    items

(* ---------- request_processors.rs (root) ---------- *)

(* Submodule registry, in declaration order (test-only
   config_reload_tests excluded from the runtime list). *)
let processor_submodules =
  [
    "account_processor"; "apps_processor"; "bedrock_auth";
    "catalog_processor"; "command_exec_processor"; "config_processor";
    "diagnostics"; "environment_processor"; "feedback_doctor_report";
    "feedback_processor"; "feedback_rollout_attachment";
    "feedback_rollout_history"; "feedback_thread_index"; "fs_processor";
    "git_processor"; "initialize_processor"; "marketplace_processor";
    "mcp_event_stream"; "mcp_processor"; "memory_status";
    "persisted_resume_settings"; "plugins"; "process_exec_processor";
    "projects"; "remote_control_processor"; "rollout"; "search";
    "thread_attachments"; "thread_enrichment"; "thread_fork_goal";
    "thread_input"; "thread_list_state"; "thread_memory";
    "thread_processor"; "thread_queue_processor"; "thread_read_state";
    "thread_sections"; "token_usage_replay"; "turn_processor";
    "windows_sandbox_processor"; "config_errors"; "request_errors";
    "thread_delete"; "thread_goal_processor"; "thread_lifecycle";
    "thread_resume_redaction"; "thread_summary";
  ]

let processor_reexports =
  [
    "AccountRequestProcessor"; "AppsRequestProcessor";
    "CatalogRequestProcessor"; "CommandExecRequestProcessor";
    "ConfigRequestProcessor"; "read_server_diagnostics";
    "EnvironmentRequestProcessor"; "FeedbackRequestProcessor";
    "FsRequestProcessor"; "GitRequestProcessor";
    "InitializeRequestProcessor"; "MarketplaceRequestProcessor";
    "McpEventStreamReady"; "McpEventStreams"; "McpRequestProcessor";
    "PluginRequestProcessor"; "ProcessExecRequestProcessor";
    "ProjectRequestProcessor"; "RemoteControlRequestProcessor";
    "SearchRequestProcessor"; "ThreadGoalRequestProcessor";
    "ThreadRequestProcessor"; "ThreadResumeTarget";
    "ThreadSearchDelivery"; "ThreadQueueRequestProcessor";
    "TurnRequestProcessor"; "WindowsSandboxRequestProcessor";
    "populate_thread_turns_from_history";
    "thread_settings_updated_notification";
  ]

let is_chatgpt_mobile_client name =
  name = "codex_chatgpt_android_remote" || name = "codex_chatgpt_ios_remote"

(* apply_thread_view_settings: live view fields overwrite the summary
   unconditionally; daybreak enrollment is always Some(bool), model
   always Some, reasoning effort passes through, environments always
   Some(list).  Other thread fields are untouched. *)
let apply_thread_view_settings thread ~daybreak_enrolled ~model
    ~reasoning_effort ~environments =
  match thread with
  | J.Object fields ->
      let replaced =
        [
          "daybreakProgramPropagationEnrolled"; "model";
          "reasoningEffort"; "environments";
        ]
      in
      let kept =
        List.filter (fun (key, _) -> not (List.mem key replaced)) fields
      in
      J.Object
        (kept
        @ [
            ( "daybreakProgramPropagationEnrolled",
              J.Bool daybreak_enrolled );
            ("model", J.String model);
            ("reasoningEffort", J.opt_string reasoning_effort);
            ( "environments",
              J.Array (List.map (fun env -> J.String env) environments) );
          ])
  | other -> other

(* resolve_request_cwd: None stays None; a relative cwd is resolved
   against the current directory after native-workdir normalization
   (here: backslash separators become slashes off Windows); failure
   to obtain an absolute path is invalid_request "invalid cwd: ..". *)
let normalize_for_native_workdir ~windows path =
  if windows then path
  else String.map (fun c -> if c = '\\' then '/' else c) path

let is_absolute_posix path = starts_with "/" path

let is_absolute_windows path =
  let n = String.length path in
  (n >= 3
   && ((path.[0] >= 'A' && path.[0] <= 'Z')
      || (path.[0] >= 'a' && path.[0] <= 'z'))
   && path.[1] = ':'
   && (path.[2] = '\\' || path.[2] = '/'))
  || starts_with "\\\\" path

let resolve_request_cwd ~windows ~current_dir cwd =
  match cwd with
  | None -> Ok None
  | Some cwd -> (
      let cwd = normalize_for_native_workdir ~windows cwd in
      if is_absolute_posix cwd || is_absolute_windows cwd then
        Ok (Some cwd)
      else
        match current_dir with
        | Some base ->
            let sep = if windows then "\\" else "/" in
            let base =
              if
                String.length base > 0
                && (base.[String.length base - 1] = '/'
                   || base.[String.length base - 1] = '\\')
              then String.sub base 0 (String.length base - 1)
              else base
            in
            Ok (Some (base ^ sep ^ cwd))
        | None ->
            Error
              (E.invalid_request
                 "invalid cwd: current directory is not available"))

(* environment_selection_error (request_errors.rs, used by the root):
   InvalidRequest details pass through as invalid_request; anything
   else is internal with the validation prefix. *)
let environment_selection_error ~is_invalid_request message =
  if is_invalid_request then E.invalid_request message
  else
    E.internal_error
      ("failed to validate environment selections: " ^ message)

type turn_environment_params = {
  environment_id : string;
  cwd : string;
  runtime_workspace_roots : string list option;
}

type turn_environment_request = {
  req_environment_id : string;
  req_cwd : string;
  req_workspace_roots : string list;
  req_config : string; (* always "fromThread" *)
}

(* resolve_turn_environment_requests: None stays None; each cwd and
   root must use absolute POSIX or Windows syntax (checked in order,
   cwd first); roots are deduplicated preserving order and default
   to [cwd]; ids/cwds are validated last, as a batch. *)
let resolve_turn_environment_requests ~validate environments =
  match environments with
  | None -> Ok None
  | Some environments ->
      let rec loop acc = function
        | [] -> Ok (List.rev acc)
        | env :: rest ->
            if
              not
                (is_absolute_posix env.cwd || is_absolute_windows env.cwd)
            then
              Error
                (E.invalid_request
                   (Printf.sprintf
                      "invalid cwd for environment `%s`: path `%s` does \
                       not use absolute POSIX or Windows path syntax"
                      env.environment_id env.cwd))
            else
              let roots_result =
                match env.runtime_workspace_roots with
                | None -> Ok [ env.cwd ]
                | Some roots ->
                    let rec check acc = function
                      | [] -> Ok (dedupe_preserving_order (List.rev acc))
                      | root :: tail ->
                          if
                            is_absolute_posix root
                            || is_absolute_windows root
                          then check (root :: acc) tail
                          else
                            Error
                              (E.invalid_request
                                 (Printf.sprintf
                                    "invalid runtime workspace root for \
                                     environment `%s`: path `%s` does \
                                     not use absolute POSIX or Windows \
                                     path syntax"
                                    env.environment_id root))
                    in
                    check [] roots
              in
              (match roots_result with
               | Error _ as err -> err
               | Ok roots ->
                   loop
                     ({
                        req_environment_id = env.environment_id;
                        req_cwd = env.cwd;
                        req_workspace_roots = roots;
                        req_config = "fromThread";
                      }
                     :: acc)
                     rest)
      in
      (match loop [] environments with
       | Error _ as err -> err
       | Ok requests -> (
           match
             validate
               (List.map
                  (fun r -> (r.req_environment_id, r.req_cwd))
                  requests)
           with
           | Ok () -> Ok (Some requests)
           | Error (is_invalid, message) ->
               Error (environment_selection_error ~is_invalid_request:is_invalid message)))

(* resolve_runtime_workspace_roots: first occurrence wins. *)
let resolve_runtime_workspace_roots = dedupe_preserving_order

(* build_legacy_api_turns_from_rollout_items: only items that survive
   the Legacy persisted-item filter reach the history builder, in
   order; the builder finish value is the result. *)
let build_legacy_api_turns ~persisted_legacy ~handle ~finish items =
  let state = ref (finish `Init) in
  List.iter
    (fun item ->
      match persisted_legacy item with
      | Some persisted -> state := handle !state persisted
      | None -> ())
    items;
  finish (`State !state)

(* ---------- command_exec.rs ---------- *)

let exec_timeout_exit_code = 124
let output_chunk_size_hint = 64 * 1024
let default_output_bytes_cap = 1024 * 1024
let io_drain_timeout_ms = 2000
let control_channel_capacity = 32

type internal_process_id = Generated of int | Client of string

let process_id_error_repr = function
  | Generated id -> string_of_int id
  | Client id -> J.to_string (J.String id)

type command_exec_session =
  | Active_session
  | Unsupported_windows_sandbox

type command_exec_manager = {
  sessions : (int * internal_process_id, command_exec_session) Hashtbl.t;
  mutable next_generated_process_id : int;
}

let command_exec_manager_new () =
  { sessions = Hashtbl.create 16; next_generated_process_id = 1 }

type command_start_params = {
  connection_id : int;
  process_id : string option;
  windows_sandbox : bool;
  tty : bool;
  stream_stdin : bool;
  stream_stdout_stderr : bool;
  output_bytes_cap : int option;
  command_empty : bool;
  cwd_error : string option;
}

type command_start_decision =
  | Start_windows_sandbox of internal_process_id
  | Start_spawn of {
      spawn_process_id : internal_process_id;
      spawn_kind : string; (* "pty" | "pipe" | "pipeNoStdin" *)
      spawn_stream_stdin : bool;
      spawn_stream_stdout_stderr : bool;
      notification_process_id : string option;
    }

(* start: validation order is (1) streaming/tty without a client
   processId, (2) generated id assignment (consumed even on later
   rejection), (3) windows sandbox streaming, then custom cap, then
   duplicate client id (generated ids are never registered),
   (4) empty command, (5) invalid cwd, (6) duplicate id.  The
   session is registered before spawn; spawn failure unregisters. *)
let command_exec_start manager params =
  if
    params.process_id = None
    && (params.tty || params.stream_stdin || params.stream_stdout_stderr)
  then
    Error
      (E.invalid_request
         "command/exec tty or streaming requires a client-supplied \
          processId")
  else
    let process_id =
      match params.process_id with
      | Some id -> Client id
      | None ->
          let id = manager.next_generated_process_id in
          manager.next_generated_process_id <- id + 1;
          Generated id
    in
    let key = (params.connection_id, process_id) in
    let duplicate_error () =
      E.invalid_request
        ("duplicate active command/exec process id: "
        ^ process_id_error_repr process_id)
    in
    if params.windows_sandbox then
      if params.tty || params.stream_stdin || params.stream_stdout_stderr
      then
        Error
          (E.invalid_request
             "streaming command/exec is not supported with windows \
              sandbox")
      else if params.output_bytes_cap <> Some default_output_bytes_cap
      then
        Error
          (E.invalid_request
             "custom outputBytesCap is not supported with windows \
              sandbox")
      else
        match process_id with
        | Client _ when Hashtbl.mem manager.sessions key ->
            Error (duplicate_error ())
        | Client _ ->
            Hashtbl.replace manager.sessions key
              Unsupported_windows_sandbox;
            Ok (Start_windows_sandbox process_id)
        | Generated _ -> Ok (Start_windows_sandbox process_id)
    else if params.command_empty then
      Error (E.invalid_request "command must not be empty")
    else
      match params.cwd_error with
      | Some err ->
          Error (E.invalid_request ("invalid command cwd: " ^ err))
      | None ->
          if Hashtbl.mem manager.sessions key then
            Error (duplicate_error ())
          else (
            Hashtbl.replace manager.sessions key Active_session;
            let stream_stdin = params.tty || params.stream_stdin in
            Ok
              (Start_spawn
                 {
                   spawn_process_id = process_id;
                   spawn_kind =
                     (if params.tty then "pty"
                      else if stream_stdin then "pipe"
                      else "pipeNoStdin");
                   spawn_stream_stdin = stream_stdin;
                   spawn_stream_stdout_stderr =
                     params.tty || params.stream_stdout_stderr;
                   notification_process_id =
                     (match process_id with
                      | Generated _ -> None
                      | Client id -> Some id);
                 }))

(* Spawn failure and run completion both unregister the session;
   windows-sandbox completion unregisters its client id too. *)
let command_exec_unregister manager ~connection_id process_id =
  Hashtbl.remove manager.sessions (connection_id, process_id)

let command_exec_spawn_failed manager ~connection_id process_id err =
  command_exec_unregister manager ~connection_id process_id;
  E.internal_error ("failed to spawn command: " ^ err)

let command_exec_windows_result = function
  | Ok (exit_code, stdout, stderr) ->
      Ok
        (J.Object
           [
             ("exitCode", J.int exit_code);
             ("stdout", J.String stdout);
             ("stderr", J.String stderr);
           ])
  | Error err -> Error (E.internal_error ("exec failed: " ^ err))

(* Base64 (STANDARD, padded) encode/decode for deltaBase64. *)
let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode bytes =
  let n = String.length bytes in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec loop i =
    if i < n then (
      let b0 = Char.code bytes.[i] in
      let b1 = if i + 1 < n then Char.code bytes.[i + 1] else 0 in
      let b2 = if i + 2 < n then Char.code bytes.[i + 2] else 0 in
      Buffer.add_char buf base64_alphabet.[b0 lsr 2];
      Buffer.add_char buf
        base64_alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then
           base64_alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then base64_alphabet.[b2 land 63] else '=');
      loop (i + 3))
  in
  loop 0;
  Buffer.contents buf

let base64_decode text =
  let value_of c =
    match String.index_opt base64_alphabet c with
    | Some v -> Some v
    | None -> None
  in
  let n = String.length text in
  if n mod 4 <> 0 then Error "Invalid padding"
  else
    let padding =
      if n >= 2 && text.[n - 1] = '=' && text.[n - 2] = '=' then 2
      else if n >= 1 && text.[n - 1] = '=' then 1
      else 0
    in
    let buf = Buffer.create (n / 4 * 3) in
    let rec loop i =
      if i >= n then Ok (Buffer.contents buf)
      else
        let quad = String.sub text i 4 in
        let vals =
          List.map
            (fun c -> if c = '=' then Some 0 else value_of c)
            [ quad.[0]; quad.[1]; quad.[2]; quad.[3] ]
        in
        match vals with
        | [ Some a; Some b; Some c; Some d ] ->
            (* '=' may only appear in the final quad's padding. *)
            let misplaced =
              (quad.[0] = '=' || quad.[1] = '=')
              || (quad.[2] = '=' && i + 4 < n)
              || (quad.[3] = '=' && i + 4 < n)
              || (quad.[2] = '=' && quad.[3] <> '=')
            in
            if misplaced then Error "Invalid padding"
            else (
              Buffer.add_char buf
                (Char.chr ((a lsl 2) lor (b lsr 4)));
              if not (i + 4 = n && padding = 2) then
                Buffer.add_char buf
                  (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
              if not (i + 4 = n && padding >= 1) then
                Buffer.add_char buf
                  (Char.chr (((c land 3) lsl 6) lor d));
              loop (i + 4))
        | _ ->
            let bad =
              List.find_opt
                (fun c -> c <> '=' && value_of c = None)
                [ quad.[0]; quad.[1]; quad.[2]; quad.[3] ]
            in
            (match bad with
             | Some c ->
                 Error
                   (Printf.sprintf "Invalid symbol %d, offset %d."
                      (Char.code c)
                      (i + String.index quad c))
             | None -> Error "Invalid padding")
    in
    loop 0

type command_control =
  | Write_control of { delta : string; close_stdin : bool }
  | Resize_control of { rows : int; cols : int }
  | Terminate_control

let command_no_longer_running_error process_id =
  E.invalid_request
    ("command/exec " ^ process_id_error_repr process_id
   ^ " is no longer running")

(* send_control: unknown id, then windows-sandbox session, then a
   dropped control channel / dropped response both report
   no-longer-running. *)
let command_exec_send_control manager ~connection_id ~process_id
    ~control_dropped ~response =
  let key = (connection_id, Client process_id) in
  match Hashtbl.find_opt manager.sessions key with
  | None ->
      Error
        (E.invalid_request
           ("no active command/exec for process id "
           ^ process_id_error_repr (Client process_id)))
  | Some Unsupported_windows_sandbox ->
      Error
        (E.invalid_request
           "command/exec/write, command/exec/terminate, and \
            command/exec/resize are not supported for windows sandbox \
            processes")
  | Some Active_session ->
      if control_dropped then
        Error (command_no_longer_running_error (Client process_id))
      else
        match response with
        | None ->
            Error (command_no_longer_running_error (Client process_id))
        | Some result -> result

(* write: delta/close validation and base64 decoding happen before
   the session lookup. *)
let command_exec_write manager ~connection_id ~process_id ~delta_base64
    ~close_stdin ~control_dropped ~response =
  if delta_base64 = None && not close_stdin then
    Error
      (E.invalid_params
         "command/exec/write requires deltaBase64 or closeStdin")
  else
    let delta_result =
      match delta_base64 with
      | None -> Ok ""
      | Some encoded -> (
          match base64_decode encoded with
          | Ok delta -> Ok delta
          | Error err ->
              Error
                (E.invalid_params ("invalid deltaBase64: " ^ err)))
    in
    match delta_result with
    | Error _ as err -> err
    | Ok _delta ->
        command_exec_send_control manager ~connection_id ~process_id
          ~control_dropped ~response

let command_exec_terminate manager ~connection_id ~process_id
    ~control_dropped ~response =
  command_exec_send_control manager ~connection_id ~process_id
    ~control_dropped ~response

let terminal_size_from_protocol ~rows ~cols =
  if rows = 0 || cols = 0 then
    Error
      (E.invalid_params
         "command/exec size rows and cols must be greater than 0")
  else Ok (rows, cols)

(* resize: the size is validated before the session lookup. *)
let command_exec_resize manager ~connection_id ~process_id ~rows ~cols
    ~control_dropped ~response =
  match terminal_size_from_protocol ~rows ~cols with
  | Error _ as err -> err
  | Ok _ ->
      command_exec_send_control manager ~connection_id ~process_id
        ~control_dropped ~response

(* connection_closed: only that connection's sessions are removed;
   active ones get a fire-and-forget Terminate, windows-sandbox
   sessions are dropped silently.  Returns terminated client ids. *)
let command_exec_connection_closed manager connection_id =
  let keys =
    Hashtbl.fold
      (fun ((conn, _) as key) _ acc ->
        if conn = connection_id then key :: acc else acc)
      manager.sessions []
  in
  List.filter_map
    (fun ((_, process_id) as key) ->
      match Hashtbl.find_opt manager.sessions key with
      | Some Active_session ->
          Hashtbl.remove manager.sessions key;
          Some process_id
      | Some Unsupported_windows_sandbox ->
          Hashtbl.remove manager.sessions key;
          None
      | None -> None)
    keys

(* run_command exit code: a TimedOut expiration overrides the real
   exit code with 124; cancellation does not; a missing exit status
   is -1.  Control-channel closure and expiration both request
   termination but keep waiting for exit. *)
let command_exec_exit_code ~expiration_outcome ~exit_status =
  match expiration_outcome with
  | Some `Timed_out -> exec_timeout_exit_code
  | _ -> Option.value exit_status ~default:(-1)

let handle_process_write ~stream_stdin ~delta ~close_stdin
    ~writer_closed =
  if not stream_stdin then
    Error
      (E.invalid_request
         "stdin streaming is not enabled for this command/exec")
  else if delta <> "" && writer_closed then
    Error (E.invalid_request "stdin is already closed")
  else Ok close_stdin

let handle_process_resize = function
  | Ok () -> Ok ()
  | Error err ->
      Error (E.invalid_request ("failed to resize PTY: " ^ err))

(* spawn_process_output accumulator: chunks coalesce while below the
   64KiB hint; the cap truncates the observed prefix (overshoot of
   one coalesced chunk is absorbed by truncation, not buffering);
   streaming emits a delta notification per chunk and does not
   buffer, non-streaming buffers and emits nothing; reaching the
   cap stops the loop after that chunk. *)
type output_accumulator = {
  mutable observed : int;
  buffer : Buffer.t;
}

let output_accumulator_new () = { observed = 0; buffer = Buffer.create 256 }

let coalesce_chunks chunks =
  let rec loop acc_len acc = function
    | [] -> (String.concat "" (List.rev acc), [])
    | chunk :: rest ->
        if acc_len < output_chunk_size_hint then
          loop (acc_len + String.length chunk) (chunk :: acc) rest
        else (String.concat "" (List.rev acc), chunk :: rest)
  in
  match chunks with
  | [] -> ("", [])
  | first :: rest ->
      loop (String.length first) [ first ] rest

let output_feed acc ~stream_output ~process_id ~stream ~output_bytes_cap
    chunk =
  let capped =
    match output_bytes_cap with
    | Some cap ->
        let allowed = max 0 (cap - acc.observed) in
        let len = min allowed (String.length chunk) in
        acc.observed <- acc.observed + len;
        String.sub chunk 0 len
    | None -> chunk
  in
  let cap_reached = output_bytes_cap = Some acc.observed in
  let notification =
    if stream_output then
      match process_id with
      | Some id ->
          Some
            (J.Object
               [
                 ("processId", J.String id);
                 ("stream", J.String stream);
                 ("deltaBase64", J.String (base64_encode capped));
                 ("capReached", J.Bool cap_reached);
               ])
      | None -> None
    else (
      Buffer.add_string acc.buffer capped;
      None)
  in
  (notification, cap_reached)

(* bytes_to_string_smart, lossy arm: invalid UTF-8 bytes become
   U+FFFD; valid sequences pass through. *)
let bytes_to_string_smart bytes =
  let n = String.length bytes in
  let buf = Buffer.create n in
  let replacement = "\239\191\189" in
  let rec loop i =
    if i < n then
      let c = Char.code bytes.[i] in
      let width =
        if c < 0x80 then 1
        else if c >= 0xC2 && c <= 0xDF then 2
        else if c >= 0xE0 && c <= 0xEF then 3
        else if c >= 0xF0 && c <= 0xF4 then 4
        else 0
      in
      let valid =
        width > 0 && i + width <= n
        &&
        let rec cont j =
          j >= width
          || (let cc = Char.code bytes.[i + j] in
              cc >= 0x80 && cc <= 0xBF && cont (j + 1))
        in
        cont 1
      in
      if valid then (
        Buffer.add_substring buf bytes i width;
        loop (i + width))
      else (
        Buffer.add_string buf replacement;
        loop (i + 1))
  in
  loop 0;
  Buffer.contents buf

let output_finish acc = bytes_to_string_smart (Buffer.contents acc.buffer)

(* ---------- mcp_processor.rs ---------- *)

let mcp_thread_id_meta_key = "threadId"
let codex_apps_mcp_server_name = "codex_apps"
let mcp_connection_lease_meta_key = "x-codex-mcp-connection-lease"

let mcp_refresh_error err =
  E.internal_error ("failed to refresh MCP servers: " ^ err)

let mcp_load_global_config_error err =
  E.internal_error ("failed to reload config: " ^ err)

let is_uuid_like s =
  let n = String.length s in
  n = 36
  && List.for_all
       (fun i -> s.[i] = '-')
       [ 8; 13; 18; 23 ]
  && String.for_all
       (fun c ->
         c = '-'
         || (c >= '0' && c <= '9')
         || (c >= 'a' && c <= 'f')
         || (c >= 'A' && c <= 'F'))
       s

(* load_thread: unparseable id, missing thread, and a thread that
   was replaced/removed or shut down while waiting for the MCP
   request guard all collapse to invalid_request; the last two share
   the not-found wording. *)
let mcp_load_thread_decide ~thread_id ~found ~registration_current
    ~has_shutdown =
  if not (is_uuid_like thread_id) then
    Error
      (E.invalid_request
         ("invalid thread id: invalid length: expected 36 characters, \
           found "
         ^ string_of_int (String.length thread_id)))
  else if not found then
    Error (E.invalid_request ("thread not found: " ^ thread_id))
  else if (not registration_current) || has_shutdown then
    Error (E.invalid_request ("thread not found: " ^ thread_id))
  else Ok ()

type mcp_oauth_login_facts = {
  oauth_name : string;
  oauth_key : string;
  oauth_thread_id : string option;
  oauth_storage_error : string option;
  oauth_server_found : bool;
  oauth_agent_plugin : bool;
  oauth_enterprise : bool;
  oauth_xaa_enabled : bool;
  oauth_server_enabled : bool;
  oauth_ema_transport_error : string option;
  oauth_client_registration_present : bool;
  oauth_ema_scope_present : bool;
  oauth_idp_present : bool;
  oauth_ema_registration_present : bool;
  oauth_http_resolve_error : string option;
  oauth_streamable_http : bool;
  oauth_scopes_present : bool;
  oauth_server_scopes_present : bool;
  oauth_callback_resolve_error : string option;
  oauth_login_error : string option;
}

(* mcp_server_oauth_login_response gate order: storage mode, server
   existence (by resolved key), then the enterprise chain
   (thread, xaa, enabled, transport, clientRegistration, scope,
   IdP, registration, http client) or the legacy chain (streamable
   HTTP only, http client, scope discovery iff neither side set
   scopes, callback resolution, login). *)
let mcp_oauth_login_decide facts =
  let name = facts.oauth_name in
  match facts.oauth_storage_error with
  | Some err -> Error (E.invalid_request err)
  | None ->
      if not facts.oauth_server_found then
        Error
          (E.invalid_request
             (Printf.sprintf "No MCP server named '%s' found."
                facts.oauth_key))
      else
        let redirect_mode =
          if facts.oauth_agent_plugin then "agentPluginV1" else "legacy"
        in
        if facts.oauth_enterprise then
          if facts.oauth_thread_id = None then
            Error
              (E.invalid_request
                 "enterprise MCP login requires a connected thread")
          else if not facts.oauth_xaa_enabled then
            Error
              (E.invalid_request
                 "enterprise MCP authentication requires \
                  `[features].use_xaa = true`")
          else if not facts.oauth_server_enabled then
            Error
              (E.invalid_request
                 (Printf.sprintf "MCP server '%s' is disabled." name))
          else
            match facts.oauth_ema_transport_error with
            | Some reason ->
                Error
                  (E.invalid_request
                     (Printf.sprintf "MCP server '%s' %s" name reason))
            | None ->
                if facts.oauth_client_registration_present then
                  Error
                    (E.invalid_request
                       "enterprise MCP login uses the configured \
                        enterprise client and does not support \
                        clientRegistration overrides")
                else if not facts.oauth_ema_scope_present then
                  Error
                    (E.invalid_request
                       "enterprise MCP authentication requires a \
                        signed-in Codex user and workspace")
                else if not facts.oauth_idp_present then
                  Error
                    (E.invalid_request
                       (Printf.sprintf
                          "MCP server '%s' has no configured enterprise \
                           IdP"
                          name))
                else if not facts.oauth_ema_registration_present then
                  Error
                    (E.invalid_request
                       (Printf.sprintf
                          "MCP server '%s' has no validated enterprise \
                           registration"
                          name))
                else
                  match facts.oauth_http_resolve_error with
                  | Some err ->
                      Error
                        (E.internal_error
                           ("failed to resolve MCP server runtime: "
                           ^ err))
                  | None -> Ok (redirect_mode, `Enterprise, false)
        else if not facts.oauth_streamable_http then
          Error
            (E.invalid_request
               "OAuth login is only supported for streamable HTTP \
                servers.")
        else
          match facts.oauth_http_resolve_error with
          | Some err ->
              Error
                (E.internal_error
                   ("failed to resolve MCP server runtime: " ^ err))
          | None -> (
              let discover_scopes =
                (not facts.oauth_scopes_present)
                && not facts.oauth_server_scopes_present
              in
              match facts.oauth_callback_resolve_error with
              | Some err ->
                  Error
                    (E.internal_error
                       ("failed to resolve MCP OAuth callback: " ^ err))
              | None -> (
                  match facts.oauth_login_error with
                  | Some err ->
                      Error
                        (E.internal_error
                           (Printf.sprintf
                              "failed to login to MCP server '%s': %s"
                              name err))
                  | None -> Ok (redirect_mode, `Legacy, discover_scopes)))

let mcp_oauth_client_registration = function
  | None -> "auto"
  | Some "auto" -> "auto"
  | Some "cimd" -> "cimd"
  | Some "dcr" -> "dcr"
  | Some other -> other

(* Completion task: runtime invalidation only on legacy success; the
   completed notification always fires with success/error. *)
let mcp_oauth_completion ~enterprise = function
  | Ok () -> (true, None, not enterprise)
  | Error err -> (false, Some err, false)

let mcp_oauth_completed_notification ~name ~thread_id ~login_id
    ~success ~error =
  J.Object
    [
      ("name", J.String name);
      ("threadId", J.opt_string thread_id);
      ("loginId", J.String login_id);
      ("success", J.Bool success);
      ("error", J.opt_string error);
    ]

(* list_mcp_server_status: detail defaults to Full; environmentId
   without (threadId + serverName) is rejected in the general path;
   the single-server thread path bypasses that check. *)
let mcp_status_detail = function
  | None -> "full"
  | Some "toolsAndAuthOnly" -> "toolsAndAuthOnly"
  | Some _ -> "full"

let mcp_status_environment_gate ~thread_present ~server_name_present
    ~environment_present =
  if thread_present && server_name_present then Ok `Single_server
  else if environment_present then
    Error
      (E.invalid_request "environmentId requires serverName and threadId")
  else Ok `General

(* status_page: filter to the selected key, sort, dedupe, then
   cursor/limit page; limit defaults to the total and is at least 1;
   next_cursor is the end offset iff more remain. *)
let mcp_status_page ~keys ~selected ~cursor ~limit =
  let keys =
    keys
    |> List.filter (fun key ->
           match selected with None -> true | Some sel -> key = sel)
    |> List.sort String.compare
    |> dedupe_preserving_order
  in
  let total = List.length keys in
  let start_result =
    match cursor with
    | None -> Ok 0
    | Some cursor -> (
        match int_of_string_opt cursor with
        | Some n when n >= 0 -> Ok n
        | _ ->
            Error
              (E.invalid_request ("invalid cursor: " ^ cursor)))
  in
  match start_result with
  | Error _ as err -> err
  | Ok start ->
      if start > total then
        Error
          (E.invalid_request
             (Printf.sprintf "cursor %d exceeds total MCP servers %d"
                start total))
      else
        let limit =
          match limit with None -> total | Some limit -> max 1 limit
        in
        let end_ = min total (start + limit) in
        let page =
          keys
          |> List.filteri (fun i _ -> i >= start && i < end_)
        in
        Ok (page, if end_ < total then Some (string_of_int end_) else None)

let mcp_status_plugin_id = function
  | `Plugin id | `Selected_plugin id -> Some id
  | `Config | `Compatibility | `Extension -> None

(* http_origin: only http/https URLs contribute an origin, serialized
   as scheme://host[:port] with default ports dropped. *)
let mcp_http_origin url =
  let parse prefix default_port =
    if starts_with prefix url then
      let rest =
        String.sub url (String.length prefix)
          (String.length url - String.length prefix)
      in
      let authority =
        match String.index_opt rest '/' with
        | Some i -> String.sub rest 0 i
        | None -> rest
      in
      if authority = "" then None
      else
        let authority =
          match String.rindex_opt authority ':' with
          | Some i ->
              let port =
                String.sub authority (i + 1)
                  (String.length authority - i - 1)
              in
              if port = string_of_int default_port then
                String.sub authority 0 i
              else authority
          | None -> authority
        in
        Some (prefix ^ authority)
    else None
  in
  match parse "https://" 443 with
  | Some _ as origin -> origin
  | None -> parse "http://" 80

(* connector_id tool filter: meta connector_id or connectorId. *)
let mcp_tool_matches_connector ~connector_id meta =
  match meta with
  | Some (J.Object fields) ->
      List.exists
        (fun key ->
          match List.assoc_opt key fields with
          | Some (J.String value) -> value = connector_id
          | _ -> false)
        [ "connector_id"; "connectorId" ]
  | _ -> false

(* read_mcp_resource validation order: codex_apps origin/environment
   conflict, reserved meta keys (first in iteration order),
   connector restriction injection, target shape, then thread
   routing (originCallId requires threadId). *)
let mcp_resource_reserved_key ~is_codex_apps meta =
  List.find_map
    (fun (key, value) ->
      match key with
      | "x-codex-turn-metadata" | "threadId" ->
          Some key
      | k when k = mcp_connection_lease_meta_key -> Some k
      | "connector_id" | "link_id" when is_codex_apps -> Some key
      | "_codex_apps"
        when is_codex_apps
             && (match value with
                 | J.Object fields -> List.mem_assoc "resource_uri" fields
                 | _ -> false) ->
          Some "_codex_apps.resource_uri"
      | _ -> None)
    meta

type mcp_resource_read_facts = {
  res_server : string;
  res_origin_call_id : string option;
  res_environment_id : string option;
  res_meta : (string * J.t) list;
  res_connector_id : string option;
  res_target : (string * string option) option;
  res_thread_id : string option;
}

let trim s =
  let n = String.length s in
  let rec first i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n') then
      first (i + 1)
    else i
  in
  let rec last i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t' || s.[i - 1] = '\n')
    then last (i - 1)
    else i
  in
  let a = first 0 and b = last n in
  if b <= a then "" else String.sub s a (b - a)

let mcp_resource_read_decide facts =
  let is_codex_apps = facts.res_server = codex_apps_mcp_server_name in
  if
    is_codex_apps && facts.res_origin_call_id <> None
    && facts.res_environment_id <> None
  then
    Error
      (E.invalid_request
         "originCallId requires the unscoped codex_apps registration")
  else
    match mcp_resource_reserved_key ~is_codex_apps facts.res_meta with
    | Some key ->
        Error
          (E.invalid_request
             ("reserved resource read metadata key: " ^ key))
    | None ->
        let inject_connector_restriction =
          facts.res_connector_id <> None
          && ((not is_codex_apps) || facts.res_origin_call_id = None)
        in
        let target_result =
          match (facts.res_origin_call_id, facts.res_target) with
          | None, Some (connector_id, link_id) ->
              if
                (not is_codex_apps)
                || facts.res_environment_id <> None
                || trim connector_id = ""
                || (match link_id with
                    | Some id -> trim id = ""
                    | None -> false)
              then
                Error
                  (E.invalid_request
                     "target requires unscoped codex_apps, a \
                      connectorId, and a nonblank linkId or null")
              else Ok true
          | _ -> Ok false
        in
        (match target_result with
         | Error _ as err -> err
         | Ok apply_target ->
             if facts.res_thread_id <> None then
               (* origin call routing only survives for codex_apps *)
               Ok
                 ( `Thread,
                   inject_connector_restriction,
                   apply_target,
                   if is_codex_apps then facts.res_origin_call_id
                   else None )
             else if facts.res_origin_call_id <> None then
               Error
                 (E.invalid_request "originCallId requires threadId")
             else
               Ok
                 (`Global, inject_connector_restriction, apply_target, None))

let mcp_resource_connector_restriction_meta connector_id =
  ( "x-codex-turn-metadata",
    J.Object
      [
        ( "mcp_request_meta",
          J.Object
            [
              ( "selected_connector_ids",
                J.Array [ J.String connector_id ] );
            ] );
      ] )

(* send_mcp_resource_read_response: operation error mapping first,
   then response deserialization, then origin_call_id stamping. *)
let mcp_operation_error = function
  | `Rmcp (code, message, data) ->
      J.Object
        [
          ("code", J.int code);
          ("message", J.String message);
          ("data", Option.value data ~default:J.Null);
        ]
  | `Other message -> E.internal_error message

let mcp_resource_read_response ~result ~origin_call_id =
  match result with
  | Error err -> Error (mcp_operation_error err)
  | Ok (J.Object fields) ->
      let fields =
        List.filter (fun (key, _) -> key <> "originCallId") fields
      in
      Ok
        (J.Object
           (fields @ [ ("originCallId", J.opt_string origin_call_id) ]))
  | Ok _ ->
      Error
        (E.internal_error
           "failed to deserialize MCP resource read response: invalid \
            type")

(* with_mcp_tool_call_thread_id_meta: object meta gets threadId
   inserted/overwritten, absent meta becomes a fresh object, any
   other JSON value passes through untouched. *)
let with_mcp_tool_call_thread_id_meta meta thread_id =
  match meta with
  | Some (J.Object fields) ->
      let fields =
        List.filter (fun (key, _) -> key <> mcp_thread_id_meta_key) fields
      in
      Some
        (J.Object
           (fields @ [ (mcp_thread_id_meta_key, J.String thread_id) ]))
  | None ->
      Some (J.Object [ (mcp_thread_id_meta_key, J.String thread_id) ])
  | other -> other

(* call_mcp_server_tool order: load thread, direct-input gate, meta
   stamping, detached spawn. *)
let mcp_tool_call_decide ~thread_loaded ~direct_input_error =
  if not thread_loaded then `Load_thread_error
  else
    match direct_input_error with
    | Some err -> `Direct_input_error err
    | None -> `Spawn
