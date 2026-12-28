(* Semantic round 21 (T8 appserver): COVERAGE long tail item by item --
   the live body (app-server lib.rs run_main_with_transport_options
   startup/shutdown/outbound-router/processor-loop decisions and the
   sqlite fresh-start recovery), the in-process runtime host
   (in_process.rs guaranteed-delivery classification, sender/handle
   error shapes, start handshake, runtime select-loop routing and
   shutdown drain), and the thread_processor remainder
   (thread_resume_inner permit/target/history/config/response
   decisions and thread_fork_inner guard order, boundary, restore
   and response decisions).
   Every item is an executable pure fold / decision function / ordered
   plan: nothing spawns a process or thread, opens a socket, dials
   remote/cloud, reads a secret file, or runs a login/dialogue flow
   (12h hard rule to 2026-12-24 07:36 CST); live execution and
   differential execution stay deferred past the hard rule.  All 1:1
   first, masking later (user rule): upstream embedded constants /
   endpoints / env names in scope are copied verbatim into code
   below; no credential value exists in this surface, so none is
   registered.

   Upstream (openai/codex 52baeae):
   - Live         app-server/src/lib.rs (run_main,
                    run_main_with_transport_options, ShutdownState,
                    config/project/exec-policy warnings, sqlite
                    recovery, analytics transport mapping)
   - In_process   app-server/src/in_process.rs
                    (server_notification_requires_delivery,
                    InProcessClientSender/Handle, start,
                    run_outbound_router, start_uninitialized)
   - Thread_resume app-server/src/request_processors/
                    thread_processor.rs thread_resume_inner +
                    thread_lifecycle.rs thread_closing_for_resume
   - Thread_fork  app-server/src/request_processors/
                    thread_processor.rs thread_fork_inner

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry) for wire values and error constructors;
   Codex_appserver_thread_daemon_remote string helpers.  ococ has no app-server live host,
   in-process runtime, or thread resume/fork processor, so those
   bodies are new writes over the reused wire/error shapes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let trim = H.trim
let starts_with = H.starts_with
let ends_with = H.ends_with
let contains_sub = H.contains_sub
let clamp = H.clamp
let dedupe_preserve = H.dedupe_preserve
let split_on_char = String.split_on_char
let lowercase = String.lowercase_ascii

let opt_or fallback = function None -> fallback | Some x -> x
let is_some = function Some _ -> true | None -> false

(* Wire-value sanity over the reused shapes (ococ ancestry). *)
let wire_string s = J.String (lowercase s)
let error_code_of e = e.R.code

(* ---------------------------------------------------------------- *)
(* Live: app-server/src/lib.rs live body.                          *)
(* ---------------------------------------------------------------- *)

