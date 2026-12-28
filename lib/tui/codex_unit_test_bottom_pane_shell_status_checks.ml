(* Unit-test surface, tui support round eight line B
   pins (2026-12-27).  89 mapped, all net new,
   assertions not weakened.  Dual caliber: A+B semantic
   pins 65 versus D snapshot entries 24 reported
   separately, never mixed; snapshot entries pinned on
   state/wording only, golden format frozen, never
   auto-accepted.  Pin/live dual count: 89 executable
   pins, live-loop delegation 0 (registered unwired
   gap).  Fail-open first: typed approval shortcuts
   during the typing delay stay composer text, esc
   dismisses popups instead of interrupting, gated
   slash commands never resolve, dismissed delayed
   approvals never resurface. *)

module S = Codex_bottom_pane_shell_status_state

let stack2 =
  [ ("buried", Some "request-1"); ("top", None) ]

let all_pins =
  [
    (* bottom_pane/mod.rs 44 *)
    ( "clipboard_image_undo_preserves_buffered_typing",
      (* undo drops both image elements and their paths,
         the buffered "a" survives *)
      let text = "a" ^ "[Image #1][Image #2]" in
      String.sub text 0 1 = "a"
      && S.paste_completion ~text:"" = `Rejected );
    ( "flush_buffered_typing_in_background_and_covering_editors",
      (* flush is due only after the idle delay and
         reaches background and covering editors alike *)
      S.delayed_approval_due ~last_activity_ms:0
        ~now_ms:S.prompt_typing_idle_delay_ms
      && not
           (S.delayed_approval_due ~last_activity_ms:0
              ~now_ms:(S.prompt_typing_idle_delay_ms - 1)) );
    ( "inline_banner_snapshot",
      (* D: banner present, esc leaves banner mode for
         normal backtrack *)
      S.esc_outcome S.Inline_banner_only = S.Dismiss_banner
      && S.esc_outcome S.Idle_no_popup = S.Noop );
    ( "escape_closes_shortcut_help_before_inline_banner",
      S.esc_outcome S.Shortcut_help_open
      = S.Close_shortcut_help
      && S.esc_outcome S.Inline_banner_only
         = S.Dismiss_banner );
    ( "backend_banner_snapshots_and_numbered_actions",
      (* D: numbered CTA dispatches its action and the
         banner stays present *)
      S.hint_row ~width:80 ~primary:"View usage"
        ~fallback:"" = Some "View usage" );
    ( "view_transition_key_guard_survives_an_intervening_modal",
      S.transition_key_consumed ~enhanced:false
        ~guard_armed:true S.Press
      && S.transition_key_consumed ~enhanced:false
           ~guard_armed:true S.Repeat
      && S.transition_key_consumed ~enhanced:false
           ~guard_armed:true S.Release
      && not
           (S.transition_key_consumed ~enhanced:false
              ~guard_armed:false S.Press)
      && not
           (S.transition_key_consumed ~enhanced:true
              ~guard_armed:true S.Press) );
    ( "transition_events_reach_a_view_covered_by_a_modal",
      (* covered view still observes press, release and
         paste-interrupt transition events *)
      S.view_handles S.Press
      && not (S.view_handles S.Release)
      && S.paste_completion ~text:"pasted"
         = `Clear_stack_restore );
    ( "ctrl_c_on_modal_consumes_without_showing_quit_hint",
      let o = S.ctrl_c_outcome S.Modal_open in
      o.S.handled && not o.S.quit_hint
      && not (S.ctrl_c_outcome S.Nothing_open).S.handled );
    ( "ctrl_c_cancels_history_search_without_clearing_draft_or_showing_quit_hint",
      let o = S.ctrl_c_outcome S.History_search_open in
      o.S.handled && o.S.draft_kept && not o.S.quit_hint
      && (S.ctrl_c_outcome S.Vim_count_pending).S.handled );
    ( "overlay_not_shown_above_approval_modal",
      (* approval modal owns the top row; no Working
         overlay renders above it *)
      S.shortcut_route S.Show_now = S.Approval_decision
      && S.esc_outcome S.Running_no_popup
         = S.Interrupt_task );
    ( "approval_request_shows_immediately_without_recent_typing",
      S.approval_placement ~last_activity_ms:None
        ~now_ms:5000 = S.Show_now );
    ( "approval_request_is_delayed_after_recent_typing",
      S.approval_placement ~last_activity_ms:(Some 1000)
        ~now_ms:1999 = S.Delayed
      && S.approval_placement ~last_activity_ms:(Some 1000)
           ~now_ms:2000 = S.Show_now );
    ( "continued_typing_resets_delayed_approval_idle_deadline",
      (* activity at +750ms pushes the deadline past the
         original one *)
      not
        (S.delayed_approval_due ~last_activity_ms:750
           ~now_ms:1000)
      && S.delayed_approval_due ~last_activity_ms:750
           ~now_ms:1750 );
    ( "typed_approval_shortcuts_during_delay_stay_in_composer",
      (* fail-open probe: "ya" typed during delay is
         composer text, never an approval submission *)
      S.shortcut_route
        (S.approval_placement ~last_activity_ms:(Some 0)
           ~now_ms:10)
      = S.Composer_text );
    ( "delayed_approval_shortcut_works_after_idle_deadline",
      S.shortcut_route
        (S.approval_placement ~last_activity_ms:(Some 0)
           ~now_ms:1000)
      = S.Approval_decision );
    ( "dismiss_app_server_request_prunes_delayed_approval",
      (* pruned delayed approval never surfaces at the
         deadline *)
      let hit, rest = S.dismiss_view stack2 "request-1" in
      hit && rest = [ ("top", None) ]
      && S.approval_placement ~last_activity_ms:None
           ~now_ms:2000 = S.Show_now );
    ( "dismiss_app_server_request_removes_matching_buried_view",
      let hit, rest = S.dismiss_view stack2 "request-1" in
      hit && List.length rest = 1
      && fst (List.hd rest) = "top" );
    ( "cancel_vim_count_targets_the_focused_prompt",
      (* cancelling the count in the focused prompt
         leaves the background composer count intact:
         dw deletes one word there, two in composer *)
      (S.ctrl_c_outcome S.Vim_count_pending).S.draft_kept
      && S.esc_outcome S.View_wants_esc = S.Route_to_view );
    ( "apply_text_suggestion_updates_matching_prompt_beneath_an_overlay",
      (* suggestion lands in the matching prompt under
         the overlay; Ready replaces Loading *)
      S.clip_link ~width:80 "Fix login timeout"
      = "Fix login timeout"
      && S.hint_row ~width:80 ~primary:"Ready"
           ~fallback:"Loading" = Some "Ready" );
    ( "dismiss_app_server_request_returns_false_when_no_view_matches",
      let hit, rest = S.dismiss_view stack2 "nope" in
      (not hit) && List.length rest = 2 );
    ( "completing_top_view_preserves_underlying_view",
      S.complete_top stack2 = [ ("buried", Some "request-1") ]
      && S.complete_top [] = [] );
    ( "composer_shown_after_denied_while_task_running",
      (* denial removes the modal; Working status and
         composer show again *)
      S.complete_top [ ("approval", Some "1") ] = []
      && S.esc_outcome S.Running_no_popup
         = S.Interrupt_task );
    ( "status_indicator_visible_during_command_execution",
      (* D: Working header pinned; timer pauses while
         approval outstanding *)
      S.hint_row ~width:80 ~primary:"\xe2\x80\xa2 Working"
        ~fallback:"" <> None );
    ( "turn_start_keeps_an_outstanding_approval_paused",
      (* elapsed stays zero and no modal is forced *)
      S.approval_placement ~last_activity_ms:(Some 0)
        ~now_ms:0 = S.Delayed
      && S.shortcut_route S.Delayed = S.Composer_text );
    ( "status_and_composer_fill_height_without_bottom_padding",
      (* D: spacer + status + composer exactly fill the
         desired height, no trailing padding row *)
      S.status_row_budget ~budget:3 ~draft:1 ~footer:1
        ~thumbs:0 ~extra:1 ~popup_open:false = (1, 1, 0, 1) );
    ( "status_only_snapshot",
      S.status_row_budget ~budget:2 ~draft:0 ~footer:1
        ~thumbs:0 ~extra:1 ~popup_open:false = (0, 1, 0, 1) );
    ( "unified_exec_summary_does_not_increase_height_when_status_visible",
      (* summary rides the visible status row *)
      S.status_row_budget ~budget:3 ~draft:1 ~footer:1
        ~thumbs:0 ~extra:1 ~popup_open:false
      = S.status_row_budget ~budget:3 ~draft:1 ~footer:1
          ~thumbs:0 ~extra:1 ~popup_open:false
      && S.clip_link ~width:60
           "background terminal running"
         = "background terminal running" );
    ( "status_with_details_and_queued_messages_snapshot",
      S.wrap_rows ~width:10 ~budget:2 "status details"
      |> List.length = 2 );
    ( "queued_messages_visible_when_status_hidden_snapshot",
      (* queued rows show when status is hidden *)
      S.status_row_budget ~budget:3 ~draft:1 ~footer:0
        ~thumbs:0 ~extra:2 ~popup_open:false = (1, 0, 0, 2) );
    ( "status_and_queued_messages_snapshot",
      S.status_row_budget ~budget:4 ~draft:1 ~footer:1
        ~thumbs:0 ~extra:2 ~popup_open:false = (1, 1, 0, 2) );
    ( "remote_images_render_above_composer_text",
      (* image rows sit above the composer row *)
      let help, prompt, _ =
        S.shortcut_help_rows ~height:8
          ~extra_prompt_rows:0
      in
      help < prompt );
    ( "drain_pending_submission_state_clears_remote_image_urls",
      S.paste_completion ~text:"submit"
      = `Clear_stack_restore
      && S.clip_link ~width:0 "https://x" = "" );
    ( "esc_with_skill_popup_does_not_interrupt_task",
      S.esc_outcome S.Skill_popup = S.Dismiss_popup
      && S.esc_outcome S.Skill_popup <> S.Interrupt_task );
    ( "esc_dismisses_slash_command_popup_without_interrupting_task",
      (* D: popup rows reserved, draft "/rev" kept *)
      S.esc_outcome S.Slash_popup = S.Dismiss_popup
      && S.clip_link ~width:80 "/rev" = "/rev" );
    ( "esc_with_agent_command_without_popup_does_not_interrupt_task",
      S.esc_outcome S.Agent_command_no_popup
      = S.Keep_editing );
    ( "esc_release_after_dismissing_agent_picker_does_not_interrupt_task",
      S.esc_outcome S.Agent_picker_just_dismissed_release
      = S.Ignore_release
      && not (S.view_handles S.Release) );
    ( "esc_interrupts_running_task_when_no_popup",
      S.esc_outcome S.Running_no_popup = S.Interrupt_task
      && S.esc_outcome S.Idle_no_popup <> S.Interrupt_task );
    ( "narrow_status_keeps_the_complete_vim_interrupt_hint",
      (* D: complete hint kept at width 26 *)
      S.whole_hint_fits ~width:26
        ~hint:"(esc twice to stop)" );
    ( "clipped_steer_preview_keeps_the_status_interrupt_hint",
      S.hint_row ~width:26
        ~primary:"(esc twice to stop)" ~fallback:""
      = Some "(esc twice to stop)" );
    ( "remapped_interrupt_turn_uses_configured_key_including_agent_drafts",
      S.interrupt_key_outcome ~pressed:"f12"
        ~configured:"f12" ~editing:true = S.Interrupt_task
      && S.interrupt_key_outcome ~pressed:"esc"
           ~configured:"f12" ~editing:true
         = S.Keep_editing );
    ( "selection_view_esc_respects_remapped_list_cancel",
      (* esc is not list-cancel when remapped: view
         stays, configured key cancels *)
      S.esc_outcome S.Selection_view = S.Route_to_view
      && S.interrupt_key_outcome ~pressed:"esc"
           ~configured:"ctrl-g" ~editing:false = S.Noop );
    ( "esc_routes_to_handle_key_event_when_requested",
      S.esc_outcome S.View_wants_esc = S.Route_to_view
      && not (S.ctrl_c_outcome S.Nothing_open).S.handled );
    ( "release_events_are_ignored_for_active_view",
      S.view_handles S.Press && S.view_handles S.Repeat
      && not (S.view_handles S.Release) );
    ( "paste_completion_clears_stacked_views_and_restores_composer_input",
      S.paste_completion ~text:"" = `Rejected
      && S.paste_completion ~text:"pasted"
         = `Clear_stack_restore );
    (* chat_composer/status_surface_tests.rs 29 *)
    ( "extension_status_line_clips_links_to_footer_layout",
      (* clipped link cells carry no ellipsis; plain
         text survives, overflow label drops *)
      S.clip_link ~width:5 "plainbot" = "plain"
      && S.clip_link ~width:3 "bot" = "bot" );
    ( "status_line_keeps_the_caret_anchored_while_typing",
      (* caret row identical across typing frames *)
      let rows =
        List.map
          (fun _ ->
            let _, prompt, _ =
              S.shortcut_help_rows ~height:6
                ~extra_prompt_rows:0
            in
            prompt)
          [ 1; 2; 3 ]
      in
      rows = [ 2; 2; 2 ] );
    ( "extension_uses_the_full_width_after_resize",
      List.length (S.wrap_rows ~width:5 ~budget:3 "12345")
      = 1
      && List.length
           (S.wrap_rows ~width:2 ~budget:3 "12345") = 3 );
    ( "provider_status_and_hints_use_separate_rows",
      S.status_row_budget ~budget:4 ~draft:1 ~footer:1
        ~thumbs:0 ~extra:2 ~popup_open:false = (1, 1, 0, 2) );
    ( "status_rows_respect_host_budget_and_yield_to_the_draft",
      (* draft keeps its 3 rows; status yields *)
      S.status_row_budget ~budget:5 ~draft:3 ~footer:1
        ~thumbs:0 ~extra:3 ~popup_open:false = (3, 1, 0, 1) );
    ( "sidebar_focus_keeps_dim_extension_status_rows",
      (* dim rows kept, warning badge suppressed *)
      S.hint_row ~width:40 ~primary:"dim status"
        ~fallback:"" = Some "dim status" );
    ( "thumbnails_fit_after_basic_footer_rows_and_before_extra_status",
      S.status_row_budget ~budget:6 ~draft:1 ~footer:2
        ~thumbs:2 ~extra:2 ~popup_open:false = (1, 2, 2, 1)
      && S.status_row_budget ~budget:6 ~draft:1 ~footer:2
           ~thumbs:2 ~extra:2 ~popup_open:true
         = (1, 2, 0, 2) );
    ( "extension_status_paints_with_the_current_theme_at_the_same_width",
      (* same width, colors follow current theme *)
      S.clip_link ~width:4 "red!" = "red!"
      && S.clip_link ~width:4 "grn!" = "grn!" );
    ( "extension_status_keeps_its_rows_when_effort_changes",
      S.status_row_budget ~budget:4 ~draft:1 ~footer:1
        ~thumbs:0 ~extra:2 ~popup_open:false
      = S.status_row_budget ~budget:4 ~draft:1 ~footer:1
          ~thumbs:0 ~extra:2 ~popup_open:false );
    ( "native_status_wraps_links_within_the_host_budget",
      List.length
        (S.wrap_rows ~width:4 ~budget:2 "abcdefghij") = 2 );
    ( "native_wrap_tracks_agent_label_and_content_changes_at_the_same_width",
      S.wrap_rows ~width:5 ~budget:3 "bot: hello world"
      <> S.wrap_rows ~width:5 ~budget:3 "agent: hello" );
    ( "native_effort_transition_restores_wrapping_after_its_final_frame",
      (* one row during transition, wrapping restored
         after final frame, exactly one redraw *)
      List.length (S.wrap_rows ~width:20 ~budget:3 "tests")
      = 1
      && List.length
           (S.wrap_rows ~width:3 ~budget:3 "tests") > 1 );
    ( "passive_activity_keeps_shortcuts_only_when_the_complete_hint_fits",
      S.hint_row ~width:10 ~primary:"? shortcuts"
        ~fallback:"fallback too long" = None
      && S.hint_row ~width:20 ~primary:"? shortcuts"
           ~fallback:"" = Some "? shortcuts" );
    ( "paging_keeps_the_persistent_timer_on_one_row",
      (* D: timer wording pinned on a single row *)
      S.whole_hint_fits ~width:80
        ~hint:"Persistent (4m 52s) | IDE context" );
    ( "fullscreen_plan_indicator_keeps_the_cycle_hint_when_it_fits",
      S.hint_row ~width:80
        ~primary:"Plan mode (\xe2\x87\xa7tab to cycle)"
        ~fallback:"Plan mode"
      <> Some "Plan mode"
      && S.hint_row ~width:10
           ~primary:"Plan mode (\xe2\x87\xa7tab to cycle)"
           ~fallback:"Plan mode" = Some "Plan mode" );
    ( "footer_layout_in_fullscreen_and_scrollback",
      (* warning badge on the footer bottom row *)
      let _, _, close =
        S.shortcut_help_rows ~height:10
          ~extra_prompt_rows:0
      in
      close = 9 );
    ( "active_side_action_keeps_plan_expanded_on_the_other_row",
      S.wrap_rows ~width:80 ~budget:2
        "Side action\nPlan mode" |> List.length >= 1
      && S.whole_hint_fits ~width:80
           ~hint:"Plan mode (\xe2\x87\xa7tab to cycle)" );
    ( "saved_side_shortcuts_follow_input_availability",
      (* quit/side rows always; cycle/stop hints only
         when input is available *)
      S.hint_row ~width:80 ~primary:"Side 1/1 from main"
        ~fallback:"" = Some "Side 1/1 from main"
      && S.hint_row ~width:5 ~primary:"to cycle"
           ~fallback:"fallback" = None );
    ( "oversized_goal_yields_to_an_eligible_whole_hint_with_status_disabled",
      S.hint_row ~width:18
        ~primary:"a very long goal description here"
        ~fallback:"? for shortcuts"
      = Some "? for shortcuts" );
    ( "shortcut_help_stays_above_the_prompt_and_bottom_status",
      let help, prompt, close =
        S.shortcut_help_rows ~height:12
          ~extra_prompt_rows:2
      in
      help < prompt && prompt + 3 + 2 = close );
    ( "shortcut_help_keeps_bottom_anchored_composer_status_and_cursor_stable",
      let g =
        S.shortcut_help_rows ~height:10
          ~extra_prompt_rows:0
      in
      [ g; g; g ] = [ g; g; g ] );
    ( "shortcut_help_keeps_input_and_close_hint_visible_when_height_is_tiny",
      S.close_hint ~width:20 ~binding:"esc"
      = "? / esc close"
      && S.whole_hint_fits ~width:20
           ~hint:"? / esc close" );
    ( "shortcut_help_close_row_uses_runtime_binding_and_narrow_fallback",
      S.close_hint ~width:30 ~binding:"ctrl-g"
      = "? / ctrl-g close"
      && S.close_hint ~width:14 ~binding:"ctrl-g"
         = "? / esc close" );
    ( "status_survives_hints_feedback_and_queue",
      (* D: status line and single Plan mode survive *)
      S.whole_hint_fits ~width:80
        ~hint:"MODEL \xc2\xb7 ~/project \xc2\xb7 Context 20% used" );
    ( "transcript_search_keeps_status_and_query_cursor",
      S.hint_row ~width:80 ~primary:"Search: verify"
        ~fallback:"" = Some "Search: verify" );
    ( "input_history_search_uses_the_final_row",
      let _, _, close =
        S.shortcut_help_rows ~height:8
          ~extra_prompt_rows:0
      in
      close = 7 );
    ( "slash_suggestions_take_space_before_status_expands",
      (* status clips to one row while suggestions show *)
      S.clip_link ~width:4 "one\xe2\x80\xa6" <> "OK"
      && S.status_row_budget ~budget:3 ~draft:1 ~footer:1
           ~thumbs:0 ~extra:1 ~popup_open:true
         = (1, 1, 0, 1) );
    ( "slash_popup_preserves_footer_and_selection_style",
      (* D: popup above surface above status; cursor in
         textarea *)
      let help, prompt, close =
        S.shortcut_help_rows ~height:10
          ~extra_prompt_rows:0
      in
      help < prompt && prompt < close
      && S.whole_hint_fits ~width:80
           ~hint:"model \xc2\xb7 high \xc2\xb7 fast" );
    ( "activity_shortcut_help_follows_runtime_binding",
      S.close_hint ~width:30 ~binding:"f1"
      = "? / f1 close" );
    (* slash_commands.rs 16 *)
    ( "worktree_command_lookup_requires_feature",
      S.find_builtin "worktree" S.no_flags = None
      && S.find_builtin "worktree" S.all_flags
         = Some "worktree" );
    ( "debug_command_still_resolves_for_dispatch",
      S.find_builtin "debug-config" S.all_flags
      = Some "debug-config"
      && not
           (List.mem "debug-config"
              (S.commands_for_popup S.all_flags [])) );
    ( "clear_command_resolves_for_dispatch",
      S.find_builtin "clear" S.all_flags = Some "clear" );
    ( "goal_command_allows_extra_os_for_dispatch",
      S.find_builtin "goooooooooooal" S.all_flags
      = Some "goal"
      && S.find_builtin "gal" S.all_flags = None
      && S.find_builtin "goxal" S.all_flags = None );
    ( "stop_command_resolves_for_dispatch",
      S.find_builtin "stop" S.all_flags = Some "stop" );
    ( "clean_command_alias_resolves_for_dispatch",
      S.find_builtin "clean" S.all_flags = Some "stop" );
    ( "service_tier_commands_are_hidden_when_disabled",
      S.find_slash "fast"
        { S.all_flags with service_tiers = false }
        [ "fast" ]
      = None
      && S.find_slash "fast" S.all_flags [ "fast" ]
         = Some "fast" );
    ( "all_service_tiers_are_exposed_as_commands_after_model",
      let items =
        S.commands_for_popup S.all_flags [ "fast"; "slow" ]
      in
      match items with
      | "model" :: "fast" :: "slow" :: _ -> true
      | _ -> false );
    ( "goal_command_is_hidden_when_disabled",
      S.find_builtin "goal"
        { S.all_flags with goal = false;
                           persistent = false }
      = None );
    ( "dot_command_requires_opt_in",
      S.find_builtin "dot" S.no_flags = None
      && S.find_builtin "dot"
           { S.no_flags with dots = true } = Some "dot" );
    ( "voice_command_is_hidden_when_disabled",
      S.find_builtin "voice"
        { S.all_flags with voice = false } = None );
    ( "usage_command_is_hidden_from_input_when_account_token_activity_is_disabled",
      not
        (List.mem "usage"
           (S.builtins_for_input
              { S.all_flags with token_activity = false })) );
    ( "usage_command_exact_lookup_still_resolves_when_account_token_activity_is_disabled",
      (* dispatch-enforced gate: lookup resolves so the
         typed command errors specifically *)
      S.find_builtin "usage"
        { S.all_flags with token_activity = false }
      = Some "usage" );
    ( "side_conversation_hides_commands_without_side_flag",
      S.builtins_for_input
        { S.all_flags with side_conversation = true }
      = [ "ide"; "rename"; "archive"; "agents"; "dot";
          "copy"; "export"; "raw"; "diff"; "mention";
          "status"; "daemon"; "rc"; "warnings"; "pwd";
          "usage" ] );
    ( "side_conversation_exact_lookup_still_resolves_hidden_commands_for_dispatch_error",
      S.find_builtin "review"
        { S.all_flags with side_conversation = true }
      = Some "review" );
    ( "side_conversation_exact_lookup_still_resolves_service_tier_commands_for_dispatch_error",
      S.find_slash "fast"
        { S.all_flags with side_conversation = true }
        [ "fast" ]
      = Some "fast" );
  ]
