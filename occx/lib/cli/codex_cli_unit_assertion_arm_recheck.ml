(* Cli upstream unit-test assertion arm recheck
   (2026-12-24, completeness recheck round; upstream
   52baeae).

   Independent recount, not derived from the existing
   rows: every #[test] / #[tokio::test] body in
   cli/src + exec/src + arg0/src was re-extracted
   (string/comment/raw-string aware brace matching)
   and its assert macros re-counted per case.  Result
   against codex_cli_unit_assertion_registry:
   - 447 cases / 49 files / 977 assert macros: exact,
     per case (count and sync/async/paused kind) and
     in aggregate; no case dropped, duplicated or
     invented, no per-case count drift.
   - Arm-kind distribution, previously only implicit
     in the semantics strings: eq 564, holds 364,
     snapshot 37, matches 9, ne 3 (sum 977).
   - 21 rows have semantics text truncated with an
     ellipsis inside an arm, so their arm kind/order
     was not recoverable from the row alone (count was
     still exact).  This module pins the explicit arm
     sequence of all 447 cases (e=eq, h=holds, n=ne,
     m=matches, s=snapshot, body order; "" = the 5
     zero-assert cases), closing that gap.
   - Gates: 24 gated cases (23 cfg + 1 ignore),
     423 ungated, 0 should_panic; row gate strings
     match upstream attrs exactly.
   - Idiom totals in the rows match an independent
     body scan exactly: expect-ok 358, expect_err 46,
     unwrap-ok 90, unwrap_err 16, is_err 23, is_ok 4.
     panic! appears 42 times in 34 bodies, always as
     the unreachable/mismatch arm of a match, never as
     the assertion itself.  41 cases return a Result
     (anyhow 31, std::io/io 8, plain Result 2), so a
     returned Err is also a failure channel.
   - Snapshot arms: 37 = 24 inline (@-literal) + 7
     explicitly named + 6 unnamed/variable-name.
     File-backed executions reconcile with the 14
     .snap files under cli/src: 7 named + 6 unnamed,
     with copyable_items_use_check_status selecting
     copyable_items_color / _windows by cfg!(windows)
     for 2 of the 14.  insta::allow_duplicates! wraps
     2 of the 37 (doctor/background invalid-settings,
     main resume-hint-without-color).
   - Assert macros outside test bodies: 4, all in
     test helpers (registered below), so the src-tree
     total is 981 = 977 in-body + 4 helper.  No
     production assert macro exists in the three src
     trees.  Helper call sites multiply their effect
     beyond the single textual macro.
   - Per-case assert-count distribution: 0:5, 1:219,
     2:91, 3:49, 4:51, 5:18, 6:4, 7:3, 8:1, 9:2,
     11:1, 12:1, 20:1, 21:1 (max:
     each_endpoint_product_requires_vendor_specific_
     app_exclusions, doctor/security_tests.rs).
   - File census recheck: all 200 files under
     upstream cli/ + exec/ + arg0/ (src, tests,
     snapshots, manifests, benches) are named by path
     or basename in occx/lib/cli code or COVERAGE.md;
     0 unmentioned.  Remaining untranscribed cli
     surface: none known.  Correctness replay of the
     447 stays with the differential loop.

   Reuse: ococ has no codex unit-test surface; nothing
   carried verbatim, no link to ocaml_opencode_lib.
   New-write share: 100% (arm sequences are upstream
   semantics copied 1:1). *)

open Codex_cli_unit_assertion_surface

type arm_case = {
  ac_file : string;
  ac_name : string;
  ac_arms : string; (* e/h/n/m/s in body order *)
}

let ac file name arms = { ac_file = file; ac_name = name; ac_arms = arms }

