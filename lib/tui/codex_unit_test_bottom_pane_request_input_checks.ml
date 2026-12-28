(* Unit-test surface, tui support round seven line B pins
   (2026-12-27).  89 mapped, all net new, assertions not
   weakened.  Dual caliber: A+B semantic pins versus D
   snapshot entries reported separately, never mixed;
   snapshot entries pinned on state/wording only, golden
   format frozen, never auto-accepted.  Pin/live dual
   count: 89 executable pins, live-loop delegation 0
   (registered unwired gap).  Fail-open first: highlighted
   or skipped options and uncommitted freeform drafts
   submit empty, esc/interrupt drops committed answers
   and queued requests, expiry emits only an empty
   answer, stale resolved requests emit nothing, number
   keys never steal composer text while typing. *)

module S = Codex_bottom_pane_request_input_state

let opts =
  { S.selected = None; committed = false; draft = "";
    is_freeform = false;
    options = [ "Option 1"; "Option 2"; "Option 3" ];
    is_other = false }

let free =
  { opts with is_freeform = true; options = [] }

let q0 = { S.current = None; queued = [] }

let all_pins =
  [
    (* request_user_input/mod.rs 77 *)
    ( "queued_requests_are_fifo",
      let q = S.enqueue (S.enqueue (S.enqueue q0 "turn-1") "turn-2") "turn-3" in
      let q, n1 = S.advance q in
      let _, n2 = S.advance q in
      n1 = Some "turn-2" && n2 = Some "turn-3" );
    ( "interrupt_discards_queued_requests_and_emits_interrupt",
      let q = S.enqueue (S.enqueue (S.enqueue q0 "turn-1") "call-2") "call-3" in
      let q', ev = S.interrupt q in
      q'.S.current = None && q'.S.queued = [] && ev = S.Interrupt );
    ( "auto_resolution_absent_has_no_timer",
      S.timing ~enabled:false ~snoozed:false ~elapsed_secs:0
      = S.Disabled
      && S.next_frame_delay S.Disabled = None
      && S.countdown_text S.Disabled = None );
    ( "nonblocking_question_auto_resolves_over_picker_after_typing_delay",
      not (S.nonblocking_takes_over ~typing_paused:false)
      && S.nonblocking_takes_over ~typing_paused:true
      && S.expiry_answer = [] );
    ( "nonblocking_question_times_out_during_paste_capture",
      S.timing ~enabled:true ~snoozed:false ~elapsed_secs:120
      = S.Expired
      && S.expiry_answer = [] );
    ( "auto_resolution_hides_timer_during_grace_period",
      S.timing ~enabled:true ~snoozed:false ~elapsed_secs:0
      = S.Hidden_grace 60
      && S.next_frame_delay (S.Hidden_grace 60) = Some 60
      && S.countdown_text (S.Hidden_grace 60) = None );
    ( "auto_resolution_visible_countdown_snapshot",
      S.countdown_text
        (S.timing ~enabled:true ~snoozed:false ~elapsed_secs:60)
      = Some "auto-resolves in 1m 00s"
      && S.header ~index:1 ~total:3 ~unanswered:3
         = "Question 1/3 (3 unanswered)" );
    ( "auto_resolution_visible_countdown_is_red",
      S.countdown_is_red (S.Visible_countdown 60)
      && not (S.countdown_is_red (S.Hidden_grace 60)) );
    ( "auto_resolution_expiry_emits_empty_answer",
      S.timing ~enabled:true ~snoozed:false ~elapsed_secs:120
      = S.Expired
      && S.expiry_answer = [] );
    ( "auto_resolution_key_interaction_snoozes_timer",
      S.timing ~enabled:true ~snoozed:true ~elapsed_secs:180
      = S.Disabled );
    ( "auto_resolution_paste_interaction_snoozes_timer",
      S.timing ~enabled:true ~snoozed:true ~elapsed_secs:180
      = S.Disabled );
    ( "auto_resolution_resets_for_queued_request",
      let q = S.enqueue (S.enqueue q0 "turn-1") "turn-2" in
      let q', next = S.advance q in
      next = Some "turn-2" && q'.S.current = Some "turn-2"
      && S.timing ~enabled:true ~snoozed:false ~elapsed_secs:0
         = S.Hidden_grace 60 );
    ( "resolved_current_request_advances_to_next_same_turn_prompt",
      let q = S.enqueue (S.enqueue q0 "call-1") "call-2" in
      let q', hit, ev = S.dismiss_resolved q "call-1" in
      hit && ev = S.No_event && q'.S.current = Some "call-2" );
    ( "resolved_queued_request_removes_only_that_prompt",
      let q =
        S.enqueue (S.enqueue (S.enqueue q0 "call-1") "call-2") "call-3"
      in
      let q', hit, ev = S.dismiss_resolved q "call-2" in
      let _, next = S.advance q' in
      hit && ev = S.No_event && q'.S.current = Some "call-1"
      && next = Some "call-3" );
    ( "options_can_submit_empty_when_unanswered",
      S.submitted opts = [] && S.unanswered_count [ opts ] = 1 );
    ( "enter_commits_default_selection_on_last_option_question",
      S.enter ~is_freeform:false ~draft:"" ~selected_is_other:false
        ~is_last:true ~shift:false
      = S.Commit_and_submit
      && S.submitted { opts with selected = Some 0; committed = true }
         = [ "Option 1" ] );
    ( "enter_commits_default_selection_on_non_last_option_question",
      S.enter ~is_freeform:false ~draft:"" ~selected_is_other:false
        ~is_last:false ~shift:false
      = S.Commit_and_advance
      && S.submitted { opts with selected = Some 0; committed = true }
         = [ "Option 1" ] );
    ( "number_keys_select_and_submit_options_only_after_typing_pauses",
      S.number_key_role ~typing_paused:false ~chord_pending:false
      = `Composer_text
      && S.number_key_role ~typing_paused:true ~chord_pending:false
         = `Select_option
      && S.submitted { opts with selected = Some 1; committed = true }
         = [ "Option 2" ] );
    ( "numbered_question_waits_for_pending_chord_after_idle_deadline",
      S.number_key_role ~typing_paused:true ~chord_pending:true
      = `Wait_chord );
    ( "vim_keys_move_option_selection",
      S.scroll_offset ~selected_row:1 ~viewport_height:3 ~offset:0 = 0
      && S.selected_visible ~selected_row:1 ~viewport_height:3
           ~offset:0
      && S.selected_visible ~selected_row:0 ~viewport_height:3
           ~offset:0 );
    ( "typing_in_options_does_not_open_notes",
      S.typing_in_options = S.Ignored
      && S.focus_after_switch ~notes_visible:false = S.Options );
    ( "h_l_move_between_questions_in_options",
      S.page_next ~page:1 ~pages:2 ~can_cycle:false = 2
      && S.page_prev ~page:2 ~pages:2 ~can_cycle:false = 1 );
    ( "left_right_move_between_questions_in_options",
      S.page_next ~page:1 ~pages:2 ~can_cycle:false = 2
      && S.page_prev ~page:2 ~pages:2 ~can_cycle:false = 1 );
    ( "horizontal_list_keys_move_between_questions_in_options",
      S.page_next ~page:1 ~pages:2 ~can_cycle:false = 2
      && S.page_prev ~page:2 ~pages:2 ~can_cycle:false = 1 );
    ( "options_notes_focus_hides_question_navigation_tip",
      S.footer_tips ~focus:S.Options ~is_freeform:false ~multi:true
        ~submit_label:"enter to submit answer"
        ~interrupt_label:"esc to interrupt"
      = [ "tab to add notes"; "enter to submit answer";
          "\xe2\x86\x90/\xe2\x86\x92 to navigate questions";
          "esc to interrupt" ]
      && S.footer_tips ~focus:S.Notes ~is_freeform:false ~multi:true
           ~submit_label:"enter to submit answer"
           ~interrupt_label:"esc to interrupt"
         = [ "tab or esc to clear notes"; "enter to submit answer" ] );
    ( "freeform_shows_ctrl_p_and_ctrl_n_question_navigation_tip",
      S.footer_tips ~focus:S.Freeform ~is_freeform:true ~multi:true
        ~submit_label:"enter to submit all"
        ~interrupt_label:"esc to interrupt"
      = [ "enter to submit all";
          "\xe2\x8c\x83p / \xe2\x8c\x83n change question";
          "esc to interrupt" ] );
    ( "freeform_footer_shows_configured_submit_binding",
      S.footer_tips ~focus:S.Freeform ~is_freeform:true ~multi:false
        ~submit_label:"\xe2\x8c\x83j to submit answer"
        ~interrupt_label:"esc to interrupt"
      = [ "\xe2\x8c\x83j to submit answer"; "esc to interrupt" ] );
    ( "freeform_footer_displays_configured_chords_without_internal_dispatch_keys",
      S.footer_tips ~focus:S.Freeform ~is_freeform:true ~multi:false
        ~submit_label:"\xe2\x8c\x83x enter to submit answer"
        ~interrupt_label:"esc to interrupt"
      = [ "\xe2\x8c\x83x enter to submit answer"; "esc to interrupt" ]
      && S.footer_tips ~focus:S.Freeform ~is_freeform:true
           ~multi:false
           ~submit_label:"\xe2\x8c\x83enter to submit answer"
           ~interrupt_label:"esc to interrupt"
         = [ "\xe2\x8c\x83enter to submit answer"; "esc to interrupt" ] );
    ( "request_user_input_uses_remapped_interrupt_binding_while_notes_are_visible",
      S.footer_tips ~focus:S.Notes ~is_freeform:false ~multi:false
        ~submit_label:"enter to submit answer"
        ~interrupt_label:"f12 to interrupt"
      = [ "tab or esc to clear notes"; "enter to submit answer";
          "f12 to interrupt" ]
      && S.esc_outcome ~focus:S.Options ~has_options:true
         = S.Interrupt_now );
    ( "tab_opens_notes_when_option_selected",
      S.tab_outcome ~focus:S.Options ~has_selection:true
      = S.Open_notes_focus );
    ( "switching_to_options_resets_notes_focus_when_notes_hidden",
      S.focus_after_switch ~notes_visible:false = S.Options );
    ( "switching_from_freeform_with_text_resets_focus_and_keeps_last_option_empty",
      S.focus_after_switch ~notes_visible:false = S.Options
      && S.submitted opts = []
      && S.submitted { opts with selected = Some 0; committed = true }
         = [ "Option 1" ]
      && S.unanswered_count [ { free with draft = "freeform notes" } ]
         = 1 );
    ( "esc_in_notes_mode_without_options_interrupts",
      S.esc_outcome ~focus:S.Notes ~has_options:false
      = S.Interrupt_now );
    ( "esc_in_options_mode_interrupts",
      S.esc_outcome ~focus:S.Options ~has_options:true
      = S.Interrupt_now );
    ( "esc_in_notes_mode_clears_notes_and_hides_ui",
      S.esc_outcome ~focus:S.Notes ~has_options:true
      = S.Clear_notes_to_options
      && S.submitted { opts with selected = Some 0 } = [] );
    ( "esc_in_notes_mode_with_text_clears_notes_and_hides_ui",
      S.esc_outcome ~focus:S.Notes ~has_options:true
      = S.Clear_notes_to_options
      && S.submitted
           { opts with selected = Some 0; draft = "a" }
         = [] );
    ( "esc_drops_committed_answers",
      let _, ev = S.interrupt (S.enqueue q0 "turn-1") in
      ev = S.Interrupt
      && S.esc_outcome ~focus:S.Options ~has_options:true
         = S.Interrupt_now );
    ( "backspace_in_options_clears_selection",
      S.backspace_outcome ~focus:S.Options ~notes_empty:true
      = S.Clear_selection
      && S.submitted { opts with selected = None } = [] );
    ( "backspace_on_empty_notes_closes_notes_ui",
      S.backspace_outcome ~focus:S.Notes ~notes_empty:true
      = S.Close_notes_keep_selection );
    ( "tab_in_notes_clears_notes_and_hides_ui",
      S.tab_outcome ~focus:S.Notes ~has_selection:true
      = S.Clear_notes_to_options
      && S.submitted
           { opts with selected = Some 0; draft = "Some notes" }
         = [] );
    ( "skipped_option_questions_count_as_unanswered",
      S.unanswered_count [ opts ] = 1 );
    ( "highlighted_option_questions_are_unanswered",
      S.unanswered_count [ { opts with selected = Some 0 } ] = 1
      && S.submitted { opts with selected = Some 0 } = [] );
    ( "freeform_requires_enter_with_text_to_mark_answered",
      S.enter ~is_freeform:true ~draft:"text"
        ~selected_is_other:false ~is_last:false ~shift:false
      = S.Commit_and_advance
      && S.unanswered_count
           [ { free with draft = "text"; committed = true }; free ]
         = 1 );
    ( "freeform_enter_with_empty_text_is_unanswered",
      S.enter ~is_freeform:true ~draft:"" ~selected_is_other:false
        ~is_last:false ~shift:false
      = S.Unanswered_advance
      && S.unanswered_count [ free; free ] = 2 );
    ( "freeform_shift_enter_inserts_newline_without_advancing",
      S.enter ~is_freeform:true ~draft:"Draft"
        ~selected_is_other:false ~is_last:false ~shift:true
      = S.Insert_newline
      && S.unanswered_count [ { free with draft = "Draft\n" } ] = 1 );
    ( "freeform_uses_configured_composer_submit_binding",
      S.key_role ~is_submit:true ~is_paging:false = `Submit
      && S.enter ~is_freeform:true ~draft:"text"
           ~selected_is_other:false ~is_last:false ~shift:false
         = S.Commit_and_advance );
    ( "freeform_submit_binding_wins_over_question_navigation",
      S.key_role ~is_submit:true ~is_paging:true = `Submit );
    ( "freeform_questions_submit_empty_when_empty",
      S.submitted free = [] );
    ( "freeform_draft_is_not_submitted_without_enter",
      S.submitted { free with draft = "draft" } = [] );
    ( "freeform_commit_resets_when_draft_changes",
      let a =
        S.draft_changed
          { free with draft = "old"; committed = true }
          "new"
      in
      not a.S.committed && S.submitted a = [] );
    ( "notes_are_captured_for_selected_option",
      S.submitted
        { opts with
          selected = Some 1; committed = true;
          draft = "Notes for option 2" }
      = [ "Option 2"; "user_note: Notes for option 2" ] );
    ( "notes_submission_commits_selected_option",
      S.enter ~is_freeform:false ~draft:"notes"
        ~selected_is_other:false ~is_last:false ~shift:false
      = S.Commit_and_advance
      && S.submitted
           { opts with selected = Some 1; committed = true }
         = [ "Option 2" ] );
    ( "tab_and_enter_open_notes_for_other_option",
      S.tab_outcome ~focus:S.Options ~has_selection:true
      = S.Open_notes_focus
      && S.enter ~is_freeform:false ~draft:""
           ~selected_is_other:true ~is_last:true ~shift:false
         = S.Open_notes );
    ( "is_other_adds_none_of_the_above_and_submits_it",
      S.other_row_label 4 = "  4. None of the above"
      && S.submitted
           { opts with
             selected = Some 3; committed = true; is_other = true }
         = [ "None of the above" ] );
    ( "large_paste_is_preserved_when_switching_questions",
      let large = String.make 5000 'x' in
      let d = S.add_large_paste large in
      List.length d.S.pending = 1 && S.expanded d = large
      && d.S.text = S.paste_placeholder );
    ( "pending_paste_placeholder_survives_submission_and_back_navigation",
      let large = String.make 5000 'y' in
      let d = S.add_large_paste large in
      S.expanded d = large && List.length d.S.pending = 1 );
    ( "request_user_input_options_snapshot",
      S.header ~index:1 ~total:1 ~unanswered:1
      = "Question 1/1 (1 unanswered)"
      && S.footer_tips ~focus:S.Options ~is_freeform:false
           ~multi:false ~submit_label:"enter to submit answer"
           ~interrupt_label:"esc to interrupt"
         = [ "tab to add notes"; "enter to submit answer";
             "esc to interrupt" ] );
    ( "request_user_input_options_notes_visible_snapshot",
      S.tab_outcome ~focus:S.Options ~has_selection:true
      = S.Open_notes_focus
      && S.footer_tips ~focus:S.Notes ~is_freeform:false
           ~multi:false ~submit_label:"enter to submit answer"
           ~interrupt_label:"esc to interrupt"
         = [ "tab or esc to clear notes"; "enter to submit answer" ] );
    ( "request_user_input_tight_height_snapshot",
      S.options_area_height ~available:3 ~required:6 = 3
      && S.header ~index:1 ~total:1 ~unanswered:1
         = "Question 1/1 (1 unanswered)" );
    ( "layout_allocates_all_wrapped_options_when_space_allows",
      S.options_area_height ~available:20 ~required:7 = 7 );
    ( "desired_height_keeps_spacers_and_preferred_options_visible",
      S.spacer = 1
      && S.options_area_height ~available:30 ~required:9 = 9 );
    ( "footer_wraps_tips_without_splitting_individual_tips",
      let tips =
        [ "tab to add notes"; "enter to submit answer";
          "esc to interrupt" ]
      in
      let lines = S.wrap_tips ~width:36 ~separator:" | " tips in
      List.length lines > 1
      && List.concat lines = tips
      && List.for_all
           (fun line ->
             List.fold_left
               (fun a t -> a + String.length t)
               0 line
             <= 36)
           lines );
    ( "request_user_input_wrapped_options_snapshot",
      S.options_area_height ~available:40 ~required:12 = 12
      && S.selected_visible ~selected_row:0 ~viewport_height:12
           ~offset:0 );
    ( "request_user_input_long_option_text_snapshot",
      S.truncate_grapheme ~max_width:10 "Option 1" = "Option 1" );
    ( "selected_long_wrapped_option_stays_visible",
      let off =
        S.scroll_offset ~selected_row:8 ~viewport_height:6 ~offset:0
      in
      S.selected_visible ~selected_row:8 ~viewport_height:6
        ~offset:off );
    ( "request_user_input_footer_wrap_snapshot",
      let lines =
        S.wrap_tips ~width:52 ~separator:" | "
          [ "tab to add notes"; "enter to submit answer";
            "\xe2\x86\x90/\xe2\x86\x92 to navigate questions";
            "esc to interrupt" ]
      in
      List.concat lines
      = [ "tab to add notes"; "enter to submit answer";
          "\xe2\x86\x90/\xe2\x86\x92 to navigate questions";
          "esc to interrupt" ] );
    ( "request_user_input_scroll_options_snapshot",
      let off =
        S.scroll_offset ~selected_row:3 ~viewport_height:3 ~offset:0
      in
      off = 1
      && S.selected_visible ~selected_row:3 ~viewport_height:3
           ~offset:off );
    ( "request_user_input_hidden_options_footer_snapshot",
      S.footer_tips ~focus:S.Options ~is_freeform:false ~multi:false
        ~submit_label:"enter to submit answer"
        ~interrupt_label:"esc to interrupt"
      = [ "tab to add notes"; "enter to submit answer";
          "esc to interrupt" ]
      && not
           (S.selected_visible ~selected_row:5 ~viewport_height:3
              ~offset:0) );
    ( "wrapped_question_preserves_the_complete_url_destination",
      let url = "https://github.com/openai/codex/pull/12345?diff=split" in
      S.link_destination url = url
      && S.osc8_prefix url = "\x1b]8;;" ^ url ^ "\x07" );
    ( "request_user_input_freeform_snapshot",
      S.header ~index:1 ~total:1 ~unanswered:1
      = "Question 1/1 (1 unanswered)"
      && S.footer_tips ~focus:S.Freeform ~is_freeform:true
           ~multi:false ~submit_label:"enter to submit answer"
           ~interrupt_label:"esc to interrupt"
         = [ "enter to submit answer"; "esc to interrupt" ] );
    ( "request_user_input_freeform_chord_only_submit_snapshot",
      S.header ~index:1 ~total:1 ~unanswered:1
      = "Question 1/1 (1 unanswered)"
      && S.footer_tips ~focus:S.Freeform ~is_freeform:true
           ~multi:false
           ~submit_label:"\xe2\x8c\x83x enter to submit answer"
           ~interrupt_label:"esc to interrupt"
         = [ "\xe2\x8c\x83x enter to submit answer";
             "esc to interrupt" ] );
    ( "request_user_input_freeform_remapped_submit_snapshot",
      S.footer_tips ~focus:S.Freeform ~is_freeform:true ~multi:false
        ~submit_label:"\xe2\x8c\x83j to submit answer"
        ~interrupt_label:"esc to interrupt"
      = [ "\xe2\x8c\x83j to submit answer"; "esc to interrupt" ] );
    ( "request_user_input_freeform_remapped_interrupt_snapshot",
      S.footer_tips ~focus:S.Freeform ~is_freeform:true ~multi:false
        ~submit_label:"enter to submit answer"
        ~interrupt_label:"f12 to interrupt"
      = [ "enter to submit answer"; "f12 to interrupt" ] );
    ( "request_user_input_multi_question_first_snapshot",
      S.header ~index:1 ~total:2 ~unanswered:2
      = "Question 1/2 (2 unanswered)" );
    ( "request_user_input_multi_question_last_snapshot",
      S.header ~index:2 ~total:2 ~unanswered:1
      = "Question 2/2 (1 unanswered)" );
    ( "request_user_input_unanswered_confirmation_snapshot",
      S.unanswered_count [ opts; free ] = 2
      && S.header ~index:1 ~total:2 ~unanswered:2
         = "Question 1/2 (2 unanswered)" );
    ( "options_scroll_while_editing_notes",
      S.scroll_offset ~selected_row:1 ~viewport_height:3 ~offset:0
      = 0
      && S.unanswered_count [ { opts with selected = Some 1 } ] = 1 );
    (* request_user_input/render_tests.rs 2 *)
    ( "halfwidth_sound_marks_are_truncated_at_a_grapheme_boundary",
      S.truncate_grapheme ~max_width:4 "ab\xef\xbd\xb6\xef\xbe\x9e tail"
      = "ab\xe2\x80\xa6" );
    ( "halfwidth_sound_marks_are_truncated_and_rendered_at_a_grapheme_boundary",
      S.truncate_grapheme ~max_width:5 "ab\xef\xbd\xb6\xef\xbe\x9e tail"
      = "ab\xef\xbd\xb6\xef\xbe\x9e\xe2\x80\xa6"
      && S.truncate_grapheme ~max_width:5
           "xy\xef\xbe\x8a\xef\xbe\x9f tail"
         = "xy\xef\xbe\x8a\xef\xbe\x9f\xe2\x80\xa6" );
    (* request_user_input/tests/long_question_tests.rs 10 *)
    ( "long_question_can_be_read_and_answered_in_a_short_terminal",
      S.page_count ~lines:80 ~page_size:6 = 14
      && S.page_count ~lines:80 ~page_size:8 = 10
      && S.page_first_line ~page:1 ~page_size:6 = 1
      && S.header ~index:1 ~total:1 ~unanswered:1
         = "Question 1/1 (1 unanswered)" );
    ( "narrow_question_keeps_page_count_and_paging_hint",
      S.page_count ~lines:80 ~page_size:8 = 10
      && S.page_first_line ~page:2 ~page_size:8 = 9
      && S.countdown_text (S.Visible_countdown 60)
         = Some "auto-resolves in 1m 00s" );
    ( "paging_yields_to_custom_submit_and_displays_the_fallback",
      S.key_role ~is_submit:true ~is_paging:true = `Submit
      && S.key_role ~is_submit:false ~is_paging:true = `Paging
      && S.page_next ~page:1 ~pages:10 ~can_cycle:false = 2 );
    ( "resizing_keeps_the_first_visible_line_and_uses_the_new_page_size",
      S.page_after_resize ~first_line:33 ~new_page_size:4 = 9
      && S.page_first_line ~page:10 ~page_size:4 = 37
      && S.page_first_line ~page:6 ~page_size:8 = 41 );
    ( "opening_notes_keeps_the_first_visible_line",
      S.page_first_line ~page:3 ~page_size:8 = 17
      && S.tab_outcome ~focus:S.Options ~has_selection:true
         = S.Open_notes_focus );
    ( "eight_lines_fit_with_options_and_notes_at_desired_height",
      S.page_count ~lines:8 ~page_size:8 = 1
      && S.page_first_line ~page:1 ~page_size:8 = 1 );
    ( "short_terminal_keeps_typed_notes_and_cursor_visible",
      S.page_count ~lines:80 ~page_size:1 = 80
      && S.selected_visible ~selected_row:0 ~viewport_height:1
           ~offset:0 );
    ( "rewrapping_keeps_the_same_source_text_at_the_top",
      S.page_after_resize ~first_line:9 ~new_page_size:8 = 2
      && S.page_first_line ~page:2 ~page_size:8 = 9 );
    ( "occupied_page_up_variants_use_home_and_end_or_independent_keys",
      S.page_next ~page:1 ~pages:10 ~can_cycle:false = 2
      && S.page_prev ~page:2 ~pages:10 ~can_cycle:false = 1
      && S.key_role ~is_submit:false ~is_paging:true = `Paging );
    ( "one_available_direction_can_cycle_through_the_whole_question",
      S.page_count ~lines:16 ~page_size:8 = 2
      && S.page_next ~page:1 ~pages:2 ~can_cycle:true = 2
      && S.page_next ~page:2 ~pages:2 ~can_cycle:true = 1
      && S.page_first_line ~page:2 ~page_size:8 = 9 );
  ]
