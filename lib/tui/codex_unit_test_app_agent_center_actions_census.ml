(* Unit-test surface, seventeenth expansion census (tui
   line, 2026-12-27).  Main-path chunk after agents
   overview + discovery: agent_center 29 +
   agents_overview_actions 20 + pins 3 + preload 1 +
   usage 2 + action_progress 1 + activity_groups 4 +
   agent_status_feed 2 + agent_navigation 6 +
   sidebar_agent_status 4 = 72 of the 7,407
   denominator.  Lion four-way: Pure_semantic = A,
   Mock_io = B (app-server/cloud harness mocked,
   assertions pinned), Snapshot_golden = D (frame/
   golden format frozen, state/wording pinned),
   Platform_blocked = C (none in this chunk; no
   cfg platform arms, nothing skip-counted).  Census
   alone does not reduce the residual; executable pins
   live in
   codex_unit_test_app_agent_center_actions_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/agent_center_tests.rs";
    "src/app/agents_overview_actions_tests.rs";
    "src/app/agents_overview_pins_tests.rs";
    "src/app/agents_overview_preload_tests.rs";
    "src/app/agents_overview_usage_tests.rs";
    "src/app/agents_overview_action_progress_tests.rs";
    "src/app/activity_groups_tests.rs";
    "src/app/agent_status_feed_tests.rs";
    "src/app/agent_navigation.rs";
    "src/app/sidebar_agent_status_tests.rs" ]

