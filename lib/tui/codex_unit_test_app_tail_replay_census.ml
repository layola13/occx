(* Unit-test surface, tui support round 5 line A census
   (2026-12-27).  App tail / buffered-replay cluster: the
   remaining 70 unclaimed tests of src/app/tests.rs
   (lines 8349-13385), all 14 of
   src/app/tests/buffered_replay.rs, and the first
   unclaimed test of src/app/tests/new_session_tests.rs
   = 85 gross of the 7,407 denominator.  Checked by name
   against every codex_unit_test_*census*.ml and the
   verdicts registry: none of these 85 names was
   previously census-registered, so gross = net new 85.
   Avoids E widgets/markdown/text-render, F
   keymap/terminal/theme/statusline and the other
   round-5 lines.  Lion four-way by primary assertion
   surface: Pure_semantic = A, Mock_io = B (embedded
   app-server/channel/fs/rollout harness mocked, order
   and outcome pinned), Snapshot_golden = D (golden
   format frozen, state/wording pinned),
   Platform_blocked = C (0; remote/windows fields are
   data branches simulated on Linux, nothing
   skip-counted, nothing fake-cleared).  Dual caliber,
   never mixed: A+B semantic pins versus D snapshot
   entries, counted in census_pin below.  Census alone
   does not reduce the residual; executable pins live
   in codex_unit_test_app_tail_replay_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/tests.rs"; "src/app/tests/buffered_replay.rs";
    "src/app/tests/new_session_tests.rs" ]

