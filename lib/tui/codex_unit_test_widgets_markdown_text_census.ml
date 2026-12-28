(* Unit-test surface, tui support round 3 E census
   (sandbox line supporting tui, 2026-12-27).
   Widgets/markdown/text cluster: markdown 18 +
   markdown_stream 24 + status_indicator_widget 12 +
   effects 2 + timer 2 + transcript text 23 +
   text_tabs 5 = 86 of the 7,407 denominator.
   Every name checked against all prior
   codex_unit_test_*census*.ml, the verdicts registry
   and COVERAGE.md first: 0 already registered, gross
   = net new 86 (earlier scenario transcriptions in
   checks modules were never census-registered and do
   not count, per the round 1/2 convention).
   Lion four-way: Pure_semantic = A (63), Mock_io = B
   (9, stream/theme/frame-requester harness mocked,
   assertions pinned), Snapshot_golden = D (14, golden
   format frozen, state/wording pinned),
   Platform_blocked = C (0).  Census alone does not
   reduce the residual; executable pins live in
   codex_unit_test_widgets_markdown_text_checks
   (86 pins).  Dual caliber: A+B semantic pins 72 and
   D snapshot entries 14 reported separately, never
   mixed. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/markdown.rs";
    "src/markdown_stream.rs";
    "src/status_indicator_widget.rs";
    "src/status_indicator_widget/effects_tests.rs";
    "src/status_indicator_widget/timer_tests.rs";
    "src/transcript_view/text_tests.rs";
    "src/transcript_view/text_tabs_tests.rs";
  ]

