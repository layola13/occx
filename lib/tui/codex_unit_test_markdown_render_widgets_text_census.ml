(* Unit-test surface, tui support round 11 line E census
   (2026-12-28).  Assigned cluster census first:
   upstream src/markdown files, src/render/, src/widgets/
   (no such directory upstream), src/text files hold 349
   tests and the streaming/highlight adjacent files
   hold 109 more; name-by-name comparison against
   every prior codex_unit_test_*census*.ml, checks
   module, the verdicts registry, COVERAGE.md and
   DIFFERENTIAL_SCAN_VERDICTS.md found only 1
   unregistered name in that whole area
   (render/highlight_model_tests), the other 457
   already registered in rounds 3-10.  To reach the
   round target without re-claiming registered names,
   this line expands to the nearest unregistered
   render/widget/text remainder, noted here:
   ui_tree_tests 67 of its 89 unregistered names
   (115 total, 26 claimed round 10 line D) plus
   wrapping_reuse_tests 2, for 70 gross = 70 net new
   on the round-10 integrated base (registered
   6,912, residual 495 of 7,407).  Lion four-way:
   A 50, B 6 (theme-file and terminal-palette
   harness mocked), D 13 (snapshot format frozen,
   state/wording pinned, never auto-accepted),
   C 0.  Dual caliber, never mixed: A+B semantic
   pins 56 versus D snapshot entries 14.  Census
   alone does not reduce the residual; executable
   pins live in
   codex_unit_test_markdown_render_widgets_text_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/render/highlight_model_tests.rs";
    "src/wrapping_reuse_tests.rs"; "src/ui_tree_tests.rs" ]

