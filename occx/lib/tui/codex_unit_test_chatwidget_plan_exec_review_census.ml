(* Unit-test surface, seventh expansion census (tui line,
   2026-12-26).  Main-path chunk after chatwidget slash +
   permissions: plan_mode (65) + exec_flow (54) +
   review_mode (44) = 163 of the 7,407 denominator.
   Lion four-way: Pure_semantic = A, Mock_io = B,
   Render_frame / Snapshot_golden = D (frame/golden
   format frozen, state/wording assertion pinned where
   present), Platform_blocked = C.  No windows/platform
   arm and no external IO channel in this chunk: plugin
   link and clipboard-adjacent entries classify on their
   state assertion, the link/catalog fetch itself stays
   unpinned pure semantic, not fake-cleared.  Census
   classification alone does not reduce the residual;
   executable pins live in
   codex_unit_test_chatwidget_plan_exec_review_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/chatwidget/tests/plan_mode.rs";
    "src/chatwidget/tests/exec_flow.rs";
    "src/chatwidget/tests/review_mode.rs" ]

let entries =
  [
    (0, 72, "plan_draft_footer_snapshot", Snapshot_golden);
    (0, 88, "plan_implementation_popup_snapshot", Snapshot_golden);
    (0, 98, "plan_implementation_popup_context_usage_snapshot", Snapshot_golden);
    (0, 111, "plan_implementation_popup_yes_emits_submit_message_event", Pure_semantic);
    (0, 134, "plan_implementation_popup_clear_context_emits_clear_submit_event", Pure_semantic);
    (0, 152, "plan_implementation_clear_context_requires_default_mode_and_plan", Pure_semantic);
    (0, 212, "submit_user_message_with_mode_sets_coding_collaboration_mode", Pure_semantic);
    (0, 237, "reasoning_selection_in_plan_mode_opens_scope_prompt_event", Render_frame);
    (0, 268, "reasoning_selection_in_plan_mode_without_effort_change_does_not_open_scope_prompt_event", Pure_semantic);
    (0, 296, "reasoning_selection_in_plan_mode_matching_plan_effort_but_different_global_opens_scope_prompt", Pure_semantic);
    (0, 327, "reasoning_shortcut_in_plan_mode_updates_plan_override_without_prompt_or_persist", Pure_semantic);
    (0, 374, "advanced_reasoning_selection_in_plan_mode_uses_expected_scope", Pure_semantic);
    (0, 420, "plan_mode_reasoning_override_is_marked_current_in_reasoning_popup", Render_frame);
    (0, 443, "reasoning_selection_in_plan_mode_model_switch_does_not_open_scope_prompt_event", Pure_semantic);
    (0, 469, "plan_reasoning_scope_popup_all_modes_persists_global_and_plan_override", Pure_semantic);
    (0, 502, "plan_mode_prompt_notification_uses_dedicated_type_name", Pure_semantic);
    (0, 520, "open_plan_implementation_prompt_sets_pending_notification", Pure_semantic);
    (0, 534, "open_plan_reasoning_scope_prompt_sets_pending_notification", Pure_semantic);
    (0, 548, "agent_turn_complete_does_not_override_pending_plan_mode_prompt_notification", Pure_semantic);
    (0, 563, "request_user_input_notification_overrides_pending_agent_turn_complete_notification", Pure_semantic);
    (0, 593, "delayed_user_input_notifies_and_is_discarded_on_disconnect", Pure_semantic);
    (0, 629, "plan_reasoning_scope_popup_mentions_selected_reasoning", Render_frame);
    (0, 651, "plan_reasoning_scope_popup_mentions_built_in_plan_default_when_no_override", Render_frame);
    (0, 668, "plan_reasoning_scope_popup_plan_only_does_not_update_all_modes_reasoning", Pure_semantic);
    (0, 695, "submit_user_message_with_mode_errors_when_mode_changes_during_running_turn", Pure_semantic);
    (0, 723, "submit_user_message_blocks_when_thread_model_is_unavailable", Pure_semantic);
    (0, 745, "submit_user_message_with_mode_allows_same_mode_during_running_turn", Pure_semantic);
    (0, 774, "submit_user_message_with_mode_submits_when_plan_stream_is_not_active", Pure_semantic);
    (0, 803, "plan_implementation_popup_skips_replayed_turn_complete", Render_frame);
    (0, 846, "plan_implementation_popup_shows_once_when_replay_precedes_live_turn_complete", Render_frame);
    (0, 926, "plan_implementation_popup_skips_when_messages_queued", Render_frame);
    (0, 949, "plan_implementation_popup_skips_without_proposed_plan", Render_frame);
    (0, 976, "plan_implementation_popup_shows_after_proposed_plan_output", Render_frame);
    (0, 998, "plan_implementation_popup_skips_when_steer_follows_proposed_plan", Render_frame);
    (0, 1041, "plan_implementation_popup_shows_after_new_plan_follows_steer", Render_frame);
    (0, 1088, "plan_implementation_popup_skips_when_rate_limit_prompt_pending", Render_frame);
    (0, 1121, "plan_completion_restores_status_indicator_after_streaming_plan_output", Pure_semantic);
    (0, 1145, "unterminated_plan_delta_does_not_redraw_unchanged_stream_tail", Pure_semantic);
    (0, 1167, "submit_user_message_queues_while_compaction_turn_is_running", Pure_semantic);
    (0, 1264, "local_plugin_selection_survives_unparseable_links", Pure_semantic);
    (0, 1305, "oversized_plugin_link_preserves_draft_and_pauses_follow_ups", Pure_semantic);
    (0, 1354, "recalled_local_plugin_mentions_send_links_for_installed_plugins", Snapshot_golden);
    (0, 1411, "enter_submits_when_plan_stream_is_not_active", Pure_semantic);
    (0, 1432, "collab_mode_shift_tab_cycles_only_when_idle", Pure_semantic);
    (0, 1451, "mode_switch_surfaces_model_change_notification_when_effective_model_changes", Pure_semantic);
    (0, 1490, "mode_switch_surfaces_reasoning_change_notification_when_model_stays_same", Pure_semantic);
    (0, 1511, "plan_slash_command_switches_to_plan_mode", Pure_semantic);
    (0, 1529, "queued_plan_applies_to_the_next_prompt_without_steering_the_current_turn", Pure_semantic);
    (0, 1552, "rejected_queued_plan_does_not_submit_the_following_prompt", Pure_semantic);
    (0, 1583, "queued_plan_retries_literal_prompt_after_image_failure_or_cancel", Pure_semantic);
    (0, 1618, "plan_slash_command_with_args_submits_prompt_in_plan_mode", Pure_semantic);
    (0, 1644, "plan_slash_command_with_hidden_shell_paste_submits_literal_prompt", Pure_semantic);
    (0, 1655, "plan_slash_command_with_hidden_shell_paste_rejected_image_remains_literal", Pure_semantic);
    (0, 1678, "plan_slash_command_with_hidden_shell_paste_unavailable_model_remains_literal", Pure_semantic);
    (0, 1693, "plan_slash_command_with_hidden_shell_paste_queued_during_turn_submits_literal_prompt", Pure_semantic);
    (0, 1714, "plan_slash_command_with_hidden_shell_paste_queued_before_session_submits_literal_prompt", Pure_semantic);
    (0, 1731, "rejected_initial_image_does_not_submit_later_queued_prompt", Pure_semantic);
    (0, 1761, "collaboration_modes_defaults_to_code_on_startup", Pure_semantic);
    (0, 1775, "vim_mode_default_disabled_starts_composer_in_insert_mode", Pure_semantic);
    (0, 1781, "vim_mode_default_enabled_starts_composer_in_insert_mode", Pure_semantic);
    (0, 1839, "set_model_updates_active_collaboration_mask", Pure_semantic);
    (0, 1853, "set_reasoning_effort_updates_active_collaboration_mask", Pure_semantic);
    (0, 1870, "set_reasoning_effort_does_not_override_active_plan_override", Pure_semantic);
    (0, 1888, "collab_mode_applies_default_preset", Pure_semantic);
    (0, 1914, "plan_update_renders_history_cell", Pure_semantic);
    (1, 6, "external_writer_snapshot_freezes_active_command_and_mcp_rows", Snapshot_golden);
    (1, 55, "replayed_background_terminals_belong_to_the_displayed_thread", Snapshot_golden);
    (1, 110, "replayed_command_completion_preserves_tracking_without_duplicate_starts", Snapshot_golden);
    (1, 143, "replayed_completion_preserves_unrelated_running_command", Pure_semantic);
    (1, 186, "failed_exploration_keeps_overlapping_commands_active_until_all_finish", Snapshot_golden);
    (1, 225, "exploration_nonzero_exits_remain_visible_beside_successful_reads", Snapshot_golden);
    (1, 276, "exploration_reasoning_during_followup_command_stays_ordered", Snapshot_golden);
    (1, 292, "adjacent_exploration_groups_across_reasoning_live_and_replayed", Snapshot_golden);
    (1, 397, "replayed_commands_preserve_individual_output_and_failure_status", Snapshot_golden);
    (1, 496, "unified_exec_begin_restores_status_indicator_after_preamble", Pure_semantic);
    (1, 513, "unified_exec_begin_restores_working_status_snapshot", Snapshot_golden);
    (1, 537, "exec_history_cell_shows_working_then_completed", Pure_semantic);
    (1, 567, "exec_history_cell_shows_working_then_failed", Pure_semantic);
    (1, 591, "exec_end_without_begin_uses_event_command", Pure_semantic);
    (1, 638, "exec_end_without_begin_does_not_flush_unrelated_running_exploring_cell", Pure_semantic);
    (1, 679, "exec_end_without_begin_flushes_completed_unrelated_exploring_cell", Pure_semantic);
    (1, 718, "overlapping_exploring_exec_end_is_not_misclassified_as_orphan", Pure_semantic);
    (1, 750, "exec_history_shows_unified_exec_startup_commands", Pure_semantic);
    (1, 783, "exec_history_shows_unified_exec_tool_calls", Snapshot_golden);
    (1, 811, "unified_exec_unknown_end_with_active_exploring_cell_snapshot", Snapshot_golden);
    (1, 840, "unified_exec_late_exit_updates_the_original_row", Snapshot_golden);
    (1, 887, "unified_exec_interaction_after_task_complete_is_suppressed", Pure_semantic);
    (1, 904, "unified_exec_wait_after_final_agent_message_snapshot", Snapshot_golden);
    (1, 923, "unified_exec_wait_before_streamed_agent_message_snapshot", Snapshot_golden);
    (1, 947, "final_worked_for_uses_cumulative_turn_duration_snapshot", Snapshot_golden);
    (1, 993, "unified_exec_wait_status_header_updates_on_late_command_display", Pure_semantic);
    (1, 1020, "unified_exec_empty_poll_for_finished_process_does_not_show_waiting_status", Pure_semantic);
    (1, 1036, "unified_exec_waiting_multiple_empty_snapshots", Snapshot_golden);
    (1, 1085, "unified_exec_wait_status_renders_command_in_single_details_row_snapshot", Snapshot_golden);
    (1, 1105, "unified_exec_empty_then_non_empty_snapshot", Snapshot_golden);
    (1, 1123, "unified_exec_non_empty_then_empty_snapshots", Snapshot_golden);
    (1, 1152, "view_image_tool_call_adds_history_cell", Pure_semantic);
    (1, 1165, "view_image_tool_call_preserves_foreign_path", Pure_semantic);
    (1, 1180, "image_generation_begin_restores_working_status_after_single_line_preamble", Pure_semantic);
    (1, 1192, "image_generation_call_adds_history_cell", Snapshot_golden);
    (1, 1246, "exec_history_extends_previous_when_consecutive", Snapshot_golden);
    (1, 1296, "user_shell_command_renders_output_not_exploring", Snapshot_golden);
    (1, 1324, "bang_shell_enter_while_task_running_submits_run_user_shell_command", Pure_semantic);
    (1, 1377, "user_message_during_user_shell_command_is_queued_not_steered", Pure_semantic);
    (1, 1424, "disabled_slash_command_while_task_running_snapshot", Snapshot_golden);
    (1, 1448, "approval_modal_exec_snapshot", Snapshot_golden);
    (1, 1509, "approval_modal_exec_without_reason_snapshot", Snapshot_golden);
    (1, 1553, "approval_modal_exec_multiline_prefix_hides_execpolicy_option_snapshot", Snapshot_golden);
    (1, 1599, "approval_modal_patch_snapshot", Snapshot_golden);
    (1, 1641, "interrupt_preserves_unified_exec_processes", Pure_semantic);
    (1, 1672, "interrupt_preserves_unified_exec_wait_streak_snapshot", Snapshot_golden);
    (1, 1699, "turn_complete_keeps_unified_exec_processes", Pure_semantic);
    (1, 1730, "apply_patch_events_emit_history_cells", Snapshot_golden);
    (1, 1811, "apply_patch_manual_approval_adjusts_header", Pure_semantic);
    (1, 1856, "apply_patch_manual_flow_snapshot", Snapshot_golden);
    (1, 1905, "apply_patch_approval_sends_op_with_call_id", Pure_semantic);
    (1, 1950, "apply_patch_full_flow_integration_like", Pure_semantic);
    (1, 2022, "apply_patch_untrusted_shows_approval_modal", Pure_semantic);
    (1, 2075, "apply_patch_request_omits_diff_summary_from_modal", Pure_semantic);
    (2, 8, "interrupted_turn_restores_queued_messages_with_images_and_elements", Pure_semantic);
    (2, 106, "entered_review_mode_uses_request_hint", Pure_semantic);
    (2, 119, "entered_review_mode_defaults_to_current_changes_banner", Pure_semantic);
    (2, 131, "live_review_prompt_item_is_not_rendered", Render_frame);
    (2, 149, "live_app_server_review_prompt_item_is_not_rendered", Render_frame);
    (2, 203, "steer_rejection_queues_review_follow_up_before_existing_queued_messages", Pure_semantic);
    (2, 293, "esc_with_review_queued_steers_shows_warning_and_does_not_interrupt", Snapshot_golden);
    (2, 316, "live_agent_message_renders_during_review_mode", Pure_semantic);
    (2, 336, "review_restores_context_window_indicator", Pure_semantic);
    (2, 365, "failed_turn_completion_preserves_queued_review_start", Pure_semantic);
    (2, 403, "restore_thread_input_state_restores_pending_steers_without_downgrading_them", Pure_semantic);
    (2, 466, "identical_steer_receipts_only_acknowledge_the_matching_submission", Pure_semantic);
    (2, 492, "steer_enter_queues_while_plan_stream_is_active", Pure_semantic);
    (2, 519, "steer_enter_uses_pending_steers_while_turn_is_running_without_streaming", Pure_semantic);
    (2, 554, "steer_enter_uses_pending_steers_while_final_answer_stream_is_active", Pure_semantic);
    (2, 595, "failed_pending_steer_submit_does_not_add_pending_preview", Pure_semantic);
    (2, 614, "item_completed_only_pops_front_pending_steer", Pure_semantic);
    (2, 658, "item_completed_pops_pending_steer_with_local_image_and_text_elements", Pure_semantic);
    (2, 744, "steer_enter_during_final_stream_preserves_follow_up_prompts_in_order", Pure_semantic);
    (2, 829, "manual_interrupt_restores_pending_steers_to_composer", Pure_semantic);
    (2, 874, "esc_interrupt_sends_all_pending_steers_immediately_and_keeps_existing_draft", Pure_semantic);
    (2, 954, "interrupted_steer_precedes_queued_follow_ups_after_parking", Pure_semantic);
    (2, 991, "esc_with_pending_steers_overrides_agent_command_interrupt_behavior", Pure_semantic);
    (2, 1013, "manual_interrupt_restores_pending_steer_mention_bindings_to_composer", Pure_semantic);
    (2, 1057, "manual_interrupt_restores_pending_steers_before_queued_messages", Pure_semantic);
    (2, 1100, "live_interruption_during_reconnect_leaves_outage_queue_intact", Snapshot_golden);
    (2, 1140, "ctrl_c_shutdown_works_with_caps_lock", Pure_semantic);
    (2, 1149, "ctrl_c_interrupts_without_arming_quit_when_double_press_disabled", Pure_semantic);
    (2, 1167, "ctrl_c_cleared_prompt_is_recoverable_via_history", Pure_semantic);
    (2, 1200, "review_popup_custom_prompt_action_sends_event", Pure_semantic);
    (2, 1226, "review_commit_picker_shows_subjects_without_timestamps", Pure_semantic);
    (2, 1288, "custom_prompt_submit_sends_review_op", Pure_semantic);
    (2, 1313, "custom_prompt_enter_empty_does_not_send", Pure_semantic);
    (2, 1327, "interrupt_exec_marks_failed_snapshot", Snapshot_golden);
    (2, 1350, "interrupted_turn_error_message_snapshot", Snapshot_golden);
    (2, 1378, "interrupted_turn_after_goal_budget_limited_uses_budget_message_snapshot", Snapshot_golden);
    (2, 1448, "direct_budget_limited_turn_uses_budget_message_snapshot", Snapshot_golden);
    (2, 1460, "budget_limited_turn_restores_queued_input_without_submitting", Pure_semantic);
    (2, 1480, "interrupted_turn_pending_steers_message_snapshot", Snapshot_golden);
    (2, 1502, "last_steer_receipt_arrives_between_esc_and_interrupt", Snapshot_golden);
    (2, 1525, "review_custom_prompt_escape_navigates_back_then_dismisses", Pure_semantic);
    (2, 1560, "review_branch_picker_escape_navigates_back_then_dismisses", Pure_semantic);
    (2, 1594, "enter_submits_steer_while_review_is_running", Pure_semantic);
    (2, 1634, "review_queues_user_messages_snapshot", Snapshot_golden) ]

let count classification =
  List.length
    (List.filter (fun (_, _, _, c) -> c = classification) entries)

let census_pin =
  List.length entries = 163
  && List.length files = 3
  && count Pure_semantic = 106
  && count Mock_io = 0
  && count Render_frame = 14
  && count Snapshot_golden = 43
  && count Platform_blocked = 0
