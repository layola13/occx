(* Cli completeness deepening round 15: doctor /
   integration / exec live-test environment surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   5-10 and 14 pinned what the 424 live cases (doctor
   18 + integration 270 + exec 136) feed the binary,
   the output and exit status they expect, the
   on-disk state they seed, the JSON they navigate,
   how they launch/await/tear down processes and the
   network peer they stand up, but not the
   environment each case hands the child process or
   reads from its own: the variables it sets on the
   command (and in what value form), the variables
   it strips so ambient credentials/proxies cannot
   leak in, the bulk env it forwards, the
   with_env_overrides tuples it passes a fixture,
   and the std::env reads and env!/option_env!
   macros spelled in the body.  This module
   transcribes that surface 1:1 per case, in body
   order, re-extracted independently from the
   upstream bodies anchored by the round-2 registry
   spans (string/comment/raw-string aware; the
   extracted (file, name) set equals the round-2
   registry exactly, 424 cases, no duplicates):
   373 entries in 128 cases (doctor 42 in 7,
   integration 268 in 92, exec 63 in 29; max 17 in
   feedback_with_logs_does_not_execute_path_helpers);
   the other 296 cases set their environment wholly
   through shared helpers/fixtures.  The bool is
   "key spelled as a string literal" for command
   set/remove and override tuples, "std::-qualified"
   for process reads, and "option_env! rather than
   env!" for macros.  Keys are transcribed verbatim;
   values never are, only their form, so no fixture
   credential wording enters.

   - Command_env_set 201 in 97 cases, detail
     key:value-form (55 distinct keys, 184 literal
     keys, 17 const: keys).  Value forms: literal
     89, path (.path()) 63, ident 30, uri (.uri())
     10, format! 7, home_path/cwd_path 1 each.
     CODEX_HOME leads (path 44 + ident 6 = 50), then
     the NO_PROXY/no_proxy literal pair 16 each
     (together in 14 cases), TERM:literal 13,
     RUST_LOG 7, CODEX_SQLITE_HOME:path 5,
     const:SQLITE_HOME_ENV:path 5, CODEX_API_KEY:
     literal 5, HTTP_PROXY 5, HOME:path 4.
   - Command_env_remove 134 in 47 cases (118
     literal keys, 13 const:, 3 dynamic:key loop
     removals): the credential-strip trio
     CODEX_ACCESS_TOKEN 25, OPENAI_API_KEY 23,
     CODEX_API_KEY 21 (all three together in 12
     cases), RUST_LOG 5, const:CODEX_ACCESS_TOKEN_
     ENV_VAR 5, then the proxy sextet HTTPS_PROXY/
     https_proxy/ALL_PROXY/all_proxy/NO_PROXY/
     no_proxy 4 each.  29 cases both set and remove.
   - Env_overrides 22 tuple keys in 5 cases, all
     literal: CODEX_ROLLOUT_TRACE_ROOT 3 and 19
     singletons (proxy sextet, TMUX/TMUX_PANE,
     ZELLIJ/ZELLIJ_VERSION, HOME, PATH, ...).
   - Command_envs 4 in 4 cases, every one
     envs:get_envs -- forwarding a built command's
     environment into a tokio child.  Zero census
     in case bodies: env_clear and envs(&env)
     (helper-only, 4 and 4 file-level), set_var,
     remove_var, vars_os, env::home_dir.
   - Process_env_read 9 in 7 cases, all std::env::
     qualified: var_os 5 (PATH, const:PROBE_SERVER,
     const:CHILD, CARGO_BIN_EXE_bwrap, CODEX_TEST_
     REQUIRED_CREDENTIAL_PROJECTION_PARENT),
     var:PATH 1, vars 2, split_paths 1 --
     the re-exec child gates and PATH probes.
   - Env_macro 3 in 3 cases: env!:CARGO_PKG_
     VERSION 2, option_env!:CODEX_BUNDLED_STATSIG_
     CLIENT_KEY 1.

   Goldens cross-check the row set against the
   round-2 live registry (exact set equality), pin
   every aggregate and per-domain split, the
   set/remove and proxy-pair overlaps and detail
   shapes.  Nothing here reads or mutates the
   process environment; live replay of the 424
   stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (environment-surface data is upstream
   semantics copied 1:1; values deliberately not
   copied, only keys and value forms). *)

type environment_kind =
  | Command_env_set
  | Command_env_remove
  | Env_overrides
  | Command_envs
  | Process_env_read
  | Env_macro

type live_environment_case = {
  le_file : string;
  le_name : string;
  le_entries : (environment_kind * bool * string) list;
      (* kind, literal-key / qualified / option_env
         flag, detail (key:value-form / key / read
         form), in body order *)
}

let le file name entries =
  { le_file = file; le_name = name; le_entries = entries }

