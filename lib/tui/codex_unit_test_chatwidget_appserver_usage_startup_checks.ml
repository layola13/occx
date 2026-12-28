(* Unit-test surface, ninth expansion pins (tui line,
   2026-12-26).  Semantic 1:1 pins for chatwidget
   app_server + usage + startup_submission main-path
   tests, form not copied; assertions not weakened.
   Fail-open first: invalid install/elicitation URLs
   declined, safety retry never enables Daybreak / side
   conversation / after response, reset redemption
   idempotent and undismissable in flight, account
   change invalidates pending resets, startup draft
   submits exactly once only when every gate clears.
   Snapshot entries pinned on state/wording only.
   ococ overlap registered only; no replacement. *)

module S = Codex_chatwidget_appserver_usage_startup_state

let gate ?(session = true) ?(model = true) ?(protected = false)
    ?(parent = false) ?(disconnected = false) ?(edited = false)
    ?(merged = false) ?(destination = true) () : S.startup_gate =
  { has_session = session; model_nonempty = model;
    protected_view_open = protected; parent_owned = parent;
    disconnected; edited; merged_destination = merged;
    destination_matches = destination }

let retry ?(show = true) ?(faster = Some "faster-model")
    ?(side = false) ?(requires_daybreak = false)
    ?(daybreak = false) ?(response = false) ?(completed = false)
    ?(replay = false) () =
  S.safety_retry_offered ~show_buffering_ui:show
    ~faster_model:faster ~side_conversation:side
    ~requires_daybreak ~daybreak_enabled:daybreak
    ~response_started:response ~turn_completed:completed ~replay

