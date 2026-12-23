(* Client handle / cloud channel bodies (T8 appserver): the
   app-server-client facade that earlier rounds only named through
   its dispatch decisions -- InProcessClientStartArgs and the
   worker loop behind InProcessAppServerClient, the three-arm
   AppServerClient / AppServerRequestHandle dispatch, the
   search-MCP preference rewrite, the channel-backed CloudClient /
   CloudRequestHandle operation surface of cloud.rs, the retained
   reply handle, AppServerPath host-platform path rules, and CLI
   remote-address resolution.  Transcribed as executable pure
   folds / decision functions / ordered plans: nothing spawns a
   worker, opens a socket or cloud stream, reads an environment
   variable, or runs a login/dialogue flow (12h hard rule to
   2026-12-24 07:36 CST); live execution and differential
   execution stay deferred past the hard rule.  All 1:1 first,
   masking later (user rule): upstream constants and wordings in
   scope are copied verbatim into code; credential-bearing values
   are never materialised here, only the gates that guard them.

   Upstream (openai/codex 52baeae):
   - Client_surface      app-server-client/src/lib.rs re-exports,
                         legacy_core, timeout constants
   - In_process_facade   lib.rs InProcessClientStartArgs,
                         ClientCommand, start_inner worker loop,
                         request/notify/resolve/reject/shutdown
   - Request_handle_dispatch lib.rs AppServerRequestHandle +
                         AppServerClient three-arm dispatch
   - Search_preference   lib.rs apply_search_preference
   - Cloud_channel       app-server-client/src/cloud.rs
                         CloudOperation/Receipt/Command, recovery
                         release, skill downloads, stream losses,
                         CloudClient channel/next_event/shutdown
   - Cloud_handle_operations cloud.rs CloudRequestHandle methods
   - Reply_handle        app-server-client/src/server_request.rs
   - App_server_path     app-server-client/src/path.rs
   - Remote_address      app-server-client/src/remote_addr.rs
   - Differential_scan / Precision / Filename_scan

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml framing
   ancestry); Codex_appserver_thread_daemon_remote string helpers
   (trim/starts_with/contains_sub/find_sub).  ococ has no
   app-server client facade or cloud channel, so those bodies are
   new writes over the reused shapes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let trim = H.trim
let starts_with = H.starts_with
let contains_sub = H.contains_sub
let find_sub = H.find_sub

(* ---------------------------------------------------------------- *)
(* Client_surface: crate re-exports and constants.                   *)
(* ---------------------------------------------------------------- *)

module Client_surface = struct
  (* pub mod cloud_backend; mod cloud/path/remote_addr/
     server_request stay private, their public items re-export. *)
  let public_modules = [ "cloud_backend"; "legacy_core" ]
  let private_modules = [ "cloud"; "path"; "remote_addr"; "server_request" ]

  (* codex_cloud_client re-exports, declaration order. *)
  let cloud_client_reexports =
    [ "EnvironmentSelection"; "ProjectEnvironment"; "SavedEnvironment" ]

  let cloud_reexports =
    [ "CLOUD_RECOVERY_NETWORK_BLOCKED"; "CloudClient"; "CloudCommand";
      "CloudOperation"; "CloudRecoveryRelease"; "CloudRequestHandle";
      "CloudUserMessageReceipt"; "PreparedResumeEnded" ]

  let cloud_backend_reexports = [ "CloudRecoverySignInChanged" ]
  let server_request_reexports = [ "AppServerReplyHandle" ]

  (* codex_app_server re-exports: control socket path, voice
     gateway, in-process capacity/policy/storage/event/error/
     state/permissions, verified local daemon socket. *)
  let app_server_reexports =
    [ "app_server_control_socket_path"; "cli_voice_gateway";
      "DEFAULT_IN_PROCESS_CHANNEL_CAPACITY"; "EmbeddedNetworkPolicy";
      "EmbeddedStorage"; "InProcessServerEvent";
      "LocalStateDbStartupError"; "StateDbHandle"; "ThreadPermissions";
      "verified_local_daemon_socket" ]

  let core_reexports = [ "build_otel_provider" ]
  let exec_server_reexports = [ "EnvironmentManager"; "ExecServerRuntimeOptions" ]

  let remote_reexports =
    [ "AppServerEvent"; "RequestResult"; "TypedRequestError";
      "RemoteAppServerClient"; "RemoteAppServerConnectArgs";
      "RemoteAppServerEndpoint" ]

  let path_reexports = [ "AppServerPath" ]
  let remote_addr_reexports = [ "resolve_remote_addr"; "resolve_remote_endpoint" ]

  (* legacy_core: transitional core-only embedded types; new TUI
     behavior should prefer protocol methods.  config::* plus
     config::edit::* only. *)
  let legacy_core_paths = [ "legacy_core::config"; "legacy_core::config::edit" ]

  let legacy_core_rule =
    "exists so clients can remove a direct codex-core dependency \
     while legacy startup/config paths are migrated to RPCs"

  (* SHUTDOWN_TIMEOUT bounds the cloud/remote shutdown unit;
     IN_PROCESS_SHUTDOWN_TIMEOUT covers the embedded drain, its
     analytics flush, and final task join. *)
  let shutdown_timeout_secs = 5
  let in_process_shutdown_timeout_secs = 45

  (* decode_typed_response is imported, not re-exported: every
     request_typed captures method_name before dispatch, then
     decodes the raw RequestResult under that method label. *)
  let typed_decode_rule =
    "method captured before request; decode_typed_response(method, response)"
end

(* ---------------------------------------------------------------- *)
(* In_process_facade: start args, initialize params, worker loop.    *)
(* ---------------------------------------------------------------- *)

