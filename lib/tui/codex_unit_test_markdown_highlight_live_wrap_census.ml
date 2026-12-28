(* Unit-test surface, tui support round 7 line E census
   (2026-12-27).  Widgets/markdown/text remaining
   cluster: markdown_render core 35 (wrap/list/quote/
   code/table metrics/shrink/spillover/link annotation)
   + render highlight 44 (guards/style conversion/
   syntax lookup/theme registry/diff scopes) +
   live_wrap 6 = 85 of 7,407.  Every name checked
   against COVERAGE.md, all prior
   codex_unit_test_*census*.ml and the verdicts
   registry on the round-6 integrated base
   (registered 4,922, residual 2,485): none was mapped
   before, gross = net new = 85; round-3/5 E and
   round-6 E clusters avoided (occurrence
   transcriptions were never census-registered).
   Lion four-way in census_pin.  Dual caliber, never
   mixed: A+B semantic pins versus D snapshot entries
   (golden format frozen, state and wording pinned,
   never auto-accepted).  Census alone does not reduce
   the residual; pins live in
   codex_unit_test_markdown_highlight_live_wrap_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files = ["src/markdown_render.rs"; "src/render/highlight.rs"; "src/live_wrap.rs"]

let entries =
  [
    ("src/markdown_render.rs", 3080, "wraps_plain_text_when_width_provided", Pure_semantic);
    ("src/markdown_render.rs", 3095, "wraps_list_items_preserving_indent", Pure_semantic);
    ("src/markdown_render.rs", 3106, "wraps_nested_lists", Pure_semantic);
    ("src/markdown_render.rs", 3125, "wraps_ordered_lists", Pure_semantic);
    ("src/markdown_render.rs", 3141, "wraps_blockquotes", Pure_semantic);
    ("src/markdown_render.rs", 3167, "wraps_blockquotes_inside_lists", Pure_semantic);
    ("src/markdown_render.rs", 3182, "wraps_list_items_containing_blockquotes", Pure_semantic);
    ("src/markdown_render.rs", 3197, "does_not_wrap_code_blocks", Pure_semantic);
    ("src/markdown_render.rs", 3208, "does_not_split_long_url_like_token_without_scheme", Pure_semantic);
    ("src/markdown_render.rs", 3222, "fenced_code_info_string_with_metadata_highlights", Mock_io);
    ("src/markdown_render.rs", 3248, "crlf_code_block_no_extra_blank_lines", Pure_semantic);
    ("src/markdown_render.rs", 3263, "wrap_cell_preserves_hard_break_lines", Pure_semantic);
    ("src/markdown_render.rs", 3294, "blank_table_continuations_do_not_repeat_the_first_cell", Snapshot_golden);
    ("src/markdown_render.rs", 3338, "column_classification_narrative_by_word_count", Pure_semantic);
    ("src/markdown_render.rs", 3352, "column_classification_token_heavy_by_url_like_tokens", Pure_semantic);
    ("src/markdown_render.rs", 3363, "column_classification_token_heavy_for_local_path_lists", Pure_semantic);
    ("src/markdown_render.rs", 3378, "column_classification_compact_all_short", Pure_semantic);
    ("src/markdown_render.rs", 3391, "preferred_floor_narrative_retains_readable_width", Pure_semantic);
    ("src/markdown_render.rs", 3410, "preferred_floor_token_heavy_retains_readable_width", Pure_semantic);
    ("src/markdown_render.rs", 3421, "preferred_floor_compact_uses_body_token", Pure_semantic);
    ("src/markdown_render.rs", 3444, "bulk_column_shrink_matches_one_cell_at_a_time", Pure_semantic);
    ("src/markdown_render.rs", 3519, "column_widths_bulk_shrink_large_token_heavy_column", Pure_semantic);
    ("src/markdown_render.rs", 3544, "spillover_detects_single_cell_row", Pure_semantic);
    ("src/markdown_render.rs", 3553, "spillover_keeps_single_cell_row_with_table_pipe_syntax", Pure_semantic);
    ("src/markdown_render.rs", 3562, "spillover_detects_html_content", Pure_semantic);
    ("src/markdown_render.rs", 3576, "spillover_detects_label_followed_by_html", Pure_semantic);
    ("src/markdown_render.rs", 3590, "spillover_detects_trailing_html_label", Pure_semantic);
    ("src/markdown_render.rs", 3600, "spillover_keeps_normal_multi_cell_row", Pure_semantic);
    ("src/markdown_render.rs", 3610, "spillover_keeps_label_when_next_is_not_html", Pure_semantic);
    ("src/markdown_render.rs", 3624, "annotates_explicit_web_link_label_and_visible_destination", Mock_io);
    ("src/markdown_render.rs", 3644, "wrapped_table_url_fragments_keep_complete_web_destination", Mock_io);
    ("src/markdown_render.rs", 3669, "table_widths_count_halfwidth_sound_marks", Pure_semantic);
    ("src/markdown_render.rs", 3676, "key_value_table_keeps_web_annotations", Mock_io);
    ("src/markdown_render.rs", 3696, "does_not_annotate_code_or_non_web_markdown_links", Mock_io);
    ("src/markdown_render.rs", 3708, "pipe_table_fallback_keeps_web_annotations", Mock_io);
    ("src/render/highlight.rs", 818, "active_theme_and_revision_are_isolated_between_test_threads", Mock_io);
    ("src/render/highlight.rs", 941, "highlight_rust_has_keyword_style", Pure_semantic);
    ("src/render/highlight.rs", 957, "highlight_unknown_lang_falls_back", Pure_semantic);
    ("src/render/highlight.rs", 974, "fallback_trailing_newline_no_phantom_line", Pure_semantic);
    ("src/render/highlight.rs", 989, "highlight_empty_string", Pure_semantic);
    ("src/render/highlight.rs", 996, "highlight_bash_preserves_content", Pure_semantic);
    ("src/render/highlight.rs", 1010, "highlight_bash_preserves_plain_lines_for_long_tokens", Pure_semantic);
    ("src/render/highlight.rs", 1021, "highlight_crlf_strips_carriage_return", Pure_semantic);
    ("src/render/highlight.rs", 1039, "style_conversion_correctness", Pure_semantic);
    ("src/render/highlight.rs", 1069, "convert_style_suppresses_underline", Pure_semantic);
    ("src/render/highlight.rs", 1098, "style_conversion_uses_ansi_named_color_when_alpha_is_zero_low_index", Pure_semantic);
    ("src/render/highlight.rs", 1119, "style_conversion_uses_indexed_color_when_alpha_is_zero_high_index", Pure_semantic);
    ("src/render/highlight.rs", 1143, "style_conversion_uses_terminal_default_when_alpha_is_one", Pure_semantic);
    ("src/render/highlight.rs", 1164, "style_conversion_unexpected_alpha_falls_back_to_rgb", Pure_semantic);
    ("src/render/highlight.rs", 1188, "ansi_palette_color_maps_ansi_white_to_gray", Pure_semantic);
    ("src/render/highlight.rs", 1193, "ansi_family_themes_use_terminal_palette_colors_not_rgb", Mock_io);
    ("src/render/highlight.rs", 1224, "ansi_family_foreground_palette_snapshot", Snapshot_golden);
    ("src/render/highlight.rs", 1237, "highlight_multiline_python", Pure_semantic);
    ("src/render/highlight.rs", 1245, "highlight_code_to_styled_spans_returns_none_for_unknown", Pure_semantic);
    ("src/render/highlight.rs", 1250, "highlight_code_prefix_preserves_multiline_styles", Pure_semantic);
    ("src/render/highlight.rs", 1258, "highlight_markdown_preserves_content", Pure_semantic);
    ("src/render/highlight.rs", 1269, "highlight_large_input_falls_back", Pure_semantic);
    ("src/render/highlight.rs", 1278, "long_single_line_bash_skips_highlighting_and_preserves_text", Pure_semantic);
    ("src/render/highlight.rs", 1290, "highlight_many_lines_falls_back", Pure_semantic);
    ("src/render/highlight.rs", 1299, "highlight_many_lines_no_trailing_newline_falls_back", Pure_semantic);
    ("src/render/highlight.rs", 1314, "find_syntax_resolves_languages_and_aliases", Pure_semantic);
    ("src/render/highlight.rs", 1380, "diff_scope_backgrounds_prefer_markup_scope_then_diff_fallback", Pure_semantic);
    ("src/render/highlight.rs", 1400, "diff_scope_backgrounds_return_none_when_no_background_scope_matches", Pure_semantic);
    ("src/render/highlight.rs", 1417, "foreground_style_for_scopes_reads_matching_theme_scope", Pure_semantic);
    ("src/render/highlight.rs", 1434, "foreground_style_for_scopes_uses_first_scope_with_foreground", Pure_semantic);
    ("src/render/highlight.rs", 1451, "bundled_theme_can_provide_diff_scope_backgrounds", Mock_io);
    ("src/render/highlight.rs", 1462, "custom_tmtheme_diff_scope_backgrounds_are_resolved", Mock_io);
    ("src/render/highlight.rs", 1487, "parse_theme_name_covers_all_variants", Pure_semantic);
    ("src/render/highlight.rs", 1547, "parse_theme_name_returns_none_for_unknown", Pure_semantic);
    ("src/render/highlight.rs", 1553, "load_custom_theme_from_tmtheme_file", Mock_io);
    ("src/render/highlight.rs", 1563, "load_custom_theme_returns_none_for_missing", Mock_io);
    ("src/render/highlight.rs", 1569, "validate_theme_name_none_for_bundled", Pure_semantic);
    ("src/render/highlight.rs", 1576, "validate_theme_name_none_when_no_override", Pure_semantic);
    ("src/render/highlight.rs", 1581, "validate_theme_name_warns_for_missing_custom", Mock_io);
    ("src/render/highlight.rs", 1593, "validate_theme_name_none_when_custom_file_is_valid", Mock_io);
    ("src/render/highlight.rs", 1605, "validate_theme_name_warns_when_custom_file_is_invalid", Mock_io);
    ("src/render/highlight.rs", 1624, "list_available_themes_excludes_invalid_custom_files", Mock_io);
    ("src/render/highlight.rs", 1648, "list_available_themes_returns_stable_sorted_order", Mock_io);
    ("src/render/highlight.rs", 1672, "parse_theme_name_is_exhaustive", Pure_semantic);
    ("src/live_wrap.rs", 201, "rows_do_not_exceed_width_ascii", Pure_semantic);
    ("src/live_wrap.rs", 221, "rows_do_not_exceed_width_emoji_cjk", Pure_semantic);
    ("src/live_wrap.rs", 239, "halfwidth_sound_marks_stay_with_their_grapheme_when_wrapping", Pure_semantic);
    ("src/live_wrap.rs", 255, "fragmentation_invariance_long_token", Pure_semantic);
    ("src/live_wrap.rs", 272, "newline_splits_rows", Pure_semantic);
    ("src/live_wrap.rs", 283, "rewrap_on_width_change", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 66
  && count Mock_io = 17
  && count Render_frame = 0
  && count Snapshot_golden = 2
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
