(* Cli round-19 src unit-test semantics
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   COVERAGE.md's founding legend said test files are
   covered by codex_cli_selftest cases for the same
   surface, not transcribed line-by-line.  Rounds 18/19
   closed the integration side (cli/tests, exec/tests);
   this module closes the unit side as an inventory:
   every #[test] / #[tokio::test] in cli/src, exec/src
   and arg0/src at upstream 52baeae -- 447 tests in 49
   files (359 sync, 87 tokio default, 1 tokio
   start_paused), spanning 28 dedicated *_tests.rs files
   and inline #[cfg(test)] modules (48 cfg(test) sites
   across the three src trees).  The differential loop
   replays occx selftest coverage against this list so
   a renamed/dropped upstream case cannot silently lose
   its occx counterpart.  Assertion bodies stay with the
   upstream sources and the surfaces transcribed in
   rounds 1-18; nothing executed this round (hard rule).

   Notable concentrations (upstream definition weight):
   cli/src/main.rs 124 (dispatch/parse/update/session
   guards), cli/src/doctor.rs 45 (incl. the single
   start_paused test mcp_http_probe_falls_back_to_get_
   when_head_times_out: paused tokio clock so the HEAD
   timeout is deterministic), exec/src/lib_tests.rs 33,
   exec human-output tests 22, doctor/output.rs 21,
   doctor/thread_inventory.rs 16, exec cli_tests 14,
   remote_control_cmd 11, arg0 lib 11.

   Reuse: ococ unit tests carry opencode semantics;
   nothing carried verbatim per lion criterion; no link
   to ocaml_opencode_lib.  New-write share: 100% (test
   names/counts are upstream data copied 1:1). *)

