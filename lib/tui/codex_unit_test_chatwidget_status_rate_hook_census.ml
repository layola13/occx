(* Unit-test surface, tui support round 4 line C census
   (2026-12-27).  Chatwidget adjacent unclaimed segments
   of status_and_layout.rs: lines 17-2759 plus hook
   segment 6098-6704 = 85 of 7,407, avoiding the claimed
   turn/session segment 2829-6058 and the claimed
   composer_submission / approval / app_server / session
   / startup / side clusters.  Checked by name against
   every prior codex_unit_test_*census*.ml and the
   verdicts registry: none was mapped before, gross =
   net new 85.  Lion four-way below; dual caliber A+B
   versus D snapshot entries, never mixed; snapshot
   format frozen, state/wording pinned, no auto-accept.
   Census alone does not reduce the residual; pins live
   in codex_unit_test_chatwidget_status_rate_hook_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files = [ "src/chatwidget/tests/status_and_layout.rs" ]

let entries =
  [
    ("status_and_layout.rs", 17, "finalized_voice_transcript_renders_beside_the_streamed_cell", Snapshot_golden);
    ("status_and_layout.rs", 62, "token_count_none_resets_context_indicator", Pure_semantic);
    ("status_and_layout.rs", 79, "resumed_session_hides_unknown_token_usage_until_an_update_arrives", Snapshot_golden);
    ("status_and_layout.rs", 125, "app_server_cyber_policy_error_renders_dedicated_notice", Mock_io);
    ("status_and_layout.rs", 144, "daybreak_refusal_offers_enable_for_the_next_turn", Snapshot_golden);
    ("status_and_layout.rs", 438, "app_server_model_verification_renders_warning", Mock_io);
    ("status_and_layout.rs", 456, "context_indicator_shows_used_tokens_when_window_unknown", Pure_semantic);
    ("status_and_layout.rs", 507, "token_usage_update_uses_runtime_context_window", Pure_semantic);
    ("status_and_layout.rs", 544, "status_line_git_summary_items_render_values", Pure_semantic);
    ("status_and_layout.rs", 568, "raw_output_status_line_value_only_shows_when_enabled", Pure_semantic);
    ("status_and_layout.rs", 585, "status_line_branch_changes_render_no_changes", Pure_semantic);
    ("status_and_layout.rs", 602, "stale_status_line_git_summary_update_is_ignored", Mock_io);
    ("status_and_layout.rs", 674, "raw_output_mode_can_change_without_inserting_notice", Pure_semantic);
    ("status_and_layout.rs", 697, "flush_answer_stream_keeps_default_reflow_for_plain_text_tail", Mock_io);
    ("status_and_layout.rs", 745, "flush_answer_stream_requests_scrollback_reflow_for_tables", Mock_io);
    ("status_and_layout.rs", 816, "completed_plan_table_tail_skips_provisional_history_insert", Mock_io);
    ("status_and_layout.rs", 904, "managed_pets_requirement_prevents_loading_a_saved_pet", Mock_io);
    ("status_and_layout.rs", 928, "configured_pet_load_is_deferred_until_after_construction", Mock_io);
    ("status_and_layout.rs", 947, "rate_limit_source_requires_account_auth_or_an_attached_gateway", Mock_io);
    ("status_and_layout.rs", 996, "rate_limit_warnings_emit_thresholds", Pure_semantic);
    ("status_and_layout.rs", 1021, "rate_limit_usage_warnings_early_threshold_is_scoped_and_deduplicated", Snapshot_golden);
    ("status_and_layout.rs", 1067, "test_rate_limit_warnings_monthly", Pure_semantic);
    ("status_and_layout.rs", 1088, "rate_limit_duration_labels_only_render_supported_windows", Pure_semantic);
    ("status_and_layout.rs", 1098, "test_rate_limit_warnings_use_generic_fallback_labels", Pure_semantic);
    ("status_and_layout.rs", 1117, "test_rate_limit_warnings_use_secondary_fallback_for_unsupported_window", Pure_semantic);
    ("status_and_layout.rs", 1135, "status_line_uses_secondary_fallback_for_unsupported_window", Pure_semantic);
    ("status_and_layout.rs", 1162, "status_line_legacy_limit_items_prefer_matching_windows", Pure_semantic);
    ("status_and_layout.rs", 1197, "status_line_shows_secondary_non_weekly_when_primary_is_weekly", Pure_semantic);
    ("status_and_layout.rs", 1232, "status_line_five_hour_item_omits_weekly_only_limit", Pure_semantic);
    ("status_and_layout.rs", 1263, "status_line_single_monthly_primary_omits_weekly_limit_item", Pure_semantic);
    ("status_and_layout.rs", 1294, "status_line_secondary_only_non_weekly_limit_omits_primary_limit_item", Pure_semantic);
    ("status_and_layout.rs", 1325, "rate_limit_snapshot_keeps_prior_credits_when_missing_from_headers", Pure_semantic);
    ("status_and_layout.rs", 1390, "rolling_rate_limit_snapshot_preserves_prior_individual_limit", Pure_semantic);
    ("status_and_layout.rs", 1424, "rate_limit_snapshot_updates_and_retains_plan_type", Pure_semantic);
    ("status_and_layout.rs", 1499, "rate_limit_snapshots_keep_separate_entries_per_limit_id", Pure_semantic);
    ("status_and_layout.rs", 1577, "rate_limit_switch_prompt_skips_when_on_lower_cost_model", Pure_semantic);
    ("status_and_layout.rs", 1590, "hidden_usage_limit_warnings_skip_history_footer_and_model_switch", Pure_semantic);
    ("status_and_layout.rs", 1605, "hidden_usage_limit_warnings_keep_tracking_monthly_usage", Snapshot_golden);
    ("status_and_layout.rs", 1627, "provider_monthly_spend_warns_once_per_threshold_and_refreshes_the_notice", Snapshot_golden);
    ("status_and_layout.rs", 1736, "custom_provider_warns_from_turn_without_rate_limit_switch_prompt", Snapshot_golden);
    ("status_and_layout.rs", 1784, "rate_limit_switch_prompt_skips_non_codex_limit", Pure_semantic);
    ("status_and_layout.rs", 1812, "rate_limit_usage_warnings_follow_workspace_credit_flags", Pure_semantic);
    ("status_and_layout.rs", 1891, "rate_limit_usage_warnings_show_when_authoritative_snapshot_clears_credits", Pure_semantic);
    ("status_and_layout.rs", 1916, "rate_limit_switch_prompt_clears_pending_when_workspace_credits_become_usable", Pure_semantic);
    ("status_and_layout.rs", 1941, "rate_limit_switch_prompt_clears_when_account_usage_recovers", Mock_io);
    ("status_and_layout.rs", 1976, "rate_limit_recovery_prompt_can_be_dismissed_manually", Mock_io);
    ("status_and_layout.rs", 1989, "rate_limit_switch_prompt_dismisses_shown_when_workspace_credits_become_usable", Pure_semantic);
    ("status_and_layout.rs", 2027, "rate_limit_usage_warnings_preserve_workspace_limit_for_sparse_snapshots", Pure_semantic);
    ("status_and_layout.rs", 2060, "rate_limit_usage_warnings_keep_workspace_limit_after_rolling_credits", Pure_semantic);
    ("status_and_layout.rs", 2132, "rate_limit_usage_warnings_keep_explicit_rolling_workspace_limit", Pure_semantic);
    ("status_and_layout.rs", 2170, "rate_limit_usage_warnings_keep_newly_reached_workspace_limit", Pure_semantic);
    ("status_and_layout.rs", 2218, "rate_limit_usage_warnings_preserve_and_clear_spend_control_state", Pure_semantic);
    ("status_and_layout.rs", 2282, "rolling_credits_preserve_depleted_workspace_error_routing", Pure_semantic);
    ("status_and_layout.rs", 2322, "rate_limit_usage_warnings_clear_workspace_limit_from_authoritative_snapshot", Pure_semantic);
    ("status_and_layout.rs", 2357, "rate_limit_switch_prompt_shows_once_per_session", Pure_semantic);
    ("status_and_layout.rs", 2380, "account_update_clears_derived_usage_limit_state_and_prompt", Mock_io);
    ("status_and_layout.rs", 2416, "rate_limit_switch_prompt_respects_hidden_notice", Pure_semantic);
    ("status_and_layout.rs", 2430, "rate_limit_switch_prompt_defers_until_task_complete", Pure_semantic);
    ("status_and_layout.rs", 2450, "rate_limit_switch_prompt_popup_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 2462, "workspace_member_credits_depleted_prompts_and_sends_credits", Snapshot_golden);
    ("status_and_layout.rs", 2481, "workspace_member_usage_limit_prompts_and_sends_usage_limit", Snapshot_golden);
    ("status_and_layout.rs", 2501, "sparse_rate_limit_snapshot_preserves_member_limit_type_for_error_prompt", Mock_io);
    ("status_and_layout.rs", 2528, "usage_limit_error_remaps_stale_member_credits_state_to_usage_limit_prompt", Mock_io);
    ("status_and_layout.rs", 2550, "workspace_owner_limit_states_do_not_prompt_for_owner_nudge", Mock_io);
    ("status_and_layout.rs", 2578, "workspace_owner_limit_states_render_state_specific_messages", Snapshot_golden);
    ("status_and_layout.rs", 2615, "gateway_spend_limit_keeps_guidance_despite_stale_workspace_state", Snapshot_golden);
    ("status_and_layout.rs", 2643, "academic_researchers_usage_limit_renders_admin_guidance", Snapshot_golden);
    ("status_and_layout.rs", 2666, "missing_rate_limit_reached_type_does_not_prompt_or_refresh", Mock_io);
    ("status_and_layout.rs", 2680, "workspace_owner_nudge_default_no_dismisses_without_sending", Mock_io);
    ("status_and_layout.rs", 2696, "workspace_owner_nudge_reappears_after_dismissing_no", Mock_io);
    ("status_and_layout.rs", 2721, "workspace_owner_credits_nudge_completion_renders_feedback", Snapshot_golden);
    ("status_and_layout.rs", 2759, "workspace_owner_usage_limit_nudge_completion_renders_feedback", Snapshot_golden);
    ("status_and_layout.rs", 6098, "user_prompt_submit_app_server_hook_notifications_render_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 6174, "hook_events_render_consistently", Snapshot_golden);
    ("status_and_layout.rs", 6202, "quiet_hook_cleanup_starts_when_the_hook_is_revealed", Mock_io);
    ("status_and_layout.rs", 6242, "blocked_and_failed_hooks_render_feedback_and_errors", Snapshot_golden);
    ("status_and_layout.rs", 6305, "completed_hook_with_output_flushes_immediately", Snapshot_golden);
    ("status_and_layout.rs", 6344, "completed_hook_output_precedes_following_assistant_message", Snapshot_golden);
    ("status_and_layout.rs", 6398, "completed_same_id_hook_output_survives_restart", Snapshot_golden);
    ("status_and_layout.rs", 6448, "running_hooks_fit_around_background_activity_and_finish_without_history_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 6515, "session_end_hook_has_standalone_activity_row", Snapshot_golden);
    ("status_and_layout.rs", 6553, "overlapping_hook_live_cell_tracks_parallel_quiet_hooks", Snapshot_golden);
    ("status_and_layout.rs", 6627, "running_hook_does_not_displace_active_exec_cell", Snapshot_golden);
    ("status_and_layout.rs", 6674, "running_hook_never_adds_active_transcript_lines", Mock_io);
    ("status_and_layout.rs", 6704, "context_only_hook_completed_before_reveal_stays_out_of_history", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 39
  && count Mock_io = 21
  && count Render_frame = 0
  && count Snapshot_golden = 25
  && count Platform_blocked = 0
