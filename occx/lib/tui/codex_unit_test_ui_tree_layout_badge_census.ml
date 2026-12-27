(* Unit-test surface, tui support round 11 line D census
   (2026-12-28).  Assigned cluster census first:
   src/history_cell/ (192 tests), src/transcript* and
   transcript subtrees, src/diff* + get_git_diff and
   src/exec_cell/ each had 0 names unregistered against
   codex_unit_test_verdicts.ml, the selftest and every
   prior census/checks module at c6f43ba2, so this line
   supplements from the adjacent render-tree remainder
   src/ui_tree_tests.rs (89 unregistered of 115; the
   cluster line D claimed in round 10), taking the
   first 72 in file order and leaving 17 for later.
   Lion four-way: A pure semantic 35, B mock IO 23
   (buffer/palette/theme/link-cell harness mocked,
   assertions pinned), D snapshot golden 14 (format
   frozen, state/wording pinned, never auto-accepted),
   C platform blocked 0 (skip count visible: 0).
   Dual caliber, never mixed: A+B semantic pins 58
   versus D snapshot entries 14; 58 + 14 = 72 net.
   Pin/live dual count: 72 executable pins, live-wired
   0, wiring debt 72 (live ui-tree rendering does not
   yet delegate to the new state module; registered,
   not fake-wired).  Standalone registered 6,912 ->
   6,984, residual 495 -> 423; parallel round-11 lines
   must not sum standalone figures.  Note the name-level
   pool is smaller than the arithmetic residual: only
   126 upstream names appear in no tui module at all,
   so integration should re-derive the unified total
   name by name rather than summing standalone claims.
   Census alone does not reduce the residual; executable
   pins live in codex_unit_test_ui_tree_layout_badge_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files = [ "src/ui_tree_tests.rs" ]

let entries =
  [
    ("src/ui_tree_tests.rs", 597, "directly_constructed_text_keeps_a_bounded_utf8_prefix", Pure_semantic);
    ("src/ui_tree_tests.rs", 607, "text_and_row_share_the_color_contract", Pure_semantic);
    ("src/ui_tree_tests.rs", 648, "inline_modifiers_and_row_surfaces_follow_the_tree", Snapshot_golden);
    ("src/ui_tree_tests.rs", 685, "hex_colors_use_the_terminal_palette_for_both_channels", Mock_io);
    ("src/ui_tree_tests.rs", 724, "semantic_colors_follow_the_theme_and_terminal", Snapshot_golden);
    ("src/ui_tree_tests.rs", 821, "terminal_commands_are_sanitized_within_each_string", Pure_semantic);
    ("src/ui_tree_tests.rs", 834, "split_graphemes_use_the_first_style_and_require_unanimous_links", Mock_io);
    ("src/ui_tree_tests.rs", 873, "collapsed_space_keeps_the_first_whitespace_owners_link", Mock_io);
    ("src/ui_tree_tests.rs", 919, "measures_viewport_sizes_in_cells", Pure_semantic);
    ("src/ui_tree_tests.rs", 930, "row_gap_separates_wrapped_items_only", Snapshot_golden);
    ("src/ui_tree_tests.rs", 957, "wrapped_gap_preserves_the_nested_row_background", Mock_io);
    ("src/ui_tree_tests.rs", 977, "clipped_row_gaps_only_mark_overflow_when_content_is_hidden", Pure_semantic);
    ("src/ui_tree_tests.rs", 994, "col_stacks_rows_after_wrapping_and_skips_absent_children", Snapshot_golden);
    ("src/ui_tree_tests.rs", 1018, "col_groups_bare_strings_and_counts_empty_elements_in_its_gaps", Snapshot_golden);
    ("src/ui_tree_tests.rs", 1040, "col_skips_whitespace_only_anonymous_items_and_keeps_authored_breaks", Pure_semantic);
    ("src/ui_tree_tests.rs", 1064, "col_interrupts_inline_flow_even_when_empty", Mock_io);
    ("src/ui_tree_tests.rs", 1090, "wrapping_rows_reserve_a_gap_on_each_side_of_an_empty_column", Pure_semantic);
    ("src/ui_tree_tests.rs", 1107, "col_inside_a_row_wraps_within_its_assigned_width", Pure_semantic);
    ("src/ui_tree_tests.rs", 1123, "whitespace_collapses_across_styled_leaves", Snapshot_golden);
    ("src/ui_tree_tests.rs", 1135, "reads_named_row_layout_props", Pure_semantic);
    ("src/ui_tree_tests.rs", 1156, "between_keeps_statusline_groups_at_opposite_edges_when_resized", Snapshot_golden);
    ("src/ui_tree_tests.rs", 1176, "center_and_end_align_each_wrapped_line_with_its_requested_gap", Snapshot_golden);
    ("src/ui_tree_tests.rs", 1202, "end_alignment_uses_spare_padding_for_vertical_overflow", Snapshot_golden);
    ("src/ui_tree_tests.rs", 1217, "center_and_end_place_consecutive_strings_as_one_item", Pure_semantic);
    ("src/ui_tree_tests.rs", 1229, "aligned_rows_pad_visible_content_and_keep_link_targets_on_their_text", Mock_io);
    ("src/ui_tree_tests.rs", 1258, "offscreen_blank_lines_count_toward_the_height_of_a_nested_row", Pure_semantic);
    ("src/ui_tree_tests.rs", 1273, "nested_aligned_rows_leave_authored_blank_lines_unpainted", Mock_io);
    ("src/ui_tree_tests.rs", 1301, "start_and_between_keep_their_gaps_before_blank_children", Mock_io);
    ("src/ui_tree_tests.rs", 1320, "a_link_around_an_aligned_row_keeps_its_padding_unlinked", Mock_io);
    ("src/ui_tree_tests.rs", 1348, "between_distributes_indivisible_cells_on_each_wrapped_line", Pure_semantic);
    ("src/ui_tree_tests.rs", 1361, "rows_group_adjacent_strings_with_or_without_explicit_justification", Pure_semantic);
    ("src/ui_tree_tests.rs", 1373, "between_matches_web_for_root_and_nested_rows", Snapshot_golden);
    ("src/ui_tree_tests.rs", 1398, "between_rounds_each_fractional_position_to_the_nearest_cell", Snapshot_golden);
    ("src/ui_tree_tests.rs", 1406, "wrapped_link_offsets_follow_each_row_and_stop_before_clipping", Mock_io);
    ("src/ui_tree_tests.rs", 1427, "styled_text_wraps_in_the_space_its_nowrap_row_assigns", Mock_io);
    ("src/ui_tree_tests.rs", 1447, "shrinking_a_hyphenated_word_reserves_the_siblings_column", Pure_semantic);
    ("src/ui_tree_tests.rs", 1457, "wrapping_row_moves_a_hash_and_nonbreaking_pr_label_together", Mock_io);
    ("src/ui_tree_tests.rs", 1485, "authored_line_breaks_and_collapsed_whitespace_preserve_styles_and_links", Snapshot_golden);
    ("src/ui_tree_tests.rs", 1515, "earlier_sibling_grows_after_reserving_the_later_siblings_minimum", Pure_semantic);
    ("src/ui_tree_tests.rs", 1526, "width_fitting_respects_word_hyphens_across_styles", Pure_semantic);
    ("src/ui_tree_tests.rs", 1540, "blank_nested_row_keeps_its_height_without_displacing_a_wide_sibling", Pure_semantic);
    ("src/ui_tree_tests.rs", 1559, "clamped_word_shrinks_to_keep_its_sibling_visible", Pure_semantic);
    ("src/ui_tree_tests.rs", 1569, "blank_clamp_keeps_its_sibling_end_aligned_without_a_marker", Pure_semantic);
    ("src/ui_tree_tests.rs", 1580, "clamped_blank_text_keeps_its_height_in_a_zero_width_slot", Pure_semantic);
    ("src/ui_tree_tests.rs", 1591, "spacer_only_wrapping_row_stays_in_its_zero_width_slot", Pure_semantic);
    ("src/ui_tree_tests.rs", 1605, "trailing_gap_keeps_the_aligned_glyph_at_the_viewport_edge", Pure_semantic);
    ("src/ui_tree_tests.rs", 1619, "blank_wrapped_band_keeps_spacer_padding_for_clipping", Pure_semantic);
    ("src/ui_tree_tests.rs", 1631, "a_blank_nested_gap_retains_its_inline_code_surface", Mock_io);
    ("src/ui_tree_tests.rs", 1656, "stretched_wrapped_band_fills_the_last_background_cell", Mock_io);
    ("src/ui_tree_tests.rs", 1670, "a_blank_nested_gap_does_not_shift_text_when_clipped", Pure_semantic);
    ("src/ui_tree_tests.rs", 1685, "nested_row_background_fills_blank_lines_independently_of_siblings", Mock_io);
    ("src/ui_tree_tests.rs", 1722, "inline_code_checks_theme_contrast_on_its_fill", Mock_io);
    ("src/ui_tree_tests.rs", 1759, "clipped_code_tab_styles_the_marker_only_when_it_paints_cells", Mock_io);
    ("src/ui_tree_tests.rs", 1774, "spacer_is_an_empty_leaf", Pure_semantic);
    ("src/ui_tree_tests.rs", 1796, "spacers_share_each_bands_spare_width_before_justification", Snapshot_golden);
    ("src/ui_tree_tests.rs", 1810, "spacers_share_height_only_in_stretched_columns", Pure_semantic);
    ("src/ui_tree_tests.rs", 1829, "spacer_paints_the_row_fill_through_its_allocated_width", Mock_io);
    ("src/ui_tree_tests.rs", 1844, "zero_width_spacer_keeps_vertical_overflow_safe", Pure_semantic);
    ("src/ui_tree_tests.rs", 1852, "stretch_reaches_columns_through_nested_row_bands", Pure_semantic);
    ("src/ui_tree_tests.rs", 1863, "wrapped_spacer_bands_share_a_taller_siblings_height", Pure_semantic);
    ("src/ui_tree_tests.rs", 1874, "spacer_keeps_ordinary_gaps_on_authored_blank_lines", Mock_io);
    ("src/ui_tree_tests.rs", 1885, "badge_is_one_sanitized_inline_box", Snapshot_golden);
    ("src/ui_tree_tests.rs", 1901, "badge_labels_count_toward_tree_limits", Pure_semantic);
    ("src/ui_tree_tests.rs", 1922, "semantic_badge_paints_its_gutters_and_keeps_the_surrounding_style", Mock_io);
    ("src/ui_tree_tests.rs", 1949, "linked_and_plain_badges_share_colors_but_keep_distinct_underlines", Mock_io);
    ("src/ui_tree_tests.rs", 1968, "badge_uses_a_measurable_surface_for_its_fill", Mock_io);
    ("src/ui_tree_tests.rs", 2014, "badge_text_and_fill_follow_theme_changes_on_the_painted_surface", Mock_io);
    ("src/ui_tree_tests.rs", 2069, "clamped_text_reserves_room_for_a_whole_trailing_badge", Pure_semantic);
    ("src/ui_tree_tests.rs", 2080, "clipped_badge_accounts_for_previous_row_children", Pure_semantic);
    ("src/ui_tree_tests.rs", 2094, "clipping_only_the_badge_gutter_keeps_the_whole_label", Pure_semantic);
    ("src/ui_tree_tests.rs", 2103, "list_markers_hang_beside_wrapped_and_composed_items", Pure_semantic);
    ("src/ui_tree_tests.rs", 2119, "nested_lists_restart_numbering_and_keep_their_indent", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 72
  && count Pure_semantic = 35
  && count Mock_io = 23
  && count Render_frame = 0
  && count Snapshot_golden = 14
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
