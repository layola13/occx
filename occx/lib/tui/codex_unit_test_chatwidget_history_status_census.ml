(* Unit-test surface, twelfth expansion census (tui line,
   2026-12-27).  Main-path chunk after chatwidget composer
   submission + side: history_replay 37 +
   status_surface_previews 23 + thread_usage 21 +
   status_command 20 = 101 of the 7,407 denominator.
   Lion four-way: Pure_semantic = A, Mock_io = B
   (hostname / billing-refresh / remote-auth harness
   mocked, assertions pinned), Snapshot_golden = D
   (frame/golden format frozen, state/wording assertion
   pinned where present), Platform_blocked = C (none in
   this chunk; no windows/macOS cfg arm, the D:\\ path
   arm is a plain string).  Census alone does not reduce
   the residual; executable pins live in
   codex_unit_test_chatwidget_history_status_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/chatwidget/tests/history_replay.rs";
    "src/chatwidget/tests/status_surface_previews.rs";
    "src/chatwidget/thread_usage_tests.rs";
    "src/chatwidget/tests/status_command_tests.rs" ]

let entries =
  [
    ("history_replay.rs", 15, "resumed_initial_messages_render_history", Pure_semantic);
    ("history_replay.rs", 133, "replayed_failed_turns_preserve_overload_warnings_between_retries", Pure_semantic);
    ("history_replay.rs", 184, "restored_conversation_ultra_remains_selected_after_switching_to_plan", Pure_semantic);
    ("history_replay.rs", 226, "replayed_user_messages_seed_composer_history", Pure_semantic);
    ("history_replay.rs", 316, "replayed_review_prompt_does_not_seed_composer_history", Pure_semantic);
    ("history_replay.rs", 340, "replayed_delegated_tool_output_is_attributed_without_seeding_composer_history", Pure_semantic);
    ("history_replay.rs", 419, "replayed_explicit_prompts_render_without_thread_attribution_or_composer_history", Pure_semantic);
    ("history_replay.rs", 525, "replayed_nested_review_prompts_do_not_render_or_seed_composer_history", Pure_semantic);
    ("history_replay.rs", 613, "replayed_user_message_preserves_text_elements_and_local_images", Pure_semantic);
    ("history_replay.rs", 695, "replayed_user_message_preserves_remote_image_urls", Pure_semantic);
    ("history_replay.rs", 772, "session_configured_syncs_widget_config_permissions_and_cwd", Pure_semantic);
    ("history_replay.rs", 876, "session_configured_preserves_profile_workspace_roots", Pure_semantic);
    ("history_replay.rs", 938, "session_configured_external_sandbox_keeps_external_runtime_policy", Pure_semantic);
    ("history_replay.rs", 982, "replayed_user_message_with_only_remote_images_renders_history_cell", Pure_semantic);
    ("history_replay.rs", 1047, "replayed_user_message_with_only_local_images_renders_history_cell", Pure_semantic);
    ("history_replay.rs", 1110, "forked_thread_history_line_includes_name_and_id_snapshot", Snapshot_golden);
    ("history_replay.rs", 1140, "forked_thread_history_line_without_name_shows_id_once_snapshot", Snapshot_golden);
    ("history_replay.rs", 1169, "prompt_edit_stops_streaming_without_submitting_queued_input", Pure_semantic);
    ("history_replay.rs", 1233, "prompt_edit_thread_history_line_snapshot", Snapshot_golden);
    ("history_replay.rs", 1255, "app_server_forked_thread_history_line_uses_app_server_title_snapshot", Snapshot_golden);
    ("history_replay.rs", 1295, "app_server_forked_thread_history_line_without_app_server_name_ignores_local_snapshot", Snapshot_golden);
    ("history_replay.rs", 1337, "thread_snapshot_replay_preserves_agent_message_during_review_mode", Snapshot_golden);
    ("history_replay.rs", 1356, "replayed_retryable_app_server_error_keeps_turn_running", Pure_semantic);
    ("history_replay.rs", 1405, "replayed_thread_closed_notification_does_not_exit_tui", Pure_semantic);
    ("history_replay.rs", 1419, "replayed_reasoning_item_preserves_summary_parts_and_hides_raw_reasoning_when_disabled", Pure_semantic);
    ("history_replay.rs", 1475, "replayed_reasoning_item_shows_raw_reasoning_when_enabled", Pure_semantic);
    ("history_replay.rs", 1527, "replayed_mcp_tool_call_stays_active_until_completion", Pure_semantic);
    ("history_replay.rs", 1571, "failed_repl_mcp_tool_call_preserves_status_and_result", Pure_semantic);
    ("history_replay.rs", 1635, "deferred_mcp_lifecycle_events_keep_fifo_after_stream_finishes", Pure_semantic);
    ("history_replay.rs", 1702, "live_reasoning_summary_is_not_rendered_twice_when_item_completes", Pure_semantic);
    ("history_replay.rs", 1764, "live_reasoning_summary_drops_empty_parts_without_losing_content", Pure_semantic);
    ("history_replay.rs", 1845, "thread_snapshot_replayed_turn_started_marks_task_running", Snapshot_golden);
    ("history_replay.rs", 1883, "cloud_final_answer_replay_keeps_working_until_turn_completion", Pure_semantic);
    ("history_replay.rs", 1935, "replayed_in_progress_turn_marks_task_running", Pure_semantic);
    ("history_replay.rs", 2022, "replayed_stream_error_does_not_set_retry_status_or_status_indicator", Pure_semantic);
    ("history_replay.rs", 2044, "thread_snapshot_replayed_stream_recovery_restores_previous_status_header", Snapshot_golden);
    ("history_replay.rs", 2069, "stream_recovery_restores_previous_status_header", Pure_semantic);
    ("status_surface_previews.rs", 7, "thread_color_preview_matches_footer", Pure_semantic);
    ("status_surface_previews.rs", 118, "status_surface_hostname_preview_uses_current_machine_hostname", Mock_io);
    ("status_surface_previews.rs", 128, "status_surface_preview_lines_live_only_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 154, "status_line_setup_popup_live_only_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 173, "status_line_setup_popup_cloud_shows_only_builtin_settings", Pure_semantic);
    ("status_surface_previews.rs", 184, "status_surface_preview_lines_hardcoded_only_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 207, "thread_title_falls_back_to_thread_id_when_unnamed", Pure_semantic);
    ("status_surface_previews.rs", 223, "status_line_setup_popup_hardcoded_only_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 240, "status_line_setup_popup_workspace_headline_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 252, "status_surface_preview_lines_mixed_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 275, "status_surface_preview_lines_rate_limits_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 292, "status_surface_preview_lines_thread_usage_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 340, "status_surface_thread_usage_previews_omit_unavailable_usd_estimates", Pure_semantic);
    ("status_surface_previews.rs", 395, "status_surface_preview_omits_unavailable_rate_limit_items", Pure_semantic);
    ("status_surface_previews.rs", 439, "status_line_setup_popup_rate_limits_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 454, "status_line_setup_popup_mixed_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 475, "terminal_title_setup_popup_live_only_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 495, "terminal_title_setup_popup_hardcoded_only_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 510, "terminal_title_setup_popup_mixed_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 530, "terminal_title_setup_popup_rate_limits_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 545, "terminal_title_setup_popup_thread_usage_snapshot", Snapshot_golden);
    ("status_surface_previews.rs", 559, "missing_project_root_uses_different_status_and_title_preview_sources", Pure_semantic);
    ("status_surface_previews.rs", 581, "terminal_title_preview_uses_title_truncation_for_live_values", Pure_semantic);
    ("thread_usage_tests.rs", 60, "replacement_widget_rejects_a_previous_widgets_read_for_the_same_thread", Mock_io);
    ("thread_usage_tests.rs", 73, "billing_prefers_a_known_quota_plan_in_either_reply_order", Pure_semantic);
    ("thread_usage_tests.rs", 107, "pending_status_card_uses_the_corrected_plan_for_its_usage_reply", Pure_semantic);
    ("thread_usage_tests.rs", 164, "rolling_quota_cannot_restore_an_obsolete_billing_plan", Pure_semantic);
    ("thread_usage_tests.rs", 194, "estimated_cost_formats_dollars_and_sub_cent_values", Pure_semantic);
    ("thread_usage_tests.rs", 219, "temporary_thread_usage_failures_have_bounded_retries", Pure_semantic);
    ("thread_usage_tests.rs", 251, "status_report_survives_exhausted_billing_retries", Pure_semantic);
    ("thread_usage_tests.rs", 296, "status_report_updates_again_after_billing_settles", Pure_semantic);
    ("thread_usage_tests.rs", 351, "replayed_turn_completions_do_not_start_live_billing_refreshes", Pure_semantic);
    ("thread_usage_tests.rs", 418, "replayed_errors_do_not_start_live_billing_refreshes", Pure_semantic);
    ("thread_usage_tests.rs", 470, "transient_zero_cost_preserves_fresh_credits_and_breakdowns", Pure_semantic);
    ("thread_usage_tests.rs", 538, "transient_zero_credits_preserves_credits_only_estimates", Pure_semantic);
    ("thread_usage_tests.rs", 589, "cost_settlement_waits_for_new_or_missing_usd_estimates", Pure_semantic);
    ("thread_usage_tests.rs", 670, "credits_only_settlement_completes_without_usd_estimates", Pure_semantic);
    ("thread_usage_tests.rs", 706, "combined_billing_surfaces_wait_for_credits_and_cost", Pure_semantic);
    ("thread_usage_tests.rs", 763, "billing_surfaces_render_for_every_supported_enterprise_plan", Pure_semantic);
    ("thread_usage_tests.rs", 836, "early_draw_rearms_thread_usage_retry_after_immediate_redraw", Mock_io);
    ("thread_usage_tests.rs", 874, "unchanged_thread_usage_has_bounded_settlement_refreshes", Pure_semantic);
    ("thread_usage_tests.rs", 936, "early_draw_rearms_thread_usage_settlement_after_immediate_redraw", Mock_io);
    ("thread_usage_tests.rs", 999, "thread_usage_settlement_requires_request_started_after_turn_completion", Pure_semantic);
    ("thread_usage_tests.rs", 1093, "deselecting_billing_surfaces_cancels_polling_and_preserves_status_cache", Pure_semantic);
    ("status_command_tests.rs", 12, "status_command_renders_immediately_and_refreshes_rate_limits_for_chatgpt_auth", Pure_semantic);
    ("status_command_tests.rs", 31, "status_command_refresh_updates_cached_limits_for_future_status_outputs", Pure_semantic);
    ("status_command_tests.rs", 88, "status_command_renders_immediately_without_rate_limit_refresh", Pure_semantic);
    ("status_command_tests.rs", 109, "status_command_uses_catalog_default_reasoning_when_config_empty", Pure_semantic);
    ("status_command_tests.rs", 123, "status_command_renders_native_and_foreign_instruction_sources", Pure_semantic);
    ("status_command_tests.rs", 156, "status_command_overlapping_refreshes_finish_only_the_matching_report", Pure_semantic);
    ("status_command_tests.rs", 189, "account_update_rejects_stale_status_rate_limit_snapshots", Snapshot_golden);
    ("status_command_tests.rs", 210, "reopened_status_gets_pending_thread_usage_without_status_line", Pure_semantic);
    ("status_command_tests.rs", 296, "status_command_omits_thread_usage_for_unsupported_plans", Pure_semantic);
    ("status_command_tests.rs", 323, "status_command_stays_visible_and_updates_after_thread_usage_retry", Pure_semantic);
    ("status_command_tests.rs", 367, "status_command_renders_credits_and_breakdowns_without_usd_estimate", Pure_semantic);
    ("status_command_tests.rs", 428, "status_command_drops_stale_usd_when_updated_usage_has_only_credits", Pure_semantic);
    ("status_command_tests.rs", 482, "status_command_requests_thread_usage_for_remote_connection_metadata", Mock_io);
    ("status_command_tests.rs", 504, "status_command_requests_thread_usage_with_backend_only_authentication", Mock_io);
    ("status_command_tests.rs", 521, "account_change_dismisses_status_during_usage_refresh", Pure_semantic);
    ("status_command_tests.rs", 558, "thread_change_dismisses_status_during_usage_refresh", Pure_semantic);
    ("status_command_tests.rs", 591, "status_modal_selects_and_copies_fields_through_an_active_turn", Pure_semantic);
    ("status_command_tests.rs", 704, "status_modal_fits_the_tallest_tab_and_scrolls_only_in_a_short_pane", Pure_semantic);
    ("status_command_tests.rs", 753, "status_modal_yields_shortcuts_to_custom_tab_keys", Pure_semantic);
    ("status_command_tests.rs", 795, "quota_selection_follows_its_bucket_and_window_when_the_report_changes", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 101
  && count Pure_semantic = 71
  && count Mock_io = 6
  && count Render_frame = 0
  && count Snapshot_golden = 24
  && count Platform_blocked = 0
