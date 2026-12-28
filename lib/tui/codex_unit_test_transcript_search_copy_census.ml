(* Unit-test surface, tui support round 7 line D census
   (2026-12-27).  Transcript search/copy cluster on the
   round-6 integrated base (registered 4,922, residual
   2,485 of 7,407): transcript_view search_tests 46 +
   markdown_copy_tests 29 + table_copy_tests 13 = 88
   gross, all net new, checked by name against every
   prior codex_unit_test_*census*.ml and the verdicts
   registry (history_cell tests are already fully
   census-registered; earlier scenario transcriptions of
   these files were never census-registered).  Lion
   four-way by primary assertion surface: Pure_semantic
   = A, Mock_io = B (transcript/clipboard/mouse harness
   mocked, order and outcome pinned), Snapshot_golden =
   D (golden format frozen, state/wording pinned, never
   auto-accepted), Platform_blocked = C (0; nothing
   skip-counted, nothing fake-cleared).  Dual caliber,
   never mixed: A+B semantic pins versus D snapshot
   entries, counted in census_pin below.  Pin/live
   double count: pins are the executable checks in
   codex_unit_test_transcript_search_copy_checks;
   live-wired count is registered separately in
   COVERAGE/verdicts and is not conflated with the pin
   count.  Census alone does not reduce the residual. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/transcript_view/search_tests.rs";
    "src/transcript_view/markdown_copy_tests.rs";
    "src/transcript_view/table_copy_tests.rs" ]

