(* Unit-test surface, tui support round 7 line C census
   (2026-12-27).  Chatwidget status-surface remainder +
   adjacent status/statusline clusters on the round-6
   integrated base (registered 4,922, residual 2,485 of
   7,407): chatwidget status surface 3 + statusline
   state 3 + transcript 1 + turn lifecycle 2 = 9 (the
   only unregistered chatwidget tests left; the two
   chatwidget/status_state tests were already counted
   in the expansion round and are not re-claimed) +
   status card 39 + rate limits 2 + remote connection
   4 + thread usage 3 + statusline-provider discovery
   7 + inventory 3 + provider 4 + branch summary 6 +
   summary shimmer 4 + thread color 3 = 84 gross, all
   net new (checked by name against every prior
   codex_unit_test_*census*.ml and by file against the
   verdicts registry clusters), blocked 0.  Lion
   four-way below; dual caliber, never mixed: A+B
   semantic 63 (A 37 + B 26) versus D snapshot frozen
   21, C 0.  Pin/live dual count: executable pins 84,
   live-wired 0 (registered unwired gap: live loops do
   not yet delegate to the new state module).  Census
   alone does not reduce the residual; pins live in
   codex_unit_test_chatwidget_status_surface_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/chatwidget/tests/status_surface_command_tests.rs";
    "src/chatwidget/tests/statusline_state_tests.rs";
    "src/chatwidget/transcript.rs";
    "src/chatwidget/turn_lifecycle.rs";
    "src/status/tests.rs";
    "src/status/rate_limits.rs";
    "src/status/remote_connection.rs";
    "src/status/thread_usage_tests.rs";
    "src/statusline_provider/discovery_tests.rs";
    "src/statusline_provider/inventory_tests.rs";
    "src/statusline_provider_tests.rs";
    "src/branch_summary.rs";
    "src/summary_shimmer_tests.rs";
    "src/thread_color_tests.rs";
  ]

