(* Unit-test surface, tui support round 6 line E census
   (2026-12-27).  Streaming text adjacent cluster:
   controller 45 + render 17 + chunking 9 + controller
   preview 16 = 87 of 7,407.  Every name checked
   against all prior codex_unit_test_*census*.ml and
   the verdicts registry on the round-5 integrated
   base (registered 4,400, residual 3,007): none was
   mapped before, gross = net new = 87; widgets/
   markdown/text-render round-3/5 E clusters avoided.
   Lion four-way in census_pin.  Dual caliber, never
   mixed: A+B semantic pins versus D snapshot entries
   (golden format frozen, state and wording pinned,
   never auto-accepted).  Census alone does not reduce
   the residual; pins live in
   codex_unit_test_streaming_text_adjacent_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files = ["src/streaming/controller.rs"; "src/streaming/render_tests.rs"; "src/streaming/chunking.rs"; "src/streaming/controller_preview_tests.rs"]

let entries =
  [
    ("src/streaming/controller.rs", 1018, "queued_heading_is_emitted_once_after_incremental_append", Mock_io);
    ("src/streaming/controller.rs", 1061, "controller_set_width_rebuilds_queued_lines", Mock_io);
    ("src/streaming/controller.rs", 1083, "controller_set_width_no_duplicate_after_emit", Mock_io);
    ("src/streaming/controller.rs", 1102, "controller_tick_batch_zero_is_noop", Mock_io);
    ("src/streaming/controller.rs", 1118, "controller_has_live_tail_reflects_tail_presence", Mock_io);
    ("src/streaming/controller.rs", 1131, "plan_controller_has_live_tail_reflects_tail_presence", Mock_io);
    ("src/streaming/controller.rs", 1144, "controller_live_tail_keeps_uncommitted_table_cell_newline_gated", Mock_io);
    ("src/streaming/controller.rs", 1158, "controller_live_tail_rerenders_table_tail_after_resize", Mock_io);
    ("src/streaming/controller.rs", 1186, "controller_set_width_partial_drain_no_lost_lines", Mock_io);
    ("src/streaming/controller.rs", 1212, "controller_set_width_partial_drain_keeps_pending_queue", Mock_io);
    ("src/streaming/controller.rs", 1247, "controller_set_width_preserves_in_flight_tail", Mock_io);
    ("src/streaming/controller.rs", 1263, "controller_set_width_preserves_table_tail_when_queue_is_empty", Mock_io);
    ("src/streaming/controller.rs", 1294, "plan_controller_set_width_preserves_in_flight_tail", Mock_io);
    ("src/streaming/controller.rs", 1316, "plan_controller_holds_table_header_as_live_tail", Mock_io);
    ("src/streaming/controller.rs", 1330, "controller_loose_vs_tight_with_commit_ticks_matches_full", Mock_io);
    ("src/streaming/controller.rs", 1449, "controller_streamed_table_matches_full_render_widths", Mock_io);
    ("src/streaming/controller.rs", 1468, "controller_holds_blockquoted_table_tail_until_stable", Mock_io);
    ("src/streaming/controller.rs", 1487, "controller_keeps_pre_table_lines_queued_when_table_is_confirmed", Snapshot_golden);
    ("src/streaming/controller.rs", 1574, "controller_set_width_during_confirmed_table_stream_matches_finalize_render", Mock_io);
    ("src/streaming/controller.rs", 1610, "controller_does_not_hold_back_pipe_prose_without_table_delimiter", Mock_io);
    ("src/streaming/controller.rs", 1626, "controller_does_not_stall_repeated_pipe_prose_paragraphs", Mock_io);
    ("src/streaming/controller.rs", 1648, "controller_handles_table_immediately_after_heading", Mock_io);
    ("src/streaming/controller.rs", 1669, "controller_renders_separators_for_multi_table_response_shape", Mock_io);
    ("src/streaming/controller.rs", 1691, "controller_renders_separators_for_no_outer_pipes_table_shape", Mock_io);
    ("src/streaming/controller.rs", 1721, "controller_stabilizes_first_no_outer_pipes_table_in_response", Mock_io);
    ("src/streaming/controller.rs", 1752, "controller_stabilizes_two_column_no_outer_table_in_response", Mock_io);
    ("src/streaming/controller.rs", 1779, "controller_converts_no_outer_table_between_preboxed_sections", Mock_io);
    ("src/streaming/controller.rs", 1807, "controller_keeps_markdown_fenced_tables_mutable_until_finalize", Mock_io);
    ("src/streaming/controller.rs", 1834, "controller_keeps_markdown_fenced_no_outer_tables_mutable_until_finalize", Mock_io);
    ("src/streaming/controller.rs", 1865, "controller_live_view_matches_render_during_interleaved_table_streaming", Mock_io);
    ("src/streaming/controller.rs", 1915, "finalized_stream_table_preserves_semantic_url_fragments", Mock_io);
    ("src/streaming/controller.rs", 1939, "controller_keeps_non_markdown_fenced_tables_as_code", Mock_io);
    ("src/streaming/controller.rs", 1968, "plan_controller_streamed_table_matches_final_render", Mock_io);
    ("src/streaming/controller.rs", 1996, "finalized_plan_stream_preserves_semantic_url_fragments", Snapshot_golden);
    ("src/streaming/controller.rs", 2035, "plan_controller_streamed_markdown_fenced_table_matches_final_render", Mock_io);
    ("src/streaming/controller.rs", 2065, "table_holdback_state_detects_header_plus_delimiter", Pure_semantic);
    ("src/streaming/controller.rs", 2074, "table_holdback_state_detects_single_column_header_plus_delimiter", Pure_semantic);
    ("src/streaming/controller.rs", 2083, "table_holdback_state_ignores_table_like_lines_inside_unclosed_long_fence", Pure_semantic);
    ("src/streaming/controller.rs", 2092, "table_holdback_state_treats_indented_fence_text_as_plain_content", Pure_semantic);
    ("src/streaming/controller.rs", 2105, "table_holdback_state_ignores_table_like_lines_inside_blockquoted_other_fence", Pure_semantic);
    ("src/streaming/controller.rs", 2114, "incremental_holdback_matches_stateless_scan_per_chunk", Pure_semantic);
    ("src/streaming/controller.rs", 2140, "incremental_holdback_detects_header_delimiter_across_chunk_boundary", Pure_semantic);
    ("src/streaming/controller.rs", 2158, "controller_set_width_after_first_line_emit_does_not_requeue_first_line", Mock_io);
    ("src/streaming/controller.rs", 2188, "controller_set_width_partial_wrapped_emit_preserves_remaining_content", Mock_io);
    ("src/streaming/controller.rs", 2217, "controller_set_width_partial_wrapped_emit_keeps_wrapped_remainder", Mock_io);
    ("src/streaming/render_tests.rs", 88, "incremental_render_keeps_final_block_mutable_and_matches_full_render", Snapshot_golden);
    ("src/streaming/render_tests.rs", 118, "incremental_file_citations_preserve_metadata_unicode_and_markdown", Snapshot_golden);
    ("src/streaming/render_tests.rs", 161, "growing_single_top_level_blocks_render_and_scan_in_one_pass", Pure_semantic);
    ("src/streaming/render_tests.rs", 197, "incremental_raw_render_preserves_blank_lines", Pure_semantic);
    ("src/streaming/render_tests.rs", 221, "compact_list_spacing_keeps_incremental_and_full_renders_aligned", Mock_io);
    ("src/streaming/render_tests.rs", 274, "inline_visualization_context_without_directives_keeps_stable_prefix", Pure_semantic);
    ("src/streaming/render_tests.rs", 309, "inline_visualizations_use_canonical_full_render", Pure_semantic);
    ("src/streaming/render_tests.rs", 344, "inline_visualizations_without_context_use_canonical_full_render", Snapshot_golden);
    ("src/streaming/render_tests.rs", 359, "inline_visualization_content_references_use_canonical_full_render", Pure_semantic);
    ("src/streaming/render_tests.rs", 373, "inline_visualization_directive_survives_raw_to_rich_render_mode_switch", Mock_io);
    ("src/streaming/render_tests.rs", 414, "reference_link_definition_recomputes_earlier_and_later_blocks", Mock_io);
    ("src/streaming/render_tests.rs", 442, "reference_link_definition_survives_raw_to_rich_render_mode_switch", Mock_io);
    ("src/streaming/render_tests.rs", 471, "incremental_render_does_not_add_blank_line_before_html_block", Mock_io);
    ("src/streaming/render_tests.rs", 490, "incremental_render_preserves_heading_and_normalized_html_seams", Mock_io);
    ("src/streaming/render_tests.rs", 511, "paragraphs_after_unwrapped_table_fence_advance_stable_source", Mock_io);
    ("src/streaming/render_tests.rs", 534, "shell_pid_preserves_following_equations", Mock_io);
    ("src/streaming/render_tests.rs", 561, "rejected_math_openers_allow_bounded_incremental_rendering", Pure_semantic);
    ("src/streaming/chunking.rs", 308, "smooth_mode_is_default", Pure_semantic);
    ("src/streaming/chunking.rs", 319, "enters_catch_up_on_depth_threshold", Pure_semantic);
    ("src/streaming/chunking.rs", 330, "enters_catch_up_on_age_threshold", Pure_semantic);
    ("src/streaming/chunking.rs", 341, "severe_backlog_uses_faster_paced_batches", Pure_semantic);
    ("src/streaming/chunking.rs", 355, "catch_up_batch_drains_current_backlog", Pure_semantic);
    ("src/streaming/chunking.rs", 364, "exits_catch_up_after_hysteresis_hold", Pure_semantic);
    ("src/streaming/chunking.rs", 386, "drops_back_to_smooth_when_idle", Pure_semantic);
    ("src/streaming/chunking.rs", 404, "holds_reentry_after_catch_up_exit", Pure_semantic);
    ("src/streaming/chunking.rs", 436, "severe_backlog_can_reenter_during_hold", Pure_semantic);
    ("src/streaming/controller_preview_tests.rs", 5, "followup_preview_hides_prompts_until_complete", Snapshot_golden);
    ("src/streaming/controller_preview_tests.rs", 54, "followup_preview_resumes_after_the_directive_leaves_the_window", Mock_io);
    ("src/streaming/controller_preview_tests.rs", 73, "followup_preview_only_opens_quotes_at_value_boundaries", Mock_io);
    ("src/streaming/controller_preview_tests.rs", 99, "followup_preview_handles_surrounding_unfinished_markdown", Mock_io);
    ("src/streaming/controller_preview_tests.rs", 134, "unmatched_code_openers_do_not_expose_followup_prompts", Snapshot_golden);
    ("src/streaming/controller_preview_tests.rs", 179, "unfinished_link_destinations_do_not_expand_the_preview", Mock_io);
    ("src/streaming/controller_preview_tests.rs", 220, "unfinished_links_flush_on_newline_or_completion", Mock_io);
    ("src/streaming/controller_preview_tests.rs", 266, "link_preview_respects_code_escapes_and_raw_mode", Mock_io);
    ("src/streaming/controller_preview_tests.rs", 322, "link_holdback_stays_rich_only_when_a_pipe_freezes_the_preview", Mock_io);
    ("src/streaming/controller_preview_tests.rs", 346, "source_only_changes_refresh_the_preview_and_active_tail", Mock_io);
    ("src/streaming/controller_preview_tests.rs", 378, "unterminated_prose_reflows_and_finishes_without_duplication", Mock_io);
    ("src/streaming/controller_preview_tests.rs", 440, "partial_markdown_structures_remain_newline_gated", Pure_semantic);
    ("src/streaming/controller_preview_tests.rs", 464, "long_unicode_preview_keeps_recent_text_and_finalizes_full_source", Pure_semantic);
    ("src/streaming/controller_preview_tests.rs", 483, "prose_preview_resumes_after_fenced_code", Snapshot_golden);
    ("src/streaming/controller_preview_tests.rs", 511, "adjacent_fences_resume_preview_when_the_blockquote_ends", Snapshot_golden);
    ("src/streaming/controller_preview_tests.rs", 529, "prose_after_a_table_is_previewed_until_another_table_starts", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 87
  && count Pure_semantic = 25
  && count Mock_io = 53
  && count Render_frame = 0
  && count Snapshot_golden = 9
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
