(* Unit-test surface, tui support round 8 line C census
   (2026-12-27).  History/transcript remaining unclaimed
   clusters on the round-7 integrated base (registered
   5,439, residual 1,968 of 7,407), checked by file
   against every prior verdicts-registry cluster and by
   name against prior census modules: history_cell/*
   is fully registered in earlier rounds; the remaining
   transcript surface claimed here is select_mode 48 +
   transcript_reflow 13 + markdown_element_copy 7 +
   source_cell 7 + turn_details 1 = 76 gross, all net
   new, blocked 0.  transcript_view_tests.rs (47) stays
   unclaimed for a later line; prompt_style is already
   inside the earlier follow/footer/layout/header 39.
   Lion four-way below; dual caliber, never mixed:
   A+B semantic 64 (A 49 + B 15) versus D snapshot
   frozen 12, C 0.  Pin/live dual count: executable
   pins 76, live-wired 0 (registered unwired gap: live
   transcript loop does not yet delegate to the new
   state module).  Census alone does not reduce the
   residual; pins live in
   codex_unit_test_transcript_select_reflow_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/transcript_view/select_mode_tests.rs";
    "src/transcript_reflow.rs";
    "src/transcript_view/markdown_element_copy_tests.rs";
    "src/transcript_view/source_cell_tests.rs";
    "src/transcript_view/turn_details_tests.rs";
  ]

let entries =
  [
    ("select_mode_tests.rs", 38, "select_enter_opens_an_offscreen_link_before_redraw", Mock_io);
    ("select_mode_tests.rs", 59, "entry_starts_on_the_last_selectable_visible_line", Pure_semantic);
    ("select_mode_tests.rs", 94, "character_motion_crosses_line_and_entry_boundaries_without_invisible_stops", Pure_semantic);
    ("select_mode_tests.rs", 194, "count_applies_to_one_select_motion_with_or_without_a_mark", Pure_semantic);
    ("select_mode_tests.rs", 230, "vertical_motion_keeps_the_preferred_display_column", Pure_semantic);
    ("select_mode_tests.rs", 245, "enter_without_a_mark_exits_but_enter_with_a_mark_copies_and_follows", Pure_semantic);
    ("select_mode_tests.rs", 271, "word_motion_crosses_entries_and_word_end_selects_the_destination_word", Pure_semantic);
    ("select_mode_tests.rs", 287, "reverse_line_selection_copies_complete_lines_in_document_order", Pure_semantic);
    ("select_mode_tests.rs", 306, "visual_yank_lines_expands_both_ends_of_the_displayed_revision", Pure_semantic);
    ("select_mode_tests.rs", 363, "yank_at_a_caret_uses_logical_lines_and_leaves_the_caret_in_place", Pure_semantic);
    ("select_mode_tests.rs", 427, "yank_rows_count_adjacent_blank_lines_within_and_between_entries", Pure_semantic);
    ("select_mode_tests.rs", 445, "empty_yank_preserves_an_unmarked_caret_for_yy", Pure_semantic);
    ("select_mode_tests.rs", 459, "yank_respects_a_configured_mark_markdown_binding", Mock_io);
    ("select_mode_tests.rs", 473, "pending_yank_waits_for_a_press_and_escape_only_cancels_the_operator", Snapshot_golden);
    ("select_mode_tests.rs", 502, "logical_line_end_handles_empty_lines_and_shifted_dollar", Pure_semantic);
    ("select_mode_tests.rs", 534, "configured_pager_page_motion_moves_the_select_cursor", Snapshot_golden);
    ("select_mode_tests.rs", 654, "transcript_end_character_selection_includes_the_last_grapheme", Pure_semantic);
    ("select_mode_tests.rs", 666, "swapping_the_active_end_preserves_text_and_moves_the_shrinking_endpoint", Pure_semantic);
    ("select_mode_tests.rs", 685, "confirmed_copy_keeps_the_select_mode_caret_on_the_active_grapheme", Pure_semantic);
    ("select_mode_tests.rs", 711, "find_accepts_at_the_match_and_cancel_restores_the_saved_selection", Mock_io);
    ("select_mode_tests.rs", 822, "accepted_find_repeats_into_the_select_cursor", Mock_io);
    ("select_mode_tests.rs", 889, "accepted_find_pins_an_expanded_match_before_select_mode_exits", Mock_io);
    ("select_mode_tests.rs", 970, "yank_to_beginning_loads_history_without_moving_the_caret", Snapshot_golden);
    ("select_mode_tests.rs", 998, "beginning_motion_finishes_at_the_first_grapheme_after_paging", Mock_io);
    ("select_mode_tests.rs", 1018, "shift_click_extends_from_the_keyboard_marks_fixed_anchor", Mock_io);
    ("select_mode_tests.rs", 1045, "existing_mouse_selection_keeps_its_word_or_line_unit", Mock_io);
    ("select_mode_tests.rs", 1080, "passive_mouse_events_do_not_reanchor_a_reverse_line_mark", Mock_io);
    ("select_mode_tests.rs", 1116, "select_mode_renders_cursor_and_scannable_footer_hints", Snapshot_golden);
    ("select_mode_tests.rs", 1205, "linked_table_cell_shows_both_shortcuts_when_they_fit", Snapshot_golden);
    ("select_mode_tests.rs", 1228, "keyboard_table_mark_selects_cells_and_swaps_rectangle_corners", Snapshot_golden);
    ("select_mode_tests.rs", 1292, "keyboard_table_header_rectangle_excludes_record_values", Pure_semantic);
    ("select_mode_tests.rs", 1310, "shift_click_extends_from_the_fixed_in_cell_text_anchor", Mock_io);
    ("select_mode_tests.rs", 1344, "in_cell_word_motion_projects_boundaries_past_escaped_pipes", Pure_semantic);
    ("select_mode_tests.rs", 1365, "shift_click_replaces_the_cell_mark_at_the_same_endpoint", Mock_io);
    ("select_mode_tests.rs", 1404, "keyboard_cell_word_motion_crosses_a_wrapped_identifier", Pure_semantic);
    ("select_mode_tests.rs", 1426, "keyboard_table_motion_skips_record_labels_and_reaches_empty_cells", Pure_semantic);
    ("select_mode_tests.rs", 1462, "keyboard_cell_text_crosses_wraps_without_selecting_neighbors", Pure_semantic);
    ("select_mode_tests.rs", 1532, "markdown_mark_copies_wrapped_siblings_from_the_displayed_revision", Snapshot_golden);
    ("select_mode_tests.rs", 1603, "markdown_mark_expands_and_moves_between_sections", Pure_semantic);
    ("select_mode_tests.rs", 1639, "markdown_sections_respect_heading_rank_and_parser_containers", Pure_semantic);
    ("select_mode_tests.rs", 1664, "markdown_mark_expands_nested_items_and_recovers_original_sibling_range", Snapshot_golden);
    ("select_mode_tests.rs", 1730, "markdown_mark_copies_code_with_language_and_only_selected_quote_levels", Pure_semantic);
    ("select_mode_tests.rs", 1748, "markdown_mark_copies_empty_items_at_the_edges_of_a_list", Snapshot_golden);
    ("select_mode_tests.rs", 1782, "markdown_mark_can_start_on_a_list_with_no_item_text", Pure_semantic);
    ("select_mode_tests.rs", 1800, "markdown_mark_fences_rendered_mermaid_as_plain_code", Pure_semantic);
    ("select_mode_tests.rs", 1816, "markdown_mark_can_round_trip_from_rectangle_to_table", Pure_semantic);
    ("select_mode_tests.rs", 1830, "markdown_mark_copies_the_visible_task_label_and_only_the_selected_container", Pure_semantic);
    ("select_mode_tests.rs", 1848, "markdown_mark_expands_the_live_table_at_the_revision_seen_before_the_next_delta", Mock_io);
    ("transcript_reflow.rs", 199, "visible_history_rows_are_cached_for_resize_replay", Pure_semantic);
    ("transcript_reflow.rs", 208, "visible_history_rows_keep_one_row_for_a_full_height_composer", Pure_semantic);
    ("transcript_reflow.rs", 217, "schedule_debounced_postpones_existing_reflow", Mock_io);
    ("transcript_reflow.rs", 233, "schedule_debounced_postpones_due_existing_reflow", Mock_io);
    ("transcript_reflow.rs", 246, "first_observed_width_marks_reflow_baseline", Pure_semantic);
    ("transcript_reflow.rs", 258, "mark_reflowed_width_records_actual_rebuild_width", Pure_semantic);
    ("transcript_reflow.rs", 269, "reflow_needed_compares_against_actual_rebuild_width", Pure_semantic);
    ("transcript_reflow.rs", 279, "pending_reflow_target_prevents_repeated_reschedule", Pure_semantic);
    ("transcript_reflow.rs", 290, "clear_pending_reflow_allows_same_width_to_be_rescheduled", Pure_semantic);
    ("transcript_reflow.rs", 301, "mark_reflowed_width_reports_unchanged_width", Pure_semantic);
    ("transcript_reflow.rs", 310, "take_stream_finish_reflow_needed_drains_resize_request", Pure_semantic);
    ("transcript_reflow.rs", 319, "take_stream_finish_reflow_needed_drains_ran_during_stream", Pure_semantic);
    ("transcript_reflow.rs", 328, "clear_resets_stream_reflow_flags", Pure_semantic);
    ("markdown_element_copy_tests.rs", 7, "supported_elements_preserve_structure_at_narrow_and_wide_widths", Pure_semantic);
    ("markdown_element_copy_tests.rs", 35, "transformed_content_copies_visible_text_without_active_html_or_images", Pure_semantic);
    ("markdown_element_copy_tests.rs", 60, "math_and_mermaid_copy_the_visible_rendering", Pure_semantic);
    ("markdown_element_copy_tests.rs", 78, "blockquote_selection_copies_only_selected_content", Snapshot_golden);
    ("markdown_element_copy_tests.rs", 133, "quoted_tables_reconstruct_wrapped_cell_values", Pure_semantic);
    ("markdown_element_copy_tests.rs", 163, "quoted_task_lists_preserve_checkbox_states", Snapshot_golden);
    ("markdown_element_copy_tests.rs", 193, "mouse_selected_blockquote_copies_without_markers", Mock_io);
    ("source_cell_tests.rs", 20, "reasoning_copy_joins_soft_wraps_and_retains_the_existing_rendering", Pure_semantic);
    ("source_cell_tests.rs", 39, "plan_copy_retains_checkboxes_but_omits_wrapping_gutters", Pure_semantic);
    ("source_cell_tests.rs", 60, "question_copy_retains_answer_labels_masks_secrets_and_keeps_unanswered_suffixes", Pure_semantic);
    ("source_cell_tests.rs", 118, "recap_copy_preserves_hard_lines_and_reflows_only_soft_wraps", Pure_semantic);
    ("source_cell_tests.rs", 187, "recap_tabs_preserve_url_wrapping_and_source_across_resize", Pure_semantic);
    ("source_cell_tests.rs", 227, "selected_recap_remains_visible_when_resize_cannot_fit_its_gutter", Snapshot_golden);
    ("source_cell_tests.rs", 293, "resize_restores_the_exact_styles_of_whitespace_omitted_by_wrapping", Pure_semantic);
    ("turn_details_tests.rs", 10, "tool_group_keeps_only_the_last_label_from_the_newest_cell", Pure_semantic);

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
  gross_mapped = 76
  && count_class Pure_semantic = 49
  && count_class Mock_io = 15
  && snapshot_frozen = 12
  && blocked_tests = 0
  && semantic_pins = 64
  && semantic_pins + snapshot_frozen + blocked_tests
     = gross_mapped
  && executable_pins = 76
  && live_wired = 0
  && List.length files = 5