type unit_test_kind =
  | Unit_sync (* #[test] *)
  | Unit_async (* #[tokio::test] *)
  | Unit_async_paused (* #[tokio::test(start_paused = true)] *)

let unit_test_kind_name = function
  | Unit_sync -> "#[test]"
  | Unit_async -> "#[tokio::test]"
  | Unit_async_paused -> "#[tokio::test(start_paused = true)]"

type unit_test_file = { utf_path : string; utf_tests : int }

let utf path tests = { utf_path = path; utf_tests = tests }

(* Files carrying unit tests, sorted path order. *)
let unit_test_files =
  [
    utf "arg0/src/janitor_tests.rs" 3;
    utf "arg0/src/lib.rs" 11;
    utf "cli/src/bin/logs_client.rs" 5;
    utf "cli/src/config_override_args_tests.rs" 6;
    utf "cli/src/daemon_install_tests.rs" 1;
    utf "cli/src/daemon_update_tests.rs" 2;
    utf "cli/src/debug_sandbox.rs" 9;
    utf "cli/src/debug_sandbox/cloud_config_tests.rs" 2;
    utf "cli/src/debug_sandbox/pid_tracker.rs" 4;
    utf "cli/src/desktop_app/mac.rs" 8;
    utf "cli/src/desktop_app/windows.rs" 5;
    utf "cli/src/doctor.rs" 45;
    utf "cli/src/doctor/auth_tests.rs" 1;
    utf "cli/src/doctor/background.rs" 5;
    utf "cli/src/doctor/desktop/macos_security_tests.rs" 3;
    utf "cli/src/doctor/desktop/windows_security_tests.rs" 5;
    utf "cli/src/doctor/desktop_tests.rs" 4;
    utf "cli/src/doctor/disk_tests.rs" 4;
    utf "cli/src/doctor/filesystem_paths_tests.rs" 6;
    utf "cli/src/doctor/git.rs" 2;
    utf "cli/src/doctor/network_tests.rs" 1;
    utf "cli/src/doctor/output.rs" 21;
    utf "cli/src/doctor/progress.rs" 4;
    utf "cli/src/doctor/sandbox_tests.rs" 4;
    utf "cli/src/doctor/security_tests.rs" 6;
    utf "cli/src/doctor/system.rs" 2;
    utf "cli/src/doctor/thread_inventory.rs" 16;
    utf "cli/src/doctor/title.rs" 8;
    utf "cli/src/doctor/updates.rs" 6;
    utf "cli/src/doctor/windows_dev_drive_tests.rs" 1;
    utf "cli/src/exec_args_tests.rs" 1;
    utf "cli/src/exec_server_args_tests.rs" 1;
    utf "cli/src/login.rs" 6;
    utf "cli/src/login_status_tests.rs" 3;
    utf "cli/src/login_storage_tests.rs" 2;
    utf "cli/src/main.rs" 124;
    utf "cli/src/marketplace_cmd.rs" 3;
    utf "cli/src/mcp_cmd_tests.rs" 9;
    utf "cli/src/mcp_login_tests.rs" 2;
    utf "cli/src/plugin_cmd_tests.rs" 2;
    utf "cli/src/remote_control_cmd.rs" 11;
    utf "cli/src/sandbox_setup.rs" 5;
    utf "cli/src/wsl_paths.rs" 2;
    utf "exec/src/cli_tests.rs" 14;
    utf "exec/src/event_processor_with_human_output_tests.rs" 22;
    utf "exec/src/event_processor_with_jsonl_output_tests.rs" 4;
    utf "exec/src/lib_tests.rs" 33;
    utf "exec/src/main_tests.rs" 2;
    utf "exec/src/remote_tests.rs" 1;
  ]

type unit_test_case = {
  utc_file : string;
  utc_name : string;
  utc_kind : unit_test_kind;
}

let utc file name kind = { utc_file = file; utc_name = name; utc_kind = kind }

(* Full (file, test-name, kind) inventory, upstream
   order per file, files in sorted path order. *)
let unit_test_cases =
  [
    utc "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_lock_error" Unit_sync;
    utc "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_removal_error" Unit_sync;
    utc "arg0/src/janitor_tests.rs" "janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" Unit_sync;
    utc "arg0/src/lib.rs" "windows_batch_alias_preserves_unicode_executable_paths" Unit_sync;
    utc "arg0/src/lib.rs" "windows_batch_alias_preserves_cross_volume_executable_paths" Unit_sync;
    utc "arg0/src/lib.rs" "linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias" Unit_sync;
    utc "arg0/src/lib.rs" "path_env_can_prepend_package_path_before_arg0_alias_dir" Unit_sync;
    utc "arg0/src/lib.rs" "temporary_codex_home_warning_explains_how_to_fix_path" Unit_sync;
    utc "arg0/src/lib.rs" "package_path_survives_arg0_alias_setup_failure" Unit_sync;
    utc "arg0/src/lib.rs" "run_main_with_arg0_guard_keeps_aliases_alive_until_main_returns" Unit_sync;
    utc "arg0/src/lib.rs" "helper_cleanup_is_isolated_from_other_platforms_and_legacy_clients" Unit_sync;
    utc "arg0/src/lib.rs" "janitor_skips_dirs_without_lock_file" Unit_sync;
    utc "arg0/src/lib.rs" "janitor_skips_dirs_with_held_lock" Unit_sync;
    utc "arg0/src/lib.rs" "janitor_removes_dirs_with_unlocked_lock" Unit_sync;
    utc "cli/src/bin/logs_client.rs" "log_level_threshold_includes_more_severe_levels" Unit_sync;
    utc "cli/src/bin/logs_client.rs" "log_level_rejects_aliases_and_unknown_values" Unit_sync;
    utc "cli/src/bin/logs_client.rs" "log_level_accepts_canonical_values_case_insensitively" Unit_sync;
    utc "cli/src/bin/logs_client.rs" "direct_db_skips_codex_home_config" Unit_async;
    utc "cli/src/bin/logs_client.rs" "direct_db_preserves_non_utf8_path" Unit_async;
    utc "cli/src/config_override_args_tests.rs" "retired_command_names_require_an_explicit_root_prompt" Unit_sync;
    utc "cli/src/config_override_args_tests.rs" "preserves_scoped_overrides_and_forwarded_arguments" Unit_sync;
    utc "cli/src/config_override_args_tests.rs" "fork_keeps_explicit_overrides_in_a_single_prefix_for_usage_counting" Unit_sync;
    utc "cli/src/config_override_args_tests.rs" "app_server_sets_the_allowed_login_method_at_startup" Unit_async;
    utc "cli/src/config_override_args_tests.rs" "legacy_daemon_can_replay_saved_toggles_on_the_control_socket" Unit_sync;
    utc "cli/src/config_override_args_tests.rs" "conflicting_approvals_reviewer_choices_across_scopes" Unit_sync;
    utc "cli/src/daemon_install_tests.rs" "running_daemon_replacement_prompt" Unit_sync;
    utc "cli/src/daemon_update_tests.rs" "package_update_runs_outside_the_project" Unit_async;
    utc "cli/src/daemon_update_tests.rs" "daemon_handoff_uses_selected_executable_and_propagates_failure" Unit_sync;
    utc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_active_permission_profiles" Unit_async;
    utc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_config_profile_loader_overrides" Unit_async;
    utc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_legacy_sandbox_mode" Unit_async;
    utc "cli/src/debug_sandbox.rs" "debug_sandbox_defaults_legacy_configs_to_read_only" Unit_async;
    utc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_builtin_permission_profile" Unit_async;
    utc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_cloud_managed_permission_profile" Unit_async;
    utc "cli/src/debug_sandbox.rs" "debug_sandbox_ignores_cloud_managed_permission_profiles_by_default" Unit_async;
    utc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_named_permission_profile" Unit_async;
    utc "cli/src/debug_sandbox.rs" "debug_sandbox_uses_explicit_cwd" Unit_async;
    utc "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend" Unit_async;
    utc "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_state_skips_cloud_bootstrap" Unit_async;
    utc "cli/src/debug_sandbox/pid_tracker.rs" "pid_is_alive_detects_current_process" Unit_sync;
    utc "cli/src/debug_sandbox/pid_tracker.rs" "list_child_pids_includes_spawned_child" Unit_sync;
    utc "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_spawned_children" Unit_async;
    utc "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_bash_subshell_descendants" Unit_async;
    utc "cli/src/desktop_app/mac.rs" "finds_chatgpt_app_with_codex_bundle_identifier" Unit_sync;
    utc "cli/src/desktop_app/mac.rs" "ignores_classic_chatgpt_app" Unit_sync;
    utc "cli/src/desktop_app/mac.rs" "rejects_unsigned_app_with_codex_bundle_identifier" Unit_async;
    utc "cli/src/desktop_app/mac.rs" "rejects_valid_signature_without_openai_signing_identity" Unit_async;
    utc "cli/src/desktop_app/mac.rs" "refuses_to_launch_unsigned_existing_codex_app" Unit_async;
    utc "cli/src/desktop_app/mac.rs" "parses_mount_point_from_tab_separated_hdiutil_output" Unit_sync;
    utc "cli/src/desktop_app/mac.rs" "parses_mount_point_with_spaces" Unit_sync;
    utc "cli/src/desktop_app/mac.rs" "codex_new_thread_url_encodes_workspace_path" Unit_sync;
    utc "cli/src/desktop_app/windows.rs" "display_workspace_path_removes_windows_extended_prefix" Unit_sync;
    utc "cli/src/desktop_app/windows.rs" "display_workspace_path_preserves_unc_prefix" Unit_sync;
    utc "cli/src/desktop_app/windows.rs" "display_workspace_path_leaves_regular_paths_unchanged" Unit_sync;
    utc "cli/src/desktop_app/windows.rs" "codex_new_thread_url_encodes_windows_workspace_path" Unit_sync;
    utc "cli/src/desktop_app/windows.rs" "codex_new_thread_url_preserves_verbatim_workspace_path" Unit_sync;
    utc "cli/src/doctor.rs" "overall_status_prefers_fail" Unit_sync;
    utc "cli/src/doctor.rs" "websocket_probe_human_output" Unit_sync;
    utc "cli/src/doctor.rs" "websocket_error_detail_preserves_categories_without_wire_values" Unit_sync;
    utc "cli/src/doctor.rs" "run_sync_check_notifies_progress" Unit_sync;
    utc "cli/src/doctor.rs" "run_async_check_notifies_progress" Unit_async;
    utc "cli/src/doctor.rs" "startup_warning_counts_group_known_sources" Unit_sync;
    utc "cli/src/doctor.rs" "config_overrides_from_interactive_preserves_global_options" Unit_sync;
    utc "cli/src/doctor.rs" "redacted_json_report_structures_and_sanitizes_details" Unit_sync;
    utc "cli/src/doctor.rs" "mcp_check_ignores_disabled_servers" Unit_async;
    utc "cli/src/doctor.rs" "mcp_check_warns_for_optional_http_reachability" Unit_async;
    utc "cli/src/doctor.rs" "mcp_check_reports_both_missing_token_and_unreachable_url" Unit_async;
    utc "cli/src/doctor.rs" "mcp_check_fails_required_remote_stdio_env_var" Unit_async;
    utc "cli/src/doctor.rs" "mcp_check_does_not_probe_environment_stdio_on_the_host" Unit_async;
    utc "cli/src/doctor.rs" "provider_specific_auth_allows_non_openai_provider_without_env_key" Unit_sync;
    utc "cli/src/doctor.rs" "provider_specific_auth_fails_when_provider_env_key_is_missing" Unit_sync;
    utc "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_api_key" Unit_sync;
    utc "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_chatgpt_tokens" Unit_sync;
    utc "cli/src/doctor.rs" "stored_auth_validation_handles_personal_access_token" Unit_sync;
    utc "cli/src/doctor.rs" "provider_reachability_mode_uses_api_key_auth" Unit_sync;
    utc "cli/src/doctor.rs" "provider_reachability_uses_active_provider_endpoint" Unit_sync;
    utc "cli/src/doctor.rs" "provider_reachability_adds_models_route_probe_for_openai_compatible_base_urls" Unit_sync;
    utc "cli/src/doctor.rs" "provider_reachability_skips_route_probe_for_bedrock" Unit_sync;
    utc "cli/src/doctor.rs" "provider_reachability_api_key_does_not_require_chatgpt" Unit_sync;
    utc "cli/src/doctor.rs" "provider_reachability_chatgpt_uses_inference_endpoint" Unit_sync;
    utc "cli/src/doctor.rs" "provider_reachability_outcome_reports_required_failures" Unit_sync;
    utc "cli/src/doctor.rs" "provider_reachability_route_404_fails_bad_base_url_path" Unit_async;
    utc "cli/src/doctor.rs" "provider_reachability_route_401_keeps_reachability_ok" Unit_async;
    utc "cli/src/doctor.rs" "rollout_stats_details_count_plain_and_compressed_files" Unit_sync;
    utc "cli/src/doctor.rs" "http_probe_treats_http_status_as_reachable" Unit_async;
    utc "cli/src/doctor.rs" "mcp_http_probe_falls_back_to_get_when_head_times_out" Unit_async_paused;
    utc "cli/src/doctor.rs" "mcp_check_fails_required_missing_stdio_command" Unit_async;
    utc "cli/src/doctor.rs" "mcp_check_skips_host_path_checks_for_remote_stdio" Unit_async;
    utc "cli/src/doctor.rs" "mcp_check_validates_remote_stdio_cwd" Unit_async;
    utc "cli/src/doctor.rs" "read_probe_file_rejects_unreadable_file" Unit_sync;
    utc "cli/src/doctor.rs" "executable_path_exists_rejects_non_executable_file" Unit_sync;
    utc "cli/src/doctor.rs" "should_enable_color_respects_terminal_inputs" Unit_sync;
    utc "cli/src/doctor.rs" "terminal_check_dumb_requires_interactive_stream" Unit_sync;
    utc "cli/src/doctor.rs" "terminal_check_warns_for_narrow_terminal" Unit_sync;
    utc "cli/src/doctor.rs" "terminal_check_warns_for_declared_narrow_terminal" Unit_sync;
    utc "cli/src/doctor.rs" "terminal_check_warns_for_non_utf8_locale" Unit_sync;
    utc "cli/src/doctor.rs" "terminal_check_prioritizes_unreadable_terminfo_over_warnings" Unit_sync;
    utc "cli/src/doctor.rs" "terminal_check_reports_remote_indicators_as_present_only" Unit_sync;
    utc "cli/src/doctor.rs" "terminal_check_includes_windows_console_details" Unit_sync;
    utc "cli/src/doctor.rs" "terminal_check_allows_missing_tmux_details" Unit_sync;
    utc "cli/src/doctor.rs" "color_output_summary_reports_disabled_reasons" Unit_sync;
    utc "cli/src/doctor/auth_tests.rs" "auth_check_reports_authenticated_workload_identity_without_stored_credentials" Unit_async;
    utc "cli/src/doctor/background.rs" "not_running_background_server_stays_ok_without_version" Unit_async;
    utc "cli/src/doctor/background.rs" "running_background_server_reports_app_server_version" Unit_sync;
    utc "cli/src/doctor/background.rs" "failed_version_probe_reports_unavailable" Unit_async;
    utc "cli/src/doctor/background.rs" "configured_updates_and_missing_updater_record_are_visible" Unit_async;
    utc "cli/src/doctor/background.rs" "invalid_settings_are_not_reported_as_effective" Unit_sync;
    utc "cli/src/doctor/desktop/macos_security_tests.rs" "only_matching_enforced_apple_security_events_are_failures" Unit_sync;
    utc "cli/src/doctor/desktop/macos_security_tests.rs" "gatekeeper_failures_require_actionable_security_evidence" Unit_sync;
    utc "cli/src/doctor/desktop/macos_security_tests.rs" "exhaustion_and_unavailable_history_have_actionable_warnings" Unit_sync;
    utc "cli/src/doctor/desktop/windows_security_tests.rs" "an_unavailable_reader_is_not_reported_as_clean" Unit_async;
    utc "cli/src/doctor/desktop/windows_security_tests.rs" "every_source_distinguishes_audits_from_blocks" Unit_sync;
    utc "cli/src/doctor/desktop/windows_security_tests.rs" "defender_distinguishes_detection_and_remediation" Unit_sync;
    utc "cli/src/doctor/desktop/windows_security_tests.rs" "only_trusted_codex_executables_are_reported" Unit_sync;
    utc "cli/src/doctor/desktop/windows_security_tests.rs" "evidence_is_bounded_redacted_and_correctly_classified" Unit_sync;
    utc "cli/src/doctor/desktop_tests.rs" "current_desktop_session_reports_the_latest_local_handshake" Unit_sync;
    utc "cli/src/doctor/desktop_tests.rs" "failed_handshake_does_not_expose_sensitive_log_fields" Unit_sync;
    utc "cli/src/doctor/desktop_tests.rs" "handshake_failure_in_the_middle_of_a_log_segment_is_detected" Unit_sync;
    utc "cli/src/doctor/desktop_tests.rs" "stopped_desktop_does_not_report_a_failure" Unit_sync;
    utc "cli/src/doctor/disk_tests.rs" "disk_capacity_is_reported_without_loaded_configuration" Unit_sync;
    utc "cli/src/doctor/disk_tests.rs" "disk_capacity_thresholds_produce_complete_diagnostics" Unit_sync;
    utc "cli/src/doctor/disk_tests.rs" "disk_measurement_errors_produce_complete_warning_diagnostics" Unit_sync;
    utc "cli/src/doctor/disk_tests.rs" "nonexistent_relative_codex_home_uses_current_directory_capacity" Unit_sync;
    utc "cli/src/doctor/filesystem_paths_tests.rs" "deduplicates_literal_paths_without_expanding_globs_or_special_paths" Unit_sync;
    utc "cli/src/doctor/filesystem_paths_tests.rs" "attributes_paths_inherited_through_managed_profiles_to_their_config_layer" Unit_async;
    utc "cli/src/doctor/filesystem_paths_tests.rs" "returns_when_a_probe_process_does_not_exit" Unit_async;
    utc "cli/src/doctor/filesystem_paths_tests.rs" "blocked_probe_fixture" Unit_sync;
    utc "cli/src/doctor/filesystem_paths_tests.rs" "attributes_home_relative_subtree_paths_to_their_config_layer" Unit_async;
    utc "cli/src/doctor/filesystem_paths_tests.rs" "excludes_scoped_origins_replaced_by_a_scalar_grant" Unit_async;
    utc "cli/src/doctor/git.rs" "warns_when_git_repo_has_no_git_executable" Unit_sync;
    utc "cli/src/doctor/git.rs" "reports_git_candidates_and_repo_metadata" Unit_sync;
    utc "cli/src/doctor/network_tests.rs" "provider_reachability_rejects_proxy_authentication_challenges" Unit_async;
    utc "cli/src/doctor/output.rs" "render_human_report_includes_details_by_default_without_color" Unit_sync;
    utc "cli/src/doctor/output.rs" "render_human_report_snapshot_covers_environment_rows" Unit_sync;
    utc "cli/src/doctor/output.rs" "render_human_report_supports_summary_output_without_color" Unit_sync;
    utc "cli/src/doctor/output.rs" "render_human_report_includes_threads_row_in_environment" Unit_sync;
    utc "cli/src/doctor/output.rs" "render_human_report_includes_memories_db_in_state_health_summary" Unit_sync;
    utc "cli/src/doctor/output.rs" "render_human_report_supports_ascii_output" Unit_sync;
    utc "cli/src/doctor/output.rs" "render_human_report_includes_redacted_details" Unit_sync;
    utc "cli/src/doctor/output.rs" "render_human_report_explains_terminal_warning_issue" Unit_sync;
    utc "cli/src/doctor/output.rs" "render_human_report_promotes_notes_without_changing_statuses" Unit_sync;
    utc "cli/src/doctor/output.rs" "render_human_report_expands_feature_flags_with_all" Unit_sync;
    utc "cli/src/doctor/output.rs" "detail_value_colors_inline_statuses_and_low_signal_values" Unit_sync;
    utc "cli/src/doctor/output.rs" "update_note_emphasizes_available_version_and_dims_context" Unit_sync;
    utc "cli/src/doctor/output.rs" "redact_detail_distinguishes_database_paths_from_field_labels" Unit_sync;
    utc "cli/src/doctor/output.rs" "redact_detail_sanitizes_urls" Unit_sync;
    utc "cli/src/doctor/output.rs" "redact_detail_sanitizes_secret_url_path_segments" Unit_sync;
    utc "cli/src/doctor/output.rs" "redact_detail_preserves_env_var_names" Unit_sync;
    utc "cli/src/doctor/output.rs" "redact_detail_preserves_missing_env_diagnostics" Unit_sync;
    utc "cli/src/doctor/output.rs" "missing_env_diagnostics_in_json_and_text" Unit_sync;
    utc "cli/src/doctor/output.rs" "redact_detail_preserves_secret_presence_booleans" Unit_sync;
    utc "cli/src/doctor/output.rs" "render_human_report_can_emit_color" Unit_sync;
    utc "cli/src/doctor/output.rs" "copyable_items_use_check_status" Unit_sync;
    utc "cli/src/doctor/progress.rs" "progress_is_quiet_for_json" Unit_sync;
    utc "cli/src/doctor/progress.rs" "progress_is_quiet_for_non_tty" Unit_sync;
    utc "cli/src/doctor/progress.rs" "progress_is_quiet_for_dumb_terminal" Unit_sync;
    utc "cli/src/doctor/progress.rs" "progress_is_shown_for_human_tty_output" Unit_sync;
    utc "cli/src/doctor/sandbox_tests.rs" "reports_missing_linux_sandbox_helper" Unit_async;
    utc "cli/src/doctor/sandbox_tests.rs" "reports_refresh_failure_after_setup_completed" Unit_async;
    utc "cli/src/doctor/sandbox_tests.rs" "rejects_oversized_setup_failure_reports" Unit_async;
    utc "cli/src/doctor/sandbox_tests.rs" "reports_malformed_setup_failure_reports" Unit_async;
    utc "cli/src/doctor/security_tests.rs" "no_endpoint_products_require_no_remediation" Unit_sync;
    utc "cli/src/doctor/security_tests.rs" "unavailable_endpoint_inspection_does_not_require_remediation" Unit_sync;
    utc "cli/src/doctor/security_tests.rs" "each_endpoint_product_requires_vendor_specific_app_exclusions" Unit_sync;
    utc "cli/src/doctor/security_tests.rs" "multiple_endpoint_products_each_get_distinct_guidance" Unit_sync;
    utc "cli/src/doctor/security_tests.rs" "endpoint_product_guidance_preserves_structured_json_contract" Unit_sync;
    utc "cli/src/doctor/security_tests.rs" "detected_products_preserve_partial_inspection_visibility" Unit_sync;
    utc "cli/src/doctor/system.rs" "system_check_reports_os_language_locale_editor_and_pager_env" Unit_sync;
    utc "cli/src/doctor/system.rs" "system_check_handles_missing_os_language" Unit_sync;
    utc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ok_when_rollouts_match_db" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_warns_for_missing_stale_and_mismatched_rows" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_metadata_id_when_filename_and_db_disagree" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_invalid_utf8_after_session_metadata" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_matches_compressed_rollouts_to_canonical_db_paths" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_prefers_plain_rollout_over_compressed_sibling" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_compressed_metadata_id_and_legacy_filename_fallback" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_reports_corrupt_compressed_rollout_without_stale_row" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_compression_temp_files" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_falls_back_for_legacy_non_meta_record" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_after_pre_header_record" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_at_header_line_limit" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_stops_after_legacy_header_line_limit" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_rejects_unusable_headers" Unit_async;
    utc "cli/src/doctor/thread_inventory.rs" "source_category_coarsens_structured_sources" Unit_sync;
    utc "cli/src/doctor/thread_inventory.rs" "count_summary_caps_distinct_values" Unit_sync;
    utc "cli/src/doctor/title.rs" "terminal_title_reports_default_items_and_git_project_name" Unit_sync;
    utc "cli/src/doctor/title.rs" "terminal_title_reports_disabled_configuration" Unit_sync;
    utc "cli/src/doctor/title.rs" "terminal_title_reports_project_config_fallback" Unit_sync;
    utc "cli/src/doctor/title.rs" "terminal_title_accepts_configured_items" Unit_sync;
    utc "cli/src/doctor/title.rs" "terminal_title_omits_project_when_project_item_is_not_selected" Unit_sync;
    utc "cli/src/doctor/title.rs" "terminal_title_warns_for_invalid_configured_items" Unit_sync;
    utc "cli/src/doctor/title.rs" "terminal_title_warns_when_all_configured_items_are_invalid" Unit_sync;
    utc "cli/src/doctor/title.rs" "terminal_title_project_value_uses_tui_truncation_shape" Unit_sync;
    utc "cli/src/doctor/updates.rs" "version_http_probe_decodes_json_and_rejects_invalid_responses" Unit_async;
    utc "cli/src/doctor/updates.rs" "macos_update_probe_uses_the_persisted_production_appcast_feed" Unit_sync;
    utc "cli/src/doctor/updates.rs" "macos_staged_updates_require_a_newer_matching_extracted_bundle" Unit_async;
    utc "cli/src/doctor/updates.rs" "windows_store_updates_compare_all_four_production_build_components" Unit_sync;
    utc "cli/src/doctor/updates.rs" "is_newer_compares_plain_semver" Unit_sync;
    utc "cli/src/doctor/updates.rs" "update_action_labels_install_contexts" Unit_sync;
    utc "cli/src/doctor/windows_dev_drive_tests.rs" "the_windows_system_volume_is_not_a_dev_drive" Unit_sync;
    utc "cli/src/exec_args_tests.rs" "exec_help_documents_cyber_access_program" Unit_sync;
    utc "cli/src/exec_server_args_tests.rs" "exec_server_help_documents_remote_options" Unit_sync;
    utc "cli/src/login.rs" "config_server_device_code_prompt_shows_verification_url_and_code" Unit_sync;
    utc "cli/src/login.rs" "logout_config_server_rejects_an_in_progress_first_login" Unit_async;
    utc "cli/src/login.rs" "logout_config_server_respects_local_network_policy" Unit_async;
    utc "cli/src/login.rs" "clears_existing_auth_before_login" Unit_async;
    utc "cli/src/login.rs" "formats_long_key" Unit_sync;
    utc "cli/src/login.rs" "short_key_returns_stars" Unit_sync;
    utc "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_principal_workspace_and_email" Unit_sync;
    utc "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_identity_without_email" Unit_sync;
    utc "cli/src/login_status_tests.rs" "workload_identity_status_shows_api_service_account_and_project" Unit_sync;
    utc "cli/src/login_storage_tests.rs" "login_default_filter_records_sanitized_storage_fallback" Unit_sync;
    utc "cli/src/login_storage_tests.rs" "login_storage_error_displays_context_and_cause" Unit_sync;
    utc "cli/src/main.rs" "interactive_tui_future_stays_bounded" Unit_sync;
    utc "cli/src/main.rs" "windows_update_command_resolution_ignores_relative_path_entries" Unit_sync;
    utc "cli/src/main.rs" "updater_http_client_factory_honors_respect_system_proxy" Unit_async;
    utc "cli/src/main.rs" "updater_http_client_factory_propagates_config_errors" Unit_sync;
    utc "cli/src/main.rs" "updater_http_client_factory_enforces_application_requirements" Unit_async;
    utc "cli/src/main.rs" "profile_loader_overrides_use_explicit_codex_home" Unit_sync;
    utc "cli/src/main.rs" "profile_v2_is_rejected_for_config_management_subcommands" Unit_sync;
    utc "cli/src/main.rs" "profile_v2_is_allowed_for_runtime_subcommands" Unit_sync;
    utc "cli/src/main.rs" "import_remains_an_interactive_prompt" Unit_sync;
    utc "cli/src/main.rs" "profile_v2_rejects_non_plain_names_at_parse_time" Unit_sync;
    utc "cli/src/main.rs" "worktree_flag_supports_interactive_exec_and_explicit_fork_positions" Unit_sync;
    utc "cli/src/main.rs" "worktree_flag_rejects_unsupported_session_and_management_commands" Unit_sync;
    utc "cli/src/main.rs" "exec_resume_last_accepts_prompt_positional" Unit_sync;
    utc "cli/src/main.rs" "exec_resume_accepts_output_flags_after_subcommand" Unit_sync;
    utc "cli/src/main.rs" "dangerous_bypass_conflicts_with_approval_policy" Unit_sync;
    utc "cli/src/main.rs" "approve_for_me_configures_interactive_mode" Unit_sync;
    utc "cli/src/main.rs" "approve_for_me_help_explains_interactive_scope_and_hides_alias" Unit_sync;
    utc "cli/src/main.rs" "approve_for_me_defaults_propagate_from_root_to_exec" Unit_sync;
    utc "cli/src/main.rs" "later_exec_sandbox_partially_overrides_approve_for_me" Unit_sync;
    utc "cli/src/main.rs" "later_approve_for_me_overrides_root_exec_sandbox" Unit_sync;
    utc "cli/src/main.rs" "later_resume_approval_policy_partially_overrides_approve_for_me" Unit_sync;
    utc "cli/src/main.rs" "approve_for_me_preserves_root_permissions_for_later_sessions" Unit_sync;
    utc "cli/src/main.rs" "approve_for_me_conflicts_with_explicit_interactive_permissions" Unit_sync;
    utc "cli/src/main.rs" "debug_prompt_input_parses_prompt_and_images" Unit_sync;
    utc "cli/src/main.rs" "debug_models_parses_bundled_flag" Unit_sync;
    utc "cli/src/main.rs" "responses_subcommand_is_not_registered" Unit_sync;
    utc "cli/src/main.rs" "queue_help_lists_supported_options" Unit_sync;
    utc "cli/src/main.rs" "tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route" Unit_sync;
    utc "cli/src/main.rs" "plugin_marketplace_help_uses_plugin_namespace" Unit_sync;
    utc "cli/src/main.rs" "plugin_marketplace_add_parses_under_plugin" Unit_sync;
    utc "cli/src/main.rs" "plugin_marketplace_upgrade_parses_under_plugin" Unit_sync;
    utc "cli/src/main.rs" "plugin_add_parses_under_plugin" Unit_sync;
    utc "cli/src/main.rs" "plugin_list_parses_under_plugin" Unit_sync;
    utc "cli/src/main.rs" "plugin_remove_parses_under_plugin" Unit_sync;
    utc "cli/src/main.rs" "update_parses_as_update_subcommand" Unit_sync;
    utc "cli/src/main.rs" "archive_merges_scoped_tui_flags" Unit_sync;
    utc "cli/src/main.rs" "delete_force_requires_uuid" Unit_sync;
    utc "cli/src/main.rs" "sandbox_runs_launcher_executable" Unit_sync;
    utc "cli/src/main.rs" "sandbox_uninstall_respects_command_separator" Unit_sync;
    utc "cli/src/main.rs" "sandbox_parses_permission_profile" Unit_sync;
    utc "cli/src/main.rs" "sandbox_parses_legacy_permissions_profile_alias" Unit_sync;
    utc "cli/src/main.rs" "sandbox_help_only_shows_singular_permission_profile" Unit_sync;
    utc "cli/src/main.rs" "sandbox_parses_permissions_profile_short_alias" Unit_sync;
    utc "cli/src/main.rs" "sandbox_parses_config_profile" Unit_sync;
    utc "cli/src/main.rs" "sandbox_rejects_explicit_profile_controls_without_profile" Unit_sync;
    utc "cli/src/main.rs" "plugin_marketplace_remove_parses_under_plugin" Unit_sync;
    utc "cli/src/main.rs" "marketplace_no_longer_parses_at_top_level" Unit_sync;
    utc "cli/src/main.rs" "format_exit_messages_skips_zero_usage" Unit_sync;
    utc "cli/src/main.rs" "format_exit_messages_preserves_auth_env_through_tui_runner" Unit_sync;
    utc "cli/src/main.rs" "format_exit_messages_includes_session_id_without_resume_hint" Unit_sync;
    utc "cli/src/main.rs" "format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint" Unit_sync;
    utc "cli/src/main.rs" "format_exit_messages_includes_resume_hint_for_fatal_exit" Unit_sync;
    utc "cli/src/main.rs" "format_exit_messages_includes_resume_hint_without_color" Unit_sync;
    utc "cli/src/main.rs" "format_exit_messages_applies_color_when_enabled" Unit_sync;
    utc "cli/src/main.rs" "format_exit_messages_names_picker_item_when_thread_has_name" Unit_sync;
    utc "cli/src/main.rs" "format_exit_messages_colors_commands_and_thread_name" Unit_sync;
    utc "cli/src/main.rs" "resume_model_flag_applies_when_no_root_flags" Unit_sync;
    utc "cli/src/main.rs" "resume_and_fork_preserve_no_daemon" Unit_sync;
    utc "cli/src/main.rs" "resume_and_fork_preserve_no_alt_screen" Unit_sync;
    utc "cli/src/main.rs" "resume_picker_logic_none_and_not_last" Unit_sync;
    utc "cli/src/main.rs" "resume_picker_logic_last" Unit_sync;
    utc "cli/src/main.rs" "resume_last_accepts_prompt_positional" Unit_sync;
    utc "cli/src/main.rs" "resume_last_rejects_explicit_session_and_prompt" Unit_sync;
    utc "cli/src/main.rs" "resume_picker_logic_with_session_id" Unit_sync;
    utc "cli/src/main.rs" "resume_with_session_id_accepts_prompt_positional" Unit_sync;
    utc "cli/src/main.rs" "resume_all_flag_sets_show_all" Unit_sync;
    utc "cli/src/main.rs" "resume_include_non_interactive_flag_sets_source_filter_override" Unit_sync;
    utc "cli/src/main.rs" "resume_merges_option_flags" Unit_sync;
    utc "cli/src/main.rs" "resume_merges_dangerously_bypass_flag" Unit_sync;
    utc "cli/src/main.rs" "resume_merges_bypass_hook_trust_flag" Unit_sync;
    utc "cli/src/main.rs" "fork_picker_logic_none_and_not_last" Unit_sync;
    utc "cli/src/main.rs" "fork_picker_logic_last" Unit_sync;
    utc "cli/src/main.rs" "fork_last_accepts_prompt_positional" Unit_sync;
    utc "cli/src/main.rs" "fork_last_rejects_explicit_session_and_prompt" Unit_sync;
    utc "cli/src/main.rs" "fork_picker_logic_with_session_id" Unit_sync;
    utc "cli/src/main.rs" "fork_with_session_id_accepts_prompt_positional" Unit_sync;
    utc "cli/src/main.rs" "fork_all_flag_sets_show_all" Unit_sync;
    utc "cli/src/main.rs" "app_server_analytics_default_disabled_without_flag" Unit_sync;
    utc "cli/src/main.rs" "app_server_remote_control_startup_flag_enables_remote_control" Unit_sync;
    utc "cli/src/main.rs" "app_server_analytics_default_enabled_with_flag" Unit_sync;
    utc "cli/src/main.rs" "strict_config_parses_for_supported_commands" Unit_sync;
    utc "cli/src/main.rs" "exec_server_forward_parses_shared_remote_options" Unit_sync;
    utc "cli/src/main.rs" "exec_server_forward_requires_registration_and_destination" Unit_sync;
    utc "cli/src/main.rs" "root_strict_config_is_supported_for_exec_server" Unit_sync;
    utc "cli/src/main.rs" "root_strict_config_is_rejected_for_unsupported_subcommands" Unit_sync;
    utc "cli/src/main.rs" "app_server_subcommands_reject_strict_config" Unit_sync;
    utc "cli/src/main.rs" "reject_remote_flag_for_remote_control" Unit_sync;
    utc "cli/src/main.rs" "remote_control_pair_parses" Unit_sync;
    utc "cli/src/main.rs" "remote_flag_parses_for_interactive_root" Unit_sync;
    utc "cli/src/main.rs" "remote_auth_token_env_flag_parses_for_interactive_root" Unit_sync;
    utc "cli/src/main.rs" "remote_flag_parses_for_resume_subcommand" Unit_sync;
    utc "cli/src/main.rs" "agents_subcommand_accepts_remote_session_options" Unit_sync;
    utc "cli/src/main.rs" "reject_remote_mode_for_non_interactive_subcommands" Unit_sync;
    utc "cli/src/main.rs" "reject_remote_auth_token_env_for_non_interactive_subcommands" Unit_sync;
    utc "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_generate_internal_json_schema" Unit_sync;
    utc "cli/src/main.rs" "app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport" Unit_sync;
    utc "cli/src/main.rs" "app_server_rejects_invalid_code_mode_host_urls" Unit_sync;
    utc "cli/src/main.rs" "app_server_listen_websocket_url_parses" Unit_sync;
    utc "cli/src/main.rs" "app_server_listen_stdio_url_parses" Unit_sync;
    utc "cli/src/main.rs" "app_server_stdio_flag_parses" Unit_sync;
    utc "cli/src/main.rs" "app_server_stdio_flag_conflicts_with_listen" Unit_sync;
    utc "cli/src/main.rs" "app_server_listen_unix_socket_url_parses" Unit_sync;
    utc "cli/src/main.rs" "app_server_listen_unix_socket_path_parses" Unit_sync;
    utc "cli/src/main.rs" "app_server_listen_off_parses" Unit_sync;
    utc "cli/src/main.rs" "app_server_listen_invalid_url_fails_to_parse" Unit_sync;
    utc "cli/src/main.rs" "app_server_proxy_subcommand_parses" Unit_sync;
    utc "cli/src/main.rs" "app_server_daemon_subcommands_parse" Unit_sync;
    utc "cli/src/main.rs" "app_server_proxy_sock_path_parses" Unit_sync;
    utc "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_proxy" Unit_sync;
    utc "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_version" Unit_sync;
    utc "cli/src/main.rs" "app_server_capability_token_flags_parse" Unit_sync;
    utc "cli/src/main.rs" "app_server_signed_bearer_flags_parse" Unit_sync;
    utc "cli/src/main.rs" "app_server_rejects_removed_insecure_non_loopback_flag" Unit_sync;
    utc "cli/src/main.rs" "features_enable_parses_feature_name" Unit_sync;
    utc "cli/src/main.rs" "features_disable_parses_feature_name" Unit_sync;
    utc "cli/src/main.rs" "feature_toggles_known_features_generate_overrides" Unit_sync;
    utc "cli/src/main.rs" "feature_toggles_accept_legacy_linux_sandbox_flag" Unit_sync;
    utc "cli/src/main.rs" "feature_toggles_accept_removed_image_detail_original_flag" Unit_sync;
    utc "cli/src/main.rs" "feature_toggles_accept_removed_enable_fanout_flag" Unit_sync;
    utc "cli/src/main.rs" "feature_toggles_accept_removed_item_ids_flag" Unit_sync;
    utc "cli/src/main.rs" "feature_toggles_unknown_feature_errors" Unit_sync;
    utc "cli/src/main.rs" "strict_config_with_unknown_enable_errors" Unit_sync;
    utc "cli/src/main.rs" "strict_config_with_unknown_disable_errors" Unit_sync;
    utc "cli/src/main.rs" "strict_config_with_compound_enable_errors" Unit_sync;
    utc "cli/src/marketplace_cmd.rs" "sparse_paths_parse_before_or_after_source" Unit_sync;
    utc "cli/src/marketplace_cmd.rs" "upgrade_subcommand_parses_optional_marketplace_name" Unit_sync;
    utc "cli/src/marketplace_cmd.rs" "remove_subcommand_parses_marketplace_name" Unit_sync;
    utc "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_is_redacted_in_parsed_command_debug" Unit_sync;
    utc "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_requires_url_and_client_id_without_disclosure" Unit_sync;
    utc "cli/src/mcp_cmd_tests.rs" "unrelated_edits_leave_admin_helper_grants_in_system_config" Unit_async;
    utc "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_denies_initial_oauth_discovery_before_connect" Unit_async;
    utc "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_discovers_when_policy_is_disabled" Unit_async;
    utc "cli/src/mcp_cmd_tests.rs" "application_network_mcp_login_denies_even_an_allowed_mcp_server" Unit_async;
    utc "cli/src/mcp_cmd_tests.rs" "application_network_loader_denies_unlisted_destination_before_connect" Unit_async;
    utc "cli/src/mcp_cmd_tests.rs" "application_network_loader_allows_listed_https_destination_to_connect" Unit_async;
    utc "cli/src/mcp_cmd_tests.rs" "application_network_loader_rejects_malformed_managed_policy" Unit_async;
    utc "cli/src/mcp_login_tests.rs" "callback_line_accepts_crlf_and_eof_after_input" Unit_sync;
    utc "cli/src/mcp_login_tests.rs" "callback_line_is_bounded_and_does_not_expose_input_in_errors" Unit_sync;
    utc "cli/src/plugin_cmd_tests.rs" "plugin_list_treats_broken_pipe_as_success" Unit_sync;
    utc "cli/src/plugin_cmd_tests.rs" "plugin_list_preserves_other_output_errors" Unit_sync;
    utc "cli/src/remote_control_cmd.rs" "remote_control_human_start_messages_use_server_name" Unit_sync;
    utc "cli/src/remote_control_cmd.rs" "remote_control_human_lines_include_foreground_stop_hint_only" Unit_sync;
    utc "cli/src/remote_control_cmd.rs" "daemon_app_server_human_lines_include_path_and_version" Unit_sync;
    utc "cli/src/remote_control_cmd.rs" "remote_control_json_output_marks_foreground_or_daemon" Unit_sync;
    utc "cli/src/remote_control_cmd.rs" "remote_control_daemon_json_rejects_unstartable_status" Unit_sync;
    utc "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_labels_the_manual_code" Unit_sync;
    utc "cli/src/remote_control_cmd.rs" "remote_control_pairing_json_output_preserves_pairing_artifacts" Unit_sync;
    utc "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_requires_manual_code" Unit_sync;
    utc "cli/src/remote_control_cmd.rs" "foreground_wait_aborts_app_server_on_stop_signal" Unit_async;
    utc "cli/src/remote_control_cmd.rs" "foreground_start_wait_stops_before_ready" Unit_async;
    utc "cli/src/remote_control_cmd.rs" "foreground_start_wait_reports_app_server_exit_before_ready" Unit_async;
    utc "cli/src/sandbox_setup.rs" "parses_managed_user_identity" Unit_sync;
    utc "cli/src/sandbox_setup.rs" "requires_explicit_user_identity" Unit_sync;
    utc "cli/src/sandbox_setup.rs" "requires_codex_home_for_managed_user" Unit_sync;
    utc "cli/src/sandbox_setup.rs" "parses_setup_from_sandbox_command_args" Unit_sync;
    utc "cli/src/sandbox_setup.rs" "ignores_non_setup_sandbox_command_args" Unit_sync;
    utc "cli/src/wsl_paths.rs" "win_to_wsl_basic" Unit_sync;
    utc "cli/src/wsl_paths.rs" "normalize_is_noop_on_unix_paths" Unit_sync;
    utc "exec/src/cli_tests.rs" "cloud_exec_rejects_unsupported_options_before_starting_a_thread" Unit_sync;
    utc "exec/src/cli_tests.rs" "cloud_exec_keeps_explicit_effort_out_of_config_overrides" Unit_sync;
    utc "exec/src/cli_tests.rs" "resume_parses_prompt_after_global_flags" Unit_sync;
    utc "exec/src/cli_tests.rs" "resume_accepts_output_flags_after_subcommand" Unit_sync;
    utc "exec/src/cli_tests.rs" "fork_parses_prompt_after_global_flags" Unit_sync;
    utc "exec/src/cli_tests.rs" "parses_config_isolation_flags" Unit_sync;
    utc "exec/src/cli_tests.rs" "approve_for_me_flag_applies_to_resume_when_passed_at_exec_root" Unit_sync;
    utc "exec/src/cli_tests.rs" "approve_for_me_flag_conflicts_with_other_sandbox_modes" Unit_sync;
    utc "exec/src/cli_tests.rs" "worktree_flag_is_accepted_after_fork_subcommand" Unit_sync;
    utc "exec/src/cli_tests.rs" "worktree_flag_is_accepted_before_fork_subcommand" Unit_sync;
    utc "exec/src/cli_tests.rs" "prompt_options_require_a_local_exec_prompt_resume_or_fork" Unit_sync;
    utc "exec/src/cli_tests.rs" "reviewer_option_rejects_the_auto_review_preset" Unit_sync;
    utc "exec/src/cli_tests.rs" "subagent_preference_follows_the_last_flag_on_local_prompts" Unit_sync;
    utc "exec/src/cli_tests.rs" "subagent_flags_require_a_fresh_local_exec_prompt" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "mcp_progress_prints_changed_messages_for_active_calls" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "turn_diff_notifications_render_only_changes" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_both_streams_are_terminals" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stdout_is_not_terminal" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stderr_is_not_terminal" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_missing" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "prints_final_tty_message_when_not_yet_rendered" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_tty_message_when_already_rendered" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_prefers_summary_when_raw_reasoning_is_hidden" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_uses_raw_content_when_enabled" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "summarizes_disabled_permission_profile_as_danger_full_access" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "summarizes_external_permission_profile" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_workspace_write_permission_profile" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_read_only_permission_profile" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "config_summary_entries_include_only_writable_workspace_roots" Unit_async;
    utc "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_uses_latest_agent_message" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_falls_back_to_latest_plan" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_recovers_final_message_from_turn_items" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_overwrites_stale_final_message_from_turn_items" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_preserves_streamed_final_message_when_turn_items_are_empty" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "turn_failed_clears_stale_final_message" Unit_sync;
    utc "exec/src/event_processor_with_human_output_tests.rs" "turn_interrupted_clears_stale_final_message" Unit_sync;
    utc "exec/src/event_processor_with_jsonl_output_tests.rs" "failed_turn_does_not_overwrite_output_last_message_file" Unit_sync;
    utc "exec/src/event_processor_with_jsonl_output_tests.rs" "runtime_warning_emits_a_non_fatal_error_item" Unit_sync;
    utc "exec/src/event_processor_with_jsonl_output_tests.rs" "raw_events_fill_gaps_without_duplicating_typed_items" Unit_sync;
    utc "exec/src/event_processor_with_jsonl_output_tests.rs" "mcp_tool_call_result_preserves_meta_in_jsonl_event" Unit_sync;
    utc "exec/src/lib_tests.rs" "exec_default_stderr_filter_suppresses_otel_self_diagnostics" Unit_sync;
    utc "exec/src/lib_tests.rs" "exec_root_span_can_be_parented_from_trace_context" Unit_sync;
    utc "exec/src/lib_tests.rs" "builds_uncommitted_review_request" Unit_sync;
    utc "exec/src/lib_tests.rs" "builds_commit_review_request_with_title" Unit_sync;
    utc "exec/src/lib_tests.rs" "builds_custom_review_request_trims_prompt" Unit_sync;
    utc "exec/src/lib_tests.rs" "decode_prompt_bytes_strips_utf8_bom" Unit_sync;
    utc "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16le_bom" Unit_sync;
    utc "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16be_bom" Unit_sync;
    utc "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32le_bom" Unit_sync;
    utc "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32be_bom" Unit_sync;
    utc "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_invalid_utf8" Unit_sync;
    utc "exec/src/lib_tests.rs" "prompt_with_stdin_context_wraps_stdin_block" Unit_sync;
    utc "exec/src/lib_tests.rs" "prompt_with_stdin_context_preserves_trailing_newline" Unit_sync;
    utc "exec/src/lib_tests.rs" "lagged_event_warning_message_is_explicit" Unit_sync;
    utc "exec/src/lib_tests.rs" "goal_updates_take_effect_in_turn_completion_order" Unit_sync;
    utc "exec/src/lib_tests.rs" "mcp_progress_is_filtered_to_the_primary_turn" Unit_sync;
    utc "exec/src/lib_tests.rs" "runtime_warnings_are_filtered_to_the_primary_thread" Unit_sync;
    utc "exec/src/lib_tests.rs" "cloud_exec_emits_only_the_first_start_for_the_admitted_turn" Unit_sync;
    utc "exec/src/lib_tests.rs" "resume_lookup_model_providers_filters_only_last_lookup" Unit_async;
    utc "exec/src/lib_tests.rs" "turn_items_for_thread_returns_matching_turn_items" Unit_sync;
    utc "exec/src/lib_tests.rs" "should_backfill_turn_completed_items_backfills_persisted_summaries_only" Unit_sync;
    utc "exec/src/lib_tests.rs" "canceled_mcp_server_elicitation_response_uses_cancel_action" Unit_sync;
    utc "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_review_policy_is_manual_only" Unit_async;
    utc "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_auto_review_is_enabled" Unit_async;
    utc "exec/src/lib_tests.rs" "thread_resume_params_only_include_explicit_approval_overrides" Unit_async;
    utc "exec/src/lib_tests.rs" "named_and_legacy_permissions_preserve_managed_fallbacks" Unit_async;
    utc "exec/src/lib_tests.rs" "thread_start_params_match_history_to_persistence" Unit_async;
    utc "exec/src/lib_tests.rs" "thread_lifecycle_params_preserve_hook_trust_bypass" Unit_async;
    utc "exec/src/lib_tests.rs" "active_profile_selection_uses_profile_id_only" Unit_sync;
    utc "exec/src/lib_tests.rs" "thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile" Unit_async;
    utc "exec/src/lib_tests.rs" "session_configured_from_thread_response_uses_live_permissions_and_review_policy" Unit_sync;
    utc "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_thread_source" Unit_sync;
    utc "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_parent_thread_id" Unit_sync;
    utc "exec/src/main_tests.rs" "top_cli_parses_resume_prompt_after_config_flag" Unit_sync;
    utc "exec/src/main_tests.rs" "rejects_unknown_root_override_even_with_resume_overrides" Unit_sync;
    utc "exec/src/remote_tests.rs" "cloud_exec_only_replaces_output_after_recovering_the_completed_turn" Unit_async;
  ]

let unit_test_file_count = List.length unit_test_files
let unit_test_case_count = List.length unit_test_cases

let unit_test_total_declared =
  List.fold_left (fun acc f -> acc + f.utf_tests) 0 unit_test_files

let unit_tests_in_file path =
  List.filter (fun c -> c.utc_file = path) unit_test_cases

let unit_test_kind_count kind =
  List.length (List.filter (fun c -> c.utc_kind = kind) unit_test_cases)

let unit_tests_in_tree prefix =
  List.filter
    (fun c ->
      let lp = String.length prefix in
      String.length c.utc_file >= lp
      && String.sub c.utc_file 0 lp = prefix)
    unit_test_cases

let unit19_goldens_check () =
  [
    ("49 unit-test files", unit_test_file_count = 49);
    ("447 unit tests inventoried", unit_test_case_count = 447);
    ( "declared per-file counts sum to inventory",
      unit_test_total_declared = unit_test_case_count );
    ("359 sync unit tests", unit_test_kind_count Unit_sync = 359);
    ("87 tokio unit tests", unit_test_kind_count Unit_async = 87);
    ( "1 start_paused unit test",
      unit_test_kind_count Unit_async_paused = 1 );
    ( "per-file inventory matches declared count",
      List.for_all
        (fun f ->
          List.length (unit_tests_in_file f.utf_path) = f.utf_tests)
        unit_test_files );
    ( "every case file is a declared file",
      List.for_all
        (fun c ->
          List.exists (fun f -> f.utf_path = c.utc_file) unit_test_files)
        unit_test_cases );
  ]