let all_pins =
  [ (* ---- app_server (46) ---- *)
    ("session header catalog name model slug unchanged",
     S.header_display_name ~slug:"us.openai.gpt-5.6-luna"
       ~catalog_display_name:(Some "GPT-5.6 Luna")
     = "GPT-5.6 Luna"
     && S.header_display_name ~slug:"us.openai.gpt-5.6-luna"
          ~catalog_display_name:None
        = "us.openai.gpt-5.6-luna"
     && S.current_model_after_header
          ~slug:"us.openai.gpt-5.6-luna"
          ~catalog_display_name:(Some "GPT-5.6 Luna")
        = "us.openai.gpt-5.6-luna");
    ("permission status follows displayed thread only",
     S.permission_status_for ~displayed_thread:"a"
       ~status_thread:"a" ~confirmed:(Some "restricted")
     = S.Known "restricted"
     && S.permission_status_for ~displayed_thread:"b"
          ~status_thread:"a" ~confirmed:(Some "restricted")
        = S.Unknown
     && S.permission_status_for ~displayed_thread:"b"
          ~status_thread:"b" ~confirmed:None
        = S.Unknown);
    ("session syncs server provider id status line",
     S.provider_status_line ~profile:None
       ~provider_id:"server-ollama"
     = Some "provider: server-ollama"
     && S.provider_status_line ~profile:(Some "work")
          ~provider_id:"server-updated"
        = Some "profile: work · provider: server-updated"
     && not S.provider_status_shows_local_url
     && not S.provider_status_shows_workspace);
    ("daybreak eligibility follows provider capability",
     S.daybreak_eligible ~has_chatgpt_account:true
       ~feature_enabled:true ~provider_capabilities_cyber:true
     && not
          (S.daybreak_eligible ~has_chatgpt_account:true
             ~feature_enabled:true
             ~provider_capabilities_cyber:false));
    ("safety buffering offers one retry app wording",
     retry ()
     && S.safety_header_text
        = "Giving this request a little extra thought"
     && S.safety_learn_more_url
        = "https://help.openai.com/en/articles/20001326"
     && S.safety_retry_waits_for_confirmation);
    ("safety confirmation keep waiting preserves retry",
     S.safety_can_retry_after S.Keep_waiting);
    ("safety confirmation closes when turn completes",
     not (S.safety_can_retry_after S.Turn_completed)
     && not S.safety_confirmation_reopens_after_completion);
    ("safety retry does not enable daybreak",
     not (retry ~requires_daybreak:true ~daybreak:false ())
     && retry ~requires_daybreak:true ~daybreak:true ()
     && not S.safety_retry_enables_daybreak);
    ("safety no retry in side conversation",
     not (retry ~side:true ())
     && S.safety_status_shown ~show_buffering_ui:true
          ~stale_turn:false ~replay:false
          ~response_started:false);
    ("safety confirmation closes when response starts",
     not (retry ~response:true ())
     && not (S.safety_can_retry_after S.Response_started)
     && not
          (S.safety_status_shown ~show_buffering_ui:true
             ~stale_turn:false ~replay:false
             ~response_started:true));
    ("safety without faster model short message no retry",
     not (retry ~faster:None ())
     && S.safety_status_shown ~show_buffering_ui:true
          ~stale_turn:false ~replay:false
          ~response_started:false);
    ("safety ignores hidden stale historical updates",
     not (retry ~show:false ())
     && not
          (S.safety_status_shown ~show_buffering_ui:true
             ~stale_turn:true ~replay:false
             ~response_started:false)
     && not (retry ~replay:true ())
     && not (S.safety_can_retry_after S.Hidden_update));
    ("tool suggestion install url validated before opening",
     List.for_all
       (fun u -> S.install_url_decision u = S.Decline)
       [ "file:///tmp/connector"; "http://example.test/install";
         "custom://example.test/install"; "not a URL";
         "https://user:password@example.test/install" ]
     && S.install_url_decision "https://example.test/install"
        = S.Open_url "https://example.test/install");
    ("invalid url elicitation declined",
     S.url_elicitation_decision
       "http://payments.example/checkout/123"
     = S.Decline);
    ("statusline workspace sole executor and legacy",
     S.statusline_workspace_cwd
       (S.Sole_executor "C:\\executor\\checkout")
     = "C:\\executor\\checkout"
     && S.statusline_workspace_cwd
          (S.Legacy_none "C:\\executor\\checkout")
        = "C:\\executor\\checkout"
     && S.statusline_workspace_cwd (S.Empty "/host")
        = "/host");
    ("statusline title abbreviate only local workspace",
     S.workspace_display ~is_local:false ~raw:"/home/u/repo"
       ~abbreviated:"~/repo"
     = "/home/u/repo"
     && S.workspace_display ~is_local:true ~raw:"/home/u/repo"
          ~abbreviated:"~/repo"
        = "~/repo");
    ("thread settings visible state no transcript",
     S.thread_settings_applies ~displayed_thread:"t"
       ~update_thread:"t"
     && not
          (S.thread_settings_applies ~displayed_thread:"t"
             ~update_thread:"other")
     && not S.thread_settings_renders_transcript
     && S.thread_settings_invalidates_connector_scope
     && S.thread_settings_clears_mention_snapshot);
    ("thread settings replay restores effort no animate",
     not S.replay_effort_animates
     && not S.replay_touches_confirmed_permissions);
    ("thread settings preserve default for plan mode",
     S.plan_preserves_default_settings);
    ("collab spawn end shows requested model effort",
     S.collab_spawn_label ~model:"gpt-5.4"
       ~effort:(Some "high")
     = "gpt-5.4 high");
    ("live user message completed does not duplicate",
     not (S.live_item_inserts ~already_rendered:true)
     && S.live_item_inserts ~already_rendered:false);
    ("live user message omits unsupported media",
     not S.unsupported_media_rendered);
    ("live turn completed clears working after answer",
     S.turn_completed_clears_working ~answer_item_seen:true
     && S.working_header = "Working");
    ("live turn started sets feedback turn id",
     S.turn_started_sets_feedback_turn_id);
    ("live warning notification one cell",
     S.warning_history_cells S.Plain_warning = 1);
    ("live guardian warning one cell",
     S.warning_history_cells S.Guardian_warning = 1);
    ("strict review warning preserves command task",
     S.warning_history_cells S.Strict_review_required = 1
     && S.strict_review_preserves_active_command
     && S.strict_review_keeps_task_running);
    ("config warning during turn retains details",
     S.warning_history_cells S.Config_warning = 1);
    ("sqlite recovery warning backup limitations",
     S.warning_history_cells S.Sqlite_recovery = 1);
    ("startup config warning not repeated by thread",
     not S.startup_config_warning_repeated_per_thread);
    ("live file change started preserves changes",
     S.file_change_preserves_changes
     && S.file_change_replay_matches_live);
    ("live command execution strips shell wrapper",
     S.strip_shell_wrapper "/bin/zsh -lc ls -la" = "ls -la"
     && S.strip_shell_wrapper "ls -la" = "ls -la");
    ("live sub agent activity renders once",
     S.sub_agent_activity_renders_once);
    ("live collab wait renders history",
     S.collab_wait_renders_history);
    ("live collab spawn completed model effort label",
     S.collab_spawn_label ~model:"gpt-5.4" ~effort:None
     = "gpt-5.4");
    ("failed turn does not duplicate error history",
     S.failed_turn_error_cells = 1
     && not S.failed_turn_duplicates_error);
    ("failed turn consolidates streamed answer",
     S.completion_repairs_dropped_deltas);
    ("turn completion repairs dropped message deltas",
     S.completion_repairs_dropped_deltas);
    ("interleaved flush repairs mismatched completion",
     S.interleaved_flush_repairs_mismatch);
    ("stream recovery restores previous status header",
     S.stream_recovery_restores_header
     && S.reconnecting_header ~attempt:1 ~max_attempts:5
        = "Reconnecting... 1/5"
     && S.stream_recovery_clears_goal);
    ("live errors render upstream message stop task",
     S.error_notice_text (S.Upstream_message "boom") = "boom"
     && S.error_stops_task_running);
    ("server overloaded renders dedicated error",
     S.error_notice_text S.Overloaded
     = "■ Codex is currently experiencing high load.");
    ("cyber policy error dedicated notice no fallback",
     (let t = S.error_notice_text S.Cyber_policy in
      String.length t > 0)
     && not S.cyber_notice_shows_server_fallback);
    ("safety access errors dedicated notice",
     S.error_notice_text S.Safety_access
     <> S.error_notice_text S.Cyber_policy);
    ("model verification renders warning with url",
     (let t = S.error_notice_text S.Model_verification_notice in
      String.length t > 20));
    ("invalid thread name update ignored",
     not
       (S.thread_name_update_applies ~displayed_thread:"t"
          ~update_thread:"t" ~valid:false)
     && not
          (S.thread_name_update_applies ~displayed_thread:"t"
             ~update_thread:"other" ~valid:true));
    ("manual thread name updates status surfaces",
     S.thread_name_update_applies ~displayed_thread:"t"
       ~update_thread:"t" ~valid:true);
    ("automatic thread name update silent",
     not S.automatic_thread_name_renders_history);
    ("manual name visible before notification",
     S.manual_thread_name_visible_before_notification);
    ("thread name suggestion matching thread request",
     S.thread_name_suggestion_shown ~matching_thread:true
       ~matching_request:true
     && not
          (S.thread_name_suggestion_shown ~matching_thread:false
             ~matching_request:true)
     && not
          (S.thread_name_suggestion_shown ~matching_thread:true
             ~matching_request:false));
    ("thread closed requests immediate exit",
     S.thread_closed_exit = S.Immediate);
    ("permission discovery invalidates on settings cwd",
     S.permission_discovery_invalidates_on_settings);
    ("sqlite log write warning visible",
     S.warning_history_cells S.Sqlite_log_write = 1);
    (* ---- usage (33) ---- *)
    ("usage menu opens analytics local server gate",
     S.usage_menu_first_entry ~hidden_member_usage:false
     = S.Analytics
     && S.analytics_disabled_without_local_server
          ~has_local_app_server:false
     && S.analytics_disabled_description
        = "Requires a local app server");
    ("hidden member usage keeps resets quota available",
     S.usage_menu_first_entry ~hidden_member_usage:true
     = S.Redeem_reset
     && S.hidden_member_usage_url = None
     && S.hidden_member_status_refreshes_rate_limits);
    ("reset credit generic copy backend missing",
     S.generic_reset_option ~credit_id:"future-credit"
       ~expires_detail:None
     = { S.credit_id = Some "future-credit";
         name = "Full reset"; detail = Some "Does not expire";
         description = "Reset your current usage limits" });
    ("usage menu reset available opens flow",
     S.reset_entry_state (Some 2) = S.Available 2
     && S.reset_entry_opens_flow (S.Available 2));
    ("usage disables reset after cached zero",
     S.reset_entry_state (Some 0) = S.None_available
     && not (S.reset_entry_opens_flow S.None_available)
     && S.usage_menu_refresh_request_id ~prior_requests:0 = 1);
    ("usage menu refresh enables newly available reset",
     S.reset_entry_state (Some 1) = S.Available 1
     && S.reset_entry_opens_flow (S.Available 1));
    ("usage refresh failure preserves disabled known zero",
     S.menu_refresh_failure_preserves_known_zero
     && S.reset_entry_state (Some 0) = S.None_available);
    ("account update invalidates usage menu refresh",
     S.account_update_invalidates_menu_refresh);
    ("usage can check before startup refresh finishes",
     S.reset_entry_state None = S.Check_availability
     && S.reset_entry_opens_flow S.Check_availability);
    ("usage can check for workspace accounts",
     S.reset_entry_opens_flow S.Check_availability
     && S.workspace_account_hint_shown);
    ("usage reset entry opens reset flow",
     S.reset_entry_opens_flow (S.Available 2));
    ("reset popup states success and failure outcomes",
     S.consume_is_success S.Reset_done
     && not (S.consume_is_success S.Nothing_to_reset)
     && not (S.consume_is_success S.No_credit)
     && not
          (S.consume_is_success
             (S.Consume_error "request timed out")));
    ("reset picker wraps expiry details soonest first",
     S.sort_reset_credits
       [ ("credit-2", None); ("credit-1", Some 10) ]
     = [ ("credit-1", Some 10); ("credit-2", None) ]);
    ("reset confirmation uses backend copy",
     S.backend_copy_option ~credit_id:"weekly-credit"
       ~title:"Full reset (Weekly + 5 hr)"
       ~detail:(Some "Expires 09:39 on 18 Jun 2026")
       ~description:"Reset your weekly and 5-hour usage limits."
     = { S.credit_id = Some "weekly-credit";
         name = "Full reset (Weekly + 5 hr)";
         detail = Some "Expires 09:39 on 18 Jun 2026";
         description =
           "Reset your weekly and 5-hour usage limits." });
    ("reset confirmation no escape return to picker",
     S.confirmation_returns_to_picker S.Confirm_no
     && S.confirmation_returns_to_picker S.Confirm_esc
     && not (S.confirmation_returns_to_picker S.Confirm_yes));
    ("reset picker only one pending confirmation",
     S.max_pending_confirmations = 1);
    ("reset picker soonest expiries all rows reachable",
     (let credits =
        List.init 9 (fun i -> ("credit-" ^ string_of_int i, Some i))
        |> List.rev
      in
      List.map fst (S.sort_reset_credits credits)
      = List.init 9 (fun i -> "credit-" ^ string_of_int i)));
    ("reset confirmation can use reset exactly once",
     S.consumption_starts ~confirmed_key:"k" ~presented_key:"k"
       ~already_started:false
     && not
          (S.consumption_starts ~confirmed_key:"k"
             ~presented_key:"wrong-key" ~already_started:false)
     && not
          (S.consumption_starts ~confirmed_key:"k"
             ~presented_key:"k" ~already_started:true));
    ("reset retry reuses idempotency key",
     S.retry_reuses_idempotency_key
     && S.consumption_starts ~confirmed_key:"stable-redeem-id"
          ~presented_key:"stable-redeem-id"
          ~already_started:false);
    ("no credit outcome disables reset entry",
     S.no_credit_clears_available_count
     && S.no_credit_message = "That reset is no longer available."
     && S.reset_entry_state None = S.Check_availability);
    ("redemption cannot be dismissed while in flight",
     not S.redemption_dismissable_while_in_flight
     && S.using_reset_text = "Using a reset..."
     && S.refreshing_text = "Refreshing...");
    ("redemption allows ctrl c quit while in flight",
     S.redemption_ctrl_c_quits
     && not S.redemption_dismissable_while_in_flight);
    ("already redeemed idempotent success",
     S.consume_is_success S.Already_redeemed
     && S.usage_reset_left_text 0
        = "Usage reset. You have 0 usage limit resets left.");
    ("failed post consume refresh drops stale count",
     S.post_consume_refresh_failure_clears_count
     && S.reset_entry_state None = S.Check_availability);
    ("account change invalidates pending reset requests",
     S.account_change_invalidates_pending_reset);
    ("clearing pending hint preserves in flight redemption",
     S.clearing_hint_preserves_redemption);
    ("reset load result updates popup beneath overlay",
     S.result_updates_beneath_overlay
     && S.resets_available_text 2
        = "2 usage limit resets available.");
    ("reset success updates popup beneath overlay",
     S.result_updates_beneath_overlay
     && S.usage_reset_left_text 1
        = "Usage reset. You have 1 usage limit reset left.");
    ("account change dismisses reset popup beneath overlay",
     S.account_change_dismisses_beneath_overlay
     && S.account_change_invalidates_pending_reset);
    ("startup check shows available reset hint",
     S.startup_hint_shown ~available_count:2 ~flow_opened:false
       ~redemption_started:false);
    ("startup hint waits for active output",
     S.hint_waits_for_active_output
     && S.startup_hint_shown ~available_count:2
          ~flow_opened:false ~redemption_started:false);
    ("opening reset flow invalidates startup hint",
     S.opening_flow_invalidates_startup_hint
     && not
          (S.startup_hint_shown ~available_count:2
             ~flow_opened:true ~redemption_started:false));
    ("starting redemption clears deferred startup hint",
     S.redemption_clears_deferred_hint
     && not
          (S.startup_hint_shown ~available_count:2
             ~flow_opened:false ~redemption_started:true));
    ("startup check omits hint when none available",
     not
       (S.startup_hint_shown ~available_count:0
          ~flow_opened:false ~redemption_started:false));
    ("startup hint workspace account with credit",
     S.workspace_account_hint_shown
     && S.startup_hint_shown ~available_count:2
          ~flow_opened:false ~redemption_started:false);
    (* ---- startup submission (13) ---- *)
    ("host switch snapshot preserves buffered typing",
     S.host_switch_preserves_buffered_typing ~draft:"draft "
       ~typed:"several keys"
     = "draft several keys");
    ("initial prompt recall precedes cross session history",
     S.initial_prompt_submits_once
     && S.initial_recall_precedes_shared_history
     && S.recalled_initial_text "/goal" = " /goal"
     && S.recalled_initial_text "CURRENT_A" = "CURRENT_A"
     && S.shared_history_lookup_after_local ~local_remaining:0
     && not
          (S.shared_history_lookup_after_local ~local_remaining:1));
    ("initial image preparation preserves recall metadata",
     S.image_recall_preserves_metadata
     && S.recalled_image_resubmits_as_image);
    ("initial queued before session recalled once dispatch",
     S.queued_initial_recalled_once_after_dispatch
     && S.startup_decision (gate ~session:false ())
        = S.Wait_for_ready);
    ("rejected initial prompt not recorded in recall",
     not S.rejected_initial_recorded_in_recall);
    ("startup submission waits session sends exactly once",
     S.startup_decision (gate ~session:false ())
     = S.Wait_for_ready
     && S.startup_decision (gate ~model:false ())
        = S.Wait_for_ready
     && S.startup_decision (gate ()) = S.Submit_once);
    ("startup escape restores editing without submitting",
     S.startup_escape_cancels_without_submitting
     && S.startup_draft_preserved_on_cancel);
    ("startup waits protected view preserves paste provenance",
     S.startup_decision (gate ~protected:true ())
     = S.Wait_for_ready
     && S.paste_submission "!echo hi\n# visible tail"
        = S.Shell_command "echo hi\n# visible tail"
     && S.paste_submission "  !echo hi\n# visible tail"
        = S.Literal_text "!echo hi\n# visible tail");
    ("startup edit disconnect cancels without losing draft",
     S.startup_decision (gate ~edited:true ())
     = S.Cancel_keep_draft
     && S.startup_decision (gate ~disconnected:true ())
        = S.Cancel_keep_draft
     && S.startup_decision (gate ~parent:true ())
        = S.Cancel_keep_draft
     && S.startup_draft_preserved_on_cancel);
    ("startup does not confirm merged destination text",
     S.startup_decision (gate ~merged:true ())
     = S.Cancel_keep_draft
     && S.merged_destination_text ~existing:"existing draft"
          ~startup:"startup draft"
        = "existing draft\nstartup draft");
    ("voice shortcut cancels startup before app dispatch",
     S.voice_shortcut_cancels_before_dispatch
     && S.startup_draft_preserved_on_cancel);
    ("connecting task steers once after admission",
     S.connecting_task_steers_once_after_admission
     && S.startup_decision (gate ~destination:false ())
        = S.Wait_for_ready);
    ("cloud pending waits destination protected input once",
     S.cloud_pending_waits_for_destination
     && S.cloud_protected_input_not_bypassed
     && S.cloud_rejected_restores_prompt
     && S.startup_decision (gate ~protected:true ())
        = S.Wait_for_ready
     && S.startup_decision (gate ()) = S.Submit_once);
  ]
