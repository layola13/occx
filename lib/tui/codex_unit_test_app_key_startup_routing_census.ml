(* Unit-test surface, fifteenth expansion census (tui
   line, 2026-12-27).  Main-path chunk after app
   lifecycle/safety: app key_chords 47 + startup 39 +
   view_routing 29 = 115 of the 7,407 denominator.
   Lion four-way: Pure_semantic = A, Mock_io = B
   (app-server/cloud/daemon/clipboard harness mocked,
   assertions pinned), Snapshot_golden = D (frame/
   golden format frozen, state/wording pinned),
   Platform_blocked = C (1 macOS-only arm, frozen and
   skip-counted, never fake-cleared).  Census alone
   does not reduce the residual; executable pins live
   in codex_unit_test_app_key_startup_routing_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/tests/key_chords.rs";
    "src/app/tests/startup.rs";
    "src/app/tests/view_routing_tests.rs" ]

let entries =
  [
    ("key_chords.rs", 101, "kitty_control_keys_fall_back_when_the_layout_binding_is_inactive", Pure_semantic);
    ("key_chords.rs", 143, "kitty_control_keys_dispatch_active_layout_bindings_before_fixed_shortcuts", Pure_semantic);
    ("key_chords.rs", 163, "kitty_physical_ctrl_c_cancels_approval_with_safe_layout_accept_binding", Pure_semantic);
    ("key_chords.rs", 205, "kitty_physical_ctrl_c_cannot_confirm_full_access_through_list_binding", Pure_semantic);
    ("key_chords.rs", 270, "kitty_physical_ctrl_c_cannot_approve_guardian_denial_through_list_binding", Pure_semantic);
    ("key_chords.rs", 350, "empty_thread_backend_chord_preserves_draft_until_first_submission", Snapshot_golden);
    ("key_chords.rs", 434, "vim_buffer_jumps_route_default_chords_in_normal_and_operator_contexts", Pure_semantic);
    ("key_chords.rs", 473, "vim_count_survives_only_completed_chords", Pure_semantic);
    ("key_chords.rs", 508, "focus_loss_cancels_count_with_pending_vim_chord", Pure_semantic);
    ("key_chords.rs", 529, "vim_count_clears_when_a_chord_times_out", Pure_semantic);
    ("key_chords.rs", 566, "global_chord_keeps_hints_and_completes_before_deadline", Snapshot_golden);
    ("key_chords.rs", 631, "command_center_focus_releases_held_shortcut_modifiers", Pure_semantic);
    ("key_chords.rs", 661, "queued_modifier_report_preserves_shortcut_guide_chord", Mock_io);
    ("key_chords.rs", 698, "completed_global_chords_toggle_output_and_request_external_editor", Mock_io);
    ("key_chords.rs", 746, "disconnected_command_popup_accepts_the_composer_submit_chord", Pure_semantic);
    ("key_chords.rs", 770, "composer_submit_chord_works_with_slash_argument_popup", Pure_semantic);
    ("key_chords.rs", 795, "wrong_second_stroke_passes_through_but_escape_is_consumed", Pure_semantic);
    ("key_chords.rs", 814, "config_editor_chord_preserves_physical_completion_key_until_release", Mock_io);
    ("key_chords.rs", 882, "queued_config_handoff_observes_a_consumed_chord_prefix", Mock_io);
    ("key_chords.rs", 916, "legacy_terminal_recovers_vim_escape_before_normal_commands", Pure_semantic);
    ("key_chords.rs", 960, "legacy_terminal_preserves_default_and_configured_editor_alt_bindings", Pure_semantic);
    ("key_chords.rs", 1002, "legacy_terminal_preserves_active_global_alt_shortcuts", Pure_semantic);
    ("key_chords.rs", 1032, "owned_transcript_alt_jumps_preserve_legacy_vim_insert_and_draft", Pure_semantic);
    ("key_chords.rs", 1096, "legacy_terminal_preserves_configured_composer_alt_shortcuts", Pure_semantic);
    ("key_chords.rs", 1129, "terminal_fallbacks_preserve_active_chord_strokes", Pure_semantic);
    ("key_chords.rs", 1173, "legacy_terminal_preserves_image_paste_without_reading_clipboard", Mock_io);
    ("key_chords.rs", 1201, "legacy_terminal_preserves_agent_shortcuts_without_editor_word_bindings", Platform_blocked);
    ("key_chords.rs", 1234, "vim_escape_recovery_preserves_enhanced_terminals_and_altgr", Pure_semantic);
    ("key_chords.rs", 1269, "recovered_vim_escape_cancels_a_pending_key_chord_first", Pure_semantic);
    ("key_chords.rs", 1302, "physical_dispatch_band_events_are_dropped", Pure_semantic);
    ("key_chords.rs", 1325, "physical_chords_route_list_and_mixed_request_input_modals", Mock_io);
    ("key_chords.rs", 1414, "dashboard_chord_hint_survives_refresh_and_clears_on_cancel", Pure_semantic);
    ("key_chords.rs", 1446, "command_center_chords_do_not_capture_search_text", Pure_semantic);
    ("key_chords.rs", 1475, "preset_menu_keys_take_precedence_over_transcript_find", Pure_semantic);
    ("key_chords.rs", 1499, "transcript_fixed_keys_take_precedence_over_pager_chord_prefixes", Mock_io);
    ("key_chords.rs", 1669, "selection_after_live_commit_uses_the_refreshed_frame", Pure_semantic);
    ("key_chords.rs", 1754, "pane_direction_without_neighbor_preserves_fresh_typing", Pure_semantic);
    ("key_chords.rs", 1785, "conversation_only_preserves_vim_commands_and_inactive_shortcuts", Pure_semantic);
    ("key_chords.rs", 1844, "offline_quit_after_focusing_the_composer_from_command_center", Pure_semantic);
    ("key_chords.rs", 1870, "conversation_only_guide_requires_a_visible_action", Snapshot_golden);
    ("key_chords.rs", 1901, "conversation_only_hides_both_panes_and_returns_typing_to_the_draft", Pure_semantic);
    ("key_chords.rs", 1987, "conversation_only_allows_fresh_typing_but_guards_action_keys", Pure_semantic);
    ("key_chords.rs", 2053, "sidebar_chooser_resize_survives_startup_thread_assignment", Snapshot_golden);
    ("key_chords.rs", 2115, "focused_sidebar_chooser_keeps_tab_with_shortcut_guide_open", Pure_semantic);
    ("key_chords.rs", 2154, "sidebar_chooser_preserves_the_parent_draft_and_starts_a_side_chat", Snapshot_golden);
    ("key_chords.rs", 2430, "key_capture_rejects_unusable_list_shortcuts_through_app", Pure_semantic);
    ("key_chords.rs", 2480, "key_capture_receives_voice_shortcut_and_chord_prefix", Pure_semantic);
    ("startup.rs", 21, "windows_sandbox_setup_uses_local_app_server_connection", Mock_io);
    ("startup.rs", 41, "windows_sandbox_setup_uses_observed_thread_host", Mock_io);
    ("startup.rs", 86, "uncertain_windows_sandbox_setup_keeps_intent_and_input_locked", Snapshot_golden);
    ("startup.rs", 135, "windows_sandbox_setup_completion_requires_matching_pending_mode", Mock_io);
    ("startup.rs", 226, "late_startup_palette_refreshes_only_automatic_theme", Snapshot_golden);
    ("startup.rs", 263, "terminal_color_probe_waits_for_startup_sandbox_choice", Pure_semantic);
    ("startup.rs", 294, "startup_waiting_gate_is_only_for_fresh_or_exit_session_selection", Mock_io);
    ("startup.rs", 333, "startup_paused_goal_prompt_gate_is_only_for_quiet_resume", Mock_io);
    ("startup.rs", 375, "startup_waiting_gate_holds_active_thread_events_until_primary_thread_configured", Pure_semantic);
    ("startup.rs", 410, "startup_waiting_gate_not_applied_for_resume_or_fork_session_selection", Mock_io);
    ("startup.rs", 440, "queued_startup_requests_block_terminal_input_after_draft_handoff", Mock_io);
    ("startup.rs", 516, "queued_startup_requests_block_draft_restore_until_drained", Mock_io);
    ("startup.rs", 565, "startup_draft_handoff_keeps_approval_shortcuts_in_recently_active_composer", Mock_io);
    ("startup.rs", 615, "startup_draft_delayed_approval_becomes_protected_on_redraw", Mock_io);
    ("startup.rs", 703, "remotely_resolved_startup_approvals_release_the_draft_after_the_last_request", Mock_io);
    ("startup.rs", 773, "later_thread_approval_preserves_input_after_startup_boundary_ends", Mock_io);
    ("startup.rs", 829, "unattended_modals_survive_unfinished_terminal_input", Mock_io);
    ("startup.rs", 1124, "auto_declined_mcp_elicitations_do_not_leave_startup_quarantine_armed", Mock_io);
    ("startup.rs", 1183, "startup_draft_handoff_protects_delayed_question_until_resolved", Mock_io);
    ("startup.rs", 1250, "fresh_startup_thread_drains_buffered_approval_before_draft_handoff", Mock_io);
    ("startup.rs", 1336, "queued_startup_app_event_owns_protected_view_before_draft_restore", Mock_io);
    ("startup.rs", 1385, "known_thread_started_preserves_session_without_reading_unmaterialized_rollout", Mock_io);
    ("startup.rs", 1474, "startup_thread_started_submits_queued_startup_input", Snapshot_golden);
    ("startup.rs", 1538, "fresh_startup_notice_follows_session_attachment", Snapshot_golden);
    ("startup.rs", 1586, "remote_overview_startup_hides_disabled_older_server_notice", Mock_io);
    ("startup.rs", 1659, "startup_thread_started_discards_another_threads_buffered_events", Mock_io);
    ("startup.rs", 1726, "startup_thread_started_does_not_replay_resolved_approval", Mock_io);
    ("startup.rs", 1774, "subagent_approval_respects_root_ownership", Snapshot_golden);
    ("startup.rs", 1894, "startup_thread_start_failure_returns_error", Snapshot_golden);
    ("startup.rs", 1926, "stale_startup_thread_started_removes_local_routing_state", Mock_io);
    ("startup.rs", 1990, "ignore_same_thread_resume_reports_noop_for_current_thread", Mock_io);
    ("startup.rs", 2023, "ignore_same_thread_resume_allows_reattaching_displayed_inactive_thread", Mock_io);
    ("startup.rs", 2042, "ignore_same_thread_resume_allows_retrying_read_only_view", Mock_io);
    ("startup.rs", 2089, "read_only_startup_keeps_initial_prompt_as_draft", Mock_io);
    ("startup.rs", 2126, "windows_sandbox_config_refresh_uses_connected_server", Snapshot_golden);
    ("startup.rs", 2199, "provider_resume_keeps_history_readable_and_retries_after_configuration_restored", Mock_io);
    ("startup.rs", 2205, "provider_resume_retries_via_overview_preserve_fresh_errors_and_drafts", Mock_io);
    ("startup.rs", 2210, "provider_resume_retries_via_picker_preserve_fresh_errors_and_drafts", Mock_io);
    ("startup.rs", 2320, "cloud_switch_wait_applies_navigation_before_polling_terminal_input", Mock_io);
    ("view_routing_tests.rs", 73, "navigation_releases_older_idle_roots_but_keeps_working_roots", Pure_semantic);
    ("view_routing_tests.rs", 78, "cold_open_releases_idle_roots_while_retaining_the_current_task", Mock_io);
    ("view_routing_tests.rs", 217, "connector_changes_invalidate_parked_views_on_their_backend", Mock_io);
    ("view_routing_tests.rs", 251, "invalidated_root_unsubscribes_only_after_its_child_and_request_finish", Mock_io);
    ("view_routing_tests.rs", 365, "callbacks_follow_the_original_widget_until_replaced", Mock_io);
    ("view_routing_tests.rs", 402, "parked_editors_apply_account_updates_only_to_compatible_providers", Mock_io);
    ("view_routing_tests.rs", 465, "parked_tool_preserves_native_output_order", Mock_io);
    ("view_routing_tests.rs", 534, "parked_view_coalesces_refreshes_and_expires_navigation", Mock_io);
    ("view_routing_tests.rs", 626, "warm_cloud_editors_keep_their_own_plugin_picker_refresh", Mock_io);
    ("view_routing_tests.rs", 741, "parked_inventory_keeps_every_request_and_result", Mock_io);
    ("view_routing_tests.rs", 790, "slow_cloud_login_hides_rows_until_the_same_check_finishes", Mock_io);
    ("view_routing_tests.rs", 829, "cloud_skill_lookup_survives_editor_replacement_and_stays_with_its_account", Snapshot_golden);
    ("view_routing_tests.rs", 999, "widget_callbacks_preserve_connection_and_view_addresses", Mock_io);
    ("view_routing_tests.rs", 1023, "parked_editors_revalidate_account_and_app_changes_on_their_backend", Mock_io);
    ("view_routing_tests.rs", 1149, "restoring_or_replacing_an_editor_recovers_undispatched_input_once", Mock_io);
    ("view_routing_tests.rs", 1243, "switching_as_a_turn_finishes_keeps_its_queued_side_command", Mock_io);
    ("view_routing_tests.rs", 1293, "detached_peer_keeps_callbacks_pages_and_the_active_command", Mock_io);
    ("view_routing_tests.rs", 1392, "stream_loss_stops_passive_turns_only_on_the_affected_backend", Mock_io);
    ("view_routing_tests.rs", 1430, "local_history_reads_keep_their_address_after_switching_backends", Mock_io);
    ("view_routing_tests.rs", 1462, "parked_command_requires_full_history_when_its_completion_is_missing", Mock_io);
    ("view_routing_tests.rs", 1529, "activation_presents_only_requests_still_pending_in_the_ledger", Mock_io);
    ("view_routing_tests.rs", 1570, "gap_recovery_revalidates_requests_in_a_running_turn", Mock_io);
    ("view_routing_tests.rs", 1644, "closing_settings_before_switching_settles_only_the_original_queue", Mock_io);
    ("view_routing_tests.rs", 1697, "server_permission_confirmation_settles_its_editor_after_switching", Mock_io);
    ("view_routing_tests.rs", 1738, "parked_editor_keeps_accepted_permission_actions_in_order", Mock_io);
    ("view_routing_tests.rs", 1827, "history_search_uses_the_retained_editors_store_without_its_channel", Pure_semantic);
    ("view_routing_tests.rs", 1893, "invalidated_root_unsubscribes_after_its_child_finishes", Mock_io);
    ("view_routing_tests.rs", 1957, "invalidated_root_survives_failed_unsubscribe_until_stream_replacement", Mock_io);
    ("view_routing_tests.rs", 1996, "parked_image_links_use_the_originating_workspace", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 115
  && count Pure_semantic = 38
  && count Mock_io = 63
  && count Render_frame = 0
  && count Snapshot_golden = 13
  && count Platform_blocked = 1
  && skipped_platform_blocked = 1
