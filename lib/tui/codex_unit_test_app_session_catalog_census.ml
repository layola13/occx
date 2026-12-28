(* Unit-test surface, tui support round 6 line A census
   (2026-12-27).  App session/catalog cluster on the
   round-5 integrated base (registered 4,400, residual
   3,007 of 7,407): new_session_tests remaining 38
   (first test already registered round 5 A) +
   realtime_requests 25 + model_catalog 15 +
   rate_limits 11 = 89 gross, all net new, checked by
   name against every prior codex_unit_test_*census*.ml
   and the verdicts registry (none census-named before);
   bottom_pane/chatwidget/widgets/keymap lines avoided.
   Lion four-way by primary assertion surface below;
   dual caliber A+B semantic versus D snapshot entries,
   never mixed; snapshot format frozen, state/wording
   pinned, no auto-accept; C platform blocked 0 whole
   tests (windows path in voice snapshot directory is a
   data branch simulated on Linux).  Census alone does
   not reduce the residual; pins live in
   codex_unit_test_app_session_catalog_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/tests/new_session_tests.rs";
    "src/app/tests/realtime_requests.rs";
    "src/app/tests/model_catalog.rs";
    "src/app/tests/rate_limits.rs" ]

let entries =
  [
    ("new_session_tests.rs", 72, "interactive_named_resume_waits_for_the_source_turn_and_keeps_approvals_live", Snapshot_golden);
    ("new_session_tests.rs", 172, "cloud_resume_by_id_points_to_picker_for_unopened_chat", Snapshot_golden);
    ("new_session_tests.rs", 200, "new_and_resumed_sessions_use_quota_for_the_active_provider", Mock_io);
    ("new_session_tests.rs", 514, "cloud_fresh_session_refreshes_account_without_project_config", Snapshot_golden);
    ("new_session_tests.rs", 636, "new_session_on_same_provider_preserves_quota_and_pending_recovery", Mock_io);
    ("new_session_tests.rs", 751, "switching_to_a_cached_side_chat_clears_the_previous_providers_quota", Mock_io);
    ("new_session_tests.rs", 815, "thread_account_uses_only_a_matching_server_default", Pure_semantic);
    ("new_session_tests.rs", 869, "new_sessions_preserve_yolo_launch_and_later_permission_choices", Mock_io);
    ("new_session_tests.rs", 962, "new_session_preserves_vim_line_yank", Snapshot_golden);
    ("new_session_tests.rs", 1014, "widget_replacement_preserves_mention_usage_with_history_disabled", Snapshot_golden);
    ("new_session_tests.rs", 1077, "replacement_uses_server_defaults_and_preserves_explicit_launch_settings", Mock_io);
    ("new_session_tests.rs", 1366, "plan_implementation_reads_approved_plan_file_in_fresh_session", Snapshot_golden);
    ("new_session_tests.rs", 1471, "plan_implementation_handles_unavailable_attachment", Pure_semantic);
    ("new_session_tests.rs", 1483, "plan_implementation_cancels_only_its_cloud_inventory_refresh", Mock_io);
    ("new_session_tests.rs", 1637, "replacement_failure_keeps_current_task_and_restores_input", Mock_io);
    ("new_session_tests.rs", 1797, "backend_handoff_errors_are_snapshotted", Snapshot_golden);
    ("new_session_tests.rs", 1864, "a_conflicting_fork_or_start_keeps_the_original_editors", Mock_io);
    ("new_session_tests.rs", 1929, "start_accepts_a_shared_id_but_resume_requires_the_requested_id", Pure_semantic);
    ("new_session_tests.rs", 2000, "resumed_backend_handoff_detaches_through_the_source_connection", Pure_semantic);
    ("new_session_tests.rs", 2005, "resumed_backend_handoff_keeps_a_running_source_subscribed", Mock_io);
    ("new_session_tests.rs", 2312, "backend_handoff_restores_a_live_blank_session_without_resuming_it", Pure_semantic);
    ("new_session_tests.rs", 2322, "backend_handoff_restores_a_live_blank_session_on_an_older_server", Pure_semantic);
    ("new_session_tests.rs", 2333, "backend_handoff_falls_back_when_the_first_turn_page_is_unsupported", Pure_semantic);
    ("new_session_tests.rs", 2343, "backend_handoff_reads_saved_turns_instead_of_reusing_a_stale_blank", Pure_semantic);
    ("new_session_tests.rs", 2353, "backend_handoff_keeps_resumed_settings_for_populated_task_draft", Pure_semantic);
    ("new_session_tests.rs", 2363, "same_backend_reopen_recovers_history_for_a_stale_blank", Mock_io);
    ("new_session_tests.rs", 2806, "replacement_preserves_remote_launch_paths_and_older_servers", Mock_io);
    ("new_session_tests.rs", 2887, "returning_to_cloud_replays_a_turn_identified_after_navigation", Mock_io);
    ("new_session_tests.rs", 2945, "fresh_session_saves_input_restored_by_a_queued_interrupt", Mock_io);
    ("new_session_tests.rs", 3041, "create_statusline_keeps_the_draft_editable", Mock_io);
    ("new_session_tests.rs", 3132, "provider_continuation_starts_current_provider_and_drafts_saved_reference", Snapshot_golden);
    ("new_session_tests.rs", 3295, "backend_cycling_waits_for_foreground_and_parked_voice_calls", Mock_io);
    ("new_session_tests.rs", 3359, "cloud_switch_wait_keeps_draft_editable_without_submitting_to_local", Mock_io);
    ("new_session_tests.rs", 3455, "cloud_switch_wait_quits_on_ctrl_c_before_adopting_the_thread", Mock_io);
    ("new_session_tests.rs", 3491, "cloud_switch_wait_ctrl_c_clears_buffered_draft_before_quitting", Mock_io);
    ("new_session_tests.rs", 3533, "cloud_switch_wait_routes_ctrl_d_to_the_draft_or_queues_shutdown", Mock_io);
    ("new_session_tests.rs", 3572, "cloud_switch_wait_preserves_legacy_vim_escape_and_search_acceptance", Mock_io);
    ("new_session_tests.rs", 3628, "cloud_switch_wait_displays_pending_submission_hint", Snapshot_golden);
    ("realtime_requests.rs", 43, "voice_snapshot_directory_keeps_header_width_for_windows_paths", Snapshot_golden);
    ("realtime_requests.rs", 148, "remote_voice_start_routes_v3_offer_and_effective_preference", Mock_io);
    ("realtime_requests.rs", 314, "voice_cancel_restart_only_attaches_the_new_attempt", Mock_io);
    ("realtime_requests.rs", 417, "shutdown_stops_backend_voice_once_through_app_server", Mock_io);
    ("realtime_requests.rs", 445, "stalled_sleep_stop_allows_the_app_to_process_the_logical_close", Mock_io);
    ("realtime_requests.rs", 487, "stalled_voice_stop_leaves_time_for_shutdown_unsubscribe", Mock_io);
    ("realtime_requests.rs", 520, "switching_agent_threads_preserves_backend_voice_and_routes_pending_speech", Mock_io);
    ("realtime_requests.rs", 675, "switching_threads_keeps_the_source_voice_partial_only_on_reattach", Snapshot_golden);
    ("realtime_requests.rs", 767, "queued_voice_caption_after_switch_returns_once_to_its_source_thread", Mock_io);
    ("realtime_requests.rs", 907, "replay_reconciles_only_matching_voice_captions_one_for_one", Snapshot_golden);
    ("realtime_requests.rs", 992, "retained_caption_consumes_only_one_matching_answer_fallback_on_reattach", Mock_io);
    ("realtime_requests.rs", 1054, "inactive_voice_replay_is_bounded_and_discarded_with_its_thread", Pure_semantic);
    ("realtime_requests.rs", 1095, "buffered_voice_items_reconcile_captions_after_thread_switch", Snapshot_golden);
    ("realtime_requests.rs", 1175, "unrendered_buffered_items_do_not_consume_retained_captions", Mock_io);
    ("realtime_requests.rs", 1281, "switching_after_voice_ends_keeps_the_caption_for_display_and_replay", Mock_io);
    ("realtime_requests.rs", 1312, "completed_voice_caption_survives_repeated_thread_replacement", Snapshot_golden);
    ("realtime_requests.rs", 1418, "inactive_caption_precedes_later_buffered_turn_without_start_event", Mock_io);
    ("realtime_requests.rs", 1491, "rejected_realtime_speech_restores_the_delegated_final_answer", Snapshot_golden);
    ("realtime_requests.rs", 1589, "switching_threads_retains_undelivered_voice_answer_after_replay_eviction", Mock_io);
    ("realtime_requests.rs", 1882, "delegated_final_speech_reaches_app_server_once_and_stale_speech_is_rejected", Mock_io);
    ("realtime_requests.rs", 2076, "remote_voice_catalog_success_and_failure", Snapshot_golden);
    ("realtime_requests.rs", 2164, "microphone_channel_is_persisted_locally_and_reloaded", Mock_io);
    ("realtime_requests.rs", 2206, "audio_devices_are_persisted_and_input_changes_clear_channels", Mock_io);
    ("realtime_requests.rs", 2276, "microphone_channel_is_machine_local_across_project_and_remote_transitions", Mock_io);
    ("realtime_requests.rs", 2338, "microphone_discovery_ignores_another_threads_completion", Mock_io);
    ("model_catalog.rs", 27, "queued_model_choice_expires_when_the_default_provider_changes", Mock_io);
    ("model_catalog.rs", 75, "model_picker_refresh_updates_app_catalog_from_app_server", Mock_io);
    ("model_catalog.rs", 324, "model_migration_prompt_only_shows_for_deprecated_models", Pure_semantic);
    ("model_catalog.rs", 343, "retired_model_migration_respects_catalog_metadata", Pure_semantic);
    ("model_catalog.rs", 368, "select_model_availability_nux_picks_only_eligible_model", Pure_semantic);
    ("model_catalog.rs", 393, "select_model_availability_nux_does_not_fall_back_to_older_announcement", Pure_semantic);
    ("model_catalog.rs", 422, "select_model_availability_nux_uses_existing_model_order_as_priority", Pure_semantic);
    ("model_catalog.rs", 454, "select_model_availability_nux_returns_none_when_all_models_are_exhausted", Pure_semantic);
    ("model_catalog.rs", 476, "prepare_startup_tooltip_override_persists_model_availability_nux_count", Mock_io);
    ("model_catalog.rs", 536, "accepted_model_migration_persists_target_default_reasoning_effort", Snapshot_golden);
    ("model_catalog.rs", 676, "model_migration_prompt_respects_hide_flag_and_self_target", Pure_semantic);
    ("model_catalog.rs", 725, "model_migration_prompt_skips_when_target_missing_or_hidden", Pure_semantic);
    ("model_catalog.rs", 767, "model_migration_prompt_shows_for_hidden_model", Snapshot_golden);
    ("model_catalog.rs", 847, "routing_ready_catalog_enables_reasoning_before_first_prompt", Mock_io);
    ("model_catalog.rs", 967, "startup_catalog_reply_expires_on_account_or_provider_change", Mock_io);
    ("rate_limits.rs", 122, "remote_account_retries_without_params_on_legacy_server", Mock_io);
    ("rate_limits.rs", 162, "monthly_provider_notice_waits_for_fresh_spend_after_a_thread_switch", Mock_io);
    ("rate_limits.rs", 251, "provider_usage_refreshes_status_and_rejects_stale_thread_reads", Mock_io);
    ("rate_limits.rs", 552, "backend_banner_state_survives_widget_replacement", Mock_io);
    ("rate_limits.rs", 601, "accepted_rate_limit_read_updates_billing_after_its_status_card_is_gone", Mock_io);
    ("rate_limits.rs", 659, "rolling_workspace_hard_stops_invalidate_older_rate_limit_reads", Mock_io);
    ("rate_limits.rs", 717, "stale_rate_limit_reads_preserve_newer_workspace_hard_stop_for_every_origin", Mock_io);
    ("rate_limits.rs", 847, "stale_rate_limit_read_does_not_dismiss_visible_workspace_advisory", Mock_io);
    ("rate_limits.rs", 904, "post_hard_stop_rate_limit_read_clears_recovered_workspace_limit", Mock_io);
    ("rate_limits.rs", 963, "failed_rate_limit_read_preserves_visible_backend_banner", Mock_io);
    ("rate_limits.rs", 1007, "backend_banner_reads_ignore_older_completions", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 89
  && count Pure_semantic = 18
  && count Mock_io = 53
  && count Snapshot_golden = 18
  && count Render_frame = 0
  && count Platform_blocked = 0
  && count Pure_semantic + count Mock_io
     + count Snapshot_golden = 89
