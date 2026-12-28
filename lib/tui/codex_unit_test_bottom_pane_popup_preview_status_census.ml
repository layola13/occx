(* Unit-test surface, tui support round three B census
   (cli line supporting tui, 2026-12-27).  The assigned
   bottom_pane list/selection/popup cluster was already
   claimed in support round one B (list_picker_selection,
   102 gross), so this is the adjacent unclaimed cluster:
   bottom_pane popup/preview/status small views =
   pending_input_preview 13 + async_questions/state_tests
   25 + mentions_v2/render_tests 6 + file_search_popup 2 +
   tests/actionable_banner_tests 6 + status_line_style 9 +
   status_line_tests 6 + effort_status_line_tests 8 +
   footer 4 + unified_exec_footer 3 + voice_strip_tests 4
   = 86 of the 7,407 denominator.  Checked name by name:
   every name appears only in the bottom_pane census /
   tail census classification (720 + 573) and in no other
   census, checks module or verdict cluster, so gross =
   net new = 86.  Lion four-way: Pure_semantic = A (39),
   Mock_io = B (6, channel/palette/env/tempdir-search/
   layout-counter harness mocked), Snapshot_golden = D
   (41, golden format frozen, state/wording pinned),
   Render_frame = 0, Platform_blocked = C (0; no cfg
   windows/macos arm in these files, nothing skip-counted,
   nothing fake-cleared).  Dual caliber: A+B semantic pins
   (45) reported separately from D snapshot entries (41),
   never mixed; 45 + 41 = 86 gross.  Census alone does
   not reduce the residual; executable pins live in
   codex_unit_test_bottom_pane_popup_preview_status_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/bottom_pane/pending_input_preview.rs";
    "src/bottom_pane/async_questions/state_tests.rs";
    "src/bottom_pane/mentions_v2/render_tests.rs";
    "src/bottom_pane/file_search_popup.rs";
    "src/bottom_pane/tests/actionable_banner_tests.rs";
    "src/bottom_pane/status_line_style.rs";
    "src/bottom_pane/status_line_tests.rs";
    "src/bottom_pane/effort_status_line_tests.rs";
    "src/bottom_pane/footer.rs";
    "src/bottom_pane/unified_exec_footer.rs";
    "src/bottom_pane/voice_strip_tests.rs";
  ]

