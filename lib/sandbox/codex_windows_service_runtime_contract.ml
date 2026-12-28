(* Windows sandbox service runtime contract, provisioning IPC
   precision, and seatbelt/windows platform spawn refusal
   precision (sandbox side). Transcription only: no SCM, pipe,
   token, process or platform API runs here. 12h hard rule to
   2026-12-24 07:36 CST; seatbelt/windows/MXC arms are P2
   parameter semantics (OCCX-057/058).

   Upstream files (codex 52baeae) re-read for the wordings and
   orderings no earlier sandbox module carried verbatim:
   windows-sandbox-service/src/service.rs (406, SCM registration,
   service state, event logs), windows-sandbox-service/src/ipc.rs
   (405, authenticated local IPC), sandboxing/src/windows.rs
   (458, WindowsToken prepare + overrides resolve),
   sandboxing/src/spawn.rs (156, spawn_process dispatch),
   sandboxing/src/seatbelt.rs (1034, spawn argv tail),
   mxc-sandbox/src/lib.rs (managed-networking refusal).
   Earlier rounds transcribed the lifecycle/overrides/spawn
   shapes (Codex_windows_sandbox_service_lifecycle,
   Codex_sandbox_summary_debug_service, Codex_seatbelt_windows,
   Codex_platform_spawn, Codex_platform_spawn_pipeline,
   Codex_platform_host); this module pins the remaining exact
   contexts, SDDL strings, event ids, truncation bounds and
   first-failure orders.

   Reuse (copy-style, no ocaml_opencode_lib link): host platform
   and seatbelt argv shape from Codex_platform_spawn, sandbox
   type spellings from Codex_sandbox_manager, service lifecycle
   decisions from Codex_windows_sandbox_service_lifecycle.
   ococ checked: no SCM service, named-pipe provisioning or
   seatbelt/windows spawn equivalent exists to carry over.
   Verbatim-copy registration: SDDL strings, event messages,
   error contexts and bounds below are copied 1:1 from
   upstream; no credential value appears (policy diagnostics
   deliberately carry only service-owned labels). *)

(* ---- 0. shared helpers ---- *)

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let is_control_char c =
  let code = Char.code c in
  code < 0x20 || code = 0x7f

(* Rust char::is_control over the byte string, approximated on
   ASCII: control bytes become spaces in event/response text. *)
let replace_control_with_space s =
  String.map (fun c -> if is_control_char c then ' ' else c) s

(* UTF-16 code-unit count of a UTF-8 string: BMP scalar = 1,
   astral scalar = 2 (surrogate pair), invalid byte = 1. *)
let utf16_unit_count s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then acc
    else
      let b = Char.code s.[i] in
      if b < 0x80 then go (i + 1) (acc + 1)
      else if b < 0xe0 then go (i + 2) (acc + 1)
      else if b < 0xf0 then go (i + 3) (acc + 1)
      else go (i + 4) (acc + 2)
  in
  go 0 0

(* ---- 1. service.rs: event ids and bounds ---- *)

let event_service_started = 1000
let event_service_stop_requested = 1001
let event_service_stopped = 1002
let event_service_failed = 1003
let event_provisioning_succeeded = 2000
let event_provisioning_failed = 2001
let event_request_rejected = 2002
let event_cleanup_started = 3002
let event_cleanup_finished = 3003
let event_cleanup_detail = 3004
let max_event_message_units = 1024
let default_event_source = "CodexSandboxService"

let event_ids =
  [ event_service_started; event_service_stop_requested;
    event_service_stopped; event_service_failed;
    event_provisioning_succeeded; event_provisioning_failed;
    event_request_rejected; event_cleanup_started;
    event_cleanup_finished; event_cleanup_detail ]

(* ---- 2. service.rs: run() dispatcher registration ---- *)

let dispatcher_already_initialized_wording =
  "the service dispatcher was already initialized"

let start_dispatcher_context = "start the Windows service dispatcher"

(* run() order: resolve service name, build state (pipe name,
   shutdown/uninstalling false, START_PENDING, stop_requested
   false), OnceLock set or the already-initialized error, then
   StartServiceCtrlDispatcherW over a two-entry table whose
   second entry is null name + no proc; a 0 return is the last
   OS error with the dispatcher context. The name buffer and
   table stay alive until the dispatcher returns. *)
let service_run_steps =
  [ "windows_sandbox_service_name()?";
    "ServiceState { pipe_name, shutdown=false, uninstalling=false, \
     current_status=SERVICE_START_PENDING, stop_requested=false }";
    "SERVICE_STATE.set(state) or already-initialized error";
    "service name encode_utf16 + NUL";
    "SERVICE_TABLE_ENTRYW [ {name, service_main}; {null, None} ]";
    "StartServiceCtrlDispatcherW(table); 0 -> last_os_error context" ]

(* Debug-only foreground mode: enable foreground identity, run
   IPC with a fresh shutdown flag, print listening line. *)
let foreground_listening_format = "%s listening on %s"

let foreground_steps =
  [ "package_identity::enable_foreground_mode()";
    "ipc::run(shutdown=false, on_ready=print listening, \
     foreground_owner, on_session_change=Ok)" ]

(* ---- 3. service.rs: service_main stop-reason selection ---- *)

type service_stop_reason =
  | Stop_starting
  | Stop_registration_interrupted
  | Stop_startup_failed
  | Stop_broker_failed
  | Stop_runtime_reason of string

