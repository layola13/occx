(* Unit-test surface, tui support round seven line B census
   (2026-12-27).  Bottom_pane request-user-input cluster:
   request_user_input/mod.rs 77 + render_tests.rs 2 +
   tests/long_question_tests.rs 10 = 89 gross, all net new,
   checked name by name against COVERAGE.md, every prior
   codex_unit_test_*census*.ml, checks modules and the
   verdicts registry (names occur only in the bottom_pane
   census/tail classification, never pinned).  Lion
   four-way: A pure semantic 50, B mock IO
   18 (channel/timer/pane/paste harness), D snapshot
   golden 21 (format frozen, state/wording
   pinned, never auto-accepted), C platform blocked 0.
   Dual caliber, never mixed: A+B semantic pins
   68 versus D snapshot entries
   21; 68 + 21 = 89.
   Pin/live dual count: executable pins 89, live-loop
   delegation 0 (registered unwired gap).  Census alone
   does not reduce the residual; pins live in
   codex_unit_test_bottom_pane_request_input_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/bottom_pane/request_user_input/mod.rs";
    "src/bottom_pane/request_user_input/render_tests.rs";
    "src/bottom_pane/request_user_input/tests/long_question_tests.rs" ]

let entries =
  [
    ("mod.rs", 1753, "queued_requests_are_fifo", Mock_io);
    ("mod.rs", 1785, "interrupt_discards_queued_requests_and_emits_interrupt", Mock_io);
    ("mod.rs", 1810, "auto_resolution_absent_has_no_timer", Pure_semantic);
    ("mod.rs", 1830, "nonblocking_question_auto_resolves_over_picker_after_typing_delay", Mock_io);
    ("mod.rs", 1865, "nonblocking_question_times_out_during_paste_capture", Mock_io);
    ("mod.rs", 1883, "auto_resolution_hides_timer_during_grace_period", Pure_semantic);
    ("mod.rs", 1914, "auto_resolution_visible_countdown_snapshot", Snapshot_golden);
    ("mod.rs", 1940, "auto_resolution_visible_countdown_is_red", Snapshot_golden);
    ("mod.rs", 1980, "auto_resolution_expiry_emits_empty_answer", Mock_io);
    ("mod.rs", 2009, "auto_resolution_key_interaction_snoozes_timer", Mock_io);
    ("mod.rs", 2036, "auto_resolution_paste_interaction_snoozes_timer", Mock_io);
    ("mod.rs", 2063, "auto_resolution_resets_for_queued_request", Mock_io);
    ("mod.rs", 2124, "resolved_current_request_advances_to_next_same_turn_prompt", Mock_io);
    ("mod.rs", 2163, "resolved_queued_request_removes_only_that_prompt", Mock_io);
    ("mod.rs", 2208, "options_can_submit_empty_when_unanswered", Pure_semantic);
    ("mod.rs", 2229, "enter_commits_default_selection_on_last_option_question", Pure_semantic);
    ("mod.rs", 2248, "enter_commits_default_selection_on_non_last_option_question", Pure_semantic);
    ("mod.rs", 2294, "number_keys_select_and_submit_options_only_after_typing_pauses", Mock_io);
    ("mod.rs", 2344, "numbered_question_waits_for_pending_chord_after_idle_deadline", Mock_io);
    ("mod.rs", 2372, "vim_keys_move_option_selection", Pure_semantic);
    ("mod.rs", 2394, "typing_in_options_does_not_open_notes", Pure_semantic);
    ("mod.rs", 2420, "h_l_move_between_questions_in_options", Pure_semantic);
    ("mod.rs", 2444, "left_right_move_between_questions_in_options", Pure_semantic);
    ("mod.rs", 2468, "horizontal_list_keys_move_between_questions_in_options", Pure_semantic);
    ("mod.rs", 2492, "options_notes_focus_hides_question_navigation_tip", Pure_semantic);
    ("mod.rs", 2529, "freeform_shows_ctrl_p_and_ctrl_n_question_navigation_tip", Pure_semantic);
    ("mod.rs", 2559, "freeform_footer_shows_configured_submit_binding", Pure_semantic);
    ("mod.rs", 2578, "freeform_footer_displays_configured_chords_without_internal_dispatch_keys", Pure_semantic);
    ("mod.rs", 2621, "request_user_input_uses_remapped_interrupt_binding_while_notes_are_visible", Mock_io);
    ("mod.rs", 2655, "tab_opens_notes_when_option_selected", Pure_semantic);
    ("mod.rs", 2674, "switching_to_options_resets_notes_focus_when_notes_hidden", Pure_semantic);
    ("mod.rs", 2698, "switching_from_freeform_with_text_resets_focus_and_keeps_last_option_empty", Pure_semantic);
    ("mod.rs", 2742, "esc_in_notes_mode_without_options_interrupts", Mock_io);
    ("mod.rs", 2759, "esc_in_options_mode_interrupts", Mock_io);
    ("mod.rs", 2776, "esc_in_notes_mode_clears_notes_and_hides_ui", Pure_semantic);
    ("mod.rs", 2804, "esc_in_notes_mode_with_text_clears_notes_and_hides_ui", Pure_semantic);
    ("mod.rs", 2833, "esc_drops_committed_answers", Mock_io);
    ("mod.rs", 2861, "backspace_in_options_clears_selection", Pure_semantic);
    ("mod.rs", 2882, "backspace_on_empty_notes_closes_notes_ui", Pure_semantic);
    ("mod.rs", 2908, "tab_in_notes_clears_notes_and_hides_ui", Pure_semantic);
    ("mod.rs", 2937, "skipped_option_questions_count_as_unanswered", Pure_semantic);
    ("mod.rs", 2951, "highlighted_option_questions_are_unanswered", Pure_semantic);
    ("mod.rs", 2967, "freeform_requires_enter_with_text_to_mark_answered", Pure_semantic);
    ("mod.rs", 2996, "freeform_enter_with_empty_text_is_unanswered", Pure_semantic);
    ("mod.rs", 3019, "freeform_shift_enter_inserts_newline_without_advancing", Pure_semantic);
    ("mod.rs", 3048, "freeform_uses_configured_composer_submit_binding", Pure_semantic);
    ("mod.rs", 3079, "freeform_submit_binding_wins_over_question_navigation", Pure_semantic);
    ("mod.rs", 3110, "freeform_questions_submit_empty_when_empty", Pure_semantic);
    ("mod.rs", 3129, "freeform_draft_is_not_submitted_without_enter", Pure_semantic);
    ("mod.rs", 3152, "freeform_commit_resets_when_draft_changes", Pure_semantic);
    ("mod.rs", 3193, "notes_are_captured_for_selected_option", Pure_semantic);
    ("mod.rs", 3233, "notes_submission_commits_selected_option", Pure_semantic);
    ("mod.rs", 3265, "tab_and_enter_open_notes_for_other_option", Pure_semantic);
    ("mod.rs", 3294, "is_other_adds_none_of_the_above_and_submits_it", Pure_semantic);
    ("mod.rs", 3345, "large_paste_is_preserved_when_switching_questions", Mock_io);
    ("mod.rs", 3373, "pending_paste_placeholder_survives_submission_and_back_navigation", Mock_io);
    ("mod.rs", 3404, "request_user_input_options_snapshot", Snapshot_golden);
    ("mod.rs", 3424, "request_user_input_options_notes_visible_snapshot", Snapshot_golden);
    ("mod.rs", 3447, "request_user_input_tight_height_snapshot", Snapshot_golden);
    ("mod.rs", 3464, "layout_allocates_all_wrapped_options_when_space_allows", Pure_semantic);
    ("mod.rs", 3492, "desired_height_keeps_spacers_and_preferred_options_visible", Pure_semantic);
    ("mod.rs", 3521, "footer_wraps_tips_without_splitting_individual_tips", Pure_semantic);
    ("mod.rs", 3558, "request_user_input_wrapped_options_snapshot", Snapshot_golden);
    ("mod.rs", 3591, "request_user_input_long_option_text_snapshot", Snapshot_golden);
    ("mod.rs", 3611, "selected_long_wrapped_option_stays_visible", Pure_semantic);
    ("mod.rs", 3634, "request_user_input_footer_wrap_snapshot", Snapshot_golden);
    ("mod.rs", 3662, "request_user_input_scroll_options_snapshot", Snapshot_golden);
    ("mod.rs", 3714, "request_user_input_hidden_options_footer_snapshot", Snapshot_golden);
    ("mod.rs", 3766, "wrapped_question_preserves_the_complete_url_destination", Snapshot_golden);
    ("mod.rs", 3807, "request_user_input_freeform_snapshot", Snapshot_golden);
    ("mod.rs", 3824, "request_user_input_freeform_chord_only_submit_snapshot", Snapshot_golden);
    ("mod.rs", 3862, "request_user_input_freeform_remapped_submit_snapshot", Snapshot_golden);
    ("mod.rs", 3882, "request_user_input_freeform_remapped_interrupt_snapshot", Snapshot_golden);
    ("mod.rs", 3902, "request_user_input_multi_question_first_snapshot", Snapshot_golden);
    ("mod.rs", 3925, "request_user_input_multi_question_last_snapshot", Snapshot_golden);
    ("mod.rs", 3949, "request_user_input_unanswered_confirmation_snapshot", Snapshot_golden);
    ("mod.rs", 3975, "options_scroll_while_editing_notes", Pure_semantic);
    ("render_tests.rs", 12, "halfwidth_sound_marks_are_truncated_at_a_grapheme_boundary", Pure_semantic);
    ("render_tests.rs", 22, "halfwidth_sound_marks_are_truncated_and_rendered_at_a_grapheme_boundary", Snapshot_golden);
    ("tests/long_question_tests.rs", 57, "long_question_can_be_read_and_answered_in_a_short_terminal", Snapshot_golden);
    ("tests/long_question_tests.rs", 125, "narrow_question_keeps_page_count_and_paging_hint", Snapshot_golden);
    ("tests/long_question_tests.rs", 159, "paging_yields_to_custom_submit_and_displays_the_fallback", Pure_semantic);
    ("tests/long_question_tests.rs", 176, "resizing_keeps_the_first_visible_line_and_uses_the_new_page_size", Pure_semantic);
    ("tests/long_question_tests.rs", 198, "opening_notes_keeps_the_first_visible_line", Pure_semantic);
    ("tests/long_question_tests.rs", 213, "eight_lines_fit_with_options_and_notes_at_desired_height", Pure_semantic);
    ("tests/long_question_tests.rs", 224, "short_terminal_keeps_typed_notes_and_cursor_visible", Pure_semantic);
    ("tests/long_question_tests.rs", 241, "rewrapping_keeps_the_same_source_text_at_the_top", Pure_semantic);
    ("tests/long_question_tests.rs", 285, "occupied_page_up_variants_use_home_and_end_or_independent_keys", Pure_semantic);
    ("tests/long_question_tests.rs", 306, "one_available_direction_can_cycle_through_the_whole_question", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 89
  && count Pure_semantic = 50
  && count Mock_io = 18
  && count Snapshot_golden = 21
  && count Platform_blocked = 0
  && List.length files = 3
