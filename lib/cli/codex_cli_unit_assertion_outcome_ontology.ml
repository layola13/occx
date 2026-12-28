(* Cli upstream unit-test outcome ontology
   (2026-12-24, completeness deepening round; upstream
   52baeae).

   The assertion registry rows and the arm recheck pin
   what each of the 447 unit tests asserts, but the
   failure-channel ontology around the asserts was only
   shallow: aggregate idiom totals in prose, the
   41 Result-returning cases as a count, panic! as a
   count.  This module transcribes that ontology 1:1
   per case, re-extracted independently from the
   upstream bodies (string/comment/raw-string aware):

   - return class of the test fn itself: unit 406,
     anyhow::Result 31, io::Result 8, plain Result 2.
     A returned Err is a failure channel distinct from
     any assert arm.
   - outcome-idiom sequence in body order:
     E = .expect( (358), e = .expect_err( (46),
     U = .unwrap( (90), u = .unwrap_err( (16),
     R = .is_err( (23), O = .is_ok( (4),
     P = panic!( (42 in 34 bodies, always the
     mismatch/unreachable arm of a match).
     246 cases carry at least one idiom,
     201 carry none (pure assert-arm cases);
     75 cases exercise an explicit error channel
     (expect_err/unwrap_err/is_err/is_ok).
   - upstream start line of the #[test] attribute, so
     every registry row is anchored to its exact
     52baeae location across the 49 files.

   Goldens cross-check the row set against both the
   assertion registry and the arm-recheck rows (exact
   set equality), and pin every aggregate above, so
   the three transcriptions cannot drift apart.

   Reuse: ococ has no codex unit-test surface; nothing
   carried verbatim per lion criterion, no link to
   ocaml_opencode_lib.  New-write share: 100% (outcome
   data is upstream semantics copied 1:1). *)

type return_class =
  | Unit_return
  | Anyhow_result
  | Io_result
  | Plain_result

type outcome_idiom =
  | Expect_ok
  | Expect_err
  | Unwrap_ok
  | Unwrap_err
  | Is_err
  | Is_ok
  | Panic_arm

type outcome_case = {
  oc_file : string;
  oc_name : string;
  oc_return : return_class;
  oc_line : int; (* #[test] attribute line, upstream 52baeae *)
  oc_idioms : string; (* E/e/U/u/R/O/P in body order *)
}

let oc file name ret line idioms =
  {
    oc_file = file;
    oc_name = name;
    oc_return = ret;
    oc_line = line;
    oc_idioms = idioms;
  }

(* All 447 cases, upstream file order. *)
let outcome_cases =
  [
    (* arg0/src/janitor_tests.rs *)
    oc "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_lock_error" Io_result 15 "ER";
    oc "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_removal_error" Io_result 45 "EER";
    oc "arg0/src/janitor_tests.rs" "janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" Io_result 81 "";
    (* arg0/src/lib.rs *)
    oc "arg0/src/lib.rs" "windows_batch_alias_preserves_unicode_executable_paths" Anyhow_result 668 "";
    oc "arg0/src/lib.rs" "windows_batch_alias_preserves_cross_volume_executable_paths" Unit_return 700 "";
    oc "arg0/src/lib.rs" "linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias" Io_result 711 "";
    oc "arg0/src/lib.rs" "path_env_can_prepend_package_path_before_arg0_alias_dir" Anyhow_result 733 "E";
    oc "arg0/src/lib.rs" "temporary_codex_home_warning_explains_how_to_fix_path" Unit_return 755 "e";
    oc "arg0/src/lib.rs" "package_path_survives_arg0_alias_setup_failure" Anyhow_result 766 "EE";
    oc "arg0/src/lib.rs" "run_main_with_arg0_guard_keeps_aliases_alive_until_main_returns" Anyhow_result 801 "";
    oc "arg0/src/lib.rs" "helper_cleanup_is_isolated_from_other_platforms_and_legacy_clients" Io_result 842 "";
    oc "arg0/src/lib.rs" "janitor_skips_dirs_without_lock_file" Io_result 885 "";
    oc "arg0/src/lib.rs" "janitor_skips_dirs_with_held_lock" Io_result 897 "";
    oc "arg0/src/lib.rs" "janitor_removes_dirs_with_unlocked_lock" Io_result 911 "";
    (* cli/src/bin/logs_client.rs *)
    oc "cli/src/bin/logs_client.rs" "log_level_threshold_includes_more_severe_levels" Unit_return 387 "";
    oc "cli/src/bin/logs_client.rs" "log_level_rejects_aliases_and_unknown_values" Unit_return 405 "RRR";
    oc "cli/src/bin/logs_client.rs" "log_level_accepts_canonical_values_case_insensitively" Unit_return 412 "E";
    oc "cli/src/bin/logs_client.rs" "direct_db_skips_codex_home_config" Unit_return 421 "EEEEE";
    oc "cli/src/bin/logs_client.rs" "direct_db_preserves_non_utf8_path" Unit_return 446 "EEE";
    (* cli/src/config_override_args_tests.rs *)
    oc "cli/src/config_override_args_tests.rs" "retired_command_names_require_an_explicit_root_prompt" Unit_return 11 "uE";
    oc "cli/src/config_override_args_tests.rs" "preserves_scoped_overrides_and_forwarded_arguments" Unit_return 31 "EEPPE";
    oc "cli/src/config_override_args_tests.rs" "fork_keeps_explicit_overrides_in_a_single_prefix_for_usage_counting" Unit_return 82 "EEEP";
    oc "cli/src/config_override_args_tests.rs" "app_server_sets_the_allowed_login_method_at_startup" Anyhow_result 115 "PE";
    oc "cli/src/config_override_args_tests.rs" "legacy_daemon_can_replay_saved_toggles_on_the_control_socket" Unit_return 150 "UPO";
    oc "cli/src/config_override_args_tests.rs" "conflicting_approvals_reviewer_choices_across_scopes" Unit_return 170 "u";
    (* cli/src/daemon_install_tests.rs *)
    oc "cli/src/daemon_install_tests.rs" "running_daemon_replacement_prompt" Unit_return 3 "";
    (* cli/src/daemon_update_tests.rs *)
    oc "cli/src/daemon_update_tests.rs" "package_update_runs_outside_the_project" Anyhow_result 12 "";
    oc "cli/src/daemon_update_tests.rs" "daemon_handoff_uses_selected_executable_and_propagates_failure" Anyhow_result 107 "u";
    (* cli/src/debug_sandbox.rs *)
    oc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_active_permission_profiles" Anyhow_result 968 "";
    oc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_config_profile_loader_overrides" Anyhow_result 1031 "E";
    oc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_legacy_sandbox_mode" Anyhow_result 1098 "";
    oc "cli/src/debug_sandbox.rs" "debug_sandbox_defaults_legacy_configs_to_read_only" Anyhow_result 1170 "";
    oc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_builtin_permission_profile" Anyhow_result 1212 "";
    oc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_cloud_managed_permission_profile" Anyhow_result 1249 "";
    oc "cli/src/debug_sandbox.rs" "debug_sandbox_ignores_cloud_managed_permission_profiles_by_default" Anyhow_result 1293 "";
    oc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_named_permission_profile" Anyhow_result 1335 "";
    oc "cli/src/debug_sandbox.rs" "debug_sandbox_uses_explicit_cwd" Anyhow_result 1379 "";
    (* cli/src/debug_sandbox/cloud_config_tests.rs *)
    oc "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend" Plain_result 39 "Ee";
    oc "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_state_skips_cloud_bootstrap" Plain_result 165 "P";
    (* cli/src/debug_sandbox/pid_tracker.rs *)
    oc "cli/src/debug_sandbox/pid_tracker.rs" "pid_is_alive_detects_current_process" Unit_return 284 "";
    oc "cli/src/debug_sandbox/pid_tracker.rs" "list_child_pids_includes_spawned_child" Unit_return 291 "E";
    oc "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_spawned_children" Unit_return 318 "EE";
    oc "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_bash_subshell_descendants" Unit_return 346 "EEUE";
    (* cli/src/desktop_app/mac.rs *)
    oc "cli/src/desktop_app/mac.rs" "finds_chatgpt_app_with_codex_bundle_identifier" Unit_return 375 "E";
    oc "cli/src/desktop_app/mac.rs" "ignores_classic_chatgpt_app" Unit_return 387 "E";
    oc "cli/src/desktop_app/mac.rs" "rejects_unsigned_app_with_codex_bundle_identifier" Unit_return 400 "Ee";
    oc "cli/src/desktop_app/mac.rs" "rejects_valid_signature_without_openai_signing_identity" Unit_return 417 "EEEEEEEe";
    oc "cli/src/desktop_app/mac.rs" "refuses_to_launch_unsigned_existing_codex_app" Unit_return 458 "Ee";
    oc "cli/src/desktop_app/mac.rs" "parses_mount_point_from_tab_separated_hdiutil_output" Unit_return 475 "";
    oc "cli/src/desktop_app/mac.rs" "parses_mount_point_with_spaces" Unit_return 484 "";
    oc "cli/src/desktop_app/mac.rs" "codex_new_thread_url_encodes_workspace_path" Unit_return 493 "E";
    (* cli/src/desktop_app/windows.rs *)
    oc "cli/src/desktop_app/windows.rs" "display_workspace_path_removes_windows_extended_prefix" Unit_return 94 "";
    oc "cli/src/desktop_app/windows.rs" "display_workspace_path_preserves_unc_prefix" Unit_return 102 "";
    oc "cli/src/desktop_app/windows.rs" "display_workspace_path_leaves_regular_paths_unchanged" Unit_return 110 "";
    oc "cli/src/desktop_app/windows.rs" "codex_new_thread_url_encodes_windows_workspace_path" Unit_return 118 "";
    oc "cli/src/desktop_app/windows.rs" "codex_new_thread_url_preserves_verbatim_workspace_path" Unit_return 126 "";
    (* cli/src/doctor.rs *)
    oc "cli/src/doctor.rs" "overall_status_prefers_fail" Unit_return 3270 "";
    oc "cli/src/doctor.rs" "websocket_probe_human_output" Unit_return 3279 "";
    oc "cli/src/doctor.rs" "websocket_error_detail_preserves_categories_without_wire_values" Unit_return 3361 "";
    oc "cli/src/doctor.rs" "run_sync_check_notifies_progress" Unit_return 3455 "";
    oc "cli/src/doctor.rs" "run_async_check_notifies_progress" Unit_return 3471 "";
    oc "cli/src/doctor.rs" "startup_warning_counts_group_known_sources" Unit_return 3488 "";
    oc "cli/src/doctor.rs" "config_overrides_from_interactive_preserves_global_options" Unit_return 3513 "";
    oc "cli/src/doctor.rs" "redacted_json_report_structures_and_sanitizes_details" Unit_return 3556 "EE";
    oc "cli/src/doctor.rs" "mcp_check_ignores_disabled_servers" Unit_return 3662 "E";
    oc "cli/src/doctor.rs" "mcp_check_warns_for_optional_http_reachability" Unit_return 3694 "EU";
    oc "cli/src/doctor.rs" "mcp_check_reports_both_missing_token_and_unreachable_url" Unit_return 3717 "EU";
    oc "cli/src/doctor.rs" "mcp_check_fails_required_remote_stdio_env_var" Unit_return 3734 "EE";
    oc "cli/src/doctor.rs" "mcp_check_does_not_probe_environment_stdio_on_the_host" Unit_return 3762 "E";
    oc "cli/src/doctor.rs" "provider_specific_auth_allows_non_openai_provider_without_env_key" Unit_return 3782 "E";
    oc "cli/src/doctor.rs" "provider_specific_auth_fails_when_provider_env_key_is_missing" Unit_return 3800 "E";
    oc "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_api_key" Unit_return 3822 "";
    oc "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_chatgpt_tokens" Unit_return 3842 "";
    oc "cli/src/doctor.rs" "stored_auth_validation_handles_personal_access_token" Unit_return 3864 "";
    oc "cli/src/doctor.rs" "provider_reachability_mode_uses_api_key_auth" Unit_return 3888 "";
    oc "cli/src/doctor.rs" "provider_reachability_uses_active_provider_endpoint" Unit_return 3959 "";
    oc "cli/src/doctor.rs" "provider_reachability_adds_models_route_probe_for_openai_compatible_base_urls" Unit_return 3984 "";
    oc "cli/src/doctor.rs" "provider_reachability_skips_route_probe_for_bedrock" Unit_return 4022 "";
    oc "cli/src/doctor.rs" "provider_reachability_api_key_does_not_require_chatgpt" Unit_return 4037 "";
    oc "cli/src/doctor.rs" "provider_reachability_chatgpt_uses_inference_endpoint" Unit_return 4060 "";
    oc "cli/src/doctor.rs" "provider_reachability_outcome_reports_required_failures" Unit_return 4073 "";
    oc "cli/src/doctor.rs" "provider_reachability_route_404_fails_bad_base_url_path" Unit_return 4091 "EEE";
    oc "cli/src/doctor.rs" "provider_reachability_route_401_keeps_reachability_ok" Unit_return 4132 "EEE";
    oc "cli/src/doctor.rs" "rollout_stats_details_count_plain_and_compressed_files" Unit_return 4168 "EEEEEEEEEE";
    oc "cli/src/doctor.rs" "http_probe_treats_http_status_as_reachable" Unit_return 4219 "EEEEE";
    oc "cli/src/doctor.rs" "mcp_http_probe_falls_back_to_get_when_head_times_out" Unit_return 4242 "EEEEEEEEEE";
    oc "cli/src/doctor.rs" "mcp_check_fails_required_missing_stdio_command" Unit_return 4291 "EU";
    oc "cli/src/doctor.rs" "mcp_check_skips_host_path_checks_for_remote_stdio" Unit_return 4317 "E";
    oc "cli/src/doctor.rs" "mcp_check_validates_remote_stdio_cwd" Unit_return 4342 "EE";
    oc "cli/src/doctor.rs" "read_probe_file_rejects_unreadable_file" Unit_return 4382 "EEEEEER";
    oc "cli/src/doctor.rs" "executable_path_exists_rejects_non_executable_file" Unit_return 4405 "EEEEREE";
    oc "cli/src/doctor.rs" "should_enable_color_respects_terminal_inputs" Unit_return 4428 "";
    oc "cli/src/doctor.rs" "terminal_check_dumb_requires_interactive_stream" Unit_return 4499 "";
    oc "cli/src/doctor.rs" "terminal_check_warns_for_narrow_terminal" Unit_return 4553 "";
    oc "cli/src/doctor.rs" "terminal_check_warns_for_declared_narrow_terminal" Unit_return 4572 "";
    oc "cli/src/doctor.rs" "terminal_check_warns_for_non_utf8_locale" Unit_return 4588 "";
    oc "cli/src/doctor.rs" "terminal_check_prioritizes_unreadable_terminfo_over_warnings" Unit_return 4607 "E";
    oc "cli/src/doctor.rs" "terminal_check_reports_remote_indicators_as_present_only" Unit_return 4653 "";
    oc "cli/src/doctor.rs" "terminal_check_includes_windows_console_details" Unit_return 4673 "";
    oc "cli/src/doctor.rs" "terminal_check_allows_missing_tmux_details" Unit_return 4689 "";
    oc "cli/src/doctor.rs" "color_output_summary_reports_disabled_reasons" Unit_return 4700 "";
    (* cli/src/doctor/auth_tests.rs *)
    oc "cli/src/doctor/auth_tests.rs" "auth_check_reports_authenticated_workload_identity_without_stored_credentials" Unit_return 12 "EEE";
    (* cli/src/doctor/background.rs *)
    oc "cli/src/doctor/background.rs" "not_running_background_server_stays_ok_without_version" Unit_return 258 "E";
    oc "cli/src/doctor/background.rs" "running_background_server_reports_app_server_version" Unit_return 276 "";
    oc "cli/src/doctor/background.rs" "failed_version_probe_reports_unavailable" Unit_return 289 "E";
    oc "cli/src/doctor/background.rs" "configured_updates_and_missing_updater_record_are_visible" Unit_return 315 "EEE";
    oc "cli/src/doctor/background.rs" "invalid_settings_are_not_reported_as_effective" Unit_return 347 "EE";
    (* cli/src/doctor/desktop/macos_security_tests.rs *)
    oc "cli/src/doctor/desktop/macos_security_tests.rs" "only_matching_enforced_apple_security_events_are_failures" Unit_return 11 "";
    oc "cli/src/doctor/desktop/macos_security_tests.rs" "gatekeeper_failures_require_actionable_security_evidence" Unit_return 37 "";
    oc "cli/src/doctor/desktop/macos_security_tests.rs" "exhaustion_and_unavailable_history_have_actionable_warnings" Unit_return 52 "";
    (* cli/src/doctor/desktop/windows_security_tests.rs *)
    oc "cli/src/doctor/desktop/windows_security_tests.rs" "an_unavailable_reader_is_not_reported_as_clean" Unit_return 10 "";
    oc "cli/src/doctor/desktop/windows_security_tests.rs" "every_source_distinguishes_audits_from_blocks" Unit_return 15 "";
    oc "cli/src/doctor/desktop/windows_security_tests.rs" "defender_distinguishes_detection_and_remediation" Unit_return 32 "";
    oc "cli/src/doctor/desktop/windows_security_tests.rs" "only_trusted_codex_executables_are_reported" Unit_return 48 "";
    oc "cli/src/doctor/desktop/windows_security_tests.rs" "evidence_is_bounded_redacted_and_correctly_classified" Unit_return 62 "U";
    (* cli/src/doctor/desktop_tests.rs *)
    oc "cli/src/doctor/desktop_tests.rs" "current_desktop_session_reports_the_latest_local_handshake" Unit_return 12 "E";
    oc "cli/src/doctor/desktop_tests.rs" "failed_handshake_does_not_expose_sensitive_log_fields" Unit_return 37 "EU";
    oc "cli/src/doctor/desktop_tests.rs" "handshake_failure_in_the_middle_of_a_log_segment_is_detected" Unit_return 57 "E";
    oc "cli/src/doctor/desktop_tests.rs" "stopped_desktop_does_not_report_a_failure" Unit_return 74 "E";
    (* cli/src/doctor/disk_tests.rs *)
    oc "cli/src/doctor/disk_tests.rs" "disk_capacity_is_reported_without_loaded_configuration" Unit_return 15 "";
    oc "cli/src/doctor/disk_tests.rs" "disk_capacity_thresholds_produce_complete_diagnostics" Unit_return 29 "U";
    oc "cli/src/doctor/disk_tests.rs" "disk_measurement_errors_produce_complete_warning_diagnostics" Unit_return 103 "U";
    oc "cli/src/doctor/disk_tests.rs" "nonexistent_relative_codex_home_uses_current_directory_capacity" Unit_return 143 "U";
    (* cli/src/doctor/filesystem_paths_tests.rs *)
    oc "cli/src/doctor/filesystem_paths_tests.rs" "deduplicates_literal_paths_without_expanding_globs_or_special_paths" Unit_return 22 "UUUU";
    oc "cli/src/doctor/filesystem_paths_tests.rs" "attributes_paths_inherited_through_managed_profiles_to_their_config_layer" Unit_return 91 "UUUUUUUU";
    oc "cli/src/doctor/filesystem_paths_tests.rs" "returns_when_a_probe_process_does_not_exit" Unit_return 198 "U";
    oc "cli/src/doctor/filesystem_paths_tests.rs" "blocked_probe_fixture" Unit_return 214 "";
    oc "cli/src/doctor/filesystem_paths_tests.rs" "attributes_home_relative_subtree_paths_to_their_config_layer" Unit_return 220 "UUUUU";
    oc "cli/src/doctor/filesystem_paths_tests.rs" "excludes_scoped_origins_replaced_by_a_scalar_grant" Unit_return 251 "UUUUU";
    (* cli/src/doctor/git.rs *)
    oc "cli/src/doctor/git.rs" "warns_when_git_repo_has_no_git_executable" Unit_return 120 "";
    oc "cli/src/doctor/git.rs" "reports_git_candidates_and_repo_metadata" Unit_return 134 "";
    (* cli/src/doctor/network_tests.rs *)
    oc "cli/src/doctor/network_tests.rs" "provider_reachability_rejects_proxy_authentication_challenges" Unit_return 12 "";
    (* cli/src/doctor/output.rs *)
    oc "cli/src/doctor/output.rs" "render_human_report_includes_details_by_default_without_color" Unit_return 1352 "";
    oc "cli/src/doctor/output.rs" "render_human_report_snapshot_covers_environment_rows" Unit_return 1415 "EUU";
    oc "cli/src/doctor/output.rs" "render_human_report_supports_summary_output_without_color" Unit_return 1496 "";
    oc "cli/src/doctor/output.rs" "render_human_report_includes_threads_row_in_environment" Unit_return 1543 "E";
    oc "cli/src/doctor/output.rs" "render_human_report_includes_memories_db_in_state_health_summary" Unit_return 1565 "";
    oc "cli/src/doctor/output.rs" "render_human_report_supports_ascii_output" Unit_return 1596 "";
    oc "cli/src/doctor/output.rs" "render_human_report_includes_redacted_details" Unit_return 1651 "";
    oc "cli/src/doctor/output.rs" "render_human_report_explains_terminal_warning_issue" Unit_return 1665 "";
    oc "cli/src/doctor/output.rs" "render_human_report_promotes_notes_without_changing_statuses" Unit_return 1704 "";
    oc "cli/src/doctor/output.rs" "render_human_report_expands_feature_flags_with_all" Unit_return 1782 "";
    oc "cli/src/doctor/output.rs" "detail_value_colors_inline_statuses_and_low_signal_values" Unit_return 1811 "";
    oc "cli/src/doctor/output.rs" "update_note_emphasizes_available_version_and_dims_context" Unit_return 1826 "";
    oc "cli/src/doctor/output.rs" "redact_detail_distinguishes_database_paths_from_field_labels" Unit_return 1837 "";
    oc "cli/src/doctor/output.rs" "redact_detail_sanitizes_urls" Unit_return 1858 "";
    oc "cli/src/doctor/output.rs" "redact_detail_sanitizes_secret_url_path_segments" Unit_return 1870 "";
    oc "cli/src/doctor/output.rs" "redact_detail_preserves_env_var_names" Unit_return 1880 "";
    oc "cli/src/doctor/output.rs" "redact_detail_preserves_missing_env_diagnostics" Unit_return 1888 "";
    oc "cli/src/doctor/output.rs" "missing_env_diagnostics_in_json_and_text" Unit_return 1925 "U";
    oc "cli/src/doctor/output.rs" "redact_detail_preserves_secret_presence_booleans" Unit_return 1955 "";
    oc "cli/src/doctor/output.rs" "render_human_report_can_emit_color" Unit_return 1967 "";
    oc "cli/src/doctor/output.rs" "copyable_items_use_check_status" Unit_return 1981 "";
    (* cli/src/doctor/progress.rs *)
    oc "cli/src/doctor/progress.rs" "progress_is_quiet_for_json" Unit_return 104 "";
    oc "cli/src/doctor/progress.rs" "progress_is_quiet_for_non_tty" Unit_return 113 "";
    oc "cli/src/doctor/progress.rs" "progress_is_quiet_for_dumb_terminal" Unit_return 122 "";
    oc "cli/src/doctor/progress.rs" "progress_is_shown_for_human_tty_output" Unit_return 131 "";
    (* cli/src/doctor/sandbox_tests.rs *)
    oc "cli/src/doctor/sandbox_tests.rs" "reports_missing_linux_sandbox_helper" Unit_return 8 "EE";
    oc "cli/src/doctor/sandbox_tests.rs" "reports_refresh_failure_after_setup_completed" Unit_return 28 "EEEEEEE";
    oc "cli/src/doctor/sandbox_tests.rs" "rejects_oversized_setup_failure_reports" Unit_return 93 "EEEE";
    oc "cli/src/doctor/sandbox_tests.rs" "reports_malformed_setup_failure_reports" Unit_return 134 "EEEEEE";
    (* cli/src/doctor/security_tests.rs *)
    oc "cli/src/doctor/security_tests.rs" "no_endpoint_products_require_no_remediation" Unit_return 8 "";
    oc "cli/src/doctor/security_tests.rs" "unavailable_endpoint_inspection_does_not_require_remediation" Unit_return 17 "";
    oc "cli/src/doctor/security_tests.rs" "each_endpoint_product_requires_vendor_specific_app_exclusions" Unit_return 28 "EEE";
    oc "cli/src/doctor/security_tests.rs" "multiple_endpoint_products_each_get_distinct_guidance" Unit_return 135 "";
    oc "cli/src/doctor/security_tests.rs" "endpoint_product_guidance_preserves_structured_json_contract" Unit_return 159 "E";
    oc "cli/src/doctor/security_tests.rs" "detected_products_preserve_partial_inspection_visibility" Unit_return 173 "";
    (* cli/src/doctor/system.rs *)
    oc "cli/src/doctor/system.rs" "system_check_reports_os_language_locale_editor_and_pager_env" Unit_return 111 "";
    oc "cli/src/doctor/system.rs" "system_check_handles_missing_os_language" Unit_return 154 "";
    (* cli/src/doctor/thread_inventory.rs *)
    oc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ok_when_rollouts_match_db" Unit_return 753 "";
    oc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_warns_for_missing_stale_and_mismatched_rows" Unit_return 796 "E";
    oc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_metadata_id_when_filename_and_db_disagree" Unit_return 855 "EEEPEE";
    oc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_invalid_utf8_after_session_metadata" Unit_return 891 "EE";
    oc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_matches_compressed_rollouts_to_canonical_db_paths" Unit_return 916 "";
    oc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_prefers_plain_rollout_over_compressed_sibling" Unit_return 950 "";
    oc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_compressed_metadata_id_and_legacy_filename_fallback" Unit_return 974 "EEEPEEE";
    oc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_reports_corrupt_compressed_rollout_without_stale_row" Unit_return 1030 "EEE";
    oc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_compression_temp_files" Unit_return 1059 "EEE";
    oc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_falls_back_for_legacy_non_meta_record" Unit_return 1081 "EEE";
    oc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_after_pre_header_record" Unit_return 1107 "EEEPEE";
    oc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_at_header_line_limit" Unit_return 1141 "EEEPEE";
    oc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_stops_after_legacy_header_line_limit" Unit_return 1182 "EE";
    oc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_rejects_unusable_headers" Unit_return 1208 "EEEEE";
    oc "cli/src/doctor/thread_inventory.rs" "source_category_coarsens_structured_sources" Unit_return 1410 "";
    oc "cli/src/doctor/thread_inventory.rs" "count_summary_caps_distinct_values" Unit_return 1425 "";
    (* cli/src/doctor/title.rs *)
    oc "cli/src/doctor/title.rs" "terminal_title_reports_default_items_and_git_project_name" Unit_return 232 "";
    oc "cli/src/doctor/title.rs" "terminal_title_reports_disabled_configuration" Unit_return 261 "";
    oc "cli/src/doctor/title.rs" "terminal_title_reports_project_config_fallback" Unit_return 288 "";
    oc "cli/src/doctor/title.rs" "terminal_title_accepts_configured_items" Unit_return 312 "";
    oc "cli/src/doctor/title.rs" "terminal_title_omits_project_when_project_item_is_not_selected" Unit_return 332 "";
    oc "cli/src/doctor/title.rs" "terminal_title_warns_for_invalid_configured_items" Unit_return 352 "";
    oc "cli/src/doctor/title.rs" "terminal_title_warns_when_all_configured_items_are_invalid" Unit_return 386 "";
    oc "cli/src/doctor/title.rs" "terminal_title_project_value_uses_tui_truncation_shape" Unit_return 407 "";
    (* cli/src/doctor/updates.rs *)
    oc "cli/src/doctor/updates.rs" "version_http_probe_decodes_json_and_rejects_invalid_responses" Unit_return 502 "R";
    oc "cli/src/doctor/updates.rs" "macos_update_probe_uses_the_persisted_production_appcast_feed" Unit_return 570 "EEE";
    oc "cli/src/doctor/updates.rs" "macos_staged_updates_require_a_newer_matching_extracted_bundle" Unit_return 609 "EEEE";
    oc "cli/src/doctor/updates.rs" "windows_store_updates_compare_all_four_production_build_components" Unit_return 642 "UUUR";
    oc "cli/src/doctor/updates.rs" "is_newer_compares_plain_semver" Unit_return 680 "";
    oc "cli/src/doctor/updates.rs" "update_action_labels_install_contexts" Unit_return 687 "";
    (* cli/src/doctor/windows_dev_drive_tests.rs *)
    oc "cli/src/doctor/windows_dev_drive_tests.rs" "the_windows_system_volume_is_not_a_dev_drive" Unit_return 8 "EE";
    (* cli/src/exec_args_tests.rs *)
    oc "cli/src/exec_args_tests.rs" "exec_help_documents_cyber_access_program" Unit_return 7 "e";
    (* cli/src/exec_server_args_tests.rs *)
    oc "cli/src/exec_server_args_tests.rs" "exec_server_help_documents_remote_options" Unit_return 7 "e";
    (* cli/src/login.rs *)
    oc "cli/src/login.rs" "config_server_device_code_prompt_shows_verification_url_and_code" Unit_return 825 "E";
    oc "cli/src/login.rs" "logout_config_server_rejects_an_in_progress_first_login" Anyhow_result 837 "EUe";
    oc "cli/src/login.rs" "logout_config_server_respects_local_network_policy" Anyhow_result 878 "ee";
    oc "cli/src/login.rs" "clears_existing_auth_before_login" Unit_return 923 "EEE";
    oc "cli/src/login.rs" "formats_long_key" Unit_return 951 "";
    oc "cli/src/login.rs" "short_key_returns_stars" Unit_return 957 "";
    (* cli/src/login_status_tests.rs *)
    oc "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_principal_workspace_and_email" Unit_return 7 "";
    oc "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_identity_without_email" Unit_return 23 "";
    oc "cli/src/login_status_tests.rs" "workload_identity_status_shows_api_service_account_and_project" Unit_return 38 "";
    (* cli/src/login_storage_tests.rs *)
    oc "cli/src/login_storage_tests.rs" "login_default_filter_records_sanitized_storage_fallback" Anyhow_result 11 "UUUuU";
    oc "cli/src/login_storage_tests.rs" "login_storage_error_displays_context_and_cause" Anyhow_result 67 "uuU";
    (* cli/src/main.rs *)
    oc "cli/src/main.rs" "interactive_tui_future_stays_bounded" Unit_return 2890 "";
    oc "cli/src/main.rs" "windows_update_command_resolution_ignores_relative_path_entries" Unit_return 2904 "EEEEEEEEEEEe";
    oc "cli/src/main.rs" "updater_http_client_factory_honors_respect_system_proxy" Unit_return 2949 "EEE";
    oc "cli/src/main.rs" "updater_http_client_factory_propagates_config_errors" Unit_return 2970 "e";
    oc "cli/src/main.rs" "updater_http_client_factory_enforces_application_requirements" Unit_return 2980 "EEEEEEO";
    oc "cli/src/main.rs" "profile_loader_overrides_use_explicit_codex_home" Anyhow_result 3137 "";
    oc "cli/src/main.rs" "profile_v2_is_rejected_for_config_management_subcommands" Unit_return 3153 "R";
    oc "cli/src/main.rs" "profile_v2_is_allowed_for_runtime_subcommands" Unit_return 3158 "EEEE";
    oc "cli/src/main.rs" "import_remains_an_interactive_prompt" Unit_return 3186 "E";
    oc "cli/src/main.rs" "profile_v2_rejects_non_plain_names_at_parse_time" Unit_return 3194 "R";
    oc "cli/src/main.rs" "worktree_flag_supports_interactive_exec_and_explicit_fork_positions" Unit_return 3201 "EO";
    oc "cli/src/main.rs" "worktree_flag_rejects_unsupported_session_and_management_commands" Unit_return 3236 "Ee";
    oc "cli/src/main.rs" "exec_resume_last_accepts_prompt_positional" Unit_return 3270 "EPP";
    oc "cli/src/main.rs" "exec_resume_accepts_output_flags_after_subcommand" Unit_return 3288 "EPP";
    oc "cli/src/main.rs" "dangerous_bypass_conflicts_with_approval_policy" Unit_return 3322 "e";
    oc "cli/src/main.rs" "approve_for_me_configures_interactive_mode" Unit_return 3335 "E";
    oc "cli/src/main.rs" "approve_for_me_help_explains_interactive_scope_and_hides_alias" Unit_return 3356 "";
    oc "cli/src/main.rs" "approve_for_me_defaults_propagate_from_root_to_exec" Unit_return 3369 "";
    oc "cli/src/main.rs" "later_exec_sandbox_partially_overrides_approve_for_me" Unit_return 3384 "";
    oc "cli/src/main.rs" "later_approve_for_me_overrides_root_exec_sandbox" Unit_return 3408 "";
    oc "cli/src/main.rs" "later_resume_approval_policy_partially_overrides_approve_for_me" Unit_return 3429 "U";
    oc "cli/src/main.rs" "approve_for_me_preserves_root_permissions_for_later_sessions" Unit_return 3456 "U";
    oc "cli/src/main.rs" "approve_for_me_conflicts_with_explicit_interactive_permissions" Unit_return 3489 "e";
    oc "cli/src/main.rs" "debug_prompt_input_parses_prompt_and_images" Unit_return 3519 "EP";
    oc "cli/src/main.rs" "debug_models_parses_bundled_flag" Unit_return 3545 "EP";
    oc "cli/src/main.rs" "responses_subcommand_is_not_registered" Unit_return 3560 "";
    oc "cli/src/main.rs" "queue_help_lists_supported_options" Unit_return 3576 "U";
    oc "cli/src/main.rs" "tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route" Unit_return 3593 "E";
    oc "cli/src/main.rs" "plugin_marketplace_help_uses_plugin_namespace" Unit_return 3609 "";
    oc "cli/src/main.rs" "plugin_marketplace_add_parses_under_plugin" Unit_return 3628 "E";
    oc "cli/src/main.rs" "plugin_marketplace_upgrade_parses_under_plugin" Unit_return 3637 "E";
    oc "cli/src/main.rs" "plugin_add_parses_under_plugin" Unit_return 3646 "E";
    oc "cli/src/main.rs" "plugin_list_parses_under_plugin" Unit_return 3661 "E";
    oc "cli/src/main.rs" "plugin_remove_parses_under_plugin" Unit_return 3670 "E";
    oc "cli/src/main.rs" "update_parses_as_update_subcommand" Unit_return 3685 "E";
    oc "cli/src/main.rs" "archive_merges_scoped_tui_flags" Unit_return 3691 "";
    oc "cli/src/main.rs" "delete_force_requires_uuid" Unit_return 3726 "Oe";
    oc "cli/src/main.rs" "sandbox_runs_launcher_executable" Unit_return 3738 "EP";
    oc "cli/src/main.rs" "sandbox_uninstall_respects_command_separator" Unit_return 3749 "EEP";
    oc "cli/src/main.rs" "sandbox_parses_permission_profile" Unit_return 3782 "EP";
    oc "cli/src/main.rs" "sandbox_parses_legacy_permissions_profile_alias" Unit_return 3803 "EP";
    oc "cli/src/main.rs" "sandbox_help_only_shows_singular_permission_profile" Unit_return 3824 "";
    oc "cli/src/main.rs" "sandbox_parses_permissions_profile_short_alias" Unit_return 3832 "EP";
    oc "cli/src/main.rs" "sandbox_parses_config_profile" Unit_return 3847 "EP";
    oc "cli/src/main.rs" "sandbox_rejects_explicit_profile_controls_without_profile" Unit_return 3862 "e";
    oc "cli/src/main.rs" "plugin_marketplace_remove_parses_under_plugin" Unit_return 3870 "E";
    oc "cli/src/main.rs" "marketplace_no_longer_parses_at_top_level" Unit_return 3879 "RRR";
    oc "cli/src/main.rs" "format_exit_messages_skips_zero_usage" Unit_return 3914 "";
    oc "cli/src/main.rs" "format_exit_messages_preserves_auth_env_through_tui_runner" Unit_return 3921 "U";
    oc "cli/src/main.rs" "format_exit_messages_includes_session_id_without_resume_hint" Unit_return 3948 "";
    oc "cli/src/main.rs" "format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint" Unit_return 3960 "U";
    oc "cli/src/main.rs" "format_exit_messages_includes_resume_hint_for_fatal_exit" Unit_return 3974 "";
    oc "cli/src/main.rs" "format_exit_messages_includes_resume_hint_without_color" Unit_return 3992 "";
    oc "cli/src/main.rs" "format_exit_messages_applies_color_when_enabled" Unit_return 4008 "";
    oc "cli/src/main.rs" "format_exit_messages_names_picker_item_when_thread_has_name" Unit_return 4025 "";
    oc "cli/src/main.rs" "format_exit_messages_colors_commands_and_thread_name" Unit_return 4040 "";
    oc "cli/src/main.rs" "resume_model_flag_applies_when_no_root_flags" Unit_return 4058 "";
    oc "cli/src/main.rs" "resume_and_fork_preserve_no_daemon" Unit_return 4069 "";
    oc "cli/src/main.rs" "resume_and_fork_preserve_no_alt_screen" Unit_return 4084 "";
    oc "cli/src/main.rs" "resume_picker_logic_none_and_not_last" Unit_return 4096 "";
    oc "cli/src/main.rs" "resume_picker_logic_last" Unit_return 4105 "";
    oc "cli/src/main.rs" "resume_last_accepts_prompt_positional" Unit_return 4114 "";
    oc "cli/src/main.rs" "resume_last_rejects_explicit_session_and_prompt" Unit_return 4129 "e";
    oc "cli/src/main.rs" "resume_picker_logic_with_session_id" Unit_return 4138 "";
    oc "cli/src/main.rs" "resume_with_session_id_accepts_prompt_positional" Unit_return 4147 "";
    oc "cli/src/main.rs" "resume_all_flag_sets_show_all" Unit_return 4158 "";
    oc "cli/src/main.rs" "resume_include_non_interactive_flag_sets_source_filter_override" Unit_return 4165 "";
    oc "cli/src/main.rs" "resume_merges_option_flags" Unit_return 4174 "";
    oc "cli/src/main.rs" "resume_merges_dangerously_bypass_flag" Unit_return 4231 "";
    oc "cli/src/main.rs" "resume_merges_bypass_hook_trust_flag" Unit_return 4247 "";
    oc "cli/src/main.rs" "fork_picker_logic_none_and_not_last" Unit_return 4259 "";
    oc "cli/src/main.rs" "fork_picker_logic_last" Unit_return 4268 "";
    oc "cli/src/main.rs" "fork_last_accepts_prompt_positional" Unit_return 4277 "";
    oc "cli/src/main.rs" "fork_last_rejects_explicit_session_and_prompt" Unit_return 4291 "e";
    oc "cli/src/main.rs" "fork_picker_logic_with_session_id" Unit_return 4300 "";
    oc "cli/src/main.rs" "fork_with_session_id_accepts_prompt_positional" Unit_return 4309 "";
    oc "cli/src/main.rs" "fork_all_flag_sets_show_all" Unit_return 4320 "";
    oc "cli/src/main.rs" "app_server_analytics_default_disabled_without_flag" Unit_return 4327 "";
    oc "cli/src/main.rs" "app_server_remote_control_startup_flag_enables_remote_control" Unit_return 4338 "";
    oc "cli/src/main.rs" "app_server_analytics_default_enabled_with_flag" Unit_return 4344 "";
    oc "cli/src/main.rs" "strict_config_parses_for_supported_commands" Unit_return 4351 "EEE";
    oc "cli/src/main.rs" "exec_server_forward_parses_shared_remote_options" Unit_return 4384 "E";
    oc "cli/src/main.rs" "exec_server_forward_requires_registration_and_destination" Unit_return 4413 "R";
    oc "cli/src/main.rs" "root_strict_config_is_supported_for_exec_server" Unit_return 4439 "EE";
    oc "cli/src/main.rs" "root_strict_config_is_rejected_for_unsupported_subcommands" Unit_return 4448 "EeEe";
    oc "cli/src/main.rs" "app_server_subcommands_reject_strict_config" Unit_return 4477 "e";
    oc "cli/src/main.rs" "reject_remote_flag_for_remote_control" Unit_return 4493 "EPe";
    oc "cli/src/main.rs" "remote_control_pair_parses" Unit_return 4512 "EP";
    oc "cli/src/main.rs" "remote_flag_parses_for_interactive_root" Unit_return 4521 "E";
    oc "cli/src/main.rs" "remote_auth_token_env_flag_parses_for_interactive_root" Unit_return 4528 "E";
    oc "cli/src/main.rs" "remote_flag_parses_for_resume_subcommand" Unit_return 4544 "EEP";
    oc "cli/src/main.rs" "agents_subcommand_accepts_remote_session_options" Unit_return 4557 "EP";
    oc "cli/src/main.rs" "reject_remote_mode_for_non_interactive_subcommands" Unit_return 4590 "e";
    oc "cli/src/main.rs" "reject_remote_auth_token_env_for_non_interactive_subcommands" Unit_return 4604 "e";
    oc "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_generate_internal_json_schema" Unit_return 4618 "e";
    oc "cli/src/main.rs" "app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport" Unit_return 4633 "E";
    oc "cli/src/main.rs" "app_server_rejects_invalid_code_mode_host_urls" Unit_return 4653 "e";
    oc "cli/src/main.rs" "app_server_listen_websocket_url_parses" Unit_return 4681 "E";
    oc "cli/src/main.rs" "app_server_listen_stdio_url_parses" Unit_return 4694 "";
    oc "cli/src/main.rs" "app_server_stdio_flag_parses" Unit_return 4704 "";
    oc "cli/src/main.rs" "app_server_stdio_flag_conflicts_with_listen" Unit_return 4710 "e";
    oc "cli/src/main.rs" "app_server_listen_unix_socket_url_parses" Unit_return 4723 "";
    oc "cli/src/main.rs" "app_server_listen_unix_socket_path_parses" Unit_return 4735 "E";
    oc "cli/src/main.rs" "app_server_listen_off_parses" Unit_return 4749 "";
    oc "cli/src/main.rs" "app_server_listen_invalid_url_fails_to_parse" Unit_return 4755 "R";
    oc "cli/src/main.rs" "app_server_proxy_subcommand_parses" Unit_return 4762 "";
    oc "cli/src/main.rs" "app_server_daemon_subcommands_parse" Unit_return 4773 "";
    oc "cli/src/main.rs" "app_server_proxy_sock_path_parses" Unit_return 4837 "PE";
    oc "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_proxy" Unit_return 4853 "e";
    oc "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_version" Unit_return 4865 "e";
    oc "cli/src/main.rs" "app_server_capability_token_flags_parse" Unit_return 4879 "";
    oc "cli/src/main.rs" "app_server_signed_bearer_flags_parse" Unit_return 4902 "";
    oc "cli/src/main.rs" "app_server_rejects_removed_insecure_non_loopback_flag" Unit_return 4934 "R";
    oc "cli/src/main.rs" "features_enable_parses_feature_name" Unit_return 4944 "EPP";
    oc "cli/src/main.rs" "features_disable_parses_feature_name" Unit_return 4957 "EPP";
    oc "cli/src/main.rs" "feature_toggles_known_features_generate_overrides" Unit_return 4970 "E";
    oc "cli/src/main.rs" "feature_toggles_accept_legacy_linux_sandbox_flag" Unit_return 4986 "E";
    oc "cli/src/main.rs" "feature_toggles_accept_removed_image_detail_original_flag" Unit_return 4999 "E";
    oc "cli/src/main.rs" "feature_toggles_accept_removed_enable_fanout_flag" Unit_return 5012 "E";
    oc "cli/src/main.rs" "feature_toggles_accept_removed_item_ids_flag" Unit_return 5022 "E";
    oc "cli/src/main.rs" "feature_toggles_unknown_feature_errors" Unit_return 5032 "e";
    oc "cli/src/main.rs" "strict_config_with_unknown_enable_errors" Unit_return 5044 "";
    oc "cli/src/main.rs" "strict_config_with_unknown_disable_errors" Unit_return 5050 "";
    oc "cli/src/main.rs" "strict_config_with_compound_enable_errors" Unit_return 5056 "";
    (* cli/src/marketplace_cmd.rs *)
    oc "cli/src/marketplace_cmd.rs" "sparse_paths_parse_before_or_after_source" Unit_return 544 "UUU";
    oc "cli/src/marketplace_cmd.rs" "upgrade_subcommand_parses_optional_marketplace_name" Unit_return 574 "UU";
    oc "cli/src/marketplace_cmd.rs" "remove_subcommand_parses_marketplace_name" Unit_return 583 "U";
    (* cli/src/mcp_cmd_tests.rs *)
    oc "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_is_redacted_in_parsed_command_debug" Unit_return 16 "EPE";
    oc "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_requires_url_and_client_id_without_disclosure" Unit_return 45 "e";
    oc "cli/src/mcp_cmd_tests.rs" "unrelated_edits_leave_admin_helper_grants_in_system_config" Anyhow_result 106 "U";
    oc "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_denies_initial_oauth_discovery_before_connect" Anyhow_result 184 "u";
    oc "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_discovers_when_policy_is_disabled" Anyhow_result 219 "E";
    oc "cli/src/mcp_cmd_tests.rs" "application_network_mcp_login_denies_even_an_allowed_mcp_server" Anyhow_result 249 "eu";
    oc "cli/src/mcp_cmd_tests.rs" "application_network_loader_denies_unlisted_destination_before_connect" Anyhow_result 296 "u";
    oc "cli/src/mcp_cmd_tests.rs" "application_network_loader_allows_listed_https_destination_to_connect" Anyhow_result 330 "R";
    oc "cli/src/mcp_cmd_tests.rs" "application_network_loader_rejects_malformed_managed_policy" Anyhow_result 365 "e";
    (* cli/src/mcp_login_tests.rs *)
    oc "cli/src/mcp_login_tests.rs" "callback_line_accepts_crlf_and_eof_after_input" Unit_return 8 "E";
    oc "cli/src/mcp_login_tests.rs" "callback_line_is_bounded_and_does_not_expose_input_in_errors" Unit_return 21 "Euuu";
    (* cli/src/plugin_cmd_tests.rs *)
    oc "cli/src/plugin_cmd_tests.rs" "plugin_list_treats_broken_pipe_as_success" Unit_return 36 "U";
    oc "cli/src/plugin_cmd_tests.rs" "plugin_list_preserves_other_output_errors" Unit_return 55 "uU";
    (* cli/src/remote_control_cmd.rs *)
    oc "cli/src/remote_control_cmd.rs" "remote_control_human_start_messages_use_server_name" Unit_return 633 "EEee";
    oc "cli/src/remote_control_cmd.rs" "remote_control_human_lines_include_foreground_stop_hint_only" Unit_return 667 "EE";
    oc "cli/src/remote_control_cmd.rs" "daemon_app_server_human_lines_include_path_and_version" Unit_return 686 "";
    oc "cli/src/remote_control_cmd.rs" "remote_control_json_output_marks_foreground_or_daemon" Unit_return 700 "EE";
    oc "cli/src/remote_control_cmd.rs" "remote_control_daemon_json_rejects_unstartable_status" Unit_return 740 "e";
    oc "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_labels_the_manual_code" Unit_return 753 "E";
    oc "cli/src/remote_control_cmd.rs" "remote_control_pairing_json_output_preserves_pairing_artifacts" Unit_return 765 "EE";
    oc "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_requires_manual_code" Unit_return 783 "e";
    oc "cli/src/remote_control_cmd.rs" "foreground_wait_aborts_app_server_on_stop_signal" Unit_return 796 "EEE";
    oc "cli/src/remote_control_cmd.rs" "foreground_start_wait_stops_before_ready" Unit_return 811 "EE";
    oc "cli/src/remote_control_cmd.rs" "foreground_start_wait_reports_app_server_exit_before_ready" Unit_return 833 "EP";
    (* cli/src/sandbox_setup.rs *)
    oc "cli/src/sandbox_setup.rs" "parses_managed_user_identity" Unit_return 169 "E";
    oc "cli/src/sandbox_setup.rs" "requires_explicit_user_identity" Unit_return 190 "e";
    oc "cli/src/sandbox_setup.rs" "requires_codex_home_for_managed_user" Unit_return 198 "e";
    oc "cli/src/sandbox_setup.rs" "parses_setup_from_sandbox_command_args" Unit_return 207 "EE";
    oc "cli/src/sandbox_setup.rs" "ignores_non_setup_sandbox_command_args" Unit_return 223 "E";
    (* cli/src/wsl_paths.rs *)
    oc "cli/src/wsl_paths.rs" "win_to_wsl_basic" Unit_return 42 "";
    oc "cli/src/wsl_paths.rs" "normalize_is_noop_on_unix_paths" Unit_return 55 "";
    (* exec/src/cli_tests.rs *)
    oc "exec/src/cli_tests.rs" "cloud_exec_rejects_unsupported_options_before_starting_a_thread" Unit_return 4 "UR";
    oc "exec/src/cli_tests.rs" "cloud_exec_keeps_explicit_effort_out_of_config_overrides" Unit_return 19 "UUUURR";
    oc "exec/src/cli_tests.rs" "resume_parses_prompt_after_global_flags" Unit_return 37 "P";
    oc "exec/src/cli_tests.rs" "resume_accepts_output_flags_after_subcommand" Unit_return 77 "P";
    oc "exec/src/cli_tests.rs" "fork_parses_prompt_after_global_flags" Unit_return 103 "P";
    oc "exec/src/cli_tests.rs" "parses_config_isolation_flags" Unit_return 133 "";
    oc "exec/src/cli_tests.rs" "approve_for_me_flag_applies_to_resume_when_passed_at_exec_root" Unit_return 146 "";
    oc "exec/src/cli_tests.rs" "approve_for_me_flag_conflicts_with_other_sandbox_modes" Unit_return 155 "e";
    oc "exec/src/cli_tests.rs" "worktree_flag_is_accepted_after_fork_subcommand" Unit_return 170 "E";
    oc "exec/src/cli_tests.rs" "worktree_flag_is_accepted_before_fork_subcommand" Unit_return 179 "E";
    oc "exec/src/cli_tests.rs" "prompt_options_require_a_local_exec_prompt_resume_or_fork" Unit_return 188 "u";
    oc "exec/src/cli_tests.rs" "reviewer_option_rejects_the_auto_review_preset" Unit_return 208 "UR";
    oc "exec/src/cli_tests.rs" "subagent_preference_follows_the_last_flag_on_local_prompts" Unit_return 222 "UU";
    oc "exec/src/cli_tests.rs" "subagent_flags_require_a_fresh_local_exec_prompt" Unit_return 240 "UR";
    (* exec/src/event_processor_with_human_output_tests.rs *)
    oc "exec/src/event_processor_with_human_output_tests.rs" "mcp_progress_prints_changed_messages_for_active_calls" Anyhow_result 35 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "turn_diff_notifications_render_only_changes" Anyhow_result 103 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_both_streams_are_terminals" Unit_return 215 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stdout_is_not_terminal" Unit_return 224 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stderr_is_not_terminal" Unit_return 233 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_missing" Unit_return 242 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "prints_final_tty_message_when_not_yet_rendered" Unit_return 250 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_tty_message_when_already_rendered" Unit_return 260 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_prefers_summary_when_raw_reasoning_is_hidden" Unit_return 270 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_uses_raw_content_when_enabled" Unit_return 281 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "summarizes_disabled_permission_profile_as_danger_full_access" Unit_return 292 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "summarizes_external_permission_profile" Unit_return 306 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_workspace_write_permission_profile" Unit_return 322 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_read_only_permission_profile" Unit_return 354 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "config_summary_entries_include_only_writable_workspace_roots" Unit_return 368 "EEEEEEE";
    oc "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_uses_latest_agent_message" Unit_return 434 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_falls_back_to_latest_plan" Unit_return 468 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_recovers_final_message_from_turn_items" Unit_return 489 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_overwrites_stale_final_message_from_turn_items" Unit_return 547 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_preserves_streamed_final_message_when_turn_items_are_empty" Unit_return 606 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "turn_failed_clears_stale_final_message" Unit_return 655 "";
    oc "exec/src/event_processor_with_human_output_tests.rs" "turn_interrupted_clears_stale_final_message" Unit_return 705 "";
    (* exec/src/event_processor_with_jsonl_output_tests.rs *)
    oc "exec/src/event_processor_with_jsonl_output_tests.rs" "failed_turn_does_not_overwrite_output_last_message_file" Unit_return 6 "EEEEE";
    oc "exec/src/event_processor_with_jsonl_output_tests.rs" "runtime_warning_emits_a_non_fatal_error_item" Unit_return 72 "";
    oc "exec/src/event_processor_with_jsonl_output_tests.rs" "raw_events_fill_gaps_without_duplicating_typed_items" Unit_return 100 "UU";
    oc "exec/src/event_processor_with_jsonl_output_tests.rs" "mcp_tool_call_result_preserves_meta_in_jsonl_event" Unit_return 181 "PPEE";
    (* exec/src/lib_tests.rs *)
    oc "exec/src/lib_tests.rs" "exec_default_stderr_filter_suppresses_otel_self_diagnostics" Unit_return 59 "EEE";
    oc "exec/src/lib_tests.rs" "exec_root_span_can_be_parented_from_trace_context" Unit_return 84 "E";
    oc "exec/src/lib_tests.rs" "builds_uncommitted_review_request" Unit_return 103 "E";
    oc "exec/src/lib_tests.rs" "builds_commit_review_request_with_title" Unit_return 124 "E";
    oc "exec/src/lib_tests.rs" "builds_custom_review_request_trims_prompt" Unit_return 148 "E";
    oc "exec/src/lib_tests.rs" "decode_prompt_bytes_strips_utf8_bom" Unit_return 171 "E";
    oc "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16le_bom" Unit_return 180 "E";
    oc "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16be_bom" Unit_return 190 "E";
    oc "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32le_bom" Unit_return 200 "e";
    oc "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32be_bom" Unit_return 218 "e";
    oc "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_invalid_utf8" Unit_return 236 "e";
    oc "exec/src/lib_tests.rs" "prompt_with_stdin_context_wraps_stdin_block" Unit_return 246 "";
    oc "exec/src/lib_tests.rs" "prompt_with_stdin_context_preserves_trailing_newline" Unit_return 256 "";
    oc "exec/src/lib_tests.rs" "lagged_event_warning_message_is_explicit" Unit_return 266 "";
    oc "exec/src/lib_tests.rs" "goal_updates_take_effect_in_turn_completion_order" Unit_return 274 "";
    oc "exec/src/lib_tests.rs" "mcp_progress_is_filtered_to_the_primary_turn" Unit_return 294 "";
    oc "exec/src/lib_tests.rs" "runtime_warnings_are_filtered_to_the_primary_thread" Unit_return 317 "";
    oc "exec/src/lib_tests.rs" "cloud_exec_emits_only_the_first_start_for_the_admitted_turn" Unit_return 376 "U";
    oc "exec/src/lib_tests.rs" "resume_lookup_model_providers_filters_only_last_lookup" Unit_return 393 "EEE";
    oc "exec/src/lib_tests.rs" "turn_items_for_thread_returns_matching_turn_items" Unit_return 429 "";
    oc "exec/src/lib_tests.rs" "should_backfill_turn_completed_items_backfills_persisted_summaries_only" Unit_return 527 "";
    oc "exec/src/lib_tests.rs" "canceled_mcp_server_elicitation_response_uses_cancel_action" Unit_return 556 "EEE";
    oc "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_review_policy_is_manual_only" Unit_return 582 "EEE";
    oc "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_auto_review_is_enabled" Unit_return 611 "EEE";
    oc "exec/src/lib_tests.rs" "thread_resume_params_only_include_explicit_approval_overrides" Unit_return 634 "EEEEE";
    oc "exec/src/lib_tests.rs" "named_and_legacy_permissions_preserve_managed_fallbacks" Unit_return 680 "EEEEEEEUUUEEe";
    oc "exec/src/lib_tests.rs" "thread_start_params_match_history_to_persistence" Unit_return 794 "EEE";
    oc "exec/src/lib_tests.rs" "thread_lifecycle_params_preserve_hook_trust_bypass" Unit_return 824 "EEEE";
    oc "exec/src/lib_tests.rs" "active_profile_selection_uses_profile_id_only" Unit_return 855 "";
    oc "exec/src/lib_tests.rs" "thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile" Unit_return 864 "EEEE";
    oc "exec/src/lib_tests.rs" "session_configured_from_thread_response_uses_live_permissions_and_review_policy" Unit_return 904 "E";
    oc "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_thread_source" Unit_return 924 "E";
    oc "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_parent_thread_id" Unit_return 938 "E";
    (* exec/src/main_tests.rs *)
    oc "exec/src/main_tests.rs" "top_cli_parses_resume_prompt_after_config_flag" Unit_return 4 "EP";
    oc "exec/src/main_tests.rs" "rejects_unknown_root_override_even_with_resume_overrides" Unit_return 41 "e";
    (* exec/src/remote_tests.rs *)
    oc "exec/src/remote_tests.rs" "cloud_exec_only_replaces_output_after_recovering_the_completed_turn" Anyhow_result 9 "UPUUPPUUUUUUUUUUUUUuu";
  ]

let idiom_of_char = function
  | 'E' -> Some Expect_ok
  | 'e' -> Some Expect_err
  | 'U' -> Some Unwrap_ok
  | 'u' -> Some Unwrap_err
  | 'R' -> Some Is_err
  | 'O' -> Some Is_ok
  | 'P' -> Some Panic_arm
  | _ -> None

let idioms_of_case c =
  List.filter_map idiom_of_char
    (List.init (String.length c.oc_idioms) (String.get c.oc_idioms))

let return_class_name = function
  | Unit_return -> "unit"
  | Anyhow_result -> "anyhow::Result"
  | Io_result -> "io::Result"
  | Plain_result -> "Result"

(* A case fails through a returned Err as well as
   through its assert arms iff it returns a Result. *)
let has_result_channel c = c.oc_return <> Unit_return

let has_error_channel c =
  String.exists
    (fun ch -> ch = 'e' || ch = 'u' || ch = 'R' || ch = 'O')
    c.oc_idioms

let has_panic_arm c = String.contains c.oc_idioms 'P'

let outcome_case_count = List.length outcome_cases

let idiom_count ch =
  List.fold_left
    (fun acc c ->
      acc
      + String.fold_left (fun n x -> if x = ch then n + 1 else n) 0
          c.oc_idioms)
    0 outcome_cases

let return_count ret =
  List.length (List.filter (fun c -> c.oc_return = ret) outcome_cases)

let key file name = file ^ "\x00" ^ name

let outcome_keys =
  List.sort String.compare
    (List.map (fun c -> key c.oc_file c.oc_name) outcome_cases)

let arm_keys = Codex_cli_unit_assertion_arm_recheck.arm_keys

let registry_keys =
  Codex_cli_unit_assertion_arm_recheck.registry_keys

let distinct_files =
  List.sort_uniq String.compare
    (List.map (fun c -> c.oc_file) outcome_cases)

let lines_strictly_increase_per_file =
  let rec go prev = function
    | [] -> true
    | c :: rest ->
        (match prev with
        | Some (f, l) when f = c.oc_file -> l < c.oc_line
        | _ -> true)
        && go (Some (c.oc_file, c.oc_line)) rest
  in
  go None outcome_cases

let unit_assertion_outcome_goldens_check () =
  [
    ("447 outcome cases", outcome_case_count = 447);
    ("49 files anchored", List.length distinct_files = 49);
    ( "outcome set equals arm-recheck set exactly",
      outcome_keys = arm_keys );
    ( "outcome set equals assertion registry exactly",
      outcome_keys = registry_keys );
    ("406 unit-return cases", return_count Unit_return = 406);
    ("31 anyhow::Result cases", return_count Anyhow_result = 31);
    ("8 io::Result cases", return_count Io_result = 8);
    ("2 plain Result cases", return_count Plain_result = 2);
    ( "41 result-channel cases",
      List.length (List.filter has_result_channel outcome_cases) = 41 );
    ("358 expect idioms", idiom_count 'E' = 358);
    ("46 expect_err idioms", idiom_count 'e' = 46);
    ("90 unwrap idioms", idiom_count 'U' = 90);
    ("16 unwrap_err idioms", idiom_count 'u' = 16);
    ("23 is_err idioms", idiom_count 'R' = 23);
    ("4 is_ok idioms", idiom_count 'O' = 4);
    ("42 panic arms", idiom_count 'P' = 42);
    ( "34 panic-arm cases",
      List.length (List.filter has_panic_arm outcome_cases)
      = 34 );
    ( "246 cases with outcome idioms",
      List.length (List.filter (fun c -> c.oc_idioms <> "") outcome_cases)
      = 246 );
    ( "201 pure assert-arm cases",
      List.length (List.filter (fun c -> c.oc_idioms = "") outcome_cases)
      = 201 );
    ( "75 explicit error-channel cases",
      List.length (List.filter has_error_channel outcome_cases)
      = 75 );
    ( "every idiom char decodes",
      List.for_all
        (fun c ->
          List.length (idioms_of_case c) = String.length c.oc_idioms)
        outcome_cases );
    ( "start lines strictly increase per file",
      lines_strictly_increase_per_file );
    ( "return class names cover all rows",
      List.for_all
        (fun c -> return_class_name c.oc_return <> "")
        outcome_cases );
  ]
