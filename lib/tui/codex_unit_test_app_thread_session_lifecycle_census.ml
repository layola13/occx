(* Unit-test surface, tui support round 9 line A census
   (2026-12-27).  App thread/session/event/lifecycle
   remainder cluster on the round-8 integrated base
   (registered 5,945, residual 1,462 of 7,407): the
   still-unregistered src/app/tests files turn_submission
   9 + pagination_completion 7 + browsing_pagination 1 +
   external_writer_fork 3 + fork_workspace_roots 2 +
   reasoning_resume 2 + projectless 3 + home_cleanup 1 +
   transcript_selection 3 + cloud_rows 9 + cloud_feedback
   2 + realtime_start 8 + realtime_handoff 1 +
   luna_reserve_recovery 5 + advanced_reasoning 3 +
   config_toggles 3 + connector_policy 3 +
   unavailable_commands 4 + user_verification_routes 5 +
   command_auth_daybreak 2 + approvals_reviewer_error 1 +
   mcp_login 5 + quick_dials 3 = 85 gross, all net new,
   checked by name against every prior census, checks
   module, the verdicts registry and COVERAGE.md
   (src/app/tests.rs itself is already fully claimed,
   85 + 70 = 155, and is not re-claimed); blocked 0.
   Lion four-way by primary assertion surface:
   Pure_semantic = A, Mock_io = B (app/server/fs harness
   mocked, order and outcome pinned), Snapshot_golden = D
   (golden format frozen, state/wording pinned, never
   auto-accepted), Platform_blocked = C (0; no
   cfg(windows/macOS) arm in this cluster, nothing
   skip-counted, nothing fake-cleared).  Dual caliber,
   never mixed: A+B semantic pins versus D snapshot
   entries, counted in census_pin below.  Pin/live double
   count: pins are the executable checks in
   codex_unit_test_app_thread_session_lifecycle_checks;
   live-wired count is registered separately in
   COVERAGE/verdicts and is not conflated with the pin
   count.  Census alone does not reduce the residual. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/tests/turn_submission.rs";
    "src/app/tests/pagination_completion_tests.rs";
    "src/app/tests/browsing_pagination_tests.rs";
    "src/app/tests/external_writer_fork_tests.rs";
    "src/app/tests/fork_workspace_roots_tests.rs";
    "src/app/tests/reasoning_resume_tests.rs";
    "src/app/tests/projectless_tests.rs";
    "src/app/tests/home_cleanup_tests.rs";
    "src/app/tests/transcript_selection.rs";
    "src/app/tests/cloud_rows_tests.rs";
    "src/app/tests/cloud_feedback_tests.rs";
    "src/app/tests/realtime_start.rs";
    "src/app/tests/realtime_handoff_e2e.rs";
    "src/app/tests/luna_reserve_recovery_tests.rs";
    "src/app/tests/advanced_reasoning_tests.rs";
    "src/app/tests/config_toggles_tests.rs";
    "src/app/tests/connector_policy.rs";
    "src/app/tests/unavailable_commands_tests.rs";
    "src/app/tests/user_verification_routes_tests.rs";
    "src/app/tests/command_auth_daybreak_tests.rs";
    "src/app/tests/approvals_reviewer_error_tests.rs";
    "src/app/tests/mcp_login_tests.rs";
    "src/app/tests/quick_dials_tests.rs" ]

