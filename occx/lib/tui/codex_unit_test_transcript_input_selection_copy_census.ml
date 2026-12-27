(* Unit-test surface, tui support round six B census
   (2026-12-27).  Transcript-view input/selection/copy
   cluster, the input-adjacent unclaimed area after
   bottom_pane was cleared in round five B:
   input 24 + selection 16 + copy_mode 21 +
   follow_control 10 + copy_on_select 4 +
   right_click_copy 2 + mutations 12 = 89 gross, all
   net new, checked name by name against every prior
   codex_unit_test_*census*.ml and the verdicts
   registry (names occur only in scenario
   transcription checks, which never registered
   them).  Lion four-way: A pure semantic 53,
   B mock IO 8 (clipboard delivery / input guard),
   D snapshot golden 28, C platform blocked 0 whole
   tests (cfg(unix) mux arm inside
   terminal_file_links runs on Linux; no windows
   arm fake-cleared).  Dual caliber, never mixed:
   A+B semantic pins 61 versus D snapshot entries
   28, golden frozen, state/wording pinned, never
   auto-accepted; 61 + 28 = 89.  Pin/live dual
   count: executable pins 89, live-loop delegation
   0 (registered unwired gap).  Census alone does
   not reduce the residual; pins live in
   codex_unit_test_transcript_input_selection_copy_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/transcript_view/input_tests.rs";
    "src/transcript_view/selection_tests.rs";
    "src/transcript_view/copy_mode_tests.rs";
    "src/transcript_view/follow_control_tests.rs";
    "src/transcript_view/copy_on_select_tests.rs";
    "src/transcript_view/right_click_copy_tests.rs";
    "src/transcript_view/mutations_tests.rs" ]

