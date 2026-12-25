(* Attribute semantics surface: eighteenth embodied chunk
   of the attribute-occurrence census (completeness
   deepening round fifty-six).  Upstream codex-rs/tui at
   52baeae.  This chunk continues the test-harness /
   test-gate layer with the next 700 occurrences in path
   order after round fifty-five's
   transcript_view/copy_mode_tests.rs:27 #[test]
   (transcript_view/copy_mode_tests.rs:130 #[test] ..
   ui_tree_tests.rs:1 #![cfg(test)]; test 432,
   tokio::test 64, cfg 88, path 45, cfg_attr 40,
   derive 15, should_panic 6, ignore 5, serde 5),
   taking the first 700 entries of the
   table_detect_to_ui_tree_tests residual module
   (758 -> 58).  Each entry carries source, line, head,
   full attribute text (whitespace-collapsed) and target
   line, moved verbatim out of the
   codex_attribute_residual_* registry.  The effect
   classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Path_redirect, Cfg_attr_gate, Derive_traits,
   Should_panic, Ignore_test, Serde_directives).
   ococ overlap: registry only, no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/transcript_view/copy_mode_tests.rs", 130, "test", "#[test]", "fn copy_reveals_offscreen_block_with_context() {");
  ("src/transcript_view/copy_mode_tests.rs", 152, "test", "#[test]", "fn user_messages_support_vim_navigation_without_an_assistant_response() {");
  ("src/transcript_view/copy_mode_tests.rs", 191, "test", "#[test]", "fn marker_only_prompt_is_a_copy_target() {");
  ("src/transcript_view/copy_mode_tests.rs", 230, "test", "#[test]", "fn copy_highlight_fills_a_block_across_blank_and_wrapped_rows() {");
  ("src/transcript_view/copy_mode_tests.rs", 268, "test", "#[test]", "fn whole_user_turn_highlight_includes_bottom_padding() {");
  ("src/transcript_view/copy_mode_tests.rs", 308, "test", "#[test]", "fn rendered_mermaid_copies_source() {");
  ("src/transcript_view/copy_mode_tests.rs", 322, "test", "#[test]", "fn copy_source_survives_raw_rich_rendering_and_whitespace_normalization() {");
  ("src/transcript_view/copy_mode_tests.rs", 347, "test", "#[test]", "fn copy_completion_keeps_payload_count_and_follow_intent() {");
  ("src/transcript_view/copy_mode_tests.rs", 395, "test", "#[test]", "fn find_and_shift_click_release_copy_payload() {");
  ("src/transcript_view/copy_mode_tests.rs", 433, "test", "#[test]", "fn empty_copy_releases_input_guard() {");
  ("src/transcript_view/copy_mode_tests.rs", 449, "test", "#[test]", "fn copy_input_guard_is_released_on_all_selector_exits() {");
  ("src/transcript_view/copy_mode_tests.rs", 496, "test", "#[test]", "fn user_code_blocks_preserve_original_line_endings() {");
  ("src/transcript_view/copy_mode_tests.rs", 521, "test", "#[test]", "fn copying_a_disabled_fenced_table_uses_the_original_body() {");
  ("src/transcript_view/copy_mode_tests.rs", 554, "test", "#[test]", "fn copying_the_whole_typed_prompt_preserves_markdown_source() {");
  ("src/transcript_view/copy_mode_tests.rs", 573, "test", "#[test]", "fn latest_partial_response_owns_its_payload() {");
  ("src/transcript_view/copy_mode_tests.rs", 591, "test", "#[test]", "fn source_targets_survive_quotes_lists_and_rendered_tables() {");
  ("src/transcript_view/copy_mode_tests.rs", 644, "test", "#[test]", "fn rendered_fenced_table_has_a_block_highlight() {");
  ("src/transcript_view/copy_mode_tests.rs", 680, "test", "#[test]", "fn copy_navigation_leaves_context_and_preserves_the_center_band() {");
  ("src/transcript_view/copy_mode_tests.rs", 724, "test", "#[test]", "fn copy_resize_keeps_whole_user_padding_inside_context() {");
  ("src/transcript_view/copy_mode_tests.rs", 775, "test", "#[test]", "fn copy_navigation_keeps_bottom_context_when_prompt_header_appears() {");
  ("src/transcript_view/copy_on_select_tests.rs", 25, "test", "#[test]", "fn copy_on_select_waits_for_release_and_confirmed_delivery() {");
  ("src/transcript_view/copy_on_select_tests.rs", 144, "test", "#[test]", "fn copy_on_select_copies_word_and_line_on_release_without_dragging() {");
  ("src/transcript_view/copy_on_select_tests.rs", 178, "test", "#[test]", "fn copy_on_select_preserves_link_activation_and_ignores_empty_drags() {");
  ("src/transcript_view/copy_on_select_tests.rs", 225, "test", "#[test]", "fn x11_release_preserves_primary_when_auto_copy_is_disabled() {");
  ("src/transcript_view/diff_source_tests.rs", 12, "test", "#[test]", "fn wrapped_added_code_keeps_indentation_and_graphemes_when_copied_and_resized() {");
  ("src/transcript_view/diff_source_tests.rs", 38, "test", "#[test]", "fn annotated_diff_preserves_the_existing_hard_wrapped_visual_output() {");
  ("src/transcript_view/diff_source_tests.rs", 62, "test", "#[test]", "fn updated_diff_copy_includes_signs_but_no_line_number_gutters() {");
  ("src/transcript_view/follow_control.rs", 110, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/follow_control.rs", 111, "path", "#[path = \"follow_control_tests.rs\"]", "mod tests;");
  ("src/transcript_view/follow_control_tests.rs", 50, "test", "#[test]", "fn empty_click_restores_following_but_not_an_existing_pause() {");
  ("src/transcript_view/follow_control_tests.rs", 83, "test", "#[test]", "fn no_op_scroll_keeps_following_and_real_scroll_pauses() {");
  ("src/transcript_view/follow_control_tests.rs", 105, "test", "#[test]", "fn empty_viewport_does_not_show_back_to_bottom() {");
  ("src/transcript_view/follow_control_tests.rs", 122, "test", "#[test]", "fn copying_selection_at_bottom_does_not_show_back_to_bottom() {");
  ("src/transcript_view/follow_control_tests.rs", 157, "test", "#[test]", "fn closing_find_at_bottom_does_not_show_back_to_bottom() {");
  ("src/transcript_view/follow_control_tests.rs", 178, "test", "#[test]", "fn enlarging_paused_view_hides_back_to_bottom_when_tail_fits() {");
  ("src/transcript_view/follow_control_tests.rs", 216, "test", "#[test]", "fn copying_live_selection_retains_the_displayed_revision() {");
  ("src/transcript_view/follow_control_tests.rs", 251, "test", "#[test]", "fn control_tracks_pause_activity_hover_resize_and_click() {");
  ("src/transcript_view/follow_control_tests.rs", 295, "test", "#[test]", "fn hidden_control_does_not_consume_clicks_and_drag_out_cancels() {");
  ("src/transcript_view/follow_control_tests.rs", 336, "test", "#[test]", "fn height_changes_backfill_after_empty_click_but_preserve_deliberate_pause() {");
  ("src/transcript_view/footer.rs", 416, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/footer.rs", 417, "path", "#[path = \"footer_tests.rs\"]", "mod tests;");
  ("src/transcript_view/footer_tests.rs", 16, "test", "#[test]", "fn selection_at_bottom_restores_footer_without_resuming_following() {");
  ("src/transcript_view/footer_tests.rs", 125, "test", "#[test]", "fn selection_hints_follow_selected_text_instead_of_mouse_down() {");
  ("src/transcript_view/footer_tests.rs", 172, "test", "#[test]", "fn loading_preserves_selected_content_and_copy_action() {");
  ("src/transcript_view/footer_tests.rs", 235, "test", "#[test]", "fn loading_and_failure_preserve_search_query_and_caret() {");
  ("src/transcript_view/footer_tests.rs", 285, "test", "#[test]", "fn reading_a_find_result_shows_history_loading_and_failure() {");
  ("src/transcript_view/footer_tests.rs", 318, "test", "#[test]", "fn loading_completion_restores_unseen_activity_and_failure_stops_motion() {");
  ("src/transcript_view/footer_tests.rs", 359, "test", "#[test]", "fn passive_footer_keeps_jump_actions_in_one_row() {");
  ("src/transcript_view/footer_tests.rs", 387, "test", "#[test]", "fn narrow_selection_and_search_keep_complete_exit_hints() {");
  ("src/transcript_view/footer_tests.rs", 415, "derive", "#[derive(Debug, Default)]", "struct ActivityCell {");
  ("src/transcript_view/footer_tests.rs", 444, "test", "#[test]", "fn patch_disclosure_preserves_manual_scrolling() {");
  ("src/transcript_view/footer_tests.rs", 488, "test", "#[test]", "fn activity_focus_keeps_controls_without_passive_hints() {");
  ("src/transcript_view/footer_tests.rs", 570, "test", "#[test]", "fn transcript_footer_keys_remain_distinct_from_prose_and_query_text() {");
  ("src/transcript_view/input.rs", 137, "cfg", "#[cfg(test)]", "pub(crate) fn link_at(&self, column: u16, row: u16) -> Option<String> {");
  ("src/transcript_view/input.rs", 705, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/input.rs", 706, "path", "#[path = \"input_tests.rs\"]", "mod tests;");
  ("src/transcript_view/input.rs", 709, "cfg", "#[cfg(test)]", "mod right_click_copy_tests;");
  ("src/transcript_view/input.rs", 710, "path", "#[path = \"right_click_copy_tests.rs\"]", "mod right_click_copy_tests;");
  ("src/transcript_view/input_tests.rs", 10, "test", "#[test]", "fn mouse_scroll_speed_scales_rows_and_accumulates_fractional_movement() {");
  ("src/transcript_view/input_tests.rs", 59, "test", "#[test]", "fn decimal_mouse_scroll_speeds_preserve_whole_rows() {");
  ("src/transcript_view/input_tests.rs", 97, "test", "#[test]", "fn fractional_mouse_scroll_does_not_pause_following_until_a_row_moves() {");
  ("src/transcript_view/input_tests.rs", 136, "test", "#[test]", "fn an_older_page_between_clicks_keeps_the_last_reply_under_the_pointer() {");
  ("src/transcript_view/input_tests.rs", 164, "test", "#[test]", "fn partial_history_selection_tracks_the_painted_rows() {");
  ("src/transcript_view/input_tests.rs", 195, "test", "#[test]", "fn partial_history_multiline_drag_survives_height_changes() {");
  ("src/transcript_view/input_tests.rs", 214, "test", "#[test]", "fn partial_history_selection_includes_pages_loaded_before_and_after_press() {");
  ("src/transcript_view/input_tests.rs", 237, "test", "#[test]", "fn hover_links_match_wrapped_click_targets_and_refresh_after_scrolling() {");
  ("src/transcript_view/input_tests.rs", 291, "test", "#[test]", "fn hovering_a_streamed_link_after_resize_includes_already_emitted_rows() {");
  ("src/transcript_view/input_tests.rs", 330, "test", "#[test]", "fn hovering_a_wrapped_link_only_highlights_that_occurrence() {");
  ("src/transcript_view/input_tests.rs", 380, "test", "#[test]", "fn select_cursor_stands_out_on_only_the_current_wrapped_link() {");
  ("src/transcript_view/input_tests.rs", 395, "test", "#[test]", "fn select_enter_opens_the_keyboard_cursor_link_unless_text_is_marked() {");
  ("src/transcript_view/input_tests.rs", 429, "test", "#[test]", "fn agent_activity_underlines_the_full_wrapped_label() {");
  ("src/transcript_view/input_tests.rs", 480, "test", "#[test]", "fn terminal_file_links_resolve_visible_document_labels_without_reading_files() {");
  ("src/transcript_view/input_tests.rs", 532, "cfg", "#[cfg(unix)]", "{");
  ("src/transcript_view/input_tests.rs", 545, "test", "#[test]", "fn transcript_file_clicks_use_the_target_and_keep_source_locations_in_the_reader() {");
  ("src/transcript_view/input_tests.rs", 607, "test", "#[test]", "fn workspace_file_links_show_the_title_with_subtle_hover_and_open_the_same_location() {");
  ("src/transcript_view/input_tests.rs", 688, "test", "#[test]", "fn shift_click_extends_a_double_clicked_word_in_both_directions() {");
  ("src/transcript_view/input_tests.rs", 737, "test", "#[test]", "fn shift_click_preserves_selection_units_and_allows_dragging() {");
  ("src/transcript_view/input_tests.rs", 780, "test", "#[test]", "fn ordinary_click_opens_bare_and_markdown_links_on_release() {");
  ("src/transcript_view/input_tests.rs", 827, "test", "#[test]", "fn selection_mouse_does_not_open_links() {");
  ("src/transcript_view/input_tests.rs", 860, "test", "#[test]", "fn dragging_a_link_selects_text_and_never_opens_it() {");
  ("src/transcript_view/input_tests.rs", 901, "test", "#[test]", "fn scrolling_or_releasing_elsewhere_cancels_link_activation() {");
  ("src/transcript_view/input_tests.rs", 948, "test", "#[test]", "fn modified_clicks_still_open_immediately() {");
  ("src/transcript_view/input_tests.rs", 968, "test", "#[test]", "fn file_ranges_open_from_wrapped_prose_and_table_fragments() {");
  ("src/transcript_view/layout.rs", 153, "cfg", "#[cfg(test)]", "dot_test_size: Option<Option<(u32, u32)>>,");
  ("src/transcript_view/layout.rs", 478, "cfg", "#[cfg(test)]", "let state = RenderState {");
  ("src/transcript_view/layout.rs", 658, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/layout.rs", 659, "path", "#[path = \"layout_tests.rs\"]", "mod tests;");
  ("src/transcript_view/layout_tests.rs", 15, "derive", "#[derive(Debug, Default)]", "struct Cell {");
  ("src/transcript_view/layout_tests.rs", 41, "test", "#[test]", "fn layouts_refresh_for_width_animation_geometry_and_mutable_frames() {");
  ("src/transcript_view/layout_tests.rs", 129, "test", "#[test]", "fn recent_entries_are_reused_and_old_entries_are_evicted() {");
  ("src/transcript_view/layout_tests.rs", 189, "tokio::test", "#[tokio::test]", "async fn local_markdown_images_appear_at_their_labels_in_compact_replies() {");
  ("src/transcript_view/layout_tests.rs", 295, "tokio::test", "#[tokio::test]", "async fn inspected_photo_requires_its_own_local_workspace_even_with_a_cached_namesake() {");
  ("src/transcript_view/layout_tests.rs", 328, "tokio::test", "#[tokio::test]", "async fn retained_sixel_layouts_follow_cell_size_during_selection_and_find() {");
  ("src/transcript_view/layout_tests.rs", 396, "tokio::test", "#[tokio::test]", "async fn fullscreen_image_previews_follow_layout_without_entering_text_surfaces() {");
  ("src/transcript_view/layout_tests.rs", 565, "tokio::test", "#[tokio::test]", "async fn closed_find_keeps_expanded_tool_text_when_sixel_geometry_changes() {");
  ("src/transcript_view/layout_tests.rs", 650, "tokio::test", "#[tokio::test]", "async fn retained_kitty_images_follow_cell_size_during_and_after_selection() {");
  ("src/transcript_view/layout_tests.rs", 732, "tokio::test", "#[tokio::test]", "async fn retained_tool_images_refit_after_width_changes() {");
  ("src/transcript_view/layout_tests.rs", 737, "tokio::test", "#[tokio::test]", "async fn retained_tool_images_reload_after_file_changes() {");
  ("src/transcript_view/markdown_copy_tests.rs", 12, "path", "#[path = \"table_copy_tests.rs\"]", "mod tables;");
  ("src/transcript_view/markdown_copy_tests.rs", 15, "path", "#[path = \"markdown_element_copy_tests.rs\"]", "mod elements;");
  ("src/transcript_view/markdown_copy_tests.rs", 18, "test", "#[test]", "fn selected_markdown_preserves_lists_and_inline_code() {");
  ("src/transcript_view/markdown_copy_tests.rs", 86, "test", "#[test]", "fn partial_markup_is_balanced_and_preserves_selected_characters() {");
  ("src/transcript_view/markdown_copy_tests.rs", 134, "test", "#[test]", "fn inline_code_selection_copies_only_selected_content() {");
  ("src/transcript_view/markdown_copy_tests.rs", 178, "test", "#[test]", "fn mixed_file_targets_preserve_markdown_escaping() {");
  ("src/transcript_view/markdown_copy_tests.rs", 197, "test", "#[test]", "fn inline_boundaries_preserve_selected_text_and_formatting() {");
  ("src/transcript_view/markdown_copy_tests.rs", 262, "test", "#[test]", "fn lists_keep_nesting_and_paragraphs_without_sibling_spacers() {");
  ("src/transcript_view/markdown_copy_tests.rs", 279, "test", "#[test]", "fn code_only_is_literal_and_mixed_code_has_safe_fences() {");
  ("src/transcript_view/markdown_copy_tests.rs", 297, "test", "#[test]", "fn mixed_plain_output_remains_literal_in_html() {");
  ("src/transcript_view/markdown_copy_tests.rs", 332, "test", "#[test]", "fn reply_answer_distinguishes_whitespace_from_nonprinting_markdown() {");
  ("src/transcript_view/markdown_copy_tests.rs", 350, "test", "#[test]", "fn reply_caption_clips_on_overflow_and_copies_with_its_markdown_answer() {");
  ("src/transcript_view/markdown_copy_tests.rs", 382, "test", "#[test]", "fn full_reply_caption_preserves_links_and_partial_selections() {");
  ("src/transcript_view/markdown_copy_tests.rs", 416, "test", "#[test]", "fn mixed_user_prose_preserves_literal_text_without_code_fences() {");
  ("src/transcript_view/markdown_copy_tests.rs", 455, "test", "#[test]", "fn copied_selection_keeps_its_revision_and_format_across_resize() {");
  ("src/transcript_view/markdown_copy_tests.rs", 504, "test", "#[test]", "fn literal_punctuation_is_not_reinterpreted_and_selected_breaks_survive() {");
  ("src/transcript_view/markdown_copy_tests.rs", 519, "test", "#[test]", "fn explicit_hard_breaks_survive_only_when_selected() {");
  ("src/transcript_view/markdown_copy_tests.rs", 530, "test", "#[test]", "fn task_lists_and_transformed_tables_keep_their_meaning() {");
  ("src/transcript_view/markdown_copy_tests.rs", 551, "test", "#[test]", "fn link_entities_are_not_decoded_twice() {");
  ("src/transcript_view/markdown_copy_tests.rs", 564, "test", "#[test]", "fn selected_local_link_keeps_one_visible_destination() {");
  ("src/transcript_view/markdown_copy_tests.rs", 575, "test", "#[test]", "fn complete_rules_keep_structure_and_partial_rules_keep_selected_text() {");
  ("src/transcript_view/markdown_copy_tests.rs", 594, "test", "#[test]", "fn table_spillover_keeps_prose_outside_the_literal_table() {");
  ("src/transcript_view/markdown_copy_tests.rs", 607, "test", "#[test]", "fn partial_prose_keeps_leading_whitespace_outside_code_blocks() {");
  ("src/transcript_view/markdown_copy_tests.rs", 631, "test", "#[test]", "fn nested_tables_keep_their_copy_containers() {");
  ("src/transcript_view/markdown_copy_tests.rs", 648, "test", "#[test]", "fn selected_hard_breaks_survive_surrounding_blocks() {");
  ("src/transcript_view/markdown_copy_tests.rs", 687, "test", "#[test]", "fn selected_open_code_fence_keeps_streamed_rows_in_one_block() {");
  ("src/transcript_view/markdown_copy_tests.rs", 730, "test", "#[test]", "fn cross_cell_selection_keeps_boundary_breaks() {");
  ("src/transcript_view/markdown_copy_tests.rs", 754, "test", "#[test]", "fn adjacent_top_level_code_blocks_keep_blank_lines_and_boundaries() {");
  ("src/transcript_view/markdown_copy_tests.rs", 767, "test", "#[test]", "fn adjacent_code_containers_remain_separate() {");
  ("src/transcript_view/markdown_copy_tests.rs", 793, "test", "#[test]", "fn selected_list_and_code_containers_keep_their_structure() {");
  ("src/transcript_view/markdown_copy_tests.rs", 894, "test", "#[test]", "fn file_ranges_keep_hidden_destinations_when_copying_markdown() {");
  ("src/transcript_view/markdown_element_copy_tests.rs", 6, "test", "#[test]", "fn supported_elements_preserve_structure_at_narrow_and_wide_widths() {");
  ("src/transcript_view/markdown_element_copy_tests.rs", 34, "test", "#[test]", "fn transformed_content_copies_visible_text_without_active_html_or_images() {");
  ("src/transcript_view/markdown_element_copy_tests.rs", 59, "test", "#[test]", "fn math_and_mermaid_copy_the_visible_rendering() {");
  ("src/transcript_view/markdown_element_copy_tests.rs", 77, "test", "#[test]", "fn blockquote_selection_copies_only_selected_content() {");
  ("src/transcript_view/markdown_element_copy_tests.rs", 132, "test", "#[test]", "fn quoted_tables_reconstruct_wrapped_cell_values() {");
  ("src/transcript_view/markdown_element_copy_tests.rs", 162, "test", "#[test]", "fn quoted_task_lists_preserve_checkbox_states() {");
  ("src/transcript_view/markdown_element_copy_tests.rs", 192, "test", "#[test]", "fn mouse_selected_blockquote_copies_without_markers() {");
  ("src/transcript_view/mutations.rs", 287, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/mutations.rs", 288, "path", "#[path = \"mutations_tests.rs\"]", "mod tests;");
  ("src/transcript_view/mutations_tests.rs", 34, "test", "#[test]", "fn page_join_holds_the_reading_revision_until_navigation_reaches_a_surviving_cell() {");
  ("src/transcript_view/mutations_tests.rs", 77, "test", "#[test]", "fn page_join_keeps_selection_and_clearing_it_retains_the_reading_position() {");
  ("src/transcript_view/mutations_tests.rs", 109, "test", "#[test]", "fn page_join_merges_unseen_groups_while_an_unrelated_selection_is_held() {");
  ("src/transcript_view/mutations_tests.rs", 150, "test", "#[test]", "fn page_join_keeps_groups_scrolled_into_view_after_selecting_elsewhere() {");
  ("src/transcript_view/mutations_tests.rs", 182, "test", "#[test]", "fn scrolling_forward_out_of_a_replaced_group_resolves_the_surviving_cell_index() {");
  ("src/transcript_view/mutations_tests.rs", 207, "test", "#[test]", "fn page_join_does_not_hold_latest_or_a_reader_outside_the_replaced_group() {");
  ("src/transcript_view/mutations_tests.rs", 225, "test", "#[test]", "fn regrouping_the_tail_for_older_pages_does_not_report_new_activity() {");
  ("src/transcript_view/mutations_tests.rs", 247, "test", "#[test]", "fn regrouping_preserves_new_activity_that_has_not_yet_been_drawn() {");
  ("src/transcript_view/mutations_tests.rs", 262, "test", "#[test]", "fn absorbing_older_history_keeps_live_readers_and_selections_on_their_displayed_revision() {");
  ("src/transcript_view/mutations_tests.rs", 308, "test", "#[test]", "fn absorbing_a_read_canonical_tail_holds_it_until_navigation_leaves() {");
  ("src/transcript_view/mutations_tests.rs", 334, "test", "#[test]", "fn absorbing_older_history_excludes_only_the_hydration_revision_from_new_activity() {");
  ("src/transcript_view/mutations_tests.rs", 359, "test", "#[test]", "fn folding_a_reasoning_only_page_retains_its_find_and_copy_revision() {");
  ("src/transcript_view/prompt_header.rs", 74, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/prompt_header.rs", 75, "path", "#[path = \"prompt_header_tests.rs\"]", "mod tests;");
  ("src/transcript_view/prompt_header_tests.rs", 27, "test", "#[test]", "fn prompt_header_tracks_reading_and_yields_to_visible_prompts_and_short_screens() {");
  ("src/transcript_view/prompt_header_tests.rs", 91, "test", "#[test]", "fn header_sanitizes_controls_and_truncates_by_display_width() {");
  ("src/transcript_view/prompt_header_tests.rs", 102, "test", "#[test]", "fn pinned_prompt_matches_the_original_prompt_style() {");
  ("src/transcript_view/prompt_header_tests.rs", 132, "test", "#[test]", "fn mouse_selection_preserves_header_reservation_at_turn_boundaries() {");
  ("src/transcript_view/prompt_header_tests.rs", 214, "test", "#[test]", "fn paused_header_reservation_survives_copy_until_scroll_or_resize() {");
  ("src/transcript_view/prompt_style_tests.rs", 17, "test", "#[test]", "fn visible_rows_fill_inherited_styles_without_painting_outside_the_viewport() {");
  ("src/transcript_view/prompt_style_tests.rs", 50, "test", "#[test]", "fn prompt_margin_and_blank_background_survive_resize_without_changing_copy() {");
  ("src/transcript_view/prompt_style_tests.rs", 110, "test", "#[test]", "fn reserved_margin_uses_the_same_alignment_for_painting_and_selection() {");
  ("src/transcript_view/right_click_copy_tests.rs", 11, "test", "#[test]", "fn right_click_retains_selection_until_confirmed_and_preserves_reading_position() {");
  ("src/transcript_view/right_click_copy_tests.rs", 79, "test", "#[test]", "fn right_click_requires_a_nonempty_selection_and_a_press_inside_the_transcript() {");
  ("src/transcript_view/search.rs", 1059, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/search.rs", 1060, "path", "#[path = \"search_tests.rs\"]", "mod tests;");
  ("src/transcript_view/search_tests.rs", 7, "derive", "#[derive(Debug)]", "struct TestCell(String);");
  ("src/transcript_view/search_tests.rs", 55, "test", "#[test]", "fn entering_dot_messages_prefers_the_accepted_find_result() {");
  ("src/transcript_view/search_tests.rs", 142, "test", "#[test]", "fn accepted_dot_search_moves_focus_between_matching_messages() {");
  ("src/transcript_view/search_tests.rs", 168, "test", "#[test]", "fn dot_focus_survives_shrinking_and_scrolling_a_mark_offscreen() {");
  ("src/transcript_view/search_tests.rs", 204, "test", "#[test]", "fn dot_beginning_waits_for_the_oldest_page_and_skips_the_room_header() {");
  ("src/transcript_view/search_tests.rs", 235, "test", "#[test]", "fn dot_yank_uses_the_focused_message_even_with_unloaded_history() {");
  ("src/transcript_view/search_tests.rs", 263, "test", "#[test]", "fn dot_select_link_hint_keeps_message_actions() {");
  ("src/transcript_view/search_tests.rs", 288, "test", "#[test]", "fn dot_raw_mode_exposes_markdown_and_whole_copy_strips_controls() {");
  ("src/transcript_view/search_tests.rs", 327, "test", "#[test]", "fn retained_dot_search_match_keeps_frame_after_resize() {");
  ("src/transcript_view/search_tests.rs", 365, "test", "#[test]", "fn search_match_separates_user_prompts_only_while_visible() {");
  ("src/transcript_view/search_tests.rs", 446, "test", "#[test]", "fn partial_find_keeps_context_when_there_is_no_newer_match() {");
  ("src/transcript_view/search_tests.rs", 463, "test", "#[test]", "fn find_keeps_context_and_allows_reading_without_losing_the_query() {");
  ("src/transcript_view/search_tests.rs", 535, "test", "#[test]", "fn find_reduces_context_to_keep_a_tall_match_visible() {");
  ("src/transcript_view/search_tests.rs", 559, "test", "#[test]", "fn selection_pauses_find_and_normalized_navigation_resumes_the_same_query() {");
  ("src/transcript_view/search_tests.rs", 607, "test", "#[test]", "fn paging_away_from_a_live_match_does_not_restart_find() {");
  ("src/transcript_view/search_tests.rs", 651, "test", "#[test]", "fn reading_without_a_match_searches_from_the_visible_entry_in_each_direction() {");
  ("src/transcript_view/search_tests.rs", 685, "test", "#[test]", "fn resizing_a_read_find_result_preserves_relative_navigation() {");
  ("src/transcript_view/search_tests.rs", 737, "test", "#[test]", "fn reading_a_find_result_loads_older_context() {");
  ("src/transcript_view/search_tests.rs", 758, "test", "#[test]", "fn paging_below_a_live_find_result_resumes_current_output() {");
  ("src/transcript_view/search_tests.rs", 798, "test", "#[test]", "fn literal_search_preserves_unicode_source_offsets() {");
  ("src/transcript_view/search_tests.rs", 812, "test", "#[test]", "fn scanning_yields_and_finds_a_match_crossing_a_chunk_boundary() {");
  ("src/transcript_view/search_tests.rs", 843, "test", "#[test]", "fn short_history_entries_share_a_frame_without_starving_input() {");
  ("src/transcript_view/search_tests.rs", 864, "test", "#[test]", "fn replacing_scanned_content_restarts_search_while_reading_another_entry() {");
  ("src/transcript_view/search_tests.rs", 896, "test", "#[test]", "fn search_resumes_in_prepended_history_without_rescanning_the_newer_entry() {");
  ("src/transcript_view/search_tests.rs", 927, "test", "#[test]", "fn empty_find_keeps_following_new_output_after_a_page_join() {");
  ("src/transcript_view/search_tests.rs", 973, "test", "#[test]", "fn empty_find_preserves_reading_inside_a_joined_group() {");
  ("src/transcript_view/search_tests.rs", 1011, "test", "#[test]", "fn previous_match_continues_through_regrouped_pages_without_revisiting_newer_hits() {");
  ("src/transcript_view/search_tests.rs", 1082, "test", "#[test]", "fn previous_match_finds_the_prepended_part_of_a_regrouped_entry() {");
  ("src/transcript_view/search_tests.rs", 1135, "test", "#[test]", "fn enter_preserves_the_initial_scan_and_each_older_page_until_the_first_match() {");
  ("src/transcript_view/search_tests.rs", 1217, "test", "#[test]", "fn search_scans_a_page_inserted_after_the_retained_session_header() {");
  ("src/transcript_view/search_tests.rs", 1270, "test", "#[test]", "fn search_resumes_from_the_text_in_a_page_with_a_relocated_image() {");
  ("src/transcript_view/search_tests.rs", 1297, "test", "#[test]", "fn search_finds_the_first_older_entry_after_replaying_the_session_header() {");
  ("src/transcript_view/search_tests.rs", 1344, "test", "#[test]", "fn next_previous_highlight_and_cancel_share_the_transcript_position() {");
  ("src/transcript_view/search_tests.rs", 1402, "test", "#[test]", "fn legacy_search_shortcuts_navigate_in_both_directions_without_wrapping() {");
  ("src/transcript_view/search_tests.rs", 1442, "test", "#[test]", "fn find_expands_only_the_match_and_preserves_manual_disclosures() {");
  ("src/transcript_view/search_tests.rs", 1578, "test", "#[test]", "fn find_searches_hidden_live_content_and_collapses_it_when_leaving_the_match() {");
  ("src/transcript_view/search_tests.rs", 1644, "test", "#[test]", "fn selected_hidden_live_match_keeps_its_revision_without_persisting_expansion() {");
  ("src/transcript_view/search_tests.rs", 1719, "test", "#[test]", "fn find_reveals_hidden_command_output_and_restores_compact_presentation() {");
  ("src/transcript_view/search_tests.rs", 1791, "test", "#[test]", "fn search_preserves_both_presentation_positions() {");
  ("src/transcript_view/search_tests.rs", 1841, "test", "#[test]", "fn failed_history_waits_for_explicit_retry_and_empty_query_cancels_loading() {");
  ("src/transcript_view/search_tests.rs", 1882, "test", "#[test]", "fn live_scanning_restarts_when_its_source_changes() {");
  ("src/transcript_view/search_tests.rs", 1913, "test", "#[test]", "fn live_match_stays_displayed_after_commit_and_a_fresh_query_searches_current_content() {");
  ("src/transcript_view/search_tests.rs", 2040, "test", "#[test]", "fn leaving_a_regrouped_search_match_restarts_from_current_history() {");
  ("src/transcript_view/search_tests.rs", 2097, "test", "#[test]", "fn refining_a_query_restores_the_reading_position_while_history_loads() {");
  ("src/transcript_view/search_tests.rs", 2148, "test", "#[test]", "fn bounded_query_paste_keeps_the_suffix_and_whole_graphemes() {");
  ("src/transcript_view/search_tests.rs", 2176, "test", "#[test]", "fn query_projection_scrolls_the_existing_editor_and_tracks_its_caret() {");
  ("src/transcript_view/search_tests.rs", 2195, "test", "#[test]", "fn selection_keys_precede_find_and_typing_returns_to_query() {");
  ("src/transcript_view/select_mode.rs", 838, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/select_mode.rs", 839, "path", "#[path = \"select_mode_tests.rs\"]", "mod tests;");
  ("src/transcript_view/select_mode_tests.rs", 37, "test", "#[test]", "fn select_enter_opens_an_offscreen_link_before_redraw() {");
  ("src/transcript_view/select_mode_tests.rs", 58, "test", "#[test]", "fn entry_starts_on_the_last_selectable_visible_line() {");
  ("src/transcript_view/select_mode_tests.rs", 93, "test", "#[test]", "fn character_motion_crosses_line_and_entry_boundaries_without_invisible_stops() {");
  ("src/transcript_view/select_mode_tests.rs", 193, "test", "#[test]", "fn count_applies_to_one_select_motion_with_or_without_a_mark() {");
  ("src/transcript_view/select_mode_tests.rs", 229, "test", "#[test]", "fn vertical_motion_keeps_the_preferred_display_column() {");
  ("src/transcript_view/select_mode_tests.rs", 244, "test", "#[test]", "fn enter_without_a_mark_exits_but_enter_with_a_mark_copies_and_follows() {");
  ("src/transcript_view/select_mode_tests.rs", 270, "test", "#[test]", "fn word_motion_crosses_entries_and_word_end_selects_the_destination_word() {");
  ("src/transcript_view/select_mode_tests.rs", 286, "test", "#[test]", "fn reverse_line_selection_copies_complete_lines_in_document_order() {");
  ("src/transcript_view/select_mode_tests.rs", 305, "test", "#[test]", "fn visual_yank_lines_expands_both_ends_of_the_displayed_revision() {");
  ("src/transcript_view/select_mode_tests.rs", 362, "test", "#[test]", "fn yank_at_a_caret_uses_logical_lines_and_leaves_the_caret_in_place() {");
  ("src/transcript_view/select_mode_tests.rs", 426, "test", "#[test]", "fn yank_rows_count_adjacent_blank_lines_within_and_between_entries() {");
  ("src/transcript_view/select_mode_tests.rs", 444, "test", "#[test]", "fn empty_yank_preserves_an_unmarked_caret_for_yy() {");
  ("src/transcript_view/select_mode_tests.rs", 458, "test", "#[test]", "fn yank_respects_a_configured_mark_markdown_binding() {");
  ("src/transcript_view/select_mode_tests.rs", 472, "test", "#[test]", "fn pending_yank_waits_for_a_press_and_escape_only_cancels_the_operator() {");
  ("src/transcript_view/select_mode_tests.rs", 501, "test", "#[test]", "fn logical_line_end_handles_empty_lines_and_shifted_dollar() {");
  ("src/transcript_view/select_mode_tests.rs", 533, "test", "#[test]", "fn configured_pager_page_motion_moves_the_select_cursor() {");
  ("src/transcript_view/select_mode_tests.rs", 653, "test", "#[test]", "fn transcript_end_character_selection_includes_the_last_grapheme() {");
  ("src/transcript_view/select_mode_tests.rs", 665, "test", "#[test]", "fn swapping_the_active_end_preserves_text_and_moves_the_shrinking_endpoint() {");
  ("src/transcript_view/select_mode_tests.rs", 684, "test", "#[test]", "fn confirmed_copy_keeps_the_select_mode_caret_on_the_active_grapheme() {");
  ("src/transcript_view/select_mode_tests.rs", 710, "test", "#[test]", "fn find_accepts_at_the_match_and_cancel_restores_the_saved_selection() {");
  ("src/transcript_view/select_mode_tests.rs", 821, "test", "#[test]", "fn accepted_find_repeats_into_the_select_cursor() {");
  ("src/transcript_view/select_mode_tests.rs", 888, "test", "#[test]", "fn accepted_find_pins_an_expanded_match_before_select_mode_exits() {");
  ("src/transcript_view/select_mode_tests.rs", 969, "test", "#[test]", "fn yank_to_beginning_loads_history_without_moving_the_caret() {");
  ("src/transcript_view/select_mode_tests.rs", 997, "test", "#[test]", "fn beginning_motion_finishes_at_the_first_grapheme_after_paging() {");
  ("src/transcript_view/select_mode_tests.rs", 1017, "test", "#[test]", "fn shift_click_extends_from_the_keyboard_marks_fixed_anchor() {");
  ("src/transcript_view/select_mode_tests.rs", 1044, "test", "#[test]", "fn existing_mouse_selection_keeps_its_word_or_line_unit() {");
  ("src/transcript_view/select_mode_tests.rs", 1079, "test", "#[test]", "fn passive_mouse_events_do_not_reanchor_a_reverse_line_mark() {");
  ("src/transcript_view/select_mode_tests.rs", 1115, "test", "#[test]", "fn select_mode_renders_cursor_and_scannable_footer_hints() {");
  ("src/transcript_view/select_mode_tests.rs", 1204, "test", "#[test]", "fn linked_table_cell_shows_both_shortcuts_when_they_fit() {");
  ("src/transcript_view/select_mode_tests.rs", 1227, "test", "#[test]", "fn keyboard_table_mark_selects_cells_and_swaps_rectangle_corners() {");
  ("src/transcript_view/select_mode_tests.rs", 1291, "test", "#[test]", "fn keyboard_table_header_rectangle_excludes_record_values() {");
  ("src/transcript_view/select_mode_tests.rs", 1309, "test", "#[test]", "fn shift_click_extends_from_the_fixed_in_cell_text_anchor() {");
  ("src/transcript_view/select_mode_tests.rs", 1343, "test", "#[test]", "fn in_cell_word_motion_projects_boundaries_past_escaped_pipes() {");
  ("src/transcript_view/select_mode_tests.rs", 1364, "test", "#[test]", "fn shift_click_replaces_the_cell_mark_at_the_same_endpoint() {");
  ("src/transcript_view/select_mode_tests.rs", 1403, "test", "#[test]", "fn keyboard_cell_word_motion_crosses_a_wrapped_identifier() {");
  ("src/transcript_view/select_mode_tests.rs", 1425, "test", "#[test]", "fn keyboard_table_motion_skips_record_labels_and_reaches_empty_cells() {");
  ("src/transcript_view/select_mode_tests.rs", 1461, "test", "#[test]", "fn keyboard_cell_text_crosses_wraps_without_selecting_neighbors() {");
  ("src/transcript_view/select_mode_tests.rs", 1531, "test", "#[test]", "fn markdown_mark_copies_wrapped_siblings_from_the_displayed_revision() {");
  ("src/transcript_view/select_mode_tests.rs", 1602, "test", "#[test]", "fn markdown_mark_expands_and_moves_between_sections() {");
  ("src/transcript_view/select_mode_tests.rs", 1638, "test", "#[test]", "fn markdown_sections_respect_heading_rank_and_parser_containers() {");
  ("src/transcript_view/select_mode_tests.rs", 1663, "test", "#[test]", "fn markdown_mark_expands_nested_items_and_recovers_original_sibling_range() {");
  ("src/transcript_view/select_mode_tests.rs", 1729, "test", "#[test]", "fn markdown_mark_copies_code_with_language_and_only_selected_quote_levels() {");
  ("src/transcript_view/select_mode_tests.rs", 1747, "test", "#[test]", "fn markdown_mark_copies_empty_items_at_the_edges_of_a_list() {");
  ("src/transcript_view/select_mode_tests.rs", 1781, "test", "#[test]", "fn markdown_mark_can_start_on_a_list_with_no_item_text() {");
  ("src/transcript_view/select_mode_tests.rs", 1799, "test", "#[test]", "fn markdown_mark_fences_rendered_mermaid_as_plain_code() {");
  ("src/transcript_view/select_mode_tests.rs", 1815, "test", "#[test]", "fn markdown_mark_can_round_trip_from_rectangle_to_table() {");
  ("src/transcript_view/select_mode_tests.rs", 1829, "test", "#[test]", "fn markdown_mark_copies_the_visible_task_label_and_only_the_selected_container() {");
  ("src/transcript_view/select_mode_tests.rs", 1847, "test", "#[test]", "fn markdown_mark_expands_the_live_table_at_the_revision_seen_before_the_next_delta() {");
  ("src/transcript_view/selection.rs", 1198, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/selection.rs", 1199, "path", "#[path = \"selection_tests.rs\"]", "mod tests;");
  ("src/transcript_view/selection_tests.rs", 30, "test", "#[test]", "fn rtl_transcript_keyboard_crosses_original_mouse_anchor() {");
  ("src/transcript_view/selection_tests.rs", 53, "test", "#[test]", "fn rtl_transcript_keyboard_selection_is_logical_and_mouse_selection_is_visual() {");
  ("src/transcript_view/selection_tests.rs", 100, "test", "#[test]", "fn selection_highlights_hard_breaks_within_and_between_entries() {");
  ("src/transcript_view/selection_tests.rs", 138, "test", "#[test]", "fn copy_shortcuts_clear_selection_only_after_confirmed_delivery() {");
  ("src/transcript_view/selection_tests.rs", 225, "test", "#[test]", "fn command_c_ignores_release_and_copies_only_an_active_selection() {");
  ("src/transcript_view/selection_tests.rs", 265, "test", "#[test]", "fn enter_on_an_empty_selection_does_not_copy_or_reach_the_composer() {");
  ("src/transcript_view/selection_tests.rs", 336, "test", "#[test]", "fn clicking_and_clearing_selection_preserves_the_separator_row() {");
  ("src/transcript_view/selection_tests.rs", 428, "test", "#[test]", "fn live_selection_survives_commits_finalization_new_live_content_and_resize() {");
  ("src/transcript_view/selection_tests.rs", 483, "test", "#[test]", "fn tool_selection_copies_its_displayed_revision_after_the_tool_commits() {");
  ("src/transcript_view/selection_tests.rs", 530, "test", "#[test]", "fn word_and_line_drags_keep_the_initial_unit_when_direction_changes() {");
  ("src/transcript_view/selection_tests.rs", 556, "test", "#[test]", "fn keyboard_selection_moves_by_grapheme_and_keeps_its_column_across_short_lines() {");
  ("src/transcript_view/selection_tests.rs", 589, "test", "#[test]", "fn plain_and_shift_arrows_move_selection_on_press_and_repeat() {");
  ("src/transcript_view/selection_tests.rs", 613, "test", "#[test]", "fn modified_arrows_end_selection_and_return_input_to_the_owner() {");
  ("src/transcript_view/selection_tests.rs", 647, "test", "#[test]", "fn released_arrows_preserve_selection_and_reading_position() {");
  ("src/transcript_view/selection_tests.rs", 678, "test", "#[test]", "fn loading_older_history_extends_the_snapshot_without_adopting_new_commits() {");
  ("src/transcript_view/selection_tests.rs", 708, "test", "#[test]", "fn pending_copy_only_finishes_the_original_selection() {");
  ("src/transcript_view/source_cell_tests.rs", 19, "test", "#[test]", "fn reasoning_copy_joins_soft_wraps_and_retains_the_existing_rendering() {");
  ("src/transcript_view/source_cell_tests.rs", 38, "test", "#[test]", "fn plan_copy_retains_checkboxes_but_omits_wrapping_gutters() {");
  ("src/transcript_view/source_cell_tests.rs", 59, "test", "#[test]", "fn question_copy_retains_answer_labels_masks_secrets_and_keeps_unanswered_suffixes() {");
  ("src/transcript_view/source_cell_tests.rs", 117, "test", "#[test]", "fn recap_copy_preserves_hard_lines_and_reflows_only_soft_wraps() {");
  ("src/transcript_view/source_cell_tests.rs", 186, "test", "#[test]", "fn recap_tabs_preserve_url_wrapping_and_source_across_resize() {");
  ("src/transcript_view/source_cell_tests.rs", 226, "test", "#[test]", "fn selected_recap_remains_visible_when_resize_cannot_fit_its_gutter() {");
  ("src/transcript_view/source_cell_tests.rs", 292, "test", "#[test]", "fn resize_restores_the_exact_styles_of_whitespace_omitted_by_wrapping() {");
  ("src/transcript_view/table_copy_tests.rs", 26, "test", "#[test]", "fn rtl_table_wraps_cells_and_copies_in_markdown_order() {");
  ("src/transcript_view/table_copy_tests.rs", 72, "test", "#[test]", "fn diagonal_cell_drag_in_stacked_records_copies_both_complete_rows() {");
  ("src/transcript_view/table_copy_tests.rs", 111, "test", "#[test]", "fn table_drag_falls_back_to_text_and_keeps_the_release_endpoint() {");
  ("src/transcript_view/table_copy_tests.rs", 137, "test", "#[test]", "fn rectangular_clipboard_text_escapes_literal_pipes() {");
  ("src/transcript_view/table_copy_tests.rs", 164, "test", "#[test]", "fn table_copy_preserves_structure_across_grid_and_record_layouts() {");
  ("src/transcript_view/table_copy_tests.rs", 193, "test", "#[test]", "fn partial_table_selection_never_adds_unselected_cell_text() {");
  ("src/transcript_view/table_copy_tests.rs", 256, "test", "#[test]", "fn table_cells_keep_inline_formatting_alignment_and_literal_pipes() {");
  ("src/transcript_view/table_copy_tests.rs", 273, "test", "#[test]", "fn triple_click_below_a_short_grid_header_selects_its_text() {");
  ("src/transcript_view/table_copy_tests.rs", 283, "test", "#[test]", "fn header_only_and_empty_cells_keep_their_table_positions() {");
  ("src/transcript_view/table_copy_tests.rs", 303, "test", "#[test]", "fn separate_tables_and_code_remain_separate_blocks() {");
  ("src/transcript_view/table_copy_tests.rs", 311, "test", "#[test]", "fn table_separator_only_selection_keeps_visible_text() {");
  ("src/transcript_view/table_copy_tests.rs", 328, "test", "#[test]", "fn empty_selected_rows_keep_copy_spacing_without_newline_highlights() {");
  ("src/transcript_view/table_copy_tests.rs", 385, "test", "#[test]", "fn mouse_selects_wrapped_cell_text_and_rectangles() {");
  ("src/transcript_view/text.rs", 1218, "cfg", "#[cfg(test)]", "pub(super) fn reader_link_at(");
  ("src/transcript_view/text.rs", 1462, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/text.rs", 1463, "path", "#[path = \"text_tests.rs\"]", "mod tests;");
  ("src/transcript_view/text.rs", 1466, "cfg", "#[cfg(test)]", "mod diff_source_tests;");
  ("src/transcript_view/text.rs", 1467, "path", "#[path = \"diff_source_tests.rs\"]", "mod diff_source_tests;");
  ("src/transcript_view/text.rs", 1470, "cfg", "#[cfg(test)]", "mod source_cell_tests;");
  ("src/transcript_view/text.rs", 1471, "path", "#[path = \"source_cell_tests.rs\"]", "mod source_cell_tests;");
  ("src/transcript_view/text.rs", 1474, "cfg", "#[cfg(test)]", "mod prompt_style_tests;");
  ("src/transcript_view/text.rs", 1475, "path", "#[path = \"prompt_style_tests.rs\"]", "mod prompt_style_tests;");
  ("src/transcript_view/text.rs", 1478, "cfg", "#[cfg(test)]", "mod tab_tests;");
  ("src/transcript_view/text.rs", 1479, "path", "#[path = \"text_tabs_tests.rs\"]", "mod tab_tests;");
  ("src/transcript_view/text_tabs_tests.rs", 14, "test", "#[test]", "fn styled_tabs_use_row_stops_including_the_gutter() {");
  ("src/transcript_view/text_tabs_tests.rs", 77, "test", "#[test]", "fn tab_stops_restart_after_wrapping_and_resize_preserves_source_and_links() {");
  ("src/transcript_view/text_tabs_tests.rs", 113, "test", "#[test]", "fn leading_and_repeated_tabs_remain_selectable_below_one_tab_stop() {");
  ("src/transcript_view/text_tabs_tests.rs", 142, "test", "#[test]", "fn ordinary_spaces_before_tabs_affect_the_stop_without_entering_the_gutter() {");
  ("src/transcript_view/text_tabs_tests.rs", 161, "test", "#[test]", "fn hard_wrapped_tabs_keep_source_characters_and_actual_row_stops() {");
  ("src/transcript_view/text_tests.rs", 17, "test", "#[test]", "fn copying_wrapped_text_preserves_only_hard_newlines() {");
  ("src/transcript_view/text_tests.rs", 79, "test", "#[test]", "fn scrolled_plaintext_selection_matches_painted_tab_and_word_boundaries() {");
  ("src/transcript_view/text_tests.rs", 104, "test", "#[test]", "fn hit_testing_uses_graphemes_and_does_not_select_padding() {");
  ("src/transcript_view/text_tests.rs", 119, "test", "#[test]", "fn visible_rows_preserve_styles_and_wrapped_hyperlinks() {");
  ("src/transcript_view/text_tests.rs", 137, "test", "#[test]", "fn markdown_colors_keep_find_visible_when_the_heading_uses_all_emphasis() {");
  ("src/transcript_view/text_tests.rs", 176, "test", "#[test]", "fn selection_highlights_wide_graphemes_without_trailing_padding() {");
  ("src/transcript_view/text_tests.rs", 193, "test", "#[test]", "fn selected_newlines_respect_wrapping_and_synthetic_rows() {");
  ("src/transcript_view/text_tests.rs", 224, "test", "#[test]", "fn offsets_can_reach_rows_after_u16_limit() {");
  ("src/transcript_view/text_tests.rs", 243, "test", "#[test]", "fn aligned_text_excludes_synthetic_leading_columns() {");
  ("src/transcript_view/text_tests.rs", 267, "test", "#[test]", "fn empty_logical_lines_keep_their_hard_breaks() {");
  ("src/transcript_view/text_tests.rs", 281, "test", "#[test]", "fn source_provenance_preserves_spaces_and_excludes_gutters() {");
  ("src/transcript_view/text_tests.rs", 293, "test", "#[test]", "fn selected_revision_rewraps_both_directions_with_styles_and_indents() {");
  ("src/transcript_view/text_tests.rs", 336, "test", "#[test]", "fn partial_stream_fragment_does_not_copy_unseen_source_text() {");
  ("src/transcript_view/text_tests.rs", 345, "test", "#[test]", "fn narrow_wrapping_keeps_joined_emoji_whole() {");
  ("src/transcript_view/text_tests.rs", 363, "test", "#[test]", "fn fullscreen_markdown_keeps_a_fitting_url_on_one_row() {");
  ("src/transcript_view/text_tests.rs", 386, "test", "#[test]", "fn source_backed_markdown_copy_preserves_code_indentation() {");
  ("src/transcript_view/text_tests.rs", 403, "test", "#[test]", "fn repeated_source_prefix_never_becomes_a_synthetic_indent() {");
  ("src/transcript_view/text_tests.rs", 417, "test", "#[test]", "fn command_and_output_copy_preserve_hard_lines_across_resize() {");
  ("src/transcript_view/text_tests.rs", 471, "test", "#[test]", "fn background_stdin_copy_preserves_indentation_and_newlines() {");
  ("src/transcript_view/text_tests.rs", 485, "test", "#[test]", "fn rendered_markdown_file_targets_are_only_interactive_in_the_workspace() {");
  ("src/transcript_view/text_tests.rs", 519, "test", "#[test]", "fn document_link_navigation_preserves_occurrences_across_wraps() {");
  ("src/transcript_view/text_tests.rs", 545, "test", "#[test]", "fn rtl_transcript_reflow_keeps_link_hits_highlights_and_copy_logical() {");
  ("src/transcript_view/text_tests.rs", 597, "test", "#[test]", "fn rtl_transcript_preserves_command_boundaries() {");
  ("src/transcript_view/turn_details.rs", 576, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/turn_details.rs", 577, "path", "#[path = \"turn_details_tests.rs\"]", "mod tests;");
  ("src/transcript_view/turn_details_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Collapsed tool summaries retain just the final label in chronological order.");
  ("src/transcript_view/turn_details_tests.rs", 9, "test", "#[test]", "fn tool_group_keeps_only_the_last_label_from_the_newest_cell() {");
  ("src/transcript_view.rs", 1290, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view.rs", 1291, "path", "#[path = \"transcript_view_tests.rs\"]", "mod tests;");
  ("src/transcript_view.rs", 1294, "cfg", "#[cfg(test)]", "mod markdown_copy_tests;");
  ("src/transcript_view.rs", 1295, "path", "#[path = \"transcript_view/markdown_copy_tests.rs\"]", "mod markdown_copy_tests;");
  ("src/transcript_view.rs", 1298, "cfg", "#[cfg(test)]", "mod copy_on_select_tests;");
  ("src/transcript_view.rs", 1299, "path", "#[path = \"transcript_view/copy_on_select_tests.rs\"]", "mod copy_on_select_tests;");
  ("src/transcript_view_tests.rs", 16, "derive", "#[derive(Debug)]", "struct TestCell {");
  ("src/transcript_view_tests.rs", 77, "test", "#[test]", "fn document_scroll_indicators_use_visible_rows_without_laying_out_the_tail() {");
  ("src/transcript_view_tests.rs", 125, "test", "#[test]", "fn consecutive_user_prompts_share_one_background_block() {");
  ("src/transcript_view_tests.rs", 163, "test", "#[test]", "fn prompt_adjacency_uses_cached_retained_presentations() {");
  ("src/transcript_view_tests.rs", 181, "test", "#[test]", "fn joined_prompt_preserves_source_offsets_across_rewrap() {");
  ("src/transcript_view_tests.rs", 199, "test", "#[test]", "fn detailed_only_reasoning_separates_user_prompts() {");
  ("src/transcript_view_tests.rs", 234, "test", "#[test]", "fn page_keys_follow_pager_scroll_bindings() {");
  ("src/transcript_view_tests.rs", 305, "test", "#[test]", "fn terminal_output_disclosure_follows_live_history_and_keymap() {");
  ("src/transcript_view_tests.rs", 384, "test", "#[test]", "fn terminal_output_disclosure_counts_only_revealable_lines() {");
  ("src/transcript_view_tests.rs", 442, "test", "#[test]", "fn startup_warning_keeps_first_visible_header_in_place() {");
  ("src/transcript_view_tests.rs", 473, "test", "#[test]", "fn hidden_initial_entries_do_not_add_a_separator_but_visible_entries_do() {");
  ("src/transcript_view_tests.rs", 511, "test", "#[test]", "fn partial_history_fills_upward_above_the_live_tail() {");
  ("src/transcript_view_tests.rs", 540, "test", "#[test]", "fn partial_history_removes_hidden_prompts_while_paused() {");
  ("src/transcript_view_tests.rs", 557, "test", "#[test]", "fn reading_survives_prepend_and_new_output_then_returns_to_latest() {");
  ("src/transcript_view_tests.rs", 582, "test", "#[test]", "fn prepending_history_updates_pagination_position_before_the_next_frame() {");
  ("src/transcript_view_tests.rs", 605, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn scrolling_into_a_pending_page_holds_the_first_message_then_reveals_older_rows() {");
  ("src/transcript_view_tests.rs", 681, "test", "#[test]", "fn prefetch_and_interrupting_a_wait_preserve_the_reading_anchor() {");
  ("src/transcript_view_tests.rs", 711, "test", "#[test]", "fn beginning_wait_keeps_live_content_through_new_output_prepend_and_resize() {");
  ("src/transcript_view_tests.rs", 748, "test", "#[test]", "fn transcript_interaction_cancels_pending_beginning_without_losing_received_history() {");
  ("src/transcript_view_tests.rs", 794, "test", "#[test]", "fn returning_to_latest_cancels_beginning_intent_while_retaining_the_loaded_page() {");
  ("src/transcript_view_tests.rs", 845, "test", "#[test]", "fn transcript_jumps_leave_typing_and_effort_shortcuts_to_the_composer() {");
  ("src/transcript_view_tests.rs", 870, "test", "#[test]", "fn scrolling_to_latest_cancels_beginning_and_keeps_selection_when_the_final_page_arrives() {");
  ("src/transcript_view_tests.rs", 924, "test", "#[test]", "fn single_row_scrolling_crosses_an_entry_separator_in_both_directions() {");
  ("src/transcript_view_tests.rs", 939, "test", "#[test]", "fn selecting_within_an_edge_row_does_not_start_selection_autoscroll() {");
  ("src/transcript_view_tests.rs", 1027, "test", "#[test]", "fn wheel_scrolling_pauses_selection_autoscroll_until_the_next_drag() {");
  ("src/transcript_view_tests.rs", 1095, "test", "#[test]", "fn only_visible_history_is_laid_out_and_repeated_frames_reuse_it() {");
  ("src/transcript_view_tests.rs", 1139, "test", "#[test]", "fn selection_copies_source_across_wraps_and_survives_prepend() {");
  ("src/transcript_view_tests.rs", 1158, "test", "#[test]", "fn resize_keeps_the_logical_reading_anchor() {");
  ("src/transcript_view_tests.rs", 1188, "test", "#[test]", "fn zero_sized_viewport_is_safe_and_empty_history_accepts_navigation() {");
  ("src/transcript_view_tests.rs", 1197, "derive", "#[derive(Debug)]", "struct MutableHistoryCell {");
  ("src/transcript_view_tests.rs", 1221, "test", "#[test]", "fn cached_mutable_history_prevents_reusing_painted_geometry() {");
  ("src/transcript_view_tests.rs", 1238, "test", "#[test]", "fn mutable_history_formats_once_per_frame_and_refreshes_the_next_frame() {");
  ("src/transcript_view_tests.rs", 1288, "test", "#[test]", "fn selected_latest_content_keeps_new_activity_visible() {");
  ("src/transcript_view_tests.rs", 1301, "test", "#[test]", "fn live_reader_survives_commit_new_tail_resize_and_selection_then_rejoins_latest() {");
  ("src/transcript_view_tests.rs", 1360, "test", "#[test]", "fn scrolling_out_of_held_live_content_releases_its_revision() {");
  ("src/transcript_view_tests.rs", 1385, "test", "#[test]", "fn repeated_resize_preserves_plain_and_markdown_passages_before_the_next_draw() {");
  ("src/transcript_view_tests.rs", 1426, "test", "#[test]", "fn resizing_repeated_lines_keeps_the_same_occurrence() {");
  ("src/transcript_view_tests.rs", 1459, "test", "#[test]", "fn resize_uses_the_passage_from_the_current_live_or_replaced_entry() {");
  ("src/transcript_view_tests.rs", 1519, "test", "#[test]", "fn history_prefetch_counts_rows_in_preceding_entries() {");
  ("src/transcript_view_tests.rs", 1540, "test", "#[test]", "fn user_prompt_has_a_background_without_a_terminal_palette() {");
  ("src/transcript_view_tests.rs", 1566, "test", "#[test]", "fn spoken_prompt_selection_keeps_its_surface_contrast() {");
  ("src/transcript_view_tests.rs", 1660, "test", "#[test]", "fn tool_disclosure_hides_output() {");
  ("src/transcript_view_tests.rs", 1694, "test", "#[test]", "fn collapsing_tool_group_refills_viewport() {");
  ("src/transcript_view_tests.rs", 1730, "test", "#[test]", "fn hidden_reasoning_keeps_the_next_command_in_the_same_tool_group() {");
  ("src/transcript_view_tests.rs", 1886, "test", "#[test]", "fn hiding_a_read_match_preserves_an_open_command() {");
  ("src/transcript_view_tests.rs", 1926, "test", "#[test]", "fn late_command_completion_keeps_tool_groups_independent() {");
  ("src/transcript_view_tests.rs", 1996, "test", "#[test]", "fn late_tool_result_stays_independent_across_turns() {");
  ("src/transcript_view_tests.rs", 2031, "test", "#[test]", "fn tool_groups_expand_independently_inside_a_completed_turn() {");
  ("src/transcript_view_tests.rs", 2172, "test", "#[test]", "fn legacy_progress_stays_visible_until_a_final_answer() {");
  ("src/transcript_view_tests.rs", 2265, "test", "#[test]", "fn live_search_group_keeps_its_summary_in_the_parked_pane() {");
  ("src/tui/alternate_screen.rs", 301, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/tui/alternate_screen.rs", 302, "path", "#[path = \"alternate_screen_tests.rs\"]", "mod tests;");
  ("src/tui/alternate_screen_tests.rs", 3, "cfg", "#![cfg(unix)]", "use super::super::MouseCapture;");
  ("src/tui/alternate_screen_tests.rs", 11, "derive", "#[derive(Default)]", "struct KeyboardScreens {");
  ("src/tui/alternate_screen_tests.rs", 19, "test", "#[test]", "fn refreshed_mouse_policy_applies_to_fullscreen_and_overlays() {");
  ("src/tui/alternate_screen_tests.rs", 103, "test", "#[test]", "fn alternate_scroll_is_restored_across_handoff_and_exit() {");
  ("src/tui/alternate_screen_tests.rs", 136, "test", "#[test]", "fn editor_handoff_balances_keyboard_stacks_if_editor_leaves_the_screen() {");
  ("src/tui/alternate_screen_tests.rs", 213, "test", "#[test]", "fn emergency_restore_cleans_up_alternate_screen_overlays() {");
  ("src/tui/alternate_screen_tests.rs", 251, "test", "#[test]", "fn cleanup_write_failure_does_not_pop_the_wrong_screen() {");
  ("src/tui/alternate_screen_tests.rs", 313, "test", "#[test]", "fn owned_overlay_promotion_and_handoff_balance_both_keyboard_stacks() {");
  ("src/tui/alternate_screen_tests.rs", 378, "test", "#[test]", "fn failed_mouse_encoding_setup_is_cleaned_up() {");
  ("src/tui/alternate_screen_tests.rs", 414, "test", "#[test]", "fn failed_mouse_cleanup_still_leaves_owned_screen_and_remains_retryable() {");
  ("src/tui/alternate_screen_tests.rs", 463, "cfg", "#[cfg(not(windows))]", "fn pager_capture_restores_picker_input_without_a_screen_transition() {");
  ("src/tui/alternate_screen_tests.rs", 464, "test", "#[test]", "fn pager_capture_restores_picker_input_without_a_screen_transition() {");
  ("src/tui/alternate_screen_tests.rs", 527, "cfg", "#[cfg(not(windows))]", "fn failed_pager_capture_setup_restores_requested_and_actual_picker_policy() {");
  ("src/tui/alternate_screen_tests.rs", 528, "test", "#[test]", "fn failed_pager_capture_setup_restores_requested_and_actual_picker_policy() {");
  ("src/tui/alternate_screen_tests.rs", 566, "cfg", "#[cfg(not(windows))]", "fn identical_default_request_retries_after_failed_fallback_cleanup() {");
  ("src/tui/alternate_screen_tests.rs", 567, "test", "#[test]", "fn identical_default_request_retries_after_failed_fallback_cleanup() {");
  ("src/tui/event_stream.rs", 733, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/tui/event_stream.rs", 832, "test", "#[test]", "fn wheel_scrolls_without_capture_but_queued_gestures_are_ignored() {");
  ("src/tui/event_stream.rs", 848, "tokio::test", "#[tokio::test]", "async fn selection_escape_does_not_overtake_input() {");
  ("src/tui/event_stream.rs", 881, "tokio::test", "#[tokio::test]", "async fn canceling_a_download_preserves_other_input() {");
  ("src/tui/event_stream.rs", 915, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn mouse_events_preserve_coordinates_and_do_not_consume_the_next_key() {");
  ("src/tui/event_stream.rs", 938, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn only_captured_divider_motion_is_coalesced_and_stops_at_input_boundaries() {");
  ("src/tui/event_stream.rs", 986, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn focus_lost_is_forwarded_and_updates_terminal_state() {");
  ("src/tui/event_stream.rs", 997, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn focus_lost_consumed_by_startup_remains_visible_to_the_tui() {");
  ("src/tui/event_stream.rs", 1014, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn focus_gained_preserves_already_queued_key() {");
  ("src/tui/event_stream.rs", 1045, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn draw_and_key_events_yield_both() {");
  ("src/tui/event_stream.rs", 1075, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn lagged_draw_maps_to_draw() {");
  ("src/tui/event_stream.rs", 1088, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn resize_event_maps_to_resize() {");
  ("src/tui/event_stream.rs", 1105, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn error_or_eof_ends_stream() {");
  ("src/tui/event_stream.rs", 1116, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn resume_wakes_paused_stream() {");
  ("src/tui/event_stream.rs", 1140, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn resume_wakes_pending_stream() {");
  ("src/tui/frame_rate_limiter.rs", 39, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/tui/frame_rate_limiter.rs", 44, "test", "#[test]", "fn default_does_not_clamp() {");
  ("src/tui/frame_rate_limiter.rs", 51, "test", "#[test]", "fn clamps_to_min_interval_since_last_emit() {");
  ("src/tui/frame_requester.rs", 64, "cfg", "#[cfg(test)]", "impl FrameRequester {");
  ("src/tui/frame_requester.rs", 143, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/tui/frame_requester.rs", 163, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn test_schedule_frame_immediate_triggers_once() {");
  ("src/tui/frame_requester.rs", 186, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn test_schedule_frame_in_triggers_at_delay() {");
  ("src/tui/frame_requester.rs", 214, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn test_coalesces_multiple_requests_into_single_draw() {");
  ("src/tui/frame_requester.rs", 247, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn test_coalesces_mixed_immediate_and_delayed_requests() {");
  ("src/tui/frame_requester.rs", 270, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn test_limits_draw_notifications_to_120fps() {");
  ("src/tui/frame_requester.rs", 301, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn test_late_draw_still_limits_the_next_frame() {");
  ("src/tui/frame_requester.rs", 331, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn test_rate_limit_clamps_early_delayed_requests() {");
  ("src/tui/frame_requester.rs", 363, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn test_rate_limit_does_not_delay_future_draws() {");
  ("src/tui/frame_requester.rs", 392, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn test_multiple_delayed_requests_coalesce_to_earliest() {");
  ("src/tui/image_cells.rs", 21, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/tui/image_cells.rs", 22, "path", "#[path = \"image_cells_tests.rs\"]", "mod tests;");
  ("src/tui/image_cells_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Validate terminal dimensions before allocating a preview raster.");
  ("src/tui/image_cells_tests.rs", 7, "test", "#[test]", "fn cell_dimensions_bound_preview_work() {");
  ("src/tui/inline_image_history_tests.rs", 2, "cfg", "#![cfg(test)]", "use super::PendingHistoryLines;");
  ("src/tui/inline_image_history_tests.rs", 58, "test", "#[test]", "fn inline_history_erases_preview_before_scrolling_and_preserves_draft() {");
  ("src/tui/inline_image_history_tests.rs", 181, "test", "#[test]", "fn direct_kitty_preview_survives_history_above_the_viewport() {");
  ("src/tui/inline_image_history_tests.rs", 196, "test", "#[test]", "fn iterm2_file_preview_is_deleted_before_history_and_uploaded_on_the_next_draw() {");
  ("src/tui/inline_image_history_tests.rs", 215, "test", "#[test]", "fn iterm2_sidebar_preview_is_erased_before_history_and_redrawn_from_memory() {");
  ("src/tui/inline_image_history_tests.rs", 240, "test", "#[test]", "fn direct_kitty_preview_is_repainted_when_history_can_move_the_viewport() {");
  ("src/tui/link_pointer.rs", 123, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/tui/link_pointer.rs", 124, "path", "#[path = \"link_pointer_tests.rs\"]", "mod tests;");
  ("src/tui/link_pointer_tests.rs", 9, "test", "#[test]", "fn hover_transitions_are_deduplicated_and_restore_after_leaving_a_link() {");
  ("src/tui/link_pointer_tests.rs", 54, "test", "#[test]", "fn capture_release_restores_pointer_even_after_moving_off_link() {");
  ("src/tui/link_pointer_tests.rs", 55, "cfg", "#[cfg(unix)]", "fn capture_release_restores_pointer_even_after_moving_off_link() {");
  ("src/tui/link_pointer_tests.rs", 97, "test", "#[test]", "fn failed_write_is_retried_and_cleanup_remains_armed() {");
  ("src/tui/link_pointer_tests.rs", 124, "test", "#[test]", "fn motion_survives_repaint_but_not_drag_focus_loss_resize_or_resume() {");
  ("src/tui/notification_preview.rs", 16, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/tui/notification_preview.rs", 17, "path", "#[path = \"notification_preview_tests.rs\"]", "mod tests;");
  ("src/tui/notification_preview_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn notification_preview_preserves_disabled_backend_and_focus_policy() {");
  ("src/tui/owned_screen_tests.rs", 3, "cfg", "#![cfg(unix)]", "use super::MouseCapture;");
  ("src/tui/owned_screen_tests.rs", 28, "test", "#[test]", "fn owned_screen_preserves_inline_viewport_across_overlay_handoff_and_resume() {");
  ("src/tui/owned_screen_tests.rs", 70, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn owned_screen_lifecycle_child() {");
  ("src/tui/owned_screen_tests.rs", 71, "ignore", "#[ignore = \"spawned by the owned-screen lifecycle test\"]", "async fn owned_screen_lifecycle_child() {");
  ("src/tui/owned_screen_tests.rs", 280, "test", "#[test]", "fn owned_screen_resize_preserves_text_under_the_previous_sixel_pet() {");
  ("src/tui/owned_screen_tests.rs", 286, "test", "#[test]", "fn owned_screen_editor_return_after_resize_preserves_text_under_the_previous_sixel_pet() {");
  ("src/tui/owned_screen_tests.rs", 341, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn owned_screen_sixel_resize_child() {");
  ("src/tui/owned_screen_tests.rs", 342, "ignore", "#[ignore = \"spawned by the owned-screen Sixel resize test\"]", "async fn owned_screen_sixel_resize_child() {");
  ("src/tui/screen_size.rs", 101, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/tui/screen_size.rs", 102, "path", "#[path = \"screen_size_tests.rs\"]", "mod tests;");
  ("src/tui/screen_size_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn draw_size_policy_refreshes_only_after_resume() {");
  ("src/tui/screen_size_tests.rs", 32, "tokio::test", "#[tokio::test]", "async fn standalone_resize_draw_rechecks_settled_screen_size_once() {");
  ("src/tui/screen_size_tests.rs", 55, "tokio::test", "#[tokio::test]", "async fn resize_reflow_draw_consumes_reserved_screen_size() {");
  ("src/tui/screen_size_tests.rs", 73, "tokio::test", "#[tokio::test]", "async fn early_paint_preserves_settled_size_recheck() {");
  ("src/tui/screen_size_tests.rs", 95, "tokio::test", "#[tokio::test]", "async fn entering_alternate_screen_updates_cached_screen_size() {");
  ("src/tui/scrollback.rs", 86, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/tui/scrollback.rs", 87, "path", "#[path = \"scrollback_tests.rs\"]", "mod tests;");
  ("src/tui/scrollback_tests.rs", 21, "test", "#[test]", "fn windows_terminal_uses_full_screen_unless_zellij_is_active() {");
  ("src/tui/scrollback_tests.rs", 46, "test", "#[test]", "fn zellij_only_uses_full_screen_insertion_for_terminal_wrapped_history() {");
  ("src/tui/scrollback_tests.rs", 59, "test", "#[test]", "fn full_screen_history_insertion_preserves_terminal_scrollback() {");
  ("src/tui/scrollback_tests.rs", 119, "test", "#[test]", "fn full_screen_viewport_growth_preserves_terminal_scrollback() {");
  ("src/tui/scrollback_tests.rs", 177, "test", "#[test]", "fn standard_viewport_growth_preserves_composer_and_cursor() {");
  ("src/tui/scrollback_tests.rs", 254, "test", "#[test]", "fn standard_viewport_growth_uses_scrollback_preserving_newlines() {");
  ("src/tui/scrollback_tests.rs", 281, "test", "#[test]", "fn standard_viewport_growth_with_one_history_row_preserves_scrollback() {");
  ("src/tui/scrollback_tests.rs", 310, "test", "#[test]", "fn standard_viewport_growth_without_rows_is_cursor_neutral() {");
  ("src/tui/size_monitor.rs", 195, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/tui/size_monitor.rs", 196, "path", "#[path = \"size_monitor_tests.rs\"]", "mod tests;");
  ("src/tui/size_monitor_tests.rs", 31, "derive", "#[derive(Default)]", "struct KeySource {");
  ("src/tui/size_monitor_tests.rs", 98, "cfg", "#[cfg(unix)]", "crate::tui::job_control::SuspendContext::new(),");
  ("src/tui/size_monitor_tests.rs", 100, "cfg", "#[cfg(unix)]", "Arc::new(AtomicBool::new(/*v*/ false)),");
  ("src/tui/size_monitor_tests.rs", 106, "tokio::test", "#[tokio::test]", "async fn missed_resize_recovers_and_slow_query_does_not_block_input() {");
  ("src/tui/size_monitor_tests.rs", 159, "tokio::test", "#[tokio::test]", "async fn newer_resize_invalidates_in_flight_and_queued_samples() {");
  ("src/tui/size_monitor_tests.rs", 183, "tokio::test", "#[tokio::test]", "async fn unchanged_invalid_and_failed_samples_do_not_redraw() {");
  ("src/tui/size_monitor_tests.rs", 203, "tokio::test", "#[tokio::test]", "async fn mouse_change_wakes_idle_screen_and_ignores_stale_or_failed_probes() {");
  ("src/tui/size_monitor_tests.rs", 231, "tokio::test", "#[tokio::test]", "async fn terminal_handoff_pauses_queries_and_discards_old_results() {");
  ("src/tui/size_monitor_tests.rs", 256, "tokio::test", "#[tokio::test]", "async fn drop_does_not_wait_for_a_blocked_query_or_start_another() {");
  ("src/tui/size_monitor_tests.rs", 277, "test", "#[test]", "fn monitor_requires_tmux_detection() {");
  ("src/tui/terminal_stderr.rs", 202, "cfg", "#[cfg(all(test, target_os = \"macos\"))]", "mod tests {");
  ("src/tui/terminal_stderr.rs", 254, "test", "#[test]", "fn suppresses_stderr_only_while_terminal_is_owned() -> std::io::Result<()> {");
  ("src/tui/terminal_stderr.rs", 284, "test", "#[test]", "fn preserves_stderr_when_already_redirected() -> std::io::Result<()> {");
  ("src/tui/windows_console.rs", 6, "cfg", "#[cfg(all(test, not(windows)))]", "use tests::Win32InputMode;");
  ("src/tui/windows_console.rs", 326, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/tui/windows_console.rs", 327, "path", "#[path = \"windows_input_session_tests.rs\"]", "mod tests;");
  ("src/tui/windows_console_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise native input handling in a separate process with its own Windows console.");
  ("src/tui/windows_console_tests.rs", 84, "test", "#[test]", "fn release_probe_preserves_console_input() {");
  ("src/tui/windows_console_tests.rs", 124, "test", "#[test]", "fn mouse_capture_restores_console_mode_and_encoding() {");
  ("src/tui/windows_console_tests.rs", 256, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn fullscreen_editor_restores_vt_after_mouse_release() {");
  ("src/tui/windows_console_tests.rs", 290, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn editor_handoff_preserves_partial_paste_and_discards_queued_enter() {");
  ("src/tui/windows_console_tests.rs", 430, "path", "#[path = \"windows_startup_handoff_tests.rs\"]", "mod startup_handoff_tests;");
  ("src/tui/windows_input_session_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise session ownership with in-memory console flags and captured reporting writes.");
  ("src/tui/windows_input_session_tests.rs", 10, "cfg", "#[cfg(windows)]", "use crossterm::event::Win32InputMode;");
  ("src/tui/windows_input_session_tests.rs", 17, "cfg", "#[cfg(not(windows))]", "pub(super) enum Win32InputMode {");
  ("src/tui/windows_input_session_tests.rs", 18, "derive", "#[derive(Clone, Copy)]", "pub(super) enum Win32InputMode {");
  ("src/tui/windows_input_session_tests.rs", 53, "test", "#[test]", "fn exit_restores_reporting_for_the_original_input_reader() {");
  ("src/tui/windows_input_session_tests.rs", 69, "test", "#[test]", "fn repeated_setup_keeps_the_first_settings_until_release() {");
  ("src/tui/windows_input_session_tests.rs", 94, "test", "#[test]", "fn failed_picker_reactivation_rolls_back_the_first_reporting_target() {");
  ("src/tui/windows_input_session_tests.rs", 121, "test", "#[test]", "fn native_session_does_not_change_unprobed_reporting() {");
  ("src/tui/windows_input_session_tests.rs", 139, "test", "#[test]", "fn late_poll_does_not_restore_mouse_capture_as_the_parent_mode() {");
  ("src/tui/windows_input_session_tests.rs", 160, "test", "#[test]", "fn failed_console_restore_still_restores_reporting_once() {");
  ("src/tui/windows_input_session_tests.rs", 178, "test", "#[test]", "fn picker_reentry_keeps_original_modes_after_both_restores_fail() {");
  ("src/tui/windows_input_session_tests.rs", 197, "derive", "#[derive(Default)]", "struct ReportingOutput {");
  ("src/tui/windows_input_session_tests.rs", 216, "test", "#[test]", "fn failed_reactivation_keeps_modifier_reports_until_the_next_editor() {");
  ("src/tui/windows_input_session_tests.rs", 266, "test", "#[test]", "fn incomplete_cleanup_rechecks_vt_after_mouse_release() {");
  ("src/tui/windows_input_session_tests.rs", 294, "test", "#[test]", "fn failed_enable_rollback_is_retried_without_selecting_framed_input() {");
  ("src/tui/windows_input_session_tests.rs", 311, "test", "#[test]", "fn failed_enable_flush_restores_the_probed_mode_before_returning() {");
  ("src/tui/windows_input_session_tests.rs", 328, "test", "#[test]", "fn rolled_back_enabled_reports_are_suspended_for_the_next_editor() {");
  ("src/tui/windows_key_sequence.rs", 160, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/tui/windows_key_sequence.rs", 161, "path", "#[path = \"windows_key_sequence_tests.rs\"]", "mod tests;");
  ("src/tui/windows_key_sequence_tests.rs", 29, "tokio::test", "#[tokio::test]", "async fn repeated_mappings_decode_with_or_without_key_releases() {");
  ("src/tui/windows_key_sequence_tests.rs", 52, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn fragmented_mapping_waits_without_leaking_escape() {");
  ("src/tui/windows_key_sequence_tests.rs", 69, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn delayed_poll_consumes_queued_suffix_without_waiting_for_more_input() {");
  ("src/tui/windows_key_sequence_tests.rs", 98, "tokio::test", "#[tokio::test]", "async fn continuously_ready_mappings_yield_one_newline_at_a_time() {");
  ("src/tui/windows_key_sequence_tests.rs", 110, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn standalone_escape_and_partial_prefix_wake_at_fixed_deadline() {");
  ("src/tui/windows_key_sequence_tests.rs", 135, "tokio::test", "#[tokio::test]", "async fn literal_text_paste_native_keys_and_failed_prefixes_are_unchanged() {");
  ("src/tui/windows_key_sequence_tests.rs", 167, "tokio::test", "#[tokio::test]", "async fn mismatch_can_start_another_mapping_and_eof_replays_partial_input() {");
  ("src/tui/windows_key_sequence_tests.rs", 178, "tokio::test", "#[tokio::test]", "async fn errors_follow_pending_input_and_do_not_keep_partial_state() {");
  ("src/tui/windows_key_sequence_tests.rs", 197, "tokio::test", "#[tokio::test]", "async fn mapped_shift_enter_renders_newlines_in_the_composer() {");
  ("src/tui/windows_startup_handoff_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise a provider selection with input owned by the Windows console reader.");
  ("src/tui/windows_startup_handoff_tests.rs", 30, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn provider_confirmation_cannot_submit_the_startup_draft() {");
  ("src/tui/windows_startup_handoff_tests.rs", 71, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn picker_waits_for_a_paste_in_progress() {");
  ("src/tui/windows_startup_handoff_tests.rs", 91, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn picker_preserves_a_paste_decoded_after_the_draft_flush() {");
  ("src/tui/windows_startup_handoff_tests.rs", 121, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn unfinished_paste_cannot_open_the_picker() {");
  ("src/tui/windows_startup_handoff_tests.rs", 145, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn picker_honors_escape_cancelling_an_earlier_submission() {");
  ("src/tui.rs", 44, "cfg", "#[cfg(all(test, unix))]", "use self::input_boundary::terminal_input_is_readable;");
  ("src/tui.rs", 78, "cfg", "#[cfg(all(test, windows))]", "mod windows_console_tests;");
  ("src/tui.rs", 79, "path", "#[path = \"tui/windows_console_tests.rs\"]", "mod windows_console_tests;");
  ("src/tui.rs", 82, "cfg", "#[cfg(test)]", "mod inline_image_history_tests;");
  ("src/tui.rs", 83, "path", "#[path = \"tui/inline_image_history_tests.rs\"]", "mod inline_image_history_tests;");
  ("src/tui.rs", 86, "cfg", "#[cfg(test)]", "mod owned_screen_tests;");
  ("src/tui.rs", 87, "path", "#[path = \"tui/owned_screen_tests.rs\"]", "mod owned_screen_tests;");
  ("src/tui.rs", 89, "cfg", "#[cfg(all(test, unix))]", "mod panic_tests;");
  ("src/tui.rs", 90, "path", "#[path = \"tui_panic_tests.rs\"]", "mod panic_tests;");
  ("src/tui.rs", 96, "cfg", "#[cfg(all(test, unix))]", "mod startup_tests;");
  ("src/tui.rs", 97, "path", "#[path = \"tui_startup_tests.rs\"]", "mod startup_tests;");
  ("src/tui.rs", 100, "cfg", "#[cfg(test)]", "pub(crate) mod test_support;");
  ("src/tui.rs", 149, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/tui.rs", 162, "test", "#[test]", "fn unfocused_notification_condition_is_suppressed_when_focused() {");
  ("src/tui.rs", 170, "test", "#[test]", "fn always_notification_condition_emits_when_focused() {");
  ("src/tui.rs", 178, "test", "#[test]", "fn windows_console_input_modes_preserve_original_vt_input_state() {");
  ("src/tui.rs", 198, "test", "#[test]", "fn unfocused_notification_condition_emits_when_unfocused() {");
  ("src/tui.rs", 206, "test", "#[test]", "fn first_viewport_change_clears_from_new_viewport_when_old_viewport_is_empty() {");
  ("src/tui.rs", 247, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn inserting_history_lines_schedules_a_draw() {");
  ("src/tui.rs", 803, "cfg", "#[cfg(test)]", "pub(crate) fn pending_history_lines_for_test(&self) -> Vec<HyperlinkLine> {");
  ("src/tui_panic_tests.rs", 19, "test", "#[test]", "fn caught_panic_rehides_cursor_before_repainting_and_restores_its_shape() {");
  ("src/tui_panic_tests.rs", 139, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn caught_panic_pty_child() {");
  ("src/tui_panic_tests.rs", 140, "ignore", "#[ignore]", "async fn caught_panic_pty_child() {");
  ("src/tui_startup_tests.rs", 22, "test", "#[test]", "fn startup_preserves_typeahead_and_discards_buffered_action_key_after_first_draw() {");
  ("src/tui_startup_tests.rs", 197, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn startup_typeahead_pty_child() {");
  ("src/tui_startup_tests.rs", 198, "ignore", "#[ignore]", "async fn startup_typeahead_pty_child() {");
  ("src/turn_end_questions.rs", 354, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/turn_end_questions.rs", 355, "path", "#[path = \"turn_end_questions_tests.rs\"]", "mod tests;");
  ("src/turn_end_questions_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Desktop syntax compatibility for completed assistant questions.");
  ("src/turn_end_questions_tests.rs", 12, "test", "#[test]", "fn turn_end_questions_keep_markdown_and_option_details() {");
  ("src/turn_end_questions_tests.rs", 29, "test", "#[test]", "fn turn_end_questions_strip_only_heading_markers() {");
  ("src/turn_end_questions_tests.rs", 74, "test", "#[test]", "fn turn_end_questions_preserve_examples_and_extract_only_top_level_questions() {");
  ("src/turn_end_questions_tests.rs", 112, "test", "#[test]", "fn turn_end_questions_end_lazy_choices_but_preserve_later_nested_items() {");
  ("src/turn_end_questions_tests.rs", 134, "test", "#[test]", "fn turn_end_questions_after_shell_dollars_are_not_display_math() {");
  ("src/turn_end_questions_tests.rs", 141, "test", "#[test]", "fn turn_end_questions_nested_example_does_not_close_the_writing_block() {");
  ("src/turn_end_questions_tests.rs", 155, "test", "#[test]", "fn turn_end_questions_leave_the_entire_malformed_batch_inline() {");
  ("src/turn_end_questions_tests.rs", 195, "test", "#[test]", "fn turn_end_questions_never_renumber_after_an_unsupported_header() {");
  ("src/turn_end_questions_tests.rs", 217, "test", "#[test]", "fn turn_end_questions_do_not_infer_recommendations() {");
  ("src/turn_end_questions_tests.rs", 224, "test", "#[test]", "fn turn_end_questions_use_markdown_breaks_and_preserve_code_spacing() {");
  ("src/turn_end_questions_tests.rs", 253, "test", "#[test]", "fn turn_end_questions_resolve_labels_from_the_surrounding_message() {");
  ("src/ui_tree/generated_tests.rs", 85, "test", "#[test]", "fn generated_layouts_preserve_cells() {");
  ("src/ui_tree/render/allocate.rs", 92, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/ui_tree/render/allocate.rs", 93, "path", "#[path = \"allocate_tests.rs\"]", "mod tests;");
  ("src/ui_tree/render/allocate_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::Item;");
  ("src/ui_tree/render/allocate_tests.rs", 7, "test", "#[test]", "fn rounds_cumulative_edges_and_freezes_minima() {");
  ("src/ui_tree/render/constraints.rs", 62, "cfg", "#[cfg(test)]", "pub(super) trace: RefCell<super::trace::Trace>,");
  ("src/ui_tree/render/constraints.rs", 96, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/ui_tree/render/constraints.rs", 97, "path", "#[path = \"constraints_tests.rs\"]", "mod tests;");
  ("src/ui_tree/render/constraints.rs", 99, "cfg", "#[cfg(test)]", "pub(crate) use tests::counted;");
  ("src/ui_tree/render/constraints.rs", 101, "cfg", "#[cfg(test)]", "pub(super) use tests::record_visit;");
  ("src/ui_tree/render/flex.rs", 245, "cfg", "#[cfg(test)]", "width");
  ("src/ui_tree/render/output.rs", 144, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/ui_tree/render/output.rs", 145, "path", "#[path = \"output_tests.rs\"]", "mod tests;");
  ("src/ui_tree/render/output_tests.rs", 13, "test", "#[test]", "fn retained_text_scales_with_visible_styled_spans() {");
  ("src/ui_tree/render/output_tests.rs", 60, "test", "#[test]", "fn repeated_short_paint_preserves_the_taller_measurement() {");
  ("src/ui_tree/render/output_tests.rs", 84, "test", "#[test]", "fn plain_repaint_clears_links_and_paints_fills_at_a_new_origin() {");
  ("src/ui_tree/render/output_tests.rs", 119, "test", "#[test]", "fn rejects_an_oversized_run_even_when_paint_hides_it() {");
  ("src/ui_tree/render/output_tests.rs", 120, "should_panic", "#[should_panic(expected = \"run outside measured row\")]", "fn rejects_an_oversized_run_even_when_paint_hides_it() {");
  ("src/ui_tree/render/prepare.rs", 509, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/ui_tree/render/prepare.rs", 510, "path", "#[path = \"prepare_tests.rs\"]", "mod tests;");
  ("src/ui_tree/render/prepare_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::Paint;");
  ("src/ui_tree/render/prepare_tests.rs", 9, "test", "#[test]", "fn a_row_measures_whole_children_and_intervening_gaps() {");
  ("src/ui_tree/render/text.rs", 705, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/ui_tree/render/text.rs", 706, "path", "#[path = \"text_tests.rs\"]", "mod tests;");
  ("src/ui_tree/render/text_tests.rs", 1, "cfg", "#![cfg(test)]", "use pretty_assertions::assert_eq;");
  ("src/ui_tree/render/text_tests.rs", 6, "test", "#[test]", "fn styled_runs_have_the_same_breaks_as_contiguous_text() {");
  ("src/ui_tree/render/text_tests.rs", 18, "test", "#[test]", "fn chunks_of_a_clean_leaf_share_its_original_buffer() {");
  ("src/ui_tree/render.rs", 10, "cfg", "#[cfg(test)]", "mod trace;");
  ("src/ui_tree/render.rs", 54, "cfg", "#[cfg(test)]", "result.check_geometry(bounds);");
  ("src/ui_tree/render.rs", 384, "cfg", "#[cfg(test)]", "constraints::record_visit();");
  ("src/ui_tree/render.rs", 521, "cfg", "#[cfg(test)]", "pub(crate) use constraints::counted as counted_layout;");
  ("src/ui_tree/theme.rs", 188, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(super) enum Color {");
  ("src/ui_tree/theme.rs", 250, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\", type = \"`#${string}`\") )]", "pub(super) struct HexRgb((u8, u8, u8));");
  ("src/ui_tree/theme.rs", 280, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(super) enum TextWeight {");
  ("src/ui_tree/visual_fixture_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Compare or update fixture snapshots of rendered UI Tree text and styling.");
  ("src/ui_tree/visual_fixture_tests.rs", 31, "path", "#[path = \"generated_tests.rs\"]", "mod generated_tests;");
  ("src/ui_tree/visual_fixture_tests.rs", 50, "derive", "#[derive(Clone, Copy)]", "struct Section {");
  ("src/ui_tree/visual_fixture_tests.rs", 57, "derive", "#[derive(Debug, PartialEq, Eq)]", "struct Snapshot {");
  ("src/ui_tree/visual_fixture_tests.rs", 75, "derive", "#[derive(Debug, Deserialize, PartialEq, Eq, Serialize)]", "struct CellStyle {");
  ("src/ui_tree/visual_fixture_tests.rs", 76, "serde", "#[serde(deny_unknown_fields)]", "struct CellStyle {");
  ("src/ui_tree/visual_fixture_tests.rs", 80, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "fg: Option<String>,");
  ("src/ui_tree/visual_fixture_tests.rs", 82, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "bg: Option<String>,");
  ("src/ui_tree/visual_fixture_tests.rs", 84, "serde", "#[serde(default, skip_serializing_if = \"Vec::is_empty\")]", "modifiers: Vec<String>,");
  ("src/ui_tree/visual_fixture_tests.rs", 86, "serde", "#[serde(skip_serializing_if = \"Option::is_none\")]", "href: Option<String>,");
  ("src/ui_tree/visual_fixture_tests.rs", 90, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum Mode {");
  ("src/ui_tree/visual_fixture_tests.rs", 246, "test", "#[test]", "fn explicit_blank_padding_matches_omitted_padding() {");
  ("src/ui_tree/visual_fixture_tests.rs", 256, "test", "#[test]", "fn rejects_unclosed_hyperlink() {");
  ("src/ui_tree/visual_fixture_tests.rs", 257, "should_panic", "#[should_panic(expected = \"malformed OSC 8\")]", "fn rejects_unclosed_hyperlink() {");
  ("src/ui_tree/visual_fixture_tests.rs", 266, "test", "#[test]", "fn rejects_linked_glyph_that_claims_the_next_blank_cell() {");
  ("src/ui_tree/visual_fixture_tests.rs", 267, "should_panic", "#[should_panic(expected = \"incorrect width for glyph\")]", "fn rejects_linked_glyph_that_claims_the_next_blank_cell() {");
  ("src/ui_tree/visual_fixture_tests.rs", 276, "test", "#[test]", "fn rejects_cell_that_spills_into_the_next_row() {");
  ("src/ui_tree/visual_fixture_tests.rs", 277, "should_panic", "#[should_panic(expected = \"extends past the row\")]", "fn rejects_cell_that_spills_into_the_next_row() {");
  ("src/ui_tree/visual_fixture_tests.rs", 295, "test", "#[test]", "fn regeneration_requires_explicit_opt_in() {");
  ("src/ui_tree/visual_fixture_tests.rs", 302, "test", "#[test]", "fn rejects_invalid_regeneration_setting() {");
  ("src/ui_tree/visual_fixture_tests.rs", 303, "should_panic", "#[should_panic(expected = \"UI_TREE_REGENERATE must be 0 or 1\")]", "fn rejects_invalid_regeneration_setting() {");
  ("src/ui_tree/visual_fixture_tests.rs", 309, "test", "#[test]", "fn export_react_inputs() {");
  ("src/ui_tree/visual_fixture_tests.rs", 310, "ignore", "#[ignore = \"export the resolved inputs for a deliberate browser refresh\"]", "fn export_react_inputs() {");
  ("src/ui_tree/visual_fixture_tests.rs", 334, "test", "#[test]", "fn render_fixtures() {");
  ("src/ui_tree/visual_fixture_tests.rs", 716, "test", "#[test]", "fn clearing_a_surrounding_cell_is_observable() {");
  ("src/ui_tree/visual_fixture_tests.rs", 725, "test", "#[test]", "fn regeneration_rejects_paint_outside_the_viewport() {");
  ("src/ui_tree/visual_fixture_tests.rs", 726, "should_panic", "#[should_panic(expected = \"viewport origin or surrounding cells\")]", "fn regeneration_rejects_paint_outside_the_viewport() {");
  ("src/ui_tree/visual_fixture_tests.rs", 772, "derive", "#[derive(Deserialize)]", "struct Preview {");
  ("src/ui_tree/visual_fixture_tests.rs", 776, "derive", "#[derive(Deserialize)]", "struct Previews {");
  ("src/ui_tree/visual_fixture_tests.rs", 913, "test", "#[test]", "fn complete_non_stretching_text_is_height_independent() {");
  ("src/ui_tree/visual_fixture_tests.rs", 925, "test", "#[test]", "fn complete_nested_columns_are_height_independent() {");
  ("src/ui_tree/visual_fixture_tests.rs", 971, "test", "#[test]", "fn nested_clamps_repaint_after_a_resize_and_theme_change() {");
  ("src/ui_tree/visual_fixture_tests.rs", 1027, "test", "#[test]", "fn single_line_clamp_preserves_its_sibling_across_viewports() {");
  ("src/ui_tree/visual_fixture_tests.rs", 1046, "test", "#[test]", "fn styled_clamp_preserves_whole_graphemes_and_marker_style() {");
  ("src/ui_tree.rs", 7, "cfg", "#[cfg(test)]", "pub(crate) mod typescript;");
  ("src/ui_tree.rs", 11, "cfg", "#[cfg(test)]", "pub(crate) use render::counted_layout;");
  ("src/ui_tree.rs", 17, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/ui_tree.rs", 18, "path", "#[path = \"ui_tree_tests.rs\"]", "mod tests;");
  ("src/ui_tree.rs", 21, "cfg", "#[cfg(test)]", "mod visual_fixture_tests;");
  ("src/ui_tree.rs", 22, "path", "#[path = \"ui_tree/visual_fixture_tests.rs\"]", "mod visual_fixture_tests;");
  ("src/ui_tree.rs", 38, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(crate) struct UiTree(pub(crate) Option<UiNode>);");
  ("src/ui_tree.rs", 48, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\", rename = \"Element\") )]", "pub(crate) enum UiNode {");
  ("src/ui_tree.rs", 56, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<TextProps>\", optional))]", "props: TextProps,");
  ("src/ui_tree.rs", 71, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<ListProps>\", optional))]", "props: ListProps,");
  ("src/ui_tree.rs", 81, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<[(); 0]>\", optional))]", "children: [(); 0],");
  ("src/ui_tree.rs", 88, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<BadgeProps>\", optional))]", "props: BadgeProps,");
  ("src/ui_tree.rs", 118, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(crate) struct IconNode {");
  ("src/ui_tree.rs", 123, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<[(); 0]>\", optional))]", "children: [(); 0],");
  ("src/ui_tree.rs", 128, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(crate) struct IconProps {");
  ("src/ui_tree.rs", 135, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<bool>\", optional))]", "inline: bool,");
  ("src/ui_tree.rs", 140, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(crate) enum IconName {");
  ("src/ui_tree.rs", 162, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(crate) enum BadgeIcon {");
  ("src/ui_tree.rs", 169, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(crate) enum BadgeChildren {");
  ("src/ui_tree.rs", 196, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(crate) struct ListProps {");
  ("src/ui_tree.rs", 203, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<ListMarker>\", optional))]", "marker: ListMarker,");
  ("src/ui_tree.rs", 209, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "enum ListMarker {");
  ("src/ui_tree.rs", 219, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(crate) struct BadgeProps {");
  ("src/ui_tree.rs", 226, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<BadgeColor>\", optional))]", "color: BadgeColor,");
  ("src/ui_tree.rs", 232, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "enum BadgeColor {");
  ("src/ui_tree.rs", 245, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(crate) enum BoxProps {");
  ("src/ui_tree.rs", 248, "cfg_attr", "#[cfg_attr(test, ts(type = \"BoxColumnProps & { direction?: never }\"))]", "}");
  ("src/ui_tree.rs", 253, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(crate) enum DirectedBox {");
  ("src/ui_tree.rs", 256, "cfg_attr", "#[cfg_attr(test, ts(type = \"BoxColumnProps\"))]", "}");
  ("src/ui_tree.rs", 261, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "pub(crate) struct ColProps {");
  ("src/ui_tree.rs", 266, "cfg_attr", "#[cfg_attr(test, ts(type = \"number\"))]", "gap: u64,");
  ("src/ui_tree.rs", 272, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\", optional_fields = nullable))]", "pub(crate) struct TextProps {");
  ("src/ui_tree.rs", 290, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<bool>\", optional))]", "preserve_whitespace: bool,");
  ("src/ui_tree.rs", 298, "cfg_attr", "#[cfg_attr(test, ts(type = \"number\", optional))]", "max_lines: Option<u64>,");
  ("src/ui_tree.rs", 304, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\", optional_fields = nullable))]", "pub(crate) struct LinkProps {");
  ("src/ui_tree.rs", 314, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\", type = \"string\") )]", "pub(crate) struct LinkHref(String);");
  ("src/ui_tree.rs", 344, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\", optional_fields = nullable))]", "pub(crate) struct RowProps {");
  ("src/ui_tree.rs", 349, "cfg_attr", "#[cfg_attr(test, ts(type = \"number\"))]", "pub(crate) gap: u64,");
  ("src/ui_tree.rs", 358, "cfg_attr", "#[cfg_attr(test, ts(type = \"number\", optional))]", "pub(crate) row_gap: Option<u64>,");
  ("src/ui_tree.rs", 371, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<RowWrap>\", optional))]", "wrap: RowWrap,");
  ("src/ui_tree.rs", 380, "cfg_attr", "#[cfg_attr(test, ts(optional))]", "justify: Option<RowJustify>,");
  ("src/ui_tree.rs", 386, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "enum RowWrap {");
  ("src/ui_tree.rs", 395, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\"))]", "enum RowJustify {");
  ("src/ui_tree_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ]

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: 432 plain #[test] versus 64
   #[tokio::test] (28 bare, 22 current_thread flavor,
   ten current_thread with start_paused, four plain
   start_paused), and the harness fn names in source
   order. *)
let harness_kinds =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "test" && head <> "tokio::test" then None
      else
        match A.classify attr with
        | A.Test_harness (kind, _) -> Some kind
        | _ -> None)
    embodied_entries

let tokio_runtime_args =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "tokio::test" then None
      else
        match A.classify attr with
        | A.Test_harness (_, args) -> args
        | _ -> None)
    embodied_entries

let count_tokio_arg arg =
  List.length (List.filter (fun a -> a = arg) tokio_runtime_args)

let harness_fn_name target =
  let target = A.trim target in
  let target =
    if A.starts_with "async fn " target then
      String.sub target 9 (String.length target - 9)
    else if A.starts_with "fn " target then
      String.sub target 3 (String.length target - 3)
    else target
  in
  match String.index_opt target '(' with
  | Some i -> String.sub target 0 i
  | None -> target

let harness_fn_names =
  List.filter_map
    (fun (_, _, head, _, target) ->
      if head = "test" || head = "tokio::test"
      then Some (harness_fn_name target)
      else None)
    embodied_entries

(* cfg gates: 71 cfg(test) of which 12 inner
   #![cfg(test)] file gates, plus unix 6 (two inner),
   not(windows) 4, all(test, unix) 3 and the macos /
   not-windows / windows test gates. *)
let cfg_gate_exprs =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "cfg" then None
      else
        match A.classify attr with
        | A.Cfg_gate expr -> Some expr
        | _ -> None)
    embodied_entries

let count_cfg_expr expr =
  List.length (List.filter (fun e -> e = expr) cfg_gate_exprs)

let inner_cfg_count =
  List.length
    (List.filter
       (fun (_, _, head, attr, _) ->
         head = "cfg" && A.starts_with "#![" attr)
       embodied_entries)

(* Path redirects: the transcript-view, tui and
   ui_tree test-module tables, ending at the ui_tree
   visual-fixture tests. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect p -> Some p
        | _ -> None)
    embodied_entries

(* cfg_attr gates: all 40 are test-gated ts_rs
   TypeScript export directives on the ui_tree types
   (17 plain derive(ts_rs::TS) exports to
   ui-extensions.d.ts, three with nullable optional
   fields, the rest ts(as/type/optional) field
   overrides). *)
let cfg_attr_gates =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "cfg_attr" then None
      else
        match A.classify attr with
        | A.Cfg_attr_gate (cond, rest) -> Some (cond, rest)
        | _ -> None)
    embodied_entries

let count_cfg_attr_rest rest =
  List.length
    (List.filter (fun (_, r) -> r = rest) cfg_attr_gates)

(* Derive trait lists on the transcript / tui /
   ui_tree test and fixture types. *)
let derive_trait_lists =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "derive" then None
      else
        match A.classify attr with
        | A.Derive_traits traits -> Some traits
        | _ -> None)
    embodied_entries

let count_derive traits =
  List.length
    (List.filter (fun t -> t = traits) derive_trait_lists)

(* The six should_panic expectations (ui_tree render /
   visual-fixture rejection tests) and the five ignore
   gates (two owned-screen child processes, two PTY
   children, the React-input export). *)
let should_panic_args =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "should_panic" then None
      else
        match A.classify attr with
        | A.Should_panic args -> Some args
        | _ -> None)
    embodied_entries

let ignore_args =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "ignore" then None
      else
        match A.classify attr with
        | A.Ignore_test args -> Some args
        | _ -> None)
    embodied_entries

(* Serde directives on the visual-fixture CellStyle. *)
let serde_directives =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "serde" then None
      else
        match A.classify attr with
        | A.Serde_directives directives -> Some directives
        | _ -> None)
    embodied_entries

(* Production deviation fixed this round:
   transcript_view/copy_mode.rs decides copy-target
   emptiness with Rust str::trim (Unicode White_Space);
   Codex_copy_mode_surface.targets_of_cells and
   block_targets trimmed with OCaml String.trim (ASCII
   whitespace only), so an NBSP-only user message or
   response became a copy target and an NBSP-only
   blockquote payload survived. *)
let copy_target_labels cells =
  Codex_copy_mode_surface.targets_of_cells cells
  |> List.map (fun t -> t.Codex_copy_mode_surface.label)

let attribute_copy_mode_ui_tree_pin =
  List.length embodied_entries = 700
  && count_head "test" = 432
  && count_head "tokio::test" = 64
  && count_head "cfg" = 88 && count_head "path" = 45
  && count_head "cfg_attr" = 40
  && count_head "derive" = 15
  && count_head "should_panic" = 6
  && count_head "ignore" = 5 && count_head "serde" = 5
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 496
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 432
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 64
  && List.length tokio_runtime_args = 36
  && count_tokio_arg "flavor = \"current_thread\"" = 22
  && count_tokio_arg
       "flavor = \"current_thread\", start_paused = true"
     = 10
  && count_tokio_arg "start_paused = true" = 4
  && List.length harness_fn_names = 496
  && List.hd harness_fn_names
     = "copy_reveals_offscreen_block_with_context"
  && List.nth harness_fn_names 495
     = "styled_clamp_preserves_whole_graphemes_and_marker_style"
  && List.length cfg_gate_exprs = 88
  && count_cfg_expr "test" = 71
  && count_cfg_expr "unix" = 6
  && count_cfg_expr "not(windows)" = 4
  && count_cfg_expr "all(test, unix)" = 3
  && count_cfg_expr "all(test, target_os = \"macos\")" = 1
  && count_cfg_expr "all(test, not(windows))" = 1
  && count_cfg_expr "windows" = 1
  && count_cfg_expr "all(test, windows)" = 1
  && inner_cfg_count = 14
  && List.length path_redirects = 45
  && List.hd path_redirects = "follow_control_tests.rs"
  && List.nth path_redirects 44
     = "ui_tree/visual_fixture_tests.rs"
  && List.length cfg_attr_gates = 40
  && List.for_all (fun (cond, _) -> cond = "test")
       cfg_attr_gates
  && count_cfg_attr_rest
       "derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\")"
     = 17
  && count_cfg_attr_rest
       "derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\", optional_fields = nullable)"
     = 3
  && count_cfg_attr_rest "ts(optional)" = 1
  && List.length derive_trait_lists = 15
  && count_derive [ "Debug" ] = 3
  && count_derive [ "Default" ] = 3
  && count_derive [ "Debug"; "Default" ] = 2
  && count_derive [ "Clone"; "Copy" ] = 2
  && count_derive [ "Deserialize" ] = 2
  && count_derive
       [ "Debug"; "Deserialize"; "PartialEq"; "Eq";
         "Serialize" ]
     = 1
  && should_panic_args
     = [ Some "expected = \"run outside measured row\"";
         Some "expected = \"malformed OSC 8\"";
         Some "expected = \"incorrect width for glyph\"";
         Some "expected = \"extends past the row\"";
         Some
           "expected = \"UI_TREE_REGENERATE must be 0 or 1\"";
         Some
           "expected = \"viewport origin or surrounding cells\"" ]
  && ignore_args
     = [ Some
           "\"spawned by the owned-screen lifecycle test\"";
         Some
           "\"spawned by the owned-screen Sixel resize test\"";
         None; None;
         Some
           "\"export the resolved inputs for a deliberate browser refresh\"" ]
  && serde_directives
     = [ [ "deny_unknown_fields" ];
         [ "skip_serializing_if = \"Option::is_none\"" ];
         [ "skip_serializing_if = \"Option::is_none\"" ];
         [ "default";
           "skip_serializing_if = \"Vec::is_empty\"" ];
         [ "skip_serializing_if = \"Option::is_none\"" ] ]
  && copy_target_labels
       [ Codex_history_cell.User
           { message = "\194\160"; image_count = 0 };
         Codex_history_cell.Agent_message
           { text = "\227\128\128" } ]
     = []
  && copy_target_labels
       [ Codex_history_cell.User
           { message = "\194\160hi\227\128\128";
             image_count = 0 } ]
     = [ "user message" ]
