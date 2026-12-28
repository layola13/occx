(* Unit-test surface, ninth expansion census (tui line,
   2026-12-26).  Main-path chunk after chatwidget
   questions + guardian + MCP startup: app_server (53) +
   usage (35) + startup_submission (13) = 101 of the
   7,407 denominator.  Lion four-way: Pure_semantic = A,
   Mock_io = B (image-prep/voice/cloud/connecting harness
   mocked, assertions pinned), Render_frame /
   Snapshot_golden = D (frame/golden format frozen,
   state/wording assertion pinned where present),
   Platform_blocked = C (windows path arm in thread
   settings, not fake-mapped on Linux).  Census alone
   does not reduce the residual; executable pins live in
   codex_unit_test_chatwidget_appserver_usage_startup_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/chatwidget/tests/app_server.rs";
    "src/chatwidget/tests/usage.rs";
    "src/chatwidget/tests/startup_submission_tests.rs" ]

let entries =
  [
    (0, 91, "session_header_uses_catalog_display_name_without_changing_model", Pure_semantic);
    (0, 125, "permission_status_follows_the_displayed_thread", Pure_semantic);
    (0, 173, "session_and_settings_sync_server_provider_id", Pure_semantic);
    (0, 350, "safety_buffering_offers_one_retry_with_app_wording", Pure_semantic);
    (0, 435, "safety_buffering_retry_confirmation_can_keep_waiting", Pure_semantic);
    (0, 461, "safety_buffering_retry_confirmation_closes_when_turn_completes", Pure_semantic);
    (0, 489, "safety_buffering_retry_does_not_enable_daybreak", Pure_semantic);
    (0, 526, "safety_buffering_does_not_offer_retry_in_side_conversation", Pure_semantic);
    (0, 545, "safety_buffering_retry_confirmation_closes_when_response_starts", Pure_semantic);
    (0, 588, "safety_buffering_without_retry_shows_short_app_message", Pure_semantic);
    (0, 628, "safety_buffering_ignores_hidden_stale_and_historical_updates", Pure_semantic);
    (0, 681, "tool_suggestion_install_url_is_validated_before_opening", Pure_semantic);
    (0, 754, "invalid_url_elicitation_is_declined", Pure_semantic);
    (0, 792, "statusline_workspace_follows_sole_executor_and_legacy_settings", Pure_semantic);
    (0, 820, "statusline_and_title_abbreviate_only_the_local_workspace", Pure_semantic);
    (0, 860, "thread_settings_updated_updates_visible_state_without_transcript", Platform_blocked);
    (0, 960, "thread_settings_updated_during_replay_restores_effort_without_animating", Pure_semantic);
    (0, 1007, "thread_settings_updated_preserves_default_settings_for_plan_mode", Pure_semantic);
    (0, 1043, "collab_spawn_end_shows_requested_model_and_effort", Pure_semantic);
    (0, 1113, "live_app_server_user_message_item_completed_does_not_duplicate_rendered_prompt", Pure_semantic);
    (0, 1152, "live_app_server_user_message_omits_unsupported_media", Pure_semantic);
    (0, 1192, "live_app_server_turn_completed_clears_working_status_after_answer_item", Pure_semantic);
    (0, 1284, "live_app_server_turn_started_sets_feedback_turn_id", Pure_semantic);
    (0, 1328, "live_app_server_warning_notification_renders_message", Pure_semantic);
    (0, 1382, "live_app_server_guardian_warning_notification_renders_message", Pure_semantic);
    (0, 1403, "live_app_server_strict_review_required_notification_renders_message", Pure_semantic);
    (0, 1436, "config_warning_during_turn_retains_transcript_details", Pure_semantic);
    (0, 1459, "sqlite_recovery_warning_shows_backup_and_metadata_limitations", Pure_semantic);
    (0, 1481, "startup_config_warning_is_not_repeated_by_thread", Pure_semantic);
    (0, 1553, "live_app_server_file_change_item_started_preserves_changes", Pure_semantic);
    (0, 1601, "live_app_server_command_execution_strips_shell_wrapper", Pure_semantic);
    (0, 1677, "live_app_server_command_output_delta_transcript_snapshot", Snapshot_golden);
    (0, 1728, "live_app_server_sub_agent_activity_renders_once", Pure_semantic);
    (0, 1766, "live_app_server_collab_wait_items_render_history", Pure_semantic);
    (0, 1856, "live_app_server_collab_spawn_completed_renders_requested_model_and_effort", Pure_semantic);
    (0, 1922, "live_app_server_failed_turn_does_not_duplicate_error_history", Pure_semantic);
    (0, 1991, "live_app_server_failed_turn_consolidates_streamed_answer", Pure_semantic);
    (0, 2027, "live_app_server_turn_completion_repairs_dropped_message_deltas", Pure_semantic);
    (0, 2099, "live_app_server_interleaved_flush_repairs_mismatched_completion", Pure_semantic);
    (0, 2147, "live_app_server_stream_recovery_restores_previous_status_header", Pure_semantic);
    (0, 2272, "live_app_server_errors_render_upstream_message", Pure_semantic);
    (0, 2305, "live_app_server_server_overloaded_error_renders_error", Pure_semantic);
    (0, 2367, "live_app_server_cyber_policy_error_renders_dedicated_notice", Pure_semantic);
    (0, 2415, "app_server_safety_access_errors_render_dedicated_notice", Pure_semantic);
    (0, 2458, "live_app_server_model_verification_renders_warning", Pure_semantic);
    (0, 2480, "live_app_server_invalid_thread_name_update_is_ignored", Pure_semantic);
    (0, 2501, "live_app_server_manual_thread_name_updates_status_surfaces", Pure_semantic);
    (0, 2536, "live_app_server_automatic_thread_name_update_is_silent", Pure_semantic);
    (0, 2571, "live_app_server_manual_thread_name_is_visible_before_notification", Pure_semantic);
    (0, 2596, "thread_name_suggestion_requires_matching_thread_and_request", Pure_semantic);
    (0, 2627, "live_app_server_thread_closed_requests_immediate_exit", Pure_semantic);
    (0, 2641, "permission_discovery_invalidates_on_thread_settings_and_uses_updated_cwd", Pure_semantic);
    (0, 2665, "sqlite_log_write_warning_is_visible_in_warnings", Pure_semantic);
    (1, 17, "usage_menu_opens_analytics", Pure_semantic);
    (1, 34, "hidden_member_usage_keeps_resets_and_quota_available", Mock_io);
    (1, 125, "reset_credit_options_use_generic_copy_when_backend_copy_is_missing", Pure_semantic);
    (1, 144, "usage_command_opens_menu_when_reset_is_available_snapshot", Snapshot_golden);
    (1, 169, "usage_command_disables_reset_after_cached_zero_snapshot", Snapshot_golden);
    (1, 196, "usage_menu_refresh_enables_newly_available_reset", Pure_semantic);
    (1, 225, "usage_menu_refresh_failure_preserves_disabled_known_zero", Pure_semantic);
    (1, 254, "account_update_invalidates_usage_menu_refresh_when_visible_state_is_unchanged", Pure_semantic);
    (1, 287, "usage_command_can_check_reset_availability_before_startup_refresh_finishes_snapshot", Snapshot_golden);
    (1, 304, "usage_command_can_check_reset_availability_for_workspace_accounts", Pure_semantic);
    (1, 317, "usage_menu_rate_limit_reset_entry_opens_reset_flow", Pure_semantic);
    (1, 335, "rate_limit_reset_popup_states_snapshot", Snapshot_golden);
    (1, 446, "rate_limit_reset_picker_wraps_expiry_details_snapshot", Snapshot_golden);
    (1, 470, "rate_limit_reset_confirmation_uses_backend_copy_snapshot", Snapshot_golden);
    (1, 530, "rate_limit_reset_confirmation_no_and_escape_return_to_picker", Pure_semantic);
    (1, 559, "reset_picker_allows_only_one_pending_confirmation", Pure_semantic);
    (1, 590, "rate_limit_reset_picker_starts_with_soonest_expiries_and_keeps_all_rows_reachable", Pure_semantic);
    (1, 639, "rate_limit_reset_confirmation_can_use_reset", Pure_semantic);
    (1, 688, "rate_limit_reset_retry_reuses_idempotency_key", Pure_semantic);
    (1, 719, "no_credit_outcome_disables_reset_entry_in_usage_menu", Pure_semantic);
    (1, 767, "rate_limit_reset_redemption_cannot_be_dismissed_while_in_flight", Pure_semantic);
    (1, 794, "rate_limit_reset_redemption_allows_ctrl_c_to_quit_while_in_flight", Pure_semantic);
    (1, 805, "already_redeemed_is_an_idempotent_success", Pure_semantic);
    (1, 827, "failed_post_consume_refresh_does_not_keep_stale_reset_count", Pure_semantic);
    (1, 858, "account_change_invalidates_pending_reset_requests", Pure_semantic);
    (1, 877, "clearing_pending_reset_hint_preserves_in_flight_redemption", Pure_semantic);
    (1, 900, "rate_limit_reset_load_result_updates_popup_beneath_overlay", Pure_semantic);
    (1, 920, "rate_limit_reset_success_updates_popup_beneath_overlay", Pure_semantic);
    (1, 949, "account_change_dismisses_reset_popup_beneath_overlay", Pure_semantic);
    (1, 1003, "startup_check_shows_available_reset_hint_snapshot", Snapshot_golden);
    (1, 1023, "startup_reset_hint_waits_for_active_output_snapshot", Snapshot_golden);
    (1, 1055, "opening_rate_limit_reset_flow_invalidates_in_flight_startup_hint", Pure_semantic);
    (1, 1071, "starting_rate_limit_reset_redemption_clears_deferred_startup_hint", Pure_semantic);
    (1, 1088, "startup_check_omits_reset_hint_when_none_are_available", Pure_semantic);
    (1, 1102, "startup_check_shows_reset_hint_for_workspace_account_with_credit", Pure_semantic);
    (2, 7, "host_switch_snapshot_preserves_buffered_typing", Snapshot_golden);
    (2, 23, "initial_prompt_recall_precedes_cross_session_history", Pure_semantic);
    (2, 108, "initial_prompt_image_preparation_preserves_recall_metadata", Mock_io);
    (2, 207, "initial_prompt_queued_before_session_is_recalled_once_after_dispatch", Pure_semantic);
    (2, 234, "rejected_initial_prompt_is_not_recorded_in_recall_history", Pure_semantic);
    (2, 255, "startup_submission_waits_for_session_and_sends_exactly_once", Pure_semantic);
    (2, 291, "startup_submission_escape_restores_editing_without_submitting", Pure_semantic);
    (2, 324, "startup_submission_waits_for_protected_view_and_preserves_paste_provenance", Pure_semantic);
    (2, 370, "startup_submission_edit_or_disconnect_cancels_without_losing_draft", Pure_semantic);
    (2, 411, "startup_submission_does_not_confirm_merged_destination_text", Pure_semantic);
    (2, 428, "voice_shortcut_cancels_startup_submission_before_app_dispatch", Mock_io);
    (2, 459, "connecting_task_steers_once_after_admission", Mock_io);
    (2, 480, "cloud_pending_submission_waits_for_destination_and_protected_input_once", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 101
  && count Pure_semantic = 85
  && count Mock_io = 5
  && count Render_frame = 0
  && count Snapshot_golden = 10
  && count Platform_blocked = 1
