(* Unit-test surface, tui support line D census
   (cli line supporting tui, 2026-12-27).  History-cell
   auxiliary + transcript-view auxiliary cluster:
   history_cell base 2 + computer_activity 5 + dynamic
   2 + hook_cell 7 + mcp 12 + messages 15 + patches 6 +
   plans 2 + request_user_input 1 + search 4 +
   separators 9 + session_transcript 2 + warnings 2
   = 69, plus transcript_view activity 3 + bookmark 3 +
   composer_gap 4 + copy_on_select 4 + diff_source 3
   = 17; total 86 of the 7,407 denominator.  Checked
   against every prior unit-test census: none of these
   86 names was mapped before.  Lion four-way:
   Pure_semantic = A (32), Mock_io = B (19, tempdir /
   mouse-key / paused-clock harness mocked, assertions
   pinned), Snapshot_golden = D (35, golden format
   frozen, state/wording pinned), Platform_blocked = C
   (0: cfg(windows)/cfg(unix) arms in patches_tests are
   data branches, the Linux arm runs on this host,
   nothing skip-counted, nothing fake-cleared).
   Dual caliber: A+B semantic pins (51) and D snapshot
   entries (35) reported separately, never mixed.
   Census alone does not reduce the residual;
   executable pins live in
   codex_unit_test_history_transcript_aux_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/history_cell/base_tests.rs";
    "src/history_cell/computer_activity_tests.rs";
    "src/history_cell/dynamic_tests.rs";
    "src/history_cell/hook_cell.rs";
    "src/history_cell/mcp_tests.rs";
    "src/history_cell/messages_tests.rs";
    "src/history_cell/patches_tests.rs";
    "src/history_cell/plans_tests.rs";
    "src/history_cell/request_user_input_tests.rs";
    "src/history_cell/search_tests.rs";
    "src/history_cell/separators_tests.rs";
    "src/history_cell/session_transcript_tests.rs";
    "src/history_cell/warnings_tests.rs";
    "src/transcript_view/activity_tests.rs";
    "src/transcript_view/bookmark_tests.rs";
    "src/transcript_view/composer_gap_tests.rs";
    "src/transcript_view/copy_on_select_tests.rs";
    "src/transcript_view/diff_source_tests.rs" ]

