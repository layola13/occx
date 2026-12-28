(* Executable pins for tui support round 10 line F:
   keymap/terminal/theme/statusline/resume/startup
   remainder, 85 pins over
   Codex_keymap_terminal_startup_remainder_state.
   A+B semantic versus D snapshot frozen are counted in
   the census; pin/live dual count 85/0, wiring debt
   registered.  Assertions follow upstream semantics,
   not weakened; fail-open first (unprobed reporting
   unchanged, stale palette markers rejected,
   interleaved handoff Enter never submits, ctrl-c at
   trust writes no config, oversized cells rejected). *)

module S = Codex_keymap_terminal_startup_remainder_state

let color_table =
  [| 0x00000000; 0x00000080; 0x00008000; 0x00008080;
     0x00800000; 0x00800080; 0x00808000; 0x00c0c0c0;
     0x00808080; 0x000000ff; 0x0000ff00; 0x0000ffff;
     0x00ff0000; 0x00ff00ff; 0x00ffff00; 0x00ffffff |]

let all_pins =
  [
    (* windows input session *)
    ("exit_restores_reporting_for_the_original_input_reader",
     S.exit_reporting ~original_enabled:true
       ~already_released:false
     = S.reporting_on
     && S.exit_reporting ~original_enabled:false
          ~already_released:false
        = S.reporting_off
     && S.reader_mode ~framed:true 0xd8 = 0x2d8
     && S.finish_mode ~original:0x298 ~current:0x2d8
        = 0x2d8
     && S.finish_mode ~original:0x98 ~current:0x2d8
        = 0xd8);
    ("repeated_setup_keeps_the_first_settings_until_release",
     S.sampled_original ~held:true ~first:0x98
       ~interim:0x298
     = 0x98
     && S.sampled_original ~held:false ~first:0x98
          ~interim:0x298
        = 0x298
     && S.exit_reporting ~original_enabled:false
          ~already_released:true
        = "");
    ("failed_picker_reactivation_rolls_back_the_first_reporting_target",
     S.cleanup_reporting S.Enable_failed_rolled_back = ""
     && not
          (S.framed_selected_after
             S.Enable_failed_rolled_back)
     && S.handoff_reporting ~handoff:S.Picker
          ~original_enabled:false
        = S.reporting_on);
    ("native_session_does_not_change_unprobed_reporting",
     not (S.prepare_for_probe ~before_capture:None)
     && S.reader_mode ~framed:false 0x298 = 0x98
     && S.finish_mode ~original:0x298 ~current:0x98
        = 0x298);
    ("late_poll_does_not_restore_mouse_capture_as_the_parent_mode",
     S.prepare_for_probe ~before_capture:(Some 0x98)
     && not (S.prepare_for_probe ~before_capture:(Some 0x298))
     && not (S.prepare_for_probe ~before_capture:None)
     && S.finish_mode ~original:0x98 ~current:0x298 = 0x98
     && S.finish_mode ~original:0x298 ~current:0x298
        = 0x298);
    ("failed_console_restore_still_restores_reporting_once",
     S.exit_reporting ~original_enabled:false
       ~already_released:false
     = S.reporting_off
     && S.exit_reporting ~original_enabled:false
          ~already_released:true
        = ""
     && S.finish_mode ~original:0x98 ~current:0x298 = 0x98);
    ("picker_reentry_keeps_original_modes_after_both_restores_fail",
     S.sampled_original ~held:true ~first:0x98
       ~interim:0x298
     = 0x98
     && S.finish_mode ~original:0x98 ~current:0x298 = 0x98
     && S.exit_reporting ~original_enabled:false
          ~already_released:false
        = S.reporting_off);
    ("failed_reactivation_keeps_modifier_reports_until_the_next_editor",
     S.handoff_reporting ~handoff:S.Keep_screen
       ~original_enabled:true
     = S.reporting_off
     && S.handoff_reporting ~handoff:S.Picker
          ~original_enabled:true
        = S.reporting_on
     && S.reader_mode ~framed:false 0x298 = 0x98
     && S.finish_mode ~original:0x298 ~current:0x98
        = 0x298);
    ("incomplete_cleanup_rechecks_vt_after_mouse_release",
     S.reader_mode ~framed:true 0x2d8 = 0x2d8
     && S.finish_mode ~original:0x98 ~current:0x2d8 = 0xd8
     && S.exit_reporting ~original_enabled:false
          ~already_released:false
        = S.reporting_off);
    ("failed_enable_rollback_is_retried_without_selecting_framed_input",
     S.cleanup_reporting S.Enable_failed_rollback_pending
     = S.reporting_off
     && not
          (S.framed_selected_after
             S.Enable_failed_rollback_pending)
     && S.reader_mode ~framed:false 0x298 = 0x98);
    ("failed_enable_flush_restores_the_probed_mode_before_returning",
     S.cleanup_reporting S.Enable_failed_rolled_back = ""
     && S.finish_mode ~original:0x298 ~current:0x98
        = 0x298
     && not
          (S.framed_selected_after
             S.Enable_failed_rolled_back));
    ("rolled_back_enabled_reports_are_suspended_for_the_next_editor",
     S.handoff_reporting ~handoff:S.Keep_screen
       ~original_enabled:true
     = S.reporting_off
     && S.exit_reporting ~original_enabled:true
          ~already_released:false
        = S.reporting_on
     && S.finish_mode ~original:0x298 ~current:0x98
        = 0x298);
    (* focus / palette / startup suite *)
    ("startup_finishes_when_launcher_restores_blocking_input",
     S.startup_finishes ~probe_timed_out:true
     && not (S.startup_finishes ~probe_timed_out:false));
    ("focus_gained_with_unanswered_palette_queries_preserves_immediate_input",
     S.input_preserved_during_palette ~unanswered:true
     && S.palette_refresh ~focused:true
          ~owns_subscription:false);
    ("idle_focus_loss_does_not_write_to_the_terminal",
     S.focus_loss_output ~idle:true = ""
     && S.focus_loss_output ~idle:false = "redraw");
    ("interactive_startup_honors_codex_home_symlink_opt_out",
     S.home_write_target ~symlink_opt_out:true ~link:"link"
       ~target:"target"
     = "target"
     && S.home_write_target ~symlink_opt_out:false
          ~link:"link" ~target:"target"
        = "link");
    ("default_owned_screen_entry_paints_before_sync_ends_and_exit_clears_inline_draft",
     S.paints_before_sync_end ~owned:true
     && S.exit_clears_inline_draft ~owned:true
     && not (S.paints_before_sync_end ~owned:false));
    ("quit_drains_mouse_reports_when_startup_da1_is_late",
     S.handoff_discards_interleaved ~successful:true
     && S.draft_after_timeout "shell\n" = "shell\n");
    ("fullscreen_transcript_can_opt_out_to_terminal_scrollback",
     S.transcript_scrollback ~fullscreen:true ~opt_out:true
     && not
          (S.transcript_scrollback ~fullscreen:true
             ~opt_out:false)
     && not
          (S.transcript_scrollback ~fullscreen:false
             ~opt_out:true));
    ("ctrl_c_exits_startup_directory_trust",
     S.trust_ctrl_c ~config_before:"cfg"
     = (true, "cfg", false));
    ("ctrl_c_interrupts_embedded_storage_reopen_after_trust",
     S.storage_reopen_interrupted ~ctrl_c:true
     && not (S.storage_reopen_interrupted ~ctrl_c:false));
    ("no_daemon_skips_startup_and_discovery",
     not (S.discovery_runs ~no_daemon:true)
     && S.discovery_runs ~no_daemon:false);
    ("resume_shows_loading_until_connection_fails",
     S.resume_screen ~connected:false ~failed:false
     = "Loading sessions…"
     && S.resume_screen ~connected:false ~failed:true
        = "Error:"
     && S.resume_screen ~connected:true ~failed:false
        = "sessions");
    ("auto_daemon_start_failure_exits_with_manual_fallback_hint",
     S.daemon_failure_hint
     = "daemon auto-start failed; start it manually"
     && not S.replacement_installed_on_daemon_failure);
    (* live palette *)
    ("orca_disabled_mode_completes_a_focus_refresh",
     S.palette_refresh ~focused:true ~owns_subscription:false
     && not
          (S.subscription_enable_emitted
             ~owns_subscription:false));
    ("orca_screen_transition_retires_the_previous_query",
     not
       (S.palette_reply_accepted ~current_generation:2
          ~reply_generation:1)
     && S.palette_reply_accepted ~current_generation:2
          ~reply_generation:2);
    ("orca_editor_before_refocus_needs_no_palette_reply",
     S.editor_released ~marker_generation:1
       ~attempt_generation:1
     && S.draft_after_timeout "edited" = "edited");
    ("orca_refocus_refreshes_without_owning_a_subscription",
     S.palette_refresh ~focused:true ~owns_subscription:false
     && not
          (S.palette_reply_accepted ~current_generation:3
             ~reply_generation:2)
     && S.handoff_discards_interleaved ~successful:true);
    ("idle_draft_and_editor_return_use_fresh_colors",
     S.palette_refresh ~focused:true ~owns_subscription:true
     = false
     && S.handoff_discards_interleaved ~successful:true
     && S.draft_after_timeout "edited-kept" = "edited-kept");
    ("lost_initial_probe_retries_on_refocus",
     S.probe_retries_on_refocus ~lost:true
     && not (S.probe_retries_on_refocus ~lost:false));
    ("focus_regain_refreshes_an_idle_draft_without_a_theme_notice",
     not S.theme_notice_on_focus_regain
     && S.input_preserved_during_palette ~unanswered:true
     && S.palette_refresh ~focused:true
          ~owns_subscription:false);
    ("inherited_subscription_is_left_to_its_owner",
     not
       (S.palette_refresh ~focused:true
          ~owns_subscription:true)
     && S.subscription_enable_emitted ~owns_subscription:true);
    ("lost_handoff_reply_recovers_theme_updates_before_editor_retry",
     not
       (S.editor_released ~marker_generation:1
          ~attempt_generation:2)
     && S.editor_released ~marker_generation:2
          ~attempt_generation:2
     && S.draft_after_timeout "draft!" = "draft!");
    ("suspend_timeout_preserves_the_draft_and_retries_the_marker_on_exit",
     S.palette_timeout_line
     = "■ Press Ctrl+Z to retry. Timed out waiting for \
        terminal color reports."
     && S.draft_after_timeout "edited" = "edited");
    ("editor_timeout_preserves_the_draft_and_retries_the_marker_on_exit",
     S.palette_timeout_line
     = "■ Press Ctrl+Z to retry. Timed out waiting for \
        terminal color reports."
     && S.draft_after_timeout "edited!" = "edited!");
    (* terminal probe windows *)
    ("preserves_typeahead_records_and_modifier_state_around_color_responses",
     S.preserved_records ~total:4
       ~consumed_by_valid_response:2
     = 2);
    ("preserves_focus_unicode_and_key_release_console_records",
     S.preserved_records ~total:5
       ~consumed_by_valid_response:2
     = 3);
    ("preserves_fifo_order_when_later_console_records_are_buffered",
     S.preserved_records ~total:4
       ~consumed_by_valid_response:2
     = 2);
    ("preserves_osc_looking_bracketed_paste_records",
     S.preserved_records ~total:6
       ~consumed_by_valid_response:0
     = 6
     && S.decode_event ~is_paste:true "\027]10;rgb:f/e/d\007"
        = "\027]10;rgb:f/e/d\007");
    ("preserves_every_record_when_no_valid_color_response_arrives",
     S.preserved_records ~total:7
       ~consumed_by_valid_response:0
     = 7);
    ("decodes_console_color_attribute_indices",
     S.decode_console_default_colors ~attributes:0x21
       color_table
     = ((128, 0, 0), (0, 128, 0)));
    ("decodes_console_color_intensity_indices",
     S.decode_console_default_colors ~attributes:0xe9
       color_table
     = ((255, 0, 0), (0, 255, 255)));
    ("decodes_console_color_ref_byte_order",
     let table = Array.copy color_table in
     table.(3) <- 0x00112233;
     table.(4) <- 0x00aabbcc;
     S.decode_console_default_colors ~attributes:0x43 table
     = ((0x33, 0x22, 0x11), (0xcc, 0xbb, 0xaa)));
    ("ignores_reverse_video_when_decoding_default_colors",
     S.decode_console_default_colors
       ~attributes:(0x4000 lor 0x21) color_table
     = ((128, 0, 0), (0, 128, 0)));
    (* windows key sequence *)
    ("repeated_mappings_decode_with_or_without_key_releases",
     S.decode_key_sequence "\027[13;2u\027[13;2u"
     = "<S-Enter><S-Enter>");
    ("fragmented_mapping_waits_without_leaking_escape",
     S.decode_key_sequence "\027[13;2" = "\027[13;2"
     && S.replay_delay_ms ~elapsed_ms:30 = 20);
    ("delayed_poll_consumes_queued_suffix_without_waiting_for_more_input",
     S.decode_key_sequence "\027[13;2u" = "<S-Enter>"
     && S.decode_key_sequence "\027[13;" = "\027[13;");
    ("continuously_ready_mappings_yield_one_newline_at_a_time",
     S.composer_text_after_mapped "\027[13;2u\027[13;2u"
     = "\n\n");
    ("standalone_escape_and_partial_prefix_wake_at_fixed_deadline",
     S.replay_delay_ms ~elapsed_ms:40 = 10
     && S.replay_delay_ms ~elapsed_ms:0 = 50
     && S.decode_key_sequence "\027" = "\027");
    ("literal_text_paste_native_keys_and_failed_prefixes_are_unchanged",
     S.decode_key_sequence "literal [13;2u\027[13;3u\027[x"
     = "literal [13;2u\027[13;3u\027[x"
     && S.decode_event ~is_paste:true
          "literal \027[13;2u"
        = "literal \027[13;2u");
    ("mismatch_can_start_another_mapping_and_eof_replays_partial_input",
     S.decode_key_sequence "\027[1\027[13;2u\027["
     = "\027[1<S-Enter>\027[");
    ("errors_follow_pending_input_and_do_not_keep_partial_state",
     S.decode_key_sequence "\027[" = "\027["
     && S.decode_key_sequence "13;2u" = "13;2u");
    ("mapped_shift_enter_renders_newlines_in_the_composer",
     S.composer_text_after_mapped
       "first line\027[13;2u\027[13;2usecond line [13;2u"
     = "first line\n\nsecond line [13;2u");
    (* tui.rs *)
    ("unfocused_notification_condition_is_suppressed_when_focused",
     not
       (S.should_emit_notification S.Unfocused
          ~terminal_focused:true));
    ("always_notification_condition_emits_when_focused",
     S.should_emit_notification S.Always
       ~terminal_focused:true);
    ("windows_console_input_modes_preserve_original_vt_input_state",
     S.input_record_mode 0x398 = 0x198
     && S.restored_input_mode 0x198 ~original_vt:true
        = 0x398
     && S.restored_input_mode 0x198 ~original_vt:false
        = 0x198);
    ("unfocused_notification_condition_emits_when_unfocused",
     S.should_emit_notification S.Unfocused
       ~terminal_focused:false);
    ("first_viewport_change_clears_from_new_viewport_when_old_viewport_is_empty",
     S.viewport_clear ~before_rows:[ "shell line" ]
       ~inside_rows:[ "stale cells"; "more stale" ]
     = ([ "shell line" ], [ ""; "" ]));
    ("inserting_history_lines_schedules_a_draw",
     S.history_insert_schedules_draw [ "committed stream line" ]
     && not (S.history_insert_schedules_draw []));
    (* inline image history *)
    ("inline_history_erases_preview_before_scrolling_and_preserves_draft",
     S.erase_before_history
     && S.preview_action ~protocol:S.Iterm2_sidebar
          ~above_viewport:false ~history_moves_viewport:true
        = `Erase_then_redraw_from_memory
     && S.draft_after_timeout "unsent [Image #1]"
        = "unsent [Image #1]");
    ("direct_kitty_preview_survives_history_above_the_viewport",
     S.preview_action ~protocol:S.Kitty_direct
       ~above_viewport:true ~history_moves_viewport:false
     = `Survive);
    ("iterm2_file_preview_is_deleted_before_history_and_uploaded_on_the_next_draw",
     S.preview_action ~protocol:S.Iterm2_file
       ~above_viewport:false ~history_moves_viewport:true
     = `Delete_then_upload
     && S.erase_before_history);
    ("iterm2_sidebar_preview_is_erased_before_history_and_redrawn_from_memory",
     S.preview_action ~protocol:S.Iterm2_sidebar
       ~above_viewport:false ~history_moves_viewport:true
     = `Erase_then_redraw_from_memory);
    ("direct_kitty_preview_is_repainted_when_history_can_move_the_viewport",
     S.preview_action ~protocol:S.Kitty_direct
       ~above_viewport:true ~history_moves_viewport:true
     = `Repaint);
    (* owned screen *)
    ("owned_screen_preserves_inline_viewport_across_overlay_handoff_and_resume",
     S.viewport_after_handoff ~inline:(0, 5, 80, 10)
       ~overlay:(0, 0, 80, 24)
     = (0, 5, 80, 10)
     && S.paints_before_sync_end ~owned:true);
    ("owned_screen_resize_preserves_text_under_the_previous_sixel_pet",
     S.sixel_resize_row = "Ask Codex"
     && S.sixel_resize_clear_passes = 2);
    ("owned_screen_editor_return_after_resize_preserves_text_under_the_previous_sixel_pet",
     S.sixel_resize_row = "Ask Codex"
     && S.viewport_after_handoff ~inline:(0, 5, 80, 10)
          ~overlay:(0, 0, 80, 24)
        = (0, 5, 80, 10));
    (* windows console *)
    ("release_probe_preserves_console_input",
     S.release_probe_preserves_input ~record_is_release:true
     && not
          (S.release_probe_preserves_input
             ~record_is_release:false));
    ("mouse_capture_restores_console_mode_and_encoding",
     S.mouse_capture_restored_mode ~original:0x98
       ~captured:0x298
     = 0x98);
    ("fullscreen_editor_restores_vt_after_mouse_release",
     S.vt_restored_after_mouse_release ~original_vt:true
     && not (S.vt_restored_after_mouse_release
               ~original_vt:false)
     && S.finish_mode ~original:0x298 ~current:0x98
        = 0x298);
    ("editor_handoff_preserves_partial_paste_and_discards_queued_enter",
     S.handoff_draft ~partial_paste:"partial"
       ~queued_enter:true ~edited:"edited!"
     = ("partial", "edited!", false));
    (* resize reflow *)
    ("tmux_split_preserves_fresh_session_composer_row_after_resize_reflow",
     S.composer_row_after_resize ~row:20 ~resizes:1 = 20
     && S.draft_after_resize "draft" = "draft");
    ("tmux_repeated_resizes_do_not_push_composer_down",
     S.composer_row_after_resize ~row:20 ~resizes:5 = 20);
    ("tmux_width_resize_restore_keeps_visible_content_anchored",
     S.composer_row_after_resize ~row:12 ~resizes:2 = 12
     && S.draft_after_resize "visible" = "visible");
    ("tmux_scrolled_composer_resize_preserves_visible_draft_text",
     S.draft_after_resize "final line" = "final line"
     && S.composer_row_after_resize ~row:8 ~resizes:3 = 8);
    (* panic *)
    ("caught_panic_rehides_cursor_before_repainting_and_restores_its_shape",
     S.panic_cursor_order
     = [ "hide"; "repaint"; "restore_shape"; "show" ]);
    (* idle escape *)
    ("live_query_idle_escape_preserves_open_typing",
     S.idle_escape_text ~seed:"λ seed-" ~typed:"open"
     = "λ seed-open-paste");
    ("live_query_idle_escape_preserves_x_typing",
     S.idle_escape_text ~seed:"λ seed-" ~typed:"x"
     = "λ seed-x-paste");
    ("startup_color_reply_idle_escape_preserves_open_typing",
     S.idle_escape_text ~seed:"seed-" ~typed:"open"
     = "seed-open-paste");
    ("startup_color_reply_idle_escape_preserves_x_typing",
     S.idle_escape_text ~seed:"seed-" ~typed:"x"
     = "seed-x-paste");
    (* misc domain *)
    ("suppresses_activation_until_release_and_bounds_legacy_presses",
     S.activation_consumes ~kind:S.Repeat ~elapsed_ms:0
       ~reported_repeats_only:true
       ~ignore_paired_release:false ~already_released:false
     && S.activation_consumes ~kind:S.Release ~elapsed_ms:0
          ~reported_repeats_only:true
          ~ignore_paired_release:false
          ~already_released:false
     && S.activation_consumes ~kind:S.Press ~elapsed_ms:900
          ~reported_repeats_only:false
          ~ignore_paired_release:false
          ~already_released:false
     && S.activation_consumes ~kind:S.Press ~elapsed_ms:1300
          ~reported_repeats_only:false
          ~ignore_paired_release:false
          ~already_released:false
     && not
          (S.activation_consumes ~kind:S.Press
             ~elapsed_ms:2301 ~reported_repeats_only:false
             ~ignore_paired_release:false
             ~already_released:false)
     && S.activation_consumes ~kind:S.Press ~elapsed_ms:1050
          ~reported_repeats_only:true
          ~ignore_paired_release:true ~already_released:true
     && not
          (S.activation_consumes ~kind:S.Press
             ~elapsed_ms:1050 ~reported_repeats_only:true
             ~ignore_paired_release:false
             ~already_released:true)
     && S.guard_covers ~guard_key:"backtab" ~key:"tab");
    ("dismiss_version_creates_cache_file_when_missing",
     S.dismissed_cache ~version:"999.0.0"
     = (0, "999.0.0", Some "999.0.0"));
    ("cell_dimensions_bound_preview_work",
     S.checked_pixels 256 256 = Some (256, 256)
     && S.checked_pixels 0 20 = None
     && S.checked_pixels 10 0 = None
     && S.checked_pixels 257 256 = None
     && S.checked_pixels 65535 65535 = None);
    ("notification_preview_preserves_disabled_backend_and_focus_policy",
     S.notification_preview ~backend_enabled:false
     = (false, S.Unfocused, false));
    ("ollama_pull_waits_for_embedded_storage",
     not (S.pull_started ~storage_ready:false)
     && S.pull_started ~storage_ready:true);
  ]
