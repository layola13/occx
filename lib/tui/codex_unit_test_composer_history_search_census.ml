(* Unit-test surface, tui support round four B census
   (2026-12-27).  Bottom_pane composer/history/search
   adjacent unclaimed cluster, avoiding the claimed
   list/picker, popup/preview/status and composer
   edit/completion clusters: agents_navigation 10 +
   blockquote_paste 3 + embedded_input 3 + footer_state
   (find) 3 + history_search 11 + history_search_paste 6
   + mouse 7 + reconnect 22 + vim_search 4 +
   chat_composer_enter 3 + search_batch 5 +
   chat_composer_history 9 = 86 of the 7,407 denominator.
   Checked name by name against every prior
   codex_unit_test_*census*.ml, the verdicts registry and
   codex_unit_test_bottom_pane_checks: the 17 names in
   these files already registered by the bottom_pane
   round (parent-owned 2, blockquote 4, plain-text 1,
   history_search 8, history 2) are excluded, and no
   remaining name appears in any other census or verdict
   cluster, so gross = net new = 86.  Names occur only in
   the bottom_pane classification census (720) and in
   scenario-transcription checks modules, neither of
   which census-registered them.  Lion four-way:
   Pure_semantic = A (44), Mock_io = B (12,
   channel/timer/tempdir-image/clipboard harness mocked),
   Snapshot_golden = D (30, incl. 9 render-frame entries
   pinned on state/wording, golden format frozen),
   Render_frame = 0, Platform_blocked = C (0; no cfg
   windows/macos arm in these files, nothing
   skip-counted, nothing fake-cleared).  Dual caliber:
   A+B semantic pins (56) reported separately from D
   snapshot entries (30), never mixed; 56 + 30 = 86
   gross.  Census alone does not reduce the residual;
   executable pins live in
   codex_unit_test_composer_history_search_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/bottom_pane/chat_composer/agents_navigation_tests.rs";
    "src/bottom_pane/chat_composer/blockquote_paste_tests.rs";
    "src/bottom_pane/chat_composer/embedded_input_tests.rs";
    "src/bottom_pane/chat_composer/footer_state_tests.rs";
    "src/bottom_pane/chat_composer/history_search.rs";
    "src/bottom_pane/chat_composer/history_search_paste_tests.rs";
    "src/bottom_pane/chat_composer/mouse_tests.rs";
    "src/bottom_pane/chat_composer/reconnect_tests.rs";
    "src/bottom_pane/chat_composer/vim_search_tests.rs";
    "src/bottom_pane/chat_composer_enter_tests.rs";
    "src/bottom_pane/chat_composer_history/search_batch_tests.rs";
    "src/bottom_pane/chat_composer_history.rs";
  ]

