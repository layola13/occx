(* Unit-test surface, tui support round E census
   (sandbox line supporting tui, 2026-12-27).
   Analytics + sidebar + dots cluster: analytics 52
   (normalize 10, data 6, tokens 4, plan 8, summary 5,
   styles 2, compact 1, profile_identity 1, recovery 3,
   redesign 3, report_data 2, tasks 1, tool_panel 3,
   chats 3) + sidebar 35 (document 9, files 9,
   path_actions 8, cloud 2, diff 2, open_in_codex 1,
   windows_preview 4) + dots 4 (history, images,
   replies, sending) = 91 of the 7,407 denominator.
   Checked against COVERAGE and prior censuses first:
   sidebar_agent_status 4 was already mapped in the
   agent-center round and is excluded here; no other
   analytics/sidebar/dots test file was mapped.
   Lion four-way: Pure_semantic = A, Mock_io = B
   (load/channel/HTTP harness mocked, assertions
   pinned), Snapshot_golden = D (frame/golden format
   frozen, state/wording pinned), Platform_blocked = C
   (0: sidebar_document tests are cfg(not(windows))
   and run on this host; windows preview/path arms
   simulate windows paths as data branches on Linux,
   nothing skip-counted).  Census alone does not
   reduce the residual; executable pins live in
   codex_unit_test_analytics_sidebar_dots_checks.
   Dual caliber: A+B semantic pins and D snapshot
   entries are reported separately, never mixed. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/analytics/normalize_tests.rs";
    "src/analytics/data_tests.rs";
    "src/analytics/tokens_tests.rs";
    "src/analytics/plan_tests.rs";
    "src/analytics/summary_tests.rs";
    "src/analytics/styles_tests.rs";
    "src/analytics/compact_tests.rs";
    "src/analytics/profile_identity_tests.rs";
    "src/analytics/recovery_tests.rs";
    "src/analytics/redesign_tests.rs";
    "src/analytics/report_data_tests.rs";
    "src/analytics/tasks_tests.rs";
    "src/analytics/tool_panel_tests.rs";
    "src/analytics/chats_tests.rs";
    "src/app/sidebar_document_tests.rs";
    "src/app/sidebar_files_tests.rs";
    "src/app/sidebar_document/path_actions_tests.rs";
    "src/app/sidebar_document/cloud_tests.rs";
    "src/app/sidebar_document/diff_tests.rs";
    "src/app/sidebar_open_in_codex_tests.rs";
    "src/app/sidebar_windows_preview_tests.rs";
    "src/app/dots/history_tests.rs";
    "src/app/dots/images_tests.rs";
    "src/app/dots/replies_tests.rs";
    "src/app/dots/sending_tests.rs";
  ]

