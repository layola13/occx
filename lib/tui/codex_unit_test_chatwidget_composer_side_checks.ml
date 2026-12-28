(* Unit-test surface, eleventh expansion pins (tui line,
   2026-12-27).  Semantic 1:1 pins for chatwidget
   composer_submission (88) + side (13), form not copied;
   assertions not weakened.  Fail-open first: hidden-shell
   paste literal on every restore path, parent-owned/side
   rejection without submit, modal/disabled/shift-enter
   never submit, inaccessible mentions never bind, image
   prep failure restores without submitting, unconfirmed
   reconnect never resent.  Snapshot entries pinned on
   state/wording only.  ococ overlap registered only. *)

module S = Codex_chatwidget_composer_side_state

let payload = "!echo " ^ String.make 1000 'x'
let literal p = S.Literal_user_turn p
let draft text = S.draft_of text

let all_pins =
  [ ("cloud recovery fills gap without replacing active copy",
     S.recovery_insert ~existing:[ "Repeat"; "Later" ] ~gap:"Gap"
       ~position:1
     = [ "Repeat"; "Gap"; "Later" ]
     && S.recovery_insert ~existing:[ "Repeat"; "Other"; "Repeat" ]
          ~gap:"Repeat" ~position:0
        = [ "Repeat"; "Other"; "Repeat" ]);
    ("cloud recovery settles admitted turn before stream start",
     let s = S.admitted_settle ~turn_live:true ~queued:[ "next prompt" ] in
     (not s.can_send_next) && s.queued_texts = [ "next prompt" ]
     && s.pending_text = "Queued behind the live turn"
     && s.input_turn_id = Some "admitted"
     && (S.admitted_settle ~turn_live:false ~queued:[ "next prompt" ])
          .can_send_next);
    ("cloud connection keeps editable draft until session arrives",
     S.cloud_connection_gate ~session_arrived:false ~draft:"abc"
     = (false, "abc", false)
     && S.cloud_connection_gate ~session_arrived:true ~draft:"abc"
        = (true, "abc", true)
     && S.cloud_connecting_hint = "Connecting to Cloud…");
    ("disconnected tab keeps exact exit out of queue",
     S.disconnected_exit ~connected:false ~text:"/exit"
       ~queued:[ "already queued" ]
     = ("/exit", [ "already queued" ]));
    ("reconnect keeps split command unselected in new widget",
     S.reconnect_restore ~split_command:"/rev" ~popup_dismissed:false
     = ("/rev", true, true));
    ("reconnect keeps dismissed command popup closed",
     S.reconnect_restore ~split_command:"/review" ~popup_dismissed:true
     = ("/review", false, true));
    ("reconnect queues enter and resumes ordinary submission",
     S.reconnect_enter_sequence ~resumed:false
       ~queued:[ "queued prompt" ] ~editing:"still editing"
     = ([], [ "queued prompt" ], "still editing")
     && S.reconnect_enter_sequence ~resumed:true
          ~queued:[ "queued prompt" ] ~editing:"still editing"
        = ([ "prompt"; "submit" ], [], "still editing"));
    ("alt v pastes pager remap sends queue remap",
     S.alt_v_decision ~remap:"pager" ~task_running:true = S.Paste_image
     && S.alt_v_decision ~remap:"queue" ~task_running:false
        = S.Send_submit
     && S.alt_v_decision ~remap:"queue" ~task_running:true
        = S.Queue_submit);
    ("composer submission sends once and requests latest",
     S.submit_once ~text:"**send once**"
     = (1, [ "**send once**" ], ""));
    ("dot composer sends expanded paste only to open room",
     S.dot_send ~room:(Some "review-room") ~expanded_text:payload
     = ([ ("review-room", payload, None) ], []));
    ("dot reply accepts clipboard file images text only model",
     S.dot_reply_images ~model_supports_image:false
       ~clipboard:[ "clip.png" ] ~file:[ "diagram.HEIF" ]
     = (2, "")
     && not (S.contains "" "diagram.HEIF"));
    ("dot composer restores rejected image drafts",
     let d = draft "Keep this caption." in
     S.dot_image_gate ~remote_count:1 ~local_count:0 ~draft:d
     = (false, d, Some S.dot_remote_notice)
     && S.dot_image_gate ~remote_count:0 ~local_count:11 ~draft:d
        = (false, d, Some S.dot_too_many_notice)
     && S.dot_remote_notice
        = "• Attach this image from a local file to send it to your Dot."
     && S.dot_too_many_notice
        = "• Send up to 10 images in one Dot message.");
    ("dot reply quote separate from draft",
     S.dot_quote_lines ~author:"Review Dot"
       ~quote:"Which change should we try first?"
     = [ "↪ Replying to Review Dot  Esc cancel";
         "Which change should we try first?" ]
     && S.dot_reply_send ~draft_text:"Start with the composer."
          ~message_id:"original"
        = (("Start with the composer.", "original"), None));
    ("user submission does not commit recap loading",
     S.submission_history_cells ~recap_loading:true
     = [ "UserHistoryCell" ]);
    ("hidden shell paste submits literal prompt",
     S.paste_label payload
     = Printf.sprintf "[Pasted Content %d chars]" (String.length payload)
     && S.hidden_shell_through S.Direct payload = literal payload);
    ("hidden shell paste recalled history literal",
     S.hidden_shell_through S.History_recall payload = literal payload);
    ("hidden shell paste queued during turn literal",
     S.hidden_shell_through S.Queued_during_turn payload
     = literal payload);
    ("hidden shell paste restored queue edit literal",
     S.hidden_shell_through S.Queue_edit payload = literal payload);
    ("hidden shell paste restored interrupt literal",
     S.hidden_shell_through S.Interrupt_restore payload = literal payload);
    ("hidden shell paste restored image rejection literal",
     S.hidden_shell_through S.Image_rejection payload = literal payload);
    ("hidden shell paste restored unavailable model literal",
     S.hidden_shell_through S.Unavailable_model payload
     = literal payload);
    ("rejected hidden shell paste preserves colliding draft paste",
     S.rejected_paste_join ~payload ~draft_payload:"!echo draft"
     = payload ^ "\n!echo draft"
     && S.classify_submission ~no_shell:true
          ~text:(payload ^ "\n!echo draft")
        = literal (payload ^ "\n!echo draft"));
    ("hidden shell paste queued before session literal",
     S.hidden_shell_through S.Queued_before_session payload
     = literal payload);
    ("parent owned blocks all direct input entry points",
     let d = draft "keep me" in
     List.for_all
       (fun e ->
         S.parent_owned_gate ~parent_owned:true e ~draft:d
         = (false, d, []))
       [ S.Typing; S.Paste; S.Enter_submit; S.Slash_dispatch;
         S.Compact_op ]);
    ("parent owned blocks settings shortcuts",
     let d = draft "keep me" in
     List.for_all
       (fun e ->
         S.parent_owned_gate ~parent_owned:true e ~draft:d
         = (false, d, []))
       [ S.Settings_shortcut; S.Reasoning_shortcut;
         S.Collaboration_switch ]);
    ("disconnect restores initial prompt without submitting",
     S.disconnect_initial_restore ~initial:"CLI prompt"
       ~typed:"typed draft"
     = ("CLI prompt\ntyped draft", []));
    ("parent owned restores pending initial prompt",
     S.parent_initial_restore ~pending:"pending prompt"
     = ("pending prompt", None, []));
    ("parent owned preserves queued input before draining",
     S.parent_queue_drain ~parent_owned:true ~queued:[ "queued" ]
     = (false, [ "queued" ], []));
    ("handoff image survives model rejection submission failure",
     let d =
       { S.empty_draft with text = "[Image #1]";
         local_images = [ "handoff.png" ] }
     in
     S.handoff_image_stage ~stage:"rejected_paste" ~draft:d
     = (d, false, [])
     && S.handoff_image_stage ~stage:"model_rejection" ~draft:d
        = (d, false, [])
     && S.handoff_image_stage ~stage:"submission_failure" ~draft:d
        = (d, false, [])
     && S.handoff_image_stage ~stage:"capable_submit" ~draft:d
        = (S.empty_draft, false, [ "[Image #1]" ]));
    ("local clipboard image does not turn held bang shell",
     let d = S.clipboard_bang_draft ~image_label:"[Image #1]" in
     d.text = "[Image #1]!\n" && d.no_shell
     && S.classify_submission ~no_shell:d.no_shell ~text:d.text
        = literal "[Image #1]!\n");
    ("submission preserves text elements local images",
     let d =
       { S.empty_draft with text = "[Image #1] submit";
         elements = [ "[Image #1]" ];
         local_images = [ "/tmp/submitted.png" ] }
     in
     let s =
       S.build_submission ~draft:d ~permission_profile:None
         ~legacy_snapshot:false
     in
     List.length s.items = 2 && s.summary = None
     && s.stored_text = "[Image #1] submit"
     && s.stored_elements = [ "[Image #1]" ]
     && s.stored_local = [ "/tmp/submitted.png" ]
     && s.stored_remote = []);
    ("submission includes configured active permission profile",
     (S.build_submission ~draft:(draft "hi")
        ~permission_profile:(Some "workspace-write")
        ~legacy_snapshot:false)
       .active_permission_profile
     = Some "workspace-write");
    ("submission omits permission profile legacy snapshot",
     (S.build_submission ~draft:(draft "hi")
        ~permission_profile:(Some "workspace-write")
        ~legacy_snapshot:true)
       .active_permission_profile
     = None);
    ("submission remote local keeps local placeholder numbering",
     S.mixed_placeholder ~remote_count:1 ~local_index:0 = "[Image #2]"
     && (let d =
           { S.empty_draft with text = "[Image #2] submit mixed";
             elements = [ "[Image #2]" ];
             local_images = [ "/tmp/submitted-mixed.png" ];
             remote_images = [ "https://example.com/remote.png" ] }
         in
         let s =
           S.build_submission ~draft:d ~permission_profile:None
             ~legacy_snapshot:false
         in
         List.length s.items = 3
         && s.stored_remote = [ "https://example.com/remote.png" ]));
    ("enter only remote images submits user turn",
     S.remote_only_enter ~key:S.Enter ~modal_active:false
       ~input_disabled:false
       ~remote:[ "https://example.com/remote.png" ]
     = (true, [], [ "https://example.com/remote.png" ]));
    ("shift enter only remote images does not submit",
     S.remote_only_enter ~key:S.Shift_enter ~modal_active:false
       ~input_disabled:false
       ~remote:[ "https://example.com/remote.png" ]
     = (false, [ "https://example.com/remote.png" ], []));
    ("enter only remote images modal active does not submit",
     S.remote_only_enter ~key:S.Enter ~modal_active:true
       ~input_disabled:false
       ~remote:[ "https://example.com/remote.png" ]
     = (false, [ "https://example.com/remote.png" ], []));
    ("enter only remote images input disabled does not submit",
     S.remote_only_enter ~key:S.Enter ~modal_active:false
       ~input_disabled:true
       ~remote:[ "https://example.com/remote.png" ]
     = (false, [ "https://example.com/remote.png" ], []));
    ("submission prefers selected duplicate skill path",
     S.select_skills ~selected_paths:[ "/user/skills/review" ]
       ~plugin_mentions:[]
     = [ "/user/skills/review" ]);
    ("plugin mention does not suppress same name skill",
     S.select_skills ~selected_paths:[ "/skills/same" ]
       ~plugin_mentions:[ "same" ]
     = [ "/skills/same" ]);
    ("blocked image restore preserves mention bindings",
     let d =
       { (draft "see $file [Image #1]") with mentions = [ "$file" ];
         elements = [ "$file"; "[Image #1]" ] }
     in
     S.blocked_restore ~draft:d = d
     && S.contains (S.blocked_image_warning "gpt-test")
          "does not support image inputs");
    ("blocked image restore remote keeps local placeholder mapping",
     let d =
       { S.empty_draft with text = "[Image #2] before [Image #1]";
         local_images = [ "local.png" ];
         remote_images = [ "https://example.com/remote.png" ] }
     in
     S.blocked_restore ~draft:d = d);
    ("draft handoffs preserve literal and shell bang",
     let lit = { (draft payload) with no_shell = true } in
     S.handoff_draft ~draft:lit = lit
     && S.classify_submission ~no_shell:true ~text:payload
        = literal payload
     && S.classify_submission ~no_shell:false ~text:"!pwd"
        = S.Shell_command "pwd");
    ("startup draft handoff preserves cursor large paste",
     let d =
       { (draft "hello [Pasted Content 1000 chars]") with
         large_pastes = [ payload ] }
     in
     S.handoff_draft ~draft:d = d && d.cursor = String.length d.text);
    ("startup draft handoff merges existing prompt images pastes",
     let existing =
       { (draft "existing") with local_images = [ "a.png" ];
         large_pastes = [ "paste-a" ] }
     in
     let startup =
       { (draft "startup") with local_images = [ "b.png" ];
         large_pastes = [ "paste-b" ] }
     in
     let merged = S.startup_merge ~existing ~startup in
     merged.text = "existing\nstartup"
     && merged.local_images = [ "a.png"; "b.png" ]
     && merged.large_pastes = [ "paste-a"; "paste-b" ]);
    ("startup draft handoff rebases cursor colliding large pastes",
     S.startup_cursor_rebase ~cursor:10 ~colliding_prefix_len:25 = 35);
    ("startup draft handoff preserves cleared history",
     S.enqueue_history ~text:"cleared" ~times:0 = []
     && S.disconnect_initial_restore ~initial:"" ~typed:""
        = ("", []));
    ("startup draft handoff keeps vim insert nonempty",
     (draft "nonempty").text <> ""
     && S.pending_steer_escape ~vim_insert:true ~remapped_binding:false
        = (true, false, []));
    ("startup draft handoff syncs file search interior cursor",
     S.startup_file_search ~protected_view:false ~input_enabled:true
       ~query:"src"
     = Some "src");
    ("startup draft file search waits protected view enabled input",
     S.startup_file_search ~protected_view:true ~input_enabled:true
       ~query:"src"
     = None
     && S.startup_file_search ~protected_view:false ~input_enabled:false
          ~query:"src"
        = None
     && S.startup_file_search ~protected_view:false ~input_enabled:true
          ~query:"src"
        = Some "src");
    ("queued restore remote images keeps local placeholder mapping",
     let d =
       { S.empty_draft with text = "[Image #2] queued";
         cursor = String.length "[Image #2] queued";
         local_images = [ "local.png" ];
         remote_images = [ "https://example.com/remote.png" ] }
     in
     S.blocked_restore ~draft:d = d);
    ("restored message preserves existing draft attachments",
     let existing =
       { (draft "existing draft") with local_images = [ "keep.png" ] }
     in
     let restored = draft "restored message" in
     let merged = S.restore_preserving ~existing ~restored in
     merged.text = "restored message\nexisting draft"
     && merged.local_images = [ "keep.png" ]);
    ("interrupted turn restore keeps active mode resubmission",
     S.interrupted_restore ~mode:"plan" ~text:"Implement the plan."
     = ("Implement the plan.", [], "plan"));
    ("remap placeholders uses attachment labels",
     S.remap_placeholders
       ~text:"[Image #2] before [Image #1]" ~next_label:3
     = ("[Image #4] before [Image #3]",
        [ "[Image #3]"; "[Image #4]" ], 5));
    ("remap placeholders byte ranges placeholder missing",
     S.remap_placeholders
       ~text:"[Image #2] before [Image #1]" ~next_label:3
     = ("[Image #4] before [Image #3]",
        [ "[Image #3]"; "[Image #4]" ], 5));
    ("empty enter during task does not queue",
     S.empty_enter_queue ~task_running:true ~text:"" ~queued:[] = []
     && S.empty_enter_queue ~task_running:true ~text:"  "
          ~queued:[ "kept" ]
        = [ "kept" ]);
    ("output free esc interrupt keeps prompt blank composer",
     S.output_free_interrupt ~key:S.Esc ~prompt:"do the thing"
     = ("do the thing", ""));
    ("output free ctrl c interrupt keeps prompt blank composer",
     S.output_free_interrupt ~key:S.Ctrl_c ~prompt:"do the thing"
     = ("do the thing", ""));
    ("pending steer esc does not steal vim insert escape",
     S.pending_steer_escape ~vim_insert:true ~remapped_binding:false
     = (true, false, [])
     && S.pending_steer_escape ~vim_insert:false ~remapped_binding:false
        = (false, true, [ "Interrupt" ]));
    ("pending steer interrupt uses remapped binding",
     S.pending_steer_escape ~vim_insert:true ~remapped_binding:true
     = (false, true, [ "Interrupt" ]));
    ("interrupted reopened steer keeps receipt while parked",
     S.reopened_steer ~parked_receipt:"receipt-1" ~newer:"new steer"
     = ("receipt-1", "new steer", "draft", []));
    ("cloud interrupt retries only discarded steer after handoff",
     S.cloud_interrupt_retry ~receipt:"discarded"
       ~discarded:"change direction"
     = [ "change direction" ]
     && S.cloud_interrupt_retry ~receipt:"saved"
          ~discarded:"change direction"
        = []
     && S.cloud_interrupt_retry ~receipt:"legacy saved"
          ~discarded:"change direction"
        = []);
    ("cloud follow up returns draft either interrupt succeeds",
     S.cloud_follow_up ~interrupt_succeeded:true
       ~follow_up:"before both interrupts"
       ~queued:[ "after both interrupts" ]
     = ("before both interrupts", [ "after both interrupts" ], true, []));
    ("rejected cloud follow up keeps new draft separate",
     S.rejected_follow_up ~new_draft:"new draft" ~queued:[ "!first" ]
     = ("new draft", [ "!first" ], "Unsent", true, false));
    ("resumed steers reconcile client id hold unmatched",
     S.resumed_steers ~matched_ids:[ "a" ]
       ~steers:[ ("a", "same text"); ("b", "next draft") ]
     = ([ "next draft" ], true, false)
     && S.resumed_steers ~matched_ids:[ "a"; "b" ]
          ~steers:[ ("a", "same text"); ("b", "next draft") ]
        = ([], false, false));
    ("restore thread input state applies running state policy",
     let running = S.restore_policy "running" in
     running.agent_running && running.task_running
     && running.pending_start && running.submit_after_interrupt
     && running.pending_steers = 1
     && (let recovered = S.restore_policy "recovered" in
         recovered.suppress_autosend && recovered.recovered_queue
         && recovered.pending_steers = 1)
     && (let idle = S.restore_policy "idle" in
         (not idle.agent_running) && idle.pending_steers = 0
         && idle.safety_prompt = None));
    ("default shortcuts edit most recent queued message",
     S.edit_most_recent_queued [ "first queued"; "second queued" ]
     = ("second queued", [ "first queued" ]));
    ("unbound queued message edit does not fall back alt up",
     S.queued_edit_hint ~bound:false ~chords:"Alt+Up" = None
     && S.edit_most_recent_queued [ "only queued" ]
        = ("only queued", []));
    ("queued message edit hint displays configured chords",
     S.queued_edit_hint ~bound:true ~chords:"Ctrl+Up"
     = Some "edit last queued message: Ctrl+Up");
    ("enqueueing history prompt multiple times stable",
     S.enqueue_history ~text:"repeat me" ~times:3
     = [ "repeat me"; "repeat me"; "repeat me" ]);
    ("submit ignores inaccessible app mentions from bindings",
     S.bind_app_mentions [ ("figma", true); ("secret-app", false) ]
     = [ "figma" ]);
    ("display from inputs matches flattened shape",
     S.display_from_inputs [ "hello "; "world" ] = "hello world");
    ("display from inputs hides prompt context",
     S.hide_prompt_context
       "# Context from my IDE setup:\n\n## Active file: src/lib.rs\n\n\
        ## My request for Codex:\nAsk $figma"
     = "Ask $figma");
    ("task plugin mentions same name keep prompt order",
     S.mention_order [ "task:same"; "plugin:same"; "skill:same" ]
     = [ "task:same"; "plugin:same"; "skill:same" ]);
    ("task mention submission transcript preserves visible title",
     let visible, wire =
       S.task_mention_wire ~title:"Review database migration"
         ~thread_id:"task-123"
     in
     visible = "Inspect @Review database migration"
     && S.contains wire "MUST call `read_thread`"
     && S.contains wire "\"threadId\":\"task-123\"");
    ("switching task hosts keeps only supported reference position",
     S.task_host_switch ~host:"cloud" ~supported:"cloud-task"
       ~unsupported:"local-task"
     = ([ "cloud-task" ], true)
     && S.task_host_switch ~host:"local" ~supported:"local-task"
          ~unsupported:"cloud-task"
        = ([], false));
    ("committed hidden prompt context renders local images",
     S.committed_hidden_context ~local_images:[ "local.png" ]
     = ("", [ "local.png" ]));
    ("interrupt restores queued messages into composer",
     S.interrupt_restore_queue ~queued:[ "first"; "second" ]
       ~existing:""
     = ("first\nsecond", [], false, []));
    ("interrupt prepends queued before existing composer text",
     S.interrupt_restore_queue ~queued:[ "queued" ] ~existing:"draft"
     = ("queued\ndraft", [], false, []));
    ("reconnect resumes unsent reconciles confirmed submissions",
     S.reconnect_reconcile ~confirmed:true ~queued:[ "next" ]
     = (true, [ "next" ], None)
     && S.reconnect_reconcile ~confirmed:false ~queued:[ "first message" ]
        = (false, [ "first message" ],
           Some
             "• Couldn't confirm whether “first message” was sent. It \
              hasn't been resent."));
    ("reconnect keeps queue paused after pending compact",
     S.pending_compact_gate ~pending_compact:true
       ~queued:[ "follow-up" ]
     = (false, [ "follow-up" ], []));
    ("image submission portable new turns and steers",
     S.portable_image_wire ~path:"/tmp/local.png"
     = "data:image/png;base64,portable"
     && not
          (S.contains
             (S.portable_image_wire ~path:"/tmp/local.png") "/tmp/"));
    ("image preparation failure restores full input no submit",
     let d =
       { (draft "describe [Image #1]") with
         local_images = [ "photo.png" ] }
     in
     S.image_prep_failure ~draft:d ~queued:[ "follow-up" ]
     = (d, [ "follow-up" ], [], false));
    ("image preparation responsive preserves pending input",
     S.image_prep_scenario "cloud_loss" = ("describe", 1, false)
     && S.image_prep_scenario "model_change"
        = ("describe\nnew draft", 1, false)
     && S.image_prep_scenario "escape" = ("describe\nx", 2, false)
     && S.image_prep_scenario "parent_owned" = ("describe", 1, false)
     && S.image_prep_scenario "interrupt"
        = ("earlier\ndescribe\nx", 0, false)
     && S.image_prep_scenario "disconnect" = ("describe", 1, false)
     && S.reconnecting_line = "Reconnecting to server…"
     && not (S.contains S.reconnecting_line "1h"));
    ("archived view preserves pending steer interrupt arrives",
     S.archived_preserve ~pending_steers:[ "steer" ]
       ~draft:"retained draft"
     = ([ "steer" ], "retained draft", true, []));
    ("archived view preserves initial prompt dismisses search",
     S.disconnect_initial_restore ~initial:"CLI prompt"
       ~typed:"typed draft"
     = ("CLI prompt\ntyped draft", [])
     && S.archived_preserve ~pending_steers:[] ~draft:"typed draft"
        = ([], "typed draft", true, []));
    ("provider error recovers only rejected steer",
     S.provider_error_recover ~accepted:[ "accepted" ]
       ~rejected:"rejected steer"
     = ([ "accepted" ], [ "rejected steer" ], true, []));
    ("provider error recovers rejected initial prompt",
     S.provider_error_recover ~accepted:[] ~rejected:"Keep this prompt"
     = ([], [ "Keep this prompt" ], true, []));
    ("side suppressed interrupted notice skips history warning",
     S.interrupted_notice_lines ~suppressed:true = []
     && S.interrupted_notice_lines ~suppressed:false
        = [ "Conversation interrupted";
            "Model interrupted to submit steer instructions." ]);
    ("slash rename rejected side threads",
     S.side_slash_decision ~side_active:true ~review_mode:false
       ~session_started:true ~command:"rename" ~args:None
     = S.Side_error
         "Side conversations are ephemeral and cannot be renamed.");
    ("slash rename with args rejected side threads",
     S.side_slash_decision ~side_active:true ~review_mode:false
       ~session_started:true ~command:"rename"
       ~args:(Some "investigate")
     = S.Side_error S.side_rename_block);
    ("slash commands without side flag rejected side threads",
     S.side_slash_decision ~side_active:true ~review_mode:false
       ~session_started:true ~command:"review" ~args:None
     = S.Side_error
         "'/review' is unavailable in side conversations. Press Ctrl+C \
          to return to the main thread first.");
    ("slash side rejected side threads",
     S.side_slash_decision ~side_active:true ~review_mode:false
       ~session_started:true ~command:"side" ~args:None
     = S.Side_error
         "'/side' is unavailable in side conversations. Press Ctrl+C to \
          return to the main thread first.");
    ("side aliases rejected during review mode",
     S.side_slash_decision ~side_active:false ~review_mode:true
       ~session_started:true ~command:"side" ~args:None
     = S.Side_error "'/side' is unavailable while code review is running."
     && S.side_slash_decision ~side_active:false ~review_mode:true
          ~session_started:true ~command:"btw" ~args:None
        = S.Side_error
            "'/btw' is unavailable while code review is running.");
    ("slash btw rejected before session starts",
     S.side_slash_decision ~side_active:false ~review_mode:false
       ~session_started:false ~command:"btw" ~args:None
     = S.Side_error "'/btw' is unavailable before the session starts.");
    ("plain user turn does not run shell commands",
     S.plain_user_turn "!echo hello" = S.Plain_user_turn "!echo hello"
     && (let d = { (draft "!echo hello") with no_shell = true } in
         d.no_shell
         && S.classify_submission ~no_shell:true ~text:d.text
            = literal "!echo hello"));
    ("side aliases without args start empty side conversations",
     S.side_alias_start ~input:"/side" = S.Start_side (None, "Reuse")
     && S.side_alias_start ~input:"/btw" = S.Start_side (None, "Reuse")
     && S.side_start_events = [ "FollowTranscript"; "StartSide" ]);
    ("side aliases forked questions while task running",
     S.side_alias_start ~input:"/side explore the codebase"
     = S.Start_side (Some "explore the codebase", "New")
     && S.side_alias_start ~input:"/btw explore the codebase"
        = S.Start_side (Some "explore the codebase", "New"));
    ("side context label preserves status line",
     S.side_context_label "active"
     = "Side from main thread · ctrl+/ to switch · ctrl+c to close");
    ("side context label shows parent status",
     S.side_context_label "parent_status"
     = "Side from main thread · main needs input · ctrl+/ to switch · \
        ctrl+c to close");
    ("side context label shows hidden side",
     S.side_context_label "hidden" = "ctrl+/ for side"
     && S.side_hint_styles = [ "key"; "key"; "key"; "secondary" ]) ]
