(* Unit-test surface, tui support round 10 line E census
   (2026-12-28).  Widgets/analytics/ui-tree/top-level
   misc remainder cluster on the round-9 integrated
   base (registered 6,454, residual 953 of 7,407):
   analytics account_layout 14 + dashboard 3 + mouse 3
   + plot 14, pager_overlay 4 + scrolling 2, ui_tree
   generated 1 + allocate 1 + output 4 + prepare 1 +
   text 2 + visual_fixture 15, status helpers 7,
   notifications 3, motion 2, goal_display 2, and
   top-level misc activation/auto-review/security/
   queue/updates/prompt/windows-sandbox 7 = 85 gross,
   all net new (every name checked against all prior
   codex_unit_test_*census*.ml, checks modules, the
   verdicts registry, COVERAGE.md and
   DIFFERENTIAL_SCAN_VERDICTS.md first: 0 already
   unit-registered; four names appear only in
   occurrence harness-name pins, not registration).
   Lion four-way below; D snapshot format frozen,
   state/wording pinned, never auto-accepted; C
   platform blocked = ignored react-input export,
   skip counted visible, never fake-green.  Dual
   caliber, never mixed: A+B semantic pins versus D
   snapshot entries.  Census alone does not reduce
   the residual; executable pins live in
   codex_unit_test_widgets_analytics_ui_tree_misc_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/activation_key_guard_tests.rs";
    "src/analytics/account_layout_tests.rs";
    "src/analytics/dashboard_tests.rs";
    "src/analytics/mouse_tests.rs";
    "src/analytics/plot_tests.rs";
    "src/auto_review_denials.rs";
    "src/goal_display.rs";
    "src/motion.rs";
    "src/notifications/mod.rs";
    "src/pager_overlay.rs";
    "src/pager_overlay/scrolling_tests.rs";
    "src/security_setup_tests.rs";
    "src/session_queue_commands_tests.rs";
    "src/status/helpers.rs";
    "src/ui_tree/generated_tests.rs";
    "src/ui_tree/render/allocate_tests.rs";
    "src/ui_tree/render/output_tests.rs";
    "src/ui_tree/render/prepare_tests.rs";
    "src/ui_tree/render/text_tests.rs";
    "src/ui_tree/visual_fixture_tests.rs";
    "src/updates_cache_tests.rs";
    "src/user_prompt_tests.rs";
    "src/windows_sandbox_tests.rs";
  ]

