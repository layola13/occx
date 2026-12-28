(* Unit-test surface, tui support round 9 line F
   (2026-12-27).  Resume-picker sources/archive/preview,
   MCP startup/login, session resume, agents navigation,
   keymap gate and first-screen animation remainder on
   the round-8 integrated base (registered 5,945,
   residual 1,462 of 7,407): 92 gross, checked name by
   name against every prior census, COVERAGE.md and the
   verdicts registry (keymap/onboarding/agents_overview
   proper were already fully census-registered; this
   line takes their unregistered remainder surfaces).
   Lion four-way: Pure_semantic = A, Mock_io = B
   (worker channels / app-server / tempdir / clock
   mocked, assertions pinned), Snapshot_golden = D
   (frame/golden format frozen, state/wording pinned,
   never auto-accepted), Platform_blocked = C (5
   cfg(all(test, windows)) startup-handoff arms + 1
   ignored PTY-child arm, frozen and skip-counted, not
   fake-cleared).  Census alone does not reduce the
   residual; executable pins live in
   codex_unit_test_resume_startup_agents_remainder_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let entries =
  [
    ("src/resume_picker/sources_tests.rs", 81, "directory_filters_only_query_the_backend_that_owns_the_directory", Snapshot_golden);
    ("src/resume_picker/sources_tests.rs", 176, "mixed_sources_keep_indexed_and_recovery_modes_separate", Mock_io);
    ("src/resume_picker/sources_tests.rs", 269, "sources_stream_rows_and_route_actions_to_each_source", Mock_io);
    ("src/resume_picker/sources_tests.rs", 435, "late_source_failure_clears_pending_cursor", Mock_io);
    ("src/resume_picker/sources_tests.rs", 481, "late_source_failure_finishes_catalog_progress", Mock_io);
    ("src/resume_picker/sources_tests.rs", 536, "single_source_initial_failure_preserves_fallback_error", Mock_io);
    ("src/resume_picker/sources_tests.rs", 593, "reset_rejects_old_replies_and_missing_sources_never_fall_back", Mock_io);
    ("src/resume_picker/sources_tests.rs", 640, "reset_does_not_restore_a_disconnected_source", Mock_io);
    ("src/resume_picker/sources_tests.rs", 692, "detached_picker_cleanup_drains_accepted_mutations", Mock_io);
    ("src/resume_picker/sources_tests.rs", 731, "partial_failure_keeps_healthy_rows_visible", Snapshot_golden);
    ("src/resume_picker/sources_tests.rs", 793, "queued_partial_page_from_previous_listing_is_ignored", Mock_io);
    ("src/resume_picker/catalog_tests.rs", 37, "sources_progress_independently_and_retry_their_own_cursor", Mock_io);
    ("src/resume_picker/catalog_tests.rs", 80, "reset_rejects_old_completions_without_finishing_new_requests", Mock_io);
    ("src/resume_picker/catalog_tests.rs", 101, "picker_selections_retain_each_rows_source", Pure_semantic);
    ("src/resume_picker/page_loading_tests.rs", 7, "directory_scope_changes_only_affect_the_next_listing_cycle", Pure_semantic);
    ("src/resume_picker/archive_tests.rs", 68, "archive_shortcut_archives_selected_session_once", Mock_io);
    ("src/resume_picker/archive_tests.rs", 118, "archive_request_rejects_current_session", Mock_io);
    ("src/resume_picker/archive_tests.rs", 137, "archive_failure_preserves_session_and_reports_server_error", Mock_io);
    ("src/resume_picker/archive_tests.rs", 172, "archive_shortcut_preserves_configured_list_binding", Pure_semantic);
    ("src/resume_picker/archive_tests.rs", 183, "archive_footer_shows_shortcut_for_resume_sessions", Snapshot_golden);
    ("src/resume_picker/archive_tests.rs", 199, "archived_status_preserves_directory_filter_and_hides_archive_shortcut", Snapshot_golden);
    ("src/resume_picker/archive_tests.rs", 264, "archived_session_restore_resumes_after_completion", Mock_io);
    ("src/resume_picker/archive_tests.rs", 314, "archived_session_restore_failure_preserves_session_and_allows_retry", Mock_io);
    ("src/resume_picker/archive_tests.rs", 338, "archive_cloud_preserves_same_id_current_local_row_and_transcript", Mock_io);
    ("src/resume_picker_transcript_preview_tests.rs", 72, "legacy_transcript_preview_scans_tail_across_compaction", Mock_io);
    ("src/resume_picker_transcript_preview_tests.rs", 123, "legacy_transcript_preview_falls_back_when_rollback_is_in_the_tail", Mock_io);
    ("src/resume_picker_transcript_preview_tests.rs", 150, "legacy_transcript_preview_stops_before_rollback_outside_the_tail", Mock_io);
    ("src/resume_picker_transcript_preview_tests.rs", 188, "legacy_transcript_preview_falls_back_for_oversized_visible_record", Mock_io);
    ("src/resume_picker_transcript_preview_tests.rs", 209, "legacy_transcript_preview_falls_back_for_oversized_hidden_record", Mock_io);
    ("src/resume_picker_transcript_preview_tests.rs", 245, "legacy_transcript_preview_falls_back_when_scan_budget_is_exhausted", Mock_io);
    ("src/resume_picker_transcript_preview_tests.rs", 278, "transcript_preview_reverse_scan_stops_before_older_items", Mock_io);
    ("src/resume_picker_transcript_preview_tests.rs", 450, "transcript_preview_preserves_legacy_and_paginated_output", Snapshot_golden);
    ("src/resume_picker_transcript_preview_tests.rs", 473, "paginated_transcript_preview_pages_past_old_item_budget", Mock_io);
    ("src/app/tests/mcp_startup.rs", 20, "remote_mcp_startup_settles_when_attaching_mid_round", Mock_io);
    ("src/app/tests/mcp_startup.rs", 121, "remote_mcp_startup_reports_terminal_only_failures_and_cancellations", Snapshot_golden);
    ("src/app/tests/mcp_startup.rs", 225, "subagent_mcp_startup_settles_while_cached_servers_remain_deferred", Snapshot_golden);
    ("src/app/tests/mcp_startup.rs", 303, "resumed_subagent_mcp_startup_settles_while_cached_servers_remain_deferred", Mock_io);
    ("src/app/tests/mcp_startup.rs", 333, "side_conversations_settle_despite_unreported_locally_configured_servers", Mock_io);
    ("src/app/tests/mcp_startup.rs", 366, "app_scoped_mcp_startup_notifications_do_not_render_in_active_thread", Mock_io);
    ("src/app/tests/mcp_login_tests.rs", 8, "overlapping_mcp_login_preserves_first_start", Mock_io);
    ("src/app/tests/mcp_login_tests.rs", 63, "mcp_login_retry_suppresses_old_completion_and_late_browser_open", Mock_io);
    ("src/app/tests/mcp_login_tests.rs", 199, "mcp_login_results_survive_thread_switch_and_session_refresh", Mock_io);
    ("src/app/tests/mcp_login_tests.rs", 249, "rejected_mcp_login_retry_preserves_previous_result", Mock_io);
    ("src/app/tests/mcp_login_tests.rs", 327, "resolved_sign_in_ignores_stale_back_and_late_reply", Mock_io);
    ("src/tui_startup_tests.rs", 23, "startup_preserves_typeahead_and_discards_buffered_action_key_after_first_draw", Pure_semantic);
    ("src/tui_startup_tests.rs", 199, "startup_typeahead_pty_child", Platform_blocked);
    ("src/session_resume.rs", 148, "configured_resume_cwd_skips_prompt", Pure_semantic);
    ("src/session_resume.rs", 182, "matching_resume_cwd_skips_prompt_without_configured_mode", Pure_semantic);
    ("src/session_resume.rs", 210, "configured_session_cwd_rejects_missing_metadata", Pure_semantic);
    ("src/resume_permissions_tests.rs", 8, "only_direct_launch_choices_override_saved_permissions", Pure_semantic);
    ("src/app/tests/reasoning_resume_tests.rs", 9, "resumed_reasoning_without_start_accepts_deltas_and_completion", Snapshot_golden);
    ("src/app/tests/reasoning_resume_tests.rs", 119, "resumed_trailing_reasoning_is_kept_when_no_more_reasoning_arrives", Snapshot_golden);
    ("src/empty_state_animation_tests.rs", 8, "first_screen_stage_ignores_notices_and_hides_instead_of_shrinking", Pure_semantic);
    ("src/empty_state_animation_tests.rs", 66, "first_screen_single_click_replays_the_visible_blossom", Snapshot_golden);
    ("src/empty_state_animation_tests.rs", 211, "loop_closes_and_light_themes_preserve_coverage", Snapshot_golden);
    ("src/empty_state_animation_tests.rs", 249, "background_only_keeps_logo_visible_and_composer_shaded", Snapshot_golden);
    ("src/empty_state_animation_tests.rs", 274, "faded_presentation_settles_without_redraws_then_resumes", Snapshot_golden);
    ("src/empty_state_animation_tests.rs", 356, "skipped_frames_preserve_spin_until_visible_time_resumes", Pure_semantic);
    ("src/empty_state_animation_tests.rs", 391, "hidden_and_clipped_frames_preserve_spin_budget_without_restarting", Pure_semantic);
    ("src/empty_state_animation_tests.rs", 439, "onboarding_keeps_full_color_after_budget_and_pause", Pure_semantic);
    ("src/app/tests/agents_navigation_tests.rs", 19, "passive_parent_receives_late_branch_headline_and_copy_feedback_once", Mock_io);
    ("src/app/tests/agents_navigation_tests.rs", 84, "selecting_loaded_threads_keeps_local_history_and_the_edit_position", Mock_io);
    ("src/app/tests/agents_navigation_tests.rs", 146, "selecting_a_thread_after_lost_events_refreshes_it_and_keeps_the_draft", Mock_io);
    ("src/app/tests/agents_navigation_tests.rs", 178, "clearing_focus_keeps_unread_events_on_the_original_thread", Mock_io);
    ("src/app/tests/agents_navigation_tests.rs", 211, "agents_navigation_opens_the_command_center_on_every_target", Snapshot_golden);
    ("src/app/tests/agents_navigation_tests.rs", 257, "held_vim_open_key_cannot_trigger_a_remapped_stop", Pure_semantic);
    ("src/app/tests/agents_navigation_tests.rs", 305, "externally_archived_thread_keeps_advertised_agents_navigation", Snapshot_golden);
    ("src/app/tests/agents_navigation_tests.rs", 391, "provider_error_opens_command_center_with_left", Snapshot_golden);
    ("src/app/tests/agents_navigation_tests.rs", 436, "pending_windows_sandbox_setup_blocks_thread_replacement", Snapshot_golden);
    ("src/app/tests/agents_navigation_tests.rs", 487, "refresh_agent_picker_thread_liveness_prunes_closed_metadata_only_threads", Mock_io);
    ("src/app/tests/agents_navigation_tests.rs", 512, "thread_links_navigate_and_missing_threads_preserve_the_draft", Mock_io);
    ("src/app/tests/agents_navigation_tests.rs", 857, "collab_history_resolves_replayed_and_live_names_in_background", Mock_io);
    ("src/tui/windows_startup_handoff_tests.rs", 31, "provider_confirmation_cannot_submit_the_startup_draft", Platform_blocked);
    ("src/tui/windows_startup_handoff_tests.rs", 72, "picker_waits_for_a_paste_in_progress", Platform_blocked);
    ("src/tui/windows_startup_handoff_tests.rs", 92, "picker_preserves_a_paste_decoded_after_the_draft_flush", Platform_blocked);
    ("src/tui/windows_startup_handoff_tests.rs", 122, "unfinished_paste_cannot_open_the_picker", Platform_blocked);
    ("src/tui/windows_startup_handoff_tests.rs", 146, "picker_honors_escape_cancelling_an_earlier_submission", Platform_blocked);
    ("src/app/tests/cloud_rows_tests.rs", 110, "resume_picker_revokes_a_pending_cloud_selection", Mock_io);
    ("src/app/tests/cloud_rows_tests.rs", 116, "resuming_the_terminal_rechecks_cloud_login_before_installing_history", Mock_io);
    ("src/app/tests/cloud_rows_tests.rs", 122, "editor_return_rechecks_cloud_login_before_installing_history", Mock_io);
    ("src/app_server_session/rollout_history_tests.rs", 26, "remote_resume_restores_saved_server_profile_without_permission_overrides", Mock_io);
    ("src/app_server_session/rollout_history_tests.rs", 283, "legacy_resume_preserves_history_mode_after_picker_server_replacement", Mock_io);
    ("src/app_server_session/rollout_history_tests.rs", 323, "cached_legacy_resume_revalidates_history_across_migration_settings", Mock_io);
    ("src/app_server_session/rollout_history_tests.rs", 387, "rollout_maintenance_contention_disables_cached_legacy_resume_shortcut", Mock_io);
    ("src/app_server_session/rollout_history_tests.rs", 432, "stale_legacy_history_mode_is_revalidated_before_resume", Mock_io);
    ("src/app_server_session/models_tests.rs", 138, "startup_keeps_discovered_models_on_page_failure_or_repeated_cursor", Mock_io);
    ("src/app_server_session/models_tests.rs", 383, "legacy_servers_and_failed_discovery_keep_the_startup_catalog_unscoped", Mock_io);
    ("src/app_server_session/provider_selection_tests.rs", 204, "resume_discovers_and_reopens_the_saved_gateway", Mock_io);
    ("src/app/input.rs", 1102, "app_keymap_shortcuts_are_disabled_while_keymap_view_is_active", Pure_semantic);
    ("src/transcript_view_tests.rs", 306, "terminal_output_disclosure_follows_live_history_and_keymap", Pure_semantic);
    ("src/transcript_view_tests.rs", 443, "startup_warning_keeps_first_visible_header_in_place", Snapshot_golden);
    ("src/app/experimental_features_tests.rs", 232, "statusline_uses_the_startup_flag_until_restart", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 92
  && count Pure_semantic = 16
  && count Mock_io = 52
  && count Render_frame = 0
  && count Snapshot_golden = 18
  && count Platform_blocked = 6
  && skipped_platform_blocked = 6
