(* Unit-test surface, tui support round 9 line C census
   (2026-12-27).  Chatwidget status/usage/permission/
   goal/model/activity remaining cluster on the round-8
   integrated base (registered 5,945, residual 1,462 of
   7,407): multi_agents 7 + model_migration 6 + model
   catalog 6 + permission_discovery 2 + footer_hint 3 +
   oss_selection 5 + update_action 3 + local_chatgpt_auth
   5 + recap 8 + provider_selection 3 + reasoning_defaults
   2 + analytics account/connection/consumer 6 + dot live
   3 + stream_animation 2 + warning_notice 2 + tui_mode
   picker 3 + user_verification_requests 5 + analytics 14
   = 85 gross, all net new, checked name by name against
   COVERAGE.md, DIFFERENTIAL_SCAN_VERDICTS.md, every prior
   codex_unit_test_*census*.ml, checks modules and the
   verdicts registry (update_prompt 7 excluded: already
   unit-pinned; prompt_snapshot is a distinct occurrence
   from the bottom_pane one).  Lion four-way:
   Pure_semantic = A, Mock_io = B (server/fs/channel/
   clock harness mocked, assertions pinned),
   Snapshot_golden = D (format frozen, state/wording
   pinned, never auto-accepted), Platform_blocked = C
   (none; windows/macOS arms are data branches, the
   Linux arm runs, nothing skip-counted).  Census alone
   does not reduce the residual; executable pins live in
   codex_unit_test_chatwidget_status_usage_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/multi_agents.rs";
    "src/model_migration.rs";
    "src/app_server_session/models_tests.rs";
    "src/permission_discovery_tests.rs";
    "src/footer_hint_tests.rs";
    "src/oss_selection_tests.rs";
    "src/oss_selection.rs";
    "src/update_action.rs";
    "src/local_chatgpt_auth.rs";
    "src/recap/recap_tests.rs";
    "src/app_server_session/provider_selection_tests.rs";
    "src/app_server_session/reasoning_defaults_tests.rs";
    "src/analytics/account_plan_tests.rs";
    "src/analytics/connection_tests.rs";
    "src/analytics/consumer_refresh_tests.rs";
    "src/dot/live_tests.rs";
    "src/app/tests/stream_animation_tests.rs";
    "src/app/warning_notice_tests.rs";
    "src/app/tui_mode_picker_tests.rs";
    "src/app/user_verification_requests_tests.rs";
    "src/analytics_tests.rs";
  ]