(* service_main: no state -> return silently. Starting is
   recorded with hresult 0 before the inner run. On error the
   reason is RegistrationInterrupted when the error is that
   type, else StartupFailed while still START_PENDING, else
   BrokerFailed; the reason records fatal_error_hresult, an
   EVENT_SERVICE_FAILED log and an eprintln follow, and
   STOPPED/ERROR_SERVICE_SPECIFIC_ERROR is reported only when
   a status handle exists. *)
let service_main_error_reason ~is_registration_interrupted
    ~current_status_is_start_pending =
  if is_registration_interrupted then Stop_registration_interrupted
  else if current_status_is_start_pending then Stop_startup_failed
  else Stop_broker_failed

let service_fatal_log_format =
  "The Codex sandbox service encountered a fatal error: %s"

let service_failed_eprintln_format = "%s failed: %s"
let service_stopped_message = "The Codex sandbox service has stopped."

(* service_main_inner order: register control handler (null ->
   context), OnceLock status handle (already-registered
   error), report START_PENDING/NO_ERROR, harden DACL, build
   package lifecycle over the uninstalling flag, run runtime
   lifecycle, record its reason with hresult 0, log stopped,
   report STOPPED/NO_ERROR. *)
let register_handler_context = "register the service control handler"

let status_handle_already_registered_wording =
  "the service status handle was already registered"

let service_main_inner_steps =
  [ "RegisterServiceCtrlHandlerExW(name, service_control_handler, null)";
    "status_handle.set(token) or already-registered error";
    "report_status(SERVICE_START_PENDING, NO_ERROR)";
    "harden_service_dacl(name)";
    "PackageLifecycle::new(uninstalling.clone())";
    "runtime_lifecycle::run(state, package_lifecycle)";
    "reason.record(0)";
    "log_information(EVENT_SERVICE_STOPPED, stopped message)";
    "report_status(SERVICE_STOPPED, NO_ERROR)" ]

(* ---- 4. service.rs: DACL hardening ---- *)

(* SYSTEM and elevated administrators control the service;
   other users can query or start it for setup. *)
let service_dacl_sddl = "D:(A;;GA;;;SY)(A;;GA;;;BA)(A;;CCLCSWRPLORC;;;AU)"
let create_service_permissions_context = "create sandbox service permissions"
let read_service_policy_context = "read sandbox service policy"
let set_service_permissions_context = "set sandbox service permissions"

(* Convert SDDL (SDDL_REVISION_1) or create-context error; read
   DACL and require present + non-null or read-context error;
   SetNamedSecurityInfoW(SE_SERVICE, DACL_SECURITY_INFORMATION)
   nonzero status becomes from_raw_os_error with set-context;
   LocalFree(descriptor) runs on every path after conversion. *)
let harden_dacl_steps =
  [ "ConvertStringSecurityDescriptorToSecurityDescriptorW(SDDL, \
     SDDL_REVISION_1)";
    "GetSecurityDescriptorDacl; present=0 or acl=null -> read context";
    "SetNamedSecurityInfoW(name, SE_SERVICE, \
     DACL_SECURITY_INFORMATION, null, null, acl, null)";
    "LocalFree(descriptor) always" ]

type dacl_failure = Dacl_convert_failed | Dacl_read_failed | Dacl_set_failed

let dacl_failure_context = function
  | Dacl_convert_failed -> create_service_permissions_context
  | Dacl_read_failed -> read_service_policy_context
  | Dacl_set_failed -> set_service_permissions_context

(* ---- 5. service.rs: fatal hresult selection ---- *)

type error_cause =
  | Cause_windows_core_error of int
  | Cause_io_error of int option
  | Cause_other

(* Never stringify an error: contexts can contain paths,
   accounts or credentials. Walk the chain; a windows core
   error contributes its code, an io error its raw OS error
   mapped through HRESULT::from_win32; first match wins;
   default 0. *)
let hresult_from_win32 code =
  if code <= 0 then code else 0x80070000 lor (code land 0xffff)

let fatal_error_hresult causes =
  let rec go = function
    | [] -> 0
    | Cause_windows_core_error code :: _ -> code
    | Cause_io_error (Some code) :: _ -> hresult_from_win32 code
    | Cause_io_error None :: rest -> go rest
    | Cause_other :: rest -> go rest
  in
  go causes

(* ---- 6. service.rs: control handler ---- *)

type service_control =
  | Control_stop
  | Control_shutdown
  | Control_interrogate
  | Control_session_change
  | Control_other of int

type control_outcome = {
  control_return : string;
  control_sets_stop_requested : bool;
  control_sets_shutdown : bool;
  control_reports_stop_pending : bool;
  control_logs_stop_requested : bool;
  control_wakes_listener : bool;
}

let no_error_name = "NO_ERROR"
let error_call_not_implemented_name = "ERROR_CALL_NOT_IMPLEMENTED"
let stop_requested_message = "The Codex sandbox service was asked to stop."

let status_report_failed_message =
  "The Codex sandbox service could not report its current status."

(* No state -> ERROR_CALL_NOT_IMPLEMENTED for every control.
   STOP sets stop_requested (Release) before the shutdown swap;
   SHUTDOWN does not. Only the first swap winner reports
   STOP_PENDING, logs EVENT_SERVICE_STOP_REQUESTED and wakes
   the listener; repeat stop/shutdown still returns NO_ERROR.
   INTERROGATE re-reports the current status and logs
   EVENT_SERVICE_FAILED on failure. SESSIONCHANGE only wakes.
   Anything else is ERROR_CALL_NOT_IMPLEMENTED. *)
