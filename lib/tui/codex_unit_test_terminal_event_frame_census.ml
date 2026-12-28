(* Unit-test surface, tui support round 6 line F census
   (2026-12-27).  Terminal probe / startup replay / image
   support / resize reflow / primary selection / program
   status / screen reader / event stream / frame scheduling
   / link pointer / screen size cluster on the round-5
   integrated base (registered 4,400, residual 3,007 of
   7,407): terminal_probe 14 + startup_replay 8 +
   exit_report 1 + images 10 + resize_reflow 5 + primary 1
   + iterm_session_status 7 + screen_reader 7 +
   event_stream 14 + frame_requester 9 + frame_rate 2 +
   link_pointer 4 + screen_size 5 = 87 gross, all net new
   (every name checked against all prior
   codex_unit_test_*census*.ml at bfd7481a: 0 already
   mapped).  Lion four-way: Pure_semantic = A 42,
   Mock_io = B 41 (socket/queue harness, env guard,
   config-file seeding, fake event source, paused clock,
   failing writer, backend size harness),
   Snapshot_golden = D 4 (deadline fill colour, iTerm
   status fields, persisted status header, pointer
   sequences; format frozen, state/wording pinned, never
   auto-accepted), Platform_blocked = C 0 whole tests
   (windows probe/input arms not claimed, never
   fake-cleared).  Dual caliber, never mixed: A+B semantic
   pins 83 versus D snapshot entries 4.  Census alone does
   not reduce the residual; executable pins live in
   codex_unit_test_terminal_event_frame_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/terminal_capabilities/terminal_probe.rs";
    "src/terminal_capabilities/terminal_probe/startup_replay_tests.rs";
    "src/terminal_capabilities/terminal_probe/exit_report_tests.rs";
    "src/terminal_capabilities/images_tests.rs";
    "src/terminal_capabilities/resize_reflow_cap.rs";
    "src/terminal_capabilities/primary_tests.rs";
    "src/iterm_session_status_tests.rs";
    "src/screen_reader_tests.rs";
    "src/tui/event_stream.rs";
    "src/tui/frame_requester.rs";
    "src/tui/frame_rate_limiter.rs";
    "src/tui/link_pointer_tests.rs";
    "src/tui/screen_size_tests.rs";
  ]

