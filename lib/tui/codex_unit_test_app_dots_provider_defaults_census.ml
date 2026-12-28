(* Unit-test surface, tui support round 7 line A census
   (2026-12-27).  App remaining cluster on the round-6
   integrated base (registered 4,922, residual 2,485 of
   7,407): dots reader 25 + dots directory 13 + dots
   reply 13 + provider 14 + startup_defaults 12 +
   model_defaults 10 = 87 gross, all net new, checked by
   name against every prior codex_unit_test_*census*.ml,
   the verdicts registry and COVERAGE.md; blocked 0.
   Lion four-way by primary assertion surface:
   Pure_semantic = A, Mock_io = B (embedded app-server /
   account / fs harness mocked, order and outcome
   pinned), Snapshot_golden = D (golden format frozen,
   state/wording pinned, never auto-accepted),
   Platform_blocked = C (0; account/remote locality is a
   data branch simulated on Linux, nothing skip-counted,
   nothing fake-cleared).  Dual caliber, never mixed:
   A+B semantic pins versus D snapshot entries, counted
   in census_pin below.  Pin/live double count: pins are
   the executable checks in
   codex_unit_test_app_dots_provider_defaults_checks;
   live-wired count is registered separately in
   COVERAGE/verdicts and is not conflated with the pin
   count.  Census alone does not reduce the residual. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/dots/reader_tests.rs";
    "src/app/dots/directory_tests.rs";
    "src/app/dots/reply_tests.rs";
    "src/app/provider_tests.rs";
    "src/app/tests/startup_defaults_tests.rs";
    "src/app/tests/model_defaults_tests.rs" ]