let control_handler_decision ~has_state ~shutdown_already_set control =
  let idle =
    { control_return = error_call_not_implemented_name;
      control_sets_stop_requested = false; control_sets_shutdown = false;
      control_reports_stop_pending = false;
      control_logs_stop_requested = false; control_wakes_listener = false }
  in
  if not has_state then idle
  else
    match control with
    | Control_stop | Control_shutdown ->
        let first = not shutdown_already_set in
        { control_return = no_error_name;
          control_sets_stop_requested = (control = Control_stop);
          control_sets_shutdown = true;
          control_reports_stop_pending = first;
          control_logs_stop_requested = first;
          control_wakes_listener = first }
    | Control_interrogate ->
        { idle with control_return = no_error_name }
    | Control_session_change ->
        { idle with
          control_return = no_error_name; control_wakes_listener = true }
    | Control_other _ -> idle

let unable_to_report_shutdown_format =
  "unable to report service shutdown: %s"

let unable_to_report_current_format =
  "unable to report the current service status: %s"

(* wake_listener spawns a thread running ipc::wake with the
   is-stopped predicate current_status == SERVICE_STOPPED. *)
let wake_listener_steps =
  [ "thread::spawn"; "ipc::wake(pipe_name, current_status == SERVICE_STOPPED)" ]

(* ---- 7. service.rs: event log writing ---- *)

type event_log_type = Event_information | Event_error

(* Source is the service name when state exists, else
   CodexSandboxService. RegisterEventSourceW failure eprintlns
   and returns. Control chars become spaces; text is truncated
   by UTF-16 units at 1024 without splitting a surrogate pair
   (a character that would exceed the cap ends the loop);
   ReportEventW carries one string, category 0, no user SID,
   no binary data; failure eprintlns with the event id;
   DeregisterEventSource always runs after a successful open. *)
let event_source_name ~service_name =
  match service_name with Some name -> name | None -> default_event_source

let event_message_truncate message =
  let cleaned = replace_control_with_space message in
  let n = String.length cleaned in
  let rec go i units =
    if i >= n then String.sub cleaned 0 i
    else
      let b = Char.code cleaned.[i] in
      let width, char_units =
        if b < 0x80 then (1, 1)
        else if b < 0xe0 then (2, 1)
        else if b < 0xf0 then (3, 1)
        else (4, 2)
      in
      if units + char_units > max_event_message_units then
        String.sub cleaned 0 i
      else go (i + width) (units + char_units)
  in
  go 0 0

let unable_to_open_event_log_format =
  "unable to open the Windows event log: %s"

let unable_to_write_event_format =
  "unable to write a Windows event-log entry (event %d)"

let report_event_shape =
  [ "ReportEventW(log, type, category=0, event_id, user_sid=null, \
     strings=1, data_size=0, strings_ptr, raw_data=null)";
    "DeregisterEventSource(log)" ]

(* ---- 8. service.rs: report_status fields ---- *)

type service_status =
  | Status_start_pending
  | Status_running
  | Status_stop_pending
  | Status_stopped

let status_name = function
  | Status_start_pending -> "SERVICE_START_PENDING"
  | Status_running -> "SERVICE_RUNNING"
  | Status_stop_pending -> "SERVICE_STOP_PENDING"
  | Status_stopped -> "SERVICE_STOPPED"

let status_handle_not_registered_context =
  "the service status handle was not registered"

let update_status_context = "update the Windows service status"
let error_service_specific_error = 1066

type status_report = {
  report_service_type : string;
  report_controls_accepted : string list;
  report_specific_exit_code : int;
  report_check_point : int;
  report_wait_hint_ms : int;
}

(* dwServiceType is always SERVICE_WIN32_OWN_PROCESS; controls
   (STOP|SHUTDOWN|SESSIONCHANGE) are accepted only while
   RUNNING; the specific exit code is 1 exactly when the win32
   code is ERROR_SERVICE_SPECIFIC_ERROR; pending states get
   check point 1 and wait hint 10_000, others 0/0. The current
   status atomic is stored (Release) only after SetServiceStatus
   succeeds; a 0 return is the last OS error with context. *)
let status_report_fields status ~win32_exit_code =
  let is_pending =
    status = Status_start_pending || status = Status_stop_pending
  in
  { report_service_type = "SERVICE_WIN32_OWN_PROCESS";
    report_controls_accepted =
      (if status = Status_running then
         [ "SERVICE_ACCEPT_STOP"; "SERVICE_ACCEPT_SHUTDOWN";
           "SERVICE_ACCEPT_SESSIONCHANGE" ]
       else []);
    report_specific_exit_code =
      (if win32_exit_code = error_service_specific_error then 1 else 0);
    report_check_point = (if is_pending then 1 else 0);
    report_wait_hint_ms = (if is_pending then 10_000 else 0) }

(* ---- 9. ipc.rs: bounds and pipe descriptor ---- *)

let max_request_bytes = 4096
let max_response_message_bytes = 512
let request_idle_timeout_secs = 5
let pipe_user_access = "0x0012019b"
let response_close_wait_secs = 1
let response_poll_ms = 10
let wake_retry_ms = 25
let request_poll_ms = 25