module In_process_facade = struct
  (* InProcessClientStartArgs fields, declaration order. *)
  let start_args_fields =
    [ "required_human_approval"; "arg0_paths"; "config"; "cli_overrides";
      "loader_overrides"; "strict_config"; "cloud_config_bundle";
      "embedded_network_policy"; "feedback"; "log_db"; "state_db";
      "environment_manager"; "config_warnings"; "session_source";
      "enable_codex_api_key_env"; "client_name"; "client_version";
      "experimental_api"; "mcp_server_openai_form_elicitation";
      "opt_out_notification_methods"; "channel_capacity" ]

  let start_args_field_notes =
    [ ("required_human_approval",
       "collects fresh human decisions for managed checkpoints");
      ("arg0_paths", "resolved argv0 dispatch paths for command execution");
      ("config", "shared config used to initialize app-server runtime");
      ("cli_overrides", "already parsed into TOML values");
      ("loader_overrides", "knobs used by config API paths");
      ("strict_config", "config API paths reject unknown config fields");
      ("cloud_config_bundle", "preloaded cloud config bundle provider");
      ("embedded_network_policy",
       "shared with transports created by the embedder before startup");
      ("feedback", "sink used by app-server/core telemetry and logs");
      ("log_db", "flush recently emitted logs before feedback upload");
      ("state_db", "process-wide SQLite state shared with embedded server");
      ("environment_manager", "core execution and filesystem operations");
      ("config_warnings", "emitted after initialize succeeds");
      ("session_source", "recorded in app-server thread metadata");
      ("enable_codex_api_key_env", "auth loading honors the env key");
      ("client_name", "reported during initialize");
      ("client_version", "reported during initialize");
      ("experimental_api", "requested at initialize time");
      ("mcp_server_openai_form_elicitation", "openai/form elicitation");
      ("opt_out_notification_methods", "notification methods opted out of");
      ("channel_capacity", "command and embedded-runtime channels, >= 1") ]

  (* initialize_params: capabilities carry required_human_approval,
     experimental_api and the form-elicitation flag verbatim;
     explicit_gateway_oauth and request_attestation are false,
     extensions None, opt-out list None when empty else cloned;
     client_info title is None. *)
  type initialize_shape = {
    required_human_approval : bool;
    explicit_gateway_oauth : bool;
    experimental_api : bool;
    request_attestation : bool;
    extensions_present : bool;
    opt_out : string list option;
    form_elicitation : bool;
    client_name : string;
    client_title : string option;
    client_version : string;
    capabilities_present : bool;
  }

  let initialize_params ~required_human_approval ~experimental_api
      ~form_elicitation ~opt_out_notification_methods ~client_name
      ~client_version =
    { required_human_approval;
      explicit_gateway_oauth = false;
      experimental_api;
      request_attestation = false;
      extensions_present = false;
      opt_out =
        (if opt_out_notification_methods = [] then None
         else Some opt_out_notification_methods);
      form_elicitation;
      client_name;
      client_title = None;
      client_version;
      capabilities_present = true }

  (* into_runtime_start_args: initialize is built first, then every
     field moves across; thread_config_loader is a fresh
     NoopThreadConfigLoader Arc; the initialize-only fields
     (required_human_approval, client_name/version,
     experimental_api, form elicitation, opt-out list) do not
     appear in InProcessStartArgs. *)
  let runtime_start_args_fields =
    [ "arg0_paths"; "config"; "cli_overrides"; "loader_overrides";
      "strict_config"; "cloud_config_bundle"; "embedded_network_policy";
      "thread_config_loader"; "feedback"; "log_db"; "state_db";
      "environment_manager"; "config_warnings"; "session_source";
      "enable_codex_api_key_env"; "initialize"; "channel_capacity" ]

  let runtime_only_injected = [ ("thread_config_loader", "NoopThreadConfigLoader") ]

  let initialize_only_fields =
    [ "required_human_approval"; "client_name"; "client_version";
      "experimental_api"; "mcp_server_openai_form_elicitation";
      "opt_out_notification_methods" ]

  (* ClientCommand: internal facade-to-worker commands, each with
     a oneshot response sender so callers await without holding a
     mutable client reference.  Request boxes the ClientRequest. *)
  let client_commands =
    [ ("Request", [ "request: Box<ClientRequest>"; "response_tx" ]);
      ("Notify", [ "notification"; "response_tx" ]);
      ("ResolveServerRequest", [ "request_id"; "result"; "response_tx" ]);
      ("RejectServerRequest", [ "request_id"; "error"; "response_tx" ]);
      ("Shutdown", [ "response_tx" ]) ]

  (* InProcessAppServerClient owns command_tx, the permissions
     reader, event_rx and the worker JoinHandle; the request
     handle is only a cloned command_tx. *)
  let client_fields =
    [ "command_tx"; "thread_permissions_reader"; "event_rx"; "worker_handle" ]

  let request_handle_fields = [ "command_tx" ]

  let facade_rule =
    "preserves the server request/notification/event model instead \
     of exposing direct core runtime handles"

  (* start = start_inner with no storage; start_with_local_storage
     passes Some(storage) and boxes storage.start(args) (pin for
     stack size), else in_process::start(args). *)
  let start_variants =
    [ ("start", "start_inner(args, None)");
      ("start_with_local_storage", "start_inner(args, Some(storage))") ]

  (* prefer_search_mcp is decided before args are consumed:
     experimental_api AND session source Cli|Exec AND the
     PreferSearchMcp feature enabled in config. *)
  let prefer_search_mcp ~experimental_api ~session_source ~feature_enabled =
    experimental_api
    && (session_source = "Cli" || session_source = "Exec")
    && feature_enabled

  (* channel_capacity is clamped with max(1) once and used for
     both the command mpsc and the event_queue channel; unread
     events cannot block request replies, only optional MCP
     progress is coalesced and bounded. *)
  let clamped_capacity capacity = max 1 capacity

  let start_inner_plan =
    [ "prefer_search_mcp from experimental/source/feature";
      "channel_capacity = max(1)";
      "into_runtime_start_args";
      "storage.start boxed or in_process::start";
      "request_sender = handle.sender()";
      "thread_permissions_reader = handle.thread_permissions_reader()";
      "command mpsc channel(capacity)";
      "event_queue channel(capacity)";
      "spawn worker loop" ]

  (* Worker loop select arms: command_rx.recv and, while
     event_stream_enabled, handle.next_event. *)
  let worker_select_arms = [ "command_rx.recv()"; "handle.next_event() if enabled" ]

  (* Request arm: search preference applied in the worker (not at
     the call site), then a detached task waits so the loop keeps
     draining events while blocked on client input. *)
  let request_arm_plan =
    [ "apply_search_preference when prefer_search_mcp";
      "clone request_sender";
      "spawn detached request task";
      "select response_tx.closed (cancellable only) vs request";
      "send result on response_tx, ignore send error" ]

  (* Dropping the UI request must drop the detached runtime
     future for these methods only: its drop guard cancels
     verification and search.  Every other request runs to
     completion even if the receiver is gone. *)
  let cancellable_methods =
    [ "UserVerificationStatus"; "UserVerificationEnroll";
      "UserVerificationDelete"; "UserVerificationVerify"; "ThreadSearch";
      "ThreadSearchStream" ]

  let is_cancellable method_name = List.mem method_name cancellable_methods

  let request_wait_decision ~method_name ~receiver_closed ~result_ready =
    if is_cancellable method_name && receiver_closed then `Drop_runtime_future
    else if result_ready then `Send_result
    else `Keep_waiting

  (* Notify/resolve/reject arms are synchronous sends on the
     request_sender; the send result itself is the reply. *)
  let synchronous_arms =
    [ ("Notify", "request_sender.notify(notification)");
      ("ResolveServerRequest", "respond_to_server_request(request_id, result)");
      ("RejectServerRequest", "fail_server_request(request_id, error)") ]

  (* Shutdown arm and command-channel close both shut the handle
     down and break; only the explicit arm replies first. *)
  let shutdown_arm_plan ~explicit =
    if explicit then [ "handle.shutdown().await"; "send result"; "break" ]
    else [ "handle.shutdown().await, result ignored"; "break" ]

  (* Event arm: a ChatgptAuthTokensRefresh server request is
     rejected in-worker with code -32000 and never forwarded;
     a failed rejection only warns.  Any other event is queued;
     a failed queue send disables the event stream but the loop
     keeps serving commands.  Event stream end breaks the loop
     without an explicit handle shutdown. *)
  let auth_refresh_reject_code = -32000

  let auth_refresh_reject_message =
    "chatgpt auth token refresh is not supported for in-process \
     app-server clients"

  let auth_refresh_warn_prefix =
    "failed to reject unsupported chatgpt auth token refresh request: "

  let event_arm_decision ~is_auth_refresh ~queue_send_ok =
    if is_auth_refresh then `Reject_and_continue
    else if queue_send_ok then `Forward
    else `Disable_event_stream

  (* Broken-pipe wordings: the worker-channel wording is shared by
     every facade send; the reply-channel wording names the
     operation.  ErrorKind is BrokenPipe in both layers. *)
  let worker_closed_message = "in-process app-server worker channel is closed"

  let reply_closed_message operation =
    "in-process app-server " ^ operation ^ " channel is closed"

  let reply_closed_operations =
    [ "request"; "notify"; "resolve"; "reject"; "shutdown" ]

  (* Facade request/notify/resolve/reject all follow: oneshot,
     send command (worker wording), await reply (operation
     wording), propagate the inner IoResult with `?`. *)
  let facade_call_plan operation =
    [ "oneshot channel";
      "command_tx.send(" ^ operation ^ ") or BrokenPipe worker wording";
      "await response_rx or BrokenPipe " ^ operation ^ " wording";
      "propagate inner result" ]

  (* resolve/reject on the client delegate through a fresh
     request_handle(); the handle versions are pub(crate). *)
  let resolve_delegation = "client -> request_handle() -> handle (pub(crate))"

  (* thread_permissions reads through the retained reader, not
     the command channel, so it works while requests queue. *)
  let thread_permissions_rule = "thread_permissions_reader.read(thread_id).await"

  (* next_event: ordered transcript events; unread MCP progress
     keeps only the latest status per call (event_queue). *)
  let next_event_rule =
    "event_rx.recv(); None when the worker exits; progress coalesced"

  (* shutdown: drop event_rx first (stop forwarding), send
     Shutdown, await the reply under IN_PROCESS_SHUTDOWN_TIMEOUT;
     a send failure or reply timeout is swallowed (only a closed
     reply channel inside the timeout errors), then the worker
     handle is awaited under the same timeout and aborted on
     expiry.  Always Ok unless the shutdown reply itself errors. *)
  let shutdown_plan =
    [ "destructure; drop thread_permissions_reader";
      "drop(event_rx) before asking the worker to shut down";
      "send Shutdown command; ignore send failure";
      "timeout(45s, response_rx): closed channel is BrokenPipe";
      "inner shutdown result propagates with ??";
      "timeout(45s, worker_handle): abort and await on expiry";
      "Ok(())" ]

  let shutdown_outcome ~send_ok ~reply_within_timeout ~reply_closed
      ~inner_ok ~worker_within_timeout =
    if send_ok && reply_within_timeout && reply_closed then
      `Error_broken_pipe
    else if send_ok && reply_within_timeout && not inner_ok then
      `Error_inner
    else if worker_within_timeout then `Ok_joined
    else `Ok_aborted
