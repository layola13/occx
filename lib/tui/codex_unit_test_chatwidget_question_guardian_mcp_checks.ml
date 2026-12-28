(* Unit-test surface, eighth expansion pins (tui line,
   2026-12-26).  Semantic 1:1 pins for chatwidget
   questions + question turn-end + question notifications
   + guardian + MCP startup main-path tests, form not
   copied; assertions not weakened.  Fail-open first:
   unavailable/blocked/disconnected send keeps the answer,
   blank never submits, oversized (JSON-escaped) rejected
   whole, titles never attach skills, empty-title recall
   never queues a command, blocked/archived never recall
   over a draft, guardian approval silent vs denial/
   timeout surfacing, pending MCP startup neither blocks
   queued input nor unblocks foreground work.
   Snapshot/render entries pinned on state/wording only.
   ococ overlap registered only; no replacement. *)

module S = Codex_chatwidget_question_guardian_mcp_state
module G = Codex_guardian_transcript
module M = Codex_mcp_startup_exec_model_surface

let submit ?(text = "answer") ?(rendered = 100) ?(blocks = false)
    ?(disconnected = false) ?(enabled = true) ?(queue = false) () =
  S.answer_submit ~text ~rendered_chars:rendered
    ~blocks_direct_input:blocks ~disconnected
    ~delivery_enabled:enabled ~queue_intent:queue

