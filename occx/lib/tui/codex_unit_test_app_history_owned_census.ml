(* Unit-test surface, tui support round 6 line D census
   (2026-12-27).  App/history owned-transcript cluster on
   the round-5 integrated base (registered 4,400, residual
   3,007 of 7,407; worktree fast-forwarded to bfd7481a
   before starting): owned_transcript 37 +
   owned_transcript_input 15 + owned_transcript_browsing 8
   + history_pagination 8 + history_completion 3 +
   native_history 3 + history_ui 4 + history_hydration 4
   + owned_transcript_follow 1 + transcript_selection 2
   = 85 gross, all net new, checked by name against every
   prior codex_unit_test_*census*.ml and the verdicts
   registry.  Lion four-way by primary assertion surface:
   Pure_semantic = A, Mock_io = B (embedded app-server /
   clipboard / fs / terminal harness mocked, order and
   outcome pinned), Snapshot_golden = D (golden format
   frozen, state/wording pinned, never auto-accepted),
   Platform_blocked = C (0; remote/ssh locality is a data
   branch simulated on Linux, nothing skip-counted,
   nothing fake-cleared).  Dual caliber, never mixed:
   A+B semantic pins versus D snapshot entries, counted
   in census_pin below.  Pin/live double count: pins are
   the executable checks in
   codex_unit_test_app_history_owned_checks; live-wired
   count is registered separately in COVERAGE/verdicts
   and is not conflated with the pin count.  Census
   alone does not reduce the residual. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/owned_transcript_tests.rs";
    "src/app/owned_transcript_input_tests.rs";
    "src/app/owned_transcript_browsing_tests.rs";
    "src/app/history_pagination_tests.rs";
    "src/app/history_completion_tests.rs";
    "src/app/native_history_tests.rs";
    "src/app/history_ui_tests.rs";
    "src/app/tests/history_hydration_tests.rs";
    "src/app/owned_transcript_follow_tests.rs";
    "src/app/tests/transcript_selection.rs" ]

