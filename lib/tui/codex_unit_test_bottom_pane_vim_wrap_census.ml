(* Unit-test surface, tui support round five B census
   (2026-12-27).  Bottom_pane vim/register/wrapping
   adjacent unclaimed cluster: textarea/vim_commands
   47 + chat_composer/vim_register 22 + textarea/
   wrapping 18 = 87 of the 7,407 denominator.  Checked
   name by name against every prior registered
   codex_unit_test_*census*.ml, the verdicts registry
   and the pin names in every codex_unit_test_*checks
   module: none of the 87 was census-registered
   before (names occur only in the bottom_pane
   classification censuses 720 + 573 and in scenario
   transcription checks, neither of which registered
   them), so gross = net new = 87.  The E/F clusters
   (widgets/markdown/text-render, keymap/terminal/
   theme/statusline) and the claimed list/picker,
   popup/preview/status, composer edit/completion and
   composer history/search clusters are avoided.
   Lion four-way, from the bottom_pane classification
   census: Pure_semantic = A (66), Mock_io = B (1,
   paused-clock count expiry), Snapshot_golden = D
   (19) plus Render_frame (1) counted with D, format
   frozen with state/wording pinned,
   Platform_blocked = C (0 whole tests; one
   cfg(windows) AltGr sub-arm inside
   replace_character is skip-counted, not
   fake-cleared).  Dual caliber: A+B semantic pins
   (67) reported separately from D snapshot entries
   (20), never mixed; 67 + 20 = 87 gross.  Census
   alone does not reduce the residual; executable
   pins live in
   codex_unit_test_bottom_pane_vim_wrap_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/bottom_pane/textarea/vim_commands_tests.rs";
    "src/bottom_pane/chat_composer/vim_register_tests.rs";
    "src/bottom_pane/textarea/wrapping_tests.rs";
  ]