let entries =
  [
    ("src/terminal_capabilities/terminal_probe.rs", 673, "terminal_probe_stops_reading_when_its_deadline_expires", Mock_io);
    ("src/terminal_capabilities/terminal_probe.rs", 694, "terminal_probe_leaves_input_queued_after_reaching_its_byte_budget", Mock_io);
    ("src/terminal_capabilities/terminal_probe.rs", 722, "parses_cursor_position_as_zero_based", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe.rs", 734, "parses_keyboard_enhancement_flags_and_pda_fallback", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe.rs", 758, "startup_probe_parses_batched_terminal_responses", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe.rs", 812, "startup_probe_waits_for_identity_even_when_keyboard_probe_is_skipped", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe.rs", 851, "startup_deadline_preserves_background_without_foreground_or_identity", Snapshot_golden);
    ("src/terminal_capabilities/terminal_probe.rs", 871, "startup_probe_finds_responses_after_large_typeahead", Mock_io);
    ("src/terminal_capabilities/terminal_probe.rs", 918, "startup_probe_finds_valid_responses_after_many_incomplete_sequences", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe.rs", 1001, "parses_osc_colors_with_bel_and_st", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe.rs", 1013, "parses_one_to_four_digit_color_components", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe.rs", 1025, "parses_default_colors_from_one_buffer", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe.rs", 1047, "ignores_malformed_or_partial_default_color_responses", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe.rs", 1063, "parses_default_colors_with_unrelated_bytes", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 16, "startup_replay_bounds_oversized_osc_without_exposing_its_payload", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 36, "startup_replay_preserves_osc_looking_bracketed_paste", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 45, "startup_replay_omits_terminal_color_replies_interleaved_with_bracketed_paste", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 84, "herdr_graphics_reply_selects_previews_without_replaying_the_response_as_keys", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 103, "bidi_replies_interleaved_with_paste_are_consumed_only_when_queried", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 125, "pending_color_tracks_each_complete_slot_without_requiring_rgb", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 136, "pending_color_interrupted_reply_does_not_consume_the_next_frame", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 147, "pending_color_paste_and_interrupted_replies_stay_pending", Pure_semantic);
    ("src/terminal_capabilities/terminal_probe/exit_report_tests.rs", 7, "only_a_complete_device_status_ends_the_drain", Pure_semantic);
    ("src/terminal_capabilities/images_tests.rs", 29, "pet_image_support_prefers_multiplexer_safety", Pure_semantic);
    ("src/terminal_capabilities/images_tests.rs", 51, "pet_image_support_detects_iterm2_kitty_file_graphics", Pure_semantic);
    ("src/terminal_capabilities/images_tests.rs", 76, "pet_image_support_rejects_old_iterm2_versions", Pure_semantic);
    ("src/terminal_capabilities/images_tests.rs", 108, "pet_image_support_old_iterm2_message_mentions_upgrade", Pure_semantic);
    ("src/terminal_capabilities/images_tests.rs", 119, "pet_image_support_detects_kitty_graphics_terminals", Pure_semantic);
    ("src/terminal_capabilities/images_tests.rs", 172, "orca_graphics_require_a_direct_terminal_and_advertised_protocol", Pure_semantic);
    ("src/terminal_capabilities/images_tests.rs", 202, "pet_image_support_detects_sixel_terminals", Pure_semantic);
    ("src/terminal_capabilities/images_tests.rs", 237, "wezterm_env_uses_kitty_graphics_for_ambient_pets", Mock_io);
    ("src/terminal_capabilities/images_tests.rs", 270, "pet_image_support_rejects_unknown_terminals", Pure_semantic);
    ("src/terminal_capabilities/images_tests.rs", 315, "parse_dotted_version_requires_simple_numeric_components", Pure_semantic);
    ("src/terminal_capabilities/resize_reflow_cap.rs", 96, "auto_resize_reflow_max_rows_uses_terminal_defaults", Pure_semantic);
    ("src/terminal_capabilities/resize_reflow_cap.rs", 127, "auto_resize_reflow_max_rows_prefers_vscode_probe", Pure_semantic);
    ("src/terminal_capabilities/resize_reflow_cap.rs", 138, "configured_resize_reflow_max_rows_overrides_auto_detection", Pure_semantic);
    ("src/terminal_capabilities/resize_reflow_cap.rs", 153, "disabled_resize_reflow_max_rows_keeps_all_rows", Pure_semantic);
    ("src/terminal_capabilities/resize_reflow_cap.rs", 168, "unknown_terminal_uses_fallback_even_under_multiplexer", Pure_semantic);
    ("src/terminal_capabilities/primary_tests.rs", 8, "missing_data_control_requires_the_compositors_own_x11_listener", Mock_io);
    ("src/iterm_session_status_tests.rs", 20, "encodes_iterm_session_status_fields", Snapshot_golden);
    ("src/iterm_session_status_tests.rs", 52, "encodes_generic_program_status", Pure_semantic);
    ("src/iterm_session_status_tests.rs", 67, "detail_is_safe_bounded_osc_text", Pure_semantic);
    ("src/iterm_session_status_tests.rs", 79, "clear_empties_every_owned_field", Pure_semantic);
    ("src/iterm_session_status_tests.rs", 103, "cache_changes_only_after_a_successful_write", Mock_io);
    ("src/iterm_session_status_tests.rs", 151, "selects_protocols_for_terminal_environment", Pure_semantic);
    ("src/iterm_session_status_tests.rs", 230, "selects_protocols_for_vte_backends", Pure_semantic);
    ("src/screen_reader_tests.rs", 4, "seeds_only_missing_preferences_and_never_probes_again", Mock_io);
    ("src/screen_reader_tests.rs", 54, "timeout_is_recorded_without_changing_animations", Mock_io);
    ("src/screen_reader_tests.rs", 73, "preserves_preferences_from_other_layers_and_edits_during_detection", Mock_io);
    ("src/screen_reader_tests.rs", 105, "persisted_default_loads_and_renders_without_animation", Snapshot_golden);
    ("src/screen_reader_tests.rs", 163, "temporary_cli_override_does_not_suppress_the_saved_default", Mock_io);
    ("src/screen_reader_tests.rs", 185, "detected_preference_survives_failed_persistence", Mock_io);
    ("src/screen_reader_tests.rs", 207, "malformed_edit_during_detection_does_not_expose_config_contents", Mock_io);
    ("src/tui/event_stream.rs", 832, "wheel_scrolls_without_capture_but_queued_gestures_are_ignored", Pure_semantic);
    ("src/tui/event_stream.rs", 848, "selection_escape_does_not_overtake_input", Mock_io);
    ("src/tui/event_stream.rs", 881, "canceling_a_download_preserves_other_input", Mock_io);
    ("src/tui/event_stream.rs", 915, "mouse_events_preserve_coordinates_and_do_not_consume_the_next_key", Mock_io);
    ("src/tui/event_stream.rs", 938, "only_captured_divider_motion_is_coalesced_and_stops_at_input_boundaries", Mock_io);
    ("src/tui/event_stream.rs", 986, "focus_lost_is_forwarded_and_updates_terminal_state", Mock_io);
    ("src/tui/event_stream.rs", 997, "focus_lost_consumed_by_startup_remains_visible_to_the_tui", Mock_io);
    ("src/tui/event_stream.rs", 1014, "focus_gained_preserves_already_queued_key", Mock_io);
    ("src/tui/event_stream.rs", 1045, "draw_and_key_events_yield_both", Mock_io);
    ("src/tui/event_stream.rs", 1075, "lagged_draw_maps_to_draw", Mock_io);
    ("src/tui/event_stream.rs", 1088, "resize_event_maps_to_resize", Mock_io);
    ("src/tui/event_stream.rs", 1105, "error_or_eof_ends_stream", Mock_io);
    ("src/tui/event_stream.rs", 1116, "resume_wakes_paused_stream", Mock_io);
    ("src/tui/event_stream.rs", 1140, "resume_wakes_pending_stream", Mock_io);
    ("src/tui/frame_requester.rs", 163, "test_schedule_frame_immediate_triggers_once", Mock_io);
    ("src/tui/frame_requester.rs", 186, "test_schedule_frame_in_triggers_at_delay", Mock_io);
    ("src/tui/frame_requester.rs", 214, "test_coalesces_multiple_requests_into_single_draw", Mock_io);
    ("src/tui/frame_requester.rs", 247, "test_coalesces_mixed_immediate_and_delayed_requests", Mock_io);
    ("src/tui/frame_requester.rs", 270, "test_limits_draw_notifications_to_120fps", Mock_io);
    ("src/tui/frame_requester.rs", 301, "test_late_draw_still_limits_the_next_frame", Mock_io);
    ("src/tui/frame_requester.rs", 331, "test_rate_limit_clamps_early_delayed_requests", Mock_io);
    ("src/tui/frame_requester.rs", 363, "test_rate_limit_does_not_delay_future_draws", Mock_io);
    ("src/tui/frame_requester.rs", 392, "test_multiple_delayed_requests_coalesce_to_earliest", Mock_io);
    ("src/tui/frame_rate_limiter.rs", 44, "default_does_not_clamp", Pure_semantic);
    ("src/tui/frame_rate_limiter.rs", 51, "clamps_to_min_interval_since_last_emit", Pure_semantic);
    ("src/tui/link_pointer_tests.rs", 9, "hover_transitions_are_deduplicated_and_restore_after_leaving_a_link", Snapshot_golden);
    ("src/tui/link_pointer_tests.rs", 54, "capture_release_restores_pointer_even_after_moving_off_link", Mock_io);
    ("src/tui/link_pointer_tests.rs", 97, "failed_write_is_retried_and_cleanup_remains_armed", Mock_io);
    ("src/tui/link_pointer_tests.rs", 124, "motion_survives_repaint_but_not_drag_focus_loss_resize_or_resume", Pure_semantic);
    ("src/tui/screen_size_tests.rs", 8, "draw_size_policy_refreshes_only_after_resume", Mock_io);
    ("src/tui/screen_size_tests.rs", 32, "standalone_resize_draw_rechecks_settled_screen_size_once", Mock_io);
    ("src/tui/screen_size_tests.rs", 55, "resize_reflow_draw_consumes_reserved_screen_size", Mock_io);
    ("src/tui/screen_size_tests.rs", 73, "early_paint_preserves_settled_size_recheck", Mock_io);
    ("src/tui/screen_size_tests.rs", 95, "entering_alternate_screen_updates_cached_screen_size", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 87
  && count Pure_semantic = 42
  && count Mock_io = 41
  && count Render_frame = 0
  && count Snapshot_golden = 4
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
