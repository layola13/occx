(* Unit-test surface, tui support round 4 line C pins
   (2026-12-27).  Semantic 1:1 pins for the chatwidget
   status/rate-limit/hook segments (85), form not
   copied; assertions not weakened.  Fail-open first:
   stale git/credit/workspace state never applies or
   clears a hard stop, missing reached-type never
   prompts or refreshes, hidden notices still track,
   blocked hook feedback retained, context-only hook
   output stays out of history.  Snapshot entries
   pinned on state/wording only, golden format frozen. *)

module S = Codex_chatwidget_status_rate_hook_state

let snap ?(used = 95) ?credits ?individual ?plan ?reached
    ?spend ?(usable = false) ?(id = "codex") () =
  { S.snapshot_empty with limit_id = id; primary_used = used;
    credits_balance = credits; individual_limit = individual;
    plan_type = plan; reached_type = reached;
    spend_control = spend; credits_usable = usable }

let ctx = S.prompt_ctx_default

let hook status message =
  S.hook "pre_tool_use" status message

let all_pins =
  [ ("finalized voice transcript renders beside streamed cell",
     not (S.voice_transcript_visible ~finalized:false)
     && S.voice_transcript_line ~finalized:true "hello"
        = Some "hello"
     && S.voice_transcript_line ~finalized:false "hello"
        = None);
    ("token count none resets context indicator",
     let s =
       S.context_on_token_count S.context_unknown
         (Some (12_700, Some 13_000))
     in
     s.percent_left = Some 30
     && (S.context_on_token_count s None).percent_left = None);
    ("resumed session hides unknown token usage until update",
     not (S.resumed_context_visible S.context_unknown)
     && S.resumed_context_visible
          (S.context_on_token_count S.context_unknown
             (Some (0, Some 100_000))));
    ("app server cyber policy error renders dedicated notice",
     S.cyber_notice_hides_server_fallback S.cyber_policy_notice
     && S.contains S.cyber_policy_notice
          "extra care with some cybersecurity requests");
    ("daybreak refusal offers enable for the next turn",
     let off =
       S.daybreak_refusal ~enabled:false ~eligible:true
         ~astra:false
     in
     S.contains off.notice "Daybreak is currently off"
     && List.mem "Enable Daybreak" off.picker
     && off.ops_sent = 0
     && not
          (S.daybreak_picker_numbered ~prompt_chars:1002
             ~structured:false)
     && not
          (S.daybreak_picker_numbered ~prompt_chars:10
             ~structured:true)
     && S.contains S.daybreak_logs_consent_line
          "Include logs and session history?"
     && (S.daybreak_refusal ~enabled:true ~eligible:true
           ~astra:false)
          .notice
        |> fun n -> S.contains n "Daybreak is on"
     && not
          (List.mem "Enable Daybreak"
             (S.daybreak_refusal ~enabled:true ~eligible:true
                ~astra:false)
               .picker)
     && S.contains
          (S.daybreak_refusal ~enabled:false ~eligible:false
             ~astra:true)
            .notice
          "isn");
    ("app server model verification renders warning",
     S.contains S.model_verification_warning
       "multiple flags for possible cybersecurity risk"
     && S.contains S.model_verification_warning
          "https://chatgpt.com/cyber");
    ("context indicator shows used tokens when window unknown",
     let s =
       S.context_on_token_count S.context_unknown
         (Some (106_000, None))
     in
     s.percent_left = None && s.used_tokens = Some 106_000
     && S.statusline_context ~last_used:40_000 ~window:None
        = (None, 40_000, None)
     && S.statusline_context ~last_used:40_000
          ~window:(Some 68_000)
        = (Some 68_000, 40_000, Some 50));
    ("token usage update uses runtime context window",
     S.effective_window ~runtime:(Some 950_000)
       ~config:(Some 1_000_000)
     = Some 950_000
     && S.window_label 950_000 = "950K window"
     && (S.context_on_token_count S.context_unknown
           (Some (0, Some 950_000)))
          .percent_left
        = Some 100);
    ("status line git summary items render values",
     let g =
       { S.pr_number = Some 20_252; additions = 143;
         deletions = 22 }
     in
     S.git_pr_value g = Some "PR #20252"
     && S.git_branch_changes_value g = Some "+143 -22");
    ("raw output status line value only shows when enabled",
     S.raw_output_value false = None
     && S.raw_output_value true = Some "raw output");
    ("status line branch changes render no changes",
     S.git_branch_changes_value
       { S.pr_number = None; additions = 0; deletions = 0 }
     = Some "No changes");
    ("stale status line git summary update is ignored",
     let g =
       { S.pr_number = Some 42; additions = 1; deletions = 0 }
     in
     let s =
       S.git_apply { S.task_id = 1; summary = None;
                     pending = true }
         ~completion_id:1 g
     in
     S.git_pr_value (Option.get s.summary) = Some "PR #42"
     && (let inv = S.git_invalidate s in
         (S.git_apply inv ~completion_id:1 g).summary = None
         && inv.pending));
    ("raw output mode can change without inserting notice",
     S.raw_output_toggle ~notify:false true = (true, None)
     && (match S.raw_output_toggle ~notify:true false with
         | false, Some n ->
             S.contains n "Raw output mode off"
         | _ -> false));
    ("flush answer stream keeps default reflow plain tail",
     let d = S.flush_stream ~kind:`Plain in
     d.insert_history && not d.reflow_scrollback
     && d.deferred = false && d.consolidated);
    ("flush answer stream requests reflow for tables",
     let d = S.flush_stream ~kind:`Table in
     d.reflow_scrollback && d.deferred
     && not d.provisional_insert);
    ("completed plan table tail skips provisional insert",
     let d = S.flush_stream ~kind:`Plan_table in
     d.insert_history && not d.provisional_insert
     && S.plan_table_separator <> "");
    ("managed pets requirement prevents loading saved pet",
     S.pet_load ~managed_required:true ~configured:true
     = (false, None, None));
    ("configured pet load deferred until after construction",
     S.pet_load_deferred ~constructed:false ~configured:true
     = None
     && S.pet_load_deferred ~constructed:true ~configured:true
        = Some "default");
    ("rate limit source requires account auth or gateway",
     S.rate_limit_source ~account_auth:false
       ~gateway_url:None ~attached:false ~read_only:false
     = None
     && S.rate_limit_source ~account_auth:true
          ~gateway_url:None ~attached:false ~read_only:false
        = Some S.Account
     && S.rate_limit_source ~account_auth:false
          ~gateway_url:(Some "https://gateway.example.com/v1/usage/me")
          ~attached:false ~read_only:false
        = None
     && S.rate_limit_source ~account_auth:false
          ~gateway_url:(Some "https://gateway.example.com/v1/usage/me")
          ~attached:true ~read_only:false
        = Some (S.Gateway "https://gateway.example.com/v1/usage/me")
     && S.rate_limit_source ~account_auth:true
          ~gateway_url:None ~attached:true ~read_only:true
        = None);
    ("rate limit warnings emit thresholds",
     let s, w1 =
       S.take_warnings S.warning_state_empty
         ~plan_plus_or_team:false
         ~secondary:(Some 10.0, Some 10079)
         ~primary:(Some 55.0, Some 299)
     in
     let s, w2 =
       S.take_warnings s ~plan_plus_or_team:false
         ~secondary:(Some 55.0, Some 10081)
         ~primary:(Some 10.0, Some 299)
     in
     let s, w3 =
       S.take_warnings s ~plan_plus_or_team:false
         ~secondary:(Some 10.0, Some 10081)
         ~primary:(Some 80.0, Some 299)
     in
     let s, w4 =
       S.take_warnings s ~plan_plus_or_team:false
         ~secondary:(Some 80.0, Some 10081)
         ~primary:(Some 10.0, Some 299)
     in
     let s, w5 =
       S.take_warnings s ~plan_plus_or_team:false
         ~secondary:(Some 10.0, Some 10081)
         ~primary:(Some 95.0, Some 299)
     in
     let _s, w6 =
       S.take_warnings s ~plan_plus_or_team:false
         ~secondary:(Some 95.0, Some 10079)
         ~primary:(Some 10.0, Some 299)
     in
     w1 @ w2 @ w3 @ w4 @ w5 @ w6
     = [ "Heads up, you have less than 25% of your 5h limit left.";
         "Heads up, you have less than 25% of your weekly limit left.";
         "Heads up, you have less than 5% of your 5h limit left.";
         "Heads up, you have less than 5% of your weekly limit left." ]);
    ("early threshold scoped and deduplicated",
     let warn plan window used =
       snd
         (S.take_warnings S.warning_state_empty
            ~plan_plus_or_team:plan
            ~secondary:(None, None)
            ~primary:(Some used, window))
       <> []
     in
     warn true (Some 300) 50.0 && warn true (Some 299) 50.0
     && not (warn false (Some 300) 50.0)
     && not (warn true (Some 10080) 50.0)
     && not (warn true None 50.0)
     && (let s, w =
           S.take_warnings S.warning_state_empty
             ~plan_plus_or_team:true
             ~secondary:(None, None)
             ~primary:(Some 50.0, Some 300)
         in
         List.length w = 1
         && snd
              (S.take_warnings s ~plan_plus_or_team:true
                 ~secondary:(None, None)
                 ~primary:(Some 50.0, Some 300))
            = []));
    ("rate limit warnings monthly",
     snd
       (S.take_warnings S.warning_state_empty
          ~plan_plus_or_team:false
          ~secondary:(Some 75.0, Some 43199)
          ~primary:(None, None))
     = [ "Heads up, you have less than 25% of your monthly limit left." ]);
    ("duration labels only render supported windows",
     S.duration_label 120 = None
     && S.duration_label (24 * 60) = Some "daily"
     && S.duration_label (365 * 24 * 60) = Some "annual");
    ("warnings use generic fallback labels",
     snd
       (S.take_warnings S.warning_state_empty
          ~plan_plus_or_team:false
          ~secondary:(Some 75.0, None)
          ~primary:(Some 75.0, None))
     = [ "Heads up, you have less than 25% of your secondary usage limit left.";
         "Heads up, you have less than 25% of your usage limit left." ]);
    ("warnings use secondary fallback unsupported window",
     snd
       (S.take_warnings S.warning_state_empty
          ~plan_plus_or_team:false
          ~secondary:(Some 75.0, Some 120)
          ~primary:(None, None))
     = [ "Heads up, you have less than 25% of your secondary usage limit left." ]);
    ("status line secondary fallback unsupported window",
     S.limit_item_value ~item:`Weekly ~primary:None
       ~secondary:(Some { S.used = 50; minutes = Some 120 })
     = Some "secondary usage 50% left");
    ("status line legacy limit items prefer matching windows",
     let primary = Some { S.used = 94; minutes = Some 10080 } in
     let secondary = Some { S.used = 40; minutes = Some 300 } in
     S.limit_item_value ~item:`Five_hour ~primary ~secondary
     = Some "5h 60% left"
     && S.limit_item_value ~item:`Weekly ~primary ~secondary
        = Some "weekly 6% left");
    ("status line secondary non weekly when primary weekly",
     let primary = Some { S.used = 94; minutes = Some 10080 } in
     let secondary =
       Some { S.used = 35; minutes = Some (30 * 24 * 60) }
     in
     S.limit_item_value ~item:`Five_hour ~primary ~secondary
     = Some "monthly 65% left"
     && S.limit_item_value ~item:`Weekly ~primary ~secondary
        = Some "weekly 6% left");
    ("five hour item omits weekly only limit",
     let primary = Some { S.used = 9; minutes = Some 10080 } in
     S.limit_item_value ~item:`Five_hour ~primary
       ~secondary:None
     = None
     && S.limit_item_value ~item:`Weekly ~primary
          ~secondary:None
        = Some "weekly 91% left");
    ("single monthly primary omits weekly limit item",
     let primary =
       Some { S.used = 35; minutes = Some (30 * 24 * 60) }
     in
     S.limit_item_value ~item:`Weekly ~primary ~secondary:None
     = None
     && S.limit_item_value ~item:`Five_hour ~primary
          ~secondary:None
        = Some "monthly 65% left");
    ("secondary only non weekly omits primary limit item",
     let secondary =
       Some { S.used = 35; minutes = Some (30 * 24 * 60) }
     in
     S.limit_item_value ~item:`Five_hour ~primary:None
       ~secondary
     = None
     && S.limit_item_value ~item:`Weekly ~primary:None
          ~secondary
        = Some "monthly 65% left");
    ("snapshot keeps prior credits missing from headers",
     let prior = snap ~credits:"17.5" () in
     let merged =
       S.merge_snapshot ~authoritative:false prior (snap ())
     in
     merged.credits_balance = Some "17.5"
     && not merged.credits_unlimited);
    ("rolling snapshot preserves prior individual limit",
     let prior =
       snap
         ~individual:("8,000 of 25,000 credits used", 68.0)
         ()
     in
     (S.merge_snapshot ~authoritative:false prior
        (snap ~used:20 ()))
       .individual_limit
     = Some ("8,000 of 25,000 credits used", 68.0)
     && (S.merge_snapshot ~authoritative:true prior
           (snap ~used:30 ()))
          .individual_limit
        = None);
    ("snapshot updates and retains plan type",
     let p1 =
       S.merge_snapshot ~authoritative:true S.snapshot_empty
         (snap ~plan:"Plus" ())
     in
     let p2 =
       S.merge_snapshot ~authoritative:true p1
         (snap ~plan:"Pro" ())
     in
     p1.plan_type = Some "Plus" && p2.plan_type = Some "Pro"
     && (S.merge_snapshot ~authoritative:true p2 (snap ()))
          .plan_type
        = Some "Pro"
     && (S.merge_snapshot ~authoritative:true p2
           (snap ~plan:"unknown" ()))
          .plan_type
        = Some "Pro");
    ("snapshots keep separate entries per limit id",
     let store =
       S.store_snapshot []
         (snap ~used:20 ~credits:"1" ())
       |> fun st ->
       S.store_snapshot st
         (snap ~used:90 ~id:"codex_other" ())
     in
     (List.assoc "codex" store).primary_used = 20
     && (List.assoc "codex_other" store).primary_used = 90
     && (List.assoc "codex_other" store).credits_balance
        = None);
    ("switch prompt skips when on lower cost model",
     S.prompt_on_snapshot
       { ctx with lower_cost_model = true }
       S.Prompt_idle
     = S.Prompt_idle);
    ("hidden warnings skip history footer and model switch",
     let s, w =
       S.spend_update
         { S.announced = []; notice_visible = false;
           tracked_used = 0 }
         ~used:95 ~hidden:true
     in
     w = [] && not s.notice_visible
     && S.prompt_on_snapshot { ctx with hidden_notice = true }
          S.Prompt_idle
        = S.Prompt_idle);
    ("hidden warnings keep tracking monthly usage",
     let s, _ =
       S.spend_update
         { S.announced = []; notice_visible = false;
           tracked_used = 0 }
         ~used:85 ~hidden:true
     in
     s.tracked_used = 85 && s.announced <> []
     && S.spend_notice ~used:85 ~width:88
        = Some "monthly spend limit: 15% left");
    ("provider monthly spend warns once per threshold",
     let s0 =
       { S.announced = []; notice_visible = false;
         tracked_used = 0 }
     in
     let s1, w1 = S.spend_update s0 ~used:70 ~hidden:false in
     let s2, w2 = S.spend_update s1 ~used:70 ~hidden:false in
     let s3, w3 = S.spend_update s2 ~used:85 ~hidden:false in
     let _s4, w4 = S.spend_update s3 ~used:99 ~hidden:false in
     List.length w1 = 1 && w2 = [] && List.length w3 = 1
     && S.contains (List.hd w4) ">99%"
     && S.spend_notice ~used:90 ~width:88
        = Some "monthly spend limit: 10% left"
     && S.spend_notice ~used:99 ~width:42
        = Some "monthly spend <1% left");
    ("custom provider warns without switch prompt",
     S.custom_provider_notice ~used:96 ~sparse:false
     = Some "weekly limit: only 4% left"
     && S.custom_provider_notice ~used:40 ~sparse:true
        = Some "weekly limit: only 4% left"
     && S.custom_provider_notice ~used:40 ~sparse:false
        = None
     && S.prompt_on_snapshot { ctx with codex_limit = false }
          S.Prompt_idle
        = S.Prompt_idle);
    ("switch prompt skips non codex limit",
     S.prompt_on_snapshot { ctx with codex_limit = false }
       S.Prompt_pending
     = S.Prompt_idle);
    ("usage warnings follow workspace credit flags",
     S.warnings_enabled (snap ~usable:true ())
     = false
     && S.warnings_enabled (snap ~usable:false ())
     && S.warnings_enabled
          (snap ~usable:true ~reached:"workspace" ()));
    ("warnings show when authoritative clears credits",
     let merged =
       S.merge_snapshot ~authoritative:true
         (snap ~used:0 ~usable:true ~credits:"5" ())
         (snap ~used:95 ())
     in
     S.warnings_enabled merged
     && S.prompt_on_snapshot ctx S.Prompt_idle
        = S.Prompt_pending);
    ("prompt clears pending when credits become usable",
     S.prompt_on_snapshot { ctx with credits_usable = true }
       S.Prompt_pending
     = S.Prompt_idle);
    ("prompt clears when account usage recovers",
     let recovering =
       S.prompt_on_snapshot { ctx with usage_recovered = true }
         S.Prompt_shown
     in
     recovering = S.Prompt_recovering 5
     && S.recovering_line 1 = "Dismissing in 1 second\xe2\x80\xa6"
     && S.prompt_tick recovering 0 = S.Prompt_idle
     && S.prompt_on_snapshot { ctx with usage_recovered = true }
          S.Prompt_pending
        = S.Prompt_idle);
    ("recovery prompt can be dismissed manually",
     S.prompt_dismiss (S.Prompt_recovering 5) = S.Prompt_idle);
    ("prompt dismisses shown when credits become usable",
     S.prompt_on_snapshot { ctx with credits_usable = true }
       S.Prompt_shown
     = S.Prompt_done);
    ("warnings preserve workspace limit sparse snapshots",
     let merged =
       S.merge_snapshot ~authoritative:false
         (snap ~used:0 ~reached:"workspace" ~usable:true ())
         (snap ~used:95 ())
     in
     S.warnings_enabled merged
     && merged.reached_type = Some "workspace");
    ("warnings keep workspace limit after rolling credits",
     let merged =
       S.merge_snapshot ~authoritative:false
         (snap ~used:0 ~reached:"workspace" ())
         (snap ~used:95 ~credits:"3" ~usable:true ())
     in
     S.warnings_enabled merged
     && merged.reached_type = Some "workspace");
    ("warnings keep explicit rolling workspace limit",
     S.warnings_enabled
       (snap ~used:95 ~reached:"workspace" ~usable:true
          ~spend:true ()));
    ("warnings keep newly reached workspace limit",
     let merged =
       S.merge_snapshot ~authoritative:false
         (snap ~used:0 ~spend:false ())
         (snap ~used:95 ~reached:"workspace" ())
     in
     S.warnings_enabled merged
     && S.contains
          (fst (S.member_prompt S.Usage_limit_nudge))
          "Request a limit increase from your owner");
    ("warnings preserve and clear spend control state",
     let blocked = snap ~used:0 ~spend:true () in
     let sparse =
       S.merge_snapshot ~authoritative:false blocked
         (snap ~used:95 ())
     in
     let recovered =
       S.merge_snapshot ~authoritative:false sparse
         (snap ~used:95 ~spend:false ~usable:true ())
     in
     sparse.spend_control = Some true
     && S.warnings_enabled sparse
     && recovered.spend_control = Some false
     && not (S.warnings_enabled recovered)
     && (S.merge_snapshot ~authoritative:false recovered
           (snap ~used:95 ()))
          .spend_control
        = Some false);
    ("rolling credits preserve depleted workspace routing",
     let merged =
       S.merge_snapshot ~authoritative:false
         (snap ~used:0 ~reached:"member_credits" ())
         (snap ~used:95 ~credits:"0" ~spend:false ())
     in
     merged.reached_type = Some "member_credits"
     && S.contains
          (fst (S.member_prompt S.Credits_nudge))
          "Ask your workspace owner to add more");
    ("warnings clear workspace limit authoritative snapshot",
     let merged =
       S.merge_snapshot ~authoritative:true
         (snap ~used:0 ~reached:"workspace" ())
         (snap ~used:0 ~credits:"9" ~usable:true ())
     in
     merged.reached_type = None
     && not (S.warnings_enabled merged));
    ("switch prompt shows once per session",
     S.prompt_maybe_show ctx S.Prompt_pending = S.Prompt_shown
     && S.prompt_on_snapshot
          { ctx with shown_this_session = true }
          S.Prompt_idle
        = S.Prompt_idle);
    ("account update clears derived usage limit state",
     let warnings, reached, spend, prompt, store =
       S.account_update_clears
     in
     warnings.primary_index = 0 && warnings.secondary_index = 0
     && reached = None && spend = None
     && prompt = S.Prompt_idle && store = []);
    ("switch prompt respects hidden notice",
     S.prompt_on_snapshot { ctx with hidden_notice = true }
       S.Prompt_pending
     = S.Prompt_idle);
    ("switch prompt defers until task complete",
     S.prompt_maybe_show { ctx with task_running = true }
       S.Prompt_pending
     = S.Prompt_pending
     && S.prompt_maybe_show ctx S.Prompt_pending
        = S.Prompt_shown);
    ("rate limit switch prompt popup snapshot wording",
     S.contains S.prompt_popup_line "lower-cost model"
     && S.prompt_maybe_show ctx
          (S.prompt_on_snapshot ctx S.Prompt_idle)
        = S.Prompt_shown);
    ("workspace member credits depleted prompts sends credits",
     S.member_prompt S.Credits_nudge
     |> fun (line, kind) ->
     S.contains line "workspace owner" && kind = S.Credits_nudge);
    ("workspace member usage limit prompts sends usage limit",
     snd (S.member_prompt S.Usage_limit_nudge)
     = S.Usage_limit_nudge);
    ("sparse snapshot preserves member limit type",
     S.member_kind ~prior:S.Usage_limit_nudge
       ~error_is_usage_limit:false
     = S.Usage_limit_nudge
     && S.contains
          (fst (S.member_prompt S.Usage_limit_nudge))
          "Request a limit increase from your owner");
    ("usage limit error remaps stale member credits state",
     S.member_kind ~prior:S.Credits_nudge
       ~error_is_usage_limit:true
     = S.Usage_limit_nudge);
    ("workspace owner states do not prompt for owner nudge",
     not (S.owner_nudge_prompt ~reached_type:(Some "owner_credits"))
     && not
          (S.owner_nudge_prompt ~reached_type:(Some "owner_usage")));
    ("workspace owner states render specific messages",
     S.contains (S.owner_state_message "owner_credits")
       "Increase your limits to continue using codex."
     && S.owner_state_message "owner_usage"
        = S.owner_state_message "owner_credits");
    ("gateway spend limit keeps guidance despite stale state",
     S.gateway_guidance ~stale_workspace_state:true
       "Ask in #ai-access or visit https://example.com/budget\nThen request access."
     |> fun g ->
     S.contains g "Then request access."
     && S.contains g "#ai-access");
    ("academic researchers usage limit renders admin guidance",
     S.contains S.academic_guidance
       "send a request to your admin or try again later");
    ("missing reached type does not prompt or refresh",
     not (S.owner_nudge_prompt ~reached_type:None));
    ("owner nudge default no dismisses without sending",
     S.nudge_answer ~yes:false = `Dismiss_no_send);
    ("owner nudge reappears after dismissing no",
     S.nudge_reappears ~dismissed_before:true
     && S.owner_nudge_prompt
          ~reached_type:(Some "member_usage"));
    ("owner credits nudge completion renders feedback",
     S.nudge_feedback S.Credits_nudge `Sent
     = "Workspace owner notified."
     && S.nudge_feedback S.Credits_nudge `Cooldown
        = "Workspace owner was already notified recently."
     && S.nudge_feedback S.Credits_nudge `Failed
        = "Could not notify your workspace owner. Please try again.");
    ("owner usage limit nudge completion renders feedback",
     S.nudge_feedback S.Usage_limit_nudge `Sent
     = "Limit increase requested."
     && S.nudge_feedback S.Usage_limit_nudge `Cooldown
        = "A limit increase was already requested recently."
     && S.nudge_feedback S.Usage_limit_nudge `Failed
        = "Could not request a limit increase. Please try again."
     && not (S.nudge_start ~in_flight:true));
    ("user prompt submit hook notifications render",
     let running =
       { (hook S.Hook_running "checking go-workflow input policy")
         with event_name = "user_prompt_submit" }
     in
     let stopped =
       { running with status = S.Hook_stopped;
                      message = "prompt blocked" }
     in
     S.hook_history_line running = None
     && S.contains
          (Option.get (S.hook_history_line stopped))
          "prompt blocked"
     && not (S.hook_status_indicator_after_terminal stopped));
    ("hook events render consistently",
     List.for_all
       (fun name ->
         let h =
           { (hook S.Hook_completed "done") with
             event_name = name; output = Some "ok" }
         in
         S.hook_enters_history h)
       [ "pre_tool_use"; "post_tool_use"; "user_prompt_submit";
         "session_start" ]);
    ("quiet hook cleanup starts when hook is revealed",
     let quiet =
       { (hook S.Hook_completed "quiet") with output = None }
     in
     S.hook_cleanup_deadline quiet = None
     && S.hook_cleanup_deadline { quiet with revealed = true }
        = Some 1
     && S.hook_parallel_summary [ quiet ] = None);
    ("blocked and failed hooks render feedback and errors",
     S.hook_history_line
       (hook S.Hook_blocked
          "run tests before touching the fixture")
     = Some
         "Blocked by hook\n  \xe2\x94\x94 run tests before touching the fixture"
     && S.hook_history_line
          (hook S.Hook_failed "hook exited with code 7")
        = Some "Hook failed\n  \xe2\x94\x94 hook exited with code 7");
    ("completed hook with output flushes immediately",
     S.hook_flush_immediate
       { (hook S.Hook_completed "done") with
         output = Some "output" }
     && not
          (S.hook_flush_immediate (hook S.Hook_running "run")));
    ("completed hook output precedes assistant message",
     S.hook_order ~hook_index:0 ~assistant_index:1
     && not (S.hook_order ~hook_index:2 ~assistant_index:1));
    ("completed same id hook output survives restart",
     S.hook_restart_history
       "Hook stopped\n  \xe2\x94\x94 continue with more context"
       "overwritten"
     = "Hook stopped\n  \xe2\x94\x94 continue with more context");
    ("running hooks fit around background activity",
     let row =
       S.hook_activity_row (hook S.Hook_running "checking")
         ~background_terminals:1
     in
     row = "1 background terminal running"
     && not (S.contains row "Running hooks")
     && not (S.contains row "checking command policy"));
    ("session end hook has standalone activity row",
     let h =
       { (hook S.Hook_running "cleanup") with
         event_name = "session_end" }
     in
     S.hook_activity_row h ~background_terminals:0
     = "SessionEnd hook running");
    ("overlapping hook live cell tracks parallel quiet hooks",
     let a = hook S.Hook_running "pre" in
     let b = hook S.Hook_running "post" in
     S.hook_parallel_summary [ a; b ] = Some "2 hooks running"
     && S.hook_parallel_summary
          [ { a with status = S.Hook_completed }; b ]
        = Some "post"
     && S.hook_parallel_summary
          [ { a with status = S.Hook_completed };
            { b with status = S.Hook_completed } ]
        = None);
    ("running hook does not displace active exec cell",
     not (S.hook_exec_displaced (hook S.Hook_running "x")));
    ("running hook never adds active transcript lines",
     S.hook_transcript_lines ~exec_lines:3
       (hook S.Hook_running "x")
     = 3);
    ("context only hook before reveal stays out of history",
     let h =
       { (hook S.Hook_completed "ctx") with
         output = Some "secret context"; context_only = true;
         revealed = false }
     in
     not (S.hook_enters_history h)) ]