let entries =
  [
    ("pending_input_preview.rs", 301, "desired_height_empty", Pure_semantic);
    ("pending_input_preview.rs", 307, "oversized_preview_urls_keep_complete_destinations", Snapshot_golden);
    ("pending_input_preview.rs", 348, "narrow_preview_clips_the_overflow_and_edit_hint", Snapshot_golden);
    ("pending_input_preview.rs", 361, "render_one_message", Snapshot_golden);
    ("pending_input_preview.rs", 372, "render_two_messages", Snapshot_golden);
    ("pending_input_preview.rs", 386, "render_more_than_three_messages", Snapshot_golden);
    ("pending_input_preview.rs", 406, "render_wrapped_message", Snapshot_golden);
    ("pending_input_preview.rs", 422, "render_many_line_message", Snapshot_golden);
    ("pending_input_preview.rs", 435, "long_url_like_message_does_not_expand_into_wrapped_ellipsis_rows", Pure_semantic);
    ("pending_input_preview.rs", 467, "render_one_pending_steer", Snapshot_golden);
    ("pending_input_preview.rs", 478, "render_one_pending_steer_with_remapped_interrupt_binding", Snapshot_golden);
    ("pending_input_preview.rs", 493, "render_pending_steers_above_queued_messages", Snapshot_golden);
    ("pending_input_preview.rs", 516, "render_multiline_pending_steer_uses_single_prefix_and_truncates", Snapshot_golden);
    ("state_tests.rs", 30, "completed_requests_keep_large_pastes_and_confirmed_choices_but_drop_untouched_requests", Pure_semantic);
    ("state_tests.rs", 68, "replay_preserves_drafts_and_does_not_reopen_handled_questions", Pure_semantic);
    ("state_tests.rs", 95, "arrival_preserves_vim_undo_and_navigation_flushes_buffered_input", Mock_io);
    ("state_tests.rs", 133, "long_prompt_keeps_the_active_input_visible", Snapshot_golden);
    ("state_tests.rs", 144, "wrapped_question_url_keeps_its_complete_destination", Snapshot_golden);
    ("state_tests.rs", 184, "markdown_question_preserves_formatting_and_link_destinations", Snapshot_golden);
    ("state_tests.rs", 232, "selected_other_renders_as_a_dim_placeholder", Snapshot_golden);
    ("state_tests.rs", 305, "question_choice_remaps_paging_and_inline_feedback", Snapshot_golden);
    ("state_tests.rs", 340, "question_inline_history_search", Snapshot_golden);
    ("state_tests.rs", 367, "question_other_remains_visible_at_nine_columns_and_distinguishes_named_other", Snapshot_golden);
    ("state_tests.rs", 386, "horizontally_clipped_choice_cannot_be_submitted", Pure_semantic);
    ("state_tests.rs", 410, "question_options_reserve_wrapped_height_at_the_width_boundary", Snapshot_golden);
    ("state_tests.rs", 446, "question_other_excludes_clipped_options_at_the_width_boundary", Snapshot_golden);
    ("state_tests.rs", 467, "question_wrapped_options_and_other_share_the_text_indent", Snapshot_golden);
    ("state_tests.rs", 548, "question_wrapped_other_shares_the_text_indent", Snapshot_golden);
    ("state_tests.rs", 591, "existing_cross_context_keymaps_load_without_misleading_submit_hints", Snapshot_golden);
    ("state_tests.rs", 606, "question_navigation_resets_history_recall", Pure_semantic);
    ("state_tests.rs", 622, "named_choices_share_selection_while_other_keeps_its_inline_cursor", Mock_io);
    ("state_tests.rs", 673, "resolving_another_question_preserves_the_displayed_choice", Pure_semantic);
    ("state_tests.rs", 684, "answered_questions_do_not_reopen_when_history_precedes_local_drafts", Pure_semantic);
    ("state_tests.rs", 709, "oversized_question_ids_keep_questions_answerable_without_echoing_the_id", Pure_semantic);
    ("state_tests.rs", 728, "scrolling_an_oversized_choice_preserves_selection_and_requires_reading_every_line", Pure_semantic);
    ("state_tests.rs", 780, "paging_waits_for_the_current_choice_to_be_rendered", Pure_semantic);
    ("state_tests.rs", 798, "leaving_a_clipped_choice_cannot_submit_it_or_the_previous_choice", Pure_semantic);
    ("state_tests.rs", 819, "empty_paste_does_not_queue_another_answer", Pure_semantic);
    ("render_tests.rs", 55, "live_picker_frame_snapshots", Snapshot_golden);
    ("render_tests.rs", 81, "selection_covers_the_row_and_empty_filter_clears_previous_results", Snapshot_golden);
    ("render_tests.rs", 140, "filesystem_columns_use_terminal_cell_widths", Pure_semantic);
    ("render_tests.rs", 171, "fuzzy_matches_preserve_graphemes_when_truncated", Snapshot_golden);
    ("render_tests.rs", 211, "parent_path_highlight_after_joined_emoji", Snapshot_golden);
    ("render_tests.rs", 239, "long_mentions_leave_room_for_distinguishing_parent_paths", Snapshot_golden);
    ("file_search_popup.rs", 206, "long_paths_keep_distinguishing_filenames_and_original_selection", Mock_io);
    ("file_search_popup.rs", 283, "set_matches_keeps_only_the_first_page_of_results", Pure_semantic);
    ("actionable_banner_tests.rs", 5, "promoted_banner_uses_picker_hints_and_preserves_the_draft", Snapshot_golden);
    ("actionable_banner_tests.rs", 65, "hidden_banner_preserves_input_before_render_and_after_resize", Snapshot_golden);
    ("actionable_banner_tests.rs", 152, "partially_clipped_banner_preserves_hidden_action_shortcuts", Pure_semantic);
    ("actionable_banner_tests.rs", 197, "banner_hidden_during_task_waits_for_redraw_before_accepting_dismissal", Pure_semantic);
    ("actionable_banner_tests.rs", 223, "information_banner_preserves_input_and_honors_dismissal", Snapshot_golden);
    ("actionable_banner_tests.rs", 265, "banner_copy_preserves_wrapped_url_destinations", Snapshot_golden);
    ("status_line_style.rs", 255, "status_line_segments_preserve_order_and_plain_text", Pure_semantic);
    ("status_line_style.rs", 280, "status_line_segments_use_secondary_separators_and_theme_styles_first", Pure_semantic);
    ("status_line_style.rs", 305, "thread_usage_items_share_an_accent_and_secondary_separator", Pure_semantic);
    ("status_line_style.rs", 325, "status_line_segments_soften_rgb_theme_styles_without_dimming_text", Mock_io);
    ("status_line_style.rs", 354, "status_line_segments_can_disable_theme_colors", Pure_semantic);
    ("status_line_style.rs", 375, "pull_request_number_uses_link_style", Pure_semantic);
    ("status_line_style.rs", 390, "status_line_segments_return_none_when_empty", Pure_semantic);
    ("status_line_style.rs", 404, "light_status_line_corrects_pale_custom_theme_colors", Snapshot_golden);
    ("status_line_style.rs", 447, "status_line_theme_colors_at_limited_color_depths", Mock_io);
    ("status_line_tests.rs", 15, "clipped_links_keep_their_cells_after_a_halfwidth_katakana_grapheme", Pure_semantic);
    ("status_line_tests.rs", 42, "arabic_prefix_keeps_link_on_the_painted_cells_at_exact_fit_and_overflow", Pure_semantic);
    ("status_line_tests.rs", 64, "prepared_tree_paints_only_the_footer_viewport", Snapshot_golden);
    ("status_line_tests.rs", 109, "bundled_provider_fields_reflow_on_resize", Pure_semantic);
    ("status_line_tests.rs", 158, "extension_statusline_resize_and_measurement_agree_with_fresh_paint", Pure_semantic);
    ("status_line_tests.rs", 206, "extension_uses_measured_geometry_across_paint_focus_and_origin_changes", Mock_io);
    ("effort_status_line_tests.rs", 17, "clock_waits_for_the_first_visible_frame", Pure_semantic);
    ("effort_status_line_tests.rs", 35, "outgoing_status_line_moves_right_and_clips_at_the_edge", Pure_semantic);
    ("effort_status_line_tests.rs", 68, "label_and_refreshed_line_appear_in_order", Pure_semantic);
    ("effort_status_line_tests.rs", 94, "unicode_and_span_boundaries_are_safe_on_narrow_rows", Pure_semantic);
    ("effort_status_line_tests.rs", 123, "links_follow_the_visible_text_through_the_effort_transition", Pure_semantic);
    ("effort_status_line_tests.rs", 163, "palette_status_line_colors_survive_the_fade", Pure_semantic);
    ("effort_status_line_tests.rs", 183, "ultra_letters_start_wide_at_the_edges_and_converge_to_the_center", Pure_semantic);
    ("effort_status_line_tests.rs", 212, "transition_frames_snapshot", Snapshot_golden);
    ("footer.rs", 981, "voice_live_microphone_indicator_is_red", Pure_semantic);
    ("footer.rs", 987, "voice_footer_rendering_preserves_text_and_styles", Snapshot_golden);
    ("footer.rs", 1291, "footer_snapshots", Snapshot_golden);
    ("footer.rs", 1703, "footer_status_line_truncates_to_keep_mode_indicator", Pure_semantic);
    ("unified_exec_footer.rs", 90, "desired_height_empty", Pure_semantic);
    ("unified_exec_footer.rs", 96, "render_more_sessions", Snapshot_golden);
    ("unified_exec_footer.rs", 107, "render_many_sessions", Snapshot_golden);
    ("voice_strip_tests.rs", 48, "active_dashboard_preserves_live_colors_controls_and_width", Snapshot_golden);
    ("voice_strip_tests.rs", 83, "connecting_and_muted_indicators_follow_actual_capture", Pure_semantic);
    ("voice_strip_tests.rs", 126, "waveform_preserves_real_sample_order_width_and_channel_colors", Pure_semantic);
    ("voice_strip_tests.rs", 140, "voice_controls_follow_configured_mute_binding_and_unbinding", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 86
  && List.length files = 11
  && count Pure_semantic = 39
  && count Mock_io = 6
  && count Render_frame = 0
  && count Snapshot_golden = 41
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
