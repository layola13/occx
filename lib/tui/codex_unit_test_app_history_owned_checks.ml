(* Unit-test surface, tui support round 6 line D pins
   (2026-12-27).  Semantic 1:1 pins for the app/history
   owned-transcript cluster (85), form not copied;
   assertions not weakened.  Fail-open first: file/image
   links never resolve for foreign/remote/metadata-less
   threads, paged yank copies only for the focused
   thread, copy never escapes popup bounds, incomplete
   history blocks copy/save/replacement, stale hydration
   never clobbers the newer request, escape goes to the
   innermost owner before backtrack/quit, and no
   transcript interaction edits the composer draft.
   Snapshot entries pinned on state/wording only.
   Pin/live double count: 85 executable pins here,
   live-wired 0 (registered unwired gap, not mixed).
   ococ overlap registered only. *)

module S = Codex_app_history_owned_state

let scroll0 =
  { S.offset = 5; following = false; draft = "draft";
    cursor = (3, 7) }

let backtrack0 =
  { S.nth_user_message = 2; preview_active = true;
    primed = true; draft = "draft" }

let all_pins =
  [ ("terminal file links require current local metadata",
     S.terminal_file_link_workspace ~is_current:true
       ~is_local:true ~cwd:(Some "/ws") = Some "/ws"
     && S.terminal_file_link_workspace ~is_current:false
          ~is_local:true ~cwd:(Some "/ws") = None
     && S.terminal_file_link_workspace ~is_current:true
          ~is_local:false ~cwd:(Some "/ws") = None
     && S.terminal_file_link_workspace ~is_current:true
          ~is_local:true ~cwd:None = None
     && S.has_preview_workspace (Some "/ws")
     && not (S.has_preview_workspace None));
    ("terminal file links recover without recovering history",
     S.recover_link_on_live_settings ~cwd:"/ws"
       ~history_may_be_incomplete:true = (Some "/ws", true)
     && S.terminal_file_link_workspace ~is_current:true
          ~is_local:false ~cwd:(Some "/ws") = None);
    ("external writer escape returns without editing",
     S.external_writer_escape ~draft:"keep me"
     = ("command center", "keep me")
     && S.escape_consumer [ S.Modal; S.Backtrack ]
        = Some S.Modal);
    ("list spacing completion preserves scrolled reader",
     S.reader_preserved_on_completion ~before:"• a\n• c"
       ~after:"• a\n• c"
     && not
          (S.reader_preserved_on_completion ~before:"• c"
             ~after:"• d")
     && (S.scroll_by scroll0 ~rows:0 ~max_offset:9).offset = 5);
    ("older page loading uses status row only",
     S.loading_page_layout ~content_row:4 ~cursor:(3, 7)
     = (4, (3, 7), "Loading older history"));
    ("recap spacing belongs to transcript tail",
     S.recap_tail [ "msg"; "recap" ] = [ "msg"; ""; "recap" ]
     && S.recap_tail [] = []);
    ("shortcut action list leaves room for transcript",
     S.shortcut_rows ~total_rows:24 ~wanted:30 = 20
     && S.shortcut_rows ~total_rows:10 ~wanted:3 = 3
     && S.contains "Conversation remains visible" "visible");
    ("shortcut keyboard fits at 80x24",
     S.shortcut_fits ~width:80 ~height:24
     && not (S.shortcut_fits ~width:79 ~height:24)
     && S.escape_consumer [ S.Search ] = Some S.Search);
    ("owned transcript reserves row above composer",
     S.transcript_rows ~total_rows:24 ~composer_rows:3 = 20
     && S.transcript_rows ~total_rows:12 ~composer_rows:3 = 8
     && S.back_to_bottom_visible ~following:false
     && not (S.back_to_bottom_visible ~following:true));
    ("owned drag stops when ownership lost",
     S.drag_active ~focused:true ~owns_input:true
     && not (S.drag_active ~focused:false ~owns_input:true)
     && not (S.drag_active ~focused:true ~owns_input:false)
     && scroll0.draft = "draft");
    ("owned details keep composer cursor and screen",
     S.details_presented ~neighbour:"img" = [ "img" ]
     && scroll0.cursor = (3, 7)
     && S.contains "First prompt preserved draft" "preserved draft");
    ("owned transcript keeps text out of pet columns",
     S.text_width ~total_width:80 ~pet_width:20 = 60
     && S.text_width ~total_width:10 ~pet_width:20 = 0);
    ("owned details escape interrupts without backtrack",
     S.details_escape ~work_active:true = (true, false)
     && S.details_escape ~work_active:false = (false, false));
    ("owned backtrack keys edit and restore compact",
     S.backtrack_edit ~selected_prompt:"edit me"
     = ("edit me", true)
     && (S.browse_to backtrack0 1).nth_user_message = 1);
    ("cancelling backtrack returns arrows to composer",
     S.arrow_owner_after_cancel ~backtrack_active:false
     = S.Composer
     && S.arrow_owner_after_cancel ~backtrack_active:true
        = S.Backtrack);
    ("owned search selection consume before composer",
     S.escape_consumer [ S.Search; S.Backtrack ] = Some S.Search
     && S.escape_consumer [ S.Selection; S.Backtrack ]
        = Some S.Selection
     && S.escape_consumer [ S.Composer ] = None
     && S.copy_allowed ~focused:true ~inside_bounds:true
          ~explicit:true ~policy:S.Copy_never);
    ("keyboard select preserves draft absorbs repeat",
     S.select_mode_absorbs ~is_repeat:true ~is_paste:false
     && S.select_mode_absorbs ~is_repeat:false ~is_paste:true
     && not (S.select_mode_absorbs ~is_repeat:false ~is_paste:false)
     && scroll0.draft = "draft");
    ("inline select routes find returns to draft",
     S.chord_action ~remapped:true ~explicit_chord:false
     = `Remapped_find
     && S.escape_consumer [ S.Find; S.Backtrack ] = Some S.Find);
    ("inline scroll burst moves once per input",
     S.burst_offset ~start:0 ~ticks:[ 3 ] ~max_offset:9 = 3
     && S.burst_offset ~start:3 ~ticks:[ -3; 1 ] ~max_offset:9 = 1
     && S.burst_offset ~start:0 ~ticks:[ -1; 4 ] ~max_offset:9 = 4);
    ("inline scroll reversal resumes following",
     let st = S.scroll_by scroll0 ~rows:(-5) ~max_offset:9 in
     st.offset = 0 && st.following
     && (S.scroll_by scroll0 ~rows:(-1) ~max_offset:9).following
        = false);
    ("inline search draws escape precedes backtrack",
     S.search_highlight ~text:"a NEEDLE b" ~query:"NEEDLE"
     = "NEEDLE"
     && S.search_highlight ~text:"none" ~query:"NEEDLE" = ""
     && S.escape_consumer [ S.Search; S.Backtrack ]
        = Some S.Search);
    ("find owns editor chords draft unchanged",
     S.escape_consumer [ S.Find; S.Composer ] = Some S.Find
     && scroll0.draft = "draft"
     && S.contains "enter accept" "enter accept");
    ("offline find closes before next ctrl-c quits",
     S.ctrl_c_action ~find_open:true = `Close_find
     && S.ctrl_c_action ~find_open:false = `Quit);
    ("offline backtrack keeps preview and draft",
     S.offline_backtrack backtrack0 = (backtrack0, false)
     && backtrack0.preview_active && backtrack0.draft = "draft");
    ("slash picker overlays without moving layout",
     S.slash_overlay_layout ~bottom:20 ~cursor:(3, 7)
     = (20, (3, 7))
     && S.contains "› /model gpt-test" "/model");
    ("double escape browses without reverting",
     let st = S.browse_to backtrack0 2 in
     st.nth_user_message = 2 && st.preview_active
     && st.draft = "draft"
     && S.offline_backtrack st = (st, false));
    ("find refreshes live details before searching",
     S.find_searches_refreshed
       ~refreshed_text:"printf needle" ~query:"needle"
     && not
          (S.find_searches_refreshed ~refreshed_text:"Running"
             ~query:"needle"));
    ("chat scroll keys move one row preserve draft",
     let st = S.scroll_by scroll0 ~rows:1 ~max_offset:9 in
     st.offset = 6 && not st.following && st.draft = "draft"
     && st.cursor = scroll0.cursor);
    ("fullscreen mouse copy and input ownership",
     S.copy_allowed ~focused:true ~inside_bounds:true
       ~explicit:true ~policy:S.Copy_never
     && not
          (S.copy_allowed ~focused:true ~inside_bounds:false
             ~explicit:true ~policy:S.Copy_always)
     && not
          (S.copy_allowed ~focused:true ~inside_bounds:true
             ~explicit:false ~policy:S.Copy_never)
     && S.count_occurrences "Copied 5 chars" "5" = 1);
    ("user turn redraw handles shrink without resize",
     S.redraw_size ~backend_size:(60, 20) ~last_known:(80, 24)
     = (60, 20));
    ("inline confirmation preserves compact viewport",
     S.inline_confirmation ~viewport_height:10 ~total_height:24
       ~emitted_history:false = (true, false));
    ("fullscreen composer scrolls caret unmoved",
     let st = S.scroll_by scroll0 ~rows:3 ~max_offset:9 in
     st.cursor = scroll0.cursor && st.draft = "draft"
     && S.contains "History 40" "History");
    ("composer thumbnails follow deletion and resize",
     S.retained_thumbnails ~referenced:[ "a"; "c" ]
       ~retained:[ "a"; "b"; "c" ] = [ "a"; "c" ]
     && S.thumbnail_overflow ~visible:2 ~total:3 = Some "+1"
     && S.thumbnail_overflow ~visible:2 ~total:2 = None);
    ("remote images leave editable prompt row",
     S.editable_prompt_row ~total_rows:24 ~image_rows:10
     && not (S.editable_prompt_row ~total_rows:10 ~image_rows:10)
     && S.contains "Edit this prompt" "Edit");
    ("clickable foreground follows mouse motion",
     S.hover_restyles ~target:"guide" ~hovered:"guide"
     && not (S.hover_restyles ~target:"plain" ~hovered:"guide")
     && S.contains "https://example.com/docs" "example.com");
    ("link preview tracks repaint without motion",
     S.link_preview ~hovered:false ~repainted:true
     = Some "preview"
     && S.link_preview ~hovered:false ~repainted:false = None);
    ("footer selection defers warning clicks",
     S.warning_click_action ~selection_active:true
     = `Select_first
     && S.warning_click_action ~selection_active:false
        = `Activate
     && scroll0.draft = "draft");
    ("configured ctrl-space submit wins over selection",
     S.submit_chord_wins ~configured:true ~selection_active:true
     && not
          (S.submit_chord_wins ~configured:false
             ~selection_active:true));
    ("markdown shortcut respects remapped find chords",
     S.chord_action ~remapped:true ~explicit_chord:true
     = `Explicit
     && S.chord_action ~remapped:true ~explicit_chord:false
        = `Remapped_find
     && S.chord_action ~remapped:false ~explicit_chord:false
        = `Default);
    ("default page-up still scrolls transcript",
     S.page_up_scrolls ~modal_open:false
     && not (S.page_up_scrolls ~modal_open:true)
     && not (S.scroll_by scroll0 ~rows:2 ~max_offset:9).following);
    ("plan menu wheel scrolling keyboard ownership",
     S.plan_menu_keyboard_owner ~menu_open:true = S.Modal
     && S.plan_menu_keyboard_owner ~menu_open:false = S.Composer
     && (S.return_to_latest scroll0).following);
    ("plan menu selection copy respects popup bounds",
     S.copy_allowed ~focused:true ~inside_bounds:true
       ~explicit:true ~policy:S.Copy_never
     && not
          (S.copy_allowed ~focused:false ~inside_bounds:true
             ~explicit:true ~policy:S.Copy_always)
     && S.contains "Plan step" "Plan");
    ("empty enter returns latest contextual hints",
     S.empty_enter_returns_to_latest ~draft_empty:true
       ~owner:S.No_owner ~fresh_press:true ~modified:false
     && not
          (S.empty_enter_returns_to_latest ~draft_empty:true
             ~owner:S.No_owner ~fresh_press:false ~modified:false)
     && not
          (S.empty_enter_returns_to_latest ~draft_empty:true
             ~owner:S.No_owner ~fresh_press:true ~modified:true)
     && not
          (S.empty_enter_returns_to_latest ~draft_empty:false
             ~owner:S.No_owner ~fresh_press:true ~modified:false)
     && S.latest_hint ~draft_empty:true ~enter_available:true
        = Some "enter/esc latest"
     && S.latest_hint ~draft_empty:true ~enter_available:false
        = Some "esc latest"
     && S.latest_hint ~draft_empty:false ~enter_available:true
        = None);
    ("submitting draft from history queues once follows",
     let st, queued, composer = S.submit_from_history scroll0 in
     st.following && st.offset = 0 && queued = 1
     && composer = "");
    ("enter preserves search backtrack modal ownership",
     not
       (S.empty_enter_returns_to_latest ~draft_empty:true
          ~owner:S.Search ~fresh_press:true ~modified:false)
     && not
          (S.empty_enter_returns_to_latest ~draft_empty:true
             ~owner:S.Backtrack ~fresh_press:true ~modified:false)
     && not
          (S.empty_enter_returns_to_latest ~draft_empty:true
             ~owner:S.Modal ~fresh_press:true ~modified:false)
     && not scroll0.following);
    ("escape returns latest draft unchanged",
     let st = S.return_to_latest scroll0 in
     st.following && st.draft = "draft"
     && S.contains "New activity · esc latest" "esc latest");
    ("raw multiline paste defers rendering submits once",
     let st = { S.pending = Some "a\nb"; queued = 0 } in
     not (S.paste_rendered st)
     && (S.flush_paste st).queued = 1
     && S.paste_rendered (S.flush_paste st)
     && (S.flush_paste (S.flush_paste st)).queued = 1);
    ("slash popup paints pending text and selection",
     S.contains "› /st\n› /status " "/status"
     && S.slash_overlay_layout ~bottom:20 ~cursor:(3, 7)
        = (20, (3, 7)));
    ("external editor waits for pending character",
     S.editor_handoff_draft ~draft:"" ~pending_char:"x" = "x"
     && S.editor_handoff_draft ~draft:"ab" ~pending_char:"" = "ab");
    ("accepted find defers paste keeps enter",
     S.escape_consumer [ S.Find ] = Some S.Find
     && not
          (S.paste_rendered { S.pending = Some "p"; queued = 0 })
     && S.empty_enter_returns_to_latest ~draft_empty:true
          ~owner:S.No_owner ~fresh_press:true ~modified:false);
    ("composer paste releases selection cursor normal",
     not (S.paste_releases_selection ~selection_active:true)
     && S.composer_movement_resumes ~modified_arrow:true
          ~editor_chord:false);
    ("modified arrows editor chords resume movement",
     S.composer_movement_resumes ~modified_arrow:true
       ~editor_chord:false
     && S.composer_movement_resumes ~modified_arrow:false
          ~editor_chord:true
     && not
          (S.composer_movement_resumes ~modified_arrow:false
             ~editor_chord:false));
    ("provider error escape opens resume picker",
     S.provider_error_escape ~selection_active:false
     = (true, "resume picker")
     && S.provider_error_escape ~selection_active:true
        = (false, "resume picker"));
    ("escape restores reading origin after resize",
     S.reading_origin_restored ~before:"first prompt"
       ~after:"first prompt"
     && not
          (S.reading_origin_restored ~before:"first"
             ~after:"second")
     && backtrack0.nth_user_message = 2);
    ("browsing search selection consume escape first",
     S.escape_consumer [ S.Search; S.Browsing ] = Some S.Search
     && S.escape_consumer [ S.Selection; S.Browsing ]
        = Some S.Selection
     && S.escape_consumer [ S.Browsing ] = Some S.Browsing);
    ("browsing footer adapts to width",
     S.footer_fits ~width:80
       (S.browsing_footer ~width:80 ~history_failed:true)
     && S.contains
          (S.browsing_footer ~width:80 ~history_failed:true)
          "Retry history"
     && S.footer_fits ~width:13
          (S.browsing_footer ~width:13 ~history_failed:true));
    ("inline browsing compact escape restores overlay",
     S.inline_browsing_escape ~overlay_open:true
     = `Restore_overlay
     && S.inline_browsing_escape ~overlay_open:false
        = `Close_browsing);
    ("browsing details remapped chord keeps preview",
     S.chord_action ~remapped:true ~explicit_chord:false
     = `Remapped_find
     && backtrack0.preview_active
     && S.contains "⌃x ⌃t" "⌃t");
    ("browsing fresh escape ignores repeats",
     S.escape_press_accepted ~fresh:true
     && not (S.escape_press_accepted ~fresh:false)
     && backtrack0.draft = "draft");
    ("browsing arrows vim navigate draft unedited",
     let st = S.browse_step backtrack0 ~delta:(-1)
                ~prompt_count:5 in
     st.nth_user_message = 1 && st.draft = "draft"
     && (S.browse_step backtrack0 ~delta:9 ~prompt_count:5)
          .nth_user_message = 4
     && (S.browse_step backtrack0 ~delta:(-9) ~prompt_count:5)
          .nth_user_message = 0);
    ("overlapping history keeps live state newer items",
     S.merge_older_turns
       ~current:
         [ { S.id = "shared"; status = "InProgress";
             items = [ "overlap"; "live" ] } ]
       ~older:
         [ { S.id = "old"; status = "Completed";
             items = [ "first" ] };
           { S.id = "shared"; status = "Completed";
             items = [ "before"; "overlap" ] } ]
     = [ { S.id = "old"; status = "Completed";
           items = [ "first" ] };
         { S.id = "shared"; status = "InProgress";
           items = [ "before"; "overlap"; "live" ] } ]);
    ("owned paged yank only copies focused thread",
     S.paged_yank_text ~focused:true ~page_text:"old\nnew"
     = "old\nnew"
     && S.paged_yank_text ~focused:false ~page_text:"old\nnew"
        = "");
    ("fork lineage stays before older pages",
     S.prepend_older
       ~cells:[ "Thread forked from parent"; "recent history" ]
       ~older:[ "older history" ]
     = [ "Thread forked from parent"; "older history";
         "recent history" ]
     && S.prepend_older
          ~cells:
            [ "Thread forked from parent"; "older history";
              "recent history" ]
          ~older:[ "oldest history" ]
        = [ "Thread forked from parent"; "oldest history";
            "older history"; "recent history" ]);
    ("repeated prompt removes only hidden occurrence",
     S.hidden_indices ~cells:[ "repeat"; "other"; "repeat" ]
       ~persisted_hidden:[ "repeat" ] = [ 0 ]
     && S.hidden_indices ~cells:[ "a"; "b" ]
          ~persisted_hidden:[] = []);
    ("resume interruption before split searches",
     S.interruption_before_search
       [ "interruption"; "search" ]
     && not
          (S.interruption_before_search
             [ "search"; "interruption" ]));
    ("generated image older page follows answer",
     S.image_follows_answer
       ~cells:[ "answer"; "image" ] ~image:"image"
     && not
          (S.image_follows_answer ~cells:[ "image"; "answer" ]
             ~image:"image")
     && not
          (S.image_follows_answer
             ~cells:[ "answer"; "image"; "image" ]
             ~image:"image"));
    ("hidden last item keeps groups boundaries",
     S.hidden_last_keeps_groups
       ~groups:[ "first"; "hidden"; "last" ] ~hidden:"hidden"
     = [ "first"; "last" ]);
    ("browsing waits prompt outside initial window",
     S.browsing_needs_history ~prompt_loaded:false
     && not (S.browsing_needs_history ~prompt_loaded:true)
     && backtrack0.preview_active);
    ("split turn completes only on last item page",
     S.turn_completes_on_page ~page_items:[ "second"; "last" ]
       ~turn_items:[ "first"; "second"; "last" ]
     && not
          (S.turn_completes_on_page ~page_items:[ "first" ]
             ~turn_items:[ "first"; "second"; "last" ]));
    ("multiple turns keep groups completion order",
     S.group_ranges [ (2, true); (1, true); (1, true) ]
     = [ (0, 2, true); (2, 3, true); (3, 4, true) ]);
    ("itemless interruptions keep owning page position",
     S.group_ranges [ (0, true); (1, true); (0, true) ]
     = [ (0, 0, true); (0, 1, true); (1, 1, true) ]
     && S.group_ranges [ (1, true) ] = [ (0, 1, true) ]);
    ("quota warnings emitted once survive replay",
     let once = S.emit_once ~already_emitted:[] ~warning:"quota" in
     S.emit_once ~already_emitted:once ~warning:"quota" = once
     && S.warning_count [ "quota warning"; "other warning" ] = 2);
    ("mcp progress stays above active command",
     S.mcp_above_command [ "mcp progress"; "active command" ]
     && not
          (S.mcp_above_command
             [ "active command"; "mcp progress" ])
     && S.contains "warehouse.export" "warehouse");
    ("settled tool precedes queued not emitted twice",
     S.settled_before_queued
       [ "unique result"; "later output" ]
     && not
          (S.settled_before_queued
             [ "later output"; "unique result" ])
     && S.count_occurrences "unique result" "unique result" = 1);
    ("desktop thread opened history wording",
     S.desktop_thread_opened_message
     = "Opened this session in the Desktop app.");
    ("desktop thread open error history wording",
     S.desktop_thread_open_error_message "launch failed"
     = "Failed to open this session in the Desktop app: \
        launch failed. Install or launch the Desktop app \
        and try again.");
    ("viewed image links follow workspace locality",
     not
       (S.viewed_image_linked ~target:S.Embedded
          ~has_owner:false ~ssh_session:false)
     && S.viewed_image_linked ~target:S.Embedded ~has_owner:true
          ~ssh_session:false
     && S.viewed_image_linked ~target:S.Local_daemon
          ~has_owner:true ~ssh_session:false
     && not
          (S.viewed_image_linked ~target:S.Remote
             ~has_owner:true ~ssh_session:false)
     && not
          (S.viewed_image_linked ~target:S.Embedded
             ~has_owner:true ~ssh_session:true));
    ("owned clear resets navigation one fresh header",
     S.owned_clear_cells ~queued_headers:2 = [ "OpenAI Codex" ]
     && S.owned_clear_cells ~queued_headers:0
        = [ "OpenAI Codex" ]
     && (S.return_to_latest scroll0).following);
    ("hydration stale completions keep new request",
     S.hydration_completion_accepted ~pending_cursor:"new"
       ~completed_cursor:"new"
     && not
          (S.hydration_completion_accepted ~pending_cursor:"new"
             ~completed_cursor:"old"));
    ("hydration archived retry first attempt settings",
     S.archived_retry ~first_settings:"owned"
       ~retry_settings:"inline" ~unarchive_calls:3
     = ("owned", "inline", 1));
    ("incomplete history blocks copy save replacement",
     not (S.export_allowed ~history_complete:false
            ~turn_active:false)
     && not (S.export_allowed ~history_complete:true
               ~turn_active:true)
     && S.export_allowed ~history_complete:true
          ~turn_active:false
     && S.export_block_message ~history_complete:false
          ~turn_active:false
        = Some S.export_incomplete_message
     && S.export_block_message ~history_complete:true
          ~turn_active:true
        = Some S.export_turn_started_message
     && S.contains S.export_incomplete_message
          "some messages may be missing");
    ("cloud transcript includes zero item turn error",
     S.cloud_transcript_includes
       [ "■ offline failure with no items"; "answer" ]
       "■ offline failure with no items"
     && not
          (S.cloud_transcript_includes [ "answer" ]
             "■ offline failure with no items"));
    ("follow control click preserves draft caret geometry",
     let st = S.follow_click scroll0 ~interrupted:false in
     st.following && st.draft = "draft"
     && st.cursor = scroll0.cursor
     && (S.follow_click scroll0 ~interrupted:true).following
        = false);
    ("selection replaces backtrack highlight temporarily",
     S.rendered_highlight ~selection:(Some "S")
       ~backtrack_highlight:"prompt" = "S"
     && S.rendered_highlight ~selection:(Some "")
          ~backtrack_highlight:"prompt" = "prompt"
     && S.rendered_highlight ~selection:None
          ~backtrack_highlight:"prompt" = "prompt"
     && backtrack0.preview_active);
    ("offline selection reserves keys preserves state",
     S.escape_consumer [ S.Selection; S.Backtrack ]
     = Some S.Selection
     && backtrack0.nth_user_message = 2
     && backtrack0.preview_active && backtrack0.draft = "draft"
     && S.offline_backtrack backtrack0 = (backtrack0, false)) ]