end

(* ---------------------------------------------------------------- *)
(* Request_handle_dispatch: Cloud / InProcess / Remote arms.         *)
(* ---------------------------------------------------------------- *)

module Request_handle_dispatch = struct
  (* Variant order is Cloud, InProcess, Remote in both enums,
     even though most matches list InProcess first. *)
  let handle_variants = [ "Cloud"; "InProcess"; "Remote" ]
  let client_variants = [ "Cloud"; "InProcess"; "Remote" ]

  (* platform_os on the handle: in-process reports the local OS
     constant, remote the initialize-reported value (may be an
     unknown string), cloud None. *)
  let handle_platform_os ~arm ~remote_os ~local_os =
    match arm with
    | "InProcess" -> Some local_os
    | "Remote" -> remote_os
    | _ -> None

  (* platform_family exists only on the client, same arm shape;
     older remote servers may omit the metadata. *)
  let client_platform_family ~arm ~remote_family ~local_family =
    match arm with
    | "InProcess" -> Some local_family
    | "Remote" -> remote_family
    | _ -> None

  let client_platform_os = handle_platform_os

  (* codex_home: in-process wraps the caller's local home display
     string, remote maps its reported home through
     AppServerPath::from_app_server, cloud None. *)
  let codex_home ~arm ~local_home ~remote_home =
    match arm with
    | "InProcess" -> Some local_home
    | "Remote" -> remote_home
    | _ -> None

  (* cloud_account_skills: only the cloud arm can answer; the
     other arms bail with this exact wording (eyre, not io). *)
  let account_skills_bail =
    "Account skill discovery requires the native Cloud transport."

  let account_skills_route arm =
    if arm = "Cloud" then `Uploaded_skills else `Bail account_skills_bail

  (* start_cloud_thread_with_environment: cloud delegates with
     the caller's request_id; other arms produce an Unsupported
     io error, and BOTH paths then pass through
     decode_typed_response under the literal label thread/start,
     so the unsupported error surfaces as a TypedRequestError. *)
  let environment_unsupported_message =
    "Selecting an environment requires the native Cloud transport."

  let environment_route arm =
    if arm = "Cloud" then `Start_with_environment
    else `Unsupported environment_unsupported_message

  let environment_decode_label = "thread/start"

  (* resolve/reject dispatch is arm-for-arm with no fallback:
     each handle answers on its own connection. *)
  let resolve_route arm = arm ^ ".resolve_server_request"
  let reject_route arm = arm ^ ".reject_server_request"

  (* request dispatch: in-process and cloud forward verbatim;
     remote first applies the search preference when the remote
     handle prefers it (the in-process arm applied it earlier,
     inside its worker, from start-args state). *)
  let request_route ~arm ~remote_prefers_search =
    match arm with
    | "Remote" when remote_prefers_search -> `Apply_then_remote
    | "Remote" -> `Remote
    | "Cloud" -> `Cloud
    | _ -> `In_process

  (* Client-level request differs: Remote goes through
     request_handle().request (so the preference check above
     applies), InProcess and Cloud call the client directly. *)
  let client_request_route arm =
    match arm with
    | "Remote" -> `Via_request_handle
    | "Cloud" -> `Cloud_client
    | _ -> `In_process_client

  (* notify / resolve / reject / shutdown on the client are
     direct per-arm calls; next_event maps in-process events
     Into AppServerEvent, remote/cloud already yield that type. *)
  let client_direct_operations =
    [ "notify"; "resolve_server_request"; "reject_server_request"; "shutdown" ]

  let next_event_route arm =
    match arm with
    | "InProcess" -> `Map_into_app_server_event
    | "Remote" -> `Remote_event
    | _ -> `Cloud_event

  (* request_handle() clones/wraps per arm without changing the
     underlying connection identity. *)
  let request_handle_route arm = "AppServerRequestHandle::" ^ arm

  (* Every request_typed in the crate (client, in-process,
     handle) is method_name capture + request + decode; a
     Deserialize failure is an internal mismatch, not skew. *)
  let typed_request_plan =
    [ "method = request.method_name()";
      "response = request(request).await";
      "decode_typed_response(method, response)" ]
end

(* ---------------------------------------------------------------- *)
(* Search_preference: apply_search_preference rewrite.               *)
(* ---------------------------------------------------------------- *)

module Search_preference = struct
  (* Only three request kinds carry a use_search_mcp choice:
     ThreadStart, ThreadResume, and ThreadFork outside
     experimental prediction mode (prediction forks inherit the
     parent config and reject launch overrides). *)
  let eligible_kinds = [ "ThreadStart"; "ThreadResume"; "ThreadFork" ]

  (* Temporary structured ThreadStart requests intentionally have
     no environments: thread_source Feature(_) with
     environments = Some([]) returns before touching the choice.
     Feature with environments None or non-empty still applies,
     as does any non-Feature source with empty environments. *)
  let structured_temporary ~thread_source_is_feature ~environments =
    thread_source_is_feature && environments = Some []

  let applies ~kind ~prediction_mode ~thread_source_is_feature
      ~environments =
    match kind with
    | "ThreadStart" ->
        not
          (structured_temporary ~thread_source_is_feature ~environments)
    | "ThreadResume" -> true
    | "ThreadFork" -> not prediction_mode
    | _ -> false

  (* The rewrite is get_or_insert(true): an explicit Some(false)
     or Some(true) from the caller is preserved; only None
     becomes Some(true).  Applied once at dispatch so auxiliary
     CLI launches follow the same preference. *)
  let rewrite choice =
    match choice with Some _ -> choice | None -> Some true

  let apply ~kind ~prediction_mode ~thread_source_is_feature
      ~environments ~choice =
    if
      applies ~kind ~prediction_mode ~thread_source_is_feature
        ~environments
    then rewrite choice
    else choice
end

(* ---------------------------------------------------------------- *)
(* Cloud_channel: operations, receipts, losses, channel client.      *)
(* ---------------------------------------------------------------- *)

