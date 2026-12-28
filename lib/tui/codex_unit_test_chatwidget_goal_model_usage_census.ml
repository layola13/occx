(* Unit-test surface census, chatwidget goal/model/
   permission/usage cluster (tui support round C,
   2026-12-27): goal_menu 10 + goal_status 8 +
   goal_validation 6 + model_picker 10 +
   session_model_selection 8 + reasoning_shortcuts 6 +
   model_display_name 3 + luna_reserve_usage 4 +
   permission_shortcuts 4 + permission_picker 2 +
   rate_limit_recovery 2 + usage_notice 12 +
   backend_banners 12 = 87 of 7,407.  Lion four-way:
   Pure_semantic = A, Mock_io = B (channel/key/
   catalog harness), Snapshot_golden = D (golden
   format frozen, state/wording pinned),
   Platform_blocked = C (none; windows arms inside
   permission tests are data branches, the Linux
   arm runs, nothing skip-counted).  Census alone
   does not reduce the residual; executable pins
   live in
   codex_unit_test_chatwidget_goal_model_usage_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/chatwidget/tests/goal_menu.rs";
    "src/chatwidget/goal_status.rs";
    "src/chatwidget/tests/goal_validation.rs";
    "src/chatwidget/tests/model_picker_tests.rs";
    "src/chatwidget/tests/session_model_selection_tests.rs";
    "src/chatwidget/reasoning_shortcuts.rs";
    "src/chatwidget/tests/model_display_name_tests.rs";
    "src/chatwidget/tests/luna_reserve_usage_tests.rs";
    "src/chatwidget/tests/permission_shortcuts_tests.rs";
    "src/chatwidget/tests/permission_picker_tests.rs";
    "src/chatwidget/tests/rate_limit_recovery_tests.rs";
    "src/chatwidget/usage_notice_tests.rs";
    "src/chatwidget/tests/backend_banners_tests.rs" ]

