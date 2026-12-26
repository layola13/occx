(* Unit-test surface, eighteenth expansion census (tui
   line, 2026-12-27).  Input-gate cluster after agent
   center/actions: resume_picker 95 + startup_draft 24
   = 119 of the 7,407 denominator.  Lion four-way:
   Pure_semantic = A, Mock_io = B (app-server/cloud/
   tempdir harness mocked, assertions pinned),
   Snapshot_golden = D (frame/golden format frozen,
   state/wording pinned), Platform_blocked = C (1:
   windows AltGr arm, cfg(target_os = "windows"),
   frozen and skip-counted, not fake-cleared).  Census
   alone does not reduce the residual; executable pins
   live in
   codex_unit_test_resume_picker_startup_draft_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/resume_picker.rs"; "src/startup_draft_tests.rs" ]

let entries =
  [
    ("resume_picker.rs", 4284, "cloud_picker_pages_send_desktop_originators", Mock_io);
    ("resume_picker.rs", 4471, "row_display_preview_prefers_thread_name", Pure_semantic);
    ("resume_picker.rs", 4489, "linked_worktree_sessions_follow_directory_scope", Snapshot_golden);
    ("resume_picker.rs", 4694, "local_picker_thread_list_params_include_cwd_filter", Pure_semantic);
    ("resume_picker.rs", 4719, "local_db_first_treats_empty_later_page_as_end_of_db_listing", Mock_io);
    ("resume_picker.rs", 4753, "local_db_first_falls_back_when_initial_db_page_is_empty", Snapshot_golden);
    ("resume_picker.rs", 4847, "local_db_first_accepts_db_thread_id_and_latest_history_mode", Mock_io);
    ("resume_picker.rs", 4896, "row_search_matches_metadata_fields", Pure_semantic);
    ("resume_picker.rs", 4918, "relative_time_formats_zero_seconds_as_now", Pure_semantic);
    ("resume_picker.rs", 4931, "long_relative_time_uses_words", Pure_semantic);
    ("resume_picker.rs", 4948, "expanded_session_details_include_metadata", Snapshot_golden);
    ("resume_picker.rs", 5000, "footer_prioritizes_active_sort_timestamp", Pure_semantic);
    ("resume_picker.rs", 5031, "footer_marks_missing_branch", Pure_semantic);
    ("resume_picker.rs", 5050, "footer_branch_expands_when_line_has_room", Pure_semantic);
    ("resume_picker.rs", 5067, "footer_cwd_truncates_to_responsive_column", Pure_semantic);
    ("resume_picker.rs", 5089, "footer_omits_cwd_when_hidden", Pure_semantic);
    ("resume_picker.rs", 5116, "remote_thread_list_params_omit_provider_filter", Pure_semantic);
    ("resume_picker.rs", 5140, "remote_thread_list_params_can_include_non_interactive_sources", Pure_semantic);
    ("resume_picker.rs", 5158, "remote_picker_sends_cwd_filter_without_local_post_filtering", Pure_semantic);
    ("resume_picker.rs", 5203, "remote_picker_does_not_filter_rows_by_local_cwd", Pure_semantic);
    ("resume_picker.rs", 5231, "mixed_backend_resume_table_snapshot", Snapshot_golden);
    ("resume_picker.rs", 5348, "resume_search_error_snapshot", Snapshot_golden);
    ("resume_picker.rs", 5394, "hint_line_switches_esc_label_for_search_mode", Pure_semantic);
    ("resume_picker.rs", 5414, "hint_line_labels_cancel_keys_as_exit_for_existing_session_resume_picker", Pure_semantic);
    ("resume_picker.rs", 5443, "hint_line_switches_density_label", Pure_semantic);
    ("resume_picker.rs", 5475, "hint_line_compacts_on_narrow_width", Pure_semantic);
    ("resume_picker.rs", 5499, "hint_line_snapshot_uses_distributed_wide_footer", Snapshot_golden);
    ("resume_picker.rs", 5518, "hint_line_snapshot_uses_compact_footer", Snapshot_golden);
    ("resume_picker.rs", 5539, "hint_line_preserves_primary_action_labels_when_very_narrow", Pure_semantic);
    ("resume_picker.rs", 5568, "hint_line_shows_loading_transcript_mode", Pure_semantic);
    ("resume_picker.rs", 5589, "picker_footer_percent_reports_scroll_progress", Pure_semantic);
    ("resume_picker.rs", 5618, "picker_footer_progress_label_shows_position_total_and_percent", Pure_semantic);
    ("resume_picker.rs", 5647, "picker_footer_progress_label_uses_known_count_when_more_pages_exist", Pure_semantic);
    ("resume_picker.rs", 5676, "picker_footer_progress_label_freezes_percent_while_loading", Pure_semantic);
    ("resume_picker.rs", 5712, "picker_footer_percent_is_complete_when_not_scrollable", Pure_semantic);
    ("resume_picker.rs", 5735, "ctrl_o_toggles_density_without_typing_into_search", Mock_io);
    ("resume_picker.rs", 5758, "ctrl_t_requests_selected_session_transcript", Mock_io);
    ("resume_picker.rs", 5805, "transcript_loading_consumes_picker_input", Mock_io);
    ("resume_picker.rs", 5864, "escape_cancels_transcript_loading_and_restores_picker_navigation", Mock_io);
    ("resume_picker.rs", 5921, "transcript_loading_still_allows_ctrl_c_exit", Mock_io);
    ("resume_picker.rs", 5943, "transcript_loading_overlay_snapshot", Snapshot_golden);
    ("resume_picker.rs", 6012, "raw_ctrl_t_requests_selected_session_transcript", Mock_io);
    ("resume_picker.rs", 6052, "ctrl_t_on_row_without_thread_id_shows_inline_error", Mock_io);
    ("resume_picker.rs", 6088, "loaded_transcript_waits_for_loading_frame_before_opening_overlay", Mock_io);
    ("resume_picker.rs", 6243, "linked_transcript_handoff_restores_mouse_capture", Mock_io);
    ("resume_picker.rs", 6317, "cached_transcript_still_shows_loading_frame_before_opening_overlay", Mock_io);
    ("resume_picker.rs", 6368, "ctrl_o_persists_density_preference", Mock_io);
    ("resume_picker.rs", 6401, "ctrl_o_keeps_toggled_density_when_persistence_fails", Mock_io);
    ("resume_picker.rs", 6436, "raw_ctrl_o_toggles_density_without_typing_into_search", Mock_io);
    ("resume_picker.rs", 6459, "space_appends_to_search_query", Mock_io);
    ("resume_picker.rs", 6486, "ctrl_e_toggles_selected_session_expansion", Mock_io);
    ("resume_picker.rs", 6537, "raw_ctrl_e_toggles_selected_session_expansion", Mock_io);
    ("resume_picker.rs", 6574, "toolbar_renders_sort_and_filter_tabs", Snapshot_golden);
    ("resume_picker.rs", 6609, "toolbar_compacts_on_narrow_width", Pure_semantic);
    ("resume_picker.rs", 6690, "dense_session_snapshot_omits_cwd_in_cwd_filter", Snapshot_golden);
    ("resume_picker.rs", 6704, "dense_session_snapshot_drops_metadata_when_narrow", Snapshot_golden);
    ("resume_picker.rs", 6714, "dense_session_line_prefers_thread_name_over_preview", Pure_semantic);
    ("resume_picker.rs", 6746, "dense_selected_summary_line_uses_full_width_selection_style", Pure_semantic);
    ("resume_picker.rs", 6766, "dense_zebra_summary_line_uses_full_width_background", Pure_semantic);
    ("resume_picker.rs", 6785, "comfortable_zebra_lines_use_full_width_background", Pure_semantic);
    ("resume_picker.rs", 6819, "dense_session_snapshot_uses_no_blank_lines_between_rows", Snapshot_golden);
    ("resume_picker.rs", 6865, "expanded_session_snapshot", Snapshot_golden);
    ("resume_picker.rs", 6940, "narrow_session_snapshot", Snapshot_golden);
    ("resume_picker.rs", 6993, "session_list_more_indicators_snapshot", Snapshot_golden);
    ("resume_picker.rs", 7048, "density_toggle_clears_stale_more_indicator", Pure_semantic);
    ("resume_picker.rs", 7109, "pageless_scrolling_deduplicates_and_keeps_order", Pure_semantic);
    ("resume_picker.rs", 7165, "page_ingestion_globally_sorts_rows_and_preserves_selection", Pure_semantic);
    ("resume_picker.rs", 7238, "ensure_minimum_rows_prefetches_when_underfilled", Pure_semantic);
    ("resume_picker.rs", 7273, "ensure_minimum_rows_does_not_prefetch_when_comfortable_cards_fill_view", Pure_semantic);
    ("resume_picker.rs", 7309, "ensure_minimum_rows_still_prefetches_when_dense_rows_underfill_view", Pure_semantic);
    ("resume_picker.rs", 7346, "list_viewport_width_matches_rendered_list_inset", Pure_semantic);
    ("resume_picker.rs", 7352, "toggle_sort_key_reloads_with_new_sort", Mock_io);
    ("resume_picker.rs", 7395, "default_filter_focus_arrows_reload_with_new_filter", Mock_io);
    ("resume_picker.rs", 7448, "all_filter_can_switch_back_to_cwd_when_cwd_candidate_exists", Mock_io);
    ("resume_picker.rs", 7483, "status_changes_when_directory_filter_is_unavailable", Mock_io);
    ("resume_picker.rs", 7531, "page_navigation_uses_view_rows", Mock_io);
    ("resume_picker.rs", 7612, "page_and_jump_navigation_use_list_keymap", Mock_io);
    ("resume_picker.rs", 7675, "ctrl_c_exits_even_when_cancel_is_remapped_to_ctrl_c", Mock_io);
    ("resume_picker.rs", 7697, "end_jumps_to_last_known_row_and_starts_loading_more", Mock_io);
    ("resume_picker.rs", 7746, "enter_on_row_without_resolvable_thread_id_shows_inline_error", Mock_io);
    ("resume_picker.rs", 7788, "enter_on_pathless_thread_uses_thread_id", Mock_io);
    ("resume_picker.rs", 7833, "app_server_row_keeps_pathless_threads", Pure_semantic);
    ("resume_picker.rs", 7880, "thread_to_transcript_cells_renders_core_message_types", Snapshot_golden);
    ("resume_picker.rs", 7987, "thread_to_transcript_cells_hides_raw_reasoning_when_not_enabled", Pure_semantic);
    ("resume_picker.rs", 8069, "thread_to_transcript_cells_retains_summary_and_raw_reasoning_when_enabled", Pure_semantic);
    ("resume_picker.rs", 8140, "moving_to_last_card_scrolls_when_cards_exceed_viewport", Mock_io);
    ("resume_picker.rs", 8183, "up_from_bottom_keeps_viewport_stable_when_card_remains_visible", Mock_io);
    ("resume_picker.rs", 8226, "up_scrolls_only_after_crossing_top_edge", Mock_io);
    ("resume_picker.rs", 8265, "list_reports_more_rows_above_and_below", Pure_semantic);
    ("resume_picker.rs", 8302, "set_query_loads_until_match_and_respects_scan_cap", Mock_io);
    ("resume_picker.rs", 8453, "paste_appends_to_existing_query", Mock_io);
    ("resume_picker.rs", 8472, "whitespace_only_paste_is_ignored", Mock_io);
    ("resume_picker.rs", 8491, "paste_uses_existing_search_loading_path", Mock_io);
    ("resume_picker.rs", 8529, "esc_with_empty_query_starts_fresh", Mock_io);
    ("resume_picker.rs", 8550, "esc_with_query_clears_search_and_preserves_selected_result", Mock_io);
    ("startup_draft_tests.rs", 70, "new_session_composer_renders_edits_before_thread_start_finishes", Snapshot_golden);
    ("startup_draft_tests.rs", 111, "failed_new_session_drains_queued_enter_before_returning_the_draft", Snapshot_golden);
    ("startup_draft_tests.rs", 147, "new_session_handoff_keeps_delayed_raw_paste_newline", Mock_io);
    ("startup_draft_tests.rs", 187, "startup_draft_renders_full_empty_and_multiline_composer_frames", Snapshot_golden);
    ("startup_draft_tests.rs", 266, "ssh_fallback_renders_inline_startup", Snapshot_golden);
    ("startup_draft_tests.rs", 323, "startup_draft_clears_loading_status_when_starting_fresh", Snapshot_golden);
    ("startup_draft_tests.rs", 412, "first_startup_frame_caps_the_draft_without_resizing_the_viewport", Snapshot_golden);
    ("startup_draft_tests.rs", 486, "startup_draft_hydrates_its_header_without_moving_the_composer", Mock_io);
    ("startup_draft_tests.rs", 520, "startup_draft_preserves_literal_text_without_popups_or_startup_actions", Pure_semantic);
    ("startup_draft_tests.rs", 555, "startup_draft_preserves_control_cancellation_and_forward_deletion", Pure_semantic);
    ("startup_draft_tests.rs", 602, "startup_draft_preserves_multiline_editing_without_submitting", Pure_semantic);
    ("startup_draft_tests.rs", 627, "startup_draft_preserves_non_bracketed_multiline_pastes_without_submitting", Mock_io);
    ("startup_draft_tests.rs", 660, "startup_draft_preserves_deferred_paste_newlines_across_handoff", Mock_io);
    ("startup_draft_tests.rs", 700, "startup_draft_does_not_turn_a_standalone_enter_into_a_newline_at_handoff", Mock_io);
    ("startup_draft_tests.rs", 730, "startup_draft_allows_local_editor_shortcuts_without_startup_actions", Pure_semantic);
    ("startup_draft_tests.rs", 808, "startup_draft_preserves_windows_altgr_text_input", Platform_blocked);
    ("startup_draft_tests.rs", 826, "startup_draft_applies_paste_burst_preferences_without_losing_buffered_input", Mock_io);
    ("startup_draft_tests.rs", 875, "startup_draft_applies_super_editor_keymap_without_inserting_pending_newline", Snapshot_golden);
    ("startup_draft_tests.rs", 955, "startup_draft_waits_for_onboarding_before_accepting_input", Snapshot_golden);
    ("startup_draft_tests.rs", 1037, "startup_draft_allows_cancellation_before_onboarding_appears", Mock_io);
    ("startup_draft_tests.rs", 1055, "startup_draft_waits_for_session_picker_before_accepting_input", Mock_io);
    ("startup_draft_tests.rs", 1095, "startup_draft_allows_cancellation_before_session_picker_appears", Mock_io);
    ("startup_draft_tests.rs", 1111, "startup_draft_flushes_large_event_backlogs_without_submitting_or_retaining_app_events", Mock_io);
    ("startup_draft_tests.rs", 1135, "startup_draft_preserves_large_pastes_without_attaching_images", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 119
  && count Pure_semantic = 45
  && count Mock_io = 49
  && count Render_frame = 0
  && count Snapshot_golden = 24
  && count Platform_blocked = 1
  && skipped_platform_blocked = 1