let entries =
  [
    ("tests.rs", 8349, "primary_thread_ignores_child_mcp_startup_notifications", Mock_io);
    ("tests.rs", 8448, "active_side_thread_renders_live_mcp_startup_notifications", Mock_io);
    ("tests.rs", 8555, "side_restore_user_message_puts_inline_question_back_in_composer", Pure_semantic);
    ("tests.rs", 8568, "side_discard_selection_only_closes_the_active_side", Pure_semantic);
    ("tests.rs", 8598, "discard_side_thread_removes_agent_navigation_entry", Mock_io);
    ("tests.rs", 8630, "discard_side_thread_keeps_local_state_when_server_close_fails", Mock_io);
    ("tests.rs", 8668, "background_side_cleanup_removes_local_state_and_ignores_late_events", Mock_io);
    ("tests.rs", 8774, "discard_closed_side_thread_removes_local_state_without_server_rpc", Mock_io);
    ("tests.rs", 8805, "closed_agent_return_target_returns_none_for_non_shutdown_event", Pure_semantic);
    ("tests.rs", 8820, "closed_agent_return_target_returns_none_for_primary_thread_shutdown", Pure_semantic);
    ("tests.rs", 8834, "closed_agent_return_target_returns_ids_for_non_primary_shutdown", Pure_semantic);
    ("tests.rs", 8849, "closed_agent_return_target_returns_none_when_shutdown_exit_is_pending", Pure_semantic);
    ("tests.rs", 8865, "closed_agent_return_target_still_switches_for_other_pending_exit_thread", Pure_semantic);
    ("tests.rs", 9008, "clear_ui_after_long_transcript_snapshots_fresh_header_only", Snapshot_golden);
    ("tests.rs", 9014, "ctrl_l_preserves_the_transcript_and_draft_after_clearing_the_screen", Snapshot_golden);
    ("tests.rs", 9363, "thread_goal_pause_and_resume_without_a_goal_explain_how_to_create_one", Snapshot_golden);
    ("tests.rs", 9433, "set_thread_goal_draft_materializes_long_objective_and_confirms_before_paste", Mock_io);
    ("tests.rs", 9655, "replace_goal_confirmation_snapshot", Snapshot_golden);
    ("tests.rs", 9705, "owned_stream_reflows_at_allocated_width_without_reporting_activity", Snapshot_golden);
    ("tests.rs", 9810, "app_server_thread_replacement_clears_previous_transcript_before_replay", Snapshot_golden);
    ("tests.rs", 9908, "capped_resize_reflow_renders_recent_suffix_only", Pure_semantic);
    ("tests.rs", 9935, "uncapped_resize_reflow_renders_all_cells_when_row_cap_absent", Pure_semantic);
    ("tests.rs", 9950, "resize_reflow_wraps_transcript_early_when_pet_is_enabled", Pure_semantic);
    ("tests.rs", 9976, "closing_fullscreen_inline_overlay_restores_history_once", Mock_io);
    ("tests.rs", 10008, "copy_picker_opening_preserves_terminal_scrollback_without_reflow", Mock_io);
    ("tests.rs", 10084, "uncapped_resize_reflow_renders_all_cells_under_row_limit", Pure_semantic);
    ("tests.rs", 10110, "initial_replay_buffer_keeps_recent_rows_when_row_cap_present", Mock_io);
    ("tests.rs", 10144, "required_stream_reflow_during_capped_initial_replay_uses_transcript_tail", Snapshot_golden);
    ("tests.rs", 10198, "directive_only_completion_removes_streamed_directive", Snapshot_golden);
    ("tests.rs", 10233, "required_stream_reflow_during_capped_initial_replay_survives_transcript_overlay", Mock_io);
    ("tests.rs", 10296, "thread_switch_replay_buffer_uses_transcript_tail_mode_when_row_cap_present", Pure_semantic);
    ("tests.rs", 10311, "thread_switch_replay_buffer_is_disabled_without_row_cap", Pure_semantic);
    ("tests.rs", 10321, "height_shrink_schedules_resize_reflow", Pure_semantic);
    ("tests.rs", 10340, "resizing_empty_transcript_schedules_settled_size_recheck", Mock_io);
    ("tests.rs", 10495, "feedback_submission_stages_logs_cleans_up_and_emits_error_history_cell", Mock_io);
    ("tests.rs", 10604, "local_feedback_saves_a_zip_with_only_consented_logs_and_never_uploads", Mock_io);
    ("tests.rs", 10697, "feedback_saved_receipt_shows_the_full_archive_path", Snapshot_golden);
    ("tests.rs", 10713, "feedback_submission_for_inactive_thread_replays_into_origin_thread", Mock_io);
    ("tests.rs", 10836, "active_turn_not_steerable_turn_error_extracts_structured_server_error", Pure_semantic);
    ("tests.rs", 10861, "active_turn_steer_race_detects_missing_active_turn", Pure_semantic);
    ("tests.rs", 10879, "active_turn_steer_race_extracts_actual_turn_id_from_mismatch", Pure_semantic);
    ("tests.rs", 10898, "active_turn_interrupt_race_extracts_actual_turn_id_from_mismatch", Pure_semantic);
    ("tests.rs", 10915, "backtrack_selection_preserves_selected_prompt_and_requests_branch", Mock_io);
    ("tests.rs", 11090, "backtrack_branch_failure_restores_selected_prompt_snapshot", Snapshot_golden);
    ("tests.rs", 11114, "remote_resume_current_cwd_rejection_snapshot", Snapshot_golden);
    ("tests.rs", 11156, "remote_exec_resume_current_cwd_is_rejected", Mock_io);
    ("tests.rs", 11205, "in_app_resume_session_cwd_without_metadata_is_non_fatal", Snapshot_golden);
    ("tests.rs", 11248, "remote_resume_keeps_server_only_cwd_out_of_local_config", Mock_io);
    ("tests.rs", 11388, "in_app_resume_uses_configured_or_explicit_cwd", Mock_io);
    ("tests.rs", 11583, "remembered_current_cwd_stays_at_launch_across_in_app_resumes", Mock_io);
    ("tests.rs", 11705, "prompt_edit_reverts_earlier_and_first_visible_prompts_in_place", Mock_io);
    ("tests.rs", 12187, "replay_thread_snapshot_replays_turn_history_in_order", Mock_io);
    ("tests.rs", 12280, "replace_chat_widget_reseeds_collab_agent_metadata_for_replay", Mock_io);
    ("tests.rs", 12362, "refreshed_snapshot_session_persists_resumed_turns", Mock_io);
    ("tests.rs", 12439, "new_session_requests_shutdown_for_previous_conversation", Mock_io);
    ("tests.rs", 12493, "shutdown_first_exit_returns_immediate_exit_when_shutdown_submit_fails", Mock_io);
    ("tests.rs", 12513, "shutdown_first_exit_uses_app_server_shutdown_without_submitting_op", Mock_io);
    ("tests.rs", 12537, "interrupt_without_active_turn_is_treated_as_handled", Mock_io);
    ("tests.rs", 12571, "override_turn_context_sends_thread_settings_update", Mock_io);
    ("tests.rs", 12699, "selecting_cyber_model_defaults_active_thread_to_auto_review", Mock_io);
    ("tests.rs", 12831, "changing_cyber_model_reasoning_preserves_selected_permissions", Mock_io);
    ("tests.rs", 12971, "selecting_cyber_model_falls_back_to_user_when_auto_review_is_unavailable", Pure_semantic);
    ("tests.rs", 13005, "selecting_cyber_model_respects_auto_review_requirements", Mock_io);
    ("tests.rs", 13091, "thread_setting_update_params_sync_model_and_default_reasoning", Pure_semantic);
    ("tests.rs", 13142, "inactive_thread_settings_notification_updates_cached_collaboration_mode", Mock_io);
    ("tests.rs", 13241, "clear_only_ui_reset_preserves_chat_session_state", Mock_io);
    ("tests.rs", 13308, "clear_only_ui_reset_allows_active_skill_warning_to_render_again", Pure_semantic);
    ("tests.rs", 13336, "backtrack_esc_does_not_steal_empty_vim_insert_escape", Pure_semantic);
    ("tests.rs", 13362, "side_conversations_reject_backtrack_esc_without_stealing_vim_insert_escape", Pure_semantic);
    ("tests.rs", 13385, "side_backtrack_rejection_reports_unavailable_message_snapshot", Snapshot_golden);
    ("buffered_replay.rs", 43, "refreshed_active_reasoning_accepts_later_deltas_and_complete_summary", Snapshot_golden);
    ("buffered_replay.rs", 194, "buffered_replay_keeps_unfinished_and_unrelated_deltas_in_order", Mock_io);
    ("buffered_replay.rs", 235, "evicted_voice_delegation_marker_still_suppresses_private_replay", Mock_io);
    ("buffered_replay.rs", 349, "saved_voice_turn_suppresses_reasoning_without_hiding_typed_reasoning", Mock_io);
    ("buffered_replay.rs", 396, "snapshot_keeps_typed_output_before_voice_handoff_in_the_same_turn", Pure_semantic);
    ("buffered_replay.rs", 473, "snapshot_keeps_typed_item_completed_after_voice_handoff", Pure_semantic);
    ("buffered_replay.rs", 543, "voice_handoff_replay_keeps_public_reasoning_and_hides_private_reasoning", Snapshot_golden);
    ("buffered_replay.rs", 690, "switching_back_to_a_long_running_turn_preserves_steering", Snapshot_golden);
    ("buffered_replay.rs", 737, "buffered_replay_renders_completed_text_without_streaming_again", Snapshot_golden);
    ("buffered_replay.rs", 764, "buffered_replay_preserves_text_before_interactive_requests", Mock_io);
    ("buffered_replay.rs", 788, "misalignment_buffered_replay_preserves_input_after_continuation", Snapshot_golden);
    ("buffered_replay.rs", 903, "misalignment_replay_blocks_when_turn_start_was_evicted", Mock_io);
    ("buffered_replay.rs", 967, "foreground_events_keep_arrival_order_beyond_the_replay_capacity", Mock_io);
    ("buffered_replay.rs", 998, "active_history_batch_is_delivered_without_replay_buffering", Mock_io);
    ("new_session_tests.rs", 22, "session_lookup_distinguishes_missing_and_unreadable_rollouts", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 25
  && count Mock_io = 41
  && count Render_frame = 0
  && count Snapshot_golden = 19
  && count Platform_blocked = 0
