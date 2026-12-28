(* Unit-test surface, eleventh expansion census (tui line,
   2026-12-27).  Main-path chunk after chatwidget popups
   + settings: composer_submission 88 + side 13 = 101 of
   the 7,407 denominator.  Lion four-way:
   Pure_semantic = A, Mock_io = B (clipboard/tempdir/
   image-preparation harness mocked, assertions pinned),
   Snapshot_golden = D (frame/golden format frozen,
   state/wording assertion pinned where present),
   Platform_blocked = C (none in this chunk; no
   windows/macOS arm).  Census alone does not reduce the
   residual; executable pins live in
   codex_unit_test_chatwidget_composer_side_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/chatwidget/tests/composer_submission.rs";
    "src/chatwidget/tests/side.rs" ]

let entries =
  [
    ("composer_submission.rs", 17, "cloud_recovery_fills_an_earlier_gap_without_replacing_the_active_copy", Pure_semantic);
    ("composer_submission.rs", 244, "cloud_recovery_settles_an_admitted_turn_before_its_stream_start", Snapshot_golden);
    ("composer_submission.rs", 320, "cloud_connection_keeps_the_editable_draft_until_its_session_arrives", Snapshot_golden);
    ("composer_submission.rs", 351, "disconnected_tab_keeps_exact_exit_out_of_the_queue", Pure_semantic);
    ("composer_submission.rs", 364, "reconnect_keeps_a_split_command_unselected_in_the_new_widget", Pure_semantic);
    ("composer_submission.rs", 387, "reconnect_keeps_a_dismissed_command_popup_closed", Pure_semantic);
    ("composer_submission.rs", 402, "reconnect_queues_enter_and_resumes_ordinary_next_turn_submission", Snapshot_golden);
    ("composer_submission.rs", 461, "alt_v_pastes_with_a_pager_remap_but_sends_with_a_queue_remap", Pure_semantic);
    ("composer_submission.rs", 496, "composer_submission_sends_once_and_requests_latest", Pure_semantic);
    ("composer_submission.rs", 524, "dot_composer_sends_expanded_paste_only_to_the_open_room", Pure_semantic);
    ("composer_submission.rs", 545, "dot_reply_accepts_clipboard_and_file_images_with_a_text_only_coding_model", Mock_io);
    ("composer_submission.rs", 584, "dot_composer_restores_rejected_image_drafts", Snapshot_golden);
    ("composer_submission.rs", 619, "dot_reply_composer_keeps_the_quote_separate_from_the_draft", Snapshot_golden);
    ("composer_submission.rs", 683, "user_submission_does_not_commit_recap_loading_to_history", Pure_semantic);
    ("composer_submission.rs", 702, "hidden_shell_paste_submits_literal_prompt", Pure_semantic);
    ("composer_submission.rs", 713, "hidden_shell_paste_recalled_from_history_submits_literal_prompt", Pure_semantic);
    ("composer_submission.rs", 729, "hidden_shell_paste_queued_during_turn_submits_literal_prompt", Snapshot_golden);
    ("composer_submission.rs", 750, "hidden_shell_paste_restored_by_queue_edit_submits_literal_prompt", Pure_semantic);
    ("composer_submission.rs", 766, "hidden_shell_paste_restored_by_interrupt_submits_literal_prompt", Pure_semantic);
    ("composer_submission.rs", 780, "hidden_shell_paste_restored_after_image_rejection_submits_literal_prompt", Pure_semantic);
    ("composer_submission.rs", 803, "hidden_shell_paste_restored_after_unavailable_model_submits_literal_prompt", Pure_semantic);
    ("composer_submission.rs", 818, "rejected_hidden_shell_paste_preserves_colliding_draft_paste", Pure_semantic);
    ("composer_submission.rs", 844, "hidden_shell_paste_queued_before_session_submits_literal_prompt", Pure_semantic);
    ("composer_submission.rs", 857, "parent_owned_thread_blocks_all_direct_input_entry_points", Snapshot_golden);
    ("composer_submission.rs", 916, "parent_owned_thread_blocks_settings_shortcuts", Snapshot_golden);
    ("composer_submission.rs", 962, "disconnect_restores_initial_prompt_without_submitting_it", Pure_semantic);
    ("composer_submission.rs", 973, "parent_owned_thread_restores_pending_initial_prompt", Pure_semantic);
    ("composer_submission.rs", 1003, "parent_owned_thread_preserves_queued_input_before_draining", Pure_semantic);
    ("composer_submission.rs", 1037, "handoff_image_survives_model_rejection_and_submission_failure", Snapshot_golden);
    ("composer_submission.rs", 1140, "local_clipboard_image_does_not_turn_a_held_bang_into_a_shell_command", Mock_io);
    ("composer_submission.rs", 1199, "submission_preserves_text_elements_and_local_images", Pure_semantic);
    ("composer_submission.rs", 1293, "submission_includes_configured_active_permission_profile", Pure_semantic);
    ("composer_submission.rs", 1372, "submission_omits_active_permission_profile_for_legacy_snapshot", Pure_semantic);
    ("composer_submission.rs", 1426, "submission_with_remote_and_local_images_keeps_local_placeholder_numbering", Pure_semantic);
    ("composer_submission.rs", 1531, "enter_with_only_remote_images_submits_user_turn", Pure_semantic);
    ("composer_submission.rs", 1608, "shift_enter_with_only_remote_images_does_not_submit_user_turn", Pure_semantic);
    ("composer_submission.rs", 1654, "enter_with_only_remote_images_does_not_submit_when_modal_is_active", Pure_semantic);
    ("composer_submission.rs", 1700, "enter_with_only_remote_images_does_not_submit_when_input_disabled", Pure_semantic);
    ("composer_submission.rs", 1749, "submission_prefers_selected_duplicate_skill_path", Pure_semantic);
    ("composer_submission.rs", 1839, "plugin_mention_does_not_suppress_same_name_skill", Pure_semantic);
    ("composer_submission.rs", 1938, "blocked_image_restore_preserves_mention_bindings", Pure_semantic);
    ("composer_submission.rs", 1993, "blocked_image_restore_with_remote_images_keeps_local_placeholder_mapping", Pure_semantic);
    ("composer_submission.rs", 2037, "draft_handoffs_preserve_literal_and_shell_bang", Snapshot_golden);
    ("composer_submission.rs", 2095, "startup_draft_handoff_preserves_cursor_and_large_paste", Pure_semantic);
    ("composer_submission.rs", 2117, "startup_draft_handoff_merges_existing_prompt_images_and_large_pastes", Pure_semantic);
    ("composer_submission.rs", 2182, "startup_draft_handoff_rebases_cursor_around_colliding_large_pastes", Pure_semantic);
    ("composer_submission.rs", 2227, "startup_draft_handoff_preserves_cleared_history_across_session_configuration", Pure_semantic);
    ("composer_submission.rs", 2289, "startup_draft_handoff_keeps_vim_insert_mode_for_nonempty_drafts", Pure_semantic);
    ("composer_submission.rs", 2310, "startup_draft_handoff_syncs_file_search_with_restored_interior_cursor", Pure_semantic);
    ("composer_submission.rs", 2333, "startup_draft_file_search_waits_for_protected_view_and_enabled_input", Pure_semantic);
    ("composer_submission.rs", 2373, "queued_restore_with_remote_images_keeps_local_placeholder_mapping", Pure_semantic);
    ("composer_submission.rs", 2418, "restored_message_preserves_existing_composer_draft_and_attachments", Pure_semantic);
    ("composer_submission.rs", 2464, "interrupted_turn_restore_keeps_active_mode_for_resubmission", Pure_semantic);
    ("composer_submission.rs", 2510, "remap_placeholders_uses_attachment_labels", Pure_semantic);
    ("composer_submission.rs", 2579, "remap_placeholders_uses_byte_ranges_when_placeholder_missing", Pure_semantic);
    ("composer_submission.rs", 2641, "empty_enter_during_task_does_not_queue", Pure_semantic);
    ("composer_submission.rs", 2678, "output_free_esc_interrupt_keeps_prompt_and_opens_blank_composer", Pure_semantic);
    ("composer_submission.rs", 2714, "output_free_ctrl_c_interrupt_keeps_prompt_and_opens_blank_composer", Snapshot_golden);
    ("composer_submission.rs", 2740, "pending_steer_esc_does_not_steal_vim_insert_escape", Pure_semantic);
    ("composer_submission.rs", 2769, "pending_steer_interrupt_uses_remapped_binding", Pure_semantic);
    ("composer_submission.rs", 2795, "interrupted_reopened_steer_keeps_its_receipt_while_parked", Pure_semantic);
    ("composer_submission.rs", 2844, "cloud_interrupt_retries_only_the_discarded_steer_after_handoff", Pure_semantic);
    ("composer_submission.rs", 2980, "cloud_follow_up_returns_to_draft_when_either_interrupt_succeeds", Pure_semantic);
    ("composer_submission.rs", 3015, "rejected_cloud_follow_up_keeps_the_new_draft_separate", Pure_semantic);
    ("composer_submission.rs", 3042, "resumed_steers_reconcile_by_client_id_and_hold_unmatched_admissions", Pure_semantic);
    ("composer_submission.rs", 3136, "restore_thread_input_state_applies_running_state_policy", Pure_semantic);
    ("composer_submission.rs", 3277, "default_shortcuts_edit_most_recent_queued_message", Pure_semantic);
    ("composer_submission.rs", 3299, "unbound_queued_message_edit_does_not_fall_back_to_alt_up", Pure_semantic);
    ("composer_submission.rs", 3320, "queued_message_edit_hint_displays_configured_chords", Pure_semantic);
    ("composer_submission.rs", 3351, "enqueueing_history_prompt_multiple_times_is_stable", Pure_semantic);
    ("composer_submission.rs", 3379, "submit_user_message_ignores_inaccessible_app_mentions_from_bindings", Pure_semantic);
    ("composer_submission.rs", 3437, "user_message_display_from_inputs_matches_flattened_user_message_shape", Pure_semantic);
    ("composer_submission.rs", 3483, "user_message_display_from_inputs_hides_prompt_context", Pure_semantic);
    ("composer_submission.rs", 3509, "task_and_plugin_mentions_with_same_name_keep_prompt_order", Pure_semantic);
    ("composer_submission.rs", 3641, "task_mention_submission_and_transcript_preserve_the_visible_title", Snapshot_golden);
    ("composer_submission.rs", 3717, "switching_task_hosts_keeps_only_the_supported_reference_at_its_original_position", Pure_semantic);
    ("composer_submission.rs", 3832, "committed_user_message_with_hidden_prompt_context_renders_local_images", Pure_semantic);
    ("composer_submission.rs", 3869, "interrupt_restores_queued_messages_into_composer", Pure_semantic);
    ("composer_submission.rs", 3907, "interrupt_prepends_queued_messages_before_existing_composer_text", Pure_semantic);
    ("composer_submission.rs", 3938, "reconnect_resumes_unsent_input_and_reconciles_confirmed_submissions", Snapshot_golden);
    ("composer_submission.rs", 4046, "reconnect_keeps_queue_paused_after_pending_compact", Pure_semantic);
    ("composer_submission.rs", 4063, "image_submission_is_portable_for_new_turns_and_steers", Mock_io);
    ("composer_submission.rs", 4210, "image_preparation_failure_restores_full_input_without_submitting", Mock_io);
    ("composer_submission.rs", 4331, "image_preparation_keeps_input_responsive_and_preserves_pending_input", Mock_io);
    ("composer_submission.rs", 4501, "archived_view_preserves_pending_steer_when_interrupt_arrives", Pure_semantic);
    ("composer_submission.rs", 4520, "archived_view_preserves_initial_prompt_and_dismisses_search", Pure_semantic);
    ("composer_submission.rs", 4541, "provider_error_recovers_only_the_rejected_steer", Pure_semantic);
    ("composer_submission.rs", 4569, "provider_error_recovers_the_rejected_initial_prompt", Pure_semantic);
    ("side.rs", 7, "suppressed_interrupted_turn_notice_skips_history_warning", Pure_semantic);
    ("side.rs", 49, "slash_rename_is_rejected_for_side_threads", Pure_semantic);
    ("side.rs", 60, "slash_rename_with_args_is_rejected_for_side_threads", Pure_semantic);
    ("side.rs", 71, "slash_commands_without_side_flag_are_rejected_for_side_threads", Pure_semantic);
    ("side.rs", 108, "slash_side_is_rejected_for_side_threads", Pure_semantic);
    ("side.rs", 137, "side_aliases_are_rejected_during_review_mode", Pure_semantic);
    ("side.rs", 168, "slash_btw_is_rejected_before_the_session_starts", Pure_semantic);
    ("side.rs", 194, "submit_user_message_as_plain_user_turn_does_not_run_shell_commands", Pure_semantic);
    ("side.rs", 220, "side_aliases_without_args_start_empty_side_conversations", Pure_semantic);
    ("side.rs", 249, "side_aliases_request_forked_questions_while_task_running", Snapshot_golden);
    ("side.rs", 302, "side_context_label_preserves_status_line_snapshot", Snapshot_golden);
    ("side.rs", 325, "side_context_label_shows_parent_status_snapshot", Snapshot_golden);
    ("side.rs", 346, "side_context_label_shows_hidden_side_snapshot", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 101
  && count Pure_semantic = 79
  && count Mock_io = 5
  && count Render_frame = 0
  && count Snapshot_golden = 17
  && count Platform_blocked = 0
