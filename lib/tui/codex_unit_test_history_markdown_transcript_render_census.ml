(* Unit-test surface, tui support round 9 line D census
   (2026-12-27).  History-cell/transcript/markdown/diff
   rendering remainder cluster on the round-8 integrated
   base (registered 5,945, residual 1,462 of 7,407):
   markdown_render_tests 37 + insert_history 33 +
   thread_transcript/other_items 3 + transcript_view 12
   = 85 gross, all net new, checked name by name
   against every prior unit-test census, checks module,
   the verdicts registry and COVERAGE.md; blocked 0.
   Lion four-way: A pure semantic 39, B mock IO 30
   (vt100 terminal/palette/config harness mocked,
   assertions pinned), D snapshot golden 16 (format
   frozen, state/wording pinned, never auto-accepted),
   C platform blocked 0 (skip count visible: 0).
   Dual caliber, never mixed: A+B semantic pins 69
   versus D snapshot entries 16; 69 + 16 = 85 net.
   Pin/live dual count: 85 executable pins, live-wired
   0, wiring debt 85 (live terminal/markdown/transcript
   loops do not yet delegate to the new state module;
   registered, not fake-wired).  Registered 5,945 ->
   6,030, residual 1,462 -> 1,377 standalone; parallel
   round-9 lines must not sum standalone figures.
   Census alone does not reduce the residual; executable
   pins live in
   codex_unit_test_history_markdown_transcript_render_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/markdown_render_tests.rs";
    "src/insert_history.rs";
    "src/thread_transcript/other_items_tests.rs";
    "src/transcript_view_tests.rs" ]