let entries =
  [
    ("agents_navigation_tests.rs", 64, "left_navigates_only_from_an_empty_prompt", Pure_semantic);
    ("agents_navigation_tests.rs", 90, "left_respects_attachments_pastes_and_other_input_surfaces", Pure_semantic);
    ("agents_navigation_tests.rs", 114, "agents_navigation_hint_snapshots", Snapshot_golden);
    ("agents_navigation_tests.rs", 146, "left_respects_editor_and_edit_history_remaps", Pure_semantic);
    ("agents_navigation_tests.rs", 181, "text_entry_keeps_ctrl_b_in_the_editor", Pure_semantic);
    ("agents_navigation_tests.rs", 193, "vim_h_opens_agents_only_from_empty_normal_mode", Pure_semantic);
    ("agents_navigation_tests.rs", 225, "vim_horizontal_agents_navigation_respects_remaps", Pure_semantic);
    ("agents_navigation_tests.rs", 243, "vim_navigation_yields_to_shell_entry", Pure_semantic);
    ("agents_navigation_tests.rs", 256, "vim_h_preserves_configured_composer_shortcut", Pure_semantic);
    ("agents_navigation_tests.rs", 269, "read_only_vim_navigation_preserves_arrow_and_motion_remaps", Pure_semantic);
    ("blockquote_paste_tests.rs", 81, "blockquote_paste_rendered", Snapshot_golden);
    ("blockquote_paste_tests.rs", 95, "blockquote_paste_replacing_selected_prefix_stays_literal", Snapshot_golden);
    ("blockquote_paste_tests.rs", 135, "blockquote_paste_embedded_answer_rendered", Snapshot_golden);
    ("embedded_input_tests.rs", 31, "buffered_typing_survives_vim_changes_and_cancellation", Pure_semantic);
    ("embedded_input_tests.rs", 45, "paste_enter_retains_a_one_character_first_line", Pure_semantic);
    ("embedded_input_tests.rs", 53, "embedded_composer_shows_validation_error_without_losing_draft", Snapshot_golden);
    ("footer_state_tests.rs", 61, "retained_command_suggestions_yield_paint_and_cursor_to_find", Snapshot_golden);
    ("footer_state_tests.rs", 109, "copying_from_find_preserves_the_query_above_selection_feedback", Snapshot_golden);
    ("footer_state_tests.rs", 133, "interactive_query_keeps_focus_over_underlying_hints_but_empty_override_wins", Snapshot_golden);
    ("history_search.rs", 570, "vim_normal_j_k_navigate_history_at_history_boundaries", Pure_semantic);
    ("history_search.rs", 618, "remapped_vim_normal_history_navigation_does_not_fall_back_to_j_k", Pure_semantic);
    ("history_search.rs", 656, "vim_normal_j_k_fall_back_to_multiline_cursor_movement", Pure_semantic);
    ("history_search.rs", 681, "vim_normal_operator_motion_does_not_navigate_history", Pure_semantic);
    ("history_search.rs", 737, "unavailable_history_search_restores_idle_draft", Pure_semantic);
    ("history_search.rs", 782, "history_search_match_ranges_preserve_unicode_boundaries", Pure_semantic);
    ("history_search.rs", 844, "vim_normal_history_search_preview_places_cursor_on_last_char", Pure_semantic);
    ("history_search.rs", 930, "history_search_footer_action_hints_are_emphasized", Pure_semantic);
    ("history_search.rs", 1007, "history_search_highlights_matches_until_accepted", Snapshot_golden);
    ("history_search.rs", 1183, "history_search_flushes_pending_first_char_before_snapshot", Pure_semantic);
    ("history_search.rs", 1211, "history_search_flushes_buffered_paste_before_snapshot", Pure_semantic);
    ("history_search_paste_tests.rs", 45, "history_search_paste_appends_query_and_accepts_match", Snapshot_golden);
    ("history_search_paste_tests.rs", 82, "history_search_large_paste_clamps_cursor", Snapshot_golden);
    ("history_search_paste_tests.rs", 100, "history_search_empty_paste_preserves_selected_match", Snapshot_golden);
    ("history_search_paste_tests.rs", 120, "history_search_paste_shows_separators_and_matches_original_query", Snapshot_golden);
    ("history_search_paste_tests.rs", 157, "history_search_paste_preserves_original_draft_on_miss_and_cancel", Snapshot_golden);
    ("history_search_paste_tests.rs", 185, "history_search_paste_uses_full_sanitized_text", Mock_io);
    ("mouse_tests.rs", 23, "composer_mouse_edits_flush_typing_and_reconcile_placeholders", Snapshot_golden);
    ("mouse_tests.rs", 61, "recovery_keeps_unselected_text_after_a_held_replace_key", Snapshot_golden);
    ("mouse_tests.rs", 91, "backspace_deletes_a_body_selection_before_an_absorbed_prefix", Snapshot_golden);
    ("mouse_tests.rs", 114, "selected_text_navigation_does_not_recall_history_or_select_images", Snapshot_golden);
    ("mouse_tests.rs", 165, "right_click_copy_uses_the_refreshed_editor_bounds", Snapshot_golden);
    ("mouse_tests.rs", 243, "selection_release_copies_and_keeps_the_editable_selection", Snapshot_golden);
    ("mouse_tests.rs", 301, "selection_release_reports_only_clipboard_result", Snapshot_golden);
    ("reconnect_tests.rs", 9, "draft_handoff_preserves_newline_after_short_unicode_prefix", Snapshot_golden);
    ("reconnect_tests.rs", 30, "handoff_edit_discards_stale_command_before_ordinary_enter", Mock_io);
    ("reconnect_tests.rs", 59, "offline_delete_reveals_the_edited_row_without_moving_the_caret", Snapshot_golden);
    ("reconnect_tests.rs", 115, "reconnect_expands_pastes_preserving_images_and_cursor", Pure_semantic);
    ("reconnect_tests.rs", 146, "reconnect_edit_removes_deleted_attachment_and_paste_metadata", Pure_semantic);
    ("reconnect_tests.rs", 162, "reconnect_edit_cancels_history_preview_without_losing_original_draft", Pure_semantic);
    ("reconnect_tests.rs", 179, "unavailable_thread_dispatches_recovery_and_local_commands", Mock_io);
    ("reconnect_tests.rs", 233, "unavailable_thread_accepts_highlighted_recovery_completion", Snapshot_golden);
    ("reconnect_tests.rs", 300, "unavailable_thread_vim_escape_and_search_keep_popup_closed", Pure_semantic);
    ("reconnect_tests.rs", 329, "disconnected_vim_submit_after_escape_dispatches_the_complete_command", Mock_io);
    ("reconnect_tests.rs", 346, "disconnected_menu_keeps_its_selection_across_redraws_and_restores_the_catalog", Snapshot_golden);
    ("reconnect_tests.rs", 393, "disconnected_popup_never_retargets_export_to_exit", Mock_io);
    ("reconnect_tests.rs", 422, "disconnected_popup_does_not_submit_the_draft_when_the_cursor_splits_the_name", Mock_io);
    ("reconnect_tests.rs", 449, "disconnected_popup_requires_navigation_when_the_selection_disappears", Mock_io);
    ("reconnect_tests.rs", 473, "disconnected_input_dispatches_local_config_command", Mock_io);
    ("reconnect_tests.rs", 493, "unavailable_thread_dispatches_inline_commands_with_configured_submit_key", Mock_io);
    ("reconnect_tests.rs", 520, "restricted_input_preserves_blocked_drafts_and_attachments", Pure_semantic);
    ("reconnect_tests.rs", 579, "unavailable_thread_expands_pasted_commands_without_dispatching", Pure_semantic);
    ("reconnect_tests.rs", 595, "disconnected_edit_invalidates_ordinary_redo", Pure_semantic);
    ("reconnect_tests.rs", 608, "disconnected_completion_checks_the_full_command_and_task_state", Mock_io);
    ("reconnect_tests.rs", 629, "disconnected_mid_token_keeps_arguments_and_dispatches_literal_aliases", Mock_io);
    ("reconnect_tests.rs", 654, "disconnected_shutdown_prefix_requires_completion_before_submit", Mock_io);
    ("vim_search_tests.rs", 15, "fresh_vim_draft_records_typing_after_submission", Snapshot_golden);
    ("vim_search_tests.rs", 40, "backspace_cancels_empty_vim_search", Snapshot_golden);
    ("vim_search_tests.rs", 73, "vim_search_query_edits_and_paste_preserve_the_draft", Snapshot_golden);
    ("vim_search_tests.rs", 115, "empty_vim_normal_slash_opens_commands", Snapshot_golden);
    ("chat_composer_enter_tests.rs", 15, "enter_expires_paste_state_without_a_ui_tick", Pure_semantic);
    ("chat_composer_enter_tests.rs", 58, "slow_first_draw_keeps_a_queued_paste_newline_and_later_enter_submits", Pure_semantic);
    ("chat_composer_enter_tests.rs", 87, "plain_enter_submits_expired_vim_insert_input", Snapshot_golden);
    ("search_batch_tests.rs", 84, "search_batch_late_data_is_cache_only_after_cancel_or_query_edit", Pure_semantic);
    ("search_batch_tests.rs", 150, "search_batch_rejects_stale_thread_and_log_metadata", Pure_semantic);
    ("search_batch_tests.rs", 178, "search_batch_read_failure_stops_after_bounded_retries", Pure_semantic);
    ("search_batch_tests.rs", 216, "search_batch_match_preserves_cursor_for_next_older_search", Pure_semantic);
    ("search_batch_tests.rs", 268, "search_batch_absent_1024_uses_one_single_and_eight_batches", Pure_semantic);
    ("chat_composer_history.rs", 1051, "initial_metadata_preserves_startup_history_but_session_changes_clear_it", Pure_semantic);
    ("chat_composer_history.rs", 1075, "persistent_restore_gates_at_mentions", Pure_semantic);
    ("chat_composer_history.rs", 1150, "navigation_with_async_fetch", Pure_semantic);
    ("chat_composer_history.rs", 1301, "repeated_boundary_search_does_not_refetch_persistent_history", Pure_semantic);
    ("chat_composer_history.rs", 1380, "search_fetches_persistent_history_until_match", Pure_semantic);
    ("chat_composer_history.rs", 1445, "search_skips_duplicate_persistent_matches", Pure_semantic);
    ("chat_composer_history.rs", 1535, "search_is_case_insensitive_and_empty_query_finds_latest", Pure_semantic);
    ("chat_composer_history.rs", 1563, "reset_navigation_resets_cursor", Pure_semantic);
    ("chat_composer_history.rs", 1596, "should_handle_navigation_when_cursor_is_at_line_boundaries", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 86
  && List.length files = 12
  && count Pure_semantic = 44
  && count Mock_io = 12
  && count Render_frame = 0
  && count Snapshot_golden = 30
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