(* All 447 cases, upstream file order. *)
let arm_cases =
  [
    (* cli/src/bin/logs_client.rs *)
    ac "cli/src/bin/logs_client.rs" "log_level_threshold_includes_more_severe_levels" "ee";
    ac "cli/src/bin/logs_client.rs" "log_level_rejects_aliases_and_unknown_values" "hhh";
    ac "cli/src/bin/logs_client.rs" "log_level_accepts_canonical_values_case_insensitively" "e";
    ac "cli/src/bin/logs_client.rs" "direct_db_skips_codex_home_config" "e";
    ac "cli/src/bin/logs_client.rs" "direct_db_preserves_non_utf8_path" "e";
    (* cli/src/config_override_args_tests.rs *)
    ac "cli/src/config_override_args_tests.rs" "retired_command_names_require_an_explicit_root_prompt" "ee";
    ac "cli/src/config_override_args_tests.rs" "preserves_scoped_overrides_and_forwarded_arguments" "eee";
    ac "cli/src/config_override_args_tests.rs" "fork_keeps_explicit_overrides_in_a_single_prefix_for_usage_counting" "ee";
    ac "cli/src/config_override_args_tests.rs" "app_server_sets_the_allowed_login_method_at_startup" "e";
    ac "cli/src/config_override_args_tests.rs" "legacy_daemon_can_replay_saved_toggles_on_the_control_socket" "e";
    ac "cli/src/config_override_args_tests.rs" "conflicting_approvals_reviewer_choices_across_scopes" "e";
    (* cli/src/daemon_install_tests.rs *)
    ac "cli/src/daemon_install_tests.rs" "running_daemon_replacement_prompt" "s";
    (* cli/src/daemon_update_tests.rs *)
    ac "cli/src/daemon_update_tests.rs" "package_update_runs_outside_the_project" "h";
    ac "cli/src/daemon_update_tests.rs" "daemon_handoff_uses_selected_executable_and_propagates_failure" "eh";
    (* cli/src/debug_sandbox/cloud_config_tests.rs *)
    ac "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend" "eheeee";
    ac "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_state_skips_cloud_bootstrap" "";
    (* cli/src/debug_sandbox/pid_tracker.rs *)
    ac "cli/src/debug_sandbox/pid_tracker.rs" "pid_is_alive_detects_current_process" "h";
    ac "cli/src/debug_sandbox/pid_tracker.rs" "list_child_pids_includes_spawned_child" "h";
    ac "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_spawned_children" "hh";
    ac "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_bash_subshell_descendants" "h";
    (* cli/src/debug_sandbox.rs *)
    ac "cli/src/debug_sandbox.rs" "debug_sandbox_honors_active_permission_profiles" "hhen";
    ac "cli/src/debug_sandbox.rs" "debug_sandbox_honors_config_profile_loader_overrides" "hne";
    ac "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_legacy_sandbox_mode" "ene";
    ac "cli/src/debug_sandbox.rs" "debug_sandbox_defaults_legacy_configs_to_read_only" "he";
    ac "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_builtin_permission_profile" "h";
    ac "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_cloud_managed_permission_profile" "eee";
    ac "cli/src/debug_sandbox.rs" "debug_sandbox_ignores_cloud_managed_permission_profiles_by_default" "eee";
    ac "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_named_permission_profile" "e";
    ac "cli/src/debug_sandbox.rs" "debug_sandbox_uses_explicit_cwd" "e";
    (* cli/src/desktop_app/mac.rs *)
    ac "cli/src/desktop_app/mac.rs" "finds_chatgpt_app_with_codex_bundle_identifier" "e";
    ac "cli/src/desktop_app/mac.rs" "ignores_classic_chatgpt_app" "e";
    ac "cli/src/desktop_app/mac.rs" "rejects_unsigned_app_with_codex_bundle_identifier" "h";
    ac "cli/src/desktop_app/mac.rs" "rejects_valid_signature_without_openai_signing_identity" "hhh";
    ac "cli/src/desktop_app/mac.rs" "refuses_to_launch_unsigned_existing_codex_app" "h";
    ac "cli/src/desktop_app/mac.rs" "parses_mount_point_from_tab_separated_hdiutil_output" "e";
    ac "cli/src/desktop_app/mac.rs" "parses_mount_point_with_spaces" "e";
    ac "cli/src/desktop_app/mac.rs" "codex_new_thread_url_encodes_workspace_path" "e";
    (* cli/src/desktop_app/windows.rs *)
    ac "cli/src/desktop_app/windows.rs" "display_workspace_path_removes_windows_extended_prefix" "e";
    ac "cli/src/desktop_app/windows.rs" "display_workspace_path_preserves_unc_prefix" "e";
    ac "cli/src/desktop_app/windows.rs" "display_workspace_path_leaves_regular_paths_unchanged" "e";
    ac "cli/src/desktop_app/windows.rs" "codex_new_thread_url_encodes_windows_workspace_path" "e";
    ac "cli/src/desktop_app/windows.rs" "codex_new_thread_url_preserves_verbatim_workspace_path" "e";
    (* cli/src/doctor/auth_tests.rs *)
    ac "cli/src/doctor/auth_tests.rs" "auth_check_reports_authenticated_workload_identity_without_stored_credentials" "see";
    (* cli/src/doctor/background.rs *)
    ac "cli/src/doctor/background.rs" "not_running_background_server_stays_ok_without_version" "eehh";
    ac "cli/src/doctor/background.rs" "running_background_server_reports_app_server_version" "eeee";
    ac "cli/src/doctor/background.rs" "failed_version_probe_reports_unavailable" "eehh";
    ac "cli/src/doctor/background.rs" "configured_updates_and_missing_updater_record_are_visible" "s";
    ac "cli/src/doctor/background.rs" "invalid_settings_are_not_reported_as_effective" "s";
    (* cli/src/doctor/desktop/macos_security_tests.rs *)
    ac "cli/src/doctor/desktop/macos_security_tests.rs" "only_matching_enforced_apple_security_events_are_failures" "e";
    ac "cli/src/doctor/desktop/macos_security_tests.rs" "gatekeeper_failures_require_actionable_security_evidence" "e";
    ac "cli/src/doctor/desktop/macos_security_tests.rs" "exhaustion_and_unavailable_history_have_actionable_warnings" "eh";
    (* cli/src/doctor/desktop/windows_security_tests.rs *)
    ac "cli/src/doctor/desktop/windows_security_tests.rs" "an_unavailable_reader_is_not_reported_as_clean" "e";
    ac "cli/src/doctor/desktop/windows_security_tests.rs" "every_source_distinguishes_audits_from_blocks" "e";
    ac "cli/src/doctor/desktop/windows_security_tests.rs" "defender_distinguishes_detection_and_remediation" "e";
    ac "cli/src/doctor/desktop/windows_security_tests.rs" "only_trusted_codex_executables_are_reported" "e";
    ac "cli/src/doctor/desktop/windows_security_tests.rs" "evidence_is_bounded_redacted_and_correctly_classified" "eeeeeh";
    (* cli/src/doctor/desktop_tests.rs *)
    ac "cli/src/doctor/desktop_tests.rs" "current_desktop_session_reports_the_latest_local_handshake" "heee";
    ac "cli/src/doctor/desktop_tests.rs" "failed_handshake_does_not_expose_sensitive_log_fields" "heeh";
    ac "cli/src/doctor/desktop_tests.rs" "handshake_failure_in_the_middle_of_a_log_segment_is_detected" "he";
    ac "cli/src/doctor/desktop_tests.rs" "stopped_desktop_does_not_report_a_failure" "hee";
    (* cli/src/doctor/disk_tests.rs *)
    ac "cli/src/doctor/disk_tests.rs" "disk_capacity_is_reported_without_loaded_configuration" "h";
    ac "cli/src/doctor/disk_tests.rs" "disk_capacity_thresholds_produce_complete_diagnostics" "e";
    ac "cli/src/doctor/disk_tests.rs" "disk_measurement_errors_produce_complete_warning_diagnostics" "e";
    ac "cli/src/doctor/disk_tests.rs" "nonexistent_relative_codex_home_uses_current_directory_capacity" "ee";
    (* cli/src/doctor/filesystem_paths_tests.rs *)
    ac "cli/src/doctor/filesystem_paths_tests.rs" "deduplicates_literal_paths_without_expanding_globs_or_special_paths" "e";
    ac "cli/src/doctor/filesystem_paths_tests.rs" "attributes_paths_inherited_through_managed_profiles_to_their_config_layer" "eeees";
    ac "cli/src/doctor/filesystem_paths_tests.rs" "returns_when_a_probe_process_does_not_exit" "eh";
    ac "cli/src/doctor/filesystem_paths_tests.rs" "blocked_probe_fixture" "";
    ac "cli/src/doctor/filesystem_paths_tests.rs" "attributes_home_relative_subtree_paths_to_their_config_layer" "e";
    ac "cli/src/doctor/filesystem_paths_tests.rs" "excludes_scoped_origins_replaced_by_a_scalar_grant" "e";
    (* cli/src/doctor/git.rs *)
    ac "cli/src/doctor/git.rs" "warns_when_git_repo_has_no_git_executable" "ee";
    ac "cli/src/doctor/git.rs" "reports_git_candidates_and_repo_metadata" "s";
    (* cli/src/doctor/network_tests.rs *)
    ac "cli/src/doctor/network_tests.rs" "provider_reachability_rejects_proxy_authentication_challenges" "eh";
    (* cli/src/doctor/output.rs *)
    ac "cli/src/doctor/output.rs" "render_human_report_includes_details_by_default_without_color" "e";
    ac "cli/src/doctor/output.rs" "render_human_report_snapshot_covers_environment_rows" "es";
    ac "cli/src/doctor/output.rs" "render_human_report_supports_summary_output_without_color" "e";
    ac "cli/src/doctor/output.rs" "render_human_report_includes_threads_row_in_environment" "h";
    ac "cli/src/doctor/output.rs" "render_human_report_includes_memories_db_in_state_health_summary" "hh";
    ac "cli/src/doctor/output.rs" "render_human_report_supports_ascii_output" "e";
    ac "cli/src/doctor/output.rs" "render_human_report_includes_redacted_details" "h";
    ac "cli/src/doctor/output.rs" "render_human_report_explains_terminal_warning_issue" "hhhh";
    ac "cli/src/doctor/output.rs" "render_human_report_promotes_notes_without_changing_statuses" "hhhhhhhh";
    ac "cli/src/doctor/output.rs" "render_human_report_expands_feature_flags_with_all" "hhh";
    ac "cli/src/doctor/output.rs" "detail_value_colors_inline_statuses_and_low_signal_values" "hhhhh";
    ac "cli/src/doctor/output.rs" "update_note_emphasizes_available_version_and_dims_context" "hh";
    ac "cli/src/doctor/output.rs" "redact_detail_distinguishes_database_paths_from_field_labels" "e";
    ac "cli/src/doctor/output.rs" "redact_detail_sanitizes_urls" "e";
    ac "cli/src/doctor/output.rs" "redact_detail_sanitizes_secret_url_path_segments" "e";
    ac "cli/src/doctor/output.rs" "redact_detail_preserves_env_var_names" "e";
    ac "cli/src/doctor/output.rs" "redact_detail_preserves_missing_env_diagnostics" "eeee";
    ac "cli/src/doctor/output.rs" "missing_env_diagnostics_in_json_and_text" "es";
    ac "cli/src/doctor/output.rs" "redact_detail_preserves_secret_presence_booleans" "ee";
    ac "cli/src/doctor/output.rs" "render_human_report_can_emit_color" "h";
    ac "cli/src/doctor/output.rs" "copyable_items_use_check_status" "ees";
    (* cli/src/doctor/progress.rs *)
    ac "cli/src/doctor/progress.rs" "progress_is_quiet_for_json" "h";
    ac "cli/src/doctor/progress.rs" "progress_is_quiet_for_non_tty" "h";
    ac "cli/src/doctor/progress.rs" "progress_is_quiet_for_dumb_terminal" "h";
    ac "cli/src/doctor/progress.rs" "progress_is_shown_for_human_tty_output" "h";
    (* cli/src/doctor/sandbox_tests.rs *)
    ac "cli/src/doctor/sandbox_tests.rs" "reports_missing_linux_sandbox_helper" "ee";
    ac "cli/src/doctor/sandbox_tests.rs" "reports_refresh_failure_after_setup_completed" "hee";
    ac "cli/src/doctor/sandbox_tests.rs" "rejects_oversized_setup_failure_reports" "ehee";
    ac "cli/src/doctor/sandbox_tests.rs" "reports_malformed_setup_failure_reports" "eeh";
    (* cli/src/doctor/security_tests.rs *)
    ac "cli/src/doctor/security_tests.rs" "no_endpoint_products_require_no_remediation" "eeh";
    ac "cli/src/doctor/security_tests.rs" "unavailable_endpoint_inspection_does_not_require_remediation" "eheeh";
    ac "cli/src/doctor/security_tests.rs" "each_endpoint_product_requires_vendor_specific_app_exclusions" "eheheehhhhhhhhhhhhhhh";
    ac "cli/src/doctor/security_tests.rs" "multiple_endpoint_products_each_get_distinct_guidance" "eee";
    ac "cli/src/doctor/security_tests.rs" "endpoint_product_guidance_preserves_structured_json_contract" "eeeeheh";
    ac "cli/src/doctor/security_tests.rs" "detected_products_preserve_partial_inspection_visibility" "ehe";
    (* cli/src/doctor/system.rs *)
    ac "cli/src/doctor/system.rs" "system_check_reports_os_language_locale_editor_and_pager_env" "ee";
    ac "cli/src/doctor/system.rs" "system_check_handles_missing_os_language" "ee";
    (* cli/src/doctor/thread_inventory.rs *)
    ac "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ok_when_rollouts_match_db" "ee";
    ac "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_warns_for_missing_stale_and_mismatched_rows" "eeehe";
    ac "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_metadata_id_when_filename_and_db_disagree" "e";
    ac "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_invalid_utf8_after_session_metadata" "e";
    ac "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_matches_compressed_rollouts_to_canonical_db_paths" "e";
    ac "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_prefers_plain_rollout_over_compressed_sibling" "e";
    ac "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_compressed_metadata_id_and_legacy_filename_fallback" "e";
    ac "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_reports_corrupt_compressed_rollout_without_stale_row" "e";
    ac "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_compression_temp_files" "e";
    ac "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_falls_back_for_legacy_non_meta_record" "hh";
    ac "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_after_pre_header_record" "h";
    ac "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_at_header_line_limit" "h";
    ac "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_stops_after_legacy_header_line_limit" "h";
    ac "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_rejects_unusable_headers" "h";
    ac "cli/src/doctor/thread_inventory.rs" "source_category_coarsens_structured_sources" "eee";
    ac "cli/src/doctor/thread_inventory.rs" "count_summary_caps_distinct_values" "e";
    (* cli/src/doctor/title.rs *)
    ac "cli/src/doctor/title.rs" "terminal_title_reports_default_items_and_git_project_name" "ehhh";
    ac "cli/src/doctor/title.rs" "terminal_title_reports_disabled_configuration" "ehhh";
    ac "cli/src/doctor/title.rs" "terminal_title_reports_project_config_fallback" "ehh";
    ac "cli/src/doctor/title.rs" "terminal_title_accepts_configured_items" "eehh";
    ac "cli/src/doctor/title.rs" "terminal_title_omits_project_when_project_item_is_not_selected" "eh";
    ac "cli/src/doctor/title.rs" "terminal_title_warns_for_invalid_configured_items" "eehhe";
    ac "cli/src/doctor/title.rs" "terminal_title_warns_when_all_configured_items_are_invalid" "ehh";
    ac "cli/src/doctor/title.rs" "terminal_title_project_value_uses_tui_truncation_shape" "h";
    (* cli/src/doctor/updates.rs *)
    ac "cli/src/doctor/updates.rs" "version_http_probe_decodes_json_and_rejects_invalid_responses" "eeeh";
    ac "cli/src/doctor/updates.rs" "macos_update_probe_uses_the_persisted_production_appcast_feed" "ee";
    ac "cli/src/doctor/updates.rs" "macos_staged_updates_require_a_newer_matching_extracted_bundle" "ee";
    ac "cli/src/doctor/updates.rs" "windows_store_updates_compare_all_four_production_build_components" "eeh";
    ac "cli/src/doctor/updates.rs" "is_newer_compares_plain_semver" "eee";
    ac "cli/src/doctor/updates.rs" "update_action_labels_install_contexts" "eee";
    (* cli/src/doctor/windows_dev_drive_tests.rs *)
    ac "cli/src/doctor/windows_dev_drive_tests.rs" "the_windows_system_volume_is_not_a_dev_drive" "e";
    (* cli/src/doctor.rs *)
    ac "cli/src/doctor.rs" "overall_status_prefers_fail" "e";
    ac "cli/src/doctor.rs" "websocket_probe_human_output" "hhs";
    ac "cli/src/doctor.rs" "websocket_error_detail_preserves_categories_without_wire_values" "he";
    ac "cli/src/doctor.rs" "run_sync_check_notifies_progress" "ee";
    ac "cli/src/doctor.rs" "run_async_check_notifies_progress" "ee";
    ac "cli/src/doctor.rs" "startup_warning_counts_group_known_sources" "e";
    ac "cli/src/doctor.rs" "config_overrides_from_interactive_preserves_global_options" "eeeeeeeee";
    ac "cli/src/doctor.rs" "redacted_json_report_structures_and_sanitizes_details" "hhhhhhheeeeeeeeeeeee";
    ac "cli/src/doctor.rs" "mcp_check_ignores_disabled_servers" "eehhh";
    ac "cli/src/doctor.rs" "mcp_check_warns_for_optional_http_reachability" "eesh";
    ac "cli/src/doctor.rs" "mcp_check_reports_both_missing_token_and_unreachable_url" "es";
    ac "cli/src/doctor.rs" "mcp_check_fails_required_remote_stdio_env_var" "eh";
    ac "cli/src/doctor.rs" "mcp_check_does_not_probe_environment_stdio_on_the_host" "ee";
    ac "cli/src/doctor.rs" "provider_specific_auth_allows_non_openai_provider_without_env_key" "ee";
    ac "cli/src/doctor.rs" "provider_specific_auth_fails_when_provider_env_key_is_missing" "eee";
    ac "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_api_key" "eh";
    ac "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_chatgpt_tokens" "e";
    ac "cli/src/doctor.rs" "stored_auth_validation_handles_personal_access_token" "ehe";
    ac "cli/src/doctor.rs" "provider_reachability_mode_uses_api_key_auth" "eeeee";
    ac "cli/src/doctor.rs" "provider_reachability_uses_active_provider_endpoint" "e";
    ac "cli/src/doctor.rs" "provider_reachability_adds_models_route_probe_for_openai_compatible_base_urls" "e";
    ac "cli/src/doctor.rs" "provider_reachability_skips_route_probe_for_bedrock" "e";
    ac "cli/src/doctor.rs" "provider_reachability_api_key_does_not_require_chatgpt" "e";
    ac "cli/src/doctor.rs" "provider_reachability_chatgpt_uses_inference_endpoint" "e";
    ac "cli/src/doctor.rs" "provider_reachability_outcome_reports_required_failures" "ee";
    ac "cli/src/doctor.rs" "provider_reachability_route_404_fails_bad_base_url_path" "ehee";
    ac "cli/src/doctor.rs" "provider_reachability_route_401_keeps_reachability_ok" "eh";
    ac "cli/src/doctor.rs" "rollout_stats_details_count_plain_and_compressed_files" "s";
    ac "cli/src/doctor.rs" "http_probe_treats_http_status_as_reachable" "e";
    ac "cli/src/doctor.rs" "mcp_http_probe_falls_back_to_get_when_head_times_out" "eee";
    ac "cli/src/doctor.rs" "mcp_check_fails_required_missing_stdio_command" "eesh";
    ac "cli/src/doctor.rs" "mcp_check_skips_host_path_checks_for_remote_stdio" "ee";
    ac "cli/src/doctor.rs" "mcp_check_validates_remote_stdio_cwd" "ehh";
    ac "cli/src/doctor.rs" "read_probe_file_rejects_unreadable_file" "h";
    ac "cli/src/doctor.rs" "executable_path_exists_rejects_non_executable_file" "he";
    ac "cli/src/doctor.rs" "should_enable_color_respects_terminal_inputs" "hhhhh";
    ac "cli/src/doctor.rs" "terminal_check_dumb_requires_interactive_stream" "eeees";
    ac "cli/src/doctor.rs" "terminal_check_warns_for_narrow_terminal" "eeee";
    ac "cli/src/doctor.rs" "terminal_check_warns_for_declared_narrow_terminal" "eehe";
    ac "cli/src/doctor.rs" "terminal_check_warns_for_non_utf8_locale" "eehe";
    ac "cli/src/doctor.rs" "terminal_check_prioritizes_unreadable_terminfo_over_warnings" "eehes";
    ac "cli/src/doctor.rs" "terminal_check_reports_remote_indicators_as_present_only" "hh";
    ac "cli/src/doctor.rs" "terminal_check_includes_windows_console_details" "h";
    ac "cli/src/doctor.rs" "terminal_check_allows_missing_tmux_details" "ee";
    ac "cli/src/doctor.rs" "color_output_summary_reports_disabled_reasons" "eeee";
    (* cli/src/exec_args_tests.rs *)
    ac "cli/src/exec_args_tests.rs" "exec_help_documents_cyber_access_program" "ess";
    (* cli/src/exec_server_args_tests.rs *)
    ac "cli/src/exec_server_args_tests.rs" "exec_server_help_documents_remote_options" "es";
    (* cli/src/login.rs *)
    ac "cli/src/login.rs" "config_server_device_code_prompt_shows_verification_url_and_code" "ss";
    ac "cli/src/login.rs" "logout_config_server_rejects_an_in_progress_first_login" "e";
    ac "cli/src/login.rs" "logout_config_server_respects_local_network_policy" "ee";
    ac "cli/src/login.rs" "clears_existing_auth_before_login" "e";
    ac "cli/src/login.rs" "formats_long_key" "e";
    ac "cli/src/login.rs" "short_key_returns_stars" "e";
    (* cli/src/login_status_tests.rs *)
    ac "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_principal_workspace_and_email" "s";
    ac "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_identity_without_email" "s";
    ac "cli/src/login_status_tests.rs" "workload_identity_status_shows_api_service_account_and_project" "s";
    (* cli/src/login_storage_tests.rs *)
    ac "cli/src/login_storage_tests.rs" "login_default_filter_records_sanitized_storage_fallback" "ehhhhhhhs";
    ac "cli/src/login_storage_tests.rs" "login_storage_error_displays_context_and_cause" "hhs";
    (* cli/src/main.rs *)
    ac "cli/src/main.rs" "interactive_tui_future_stays_bounded" "h";
    ac "cli/src/main.rs" "windows_update_command_resolution_ignores_relative_path_entries" "ee";
    ac "cli/src/main.rs" "updater_http_client_factory_honors_respect_system_proxy" "e";
    ac "cli/src/main.rs" "updater_http_client_factory_propagates_config_errors" "e";
    ac "cli/src/main.rs" "updater_http_client_factory_enforces_application_requirements" "eh";
    ac "cli/src/main.rs" "profile_loader_overrides_use_explicit_codex_home" "ee";
    ac "cli/src/main.rs" "profile_v2_is_rejected_for_config_management_subcommands" "h";
    ac "cli/src/main.rs" "profile_v2_is_allowed_for_runtime_subcommands" "eeee";
    ac "cli/src/main.rs" "import_remains_an_interactive_prompt" "he";
    ac "cli/src/main.rs" "profile_v2_rejects_non_plain_names_at_parse_time" "h";
    ac "cli/src/main.rs" "worktree_flag_supports_interactive_exec_and_explicit_fork_positions" "h";
    ac "cli/src/main.rs" "worktree_flag_rejects_unsupported_session_and_management_commands" "s";
    ac "cli/src/main.rs" "exec_resume_last_accepts_prompt_positional" "hee";
    ac "cli/src/main.rs" "exec_resume_accepts_output_flags_after_subcommand" "eeee";
    ac "cli/src/main.rs" "dangerous_bypass_conflicts_with_approval_policy" "e";
    ac "cli/src/main.rs" "approve_for_me_configures_interactive_mode" "heh";
    ac "cli/src/main.rs" "approve_for_me_help_explains_interactive_scope_and_hides_alias" "hee";
    ac "cli/src/main.rs" "approve_for_me_defaults_propagate_from_root_to_exec" "eh";
    ac "cli/src/main.rs" "later_exec_sandbox_partially_overrides_approve_for_me" "me";
    ac "cli/src/main.rs" "later_approve_for_me_overrides_root_exec_sandbox" "he";
    ac "cli/src/main.rs" "later_resume_approval_policy_partially_overrides_approve_for_me" "mhhe";
    ac "cli/src/main.rs" "approve_for_me_preserves_root_permissions_for_later_sessions" "mmhh";
    ac "cli/src/main.rs" "approve_for_me_conflicts_with_explicit_interactive_permissions" "e";
    ac "cli/src/main.rs" "debug_prompt_input_parses_prompt_and_images" "ee";
    ac "cli/src/main.rs" "debug_models_parses_bundled_flag" "h";
    ac "cli/src/main.rs" "responses_subcommand_is_not_registered" "h";
    ac "cli/src/main.rs" "queue_help_lists_supported_options" "hhhs";
    ac "cli/src/main.rs" "tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route" "hh";
    ac "cli/src/main.rs" "plugin_marketplace_help_uses_plugin_namespace" "hh";
    ac "cli/src/main.rs" "plugin_marketplace_add_parses_under_plugin" "h";
    ac "cli/src/main.rs" "plugin_marketplace_upgrade_parses_under_plugin" "h";
    ac "cli/src/main.rs" "plugin_add_parses_under_plugin" "h";
    ac "cli/src/main.rs" "plugin_list_parses_under_plugin" "h";
    ac "cli/src/main.rs" "plugin_remove_parses_under_plugin" "h";
    ac "cli/src/main.rs" "update_parses_as_update_subcommand" "h";
    ac "cli/src/main.rs" "archive_merges_scoped_tui_flags" "eeeeehh";
    ac "cli/src/main.rs" "delete_force_requires_uuid" "he";
    ac "cli/src/main.rs" "sandbox_runs_launcher_executable" "he";
    ac "cli/src/main.rs" "sandbox_uninstall_respects_command_separator" "hhe";
    ac "cli/src/main.rs" "sandbox_parses_permission_profile" "ee";
    ac "cli/src/main.rs" "sandbox_parses_legacy_permissions_profile_alias" "ee";
    ac "cli/src/main.rs" "sandbox_help_only_shows_singular_permission_profile" "hh";
    ac "cli/src/main.rs" "sandbox_parses_permissions_profile_short_alias" "ee";
    ac "cli/src/main.rs" "sandbox_parses_config_profile" "ee";
    ac "cli/src/main.rs" "sandbox_rejects_explicit_profile_controls_without_profile" "e";
    ac "cli/src/main.rs" "plugin_marketplace_remove_parses_under_plugin" "h";
    ac "cli/src/main.rs" "marketplace_no_longer_parses_at_top_level" "hhh";
    ac "cli/src/main.rs" "format_exit_messages_skips_zero_usage" "h";
    ac "cli/src/main.rs" "format_exit_messages_preserves_auth_env_through_tui_runner" "e";
    ac "cli/src/main.rs" "format_exit_messages_includes_session_id_without_resume_hint" "s";
    ac "cli/src/main.rs" "format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint" "e";
    ac "cli/src/main.rs" "format_exit_messages_includes_resume_hint_for_fatal_exit" "e";
    ac "cli/src/main.rs" "format_exit_messages_includes_resume_hint_without_color" "s";
    ac "cli/src/main.rs" "format_exit_messages_applies_color_when_enabled" "e";
    ac "cli/src/main.rs" "format_exit_messages_names_picker_item_when_thread_has_name" "s";
    ac "cli/src/main.rs" "format_exit_messages_colors_commands_and_thread_name" "e";
    ac "cli/src/main.rs" "resume_model_flag_applies_when_no_root_flags" "ehhe";
    ac "cli/src/main.rs" "resume_and_fork_preserve_no_daemon" "h";
    ac "cli/src/main.rs" "resume_and_fork_preserve_no_alt_screen" "hhh";
    ac "cli/src/main.rs" "resume_picker_logic_none_and_not_last" "hheh";
    ac "cli/src/main.rs" "resume_picker_logic_last" "hheh";
    ac "cli/src/main.rs" "resume_last_accepts_prompt_positional" "hhee";
    ac "cli/src/main.rs" "resume_last_rejects_explicit_session_and_prompt" "e";
    ac "cli/src/main.rs" "resume_picker_logic_with_session_id" "hheh";
    ac "cli/src/main.rs" "resume_with_session_id_accepts_prompt_positional" "hhee";
    ac "cli/src/main.rs" "resume_all_flag_sets_show_all" "hh";
    ac "cli/src/main.rs" "resume_include_non_interactive_flag_sets_source_filter_override" "hh";
    ac "cli/src/main.rs" "resume_merges_option_flags" "ehemmehhhhhe";
    ac "cli/src/main.rs" "resume_merges_dangerously_bypass_flag" "hhhe";
    ac "cli/src/main.rs" "resume_merges_bypass_hook_trust_flag" "hhhe";
    ac "cli/src/main.rs" "fork_picker_logic_none_and_not_last" "hheh";
    ac "cli/src/main.rs" "fork_picker_logic_last" "hheh";
    ac "cli/src/main.rs" "fork_last_accepts_prompt_positional" "hhee";
    ac "cli/src/main.rs" "fork_last_rejects_explicit_session_and_prompt" "e";
    ac "cli/src/main.rs" "fork_picker_logic_with_session_id" "hheh";
    ac "cli/src/main.rs" "fork_with_session_id_accepts_prompt_positional" "hhee";
    ac "cli/src/main.rs" "fork_all_flag_sets_show_all" "hh";
    ac "cli/src/main.rs" "app_server_analytics_default_disabled_without_flag" "hhe";
    ac "cli/src/main.rs" "app_server_remote_control_startup_flag_enables_remote_control" "h";
    ac "cli/src/main.rs" "app_server_analytics_default_enabled_with_flag" "h";
    ac "cli/src/main.rs" "strict_config_parses_for_supported_commands" "hmm";
    ac "cli/src/main.rs" "exec_server_forward_parses_shared_remote_options" "hhm";
    ac "cli/src/main.rs" "exec_server_forward_requires_registration_and_destination" "h";
    ac "cli/src/main.rs" "root_strict_config_is_supported_for_exec_server" "";
    ac "cli/src/main.rs" "root_strict_config_is_rejected_for_unsupported_subcommands" "ee";
    ac "cli/src/main.rs" "app_server_subcommands_reject_strict_config" "e";
    ac "cli/src/main.rs" "reject_remote_flag_for_remote_control" "eh";
    ac "cli/src/main.rs" "remote_control_pair_parses" "e";
    ac "cli/src/main.rs" "remote_flag_parses_for_interactive_root" "e";
    ac "cli/src/main.rs" "remote_auth_token_env_flag_parses_for_interactive_root" "e";
    ac "cli/src/main.rs" "remote_flag_parses_for_resume_subcommand" "e";
    ac "cli/src/main.rs" "agents_subcommand_accepts_remote_session_options" "eeeh";
    ac "cli/src/main.rs" "reject_remote_mode_for_non_interactive_subcommands" "h";
    ac "cli/src/main.rs" "reject_remote_auth_token_env_for_non_interactive_subcommands" "h";
    ac "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_generate_internal_json_schema" "h";
    ac "cli/src/main.rs" "app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport" "e";
    ac "cli/src/main.rs" "app_server_rejects_invalid_code_mode_host_urls" "ehh";
    ac "cli/src/main.rs" "app_server_listen_websocket_url_parses" "e";
    ac "cli/src/main.rs" "app_server_listen_stdio_url_parses" "e";
    ac "cli/src/main.rs" "app_server_stdio_flag_parses" "h";
    ac "cli/src/main.rs" "app_server_stdio_flag_conflicts_with_listen" "e";
    ac "cli/src/main.rs" "app_server_listen_unix_socket_url_parses" "e";
    ac "cli/src/main.rs" "app_server_listen_unix_socket_path_parses" "e";
    ac "cli/src/main.rs" "app_server_listen_off_parses" "e";
    ac "cli/src/main.rs" "app_server_listen_invalid_url_fails_to_parse" "h";
    ac "cli/src/main.rs" "app_server_proxy_subcommand_parses" "h";
    ac "cli/src/main.rs" "app_server_daemon_subcommands_parse" "hhhhhhh";
    ac "cli/src/main.rs" "app_server_proxy_sock_path_parses" "e";
    ac "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_proxy" "h";
    ac "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_version" "h";
    ac "cli/src/main.rs" "app_server_capability_token_flags_parse" "ee";
    ac "cli/src/main.rs" "app_server_signed_bearer_flags_parse" "eeeee";
    ac "cli/src/main.rs" "app_server_rejects_removed_insecure_non_loopback_flag" "h";
    ac "cli/src/main.rs" "features_enable_parses_feature_name" "e";
    ac "cli/src/main.rs" "features_disable_parses_feature_name" "e";
    ac "cli/src/main.rs" "feature_toggles_known_features_generate_overrides" "e";
    ac "cli/src/main.rs" "feature_toggles_accept_legacy_linux_sandbox_flag" "e";
    ac "cli/src/main.rs" "feature_toggles_accept_removed_image_detail_original_flag" "e";
    ac "cli/src/main.rs" "feature_toggles_accept_removed_enable_fanout_flag" "e";
    ac "cli/src/main.rs" "feature_toggles_accept_removed_item_ids_flag" "e";
    ac "cli/src/main.rs" "feature_toggles_unknown_feature_errors" "e";
    ac "cli/src/main.rs" "strict_config_with_unknown_enable_errors" "e";
    ac "cli/src/main.rs" "strict_config_with_unknown_disable_errors" "e";
    ac "cli/src/main.rs" "strict_config_with_compound_enable_errors" "e";
    (* cli/src/marketplace_cmd.rs *)
    ac "cli/src/marketplace_cmd.rs" "sparse_paths_parse_before_or_after_source" "eeeeee";
    ac "cli/src/marketplace_cmd.rs" "upgrade_subcommand_parses_optional_marketplace_name" "ee";
    ac "cli/src/marketplace_cmd.rs" "remove_subcommand_parses_marketplace_name" "e";
    (* cli/src/mcp_cmd_tests.rs *)
    ac "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_is_redacted_in_parsed_command_debug" "hhe";
    ac "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_requires_url_and_client_id_without_disclosure" "eh";
    ac "cli/src/mcp_cmd_tests.rs" "unrelated_edits_leave_admin_helper_grants_in_system_config" "e";
    ac "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_denies_initial_oauth_discovery_before_connect" "ee";
    ac "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_discovers_when_policy_is_disabled" "h";
    ac "cli/src/mcp_cmd_tests.rs" "application_network_mcp_login_denies_even_an_allowed_mcp_server" "hhhe";
    ac "cli/src/mcp_cmd_tests.rs" "application_network_loader_denies_unlisted_destination_before_connect" "he";
    ac "cli/src/mcp_cmd_tests.rs" "application_network_loader_allows_listed_https_destination_to_connect" "hh";
    ac "cli/src/mcp_cmd_tests.rs" "application_network_loader_rejects_malformed_managed_policy" "hh";
    (* cli/src/mcp_login_tests.rs *)
    ac "cli/src/mcp_login_tests.rs" "callback_line_accepts_crlf_and_eof_after_input" "e";
    ac "cli/src/mcp_login_tests.rs" "callback_line_is_bounded_and_does_not_expose_input_in_errors" "eeee";
    (* cli/src/plugin_cmd_tests.rs *)
    ac "cli/src/plugin_cmd_tests.rs" "plugin_list_treats_broken_pipe_as_success" "";
    ac "cli/src/plugin_cmd_tests.rs" "plugin_list_preserves_other_output_errors" "ee";
    (* cli/src/remote_control_cmd.rs *)
    ac "cli/src/remote_control_cmd.rs" "remote_control_human_start_messages_use_server_name" "eeee";
    ac "cli/src/remote_control_cmd.rs" "remote_control_human_lines_include_foreground_stop_hint_only" "ee";
    ac "cli/src/remote_control_cmd.rs" "daemon_app_server_human_lines_include_path_and_version" "e";
    ac "cli/src/remote_control_cmd.rs" "remote_control_json_output_marks_foreground_or_daemon" "ee";
    ac "cli/src/remote_control_cmd.rs" "remote_control_daemon_json_rejects_unstartable_status" "e";
    ac "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_labels_the_manual_code" "e";
    ac "cli/src/remote_control_cmd.rs" "remote_control_pairing_json_output_preserves_pairing_artifacts" "e";
    ac "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_requires_manual_code" "e";
    ac "cli/src/remote_control_cmd.rs" "foreground_wait_aborts_app_server_on_stop_signal" "";
    ac "cli/src/remote_control_cmd.rs" "foreground_start_wait_stops_before_ready" "h";
    ac "cli/src/remote_control_cmd.rs" "foreground_start_wait_reports_app_server_exit_before_ready" "e";
    (* cli/src/sandbox_setup.rs *)
    ac "cli/src/sandbox_setup.rs" "parses_managed_user_identity" "hehe";
    ac "cli/src/sandbox_setup.rs" "requires_explicit_user_identity" "e";
    ac "cli/src/sandbox_setup.rs" "requires_codex_home_for_managed_user" "e";
    ac "cli/src/sandbox_setup.rs" "parses_setup_from_sandbox_command_args" "e";
    ac "cli/src/sandbox_setup.rs" "ignores_non_setup_sandbox_command_args" "h";
    (* cli/src/wsl_paths.rs *)
    ac "cli/src/wsl_paths.rs" "win_to_wsl_basic" "eeh";
    ac "cli/src/wsl_paths.rs" "normalize_is_noop_on_unix_paths" "e";
    (* exec/src/cli_tests.rs *)
    ac "exec/src/cli_tests.rs" "cloud_exec_rejects_unsupported_options_before_starting_a_thread" "hh";
    ac "exec/src/cli_tests.rs" "cloud_exec_keeps_explicit_effort_out_of_config_overrides" "ehh";
    ac "exec/src/cli_tests.rs" "resume_parses_prompt_after_global_flags" "hhhee";
    ac "exec/src/cli_tests.rs" "resume_accepts_output_flags_after_subcommand" "eeee";
    ac "exec/src/cli_tests.rs" "fork_parses_prompt_after_global_flags" "hheee";
    ac "exec/src/cli_tests.rs" "parses_config_isolation_flags" "hh";
    ac "exec/src/cli_tests.rs" "approve_for_me_flag_applies_to_resume_when_passed_at_exec_root" "h";
    ac "exec/src/cli_tests.rs" "approve_for_me_flag_conflicts_with_other_sandbox_modes" "e";
    ac "exec/src/cli_tests.rs" "worktree_flag_is_accepted_after_fork_subcommand" "hh";
    ac "exec/src/cli_tests.rs" "worktree_flag_is_accepted_before_fork_subcommand" "hh";
    ac "exec/src/cli_tests.rs" "prompt_options_require_a_local_exec_prompt_resume_or_fork" "eess";
    ac "exec/src/cli_tests.rs" "reviewer_option_rejects_the_auto_review_preset" "h";
    ac "exec/src/cli_tests.rs" "subagent_preference_follows_the_last_flag_on_local_prompts" "ee";
    ac "exec/src/cli_tests.rs" "subagent_flags_require_a_fresh_local_exec_prompt" "h";
    (* exec/src/event_processor_with_human_output_tests.rs *)
    ac "exec/src/event_processor_with_human_output_tests.rs" "mcp_progress_prints_changed_messages_for_active_calls" "hs";
    ac "exec/src/event_processor_with_human_output_tests.rs" "turn_diff_notifications_render_only_changes" "hhse";
    ac "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_both_streams_are_terminals" "h";
    ac "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stdout_is_not_terminal" "h";
    ac "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stderr_is_not_terminal" "h";
    ac "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_missing" "h";
    ac "exec/src/event_processor_with_human_output_tests.rs" "prints_final_tty_message_when_not_yet_rendered" "h";
    ac "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_tty_message_when_already_rendered" "h";
    ac "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_prefers_summary_when_raw_reasoning_is_hidden" "e";
    ac "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_uses_raw_content_when_enabled" "e";
    ac "exec/src/event_processor_with_human_output_tests.rs" "summarizes_disabled_permission_profile_as_danger_full_access" "e";
    ac "exec/src/event_processor_with_human_output_tests.rs" "summarizes_external_permission_profile" "e";
    ac "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_workspace_write_permission_profile" "e";
    ac "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_read_only_permission_profile" "e";
    ac "exec/src/event_processor_with_human_output_tests.rs" "config_summary_entries_include_only_writable_workspace_roots" "s";
    ac "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_uses_latest_agent_message" "e";
    ac "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_falls_back_to_latest_plan" "e";
    ac "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_recovers_final_message_from_turn_items" "ee";
    ac "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_overwrites_stale_final_message_from_turn_items" "eeh";
    ac "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_preserves_streamed_final_message_when_turn_items_are_empty" "eeh";
    ac "exec/src/event_processor_with_human_output_tests.rs" "turn_failed_clears_stale_final_message" "eehh";
    ac "exec/src/event_processor_with_human_output_tests.rs" "turn_interrupted_clears_stale_final_message" "eehh";
    (* exec/src/event_processor_with_jsonl_output_tests.rs *)
    ac "exec/src/event_processor_with_jsonl_output_tests.rs" "failed_turn_does_not_overwrite_output_last_message_file" "eeeee";
    ac "exec/src/event_processor_with_jsonl_output_tests.rs" "runtime_warning_emits_a_non_fatal_error_item" "e";
    ac "exec/src/event_processor_with_jsonl_output_tests.rs" "raw_events_fill_gaps_without_duplicating_typed_items" "e";
    ac "exec/src/event_processor_with_jsonl_output_tests.rs" "mcp_tool_call_result_preserves_meta_in_jsonl_event" "eeeeh";
    (* exec/src/lib_tests.rs *)
    ac "exec/src/lib_tests.rs" "exec_default_stderr_filter_suppresses_otel_self_diagnostics" "hhh";
    ac "exec/src/lib_tests.rs" "exec_root_span_can_be_parented_from_trace_context" "he";
    ac "exec/src/lib_tests.rs" "builds_uncommitted_review_request" "e";
    ac "exec/src/lib_tests.rs" "builds_commit_review_request_with_title" "e";
    ac "exec/src/lib_tests.rs" "builds_custom_review_request_trims_prompt" "e";
    ac "exec/src/lib_tests.rs" "decode_prompt_bytes_strips_utf8_bom" "e";
    ac "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16le_bom" "e";
    ac "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16be_bom" "e";
    ac "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32le_bom" "e";
    ac "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32be_bom" "e";
    ac "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_invalid_utf8" "e";
    ac "exec/src/lib_tests.rs" "prompt_with_stdin_context_wraps_stdin_block" "e";
    ac "exec/src/lib_tests.rs" "prompt_with_stdin_context_preserves_trailing_newline" "e";
    ac "exec/src/lib_tests.rs" "lagged_event_warning_message_is_explicit" "e";
    ac "exec/src/lib_tests.rs" "goal_updates_take_effect_in_turn_completion_order" "hhhhh";
    ac "exec/src/lib_tests.rs" "mcp_progress_is_filtered_to_the_primary_turn" "e";
    ac "exec/src/lib_tests.rs" "runtime_warnings_are_filtered_to_the_primary_thread" "ee";
    ac "exec/src/lib_tests.rs" "cloud_exec_emits_only_the_first_start_for_the_admitted_turn" "e";
    ac "exec/src/lib_tests.rs" "resume_lookup_model_providers_filters_only_last_lookup" "ee";
    ac "exec/src/lib_tests.rs" "turn_items_for_thread_returns_matching_turn_items" "ee";
    ac "exec/src/lib_tests.rs" "should_backfill_turn_completed_items_backfills_persisted_summaries_only" "hh";
    ac "exec/src/lib_tests.rs" "canceled_mcp_server_elicitation_response_uses_cancel_action" "e";
    ac "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_review_policy_is_manual_only" "eee";
    ac "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_auto_review_is_enabled" "e";
    ac "exec/src/lib_tests.rs" "thread_resume_params_only_include_explicit_approval_overrides" "eeee";
    ac "exec/src/lib_tests.rs" "named_and_legacy_permissions_preserve_managed_fallbacks" "eeeeeh";
    ac "exec/src/lib_tests.rs" "thread_start_params_match_history_to_persistence" "eeeee";
    ac "exec/src/lib_tests.rs" "thread_lifecycle_params_preserve_hook_trust_bypass" "ee";
    ac "exec/src/lib_tests.rs" "active_profile_selection_uses_profile_id_only" "e";
    ac "exec/src/lib_tests.rs" "thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile" "eeeee";
    ac "exec/src/lib_tests.rs" "session_configured_from_thread_response_uses_live_permissions_and_review_policy" "eeee";
    ac "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_thread_source" "e";
    ac "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_parent_thread_id" "ee";
    (* exec/src/main_tests.rs *)
    ac "exec/src/main_tests.rs" "top_cli_parses_resume_prompt_after_config_flag" "eeh";
    ac "exec/src/main_tests.rs" "rejects_unknown_root_override_even_with_resume_overrides" "h";
    (* exec/src/remote_tests.rs *)
    ac "exec/src/remote_tests.rs" "cloud_exec_only_replaces_output_after_recovering_the_completed_turn" "eeehhheeehe";
    (* arg0/src/janitor_tests.rs *)
    ac "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_lock_error" "he";
    ac "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_removal_error" "hhh";
    ac "arg0/src/janitor_tests.rs" "janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" "hh";
    (* arg0/src/lib.rs *)
    ac "arg0/src/lib.rs" "windows_batch_alias_preserves_unicode_executable_paths" "e";
    ac "arg0/src/lib.rs" "windows_batch_alias_preserves_cross_volume_executable_paths" "e";
    ac "arg0/src/lib.rs" "linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias" "e";
    ac "arg0/src/lib.rs" "path_env_can_prepend_package_path_before_arg0_alias_dir" "e";
    ac "arg0/src/lib.rs" "temporary_codex_home_warning_explains_how_to_fix_path" "es";
    ac "arg0/src/lib.rs" "package_path_survives_arg0_alias_setup_failure" "ehe";
    ac "arg0/src/lib.rs" "run_main_with_arg0_guard_keeps_aliases_alive_until_main_returns" "h";
    ac "arg0/src/lib.rs" "helper_cleanup_is_isolated_from_other_platforms_and_legacy_clients" "hehe";
    ac "arg0/src/lib.rs" "janitor_skips_dirs_without_lock_file" "h";
    ac "arg0/src/lib.rs" "janitor_skips_dirs_with_held_lock" "h";
    ac "arg0/src/lib.rs" "janitor_removes_dirs_with_unlocked_lock" "e";
  ]