let entries =
  [
    ("markdown.rs", 474, "copy_targets_preserve_fenced_code_language_and_exact_content", Pure_semantic);
    ("markdown.rs", 500, "copy_targets_preserve_nested_quote_markdown_and_source_order", Pure_semantic);
    ("markdown.rs", 517, "copy_targets_exclude_blockquotes_without_prose", Pure_semantic);
    ("markdown.rs", 548, "citations_render_as_plain_text", Pure_semantic);
    ("markdown.rs", 563, "indented_code_blocks_preserve_leading_whitespace", Pure_semantic);
    ("markdown.rs", 573, "append_markdown_preserves_full_text_line", Pure_semantic);
    ("markdown.rs", 595, "append_markdown_matches_tui_markdown_for_ordered_item", Pure_semantic);
    ("markdown.rs", 608, "append_markdown_keeps_ordered_list_line_unsplit_in_context", Pure_semantic);
    ("markdown.rs", 630, "append_markdown_agent_unwraps_markdown_fences_for_table_rendering", Pure_semantic);
    ("markdown.rs", 640, "append_markdown_agent_unwraps_markdown_fences_for_no_outer_table_rendering", Pure_semantic);
    ("markdown.rs", 659, "append_markdown_agent_unwraps_markdown_fences_for_two_column_no_outer_table", Pure_semantic);
    ("markdown.rs", 670, "append_markdown_agent_unwraps_markdown_fences_for_single_column_table", Pure_semantic);
    ("markdown.rs", 680, "append_markdown_agent_keeps_non_markdown_fences_as_code", Pure_semantic);
    ("markdown.rs", 696, "append_markdown_agent_unwraps_blockquoted_markdown_fence_table", Pure_semantic);
    ("markdown.rs", 706, "append_markdown_agent_keeps_non_blockquoted_markdown_fence_with_blockquote_table_example", Pure_semantic);
    ("markdown.rs", 713, "append_markdown_agent_keeps_markdown_fence_when_content_is_not_table", Pure_semantic);
    ("markdown.rs", 722, "unwrap_markdown_fences_repro_keeps_fence_without_header_delimiter_pair", Pure_semantic);
    ("markdown.rs", 729, "append_markdown_agent_keeps_markdown_fence_with_blank_line_between_header_and_delimiter", Pure_semantic);
    ("markdown_stream.rs", 233, "no_commit_until_newline", Pure_semantic);
    ("markdown_stream.rs", 244, "finalize_commits_partial_line", Pure_semantic);
    ("markdown_stream.rs", 252, "e2e_stream_blockquote_simple_follows_theme", Mock_io);
    ("markdown_stream.rs", 268, "e2e_stream_blockquote_nested_follows_theme", Mock_io);
    ("markdown_stream.rs", 295, "e2e_stream_blockquote_with_list_items_follows_theme", Mock_io);
    ("markdown_stream.rs", 309, "e2e_stream_nested_mixed_lists_ordered_marker_uses_terminal_palette", Mock_io);
    ("markdown_stream.rs", 340, "e2e_stream_blockquote_wrap_preserves_theme_style", Mock_io);
    ("markdown_stream.rs", 370, "heading_starts_on_new_line_when_following_paragraph", Pure_semantic);
    ("markdown_stream.rs", 425, "heading_not_inlined_when_split_across_chunks", Pure_semantic);
    ("markdown_stream.rs", 512, "table_header_commits_without_holdback", Pure_semantic);
    ("markdown_stream.rs", 539, "pipe_text_without_table_prefix_is_not_delayed", Pure_semantic);
    ("markdown_stream.rs", 548, "lists_and_fences_commit_without_duplication", Pure_semantic);
    ("markdown_stream.rs", 557, "utf8_boundary_safety_and_wide_chars", Pure_semantic);
    ("markdown_stream.rs", 592, "e2e_stream_deep_nested_third_level_marker_uses_terminal_palette", Mock_io);
    ("markdown_stream.rs", 641, "empty_fenced_block_is_dropped_and_separator_preserved_before_heading", Pure_semantic);
    ("markdown_stream.rs", 659, "paragraph_then_empty_fence_then_heading_keeps_heading_on_new_line", Pure_semantic);
    ("markdown_stream.rs", 678, "loose_list_with_split_dashes_matches_full_render", Pure_semantic);
    ("markdown_stream.rs", 704, "loose_vs_tight_list_items_streaming_matches_full", Pure_semantic);
    ("markdown_stream.rs", 828, "fuzz_class_bullet_duplication_variant_1", Pure_semantic);
    ("markdown_stream.rs", 837, "fuzz_class_bullet_duplication_variant_2", Pure_semantic);
    ("markdown_stream.rs", 846, "streaming_html_block_then_text_matches_full", Pure_semantic);
    ("markdown_stream.rs", 856, "table_like_lines_inside_fenced_code_are_not_held", Pure_semantic);
    ("markdown_stream.rs", 861, "collector_source_chunks_round_trip_into_agent_fence_unwrapping", Pure_semantic);
    ("markdown_stream.rs", 899, "finalizing_empty_collector_returns_empty_source", Pure_semantic);
    ("status_indicator_widget.rs", 445, "changed_summary_restarts_shimmer_but_repeated_summary_keeps_phase", Pure_semantic);
    ("status_indicator_widget.rs", 462, "status_redraws_follow_animation_settings", Mock_io);
    ("status_indicator_widget.rs", 500, "fmt_elapsed_compact_formats_seconds_minutes_hours", Pure_semantic);
    ("status_indicator_widget.rs", 514, "renders_with_working_header", Snapshot_golden);
    ("status_indicator_widget.rs", 534, "renders_truncated", Snapshot_golden);
    ("status_indicator_widget.rs", 554, "compact_hint_keeps_the_entire_heading_when_it_just_fits", Pure_semantic);
    ("status_indicator_widget.rs", 573, "renders_wrapped_details_panama_two_lines", Snapshot_golden);
    ("status_indicator_widget.rs", 603, "renders_without_spinner_when_animations_disabled", Snapshot_golden);
    ("status_indicator_widget.rs", 628, "renders_remapped_interrupt_hint", Snapshot_golden);
    ("status_indicator_widget.rs", 649, "hook_status_reflows_without_displacing_controls_or_details", Snapshot_golden);
    ("status_indicator_widget.rs", 696, "details_overflow_adds_ellipsis", Snapshot_golden);
    ("status_indicator_widget.rs", 737, "details_args_can_disable_capitalization_and_limit_lines", Pure_semantic);
    ("status_indicator_widget/effects_tests.rs", 24, "hook_status_reflows_at_the_prepared_frame", Snapshot_golden);
    ("status_indicator_widget/effects_tests.rs", 79, "shimmer_and_progress_are_independent_and_obey_master_switch", Snapshot_golden);
    ("status_indicator_widget/timer_tests.rs", 5, "next_tick_tracks_the_displayed_clock_through_pauses_and_phase_overrides", Pure_semantic);
    ("status_indicator_widget/timer_tests.rs", 20, "pauses_and_resumes_without_counting_wait_time", Pure_semantic);
    ("transcript_view/text_tests.rs", 18, "copying_wrapped_text_preserves_only_hard_newlines", Mock_io);
    ("transcript_view/text_tests.rs", 80, "scrolled_plaintext_selection_matches_painted_tab_and_word_boundaries", Pure_semantic);
    ("transcript_view/text_tests.rs", 105, "hit_testing_uses_graphemes_and_does_not_select_padding", Pure_semantic);
    ("transcript_view/text_tests.rs", 120, "visible_rows_preserve_styles_and_wrapped_hyperlinks", Pure_semantic);
    ("transcript_view/text_tests.rs", 138, "markdown_colors_keep_find_visible_when_the_heading_uses_all_emphasis", Mock_io);
    ("transcript_view/text_tests.rs", 177, "selection_highlights_wide_graphemes_without_trailing_padding", Pure_semantic);
    ("transcript_view/text_tests.rs", 194, "selected_newlines_respect_wrapping_and_synthetic_rows", Pure_semantic);
    ("transcript_view/text_tests.rs", 225, "offsets_can_reach_rows_after_u16_limit", Pure_semantic);
    ("transcript_view/text_tests.rs", 244, "aligned_text_excludes_synthetic_leading_columns", Pure_semantic);
    ("transcript_view/text_tests.rs", 268, "empty_logical_lines_keep_their_hard_breaks", Pure_semantic);
    ("transcript_view/text_tests.rs", 282, "source_provenance_preserves_spaces_and_excludes_gutters", Pure_semantic);
    ("transcript_view/text_tests.rs", 294, "selected_revision_rewraps_both_directions_with_styles_and_indents", Pure_semantic);
    ("transcript_view/text_tests.rs", 337, "partial_stream_fragment_does_not_copy_unseen_source_text", Pure_semantic);
    ("transcript_view/text_tests.rs", 346, "narrow_wrapping_keeps_joined_emoji_whole", Pure_semantic);
    ("transcript_view/text_tests.rs", 364, "fullscreen_markdown_keeps_a_fitting_url_on_one_row", Snapshot_golden);
    ("transcript_view/text_tests.rs", 387, "source_backed_markdown_copy_preserves_code_indentation", Pure_semantic);
    ("transcript_view/text_tests.rs", 404, "repeated_source_prefix_never_becomes_a_synthetic_indent", Pure_semantic);
    ("transcript_view/text_tests.rs", 418, "command_and_output_copy_preserve_hard_lines_across_resize", Snapshot_golden);
    ("transcript_view/text_tests.rs", 472, "background_stdin_copy_preserves_indentation_and_newlines", Pure_semantic);
    ("transcript_view/text_tests.rs", 486, "rendered_markdown_file_targets_are_only_interactive_in_the_workspace", Pure_semantic);
    ("transcript_view/text_tests.rs", 520, "document_link_navigation_preserves_occurrences_across_wraps", Pure_semantic);
    ("transcript_view/text_tests.rs", 546, "rtl_transcript_reflow_keeps_link_hits_highlights_and_copy_logical", Snapshot_golden);
    ("transcript_view/text_tests.rs", 598, "rtl_transcript_preserves_command_boundaries", Pure_semantic);
    ("transcript_view/text_tabs_tests.rs", 15, "styled_tabs_use_row_stops_including_the_gutter", Snapshot_golden);
    ("transcript_view/text_tabs_tests.rs", 78, "tab_stops_restart_after_wrapping_and_resize_preserves_source_and_links", Pure_semantic);
    ("transcript_view/text_tabs_tests.rs", 114, "leading_and_repeated_tabs_remain_selectable_below_one_tab_stop", Pure_semantic);
    ("transcript_view/text_tabs_tests.rs", 143, "ordinary_spaces_before_tabs_affect_the_stop_without_entering_the_gutter", Pure_semantic);
    ("transcript_view/text_tabs_tests.rs", 162, "hard_wrapped_tabs_keep_source_characters_and_actual_row_stops", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 86
  && count Pure_semantic = 63
  && count Mock_io = 9
  && count Render_frame = 0
  && count Snapshot_golden = 14
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