let entries =
  [
    ("turn_submission.rs", 14, "cloud_admission_keeps_tab_input_queued_until_the_admitted_turn_finishes", Mock_io);
    ("turn_submission.rs", 78, "worktree_creation_rejects_untrusted_source_before_allocation", Snapshot_golden);
    ("turn_submission.rs", 126, "worktree_creation_rejects_running_agent_and_terminal_before_allocation", Snapshot_golden);
    ("turn_submission.rs", 187, "turn_start_failure_is_shown_without_exiting", Snapshot_golden);
    ("turn_submission.rs", 239, "misalignment_policy_blocks_queued_turns_and_goal_resumption", Mock_io);
    ("turn_submission.rs", 364, "misalignment_policy_in_parent_stops_active_side_conversation", Mock_io);
    ("turn_submission.rs", 407, "launch_permissions_preserve_server_owned_constrained_profile", Pure_semantic);
    ("turn_submission.rs", 476, "unsupported_legacy_permissions_are_shown_without_exiting", Snapshot_golden);
    ("turn_submission.rs", 582, "interrupt_after_steer_commit_follows_the_displayed_preview", Snapshot_golden);
    ("pagination_completion_tests.rs", 132, "older_page_updates_the_parked_parent_without_moving_focus", Mock_io);
    ("pagination_completion_tests.rs", 245, "older_pagination_completion_footers_follow_answers_without_overlap_duplicates", Snapshot_golden);
    ("pagination_completion_tests.rs", 323, "beginning_navigation_holds_the_view_until_the_last_page_arrives", Mock_io);
    ("pagination_completion_tests.rs", 442, "returning_to_latest_retains_pending_pages_without_continuing_to_the_beginning", Mock_io);
    ("pagination_completion_tests.rs", 526, "stale_history_completions_preserve_the_current_request_and_failure_can_retry", Mock_io);
    ("pagination_completion_tests.rs", 679, "closing_the_first_preview_restores_the_draft_and_keeps_the_file_available", Snapshot_golden);
    ("pagination_completion_tests.rs", 750, "sidebar_files_load_older_items_without_advancing_transcript_history", Mock_io);
    ("browsing_pagination_tests.rs", 10, "browsing_loads_before_the_oldest_prompt_after_a_partial_answer", Pure_semantic);
    ("external_writer_fork_tests.rs", 9, "external_writer_fork_shortcut_respects_input_ownership", Mock_io);
    ("external_writer_fork_tests.rs", 118, "external_writer_fork_opens_editable_thread_without_taking_source_lease", Mock_io);
    ("external_writer_fork_tests.rs", 253, "external_writer_fork_failure_keeps_the_locked_view_and_draft", Mock_io);
    ("fork_workspace_roots_tests.rs", 12, "remote_fork_dispatch_preserves_server_workspace_roots", Pure_semantic);
    ("fork_workspace_roots_tests.rs", 17, "local_daemon_fork_dispatch_preserves_idle_source_and_children", Mock_io);
    ("reasoning_resume_tests.rs", 8, "resumed_reasoning_without_start_accepts_deltas_and_completion", Snapshot_golden);
    ("reasoning_resume_tests.rs", 118, "resumed_trailing_reasoning_is_kept_when_no_more_reasoning_arrives", Snapshot_golden);
    ("projectless_tests.rs", 11, "projectless_new_uses_the_reviewer_for_the_final_permissions", Mock_io);
    ("projectless_tests.rs", 76, "projectless_permissions_survive_session_transitions_without_trust", Mock_io);
    ("projectless_tests.rs", 303, "local_projectless_defaults_respect_trust_scope_and_explicit_settings", Pure_semantic);
    ("home_cleanup_tests.rs", 6, "app_home_survives_widget_replacement_until_app_drop", Mock_io);
    ("transcript_selection.rs", 7, "text_selection_temporarily_replaces_the_rendered_backtrack_highlight", Pure_semantic);
    ("transcript_selection.rs", 99, "offline_selection_reserves_keys_and_preserves_draft_and_backtrack_state", Mock_io);
    ("transcript_selection.rs", 184, "markdown_key_marks_whole_cells_in_the_transcript_overlay", Pure_semantic);
    ("cloud_rows_tests.rs", 49, "cloud_replies_can_finish_in_either_order_without_initial_history", Snapshot_golden);
    ("cloud_rows_tests.rs", 97, "starting_a_cloud_task_cancels_the_previous_editors_retry", Mock_io);
    ("cloud_rows_tests.rs", 103, "forking_a_connecting_cloud_task_does_not_reselect_the_parent", Mock_io);
    ("cloud_rows_tests.rs", 109, "resume_picker_revokes_a_pending_cloud_selection", Mock_io);
    ("cloud_rows_tests.rs", 115, "resuming_the_terminal_rechecks_cloud_login_before_installing_history", Mock_io);
    ("cloud_rows_tests.rs", 121, "editor_return_rechecks_cloud_login_before_installing_history", Mock_io);
    ("cloud_rows_tests.rs", 127, "held_visible_cloud_row_opens_a_real_editor_and_reuses_its_history", Mock_io);
    ("cloud_rows_tests.rs", 133, "archived_cloud_task_opens_read_only_and_cancels_only_the_send", Snapshot_golden);
    ("cloud_rows_tests.rs", 616, "opening_a_preloaded_cloud_thread_fills_the_collapsed_viewport", Mock_io);
    ("cloud_feedback_tests.rs", 13, "cloud_feedback_survives_failed_reconnect_only_in_its_original_thread", Mock_io);
    ("cloud_feedback_tests.rs", 47, "cloud_feedback_shares_only_the_consented_threads_history", Snapshot_golden);
    ("realtime_start.rs", 8, "cloud_voice_start_waits_off_ui_and_can_be_canceled", Mock_io);
    ("realtime_start.rs", 87, "rejected_voice_start_does_not_leave_local_capture_active", Snapshot_golden);
    ("realtime_start.rs", 143, "rejected_voice_stop_clears_the_owned_session", Mock_io);
    ("realtime_start.rs", 175, "background_voice_closes_with_its_owner_not_the_visible_thread", Mock_io);
    ("realtime_start.rs", 216, "stopped_cloud_voice_replays_a_caption_queued_before_unsubscribe", Snapshot_golden);
    ("realtime_start.rs", 299, "local_thread_removal_and_direct_voice_stop_use_their_respective_backends", Mock_io);
    ("realtime_start.rs", 335, "lifecycle_actions_stop_parked_voice_before_removing_owner", Mock_io);
    ("realtime_start.rs", 424, "voice_mute_shortcut_reaches_the_active_widget", Pure_semantic);
    ("realtime_handoff_e2e.rs", 29, "delegated_core_events_keep_private_output_hidden_and_deliver_final_speech", Mock_io);
    ("luna_reserve_recovery_tests.rs", 60, "luna_reserve_recovery_survives_task_reconstruction", Mock_io);
    ("luna_reserve_recovery_tests.rs", 116, "luna_reserve_entry_dispatches_an_already_queued_turn_with_accepted_settings", Mock_io);
    ("luna_reserve_recovery_tests.rs", 182, "luna_reserve_recovery_restores_task_and_pending_turn_after_fresh_backend_read", Snapshot_golden);
    ("luna_reserve_recovery_tests.rs", 310, "luna_reserve_recovery_requires_permission_and_no_remaining_blocker", Mock_io);
    ("luna_reserve_recovery_tests.rs", 356, "luna_reserve_recovery_does_not_override_manual_choice_or_account_change", Mock_io);
    ("advanced_reasoning_tests.rs", 7, "fork_current_session_preserves_conversation_ultra", Mock_io);
    ("advanced_reasoning_tests.rs", 75, "switching_from_ultra_thread_restores_configured_plan_effort", Pure_semantic);
    ("advanced_reasoning_tests.rs", 131, "switching_threads_restores_session_speed_for_the_next_turn", Mock_io);
    ("config_toggles_tests.rs", 51, "queued_toggles_stay_on_their_connection_across_backend_switches", Mock_io);
    ("config_toggles_tests.rs", 146, "queued_plugin_toggles_follow_the_live_connection_and_latest_tab_press", Mock_io);
    ("config_toggles_tests.rs", 216, "overridden_enable_and_failed_disable_leave_the_plugin_disabled", Snapshot_golden);
    ("connector_policy.rs", 7, "installed_connector_mentions_ignore_stale_thread_workspace_and_account", Pure_semantic);
    ("connector_policy.rs", 64, "queued_connector_fetches_are_bound_to_their_original_account", Mock_io);
    ("connector_policy.rs", 99, "app_list_notifications_revalidate_installed_mentions_and_the_current_directory", Mock_io);
    ("unavailable_commands_tests.rs", 7, "cloud_shell_command_reports_error_and_allows_next_prompt", Snapshot_golden);
    ("unavailable_commands_tests.rs", 59, "unavailable_thread_routes_local_and_recovery_commands", Snapshot_golden);
    ("unavailable_commands_tests.rs", 193, "unavailable_thread_new_and_clear_start_a_writable_session", Mock_io);
    ("unavailable_commands_tests.rs", 262, "argument_popup_tracks_thread_availability_before_the_next_key", Pure_semantic);
    ("user_verification_routes_tests.rs", 41, "inactive_thread_user_verification_replays_queued_request_once", Snapshot_golden);
    ("user_verification_routes_tests.rs", 105, "side_toggle_surfaces_pending_verification_from_an_inactive_thread", Mock_io);
    ("user_verification_routes_tests.rs", 171, "discarding_side_cancels_verification_and_ignores_late_proof", Mock_io);
    ("user_verification_routes_tests.rs", 225, "inactive_thread_user_verification_preserves_foreground_stream", Snapshot_golden);
    ("user_verification_routes_tests.rs", 352, "active_thread_user_verification_cancels_through_original_request", Mock_io);
    ("command_auth_daybreak_tests.rs", 8, "loaded_threads_keep_their_own_model_access_metadata", Pure_semantic);
    ("command_auth_daybreak_tests.rs", 64, "command_auth_daybreak_refresh_respects_server_forwarding", Mock_io);
    ("approvals_reviewer_error_tests.rs", 5, "approvals_reviewer_error_retains_config_cause", Snapshot_golden);
    ("mcp_login_tests.rs", 7, "overlapping_mcp_login_preserves_first_start", Snapshot_golden);
    ("mcp_login_tests.rs", 62, "mcp_login_retry_suppresses_old_completion_and_late_browser_open", Mock_io);
    ("mcp_login_tests.rs", 198, "mcp_login_results_survive_thread_switch_and_session_refresh", Snapshot_golden);
    ("mcp_login_tests.rs", 248, "rejected_mcp_login_retry_preserves_previous_result", Snapshot_golden);
    ("mcp_login_tests.rs", 326, "resolved_sign_in_ignores_stale_back_and_late_reply", Mock_io);
    ("quick_dials_tests.rs", 8, "quick_dials_persist_save_replace_and_delete", Mock_io);
    ("quick_dials_tests.rs", 61, "quick_dials_respect_profile_and_external_ownership", Pure_semantic);
    ("quick_dials_tests.rs", 146, "quick_dial_write_failure_leaves_file_and_memory_unchanged", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 12
  && count Mock_io = 49
  && count Render_frame = 0
  && count Snapshot_golden = 24
  && count Platform_blocked = 0