let entries =
  [
    ("history_cell/base_tests.rs", 7, "prefixed_wrapping_retains_one_source_line_across_widths_and_gutters", Pure_semantic);
    ("history_cell/base_tests.rs", 76, "prefixed_wrapping_keeps_hard_lines_distinct_even_when_their_text_repeats", Pure_semantic);
    ("history_cell/computer_activity_tests.rs", 36, "prepending_completed_history_preserves_the_pending_call_clock", Pure_semantic);
    ("history_cell/computer_activity_tests.rs", 68, "computer_activity_active_and_interrupted", Snapshot_golden);
    ("history_cell/computer_activity_tests.rs", 87, "computer_activity_prioritizes_errors_and_images_without_reordering", Snapshot_golden);
    ("history_cell/computer_activity_tests.rs", 146, "computer_activity_completed_and_transport_errors_keep_full_details", Snapshot_golden);
    ("history_cell/computer_activity_tests.rs", 179, "computer_activity_preview_handles_unicode_and_long_diagnostics", Snapshot_golden);
    ("history_cell/dynamic_tests.rs", 28, "dynamic_status_and_output_match_persisted_presentations", Snapshot_golden);
    ("history_cell/dynamic_tests.rs", 79, "dynamic_preview_reports_hidden_lines_and_retains_full_output", Snapshot_golden);
    ("history_cell/hook_cell.rs", 554, "completed_hook_system_message_uses_dim_provenance_and_hides_context", Pure_semantic);
    ("history_cell/hook_cell.rs", 580, "completed_hook_system_message_renders_ansi_styles", Snapshot_golden);
    ("history_cell/hook_cell.rs", 603, "completed_hook_with_only_context_is_quiet_on_every_tui_surface", Pure_semantic);
    ("history_cell/hook_cell.rs", 620, "running_hook_summary_uses_only_revealed_messages", Mock_io);
    ("history_cell/hook_cell.rs", 680, "completed_hook_non_context_entries_are_not_truncated", Pure_semantic);
    ("history_cell/hook_cell.rs", 705, "unsuccessful_hooks_use_bold_red_bullets_and_actionable_details", Pure_semantic);
    ("history_cell/hook_cell.rs", 737, "completed_stop_hook_multiline_system_message_prefixes_first_line_only", Pure_semantic);
    ("history_cell/mcp_tests.rs", 11, "mcp_inventory_connection_states", Snapshot_golden);
    ("history_cell/mcp_tests.rs", 80, "mcp_inventory_older_app_server_authentication", Snapshot_golden);
    ("history_cell/mcp_tests.rs", 147, "mcp_preview_shares_one_limit_across_blocks_and_preserves_transcript", Snapshot_golden);
    ("history_cell/mcp_tests.rs", 203, "code_mode_output_shares_a_row_budget_across_blocks", Snapshot_golden);
    ("history_cell/mcp_tests.rs", 247, "code_mode_output_preserves_trailing_failure_diagnostics_in_transcript", Snapshot_golden);
    ("history_cell/mcp_tests.rs", 292, "code_mode_output_row_budget_applies_after_wrapping_and_to_errors", Pure_semantic);
    ("history_cell/mcp_tests.rs", 356, "projected_content_preserves_full_rendering", Pure_semantic);
    ("history_cell/mcp_tests.rs", 399, "projected_image_marker_still_requires_a_complete_image", Pure_semantic);
    ("history_cell/mcp_tests.rs", 416, "code_mode_preserves_text_fields_on_nontext_and_unknown_blocks", Snapshot_golden);
    ("history_cell/mcp_tests.rs", 547, "titled_image_call_keeps_error_and_full_title_when_narrow", Snapshot_golden);
    ("history_cell/mcp_tests.rs", 618, "code_mode_transcript_preserves_long_code_and_indentation_across_wrapping", Pure_semantic);
    ("history_cell/mcp_tests.rs", 647, "mcp_result_preview_preserves_source_text_and_excludes_tree_gutters", Pure_semantic);
    ("history_cell/messages_tests.rs", 6, "typed_prompt_markdown_keeps_the_prompt_gutter_and_links", Snapshot_golden);
    ("history_cell/messages_tests.rs", 50, "user_prompt_urls_keep_destinations_across_widths", Snapshot_golden);
    ("history_cell/messages_tests.rs", 106, "local_image_only_user_message_remains_visible", Snapshot_golden);
    ("history_cell/messages_tests.rs", 120, "mixed_image_labels_preserve_existing_placeholders_without_duplicates", Snapshot_golden);
    ("history_cell/messages_tests.rs", 136, "sanitizer_borrows_clean_text_and_removes_control_sequences", Pure_semantic);
    ("history_cell/messages_tests.rs", 170, "sanitizer_preserves_owned_buffer_for_clean_and_edge_trimmed_text", Pure_semantic);
    ("history_cell/messages_tests.rs", 193, "sanitizer_preallocates_owned_multi_fragment_text", Pure_semantic);
    ("history_cell/messages_tests.rs", 204, "spoken_user_messages_have_a_red_chevron_without_changing_raw_text", Snapshot_golden);
    ("history_cell/messages_tests.rs", 269, "finalized_markdown_reuses_rendered_transcript_lines", Pure_semantic);
    ("history_cell/messages_tests.rs", 286, "finalized_assistant_file_citation_renders_as_local_path_snapshot", Snapshot_golden);
    ("history_cell/messages_tests.rs", 302, "finalized_markdown_cache_misses_when_width_or_render_style_changes", Pure_semantic);
    ("history_cell/messages_tests.rs", 324, "raw_markdown_bypasses_the_rich_render_cache", Pure_semantic);
    ("history_cell/messages_tests.rs", 339, "visualization_directives_are_not_cached", Pure_semantic);
    ("history_cell/messages_tests.rs", 353, "spoken_artifacts_link_only_real_workspace_files_and_preserve_existing_urls", Mock_io);
    ("history_cell/messages_tests.rs", 438, "spoken_windows_relative_paths_keep_original_text_and_link_the_workspace_file", Mock_io);
    ("history_cell/patches_tests.rs", 7, "compact_patches_retain_full_changes_and_failure_details", Snapshot_golden);
    ("history_cell/patches_tests.rs", 50, "generated_images_keep_the_label_without_linking_a_different_machine", Pure_semantic);
    ("history_cell/patches_tests.rs", 108, "a_display_name_is_not_a_local_image", Pure_semantic);
    ("history_cell/patches_tests.rs", 130, "viewed_image_retains_original_path_in_details", Pure_semantic);
    ("history_cell/patches_tests.rs", 164, "viewed_image_narrow_summary", Mock_io);
    ("history_cell/patches_tests.rs", 190, "failed_patch_keeps_diagnostics_beyond_the_legacy_preview", Pure_semantic);
    ("history_cell/plans_tests.rs", 4, "finalized_plan_reuses_rendered_transcript_lines", Pure_semantic);
    ("history_cell/plans_tests.rs", 27, "finalized_plan_file_citation_renders_as_local_path_snapshot", Snapshot_golden);
    ("history_cell/request_user_input_tests.rs", 8, "completed_and_interrupted_results", Snapshot_golden);
    ("history_cell/search_tests.rs", 4, "web_action_labels_and_missing_details", Snapshot_golden);
    ("history_cell/search_tests.rs", 41, "web_action_compact_display_preserves_transcript_and_raw_details", Snapshot_golden);
    ("history_cell/search_tests.rs", 67, "pending_web_action_and_legacy_query", Snapshot_golden);
    ("history_cell/search_tests.rs", 82, "batched_search_retains_each_query", Snapshot_golden);
    ("history_cell/separators_tests.rs", 21, "completion_label_shows_known_durations_including_short_turns", Snapshot_golden);
    ("history_cell/separators_tests.rs", 53, "completion_label_includes_date_when_viewed_on_another_day", Snapshot_golden);
    ("history_cell/separators_tests.rs", 68, "completion_uses_twelve_hour_time_at_midnight_noon_and_afternoon", Snapshot_golden);
    ("history_cell/separators_tests.rs", 84, "completion_uses_twenty_four_hour_time_with_dates_and_wrapping", Snapshot_golden);
    ("history_cell/separators_tests.rs", 117, "completion_without_metadata_has_no_visible_or_raw_lines", Pure_semantic);
    ("history_cell/separators_tests.rs", 125, "completion_without_timestamp_retains_known_elapsed_duration", Snapshot_golden);
    ("history_cell/separators_tests.rs", 134, "completion_wraps_metadata_and_preserves_unwrapped_raw_text", Snapshot_golden);
    ("history_cell/separators_tests.rs", 167, "completion_renders_with_dim_default_colors", Pure_semantic);
    ("history_cell/separators_tests.rs", 191, "completion_rendering_uses_the_captured_display_date", Snapshot_golden);
    ("history_cell/session_transcript_tests.rs", 14, "wheel_at_hidden_session_header_keeps_the_loaded_message_anchor", Mock_io);
    ("history_cell/session_transcript_tests.rs", 63, "session_information_waits_for_older_pages_and_reappears_after_completion", Mock_io);
    ("history_cell/warnings_tests.rs", 6, "usage_warnings_render_in_both_transcripts_including_composites", Pure_semantic);
    ("history_cell/warnings_tests.rs", 46, "warning_count_deduplicates_messages_mcp_summaries_and_composites", Pure_semantic);
    ("transcript_view/activity_tests.rs", 22, "visible_updates_and_empty_tail_cells_do_not_report_activity", Mock_io);
    ("transcript_view/activity_tests.rs", 39, "unchanged_live_revisions_do_not_report_activity_but_hidden_text_does", Mock_io);
    ("transcript_view/activity_tests.rs", 70, "escape_closes_selection_and_search_before_returning_to_latest", Mock_io);
    ("transcript_view/bookmark_tests.rs", 7, "cancel_restores_both_positions_after_resize_and_pagination", Mock_io);
    ("transcript_view/bookmark_tests.rs", 37, "following_origin_returns_to_new_output_in_original_presentation", Mock_io);
    ("transcript_view/bookmark_tests.rs", 56, "cancel_restores_a_group_replaced_during_browsing", Mock_io);
    ("transcript_view/composer_gap_tests.rs", 13, "pending_copy_feedback_survives_expiry_and_selection_replacement", Mock_io);
    ("transcript_view/composer_gap_tests.rs", 84, "copy_feedback_is_right_aligned_and_does_not_claim_terminal_delivery", Snapshot_golden);
    ("transcript_view/composer_gap_tests.rs", 117, "feedback_releases_navigation_targets_and_expiry_restores_them", Mock_io);
    ("transcript_view/composer_gap_tests.rs", 148, "tip_links_follow_alignment_and_release_stale_targets", Mock_io);
    ("transcript_view/copy_on_select_tests.rs", 25, "copy_on_select_waits_for_release_and_confirmed_delivery", Mock_io);
    ("transcript_view/copy_on_select_tests.rs", 144, "copy_on_select_copies_word_and_line_on_release_without_dragging", Mock_io);
    ("transcript_view/copy_on_select_tests.rs", 178, "copy_on_select_preserves_link_activation_and_ignores_empty_drags", Mock_io);
    ("transcript_view/copy_on_select_tests.rs", 225, "x11_release_preserves_primary_when_auto_copy_is_disabled", Mock_io);
    ("transcript_view/diff_source_tests.rs", 12, "wrapped_added_code_keeps_indentation_and_graphemes_when_copied_and_resized", Pure_semantic);
    ("transcript_view/diff_source_tests.rs", 38, "annotated_diff_preserves_the_existing_hard_wrapped_visual_output", Pure_semantic);
    ("transcript_view/diff_source_tests.rs", 62, "updated_diff_copy_includes_signs_but_no_line_number_gutters", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 86
  && count Pure_semantic = 32
  && count Mock_io = 19
  && count Render_frame = 0
  && count Snapshot_golden = 35
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