let entries =
  [
    ("owned_transcript_tests.rs", 82, "terminal_file_links_require_current_local_thread_metadata", Mock_io);
    ("owned_transcript_tests.rs", 112, "terminal_file_links_recover_on_live_settings_without_recovering_history", Mock_io);
    ("owned_transcript_tests.rs", 173, "external_writer_escape_returns_to_command_center_without_editing", Snapshot_golden);
    ("owned_transcript_tests.rs", 248, "list_spacing_completion_preserves_the_scrolled_reader", Mock_io);
    ("owned_transcript_tests.rs", 292, "older_page_loading_uses_the_status_row_without_moving_content_or_cursor", Snapshot_golden);
    ("owned_transcript_tests.rs", 356, "recap_spacing_belongs_to_the_transcript_tail", Snapshot_golden);
    ("owned_transcript_tests.rs", 419, "shortcut_action_list_leaves_room_for_the_owned_transcript", Snapshot_golden);
    ("owned_transcript_tests.rs", 471, "shortcut_keyboard_fits_in_owned_transcript_at_80x24", Snapshot_golden);
    ("owned_transcript_tests.rs", 516, "owned_transcript_reserves_a_row_above_the_composer", Snapshot_golden);
    ("owned_transcript_tests.rs", 614, "owned_drag_stops_when_focus_or_input_ownership_is_lost", Mock_io);
    ("owned_transcript_tests.rs", 688, "owned_details_keep_the_composer_cursor_and_screen", Snapshot_golden);
    ("owned_transcript_tests.rs", 924, "owned_transcript_keeps_text_out_of_the_pet_columns", Snapshot_golden);
    ("owned_transcript_tests.rs", 999, "owned_details_escape_interrupts_work_without_starting_backtrack", Mock_io);
    ("owned_transcript_tests.rs", 1052, "owned_backtrack_keys_edit_the_selected_prompt_and_restore_compact_view", Mock_io);
    ("owned_transcript_tests.rs", 1112, "cancelling_owned_backtrack_returns_arrow_keys_to_the_composer", Mock_io);
    ("owned_transcript_tests.rs", 1179, "owned_search_and_selection_consume_input_before_composer_and_backtrack", Mock_io);
    ("owned_transcript_tests.rs", 1286, "keyboard_select_mode_preserves_the_draft_and_absorbs_enter_repeat", Mock_io);
    ("owned_transcript_tests.rs", 1361, "inline_select_mode_routes_find_and_returns_to_the_preserved_draft", Mock_io);
    ("owned_transcript_tests.rs", 1420, "inline_transcript_scroll_burst_moves_once_per_input_on_the_next_frame", Mock_io);
    ("owned_transcript_tests.rs", 1503, "inline_scroll_reversal_resumes_following_across_a_prompt_boundary", Mock_io);
    ("owned_transcript_tests.rs", 1543, "inline_transcript_search_draws_and_escape_precedes_backtrack", Mock_io);
    ("owned_transcript_tests.rs", 1624, "find_owns_editor_chords_without_changing_the_composer_draft", Mock_io);
    ("owned_transcript_tests.rs", 1733, "offline_find_closes_before_the_next_ctrl_c_quits", Mock_io);
    ("owned_transcript_tests.rs", 1785, "offline_backtrack_keeps_the_preview_and_draft_without_reverting", Mock_io);
    ("owned_transcript_tests.rs", 1877, "slash_picker_overlays_history_without_moving_the_transcript_or_composer", Snapshot_golden);
    ("owned_transcript_tests.rs", 1996, "double_escape_browses_prompts_without_reverting_and_explains_editing", Snapshot_golden);
    ("owned_transcript_tests.rs", 2067, "find_refreshes_live_details_before_searching_the_first_query", Snapshot_golden);
    ("owned_transcript_tests.rs", 2171, "chat_scroll_keys_move_one_wrapped_row_and_preserve_the_draft", Mock_io);
    ("owned_transcript_tests.rs", 2232, "fullscreen_composer_mouse_copy_and_input_ownership", Snapshot_golden);
    ("owned_transcript_tests.rs", 2433, "user_turn_redraw_handles_terminal_shrink_without_resize_event", Mock_io);
    ("owned_transcript_tests.rs", 2461, "inline_confirmation_preserves_compact_viewport_without_replaying_history", Mock_io);
    ("owned_transcript_tests.rs", 2494, "fullscreen_composer_scrolls_without_moving_caret_or_transcript", Snapshot_golden);
    ("owned_transcript_tests.rs", 2588, "composer_thumbnails_follow_draft_deletion_and_resize", Snapshot_golden);
    ("owned_transcript_tests.rs", 2715, "fullscreen_composer_remote_images_leave_an_editable_prompt_row", Snapshot_golden);
    ("owned_transcript_tests.rs", 2769, "clickable_transcript_foreground_follows_mouse_motion", Snapshot_golden);
    ("owned_transcript_tests.rs", 2914, "link_preview_tracks_repaint_without_mouse_motion", Snapshot_golden);
    ("owned_transcript_tests.rs", 2959, "footer_selection_defers_warning_clicks_and_preserves_the_draft", Snapshot_golden);
    ("owned_transcript_input_tests.rs", 66, "configured_ctrl_space_submit_wins_over_transcript_selection", Mock_io);
    ("owned_transcript_input_tests.rs", 136, "markdown_shortcut_respects_remapped_find_and_explicit_chords", Mock_io);
    ("owned_transcript_input_tests.rs", 198, "default_page_up_still_scrolls_the_transcript", Mock_io);
    ("owned_transcript_input_tests.rs", 297, "plan_menu_allows_transcript_wheel_scrolling_and_keeps_keyboard_ownership", Snapshot_golden);
    ("owned_transcript_input_tests.rs", 396, "plan_menu_allows_transcript_selection_and_copy_but_respects_popup_bounds", Snapshot_golden);
    ("owned_transcript_input_tests.rs", 512, "empty_enter_returns_to_latest_with_contextual_hints", Mock_io);
    ("owned_transcript_input_tests.rs", 612, "submitting_a_draft_from_history_queues_once_and_follows_immediately", Mock_io);
    ("owned_transcript_input_tests.rs", 653, "enter_preserves_search_backtrack_and_modal_ownership_while_scrolled", Mock_io);
    ("owned_transcript_input_tests.rs", 745, "escape_returns_to_latest_without_changing_the_composer_draft", Snapshot_golden);
    ("owned_transcript_input_tests.rs", 817, "raw_multiline_paste_defers_rendering_and_submits_once", Snapshot_golden);
    ("owned_transcript_input_tests.rs", 900, "slash_popup_paints_pending_text_and_selection_together", Mock_io);
    ("owned_transcript_input_tests.rs", 938, "external_editor_waits_for_pending_character_before_handoff", Mock_io);
    ("owned_transcript_input_tests.rs", 970, "accepted_find_defers_paste_rendering_but_keeps_enter", Mock_io);
    ("owned_transcript_input_tests.rs", 1034, "composer_paste_releases_selection_and_retains_normal_cursor_movement", Mock_io);
    ("owned_transcript_input_tests.rs", 1082, "modified_arrows_and_editor_chords_resume_composer_movement", Mock_io);
    ("owned_transcript_browsing_tests.rs", 10, "provider_error_escape_opens_resume_picker", Mock_io);
    ("owned_transcript_browsing_tests.rs", 87, "escape_restores_reading_origin_after_details_navigation_and_resize", Mock_io);
    ("owned_transcript_browsing_tests.rs", 165, "browsing_search_and_selection_consume_escape_before_mode_exit", Mock_io);
    ("owned_transcript_browsing_tests.rs", 220, "browsing_footer_adapts_to_width", Snapshot_golden);
    ("owned_transcript_browsing_tests.rs", 283, "inline_browsing_is_compact_and_escape_restores_the_existing_overlay", Mock_io);
    ("owned_transcript_browsing_tests.rs", 320, "browsing_details_use_the_remapped_chord_without_cancelling_preview", Mock_io);
    ("owned_transcript_browsing_tests.rs", 429, "browsing_requires_fresh_escape_presses_and_ignores_confirmation_repeats", Mock_io);
    ("owned_transcript_browsing_tests.rs", 552, "browsing_arrows_and_vim_keys_navigate_without_editing_the_draft", Mock_io);
    ("history_pagination_tests.rs", 38, "overlapping_history_keeps_live_turn_state_and_newer_items", Pure_semantic);
    ("history_pagination_tests.rs", 69, "owned_paged_yank_only_copies_for_the_focused_thread", Mock_io);
    ("history_pagination_tests.rs", 119, "fork_lineage_stays_before_repeated_older_history_pages", Snapshot_golden);
    ("history_pagination_tests.rs", 158, "repeated_prompt_matching_removes_only_the_hidden_occurrence", Pure_semantic);
    ("history_pagination_tests.rs", 170, "resume_places_interruption_before_searches_split_across_pages", Mock_io);
    ("history_pagination_tests.rs", 230, "generated_image_from_an_older_page_follows_its_answer", Mock_io);
    ("history_pagination_tests.rs", 315, "hidden_last_item_keeps_turn_groups_and_completion_boundaries", Mock_io);
    ("history_pagination_tests.rs", 420, "browsing_waits_for_a_prompt_outside_the_initial_history_window", Mock_io);
    ("history_completion_tests.rs", 41, "split_turn_only_completes_on_the_page_with_its_last_item", Pure_semantic);
    ("history_completion_tests.rs", 58, "multiple_turns_keep_item_groups_and_completion_order", Pure_semantic);
    ("history_completion_tests.rs", 79, "itemless_interruptions_keep_their_position_on_the_owning_page", Pure_semantic);
    ("native_history_tests.rs", 8, "quota_warnings_are_emitted_once_and_survive_native_replay", Snapshot_golden);
    ("native_history_tests.rs", 48, "mcp_tool_call_progress_stays_visible_above_the_active_command", Snapshot_golden);
    ("native_history_tests.rs", 103, "settled_tool_precedes_queued_output_and_is_not_emitted_twice", Snapshot_golden);
    ("history_ui_tests.rs", 10, "desktop_thread_opened_history_snapshot", Snapshot_golden);
    ("history_ui_tests.rs", 20, "desktop_thread_open_error_history_snapshot", Snapshot_golden);
    ("history_ui_tests.rs", 36, "viewed_image_links_follow_workspace_locality", Mock_io);
    ("history_ui_tests.rs", 76, "owned_clear_resets_navigation_and_retains_one_fresh_header", Mock_io);
    ("history_hydration_tests.rs", 123, "history_hydration_metadata_tracks_missing_turns_and_stale_completions_keep_new_request", Mock_io);
    ("history_hydration_tests.rs", 269, "history_hydration_archived_retry_uses_first_attempt_runtime_settings", Mock_io);
    ("history_hydration_tests.rs", 358, "incomplete_history_blocks_transcript_copy_save_and_replacement", Snapshot_golden);
    ("history_hydration_tests.rs", 497, "cloud_complete_transcript_includes_error_from_an_older_zero_item_turn", Snapshot_golden);
    ("owned_transcript_follow_tests.rs", 10, "follow_control_click_preserves_draft_caret_and_composer_geometry", Snapshot_golden);
    ("transcript_selection.rs", 7, "text_selection_temporarily_replaces_the_rendered_backtrack_highlight", Mock_io);
    ("transcript_selection.rs", 99, "offline_selection_reserves_keys_and_preserves_draft_and_backtrack_state", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 5
  && count Mock_io = 48
  && count Render_frame = 0
  && count Snapshot_golden = 32
  && count Platform_blocked = 0