module Cloud_channel = struct
  let recovery_network_blocked =
    "The current network policy blocks cloud reconnection."

  (* MAX_RECOVERY_BACKOFF caps the worker recovery wait that the
     resume watchdog adds after dispatch (see handle ops). *)
  let max_recovery_backoff_secs = 30

  (* CloudOperation variants, declaration order, with the fields
     that distinguish them.  Unsupported operations must return
     an explicit error; they must not claim success. *)
  let operations =
    [ ("Request", [ "Box<ClientRequest>" ]);
      ("ForkThread", [ "thread_id"; "last_turn_id" ]);
      ("PrepareThreadResume", [ "request_id"; "params"; "history" ]);
      ("PrepareVisibleThread", [ "request_id"; "params"; "history" ]);
      ("CommitPreparedResume", []);
      ("SelectLoadedThread", [ "thread_id" ]);
      ("StartThreadWithEnvironment",
       [ "request_id"; "params"; "environment" ]);
      ("SubmitUserMessage", [ "Box<TurnStartParams>" ]);
      ("ThreadNameSaved", [ "ThreadSetNameParams" ]);
      ("ProbeRestoredTurn",
       [ "thread_id"; "cursor"; "timeout"; "refresh" ]);
      ("UnsubscribeIfIdle", [ "thread_id"; "identified" ]);
      ("ResumeDisconnectedThread",
       [ "thread_id"; "require_history"; "timeout"; "dispatched";
         "release" ]);
      ("Notify", [ "ClientNotification" ]);
      ("Resolve", [ "request_id"; "result" ]);
      ("Reject", [ "request_id"; "error" ]);
      ("Shutdown", []) ]

  let operation_notes =
    [ ("ForkThread", "allocate a child without selecting it or local settings");
      ("PrepareThreadResume",
       "provisional attachment, initial history on a scoped channel");
      ("PrepareVisibleThread", "visible background conversation, not selected");
      ("CommitPreparedResume", "sent after the caller prepared the view");
      ("SelectLoadedThread", "observed attachment, no new snapshot fetch");
      ("StartThreadWithEnvironment",
       "environment selection stays off the app-server wire");
      ("ThreadNameSaved", "name write already succeeded outside the queue");
      ("UnsubscribeIfIdle", "release only if the attachment has no live turn") ]

  (* CloudUserMessageReceipt: one server-decided admission, not
     completion.  Duplicate carries identity only; status must be
     read from history or the reply stream.  Serde externally
     tagged: Started/Steered wrap a Turn, Duplicate is a struct
     variant with optional turn_id. *)
  let receipt_variants =
    [ ("Started", "Turn"); ("Steered", "Turn");
      ("Duplicate", "turn_id: Option<String>") ]

  let receipt_rule =
    "admission is not completion; duplicate identity proves nothing"

  (* CloudCommand: optional skill download, the operation, and a
     single response oneshot.  Dropping a caller does not undo
     admission; workers must not retry mutations when the
     receiver has gone away. *)
  let command_fields = [ "download"; "operation"; "response" ]

  let command_rule =
    "no retry of mutations after the response receiver drops"

  (* CloudRecoveryRelease.install: send (ack, restored_turn_id);
     a closed release channel is BrokenPipe with this wording.
     Within the timeout the ack result propagates (closed ack is
     the same BrokenPipe); on timeout the ack receiver is closed
     and try_recv is given one last chance, else TimedOut with
     no message.  Dropping the token cancels the replacement. *)
  let reconnection_expired_message = "Cloud reconnection expired."

  let install_outcome ~release_send_ok ~ack_within_timeout ~ack_closed
      ~ack_ok ~late_ack_present ~late_ack_ok =
    if not release_send_ok then `Broken_pipe reconnection_expired_message
    else if ack_within_timeout && ack_closed then
      `Broken_pipe reconnection_expired_message
    else if ack_within_timeout then
      if ack_ok then `Installed else `Ack_error
    else if late_ack_present then
      if late_ack_ok then `Installed else `Ack_error
    else `Timed_out

  let install_note =
    "a replacement may receive the restored turn terminal header \
     after missing its final item"

  (* IdleReconnect watch state: Inactive is the default; Offered
     -> Opening on caller acceptance; Connected/CaughtUp carry
     the root id until the reconnected event clears them. *)
  let idle_reconnect_states =
    [ "Inactive"; "Offered"; "Opening"; "Connected"; "CaughtUp" ]

  let idle_reconnect_default = "Inactive"

  (* PreparedResumeEnded is a thiserror unit struct; its Display
     is the whole diagnostic. *)
  let prepared_resume_ended_message = "Prepared Cloud resume ended."

  (* SkillDownload.run: biased select, cancel wins ties.  When
     the fetch wins, the cancel receiver is closed BEFORE
     try_recv, so a concurrent interrupt either wins or reports
     that admission can no longer be withdrawn; a received
     cancel after close still discards the fetch result. *)
  let skill_download_outcome ~cancel_ready_first ~fetch_ready
      ~cancel_arrived_after_close =
    if cancel_ready_first then `Cancelled
    else if fetch_ready && cancel_arrived_after_close then `Discarded
    else if fetch_ready then `Admitted
    else `Pending

  (* SkillDownloads registry: register prunes closed senders
     before pushing (thread, sender); cancel extracts every
     entry for the thread and ORs the send results, so repeat
     cancels after the first report false. *)
  let register_pending pending thread =
    List.filter (fun (_, closed) -> not closed) pending
    @ [ (thread, false) ]

  let cancel_pending pending thread =
    let mine, rest =
      List.partition (fun (id, _) -> id = thread) pending
    in
    (rest, List.exists (fun (_, closed) -> not closed) mine)

  (* CloudRequestHandle fields, declaration order; only
     reconnect/visible/attached/plugin_catalog are pub(super). *)
  let handle_fields =
    [ "skill_download"; "reconnect"; "visible"; "history_login";
      "attached"; "commands"; "native"; "viewer"; "prepared_turns";
      "title_client"; "plugin_catalog" ]

  let handle_pub_super_fields =
    [ "reconnect"; "visible"; "attached"; "plugin_catalog" ]

  (* CloudStreamLosses: record increments remaining; supersede
     snapshots superseded = remaining (a successful replacement
     supersedes earlier losses even if it later ends);
     should_deliver decrements both counters per delivered-or-
     dropped loss, delivers only while superseded == 0 at entry,
     and removes the entry when remaining reaches 0.  Unknown
     threads always deliver.  The mutex recovers from poison. *)
  type pending_losses = { remaining : int; superseded : int }

  let record_loss losses thread =
    let current =
      try List.assoc thread losses
      with Not_found -> { remaining = 0; superseded = 0 }
    in
    (thread, { current with remaining = current.remaining + 1 })
    :: List.remove_assoc thread losses

  let supersede_losses losses thread =
    List.map
      (fun (id, entry) ->
        if id = thread then
          (id, { entry with superseded = entry.remaining })
        else (id, entry))
      losses

  let should_deliver losses thread =
    match List.assoc_opt thread losses with
    | None -> (losses, true)
    | Some entry ->
        let deliver = entry.superseded = 0 in
        let remaining = entry.remaining - 1 in
        let superseded = max 0 (entry.superseded - 1) in
        let losses =
          if remaining = 0 then List.remove_assoc thread losses
          else
            (thread, { remaining; superseded })
            :: List.remove_assoc thread losses
        in
        (losses, deliver)

  (* CloudClient fields: stopping watch, stream losses, handle,
     unbounded event receiver.  Events drain independently of
     request completion; workers must bound remote payloads. *)
  let client_fields = [ "stopping"; "stream_losses"; "handle"; "events" ]

  (* channel(capacity) is channel_with_native with every native
     piece None.  automatic (visible watch present) when there
     is no native client OR the plugin catalog supports
     recovery; command capacity clamps to >= 1; events are
     unbounded; history_login and prepared_turns start None;
     viewer/title/plugin/native are Arc-wrapped when present. *)
  let automatic_visible ~native_present ~catalog_supports_recovery =
    (not native_present) || catalog_supports_recovery

  let channel_plan =
    [ "commands mpsc channel(max(1, capacity))";
      "events unbounded channel";
      "visible watch only when automatic";
      "reconnect/attached/stopping defaults";
      "history_login = None; prepared_turns = None";
      "return (client, command receiver, event sender)" ]

  (* next_event filtering, in order, looping until an event
     survives or the channel closes:
     1. CloudInventoryChanged(Some(ThreadClosed)) whose loss is
        superseded is skipped;
     2. ThreadStreamDisconnected likewise by thread id;
     3. ThreadStreamReconnected clears Connected/CaughtUp for
        the same root and is delivered only when that clear
        actually modified the state -- a reconnected event for
        any other state/root is swallowed.
     Everything else returns immediately. *)
  let next_event_decision ~kind ~loss_deliverable ~reconnect_state
      ~reconnect_root_matches =
    match kind with
    | "inventory_thread_closed" | "stream_disconnected" ->
        if loss_deliverable then `Deliver else `Skip
    | "stream_reconnected" ->
        if
          (reconnect_state = "Connected" || reconnect_state = "CaughtUp")
          && reconnect_root_matches
        then `Clear_and_deliver
        else `Skip
    | _ -> `Deliver

  (* Client request/notify/resolve/reject delegate to the handle;
     notify wraps CloudOperation::Notify through unit(). *)
  let client_delegations =
    [ ("request", "handle.request");
      ("notify", "handle.unit(Notify)");
      ("resolve_server_request", "handle.resolve_server_request");
      ("reject_server_request", "handle.reject_server_request") ]

  (* shutdown: stopping watch is set true BEFORE the Shutdown
     unit is sent, under the 5s SHUTDOWN_TIMEOUT; expiry is
     TimedOut with this wording, a unit error propagates. *)
  let shutdown_timeout_message = "cloud backend shutdown timed out"

  let shutdown_plan =
    [ "stopping.send_replace(true)";
      "timeout(5s, unit(Shutdown))";
      "expiry -> TimedOut wording; unit error propagates" ]