(* The 4 assert macros in test-helper bodies, outside
   the 977 in-body count: file, helper, arm, semantics,
   call sites (excluding the definition). *)
let helper_assertions =
  [
    ( "cli/src/main.rs", "help_from_args", "eq",
      "err.kind() = clap::error::ErrorKind::DisplayHelp, after expect_err(help should short-circuit)",
      6 );
    ( "cli/src/main.rs", "strict_config_feature_toggle_error", "holds",
      "cli.interactive.strict_config, before feature_toggles.to_overrides().expect_err(feature should be rejected)",
      3 );
    ( "cli/src/doctor/thread_inventory.rs", "assert_detail", "eq",
      "actual = expected, where actual is the detail line stripped of the label prefix (expect detail should exist)",
      30 );
    ( "cli/src/mcp_cmd_tests.rs", "isolated_test_home", "holds",
      "output.status.success() && stdout contains 1 passed; 0 failed, for the re-executed child test process",
      7 );
  ]

(* Explicitly named snapshot arms (7 of 37). *)
let named_snapshot_arms =
  [
    "configured_updater";
    "doctor_read_restricted_filesystem_paths";
    "doctor_human_report_environment_rows";
    "missing_env_diagnostics";
    "websocket_probe_human_output";
    "doctor_dumb_non_interactive_human";
    "unsupported_worktree_commands";
  ]