(* Protected DACL: sandbox SID denied generic-all first, then
   SYSTEM and administrators generic-all, interactive users the
   fixed pipe access mask. *)
let pipe_security_descriptor sandbox_sid =
  Printf.sprintf "D:P(D;;GA;;;%s)(A;;GA;;;SY)(A;;GA;;;BA)(A;;%s;;;IU)"
    sandbox_sid pipe_user_access

(* ServiceUnavailable displays its static reason verbatim and
   means: the service cannot complete this request; the
   interactive setup helper may still work. *)
let service_unavailable_display reason = reason

(* ---- 10. ipc.rs: run loop order ---- *)

(* Shutdown already set -> Ok before opening the listener.
   Open listener, publish readiness (context), then loop:
   refresh session before blocking (context "refresh the
   recorded sandbox owner"), accept, refresh again (context
   "restore the signed-in user's uninstall listener") and
   never dispatch an accepted connection after cleanup stops
   the listener, skip disconnected wakeups, authorize the
   client process (failure disconnects and continues), handle
   the request, map the result (RegistrationInterrupted
   propagates, ServiceUnavailable -> Unavailable response,
   other errors eprintln + Error response), frame with the
   protocol version, write response, break on shutdown, else
   refresh the listener. *)
let publish_readiness_context = "publish provisioning listener readiness"
let refresh_owner_context = "refresh the recorded sandbox owner"

let restore_uninstall_listener_context =
  "restore the signed-in user's uninstall listener"

let provisioning_request_failed_format =
  "sandbox provisioning request failed: %s"

let ipc_run_steps =
  [ "if shutdown { return Ok(()) }";
    "ProvisioningListener::open()?";
    "on_ready() with publish-readiness context";
    "while refresh_session(refresh-owner context)";
    "accept_pipe_connection(listener.pipe)";
    "refresh_session(restore-uninstall-listener context) or break";
    "Disconnected -> continue";
    "authorize_client_process or DisconnectNamedPipe + continue";
    "handle_request(pipe, authorized, sandbox_sid, shutdown)";
    "map result to response (interrupted propagates)";
    "FramedProvisioningMessage { version, ProvisionSandboxResponse }";
    "write_response(pipe, response, shutdown)";
    "if shutdown { break }";
    "listener = listener.refresh()?" ]

type request_result_class =
  | Result_response
  | Result_registration_interrupted
  | Result_service_unavailable
  | Result_other_error

type response_class =
  | Response_payload
  | Response_propagate_error
  | Response_unavailable
  | Response_error_message

let response_class_of_result = function
  | Result_response -> Response_payload
  | Result_registration_interrupted -> Response_propagate_error
  | Result_service_unavailable -> Response_unavailable
  | Result_other_error -> Response_error_message

(* refresh_session: shutdown before or after the callback
   yields false; the callback error propagates. *)
