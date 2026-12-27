(* Unit-test surface, tui support round 8 line E census
   (2026-12-27).  Keymap/terminal/theme/statusline
   remainder cluster on the round-7 integrated base
   (registered 5,439, residual 1,968 of 7,407): contrast
   7 + resume-picker colour 5 + statusline picker 6 +
   terminal resume 5 + prompt style 3 + windows
   term-program 4 + windows colour-reply replay 8 +
   startup colour replay 4 + statusline provider 1 +
   tooltip keybinding 4 + OSC notifications 5 +
   alternate screen 11 + scrollback 8 + size monitor 7
   + analytics palette 6 + composer hints 4 = 88 gross,
   every name checked unclaimed against all prior
   codex_unit_test_*census*.ml, checks modules, the
   verdicts registry and COVERAGE at a47076b7 (the
   keymap/terminal/theme/statusline subdirectories proper
   were already registered in rounds 2/3/5/7; these are
   the remaining adjacent unclaimed clusters; the
   cfg(windows)-only terminal_probe/windows_tests.rs 9
   stay unclaimed platform arms, not fake-cleared).
   Lion four-way: Pure_semantic = A 32, Mock_io = B 41
   (channel/PTY/probe/process harness, assertions
   pinned), Snapshot_golden = D 14 (format frozen,
   state/wording pinned, never auto-accepted),
   Platform_blocked = C 1 (cfg(not(unix)) terminal-resume
   arm, skip-counted).  Dual caliber, never mixed: A+B
   semantic pins 73 versus D snapshot entries 14;
   73 + 14 = 87 net.  Census alone does not reduce the
   residual; executable pins live in
   codex_unit_test_terminal_theme_statusline_remainder_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/style/contrast_tests.rs";
    "src/resume_picker_color_tests.rs";
    "src/app/statusline_picker_tests.rs";
    "src/app/terminal_resume_tests.rs";
    "src/transcript_view/prompt_style_tests.rs";
    "src/terminal_capabilities/windows_term_program_tests.rs";
    "src/terminal_capabilities/terminal_probe/windows_replay_tests.rs";
    "tests/suite/startup_color_replay_tests.rs";
    "tests/suite/statusline_provider.rs";
    "src/tooltips/keybinding_tests.rs";
    "src/notifications/osc.rs";
    "src/tui/alternate_screen_tests.rs";
    "src/tui/scrollback_tests.rs";
    "src/tui/size_monitor_tests.rs";
    "src/analytics/activity_chart/palette_tests.rs";
    "src/app/composer_hints_tests.rs";
  ]