let entries =
  [
    ("search_tests.rs", 56, "entering_dot_messages_prefers_the_accepted_find_result", Mock_io);
    ("search_tests.rs", 143, "accepted_dot_search_moves_focus_between_matching_messages", Mock_io);
    ("search_tests.rs", 169, "dot_focus_survives_shrinking_and_scrolling_a_mark_offscreen", Mock_io);
    ("search_tests.rs", 205, "dot_beginning_waits_for_the_oldest_page_and_skips_the_room_header", Mock_io);
    ("search_tests.rs", 236, "dot_yank_uses_the_focused_message_even_with_unloaded_history", Mock_io);
    ("search_tests.rs", 264, "dot_select_link_hint_keeps_message_actions", Snapshot_golden);
    ("search_tests.rs", 289, "dot_raw_mode_exposes_markdown_and_whole_copy_strips_controls", Snapshot_golden);
    ("search_tests.rs", 328, "retained_dot_search_match_keeps_frame_after_resize", Snapshot_golden);
    ("search_tests.rs", 366, "search_match_separates_user_prompts_only_while_visible", Snapshot_golden);
    ("search_tests.rs", 447, "partial_find_keeps_context_when_there_is_no_newer_match", Snapshot_golden);
    ("search_tests.rs", 464, "find_keeps_context_and_allows_reading_without_losing_the_query", Mock_io);
    ("search_tests.rs", 536, "find_reduces_context_to_keep_a_tall_match_visible", Snapshot_golden);
    ("search_tests.rs", 560, "selection_pauses_find_and_normalized_navigation_resumes_the_same_query", Mock_io);
    ("search_tests.rs", 608, "paging_away_from_a_live_match_does_not_restart_find", Mock_io);
    ("search_tests.rs", 652, "reading_without_a_match_searches_from_the_visible_entry_in_each_direction", Pure_semantic);
    ("search_tests.rs", 686, "resizing_a_read_find_result_preserves_relative_navigation", Mock_io);
    ("search_tests.rs", 738, "reading_a_find_result_loads_older_context", Mock_io);
    ("search_tests.rs", 759, "paging_below_a_live_find_result_resumes_current_output", Snapshot_golden);
    ("search_tests.rs", 799, "literal_search_preserves_unicode_source_offsets", Pure_semantic);
    ("search_tests.rs", 813, "scanning_yields_and_finds_a_match_crossing_a_chunk_boundary", Pure_semantic);
    ("search_tests.rs", 844, "short_history_entries_share_a_frame_without_starving_input", Pure_semantic);
    ("search_tests.rs", 865, "replacing_scanned_content_restarts_search_while_reading_another_entry", Mock_io);
    ("search_tests.rs", 897, "search_resumes_in_prepended_history_without_rescanning_the_newer_entry", Mock_io);
    ("search_tests.rs", 928, "empty_find_keeps_following_new_output_after_a_page_join", Pure_semantic);
    ("search_tests.rs", 974, "empty_find_preserves_reading_inside_a_joined_group", Pure_semantic);
    ("search_tests.rs", 1012, "previous_match_continues_through_regrouped_pages_without_revisiting_newer_hits", Mock_io);
    ("search_tests.rs", 1083, "previous_match_finds_the_prepended_part_of_a_regrouped_entry", Mock_io);
    ("search_tests.rs", 1136, "enter_preserves_the_initial_scan_and_each_older_page_until_the_first_match", Mock_io);
    ("search_tests.rs", 1218, "search_scans_a_page_inserted_after_the_retained_session_header", Mock_io);
    ("search_tests.rs", 1271, "search_resumes_from_the_text_in_a_page_with_a_relocated_image", Mock_io);
    ("search_tests.rs", 1298, "search_finds_the_first_older_entry_after_replaying_the_session_header", Mock_io);
    ("search_tests.rs", 1345, "next_previous_highlight_and_cancel_share_the_transcript_position", Snapshot_golden);
    ("search_tests.rs", 1403, "legacy_search_shortcuts_navigate_in_both_directions_without_wrapping", Snapshot_golden);
    ("search_tests.rs", 1443, "find_expands_only_the_match_and_preserves_manual_disclosures", Mock_io);
    ("search_tests.rs", 1579, "find_searches_hidden_live_content_and_collapses_it_when_leaving_the_match", Mock_io);
    ("search_tests.rs", 1645, "selected_hidden_live_match_keeps_its_revision_without_persisting_expansion", Mock_io);
    ("search_tests.rs", 1720, "find_reveals_hidden_command_output_and_restores_compact_presentation", Mock_io);
    ("search_tests.rs", 1792, "search_preserves_both_presentation_positions", Mock_io);
    ("search_tests.rs", 1842, "failed_history_waits_for_explicit_retry_and_empty_query_cancels_loading", Mock_io);
    ("search_tests.rs", 1883, "live_scanning_restarts_when_its_source_changes", Mock_io);
    ("search_tests.rs", 1914, "live_match_stays_displayed_after_commit_and_a_fresh_query_searches_current_content", Mock_io);
    ("search_tests.rs", 2041, "leaving_a_regrouped_search_match_restarts_from_current_history", Mock_io);
    ("search_tests.rs", 2098, "refining_a_query_restores_the_reading_position_while_history_loads", Mock_io);
    ("search_tests.rs", 2149, "bounded_query_paste_keeps_the_suffix_and_whole_graphemes", Snapshot_golden);
    ("search_tests.rs", 2177, "query_projection_scrolls_the_existing_editor_and_tracks_its_caret", Pure_semantic);
    ("search_tests.rs", 2196, "selection_keys_precede_find_and_typing_returns_to_query", Pure_semantic);
    ("markdown_copy_tests.rs", 19, "selected_markdown_preserves_lists_and_inline_code", Snapshot_golden);
    ("markdown_copy_tests.rs", 87, "partial_markup_is_balanced_and_preserves_selected_characters", Pure_semantic);
    ("markdown_copy_tests.rs", 135, "inline_code_selection_copies_only_selected_content", Pure_semantic);
    ("markdown_copy_tests.rs", 179, "mixed_file_targets_preserve_markdown_escaping", Pure_semantic);
    ("markdown_copy_tests.rs", 198, "inline_boundaries_preserve_selected_text_and_formatting", Pure_semantic);
    ("markdown_copy_tests.rs", 263, "lists_keep_nesting_and_paragraphs_without_sibling_spacers", Snapshot_golden);
    ("markdown_copy_tests.rs", 280, "code_only_is_literal_and_mixed_code_has_safe_fences", Pure_semantic);
    ("markdown_copy_tests.rs", 298, "mixed_plain_output_remains_literal_in_html", Pure_semantic);
    ("markdown_copy_tests.rs", 333, "reply_answer_distinguishes_whitespace_from_nonprinting_markdown", Pure_semantic);
    ("markdown_copy_tests.rs", 351, "reply_caption_clips_on_overflow_and_copies_with_its_markdown_answer", Mock_io);
    ("markdown_copy_tests.rs", 383, "full_reply_caption_preserves_links_and_partial_selections", Mock_io);
    ("markdown_copy_tests.rs", 417, "mixed_user_prose_preserves_literal_text_without_code_fences", Pure_semantic);
    ("markdown_copy_tests.rs", 456, "copied_selection_keeps_its_revision_and_format_across_resize", Mock_io);
    ("markdown_copy_tests.rs", 505, "literal_punctuation_is_not_reinterpreted_and_selected_breaks_survive", Pure_semantic);
    ("markdown_copy_tests.rs", 520, "explicit_hard_breaks_survive_only_when_selected", Pure_semantic);
    ("markdown_copy_tests.rs", 531, "task_lists_and_transformed_tables_keep_their_meaning", Pure_semantic);
    ("markdown_copy_tests.rs", 552, "link_entities_are_not_decoded_twice", Pure_semantic);
    ("markdown_copy_tests.rs", 565, "selected_local_link_keeps_one_visible_destination", Pure_semantic);
    ("markdown_copy_tests.rs", 576, "complete_rules_keep_structure_and_partial_rules_keep_selected_text", Snapshot_golden);
    ("markdown_copy_tests.rs", 595, "table_spillover_keeps_prose_outside_the_literal_table", Snapshot_golden);
    ("markdown_copy_tests.rs", 608, "partial_prose_keeps_leading_whitespace_outside_code_blocks", Pure_semantic);
    ("markdown_copy_tests.rs", 632, "nested_tables_keep_their_copy_containers", Snapshot_golden);
    ("markdown_copy_tests.rs", 649, "selected_hard_breaks_survive_surrounding_blocks", Pure_semantic);
    ("markdown_copy_tests.rs", 688, "selected_open_code_fence_keeps_streamed_rows_in_one_block", Pure_semantic);
    ("markdown_copy_tests.rs", 731, "cross_cell_selection_keeps_boundary_breaks", Pure_semantic);
    ("markdown_copy_tests.rs", 755, "adjacent_top_level_code_blocks_keep_blank_lines_and_boundaries", Snapshot_golden);
    ("markdown_copy_tests.rs", 768, "adjacent_code_containers_remain_separate", Pure_semantic);
    ("markdown_copy_tests.rs", 794, "selected_list_and_code_containers_keep_their_structure", Pure_semantic);
    ("markdown_copy_tests.rs", 895, "file_ranges_keep_hidden_destinations_when_copying_markdown", Pure_semantic);
    ("table_copy_tests.rs", 27, "rtl_table_wraps_cells_and_copies_in_markdown_order", Snapshot_golden);
    ("table_copy_tests.rs", 73, "diagonal_cell_drag_in_stacked_records_copies_both_complete_rows", Mock_io);
    ("table_copy_tests.rs", 112, "table_drag_falls_back_to_text_and_keeps_the_release_endpoint", Mock_io);
    ("table_copy_tests.rs", 138, "rectangular_clipboard_text_escapes_literal_pipes", Pure_semantic);
    ("table_copy_tests.rs", 165, "table_copy_preserves_structure_across_grid_and_record_layouts", Pure_semantic);
    ("table_copy_tests.rs", 194, "partial_table_selection_never_adds_unselected_cell_text", Pure_semantic);
    ("table_copy_tests.rs", 257, "table_cells_keep_inline_formatting_alignment_and_literal_pipes", Pure_semantic);
    ("table_copy_tests.rs", 274, "triple_click_below_a_short_grid_header_selects_its_text", Mock_io);
    ("table_copy_tests.rs", 284, "header_only_and_empty_cells_keep_their_table_positions", Pure_semantic);
    ("table_copy_tests.rs", 304, "separate_tables_and_code_remain_separate_blocks", Pure_semantic);
    ("table_copy_tests.rs", 312, "table_separator_only_selection_keeps_visible_text", Pure_semantic);
    ("table_copy_tests.rs", 329, "empty_selected_rows_keep_copy_spacing_without_newline_highlights", Snapshot_golden);
    ("table_copy_tests.rs", 386, "mouse_selects_wrapped_cell_text_and_rectangles", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 88
  && count Pure_semantic = 35
  && count Mock_io = 35
  && count Render_frame = 0
  && count Snapshot_golden = 18
  && count Platform_blocked = 0