let entries =
  [
    ("analytics/normalize_tests.rs", 8, "turn_start_includes_all_features_and_missing_attribution_is_unavailable", Pure_semantic);
    ("analytics/normalize_tests.rs", 46, "signed_credits_keep_daily_activity_when_the_period_nets_to_zero", Pure_semantic);
    ("analytics/normalize_tests.rs", 79, "message_surfaces_include_both_desktop_clients_and_unmapped_counts", Pure_semantic);
    ("analytics/normalize_tests.rs", 114, "enterprise_credit_series_keep_labels_signed_values_and_freshness", Pure_semantic);
    ("analytics/normalize_tests.rs", 147, "credit_timestamps_and_legacy_model_usage_follow_app_fallbacks", Pure_semantic);
    ("analytics/normalize_tests.rs", 168, "count_reports_preserve_explicit_zero_and_omit_unreported_days", Pure_semantic);
    ("analytics/normalize_tests.rs", 200, "legacy_consumer_history_keeps_daily_products_and_models", Pure_semantic);
    ("analytics/normalize_tests.rs", 253, "complete_attribution_wins_consistently_and_incomplete_attribution_is_not_mixed", Pure_semantic);
    ("analytics/normalize_tests.rs", 299, "duplicate_message_dates_preserve_each_records_other_remainder", Pure_semantic);
    ("analytics/normalize_tests.rs", 338, "unsupported_message_groupings_fail_even_without_records", Pure_semantic);
    ("analytics/data_tests.rs", 7, "completed_loads_publish_data_unavailability_and_errors", Mock_io);
    ("analytics/data_tests.rs", 27, "replacing_a_pending_load_cancels_its_request", Mock_io);
    ("analytics/data_tests.rs", 42, "panicking_loads_request_a_frame_and_report_interruption", Mock_io);
    ("analytics/data_tests.rs", 62, "rpc_errors_do_not_expose_server_diagnostics", Pure_semantic);
    ("analytics/data_tests.rs", 78, "extended_chat_load_budget_still_times_out_and_can_be_cancelled", Mock_io);
    ("analytics/data_tests.rs", 99, "compact_counts_round_promote_units_and_preserve_small_adjustments", Pure_semantic);
    ("analytics/tokens_tests.rs", 8, "tokens_use_text_components_and_keep_daily_totals_across_groupings", Pure_semantic);
    ("analytics/tokens_tests.rs", 40, "token_model_filter_retains_components_and_freshness", Pure_semantic);
    ("analytics/tokens_tests.rs", 70, "model_totals_use_reported_total_and_missing_components_remain_unavailable", Pure_semantic);
    ("analytics/tokens_tests.rs", 99, "explicit_zero_model_total_is_reported_without_components", Pure_semantic);
    ("analytics/plan_tests.rs", 33, "resize_keeps_visible_weekly_selection_and_respects_manual_scroll", Snapshot_golden);
    ("analytics/plan_tests.rs", 119, "period_navigation_preserves_unknowns_and_resets_on_new_snapshot", Snapshot_golden);
    ("analytics/plan_tests.rs", 154, "unavailable_empty_and_zero_history_are_distinct", Snapshot_golden);
    ("analytics/plan_tests.rs", 213, "unavailable_consumer_plan_does_not_block_other_reports", Mock_io);
    ("analytics/plan_tests.rs", 246, "plan_escape_collapses_details_before_closing", Mock_io);
    ("analytics/plan_tests.rs", 259, "moving_period_selection_collapses_its_previous_details", Mock_io);
    ("analytics/plan_tests.rs", 299, "invalid_history_returns_safe_errors", Pure_semantic);
    ("analytics/plan_tests.rs", 315, "plan_clocks_follow_preference_and_keep_utc", Snapshot_golden);
    ("analytics/summary_tests.rs", 20, "summary_modes_reflow_and_keep_selection_across_tabs", Snapshot_golden);
    ("analytics/summary_tests.rs", 55, "partial_summary_keeps_missing_values_and_zero", Snapshot_golden);
    ("analytics/summary_tests.rs", 70, "summary_loads_once_per_open_and_does_not_block_other_reports", Mock_io);
    ("analytics/summary_tests.rs", 119, "closing_summary_aborts_its_pending_profile", Mock_io);
    ("analytics/summary_tests.rs", 134, "summary_scroll_hints_follow_overflow_and_grouping_wraps", Snapshot_golden);
    ("analytics/styles_tests.rs", 27, "analytics_sections_adapt_to_terminal_colors", Snapshot_golden);
    ("analytics/styles_tests.rs", 131, "chat_selection_keeps_a_highlighted_trailing_blank_after_wrapping", Snapshot_golden);
    ("analytics/compact_tests.rs", 5, "report_headlines_and_axes_compact_large_values", Snapshot_golden);
    ("analytics/profile_identity_tests.rs", 6, "profile_rejects_account_change_during_success_or_error_response", Mock_io);
    ("analytics/recovery_tests.rs", 6, "report_controls_show_dates_and_update_time", Mock_io);
    ("analytics/recovery_tests.rs", 19, "twelve_hour_metadata_keeps_utc_across_renderers", Snapshot_golden);
    ("analytics/recovery_tests.rs", 55, "tall_reports_use_available_height_and_wide_reports_put_details_beside_plot", Snapshot_golden);
    ("analytics/redesign_tests.rs", 6, "reports_keep_tabs_fixed_and_expose_data_on_small_screens", Snapshot_golden);
    ("analytics/redesign_tests.rs", 25, "keyboard_tabs_and_help_preserve_report_reading_position", Snapshot_golden);
    ("analytics/redesign_tests.rs", 87, "dashboard_navigation_scrolls_to_selected_card", Mock_io);
    ("analytics/report_data_tests.rs", 5, "typed_usage_preserves_missing_counts_and_supplied_zero", Pure_semantic);
    ("analytics/report_data_tests.rs", 34, "typed_message_records_keep_independent_daily_remainders", Pure_semantic);
    ("analytics/tasks_tests.rs", 14, "consumer_roots_include_paginated_archived_descendants_and_keep_missing_usage", Mock_io);
    ("analytics/tool_panel_tests.rs", 8, "analytics_tools_reflow_and_keep_independent_days", Mock_io);
    ("analytics/tool_panel_tests.rs", 47, "analytics_tools_handle_empty_days_and_independent_failures", Mock_io);
    ("analytics/tool_panel_tests.rs", 78, "analytics_tool_names_preserve_acronyms_and_distinct_namespaces", Pure_semantic);
    ("analytics/chats_tests.rs", 14, "incomplete_chat_batches_retain_available_estimates_without_inventing_zeroes", Mock_io);
    ("analytics/chats_tests.rs", 46, "indexed_chat_listing_restarts_on_database_error_and_keeps_estimate_budget", Mock_io);
    ("analytics/chats_tests.rs", 188, "unavailable_chat_batches_bound_requests_during_an_outage", Mock_io);
    ("app/sidebar_document_tests.rs", 21, "sidebar_links_restore_hidden_and_unfocused_tabs_until_a_manual_switch", Mock_io);
    ("app/sidebar_document_tests.rs", 135, "focused_markdown_link_opens_read_only_preview_only_with_workspace", Mock_io);
    ("app/sidebar_document_tests.rs", 1249, "folder_retry_symlink_updates_and_matching_tabs", Mock_io);
    ("app/sidebar_document_tests.rs", 1380, "closing_a_preview_waits_for_image_decoding", Mock_io);
    ("app/sidebar_document_tests.rs", 1410, "binary_preview_notice_depends_on_contents", Snapshot_golden);
    ("app/sidebar_document_tests.rs", 1461, "preview_error_keeps_the_filename_visible_in_a_narrow_pane", Snapshot_golden);
    ("app/sidebar_document_tests.rs", 1517, "file_ranges_clamp_to_source_and_keep_grapheme_offsets", Pure_semantic);
    ("app/sidebar_document_tests.rs", 1559, "file_ranges_highlight_wrapped_rows_and_blank_lines", Snapshot_golden);
    ("app/sidebar_document_tests.rs", 1577, "file_ranges_keep_syntax_foregrounds_on_light_dark_and_unknown_backgrounds", Snapshot_golden);
    ("app/sidebar_files_tests.rs", 19, "foreign_server_paths_can_be_previewed_by_the_app_server", Pure_semantic);
    ("app/sidebar_files_tests.rs", 34, "posix_drive_names_are_local_but_network_shares_stay_display_only", Pure_semantic);
    ("app/sidebar_files_tests.rs", 67, "sidebar_files_chooser_matches_the_grouped_file_inventory", Snapshot_golden);
    ("app/sidebar_files_tests.rs", 377, "sidebar_files_follow_latest_mentions_and_preserve_selection", Mock_io);
    ("app/sidebar_files_tests.rs", 403, "sidebar_files_scrolls_the_body_without_wrapping_or_moving_the_wheel_selection", Snapshot_golden);
    ("app/sidebar_files_tests.rs", 523, "files_from_missed_pages_precede_older_cached_paths_and_reader_opens", Snapshot_golden);
    ("app/sidebar_files_tests.rs", 550, "sidebar_files_keeps_remote_paths_for_the_owning_reader", Pure_semantic);
    ("app/sidebar_files_tests.rs", 583, "sidebar_files_skip_local_directories_and_keep_extensionless_files", Pure_semantic);
    ("app/sidebar_files_tests.rs", 620, "sidebar_files_respect_page_boundaries_for_typed_voice_and_review_items", Mock_io);
    ("app/sidebar_document/path_actions_tests.rs", 10, "launch_and_copy_do_not_hide_each_others_errors", Pure_semantic);
    ("app/sidebar_document/path_actions_tests.rs", 43, "unconfirmed_copy_reveals_path_and_feedback_expires", Pure_semantic);
    ("app/sidebar_document/path_actions_tests.rs", 64, "dismissal_keeps_copy_feedback_without_reopening_the_path", Pure_semantic);
    ("app/sidebar_document/path_actions_tests.rs", 84, "local_media_keeps_click_targets_when_shortcuts_conflict", Snapshot_golden);
    ("app/sidebar_document/path_actions_tests.rs", 211, "failed_reveal_keeps_finder_and_path_buttons_available", Snapshot_golden);
    ("app/sidebar_document/path_actions_tests.rs", 239, "file_identity_and_open_eligibility_are_independent_of_text_preview", Pure_semantic);
    ("app/sidebar_document/path_actions_tests.rs", 278, "image_actions_fit_the_remaining_rows", Snapshot_golden);
    ("app/sidebar_document/path_actions_tests.rs", 407, "windows_files_use_notepad_only_for_text_and_reject_replacements", Mock_io);
    ("app/sidebar_document/cloud_tests.rs", 24, "live_and_saved_cloud_replies_open_the_original_computers_file", Mock_io);
    ("app/sidebar_document/cloud_tests.rs", 202, "parked_links_use_the_streaming_computer_before_completion", Mock_io);
    ("app/sidebar_document/diff_tests.rs", 37, "slash_diff_opens_one_reader_and_only_the_latest_result_updates_it", Mock_io);
    ("app/sidebar_document/diff_tests.rs", 147, "large_diff_keeps_its_last_hunk_visible_across_resize_and_refresh", Snapshot_golden);
    ("app/sidebar_open_in_codex_tests.rs", 27, "open_in_codex_reveals_a_file_when_the_calling_thread_returns", Mock_io);
    ("app/sidebar_windows_preview_tests.rs", 16, "windows_text_preview_uses_the_workspace_and_existing_reader", Mock_io);
    ("app/sidebar_windows_preview_tests.rs", 185, "windows_preview_recovers_when_an_editor_releases_its_write_handle", Mock_io);
    ("app/sidebar_windows_preview_tests.rs", 218, "windows_tabs_preserve_the_spelling_of_each_file", Pure_semantic);
    ("app/sidebar_windows_preview_tests.rs", 247, "windows_load_deadline_covers_verification_and_retry_ignores_unchanged_metadata", Mock_io);
    ("app/dots/history_tests.rs", 10, "receipt_tracks_the_latest_outgoing_message", Pure_semantic);
    ("app/dots/images_tests.rs", 8, "a_late_download_failure_cannot_erase_a_recovered_upload", Mock_io);
    ("app/dots/replies_tests.rs", 9, "reply_refresh_reaches_a_displaced_message_after_a_gap_or_cursor_expiry", Pure_semantic);
    ("app/dots/sending_tests.rs", 8, "ready_correction_waits_for_original_but_another_room_does_not", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 91
  && count Pure_semantic = 32
  && count Mock_io = 34
  && count Render_frame = 0
  && count Snapshot_golden = 25
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
