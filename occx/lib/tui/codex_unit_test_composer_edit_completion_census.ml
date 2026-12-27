(* Unit-test surface, tui support round two B expansion
   census (cli line supporting tui, 2026-12-27).
   Bottom-pane composer edit/completion cluster:
   chat_composer/completion_target_tests 13 +
   edit_history_tests 45 + paste_tests 12 +
   slash_argument_tests 17 = 87 of the 7,407
   denominator.  These four files were classified but
   left unpinned by the bottom_pane census (720) and
   carry no verdict cluster in any earlier round, and
   none of the 87 names appears in any other census;
   list_picker_selection files are disjoint.  Gross =
   net new before blocked deduction.
   Lion four-way: Pure_semantic = A (56), Mock_io = B
   (13, tempdir/image/channel/timing harness mocked),
   Snapshot_golden = D (17, golden format frozen,
   state/wording pinned), Render_frame = 0,
   Platform_blocked = C (1: cfg(windows) AltGr
   delete-word arm, skip-counted on this Linux host,
   never fake-cleared; the cfg(unix) fifo/oversized
   arms run here).  Dual caliber: A+B semantic pins
   (69) reported separately from D snapshot entries
   (17); 69 + 17 + 1 blocked = 87 gross, net
   registered 86.  Census alone does not reduce the
   residual; executable pins live in
   codex_unit_test_composer_edit_completion_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/bottom_pane/chat_composer/completion_target_tests.rs";
    "src/bottom_pane/chat_composer/edit_history_tests.rs";
    "src/bottom_pane/chat_composer/paste_tests.rs";
    "src/bottom_pane/chat_composer/slash_argument_tests.rs";
  ]

