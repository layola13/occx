(* Unit-test surface, fifth expansion census (tui line,
   2026-12-26).  Main-path chunk: chatwidget composer
   submission (88) + approval requests (10) + input
   queue (2) + interrupts (3) + slash command args (2)
   = 105 of the 7,407 denominator.  Lion four-way:
   Pure_semantic = A, Mock_io = B (cloud/dot/reconnect
   handoff channels), Render_frame/Snapshot_golden = D
   (frame/golden format frozen, state assertion pinned
   where present), Platform_blocked = C (none in chunk).
   Census classification alone does not reduce the
   residual; executable pins live in
   codex_unit_test_chatwidget_main_path_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/chatwidget/input_queue.rs";
    "src/chatwidget/interrupts.rs";
    "src/chatwidget/slash_command_args_tests.rs";
    "src/chatwidget/tests/approval_requests.rs";
    "src/chatwidget/tests/composer_submission.rs" ]

let entries =
  [ (0, 201, "preview_keeps_queue_categories_separate", Pure_semantic);
    (0, 235, "clear_resets_all_input_queues", Pure_semantic);
    (1, 237, "remove_resolved_prompt_removes_matching_user_input_only", Pure_semantic);
    (1, 267, "remove_resolved_prompt_matches_exec_approval_id", Pure_semantic);
    (1, 289, "remove_resolved_prompt_keeps_lifecycle_events", Pure_semantic);
    (2, 5, "parses_positional_values_switches_and_quoted_arguments", Pure_semantic);
    (2, 44, "rejects_invalid_named_arguments", Pure_semantic);
    (3, 8, "exec_approval_emits_proposed_command_and_decision_history", Render_frame);
    (3, 53, "app_server_exec_approval_request_splits_shell_wrapped_command", Pure_semantic);
    (3, 98, "app_server_write_stdin_approval_renders_terminal_input", Snapshot_golden);
    (3, 138, "app_server_exec_approval_request_preserves_permissions_context", Pure_semantic);
    (3, 204, "network_exec_approval_history_describes_session_host_allowance", Snapshot_golden);
    (3, 251, "network_exec_approval_history_describes_one_time_host_allowance", Snapshot_golden);
    (3, 294, "network_exec_approval_history_describes_canceled_host_request", Snapshot_golden);
    (3, 337, "app_server_request_permissions_preserves_file_system_permissions", Pure_semantic);
    (3, 396, "exec_approval_uses_approval_id_when_present", Pure_semantic);
    (3, 443, "exec_approval_decision_truncates_multiline_and_long_commands", Render_frame);
    (4, 18, "cloud_recovery_fills_an_earlier_gap_without_replacing_the_active_copy", Mock_io);
    (4, 245, "cloud_recovery_settles_an_admitted_turn_before_its_stream_start", Mock_io);
    (4, 321, "cloud_connection_keeps_the_editable_draft_until_its_session_arrives", Render_frame);
    (4, 352, "disconnected_tab_keeps_exact_exit_out_of_the_queue", Pure_semantic);
    (4, 365, "reconnect_keeps_a_split_command_unselected_in_the_new_widget", Mock_io);
    (4, 388, "reconnect_keeps_a_dismissed_command_popup_closed", Mock_io);
    (4, 403, "reconnect_queues_enter_and_resumes_ordinary_next_turn_submission", Render_frame);
    (4, 462, "alt_v_pastes_with_a_pager_remap_but_sends_with_a_queue_remap", Pure_semantic);
    (4, 497, "composer_submission_sends_once_and_requests_latest", Pure_semantic);
    (4, 525, "dot_composer_sends_expanded_paste_only_to_the_open_room", Mock_io);
    (4, 546, "dot_reply_accepts_clipboard_and_file_images_with_a_text_only_coding_model", Mock_io);
    (4, 585, "dot_composer_restores_rejected_image_drafts", Mock_io);
    (4, 620, "dot_reply_composer_keeps_the_quote_separate_from_the_draft", Render_frame);
    (4, 684, "user_submission_does_not_commit_recap_loading_to_history", Pure_semantic);
    (4, 703, "hidden_shell_paste_submits_literal_prompt", Pure_semantic);
    (4, 714, "hidden_shell_paste_recalled_from_history_submits_literal_prompt", Pure_semantic);
    (4, 730, "hidden_shell_paste_queued_during_turn_submits_literal_prompt", Snapshot_golden);
    (4, 751, "hidden_shell_paste_restored_by_queue_edit_submits_literal_prompt", Pure_semantic);
    (4, 767, "hidden_shell_paste_restored_by_interrupt_submits_literal_prompt", Pure_semantic);
    (4, 781, "hidden_shell_paste_restored_after_image_rejection_submits_literal_prompt", Pure_semantic);
    (4, 804, "hidden_shell_paste_restored_after_unavailable_model_submits_literal_prompt", Pure_semantic);
    (4, 819, "rejected_hidden_shell_paste_preserves_colliding_draft_paste", Pure_semantic);
    (4, 845, "hidden_shell_paste_queued_before_session_submits_literal_prompt", Pure_semantic);
    (4, 858, "parent_owned_thread_blocks_all_direct_input_entry_points", Pure_semantic);
    (4, 917, "parent_owned_thread_blocks_settings_shortcuts", Pure_semantic);
    (4, 963, "disconnect_restores_initial_prompt_without_submitting_it", Pure_semantic);
    (4, 974, "parent_owned_thread_restores_pending_initial_prompt", Pure_semantic);
    (4, 1004, "parent_owned_thread_preserves_queued_input_before_draining", Pure_semantic);
    (4, 1038, "handoff_image_survives_model_rejection_and_submission_failure", Mock_io);
    (4, 1141, "local_clipboard_image_does_not_turn_a_held_bang_into_a_shell_command", Pure_semantic);
    (4, 1200, "submission_preserves_text_elements_and_local_images", Pure_semantic);
    (4, 1294, "submission_includes_configured_active_permission_profile", Pure_semantic);
    (4, 1373, "submission_omits_active_permission_profile_for_legacy_snapshot", Pure_semantic);
    (4, 1427, "submission_with_remote_and_local_images_keeps_local_placeholder_numbering", Pure_semantic);
    (4, 1532, "enter_with_only_remote_images_submits_user_turn", Pure_semantic);
    (4, 1609, "shift_enter_with_only_remote_images_does_not_submit_user_turn", Pure_semantic);
    (4, 1655, "enter_with_only_remote_images_does_not_submit_when_modal_is_active", Pure_semantic);
    (4, 1701, "enter_with_only_remote_images_does_not_submit_when_input_disabled", Pure_semantic);
    (4, 1750, "submission_prefers_selected_duplicate_skill_path", Pure_semantic);
    (4, 1840, "plugin_mention_does_not_suppress_same_name_skill", Pure_semantic);
    (4, 1939, "blocked_image_restore_preserves_mention_bindings", Pure_semantic);
    (4, 1994, "blocked_image_restore_with_remote_images_keeps_local_placeholder_mapping", Pure_semantic);
    (4, 2038, "draft_handoffs_preserve_literal_and_shell_bang", Render_frame);
    (4, 2096, "startup_draft_handoff_preserves_cursor_and_large_paste", Mock_io);
    (4, 2118, "startup_draft_handoff_merges_existing_prompt_images_and_large_pastes", Mock_io);
    (4, 2183, "startup_draft_handoff_rebases_cursor_around_colliding_large_pastes", Mock_io);
    (4, 2228, "startup_draft_handoff_preserves_cleared_history_across_session_configuration", Mock_io);
    (4, 2290, "startup_draft_handoff_keeps_vim_insert_mode_for_nonempty_drafts", Mock_io);
    (4, 2311, "startup_draft_handoff_syncs_file_search_with_restored_interior_cursor", Mock_io);
    (4, 2334, "startup_draft_file_search_waits_for_protected_view_and_enabled_input", Pure_semantic);
    (4, 2374, "queued_restore_with_remote_images_keeps_local_placeholder_mapping", Pure_semantic);
    (4, 2419, "restored_message_preserves_existing_composer_draft_and_attachments", Pure_semantic);
    (4, 2465, "interrupted_turn_restore_keeps_active_mode_for_resubmission", Pure_semantic);
    (4, 2511, "remap_placeholders_uses_attachment_labels", Pure_semantic);
    (4, 2580, "remap_placeholders_uses_byte_ranges_when_placeholder_missing", Pure_semantic);
    (4, 2642, "empty_enter_during_task_does_not_queue", Pure_semantic);
    (4, 2679, "output_free_esc_interrupt_keeps_prompt_and_opens_blank_composer", Pure_semantic);
    (4, 2715, "output_free_ctrl_c_interrupt_keeps_prompt_and_opens_blank_composer", Pure_semantic);
    (4, 2741, "pending_steer_esc_does_not_steal_vim_insert_escape", Pure_semantic);
    (4, 2770, "pending_steer_interrupt_uses_remapped_binding", Pure_semantic);
    (4, 2796, "interrupted_reopened_steer_keeps_its_receipt_while_parked", Pure_semantic);
    (4, 2845, "cloud_interrupt_retries_only_the_discarded_steer_after_handoff", Mock_io);
    (4, 2981, "cloud_follow_up_returns_to_draft_when_either_interrupt_succeeds", Mock_io);
    (4, 3016, "rejected_cloud_follow_up_keeps_the_new_draft_separate", Mock_io);
    (4, 3043, "resumed_steers_reconcile_by_client_id_and_hold_unmatched_admissions", Pure_semantic);
    (4, 3137, "restore_thread_input_state_applies_running_state_policy", Pure_semantic);
    (4, 3278, "default_shortcuts_edit_most_recent_queued_message", Pure_semantic);
    (4, 3300, "unbound_queued_message_edit_does_not_fall_back_to_alt_up", Pure_semantic);
    (4, 3321, "queued_message_edit_hint_displays_configured_chords", Pure_semantic);
    (4, 3352, "enqueueing_history_prompt_multiple_times_is_stable", Pure_semantic);
    (4, 3380, "submit_user_message_ignores_inaccessible_app_mentions_from_bindings", Pure_semantic);
    (4, 3438, "user_message_display_from_inputs_matches_flattened_user_message_shape", Pure_semantic);
    (4, 3484, "user_message_display_from_inputs_hides_prompt_context", Pure_semantic);
    (4, 3510, "task_and_plugin_mentions_with_same_name_keep_prompt_order", Pure_semantic);
    (4, 3642, "task_mention_submission_and_transcript_preserve_the_visible_title", Pure_semantic);
    (4, 3718, "switching_task_hosts_keeps_only_the_supported_reference_at_its_original_position", Pure_semantic);
    (4, 3833, "committed_user_message_with_hidden_prompt_context_renders_local_images", Pure_semantic);
    (4, 3870, "interrupt_restores_queued_messages_into_composer", Pure_semantic);
    (4, 3908, "interrupt_prepends_queued_messages_before_existing_composer_text", Pure_semantic);
    (4, 3939, "reconnect_resumes_unsent_input_and_reconciles_confirmed_submissions", Mock_io);
    (4, 4047, "reconnect_keeps_queue_paused_after_pending_compact", Mock_io);
    (4, 4064, "image_submission_is_portable_for_new_turns_and_steers", Pure_semantic);
    (4, 4211, "image_preparation_failure_restores_full_input_without_submitting", Render_frame);
    (4, 4332, "image_preparation_keeps_input_responsive_and_preserves_pending_input", Render_frame);
    (4, 4502, "archived_view_preserves_pending_steer_when_interrupt_arrives", Pure_semantic);
    (4, 4521, "archived_view_preserves_initial_prompt_and_dismisses_search", Pure_semantic);
    (4, 4542, "provider_error_recovers_only_the_rejected_steer", Pure_semantic);
    (4, 4570, "provider_error_recovers_the_rejected_initial_prompt", Pure_semantic) ]

let count classification =
  List.length
    (List.filter (fun (_, _, _, c) -> c = classification) entries)

let census_pin =
  List.length entries = 105
  && List.length files = 5
  && count Pure_semantic = 73
  && count Mock_io = 19
  && count Render_frame = 8
  && count Snapshot_golden = 5
  && count Platform_blocked = 0
