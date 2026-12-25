(* Attribute-occurrence residual registry: src/table_detect.rs .. src/ui_tree_tests.rs.
   Upstream codex-rs/tui at 52baeae.  Attribute census
   (completeness deepening round thirty-nine): every
   attribute occurrence not yet embodied as attribute
   semantics is registered here with source, line, head,
   full attribute text (whitespace-collapsed) and target
   line.  Raw occurrences: test-harness attributes on
   already-embodied test scenarios are included, no
   equivalent deduction.  Registry transcription only;
   attribute effects are not claimed implemented.
   ococ overlap: registry only, no replacement. *)

type entry = string * int * string * string * string

let entries : entry list =
  [
  ("src/ui_tree_tests.rs", 14, "test", "#[test]", "fn ui_extensions_reference_matches_renderer() -> color_eyre::Result<()> {");
  ("src/ui_tree_tests.rs", 46, "test", "#[test]", "fn elements_round_trip_and_require_explicit_row_spacing() {");
  ("src/ui_tree_tests.rs", 73, "test", "#[test]", "fn code_accepts_inline_children_and_counts_them_toward_tree_limits() {");
  ("src/ui_tree_tests.rs", 103, "test", "#[test]", "fn inline_code_preserves_literal_spacing_and_wraps_in_the_text_flow() {");
  ("src/ui_tree_tests.rs", 114, "test", "#[test]", "fn prose_before_code_can_wrap_before_a_preserved_space() {");
  ("src/ui_tree_tests.rs", 126, "test", "#[test]", "fn punctuation_can_wrap_at_the_start_of_a_code_span() {");
  ("src/ui_tree_tests.rs", 134, "test", "#[test]", "fn literal_space_between_sibling_code_spans_can_start_a_line() {");
  ("src/ui_tree_tests.rs", 154, "test", "#[test]", "fn prose_after_code_keeps_one_separator_until_the_line_wraps() {");
  ("src/ui_tree_tests.rs", 167, "test", "#[test]", "fn inline_code_keeps_spaces_and_wraps_across_styled_arguments() {");
  ("src/ui_tree_tests.rs", 192, "test", "#[test]", "fn inline_code_uses_the_subdued_fallback_for_translucent_highlights() {");
  ("src/ui_tree_tests.rs", 219, "test", "#[test]", "fn preserved_text_keeps_spacing_across_inline_styles_and_wraps() {");
  ("src/ui_tree_tests.rs", 253, "test", "#[test]", "fn clamping_text_reserves_space_for_following_fields() {");
  ("src/ui_tree_tests.rs", 281, "test", "#[test]", "fn viewport_overflow_cannot_reclaim_padding_already_used_by_a_clamp() {");
  ("src/ui_tree_tests.rs", 299, "test", "#[test]", "fn clamped_link_keeps_whole_graphemes_and_an_unlinked_marker() {");
  ("src/ui_tree_tests.rs", 316, "test", "#[test]", "fn empty_horizontal_box_keeps_its_flex_slot_and_separates_text_blocks() {");
  ("src/ui_tree_tests.rs", 328, "test", "#[test]", "fn box_defaults_to_a_column_and_uses_row_options_in_row_direction() {");
  ("src/ui_tree_tests.rs", 358, "test", "#[test]", "fn wrapped_code_keeps_a_leading_hyphen_with_the_hash() {");
  ("src/ui_tree_tests.rs", 374, "test", "#[test]", "fn inline_code_wraps_at_spaces_then_graphemes_and_expands_tabs_on_each_line() {");
  ("src/ui_tree_tests.rs", 406, "test", "#[test]", "fn inline_code_uses_its_own_foreground_background_and_weight_inside_styled_links() {");
  ("src/ui_tree_tests.rs", 459, "test", "#[test]", "fn rejects_invalid_gaps_and_elements() {");
  ("src/ui_tree_tests.rs", 482, "test", "#[test]", "fn deserialization_checks_limits_across_the_whole_tree() {");
  ("src/ui_tree_tests.rs", 514, "test", "#[test]", "fn links_only_annotate_their_own_cells() {");
  ("src/ui_tree_tests.rs", 538, "test", "#[test]", "fn exactly_fitting_halfwidth_voiced_katakana_is_visible() {");
  ("src/ui_tree_tests.rs", 543, "test", "#[test]", "fn ellipsis_counts_toward_width_only_when_there_is_overflow() {");
  ("src/ui_tree_tests.rs", 553, "test", "#[test]", "fn zero_width_fragments_do_not_style_the_ellipsis_or_add_row_gaps() {");
  ("src/ui_tree_tests.rs", 585, "test", "#[test]", "fn single_line_view_marks_vertical_overflow() {");
  ("src/ui_tree_tests.rs", 596, "test", "#[test]", "fn directly_constructed_text_keeps_a_bounded_utf8_prefix() {");
  ("src/ui_tree_tests.rs", 606, "test", "#[test]", "fn text_and_row_share_the_color_contract() {");
  ("src/ui_tree_tests.rs", 647, "test", "#[test]", "fn inline_modifiers_and_row_surfaces_follow_the_tree() {");
  ("src/ui_tree_tests.rs", 684, "test", "#[test]", "fn hex_colors_use_the_terminal_palette_for_both_channels() {");
  ("src/ui_tree_tests.rs", 723, "test", "#[test]", "fn semantic_colors_follow_the_theme_and_terminal() {");
  ("src/ui_tree_tests.rs", 820, "test", "#[test]", "fn terminal_commands_are_sanitized_within_each_string() {");
  ("src/ui_tree_tests.rs", 833, "test", "#[test]", "fn split_graphemes_use_the_first_style_and_require_unanimous_links() {");
  ("src/ui_tree_tests.rs", 872, "test", "#[test]", "fn collapsed_space_keeps_the_first_whitespace_owners_link() {");
  ("src/ui_tree_tests.rs", 918, "test", "#[test]", "fn measures_viewport_sizes_in_cells() {");
  ("src/ui_tree_tests.rs", 929, "test", "#[test]", "fn row_gap_separates_wrapped_items_only() {");
  ("src/ui_tree_tests.rs", 956, "test", "#[test]", "fn wrapped_gap_preserves_the_nested_row_background() {");
  ("src/ui_tree_tests.rs", 976, "test", "#[test]", "fn clipped_row_gaps_only_mark_overflow_when_content_is_hidden() {");
  ("src/ui_tree_tests.rs", 993, "test", "#[test]", "fn col_stacks_rows_after_wrapping_and_skips_absent_children() {");
  ("src/ui_tree_tests.rs", 1017, "test", "#[test]", "fn col_groups_bare_strings_and_counts_empty_elements_in_its_gaps() {");
  ("src/ui_tree_tests.rs", 1039, "test", "#[test]", "fn col_skips_whitespace_only_anonymous_items_and_keeps_authored_breaks() {");
  ("src/ui_tree_tests.rs", 1063, "test", "#[test]", "fn col_interrupts_inline_flow_even_when_empty() {");
  ("src/ui_tree_tests.rs", 1089, "test", "#[test]", "fn wrapping_rows_reserve_a_gap_on_each_side_of_an_empty_column() {");
  ("src/ui_tree_tests.rs", 1106, "test", "#[test]", "fn col_inside_a_row_wraps_within_its_assigned_width() {");
  ("src/ui_tree_tests.rs", 1122, "test", "#[test]", "fn whitespace_collapses_across_styled_leaves() {");
  ("src/ui_tree_tests.rs", 1134, "test", "#[test]", "fn reads_named_row_layout_props() {");
  ("src/ui_tree_tests.rs", 1155, "test", "#[test]", "fn between_keeps_statusline_groups_at_opposite_edges_when_resized() {");
  ("src/ui_tree_tests.rs", 1175, "test", "#[test]", "fn center_and_end_align_each_wrapped_line_with_its_requested_gap() {");
  ("src/ui_tree_tests.rs", 1201, "test", "#[test]", "fn end_alignment_uses_spare_padding_for_vertical_overflow() {");
  ("src/ui_tree_tests.rs", 1216, "test", "#[test]", "fn center_and_end_place_consecutive_strings_as_one_item() {");
  ("src/ui_tree_tests.rs", 1228, "test", "#[test]", "fn aligned_rows_pad_visible_content_and_keep_link_targets_on_their_text() {");
  ("src/ui_tree_tests.rs", 1257, "test", "#[test]", "fn offscreen_blank_lines_count_toward_the_height_of_a_nested_row() {");
  ("src/ui_tree_tests.rs", 1272, "test", "#[test]", "fn nested_aligned_rows_leave_authored_blank_lines_unpainted() {");
  ("src/ui_tree_tests.rs", 1300, "test", "#[test]", "fn start_and_between_keep_their_gaps_before_blank_children() {");
  ("src/ui_tree_tests.rs", 1319, "test", "#[test]", "fn a_link_around_an_aligned_row_keeps_its_padding_unlinked() {");
  ("src/ui_tree_tests.rs", 1347, "test", "#[test]", "fn between_distributes_indivisible_cells_on_each_wrapped_line() {");
  ("src/ui_tree_tests.rs", 1360, "test", "#[test]", "fn rows_group_adjacent_strings_with_or_without_explicit_justification() {");
  ("src/ui_tree_tests.rs", 1372, "test", "#[test]", "fn between_matches_web_for_root_and_nested_rows() {");
  ]

let entry_count = List.length entries
