(* Unit-test surface, tui support round 5 line A pins
   (2026-12-27).  Semantic 1:1 pins for app tail /
   buffered replay (85), form not copied; assertions not
   weakened.  Fail-open first: child MCP notifications
   never render in primary, failed side close keeps local
   state, abandoned-side late approvals never actionable,
   private voice reasoning suppressed after marker
   eviction, feedback local save never uploads and only
   consented logs leave, server-only cwd never enters
   local config, cyber falls back to user reviewer,
   evicted misalignment turn start blocks.  Snapshot
   entries pinned on state/wording only.  Reuses the
   existing steer-race, interrupt-race, cyber-reviewer
   and feedback-saved surfaces.  ococ overlap registered
   only. *)

module S = Codex_app_tail_replay_state
module I = Codex_image_protocol_submission_surface
module R = Codex_app_event_routing_surface
module C = Codex_cloud_ide_permissions_plan_readonly_surface
module B = Codex_backend_agent_thread_settings_surface
module F = Codex_app_background_requests_catalog

let side0 =
  { S.active = Some "parent";
    side_threads = [ "side" ];
    agents = [ "side" ];
    channels = [ "side" ];
    abandoned = [];
    dynamic_tasks = [ ("foreign", "123"); ("local", "123") ] }

let clear0 =
  { S.transcript_cells = [ "old" ];
    deferred = [ "stale" ];
    emitted = true;
    overlay = true;
    backtrack_primed = true;
    backtrack_preview = true;
    backtrack_pending = true;
    thread_id = Some "t1";
    draft = "draft prompt";
    skill_warnings_seen = [ "skill-err" ] }

let item kind text private_ completed =
  { S.kind; text; private_; completed }

let steer_error message not_steerable =
  { I.message;
    is_model_provider_error = false;
    is_unsupported_legacy_permission_profile = false;
    server_code = Some (-32602);
    server_method = Some "turn/steer";
    turn_error_not_steerable = not_steerable }