let refresh_session_decision ~shutdown_before ~shutdown_after =
  if shutdown_before then `Stopped
  else if shutdown_after then `Stopped_after_callback
  else `Continue

(* ---- 11. ipc.rs: write_response and error truncation ---- *)

let serialize_response_context = "serialize sandbox provisioning response"

(* Serialize the frame (context on failure), WriteFile once;
   only when the write succeeds, wait up to 1s for the client
   to close: poll PeekNamedPipe every 10ms, stop early on
   shutdown or when peek fails (client gone). A failed write
   is not an error here -- the function still returns Ok. *)
let write_response_steps =
  [ "write_provisioning_frame(frame, response) with serialize context";
    "WriteFile(pipe, frame) once";
    "if sent: deadline = now + 1s";
    "while !shutdown && now < deadline: PeekNamedPipe or break; \
     sleep 10ms";
    "Ok(()) even when WriteFile failed" ]

(* response_error_message: alternate-format error text, control
   chars to spaces, truncated so UTF-8 length stays within
   512 bytes without splitting a character. *)
let response_error_message message =
  let cleaned = replace_control_with_space message in
  let n = String.length cleaned in
  let rec go i =
    if i >= n then cleaned
    else
      let b = Char.code cleaned.[i] in
      let width =
        if b < 0x80 then 1 else if b < 0xe0 then 2
        else if b < 0xf0 then 3 else 4
      in
      if i + width > max_response_message_bytes then
        String.sub cleaned 0 i
      else go (i + width)
  in
  go 0

(* ---- 12. ipc.rs: accept and wake ---- *)

type accept_outcome =
  | Accept_connected
  | Accept_disconnected
  | Accept_error of string

let reset_disconnected_context = "reset disconnected provisioning client"
let accept_client_context = "accept provisioning client"

(* ConnectNamedPipe nonzero -> Connected. ERROR_PIPE_CONNECTED
   -> Connected. ERROR_NO_DATA / ERROR_BROKEN_PIPE -> reset by
   DisconnectNamedPipe; a reset failure is an error unless it
   is ERROR_PIPE_NOT_CONNECTED; then Disconnected. Anything
   else is from_raw_os_error with the accept context. *)
let accept_decision ~connect_succeeded ~last_error_name
    ~reset_error_name =
  if connect_succeeded then Accept_connected
  else
    match last_error_name with
    | "ERROR_PIPE_CONNECTED" -> Accept_connected
    | "ERROR_NO_DATA" | "ERROR_BROKEN_PIPE" -> (
        match reset_error_name with
        | None -> Accept_disconnected
        | Some "ERROR_PIPE_NOT_CONNECTED" -> Accept_disconnected
        | Some _ -> Accept_error reset_disconnected_context)
    | _ -> Accept_error accept_client_context

(* wake: CreateFileW(pipe, GENERIC_WRITE, share 0, OPEN_EXISTING)
   in a loop until is_stopped; success closes the handle and
   returns; failure sleeps 25ms because a disconnected instance
   cannot accept the wakeup until ConnectNamedPipe runs. *)
let wake_steps =
  [ "while !is_stopped()";
    "CreateFileW(pipe_name, GENERIC_WRITE, 0, null, OPEN_EXISTING, 0, \
     null)";
    "valid handle -> CloseHandle; return";
    "sleep 25ms and retry" ]

(* ---- 13. ipc.rs: handle_request frame validation ---- *)

let service_stopping_wording = "service is stopping"
let request_timed_out_wording = "provisioning request timed out"
let inspect_request_context = "inspect provisioning request"
let read_request_context = "read provisioning request"
let request_exceeds_limit_wording = "provisioning request exceeds size limit"
let empty_request_wording = "provisioning client sent an empty request"

let exactly_one_frame_wording =
  "provisioning requests must contain exactly one IPC frame"

let machine_policy_context =
  "requested sandbox settings violate administrator-controlled \
   machine policy"

type frame_decision =
  | Frame_complete
  | Frame_wait_more
  | Frame_reject of string

(* Poll loop with a 5s idle deadline: shutdown first, then
   deadline, then PeekNamedPipe (inspect context), available
   beyond the remaining 4096 budget rejects, ReadFile (read
   context), zero read rejects as empty, then once 4 bytes are
   present the little-endian payload length must fit
   4096-4 and the total must be exactly one frame -- more
   rejects, equal completes, less keeps polling every 25ms. *)
let frame_decision ~shutdown ~past_deadline ~available
    ~request_length ~payload_length =
  if shutdown then Frame_reject service_stopping_wording
  else if past_deadline then Frame_reject request_timed_out_wording
  else if available > max_request_bytes - request_length then
    Frame_reject request_exceeds_limit_wording
  else
    match payload_length with
    | None -> Frame_wait_more
    | Some payload ->
        if payload > max_request_bytes - 4 then
          Frame_reject request_exceeds_limit_wording
        else if request_length > 4 + payload then
          Frame_reject exactly_one_frame_wording
        else if request_length = 4 + payload then Frame_complete
        else Frame_wait_more

let frame_payload_length_le bytes =
  match bytes with
  | [ a; b; c; d ] -> a lor (b lsl 8) lor (c lsl 16) lor (d lsl 24)
  | _ -> 0

(* After the frame: validate_request, authenticate_client;
   a policy error that is a config parse error answers
   Unavailable (defer to the elevated helper), any other
   policy error logs EVENT_REQUEST_REJECTED with the redacted
   diagnostic and returns with the machine-policy context;
   success runs provisioning. Authentication and policy
   rejections remain errors; expected limitations defer. *)
type policy_error_class =
  | Policy_ok
  | Policy_config_parse_error
  | Policy_rejected

type policy_outcome =
  | Policy_run_provisioning
  | Policy_answer_unavailable
  | Policy_log_and_reject

let policy_outcome_of_class = function
  | Policy_ok -> Policy_run_provisioning
  | Policy_config_parse_error -> Policy_answer_unavailable
  | Policy_rejected -> Policy_log_and_reject

(* is_config_parse_error: any cause in the chain is a TOML
   decode error, directly or wrapped as an io error inner. *)
let config_parse_error_rule =
  "chain any toml::de::Error, direct or io-error inner"

(* ---- 14. ipc.rs: policy rejection diagnostic redaction ---- *)

(* Only service-owned labels and typed codes belong in
   persistent events; parser wrappers can stringify entire
   config lines, including credentials. Stage is mapped from
   the exact top-level message; detail is the first cloud
   (code + http status) or io (kind + win32) cause, else
   cause=unavailable. *)
let policy_stage_of_message = function
  | "start managed configuration runtime" -> "runtime"
  | "load bootstrap configuration" -> "bootstrap"
  | "resolve cloud configuration authentication" -> "resolve_auth"
  | "initialize cloud configuration authentication" -> "initialize_auth"
  | "load managed configuration" -> "managed"
  | "enforce managed provisioning requirements" -> "enforce"
  | _ -> "unknown"

type diagnostic_detail =
  | Detail_cloud of string * string
  | Detail_io of string * string
  | Detail_unavailable

let diagnostic_detail_text = function
  | Detail_cloud (code, http) ->
      Printf.sprintf "cloud=%s http=%s" code http
  | Detail_io (kind, win32) ->
      Printf.sprintf "io=%s win32=%s" kind win32
  | Detail_unavailable -> "cause=unavailable"

let policy_rejection_diagnostic ~message ~detail =
  Printf.sprintf
    "Codex sandbox provisioning was rejected by administrator \
     policy: stage=%s %s"
    (policy_stage_of_message message)
    (diagnostic_detail_text detail)

(* ---- 15. windows.rs: WindowsToken prepare branches ---- *)

type windows_prepare_branch =
  | Prepare_file_system_helper
  | Prepare_store_session
  | Prepare_noop

(* file_system_helper wins first: resolve codex_home (failure
   is WindowsSandboxPreparation) and wrap the helper. Else a
   proxy settings mode resolves filesystem overrides (failure
   is InvalidPolicy io-other) and stores the session policy,
   taking workspace roots, recording proxy_enforced and the
   restricting SID. Else prepare is a no-op and the missing
   session surfaces later at spawn. *)
let windows_prepare_branch ~file_system_helper ~has_proxy_settings =
  if file_system_helper then Prepare_file_system_helper
  else if has_proxy_settings then Prepare_store_session
  else Prepare_noop

let windows_prepare_steps = function
  | Prepare_file_system_helper ->
      [ "find_codex_home() or WindowsSandboxPreparation";
        "wrap_windows_file_system_helper(exec, workspace_roots, \
         codex_home, sandbox_exe)" ]
  | Prepare_store_session ->
      [ "WindowsSandboxFilesystemOverrides::resolve(WindowsRestrictedToken, \
         profile, policy_cwd, level, env) or InvalidPolicy";
        "session = WindowsSessionPolicy { workspace_roots: take, \
         filesystem_overrides, proxy_enforced, restricting_sid, \
         proxy_settings_mode }" ]
  | Prepare_noop -> [ "Ok(()) with no session stored" ]

(* ---- 16. windows.rs: overrides resolve refusal precision ---- *)

let unelevated_split_read_refusal =
  "windows unelevated restricted-token sandbox cannot enforce split \
   filesystem read restrictions directly; refusing to run unsandboxed"

let unelevated_deny_read_refusal =
  "windows unelevated restricted-token sandbox cannot enforce \
   deny-read restrictions directly; refusing to run unsandboxed"

(* WRITE_RESTRICTED tokens do not check capability SID deny-read
   ACEs, even when the filesystem root remains readable -- the
   reason the unelevated arm refuses any deny-read path. *)
let deny_read_refusal_reason =
  "WRITE_RESTRICTED tokens do not check capability SID deny-read ACEs"

let unenforceable_profile_format =
  "windows sandbox backend cannot enforce file_system=%s, \
   network=%s, permission_profile=%s; refusing to run unsandboxed"

type overrides_decision =
  | Overrides_none_not_restricted_token
  | Overrides_refuse_unenforceable
  | Overrides_none_legacy_enforced
  | Overrides_refuse_split_read
  | Overrides_elevated
  | Overrides_refuse_deny_read
  | Overrides_restricted_token

(* Order: non-restricted-token sandbox -> None. Non-managed or
   full-disk-write profile -> unenforceable refusal. Unelevated
   profile the legacy token already enforces -> None (compared
   before dropping skip-missing metadata). Drop skip-missing
   entries; elevated resolves workload temp paths, unelevated
   without root read refuses split-read. Resolve for native
   enforcement, expand deny-read paths; elevated builds
   elevated overrides; unelevated with any deny-read refuses;
   else restricted-token overrides. *)
let overrides_decision ~is_restricted_token ~is_managed
    ~full_disk_write ~use_elevated ~needs_direct_enforcement
    ~has_root_read ~has_deny_read =
  if not is_restricted_token then Overrides_none_not_restricted_token
  else if (not is_managed) || full_disk_write then
    Overrides_refuse_unenforceable
  else if (not use_elevated) && not needs_direct_enforcement then
    Overrides_none_legacy_enforced
  else if (not use_elevated) && not has_root_read then
    Overrides_refuse_split_read
  else if use_elevated then Overrides_elevated
  else if has_deny_read then Overrides_refuse_deny_read
  else Overrides_restricted_token

let uses_elevated_backend level = level = "Elevated"

(* ---- 17. windows.rs: managed proxy routing selection ---- *)

type managed_routing = Routing_dedicated_listeners | Routing_shared_ingress

(* MXC uses dedicated proxy listeners when the proxy runs on
   Windows; every other sandbox type shares ingress. A native
   Windows process has no sandbox token SID for shared ingress,
   so executor routing is None there without a sandbox context,
   while off Windows it defaults to shared ingress. *)
let managed_routing_for_sandbox ~on_windows ~sandbox_type =
  if on_windows && sandbox_type = "WindowsMxc" then
    Routing_dedicated_listeners
  else Routing_shared_ingress

let executor_managed_routing ~on_windows ~sandbox_type =
  match sandbox_type with
  | Some kind ->
      Some (managed_routing_for_sandbox ~on_windows ~sandbox_type:kind)
  | None -> if on_windows then None else Some Routing_shared_ingress

(* ---- 18. spawn.rs: spawn_process dispatch precision ---- *)

let missing_windows_spawn_request_context =
  "missing Windows sandbox spawn request"

let resolve_codex_home_context =
  "windows sandbox: failed to resolve codex_home"

let program_not_utf8_context = "Windows sandbox program path is not UTF-8"

let windows_spawn_unavailable_wording =
  "Windows sandbox process spawn is unavailable on this platform"

type spawn_arm =
  | Spawn_windows_session
  | Spawn_windows_unavailable
  | Spawn_pty
  | Spawn_pipe_stdin_open
  | Spawn_pipe_no_stdin

(* WindowsRestrictedToken is checked before tty: on Windows it
   requires the spawn request, resolves codex_home, requires a
   UTF-8 program, and builds the session request (command =
   program + args, timeout None, overrides projected with
   empty-path defaults); off Windows it bails. Otherwise tty
   -> PTY with default terminal size, stdin_open -> pipe,
   else pipe-no-stdin. finish_spawn wraps every arm: tty
   answers terminal queries, non-tty passes through. *)
let spawn_arm_decision ~sandbox_type ~on_windows ~tty ~stdin_open =
  if sandbox_type = "WindowsRestrictedToken" then
    if on_windows then Spawn_windows_session
    else Spawn_windows_unavailable
  else if tty then Spawn_pty
  else if stdin_open then Spawn_pipe_stdin_open
  else Spawn_pipe_no_stdin

let finish_spawn_rule ~tty =
  if tty then "respond_to_terminal_queries(spawned)" else "spawned"

let windows_session_request_fields =
  [ "permission_profile"; "workspace_roots"; "codex_home";
    "command = program + args"; "cwd"; "env_map clone";
    "windows_sandbox_level"; "proxy_enforced";
    "network_proxy_restricting_sid"; "proxy_settings_mode";
    "timeout_ms = None"; "read_roots_override";
    "read_roots_include_platform_defaults"; "write_roots_override";
    "deny_read_paths_override (empty default)";
    "deny_write_paths_override (empty default)"; "tty"; "stdin_open" ]

(* ---- 19. seatbelt spawn argv tail + MXC refusal ---- *)

(* create_seatbelt_command_args ends by pushing "--" and then
   extending with the command verbatim; the executable is
   /usr/bin/sandbox-exec (pinned in Codex_platform_spawn). *)
let seatbelt_argv_tail command = "--" :: command

let seatbelt_executable_path = "/usr/bin/sandbox-exec"

let mxc_managed_networking_refusal =
  "MXC cannot enforce managed networking with \
   allow_local_binding=false: native host-loopback access is \
   bidirectional"

let mxc_managed_networking_decision ~managed_networking
    ~allow_local_binding =
  if managed_networking && not allow_local_binding then
    Error mxc_managed_networking_refusal
  else Ok ()

(* ---- 20. golden registry ---- *)

type golden = { golden_name : string; golden_expectation : string }

let service_runtime_goldens =
  [ { golden_name = "event ids service band";
      golden_expectation = "1000 started 1001 stop 1002 stopped 1003 failed" };
    { golden_name = "event ids provisioning band";
      golden_expectation = "2000 succeeded 2001 failed 2002 rejected" };
    { golden_name = "event ids cleanup band";
      golden_expectation = "3002 started 3003 finished 3004 detail" };
    { golden_name = "dispatcher already initialized";
      golden_expectation = dispatcher_already_initialized_wording };
    { golden_name = "dispatcher start context";
      golden_expectation = start_dispatcher_context };
    { golden_name = "service main no state returns";
      golden_expectation = "silent return, no record" };
    { golden_name = "stop reason registration interrupted wins";
      golden_expectation = "RegistrationInterrupted before status check" };
    { golden_name = "stop reason startup failed while pending";
      golden_expectation = "StartupFailed at SERVICE_START_PENDING" };
    { golden_name = "stop reason broker failed after pending";
      golden_expectation = "BrokerFailed otherwise" };
    { golden_name = "service stopped message verbatim";
      golden_expectation = service_stopped_message };
    { golden_name = "dacl sddl verbatim";
      golden_expectation = service_dacl_sddl };
    { golden_name = "dacl contexts create read set";
      golden_expectation = "create/read/set sandbox service permissions" };
    { golden_name = "fatal hresult never stringifies";
      golden_expectation = "chain codes only, default 0" };
    { golden_name = "control stop sets stop requested";
      golden_expectation = "STOP only, SHUTDOWN does not" };
    { golden_name = "control first swap reports and wakes";
      golden_expectation = "STOP_PENDING + log + wake once" };
    { golden_name = "control interrogate re-reports current";
      golden_expectation = status_report_failed_message };
    { golden_name = "control sessionchange wakes only";
      golden_expectation = "NO_ERROR, wake, no status change" };
    { golden_name = "control unknown not implemented";
      golden_expectation = error_call_not_implemented_name };
    { golden_name = "event message cap 1024 units";
      golden_expectation = "control to space, no surrogate split" };
    { golden_name = "status controls only while running";
      golden_expectation = "STOP|SHUTDOWN|SESSIONCHANGE at RUNNING" };
    { golden_name = "status pending checkpoint wait hint";
      golden_expectation = "check point 1, wait hint 10000" };
    { golden_name = "status specific exit code rule";
      golden_expectation = "1 iff ERROR_SERVICE_SPECIFIC_ERROR" };
    { golden_name = "pipe descriptor sddl shape";
      golden_expectation = pipe_security_descriptor "<sid>" };
    { golden_name = "ipc shutdown before listener ok";
      golden_expectation = "Ok without opening listener" };
    { golden_name = "ipc refresh before and after accept";
      golden_expectation = "never dispatch after cleanup stops" };
    { golden_name = "ipc authorize failure disconnects continues";
      golden_expectation = "DisconnectNamedPipe + continue" };
    { golden_name = "ipc unavailable defers to helper";
      golden_expectation = "ServiceUnavailable -> Unavailable" };
    { golden_name = "write response close wait one second";
      golden_expectation = "peek poll 10ms, write failure still Ok" };
    { golden_name = "response error cap 512 bytes";
      golden_expectation = "control to space, utf8 boundary" };
    { golden_name = "accept pipe connected is connected";
      golden_expectation = "ERROR_PIPE_CONNECTED -> Connected" };
    { golden_name = "accept broken pipe resets disconnected";
      golden_expectation = reset_disconnected_context };
    { golden_name = "wake retries 25ms until stopped";
      golden_expectation = "GENERIC_WRITE OPEN_EXISTING loop" };
    { golden_name = "request frame exactly one";
      golden_expectation = exactly_one_frame_wording };
    { golden_name = "request idle timeout five seconds";
      golden_expectation = request_timed_out_wording };
    { golden_name = "request size limit 4096";
      golden_expectation = request_exceeds_limit_wording };
    { golden_name = "policy parse error answers unavailable";
      golden_expectation = "config parse -> Unavailable response" };
    { golden_name = "policy rejection diagnostic redacted";
      golden_expectation = "stage label + typed detail only" };
    { golden_name = "windows prepare helper branch first";
      golden_expectation = "file_system_helper before proxy settings" };
    { golden_name = "windows prepare noop without settings";
      golden_expectation = "Ok, missing session surfaces at spawn" };
    { golden_name = "unelevated deny read refusal verbatim";
      golden_expectation = unelevated_deny_read_refusal };
    { golden_name = "unelevated split read refusal verbatim";
      golden_expectation = unelevated_split_read_refusal };
    { golden_name = "mxc dedicated listeners on windows";
      golden_expectation = "WindowsMxc + windows -> DedicatedListeners" };
    { golden_name = "executor routing none native windows";
      golden_expectation = "no sandbox context on windows -> None" };
    { golden_name = "spawn windows arm before tty";
      golden_expectation = "WindowsRestrictedToken checked first" };
    { golden_name = "spawn off windows bail wording";
      golden_expectation = windows_spawn_unavailable_wording };
    { golden_name = "seatbelt argv tail dash dash command";
      golden_expectation = "-- then command verbatim" };
    { golden_name = "mxc managed networking refusal verbatim";
      golden_expectation = mxc_managed_networking_refusal } ]

let service_runtime_golden_count = List.length service_runtime_goldens

let goldens_unique goldens =
  let rec go seen = function
    | [] -> true
    | g :: rest ->
        not (List.mem g.golden_name seen) && go (g.golden_name :: seen) rest
  in
  go [] goldens

(* ---- 21. pure hold checks (compile-checked) ---- *)

let windows_service_runtime_hold =
  service_runtime_golden_count = 47
  && goldens_unique service_runtime_goldens
  && List.length event_ids = 10
  && max_event_message_units = 1024
  && max_request_bytes = 4096
  && max_response_message_bytes = 512
  && service_main_error_reason ~is_registration_interrupted:true
       ~current_status_is_start_pending:true
     = Stop_registration_interrupted
  && service_main_error_reason ~is_registration_interrupted:false
       ~current_status_is_start_pending:false
     = Stop_broker_failed
  && fatal_error_hresult [ Cause_other; Cause_io_error (Some 5) ]
     = hresult_from_win32 5
  && fatal_error_hresult [ Cause_other ] = 0
  && (control_handler_decision ~has_state:true
        ~shutdown_already_set:false Control_stop)
       .control_sets_stop_requested
  && not
       (control_handler_decision ~has_state:true
          ~shutdown_already_set:false Control_shutdown)
         .control_sets_stop_requested
  && (control_handler_decision ~has_state:false
        ~shutdown_already_set:false Control_stop)
       .control_return
     = error_call_not_implemented_name
  && utf16_unit_count "abc" = 3
  && String.length (event_message_truncate (String.make 2000 'a'))
     = 1024
  && (status_report_fields Status_running ~win32_exit_code:0)
       .report_wait_hint_ms
     = 0
  && (status_report_fields Status_stop_pending
        ~win32_exit_code:error_service_specific_error)
       .report_specific_exit_code
     = 1
  && pipe_security_descriptor "S-1-5-21-1"
     = "D:P(D;;GA;;;S-1-5-21-1)(A;;GA;;;SY)(A;;GA;;;BA)\
        (A;;0x0012019b;;;IU)"
  && frame_decision ~shutdown:false ~past_deadline:false
       ~available:8 ~request_length:8 ~payload_length:(Some 4)
     = Frame_complete
  && frame_decision ~shutdown:false ~past_deadline:false
       ~available:9 ~request_length:9 ~payload_length:(Some 4)
     = Frame_reject exactly_one_frame_wording
  && policy_stage_of_message "load managed configuration" = "managed"
  && policy_stage_of_message "anything else" = "unknown"
  && windows_prepare_branch ~file_system_helper:true
       ~has_proxy_settings:true
     = Prepare_file_system_helper
  && overrides_decision ~is_restricted_token:true ~is_managed:true
       ~full_disk_write:false ~use_elevated:false
       ~needs_direct_enforcement:true ~has_root_read:true
       ~has_deny_read:true
     = Overrides_refuse_deny_read
  && executor_managed_routing ~on_windows:true ~sandbox_type:None
     = None
  && spawn_arm_decision ~sandbox_type:"WindowsRestrictedToken"
       ~on_windows:false ~tty:true ~stdin_open:true
     = Spawn_windows_unavailable
  && spawn_arm_decision ~sandbox_type:"MacosSeatbelt"
       ~on_windows:false ~tty:true ~stdin_open:false
     = Spawn_pty
  && seatbelt_argv_tail [ "echo"; "hi" ] = [ "--"; "echo"; "hi" ]
  && starts_with ~prefix:"D:(A;;GA;;;SY)" service_dacl_sddl
