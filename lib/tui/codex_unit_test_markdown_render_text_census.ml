(* Unit-test surface, tui support round 8 line D census
   (2026-12-27).  Widgets/markdown/text remaining cluster:
   markdown_render_tests.rs first 86 tests (bare/table
   links, paragraphs, headings, blockquotes, lists,
   inline code, reply colors, web/file links, code
   blocks, horizontal rule) of 7,407.  Every name checked
   by file and name against COVERAGE.md, all prior
   codex_unit_test_*census*.ml and the verdicts registry
   on the round-7 integrated base (registered 5,439,
   residual 1,968): none was mapped before, gross = net
   new = 86; the remaining 37 markdown_render_tests
   (complex/html/table tail) stay residual.  Lion
   four-way in census_pin.  Dual caliber, never mixed:
   A+B semantic pins versus D snapshot entries (golden
   format frozen, state and wording pinned, never
   auto-accepted).  Census alone does not reduce the
   residual; pins live in
   codex_unit_test_markdown_render_text_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files = [ "src/markdown_render_tests.rs" ]

let entries =
  [
    ("src/markdown_render_tests.rs", 36, "bare_url_with_tilde_keeps_complete_hyperlink", Snapshot_golden);
    ("src/markdown_render_tests.rs", 65, "table_url_with_tilde_keeps_complete_hyperlink", Pure_semantic);
    ("src/markdown_render_tests.rs", 84, "links_keep_their_columns_after_styled_fragments", Pure_semantic);
    ("src/markdown_render_tests.rs", 109, "merged_text_events_preserve_entity_decoding", Pure_semantic);
    ("src/markdown_render_tests.rs", 145, "empty", Pure_semantic);
    ("src/markdown_render_tests.rs", 150, "paragraph_single", Pure_semantic);
    ("src/markdown_render_tests.rs", 158, "paragraph_soft_break", Pure_semantic);
    ("src/markdown_render_tests.rs", 166, "paragraph_multiple", Pure_semantic);
    ("src/markdown_render_tests.rs", 174, "headings", Pure_semantic);
    ("src/markdown_render_tests.rs", 195, "blockquote_single", Pure_semantic);
    ("src/markdown_render_tests.rs", 203, "blockquote_soft_break", Pure_semantic);
    ("src/markdown_render_tests.rs", 226, "blockquote_multiple_with_break", Pure_semantic);
    ("src/markdown_render_tests.rs", 238, "blockquote_three_paragraphs_short_lines", Pure_semantic);
    ("src/markdown_render_tests.rs", 253, "blockquote_nested_two_levels", Pure_semantic);
    ("src/markdown_render_tests.rs", 266, "blockquote_with_list_items", Pure_semantic);
    ("src/markdown_render_tests.rs", 278, "blockquote_with_ordered_list", Pure_semantic);
    ("src/markdown_render_tests.rs", 300, "blockquote_list_then_nested_blockquote", Pure_semantic);
    ("src/markdown_render_tests.rs", 312, "list_item_with_inline_blockquote_on_same_line", Pure_semantic);
    ("src/markdown_render_tests.rs", 323, "blockquote_surrounded_by_blank_lines", Pure_semantic);
    ("src/markdown_render_tests.rs", 349, "blockquote_in_ordered_list_on_next_line", Pure_semantic);
    ("src/markdown_render_tests.rs", 368, "blockquote_in_unordered_list_on_next_line", Pure_semantic);
    ("src/markdown_render_tests.rs", 387, "blockquote_two_paragraphs_inside_ordered_list_has_blank_line", Pure_semantic);
    ("src/markdown_render_tests.rs", 413, "blockquote_inside_nested_list", Pure_semantic);
    ("src/markdown_render_tests.rs", 430, "list_item_text_then_blockquote", Pure_semantic);
    ("src/markdown_render_tests.rs", 447, "list_item_blockquote_then_text", Pure_semantic);
    ("src/markdown_render_tests.rs", 464, "list_item_text_blockquote_text", Pure_semantic);
    ("src/markdown_render_tests.rs", 481, "blockquote_with_heading_and_paragraph", Pure_semantic);
    ("src/markdown_render_tests.rs", 506, "blockquote_heading_inherits_heading_style", Pure_semantic);
    ("src/markdown_render_tests.rs", 525, "blockquote_with_code_block", Pure_semantic);
    ("src/markdown_render_tests.rs", 542, "blockquote_with_multiline_code_block", Pure_semantic);
    ("src/markdown_render_tests.rs", 559, "nested_blockquote_with_inline_and_fenced_code", Pure_semantic);
    ("src/markdown_render_tests.rs", 602, "list_unordered_single", Pure_semantic);
    ("src/markdown_render_tests.rs", 610, "list_unordered_multiple", Pure_semantic);
    ("src/markdown_render_tests.rs", 621, "list_ordered", Pure_semantic);
    ("src/markdown_render_tests.rs", 631, "empty_list_items_keep_their_markers", Snapshot_golden);
    ("src/markdown_render_tests.rs", 638, "list_nested", Pure_semantic);
    ("src/markdown_render_tests.rs", 649, "ordered_list_markers_use_terminal_palette_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 657, "list_ordered_custom_start", Pure_semantic);
    ("src/markdown_render_tests.rs", 667, "nested_unordered_in_ordered", Pure_semantic);
    ("src/markdown_render_tests.rs", 682, "nested_ordered_in_unordered", Pure_semantic);
    ("src/markdown_render_tests.rs", 697, "loose_list_item_multiple_paragraphs", Pure_semantic);
    ("src/markdown_render_tests.rs", 711, "tight_item_with_soft_break", Pure_semantic);
    ("src/markdown_render_tests.rs", 723, "deeply_nested_mixed_three_levels", Pure_semantic);
    ("src/markdown_render_tests.rs", 738, "loose_items_due_to_blank_line_between_items", Pure_semantic);
    ("src/markdown_render_tests.rs", 749, "mixed_tight_then_loose_in_one_list", Pure_semantic);
    ("src/markdown_render_tests.rs", 760, "ordered_item_with_indented_continuation_is_tight", Pure_semantic);
    ("src/markdown_render_tests.rs", 771, "inline_code", Pure_semantic);
    ("src/markdown_render_tests.rs", 851, "markdown_colors_avoid_the_quote_foreground", Mock_io);
    ("src/markdown_render_tests.rs", 887, "markdown_colors_distinguish_code_from_default_black_on_gray", Mock_io);
    ("src/markdown_render_tests.rs", 899, "markdown_colors_keep_inline_code_readable_on_a_matching_background", Mock_io);
    ("src/markdown_render_tests.rs", 916, "markdown_colors_keep_inline_emphasis_across_wrapping", Snapshot_golden);
    ("src/markdown_render_tests.rs", 927, "markdown_colors_in_live_replies_and_history", Mock_io);
    ("src/markdown_render_tests.rs", 983, "markdown_colors_keep_shared_styles_across_stream_ticks", Mock_io);
    ("src/markdown_render_tests.rs", 999, "markdown_colors_skip_code_blocks_and_keep_inline_cues_after_them", Mock_io);
    ("src/markdown_render_tests.rs", 1044, "inline_code_and_file_paths_follow_syntax_theme", Snapshot_golden);
    ("src/markdown_render_tests.rs", 1110, "strong", Pure_semantic);
    ("src/markdown_render_tests.rs", 1119, "emphasis", Pure_semantic);
    ("src/markdown_render_tests.rs", 1128, "strikethrough", Pure_semantic);
    ("src/markdown_render_tests.rs", 1136, "strong_emphasis", Pure_semantic);
    ("src/markdown_render_tests.rs", 1147, "link", Pure_semantic);
    ("src/markdown_render_tests.rs", 1160, "web_link_labels_use_link_style_and_preserve_inline_formatting", Pure_semantic);
    ("src/markdown_render_tests.rs", 1188, "web_link_labels_keep_link_style_in_wrapped_prose_and_tables", Pure_semantic);
    ("src/markdown_render_tests.rs", 1218, "web_link_labels_have_a_visible_underline_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 1226, "file_link_preserves_label_and_decodes_fallback_destination", Pure_semantic);
    ("src/markdown_render_tests.rs", 1244, "file_link_keeps_descriptive_label_and_target", Pure_semantic);
    ("src/markdown_render_tests.rs", 1279, "file_link_preserves_tilde_and_absolute_destinations", Snapshot_golden);
    ("src/markdown_render_tests.rs", 1293, "file_link_preserves_path_labels_and_formats_destinations", Snapshot_golden);
    ("src/markdown_render_tests.rs", 1348, "file_link_decodes_percent_encoded_bare_path_destination", Pure_semantic);
    ("src/markdown_render_tests.rs", 1366, "file_link_preserves_labels_with_invalid_percent_encoding", Snapshot_golden);
    ("src/markdown_render_tests.rs", 1375, "file_link_preserves_directory_labels_and_destinations", Snapshot_golden);
    ("src/markdown_render_tests.rs", 1384, "file_link_keeps_unrelated_relative_label_with_matching_suffix", Pure_semantic);
    ("src/markdown_render_tests.rs", 1398, "file_link_preserves_the_label_and_formats_the_target_location", Pure_semantic);
    ("src/markdown_render_tests.rs", 1424, "file_link_keeps_absolute_paths_outside_cwd", Pure_semantic);
    ("src/markdown_render_tests.rs", 1442, "file_links_preserve_foreign_windows_paths_and_anchors_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 1468, "multiline_file_link_label_after_styled_prefix_does_not_panic", Pure_semantic);
    ("src/markdown_render_tests.rs", 1491, "url_link_shows_destination", Pure_semantic);
    ("src/markdown_render_tests.rs", 1504, "markdown_render_file_link_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 1517, "unordered_list_local_file_link_stays_inline_with_following_text", Pure_semantic);
    ("src/markdown_render_tests.rs", 1544, "unordered_list_local_file_link_soft_break_before_colon_stays_inline", Pure_semantic);
    ("src/markdown_render_tests.rs", 1567, "consecutive_unordered_list_local_file_links_do_not_detach_paths", Pure_semantic);
    ("src/markdown_render_tests.rs", 1594, "code_block_known_lang_has_syntax_colors", Pure_semantic);
    ("src/markdown_render_tests.rs", 1627, "code_block_unknown_lang_plain", Pure_semantic);
    ("src/markdown_render_tests.rs", 1659, "code_block_no_lang_plain", Pure_semantic);
    ("src/markdown_render_tests.rs", 1680, "code_block_multiple_lines_root", Pure_semantic);
    ("src/markdown_render_tests.rs", 1691, "code_block_indented", Pure_semantic);
    ("src/markdown_render_tests.rs", 1703, "horizontal_rule_renders_em_dashes", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 86
  && count Pure_semantic = 68
  && count Mock_io = 6
  && count Render_frame = 0
  && count Snapshot_golden = 12
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
