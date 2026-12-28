(* Unit-test surface, tui support round 2 F-line census
   (original tui line, 2026-12-27).  Terminal /
   custom_terminal / theme / statusline / streaming-adjacent
   text rendering foundations: custom_terminal 15 +
   cursor 8 + shading 4 + terminal_capabilities 7 +
   terminal_identity 4 + tmux 6 + tmux_clipboard 4 +
   terminal_hyperlinks 5 + terminal_title 6 +
   terminal_palette 2 + theme_picker 9 + model themes 1 +
   statusline_reader 16 + width 5 + clock_format 4
   = 96 gross of the 7,407 denominator.  Checked by name
   against every codex_unit_test_*census*.ml and
   codex_unit_test_verdicts.ml at 122098bc: none of the
   96 was mapped before (keymap_setup_chords and
   resume_picker_startup_draft excluded; no overlap with
   the D-line history/exec/diff/markdown cluster).
   Lion four-way: Pure_semantic = A 44, Mock_io = B 34
   (capture backend / env / probe / channel / clock
   harness), Snapshot_golden = D 17 (frame/golden
   entries pinned on state/wording only, golden format
   frozen, never auto-accepted), Platform_blocked = C 1
   (cfg(target_os = "macos") pty size test, skip-counted,
   not fake-cleared).  Dual caliber: A+B semantic pins
   78 and D snapshot entries 17 reported separately,
   never mixed; net new registered 95 after the blocked
   arm.  Census alone does not reduce the residual;
   executable pins live in
   codex_unit_test_terminal_theme_statusline_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/custom_terminal.rs";
    "src/custom_terminal/tests/cursor_tests.rs";
    "src/custom_terminal/tests/shading_tests.rs";
    "src/terminal_capabilities_tests.rs";
    "src/terminal_capabilities/terminal_identity_tests.rs";
    "src/terminal_capabilities/tmux_tests.rs";
    "src/terminal_capabilities/tmux_clipboard_tests.rs";
    "src/terminal_hyperlinks_tests.rs";
    "src/terminal_title.rs";
    "src/terminal_palette.rs";
    "src/theme_picker.rs";
    "src/theme_picker_model_tests.rs";
    "src/chatwidget/statusline_reader_tests.rs";
    "src/width.rs";
    "src/clock_format_tests.rs";
  ]