let entries =
  [
    ("src/analytics/account_layout_tests.rs", 9, "account_layouts_show_reports_and_wrap_navigation", Mock_io);
    ("src/analytics/account_layout_tests.rs", 51, "changing_ranges_and_grouping_preserves_other_reports_and_focus", Mock_io);
    ("src/analytics/account_layout_tests.rs", 118, "business_tokens_filter_models", Mock_io);
    ("src/analytics/account_layout_tests.rs", 160, "account_pending_and_error_do_not_start_reports", Snapshot_golden);
    ("src/analytics/account_layout_tests.rs", 184, "account_reports_request_only_eligible_endpoints_and_refresh", Mock_io);
    ("src/analytics/account_layout_tests.rs", 267, "grouping_cycle_uses_current_server_capabilities", Mock_io);
    ("src/analytics/account_layout_tests.rs", 286, "ungrouped_sections_preserve_configured_g_jump_top", Mock_io);
    ("src/analytics/account_layout_tests.rs", 307, "business_chats_display_only_supplied_dollars", Snapshot_golden);
    ("src/analytics/account_layout_tests.rs", 333, "unsupported_workspace_plans_hide_top_chats_and_skip_loading", Mock_io);
    ("src/analytics/account_layout_tests.rs", 345, "education_plans_hide_top_chats_and_skip_loading", Mock_io);
    ("src/analytics/account_layout_tests.rs", 373, "supported_workspace_plans_enable_top_chats", Mock_io);
    ("src/analytics/account_layout_tests.rs", 389, "unknown_plan_keeps_summary_available_without_billing_reports", Mock_io);
    ("src/analytics/account_layout_tests.rs", 426, "navigation_keeps_its_row_when_sections_change", Mock_io);
    ("src/analytics/account_layout_tests.rs", 451, "taller_report_reveals_more_legend_rows_and_keeps_timestamp_in_controls", Snapshot_golden);
    ("src/analytics/dashboard_tests.rs", 8, "dashboard_focus_uses_marker_and_default_foreground_title", Mock_io);
    ("src/analytics/dashboard_tests.rs", 32, "dashboard_cards_align_and_keep_stable_summary_heights", Snapshot_golden);
    ("src/analytics/dashboard_tests.rs", 80, "overview_closes_on_escape_with_retained_day_details", Mock_io);
    ("src/analytics/mouse_tests.rs", 23, "mouse_routing_keeps_clipped_tabs_and_refresh_targets_account_scoped", Mock_io);
    ("src/analytics/mouse_tests.rs", 68, "clipped_controls_ignore_remapped_keys_and_obsolete_frames", Mock_io);
    ("src/analytics/mouse_tests.rs", 148, "wheel_scrolls_only_the_painted_body_within_its_bounds", Mock_io);
    ("src/analytics/plot_tests.rs", 61, "numeric_axes_use_readable_intervals", Pure_semantic);
    ("src/analytics/plot_tests.rs", 87, "stacked_parts_keep_the_remainder_and_full_denominator", Pure_semantic);
    ("src/analytics/plot_tests.rs", 113, "signed_chart_on_light_terminal", Snapshot_golden);
    ("src/analytics/plot_tests.rs", 124, "signed_chart_on_dark_terminal", Snapshot_golden);
    ("src/analytics/plot_tests.rs", 177, "missing_zero_and_narrow_charts_keep_the_selection_visible", Snapshot_golden);
    ("src/analytics/plot_tests.rs", 242, "zero_credit_history_uses_a_readable_scale", Snapshot_golden);
    ("src/analytics/plot_tests.rs", 270, "partial_cells_use_the_midpoint_and_descend_from_the_baseline", Snapshot_golden);
    ("src/analytics/plot_tests.rs", 312, "oversized_axes_are_hidden_instead_of_truncated", Snapshot_golden);
    ("src/analytics/plot_tests.rs", 347, "selected_callout_keeps_the_authoritative_daily_total", Snapshot_golden);
    ("src/analytics/plot_tests.rs", 368, "narrow_long_range_charts_never_truncate_dates", Snapshot_golden);
    ("src/analytics/plot_tests.rs", 400, "tiny_segments_keep_their_series_color_beside_a_large_day", Snapshot_golden);
    ("src/analytics/plot_tests.rs", 441, "duplicate_message_dates_render_the_full_other_remainder", Snapshot_golden);
    ("src/analytics/plot_tests.rs", 471, "seven_day_totals_render_without_selecting_each_bar", Snapshot_golden);
    ("src/analytics/plot_tests.rs", 500, "narrow_equal_height_totals_remain_separate_numbers", Snapshot_golden);
    ("src/pager_overlay.rs", 558, "footer_hints_display_chords_without_internal_dispatch_keys", Pure_semantic);
    ("src/pager_overlay.rs", 579, "static_overlay_snapshot_basic", Snapshot_golden);
    ("src/pager_overlay.rs", 593, "static_overlay_wraps_long_lines", Snapshot_golden);
    ("src/pager_overlay.rs", 605, "pager_view_content_height_counts_renderables", Pure_semantic);
    ("src/pager_overlay/scrolling_tests.rs", 17, "scrolled_static_renderables_match_clipped_buffer_slices", Mock_io);
    ("src/pager_overlay/scrolling_tests.rs", 71, "fallback_handles_offsets_near_maximum_height", Mock_io);
    ("src/ui_tree/generated_tests.rs", 85, "generated_layouts_preserve_cells", Mock_io);
    ("src/ui_tree/render/allocate_tests.rs", 7, "rounds_cumulative_edges_and_freezes_minima", Pure_semantic);
    ("src/ui_tree/render/output_tests.rs", 13, "retained_text_scales_with_visible_styled_spans", Mock_io);
    ("src/ui_tree/render/output_tests.rs", 60, "repeated_short_paint_preserves_the_taller_measurement", Mock_io);
    ("src/ui_tree/render/output_tests.rs", 84, "plain_repaint_clears_links_and_paints_fills_at_a_new_origin", Mock_io);
    ("src/ui_tree/render/output_tests.rs", 119, "rejects_an_oversized_run_even_when_paint_hides_it", Mock_io);
    ("src/ui_tree/render/prepare_tests.rs", 9, "a_row_measures_whole_children_and_intervening_gaps", Pure_semantic);
    ("src/ui_tree/render/text_tests.rs", 6, "styled_runs_have_the_same_breaks_as_contiguous_text", Pure_semantic);
    ("src/ui_tree/render/text_tests.rs", 18, "chunks_of_a_clean_leaf_share_its_original_buffer", Pure_semantic);
    ("src/ui_tree/visual_fixture_tests.rs", 246, "explicit_blank_padding_matches_omitted_padding", Mock_io);
    ("src/ui_tree/visual_fixture_tests.rs", 256, "rejects_unclosed_hyperlink", Mock_io);
    ("src/ui_tree/visual_fixture_tests.rs", 266, "rejects_linked_glyph_that_claims_the_next_blank_cell", Mock_io);
    ("src/ui_tree/visual_fixture_tests.rs", 276, "rejects_cell_that_spills_into_the_next_row", Mock_io);
    ("src/ui_tree/visual_fixture_tests.rs", 295, "regeneration_requires_explicit_opt_in", Mock_io);
    ("src/ui_tree/visual_fixture_tests.rs", 302, "rejects_invalid_regeneration_setting", Mock_io);
    ("src/ui_tree/visual_fixture_tests.rs", 309, "export_react_inputs", Platform_blocked);
    ("src/ui_tree/visual_fixture_tests.rs", 334, "render_fixtures", Snapshot_golden);
    ("src/ui_tree/visual_fixture_tests.rs", 716, "clearing_a_surrounding_cell_is_observable", Mock_io);
    ("src/ui_tree/visual_fixture_tests.rs", 725, "regeneration_rejects_paint_outside_the_viewport", Mock_io);
    ("src/ui_tree/visual_fixture_tests.rs", 913, "complete_non_stretching_text_is_height_independent", Mock_io);
    ("src/ui_tree/visual_fixture_tests.rs", 925, "complete_nested_columns_are_height_independent", Mock_io);
    ("src/ui_tree/visual_fixture_tests.rs", 971, "nested_clamps_repaint_after_a_resize_and_theme_change", Mock_io);
    ("src/ui_tree/visual_fixture_tests.rs", 1027, "single_line_clamp_preserves_its_sibling_across_viewports", Mock_io);
    ("src/ui_tree/visual_fixture_tests.rs", 1046, "styled_clamp_preserves_whole_graphemes_and_marker_style", Mock_io);
    ("src/status/helpers.rs", 201, "plan_type_display_name_remaps_display_labels", Pure_semantic);
    ("src/status/helpers.rs", 241, "format_directory_display_truncates_halfwidth_sound_marks", Snapshot_golden);
    ("src/status/helpers.rs", 250, "compose_agents_summary_includes_global_agents_path", Mock_io);
    ("src/status/helpers.rs", 266, "compose_agents_summary_collapses_home_and_preserves_project_relative_paths", Snapshot_golden);
    ("src/status/helpers.rs", 292, "compose_agents_summary_names_global_agents_override", Mock_io);
    ("src/status/helpers.rs", 305, "compose_agents_summary_shows_relative_native_and_full_foreign_paths", Snapshot_golden);
    ("src/status/helpers.rs", 327, "compose_agents_summary_orders_global_before_project_agents", Mock_io);
    ("src/notifications/mod.rs", 76, "selects_explicit_notification_method", Pure_semantic);
    ("src/notifications/mod.rs", 87, "supports_osc9_for_supported_terminals", Pure_semantic);
    ("src/notifications/mod.rs", 101, "supports_osc9_for_unsupported_terminals", Pure_semantic);
    ("src/motion.rs", 124, "reduced_motion_activity_indicator_uses_explicit_fallback", Pure_semantic);
    ("src/motion.rs", 144, "reduced_motion_shimmer_text_is_plain_text", Pure_semantic);
    ("src/goal_display.rs", 69, "format_goal_elapsed_seconds_is_compact", Pure_semantic);
    ("src/goal_display.rs", 101, "goal_usage_summary_formats_time_and_budgeted_tokens", Pure_semantic);
    ("src/activation_key_guard_tests.rs", 5, "suppresses_activation_until_release_and_bounds_legacy_presses", Pure_semantic);
    ("src/auto_review_denials.rs", 119, "keeps_only_ten_most_recent_denials", Pure_semantic);
    ("src/security_setup_tests.rs", 5, "security_setup_rejects_unsafe_actions_and_terminal_controls", Pure_semantic);
    ("src/session_queue_commands_tests.rs", 12, "recognizes_only_definitively_unsupported_queue_errors", Pure_semantic);
    ("src/updates_cache_tests.rs", 5, "dismiss_version_creates_cache_file_when_missing", Mock_io);
    ("src/user_prompt_tests.rs", 4, "extract_prompt_request_returns_text_after_last_delimiter", Pure_semantic);
    ("src/windows_sandbox_tests.rs", 7, "windows_sandbox_server_policy_controls_setup_choices", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 22
  && count Mock_io = 40
  && count Render_frame = 0
  && count Snapshot_golden = 22
  && count Platform_blocked = 1
  && skipped_platform_blocked = 1
