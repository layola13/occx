(* Unit-test surface, tui support round 4 line A census
   (2026-12-27).  App thread/event/lifecycle cluster: the
   first 85 tests of src/app/tests.rs, contiguous from
   pasted_text_normalizes_mixed_line_endings_at_app_boundary
   (line 291) through
   side_thread_snapshot_skips_session_header_preamble
   (line 8306), of the 7,407 denominator.  Checked by name
   against every codex_unit_test_*census*.ml and the
   verdicts registry: none of these 85 names was previously
   census-registered (earlier scenario transcriptions in
   checks modules were never census-registered and do not
   count), so gross = net new 85.  Lion four-way:
   Pure_semantic = A, Mock_io = B (app-server/channel/fs/
   config harness mocked, order and outcome pinned),
   Snapshot_golden = D (frame/golden format frozen,
   state/wording pinned), Platform_blocked = C (0; the
   windows-sandbox-host fields in this segment are data
   branches simulated on Linux, nothing skip-counted,
   nothing fake-cleared).  Dual caliber, never mixed:
   A+B semantic pins versus D snapshot entries, counted in
   census_pin below.  Census alone does not reduce the
   residual; executable pins live in
   codex_unit_test_app_thread_event_lifecycle_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files = [ "src/app/tests.rs" ]

let entries =
  [
    ("tests.rs", 291, "pasted_text_normalizes_mixed_line_endings_at_app_boundary", Snapshot_golden);
    ("tests.rs", 314, "program_status_acknowledges_deliberate_mouse_events", Mock_io);
    ("tests.rs", 372, "duplicate_named_resume_renders_error_without_replacing_current_session", Snapshot_golden);
    ("tests.rs", 463, "chat_widget_frame_reuses_active_cell_height_across_frame_passes", Mock_io);
    ("tests.rs", 533, "handle_mcp_inventory_result_respects_origin_thread", Mock_io);
    ("tests.rs", 579, "bypass_hook_trust_startup_warning_snapshot", Snapshot_golden);
    ("tests.rs", 592, "cyber_model_auto_review_notice_snapshot", Snapshot_golden);
    ("tests.rs", 616, "external_editor_writable_directory_rejected_snapshot", Snapshot_golden);
    ("tests.rs", 662, "enqueue_primary_thread_session_replays_buffered_approval_after_attach", Mock_io);
    ("tests.rs", 812, "resolved_buffered_approval_does_not_become_actionable_after_drain", Mock_io);
    ("tests.rs", 870, "background_resolution_keeps_matching_foreground_user_input_visible", Mock_io);
    ("tests.rs", 940, "enqueue_primary_thread_session_replays_turns_before_initial_prompt_submit", Mock_io);
    ("tests.rs", 1011, "reset_thread_event_state_aborts_listener_tasks", Mock_io);
    ("tests.rs", 1109, "history_lookup_response_is_routed_to_requesting_thread", Mock_io);
    ("tests.rs", 1177, "active_thread_drain_yields_after_frame_deadline_without_dropping_events", Mock_io);
    ("tests.rs", 1274, "selected_side_thread_close_is_handled_by_foreground_event_owner", Mock_io);
    ("tests.rs", 1333, "replay_thread_snapshot_renders_only_retained_agent_message_deltas", Snapshot_golden);
    ("tests.rs", 1409, "replay_thread_snapshot_restores_draft_and_queued_input", Pure_semantic);
    ("tests.rs", 1492, "replay_thread_snapshot_restores_the_matching_safety_buffer_prompt", Pure_semantic);
    ("tests.rs", 1549, "active_turn_id_for_thread_uses_snapshot_turns", Pure_semantic);
    ("tests.rs", 1569, "replayed_turn_complete_submits_restored_queued_follow_up", Pure_semantic);
    ("tests.rs", 1636, "replay_only_thread_keeps_restored_queue_visible", Pure_semantic);
    ("tests.rs", 1699, "replay_thread_snapshot_keeps_queue_when_running_state_only_comes_from_snapshot", Pure_semantic);
    ("tests.rs", 1750, "replay_thread_snapshot_in_progress_turn_restores_running_queue_state", Pure_semantic);
    ("tests.rs", 1801, "replay_thread_snapshot_in_progress_turn_restores_running_state_without_input_state", Pure_semantic);
    ("tests.rs", 1826, "replay_thread_snapshot_does_not_submit_queue_before_replay_catches_up", Pure_semantic);
    ("tests.rs", 1929, "replay_thread_snapshot_restores_pending_pastes_for_submit", Pure_semantic);
    ("tests.rs", 1989, "replay_thread_snapshot_restores_collaboration_mode_for_draft_submit", Pure_semantic);
    ("tests.rs", 2075, "replay_thread_snapshot_restores_collaboration_mode_without_input", Pure_semantic);
    ("tests.rs", 2146, "replayed_interrupted_turn_restores_queued_input_to_composer", Pure_semantic);
    ("tests.rs", 2200, "token_usage_update_refreshes_status_line_with_runtime_context_window", Mock_io);
    ("tests.rs", 2245, "collab_receiver_notification_does_not_cache_not_found_thread", Pure_semantic);
    ("tests.rs", 2282, "archived_untracked_threads_do_not_appear_in_agent_picker", Snapshot_golden);
    ("tests.rs", 2401, "open_agent_picker_keeps_missing_threads_for_replay", Mock_io);
    ("tests.rs", 2434, "open_agent_picker_preserves_cached_metadata_for_replay_threads", Mock_io);
    ("tests.rs", 2472, "open_agent_picker_preserves_running_hints_until_observed_completion", Mock_io);
    ("tests.rs", 2560, "open_agent_picker_clears_running_hint_from_completed_snapshot", Mock_io);
    ("tests.rs", 2600, "open_agent_picker_selects_path_backed_agent", Snapshot_golden);
    ("tests.rs", 2695, "open_agent_picker_refreshes_replay_only_path_backed_liveness", Mock_io);
    ("tests.rs", 2733, "open_agent_picker_prunes_terminal_metadata_only_threads", Mock_io);
    ("tests.rs", 2756, "open_agent_picker_marks_terminal_read_errors_closed", Mock_io);
    ("tests.rs", 2790, "open_agent_picker_marks_loaded_threads_open", Mock_io);
    ("tests.rs", 2832, "selected_and_resumed_threads_use_server_capability_for_v1_and_v2_children", Snapshot_golden);
    ("tests.rs", 3126, "attach_live_thread_for_selection_rejects_empty_non_ephemeral_fallback_threads", Mock_io);
    ("tests.rs", 3167, "attach_live_thread_for_selection_rejects_unmaterialized_fallback_threads", Mock_io);
    ("tests.rs", 4063, "handle_start_side_seeds_navigation_before_thread_started", Mock_io);
    ("tests.rs", 5803, "side_close_key_cannot_accept_a_replacing_approval", Pure_semantic);
    ("tests.rs", 5872, "select_uncached_agent_thread_still_refreshes_liveness", Mock_io);
    ("tests.rs", 5896, "open_agent_picker_prompts_when_subagents_disabled", Snapshot_golden);
    ("tests.rs", 5935, "update_memory_settings_persists_and_updates_widget_config", Mock_io);
    ("tests.rs", 5994, "update_memory_settings_updates_current_thread_memory_mode", Mock_io);
    ("tests.rs", 6043, "reset_memories_clears_local_memory_directories", Mock_io);
    ("tests.rs", 6075, "server_only_profile_selection_keeps_turns_on_the_selected_profile", Snapshot_golden);
    ("tests.rs", 6223, "apply_permission_profile_selection_preserves_loader_overrides", Mock_io);
    ("tests.rs", 6311, "update_feature_flags_enabling_guardian_selects_auto_review", Pure_semantic);
    ("tests.rs", 6415, "update_feature_flags_disabling_guardian_clears_review_policy_and_restores_default", Pure_semantic);
    ("tests.rs", 6508, "update_feature_flags_enabling_guardian_overrides_explicit_manual_review_policy", Pure_semantic);
    ("tests.rs", 6576, "update_feature_flags_disabling_guardian_clears_manual_review_policy_without_history", Pure_semantic);
    ("tests.rs", 6636, "open_agent_picker_allows_existing_agent_threads_when_feature_is_disabled", Pure_semantic);
    ("tests.rs", 6660, "refresh_pending_thread_approvals_only_lists_inactive_threads", Mock_io);
    ("tests.rs", 6705, "inactive_thread_approval_bubbles_into_active_view", Mock_io);
    ("tests.rs", 6758, "side_defers_parent_approval_overlay_until_parent_replay", Pure_semantic);
    ("tests.rs", 6832, "replay_snapshot_with_pending_request_retains_warnings_without_covering_approval", Pure_semantic);
    ("tests.rs", 6886, "side_defers_subagent_approval_overlay_until_side_exits", Pure_semantic);
    ("tests.rs", 6968, "inactive_thread_exec_approval_preserves_context", Pure_semantic);
    ("tests.rs", 7046, "inactive_thread_exec_approval_splits_shell_wrapped_command", Pure_semantic);
    ("tests.rs", 7090, "inactive_thread_file_change_approval_recovers_buffered_changes", Pure_semantic);
    ("tests.rs", 7149, "active_thread_file_change_approval_recovers_buffered_changes", Mock_io);
    ("tests.rs", 7244, "replayed_file_change_approval_recovers_snapshot_changes", Snapshot_golden);
    ("tests.rs", 7286, "inactive_thread_permissions_approval_preserves_file_system_permissions", Pure_semantic);
    ("tests.rs", 7337, "inactive_thread_url_elicitation_routes_to_app_link", Pure_semantic);
    ("tests.rs", 7378, "inactive_thread_invalid_url_elicitation_is_declined", Pure_semantic);
    ("tests.rs", 7419, "inactive_thread_approval_badge_clears_after_turn_completion_notification", Pure_semantic);
    ("tests.rs", 7481, "inactive_thread_started_notification_initializes_replay_session", Pure_semantic);
    ("tests.rs", 7630, "inactive_thread_started_notification_preserves_primary_model_when_path_missing", Pure_semantic);
    ("tests.rs", 7722, "thread_read_session_state_does_not_reuse_primary_permission_profile", Pure_semantic);
    ("tests.rs", 7818, "agent_picker_item_name_snapshot", Snapshot_golden);
    ("tests.rs", 7871, "side_fork_config_is_ephemeral_and_appends_developer_guardrails", Pure_semantic);
    ("tests.rs", 7920, "side_fork_config_inherits_parent_thread_runtime_settings", Pure_semantic);
    ("tests.rs", 7965, "side_start_block_message_allows_replacing_open_side_conversation", Pure_semantic);
    ("tests.rs", 7997, "side_parent_status_tracks_parent_turn_lifecycle", Pure_semantic);
    ("tests.rs", 8050, "side_parent_status_prioritizes_input_over_approval", Snapshot_golden);
    ("tests.rs", 8244, "side_thread_snapshot_hides_forked_parent_transcript", Pure_semantic);
    ("tests.rs", 8278, "side_thread_snapshot_does_not_refresh_from_fork_history", Pure_semantic);
    ("tests.rs", 8306, "side_thread_snapshot_skips_session_header_preamble", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 40
  && count Mock_io = 31
  && count Render_frame = 0
  && count Snapshot_golden = 14
  && count Platform_blocked = 0
