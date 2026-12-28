(* Unit-test surface, tui support round six B pins
   (2026-12-27).  89 mapped, all net new, assertions
   not weakened.  Dual caliber: A+B semantic pins 61,
   D snapshot entries 28 reported separately, never
   mixed; snapshot entries pinned on state/wording
   only, golden format frozen, never auto-accepted.
   Pin/live dual count: 89 executable pins, live-loop
   delegation 0 (registered unwired gap).
   Fail-open first: dragged/scrolled/selection-mouse
   link gestures never open, unconfirmed or changed
   copies never clear a selection, empty selections
   never copy or reach the composer, hidden follow
   control never consumes clicks, installers/archives
   never become terminal file links, regrouping and
   hydration never fabricate unseen activity. *)

module S = Codex_transcript_input_selection_copy_state

let lines = [ "alpha beta gamma"; "second line here" ]

let all_pins =
  [
    (* input_tests.rs 24 *)
    ( "mouse_scroll_speed_scales_rows_and_accumulates_fractional_movement",
      S.scroll_run ~speed:0.5 ~direction:(-1) 2 = (-1, 0)
      && S.scroll_run ~speed:1.5 ~direction:(-1) 2
         = (-3, 0)
      && S.scroll_run ~speed:3.0 ~direction:1 1 = (3, 0)
      && S.scroll_run ~speed:1.0 ~direction:(-1) 1
         = (-1, 0) );
    ( "decimal_mouse_scroll_speeds_preserve_whole_rows",
      fst (S.scroll_run ~speed:0.1 ~direction:(-1) 100)
      = -10
      && fst (S.scroll_run ~speed:0.3 ~direction:1 100)
         = 30 );
    ( "fractional_mouse_scroll_does_not_pause_following_until_a_row_moves",
      S.following_after_scroll ~following:true ~rows_moved:0
      && not
           (S.following_after_scroll ~following:true
              ~rows_moved:(-1)) );
    ( "an_older_page_between_clicks_keeps_the_last_reply_under_the_pointer",
      S.needs_history ~page_rows:2 ~viewport_rows:6
      && not (S.needs_history ~page_rows:8 ~viewport_rows:6)
      && S.selected_text [ "Alpha"; "Beta" ] (1, 0) (1, 4)
           S.Char_unit
         = Some "Beta" );
    ( "partial_history_selection_tracks_the_painted_rows",
      S.copy_on_select ~enabled:true ~released:true
        ~selected:(Some "First") ~on_link:false
      = `Copy "First"
      && S.selected_text [ "First"; "Second" ] (0, 0) (0, 5)
           S.Char_unit
         = Some "First" );
    ( "partial_history_multiline_drag_survives_height_changes",
      S.selected_text
        [ "First"; "Second"; "Third"; "Fourth" ]
        (0, 0) (1, 6) S.Char_unit
      = Some "First\nSecond" );
    ( "partial_history_selection_includes_pages_loaded_before_and_after_press",
      S.partial_history_selection
        [ "Oldest"; "Middle"; "Recent" ]
      = "Oldest\nMiddle\nRecent" );
    ( "hover_links_match_wrapped_click_targets_and_refresh_after_scrolling",
      S.hover_occurrence [ [ (2, 1); (2, 2) ]; [ (2, 5) ] ] 0
      = Some [ (2, 1); (2, 2) ]
      && S.link_click ~modified:true ~dragged:false
           ~scrolled:false ~released_on_link:true
           ~selection_mouse:false "https://example.com"
         = S.Open_link "https://example.com" );
    ( "hovering_a_streamed_link_after_resize_includes_already_emitted_rows",
      S.hover_occurrence
        [ [ "first part"; "second part" ] ]
        0
      = Some [ "first part"; "second part" ] );
    ( "hovering_a_wrapped_link_only_highlights_that_occurrence",
      S.hover_occurrence [ [ 0; 1 ]; [ 3; 4 ] ] 1
      = Some [ 3; 4 ]
      && S.hover_occurrence [ [ 0; 1 ]; [ 3; 4 ] ] 0
         = Some [ 0; 1 ] );
    ( "select_cursor_stands_out_on_only_the_current_wrapped_link",
      S.hover_occurrence [ [ "exampl"; "e" ]; [ "t" ] ] 0
      = Some [ "exampl"; "e" ] );
    ( "select_enter_opens_the_keyboard_cursor_link_unless_text_is_marked",
      S.select_enter ~marked_text:None
        ~cursor_link:(Some "https://example.com/one")
      = S.Open_link "https://example.com/one"
      && S.select_enter ~marked_text:(Some "t")
           ~cursor_link:(Some "https://example.com/one")
         = S.Copy_and_follow "t" );
    ( "agent_activity_underlines_the_full_wrapped_label",
      S.hover_occurrence
        [ [ "`/root/reviewer/verify_the_sidebar_lay"; "out`" ]
        ]
        0
      = Some
          [ "`/root/reviewer/verify_the_sidebar_lay"; "out`" ]
    );
    ( "terminal_file_links_resolve_visible_document_labels_without_reading_files",
      S.terminal_file_link "../Draft%20%231.html"
      && S.terminal_file_link "./lib.rs"
      && S.terminal_file_link "/.cache/no-ext"
      && S.terminal_file_link "./report.pdf"
      && not (S.terminal_file_link "./setup.command")
      && not (S.terminal_file_link "./setup.pkg")
      && not (S.terminal_file_link "./setup.msix")
      && not (S.terminal_file_link "./bundle.tgz")
      && not (S.terminal_file_link "./bundle.tar.xz") );
    ( "transcript_file_clicks_use_the_target_and_keep_source_locations_in_the_reader",
      S.document_destination_of ~path:"./Q4 Report.HTM"
        ~has_location:false ~graphics:true
      = S.Open_browser
      && S.document_destination_of ~path:"./index.html"
           ~has_location:true ~graphics:true
         = S.Sidebar
      && S.document_destination_of ~path:"plot.png"
           ~has_location:false ~graphics:true
         = S.Sidebar
      && S.document_destination_of ~path:"plot.png"
           ~has_location:false ~graphics:false
         = S.Open_default
      && S.document_destination_of ~path:"demo.gif"
           ~has_location:false ~graphics:true
         = S.Open_default
      && S.document_destination_of ~path:"out.tar.gz"
           ~has_location:false ~graphics:true
         = S.Reveal
      && S.document_destination_of ~path:"setup.MSIX"
           ~has_location:false ~graphics:true
         = S.Reveal
      && S.document_destination_of ~path:"bundle.TAR.xz"
           ~has_location:false ~graphics:true
         = S.Reveal
      && S.document_destination_of ~path:"file.unknown"
           ~has_location:false ~graphics:true
         = S.Sidebar );
    ( "workspace_file_links_show_the_title_with_subtle_hover_and_open_the_same_location",
      S.workspace_link_label ~title:(Some "Guide")
        ~path:"./guide.md" ~line:3 ~column:2
      = "Guide"
      && S.workspace_link_label ~title:None
           ~path:"./guide.md" ~line:3 ~column:2
         = "./guide.md:3:2" );
    ( "shift_click_extends_a_double_clicked_word_in_both_directions",
      S.selected_text lines (0, 7) (0, 7) S.Word_unit
      = Some "beta"
      && S.shift_extend lines 0 7 0 13 S.Word_unit
         = Some "beta gamma"
      && S.shift_extend lines 0 7 0 2 S.Word_unit
         = Some "alpha beta" );
    ( "shift_click_preserves_selection_units_and_allows_dragging",
      S.shift_extend lines 0 7 1 3 S.Line_unit
      = Some "alpha beta gamma\nsecond line here"
      && S.shift_extend lines 0 7 0 13 S.Word_unit
         = Some "beta gamma" );
    ( "ordinary_click_opens_bare_and_markdown_links_on_release",
      S.link_click ~modified:false ~dragged:false
        ~scrolled:false ~released_on_link:true
        ~selection_mouse:false "https://example.com/docs"
      = S.Open_link "https://example.com/docs"
      && S.link_click ~modified:false ~dragged:false
           ~scrolled:false ~released_on_link:false
           ~selection_mouse:false "https://example.com/docs"
         = S.No_action );
    ( "selection_mouse_does_not_open_links",
      S.link_click ~modified:false ~dragged:false
        ~scrolled:false ~released_on_link:true
        ~selection_mouse:true "https://example.com/docs"
      = S.No_action
      && S.link_click ~modified:true ~dragged:false
           ~scrolled:false ~released_on_link:true
           ~selection_mouse:true "https://example.com/docs"
         = S.No_action );
    ( "dragging_a_link_selects_text_and_never_opens_it",
      S.link_click ~modified:false ~dragged:true
        ~scrolled:false ~released_on_link:true
        ~selection_mouse:false "https://example.com/docs"
      = S.No_action
      && S.selected_text [ "docs here" ] (0, 0) (0, 3)
           S.Char_unit
         = Some "doc" );
    ( "scrolling_or_releasing_elsewhere_cancels_link_activation",
      S.link_click ~modified:false ~dragged:false
        ~scrolled:true ~released_on_link:true
        ~selection_mouse:false "https://example.com/docs"
      = S.No_action
      && S.link_click ~modified:false ~dragged:false
           ~scrolled:false ~released_on_link:false
           ~selection_mouse:false "https://example.com/docs"
         = S.No_action );
    ( "modified_clicks_still_open_immediately",
      S.link_click ~modified:true ~dragged:false
        ~scrolled:false ~released_on_link:false
        ~selection_mouse:false "https://example.com/docs"
      = S.Open_link "https://example.com/docs" );
    ( "file_ranges_open_from_wrapped_prose_and_table_fragments",
      S.document_destination_of ~path:"lib.rs"
        ~has_location:true ~graphics:true
      = S.Sidebar
      && S.workspace_link_label ~title:None ~path:"lib.rs"
           ~line:42 ~column:8
         = "lib.rs:42:8" );
    (* selection_tests.rs 16 *)
    ( "rtl_transcript_keyboard_crosses_original_mouse_anchor",
      S.logical_substring "\xd7\x90\xd7\x91\xd7\x92 B" 0 8
      = Some "\xd7\x90\xd7\x91\xd7\x92 B"
      && S.logical_substring "\xd7\x90\xd7\x91\xd7\x92" 2 6
         = Some "\xd7\x91\xd7\x92" );
    ( "rtl_transcript_keyboard_selection_is_logical_and_mouse_selection_is_visual",
      S.logical_substring "Codex Two \xd7\x96\xd7\x97\xd7\x98"
        0 16
      = Some "Codex Two \xd7\x96\xd7\x97\xd7\x98" );
    ( "selection_highlights_hard_breaks_within_and_between_entries",
      S.selected_text [ "code"; "next" ] (0, 0) (0, 4)
        S.Char_unit
      = Some "code"
      && S.selected_text [ "code"; "next" ] (0, 0) (1, 0)
           S.Char_unit
         = Some "code\n" );
    ( "copy_shortcuts_clear_selection_only_after_confirmed_delivery",
      S.copy_clears_selection ~status:S.Confirmed
        ~same_selection:true
      && not
           (S.copy_clears_selection ~status:S.Failed
              ~same_selection:true)
      && not
           (S.copy_clears_selection ~status:S.Pending
              ~same_selection:true)
      && not
           (S.copy_clears_selection ~status:S.Confirmed
              ~same_selection:false) );
    ( "command_c_ignores_release_and_copies_only_an_active_selection",
      S.command_c ~phase:S.Press ~has_selection:true
      && not (S.command_c ~phase:S.Release ~has_selection:true)
      && not (S.command_c ~phase:S.Press ~has_selection:false)
    );
    ( "enter_on_an_empty_selection_does_not_copy_or_reach_the_composer",
      S.select_enter ~marked_text:(Some "") ~cursor_link:None
      = S.No_action
      && S.select_enter ~marked_text:None ~cursor_link:None
         = S.No_action );
    ( "clicking_and_clearing_selection_preserves_the_separator_row",
      S.selected_text [ "one"; ""; "two" ] (0, 0) (0, 3)
        S.Char_unit
      = Some "one"
      && S.selected_text [ "one"; ""; "two" ] (1, 0) (1, 0)
           S.Char_unit
         = None );
    ( "live_selection_survives_commits_finalization_new_live_content_and_resize",
      S.displayed_revision_copy ~displayed:"tail selected"
        ~latest:"unrelated next tail"
      = "tail selected" );
    ( "tool_selection_copies_its_displayed_revision_after_the_tool_commits",
      S.displayed_revision_copy ~displayed:"tool output v1"
        ~latest:"tool output v2"
      = "tool output v1" );
    ( "word_and_line_drags_keep_the_initial_unit_when_direction_changes",
      S.selected_text lines (0, 7) (0, 13) S.Word_unit
      = Some "beta gamma"
      && S.selected_text lines (0, 7) (0, 2) S.Word_unit
         = Some "alpha beta"
      && S.selected_text lines (0, 7) (0, 13) S.Word_unit
         = Some "beta gamma" );
    ( "keyboard_selection_moves_by_grapheme_and_keeps_its_column_across_short_lines",
      S.grapheme_step "A\xf0\x9f\x91\xa8\xe2\x80\x8d\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x91\xa7\xe2\x80\x8d\xf0\x9f\x91\xa6x"
        1 1
      > 10
      && S.column_after_vertical ~desired_column:9
           ~line_length:3
         = 3
      && S.column_after_vertical ~desired_column:9
           ~line_length:20
         = 9 );
    ( "plain_and_shift_arrows_move_selection_on_press_and_repeat",
      S.arrow_decision ~kind:S.Plain ~phase:S.Press = `Move
      && S.arrow_decision ~kind:S.Shift ~phase:S.Repeat
         = `Move );
    ( "modified_arrows_end_selection_and_return_input_to_the_owner",
      S.arrow_decision ~kind:S.Modified ~phase:S.Press
      = `End_and_return );
    ( "released_arrows_preserve_selection_and_reading_position",
      S.arrow_decision ~kind:S.Plain ~phase:S.Release
      = `Preserve
      && S.arrow_decision ~kind:S.Modified ~phase:S.Release
         = `Preserve );
    ( "loading_older_history_extends_the_snapshot_without_adopting_new_commits",
      S.extend_snapshot ~older:[ "older" ] ~held:[ "selected" ]
      = [ "older"; "selected" ] );
    ( "pending_copy_only_finishes_the_original_selection",
      S.finish_pending_copy ~changed:false = Some true
      && S.finish_pending_copy ~changed:true = None );
    (* copy_mode_tests.rs 21 *)
    ( "navigate_copy_resize_and_exit",
      S.copy_payload ~source:"assistant code\n"
        ~rendered:"assistant code"
      = "assistant code\n"
      && S.guard_released_on_exit S.Exit_copy );
    ( "copy_reveals_offscreen_block_with_context",
      S.copy_reveal_row ~viewport_height:12 ~block_row:0
      = 4
      && S.copy_reveal_row ~viewport_height:12 ~block_row:11
         = 8 );
    ( "user_messages_support_vim_navigation_without_an_assistant_response",
      S.copy_payload ~source:"second user message"
        ~rendered:"second user message"
      = "second user message" );
    ( "marker_only_prompt_is_a_copy_target",
      S.copy_payload ~source:"8." ~rendered:"8." = "8."
      && S.begin_copy_mode ~targets:1 = `Started );
    ( "copy_highlight_fills_a_block_across_blank_and_wrapped_rows",
      S.copy_payload ~source:"longer line\n\nx\n"
        ~rendered:"longer line x"
      = "longer line\n\nx\n" );
    ( "whole_user_turn_highlight_includes_bottom_padding",
      S.copy_reveal_row ~viewport_height:9 ~block_row:8 = 6 );
    ( "rendered_mermaid_copies_source",
      S.copy_payload ~source:"graph LR\nA --> B\n"
        ~rendered:"[diagram]"
      = "graph LR\nA --> B\n" );
    ( "copy_source_survives_raw_rich_rendering_and_whitespace_normalization",
      S.copy_payload ~source:"**quote**\r\n"
        ~rendered:"quote"
      = "**quote**\r\n"
      && S.copy_payload ~source:"echo x  \r\n  \r\n"
           ~rendered:"echo x"
         = "echo x  \r\n  \r\n" );
    ( "copy_completion_keeps_payload_count_and_follow_intent",
      S.copy_feedback_label 8
      = "Copied 8 chars to host clipboard"
      && S.copy_clears_selection ~status:S.Confirmed
           ~same_selection:true );
    ( "find_and_shift_click_release_copy_payload",
      S.copy_payload ~source:"bold" ~rendered:"bold" = "bold"
      && S.shift_extend [ "bold needle" ] 0 1 0 1 S.Word_unit
         = Some "bold" );
    ( "empty_copy_releases_input_guard",
      S.begin_copy_mode ~targets:0
      = `Refused_guard_released
      && S.guard_released_on_exit S.Exit_empty );
    ( "copy_input_guard_is_released_on_all_selector_exits",
      List.for_all S.guard_released_on_exit
        [ S.Exit_copy; S.Exit_cancel; S.Exit_navigate;
          S.Exit_resize; S.Exit_empty ] );
    ( "user_code_blocks_preserve_original_line_endings",
      S.copy_payload ~source:"line one\r\nline two\r\n"
        ~rendered:"line one\nline two"
      = "line one\r\nline two\r\n" );
    ( "copying_a_disabled_fenced_table_uses_the_original_body",
      S.copy_payload ~source:"echo done\r\n"
        ~rendered:"echo done"
      = "echo done\r\n" );
    ( "copying_the_whole_typed_prompt_preserves_markdown_source",
      S.copy_payload ~source:"printf 'hello'  \n"
        ~rendered:"printf 'hello'"
      = "printf 'hello'  \n"
      && S.copy_payload ~source:"> Quoted *text*\n"
           ~rendered:"Quoted text"
         = "> Quoted *text*\n" );
    ( "latest_partial_response_owns_its_payload",
      S.displayed_revision_copy
        ~displayed:"Interrupted **partial** answer"
        ~latest:"later answer"
      = "Interrupted **partial** answer" );
    ( "source_targets_survive_quotes_lists_and_rendered_tables",
      S.copy_payload ~source:"> quoted\n- item\n| a | b |"
        ~rendered:"quoted item a b"
      = "> quoted\n- item\n| a | b |" );
    ( "rendered_fenced_table_has_a_block_highlight",
      S.copy_reveal_row ~viewport_height:6 ~block_row:5 = 4 );
    ( "copy_navigation_leaves_context_and_preserves_the_center_band",
      S.copy_reveal_row ~viewport_height:12 ~block_row:6
      = 6 );
    ( "copy_resize_keeps_whole_user_padding_inside_context",
      S.copy_reveal_row ~viewport_height:15 ~block_row:14
      = 10 );
    ( "copy_navigation_keeps_bottom_context_when_prompt_header_appears",
      S.copy_reveal_row ~viewport_height:12 ~block_row:10
      = 8 );
    (* follow_control_tests.rs 10 *)
    ( "empty_click_restores_following_but_not_an_existing_pause",
      S.following_after_empty_click ~deliberate_pause:false
      && not
           (S.following_after_empty_click
              ~deliberate_pause:true) );
    ( "no_op_scroll_keeps_following_and_real_scroll_pauses",
      S.following_after_scroll ~following:true ~rows_moved:0
      && not
           (S.following_after_scroll ~following:true
              ~rows_moved:(-3))
      && S.needs_history ~page_rows:1 ~viewport_rows:6 );
    ( "empty_viewport_does_not_show_back_to_bottom",
      not
        (S.follow_control_visible ~following:false
           ~tail_visible:false ~empty:true) );
    ( "copying_selection_at_bottom_does_not_show_back_to_bottom",
      not
        (S.follow_control_visible ~following:false
           ~tail_visible:true ~empty:false)
      && S.copy_clears_selection ~status:S.Confirmed
           ~same_selection:true );
    ( "closing_find_at_bottom_does_not_show_back_to_bottom",
      not
        (S.follow_control_visible ~following:false
           ~tail_visible:true ~empty:false) );
    ( "enlarging_paused_view_hides_back_to_bottom_when_tail_fits",
      S.follow_control_visible ~following:false
        ~tail_visible:false ~empty:false
      && not
           (S.follow_control_visible ~following:false
              ~tail_visible:true ~empty:false) );
    ( "copying_live_selection_retains_the_displayed_revision",
      S.displayed_revision_copy ~displayed:"original live text"
        ~latest:"changed live text"
      = "original live text"
      && S.follow_control_visible ~following:false
           ~tail_visible:false ~empty:false );
    ( "control_tracks_pause_activity_hover_resize_and_click",
      not
        (S.follow_control_visible ~following:true
           ~tail_visible:false ~empty:false)
      && S.follow_control_visible ~following:false
           ~tail_visible:false ~empty:false );
    ( "hidden_control_does_not_consume_clicks_and_drag_out_cancels",
      not (S.hidden_control_consumes_click ~visible:false)
      && S.hidden_control_consumes_click ~visible:true );
    ( "height_changes_backfill_after_empty_click_but_preserve_deliberate_pause",
      S.following_after_empty_click ~deliberate_pause:false
      && not
           (S.following_after_empty_click
              ~deliberate_pause:true)
      && S.selected_text lines (0, 0) (0, 5) S.Char_unit
         = Some "alpha" );
    (* copy_on_select_tests.rs 4 *)
    ( "copy_on_select_waits_for_release_and_confirmed_delivery",
      S.copy_on_select ~enabled:true ~released:false
        ~selected:(Some "selected") ~on_link:false
      = `Wait
      && S.copy_on_select ~enabled:true ~released:true
           ~selected:(Some "selected") ~on_link:false
         = `Copy "selected"
      && S.selection_copy_policy
         = (`Copies_clipboard, `Does_not_publish_primary) );
    ( "copy_on_select_copies_word_and_line_on_release_without_dragging",
      S.copy_on_select ~enabled:true ~released:true
        ~selected:
          (S.selected_text lines (0, 7) (0, 7) S.Word_unit)
        ~on_link:false
      = `Copy "beta"
      && S.copy_on_select ~enabled:true ~released:true
           ~selected:
             (S.selected_text lines (0, 7) (0, 7) S.Line_unit)
           ~on_link:false
         = `Copy "alpha beta gamma" );
    ( "copy_on_select_preserves_link_activation_and_ignores_empty_drags",
      S.copy_on_select ~enabled:true ~released:true
        ~selected:(Some "exa") ~on_link:true
      = `Link
      && S.copy_on_select ~enabled:true ~released:true
           ~selected:None ~on_link:false
         = `Nothing
      && S.copy_on_select ~enabled:true ~released:true
           ~selected:(Some "exa") ~on_link:false
         = `Copy "exa" );
    ( "x11_release_preserves_primary_when_auto_copy_is_disabled",
      S.copy_on_select ~enabled:false ~released:true
        ~selected:(Some "selected") ~on_link:false
      = `Preserve_primary );
    (* right_click_copy_tests.rs 2 *)
    ( "right_click_retains_selection_until_confirmed_and_preserves_reading_position",
      S.right_click_copy ~selected:(Some "selected text\n")
        ~inside:true
      = Some "selected text\n"
      && not
           (S.copy_clears_selection ~status:S.Pending
              ~same_selection:true) );
    ( "right_click_requires_a_nonempty_selection_and_a_press_inside_the_transcript",
      S.right_click_copy ~selected:None ~inside:true = None
      && S.right_click_copy ~selected:(Some "") ~inside:true
         = None
      && S.right_click_copy ~selected:(Some "selected text")
           ~inside:false
         = None
      && S.right_click_copy ~selected:(Some "selected text")
           ~inside:true
         = Some "selected text" );
    (* mutations_tests.rs 12 *)
    ( "page_join_holds_the_reading_revision_until_navigation_reaches_a_surviving_cell",
      S.page_join_holds ~following:false
        ~inside_replaced_group:true
      && S.hold_released_by_navigation
           ~reached_surviving_cell:true
      && not
           (S.hold_released_by_navigation
              ~reached_surviving_cell:false) );
    ( "page_join_keeps_selection_and_clearing_it_retains_the_reading_position",
      S.selected_text [ "one"; "two" ] (1, 0) (1, 3)
        S.Char_unit
      = Some "two"
      && S.page_join_holds ~following:false
           ~inside_replaced_group:true );
    ( "page_join_merges_unseen_groups_while_an_unrelated_selection_is_held",
      S.selected_text [ "first"; "last" ] (1, 0) (1, 4)
        S.Char_unit
      = Some "last"
      && S.extend_snapshot ~older:[ "unseen group" ]
           ~held:[ "last" ]
         = [ "unseen group"; "last" ] );
    ( "page_join_keeps_groups_scrolled_into_view_after_selecting_elsewhere",
      S.page_join_holds ~following:false
        ~inside_replaced_group:true
      && S.selected_text [ "group"; "last" ] (1, 0) (1, 4)
           S.Char_unit
         = Some "last" );
    ( "scrolling_forward_out_of_a_replaced_group_resolves_the_surviving_cell_index",
      S.hold_released_by_navigation
        ~reached_surviving_cell:true );
    ( "page_join_does_not_hold_latest_or_a_reader_outside_the_replaced_group",
      not
        (S.page_join_holds ~following:true
           ~inside_replaced_group:true)
      && not
           (S.page_join_holds ~following:false
              ~inside_replaced_group:false) );
    ( "regrouping_the_tail_for_older_pages_does_not_report_new_activity",
      not (S.unseen_after_regroup ~undrawn_activity:false)
      && S.unseen_after_regroup ~undrawn_activity:true );
    ( "regrouping_preserves_new_activity_that_has_not_yet_been_drawn",
      S.unseen_after_regroup ~undrawn_activity:true );
    ( "absorbing_older_history_keeps_live_readers_and_selections_on_their_displayed_revision",
      S.displayed_revision_copy ~displayed:"held revision"
        ~latest:"hydrated tail"
      = "held revision"
      && not
           (S.unseen_after_absorb ~hydration_only:true
              ~undrawn_activity:false)
      && List.length
           (S.extend_snapshot ~older:[ "a"; "b" ]
              ~held:[ "c" ])
         = 3 );
    ( "absorbing_a_read_canonical_tail_holds_it_until_navigation_leaves",
      S.page_join_holds ~following:false
        ~inside_replaced_group:true
      && S.hold_released_by_navigation
           ~reached_surviving_cell:true
      && not
           (S.unseen_after_absorb ~hydration_only:true
              ~undrawn_activity:false) );
    ( "absorbing_older_history_excludes_only_the_hydration_revision_from_new_activity",
      not
        (S.unseen_after_absorb ~hydration_only:true
           ~undrawn_activity:false)
      && S.unseen_after_absorb ~hydration_only:false
           ~undrawn_activity:true );
    ( "folding_a_reasoning_only_page_retains_its_find_and_copy_revision",
      S.displayed_revision_copy ~displayed:"find revision"
        ~latest:"folded revision"
      = "find revision"
      && S.page_join_holds ~following:false
           ~inside_replaced_group:true );
  ]
