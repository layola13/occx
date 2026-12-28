(* Unit-test surface, tui support round F census
   (protocol line supporting tui, 2026-12-27).
   Top-level text cluster, net-new only: wrapping 37
   (47 upstream minus 10 counted in the first unit-test
   pass) + mention_codec 21 (0 counted before) +
   table_detect 18 (30 minus 12 counted in the first
   pass; header-valid is the twelfth) + text_formatting
   18 (0 counted before) = 94 of the 7,407 denominator.
   Lion four-way: Pure_semantic = A for all 94 (pure
   wrap/codec/fence/format functions; the windows-path
   center-truncate case is a data branch on the host
   separator, the Linux arm runs), Mock_io = B 0,
   Snapshot_golden = D 0 (no frame/golden entries in
   this cluster, D caliber stays frozen separately),
   Platform_blocked = C 0 (nothing skip-counted).
   Census alone does not reduce the residual; executable
   pins live in
   codex_unit_test_top_level_text_checks.  Dual caliber:
   A+B semantic pins 94 and D snapshot entries 0 are
   reported separately, never mixed. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/wrapping.rs"; "src/mention_codec.rs";
    "src/table_detect.rs"; "src/text_formatting.rs" ]

let entries =
  [
    ("wrapping.rs", 1525, "narrow_wrap_ranges_preserve_compound_graphemes", Pure_semantic);
    ("wrapping.rs", 1556, "simple_styled_wrap_preserves_styles", Pure_semantic);
    ("wrapping.rs", 1588, "empty_initial_indent_subsequent_spaces", Pure_semantic);
    ("wrapping.rs", 1666, "styled_split_within_span_preserves_style", Pure_semantic);
    ("wrapping.rs", 1680, "wrap_lines_applies_initial_indent_only_once", Pure_semantic);
    ("wrapping.rs", 1698, "wrap_lines_without_indents_is_concat_of_single_wraps", Pure_semantic);
    ("wrapping.rs", 1706, "wrap_lines_accepts_borrowed_iterators", Pure_semantic);
    ("wrapping.rs", 1714, "wrap_lines_accepts_str_slices", Pure_semantic);
    ("wrapping.rs", 1722, "line_height_counts_double_width_emoji", Pure_semantic);
    ("wrapping.rs", 1730, "word_wrap_does_not_split_words_simple_english", Pure_semantic);
    ("wrapping.rs", 1749, "ascii_space_separator_with_no_hyphenation_keeps_url_intact", Pure_semantic);
    ("wrapping.rs", 1768, "text_contains_url_like_matches_expected_tokens", Pure_semantic);
    ("wrapping.rs", 1788, "text_contains_url_like_rejects_non_urls", Pure_semantic);
    ("wrapping.rs", 1806, "line_contains_url_like_checks_across_spans", Pure_semantic);
    ("wrapping.rs", 1817, "line_has_mixed_url_and_non_url_tokens_detects_prose_plus_url", Pure_semantic);
    ("wrapping.rs", 1823, "line_has_mixed_url_and_non_url_tokens_ignores_pipe_prefix", Pure_semantic);
    ("wrapping.rs", 1829, "line_has_mixed_url_and_non_url_tokens_ignores_ordered_list_marker", Pure_semantic);
    ("wrapping.rs", 1835, "text_contains_url_like_accepts_custom_scheme_with_separator", Pure_semantic);
    ("wrapping.rs", 1840, "text_contains_url_like_rejects_invalid_ports", Pure_semantic);
    ("wrapping.rs", 1846, "adaptive_wrap_line_keeps_long_url_like_token_intact", Pure_semantic);
    ("wrapping.rs", 1857, "adaptive_wrap_line_preserves_default_behavior_for_non_url_tokens", Pure_semantic);
    ("wrapping.rs", 1867, "adaptive_wrap_line_mixed_line_keeps_regular_words_intact", Pure_semantic);
    ("wrapping.rs", 1881, "adaptive_wrap_line_keeps_url_split_across_styled_spans_intact", Pure_semantic);
    ("wrapping.rs", 1901, "adaptive_wrap_line_mixed_line_wraps_long_non_url_token", Pure_semantic);
    ("wrapping.rs", 1919, "adaptive_wrap_line_mixed_line_counts_leading_spaces_before_first_word", Pure_semantic);
    ("wrapping.rs", 1934, "adaptive_wrap_line_mixed_line_resplits_long_token_for_continuation_width", Pure_semantic);
    ("wrapping.rs", 1953, "adaptive_wrap_line_mixed_url_counts_halfwidth_sound_marks", Pure_semantic);
    ("wrapping.rs", 1962, "adaptive_wrap_line_mixed_url_makes_progress_for_an_indivisible_grapheme", Pure_semantic);
    ("wrapping.rs", 1971, "map_owned_wrapped_line_to_range_recovers_on_non_prefix_mismatch", Pure_semantic);
    ("wrapping.rs", 1979, "borrowed_slice_range_rejects_slices_outside_source_text", Pure_semantic);
    ("wrapping.rs", 1990, "map_owned_wrapped_line_to_range_indent_coincides_with_source", Pure_semantic);
    ("wrapping.rs", 2008, "wrap_ranges_indent_prefix_coincides_with_source_char", Pure_semantic);
    ("wrapping.rs", 2034, "wrap_ranges_count_halfwidth_sound_marks_without_changing_byte_offsets", Pure_semantic);
    ("wrapping.rs", 2081, "wrap_ranges_preserve_crlf_source_boundaries_without_splitting_graphemes", Pure_semantic);
    ("wrapping.rs", 2112, "map_owned_wrapped_line_to_range_repro_overconsumes_repeated_prefix_patterns", Pure_semantic);
    ("wrapping.rs", 2138, "wrap_ranges_recovers_with_non_space_indents", Pure_semantic);
    ("wrapping.rs", 2179, "wrap_ranges_trim_handles_owned_lines_with_penalty_char", Pure_semantic);
    ("mention_codec.rs", 734, "parse_linked_mentions_preserves_byte_offsets_and_trims_paths", Pure_semantic);
    ("mention_codec.rs", 751, "parse_linked_mentions_rejects_malformed_links", Pure_semantic);
    ("mention_codec.rs", 773, "decode_history_mentions_restores_visible_tokens", Pure_semantic);
    ("mention_codec.rs", 802, "decode_history_mentions_restores_plugin_links_with_at_sigil", Pure_semantic);
    ("mention_codec.rs", 826, "decode_history_mentions_without_at_mentions_uses_legacy_plugin_fallback", Pure_semantic);
    ("mention_codec.rs", 850, "cloud_history_keeps_selected_range_next_to_text", Pure_semantic);
    ("mention_codec.rs", 880, "recalled_question_links_stay_literal_and_do_not_take_the_answers_binding", Pure_semantic);
    ("mention_codec.rs", 901, "saved_account_links_in_code_remain_literal", Pure_semantic);
    ("mention_codec.rs", 923, "plugin_labels_matching_environment_variables_survive_saved_history", Pure_semantic);
    ("mention_codec.rs", 949, "decode_history_mentions_without_at_mentions_ignores_at_non_plugin_paths", Pure_semantic);
    ("mention_codec.rs", 960, "decode_history_mentions_restores_at_sigil_for_tool_paths", Pure_semantic);
    ("mention_codec.rs", 978, "encode_history_mentions_links_bound_mentions_in_order", Pure_semantic);
    ("mention_codec.rs", 1007, "encode_history_mentions_links_dollar_mentions_after_punctuation", Pure_semantic);
    ("mention_codec.rs", 1020, "encode_history_mentions_links_dollar_mentions_with_path_like_suffixes", Pure_semantic);
    ("mention_codec.rs", 1042, "encode_history_mentions_preserves_at_sigils", Pure_semantic);
    ("mention_codec.rs", 1066, "encode_history_mentions_links_both_sigils_for_same_name", Pure_semantic);
    ("mention_codec.rs", 1090, "encode_history_mentions_does_not_let_at_token_steal_later_tool_binding", Pure_semantic);
    ("mention_codec.rs", 1104, "encode_history_mentions_links_at_mentions_after_unicode_whitespace", Pure_semantic);
    ("mention_codec.rs", 1119, "encode_history_mentions_links_sentence_ending_at_mentions", Pure_semantic);
    ("mention_codec.rs", 1133, "encode_history_mentions_links_parenthesized_at_mentions", Pure_semantic);
    ("mention_codec.rs", 1147, "encode_history_mentions_skips_embedded_at_substrings", Pure_semantic);
    ("table_detect.rs", 292, "parse_table_segments_without_pipe_returns_none", Pure_semantic);
    ("table_detect.rs", 297, "parse_table_segments_empty_returns_none", Pure_semantic);
    ("table_detect.rs", 357, "fence_tracker_outside_by_default", Pure_semantic);
    ("table_detect.rs", 363, "fence_tracker_opens_and_closes_backtick_fence", Pure_semantic);
    ("table_detect.rs", 376, "fence_tracker_opens_and_closes_tilde_fence", Pure_semantic);
    ("table_detect.rs", 385, "fence_tracker_markdown_fence", Pure_semantic);
    ("table_detect.rs", 396, "fence_tracker_markdown_case_insensitive", Pure_semantic);
    ("table_detect.rs", 405, "fence_tracker_nested_shorter_marker_does_not_close", Pure_semantic);
    ("table_detect.rs", 418, "fence_tracker_mismatched_char_does_not_close", Pure_semantic);
    ("table_detect.rs", 430, "fence_tracker_indented_4_spaces_ignored", Pure_semantic);
    ("table_detect.rs", 437, "fence_tracker_blockquote_prefix_stripped", Pure_semantic);
    ("table_detect.rs", 448, "fence_tracker_close_with_trailing_content_does_not_close", Pure_semantic);
    ("table_detect.rs", 464, "parse_fence_marker_backtick", Pure_semantic);
    ("table_detect.rs", 470, "parse_fence_marker_tilde", Pure_semantic);
    ("table_detect.rs", 475, "parse_fence_marker_too_short", Pure_semantic);
    ("table_detect.rs", 481, "parse_fence_marker_not_fence", Pure_semantic);
    ("table_detect.rs", 487, "is_markdown_fence_info_basic", Pure_semantic);
    ("table_detect.rs", 496, "strip_blockquote_prefix_basic", Pure_semantic);
    ("text_formatting.rs", 350, "truncate_text_respects_the_grapheme_limit_and_leaves_room_for_ellipsis", Pure_semantic);
    ("text_formatting.rs", 367, "test_truncate_emoji", Pure_semantic);
    ("text_formatting.rs", 377, "test_truncate_unicode_combining_characters", Pure_semantic);
    ("text_formatting.rs", 384, "test_truncate_very_long_text", Pure_semantic);
    ("text_formatting.rs", 392, "test_format_json_compact_simple_object", Pure_semantic);
    ("text_formatting.rs", 399, "test_format_json_compact_nested_object", Pure_semantic);
    ("text_formatting.rs", 409, "test_center_truncate_doesnt_truncate_short_path", Pure_semantic);
    ("text_formatting.rs", 418, "test_center_truncate_truncates_long_path", Pure_semantic);
    ("text_formatting.rs", 430, "test_center_truncate_truncates_long_windows_path", Pure_semantic);
    ("text_formatting.rs", 443, "test_center_truncate_handles_long_segment", Pure_semantic);
    ("text_formatting.rs", 452, "test_format_json_compact_array", Pure_semantic);
    ("text_formatting.rs", 459, "test_format_json_compact_already_compact", Pure_semantic);
    ("text_formatting.rs", 466, "test_format_json_compact_with_whitespace", Pure_semantic);
    ("text_formatting.rs", 484, "test_format_json_compact_invalid_json", Pure_semantic);
    ("text_formatting.rs", 491, "test_format_json_compact_empty_object", Pure_semantic);
    ("text_formatting.rs", 498, "test_format_json_compact_empty_array", Pure_semantic);
    ("text_formatting.rs", 505, "test_format_json_compact_primitive_values", Pure_semantic);
    ("text_formatting.rs", 514, "test_proper_join", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 94
  && count Pure_semantic = 94
  && count Mock_io = 0
  && count Render_frame = 0
  && count Snapshot_golden = 0
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
