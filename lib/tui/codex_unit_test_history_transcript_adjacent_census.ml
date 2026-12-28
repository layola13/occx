(* Unit-test surface, tui support round 4 line D census
   (2026-12-27).  History-cell tail (remaining 36 of
   history_cell/tests.rs) + transcript image 2 +
   thread-transcript computer/tools 8 + transcript-view
   follow/footer/layout/prompt-header/turn-details/
   right-click 39 = 85 of 7,407, checked name by name
   against every prior codex_unit_test_*census*.ml and
   the verdicts registry: none was mapped before; the
   round-3 main render and diff/exec/git-diff render
   clusters are avoided, so gross = net new = 85.
   Lion four-way counts in census_pin.  Dual caliber:
   A+B semantic pins and D snapshot entries reported
   separately, never mixed; snapshot format frozen,
   state/wording pinned.  Census alone does not reduce
   the residual; pins live in
   codex_unit_test_history_transcript_adjacent_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files = ["src/history_cell/tests.rs"; "src/thread_transcript/computer_groups_tests.rs"; "src/thread_transcript/tools_tests.rs"; "src/transcript_image_tests.rs"; "src/transcript_view/follow_control_tests.rs"; "src/transcript_view/footer_tests.rs"; "src/transcript_view/layout_tests.rs"; "src/transcript_view/prompt_header_tests.rs"; "src/transcript_view/right_click_copy_tests.rs"; "src/transcript_view/turn_details_tests.rs"]

let entries =
  [

    ("src/history_cell/tests.rs", 2185, "user_history_cell_wraps_and_prefixes_each_line_snapshot", Snapshot_golden);
    ("src/history_cell/tests.rs", 2205, "user_history_cell_wraps_long_urls_inside_the_message_gutter", Pure_semantic);
    ("src/history_cell/tests.rs", 2261, "user_history_cell_renders_remote_image_urls", Pure_semantic);
    ("src/history_cell/tests.rs", 2278, "user_image_labels_follow_the_painted_prompt_surface", Mock_io);
    ("src/history_cell/tests.rs", 2318, "user_history_cell_summarizes_inline_data_urls", Pure_semantic);
    ("src/history_cell/tests.rs", 2344, "user_history_cell_numbers_multiple_remote_images", Pure_semantic);
    ("src/history_cell/tests.rs", 2364, "user_history_cell_height_matches_rendered_lines_with_remote_images", Pure_semantic);
    ("src/history_cell/tests.rs", 2387, "user_history_cell_trims_trailing_blank_message_lines", Pure_semantic);
    ("src/history_cell/tests.rs", 2407, "user_history_cell_trims_trailing_blank_message_lines_with_text_elements", Pure_semantic);
    ("src/history_cell/tests.rs", 2431, "render_uses_wrapping_for_long_url_like_line", Pure_semantic);
    ("src/history_cell/tests.rs", 2493, "plan_update_with_note_and_wrapping_snapshot", Snapshot_golden);
    ("src/history_cell/tests.rs", 2530, "plan_update_without_note_snapshot", Snapshot_golden);
    ("src/history_cell/tests.rs", 2552, "plan_update_does_not_split_url_like_tokens_in_note_or_step", Pure_semantic);
    ("src/history_cell/tests.rs", 2587, "reasoning_summary_block", Pure_semantic);
    ("src/history_cell/tests.rs", 2601, "reasoning_summary_height_matches_wrapped_rendering_for_url_like_content", Pure_semantic);
    ("src/history_cell/tests.rs", 2645, "reasoning_summary_block_returns_reasoning_cell_when_feature_disabled", Pure_semantic);
    ("src/history_cell/tests.rs", 2656, "reasoning_summary_block_respects_config_overrides", Mock_io);
    ("src/history_cell/tests.rs", 2669, "reasoning_summary_block_falls_back_when_header_is_missing", Pure_semantic);
    ("src/history_cell/tests.rs", 2680, "reasoning_summary_block_falls_back_when_summary_is_missing", Pure_semantic);
    ("src/history_cell/tests.rs", 2699, "reasoning_summary_block_keeps_title_only_summary_in_expanded_transcript", Pure_semantic);
    ("src/history_cell/tests.rs", 2716, "reasoning_summary_block_splits_header_and_summary_when_present", Pure_semantic);
    ("src/history_cell/tests.rs", 2730, "reasoning_summary_block_hides_empty_html_comment_parts", Pure_semantic);
    ("src/history_cell/tests.rs", 2747, "reasoning_summary_block_preserves_bold_content_after_empty_html_comment_part", Pure_semantic);
    ("src/history_cell/tests.rs", 2776, "reasoning_summary_block_strips_header_after_leading_empty_part", Pure_semantic);
    ("src/history_cell/tests.rs", 2793, "reasoning_summary_block_drops_empty_part_after_real_content", Pure_semantic);
    ("src/history_cell/tests.rs", 2810, "reasoning_summary_block_preserves_literal_html_comment", Pure_semantic);
    ("src/history_cell/tests.rs", 2824, "deprecation_notice_renders_summary_with_details", Pure_semantic);
    ("src/history_cell/tests.rs", 2843, "legacy_zsh_migration_notice_snapshot", Mock_io);
    ("src/history_cell/tests.rs", 2855, "agent_markdown_cell_renders_source_at_different_widths", Pure_semantic);
    ("src/history_cell/tests.rs", 2875, "agent_markdown_cell_does_not_split_words_after_inline_markdown", Pure_semantic);
    ("src/history_cell/tests.rs", 2891, "streamed_agent_list_paragraph_preserves_item_indent_when_wrapped", Pure_semantic);
    ("src/history_cell/tests.rs", 2915, "agent_markdown_cell_narrow_width_shows_prefix_only", Pure_semantic);
    ("src/history_cell/tests.rs", 2924, "wrapped_and_prefixed_cells_handle_tiny_widths", Pure_semantic);
    ("src/history_cell/tests.rs", 2966, "render_clears_area_when_cell_content_shrinks", Pure_semantic);
    ("src/history_cell/tests.rs", 3003, "agent_markdown_cell_survives_insert_history_rewrap", Pure_semantic);
    ("src/history_cell/tests.rs", 3028, "consolidation_walker_replaces_agent_message_cells", Pure_semantic);
    ("src/transcript_image_tests.rs", 7, "padding_keeps_fitted_pixels_at_their_original_scale", Pure_semantic);
    ("src/transcript_image_tests.rs", 22, "sixel_output_fits_wide_images_within_the_original_encoding_budget", Mock_io);
    ("src/thread_transcript/computer_groups_tests.rs", 49, "every_page_split_retains_the_same_rich_computer_group", Pure_semantic);
    ("src/thread_transcript/computer_groups_tests.rs", 104, "successive_single_item_pages_reunite_without_duplicating_calls", Pure_semantic);
    ("src/thread_transcript/computer_groups_tests.rs", 123, "joins_respect_actual_turns_and_intervening_items", Pure_semantic);
    ("src/thread_transcript/tools_tests.rs", 62, "completed_tools_keep_compact_and_detailed_presentations", Pure_semantic);
    ("src/thread_transcript/tools_tests.rs", 101, "failed_commands_keep_failure_when_exit_code_is_missing_or_zero", Pure_semantic);
    ("src/thread_transcript/tools_tests.rs", 113, "incomplete_tool_payloads_preserve_last_known_status_and_output", Pure_semantic);
    ("src/thread_transcript/tools_tests.rs", 141, "historical_command_fallbacks_preserve_status_output_and_group_boundaries", Pure_semantic);
    ("src/thread_transcript/tools_tests.rs", 265, "agent_tool_fallbacks_preserve_status_without_duplicating_v2_activity", Pure_semantic);
    ("src/transcript_view/follow_control_tests.rs", 50, "empty_click_restores_following_but_not_an_existing_pause", Pure_semantic);
    ("src/transcript_view/follow_control_tests.rs", 83, "no_op_scroll_keeps_following_and_real_scroll_pauses", Pure_semantic);
    ("src/transcript_view/follow_control_tests.rs", 105, "empty_viewport_does_not_show_back_to_bottom", Pure_semantic);
    ("src/transcript_view/follow_control_tests.rs", 122, "copying_selection_at_bottom_does_not_show_back_to_bottom", Mock_io);
    ("src/transcript_view/follow_control_tests.rs", 157, "closing_find_at_bottom_does_not_show_back_to_bottom", Pure_semantic);
    ("src/transcript_view/follow_control_tests.rs", 178, "enlarging_paused_view_hides_back_to_bottom_when_tail_fits", Pure_semantic);
    ("src/transcript_view/follow_control_tests.rs", 216, "copying_live_selection_retains_the_displayed_revision", Mock_io);
    ("src/transcript_view/follow_control_tests.rs", 251, "control_tracks_pause_activity_hover_resize_and_click", Pure_semantic);
    ("src/transcript_view/follow_control_tests.rs", 295, "hidden_control_does_not_consume_clicks_and_drag_out_cancels", Pure_semantic);
    ("src/transcript_view/follow_control_tests.rs", 336, "height_changes_backfill_after_empty_click_but_preserve_deliberate_pause", Pure_semantic);
    ("src/transcript_view/footer_tests.rs", 16, "selection_at_bottom_restores_footer_without_resuming_following", Pure_semantic);
    ("src/transcript_view/footer_tests.rs", 125, "selection_hints_follow_selected_text_instead_of_mouse_down", Pure_semantic);
    ("src/transcript_view/footer_tests.rs", 172, "loading_preserves_selected_content_and_copy_action", Mock_io);
    ("src/transcript_view/footer_tests.rs", 235, "loading_and_failure_preserve_search_query_and_caret", Mock_io);
    ("src/transcript_view/footer_tests.rs", 285, "reading_a_find_result_shows_history_loading_and_failure", Mock_io);
    ("src/transcript_view/footer_tests.rs", 318, "loading_completion_restores_unseen_activity_and_failure_stops_motion", Mock_io);
    ("src/transcript_view/footer_tests.rs", 359, "passive_footer_keeps_jump_actions_in_one_row", Pure_semantic);
    ("src/transcript_view/footer_tests.rs", 387, "narrow_selection_and_search_keep_complete_exit_hints", Pure_semantic);
    ("src/transcript_view/footer_tests.rs", 444, "patch_disclosure_preserves_manual_scrolling", Pure_semantic);
    ("src/transcript_view/footer_tests.rs", 488, "activity_focus_keeps_controls_without_passive_hints", Pure_semantic);
    ("src/transcript_view/footer_tests.rs", 570, "transcript_footer_keys_remain_distinct_from_prose_and_query_text", Pure_semantic);
    ("src/transcript_view/layout_tests.rs", 41, "layouts_refresh_for_width_animation_geometry_and_mutable_frames", Pure_semantic);
    ("src/transcript_view/layout_tests.rs", 129, "recent_entries_are_reused_and_old_entries_are_evicted", Pure_semantic);
    ("src/transcript_view/layout_tests.rs", 189, "local_markdown_images_appear_at_their_labels_in_compact_replies", Mock_io);
    ("src/transcript_view/layout_tests.rs", 295, "inspected_photo_requires_its_own_local_workspace_even_with_a_cached_namesake", Mock_io);
    ("src/transcript_view/layout_tests.rs", 328, "retained_sixel_layouts_follow_cell_size_during_selection_and_find", Pure_semantic);
    ("src/transcript_view/layout_tests.rs", 396, "fullscreen_image_previews_follow_layout_without_entering_text_surfaces", Pure_semantic);
    ("src/transcript_view/layout_tests.rs", 565, "closed_find_keeps_expanded_tool_text_when_sixel_geometry_changes", Pure_semantic);
    ("src/transcript_view/layout_tests.rs", 650, "retained_kitty_images_follow_cell_size_during_and_after_selection", Pure_semantic);
    ("src/transcript_view/layout_tests.rs", 732, "retained_tool_images_refit_after_width_changes", Pure_semantic);
    ("src/transcript_view/layout_tests.rs", 737, "retained_tool_images_reload_after_file_changes", Mock_io);
    ("src/transcript_view/prompt_header_tests.rs", 27, "prompt_header_tracks_reading_and_yields_to_visible_prompts_and_short_screens", Pure_semantic);
    ("src/transcript_view/prompt_header_tests.rs", 91, "header_sanitizes_controls_and_truncates_by_display_width", Pure_semantic);
    ("src/transcript_view/prompt_header_tests.rs", 102, "pinned_prompt_matches_the_original_prompt_style", Pure_semantic);
    ("src/transcript_view/prompt_header_tests.rs", 132, "mouse_selection_preserves_header_reservation_at_turn_boundaries", Pure_semantic);
    ("src/transcript_view/prompt_header_tests.rs", 214, "paused_header_reservation_survives_copy_until_scroll_or_resize", Pure_semantic);
    ("src/transcript_view/turn_details_tests.rs", 9, "tool_group_keeps_only_the_last_label_from_the_newest_cell", Pure_semantic);
    ("src/transcript_view/right_click_copy_tests.rs", 11, "right_click_retains_selection_until_confirmed_and_preserves_reading_position", Mock_io);
    ("src/transcript_view/right_click_copy_tests.rs", 79, "right_click_requires_a_nonempty_selection_and_a_press_inside_the_transcript", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 68
  && count Mock_io = 14
  && count Render_frame = 0
  && count Snapshot_golden = 3
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
