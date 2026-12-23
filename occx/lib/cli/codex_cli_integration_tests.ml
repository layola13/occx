(* Cli round-18 live execution bodies: integration-test
   semantics (2026-12-23, no-network/no-debug; hard rule
   to 2026-12-24 07:36 CST).

   Rounds 1-17 transcribed cli/src, exec/src and arg0/src.
   The remaining live-execution surface in this partition
   is cli/tests: 43 files, 16,744 lines, 288 tests that
   drive the real binary.  They are not shipped code, but
   they are the upstream definition of the live bodies'
   observable behaviour (argv, env, streams, exit codes,
   filesystem state), so the differential loop needs them
   transcribed as data + harness semantics.  Nothing here
   is executed this round (hard rule: no live, login or
   dialogue testing); this module registers exactly what
   each test drives and how the harness drives it.

   Harness semantics (cli/tests/*.rs, common/remote_exec.rs):
   - binary under test: codex_utils_cargo_bin::cargo_bin
     ("codex") resolved by cargo; copy_executable variants
     copy it into a temp package layout (daemon/windows
     tests) so install-layout detection sees a real tree;
     find_resource! locates snapshot fixtures relative to
     the test binary.
   - process driver: assert_cmd::Command (predicates for
     stdout/stderr contains / not-contains, success /
     failure status) or tokio::process::Command with
     kill_on_drop(true) for servers; background_command
     for detached daemons.
   - isolation: every test gets a fresh tempfile CODEX_HOME
     (env CODEX_HOME=<tempdir>), often cwd = that tempdir;
     caller vs server homes are separate tempdirs in the
     remote fixture.  TERM=xterm-256color is set where
     colour/TTY wording matters; NO_PROXY/no_proxy pin
     loopback where a mock server is used.
   - mock model: wiremock MockServer + core_test_support
     responses (SSE final-assistant-message), mounted
     scoped with .expect(n) request counts; config written
     via MockResponsesConfig (features.plugins=false,
     analytics.enabled=false in the remote fixture).
   - remote fixture (common/remote_exec.rs): real
     app-server subprocess (app-server --listen unix://,
     plugin startup tasks, without managed config),
     control-socket wait (30s budget, 10ms poll),
     RemoteAppServerClient connect (client_name
     "remote-cli-e2e-test", version "0.1.0",
     experimental_api=true, required_human_approval=false,
     default channel capacity), thread/start id 1, then
     caller_command() runs the CLI against unix://<sock>
     with its own CODEX_HOME and kill_on_drop.
   - cfg gates: arg0_dispatch is linux-only (fd launch
     through /proc/self/fd/7 with --apply-seccomp-then-exec
     --inner-exe-fd=7 --help, stdout contains
     --sandbox-policy-cwd); update refusal test is
     debug_assertions-only (stderr contains the debug-build
     refusal, failure status); daemon windows file is
     windows-only.  On Linux x64 the windows arms register
     as not-executable, matching upstream cfg.
   - assertion shapes: status success/failure, stream
     contains/not-contains predicates, JSON stdout parsed
     with serde_json (debug models: models array non-empty,
     bundled and default-without-auth), insta snapshots
     (round-18 goldens/precision modules), filesystem
     state under CODEX_HOME (sessions, config.toml edits,
     daemon pid records).

   Reuse: ococ lib/cli.ml and lib/platform.ml checked --
   opencode test/entry semantics, no codex harness
   wording, nothing carried verbatim per lion criterion;
   no link to ocaml_opencode_lib.  New-write share: 100%
   (inventory extracted 1:1 from upstream test sources). *)

(* (path, lines, test count) for every cli/tests file,
   upstream baseline 52baeae, sorted by path. *)
let integration_test_files =
  [
    ("cli/tests/app_server.rs", 637, 22);
    ("cli/tests/app_server_daemon.rs", 635, 15);
    ("cli/tests/app_server_daemon/package.rs", 224, 4);
    ("cli/tests/app_server_daemon/support.rs", 140, 0);
    ("cli/tests/app_server_daemon_windows.rs", 126, 1);
    ("cli/tests/app_server_proxy.rs", 76, 1);
    ("cli/tests/arg0_dispatch.rs", 17, 1);
    ("cli/tests/cloud_config.rs", 809, 10);
    ("cli/tests/common/remote_exec.rs", 117, 0);
    ("cli/tests/daemon_startup.rs", 976, 25);
    ("cli/tests/daemon_telemetry.rs", 84, 1);
    ("cli/tests/debug_clear_memories.rs", 185, 2);
    ("cli/tests/debug_models.rs", 40, 2);
    ("cli/tests/delete.rs", 17, 1);
    ("cli/tests/doctor_enterprise_network.rs", 463, 8);
    ("cli/tests/doctor_path_safety.rs", 689, 10);
    ("cli/tests/exec_mcp_shutdown.rs", 107, 1);
    ("cli/tests/exec_server.rs", 1360, 17);
    ("cli/tests/exec_server/auth_refresh_tests.rs", 178, 2);
    ("cli/tests/exec_server/pid_namespace_tests.rs", 155, 1);
    ("cli/tests/exec_server_websocket_auth.rs", 366, 4);
    ("cli/tests/execpolicy.rs", 119, 2);
    ("cli/tests/features.rs", 583, 19);
    ("cli/tests/login.rs", 667, 14);
    ("cli/tests/marketplace_add.rs", 253, 5);
    ("cli/tests/marketplace_remove.rs", 127, 4);
    ("cli/tests/marketplace_upgrade.rs", 118, 3);
    ("cli/tests/mcp_add_remove.rs", 647, 13);
    ("cli/tests/mcp_list.rs", 587, 9);
    ("cli/tests/mcp_login.rs", 632, 8);
    ("cli/tests/migrate_nfs_db.rs", 132, 1);
    ("cli/tests/plugin_cli.rs", 2043, 41);
    ("cli/tests/queue.rs", 1031, 13);
    ("cli/tests/remote_exec.rs", 245, 2);
    ("cli/tests/rollout_trace.rs", 352, 3);
    ("cli/tests/sandbox_cloud_config.rs", 372, 5);
    ("cli/tests/sandbox_network_proxy.rs", 172, 2);
    ("cli/tests/sandbox_tty.rs", 132, 1);
    ("cli/tests/sandbox_uninstall.rs", 39, 1);
    ("cli/tests/shared_sandbox_launcher.rs", 454, 9);
    ("cli/tests/statsig_startup.rs", 243, 1);
    ("cli/tests/update.rs", 24, 1);
    ("cli/tests/worktree.rs", 1068, 3);
  ]

let integration_test_file_count =
  List.length integration_test_files

let integration_test_total_lines =
  List.fold_left (fun acc (_, n, _) -> acc + n) 0
    integration_test_files

let integration_test_count =
  List.fold_left (fun acc (_, _, n) -> acc + n) 0
    integration_test_files

(* (file, test fn name) for all 288 tests, in file order.
   The differential loop maps each name to one occx run
   with the same argv/env/fixtures and compares status,
   stdout, stderr and CODEX_HOME state. *)
let integration_tests =
  [
    ("cli/tests/app_server.rs", "strict_config_rejects_unknown_config_fields_for_app_server");
    ("cli/tests/app_server.rs", "startup_helpers_report_unknown_overrides_as_json");
    ("cli/tests/app_server.rs", "app_server_preserves_config_overrides_across_subcommand");
    ("cli/tests/app_server.rs", "agents_accept_interactive_configuration_overrides");
    ("cli/tests/app_server.rs", "agents_reject_inputs_that_cannot_be_applied");
    ("cli/tests/app_server.rs", "app_server_respects_nonempty_log_filters_for_migration_warnings");
    ("cli/tests/app_server.rs", "app_server_emits_json_info_events");
    ("cli/tests/app_server.rs", "managed_daemon_rejects_the_server_login_method");
    ("cli/tests/app_server.rs", "app_server_loads_the_catalog_relative_to_the_launch_directory");
    ("cli/tests/app_server.rs", "app_server_selects_a_configured_model_provider");
    ("cli/tests/app_server.rs", "app_server_uses_the_selected_credential_store_in_startup_config");
    ("cli/tests/app_server.rs", "app_server_log_dir_is_relative_to_the_launch_directory");
    ("cli/tests/app_server.rs", "app_server_warns_when_explicit_log_dir_is_a_file");
    ("cli/tests/app_server.rs", "tui_without_daemon_explains_log_dir_paths_without_a_restart");
    ("cli/tests/app_server.rs", "tui_groups_model_and_file_guidance_into_one_warning");
    ("cli/tests/app_server.rs", "exec_explains_how_to_keep_the_same_paths");
    ("cli/tests/app_server.rs", "app_server_keeps_sqlite_logs_in_overridden_sqlite_home");
    ("cli/tests/app_server.rs", "app_server_preserves_the_existing_sqlite_logs_symlink");
    ("cli/tests/app_server.rs", "print_startup_config_preserves_project_login_restrictions");
    ("cli/tests/app_server.rs", "print_startup_config_rejects_sign_out_with_environment_access_token");
    ("cli/tests/app_server.rs", "print_startup_config_validates_configuration");
    ("cli/tests/app_server.rs", "print_startup_config_is_independent_of_a_locked_history_database");
    ("cli/tests/app_server_daemon.rs", "managed_daemon_restarts_from_deleted_working_directory");
    ("cli/tests/app_server_daemon.rs", "bootstrap_updater_is_ready_in_deep_codex_home");
    ("cli/tests/app_server_daemon.rs", "bootstrap_reports_updater_bind_failure");
    ("cli/tests/app_server_daemon.rs", "start_applies_feature_overrides_only_when_launching");
    ("cli/tests/app_server_daemon.rs", "explicit_restart_applies_feature_overrides_and_preserves_saved_settings");
    ("cli/tests/app_server_daemon.rs", "managed_identity_survives_locale_and_timezone_changes");
    ("cli/tests/app_server_daemon.rs", "package_ownership_check_does_not_start_an_updater");
    ("cli/tests/app_server_daemon.rs", "managed_starts_ensure_one_updater_and_recover_a_missing_one");
    ("cli/tests/app_server_daemon.rs", "managed_start_succeeds_when_updater_record_is_invalid");
    ("cli/tests/app_server_daemon.rs", "wall_clock_shift_keeps_server_and_updater_managed");
    ("cli/tests/app_server_daemon.rs", "managed_daemon_and_updater_start_with_busybox_ps");
    ("cli/tests/app_server_daemon.rs", "managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin");
    ("cli/tests/app_server_daemon.rs", "restart_applies_saved_updater_preference");
    ("cli/tests/app_server_daemon.rs", "unmanaged_app_server_does_not_launch_updater");
    ("cli/tests/app_server_daemon.rs", "manual_update_rejects_an_unowned_installation");
    ("cli/tests/app_server_daemon/package.rs", "packaged_daemon_start_and_explicit_replacement");
    ("cli/tests/app_server_daemon/package.rs", "packaged_daemon_restart_seeds_local_package");
    ("cli/tests/app_server_daemon/package.rs", "packaged_daemon_bootstrap_seeds_local_package");
    ("cli/tests/app_server_daemon/package.rs", "packaged_daemon_explicit_replacement_migrates_running_legacy");
    ("cli/tests/app_server_daemon_windows.rs", "winget_package_starts_and_reselects_daemon");
    ("cli/tests/app_server_proxy.rs", "pipes_stdin_and_stdout_through_socket");
    ("cli/tests/arg0_dispatch.rs", "fd_launch_dispatches_to_linux_sandbox");
    ("cli/tests/cloud_config.rs", "list_and_get_resolve_cloud_managed_mcp_without_writing_user_config");
    ("cli/tests/cloud_config.rs", "login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials");
    ("cli/tests/cloud_config.rs", "add_and_remove_preserve_cloud_managed_resources");
    ("cli/tests/cloud_config.rs", "tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection");
    ("cli/tests/cloud_config.rs", "startup_config_loads_managed_policy_or_reports_cloud_failure");
    ("cli/tests/cloud_config.rs", "startup_config_sign_out_reloads_policy_without_starting_runtime");
    ("cli/tests/cloud_config.rs", "supplied_tokens_fetch_managed_policy_for_consumption_workspaces");
    ("cli/tests/cloud_config.rs", "remote_exec_server_loads_cloud_provider_with_chatgpt_auth");
    ("cli/tests/cloud_config.rs", "remote_exec_server_api_key_skips_chatgpt_cloud_config");
    ("cli/tests/cloud_config.rs", "remote_exec_server_cloud_policy_denies_registration");
    ("cli/tests/daemon_startup.rs", "auto_daemon_start_attaches_to_shared_server");
    ("cli/tests/daemon_startup.rs", "terminal_resume_reports_the_native_executable_and_clears_on_quit");
    ("cli/tests/daemon_startup.rs", "agents_can_offer_restart_for_managed_daemon");
    ("cli/tests/daemon_startup.rs", "agents_no_daemon_uses_embedded_even_with_a_running_daemon");
    ("cli/tests/daemon_startup.rs", "signed_out_custom_oss_provider_skips_a_running_daemon");
    ("cli/tests/daemon_startup.rs", "signed_out_configured_oss_provider_skips_daemon_auto_start");
    ("cli/tests/daemon_startup.rs", "agents_defers_launch_directory_trust_until_starting_a_task");
    ("cli/tests/daemon_startup.rs", "agents_cancels_folder_consent_when_daemon_restarts");
    ("cli/tests/daemon_startup.rs", "startup_folder_consent_explains_connection_loss");
    ("cli/tests/daemon_startup.rs", "discovered_managed_daemon_can_restart_with_auto_start_disabled");
    ("cli/tests/daemon_startup.rs", "incompatible_daemon_can_cancel");
    ("cli/tests/daemon_startup.rs", "incompatible_daemon_can_run_embedded");
    ("cli/tests/daemon_startup.rs", "incompatible_daemon_can_restart_with_confirmed_settings");
    ("cli/tests/daemon_startup.rs", "fresh_daemon_requires_confirmation_to_disable_shared_features");
    ("cli/tests/daemon_startup.rs", "stopped_daemon_requires_confirmation_to_disable_persisted_features");
    ("cli/tests/daemon_startup.rs", "daemon_exclusion_survives_resume_picker");
    ("cli/tests/daemon_startup.rs", "missing_resume_prints_the_migration_hint_once_before_the_error");
    ("cli/tests/daemon_startup.rs", "database_recovery_prints_the_migration_hint_once_before_the_error");
    ("cli/tests/daemon_startup.rs", "add_dir_failure_prints_the_migration_hint_once_before_exiting");
    ("cli/tests/daemon_startup.rs", "resume_picker_escape_preserves_approve_for_me");
    ("cli/tests/daemon_startup.rs", "daemon_exclusion_survives_fork_picker");
    ("cli/tests/daemon_startup.rs", "daemon_auto_start_preserves_bedrock_onboarding");
    ("cli/tests/daemon_startup.rs", "elevated_local_tui_uses_embedded_without_starting_daemon");
    ("cli/tests/daemon_startup.rs", "restrictive_launcher_uses_embedded_if_daemon_cannot_start");
    ("cli/tests/daemon_startup.rs", "bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials");
    ("cli/tests/daemon_telemetry.rs", "foreground_update_honors_metrics_exporter_and_reports_unconfirmed");
    ("cli/tests/debug_clear_memories.rs", "debug_clear_memories_resets_state_and_removes_memory_dir");
    ("cli/tests/debug_clear_memories.rs", "debug_clear_memories_resets_memories_db_without_state_db");
    ("cli/tests/debug_models.rs", "debug_models_bundled_prints_json");
    ("cli/tests/debug_models.rs", "debug_models_default_prints_json_without_auth");
    ("cli/tests/delete.rs", "missing_session_fails_before_delete_confirmation");
    ("cli/tests/doctor_enterprise_network.rs", "network_only_selects_checks_without_database_or_mcp_scans");
    ("cli/tests/doctor_enterprise_network.rs", "network_only_reports_recoverable_config_warnings_and_effective_config");
    ("cli/tests/doctor_enterprise_network.rs", "network_only_config_failure_does_not_guess_probe_targets");
    ("cli/tests/doctor_enterprise_network.rs", "network_only_human_output");
    ("cli/tests/doctor_enterprise_network.rs", "network_only_config_failure_human_output");
    ("cli/tests/doctor_enterprise_network.rs", "doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements");
    ("cli/tests/doctor_enterprise_network.rs", "invalid_custom_ca_falls_back_to_system_roots");
    ("cli/tests/doctor_enterprise_network.rs", "doctor_reports_macos_system_proxy_configuration_and_policy");
    ("cli/tests/doctor_path_safety.rs", "startup_and_doctor_do_not_execute_path_helpers");
    ("cli/tests/doctor_path_safety.rs", "non_interactive_dumb_terminal_preserves_other_doctor_failures");
    ("cli/tests/doctor_path_safety.rs", "doctor_reports_failed_database_paths");
    ("cli/tests/doctor_path_safety.rs", "doctor_redacts_failed_database_paths_in_json");
    ("cli/tests/doctor_path_safety.rs", "doctor_reports_only_safe_config_error_metadata");
    ("cli/tests/doctor_path_safety.rs", "doctor_reports_configured_tui_mode");
    ("cli/tests/doctor_path_safety.rs", "doctor_reports_configured_filesystem_paths");
    ("cli/tests/doctor_path_safety.rs", "filesystem_probe_does_not_load_configuration");
    ("cli/tests/doctor_path_safety.rs", "interactive_tmux_startup_does_not_execute_workspace_helpers");
    ("cli/tests/doctor_path_safety.rs", "feedback_with_logs_does_not_execute_path_helpers");
    ("cli/tests/exec_mcp_shutdown.rs", "exec_cleans_up_stdio_mcp_grandchildren");
    ("cli/tests/exec_server.rs", "strict_config_rejects_unknown_config_fields_for_exec_server");
    ("cli/tests/exec_server.rs", "local_exec_server_ignores_invalid_config_without_strict_config");
    ("cli/tests/exec_server.rs", "local_exec_server_projects_global_mxc_preference");
    ("cli/tests/exec_server.rs", "local_exec_server_accepts_concurrent_requests_flag");
    ("cli/tests/exec_server.rs", "local_exec_server_allows_disabled_parent_lifetime_environment_variable");
    ("cli/tests/exec_server.rs", "remote_exec_server_pat_follows_stored_rotation");
    ("cli/tests/exec_server.rs", "remote_exec_server_pat_rejects_account_switch");
    ("cli/tests/exec_server.rs", "remote_exec_server_pat_stops_using_removed_credentials");
    ("cli/tests/exec_server.rs", "remote_exec_server_pat_reuses_metadata_during_authapi_outage");
    ("cli/tests/exec_server.rs", "remote_exec_server_pat_recovers_after_replacement_metadata_outage");
    ("cli/tests/exec_server.rs", "remote_exec_server_pat_recovers_after_replacement_metadata_timeout");
    ("cli/tests/exec_server.rs", "remote_exec_server_gracefully_stops_when_parent_stdin_closes");
    ("cli/tests/exec_server.rs", "forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand");
    ("cli/tests/exec_server.rs", "remote_exec_server_scoped_credentials_authenticate_only_register_and_validate");
    ("cli/tests/exec_server.rs", "remote_exec_server_scoped_credentials_never_fall_back_for_another_environment");
    ("cli/tests/exec_server.rs", "local_exec_server_flushes_telemetry_on_stdio_disconnect");
    ("cli/tests/exec_server.rs", "local_exec_server_exits_successfully_on_sigterm");
    ("cli/tests/exec_server/auth_refresh_tests.rs", "executor_startup_rejects_agent_identity_before_cloud_config");
    ("cli/tests/exec_server/auth_refresh_tests.rs", "noise_executor_refreshes_on_401_and_reloads_rotated_credentials");
    ("cli/tests/exec_server/pid_namespace_tests.rs", "pid_inheritance_is_startup_only_for_process_and_filesystem_helpers");
    ("cli/tests/exec_server_websocket_auth.rs", "exec_server_websocket_auth_gates_rpc_connections");
    ("cli/tests/exec_server_websocket_auth.rs", "exec_server_websocket_auth_rejects_inapplicable_transports");
    ("cli/tests/exec_server_websocket_auth.rs", "exec_server_websocket_auth_rejects_invalid_configuration");
    ("cli/tests/exec_server_websocket_auth.rs", "app_server_executor_auth_supports_tokens_and_legacy_configuration");
    ("cli/tests/execpolicy.rs", "execpolicy_check_matches_expected_json");
    ("cli/tests/execpolicy.rs", "execpolicy_check_includes_justification_when_present");
    ("cli/tests/features.rs", "reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec");
    ("cli/tests/features.rs", "config_overrides_reject_new_fields_even_without_strict_config");
    ("cli/tests/features.rs", "mcp_list_reports_invalid_keybinding_reason");
    ("cli/tests/features.rs", "interactive_validates_config_before_requiring_terminal");
    ("cli/tests/features.rs", "interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal");
    ("cli/tests/features.rs", "features_enable_writes_feature_flag_to_config");
    ("cli/tests/features.rs", "features_disable_writes_feature_flag_to_config");
    ("cli/tests/features.rs", "features_enable_under_development_feature_prints_warning");
    ("cli/tests/features.rs", "features_list_is_sorted_alphabetically_by_feature_name");
    ("cli/tests/features.rs", "features_list_honors_cloud_managed_feature_requirements");
    ("cli/tests/features.rs", "cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported");
    ("cli/tests/features.rs", "cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt");
    ("cli/tests/features.rs", "cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread");
    ("cli/tests/features.rs", "cloud_resume_rejects_include_non_interactive_before_connecting");
    ("cli/tests/features.rs", "cloud_launch_rejects_unsupported_execution_settings_before_connecting");
    ("cli/tests/features.rs", "remote_start_rejects_add_dir_before_connecting");
    ("cli/tests/features.rs", "remote_start_rejects_writable_root_overrides_before_connecting");
    ("cli/tests/features.rs", "remote_start_allows_network_access_overrides_before_requiring_terminal");
    ("cli/tests/features.rs", "no_daemon_rejects_queue_and_explicit_remote_targets");
    ("cli/tests/login.rs", "git_credential_advertises_authtype_before_login");
    ("cli/tests/login.rs", "git_credential_reads_only_the_first_record");
    ("cli/tests/login.rs", "git_credential_declines_personal_access_tokens_without_a_lookup");
    ("cli/tests/login.rs", "login_with_api_key_reads_stdin_and_writes_auth_json");
    ("cli/tests/login.rs", "api_key_auth_commands_work_when_log_dir_is_unavailable");
    ("cli/tests/login.rs", "login_status_reports_auth_storage_errors");
    ("cli/tests/login.rs", "login_status_validates_configured_workload_identity");
    ("cli/tests/login.rs", "login_status_explains_unsupported_workload_identity_routing");
    ("cli/tests/login.rs", "logout_clears_only_the_selected_bedrock_provider");
    ("cli/tests/login.rs", "logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities");
    ("cli/tests/login.rs", "logout_survives_enterprise_cleanup_failure_with_xaa_disabled");
    ("cli/tests/login.rs", "login_with_access_token_rejects_invalid_jwt");
    ("cli/tests/login.rs", "debug_prompt_input_follows_authenticated_attribution_setting");
    ("cli/tests/login.rs", "device_login_revokes_existing_auth_before_requesting_new_tokens");
    ("cli/tests/marketplace_add.rs", "marketplace_add_git_source_cleans_staging_after_failures");
    ("cli/tests/marketplace_add.rs", "marketplace_add_local_directory_source");
    ("cli/tests/marketplace_add.rs", "marketplace_add_json_prints_add_outcome");
    ("cli/tests/marketplace_add.rs", "marketplace_add_rejects_local_manifest_file_source");
    ("cli/tests/marketplace_add.rs", "marketplace_add_rejects_sparse_for_local_directory_source");
    ("cli/tests/marketplace_remove.rs", "marketplace_remove_deletes_config_and_installed_root");
    ("cli/tests/marketplace_remove.rs", "marketplace_remove_json_prints_remove_outcome");
    ("cli/tests/marketplace_remove.rs", "marketplace_remove_rejects_unknown_marketplace");
    ("cli/tests/marketplace_remove.rs", "marketplace_remove_preserves_marketplace_referenced_by_session_config");
    ("cli/tests/marketplace_upgrade.rs", "marketplace_upgrade_runs_under_plugin");
    ("cli/tests/marketplace_upgrade.rs", "marketplace_upgrade_json_prints_upgrade_outcome");
    ("cli/tests/marketplace_upgrade.rs", "marketplace_upgrade_no_longer_runs_at_top_level");
    ("cli/tests/mcp_add_remove.rs", "add_and_remove_server_updates_global_config");
    ("cli/tests/mcp_add_remove.rs", "npm_server_names_round_trip_through_cli");
    ("cli/tests/mcp_add_remove.rs", "disabled_oauth_store_skips_local_login_and_reports_skipped_logout");
    ("cli/tests/mcp_add_remove.rs", "add_and_login_discover_oauth_through_configured_http_proxy");
    ("cli/tests/mcp_add_remove.rs", "profile_mcp_reports_legacy_profile_migration");
    ("cli/tests/mcp_add_remove.rs", "add_with_env_preserves_key_order_and_values");
    ("cli/tests/mcp_add_remove.rs", "add_streamable_http_without_manual_token");
    ("cli/tests/mcp_add_remove.rs", "add_rejects_blank_client_credentials_before_saving");
    ("cli/tests/mcp_add_remove.rs", "add_streamable_http_with_custom_env_var");
    ("cli/tests/mcp_add_remove.rs", "add_streamable_http_with_oauth_options");
    ("cli/tests/mcp_add_remove.rs", "add_persists_issuer_bound_callback_before_starting_oauth");
    ("cli/tests/mcp_add_remove.rs", "add_streamable_http_rejects_removed_flag");
    ("cli/tests/mcp_add_remove.rs", "add_cant_add_command_and_url");
    ("cli/tests/mcp_list.rs", "list_shows_empty_state");
    ("cli/tests/mcp_list.rs", "api_key_auth_exposes_api_curated_plugin_mcp_servers");
    ("cli/tests/mcp_list.rs", "list_discovers_local_oauth_server_through_environment_proxy");
    ("cli/tests/mcp_list.rs", "list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited");
    ("cli/tests/mcp_list.rs", "list_with_macos_proxy_resolution_does_not_panic");
    ("cli/tests/mcp_list.rs", "list_and_get_render_expected_output");
    ("cli/tests/mcp_list.rs", "get_reports_removal_scope_for_profile_servers");
    ("cli/tests/mcp_list.rs", "list_and_get_redact_http_headers_helper");
    ("cli/tests/mcp_list.rs", "get_disabled_server_shows_single_line");
    ("cli/tests/mcp_login.rs", "no_browser_exchanges_pasted_callback_and_saves_credentials");
    ("cli/tests/mcp_login.rs", "no_browser_prefers_challenge_scopes_for_preregistered_client");
    ("cli/tests/mcp_login.rs", "no_browser_exchanges_pasted_callback_with_client_secret");
    ("cli/tests/mcp_login.rs", "add_persists_client_secret_for_subsequent_login_without_disclosure");
    ("cli/tests/mcp_login.rs", "no_browser_rejects_invalid_callbacks_without_exchanging_tokens");
    ("cli/tests/mcp_login.rs", "no_browser_accepts_http_callback_while_terminal_input_remains_open");
    ("cli/tests/mcp_login.rs", "no_browser_retries_rejected_discovered_scopes_with_pasteback");
    ("cli/tests/mcp_login.rs", "no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback");
    ("cli/tests/migrate_nfs_db.rs", "migration_requires_consent_and_preserves_shared_database_mode");
    ("cli/tests/plugin_cli.rs", "marketplace_list_shows_configured_marketplace_names");
    ("cli/tests/plugin_cli.rs", "marketplace_list_json_prints_configured_marketplaces");
    ("cli/tests/plugin_cli.rs", "marketplace_list_json_includes_configured_git_marketplace_source");
    ("cli/tests/plugin_cli.rs", "marketplace_list_json_keys_configured_source_by_root");
    ("cli/tests/plugin_cli.rs", "marketplace_list_includes_home_marketplace_when_present");
    ("cli/tests/plugin_cli.rs", "marketplace_list_includes_root_when_plugins_are_filtered_out");
    ("cli/tests/plugin_cli.rs", "marketplace_list_fails_when_configured_marketplace_snapshot_is_missing");
    ("cli/tests/plugin_cli.rs", "marketplace_list_fails_when_configured_marketplace_name_is_invalid");
    ("cli/tests/plugin_cli.rs", "marketplace_list_fails_when_configured_local_marketplace_source_is_missing");
    ("cli/tests/plugin_cli.rs", "marketplace_list_fails_when_home_marketplace_is_malformed");
    ("cli/tests/plugin_cli.rs", "marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed");
    ("cli/tests/plugin_cli.rs", "plugin_list_prints_plugins_in_a_table");
    ("cli/tests/plugin_cli.rs", "plugin_list_succeeds_when_stdout_closes_early");
    ("cli/tests/plugin_cli.rs", "plugin_list_json_succeeds_when_stdout_closes_early");
    ("cli/tests/plugin_cli.rs", "plugin_list_json_prints_available_plugins_when_requested");
    ("cli/tests/plugin_cli.rs", "plugin_list_json_includes_configured_git_marketplace_source");
    ("cli/tests/plugin_cli.rs", "plugin_list_json_prints_installed_plugins");
    ("cli/tests/plugin_cli.rs", "plugin_list_available_requires_json");
    ("cli/tests/plugin_cli.rs", "plugin_list_shows_installed_version_when_plugin_is_installed");
    ("cli/tests/plugin_cli.rs", "plugin_list_excludes_unconfigured_repo_local_marketplaces");
    ("cli/tests/plugin_cli.rs", "plugin_list_fails_when_configured_marketplace_snapshot_is_missing");
    ("cli/tests/plugin_cli.rs", "plugin_list_ignores_implicit_system_marketplace_roots_without_manifests");
    ("cli/tests/plugin_cli.rs", "plugin_list_fails_for_custom_marketplace_under_system_root");
    ("cli/tests/plugin_cli.rs", "plugin_list_hides_version_for_cached_but_unconfigured_plugin");
    ("cli/tests/plugin_cli.rs", "plugin_add_and_remove_updates_installed_plugin_config");
    ("cli/tests/plugin_cli.rs", "plugin_add_json_prints_install_outcome");
    ("cli/tests/plugin_cli.rs", "plugin_remove_json_prints_remove_outcome");
    ("cli/tests/plugin_cli.rs", "plugin_add_rejects_unconfigured_repo_local_marketplaces");
    ("cli/tests/plugin_cli.rs", "plugin_add_fails_when_configured_marketplace_snapshot_is_malformed");
    ("cli/tests/plugin_cli.rs", "plugin_add_reinstalls_from_configured_marketplace_snapshot");
    ("cli/tests/plugin_cli.rs", "plugin_remove_works_after_marketplace_is_removed");
    ("cli/tests/plugin_cli.rs", "plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot");
    ("cli/tests/plugin_cli.rs", "remote_plugin_list_json_reads_only_the_installed_inventory");
    ("cli/tests/plugin_cli.rs", "remote_plugin_list_json_falls_back_to_catalog_for_missing_version");
    ("cli/tests/plugin_cli.rs", "remote_plugin_listing_replaces_local_curated_catalog");
    ("cli/tests/plugin_cli.rs", "remote_plugin_listing_preserves_local_curated_only_when_fetch_fails");
    ("cli/tests/plugin_cli.rs", "remote_plugin_add_list_and_remove");
    ("cli/tests/plugin_cli.rs", "remote_plugin_add_refreshes_cached_catalog_on_name_miss");
    ("cli/tests/plugin_cli.rs", "remote_plugin_add_limits_catalog_refresh_without_mutation");
    ("cli/tests/plugin_cli.rs", "remote_plugin_install_checks_policy_and_bundle_before_mutation");
    ("cli/tests/plugin_cli.rs", "remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled");
    ("cli/tests/queue.rs", "queue_submits_message_to_remote_app_server");
    ("cli/tests/queue.rs", "queue_succeeds_when_another_server_owns_the_thread");
    ("cli/tests/queue.rs", "queue_does_not_fallback_from_unsupported_explicit_remote");
    ("cli/tests/queue.rs", "queue_rejects_empty_message");
    ("cli/tests/queue.rs", "queue_rejects_unsupported_options");
    ("cli/tests/queue.rs", "exec_keeps_saved_approval_settings_for_local_and_remote");
    ("cli/tests/queue.rs", "remote_session_commands_with_workload_identity_use_server_auth");
    ("cli/tests/queue.rs", "remote_exec_rejects_conflicting_endpoints");
    ("cli/tests/queue.rs", "tui_session_commands_reject_conflicting_remotes_before_token_lookup");
    ("cli/tests/queue.rs", "remote_session_commands_validate_config");
    ("cli/tests/queue.rs", "queue_rejects_local_daemon_that_does_not_support_queueing");
    ("cli/tests/queue.rs", "queue_rejects_overrides_that_bypass_local_daemon");
    ("cli/tests/queue.rs", "queue_rejects_fallback_when_daemon_refuses_handshake");
    ("cli/tests/remote_exec.rs", "remote_exec_forwards_model_and_effort_and_preserves_omitted_settings");
    ("cli/tests/remote_exec.rs", "remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting");
    ("cli/tests/rollout_trace.rs", "enabled_recording_cannot_silently_fail_to_start");
    ("cli/tests/rollout_trace.rs", "accepted_output_survives_success_and_stream_failure");
    ("cli/tests/rollout_trace.rs", "accepted_output_survives_interruption_and_shutdown");
    ("cli/tests/sandbox_cloud_config.rs", "sandbox_fetches_and_enforces_cloud_managed_permission_profile");
    ("cli/tests/sandbox_cloud_config.rs", "sandbox_loads_cloud_provider_for_cua_style_invocation");
    ("cli/tests/sandbox_cloud_config.rs", "credential_masking_keeps_files_unchanged_without_file_opt_in");
    ("cli/tests/sandbox_cloud_config.rs", "sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin");
    ("cli/tests/sandbox_cloud_config.rs", "conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential");
    ("cli/tests/sandbox_network_proxy.rs", "sandbox_with_network_proxy_blocks_direct_loopback_access");
    ("cli/tests/sandbox_network_proxy.rs", "sandbox_with_network_proxy_allows_explicit_loopback_access");
    ("cli/tests/sandbox_tty.rs", "sandbox_blocks_terminal_input_injection");
    ("cli/tests/sandbox_uninstall.rs", "uninstall_help_and_invalid_arguments_preserve_user_data");
    ("cli/tests/shared_sandbox_launcher.rs", "terminal_resume_credentials_stay_out_of_sandbox_children");
    ("cli/tests/shared_sandbox_launcher.rs", "launcher_accepts_socket_backed_controller_stdio");
    ("cli/tests/shared_sandbox_launcher.rs", "helper_cwd_symlinks_do_not_skip_project_config");
    ("cli/tests/shared_sandbox_launcher.rs", "helpers_cannot_write_to_each_others_roots");
    ("cli/tests/shared_sandbox_launcher.rs", "stdin_backpressure_preserves_input");
    ("cli/tests/shared_sandbox_launcher.rs", "exited_ids_can_be_reused_immediately");
    ("cli/tests/shared_sandbox_launcher.rs", "exited_helper_preserves_output_without_waiting_for_its_descendant");
    ("cli/tests/shared_sandbox_launcher.rs", "invalid_request_exits_while_controller_stdin_is_open");
    ("cli/tests/shared_sandbox_launcher.rs", "controller_eof_stops_a_launcher_with_blocked_output");
    ("cli/tests/statsig_startup.rs", "harness_startup_requests_statsig_evaluations");
    ("cli/tests/update.rs", "update_does_not_start_interactive_prompt");
    ("cli/tests/worktree.rs", "terminal_queries_reply_once_across_every_split");
    ("cli/tests/worktree.rs", "interactive_worktree_start_and_fork_bind_owner_before_turn");
    ("cli/tests/worktree.rs", "daemon_worktree_start_and_fork_bind_owner_before_turn");
  ]

let tests_in_file path =
  List.filter_map
    (fun (f, name) -> if f = path then Some name else None)
    integration_tests

(* ---- harness contract as data ---- *)

type harness_piece = {
  hp_name : string;
  hp_upstream : string;
  hp_semantics : string;
}

let harness_pieces =
  [
    {
      hp_name = "cargo_bin";
      hp_upstream = "codex_utils_cargo_bin::cargo_bin";
      hp_semantics =
        "resolve the built codex binary; copy_executable          for package-layout tests";
    };
    {
      hp_name = "assert_cmd";
      hp_upstream = "assert_cmd::Command + predicates";
      hp_semantics =
        "spawn, assert success/failure, stdout/stderr          contains and not-contains predicates";
    };
    {
      hp_name = "codex_home_isolation";
      hp_upstream = "tempfile::tempdir + env CODEX_HOME";
      hp_semantics =
        "fresh CODEX_HOME per test; cwd often the tempdir;          caller/server homes separate in remote tests";
    };
    {
      hp_name = "mock_model";
      hp_upstream = "wiremock + core_test_support::responses";
      hp_semantics =
        "POST /v1/responses SSE final message, scoped mock          with expected request count";
    };
    {
      hp_name = "remote_fixture";
      hp_upstream = "cli/tests/common/remote_exec.rs";
      hp_semantics =
        "real app-server on unix://, 30s/10ms control-socket          wait, remote client thread/start, caller CLI with          kill_on_drop";
    };
    {
      hp_name = "env_pins";
      hp_upstream = "cli/tests/features.rs et al.";
      hp_semantics =
        "TERM=xterm-256color for colour wording;          NO_PROXY/no_proxy loopback for mock servers;          test API key env where auth shape matters";
    };
  ]

(* cfg-gated files: (path, gate, linux-x64 behaviour). *)
let cfg_gated_test_files =
  [
    ( "cli/tests/arg0_dispatch.rs",
      "target_os = linux",
      "executable: fd-launch sandbox helper dispatch" );
    ( "cli/tests/app_server_daemon_windows.rs",
      "target_os = windows",
      "not executable on linux x64" );
    ( "cli/tests/update.rs",
      "debug_assertions (test fn)",
      "executable in debug builds only" );
  ]

let integration_tests_check () =
  [
    ("43 integration test files", integration_test_file_count = 43);
    ( "integration test lines",
      integration_test_total_lines = 16744 );
    ("288 integration tests", integration_test_count = 288);
    ( "test inventory matches count",
      List.length integration_tests = integration_test_count );
    ( "per-file counts sum to inventory",
      List.for_all
        (fun (path, _, n) -> List.length (tests_in_file path) = n)
        integration_test_files );
    ( "plugin_cli is the largest suite",
      List.length (tests_in_file "cli/tests/plugin_cli.rs") = 41 );
    ("harness pieces registered", List.length harness_pieces = 6);
  ]