let entries =
  [
    (0, 7, "model_theme_files_preserve_custom_precedence_and_invalid_file_warnings", Mock_io);
    (1, 8, "custom_word_separator_reprocesses_the_remainder", Pure_semantic);
    (1, 32, "first_fit_reuse_preserves_styled_rows_and_source_ranges", Pure_semantic);
    (2, 597, "directly_constructed_text_keeps_a_bounded_utf8_prefix", Pure_semantic);
    (2, 607, "text_and_row_share_the_color_contract", Pure_semantic);
    (2, 648, "inline_modifiers_and_row_surfaces_follow_the_tree", Snapshot_golden);
    (2, 685, "hex_colors_use_the_terminal_palette_for_both_channels", Mock_io);
    (2, 724, "semantic_colors_follow_the_theme_and_terminal", Snapshot_golden);
    (2, 821, "terminal_commands_are_sanitized_within_each_string", Pure_semantic);
    (2, 834, "split_graphemes_use_the_first_style_and_require_unanimous_links", Pure_semantic);
    (2, 873, "collapsed_space_keeps_the_first_whitespace_owners_link", Pure_semantic);
    (2, 919, "measures_viewport_sizes_in_cells", Pure_semantic);
    (2, 930, "row_gap_separates_wrapped_items_only", Snapshot_golden);
    (2, 957, "wrapped_gap_preserves_the_nested_row_background", Pure_semantic);
    (2, 977, "clipped_row_gaps_only_mark_overflow_when_content_is_hidden", Pure_semantic);
    (2, 994, "col_stacks_rows_after_wrapping_and_skips_absent_children", Snapshot_golden);
    (2, 1018, "col_groups_bare_strings_and_counts_empty_elements_in_its_gaps", Snapshot_golden);
    (2, 1040, "col_skips_whitespace_only_anonymous_items_and_keeps_authored_breaks", Pure_semantic);
    (2, 1064, "col_interrupts_inline_flow_even_when_empty", Pure_semantic);
    (2, 1090, "wrapping_rows_reserve_a_gap_on_each_side_of_an_empty_column", Pure_semantic);
    (2, 1107, "col_inside_a_row_wraps_within_its_assigned_width", Pure_semantic);
    (2, 1123, "whitespace_collapses_across_styled_leaves", Snapshot_golden);
    (2, 1135, "reads_named_row_layout_props", Pure_semantic);
    (2, 1156, "between_keeps_statusline_groups_at_opposite_edges_when_resized", Snapshot_golden);
    (2, 1176, "center_and_end_align_each_wrapped_line_with_its_requested_gap", Snapshot_golden);
    (2, 1202, "end_alignment_uses_spare_padding_for_vertical_overflow", Snapshot_golden);
    (2, 1217, "center_and_end_place_consecutive_strings_as_one_item", Pure_semantic);
    (2, 1229, "aligned_rows_pad_visible_content_and_keep_link_targets_on_their_text", Pure_semantic);
    (2, 1258, "offscreen_blank_lines_count_toward_the_height_of_a_nested_row", Pure_semantic);
    (2, 1273, "nested_aligned_rows_leave_authored_blank_lines_unpainted", Pure_semantic);
    (2, 1301, "start_and_between_keep_their_gaps_before_blank_children", Pure_semantic);
    (2, 1320, "a_link_around_an_aligned_row_keeps_its_padding_unlinked", Pure_semantic);
    (2, 1348, "between_distributes_indivisible_cells_on_each_wrapped_line", Pure_semantic);
    (2, 1361, "rows_group_adjacent_strings_with_or_without_explicit_justification", Pure_semantic);
    (2, 1373, "between_matches_web_for_root_and_nested_rows", Snapshot_golden);
    (2, 1398, "between_rounds_each_fractional_position_to_the_nearest_cell", Snapshot_golden);
    (2, 1406, "wrapped_link_offsets_follow_each_row_and_stop_before_clipping", Pure_semantic);
    (2, 1427, "styled_text_wraps_in_the_space_its_nowrap_row_assigns", Pure_semantic);
    (2, 1447, "shrinking_a_hyphenated_word_reserves_the_siblings_column", Pure_semantic);
    (2, 1457, "wrapping_row_moves_a_hash_and_nonbreaking_pr_label_together", Pure_semantic);
    (2, 1485, "authored_line_breaks_and_collapsed_whitespace_preserve_styles_and_links", Snapshot_golden);
    (2, 1515, "earlier_sibling_grows_after_reserving_the_later_siblings_minimum", Pure_semantic);
    (2, 1526, "width_fitting_respects_word_hyphens_across_styles", Pure_semantic);
    (2, 1540, "blank_nested_row_keeps_its_height_without_displacing_a_wide_sibling", Pure_semantic);
    (2, 1559, "clamped_word_shrinks_to_keep_its_sibling_visible", Pure_semantic);
    (2, 1569, "blank_clamp_keeps_its_sibling_end_aligned_without_a_marker", Pure_semantic);
    (2, 1580, "clamped_blank_text_keeps_its_height_in_a_zero_width_slot", Pure_semantic);
    (2, 1591, "spacer_only_wrapping_row_stays_in_its_zero_width_slot", Pure_semantic);
    (2, 1605, "trailing_gap_keeps_the_aligned_glyph_at_the_viewport_edge", Pure_semantic);
    (2, 1619, "blank_wrapped_band_keeps_spacer_padding_for_clipping", Pure_semantic);
    (2, 1631, "a_blank_nested_gap_retains_its_inline_code_surface", Pure_semantic);
    (2, 1656, "stretched_wrapped_band_fills_the_last_background_cell", Pure_semantic);
    (2, 1670, "a_blank_nested_gap_does_not_shift_text_when_clipped", Pure_semantic);
    (2, 1685, "nested_row_background_fills_blank_lines_independently_of_siblings", Pure_semantic);
    (2, 1722, "inline_code_checks_theme_contrast_on_its_fill", Mock_io);
    (2, 1759, "clipped_code_tab_styles_the_marker_only_when_it_paints_cells", Pure_semantic);
    (2, 1774, "spacer_is_an_empty_leaf", Pure_semantic);
    (2, 1796, "spacers_share_each_bands_spare_width_before_justification", Snapshot_golden);
    (2, 1810, "spacers_share_height_only_in_stretched_columns", Pure_semantic);
    (2, 1829, "spacer_paints_the_row_fill_through_its_allocated_width", Pure_semantic);
    (2, 1844, "zero_width_spacer_keeps_vertical_overflow_safe", Pure_semantic);
    (2, 1852, "stretch_reaches_columns_through_nested_row_bands", Pure_semantic);
    (2, 1863, "wrapped_spacer_bands_share_a_taller_siblings_height", Pure_semantic);
    (2, 1874, "spacer_keeps_ordinary_gaps_on_authored_blank_lines", Pure_semantic);
    (2, 1885, "badge_is_one_sanitized_inline_box", Snapshot_golden);
    (2, 1901, "badge_labels_count_toward_tree_limits", Pure_semantic);
    (2, 1922, "semantic_badge_paints_its_gutters_and_keeps_the_surrounding_style", Mock_io);
    (2, 1949, "linked_and_plain_badges_share_colors_but_keep_distinct_underlines", Pure_semantic);
    (2, 1968, "badge_uses_a_measurable_surface_for_its_fill", Mock_io);
    (2, 2014, "badge_text_and_fill_follow_theme_changes_on_the_painted_surface", Mock_io);
  ]

let count c =
  List.length (List.filter (fun (_, _, _, k) -> k = c) entries)

let census_pin =
  List.length entries = 70
  && List.length files = 3
  && count Pure_semantic = 50
  && count Mock_io = 6
  && count Snapshot_golden = 14
  && count Platform_blocked = 0