let entries =
  [
    ("input_tests.rs", 11, "mouse_scroll_speed_scales_rows_and_accumulates_fractional_movement", Snapshot_golden);
    ("input_tests.rs", 60, "decimal_mouse_scroll_speeds_preserve_whole_rows", Pure_semantic);
    ("input_tests.rs", 98, "fractional_mouse_scroll_does_not_pause_following_until_a_row_moves", Pure_semantic);
    ("input_tests.rs", 137, "an_older_page_between_clicks_keeps_the_last_reply_under_the_pointer", Pure_semantic);
    ("input_tests.rs", 165, "partial_history_selection_tracks_the_painted_rows", Pure_semantic);
    ("input_tests.rs", 196, "partial_history_multiline_drag_survives_height_changes", Pure_semantic);
    ("input_tests.rs", 215, "partial_history_selection_includes_pages_loaded_before_and_after_press", Pure_semantic);
    ("input_tests.rs", 238, "hover_links_match_wrapped_click_targets_and_refresh_after_scrolling", Pure_semantic);
    ("input_tests.rs", 292, "hovering_a_streamed_link_after_resize_includes_already_emitted_rows", Snapshot_golden);
    ("input_tests.rs", 331, "hovering_a_wrapped_link_only_highlights_that_occurrence", Pure_semantic);
    ("input_tests.rs", 381, "select_cursor_stands_out_on_only_the_current_wrapped_link", Snapshot_golden);
    ("input_tests.rs", 396, "select_enter_opens_the_keyboard_cursor_link_unless_text_is_marked", Snapshot_golden);
    ("input_tests.rs", 430, "agent_activity_underlines_the_full_wrapped_label", Snapshot_golden);
    ("input_tests.rs", 481, "terminal_file_links_resolve_visible_document_labels_without_reading_files", Snapshot_golden);
    ("input_tests.rs", 546, "transcript_file_clicks_use_the_target_and_keep_source_locations_in_the_reader", Snapshot_golden);
    ("input_tests.rs", 608, "workspace_file_links_show_the_title_with_subtle_hover_and_open_the_same_location", Snapshot_golden);
    ("input_tests.rs", 689, "shift_click_extends_a_double_clicked_word_in_both_directions", Snapshot_golden);
    ("input_tests.rs", 738, "shift_click_preserves_selection_units_and_allows_dragging", Pure_semantic);
    ("input_tests.rs", 781, "ordinary_click_opens_bare_and_markdown_links_on_release", Pure_semantic);
    ("input_tests.rs", 828, "selection_mouse_does_not_open_links", Pure_semantic);
    ("input_tests.rs", 861, "dragging_a_link_selects_text_and_never_opens_it", Pure_semantic);
    ("input_tests.rs", 902, "scrolling_or_releasing_elsewhere_cancels_link_activation", Pure_semantic);
    ("input_tests.rs", 949, "modified_clicks_still_open_immediately", Pure_semantic);
    ("input_tests.rs", 969, "file_ranges_open_from_wrapped_prose_and_table_fragments", Pure_semantic);
    ("selection_tests.rs", 31, "rtl_transcript_keyboard_crosses_original_mouse_anchor", Pure_semantic);
    ("selection_tests.rs", 54, "rtl_transcript_keyboard_selection_is_logical_and_mouse_selection_is_visual", Pure_semantic);
    ("selection_tests.rs", 101, "selection_highlights_hard_breaks_within_and_between_entries", Snapshot_golden);
    ("selection_tests.rs", 139, "copy_shortcuts_clear_selection_only_after_confirmed_delivery", Mock_io);
    ("selection_tests.rs", 226, "command_c_ignores_release_and_copies_only_an_active_selection", Mock_io);
    ("selection_tests.rs", 266, "enter_on_an_empty_selection_does_not_copy_or_reach_the_composer", Pure_semantic);
    ("selection_tests.rs", 337, "clicking_and_clearing_selection_preserves_the_separator_row", Snapshot_golden);
    ("selection_tests.rs", 429, "live_selection_survives_commits_finalization_new_live_content_and_resize", Snapshot_golden);
    ("selection_tests.rs", 484, "tool_selection_copies_its_displayed_revision_after_the_tool_commits", Pure_semantic);
    ("selection_tests.rs", 531, "word_and_line_drags_keep_the_initial_unit_when_direction_changes", Pure_semantic);
    ("selection_tests.rs", 557, "keyboard_selection_moves_by_grapheme_and_keeps_its_column_across_short_lines", Pure_semantic);
    ("selection_tests.rs", 590, "plain_and_shift_arrows_move_selection_on_press_and_repeat", Pure_semantic);
    ("selection_tests.rs", 614, "modified_arrows_end_selection_and_return_input_to_the_owner", Pure_semantic);
    ("selection_tests.rs", 648, "released_arrows_preserve_selection_and_reading_position", Pure_semantic);
    ("selection_tests.rs", 679, "loading_older_history_extends_the_snapshot_without_adopting_new_commits", Pure_semantic);
    ("selection_tests.rs", 709, "pending_copy_only_finishes_the_original_selection", Mock_io);
    ("copy_mode_tests.rs", 28, "navigate_copy_resize_and_exit", Snapshot_golden);
    ("copy_mode_tests.rs", 131, "copy_reveals_offscreen_block_with_context", Snapshot_golden);
    ("copy_mode_tests.rs", 153, "user_messages_support_vim_navigation_without_an_assistant_response", Snapshot_golden);
    ("copy_mode_tests.rs", 192, "marker_only_prompt_is_a_copy_target", Snapshot_golden);
    ("copy_mode_tests.rs", 231, "copy_highlight_fills_a_block_across_blank_and_wrapped_rows", Snapshot_golden);
    ("copy_mode_tests.rs", 269, "whole_user_turn_highlight_includes_bottom_padding", Snapshot_golden);
    ("copy_mode_tests.rs", 309, "rendered_mermaid_copies_source", Pure_semantic);
    ("copy_mode_tests.rs", 323, "copy_source_survives_raw_rich_rendering_and_whitespace_normalization", Pure_semantic);
    ("copy_mode_tests.rs", 348, "copy_completion_keeps_payload_count_and_follow_intent", Mock_io);
    ("copy_mode_tests.rs", 396, "find_and_shift_click_release_copy_payload", Pure_semantic);
    ("copy_mode_tests.rs", 434, "empty_copy_releases_input_guard", Mock_io);
    ("copy_mode_tests.rs", 450, "copy_input_guard_is_released_on_all_selector_exits", Mock_io);
    ("copy_mode_tests.rs", 497, "user_code_blocks_preserve_original_line_endings", Pure_semantic);
    ("copy_mode_tests.rs", 522, "copying_a_disabled_fenced_table_uses_the_original_body", Pure_semantic);
    ("copy_mode_tests.rs", 555, "copying_the_whole_typed_prompt_preserves_markdown_source", Pure_semantic);
    ("copy_mode_tests.rs", 574, "latest_partial_response_owns_its_payload", Pure_semantic);
    ("copy_mode_tests.rs", 592, "source_targets_survive_quotes_lists_and_rendered_tables", Pure_semantic);
    ("copy_mode_tests.rs", 645, "rendered_fenced_table_has_a_block_highlight", Snapshot_golden);
    ("copy_mode_tests.rs", 681, "copy_navigation_leaves_context_and_preserves_the_center_band", Snapshot_golden);
    ("copy_mode_tests.rs", 725, "copy_resize_keeps_whole_user_padding_inside_context", Snapshot_golden);
    ("copy_mode_tests.rs", 776, "copy_navigation_keeps_bottom_context_when_prompt_header_appears", Pure_semantic);
    ("follow_control_tests.rs", 51, "empty_click_restores_following_but_not_an_existing_pause", Pure_semantic);
    ("follow_control_tests.rs", 84, "no_op_scroll_keeps_following_and_real_scroll_pauses", Pure_semantic);
    ("follow_control_tests.rs", 106, "empty_viewport_does_not_show_back_to_bottom", Snapshot_golden);
    ("follow_control_tests.rs", 123, "copying_selection_at_bottom_does_not_show_back_to_bottom", Snapshot_golden);
    ("follow_control_tests.rs", 158, "closing_find_at_bottom_does_not_show_back_to_bottom", Pure_semantic);
    ("follow_control_tests.rs", 179, "enlarging_paused_view_hides_back_to_bottom_when_tail_fits", Snapshot_golden);
    ("follow_control_tests.rs", 217, "copying_live_selection_retains_the_displayed_revision", Pure_semantic);
    ("follow_control_tests.rs", 252, "control_tracks_pause_activity_hover_resize_and_click", Snapshot_golden);
    ("follow_control_tests.rs", 296, "hidden_control_does_not_consume_clicks_and_drag_out_cancels", Pure_semantic);
    ("follow_control_tests.rs", 337, "height_changes_backfill_after_empty_click_but_preserve_deliberate_pause", Pure_semantic);
    ("copy_on_select_tests.rs", 26, "copy_on_select_waits_for_release_and_confirmed_delivery", Snapshot_golden);
    ("copy_on_select_tests.rs", 145, "copy_on_select_copies_word_and_line_on_release_without_dragging", Mock_io);
    ("copy_on_select_tests.rs", 179, "copy_on_select_preserves_link_activation_and_ignores_empty_drags", Pure_semantic);
    ("copy_on_select_tests.rs", 226, "x11_release_preserves_primary_when_auto_copy_is_disabled", Mock_io);
    ("right_click_copy_tests.rs", 12, "right_click_retains_selection_until_confirmed_and_preserves_reading_position", Snapshot_golden);
    ("right_click_copy_tests.rs", 80, "right_click_requires_a_nonempty_selection_and_a_press_inside_the_transcript", Pure_semantic);
    ("mutations_tests.rs", 35, "page_join_holds_the_reading_revision_until_navigation_reaches_a_surviving_cell", Pure_semantic);
    ("mutations_tests.rs", 78, "page_join_keeps_selection_and_clearing_it_retains_the_reading_position", Pure_semantic);
    ("mutations_tests.rs", 110, "page_join_merges_unseen_groups_while_an_unrelated_selection_is_held", Snapshot_golden);
    ("mutations_tests.rs", 151, "page_join_keeps_groups_scrolled_into_view_after_selecting_elsewhere", Pure_semantic);
    ("mutations_tests.rs", 183, "scrolling_forward_out_of_a_replaced_group_resolves_the_surviving_cell_index", Pure_semantic);
    ("mutations_tests.rs", 208, "page_join_does_not_hold_latest_or_a_reader_outside_the_replaced_group", Pure_semantic);
    ("mutations_tests.rs", 226, "regrouping_the_tail_for_older_pages_does_not_report_new_activity", Pure_semantic);
    ("mutations_tests.rs", 248, "regrouping_preserves_new_activity_that_has_not_yet_been_drawn", Pure_semantic);
    ("mutations_tests.rs", 263, "absorbing_older_history_keeps_live_readers_and_selections_on_their_displayed_revision", Pure_semantic);
    ("mutations_tests.rs", 309, "absorbing_a_read_canonical_tail_holds_it_until_navigation_leaves", Pure_semantic);
    ("mutations_tests.rs", 335, "absorbing_older_history_excludes_only_the_hydration_revision_from_new_activity", Pure_semantic);
    ("mutations_tests.rs", 360, "folding_a_reasoning_only_page_retains_its_find_and_copy_revision", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 89
  && count Pure_semantic = 53
  && count Mock_io = 8
  && count Snapshot_golden = 28
  && count Platform_blocked = 0
  && List.length files = 7
