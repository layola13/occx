(* Unit-test surface, tui support round 2 line D census
   (tools line supporting tui, 2026-12-27).  Diff /
   exec-cell / git-diff render cluster: diff_render 45
   + exec_cell live_output 8 + exec_cell render 14 +
   exec_cell transcript 1 + get_git_diff 12 = 80 of
   the 7,407 denominator.  Checked by name against
   every prior codex_unit_test_*census*.ml and
   codex_unit_test_verdicts: none of these 80 names
   was mapped before (history_transcript_aux 86 in
   particular shares no name), so gross = net new 80.
   Lion four-way: Pure_semantic = A (48), Mock_io =
   B (12, fake git runner / tempdir harness mocked,
   command argv/env/metadata and result assembly
   pinned), Snapshot_golden = D (20, golden format
   frozen, state/wording pinned), Platform_blocked =
   C (0: cfg(windows) arms in display_path /
   hooks-path are data branches simulated on Linux,
   nothing skip-counted, nothing fake-cleared).
   Dual caliber: A+B semantic pins (60) and D
   snapshot entries (20) reported separately, never
   mixed.  Census alone does not reduce the residual;
   executable pins live in
   codex_unit_test_diff_exec_render_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/diff_render.rs";
    "src/exec_cell/live_output_tests.rs";
    "src/exec_cell/render.rs";
    "src/exec_cell/transcript_tests.rs";
    "src/get_git_diff.rs" ]

