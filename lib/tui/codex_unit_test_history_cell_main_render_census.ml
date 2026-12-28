(* Unit-test surface, tui support round 3 line C census
   (protocol line supporting tui, 2026-12-27).
   History-cell main render cluster: history_cell/tests.rs
   first 87 of 123 (notices through ran-cell stderr; the
   remaining 36 user/plan/reasoning/agent-markdown tests
   stay residual), checked name by name against every
   prior codex_unit_test_*census*.ml and the verdicts
   registry: none was mapped before (exec_cell proper was
   claimed by support round 2 line D; history_cell aux by
   support round 1 line D), so gross = net new = 87 of
   7,407.  Lion four-way: pure semantic A 24, mock IO B 5
   (config/home harness mocked), snapshot golden D 58
   (golden format frozen, state/wording pinned), platform
   blocked C 0 (the windows-ignored yolo header arm runs
   on this Linux host, nothing skip-counted).  Dual
   caliber: A+B semantic pins 29 and D snapshot entries
   58 reported separately, never mixed.  Census alone
   does not reduce the residual; executable pins live in
   codex_unit_test_history_cell_main_render_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files = [ "src/history_cell/tests.rs" ]

let entries =
  [
    ("history_cell/tests.rs", 39, "connected_server_version_notice_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 67, "local_daemon_version_notice_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 131, "streaming_agent_tail_blank_line_uses_one_viewport_row", Pure_semantic);
    ("history_cell/tests.rs", 200, "raw_lines_from_source_preserves_explicit_blank_lines", Pure_semantic);
    ("history_cell/tests.rs", 211, "raw_lines_from_source_preserves_trailing_blank_but_not_trailing_newline", Pure_semantic);
    ("history_cell/tests.rs", 220, "source_backed_cells_render_raw_source_without_prefix_or_style", Pure_semantic);
    ("history_cell/tests.rs", 288, "proposed_plan_cell_renders_markdown_table", Snapshot_golden);
    ("history_cell/tests.rs", 313, "proposed_plan_cell_preserves_wrapped_table_web_links", Pure_semantic);
    ("history_cell/tests.rs", 335, "composite_cell_preserves_child_web_links", Pure_semantic);
    ("history_cell/tests.rs", 354, "empty_mcp_output_preserves_docs_hyperlink", Pure_semantic);
    ("history_cell/tests.rs", 405, "proposed_plan_cell_unwraps_markdown_fenced_table", Pure_semantic);
    ("history_cell/tests.rs", 425, "structured_tool_cell_renders_raw_plain_text_without_prefix_or_style", Pure_semantic);
    ("history_cell/tests.rs", 453, "delegated_message_list_spacing_in_scrollback_and_transcript", Snapshot_golden);
    ("history_cell/tests.rs", 474, "raw_mode_toggle_transcript_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 532, "image_generation_call_renders_saved_path", Pure_semantic);
    ("history_cell/tests.rs", 599, "unified_exec_interaction_cell_retains_detailed_input", Snapshot_golden);
    ("history_cell/tests.rs", 625, "unified_exec_interaction_cell_retains_detailed_wait", Pure_semantic);
    ("history_cell/tests.rs", 632, "final_message_separator_preserves_runtime_metrics_for_short_turns", Pure_semantic);
    ("history_cell/tests.rs", 680, "runtime_metrics_label_rounds_fractional_tbt_milliseconds", Snapshot_golden);
    ("history_cell/tests.rs", 691, "final_message_separator_includes_worked_label_after_one_minute", Pure_semantic);
    ("history_cell/tests.rs", 700, "ps_output_empty_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 707, "session_info_availability_nux_tooltip_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 725, "session_info_preserves_styled_tooltip_links", Mock_io);
    ("history_cell/tests.rs", 777, "session_info_first_event_only_commits_the_header", Mock_io);
    ("history_cell/tests.rs", 801, "session_info_hides_tooltips_when_disabled", Mock_io);
    ("history_cell/tests.rs", 821, "ps_output_multiline_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 845, "ps_output_multiline_long_command_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 855, "cyber_policy_error_event_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 862, "cyber_policy_error_event_astra_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 869, "cyber_policy_error_event_available_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 884, "safety_access_block_event_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 893, "cyber_policy_error_event_narrow_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 900, "ps_output_long_command_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 912, "ps_output_halfwidth_sound_marks_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 922, "ps_output_many_sessions_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 936, "ps_output_chunk_leading_whitespace_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 949, "error_event_oversized_input_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 958, "error_event_gateway_device_login_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 969, "error_event_bedrock_expired_signature_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 994, "mcp_tools_output_from_statuses_renders_status_only_servers", Snapshot_golden);
    ("history_cell/tests.rs", 1032, "mcp_tools_output_from_statuses_renders_verbose_inventory", Snapshot_golden);
    ("history_cell/tests.rs", 1086, "empty_agent_message_cell_transcript", Pure_semantic);
    ("history_cell/tests.rs", 1092, "prefixed_wrapped_history_cell_indents_wrapped_lines", Pure_semantic);
    ("history_cell/tests.rs", 1115, "prefixed_wrapped_history_cell_does_not_split_url_like_token", Pure_semantic);
    ("history_cell/tests.rs", 1131, "unified_exec_interaction_details_do_not_split_url_like_stdin_token", Pure_semantic);
    ("history_cell/tests.rs", 1147, "prefixed_wrapped_history_cell_height_matches_wrapped_rendering", Pure_semantic);
    ("history_cell/tests.rs", 1184, "unified_exec_interaction_details_wrap_long_input", Pure_semantic);
    ("history_cell/tests.rs", 1222, "web_search_history_cell_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1238, "standalone_unix_update_available_history_cell_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1247, "standalone_windows_update_available_history_cell_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1256, "pnpm_update_available_history_cell_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1265, "web_search_history_cell_without_detail_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1273, "web_search_history_cell_truncates", Pure_semantic);
    ("history_cell/tests.rs", 1292, "web_search_history_cell_short_query_does_not_wrap", Pure_semantic);
    ("history_cell/tests.rs", 1311, "web_search_history_cell_transcript_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1327, "active_mcp_tool_call_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1349, "code_mode_tool_call_uses_title_and_preserves_full_transcript", Snapshot_golden);
    ("history_cell/tests.rs", 1401, "code_mode_tool_call_preserves_failure_details", Snapshot_golden);
    ("history_cell/tests.rs", 1440, "mcp_inventory_loading_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1448, "mcp_inventory_loading_without_animations_is_stable", Pure_semantic);
    ("history_cell/tests.rs", 1458, "thread_recap_loading_without_animations_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1466, "completed_mcp_tool_call_success_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1497, "completed_mcp_tool_call_image_after_text_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1529, "completed_mcp_tool_call_accepts_data_url_image_blocks", Snapshot_golden);
    ("history_cell/tests.rs", 1559, "completed_mcp_tool_call_multiple_image_blocks_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1588, "completed_mcp_tool_call_error_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1612, "completed_mcp_tool_call_multiple_outputs_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1653, "completed_mcp_tool_call_wrapped_outputs_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1686, "completed_mcp_tool_call_multiple_outputs_inline_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 1720, "session_header_clamps_to_narrow_width", Snapshot_golden);
    ("history_cell/tests.rs", 1742, "session_header_indicates_yolo_mode", Snapshot_golden);
    ("history_cell/tests.rs", 1756, "session_header_truncates_halfwidth_directory", Snapshot_golden);
    ("history_cell/tests.rs", 1774, "yolo_mode_includes_managed_full_access_profiles", Pure_semantic);
    ("history_cell/tests.rs", 1787, "yolo_mode_excludes_external_sandbox_profiles", Pure_semantic);
    ("history_cell/tests.rs", 1799, "session_header_directory_center_truncates", Mock_io);
    ("history_cell/tests.rs", 1812, "session_header_directory_front_truncates_long_segment", Mock_io);
    ("history_cell/tests.rs", 1823, "coalesces_sequential_reads_within_one_call", Snapshot_golden);
    ("history_cell/tests.rs", 1864, "coalesces_reads_across_multiple_calls", Snapshot_golden);
    ("history_cell/tests.rs", 1917, "coalesced_reads_dedupe_names", Snapshot_golden);
    ("history_cell/tests.rs", 1954, "multiline_command_wraps_with_extra_indent_on_subsequent_lines", Snapshot_golden);
    ("history_cell/tests.rs", 1982, "single_line_command_compact_when_fits", Snapshot_golden);
    ("history_cell/tests.rs", 2005, "single_line_command_wraps_with_four_space_continuation", Snapshot_golden);
    ("history_cell/tests.rs", 2028, "single_line_command_over_highlight_limit_uses_plain_text_fallback", Snapshot_golden);
    ("history_cell/tests.rs", 2052, "multiline_command_without_wrap_uses_branch_then_eight_spaces", Snapshot_golden);
    ("history_cell/tests.rs", 2075, "multiline_command_both_lines_wrap_with_correct_prefixes", Snapshot_golden);
    ("history_cell/tests.rs", 2099, "stderr_tail_more_than_five_lines_snapshot", Snapshot_golden);
    ("history_cell/tests.rs", 2141, "ran_cell_multiline_with_stderr_snapshot", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 87
  && count Pure_semantic = 24
  && count Mock_io = 5
  && count Render_frame = 0
  && count Snapshot_golden = 58
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
