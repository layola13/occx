(* Cli completeness deepening round 7: doctor /
   integration / exec live-test exit-status surface
   (2026-12-24; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   5/6 pinned what the 424 live cases (doctor 18 +
   integration 270 + exec 136) feed the binary and
   the literal output text they expect, but not the
   process exit status each case demands.  This
   module transcribes that surface 1:1 per case, in
   body order, re-extracted independently from the
   upstream bodies anchored by the round-2 registry
   spans (string/comment/raw-string aware; the
   extracted (file, name) set equals the round-2
   registry exactly, 424 cases, no duplicates):
   every .success() / .failure() / .code(..) exit
   expectation in a case body, classified by how
   upstream spells it.  439 entries in 302 cases
   (doctor 13 in 11 cases, integration 274 in 195,
   exec 152 in 96; max 6 in one case); the other
   122 cases pin exit behaviour only through shared
   helpers, snapshots or returned Err.

   - Predicate_success 174 in 129 cases and
     Predicate_failure 69 in 63: assert_cmd Assert
     .success()/.failure() with no argument, detail
     = receiver terminal identifier ("chain" for a
     call-chain receiver, 172 + 67; the named
     receivers are output and assertion, once each
     per kind).
   - Predicate_code 16 in 16 cases: Assert
     .code(..), detail = argument verbatim ("1" x9,
     "0" x6, the dynamic exit_code x1 in
     exec_mcp_shutdown); 15 of the 16 are exec cases,
     the exit_code one the only integration entry,
     doctor none.
   - Status_success 143 in 106 cases:
     ExitStatus .success() on a status/login_status
     receiver, 83 asserted and 60 negated ([!] before
     the receiver chain, in 53 cases) -- the
     must-not-succeed surface spelled without
     assert_cmd.  No predicate or helper entry is
     negated.
   - Status_code 12 in 10 cases: status.code()
     compared in the same statement, detail = the
     Some(..) expectation verbatim (Some(1) x8,
     Some(7) x1, Some(if cfg!(windows) { 5 } else
     { expected }) x1); the 2 empty details are
     diagnostic re-reads inside an assert message
     (sandbox_network_proxy), counted, not guessed.
     8 of the 12 are doctor cases (doctor failure
     is exit 1), 3 integration, 1 exec.
   - Helper_success 25 in 8 cases: fixture.success
     (&[..]) in plugin_cli, the fixture helper that
     runs the command and demands success itself;
     detail = receiver, always "fixture".  No
     fixture.failure spelling occurs.
   - 30 cases demand both a success-side and a
     failure-side exit across their runs (positive
     and negative arms in one case).  Helper-body
     expectations outside the 424 case spans are
     not counted, matching rounds 2/4/5/6.

   Goldens cross-check the row set against the
   round-2 live registry (exact set equality), pin
   every aggregate and per-domain split above, and
   bound detail shapes (predicate receivers are
   identifiers, code arguments are 0/1/exit_code,
   status-code details are empty or Some(..)), so
   the transcriptions cannot drift.  Nothing here
   executes a process; live replay of the 424
   stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (exit-status data is upstream semantics
   copied 1:1). *)

type exit_kind =
  | Predicate_success
  | Predicate_failure
  | Predicate_code
  | Status_success
  | Status_code
  | Helper_success

type live_exit_case = {
  lx_file : string;
  lx_name : string;
  lx_entries : (exit_kind * bool * string) list;
      (* kind, negated, detail (receiver / code
         argument / Some(..) expectation), in body
         order *)
}

let lx file name entries =
  { lx_file = file; lx_name = name; lx_entries = entries }

let live_exit_cases =
  [
    lx "cli/tests/app_server.rs" "strict_config_rejects_unknown_config_fields_for_app_server" [(Predicate_failure, false, "chain")];
    lx "cli/tests/app_server.rs" "startup_helpers_report_unknown_overrides_as_json" [(Predicate_failure, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/app_server.rs" "app_server_preserves_config_overrides_across_subcommand" [(Predicate_failure, false, "chain")];
    lx "cli/tests/app_server.rs" "agents_accept_interactive_configuration_overrides" [(Predicate_failure, false, "chain")];
    lx "cli/tests/app_server.rs" "agents_reject_inputs_that_cannot_be_applied" [(Predicate_failure, false, "chain")];
    lx "cli/tests/app_server.rs" "app_server_respects_nonempty_log_filters_for_migration_warnings" [(Predicate_success, false, "chain")];
    lx "cli/tests/app_server.rs" "app_server_emits_json_info_events" [];
    lx "cli/tests/app_server.rs" "managed_daemon_rejects_the_server_login_method" [(Predicate_failure, false, "chain")];
    lx "cli/tests/app_server.rs" "app_server_loads_the_catalog_relative_to_the_launch_directory" [(Predicate_failure, false, "chain")];
    lx "cli/tests/app_server.rs" "app_server_selects_a_configured_model_provider" [(Predicate_success, false, "chain")];
    lx "cli/tests/app_server.rs" "app_server_uses_the_selected_credential_store_in_startup_config" [];
    lx "cli/tests/app_server.rs" "app_server_log_dir_is_relative_to_the_launch_directory" [(Predicate_success, false, "chain")];
    lx "cli/tests/app_server.rs" "app_server_warns_when_explicit_log_dir_is_a_file" [(Predicate_success, false, "chain")];
    lx "cli/tests/app_server.rs" "tui_without_daemon_explains_log_dir_paths_without_a_restart" [];
    lx "cli/tests/app_server.rs" "tui_groups_model_and_file_guidance_into_one_warning" [];
    lx "cli/tests/app_server.rs" "exec_explains_how_to_keep_the_same_paths" [];
    lx "cli/tests/app_server.rs" "app_server_keeps_sqlite_logs_in_overridden_sqlite_home" [(Predicate_success, false, "chain")];
    lx "cli/tests/app_server.rs" "app_server_preserves_the_existing_sqlite_logs_symlink" [(Predicate_success, false, "chain")];
    lx "cli/tests/app_server.rs" "print_startup_config_preserves_project_login_restrictions" [(Predicate_success, false, "chain")];
    lx "cli/tests/app_server.rs" "print_startup_config_rejects_sign_out_with_environment_access_token" [(Predicate_failure, false, "chain")];
    lx "cli/tests/app_server.rs" "print_startup_config_validates_configuration" [(Predicate_failure, false, "output"); (Predicate_success, false, "output")];
    lx "cli/tests/app_server.rs" "print_startup_config_is_independent_of_a_locked_history_database" [(Status_success, false, ""); (Status_success, false, "")];
    lx "cli/tests/app_server_daemon.rs" "managed_daemon_restarts_from_deleted_working_directory" [(Status_success, false, ""); (Status_success, false, "")];
    lx "cli/tests/app_server_daemon.rs" "bootstrap_updater_is_ready_in_deep_codex_home" [];
    lx "cli/tests/app_server_daemon.rs" "bootstrap_reports_updater_bind_failure" [(Status_success, true, "")];
    lx "cli/tests/app_server_daemon.rs" "start_applies_feature_overrides_only_when_launching" [(Status_success, false, "")];
    lx "cli/tests/app_server_daemon.rs" "explicit_restart_applies_feature_overrides_and_preserves_saved_settings" [(Status_success, false, ""); (Status_success, true, "")];
    lx "cli/tests/app_server_daemon.rs" "managed_identity_survives_locale_and_timezone_changes" [(Status_success, false, ""); (Status_success, false, ""); (Status_success, true, "")];
    lx "cli/tests/app_server_daemon.rs" "package_ownership_check_does_not_start_an_updater" [(Status_success, false, "")];
    lx "cli/tests/app_server_daemon.rs" "managed_starts_ensure_one_updater_and_recover_a_missing_one" [];
    lx "cli/tests/app_server_daemon.rs" "managed_start_succeeds_when_updater_record_is_invalid" [];
    lx "cli/tests/app_server_daemon.rs" "wall_clock_shift_keeps_server_and_updater_managed" [];
    lx "cli/tests/app_server_daemon.rs" "managed_daemon_and_updater_start_with_busybox_ps" [(Status_success, false, "")];
    lx "cli/tests/app_server_daemon.rs" "managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin" [(Status_success, false, "")];
    lx "cli/tests/app_server_daemon.rs" "restart_applies_saved_updater_preference" [];
    lx "cli/tests/app_server_daemon.rs" "unmanaged_app_server_does_not_launch_updater" [(Status_success, false, "")];
    lx "cli/tests/app_server_daemon.rs" "manual_update_rejects_an_unowned_installation" [];
    lx "cli/tests/app_server_daemon/package.rs" "packaged_daemon_start_and_explicit_replacement" [];
    lx "cli/tests/app_server_daemon/package.rs" "packaged_daemon_restart_seeds_local_package" [];
    lx "cli/tests/app_server_daemon/package.rs" "packaged_daemon_bootstrap_seeds_local_package" [];
    lx "cli/tests/app_server_daemon/package.rs" "packaged_daemon_explicit_replacement_migrates_running_legacy" [];
    lx "cli/tests/app_server_daemon_windows.rs" "winget_package_starts_and_reselects_daemon" [(Status_success, false, ""); (Status_success, true, ""); (Status_success, false, "")];
    lx "cli/tests/app_server_proxy.rs" "pipes_stdin_and_stdout_through_socket" [(Status_success, false, "")];
    lx "cli/tests/arg0_dispatch.rs" "fd_launch_dispatches_to_linux_sandbox" [(Predicate_success, false, "chain")];
    lx "cli/tests/cloud_config.rs" "list_and_get_resolve_cloud_managed_mcp_without_writing_user_config" [];
    lx "cli/tests/cloud_config.rs" "login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials" [(Status_success, false, "")];
    lx "cli/tests/cloud_config.rs" "add_and_remove_preserve_cloud_managed_resources" [(Status_success, true, "")];
    lx "cli/tests/cloud_config.rs" "tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection" [(Status_success, true, "")];
    lx "cli/tests/cloud_config.rs" "startup_config_loads_managed_policy_or_reports_cloud_failure" [(Status_success, false, "")];
    lx "cli/tests/cloud_config.rs" "startup_config_sign_out_reloads_policy_without_starting_runtime" [(Status_success, true, "")];
    lx "cli/tests/cloud_config.rs" "supplied_tokens_fetch_managed_policy_for_consumption_workspaces" [];
    lx "cli/tests/cloud_config.rs" "remote_exec_server_loads_cloud_provider_with_chatgpt_auth" [];
    lx "cli/tests/cloud_config.rs" "remote_exec_server_api_key_skips_chatgpt_cloud_config" [];
    lx "cli/tests/cloud_config.rs" "remote_exec_server_cloud_policy_denies_registration" [];
    lx "cli/tests/daemon_startup.rs" "auto_daemon_start_attaches_to_shared_server" [];
    lx "cli/tests/daemon_startup.rs" "terminal_resume_reports_the_native_executable_and_clears_on_quit" [];
    lx "cli/tests/daemon_startup.rs" "agents_can_offer_restart_for_managed_daemon" [];
    lx "cli/tests/daemon_startup.rs" "agents_no_daemon_uses_embedded_even_with_a_running_daemon" [];
    lx "cli/tests/daemon_startup.rs" "signed_out_custom_oss_provider_skips_a_running_daemon" [];
    lx "cli/tests/daemon_startup.rs" "signed_out_configured_oss_provider_skips_daemon_auto_start" [];
    lx "cli/tests/daemon_startup.rs" "agents_defers_launch_directory_trust_until_starting_a_task" [];
    lx "cli/tests/daemon_startup.rs" "agents_cancels_folder_consent_when_daemon_restarts" [];
    lx "cli/tests/daemon_startup.rs" "startup_folder_consent_explains_connection_loss" [];
    lx "cli/tests/daemon_startup.rs" "discovered_managed_daemon_can_restart_with_auto_start_disabled" [];
    lx "cli/tests/daemon_startup.rs" "incompatible_daemon_can_cancel" [];
    lx "cli/tests/daemon_startup.rs" "incompatible_daemon_can_run_embedded" [];
    lx "cli/tests/daemon_startup.rs" "incompatible_daemon_can_restart_with_confirmed_settings" [];
    lx "cli/tests/daemon_startup.rs" "fresh_daemon_requires_confirmation_to_disable_shared_features" [];
    lx "cli/tests/daemon_startup.rs" "stopped_daemon_requires_confirmation_to_disable_persisted_features" [];
    lx "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_resume_picker" [];
    lx "cli/tests/daemon_startup.rs" "missing_resume_prints_the_migration_hint_once_before_the_error" [];
    lx "cli/tests/daemon_startup.rs" "database_recovery_prints_the_migration_hint_once_before_the_error" [];
    lx "cli/tests/daemon_startup.rs" "add_dir_failure_prints_the_migration_hint_once_before_exiting" [];
    lx "cli/tests/daemon_startup.rs" "resume_picker_escape_preserves_approve_for_me" [];
    lx "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_fork_picker" [];
    lx "cli/tests/daemon_startup.rs" "daemon_auto_start_preserves_bedrock_onboarding" [];
    lx "cli/tests/daemon_startup.rs" "elevated_local_tui_uses_embedded_without_starting_daemon" [(Status_success, true, "")];
    lx "cli/tests/daemon_startup.rs" "restrictive_launcher_uses_embedded_if_daemon_cannot_start" [(Status_success, false, "")];
    lx "cli/tests/daemon_startup.rs" "bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" [];
    lx "cli/tests/daemon_telemetry.rs" "foreground_update_honors_metrics_exporter_and_reports_unconfirmed" [(Status_success, true, "")];
    lx "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_state_and_removes_memory_dir" [(Predicate_success, false, "chain")];
    lx "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_memories_db_without_state_db" [(Predicate_success, false, "chain")];
    lx "cli/tests/debug_models.rs" "debug_models_bundled_prints_json" [(Status_success, false, "")];
    lx "cli/tests/debug_models.rs" "debug_models_default_prints_json_without_auth" [(Status_success, false, "")];
    lx "cli/tests/delete.rs" "missing_session_fails_before_delete_confirmation" [(Predicate_failure, false, "chain")];
    lx "cli/tests/doctor_enterprise_network.rs" "network_only_selects_checks_without_database_or_mcp_scans" [(Status_success, false, "")];
    lx "cli/tests/doctor_enterprise_network.rs" "network_only_reports_recoverable_config_warnings_and_effective_config" [(Status_success, false, ""); (Status_success, false, "")];
    lx "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_does_not_guess_probe_targets" [(Status_code, false, "Some(1)")];
    lx "cli/tests/doctor_enterprise_network.rs" "network_only_human_output" [(Status_success, false, "")];
    lx "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_human_output" [(Status_code, false, "Some(1)")];
    lx "cli/tests/doctor_enterprise_network.rs" "doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements" [];
    lx "cli/tests/doctor_enterprise_network.rs" "invalid_custom_ca_falls_back_to_system_roots" [];
    lx "cli/tests/doctor_enterprise_network.rs" "doctor_reports_macos_system_proxy_configuration_and_policy" [];
    lx "cli/tests/doctor_path_safety.rs" "startup_and_doctor_do_not_execute_path_helpers" [(Predicate_failure, false, "chain")];
    lx "cli/tests/doctor_path_safety.rs" "non_interactive_dumb_terminal_preserves_other_doctor_failures" [(Status_code, false, "Some(1)")];
    lx "cli/tests/doctor_path_safety.rs" "doctor_reports_failed_database_paths" [(Status_code, false, "Some(1)"); (Status_code, false, "Some(1)")];
    lx "cli/tests/doctor_path_safety.rs" "doctor_redacts_failed_database_paths_in_json" [(Status_code, false, "Some(1)")];
    lx "cli/tests/doctor_path_safety.rs" "doctor_reports_only_safe_config_error_metadata" [(Status_code, false, "Some(1)")];
    lx "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_tui_mode" [];
    lx "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_filesystem_paths" [];
    lx "cli/tests/doctor_path_safety.rs" "filesystem_probe_does_not_load_configuration" [(Status_code, false, "Some(if cfg!(windows) { 5 } else { expected })")];
    lx "cli/tests/doctor_path_safety.rs" "interactive_tmux_startup_does_not_execute_workspace_helpers" [];
    lx "cli/tests/doctor_path_safety.rs" "feedback_with_logs_does_not_execute_path_helpers" [];
    lx "cli/tests/exec_mcp_shutdown.rs" "exec_cleans_up_stdio_mcp_grandchildren" [(Predicate_code, false, "exit_code")];
    lx "cli/tests/exec_server.rs" "strict_config_rejects_unknown_config_fields_for_exec_server" [(Predicate_failure, false, "chain")];
    lx "cli/tests/exec_server.rs" "local_exec_server_ignores_invalid_config_without_strict_config" [(Predicate_success, false, "chain")];
    lx "cli/tests/exec_server.rs" "local_exec_server_projects_global_mxc_preference" [(Predicate_success, false, "chain")];
    lx "cli/tests/exec_server.rs" "local_exec_server_accepts_concurrent_requests_flag" [(Predicate_success, false, "chain")];
    lx "cli/tests/exec_server.rs" "local_exec_server_allows_disabled_parent_lifetime_environment_variable" [(Predicate_success, false, "chain")];
    lx "cli/tests/exec_server.rs" "remote_exec_server_pat_follows_stored_rotation" [];
    lx "cli/tests/exec_server.rs" "remote_exec_server_pat_rejects_account_switch" [];
    lx "cli/tests/exec_server.rs" "remote_exec_server_pat_stops_using_removed_credentials" [];
    lx "cli/tests/exec_server.rs" "remote_exec_server_pat_reuses_metadata_during_authapi_outage" [];
    lx "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_outage" [];
    lx "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_timeout" [];
    lx "cli/tests/exec_server.rs" "remote_exec_server_gracefully_stops_when_parent_stdin_closes" [(Status_success, false, "")];
    lx "cli/tests/exec_server.rs" "forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand" [(Status_success, true, "")];
    lx "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" [(Status_success, false, "")];
    lx "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_never_fall_back_for_another_environment" [(Status_success, true, "")];
    lx "cli/tests/exec_server.rs" "local_exec_server_flushes_telemetry_on_stdio_disconnect" [(Status_success, false, "")];
    lx "cli/tests/exec_server.rs" "local_exec_server_exits_successfully_on_sigterm" [(Status_success, false, "")];
    lx "cli/tests/exec_server/auth_refresh_tests.rs" "executor_startup_rejects_agent_identity_before_cloud_config" [(Status_success, true, "")];
    lx "cli/tests/exec_server/auth_refresh_tests.rs" "noise_executor_refreshes_on_401_and_reloads_rotated_credentials" [(Status_success, false, "")];
    lx "cli/tests/exec_server/pid_namespace_tests.rs" "pid_inheritance_is_startup_only_for_process_and_filesystem_helpers" [(Status_success, true, ""); (Status_success, false, "")];
    lx "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_gates_rpc_connections" [];
    lx "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_inapplicable_transports" [(Predicate_failure, false, "chain")];
    lx "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_invalid_configuration" [(Predicate_failure, false, "chain")];
    lx "cli/tests/exec_server_websocket_auth.rs" "app_server_executor_auth_supports_tokens_and_legacy_configuration" [];
    lx "cli/tests/execpolicy.rs" "execpolicy_check_matches_expected_json" [(Status_success, false, "")];
    lx "cli/tests/execpolicy.rs" "execpolicy_check_includes_justification_when_present" [(Status_success, false, "")];
    lx "cli/tests/features.rs" "reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "config_overrides_reject_new_fields_even_without_strict_config" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "mcp_list_reports_invalid_keybinding_reason" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "interactive_validates_config_before_requiring_terminal" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "features_enable_writes_feature_flag_to_config" [(Predicate_success, false, "chain")];
    lx "cli/tests/features.rs" "features_disable_writes_feature_flag_to_config" [(Predicate_success, false, "chain")];
    lx "cli/tests/features.rs" "features_enable_under_development_feature_prints_warning" [(Predicate_success, false, "chain")];
    lx "cli/tests/features.rs" "features_list_is_sorted_alphabetically_by_feature_name" [(Predicate_success, false, "chain")];
    lx "cli/tests/features.rs" "features_list_honors_cloud_managed_feature_requirements" [(Predicate_success, false, "chain")];
    lx "cli/tests/features.rs" "cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "cloud_resume_rejects_include_non_interactive_before_connecting" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "cloud_launch_rejects_unsupported_execution_settings_before_connecting" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "remote_start_rejects_add_dir_before_connecting" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "remote_start_rejects_writable_root_overrides_before_connecting" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "remote_start_allows_network_access_overrides_before_requiring_terminal" [(Predicate_failure, false, "chain")];
    lx "cli/tests/features.rs" "no_daemon_rejects_queue_and_explicit_remote_targets" [(Predicate_failure, false, "chain")];
    lx "cli/tests/login.rs" "git_credential_advertises_authtype_before_login" [(Predicate_success, false, "chain")];
    lx "cli/tests/login.rs" "git_credential_reads_only_the_first_record" [(Predicate_success, false, "chain")];
    lx "cli/tests/login.rs" "git_credential_declines_personal_access_tokens_without_a_lookup" [(Predicate_success, false, "chain")];
    lx "cli/tests/login.rs" "login_with_api_key_reads_stdin_and_writes_auth_json" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_failure, false, "chain")];
    lx "cli/tests/login.rs" "api_key_auth_commands_work_when_log_dir_is_unavailable" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/login.rs" "login_status_reports_auth_storage_errors" [(Predicate_failure, false, "chain")];
    lx "cli/tests/login.rs" "login_status_validates_configured_workload_identity" [(Predicate_failure, false, "chain")];
    lx "cli/tests/login.rs" "login_status_explains_unsupported_workload_identity_routing" [(Predicate_failure, false, "chain")];
    lx "cli/tests/login.rs" "logout_clears_only_the_selected_bedrock_provider" [(Predicate_success, false, "chain")];
    lx "cli/tests/login.rs" "logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities" [(Predicate_success, false, "chain")];
    lx "cli/tests/login.rs" "logout_survives_enterprise_cleanup_failure_with_xaa_disabled" [(Predicate_failure, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/login.rs" "login_with_access_token_rejects_invalid_jwt" [(Predicate_failure, false, "chain")];
    lx "cli/tests/login.rs" "debug_prompt_input_follows_authenticated_attribution_setting" [(Status_success, false, "")];
    lx "cli/tests/login.rs" "device_login_revokes_existing_auth_before_requesting_new_tokens" [(Predicate_success, false, "chain")];
    lx "cli/tests/marketplace_add.rs" "marketplace_add_git_source_cleans_staging_after_failures" [(Status_success, false, ""); (Predicate_failure, false, "chain"); (Predicate_success, false, "chain"); (Predicate_failure, false, "chain")];
    lx "cli/tests/marketplace_add.rs" "marketplace_add_local_directory_source" [(Predicate_success, false, "chain")];
    lx "cli/tests/marketplace_add.rs" "marketplace_add_json_prints_add_outcome" [(Predicate_success, false, "chain")];
    lx "cli/tests/marketplace_add.rs" "marketplace_add_rejects_local_manifest_file_source" [(Predicate_failure, false, "chain")];
    lx "cli/tests/marketplace_add.rs" "marketplace_add_rejects_sparse_for_local_directory_source" [(Predicate_failure, false, "chain")];
    lx "cli/tests/marketplace_remove.rs" "marketplace_remove_deletes_config_and_installed_root" [(Predicate_success, false, "chain")];
    lx "cli/tests/marketplace_remove.rs" "marketplace_remove_json_prints_remove_outcome" [(Predicate_success, false, "chain")];
    lx "cli/tests/marketplace_remove.rs" "marketplace_remove_rejects_unknown_marketplace" [(Predicate_failure, false, "chain")];
    lx "cli/tests/marketplace_remove.rs" "marketplace_remove_preserves_marketplace_referenced_by_session_config" [(Predicate_failure, false, "chain")];
    lx "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_runs_under_plugin" [(Predicate_success, false, "chain")];
    lx "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_json_prints_upgrade_outcome" [(Status_success, false, ""); (Predicate_success, false, "chain")];
    lx "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_no_longer_runs_at_top_level" [(Predicate_failure, false, "chain")];
    lx "cli/tests/mcp_add_remove.rs" "add_and_remove_server_updates_global_config" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/mcp_add_remove.rs" "npm_server_names_round_trip_through_cli" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/mcp_add_remove.rs" "disabled_oauth_store_skips_local_login_and_reports_skipped_logout" [(Predicate_success, false, "chain"); (Predicate_failure, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/mcp_add_remove.rs" "add_and_login_discover_oauth_through_configured_http_proxy" [(Status_success, true, ""); (Status_success, true, "")];
    lx "cli/tests/mcp_add_remove.rs" "profile_mcp_reports_legacy_profile_migration" [(Predicate_failure, false, "chain")];
    lx "cli/tests/mcp_add_remove.rs" "add_with_env_preserves_key_order_and_values" [(Predicate_success, false, "chain")];
    lx "cli/tests/mcp_add_remove.rs" "add_streamable_http_without_manual_token" [(Predicate_success, false, "chain")];
    lx "cli/tests/mcp_add_remove.rs" "add_rejects_blank_client_credentials_before_saving" [(Predicate_failure, false, "chain")];
    lx "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_custom_env_var" [(Predicate_success, false, "chain")];
    lx "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_oauth_options" [(Predicate_success, false, "chain")];
    lx "cli/tests/mcp_add_remove.rs" "add_persists_issuer_bound_callback_before_starting_oauth" [(Predicate_failure, false, "chain")];
    lx "cli/tests/mcp_add_remove.rs" "add_streamable_http_rejects_removed_flag" [(Predicate_failure, false, "chain")];
    lx "cli/tests/mcp_add_remove.rs" "add_cant_add_command_and_url" [(Predicate_failure, false, "chain")];
    lx "cli/tests/mcp_list.rs" "list_shows_empty_state" [(Status_success, false, "")];
    lx "cli/tests/mcp_list.rs" "api_key_auth_exposes_api_curated_plugin_mcp_servers" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/mcp_list.rs" "list_discovers_local_oauth_server_through_environment_proxy" [(Status_success, false, "")];
    lx "cli/tests/mcp_list.rs" "list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited" [(Predicate_success, false, "chain")];
    lx "cli/tests/mcp_list.rs" "list_with_macos_proxy_resolution_does_not_panic" [(Status_success, false, "")];
    lx "cli/tests/mcp_list.rs" "list_and_get_render_expected_output" [(Predicate_success, false, "chain"); (Status_success, false, ""); (Status_success, false, ""); (Status_success, false, ""); (Predicate_success, false, "chain")];
    lx "cli/tests/mcp_list.rs" "get_reports_removal_scope_for_profile_servers" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/mcp_list.rs" "list_and_get_redact_http_headers_helper" [(Status_success, false, ""); (Status_success, false, "")];
    lx "cli/tests/mcp_list.rs" "get_disabled_server_shows_single_line" [(Predicate_success, false, "chain"); (Status_success, false, "")];
    lx "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_and_saves_credentials" [];
    lx "cli/tests/mcp_login.rs" "no_browser_prefers_challenge_scopes_for_preregistered_client" [];
    lx "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_with_client_secret" [];
    lx "cli/tests/mcp_login.rs" "add_persists_client_secret_for_subsequent_login_without_disclosure" [(Status_success, true, "")];
    lx "cli/tests/mcp_login.rs" "no_browser_rejects_invalid_callbacks_without_exchanging_tokens" [(Status_success, true, "")];
    lx "cli/tests/mcp_login.rs" "no_browser_accepts_http_callback_while_terminal_input_remains_open" [(Status_success, false, "")];
    lx "cli/tests/mcp_login.rs" "no_browser_retries_rejected_discovered_scopes_with_pasteback" [(Status_success, false, "")];
    lx "cli/tests/mcp_login.rs" "no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" [(Status_success, true, "")];
    lx "cli/tests/migrate_nfs_db.rs" "migration_requires_consent_and_preserves_shared_database_mode" [(Predicate_success, false, "chain"); (Predicate_failure, false, "chain"); (Predicate_failure, false, "chain"); (Predicate_failure, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "marketplace_list_shows_configured_marketplace_names" [(Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "marketplace_list_json_prints_configured_marketplaces" [(Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "marketplace_list_json_includes_configured_git_marketplace_source" [(Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "marketplace_list_json_keys_configured_source_by_root" [(Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "marketplace_list_includes_home_marketplace_when_present" [(Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "marketplace_list_includes_root_when_plugins_are_filtered_out" [(Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_missing" [];
    lx "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_name_is_invalid" [];
    lx "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_local_marketplace_source_is_missing" [(Predicate_failure, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_home_marketplace_is_malformed" [(Predicate_failure, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed" [];
    lx "cli/tests/plugin_cli.rs" "plugin_list_prints_plugins_in_a_table" [(Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_list_succeeds_when_stdout_closes_early" [];
    lx "cli/tests/plugin_cli.rs" "plugin_list_json_succeeds_when_stdout_closes_early" [];
    lx "cli/tests/plugin_cli.rs" "plugin_list_json_prints_available_plugins_when_requested" [(Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_list_json_includes_configured_git_marketplace_source" [(Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_list_json_prints_installed_plugins" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_list_available_requires_json" [(Predicate_failure, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_list_shows_installed_version_when_plugin_is_installed" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_list_excludes_unconfigured_repo_local_marketplaces" [(Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_list_fails_when_configured_marketplace_snapshot_is_missing" [];
    lx "cli/tests/plugin_cli.rs" "plugin_list_ignores_implicit_system_marketplace_roots_without_manifests" [(Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_list_fails_for_custom_marketplace_under_system_root" [(Predicate_failure, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_list_hides_version_for_cached_but_unconfigured_plugin" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_add_and_remove_updates_installed_plugin_config" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_add_json_prints_install_outcome" [(Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_remove_json_prints_remove_outcome" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_add_rejects_unconfigured_repo_local_marketplaces" [(Predicate_failure, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_add_fails_when_configured_marketplace_snapshot_is_malformed" [];
    lx "cli/tests/plugin_cli.rs" "plugin_add_reinstalls_from_configured_marketplace_snapshot" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_remove_works_after_marketplace_is_removed" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_failure, false, "chain")];
    lx "cli/tests/plugin_cli.rs" "remote_plugin_list_json_reads_only_the_installed_inventory" [(Helper_success, false, "fixture"); (Helper_success, false, "fixture")];
    lx "cli/tests/plugin_cli.rs" "remote_plugin_list_json_falls_back_to_catalog_for_missing_version" [(Helper_success, false, "fixture")];
    lx "cli/tests/plugin_cli.rs" "remote_plugin_listing_replaces_local_curated_catalog" [(Helper_success, false, "fixture"); (Helper_success, false, "fixture"); (Helper_success, false, "fixture"); (Helper_success, false, "fixture"); (Helper_success, false, "fixture"); (Helper_success, false, "fixture")];
    lx "cli/tests/plugin_cli.rs" "remote_plugin_listing_preserves_local_curated_only_when_fetch_fails" [(Helper_success, false, "fixture"); (Helper_success, false, "fixture"); (Helper_success, false, "fixture")];
    lx "cli/tests/plugin_cli.rs" "remote_plugin_add_list_and_remove" [(Helper_success, false, "fixture"); (Helper_success, false, "fixture"); (Helper_success, false, "fixture"); (Helper_success, false, "fixture"); (Helper_success, false, "fixture"); (Helper_success, false, "fixture")];
    lx "cli/tests/plugin_cli.rs" "remote_plugin_add_refreshes_cached_catalog_on_name_miss" [(Helper_success, false, "fixture"); (Helper_success, false, "fixture")];
    lx "cli/tests/plugin_cli.rs" "remote_plugin_add_limits_catalog_refresh_without_mutation" [(Helper_success, false, "fixture"); (Status_success, true, "")];
    lx "cli/tests/plugin_cli.rs" "remote_plugin_install_checks_policy_and_bundle_before_mutation" [(Status_success, true, "")];
    lx "cli/tests/plugin_cli.rs" "remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled" [(Helper_success, false, "fixture"); (Helper_success, false, "fixture"); (Helper_success, false, "fixture"); (Status_success, true, ""); (Helper_success, false, "fixture")];
    lx "cli/tests/queue.rs" "queue_submits_message_to_remote_app_server" [(Status_success, false, "")];
    lx "cli/tests/queue.rs" "queue_succeeds_when_another_server_owns_the_thread" [(Status_success, false, "")];
    lx "cli/tests/queue.rs" "queue_does_not_fallback_from_unsupported_explicit_remote" [(Status_success, true, "")];
    lx "cli/tests/queue.rs" "queue_rejects_empty_message" [(Status_success, true, "")];
    lx "cli/tests/queue.rs" "queue_rejects_unsupported_options" [(Status_success, true, "")];
    lx "cli/tests/queue.rs" "exec_keeps_saved_approval_settings_for_local_and_remote" [(Status_success, false, "")];
    lx "cli/tests/queue.rs" "remote_session_commands_with_workload_identity_use_server_auth" [(Status_success, false, ""); (Status_success, false, ""); (Status_success, true, ""); (Status_success, false, ""); (Status_success, true, ""); (Status_success, false, "")];
    lx "cli/tests/queue.rs" "remote_exec_rejects_conflicting_endpoints" [(Status_success, true, "")];
    lx "cli/tests/queue.rs" "tui_session_commands_reject_conflicting_remotes_before_token_lookup" [(Status_success, true, "")];
    lx "cli/tests/queue.rs" "remote_session_commands_validate_config" [(Status_success, true, "")];
    lx "cli/tests/queue.rs" "queue_rejects_local_daemon_that_does_not_support_queueing" [(Status_success, true, "")];
    lx "cli/tests/queue.rs" "queue_rejects_overrides_that_bypass_local_daemon" [];
    lx "cli/tests/queue.rs" "queue_rejects_fallback_when_daemon_refuses_handshake" [];
    lx "cli/tests/remote_exec.rs" "remote_exec_forwards_model_and_effort_and_preserves_omitted_settings" [(Status_success, false, "")];
    lx "cli/tests/remote_exec.rs" "remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting" [(Status_success, true, "")];
    lx "cli/tests/rollout_trace.rs" "enabled_recording_cannot_silently_fail_to_start" [(Predicate_success, false, "chain")];
    lx "cli/tests/rollout_trace.rs" "accepted_output_survives_success_and_stream_failure" [(Predicate_success, false, "chain")];
    lx "cli/tests/rollout_trace.rs" "accepted_output_survives_interruption_and_shutdown" [(Predicate_success, false, "chain")];
    lx "cli/tests/sandbox_cloud_config.rs" "sandbox_fetches_and_enforces_cloud_managed_permission_profile" [];
    lx "cli/tests/sandbox_cloud_config.rs" "sandbox_loads_cloud_provider_for_cua_style_invocation" [];
    lx "cli/tests/sandbox_cloud_config.rs" "credential_masking_keeps_files_unchanged_without_file_opt_in" [(Status_success, true, "")];
    lx "cli/tests/sandbox_cloud_config.rs" "sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin" [(Status_success, true, "")];
    lx "cli/tests/sandbox_cloud_config.rs" "conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential" [(Status_success, true, ""); (Status_success, false, "")];
    lx "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_blocks_direct_loopback_access" [(Status_code, false, "Some(7)"); (Status_code, false, "")];
    lx "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_allows_explicit_loopback_access" [(Status_success, false, ""); (Status_code, false, "")];
    lx "cli/tests/sandbox_tty.rs" "sandbox_blocks_terminal_input_injection" [(Status_success, true, ""); (Status_success, false, "")];
    lx "cli/tests/sandbox_uninstall.rs" "uninstall_help_and_invalid_arguments_preserve_user_data" [(Predicate_success, false, "chain"); (Predicate_failure, false, "chain")];
    lx "cli/tests/shared_sandbox_launcher.rs" "terminal_resume_credentials_stay_out_of_sandbox_children" [(Predicate_success, false, "chain")];
    lx "cli/tests/shared_sandbox_launcher.rs" "launcher_accepts_socket_backed_controller_stdio" [];
    lx "cli/tests/shared_sandbox_launcher.rs" "helper_cwd_symlinks_do_not_skip_project_config" [(Predicate_success, false, "chain")];
    lx "cli/tests/shared_sandbox_launcher.rs" "helpers_cannot_write_to_each_others_roots" [];
    lx "cli/tests/shared_sandbox_launcher.rs" "stdin_backpressure_preserves_input" [];
    lx "cli/tests/shared_sandbox_launcher.rs" "exited_ids_can_be_reused_immediately" [];
    lx "cli/tests/shared_sandbox_launcher.rs" "exited_helper_preserves_output_without_waiting_for_its_descendant" [];
    lx "cli/tests/shared_sandbox_launcher.rs" "invalid_request_exits_while_controller_stdin_is_open" [(Predicate_success, false, "chain")];
    lx "cli/tests/shared_sandbox_launcher.rs" "controller_eof_stops_a_launcher_with_blocked_output" [];
    lx "cli/tests/statsig_startup.rs" "harness_startup_requests_statsig_evaluations" [];
    lx "cli/tests/update.rs" "update_does_not_start_interactive_prompt" [(Predicate_failure, false, "chain")];
    lx "cli/tests/worktree.rs" "terminal_queries_reply_once_across_every_split" [];
    lx "cli/tests/worktree.rs" "interactive_worktree_start_and_fork_bind_owner_before_turn" [];
    lx "cli/tests/worktree.rs" "daemon_worktree_start_and_fork_bind_owner_before_turn" [];
    lx "exec/tests/event_processor_with_json_output.rs" "json_reports_tool_attempts_without_thread_items" [(Predicate_success, false, "chain")];
    lx "exec/tests/event_processor_with_json_output.rs" "map_todo_items_preserves_text_and_completion_state" [];
    lx "exec/tests/event_processor_with_json_output.rs" "session_configured_produces_thread_started_event" [];
    lx "exec/tests/event_processor_with_json_output.rs" "turn_started_emits_turn_started_event" [];
    lx "exec/tests/event_processor_with_json_output.rs" "command_execution_started_and_completed_translate_to_thread_events" [];
    lx "exec/tests/event_processor_with_json_output.rs" "empty_reasoning_items_are_ignored" [];
    lx "exec/tests/event_processor_with_json_output.rs" "unsupported_items_do_not_consume_synthetic_ids" [];
    lx "exec/tests/event_processor_with_json_output.rs" "reasoning_items_emit_summary_not_raw_content" [];
    lx "exec/tests/event_processor_with_json_output.rs" "web_search_completion_preserves_query_and_action" [];
    lx "exec/tests/event_processor_with_json_output.rs" "web_search_page_actions_and_results_survive_json_output" [];
    lx "exec/tests/event_processor_with_json_output.rs" "web_search_start_and_completion_reuse_item_id" [];
    lx "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_begin_and_end_emit_item_events" [];
    lx "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_failure_sets_failed_status" [];
    lx "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_defaults_arguments_and_preserves_structured_content" [];
    lx "exec/tests/event_processor_with_json_output.rs" "collab_spawn_begin_and_end_emit_item_events" [];
    lx "exec/tests/event_processor_with_json_output.rs" "file_change_completion_maps_change_kinds" [];
    lx "exec/tests/event_processor_with_json_output.rs" "file_change_declined_maps_to_failed_status" [];
    lx "exec/tests/event_processor_with_json_output.rs" "agent_message_item_preserves_phase_and_updates_final_message" [];
    lx "exec/tests/event_processor_with_json_output.rs" "agent_message_item_started_is_ignored" [];
    lx "exec/tests/event_processor_with_json_output.rs" "reasoning_item_completed_uses_synthetic_id" [];
    lx "exec/tests/event_processor_with_json_output.rs" "warning_event_produces_error_item" [];
    lx "exec/tests/event_processor_with_json_output.rs" "plan_update_emits_started_then_updated_then_completed" [];
    lx "exec/tests/event_processor_with_json_output.rs" "plan_update_after_completion_starts_new_todo_list_with_new_id" [];
    lx "exec/tests/event_processor_with_json_output.rs" "token_usage_update_is_emitted_on_turn_completion" [];
    lx "exec/tests/event_processor_with_json_output.rs" "turn_completion_recovers_final_message_from_turn_items" [];
    lx "exec/tests/event_processor_with_json_output.rs" "turn_completion_reconciles_started_items_from_turn_items" [];
    lx "exec/tests/event_processor_with_json_output.rs" "turn_completion_overwrites_stale_final_message_from_turn_items" [];
    lx "exec/tests/event_processor_with_json_output.rs" "turn_completion_preserves_streamed_final_message_without_repeating_it" [];
    lx "exec/tests/event_processor_with_json_output.rs" "failed_turn_clears_stale_final_message" [];
    lx "exec/tests/event_processor_with_json_output.rs" "turn_completion_falls_back_to_final_plan_text" [];
    lx "exec/tests/event_processor_with_json_output.rs" "turn_failure_prefers_structured_error_message" [];
    lx "exec/tests/event_processor_with_json_output.rs" "model_reroute_surfaces_as_error_item" [];
    lx "exec/tests/suite/add_dir.rs" "accepts_add_dir_flag" [(Predicate_code, false, "0")];
    lx "exec/tests/suite/add_dir.rs" "accepts_multiple_add_dir_flags" [(Predicate_code, false, "0")];
    lx "exec/tests/suite/agents_md.rs" "exec_includes_workspace_agents_md_in_request" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/agents_md.rs" "exec_prefers_workspace_agents_override_md" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/apply_patch.rs" "test_standalone_exec_cli_can_use_apply_patch" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/apply_patch.rs" "test_apply_patch_tool" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/apply_patch.rs" "human_output_prints_unchanged_turn_diff_once" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/apply_patch.rs" "nested_apply_patch_alias_works_with_restricted_reads" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/apply_patch.rs" "test_apply_patch_freeform_tool" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/apply_patch.rs" "shutdown_flushes_completed_turn_and_file_diff" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/approval_policy.rs" "exec_resume_last_without_a_thread_uses_fresh_exec_policy" [];
    lx "exec/tests/suite/approval_policy.rs" "exec_warns_about_human_approval_for_granular_policy" [];
    lx "exec/tests/suite/approval_policy.rs" "exec_preserves_on_request_for_auto_review_config" [];
    lx "exec/tests/suite/approval_policy.rs" "exec_approve_for_me_flag_sets_approval_mode_and_sandbox" [];
    lx "exec/tests/suite/approval_policy.rs" "exec_bypass_preserves_never_for_auto_review_config" [];
    lx "exec/tests/suite/approval_policy.rs" "exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" [];
    lx "exec/tests/suite/auth_env.rs" "exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" [(Predicate_code, false, "1")];
    lx "exec/tests/suite/auth_env.rs" "exec_uses_codex_api_key_env_var" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/auth_env.rs" "exec_api_key_cannot_discard_stored_workspace_network_policy" [(Predicate_failure, false, "chain")];
    lx "exec/tests/suite/auth_env.rs" "exec_bootstrap_rejects_redirected_oauth_and_cloud_policy" [(Status_success, true, "")];
    lx "exec/tests/suite/completion_backfill_tests.rs" "ignores_unrelated_turn_completion_before_backfilling_primary_turn" [(Status_success, false, "")];
    lx "exec/tests/suite/completion_backfill_tests.rs" "failed_review_target_ends_turn_with_git_error" [(Predicate_code, false, "1")];
    lx "exec/tests/suite/completion_backfill_tests.rs" "failed_fork_recovers_only_its_own_turn" [(Predicate_success, false, "chain"); (Predicate_code, false, "1")];
    lx "exec/tests/suite/completion_backfill_tests.rs" "follows_active_goal_until_final_answer" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_is_selected_per_turn" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_requires_a_supported_turn" [(Predicate_failure, false, "chain")];
    lx "exec/tests/suite/daybreak.rs" "exec_resolves_daybreak_for_api_keys_and_allows_an_off_override" [(Predicate_success, false, "chain"); (Predicate_failure, false, "chain")];
    lx "exec/tests/suite/daybreak.rs" "exec_rejects_daybreak_for_non_openai_provider" [(Predicate_failure, false, "chain")];
    lx "exec/tests/suite/daybreak.rs" "exec_custom_provider_daybreak_uses_capability" [(Predicate_failure, false, "assertion"); (Predicate_success, false, "assertion")];
    lx "exec/tests/suite/daybreak.rs" "exec_command_auth_selects_daybreak_without_openai_sign_in" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/daybreak.rs" "exec_resumes_and_forks_the_saved_daybreak_choice" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/daybreak.rs" "exec_explicit_cyber_program_overrides_daybreak_for_one_turn" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/daybreak.rs" "exec_resume_override_does_not_change_a_standard_thread" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/ephemeral.rs" "persists_rollout_file_by_default" [(Predicate_code, false, "0")];
    lx "exec/tests/suite/ephemeral.rs" "does_not_persist_rollout_file_in_ephemeral_mode" [(Predicate_code, false, "0")];
    lx "exec/tests/suite/hooks.rs" "exec_hook_trust_bypass_runs_session_start_and_end_hooks" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_failure_is_reported_once_without_endpoint_credentials" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/mcp_required_exit.rs" "failed_discovery_reports_the_initialize_status_once" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_pending_at_grace_is_reported" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/mcp_required_exit.rs" "explicit_rust_log_preserves_http_mcp_worker_diagnostics" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/mcp_required_exit.rs" "exits_non_zero_when_required_mcp_server_fails_to_initialize" [(Predicate_code, false, "1"); (Predicate_success, false, "chain"); (Predicate_failure, false, "chain"); (Predicate_failure, false, "chain")];
    lx "exec/tests/suite/memories.rs" "memory_preference_overrides_the_profile_for_one_prompt" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/originator.rs" "send_codex_exec_originator" [(Predicate_code, false, "0")];
    lx "exec/tests/suite/originator.rs" "supports_originator_override" [(Predicate_code, false, "0")];
    lx "exec/tests/suite/output_last_message.rs" "human_output_to_redirected_stdout_prints_one_answer" [(Status_success, false, "")];
    lx "exec/tests/suite/output_last_message.rs" "sandbox_link_cannot_redirect_this_or_the_next_invocation" [(Predicate_failure, false, "chain"); (Predicate_failure, false, "chain")];
    lx "exec/tests/suite/output_last_message.rs" "sigterm_interrupts_a_blocked_last_message_pipe" [(Predicate_success, false, "chain"); (Status_code, false, "Some(1)")];
    lx "exec/tests/suite/output_schema.rs" "exec_review_rejects_output_schema" [(Predicate_failure, false, "chain"); (Predicate_failure, false, "chain")];
    lx "exec/tests/suite/output_schema.rs" "exec_includes_output_schema_in_request" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/prompt_stdin.rs" "exec_appends_piped_stdin_to_prompt_argument" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/prompt_stdin.rs" "exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_reads_stdin_as_the_prompt" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_rejects_empty_piped_stdin" [(Predicate_code, false, "1")];
    lx "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_rejects_empty_piped_stdin" [(Predicate_code, false, "1")];
    lx "exec/tests/suite/resume.rs" "exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_resume_last_appends_to_existing_file" [(Predicate_success, false, "chain"); (Status_success, false, "")];
    lx "exec/tests/suite/resume.rs" "exec_resume_last_repairs_rollout_missing_from_state_db" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_resume_last_trusts_usable_state_db_candidate" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_resume_last_skips_mismatched_state_db_candidate" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_resume_last_accepts_prompt_after_flag_in_json_mode" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_resume_last_respects_cwd_filter_and_all_flag" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_resume_accepts_global_flags_after_subcommand" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_resume_includes_output_schema_in_request" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_resume_and_fork_append_piped_stdin_to_prompt" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_resume_by_id_appends_to_existing_file" [(Predicate_success, false, "chain"); (Status_success, false, "")];
    lx "exec/tests/suite/resume.rs" "exec_oss_uses_the_provider_default_unless_a_model_is_requested" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_resume_enforces_read_only_on_first_shell_call" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_resume_adds_only_requested_roots_to_saved_workspace" [(Predicate_success, false, "chain"); (Status_success, false, "")];
    lx "exec/tests/suite/resume.rs" "exec_resume_restores_unnamed_read_only_from_legacy_history" [(Predicate_success, false, "chain"); (Status_success, false, "")];
    lx "exec/tests/suite/resume.rs" "exec_resume_preserves_explicit_legacy_workspace_settings" [(Predicate_success, false, "chain"); (Status_success, false, ""); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_resume_preserves_cli_configuration_overrides" [(Predicate_success, false, "chain"); (Status_success, false, "")];
    lx "exec/tests/suite/resume.rs" "exec_resume_accepts_images_after_subcommand" [(Predicate_success, false, "chain"); (Predicate_success, false, "chain")];
    lx "exec/tests/suite/resume.rs" "exec_fork_rejects_turn_options_without_a_prompt" [(Status_success, true, "")];
    lx "exec/tests/suite/resume.rs" "exec_fork_creates_distinct_threads_with_and_without_a_prompt" [(Predicate_success, false, "chain"); (Status_success, false, ""); (Status_success, false, "")];
    lx "exec/tests/suite/sandbox.rs" "python_multiprocessing_lock_works_under_sandbox" [(Status_success, false, "")];
    lx "exec/tests/suite/sandbox.rs" "python_getpwuid_works_under_sandbox" [(Status_success, false, "")];
    lx "exec/tests/suite/sandbox.rs" "sandbox_distinguishes_command_and_policy_cwds" [(Status_success, true, ""); (Status_success, false, "")];
    lx "exec/tests/suite/sandbox.rs" "sandbox_blocks_first_time_dot_codex_creation" [(Status_success, true, "")];
    lx "exec/tests/suite/sandbox.rs" "allow_unix_socketpair_recvfrom" [];
    lx "exec/tests/suite/seatbelt.rs" "codex_home_symlink_opt_out_uses_loaded_user_config" [(Status_success, false, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_enforces_brace_alternation_and_escaped_deny_globs" [(Status_success, false, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" [(Status_success, true, ""); (Status_success, false, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_dynamic_glob_ancestors" [(Status_success, true, ""); (Status_success, false, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" [(Status_success, true, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" [(Status_success, false, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_deny_globs_block_writes_to_existing_and_new_files" [(Status_success, true, ""); (Status_success, true, ""); (Status_success, true, ""); (Status_success, false, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_standard_profiles_preserve_expected_filesystem_access" [(Status_success, false, ""); (Status_success, true, ""); (Status_success, false, ""); (Status_success, true, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" [(Status_success, true, ""); (Status_success, false, ""); (Status_success, true, ""); (Status_success, false, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_globstar_protects_files_and_ancestors_at_every_depth" [(Status_success, true, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_brace_alternatives_with_slashes_protect_each_branch" [(Status_success, true, ""); (Status_success, false, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_protects_directory_trees_created_after_policy_application" [(Status_success, true, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" [(Status_success, true, ""); (Status_success, false, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_ancestor_moves_across_writable_roots" [(Status_success, true, "")];
    lx "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_creating_files_matched_by_denied_globs" [(Status_success, true, ""); (Status_success, false, "")];
    lx "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_json_stdout" [];
    lx "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_human_stderr" [];
    lx "exec/tests/suite/server_error_exit.rs" "nonblocking_output_delivers_the_whole_message_once" [(Predicate_success, false, "chain")];
    lx "exec/tests/suite/server_error_exit.rs" "exits_non_zero_when_server_reports_error" [(Predicate_code, false, "1")];
    lx "exec/tests/suite/server_error_exit.rs" "gateway_spend_limit_sanitizes_only_human_output" [(Predicate_code, false, "1")];
    lx "exec/tests/suite/worktree.rs" "worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume" [(Predicate_code, false, "1"); (Status_success, true, ""); (Status_success, true, "")];
    lx "exec/tests/suite/worktree.rs" "rejected_thread_start_reports_the_unbound_checkout" [(Status_success, true, "")];
    lx "exec/tests/suite/worktree.rs" "worktree_rejects_remote_defaults_before_allocation" [(Status_success, true, "")];
    lx "exec/tests/suite/worktree.rs" "worktree_rejects_ignored_config_before_allocation" [(Status_success, true, "")];
  ]

let live_exit_case_count = List.length live_exit_cases

let key file name = file ^ "\000" ^ name

let live_exit_keys =
  List.sort String.compare
    (List.map (fun c -> key c.lx_file c.lx_name) live_exit_cases)

module Outcomes = Codex_cli_doctor_integration_exec_outcomes

let domain_of c =
  List.assoc_opt (key c.lx_file c.lx_name)
    (List.map
       (fun o ->
         (key o.Outcomes.lc_file o.Outcomes.lc_name, o.Outcomes.lc_domain))
       Outcomes.live_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of c = Some domain then List.length c.lx_entries else 0)
    0 live_exit_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c -> domain_of c = Some domain && c.lx_entries <> [])
       live_exit_cases)

let all_entries = List.concat_map (fun c -> c.lx_entries) live_exit_cases

let kind_count kind =
  List.length (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c -> List.exists (fun (k, _, _) -> k = kind) c.lx_entries)
       live_exit_cases)

let detail_count kind detail =
  List.length
    (List.filter (fun (k, _, d) -> k = kind && d = detail) all_entries)

let is_ident v =
  v <> ""
  && String.fold_left
       (fun ok ch ->
         ok
         && ((ch >= 'a' && ch <= 'z')
            || (ch >= '0' && ch <= '9')
            || ch = '_'))
       true v

let success_side (k, neg, _) =
  k = Predicate_success || k = Helper_success
  || (k = Status_success && not neg)

let failure_side (k, neg, _) =
  k = Predicate_failure || (k = Status_success && neg)

let live_exit_goldens_check () =
  [
    ("424 live exit-status cases", live_exit_case_count = 424);
    ( "exit set equals round-2 live registry exactly",
      live_exit_keys
      = List.sort String.compare
          (Outcomes.cli_keys @ Outcomes.exec_keys) );
    ( "439 entries in 302 cases, 122 without",
      List.length all_entries = 439
      && List.length
           (List.filter (fun c -> c.lx_entries <> []) live_exit_cases)
         = 302
      && List.length
           (List.filter (fun c -> c.lx_entries = []) live_exit_cases)
         = 122 );
    ( "13 doctor, 274 integration, 152 exec entries",
      domain_entries Outcomes.Doctor_case = 13
      && domain_entries Outcomes.Integration_case = 274
      && domain_entries Outcomes.Exec_case = 152 );
    ( "11 doctor, 195 integration, 96 exec cases with entries",
      domain_cases Outcomes.Doctor_case = 11
      && domain_cases Outcomes.Integration_case = 195
      && domain_cases Outcomes.Exec_case = 96 );
    ( "max 6 entries in one case",
      List.fold_left
        (fun acc c -> max acc (List.length c.lx_entries))
        0 live_exit_cases
      = 6 );
    ( "174 predicate success in 129 cases",
      kind_count Predicate_success = 174
      && kind_cases Predicate_success = 129 );
    ( "69 predicate failure in 63 cases",
      kind_count Predicate_failure = 69
      && kind_cases Predicate_failure = 63 );
    ( "172 chain + output/assertion predicate-success receivers",
      detail_count Predicate_success "chain" = 172
      && detail_count Predicate_success "output" = 1
      && detail_count Predicate_success "assertion" = 1
      && detail_count Predicate_failure "chain" = 67
      && detail_count Predicate_failure "output" = 1
      && detail_count Predicate_failure "assertion" = 1 );
    ( "16 predicate code in 16 cases: 1 x9, 0 x6, exit_code x1",
      kind_count Predicate_code = 16 && kind_cases Predicate_code = 16
      && detail_count Predicate_code "1" = 9
      && detail_count Predicate_code "0" = 6
      && detail_count Predicate_code "exit_code" = 1 );
    ( "143 status success in 106 cases, 83 asserted 60 negated",
      kind_count Status_success = 143 && kind_cases Status_success = 106
      && List.length
           (List.filter
              (fun (k, neg, _) -> k = Status_success && not neg)
              all_entries)
         = 83
      && List.length
           (List.filter
              (fun (k, neg, _) -> k = Status_success && neg)
              all_entries)
         = 60 );
    ( "negation only on status success, in 53 cases",
      List.for_all
        (fun (k, neg, _) -> (not neg) || k = Status_success)
        all_entries
      && List.length
           (List.filter
              (fun c ->
                List.exists (fun (_, neg, _) -> neg) c.lx_entries)
              live_exit_cases)
         = 53 );
    ( "12 status code in 10 cases, Some(1) x8",
      kind_count Status_code = 12 && kind_cases Status_code = 10
      && detail_count Status_code "Some(1)" = 8
      && detail_count Status_code "Some(7)" = 1
      && detail_count Status_code
           "Some(if cfg!(windows) { 5 } else { expected })"
         = 1
      && detail_count Status_code "" = 2 );
    ( "25 helper success in 8 cases, always fixture",
      kind_count Helper_success = 25 && kind_cases Helper_success = 8
      && detail_count Helper_success "fixture" = 25 );
    ( "30 cases demand both success and failure sides",
      List.length
        (List.filter
           (fun c ->
             List.exists success_side c.lx_entries
             && List.exists failure_side c.lx_entries)
           live_exit_cases)
      = 30 );
    ( "detail shapes bounded per kind",
      List.for_all
        (fun (k, _, d) ->
          match k with
          | Predicate_success | Predicate_failure | Helper_success ->
              is_ident d
          | Predicate_code -> d = "0" || d = "1" || d = "exit_code"
          | Status_success -> d = ""
          | Status_code ->
              d = ""
              || (String.length d > 6
                  && String.sub d 0 5 = "Some("
                  && d.[String.length d - 1] = ')'))
        all_entries );
  ]