module Live = struct
  let sqlite_recovery_summary = "Codex rebuilt its local database"
  let log_format_env_var = "LOG_FORMAT"
  let otel_service_name = "codex-app-server"
  let test_user_config_file_env_var = "CODEX_APP_SERVER_TEST_USER_CONFIG_FILE"
  let channel_capacity = 128
  let message_board_client_name = "codex_message_board"

  (* Public re-export surface of lib.rs, in declaration order. *)
  let public_reexports =
    [ "delete_agent_message_boards"; "install_agent_message_board";
      "LogoutOutcome"; "StartupConfigArgs"; "logout_cli_account";
      "print_startup_config"; "cli_voice_gateway";
      "AppServerCodeModeHostArgs"; "CodeModeHostTransport";
      "INPUT_TOO_LARGE_ERROR_CODE"; "INVALID_PARAMS_ERROR_CODE";
      "PluginMcpLaunchArgs"; "AppServerTransport";
      "RemoteControlStartupMode"; "app_server_control_socket_path";
      "take_remote_control_disabled_env"; "verified_local_daemon_socket" ]

  let private_modules =
    [ "analytics_utils"; "app_info"; "app_server_tracing"; "attestation";
      "auth_mode"; "bespoke_event_handling"; "code_mode_host";
      "codex_home_metrics"; "command_exec"; "config_layer";
      "plugin_mcp_launch"; "startup_config"; "config_manager";
      "config_manager_service"; "connection_cleanup";
      "connection_rpc_gate"; "daemon_thread_recovery"; "dynamic_tools";
      "effective_plugin_change"; "error_code"; "extensions";
      "external_agent_migration"; "external_auth"; "filters"; "fs_watch";
      "fuzzy_file_search"; "gateway_oauth_notifications"; "image_url";
      "in_process"; "log_write_warning"; "managed_daemon"; "mcp_refresh";
      "message_processor"; "model_catalog"; "models";
      "models_refresh_worker"; "notification_media"; "otel_config";
      "otel_reloader"; "outgoing_message"; "plugin_config_reload";
      "request_processors"; "request_serialization";
      "server_request_error"; "skills_watcher"; "startup_error";
      "startup_warnings"; "thread_image_references"; "thread_sample";
      "thread_state"; "thread_status"; "transport"; "turn_admission";
      "turn_cost_worker"; "turn_metadata"; "user_verification";
      "user_verification_response"; "voice_backend" ]

  (* managed_daemon is #[cfg(unix)] only. *)
  let module_present ~unix name =
    if name = "managed_daemon" then unix else List.mem name private_modules

  type log_format = Log_default | Log_json

  (* LogFormat::from_env_value: trim + ascii-lowercase, only exact
     "json" selects Json; anything else (incl. missing) is Default. *)
  let log_format_of_env_value = function
    | Some value when lowercase (trim value) = "json" -> Log_json
    | _ -> Log_default

  let log_format_name = function Log_default -> "default" | Log_json -> "json"

  (* stderr_span_events = FmtSpan::NEW | FmtSpan::CLOSE (no ENTER/EXIT:
     SQLx enters the caller's span; enter/exit records can block its
     worker on stderr while holding a write transaction). *)
  let stderr_span_events = [ "new"; "close" ]

  type outbound_control_event =
    | Opened of int
    | Closed of int
    | Disconnect_all

  let outbound_control_name = function
    | Opened _ -> "opened"
    | Closed _ -> "closed"
    | Disconnect_all -> "disconnect_all"

  (* Outbound router fold: biased select, control events win over
     outgoing envelopes; Opened inserts (replacing any prior writer
     for the id), Closed removes, DisconnectAll disconnects every
     writer then clears; a closed control channel breaks the loop
     before any queued envelope is routed. *)
  type outbound_router_state = { writers : int list; exited : bool }

  let outbound_router_step state event =
    if state.exited then state
    else
      match event with
      | `Control_closed -> { state with exited = true }
      | `Envelope_closed -> { state with exited = true }
      | `Control (Opened id) ->
          { state with
            writers =
              dedupe_preserve (state.writers @ [ id ]) }
      | `Control (Closed id) ->
          { state with writers = List.filter (fun w -> w <> id) state.writers }
      | `Control Disconnect_all -> { state with writers = [] }
      | `Envelope _ -> state

  let disconnect_all_log count =
    Printf.sprintf
      "disconnecting %d outbound websocket connection(s) for graceful restart"
      count

  let outbound_router_exit_log = "outbound router task exited (channel closed)"

  type shutdown_signal = Forceable | Graceful_only

  (* shutdown_signal: unix ctrl-c and SIGTERM are Forceable, SIGHUP
     is GracefulOnly; windows ctrl-c is Forceable and a detached
     daemon with no console parks forever (pending) so its local
     control path stays active. *)
  let shutdown_signal_of ~platform ~signal =
    match (platform, signal) with
    | "unix", "ctrl_c" -> Some Forceable
    | "unix", "sigterm" -> Some Forceable
    | "unix", "sighup" -> Some Graceful_only
    | "windows", "ctrl_c" -> Some Forceable
    | "windows", "no_console" -> None
    | _ -> None

  type shutdown_state = {
    requested : bool;
    forced : bool;
    last_logged_running_turn_count : int option;
  }

  let shutdown_state_default =
    { requested = false; forced = false; last_logged_running_turn_count = None }

  type shutdown_action = Noop | Finish

  (* ShutdownState::on_signal: first signal begins the turn-admission
     drain, marks requested, resets the last-logged count; a repeat
     signal only forces when Forceable (GracefulOnly repeats are
     ignored entirely).  Returns (state, began_drain, log). *)
  let shutdown_on_signal state signal ~connection_count ~running_turn_count =
    if state.requested then
      ( { state with forced = state.forced || signal = Forceable },
        false,
        None )
    else
      ( { requested = true; forced = false;
          last_logged_running_turn_count = None },
        true,
        Some
          (Printf.sprintf
             "received shutdown signal; entering graceful restart drain \
              (connections=%d, runningAssistantTurns=%d, new client turns \
              rejected)"
             connection_count running_turn_count) )

  (* ShutdownState::update: not requested -> Noop; forced or (no
     running turns and no active admissions) -> Finish with the
     matching log line; otherwise log only when the running count
     changed since the last log, then Noop. *)
  let shutdown_update state ~running_turn_count ~active_admissions
      ~connection_count =
    if not state.requested then (state, Noop, None)
    else if state.forced || (running_turn_count = 0 && active_admissions = 0)
    then
      let log =
        if state.forced then
          Printf.sprintf
            "received second shutdown signal; forcing restart with %d \
             running assistant turn(s) and %d connection(s)"
            running_turn_count connection_count
        else
          Printf.sprintf
            "shutdown signal restart: no assistant turns running; stopping \
             acceptor and disconnecting %d connection(s)"
            connection_count
      in
      (state, Finish, Some log)
    else if state.last_logged_running_turn_count <> Some running_turn_count
    then
      ( { state with last_logged_running_turn_count = Some running_turn_count },
        Noop,
        Some
          (Printf.sprintf
             "shutdown signal restart: waiting for %d running assistant \
              turn(s) and %d admitted request(s) to finish"
             running_turn_count active_admissions) )
    else (state, Noop, None)

  type text_range = { start_line : int; start_col : int; end_line : int; end_col : int }

  type config_warning = {
    summary : string;
    details : string option;
    path : string option;
    range : text_range option;
  }

  (* config_warning_from_error: details is always the error string;
     path/range come only from a downcast ConfigLoadError. *)
  let config_warning_from_error ~summary ~error ~location =
    match location with
    | Some (path, range) ->
        { summary; details = Some error; path = Some path; range = Some range }
    | None -> { summary; details = Some error; path = None; range = None }

  (* exec_policy_warning_location: ParsePolicy with a source location
     yields (location.path, range); ParsePolicy without one yields
     (path, None); every other ExecPolicyError yields (None, None). *)
  let exec_policy_warning_location ~kind ~path ~location =
    match kind with
    | "parse_policy" -> (
        match location with
        | Some (loc_path, range) -> (Some loc_path, Some range)
        | None -> (Some path, None))
    | _ -> (None, None)

  let exec_policy_config_warning ~error ~kind ~path ~location =
    let path, range = exec_policy_warning_location ~kind ~path ~location in
    { summary = "Error parsing rules; custom rules not applied.";
      details = Some error; path; range }

  (* project_config_warning: only Project layers with a disabled
     reason, in low-to-high layer order; empty -> None; otherwise the
     numbered folder/reason listing, details/path/range all None. *)
  let project_config_warning layers =
    let disabled =
      List.filter_map
        (fun (source, folder, reason) ->
          match (source, reason) with
          | "project", Some reason -> Some (folder, reason)
          | _ -> None)
        layers
    in
    match disabled with
    | [] -> None
    | _ ->
        let buf =
          Buffer.create 256
        in
        Buffer.add_string buf
          "Project-local config, hooks, and exec policies are disabled in \
           the following folders until the project is trusted, but skills \
           still load.\n";
        List.iteri
          (fun index (folder, reason) ->
            Buffer.add_string buf
              (Printf.sprintf "    %d. %s\n       %s\n" (index + 1) folder
                 reason))
          disabled;
        Some
          { summary = Buffer.contents buf; details = None; path = None;
            range = None }

  (* run_main is run_main_with_transport_options pinned to Stdio,
     SessionSource::VSCode, default websocket auth and default
     runtime options, with the AppServerExit mapped away. *)
  let run_main_defaults =
    [ ("transport", "stdio"); ("session_source", "vscode");
      ("websocket_auth", "default"); ("runtime_options", "default");
      ("exit_mapped_away", "true") ]

  type app_server_exit = Graceful | Forced

  let app_server_exit_name = function Graceful -> "graceful" | Forced -> "forced"

  type plugin_startup_tasks = Start | Skip

  type runtime_options = {
    log_dir_requested : bool;
    legacy_option_warnings : string list;
    cloud_skills_snapshot : string option;
    code_mode_host_transport : string;
    plugin_startup_tasks : plugin_startup_tasks;
    remote_control_startup_mode : string;
    install_shutdown_signal_handler : bool;
    managed_daemon : bool;
    plugin_mcp_launch_default : bool;
  }

  let runtime_options_default =
    { log_dir_requested = false; legacy_option_warnings = [];
      cloud_skills_snapshot = None; code_mode_host_transport = "local";
      plugin_startup_tasks = Start;
      remote_control_startup_mode = "resolve_persisted";
      install_shutdown_signal_handler = true; managed_daemon = false;
      plugin_mcp_launch_default = true }

  (* Startup step order of run_main_with_transport_options, as an
     ordered plan (each step's failure short-circuits with the
     wording pinned in the functions below). *)
  let startup_plan =
    [ "load_cloud_skills_snapshot_spawn_blocking";
      "windows_registered_core_check"; "compute_managed_daemon";
      "raise_nofile_limit_if_managed_daemon_unix";
      "loader_overrides_with_test_user_config_file";
      "create_transport_outgoing_outbound_channels_128";
      "parse_cli_overrides"; "find_codex_home"; "startup_cwd_best_effort";
      "local_runtime_paths"; "config_manager_new_with_mcp_launch_settings";
      "load_managed_startup_config"; "resolve_config_or_defaults";
      "validate_windows_mxc_requirement"; "validate_auth_config";
      "auth_manager_shared_from_config_no_api_key_env";
      "enable_saved_account_policy_if_chatgpt_account_switching";
      "update_managed_config_loader"; "sync_default_client_residency";
      "macos_allowed_symlinked_codex_home"; "code_mode_session_provider";
      "environment_manager_from_env_or_codex_home"; "build_otel_provider";
      "record_process_start"; "install_sqlite_telemetry";
      "unix_socket_startup_lock"; "init_sqlite_state_db_with_recovery";
      "collect_config_warnings"; "runtime_auth_slot_if_feature";
      "analytics_events_client"; "outgoing_message_sender"; "feedback_new";
      "install_tracing_subscriber"; "remote_control_policy";
      "resolve_installation_id"; "start_statsig";
      "start_transport_acceptor"; "drop_unix_socket_startup_lock";
      "no_transport_guard"; "start_remote_control";
      "persisted_remote_preference_guard"; "spawn_codex_home_metrics";
      "pending_gateway_bundle"; "spawn_otel_reloader";
      "spawn_outbound_router"; "spawn_processor_loop";
      "drop_transport_event_tx"; "await_processor";
      "forced_exit_short_circuit"; "await_outbound_router";
      "cancel_transport_shutdown"; "await_otel_reloader";
      "await_transport_accept_handles"; "finish_statsig";
      "return_graceful" ]

  (* Cloud skills snapshot: loaded once on a blocking thread; a join
     error is io::Error::other, a load error is InvalidInput. *)
  let cloud_skills_snapshot_outcome ~join_error ~load_error =
    match (join_error, load_error) with
    | Some e, _ -> Error ("other", e)
    | None, Some e -> Error ("invalid_input", e)
    | None, None -> Ok "frozen_cloud_skill_provider"

  (* managed_daemon only when the transport is a unix socket AND the
     runtime option asks for it. *)
  let managed_daemon_of ~transport ~option =
    transport = "unix_socket" && option

  let cli_overrides_error e =
    ("invalid_input", Printf.sprintf "error parsing -c overrides: %s" e)

  (* Startup config resolution: an unsupported-untrusted-approval
     error always propagates (even non-strict); any other error
     propagates only under strict_config, otherwise it becomes the
     "Invalid configuration; using defaults." warning, plugin startup
     config flips to Defaults, and default-config load failure is
     InvalidData with its own wording. *)
  type startup_config_outcome =
    | Use_config
    | Propagate_error
    | Use_defaults_with_warning

  let startup_config_outcome ~error_kind ~strict_config =
    match error_kind with
    | None -> Use_config
    | Some "unsupported_untrusted_approval_policy" -> Propagate_error
    | Some _ -> if strict_config then Propagate_error else Use_defaults_with_warning

  let invalid_configuration_summary = "Invalid configuration; using defaults."

  let default_config_load_error e =
    ("invalid_data", Printf.sprintf "error loading default config after config error: %s" e)

  let plugin_startup_config_of = function
    | Use_defaults_with_warning -> "defaults"
    | Use_config | Propagate_error -> "current"

  (* AuthManager is built with enable_codex_api_key_env=false on the
     standalone server; saved-account policy is enabled only when the
     ChatgptAccountSwitching feature is on. *)
  let auth_manager_api_key_env_enabled = false
  let saved_account_policy_enabled ~feature_enabled = feature_enabled

  (* Code-mode host: Local -> no provider; Grpc without the
     CodeModeHost feature is InvalidInput before any dial. *)
  let code_mode_provider ~transport ~feature_enabled =
    match transport with
    | "local" -> Ok None
    | "grpc" ->
        if feature_enabled then Ok (Some "grpc_code_mode_session_provider")
        else
          Error
            ("invalid_input",
             "remote code-mode host requires the code_mode_host feature to \
              be enabled")
    | other -> Error ("invalid_input", other)

  (* Environment manager source: ignore_user_config reads from env,
     otherwise from codex_home; both carry local runtime paths and
     the application-network-policy http factory. *)
  let environment_manager_source ~ignore_user_config =
    if ignore_user_config then "from_env" else "from_codex_home"

  let otel_load_error e =
    ("invalid_data", Printf.sprintf "error loading otel config: %s" e)

  (* The unix-socket startup lock exists only for UnixSocket
     transport and is dropped right after the acceptor starts. *)
  let unix_socket_startup_lock ~transport = transport = "unix_socket"

  let state_db_init_error ~home ~error =
    Printf.sprintf "failed to initialize sqlite state runtime under %s: %s"
      home error

  (* Config-warning collection order: sqlite recovery notice first,
     then exec-policy, then project, then config.startup_warnings in
     order, then the system bwrap warning last. *)
  let config_warning_order =
    [ "sqlite_recovery_notice"; "exec_policy"; "project";
      "config_startup_warnings"; "system_bwrap" ]

  let plain_warning summary =
    { summary; details = None; path = None; range = None }

  (* stderr EnvFilter: a non-empty RUST_LOG wins; else log-dir mode
     adds the log_dir warn target; legacy_cli warn is always present
     in the built-in filters. *)
  let stderr_filter ~rust_log ~log_dir_requested =
    match rust_log with
    | Some filter when filter <> "" -> ("from_env", filter)
    | _ ->
        if log_dir_requested then
          ("builtin", "error,codex_app_server::legacy_cli=warn,codex_app_server::log_dir=warn")
        else ("builtin", "error,codex_app_server::legacy_cli=warn")

  (* Tracing layers are installed with try_init and its result is
     discarded; a diagnostic-logs error only warns. *)
  let tracing_layers =
    [ "stderr_fmt"; "feedback"; "feedback_metadata"; "log_db"; "otel" ]

  let tracing_try_init_result_discarded = true

  let diagnostic_database_unavailable_event = "diagnostic_database_unavailable"
  let diagnostic_database_unavailable_log = "diagnostic database unavailable"

  let nofile_limit_warning = "failed to raise managed app-server file descriptor limit"
  let legacy_cli_target = "codex_app_server::legacy_cli"
  let log_dir_target = "codex_app_server::log_dir"

  (* Config warnings are re-logged at error level: "summary details"
     when details exist, bare summary otherwise. *)
  let config_warning_log_line warning =
    match warning.details with
    | Some details -> Printf.sprintf "%s %s" warning.summary details
    | None -> warning.summary

  (* Remote-control policy: requirements allow_remote_control =
     Some(false) disables; absent or true allows.  An explicit
     EnabledEphemeral request against a disabled policy is
     InvalidInput before installation-id resolution. *)
  type remote_control_policy = Allowed | Disabled_by_requirements

  let remote_control_policy_of allow_remote_control =
    match allow_remote_control with
    | Some false -> Disabled_by_requirements
    | Some true | None -> Allowed

  let remote_control_explicitly_requested mode = mode = "enabled_ephemeral"

  let remote_control_disabled_error =
    ("invalid_input", "remote control is disabled by managed requirements")

  let remote_control_startup_guard ~mode ~policy =
    if remote_control_explicitly_requested mode
       && policy = Disabled_by_requirements
    then Error remote_control_disabled_error
    else Ok ()

  (* Websocket compression is Zstd only with the
     AppServerWebSocketCompression feature, else Plain. *)
  let websocket_compression ~feature_enabled =
    if feature_enabled then "zstd" else "plain"

  (* single_client_mode is exactly Stdio; graceful signal restart
     needs the handler installed AND not single-client. *)
  let single_client_mode transport = transport = "stdio"

  let graceful_signal_restart_enabled ~install_handler ~transport =
    install_handler && not (single_client_mode transport)

  (* Transport acceptor arms.  UnixSocket on Windows with the daemon
     shutdown socket env present grants Managed shutdown access,
     otherwise Disabled.  Off starts nothing. *)
  let transport_acceptor ~transport ~windows ~daemon_shutdown_env =
    match transport with
    | "stdio" -> Some "start_stdio_connection"
    | "unix_socket" ->
        Some
          (if windows && daemon_shutdown_env then
             "start_control_socket_acceptor:managed"
           else "start_control_socket_acceptor:disabled")
    | "websocket" -> Some "start_websocket_acceptor"
    | "off" -> None
    | _ -> None

  (* No-transport guard: with no local acceptor, a non-ResolvePersisted
     mode that did not enable remote control fails; wording depends
     on whether requirements disabled remote control. *)
  let no_transport_error policy =
    ( "invalid_input",
      match policy with
      | Disabled_by_requirements ->
          "no transport configured; remote control disabled by managed \
           requirements"
      | Allowed -> "no transport configured; use --listen or enable remote control" )

  let no_transport_guard ~no_local_transport ~mode ~remote_enabled ~policy =
    if no_local_transport && mode <> "resolve_persisted" && not remote_enabled
    then Error (no_transport_error policy)
    else Ok ()

  (* remote_control_enabled needs Allowed policy AND the explicit
     ephemeral request; ResolvePersisted alone does not enable here. *)
  let remote_control_enabled ~policy ~mode =
    policy = Allowed && remote_control_explicitly_requested mode

  (* Persisted-preference guard: no local transport +
     ResolvePersisted resolves the persisted preference; a resolve
     error warns and counts as disabled; disabled cancels transport
     shutdown, awaits the remote acceptor, then the same
     no-transport error. *)
  let persisted_preference_outcome ~resolve =
    match resolve with
    | Ok enabled -> (enabled, None)
    | Error e ->
        (false, Some (Printf.sprintf "failed to resolve persisted remote control preference: %s" e))

  let persisted_guard_plan =
    [ "resolve_persisted_preference_none_client_name";
      "on_error_warn_and_treat_disabled";
      "if_disabled_cancel_transport_shutdown";
      "await_remote_control_accept_handle"; "return_no_transport_error" ]

  (* codex_home metrics spawn only when otel metrics exist; the
     standalone server measures its local home, embedded/cloud
     runtimes do not. *)
  let spawn_home_metrics ~otel_metrics_present = otel_metrics_present

  (* Pending gateway bundle: only when gateway_enrolled and applying
     the config server fails; then the EMA policy changes stream is
     handed to the otel reloader. *)
  let pending_gateway ~gateway_enrolled ~ensure_applied_ok =
    gateway_enrolled && not ensure_applied_ok

  (* Processor-loop select arms in source order (tokio select is
     not biased here; guards noted). *)
  let processor_loop_arms =
    [ "snapshot_if_requested_and_no_admissions_and_not_finished";
      "shutdown_signal_if_graceful_enabled_and_not_forced";
      "running_turn_count_changed_if_requested";
      "active_admissions_changed_if_requested"; "transport_event";
      "startup_warnings_if_any_initialized";
      "connection_cleanup_reap_next";
      "thread_listener_join_next_if_nonempty";
      "remote_control_status_changed";
      "thread_created_if_listening_and_not_ready_to_exit" ]

  (* Each loop iteration samples active admissions BEFORE running
     turn count: a submission can publish a running turn before
     releasing its permit and shutdown must observe it. *)
  let shutdown_sampling_order = [ "active_admissions"; "running_turn_count" ]

  (* Ready-to-exit handling: abort recovery task; finished means the
     daemon snapshot finished or shutdown is forced; only then trace
     + cancel transport shutdown; managed+forced breaks immediately
     as forced_shutdown_requested; DisconnectAll is sent once;
     finished breaks as shutdown_requested. *)
  type ready_to_exit = {
    abort_recovery : bool;
    trace_reason : string option;
    cancel_transport : bool;
    break_reason : string option;
    send_disconnect_all : bool;
  }

  let ready_to_exit_decision ~snapshot_finished ~forced ~managed_daemon
      ~clients_disconnected =
    let finished = snapshot_finished || forced in
    { abort_recovery = true;
      trace_reason =
        (if finished then
           Some (if forced then "forced_shutdown_requested" else "shutdown_requested")
         else None);
      cancel_transport = finished;
      break_reason =
        (if managed_daemon && forced then Some "forced_shutdown_requested"
         else if finished then Some "shutdown_requested"
         else None);
      send_disconnect_all = not clients_disconnected }

  (* Snapshot arm guard: requested, zero active admissions, not yet
     finished; the snapshot itself runs on a spawned task guarded by
     AbortOnDrop so force signals stay responsive while saving. *)
  let snapshot_arm_enabled ~requested ~active_admissions ~snapshot_finished =
    requested && active_admissions = 0 && not snapshot_finished

  let snapshot_initial_finished ~managed_daemon = not managed_daemon

  let daemon_snapshot_warnings =
    [ "failed to consume daemon recovery snapshot: {err}";
      "failed to save threads during daemon shutdown: {err}" ]

  (* Shutdown-signal arm: the future is re-armed before the result
     is inspected; a listen error warns and continues the loop. *)
  let shutdown_signal_listen_warning =
    "failed to listen for shutdown signal during graceful restart drain: {err}"

  let watcher_closed_warnings =
    [ "running-turn watcher closed during graceful restart drain";
      "turn admission watcher closed during graceful restart drain" ]

  (* Transport events while ready_to_exit: everything except
     DaemonShutdown is dropped, and a late ConnectionOpened has its
     disconnect token cancelled before continuing. *)
  let transport_event_during_exit ~ready_to_exit ~event =
    if ready_to_exit && event <> "daemon_shutdown" then
      if event = "connection_opened" then "cancel_disconnect_and_drop"
      else "drop"
    else "handle"

  (* DaemonShutdown is fed to on_signal as Forceable. *)
  let daemon_shutdown_signal = Forceable

  (* ConnectionOpened: session + outbound state are built, the
     Opened control event must be queued before the session is
     inserted; a closed outbound router breaks the loop. *)
  let connection_opened_plan =
    [ "build_session_with_auth"; "build_outbound_state";
      "send_outbound_opened"; "on_send_error_break_outbound_router_closed";
      "insert_connection" ]

  (* ConnectionClosed: unknown id continues; otherwise cancel the
     session disconnect, close the rpc gate, queue outbound Closed,
     spawn connection cleanup, and only then check outbound_closed;
     single-client stdio close cancels remote enrollment before RPC
     drain and breaks as stdio_connection_closed. *)
  let connection_closed_plan =
    [ "remove_session_or_continue"; "cancel_session_disconnect";
      "close_rpc_gate"; "send_outbound_closed";
      "spawn_connection_cleanup"; "if_outbound_closed_break";
      "if_single_client_stdio_cancel_remote_and_break" ]

  let connection_closed_exit_reason ~single_client ~stdio_closed
      ~outbound_closed =
    if not outbound_closed then Some "outbound_router_closed"
    else if single_client && stdio_closed then Some "stdio_connection_closed"
    else None

  (* IncomingMessage: unknown connection warns and drops; a closed
     rpc gate drops silently; Request may yield an initialize
     activation finished with the current remote-control status. *)
  let incoming_message_decision ~known_connection ~gate_closed ~kind =
    if not known_connection then "warn_drop_unknown_connection"
    else if gate_closed then "drop_silent"
    else
      match kind with
      | "request" -> "process_request_then_finish_json_initialize_if_activation"
      | "response" -> "process_response"
      | "notification" -> "process_notification"
      | "error" -> "process_error"
      | _ -> "drop_silent"

  let unknown_connection_warning id =
    Printf.sprintf "dropping message from unknown connection: %s" id

  (* Startup warnings are forwarded only once at least one
     connection session is initialized. *)
  let startup_warnings_forwardable initialized_flags =
    List.exists (fun x -> x) initialized_flags

  (* Remote-control status changes: a closed watcher continues; an
     unchanged status continues; a changed status is broadcast as
     RemoteControlStatusChanged to all connections. *)
  let remote_status_decision ~watcher_closed ~changed =
    if watcher_closed then "continue"
    else if not changed then "continue"
    else "broadcast_remote_control_status_changed"

  (* Thread-created fan-out: subscribers are connections whose
     client name is known and is not the message board (the board
     only injects mail; subscribing it keeps idle children loaded);
     attachment runs on the listener JoinSet so snapshot-lock waits
     keep force shutdown responsive; Lagged warns and skips resync,
     Closed stops listening. *)
  let thread_created_subscribers connections =
    List.filter_map
      (fun (id, client_name) ->
        match client_name with
        | Some name when name <> message_board_client_name -> Some id
        | _ -> None)
      connections

  let thread_created_lagged_warning =
    "thread_created receiver lagged; skipping resync"

  let thread_listener_join_warning = "thread listener attachment failed: {err}"

  (* Processor-loop exit cleanup: trace the exit reason unless
     transport shutdown already cancelled; abort recovery; drop the
     snapshot and listener tasks; graceful exit joins
     connection_closed for every connection, drains cleanup tasks,
     drains background tasks, shuts down threads; forced exit only
     aborts cleanup tasks. *)
  let processor_exit_plan ~forced =
    [ "trace_mcp_oauth_shutdown_unless_cancelled"; "abort_recovery_task";
      "drop_snapshot"; "drop_thread_listener_tasks" ]
    @ (if forced then [ "abort_connection_cleanup_tasks" ]
       else
         [ "join_connection_closed_all"; "drain_connection_cleanup_tasks";
           "drain_background_tasks"; "shutdown_threads" ])
    @ [ "log_processor_task_exited" ]

  let processor_exit ~managed_daemon ~forced =
    if managed_daemon && forced then Forced else Graceful

  let processor_exit_log_fields =
    [ "exit_reason"; "remaining_connection_count"; "shutdown_forced";
      "processor task exited" ]

  (* After the processor: a Forced processor result returns Forced
     immediately, skipping outbound/otel/transport joins and statsig
     finish; otherwise join outbound, cancel transport shutdown,
     drop the otel shutdown guard, join otel reloader and every
     transport accept handle, finish statsig, return Graceful. *)
  let post_processor_plan ~processor_exit =
    match processor_exit with
    | Forced -> [ "return_forced_immediately" ]
    | Graceful ->
        [ "await_outbound_router"; "cancel_transport_shutdown";
          "drop_otel_shutdown_guard"; "await_otel_reloader";
          "await_transport_accept_handles"; "finish_statsig";
          "return_graceful" ]

  (* Sqlite fresh-start recovery loop: try_init; on error the damaged
     path comes from the corruption error or falls back to the state
     db path; non-corruption errors that are not a blocking file
     propagate; each path is backed up at most once (a repeat adds
     the after-moving context); backup failure wraps the original
     error with the move-failure context. *)
  type sqlite_recovery_decision =
    | Init_ok
    | Propagate_original
    | Propagate_after_backup_context
    | Backup_and_retry

  let sqlite_recovery_decision ~is_corruption ~home_is_blocking_file
      ~already_attempted =
    if (not is_corruption) && not home_is_blocking_file then Propagate_original
    else if already_attempted then Propagate_after_backup_context
    else Backup_and_retry

  let sqlite_after_backup_context =
    "failed to initialize sqlite state runtime after moving damaged database \
     file into a backup folder"

  let sqlite_damaged_warning path =
    Printf.sprintf
      "Codex local database at %s appears damaged. Moving it into a backup \
       folder so the app server can rebuild it from saved data."
      path

  let sqlite_moved_warning ~original ~backup =
    Printf.sprintf "Moved damaged Codex local database file %s to %s" original
      backup

  let sqlite_backup_failure_context backup_err =
    Printf.sprintf
      "failed to move damaged sqlite state database files into a backup \
       folder: %s"
      backup_err

  (* A later database can fail after a successful backup: every
     backup folder is folded into the final error as "Backed up X"
     context, in backup order. *)
  let sqlite_final_error_contexts backups =
    List.map (fun backup -> Printf.sprintf "Backed up %s" backup) backups

  (* Recovered databases are deduped by backup folder (first backup
     per folder wins); backups without a parent folder are skipped. *)
  let recovered_databases backups =
    let rec go seen acc = function
      | [] -> List.rev acc
      | (original, _backup, folder) :: rest -> (
          match folder with
          | Some folder when not (List.mem folder seen) ->
              go (folder :: seen) ((original, folder) :: acc) rest
          | _ -> go seen acc rest)
    in
    go [] [] backups

  (* sqlite_recovery_notice: empty -> None; details join per-database
     "Database path/Backup folder" blocks with a blank line under
     the rebuilt-databases preamble. *)
  let sqlite_recovery_notice recovered =
    match recovered with
    | [] -> None
    | _ ->
        let blocks =
          List.map
            (fun (database_path, backup_folder) ->
              Printf.sprintf "Database path: %s\nBackup folder: %s"
                database_path backup_folder)
            recovered
        in
        Some
          { summary = sqlite_recovery_summary;
            details =
              Some
                (Printf.sprintf
                   "Damaged local databases were rebuilt. Saved \
                    conversations remain in rollout files and can restore \
                    the thread list and history. Some database-only \
                    metadata may be unavailable. The original database \
                    files were preserved at the backup locations below.\n\n%s"
                   (String.concat "\n\n" blocks));
            path = None; range = None }

  (* emit_state_db_backup_warning always warns via tracing and also
     writes to stderr directly when no tracing dispatcher is set. *)
  let emit_backup_warning_channels ~dispatcher_set =
    if dispatcher_set then [ "tracing_warn" ]
    else [ "tracing_warn"; "stderr_writer" ]

  (* sqlite_home_is_blocking_file: the database path's parent exists
     and is a regular file. *)
  let sqlite_home_is_blocking_file ~parent_exists ~parent_is_file =
    parent_exists && parent_is_file

  (* Debug-only test user config: env value must be non-empty, the
     path must be absolute (else InvalidInput), and it replaces
     loader_overrides.user_config_path; release builds ignore it. *)
  let test_user_config_file ~debug_assertions ~env_value =
    if not debug_assertions then None
    else
      match env_value with
      | Some value when value <> "" -> Some value
      | _ -> None

  let loader_overrides_test_config ~debug_assertions ~path ~is_absolute
      ~absolute_error =
    if not debug_assertions then Ok None
    else
      match path with
      | None -> Ok None
      | Some path ->
          if is_absolute then Ok (Some path)
          else
            Error
              ("invalid_input",
               Printf.sprintf "invalid test user config path: %s"
                 (opt_or "" absolute_error))

  let test_user_config_warning =
    "using debug-only app-server test user config file"

  (* analytics_rpc_transport: Stdio stays Stdio; UnixSocket,
     WebSocket and Off all report Websocket. *)
  let analytics_rpc_transport = function
    | "stdio" -> "stdio"
    | "unix_socket" | "websocket" | "off" -> "websocket"
    | other -> other

  (* MessageProcessorArgs wiring differences between the standalone
     server and the in-process host (see In_process). *)
  let standalone_processor_args =
    [ ("cloud_skill_provider", "snapshot_or_none");
      ("log_db", "some"); ("state_db", "some");
      ("rpc_transport", "analytics_rpc_transport");
      ("remote_control_handle", "some");
      ("plugin_startup_tasks", "start_maps_to_plugin_startup_config");
      ("code_mode_session_provider", "local_none_or_grpc") ]

  let daemon_settings_file ~managed_daemon ~codex_home =
    if managed_daemon then
      Some (codex_home ^ "/app-server-daemon/settings.json")
    else None

  let daemon_recovery_file_name = "daemon_recovery_file_path(codex_home)"
end

(* ---------------------------------------------------------------- *)
(* In_process: app-server/src/in_process.rs.                       *)
(* ---------------------------------------------------------------- *)

module In_process = struct
  let in_process_connection_id = 0
  let shutdown_timeout_secs = 5
  (* Covers both bounded runtime drains plus the analytics client's
     25-second best-effort flush. *)
  let shutdown_ack_timeout_secs = 35
  let analytics_flush_budget_secs = 25
  let default_channel_capacity = Live.channel_capacity
  let mcp_input_slots = 2

  let lifecycle_plan =
    [ "construct_in_process_start_args"; "start_initialize_handshake";
      "request_notify_next_event"; "shutdown" ]

  let transport_model =
    [ "typed_client_request_in"; "jsonrpc_result_envelope_out";
      "bounded_in_memory_channels"; "no_process_boundary" ]

  (* Backpressure contract: command submission try_send can return
     WouldBlock; event fanout may drop notifications under
     saturation; server requests are never silently abandoned --
     unqueueable ones are failed back with overload/internal errors. *)
  let backpressure_contract =
    [ ("command_submission", "try_send_would_block");
      ("event_fanout", "may_drop_notifications");
      ("server_requests", "fail_back_never_abandon") ]

  (* server_notification_requires_delivery, layer 1: both built-in
     clients (codex_exec, codex-tui) keep MCP tool-call item
     boundaries (ItemStarted/ItemCompleted with McpToolCall payload)
     because turn summaries omit tool results. *)
  let builtin_clients = [ "codex_exec"; "codex-tui" ]

  let mcp_item_boundary_requires_delivery ~client_name ~notification
      ~item_payload =
    List.mem client_name builtin_clients
    && (notification = "item_started" || notification = "item_completed")
    && item_payload = Some "mcp_tool_call"

  (* Layer 2: codex_exec additionally requires goal updated/cleared,
     turn started, token usage, non-retry errors, and entered-review
     item completions (goal-turn accounting + review setup failures). *)
  let exec_extra_required =
    [ "thread_goal_updated"; "thread_goal_cleared"; "turn_started";
      "thread_token_usage_updated"; "error_will_retry_false";
      "item_completed_entered_review_mode" ]

  let exec_requires_delivery ~client_name ~notification ~will_retry
      ~item_payload =
    client_name = "codex_exec"
    && (List.mem notification
          [ "thread_goal_updated"; "thread_goal_cleared"; "turn_started";
            "thread_token_usage_updated" ]
        || (notification = "error" && will_retry = Some false)
        || (notification = "item_completed"
            && item_payload = Some "entered_review_mode"))

  (* Layer 3 (every client): process output/exit, sample text delta,
     turn completed, queue/settings/attachment changes, external
     agent import completion, and async-delivery agent messages. *)
  let always_required =
    [ "process_output_delta"; "process_exited"; "thread_sample_text_delta";
      "turn_completed"; "thread_queue_changed"; "thread_settings_updated";
      "thread_attachment_updated"; "external_agent_config_import_completed";
      "item_completed_agent_message_async" ]

  let requires_delivery ~client_name ~notification ~will_retry ~item_payload
      ~agent_delivery =
    mcp_item_boundary_requires_delivery ~client_name ~notification
      ~item_payload
    || exec_requires_delivery ~client_name ~notification ~will_retry
         ~item_payload
    || List.mem notification
         [ "process_output_delta"; "process_exited";
           "thread_sample_text_delta"; "turn_completed";
           "thread_queue_changed"; "thread_settings_updated";
           "thread_attachment_updated";
           "external_agent_config_import_completed" ]
    || (notification = "item_completed"
        && item_payload = Some "agent_message"
        && agent_delivery = Some "async")

  (* InProcessStartArgs fields in declaration order. *)
  let start_args_fields =
    [ "arg0_paths"; "config"; "cli_overrides"; "loader_overrides";
      "strict_config"; "cloud_config_bundle"; "embedded_network_policy";
      "thread_config_loader"; "feedback"; "log_db"; "state_db";
      "environment_manager"; "config_warnings"; "session_source";
      "enable_codex_api_key_env"; "initialize"; "channel_capacity" ]

  (* channel_capacity is clamped to at least 1 for every queue. *)
  let channel_capacity_of requested = max 1 requested

  type client_message =
    | Request
    | Notification_with_ack
    | Notification_fire_and_forget
    | Server_request_response
    | Server_request_error
    | Shutdown

  let client_message_name = function
    | Request -> "request"
    | Notification_with_ack -> "notification_processed_tx_some"
    | Notification_fire_and_forget -> "notification_processed_tx_none"
    | Server_request_response -> "server_request_response"
    | Server_request_error -> "server_request_error"
    | Shutdown -> "shutdown"

  type processor_command = Processor_request | Processor_notification

  (* ThreadPermissionsReader::read: a dead/never-set thread manager
     is BrokenPipe with the closed wording; a missing thread is
     NotFound carrying the core error; workspace roots are snapshot
     roots chained with profile roots, deduped by URI string,
     first occurrence wins. *)
  let permissions_reader_closed =
    ("broken_pipe", "in-process app-server runtime is closed")

  let permissions_read_outcome ~manager_alive ~thread_found ~thread_error =
    if not manager_alive then Error permissions_reader_closed
    else if not thread_found then Error ("not_found", opt_or "" thread_error)
    else Ok "thread_permissions"

  let permissions_workspace_roots ~snapshot_roots ~profile_roots =
    dedupe_preserve (snapshot_roots @ profile_roots)

  (* Sender::request: oneshot response + a cancellation token whose
     drop guard cancels if the caller drops the future; a closed
     response channel is BrokenPipe with the channel wording. *)
  let request_response_closed_error err =
    ( "broken_pipe",
      Printf.sprintf "in-process request response channel closed: %s" err )

  let request_plan =
    [ "create_oneshot"; "create_cancellation_token_drop_guard";
      "try_send_request"; "await_response_oneshot" ]

  (* try_send_client_message error mapping, shared by request,
     notify, respond and fail: Full -> WouldBlock queue-full,
     Closed -> BrokenPipe runtime-closed. *)
  let try_send_outcome = function
    | "ok" -> Ok ()
    | "full" ->
        Error ("would_block", "in-process app-server client queue is full")
    | "closed" -> Error permissions_reader_closed
    | other -> Error ("other", other)

  (* Handle delegates request/notify/respond/fail to the sender;
     next_event is a plain recv (None at runtime exit); sender()
     clones the sender.  Duplicate in-flight request ids produce an
     INVALID_REQUEST response and ambiguous routing (caller duty). *)
  let handle_delegates =
    [ "request"; "notify"; "respond_to_server_request";
      "fail_server_request"; "thread_permissions_reader"; "sender" ]

  (* Handle::shutdown: drop the event receiver FIRST (nobody can
     drain it; unblocks notification delivery before waiting for
     client-queue space), send Shutdown, wait up to
     SHUTDOWN_ACK_TIMEOUT for the ack, then up to SHUTDOWN_TIMEOUT
     for the runtime task before aborting it; always Ok. *)
  let handle_shutdown_plan =
    [ "drop_event_rx"; "send_shutdown"; "await_ack_35s_best_effort";
      "await_runtime_5s"; "abort_runtime_on_timeout"; "return_ok" ]

  let handle_shutdown_waits ~send_ok =
    if send_ok then [ shutdown_ack_timeout_secs; shutdown_timeout_secs ]
    else [ shutdown_timeout_secs ]

  (* start: exec-policy warning is appended before anything else;
     initialize is cloned, start_uninitialized is boxed (Windows
     stack), initialize goes out as request id Integer(0); an
     initialize error shuts the client down and returns InvalidData
     "in-process initialize failed: {message}"; initialized is sent
     with a processed ack, whose channel closure is BrokenPipe and
     also shuts the client down. *)
  let start_plan =
    [ "append_exec_policy_warning_if_any"; "clone_initialize";
      "box_start_uninitialized"; "request_initialize_id_integer_0";
      "on_initialize_error_shutdown_and_invalid_data";
      "send_initialized_with_processed_ack";
      "on_initialized_error_shutdown_and_propagate"; "return_handle" ]

  let initialize_request_id = 0

  let initialize_failed_error message =
    ("invalid_data", Printf.sprintf "in-process initialize failed: %s" message)

  let initialized_ack_closed_error err =
    ( "broken_pipe",
      Printf.sprintf
        "in-process initialized acknowledgment channel closed: %s" err )

  (* run_outbound_router: biased select, shutdown wins over queued
     envelopes; a closed outgoing channel also breaks. *)
  let outbound_router_biased = true

  let outbound_router_step ~shutdown_signalled ~envelope =
    if shutdown_signalled then "break"
    else
      match envelope with
      | None -> "break"
      | Some _ -> "route_outgoing_envelope"

  (* start_uninitialized wiring: config manager inherits the config's
     feature policy into loader overrides and the embedded network
     policy; startup_cwd is None for projectless configs; bootstrap
     configure may rewrite config and yields the auth manager;
     statsig surface follows session source (Cli/Exec/AppServer)
     with default analytics always enabled here. *)
  let statsig_surface_of_session_source = function
    | "cli" -> "cli"
    | "exec" -> "exec"
    | _ -> "app_server"

  let startup_cwd_of ~projectless ~cwd =
    if projectless then None else Some cwd

  let start_uninitialized_plan =
    [ "config_manager_new_feature_policy_embedded_network";
      "startup_cwd_unless_projectless"; "bootstrap_configure_auth";
      "clamp_channel_capacity"; "resolve_installation_id";
      "runtime_auth_slot_if_feature"; "start_statsig_by_session_source";
      "create_client_and_event_channels"; "spawn_runtime_task";
      "return_handle" ]

  (* Runtime task channels, all at the clamped capacity: outgoing,
     process-reply (a client can wait on process/kill while nobody
     polls next_event), writer, processor. *)
  let runtime_channels =
    [ "outgoing"; "process_reply"; "writer"; "processor"; "client"; "event" ]

  let process_reply_sender_wired = true

  (* log_db failure reporter: set on the log db when present, and a
     pre-existing write failure notifies immediately. *)
  let log_db_wiring ~log_db_present ~has_write_failure =
    if not log_db_present then []
    else
      [ "set_failure_reporter" ]
      @ (if has_write_failure then [ "notify_failure" ] else [])

  (* The single outbound connection is pre-registered under
     IN_PROCESS_CONNECTION_ID with no disconnect sender; the session
     origin is InProcess. *)
  let outbound_preregistered =
    [ (in_process_connection_id, "in_process_origin_no_disconnect_sender") ]

  (* Processor task: MessageProcessor with cloud_skill_provider
     None, code_mode_session_provider None, rpc_transport InProcess,
     remote_control_handle None, plugin_startup_tasks
     Some(Current); the thread-manager weak ref is published via
     get_or_init for the permissions reader. *)
  let in_process_processor_args =
    [ ("cloud_skill_provider", "none");
      ("code_mode_session_provider", "none");
      ("rpc_transport", "in_process"); ("remote_control_handle", "none");
      ("plugin_startup_tasks", "some_current");
      ("thread_manager_published", "get_or_init_weak") ]

  (* Processor loop arms: command, startup warnings (only once the
     session is initialized), thread-created (listener attach with
     [0] when initialized, [] otherwise; Lagged warns/skips, Closed
     stops listening).  A closed command channel breaks. *)
  let processor_loop_arms =
    [ "processor_command"; "startup_warnings_if_initialized";
      "thread_created_if_listening" ]

  let thread_created_connection_ids ~initialized =
    if initialized then [ in_process_connection_id ] else []

  (* Processor exit order: clear runtime references, cancel active
     login, connection_closed(0), clear all thread listeners, drain
     background tasks, shutdown threads. *)
  let processor_exit_plan =
    [ "clear_runtime_references"; "cancel_active_login";
      "connection_closed_0"; "clear_all_thread_listeners";
      "drain_background_tasks"; "shutdown_threads" ]

  (* Runtime select arms: client message, pending-event permit
     (only while a guaranteed event waits), queued outgoing message
     (process replies always polled; writer queue only while no
     pending event, so ordinary replies/events stay queued until
     the guaranteed event fits). *)
  let runtime_loop_arms =
    [ "client_message"; "event_permit_if_pending_event";
      "process_reply_or_writer_if_no_pending_event" ]

  (* Client Request routing: duplicate pending id is answered
     invalid_request "duplicate request id: {id:?}" and not
     forwarded; a full processor queue removes the pending entry
     and answers OVERLOADED "in-process app-server request queue is
     full"; a closed processor queue answers internal_error
     "...request processor is closed" and breaks the runtime loop. *)
  let duplicate_request_id_error id =
    R.invalid_request (Printf.sprintf "duplicate request id: %s" id)

  let request_queue_full_error =
    { R.code = R.overloaded_error_code;
      message = "in-process app-server request queue is full"; data = None }

  let request_processor_closed_error =
    R.internal_error "in-process app-server request processor is closed"

  type client_request_outcome =
    | Forwarded
    | Duplicate_id
    | Queue_full_overloaded
    | Processor_closed_break

  let client_request_outcome ~duplicate ~processor_send =
    if duplicate then Duplicate_id
    else
      match processor_send with
      | "ok" -> Forwarded
      | "full" -> Queue_full_overloaded
      | _ -> Processor_closed_break

  (* Client Notification routing: full drops with a warning (the
     processed ack, if any, is dropped with it); closed breaks. *)
  let client_notification_outcome = function
    | "ok" -> "forwarded"
    | "full" -> "warn_drop_queue_full"
    | _ -> "break"

  let notification_drop_warning =
    "dropping in-process client notification (queue full)"

  (* Server-request response/error go straight to the outgoing
     sender's notify_client_response / notify_client_error. *)
  let server_request_reply_route = function
    | "response" -> "notify_client_response"
    | "error" -> "notify_client_error"
    | _ -> "ignore"

  (* Shutdown message records the ack sender and breaks; a closed
     client channel breaks without an ack. *)
  let shutdown_message_outcome = function
    | "shutdown" -> "record_ack_and_break"
    | "closed" -> "break_no_ack"
    | _ -> "continue"

  (* Pending guaranteed event: reserve a permit, send, then fire the
     write-complete ack; a closed event channel breaks. *)
  let pending_event_plan =
    [ "reserve_event_permit"; "send_event"; "fire_write_complete" ]

  (* Process replies are connection-scoped envelopes; a Broadcast
     reply is unreachable. *)
  let process_reply_envelope = function
    | "to_connection" -> "queued_outgoing_message"
    | "broadcast" -> "unreachable_replies_are_connection_scoped"
    | "closed" -> "none_break"
    | _ -> "none_break"

  (* Outgoing Response/Error: matched pending ids get the result
     (serialization failure becomes internal_error "failed to
     serialize response: {err}") or the error; unmatched ones warn
     and drop. *)
  let serialize_response_error err =
    R.internal_error (Printf.sprintf "failed to serialize response: %s" err)

  let unmatched_response_warning = "dropping unmatched in-process response"
  let unmatched_error_warning = "dropping unmatched in-process error response"

  let outgoing_reply_outcome ~matched = if matched then "deliver" else "warn_drop"

  (* Outgoing server Request: try_send to the event queue; Full
     fails it back OVERLOADED "in-process server request queue is
     full", Closed fails it back internal_error "...consumer is
     closed", both via notify_client_error with the original id. *)
  let server_request_queue_full_error =
    { R.code = R.overloaded_error_code;
      message = "in-process server request queue is full"; data = None }

  let server_request_consumer_closed_error =
    R.internal_error "in-process server request consumer is closed"

  let server_request_send_outcome = function
    | "ok" -> "event_queued"
    | "full" -> "fail_back_overloaded"
    | _ -> "fail_back_internal_closed"

  (* McpToolCallProgress is shed first: when remaining event
     capacity is at most MCP_INPUT_SLOTS (2) it is dropped before
     the guaranteed-delivery check, preserving slots for input. *)
  let mcp_progress_shed ~notification ~event_capacity =
    notification = "mcp_tool_call_progress" && event_capacity <= mcp_input_slots

  (* Guaranteed notifications park as pending_event (with their
     write-complete ack) instead of try_send; ordinary ones
     try_send, Full warns/drops, Closed breaks.  The write-complete
     ack fires after handling in every non-parked path. *)
  type notification_route = Shed | Park_pending | Try_send | Drop_full | Break_closed

  let notification_route ~client_name ~notification ~will_retry ~item_payload
      ~agent_delivery ~event_capacity ~send_result =
    if mcp_progress_shed ~notification ~event_capacity then Shed
    else if
      requires_delivery ~client_name ~notification ~will_retry ~item_payload
        ~agent_delivery
    then Park_pending
    else
      match send_result with
      | "ok" -> Try_send
      | "full" -> Drop_full
      | _ -> Break_closed

  let notification_queue_full_warning =
    "dropping in-process server notification (queue full)"

  (* Runtime shutdown drain order: trace oauth shutdown
     ("in_process"), drop pending event + writer/process-reply
     receivers + processor sender, cancel all outgoing requests
     with internal_error shutting-down, drop the outgoing sender
     (detached work may retain clones, so channel closure alone
     cannot stop the router), fail every pending request with the
     same internal error, join processor 5s then abort, signal
     outbound shutdown, join outbound 5s then abort, flush
     analytics, finish statsig, fire the shutdown ack last. *)
  let runtime_shutdown_plan =
    [ "trace_mcp_oauth_shutdown_in_process"; "drop_pending_event";
      "drop_writer_rx"; "drop_process_reply_rx"; "drop_processor_tx";
      "cancel_all_requests_shutting_down"; "drop_outgoing_sender";
      "fail_pending_requests_shutting_down";
      "join_processor_5s_then_abort"; "signal_outbound_shutdown";
      "join_outbound_5s_then_abort"; "flush_analytics"; "finish_statsig";
      "fire_shutdown_ack" ]

  let shutting_down_error =
    R.internal_error "in-process app-server runtime is shutting down"

  let oauth_shutdown_reason = "in_process"
end

(* ---------------------------------------------------------------- *)
(* Thread_resume: thread_resume_inner remainder.                   *)
(* ---------------------------------------------------------------- *)

module Thread_resume = struct
  (* thread_closing_for_resume (thread_lifecycle.rs). *)
  let thread_closing_for_resume thread_id =
    R.invalid_request
      (Printf.sprintf
         "thread %s is closing; retry thread/resume after the thread is \
          closed"
         thread_id)

  let permissions_sandbox_conflict =
    R.invalid_request "`permissions` cannot be combined with `sandbox`"

  (* Guard order at the head of thread_resume_inner: a parseable
     thread id that is closing fails first; sandbox+permissions
     conflict second; only then permit acquisition. *)
  let resume_head_guards =
    [ "closing_thread_check_if_id_parses"; "sandbox_permissions_conflict";
      "redact_resume_payloads_flag"; "exclusive_flag";
      "acquire_or_reuse_held_permit" ]

  type resume_target = Client | Daemon_recovery

  type running_resume_result = Handled | Not_running | Needs_exclusive

  (* Client target probes the running thread first: Handled awaits
     the completion (the listener may need this permit to finish;
     a stopped listener discarding the command maps to
     thread_closing_for_resume) and breaks; NotRunning carries the
     stored thread onward; NeedsExclusive retries with an exclusive
     permit (Continue). *)
  let client_probe_outcome = function
    | Handled -> "await_completion_then_break"
    | Not_running -> "carry_stored_thread"
    | Needs_exclusive -> "continue_retry_exclusive"

  (* DaemonRecovery target parses the id (invalid_request "invalid
     thread id: {err}"), rechecks under the same permit including
     after config loading, and breaks if the thread is already
     loaded (applying the saved snapshot when present). *)
  let invalid_thread_id_error err =
    R.invalid_request (Printf.sprintf "invalid thread id: %s" err)

  let daemon_recovery_outcome ~id_parses ~already_loaded ~has_saved =
    if not id_parses then "invalid_thread_id"
    else if already_loaded then
      if has_saved then "apply_saved_and_break" else "break_already_loaded"
    else "proceed_cold_resume"

  (* History source selection: explicit history wins; otherwise the
     stored thread from the running probe or a fresh store read.
     A shared permit whose source cannot share retries exclusive --
     checked both before and after loading history. *)
  let history_source ~explicit_history ~probe_stored =
    if explicit_history then "explicit_history"
    else if probe_stored then "probe_stored_thread"
    else "store_read"

  let shared_permit_retry ~permit_shared ~source_can_share =
    permit_shared && not source_can_share

  (* Resumed-history gates, in order: shared-permit shareability,
     goal-resume guard + pending-shutdown drain wait (core can
     remove the old runtime before its listener forwards
     ShutdownComplete), closing recheck, paginated detection. *)
  let resumed_history_gates =
    [ "shared_permit_shareability"; "goal_resume_guard";
      "pending_shutdown_drain_wait"; "closing_recheck";
      "paginated_thread_id_detect" ]

  (* Parent-owned V2 children resume through their owner, not caller
     configuration: DaemonRecovery breaks; the client path attaches
     to the resolved child with only history-paging preferences;
     NotRunning is the unloaded-sub-agent invalid_request;
     NeedsExclusive retries. *)
  let v2_child_attach_params =
    [ "thread_id_child"; "exclude_turns"; "initial_turns_page";
      "history_paging_only" ]

  let v2_child_outcome ~target ~result =
    match (target, result) with
    | Daemon_recovery, _ -> "break"
    | Client, Handled -> "await_completion_then_break"
    | Client, Not_running -> "unloaded_sub_agent_error"
    | Client, Needs_exclusive -> "continue_retry_exclusive"

  let unloaded_sub_agent_error =
    R.invalid_request
      "cannot resume an unloaded multi-agent v2 sub-agent through its \
       parent; resume the parent first, or use thread/read to inspect it"

  let v2_child_resume_failure =
    "failed to resume a multi-agent v2 child through its parent"

  (* Workspace-root restoration: only snapshots explicitly owned by
     this thread restore cwd/roots (copied/referenced history may
     carry another thread's settings); a retained owned snapshot is
     authoritative and missing roots never resurrect an older
     selection; retargeting happens before validation so an explicit
     cwd can replace a foreign-OS startup cwd; validation may
     normalize distinct saved paths to one root (dedupe after). *)
  let workspace_restore_plan =
    [ "owned_snapshot_settings_only"; "saved_cwd_and_roots_or_startup_meta";
      "resolve_request_cwd"; "replace_path_and_deduplicate";
      "validate_roots"; "dedupe_after_normalization" ]

  let workspace_root_restore_error ~root ~error =
    R.invalid_request
      (Printf.sprintf
         "cannot restore workspace root `%s` on this host: %s. Pass \
          `runtimeWorkspaceRoots` with valid local paths or an empty list."
         root error)

  (* Approval policy from cli overrides: only when typesafe
     overrides lack one; a decode failure is invalid_params (not
     invalid_request) naming the override. *)
  let approval_policy_override_error err =
    R.invalid_params
      (Printf.sprintf "invalid `approval_policy` config override: %s" err)

  let approval_policy_source ~typesafe_present ~cli_override_present =
    if typesafe_present then "typesafe"
    else if cli_override_present then "cli_override_decode"
    else "persisted_or_default"

  (* Persisted model-settings restore gates: service tier restores
     unless overridden, summary unless model_reasoning_summary is
     overridden, personality likewise; reasoning effort is cleared
     when there is no explicit model override. *)
  let restore_gates ~has_override ~explicit_model_override =
    [ ("service_tier", not (has_override "service_tier"));
      ("model_reasoning_summary", not (has_override "model_reasoning_summary"));
      ("personality", not (has_override "personality"));
      ("clear_reasoning_effort", not explicit_model_override) ]

  (* Persisted settings exist only for Resumed history; New,
     Cleared and Forked restore nothing. *)
  let persisted_settings_present = function
    | "resumed" -> true
    | "new" | "cleared" | "forked" -> false
    | _ -> false

  (* Prepared-config reuse: a retry's prepared config is reused only
     when its ResumeConfigState still equals the current state;
     otherwise config loads with both locks released (loading can
     call back into Desktop) and the thread/history are rechecked
     after a possible archive, delete, or aliased resume. *)
  let prepared_config_reuse ~prepared_present ~state_equal =
    prepared_present && state_equal

  let config_load_plan =
    [ "release_both_locks"; "load_config"; "map_config_load_error";
      "recheck_thread_and_history"; "continue_if_changed" ]

  (* NewThread success, DaemonRecovery arm: observe lifecycle
     without a client subscription, invoke idle work before arming
     subscriber-based unloading, apply saved snapshot, break. *)
  let daemon_recovery_success_plan =
    [ "observe_lifecycle_no_subscription"; "invoke_idle_work";
      "arm_subscriber_unloading_after"; "apply_saved_if_any"; "break" ]

  (* Client success order: set app-server client info (failure
     breaks with its error), legacy instruction sources, rollout
     path required (missing is internal_error "rollout path missing
     for thread {id}"), paginated projection persist, materialized
     turns, listener attach, status, config snapshot, history head
     (paginated only), sandbox + active permission profile, initial
     turns page, token-usage turn id, payload redaction, response,
     then restored-usage notification AFTER the response. *)
  let client_success_plan =
    [ "set_app_server_client_info"; "legacy_instruction_sources";
      "require_rollout_path"; "paginated_persist_projection";
      "materialize_turns_if_paginated_include_turns"; "attach_listener";
      "thread_status"; "config_snapshot"; "history_head_if_paginated";
      "sandbox_and_permission_profile"; "initial_turns_page";
      "token_usage_turn_id"; "redact_payloads_if_flagged"; "send_response";
      "send_restored_token_usage_after_response" ]

  let rollout_path_missing_error thread_id =
    R.internal_error
      (Printf.sprintf "rollout path missing for thread %s" thread_id)

  (* Paginated resume persists after reopening the live writer:
     paginated JSONL is canonical but its SQLite projection can lag
     after a previous write failure. *)
  let paginated_persist_reason =
    "sqlite_projection_can_lag_after_write_failure"

  (* excludeTurns is the cheap resume path: token-usage attribution
     still happens for paginated resume, but history is not rebuilt
     only to attribute a replayed usage update. *)
  let token_usage_turn_id_present ~include_turns ~paginated_resume =
    include_turns || paginated_resume

  (* Redaction applies to both the thread turns and the initial
     turns page when redact_resume_payloads is set. *)
  let redaction_targets ~redact =
    if redact then [ "thread_turns"; "initial_turns_page" ] else []

  (* Core resume error mapping: InvalidRequest details pass through
     as invalid_request with the same message; everything else is
     internal_error "error resuming thread: {err}". *)
  let resume_core_error ~details_kind ~message =
    match details_kind with
    | "invalid_request" -> R.invalid_request message
    | _ -> R.internal_error (Printf.sprintf "error resuming thread: %s" message)

  let include_turns_of ~exclude_turns = not exclude_turns
end

(* ---------------------------------------------------------------- *)
(* Thread_fork: thread_fork_inner remainder.                       *)
(* ---------------------------------------------------------------- *)

module Thread_fork = struct
  (* Guard order, part 1 (before params destructure completes):
     disable-prediction-mcp requires prediction mode; prediction
     mode rejects config overrides; prediction mode requires
     ephemeral.  has_config_overrides counts use_search_mcp and the
     other override fields. *)
  let fork_head_guards =
    [ "disable_prediction_mcp_requires_prediction_mode";
      "prediction_mode_rejects_config_overrides";
      "prediction_mode_requires_ephemeral" ]

  let disable_prediction_mcp_error =
    R.invalid_request
      "`experimentalDisablePredictionMcp` requires \
       `experimentalPredictionMode: true`"

  let prediction_overrides_error =
    R.invalid_request
      "`experimentalPredictionMode` cannot be combined with configuration \
       overrides"

  let prediction_ephemeral_error =
    R.invalid_request "`experimentalPredictionMode` requires `ephemeral: true`"

  (* Guard order, part 2: attachToSource conflicts, attached-store
     support, sandbox/permissions conflict, prediction shape
     (thread id without path or turn cutoff). *)
  let fork_attach_guards =
    [ "attach_conflicts_ephemeral_or_defer_goal";
      "attached_requires_state_db_and_local_store";
      "sandbox_permissions_conflict"; "prediction_id_shape" ]

  let attach_conflict_error =
    R.invalid_request
      "attachToSource cannot be combined with ephemeral or \
       deferGoalContinuation"

  let attached_unsupported_operation = "attached threads"

  let prediction_shape_error =
    R.invalid_request
      "`experimentalPredictionMode` requires a thread id without a path or \
       turn cutoff"

  (* Prediction inheritance: ThreadNotFound details become the
     loaded-parent invalid_request; other failures are
     internal_error "failed to inherit parent state: {err}".
     Inherited state preparation runs boxed, off the handler stack;
     runtime retention does not change the inherited prompt or
     cache key. *)
  let prediction_parent_error =
    R.invalid_request "`experimentalPredictionMode` requires a loaded parent"

  let inherit_parent_error ~details_kind ~message =
    match details_kind with
    | "thread_not_found" -> prediction_parent_error
    | _ ->
        R.internal_error
          (Printf.sprintf "failed to inherit parent state: %s" message)

  (* thread_unload_delay_secs cli override: must be a non-negative
     integer (u64), and now+delay must not overflow Instant. *)
  let unload_delay_error ~value_kind ~overflows =
    match value_kind with
    | "non_negative_integer" ->
        if overflows then
          Some
            (R.invalid_request "`thread_unload_delay_secs` is too large")
        else None
    | _ ->
        Some
          (R.invalid_request
             "`thread_unload_delay_secs` must be a non-negative integer")

  (* Disabling prediction MCP maps its error to invalid_request
     verbatim. *)
  let disable_prediction_mcp_apply_error message = R.invalid_request message

  (* Guard order, part 3 (after source load): attach requires a
     paginated parent; before/last turn ids are mutually exclusive;
     deferGoalContinuation conflicts with ephemeral; ephemeral
     paginated fork requires excludeTurns. *)
  let fork_source_guards =
    [ "attach_requires_paginated_parent"; "before_last_mutually_exclusive";
      "defer_goal_conflicts_ephemeral";
      "ephemeral_paginated_requires_exclude_turns" ]

  let attach_paginated_error =
    R.invalid_request "attachToSource requires a paginated parent"

  let before_last_error =
    R.invalid_request "`beforeTurnId` cannot be combined with `lastTurnId`"

  let defer_goal_ephemeral_error =
    R.invalid_request "`deferGoalContinuation` cannot be combined with `ephemeral`"

  let ephemeral_paginated_error =
    R.invalid_request "ephemeral paginated thread/fork requires `excludeTurns: true`"

  (* Paginated fork boundary from (last, before): Latest when both
     absent; both present is unreachable after the guard. *)
  type fork_boundary = Latest | Last_turn of string | Before_turn of string

  let fork_boundary_of ~last_turn_id ~before_turn_id =
    match (last_turn_id, before_turn_id) with
    | Some id, None -> Last_turn id
    | None, Some id -> Before_turn id
    | None, None -> Latest
    | Some _, Some _ -> Latest (* unreachable: guard rejects *)

  let fork_boundary_unreachable = "fork boundaries are mutually exclusive"

  (* Prepared paginated fork error mapping: InvalidRequest passes
     through, ThreadNotFound is the no-rollout invalid_request,
     Unsupported is method_not_found "paginated_threads is not
     supported yet", the rest internal_error prepare wording. *)
  let prepared_fork_error ~kind ~message ~thread_id =
    match kind with
    | "invalid_request" -> R.invalid_request message
    | "thread_not_found" ->
        R.invalid_request
          (Printf.sprintf "no rollout found for thread id %s" thread_id)
    | "unsupported" -> R.method_not_found "paginated_threads is not supported yet"
    | _ ->
        R.internal_error
          (Printf.sprintf "failed to prepare paginated fork: %s" message)

  let source_history_missing_error source_thread_id =
    Printf.sprintf "thread %s did not include persisted history"
      source_thread_id

  (* Windows sandbox mode persistence: on Windows, non-prediction
     forks record windows.sandbox in cli overrides from config or
     the derived level (Elevated/RestrictedToken; Disabled records
     nothing). *)
  let windows_sandbox_override ~windows ~prediction_mode ~configured ~level =
    if (not windows) || prediction_mode then None
    else
      match configured with
      | Some mode -> Some mode
      | None -> (
          match level with
          | "elevated" -> Some "elevated"
          | "restricted_token" -> Some "restricted_token"
          | _ -> None)

  (* Restore gates mirror resume: approval policy, approvals
     reviewer and permission profile restore only when the request
     did not override them; latest settings are needed only for a
     paginated source with at least one restore gate open. *)
  let fork_restore_gates ~approval_overridden ~reviewer_overridden
      ~profile_overridden =
    [ ("approval_policy", not approval_overridden);
      ("approvals_reviewer", not reviewer_overridden);
      ("permission_profile", not profile_overridden) ]

  let needs_latest_settings ~paginated_source ~any_restore =
    paginated_source && any_restore

  (* The fork cutoff can remove the only TurnContext recording the
     multi-agent version: it is recovered from the untrimmed source
     or live parent, independently of permission overrides, and
     written only into the fork's in-memory session meta (the
     source rollout stays unchanged). *)
  let multi_agent_version_recovery =
    [ "untrimmed_source_or_live_parent"; "independent_of_permission_overrides";
      "fork_session_meta_only"; "source_rollout_unchanged" ]

  (* History truncation: last/before cutoffs truncate with the
     "truncate thread for fork" write-error context; no cutoff
     keeps the full source history. *)
  let history_truncation ~last_turn_id ~before_turn_id =
    match (last_turn_id, before_turn_id) with
    | Some _, None -> "truncate_after_last"
    | None, Some _ -> "truncate_before"
    | None, None -> "full_history"
    | Some _, Some _ -> "unreachable"

  let truncate_write_context = "truncate thread for fork"

  (* Ephemeral forks stay pathless: visible history is projected
     before the source history is consumed, and token-usage
     attribution needs ephemeral+include_turns; persistent forks
     materialize their own rollout immediately. *)
  let ephemeral_token_usage_present ~ephemeral ~include_turns =
    ephemeral && include_turns

  let fork_thread_projection ~rollout_path_present =
    if rollout_path_present then "from_stored_thread"
    else "from_loaded_snapshot"

  (* Core fork error mapping: Io/Json details become the
     failed-to-load invalid_request naming the source; InvalidRequest
     passes through; the rest internal_error "error forking
     thread: {err}". *)
  let fork_core_error ~details_kind ~message ~source_thread_id =
    match details_kind with
    | "io" | "json" ->
        R.invalid_request
          (Printf.sprintf "failed to load thread %s: %s" source_thread_id
             message)
    | "invalid_request" -> R.invalid_request message
    | _ -> R.internal_error (Printf.sprintf "error forking thread: %s" message)

  (* Post-fork inheritance order: inherited settings restore (boxed,
     invalid_request verbatim), source name inherit (only with a
     rollout path, "inherit source thread name" context), goal
     inherit unless deferred (flush then inherit, each with its
     internal_error wording), instruction sources, listener attach,
     config snapshot, thread projection, paginated turns, name
     restore, response, thread/started notification, restored
     usage after the response, attach/goal continuations. *)
  let post_fork_plan =
    [ "restore_inherited_settings_boxed"; "inherit_source_name_if_rollout";
      "inherit_goal_unless_deferred"; "legacy_instruction_sources";
      "attach_listener"; "config_snapshot"; "project_thread";
      "paginated_turns_if_include"; "restore_name"; "send_response";
      "thread_started_notification"; "restored_usage_after_response";
      "attach_continuation_unless_attached"; "goal_continuation_if_inherited" ]

  let inherit_name_context = "inherit source thread name"

  let goal_flush_error err =
    R.internal_error (Printf.sprintf "failed to flush source thread goal: %s" err)

  let goal_inherit_error err =
    R.internal_error
      (Printf.sprintf "failed to inherit source thread goal: %s" err)

  (* Goal inheritance uses the forked thread's state db first,
     falling back to the processor's. *)
  let goal_state_db_source ~thread_has_db ~processor_has_db =
    if thread_has_db then "forked_thread" else if processor_has_db then "processor" else "none"

  (* excludeTurns is the cheap fork path, mirroring resume: restored
     usage follows the response immediately so the new thread is
     usable as soon as the response arrives. *)
  let fork_usage_after_response = true
  let include_turns_of ~exclude_turns = not exclude_turns
end
