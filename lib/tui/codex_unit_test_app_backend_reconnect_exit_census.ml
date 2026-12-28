(* Unit-test surface, tui support A-line expansion
   census (2026-12-27).  App backend reconnect /
   ownership / banner / disconnect / background-exit
   cluster, all under src/app/tests/: active_reconnect
   9 + backend_banner_fallback 6 + backend_banner_
   recovery 9 + backend_banner_startup 1 +
   backend_event 3 + backend_ownership 10 +
   backend_sessions 4 + disconnect 7 +
   background_reconnect 1 + navigation_reconnect 1 +
   background_exit 19 + background_task_defaults 9 +
   archived_thread 3 = 82 of the 7,407 denominator.
   Lion four-way: Pure_semantic = A, Mock_io = B
   (app-server/cloud/daemon harness mocked, assertions
   pinned), Snapshot_golden = D (frame/golden format
   frozen, state/wording pinned), Platform_blocked = C
   (1: cfg(windows) disconnect_releases_pending_
   editor_input, frozen and skip-counted, not fake-
   cleared; windows sandbox / shell-command arms in
   navigation_reconnect and background_exit are data
   branches whose Linux arms run).  Census alone does
   not reduce the residual; executable pins live in
   codex_unit_test_app_backend_reconnect_exit_checks.
   Dual caliber: A+B semantic pins (51) and D snapshot
   entries (30) are reported separately, never mixed;
   C blocked (1) is a visible skip. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/tests/active_reconnect_tests.rs";
    "src/app/tests/backend_banner_fallback_tests.rs";
    "src/app/tests/backend_banner_recovery_tests.rs";
    "src/app/tests/backend_banner_startup_tests.rs";
    "src/app/tests/backend_event_tests.rs";
    "src/app/tests/backend_ownership_tests.rs";
    "src/app/tests/backend_sessions_tests.rs";
    "src/app/tests/disconnect_tests.rs";
    "src/app/tests/background_reconnect_tests.rs";
    "src/app/tests/navigation_reconnect_tests.rs";
    "src/app/tests/background_exit_tests.rs";
    "src/app/tests/background_task_defaults_tests.rs";
    "src/app/tests/archived_thread_tests.rs" ]

