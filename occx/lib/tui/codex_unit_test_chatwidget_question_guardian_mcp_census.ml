(* Unit-test surface, eighth expansion census (tui line,
   2026-12-26).  Main-path chunk after chatwidget plan +
   exec + review: questions (45) + question turn-end (10)
   + question notifications (4) + guardian (15) + MCP
   startup (32) = 106 of the 7,407 denominator.
   Lion four-way: Pure_semantic = A, Mock_io = B
   (reconnect/desktop/mention-lookup harness mocked,
   assertions pinned), Render_frame / Snapshot_golden = D
   (frame/golden format frozen, state/wording assertion
   pinned where present), Platform_blocked = C (none in
   this chunk; no windows/macOS arm).  Census alone does
   not reduce the residual; executable pins live in
   codex_unit_test_chatwidget_question_guardian_mcp_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/chatwidget/tests/questions_tests.rs";
    "src/chatwidget/tests/question_turn_end_tests.rs";
    "src/chatwidget/tests/question_notifications_tests.rs";
    "src/chatwidget/tests/guardian.rs";
    "src/chatwidget/tests/mcp_startup.rs" ]

let entries =
  [
    (0, 15, "unavailable_send_keeps_answer_and_skip_remains_available", Pure_semantic);
    (0, 35, "accepted_question_answer_uses_existing_delivery_and_keeps_main_draft", Pure_semantic);
    (0, 80, "async_question_answers_preserve_ambiguous_skill_selection_and_dismiss_remotely", Pure_semantic);
    (0, 132, "recalled_question_with_an_empty_title_cannot_queue_a_command", Pure_semantic);
    (0, 153, "question_titles_never_attach_skills_on_send_completion_or_recall", Pure_semantic);
    (0, 217, "ordinary_follow_up_clears_unanswered_questions_after_accepted_input", Pure_semantic);
    (0, 259, "local_shell_command_preserves_unanswered_questions", Pure_semantic);
    (0, 275, "queued_prompt_clears_questions_arriving_after_enqueue_when_it_starts", Pure_semantic);
    (0, 297, "queued_question_answer_preserves_other_questions_on_delivery", Pure_semantic);
    (0, 315, "recovered_question_answers_preserve_other_questions", Pure_semantic);
    (0, 349, "slash_and_mode_prompts_clear_unanswered_questions_after_delivery", Pure_semantic);
    (0, 369, "accepted_review_clears_questions_but_rejected_review_preserves_them", Pure_semantic);
    (0, 396, "queued_model_slash_prompt_clears_questions_but_local_slash_command_does_not", Pure_semantic);
    (0, 439, "rejected_synchronous_literal_prompt_keeps_questions", Pure_semantic);
    (0, 458, "reconnect_preserves_buffered_question_answer_source", Mock_io);
    (0, 505, "blocked_follow_up_keeps_unanswered_questions", Pure_semantic);
    (0, 519, "disconnected_questions_remain_editable_without_sending", Pure_semantic);
    (0, 550, "selected_answers_preserve_long_labels_and_reject_oversized_submissions", Pure_semantic);
    (0, 587, "question_inputs_support_vim_editing_and_search", Render_frame);
    (0, 647, "question_history_search_uses_updated_bindings", Render_frame);
    (0, 713, "question_editor_keeps_working_status_and_queued_messages_visible", Snapshot_golden);
    (0, 746, "async_questions_reject_blank_answers_but_allow_explicit_skip", Pure_semantic);
    (0, 798, "expanded_question_yields_mouse_to_terminal_for_links", Render_frame);
    (0, 819, "question_queue_key_does_not_steer_the_running_turn", Pure_semantic);
    (0, 847, "reconfirming_or_skipping_a_queued_page_clears_its_queue_intent", Pure_semantic);
    (0, 872, "question_choices_deliver_digits_and_leading_letters", Pure_semantic);
    (0, 904, "rapid_choices_steer_once_and_recall_only_unconfirmed_answers", Pure_semantic);
    (0, 935, "question_key_repeats_do_not_consume_another_question", Pure_semantic);
    (0, 959, "question_queue_pop_becomes_an_ordinary_composer_draft_and_clears_questions_on_send", Pure_semantic);
    (0, 998, "question_drafts_survive_navigation_and_snapshot_replay", Mock_io);
    (0, 1052, "single_question_spacing_with_working_status", Snapshot_golden);
    (0, 1108, "questions_and_queued_messages_share_the_resolved_shortcut", Render_frame);
    (0, 1204, "desktop_async_answer_dismisses_only_its_question_and_preserves_the_other_draft", Mock_io);
    (0, 1287, "async_question_markdown_matches_loaded_history", Snapshot_golden);
    (0, 1330, "distinct_async_question_replies_with_identical_text_both_render", Pure_semantic);
    (0, 1352, "interrupt_retry_of_a_settled_answer_leaves_follow_ups_queued", Pure_semantic);
    (0, 1383, "retried_question_answers_keep_separate_envelopes_and_order", Pure_semantic);
    (0, 1432, "blocked_questions_never_recall_over_a_draft", Pure_semantic);
    (0, 1477, "archived_view_collapses_questions_and_retains_answers", Pure_semantic);
    (0, 1494, "question_receipt_cannot_turn_visible_next_into_send", Render_frame);
    (0, 1524, "question_last_skip_obeys_send_lock_and_shows_queue_intent", Render_frame);
    (0, 1565, "late_question_receipt_releases_one_follow_up", Pure_semantic);
    (0, 1601, "interrupted_question_restores_only_unanswered_pages", Pure_semantic);
    (0, 1625, "question_next_waits_for_a_new_frame_even_when_the_footer_is_clipped", Render_frame);
    (0, 1655, "question_footer_tracks_streaming_plan_delivery", Render_frame);
    (1, 17, "question_turn_end_never_merges_unsubmitted_text_with_the_main_draft", Pure_semantic);
    (1, 43, "question_turn_end_keeps_collapsed_drafts_only_on_success", Pure_semantic);
    (1, 116, "question_turn_end_interrupt_restores_only_queued_input_and_main_draft", Pure_semantic);
    (1, 214, "only_a_terminal_error_for_the_replayed_turn_retires_its_draft", Pure_semantic);
    (1, 284, "older_completion_cannot_displace_an_active_or_completed_question_draft", Pure_semantic);
    (1, 325, "delayed_live_failure_or_interruption_leaves_the_current_question_alone", Pure_semantic);
    (1, 363, "replayed_idle_preserves_question_draft_until_completion", Pure_semantic);
    (1, 404, "completed_question_keeps_drafted_request_in_place_until_superseded", Pure_semantic);
    (1, 441, "question_completion_requires_redraw_before_next_becomes_send", Pure_semantic);
    (1, 462, "completed_question_still_submits_a_tagged_reply", Pure_semantic);
    (2, 7, "live_async_question_notifies_once_and_takes_priority_over_turn_completion", Pure_semantic);
    (2, 55, "async_question_notifications_respect_settings_and_ignore_empty_batches", Pure_semantic);
    (2, 81, "async_question_notification_summarizes_batches_and_bounds_long_titles", Pure_semantic);
    (2, 106, "async_question_notification_expires_when_turn_ends", Pure_semantic);
    (3, 102, "app_server_guardian_write_stdin_denial_preserves_child_action", Pure_semantic);
    (3, 161, "app_server_guardian_write_stdin_approval_and_timeout_clear_review_status", Pure_semantic);
    (3, 201, "auto_review_denials_popup_lists_stored_auto_review_denials", Snapshot_golden);
    (3, 214, "approving_recent_denial_emits_structured_core_op_once", Pure_semantic);
    (3, 240, "prompt_revert_discards_recent_denial_actions", Pure_semantic);
    (3, 255, "guardian_denied_exec_renders_warning_and_denied_request", Snapshot_golden);
    (3, 327, "guardian_approved_exec_is_hidden_from_history", Snapshot_golden);
    (3, 383, "guardian_approved_request_permissions_clears_status_without_history", Pure_semantic);
    (3, 469, "guardian_timed_out_exec_renders_warning_and_timed_out_request", Snapshot_golden);
    (3, 543, "app_server_guardian_review_started_sets_review_status", Pure_semantic);
    (3, 584, "app_server_guardian_review_denied_renders_denied_request_snapshot", Snapshot_golden);
    (3, 662, "app_server_guardian_review_timed_out_renders_timed_out_request_snapshot", Snapshot_golden);
    (3, 743, "guardian_parallel_reviews_render_aggregate_status_snapshot", Snapshot_golden);
    (3, 767, "guardian_parallel_reviews_keep_remaining_review_visible_after_denial", Pure_semantic);
    (3, 801, "guardian_cleanup_drops_stale_reviews_and_restores_mcp_status", Pure_semantic);
    (4, 35, "mcp_startup_ignores_status_for_other_thread", Pure_semantic);
    (4, 78, "mcp_apps_readiness_retries_an_in_flight_installed_mention_lookup", Mock_io);
    (4, 102, "mcp_startup_dedupes_same_round_duplicate_failure_warning", Pure_semantic);
    (4, 138, "mcp_startup_header_booting_snapshot", Snapshot_golden);
    (4, 159, "mcp_startup_updates_preserve_plan_stream_status_suppression", Pure_semantic);
    (4, 176, "mcp_startup_warning_identity_survives_resume_and_task_switch", Pure_semantic);
    (4, 210, "mcp_startup_complete_does_not_clear_running_task", Pure_semantic);
    (4, 227, "review_opens_during_mcp_startup", Pure_semantic);
    (4, 253, "inline_review_submits_during_mcp_startup", Pure_semantic);
    (4, 277, "review_and_fork_during_mcp_startup_preserve_drafts_when_foreground_work_is_pending", Pure_semantic);
    (4, 333, "pending_mcp_startup_does_not_block_queued_follow_up", Pure_semantic);
    (4, 358, "pending_mcp_startup_dispatches_queued_slash_commands", Pure_semantic);
    (4, 387, "pending_mcp_startup_does_not_reject_queued_compaction", Pure_semantic);
    (4, 405, "pending_mcp_startup_does_not_drain_follow_up_before_review_starts", Pure_semantic);
    (4, 435, "pending_mcp_startup_does_not_unblock_external_review", Pure_semantic);
    (4, 475, "pending_mcp_startup_does_not_unblock_foreground_shell", Pure_semantic);
    (4, 504, "pending_mcp_startup_does_not_unblock_foreground_compaction", Pure_semantic);
    (4, 517, "turn_start_preserves_active_mcp_startup_header", Pure_semantic);
    (4, 535, "turn_start_replaces_idle_completed_mcp_startup_header", Pure_semantic);
    (4, 554, "app_server_mcp_startup_failure_renders_warning_history", Pure_semantic);
    (4, 651, "mcp_startup_failure_restores_running_status_header", Pure_semantic);
    (4, 686, "mcp_startup_complete_preserves_review_status", Pure_semantic);
    (4, 736, "app_server_mcp_startup_lag_settles_startup_and_tracks_new_starts", Pure_semantic);
    (4, 774, "app_server_mcp_startup_lag_reports_only_explicit_cancellations", Pure_semantic);
    (4, 799, "app_server_mcp_startup_reports_failure_after_lag", Pure_semantic);
    (4, 823, "reported_mcp_startup_rechecks_an_identical_failure_after_lag", Pure_semantic);
    (4, 836, "app_server_mcp_startup_reports_cancellation_after_lag", Pure_semantic);
    (4, 857, "app_server_mcp_startup_after_lag_can_settle_without_starting_updates", Pure_semantic);
    (4, 888, "app_server_mcp_startup_late_failure_does_not_reopen_the_next_round", Pure_semantic);
    (4, 932, "app_server_mcp_startup_completed_failure_does_not_carry_into_the_next_round", Pure_semantic);
    (4, 969, "app_server_mcp_startup_next_reported_start_reactivates_progress", Pure_semantic);
    (4, 995, "disconnect_drops_stale_mcp_activity_but_keeps_an_active_turn_busy", Pure_semantic);
  ]

let count cls =
  List.length (List.filter (fun (_, _, _, c) -> c = cls) entries)

let census_pin =
  List.length entries = 106
  && List.length files = 5
  && count Pure_semantic = 83
  && count Mock_io = 4
  && count Render_frame = 8
  && count Snapshot_golden = 11
  && count Platform_blocked = 0
