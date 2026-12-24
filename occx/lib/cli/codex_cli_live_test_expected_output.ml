(* Cli completeness deepening round 6: doctor /
   integration / exec live-test expected-output
   surface (2026-12-24; upstream 52baeae).

   Remaining untranscribed cli surface was 0; round
   5 pinned what the 424 live cases (doctor 18 +
   integration 270 + exec 136) feed the binary, but
   not the literal output text each case then
   expects to see (or not see).  This module
   transcribes that expected-output surface 1:1
   per case, in body order, re-extracted
   independently from the upstream bodies anchored
   by the round-2 registry spans (string/comment/
   raw-string aware; the extracted (file, name) set
   equals the round-2 registry exactly, 424 cases,
   no duplicates): every contains / starts_with /
   ends_with test in a case body whose argument is
   a string literal (or a format! template, kept
   verbatim with its captures), whether it sits in
   an assert arm, an assert_cmd .stdout()/.stderr()
   predicate (bare or predicate::str:: contains,
   receiver resolved to the channel), a branch
   condition or a request filter.  301 literal
   entries in 161 cases (doctor 17 in 11 cases,
   integration 217 in 111, exec 67 in 39; max 21
   in list_and_get_render_expected_output), the
   other 263 cases expecting output only through
   snapshots, equality arms or shared helpers.

   - Contains 269 in 143 cases, Starts_with 24 in
     16, Ends_with 8 in 7.  44 entries are negated
     (43 contains, 1 ends_with; [!] before the
     receiver or a trailing .not() on the
     predicate) across 30 cases: the must-not-print
     surface, including the redaction markers.
   - Receiver is the tested expression's terminal
     identifier, transcribed verbatim: stderr 127,
     stdout 92 (219 channel entries in all), line
     28, config 11, text/message 5 each, error 4,
     args 3, callback_response/chunk/output/prompt/
     context 2 each, and 10 singletons; 24 distinct
     receivers.  The 6 [expr] receivers are call
     expressions (url.path().ends_with(..) x5,
     format!(..).contains(..) x1).  Channel
     receivers also absorb the
     String::from_utf8[_lossy](&output.stdout)
     spellings, resolved to stdout/stderr.
   - 9 entries are format! templates (all contains,
     each carrying a {capture}); the other 292 are
     plain literals.  248 distinct values, none
     empty, none non-ASCII, 2 embedding a newline,
     2 a tab, 3 an ESC byte (terminal queries),
     longest 143 chars; most repeated are
     "stdin is not a terminal", "approval:
     on-request" and "sandbox: " (4 each).
   - Dynamic arguments (constants, variables,
     expected_* bindings) are counted per case, not
     guessed: 71 in 43 cases (integration 38, exec
     33, doctor 0; contains 67, starts_with 4,
     ends_with 0), reconciling the raw body census
     372 = 301 literal + 71 dynamic (216 method
     calls + 156 bare/predicate contains).  21
     cases carry both literal and dynamic entries,
     241 carry neither.  Helper-body expectations
     outside the 424 case spans are not counted,
     matching rounds 2/4/5.

   Goldens cross-check the row set against the
   round-2 live registry (exact set equality), pin
   every aggregate and per-domain split above, and
   bound value shapes (no empty or non-ASCII
   literal, format templates carry a capture,
   receivers are identifiers or [expr]), so the
   transcriptions cannot drift.  Nothing here
   executes a process; live replay of the 424
   stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (expected-output data is upstream
   semantics copied 1:1; the only secret-shaped
   literals are the dummy must-not-print markers
   the cases themselves assert absent). *)

type expected_op = Contains | Starts_with | Ends_with

type live_expected_case = {
  le_file : string;
  le_name : string;
  le_dyn : int;
      (* contains/starts_with/ends_with tests whose
         argument is not a literal or format!
         template *)
  le_entries :
    (expected_op * string * bool * bool * string) list;
      (* op, receiver, negated, format-template,
         expected literal, in body order *)
}

let le file name dyn entries =
  { le_file = file; le_name = name; le_dyn = dyn; le_entries = entries }