let entries =
  [
    ("vim_commands_tests.rs", 43, "counted_motions_and_multiplied_operators", Pure_semantic);
    ("vim_commands_tests.rs", 137, "bare_count_expires_from_last_digit", Pure_semantic);
    ("vim_commands_tests.rs", 151, "counts_reset_and_keep_zero_and_literal_digits", Pure_semantic);
    ("vim_commands_tests.rs", 208, "counted_edits_repeat_semantically_after_remapping", Pure_semantic);
    ("vim_commands_tests.rs", 220, "replace_character_preserves_normal_mode_and_grapheme_boundaries", Pure_semantic);
    ("vim_commands_tests.rs", 251, "replace_mode_overwrites_graphemes_and_appends_at_line_end", Pure_semantic);
    ("vim_commands_tests.rs", 280, "replace_mode_uses_configured_binding_and_respects_unbinding", Pure_semantic);
    ("vim_commands_tests.rs", 312, "replace_mode_backspace_restores_original_text", Pure_semantic);
    ("vim_commands_tests.rs", 340, "replace_mode_preserves_atomic_attachments", Pure_semantic);
    ("vim_commands_tests.rs", 379, "replace_mode_replays_with_dot", Pure_semantic);
    ("vim_commands_tests.rs", 401, "replace_mode_overwrites_explicit_paste", Pure_semantic);
    ("vim_commands_tests.rs", 413, "repeat_replays_delete_replace_and_complete_change", Pure_semantic);
    ("vim_commands_tests.rs", 431, "repeat_records_pasted_insertions_and_survives_keymap_changes", Pure_semantic);
    ("vim_commands_tests.rs", 450, "repeat_aborts_when_change_motion_cannot_start", Pure_semantic);
    ("vim_commands_tests.rs", 467, "repeat_distinguishes_insert_mode_deletions_from_noops", Pure_semantic);
    ("vim_commands_tests.rs", 492, "repeat_omits_ineffective_deletions_before_inserted_text", Pure_semantic);
    ("vim_commands_tests.rs", 516, "repeat_replays_resolved_insert_actions_after_editor_keymap_changes", Pure_semantic);
    ("vim_commands_tests.rs", 533, "repeat_replays_literal_tab_insertions", Pure_semantic);
    ("vim_commands_tests.rs", 545, "repeat_replays_literal_newlines_with_custom_editor_bindings", Pure_semantic);
    ("vim_commands_tests.rs", 559, "repeat_uses_configured_binding_and_supports_unbinding", Pure_semantic);
    ("vim_commands_tests.rs", 578, "replacing_the_buffer_discards_incomplete_dot_repeat_history", Pure_semantic);
    ("vim_commands_tests.rs", 592, "replace_character_uses_configured_binding_and_supports_unbinding", Pure_semantic);
    ("vim_commands_tests.rs", 611, "change_accepts_word_line_and_repeated_operator_motions", Pure_semantic);
    ("vim_commands_tests.rs", 661, "character_find_is_line_local_and_works_as_operator_motion", Pure_semantic);
    ("vim_commands_tests.rs", 714, "find_and_till_handle_missing_cancelled_and_adjacent_targets", Pure_semantic);
    ("vim_commands_tests.rs", 743, "dot_repeat_replays_character_find_and_buffer_jump_operators", Pure_semantic);
    ("vim_commands_tests.rs", 770, "character_find_never_splits_extended_graphemes", Pure_semantic);
    ("vim_commands_tests.rs", 814, "character_find_and_operator_motion_use_configured_bindings", Pure_semantic);
    ("vim_commands_tests.rs", 834, "uppercase_commands_accept_shift_only_terminal_events", Pure_semantic);
    ("vim_commands_tests.rs", 850, "buffer_jumps_target_first_non_blank_and_support_operators", Pure_semantic);
    ("vim_commands_tests.rs", 879, "pending_replacement_owns_escape_before_turn_interruption", Pure_semantic);
    ("vim_commands_tests.rs", 892, "editor_commands_have_visual_snapshot_coverage", Snapshot_golden);
    ("vim_commands_tests.rs", 916, "dot_repeat_has_visual_snapshot_coverage", Snapshot_golden);
    ("vim_commands_tests.rs", 937, "find_and_navigation_have_visual_snapshot_coverage", Snapshot_golden);
    ("vim_commands_tests.rs", 970, "search_motions_compose_with_operators_and_repeat", Pure_semantic);
    ("vim_commands_tests.rs", 1012, "search_and_toggle_case_preserve_elements_and_graphemes", Pure_semantic);
    ("vim_commands_tests.rs", 1029, "yank_capture_debug_redacts_register_contents", Pure_semantic);
    ("vim_commands_tests.rs", 1037, "linewise_delete_put_restores_a_single_line", Pure_semantic);
    ("vim_commands_tests.rs", 1046, "linewise_put_only_fills_completely_empty_drafts", Pure_semantic);
    ("vim_commands_tests.rs", 1066, "paste_before_respects_register_kind_and_cursor_boundaries", Pure_semantic);
    ("vim_commands_tests.rs", 1108, "linewise_paste_before_places_following_delete_on_first_non_blank", Pure_semantic);
    ("vim_commands_tests.rs", 1124, "linewise_paste_before_renders_cursor_after_indentation", Snapshot_golden);
    ("vim_commands_tests.rs", 1159, "backward_delete_and_substitute_line_reuse_counted_semantic_edits", Pure_semantic);
    ("vim_commands_tests.rs", 1181, "paste_before_and_uppercase_aliases_support_remapping_and_unbinding", Pure_semantic);
    ("vim_commands_tests.rs", 1210, "linewise_register_preserves_selected_final_empty_lines", Pure_semantic);
    ("vim_commands_tests.rs", 1253, "linewise_final_empty_capture_keeps_rich_ranges_and_clears_empty_register", Pure_semantic);
    ("vim_commands_tests.rs", 1273, "linewise_paste_renders_selected_final_empty_line", Snapshot_golden);
    ("vim_register_tests.rs", 39, "yank_and_repeated_paste_create_fresh_rich_objects", Pure_semantic);
    ("vim_register_tests.rs", 71, "deleted_rich_register_survives_clear_and_linewise_paste", Pure_semantic);
    ("vim_register_tests.rs", 97, "composer_handoff_preserves_only_the_live_rich_register", Pure_semantic);
    ("vim_register_tests.rs", 137, "insert_yank_and_dot_preserve_rich_payloads", Pure_semantic);
    ("vim_register_tests.rs", 172, "insert_yank_repeat_keeps_original_text_after_word_deletion", Pure_semantic);
    ("vim_register_tests.rs", 192, "plain_delete_replaces_rich_register", Pure_semantic);
    ("vim_register_tests.rs", 204, "rich_paste_renders_unique_image_and_paste_labels", Snapshot_golden);
    ("vim_register_tests.rs", 220, "replace_yank_inserts_rich_objects_without_stale_character_recovery", Pure_semantic);
    ("vim_register_tests.rs", 250, "equal_length_plain_replace_yank_records_dot", Pure_semantic);
    ("vim_register_tests.rs", 265, "empty_insert_and_replace_yanks_do_not_replay_a_later_register", Pure_semantic);
    ("vim_register_tests.rs", 283, "linewise_rich_paste_preserves_the_cursor_on_the_leading_element", Snapshot_golden);
    ("vim_register_tests.rs", 339, "yank_replaces_selection_without_recording_pointer_edits", Pure_semantic);
    ("vim_register_tests.rs", 372, "normal_dot_clears_pointer_selection_before_each_replay", Pure_semantic);
    ("vim_register_tests.rs", 385, "plain_replace_yank_preserves_previous_backspace_recovery", Pure_semantic);
    ("vim_register_tests.rs", 400, "linewise_rich_put_fills_empty_composer_and_supports_undo_repeat", Snapshot_golden);
    ("vim_register_tests.rs", 427, "counted_rich_delete_is_one_undo_and_repeat_transaction", Snapshot_golden);
    ("vim_register_tests.rs", 454, "count_prefix_does_not_bypass_rich_repeat_reconciliation", Mock_io);
    ("vim_register_tests.rs", 479, "empty_counted_change_enters_insert_and_records_replacement", Snapshot_golden);
    ("vim_register_tests.rs", 501, "counted_change_preserves_rich_lines_and_trailing_blank_line", Pure_semantic);
    ("vim_register_tests.rs", 527, "paste_before_preserves_rich_register_payloads_through_undo_and_repeat", Snapshot_golden);
    ("vim_register_tests.rs", 576, "uppercase_delete_and_substitute_preserve_rich_undo_and_repeat", Pure_semantic);
    ("vim_register_tests.rs", 601, "internal_snapshot_restores_exact_mention_identity", Snapshot_golden);
    ("wrapping_tests.rs", 26, "vertical_navigation_preserves_destination_tab_columns", Render_frame);
    ("wrapping_tests.rs", 39, "mandatory_breaks_keep_distinct_cursor_positions", Snapshot_golden);
    ("wrapping_tests.rs", 80, "visible_prefix_bounds_long_hanging_runs_without_splitting_graphemes", Pure_semantic);
    ("wrapping_tests.rs", 103, "preserves_textwrap_word_boundaries", Pure_semantic);
    ("wrapping_tests.rs", 125, "breakable_unicode_spaces_hang_before_following_words", Pure_semantic);
    ("wrapping_tests.rs", 148, "hanging_spaces_preserve_source_editing_and_visual_navigation", Pure_semantic);
    ("wrapping_tests.rs", 175, "hanging_tabs_keep_cursor_scrolling_and_navigation_aligned", Snapshot_golden);
    ("wrapping_tests.rs", 218, "vertical_navigation_clamps_saved_column_after_resize", Snapshot_golden);
    ("wrapping_tests.rs", 273, "typing_after_eol_spaces_reflows_without_changing_text", Snapshot_golden);
    ("wrapping_tests.rs", 306, "explicit_indentation_and_trailing_spaces_do_not_hang", Pure_semantic);
    ("wrapping_tests.rs", 324, "nonbreaking_spaces_never_hang", Pure_semantic);
    ("wrapping_tests.rs", 333, "prose_wraps_like_the_queued_input_preview", Pure_semantic);
    ("wrapping_tests.rs", 357, "wraps_maximum_length_unbroken_word_in_one_pass", Pure_semantic);
    ("wrapping_tests.rs", 374, "ascii_wrapped_rows_fit_and_preserve_cursor_positions", Pure_semantic);
    ("wrapping_tests.rs", 420, "ambiguous_width_tracks_each_frame_and_the_edited_draft", Snapshot_golden);
    ("wrapping_tests.rs", 467, "masked_rows_follow_measured_cursor_and_wrap_within_the_viewport", Snapshot_golden);
    ("wrapping_tests.rs", 493, "hanging_wide_space_does_not_hide_the_next_widget", Pure_semantic);
    ("wrapping_tests.rs", 527, "measured_draft_uses_original_word_breaks", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 87
  && List.length files = 3
  && count Pure_semantic = 66
  && count Mock_io = 1
  && count Render_frame = 1
  && count Snapshot_golden = 19
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