let entries =
  [
    (0, 719, "interacted_sub_agent_activity_does_not_change_liveness", Pure_semantic);
    (0, 733, "completed_sub_agent_activity_stops_running_liveness", Pure_semantic);
    (0, 755, "collab_events_snapshot", Snapshot_golden);
    (0, 939, "agent_shortcut_matches_option_arrow_word_motion_fallbacks_only_when_allowed", Pure_semantic);
    (0, 968, "agent_shortcut_matches_option_arrows_only", Pure_semantic);
    (0, 988, "title_styles_nickname_and_role", Snapshot_golden);
    (0, 1026, "collab_resume_interrupted_snapshot", Snapshot_golden);
    (1, 426, "prompt_snapshot", Snapshot_golden);
    (1, 460, "prompt_snapshot_gpt5_family", Snapshot_golden);
    (1, 487, "escape_key_accepts_prompt", Pure_semantic);
    (1, 516, "selecting_use_existing_model_rejects_upgrade", Pure_semantic);
    (1, 548, "markdown_prompt_keeps_long_url_tail_visible_when_narrow", Snapshot_golden);
    (1, 578, "migration_choice_and_hints_stay_visible_in_a_short_viewport", Snapshot_golden);
    (2, 15, "model_catalog_prefetch_and_refresh_use_server_discovery", Mock_io);
    (2, 190, "refresh_deadline_preserves_the_best_available_catalog", Mock_io);
    (2, 246, "later_pages_supply_hidden_model_programs_for_the_requested_provider", Mock_io);
    (2, 331, "background_discovery_never_falls_back_to_the_default_provider", Mock_io);
    (2, 375, "only_hosts_with_scoped_discovery_can_verify_a_custom_provider", Pure_semantic);
    (2, 459, "account_update_invalidates_all_providers_including_request_views", Mock_io);
    (3, 11, "discovery_preserves_config_scope_and_bounds_server_requests", Mock_io);
    (3, 187, "cloud_discovery_reports_server_selected_permissions_without_sending_requests", Mock_io);
    (4, 6, "wraps_whole_hints_using_display_width", Pure_semantic);
    (4, 20, "retains_oversized_hints_and_an_empty_row", Pure_semantic);
    (4, 42, "inactive_hints_keep_controls_and_measure_only_visible_items", Pure_semantic);
    (5, 9, "provider_picker_snapshots", Snapshot_golden);
    (5, 55, "navigation_wraps_without_confirming", Pure_semantic);
    (5, 71, "shortcuts_select_the_provider_even_when_unavailable", Pure_semantic);
    (6, 399, "ctrl_h_l_move_provider_selection", Pure_semantic);
    (6, 410, "localhost_probe_succeeds_with_invalid_inherited_ca_bundle", Mock_io);
    (7, 94, "maps_install_context_to_update_action", Pure_semantic);
    (7, 166, "standalone_windows_update_command_reruns_latest_installer", Pure_semantic);
    (7, 183, "standalone_unix_update_fails_when_installer_download_fails", Mock_io);
    (8, 133, "loads_local_chatgpt_auth_from_managed_auth", Mock_io);
    (8, 150, "rejects_missing_local_auth", Mock_io);
    (8, 164, "rejects_api_key_auth", Mock_io);
    (8, 194, "prefers_managed_auth_over_external_ephemeral_tokens", Mock_io);
    (8, 217, "preserves_usage_based_plan_type_wire_name", Mock_io);
    (9, 28, "invitation_navigates_with_arrows_and_accepts_with_enter", Snapshot_golden);
    (9, 55, "usage_menu_keeps_the_recap_available_after_watching", Snapshot_golden);
    (9, 96, "counts_local_prompts_but_skips_side_chats_and_other_accounts", Mock_io);
    (9, 225, "player_prompts", Snapshot_golden);
    (9, 297, "marine_details", Snapshot_golden);
    (9, 321, "farewell_blossom", Snapshot_golden);
    (9, 344, "optional_scenes_and_cues_follow_activity", Snapshot_golden);
    (9, 398, "work_captions_agree_with_their_counts", Pure_semantic);
    (10, 9, "starts_and_forks_use_server_provider_unless_explicitly_selected", Mock_io);
    (10, 117, "selected_profile_provider_is_explicit", Mock_io);
    (10, 148, "required_provider_overrides_oss_history_selection", Mock_io);
    (11, 17, "reasoning_defaults_reach_responses", Mock_io);
    (11, 211, "reasoning_summary_default_preserves_websocket_prewarm", Mock_io);
    (12, 15, "refresh_uses_server_plan_and_routes_with_unchanged_credentials", Mock_io);
    (12, 61, "failed_plan_discovery_can_retry_without_using_token_plan", Mock_io);
    (13, 123, "connected_reports_share_an_account_and_recover_profile_errors", Mock_io);
    (13, 216, "account_lookup_failure_recovers_on_refresh_with_the_server_plan", Mock_io);
    (14, 9, "consumer_chats_keep_missing_rows_and_only_offer_known_metrics", Mock_io);
    (14, 109, "consumer_chats_show_all_rows_and_collapse_details_before_closing", Mock_io);
    (15, 9, "dot_websocket_reconnect_resumes_the_saved_checkpoint", Mock_io);
    (15, 67, "dot_activity_uses_the_servers_active_signal", Pure_semantic);
    (15, 81, "dot_activity_keeps_the_latest_state_for_each_pending_subscription", Pure_semantic);
    (16, 9, "stream_animation_preserves_pacing_and_discards_stopped_ticks", Mock_io);
    (16, 57, "inline_streamed_table_stays_visible_until_history_is_painted", Mock_io);
    (17, 23, "warning_notice_keeps_details_in_transcript_and_preserves_draft", Mock_io);
    (17, 111, "elevated_launch_warning_appears_in_warning_center", Snapshot_golden);
    (18, 13, "tui_mode_picker_requires_confirmation_and_explains_restart", Mock_io);
    (18, 52, "tui_mode_picker_saves_selected_config_without_changing_the_live_mode", Mock_io);
    (18, 92, "tui_mode_picker_failed_save_preserves_the_preference", Mock_io);
    (19, 41, "user_verification_cancellation_invalidates_the_inflight_result", Mock_io);
    (19, 95, "discarded_thread_cancels_only_its_verification_attempts", Mock_io);
    (19, 141, "user_verification_reconnect_cannot_accept_a_previous_connections_proof", Mock_io);
    (19, 171, "user_verification_server_resolution_invalidates_the_inflight_result", Mock_io);
    (19, 199, "user_verification_proof_is_sent_to_the_server", Mock_io);
    (20, 48, "analytics_exact_fit_content_has_no_scroll_hint", Pure_semantic);
    (20, 65, "analytics_narrow_charts_and_small_terminals_keep_valid_cursors", Pure_semantic);
    (20, 88, "analytics_credits_grouping_preserves_selected_day_and_total", Pure_semantic);
    (20, 128, "analytics_loading_errors_and_empty_reports_stay_independent", Snapshot_golden);
    (20, 169, "analytics_preserves_full_denominators_and_signed_small_credits", Snapshot_golden);
    (20, 216, "analytics_credit_display_retains_integer_precision", Pure_semantic);
    (20, 267, "analytics_dates_distinguish_zero_missing_and_exact_details", Snapshot_golden);
    (20, 325, "analytics_model_labels_and_tool_remainders_are_unambiguous", Pure_semantic);
    (20, 345, "analytics_maximized_refunds_leave_room_for_both_bands", Snapshot_golden);
    (20, 367, "analytics_day_navigation_keeps_geometry_and_legend", Pure_semantic);
    (20, 419, "analytics_series_rank_by_range_and_keep_calendar_ticks_stable", Snapshot_golden);
    (20, 499, "analytics_usage_ranks_its_own_models_after_turns_load", Pure_semantic);
    (20, 562, "analytics_empty_turns_keep_geometry_and_disable_details", Pure_semantic);
    (20, 617, "analytics_details_reflow_and_keep_focus", Pure_semantic);
  ]

let count c =
  List.length (List.filter (fun (_, _, _, k) -> k = c) entries)

let census_pin =
  List.length entries = 85
  && List.length files = 21
  && count Pure_semantic = 27
  && count Mock_io = 38
  && count Snapshot_golden = 20
  && count Platform_blocked = 0