let entries =
  [
    ("src/style/contrast_tests.rs", 11, "painted_prompts_pair_known_colors_with_each_fill", Snapshot_golden);
    ("src/style/contrast_tests.rs", 54, "prompt_fallback_preserves_contrast_at_each_color_level", Pure_semantic);
    ("src/style/contrast_tests.rs", 75, "selection_text_stays_readable_after_palette_conversion", Pure_semantic);
    ("src/style/contrast_tests.rs", 115, "selection_uses_terminal_defaults_without_a_known_palette", Pure_semantic);
    ("src/style/contrast_tests.rs", 142, "foreground_meets_minimum_after_palette_conversion", Pure_semantic);
    ("src/style/contrast_tests.rs", 172, "shaded_surface_contrast_uses_its_rendered_palette_background", Pure_semantic);
    ("src/style/contrast_tests.rs", 197, "repeated_colors_follow_palette_changes_and_remain_bounded", Pure_semantic);
    ("src/resume_picker_color_tests.rs", 9, "thread_colors_and_selection_contrast_in_both_picker_layouts", Mock_io);
    ("src/resume_picker_color_tests.rs", 116, "loading_overlay_clears_inherited_selection_colors_and_reversal", Pure_semantic);
    ("src/resume_picker_color_tests.rs", 153, "compact_picker_keeps_metadata_and_labeled_primary_actions", Snapshot_golden);
    ("src/resume_picker_color_tests.rs", 241, "reversed_selection_overrides_thread_color", Snapshot_golden);
    ("src/resume_picker_color_tests.rs", 262, "narrow_toolbar_keeps_keyboard_focused_control_visible", Mock_io);
    ("src/app/statusline_picker_tests.rs", 40, "quick_second_enter_opens_the_statusline_picker_without_selecting", Mock_io);
    ("src/app/statusline_picker_tests.rs", 85, "statusline_create_is_ignored_after_dismissing_setup", Mock_io);
    ("src/app/statusline_picker_tests.rs", 111, "statusline_picker_disconnect_leaves_the_item_editor_open", Mock_io);
    ("src/app/statusline_picker_tests.rs", 147, "discovery_batch_keeps_the_highlight", Snapshot_golden);
    ("src/app/statusline_picker_tests.rs", 221, "discovery_only_starts_a_reader_on_explicit_selection", Mock_io);
    ("src/app/statusline_picker_tests.rs", 271, "discovery_shows_a_bounded_warning_without_rpc_details", Snapshot_golden);
    ("src/app/terminal_resume_tests.rs", 18, "restore_requires_the_default_codex_home", Pure_semantic);
    ("src/app/terminal_resume_tests.rs", 27, "resume_requires_platform_executable_checks", Platform_blocked);
    ("src/app/terminal_resume_tests.rs", 33, "validates_the_native_path_and_redacts_the_token", Mock_io);
    ("src/app/terminal_resume_tests.rs", 65, "saved_chat_switch_handoff_and_clear", Mock_io);
    ("src/app/terminal_resume_tests.rs", 132, "background_side_grants_withdraw_and_recheck_the_parent_record", Mock_io);
    ("src/transcript_view/prompt_style_tests.rs", 17, "visible_rows_fill_inherited_styles_without_painting_outside_the_viewport", Pure_semantic);
    ("src/transcript_view/prompt_style_tests.rs", 50, "prompt_margin_and_blank_background_survive_resize_without_changing_copy", Snapshot_golden);
    ("src/transcript_view/prompt_style_tests.rs", 110, "reserved_margin_uses_the_same_alignment_for_painting_and_selection", Pure_semantic);
    ("src/terminal_capabilities/windows_term_program_tests.rs", 13, "reads_term_program_only_from_successful_probe", Mock_io);
    ("src/terminal_capabilities/windows_term_program_tests.rs", 46, "failed_launch_is_unknown", Mock_io);
    ("src/terminal_capabilities/windows_term_program_tests.rs", 54, "times_out_and_reaps_running_probe", Mock_io);
    ("src/terminal_capabilities/windows_term_program_tests.rs", 78, "times_out_during_launch_and_reaps_child_when_launch_finishes", Mock_io);
    ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 18, "preserves_typeahead_before_between_and_after_terminal_color_replies", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 25, "preserves_unrelated_malformed_and_partial_osc_sequences", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 32, "preserves_terminal_color_response_that_exceeds_the_byte_limit", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 41, "finds_terminal_color_replies_after_unrelated_escape_sequences", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 48, "consumes_one_and_three_digit_terminal_color_replies", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 62, "preserves_complete_osc_looking_bracketed_paste", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 70, "preserves_unfinished_osc_looking_bracketed_paste", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 78, "parses_real_color_replies_around_bracketed_paste", Pure_semantic);
    ("tests/suite/startup_color_replay_tests.rs", 19, "startup_color_reply_completed_during_probe_preserves_input", Mock_io);
    ("tests/suite/startup_color_replay_tests.rs", 24, "startup_color_reply_completed_after_replay_preserves_input", Mock_io);
    ("tests/suite/startup_color_replay_tests.rs", 29, "startup_color_reply_started_after_probe_preserves_input", Mock_io);
    ("tests/suite/startup_color_replay_tests.rs", 34, "startup_color_reply_consumed_inside_paste_does_not_delay_escape", Mock_io);
    ("tests/suite/statusline_provider.rs", 47, "statusline_reads_the_selected_stdio_resource_on_the_displayed_thread", Mock_io);
    ("src/tooltips/keybinding_tests.rs", 8, "configured_shortcut_tips_render_at_narrow_width", Snapshot_golden);
    ("src/tooltips/keybinding_tests.rs", 72, "skips_unbound_or_invalid_placeholders", Pure_semantic);
    ("src/tooltips/keybinding_tests.rs", 97, "reasoning_tip_requires_both_bindings", Pure_semantic);
    ("src/tooltips/keybinding_tests.rs", 110, "subsequent_tips_reflect_remapped_bindings", Pure_semantic);
    ("src/notifications/osc.rs", 102, "post_notification_writes_plain_osc9_sequence", Pure_semantic);
    ("src/notifications/osc.rs", 120, "long_approval_in_ghostty_fits_the_notification_body", Pure_semantic);
    ("src/notifications/osc.rs", 145, "post_notification_writes_tmux_dcs_wrapped_osc9_sequence", Pure_semantic);
    ("src/notifications/osc.rs", 162, "post_notification_keeps_control_characters_out_of_osc9_body", Pure_semantic);
    ("src/notifications/osc.rs", 182, "osc777_sends_title_and_plain_text_body_directly_and_through_tmux", Snapshot_golden);
    ("src/tui/alternate_screen_tests.rs", 19, "refreshed_mouse_policy_applies_to_fullscreen_and_overlays", Mock_io);
    ("src/tui/alternate_screen_tests.rs", 103, "alternate_scroll_is_restored_across_handoff_and_exit", Mock_io);
    ("src/tui/alternate_screen_tests.rs", 136, "editor_handoff_balances_keyboard_stacks_if_editor_leaves_the_screen", Mock_io);
    ("src/tui/alternate_screen_tests.rs", 213, "emergency_restore_cleans_up_alternate_screen_overlays", Mock_io);
    ("src/tui/alternate_screen_tests.rs", 251, "cleanup_write_failure_does_not_pop_the_wrong_screen", Mock_io);
    ("src/tui/alternate_screen_tests.rs", 313, "owned_overlay_promotion_and_handoff_balance_both_keyboard_stacks", Mock_io);
    ("src/tui/alternate_screen_tests.rs", 378, "failed_mouse_encoding_setup_is_cleaned_up", Mock_io);
    ("src/tui/alternate_screen_tests.rs", 414, "failed_mouse_cleanup_still_leaves_owned_screen_and_remains_retryable", Mock_io);
    ("src/tui/alternate_screen_tests.rs", 464, "pager_capture_restores_picker_input_without_a_screen_transition", Mock_io);
    ("src/tui/alternate_screen_tests.rs", 528, "failed_pager_capture_setup_restores_requested_and_actual_picker_policy", Mock_io);
    ("src/tui/alternate_screen_tests.rs", 567, "identical_default_request_retries_after_failed_fallback_cleanup", Mock_io);
    ("src/tui/scrollback_tests.rs", 21, "windows_terminal_uses_full_screen_unless_zellij_is_active", Pure_semantic);
    ("src/tui/scrollback_tests.rs", 46, "zellij_only_uses_full_screen_insertion_for_terminal_wrapped_history", Pure_semantic);
    ("src/tui/scrollback_tests.rs", 59, "full_screen_history_insertion_preserves_terminal_scrollback", Mock_io);
    ("src/tui/scrollback_tests.rs", 119, "full_screen_viewport_growth_preserves_terminal_scrollback", Snapshot_golden);
    ("src/tui/scrollback_tests.rs", 177, "standard_viewport_growth_preserves_composer_and_cursor", Snapshot_golden);
    ("src/tui/scrollback_tests.rs", 254, "standard_viewport_growth_uses_scrollback_preserving_newlines", Snapshot_golden);
    ("src/tui/scrollback_tests.rs", 281, "standard_viewport_growth_with_one_history_row_preserves_scrollback", Mock_io);
    ("src/tui/scrollback_tests.rs", 310, "standard_viewport_growth_without_rows_is_cursor_neutral", Pure_semantic);
    ("src/tui/size_monitor_tests.rs", 106, "missed_resize_recovers_and_slow_query_does_not_block_input", Mock_io);
    ("src/tui/size_monitor_tests.rs", 159, "newer_resize_invalidates_in_flight_and_queued_samples", Mock_io);
    ("src/tui/size_monitor_tests.rs", 183, "unchanged_invalid_and_failed_samples_do_not_redraw", Mock_io);
    ("src/tui/size_monitor_tests.rs", 203, "mouse_change_wakes_idle_screen_and_ignores_stale_or_failed_probes", Mock_io);
    ("src/tui/size_monitor_tests.rs", 231, "terminal_handoff_pauses_queries_and_discards_old_results", Mock_io);
    ("src/tui/size_monitor_tests.rs", 256, "drop_does_not_wait_for_a_blocked_query_or_start_another", Mock_io);
    ("src/tui/size_monitor_tests.rs", 277, "monitor_requires_tmux_detection", Mock_io);
    ("src/analytics/activity_chart/palette_tests.rs", 6, "current_palette_uses_effective_terminal_color_level", Snapshot_golden);
    ("src/analytics/activity_chart/palette_tests.rs", 34, "truecolor_palette_blends_theme_accent_against_dark_background", Pure_semantic);
    ("src/analytics/activity_chart/palette_tests.rs", 65, "truecolor_palette_blends_empty_cell_for_light_background", Pure_semantic);
    ("src/analytics/activity_chart/palette_tests.rs", 88, "ansi16_palette_uses_theme_accent_without_green_fallback", Pure_semantic);
    ("src/analytics/activity_chart/palette_tests.rs", 106, "non_rgb_theme_accent_remains_active_fallback", Pure_semantic);
    ("src/analytics/activity_chart/palette_tests.rs", 128, "missing_terminal_colors_use_theme_accent_fallback", Pure_semantic);
    ("src/app/composer_hints_tests.rs", 19, "usage_notice_preserves_composer_geometry_on_recovery", Snapshot_golden);
    ("src/app/composer_hints_tests.rs", 128, "usage_notice_yields_to_interactions_and_blocking_banners", Mock_io);
    ("src/app/composer_hints_tests.rs", 179, "escape_closes_shortcut_help_before_transcript_backtracking", Snapshot_golden);
    ("src/app/composer_hints_tests.rs", 246, "shortcut_guide_yields_modifier_input_after_paste", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 88
  && count Pure_semantic = 33
  && count Mock_io = 40
  && count Render_frame = 0
  && count Snapshot_golden = 14
  && count Platform_blocked = 1
  && skipped_platform_blocked = 1