let entries =
  [
    ("diff_render.rs", 1277, "syntax_colors_follow_the_actual_diff_background", Snapshot_golden);
    ("diff_render.rs", 1332, "ansi16_add_style_uses_foreground_only", Pure_semantic);
    ("diff_render.rs", 1343, "ansi16_del_style_uses_foreground_only", Pure_semantic);
    ("diff_render.rs", 1354, "ansi16_sign_styles_use_foreground_only", Pure_semantic);
    ("diff_render.rs", 1504, "display_path_prefers_cwd_without_git_repo", Pure_semantic);
    ("diff_render.rs", 1524, "ui_snapshot_wrap_behavior_insert", Snapshot_golden);
    ("diff_render.rs", 1548, "ui_snapshot_apply_update_block", Snapshot_golden);
    ("diff_render.rs", 1573, "ui_snapshot_apply_update_with_rename_block", Snapshot_golden);
    ("diff_render.rs", 1598, "ui_snapshot_apply_multiple_files_block", Snapshot_golden);
    ("diff_render.rs", 1631, "ui_snapshot_apply_add_block", Snapshot_golden);
    ("diff_render.rs", 1657, "ui_snapshot_apply_delete_block", Snapshot_golden);
    ("diff_render.rs", 1676, "ui_snapshot_apply_update_block_wraps_long_lines", Snapshot_golden);
    ("diff_render.rs", 1703, "ui_snapshot_apply_update_block_wraps_long_lines_text", Snapshot_golden);
    ("diff_render.rs", 1724, "ui_snapshot_apply_update_block_line_numbers_three_digits_text", Snapshot_golden);
    ("diff_render.rs", 1751, "ui_snapshot_apply_update_block_relativizes_path", Snapshot_golden);
    ("diff_render.rs", 1780, "ui_snapshot_syntax_highlighted_insert_wraps", Snapshot_golden);
    ("diff_render.rs", 1831, "ui_snapshot_diff_gallery_80x24", Snapshot_golden);
    ("diff_render.rs", 1836, "ui_snapshot_diff_gallery_94x35", Snapshot_golden);
    ("diff_render.rs", 1841, "ui_snapshot_diff_gallery_120x40", Snapshot_golden);
    ("diff_render.rs", 1850, "ui_snapshot_ansi16_insert_delete_no_background", Snapshot_golden);
    ("diff_render.rs", 1891, "truecolor_dark_theme_uses_configured_backgrounds", Pure_semantic);
    ("diff_render.rs", 1925, "ansi256_dark_theme_uses_distinct_add_and_delete_backgrounds", Pure_semantic);
    ("diff_render.rs", 1954, "theme_scope_backgrounds_override_truecolor_fallback_when_available", Pure_semantic);
    ("diff_render.rs", 1974, "explicit_default_scope_disables_only_its_diff_fill", Pure_semantic);
    ("diff_render.rs", 2005, "theme_scope_backgrounds_quantize_to_ansi256", Pure_semantic);
    ("diff_render.rs", 2025, "ui_snapshot_theme_scope_background_resolution", Snapshot_golden);
    ("diff_render.rs", 2043, "ansi16_disables_line_and_gutter_backgrounds", Pure_semantic);
    ("diff_render.rs", 2093, "light_truecolor_theme_uses_readable_gutter_and_line_backgrounds", Pure_semantic);
    ("diff_render.rs", 2131, "light_theme_wrapped_lines_keep_number_gutter_contrast", Pure_semantic);
    ("diff_render.rs", 2169, "add_diff_uses_path_extension_for_highlighting", Pure_semantic);
    ("diff_render.rs", 2199, "cpp_module_extensions_use_cpp_highlighting", Pure_semantic);
    ("diff_render.rs", 2244, "unknown_extension_falls_back_without_syntax_highlighting", Pure_semantic);
    ("diff_render.rs", 2262, "delete_diff_uses_path_extension_for_highlighting", Pure_semantic);
    ("diff_render.rs", 2292, "detect_lang_for_common_paths", Pure_semantic);
    ("diff_render.rs", 2304, "wrap_styled_spans_single_line", Pure_semantic);
    ("diff_render.rs", 2312, "wrap_styled_spans_splits_long_content", Pure_semantic);
    ("diff_render.rs", 2325, "wrap_styled_spans_flushes_at_span_boundary", Pure_semantic);
    ("diff_render.rs", 2350, "wrap_styled_spans_preserves_styles", Pure_semantic);
    ("diff_render.rs", 2364, "wrap_styled_spans_tabs_have_visible_width", Pure_semantic);
    ("diff_render.rs", 2380, "wrap_styled_spans_wraps_before_first_overflowing_char", Pure_semantic);
    ("diff_render.rs", 2409, "fallback_wrapping_uses_display_width_for_tabs_and_wide_chars", Pure_semantic);
    ("diff_render.rs", 2430, "large_update_diff_skips_highlighting", Pure_semantic);
    ("diff_render.rs", 2477, "compact_changes_keep_relative_paths_and_exact_references", Pure_semantic);
    ("diff_render.rs", 2493, "rename_diff_uses_destination_extension_for_highlighting", Pure_semantic);
    ("diff_render.rs", 2531, "update_diff_preserves_multiline_highlight_state_within_hunk", Pure_semantic);
    ("exec_cell/live_output_tests.rs", 9, "keeps_all_short_lines_and_chunk_boundaries_within_the_live_byte_budget", Pure_semantic);
    ("exec_cell/live_output_tests.rs", 32, "switches_to_bounded_storage_after_the_byte_budget_and_preserves_split_crlf", Pure_semantic);
    ("exec_cell/live_output_tests.rs", 70, "truncated_ansi_sequence_does_not_hide_the_retained_tail", Pure_semantic);
    ("exec_cell/live_output_tests.rs", 92, "bounds_long_no_newline_output_and_preserves_utf8_head_and_tail", Pure_semantic);
    ("exec_cell/live_output_tests.rs", 116, "retained_output_stays_within_the_live_byte_budget", Pure_semantic);
    ("exec_cell/live_output_tests.rs", 138, "progress_redraws_agree_across_chunks_and_the_live_byte_limit", Pure_semantic);
    ("exec_cell/live_output_tests.rs", 173, "overwritten_colors_do_not_consume_the_preview_budget", Pure_semantic);
    ("exec_cell/live_output_tests.rs", 192, "long_redraw_overwrites_columns_before_abbreviating_the_row", Pure_semantic);
    ("exec_cell/render.rs", 911, "user_shell_output_is_limited_by_screen_lines", Pure_semantic);
    ("exec_cell/render.rs", 1012, "truncate_lines_middle_keeps_omitted_count_in_line_units", Pure_semantic);
    ("exec_cell/render.rs", 1044, "output_lines_ellipsis_includes_transcript_hint", Pure_semantic);
    ("exec_cell/render.rs", 1071, "output_lines_handles_newline_dense_output_without_materializing_every_line", Pure_semantic);
    ("exec_cell/render.rs", 1089, "streamed_output_renders_head_tail_previews", Pure_semantic);
    ("exec_cell/render.rs", 1136, "truncated_live_output_preview_and_transcript_snapshot", Snapshot_golden);
    ("exec_cell/render.rs", 1164, "powershell_skill_read_snapshot", Snapshot_golden);
    ("exec_cell/render.rs", 1192, "command_truncation_ellipsis_does_not_include_transcript_hint", Pure_semantic);
    ("exec_cell/render.rs", 1217, "truncate_lines_middle_does_not_truncate_blank_prefixed_output_lines", Pure_semantic);
    ("exec_cell/render.rs", 1234, "command_display_does_not_split_long_url_token", Pure_semantic);
    ("exec_cell/render.rs", 1268, "active_command_without_animations_is_stable", Pure_semantic);
    ("exec_cell/render.rs", 1297, "exploring_display_does_not_split_long_url_like_search_query", Pure_semantic);
    ("exec_cell/render.rs", 1337, "output_display_does_not_split_long_url_like_token_without_scheme", Pure_semantic);
    ("exec_cell/render.rs", 1371, "transcript_view_renders_wrapped_url_like_rows_without_clipping", Pure_semantic);
    ("exec_cell/transcript_tests.rs", 34, "raw_grouped_history_retains_terminal_input_and_omits_reasoning", Snapshot_golden);
    ("get_git_diff.rs", 365, "diff_profile_after_live_reattachment", Mock_io);
    ("get_git_diff.rs", 431, "get_git_diff_returns_not_git_for_non_git_cwd", Mock_io);
    ("get_git_diff.rs", 448, "get_git_diff_preserves_profiled_worktree_discovery_errors", Mock_io);
    ("get_git_diff.rs", 467, "get_git_diff_disables_helpers_for_tracked_and_untracked_diffs", Mock_io);
    ("get_git_diff.rs", 575, "get_git_diff_preserves_builtin_fsmonitor_for_diff_workflow", Mock_io);
    ("get_git_diff.rs", 675, "get_git_diff_accepts_diff_exit_code_one", Mock_io);
    ("get_git_diff.rs", 736, "get_git_diff_rejects_unexpected_git_diff_status", Mock_io);
    ("get_git_diff.rs", 802, "staged_changes_remain_visible_when_reversed_in_the_working_tree", Mock_io);
    ("get_git_diff.rs", 837, "subdirectory_diff_matches_worktree_root", Mock_io);
    ("get_git_diff.rs", 900, "get_git_diff_does_not_fetch_missing_blobs", Mock_io);
    ("get_git_diff.rs", 928, "get_git_diff_does_not_execute_configured_filters_fsmonitor_or_hooks", Mock_io);
    ("get_git_diff.rs", 1017, "get_git_diff_does_not_execute_helpers_while_checking_dirty_submodules", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 80
  && count Pure_semantic = 48
  && count Mock_io = 12
  && count Render_frame = 0
  && count Snapshot_golden = 20
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
