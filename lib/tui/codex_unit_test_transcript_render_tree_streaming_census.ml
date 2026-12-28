(* Unit-test surface, tui support round 10 line D census
   (2026-12-28).  History-cell/transcript/markdown/diff
   rendering remainder cluster on the round-9 integrated
   base (registered 6,454, residual 953 of 7,407):
   transcript_view_tests 34 + ui_tree_tests 26 +
   wrapping 10 + vt100_history 7 +
   streaming/code_fence_render 5 + streaming/mermaid 3
   = 85 gross, all net new, checked name by name
   against every prior unit-test census, checks module,
   the verdicts registry, COVERAGE.md and
   DIFFERENTIAL_SCAN_VERDICTS.md (pager_overlay/
   transcript left to the overlay line, not claimed
   here); blocked 0.
   Lion four-way: A pure semantic 52, B mock IO 18
   (vt100 terminal/palette/link-cell harness mocked,
   assertions pinned), D snapshot golden 15 (format
   frozen, state/wording pinned, never auto-accepted),
   C platform blocked 0 (skip count visible: 0).
   Dual caliber, never mixed: A+B semantic pins 70
   versus D snapshot entries 15; 70 + 15 = 85 net.
   Pin/live dual count: 85 executable pins, live-wired
   0, wiring debt 85 (live transcript/render-tree/
   streaming loops do not yet delegate to the new
   state module; registered, not fake-wired).
   Registered 6,454 -> 6,539, residual 953 -> 868
   standalone; parallel round-10 lines must not sum
   standalone figures.
   Census alone does not reduce the residual; executable
   pins live in
   codex_unit_test_transcript_render_tree_streaming_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/transcript_view_tests.rs";
    "src/ui_tree_tests.rs";
    "src/wrapping.rs";
    "tests/suite/vt100_history.rs";
    "src/streaming/code_fence_render_tests.rs";
    "src/streaming/mermaid_tests.rs" ]