let all_pins =
  [ ("primary thread ignores child mcp startup notifications",
     not (S.mcp_startup_renders_live ~active:(Some "parent")
            ~owner:"child")
     && S.mcp_startup_replay_count ~buffered_for_owner:1
          ~already_rendered:false = 1
     && S.count_occurrences "sentry is not logged in" "sentry" = 1);
    ("active side renders live mcp startup notifications",
     S.mcp_startup_renders_live ~active:(Some "side") ~owner:"side"
     && S.mcp_startup_replay_count ~buffered_for_owner:1
          ~already_rendered:true = 0);
    ("side restore puts inline question back in composer",
     S.restore_side_user_message (Some "side question")
     = "side question"
     && S.restore_side_user_message None = "");
    ("side discard selection only closes the active side",
     S.side_to_discard_after_switch ~active:(Some "side")
       ~side:"side" ~switching_to:"side" = None
     && S.side_to_discard_after_switch ~active:(Some "side")
          ~side:"side" ~switching_to:"parent" = Some "side"
     && S.side_to_discard_after_switch ~active:(Some "parent")
          ~side:"side" ~switching_to:"other" = None
     && S.side_to_discard_after_switch ~active:(Some "parent")
          ~side:"side" ~switching_to:"side" = None);
    ("discard side removes agent navigation entry",
     let ok, st =
       S.discard_side_thread side0 ~side:"side"
         ~server_close_ok:true
     in
     ok && st.agents = [] && st.side_threads = []);
    ("discard side keeps local state when server close fails",
     let ok, st =
       S.discard_side_thread
         { side0 with active = Some "side" }
         ~side:"side" ~server_close_ok:false
     in
     (not ok) && st.active = Some "side"
     && st.side_threads = [ "side" ] && st.agents = [ "side" ]);
    ("background side cleanup ignores late events",
     let st =
       S.discard_side_in_background side0 ~side:"side"
         ~backend:"local"
     in
     st.active = Some "parent" && st.side_threads = []
     && st.channels = [] && st.agents = []
     && st.abandoned = [ "side" ]
     && st.dynamic_tasks = [ ("foreign", "123") ]
     && not (S.late_event_accepted st ~thread:"side")
     && not (S.late_approval_actionable st ~thread:"side"));
    ("discard closed side without server rpc",
     let st =
       S.discard_closed_side
         { side0 with active = Some "side" }
         ~side:"side"
     in
     st.active = None && st.side_threads = []
     && st.channels = [] && st.agents = []);
    ("closed agent target none for non-shutdown event",
     S.closed_agent_return_target ~is_shutdown:false
       ~active:(Some "a") ~primary:(Some "p")
       ~pending_shutdown_exit:None = None);
    ("closed agent target none for primary shutdown",
     S.closed_agent_return_target ~is_shutdown:true
       ~active:(Some "p") ~primary:(Some "p")
       ~pending_shutdown_exit:None = None);
    ("closed agent target ids for non-primary shutdown",
     S.closed_agent_return_target ~is_shutdown:true
       ~active:(Some "a") ~primary:(Some "p")
       ~pending_shutdown_exit:None = Some ("a", "p"));
    ("closed agent target none when shutdown exit pending",
     S.closed_agent_return_target ~is_shutdown:true
       ~active:(Some "a") ~primary:(Some "p")
       ~pending_shutdown_exit:(Some "a") = None);
    ("closed agent target switches for other pending exit",
     S.closed_agent_return_target ~is_shutdown:true
       ~active:(Some "a") ~primary:(Some "p")
       ~pending_shutdown_exit:(Some "other") = Some ("a", "p"));
    ("clear ui after long transcript fresh header only",
     let h = S.clear_ui_header ~transcript:"Bracken Ferry story" in
     S.contains h "OpenAI Codex"
     && not (S.contains h "Bracken Ferry")
     && not (S.contains h "startup tip"));
    ("ctrl-l preserves transcript and draft",
     S.ctrl_l_repaint
       ~exchanges:[ "Earlier exchange"; "New exchange" ]
     = [ "OpenAI Codex"; "New exchange" ]
     && clear0.draft = "draft prompt"
     && clear0.transcript_cells = [ "old" ]);
    ("goal pause resume without goal explains creation",
     S.contains
       (S.goal_pause_resume_message ~has_goal:false
          ~tools_enabled:true ~check_failed:false)
       "No goal is set. Use `/goal <objective>` to create one."
     && S.contains
          (S.goal_pause_resume_message ~has_goal:false
             ~tools_enabled:false ~check_failed:false)
          "Goal tools are disabled in this chat. Use /new"
     && S.contains S.no_goal_currently_set
          "No goal is currently set."
     && S.contains
          (S.goal_pause_resume_message ~has_goal:true
             ~tools_enabled:true ~check_failed:false)
          "Use /goal to enable persistent mode"
     && S.contains
          (S.goal_pause_resume_message ~has_goal:false
             ~tools_enabled:true ~check_failed:true)
          "Could not check whether goals are enabled. Try again.");
    ("set goal draft materializes long objective",
     S.goal_needs_materialize ~objective_len:5000 ~has_image:false
     && S.goal_needs_materialize ~objective_len:10 ~has_image:true
     && not
          (S.goal_needs_materialize ~objective_len:10
             ~has_image:false)
     && S.goal_path_is_managed ~codex_home:"/home/.codex"
          ~path:"/home/.codex/goals/objective.md"
     && not
          (S.goal_path_is_managed ~codex_home:"/home/.codex"
             ~path:"/tmp/codex\\/a"));
    ("replace goal confirmation wording",
     let lines = S.replace_goal_confirmation ~new_objective:"New goal" in
     List.mem "Replace goal?" lines
     && List.mem "New objective: New goal" lines
     && List.exists
          (fun l -> S.contains l "Replace current goal") lines
     && List.exists
          (fun l -> S.contains l "Keep the current goal") lines);
    ("owned stream reflows without reporting activity",
     S.owned_stream_activity ~unseen_output:false
     = "Back to bottom"
     && S.owned_stream_activity ~unseen_output:true
        = "New activity"
     && S.reflow_width ~width:80 ~pet_enabled:false = 80);
    ("thread replacement clears previous transcript",
     S.replacement_transcript
       ~previous:[ "Previous thread transcript";
                   "Previous queued history" ]
       ~next_prompts:[ "Next thread prompt" ]
     = [ "Next thread prompt" ]);
    ("capped resize reflow renders recent suffix only",
     S.reflow_rows ~row_cap:(Some 5)
       [ "a"; "b"; "c"; "d"; "e"; "f"; "g" ]
     = [ "c"; "d"; "e"; "f"; "g" ]);
    ("uncapped reflow renders all cells without cap",
     let rows = List.init 39 (fun i -> "cell " ^ string_of_int i) in
     S.reflow_rows ~row_cap:None rows = rows
     && List.hd rows = "cell 0");
    ("resize reflow wraps early when pet enabled",
     S.reflow_width ~width:80 ~pet_enabled:true < 40);
    ("closing fullscreen overlay restores history once",
     S.overlay_close_restores ~fullscreen:true
       ~already_restored:false
     && not
          (S.overlay_close_restores ~fullscreen:true
             ~already_restored:true)
     && not
          (S.overlay_close_restores ~fullscreen:false
             ~already_restored:false));
    ("copy picker preserves scrollback without reflow",
     S.copy_picker_open ~transcript_cells:2 ~deferred:1
       ~emitted:true ~older_history:true
     = (2, 1, true, true, false));
    ("uncapped reflow renders all under row limit",
     S.reflow_rows ~row_cap:None [ "a"; "b" ] = [ "a"; "b" ]
     && S.reflow_rows ~row_cap:(Some 10) [ "a"; "b" ]
        = [ "a"; "b" ]);
    ("initial replay buffer keeps recent rows with cap",
     match S.replay_buffer ~row_cap:(Some 2)
             ~rows:[ "a"; "b"; "c" ] with
     | Some buf -> buf.retained = [ "b"; "c" ]
     | None -> false);
    ("required reflow during capped replay uses tail",
     S.required_reflow_during_replay ~buffer_active:true
       ~overlay_open:false = (false, true));
    ("directive only completion removes streamed directive",
     S.directive_only_completion
       [ "keep"; "::directive{action}" ] = [ "keep" ]);
    ("required reflow survives transcript overlay",
     S.required_reflow_during_replay ~buffer_active:true
       ~overlay_open:true = (false, true)
     && S.reflow_rows ~row_cap:(Some 2)
          [ "stale streamed table tail"; "Table tail";
            "Preserved" ]
        = [ "Table tail"; "Preserved" ]);
    ("thread switch buffer tail mode with row cap",
     match S.thread_switch_buffer ~row_cap:(Some 100) with
     | Some buf ->
         buf.render_from_transcript_tail && buf.retained = []
     | None -> false);
    ("thread switch buffer disabled without row cap",
     S.thread_switch_buffer ~row_cap:None = None
     && S.replay_buffer ~row_cap:None ~rows:[ "a" ] = None);
    ("height shrink schedules resize reflow",
     not (S.height_shrink_schedules_reflow ~old_height:24
            ~new_height:24)
     && S.height_shrink_schedules_reflow ~old_height:24
          ~new_height:20);
    ("resizing empty transcript settled size recheck",
     not (S.resize_same_size_schedules ~old_size:(80, 24)
            ~new_size:(80, 24))
     && S.empty_resize_recheck ~transcript_empty:true
          ~size_changed:true
     && not
          (S.empty_resize_recheck ~transcript_empty:false
             ~size_changed:true));
    ("feedback stages logs cleans up error cell",
     let r =
       S.feedback_submit ~invalid_thread:true ~include_logs:true
         ~consented_logs:[ "tui.log" ]
         ~staged_logs:[ "tui.log"; "secret.log" ]
     in
     (not r.uploaded) && r.staged_cleaned
     && S.contains r.history_cell "invalid thread id"
     && S.contains r.history_cell "TUI client logs were omitted"
     && r.extra_logs = Some [ "tui.log" ]
     && r.model_request_share = None);
    ("local feedback zip only consented never uploads",
     (match
        S.feedback_local_save ~is_local:true ~writable:true
          ~include_logs:true ~consented_logs:[ "tui.log" ]
      with
      | Ok r ->
          (not r.uploaded)
          && r.extra_logs = Some [ "tui.log" ]
          && (match r.saved_path with
              | Some p ->
                  S.contains p "feedback/"
                  && S.contains p ".zip"
              | None -> false)
      | Error _ -> false)
     && (match
           S.feedback_local_save ~is_local:false ~writable:true
             ~include_logs:true ~consented_logs:[]
         with
         | Error e -> S.contains e "requires a local app server"
         | Ok _ -> false)
     && (match
           S.feedback_local_save ~is_local:true ~writable:false
             ~include_logs:true ~consented_logs:[]
         with
         | Error e -> S.contains e "fs/createDirectory"
         | Ok _ -> false));
    ("feedback saved receipt shows full archive path",
     let path =
       "/home/dev/.codex/feedback/\
        codex-diagnostics-2026-11-09T23-53-00Z-a1b2c3d4.zip"
     in
     S.feedback_saved_receipt path
     = "\xe2\x80\xa2 Feedback ZIP saved to " ^ path
     && F.feedback_zip_saved path = "Feedback ZIP saved to " ^ path);
    ("feedback inactive thread replays into origin",
     S.feedback_replay_target ~origin:"origin" ~active:"other"
     = "origin");
    ("not steerable extracts structured server error",
     I.active_turn_not_steerable_turn_error
       (steer_error "cannot steer a review turn" true)
     = Some "cannot steer a review turn");
    ("steer race detects missing active turn",
     I.active_turn_steer_race
       (steer_error "no active turn to steer" false)
     = Some I.Race_missing
     && I.active_turn_not_steerable_turn_error
          (steer_error "no active turn to steer" false)
        = None);
    ("steer race extracts actual turn id",
     I.active_turn_steer_race
       (steer_error
          "expected active turn id `turn-expected` but found \
           `turn-actual`"
          false)
     = Some (I.Race_expected_turn_mismatch "turn-actual"));
    ("interrupt race extracts actual turn id",
     R.active_turn_interrupt_race ~method_name:"turn/interrupt"
       ~message:
         "expected active turn id turn-expected but found \
          turn-actual"
     = Some "turn-actual"
     && R.active_turn_interrupt_race ~method_name:"turn/steer"
          ~message:
            "expected active turn id turn-expected but found \
             turn-actual"
        = None);
    ("backtrack selection preserves prompt requests branch",
     S.backtrack_selection
       ~prompts:[ "first"; "selected prompt" ]
       ~selected:"selected prompt"
     = Some "selected prompt"
     && S.backtrack_branch ~selection:(Some "selected prompt")
          ~branch_ok:true ~transcript:[ "a"; "b" ]
        = (true, [ "a"; "b" ], Some "selected prompt"));
    ("backtrack branch failure restores selected prompt",
     S.backtrack_branch ~selection:(Some "selected prompt")
       ~branch_ok:false ~transcript:[ "a" ]
     = (false, [ "a" ], Some "selected prompt"));
    ("remote resume current cwd rejection wording",
     S.contains S.remote_resume_current_cwd_rejection
       "`tui.resume_cwd = \"current\"` requires `--cd`"
     && not
          (S.resume_current_cwd_allowed ~remote:true
             ~explicit_cd:false));
    ("remote exec resume current cwd rejected",
     not (S.resume_current_cwd_allowed ~remote:true
            ~explicit_cd:false)
     && S.resume_current_cwd_allowed ~remote:true
          ~explicit_cd:true
     && S.resume_current_cwd_allowed ~remote:false
          ~explicit_cd:false);
    ("resume session cwd without metadata non-fatal",
     S.resume_without_metadata ~active:(Some "t1")
     = (true, Some "t1"));
    ("remote resume keeps server cwd out of local config",
     let r =
       S.remote_resume_cwd ~server_cwd:"/remote/work"
         ~local_roots:[ "/local/work" ]
     in
     r.effective = "/remote/work"
     && r.local_workspace_roots = [ "/local/work" ]
     && r.runtime_override = None);
    ("in-app resume uses configured or explicit cwd",
     S.in_app_resume_cwd ~configured:(Some "/configured")
       ~explicit:None ~session_cwd:"/session" = "/configured"
     && S.in_app_resume_cwd ~configured:(Some "/configured")
          ~explicit:(Some "/explicit") ~session_cwd:"/session"
        = "/explicit"
     && S.in_app_resume_cwd ~configured:None ~explicit:None
          ~session_cwd:"/session" = "/session");
    ("remembered current cwd stays at launch",
     S.remembered_current_cwd ~launch:"/launch"
       ~resumed:"/elsewhere" = "/launch");
    ("prompt edit reverts earlier and first visible in place",
     S.prompt_edit_revert ~prompts:[ 0; 1; 2; 3 ] ~target:1
     = [ 0; 1 ]
     && S.prompt_edit_revert ~prompts:[ 0; 1 ] ~target:0 = [ 0 ]);
    ("replay snapshot replays turn history in order",
     S.replay_turn_history [ "turn-1"; "turn-2"; "turn-3" ]
     = [ "turn-1"; "turn-2"; "turn-3" ]);
    ("replace widget reseeds collab metadata for replay",
     S.replace_widget_collab_metadata
       ~agents:[ ("Robie", "explorer") ]
     = [ "Robie [explorer]" ]);
    ("refreshed snapshot session persists resumed turns",
     S.refreshed_snapshot_persists ~session:(Some "resumed")
       ~turns:[ "turn-1" ]
     = (Some "resumed", [ "turn-1" ]));
    ("new session requests shutdown for previous",
     S.new_session_shutdown_previous ~previous:(Some "old")
     = [ "shutdown-previous" ]
     && S.new_session_shutdown_previous ~previous:None = []);
    ("shutdown first exit immediate when submit fails",
     S.shutdown_first_exit ~submit_ok:false = ("exit", None, []));
    ("shutdown first exit app server without op",
     S.shutdown_first_exit ~submit_ok:true = ("exit", None, []));
    ("interrupt without active turn handled",
     S.interrupt_without_active_turn ~has_active:false
     = (true, false));
    ("override turn context sends settings update",
     let ctx =
       { S.model = "gpt-5.4"; effort = "low"; mode = "default";
         service_tier = None; approval_policy = "on-request" }
     in
     let effects, updated =
       S.override_turn_context ctx ~notified_mode:"plan"
         ~notified_tier:(Some "fast")
     in
     effects = [ "thread/settings/update" ]
     && updated.model = "gpt-5.4" && updated.effort = "low"
     && updated.mode = "plan"
     && updated.service_tier = Some "fast"
     && updated.approval_policy = "on-request");
    ("cyber model defaults active thread to auto review",
     S.cyber_reviewer ~guardian_enabled:true
       ~auto_review_allowed:true ~on_request_allowed:true
     = Some "auto-review"
     && C.cyber_model_approval_reviewer ~on_request_settable:true
          ~guardian_enabled:true ~auto_review_settable:true
          ~user_settable:true
        = Some "AutoReview"
     && S.cyber_model_change ~pending_permission:true
          ~confirmed:false = (false, false)
     && S.cyber_model_change ~pending_permission:false
          ~confirmed:false = (true, false));
    ("cyber reasoning preserves selected permissions",
     S.cyber_reasoning_change
       ~permissions:("workspace", "on-request", "auto-review")
       ~effort:"high"
     = (("workspace", "on-request", "auto-review"), "high"));
    ("cyber falls back to user when auto review unavailable",
     S.cyber_reviewer ~guardian_enabled:false
       ~auto_review_allowed:true ~on_request_allowed:true
     = Some "user"
     && (match
           B.active_thread_model_setting_update_params
             ~active_thread:(Some "t1") ~model:"gpt-5.5"
             ~is_cyber_model:true ~collaboration_mode:"default"
             ~workspace_allowed:true ~cyber_reviewer:(Some "user")
         with
         | Some p ->
             p.approval_policy = Some "on-request"
             && p.approvals_reviewer = Some "user"
         | None -> false));
    ("cyber respects auto review requirements",
     S.cyber_reviewer ~guardian_enabled:true
       ~auto_review_allowed:true ~on_request_allowed:false
     = None
     && C.cyber_model_approval_reviewer
          ~on_request_settable:false ~guardian_enabled:true
          ~auto_review_settable:true ~user_settable:true
        = None);
    ("thread setting params sync model and reasoning",
     S.thread_setting_params ~thread_id:"t1" ~model:"gpt-5.4"
       ~effort:(Some "high") ~mode:"default"
     = ("t1", "gpt-5.4", Some "high", "default"));
    ("inactive settings notification updates cached mode",
     S.inactive_settings_notification ~active_model:"gpt-plan"
       ~cached_mode:"default" ~notified_mode:"plan"
     = ("gpt-plan", "plan"));
    ("clear only ui reset preserves chat session",
     let st = S.reset_ui_after_clear clear0 in
     (not st.overlay) && st.transcript_cells = []
     && st.deferred = [] && not st.emitted
     && not st.backtrack_primed && not st.backtrack_preview
     && not st.backtrack_pending
     && st.thread_id = Some "t1" && st.draft = "draft prompt");
    ("clear only reset skill warning renders again",
     S.newly_active_skill_warnings clear0 [ "skill-err" ] = []
     && S.newly_active_skill_warnings
          (S.reset_ui_after_clear clear0)
          [ "skill-err" ]
        = [ "skill-err" ]);
    ("backtrack esc does not steal vim insert escape",
     S.should_handle_backtrack_esc ~side:false ~vim_insert:false
       ~composer_empty:true
     && not
          (S.should_handle_backtrack_esc ~side:false
             ~vim_insert:true ~composer_empty:true));
    ("side rejects backtrack esc without stealing vim",
     not (S.should_handle_backtrack_esc ~side:true
            ~vim_insert:false ~composer_empty:true)
     && S.should_reject_side_backtrack_esc ~side:true
          ~vim_insert:false
     && not
          (S.should_reject_side_backtrack_esc ~side:true
             ~vim_insert:true));
    ("side backtrack rejection unavailable wording",
     S.contains S.side_backtrack_rejection
       "Editing previous prompts is unavailable in side \
        conversations.");
    ("refreshed reasoning accepts later deltas summary",
     S.refreshed_reasoning ~stale_heading:"Stale heading"
       ~later_deltas:[ "heading"; "delta" ]
       ~summary:"Final paragraph"
     = [ "heading"; "delta"; "Final paragraph" ]);
    ("buffered replay keeps deltas in order",
     S.buffered_delta_order
       [ "unfinished-1"; "unrelated"; "unfinished-2" ]
     = [ "unfinished-1"; "unrelated"; "unfinished-2" ]);
    ("evicted voice marker still suppresses private replay",
     let items =
       [ item "reasoning" "private" true false;
         item "typed" "public" false true ]
     in
     S.visible_replay_items ~delegated_turns:[ "voice-turn" ]
       ~turn:"voice-turn" items
     = [ item "typed" "public" false true ]
     && S.visible_replay_items ~delegated_turns:[]
          ~turn:"ordinary" items = items);
    ("saved voice turn suppresses reasoning not typed",
     S.visible_replay_items ~delegated_turns:[ "voice-turn" ]
       ~turn:"voice-turn"
       [ item "reasoning" "private" true true;
         item "reasoning" "typed reasoning" false true ]
     = [ item "reasoning" "typed reasoning" false true ]);
    ("snapshot keeps typed output before voice handoff",
     S.visible_replay_items ~delegated_turns:[ "voice-turn" ]
       ~turn:"voice-turn"
       [ item "typed" "before" false true;
         item "marker" "handoff" false true;
         item "reasoning" "private" true false ]
     = [ item "typed" "before" false true;
         item "marker" "handoff" false true ]);
    ("snapshot keeps typed item completed after handoff",
     let typed = item "typed" "after" false true in
     let marker = item "marker" "handoff" false true in
     S.visible_replay_items ~delegated_turns:[ "voice-turn" ]
       ~turn:"voice-turn" [ typed; marker; typed ]
     = [ typed; marker; typed ]);
    ("voice handoff keeps public hides private reasoning",
     S.voice_handoff_summaries
       [ item "reasoning" "Public progress" false true;
         item "reasoning" "private" true false ]
     = [ "\xe2\x80\xa2 Public progress" ]);
    ("switching back long running preserves steering",
     S.switching_back_steering ~running:true ~draft:"steer me"
     = "steer me"
     && S.switching_back_steering ~running:false ~draft:"steer me"
        = "");
    ("buffered replay completed text without streaming",
     S.completed_replay_renders
       [ item "typed" "done" false true;
         item "delta" "streaming" false false ]
     = [ item "typed" "done" false true ]);
    ("buffered replay preserves text before requests",
     S.preserve_before_request [ "text"; "request" ]
     = [ "text"; "request" ]);
    ("misalignment replay preserves input after continuation",
     S.misalignment_replay ~turn_start_evicted:false
       ~draft:"keep draft" = (false, "", "keep draft"));
    ("misalignment replay blocks when turn start evicted",
     S.misalignment_replay ~turn_start_evicted:true
       ~draft:"keep draft" = (true, "Chat stopped", "keep draft"));
    ("foreground events keep order beyond capacity",
     S.foreground_order ~capacity:2 [ "a"; "b"; "c"; "d" ]
     = [ "a"; "b"; "c"; "d" ]);
    ("active history batch delivered without buffering",
     S.history_batch_delivery ~active:true [ "batch" ]
     = ([ "batch" ], [])
     && S.history_batch_delivery ~active:false [ "batch" ]
        = ([], [ "batch" ]));
    ("session lookup missing versus unreadable rollouts",
     S.session_lookup `Missing = Ok None
     && (match S.session_lookup (`Unreadable "<rollout>") with
         | Error e ->
             S.contains e
               "thread/read failed: failed to read thread"
             && S.contains e "rollout at <rollout> is empty"
             && S.contains e "(code -32603)"
         | Ok _ -> false)
     && S.session_lookup (`Found "/rollout") = Ok (Some "/rollout")) ]
