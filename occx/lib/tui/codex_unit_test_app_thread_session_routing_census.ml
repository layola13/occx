(* Unit-test surface, tui support round 3 line D census
   (tools line supporting tui, 2026-12-27).  App
   thread/session/routing cluster: event targets 7 +
   app-server requests 10 + background requests 9 +
   loaded threads 1 + pending interactive replay 13 +
   session lifecycle 3 + side 4 + thread event buffer 1 +
   thread events 13 + thread goal actions 6 + thread
   routing 3 + thread session state 4 + thread usage 3 +
   resume shutdown 2 + saved chat loading 6 = 85 of the
   7,407 denominator.  Checked by name against every prior
   codex_unit_test_*census*.ml and codex_unit_test_verdicts:
   none of these 85 names was census-registered before
   (earlier scenario transcriptions in checks modules were
   never census-registered and do not count), so gross =
   net new 85.  Lion four-way: Pure_semantic = A (63),
   Mock_io = B (18, app/server/channel harness mocked,
   request order and outcome assembly pinned),
   Snapshot_golden = D (4, golden format frozen,
   state/wording pinned), Platform_blocked = C (0:
   cfg(windows) cwd arms are data branches simulated on
   Linux, nothing skip-counted, nothing fake-cleared).
   Dual caliber: A+B semantic pins (81) and D snapshot
   entries (4) reported separately, never mixed.  Census
   alone does not reduce the residual; executable pins
   live in
   codex_unit_test_app_thread_session_routing_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/app_server_event_targets.rs";
    "src/app/app_server_requests.rs";
    "src/app/background_requests.rs";
    "src/app/loaded_threads.rs";
    "src/app/pending_interactive_replay.rs";
    "src/app/session_lifecycle.rs";
    "src/app/side.rs";
    "src/app/tests/resume_shutdown_tests.rs";
    "src/app/tests/saved_chat_loading_tests.rs";
    "src/app/tests/thread_usage.rs";
    "src/app/thread_event_buffer_tests.rs";
    "src/app/thread_events.rs";
    "src/app/thread_goal_actions.rs";
    "src/app/thread_routing.rs";
    "src/app/thread_session_state.rs" ]

