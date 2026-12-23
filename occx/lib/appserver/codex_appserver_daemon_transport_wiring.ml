(* Live host-root wiring semantics (T8 semantic round 9): the
   transport host root, daemon lifecycle, typed-codec generation
   landing, JSON-Schema document reference surface, and thread/turn
   live-session wiring.  Semantics only: nothing here binds a
   socket, spawns a daemon, installs a signal handler, or runs a
   login / dialogue flow (12h hard rule to 2026-12-24 07:36 CST).
   Each module is the decision / state-machine / ordered-plan
   transcription the integrator's live body must follow step for
   step; effectful steps are named, never performed.

   Upstream (openai/codex 52baeae, codex-rs/):
   - Host_root      app-server/src/lib.rs (run_main,
                    run_main_with_transport_options, ShutdownState,
                    outbound router task, processor loop) +
                    app-server/src/main.rs (AppServerArgs) +
                    app-server/src/transport.rs (route_outgoing_
                    envelope, DeliveryPolicy) +
                    app-server/src/managed_daemon.rs +
                    app-server/src/daemon_thread_recovery.rs +
                    app-server/src/connection_cleanup.rs
   - Transport_host app-server-transport/src/{lib,outgoing_message,
                    daemon_shutdown,daemon_recovery}.rs +
                    transport/{mod,stdio,websocket,unix_socket}.rs
   - Daemon         app-server-daemon/src/{lib,launch,settings,
                    client,thread_recovery,update_policy}.rs +
                    backend/{mod,pid,pid_start}.rs + README.md
                    lifecycle contract
   - Codec_gen      app-server-protocol/src/protocol/common.rs
                    (client/server/notification definition macros:
                    generated ClientRequest / ClientResponse /
                    ClientResponsePayload / ServerRequest /
                    ServerResponse enums, serialization scopes,
                    experimental entries, schema exporters) +
                    rpc.rs envelope
   - Schema_ref     app-server-protocol/src/{export,
                    precomputed_exports}.rs reference surface +
                    schema/json/** (335 committed stable documents;
                    bodies are the protocol track's, this module
                    copies only the reference / validation face)
   - Session_live   app-server/src/{message_processor,
                    connection_rpc_gate,turn_admission,
                    request_serialization,outgoing_message,
                    error_code}.rs live-session wiring

   Reuse (iron rule, CONTRACT section 6): Codex_json (ococ
   lib/json.ml accessor shape), Codex_rpc envelope + error
   constructors, Codex_transport listen-URL / channel constants /
   websocket frame-codec shape (ococ lib/websocket.ml ancestry,
   transcribed there), Codex_methods registry,
   Codex_params/Codex_params_table params codec,
   Codex_responses/Codex_responses_table response codec,
   Codex_appserver_oauth_feedback_remote_semantics.Schema / Codex_appserver_permissions_history_account_semantics.Export emitter constants.
   ococ has no app-server host root, daemon lifecycle, or
   generated-codec registry (opencode server semantics differ),
   so those decision layers are new writes over the reused
   tables.  No dune dependency on the ococ main library. *)

module J = Codex_json
module R = Codex_rpc
module M = Codex_methods
module Transport = Codex_transport
module Params = Codex_params
module Params_table = Codex_params_table
module Responses = Codex_responses
module Responses_table = Codex_responses_table

(* ---------- shared pure helpers (no upstream counterpart) ---------- *)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let strip_prefix prefix s =
  if starts_with prefix s then
    Some
      (String.sub s (String.length prefix)
         (String.length s - String.length prefix))
  else None

let split_on_char c s =
  let rec go start i acc =
    if i = String.length s then
      List.rev (String.sub s start (i - start) :: acc)
    else if s.[i] = c then
      go (i + 1) (i + 1) (String.sub s start (i - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

let trim s =
  let n = String.length s in
  let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let lo = ref 0 in
  while !lo < n && is_space s.[!lo] do
    incr lo
  done;
  let hi = ref (n - 1) in
  while !hi >= !lo && is_space s.[!hi] do
    decr hi
  done;
  if !hi < !lo then "" else String.sub s !lo (!hi - !lo + 1)

let lowercase_ascii s =
  String.map
    (fun c ->
      if c >= 'A' && c <= 'Z' then Char.chr (Char.code c + 32) else c)
    s

let join_path dir name =
  if dir = "" then name
  else if ends_with "/" dir then dir ^ name
  else dir ^ "/" ^ name

let parent_path path =
  match String.rindex_opt path '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub path 0 i)

let file_name path =
  match String.rindex_opt path '/' with
  | None -> path
  | Some i -> String.sub path (i + 1) (String.length path - i - 1)

(* Path::with_extension: replaces the final extension (the part
   after the last '.' in the file name), or appends when there is
   none; a leading-dot file name has no extension. *)
let with_extension path ext =
  let name = file_name path in
  let stem =
    match String.rindex_opt name '.' with
    | Some 0 | None -> name
    | Some i -> String.sub name 0 i
  in
  let dir = match parent_path path with Some d -> d | None -> "" in
  join_path dir (stem ^ "." ^ ext)

let opt_field name = function
  | None -> []
  | Some value -> [ (name, value) ]

(* ================================================================= *)
(* Host_root: app-server/src/lib.rs + main.rs + transport.rs         *)
(* ================================================================= *)

module Host_root = struct
  let log_format_env_var = "LOG_FORMAT"
  let otel_service_name = "codex-app-server"
  let test_user_config_file_env_var = "CODEX_APP_SERVER_TEST_USER_CONFIG_FILE"
  let sqlite_recovery_config_warning_summary =
    "Codex rebuilt its local database"

  type log_format = Log_default | Log_json

  (* LogFormat::from_env_value: trim + ascii-lowercase, only
     exactly "json" selects JSON. *)
  let log_format_of_env_value = function
    | Some value ->
        if lowercase_ascii (trim value) = "json" then Log_json
        else Log_default
    | None -> Log_default

  (* stderr_span_events: FmtSpan::NEW | FmtSpan::CLOSE. *)
  let stderr_span_events = [ "NEW"; "CLOSE" ]

  (* AppServerExit: Graceful vs Forced (executables exit before
     dropping their runtime; libraries must not exit their host). *)
  type app_server_exit = Exit_graceful | Exit_forced

  type plugin_startup_tasks = Plugin_start | Plugin_skip

  type remote_control_startup_mode =
    | Rc_resolve_persisted
    | Rc_enabled_ephemeral
    | Rc_disabled_ephemeral

  type code_mode_host_transport = Code_mode_local | Code_mode_grpc of string

  (* AppServerRuntimeOptions + Default. *)
  type runtime_options = {
    log_dir_requested : bool;
    legacy_option_warnings : string list;
    cloud_skills_snapshot : string option;
    code_mode_host_transport : code_mode_host_transport;
    plugin_startup_tasks : plugin_startup_tasks;
    remote_control_startup_mode : remote_control_startup_mode;
    install_shutdown_signal_handler : bool;
    managed_daemon : bool;
    (* PluginMcpLaunchArgs is opaque here (plugin_mcp_launch.rs
       surface transcribed in earlier rounds). *)
    plugin_mcp_launch_present : bool;
  }

  let default_runtime_options =
    {
      log_dir_requested = false;
      legacy_option_warnings = [];
      cloud_skills_snapshot = None;
      code_mode_host_transport = Code_mode_local;
      plugin_startup_tasks = Plugin_start;
      remote_control_startup_mode = Rc_resolve_persisted;
      install_shutdown_signal_handler = true;
      managed_daemon = false;
      plugin_mcp_launch_present = false;
    }

  (* run_main: stdio transport, SessionSource::VSCode, default
     websocket auth, default runtime options; maps exit to (). *)
  let run_main_defaults =
    ( Transport.Stdio,
      "vscode",
      default_runtime_options )

  (* managed_daemon is only true for a unix-socket transport with
     the runtime flag set; raise_nofile_limit runs only then. *)
  let managed_daemon_active transport options =
    (match transport with Transport.Unix_socket _ -> true | _ -> false)
    && options.managed_daemon

  let nofile_limit = 4096

  (* managed_daemon.rs::raise_nofile_limit target computation:
     max(cur, min(max, 4096)); no-op when target = cur. *)
  let nofile_target ~cur ~max_ = max cur (min max_ nofile_limit)

  type remote_control_policy = Rc_allowed | Rc_disabled_by_requirements

  (* allow_remote_control requirement present and false disables. *)
  let remote_control_policy_of_requirement = function
    | Some false -> Rc_disabled_by_requirements
    | Some true | None -> Rc_allowed

  let remote_control_explicitly_requested mode =
    mode = Rc_enabled_ephemeral

  (* Early hard error, before any acceptor starts. *)
  let remote_control_startup_error ~policy ~mode =
    if
      remote_control_explicitly_requested mode
      && policy = Rc_disabled_by_requirements
    then
      Some
        ( "InvalidInput",
          "remote control is disabled by managed requirements" )
    else None

  let websocket_compression_of_feature enabled =
    if enabled then Transport.Zstd else Transport.Plain

  let single_client_mode transport =
    match transport with Transport.Stdio -> true | _ -> false

  (* Graceful signal restart is disabled in stdio single-client
     mode (the stdio transport owns SIGTERM there) and when the
     host opted out of the signal handler. *)
  let graceful_signal_restart_enabled transport options =
    options.install_shutdown_signal_handler
    && not (single_client_mode transport)

  (* No-local-transport decision after acceptors + remote control
     start: an error unless persisted remote control resolves on. *)
  type no_transport_decision =
    | Transport_present
    | Resolve_persisted_first
    | No_transport_error of string

  let no_transport_error_message policy =
    if policy = Rc_disabled_by_requirements then
      "no transport configured; remote control disabled by managed \
       requirements"
    else "no transport configured; use --listen or enable remote control"

  let no_transport_decision ~accept_handle_count ~policy ~mode =
    if accept_handle_count > 0 then Transport_present
    else if mode = Rc_resolve_persisted then Resolve_persisted_first
    else if
      policy = Rc_allowed && remote_control_explicitly_requested mode
    then Transport_present
    else No_transport_error (no_transport_error_message policy)

  (* Persisted-resolution failure warns and counts as disabled. *)
  let persisted_resolution_outcome = function
    | Ok enabled -> (enabled, None)
    | Error err ->
        ( false,
          Some
            (Printf.sprintf
               "failed to resolve persisted remote control preference: %s"
               err) )

  (* Ordered startup plan of run_main_with_transport_options.
     Each step is an effect the integrator performs; the order
     and the early-return points are the transcription. *)
  type startup_step =
    | Load_cloud_skills_snapshot (* spawn_blocking; InvalidInput *)
    | Register_windows_core
    | Raise_nofile_limit_if_managed_daemon
    | Apply_test_user_config_loader_override
    | Create_channels (* transport/outgoing/outbound-control, cap 128 *)
    | Parse_cli_kv_overrides (* "error parsing -c overrides: {e}" *)
    | Find_codex_home
    | Capture_startup_cwd
    | Local_runtime_paths
    | Build_config_manager
    | Load_managed_startup_config
    | Resolve_config_or_defaults
    | Validate_windows_mxc_and_auth_config
    | Shared_auth_manager
    | Enable_chatgpt_account_switching_if_feature
    | Update_managed_config_loader
    | Sync_default_client_residency_requirement
    | Code_mode_session_provider
    | Environment_manager
    | Build_otel_provider
    | Acquire_unix_startup_lock (* unix transport only *)
    | Init_sqlite_state_db
    | Collect_config_warnings
    | Analytics_client_and_outgoing_sender
    | Install_tracing_subscriber
    | Warn_nofile_and_legacy_and_config_warnings
    | Remote_control_policy_gate
    | Resolve_installation_id
    | Start_statsig
    | Start_transport_acceptor
    | Drop_unix_startup_lock
    | No_transport_gate
    | Start_remote_control
    | Resolve_persisted_remote_control_if_no_local
    | Spawn_codex_home_metrics
    | Spawn_otel_reloader
    | Spawn_outbound_router
    | Spawn_processor_loop
    | Drop_transport_event_sender
    | Await_processor
    | Await_outbound_router
    | Cancel_transport_shutdown
    | Await_otel_reloader
    | Await_transport_acceptors
    | Finish_statsig

  let startup_plan =
    [
      Load_cloud_skills_snapshot;
      Register_windows_core;
      Raise_nofile_limit_if_managed_daemon;
      Apply_test_user_config_loader_override;
      Create_channels;
      Parse_cli_kv_overrides;
      Find_codex_home;
      Capture_startup_cwd;
      Local_runtime_paths;
      Build_config_manager;
      Load_managed_startup_config;
      Resolve_config_or_defaults;
      Validate_windows_mxc_and_auth_config;
      Shared_auth_manager;
      Enable_chatgpt_account_switching_if_feature;
      Update_managed_config_loader;
      Sync_default_client_residency_requirement;
      Code_mode_session_provider;
      Environment_manager;
      Build_otel_provider;
      Acquire_unix_startup_lock;
      Init_sqlite_state_db;
      Collect_config_warnings;
      Analytics_client_and_outgoing_sender;
      Install_tracing_subscriber;
      Warn_nofile_and_legacy_and_config_warnings;
      Remote_control_policy_gate;
      Resolve_installation_id;
      Start_statsig;
      Start_transport_acceptor;
      Drop_unix_startup_lock;
      No_transport_gate;
      Start_remote_control;
      Resolve_persisted_remote_control_if_no_local;
      Spawn_codex_home_metrics;
      Spawn_otel_reloader;
      Spawn_outbound_router;
      Spawn_processor_loop;
      Drop_transport_event_sender;
      Await_processor;
      Await_outbound_router;
      Cancel_transport_shutdown;
      Await_otel_reloader;
      Await_transport_acceptors;
      Finish_statsig;
    ]

  (* The three host channels are all CHANNEL_CAPACITY (128). *)
  let host_channel_capacities =
    ( Transport.channel_capacity,
      Transport.channel_capacity,
      Transport.channel_capacity )

  (* Config resolution: an unsupported-untrusted-approval error
     always propagates; any other startup config error propagates
     only under strict_config, otherwise defaults + a
     "Invalid configuration; using defaults." warning and
     PluginStartupConfig::Defaults. *)
  type config_resolution =
    | Config_ok
    | Config_propagate_error
    | Config_defaults_with_warning of string

  let config_resolution ~strict_config ~unsupported_untrusted = function
    | Ok () -> Config_ok
    | Error _ when unsupported_untrusted -> Config_propagate_error
    | Error _ when strict_config -> Config_propagate_error
    | Error _ ->
        Config_defaults_with_warning
          "Invalid configuration; using defaults."

  let default_config_error_message err =
    Printf.sprintf
      "error loading default config after config error: %s" err

  let cli_overrides_error_message err =
    Printf.sprintf "error parsing -c overrides: %s" err

  let cloud_skills_error_kind = "InvalidInput"

  let code_mode_host_feature_error =
    ( "InvalidInput",
      "remote code-mode host requires the code_mode_host feature to \
       be enabled" )

  let otel_config_error_message err =
    Printf.sprintf "error loading otel config: %s" err

  let sqlite_init_error_message ~home err =
    Printf.sprintf
      "failed to initialize sqlite state runtime under %s: %s" home err

  (* Config-warning collection order: sqlite recovery notice,
     exec-policy warning, project-trust warning, config
     startup_warnings in order, system bwrap warning. *)
  type config_warning_source =
    | Warn_sqlite_recovery
    | Warn_exec_policy
    | Warn_project_trust
    | Warn_startup_warning of int
    | Warn_system_bwrap

  let config_warning_order ~startup_warning_count =
    [ Warn_sqlite_recovery; Warn_exec_policy; Warn_project_trust ]
    @ List.init startup_warning_count (fun i -> Warn_startup_warning i)
    @ [ Warn_system_bwrap ]

  (* project_config_warning body shape. *)
  let project_config_warning_summary disabled =
    if disabled = [] then None
    else
      let buf = Buffer.create 256 in
      Buffer.add_string buf
        "Project-local config, hooks, and exec policies are disabled \
         in the following folders until the project is trusted, but \
         skills still load.\n";
      List.iteri
        (fun i (folder, reason) ->
          Buffer.add_string buf
            (Printf.sprintf "    %d. %s\n       %s\n" (i + 1) folder
               reason))
        disabled;
      Some (Buffer.contents buf)

  let exec_policy_warning_summary =
    "Error parsing rules; custom rules not applied."

  (* stderr EnvFilter selection. *)
  let stderr_filter ~rust_log ~log_dir_requested =
    match rust_log with
    | Some filter when filter <> "" -> `From_env
    | _ ->
        if log_dir_requested then
          `Literal
            "error,codex_app_server::legacy_cli=warn,codex_app_server::log_dir=warn"
        else `Literal "error,codex_app_server::legacy_cli=warn"

  (* analytics_rpc_transport mapping (lib.rs tail). *)
  let analytics_rpc_transport = function
    | Transport.Stdio -> "stdio"
    | Transport.Unix_socket _ -> "unix_socket"
    | Transport.Web_socket _ -> "websocket"
    | Transport.Off -> "off"

  (* ---- ShutdownState (graceful restart drain) ---- *)

  type shutdown_signal = Signal_forceable | Signal_graceful_only

  (* Unix: ctrl-c and SIGTERM are forceable, SIGHUP graceful-only.
     Windows: ctrl-c forceable; a detached daemon without console
     parks forever on that arm. *)
  let shutdown_signal_of_unix = function
    | "ctrl_c" | "SIGTERM" -> Some Signal_forceable
    | "SIGHUP" -> Some Signal_graceful_only
    | _ -> None

  type shutdown_state = {
    requested : bool;
    forced : bool;
    last_logged_running_turn_count : int option;
  }

  let default_shutdown_state =
    { requested = false; forced = false; last_logged_running_turn_count = None }

  type shutdown_effect =
    | Begin_turn_admission_drain
    | Log_drain_start of string
    | Log_forcing of string
    | Log_stopping of string
    | Log_waiting of string

  (* on_signal: first signal begins the drain; a later forceable
     signal forces; a later graceful-only signal is ignored. *)
  let shutdown_on_signal state signal ~connection_count
      ~running_turn_count =
    if state.requested then
      if signal = Signal_forceable then
        ({ state with forced = true }, [])
      else (state, [])
    else
      ( {
          requested = true;
          forced = state.forced;
          last_logged_running_turn_count = None;
        },
        [
          Begin_turn_admission_drain;
          Log_drain_start
            (Printf.sprintf
               "received shutdown signal; entering graceful restart \
                drain (connections=%d, runningAssistantTurns=%d, new \
                client turns rejected)"
               connection_count running_turn_count);
        ] )

  type shutdown_action = Shutdown_noop | Shutdown_finish

  (* update: finish when forced, or when no running turns and no
     active admissions; otherwise log only on count change. *)
  let shutdown_update state ~running_turn_count ~active_admissions
      ~connection_count =
    if not state.requested then (state, Shutdown_noop, [])
    else if
      state.forced
      || (running_turn_count = 0 && active_admissions = 0)
    then
      let log =
        if state.forced then
          Log_forcing
            (Printf.sprintf
               "received second shutdown signal; forcing restart with \
                %d running assistant turn(s) and %d connection(s)"
               running_turn_count connection_count)
        else
          Log_stopping
            (Printf.sprintf
               "shutdown signal restart: no assistant turns running; \
                stopping acceptor and disconnecting %d connection(s)"
               connection_count)
      in
      (state, Shutdown_finish, [ log ])
    else if
      state.last_logged_running_turn_count <> Some running_turn_count
    then
      ( { state with last_logged_running_turn_count = Some running_turn_count },
        Shutdown_noop,
        [
          Log_waiting
            (Printf.sprintf
               "shutdown signal restart: waiting for %d running \
                assistant turn(s) and %d admitted request(s) to finish"
               running_turn_count active_admissions);
        ] )
    else (state, Shutdown_noop, [])

  (* ---- outbound router task ---- *)

  type outbound_control_event =
    | Outbound_opened of int
    | Outbound_closed of int
    | Outbound_disconnect_all

  (* The router select is biased: control events drain before
     outgoing envelopes, so a close is never overtaken by a queued
     message for the same connection. *)
  let outbound_router_biased = true

  let disconnect_all_log count =
    Printf.sprintf
      "disconnecting %d outbound websocket connection(s) for graceful \
       restart"
      count

  let outbound_router_exit_log =
    "outbound router task exited (channel closed)"

  (* ---- processor loop exit reasons (verbatim strings) ---- *)

  type processor_exit_reason =
    | Exit_forced_shutdown_requested
    | Exit_shutdown_requested
    | Exit_transport_channel_closed
    | Exit_outbound_router_closed
    | Exit_stdio_connection_closed

  let processor_exit_reason_string = function
    | Exit_forced_shutdown_requested -> "forced_shutdown_requested"
    | Exit_shutdown_requested -> "shutdown_requested"
    | Exit_transport_channel_closed -> "transport_channel_closed"
    | Exit_outbound_router_closed -> "outbound_router_closed"
    | Exit_stdio_connection_closed -> "stdio_connection_closed"

  (* Ready-to-exit handling inside the loop, in order: abort
     recovery task; when snapshot finished or forced, trace MCP
     OAuth shutdown and cancel transport shutdown; a managed
     daemon that is forced breaks immediately; otherwise send
     DisconnectAll once, then break when finished. *)
  type ready_to_exit_step =
    | Abort_recovery_task
    | Trace_mcp_oauth_shutdown of string
    | Cancel_transport_shutdown_token
    | Break_forced
    | Send_disconnect_all
    | Break_shutdown

  let ready_to_exit_plan ~managed_daemon ~forced ~snapshot_finished
      ~clients_disconnected =
    let finished = snapshot_finished || forced in
    [ Abort_recovery_task ]
    @ (if finished then
         [
           Trace_mcp_oauth_shutdown
             (if forced then "forced_shutdown_requested"
              else "shutdown_requested");
           Cancel_transport_shutdown_token;
         ]
       else [])
    @
    if managed_daemon && forced then [ Break_forced ]
    else
      (if clients_disconnected then [] else [ Send_disconnect_all ])
      @ if finished then [ Break_shutdown ] else []

  (* While ready to exit, transport events other than
     DaemonShutdown are dropped; a late ConnectionOpened has its
     disconnect token cancelled. *)
  type draining_event_decision =
    | Draining_handle_daemon_shutdown
    | Draining_drop_and_cancel_disconnect
    | Draining_drop

  let draining_event_decision ~is_daemon_shutdown ~has_disconnect_token =
    if is_daemon_shutdown then Draining_handle_daemon_shutdown
    else if has_disconnect_token then Draining_drop_and_cancel_disconnect
    else Draining_drop

  (* Snapshot arm guard: only while shutdown requested, no active
     admissions, and not yet finished.  The snapshot itself runs
     on a spawned task (AbortOnDrop) so snapshot locks can make
     progress through the event loop. *)
  let snapshot_arm_enabled ~requested ~active_admissions
      ~snapshot_finished =
    requested && active_admissions = 0 && not snapshot_finished

  (* Processor-loop teardown order after the loop breaks. *)
  type processor_teardown_step =
    | Trace_mcp_oauth_shutdown_if_not_cancelled
    | Abort_recovery_task_final
    | Drop_snapshot_future
    | Drop_thread_listener_tasks
    | Join_connection_closed_all
    | Drain_connection_cleanup_tasks
    | Drain_background_tasks
    | Shutdown_threads
    | Abort_connection_cleanup_tasks
    | Log_processor_exited

  let processor_teardown_plan ~forced =
    [
      Trace_mcp_oauth_shutdown_if_not_cancelled;
      Abort_recovery_task_final;
      Drop_snapshot_future;
      Drop_thread_listener_tasks;
    ]
    @ (if forced then [ Abort_connection_cleanup_tasks ]
       else
         [
           Join_connection_closed_all;
           Drain_connection_cleanup_tasks;
           Drain_background_tasks;
           Shutdown_threads;
         ])
    @ [ Log_processor_exited ]

  (* Final exit value: Forced only for a managed daemon whose
     shutdown was forced; the host then returns early without
     awaiting outbound/acceptors/statsig, and main.rs exits(0)
     before runtime teardown. *)
  let final_exit ~managed_daemon ~forced =
    if managed_daemon && forced then Exit_forced else Exit_graceful

  let host_returns_early_on_forced = true
  let main_exits_zero_on_forced = true

  (* ---- main.rs AppServerArgs surface ---- *)

  let managed_config_path_env_var = "CODEX_APP_SERVER_MANAGED_CONFIG_PATH"
  let disable_managed_config_env_var =
    "CODEX_APP_SERVER_DISABLE_MANAGED_CONFIG"

  (* Debug-only env hooks; release builds ignore both. *)
  let disable_managed_config_of_env ~debug_assertions = function
    | Some ("1" | "true" | "TRUE" | "yes" | "YES") -> debug_assertions
    | _ -> false

  let managed_config_path_of_env ~debug_assertions = function
    | Some "" -> None
    | Some path -> if debug_assertions then Some path else None
    | None -> None

  type app_server_args = {
    listen_url : string;
    session_source : string;
    strict_config : bool;
    remote_control : bool;
    managed_daemon : bool;
    cloud_skills_snapshot : string option;
    disable_plugin_startup_tasks_for_tests : bool;
  }

  let default_app_server_args =
    {
      listen_url = Transport.default_listen_url;
      session_source = "vscode";
      strict_config = false;
      remote_control = false;
      managed_daemon = false;
      cloud_skills_snapshot = None;
      disable_plugin_startup_tasks_for_tests = false;
    }

  (* --remote-control beats the disabled env; the env alone
     disables ephemerally; neither resolves the persisted value. *)
  let remote_control_mode_of_args ~remote_control_flag
      ~remote_control_disabled_env =
    match (remote_control_flag, remote_control_disabled_env) with
    | true, _ -> Rc_enabled_ephemeral
    | false, true -> Rc_disabled_ephemeral
    | false, false -> Rc_resolve_persisted

  (* default_analytics_enabled=false for the standalone binary;
     run_main (embedded) takes it from the caller. *)
  let standalone_default_analytics_enabled = false

  (* ---- transport.rs delivery policy / routing ---- *)

  let mcp_input_slots = 2

  type delivery_policy = {
    experimental_api : bool;
    opted_out : string list;
    broadcasts_open : bool;
  }

  (* Before publication only targeted messages pass, with stable
     defaults (experimental_api=false, no opt-outs).  Broadcasts
     additionally require broadcasts_open, published after the
     initialize reply send returns. *)
  type audience = Audience_targeted | Audience_broadcast

  type outgoing_kind =
    | Outgoing_request of string (* server-request wire *)
    | Outgoing_notification of {
        wire : string;
        experimental_reason : string option;
      }
    | Outgoing_response
    | Outgoing_error

  type recipient_decision =
    | Recipient_none
    | Recipient_some of {
        disconnect_on_full : bool;
        experimental_api : bool;
      }

  let select_recipient ~policy ~audience ~has_disconnect_sender kind =
    let broadcasts_open =
      match policy with Some p -> p.broadcasts_open | None -> false
    in
    if audience = Audience_broadcast && not broadcasts_open then
      Recipient_none
    else
      let experimental_api =
        match policy with Some p -> p.experimental_api | None -> false
      in
      let filtered =
        match kind with
        | Outgoing_notification { wire; experimental_reason } ->
            (not experimental_api && experimental_reason <> None)
            ||
            (match policy with
             | Some p -> p.opted_out <> [] && List.mem wire p.opted_out
             | None -> false)
        | _ -> false
      in
      if filtered then Recipient_none
      else
        Recipient_some
          { disconnect_on_full = has_disconnect_sender; experimental_api }

  (* Reserved-slot backpressure: ThreadSearchPartial keeps 1 slot,
     McpToolCallProgress keeps MCP_INPUT_SLOTS (2) so the first
     elicitation can publish status + input request.  At or below
     the reserve the message is dropped silently; a closed writer
     disconnects the connection. *)
  let reserved_slots = function
    | Outgoing_notification { wire = "thread/search/partial"; _ } ->
        Some 1
    | Outgoing_notification { wire = "item/mcpToolCall/progress"; _ } ->
        Some mcp_input_slots
    | _ -> None

  type writer_send_decision =
    | Writer_try_send_reserved
    | Writer_drop_reserved
    | Writer_try_send_disconnect_on_full
    | Writer_send_await (* no disconnect token: apply backpressure *)

  let writer_send_decision ~reserved ~capacity ~disconnect_on_full =
    match reserved with
    | Some slots ->
        if capacity <= slots then Writer_drop_reserved
        else Writer_try_send_reserved
    | None ->
        if disconnect_on_full then Writer_try_send_disconnect_on_full
        else Writer_send_await

  let slow_connection_disconnect_log connection_id =
    Printf.sprintf
      "disconnecting slow connection after outbound queue filled: %d"
      connection_id

  let dropping_disconnected_log connection_id =
    Printf.sprintf "dropping message for disconnected connection: %d"
      connection_id

  (* Non-experimental recipients get experimental fields stripped
     from command-execution approval params before queueing. *)
  let strip_experimental_approval_fields ~experimental_api kind =
    (not experimental_api)
    &&
    match kind with
    | Outgoing_request "item/commandExecution/requestApproval" -> true
    | _ -> false

  (* Broadcast recipients are snapshotted before any send: a
     client joining during a writer wait starts with the next
     broadcast. *)
  let broadcast_recipients_snapshotted = true

  (* ---- connection_cleanup.rs ---- *)

  type cleanup_reap_decision = Cleanup_pending_forever | Cleanup_join_next

  let cleanup_reap_decision ~task_count =
    if task_count = 0 then Cleanup_pending_forever else Cleanup_join_next

  (* Join errors log unless cancelled. *)
  let cleanup_log_decision ~is_cancelled err =
    if is_cancelled then None
    else Some (Printf.sprintf "connection cleanup task failed: %s" err)

  (* ---- daemon_thread_recovery.rs ---- *)

  let daemon_snapshot_thread_name = "daemon-snapshot"

  (* snapshot(): dedicated thread (forced exit must not wait on
     the blocking pool); a failed write also removes the stale
     recovery file (NotFound tolerated, other errors warned). *)
  type snapshot_write_decision =
    | Snapshot_written
    | Snapshot_failed_clear_stale
    | Snapshot_failed_warn_clear of string

  let snapshot_write_decision ~write_ok ~remove_error =
    if write_ok then Snapshot_written
    else
      match remove_error with
      | None -> Snapshot_failed_clear_stale
      | Some "NotFound" -> Snapshot_failed_clear_stale
      | Some err -> Snapshot_failed_warn_clear err

  let snapshot_clear_warn err =
    Printf.sprintf "failed to clear stale daemon recovery file: %s" err

  (* start_recovery(): consume (read + remove) before serving,
     even a malformed snapshot; restore runs in the background. *)
  type recovery_consume_decision =
    | Recovery_candidates of string list
    | Recovery_error of string

  let recovery_consume_decision ~candidates ~remove_error =
    match remove_error with
    | None -> Recovery_candidates candidates
    | Some "NotFound" -> Recovery_candidates candidates
    | Some err -> Recovery_error err

  let recovery_consume_warn err =
    Printf.sprintf "failed to consume daemon recovery snapshot: %s" err

  let snapshot_save_warn err =
    Printf.sprintf "failed to save threads during daemon shutdown: %s" err
end

(* ================================================================= *)
(* Transport_host: app-server-transport crate                        *)
(* ================================================================= *)

module Transport_host = struct
  let channel_capacity = Transport.channel_capacity
  let websocket_outbound_channel_capacity =
    Transport.websocket_outbound_channel_capacity

  let max_decompressed_message_size =
    Transport.max_decompressed_message_size

  let internal_error_code = -32603
  let overloaded_error_code = -32001
  let daemon_shutdown_socket_env = "CODEX_DAEMON_SHUTDOWN_SOCKET"
  let daemon_shutdown_file_env = "CODEX_DAEMON_SHUTDOWN_FILE"

  type connection_origin =
    | Origin_stdio
    | Origin_in_process
    | Origin_websocket
    | Origin_remote_control

  let connection_origin_name = function
    | Origin_stdio -> "Stdio"
    | Origin_in_process -> "InProcess"
    | Origin_websocket -> "WebSocket"
    | Origin_remote_control -> "RemoteControl"

  (* CONNECTION_ID_COUNTER: AtomicU64 from 0, Relaxed fetch_add.
     (codex_transport's native counter starts at 1 for compression
     stats pairing; the transport event counter starts at 0.) *)
  let connection_id_counter_start = 0
  let next_connection_id counter = (counter, counter + 1)

  type transport_event =
    | Event_daemon_shutdown
    | Event_connection_opened of {
        connection_id : int;
        origin : connection_origin;
        has_auth : bool;
        has_disconnect_sender : bool;
      }
    | Event_connection_closed of int
    | Event_incoming_message of int * R.message

  (* parse_incoming_message: undecodable payloads log and drop. *)
  let parse_incoming_message payload =
    match Transport.parse_incoming payload with
    | Some message -> Ok message
    | None ->
        Error
          (Printf.sprintf
             "Failed to deserialize JSONRPCMessage: %s"
             "serde_json error (opaque)")

  (* enqueue_incoming_message backpressure: try_send first; a
     full queue answers a Request immediately with -32001 via the
     writer (dropping even that if the writer is full, with a
     warning), while non-request messages wait for capacity; a
     closed transport channel reports false (reader stops). *)
  type enqueue_decision =
    | Enqueue_sent
    | Enqueue_closed
    | Enqueue_overload_reply
    | Enqueue_overload_reply_dropped of string
    | Enqueue_wait_for_capacity

  let enqueue_decision ~transport_full ~transport_closed ~is_request
      ~writer_full ~writer_closed ~connection_id =
    if transport_closed then Enqueue_closed
    else if not transport_full then Enqueue_sent
    else if is_request then
      if writer_closed then Enqueue_closed
      else if writer_full then
        Enqueue_overload_reply_dropped
          (Printf.sprintf
             "dropping overload response for connection %d: outbound \
              queue is full"
             connection_id)
      else Enqueue_overload_reply
    else Enqueue_wait_for_capacity

  let overload_error_json id =
    R.message_to_json
      (R.Error_message { id; error = R.overloaded_error () })

  (* serialize_outgoing_message: a response that fails to
     serialize is replaced by -32603 "failed to serialize
     response: {err}"; other kinds drop. *)
  type serialize_decision =
    | Serialize_ok of string
    | Serialize_error_reply of J.t
    | Serialize_drop

  let serialize_decision ~is_response ~request_id = function
    | Ok json -> Serialize_ok json
    | Error err ->
        if is_response then
          Serialize_error_reply
            (R.message_to_json
               (R.Error_message
                  {
                    id = request_id;
                    error =
                      R.internal_error
                        (Printf.sprintf
                           "failed to serialize response: %s" err);
                  }))
        else Serialize_drop

  let serialize_failure_log err =
    Printf.sprintf "Failed to serialize JSONRPCMessage: %s" err

  (* OutgoingMessage untagged order: Request, AppServerNotification,
     Response, Error.  OutgoingResponse {id, result};
     OutgoingError {error, id} (field order as declared). *)
  let outgoing_message_variants =
    [ "Request"; "AppServerNotification"; "Response"; "Error" ]

  let outgoing_response_json ~id ~result =
    J.Object [ ("id", R.request_id_to_json id); ("result", result) ]

  let outgoing_error_json ~id ~error =
    J.Object
      [ ("error", R.error_to_json error); ("id", R.request_id_to_json id) ]

  (* QueuedOutgoingMessage::new: no write-complete sender. *)
  let queued_outgoing_has_write_complete_default = false

  (* ---- stdio.rs ---- *)

  let file_response_buffer_size = 64 * 1024
  let stdio_shutdown_deadline_seconds = 45
  let stdio_stdin_channel_buffer = 1
  let stdio_stdout_channel_buffer = 1
  let stdio_signal_thread_name = "app-server-signal"
  let stdio_stdin_thread_name = "app-server-stdin"
  let stdio_stdout_thread_name = "app-server-stdout"
  let stdio_shutdown_thread_name = "app-server-shutdown"

  (* StdoutMessage: FsReadFileBytes responses stream through the
     buffered writer (base64 chunks); everything else is one
     complete line written without copying. *)
  type stdout_message_kind = Stdout_line | Stdout_file_read

  let stdout_message_kind ~is_fs_read_file_bytes_response =
    if is_fs_read_file_bytes_response then Stdout_file_read
    else Stdout_line

  (* Startup order: SIGTERM thread first (unix, if handler
     installed), then ConnectionOpened (BrokenPipe "processor
     unavailable" if the processor is gone), stdin thread,
     stdout thread, reader/writer futures joined under a select
     against the shutdown token. *)
  type stdio_step =
    | Stdio_arm_sigterm_thread
    | Stdio_send_connection_opened
    | Stdio_spawn_stdin_thread
    | Stdio_spawn_stdout_thread
    | Stdio_join_reader_writer
    | Stdio_sigterm_close_connection

  let stdio_startup_plan ~install_shutdown_signal_handler =
    (if install_shutdown_signal_handler then [ Stdio_arm_sigterm_thread ]
     else [])
    @ [
        Stdio_send_connection_opened;
        Stdio_spawn_stdin_thread;
        Stdio_spawn_stdout_thread;
        Stdio_join_reader_writer;
      ]

  let stdio_processor_unavailable =
    ("BrokenPipe", "processor unavailable")

  let stdio_sigterm_log =
    "SIGTERM received; closing stdio connection (45s shutdown deadline)"

  (* Reader: per line, parse (drop undecodable), capture the
     initialize client name once, enqueue (stop on false).  EOF
     or a stdin read error ends the loop; then the watchdog arms
     (unix + handler) and ConnectionClosed is sent. *)
  type stdio_reader_decision =
    | Stdio_reader_continue
    | Stdio_reader_capture_client_name
    | Stdio_reader_break
    | Stdio_reader_eof_close

  let stdio_reader_decision ~line_ok ~parse_ok ~enqueue_ok
      ~client_name_pending ~is_initialize_with_name =
    if not line_ok then Stdio_reader_eof_close
    else if not parse_ok then Stdio_reader_continue
    else if not enqueue_ok then Stdio_reader_eof_close
    else if client_name_pending && is_initialize_with_name then
      Stdio_reader_capture_client_name
    else Stdio_reader_continue

  let stdio_stdin_error_log err =
    Printf.sprintf "Failed reading stdin: %s" err

  let stdio_eof_log = "stdin reader finished (EOF)"
  let stdio_writer_exit_log = "stdout writer exited (channel closed)"

  let stdio_stdout_error_log err =
    Printf.sprintf "Failed to write to stdout: %s" err

  (* Writer: serialize (skip on None), hand to the stdout thread
     with a oneshot, await the write, then fire write_complete.
     A dead stdout thread or failed write breaks the loop. *)
  type stdio_writer_decision =
    | Stdio_writer_skip_unserializable
    | Stdio_writer_write_then_complete
    | Stdio_writer_break

  let stdio_writer_decision ~serializable ~stdout_send_ok ~write_ok =
    if not serializable then Stdio_writer_skip_unserializable
    else if (not stdout_send_ok) || not write_ok then Stdio_writer_break
    else Stdio_writer_write_then_complete

  (* Watchdog: Once-armed; sleeps 45s then exit(1) without logging
     (stderr may be blocked); spawn failure exits(1) immediately.
     45s = 30s RPC drain + runtime teardown bound. *)
  let watchdog_exit_code = 1
  let watchdog_rpc_drain_seconds = 30

  let watchdog_decision ~already_started ~spawn_ok =
    if already_started then `Already_armed
    else if spawn_ok then `Armed
    else `Exit_now

  (* stdio_initialize_client_name: only an "initialize" request
     whose params deserialize as InitializeParams. *)
  let stdio_initialize_client_name message =
    match message with
    | R.Request { method_ = "initialize"; params = Some params; _ } ->
        (match J.find "clientInfo" params with
         | Some info -> J.string_field "name" info
         | None -> None)
    | _ -> None

  (* ---- websocket.rs ---- *)

  let websocket_routes = [ ("/readyz", "GET"); ("/healthz", "GET") ]
  let websocket_fallback_route = "any (upgrade handler)"
  let health_check_status = 200
  let origin_reject_status = 403
  let websocket_control_channel_capacity = channel_capacity

  (* Startup banner (stderr, colorized when supported). *)
  let websocket_banner_lines addr ~is_loopback =
    [
      "codex app-server (WebSockets)";
      Printf.sprintf "  listening on: ws://%s" addr;
      Printf.sprintf "  readyz: http://%s/readyz" addr;
      Printf.sprintf "  healthz: http://%s/healthz" addr;
      (if is_loopback then
         "  note: binds localhost only (use SSH port-forwarding for \
          remote access)"
       else
         "  note: websocket auth is required for non-localhost listeners");
    ]

  let websocket_listening_log addr =
    Printf.sprintf "app-server websocket listening on ws://%s" addr

  let websocket_acceptor_failed_log err =
    Printf.sprintf "websocket acceptor failed: %s" err

  let websocket_acceptor_shutdown_log = "websocket acceptor shutting down"

  (* Non-loopback without auth refuses to start (InvalidInput). *)
  let websocket_non_loopback_refusal bind_address =
    ( "InvalidInput",
      Printf.sprintf
        "refusing to start non-loopback websocket listener %s without \
         auth; configure `--ws-auth capability-token` or `--ws-auth \
         signed-bearer-token`"
        bind_address )

  (* Origin middleware wraps every route, health checks included. *)
  type http_request_decision =
    | Http_reject_origin
    | Http_health_ok
    | Http_upgrade

  let http_request_decision ~has_origin_header ~path =
    if has_origin_header then Http_reject_origin
    else if path = "/readyz" || path = "/healthz" then Http_health_ok
    else Http_upgrade

  let origin_reject_log ~method_ ~uri =
    Printf.sprintf
      "rejecting websocket listener request with Origin header \
       (method=%s uri=%s)"
      method_ uri

  (* Upgrade: authorize first (status+message from the auth
     policy), then compression negotiation: zstd only when the
     server configured it AND the request header equals the
     protocol token; the response echoes the header only then. *)
  type upgrade_decision =
    | Upgrade_reject of int * string
    | Upgrade_accept of Transport.websocket_compression

  let upgrade_decision ~auth_error ~configured ~request_header =
    match auth_error with
    | Some (status, message) -> Upgrade_reject (status, message)
    | None ->
        Upgrade_accept
          (Transport.negotiate_compression ~configured ~request_header)

  let upgrade_reject_log ~peer_addr ~message =
    Printf.sprintf
      "rejecting websocket client during upgrade (peer=%s message=%s)"
      peer_addr message

  let websocket_connected_log peer_addr =
    Printf.sprintf "websocket client connected (peer=%s)" peer_addr

  (* run_websocket_connection: codec pair first (failure returns
     before ConnectionOpened), writer channel 32K, opened event
     with disconnect token, outbound+inbound tasks raced; the
     loser is aborted, the token cancelled, then
     ConnectionClosed is sent. *)
  type ws_connection_step =
    | Ws_init_codec_pair
    | Ws_send_connection_opened
    | Ws_spawn_outbound
    | Ws_spawn_inbound
    | Ws_race_tasks
    | Ws_cancel_disconnect_and_abort_loser
    | Ws_send_connection_closed

  let ws_connection_plan =
    [
      Ws_init_codec_pair;
      Ws_send_connection_opened;
      Ws_spawn_outbound;
      Ws_spawn_inbound;
      Ws_race_tasks;
      Ws_cancel_disconnect_and_abort_loser;
      Ws_send_connection_closed;
    ]

  let ws_compression_init_warn = "failed to initialize websocket compression"

  (* Inbound frame classification.  Text on a compressed
     connection and decompression errors break; binary without a
     decoder drops; ping replies pong via the control queue
     (full/closed breaks); pong continues; close breaks; raw
     tungstenite Frame is ignored. *)
  type ws_inbound_frame =
    | Ws_frame_text of string
    | Ws_frame_binary
    | Ws_frame_ping
    | Ws_frame_pong
    | Ws_frame_close
    | Ws_frame_raw

  type ws_inbound_decision =
    | Ws_inbound_message of string
    | Ws_inbound_continue
    | Ws_inbound_break of string
    | Ws_inbound_pong_reply

  let ws_inbound_decision ~has_decoder ~decode_result frame =
    match frame with
    | Ws_frame_text text ->
        if has_decoder then
          Ws_inbound_break
            "unexpected text on compressed websocket connection"
        else Ws_inbound_message text
    | Ws_frame_binary -> (
        if not has_decoder then
          Ws_inbound_continue (* dropping unsupported binary *)
        else
          match decode_result with
          | Ok text -> Ws_inbound_message text
          | Error err ->
              Ws_inbound_break
                (Printf.sprintf "websocket decompression error: %s" err))
    | Ws_frame_ping -> Ws_inbound_pong_reply
    | Ws_frame_pong -> Ws_inbound_continue
    | Ws_frame_close -> Ws_inbound_break ""
    | Ws_frame_raw -> Ws_inbound_continue

  let ws_binary_drop_warn = "dropping unsupported binary websocket message"

  let ws_ping_control_full_warn =
    "websocket control queue full while replying to ping; closing \
     connection"

  let ws_receive_error_warn err =
    Printf.sprintf "websocket receive error: %s" err

  (* Outbound loop select: disconnect token, control queue
     (pong), writer queue.  Serialize failure skips; compression
     or send failure breaks; write_complete fires after send. *)
  type ws_outbound_decision =
    | Ws_outbound_break_disconnect
    | Ws_outbound_send_control
    | Ws_outbound_skip_unserializable
    | Ws_outbound_send_text
    | Ws_outbound_send_binary
    | Ws_outbound_break of string

  let ws_outbound_decision ~disconnect_cancelled ~control_pending
      ~serializable ~has_encoder ~encode_ok ~send_ok =
    if disconnect_cancelled then Ws_outbound_break_disconnect
    else if control_pending then
      if send_ok then Ws_outbound_send_control
      else Ws_outbound_break ""
    else if not serializable then Ws_outbound_skip_unserializable
    else if has_encoder && not encode_ok then
      Ws_outbound_break "websocket compression error"
    else if not send_ok then Ws_outbound_break ""
    else if has_encoder then Ws_outbound_send_binary
    else Ws_outbound_send_text

  (* Graceful shutdown: axum serve with_graceful_shutdown on the
     transport token; existing connections end via their
     disconnect tokens / writer closure. *)
  let ws_graceful_shutdown_on_token = true

  (* ---- unix_socket.rs (control socket) ---- *)

  let control_socket_mode = 0o600
  let control_socket_parent_mode = 0o700
  let max_unfragmented_message_bytes_header =
    "x-codex-websocket-max-unfragmented-message-bytes"

  let daemon_shutdown_path = "/daemon/shutdown"
  let daemon_shutdown_unmanaged_status = 403
  let daemon_shutdown_unmanaged_body = "unmanaged server"
  let daemon_shutdown_ack_wait_seconds = 2
  let control_socket_accept_error_sleep_seconds = 1
  let startup_lock_retry_millis = 10

  type daemon_shutdown_access = Shutdown_disabled | Shutdown_managed

  (* Managed access on the host root: windows + shutdown-socket
     env present; unix daemons shut down by SIGTERM instead. *)
  let daemon_shutdown_access_of_host ~is_windows ~env_present =
    if is_windows && env_present then Shutdown_managed
    else Shutdown_disabled

  (* bind_private_daemon_socket (unix) ordered plan. *)
  type bind_step =
    | Bind_require_absolute_path
    | Bind_create_parent_0700_keep_existing
    | Bind_validate_parent_owner_and_mode
    | Bind_prepare_shared_daemon_socket_directory
    | Bind_compute_protected_path
    | Bind_acquire_removable_startup_lock
    | Bind_prepare_rendezvous_path
    | Bind_prepare_physical_path
    | Bind_listener
    | Bind_mark_lock_remove_on_drop
    | Bind_set_socket_permissions_0600
    | Bind_symlink_rendezvous_to_physical
    | Bind_unlock_startup_lock

  let bind_plan_unix =
    [
      Bind_require_absolute_path;
      Bind_create_parent_0700_keep_existing;
      Bind_validate_parent_owner_and_mode;
      Bind_prepare_shared_daemon_socket_directory;
      Bind_compute_protected_path;
      Bind_acquire_removable_startup_lock;
      Bind_prepare_rendezvous_path;
      Bind_prepare_physical_path;
      Bind_listener;
      Bind_mark_lock_remove_on_drop;
      Bind_set_socket_permissions_0600;
      Bind_symlink_rendezvous_to_physical;
      Bind_unlock_startup_lock;
    ]

  let socket_parent_reject_message =
    "socket parent must be owned by the user or root and prevent other \
     users from replacing socket entries"

  (* Parent validation: dir, uid 0 or euid, and not
     (group/other-writable without sticky bit). *)
  let socket_parent_valid ~is_dir ~uid ~euid ~mode =
    is_dir
    && (uid = 0 || uid = euid)
    && not (mode land 0o022 <> 0 && mode land 0o1000 = 0)

  (* protected_socket_path: sha256 of canonical-parent-joined
     rendezvous path bytes, hex, under the shared daemon socket
     directory.  The lock file is that path with ".lock"
     extension replaced. *)
  let protected_socket_lock_path protected =
    with_extension protected "lock"

  (* prepare_control_socket_path decision from the connect probe. *)
  type prepare_path_decision =
    | Prepare_addr_in_use of string
    | Prepare_remove_dangling_rendezvous
    | Prepare_ok_absent
    | Prepare_remove_stale_socket
    | Prepare_exists_not_socket of string
    | Prepare_propagate_error of string

  let prepare_path_decision ~path ~connect_result ~exists
      ~is_own_rendezvous_symlink ~is_stale_socket =
    match connect_result with
    | `Connected ->
        Prepare_addr_in_use
          (Printf.sprintf
             "app-server control socket is already in use at %s" path)
    | `Not_found | `Connection_refused ->
        if is_own_rendezvous_symlink then
          Prepare_remove_dangling_rendezvous
        else if not exists then Prepare_ok_absent
        else if not is_stale_socket then
          Prepare_exists_not_socket
            (Printf.sprintf
               "app-server control socket path exists and is not a \
                socket: %s"
               path)
        else Prepare_remove_stale_socket
    | `Other_error err ->
        if not exists then Prepare_ok_absent
        else Prepare_propagate_error err

  (* verified_local_daemon_socket (unix): rendezvous must be a
     symlink to exactly the protected path, and the shared
     directory must be a dir owned by euid with mode exactly
     0o700; a socket bound directly at the advertised path (SSH
     forwarding) is not ours. *)
  let verified_local_daemon_socket_unix ~symlink_target ~protected
      ~dir_is_dir ~dir_uid ~euid ~dir_mode =
    if symlink_target <> Some protected then None
    else if dir_is_dir && dir_uid = euid && dir_mode land 0o777 = 0o700
    then Some protected
    else None

  (* Acceptor loop: shutdown token breaks; recoverable accept
     errors (ConnectionAborted/Reset/Interrupted) warn+continue;
     other errors log, sleep 1s, continue.  Each accepted stream
     spawns its own handshake task (no accept backpressure). *)
  type accept_decision =
    | Accept_break_shutdown
    | Accept_spawn_connection
    | Accept_warn_continue of string
    | Accept_error_sleep_continue of string

  let accept_decision ~shutdown_cancelled ~error_kind ~error_message =
    if shutdown_cancelled then Accept_break_shutdown
    else
      match error_kind with
      | None -> Accept_spawn_connection
      | Some ("ConnectionAborted" | "ConnectionReset" | "Interrupted") ->
          Accept_warn_continue
            (Printf.sprintf "recoverable control socket accept error: %s"
               error_message)
      | Some _ ->
          Accept_error_sleep_continue
            (Printf.sprintf "control socket accept error: %s"
               error_message)

  let control_socket_listening_log path =
    Printf.sprintf "app-server control socket listening (socket_path=%s)"
      path

  let control_socket_acceptor_shutdown_log =
    "control socket acceptor shutting down"

  (* Handshake callback: /daemon/shutdown requires Managed (else
     403 "unmanaged server") and skips compression negotiation;
     other paths negotiate zstd; the max-unfragmented header is
     min(max_frame_size, max_message_size) when both set. *)
  type handshake_decision =
    | Handshake_reject_unmanaged
    | Handshake_daemon_shutdown
    | Handshake_connection of Transport.websocket_compression

  let handshake_decision ~path ~access ~configured ~request_header =
    if path = daemon_shutdown_path then
      if access = Shutdown_managed then Handshake_daemon_shutdown
      else Handshake_reject_unmanaged
    else
      Handshake_connection
        (Transport.negotiate_compression ~configured ~request_header)

  let max_unfragmented_message_bytes ~max_frame_size ~max_message_size =
    match (max_frame_size, max_message_size) with
    | Some a, Some b -> Some (min a b)
    | Some a, None -> Some a
    | None, Some b -> Some b
    | None, None -> None

  let handshake_upgrade_failed_warn err =
    Printf.sprintf
      "failed to upgrade control socket websocket connection: %s" err

  (* run_daemon_shutdown: first frame must be Text(pid); reply
     Text(pid); wait up to 2s for the peer's next frame/close so
     the ack lands; then emit DaemonShutdown.  Any mismatch or
     send failure returns silently. *)
  type daemon_shutdown_step =
    | Shutdown_expect_pid_text
    | Shutdown_send_pid_ack
    | Shutdown_wait_ack_drain_2s
    | Shutdown_emit_event
    | Shutdown_abort_silent

  let daemon_shutdown_plan ~first_frame_is_pid_text ~ack_send_ok =
    if not first_frame_is_pid_text then [ Shutdown_abort_silent ]
    else if not ack_send_ok then
      [ Shutdown_expect_pid_text; Shutdown_abort_silent ]
    else
      [
        Shutdown_expect_pid_text;
        Shutdown_send_pid_ack;
        Shutdown_wait_ack_drain_2s;
        Shutdown_emit_event;
      ]

  (* Startup lock: blocking flock on a create/truncate(false)
     file under a private directory; removable variant retries
     every 10ms on WouldBlock and verifies dev+ino identity
     after locking (a replaced file reads as WouldBlock). *)
  type startup_lock_decision =
    | Lock_acquired
    | Lock_retry_after_10ms
    | Lock_error of string

  let removable_lock_decision ~try_lock_result ~identity_matches =
    match try_lock_result with
    | `Locked ->
        if identity_matches then Lock_acquired
        else Lock_retry_after_10ms
    | `Would_block -> Lock_retry_after_10ms
    | `Error err -> Lock_error err

  let startup_lock_task_failed err =
    Printf.sprintf "startup lock task failed: %s" err

  let startup_lock_no_parent = "startup lock must have a parent"
  let socket_path_no_parent = "socket path must have a parent"
  let socket_path_no_filename = "socket path must have a filename"

  (* Lock removal on drop: only when remove_on_drop, re-try-lock
     succeeds, and the path still names the locked inode. *)
  let lock_remove_on_drop_decision ~remove_on_drop ~try_lock
      ~identity_matches =
    remove_on_drop && try_lock = `Locked && identity_matches

  let lock_remove_failed_warn ~path err =
    Printf.sprintf
      "failed to remove app-server startup lock file (lock_path=%s): %s"
      path err

  (* DaemonSocketFileGuard drop: remove rendezvous symlink only
     if it still points at our socket, then remove the socket
     file (NotFound silent, other errors warned). *)
  let guard_drop_plan ~rendezvous_target ~socket_path =
    (rendezvous_target = Some socket_path, true)

  let guard_remove_failed_warn ~path err =
    Printf.sprintf
      "failed to remove app-server control socket file \
       (socket_path=%s): %s"
      path err

  (* ---- daemon_recovery.rs ---- *)

  let interruption_prefix = "codex-interrupted-v1:"

  type interrupted_turn = {
    turn_id : string;
    client_turn_id : string option;
    output_schema : J.t option;
    service_tier : string option;
    cyber_access_program : J.t option;
    local_environment : J.t option;
  }

  (* RecoverySnapshot: loaded is serde(skip) on the struct; on
     disk it is a JSON array of thread ids plus, when interrupted
     is non-empty, one "codex-interrupted-v1:{snapshot-json}"
     entry old servers skip.  write_atomically. *)
  let interrupted_turn_to_json t =
    J.Object
      ([
         ("turn_id", J.String t.turn_id);
       ]
      @ opt_field "client_turn_id"
          (Option.map (fun s -> J.String s) t.client_turn_id)
      @ [
          ( "output_schema",
            match t.output_schema with Some v -> v | None -> J.Null );
          ( "service_tier",
            match t.service_tier with
            | Some s -> J.String s
            | None -> J.Null );
          ( "cyber_access_program",
            match t.cyber_access_program with
            | Some v -> v
            | None -> J.Null );
          ( "local_environment",
            match t.local_environment with
            | Some v -> v
            | None -> J.Null );
        ])

  let snapshot_metadata_json interrupted =
    J.Object
      [
        ( "interrupted",
          J.Object
            (List.map
               (fun (id, turn) -> (id, interrupted_turn_to_json turn))
               interrupted) );
      ]

  (* On-disk entry set (BTreeSet: sorted, deduplicated). *)
  let snapshot_disk_entries ~loaded ~interrupted =
    let entries =
      if interrupted = [] then loaded
      else
        (interruption_prefix
        ^ J.to_string (snapshot_metadata_json interrupted))
        :: loaded
    in
    List.sort_uniq String.compare entries

  (* read_snapshot: missing file = default; malformed JSON is an
     error; prefixed entries are consumed (last parseable wins,
     unparseable ignored), interrupted pruned to loaded ids. *)
  type snapshot_read =
    | Snapshot_default
    | Snapshot_error of string
    | Snapshot_loaded of {
        loaded : string list;
        interrupted_ids : string list;
      }

  let snapshot_read_decision ~file_state entries =
    match file_state with
    | `Not_found -> Snapshot_default
    | `Error err -> Snapshot_error err
    | `Malformed err -> Snapshot_error err
    | `Ok ->
        let loaded =
          List.filter
            (fun e -> strip_prefix interruption_prefix e = None)
            entries
        in
        Snapshot_loaded { loaded; interrupted_ids = [] }

  let prune_interrupted ~loaded interrupted =
    List.filter (fun (id, _) -> List.mem id loaded) interrupted

  (* ---- daemon_shutdown.rs (windows updater file) ---- *)

  let daemon_shutdown_poll_millis = 50
  let daemon_shutdown_read_limit_bytes = 11

  (* take_shutdown_request: file contents must equal the pid
     decimal exactly (bounded 11-byte read); only then remove
     (NotFound on remove = not consumed). *)
  type take_shutdown_decision =
    | Take_absent
    | Take_not_ours
    | Take_consumed
    | Take_lost_race
    | Take_error of string

  let take_shutdown_decision ~file_state ~contents ~pid ~remove_result =
    match file_state with
    | `Not_found -> Take_absent
    | `Error err -> Take_error err
    | `Ok ->
        if contents <> string_of_int pid then Take_not_ours
        else
          (match remove_result with
           | `Removed -> Take_consumed
           | `Not_found -> Take_lost_race
           | `Error err -> Take_error err)

  (* No env var: park forever (pending). *)
  let daemon_shutdown_signal_decision = function
    | None -> `Park_forever
    | Some _path -> `Poll_file
end

(* ================================================================= *)
(* Daemon: app-server-daemon crate lifecycle                         *)
(* ================================================================= *)

module Daemon = struct
  let start_poll_interval_millis = 50
  let start_timeout_seconds_linux_macos = 30
  let start_timeout_seconds_other = 10
  let legacy_pid_file_name = "app-server.pid"
  let legacy_update_pid_file_name = "app-server-updater.pid"
  let daemon_pid_file_name = "daemon.pid"
  let daemon_update_pid_file_name = "daemon-updater.pid"
  let operation_lock_file_name = "daemon.lock"
  let settings_file_name = "settings.json"
  let state_dir_name = "app-server-daemon"

  let default_update_interval_minutes = 60
  let default_shutdown_grace_seconds = 60
  let max_shutdown_grace_seconds = 5 * 60

  (* OPERATION_LOCK_TIMEOUT = max grace + 75s. *)
  let operation_lock_timeout_seconds = max_shutdown_grace_seconds + 75

  let start_timeout_seconds ~os =
    if os = "linux" || os = "macos" then
      start_timeout_seconds_linux_macos
    else start_timeout_seconds_other

  let unsupported_platform_message =
    "codex app-server daemon lifecycle is only supported on Unix and \
     Windows platforms"

  type lifecycle_command =
    | Cmd_start of (string * bool) list
    | Cmd_restart of (string * bool) list
    | Cmd_stop
    | Cmd_version

  type lifecycle_status =
    | Status_already_running
    | Status_started
    | Status_restarted
    | Status_stopped
    | Status_not_running
    | Status_running

  let lifecycle_status_wire = function
    | Status_already_running -> "alreadyRunning"
    | Status_started -> "started"
    | Status_restarted -> "restarted"
    | Status_stopped -> "stopped"
    | Status_not_running -> "notRunning"
    | Status_running -> "running"

  type backend_kind = Backend_pid

  let backend_kind_wire Backend_pid = "pid"

  (* LifecycleOutput serde: camelCase, backend/pid/cliVersion/
     appServerVersion skipped when None; field order as declared.
     Exactly one JSON object on stdout per command (README). *)
  type lifecycle_output = {
    status : lifecycle_status;
    backend : backend_kind option;
    pid : int option;
    managed_codex_path : string;
    managed_codex_version : string option;
    socket_path : string;
    cli_version : string option;
    app_server_version : string option;
  }

  let lifecycle_output_json o =
    J.Object
      ([ ("status", J.String (lifecycle_status_wire o.status)) ]
      @ opt_field "backend"
          (Option.map
             (fun b -> J.String (backend_kind_wire b))
             o.backend)
      @ opt_field "pid" (Option.map J.int o.pid)
      @ [
          ("managedCodexPath", J.String o.managed_codex_path);
          ( "managedCodexVersion",
            match o.managed_codex_version with
            | Some v -> J.String v
            | None -> J.Null );
          ("socketPath", J.String o.socket_path);
        ]
      @ opt_field "cliVersion"
          (Option.map (fun v -> J.String v) o.cli_version)
      @ opt_field "appServerVersion"
          (Option.map (fun v -> J.String v) o.app_server_version))

  type bootstrap_status = Bootstrapped

  let bootstrap_status_wire Bootstrapped = "bootstrapped"

  type bootstrap_output = {
    auto_update_enabled : bool;
    remote_control_enabled : bool;
    managed_codex_path : string;
    managed_codex_version : string option;
    socket_path : string;
    cli_version : string;
    app_server_version : string;
  }

  let bootstrap_output_json o =
    J.Object
      [
        ("status", J.String "bootstrapped");
        ("backend", J.String "pid");
        ("autoUpdateEnabled", J.Bool o.auto_update_enabled);
        ("remoteControlEnabled", J.Bool o.remote_control_enabled);
        ("managedCodexPath", J.String o.managed_codex_path);
        ( "managedCodexVersion",
          match o.managed_codex_version with
          | Some v -> J.String v
          | None -> J.Null );
        ("socketPath", J.String o.socket_path);
        ("cliVersion", J.String o.cli_version);
        ("appServerVersion", J.String o.app_server_version);
      ]

  type update_status = Update_updated | Update_no_update | Update_unsupported

  let update_status_wire = function
    | Update_updated -> "updated"
    | Update_no_update -> "noUpdate"
    | Update_unsupported -> "unsupported"

  let update_output_json ~status ~managed_codex_path ~installed_version
      ~running_version ~message =
    J.Object
      [
        ("status", J.String (update_status_wire status));
        ("managedCodexPath", J.String managed_codex_path);
        ( "installedVersion",
          match installed_version with
          | Some v -> J.String v
          | None -> J.Null );
        ( "runningVersion",
          match running_version with
          | Some v -> J.String v
          | None -> J.Null );
        ("message", J.String message);
      ]

  (* RemoteControlStartOutput is untagged: inner output as-is. *)
  type remote_control_mode = Rc_mode_enabled | Rc_mode_disabled

  let remote_control_mode_enabled = function
    | Rc_mode_enabled -> true
    | Rc_mode_disabled -> false

  type remote_control_status =
    | Rc_status_enabled
    | Rc_status_disabled
    | Rc_status_already_enabled
    | Rc_status_already_disabled

  let remote_control_status_wire = function
    | Rc_status_enabled -> "enabled"
    | Rc_status_disabled -> "disabled"
    | Rc_status_already_enabled -> "alreadyEnabled"
    | Rc_status_already_disabled -> "alreadyDisabled"

  let remote_control_status_of_mode = function
    | Rc_mode_enabled -> Rc_status_enabled
    | Rc_mode_disabled -> Rc_status_disabled

  let already_remote_control_status_of_mode = function
    | Rc_mode_enabled -> Rc_status_already_enabled
    | Rc_mode_disabled -> Rc_status_already_disabled

  let remote_control_output_json ~status ~backend
      ~remote_control_enabled ~socket_path ~cli_version
      ~app_server_version =
    J.Object
      ([ ("status", J.String (remote_control_status_wire status)) ]
      @ opt_field "backend"
          (Option.map (fun b -> J.String (backend_kind_wire b)) backend)
      @ [
          ("remoteControlEnabled", J.Bool remote_control_enabled);
          ("socketPath", J.String socket_path);
          ("cliVersion", J.String cli_version);
        ]
      @ opt_field "appServerVersion"
          (Option.map (fun v -> J.String v) app_server_version))

  type caller = Caller_lifecycle | Caller_feature_aware | Caller_tui_auto_start

  (* diagnostic(): lifecycle commands print to stderr; feature-
     aware / TUI callers log via tracing so a live TUI renders. *)
  let diagnostic_channel = function
    | Caller_lifecycle -> `Stderr
    | Caller_feature_aware | Caller_tui_auto_start -> `Tracing_info

  (* Daemon paths from CODEX_HOME.  Legacy standalone packages
     keep the legacy pid namespace; dedicated daemon packages use
     daemon.pid / daemon-updater.pid. *)
  type daemon_paths = {
    socket_path : string;
    pid_file : string;
    update_pid_file : string;
    operation_lock_file : string;
    settings_file : string;
    managed_codex_bin : string;
    state_dir : string;
  }

  let is_legacy_standalone ~codex_home ~managed_codex_bin =
    starts_with
      (join_path codex_home "packages/standalone")
      managed_codex_bin

  let pid_file_names ~legacy =
    if legacy then (legacy_pid_file_name, legacy_update_pid_file_name)
    else (daemon_pid_file_name, daemon_update_pid_file_name)

  let daemon_paths ~codex_home ~managed_codex_bin =
    let state_dir = join_path codex_home state_dir_name in
    let legacy = is_legacy_standalone ~codex_home ~managed_codex_bin in
    let pid_name, update_name = pid_file_names ~legacy in
    {
      socket_path = Transport.app_server_control_socket_path codex_home;
      pid_file = join_path state_dir pid_name;
      update_pid_file = join_path state_dir update_name;
      operation_lock_file = join_path state_dir operation_lock_file_name;
      settings_file = join_path state_dir settings_file_name;
      managed_codex_bin;
      state_dir;
    }

  let recovery_file_of_paths paths =
    match parent_path paths.state_dir with
    | Some home -> Some (Transport.daemon_recovery_file_path home)
    | None -> None

  let no_codex_home_context = "daemon settings path has no Codex home"
  let resolve_codex_home_context = "failed to resolve CODEX_HOME"

  let manual_update_socket_path paths =
    with_extension paths.update_pid_file "sock"

  let stderr_log_path_of_pid_file pid_file =
    with_extension pid_file "stderr.log"

  (* maintain_stderr_log: pid file with .stderr.log extension. *)
  let maintain_stderr_log_path paths =
    stderr_log_path_of_pid_file paths.pid_file

  (* ---- settings.rs ---- *)

  type settings = {
    remote_control_enabled : bool;
    feature_overrides : (string * bool) list;
    auto_update_enabled : bool;
    update_interval_minutes : int;
    shutdown_grace_seconds : int;
  }

  let default_settings =
    {
      remote_control_enabled = false;
      feature_overrides = [];
      auto_update_enabled = true;
      update_interval_minutes = default_update_interval_minutes;
      shutdown_grace_seconds = default_shutdown_grace_seconds;
    }

  let validate_shutdown_grace seconds =
    if seconds <= max_shutdown_grace_seconds then Ok ()
    else
      Error
        (Printf.sprintf
           "shutdown grace must be between 0 and %d seconds"
           max_shutdown_grace_seconds)

  let validate_update_interval minutes =
    if minutes > 0 then Ok ()
    else Error "update interval must be positive"

  (* StoredSettings decode: missing file = defaults; unknown keys
     ignored on load and preserved on save (save merges into the
     raw map, pretty JSON, tmp+rename). *)
  let settings_of_json json =
    let remote_control_enabled =
      match J.bool_field "remoteControlEnabled" json with
      | Some b -> b
      | None -> false
    in
    let feature_overrides =
      match J.find "featureOverrides" json with
      | Some (J.Object fields) ->
          List.filter_map
            (fun (k, v) ->
              match v with J.Bool b -> Some (k, b) | _ -> None)
            fields
      | _ -> []
    in
    let shutdown_grace_seconds =
      match J.find "shutdownGraceSeconds" json with
      | Some v -> (
          match J.as_int v with
          | Some n -> n
          | None -> default_shutdown_grace_seconds)
      | None -> default_shutdown_grace_seconds
    in
    let updater = J.find "updater" json in
    let auto_update_enabled =
      match updater with
      | Some u -> (
          match J.bool_field "autoUpdateEnabled" u with
          | Some b -> b
          | None -> true)
      | None -> true
    in
    let update_interval_minutes =
      match updater with
      | Some u -> (
          match J.find "updateIntervalMinutes" u with
          | Some v -> (
              match J.as_int v with
              | Some n -> n
              | None -> default_update_interval_minutes)
          | None -> default_update_interval_minutes)
      | None -> default_update_interval_minutes
    in
    {
      remote_control_enabled;
      feature_overrides;
      auto_update_enabled;
      update_interval_minutes;
      shutdown_grace_seconds;
    }

  let settings_load_decision ~file_state json =
    match file_state with
    | `Not_found -> Ok default_settings
    | `Read_error err -> Error err
    | `Parse_error err -> Error err
    | `Ok ->
        let s = settings_of_json json in
        (match validate_update_interval s.update_interval_minutes with
         | Error _ as e -> e
         | Ok () -> (
             match validate_shutdown_grace s.shutdown_grace_seconds with
             | Error _ as e -> e
             | Ok () -> Ok s))

  let settings_read_context ~path err =
    Printf.sprintf "failed to read settings %s: %s" path err

  let settings_parse_context ~path err =
    Printf.sprintf "failed to parse settings %s: %s" path err

  (* load_for_stop: never fails; only a parseable, in-range
     shutdownGraceSeconds survives, everything else defaults. *)
  let settings_for_stop json_opt =
    let grace =
      match json_opt with
      | Some json -> (
          match J.find "shutdownGraceSeconds" json with
          | Some v -> (
              match J.as_int v with
              | Some n when n <= max_shutdown_grace_seconds -> n
              | _ -> default_shutdown_grace_seconds)
          | None -> default_shutdown_grace_seconds)
      | None -> default_shutdown_grace_seconds
    in
    { default_settings with shutdown_grace_seconds = grace }

  (* save(): merge remoteControlEnabled + featureOverrides (empty
     removes the key) into the existing raw map; other keys
     (updater, shutdownGraceSeconds, unknown) are preserved.
     Pretty JSON to settings.tmp then rename. *)
  let settings_save_merge ~existing settings =
    let fields =
      match existing with J.Object fields -> fields | _ -> []
    in
    let fields =
      List.filter
        (fun (k, _) -> k <> "remoteControlEnabled" && k <> "featureOverrides")
        fields
    in
    let fields =
      fields
      @ [ ("remoteControlEnabled", J.Bool settings.remote_control_enabled) ]
    in
    if settings.feature_overrides = [] then J.Object fields
    else
      J.Object
        (fields
        @ [
            ( "featureOverrides",
              J.Object
                (List.map
                   (fun (k, v) -> (k, J.Bool v))
                   settings.feature_overrides) );
          ])

  let settings_tmp_path path = with_extension path "tmp"

  let settings_save_contexts ~dir ~tmp ~path =
    ( Printf.sprintf "failed to create daemon settings directory %s" dir,
      Printf.sprintf "failed to write daemon settings %s" tmp,
      Printf.sprintf "failed to replace daemon settings %s" path )

  (* telemetry_tags: presence of each key in the raw snapshot. *)
  let settings_telemetry_tags ~raw settings =
    let updater = J.find "updater" raw in
    let present key =
      match updater with
      | Some u -> J.find key u <> None
      | None -> false
    in
    let presence configured = if configured then "configured" else "default" in
    [
      ( "auto_update",
        if settings.auto_update_enabled then "enabled" else "disabled" );
      ("auto_update_setting", presence (present "autoUpdateEnabled"));
      ( "update_interval_setting",
        presence (present "updateIntervalMinutes") );
      ( "shutdown_grace_setting",
        presence (J.find "shutdownGraceSeconds" raw <> None) );
    ]

  let update_interval_duration_seconds settings =
    60 * settings.update_interval_minutes

  (* ---- operation lock ---- *)

  (* acquire_operation_lock: private state dir (creating the home
     parent on unix), open create/truncate(false)/write, flock
     LOCK_EX|LOCK_NB polled every 50ms until the deadline. *)
  type operation_lock_decision =
    | Op_lock_acquired
    | Op_lock_retry
    | Op_lock_timeout of string
    | Op_lock_error of string

  let operation_lock_decision ~try_lock ~past_deadline ~lock_path =
    match try_lock with
    | `Locked -> Op_lock_acquired
    | `Would_block ->
        if past_deadline then
          Op_lock_timeout
            (Printf.sprintf
               "timed out waiting for daemon operation lock %s" lock_path)
        else Op_lock_retry
    | `Error err ->
        Op_lock_error
          (Printf.sprintf "failed to lock daemon operation: %s" err)

  let operation_lock_open_contexts ~dir ~path =
    ( Printf.sprintf "failed to create daemon state directory %s" dir,
      Printf.sprintf "failed to open daemon operation lock %s" path )

  (* All mutating commands serialize per CODEX_HOME; Version does
     not take the lock.  current_installation is re-read after
     locking (an update may have migrated package + pid
     namespace while waiting). *)
  let command_takes_operation_lock = function
    | Cmd_version -> false
    | Cmd_start _ | Cmd_restart _ | Cmd_stop -> true

  (* ---- client.rs probe ---- *)

  let control_socket_response_timeout_seconds = 2
  let probe_client_name = "codex_app_server_daemon"
  let probe_client_title = "Codex App Server Daemon"
  let probe_initialize_request_id = 1
  let probe_connect_url = "ws://localhost/"
  let probe_shutdown_url = "ws://localhost/daemon/shutdown"

  (* Initialize params the probe sends (experimental_api adds
     capabilities.experimentalApi=true, else capabilities absent). *)
  let probe_initialize_params ~version ~experimental_api =
    J.Object
      ([
         ( "clientInfo",
           J.Object
             [
               ("name", J.String probe_client_name);
               ("title", J.String probe_client_title);
               ("version", J.String version);
             ] );
       ]
      @
      if experimental_api then
        [
          ( "capabilities",
            J.Object [ ("experimentalApi", J.Bool true) ] );
        ]
      else [])

  let probe_initialize_request_json ~version ~experimental_api =
    R.message_to_json
      (R.Request
         {
           id = R.Integer_id 1L;
           method_ = "initialize";
           params =
             Some (probe_initialize_params ~version ~experimental_api);
           trace = None;
         })

  let probe_initialized_notification_json =
    R.message_to_json
      (R.Notification { method_ = "initialized"; params = None })

  (* Probe sequence: connect (ws upgrade over unix), initialize,
     initialized notification, close; version parsed from the
     initialize userAgent.  Whole probe bounded by 2s; the
     initialize wait is separately bounded by 2s. *)
  type probe_step =
    | Probe_connect
    | Probe_initialize
    | Probe_send_initialized
    | Probe_close
    | Probe_parse_version

  let probe_plan =
    [
      Probe_connect;
      Probe_initialize;
      Probe_send_initialized;
      Probe_close;
      Probe_parse_version;
    ]

  let probe_contexts ~socket_path =
    [
      Printf.sprintf
        "timed out probing app-server control socket %s" socket_path;
      Printf.sprintf "failed to connect to %s" socket_path;
      Printf.sprintf "failed to upgrade %s" socket_path;
      "failed to send initialize request";
      "timed out waiting for initialize response";
      "failed to parse initialize response";
      "failed to send initialized notification";
      "app-server closed the control socket";
      "failed to parse app-server JSON-RPC message";
    ]

  (* read_message skips non-Text frames; initialize loop skips
     messages that are not the id=1 response. *)
  let probe_read_decision ~frame_is_text =
    if frame_is_text then `Parse_message else `Skip_frame

  let probe_initialize_match message =
    match message with
    | R.Response { id = R.Integer_id 1L; _ } -> true
    | _ -> false

  (* parse_version_from_user_agent: after first '/', first
     whitespace-separated token, non-empty. *)
  let parse_version_from_user_agent user_agent =
    match String.index_opt user_agent '/' with
    | None -> Error "app-server user-agent omitted version separator"
    | Some i ->
        let rest =
          String.sub user_agent (i + 1) (String.length user_agent - i - 1)
        in
        let token =
          match split_on_char ' ' rest with
          | first :: _ -> first
          | [] -> ""
        in
        let token =
          match split_on_char '\t' token with
          | first :: _ -> first
          | [] -> ""
        in
        if token = "" then Error "app-server user-agent omitted version"
        else Ok token

  (* request_shutdown (windows): Text(pid), expect Text(pid) ack,
     close; 2s bound. *)
  let shutdown_ack_decision ~reply_text ~pid =
    match reply_text with
    | None -> Error "shutdown socket closed without acknowledgment"
    | Some ack ->
        if ack = string_of_int pid then Ok ()
        else
          Error
            (Printf.sprintf
               "shutdown acknowledgment did not match the managed \
                process %d"
               pid)

  let shutdown_ack_timeout_context =
    "timed out waiting for managed app-server shutdown acknowledgment"

  (* ---- lifecycle decision plans ---- *)

  let unmanaged_running_error =
    "app server is running but is not managed by codex app-server daemon"

  (* start(): probe hit = AlreadyRunning (backend from pid
     record); else pid-record running = AlreadyRunning + wait;
     else fresh start.  Updater ensure afterwards is best-effort
     (warning only) whenever a backend exists. *)
  type start_branch =
    | Start_already_running_probe
    | Start_already_running_pid
    | Start_fresh

  let start_branch ~probe_ok ~pid_running =
    if probe_ok then Start_already_running_probe
    else if pid_running then Start_already_running_pid
    else Start_fresh

  type start_step =
    | Start_load_settings
    | Start_probe
    | Start_check_running
    | Start_discard_stale_recovery
    | Start_prepare_install
    | Start_ensure_managed_bin
    | Start_persist_feature_overrides_if_changed
    | Start_backend
    | Start_wait_until_ready
    | Start_ensure_updater_best_effort
    | Start_output

  let start_fresh_plan =
    [
      Start_load_settings;
      Start_probe;
      Start_check_running;
      Start_discard_stale_recovery;
      Start_prepare_install;
      Start_ensure_managed_bin;
      Start_persist_feature_overrides_if_changed;
      Start_backend;
      Start_wait_until_ready;
      Start_ensure_updater_best_effort;
      Start_output;
    ]

  (* StartError stages: load_settings / check_running / install /
     save_settings / backend_start / readiness. *)
  let start_error_stages =
    [
      "load_settings";
      "check_running";
      "install";
      "save_settings";
      "backend_start";
      "readiness";
    ]

  let ensure_updater_warning ~phase err =
    Printf.sprintf
      "warning: failed to ensure managed updater after %s: %s" phase err

  let discard_recovery_warning ~phase err =
    Printf.sprintf
      "warning: failed to clear stale daemon recovery before %s: %s"
      phase err

  (* restart_with_settings order: unmanaged check, prepare,
     stop updater if auto-update off, ensure bin, discard
     recovery + stop old (grace), persist settings only after
     the old process stopped, start, wait, ensure updater. *)
  type restart_step =
    | Restart_unmanaged_check
    | Restart_prepare_install
    | Restart_stop_updater_if_auto_update_off
    | Restart_ensure_managed_bin
    | Restart_discard_recovery
    | Restart_stop_old_with_grace
    | Restart_persist_settings_if_changed
    | Restart_start_backend
    | Restart_wait_until_ready
    | Restart_ensure_updater_best_effort
    | Restart_output

  let restart_plan =
    [
      Restart_unmanaged_check;
      Restart_prepare_install;
      Restart_stop_updater_if_auto_update_off;
      Restart_ensure_managed_bin;
      Restart_discard_recovery;
      Restart_stop_old_with_grace;
      Restart_persist_settings_if_changed;
      Restart_start_backend;
      Restart_wait_until_ready;
      Restart_ensure_updater_best_effort;
      Restart_output;
    ]

  (* stop(): load_for_stop settings; managed backend stops with
     grace (Stopped); a probe hit without a managed backend is
     the unmanaged error; otherwise NotRunning.  The run()
     wrapper then discards pending recovery (warning only). *)
  type stop_branch = Stop_managed | Stop_unmanaged_error | Stop_not_running

  let stop_branch ~pid_running ~probe_ok =
    if pid_running then Stop_managed
    else if probe_ok then Stop_unmanaged_error
    else Stop_not_running

  let stop_discard_warning err =
    Printf.sprintf
      "warning: failed to clear saved threads after daemon stop: %s" err

  (* version(): settings + probe (propagates probe failure),
     Running status, backend if managed.  No operation lock. *)
  let version_status = Status_running

  (* wait_until_ready: poll probe every 50ms until START_TIMEOUT,
     racing process-exit; error context carries socket path,
     daemon path/version, stderr tail; EarlyChildExit vs
     ReadinessTimeout classification. *)
  type readiness_decision =
    | Readiness_ready
    | Readiness_retry
    | Readiness_early_exit
    | Readiness_timeout

  let readiness_decision ~probe_ok ~past_deadline ~process_exited =
    if probe_ok then Readiness_ready
    else if process_exited then Readiness_early_exit
    else if past_deadline then Readiness_timeout
    else Readiness_retry

  let readiness_context ~socket_path ~managed_path ~managed_version =
    Printf.sprintf
      "app server did not become ready on %s\n\nDaemon used \
       app-server:\n  path: %s\n  version: %s"
      socket_path managed_path
      (match managed_version with Some v -> v | None -> "unknown")

  (* set_remote_control: unchanged setting still re-applies via
     the live socket when running (enable/disable RPC) and
     reports Already*; a change persists first, then restarts a
     running backend.  Unmanaged running server errors. *)
  type set_rc_branch =
    | Set_rc_unmanaged_error
    | Set_rc_already_running_reapply
    | Set_rc_already_not_running
    | Set_rc_change_restart
    | Set_rc_change_not_running

  let set_rc_branch ~current ~target ~pid_running ~probe_ok =
    if (not pid_running) && probe_ok then Set_rc_unmanaged_error
    else if current = target then
      if pid_running then Set_rc_already_running_reapply
      else Set_rc_already_not_running
    else if pid_running then Set_rc_change_restart
    else Set_rc_change_not_running

  (* bootstrap_locked order: settings+remote flag, unmanaged
     check, prepare, ensure bin, save settings, stop updater,
     clear stale manual-update socket (unix, socket/symlink
     only), stop running backend, start backend, wait ready,
     ensure updater (propagates), wait manual-update socket
     readiness when supported (30s, poll 50ms, no connect). *)
  type bootstrap_step =
    | Bootstrap_load_settings_set_remote
    | Bootstrap_unmanaged_check
    | Bootstrap_prepare_install
    | Bootstrap_ensure_managed_bin
    | Bootstrap_save_settings
    | Bootstrap_stop_updater
    | Bootstrap_clear_manual_update_socket
    | Bootstrap_stop_running_backend
    | Bootstrap_start_backend
    | Bootstrap_wait_until_ready
    | Bootstrap_ensure_updater
    | Bootstrap_wait_manual_update_socket
    | Bootstrap_output

  let bootstrap_plan =
    [
      Bootstrap_load_settings_set_remote;
      Bootstrap_unmanaged_check;
      Bootstrap_prepare_install;
      Bootstrap_ensure_managed_bin;
      Bootstrap_save_settings;
      Bootstrap_stop_updater;
      Bootstrap_clear_manual_update_socket;
      Bootstrap_stop_running_backend;
      Bootstrap_start_backend;
      Bootstrap_wait_until_ready;
      Bootstrap_ensure_updater;
      Bootstrap_wait_manual_update_socket;
      Bootstrap_output;
    ]

  let bootstrap_updater_wait_seconds = 30

  let bootstrap_updater_not_ready_context ~reason ~path =
    Printf.sprintf "daemon updater %s before becoming ready on %s" reason
      path

  (* ensure_remote_control_started: bootstrapped installs go
     through set_remote_control(Enabled)+start (Start output);
     otherwise bootstrap with remote on (Bootstrap output). *)
  let ensure_rc_started_branch ~is_bootstrapped =
    if is_bootstrapped then `Start_output else `Bootstrap_output

  (* is_bootstrapped: without auto-update/policy/stable/support
     it is just "backend running"; else the updater must be
     starting-or-running. *)
  let is_bootstrapped_decision ~auto_update_enabled ~policy_allowed
      ~stable_release ~supports_update_loop ~backend_running
      ~updater_running =
    if
      (not auto_update_enabled)
      || (not policy_allowed) || (not stable_release)
      || not supports_update_loop
    then backend_running
    else updater_running

  (* ensure_managed_updater gates, in order.  Policy read errors
     propagate (worker left alive); a missing latest marker
     stops the updater, a present marker keeps it during
     installer publication. *)
  type updater_decision =
    | Updater_stop_disabled_or_policy
    | Updater_stop_not_stable
    | Updater_keep_during_publication
    | Updater_stop_unresolvable
    | Updater_stop_unsupported
    | Updater_start

  let updater_decision ~auto_update_enabled ~policy_allowed
      ~stable_release ~has_latest_marker ~resolved_ok
      ~supports_update_loop ~selection_still_current =
    if (not auto_update_enabled) || not policy_allowed then
      Updater_stop_disabled_or_policy
    else if not stable_release then
      if has_latest_marker then Updater_keep_during_publication
      else Updater_stop_not_stable
    else if not resolved_ok then
      if has_latest_marker then Updater_keep_during_publication
      else Updater_stop_unresolvable
    else if
      (not supports_update_loop)
      || (not stable_release) || not selection_still_current
    then
      if has_latest_marker then Updater_keep_during_publication
      else Updater_stop_unsupported
    else Updater_start

  let ensure_managed_bin_error path =
    Printf.sprintf
      "daemon executable not found at %s; run `codex app-server daemon \
       update --from-cli` from a complete CLI package to repair and \
       pin the daemon"
      path

  (* output(): TUI auto-start AlreadyRunning skips the managed
     version probe. *)
  let output_managed_version_skipped ~caller ~status =
    caller = Caller_tui_auto_start && status = Status_already_running

  (* restart_decision (updater path). *)
  type restart_mode =
    | Restart_if_version_changed
    | Restart_if_binary_or_version_changed
    | Restart_always

  type restart_decision =
    | Decision_not_ready
    | Decision_already_current
    | Decision_restart

  (* Binary comparison resolves before this: identical executable
     identity downgrades to IfVersionChanged, else Always. *)
  let resolve_restart_mode ~mode ~identity_equal =
    match mode with
    | Restart_if_binary_or_version_changed ->
        if identity_equal then Restart_if_version_changed
        else Restart_always
    | other -> other

  let restart_decision ~mode ~probe_version ~managed_version =
    match (mode, probe_version, managed_version) with
    | Restart_if_version_changed, None, _ -> Decision_not_ready
    | Restart_if_version_changed, Some v, Some m when v = m ->
        Decision_already_current
    | _ -> Decision_restart

  type restart_if_running_outcome =
    | Outcome_busy
    | Outcome_not_running
    | Outcome_not_ready
    | Outcome_already_current
    | Outcome_restarted

  (* try_restart_if_running: try-lock only (Busy), selection
     rechecked before and after, pruning only on non-early exits
     under both locks. *)
  let restart_if_running_early_exit = function
    | Outcome_busy | Outcome_not_ready | Outcome_already_current -> true
    | Outcome_not_running | Outcome_restarted -> false

  (* ---- launch.rs feature overrides ---- *)

  (* start_with_features: saved overrides extended by invocation
     features (invocation wins), fresh-start persistence only. *)
  let merge_feature_overrides ~saved ~invocation =
    let kept =
      List.filter
        (fun (k, _) -> not (List.mem_assoc k invocation))
        saved
    in
    List.sort (fun (a, _) (b, _) -> String.compare a b) (kept @ invocation)

  (* restart(): explicit features replace saved aliases too --
     a saved key whose canonical feature is in the explicit set
     is dropped before extending. *)
  let restart_feature_overrides ~saved ~explicit ~canonical_of =
    let kept =
      List.filter
        (fun (name, _) ->
          let canonical =
            match canonical_of name with Some c -> c | None -> name
          in
          not (List.mem_assoc canonical explicit))
        saved
    in
    merge_feature_overrides ~saved:kept ~invocation:explicit

  (* restart_with_features_locked: requires a running managed
     daemon; unchanged overrides degrade to start(). *)
  let restart_with_features_decision ~running ~changed =
    if not running then
      Error
        "no running managed daemon; rerun the command to check the \
         current server"
    else if not changed then Ok `Start
    else Ok `Restart_with_settings

  (* ---- update_policy.rs ---- *)

  let updates_disabled_message =
    "Daemon updates are disabled by managed policy \
     (features.daemon_updates = false)."

  let daemon_updates_feature_key = "daemon_updates"

  let updates_allowed_of_requirement = function
    | Some allowed -> allowed
    | None -> true

  (* ---- thread_recovery.rs ---- *)

  let discard_pending_decision = function
    | `Removed -> Ok ()
    | `Not_found -> Ok ()
    | `Error err ->
        Error
          (Printf.sprintf "failed to clear daemon recovery file: %s" err)

  (* ---- backend/pid.rs ---- *)

  let stop_poll_interval_millis = 50
  let stop_force_timeout_seconds = 10
  let pid_start_timeout_seconds = 10
  let stderr_log_tail_bytes = 4096
  let stderr_diagnostic_bytes = 64 * 1024

  type pid_command_kind =
    | Pid_app_server of { remote_control_enabled : bool }
    | Pid_update_loop of { restore_release : string option }

  (* PidRecord serde camelCase; processIdentity aliases the
     legacy linuxProcessIdentity; optionals skipped when None. *)
  type pid_record = {
    pid : int;
    process_start_time : string;
    process_identity : J.t option;
    executable_identity : J.t option;
  }

  let pid_record_json r =
    J.Object
      ([
         ("pid", J.int r.pid);
         ("processStartTime", J.String r.process_start_time);
       ]
      @ opt_field "processIdentity" r.process_identity
      @ opt_field "executableIdentity" r.executable_identity)

  let pid_record_of_json json =
    match (J.find "pid" json, J.string_field "processStartTime" json) with
    | Some pid_json, Some start -> (
        match J.as_int pid_json with
        | Some pid ->
            Some
              {
                pid;
                process_start_time = start;
                process_identity =
                  (match J.find "processIdentity" json with
                   | Some _ as v -> v
                   | None -> J.find "linuxProcessIdentity" json);
                executable_identity = J.find "executableIdentity" json;
              }
        | None -> None)
    | _ -> None

  let pid_lock_path pid_file = with_extension pid_file "pid.lock"
  let pid_tmp_path pid_file = with_extension pid_file "pid.tmp"
  let pid_shutdown_path pid_file = with_extension pid_file "shutdown"
  let pid_ready_path pid_file = with_extension pid_file "ready"

  type pid_file_state =
    | Pid_missing
    | Pid_starting
    | Pid_running of pid_record

  (* read_pid_file_state classification. *)
  let pid_file_state_decision ~contents ~reservation_lock_active
      ~empty_reservation =
    match contents with
    | None ->
        if reservation_lock_active then Pid_starting else Pid_missing
    | Some text ->
        if trim text = "" then
          match empty_reservation with
          | `Active -> Pid_starting
          | `Stale -> Pid_missing
          | `Record record -> Pid_running record
        else
          (match J.parse text with
           | Ok json -> (
               match pid_record_of_json json with
               | Some record -> Pid_running record
               | None -> Pid_missing)
           | Error _ -> Pid_missing)

  let invalid_pid_file_context path =
    Printf.sprintf "invalid pid file contents in %s" path

  let read_pid_file_context path =
    Printf.sprintf "failed to read pid file %s" path

  (* command_args: app-server [--remote-control] --listen unix://
     --analytics-default-enabled [-c features.NAME=BOOL]...;
     updater: app-server daemon pid-update-loop
     [--restore-release R].  Feature overrides sorted (BTreeMap). *)
  let pid_command_args ~kind ~feature_overrides =
    match kind with
    | Pid_app_server { remote_control_enabled } ->
        [ "app-server" ]
        @ (if remote_control_enabled then [ "--remote-control" ] else [])
        @ [ "--listen"; "unix://" ; "--analytics-default-enabled" ]
        @ List.concat_map
            (fun (name, enabled) ->
              [
                "-c";
                Printf.sprintf "features.%s=%s" name
                  (if enabled then "true" else "false");
              ])
            (List.sort
               (fun (a, _) (b, _) -> String.compare a b)
               feature_overrides)
    | Pid_update_loop { restore_release } ->
        [ "app-server"; "daemon"; "pid-update-loop" ]
        @ (match restore_release with
           | Some release -> [ "--restore-release"; release ]
           | None -> [])

  (* command_env: only a remote-control-disabled app-server gets
     the disabled env marker. *)
  let pid_command_env = function
    | Pid_app_server { remote_control_enabled = false } ->
        Some ("CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED", "1")
    | _ -> None

  (* Signal selection: app-server gets process signals, the
     updater gets process-group signals on unix. *)
  type terminate_signal =
    | Signal_term_process
    | Signal_kill_process
    | Signal_term_group
    | Signal_kill_group

  let terminate_signal_of ~kind ~force =
    match (kind, force) with
    | Pid_app_server _, false -> Signal_term_process
    | Pid_app_server _, true -> Signal_kill_process
    | Pid_update_loop _, false -> Signal_term_group
    | Pid_update_loop _, true -> Signal_kill_group

  let terminate_error_contexts ~kind ~pid =
    match kind with
    | Pid_app_server _ ->
        ( Printf.sprintf
            "pid-managed app server pid %d is out of range" pid,
          Printf.sprintf
            "failed to terminate pid-managed app server %d" pid,
          Printf.sprintf
            "failed to force terminate pid-managed app server %d" pid )
    | Pid_update_loop _ ->
        ( Printf.sprintf "pid-managed updater pid %d is out of range" pid,
          Printf.sprintf
            "failed to terminate pid-managed updater group %d" pid,
          Printf.sprintf
            "failed to force terminate pid-managed updater group %d" pid )

  (* ESRCH is success (already gone); kill(pid,0) existence is
     result 0 or EPERM. *)
  let signal_result_decision = function
    | `Ok -> Ok ()
    | `Esrch -> Ok ()
    | `Error err -> Error err

  let process_exists_decision = function
    | `Ok -> true
    | `Eperm -> true
    | `Other -> false

  (* process_matches_record (unix): identity match when present;
     legacy start-time mismatch errors (record retained) unless
     zombie; zombie = inactive (reaped best-effort). *)
  type record_active_decision =
    | Record_active
    | Record_inactive
    | Record_unverifiable of string

  let record_active_decision ~exists ~is_zombie ~matches ~pid =
    if not exists then Record_inactive
    else if is_zombie then Record_inactive
    else if matches then Record_active
    else
      Record_unverifiable
        (Printf.sprintf
           "cannot verify pid-managed process %d: legacy start time \
            changed; PID record retained. Retry with the locale and \
            timezone used to start the daemon. If the system clock \
            changed, stop the original process before restarting the \
            daemon"
           pid)

  (* stop_with_grace timeline: terminate now, force at grace,
     deadline grace+10s, poll 50ms, reap own child WNOHANG;
     still active at deadline = bail. *)
  type stop_timeline = {
    terminate_at_seconds : int;
    force_at_seconds : int;
    deadline_seconds : int;
    poll_millis : int;
  }

  let stop_timeline ~grace_seconds =
    {
      terminate_at_seconds = 0;
      force_at_seconds = grace_seconds;
      deadline_seconds = grace_seconds + stop_force_timeout_seconds;
      poll_millis = stop_poll_interval_millis;
    }

  type stop_poll_decision =
    | Stop_done
    | Stop_force_now
    | Stop_keep_waiting
    | Stop_timed_out of string

  let stop_poll_decision ~active ~elapsed_seconds ~grace_seconds ~forced
      ~pid =
    if not active then Stop_done
    else if elapsed_seconds >= grace_seconds + stop_force_timeout_seconds
    then
      Stop_timed_out
        (Printf.sprintf
           "timed out waiting for pid-managed app server %d to stop" pid)
    else if (not forced) && elapsed_seconds >= grace_seconds then
      Stop_force_now
    else Stop_keep_waiting

  (* wait_for_pid_start: Missing=None, Running=record, Starting
     polls until 10s then bails. *)
  let wait_for_pid_start_decision ~state ~past_deadline ~pid_file =
    match state with
    | Pid_missing -> Ok None
    | Pid_running record -> Ok (Some record)
    | Pid_starting ->
        if past_deadline then
          Error
            (Printf.sprintf
               "timed out waiting for pid reservation in %s to finish \
                initializing"
               pid_file)
        else Ok None

  (* Reservation lock acquisition: flock poll 50ms, 10s bound. *)
  let reservation_lock_decision ~try_lock ~past_deadline ~lock_file =
    match try_lock with
    | `Locked -> Ok `Acquired
    | `Would_block ->
        if past_deadline then
          Error
            (Printf.sprintf "timed out waiting for pid lock %s" lock_file)
        else Ok `Retry
    | `Error err ->
        Error (Printf.sprintf "failed to lock pid reservation: %s" err)

  let pid_lock_open_context lock_file =
    Printf.sprintf "failed to open pid lock file %s" lock_file

  (* refresh_after_stale_record: under the reservation lock,
     remove only if the record is still exactly the stale one. *)
  let refresh_stale_decision ~current ~expected =
    match current with
    | Pid_running record when record = expected -> `Remove_and_missing
    | state -> `Keep state

  (* stderr log tail: last 64KiB diagnostic window, last 4KiB
     displayed, partial first line dropped when truncated,
     trim_end; empty/missing = None. *)
  let stderr_tail_display ~contents ~truncated =
    let tail =
      if String.length contents > stderr_log_tail_bytes then
        String.sub contents
          (String.length contents - stderr_log_tail_bytes)
          stderr_log_tail_bytes
      else contents
    in
    let tail =
      if truncated || String.length contents > stderr_log_tail_bytes then
        match String.index_opt tail '\n' with
        | Some i ->
            String.sub tail (i + 1) (String.length tail - i - 1)
        | None -> tail
      else tail
    in
    trim tail

  let stderr_tail_context ~path ~contents =
    if contents = "" then ""
    else
      Printf.sprintf "\n\nManaged app-server stderr (%s):" path
      ^ String.concat ""
          (List.map
             (fun line -> "\n  " ^ line)
             (split_on_char '\n' contents))

  let stderr_log_open_context path =
    Printf.sprintf
      "failed to open stderr log for pid-managed app server %s" path

  (* wait_for_process_exit: poll 50ms; missing/empty/unparseable
     records never count as exited (launch may be publishing). *)
  let wait_for_exit_decision ~record ~matches =
    match (record, matches) with
    | Some _, Ok false -> `Exited
    | _ -> `Keep_waiting

  (* ---- backend/pid_start.rs start_inner plan ---- *)

  type pid_start_step =
    | Pid_start_prepare_private_dir
    | Pid_start_acquire_reservation_lock
    | Pid_start_reserve_empty_pid_file
    | Pid_start_check_existing_record
    | Pid_start_canonicalize_bin
    | Pid_start_executable_identity
    | Pid_start_open_stderr_log
    | Pid_start_probe_managed_daemon_flag
    | Pid_start_clear_recovery_if_legacy
    | Pid_start_set_env_and_workdir
    | Pid_start_setsid
    | Pid_start_spawn_detached
    | Pid_start_record_identity
    | Pid_start_write_tmp_record
    | Pid_start_publish_record
    | Pid_start_drop_reservation_lock

  let pid_start_plan =
    [
      Pid_start_prepare_private_dir;
      Pid_start_acquire_reservation_lock;
      Pid_start_reserve_empty_pid_file;
      Pid_start_check_existing_record;
      Pid_start_canonicalize_bin;
      Pid_start_executable_identity;
      Pid_start_open_stderr_log;
      Pid_start_probe_managed_daemon_flag;
      Pid_start_clear_recovery_if_legacy;
      Pid_start_set_env_and_workdir;
      Pid_start_setsid;
      Pid_start_spawn_detached;
      Pid_start_record_identity;
      Pid_start_write_tmp_record;
      Pid_start_publish_record;
      Pid_start_drop_reservation_lock;
    ]

  (* Existing-record handling under the lock: replacement equal
     to current proceeds; replacement with a different active
     record bails "updater ownership changed before handoff";
     no replacement + active = Ok(None) (already running);
     stale record removed and reservation retried. *)
  type existing_record_decision =
    | Existing_proceed_replace
    | Existing_bail_ownership_changed
    | Existing_already_running
    | Existing_remove_stale_retry
    | Existing_proceed_fresh

  let existing_record_decision ~has_replacement ~replacement_equal
      ~active =
    if has_replacement && replacement_equal then Existing_proceed_replace
    else if has_replacement && active then
      Existing_bail_ownership_changed
    else if has_replacement then Existing_proceed_replace
    else if active then Existing_already_running
    else Existing_remove_stale_retry

  (* --managed-daemon is appended only when a 5s probe of
     `app-server --managed-daemon --help` succeeds; otherwise the
     recovery file is cleared before the legacy launch. *)
  let managed_daemon_flag_probe_seconds = 5

  let managed_daemon_flag_decision ~is_app_server ~probe_succeeded =
    if is_app_server && probe_succeeded then `Append_flag
    else if is_app_server then `Clear_recovery_legacy
    else `Neither

  (* Spawn: stdin/stdout null, stderr to the log, handoff env
     removed, setsid on unix.  Failure removes a reserved empty
     pid file. *)
  let spawn_failure_context ~bin =
    Printf.sprintf "failed to spawn detached app-server process using %s"
      bin

  let reserve_pid_file_context path =
    Printf.sprintf "failed to reserve pid file %s" path

  let pid_dir_contexts ~parent =
    ( "daemon pid path has no parent",
      Printf.sprintf "failed to create pid directory %s" parent )

  (* Identity recording failure: terminate unless already exited;
     EarlyChildExit when the child exited, else Backend stage
     error; reserved empty file removed. *)
  let identity_failure_decision ~child_exited =
    if child_exited then `Early_child_exit else `Terminate_and_backend_error

  let identity_failure_context pid =
    Printf.sprintf
      "failed to record pid-managed app-server process %d startup" pid

  (* Publish: write pid.tmp, rename over pid file (windows fresh
     launch uses persist_noclobber); failures terminate the
     child and clean tmp/reservation. *)
  let pid_write_failure_context tmp =
    Printf.sprintf "failed to write pid temp file %s" tmp

  let pid_publish_failure_context path =
    Printf.sprintf "failed to publish pid file %s" path

  let spawned_no_pid_context = "spawned app-server process has no pid"

  (* StartFailure stages in pid_start: process_spawn /
     process_identity / pid_write / pid_publish. *)
  let pid_start_failure_stages =
    [ "process_spawn"; "process_identity"; "pid_write"; "pid_publish" ]

  (* README lifecycle contract facts. *)
  let readme_commands =
    [
      "codex app-server daemon start";
      "codex app-server daemon restart";
      "codex app-server daemon update";
      "codex app-server daemon enable-remote-control";
      "codex app-server daemon disable-remote-control";
      "codex app-server daemon stop";
      "codex app-server daemon version";
      "codex app-server daemon bootstrap --remote-control";
    ]

  let readme_state_files =
    [
      "settings.json";
      "app-server.pid";
      "app-server-updater.pid";
      "daemon.lock";
    ]

  (* Updater cadence: first check after five minutes, then the
     configured interval (default hourly). *)
  let updater_first_check_minutes = 5
end

(* ================================================================= *)
(* Codec_gen: generated typed-codec landing (common.rs macros)       *)
(* ================================================================= *)

module Codec_gen = struct
  (* The definition macros generate, per direction:
     - ClientRequest: internally tagged on "method", variant
       renamed to the wire name, fields {id, params}; TryFrom
       JSONRPCRequest rebuilds {id, method, params?} (trace
       dropped) and serde-decodes, so unknown wires and bad
       params are serde errors wrapped by the processor as
       invalid_request "Invalid request: {err}".
     - ClientResponse: tagged on "method", {id, response};
       into_jsonrpc_parts serializes the untagged payload.
     - ClientResponsePayload: untagged, one variant per method
       plus FsReadFileBytes and InterruptConversation extras;
       automatic From impls except manual_payload_conversion.
     - ServerRequest / ServerResponse: tagged on "method"
       (camelCase variant rename when no explicit wire);
       response_from_result decodes the client result as the
       response type.
     - ServerNotification: adjacently tagged {method, params},
       strum Display = wire name; to_params serializes payload.
     - ClientNotification: adjacently tagged; Initialized only.
     The OCaml landing is the join below: every method resolves
     to its params codec (Codex_params), response codec
     (Codex_responses), serialization scope, experimental gate,
     and schema document reference (Schema_ref). *)
  let client_request_tag = "method"
  let server_notification_tagging = "adjacent: method + params"
  let client_response_payload_tagging = "untagged"

  let extra_payload_variants =
    [ "FsReadFileBytes"; "InterruptConversation" ]

  (* Serialization scope (ClientRequestSerializationScope). *)
  type serialization_scope =
    | Scope_none
    | Scope_global of string
    | Scope_global_shared_read of string
    | Scope_thread of string
    | Scope_thread_path of string
    | Scope_command_exec_process of string
    | Scope_process of string
    | Scope_fuzzy_session of string
    | Scope_fs_watch of string
    | Scope_mcp_oauth of string

  let serialization_scope_name = function
    | Scope_none -> "None"
    | Scope_global _ -> "Global"
    | Scope_global_shared_read _ -> "GlobalSharedRead"
    | Scope_thread _ -> "Thread"
    | Scope_thread_path _ -> "ThreadPath"
    | Scope_command_exec_process _ -> "CommandExecProcess"
    | Scope_process _ -> "Process"
    | Scope_fuzzy_session _ -> "FuzzyFileSearchSession"
    | Scope_fs_watch _ -> "FsWatch"
    | Scope_mcp_oauth _ -> "McpOauth"

  (* Field access on normalized params JSON: macro paths are
     params.<field>[.<field>...] over rust field names; the
     normalized params carry wire (camelCase) names, so each
     segment is camelized the serde rename_all way for the
     single-underscore fields used in scope expressions. *)
  let camelize_field name =
    let parts = split_on_char '_' name in
    match parts with
    | [] -> name
    | first :: rest ->
        first
        ^ String.concat ""
            (List.map
               (fun part ->
                 if part = "" then ""
                 else
                   String.make 1 (Char.uppercase_ascii part.[0])
                   ^ String.sub part 1 (String.length part - 1))
               rest)

  let params_field params path =
    List.fold_left
      (fun acc segment ->
        match acc with
        | Some json -> J.find (camelize_field segment) json
        | None -> None)
      (Some params) path

  let params_string_field params path =
    match params_field params path with
    | Some (J.String s) -> Some s
    | _ -> None

  (* Parse a methods-table serialization expression:
     None | global("k") | global_shared_read("k") |
     thread_id(params.a[.b]) | optional_thread_id(params.a) |
     thread_or_path(params.a, params.b) |
     optional_command_process_id(params.a) |
     command_process_id(params.a) | process_handle(params.a) |
     fuzzy_session_id(params.a) | fs_watch_id(params.a) |
     mcp_oauth_server(params.a). *)
  let scope_expression_kind expr =
    let expr = trim expr in
    if expr = "None" then `None
    else if starts_with "global_shared_read(" expr then `Global_shared_read
    else if starts_with "global(" expr then `Global
    else if starts_with "thread_or_path(" expr then `Thread_or_path
    else if starts_with "optional_thread_id(" expr then `Optional_thread
    else if starts_with "thread_id(" expr then `Thread
    else if starts_with "optional_command_process_id(" expr then
      `Optional_command_process
    else if starts_with "command_process_id(" expr then `Command_process
    else if starts_with "process_handle(" expr then `Process
    else if starts_with "fuzzy_session_id(" expr then `Fuzzy
    else if starts_with "fs_watch_id(" expr then `Fs_watch
    else if starts_with "mcp_oauth_server(" expr then `Mcp_oauth
    else `Unknown

  let quoted_arg expr =
    match (String.index_opt expr '"', String.rindex_opt expr '"') with
    | Some a, Some b when b > a ->
        Some (String.sub expr (a + 1) (b - a - 1))
    | _ -> None

  (* params.a.b segments inside the parentheses. *)
  let field_paths expr =
    let inner =
      match (String.index_opt expr '(', String.rindex_opt expr ')') with
      | Some a, Some b when b > a ->
          String.sub expr (a + 1) (b - a - 1)
      | _ -> ""
    in
    List.map
      (fun arg ->
        let arg = trim arg in
        match strip_prefix "params." arg with
        | Some rest -> split_on_char '.' rest
        | None -> [])
      (split_on_char ',' inner)

  (* Evaluate the scope against normalized params, following
     serialization_scope_expr! exactly: thread_or_path prefers a
     non-empty thread id, then a present path, else the (empty)
     thread id. *)
  let serialization_scope_of ~expr ~params =
    match scope_expression_kind expr with
    | `None | `Unknown -> Scope_none
    | `Global -> (
        match quoted_arg expr with
        | Some key -> Scope_global key
        | None -> Scope_none)
    | `Global_shared_read -> (
        match quoted_arg expr with
        | Some key -> Scope_global_shared_read key
        | None -> Scope_none)
    | `Thread -> (
        match field_paths expr with
        | path :: _ ->
            Scope_thread
              (match params_string_field params path with
               | Some s -> s
               | None -> "")
        | [] -> Scope_none)
    | `Optional_thread -> (
        match field_paths expr with
        | path :: _ -> (
            match params_string_field params path with
            | Some s -> Scope_thread s
            | None -> Scope_none)
        | [] -> Scope_none)
    | `Thread_or_path -> (
        match field_paths expr with
        | thread_path :: path_path :: _ ->
            let thread_id =
              match params_string_field params thread_path with
              | Some s -> s
              | None -> ""
            in
            if thread_id <> "" then Scope_thread thread_id
            else
              (match params_string_field params path_path with
               | Some path -> Scope_thread_path path
               | None -> Scope_thread thread_id)
        | _ -> Scope_none)
    | `Command_process -> (
        match field_paths expr with
        | path :: _ ->
            Scope_command_exec_process
              (match params_string_field params path with
               | Some s -> s
               | None -> "")
        | [] -> Scope_none)
    | `Optional_command_process -> (
        match field_paths expr with
        | path :: _ -> (
            match params_string_field params path with
            | Some s -> Scope_command_exec_process s
            | None -> Scope_none)
        | [] -> Scope_none)
    | `Process -> (
        match field_paths expr with
        | path :: _ ->
            Scope_process
              (match params_string_field params path with
               | Some s -> s
               | None -> "")
        | [] -> Scope_none)
    | `Fuzzy -> (
        match field_paths expr with
        | path :: _ ->
            Scope_fuzzy_session
              (match params_string_field params path with
               | Some s -> s
               | None -> "")
        | [] -> Scope_none)
    | `Fs_watch -> (
        match field_paths expr with
        | path :: _ ->
            Scope_fs_watch
              (match params_string_field params path with
               | Some s -> s
               | None -> "")
        | [] -> Scope_none)
    | `Mcp_oauth -> (
        match field_paths expr with
        | path :: _ ->
            Scope_mcp_oauth
              (match params_string_field params path with
               | Some s -> s
               | None -> "")
        | [] -> Scope_none)

  (* Experimental reason precedence: an explicit variant marker
     wins; inspect_params methods defer to field-level gating in
     the params type; otherwise None. *)
  type experimental_source =
    | Experimental_variant of string
    | Experimental_inspect_params
    | Experimental_none

  let experimental_source_of (spec : Params_table.method_spec) =
    match spec.experimental with
    | Some reason -> Experimental_variant reason
    | None ->
        if spec.inspect_params then Experimental_inspect_params
        else Experimental_none

  (* Params presence (serde): required params missing = missing
     field `params`; Option/default params missing = null. *)
  let params_presence_name = function
    | Params_table.Params_required -> "required"
    | Params_table.Params_optional_implicit -> "optional_implicit"
    | Params_table.Params_optional_default -> "optional_default"

  (* One generated-codec row per client method. *)
  type client_codec = {
    variant : string;
    wire : string;
    params_type : string;
    response_type : string;
    experimental : string option;
    serialization_expr : string;
    params_presence : string;
    inspect_params : bool;
    manual_payload : bool;
    unknown_field_policy : string;
  }

  let client_codecs : client_codec list =
    List.map
      (fun (m : M.client_request) ->
        let spec = Params_table.find_client_spec m.wire in
        let response = Responses_table.find_client m.wire in
        {
          variant = m.variant;
          wire = m.wire;
          params_type = m.params_type;
          response_type = m.response_type;
          experimental = m.experimental;
          serialization_expr = m.serialization;
          params_presence =
            (match spec with
             | Some s -> params_presence_name s.presence
             | None -> "unresolved");
          inspect_params =
            (match spec with Some s -> s.inspect_params | None -> false);
          manual_payload =
            (match response with
             | Some r -> r.manual_payload
             | None -> false);
          unknown_field_policy =
            (match spec with
             | Some s -> Params.unknown_field_policy s
             | None -> "unresolved");
        })
      M.client_requests

  type server_codec = {
    s_variant : string;
    s_wire : string;
    s_params_type : string;
    s_response_type : string;
    s_experimental : string option;
  }

  let server_codecs : server_codec list =
    List.map
      (fun (m : M.server_request) ->
        {
          s_variant = m.variant;
          s_wire = m.wire;
          s_params_type = m.params_type;
          s_response_type = m.response_type;
          s_experimental = m.experimental;
        })
      M.server_requests

  (* Codec entry points, by wire name.  These are the generated
     enum arms in OCaml form: decode params (ClientRequest
     TryFrom), encode/decode response payload, decode a server
     request's client result (response_from_result). *)
  let decode_client_request_params wire params =
    Params.decode_client_params wire params

  let encode_client_response_payload ~request_id wire response =
    Responses.client_response_to_jsonrpc_parts ~request_id wire response

  let decode_client_response_payload wire result =
    Responses.decode_client_response wire result

  let decode_server_request_result wire result =
    Responses.decode_server_response wire result

  let encode_server_request_params wire params =
    Params.decode_server_params wire params

  (* Unknown-wire errors are serde unknown-variant over the full
     wire list, wrapped "Invalid request: ..." for requests. *)
  let unknown_client_request_error wire = Params.unknown_method_error wire

  let unknown_client_response_error wire =
    Responses.unknown_client_method_error wire

  (* Join validation: every registry row must resolve in both
     descriptor tables, in registry order. *)
  type join_report = {
    client_rows : int;
    server_rows : int;
    notification_rows : int;
    unresolved_params : string list;
    unresolved_responses : string list;
    manual_payload_wires : string list;
    experimental_client_wires : string list;
    scoped_client_wires : string list;
  }

  let join_report =
    let unresolved_params =
      List.filter_map
        (fun (m : M.client_request) ->
          if Params_table.find_client_spec m.wire = None then Some m.wire
          else None)
        M.client_requests
    in
    let unresolved_responses =
      List.filter_map
        (fun (m : M.client_request) ->
          if Responses_table.find_client m.wire = None then Some m.wire
          else None)
        M.client_requests
    in
    {
      client_rows = List.length M.client_requests;
      server_rows = List.length M.server_requests;
      notification_rows = List.length M.server_notifications;
      unresolved_params;
      unresolved_responses;
      manual_payload_wires =
        List.filter_map
          (fun c -> if c.manual_payload then Some c.wire else None)
          client_codecs;
      experimental_client_wires =
        List.filter_map
          (fun c ->
            if c.experimental <> None then Some c.wire else None)
          client_codecs;
      scoped_client_wires =
        List.filter_map
          (fun c ->
            if c.serialization_expr <> "None" then Some c.wire else None)
          client_codecs;
    }

  (* Serde behaviour summary per direction, for the integrator:
     field order = declaration order; Option fields serialize
     as null unless skip_serializing_if; unknown fields ignored
     unless deny_unknown_fields; flatten collects the rest;
     aliases accepted on decode only.  The descriptor tables
     carry the per-type facts; Codex_params/Codex_responses
     implement them. *)
  let serde_behaviour_notes =
    [
      "internally tagged ClientRequest on method";
      "adjacently tagged ServerNotification on method+params";
      "untagged ClientResponsePayload";
      "unknown fields ignored unless deny_unknown_fields";
      "flatten fields collect remaining keys";
      "aliases decode-only";
      "Option serializes as null unless skip_serializing_if";
      "missing Option field decodes as None";
      "missing required field is a serde missing-field error";
      "duplicate field is a serde duplicate-field error";
    ]
end

(* ================================================================= *)
(* Schema_ref: JSON-Schema document reference / validation surface   *)
(* ================================================================= *)

module Schema_ref = struct
  (* Committed stable documents under
     app-server-protocol/schema/json/ at 52baeae (335 files:
     37 root, 2 v1, 296 v2).  Bodies belong to the protocol
     track; appserver copies the reference surface: which
     document each method/type resolves to, when it is absent
     from the stable set, and how bundle $refs validate. *)
  let stable_document_paths : string list =
    [
      "ApplyPatchApprovalParams.json";
      "ApplyPatchApprovalResponse.json";
      "AttestationGenerateParams.json";
      "AttestationGenerateResponse.json";
      "ChatgptAuthTokensRefreshParams.json";
      "ChatgptAuthTokensRefreshResponse.json";
      "ClientNotification.json";
      "ClientRequest.json";
      "CommandExecutionRequestApprovalParams.json";
      "CommandExecutionRequestApprovalResponse.json";
      "DynamicToolCallParams.json";
      "DynamicToolCallResponse.json";
      "ExecCommandApprovalParams.json";
      "ExecCommandApprovalResponse.json";
      "FileChangeRequestApprovalParams.json";
      "FileChangeRequestApprovalResponse.json";
      "FuzzyFileSearchParams.json";
      "FuzzyFileSearchResponse.json";
      "FuzzyFileSearchSessionCompletedNotification.json";
      "FuzzyFileSearchSessionUpdatedNotification.json";
      "JSONRPCError.json";
      "JSONRPCErrorError.json";
      "JSONRPCMessage.json";
      "JSONRPCNotification.json";
      "JSONRPCRequest.json";
      "JSONRPCResponse.json";
      "McpServerElicitationRequestParams.json";
      "McpServerElicitationRequestResponse.json";
      "PermissionsRequestApprovalParams.json";
      "PermissionsRequestApprovalResponse.json";
      "RequestId.json";
      "ServerNotification.json";
      "ServerRequest.json";
      "ToolRequestUserInputParams.json";
      "ToolRequestUserInputResponse.json";
      "codex_app_server_protocol.schemas.json";
      "codex_app_server_protocol.v2.schemas.json";
      "v1/InitializeParams.json";
      "v1/InitializeResponse.json";
      "v2/AccountLoginCompletedNotification.json";
      "v2/AccountRateLimitsUpdatedNotification.json";
      "v2/AccountUpdatedNotification.json";
      "v2/AgentMessageDeltaNotification.json";
      "v2/AppListUpdatedNotification.json";
      "v2/AppsInstalledParams.json";
      "v2/AppsInstalledResponse.json";
      "v2/AppsListParams.json";
      "v2/AppsListResponse.json";
      "v2/AppsReadParams.json";
      "v2/AppsReadResponse.json";
      "v2/AuthRecoveryNotification.json";
      "v2/CancelLoginAccountParams.json";
      "v2/CancelLoginAccountResponse.json";
      "v2/CommandExecOutputDeltaNotification.json";
      "v2/CommandExecParams.json";
      "v2/CommandExecResizeParams.json";
      "v2/CommandExecResizeResponse.json";
      "v2/CommandExecResponse.json";
      "v2/CommandExecTerminateParams.json";
      "v2/CommandExecTerminateResponse.json";
      "v2/CommandExecWriteParams.json";
      "v2/CommandExecWriteResponse.json";
      "v2/CommandExecutionOutputDeltaNotification.json";
      "v2/ConfigBatchWriteParams.json";
      "v2/ConfigReadParams.json";
      "v2/ConfigReadResponse.json";
      "v2/ConfigRequirementsReadResponse.json";
      "v2/ConfigValueWriteParams.json";
      "v2/ConfigWarningNotification.json";
      "v2/ConfigWriteResponse.json";
      "v2/ConsumeAccountRateLimitResetCreditParams.json";
      "v2/ConsumeAccountRateLimitResetCreditResponse.json";
      "v2/ContextCompactedNotification.json";
      "v2/DeprecationNoticeNotification.json";
      "v2/DismissOrganizationMessageParams.json";
      "v2/DismissOrganizationMessageResponse.json";
      "v2/EnvironmentConnectionNotification.json";
      "v2/ErrorNotification.json";
      "v2/ExperimentalFeatureEnablementSetParams.json";
      "v2/ExperimentalFeatureEnablementSetResponse.json";
      "v2/ExperimentalFeatureListParams.json";
      "v2/ExperimentalFeatureListResponse.json";
      "v2/ExternalAgentConfigDetectParams.json";
      "v2/ExternalAgentConfigDetectResponse.json";
      "v2/ExternalAgentConfigImportCompletedNotification.json";
      "v2/ExternalAgentConfigImportHistoriesReadResponse.json";
      "v2/ExternalAgentConfigImportHistoryRecordParams.json";
      "v2/ExternalAgentConfigImportHistoryRecordResponse.json";
      "v2/ExternalAgentConfigImportParams.json";
      "v2/ExternalAgentConfigImportProgressNotification.json";
      "v2/ExternalAgentConfigImportResponse.json";
      "v2/FeedbackSaveParams.json";
      "v2/FeedbackSaveResponse.json";
      "v2/FeedbackUploadParams.json";
      "v2/FeedbackUploadResponse.json";
      "v2/FileChangeOutputDeltaNotification.json";
      "v2/FileChangePatchUpdatedNotification.json";
      "v2/FsChangedNotification.json";
      "v2/FsCopyParams.json";
      "v2/FsCopyResponse.json";
      "v2/FsCreateDirectoryParams.json";
      "v2/FsCreateDirectoryResponse.json";
      "v2/FsGetMetadataParams.json";
      "v2/FsGetMetadataResponse.json";
      "v2/FsReadDirectoryParams.json";
      "v2/FsReadDirectoryResponse.json";
      "v2/FsReadFileParams.json";
      "v2/FsReadFileResponse.json";
      "v2/FsRemoveParams.json";
      "v2/FsRemoveResponse.json";
      "v2/FsUnwatchParams.json";
      "v2/FsUnwatchResponse.json";
      "v2/FsWatchParams.json";
      "v2/FsWatchResponse.json";
      "v2/FsWriteFileParams.json";
      "v2/FsWriteFileResponse.json";
      "v2/GatewayOAuthCancelResponse.json";
      "v2/GatewayOAuthChangedNotification.json";
      "v2/GatewayOAuthLoginResponse.json";
      "v2/GatewayOAuthReadResponse.json";
      "v2/GetAccountParams.json";
      "v2/GetAccountRateLimitsResponse.json";
      "v2/GetAccountResponse.json";
      "v2/GetAccountSecuritySetupResponse.json";
      "v2/GetAccountTokenUsageResponse.json";
      "v2/GetWorkspaceMessagesResponse.json";
      "v2/GuardianWarningNotification.json";
      "v2/HookCompletedNotification.json";
      "v2/HookStartedNotification.json";
      "v2/HooksListParams.json";
      "v2/HooksListResponse.json";
      "v2/ItemCompletedNotification.json";
      "v2/ItemGuardianApprovalReviewCompletedNotification.json";
      "v2/ItemGuardianApprovalReviewStartedNotification.json";
      "v2/ItemStartedNotification.json";
      "v2/ListMcpServerStatusParams.json";
      "v2/ListMcpServerStatusResponse.json";
      "v2/LoginAccountParams.json";
      "v2/LoginAccountResponse.json";
      "v2/LogoutAccountResponse.json";
      "v2/MarketplaceAddParams.json";
      "v2/MarketplaceAddResponse.json";
      "v2/MarketplaceRemoveParams.json";
      "v2/MarketplaceRemoveResponse.json";
      "v2/MarketplaceUpgradeParams.json";
      "v2/MarketplaceUpgradeResponse.json";
      "v2/McpResourceReadParams.json";
      "v2/McpResourceReadResponse.json";
      "v2/McpServerEventStreamNotification.json";
      "v2/McpServerOauthLoginCompletedNotification.json";
      "v2/McpServerOauthLoginParams.json";
      "v2/McpServerOauthLoginResponse.json";
      "v2/McpServerRefreshResponse.json";
      "v2/McpServerStatusUpdatedNotification.json";
      "v2/McpServerToolCallParams.json";
      "v2/McpServerToolCallResponse.json";
      "v2/McpToolCallProgressNotification.json";
      "v2/ModelListParams.json";
      "v2/ModelListResponse.json";
      "v2/ModelProviderCapabilitiesReadParams.json";
      "v2/ModelProviderCapabilitiesReadResponse.json";
      "v2/ModelProviderConfigWriteParams.json";
      "v2/ModelProviderConfigWriteResponse.json";
      "v2/ModelProviderDefaultSetParams.json";
      "v2/ModelProviderError.json";
      "v2/ModelProviderListParams.json";
      "v2/ModelProviderListResponse.json";
      "v2/ModelReroutedNotification.json";
      "v2/ModelSafetyBufferingUpdatedNotification.json";
      "v2/ModelVerificationNotification.json";
      "v2/NullableGatewayOAuthLoginParams.json";
      "v2/NullableGatewayOAuthReadParams.json";
      "v2/NullableGetAccountRateLimitsParams.json";
      "v2/NullableGetAccountTokenUsageParams.json";
      "v2/PermissionProfileListParams.json";
      "v2/PermissionProfileListResponse.json";
      "v2/PlanDeltaNotification.json";
      "v2/PluginInstallParams.json";
      "v2/PluginInstallResponse.json";
      "v2/PluginInstalledParams.json";
      "v2/PluginInstalledResponse.json";
      "v2/PluginListParams.json";
      "v2/PluginListResponse.json";
      "v2/PluginReadParams.json";
      "v2/PluginReadResponse.json";
      "v2/PluginReconcileParams.json";
      "v2/PluginReconcileResponse.json";
      "v2/PluginShareCheckoutParams.json";
      "v2/PluginShareCheckoutResponse.json";
      "v2/PluginShareDeleteParams.json";
      "v2/PluginShareDeleteResponse.json";
      "v2/PluginShareListParams.json";
      "v2/PluginShareListResponse.json";
      "v2/PluginShareSaveParams.json";
      "v2/PluginShareSaveResponse.json";
      "v2/PluginShareUpdateTargetsParams.json";
      "v2/PluginShareUpdateTargetsResponse.json";
      "v2/PluginSkillReadParams.json";
      "v2/PluginSkillReadResponse.json";
      "v2/PluginUninstallParams.json";
      "v2/PluginUninstallResponse.json";
      "v2/ProcessExitedNotification.json";
      "v2/ProcessOutputDeltaNotification.json";
      "v2/ProjectChangedNotification.json";
      "v2/RawResponseCompletedNotification.json";
      "v2/RawResponseItemCompletedNotification.json";
      "v2/ReasoningSummaryPartAddedNotification.json";
      "v2/ReasoningSummaryTextDeltaNotification.json";
      "v2/ReasoningTextDeltaNotification.json";
      "v2/RemoteControlStatusChangedNotification.json";
      "v2/ReviewStartParams.json";
      "v2/ReviewStartResponse.json";
      "v2/SendAddCreditsNudgeEmailParams.json";
      "v2/SendAddCreditsNudgeEmailResponse.json";
      "v2/ServerRequestResolvedNotification.json";
      "v2/SkillsChangedNotification.json";
      "v2/SkillsConfigWriteParams.json";
      "v2/SkillsConfigWriteResponse.json";
      "v2/SkillsExtraRootsSetParams.json";
      "v2/SkillsExtraRootsSetResponse.json";
      "v2/SkillsListParams.json";
      "v2/SkillsListResponse.json";
      "v2/StartupGatewayOAuthChangedNotification.json";
      "v2/StrictReviewRequiredNotification.json";
      "v2/TerminalInteractionNotification.json";
      "v2/ThreadApproveGuardianDeniedActionParams.json";
      "v2/ThreadApproveGuardianDeniedActionResponse.json";
      "v2/ThreadArchiveParams.json";
      "v2/ThreadArchiveResponse.json";
      "v2/ThreadArchivedNotification.json";
      "v2/ThreadAttachmentAddParams.json";
      "v2/ThreadAttachmentAddResponse.json";
      "v2/ThreadAttachmentListParams.json";
      "v2/ThreadAttachmentListResponse.json";
      "v2/ThreadAttachmentOwnerListParams.json";
      "v2/ThreadAttachmentOwnerListResponse.json";
      "v2/ThreadAttachmentRemoveParams.json";
      "v2/ThreadAttachmentRemoveResponse.json";
      "v2/ThreadAttachmentUpdatedNotification.json";
      "v2/ThreadClosedNotification.json";
      "v2/ThreadCompactStartParams.json";
      "v2/ThreadCompactStartResponse.json";
      "v2/ThreadDeleteParams.json";
      "v2/ThreadDeleteResponse.json";
      "v2/ThreadDeletedNotification.json";
      "v2/ThreadForkParams.json";
      "v2/ThreadForkResponse.json";
      "v2/ThreadGoalClearParams.json";
      "v2/ThreadGoalClearResponse.json";
      "v2/ThreadGoalClearedNotification.json";
      "v2/ThreadGoalGetParams.json";
      "v2/ThreadGoalGetResponse.json";
      "v2/ThreadGoalSetParams.json";
      "v2/ThreadGoalSetResponse.json";
      "v2/ThreadGoalUpdatedNotification.json";
      "v2/ThreadInjectItemsParams.json";
      "v2/ThreadInjectItemsResponse.json";
      "v2/ThreadItemsListParams.json";
      "v2/ThreadItemsListResponse.json";
      "v2/ThreadListParams.json";
      "v2/ThreadListResponse.json";
      "v2/ThreadLoadedListParams.json";
      "v2/ThreadLoadedListResponse.json";
      "v2/ThreadMetadataUpdateParams.json";
      "v2/ThreadMetadataUpdateResponse.json";
      "v2/ThreadNameUpdatedNotification.json";
      "v2/ThreadPredictionUpdatedNotification.json";
      "v2/ThreadProjectUpdatedNotification.json";
      "v2/ThreadQueueChangedNotification.json";
      "v2/ThreadReadParams.json";
      "v2/ThreadReadResponse.json";
      "v2/ThreadReadStateChangedNotification.json";
      "v2/ThreadRealtimeClosedNotification.json";
      "v2/ThreadRealtimeErrorNotification.json";
      "v2/ThreadRealtimeItemAddedNotification.json";
      "v2/ThreadRealtimeItemCompletedNotification.json";
      "v2/ThreadRealtimeItemStartedNotification.json";
      "v2/ThreadRealtimeItemTranscriptDeltaNotification.json";
      "v2/ThreadRealtimeOutputAudioDeltaNotification.json";
      "v2/ThreadRealtimeSdpNotification.json";
      "v2/ThreadRealtimeStartedNotification.json";
      "v2/ThreadRealtimeTranscriptDeltaNotification.json";
      "v2/ThreadRealtimeTranscriptDoneNotification.json";
      "v2/ThreadResumeParams.json";
      "v2/ThreadResumeResponse.json";
      "v2/ThreadRevertParams.json";
      "v2/ThreadRevertResponse.json";
      "v2/ThreadRevertedNotification.json";
      "v2/ThreadSampleTextDeltaNotification.json";
      "v2/ThreadSearchPartialNotification.json";
      "v2/ThreadSectionChangedNotification.json";
      "v2/ThreadSectionCreateParams.json";
      "v2/ThreadSectionCreateResponse.json";
      "v2/ThreadSectionDeleteParams.json";
      "v2/ThreadSectionDeleteResponse.json";
      "v2/ThreadSectionListParams.json";
      "v2/ThreadSectionListResponse.json";
      "v2/ThreadSectionMoveParams.json";
      "v2/ThreadSectionMoveResponse.json";
      "v2/ThreadSectionUpdateParams.json";
      "v2/ThreadSectionUpdateResponse.json";
      "v2/ThreadSetNameParams.json";
      "v2/ThreadSetNameResponse.json";
      "v2/ThreadSettingsUpdatedNotification.json";
      "v2/ThreadShellCommandParams.json";
      "v2/ThreadShellCommandResponse.json";
      "v2/ThreadStartParams.json";
      "v2/ThreadStartResponse.json";
      "v2/ThreadStartedNotification.json";
      "v2/ThreadStatusChangedNotification.json";
      "v2/ThreadTokenUsageUpdatedNotification.json";
      "v2/ThreadTurnsListParams.json";
      "v2/ThreadTurnsListResponse.json";
      "v2/ThreadUnarchiveParams.json";
      "v2/ThreadUnarchiveResponse.json";
      "v2/ThreadUnarchivedNotification.json";
      "v2/ThreadUnsubscribeParams.json";
      "v2/ThreadUnsubscribeResponse.json";
      "v2/TurnCompletedNotification.json";
      "v2/TurnDiffUpdatedNotification.json";
      "v2/TurnInterruptParams.json";
      "v2/TurnInterruptResponse.json";
      "v2/TurnModerationMetadataNotification.json";
      "v2/TurnPlanUpdatedNotification.json";
      "v2/TurnStartParams.json";
      "v2/TurnStartResponse.json";
      "v2/TurnStartedNotification.json";
      "v2/TurnSteerParams.json";
      "v2/TurnSteerResponse.json";
      "v2/WarningNotification.json";
      "v2/WindowsSandboxReadinessResponse.json";
      "v2/WindowsSandboxSetupCompletedNotification.json";
      "v2/WindowsSandboxSetupStartParams.json";
      "v2/WindowsSandboxSetupStartResponse.json";
      "v2/WindowsWorldWritableWarningNotification.json";
    ]

  let stable_document_count = 335
  let bundle_file_name = "codex_app_server_protocol.schemas.json"
  let flat_v2_bundle_file_name = "codex_app_server_protocol.v2.schemas.json"
  let internal_schema_name = "RolloutLine"
  let bundle_schema_uri = "http://json-schema.org/draft-07/schema#"
  let bundle_title = "CodexAppServerProtocol"
  let flat_v2_bundle_title = "CodexAppServerProtocolV2"

  let json_v1_allowlist = [ "InitializeParams"; "InitializeResponse" ]
  let ignored_definitions = [ "Option<()>" ]

  let special_definitions =
    [ "ClientNotification"; "ClientRequest"; "ServerNotification";
      "ServerRequest" ]

  let flat_v2_shared_definitions = [ "ClientRequest"; "ServerNotification" ]

  let v1_client_request_methods =
    [ "getConversationSummary"; "gitDiffToRemote"; "getAuthStatus" ]

  let excluded_server_notification_methods_for_json =
    [ "rawResponseItem/completed"; "rawResponse/completed" ]

  (* Envelope emitters, generate_json_with_experimental order,
     then three extra v2 types, then per-method exporters:
     client params, client responses, server params, server
     responses, client notifications, server notifications.
     v1-dir schemas are retained only for the allowlist. *)
  let envelope_schema_names =
    [
      "RequestId";
      "JSONRPCMessage";
      "JSONRPCRequest";
      "JSONRPCNotification";
      "JSONRPCResponse";
      "JSONRPCError";
      "JSONRPCErrorError";
      "ClientRequest";
      "ServerRequest";
      "ClientNotification";
      "ServerNotification";
    ]

  let extra_v2_schema_names =
    [
      "v2::UserVerificationRpcError";
      "v2::StartupGatewayOAuthChangedNotification";
      "v2::ModelProviderError";
    ]

  type generate_json_step =
    | Gen_ensure_dir
    | Gen_envelope_schemas
    | Gen_extra_v2_schemas
    | Gen_client_param_schemas
    | Gen_client_response_schemas
    | Gen_server_param_schemas
    | Gen_server_response_schemas
    | Gen_client_notification_schemas
    | Gen_server_notification_schemas
    | Gen_retain_v1_allowlist
    | Gen_build_bundle
    | Gen_filter_experimental_bundle
    | Gen_write_bundle
    | Gen_build_flat_v2_bundle
    | Gen_write_flat_v2_bundle
    | Gen_filter_experimental_files

  let generate_json_plan ~experimental_api =
    [
      Gen_ensure_dir;
      Gen_envelope_schemas;
      Gen_extra_v2_schemas;
      Gen_client_param_schemas;
      Gen_client_response_schemas;
      Gen_server_param_schemas;
      Gen_server_response_schemas;
      Gen_client_notification_schemas;
      Gen_server_notification_schemas;
      Gen_retain_v1_allowlist;
      Gen_build_bundle;
    ]
    @ (if experimental_api then [] else [ Gen_filter_experimental_bundle ])
    @ [ Gen_write_bundle; Gen_build_flat_v2_bundle; Gen_write_flat_v2_bundle ]
    @ if experimental_api then [] else [ Gen_filter_experimental_files ]

  (* write_json_schema naming: "v2::Type" -> v2/Type.json,
     "v1::Type" -> v1/Type.json (written only when allowlisted),
     bare "Type" -> Type.json; namespace for the bundle is v2
     only (v1 and bare land at the root definitions). *)
  let split_type_name type_name =
    match strip_prefix "v2::" type_name with
    | Some logical -> (Some "v2", logical)
    | None -> (
        match strip_prefix "v1::" type_name with
        | Some logical -> (Some "v1", logical)
        | None -> (None, type_name))

  let schema_document_path type_name =
    let namespace, logical = split_type_name type_name in
    match namespace with
    | Some ns -> ns ^ "/" ^ logical ^ ".json"
    | None -> logical ^ ".json"

  let bundle_namespace type_name =
    match split_type_name type_name with
    | Some "v2", _ -> Some "v2"
    | _ -> None

  let include_in_json_codegen type_name =
    let namespace, logical = split_type_name type_name in
    namespace <> Some "v1" || List.mem logical json_v1_allowlist

  (* Server request/response schemas are named by variant, not
     by type: {Variant}Params.json / {Variant}Response.json at
     the root (so DynamicToolCall's result type v2::
     DynamicToolCallResult lands in DynamicToolCallResponse.json). *)
  let server_params_document variant = variant ^ "Params.json"
  let server_response_document variant = variant ^ "Response.json"

  (* Generic page responses export under their stable_schema
     name; the runtime generic type has no document of its own. *)
  let stable_schema_aliases =
    [
      ("v2::ThreadTurnsListPage", "v2::ThreadTurnsListResponse");
      ("v2::ThreadItemsListPage", "v2::ThreadItemsListResponse");
    ]

  let resolve_stable_schema type_name =
    match List.assoc_opt type_name stable_schema_aliases with
    | Some alias -> alias
    | None -> type_name

  (* Why a type has no committed stable document. *)
  type document_presence =
    | Document_present of string
    | Document_experimental_filtered
    | Document_v1_not_allowlisted
    | Document_ignored_definition
    | Document_missing_unexpected of string

  let document_presence ~experimental type_name =
    if List.mem type_name ignored_definitions then
      Document_ignored_definition
    else
      let resolved = resolve_stable_schema type_name in
      let path = schema_document_path resolved in
      if List.mem path stable_document_paths then Document_present path
      else if experimental <> None then Document_experimental_filtered
      else if not (include_in_json_codegen resolved) then
        Document_v1_not_allowlisted
      else Document_missing_unexpected path

  (* Per-method document references (client direction). *)
  type method_documents = {
    wire : string;
    params_document : document_presence;
    response_document : document_presence;
  }

  let client_method_documents =
    List.map
      (fun (m : M.client_request) ->
        {
          wire = m.wire;
          params_document =
            document_presence ~experimental:m.experimental m.params_type;
          response_document =
            document_presence ~experimental:m.experimental
              m.response_type;
        })
      M.client_requests

  let server_method_documents =
    List.map
      (fun (m : M.server_request) ->
        let params_path = server_params_document m.variant in
        let response_path = server_response_document m.variant in
        {
          wire = m.wire;
          params_document =
            (if List.mem params_path stable_document_paths then
               Document_present params_path
             else Document_missing_unexpected params_path);
          response_document =
            (if List.mem response_path stable_document_paths then
               Document_present response_path
             else Document_missing_unexpected response_path);
        })
      M.server_requests

  let notification_documents =
    List.map
      (fun (n : M.server_notification) ->
        ( n.wire,
          document_presence ~experimental:n.experimental n.payload_type ))
      M.server_notifications

  (* Reference-surface validation: no unexpected missing
     documents in any direction. *)
  let unexpected_missing_documents =
    let collect docs =
      List.concat_map
        (fun d ->
          List.filter_map
            (fun presence ->
              match presence with
              | Document_missing_unexpected path -> Some (d.wire, path)
              | _ -> None)
            [ d.params_document; d.response_document ])
        docs
    in
    collect client_method_documents @ collect server_method_documents
    @ List.filter_map
        (fun (wire, presence) ->
          match presence with
          | Document_missing_unexpected path -> Some (wire, path)
          | _ -> None)
        notification_documents

  let presence_counts docs =
    let count pred =
      List.length
        (List.filter
           (fun d -> pred d.params_document || pred d.response_document)
           docs)
    in
    ( count (function Document_present _ -> true | _ -> false),
      count (function
        | Document_experimental_filtered -> true
        | _ -> false),
      count (function Document_v1_not_allowlisted -> true | _ -> false),
      count (function
        | Document_ignored_definition -> true
        | _ -> false) )

  (* Bundle $ref validation (export.rs): refs are
     #/definitions/{name} or #/definitions/v2/{name}; the flat
     v2 bundle rewrites the v2 prefix away and must then have no
     namespaced refs and no missing definitions. *)
  let rec collect_refs json acc =
    match json with
    | J.Object fields ->
        let acc =
          match J.find "$ref" json with
          | Some (J.String reference) -> reference :: acc
          | _ -> acc
        in
        List.fold_left (fun acc (_, v) -> collect_refs v acc) acc fields
    | J.Array items -> List.fold_left (fun acc v -> collect_refs v acc) acc items
    | _ -> acc

  let ref_definition_name reference =
    match strip_prefix "#/definitions/" reference with
    | Some rest -> (
        match split_on_char '/' rest with
        | name :: _ -> Some name
        | [] -> None)
    | None -> None

  let missing_definitions ~bundle =
    let definitions =
      match J.find "definitions" bundle with
      | Some (J.Object fields) -> List.map fst fields
      | _ -> []
    in
    collect_refs bundle []
    |> List.filter_map ref_definition_name
    |> List.filter (fun name -> not (List.mem name definitions))
    |> List.sort_uniq String.compare

  let missing_definitions_error ~label missing =
    Printf.sprintf "%s schema missing definitions: %s" label
      (String.concat ", " missing)

  let first_namespaced_ref bundle =
    List.find_opt
      (fun reference -> starts_with "#/definitions/v2/" reference)
      (collect_refs bundle [])

  let namespaced_ref_error ~label reference =
    Printf.sprintf
      "%s schema still references namespaced definitions; found %s" label
      reference

  let rewrite_ref_prefix reference =
    match strip_prefix "#/definitions/v2/" reference with
    | Some rest -> "#/definitions/" ^ rest
    | None -> reference

  (* Definition collision: identical re-insertion is fine;
     differing schemas under one name error with both titles. *)
  let definition_collision_decision ~location ~name ~existing_title
      ~new_title ~identical =
    if identical then Ok ()
    else
      Error
        (Printf.sprintf
           "schema definition collision in %s: %s (existing title: %s, \
            new title: %s); use #[schemars(rename = \"...\")] to rename \
            one of the conflicting schema definitions"
           location name
           (match existing_title with Some t -> t | None -> "<untitled>")
           (match new_title with Some t -> t | None -> "<untitled>"))

  (* Special schema fixups in write_json_schema. *)
  type schema_fixup =
    | Fixup_strip_v1_client_variants
    | Fixup_strip_excluded_notifications
    | Fixup_add_emitted_at_ms
    | Fixup_dynamic_tool_one_of
    | Fixup_codex_error_info_open_ended
    | Fixup_numbered_collision_overrides
    | Fixup_annotate

  let schema_fixups_for file_stem =
    (match file_stem with
     | "ClientRequest" -> [ Fixup_strip_v1_client_variants ]
     | "ServerNotification" ->
         [ Fixup_strip_excluded_notifications; Fixup_add_emitted_at_ms ]
     | "DynamicToolCallResponse" -> [ Fixup_dynamic_tool_one_of ]
     | _ -> [])
    @ [
        Fixup_codex_error_info_open_ended;
        Fixup_numbered_collision_overrides;
        Fixup_annotate;
      ]

  (* emittedAtMs stays optional for older-server compatibility. *)
  let emitted_at_ms_property =
    J.Object
      [
        ( "description",
          J.String
            "Unix timestamp (in milliseconds) when app-server emitted \
             this notification." );
        ("format", J.String "int64");
        ("type", J.String "integer");
      ]

  let dynamic_tool_call_one_of =
    J.Array
      [
        J.Object [ ("required", J.Array [ J.String "contentItems" ]) ];
        J.Object [ ("required", J.Array [ J.String "structuredContent" ]) ];
        J.Object [ ("required", J.Array [ J.String "errorMessage" ]) ];
      ]

  (* CodexErrorInfo stays open-ended: oneOf becomes anyOf plus a
     string|object arm. *)
  let codex_error_info_open_arm =
    J.Object
      [ ("type", J.Array [ J.String "string"; J.String "object" ]) ]

  (* Precomputed exports: stable/experimental zstd archives of
     {typescript, json_schema, internal_json_schema} path->body
     maps; generate_* writes them out, validating every relative
     path has only Normal components. *)
  let precomputed_stable_archive =
    "schema/precomputed/app-server-exports-stable.json.zst"

  let precomputed_experimental_archive =
    "schema/precomputed/app-server-exports-experimental.json.zst"

  let validated_relative_path path =
    if path = "" then
      Error (Printf.sprintf "invalid precomputed export path: %s" path)
    else
      let components = split_on_char '/' path in
      if
        List.exists
          (fun c -> c = "" || c = "." || c = "..")
          components
      then
        Error (Printf.sprintf "invalid precomputed export path: %s" path)
      else Ok path

  let precomputed_load_contexts =
    [
      "decompress precomputed app-server protocol exports";
      "decode precomputed app-server protocol exports";
    ]

  (* CLI landing (cli/src/main.rs generate commands): ts, json,
     and internal-json-schema are separate subcommands; the
     experimental flag selects the experimental export set. *)
  type generate_command =
    | Generate_ts
    | Generate_json_schema
    | Generate_internal_json_schema

  let generate_command_archive ~experimental_api = function
    | Generate_internal_json_schema -> precomputed_stable_archive
    | Generate_ts | Generate_json_schema ->
        if experimental_api then precomputed_experimental_archive
        else precomputed_stable_archive

  (* Non-test builds derive JsonSchema/TS through noop macros:
     schema generation is a test/release-tooling surface, never
     a runtime cost. *)
  let schema_derives_noop_in_release = true
end

(* ================================================================= *)
(* Session_live: thread/turn live-session wiring                     *)
(* ================================================================= *)

module Session_live = struct
  let connection_rpc_drain_timeout_seconds = 30
  let message_board_client_name = "codex_message_board"

  (* deserialize_client_request: obsolete-field rejection first,
     then the tagged-enum decode; errors are invalid_request
     "Invalid request: {err}". *)
  let deserialize_error err =
    R.invalid_request (Printf.sprintf "Invalid request: %s" err)

  (* reject_removed_permission_profile: thread/start, resume,
     fork and turn/start with a permissionProfile key are
     invalid_params, checked before typed decode. *)
  let permission_profile_methods =
    [ "thread/start"; "thread/resume"; "thread/fork"; "turn/start" ]

  let reject_removed_permission_profile ~method_ ~params =
    if
      List.mem method_ permission_profile_methods
      &&
      match params with
      | Some json -> J.find "permissionProfile" json <> None
      | None -> false
    then
      Some
        (R.invalid_params
           (Printf.sprintf
              "`permissionProfile` is no longer supported for `%s`; use \
               `permissions` with a named profile id instead"
              method_))
    else None

  (* ConnectionSessionState: initialized is a OnceLock; a second
     initialize fails to set.  Defaults before initialize:
     experimental_api=false, no opt-outs, no client name/version,
     attestation off, default MCP extensions. *)
  type session_state = {
    origin : Transport_host.connection_origin;
    initialized : bool;
    experimental_api : bool;
    opted_out : string list;
    client_name : string option;
    client_version : string option;
    request_attestation : bool;
    broadcasts_open : bool;
    disconnect_cancelled : bool;
    rpc_gate_closed : bool;
  }

  let new_session origin =
    {
      origin;
      initialized = false;
      experimental_api = false;
      opted_out = [];
      client_name = None;
      client_version = None;
      request_attestation = false;
      broadcasts_open = false;
      disconnect_cancelled = false;
      rpc_gate_closed = false;
    }

  type initialize_decision =
    | Initialize_accepted
    | Initialize_already_initialized

  let initialize_decision session =
    if session.initialized then Initialize_already_initialized
    else Initialize_accepted

  (* activate(): only after the session commits; publishes the
     delivery policy to the router (OnceLock -- a second publish
     yields no activation).  Broadcasts open later, after the
     initialize reply / startup messages are queued. *)
  let activate_decision ~initialized ~policy_already_published =
    initialized && not policy_already_published

  (* finish_json_initialize order: startup config warnings to
     the joining connection, remote-control status notification,
     catalog connection_initialized, connection_initialized
     (outgoing, workspace routing, thread processor), then open
     broadcasts.  The in-process path opens broadcasts before
     connection_initialized, then sends config warnings to all. *)
  type finish_initialize_step =
    | Finish_send_config_warnings_targeted
    | Finish_send_remote_control_status
    | Finish_catalog_connection_initialized
    | Finish_connection_initialized
    | Finish_open_broadcasts
    | Finish_send_config_warnings_all

  let finish_json_initialize_plan =
    [
      Finish_send_config_warnings_targeted;
      Finish_send_remote_control_status;
      Finish_catalog_connection_initialized;
      Finish_connection_initialized;
      Finish_open_broadcasts;
    ]

  let finish_in_process_initialize_plan =
    [
      Finish_open_broadcasts;
      Finish_connection_initialized;
      Finish_send_config_warnings_all;
    ]

  let connection_initialized_steps =
    [
      "outgoing.connection_initialized";
      "account_processor.notify_workspace_routing_to_connection";
      "thread_processor.connection_initialized";
    ]

  (* process_request: request context registered before handling;
     Initialize is handled pre-dispatch, everything else goes
     through dispatch_initialized_client_request; any error is
     sent back as a JSON-RPC error to the same connection id. *)
  type request_route =
    | Route_initialize
    | Route_dispatch_initialized
    | Route_send_error

  let request_route ~decode_ok ~is_initialize =
    if not decode_ok then Route_send_error
    else if is_initialize then Route_initialize
    else Route_dispatch_initialized

  (* Notifications (JSON and typed) are log-only. *)
  let notification_decision = `Log_only
  let notification_log = "<- notification"
  let typed_notification_log = "<- typed notification"

  (* dispatch gates, in order: Not initialized, experimental
     capability, track_initialized_request, turn admission,
     event-stream/search pre-registration, serialization queue
     or spawn. *)
  let not_initialized_error = R.invalid_request "Not initialized"

  let experimental_gate_error reason =
    R.invalid_request (R.experimental_required_message reason)

  (* Turn-admission classes.  Runtime-change methods admit
     without recheck; turn-work methods admit and recheck after
     serialization queueing (a drain that began while queued
     rejects with server_draining_error). *)
  let admission_no_recheck_variants =
    [
      "ThreadStart";
      "ThreadFork";
      "ThreadResume";
      "ThreadRevert";
      "ThreadSettingsUpdate";
      "ThreadEnvironmentAttach";
      "TurnSettingsUpdate";
      "ThreadDelete";
      "ThreadArchive";
    ]

  let admission_recheck_variants =
    [
      "ThreadSample";
      "ThreadGuardianReview";
      "TurnStart";
      "TurnSteer";
      "ReviewStart";
      "ThreadCompactStart";
      "ThreadShellCommand";
      "ThreadQueueStart";
      "ThreadRealtimeStart";
    ]

  type admission_class =
    | Admission_none
    | Admission_no_recheck
    | Admission_recheck

  let admission_class_of_variant variant =
    if List.mem variant admission_recheck_variants then Admission_recheck
    else if List.mem variant admission_no_recheck_variants then
      Admission_no_recheck
    else Admission_none

  (* ---- turn_admission.rs ---- *)

  type turn_admission_state = {
    closed : bool;
    paused : bool;
    active : int;
  }

  let default_turn_admission = { closed = false; paused = false; active = 0 }

  let pause_timeout_seconds = 10

  (* pause(): closed or already paused rejects; otherwise marks
     paused and waits up to 10s for active to reach 0. *)
  type pause_decision =
    | Pause_reject_already
    | Pause_wait_for_zero
    | Pause_timeout_reject
    | Pause_unavailable_reject
    | Pause_acquired

  let pause_decision state ~wait_result =
    if state.closed || state.paused then Pause_reject_already
    else
      match wait_result with
      | `Pending -> Pause_wait_for_zero
      | `Timeout -> Pause_timeout_reject
      | `Channel_closed -> Pause_unavailable_reject
      | `Zero -> Pause_acquired

  let pause_reject_error =
    R.invalid_request "Runtime changes are already paused"

  let pause_timeout_error =
    R.invalid_request "Work is still starting; retry the workspace switch"

  let pause_unavailable_error =
    R.invalid_request "Turn admission is unavailable"

  let paused_admit_error =
    R.invalid_request
      "Workspace change in progress; retry when it completes"

  (* admit(): closed = draining error, paused = workspace-change
     error, else active+1 under the same lock begin_drain takes. *)
  let admit_decision state =
    if state.closed then Error (R.server_draining_error ())
    else if state.paused then Error paused_admit_error
    else Ok { state with active = state.active + 1 }

  let begin_drain state = { state with closed = true }

  (* Permit drop decrements; pause drop unpauses and wakes
     waiters unless closed. *)
  let permit_drop state = { state with active = state.active - 1 }

  let pause_drop state =
    ({ state with paused = false }, not state.closed)

  (* ---- connection_rpc_gate.rs ---- *)

  type rpc_gate_state = {
    accepting : bool;
    tasks_closed : bool;
    auth_current : bool option;
    inflight : int;
  }

  let new_rpc_gate =
    {
      accepting = true;
      tasks_closed = false;
      auth_current = None;
      inflight = 0;
    }

  let rpc_gate_is_closed gate =
    gate.tasks_closed
    || (match gate.auth_current with Some false -> true | _ -> false)

  (* run(): the token is taken under the accepting lock before
     the handler body is polled; a closed gate drops the future
     unpolled.  close() stops new runs but lets started handlers
     finish; shutdown() also waits for them. *)
  type gate_run_decision = Gate_run_handler | Gate_drop_unpolled

  let gate_run_decision gate =
    if (not gate.accepting) || rpc_gate_is_closed gate then
      Gate_drop_unpolled
    else Gate_run_handler

  let gate_close gate =
    { gate with accepting = false; tasks_closed = true }

  (* ---- request_serialization.rs ---- *)

  let queued_requests_gauge = "app.requests.queued"

  type queue_key =
    | Key_global of string
    | Key_thread of string
    | Key_thread_path of string
    | Key_command_exec of int * string
    | Key_process of int * string
    | Key_fuzzy_session of string
    | Key_fs_watch of int * string
    | Key_mcp_oauth of string

  type queue_access = Access_exclusive | Access_shared_read

  (* from_scope: GlobalSharedRead shares the Global key with
     SharedRead access; command-exec/process/fs-watch keys are
     per-connection; thread/fuzzy/mcp-oauth keys are global. *)
  let queue_key_of_scope ~connection_id scope =
    match scope with
    | Codec_gen.Scope_none -> None
    | Codec_gen.Scope_global name ->
        Some (Key_global name, Access_exclusive)
    | Codec_gen.Scope_global_shared_read name ->
        Some (Key_global name, Access_shared_read)
    | Codec_gen.Scope_thread thread_id ->
        Some (Key_thread thread_id, Access_exclusive)
    | Codec_gen.Scope_thread_path path ->
        Some (Key_thread_path path, Access_exclusive)
    | Codec_gen.Scope_command_exec_process process_id ->
        Some (Key_command_exec (connection_id, process_id), Access_exclusive)
    | Codec_gen.Scope_process handle ->
        Some (Key_process (connection_id, handle), Access_exclusive)
    | Codec_gen.Scope_fuzzy_session session_id ->
        Some (Key_fuzzy_session session_id, Access_exclusive)
    | Codec_gen.Scope_fs_watch watch_id ->
        Some (Key_fs_watch (connection_id, watch_id), Access_exclusive)
    | Codec_gen.Scope_mcp_oauth server_name ->
        Some (Key_mcp_oauth server_name, Access_exclusive)

  (* Drain batching: an exclusive head runs alone; a shared-read
     head takes the whole consecutive shared-read prefix, and
     later shared reads join while reads run -- but never jump
     a queued exclusive.  Empty queue removes the key; the first
     enqueue for a key spawns its drain task. *)
  let drain_batch accesses =
    match accesses with
    | [] -> []
    | Access_exclusive :: _ -> [ Access_exclusive ]
    | Access_shared_read :: _ ->
        let rec take acc = function
          | Access_shared_read :: rest -> take (Access_shared_read :: acc) rest
          | _ -> List.rev acc
        in
        take [] accesses

  let enqueue_spawns_drain ~key_exists = not key_exists

  (* discard_closed: queued requests whose gate closed are
     retained-out, notifying the drain when a queue shrank. *)
  let discard_closed_decision ~gate_closed_list =
    let kept = List.filter (fun closed -> not closed) gate_closed_list in
    (kept, List.length kept <> List.length gate_closed_list)

  (* Background work enqueues with no gate (always runs). *)
  let background_request_has_gate = false

  (* ---- connection_closed order ---- *)

  type connection_closed_step =
    | Closed_cancel_disconnect
    | Closed_stop_replays
    | Closed_close_rpc_gate
    | Closed_gateway_connection_closed
    | Closed_discard_serialization_queues
    | Closed_disconnect_user_verification
    | Closed_clear_mcp_event_streams
    | Closed_drain_rpc_gate_30s
    | Closed_outgoing_connection_closed
    | Closed_fs_connection_closed
    | Closed_command_exec_connection_closed
    | Closed_process_exec_connection_closed
    | Closed_thread_connection_closed

  let connection_closed_plan =
    [
      Closed_cancel_disconnect;
      Closed_stop_replays;
      Closed_close_rpc_gate;
      Closed_gateway_connection_closed;
      Closed_discard_serialization_queues;
      Closed_disconnect_user_verification;
      Closed_clear_mcp_event_streams;
      Closed_drain_rpc_gate_30s;
      Closed_outgoing_connection_closed;
      Closed_fs_connection_closed;
      Closed_command_exec_connection_closed;
      Closed_process_exec_connection_closed;
      Closed_thread_connection_closed;
    ]

  let rpc_drain_timeout_warn ~connection_id =
    Printf.sprintf
      "timed out waiting for connection RPCs to drain \
       (connection_id=%d timeout_seconds=%d)"
      connection_id connection_rpc_drain_timeout_seconds

  (* Host-loop ConnectionClosed handling order: remove session
     (unknown = skip), cancel disconnect, close rpc gate, send
     outbound Closed, spawn cleanup task; outbound-router
     failure breaks the loop; stdio close in single-client mode
     cancels remote enrollment and breaks. *)
  type host_close_decision =
    | Host_close_unknown_skip
    | Host_close_cleanup
    | Host_close_break_outbound_router
    | Host_close_break_stdio

  let host_close_decision ~known ~outbound_closed_ok ~single_client
      ~origin =
    if not known then Host_close_unknown_skip
    else if not outbound_closed_ok then Host_close_break_outbound_router
    else if single_client && origin = Transport_host.Origin_stdio then
      Host_close_break_stdio
    else Host_close_cleanup

  (* Incoming message routing in the host loop: unknown
     connection drops with a warning; closed rpc gate drops
     silently; request/response/notification/error dispatch. *)
  type incoming_route =
    | Incoming_drop_unknown of string
    | Incoming_drop_gate_closed
    | Incoming_request
    | Incoming_response
    | Incoming_notification
    | Incoming_error

  let incoming_route ~known ~gate_closed ~connection_id message =
    if not known then
      Incoming_drop_unknown
        (Printf.sprintf "dropping message from unknown connection: %d"
           connection_id)
    else if gate_closed then Incoming_drop_gate_closed
    else
      match message with
      | R.Request _ -> Incoming_request
      | R.Response _ -> Incoming_response
      | R.Notification _ -> Incoming_notification
      | R.Error_message _ -> Incoming_error

  (* thread_created subscribers: every initialized connection
     except the message-board client; attachment spawns off-loop;
     lagged broadcast skips resync, closed stops listening. *)
  let thread_created_subscribers connections =
    List.filter_map
      (fun (connection_id, client_name) ->
        match client_name with
        | Some name when name <> message_board_client_name ->
            Some connection_id
        | _ -> None)
      connections

  let thread_created_lagged_warn =
    "thread_created receiver lagged; skipping resync"

  (* Startup warnings arm: only once some connection initialized. *)
  let startup_warnings_arm_enabled sessions =
    List.exists (fun s -> s.initialized) sessions

  (* Remote-control status changes broadcast only on change. *)
  let remote_control_status_broadcast ~previous ~current =
    previous <> current

  (* restore_daemon_threads: admit per thread, first admission
     failure breaks the loop; resume with exclude_turns=true and
     no client identity; failures warn with the error code. *)
  type restore_step =
    | Restore_admit
    | Restore_resume_exclude_turns
    | Restore_warn_failure of int
    | Restore_break_admission

  let restore_plan ~thread_ids ~admission_ok =
    if not admission_ok then [ Restore_break_admission ]
    else
      List.concat_map
        (fun _ -> [ Restore_admit; Restore_resume_exclude_turns ])
        thread_ids

  let restore_failure_warn code =
    Printf.sprintf "failed to restore saved daemon thread (code=%d)" code

  (* daemon_recovery_snapshot / drain / shutdown delegations. *)
  let drain_background_steps =
    [
      "models_refresh_worker.shutdown";
      "turn_cost_worker.shutdown";
      "thread_processor.drain_background_tasks";
    ]

  let clear_runtime_references_steps =
    [
      "account_processor.clear_external_auth";
      "apps_processor.shutdown";
      "models_refresh_worker.shutdown";
      "skills_watcher.shutdown";
    ]

  (* Outgoing sender surface used by the session layer:
     responses/errors from the peer resolve pending server
     requests by (connection, request id); notifications target
     subscribed connections or broadcast. *)
  type outgoing_envelope =
    | Envelope_to_connection of int
    | Envelope_broadcast

  let envelope_audience = function
    | Envelope_to_connection _ -> Host_root.Audience_targeted
    | Envelope_broadcast -> Host_root.Audience_broadcast

  (* Thread search: disconnect cancels the search token but the
     search future is still awaited for its result. *)
  let thread_search_disconnect_decision = `Cancel_token_then_await

  (* handle_initialized_client_request: Initialize reaching it
     panics upstream (handled pre-dispatch). *)
  let initialize_in_dispatch_is_panic = true

  (* Error codes (error_code.rs) as the session layer sees them. *)
  let error_codes =
    [
      ("invalid_request", R.invalid_request_error_code);
      ("method_not_found", R.method_not_found_error_code);
      ("invalid_params", R.invalid_params_error_code);
      ("internal_error", R.internal_error_code);
      ("overloaded", R.overloaded_error_code);
    ]

  let input_too_large_error_code = R.input_too_large_error_code

  (* Coverage summary for COVERAGE.md / selftest wiring. *)
  let coverage_counts =
    ( Codec_gen.join_report.client_rows,
      Codec_gen.join_report.server_rows,
      Codec_gen.join_report.notification_rows,
      List.length Schema_ref.stable_document_paths,
      List.length Schema_ref.unexpected_missing_documents )
end