let entries =
  [
    ("custom_terminal.rs", 1133, "transcript_images_survive_unrelated_redraws_and_are_removed_for_overlays", Snapshot_golden);
    ("custom_terminal.rs", 1221, "native_kitty_moves_an_image_without_resending_other_visible_images", Mock_io);
    ("custom_terminal.rs", 1366, "invalidate_viewport_repaints_default_style_spaces_over_stale_terminal_cells", Snapshot_golden);
    ("custom_terminal.rs", 1408, "leaving_alternate_screen_repaints_restored_inline_viewport", Snapshot_golden);
    ("custom_terminal.rs", 1482, "terminal_size_tracks_pty_resizes_and_falls_back_for_non_terminals", Platform_blocked);
    ("custom_terminal.rs", 1535, "ordinary_redraws_with_known_size_do_not_query_backend_size", Mock_io);
    ("custom_terminal.rs", 1557, "resize_draw_applies_event_dimensions_without_querying_backend_size", Snapshot_golden);
    ("custom_terminal.rs", 1602, "diff_buffers_only_updates_changed_cells_when_row_tails_are_unchanged", Pure_semantic);
    ("custom_terminal.rs", 1624, "diff_buffers_does_not_emit_clear_to_end_for_full_width_row", Pure_semantic);
    ("custom_terminal.rs", 1652, "diff_buffers_clear_to_end_starts_after_wide_char", Snapshot_golden);
    ("custom_terminal.rs", 1682, "terminal_draw_coalesces_wrapped_hyperlink_output", Mock_io);
    ("custom_terminal.rs", 1717, "diff_buffers_emits_always_update_cells", Pure_semantic);
    ("custom_terminal.rs", 1739, "diff_buffers_clears_styled_trailing_cell_replaced_by_forced_width_cell", Pure_semantic);
    ("custom_terminal.rs", 1769, "terminal_draw_moves_cursor_before_showing_it", Snapshot_golden);
    ("custom_terminal.rs", 1803, "reset_cursor_style_emits_default_user_shape", Mock_io);
    ("custom_terminal/tests/cursor_tests.rs", 8, "message_text_survives_a_double_width_bullet", Snapshot_golden);
    ("custom_terminal/tests/cursor_tests.rs", 44, "emoji_redraw_keeps_sidebar_titles_and_resize_guides_in_their_columns", Snapshot_golden);
    ("custom_terminal/tests/cursor_tests.rs", 82, "terminal_draw_keeps_intermediate_cursor_positions_hidden", Mock_io);
    ("custom_terminal/tests/cursor_tests.rs", 136, "terminal_draw_repaints_the_cursor_anchor_only_when_its_style_needs_restoring", Mock_io);
    ("custom_terminal/tests/cursor_tests.rs", 171, "terminal_draw_repairs_styled_anchor_on_cursor_only_frames", Snapshot_golden);
    ("custom_terminal/tests/cursor_tests.rs", 219, "terminal_draw_repairs_owned_wide_hyperlink_after_skipped_glyphs", Snapshot_golden);
    ("custom_terminal/tests/cursor_tests.rs", 250, "terminal_draw_repairs_single_column_without_scrolling", Snapshot_golden);
    ("custom_terminal/tests/cursor_tests.rs", 284, "terminal_draw_omits_cursor_style_without_an_owned_glyph", Mock_io);
    ("custom_terminal/tests/shading_tests.rs", 9, "shaded_spaces_survive_narrowing_a_shaded_row", Snapshot_golden);
    ("custom_terminal/tests/shading_tests.rs", 38, "scrolling_a_shaded_heading_over_a_wide_glyph_repaints_the_exposed_space", Pure_semantic);
    ("custom_terminal/tests/shading_tests.rs", 64, "wide_overlap_repaints_each_exposed_styled_space", Pure_semantic);
    ("custom_terminal/tests/shading_tests.rs", 88, "wide_overlap_does_not_repaint_inside_the_next_glyph", Pure_semantic);
    ("terminal_capabilities_tests.rs", 12, "ambiguous_width_requires_a_direct_console_and_a_complete_measurement", Pure_semantic);
    ("terminal_capabilities_tests.rs", 35, "program_resume_does_not_require_a_known_terminal_brand", Pure_semantic);
    ("terminal_capabilities_tests.rs", 52, "live_palette_requires_a_supported_direct_local_terminal", Pure_semantic);
    ("terminal_capabilities_tests.rs", 98, "wsl_image_hint_avoids_altgr_when_the_terminal_probe_is_inconclusive", Pure_semantic);
    ("terminal_capabilities_tests.rs", 115, "macos_wezterm_falls_back_for_files_only", Pure_semantic);
    ("terminal_capabilities_tests.rs", 131, "desktop_and_file_links_follow_the_current_pane", Mock_io);
    ("terminal_capabilities_tests.rs", 261, "hc_clipboard_routing", Mock_io);
    ("terminal_capabilities/terminal_identity_tests.rs", 8, "distinguishes_the_native_terminal_replies", Pure_semantic);
    ("terminal_capabilities/terminal_identity_tests.rs", 40, "vte_keeps_fullscreen_with_forwarded_x11", Pure_semantic);
    ("terminal_capabilities/terminal_identity_tests.rs", 64, "unrelated_csi_replies_cannot_consume_typed_text_as_device_attributes", Pure_semantic);
    ("terminal_capabilities/terminal_identity_tests.rs", 75, "identity_waits_for_complete_replies_and_ignores_pasted_signatures", Pure_semantic);
    ("terminal_capabilities/tmux_tests.rs", 8, "completed_probe_returns_stdout", Mock_io);
    ("terminal_capabilities/tmux_tests.rs", 23, "hanging_probe_times_out_and_reaps_child", Mock_io);
    ("terminal_capabilities/tmux_tests.rs", 59, "completed_probe_does_not_wait_for_descendant_holding_stdout", Mock_io);
    ("terminal_capabilities/tmux_tests.rs", 82, "input_probe_targets_the_containing_pane_and_only_disables_confirmed_mouse_off", Mock_io);
    ("terminal_capabilities/tmux_tests.rs", 115, "visible_only_passthrough_disables_kitty_previews", Mock_io);
    ("terminal_capabilities/tmux_tests.rs", 123, "keyboard_fallback_preserves_confirmed_mouse_policy_without_guessing_on_failure", Mock_io);
    ("terminal_capabilities/tmux_clipboard_tests.rs", 7, "tmux_clipboard_copy_ready_accepts_forwarding_configuration", Mock_io);
    ("terminal_capabilities/tmux_clipboard_tests.rs", 21, "tmux_clipboard_copy_ready_rejects_disabled_forwarding", Mock_io);
    ("terminal_capabilities/tmux_clipboard_tests.rs", 35, "tmux_clipboard_target_requires_nonempty_ms_capability", Mock_io);
    ("terminal_capabilities/tmux_clipboard_tests.rs", 54, "tmux_clipboard_target_rejects_no_attached_client", Snapshot_golden);
    ("terminal_hyperlinks_tests.rs", 5, "oversized_destinations_remain_plain_text", Pure_semantic);
    ("terminal_hyperlinks_tests.rs", 33, "discovers_many_web_urls_with_incremental_columns", Pure_semantic);
    ("terminal_hyperlinks_tests.rs", 47, "trims_long_runs_of_unmatched_closing_delimiters", Pure_semantic);
    ("terminal_hyperlinks_tests.rs", 60, "decorated_hyperlinks_preserve_joined_emoji_columns", Pure_semantic);
    ("terminal_hyperlinks_tests.rs", 73, "source_wrapping_clips_a_cursor_sentinel_at_the_input_boundary", Pure_semantic);
    ("terminal_title.rs", 218, "sanitizes_terminal_title", Pure_semantic);
    ("terminal_title.rs", 227, "strips_invisible_format_chars_from_terminal_title", Pure_semantic);
    ("terminal_title.rs", 236, "truncates_terminal_title", Pure_semantic);
    ("terminal_title.rs", 243, "truncation_prefers_visible_char_over_pending_space", Pure_semantic);
    ("terminal_title.rs", 251, "writes_osc_title_with_bel_terminator", Pure_semantic);
    ("terminal_title.rs", 260, "screen_title_stays_ascii_across_activity_and_user_named_fields", Snapshot_golden);
    ("terminal_palette.rs", 506, "best_color_uses_truecolor_without_quantization", Pure_semantic);
    ("terminal_palette.rs", 514, "best_color_resets_for_ansi16", Pure_semantic);
    ("theme_picker.rs", 470, "theme_picker_uses_half_width_with_stacked_fallback_preview", Pure_semantic);
    ("theme_picker.rs", 480, "theme_picker_items_include_search_values_for_preview_mapping", Pure_semantic);
    ("theme_picker.rs", 491, "wide_preview_renders_all_lines_with_vertical_center_and_left_inset", Snapshot_golden);
    ("theme_picker.rs", 541, "narrow_preview_renders_single_add_and_single_remove_in_four_lines", Snapshot_golden);
    ("theme_picker.rs", 571, "subtitle_uses_tilde_path_when_codex_home_under_home_directory", Pure_semantic);
    ("theme_picker.rs", 582, "subtitle_falls_back_when_tilde_path_subtitle_is_too_wide", Pure_semantic);
    ("theme_picker.rs", 593, "subtitle_falls_back_to_preview_instructions_without_tilde_path", Pure_semantic);
    ("theme_picker.rs", 600, "subtitle_falls_back_for_94_column_terminal_side_by_side_layout", Pure_semantic);
    ("theme_picker.rs", 610, "unavailable_configured_theme_falls_back_to_configured_or_default_selection", Pure_semantic);
    ("theme_picker_model_tests.rs", 9, "model_theme_files_preview_select_and_restore", Snapshot_golden);
    ("chatwidget/statusline_reader_tests.rs", 29, "statusline_resource_requires_one_matching_json_text_item", Pure_semantic);
    ("chatwidget/statusline_reader_tests.rs", 78, "custom_statusline_requests_headline_and_billing_with_no_native_items", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 104, "statusline_reader_waits_for_the_displayed_thread_and_keeps_its_result", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 360, "statusline_debounces_changed_input_and_refreshes_unchanged_input", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 403, "statusline_invalid_content_stops_immediately", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 428, "statusline_transport_error_stops_immediately", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 451, "statusline_retries_server_errors_with_the_latest_input", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 483, "statusline_returning_to_a_thread_fetches_fresh_state_and_discards_its_old_reply", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 519, "statusline_deadline_wins_when_a_late_reply_is_already_queued", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 536, "statusline_hung_read_is_not_retried_while_outstanding", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 560, "statusline_timeouts_retry_after_late_replies_during_backoff", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 599, "statusline_startup_timeout_stops_before_the_first_read", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 625, "statusline_hung_retry_reports_the_remaining_startup_deadline", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 652, "statusline_uses_builtin_in_cloud_and_resumes_the_saved_provider_on_return", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 679, "statusline_changing_provider_or_reconnecting_discards_the_previous_read", Mock_io);
    ("chatwidget/statusline_reader_tests.rs", 737, "statusline_explicit_reselection_restarts_a_failed_reader", Mock_io);
    ("width.rs", 141, "display_width_matches_ratatui_halfwidth_sound_marks_without_overflow", Pure_semantic);
    ("width.rs", 152, "ambiguous_width_counts_the_extra_cells_and_native_history_wrap_gaps", Pure_semantic);
    ("width.rs", 166, "narrow_characters_in_a_cluster_can_straddle_the_right_edge", Pure_semantic);
    ("width.rs", 177, "usable_content_width_returns_none_when_reserved_exhausts_width", Pure_semantic);
    ("width.rs", 197, "usable_content_width_u16_matches_usize_variant", Pure_semantic);
    ("clock_format_tests.rs", 7, "time_locale_uses_first_nonempty_setting", Pure_semantic);
    ("clock_format_tests.rs", 35, "standard_locales_and_unavailable_locales", Mock_io);
    ("clock_format_tests.rs", 54, "strftime_hour_fields_determine_the_clock", Pure_semantic);
    ("clock_format_tests.rs", 78, "native_patterns_ignore_literals_and_use_the_first_alternative", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 96
  && count Pure_semantic = 44
  && count Mock_io = 34
  && count Render_frame = 0
  && count Snapshot_golden = 17
  && count Platform_blocked = 1
  && skipped_platform_blocked = 1