let entries =
  [
    ("completion_target_tests.rs", 5, "current_prefixed_token_affinity_does_not_cross_line_break", Pure_semantic);
    ("completion_target_tests.rs", 24, "current_prefixed_token_affinity_does_not_cross_separator_before_plain_text", Pure_semantic);
    ("completion_target_tests.rs", 38, "current_prefixed_token_prefers_right_after_adjacent_target", Pure_semantic);
    ("completion_target_tests.rs", 55, "current_prefixed_token_prefers_right_at_token_start", Pure_semantic);
    ("completion_target_tests.rs", 69, "current_prefixed_token_falls_back_from_bound_at_token_on_right", Pure_semantic);
    ("completion_target_tests.rs", 84, "current_prefixed_token_falls_back_from_bound_dollar_suffix_on_right", Pure_semantic);
    ("completion_target_tests.rs", 102, "current_prefixed_token_targets_later_segment_between_bound_elements", Pure_semantic);
    ("completion_target_tests.rs", 121, "current_prefixed_token_bounds_right_candidate_before_bound_element", Pure_semantic);
    ("completion_target_tests.rs", 137, "current_prefixed_token_stops_before_overlapping_element", Pure_semantic);
    ("completion_target_tests.rs", 153, "current_prefixed_token_stops_at_trailing_space_before_line_break", Pure_semantic);
    ("completion_target_tests.rs", 166, "current_prefixed_token_keeps_nested_dollar_prefix_in_same_token", Pure_semantic);
    ("completion_target_tests.rs", 179, "typed_qualified_suffix_preserves_bound_plain_mention", Pure_semantic);
    ("completion_target_tests.rs", 198, "dollar_query_classifies_shell_and_skill_syntax", Pure_semantic);
    ("edit_history_tests.rs", 53, "only_a_shell_prefix_cancels_an_implicit_paste", Pure_semantic);
    ("edit_history_tests.rs", 66, "undo_and_redo_group_complete_vim_edits", Pure_semantic);
    ("edit_history_tests.rs", 100, "recovered_answers_undo_as_one_vim_edit", Snapshot_golden);
    ("edit_history_tests.rs", 210, "undo_preserves_repeat_and_pending_operator_bindings", Pure_semantic);
    ("edit_history_tests.rs", 226, "undo_and_redo_preserve_confirmed_vim_search", Pure_semantic);
    ("edit_history_tests.rs", 251, "externally_canceled_search_operator_finishes_the_undo_transaction", Pure_semantic);
    ("edit_history_tests.rs", 262, "normal_mode_explicit_paste_is_its_own_edit_and_replaces_stale_redo", Pure_semantic);
    ("edit_history_tests.rs", 285, "normal_mode_direct_insert_and_image_attachment_are_undoable", Pure_semantic);
    ("edit_history_tests.rs", 317, "deleting_a_selected_remote_image_is_one_undoable_vim_edit", Pure_semantic);
    ("edit_history_tests.rs", 339, "direct_edits_join_the_active_vim_insert_transaction", Pure_semantic);
    ("edit_history_tests.rs", 356, "vim_search_query_paste_does_not_invalidate_draft_redo", Pure_semantic);
    ("edit_history_tests.rs", 373, "vim_redo_keeps_its_binding_when_history_is_empty", Snapshot_golden);
    ("edit_history_tests.rs", 418, "ctrl_r_searches_history_in_insert_and_non_vim_modes", Pure_semantic);
    ("edit_history_tests.rs", 432, "removing_the_shell_prefix_is_its_own_undoable_edit", Pure_semantic);
    ("edit_history_tests.rs", 445, "canceled_reverse_history_preview_preserves_vim_undo_and_repeat", Pure_semantic);
    ("edit_history_tests.rs", 470, "canceled_history_preview_preserves_active_vim_commands", Pure_semantic);
    ("edit_history_tests.rs", 500, "accepted_reverse_history_preview_starts_a_fresh_vim_edit_history", Pure_semantic);
    ("edit_history_tests.rs", 516, "undo_and_redo_use_configured_bindings_and_support_unbinding", Pure_semantic);
    ("edit_history_tests.rs", 586, "undo_and_redo_restore_deleted_large_paste_payload", Pure_semantic);
    ("edit_history_tests.rs", 609, "undo_and_redo_restore_deleted_image_attachment", Pure_semantic);
    ("edit_history_tests.rs", 639, "vim_replace_yank_preserves_existing_image_and_recovers_atomically", Pure_semantic);
    ("edit_history_tests.rs", 658, "find_jump_and_search_navigation_never_snapshot_the_draft", Pure_semantic);
    ("edit_history_tests.rs", 708, "vim_replace_preserves_slash_completion_and_dispatch", Mock_io);
    ("edit_history_tests.rs", 718, "vim_replace_backspace_restores_characters_in_new_slash_element", Snapshot_golden);
    ("edit_history_tests.rs", 742, "vim_replace_delete_backward_restores_characters_hidden_by_prompt_prefixes", Pure_semantic);
    ("edit_history_tests.rs", 753, "vim_editing_modes_use_the_same_large_and_image_paste_handling", Mock_io);
    ("edit_history_tests.rs", 785, "vim_replace_paste_bursts_preserve_overwritten_text_and_repeat", Pure_semantic);
    ("edit_history_tests.rs", 804, "vim_replace_completion_preserves_suffix", Snapshot_golden);
    ("edit_history_tests.rs", 836, "external_editor_import_preserves_replace_backspace_recovery", Pure_semantic);
    ("edit_history_tests.rs", 854, "repeated_deletion_leaves_exposed_bang_literal", Snapshot_golden);
    ("edit_history_tests.rs", 868, "cancelled_history_search_preserves_literal_bang_draft", Snapshot_golden);
    ("edit_history_tests.rs", 890, "editor_actions_insert_shell_prefixes", Pure_semantic);
    ("edit_history_tests.rs", 917, "ordinary_composer_undo_redo_restores_grouped_typing_and_paste", Snapshot_golden);
    ("edit_history_tests.rs", 972, "detected_paste_is_separate_from_preceding_typing", Snapshot_golden);
    ("edit_history_tests.rs", 1032, "deferred_command_preserves_undo_until_consumed", Pure_semantic);
    ("edit_history_tests.rs", 1046, "disabling_ordinary_undo_discards_vim_redo_on_mode_change", Pure_semantic);
    ("edit_history_tests.rs", 1061, "altgr_delete_word_is_an_undoable_deletion", Platform_blocked);
    ("edit_history_tests.rs", 1075, "vim_put_keeps_an_exposed_bang_literal_on_submission", Pure_semantic);
    ("edit_history_tests.rs", 1094, "linewise_put_fills_empty_composer_and_supports_undo_repeat", Snapshot_golden);
    ("edit_history_tests.rs", 1117, "vim_put_preserves_recalled_literal_slash", Pure_semantic);
    ("edit_history_tests.rs", 1142, "paste_before_keeps_a_literal_slash_when_later_exposed", Pure_semantic);
    ("edit_history_tests.rs", 1156, "expired_count_before_undo_preserves_redo_after_movement", Mock_io);
    ("edit_history_tests.rs", 1167, "shell_prefix_backspace_cancels_bare_count", Pure_semantic);
    ("edit_history_tests.rs", 1177, "explicit_paste_cancels_bare_count_and_keeps_undo_separate", Pure_semantic);
    ("edit_history_tests.rs", 1190, "zero_bound_to_repeat_still_extends_decimal_counts", Pure_semantic);
    ("paste_tests.rs", 13, "pasting_fifo_path_keeps_it_editable", Snapshot_golden);
    ("paste_tests.rs", 33, "paste_burst_keeps_newlines_after_short_unicode_and_flushed_lines", Snapshot_golden);
    ("paste_tests.rs", 66, "paste_burst_tabs_preserve_multiline_draft", Snapshot_golden);
    ("paste_tests.rs", 119, "paste_burst_tabs_refresh_idle_timeout", Pure_semantic);
    ("paste_tests.rs", 141, "paste_burst_tab_does_not_accept_a_completion", Pure_semantic);
    ("paste_tests.rs", 163, "paste_burst_expired_before_tab_still_queues", Pure_semantic);
    ("paste_tests.rs", 185, "paste_burst_modified_queue_binding_still_dispatches", Pure_semantic);
    ("paste_tests.rs", 206, "pasting_filepath_attaches_image", Mock_io);
    ("paste_tests.rs", 237, "pasting_relative_image_paths_preserves_shell_escaping", Snapshot_golden);
    ("paste_tests.rs", 298, "pasting_invalid_image_paths_keeps_the_exact_text", Mock_io);
    ("paste_tests.rs", 341, "oversized_pasted_image_reports_error_without_copying", Snapshot_golden);
    ("paste_tests.rs", 381, "burst_paste_fast_small_buffers_and_flushes_on_stop", Pure_semantic);
    ("slash_argument_tests.rs", 11, "slash_argument_completion_and_dismissal", Snapshot_golden);
    ("slash_argument_tests.rs", 48, "removing_the_recalled_slash_enables_the_exposed_command", Mock_io);
    ("slash_argument_tests.rs", 67, "slash_argument_completion_preserves_tail_and_enter_submits_literal", Mock_io);
    ("slash_argument_tests.rs", 88, "slash_mcp_login_opens_before_names_arrive", Snapshot_golden);
    ("slash_argument_tests.rs", 147, "slash_mcp_login_empty_and_stale_results_do_not_dismiss_or_reopen_picker", Mock_io);
    ("slash_argument_tests.rs", 177, "slash_mcp_login_scope_change_rejects_old_names_and_preserves_settings", Pure_semantic);
    ("slash_argument_tests.rs", 218, "slash_argument_popup_gives_modified_down_to_submit_binding", Mock_io);
    ("slash_argument_tests.rs", 237, "slash_argument_respects_catalog_and_unavailable_thread", Pure_semantic);
    ("slash_argument_tests.rs", 272, "named_settings_complete_names_and_both_value_forms", Pure_semantic);
    ("slash_argument_tests.rs", 297, "named_setting_completion_preserves_tail_and_respects_shell_context", Mock_io);
    ("slash_argument_tests.rs", 375, "named_setting_popup_snapshot", Snapshot_golden);
    ("slash_argument_tests.rs", 392, "slash_argument_acceptance_revalidates_the_draft", Mock_io);
    ("slash_argument_tests.rs", 419, "slash_argument_revalidates_restricted_mode_before_acceptance_and_redraw", Pure_semantic);
    ("slash_argument_tests.rs", 436, "slash_argument_respects_parent_owned_policy_before_acceptance", Mock_io);
    ("slash_argument_tests.rs", 455, "slash_argument_restricted_completion_retains_single_line_recovery_semantics", Pure_semantic);
    ("slash_argument_tests.rs", 470, "parent_owned_unavailable_thread_retains_argument_recovery", Mock_io);
    ("slash_argument_tests.rs", 491, "slash_tab_completion_moves_cursor_to_end", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 87
  && List.length files = 4
  && count Pure_semantic = 56
  && count Mock_io = 13
  && count Render_frame = 0
  && count Snapshot_golden = 17
  && count Platform_blocked = 1
  && skipped_platform_blocked = 1