let entries =
  [
    ("reader_tests.rs", 30, "looking_up_new_dot_tasks_does_not_postpone_refreshing_known_tasks", Mock_io);
    ("reader_tests.rs", 100, "closing_dot_cancels_task_status_lookups", Mock_io);
    ("reader_tests.rs", 139, "dot_reader_searches_and_jumps_to_a_reply_outside_room_history", Mock_io);
    ("reader_tests.rs", 295, "dot_reply_read_login_change_forgets_visible_and_parked_rooms", Mock_io);
    ("reader_tests.rs", 387, "dot_reply_history_404_rechecks_room_access_before_revoking", Mock_io);
    ("reader_tests.rs", 522, "dot_reply_panel_keeps_room_and_draft_through_repeated_visits", Mock_io);
    ("reader_tests.rs", 745, "dot_replies_reader_renders_history_and_original_message_states", Snapshot_golden);
    ("reader_tests.rs", 852, "pending_dot_open_respects_escape_and_account_changes", Snapshot_golden);
    ("reader_tests.rs", 913, "dot_header_sanitizes_display_and_copy_text", Pure_semantic);
    ("reader_tests.rs", 926, "dot_reconnect_targets_parked_coding_thread", Mock_io);
    ("reader_tests.rs", 953, "ctrl_slash_cycles_through_docked_agents_and_recovers_from_dot_open_failure", Mock_io);
    ("reader_tests.rs", 1174, "deleted_dot_message_on_an_older_page_does_not_survive_reopening", Mock_io);
    ("reader_tests.rs", 1655, "dot_open_drains_coding_output_and_pages_into_pager_selection", Mock_io);
    ("reader_tests.rs", 1789, "dot_reply_quotes_follow_parent_visibility_and_confirmed_removal", Snapshot_golden);
    ("reader_tests.rs", 1906, "identical_failed_dot_sends_restore_one_draft_and_request_id_at_a_time", Snapshot_golden);
    ("reader_tests.rs", 1984, "delayed_dot_confirmation_only_clears_the_original_draft", Snapshot_golden);
    ("reader_tests.rs", 2149, "submitted_dot_text_survives_switching_before_dispatch_and_failed_retry", Mock_io);
    ("reader_tests.rs", 2400, "identical_dot_sends_keep_distinct_ids_when_close_races_dispatch", Mock_io);
    ("reader_tests.rs", 2465, "queued_dot_send_rechecks_account_after_waiting", Mock_io);
    ("reader_tests.rs", 2534, "live_dot_messages_render_before_history_and_reconcile_both_send_orders", Mock_io);
    ("reader_tests.rs", 2628, "dot_receipt_update_keeps_indexed_cells_correct_after_history_insertion", Mock_io);
    ("reader_tests.rs", 2702, "dot_status_stays_by_the_draft_and_background_updates_stay_out_of_history", Mock_io);
    ("reader_tests.rs", 2881, "dot_reaction_survives_an_older_read_until_a_fresh_read_reconciles_it", Mock_io);
    ("reader_tests.rs", 3063, "only_visible_room_files_request_a_preview_and_stale_results_are_ignored", Snapshot_golden);
    ("reader_tests.rs", 3279, "reconnect_retains_the_publication_identity_of_a_replaced_image", Snapshot_golden);
    ("directory_tests.rs", 48, "rapid_opt_in_keeps_the_open_room_live_on_escape", Mock_io);
    ("directory_tests.rs", 76, "opting_out_of_an_active_dot_keeps_the_unsent_draft", Mock_io);
    ("directory_tests.rs", 138, "changing_login_after_a_cached_open_cannot_restore_the_previous_draft", Mock_io);
    ("directory_tests.rs", 192, "visible_directory_refreshes_after_account_switch_in_either_event_order", Mock_io);
    ("directory_tests.rs", 347, "selecting_a_parked_dot_keeps_the_sidebar_open_by_default", Mock_io);
    ("directory_tests.rs", 370, "cycling_to_a_parked_dot_keeps_a_later_command_center_open", Mock_io);
    ("directory_tests.rs", 391, "a_pending_dot_cannot_dismiss_a_reopened_command_center", Mock_io);
    ("directory_tests.rs", 421, "queued_cached_dot_open_survives_personal_token_rotation", Mock_io);
    ("directory_tests.rs", 426, "queued_dot_directory_survives_personal_token_rotation", Mock_io);
    ("directory_tests.rs", 478, "parked_dot_requires_fresh_access_after_opt_in", Mock_io);
    ("directory_tests.rs", 526, "interrupted_cached_presentation_leaves_safely_on_escape_or_denial", Mock_io);
    ("directory_tests.rs", 570, "embedded_shared_dot_open_preserves_dock_until_success", Mock_io);
    ("directory_tests.rs", 709, "paged_discovery_lists_shared_dots_without_opening_their_rooms", Mock_io);
    ("reply_tests.rs", 55, "conversation_only_returns_from_dot_navigation_without_typing_a_held_key", Mock_io);
    ("reply_tests.rs", 115, "a_draw_during_an_edit_keeps_copy_and_reply_on_the_focused_message", Mock_io);
    ("reply_tests.rs", 176, "nested_quote_refreshes_when_only_its_child_is_loaded", Snapshot_golden);
    ("reply_tests.rs", 232, "uninterrupted_dot_replies_keep_the_exchange_accessible", Snapshot_golden);
    ("reply_tests.rs", 397, "hidden_dot_rows_stay_out_of_replies_and_read_targets", Snapshot_golden);
    ("reply_tests.rs", 448, "opened_reply_stays_selected_after_scrolling_into_the_panel", Snapshot_golden);
    ("reply_tests.rs", 531, "replies_composer_copies_a_dragged_selection_on_explicit_request", Mock_io);
    ("reply_tests.rs", 582, "editing_replies_in_a_short_terminal_hides_room_thumbnails", Mock_io);
    ("reply_tests.rs", 615, "sixel_geometry_changes_keep_dot_find_in_place_and_the_draft_intact", Mock_io);
    ("reply_tests.rs", 685, "replies_keep_quotes_to_earlier_replies_but_not_the_root", Snapshot_golden);
    ("reply_tests.rs", 802, "consecutive_escape_returns_from_inline_replies_and_room_reader", Mock_io);
    ("reply_tests.rs", 827, "returning_from_replies_preserves_the_accepted_find_hit", Mock_io);
    ("reply_tests.rs", 854, "enter_on_the_original_in_replies_keeps_the_reader_and_hints", Mock_io);
    ("provider_tests.rs", 39, "loading_survives_initial_attachment_and_refreshes_under_an_overlay", Mock_io);
    ("provider_tests.rs", 102, "provider_views_show_reported_endpoints_and_ids_outside_the_catalog", Snapshot_golden);
    ("provider_tests.rs", 162, "space_saves_once_retries_and_preserves_the_current_chat", Mock_io);
    ("provider_tests.rs", 301, "model_discovery_warnings_are_visible_and_failure_is_once_per_switch", Snapshot_golden);
    ("provider_tests.rs", 325, "provider_switch_uses_the_gateway_default_for_new_chats", Mock_io);
    ("provider_tests.rs", 550, "provider_switch_uses_only_the_current_file_catalog", Mock_io);
    ("provider_tests.rs", 618, "provider_fallback_requires_a_missing_pin_and_a_reliable_default", Pure_semantic);
    ("provider_tests.rs", 653, "provider_switch_preserves_aliases_when_discovery_is_inconclusive", Mock_io);
    ("provider_tests.rs", 763, "only_ambiguous_write_failures_invalidate_the_model_catalog", Mock_io);
    ("provider_tests.rs", 855, "endpoint_edits_expire_unscoped_models_and_pending_requests", Pure_semantic);
    ("provider_tests.rs", 872, "endpoint_edits_invalidate_models_only_if_they_may_have_committed", Mock_io);
    ("provider_tests.rs", 1001, "unsupported_list_method_explains_server_compatibility", Pure_semantic);
    ("provider_tests.rs", 1025, "list_opened_before_first_attachment_shows_the_attached_provider", Mock_io);
    ("provider_tests.rs", 1065, "adding_a_custom_provider_saves_to_the_server_and_preserves_the_default", Mock_io);
    ("startup_defaults_tests.rs", 76, "cloud_login_completed_behind_a_modal_is_rechecked", Pure_semantic);
    ("startup_defaults_tests.rs", 86, "agents_overview_startup_restores_saved_grouping_and_lists_late_cloud_threads", Snapshot_golden);
    ("startup_defaults_tests.rs", 189, "cli_fork_omits_implicit_model_and_effort", Pure_semantic);
    ("startup_defaults_tests.rs", 348, "fresh_startup_uses_server_defaults_with_explicit_and_managed_precedence", Mock_io);
    ("startup_defaults_tests.rs", 871, "first_prompt_uses_the_workspace_selected_after_startup", Mock_io);
    ("startup_defaults_tests.rs", 921, "daybreak_off_respects_server_only_command_auth_on_first_turn", Mock_io);
    ("startup_defaults_tests.rs", 994, "fresh_startup_reads_destination_and_cleared_model_uses_catalog", Mock_io);
    ("startup_defaults_tests.rs", 1168, "fresh_startup_observes_config_edits_after_directory_trust", Mock_io);
    ("startup_defaults_tests.rs", 1232, "startup_reads_server_defaults_before_starting_thread", Mock_io);
    ("startup_defaults_tests.rs", 1313, "cloud_startup_sends_the_initial_prompt_to_the_new_thread", Mock_io);
    ("startup_defaults_tests.rs", 1399, "startup_read_failure_exits_before_thread_creation", Snapshot_golden);
    ("startup_defaults_tests.rs", 1434, "startup_failure_shuts_down_every_initial_backend", Mock_io);
    ("model_defaults_tests.rs", 12, "session_model_selection_preserves_defaults_and_updates_active_thread", Snapshot_golden);
    ("model_defaults_tests.rs", 122, "standard_speed_selection_falls_back_for_older_app_servers", Mock_io);
    ("model_defaults_tests.rs", 161, "cloud_ultrafast_toggle_updates_the_conversation_on_admission", Snapshot_golden);
    ("model_defaults_tests.rs", 284, "cloud_speed_tracks_the_model_staged_for_the_next_turn", Snapshot_golden);
    ("model_defaults_tests.rs", 459, "cloud_picker_saves_shared_defaults_for_new_threads", Snapshot_golden);
    ("model_defaults_tests.rs", 560, "cloud_account_update_clears_accepted_model_from_slash_menu", Mock_io);
    ("model_defaults_tests.rs", 603, "cloud_model_selection_is_displayed_before_native_admission", Snapshot_golden);
    ("model_defaults_tests.rs", 846, "model_default_saves_report_server_outcomes_and_target_server_profile", Snapshot_golden);
    ("model_defaults_tests.rs", 1047, "changing_cloud_environment_carries_staged_settings_to_first_turn", Mock_io);
    ("model_defaults_tests.rs", 1210, "cloud_environment_preference_falls_back_when_catalog_is_unavailable", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 87
  && count Pure_semantic = 6
  && count Mock_io = 59
  && count Render_frame = 0
  && count Snapshot_golden = 22
  && count Platform_blocked = 0