let entries =
  [
    ("status_surface_command_tests.rs", 29, "built_in_statusline_accepts_a_second_enter", Mock_io);
    ("status_surface_command_tests.rs", 41, "inline_status_surface_commands_are_session_only_and_atomic", Mock_io);
    ("status_surface_command_tests.rs", 149, "session_status_surface_overrides_follow_thread_state_and_editor_saves", Mock_io);
    ("statusline_state_tests.rs", 11, "statusline_state_projects_the_displayed_settings", Mock_io);
    ("statusline_state_tests.rs", 59, "statusline_totals_use_the_reported_token_breakdown", Mock_io);
    ("statusline_state_tests.rs", 103, "statusline_context_uses_the_footer_window_and_percentage", Mock_io);
    ("transcript.rs", 193, "active_cell_revision_wraps", Pure_semantic);
    ("turn_lifecycle.rs", 197, "start_and_finish_update_running_state", Pure_semantic);
    ("turn_lifecycle.rs", 212, "budget_limited_turn_ids_are_consumed", Pure_semantic);
    ("tests.rs", 62, "stale_monthly_limit_marks_fresh_rolling_snapshot_stale", Pure_semantic);
    ("tests.rs", 250, "status_snapshot_includes_reasoning_details", Snapshot_golden);
    ("tests.rs", 333, "status_snapshot_shows_chatgpt_plan_without_email", Mock_io);
    ("tests.rs", 436, "status_permissions_non_default_workspace_write_uses_workspace_label", Pure_semantic);
    ("tests.rs", 461, "status_permissions_named_read_only_profile_shows_builtin_label", Pure_semantic);
    ("tests.rs", 484, "status_permissions_read_only_profile_shows_additional_writable_roots", Pure_semantic);
    ("tests.rs", 514, "status_permissions_named_workspace_profile_shows_builtin_label", Pure_semantic);
    ("tests.rs", 537, "status_permissions_workspace_auto_review_shows_reviewer_label", Pure_semantic);
    ("tests.rs", 561, "status_permissions_named_profile_shows_additional_writable_roots", Pure_semantic);
    ("tests.rs", 590, "status_permissions_workspace_roots_show_additional_directories", Pure_semantic);
    ("tests.rs", 622, "status_permissions_workspace_roots_include_profile_defined_directories", Pure_semantic);
    ("tests.rs", 658, "status_permissions_broadened_workspace_profile_shows_builtin_label", Pure_semantic);
    ("tests.rs", 686, "status_permissions_user_defined_profile_shows_name", Pure_semantic);
    ("tests.rs", 704, "status_snapshot_shows_active_user_defined_profile", Snapshot_golden);
    ("tests.rs", 751, "status_uses_server_provider_id_and_auth_requirement", Mock_io);
    ("tests.rs", 840, "status_snapshot_shows_auto_review_permissions", Snapshot_golden);
    ("tests.rs", 888, "status_permissions_full_disk_managed_with_network_is_danger_full_access", Pure_semantic);
    ("tests.rs", 911, "status_permissions_full_disk_managed_without_network_is_external_sandbox", Pure_semantic);
    ("tests.rs", 934, "status_snapshot_includes_forked_from", Snapshot_golden);
    ("tests.rs", 989, "status_snapshot_includes_monthly_limit", Snapshot_golden);
    ("tests.rs", 1056, "status_snapshot_provider_monthly_spend", Snapshot_golden);
    ("tests.rs", 1127, "status_snapshot_includes_enterprise_monthly_credit_limit", Snapshot_golden);
    ("tests.rs", 1216, "status_snapshot_uses_generic_limit_labels_for_unsupported_windows", Snapshot_golden);
    ("tests.rs", 1287, "status_renders_unlimited_rounded_or_available_credits", Pure_semantic);
    ("tests.rs", 1352, "status_card_token_usage_excludes_cached_tokens", Pure_semantic);
    ("tests.rs", 1399, "status_wraps_long_paths_and_session_ids_without_losing_text", Pure_semantic);
    ("tests.rs", 1455, "status_snapshot_wraps_in_narrow_terminal", Snapshot_golden);
    ("tests.rs", 1525, "status_snapshot_wraps_halfwidth_kana_in_narrow_terminal", Snapshot_golden);
    ("tests.rs", 1565, "status_snapshot_shows_missing_limits_message", Snapshot_golden);
    ("tests.rs", 1614, "status_snapshot_uses_default_reasoning_when_config_empty", Snapshot_golden);
    ("tests.rs", 1710, "status_snapshot_shows_refreshing_limits_notice", Snapshot_golden);
    ("tests.rs", 1779, "status_snapshot_includes_credits_and_limits", Snapshot_golden);
    ("tests.rs", 1857, "status_snapshot_shows_unavailable_limits_message", Snapshot_golden);
    ("tests.rs", 1919, "status_snapshot_treats_refreshing_empty_limits_as_unavailable", Pure_semantic);
    ("tests.rs", 1981, "status_snapshot_shows_stale_limits_message", Snapshot_golden);
    ("tests.rs", 2052, "status_snapshot_cached_limits_hide_credits_without_flag", Snapshot_golden);
    ("tests.rs", 2127, "status_context_window_uses_last_usage", Pure_semantic);
    ("tests.rs", 2193, "status_permissions_include_executor_profile_root", Snapshot_golden);
    ("tests.rs", 2226, "reset_timestamps_follow_clock_preference", Snapshot_golden);
    ("rate_limits.rs", 553, "non_codex_single_limit_renders_combined_row", Pure_semantic);
    ("rate_limits.rs", 603, "non_codex_multi_limit_keeps_group_row", Pure_semantic);
    ("remote_connection.rs", 182, "remote_connection_status_value_formats_display_value", Pure_semantic);
    ("remote_connection.rs", 238, "server_version_notice_uses_client_release_policy", Pure_semantic);
    ("remote_connection.rs", 266, "update_command_is_only_suggested_for_implicit_local_daemon", Pure_semantic);
    ("remote_connection.rs", 311, "notice_key_identifies_socket_and_server_home_across_connection_modes", Pure_semantic);
    ("thread_usage_tests.rs", 9, "thread_usage_breakdown_groups_aggregate_model_credit_percentages", Pure_semantic);
    ("thread_usage_tests.rs", 53, "thread_usage_credit_formatting_rounds_to_one_decimal_place", Pure_semantic);
    ("thread_usage_tests.rs", 65, "thread_usage_model_names_match_desktop_display_names", Pure_semantic);
    ("discovery_tests.rs", 121, "a_fast_inventory_publishes_each_server_without_named_probes", Mock_io);
    ("discovery_tests.rs", 146, "late_inventory_frees_probe_slots_and_keeps_discovering_servers", Mock_io);
    ("discovery_tests.rs", 187, "a_late_page_preserves_completed_probes_and_unanswered_names_time_out", Mock_io);
    ("discovery_tests.rs", 223, "a_cold_picker_and_configured_provider_have_independent_deadlines", Mock_io);
    ("discovery_tests.rs", 260, "closing_cancels_requests_and_reopening_reads_the_current_inventory", Mock_io);
    ("discovery_tests.rs", 281, "completed_inventory_probes_a_missing_cached_name_immediately", Mock_io);
    ("discovery_tests.rs", 295, "repeated_inventory_cursor_reports_failure_after_the_first_catalog", Mock_io);
    ("inventory_tests.rs", 20, "global_inventory_ignores_the_startup_projects_overrides", Mock_io);
    ("inventory_tests.rs", 117, "global_pages_preserve_catalogs_and_skip_hosted_or_unidentified_transports", Mock_io);
    ("inventory_tests.rs", 172, "targeted_inventory_rejects_another_server", Mock_io);
    ("statusline_provider_tests.rs", 27, "a_tool_contributes_exactly_one_valid_statusline_entry", Pure_semantic);
    ("statusline_provider_tests.rs", 85, "picker_choice_reads_the_displayed_threads_uri_with_the_snapshot", Mock_io);
    ("statusline_provider_tests.rs", 145, "visible_project_registration_blocks_the_selected_provider", Mock_io);
    ("statusline_provider_tests.rs", 196, "selecting_a_plugin_requires_the_globally_advertised_tool_and_the_connected_owner", Mock_io);
    ("branch_summary.rs", 537, "branch_diff_stats_prefers_remote_default_ref_over_stale_local_branch", Mock_io);
    ("branch_summary.rs", 588, "open_pull_request_uses_current_branch_view_first", Mock_io);
    ("branch_summary.rs", 614, "stalled_policy_read_skips_gh_and_commit_fallback", Mock_io);
    ("branch_summary.rs", 641, "open_pull_request_falls_back_to_parent_repo_commit_lookup", Mock_io);
    ("branch_summary.rs", 700, "status_line_pr_view_parser_requires_open_pr", Pure_semantic);
    ("branch_summary.rs", 720, "status_line_pr_fallback_searches_parent_repo_first", Pure_semantic);
    ("summary_shimmer_tests.rs", 22, "rtl_headers_remain_stable_during_the_sweep", Snapshot_golden);
    ("summary_shimmer_tests.rs", 64, "short_and_long_labels_sweep_smoothly_in_both_themes", Snapshot_golden);
    ("summary_shimmer_tests.rs", 116, "working_has_overlapping_highlights_without_frame_to_frame_flashes", Pure_semantic);
    ("summary_shimmer_tests.rs", 160, "sweep_preserves_combining_characters_and_emoji_clusters", Pure_semantic);
    ("thread_color_tests.rs", 10, "assignments_reach_all_fourteen_default_accents", Pure_semantic);
    ("thread_color_tests.rs", 26, "theme_colors_are_preserved_without_a_replacement_palette", Pure_semantic);
    ("thread_color_tests.rs", 74, "theme_revision_refreshes_the_cached_palette", Mock_io);
  ]

let count_class cls =
  List.length (List.filter (fun (_, _, _, c) -> c = cls) entries)

let gross_mapped = List.length entries
let blocked_tests = count_class Platform_blocked
let semantic_pins =
  count_class Pure_semantic + count_class Mock_io
let snapshot_frozen = count_class Snapshot_golden
let executable_pins = gross_mapped - blocked_tests
let live_wired = 0

let census_pin =
  gross_mapped = 84
  && count_class Pure_semantic = 37
  && count_class Mock_io = 26
  && snapshot_frozen = 21
  && blocked_tests = 0
  && semantic_pins = 63
  && semantic_pins + snapshot_frozen + blocked_tests
     = gross_mapped
  && executable_pins = 84
  && live_wired = 0
  && List.length files = 14
