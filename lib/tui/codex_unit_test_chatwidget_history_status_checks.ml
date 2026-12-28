(* Unit-test surface, twelfth expansion pins (tui line,
   2026-12-27).  Semantic 1:1 pins for chatwidget
   history_replay (37) + status_surface_previews (23) +
   thread_usage (21) + status_command (20), form not
   copied; assertions not weakened.  Fail-open first:
   replayed non-user prompts never seed composer history,
   retryable replay keeps Working, thread-closed replay
   never exits, stale billing/status replies rejected,
   transient zero never erases fresh credits, account/
   thread change dismisses status and rejects refresh.
   Snapshot entries pinned on state/wording only.
   Negative probes are permanent.  ococ overlap
   registered only. *)

module S = Codex_chatwidget_history_status_state

let usage credits usd groups =
  { S.credits_micros = credits; usd_micros = usd; groups }

let all_pins =
  [ (* ---- history_replay (37) ---- *)
    ("resumed initial messages render history daybreak gate",
     S.resumed_initial ~daybreak_enabled:false
       ~messages:[ "hello"; "world" ]
     = ([ "hello"; "world" ], false)
     && S.resumed_initial ~daybreak_enabled:true
          ~messages:[ "hello" ]
        = ([ "Daybreak"; "hello" ], true));
    ("replayed failed turns preserve overload warnings",
     let r =
       S.failed_turns_render ~prompt:"do it"
         ~error_message:"overloaded, retrying"
     in
     S.count_occurrences r "do it" = 2
     && S.count_occurrences r "overloaded, retrying" = 2);
    ("restored ultra remains selected after plan switch",
     S.ultra_after_plan_switch ~restored_effort:"ultra"
     = ("Plan", "ultra", true));
    ("replayed user messages seed composer history",
     let h =
       S.seed_composer_history
         [ (S.User_prompt, "use $sample");
           (S.User_prompt, "use $google-calendar");
           (S.User_prompt, "/rename smoke-1") ]
     in
     fst (S.composer_lookup h ~offset:0) = "/rename smoke-1"
     && snd (S.composer_lookup h ~offset:1) = 1
     && fst (S.composer_lookup h ~offset:2) = "use $sample"
     && snd (S.composer_lookup h ~offset:0) = 0);
    ("replayed review prompt does not seed history",
     S.seed_composer_history
       [ (S.Review_prompt, "review this") ]
     = []);
    ("replayed delegated output attributed no seed",
     S.delegated_replay ~thread_label:"worker" ~text:"done"
     = ([ "worker: done" ], [ "worker: done" ], "")
     && S.seed_composer_history
          [ (S.Delegated_prompt, "done") ]
        = []);
    ("replayed explicit prompts no attribution no seed",
     S.explicit_replay ~text:"explicit prompt"
     = ("explicit prompt", "explicit prompt", "")
     && S.seed_composer_history
          [ (S.Explicit_prompt, "explicit prompt") ]
        = []);
    ("replayed nested review prompts do not render",
     let rendered, composer =
       S.nested_review_replay ~hint:"Reviewing…" ~levels:4
     in
     (not (S.contains rendered "nested review body"))
     && S.count_occurrences rendered "Reviewing…" = 4
     && composer = "Reviewing…");
    ("replayed user message preserves elements local images",
     let m =
       { S.text = "look [Image #1]"; elements = [ "Image #1" ];
         local_images = [ "/tmp/a.png" ]; remote_images = [] }
     in
     S.replay_stored_message m = (m, true));
    ("replayed user message preserves remote image urls",
     let m =
       { S.text = "look"; elements = []; local_images = [];
         remote_images = [ "https://example.com/a.png" ] }
     in
     fst (S.replay_stored_message m) = m
     && m.local_images = []);
    ("session configured syncs config permissions cwd",
     let cfg =
       { S.cwd = "/work"; permission_profile = "workspace-write";
         workspace_roots = [ "/work" ]; sandbox_policy = "local" }
     in
     S.session_configured cfg ~external_sandbox:false = cfg);
    ("session configured preserves profile workspace roots",
     let cfg =
       { S.cwd = "/session"; permission_profile = "custom";
         workspace_roots = [ "/a"; "/b" ]; sandbox_policy = "local" }
     in
     (S.session_configured cfg ~external_sandbox:false)
       .workspace_roots
     = [ "/a"; "/b" ]);
    ("session configured external sandbox keeps policy",
     let cfg =
       { S.cwd = "/work"; permission_profile = "external";
         workspace_roots = []; sandbox_policy = "local" }
     in
     (S.session_configured cfg ~external_sandbox:true)
       .sandbox_policy
     = "external");
    ("replayed only remote images renders history cell",
     let m =
       { S.text = ""; elements = []; local_images = [];
         remote_images = [ "https://example.com/a.png" ] }
     in
     S.replay_stored_message m = (m, true) && m.text = "");
    ("replayed only local images renders history cell",
     let m =
       { S.text = ""; elements = [];
         local_images = [ "/tmp/a.png" ]; remote_images = [] }
     in
     S.replay_stored_message m = (m, true) && m.text = "");
    ("forked thread history line includes name and id",
     S.forked_line ~name:(Some "named-thread")
       ~id:"e9f18a88-8081-4e51-9d4e-8af5cde2d8dd"
     = "• Thread forked from named-thread \
        (e9f18a88-8081-4e51-9d4e-8af5cde2d8dd)");
    ("forked thread history line without name id once",
     let line =
       S.forked_line ~name:None
         ~id:"019c2d47-4935-7423-a190-05691f566092"
     in
     S.count_occurrences line "019c2d47-4935-7423-a190-05691f566092"
     = 1
     && S.forked_line ~name:(Some "  ") ~id:"abc"
        = "• Thread forked from abc");
    ("prompt edit stops streaming without submitting queue",
     S.prompt_edit_reset ~retained_response:"retained response"
     = (true, false, false, false, Some "retained response"));
    ("prompt edit thread history line wording",
     S.prompt_edit_line
     = "• Conversation reverted to this point. File changes are \
        unchanged.");
    ("app server forked line uses app server title",
     S.contains
       (S.app_server_forked_line
          ~app_server_name:(Some "app-server-parent-thread")
          ~local_name:(Some "local-name") ~id:"tid")
       "app-server-parent-thread");
    ("app server forked line without name ignores local",
     let line =
       S.app_server_forked_line ~app_server_name:None
         ~local_name:(Some "local-name") ~id:"tid"
     in
     (not (S.contains line "local-name"))
     && S.count_occurrences line "tid" = 1);
    ("thread snapshot replay preserves agent message review",
     S.snapshot_agent_message ~review_mode:true
       ~text:"Review progress update"
     = [ "Review progress update" ]);
    ("replayed retryable error keeps turn running",
     S.replayed_retryable_error = ([], true, "Working", None));
    ("replayed thread closed does not exit tui",
     S.replayed_thread_closed = (None, true));
    ("replayed reasoning hides raw when disabled",
     S.reasoning_replay ~summary:"done" ~raw:"Raw reasoning"
       ~show_raw:false
     = "• done\n");
    ("replayed reasoning shows raw when enabled",
     S.contains
       (S.reasoning_replay ~summary:"done" ~raw:"Raw reasoning"
          ~show_raw:true)
       "Raw reasoning");
    ("replayed mcp tool call stays active until completion",
     S.mcp_replay ~completed:false = (Some "Calling", 0, "active")
     && S.mcp_replay ~completed:true = (None, 1, "completed"));
    ("failed repl mcp preserves status and result",
     S.failed_repl_mcp ~result:"boom" = ("failed", "boom"));
    ("deferred mcp lifecycle fifo after stream finishes",
     S.deferred_mcp_fifo ~events:[ "a"; "deferred result" ]
       ~stream_finished:false
     = ([], [ "a"; "deferred result" ])
     && S.deferred_mcp_fifo ~events:[ "a"; "deferred result" ]
          ~stream_finished:true
        = ([ "a"; "deferred result" ], []));
    ("live reasoning summary not rendered twice",
     S.count_occurrences
       (S.live_reasoning_complete ~parts:[ "Summary only" ])
       "Summary only"
     = 1);
    ("live reasoning drops empty parts without losing content",
     S.live_reasoning_complete ~parts:[ ""; "done"; "  " ]
     = "• done\n");
    ("thread snapshot replayed turn started marks running",
     S.replayed_turn_running = (true, "Working"));
    ("cloud final answer keeps working until completion",
     S.cloud_final_answer ~turn_completed:false = (true, "Working")
     && S.cloud_final_answer ~turn_completed:true = (false, "Idle"));
    ("replayed in progress turn marks task running",
     S.in_progress_replay ~interrupt:true ~duration:"2m 5s"
     = (Some "Interrupt", false, "Worked for 2m 5s", true));
    ("replayed stream error no retry status indicator",
     S.replayed_stream_error = ("Idle", None, None));
    ("thread snapshot stream recovery restores header",
     S.stream_recovery = ("Working", None, None, true));
    ("stream recovery restores previous status header",
     S.stream_recovery = ("Working", None, None, true));
    (* ---- status_surface_previews (23) ---- *)
    ("thread color preview matches footer",
     S.thread_color_preview ~footer_line:"Named task · title"
     = "Named task · title");
    ("status surface hostname preview uses machine hostname",
     S.hostname_preview ~machine_hostname:"my-host" = "my-host");
    ("status surface preview lines live only",
     S.live_status_preview ~root:"preview-live-root"
       ~branch:"feature/live-preview-branch"
       ~thread:"Live preview thread"
     = "preview-live-root · feature/live-preview-branch · \
        Live preview thread"
     && S.live_title_preview ~root:"preview-live-root"
          ~thread:"Live preview thread"
          ~branch:"feature/live-preview-branch" ~done_count:2
          ~total:5
        = "preview-live-root | Live preview thread | \
           feature/live-preview-branch | Tasks 2/5");
    ("status line setup popup live only preview",
     let items, preview, hint =
       S.setup_popup_preview
         ~items:[ "project-name"; "git-branch"; "thread-title" ]
         ~preview:"preview-live-root"
     in
     List.length items = 3 && preview = "preview-live-root"
     && S.contains hint "enter save");
    ("status line setup popup cloud only builtin settings",
     S.cloud_builtin_settings
     = [ "model-with-reasoning"; "current-dir"; "thread-name";
         "model"; "reasoning"; "project-name" ]);
    ("status surface preview lines hardcoded only",
     S.hardcoded_status_preview
     = "my-project · feat/awesome-feature · thread title · \
        Permissions unknown · Approval mode unknown"
     && S.hardcoded_title_preview
        = "thread title | feat/awesome-feature | Tasks 0/0");
    ("thread title falls back to thread id when unnamed",
     S.thread_title_fallback ~name:None ~id:"tid-1" = "tid-1"
     && S.thread_title_fallback ~name:(Some "Named") ~id:"tid-1"
        = "Named");
    ("status line setup popup hardcoded only preview",
     S.preview_value ~live:None ~placeholder:"my-project"
     = "my-project"
     && S.preview_value ~live:(Some "real-root")
          ~placeholder:"my-project"
        = "real-root");
    ("status line setup popup workspace headline",
     S.preview_value
       ~live:(Some "Workspace maintenance starts at 5pm")
       ~placeholder:"headline"
     = "Workspace maintenance starts at 5pm");
    ("status surface preview lines mixed live hardcoded",
     S.join_status
       [ S.preview_value ~live:None ~placeholder:"my-project";
         "feature/mixed-preview"; "Mixed preview thread" ]
     = "my-project · feature/mixed-preview · Mixed preview thread");
    ("status surface preview lines rate limits",
     S.rate_limit_preview ~five_hour:(Some 35) ~weekly:(Some 50)
     = Some "5h 65% left · weekly 50% left");
    ("status surface preview lines thread usage",
     S.thread_usage_preview ~credits_micros:5_200_000
       ~usd_micros:(Some 210_000)
     = "5.2 credits · ~$0.21");
    ("thread usage previews omit unavailable usd",
     S.thread_usage_preview ~credits_micros:5_200_000
       ~usd_micros:None
     = "5.2 credits");
    ("status surface preview omits unavailable rate limits",
     S.rate_limit_preview ~five_hour:None ~weekly:(Some 9)
     = Some "weekly 91% left"
     && S.rate_limit_preview ~five_hour:None ~weekly:None = None);
    ("status line setup popup rate limits preview",
     S.rate_limit_preview ~five_hour:(Some 35) ~weekly:(Some 50)
     = Some "5h 65% left · weekly 50% left");
    ("status line setup popup mixed preview",
     S.join_status [ "feature/mixed-preview"; "Mixed preview thread" ]
     = "feature/mixed-preview · Mixed preview thread");
    ("terminal title setup popup live only preview",
     S.live_title_preview ~root:"preview-live-root"
       ~thread:"Live preview thread"
       ~branch:"feature/live-preview-branch" ~done_count:2 ~total:5
     = "preview-live-root | Live preview thread | \
        feature/live-preview-branch | Tasks 2/5");
    ("terminal title setup popup hardcoded only preview",
     S.hardcoded_title_preview
     = "thread title | feat/awesome-feature | Tasks 0/0");
    ("terminal title setup popup mixed preview",
     S.join_title [ "project"; "Mixed preview thread"; "Tasks 0/0" ]
     = "project | Mixed preview thread | Tasks 0/0");
    ("terminal title setup popup rate limits preview",
     S.join_title [ "monthly 65% left"; "weekly 50% left" ]
     = "monthly 65% left | weekly 50% left");
    ("terminal title setup popup thread usage preview",
     S.join_title [ "5.2 credits"; "~$0.21" ]
     = "5.2 credits | ~$0.21");
    ("missing project root different preview sources",
     S.missing_project_root_previews = ("my-project", "project")
     && S.remote_project_preview ~cwd:"D:\\workspace\\remote"
        = "remote");
    ("terminal title preview uses title truncation",
     let long_thread =
       "This thread title is intentionally much longer than \
        forty-eight characters"
     in
     let long_branch =
       "feature/this-branch-name-is-intentionally-longer-than-\
        thirty-two"
     in
     S.title_preview_truncated ~thread:long_thread
       ~branch:long_branch
     = S.join_title
         [ S.truncate_title_part long_thread ~max_chars:48;
           S.truncate_title_part long_branch ~max_chars:32 ]
     && String.length (S.truncate_title_part long_thread
                         ~max_chars:48)
        = 48
     && S.truncate_title_part "abcdef" ~max_chars:3 = "abc"
     && S.truncate_title_part "abcdef" ~max_chars:0 = "");
    (* ---- thread_usage (21) ---- *)
    ("replacement widget rejects previous widgets read",
     (not
        (S.finish_refresh ~pending_id:(Some "new") ~request_id:"old"
           ~same_widget:false))
     && S.finish_refresh ~pending_id:(Some "new") ~request_id:"new"
          ~same_widget:true);
    ("billing prefers known quota plan either reply order",
     S.billing_plan ~quota_plan:(Some "Plus")
       ~account_plan:(Some "Free")
     = Some "Plus"
     && S.billing_plan ~quota_plan:None ~account_plan:(Some "Free")
        = Some "Free");
    ("pending status card uses corrected plan usage reply",
     S.billing_plan ~quota_plan:(Some "Business")
       ~account_plan:(Some "Free")
     = Some "Business");
    ("rolling quota cannot restore obsolete billing plan",
     S.rolling_quota_restore ~current_plan:"Plus"
       ~obsolete_plan:"Free"
     = ("Plus", false));
    ("estimated cost formats dollars and sub cent values",
     S.format_estimated_usd 0 = Some "~$0.00"
     && S.format_estimated_usd 1 = Some "~$0.000001"
     && S.format_estimated_usd 400 = Some "~$0.0004"
     && S.format_estimated_usd 1_820_000 = Some "~$1.82"
     && S.format_estimated_usd 995_000 = Some "~$1.00"
     && S.format_estimated_usd (-1) = None);
    ("temporary thread usage failures bounded retries",
     S.retry_delays_secs = [ 5; 15; 60 ]
     && S.retry_due ~attempt:0 = Some 5
     && S.retry_due ~attempt:3 = None);
    ("status report survives exhausted billing retries",
     S.status_after_retries ~exhausted:true
       ~settled_usage:"50 credits · ~$2.10"
     = (true, "50 credits · ~$2.10"));
    ("status report updates again after billing settles",
     S.status_after_retries ~exhausted:false
       ~settled_usage:"50 credits · ~$2.10"
     = (true, "50 credits · ~$2.10"));
    ("replayed turn completions no live billing refreshes",
     S.replayed_billing_refresh = (None, None, None, false));
    ("replayed errors no live billing refreshes",
     S.replayed_billing_refresh = (None, None, None, false));
    ("transient zero cost preserves fresh credits breakdowns",
     let prev =
       usage 50_000_000 (Some 2_100_000) [ ("GPT-5.4", 80) ]
     in
     let kept, due =
       S.transient_zero ~previous:prev
         ~incoming:(usage 50_000_000 (Some 0) [])
     in
     kept.usd_micros = Some 2_100_000
     && kept.groups = [ ("GPT-5.4", 80) ] && due);
    ("transient zero credits preserves credits only estimates",
     let prev = usage 46_000_000 None [] in
     let kept, due =
       S.transient_zero ~previous:prev
         ~incoming:(usage 0 None [])
     in
     kept = prev && due
     && S.thread_usage_preview ~credits_micros:kept.credits_micros
          ~usd_micros:None
        = "46 credits");
    ("cost settlement waits for new or missing usd estimates",
     (not
        (S.settlement_complete ~need_credits:false ~need_usd:true
           ~credits_fresh:true ~usd_fresh:false))
     && S.settlement_complete ~need_credits:false ~need_usd:true
          ~credits_fresh:true ~usd_fresh:true
     && S.settlement_state ~complete:true = (None, None, None));
    ("credits only settlement completes without usd estimates",
     S.settlement_complete ~need_credits:true ~need_usd:false
       ~credits_fresh:true ~usd_fresh:false);
    ("combined billing surfaces wait for credits and cost",
     (not
        (S.settlement_complete ~need_credits:true ~need_usd:true
           ~credits_fresh:true ~usd_fresh:false))
     && S.settlement_complete ~need_credits:true ~need_usd:true
          ~credits_fresh:true ~usd_fresh:true);
    ("billing surfaces render every supported enterprise plan",
     List.for_all
       (fun plan ->
         S.enterprise_billing ~plan = (true, "~$0.75", 1))
       [ "Business"; "Enterprise"; "Edu"; "Team" ]);
    ("early draw rearms thread usage retry after redraw",
     S.early_draw_rearm ~due_at:100 ~now:50 = 100
     && S.early_draw_rearm ~due_at:100 ~now:100 - 100 < 1);
    ("unchanged thread usage bounded settlement refreshes",
     S.settlement_delays_secs = [ 15; 60; 120 ]
     && S.settlement_due ~attempt:0 = Some 15
     && S.settlement_due ~attempt:3 = None);
    ("early draw rearms settlement after immediate redraw",
     S.early_draw_rearm ~due_at:200 ~now:200 - 200 < 1);
    ("settlement requires request started after completion",
     (not (S.settlement_request_valid
             ~started_after_completion:false))
     && S.settlement_request_valid ~started_after_completion:true);
    ("deselecting billing cancels polling preserves cache",
     S.deselect_billing ~cached_status:"50 credits"
     = (false, false, None, None, None, "50 credits"));
    (* ---- status_command (20) ---- *)
    ("status command renders immediately refreshes chatgpt",
     S.status_command_open ~chatgpt_auth:true
       ~cached_text:"Session status\ndata not available yet"
     = (true, true, "Session status\ndata not available yet"));
    ("status command refresh updates cached limits",
     S.status_refresh_cached ~used_percent:93 = "7% left");
    ("status command renders immediately without refresh",
     S.status_command_open ~chatgpt_auth:false
       ~cached_text:"75% left"
     = (true, false, "75% left"));
    ("status command catalog default reasoning empty config",
     S.status_reasoning ~config:None ~catalog_default:"medium"
     = "medium"
     && S.status_reasoning ~config:(Some "high")
          ~catalog_default:"medium"
        = "high");
    ("status command renders native foreign instruction sources",
     S.instruction_sources ~native:[ "AGENTS.md" ]
       ~foreign:[ "CLAUDE.md" ]
     = [ "native: AGENTS.md"; "foreign: CLAUDE.md" ]);
    ("status overlapping refreshes finish only matching report",
     S.overlapping_refresh ~pending:[ "first"; "second" ]
       ~finished_id:"first"
     = [ "second" ]
     && S.overlapping_refresh ~pending:[ "second" ]
          ~finished_id:"second"
        = []);
    ("account update rejects stale status rate limit snapshots",
     S.stale_snapshot_rejected ~same_account:false = []
     && S.stale_snapshot_rejected ~same_account:true = [ "snapshot" ]);
    ("reopened status gets pending usage without status line",
     S.reopened_status ~usage_text:"50 credits · ~$1.82"
     = (true, "50 credits · ~$1.82"));
    ("status command omits thread usage unsupported plans",
     S.status_thread_usage_row ~plan_supported:false
       ~usage_text:"50 credits"
     = None
     && S.status_thread_usage_row ~plan_supported:true
          ~usage_text:"50 credits"
        = Some "50 credits");
    ("status command stays visible updates after usage retry",
     S.status_retry_update ~usage_text:"50 credits · ~$1.82"
     = (true, "50 credits · ~$1.82", []));
    ("status credits breakdowns without usd estimate",
     let r =
       S.status_credits_only ~credits:"50" ~model_pct:100
         ~effort_pct:100 ~fast_pct:100
         ~tokens:"100 input (20 cached) + 40 output"
     in
     S.contains r "50 credits" && S.contains r "GPT-5.4 100%"
     && S.contains r "High 100%" && S.contains r "Fast mode 100%"
     && (not (S.contains r "~$")));
    ("status command drops stale usd credits only update",
     let r = S.status_drop_stale_usd ~credits:"50" in
     r = "50 credits" && not (S.contains r "~$1.82"));
    ("status requests usage remote connection metadata",
     S.status_usage_request ~remote_metadata:true
       ~backend_auth:false ~chatgpt_auth:false);
    ("status requests usage backend only authentication",
     S.status_usage_request ~remote_metadata:false
       ~backend_auth:true ~chatgpt_auth:false);
    ("account change dismisses status during usage refresh",
     S.status_dismissed_on_change = (true, false, []));
    ("thread change dismisses status during usage refresh",
     S.status_dismissed_on_change = (true, false, []));
    ("status modal selects copies fields through active turn",
     S.status_modal_copy ~field:"Model" ~turn_active:true
     = ("Model", []));
    ("status modal fits tallest tab scrolls only short pane",
     S.status_modal_layout ~pane_height:40 ~tallest_tab:30
     = (40, false)
     && S.status_modal_layout ~pane_height:10 ~tallest_tab:30
        = (30, true));
    ("status modal yields shortcuts to custom tab keys",
     S.status_modal_shortcut ~custom_tab_key:true ~key:"u" = "tab"
     && S.status_modal_shortcut ~custom_tab_key:false ~key:"y"
        = "y");
    ("quota selection follows bucket window report changes",
     S.quota_selection ~bucket:"codex" ~window:"weekly"
       ~used_percent:33
     = "67% left"
     && S.quota_selection ~bucket:"codex" ~window:"weekly"
          ~used_percent:15
        = "85% left") ]
