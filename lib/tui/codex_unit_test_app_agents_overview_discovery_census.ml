(* Unit-test surface, sixteenth expansion census (tui
   line, 2026-12-27).  Main-path chunk after app key
   chords + startup + view routing: agents_overview 63
   + agents_overview_discovery 23 = 86 of the 7,407
   denominator.  Lion four-way: Pure_semantic = A,
   Mock_io = B (app-server/cloud/daemon harness mocked,
   assertions pinned), Snapshot_golden = D (frame/
   golden format frozen, state/wording pinned),
   Platform_blocked = C (none in this chunk; the one
   cfg(unix) symlink arm runs on this Linux host, so
   nothing is skip-counted).  Census alone does not
   reduce the residual; executable pins live in
   codex_unit_test_app_agents_overview_discovery_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/agents_overview_tests.rs";
    "src/app/agents_overview_discovery_tests.rs" ]

let entries =
  [
    ("agents_overview_tests.rs", 27, "overview_worktree_creation_busy_state", Snapshot_golden);
    ("agents_overview_tests.rs", 53, "overview_thread_colors_match_footer_and_respect_color_suppression", Snapshot_golden);
    ("agents_overview_tests.rs", 102, "older_server_notice_is_visible_in_agents_overview", Snapshot_golden);
    ("agents_overview_tests.rs", 112, "server_version_overview_notice_updates_and_clears", Snapshot_golden);
    ("agents_overview_tests.rs", 129, "older_server_notice_truncates_in_narrow_overview", Snapshot_golden);
    ("agents_overview_tests.rs", 197, "pin_only_refresh_restores_the_released_startup_task", Snapshot_golden);
    ("agents_overview_tests.rs", 243, "refreshing_one_backends_pins_preserves_cross_backend_rank", Mock_io);
    ("agents_overview_tests.rs", 284, "overview_opens_a_search_only_task_on_the_search_backend", Mock_io);
    ("agents_overview_tests.rs", 358, "late_overview_page_only_refills_its_own_backend", Mock_io);
    ("agents_overview_tests.rs", 416, "queued_overview_page_survives_a_focus_change", Mock_io);
    ("agents_overview_tests.rs", 493, "cloud_inventory_polls_when_visible_and_detached", Mock_io);
    ("agents_overview_tests.rs", 533, "overview_keeps_rows_and_routes_actions_to_the_owner", Snapshot_golden);
    ("agents_overview_tests.rs", 767, "overview_show_more_schedules_both_backends", Mock_io);
    ("agents_overview_tests.rs", 832, "overview_hides_show_more_when_only_paginated_backend_disconnects", Mock_io);
    ("agents_overview_tests.rs", 860, "overview_right_opens_current_or_highlighted_task", Mock_io);
    ("agents_overview_tests.rs", 928, "overview_vim_l_opens_highlighted_task", Snapshot_golden);
    ("agents_overview_tests.rs", 965, "overview_hide_preserves_vim_navigation_and_explicit_bindings", Mock_io);
    ("agents_overview_tests.rs", 1007, "overview_vim_l_preserves_rename_and_offline_state", Mock_io);
    ("agents_overview_tests.rs", 1031, "overview_vim_l_respects_list_and_vim_remaps", Mock_io);
    ("agents_overview_tests.rs", 1049, "overview_right_preserves_editors_and_offline_state", Mock_io);
    ("agents_overview_tests.rs", 1141, "shared_overview_keeps_rows_and_replays_changes_over_stale_reads", Mock_io);
    ("agents_overview_tests.rs", 1391, "shared_overview_seeds_once_and_retains_locally_resumed_history", Snapshot_golden);
    ("agents_overview_tests.rs", 1623, "overview_restores_unarchived_session_without_search", Snapshot_golden);
    ("agents_overview_tests.rs", 1690, "delayed_activity_restores_a_hidden_startup_task_on_either_backend", Snapshot_golden);
    ("agents_overview_tests.rs", 1810, "hidden_system_thread_does_not_refresh_shared_overview", Mock_io);
    ("agents_overview_tests.rs", 1815, "hidden_title_thread_does_not_refresh_shared_overview", Mock_io);
    ("agents_overview_tests.rs", 1920, "agents_overview_details_show_available_attention", Snapshot_golden);
    ("agents_overview_tests.rs", 2044, "agents_overview_details_render_markdown", Snapshot_golden);
    ("agents_overview_tests.rs", 2143, "agents_overview_preview_links_survive_wrapping_and_clipping", Snapshot_golden);
    ("agents_overview_tests.rs", 2193, "agents_overview_markdown_preview_preserves_layout_and_bounds", Pure_semantic);
    ("agents_overview_tests.rs", 2202, "agents_overview_reasoning_uses_existing_events_and_expires_with_attachment", Snapshot_golden);
    ("agents_overview_tests.rs", 2312, "worktrees_overview_groups_by_project_or_directory", Snapshot_golden);
    ("agents_overview_tests.rs", 2467, "overview_directory_group_keys_normalize_aliases", Pure_semantic);
    ("agents_overview_tests.rs", 2485, "overview_model_grouping_shows_details_and_preserves_selection", Snapshot_golden);
    ("agents_overview_tests.rs", 2542, "shared_overview_shows_only_root_sessions", Snapshot_golden);
    ("agents_overview_tests.rs", 2731, "filtered_dashboard_actions_use_configured_shortcuts", Mock_io);
    ("agents_overview_tests.rs", 2821, "failed_root_switch_keeps_background_requests_on_the_active_session", Mock_io);
    ("agents_overview_tests.rs", 2851, "root_switch_preserves_vim_line_yank", Snapshot_golden);
    ("agents_overview_tests.rs", 2916, "new_session_highlights_the_pending_task_until_the_real_row_is_ready", Snapshot_golden);
    ("agents_overview_tests.rs", 3102, "blank_release_rechecks_foreground_and_pins_after_a_slow_reply", Mock_io);
    ("agents_overview_tests.rs", 3133, "root_switch_loads_local_preferences_from_disk", Snapshot_golden);
    ("agents_overview_tests.rs", 3297, "root_switch_preserves_idle_root_with_running_subagent", Mock_io);
    ("agents_overview_tests.rs", 3378, "overview_resumes_without_reapplying_launch_permissions", Mock_io);
    ("agents_overview_tests.rs", 3470, "overview_cold_resume_honors_working_directory_selection", Snapshot_golden);
    ("agents_overview_tests.rs", 3573, "restored_server_permission_profile_survives_cd_without_turn_override", Mock_io);
    ("agents_overview_tests.rs", 3646, "cancelling_resume_picker_preserves_command_center_state", Mock_io);
    ("agents_overview_tests.rs", 3706, "command_center_cursor_tracks_fixed_footer", Mock_io);
    ("agents_overview_tests.rs", 3745, "empty_command_center_can_open_resume_picker", Snapshot_golden);
    ("agents_overview_tests.rs", 3768, "resuming_active_session_closes_command_center", Mock_io);
    ("agents_overview_tests.rs", 3803, "resume_failure_keeps_command_center_available", Snapshot_golden);
    ("agents_overview_tests.rs", 3818, "resume_round_trip_preserves_input_and_dispatches_idle_queue", Mock_io);
    ("agents_overview_tests.rs", 3823, "resume_round_trip_drains_buffered_completion_without_sending_on_other_thread", Mock_io);
    ("agents_overview_tests.rs", 3829, "resume_round_trip_keeps_buffered_esc_retry_on_original_thread", Mock_io);
    ("agents_overview_tests.rs", 4179, "command_center_handles_resume_failure_and_success", Mock_io);
    ("agents_overview_tests.rs", 4254, "command_center_attach_conflict_opens_read_only_and_retries", Snapshot_golden);
    ("agents_overview_tests.rs", 4496, "command_center_refresh_failure_is_inline_and_clears_on_success", Snapshot_golden);
    ("agents_overview_tests.rs", 4569, "command_center_and_chat_share_pending_renames", Snapshot_golden);
    ("agents_overview_tests.rs", 4654, "delayed_rename_error_follows_its_thread", Snapshot_golden);
    ("agents_overview_tests.rs", 4685, "command_center_action_failures_remain_visible", Mock_io);
    ("agents_overview_tests.rs", 4772, "overview_fork_preserves_an_open_side_conversation", Snapshot_golden);
    ("agents_overview_tests.rs", 4805, "overview_fork_keeps_idle_source_input_queued", Mock_io);
    ("agents_overview_tests.rs", 4948, "overview_grouping_persists_across_config_reloads", Mock_io);
    ("agents_overview_tests.rs", 5030, "command_center_new_actions_use_selection_and_leave_metadata_text_alone", Mock_io);
    ("agents_overview_discovery_tests.rs", 38, "rapid_search_edits_share_a_blocked_first_page", Snapshot_golden);
    ("agents_overview_discovery_tests.rs", 135, "deferred_subagent_backfill_replays_parked_request", Mock_io);
    ("agents_overview_discovery_tests.rs", 207, "overview_refresh_grows_visible_history_and_preserves_the_show_more_cursor", Mock_io);
    ("agents_overview_discovery_tests.rs", 288, "overview_discovers_an_unopened_cloud_backend_and_finishes_its_pages", Mock_io);
    ("agents_overview_discovery_tests.rs", 293, "stale_cloud_row_opens_archived_history_until_user_restores_it", Mock_io);
    ("agents_overview_discovery_tests.rs", 298, "archived_cloud_recovery_notification_cannot_repeat_an_ambiguous_resume", Snapshot_golden);
    ("agents_overview_discovery_tests.rs", 756, "overview_cloud_search_filters_every_page_before_matching_titles", Snapshot_golden);
    ("agents_overview_discovery_tests.rs", 884, "overview_return_to_current_chat_cancels_the_cloud_list_and_allows_reopen", Snapshot_golden);
    ("agents_overview_discovery_tests.rs", 950, "overview_recovers_a_cloud_task_after_a_missed_unarchive", Mock_io);
    ("agents_overview_discovery_tests.rs", 1109, "resume_picker_cancels_a_held_cloud_show_more_page", Mock_io);
    ("agents_overview_discovery_tests.rs", 1163, "navigation_without_an_unsubscribe_keeps_the_cloud_page", Mock_io);
    ("agents_overview_discovery_tests.rs", 1189, "selecting_a_loaded_cloud_root_releases_an_in_flight_inventory_page", Mock_io);
    ("agents_overview_discovery_tests.rs", 1238, "failed_cloud_blank_release_waits_for_navigation", Mock_io);
    ("agents_overview_discovery_tests.rs", 1286, "cycling_from_a_blank_cloud_task_releases_its_page_before_unsubscribe", Mock_io);
    ("agents_overview_discovery_tests.rs", 1367, "overview_local_enter_drops_the_displayed_cloud_list_before_detach", Mock_io);
    ("agents_overview_discovery_tests.rs", 1597, "cloud_pins_keep_all_pages_without_a_local_source_query", Mock_io);
    ("agents_overview_discovery_tests.rs", 1675, "overview_parked_lifecycle_reseeds_and_ignores_the_canceled_page", Mock_io);
    ("agents_overview_discovery_tests.rs", 1905, "overview_show_more_refills_archived_rows_and_retries_without_losing_rows", Mock_io);
    ("agents_overview_discovery_tests.rs", 2533, "query_changes_keep_known_archives_out_of_delayed_dashboard_pages", Mock_io);
    ("agents_overview_discovery_tests.rs", 2679, "relevance_reranks_on_show_more_without_paging_again_for_a_visible_pin", Mock_io);
    ("agents_overview_discovery_tests.rs", 2800, "revealed_cloud_tasks_share_a_cap_and_prioritize_explicit_opens", Mock_io);
    ("agents_overview_discovery_tests.rs", 2885, "full_cloud_list_checks_which_running_turns_the_worker_kept", Mock_io);
    ("agents_overview_discovery_tests.rs", 2994, "filtering_out_stalled_cloud_tasks_releases_their_open_slots", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 86
  && count Pure_semantic = 2
  && count Mock_io = 51
  && count Render_frame = 0
  && count Snapshot_golden = 33
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
