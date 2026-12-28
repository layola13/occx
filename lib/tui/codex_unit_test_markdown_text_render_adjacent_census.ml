(* Unit-test surface, tui support round 5 line E census
   (2026-12-27).  Widgets/markdown/text-render adjacent
   cluster: markdown_render subclusters (file citations
   11, followups 6, list spacing 2, local links 5, math
   display 16, math 8, mermaid 9, preferences 4, task
   list 2, web links 11 = 74) + markdown copy 5 +
   renderable flex 3 + highlight streaming 4 = 86 of
   7,407.  Every name checked against all prior
   codex_unit_test_*census*.ml and the verdicts registry
   on the round-4 integrated base (registered 3,972,
   residual 3,435): none was mapped before, gross = net
   new = 86; round-3 E widgets/markdown/text (86) and
   earlier occurrence transcriptions avoided / not
   census-registered.  Lion four-way in census_pin.
   Dual caliber, never mixed: A+B semantic pins versus
   D snapshot entries (golden format frozen, state and
   wording pinned, never auto-accepted).  Census alone
   does not reduce the residual; pins live in
   codex_unit_test_markdown_text_render_adjacent_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files = ["src/markdown_render/file_citations_tests.rs"; "src/markdown_render/followups_tests.rs"; "src/markdown_render/list_spacing_tests.rs"; "src/markdown_render/local_links_tests.rs"; "src/markdown_render/math_display_tests.rs"; "src/markdown_render/math_tests.rs"; "src/markdown_render/mermaid_tests.rs"; "src/markdown_render/preferences_tests.rs"; "src/markdown_render/task_list_tests.rs"; "src/markdown_render/web_links_tests.rs"; "src/markdown_copy_tests.rs"; "src/markdown_copy/table_tests.rs"; "src/render/renderable_tests.rs"; "src/render/highlight_streaming_tests.rs"]

let entries =
  [
    ("src/markdown_render/file_citations_tests.rs", 17, "web_file_citations_preserve_rendered_labels_and_destinations", Mock_io);
    ("src/markdown_render/file_citations_tests.rs", 58, "web_file_citation_snapshot", Snapshot_golden);
    ("src/markdown_render/file_citations_tests.rs", 66, "file_citation_paths_preserve_markdown_significant_characters", Pure_semantic);
    ("src/markdown_render/file_citations_tests.rs", 84, "file_url_citation_preserves_literal_query_delimiters_snapshot", Snapshot_golden);
    ("src/markdown_render/file_citations_tests.rs", 100, "file_citations_inside_code_existing_links_and_html_remain_literal", Pure_semantic);
    ("src/markdown_render/file_citations_tests.rs", 125, "file_citations_accept_unquoted_paths_and_trailing_windows_separators", Pure_semantic);
    ("src/markdown_render/file_citations_tests.rs", 149, "file_citations_preserve_escaped_nested_and_reference_directives", Pure_semantic);
    ("src/markdown_render/file_citations_tests.rs", 189, "multiple_file_citations_render_without_interpreting_encoded_source", Mock_io);
    ("src/markdown_render/file_citations_tests.rs", 211, "file_citations_preserve_adjacent_entities_and_escaped_punctuation", Pure_semantic);
    ("src/markdown_render/file_citations_tests.rs", 235, "file_citation_after_local_link_soft_break_starts_a_new_line_snapshot", Snapshot_golden);
    ("src/markdown_render/file_citations_tests.rs", 250, "generic_markdown_keeps_assistant_directives_literal", Pure_semantic);
    ("src/markdown_render/followups_tests.rs", 10, "followup_labels_render_like_ordinary_markdown_snapshot", Snapshot_golden);
    ("src/markdown_render/followups_tests.rs", 47, "followups_preserve_literal_and_malformed_source", Pure_semantic);
    ("src/markdown_render/followups_tests.rs", 68, "followups_do_not_consume_neighbors_or_nested_directives", Pure_semantic);
    ("src/markdown_render/followups_tests.rs", 92, "followup_labels_cannot_introduce_blocks", Pure_semantic);
    ("src/markdown_render/followups_tests.rs", 121, "unmatched_label_backticks_render_and_copy_as_literal_text", Snapshot_golden);
    ("src/markdown_render/followups_tests.rs", 133, "malformed_directives_leave_budget_for_followups", Pure_semantic);
    ("src/markdown_render/list_spacing_tests.rs", 7, "list_spacing_is_uniform_per_list_and_preserves_item_paragraphs", Snapshot_golden);
    ("src/markdown_render/list_spacing_tests.rs", 39, "list_spacing_preserves_links_and_source_when_removing_separators", Mock_io);
    ("src/markdown_render/local_links_tests.rs", 9, "trailing_separator_trimming_preserves_local_roots", Mock_io);
    ("src/markdown_render/local_links_tests.rs", 49, "sidebar_keeps_line_and_column_for_extensionless_source_links", Pure_semantic);
    ("src/markdown_render/local_links_tests.rs", 72, "file_ranges_parse_both_spellings_and_keep_columns", Pure_semantic);
    ("src/markdown_render/local_links_tests.rs", 102, "file_ranges_reject_malformed_reversed_and_overflowing_coordinates", Pure_semantic);
    ("src/markdown_render/local_links_tests.rs", 130, "file_ranges_inventory_skips_code_and_link_labels", Pure_semantic);
    ("src/markdown_render/math_display_tests.rs", 22, "unicode_math_snapshot", Snapshot_golden);
    ("src/markdown_render/math_display_tests.rs", 79, "issue_48403_renders_zero_and_multiline_display", Snapshot_golden);
    ("src/markdown_render/math_display_tests.rs", 94, "unicode_math_schrodinger_equation_snapshot", Snapshot_golden);
    ("src/markdown_render/math_display_tests.rs", 108, "unicode_math_optimization_model", Snapshot_golden);
    ("src/markdown_render/math_display_tests.rs", 148, "unicode_math_display_limits", Snapshot_golden);
    ("src/markdown_render/math_display_tests.rs", 199, "unicode_math_underbrace", Snapshot_golden);
    ("src/markdown_render/math_display_tests.rs", 230, "unicode_math_grouped_scripts_and_annotations", Snapshot_golden);
    ("src/markdown_render/math_display_tests.rs", 240, "integral_limits_and_parenthesized_matrices", Snapshot_golden);
    ("src/markdown_render/math_display_tests.rs", 258, "unicode_math_aligned_fraction_and_narrow_fallback", Snapshot_golden);
    ("src/markdown_render/math_display_tests.rs", 273, "unicode_math_aligned_preserves_fraction_geometry", Snapshot_golden);
    ("src/markdown_render/math_display_tests.rs", 298, "unicode_math_structured_bounds_and_invalid_input", Pure_semantic);
    ("src/markdown_render/math_display_tests.rs", 351, "unicode_math_narrow_layout_stays_meaningful", Snapshot_golden);
    ("src/markdown_render/math_display_tests.rs", 377, "unicode_math_pending_display_tracks_original_offset", Mock_io);
    ("src/markdown_render/math_display_tests.rs", 408, "unicode_math_nested_fractions_and_oversized_pending_stay_source", Mock_io);
    ("src/markdown_render/math_display_tests.rs", 420, "unicode_math_oversized_display_stays_literal", Pure_semantic);
    ("src/markdown_render/math_display_tests.rs", 430, "unicode_math_pending_source_and_pid_boundaries", Mock_io);
    ("src/markdown_render/math_tests.rs", 15, "unicode_math_inline_snapshot", Snapshot_golden);
    ("src/markdown_render/math_tests.rs", 28, "unicode_math_inline_narrow_snapshot", Snapshot_golden);
    ("src/markdown_render/math_tests.rs", 36, "unicode_math_accents_and_symbols_snapshot", Snapshot_golden);
    ("src/markdown_render/math_tests.rs", 56, "unicode_math_named_delimiters_snapshot", Snapshot_golden);
    ("src/markdown_render/math_tests.rs", 68, "unicode_math_accents_reject_ambiguous_arguments", Pure_semantic);
    ("src/markdown_render/math_tests.rs", 90, "unicode_math_preserves_markdown_contexts", Pure_semantic);
    ("src/markdown_render/math_tests.rs", 120, "unicode_math_bounds_and_unsupported_input", Pure_semantic);
    ("src/markdown_render/math_tests.rs", 155, "unicode_math_oversized_display_does_not_hide_following_inline_math", Pure_semantic);
    ("src/markdown_render/mermaid_tests.rs", 19, "mermaid_fences_use_native_renderer_for_every_family", Mock_io);
    ("src/markdown_render/mermaid_tests.rs", 40, "mermaid_nested_fences_and_unicode", Snapshot_golden);
    ("src/markdown_render/mermaid_tests.rs", 46, "mermaid_quoted_labels_and_ampersands", Snapshot_golden);
    ("src/markdown_render/mermaid_tests.rs", 57, "mermaid_entities_keep_source", Pure_semantic);
    ("src/markdown_render/mermaid_tests.rs", 67, "mermaid_stadium_flowchart", Snapshot_golden);
    ("src/markdown_render/mermaid_tests.rs", 95, "mermaid_unclosed_blocks_keep_source_without_notice", Pure_semantic);
    ("src/markdown_render/mermaid_tests.rs", 111, "mermaid_fallback_notices_preserve_source", Snapshot_golden);
    ("src/markdown_render/mermaid_tests.rs", 161, "mermaid_fallback_notices_follow_nested_indentation", Snapshot_golden);
    ("src/markdown_render/mermaid_tests.rs", 167, "mermaid_styles_follow_the_supplied_theme", Snapshot_golden);
    ("src/markdown_render/preferences_tests.rs", 14, "sandbox_links_are_documents_only_in_the_cloud_reader", Snapshot_golden);
    ("src/markdown_render/preferences_tests.rs", 62, "disabled_renderers_preserve_source_independently", Snapshot_golden);
    ("src/markdown_render/preferences_tests.rs", 109, "disabled_mermaid_keeps_unsupported_source_without_notice", Mock_io);
    ("src/markdown_render/preferences_tests.rs", 124, "disabled_tables_keep_markdown_fences_and_cell_markup", Snapshot_golden);
    ("src/markdown_render/task_list_tests.rs", 9, "lists_preserve_layout", Snapshot_golden);
    ("src/markdown_render/task_list_tests.rs", 45, "recovered_tasks_keep_copy_prefixes_and_streaming_boundary", Mock_io);
    ("src/markdown_render/web_links_tests.rs", 22, "bare_urls_are_styled_without_coloring_surrounding_prose", Snapshot_golden);
    ("src/markdown_render/web_links_tests.rs", 43, "bare_link_styling_preserves_tabs_and_unicode", Pure_semantic);
    ("src/markdown_render/web_links_tests.rs", 62, "bare_urls_keep_link_style_when_wrapped_in_tables", Snapshot_golden);
    ("src/markdown_render/web_links_tests.rs", 94, "supporting_terminals_render_only_the_styled_label_and_keep_its_target", Mock_io);
    ("src/markdown_render/web_links_tests.rs", 154, "unknown_terminals_and_multiplexers_keep_visible_destinations", Mock_io);
    ("src/markdown_render/web_links_tests.rs", 183, "label_only_policy_keeps_non_web_links_and_literal_urls_unchanged", Pure_semantic);
    ("src/markdown_render/web_links_tests.rs", 192, "empty_web_link_labels_keep_a_visible_destination", Pure_semantic);
    ("src/markdown_render/web_links_tests.rs", 206, "empty_reader_local_links_keep_a_visible_destination", Pure_semantic);
    ("src/markdown_render/web_links_tests.rs", 235, "label_only_web_links_keep_targets_after_prose_and_table_wrapping", Pure_semantic);
    ("src/markdown_render/web_links_tests.rs", 266, "streaming_and_full_render_agree_with_label_only_links", Mock_io);
    ("src/markdown_render/web_links_tests.rs", 291, "label_only_and_fallback_presentations_snapshot", Snapshot_golden);
    ("src/markdown_copy_tests.rs", 8, "escaping_tracks_block_prefixes_without_rescanning_them", Pure_semantic);
    ("src/markdown_copy_tests.rs", 30, "deeply_nested_lazy_continuations_keep_bounded_relative_copy_prefixes", Mock_io);
    ("src/markdown_copy_tests.rs", 58, "code_display_padding_does_not_displace_a_retained_container", Mock_io);
    ("src/markdown_copy_tests.rs", 78, "link_runs_share_destinations_and_bound_nested_formatting", Mock_io);
    ("src/markdown_copy/table_tests.rs", 7, "table_layouts_preserve_cell_fragments", Mock_io);
    ("src/render/renderable_tests.rs", 21, "flex_redistributes_space_unused_by_short_children", Pure_semantic);
    ("src/render/renderable_tests.rs", 46, "flex_reserves_non_flex_space_before_flexible_children", Pure_semantic);
    ("src/render/renderable_tests.rs", 75, "flex_caches_child_height_across_frame_passes", Mock_io);
    ("src/render/highlight_streaming_tests.rs", 9, "appended_lines_preserve_multiline_syntax_state", Mock_io);
    ("src/render/highlight_streaming_tests.rs", 27, "empty_and_unknown_language_fences_append", Mock_io);
    ("src/render/highlight_streaming_tests.rs", 36, "incomplete_lines_and_theme_changes_discard_state", Mock_io);
    ("src/render/highlight_streaming_tests.rs", 49, "crossing_each_highlighting_limit_requires_a_canonical_render", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 86
  && count Pure_semantic = 30
  && count Mock_io = 22
  && count Render_frame = 0
  && count Snapshot_golden = 34
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