let entries =
  [
    ("app/app_server_event_targets.rs", 291, "warning_notifications_without_threads_are_global", Pure_semantic);
    ("app/app_server_event_targets.rs", 303, "warning_notifications_route_to_threads_when_thread_id_is_present", Pure_semantic);
    ("app/app_server_event_targets.rs", 316, "guardian_warning_notifications_route_to_threads", Pure_semantic);
    ("app/app_server_event_targets.rs", 329, "mcp_startup_notifications_route_to_threads", Pure_semantic);
    ("app/app_server_event_targets.rs", 348, "mcp_startup_notifications_without_threads_are_app_scoped", Pure_semantic);
    ("app/app_server_event_targets.rs", 366, "thread_settings_updated_notifications_route_to_threads", Pure_semantic);
    ("app/app_server_event_targets.rs", 380, "thread_attachment_updated_notifications_route_to_threads", Pure_semantic);
    ("app/app_server_requests.rs", 673, "resolves_exec_approval_through_app_server_request_id", Pure_semantic);
    ("app/app_server_requests.rs", 716, "colliding_approvals_resolve_only_on_their_own_thread", Pure_semantic);
    ("app/app_server_requests.rs", 794, "rejects_permissions_with_paths_that_cannot_be_localized", Pure_semantic);
    ("app/app_server_requests.rs", 842, "resolves_permissions_and_user_input_through_app_server_request_id", Pure_semantic);
    ("app/app_server_requests.rs", 988, "correlates_mcp_elicitation_server_request_with_resolution", Pure_semantic);
    ("app/app_server_requests.rs", 1040, "does_not_mark_chatgpt_auth_refresh_as_unsupported", Pure_semantic);
    ("app/app_server_requests.rs", 1056, "resolves_patch_approval_through_app_server_request_id", Pure_semantic);
    ("app/app_server_requests.rs", 1089, "resolve_notification_returns_resolved_exec_request", Pure_semantic);
    ("app/app_server_requests.rs", 1137, "resolve_notification_returns_resolved_mcp_request", Pure_semantic);
    ("app/app_server_requests.rs", 1175, "resolve_notification_returns_resolved_user_input_request_id", Pure_semantic);
    ("app/background_requests.rs", 1539, "fetch_thread_usage_uses_app_server_auth_after_persisted_account_changes", Mock_io);
    ("app/background_requests.rs", 1630, "marketplace_add_source_for_request_resolves_relative_local_paths", Pure_semantic);
    ("app/background_requests.rs", 1655, "hide_cli_only_plugin_marketplaces_removes_openai_bundled", Pure_semantic);
    ("app/background_requests.rs", 1689, "plugin_location_request_params_select_exactly_one_location", Pure_semantic);
    ("app/background_requests.rs", 1709, "plugin_remote_section_error_message_adds_concrete_next_steps", Pure_semantic);
    ("app/background_requests.rs", 1762, "plugin_sharing_disabled_remote_section_error_targets_shared_with_me", Pure_semantic);
    ("app/background_requests.rs", 1775, "mcp_inventory_omits_thread_id_for_closed_agent_thread", Mock_io);
    ("app/background_requests.rs", 1795, "build_feedback_params_includes_thread_id_and_rollout_path", Pure_semantic);
    ("app/background_requests.rs", 1825, "build_feedback_params_omits_rollout_path_without_logs", Pure_semantic);
    ("app/loaded_threads.rs", 195, "finds_loaded_subagent_tree_for_primary_thread", Pure_semantic);
    ("app/pending_interactive_replay.rs", 361, "thread_event_snapshot_keeps_pending_request_user_input", Pure_semantic);
    ("app/pending_interactive_replay.rs", 381, "thread_event_snapshot_drops_resolved_request_user_input_after_user_answer", Pure_semantic);
    ("app/pending_interactive_replay.rs", 400, "thread_event_snapshot_drops_resolved_request_user_input_after_server_resolution", Pure_semantic);
    ("app/pending_interactive_replay.rs", 423, "thread_event_snapshot_drops_resolved_exec_approval_after_outbound_approval_id", Pure_semantic);
    ("app/pending_interactive_replay.rs", 445, "thread_event_snapshot_drops_resolved_exec_approval_after_server_resolution", Pure_semantic);
    ("app/pending_interactive_replay.rs", 472, "thread_event_snapshot_drops_answered_request_user_input_for_multi_prompt_turn", Pure_semantic);
    ("app/pending_interactive_replay.rs", 499, "answering_the_second_question_preserves_the_first_even_with_the_same_item_id", Pure_semantic);
    ("app/pending_interactive_replay.rs", 519, "thread_event_snapshot_drops_resolved_patch_approval_after_outbound_approval", Pure_semantic);
    ("app/pending_interactive_replay.rs", 536, "thread_event_snapshot_drops_pending_approvals_when_turn_completes", Pure_semantic);
    ("app/pending_interactive_replay.rs", 561, "thread_event_snapshot_drops_resolved_elicitation_after_outbound_resolution", Pure_semantic);
    ("app/pending_interactive_replay.rs", 600, "thread_event_store_reports_pending_thread_approvals", Pure_semantic);
    ("app/pending_interactive_replay.rs", 620, "request_user_input_does_not_count_as_pending_thread_approval", Pure_semantic);
    ("app/pending_interactive_replay.rs", 628, "thread_event_snapshot_drops_pending_requests_when_thread_closes", Pure_semantic);
    ("app/session_lifecycle.rs", 2487, "closed_state_for_thread_read_error_preserves_live_state_without_cache_on_transient_error", Pure_semantic);
    ("app/session_lifecycle.rs", 2498, "closed_state_for_thread_read_error_marks_terminal_uncached_threads_closed", Pure_semantic);
    ("app/session_lifecycle.rs", 2509, "include_turns_fallback_detection_handles_unmaterialized_and_ephemeral_threads", Pure_semantic);
    ("app/side.rs", 85, "side_boundary_prompt_marks_inherited_history_reference_only", Pure_semantic);
    ("app/side.rs", 109, "side_start_error_message_explains_missing_first_prompt", Pure_semantic);
    ("app/side.rs", 121, "side_start_error_message_uses_generic_start_wording", Pure_semantic);
    ("app/side.rs", 131, "side_developer_instructions_appends_existing_policy", Pure_semantic);
    ("app/thread_event_buffer_tests.rs", 64, "thread_event_store_coalesces_only_adjacent_matching_agent_message_deltas", Pure_semantic);
    ("app/thread_events.rs", 1263, "thread_event_store_tracks_active_turn_lifecycle", Pure_semantic);
    ("app/thread_events.rs", 1287, "thread_event_store_preserves_recap_progress_across_replay", Pure_semantic);
    ("app/thread_events.rs", 1319, "revert_invalidates_feedback_until_a_fresh_turn_or_snapshot", Pure_semantic);
    ("app/thread_events.rs", 1342, "thread_event_store_restores_active_turn_from_snapshot_turns", Pure_semantic);
    ("app/thread_events.rs", 1392, "thread_event_store_clear_active_turn_id_resets_cached_turn", Pure_semantic);
    ("app/thread_events.rs", 1403, "mcp_tool_call_progress_replays_only_the_last_live_update_after_a_thread_switch", Pure_semantic);
    ("app/thread_events.rs", 1489, "thread_event_store_skips_large_replay_irrelevant_notifications", Pure_semantic);
    ("app/thread_events.rs", 1549, "thread_event_store_rebase_preserves_resolved_request_state", Pure_semantic);
    ("app/thread_events.rs", 1573, "preloaded_failure_waits_for_its_history_page", Pure_semantic);
    ("app/thread_events.rs", 1591, "refresh_retains_live_questions_without_replaying_their_text", Pure_semantic);
    ("app/thread_events.rs", 1629, "thread_event_store_rebase_preserves_hook_notifications", Pure_semantic);
    ("app/thread_events.rs", 1660, "thread_event_store_rebase_preserves_mcp_startup_notifications", Pure_semantic);
    ("app/thread_events.rs", 1690, "buffered_voice_handoff_retains_only_preexisting_typed_reasoning", Pure_semantic);
    ("app/thread_goal_actions.rs", 468, "thread_goal_pause_after_replacement_suggests_retry", Mock_io);
    ("app/thread_goal_actions.rs", 513, "thread_goal_error_message_explains_temporary_session", Pure_semantic);
    ("app/thread_goal_actions.rs", 526, "thread_goal_ephemeral_error_message_renders_snapshot", Snapshot_golden);
    ("app/thread_goal_actions.rs", 549, "thread_goal_error_message_preserves_generic_failure_context", Pure_semantic);
    ("app/thread_goal_actions.rs", 560, "completed_goal_does_not_require_replace_confirmation", Pure_semantic);
    ("app/thread_goal_actions.rs", 567, "unfinished_goals_require_replace_confirmation", Pure_semantic);
    ("app/thread_routing.rs", 2599, "turn_permissions_use_active_profile_when_available", Mock_io);
    ("app/thread_routing.rs", 2616, "turn_permissions_preserve_server_snapshot_without_local_override", Mock_io);
    ("app/thread_routing.rs", 2633, "turn_permissions_send_legacy_sandbox_for_local_override", Mock_io);
    ("app/thread_session_state.rs", 206, "permission_settings_sync_updates_active_snapshot_without_rewriting_side_thread", Mock_io);
    ("app/thread_session_state.rs", 295, "permission_settings_sync_preserves_active_profile_only_rules", Mock_io);
    ("app/thread_session_state.rs", 359, "service_tier_sync_updates_active_cached_session", Mock_io);
    ("app/thread_session_state.rs", 399, "reconstructed_session_uses_target_lineage_and_active_permissions", Mock_io);
    ("app/tests/thread_usage.rs", 59, "account_updated_with_backend_only_auth_enables_thread_usage", Mock_io);
    ("app/tests/thread_usage.rs", 99, "quota_reply_updates_account_in_open_status_view", Snapshot_golden);
    ("app/tests/thread_usage.rs", 154, "thread_usage_reply_updates_only_the_open_status_modal", Snapshot_golden);
    ("app/tests/resume_shutdown_tests.rs", 12, "thread_close_exits_only_when_displayed_thread_is_unloaded", Mock_io);
    ("app/tests/resume_shutdown_tests.rs", 64, "failed_close_status_read_reconnects_remote_or_closes_embedded", Mock_io);
    ("app/tests/saved_chat_loading_tests.rs", 7, "docked_replay_finishes_while_skills_refresh_is_pending", Mock_io);
    ("app/tests/saved_chat_loading_tests.rs", 100, "sidebar_reopens_saved_side_chat_after_restart", Mock_io);
    ("app/tests/saved_chat_loading_tests.rs", 105, "closed_saved_chat_keeps_its_live_read_receipt_during_install", Mock_io);
    ("app/tests/saved_chat_loading_tests.rs", 110, "saved_chat_replays_approval_after_a_stale_runtime_close", Mock_io);
    ("app/tests/saved_chat_loading_tests.rs", 115, "fork_releases_a_provisional_saved_chat_on_its_original_connection", Mock_io);
    ("app/tests/saved_chat_loading_tests.rs", 120, "saved_chat_retry_and_supersession_with_pending_requests", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 63
  && count Mock_io = 18
  && count Render_frame = 0
  && count Snapshot_golden = 4
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