let entries =
  [
    ("src/transcript_view_tests.rs", 163, "prompt_adjacency_uses_cached_retained_presentations", Pure_semantic);
    ("src/transcript_view_tests.rs", 181, "joined_prompt_preserves_source_offsets_across_rewrap", Pure_semantic);
    ("src/transcript_view_tests.rs", 199, "detailed_only_reasoning_separates_user_prompts", Pure_semantic);
    ("src/transcript_view_tests.rs", 511, "partial_history_fills_upward_above_the_live_tail", Snapshot_golden);
    ("src/transcript_view_tests.rs", 540, "partial_history_removes_hidden_prompts_while_paused", Snapshot_golden);
    ("src/transcript_view_tests.rs", 557, "reading_survives_prepend_and_new_output_then_returns_to_latest", Snapshot_golden);
    ("src/transcript_view_tests.rs", 582, "prepending_history_updates_pagination_position_before_the_next_frame", Pure_semantic);
    ("src/transcript_view_tests.rs", 605, "scrolling_into_a_pending_page_holds_the_first_message_then_reveals_older_rows", Snapshot_golden);
    ("src/transcript_view_tests.rs", 681, "prefetch_and_interrupting_a_wait_preserve_the_reading_anchor", Mock_io);
    ("src/transcript_view_tests.rs", 711, "beginning_wait_keeps_live_content_through_new_output_prepend_and_resize", Pure_semantic);
    ("src/transcript_view_tests.rs", 748, "transcript_interaction_cancels_pending_beginning_without_losing_received_history", Pure_semantic);
    ("src/transcript_view_tests.rs", 794, "returning_to_latest_cancels_beginning_intent_while_retaining_the_loaded_page", Pure_semantic);
    ("src/transcript_view_tests.rs", 845, "transcript_jumps_leave_typing_and_effort_shortcuts_to_the_composer", Mock_io);
    ("src/transcript_view_tests.rs", 870, "scrolling_to_latest_cancels_beginning_and_keeps_selection_when_the_final_page_arrives", Pure_semantic);
    ("src/transcript_view_tests.rs", 939, "selecting_within_an_edge_row_does_not_start_selection_autoscroll", Mock_io);
    ("src/transcript_view_tests.rs", 1027, "wheel_scrolling_pauses_selection_autoscroll_until_the_next_drag", Snapshot_golden);
    ("src/transcript_view_tests.rs", 1095, "only_visible_history_is_laid_out_and_repeated_frames_reuse_it", Mock_io);
    ("src/transcript_view_tests.rs", 1139, "selection_copies_source_across_wraps_and_survives_prepend", Mock_io);
    ("src/transcript_view_tests.rs", 1158, "resize_keeps_the_logical_reading_anchor", Pure_semantic);
    ("src/transcript_view_tests.rs", 1221, "cached_mutable_history_prevents_reusing_painted_geometry", Mock_io);
    ("src/transcript_view_tests.rs", 1238, "mutable_history_formats_once_per_frame_and_refreshes_the_next_frame", Snapshot_golden);
    ("src/transcript_view_tests.rs", 1288, "selected_latest_content_keeps_new_activity_visible", Snapshot_golden);
    ("src/transcript_view_tests.rs", 1301, "live_reader_survives_commit_new_tail_resize_and_selection_then_rejoins_latest", Snapshot_golden);
    ("src/transcript_view_tests.rs", 1360, "scrolling_out_of_held_live_content_releases_its_revision", Pure_semantic);
    ("src/transcript_view_tests.rs", 1385, "repeated_resize_preserves_plain_and_markdown_passages_before_the_next_draw", Pure_semantic);
    ("src/transcript_view_tests.rs", 1426, "resizing_repeated_lines_keeps_the_same_occurrence", Snapshot_golden);
    ("src/transcript_view_tests.rs", 1459, "resize_uses_the_passage_from_the_current_live_or_replaced_entry", Pure_semantic);
    ("src/transcript_view_tests.rs", 1566, "spoken_prompt_selection_keeps_its_surface_contrast", Snapshot_golden);
    ("src/transcript_view_tests.rs", 1730, "hidden_reasoning_keeps_the_next_command_in_the_same_tool_group", Pure_semantic);
    ("src/transcript_view_tests.rs", 1886, "hiding_a_read_match_preserves_an_open_command", Pure_semantic);
    ("src/transcript_view_tests.rs", 1926, "late_command_completion_keeps_tool_groups_independent", Pure_semantic);
    ("src/transcript_view_tests.rs", 1996, "late_tool_result_stays_independent_across_turns", Pure_semantic);
    ("src/transcript_view_tests.rs", 2172, "legacy_progress_stays_visible_until_a_final_answer", Pure_semantic);
    ("src/transcript_view_tests.rs", 2265, "live_search_group_keeps_its_summary_in_the_parked_pane", Pure_semantic);
    ("src/ui_tree_tests.rs", 14, "ui_extensions_reference_matches_renderer", Snapshot_golden);
    ("src/ui_tree_tests.rs", 46, "elements_round_trip_and_require_explicit_row_spacing", Snapshot_golden);
    ("src/ui_tree_tests.rs", 73, "code_accepts_inline_children_and_counts_them_toward_tree_limits", Pure_semantic);
    ("src/ui_tree_tests.rs", 103, "inline_code_preserves_literal_spacing_and_wraps_in_the_text_flow", Pure_semantic);
    ("src/ui_tree_tests.rs", 114, "prose_before_code_can_wrap_before_a_preserved_space", Pure_semantic);
    ("src/ui_tree_tests.rs", 126, "punctuation_can_wrap_at_the_start_of_a_code_span", Pure_semantic);
    ("src/ui_tree_tests.rs", 134, "literal_space_between_sibling_code_spans_can_start_a_line", Pure_semantic);
    ("src/ui_tree_tests.rs", 154, "prose_after_code_keeps_one_separator_until_the_line_wraps", Pure_semantic);
    ("src/ui_tree_tests.rs", 167, "inline_code_keeps_spaces_and_wraps_across_styled_arguments", Pure_semantic);
    ("src/ui_tree_tests.rs", 192, "inline_code_uses_the_subdued_fallback_for_translucent_highlights", Mock_io);
    ("src/ui_tree_tests.rs", 219, "preserved_text_keeps_spacing_across_inline_styles_and_wraps", Pure_semantic);
    ("src/ui_tree_tests.rs", 253, "clamping_text_reserves_space_for_following_fields", Pure_semantic);
    ("src/ui_tree_tests.rs", 281, "viewport_overflow_cannot_reclaim_padding_already_used_by_a_clamp", Pure_semantic);
    ("src/ui_tree_tests.rs", 299, "clamped_link_keeps_whole_graphemes_and_an_unlinked_marker", Mock_io);
    ("src/ui_tree_tests.rs", 316, "empty_horizontal_box_keeps_its_flex_slot_and_separates_text_blocks", Pure_semantic);
    ("src/ui_tree_tests.rs", 328, "box_defaults_to_a_column_and_uses_row_options_in_row_direction", Pure_semantic);
    ("src/ui_tree_tests.rs", 358, "wrapped_code_keeps_a_leading_hyphen_with_the_hash", Pure_semantic);
    ("src/ui_tree_tests.rs", 374, "inline_code_wraps_at_spaces_then_graphemes_and_expands_tabs_on_each_line", Pure_semantic);
    ("src/ui_tree_tests.rs", 406, "inline_code_uses_its_own_foreground_background_and_weight_inside_styled_links", Mock_io);
    ("src/ui_tree_tests.rs", 459, "rejects_invalid_gaps_and_elements", Pure_semantic);
    ("src/ui_tree_tests.rs", 482, "deserialization_checks_limits_across_the_whole_tree", Pure_semantic);
    ("src/ui_tree_tests.rs", 514, "links_only_annotate_their_own_cells", Mock_io);
    ("src/ui_tree_tests.rs", 538, "exactly_fitting_halfwidth_voiced_katakana_is_visible", Mock_io);
    ("src/ui_tree_tests.rs", 543, "ellipsis_counts_toward_width_only_when_there_is_overflow", Pure_semantic);
    ("src/ui_tree_tests.rs", 553, "zero_width_fragments_do_not_style_the_ellipsis_or_add_row_gaps", Pure_semantic);
    ("src/ui_tree_tests.rs", 585, "single_line_view_marks_vertical_overflow", Snapshot_golden);
    ("src/wrapping.rs", 1516, "trivial_unstyled_no_indents_wide_width", Pure_semantic);
    ("src/wrapping.rs", 1546, "simple_unstyled_wrap_narrow_width", Pure_semantic);
    ("src/wrapping.rs", 1570, "with_initial_and_subsequent_indents", Pure_semantic);
    ("src/wrapping.rs", 1600, "empty_input_yields_single_empty_line", Pure_semantic);
    ("src/wrapping.rs", 1608, "leading_spaces_preserved_on_first_line", Pure_semantic);
    ("src/wrapping.rs", 1616, "multiple_spaces_between_words_dont_start_next_line_with_spaces", Pure_semantic);
    ("src/wrapping.rs", 1625, "break_words_false_allows_overflow_for_long_word", Pure_semantic);
    ("src/wrapping.rs", 1634, "hyphen_splitter_breaks_at_hyphen", Pure_semantic);
    ("src/wrapping.rs", 1643, "indent_consumes_width_leaving_one_char_space", Pure_semantic);
    ("src/wrapping.rs", 1656, "wide_unicode_wraps_by_display_width", Pure_semantic);
    ("tests/suite/vt100_history.rs", 41, "basic_insertion_no_wrap", Mock_io);
    ("tests/suite/vt100_history.rs", 56, "long_token_wraps", Mock_io);
    ("tests/suite/vt100_history.rs", 88, "emoji_and_cjk", Mock_io);
    ("tests/suite/vt100_history.rs", 107, "mixed_ansi_spans", Mock_io);
    ("tests/suite/vt100_history.rs", 120, "cursor_restoration", Mock_io);
    ("tests/suite/vt100_history.rs", 132, "word_wrap_no_mid_word_split", Mock_io);
    ("tests/suite/vt100_history.rs", 149, "em_dash_and_space_word_wrap", Mock_io);
    ("src/streaming/code_fence_render_tests.rs", 12, "growing_code_fences_preserve_styles_unicode_links_and_blank_lines", Snapshot_golden);
    ("src/streaming/code_fence_render_tests.rs", 48, "long_open_fence_retains_its_rendered_prefix", Pure_semantic);
    ("src/streaming/code_fence_render_tests.rs", 76, "ambiguous_and_normalized_fences_use_canonical_semantics", Pure_semantic);
    ("src/streaming/code_fence_render_tests.rs", 108, "crossing_a_highlight_limit_removes_previously_highlighted_colors", Pure_semantic);
    ("src/streaming/code_fence_render_tests.rs", 123, "recomputing_after_resize_or_mode_change_drops_fence_state", Pure_semantic);
    ("src/streaming/mermaid_tests.rs", 7, "mermaid_stream_closes_resizes_and_preserves_raw_source", Snapshot_golden);
    ("src/streaming/mermaid_tests.rs", 81, "mermaid_holdback_tracks_nested_blocks_after_normalized_markdown", Pure_semantic);
    ("src/streaming/mermaid_tests.rs", 141, "mermaid_controller_keeps_diagram_mutable_and_returns_original_source", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 52
  && count Mock_io = 18
  && count Render_frame = 0
  && count Snapshot_golden = 15
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