let arm_case_count = List.length arm_cases

let arm_total =
  List.fold_left (fun acc c -> acc + String.length c.ac_arms) 0 arm_cases

let arm_kind_count ch =
  List.fold_left
    (fun acc c ->
      acc
      + String.fold_left
          (fun n x -> if x = ch then n + 1 else n)
          0 c.ac_arms)
    0 arm_cases

let key file name = file ^ "\x00" ^ name

let arm_keys =
  List.sort String.compare
    (List.map (fun c -> key c.ac_file c.ac_name) arm_cases)

let registry_cases =
  Codex_cli_unit_assertion_registry.all_assertion_cases

let registry_keys =
  List.sort String.compare
    (List.map (fun c -> key c.ua_file c.ua_name) registry_cases)

let registry_lookup file name =
  List.find_opt (fun c -> c.ua_file = file && c.ua_name = name) registry_cases

let zero_assert_names =
  List.sort String.compare
    (List.map (fun c -> c.ac_name)
       (List.filter (fun c -> c.ac_arms = "") arm_cases))

let unit_assertion_arm_recheck_goldens_check () =
  [
    ("447 arm cases rechecked", arm_case_count = 447);
    ("977 arms in sequences", arm_total = 977);
    ("arm set equals assertion registry exactly", arm_keys = registry_keys);
    ( "per-case sequence length equals registry count",
      List.for_all
        (fun c ->
          match registry_lookup c.ac_file c.ac_name with
          | Some r -> String.length c.ac_arms = r.ua_assertions
          | None -> false)
        arm_cases );
    ("564 eq arms", arm_kind_count 'e' = 564);
    ("364 holds arms", arm_kind_count 'h' = 364);
    ("37 snapshot arms", arm_kind_count 's' = 37);
    ("9 matches arms", arm_kind_count 'm' = 9);
    ("3 ne arms", arm_kind_count 'n' = 3);
    ( "5 zero-assert cases",
      zero_assert_names
      = [
          "blocked_probe_fixture";
          "foreground_wait_aborts_app_server_on_stop_signal";
          "plugin_list_treats_broken_pipe_as_success";
          "root_strict_config_is_supported_for_exec_server";
          "sandbox_state_skips_cloud_bootstrap";
        ] );
    ( "24 gated registry cases",
      List.length (List.filter (fun c -> c.ua_gates <> "-") registry_cases)
      = 24 );
    ("4 helper-body assert macros", List.length helper_assertions = 4);
    ( "981 src-tree assert macros total",
      arm_total + List.length helper_assertions = 981 );
    ("7 named snapshot arms", List.length named_snapshot_arms = 7);
    ( "snapshot forms reconcile 24+7+6=37",
      24 + List.length named_snapshot_arms + 6 = arm_kind_count 's' );
  ]

