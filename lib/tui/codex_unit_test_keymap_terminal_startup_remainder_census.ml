(* Unit-test surface, tui support round 10 line F
   (2026-12-28).  Keymap/terminal/theme/statusline/
   resume/startup remainder cluster on the round-9
   integrated base (registered 6,454, residual 953 of
   7,407): 88 gross, checked name by name against
   COVERAGE.md, DIFFERENTIAL_SCAN_VERDICTS.md, every
   prior census, checks module and the verdicts
   registry (none of these names was census- or
   pin-registered; neighbouring status_line_setup/
   title_setup/startup_submission/mcp_startup clusters
   were already claimed and are not re-claimed).
   Lion four-way: Pure_semantic = A, Mock_io = B
   (console flags / PTY palette harness / tmux / clock
   mocked, assertions pinned), Snapshot_golden = D
   (frame/golden format frozen, state/wording pinned,
   never auto-accepted), Platform_blocked = C (3
   PTY-child arms, frozen and skip-counted, not
   fake-cleared).  Census alone does not reduce the
   residual; executable pins live in
   codex_unit_test_keymap_terminal_startup_remainder_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let entries =
  [
    ("src/tui/windows_input_session_tests.rs", 53, "exit_restores_reporting_for_the_original_input_reader", Mock_io);
    ("src/tui/windows_input_session_tests.rs", 69, "repeated_setup_keeps_the_first_settings_until_release", Mock_io);
    ("src/tui/windows_input_session_tests.rs", 94, "failed_picker_reactivation_rolls_back_the_first_reporting_target", Mock_io);
    ("src/tui/windows_input_session_tests.rs", 121, "native_session_does_not_change_unprobed_reporting", Mock_io);
    ("src/tui/windows_input_session_tests.rs", 139, "late_poll_does_not_restore_mouse_capture_as_the_parent_mode", Mock_io);
    ("src/tui/windows_input_session_tests.rs", 160, "failed_console_restore_still_restores_reporting_once", Mock_io);
    ("src/tui/windows_input_session_tests.rs", 178, "picker_reentry_keeps_original_modes_after_both_restores_fail", Mock_io);
    ("src/tui/windows_input_session_tests.rs", 216, "failed_reactivation_keeps_modifier_reports_until_the_next_editor", Mock_io);
    ("src/tui/windows_input_session_tests.rs", 266, "incomplete_cleanup_rechecks_vt_after_mouse_release", Mock_io);
    ("src/tui/windows_input_session_tests.rs", 294, "failed_enable_rollback_is_retried_without_selecting_framed_input", Mock_io);
    ("src/tui/windows_input_session_tests.rs", 311, "failed_enable_flush_restores_the_probed_mode_before_returning", Mock_io);
    ("src/tui/windows_input_session_tests.rs", 328, "rolled_back_enabled_reports_are_suspended_for_the_next_editor", Mock_io);
    ("tests/suite/focus_palette.rs", 47, "startup_finishes_when_launcher_restores_blocking_input", Mock_io);
    ("tests/suite/focus_palette.rs", 77, "focus_gained_with_unanswered_palette_queries_preserves_immediate_input", Mock_io);
    ("tests/suite/focus_palette.rs", 102, "idle_focus_loss_does_not_write_to_the_terminal", Mock_io);
    ("tests/suite/focus_palette.rs", 156, "interactive_startup_honors_codex_home_symlink_opt_out", Mock_io);
    ("tests/suite/focus_palette.rs", 262, "default_owned_screen_entry_paints_before_sync_ends_and_exit_clears_inline_draft", Mock_io);
    ("tests/suite/focus_palette.rs", 333, "quit_drains_mouse_reports_when_startup_da1_is_late", Mock_io);
    ("tests/suite/focus_palette.rs", 396, "fullscreen_transcript_can_opt_out_to_terminal_scrollback", Mock_io);
    ("tests/suite/focus_palette.rs", 831, "ctrl_c_exits_startup_directory_trust", Mock_io);
    ("tests/suite/focus_palette.rs", 851, "ctrl_c_interrupts_embedded_storage_reopen_after_trust", Mock_io);
    ("tests/suite/focus_palette.rs", 895, "no_daemon_skips_startup_and_discovery", Mock_io);
    ("tests/suite/focus_palette.rs", 948, "resume_shows_loading_until_connection_fails", Snapshot_golden);
    ("tests/suite/focus_palette.rs", 970, "auto_daemon_start_failure_exits_with_manual_fallback_hint", Snapshot_golden);
    ("tests/suite/live_palette_tests.rs", 96, "orca_disabled_mode_completes_a_focus_refresh", Mock_io);
    ("tests/suite/live_palette_tests.rs", 110, "orca_screen_transition_retires_the_previous_query", Mock_io);
    ("tests/suite/live_palette_tests.rs", 146, "orca_editor_before_refocus_needs_no_palette_reply", Mock_io);
    ("tests/suite/live_palette_tests.rs", 159, "orca_refocus_refreshes_without_owning_a_subscription", Mock_io);
    ("tests/suite/live_palette_tests.rs", 214, "idle_draft_and_editor_return_use_fresh_colors", Mock_io);
    ("tests/suite/live_palette_tests.rs", 278, "lost_initial_probe_retries_on_refocus", Mock_io);
    ("tests/suite/live_palette_tests.rs", 294, "focus_regain_refreshes_an_idle_draft_without_a_theme_notice", Mock_io);
    ("tests/suite/live_palette_tests.rs", 323, "inherited_subscription_is_left_to_its_owner", Mock_io);
    ("tests/suite/live_palette_tests.rs", 338, "lost_handoff_reply_recovers_theme_updates_before_editor_retry", Mock_io);
    ("tests/suite/live_palette_tests.rs", 381, "suspend_timeout_preserves_the_draft_and_retries_the_marker_on_exit", Snapshot_golden);
    ("tests/suite/live_palette_tests.rs", 386, "editor_timeout_preserves_the_draft_and_retries_the_marker_on_exit", Snapshot_golden);
    ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 50, "preserves_typeahead_records_and_modifier_state_around_color_responses", Mock_io);
    ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 78, "preserves_focus_unicode_and_key_release_console_records", Mock_io);
    ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 111, "preserves_fifo_order_when_later_console_records_are_buffered", Mock_io);
    ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 138, "preserves_osc_looking_bracketed_paste_records", Mock_io);
    ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 149, "preserves_every_record_when_no_valid_color_response_arrives", Mock_io);
    ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 157, "decodes_console_color_attribute_indices", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 168, "decodes_console_color_intensity_indices", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 179, "decodes_console_color_ref_byte_order", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 194, "ignores_reverse_video_when_decoding_default_colors", Pure_semantic);
    ("src/tui/windows_key_sequence_tests.rs", 29, "repeated_mappings_decode_with_or_without_key_releases", Pure_semantic);
    ("src/tui/windows_key_sequence_tests.rs", 52, "fragmented_mapping_waits_without_leaking_escape", Mock_io);
    ("src/tui/windows_key_sequence_tests.rs", 69, "delayed_poll_consumes_queued_suffix_without_waiting_for_more_input", Mock_io);
    ("src/tui/windows_key_sequence_tests.rs", 98, "continuously_ready_mappings_yield_one_newline_at_a_time", Pure_semantic);
    ("src/tui/windows_key_sequence_tests.rs", 110, "standalone_escape_and_partial_prefix_wake_at_fixed_deadline", Pure_semantic);
    ("src/tui/windows_key_sequence_tests.rs", 135, "literal_text_paste_native_keys_and_failed_prefixes_are_unchanged", Pure_semantic);
    ("src/tui/windows_key_sequence_tests.rs", 167, "mismatch_can_start_another_mapping_and_eof_replays_partial_input", Pure_semantic);
    ("src/tui/windows_key_sequence_tests.rs", 178, "errors_follow_pending_input_and_do_not_keep_partial_state", Pure_semantic);
    ("src/tui/windows_key_sequence_tests.rs", 197, "mapped_shift_enter_renders_newlines_in_the_composer", Snapshot_golden);
    ("src/tui.rs", 162, "unfocused_notification_condition_is_suppressed_when_focused", Pure_semantic);
    ("src/tui.rs", 170, "always_notification_condition_emits_when_focused", Pure_semantic);
    ("src/tui.rs", 178, "windows_console_input_modes_preserve_original_vt_input_state", Pure_semantic);
    ("src/tui.rs", 198, "unfocused_notification_condition_emits_when_unfocused", Pure_semantic);
    ("src/tui.rs", 206, "first_viewport_change_clears_from_new_viewport_when_old_viewport_is_empty", Mock_io);
    ("src/tui.rs", 247, "inserting_history_lines_schedules_a_draw", Mock_io);
    ("src/tui/inline_image_history_tests.rs", 58, "inline_history_erases_preview_before_scrolling_and_preserves_draft", Snapshot_golden);
    ("src/tui/inline_image_history_tests.rs", 181, "direct_kitty_preview_survives_history_above_the_viewport", Mock_io);
    ("src/tui/inline_image_history_tests.rs", 196, "iterm2_file_preview_is_deleted_before_history_and_uploaded_on_the_next_draw", Mock_io);
    ("src/tui/inline_image_history_tests.rs", 215, "iterm2_sidebar_preview_is_erased_before_history_and_redrawn_from_memory", Mock_io);
    ("src/tui/inline_image_history_tests.rs", 240, "direct_kitty_preview_is_repainted_when_history_can_move_the_viewport", Mock_io);
    ("src/tui/owned_screen_tests.rs", 28, "owned_screen_preserves_inline_viewport_across_overlay_handoff_and_resume", Mock_io);
    ("src/tui/owned_screen_tests.rs", 70, "owned_screen_lifecycle_child", Platform_blocked);
    ("src/tui/owned_screen_tests.rs", 280, "owned_screen_resize_preserves_text_under_the_previous_sixel_pet", Snapshot_golden);
    ("src/tui/owned_screen_tests.rs", 286, "owned_screen_editor_return_after_resize_preserves_text_under_the_previous_sixel_pet", Snapshot_golden);
    ("src/tui/owned_screen_tests.rs", 341, "owned_screen_sixel_resize_child", Platform_blocked);
    ("src/tui/windows_console_tests.rs", 84, "release_probe_preserves_console_input", Mock_io);
    ("src/tui/windows_console_tests.rs", 124, "mouse_capture_restores_console_mode_and_encoding", Mock_io);
    ("src/tui/windows_console_tests.rs", 256, "fullscreen_editor_restores_vt_after_mouse_release", Mock_io);
    ("src/tui/windows_console_tests.rs", 290, "editor_handoff_preserves_partial_paste_and_discards_queued_enter", Mock_io);
    ("tests/suite/resize_reflow.rs", 17, "tmux_split_preserves_fresh_session_composer_row_after_resize_reflow", Mock_io);
    ("tests/suite/resize_reflow.rs", 164, "tmux_repeated_resizes_do_not_push_composer_down", Mock_io);
    ("tests/suite/resize_reflow.rs", 181, "tmux_width_resize_restore_keeps_visible_content_anchored", Mock_io);
    ("tests/suite/resize_reflow.rs", 309, "tmux_scrolled_composer_resize_preserves_visible_draft_text", Mock_io);
    ("src/tui_panic_tests.rs", 19, "caught_panic_rehides_cursor_before_repainting_and_restores_its_shape", Snapshot_golden);
    ("src/tui_panic_tests.rs", 139, "caught_panic_pty_child", Platform_blocked);
    ("tests/suite/live_palette_idle_escape_tests.rs", 7, "live_query_idle_escape_preserves_open_typing", Mock_io);
    ("tests/suite/live_palette_idle_escape_tests.rs", 12, "live_query_idle_escape_preserves_x_typing", Mock_io);
    ("tests/suite/startup_idle_escape_tests.rs", 15, "startup_color_reply_idle_escape_preserves_open_typing", Mock_io);
    ("tests/suite/startup_idle_escape_tests.rs", 20, "startup_color_reply_idle_escape_preserves_x_typing", Mock_io);
    ("src/activation_key_guard_tests.rs", 5, "suppresses_activation_until_release_and_bounds_legacy_presses", Pure_semantic);
    ("src/updates_cache_tests.rs", 5, "dismiss_version_creates_cache_file_when_missing", Mock_io);
    ("src/tui/image_cells_tests.rs", 7, "cell_dimensions_bound_preview_work", Pure_semantic);
    ("src/tui/notification_preview_tests.rs", 6, "notification_preview_preserves_disabled_backend_and_focus_policy", Mock_io);
    ("tests/suite/oss_startup_tests.rs", 19, "ollama_pull_waits_for_embedded_storage", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 88
  && count Pure_semantic = 16
  && count Mock_io = 60
  && count Render_frame = 0
  && count Snapshot_golden = 9
  && count Platform_blocked = 3
  && skipped_platform_blocked = 3