let entries =
  [ (0, 3, "goal_menu_active_snapshot", Snapshot_golden);
    (0, 17, "goal_menu_paused_snapshot", Snapshot_golden);
    (0, 31, "goal_menu_budget_limited_snapshot", Snapshot_golden);
    (0, 45, "resume_paused_goal_prompt_snapshot", Snapshot_golden);
    (0, 61, "goal_edit_prompt_snapshot", Snapshot_golden);
    (0, 81, "goal_edit_prompt_submits_preserved_status_and_budget", Mock_io);
    (0, 120, "goal_edit_prompt_preserves_resumable_stopped_statuses", Mock_io);
    (0, 156, "goal_edit_prompt_resets_terminal_status_to_active", Mock_io);
    (0, 194, "resume_paused_goal_prompt_default_resumes_goal", Mock_io);
    (0, 215, "resume_paused_goal_prompt_can_leave_goal_paused", Mock_io);
    (1, 118, "active_goal_usage_prefers_token_budget", Pure_semantic);
    (1, 130, "active_goal_usage_reports_time_without_budget", Pure_semantic);
    (1, 141, "stopped_goal_budget_usage_reports_budgeted_tokens", Pure_semantic);
    (1, 149, "stopped_goal_budget_usage_omits_unbudgeted_usage", Pure_semantic);
    (1, 157, "completed_goal_usage_reports_tokens_when_budgeted", Pure_semantic);
    (1, 169, "completed_goal_usage_reports_time_without_token_budget", Pure_semantic);
    (1, 180, "active_goal_status_includes_current_turn_elapsed_time", Pure_semantic);
    (1, 196, "active_goal_status_does_not_count_idle_time_before_turn_start", Pure_semantic);
    (2, 51, "goal_slash_command_accepts_objective_at_limit", Mock_io);
    (2, 77, "goal_slash_command_accepts_multiline_objective_after_blank_first_line", Mock_io);
    (2, 102, "goal_slash_command_emits_oversized_objective", Mock_io);
    (2, 116, "goal_slash_command_preserves_large_pasted_objective", Mock_io);
    (2, 138, "queued_goal_slash_command_emits_oversized_objective_and_stops_queue", Mock_io);
    (2, 158, "goal_slash_command_emits_only_inserted_paste_text_element", Mock_io);
    (3, 10, "model_picker_explains_an_older_local_server_catalog", Snapshot_golden);
    (3, 63, "model_picker_compact_hint_and_actions_follow_configured_bindings", Mock_io);
    (3, 79, "model_picker_opens_after_discovery_populates_an_empty_catalog", Snapshot_golden);
    (3, 102, "model_picker_keeps_choices_session_only_until_the_new_source_is_verified", Snapshot_golden);
    (3, 141, "daybreak_refresh_releases_queued_input_only_after_the_current_lookup_finishes", Mock_io);
    (3, 162, "model_picker_restores_provider_models_and_ignores_late_replies", Mock_io);
    (3, 209, "first_remote_thread_checks_the_catalog_provider_not_the_local_default", Mock_io);
    (3, 236, "switching_threads_restarts_a_pending_refresh_for_the_same_provider", Mock_io);
    (3, 256, "legacy_remote_picker_keeps_the_server_catalog_unscoped", Snapshot_golden);
    (3, 276, "initial_session_catalog_refresh_restores_reasoning_shortcuts", Mock_io);
    (4, 5, "existing_thread_picker_saves_only_a_model_switch", Snapshot_golden);
    (4, 23, "session_model_selection_accepts_final_choices_without_saving", Mock_io);
    (4, 28, "enter_on_an_alternate_provider_only_changes_the_session", Snapshot_golden);
    (4, 119, "session_model_selection_notifies_the_original_task_after_each_final_astra_choice", Mock_io);
    (4, 169, "model_settings_only_command_accepts_the_current_hidden_model", Mock_io);
    (4, 196, "model_speed_completion_and_submission_follow_the_target_model", Snapshot_golden);
    (4, 236, "session_model_selection_hides_conflicting_shortcut", Mock_io);
    (4, 257, "unconfirmed_provider_switch_blocks_cached_choices_in_old_and_new_chats", Snapshot_golden);
    (5, 199, "next_reasoning_effort_raises_from_default_anchor", Pure_semantic);
    (5, 218, "next_reasoning_effort_lowers_from_default_anchor", Pure_semantic);
    (5, 236, "next_reasoning_effort_does_not_infer_position_for_unsupported_current", Pure_semantic);
    (5, 257, "next_reasoning_effort_uses_advertised_order_for_custom_levels", Pure_semantic);
    (5, 286, "next_reasoning_effort_clamps_at_bounds", Pure_semantic);
    (5, 312, "next_reasoning_effort_single_option_is_noop", Pure_semantic);
    (6, 6, "model_command_popup_tracks_current_display_name", Snapshot_golden);
    (6, 25, "custom_model_display_name_in_pickers_preserves_selection_slug", Snapshot_golden);
    (6, 76, "custom_model_display_name_in_status_line_and_fallback", Snapshot_golden);
    (7, 29, "luna_reserve_selector_supports_arrows_enter_shortcuts_and_escape_without_losing_draft", Snapshot_golden);
    (7, 108, "luna_reserve_status_tracks_the_active_model", Snapshot_golden);
    (7, 140, "luna_reserve_usage_survives_banner_dismissal_and_typing_during_a_turn", Snapshot_golden);
    (7, 216, "luna_reserve_prompt_preserves_the_composer_palette_on_exit", Snapshot_golden);
    (8, 7, "permission_shortcuts_reject_ambiguous_control_bindings", Mock_io);
    (8, 56, "permission_shortcuts_cycle_builtin_modes", Mock_io);
    (8, 164, "permission_shortcuts_respect_managed_mode_requirements", Snapshot_golden);
    (8, 200, "permission_shortcuts_load_once_and_reuse_the_picker_catalog", Mock_io);
    (9, 6, "clipped_full_access_confirmation_discloses_hidden_warning_text", Snapshot_golden);
    (9, 63, "permission_picker_retry_and_confirmation_follow_configured_bindings", Mock_io);
    (10, 4, "rate_limit_recovery_holds_submissions_until_model_change", Mock_io);
    (10, 44, "rate_limit_recovery_preserves_settings_hold_and_clears_on_account_change", Mock_io);
    (11, 32, "notice_details_fit_without_truncating_the_warning", Snapshot_golden);
    (11, 76, "notice_shows_only_valid_future_reset_times", Pure_semantic);
    (11, 104, "notice_emphasis_tracks_utilization_without_claiming_a_hard_stop", Pure_semantic);
    (11, 136, "notice_uses_existing_plan_and_window_thresholds", Pure_semantic);
    (11, 160, "most_constrained_window_wins_with_primary_tie_break", Pure_semantic);
    (11, 185, "sparse_updates_preserve_metadata_until_confirmed_recovery", Pure_semantic);
    (11, 227, "authoritative_reads_replace_windows_and_metadata", Pure_semantic);
    (11, 253, "usable_credits_suppress_notices_and_survive_sparse_updates", Pure_semantic);
    (11, 284, "notice_redraws_when_only_limit_blockers_change", Mock_io);
    (11, 319, "overlapping_reads_keep_older_success_when_newer_read_fails", Mock_io);
    (11, 383, "rolling_updates_invalidate_only_reads_already_started", Mock_io);
    (11, 410, "notice_follows_threads_and_clears_on_account_change", Mock_io);
    (12, 28, "backend_banner_presentation_and_cta_do_not_imply_recovery", Snapshot_golden);
    (12, 104, "backend_banner_zero_actions_preserve_guidance_and_composer_input", Snapshot_golden);
    (12, 141, "backend_banner_dismissal_tracks_occurrence_not_copy_or_model", Mock_io);
    (12, 164, "backend_banner_occurrence_uses_explicit_or_legacy_source_model", Mock_io);
    (12, 188, "backend_banner_turn_on_another_model_preserves_hidden_occurrence", Mock_io);
    (12, 207, "backend_banner_restores_only_programmatically_displaced_switch_prompt", Mock_io);
    (12, 233, "owner_notification_completion_cannot_cross_account_change", Snapshot_golden);
    (12, 261, "backend_banner_new_turn_dismisses_only_shown_dismissible_content", Mock_io);
    (12, 291, "backend_banner_invalid_content_and_absence_restore_fallback", Mock_io);
    (12, 321, "backend_banner_fallback_candidates_and_notice_follow_selected_model", Mock_io);
    (12, 372, "backend_banner_sparse_updates_preserve_visible_and_dismissed_occurrences", Mock_io);
    (12, 395, "backend_banner_changed_remedy_keeps_fallback_until_applicable_replacement", Mock_io) ]


let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 87
  && count Pure_semantic = 21
  && count Mock_io = 40
  && count Render_frame = 0
  && count Snapshot_golden = 26
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
