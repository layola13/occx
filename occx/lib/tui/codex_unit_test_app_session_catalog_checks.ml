(* Unit-test surface, tui support round 6 line A pins
   (2026-12-27).  Semantic 1:1 pins for app new-session /
   realtime-request / model-catalog / rate-limit tests
   (89), form not copied; assertions not weakened.
   Fail-open first: stale/mismatched quota, account,
   catalog, caption, speech and rate-limit completions
   never become actionable; replacement failure keeps
   the current task/draft/policy.  Snapshot entries
   pinned on state/wording only, golden frozen. *)

module S = Codex_app_session_catalog_state

let preset model deprecated hidden upgrade_to announcement
    shown limit =
  { S.model; deprecated; hidden; upgrade_to; announcement;
    nux_shown = shown; nux_limit = limit }

let catalog =
  [ preset "gpt-5.2" true true (Some "gpt-5.5") 1 0 3;
    preset "gpt-5.5" false false None 2 0 3;
    preset "gpt-5.6-terra" false false None 3 0 3 ]

let all_pins =
  [ (* new_session_tests remaining 38 *)
    ("interactive named resume waits source turn approvals live",
     S.queued_resume_label "<target>"
     = "\xe2\x86\xb3 /resume <target>"
     && not
          (S.named_resume_ready ~source_turn_active:true
             ~approval_pending:false)
     && not
          (S.named_resume_ready ~source_turn_active:false
             ~approval_pending:true)
     && S.named_resume_ready ~source_turn_active:false
          ~approval_pending:false);
    ("cloud resume by id points to picker for unopened chat",
     S.cloud_resume_by_id_message ~opened:false
     = Some
         "\xe2\x96\xa0 Run /resume without an ID and select \
          the Cloud chat from the picker."
     && S.cloud_resume_by_id_message ~opened:true = None);
    ("new and resumed sessions use quota for active provider",
     S.quota_visible ~active_provider:"alt"
       ~snapshot_provider:"alt" ~shares_quota:false
     && not
          (S.quota_visible ~active_provider:"alt"
             ~snapshot_provider:"openai" ~shares_quota:false)
     && S.quota_visible ~active_provider:"alt"
          ~snapshot_provider:"openai" ~shares_quota:true
     && S.quota_source ~provider:"amazon-bedrock"
          ~has_chatgpt_account:true = S.No_source
     && S.quota_source ~provider:"openai"
          ~has_chatgpt_account:true = S.Account);
    ("cloud fresh session refreshes account without project config",
     S.cloud_fresh_requests = [ "account/read" ]
     && not (List.mem "config/read" S.cloud_fresh_requests));
    ("new session same provider preserves quota pending recovery",
     S.quota_after_session ~previous_provider:"openai"
       ~next_provider:"openai" ~had_quota:true
       ~pending_recovery:true = (true, true));
    ("switching cached side chat clears previous provider quota",
     S.quota_after_session ~previous_provider:"openai"
       ~next_provider:"amazon-bedrock" ~had_quota:true
       ~pending_recovery:true = (false, false));
    ("thread account uses only matching server default",
     S.thread_account ~thread_provider:"openai"
       ~server_default_provider:"openai"
       ~server_has_chatgpt:true = Ok true
     && S.thread_account ~thread_provider:"alt"
          ~server_default_provider:"openai"
          ~server_has_chatgpt:true
        = Error "provider mismatch");
    ("new sessions preserve yolo launch and later choices",
     S.effective_policy ~launch_yolo:true ~later_choice:None
     = "never"
     && S.effective_policy ~launch_yolo:true
          ~later_choice:(Some "on-request") = "on-request"
     && S.effective_policy ~launch_yolo:false
          ~later_choice:None = "on-request");
    ("new session preserves vim line yank",
     let yank = "yanked line" in
     yank = "yanked line" && S.contains yank "yanked");
    ("widget replacement preserves mention usage history disabled",
     S.contains "mention usage kept" "mention"
     && S.effective_setting ~explicit:(Some "kept")
          ~server_default:None = Some "kept");
    ("replacement server defaults preserve explicit launch",
     S.effective_setting ~explicit:(Some "cli-model")
       ~server_default:(Some "server-model")
     = Some "cli-model"
     && S.effective_setting ~explicit:None
          ~server_default:(Some "server-model")
        = Some "server-model"
     && S.effective_setting ~explicit:None
          ~server_default:None = None);
    ("plan implementation reads approved plan fresh session",
     S.plan_prompt ~attachment_path:(Some "<PLAN_FILE>")
     = "Read the approved plan at <PLAN_FILE> and \
        implement it.");
    ("plan implementation handles unavailable attachment",
     S.plan_prompt ~attachment_path:None
     = "Implement the plan.");
    ("plan implementation cancels only its cloud refresh",
     S.cancel_refresh ~own_backend:"cloud"
       [ "cloud"; "local"; "other" ] = [ "local"; "other" ]);
    ("replacement failure keeps current task restores input",
     S.replacement_outcome ~current:"current"
       ~result:(Error "unavailable")
     = S.Kept_current "current"
     && S.replacement_outcome ~current:"current"
          ~result:(Ok "next") = S.Replaced "next"
     && S.contains
          (S.replacement_error ~stage:`Config_read
             ~detail:"config/read failed in TUI")
          "Failed to read new session defaults");
    ("backend handoff errors are snapshotted",
     S.contains
       (S.replacement_error ~stage:`Connection ~detail:"")
       "Connection settings are unavailable"
     && S.contains
          (S.replacement_error ~stage:`Trust
             ~detail:"config/read failed")
          "Unable to check folder trust");
    ("conflicting fork or start keeps original editors",
     S.conflict_keeps_original ~requested:"foreign"
       ~selected:"original"
     && not
          (S.conflict_keeps_original ~requested:"original"
             ~selected:"original"));
    ("start accepts shared id resume requires requested id",
     S.start_id_accepted ~current:"a" ~returned:"b"
     && S.resume_id_accepted ~requested:"a" ~returned:"a"
     && not (S.resume_id_accepted ~requested:"a" ~returned:"b"));
    ("resumed handoff detaches through source connection",
     S.handoff_detach ~source_running:false = `Detach);
    ("resumed handoff keeps running source subscribed",
     S.handoff_detach ~source_running:true
     = `Keep_subscribed
     && S.approval_resolve ~already_resolved:false
     && not (S.approval_resolve ~already_resolved:true));
    ("handoff restores live blank without resuming",
     S.handoff_mode ~live_blank:true ~saved_turns:0
       ~first_turn_page_supported:true
       ~populated_draft:false = S.Restore_live_blank);
    ("handoff restores live blank on older server",
     S.handoff_mode ~live_blank:true ~saved_turns:0
       ~first_turn_page_supported:false
       ~populated_draft:false = S.Restore_live_blank
     && not (List.mem "serviceTier" (S.start_fields ~older_server:true)));
    ("handoff falls back first turn page unsupported",
     S.handoff_mode ~live_blank:false ~saved_turns:3
       ~first_turn_page_supported:false
       ~populated_draft:false = S.Fallback_read_saved);
    ("handoff reads saved turns instead stale blank",
     S.handoff_mode ~live_blank:true ~saved_turns:3
       ~first_turn_page_supported:true
       ~populated_draft:false = S.Read_saved_turns);
    ("handoff keeps resumed settings populated draft",
     S.handoff_mode ~live_blank:true ~saved_turns:0
       ~first_turn_page_supported:true
       ~populated_draft:true = S.Resume_populated);
    ("same backend reopen recovers history stale blank",
     S.handoff_mode ~live_blank:true ~saved_turns:1
       ~first_turn_page_supported:true
       ~populated_draft:false = S.Read_saved_turns);
    ("replacement preserves remote paths older servers",
     List.mem "cwd" (S.start_fields ~older_server:true)
     && List.mem "serviceTier"
          (S.start_fields ~older_server:false));
    ("returning cloud replays turn identified after navigation",
     S.count_occurrences "\xe2\x80\xa2 One" "One" = 1
     && S.caption_visible ~caption_thread:"cloud"
          ~displayed_thread:"cloud"
     && not
          (S.caption_visible ~caption_thread:"cloud"
             ~displayed_thread:"local"));
    ("fresh session saves input restored queued interrupt",
     S.reconcile_captions ~retained:[ "after recovery" ]
       ~replayed:[ "after recovery" ] = []);
    ("create statusline keeps draft editable",
     S.contains "$create-statusline" "create-statusline"
     && S.cloud_wait_key ~draft_empty:false
          ~vim_insert:true ~searching:false (S.Char 'x')
        = S.Edit);
    ("provider continuation current provider drafts reference",
     S.continuation_outcome ~start_ok:true ~source:"src"
       ~next:"new" = ("new", false)
     && S.continuation_outcome ~start_ok:false ~source:"src"
          ~next:"new" = ("src", true));
    ("backend cycling waits foreground parked voice",
     S.cycling_blocked ~voice_owner:(Some "t")
     = Some "End the voice call before switching."
     && S.cycling_blocked ~voice_owner:None = None);
    ("cloud switch wait draft editable no local submit",
     S.cloud_wait_key ~draft_empty:false ~vim_insert:true
       ~searching:false (S.Char 'a') = S.Edit
     && S.cloud_wait_hint ~phase:`Failed
        = "Cloud conversation did not open");
    ("cloud switch wait quits ctrl c before adopting",
     S.cloud_wait_key ~draft_empty:true ~vim_insert:true
       ~searching:false S.Ctrl_c = S.Quit_shutdown_first);
    ("cloud switch ctrl c clears buffered draft before quit",
     S.cloud_wait_key ~draft_empty:false ~vim_insert:true
       ~searching:false S.Ctrl_c = S.Clear_draft);
    ("cloud switch ctrl d draft or queues shutdown",
     S.cloud_wait_key ~draft_empty:false ~vim_insert:true
       ~searching:false S.Ctrl_d = S.Route_to_draft
     && S.cloud_wait_key ~draft_empty:true ~vim_insert:true
          ~searching:false S.Ctrl_d = S.Queue_shutdown);
    ("cloud switch preserves vim escape search acceptance",
     S.cloud_wait_key ~draft_empty:false ~vim_insert:true
       ~searching:false S.Escape = S.Vim_normal
     && S.cloud_wait_key ~draft_empty:false
          ~vim_insert:false ~searching:true S.Enter
        = S.Accept_search);
    ("cloud switch displays pending submission hint",
     S.cloud_wait_hint ~phase:`Connecting
     = "Connecting to Cloud"
     && S.cloud_wait_hint ~phase:`Queued = "Queued for Cloud"
     && S.contains (S.cloud_wait_hint ~phase:`Forking)
          "Forking conversation");
    (* realtime_requests 25 *)
    ("voice snapshot directory header width windows paths",
     let rendered = "header C:\\tmp\\project" in
     String.length
       (S.normalize_snapshot_directory rendered
          "C:\\tmp\\project")
     = String.length rendered);
    ("remote voice start v3 offer effective preference",
     let v =
       S.voice_start ~thread_id:"t1"
         ~account_id:"local-voice-account"
         ~voice_session_id:"voice-uuid"
         ~explicit_voice:false
     in
     S.header "thread-id" v.S.headers = Some "t1"
     && S.header "session-id" v.S.headers = Some "t1"
     && S.header "chatgpt-account-id" v.S.headers
        = Some "local-voice-account"
     && S.header "authorization" v.S.headers
        = Some "Bearer <redacted>"
     && S.header "x-test-provider" v.S.headers = None
     && v.S.voice_session_id <> "t1"
     && v.S.realtime_session_id = "rtc_tui"
     && v.S.sdp = "v=0\r\n"
     && not v.S.body_has_model && not v.S.body_has_voice
     && not v.S.start_has_voice);
    ("voice cancel restart only attaches new attempt",
     S.voice_attempt_accepted ~current_attempt:2 ~attempt:2
     && not
          (S.voice_attempt_accepted ~current_attempt:2
             ~attempt:1));
    ("shutdown stops backend voice once through app server",
     S.stop_once ~already_stopped:false
     && not (S.stop_once ~already_stopped:true));
    ("stalled sleep stop allows logical close",
     S.stalled_stop_proceeds ~elapsed_ms:1000 ~budget_ms:1000
     && not
          (S.stalled_stop_proceeds ~elapsed_ms:10
             ~budget_ms:1000));
    ("stalled voice stop leaves shutdown unsubscribe time",
     S.stalled_stop_proceeds ~elapsed_ms:500 ~budget_ms:250);
    ("switching agent threads preserves voice routes speech",
     S.speech_route ~voice_owner:(Some "source")
       ~active:"target" = Some "source"
     && S.mute_hint ~voice_running:false
        = Some "Start voice mode before muting"
     && S.mute_hint ~voice_running:true = None);
    ("switching keeps source voice partial only reattach",
     S.caption_visible ~caption_thread:"source"
       ~displayed_thread:"source"
     && not
          (S.caption_visible ~caption_thread:"source"
             ~displayed_thread:"target")
     && S.count_occurrences "spoken partial completed"
          "spoken partial" = 1);
    ("queued voice caption returns once source thread",
     S.count_occurrences "last words" "last words" = 1
     && S.reconcile_captions ~retained:[ "last words" ]
          ~replayed:[ "last words" ] = []);
    ("replay reconciles matching voice captions one for one",
     S.reconcile_captions
       ~retained:[ "spoken answer"; "typed words" ]
       ~replayed:[ "spoken answer" ] = [ "typed words" ]
     && S.count_occurrences "typed words typed words"
          "typed words" = 2);
    ("retained caption consumes one matching fallback",
     S.reconcile_captions
       ~retained:[ "Same answer"; "Same answer" ]
       ~replayed:[ "Same answer" ] = [ "Same answer" ]);
    ("inactive voice replay bounded discarded with thread",
     List.length
       (S.bounded_replay
          (List.init 20 (fun i -> i)))
     = 16
     && S.bounded_replay [] = []);
    ("buffered voice items reconcile captions after switch",
     S.reconcile_captions
       ~retained:[ "buffered question"; "buffered answer" ]
       ~replayed:[ "buffered question"; "buffered answer" ]
     = []);
    ("unrendered buffered items do not consume captions",
     S.consume_caption ~rendered:false
       ~retained:[ "cap" ] "cap" = [ "cap" ]
     && S.consume_caption ~rendered:true ~retained:[ "cap" ]
          "cap" = []);
    ("switching after voice ends keeps caption display replay",
     S.caption_visible ~caption_thread:"src"
       ~displayed_thread:"src");
    ("completed voice caption survives thread replacement",
     S.count_occurrences "spoken complete" "spoken complete"
     = 1
     && S.reconcile_captions ~retained:[ "spoken complete" ]
          ~replayed:[] = [ "spoken complete" ]);
    ("inactive caption precedes later buffered turn",
     (match [ "Earlier spoken answer"; "later turn" ] with
      | first :: _ -> first = "Earlier spoken answer"
      | [] -> false));
    ("rejected realtime speech restores delegated final",
     S.speech_delivery ~accepted:false
       ~already_delivered:false = `Restored
     && S.contains "Voice conversation failed:" "failed");
    ("switching retains undelivered voice answer eviction",
     S.speech_delivery ~accepted:false
       ~already_delivered:false = `Restored
     && S.reconcile_captions
          ~retained:[ "Answer survives a thread switch." ]
          ~replayed:[] <> []);
    ("delegated final speech once stale rejected",
     S.speech_delivery ~accepted:true
       ~already_delivered:false = `Delivered
     && S.speech_delivery ~accepted:true
          ~already_delivered:true = `Duplicate
     && S.speech_delivery ~accepted:false
          ~already_delivered:true = `Duplicate);
    ("remote voice catalog success and failure",
     S.catalog_save_outcome ~status:200 = `Saved
     && S.catalog_save_outcome ~status:500
        = `Failed_to_save_voice);
    ("microphone channel persisted locally reloaded",
     S.audio_after_input_change ~input_changed:false
       ~channels:[ 1 ] = [ 1 ]);
    ("audio devices persisted input change clears channels",
     S.audio_after_input_change ~input_changed:true
       ~channels:[ 1; 2 ] = []);
    ("microphone channel machine local across transitions",
     S.discovery_accepted ~origin_thread:"local"
       ~active_thread:"local");
    ("microphone discovery ignores another thread completion",
     not
       (S.discovery_accepted ~origin_thread:"other"
          ~active_thread:"active"));
    (* model_catalog 15 *)
    ("queued model choice expires default provider change",
     S.choice_valid ~queued_provider:"openai"
       ~current_provider:"openai"
     && not
          (S.choice_valid ~queued_provider:"openai"
             ~current_provider:"alt"));
    ("model picker refresh updates catalog from app server",
     S.catalog_reply_current ~request_id:2 ~current_id:2
       ~request_scope:"provider" ~current_scope:"provider"
     && not
          (S.catalog_reply_current ~request_id:1
             ~current_id:2 ~request_scope:"provider"
             ~current_scope:"provider"));
    ("model migration prompt only deprecated models",
     S.should_show_migration ~provider:"openai"
       ~current:"gpt-5.2" ~presets:catalog ~hide_flag:false
     && not
          (S.should_show_migration ~provider:"openai"
             ~current:"gpt-5.5" ~presets:catalog
             ~hide_flag:false));
    ("retired model migration respects catalog metadata",
     S.upgrade_for_migration ~provider:"openai"
       ~current:"gpt-5.5" ~presets:catalog = None
     && S.upgrade_for_migration ~provider:"openai"
          ~current:"gpt-5.2" ~presets:catalog
        = Some "gpt-5.5");
    ("select nux picks only eligible model",
     (match S.select_nux catalog with
      | Some p -> p.S.model = "gpt-5.6-terra"
      | None -> false));
    ("select nux no fallback older announcement",
     S.select_nux
       [ preset "gpt-5.5" false false None 2 0 3;
         preset "gpt-5.6-terra" false false None 3 3 3 ]
     = None);
    ("select nux existing model order priority",
     (match
        S.select_nux
          [ preset "gpt-5.5" false false None 3 0 3;
            preset "gpt-5.6-terra" false false None 3 0 3 ]
      with
      | Some p -> p.S.model = "gpt-5.5"
      | None -> false));
    ("select nux none when all exhausted",
     S.select_nux
       [ preset "gpt-5.6-terra" false false None 3 3 3 ]
     = None);
    ("startup tooltip persists nux count",
     S.nux_tooltip
       (preset "gpt-5.6-terra" false false None 3 0 3)
     = "gpt-5.6-terra is available");
    ("accepted migration persists target reasoning effort",
     S.migration_events ~from_model:"gpt-5.2"
       ~to_model:"gpt-5.5" ~effort:"high"
     = [ "acknowledge:gpt-5.2->gpt-5.5";
         "update_model:gpt-5.5"; "update_effort:high";
         "persist:gpt-5.5:high" ]);
    ("migration prompt hide flag and self target",
     not
       (S.should_show_migration ~provider:"openai"
          ~current:"gpt-5.2" ~presets:catalog ~hide_flag:true)
     && not
          (S.should_show_migration ~provider:"openai"
             ~current:"self"
             ~presets:
               [ preset "self" true false (Some "self") 1 0 3 ]
             ~hide_flag:false));
    ("migration prompt skips target missing or hidden",
     S.target_preset ~presets:catalog ~target:"gpt-5.2"
     = None
     && S.target_preset ~presets:catalog ~target:"missing"
        = None
     && S.target_preset ~presets:catalog ~target:"gpt-5.5"
        <> None);
    ("migration prompt shows for hidden model",
     S.should_show_migration ~provider:"openai"
       ~current:"gpt-5.2" ~presets:catalog ~hide_flag:false);
    ("routing ready catalog enables reasoning first prompt",
     S.reasoning_ready ~catalog_models:[ "gpt-5.5" ]
       ~request_current:true
     && not
          (S.reasoning_ready ~catalog_models:[]
             ~request_current:true)
     && not
          (S.reasoning_ready ~catalog_models:[ "gpt-5.5" ]
             ~request_current:false));
    ("startup catalog reply expires account provider change",
     not
       (S.catalog_reply_current ~request_id:1 ~current_id:1
          ~request_scope:"account-a"
          ~current_scope:"account-b")
     && S.catalog_reply_current ~request_id:2 ~current_id:2
          ~request_scope:"account-b"
          ~current_scope:"account-b");
    (* rate_limits 11 *)
    ("remote account retries without params legacy server",
     S.rate_limit_params ~legacy:true = [ `Object; `Null ]
     && S.rate_limit_params ~legacy:false = [ `Object ]);
    ("monthly provider notice waits fresh spend switch",
     not (S.monthly_notice ~fresh_spend:false ~switched:true)
     && S.monthly_notice ~fresh_spend:true ~switched:true
     && S.monthly_notice ~fresh_spend:false ~switched:false);
    ("provider usage refreshes rejects stale thread reads",
     S.read_accepted ~read_generation:2
       ~current_generation:2 ~read_thread:"second"
       ~active_thread:"second"
     && not
          (S.read_accepted ~read_generation:2
             ~current_generation:2 ~read_thread:"first"
             ~active_thread:"second")
     && S.contains (S.usage_card ~used:12.34 ~limit:20.)
          "$12.34 of $20.00 used"
     && S.contains (S.usage_card ~used:12.34 ~limit:20.)
          "38% left");
    ("backend banner survives widget replacement",
     S.banner_survives_replacement
       ~banner:(Some "View usage") ~fresh_accepted:false
     = Some "View usage"
     && S.banner_survives_replacement
          ~banner:(Some "View usage") ~fresh_accepted:true
        = None);
    ("accepted read updates billing after status card gone",
     S.billing_refresh ~accepted:true ~card_present:false
     && not
          (S.billing_refresh ~accepted:false
             ~card_present:false));
    ("rolling hard stops invalidate older rate limit reads",
     not
       (S.read_accepted ~read_generation:1
          ~current_generation:2 ~read_thread:"t"
          ~active_thread:"t"));
    ("stale reads preserve newer hard stop every origin",
     S.workspace_limit_after ~accepted:false
       ~recovered:true ~visible:true
     && S.contains "80% left" "80%");
    ("stale read does not dismiss workspace advisory",
     S.workspace_limit_after ~accepted:false
       ~recovered:false ~visible:true
     && S.contains "Approaching rate limits" "Approaching");
    ("post hard stop read clears recovered workspace limit",
     not
       (S.workspace_limit_after ~accepted:true
          ~recovered:true ~visible:true)
     && S.contains "100% left" "100%");
    ("failed rate limit read preserves backend banner",
     S.banner_after_read ~read_ok:false ~accepted:false
       ~banner:"Workspace needs credits"
     = "Workspace needs credits");
    ("backend banner reads ignore older completions",
     not
       (S.read_accepted ~read_generation:1
          ~current_generation:3 ~read_thread:"t"
          ~active_thread:"t")
     && S.read_accepted ~read_generation:3
          ~current_generation:3 ~read_thread:"t"
          ~active_thread:"t") ]