let all_pins =
  [ (* ---- questions: delivery fail-closed (41) ---- *)
    ("unavailable send keeps answer skip remains available",
     submit ~blocks:true () = S.Keep_answer
     && S.skip_submit ~has_earlier_drafts:false ~disconnected:false
          ~delivery_enabled:true ~queue_intent:false
        = S.Clear_without_op);
    ("accepted answer sends and keeps main draft separate",
     submit () = S.Send_answer
     && S.display_replies
          [ ("Which way?", "!literal answer");
            ("Any details?", "More detail") ]
        = "> Which way?\n\n!literal answer\n\n> Any details?\n\nMore detail");
    ("accepted answer queues when queue intent set",
     submit ~queue:true () = S.Queue_answer);
    ("ambiguous skill selection preserved exact path",
     S.answer_skill_path ~selected_path:"/tmp/route/SKILL.md"
       ~duplicate_paths:[ "/tmp/other-route/SKILL.md" ]
     = "/tmp/route/SKILL.md");
    ("remote dismissal settles only its question",
     S.settle_questions [ "m0"; "m1" ] [ "m0" ] = [ "m1" ]);
    ("recalled empty title cannot queue a command",
     S.recalled_question_action ~title:"" = S.Plain
     && S.recalled_question_text ~title:"" ~answer:"/compact"
        = "> \n\n/compact");
    ("question titles never attach skills any path",
     not (S.title_attaches_skill "Use $prompt or @plugin?")
     && S.recalled_question_text
          ~title:"Use $prompt or @plugin?" ~answer:"No"
        = "> Re: Use $prompt or @plugin?\n\nNo");
    ("ordinary follow up clears questions after accepted input",
     S.clears_questions S.Ordinary_accepted
     && S.add_batch ~seen_ids:[ "old" ] ~message_id:"old" ~count:2 = 0
     && S.add_batch ~seen_ids:[ "old" ] ~message_id:"new" ~count:1 = 1);
    ("local shell command preserves unanswered questions",
     not (S.clears_questions S.Local_shell_command));
    ("queued prompt clears late questions when it starts",
     S.clears_questions S.Queued_prompt_starts);
    ("queued question answer preserves other questions",
     S.settle_questions [ "old0"; "another1" ] [ "old0" ]
     = [ "another1" ]);
    ("recovered answers preserve other questions",
     S.settle_questions [ "old0"; "another1"; "late0" ] [ "old0" ]
     = [ "another1"; "late0" ]);
    ("slash plan and mode prompts clear after delivery",
     S.clears_questions S.Slash_plan_prompt
     && S.clears_questions S.Mode_prompt);
    ("accepted review clears rejected review preserves",
     S.clears_questions S.Review_accepted
     && not (S.clears_questions S.Review_rejected));
    ("queued model slash clears local slash does not",
     S.clears_questions S.Queued_model_slash_prompt
     && not (S.clears_questions S.Queued_local_slash_command));
    ("rejected synchronous literal keeps questions",
     not (S.clears_questions S.Rejected_literal_prompt));
    ("reconnect preserves buffered answer source and delivery",
     S.recovered_source_is_question_answer
     && S.recovered_delivery ~reconnect_pending:true ~client_id:"c1"
        = S.Unconfirmed "c1"
     && S.recovered_delivery ~reconnect_pending:false ~client_id:"c1"
        = S.Unsent
     && not S.recovered_queue_autosends);
    ("blocked follow up keeps unanswered questions",
     not (S.clears_questions S.Blocked_follow_up)
     && submit ~blocks:true () = S.Keep_answer);
    ("disconnected questions editable without sending",
     submit ~disconnected:true () = S.Keep_answer
     && S.skip_submit ~has_earlier_drafts:true ~disconnected:true
          ~delivery_enabled:true ~queue_intent:false
        = S.Keep_questions);
    ("long labels preserved oversized submission rejected",
     submit ~text:(String.make 300 'x' ^ " but do not deploy") ()
     = S.Send_answer
     && submit ~rendered:(S.max_user_input_text_chars + 1) ()
        = S.Reject_too_long "Answer too long; shorten it before sending");
    ("json escaping counts toward answer limit",
     S.json_escaped_length (String.make (S.max_user_input_text_chars / 2) '"')
     = S.max_user_input_text_chars
     && S.reply_too_long
          (S.json_escaped_length
             (String.make (S.max_user_input_text_chars / 2) '"')
           + 50));
    ("blank answers rejected explicit skip allowed",
     submit ~text:"" () = S.Reject_blank
     && submit ~text:" \t\n" () = S.Reject_blank
     && S.skip_submit ~has_earlier_drafts:false ~disconnected:false
          ~delivery_enabled:true ~queue_intent:false
        = S.Clear_without_op);
    ("expanded question yields mouse only owned screen",
     S.mouse_yielded ~expanded:true ~owned_screen:true
       ~modal_active:false
     && not
          (S.mouse_yielded ~expanded:true ~owned_screen:false
             ~modal_active:false)
     && not
          (S.mouse_yielded ~expanded:false ~owned_screen:true
             ~modal_active:false));
    ("question queue key does not steer running turn",
     S.queue_key_outcome ~turn_running:true
     = `Record_queue_intent_only
     && S.display_replies [ ("First?", "later"); ("Second?", "kept") ]
        = "> First?\n\nlater\n\n> Second?\n\nkept");
    ("reconfirming or skipping queued page clears queue intent",
     S.reconfirm_clears_queue_intent ~was_queued:true
       ~action:`Reconfirm
     && S.reconfirm_clears_queue_intent ~was_queued:true ~action:`Skip
     && not
          (S.reconfirm_clears_queue_intent ~was_queued:false
             ~action:`Reconfirm));
    ("choices deliver digits and leading letters as text",
     S.choice_key '2' = S.Select_option 2
     && S.choice_key 'j' = S.Freeform_text 'j'
     && S.choice_key 'k' = S.Freeform_text 'k');
    ("rapid choices steer once recall only unconfirmed",
     S.settle_questions [ "review0"; "review1" ] [ "review1" ]
     = [ "review0" ]
     && S.display_replies [ ("First?", "Two"); ("Second?", "Next") ]
        = "> First?\n\nTwo\n\n> Second?\n\nNext");
    ("key repeats do not consume another question",
     not (S.key_consumes_page ~kind:`Press ~painted_since_last_press:false)
     && not (S.key_consumes_page ~kind:`Repeat ~painted_since_last_press:true)
     && S.key_consumes_page ~kind:`Press ~painted_since_last_press:true);
    ("queue pop becomes ordinary draft clears on send",
     S.clears_questions S.Ordinary_accepted
     && S.recalled_question_action ~title:"Which way?" = S.Plain);
    ("drafts survive navigation replay does not recreate editor",
     S.drafts_survive_navigation
     && not (S.replay_recreates_editor ~from_replay:true)
     && S.replay_recreates_editor ~from_replay:false);
    ("desktop answer dismisses only its question identity kept",
     S.settle_questions
       [ "[\"request_user_input_async\",\"questions\",0]";
         "[\"request_user_input_async\",\"questions\",1]" ]
       [ "[\"request_user_input_async\",\"questions\",0]" ]
     = [ "[\"request_user_input_async\",\"questions\",1]" ]);
    ("distinct identical replies both render duplicate once",
     S.rendered_reply_count [ "first"; "first"; "second" ] = 2);
    ("settled retry leaves follow ups queued envelopes ordered",
     not S.settled_retry_drains_follow_ups
     && S.retried_envelopes_preserve_order);
    ("blocked questions never recall over a draft",
     List.for_all
       (fun b ->
         not (S.can_recall_questions b)
         && not (S.question_program_status_blocked b))
       [ S.Parent_owned; S.Archived; S.Fork_in_progress;
         S.Input_disabled; S.Provider_error ]
     && S.can_recall_questions S.Unblocked);
    ("archived view collapses retains answers delivery off",
     S.archived_collapsed && S.archived_retains_answers
     && not S.archived_delivery_enabled);
    ("receipt cannot turn visible next into send",
     not (S.receipt_changes_visible_enter ~receipt_page:2 ~visible_page:1)
     && S.enter_hint ~is_last_page:false ~queue_intent:false
        = "enter next");
    ("last skip obeys send lock shows queue intent",
     S.skip_submit ~has_earlier_drafts:true ~disconnected:false
       ~delivery_enabled:false ~queue_intent:true
     = S.Keep_questions
     && S.skip_hint ~queue_intent:true = "skip and queue"
     && S.skip_hint ~queue_intent:false = "skip and send"
     && S.skip_submit ~has_earlier_drafts:true ~disconnected:false
          ~delivery_enabled:true ~queue_intent:true
        = S.Skip_and_queue_earlier);
    ("late receipt releases one follow up only on own echo",
     not (S.releases_follow_up ~own_echo:false ~other_client_receipt:true)
     && S.releases_follow_up ~own_echo:true ~other_client_receipt:false);
    ("interrupted question restores only unanswered pages",
     S.interrupt_restores ~answered:[ "Any details?" ]
       ~unanswered:[ "> Which way?\n\nNorth" ]
     = [ "> Which way?\n\nNorth" ]);
    ("next waits for new frame even when footer clipped",
     not (S.next_becomes_send ~redrawn_since_completion:false)
     && S.next_becomes_send ~redrawn_since_completion:true
     && S.enter_hint ~is_last_page:true ~queue_intent:false
        = "enter send");
    ("footer tracks streaming plan delivery queue hints",
     S.enter_hint ~is_last_page:true ~queue_intent:true = "enter queue"
     && S.skip_submit ~has_earlier_drafts:true ~disconnected:false
          ~delivery_enabled:true ~queue_intent:false
        = S.Skip_and_send_earlier);
    (* ---- question turn-end (8) ---- *)
    ("turn end never merges unsubmitted text with main draft",
     not S.turn_end_merges_question_into_main_draft);
    ("turn end keeps collapsed drafts only on success",
     S.collapsed_drafts_kept ~success:true
     && not (S.collapsed_drafts_kept ~success:false));
    ("turn end interrupt restores queued input and main draft",
     S.interrupt_restore_order
     = [ "pending steer"; "queued prompt"; "main draft" ]);
    ("only terminal error for replayed turn retires draft",
     S.retires_replayed_draft ~terminal_error:true ~same_turn:true
     && not (S.retires_replayed_draft ~terminal_error:true ~same_turn:false)
     && not (S.retires_replayed_draft ~terminal_error:false ~same_turn:true));
    ("older completion cannot displace question draft",
     not S.older_completion_displaces_draft);
    ("delayed live failure leaves current question alone",
     not S.delayed_failure_touches_current_question);
    ("replayed idle preserves draft completed kept till superseded",
     S.replayed_idle_preserves_draft
     && S.completed_draft_kept_until_superseded);
    ("completion redraw before send tagged reply still submits",
     not (S.next_becomes_send ~redrawn_since_completion:false)
     && S.completed_question_submits_tagged_reply);
    (* ---- question notifications (4) ---- *)
    ("live question notifies once priority over turn complete",
     S.notify_on_arrival ~from_replay:false ~already_seen:false
       ~titles:[ "Which environment?" ]
       ~settings:(S.Notifications_enabled true)
     = Some "Question: Which environment?"
     && S.notify_on_arrival ~from_replay:true ~already_seen:false
          ~titles:[ "Which environment?" ]
          ~settings:(S.Notifications_enabled true)
        = None
     && S.notify_on_arrival ~from_replay:false ~already_seen:true
          ~titles:[ "Which environment?" ]
          ~settings:(S.Notifications_enabled true)
        = None);
    ("notifications respect settings ignore empty batches",
     S.async_question_notification_allowed (S.Notifications_enabled true)
     && not
          (S.async_question_notification_allowed
             (S.Notifications_enabled false))
     && S.async_question_notification_allowed
          (S.Notifications_custom [ "async-question" ])
     && not
          (S.async_question_notification_allowed
             (S.Notifications_custom [ "agent-turn-complete" ]))
     && S.notification_title [] = None);
    ("notification summarizes batches bounds long titles",
     S.notification_title
       [ "Which environment should we deploy this change to?";
         "Any details?" ]
     = Some "Question: 2 questions requested"
     && S.notification_title
          [ "Which environment should we deploy this change to?" ]
        = Some "Question: Which environment should we...");
    ("notification expires when turn ends by status",
     S.notification_after_turn_end S.Completed
     = Some "Agent turn complete"
     && S.notification_after_turn_end S.Interrupted = None
     && S.notification_after_turn_end S.Failed = None);
    (* ---- guardian (12) ---- *)
    ("guardian write stdin denial preserves child action",
     S.guardian_write_stdin_denial_preserves_child
     && S.guardian_history_cell S.Denied
        = `Warning_and_denied_request
     && S.guardian_status_after ~remaining_reviews:0 = "Working");
    ("guardian approval and timeout clear review status",
     S.guardian_history_cell S.Approved = `None
     && not (S.guardian_records_recent_denial S.Approved)
     && not (S.guardian_records_recent_denial S.Timed_out)
     && S.guardian_status_after ~remaining_reviews:0 = "Working");
    ("auto review denials ring dedupes caps newest first",
     let entries =
       List.fold_left G.denials_push []
         (List.init 12 (fun i ->
              { G.denial_id = string_of_int i;
                G.denial_action = G.Command "cmd" }))
     in
     List.length entries = 10
     && (List.hd entries).G.denial_id = "11");
    ("approving recent denial emits structured op once",
     S.approve_denial_emits_once ~already_taken:false
     && not (S.approve_denial_emits_once ~already_taken:true)
     && fst (G.denials_take
               [ { G.denial_id = "d1"; G.denial_action = G.Command "x" } ]
               "d1")
        <> None);
    ("prompt revert discards recent denial actions",
     not S.prompt_revert_emits_denial_action);
    ("guardian denied exec warning and denied request",
     S.guardian_records_recent_denial S.Denied
     && G.spans_to_string (G.guardian_denied_action_cell "rm -rf x")
        <> "");
    ("guardian approved exec hidden from history",
     S.guardian_history_cell S.Approved = `None);
    ("approved request permissions clears status no history",
     S.guardian_history_cell S.Approved = `None
     && G.is_guardian_review_header "Reviewing approval request"
     && S.guardian_status_after ~remaining_reviews:0 = "Working");
    ("guardian timed out warning and timed out request",
     S.guardian_history_cell S.Timed_out
     = `Warning_and_timed_out_request
     && G.spans_to_string (G.guardian_timed_out_action_cell "cmd") <> "");
    ("guardian review started sets aggregate review status",
     (match
        G.pending_status_indicator
          [ { G.pending_id = "a"; G.detail = "one" };
            { G.pending_id = "b"; G.detail = "two" } ]
      with
      | Some ind -> ind.G.header = "Reviewing 2 approval requests"
      | None -> false)
     && S.guardian_status_after ~remaining_reviews:1
        = "Reviewing approval request");
    ("parallel reviews keep remaining visible after denial",
     S.parallel_remaining_review_visible ~remaining:1
     && not (S.parallel_remaining_review_visible ~remaining:0)
     && fst (G.pending_finish
               [ { G.pending_id = "a"; G.detail = "one" };
                 { G.pending_id = "b"; G.detail = "two" } ]
               "a")
        = [ { G.pending_id = "b"; G.detail = "two" } ]);
    ("guardian cleanup drops stale restores mcp status",
     S.guardian_cleanup_restores_mcp_status
     && G.pending_status_indicator [] = None);
    (* ---- MCP startup (26) ---- *)
    ("mcp startup ignores status for other thread",
     not (S.mcp_status_applies ~event_thread:"other" ~current_thread:"mine")
     && S.mcp_status_applies ~event_thread:"mine" ~current_thread:"mine");
    ("mcp apps readiness retries in flight mention lookup",
     S.mcp_apps_readiness_retries_lookup ~in_flight:true
     && not (S.mcp_apps_readiness_retries_lookup ~in_flight:false));
    ("mcp dedupes same round duplicate failure warning",
     S.mcp_warning_deduped ~same_round:true ~same_identity:true
     && not (S.mcp_warning_deduped ~same_round:false ~same_identity:true)
     && M.report_mcp_startup_summary
          [ (("alpha", None), M.Mcp_failed { error = "x"; failure_reason = None }) ]
        = [ M.Add_mcp_warning
              ([ "MCP startup incomplete (failed: alpha)" ], [ "alpha" ], None) ]);
    ("mcp header booting single and multi wording",
     M.mcp_startup_single_header_prefix = "Booting MCP server:"
     && M.mcp_startup_multi_header_prefix = "Starting MCP servers");
    ("mcp updates preserve plan stream suppression",
     not S.mcp_update_breaks_plan_suppression);
    ("mcp warning identity survives resume and task switch",
     S.mcp_warning_identity_survives_resume);
    ("mcp complete does not clear running task",
     not S.mcp_complete_clears_running_task
     && S.mcp_failure_restores_running_header = "Working");
    ("review opens during mcp startup",
     S.mcp_pending_allows S.Open_review);
    ("inline review submits during mcp startup",
     S.mcp_pending_allows S.Inline_review_submit);
    ("review fork preserve drafts foreground pending",
     S.mcp_review_preserves_draft ~foreground_pending:true
     && not (S.mcp_review_preserves_draft ~foreground_pending:false));
    ("pending mcp does not block queued follow up",
     S.mcp_pending_allows S.Queued_follow_up);
    ("pending mcp dispatches queued slash commands",
     S.mcp_pending_allows S.Queued_slash);
    ("pending mcp does not reject queued compaction",
     S.mcp_pending_allows S.Queued_compaction);
    ("pending mcp does not drain before review starts",
     not (S.mcp_pending_allows S.Drain_before_review_starts));
    ("pending mcp does not unblock external review",
     not (S.mcp_pending_allows S.Foreground_review));
    ("pending mcp does not unblock foreground shell",
     not (S.mcp_pending_allows S.Foreground_shell));
    ("pending mcp does not unblock foreground compaction",
     not (S.mcp_pending_allows S.Foreground_compaction));
    ("turn start preserves active mcp header",
     S.turn_start_header ~startup_active:true = `Keep_mcp_header);
    ("turn start replaces idle completed mcp header",
     S.turn_start_header ~startup_active:false = `Working);
    ("mcp failure warning incomplete not interrupted wording",
     M.report_mcp_startup_summary
       [ (("alpha", None), M.Mcp_cancelled) ]
     = [ M.Add_mcp_warning
           ( [ "MCP startup interrupted. The following servers were not \
                initialized: alpha" ],
             [ "alpha" ], None ) ]);
    ("mcp failure restores running status header",
     S.mcp_failure_restores_running_header = "Working"
     && not S.mcp_complete_clears_running_task);
    ("mcp complete preserves review status",
     S.mcp_complete_preserves_review_status);
    ("mcp lag settles and reports explicit cancellations",
     S.mcp_lag_outcome S.Explicit_cancellation = `Report_cancelled
     && S.mcp_lag_outcome S.Cancellation_after_lag = `Report_cancelled
     && S.mcp_lag_outcome S.Failure_after_lag
        = `Warn_incomplete_not_interrupted);
    ("mcp lag recheck settle without starting reports once",
     S.mcp_lag_outcome S.Identical_failure_recheck = `Report_again
     && S.mcp_lag_outcome S.Settle_without_starting
        = `Report_failure_once_then_idle);
    ("mcp late completed failure no reopen no carry next start",
     S.mcp_lag_outcome S.Late_failure_next_round = `Ignore_no_reopen
     && S.mcp_lag_outcome S.Completed_failure_next_round = `No_carry_over
     && S.mcp_lag_outcome S.Next_reported_start = `Reactivate_progress);
    ("disconnect drops stale mcp keeps active turn busy",
     S.disconnect_task_running ~turn_active:true
     && not (S.disconnect_task_running ~turn_active:false)) ]
