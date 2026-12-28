(* Completeness census (user redirect 2026-12-24: completeness
   before correctness; no verdicts/fixes in this round).
   Semantic 1:1 registration of the upstream appserver-line
   surface not yet registered: every remaining upstream test
   (file + name + name-derived assertion class; no test code
   copied), every source file in the six line crates, and the
   non-test modules absent from codex_inventory.ml with their
   public-item surface.  Upstream baseline ~/workspace/codex
   (52baeae).  Regeneration: re-walk the six crates, diff
   (file,name) pairs against UNIT-TEST-SCAN.md. *)

open Codex_appserver_upstream_census_types

let entries : module_entry list =
  [
    { path = "app-server-client/src/cloud.rs"; lines = 1037; public_items =
        ["CLOUD_RECOVERY_NETWORK_BLOCKED"; "MAX_RECOVERY_BACKOFF"; "CloudOperation"; "CloudUserMessageReceipt";
         "CloudCommand"; "CloudRecoveryRelease"; "install"; "IdleReconnect";
         "PreparedResumeEnded"; "SkillDownload"; "run"; "CloudRequestHandle";
         "CloudStreamLosses"; "record"; "supersede"; "CloudClient";
         "channel"; "channel_with_native"; "request_handle"; "next_event";
         "request"; "notify"; "resolve_server_request"; "reject_server_request";
         "shutdown"; "wait_for_skill_download"; "cancel_skill_download"; "uploaded_skills";
         "viewer"; "discover_thread"; "has_attachment"; "generate_thread_title";
         "read_native_thread_for_viewing"; "read_native_thread_turns"; "read_file_preview"; "read_native_thread_preview";
         "preview_login_is_current"; "read_native_thread_name"; "save_native_thread_name"; "reconnect_idle_thread";
         "probe_restored_turn"; "resume_disconnected_thread"; "model_catalog_is_current"; "matches_voice_login";
         "list_saved_environments"; "start_thread_with_environment"; "submit_user_message"; "fork_thread";
         "set_visible_threads"; "prepare_thread_resume"; "prepare_visible_thread"; "commit_prepared_resume";
         "select_loaded_thread"; "select_visible_thread"; "unsubscribe_if_idle"] };
    { path = "app-server-client/src/cloud_backend/account_plugins.rs"; lines = 110; public_items =
        ["AccountPluginCatalog"; "builtin_skill_files"; "uploaded_skills"; "new";
         "installed"; "internal_error"] };
    { path = "app-server-client/src/cloud_backend/auth.rs"; lines = 335; public_items =
        ["CloudPluginCatalog"; "uploaded_skills"; "supports_recovery"; "bound_login_is_current";
         "current_token_matches"; "current_token"; "builtin_skill_files"; "installed";
         "validate_cli_config"; "connect_cli"; "tests"] };
    { path = "app-server-client/src/cloud_backend/cloud_project.rs"; lines = 48; public_items =
        ["project_from_local_cwd"] };
    { path = "app-server-client/src/cloud_backend/events.rs"; lines = 204; public_items =
        ["turn"; "transcript"; "item_summary"] };
    { path = "app-server-client/src/cloud_backend/idle.rs"; lines = 385; public_items =
        ["SIGN_IN_AGAIN"; "blocked_recovery"; "Login"; "supports_recovery";
         "current"; "Opened"; "Recovery"; "transient";
         "reply_stream_error"; "check_permit"; "history_login"; "start";
         "cancel"; "reset"; "observe_busy"; "notify_connected";
         "new"; "offer"; "recovery_error"] };
    { path = "app-server-client/src/cloud_backend/mod.rs"; lines = 1805; public_items =
        ["CloudRecoverySignInChanged"; "request_result"; "history_result"] };
    { path = "app-server-client/src/cloud_backend/model_defaults.rs"; lines = 85; public_items =
        ["load"] };
    { path = "app-server-client/src/cloud_backend/parked.rs"; lines = 515; public_items =
        ["identify"; "Reply"; "check_connected"; "notify_released";
         "retain_for_navigation"; "poll_outgoing_turn"; "poll_ready_turn_events"; "thread_name_saved";
         "park_outgoing"; "select_loaded_thread"; "connected_parked"; "promote_parked";
         "forward_active"; "set_loaded"; "park_loaded"; "poll_parked"] };
    { path = "app-server-client/src/cloud_backend/preview.rs"; lines = 150; public_items =
        ["read_file"; "read_reference_turns"; "read_preview"; "tests"] };
    { path = "app-server-client/src/cloud_backend/realtime.rs"; lines = 345; public_items =
        ["Command"; "run"; "handles"] };
    { path = "app-server-client/src/cloud_backend/realtime_closes.rs"; lines = 145; public_items =
        ["Closes"; "start"; "local"; "native"] };
    { path = "app-server-client/src/cloud_backend/requests.rs"; lines = 593; public_items =
        ["UnsupportedOperation"; "Requests"; "Response"; "list_turns";
         "thread_name_saved"; "read_thread"; "handle"; "use_paginated_history";
         "selected_builtin_skills"] };
    { path = "app-server-client/src/cloud_backend/thread_title.rs"; lines = 212; public_items =
        ["resolve_backend_url"; "CloudTitleClient"; "new"; "generate"] };
    { path = "app-server-client/src/cloud_backend/visible.rs"; lines = 346; public_items =
        ["rejected"; "authorize"; "check_login"; "Preloads";
         "contains"; "cancel"; "retain"; "next";
         "start"; "Commit"; "install"] };
    { path = "app-server-client/src/lib.rs"; lines = 2320; public_items =
        ["cloud_backend"; "legacy_core"; "config"; "edit";
         "InProcessClientStartArgs"; "initialize_params"; "InProcessAppServerClient"; "InProcessAppServerRequestHandle";
         "AppServerRequestHandle"; "platform_os"; "AppServerClient"; "start";
         "start_with_local_storage"; "request_handle"; "thread_permissions"; "request";
         "request_typed"; "notify"; "resolve_server_request"; "reject_server_request";
         "next_event"; "shutdown"; "cloud_account_skills"; "start_cloud_thread_with_environment";
         "platform_family"; "codex_home"] };
    { path = "app-server-client/src/path.rs"; lines = 58; public_items =
        ["AppServerPath"; "from_app_server"; "from_absolute_str"; "as_str";
         "components"; "join"] };
    { path = "app-server-client/src/remote_addr.rs"; lines = 138; public_items =
        ["resolve_remote_addr"; "resolve_remote_endpoint"] };
    { path = "app-server-client/src/server_request.rs"; lines = 68; public_items =
        ["AppServerReplyHandle"; "server_request_reply_handle"; "resolve"; "reject"] };
    { path = "app-server-daemon/src/backend/mod.rs"; lines = 65; public_items =
        ["stderr_log"; "windows"; "BackendKind"; "BackendPaths";
         "pid_backend"; "pid_update_loop_backend"; "append_stderr_log_tail_context"] };
    { path = "app-server-daemon/src/backend/pid.rs"; lines = 888; public_items =
        ["PidBackend"; "PidLogTail"; "append_to_context"; "running_executable_identity";
         "new"; "new_update_loop"; "is_starting_or_running"; "start";
         "stop"; "stop_with_grace"; "wait_for_process_exit"; "read_stderr_log_tail"] };
    { path = "app-server-daemon/src/backend/pid_identity.rs"; lines = 242; public_items =
        ["ProcessIdentity"; "matches_process"; "promote_legacy_identity"; "read_process_details"] };
    { path = "app-server-daemon/src/backend/pid_start.rs"; lines = 373; public_items =
        ["start_inner"] };
    { path = "app-server-daemon/src/backend/pid_windows.rs"; lines = 119; public_items =
        ["wait_for_ownership"; "mark_ready"; "replace_current_updater"; "finish_updater_start"] };
    { path = "app-server-daemon/src/backend/stderr_log.rs"; lines = 231; public_items =
        ["PRUNING_ENABLED"; "start"; "stderr_writer"; "preserve"] };
    { path = "app-server-daemon/src/backend/windows.rs"; lines = 327; public_items =
        ["spawn_without_inheriting_stdio"; "is_elevated"; "ensure_not_elevated"; "DetachedLaunchRestricted";
         "ensure_detached_launch"; "Process"; "open"; "start_time";
         "is_running"; "terminate"; "try_lock_file"; "updater_job";
         "installer_job"] };
    { path = "app-server-daemon/src/background_command.rs"; lines = 92; public_items =
        ["set_working_directory"] };
    { path = "app-server-daemon/src/client.rs"; lines = 207; public_items =
        ["CONTROL_SOCKET_RESPONSE_TIMEOUT"; "ProbeInfo"; "probe"; "connect";
         "request_shutdown"; "initialize"; "send_message"; "read_message"] };
    { path = "app-server-daemon/src/diagnostics.rs"; lines = 124; public_items =
        ["event"; "result"] };
    { path = "app-server-daemon/src/install_lock.rs"; lines = 143; public_items =
        ["InstallLock"; "acquire_install_lock"] };
    { path = "app-server-daemon/src/launch.rs"; lines = 102; public_items =
        ["start_with_features"; "start_with_features_classified"; "restart_with_features"; "restart";
         "restart_with_features_locked"] };
    { path = "app-server-daemon/src/lib.rs"; lines = 1647; public_items =
        ["telemetry"; "LifecycleCommand"; "LifecycleStatus"; "LifecycleOutput";
         "BootstrapOptions"; "probe_app_server_version"; "BootstrapStatus"; "BootstrapOutput";
         "UpdateStatus"; "UpdateOutput"; "RemoteControlStartOutput"; "RemoteControlReadyStatus";
         "RemoteControlReadyOutput"; "RemoteControlMode"; "RemoteControlStatus"; "RemoteControlOutput";
         "RestartIfRunningOutcome"; "RestartMode"; "run"; "bootstrap";
         "ensure_remote_control_ready"; "enable_remote_control_on_socket"; "start_remote_control_pairing"; "set_remote_control";
         "run_pid_update_loop"; "maintain_stderr_log"; "ensure_updates_allowed"; "update";
         "try_restart_if_running"] };
    { path = "app-server-daemon/src/managed_install.rs"; lines = 291; public_items =
        ["package_root"; "managed_codex_bin"; "is_stable_standalone_release"; "supports_daemon_update_loop";
         "supports_daemon_command"; "resolved_managed_codex_bin"; "managed_codex_version"; "ExecutableIdentity";
         "same_contents"; "executable_identity"; "executable_identity_from_reader"; "path_digest"] };
    { path = "app-server-daemon/src/manual_update.rs"; lines = 293; public_items =
        ["MAX_RESPONSE_BYTES"; "request"; "supported"; "is_managed_release";
         "unsupported"; "handle_request"; "RequestDisposition"; "run"] };
    { path = "app-server-daemon/src/migration.rs"; lines = 192; public_items =
        ["run"] };
    { path = "app-server-daemon/src/prepare_install.rs"; lines = 635; public_items =
        ["InstallRequest"; "prepare"; "update_from_cli"] };
    { path = "app-server-daemon/src/prepare_install_windows.rs"; lines = 228; public_items =
        ["publish_release"; "select_release"; "validate_selection"] };
    { path = "app-server-daemon/src/release_pruning.rs"; lines = 251; public_items =
        ["record_selection"; "prune"] };
    { path = "app-server-daemon/src/remote_control_client.rs"; lines = 835; public_items =
        ["enable_remote_control"; "disable_remote_control"; "start_pairing"; "enable_remote_control_with_connect_retry"] };
    { path = "app-server-daemon/src/settings.rs"; lines = 242; public_items =
        ["DEFAULT_UPDATE_INTERVAL_MINUTES"; "DEFAULT_SHUTDOWN_GRACE_SECONDS"; "MAX_SHUTDOWN_GRACE_SECONDS"; "DaemonSettings";
         "UpdaterSettings"; "load"; "validate"; "update_interval";
         "load_for_stop"; "save"; "telemetry_tags"] };
    { path = "app-server-daemon/src/telemetry.rs"; lines = 200; public_items =
        ["WINDOWS_DETACH_RESTRICTED"; "child_failure"; "StartError"; "failure_reason";
         "failure_tags"; "at"; "StartFailure"; "HANDOFF_ENV";
         "settings_tags"] };
    { path = "app-server-daemon/src/thread_recovery.rs"; lines = 16; public_items =
        ["discard_pending"] };
    { path = "app-server-daemon/src/update_loop.rs"; lines = 1041; public_items =
        ["CliUpdate"; "pending"; "run"; "request_manual_update";
         "request_background_update_check"; "reexec_managed_updater"] };
    { path = "app-server-daemon/src/update_policy.rs"; lines = 45; public_items =
        ["allowed"; "ensure_allowed"] };
    { path = "app-server-protocol/src/protocol/v2/attestation.rs"; lines = 19; public_items =
        ["AttestationGenerateParams"; "AttestationGenerateResponse"] };
    { path = "app-server/src/attestation.rs"; lines = 220; public_items =
        ["app_server_attestation_provider"] };
    { path = "app-server/src/bin/test_notify_capture.rs"; lines = 23; public_items =
        [] };
    { path = "app-server/src/user_verification_test_support.rs"; lines = 287; public_items =
        ["BlockingProvider"; "Harness"; "new"; "send";
         "response"; "initialize"; "start_verify"; "shutdown";
         "write_auth"] };
  ]

let count = List.length entries