end

(* ---------------------------------------------------------------- *)
(* Cloud_handle_operations: CloudRequestHandle method bodies.        *)
(* ---------------------------------------------------------------- *)

module Cloud_handle_operations = struct
  (* wait_for_skill_download subscribes to the registry watch and
     waits for a live (not closed) entry for the thread; the
     wait result is ignored, so a closed watch also returns. *)
  let wait_for_download_rule =
    "wait_for any pending entry with this thread and open sender"

  (* uploaded_skills without a plugin catalog is a fabricated
     empty catalog (linked Some(default), chatgpt Some([])),
     not an error; with a catalog it delegates. *)
  let uploaded_skills_route ~catalog_present =
    if catalog_present then `Catalog else `Empty_catalog

  let empty_catalog_shape = [ ("linked", "Some(default)"); ("chatgpt", "Some([])") ]

  (* viewer returns the (user, account) captured at connection
     time even if the local login changes later. *)
  let viewer_rule = "connection-time user/workspace, not current login"

  (* discover_thread: no native client -> Ok(None); a miss ->
     Ok(None); a hit gets paginated-history rewriting and a
     serde round-trip into the protocol Thread type, keeping
     the unread flag beside it. *)
  let discover_plan =
    [ "native absent -> Ok(None)";
      "client.discover_thread miss -> Ok(None)";
      "use_paginated_history(thread)";
      "serde round-trip to protocol Thread";
      "Ok(Some((thread, unread)))" ]

  (* has_attachment: Relaxed attached flag AND command channel
     still open; either alone is not enough. *)
  let has_attachment ~attached ~commands_closed =
    attached && not commands_closed

  (* generate_thread_title runs outside the command queue on the
     title client; absent client is io::Error::other. *)
  let title_unavailable_message = "Cloud title generation is unavailable"

  (* Native reads share a shape: absent native client yields
     None (viewing/preview/name) or an other-error (turns/file);
     reads race commands.closed() biased-first, so a retired
     worker wins over a ready page; closed wording is fixed. *)
  let backend_closed_message = "Cloud backend closed"

  let native_absent_shape operation =
    match operation with
    | "read_native_thread_for_viewing" | "read_native_thread_preview"
    | "read_native_thread_name" | "save_native_thread_name" -> `None
    | _ -> `Other_error

  let history_unavailable_message = "Cloud history is unavailable"
  let file_preview_unavailable_message = "Cloud file previews are unavailable"

  let unsupported_metadata_message =
    "The cloud returned unsupported conversation metadata."

  (* read_native_thread_for_viewing maps only the serde
     round-trip failure to the unsupported-metadata wording;
     the native read error propagates as-is. *)
  let viewing_plan =
    [ "native absent -> None";
      "client.read_thread";
      "use_paginated_history";
      "serde round-trip or unsupported-metadata error" ]

  (* Turns/file/preview reads are display/history only: a
     stalled item request must never delay the active chat's
     interrupt, and preview callers must still resume before
     accepting input. *)
  let off_queue_reads =
    [ "read_native_thread_turns"; "read_file_preview";
      "read_native_thread_preview" ]

  (* preview_login_is_current: no catalog -> false; closed
     commands or stale model catalog short-circuit before the
     credential check, and both are rechecked after it. *)
  let preview_login_current ~catalog_present ~commands_closed_before
      ~catalog_current_before ~bound_login_current ~commands_closed_after
      ~catalog_current_after =
    catalog_present && not commands_closed_before && catalog_current_before
    && bound_login_current && not commands_closed_after
    && catalog_current_after

  (* save_native_thread_name: native write first, then the
     ThreadNameSaved unit so the worker applies it in order;
     either failure aborts the pair. *)
  let save_name_plan =
    [ "native absent -> None";
      "client.set_thread_name(thread_id, name)";
      "unit(ThreadNameSaved(params))";
      "Ok(())" ]

  (* reconnect_idle_thread accepts a quiet Attach only for the
     displayed conversation: Offered(root) with root == thread
     becomes Opening(root) and reports true; every other state
     is untouched and reports false. *)
  let reconnect_idle ~state ~root ~thread_id =
    if state = "Offered" && root = thread_id then ("Opening", true)
    else (state, false)

  (* probe_restored_turn pages thread/turns/list through the
     worker: each page is a fresh ProbeRestoredTurn operation
     with its own refresh oneshot; finding the turn returns the
     refresh sender only when its status is not InProgress;
     pagination follows next_cursor only into unvisited cursors
     (a repeat cursor ends the probe with None, as does a
     missing cursor). *)
  let probe_page_decision ~found ~in_progress ~next_cursor ~visited =
    if found then
      if in_progress then `Found_running_no_refresh
      else `Found_finished_with_refresh
    else
      match next_cursor with
      | Some cursor when not (List.mem cursor visited) -> `Next_page cursor
      | _ -> `Not_found

  let probe_decode_label = "thread/turns/list"

  (* resume_disconnected_thread: queue time is bounded separately
     from the worker budget.  The watchdog waits up to timeout
     for dispatch; only after dispatch does it sleep
     timeout + MAX_RECOVERY_BACKOFF.  Biased select prefers a
     ready response on expiry.  The reply decodes as
     Option<ThreadResumeResponse> under thread/resume, and the
     returned release token carries the same timeout. *)
  let resume_watchdog_secs ~timeout_secs ~dispatched =
    if dispatched then Some (timeout_secs + Cloud_channel.max_recovery_backoff_secs)
    else None

  let resume_plan =
    [ "release + dispatched oneshots";
      "send ResumeDisconnectedThread";
      "watchdog: timeout for dispatch, then timeout+30s";
      "biased select request vs watchdog TimedOut";
      "decode Option<ThreadResumeResponse> as thread/resume";
      "return (settings, CloudRecoveryRelease{release, timeout})" ]

  (* model_catalog_is_current is vacuously true with no native
     client (is_none_or), unlike the voice check below. *)
  let model_catalog_current ~native_present ~catalog_current =
    (not native_present) || catalog_current

  (* matches_voice_login: catalog must exist, its current token
     must match, commands must be open, and a native client must
     match the account and still be catalog-current; evaluation
     is left-to-right with the token check first. *)
  let matches_voice_login ~catalog_present ~token_matches ~commands_closed
      ~native_present ~account_matches ~catalog_current =
    catalog_present && token_matches && not commands_closed && native_present
    && account_matches && catalog_current

  (* model_list: a caller-supplied model_provider is invalid
     params (-32602) before any fetch; fetch errors, an account
     change after fetch, and unparseable bodies all become
     -32000 with distinct wordings. *)
  let model_provider_error_code = -32602

  let model_provider_message =
    "Cloud model discovery uses the server's model provider."

  let model_list_error_code = -32000
  let model_catalog_changed_message = "Cloud model catalog account changed."
  let model_catalog_invalid_message = "Invalid Cloud model catalog response."

  let model_list_outcome ~provider_present ~fetch_ok ~catalog_current
      ~parse_ok =
    if provider_present then
      `Rpc_error (model_provider_error_code, model_provider_message)
    else if not fetch_ok then `Rpc_error (model_list_error_code, "fetch error text")
    else if not catalog_current then
      `Rpc_error (model_list_error_code, model_catalog_changed_message)
    else if not parse_ok then
      `Rpc_error (model_list_error_code, model_catalog_invalid_message)
    else `Ok

  (* list_saved_environments: absent native and a post-fetch
     account change both report InvalidCredentials, hiding
     which one happened. *)
  let saved_environments_outcome ~native_present ~fetch_ok ~catalog_current =
    if not native_present then `Invalid_credentials
    else if not fetch_ok then `Fetch_error
    else if not catalog_current then `Invalid_credentials
    else `Ok

  (* submit_user_message decodes under the private label
     cloud/submitUserMessage; submit once with a stable message
     ID, never auto-resend (an error can mean admission is
     unknown).  fork_thread decodes under thread/fork. *)
  let submit_decode_label = "cloud/submitUserMessage"
  let fork_decode_label = "thread/fork"

  (* set_visible_threads replaces the watch set when the visible
     sender exists and reports its existence either way; false
     means the serving login cannot be rechecked for automatic
     attach. *)
  let set_visible ~visible_present =
    if visible_present then `Replaced_true else `Absent_false

  (* prepare_resume: scoped history channel capacity is 1;
     visible selects PrepareVisibleThread and keeps the plugin
     catalog as history_login, non-visible drops it.  The
     scoped handle clones reconnect/attached, clears visible/
     native/viewer/title/plugin, resets skill downloads, and
     keeps prepared_turns only when a native client exists
     (keyed by the resume thread id).  Dropping it without
     committing discards the new attachment. *)
  let prepared_history_capacity = 1

  let prepare_operation ~visible =
    if visible then "PrepareVisibleThread" else "PrepareThreadResume"

  let scoped_handle_fields ~visible ~native_present =
    [ ("commands", "scoped channel(1)");
      ("reconnect", "cloned"); ("attached", "cloned");
      ("visible", "None");
      ("history_login", if visible then "plugin_catalog clone" else "None");
      ("native", "None"); ("viewer", "None");
      ("prepared_turns",
       if native_present then "Some((thread_id, native clone))" else "None");
      ("title_client", "None");
      ("skill_download", "fresh default");
      ("plugin_catalog", "None") ]

  (* commit_prepared_resume decodes Option<bool> under
     thread/resume and defaults None to false; it reports
     whether the existing reply stream continued. *)
  let commit_outcome reused = match reused with Some b -> b | None -> false

  (* select_loaded_thread is select_batch == Some(true): a busy
     batch (None) and a miss (Some(false)) both report false
     here.  select_visible_thread retries busy batches up to 32
     times so an unbroken event stream cannot block admission
     forever, then reports false. *)
  let select_loaded batch = batch = Some true
  let select_visible_attempts = 32

  let select_visible batches =
    let rec go attempts = function
      | [] -> false
      | Some selected :: _ -> selected
      | None :: rest ->
          if attempts >= select_visible_attempts then false
          else go (attempts + 1) rest
    in
    go 1 batches

  let select_decode_label = "select loaded Cloud thread"

  (* unsubscribe_if_idle: an RPC error becomes io::Error::other
     of its message; the value decodes as Option<bool> with
     None defaulting false; retained true yields the identified
     receiver, which names the live turn or closes on release. *)
  let unsubscribe_outcome ~rpc_error ~retained =
    match rpc_error with
    | Some message -> `Other_error message
    | None -> if commit_outcome retained then `Retained_receiver else `Released

  (* send(): skill-download registration happens before enqueue
     and only for SubmitUserMessage / Request(TurnStart) whose
     input selects builtin skills; registration is keyed by the
     params thread id.  Enqueue failure and a dropped response
     are distinct BrokenPipe wordings. *)
  let send_closed_message = "cloud backend is closed"
  let send_dropped_message = "cloud backend dropped its response"

  let download_registration ~operation_kind ~selected_skills =
    (operation_kind = "SubmitUserMessage" || operation_kind = "TurnStart")
    && selected_skills <> []

  (* unit() discards the success value and maps an RPC error to
     io::Error::other(message), losing code and data. *)
  let unit_error message = `Other_error message

  (* request() boxes the inner future (stack limit in the shared
     TUI path) and, after it completes, revalidates the history
     login: a changed sign-in replaces even a successful result
     with CloudRecoverySignInChanged. *)
  let request_outcome ~history_login_present ~login_current ~result_ok =
    if history_login_present && not login_current then `Sign_in_changed
    else if result_ok then `Ok
    else `Inner_error

  (* request_page_or_command routing order:
     1. TurnInterrupt cancels that thread's skill download first,
        then still routes normally;
     2. FeedbackUpload with a native client is gated off-queue;
     3. ThreadTurnsList on the prepared scope reads off-queue;
     4. ModelList with a native catalog reads off-queue;
     5. PluginInstalled with a catalog and no cwds/suggestion
        names reads off-queue;
     6. everything else is a worker Request operation. *)
  let request_routing ~kind ~native_present ~prepared_scope_matches
      ~catalog_present ~plugin_params_bare =
    match kind with
    | "FeedbackUpload" when native_present -> `Feedback_off_queue
    | "ThreadTurnsList" when prepared_scope_matches -> `Prepared_turns_off_queue
    | "ModelList" when native_present -> `Model_catalog_off_queue
    | "PluginInstalled" when catalog_present && plugin_params_bare ->
        `Plugin_catalog_off_queue
    | _ -> `Worker_request

  let interrupt_cancels_download kind = kind = "TurnInterrupt"

  (* Feedback gate: include_logs must be true, the
     internal_safety_share_consent tag must be exactly v1, and
     extra_log_files must be absent or empty; any failure is
     -32602 with this wording, checked before the login
     revalidation.  The upload uses thread_id or empty string,
     classification and optional reason; the Sentry event id
     returns in the threadId field. *)
  let feedback_consent_tag = "internal_safety_share_consent"
  let feedback_consent_value = "v1"
  let feedback_error_code = -32602

  let feedback_gate_message =
    "Cloud feedback requires consent to share saved history and \
     cannot include local files."

  let feedback_gate_ok ~include_logs ~consent ~extra_log_files =
    include_logs && consent = Some feedback_consent_value
    && (extra_log_files = None || extra_log_files = Some [])

  let feedback_response_field = "threadId"

  (* Prepared turns read: biased select on the scoped channel
     closing (PreparedResumeEnded) vs the page read; inside,
     the history login is checked before list_turns, and
     history_result is told whether a history login exists. *)
  let prepared_turns_plan =
    [ "biased: commands.closed -> PreparedResumeEnded";
      "history login current or CloudRecoverySignInChanged";
      "list_turns(client, params clone)";
      "history_result(page, history_login.is_some())" ]
end

(* ---------------------------------------------------------------- *)
(* Reply_handle: retained single-use server-request reply.           *)
(* ---------------------------------------------------------------- *)

module Reply_handle = struct
  (* Fields: originating client handle, request id, shared
     claimed flag.  Debug prints only the redacted form. *)
  let fields = [ "client"; "request_id"; "claimed" ]
  let debug_form = "AppServerReplyHandle([redacted])"

  (* Capture happens at event ingress on the originating
     connection; request ids may be reused by other connections
     and must never select a client.  Clones share the claimed
     flag; dropping a handle sends nothing, keeps no worker
     alive, and never reconnects or retries. *)
  let capture_rule = "originating connection only; ids do not select clients"

  (* claim is a compare-exchange false->true (AcqRel success,
     Acquire failure); a second resolve or reject, in any
     combination and through any clone, is InvalidInput with
     this wording and submits nothing.  The claim is taken
     before the send, so a failed send still consumes it and
     the outcome may be unknown. *)
  let already_used_message = "app-server reply handle already used"

  let claim ~already_claimed =
    if already_claimed then `Invalid_input already_used_message
    else `Claimed

  let resolve_plan =
    [ "claim() first"; "client.resolve_server_request(id clone, result)" ]

  let reject_plan =
    [ "claim() first";
      "client.reject_server_request(id clone, error)";
      "never fall back to another connection" ]
end

(* ---------------------------------------------------------------- *)
(* App_server_path: host-platform path rules.                        *)
(* ---------------------------------------------------------------- *)

module App_server_path = struct
  (* from_app_server wraps verbatim; from_absolute_str accepts a
     leading slash or a Windows absolute path, else None. *)
  let is_windows_absolute path =
    let n = String.length path in
    (n >= 3
     && ((path.[0] >= 'a' && path.[0] <= 'z')
         || (path.[0] >= 'A' && path.[0] <= 'Z'))
     && path.[1] = ':'
     && (path.[2] = '\\' || path.[2] = '/'))
    || starts_with "\\\\" path
    || starts_with "//" path

  let from_absolute_str raw =
    if starts_with "/" raw || is_windows_absolute raw then Some raw
    else None

  (* components splits on both separators for Windows paths,
     slash only otherwise, dropping empty parts -- so a POSIX
     path keeps backslashes inside components, and a drive
     prefix stays attached to its colon component. *)
  let components path =
    let windows = is_windows_absolute path in
    let rec split i current acc =
      if i >= String.length path then
        List.rev (if current = "" then acc else current :: acc)
      else
        let c = path.[i] in
        if c = '/' || (windows && c = '\\') then
          split (i + 1) "" (if current = "" then acc else current :: acc)
        else split (i + 1) (current ^ String.make 1 c) acc
    in
    split 0 "" []

  (* join trims trailing separators of the host kind, then adds
     exactly one separator of that kind; joining onto a root
     therefore yields a doubled leading separator shape only
     through the trim ("/" -> "" + "/" + segment). *)
  let trim_end_separators windows path =
    let n = ref (String.length path) in
    while
      !n > 0
      && (path.[!n - 1] = '/' || (windows && path.[!n - 1] = '\\'))
    do
      decr n
    done;
    String.sub path 0 !n

  let join path segment =
    let windows = is_windows_absolute path in
    let separator = if windows then "\\" else "/" in
    trim_end_separators windows path ^ separator ^ segment

  (* Display is the raw string; equality is string equality. *)
  let display path = path
end

(* ---------------------------------------------------------------- *)
(* Remote_address: CLI remote endpoint resolution.                   *)
(* ---------------------------------------------------------------- *)

module Remote_address = struct
  (* unix:// with an empty remainder resolves the control socket
     under CODEX_HOME (context wording on home failure); a
     non-empty remainder is made absolute relative to the
     current directory.  No other unix form is accepted. *)
  let unix_prefix = "unix://"
  let codex_home_context = "failed to resolve CODEX_HOME"

  let unix_route addr =
    if starts_with unix_prefix addr then
      let rest =
        String.sub addr (String.length unix_prefix)
          (String.length addr - String.length unix_prefix)
      in
      if rest = "" then `Default_control_socket else `Path rest
    else `Not_unix

  (* WebSocket form: ws/wss scheme, a host, an explicit port,
     path exactly "/", and no query or fragment.  The stored
     URL is the parsed URL re-serialized, not the raw input. *)
  let websocket_shape_ok ~scheme ~host_present ~explicit_port ~path
      ~query_present ~fragment_present =
    (scheme = "ws" || scheme = "wss") && host_present && explicit_port
    && path = "/" && not query_present && not fragment_present

  (* Explicit-port detection: a parsed non-default port counts
     directly; a default port (80 ws, 443 wss) is normalized
     away by the URL parser, so the authority text is compared
     against host:default, with userinfo stripped at the last
     '@' and IPv6 hosts bracketed.  Any other scheme, a missing
     host, or a missing "://" makes it false. *)
  let default_port scheme =
    match scheme with "ws" -> Some 80 | "wss" -> Some 443 | _ -> None

  let authority_of addr =
    match find_sub addr "://" with
    | None -> None
    | Some i ->
        let rest =
          String.sub addr (i + 3) (String.length addr - i - 3)
        in
        let stop =
          List.fold_left
            (fun acc c ->
              match find_sub rest (String.make 1 c) with
              | Some j -> min acc j
              | None -> acc)
            (String.length rest) [ '/'; '?'; '#' ]
        in
        Some (String.sub rest 0 stop)

  let host_and_port authority =
    let rec last_at i =
      if i < 0 then None
      else if authority.[i] = '@' then Some i
      else last_at (i - 1)
    in
    match last_at (String.length authority - 1) with
    | None -> authority
    | Some i ->
        String.sub authority (i + 1) (String.length authority - i - 1)

  let explicit_default_port ~addr ~scheme ~host =
    match (default_port scheme, authority_of addr) with
    | Some port, Some authority ->
        let expected_host =
          if contains_sub host ":" then "[" ^ host ^ "]" else host
        in
        host_and_port authority
        = expected_host ^ ":" ^ string_of_int port
    | _ -> false

  (* Both the unparseable and the wrong-shape cases bail with
     the same wording, quoting the raw address. *)
  let invalid_address_message addr =
    "invalid remote address `" ^ addr
    ^ "`; expected `ws://host:port`, `wss://host:port`, `unix://`, \
       or `unix://PATH`"

  (* resolve_remote_endpoint: the token-env flag without a
     remote is an error before any env read; with a remote, the
     endpoint must be a websocket whose URL supports carrying
     the credential (wss or loopback ws) -- unix sockets and
     plain remote ws share the second wording. *)
  let token_env_requires_remote =
    "`--remote-auth-token-env` requires `--remote`."

  let token_env_requires_secure =
    "`--remote-auth-token-env` requires a `wss://` or loopback \
     `ws://` remote."

  let endpoint_route ~remote_present ~token_env_present ~endpoint_kind
      ~url_supports_credential =
    if not token_env_present then `Endpoint_as_is
    else if not remote_present then `Error token_env_requires_remote
    else if endpoint_kind = "WebSocket" && url_supports_credential then
      `Fill_from_env
    else `Error token_env_requires_secure

  (* Env read: unset and empty are distinct wordings naming the
     variable; the value is trimmed before the empty check, so
     a whitespace-only value is empty.  The value itself is
     never logged or stored anywhere but the endpoint slot. *)
  let env_unset_message name =
    "environment variable `" ^ name ^ "` is not set"

  let env_empty_message name =
    "environment variable `" ^ name ^ "` is empty"

  let env_value_outcome ~name ~value =
    match value with
    | None -> `Error (env_unset_message name)
    | Some raw ->
        let trimmed = trim raw in
        if trimmed = "" then `Error (env_empty_message name)
        else `Value trimmed
end

module Filename_scan = struct
  (* Standing item: no serial/index/vague filenames in
     occx/lib/appserver (roundNN, _rNN, tail, longtail, deep,
     misc, extra, partN, v2 and kin).  This file is named for
     its semantic class: client handle + cloud channel. *)
  let forbidden_fragments =
    [ "round"; "_r"; "tail"; "longtail"; "deep"; "misc"; "extra";
      "part"; "v2" ]

  let filename_ok name =
    not (List.exists (fun fragment -> contains_sub name fragment)
           forbidden_fragments)
end

module Differential_scan = struct
  let entries =
    [ "client surface reexports|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel Client_surface|state-compare|legacy core config edit only timeouts pinned";
      "client initialize params shape|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel In_process_facade|jsonrpc-bytes|oauth attestation false opt out empty none title none";
      "client runtime start args|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel In_process_facade|state-compare|noop thread config loader initialize only fields dropped";
      "client command variants|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel In_process_facade|state-compare|five commands oneshot each request boxed";
      "client prefer search gate|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel In_process_facade|state-compare|experimental cli exec feature all required";
      "client capacity clamp channels|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel In_process_facade|state-compare|max one command and event queue same capacity";
      "client worker request detach|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel In_process_facade|notification-order|detached wait loop keeps draining events";
      "client cancellable methods|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel In_process_facade|state-compare|verification and search six only receiver close drops";
      "client auth refresh reject|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel In_process_facade|jsonrpc-bytes|minus thirty two thousand never forwarded warn only";
      "client event stream disable|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel In_process_facade|notification-order|queue failure disables stream commands continue";
      "client broken pipe wordings|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel In_process_facade|jsonrpc-bytes|worker shared reply names operation";
      "client shutdown sequence|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel In_process_facade|state-compare|drop events first forty five seconds abort expiry";
      "handle platform metadata|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel Request_handle_dispatch|state-compare|inprocess local remote reported cloud none";
      "handle cloud only operations|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel Request_handle_dispatch|jsonrpc-bytes|skills bail environment unsupported decode label";
      "handle request routing|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel Request_handle_dispatch|state-compare|remote preference client remote via handle";
      "search preference eligibility|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel Search_preference|state-compare|start resume fork prediction structured temporary";
      "search preference rewrite|app-server-client/src/lib.rs|codex_appserver_client_handle_cloud_channel Search_preference|state-compare|get or insert true explicit preserved";
      "cloud operation inventory|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_channel|state-compare|sixteen operations unsupported explicit error";
      "cloud receipt semantics|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_channel|jsonrpc-bytes|started steered duplicate admission not completion";
      "cloud recovery release install|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_channel|state-compare|closed broken pipe timeout late ack chance";
      "cloud skill download cancel|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_channel|notification-order|biased cancel close before try recv registry prune";
      "cloud stream losses fold|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_channel|state-compare|supersede snapshot decrement remove at zero";
      "cloud channel automatic visible|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_channel|state-compare|no native or recovery catalog unbounded events";
      "cloud next event filtering|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_channel|notification-order|closed disconnected superseded reconnected clear only";
      "cloud handle native reads|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_handle_operations|state-compare|absent none or other error closed biased";
      "cloud preview login recheck|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_handle_operations|state-compare|closed catalog checked before and after";
      "cloud probe restored paging|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_handle_operations|state-compare|finished refresh only unvisited cursor ends";
      "cloud resume watchdog|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_handle_operations|state-compare|dispatch bound then timeout plus thirty biased";
      "cloud model list errors|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_handle_operations|jsonrpc-bytes|provider invalid params fetch changed invalid codes";
      "cloud prepare scoped handle|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_handle_operations|state-compare|capacity one visible history login fields cleared";
      "cloud select batch retries|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_handle_operations|state-compare|loaded some true visible thirty two busy retries";
      "cloud request routing order|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_handle_operations|state-compare|interrupt cancel feedback prepared model plugin worker";
      "cloud feedback gate|app-server-client/src/cloud.rs|codex_appserver_client_handle_cloud_channel Cloud_handle_operations|jsonrpc-bytes|logs consent version one no local files thread id";
      "reply handle single use|app-server-client/src/server_request.rs|codex_appserver_client_handle_cloud_channel Reply_handle|state-compare|claim before send clone shared redacted debug";
      "app server path rules|app-server-client/src/path.rs|codex_appserver_client_handle_cloud_channel App_server_path|state-compare|windows drive unc components join separator trim";
      "remote address resolution|app-server-client/src/remote_addr.rs|codex_appserver_client_handle_cloud_channel Remote_address|state-compare|unix default explicit default port shape env gates";
      "filename norm scan client channel|occx/lib/appserver|codex_appserver_client_handle_cloud_channel Filename_scan|file-compare|standing item zero residue" ]

  let entry_count = List.length entries
  let first_index = 367
  let last_index = first_index + entry_count - 1
  let verdict = "not-run"
end

module Precision = struct
  let constants =
    [ ("shutdown_timeout_secs", "5");
      ("in_process_shutdown_timeout_secs", "45");
      ("auth_refresh_reject_code", "-32000");
      ("max_recovery_backoff_secs", "30");
      ("prepared_history_capacity", "1");
      ("select_visible_attempts", "32");
      ("model_provider_error_code", "-32602");
      ("model_list_error_code", "-32000");
      ("feedback_error_code", "-32602");
      ("ws_default_port", "80"); ("wss_default_port", "443") ]

  let ordering_corners =
    [ "prefer_search_mcp decided before start args are consumed";
      "search preference applied in worker for in-process, at handle for remote";
      "auth refresh rejection never reaches the event queue";
      "event queue failure disables forwarding, not command service";
      "shutdown drops event_rx before sending Shutdown";
      "claim precedes reply send, so failure still consumes the handle";
      "supersede snapshots remaining; later losses deliver normally";
      "reconnected event delivered only when it clears Connected/CaughtUp";
      "history login revalidation replaces a successful request result";
      "feedback gate checked before preview login revalidation";
      "TurnInterrupt cancels the download before routing the interrupt";
      "env credential trimmed before the empty check" ]

  (* Wire anchors over the reused ococ-shaped json/rpc modules. *)
  let wire_anchors =
    (J.obj [ ("jsonrpc", J.str R.jsonrpc_version) ], R.jsonrpc_version)

  let self_check_values =
    [ Client_surface.shutdown_timeout_secs;
      Client_surface.in_process_shutdown_timeout_secs;
      In_process_facade.auth_refresh_reject_code;
      Cloud_channel.max_recovery_backoff_secs;
      Cloud_handle_operations.select_visible_attempts;
      Differential_scan.entry_count;
      List.length Cloud_channel.operations ]
end