let live_expected_cases =
  [
    le "cli/tests/app_server.rs" "strict_config_rejects_unknown_config_fields_for_app_server" 0 [(Contains, "stderr", false, false, "unknown configuration field")];
    le "cli/tests/app_server.rs" "startup_helpers_report_unknown_overrides_as_json" 0 [];
    le "cli/tests/app_server.rs" "app_server_preserves_config_overrides_across_subcommand" 0 [(Contains, "stdout", false, false, "Invalid override (missing '='): missing-equals")];
    le "cli/tests/app_server.rs" "agents_accept_interactive_configuration_overrides" 0 [(Contains, "stderr", false, false, "stdin is not a terminal")];
    le "cli/tests/app_server.rs" "agents_reject_inputs_that_cannot_be_applied" 1 [];
    le "cli/tests/app_server.rs" "app_server_respects_nonempty_log_filters_for_migration_warnings" 0 [(Contains, "stderr", false, false, "Use --log-dir <DIR>.")];
    le "cli/tests/app_server.rs" "app_server_emits_json_info_events" 0 [];
    le "cli/tests/app_server.rs" "managed_daemon_rejects_the_server_login_method" 0 [(Contains, "stderr", false, false, "server startup flags require a direct")];
    le "cli/tests/app_server.rs" "app_server_loads_the_catalog_relative_to_the_launch_directory" 0 [(Contains, "stdout", false, false, "must contain at least one model")];
    le "cli/tests/app_server.rs" "app_server_selects_a_configured_model_provider" 0 [];
    le "cli/tests/app_server.rs" "app_server_uses_the_selected_credential_store_in_startup_config" 0 [];
    le "cli/tests/app_server.rs" "app_server_log_dir_is_relative_to_the_launch_directory" 0 [(Contains, "stderr", false, false, "\"message\":\"-c/--config for log_dir is deprecated. Use --log-dir <DIR>.\"")];
    le "cli/tests/app_server.rs" "app_server_warns_when_explicit_log_dir_is_a_file" 0 [(Contains, "stderr", false, false, "\"event.name\":\"diagnostic_database_unavailable\"")];
    le "cli/tests/app_server.rs" "tui_without_daemon_explains_log_dir_paths_without_a_restart" 0 [(Contains, "stderr", false, false, "-c/--config is deprecated for log_dir."); (Contains, "stderr", false, false, "Save defaults in config.toml"); (Contains, "stderr", false, false, "Use an absolute path for log_dir."); (Contains, "stderr", false, false, "Relative paths start in the folder containing config.toml."); (Contains, "stderr", false, false, "restart the Codex background server")];
    le "cli/tests/app_server.rs" "tui_groups_model_and_file_guidance_into_one_warning" 0 [(Contains, "line", false, false, "-c/--config"); (Contains, "line", false, false, "deprecated")];
    le "cli/tests/app_server.rs" "exec_explains_how_to_keep_the_same_paths" 0 [(Contains, "stderr", false, false, "Use an absolute path to keep the same location."); (Contains, "stderr", false, false, "directory containing config.toml"); (Contains, "stderr", false, false, "takes precedence over --profile NAME."); (Contains, "stderr", false, false, "To override that catalog, keep using -c for now.")];
    le "cli/tests/app_server.rs" "app_server_keeps_sqlite_logs_in_overridden_sqlite_home" 0 [];
    le "cli/tests/app_server.rs" "app_server_preserves_the_existing_sqlite_logs_symlink" 0 [];
    le "cli/tests/app_server.rs" "print_startup_config_preserves_project_login_restrictions" 0 [];
    le "cli/tests/app_server.rs" "print_startup_config_rejects_sign_out_with_environment_access_token" 0 [];
    le "cli/tests/app_server.rs" "print_startup_config_validates_configuration" 1 [];
    le "cli/tests/app_server.rs" "print_startup_config_is_independent_of_a_locked_history_database" 0 [];
    le "cli/tests/app_server_daemon.rs" "managed_daemon_restarts_from_deleted_working_directory" 0 [];
    le "cli/tests/app_server_daemon.rs" "bootstrap_updater_is_ready_in_deep_codex_home" 0 [];
    le "cli/tests/app_server_daemon.rs" "bootstrap_reports_updater_bind_failure" 0 [];
    le "cli/tests/app_server_daemon.rs" "start_applies_feature_overrides_only_when_launching" 0 [];
    le "cli/tests/app_server_daemon.rs" "explicit_restart_applies_feature_overrides_and_preserves_saved_settings" 0 [];
    le "cli/tests/app_server_daemon.rs" "managed_identity_survives_locale_and_timezone_changes" 0 [];
    le "cli/tests/app_server_daemon.rs" "package_ownership_check_does_not_start_an_updater" 0 [];
    le "cli/tests/app_server_daemon.rs" "managed_starts_ensure_one_updater_and_recover_a_missing_one" 0 [];
    le "cli/tests/app_server_daemon.rs" "managed_start_succeeds_when_updater_record_is_invalid" 0 [];
    le "cli/tests/app_server_daemon.rs" "wall_clock_shift_keeps_server_and_updater_managed" 0 [];
    le "cli/tests/app_server_daemon.rs" "managed_daemon_and_updater_start_with_busybox_ps" 0 [];
    le "cli/tests/app_server_daemon.rs" "managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin" 1 [];
    le "cli/tests/app_server_daemon.rs" "restart_applies_saved_updater_preference" 0 [];
    le "cli/tests/app_server_daemon.rs" "unmanaged_app_server_does_not_launch_updater" 0 [];
    le "cli/tests/app_server_daemon.rs" "manual_update_rejects_an_unowned_installation" 0 [];
    le "cli/tests/app_server_daemon/package.rs" "packaged_daemon_start_and_explicit_replacement" 0 [];
    le "cli/tests/app_server_daemon/package.rs" "packaged_daemon_restart_seeds_local_package" 0 [];
    le "cli/tests/app_server_daemon/package.rs" "packaged_daemon_bootstrap_seeds_local_package" 0 [];
    le "cli/tests/app_server_daemon/package.rs" "packaged_daemon_explicit_replacement_migrates_running_legacy" 0 [];
    le "cli/tests/app_server_daemon_windows.rs" "winget_package_starts_and_reselects_daemon" 0 [];
    le "cli/tests/app_server_proxy.rs" "pipes_stdin_and_stdout_through_socket" 0 [];
    le "cli/tests/arg0_dispatch.rs" "fd_launch_dispatches_to_linux_sandbox" 0 [(Contains, "stdout", false, false, "--sandbox-policy-cwd")];
    le "cli/tests/cloud_config.rs" "list_and_get_resolve_cloud_managed_mcp_without_writing_user_config" 0 [];
    le "cli/tests/cloud_config.rs" "login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials" 0 [(Starts_with, "line", false, false, "http://"); (Starts_with, "line", false, false, "https://"); (Starts_with, "callback_response", false, false, "HTTP/1.1 200"); (Starts_with, "callback_response", false, false, "HTTP/1.0 200"); (Contains, "line", false, false, "Successfully logged in to MCP server 'managed-slack'."); (Contains, "stdout", false, false, "Removed OAuth credentials for 'managed-slack'.")];
    le "cli/tests/cloud_config.rs" "add_and_remove_preserve_cloud_managed_resources" 0 [(Contains, "stderr", false, false, "marketplace `managed` is configured in enterprise-managed (Managed resources, managed-config); remove it from that configuration source instead"); (Contains, "stdout", false, false, "No MCP server named 'managed-slack' found.")];
    le "cli/tests/cloud_config.rs" "tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection" 1 [];
    le "cli/tests/cloud_config.rs" "startup_config_loads_managed_policy_or_reports_cloud_failure" 0 [];
    le "cli/tests/cloud_config.rs" "startup_config_sign_out_reloads_policy_without_starting_runtime" 0 [];
    le "cli/tests/cloud_config.rs" "supplied_tokens_fetch_managed_policy_for_consumption_workspaces" 0 [];
    le "cli/tests/cloud_config.rs" "remote_exec_server_loads_cloud_provider_with_chatgpt_auth" 0 [];
    le "cli/tests/cloud_config.rs" "remote_exec_server_api_key_skips_chatgpt_cloud_config" 0 [];
    le "cli/tests/cloud_config.rs" "remote_exec_server_cloud_policy_denies_registration" 0 [];
    le "cli/tests/daemon_startup.rs" "auto_daemon_start_attaches_to_shared_server" 0 [];
    le "cli/tests/daemon_startup.rs" "terminal_resume_reports_the_native_executable_and_clears_on_quit" 0 [];
    le "cli/tests/daemon_startup.rs" "agents_can_offer_restart_for_managed_daemon" 0 [];
    le "cli/tests/daemon_startup.rs" "agents_no_daemon_uses_embedded_even_with_a_running_daemon" 0 [];
    le "cli/tests/daemon_startup.rs" "signed_out_custom_oss_provider_skips_a_running_daemon" 0 [];
    le "cli/tests/daemon_startup.rs" "signed_out_configured_oss_provider_skips_daemon_auto_start" 0 [];
    le "cli/tests/daemon_startup.rs" "agents_defers_launch_directory_trust_until_starting_a_task" 0 [];
    le "cli/tests/daemon_startup.rs" "agents_cancels_folder_consent_when_daemon_restarts" 0 [];
    le "cli/tests/daemon_startup.rs" "startup_folder_consent_explains_connection_loss" 0 [];
    le "cli/tests/daemon_startup.rs" "discovered_managed_daemon_can_restart_with_auto_start_disabled" 0 [];
    le "cli/tests/daemon_startup.rs" "incompatible_daemon_can_cancel" 0 [];
    le "cli/tests/daemon_startup.rs" "incompatible_daemon_can_run_embedded" 0 [];
    le "cli/tests/daemon_startup.rs" "incompatible_daemon_can_restart_with_confirmed_settings" 0 [];
    le "cli/tests/daemon_startup.rs" "fresh_daemon_requires_confirmation_to_disable_shared_features" 0 [];
    le "cli/tests/daemon_startup.rs" "stopped_daemon_requires_confirmation_to_disable_persisted_features" 0 [];
    le "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_resume_picker" 0 [];
    le "cli/tests/daemon_startup.rs" "missing_resume_prints_the_migration_hint_once_before_the_error" 0 [];
    le "cli/tests/daemon_startup.rs" "database_recovery_prints_the_migration_hint_once_before_the_error" 0 [];
    le "cli/tests/daemon_startup.rs" "add_dir_failure_prints_the_migration_hint_once_before_exiting" 0 [];
    le "cli/tests/daemon_startup.rs" "resume_picker_escape_preserves_approve_for_me" 0 [];
    le "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_fork_picker" 0 [];
    le "cli/tests/daemon_startup.rs" "daemon_auto_start_preserves_bedrock_onboarding" 0 [];
    le "cli/tests/daemon_startup.rs" "elevated_local_tui_uses_embedded_without_starting_daemon" 0 [(Contains, "stderr", false, false, "non-elevated terminal")];
    le "cli/tests/daemon_startup.rs" "restrictive_launcher_uses_embedded_if_daemon_cannot_start" 0 [];
    le "cli/tests/daemon_startup.rs" "bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" 0 [];
    le "cli/tests/daemon_telemetry.rs" "foreground_update_honors_metrics_exporter_and_reports_unconfirmed" 0 [];
    le "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_state_and_removes_memory_dir" 0 [(Contains, "stdout", false, false, "Cleared memory state")];
    le "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_memories_db_without_state_db" 0 [(Contains, "stdout", false, false, "Cleared memory state")];
    le "cli/tests/debug_models.rs" "debug_models_bundled_prints_json" 0 [];
    le "cli/tests/debug_models.rs" "debug_models_default_prints_json_without_auth" 0 [];
    le "cli/tests/delete.rs" "missing_session_fails_before_delete_confirmation" 0 [(Contains, "stderr", false, false, "No active or archived session found matching"); (Contains, "stderr", true, false, "cannot confirm")];
    le "cli/tests/doctor_enterprise_network.rs" "network_only_selects_checks_without_database_or_mcp_scans" 0 [];
    le "cli/tests/doctor_enterprise_network.rs" "network_only_reports_recoverable_config_warnings_and_effective_config" 0 [(Starts_with, "warning", false, false, "Ignoring invalid `otel.span_attributes` config")];
    le "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_does_not_guess_probe_targets" 0 [(Contains, "stdout", true, false, "sk-config-credential-fixture")];
    le "cli/tests/doctor_enterprise_network.rs" "network_only_human_output" 0 [];
    le "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_human_output" 0 [(Contains, "stdout", true, false, "sk-config-credential-fixture")];
    le "cli/tests/doctor_enterprise_network.rs" "doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements" 0 [(Contains, "stdout", true, false, "doctor-secret"); (Contains, "stdout", true, false, "private-doctor-control")];
    le "cli/tests/doctor_enterprise_network.rs" "invalid_custom_ca_falls_back_to_system_roots" 0 [(Ends_with, "detail", false, false, "reachable (HTTP 200)")];
    le "cli/tests/doctor_enterprise_network.rs" "doctor_reports_macos_system_proxy_configuration_and_policy" 0 [];
    le "cli/tests/doctor_path_safety.rs" "startup_and_doctor_do_not_execute_path_helpers" 0 [];
    le "cli/tests/doctor_path_safety.rs" "non_interactive_dumb_terminal_preserves_other_doctor_failures" 0 [];
    le "cli/tests/doctor_path_safety.rs" "doctor_reports_failed_database_paths" 0 [(Starts_with, "line", false, false, "  [XX] state "); (Starts_with, "line", false, false, "    -> Move the damaged SQLite database aside")];
    le "cli/tests/doctor_path_safety.rs" "doctor_redacts_failed_database_paths_in_json" 0 [(Contains, "stdout", true, false, "doctor-secret-sqlite")];
    le "cli/tests/doctor_path_safety.rs" "doctor_reports_only_safe_config_error_metadata" 0 [(Contains, "stdout", true, false, "doctor-test-credential"); (Contains, "stdout", true, false, "sk-proj-ABC123example")];
    le "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_tui_mode" 0 [];
    le "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_filesystem_paths" 0 [(Ends_with, "key", true, false, " latency")];
    le "cli/tests/doctor_path_safety.rs" "filesystem_probe_does_not_load_configuration" 0 [];
    le "cli/tests/doctor_path_safety.rs" "interactive_tmux_startup_does_not_execute_workspace_helpers" 0 [(Contains, "chunk", false, false, "\027[6n"); (Contains, "chunk", false, false, "\027[c"); (Contains, "text", false, false, "Trustthisfolder?"); (Contains, "output", false, false, "\027[>5u")];
    le "cli/tests/doctor_path_safety.rs" "feedback_with_logs_does_not_execute_path_helpers" 0 [(Contains, "message", false, false, "failed to upload feedback")];
    le "cli/tests/exec_mcp_shutdown.rs" "exec_cleans_up_stdio_mcp_grandchildren" 0 [(Contains, "stderr", false, false, "required MCP servers failed to initialize: wrapped")];
    le "cli/tests/exec_server.rs" "strict_config_rejects_unknown_config_fields_for_exec_server" 0 [(Contains, "stderr", false, false, "unknown configuration field")];
    le "cli/tests/exec_server.rs" "local_exec_server_ignores_invalid_config_without_strict_config" 0 [(Contains, "stderr", true, false, "not valid toml")];
    le "cli/tests/exec_server.rs" "local_exec_server_projects_global_mxc_preference" 0 [];
    le "cli/tests/exec_server.rs" "local_exec_server_accepts_concurrent_requests_flag" 0 [];
    le "cli/tests/exec_server.rs" "local_exec_server_allows_disabled_parent_lifetime_environment_variable" 0 [];
    le "cli/tests/exec_server.rs" "remote_exec_server_pat_follows_stored_rotation" 0 [];
    le "cli/tests/exec_server.rs" "remote_exec_server_pat_rejects_account_switch" 0 [];
    le "cli/tests/exec_server.rs" "remote_exec_server_pat_stops_using_removed_credentials" 0 [];
    le "cli/tests/exec_server.rs" "remote_exec_server_pat_reuses_metadata_during_authapi_outage" 0 [];
    le "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_outage" 0 [];
    le "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_timeout" 0 [];
    le "cli/tests/exec_server.rs" "remote_exec_server_gracefully_stops_when_parent_stdin_closes" 0 [(Ends_with, "expr", false, false, "/register")];
    le "cli/tests/exec_server.rs" "forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand" 0 [(Contains, "stderr", false, false, "--registration-bearer-stdin cannot be used with --executor-credential-stdin")];
    le "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" 2 [];
    le "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_never_fall_back_for_another_environment" 0 [(Contains, "stderr", false, false, "different environment"); (Contains, "stderr", true, false, "never-print-this-scoped-token")];
    le "cli/tests/exec_server.rs" "local_exec_server_flushes_telemetry_on_stdio_disconnect" 0 [];
    le "cli/tests/exec_server.rs" "local_exec_server_exits_successfully_on_sigterm" 0 [(Starts_with, "listen_url", false, false, "ws://127.0.0.1:"); (Starts_with, "response", false, false, "HTTP/1.1 200")];
    le "cli/tests/exec_server/auth_refresh_tests.rs" "executor_startup_rejects_agent_identity_before_cloud_config" 0 [(Contains, "stderr", false, false, "requires ChatGPT authentication or API key authentication")];
    le "cli/tests/exec_server/auth_refresh_tests.rs" "noise_executor_refreshes_on_401_and_reloads_rotated_credentials" 0 [];
    le "cli/tests/exec_server/pid_namespace_tests.rs" "pid_inheritance_is_startup_only_for_process_and_filesystem_helpers" 0 [];
    le "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_gates_rpc_connections" 0 [(Starts_with, "line", false, false, "ws://")];
    le "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_inapplicable_transports" 1 [];
    le "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_invalid_configuration" 1 [];
    le "cli/tests/exec_server_websocket_auth.rs" "app_server_executor_auth_supports_tokens_and_legacy_configuration" 0 [(Starts_with, "line", false, false, "ws://"); (Contains, "expr", true, false, "private-token")];
    le "cli/tests/execpolicy.rs" "execpolicy_check_matches_expected_json" 0 [];
    le "cli/tests/execpolicy.rs" "execpolicy_check_includes_justification_when_present" 0 [];
    le "cli/tests/features.rs" "reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec" 0 [(Contains, "stderr", false, false, "--trust cannot be combined with --ignore-user-config"); (Contains, "line", false, false, "approvals_reviewer")];
    le "cli/tests/features.rs" "config_overrides_reject_new_fields_even_without_strict_config" 0 [(Contains, "stderr", false, true, "unknown configuration field `{ignored_path}`")];
    le "cli/tests/features.rs" "mcp_list_reports_invalid_keybinding_reason" 0 [];
    le "cli/tests/features.rs" "interactive_validates_config_before_requiring_terminal" 1 [];
    le "cli/tests/features.rs" "interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal" 0 [(Contains, "stderr", false, false, "stdin is not a terminal")];
    le "cli/tests/features.rs" "features_enable_writes_feature_flag_to_config" 0 [(Contains, "stdout", false, true, "Enabled feature `{feature}` in config.toml."); (Contains, "config", false, false, "[features]"); (Contains, "config", false, true, "{feature} = true")];
    le "cli/tests/features.rs" "features_disable_writes_feature_flag_to_config" 0 [(Contains, "stdout", false, true, "Disabled feature `{feature}` in config.toml."); (Contains, "config", false, false, "[features]"); (Contains, "config", false, true, "{feature} = false")];
    le "cli/tests/features.rs" "features_enable_under_development_feature_prints_warning" 0 [(Contains, "stderr", false, false, "Under-development features enabled: runtime_metrics.")];
    le "cli/tests/features.rs" "features_list_is_sorted_alphabetically_by_feature_name" 0 [];
    le "cli/tests/features.rs" "features_list_honors_cloud_managed_feature_requirements" 0 [(Starts_with, "line", false, false, "fast_mode "); (Starts_with, "line", false, false, "in_app_voice ")];
    le "cli/tests/features.rs" "cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported" 0 [(Contains, "error", false, false, "remote resume requires a thread UUID"); (Contains, "error", false, false, "Cloud cannot enforce managed execution requirements")];
    le "cli/tests/features.rs" "cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt" 0 [(Contains, "stderr", false, false, "stdin is not a terminal")];
    le "cli/tests/features.rs" "cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread" 1 [];
    le "cli/tests/features.rs" "cloud_resume_rejects_include_non_interactive_before_connecting" 0 [];
    le "cli/tests/features.rs" "cloud_launch_rejects_unsupported_execution_settings_before_connecting" 0 [];
    le "cli/tests/features.rs" "remote_start_rejects_add_dir_before_connecting" 0 [];
    le "cli/tests/features.rs" "remote_start_rejects_writable_root_overrides_before_connecting" 0 [];
    le "cli/tests/features.rs" "remote_start_allows_network_access_overrides_before_requiring_terminal" 0 [(Contains, "stderr", false, false, "stdin is not a terminal")];
    le "cli/tests/features.rs" "no_daemon_rejects_queue_and_explicit_remote_targets" 1 [(Contains, "args", false, false, "queue"); (Contains, "args", true, false, "--remote")];
    le "cli/tests/login.rs" "git_credential_advertises_authtype_before_login" 0 [(Contains, "stdout", false, false, "capability authtype\n")];
    le "cli/tests/login.rs" "git_credential_reads_only_the_first_record" 0 [];
    le "cli/tests/login.rs" "git_credential_declines_personal_access_tokens_without_a_lookup" 0 [];
    le "cli/tests/login.rs" "login_with_api_key_reads_stdin_and_writes_auth_json" 0 [(Contains, "stderr", false, false, "ChatGPT login is disabled")];
    le "cli/tests/login.rs" "api_key_auth_commands_work_when_log_dir_is_unavailable" 0 [(Contains, "stderr", false, false, "Warning: failed to create login log directory"); (Contains, "stderr", false, false, "API key"); (Contains, "stderr", false, false, "Successfully logged out")];
    le "cli/tests/login.rs" "login_status_reports_auth_storage_errors" 0 [(Contains, "stderr", false, false, "Error checking login status:")];
    le "cli/tests/login.rs" "login_status_validates_configured_workload_identity" 0 [];
    le "cli/tests/login.rs" "login_status_explains_unsupported_workload_identity_routing" 0 [];
    le "cli/tests/login.rs" "logout_clears_only_the_selected_bedrock_provider" 1 [];
    le "cli/tests/login.rs" "logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities" 0 [(Contains, "stderr", false, false, "continuing account logout")];
    le "cli/tests/login.rs" "logout_survives_enterprise_cleanup_failure_with_xaa_disabled" 0 [(Contains, "stderr", false, false, "failed to delete enterprise authorization"); (Contains, "stderr", false, false, "continuing account logout"); (Contains, "stderr", false, false, "Successfully logged out")];
    le "cli/tests/login.rs" "login_with_access_token_rejects_invalid_jwt" 0 [(Contains, "stderr", false, false, "Error logging in with access token")];
    le "cli/tests/login.rs" "debug_prompt_input_follows_authenticated_attribution_setting" 0 [(Contains, "prompt", false, false, "Co-authored-by: Codex <noreply@openai.com>"); (Contains, "prompt", true, false, "attribution is disabled for the current workspace")];
    le "cli/tests/login.rs" "device_login_revokes_existing_auth_before_requesting_new_tokens" 0 [(Contains, "stderr", false, false, "Successfully logged in")];
    le "cli/tests/marketplace_add.rs" "marketplace_add_git_source_cleans_staging_after_failures" 1 [(Contains, "stderr", false, false, "already added from a different source")];
    le "cli/tests/marketplace_add.rs" "marketplace_add_local_directory_source" 0 [];
    le "cli/tests/marketplace_add.rs" "marketplace_add_json_prints_add_outcome" 0 [];
    le "cli/tests/marketplace_add.rs" "marketplace_add_rejects_local_manifest_file_source" 0 [(Contains, "stderr", false, false, "local marketplace source must be a directory, not a file")];
    le "cli/tests/marketplace_add.rs" "marketplace_add_rejects_sparse_for_local_directory_source" 0 [(Contains, "stderr", false, false, "--sparse is only supported for git marketplace sources")];
    le "cli/tests/marketplace_remove.rs" "marketplace_remove_deletes_config_and_installed_root" 0 [(Contains, "stdout", false, false, "Removed marketplace `debug`."); (Contains, "config", true, false, "[marketplaces.debug]")];
    le "cli/tests/marketplace_remove.rs" "marketplace_remove_json_prints_remove_outcome" 0 [];
    le "cli/tests/marketplace_remove.rs" "marketplace_remove_rejects_unknown_marketplace" 0 [(Contains, "stderr", false, false, "marketplace `debug` is not configured or installed")];
    le "cli/tests/marketplace_remove.rs" "marketplace_remove_preserves_marketplace_referenced_by_session_config" 0 [(Contains, "stderr", false, false, "marketplace `debug` is configured in session-flags; remove it from that configuration source instead")];
    le "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_runs_under_plugin" 0 [(Contains, "stdout", false, false, "No configured Git marketplaces to upgrade.")];
    le "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_json_prints_upgrade_outcome" 0 [];
    le "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_no_longer_runs_at_top_level" 0 [(Contains, "stderr", false, false, "unrecognized subcommand 'upgrade'")];
    le "cli/tests/mcp_add_remove.rs" "add_and_remove_server_updates_global_config" 0 [(Contains, "stdout", false, false, "Added global MCP server 'docs'."); (Contains, "stdout", false, false, "Removed global MCP server 'docs'."); (Contains, "stdout", false, false, "No MCP server named 'docs' found.")];
    le "cli/tests/mcp_add_remove.rs" "npm_server_names_round_trip_through_cli" 0 [(Contains, "config", false, true, "[mcp_servers.\"{name}\"]")];
    le "cli/tests/mcp_add_remove.rs" "disabled_oauth_store_skips_local_login_and_reports_skipped_logout" 0 [(Contains, "stderr", false, false, "local MCP OAuth credential storage is disabled"); (Contains, "stdout", false, false, "Skipped deleting OAuth credentials for 'hosted' because local MCP OAuth storage is disabled.")];
    le "cli/tests/mcp_add_remove.rs" "add_and_login_discover_oauth_through_configured_http_proxy" 0 [];
    le "cli/tests/mcp_add_remove.rs" "profile_mcp_reports_legacy_profile_migration" 0 [(Contains, "stderr", false, false, "--profile `work` cannot be used"); (Contains, "stderr", false, false, "[profiles.work]"); (Contains, "stderr", false, false, "work.config.toml")];
    le "cli/tests/mcp_add_remove.rs" "add_with_env_preserves_key_order_and_values" 0 [];
    le "cli/tests/mcp_add_remove.rs" "add_streamable_http_without_manual_token" 0 [(Contains, "config", true, false, "client_registration"); (Contains, "config", true, false, "[mcp_servers.github.oauth]")];
    le "cli/tests/mcp_add_remove.rs" "add_rejects_blank_client_credentials_before_saving" 0 [(Contains, "stderr", true, false, "cli-secret-marker"); (Contains, "stdout", true, false, "cli-secret-marker")];
    le "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_custom_env_var" 0 [];
    le "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_oauth_options" 0 [(Contains, "stdout", false, true, "OAuth callback URL: {expected_callback}")];
    le "cli/tests/mcp_add_remove.rs" "add_persists_issuer_bound_callback_before_starting_oauth" 0 [(Contains, "stdout", false, false, "OAuth callback URL: http://127.0.0.1/callback"); (Contains, "stderr", false, false, "OAuth authorization endpoint must be a valid URL")];
    le "cli/tests/mcp_add_remove.rs" "add_streamable_http_rejects_removed_flag" 0 [(Contains, "stderr", false, false, "--with-bearer-token")];
    le "cli/tests/mcp_add_remove.rs" "add_cant_add_command_and_url" 0 [(Contains, "stderr", false, false, "unexpected argument '--command' found")];
    le "cli/tests/mcp_list.rs" "list_shows_empty_state" 0 [(Contains, "stdout", false, false, "No MCP servers configured yet.")];
    le "cli/tests/mcp_list.rs" "api_key_auth_exposes_api_curated_plugin_mcp_servers" 0 [(Contains, "stdout", false, false, "\"name\": \"api-docs\""); (Contains, "stdout", false, false, "\"name\": \"api-docs\"")];
    le "cli/tests/mcp_list.rs" "list_discovers_local_oauth_server_through_environment_proxy" 0 [];
    le "cli/tests/mcp_list.rs" "list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited" 0 [(Contains, "stdout", false, false, "\"auth_status\": \"unknown\"")];
    le "cli/tests/mcp_list.rs" "list_with_macos_proxy_resolution_does_not_panic" 0 [];
    le "cli/tests/mcp_list.rs" "list_and_get_render_expected_output" 0 [(Contains, "stdout", false, false, "Name"); (Contains, "stdout", false, false, "docs"); (Contains, "stdout", false, false, "docs-server"); (Contains, "stdout", false, false, "TOKEN=*****"); (Contains, "stdout", false, false, "APP_TOKEN=*****"); (Contains, "stdout", false, false, "WORKSPACE_ID=*****"); (Contains, "stdout", false, false, "Status"); (Contains, "stdout", false, false, "Auth"); (Contains, "stdout", false, false, "enabled"); (Contains, "stdout", false, false, "Unsupported"); (Contains, "stdout", false, false, "docs"); (Contains, "stdout", false, false, "transport: stdio"); (Contains, "stdout", false, false, "command: docs-server"); (Contains, "stdout", false, false, "args: --port 4000"); (Contains, "stdout", false, false, "env: TOKEN=*****"); (Contains, "stdout", false, false, "APP_TOKEN=*****"); (Contains, "stdout", false, false, "WORKSPACE_ID=*****"); (Contains, "stdout", false, false, "enabled: true"); (Contains, "stdout", false, false, "remove: codex mcp remove docs"); (Contains, "stdout", false, false, "\"name\": \"docs\""); (Contains, "stdout", false, false, "\"enabled\": true")];
    le "cli/tests/mcp_list.rs" "get_reports_removal_scope_for_profile_servers" 0 [(Contains, "stdout", false, false, "remove: codex mcp remove inherited")];
    le "cli/tests/mcp_list.rs" "list_and_get_redact_http_headers_helper" 0 [(Contains, "stdout", true, false, "private-helper"); (Contains, "stdout", true, false, "private-value"); (Contains, "stdout", false, false, "<redacted>"); (Contains, "stdout", true, false, "private-helper"); (Contains, "stdout", true, false, "private-value"); (Contains, "stdout", false, false, "<redacted>"); (Contains, "args", false, false, "--json"); (Contains, "stdout", false, false, "http_headers_helper_env_vars: MCP_TEST_PROXY")];
    le "cli/tests/mcp_list.rs" "get_disabled_server_shows_single_line" 0 [];
    le "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_and_saves_credentials" 0 [];
    le "cli/tests/mcp_login.rs" "no_browser_prefers_challenge_scopes_for_preregistered_client" 0 [];
    le "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_with_client_secret" 0 [];
    le "cli/tests/mcp_login.rs" "add_persists_client_secret_for_subsequent_login_without_disclosure" 2 [(Contains, "stdout", false, false, "Detected OAuth support. Starting OAuth flow")];
    le "cli/tests/mcp_login.rs" "no_browser_rejects_invalid_callbacks_without_exchanging_tokens" 1 [];
    le "cli/tests/mcp_login.rs" "no_browser_accepts_http_callback_while_terminal_input_remains_open" 0 [];
    le "cli/tests/mcp_login.rs" "no_browser_retries_rejected_discovered_scopes_with_pasteback" 0 [(Contains, "stdout", false, false, "Retrying without scopes")];
    le "cli/tests/mcp_login.rs" "no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" 0 [(Contains, "stderr", false, false, "OAuth login cancelled")];
    le "cli/tests/migrate_nfs_db.rs" "migration_requires_consent_and_preserves_shared_database_mode" 0 [(Contains, "stdout", false, false, "No databases found"); (Contains, "stdout", true, false, "Migration completed successfully"); (Contains, "stderr", true, false, "permissions other than 0600"); (Contains, "stderr", false, false, "Continue? [y/N]"); (Contains, "stderr", false, false, "permissions other than 0600"); (Contains, "stderr", false, false, "No databases were changed"); (Contains, "stdout", false, false, "Migrated database"); (Contains, "stdout", true, false, "Migration completed successfully"); (Contains, "stderr", false, false, "migration failed for"); (Starts_with, "line", false, false, "Error: migration failed"); (Contains, "stdout", false, false, "Already in DELETE mode"); (Contains, "stdout", false, false, "Migration completed successfully")];
    le "cli/tests/plugin_cli.rs" "marketplace_list_shows_configured_marketplace_names" 2 [(Contains, "stdout", true, false, "\t")];
    le "cli/tests/plugin_cli.rs" "marketplace_list_json_prints_configured_marketplaces" 0 [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_json_includes_configured_git_marketplace_source" 0 [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_json_keys_configured_source_by_root" 0 [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_includes_home_marketplace_when_present" 2 [(Contains, "stdout", true, false, "\t")];
    le "cli/tests/plugin_cli.rs" "marketplace_list_includes_root_when_plugins_are_filtered_out" 2 [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_missing" 0 [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_name_is_invalid" 0 [];
    le "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_local_marketplace_source_is_missing" 0 [(Contains, "stderr", false, false, "failed to load marketplace(s):"); (Contains, "stderr", false, false, "`debug`"); (Contains, "stderr", false, false, "<invalid source>"); (Contains, "stderr", false, false, "configured local marketplace source is missing or empty")];
    le "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_home_marketplace_is_malformed" 1 [(Contains, "stderr", false, false, "failed to load marketplace(s):"); (Contains, "stderr", false, false, "key must be a string")];
    le "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed" 0 [];
    le "cli/tests/plugin_cli.rs" "plugin_list_prints_plugins_in_a_table" 2 [(Contains, "stdout", false, false, "Marketplace `debug`"); (Contains, "stdout", false, false, "PLUGIN"); (Contains, "stdout", false, false, "STATUS"); (Contains, "stdout", false, false, "VERSION"); (Contains, "stdout", false, false, "SOURCE"); (Contains, "stdout", false, false, "sample@debug"); (Contains, "stdout", false, false, "not installed")];
    le "cli/tests/plugin_cli.rs" "plugin_list_succeeds_when_stdout_closes_early" 0 [];
    le "cli/tests/plugin_cli.rs" "plugin_list_json_succeeds_when_stdout_closes_early" 0 [];
    le "cli/tests/plugin_cli.rs" "plugin_list_json_prints_available_plugins_when_requested" 0 [];
    le "cli/tests/plugin_cli.rs" "plugin_list_json_includes_configured_git_marketplace_source" 0 [];
    le "cli/tests/plugin_cli.rs" "plugin_list_json_prints_installed_plugins" 0 [];
    le "cli/tests/plugin_cli.rs" "plugin_list_available_requires_json" 0 [(Contains, "stderr", false, false, "the following required arguments were not provided"); (Contains, "stderr", false, false, "--json")];
    le "cli/tests/plugin_cli.rs" "plugin_list_shows_installed_version_when_plugin_is_installed" 0 [(Contains, "stdout", false, false, "sample@debug"); (Contains, "stdout", false, false, "1.2.3"); (Contains, "stdout", false, false, "installed, enabled")];
    le "cli/tests/plugin_cli.rs" "plugin_list_excludes_unconfigured_repo_local_marketplaces" 0 [(Contains, "stdout", false, false, "No plugins found in marketplace `debug`.")];
    le "cli/tests/plugin_cli.rs" "plugin_list_fails_when_configured_marketplace_snapshot_is_missing" 0 [];
    le "cli/tests/plugin_cli.rs" "plugin_list_ignores_implicit_system_marketplace_roots_without_manifests" 1 [(Contains, "stdout", false, false, "Marketplace `debug`"); (Contains, "stderr", true, false, "failed to load configured marketplace snapshot(s):")];
    le "cli/tests/plugin_cli.rs" "plugin_list_fails_for_custom_marketplace_under_system_root" 1 [(Contains, "stderr", false, false, "failed to load configured marketplace snapshot(s):"); (Contains, "stderr", false, false, "`custom-marketplace`"); (Contains, "stderr", false, false, "marketplace root does not contain a supported manifest")];
    le "cli/tests/plugin_cli.rs" "plugin_list_hides_version_for_cached_but_unconfigured_plugin" 0 [(Contains, "stdout", false, false, "sample@debug"); (Contains, "stdout", false, false, "not installed"); (Contains, "stdout", true, false, "1.2.3")];
    le "cli/tests/plugin_cli.rs" "plugin_add_and_remove_updates_installed_plugin_config" 0 [(Contains, "stdout", false, false, "Added plugin `sample` from marketplace `debug`."); (Contains, "config", false, false, "[plugins.\"sample@debug\"]"); (Contains, "stdout", false, false, "Removed plugin `sample` from marketplace `debug`."); (Contains, "config", true, false, "[plugins.\"sample@debug\"]")];
    le "cli/tests/plugin_cli.rs" "plugin_add_json_prints_install_outcome" 0 [];
    le "cli/tests/plugin_cli.rs" "plugin_remove_json_prints_remove_outcome" 0 [];
    le "cli/tests/plugin_cli.rs" "plugin_add_rejects_unconfigured_repo_local_marketplaces" 0 [(Contains, "stderr", false, false, "plugin `sample` was not found in marketplace `debug`")];
    le "cli/tests/plugin_cli.rs" "plugin_add_fails_when_configured_marketplace_snapshot_is_malformed" 0 [];
    le "cli/tests/plugin_cli.rs" "plugin_add_reinstalls_from_configured_marketplace_snapshot" 0 [(Contains, "stdout", false, false, "Added plugin `sample` from marketplace `debug`.")];
    le "cli/tests/plugin_cli.rs" "plugin_remove_works_after_marketplace_is_removed" 0 [(Contains, "stdout", false, false, "Removed plugin `sample` from marketplace `debug`."); (Contains, "config", true, false, "[plugins.\"sample@debug\"]")];
    le "cli/tests/plugin_cli.rs" "plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot" 0 [(Contains, "stderr", false, false, "plugin `sample` was not found in marketplace `debug`")];
    le "cli/tests/plugin_cli.rs" "remote_plugin_list_json_reads_only_the_installed_inventory" 0 [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_list_json_falls_back_to_catalog_for_missing_version" 0 [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_listing_replaces_local_curated_catalog" 0 [(Contains, "table", false, false, "installed, disabled")];
    le "cli/tests/plugin_cli.rs" "remote_plugin_listing_preserves_local_curated_only_when_fetch_fails" 0 [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_add_list_and_remove" 0 [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_add_refreshes_cached_catalog_on_name_miss" 0 [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_add_limits_catalog_refresh_without_mutation" 1 [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_install_checks_policy_and_bundle_before_mutation" 1 [];
    le "cli/tests/plugin_cli.rs" "remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled" 0 [(Ends_with, "expr", false, false, "/list"); (Contains, "stderr", false, false, "chatgpt authentication required")];
    le "cli/tests/queue.rs" "queue_submits_message_to_remote_app_server" 0 [];
    le "cli/tests/queue.rs" "queue_succeeds_when_another_server_owns_the_thread" 0 [(Contains, "stderr", false, false, "thread already has an active writer")];
    le "cli/tests/queue.rs" "queue_does_not_fallback_from_unsupported_explicit_remote" 0 [(Contains, "stderr", false, false, "remote app server does not support thread/queue/add")];
    le "cli/tests/queue.rs" "queue_rejects_empty_message" 0 [];
    le "cli/tests/queue.rs" "queue_rejects_unsupported_options" 1 [(Contains, "stderr", false, false, "`codex queue`")];
    le "cli/tests/queue.rs" "exec_keeps_saved_approval_settings_for_local_and_remote" 3 [(Starts_with, "line", false, false, "- ")];
    le "cli/tests/queue.rs" "remote_session_commands_with_workload_identity_use_server_auth" 3 [(Contains, "stdout", false, false, "queued message consumed"); (Starts_with, "line", false, false, "thread id: "); (Contains, "stderr", false, false, "cannot confirm session deletion"); (Contains, "stderr", false, true, "session {thread_id} is archived")];
    le "cli/tests/queue.rs" "remote_exec_rejects_conflicting_endpoints" 0 [(Contains, "stderr", false, false, "conflicting remote server endpoints")];
    le "cli/tests/queue.rs" "tui_session_commands_reject_conflicting_remotes_before_token_lookup" 1 [(Contains, "stderr", false, true, "`codex {command}` received conflicting remote server endpoints")];
    le "cli/tests/queue.rs" "remote_session_commands_validate_config" 0 [(Contains, "stderr", false, false, "failed to load config.toml")];
    le "cli/tests/queue.rs" "queue_rejects_local_daemon_that_does_not_support_queueing" 0 [(Contains, "stderr", false, false, "local app-server daemon does not support thread/queue/add")];
    le "cli/tests/queue.rs" "queue_rejects_overrides_that_bypass_local_daemon" 0 [];
    le "cli/tests/queue.rs" "queue_rejects_fallback_when_daemon_refuses_handshake" 0 [];
    le "cli/tests/remote_exec.rs" "remote_exec_forwards_model_and_effort_and_preserves_omitted_settings" 0 [];
    le "cli/tests/remote_exec.rs" "remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting" 1 [];
    le "cli/tests/rollout_trace.rs" "enabled_recording_cannot_silently_fail_to_start" 0 [(Contains, "message", false, false, "failed to start rollout recording"); (Contains, "message", false, false, "manifest exceeds trace byte limit")];
    le "cli/tests/rollout_trace.rs" "accepted_output_survives_success_and_stream_failure" 0 [(Ends_with, "expr", false, false, "/responses")];
    le "cli/tests/rollout_trace.rs" "accepted_output_survives_interruption_and_shutdown" 0 [];
    le "cli/tests/sandbox_cloud_config.rs" "sandbox_fetches_and_enforces_cloud_managed_permission_profile" 0 [];
    le "cli/tests/sandbox_cloud_config.rs" "sandbox_loads_cloud_provider_for_cua_style_invocation" 0 [];
    le "cli/tests/sandbox_cloud_config.rs" "credential_masking_keeps_files_unchanged_without_file_opt_in" 0 [(Starts_with, "env_token", false, false, "ghp_")];
    le "cli/tests/sandbox_cloud_config.rs" "sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin" 0 [];
    le "cli/tests/sandbox_cloud_config.rs" "conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential" 0 [(Contains, "stderr", false, false, "conflicting credential rules")];
    le "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_blocks_direct_loopback_access" 0 [];
    le "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_allows_explicit_loopback_access" 0 [];
    le "cli/tests/sandbox_tty.rs" "sandbox_blocks_terminal_input_injection" 0 [(Contains, "stderr", false, false, "sandbox-exec: sandbox_apply: Operation not permitted")];
    le "cli/tests/sandbox_uninstall.rs" "uninstall_help_and_invalid_arguments_preserve_user_data" 0 [(Contains, "stderr", false, false, "unexpected argument")];
    le "cli/tests/shared_sandbox_launcher.rs" "terminal_resume_credentials_stay_out_of_sandbox_children" 0 [];
    le "cli/tests/shared_sandbox_launcher.rs" "launcher_accepts_socket_backed_controller_stdio" 0 [];
    le "cli/tests/shared_sandbox_launcher.rs" "helper_cwd_symlinks_do_not_skip_project_config" 0 [(Contains, "message", false, false, "config.toml")];
    le "cli/tests/shared_sandbox_launcher.rs" "helpers_cannot_write_to_each_others_roots" 0 [];
    le "cli/tests/shared_sandbox_launcher.rs" "stdin_backpressure_preserves_input" 0 [];
    le "cli/tests/shared_sandbox_launcher.rs" "exited_ids_can_be_reused_immediately" 0 [];
    le "cli/tests/shared_sandbox_launcher.rs" "exited_helper_preserves_output_without_waiting_for_its_descendant" 0 [];
    le "cli/tests/shared_sandbox_launcher.rs" "invalid_request_exits_while_controller_stdin_is_open" 0 [];
    le "cli/tests/shared_sandbox_launcher.rs" "controller_eof_stops_a_launcher_with_blocked_output" 0 [];
    le "cli/tests/statsig_startup.rs" "harness_startup_requests_statsig_evaluations" 0 [];
    le "cli/tests/update.rs" "update_does_not_start_interactive_prompt" 0 [(Contains, "stderr", false, false, "`codex update` is not available in debug builds")];
    le "cli/tests/worktree.rs" "terminal_queries_reply_once_across_every_split" 0 [];
    le "cli/tests/worktree.rs" "interactive_worktree_start_and_fork_bind_owner_before_turn" 0 [];
    le "cli/tests/worktree.rs" "daemon_worktree_start_and_fork_bind_owner_before_turn" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "json_reports_tool_attempts_without_thread_items" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "map_todo_items_preserves_text_and_completion_state" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "session_configured_produces_thread_started_event" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_started_emits_turn_started_event" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "command_execution_started_and_completed_translate_to_thread_events" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "empty_reasoning_items_are_ignored" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "unsupported_items_do_not_consume_synthetic_ids" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "reasoning_items_emit_summary_not_raw_content" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "web_search_completion_preserves_query_and_action" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "web_search_page_actions_and_results_survive_json_output" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "web_search_start_and_completion_reuse_item_id" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_begin_and_end_emit_item_events" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_failure_sets_failed_status" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_defaults_arguments_and_preserves_structured_content" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "collab_spawn_begin_and_end_emit_item_events" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "file_change_completion_maps_change_kinds" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "file_change_declined_maps_to_failed_status" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "agent_message_item_preserves_phase_and_updates_final_message" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "agent_message_item_started_is_ignored" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "reasoning_item_completed_uses_synthetic_id" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "warning_event_produces_error_item" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "plan_update_emits_started_then_updated_then_completed" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "plan_update_after_completion_starts_new_todo_list_with_new_id" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "token_usage_update_is_emitted_on_turn_completion" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_completion_recovers_final_message_from_turn_items" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_completion_reconciles_started_items_from_turn_items" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_completion_overwrites_stale_final_message_from_turn_items" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_completion_preserves_streamed_final_message_without_repeating_it" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "failed_turn_clears_stale_final_message" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_completion_falls_back_to_final_plan_text" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "turn_failure_prefers_structured_error_message" 0 [];
    le "exec/tests/event_processor_with_json_output.rs" "model_reroute_surfaces_as_error_item" 0 [];
    le "exec/tests/suite/add_dir.rs" "accepts_add_dir_flag" 0 [];
    le "exec/tests/suite/add_dir.rs" "accepts_multiple_add_dir_flags" 0 [];
    le "exec/tests/suite/agents_md.rs" "exec_includes_workspace_agents_md_in_request" 0 [(Contains, "text", false, false, "workspace instructions")];
    le "exec/tests/suite/agents_md.rs" "exec_prefers_workspace_agents_override_md" 0 [(Contains, "text", false, false, "override instructions"); (Contains, "text", true, false, "base instructions")];
    le "exec/tests/suite/apply_patch.rs" "test_standalone_exec_cli_can_use_apply_patch" 0 [];
    le "exec/tests/suite/apply_patch.rs" "test_apply_patch_tool" 0 [];
    le "exec/tests/suite/apply_patch.rs" "human_output_prints_unchanged_turn_diff_once" 0 [];
    le "exec/tests/suite/apply_patch.rs" "nested_apply_patch_alias_works_with_restricted_reads" 0 [(Contains, "output", false, false, "Process exited with code 0")];
    le "exec/tests/suite/apply_patch.rs" "test_apply_patch_freeform_tool" 0 [];
    le "exec/tests/suite/apply_patch.rs" "shutdown_flushes_completed_turn_and_file_diff" 0 [(Ends_with, "expr", false, false, "events"); (Ends_with, "expr", false, false, "events")];
    le "exec/tests/suite/approval_policy.rs" "exec_resume_last_without_a_thread_uses_fresh_exec_policy" 0 [(Contains, "stderr", false, false, "approval: on-request")];
    le "exec/tests/suite/approval_policy.rs" "exec_warns_about_human_approval_for_granular_policy" 0 [(Contains, "stderr", false, false, "WARNING: This thread is configured to ask a human")];
    le "exec/tests/suite/approval_policy.rs" "exec_preserves_on_request_for_auto_review_config" 0 [(Contains, "stderr", false, false, "approval: on-request")];
    le "exec/tests/suite/approval_policy.rs" "exec_approve_for_me_flag_sets_approval_mode_and_sandbox" 0 [(Contains, "stderr", false, false, "approval: on-request"); (Contains, "stderr", false, false, "sandbox: workspace-write")];
    le "exec/tests/suite/approval_policy.rs" "exec_bypass_preserves_never_for_auto_review_config" 0 [(Contains, "stderr", false, false, "approval: never")];
    le "exec/tests/suite/approval_policy.rs" "exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" 0 [(Contains, "stderr", false, false, "approval: on-request"); (Contains, "text", false, false, "Approval policy is currently never")];
    le "exec/tests/suite/auth_env.rs" "exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" 1 [];
    le "exec/tests/suite/auth_env.rs" "exec_uses_codex_api_key_env_var" 0 [];
    le "exec/tests/suite/auth_env.rs" "exec_api_key_cannot_discard_stored_workspace_network_policy" 0 [];
    le "exec/tests/suite/auth_env.rs" "exec_bootstrap_rejects_redirected_oauth_and_cloud_policy" 0 [];
    le "exec/tests/suite/completion_backfill_tests.rs" "ignores_unrelated_turn_completion_before_backfilling_primary_turn" 0 [(Contains, "stdout", false, false, "parent done"); (Contains, "line", false, false, "app-server event: turn/completed"); (Contains, "line", false, false, "app-server typed request"); (Contains, "line", false, false, "app-server typed request"); (Contains, "line", false, false, "app-server typed request")];
    le "exec/tests/suite/completion_backfill_tests.rs" "failed_review_target_ends_turn_with_git_error" 0 [(Contains, "message", false, false, "not a git repository")];
    le "exec/tests/suite/completion_backfill_tests.rs" "failed_fork_recovers_only_its_own_turn" 0 [(Contains, "completion", true, false, "app-server event: deprecationNotice")];
    le "exec/tests/suite/completion_backfill_tests.rs" "follows_active_goal_until_final_answer" 0 [(Contains, "stdout", false, false, "finished")];
    le "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_is_selected_per_turn" 0 [];
    le "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_requires_a_supported_turn" 1 [];
    le "exec/tests/suite/daybreak.rs" "exec_resolves_daybreak_for_api_keys_and_allows_an_off_override" 0 [(Contains, "stderr", false, false, "Cyber access programs are disabled for this API-key session.")];
    le "exec/tests/suite/daybreak.rs" "exec_rejects_daybreak_for_non_openai_provider" 0 [(Contains, "stderr", false, false, "Daybreak requires the OpenAI model provider")];
    le "exec/tests/suite/daybreak.rs" "exec_custom_provider_daybreak_uses_capability" 0 [(Contains, "stderr", false, false, "Daybreak requires a model provider with Cyber access program support")];
    le "exec/tests/suite/daybreak.rs" "exec_command_auth_selects_daybreak_without_openai_sign_in" 0 [];
    le "exec/tests/suite/daybreak.rs" "exec_resumes_and_forks_the_saved_daybreak_choice" 0 [];
    le "exec/tests/suite/daybreak.rs" "exec_explicit_cyber_program_overrides_daybreak_for_one_turn" 0 [];
    le "exec/tests/suite/daybreak.rs" "exec_resume_override_does_not_change_a_standard_thread" 0 [];
    le "exec/tests/suite/ephemeral.rs" "persists_rollout_file_by_default" 0 [];
    le "exec/tests/suite/ephemeral.rs" "does_not_persist_rollout_file_in_ephemeral_mode" 0 [];
    le "exec/tests/suite/hooks.rs" "exec_hook_trust_bypass_runs_session_start_and_end_hooks" 0 [];
    le "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_failure_is_reported_once_without_endpoint_credentials" 0 [(Contains, "stderr", true, false, "rmcp::transport::worker"); (Contains, "stderr", true, false, "TEST_SECRET")];
    le "exec/tests/suite/mcp_required_exit.rs" "failed_discovery_reports_the_initialize_status_once" 0 [(Contains, "stderr", true, false, "rmcp::transport::worker"); (Contains, "stderr", true, false, "TEST_SECRET"); (Contains, "stderr", true, false, "DISCOVERY_BODY"); (Contains, "stderr", true, false, "INITIALIZE_BODY")];
    le "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_pending_at_grace_is_reported" 0 [(Contains, "stderr", true, false, "rmcp::transport::worker")];
    le "exec/tests/suite/mcp_required_exit.rs" "explicit_rust_log_preserves_http_mcp_worker_diagnostics" 0 [(Contains, "stderr", false, false, "worker quit with fatal:")];
    le "exec/tests/suite/mcp_required_exit.rs" "exits_non_zero_when_required_mcp_server_fails_to_initialize" 0 [(Contains, "stderr", false, false, "required MCP servers failed to initialize: required_broken"); (Contains, "line", false, false, "codex exec --trust"); (Contains, "stderr", false, false, "is marked as untrusted"); (Contains, "stderr", false, false, "--trust cannot be combined with --ignore-user-config")];
    le "exec/tests/suite/memories.rs" "memory_preference_overrides_the_profile_for_one_prompt" 2 [];
    le "exec/tests/suite/originator.rs" "send_codex_exec_originator" 0 [];
    le "exec/tests/suite/originator.rs" "supports_originator_override" 0 [];
    le "exec/tests/suite/output_last_message.rs" "human_output_to_redirected_stdout_prints_one_answer" 0 [];
    le "exec/tests/suite/output_last_message.rs" "sandbox_link_cannot_redirect_this_or_the_next_invocation" 0 [(Contains, "stderr", false, false, "Failed to write last message file"); (Contains, "stderr", false, false, "Failed to open last message file")];
    le "exec/tests/suite/output_last_message.rs" "sigterm_interrupts_a_blocked_last_message_pipe" 0 [(Ends_with, "prefix", false, false, "zzzz")];
    le "exec/tests/suite/output_schema.rs" "exec_review_rejects_output_schema" 1 [(Starts_with, "line", false, false, "Error: ")];
    le "exec/tests/suite/output_schema.rs" "exec_includes_output_schema_in_request" 0 [];
    le "exec/tests/suite/prompt_stdin.rs" "exec_appends_piped_stdin_to_prompt_argument" 0 [];
    le "exec/tests/suite/prompt_stdin.rs" "exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" 0 [];
    le "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_reads_stdin_as_the_prompt" 0 [];
    le "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" 0 [];
    le "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_rejects_empty_piped_stdin" 0 [(Contains, "stderr", false, false, "No prompt provided via stdin.")];
    le "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_rejects_empty_piped_stdin" 0 [(Contains, "stderr", false, false, "No prompt provided via stdin.")];
    le "exec/tests/suite/resume.rs" "exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate" 0 [];
    le "exec/tests/suite/resume.rs" "exec_resume_last_appends_to_existing_file" 4 [];
    le "exec/tests/suite/resume.rs" "exec_resume_last_repairs_rollout_missing_from_state_db" 0 [];
    le "exec/tests/suite/resume.rs" "exec_resume_last_trusts_usable_state_db_candidate" 0 [];
    le "exec/tests/suite/resume.rs" "exec_resume_last_skips_mismatched_state_db_candidate" 0 [];
    le "exec/tests/suite/resume.rs" "exec_resume_last_accepts_prompt_after_flag_in_json_mode" 2 [];
    le "exec/tests/suite/resume.rs" "exec_resume_last_respects_cwd_filter_and_all_flag" 0 [];
    le "exec/tests/suite/resume.rs" "exec_resume_accepts_global_flags_after_subcommand" 0 [];
    le "exec/tests/suite/resume.rs" "exec_resume_includes_output_schema_in_request" 0 [];
    le "exec/tests/suite/resume.rs" "exec_resume_and_fork_append_piped_stdin_to_prompt" 0 [];
    le "exec/tests/suite/resume.rs" "exec_resume_by_id_appends_to_existing_file" 2 [(Starts_with, "line", false, false, "model: "); (Starts_with, "line", false, false, "sandbox: "); (Starts_with, "line", false, false, "reasoning effort: ")];
    le "exec/tests/suite/resume.rs" "exec_oss_uses_the_provider_default_unless_a_model_is_requested" 0 [];
    le "exec/tests/suite/resume.rs" "exec_resume_enforces_read_only_on_first_shell_call" 1 [];
    le "exec/tests/suite/resume.rs" "exec_resume_adds_only_requested_roots_to_saved_workspace" 2 [(Starts_with, "line", false, false, "sandbox: ")];
    le "exec/tests/suite/resume.rs" "exec_resume_restores_unnamed_read_only_from_legacy_history" 0 [(Starts_with, "line", false, false, "sandbox: ")];
    le "exec/tests/suite/resume.rs" "exec_resume_preserves_explicit_legacy_workspace_settings" 0 [(Starts_with, "line", false, false, "sandbox: ")];
    le "exec/tests/suite/resume.rs" "exec_resume_preserves_cli_configuration_overrides" 4 [(Contains, "stderr", false, false, "model: gpt-5.1-high"); (Contains, "stderr", false, false, "sandbox: read-only"); (Contains, "stderr", false, false, "sandbox: workspace-write")];
    le "exec/tests/suite/resume.rs" "exec_resume_accepts_images_after_subcommand" 0 [];
    le "exec/tests/suite/resume.rs" "exec_fork_rejects_turn_options_without_a_prompt" 1 [];
    le "exec/tests/suite/resume.rs" "exec_fork_creates_distinct_threads_with_and_without_a_prompt" 4 [(Contains, "stderr", true, false, "WARNING: This thread is configured to ask a human")];
    le "exec/tests/suite/sandbox.rs" "python_multiprocessing_lock_works_under_sandbox" 0 [];
    le "exec/tests/suite/sandbox.rs" "python_getpwuid_works_under_sandbox" 0 [];
    le "exec/tests/suite/sandbox.rs" "sandbox_distinguishes_command_and_policy_cwds" 0 [];
    le "exec/tests/suite/sandbox.rs" "sandbox_blocks_first_time_dot_codex_creation" 0 [];
    le "exec/tests/suite/sandbox.rs" "allow_unix_socketpair_recvfrom" 0 [];
    le "exec/tests/suite/seatbelt.rs" "codex_home_symlink_opt_out_uses_loaded_user_config" 0 [(Contains, "shell_output", false, false, "symlinked writable roots are not supported")];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_enforces_brace_alternation_and_escaped_deny_globs" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_dynamic_glob_ancestors" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_deny_globs_block_writes_to_existing_and_new_files" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_standard_profiles_preserve_expected_filesystem_access" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_globstar_protects_files_and_ancestors_at_every_depth" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_brace_alternatives_with_slashes_protect_each_branch" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_protects_directory_trees_created_after_policy_application" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_ancestor_moves_across_writable_roots" 0 [];
    le "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_creating_files_matched_by_denied_globs" 0 [];
    le "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_json_stdout" 0 [];
    le "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_human_stderr" 0 [];
    le "exec/tests/suite/server_error_exit.rs" "nonblocking_output_delivers_the_whole_message_once" 0 [];
    le "exec/tests/suite/server_error_exit.rs" "exits_non_zero_when_server_reports_error" 0 [];
    le "exec/tests/suite/server_error_exit.rs" "gateway_spend_limit_sanitizes_only_human_output" 1 [(Contains, "stderr", false, false, "ERROR: Ask admin\nVisit https://example.com/access?team=a&limit=50#request")];
    le "exec/tests/suite/worktree.rs" "worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume" 6 [(Contains, "stderr", false, false, "Not logged in"); (Contains, "context", false, false, "managed checkout instructions"); (Contains, "context", true, false, "uncommitted source instructions"); (Contains, "stderr", false, false, "explicitly untrusted"); (Contains, "stderr", false, false, "explicitly untrusted"); (Contains, "stdout", true, false, "thread.started"); (Contains, "stderr", false, false, "Remove it manually with `git worktree remove`")];
    le "exec/tests/suite/worktree.rs" "rejected_thread_start_reports_the_unbound_checkout" 1 [(Contains, "line", false, false, "Reading prompt from stdin"); (Contains, "error", false, false, "thread/start"); (Contains, "error", false, false, "git worktree remove")];
    le "exec/tests/suite/worktree.rs" "worktree_rejects_remote_defaults_before_allocation" 0 [(Contains, "stderr", false, false, "--worktree requires local execution")];
    le "exec/tests/suite/worktree.rs" "worktree_rejects_ignored_config_before_allocation" 0 [(Contains, "stderr", false, false, "--worktree cannot be combined with --ignore-user-config")];
  ]

let live_expected_case_count = List.length live_expected_cases

let sum f = List.fold_left (fun acc c -> acc + f c) 0 live_expected_cases

let key file name = file ^ "\000" ^ name

let live_expected_keys =
  List.sort String.compare
    (List.map (fun c -> key c.le_file c.le_name) live_expected_cases)

module Outcomes = Codex_cli_doctor_integration_exec_outcomes

let domain_of c =
  List.assoc_opt (key c.le_file c.le_name)
    (List.map
       (fun o ->
         (key o.Outcomes.lc_file o.Outcomes.lc_name, o.Outcomes.lc_domain))
       Outcomes.live_cases)

let domain_entries domain =
  sum
    (fun c ->
      if domain_of c = Some domain then List.length c.le_entries else 0)

let domain_cases domain =
  List.length
    (List.filter
       (fun c -> domain_of c = Some domain && c.le_entries <> [])
       live_expected_cases)

let domain_dyn domain =
  sum (fun c -> if domain_of c = Some domain then c.le_dyn else 0)

let all_entries = List.concat_map (fun c -> c.le_entries) live_expected_cases

let op_count op =
  List.length (List.filter (fun (o, _, _, _, _) -> o = op) all_entries)

let op_cases op =
  List.length
    (List.filter
       (fun c -> List.exists (fun (o, _, _, _, _) -> o = op) c.le_entries)
       live_expected_cases)

let receiver_count receiver =
  List.length
    (List.filter (fun (_, r, _, _, _) -> r = receiver) all_entries)

let is_receiver v =
  v <> ""
  && String.fold_left
       (fun ok ch ->
         ok
         && ((ch >= 'a' && ch <= 'z')
            || (ch >= '0' && ch <= '9')
            || ch = '_'))
       true v

let live_expected_goldens_check () =
  [
    ("424 live expected-output cases", live_expected_case_count = 424);
    ( "expected set equals round-2 live registry exactly",
      live_expected_keys
      = List.sort String.compare
          (Outcomes.cli_keys @ Outcomes.exec_keys) );
    ( "301 literal entries in 161 cases",
      List.length all_entries = 301
      && List.length
           (List.filter (fun c -> c.le_entries <> []) live_expected_cases)
         = 161 );
    ( "17 doctor, 217 integration, 67 exec entries",
      domain_entries Outcomes.Doctor_case = 17
      && domain_entries Outcomes.Integration_case = 217
      && domain_entries Outcomes.Exec_case = 67 );
    ( "11 doctor, 111 integration, 39 exec cases with entries",
      domain_cases Outcomes.Doctor_case = 11
      && domain_cases Outcomes.Integration_case = 111
      && domain_cases Outcomes.Exec_case = 39 );
    ( "max 21 entries in one case",
      List.fold_left
        (fun acc c -> max acc (List.length c.le_entries))
        0 live_expected_cases
      = 21 );
    ( "269 contains in 143 cases",
      op_count Contains = 269 && op_cases Contains = 143 );
    ( "24 starts_with in 16 cases",
      op_count Starts_with = 24 && op_cases Starts_with = 16 );
    ("8 ends_with in 7 cases", op_count Ends_with = 8 && op_cases Ends_with = 7);
    ( "44 negated entries in 30 cases",
      List.length (List.filter (fun (_, _, neg, _, _) -> neg) all_entries)
      = 44
      && List.length
           (List.filter
              (fun c ->
                List.exists (fun (_, _, neg, _, _) -> neg) c.le_entries)
              live_expected_cases)
         = 30 );
    ( "43 negated contains, 1 negated ends_with, no negated starts_with",
      List.length
        (List.filter
           (fun (o, _, neg, _, _) -> neg && o = Contains)
           all_entries)
      = 43
      && List.length
           (List.filter
              (fun (o, _, neg, _, _) -> neg && o = Ends_with)
              all_entries)
         = 1
      && List.length
           (List.filter
              (fun (o, _, neg, _, _) -> neg && o = Starts_with)
              all_entries)
         = 0 );
    ( "127 stderr and 92 stdout channel entries",
      receiver_count "stderr" = 127 && receiver_count "stdout" = 92 );
    ( "28 line, 11 config, 6 expr receivers",
      receiver_count "line" = 28 && receiver_count "config" = 11
      && receiver_count "expr" = 6 );
    ( "24 distinct receivers, all identifiers",
      List.length
        (List.sort_uniq String.compare
           (List.map (fun (_, r, _, _, _) -> r) all_entries))
      = 24
      && List.for_all (fun (_, r, _, _, _) -> is_receiver r) all_entries );
    ( "9 format templates, all contains with a capture",
      List.length (List.filter (fun (_, _, _, fmt, _) -> fmt) all_entries)
      = 9
      && List.for_all
           (fun (o, _, _, fmt, v) ->
             (not fmt) || (o = Contains && String.contains v '{'))
           all_entries );
    ( "248 distinct values, none empty or non-ASCII",
      List.length
        (List.sort_uniq String.compare
           (List.map (fun (_, _, _, _, v) -> v) all_entries))
      = 248
      && List.for_all
           (fun (_, _, _, _, v) ->
             v <> ""
             && String.fold_left
                  (fun ok ch -> ok && Char.code ch < 128)
                  true v)
           all_entries );
    ( "2 newline, 2 tab, 3 ESC values, longest 143",
      List.length
        (List.filter
           (fun (_, _, _, _, v) -> String.contains v '\n')
           all_entries)
      = 2
      && List.length
           (List.filter
              (fun (_, _, _, _, v) -> String.contains v '\t')
              all_entries)
         = 2
      && List.length
           (List.filter
              (fun (_, _, _, _, v) -> String.contains v '\027')
              all_entries)
         = 3
      && List.fold_left
           (fun acc (_, _, _, _, v) -> max acc (String.length v))
           0 all_entries
         = 143 );
    ( "71 dynamic arguments in 43 cases",
      sum (fun c -> c.le_dyn) = 71
      && List.length
           (List.filter (fun c -> c.le_dyn > 0) live_expected_cases)
         = 43 );
    ( "dynamic split 0 doctor, 38 integration, 33 exec",
      domain_dyn Outcomes.Doctor_case = 0
      && domain_dyn Outcomes.Integration_case = 38
      && domain_dyn Outcomes.Exec_case = 33 );
    ( "372 total substring tests reconciles 301 + 71",
      List.length all_entries + sum (fun c -> c.le_dyn) = 372 );
    ( "21 cases both literal and dynamic, 241 neither",
      List.length
        (List.filter
           (fun c -> c.le_entries <> [] && c.le_dyn > 0)
           live_expected_cases)
      = 21
      && List.length
           (List.filter
              (fun c -> c.le_entries = [] && c.le_dyn = 0)
              live_expected_cases)
         = 241 );
  ]