let live_environment_cases =
  [

    (* cli/tests/app_server.rs *)
    le "cli/tests/app_server.rs" "strict_config_rejects_unknown_config_fields_for_app_server" [];
    le "cli/tests/app_server.rs" "startup_helpers_report_unknown_overrides_as_json" [];
    le "cli/tests/app_server.rs" "app_server_preserves_config_overrides_across_subcommand" [];
    le "cli/tests/app_server.rs" "agents_accept_interactive_configuration_overrides" [(Command_env_set, true, "TERM:literal")];
    le "cli/tests/app_server.rs" "agents_reject_inputs_that_cannot_be_applied" [];
    le "cli/tests/app_server.rs" "app_server_respects_nonempty_log_filters_for_migration_warnings" [(Command_env_set, true, "RUST_LOG:ident")];
    le "cli/tests/app_server.rs" "app_server_emits_json_info_events" [];
    le "cli/tests/app_server.rs" "managed_daemon_rejects_the_server_login_method" [];
    le "cli/tests/app_server.rs" "app_server_loads_the_catalog_relative_to_the_launch_directory" [];
    le "cli/tests/app_server.rs" "app_server_selects_a_configured_model_provider" [];
    le "cli/tests/app_server.rs" "app_server_uses_the_selected_credential_store_in_startup_config" [];
    le "cli/tests/app_server.rs" "app_server_log_dir_is_relative_to_the_launch_directory" [(Command_env_remove, true, "CODEX_SQLITE_HOME"); (Command_env_remove, true, "RUST_LOG"); (Command_env_set, true, "LOG_FORMAT:literal")];
    le "cli/tests/app_server.rs" "app_server_warns_when_explicit_log_dir_is_a_file" [(Command_env_remove, true, "CODEX_SQLITE_HOME"); (Command_env_remove, true, "RUST_LOG"); (Command_env_set, true, "LOG_FORMAT:literal")];
    le "cli/tests/app_server.rs" "tui_without_daemon_explains_log_dir_paths_without_a_restart" [(Command_env_set, true, "TERM:literal"); (Command_env_remove, true, "CODEX_EXEC_SERVER_URL"); (Command_env_remove, true, "CODEX_OSS_BASE_URL"); (Command_env_remove, true, "CODEX_OSS_PORT")];
    le "cli/tests/app_server.rs" "tui_groups_model_and_file_guidance_into_one_warning" [(Command_env_set, true, "TERM:literal"); (Command_env_remove, true, "CODEX_EXEC_SERVER_URL")];
    le "cli/tests/app_server.rs" "exec_explains_how_to_keep_the_same_paths" [];
    le "cli/tests/app_server.rs" "app_server_keeps_sqlite_logs_in_overridden_sqlite_home" [(Command_env_set, true, "CODEX_SQLITE_HOME:path"); (Command_env_set, true, "CODEX_APP_SERVER_MANAGED_CONFIG_PATH:path")];
    le "cli/tests/app_server.rs" "app_server_preserves_the_existing_sqlite_logs_symlink" [(Command_env_remove, true, "CODEX_SQLITE_HOME"); (Command_env_set, true, "CODEX_APP_SERVER_MANAGED_CONFIG_PATH:path")];
    le "cli/tests/app_server.rs" "print_startup_config_preserves_project_login_restrictions" [];
    le "cli/tests/app_server.rs" "print_startup_config_rejects_sign_out_with_environment_access_token" [(Command_env_set, true, "CODEX_ACCESS_TOKEN:ident")];
    le "cli/tests/app_server.rs" "print_startup_config_validates_configuration" [(Env_macro, false, "env!:CARGO_PKG_VERSION")];
    le "cli/tests/app_server.rs" "print_startup_config_is_independent_of_a_locked_history_database" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "CODEX_SQLITE_HOME:path"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, true, "OPENAI_FEDERATION_RULE_ID"); (Command_env_remove, true, "OPENAI_IDENTITY_TOKEN_FILE"); (Command_env_remove, true, "OPENAI_WORKLOAD_IDENTITY_CONTEXT")];
    (* cli/tests/app_server_daemon.rs *)
    le "cli/tests/app_server_daemon.rs" "managed_daemon_restarts_from_deleted_working_directory" [(Command_env_set, true, "CODEX_HOME:path")];
    le "cli/tests/app_server_daemon.rs" "bootstrap_updater_is_ready_in_deep_codex_home" [];
    le "cli/tests/app_server_daemon.rs" "bootstrap_reports_updater_bind_failure" [];
    le "cli/tests/app_server_daemon.rs" "start_applies_feature_overrides_only_when_launching" [];
    le "cli/tests/app_server_daemon.rs" "explicit_restart_applies_feature_overrides_and_preserves_saved_settings" [];
    le "cli/tests/app_server_daemon.rs" "managed_identity_survives_locale_and_timezone_changes" [(Command_env_set, true, "LC_ALL:ident"); (Command_env_set, true, "TZ:ident"); (Command_env_set, true, "LC_ALL:ident"); (Command_env_set, true, "TZ:ident"); (Command_env_set, true, "LC_ALL:ident"); (Command_env_set, true, "TZ:ident")];
    le "cli/tests/app_server_daemon.rs" "package_ownership_check_does_not_start_an_updater" [];
    le "cli/tests/app_server_daemon.rs" "managed_starts_ensure_one_updater_and_recover_a_missing_one" [];
    le "cli/tests/app_server_daemon.rs" "managed_start_succeeds_when_updater_record_is_invalid" [];
    le "cli/tests/app_server_daemon.rs" "wall_clock_shift_keeps_server_and_updater_managed" [];
    le "cli/tests/app_server_daemon.rs" "managed_daemon_and_updater_start_with_busybox_ps" [(Process_env_read, true, "split_paths"); (Process_env_read, true, "var_os:PATH"); (Command_env_set, true, "PATH:ident")];
    le "cli/tests/app_server_daemon.rs" "managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin" [];
    le "cli/tests/app_server_daemon.rs" "restart_applies_saved_updater_preference" [];
    le "cli/tests/app_server_daemon.rs" "unmanaged_app_server_does_not_launch_updater" [];
    le "cli/tests/app_server_daemon.rs" "manual_update_rejects_an_unowned_installation" [];
    (* cli/tests/app_server_daemon/package.rs *)
    le "cli/tests/app_server_daemon/package.rs" "packaged_daemon_start_and_explicit_replacement" [];
    le "cli/tests/app_server_daemon/package.rs" "packaged_daemon_restart_seeds_local_package" [];
    le "cli/tests/app_server_daemon/package.rs" "packaged_daemon_bootstrap_seeds_local_package" [];
    le "cli/tests/app_server_daemon/package.rs" "packaged_daemon_explicit_replacement_migrates_running_legacy" [];
    (* cli/tests/app_server_daemon_windows.rs *)
    le "cli/tests/app_server_daemon_windows.rs" "winget_package_starts_and_reselects_daemon" [(Env_macro, false, "env!:CARGO_PKG_VERSION"); (Command_env_set, true, "CODEX_HOME:ident"); (Command_env_set, true, "CODEX_HOME:ident"); (Command_env_set, true, "CODEX_HOME:ident")];
    (* cli/tests/app_server_proxy.rs *)
    le "cli/tests/app_server_proxy.rs" "pipes_stdin_and_stdout_through_socket" [(Command_env_set, true, "CODEX_HOME:path")];
    (* cli/tests/arg0_dispatch.rs *)
    le "cli/tests/arg0_dispatch.rs" "fd_launch_dispatches_to_linux_sandbox" [];
    (* cli/tests/cloud_config.rs *)
    le "cli/tests/cloud_config.rs" "list_and_get_resolve_cloud_managed_mcp_without_writing_user_config" [];
    le "cli/tests/cloud_config.rs" "login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials" [];
    le "cli/tests/cloud_config.rs" "add_and_remove_preserve_cloud_managed_resources" [];
    le "cli/tests/cloud_config.rs" "tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection" [];
    le "cli/tests/cloud_config.rs" "startup_config_loads_managed_policy_or_reports_cloud_failure" [(Command_env_set, true, "CODEX_SQLITE_HOME:path"); (Command_env_set, true, "CODEX_REFRESH_TOKEN_URL_OVERRIDE:format")];
    le "cli/tests/cloud_config.rs" "startup_config_sign_out_reloads_policy_without_starting_runtime" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "CODEX_SQLITE_HOME:path"); (Command_env_set, true, "CODEX_REVOKE_TOKEN_URL_OVERRIDE:format")];
    le "cli/tests/cloud_config.rs" "supplied_tokens_fetch_managed_policy_for_consumption_workspaces" [(Process_env_read, true, "var_os:const:PROBE_SERVER")];
    le "cli/tests/cloud_config.rs" "remote_exec_server_loads_cloud_provider_with_chatgpt_auth" [];
    le "cli/tests/cloud_config.rs" "remote_exec_server_api_key_skips_chatgpt_cloud_config" [];
    le "cli/tests/cloud_config.rs" "remote_exec_server_cloud_policy_denies_registration" [];
    (* cli/tests/daemon_startup.rs *)
    le "cli/tests/daemon_startup.rs" "auto_daemon_start_attaches_to_shared_server" [];
    le "cli/tests/daemon_startup.rs" "terminal_resume_reports_the_native_executable_and_clears_on_quit" [];
    le "cli/tests/daemon_startup.rs" "agents_can_offer_restart_for_managed_daemon" [];
    le "cli/tests/daemon_startup.rs" "agents_no_daemon_uses_embedded_even_with_a_running_daemon" [];
    le "cli/tests/daemon_startup.rs" "signed_out_custom_oss_provider_skips_a_running_daemon" [];
    le "cli/tests/daemon_startup.rs" "signed_out_configured_oss_provider_skips_daemon_auto_start" [];
    le "cli/tests/daemon_startup.rs" "agents_defers_launch_directory_trust_until_starting_a_task" [];
    le "cli/tests/daemon_startup.rs" "agents_cancels_folder_consent_when_daemon_restarts" [];
    le "cli/tests/daemon_startup.rs" "startup_folder_consent_explains_connection_loss" [];
    le "cli/tests/daemon_startup.rs" "discovered_managed_daemon_can_restart_with_auto_start_disabled" [];
    le "cli/tests/daemon_startup.rs" "incompatible_daemon_can_cancel" [];
    le "cli/tests/daemon_startup.rs" "incompatible_daemon_can_run_embedded" [];
    le "cli/tests/daemon_startup.rs" "incompatible_daemon_can_restart_with_confirmed_settings" [];
    le "cli/tests/daemon_startup.rs" "fresh_daemon_requires_confirmation_to_disable_shared_features" [];
    le "cli/tests/daemon_startup.rs" "stopped_daemon_requires_confirmation_to_disable_persisted_features" [];
    le "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_resume_picker" [];
    le "cli/tests/daemon_startup.rs" "missing_resume_prints_the_migration_hint_once_before_the_error" [];
    le "cli/tests/daemon_startup.rs" "database_recovery_prints_the_migration_hint_once_before_the_error" [];
    le "cli/tests/daemon_startup.rs" "add_dir_failure_prints_the_migration_hint_once_before_exiting" [];
    le "cli/tests/daemon_startup.rs" "resume_picker_escape_preserves_approve_for_me" [];
    le "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_fork_picker" [];
    le "cli/tests/daemon_startup.rs" "daemon_auto_start_preserves_bedrock_onboarding" [];
    le "cli/tests/daemon_startup.rs" "elevated_local_tui_uses_embedded_without_starting_daemon" [(Command_env_set, true, "CODEX_HOME:path")];
    le "cli/tests/daemon_startup.rs" "restrictive_launcher_uses_embedded_if_daemon_cannot_start" [(Process_env_read, true, "var_os:const:CHILD")];
    le "cli/tests/daemon_startup.rs" "bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" [];
    (* cli/tests/daemon_telemetry.rs *)
    le "cli/tests/daemon_telemetry.rs" "foreground_update_honors_metrics_exporter_and_reports_unconfirmed" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_remove, false, "const:HANDOFF_ENV")];
    (* cli/tests/debug_clear_memories.rs *)
    le "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_state_and_removes_memory_dir" [];
    le "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_memories_db_without_state_db" [];
    (* cli/tests/debug_models.rs *)
    le "cli/tests/debug_models.rs" "debug_models_bundled_prints_json" [];
    le "cli/tests/debug_models.rs" "debug_models_default_prints_json_without_auth" [];
    (* cli/tests/delete.rs *)
    le "cli/tests/delete.rs" "missing_session_fails_before_delete_confirmation" [(Command_env_set, true, "CODEX_HOME:path")];
    (* cli/tests/doctor_enterprise_network.rs *)
    le "cli/tests/doctor_enterprise_network.rs" "network_only_selects_checks_without_database_or_mcp_scans" [];
    le "cli/tests/doctor_enterprise_network.rs" "network_only_reports_recoverable_config_warnings_and_effective_config" [];
    le "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_does_not_guess_probe_targets" [(Command_env_set, true, "HTTP_PROXY:uri"); (Command_env_set, true, "HTTPS_PROXY:uri")];
    le "cli/tests/doctor_enterprise_network.rs" "network_only_human_output" [];
    le "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_human_output" [];
    le "cli/tests/doctor_enterprise_network.rs" "doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY")];
    le "cli/tests/doctor_enterprise_network.rs" "invalid_custom_ca_falls_back_to_system_roots" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "CODEX_CA_CERTIFICATE:ident"); (Command_env_set, true, "CODEX_SANDBOX:ident"); (Command_env_set, true, "HTTP_PROXY:literal"); (Command_env_set, true, "http_proxy:literal"); (Command_env_set, true, "HTTPS_PROXY:literal"); (Command_env_set, true, "https_proxy:literal"); (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal"); (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal")];
    le "cli/tests/doctor_enterprise_network.rs" "doctor_reports_macos_system_proxy_configuration_and_policy" [];
    (* cli/tests/doctor_path_safety.rs *)
    le "cli/tests/doctor_path_safety.rs" "startup_and_doctor_do_not_execute_path_helpers" [(Command_env_set, true, "TMUX:literal"); (Command_env_set, true, "TERM_PROGRAM:literal")];
    le "cli/tests/doctor_path_safety.rs" "non_interactive_dumb_terminal_preserves_other_doctor_failures" [(Command_env_set, true, "TERM_PROGRAM:literal"); (Command_env_remove, true, "TERMINFO"); (Command_env_remove, true, "TERMINFO_DIRS")];
    le "cli/tests/doctor_path_safety.rs" "doctor_reports_failed_database_paths" [];
    le "cli/tests/doctor_path_safety.rs" "doctor_redacts_failed_database_paths_in_json" [];
    le "cli/tests/doctor_path_safety.rs" "doctor_reports_only_safe_config_error_metadata" [];
    le "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_tui_mode" [];
    le "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_filesystem_paths" [];
    le "cli/tests/doctor_path_safety.rs" "filesystem_probe_does_not_load_configuration" [];
    le "cli/tests/doctor_path_safety.rs" "interactive_tmux_startup_does_not_execute_workspace_helpers" [(Process_env_read, true, "vars")];
    le "cli/tests/doctor_path_safety.rs" "feedback_with_logs_does_not_execute_path_helpers" [(Env_overrides, true, "ALL_PROXY"); (Env_overrides, true, "CODEX_MANAGED_BY_NPM"); (Env_overrides, true, "CODEX_MANAGED_PACKAGE_ROOT"); (Env_overrides, true, "CODEX_TEST_HELPER_MARKER"); (Env_overrides, true, "HOME"); (Env_overrides, true, "HTTPS_PROXY"); (Env_overrides, true, "HTTP_PROXY"); (Env_overrides, true, "NO_PROXY"); (Env_overrides, true, "PATH"); (Env_overrides, true, "TMUX"); (Env_overrides, true, "TMUX_PANE"); (Env_overrides, true, "ZELLIJ"); (Env_overrides, true, "ZELLIJ_VERSION"); (Env_overrides, true, "all_proxy"); (Env_overrides, true, "http_proxy"); (Env_overrides, true, "https_proxy"); (Env_overrides, true, "no_proxy")];
    (* cli/tests/exec_mcp_shutdown.rs *)
    le "cli/tests/exec_mcp_shutdown.rs" "exec_cleans_up_stdio_mcp_grandchildren" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "CODEX_SQLITE_HOME:path"); (Command_env_set, true, "CODEX_API_KEY:literal"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_set, true, "TOKIO_WORKER_THREADS:literal")];
    (* cli/tests/exec_server.rs *)
    le "cli/tests/exec_server.rs" "strict_config_rejects_unknown_config_fields_for_exec_server" [];
    le "cli/tests/exec_server.rs" "local_exec_server_ignores_invalid_config_without_strict_config" [];
    le "cli/tests/exec_server.rs" "local_exec_server_projects_global_mxc_preference" [(Command_env_set, true, "CODEX_HOME:path")];
    le "cli/tests/exec_server.rs" "local_exec_server_accepts_concurrent_requests_flag" [];
    le "cli/tests/exec_server.rs" "local_exec_server_allows_disabled_parent_lifetime_environment_variable" [(Command_env_set, false, "const:CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE_ENV_VAR:literal")];
    le "cli/tests/exec_server.rs" "remote_exec_server_pat_follows_stored_rotation" [];
    le "cli/tests/exec_server.rs" "remote_exec_server_pat_rejects_account_switch" [];
    le "cli/tests/exec_server.rs" "remote_exec_server_pat_stops_using_removed_credentials" [];
    le "cli/tests/exec_server.rs" "remote_exec_server_pat_reuses_metadata_during_authapi_outage" [];
    le "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_outage" [];
    le "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_timeout" [];
    le "cli/tests/exec_server.rs" "remote_exec_server_gracefully_stops_when_parent_stdin_closes" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "CODEX_API_KEY:literal"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_set, false, "const:CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE_ENV_VAR:literal"); (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal"); (Command_env_set, true, "RUST_LOG:literal")];
    le "cli/tests/exec_server.rs" "forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand" [(Command_env_set, true, "CODEX_HOME:path")];
    le "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_remove, false, "const:CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE_ENV_VAR"); (Command_env_set, true, "CODEX_API_KEY:literal"); (Command_env_set, true, "OPENAI_API_KEY:literal"); (Command_env_set, true, "CODEX_ACCESS_TOKEN:literal"); (Command_env_set, true, "OPENAI_WORKLOAD_IDENTITY_CONTEXT:literal"); (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal")];
    le "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_never_fall_back_for_another_environment" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "CODEX_API_KEY:literal"); (Command_env_set, true, "CODEX_ACCESS_TOKEN:literal"); (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal")];
    le "cli/tests/exec_server.rs" "local_exec_server_flushes_telemetry_on_stdio_disconnect" [(Command_env_set, true, "CODEX_HOME:ident"); (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal")];
    le "cli/tests/exec_server.rs" "local_exec_server_exits_successfully_on_sigterm" [(Command_env_set, true, "CODEX_HOME:path")];
    (* cli/tests/exec_server/auth_refresh_tests.rs *)
    le "cli/tests/exec_server/auth_refresh_tests.rs" "executor_startup_rejects_agent_identity_before_cloud_config" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_set, true, "CODEX_AGENT_IDENTITY_AUTHAPI_BASE_URL:uri"); (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal")];
    le "cli/tests/exec_server/auth_refresh_tests.rs" "noise_executor_refreshes_on_401_and_reloads_rotated_credentials" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_set, true, "CODEX_REFRESH_TOKEN_URL_OVERRIDE:format"); (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal")];
    (* cli/tests/exec_server/pid_namespace_tests.rs *)
    le "cli/tests/exec_server/pid_namespace_tests.rs" "pid_inheritance_is_startup_only_for_process_and_filesystem_helpers" [(Process_env_read, true, "var:PATH"); (Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "PATH:ident"); (Command_env_set, true, "CODEX_LINUX_SANDBOX_PID_NAMESPACE:literal")];
    (* cli/tests/exec_server_websocket_auth.rs *)
    le "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_gates_rpc_connections" [(Command_env_set, true, "CODEX_HOME:path")];
    le "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_inapplicable_transports" [(Command_env_set, true, "CODEX_HOME:path")];
    le "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_invalid_configuration" [(Command_env_set, true, "CODEX_HOME:path")];
    le "cli/tests/exec_server_websocket_auth.rs" "app_server_executor_auth_supports_tokens_and_legacy_configuration" [(Command_env_set, true, "CODEX_HOME:path"); (Env_overrides, true, "CODEX_EXEC_SERVER_NOISE_REGISTRY_URL"); (Env_overrides, true, "CODEX_EXEC_SERVER_URL")];
    (* cli/tests/execpolicy.rs *)
    le "cli/tests/execpolicy.rs" "execpolicy_check_matches_expected_json" [(Command_env_set, true, "CODEX_HOME:path")];
    le "cli/tests/execpolicy.rs" "execpolicy_check_includes_justification_when_present" [(Command_env_set, true, "CODEX_HOME:path")];
    (* cli/tests/features.rs *)
    le "cli/tests/features.rs" "reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec" [];
    le "cli/tests/features.rs" "config_overrides_reject_new_fields_even_without_strict_config" [];
    le "cli/tests/features.rs" "mcp_list_reports_invalid_keybinding_reason" [];
    le "cli/tests/features.rs" "interactive_validates_config_before_requiring_terminal" [(Command_env_set, true, "TERM:literal")];
    le "cli/tests/features.rs" "interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal" [(Command_env_set, true, "TERM:literal")];
    le "cli/tests/features.rs" "features_enable_writes_feature_flag_to_config" [];
    le "cli/tests/features.rs" "features_disable_writes_feature_flag_to_config" [];
    le "cli/tests/features.rs" "features_enable_under_development_feature_prints_warning" [];
    le "cli/tests/features.rs" "features_list_is_sorted_alphabetically_by_feature_name" [];
    le "cli/tests/features.rs" "features_list_honors_cloud_managed_feature_requirements" [(Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY")];
    le "cli/tests/features.rs" "cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported" [(Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_set, true, "CODEX_API_KEY:literal")];
    le "cli/tests/features.rs" "cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt" [(Command_env_set, true, "TERM:literal")];
    le "cli/tests/features.rs" "cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread" [(Command_env_set, true, "TERM:literal")];
    le "cli/tests/features.rs" "cloud_resume_rejects_include_non_interactive_before_connecting" [(Command_env_set, true, "TERM:literal")];
    le "cli/tests/features.rs" "cloud_launch_rejects_unsupported_execution_settings_before_connecting" [(Command_env_set, true, "TERM:literal")];
    le "cli/tests/features.rs" "remote_start_rejects_add_dir_before_connecting" [(Command_env_set, true, "TERM:literal")];
    le "cli/tests/features.rs" "remote_start_rejects_writable_root_overrides_before_connecting" [(Command_env_set, true, "TERM:literal")];
    le "cli/tests/features.rs" "remote_start_allows_network_access_overrides_before_requiring_terminal" [(Command_env_set, true, "TERM:literal")];
    le "cli/tests/features.rs" "no_daemon_rejects_queue_and_explicit_remote_targets" [];
    (* cli/tests/login.rs *)
    le "cli/tests/login.rs" "git_credential_advertises_authtype_before_login" [];
    le "cli/tests/login.rs" "git_credential_reads_only_the_first_record" [];
    le "cli/tests/login.rs" "git_credential_declines_personal_access_tokens_without_a_lookup" [(Command_env_remove, false, "const:OPENAI_FEDERATION_RULE_ID_ENV_VAR"); (Command_env_remove, false, "const:OPENAI_IDENTITY_TOKEN_FILE_ENV_VAR"); (Command_env_set, false, "const:CODEX_ACCESS_TOKEN_ENV_VAR:literal"); (Command_env_set, true, "CODEX_AUTHAPI_BASE_URL:uri")];
    le "cli/tests/login.rs" "login_with_api_key_reads_stdin_and_writes_auth_json" [(Command_env_remove, false, "const:CODEX_ACCESS_TOKEN_ENV_VAR"); (Command_env_remove, false, "const:OPENAI_FEDERATION_RULE_ID_ENV_VAR"); (Command_env_remove, false, "const:OPENAI_IDENTITY_TOKEN_FILE_ENV_VAR")];
    le "cli/tests/login.rs" "api_key_auth_commands_work_when_log_dir_is_unavailable" [];
    le "cli/tests/login.rs" "login_status_reports_auth_storage_errors" [];
    le "cli/tests/login.rs" "login_status_validates_configured_workload_identity" [];
    le "cli/tests/login.rs" "login_status_explains_unsupported_workload_identity_routing" [];
    le "cli/tests/login.rs" "logout_clears_only_the_selected_bedrock_provider" [(Command_env_remove, false, "const:CODEX_ACCESS_TOKEN_ENV_VAR"); (Command_env_set, true, "AWS_ACCESS_KEY_ID:literal"); (Command_env_set, true, "AWS_SECRET_ACCESS_KEY:literal")];
    le "cli/tests/login.rs" "logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities" [(Command_env_set, true, "CODEX_AUTHAPI_BASE_URL:uri"); (Command_env_set, true, "CODEX_AGENT_IDENTITY_AUTHAPI_BASE_URL:uri"); (Command_env_set, true, "CODEX_AGENT_IDENTITY_JWKS_BASE_URL:ident"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, false, "const:CODEX_ACCESS_TOKEN_ENV_VAR")];
    le "cli/tests/login.rs" "logout_survives_enterprise_cleanup_failure_with_xaa_disabled" [(Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, false, "const:CODEX_ACCESS_TOKEN_ENV_VAR"); (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal"); (Command_env_set, false, "const:REVOKE_TOKEN_URL_OVERRIDE_ENV_VAR:format"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, false, "const:CODEX_ACCESS_TOKEN_ENV_VAR")];
    le "cli/tests/login.rs" "login_with_access_token_rejects_invalid_jwt" [];
    le "cli/tests/login.rs" "debug_prompt_input_follows_authenticated_attribution_setting" [(Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "OPENAI_API_KEY")];
    le "cli/tests/login.rs" "device_login_revokes_existing_auth_before_requesting_new_tokens" [(Command_env_set, false, "const:REVOKE_TOKEN_URL_OVERRIDE_ENV_VAR:format"); (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "OPENAI_API_KEY")];
    (* cli/tests/marketplace_add.rs *)
    le "cli/tests/marketplace_add.rs" "marketplace_add_git_source_cleans_staging_after_failures" [(Command_env_set, true, "GIT_CONFIG_COUNT:literal"); (Command_env_set, true, "GIT_CONFIG_KEY_0:ident"); (Command_env_set, true, "GIT_CONFIG_VALUE_0:ident"); (Command_env_set, true, "GIT_CONFIG_COUNT:literal"); (Command_env_set, true, "GIT_CONFIG_KEY_0:ident"); (Command_env_set, true, "GIT_CONFIG_VALUE_0:ident"); (Command_env_set, true, "GIT_CONFIG_COUNT:literal"); (Command_env_set, true, "GIT_CONFIG_KEY_0:ident"); (Command_env_set, true, "GIT_CONFIG_VALUE_0:ident")];
    le "cli/tests/marketplace_add.rs" "marketplace_add_local_directory_source" [];
    le "cli/tests/marketplace_add.rs" "marketplace_add_json_prints_add_outcome" [];
    le "cli/tests/marketplace_add.rs" "marketplace_add_rejects_local_manifest_file_source" [];
    le "cli/tests/marketplace_add.rs" "marketplace_add_rejects_sparse_for_local_directory_source" [];
    (* cli/tests/marketplace_remove.rs *)
    le "cli/tests/marketplace_remove.rs" "marketplace_remove_deletes_config_and_installed_root" [];
    le "cli/tests/marketplace_remove.rs" "marketplace_remove_json_prints_remove_outcome" [];
    le "cli/tests/marketplace_remove.rs" "marketplace_remove_rejects_unknown_marketplace" [];
    le "cli/tests/marketplace_remove.rs" "marketplace_remove_preserves_marketplace_referenced_by_session_config" [];
    (* cli/tests/marketplace_upgrade.rs *)
    le "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_runs_under_plugin" [];
    le "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_json_prints_upgrade_outcome" [];
    le "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_no_longer_runs_at_top_level" [];
    (* cli/tests/mcp_add_remove.rs *)
    le "cli/tests/mcp_add_remove.rs" "add_and_remove_server_updates_global_config" [];
    le "cli/tests/mcp_add_remove.rs" "npm_server_names_round_trip_through_cli" [];
    le "cli/tests/mcp_add_remove.rs" "disabled_oauth_store_skips_local_login_and_reports_skipped_logout" [];
    le "cli/tests/mcp_add_remove.rs" "add_and_login_discover_oauth_through_configured_http_proxy" [(Command_env_set, true, "HTTP_PROXY:uri"); (Command_env_set, true, "http_proxy:uri"); (Command_env_remove, true, "HTTPS_PROXY"); (Command_env_remove, true, "https_proxy"); (Command_env_remove, true, "ALL_PROXY"); (Command_env_remove, true, "all_proxy"); (Command_env_remove, true, "NO_PROXY"); (Command_env_remove, true, "no_proxy"); (Command_env_set, true, "HTTP_PROXY:uri"); (Command_env_set, true, "http_proxy:uri"); (Command_env_remove, true, "HTTPS_PROXY"); (Command_env_remove, true, "https_proxy"); (Command_env_remove, true, "ALL_PROXY"); (Command_env_remove, true, "all_proxy"); (Command_env_remove, true, "NO_PROXY"); (Command_env_remove, true, "no_proxy")];
    le "cli/tests/mcp_add_remove.rs" "profile_mcp_reports_legacy_profile_migration" [];
    le "cli/tests/mcp_add_remove.rs" "add_with_env_preserves_key_order_and_values" [];
    le "cli/tests/mcp_add_remove.rs" "add_streamable_http_without_manual_token" [];
    le "cli/tests/mcp_add_remove.rs" "add_rejects_blank_client_credentials_before_saving" [];
    le "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_custom_env_var" [];
    le "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_oauth_options" [];
    le "cli/tests/mcp_add_remove.rs" "add_persists_issuer_bound_callback_before_starting_oauth" [];
    le "cli/tests/mcp_add_remove.rs" "add_streamable_http_rejects_removed_flag" [];
    le "cli/tests/mcp_add_remove.rs" "add_cant_add_command_and_url" [];
    (* cli/tests/mcp_list.rs *)
    le "cli/tests/mcp_list.rs" "list_shows_empty_state" [];
    le "cli/tests/mcp_list.rs" "api_key_auth_exposes_api_curated_plugin_mcp_servers" [(Command_env_set, false, "const:CODEX_API_KEY_ENV_VAR:literal"); (Command_env_set, false, "const:CODEX_API_KEY_ENV_VAR:literal")];
    le "cli/tests/mcp_list.rs" "list_discovers_local_oauth_server_through_environment_proxy" [(Command_env_set, true, "HTTP_PROXY:ident"); (Command_env_set, true, "http_proxy:ident"); (Command_env_remove, true, "HTTPS_PROXY"); (Command_env_remove, true, "https_proxy"); (Command_env_remove, true, "ALL_PROXY"); (Command_env_remove, true, "all_proxy"); (Command_env_remove, true, "NO_PROXY"); (Command_env_remove, true, "no_proxy")];
    le "cli/tests/mcp_list.rs" "list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited" [(Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal")];
    le "cli/tests/mcp_list.rs" "list_with_macos_proxy_resolution_does_not_panic" [(Command_env_remove, true, "HTTP_PROXY"); (Command_env_remove, true, "http_proxy"); (Command_env_remove, true, "HTTPS_PROXY"); (Command_env_remove, true, "https_proxy"); (Command_env_remove, true, "ALL_PROXY"); (Command_env_remove, true, "all_proxy"); (Command_env_remove, true, "NO_PROXY"); (Command_env_remove, true, "no_proxy")];
    le "cli/tests/mcp_list.rs" "list_and_get_render_expected_output" [];
    le "cli/tests/mcp_list.rs" "get_reports_removal_scope_for_profile_servers" [];
    le "cli/tests/mcp_list.rs" "list_and_get_redact_http_headers_helper" [(Command_env_set, true, "MCP_TEST_PROXY:literal"); (Command_env_set, true, "MCP_TEST_PROXY:literal")];
    le "cli/tests/mcp_list.rs" "get_disabled_server_shows_single_line" [];
    (* cli/tests/mcp_login.rs *)
    le "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_and_saves_credentials" [];
    le "cli/tests/mcp_login.rs" "no_browser_prefers_challenge_scopes_for_preregistered_client" [];
    le "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_with_client_secret" [];
    le "cli/tests/mcp_login.rs" "add_persists_client_secret_for_subsequent_login_without_disclosure" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal")];
    le "cli/tests/mcp_login.rs" "no_browser_rejects_invalid_callbacks_without_exchanging_tokens" [];
    le "cli/tests/mcp_login.rs" "no_browser_accepts_http_callback_while_terminal_input_remains_open" [];
    le "cli/tests/mcp_login.rs" "no_browser_retries_rejected_discovered_scopes_with_pasteback" [];
    le "cli/tests/mcp_login.rs" "no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" [];
    (* cli/tests/migrate_nfs_db.rs *)
    le "cli/tests/migrate_nfs_db.rs" "migration_requires_consent_and_preserves_shared_database_mode" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, false, "const:SQLITE_HOME_ENV:path"); (Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, false, "const:SQLITE_HOME_ENV:path"); (Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, false, "const:SQLITE_HOME_ENV:path"); (Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, false, "const:SQLITE_HOME_ENV:path"); (Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, false, "const:SQLITE_HOME_ENV:path")];
    (* cli/tests/plugin_cli.rs *)
    le "cli/tests/plugin_cli.rs" "marketplace_list_shows_configured_marketplace_names" [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_json_prints_configured_marketplaces" [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_json_includes_configured_git_marketplace_source" [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_json_keys_configured_source_by_root" [(Command_env_set, true, "HOME:path")];
    le "cli/tests/plugin_cli.rs" "marketplace_list_includes_home_marketplace_when_present" [(Command_env_set, true, "HOME:path")];
    le "cli/tests/plugin_cli.rs" "marketplace_list_includes_root_when_plugins_are_filtered_out" [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_missing" [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_name_is_invalid" [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_local_marketplace_source_is_missing" [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_home_marketplace_is_malformed" [(Command_env_set, true, "HOME:path")];
    le "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed" [];
    le "cli/tests/plugin_cli.rs" "plugin_list_prints_plugins_in_a_table" [];
    le "cli/tests/plugin_cli.rs" "plugin_list_succeeds_when_stdout_closes_early" [];
    le "cli/tests/plugin_cli.rs" "plugin_list_json_succeeds_when_stdout_closes_early" [];
    le "cli/tests/plugin_cli.rs" "plugin_list_json_prints_available_plugins_when_requested" [];
    le "cli/tests/plugin_cli.rs" "plugin_list_json_includes_configured_git_marketplace_source" [];
    le "cli/tests/plugin_cli.rs" "plugin_list_json_prints_installed_plugins" [];
    le "cli/tests/plugin_cli.rs" "plugin_list_available_requires_json" [];
    le "cli/tests/plugin_cli.rs" "plugin_list_shows_installed_version_when_plugin_is_installed" [];
    le "cli/tests/plugin_cli.rs" "plugin_list_excludes_unconfigured_repo_local_marketplaces" [];
    le "cli/tests/plugin_cli.rs" "plugin_list_fails_when_configured_marketplace_snapshot_is_missing" [];
    le "cli/tests/plugin_cli.rs" "plugin_list_ignores_implicit_system_marketplace_roots_without_manifests" [(Command_env_set, true, "HOME:path"); (Command_env_set, true, "USERPROFILE:path")];
    le "cli/tests/plugin_cli.rs" "plugin_list_fails_for_custom_marketplace_under_system_root" [];
    le "cli/tests/plugin_cli.rs" "plugin_list_hides_version_for_cached_but_unconfigured_plugin" [];
    le "cli/tests/plugin_cli.rs" "plugin_add_and_remove_updates_installed_plugin_config" [];
    le "cli/tests/plugin_cli.rs" "plugin_add_json_prints_install_outcome" [];
    le "cli/tests/plugin_cli.rs" "plugin_remove_json_prints_remove_outcome" [];
    le "cli/tests/plugin_cli.rs" "plugin_add_rejects_unconfigured_repo_local_marketplaces" [];
    le "cli/tests/plugin_cli.rs" "plugin_add_fails_when_configured_marketplace_snapshot_is_malformed" [];
    le "cli/tests/plugin_cli.rs" "plugin_add_reinstalls_from_configured_marketplace_snapshot" [];
    le "cli/tests/plugin_cli.rs" "plugin_remove_works_after_marketplace_is_removed" [];
    le "cli/tests/plugin_cli.rs" "plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot" [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_list_json_reads_only_the_installed_inventory" [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_list_json_falls_back_to_catalog_for_missing_version" [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_listing_replaces_local_curated_catalog" [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_listing_preserves_local_curated_only_when_fetch_fails" [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_add_list_and_remove" [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_add_refreshes_cached_catalog_on_name_miss" [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_add_limits_catalog_refresh_without_mutation" [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_install_checks_policy_and_bundle_before_mutation" [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled" [];
    (* cli/tests/queue.rs *)
    le "cli/tests/queue.rs" "queue_submits_message_to_remote_app_server" [];
    le "cli/tests/queue.rs" "queue_succeeds_when_another_server_owns_the_thread" [];
    le "cli/tests/queue.rs" "queue_does_not_fallback_from_unsupported_explicit_remote" [];
    le "cli/tests/queue.rs" "queue_rejects_empty_message" [];
    le "cli/tests/queue.rs" "queue_rejects_unsupported_options" [(Command_env_set, true, "CODEX_HOME:path")];
    le "cli/tests/queue.rs" "exec_keeps_saved_approval_settings_for_local_and_remote" [(Command_env_set, true, "CODEX_HOME:path")];
    le "cli/tests/queue.rs" "remote_session_commands_with_workload_identity_use_server_auth" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, false, "const:OPENAI_FEDERATION_RULE_ID_ENV_VAR:literal"); (Command_env_set, false, "const:OPENAI_IDENTITY_TOKEN_FILE_ENV_VAR:path"); (Command_env_remove, true, "CODEX_QUEUE_SERVER_API_KEY"); (Command_env_remove, true, "CODEX_QUEUE_SERVER_API_KEY"); (Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, false, "const:OPENAI_FEDERATION_RULE_ID_ENV_VAR:literal"); (Command_env_set, false, "const:OPENAI_IDENTITY_TOKEN_FILE_ENV_VAR:path"); (Command_env_remove, true, "CODEX_QUEUE_SERVER_API_KEY")];
    le "cli/tests/queue.rs" "remote_exec_rejects_conflicting_endpoints" [(Command_env_remove, true, "CODEX_TEST_REMOTE_TOKEN")];
    le "cli/tests/queue.rs" "tui_session_commands_reject_conflicting_remotes_before_token_lookup" [(Command_env_remove, false, "const:MISSING_TOKEN")];
    le "cli/tests/queue.rs" "remote_session_commands_validate_config" [(Command_env_set, true, "CODEX_HOME:path")];
    le "cli/tests/queue.rs" "queue_rejects_local_daemon_that_does_not_support_queueing" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "CODEX_EXEC_SERVER_NOISE_ENVIRONMENT_ID:literal")];
    le "cli/tests/queue.rs" "queue_rejects_overrides_that_bypass_local_daemon" [];
    le "cli/tests/queue.rs" "queue_rejects_fallback_when_daemon_refuses_handshake" [];
    (* cli/tests/remote_exec.rs *)
    le "cli/tests/remote_exec.rs" "remote_exec_forwards_model_and_effort_and_preserves_omitted_settings" [];
    le "cli/tests/remote_exec.rs" "remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting" [(Command_env_set, true, "CODEX_HOME:path")];
    (* cli/tests/rollout_trace.rs *)
    le "cli/tests/rollout_trace.rs" "enabled_recording_cannot_silently_fail_to_start" [(Env_overrides, true, "CODEX_ROLLOUT_TRACE_ROOT")];
    le "cli/tests/rollout_trace.rs" "accepted_output_survives_success_and_stream_failure" [(Env_overrides, true, "CODEX_ROLLOUT_TRACE_ROOT")];
    le "cli/tests/rollout_trace.rs" "accepted_output_survives_interruption_and_shutdown" [(Env_overrides, true, "CODEX_ROLLOUT_TRACE_ROOT")];
    (* cli/tests/sandbox_cloud_config.rs *)
    le "cli/tests/sandbox_cloud_config.rs" "sandbox_fetches_and_enforces_cloud_managed_permission_profile" [];
    le "cli/tests/sandbox_cloud_config.rs" "sandbox_loads_cloud_provider_for_cua_style_invocation" [];
    le "cli/tests/sandbox_cloud_config.rs" "credential_masking_keeps_files_unchanged_without_file_opt_in" [(Command_env_set, true, "GH_TOKEN:ident"); (Command_env_remove, true, "GH_HOST")];
    le "cli/tests/sandbox_cloud_config.rs" "sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin" [(Process_env_read, true, "var_os:CODEX_TEST_REQUIRED_CREDENTIAL_PROJECTION_PARENT"); (Process_env_read, true, "var_os:CARGO_BIN_EXE_bwrap")];
    le "cli/tests/sandbox_cloud_config.rs" "conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential" [(Command_env_set, true, "CODEX_HOME:path")];
    (* cli/tests/sandbox_network_proxy.rs *)
    le "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_blocks_direct_loopback_access" [(Command_env_set, true, "CODEX_HOME:path")];
    le "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_allows_explicit_loopback_access" [(Command_env_set, true, "CODEX_HOME:path")];
    (* cli/tests/sandbox_tty.rs *)
    le "cli/tests/sandbox_tty.rs" "sandbox_blocks_terminal_input_injection" [(Process_env_read, true, "vars")];
    (* cli/tests/sandbox_uninstall.rs *)
    le "cli/tests/sandbox_uninstall.rs" "uninstall_help_and_invalid_arguments_preserve_user_data" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "CODEX_HOME:path")];
    (* cli/tests/shared_sandbox_launcher.rs *)
    le "cli/tests/shared_sandbox_launcher.rs" "terminal_resume_credentials_stay_out_of_sandbox_children" [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "OSC7577_TOKEN:literal"); (Command_env_set, true, "PROGRAM_RESUME_TOKEN:literal")];
    le "cli/tests/shared_sandbox_launcher.rs" "launcher_accepts_socket_backed_controller_stdio" [];
    le "cli/tests/shared_sandbox_launcher.rs" "helper_cwd_symlinks_do_not_skip_project_config" [];
    le "cli/tests/shared_sandbox_launcher.rs" "helpers_cannot_write_to_each_others_roots" [];
    le "cli/tests/shared_sandbox_launcher.rs" "stdin_backpressure_preserves_input" [];
    le "cli/tests/shared_sandbox_launcher.rs" "exited_ids_can_be_reused_immediately" [];
    le "cli/tests/shared_sandbox_launcher.rs" "exited_helper_preserves_output_without_waiting_for_its_descendant" [];
    le "cli/tests/shared_sandbox_launcher.rs" "invalid_request_exits_while_controller_stdin_is_open" [];
    le "cli/tests/shared_sandbox_launcher.rs" "controller_eof_stops_a_launcher_with_blocked_output" [];
    (* cli/tests/statsig_startup.rs *)
    le "cli/tests/statsig_startup.rs" "harness_startup_requests_statsig_evaluations" [(Env_macro, true, "option_env!:CODEX_BUNDLED_STATSIG_CLIENT_KEY"); (Command_env_remove, false, "dynamic:key"); (Command_env_set, true, "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED:literal"); (Command_env_set, true, "CODEX_HOME:ident"); (Command_env_set, true, "TERM:literal")];
    (* cli/tests/update.rs *)
    le "cli/tests/update.rs" "update_does_not_start_interactive_prompt" [];
    (* cli/tests/worktree.rs *)
    le "cli/tests/worktree.rs" "terminal_queries_reply_once_across_every_split" [];
    le "cli/tests/worktree.rs" "interactive_worktree_start_and_fork_bind_owner_before_turn" [];
    le "cli/tests/worktree.rs" "daemon_worktree_start_and_fork_bind_owner_before_turn" [];
    (* exec/tests/event_processor_with_json_output.rs *)
    le "exec/tests/event_processor_with_json_output.rs" "json_reports_tool_attempts_without_thread_items" [];
    le "exec/tests/event_processor_with_json_output.rs" "map_todo_items_preserves_text_and_completion_state" [];
    le "exec/tests/event_processor_with_json_output.rs" "session_configured_produces_thread_started_event" [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_started_emits_turn_started_event" [];
    le "exec/tests/event_processor_with_json_output.rs" "command_execution_started_and_completed_translate_to_thread_events" [];
    le "exec/tests/event_processor_with_json_output.rs" "empty_reasoning_items_are_ignored" [];
    le "exec/tests/event_processor_with_json_output.rs" "unsupported_items_do_not_consume_synthetic_ids" [];
    le "exec/tests/event_processor_with_json_output.rs" "reasoning_items_emit_summary_not_raw_content" [];
    le "exec/tests/event_processor_with_json_output.rs" "web_search_completion_preserves_query_and_action" [];
    le "exec/tests/event_processor_with_json_output.rs" "web_search_page_actions_and_results_survive_json_output" [];
    le "exec/tests/event_processor_with_json_output.rs" "web_search_start_and_completion_reuse_item_id" [];
    le "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_begin_and_end_emit_item_events" [];
    le "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_failure_sets_failed_status" [];
    le "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_defaults_arguments_and_preserves_structured_content" [];
    le "exec/tests/event_processor_with_json_output.rs" "collab_spawn_begin_and_end_emit_item_events" [];
    le "exec/tests/event_processor_with_json_output.rs" "file_change_completion_maps_change_kinds" [];
    le "exec/tests/event_processor_with_json_output.rs" "file_change_declined_maps_to_failed_status" [];
    le "exec/tests/event_processor_with_json_output.rs" "agent_message_item_preserves_phase_and_updates_final_message" [];
    le "exec/tests/event_processor_with_json_output.rs" "agent_message_item_started_is_ignored" [];
    le "exec/tests/event_processor_with_json_output.rs" "reasoning_item_completed_uses_synthetic_id" [];
    le "exec/tests/event_processor_with_json_output.rs" "warning_event_produces_error_item" [];
    le "exec/tests/event_processor_with_json_output.rs" "plan_update_emits_started_then_updated_then_completed" [];
    le "exec/tests/event_processor_with_json_output.rs" "plan_update_after_completion_starts_new_todo_list_with_new_id" [];
    le "exec/tests/event_processor_with_json_output.rs" "token_usage_update_is_emitted_on_turn_completion" [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_completion_recovers_final_message_from_turn_items" [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_completion_reconciles_started_items_from_turn_items" [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_completion_overwrites_stale_final_message_from_turn_items" [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_completion_preserves_streamed_final_message_without_repeating_it" [];
    le "exec/tests/event_processor_with_json_output.rs" "failed_turn_clears_stale_final_message" [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_completion_falls_back_to_final_plan_text" [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_failure_prefers_structured_error_message" [];
    le "exec/tests/event_processor_with_json_output.rs" "model_reroute_surfaces_as_error_item" [];
    (* exec/tests/suite/add_dir.rs *)
    le "exec/tests/suite/add_dir.rs" "accepts_add_dir_flag" [];
    le "exec/tests/suite/add_dir.rs" "accepts_multiple_add_dir_flags" [];
    (* exec/tests/suite/agents_md.rs *)
    le "exec/tests/suite/agents_md.rs" "exec_includes_workspace_agents_md_in_request" [];
    le "exec/tests/suite/agents_md.rs" "exec_prefers_workspace_agents_override_md" [];
    (* exec/tests/suite/apply_patch.rs *)
    le "exec/tests/suite/apply_patch.rs" "test_standalone_exec_cli_can_use_apply_patch" [];
    le "exec/tests/suite/apply_patch.rs" "test_apply_patch_tool" [];
    le "exec/tests/suite/apply_patch.rs" "human_output_prints_unchanged_turn_diff_once" [];
    le "exec/tests/suite/apply_patch.rs" "nested_apply_patch_alias_works_with_restricted_reads" [(Command_env_set, true, "HOME:home_path"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY")];
    le "exec/tests/suite/apply_patch.rs" "test_apply_patch_freeform_tool" [];
    le "exec/tests/suite/apply_patch.rs" "shutdown_flushes_completed_turn_and_file_diff" [(Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "CODEX_ANALYTICS_EVENTS_CAPTURE_FILE")];
    (* exec/tests/suite/approval_policy.rs *)
    le "exec/tests/suite/approval_policy.rs" "exec_resume_last_without_a_thread_uses_fresh_exec_policy" [];
    le "exec/tests/suite/approval_policy.rs" "exec_warns_about_human_approval_for_granular_policy" [];
    le "exec/tests/suite/approval_policy.rs" "exec_preserves_on_request_for_auto_review_config" [];
    le "exec/tests/suite/approval_policy.rs" "exec_approve_for_me_flag_sets_approval_mode_and_sandbox" [];
    le "exec/tests/suite/approval_policy.rs" "exec_bypass_preserves_never_for_auto_review_config" [];
    le "exec/tests/suite/approval_policy.rs" "exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" [];
    (* exec/tests/suite/auth_env.rs *)
    le "exec/tests/suite/auth_env.rs" "exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" [(Command_env_remove, false, "dynamic:key"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "OPENAI_API_KEY")];
    le "exec/tests/suite/auth_env.rs" "exec_uses_codex_api_key_env_var" [];
    le "exec/tests/suite/auth_env.rs" "exec_api_key_cannot_discard_stored_workspace_network_policy" [];
    le "exec/tests/suite/auth_env.rs" "exec_bootstrap_rejects_redirected_oauth_and_cloud_policy" [(Command_env_set, false, "const:REFRESH_TOKEN_URL_OVERRIDE_ENV_VAR:format")];
    (* exec/tests/suite/completion_backfill_tests.rs *)
    le "exec/tests/suite/completion_backfill_tests.rs" "ignores_unrelated_turn_completion_before_backfilling_primary_turn" [(Command_env_set, true, "RUST_LOG:ident")];
    le "exec/tests/suite/completion_backfill_tests.rs" "failed_review_target_ends_turn_with_git_error" [(Command_env_set, true, "GIT_DIR:cwd_path")];
    le "exec/tests/suite/completion_backfill_tests.rs" "failed_fork_recovers_only_its_own_turn" [(Command_env_set, true, "RUST_LOG:ident")];
    le "exec/tests/suite/completion_backfill_tests.rs" "follows_active_goal_until_final_answer" [];
    (* exec/tests/suite/cyber_access_program_tests.rs *)
    le "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_is_selected_per_turn" [];
    le "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_requires_a_supported_turn" [];
    (* exec/tests/suite/daybreak.rs *)
    le "exec/tests/suite/daybreak.rs" "exec_resolves_daybreak_for_api_keys_and_allows_an_off_override" [(Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN")];
    le "exec/tests/suite/daybreak.rs" "exec_rejects_daybreak_for_non_openai_provider" [(Command_env_remove, true, "CODEX_ACCESS_TOKEN")];
    le "exec/tests/suite/daybreak.rs" "exec_custom_provider_daybreak_uses_capability" [(Command_env_remove, true, "CODEX_ACCESS_TOKEN")];
    le "exec/tests/suite/daybreak.rs" "exec_command_auth_selects_daybreak_without_openai_sign_in" [(Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN")];
    le "exec/tests/suite/daybreak.rs" "exec_resumes_and_forks_the_saved_daybreak_choice" [(Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY")];
    le "exec/tests/suite/daybreak.rs" "exec_explicit_cyber_program_overrides_daybreak_for_one_turn" [(Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY")];
    le "exec/tests/suite/daybreak.rs" "exec_resume_override_does_not_change_a_standard_thread" [(Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY")];
    (* exec/tests/suite/ephemeral.rs *)
    le "exec/tests/suite/ephemeral.rs" "persists_rollout_file_by_default" [];
    le "exec/tests/suite/ephemeral.rs" "does_not_persist_rollout_file_in_ephemeral_mode" [];
    (* exec/tests/suite/hooks.rs *)
    le "exec/tests/suite/hooks.rs" "exec_hook_trust_bypass_runs_session_start_and_end_hooks" [];
    (* exec/tests/suite/mcp_required_exit.rs *)
    le "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_failure_is_reported_once_without_endpoint_credentials" [(Command_env_remove, true, "RUST_LOG")];
    le "exec/tests/suite/mcp_required_exit.rs" "failed_discovery_reports_the_initialize_status_once" [(Command_env_remove, true, "RUST_LOG")];
    le "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_pending_at_grace_is_reported" [(Command_env_remove, true, "RUST_LOG")];
    le "exec/tests/suite/mcp_required_exit.rs" "explicit_rust_log_preserves_http_mcp_worker_diagnostics" [(Command_env_set, true, "RUST_LOG:literal")];
    le "exec/tests/suite/mcp_required_exit.rs" "exits_non_zero_when_required_mcp_server_fails_to_initialize" [];
    (* exec/tests/suite/memories.rs *)
    le "exec/tests/suite/memories.rs" "memory_preference_overrides_the_profile_for_one_prompt" [];
    (* exec/tests/suite/originator.rs *)
    le "exec/tests/suite/originator.rs" "send_codex_exec_originator" [(Command_env_remove, false, "const:CODEX_INTERNAL_ORIGINATOR_OVERRIDE_ENV_VAR")];
    le "exec/tests/suite/originator.rs" "supports_originator_override" [(Command_env_set, true, "CODEX_INTERNAL_ORIGINATOR_OVERRIDE:literal")];
    (* exec/tests/suite/output_last_message.rs *)
    le "exec/tests/suite/output_last_message.rs" "human_output_to_redirected_stdout_prints_one_answer" [(Command_envs, false, "envs:get_envs")];
    le "exec/tests/suite/output_last_message.rs" "sandbox_link_cannot_redirect_this_or_the_next_invocation" [];
    le "exec/tests/suite/output_last_message.rs" "sigterm_interrupts_a_blocked_last_message_pipe" [(Command_envs, false, "envs:get_envs"); (Command_env_set, true, "RUST_LOG:literal")];
    (* exec/tests/suite/output_schema.rs *)
    le "exec/tests/suite/output_schema.rs" "exec_review_rejects_output_schema" [];
    le "exec/tests/suite/output_schema.rs" "exec_includes_output_schema_in_request" [];
    (* exec/tests/suite/prompt_stdin.rs *)
    le "exec/tests/suite/prompt_stdin.rs" "exec_appends_piped_stdin_to_prompt_argument" [];
    le "exec/tests/suite/prompt_stdin.rs" "exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" [];
    le "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_reads_stdin_as_the_prompt" [];
    le "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" [];
    le "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_rejects_empty_piped_stdin" [];
    le "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_rejects_empty_piped_stdin" [];
    (* exec/tests/suite/resume.rs *)
    le "exec/tests/suite/resume.rs" "exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate" [];
    le "exec/tests/suite/resume.rs" "exec_resume_last_appends_to_existing_file" [(Command_env_set, true, "RUST_LOG:literal")];
    le "exec/tests/suite/resume.rs" "exec_resume_last_repairs_rollout_missing_from_state_db" [];
    le "exec/tests/suite/resume.rs" "exec_resume_last_trusts_usable_state_db_candidate" [];
    le "exec/tests/suite/resume.rs" "exec_resume_last_skips_mismatched_state_db_candidate" [];
    le "exec/tests/suite/resume.rs" "exec_resume_last_accepts_prompt_after_flag_in_json_mode" [];
    le "exec/tests/suite/resume.rs" "exec_resume_last_respects_cwd_filter_and_all_flag" [];
    le "exec/tests/suite/resume.rs" "exec_resume_accepts_global_flags_after_subcommand" [];
    le "exec/tests/suite/resume.rs" "exec_resume_includes_output_schema_in_request" [];
    le "exec/tests/suite/resume.rs" "exec_resume_and_fork_append_piped_stdin_to_prompt" [];
    le "exec/tests/suite/resume.rs" "exec_resume_by_id_appends_to_existing_file" [];
    le "exec/tests/suite/resume.rs" "exec_oss_uses_the_provider_default_unless_a_model_is_requested" [(Command_env_set, true, "CODEX_OSS_BASE_URL:format")];
    le "exec/tests/suite/resume.rs" "exec_resume_enforces_read_only_on_first_shell_call" [];
    le "exec/tests/suite/resume.rs" "exec_resume_adds_only_requested_roots_to_saved_workspace" [];
    le "exec/tests/suite/resume.rs" "exec_resume_restores_unnamed_read_only_from_legacy_history" [];
    le "exec/tests/suite/resume.rs" "exec_resume_preserves_explicit_legacy_workspace_settings" [];
    le "exec/tests/suite/resume.rs" "exec_resume_preserves_cli_configuration_overrides" [];
    le "exec/tests/suite/resume.rs" "exec_resume_accepts_images_after_subcommand" [];
    le "exec/tests/suite/resume.rs" "exec_fork_rejects_turn_options_without_a_prompt" [];
    le "exec/tests/suite/resume.rs" "exec_fork_creates_distinct_threads_with_and_without_a_prompt" [(Command_envs, false, "envs:get_envs")];
    (* exec/tests/suite/sandbox.rs *)
    le "exec/tests/suite/sandbox.rs" "python_multiprocessing_lock_works_under_sandbox" [];
    le "exec/tests/suite/sandbox.rs" "python_getpwuid_works_under_sandbox" [];
    le "exec/tests/suite/sandbox.rs" "sandbox_distinguishes_command_and_policy_cwds" [];
    le "exec/tests/suite/sandbox.rs" "sandbox_blocks_first_time_dot_codex_creation" [];
    le "exec/tests/suite/sandbox.rs" "allow_unix_socketpair_recvfrom" [];
    (* exec/tests/suite/seatbelt.rs *)
    le "exec/tests/suite/seatbelt.rs" "codex_home_symlink_opt_out_uses_loaded_user_config" [(Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_set, true, "CODEX_HOME:ident")];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_enforces_brace_alternation_and_escaped_deny_globs" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_dynamic_glob_ancestors" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_deny_globs_block_writes_to_existing_and_new_files" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_standard_profiles_preserve_expected_filesystem_access" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_globstar_protects_files_and_ancestors_at_every_depth" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_brace_alternatives_with_slashes_protect_each_branch" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_protects_directory_trees_created_after_policy_application" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_ancestor_moves_across_writable_roots" [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_creating_files_matched_by_denied_globs" [];
    (* exec/tests/suite/server_error_exit.rs *)
    le "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_json_stdout" [];
    le "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_human_stderr" [];
    le "exec/tests/suite/server_error_exit.rs" "nonblocking_output_delivers_the_whole_message_once" [];
    le "exec/tests/suite/server_error_exit.rs" "exits_non_zero_when_server_reports_error" [];
    le "exec/tests/suite/server_error_exit.rs" "gateway_spend_limit_sanitizes_only_human_output" [];
    (* exec/tests/suite/worktree.rs *)
    le "exec/tests/suite/worktree.rs" "worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume" [(Command_env_remove, false, "dynamic:key"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY"); (Command_env_remove, true, "CODEX_ACCESS_TOKEN")];
    le "exec/tests/suite/worktree.rs" "rejected_thread_start_reports_the_unbound_checkout" [(Command_envs, false, "envs:get_envs")];
    le "exec/tests/suite/worktree.rs" "worktree_rejects_remote_defaults_before_allocation" [(Command_env_set, true, "CODEX_EXEC_SERVER_URL:literal")];
    le "exec/tests/suite/worktree.rs" "worktree_rejects_ignored_config_before_allocation" [];
  ]

let live_environment_case_count =
  List.length live_environment_cases

let key file name = file ^ "\000" ^ name

let live_environment_keys =
  List.sort String.compare
    (List.map (fun c -> key c.le_file c.le_name)
       live_environment_cases)

module Outcomes = Codex_cli_doctor_integration_exec_outcomes

let domain_of c =
  List.assoc_opt (key c.le_file c.le_name)
    (List.map
       (fun o ->
         (key o.Outcomes.lc_file o.Outcomes.lc_name,
          o.Outcomes.lc_domain))
       Outcomes.live_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of c = Some domain then
          List.length c.le_entries
        else 0)
    0 live_environment_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of c = Some domain && c.le_entries <> [])
       live_environment_cases)

let all_entries =
  List.concat_map (fun c -> c.le_entries)
    live_environment_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _) -> k = kind)
           c.le_entries)
       live_environment_cases)

let detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d) -> k = kind && d = detail)
       all_entries)

let flagged_count kind =
  List.length
    (List.filter (fun (k, q, _) -> k = kind && q)
       all_entries)

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind ->
             List.exists (fun (k, _, _) -> k = kind)
               c.le_entries)
           kinds)
       live_environment_cases)

let has_suffix suffix s =
  String.length s >= String.length suffix
  && String.sub s
       (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let live_environment_goldens_check () =
  [
    ("424 live environment-surface cases",
     live_environment_case_count = 424);
    ( "environment set equals round-2 live registry exactly",
      live_environment_keys
      = List.sort String.compare
          (Outcomes.cli_keys @ Outcomes.exec_keys) );
    ( "373 entries in 128 cases, 296 without",
      List.length all_entries = 373
      && List.length
           (List.filter
              (fun c -> c.le_entries <> [])
              live_environment_cases)
         = 128
      && List.length
           (List.filter
              (fun c -> c.le_entries = [])
              live_environment_cases)
         = 296 );
    ( "42 doctor, 268 integration, 63 exec entries",
      domain_entries Outcomes.Doctor_case = 42
      && domain_entries Outcomes.Integration_case = 268
      && domain_entries Outcomes.Exec_case = 63 );
    ( "7 doctor, 92 integration, 29 exec cases with entries",
      domain_cases Outcomes.Doctor_case = 7
      && domain_cases Outcomes.Integration_case = 92
      && domain_cases Outcomes.Exec_case = 29 );
    ( "max 17 entries in one case",
      List.fold_left
        (fun acc c -> max acc (List.length c.le_entries))
        0 live_environment_cases
      = 17 );
    ( "201 command env sets in 97 cases, 184 literal keys",
      kind_count Command_env_set = 201
      && kind_cases Command_env_set = 97
      && flagged_count Command_env_set = 184
      && detail_count Command_env_set "CODEX_HOME:path" = 44
      && detail_count Command_env_set "CODEX_HOME:ident" = 6
      && detail_count Command_env_set "NO_PROXY:literal" = 16
      && detail_count Command_env_set "no_proxy:literal" = 16
      && detail_count Command_env_set "TERM:literal" = 13
      && detail_count Command_env_set
           "const:SQLITE_HOME_ENV:path"
         = 5
      && detail_count Command_env_set "CODEX_API_KEY:literal"
         = 5 );
    ( "set value forms: literal 89, path 63, ident 30, uri 10",
      List.length
        (List.filter
           (fun (k, _, d) ->
             k = Command_env_set && has_suffix ":literal" d)
           all_entries)
      = 89
      && List.length
           (List.filter
              (fun (k, _, d) ->
                k = Command_env_set && has_suffix ":path" d)
              all_entries)
         = 63
      && List.length
           (List.filter
              (fun (k, _, d) ->
                k = Command_env_set && has_suffix ":ident" d)
              all_entries)
         = 30
      && List.length
           (List.filter
              (fun (k, _, d) ->
                k = Command_env_set && has_suffix ":uri" d)
              all_entries)
         = 10
      && List.length
           (List.filter
              (fun (k, _, d) ->
                k = Command_env_set && has_suffix ":format" d)
              all_entries)
         = 7 );
    ( "134 env removals in 47 cases, credential trio pinned",
      kind_count Command_env_remove = 134
      && kind_cases Command_env_remove = 47
      && flagged_count Command_env_remove = 118
      && detail_count Command_env_remove "CODEX_ACCESS_TOKEN"
         = 25
      && detail_count Command_env_remove "OPENAI_API_KEY" = 23
      && detail_count Command_env_remove "CODEX_API_KEY" = 21
      && detail_count Command_env_remove "RUST_LOG" = 5
      && detail_count Command_env_remove
           "const:CODEX_ACCESS_TOKEN_ENV_VAR"
         = 5
      && detail_count Command_env_remove "dynamic:key" = 3
      && detail_count Command_env_remove "HTTPS_PROXY" = 4
      && detail_count Command_env_remove "all_proxy" = 4 );
    ( "22 override tuple keys in 5 cases, all literal",
      kind_count Env_overrides = 22
      && kind_cases Env_overrides = 5
      && flagged_count Env_overrides = 22
      && detail_count Env_overrides "CODEX_ROLLOUT_TRACE_ROOT"
         = 3
      && detail_count Env_overrides "TMUX_PANE" = 1
      && detail_count Env_overrides "ZELLIJ_VERSION" = 1 );
    ( "4 bulk envs forwards, all envs:get_envs",
      kind_count Command_envs = 4
      && kind_cases Command_envs = 4
      && detail_count Command_envs "envs:get_envs" = 4
      && flagged_count Command_envs = 0 );
    ( "9 process env reads in 7 cases, all std:: qualified",
      kind_count Process_env_read = 9
      && kind_cases Process_env_read = 7
      && flagged_count Process_env_read = 9
      && detail_count Process_env_read "vars" = 2
      && detail_count Process_env_read "split_paths" = 1
      && detail_count Process_env_read "var:PATH" = 1
      && detail_count Process_env_read "var_os:const:CHILD"
         = 1
      && detail_count Process_env_read
           "var_os:CARGO_BIN_EXE_bwrap"
         = 1 );
    ( "3 env macros in 3 cases, 1 option_env!",
      kind_count Env_macro = 3 && kind_cases Env_macro = 3
      && flagged_count Env_macro = 1
      && detail_count Env_macro "env!:CARGO_PKG_VERSION" = 2
      && detail_count Env_macro
           "option_env!:CODEX_BUNDLED_STATSIG_CLIENT_KEY"
         = 1 );
    ( "cross-kind overlaps pinned",
      cases_with [ Command_env_set; Command_env_remove ] = 29
      && cases_with [ Command_env_set; Env_overrides ] = 1
      && List.length
           (List.filter
              (fun c ->
                let ds =
                  List.map (fun (_, _, d) -> d) c.le_entries
                in
                List.mem "NO_PROXY:literal" ds
                && List.mem "no_proxy:literal" ds)
              live_environment_cases)
         = 14
      && List.length
           (List.filter
              (fun c ->
                let ds =
                  List.map
                    (fun (k, _, d) ->
                      if k = Command_env_remove then d else "")
                    c.le_entries
                in
                List.mem "CODEX_ACCESS_TOKEN" ds
                && List.mem "OPENAI_API_KEY" ds
                && List.mem "CODEX_API_KEY" ds)
              live_environment_cases)
         = 12 );
    ( "detail shapes bounded: printable ASCII, at most 59 chars",
      List.for_all
        (fun (_, _, d) ->
          d <> "" && String.length d <= 59
          && String.for_all
               (fun ch -> ch >= ' ' && ch <= '~')
               d)
        all_entries );
  ]

