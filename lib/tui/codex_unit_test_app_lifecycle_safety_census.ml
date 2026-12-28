(* Unit-test surface, fourteenth expansion census (tui
   line, 2026-12-27).  Fail-open cluster after chatwidget
   realtime voice: app session_lifecycle_requests 66 +
   safety_buffering 14 + side_chat_policy 13 +
   permission_selection 6 + patch_approval 5 = 104 of
   the 7,407 denominator.  Lion four-way: Pure_semantic
   = A, Mock_io = B (app-server / cloud / daemon harness
   mocked, assertions pinned), Snapshot_golden = D
   (frame/golden format frozen, state/wording assertion
   pinned where present), Platform_blocked = C (none in
   this chunk; no windows/macOS cfg arm).  Census alone
   does not reduce the residual; executable pins live in
   codex_unit_test_app_lifecycle_safety_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/tests/session_lifecycle_requests.rs";
    "src/app/tests/safety_buffering.rs";
    "src/app/tests/side_chat_policy_tests.rs";
    "src/app/tests/permission_selection_tests.rs";
    "src/app/tests/patch_approval_tests.rs" ]

let entries =
  [
    ("session_lifecycle_requests.rs", 59, "diff_result_matches_the_server_session_thread_and_cwd", Mock_io);
    ("session_lifecycle_requests.rs", 102, "late_startup_skills_do_not_overwrite_a_notification_refresh", Snapshot_golden);
    ("session_lifecycle_requests.rs", 139, "cloud_refreshes_account_skills_without_a_skills_list_rpc", Mock_io);
    ("session_lifecycle_requests.rs", 214, "cloud_enter_recovers_drafts_from_server_receipts", Snapshot_golden);
    ("session_lifecycle_requests.rs", 389, "failed_cloud_interrupt_can_be_retried_on_the_same_turn", Mock_io);
    ("session_lifecycle_requests.rs", 438, "passive_native_correction_preserves_rendered_markdown", Mock_io);
    ("session_lifecycle_requests.rs", 535, "passive_native_correction_retires_a_deferred_stream_fragment", Snapshot_golden);
    ("session_lifecycle_requests.rs", 586, "recovered_native_tail_prints_before_a_pending_reply", Snapshot_golden);
    ("session_lifecycle_requests.rs", 617, "quiet_cloud_recovery_keeps_the_draft", Snapshot_golden);
    ("session_lifecycle_requests.rs", 1675, "cloud_recovery_discards_a_reply_cut_short_by_steers", Snapshot_golden);
    ("session_lifecycle_requests.rs", 1882, "cloud_question_draft_survives_a_partial_preload_until_its_outcome_arrives", Mock_io);
    ("session_lifecycle_requests.rs", 1909, "replayed_start_and_question_cannot_reopen_a_settled_turn", Mock_io);
    ("session_lifecycle_requests.rs", 1946, "superseded_question_draft_still_suppresses_a_replayed_skip", Mock_io);
    ("session_lifecycle_requests.rs", 1969, "question_replay_keeps_drafts_only_for_the_same_successful_turn", Mock_io);
    ("session_lifecycle_requests.rs", 2042, "cloud_async_question_reply_uses_cloud_admission", Snapshot_golden);
    ("session_lifecycle_requests.rs", 2640, "cloud_startup_prompt_retries_before_queued_input_after_attachment_loss", Mock_io);
    ("session_lifecycle_requests.rs", 2719, "cloud_startup_loss_holds_input_and_preserves_event_order", Snapshot_golden);
    ("session_lifecycle_requests.rs", 3199, "reopening_disconnected_cloud_thread_resumes_only_unsent_input", Snapshot_golden);
    ("session_lifecycle_requests.rs", 3405, "cloud_resume_picker_reconciles_admitted_steers", Snapshot_golden);
    ("session_lifecycle_requests.rs", 4383, "conventional_steer_defers_review_and_holds_a_lost_reply", Mock_io);
    ("session_lifecycle_requests.rs", 4537, "queued_start_rejection_restores_the_draft", Mock_io);
    ("session_lifecycle_requests.rs", 4628, "daybreak_refusal_switch_changes_only_the_offered_thread_without_resending", Mock_io);
    ("session_lifecycle_requests.rs", 4699, "daybreak_command_persists_and_confirms_each_selection", Snapshot_golden);
    ("session_lifecycle_requests.rs", 5042, "returning_from_side_chat_reads_parent_only_when_reattaching", Mock_io);
    ("session_lifecycle_requests.rs", 5119, "same_thread_retry_keeps_subscription_and_restores_draft", Mock_io);
    ("session_lifecycle_requests.rs", 5840, "fork_keeps_a_collapsed_question_draft_in_the_source_chat", Mock_io);
    ("session_lifecycle_requests.rs", 5881, "oss_daemon_resume_rejects_a_loaded_thread_using_another_provider", Mock_io);
    ("session_lifecycle_requests.rs", 5943, "approve_for_me_updates_only_the_initially_resumed_thread", Mock_io);
    ("session_lifecycle_requests.rs", 6083, "first_prompt_counts_once_before_and_after_resume", Mock_io);
    ("session_lifecycle_requests.rs", 6140, "read_only_history_hides_the_statusline_until_interactive_resume", Snapshot_golden);
    ("session_lifecycle_requests.rs", 6214, "cloud_resume_with_current_directory_needs_no_cwd_override", Mock_io);
    ("session_lifecycle_requests.rs", 6257, "in_app_resume_picker_uses_the_host_directory_from_local_and_cloud", Mock_io);
    ("session_lifecycle_requests.rs", 6324, "in_app_remote_resume_picker_lists_all_providers_after_provider_switch", Mock_io);
    ("session_lifecycle_requests.rs", 6370, "delete_current_thread_navigates_only_after_success", Mock_io);
    ("session_lifecycle_requests.rs", 6512, "external_transport_registers_dynamic_tools_and_finds_task_mentions", Mock_io);
    ("session_lifecycle_requests.rs", 6625, "embedded_archive_completes_after_opening_command_center", Mock_io);
    ("session_lifecycle_requests.rs", 6643, "archive_opens_command_center_before_the_server_replies", Snapshot_golden);
    ("session_lifecycle_requests.rs", 6794, "archive_shows_progress_and_keeps_the_session_when_side_chat_cleanup_fails", Mock_io);
    ("session_lifecycle_requests.rs", 6799, "fullscreen_archive_progress_handles_terminal_shrink", Snapshot_golden);
    ("session_lifecycle_requests.rs", 6892, "archive_current_thread_returns_to_agents", Mock_io);
    ("session_lifecycle_requests.rs", 7026, "local_daemon_registers_approval_gated_mcp_tools_for_both_start_paths", Mock_io);
    ("session_lifecycle_requests.rs", 7391, "local_mcp_respects_configured_servers_and_managed_requirements", Mock_io);
    ("session_lifecycle_requests.rs", 7459, "older_external_server_starts_without_unsupported_dynamic_tools_or_history", Mock_io);
    ("session_lifecycle_requests.rs", 7504, "embedded_server_dispatches_only_its_own_dynamic_tools", Mock_io);
    ("session_lifecycle_requests.rs", 7548, "dynamic_tool_requests_ignore_other_namespaces_and_dispatch_tui_namespace", Mock_io);
    ("session_lifecycle_requests.rs", 8151, "older_pagination_reconciles_review_prompts_across_page_boundaries", Snapshot_golden);
    ("session_lifecycle_requests.rs", 8362, "transcript_alt_beginning_loads_every_older_history_page", Mock_io);
    ("session_lifecycle_requests.rs", 8549, "remote_legacy_history_start_negotiates_once_for_resume_and_fork", Mock_io);
    ("session_lifecycle_requests.rs", 8651, "remote_legacy_history_start_retries_unsupported_paginated_variant", Mock_io);
    ("session_lifecycle_requests.rs", 8736, "remote_legacy_history_resume_retries_generic_method_not_found", Mock_io);
    ("session_lifecycle_requests.rs", 8744, "remote_legacy_history_fork_avoids_unsupported_fields", Mock_io);
    ("session_lifecycle_requests.rs", 8749, "paginated_fork_survives_post_response_hydration_failure", Mock_io);
    ("session_lifecycle_requests.rs", 8788, "underfilled_scrollback_fetches_older_pages_without_opening_the_transcript", Snapshot_golden);
    ("session_lifecycle_requests.rs", 9084, "paginated_workflows_never_request_full_thread_history", Mock_io);
    ("session_lifecycle_requests.rs", 9185, "agents_overview_stop_uses_history_mode_for_turn_lookup", Mock_io);
    ("session_lifecycle_requests.rs", 9239, "agents_overview_seeds_loaded_threads_when_recent_listing_is_unavailable", Snapshot_golden);
    ("session_lifecycle_requests.rs", 9386, "agents_overview_stop_uses_full_history_after_legacy_negotiation", Mock_io);
    ("session_lifecycle_requests.rs", 9420, "cold_paginated_subagent_transcript_excludes_inherited_parent_history", Mock_io);
    ("session_lifecycle_requests.rs", 9613, "managed_worktree_transitions_bind_owner_and_preserve_only_fork_history", Snapshot_golden);
    ("session_lifecycle_requests.rs", 10223, "changing_directory_preserves_project_trust_permissions_history_and_hooks", Snapshot_golden);
    ("session_lifecycle_requests.rs", 10775, "fresh_session_keeps_its_name_and_draft_when_cycling_backends", Mock_io);
    ("session_lifecycle_requests.rs", 11025, "session_lifecycle_avoids_redundant_subagent_metadata_reads", Snapshot_golden);
    ("session_lifecycle_requests.rs", 11348, "external_writer_escape_preserves_snapshot_and_explicit_quits", Mock_io);
    ("session_lifecycle_requests.rs", 11432, "command_center_read_only_open_requests_and_failure_preservation", Snapshot_golden);
    ("session_lifecycle_requests.rs", 11664, "provider_error_preserves_partial_history_notice", Snapshot_golden);
    ("session_lifecycle_requests.rs", 11735, "snapshot_thread_switch_discards_queued_previous_history", Mock_io);
    ("safety_buffering.rs", 180, "safety_recourse_handles_a_policy_block", Snapshot_golden);
    ("safety_buffering.rs", 369, "active_turn_interrupt_is_nonblocking_and_coalesces_repeated_requests", Mock_io);
    ("safety_buffering.rs", 374, "agents_overview_acknowledges_inactive_steer_before_interrupt", Mock_io);
    ("safety_buffering.rs", 417, "returning_to_a_running_task_restores_its_partial_reply", Mock_io);
    ("safety_buffering.rs", 957, "cold_command_center_opens_release_older_idle_roots", Mock_io);
    ("safety_buffering.rs", 1029, "embedded_session_switch_routes_background_approval_and_restores_draft", Snapshot_golden);
    ("safety_buffering.rs", 2218, "safety_retry_forks_after_the_previous_turn_and_uses_faster_settings", Mock_io);
    ("safety_buffering.rs", 2229, "safety_retry_preserves_a_committed_steer_from_the_interrupted_turn", Mock_io);
    ("safety_buffering.rs", 2240, "safety_retry_forks_first_turn_and_continues_without_duplicating_prompt", Mock_io);
    ("safety_buffering.rs", 2251, "safety_retry_can_retry_a_first_turn_a_second_time", Mock_io);
    ("safety_buffering.rs", 2262, "safety_retry_replays_older_interruption_notices", Mock_io);
    ("safety_buffering.rs", 2273, "safety_retry_branch_failure_preserves_unsent_draft", Mock_io);
    ("safety_buffering.rs", 2284, "safety_retry_rejects_unsupported_permissions_before_interrupting", Mock_io);
    ("safety_buffering.rs", 2295, "safety_retry_preserves_unconfirmed_permissions_on_its_first_turn", Mock_io);
    ("side_chat_policy_tests.rs", 60, "temporary_side_chat_sends_policy_on_its_first_request", Mock_io);
    ("side_chat_policy_tests.rs", 65, "saved_side_chats_preserve_the_parent_prefix_and_retire_persistent_mode", Mock_io);
    ("side_chat_policy_tests.rs", 174, "temporary_side_archive_warns_about_queued_input_and_keeps_chat_on_failure", Snapshot_golden);
    ("side_chat_policy_tests.rs", 266, "saved_side_chat_title_uses_only_its_first_direct_input", Snapshot_golden);
    ("side_chat_policy_tests.rs", 398, "a_parked_side_chat_finishes_on_its_original_backend", Mock_io);
    ("side_chat_policy_tests.rs", 404, "a_lagged_side_chat_buffers_updates_without_changing_the_detached_editor", Mock_io);
    ("side_chat_policy_tests.rs", 409, "a_side_history_page_survives_another_backends_reconnect", Mock_io);
    ("side_chat_policy_tests.rs", 414, "leaving_a_selected_side_for_another_root_preserves_its_editor", Mock_io);
    ("side_chat_policy_tests.rs", 655, "reopening_a_saved_side_chat_restores_search_only_on_cold_resume", Mock_io);
    ("side_chat_policy_tests.rs", 710, "pending_scrollback_switch_keeps_pasted_input_in_the_source_draft", Snapshot_golden);
    ("side_chat_policy_tests.rs", 784, "scrollback_cycles_saved_side_chats_after_resume", Snapshot_golden);
    ("side_chat_policy_tests.rs", 956, "overview_delete_removes_only_verified_saved_side_chats", Mock_io);
    ("side_chat_policy_tests.rs", 1000, "reselecting_a_rebound_side_chat_restores_evicted_history", Mock_io);
    ("permission_selection_tests.rs", 7, "statusline_uses_embedded_enforcement_for_an_ambiguous_sandbox", Mock_io);
    ("permission_selection_tests.rs", 42, "builtin_permission_selection_adopts_server_settings", Snapshot_golden);
    ("permission_selection_tests.rs", 163, "matching_builtin_permission_selection_submits_pending_prompt", Mock_io);
    ("permission_selection_tests.rs", 197, "inline_server_permission_selection_holds_queued_prompt_until_confirmation", Mock_io);
    ("permission_selection_tests.rs", 283, "custom_permission_selection_uses_server_definition_and_preserves_state_on_rejection", Mock_io);
    ("permission_selection_tests.rs", 521, "accepted_permissions_survive_directory_change_before_notification", Mock_io);
    ("patch_approval_tests.rs", 151, "active_patch_approval_pager_preserves_changes_and_accepts_once", Snapshot_golden);
    ("patch_approval_tests.rs", 280, "active_patch_approval_cancel_and_resolved_replay", Mock_io);
    ("patch_approval_tests.rs", 305, "active_patch_approval_preserves_deferred_startup_protection", Mock_io);
    ("patch_approval_tests.rs", 346, "replayed_patch_approval_pager_recovers_stored_turn_changes", Mock_io);
    ("patch_approval_tests.rs", 369, "patch_approval_lookup_keeps_turn_and_item_identity", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 104
  && count Pure_semantic = 1
  && count Mock_io = 73
  && count Render_frame = 0
  && count Snapshot_golden = 30
  && count Platform_blocked = 0