let entries =
  [
    ("src/markdown_render_tests.rs", 1766, "code_block_inside_unordered_list_item_is_indented", Pure_semantic);
    ("src/markdown_render_tests.rs", 1783, "code_block_multiple_lines_inside_unordered_list", Pure_semantic);
    ("src/markdown_render_tests.rs", 2096, "code_block_preserves_trailing_blank_lines", Pure_semantic);
    ("src/markdown_render_tests.rs", 1720, "code_block_with_inner_triple_backticks_outer_four", Pure_semantic);
    ("src/markdown_render_tests.rs", 2317, "escaped_pipes_render_in_table_cells", Pure_semantic);
    ("src/markdown_render_tests.rs", 2007, "html_block_is_verbatim_multiline", Pure_semantic);
    ("src/markdown_render_tests.rs", 2030, "html_continuation_paragraph_in_unordered_item_indented", Pure_semantic);
    ("src/markdown_render_tests.rs", 2019, "html_in_tight_ordered_item_soft_breaks_with_space", Pure_semantic);
    ("src/markdown_render_tests.rs", 1999, "html_inline_is_verbatim", Pure_semantic);
    ("src/markdown_render_tests.rs", 1800, "list_item_after_code_block_keeps_blank_separator", Pure_semantic);
    ("src/markdown_render_tests.rs", 1834, "list_item_after_simple_item_stays_compact", Pure_semantic);
    ("src/markdown_render_tests.rs", 1884, "markdown_render_complex_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 1877, "mixed_url_markdown_wraps_prose_without_splitting_words_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 1841, "multiline_finding_items_are_separated_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 2408, "narrow_header_only_table_preserves_link_columns_and_escaped_pipes", Mock_io);
    ("src/markdown_render_tests.rs", 2379, "narrow_header_only_table_retains_local_file_target", Mock_io);
    ("src/markdown_render_tests.rs", 2428, "narrow_table_record_labels_keep_local_file_targets", Mock_io);
    ("src/markdown_render_tests.rs", 1981, "nested_five_levels_mixed_lists", Pure_semantic);
    ("src/markdown_render_tests.rs", 2080, "nested_item_continuation_paragraph_is_indented", Pure_semantic);
    ("src/markdown_render_tests.rs", 2068, "ordered_item_continuation_paragraph_is_indented", Pure_semantic);
    ("src/markdown_render_tests.rs", 1955, "ordered_item_with_code_block_and_nested_bullet", Pure_semantic);
    ("src/markdown_render_tests.rs", 1815, "outer_list_item_after_nested_code_block_keeps_blank_separator", Pure_semantic);
    ("src/markdown_render_tests.rs", 2454, "posix_file_uri_keeps_literal_backslash_in_preview_target", Mock_io);
    ("src/markdown_render_tests.rs", 2162, "table_alignment_respects_markers", Pure_semantic);
    ("src/markdown_render_tests.rs", 2330, "table_falls_back_to_key_value_records_if_grid_cannot_fit", Pure_semantic);
    ("src/markdown_render_tests.rs", 2303, "table_inside_blockquote_has_quote_prefix", Pure_semantic);
    ("src/markdown_render_tests.rs", 2259, "table_keeps_grid_when_only_one_compact_record_fragments_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 2353, "table_key_value_fallback_preserves_rich_values_and_themed_labels", Pure_semantic);
    ("src/markdown_render_tests.rs", 2130, "table_renders_app_style_rows_with_themed_bold_header", Pure_semantic);
    ("src/markdown_render_tests.rs", 2285, "table_renders_halfwidth_sound_marks_at_constrained_width_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 2272, "table_renders_key_value_records_when_compact_fragmentation_is_systemic_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 2244, "table_renders_records_when_multiple_prose_columns_are_starved_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 2231, "table_renders_stacked_key_value_records_when_path_column_becomes_too_narrow_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 2176, "table_separates_logical_rows_after_wrapped_content", Pure_semantic);
    ("src/markdown_render_tests.rs", 2215, "table_wraps_file_paths_before_collapsing_narrative_columns_snapshot", Snapshot_golden);
    ("src/markdown_render_tests.rs", 2043, "unordered_item_continuation_paragraph_is_indented", Pure_semantic);
    ("src/markdown_render_tests.rs", 1861, "wrapped_list_item_is_separated_from_next_sibling", Pure_semantic);
    ("src/insert_history.rs", 754, "capped_history_keeps_a_fitting_hyphenated_url_intact", Pure_semantic);
    ("src/insert_history.rs", 661, "capped_history_measures_ambiguous_cells_before_splitting", Pure_semantic);
    ("src/insert_history.rs", 682, "capped_history_preserves_style_and_links_across_wide_rows", Pure_semantic);
    ("src/insert_history.rs", 772, "capped_history_writes_full_targets_on_every_styled_url_fragment", Pure_semantic);
    ("src/insert_history.rs", 822, "long_history_batches_newlines_and_restores_the_cursor", Mock_io);
    ("src/insert_history.rs", 915, "markdown_link_label_survives_history_wrapping", Mock_io);
    ("src/insert_history.rs", 541, "measured_history_preserves_word_boundaries", Pure_semantic);
    ("src/insert_history.rs", 562, "measured_prompt_rewrap_keeps_the_gutter_and_right_margin", Pure_semantic);
    ("src/insert_history.rs", 608, "mirrored_wide_symbol_reserves_the_painted_history_rows", Pure_semantic);
    ("src/insert_history.rs", 634, "native_history_keeps_words_intact_at_the_terminal_width", Pure_semantic);
    ("src/insert_history.rs", 713, "native_history_respects_width_cap_on_a_wider_terminal", Pure_semantic);
    ("src/insert_history.rs", 1402, "rtl_transcript_stream_matches_finalized_scrollback", Mock_io);
    ("src/insert_history.rs", 1359, "vt100_async_reply_keeps_inline_code_color_with_known_or_missing_palette", Mock_io);
    ("src/insert_history.rs", 965, "vt100_blockquote_line_emits_green_fg", Mock_io);
    ("src/insert_history.rs", 1000, "vt100_blockquote_wrap_preserves_color_on_all_wrapped_lines", Mock_io);
    ("src/insert_history.rs", 1066, "vt100_colored_prefix_then_plain_text_resets_color", Mock_io);
    ("src/insert_history.rs", 1124, "vt100_deep_nested_mixed_list_third_level_marker_is_colored", Mock_io);
    ("src/insert_history.rs", 1801, "vt100_long_unwrapped_url_preserves_adjacent_history", Mock_io);
    ("src/insert_history.rs", 1591, "vt100_prefixed_mixed_url_line_preserves_prefix_on_wrapped_rows", Mock_io);
    ("src/insert_history.rs", 1561, "vt100_prefixed_mixed_url_line_wraps_suffix_words_together", Mock_io);
    ("src/insert_history.rs", 1624, "vt100_prefixed_non_url_line_preserves_prefix_on_wrapped_rows", Mock_io);
    ("src/insert_history.rs", 1181, "vt100_prefixed_url_keeps_prefix_and_url_on_same_row", Mock_io);
    ("src/insert_history.rs", 1207, "vt100_prefixed_url_like_without_scheme_keeps_prefix_and_token_on_same_row", Mock_io);
    ("src/insert_history.rs", 1282, "vt100_preserves_bold_at_the_start_of_a_typed_prompt", Mock_io);
    ("src/insert_history.rs", 1315, "vt100_prompt_keeps_text_element_accent_with_known_or_missing_palette", Mock_io);
    ("src/insert_history.rs", 1235, "vt100_spoken_prompt_keeps_its_marker_color_without_a_terminal_palette", Mock_io);
    ("src/insert_history.rs", 1656, "vt100_terminal_wrap_policy_does_not_pre_wrap_long_paragraph", Mock_io);
    ("src/insert_history.rs", 1761, "vt100_unwrapped_url_like_clears_continuation_rows", Mock_io);
    ("src/insert_history.rs", 1470, "vt100_user_message_url_wrap_preserves_gutter_and_background", Mock_io);
    ("src/insert_history.rs", 1682, "vt100_zellij_raw_insert_keeps_soft_wrapped_tail_above_viewport", Mock_io);
    ("src/insert_history.rs", 1722, "vt100_zellij_raw_replay_keeps_overflowing_soft_wrapped_tail_above_viewport", Mock_io);
    ("src/insert_history.rs", 852, "writes_bold_then_regular_spans", Pure_semantic);
    ("src/insert_history.rs", 880, "writes_semantic_web_link_without_emitting_untrusted_controls", Pure_semantic);
    ("src/thread_transcript/other_items_tests.rs", 23, "completed_patch_restores_rich_diff_and_styles", Pure_semantic);
    ("src/thread_transcript/other_items_tests.rs", 103, "tool_and_notice_projection_uses_normal_transcript_presentation", Snapshot_golden);
    ("src/thread_transcript/other_items_tests.rs", 67, "unfinished_and_rejected_patches_keep_their_outcome", Snapshot_golden);
    ("src/transcript_view_tests.rs", 1189, "zero_sized_viewport_is_safe_and_empty_history_accepts_navigation", Pure_semantic);
    ("src/transcript_view_tests.rs", 1661, "tool_disclosure_hides_output", Snapshot_golden);
    ("src/transcript_view_tests.rs", 385, "terminal_output_disclosure_counts_only_revealable_lines", Snapshot_golden);
    ("src/transcript_view_tests.rs", 126, "consecutive_user_prompts_share_one_background_block", Snapshot_golden);
    ("src/transcript_view_tests.rs", 474, "hidden_initial_entries_do_not_add_a_separator_but_visible_entries_do", Snapshot_golden);
    ("src/transcript_view_tests.rs", 925, "single_row_scrolling_crosses_an_entry_separator_in_both_directions", Pure_semantic);
    ("src/transcript_view_tests.rs", 235, "page_keys_follow_pager_scroll_bindings", Mock_io);
    ("src/transcript_view_tests.rs", 78, "document_scroll_indicators_use_visible_rows_without_laying_out_the_tail", Mock_io);
    ("src/transcript_view_tests.rs", 1520, "history_prefetch_counts_rows_in_preceding_entries", Pure_semantic);
    ("src/transcript_view_tests.rs", 1695, "collapsing_tool_group_refills_viewport", Mock_io);
    ("src/transcript_view_tests.rs", 2032, "tool_groups_expand_independently_inside_a_completed_turn", Mock_io);
    ("src/transcript_view_tests.rs", 1541, "user_prompt_has_a_background_without_a_terminal_palette", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 39
  && count Mock_io = 30
  && count Render_frame = 0
  && count Snapshot_golden = 16
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