let entries =
  [
    ("agent_center_tests.rs", 45, "starting_task_follows_its_project_and_preserves_the_live_page", Snapshot_golden);
    ("agent_center_tests.rs", 108, "starting_task_respects_the_status_filter", Snapshot_golden);
    ("agent_center_tests.rs", 148, "task_progress_follows_the_visible_status", Snapshot_golden);
    ("agent_center_tests.rs", 221, "dot_row_shares_task_columns_before_the_pinned_group", Snapshot_golden);
    ("agent_center_tests.rs", 344, "live_center_jumps_preserve_selection_across_refreshes", Mock_io);
    ("agent_center_tests.rs", 373, "live_center_keeps_status_order_across_progress_refreshes", Snapshot_golden);
    ("agent_center_tests.rs", 467, "failed_background_worker_only_needs_attention_for_a_pending_request", Mock_io);
    ("agent_center_tests.rs", 497, "live_center_sorts_arrivals_and_status_transitions_by_update_time", Mock_io);
    ("agent_center_tests.rs", 629, "live_center_status_order_tracks_updates_while_filtered_and_pinned", Mock_io);
    ("agent_center_tests.rs", 692, "live_center_columns", Snapshot_golden);
    ("agent_center_tests.rs", 804, "holding_stop_after_wheeling_reveals_the_task_until_a_fresh_press", Mock_io);
    ("agent_center_tests.rs", 875, "live_center_pages_visible_rows_without_wrapping", Snapshot_golden);
    ("agent_center_tests.rs", 1070, "live_center_pages_full_task_rows_and_restores_the_first_heading", Mock_io);
    ("agent_center_tests.rs", 1153, "live_center_navigates_sections", Mock_io);
    ("agent_center_tests.rs", 1200, "live_center_metadata_clips_at_grapheme_boundaries", Snapshot_golden);
    ("agent_center_tests.rs", 1239, "live_center_rename_retains_target_when_status_leaves_filter", Mock_io);
    ("agent_center_tests.rs", 1333, "escape_returns_to_a_chat_that_is_still_starting", Mock_io);
    ("agent_center_tests.rs", 1342, "live_center_navigation_and_complete_hints", Snapshot_golden);
    ("agent_center_tests.rs", 1440, "live_center_fixed_shortcuts_yield_to_configured_actions", Mock_io);
    ("agent_center_tests.rs", 1530, "live_center_hints_follow_configured_bindings", Snapshot_golden);
    ("agent_center_tests.rs", 1582, "live_center_search_row_appears_only_while_editing", Snapshot_golden);
    ("agent_center_tests.rs", 1642, "empty_search_moves_archives_below_active_groups_and_opens_them_by_id", Snapshot_golden);
    ("agent_center_tests.rs", 1727, "backspace_edits_search_and_rename_without_deleting_tasks", Mock_io);
    ("agent_center_tests.rs", 1758, "overview_clears_voice_badge_after_async_close", Mock_io);
    ("agent_center_tests.rs", 1800, "live_center_show_more_navigation_search_and_loading", Snapshot_golden);
    ("agent_center_tests.rs", 1863, "workspace_navigation_preserves_the_draft_and_reading_position", Snapshot_golden);
    ("agent_center_tests.rs", 2307, "grouping_header_fits_directory_and_a_custom_chord_in_the_dock", Snapshot_golden);
    ("agent_center_tests.rs", 2325, "search_sort_tab_respects_configured_list_bindings_and_rename", Mock_io);
    ("agent_center_tests.rs", 2383, "chord_cancellation_reaches_docked_rename", Mock_io);
    ("agents_overview_actions_tests.rs", 20, "pin_action_updates_shared_section_state", Mock_io);
    ("agents_overview_actions_tests.rs", 113, "failed_archive_preflight_resumes_only_unresolved_tools", Mock_io);
    ("agents_overview_actions_tests.rs", 210, "cloud_archive_preserves_attached_child_and_other_tasks", Snapshot_golden);
    ("agents_overview_actions_tests.rs", 344, "pin_completion_cancels_the_originating_backends_stale_refresh", Mock_io);
    ("agents_overview_actions_tests.rs", 382, "archive_confirmation_number_keys_act_immediately", Mock_io);
    ("agents_overview_actions_tests.rs", 420, "lifecycle_shortcuts_target_filtered_task_in_any_state", Mock_io);
    ("agents_overview_actions_tests.rs", 482, "archiving_selects_the_next_displayed_task", Snapshot_golden);
    ("agents_overview_actions_tests.rs", 657, "archiving_local_task_keeps_cloud_chat_and_page_in_flight", Snapshot_golden);
    ("agents_overview_actions_tests.rs", 787, "local_archives_finish_while_cloud_waits_for_login_and_for_its_reply", Snapshot_golden);
    ("agents_overview_actions_tests.rs", 898, "archive_completion_respects_backend_and_restored_children", Mock_io);
    ("agents_overview_actions_tests.rs", 946, "quit_during_cloud_login_waits_for_the_confirmed_archive", Mock_io);
    ("agents_overview_actions_tests.rs", 978, "resume_all_lists_the_other_backend_while_cloud_waits_for_voice_reset", Mock_io);
    ("agents_overview_actions_tests.rs", 1043, "archiving_a_cloud_row_requires_its_connected_login", Mock_io);
    ("agents_overview_actions_tests.rs", 1152, "external_removals_preserve_adjacent_selection", Mock_io);
    ("agents_overview_actions_tests.rs", 1252, "hiding_tasks_keeps_selection_adjacent_in_display_order", Snapshot_golden);
    ("agents_overview_actions_tests.rs", 1384, "hiding_rename_target_does_not_transfer_draft_to_neighbor", Mock_io);
    ("agents_overview_actions_tests.rs", 1439, "hidden_task_stays_hidden_through_activity_and_seed_until_explicit_resume", Mock_io);
    ("agents_overview_actions_tests.rs", 1527, "rejected_delete_preserves_a_live_attachment_and_draft", Mock_io);
    ("agents_overview_actions_tests.rs", 1560, "lifecycle_removes_background_and_current_tasks_without_losing_the_dashboard", Snapshot_golden);
    ("agents_overview_actions_tests.rs", 2003, "fork_shortcut_respects_metadata_editing", Mock_io);
    ("agents_overview_pins_tests.rs", 19, "cloud_device_pins_keep_order_and_scope_after_search", Mock_io);
    ("agents_overview_pins_tests.rs", 82, "unpin_retries_only_device_cleanup_after_cloud_succeeds", Snapshot_golden);
    ("agents_overview_pins_tests.rs", 152, "inventory_retries_slow_pins_and_rechecks_cached_rows", Mock_io);
    ("agents_overview_preload_tests.rs", 13, "preview_is_scoped_to_owner_and_thread_and_discarded_on_discovery_reset", Mock_io);
    ("agents_overview_usage_tests.rs", 13, "selected_usage_is_cached_and_account_changes_discard_old_results", Snapshot_golden);
    ("agents_overview_usage_tests.rs", 314, "incomplete_billing_groups_do_not_display_partial_token_totals", Pure_semantic);
    ("agents_overview_action_progress_tests.rs", 16, "dashboard_accepts_more_archives_while_delete_stays_modal", Snapshot_golden);
    ("activity_groups_tests.rs", 73, "older_page_hydration_keeps_pending_computer_and_exploration_completion", Mock_io);
    ("activity_groups_tests.rs", 147, "trailing_reasoning_identity_rejects_identical_text_from_another_turn", Mock_io);
    ("activity_groups_tests.rs", 192, "every_page_split_folds_reasoning_before_answer_and_completion_boundaries", Mock_io);
    ("activity_groups_tests.rs", 254, "failed_exploration_retains_following_reasoning_at_every_page_split", Mock_io);
    ("agent_status_feed_tests.rs", 7, "agent_status_uses_bounded_buffered_activity", Snapshot_golden);
    ("agent_status_feed_tests.rs", 77, "agent_status_uses_reasoning_summaries_only", Snapshot_golden);
    ("agent_navigation.rs", 532, "upsert_preserves_first_seen_order", Pure_semantic);
    ("agent_navigation.rs", 549, "parent_owned_state_is_removed_with_thread_metadata", Pure_semantic);
    ("agent_navigation.rs", 563, "picker_refresh_rejects_responses_from_before_clear", Pure_semantic);
    ("agent_navigation.rs", 591, "adjacent_thread_id_wraps_in_spawn_order", Pure_semantic);
    ("agent_navigation.rs", 618, "picker_subtitle_mentions_shortcuts", Pure_semantic);
    ("agent_navigation.rs", 628, "active_agent_label_tracks_current_thread", Pure_semantic);
    ("sidebar_agent_status_tests.rs", 13, "idle_preserves_explicit_outcome_until_new_work", Pure_semantic);
    ("sidebar_agent_status_tests.rs", 102, "chooser_lists_subagents_by_observed_outcome", Snapshot_golden);
    ("sidebar_agent_status_tests.rs", 184, "discovery_updates_provisional_status_without_overwriting_newer_outcomes", Snapshot_golden);
    ("sidebar_agent_status_tests.rs", 433, "opens_agent_transcript_beside_parent_and_returns_to_chooser", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 72
  && count Pure_semantic = 8
  && count Mock_io = 35
  && count Render_frame = 0
  && count Snapshot_golden = 29
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