let entries =
  [
    ("active_reconnect_tests.rs", 16, "disconnect_releases_pending_editor_input", Platform_blocked);
    ("active_reconnect_tests.rs", 32, "reconnect_restores_history_permissions_and_resumes_unsent_input", Snapshot_golden);
    ("active_reconnect_tests.rs", 592, "reconnect_reconciles_offscreen_pending_profile_before_restoring_permissions", Snapshot_golden);
    ("active_reconnect_tests.rs", 755, "reconnect_undoes_daybreak_only_if_the_model_switch_did_not_commit", Mock_io);
    ("active_reconnect_tests.rs", 813, "reconnect_exhaustion_and_unknown_initial_thread_stay_offline", Snapshot_golden);
    ("active_reconnect_tests.rs", 936, "reconnect_timeout_during_typing_requires_confirming_draft_loss", Snapshot_golden);
    ("active_reconnect_tests.rs", 997, "reconnect_allows_slow_hydration_but_bounds_a_stalled_server", Snapshot_golden);
    ("active_reconnect_tests.rs", 1153, "interrupt_failure_reaches_its_original_store_while_another_backend_is_offline", Mock_io);
    ("active_reconnect_tests.rs", 1197, "interrupt_failure_displays_once_when_replay_beats_live_delivery", Mock_io);
    ("backend_banner_fallback_tests.rs", 49, "backend_banner_fallback_updates_task_settings_and_keeps_notice", Snapshot_golden);
    ("backend_banner_fallback_tests.rs", 180, "backend_banner_fallback_uses_current_task_and_accepted_generation", Mock_io);
    ("backend_banner_fallback_tests.rs", 233, "returning_to_a_parked_task_releases_its_first_prompt_on_the_recovered_model", Mock_io);
    ("backend_banner_fallback_tests.rs", 274, "backend_banner_fallback_keeps_existing_recovery_without_candidate", Snapshot_golden);
    ("backend_banner_fallback_tests.rs", 312, "backend_banner_fallback_handles_settings_failure_and_queued_manual_selection", Snapshot_golden);
    ("backend_banner_fallback_tests.rs", 478, "backend_banner_fallback_preserves_permissions_for_first_eligible_cyber_model", Mock_io);
    ("backend_banner_recovery_tests.rs", 58, "new_chat_without_a_chatgpt_account_rejects_stale_recovery", Mock_io);
    ("backend_banner_recovery_tests.rs", 123, "luna_reserve_periodic_refresh_adapts_without_an_experiment_banner", Mock_io);
    ("backend_banner_recovery_tests.rs", 196, "backend_banner_limit_error_refreshes_again_after_intervening_rolling_hard_stop", Mock_io);
    ("backend_banner_recovery_tests.rs", 369, "backend_banner_recovery_follows_rolling_invalidation_without_another_error", Mock_io);
    ("backend_banner_recovery_tests.rs", 383, "backend_banner_rolling_only_recovery_holds_new_input", Mock_io);
    ("backend_banner_recovery_tests.rs", 434, "backend_banner_account_changes_invalidate_pending_recovery", Mock_io);
    ("backend_banner_recovery_tests.rs", 494, "backend_banner_reset_redemption_rejects_pre_reset_content", Mock_io);
    ("backend_banner_recovery_tests.rs", 593, "backend_banner_post_reset_read_preserves_newer_recovery_hold", Pure_semantic);
    ("backend_banner_recovery_tests.rs", 628, "backend_banner_recovery_coalesces_until_newer_epoch_can_be_read", Pure_semantic);
    ("backend_banner_startup_tests.rs", 7, "backend_banner_fallback_applies_before_initial_and_queued_startup_prompts", Mock_io);
    ("backend_event_tests.rs", 15, "background_archive_and_delete_remove_only_owned_rows", Mock_io);
    ("backend_event_tests.rs", 172, "foreign_backend_events_leave_thread_cache_and_connection_untouched", Snapshot_golden);
    ("backend_event_tests.rs", 318, "transport_events_retain_the_session_backend", Pure_semantic);
    ("backend_ownership_tests.rs", 16, "foreign_backend_selection_cannot_resume_same_id_or_unarchive", Snapshot_golden);
    ("backend_ownership_tests.rs", 162, "cancelled_saved_opening_keeps_a_concurrent_background_subscription", Mock_io);
    ("backend_ownership_tests.rs", 205, "saved_release_preserves_only_a_competing_foreground_resume", Mock_io);
    ("backend_ownership_tests.rs", 259, "failed_background_resume_releases_only_unclaimed_subscriptions", Mock_io);
    ("backend_ownership_tests.rs", 355, "selected_view_reserves_its_thread_before_backend_registration", Pure_semantic);
    ("backend_ownership_tests.rs", 374, "startup_fallback_requires_no_established_backend", Pure_semantic);
    ("backend_ownership_tests.rs", 432, "auxiliary_picker_connection_preserves_backend_selection", Mock_io);
    ("backend_ownership_tests.rs", 487, "startup_rejects_foreign_resume_and_fork_before_requests", Mock_io);
    ("backend_ownership_tests.rs", 532, "prepared_resume_cannot_activate_through_another_backend", Snapshot_golden);
    ("backend_ownership_tests.rs", 581, "read_only_resume_reconciles_receipts_before_writable_retry", Mock_io);
    ("backend_sessions_tests.rs", 29, "local_and_hosted_editors_offer_connected_cloud_tasks", Mock_io);
    ("backend_sessions_tests.rs", 261, "late_cloud_discovery_preserves_the_local_draft_and_owns_shutdown", Mock_io);
    ("backend_sessions_tests.rs", 347, "backend_sessions_parked_request_does_not_hide_disconnect", Mock_io);
    ("backend_sessions_tests.rs", 548, "backend_sessions_poll_three_sources_and_isolate_closed_or_paused_streams", Mock_io);
    ("disconnect_tests.rs", 28, "lost_mutation_reply_preserves_work_without_resubmitting", Snapshot_golden);
    ("disconnect_tests.rs", 255, "disconnected_command_center_keeps_input_and_blocks_actions", Snapshot_golden);
    ("disconnect_tests.rs", 312, "disconnected_config_panel_keeps_input", Mock_io);
    ("disconnect_tests.rs", 385, "remote_disconnect_retires_voice_before_reconnecting", Mock_io);
    ("disconnect_tests.rs", 506, "reconnect_rechecks_managed_statusline_before_resuming_a_saved_provider", Mock_io);
    ("disconnect_tests.rs", 601, "lost_initial_thread_reply_keeps_startup_draft_offline", Mock_io);
    ("disconnect_tests.rs", 682, "rejected_initial_thread_start_reconnects_and_submits_prompt_once", Snapshot_golden);
    ("background_reconnect_tests.rs", 12, "local_daemon_reconnects_while_cloud_keeps_its_draft", Mock_io);
    ("navigation_reconnect_tests.rs", 14, "reconnect_daemon_command_center_after_socket_replacement_without_a_conversation", Snapshot_golden);
    ("background_exit_tests.rs", 4, "external_writer_view_quits_with_ctrl_c_or_q", Mock_io);
    ("background_exit_tests.rs", 42, "embedded_quit_confirms_stopping_a_running_side_conversation", Snapshot_golden);
    ("background_exit_tests.rs", 78, "external_writer_view_preserves_draft_from_keys_and_paste", Mock_io);
    ("background_exit_tests.rs", 148, "external_writer_view_opens_agents_with_left_and_vim_h", Mock_io);
    ("background_exit_tests.rs", 193, "external_writer_view_respects_remapped_left", Snapshot_golden);
    ("background_exit_tests.rs", 238, "daemon_disconnect_exit_summary_before_and_after_turn_completion", Snapshot_golden);
    ("background_exit_tests.rs", 332, "remote_disconnect_exit_summary_does_not_require_a_local_rollout_or_print_credentials", Snapshot_golden);
    ("background_exit_tests.rs", 362, "embedded_exit_keeps_the_session_summary", Snapshot_golden);
    ("background_exit_tests.rs", 437, "daemon_ctrl_c_shows_background_exit_menu_and_escape_dismisses_it", Snapshot_golden);
    ("background_exit_tests.rs", 472, "cancel_task_interrupts_without_exiting", Mock_io);
    ("background_exit_tests.rs", 498, "run_in_background_detaches_without_interrupting_main_or_side_threads", Mock_io);
    ("background_exit_tests.rs", 531, "exit_interrupts_before_requesting_shutdown", Snapshot_golden);
    ("background_exit_tests.rs", 671, "daemon_ctrl_c_closes_running_side_thread_and_returns_to_parent", Mock_io);
    ("background_exit_tests.rs", 701, "daemon_ctrl_c_hides_background_exit_for_running_background_side_thread", Snapshot_golden);
    ("background_exit_tests.rs", 748, "daemon_ctrl_c_hides_background_exit_with_queued_follow_up", Mock_io);
    ("background_exit_tests.rs", 771, "non_daemon_ctrl_c_keeps_interrupt_behavior", Mock_io);
    ("background_exit_tests.rs", 797, "daemon_ctrl_c_with_draft_preserves_composer_cancellation", Mock_io);
    ("background_exit_tests.rs", 817, "daemon_ctrl_c_during_paste_burst_does_not_show_exit_menu", Mock_io);
    ("background_exit_tests.rs", 837, "daemon_ctrl_c_during_mcp_startup_does_not_show_background_exit_menu", Mock_io);
    ("background_task_defaults_tests.rs", 63, "command_center_new_keeps_startup_draft_visible_through_handoff", Snapshot_golden);
    ("background_task_defaults_tests.rs", 139, "review_regression_agents_overview_creation_is_fresh_but_returning_is_not", Snapshot_golden);
    ("background_task_defaults_tests.rs", 205, "command_center_new_reads_server_defaults_for_actual_destination", Mock_io);
    ("background_task_defaults_tests.rs", 435, "command_center_new_preserves_explicit_choices_and_managed_defaults", Mock_io);
    ("background_task_defaults_tests.rs", 546, "command_center_new_read_failure_keeps_overview_and_does_not_start", Snapshot_golden);
    ("background_task_defaults_tests.rs", 647, "command_center_new_preserves_permissions_across_sessions", Mock_io);
    ("background_task_defaults_tests.rs", 713, "command_center_new_preserves_only_selected_server_profiles", Mock_io);
    ("background_task_defaults_tests.rs", 894, "command_center_new_restores_blank_drafts_and_builtin_permissions", Snapshot_golden);
    ("background_task_defaults_tests.rs", 1100, "command_center_new_checkout_and_worktree_preserve_source_and_default_branch", Snapshot_golden);
    ("archived_thread_tests.rs", 6, "archived_thread_notice_blocks_input_and_unarchives_with_draft", Snapshot_golden);
    ("archived_thread_tests.rs", 159, "archived_thread_notice_retains_draft_when_recovery_fails", Mock_io);
    ("archived_thread_tests.rs", 213, "unarchived_child_writer_conflict_preserves_retry_notice_and_draft", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 82
  && count Pure_semantic = 5
  && count Mock_io = 46
  && count Render_frame = 0
  && count Snapshot_golden = 30
  && count Platform_blocked = 1
  && skipped_platform_blocked = 1
