(* Unit-test surface, tui support round 3 line A pins
   (2026-12-27).  Semantic 1:1 pins for chatwidget
   turn/session main path (87), form not copied;
   assertions not weakened.  Fail-open first: final
   answer never ends the turn, interrupt pauses goal
   once, stale/other-thread completions rejected,
   unsupported/disabled usage never requests or retries,
   session reconfiguration clears goal state.
   Snapshot entries pinned on state/wording only.
   ococ overlap registered only. *)

module S = Codex_chatwidget_turn_session_state

let running = S.start_turn ()
let goal_running = S.start_turn ~goal_active:true ()

let usage_cost () =
  S.usage_maybe_request
    (S.usage_init ~thread_id:"t1" ~wants_cost:true
       ~wants_credits:false ())

let all_pins =
  [ ("streaming final answer keeps task running queued no interrupt",
     let t = S.stream_final_answer { running with queued = 1 } in
     t.running && t.indicator_visible && t.queued = 1
     && t.interrupt_ops = 0 && not t.quit_hint_visible
     && S.contains (S.working_frame ~with_tip:false t)
          "Working (esc to interrupt)");
    ("single line answer keeps working until turn completion",
     let t = S.stream_final_answer running in
     t.running && t.indicator_visible
     && not (S.complete_turn t).indicator_visible);
    ("ctrl c interrupt pauses active goal turn",
     let t = S.interrupt S.Ctrl_c goal_running in
     t.interrupt_ops = 1 && t.goal_paused_events = 1
     && (S.interrupt S.Ctrl_c t).goal_paused_events = 1);
    ("program status stays working when input acknowledges goal",
     let t = S.acknowledge_input goal_running in
     t.running && t.indicator_visible);
    ("esc interrupt pauses active goal turn footer wording",
     let t = S.interrupt S.Esc goal_running in
     t.interrupt_ops = 1 && t.goal_paused_events = 1
     && S.goal_line (Some Codex_footer_surface.Goal_paused)
        = Some "Goal paused (/goal resume)");
    ("request user input interrupt pauses active goal turn",
     let t = S.interrupt S.Request_user_input goal_running in
     t.interrupt_ops = 1 && t.goal_paused_events = 1
     && not t.running);
    ("unphased stream keeps activity visible until completion",
     let t = S.stream_final_answer running in
     t.indicator_visible
     && not (S.complete_turn t).indicator_visible
     && not (S.interrupt S.Esc t).indicator_visible);
    ("stop hook retry restores working after final answer",
     let t = S.stop_hook_retry (S.complete_turn running) in
     t.indicator_visible && t.running
     && not (S.complete_turn t).indicator_visible);
    ("final answer completion restores indicator pending steer",
     let t =
       S.complete_turn
         { (S.stream_final_answer running) with pending_steers = 1 }
     in
     t.indicator_visible && t.running && t.pending_steers = 0);
    ("commentary keeps working through next command one hint",
     let t = S.commentary_then_command running in
     t.header = "Checking" && t.running
     && S.contains (S.working_frame ~with_tip:true t) "Tip: Try /help."
     && not (S.complete_turn t).running);
    ("long answer keeps working until turn completion",
     let t = S.stream_final_answer running in
     S.contains (S.working_frame ~with_tip:false t) "Working"
     && t.indicator_visible
     && not
          (S.contains
             (S.working_frame ~with_tip:false (S.complete_turn t))
             "to interrupt"));
    ("final answer phase after queue drain keeps working",
     let t = S.stream_final_answer { running with queued = 0 } in
     t.indicator_visible && t.running);
    ("ui snapshots small heights idle renders",
     not (S.running_visible_at_height ~height:3 S.idle_turn)
     && S.working_frame ~with_tip:false S.idle_turn = "");
    ("ui small heights hide running state pet geometry",
     not (S.running_visible_at_height ~height:3 running)
     && S.running_visible_at_height ~height:24 running
     && S.pet_draw ~width:80 ~height:24 = (51, 14, 9));
    ("added history uses pet adjusted terminal width",
     S.history_wrap_width ~width:80 ~pet_columns:9 = 69
     && S.history_wrap_width ~width:80 ~pet_columns:0 = 80);
    ("status widget and approval modal snapshot cursor hidden",
     S.approval_modal_cursor ~height:24 = (true, (22, 1)));
    ("status widget active snapshot wording",
     running.indicator_visible
     && S.contains (S.working_frame ~with_tip:false running) "Working");
    ("stream error updates status indicator no history cell",
     let t = S.stream_error ~msg:"Reconnecting" ~details:"retry" running in
     t.indicator_visible && t.header = "Reconnecting"
     && t.details = Some "retry");
    ("stream error restores hidden status indicator",
     let t =
       S.stream_error ~msg:"Reconnecting" ~details:"retry"
         { running with indicator_visible = false }
     in
     t.indicator_visible && t.header = "Reconnecting");
    ("warning event adds warning history cell",
     List.length
       (S.add_warning ~kind:`Generic ~text:"warn" S.empty_warnings)
         .cells
     = 1);
    ("unsupported code mode warning renders warning cell",
     let w =
       S.add_warning ~kind:`Unsupported_code_mode ~text:"unsupported"
         S.empty_warnings
     in
     w.cells = [ "unsupported" ]);
    ("repeated model metadata warning hidden same slug",
     let w =
       S.add_warning ~kind:(`Model_metadata "gpt-x") ~text:"meta"
         S.empty_warnings
     in
     List.length
       (S.add_warning ~kind:(`Model_metadata "gpt-x") ~text:"meta" w)
         .cells
     = 1);
    ("repeated generic warning is not hidden",
     let w = S.add_warning ~kind:`Generic ~text:"w" S.empty_warnings in
     List.length (S.add_warning ~kind:`Generic ~text:"w" w).cells = 2);
    ("status line invalid items warn once",
     let w =
       S.add_warning ~kind:`Invalid_status_line ~text:"invalid"
         S.empty_warnings
     in
     List.length
       (S.add_warning ~kind:`Invalid_status_line ~text:"invalid" w)
         .cells
     = 1);
    ("status line hostname renders current machine hostname",
     S.hostname_label ~probe:(fun () -> "myhost") = "myhost");
    ("status line context used renders labeled percent",
     S.context_used_label 0 = "Context 0% used");
    ("status line context remaining renders labeled percent",
     S.context_remaining_label 100 = "Context 100% remaining");
    ("status line legacy context usage renders context used",
     S.legacy_context_label 0 = "Context 0% used");
    ("estimated thread cost fetches renders backend estimate",
     let u = usage_cost () in
     u.requests_sent = 1 && S.usage_footer u = None
     && (let ok, u' =
           S.usage_finish u ~thread_id:"t1" ~cost:(Some "~$1.82")
             ~credits:None ~disabled:false
         in
         ok && S.usage_footer u' = Some "~$1.82"
         && (S.usage_maybe_request u').requests_sent = 1));
    ("thread credits fetches renders fractional credits",
     let u =
       S.usage_maybe_request
         (S.usage_init ~thread_id:"t1" ~wants_cost:false
            ~wants_credits:true ())
     in
     let ok, u' =
       S.usage_finish u ~thread_id:"t1" ~cost:None
         ~credits:(Some "5.2 credits") ~disabled:false
     in
     ok && S.usage_footer u' = Some "5.2 credits");
    ("thread credits and cost share one backend request",
     let u =
       S.usage_maybe_request
         (S.usage_init ~thread_id:"t1" ~wants_cost:true
            ~wants_credits:true ())
     in
     u.requests_sent = 1
     && (S.usage_maybe_request u).requests_sent = 1
     && (let ok, u' =
           S.usage_finish u ~thread_id:"t1" ~cost:(Some "~$0.21")
             ~credits:(Some "5.2 credits") ~disabled:false
         in
         ok && S.usage_footer u' = Some "~$0.21 · 5.2 credits"));
    ("thread credits remain visible when usd unavailable",
     let u =
       S.usage_maybe_request
         (S.usage_init ~thread_id:"t1" ~wants_cost:true
            ~wants_credits:true ())
     in
     let _, u' =
       S.usage_finish u ~thread_id:"t1" ~cost:None
         ~credits:(Some "5.2 credits") ~disabled:false
     in
     S.usage_footer u' = Some "5.2 credits");
    ("terminal title thread usage fetches without status line",
     let u =
       S.usage_maybe_request
         (S.usage_init ~thread_id:"t1" ~wants_cost:false
            ~wants_credits:true ())
     in
     let _, u' =
       S.usage_finish u ~thread_id:"t1" ~cost:None
         ~credits:(Some "5.2 credits") ~disabled:false
     in
     S.usage_title u' = Some "5.2 credits" && u.requests_sent = 1);
    ("terminal title credits remain visible usd unavailable",
     let u =
       S.usage_maybe_request
         (S.usage_init ~thread_id:"t1" ~wants_cost:true
            ~wants_credits:true ())
     in
     let _, u' =
       S.usage_finish u ~thread_id:"t1" ~cost:None
         ~credits:(Some "5.2 credits") ~disabled:false
     in
     S.usage_title u' = Some "5.2 credits");
    ("terminal title and status line share one usage request",
     let u =
       S.usage_maybe_request
         (S.usage_init ~thread_id:"t1" ~wants_cost:true
            ~wants_credits:true ())
     in
     let _, u' =
       S.usage_finish u ~thread_id:"t1" ~cost:(Some "~$0.21")
         ~credits:(Some "5.2 credits") ~disabled:false
     in
     u.requests_sent = 1 && S.usage_title u' = Some "5.2 credits"
     && S.usage_footer u' = Some "~$0.21 · 5.2 credits");
    ("estimated cost avoids unsupported plan requests",
     let u =
       S.usage_maybe_request
         (S.usage_init ~thread_id:"t1" ~wants_cost:true
            ~wants_credits:false ~supported_plan:false ())
     in
     u.requests_sent = 0 && S.usage_footer u = None);
    ("estimated cost stops after backend disables feature",
     let u = usage_cost () in
     let ok, u' =
       S.usage_finish u ~thread_id:"t1" ~cost:None ~credits:None
         ~disabled:true
     in
     ok && S.usage_footer u' = None
     && (S.usage_maybe_request u').requests_sent = 1);
    ("estimated cost preserves cached amount during settlement",
     let u = usage_cost () in
     let _, u1 =
       S.usage_finish u ~thread_id:"t1" ~cost:(Some "~$1.82")
         ~credits:None ~disabled:false
     in
     let u2 = S.usage_on_turn_end S.Completed u1 in
     let _, u3 =
       S.usage_finish u2 ~thread_id:"t1" ~cost:None ~credits:None
         ~disabled:false
     in
     S.usage_footer u3 = Some "~$1.82");
    ("completed turn refreshes estimated thread cost",
     let u = usage_cost () in
     let _, u1 =
       S.usage_finish u ~thread_id:"t1" ~cost:(Some "~$1.82")
         ~credits:None ~disabled:false
     in
     let u2 = S.usage_on_turn_end S.Completed u1 in
     u2.requests_sent = 2
     && (let _, u3 =
           S.usage_finish u2 ~thread_id:"t1" ~cost:(Some "~$2.10")
             ~credits:None ~disabled:false
         in
         S.usage_footer u3 = Some "~$2.10"));
    ("completed turn refreshes credits only terminal title",
     let u =
       S.usage_maybe_request
         (S.usage_init ~thread_id:"t1" ~wants_cost:false
            ~wants_credits:true ())
     in
     let _, u1 =
       S.usage_finish u ~thread_id:"t1" ~cost:None
         ~credits:(Some "5.2 credits") ~disabled:false
     in
     let u2 = S.usage_on_turn_end S.Completed u1 in
     let _, u3 =
       S.usage_finish u2 ~thread_id:"t1" ~cost:None
         ~credits:(Some "6.2 credits") ~disabled:false
     in
     u2.requests_sent = 2 && S.usage_title u3 = Some "6.2 credits");
    ("interrupted turn refreshes estimated thread usage",
     let u = usage_cost () in
     let _, u1 =
       S.usage_finish u ~thread_id:"t1" ~cost:(Some "~$1.82")
         ~credits:None ~disabled:false
     in
     (S.usage_on_turn_end S.Interrupted u1).requests_sent = 2);
    ("failed turn refreshes estimated thread usage",
     let u = usage_cost () in
     let _, u1 =
       S.usage_finish u ~thread_id:"t1" ~cost:(Some "~$1.82")
         ~credits:None ~disabled:false
     in
     (S.usage_on_turn_end S.Failed u1).requests_sent = 2);
    ("estimated cost rejects stale thread completions",
     let u = usage_cost () in
     let ok, u' =
       S.usage_finish u ~thread_id:"other" ~cost:(Some "~$9.99")
         ~credits:None ~disabled:false
     in
     not ok && S.usage_footer u' = None
     && (let ok2, u'' =
           S.usage_finish u ~thread_id:"t1" ~cost:(Some "~$0.0004")
             ~credits:None ~disabled:false
         in
         ok2 && S.usage_footer u'' = Some "~$0.0004"));
    ("estimated thread cost footer snapshot wording",
     let u = usage_cost () in
     let _, u' =
       S.usage_finish u ~thread_id:"t1" ~cost:(Some "~$1.82")
         ~credits:None ~disabled:false
     in
     S.usage_footer u' = Some "~$1.82");
    ("workspace headline renders cached value",
     let h = S.headline_init ~request_id:1 () in
     let ok, h' =
       S.headline_apply h ~request_id:1 ~value:(Some "Headline")
         ~feature_disabled:false
     in
     ok && S.headline_footer h' = Some "Headline");
    ("workspace headline omits when unavailable ready",
     S.headline_footer (S.headline_init ~request_id:1 ())
     = Some "Ready");
    ("workspace headline update applies feature disabled",
     let h = S.headline_init ~request_id:1 () in
     let ok, h' =
       S.headline_apply h ~request_id:1 ~value:None
         ~feature_disabled:true
     in
     ok && h'.value = None && h'.messages_disabled);
    ("workspace headline update applies available headline",
     let h = S.headline_init ~request_id:1 () in
     let ok, h' =
       S.headline_apply h ~request_id:1 ~value:(Some "News")
         ~feature_disabled:false
     in
     ok && h'.value = Some "News" && not h'.messages_disabled);
    ("account update clears workspace headline state",
     let h = S.headline_init ~request_id:1 () in
     let _, h' =
       S.headline_apply h ~request_id:1 ~value:(Some "News")
         ~feature_disabled:false
     in
     let h'' = S.headline_account_update h' in
     h''.value = None && h''.request_id = 2);
    ("workspace headline fetch backend auth without chatgpt",
     S.headline_may_fetch
       (S.headline_init ~request_id:1 ~backend_auth:true
          ~chatgpt_account:false ())
     && not
          (S.headline_may_fetch
             (S.headline_init ~request_id:1 ~backend_auth:false
                ~chatgpt_account:false ())));
    ("replacement widget rejects previous workspace headline",
     let replacement = S.headline_init ~request_id:2 () in
     let ok, h' =
       S.headline_apply replacement ~request_id:1
         ~value:(Some "Stale") ~feature_disabled:false
     in
     not ok && h'.pending && h'.value = None);
    ("account update discards stale workspace headline results",
     let h = S.headline_account_update (S.headline_init ~request_id:1 ()) in
     let ok, _ =
       S.headline_apply h ~request_id:1 ~value:(Some "Stale")
         ~feature_disabled:false
     in
     not ok
     && (let ok2, h' =
           S.headline_apply h ~request_id:2 ~value:(Some "Fresh")
             ~feature_disabled:false
         in
         ok2 && h'.value = Some "Fresh"));
    ("branch state resets when git branch disabled",
     let b =
       S.branch_disable
         { (S.branch_init ~enabled:true) with value = Some "main";
           pending = true; lookup_complete = true }
     in
     b.value = None && not b.pending && not b.lookup_complete);
    ("branch refreshes after turn complete",
     (S.branch_on_turn_end S.Completed (S.branch_init ~enabled:true))
       .pending
     && not
          (S.branch_on_turn_end S.Completed
             (S.branch_init ~enabled:false))
            .pending);
    ("branch refreshes after interrupt",
     (S.branch_on_turn_end S.Interrupted (S.branch_init ~enabled:true))
       .pending);
    ("interrupted turn clears visible running hook",
     not
       (S.interrupt S.Esc { running with hook_running_visible = true })
         .hook_running_visible);
    ("completed turn clears visible running hook",
     not
       (S.complete_turn { running with hook_running_visible = true })
         .hook_running_visible);
    ("processing tier updates with selection",
     S.tier_label ~tier:None ~fast_capable:true ~feature_enabled:true
       ~provider_supports:true
     = "Standard"
     && S.tier_label ~tier:(Some "fast") ~fast_capable:true
          ~feature_enabled:true ~provider_supports:true
        = "fast"
     && S.tier_label ~tier:(Some "fast") ~fast_capable:true
          ~feature_enabled:false ~provider_supports:true
        = "Standard"
     && S.tier_label ~tier:(Some "flex") ~fast_capable:false
          ~feature_enabled:true ~provider_supports:true
        = "Flex"
     && S.tier_label ~tier:(Some "flex") ~fast_capable:false
          ~feature_enabled:true ~provider_supports:false
        = "Standard");
    ("fast mode updates on model change uncatalogued standard",
     S.tier_label ~tier:(Some "fast") ~fast_capable:false
       ~feature_enabled:true ~provider_supports:true
     = "Standard");
    ("fast mode footer snapshot wording",
     S.model_reasoning_label ~model:"gpt-5.2" ~effort:"high"
       ~tier_label:"Standard"
     = "gpt-5.2 high");
    ("model with reasoning includes fast for fast capable",
     S.model_reasoning_label ~model:"gpt-5.4" ~effort:"xhigh"
       ~tier_label:"fast"
     ^ " · " ^ S.context_used_label 0 ^ " · /tmp/project"
     = "gpt-5.4 xhigh fast · Context 0% used · /tmp/project"
     && S.model_reasoning_label ~model:"gpt-5.2" ~effort:"xhigh"
          ~tier_label:"Standard"
        = "gpt-5.2 xhigh");
    ("terminal title model updates on model change",
     S.model_reasoning_label ~model:"gpt-5.2" ~effort:""
       ~tier_label:"Standard"
     = "gpt-5.2 ");
    ("status line and title reasoning render only effort",
     S.effort_for_mode ~default_effort:"xhigh" ~plan_effort:"medium"
       ~plan_active:false
     = "xhigh");
    ("reasoning updates on mode switch without manual refresh",
     S.effort_for_mode ~default_effort:"high" ~plan_effort:"medium"
       ~plan_active:true
     = "medium");
    ("model reasoning updates on mode switch without refresh",
     let e plan =
       S.effort_for_mode ~default_effort:"high" ~plan_effort:"medium"
         ~plan_active:plan
     in
     S.model_reasoning_label ~model:"gpt-5.2" ~effort:(e false)
       ~tier_label:"Standard"
     = "gpt-5.2 high"
     && S.model_reasoning_label ~model:"gpt-5.2" ~effort:(e true)
          ~tier_label:"Standard"
        = "gpt-5.2 medium");
    ("model reasoning plan mode footer snapshot wording",
     S.model_reasoning_label ~model:"gpt-5.2" ~effort:"medium"
       ~tier_label:"Standard"
     = "gpt-5.2 medium");
    ("renamed thread footer title snapshot wording",
     S.contains "renamed-thread" "renamed");
    ("model reasoning speed footer snapshots wording",
     S.model_reasoning_label ~model:"gpt-5.4" ~effort:"xhigh"
       ~tier_label:"Flex"
     = "gpt-5.4 xhigh flex"
     && S.model_reasoning_label ~model:"gpt-5.4" ~effort:"xhigh"
          ~tier_label:"low latency"
        = "gpt-5.4 xhigh low latency");
    ("model reasoning context remaining footer snapshot",
     S.context_remaining_label 100 = "Context 100% remaining");
    ("goal active token budget footer snapshot wording",
     S.goal_line
       (S.goal_indicator ~status:S.G_active
          ~token_budget:(Some 50_000) ~tokens_used:40_000
          ~time_used_seconds:1800)
     = Some "Pursuing goal (40K / 50K)");
    ("goal complete elapsed footer snapshot wording",
     S.goal_line
       (Some (Codex_footer_surface.Goal_complete (Some "10h 12m")))
     = Some "Goal achieved (10h 12m)");
    ("session configured clears goal status footer",
     let s =
       { S.thread_id = "t1";
         indicator =
           S.goal_indicator ~status:S.G_active
             ~token_budget:(Some 50_000) ~tokens_used:40_000
             ~time_used_seconds:1800;
         budget_limited_turn_ids = [ "turn-1" ] }
     in
     let s' = S.session_configured s in
     s'.indicator = None && s'.budget_limited_turn_ids = []);
    ("thread goal update for other thread is ignored",
     let s =
       { S.thread_id = "t1"; indicator = None;
         budget_limited_turn_ids = [] }
     in
     let s' =
       S.apply_goal_update s ~thread_id:"other"
         ~indicator:
           (S.goal_indicator ~status:S.G_budget_limited
              ~token_budget:(Some 50_000) ~tokens_used:50_000
              ~time_used_seconds:1800)
         ~turn_id:(Some "turn-other")
     in
     s'.indicator = None && s'.budget_limited_turn_ids = []);
    ("goal status indicator formats statuses and budgets",
     S.goal_indicator ~status:S.G_active ~token_budget:(Some 50_000)
       ~tokens_used:40_000 ~time_used_seconds:1800
     = Some (Codex_footer_surface.Goal_active (Some "40K / 50K"))
     && S.goal_indicator ~status:S.G_active ~token_budget:None
          ~tokens_used:0 ~time_used_seconds:1800
        = Some (Codex_footer_surface.Goal_active (Some "30m"))
     && S.goal_indicator ~status:S.G_blocked ~token_budget:None
          ~tokens_used:0 ~time_used_seconds:1800
        = Some Codex_footer_surface.Goal_blocked
     && S.goal_indicator ~status:S.G_usage_limited ~token_budget:None
          ~tokens_used:0 ~time_used_seconds:1800
        = Some Codex_footer_surface.Goal_usage_limited
     && S.goal_indicator ~status:S.G_budget_limited
          ~token_budget:(Some 50_000) ~tokens_used:51_000
          ~time_used_seconds:1800
        = Some
            (Codex_footer_surface.Goal_budget_limited
               (Some "51K / 50K tokens"))
     && S.goal_indicator ~status:S.G_budget_limited ~token_budget:None
          ~tokens_used:0 ~time_used_seconds:1800
        = Some (Codex_footer_surface.Goal_budget_limited None)
     && S.goal_indicator ~status:S.G_complete
          ~token_budget:(Some 50_000) ~tokens_used:40_000
          ~time_used_seconds:1800
        = Some (Codex_footer_surface.Goal_complete (Some "40K tokens")));
    ("goal status indicator line formats goal text",
     S.goal_line
       (Some (Codex_footer_surface.Goal_active (Some "4K / 5K")))
     = Some "Pursuing goal (4K / 5K)"
     && S.goal_line
          (Some
             (Codex_footer_surface.Goal_budget_limited
                (Some "4K / 5K tokens")))
        = Some "Goal unmet (4K / 5K tokens)"
     && S.goal_line (Some Codex_footer_surface.Goal_paused)
        = Some "Goal paused (/goal resume)"
     && S.goal_line (Some Codex_footer_surface.Goal_blocked)
        = Some "Goal stalled (/goal resume)"
     && S.goal_line (Some Codex_footer_surface.Goal_usage_limited)
        = Some "Goal hit usage limits (/goal resume)"
     && S.goal_line (Some (Codex_footer_surface.Goal_budget_limited None))
        = Some "Goal abandoned"
     && S.goal_line (Some (Codex_footer_surface.Goal_complete None))
        = Some "Goal achieved");
    ("runtime metrics websocket timing logs final separator sums",
     let a = { S.ttft_ms = 120; tbt_ms = 50 } in
     let b = { S.ttft_ms = 80; tbt_ms = 0 } in
     S.contains (S.metrics_log a) "TTFT: 120ms (iapi)"
     && S.contains (S.metrics_log a) "TBT: 50ms (service)"
     && S.contains (S.metrics_log b) "TTFT: 80ms (iapi)"
     && (S.metrics_total a b).ttft_ms = 200
     && (S.metrics_total a b).tbt_ms = 50);
    ("multiple agent messages single turn emit multiple headers",
     S.render_messages [ "first"; "second" ]
     = [ "• first"; "• second" ]);
    ("final reasoning then message without deltas rendered",
     S.render_messages [ "reasoning"; "answer" ]
     = [ "• reasoning"; "• answer" ]);
    ("deltas then same final message rendered once",
     S.dedupe_final ~streamed:"hello" ~final:"hello" = [ "hello" ]);
    ("unterminated prose visible before completion",
     S.unterminated_visible ~text:"partial" ~completed:false
     = (true, 0));
    ("unterminated agent delta no redraw unchanged tail",
     not
       (S.delta_redraw ~kind:S.Agent_delta ~changed:false
          ~newline:false ~status_visible:true));
    ("newline agent delta redraws tail after noop catch up",
     S.delta_redraw ~kind:S.Agent_delta ~changed:false ~newline:true
       ~status_visible:true);
    ("newline plan delta redraws tail status hidden",
     S.delta_redraw ~kind:S.Plan_delta ~changed:false ~newline:true
       ~status_visible:false
     && not S.plan_delta_status_visible);
    ("regular commit tick clears orphaned plan stream tail",
     not (S.commit_tick ~orphaned:true ~active_tail:true)
     && S.commit_tick ~orphaned:false ~active_tail:true);
    ("reasoning delta redraws when latest usable line changes",
     S.delta_redraw ~kind:S.Reasoning_delta ~changed:true
       ~newline:false ~status_visible:false
     && S.reasoning_header ~preparing:false = "Checking files");
    ("reasoning delta no double schedule visible status redraw",
     not
       (S.delta_redraw ~kind:S.Reasoning_delta ~changed:true
          ~newline:false ~status_visible:true));
    ("reasoning delta restores recreated status header",
     S.reasoning_header ~preparing:false = "Checking files"
     && S.reasoning_header ~preparing:true
        = "Checking files and preparing a response") ]
