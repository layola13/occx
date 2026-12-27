(* Unit-test surface, tui support round 3 line A census
   (2026-12-27, config line supporting tui).  Chatwidget
   turn/session main-path chunk: the contiguous
   status_and_layout.rs segment from
   streaming_final_answer_keeps_task_running_state
   (line 2829) through
   reasoning_delta_restores_recreated_status_indicator_header
   (line 6058) = 87 of the 7,407 denominator.  The
   already-claimed composer_submission / approval /
   app_server / session_model_selection / startup /
   side clusters were checked by name against every
   codex_unit_test_*census*.ml and the verdicts registry
   and avoided; none of these 87 names was previously
   mapped, so gross = net new 87.  Lion four-way:
   Pure_semantic = A (29), Mock_io = B (32: backend
   thread-usage refresh channel, workspace-headline
   request ownership, hostname probe, draw channel;
   assertions pinned), Snapshot_golden = D (26: frame/
   golden format frozen, state/wording pinned),
   Platform_blocked = C (0; no windows/macOS cfg arm
   in this segment).  Dual caliber, never mixed:
   A+B = 61 semantic pins versus D = 26 frozen
   snapshot entries.  Census alone does not reduce
   the residual; executable pins live in
   codex_unit_test_chatwidget_turn_session_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files = [ "src/chatwidget/tests/status_and_layout.rs" ]

let entries =
  [
    ("status_and_layout.rs", 2829, "streaming_final_answer_keeps_task_running_state", Snapshot_golden);
    ("status_and_layout.rs", 2865, "single_line_answer_keeps_working_until_turn_completion_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 2918, "ctrl_c_interrupt_pauses_active_goal_turn", Pure_semantic);
    ("status_and_layout.rs", 2929, "program_status_stays_working_when_input_acknowledges_an_active_goal", Pure_semantic);
    ("status_and_layout.rs", 2960, "esc_interrupt_pauses_active_goal_turn", Snapshot_golden);
    ("status_and_layout.rs", 2982, "request_user_input_interrupt_pauses_active_goal_turn", Mock_io);
    ("status_and_layout.rs", 3050, "unphased_stream_keeps_activity_visible_until_turn_completion", Snapshot_golden);
    ("status_and_layout.rs", 3116, "stop_hook_retry_restores_working_after_final_answer", Snapshot_golden);
    ("status_and_layout.rs", 3154, "final_answer_completion_restores_status_indicator_for_pending_steer", Pure_semantic);
    ("status_and_layout.rs", 3238, "commentary_keeps_working_through_next_command", Mock_io);
    ("status_and_layout.rs", 3313, "long_answer_keeps_working_until_turn_completion", Pure_semantic);
    ("status_and_layout.rs", 3340, "final_answer_phase_after_queue_drain_keeps_working", Pure_semantic);
    ("status_and_layout.rs", 3357, "ui_snapshots_small_heights_idle", Snapshot_golden);
    ("status_and_layout.rs", 3373, "ui_small_heights_hide_running_state", Pure_semantic);
    ("status_and_layout.rs", 3482, "added_history_uses_pet_adjusted_terminal_width", Snapshot_golden);
    ("status_and_layout.rs", 3762, "status_widget_and_approval_modal_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 3852, "status_widget_active_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 3872, "stream_error_updates_status_indicator", Pure_semantic);
    ("status_and_layout.rs", 3893, "stream_error_restores_hidden_status_indicator", Pure_semantic);
    ("status_and_layout.rs", 3914, "warning_event_adds_warning_history_cell", Pure_semantic);
    ("status_and_layout.rs", 3928, "unsupported_code_mode_warning_renders_as_warning_history_cell", Snapshot_golden);
    ("status_and_layout.rs", 3944, "repeated_model_metadata_warning_is_hidden_for_same_slug", Pure_semantic);
    ("status_and_layout.rs", 3961, "repeated_generic_warning_is_not_hidden", Pure_semantic);
    ("status_and_layout.rs", 3972, "status_line_invalid_items_warn_once", Pure_semantic);
    ("status_and_layout.rs", 4000, "status_line_hostname_renders_current_machine_hostname", Mock_io);
    ("status_and_layout.rs", 4015, "status_line_context_used_renders_labeled_percent", Pure_semantic);
    ("status_and_layout.rs", 4030, "status_line_context_remaining_renders_labeled_percent", Pure_semantic);
    ("status_and_layout.rs", 4048, "status_line_legacy_context_usage_renders_context_used_percent", Pure_semantic);
    ("status_and_layout.rs", 4063, "status_line_estimated_thread_cost_fetches_and_renders_backend_estimate", Mock_io);
    ("status_and_layout.rs", 4100, "status_line_thread_credits_fetches_and_renders_fractional_credits", Mock_io);
    ("status_and_layout.rs", 4137, "status_line_thread_credits_and_cost_share_one_backend_request", Mock_io);
    ("status_and_layout.rs", 4174, "status_line_thread_credits_remain_visible_when_usd_is_unavailable", Mock_io);
    ("status_and_layout.rs", 4210, "terminal_title_thread_usage_fetches_and_renders_without_status_line", Mock_io);
    ("status_and_layout.rs", 4254, "terminal_title_thread_credits_remain_visible_when_usd_is_unavailable", Mock_io);
    ("status_and_layout.rs", 4291, "terminal_title_and_status_line_share_one_thread_usage_request", Mock_io);
    ("status_and_layout.rs", 4326, "status_line_estimated_thread_cost_avoids_unsupported_plan_requests", Mock_io);
    ("status_and_layout.rs", 4346, "status_line_estimated_thread_cost_stops_after_backend_disables_feature", Mock_io);
    ("status_and_layout.rs", 4371, "status_line_estimated_thread_cost_preserves_cached_amount_during_settlement", Mock_io);
    ("status_and_layout.rs", 4420, "completed_turn_refreshes_estimated_thread_cost", Mock_io);
    ("status_and_layout.rs", 4473, "completed_turn_refreshes_credits_only_terminal_title", Mock_io);
    ("status_and_layout.rs", 4527, "interrupted_turn_refreshes_estimated_thread_usage", Mock_io);
    ("status_and_layout.rs", 4569, "failed_turn_refreshes_estimated_thread_usage", Mock_io);
    ("status_and_layout.rs", 4614, "status_line_estimated_thread_cost_rejects_stale_thread_completions", Mock_io);
    ("status_and_layout.rs", 4662, "status_line_estimated_thread_cost_footer_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 4707, "status_line_workspace_headline_renders_cached_value", Mock_io);
    ("status_and_layout.rs", 4731, "status_line_workspace_headline_omits_when_unavailable", Mock_io);
    ("status_and_layout.rs", 4749, "workspace_headline_update_applies_feature_disabled_result", Mock_io);
    ("status_and_layout.rs", 4766, "workspace_headline_update_applies_available_headline", Mock_io);
    ("status_and_layout.rs", 4789, "account_update_clears_workspace_headline_state", Mock_io);
    ("status_and_layout.rs", 4814, "workspace_headline_fetch_allows_backend_auth_without_chatgpt_account", Mock_io);
    ("status_and_layout.rs", 4831, "replacement_widget_rejects_the_previous_widgets_workspace_headline", Mock_io);
    ("status_and_layout.rs", 4850, "account_update_discards_stale_workspace_headline_results", Mock_io);
    ("status_and_layout.rs", 4919, "status_line_branch_state_resets_when_git_branch_disabled", Pure_semantic);
    ("status_and_layout.rs", 4934, "status_line_branch_refreshes_after_turn_complete", Pure_semantic);
    ("status_and_layout.rs", 4947, "status_line_branch_refreshes_after_interrupt", Pure_semantic);
    ("status_and_layout.rs", 4998, "interrupted_turn_clears_visible_running_hook", Snapshot_golden);
    ("status_and_layout.rs", 5025, "completed_turn_clears_visible_running_hook", Snapshot_golden);
    ("status_and_layout.rs", 5052, "status_line_processing_tier_updates_with_selection", Snapshot_golden);
    ("status_and_layout.rs", 5086, "status_line_fast_mode_updates_on_model_change", Pure_semantic);
    ("status_and_layout.rs", 5107, "status_line_fast_mode_footer_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 5134, "status_line_model_with_reasoning_includes_fast_for_fast_capable_models", Pure_semantic);
    ("status_and_layout.rs", 5163, "terminal_title_model_updates_on_model_change_without_manual_refresh", Snapshot_golden);
    ("status_and_layout.rs", 5179, "status_line_and_terminal_title_reasoning_render_only_effort", Pure_semantic);
    ("status_and_layout.rs", 5194, "status_line_reasoning_updates_on_mode_switch_without_manual_refresh", Pure_semantic);
    ("status_and_layout.rs", 5210, "status_line_model_with_reasoning_updates_on_mode_switch_without_manual_refresh", Pure_semantic);
    ("status_and_layout.rs", 5232, "status_line_model_with_reasoning_plan_mode_footer_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 5259, "renamed_thread_footer_title_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 5297, "status_line_model_with_reasoning_speed_footer_snapshots", Snapshot_golden);
    ("status_and_layout.rs", 5371, "status_line_model_with_reasoning_context_remaining_footer_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 5405, "status_line_goal_active_token_budget_footer_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 5442, "status_line_goal_complete_elapsed_footer_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 5481, "session_configured_clears_goal_status_footer", Pure_semantic);
    ("status_and_layout.rs", 5542, "thread_goal_update_for_other_thread_is_ignored", Pure_semantic);
    ("status_and_layout.rs", 5571, "goal_status_indicator_formats_statuses_and_budgets", Pure_semantic);
    ("status_and_layout.rs", 5639, "goal_status_indicator_line_formats_goal_text", Pure_semantic);
    ("status_and_layout.rs", 5705, "runtime_metrics_websocket_timing_logs_and_final_separator_sums_totals", Mock_io);
    ("status_and_layout.rs", 5751, "multiple_agent_messages_in_single_turn_emit_multiple_headers", Pure_semantic);
    ("status_and_layout.rs", 5790, "final_reasoning_then_message_without_deltas_are_rendered", Snapshot_golden);
    ("status_and_layout.rs", 5815, "deltas_then_same_final_message_are_rendered_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 5849, "unterminated_prose_is_visible_before_completion", Snapshot_golden);
    ("status_and_layout.rs", 5908, "unterminated_agent_delta_does_not_redraw_unchanged_stream_tail", Mock_io);
    ("status_and_layout.rs", 5926, "newline_agent_delta_redraws_stream_tail_after_noop_catch_up", Mock_io);
    ("status_and_layout.rs", 5951, "newline_plan_delta_redraws_stream_tail_after_noop_catch_up", Mock_io);
    ("status_and_layout.rs", 5980, "regular_commit_tick_clears_orphaned_plan_stream_tail", Pure_semantic);
    ("status_and_layout.rs", 5998, "reasoning_delta_redraws_when_latest_usable_line_changes", Mock_io);
    ("status_and_layout.rs", 6031, "reasoning_delta_does_not_double_schedule_visible_status_redraw", Mock_io);
    ("status_and_layout.rs", 6058, "reasoning_delta_restores_recreated_status_indicator_header", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 87
  && count Pure_semantic = 29
  && count Mock_io = 32
  && count Render_frame = 0
  && count Snapshot_golden = 26
  && count Platform_blocked = 0
