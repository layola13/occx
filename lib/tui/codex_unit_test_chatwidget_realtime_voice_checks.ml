(* Unit-test surface, thirteenth expansion pins (tui
   line, 2026-12-27).  Semantic 1:1 pins for chatwidget
   realtime_tests handoff_privacy (12) + handoffs (9) +
   lifecycle (32) + transcripts (29) + speech_recovery
   (15) + caption_replay (8) = 105, form not copied;
   assertions not weakened.  Fail-open first: private
   voice commentary/reasoning/analysis never renders or
   speaks, stale handoffs never revive, delegated work
   speaks only its completed final once, voice cannot
   start side/parent-owned/locked, retry at most once,
   queued speech bounded and invalidated by new input.
   Snapshot entries pinned on state/wording only.
   Negative probes are permanent.  ococ overlap
   registered only. *)

module S = Codex_chatwidget_realtime_voice_state

let sp seq text = { S.seq; turn_id = "turn"; text }
let cap speaker text complete = { S.speaker; text; complete }

let all_pins =
  [ (* ---- handoff_privacy (12) ---- *)
    ("typed turn remains normal text while voice active",
     S.typed_turn_response ~voice_active:true = (true, false, false)
     && S.item_visible ~item_origin:S.Typed ~kind:S.Final_answer);
    ("typed steering restores output voice commentary private",
     S.item_visible ~item_origin:S.Typed ~kind:S.Commentary
     && not (S.item_visible ~item_origin:S.Voice ~kind:S.Commentary)
     && not (S.item_visible ~item_origin:S.Voice ~kind:S.Reasoning));
    ("newer voice steering typed turn spoken once",
     let q, ok = S.enqueue_speech [] (sp 2 "answer") in
     ok
     && fst (S.deliver_speech q ~latest_seq:2 ~latest_was_voice:true)
        = Some "answer"
     && fst
          (S.deliver_speech
             (snd
                (S.deliver_speech q ~latest_seq:2
                   ~latest_was_voice:true))
             ~latest_seq:2 ~latest_was_voice:true)
        = None
     && not (S.delegation_marker_rendered "answer"));
    ("voice handoff preserves started typed reasoning hides new",
     S.reasoning_through_handoff ~started_before:true
       ~after_text:"private after handoff"
     = (true, false, true)
     && S.reasoning_through_handoff ~started_before:false
          ~after_text:"private"
        = (false, false, false));
    ("voice delegation without transcript steers typed turn",
     S.handoff_speaks ~handoff_seq:3 ~latest_seq:3
       ~latest_was_voice:true
     && not
          (S.handoff_speaks ~handoff_seq:3 ~latest_seq:4
             ~latest_was_voice:false));
    ("typed agent item completes visibly after voice handoff",
     S.item_visible ~item_origin:S.Typed ~kind:S.Commentary
     && not (S.item_visible ~item_origin:S.Voice ~kind:S.Commentary));
    ("stale voice handoff after newer typed never spoken",
     not
       (S.handoff_speaks ~handoff_seq:1 ~latest_seq:2
          ~latest_was_voice:false)
     && fst
          (S.deliver_speech [ sp 1 "old" ] ~latest_seq:2
             ~latest_was_voice:false)
        = None);
    ("typed submission suppresses old speaker audio",
     S.typed_submission_suppresses ~queued_audio:2 = (0, false, true));
    ("late voice transcript cannot revive stale handoff",
     not
       (S.handoff_speaks ~handoff_seq:1 ~latest_seq:2
          ~latest_was_voice:false));
    ("duplicate delta-less transcript cannot revive old voice",
     let q = [ sp 1 "old"; sp 1 "old" ] in
     fst (S.deliver_speech q ~latest_seq:2 ~latest_was_voice:false)
     = None);
    ("stale handoff over display limit cannot be revived",
     let long = String.make 10000 'x' in
     fst
       (S.deliver_speech [ sp 1 long ] ~latest_seq:2
          ~latest_was_voice:false)
     = None);
    ("new voice handoff without transcript speaks after typed",
     S.handoff_speaks ~handoff_seq:5 ~latest_seq:5
       ~latest_was_voice:true);
    (* ---- handoffs (9) ---- *)
    ("closing voice before completion restores answer once",
     S.recover_speech [ sp 1 "The answer is 42." ] ~latest_seq:1
       ~already_shown:false
     = ([ "The answer is 42." ], [])
     && S.recover_speech [ sp 1 "x" ] ~latest_seq:1
          ~already_shown:true
        = ([], []));
    ("delegated voice speaks only completed final once",
     S.delegated_speaks ~kind:S.Final_answer ~completed:true
     && not (S.delegated_speaks ~kind:S.Commentary ~completed:true)
     && not (S.delegated_speaks ~kind:S.Final_answer ~completed:false)
     && not (S.delegated_speaks ~kind:S.Reasoning ~completed:true));
    ("delegation before peer connection keeps voice origin",
     S.handoff_speaks ~handoff_seq:1 ~latest_seq:1
       ~latest_was_voice:true
     && not (S.delegation_marker_rendered "Spoken answer"));
    ("delegated async question stays local expires at turn end",
     S.async_question ~turn_ended:true = (true, true, false)
     && S.async_question ~turn_ended:false = (true, false, false));
    ("typed turn during peer connection stays typed",
     not
       (S.handoff_speaks ~handoff_seq:1 ~latest_seq:1
          ~latest_was_voice:false)
     && S.typed_turn_response ~voice_active:true = (true, false, false));
    ("delegated item final at completion is recoverable",
     S.recover_speech [ sp 2 "Public answer" ] ~latest_seq:2
       ~already_shown:false
     = ([ "Public answer" ], []));
    ("explicit final can explain private channel markers",
     S.explicit_final_visible ~kind:S.Final_answer ~explicit:true
     && not (S.explicit_final_visible ~kind:S.Commentary ~explicit:true));
    ("newer spoken input prevents older voice speaking",
     fst
       (S.deliver_speech [ sp 1 "old"; sp 2 "new" ] ~latest_seq:2
          ~latest_was_voice:true)
     = Some "new");
    ("newer voice delegation same turn speaks only its own",
     let q = [ sp 1 "first"; sp 2 "second" ] in
     fst (S.deliver_speech q ~latest_seq:2 ~latest_was_voice:true)
     = Some "second"
     && S.attempt_is_current ~attempt:2 ~current:2
     && not (S.attempt_is_current ~attempt:1 ~current:2));
    (* ---- lifecycle (32) ---- *)
    ("voice cannot start in side conversation",
     S.start_decision ~side:true ~parent_owned:false ~locked:false
       ~previous_closing:false
     = (S.Inactive, Some S.side_conversation_message, false)
     && S.contains S.side_conversation_message "side conversations");
    ("mute during startup saved before offer handle exists",
     S.mute_toggle ~muted:false ~offer_exists:false = (true, false)
     && S.mute_toggle ~muted:true ~offer_exists:false = (false, false));
    ("voice cannot start on parent-owned thread",
     fst
       (let a, _, c =
          S.start_decision ~side:false ~parent_owned:true
            ~locked:false ~previous_closing:false
        in
        (a, c))
     = S.Inactive
     && (let _, _, c =
           S.start_decision ~side:false ~parent_owned:true
             ~locked:false ~previous_closing:false
         in
         not c));
    ("stopping while offer pending resets session",
     S.stop_pending ~offer_pending:true = (S.Inactive, true, None));
    ("resetting pending voice aborts no backend session report",
     S.stop_pending ~offer_pending:true = (S.Inactive, true, None)
     && S.stop_pending ~offer_pending:false = (S.Inactive, false, None));
    ("audio failure cancels pending reports device error",
     S.audio_failure ~device_error:"device disconnected"
     = (S.Inactive, "Voice conversation failed: device disconnected"));
    ("cloud stop finishes if peer closes before stop reply",
     S.cloud_stop ~peer_closed:true ~stop_reply:false = (true, true)
     && S.cloud_stop ~peer_closed:false ~stop_reply:false
        = (false, false)
     && S.contains
          (S.close_history_message ~cause:`Normal
             ~reason:"transport_closed")
          "Voice conversation ended: transport_closed");
    ("voice waits previous session close before restarting",
     S.start_decision ~side:false ~parent_owned:false ~locked:false
       ~previous_closing:true
     = (S.Retry_wait, None, false)
     && S.start_decision ~side:false ~parent_owned:false ~locked:false
          ~previous_closing:false
        = (S.Starting, None, true));
    ("canceled offer ignored after new start attempt",
     not (S.attempt_is_current ~attempt:1 ~current:2)
     && S.attempt_is_current ~attempt:2 ~current:2);
    ("voice startup failure preserves specific error",
     S.startup_failure_message "boom"
     = "Voice conversation failed: boom");
    ("previous terminal close shared thread keeps local offer",
     not (S.other_terminal_close_cancels_local ~same_attempt:false)
     && S.other_terminal_close_cancels_local ~same_attempt:true);
    ("cloud replacement can end call before started",
     S.replacement_ends_call ~replaced:true ~started:false
     && not (S.replacement_ends_call ~replaced:true ~started:true));
    ("queued provider answer rejected before takeover wakeup",
     not (S.provider_answer_accepted ~takeover_wakeup_handled:false)
     && S.provider_answer_accepted ~takeover_wakeup_handled:true
     && not (S.attempt_is_current ~attempt:1 ~current:2));
    ("takeover stops original thread explains why",
     S.takeover ~attaching:false = (S.Inactive, true, true));
    ("voice active only after backend and current peer ready",
     S.becomes_active ~backend_ready:true ~peer_ready:true
       ~peer_current:true
     && not
          (S.becomes_active ~backend_ready:true ~peer_ready:false
             ~peer_current:true)
     && not
          (S.becomes_active ~backend_ready:true ~peer_ready:true
             ~peer_current:false)
     && not
          (S.becomes_active ~backend_ready:false ~peer_ready:true
             ~peer_current:true));
    ("voice close history distinguishes system sleep",
     S.close_history_message ~cause:`Sleep ~reason:"requested"
     = "Voice conversation ended: system sleep"
     && S.close_history_message ~cause:`Normal
          ~reason:"transport_closed"
        = "Voice conversation ended: transport_closed");
    ("sleep stop error accounts old close either order",
     S.sleep_stop ~stop_seen:true ~close_seen:true
       ~cleanup_failed:false
     = (true, false, false)
     && S.sleep_stop ~stop_seen:false ~close_seen:true
          ~cleanup_failed:false
        = (false, false, false));
    ("sleep stop recovers cleanup fails or never closes",
     S.sleep_stop ~stop_seen:true ~close_seen:false
       ~cleanup_failed:true
     = (true, false, false)
     && S.sleep_stop ~stop_seen:true ~close_seen:false
          ~cleanup_failed:false
        = (false, true, false));
    ("realtime error before sleep visible if dispatched after",
     S.error_visible_after_sleep ~observed_before_sleep:true
       ~dispatched_after:true
     && not
          (S.error_visible_after_sleep ~observed_before_sleep:false
             ~dispatched_after:true));
    ("voice waits for peer when backend starts first",
     not
       (S.becomes_active ~backend_ready:true ~peer_ready:false
          ~peer_current:true)
     && S.becomes_active ~backend_ready:true ~peer_ready:true
          ~peer_current:true);
    ("startup retry waits closed fresh attempt preserves mute",
     S.retry_decision ~transport_close_before_peer:true
       ~retries_used:0 ~was_active:false ~cancelled:false
     && S.retry_attempt ~old_attempt:1 ~muted:true = (2, true, true));
    ("startup retry cancelled while waiting backend close",
     not
       (S.retry_decision ~transport_close_before_peer:true
          ~retries_used:0 ~was_active:false ~cancelled:true));
    ("already locked session prevents microphone startup",
     S.start_decision ~side:false ~parent_owned:false ~locked:true
       ~previous_closing:false
     = (S.Inactive, Some "session locked", false));
    ("session lock stops parked ignores late notice after restart",
     S.session_lock_stop ~parked:true ~in_retry_cleanup:false
     = (S.Inactive, true, false)
     && not (S.attempt_is_current ~attempt:1 ~current:2));
    ("session lock during retry cleanup keeps microphone off",
     S.session_lock_stop ~parked:false ~in_retry_cleanup:true
     = (S.Inactive, true, false));
    ("startup transport close before peer timeout retries once",
     S.retry_decision ~transport_close_before_peer:true
       ~retries_used:0 ~was_active:false ~cancelled:false
     && not
          (S.retry_decision ~transport_close_before_peer:true
             ~retries_used:1 ~was_active:false ~cancelled:false));
    ("retry never twice other errors or active sessions",
     not
       (S.retry_decision ~transport_close_before_peer:false
          ~retries_used:0 ~was_active:false ~cancelled:false)
     && not
          (S.retry_decision ~transport_close_before_peer:true
             ~retries_used:0 ~was_active:true ~cancelled:false)
     && not
          (S.retry_decision ~transport_close_before_peer:true
             ~retries_used:2 ~was_active:false ~cancelled:false));
    ("failure cleanup does not attribute stop to user",
     not (S.cleanup_attributed_to_user ~user_stopped:false)
     && S.cleanup_attributed_to_user ~user_stopped:true);
    ("acknowledged stop releases voice without close",
     S.ack_stop_releases ~acknowledged:true ~close_seen:false
     && not (S.ack_stop_releases ~acknowledged:false ~close_seen:false));
    ("local live stop waits attachment rejection either order",
     S.live_stop_released ~rejection_seen:true ~stop_seen:true
       ~close_seen:false ~attachment_succeeded:false
     && not
          (S.live_stop_released ~rejection_seen:true ~stop_seen:false
             ~close_seen:false ~attachment_succeeded:false)
     && not
          (S.live_stop_released ~rejection_seen:false ~stop_seen:true
             ~close_seen:false ~attachment_succeeded:false));
    ("attachment succeeds during stop still waits close",
     not
       (S.live_stop_released ~rejection_seen:true ~stop_seen:true
          ~close_seen:false ~attachment_succeeded:true)
     && S.live_stop_released ~rejection_seen:false ~stop_seen:true
          ~close_seen:true ~attachment_succeeded:true);
    ("takeover during attachment frees controls without close",
     S.takeover ~attaching:true = (S.Inactive, true, true));
    (* ---- transcripts (29) ---- *)
    ("interleaved transcripts keep interrupted speech suppressed",
     S.interruption ~user_spoke:true ~assistant_final_only:false
     = (true, true, false));
    ("delayed user transcript suppresses old audio after mute",
     S.interruption ~user_spoke:true ~assistant_final_only:false
     = (true, true, false)
     && S.mute_toggle ~muted:false ~offer_exists:true = (true, true));
    ("interleaved transcripts do not discard interrupting request",
     let suppressed, kept, _ =
       S.interruption ~user_spoke:true ~assistant_final_only:false
     in
     suppressed && kept);
    ("completed user transcript keeps old assistant suppressed",
     S.interruption ~user_spoke:true ~assistant_final_only:true
     = (true, true, false));
    ("final-only assistant cannot release interruption",
     let _, _, released =
       S.interruption ~user_spoke:true ~assistant_final_only:true
     in
     not released);
    ("transcript deltas track current speaker",
     S.delta_owner ~speaking:(Some S.User) = Some S.User
     && S.delta_owner ~speaking:(Some S.Assistant)
        = Some S.Assistant
     && S.delta_owner ~speaking:None = None);
    ("reduced motion hides user transcripts until finalized",
     not (S.caption_visible ~reduced_motion:true ~complete:false)
     && S.caption_visible ~reduced_motion:true ~complete:true
     && S.caption_visible ~reduced_motion:false ~complete:false);
    ("unexpected voice close preserves partials once",
     S.preserve_partials
       [ cap S.User "pick a number" false;
         cap S.User "pick a number" false;
         cap S.Assistant "73" false ]
     = [ cap S.User "pick a number" false;
         cap S.Assistant "73" false ]);
    ("interleaved partial transcripts survive voice close",
     List.length
       (S.preserve_partials
          [ cap S.User "Correction" false;
            cap S.Assistant "First answer" false ])
     = 2);
    ("interleaved partials transfer once on thread switch",
     let taken, left =
       S.take_partials
         [ cap S.User "Correction" false;
           cap S.Assistant "First answer" false ]
     in
     List.length taken = 2 && left = []);
    ("intentional stop preserves both interleaved partials once",
     List.length
       (S.preserve_partials
          [ cap S.User "Correction" false;
            cap S.Assistant "First answer" false;
            cap S.User "Correction" false ])
     = 2);
    ("stopping voice keeps complete late final caption",
     S.late_finals
       [ cap S.Assistant "First and last" true;
         cap S.Assistant "partial" false ]
     = [ cap S.Assistant "First and last" true ]);
    ("separate late finals shared prefix keep both full",
     List.map
       (fun c -> c.S.text)
       (S.late_finals
          [ cap S.Assistant "Hello" true;
            cap S.Assistant "Hello again" true ])
     = [ "Hello"; "Hello again" ]);
    ("direct reset preserves both partial speakers for replay",
     List.length
       (S.preserve_partials
          [ cap S.User "Correction" false;
            cap S.Assistant "First answer" false ])
     = 2);
    ("stopping voice preserves live transcript once",
     S.preserve_partials
       [ cap S.Assistant "live words" false;
         cap S.Assistant "live words" false ]
     = [ cap S.Assistant "live words" false ]);
    ("transcript completion waits agent stream consolidation",
     S.completion_waits ~consolidated:false
     && not (S.completion_waits ~consolidated:true)
     && S.pending_cells_bounded 40 = 33);
    ("transcript handoff moves deferred repeats partial once",
     let taken, left =
       S.take_partials
         [ cap S.User "partial words" false;
           cap S.User "partial words" false ]
     in
     taken = [ cap S.User "partial words" false ] && left = []
     && S.pending_cells_bounded 100 = 33);
    ("dropped deferred captions do not return on replacement",
     S.deferred_after_replacement ~dropped:true = []
     && S.deferred_after_replacement ~dropped:false = [ 1 ]);
    ("transcripts preserved while peer connecting",
     S.preserved_while_connecting ~connecting:true
     && S.preserve_partials [ cap S.User "Hello there" false ]
        = [ cap S.User "Hello there" false ]);
    ("transcript deltas keep bounded utf8 suffix",
     S.bounded_utf8_suffix ~limit:5 "hello world" = "world"
     && S.bounded_utf8_suffix ~limit:3 "ab\xc3\xa9cd" = "cd"
     && String.length (S.bounded_utf8_suffix ~limit:4 "abcdef") <= 4);
    ("completed transcript added history clears caption",
     S.complete_caption [ cap S.Assistant "gate 73" true ] S.Assistant
     = ([ cap S.Assistant "gate 73" true ], []));
    ("completed transcript preserves other speaker caption",
     S.complete_caption
       [ cap S.User "mine" true; cap S.Assistant "theirs" false ]
       S.User
     = ([ cap S.User "mine" true ], [ cap S.Assistant "theirs" false ]));
    ("live split flap animates without changing final history",
     S.animated_final ~text:"gate 73" ~ticks:10 = "gate 73");
    ("spoken user transcript red chevron canonical history",
     S.user_marker = ("red", true)
     && S.canonical_user_history " hello world" = " hello world");
    ("quiet voice turns accept audio before assistant captions",
     S.quiet_turn_accepts_audio ~captions_exist:false);
    ("new voice turn interrupts uncaptioned queued speech",
     S.new_turn_interrupts_queued ~queued_uncaptioned:true
     && not (S.new_turn_interrupts_queued ~queued_uncaptioned:false));
    ("completed user caption visible until history commit",
     S.caption_until_commit ~committed:false
     && not (S.caption_until_commit ~committed:true));
    ("animated interleaved captions keep settled words visible",
     S.animated_final ~text:"Keep these words visible please"
       ~ticks:5
     = "Keep these words visible please"
     && S.caption_visible ~reduced_motion:false ~complete:false);
    ("empty interleaved caption completion invalidates overlay",
     S.empty_completion ~other_text:"Keep this caption"
     = (true, "Keep this caption", true));
    (* ---- speech_recovery (15) ---- *)
    ("paraphrased voice answers do not reappear overflow stop",
     S.recover_speech [ sp 1 "Backend answer" ] ~latest_seq:1
       ~already_shown:true
     = ([], [])
     && S.max_pending_speech = 16);
    ("cloud delegated answer stays in text transcript",
     S.recover_speech [ sp 1 "Cloud answer" ] ~latest_seq:1
       ~already_shown:false
     = ([ "Cloud answer" ], []));
    ("failed speech recovers only for current input",
     S.recover_speech [ sp 1 "old"; sp 2 "Current answer" ]
       ~latest_seq:2 ~already_shown:false
     = ([ "Current answer" ], []));
    ("delayed voice transcript preserves unspoken fallback",
     S.recover_speech [ sp 1 "Current answer" ] ~latest_seq:1
       ~already_shown:false
     = ([ "Current answer" ], [])
     && fst
          (S.deliver_speech [ sp 1 "x" ] ~latest_seq:2
             ~latest_was_voice:false)
        = None);
    ("queued voice answers return history once if closes early",
     let q, _ = S.enqueue_speech [] (sp 1 "First answer") in
     let q, _ = S.enqueue_speech q (sp 1 "Second answer") in
     S.recover_speech q ~latest_seq:1 ~already_shown:false
     = ([ "First answer"; "Second answer" ], []));
    ("pending voice answers bounded without restoring old",
     let q =
       List.fold_left
         (fun q i -> fst (S.enqueue_speech q (sp 1 (string_of_int i))))
         [] (List.init 40 (fun i -> i))
     in
     List.length q = 16
     && (List.hd q).S.text = "24"
     && S.recover_speech q ~latest_seq:2 ~already_shown:false
        = ([], []));
    ("delegated analysis never enters history overflow stop",
     not (S.analysis_enters_history ~kind:S.Analysis ~origin:S.Voice)
     && not
          (S.delegated_speaks ~kind:S.Analysis ~completed:true)
     && (let q, ok =
           S.enqueue_speech []
             { S.seq = 1; turn_id = "t";
               text = String.make (S.max_speech_item_bytes + 1) 's' }
         in
         q = [] && not ok));
    ("delegated reasoning never enters live history",
     not (S.analysis_enters_history ~kind:S.Reasoning ~origin:S.Voice)
     && S.analysis_enters_history ~kind:S.Reasoning ~origin:S.Typed
     && S.analysis_enters_history ~kind:S.Final_answer ~origin:S.Voice);
    ("answer exceeding speech budget shown in full instead",
     S.over_budget_shown_in_full
       ~bytes:(S.max_speech_item_bytes + 1)
     && not (S.over_budget_shown_in_full ~bytes:10));
    ("oversized delegated answer remains normal history",
     S.over_budget_shown_in_full
       ~bytes:(S.max_speech_item_bytes + 100)
     && S.analysis_enters_history ~kind:S.Final_answer ~origin:S.Voice);
    ("final grows after completion not queued without recovery",
     S.grown_final ~grew_after_completion:true ~expanded:"expanded"
     = (false, [ "expanded" ])
     && S.grown_final ~grew_after_completion:false ~expanded:"x"
        = (true, []));
    ("interrupted voice delegation never speaks completed item",
     not (S.interrupted_speaks ~interrupted:true ~completed:true)
     && S.interrupted_speaks ~interrupted:false ~completed:true);
    ("replay projects delegated request without internal xml",
     let r =
       S.project_delegated_request
         "<realtime_delegation>show &lt;code&gt; &amp; tests</realtime_delegation>"
     in
     S.contains r "show <code>" && not (S.contains r "realtime_delegation"));
    ("locally typed delegation-shaped text keeps normal answer",
     S.typed_delegation_shaped_answer ~typed:true
     && S.item_visible ~item_origin:S.Typed ~kind:S.Final_answer);
    ("new user input invalidates already queued voice speech",
     not (S.queued_speech_valid ~queued_seq:1 ~latest_seq:2)
     && S.queued_speech_valid ~queued_seq:2 ~latest_seq:2
     && not (S.attempt_is_current ~attempt:4 ~current:5));
    (* ---- caption_replay (8) ---- *)
    ("replay preserves typed updates before voice steers",
     S.replay_typed_updates ~typed_text:"Checking the typed request"
       ~private_text:"Private voice"
     = ("Checking the typed request", "Private voice", false)
     && S.item_visible ~item_origin:S.Typed ~kind:S.Reasoning
     && not (S.item_visible ~item_origin:S.Voice ~kind:S.Reasoning));
    ("in-progress voice replay restores late reasoning guard",
     S.late_reasoning_guard_restored ~in_progress_voice:true
     && not (S.analysis_enters_history ~kind:S.Reasoning ~origin:S.Voice));
    ("accepted voice answer old caption returns history close",
     S.recover_speech [ sp 1 "Accepted answer" ] ~latest_seq:1
       ~already_shown:false
     = ([ "Accepted answer" ], [])
     && not
          (S.caption_retires_answer ~caption_seq:0 ~answer_seq:1
             ~done_only:false));
    ("unrelated caption before queue keeps answer fallback",
     not
       (S.caption_retires_answer ~caption_seq:0 ~answer_seq:1
          ~done_only:false)
     && S.recover_speech [ sp 1 "New answer" ] ~latest_seq:1
          ~already_shown:false
        = ([ "New answer" ], []));
    ("done-only caption cannot retire newer voice answer",
     not
       (S.caption_retires_answer ~caption_seq:2 ~answer_seq:1
          ~done_only:true)
     && S.caption_retires_answer ~caption_seq:2 ~answer_seq:1
          ~done_only:false);
    ("captioned voice answer does not duplicate on close",
     not (S.captioned_answer_duplicates ~captioned:true)
     && S.recover_speech [ sp 1 "x" ] ~latest_seq:1
          ~already_shown:true
        = ([], []));
    ("restored partial accepts late completion no duplicate",
     S.restored_partial_completion ~partial:"last " ~late:"words"
     = ([ "last words" ], [ "last words" ]));
    ("empty late completion discards restored partial",
     S.restored_partial_completion ~partial:"last words" ~late:""
     = ([], [])) ]
