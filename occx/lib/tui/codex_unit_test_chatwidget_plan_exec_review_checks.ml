(* Unit-test surface, seventh expansion pins (tui line,
   2026-12-26).  Semantic 1:1 pins for chatwidget
   plan_mode + exec_flow + review_mode main-path tests,
   form not copied; assertions not weakened.  Fail-open
   first: plan popup gating (replay/queued/no-plan/steer/
   rate-limit/duplicate), clear-context disabled without
   default mode or approved plan, mode switch blocked
   mid-turn, unavailable model blocks submit, orphan exec
   end never flushes running exploring, multiline prefix
   hides execpolicy option, untrusted patch shows modal,
   review prompt never rendered, empty custom prompt
   never sends, budget-limited restores without submit.
   Snapshot/render entries pinned on state/wording only.
   ococ overlap registered only; no replacement. *)

module S = Codex_chatwidget_plan_exec_review_state

let items ?(default = true) ?(plan = Some "- Step\n") ?(usage = None) () =
  S.plan_popup_items ~default_available:default ~plan_markdown:plan
    ~usage_label:usage

let nth n l = List.nth l n

let gate f = S.plan_popup_shows (f S.idle_plan_popup)

let all_pins =
  [ (* ---- plan implementation popup ---- *)
    ("plan popup yes submits coding message in default mode",
     (nth 0 (items ())).S.item_action
     = Some (S.Plan_submit_default "Implement the plan.")
     && (nth 0 (items ())).S.item_name = "Yes, implement this plan"
     && (nth 0 (items ())).S.item_description
        = "Switch to Default and start coding");
    ("plan popup clear context emits fresh session with plan",
     (nth 1 (items ~plan:(Some "- Step 1\n- Step 2\n") ())).S.item_action
     = Some (S.Plan_fresh_session "- Step 1\n- Step 2\n"));
    ("plan clear context requires default mode",
     (nth 1 (items ~default:false ())).S.item_disabled_reason
     = Some "Default mode unavailable"
     && (nth 1 (items ~default:false ())).S.item_action = None
     && (nth 0 (items ~default:false ())).S.item_action = None);
    ("plan clear context requires approved plan",
     (nth 1 (items ~plan:None ())).S.item_disabled_reason
     = Some "No approved plan available"
     && (nth 1 (items ~plan:(Some "  \n") ())).S.item_disabled_reason
        = Some "No approved plan available"
     && (nth 1 (items ())).S.item_disabled_reason = None);
    ("plan clear context description fresh thread and usage",
     (nth 1 (items ())).S.item_description
     = "Fresh thread with this plan"
     && (nth 1 (items ~usage:(Some "89% used") ())).S.item_description
        = "Start a fresh thread (current context: 89% used)");
    ("plan popup no stays in plan mode",
     (nth 2 (items ())).S.item_name = "No, stay in Plan mode"
     && (nth 2 (items ())).S.item_action = Some S.Plan_stay
     && S.plan_title = "Implement this plan?");
    ("plan popup skips replayed turn complete",
     not (gate (fun c -> { c with S.from_replay = true })));
    ("plan popup shows once live after replay not duplicate",
     gate (fun c -> c)
     && not (gate (fun c -> { c with S.already_shown = true })));
    ("plan popup skips when messages queued",
     not (gate (fun c -> { c with S.messages_queued = true })));
    ("plan popup skips without proposed plan",
     not (gate (fun c -> { c with S.proposed_plan = false })));
    ("plan popup shows after proposed plan output", gate (fun c -> c));
    ("plan popup skips when steer follows proposed plan",
     not (gate (fun c -> { c with S.steer_after_plan = true })));
    ("plan popup shows after new plan follows steer",
     gate (fun c -> { c with S.steer_after_plan = false }));
    ("plan popup skips when rate limit prompt pending",
     not
       (gate (fun c -> { c with S.rate_limit_prompt_pending = true })));
    (* ---- collaboration mode submit / cycle ---- *)
    ("submit with mode sets coding collaboration mode",
     S.submit_with_mode ~turn_running:false ~current:S.Mode_plan
       ~requested:S.Mode_default ~model_available:true
     = S.Submit_in_mode S.Mode_default);
    ("submit with mode errors when mode changes during running turn",
     S.submit_with_mode ~turn_running:true ~current:S.Mode_plan
       ~requested:S.Mode_default ~model_available:true
     = S.Blocked_mode_switch_running
         "Cannot switch collaboration mode while a turn is running.");
    ("submit blocks when thread model unavailable",
     S.submit_with_mode ~turn_running:false ~current:S.Mode_default
       ~requested:S.Mode_default ~model_available:false
     = S.Blocked_model_unavailable "Thread model is unavailable.");
    ("submit with mode allows same mode during running turn",
     S.submit_with_mode ~turn_running:true ~current:S.Mode_plan
       ~requested:S.Mode_plan ~model_available:true
     = S.Submit_in_mode S.Mode_plan);
    ("collab shift tab cycles only when idle",
     S.cycle_mode ~idle:true S.Mode_default = S.Mode_plan
     && S.cycle_mode ~idle:true S.Mode_plan = S.Mode_default
     && S.cycle_mode ~idle:false S.Mode_plan = S.Mode_plan);
    ("collaboration defaults to code on startup vim insert",
     S.startup_mode = S.Mode_default
     && S.startup_composer_insert ~vim_default_enabled:false
     && S.startup_composer_insert ~vim_default_enabled:true);
    ("mode switch surfaces model and reasoning change notice",
     S.mode_switch_notice ~model:"gpt-5.6-luna"
       ~effort_label:"medium" S.Mode_plan
     = "Model changed to gpt-5.6-luna medium for Plan mode."
     && S.mode_switch_notice ~model:"gpt-5.6-terra"
          ~effort_label:"medium" S.Mode_plan
        = "Model changed to gpt-5.6-terra medium for Plan mode."
     && S.mode_switch_notice ~model:"gpt-5.5" ~effort_label:"default"
          S.Mode_default
        = "Model changed to gpt-5.5 default for Default mode.");
    ("queued plan applies next prompt rejected parks following",
     S.queued_plan ~rejected:false = S.Queued_plan_applies_next
     && S.queued_plan ~rejected:true
        = S.Queued_plan_rejected_parks_following);
    ("submit queues while compaction turn running",
     S.submit_during_compaction ~compaction_running:true
     = `Queue_pending_steer
     && S.submit_during_compaction ~compaction_running:false
        = `Submit_now);
    ("plan update renders history cell steps",
     let cell =
       S.plan_update_cell
         [ "Explore codebase"; "Implement feature"; "Write tests" ]
     in
     S.contains cell "Explore codebase"
     && S.contains cell "Implement feature"
     && S.contains cell "Write tests");
    (* ---- plan reasoning scope ---- *)
    ("reasoning selection in plan opens scope prompt",
     S.reasoning_scope_prompt_needed ~in_plan:true ~model_switch:false
       ~via_shortcut:false ~selected:"high" ~plan_effort:"medium"
       ~global_effort:"medium");
    ("reasoning without effort change does not open scope prompt",
     not
       (S.reasoning_scope_prompt_needed ~in_plan:true
          ~model_switch:false ~via_shortcut:false ~selected:"medium"
          ~plan_effort:"medium" ~global_effort:"medium"));
    ("reasoning matching plan but different global opens prompt",
     S.reasoning_scope_prompt_needed ~in_plan:true ~model_switch:false
       ~via_shortcut:false ~selected:"medium" ~plan_effort:"medium"
       ~global_effort:"high");
    ("reasoning shortcut updates override without prompt",
     not
       (S.reasoning_scope_prompt_needed ~in_plan:true
          ~model_switch:false ~via_shortcut:true ~selected:"high"
          ~plan_effort:"medium" ~global_effort:"medium"));
    ("reasoning model switch does not open scope prompt",
     not
       (S.reasoning_scope_prompt_needed ~in_plan:true
          ~model_switch:true ~via_shortcut:false ~selected:"high"
          ~plan_effort:"medium" ~global_effort:"medium"));
    ("plan reasoning override marked current in popup",
     S.reasoning_current_marker ~in_plan:true
       ~plan_override:(Some "low") ~global_effort:"high"
     = "low"
     && S.reasoning_current_marker ~in_plan:true ~plan_override:None
          ~global_effort:"medium"
        = "medium");
    ("plan reasoning scope popup wording and footer",
     S.reasoning_scope_title "medium"
     = "Choose where to apply medium reasoning."
     && S.reasoning_scope_items "medium"
        = [ "Always use medium reasoning in Plan mode";
            "Apply to Plan mode override";
            "Apply to global default and Plan mode override" ]
     && S.reasoning_scope_footer = "enter scope · s session · esc back");
    ("plan reasoning scope all modes vs plan only effects",
     S.reasoning_scope_effects S.Scope_all_modes = (true, true)
     && S.reasoning_scope_effects S.Scope_plan_only = (true, false));
    ("plan mode prompt notification dedicated type name",
     let n = S.Notify_plan_mode_prompt S.plan_title in
     S.notification_allowed ~custom_types:[ "plan-mode-prompt" ] n
     && not
          (S.notification_allowed ~custom_types:[ "approval-requested" ]
             n)
     && S.notification_display n
        = "Plan mode prompt: Implement this plan?");
    ("turn complete does not override plan prompt user input does",
     S.merge_pending_notification
       (Some (S.Notify_plan_mode_prompt S.plan_title))
       (S.Notify_agent_turn_complete "done")
     = Some (S.Notify_plan_mode_prompt S.plan_title)
     && S.merge_pending_notification
          (Some (S.Notify_agent_turn_complete "done"))
          S.Notify_request_user_input
        = Some S.Notify_request_user_input);
    ("delayed user input discarded on disconnect draft kept",
     S.delayed_input_on_disconnect ~draft:"draft"
     = (false, true, "draft"));
    (* ---- exec flow ---- *)
    ("exec cell working then completed flushes ran header",
     S.exec_begin "echo done" = S.Exec_running "echo done"
     && S.exec_end ~command:"echo done" ~exit_code:0 ~stderr:""
        = [ "• Ran echo done" ]);
    ("exec cell working then failed shows error text",
     let cells = S.exec_end ~command:"false" ~exit_code:2 ~stderr:"Bloop" in
     List.length cells = 2 && List.hd cells = "• Ran false"
     && S.contains (String.lowercase_ascii (List.nth cells 1)) "bloop");
    ("exec end without begin uses event command not call id",
     let r = S.exec_orphan_end ~command:"echo orphaned" ~active:None in
     r.S.flushed = [ "• Ran echo orphaned" ]
     && not (S.contains (List.hd r.S.flushed) "call-orphan"));
    ("orphan end does not flush unrelated running exploring",
     let active = Some (S.Exec_exploring_running [ "Read null" ]) in
     let r =
       S.exec_orphan_end ~command:"echo repro-marker" ~active
     in
     r.S.flushed = [ "• Ran echo repro-marker" ] && r.S.active = active);
    ("orphan end flushes completed exploring first",
     let r =
       S.exec_orphan_end ~command:"echo after"
         ~active:(Some (S.Exec_exploring_completed [ "ls -la" ]))
     in
     List.hd r.S.flushed = "• Explored"
     && List.mem "List ls -la" r.S.flushed
     && List.nth r.S.flushed (List.length r.S.flushed - 1)
        = "• Ran echo after"
     && r.S.active = None);
    ("overlapping exploring exec end not misclassified orphan",
     let active =
       Some (S.Exec_exploring_running [ "ls -la"; "Read foo.txt" ])
     in
     let r = S.exec_orphan_end ~command:"ls -la" ~active in
     r.S.flushed = [] && r.S.active = active);
    ("failed exploration keeps overlapping commands active",
     S.exploration_stays_active ~overlapping_running:2
     && not (S.exploration_stays_active ~overlapping_running:0));
    ("exploration nonzero exits visible beside successful reads",
     S.exploration_visible_entries
       [ ("missing", true); ("streamed output", true);
         ("hidden", false) ]
     = [ "missing"; "streamed output" ]);
    ("adjacent exploration groups live equals replayed",
     S.adjacent_exploration_groups ~live_groups:5 ~replayed_groups:5
     && not
          (S.adjacent_exploration_groups ~live_groups:5
             ~replayed_groups:4));
    ("replayed completion preserves unrelated running no duplicates",
     S.replay_completion ~tracked:[ "a"; "b" ] ~completed:"a" = [ "b" ]
     && S.replay_completion ~tracked:[ "b" ] ~completed:"a" = [ "b" ]);
    ("external writer snapshot freezes active rows",
     S.external_writer_frozen = (false, false, false));
    ("unified exec wait header details late display updates",
     let status, streak =
       S.unified_exec_wait ~process_finished:false ~command:"sleep 5"
     in
     status.S.wait_header = "Waiting for background terminal"
     && status.S.wait_details = Some "sleep 5" && streak);
    ("unified exec empty poll finished does not show waiting",
     let status, streak =
       S.unified_exec_wait ~process_finished:true ~command:"sleep 5"
     in
     status.S.wait_header = "Working" && status.S.wait_details = None
     && not streak);
    ("unified exec waiting multiple empty snapshots keeps details",
     let status, _ =
       S.unified_exec_wait ~process_finished:false ~command:"just fix"
     in
     status.S.wait_header = "Waiting for background terminal"
     && status.S.wait_details = Some "just fix");
    ("unified exec interaction after task complete suppressed",
     S.exec_interaction_suppressed ~task_complete:true
     && not (S.exec_interaction_suppressed ~task_complete:false));
    ("interrupt and turn complete keep unified exec processes",
     S.processes_after_interrupt 2 = 2
     && S.processes_after_turn_complete 2 = 2);
    ("final worked for uses cumulative turn duration",
     S.worked_for_label ~minutes:2 ~seconds:5 = "Worked for 2m 5s");
    ("view image tool call adds history cell foreign path",
     S.view_image_cell "example.png" = "• Viewed image example.png\n"
     && S.view_image_cell "/foreign/dir/example.png"
        = "• Viewed image example.png\n");
    ("bang shell while task running submits run user shell",
     S.bang_shell_while_running "ls" = S.Run_user_shell "ls");
    ("message during user shell queued not steered",
     S.message_during_user_shell "hi" = S.Queue_user_message "hi"
     && S.only_user_shell_running ~user_shell:true ~agent_turn:false
     && not
          (S.only_user_shell_running ~user_shell:true ~agent_turn:true));
    ("approval multiline prefix hides execpolicy option",
     not (S.approval_shows_execpolicy_option ~multiline_prefix:true)
     && S.approval_shows_execpolicy_option ~multiline_prefix:false);
    ("approval patch modal omits command and diff summary",
     let lines =
       S.patch_modal_lines ~diff_summary:"README.md (+2 -0)"
     in
     not (List.exists (fun l -> S.contains l "$ apply_patch") lines)
     && not (List.exists (fun l -> S.contains l "README.md") lines)
     && not (List.exists (fun l -> S.contains l "+line one") lines));
    ("apply patch approval sends op with call id untrusted modal",
     S.apply_patch_approval_op ~call_id:"call-999" ~approved:true
     = ("call-999", true)
     && S.apply_patch_modal_shown ~trusted:false
     && not (S.apply_patch_modal_shown ~trusted:true));
    (* ---- review mode ---- *)
    ("entered review mode uses request hint banner",
     S.review_banner "feature branch"
     = ">> Code review started: feature branch <<\n");
    ("entered review mode defaults current changes banner",
     S.review_banner "current changes"
     = ">> Code review started: current changes <<\n");
    ("live review prompt item not rendered agent message renders",
     not S.review_prompt_rendered && S.review_agent_message_rendered);
    ("review restores context window indicator",
     S.context_window_after_review ~before_review:(Some 30) = Some 30);
    ("steer rejection queues review follow up before existing",
     S.queue_front "review follow-up" [ "existing" ]
     = [ "review follow-up"; "existing" ]);
    ("esc review queued steers warns does not interrupt",
     let r, pending =
       S.esc_review_queued_steers ~pending:[ "review follow-up" ]
     in
     (not r.S.interrupts) && r.S.sent_immediately = []
     && pending = [ "review follow-up" ]);
    ("failed turn preserves queued review start",
     S.failed_turn_keeps_review_start ~queued_review_start:true);
    ("steer enter queues while plan stream active",
     S.steer_route ~plan_stream_active:true ~turn_running:true
       ~submit_ok:true
     = S.Steer_queued_message);
    ("steer enter pending while turn running or final stream",
     S.steer_route ~plan_stream_active:false ~turn_running:true
       ~submit_ok:true
     = S.Steer_pending);
    ("failed pending steer submit does not add preview",
     S.steer_route ~plan_stream_active:false ~turn_running:true
       ~submit_ok:false
     = S.Steer_rejected_no_preview);
    ("item completed only pops front pending steer matching",
     S.pop_pending_steer ~pending:[ "first"; "other" ]
       ~receipt_matches_front:true
     = ([ "other" ], Some "first")
     && S.pop_pending_steer ~pending:[ "first"; "other" ]
          ~receipt_matches_front:false
        = ([ "first"; "other" ], None));
    ("manual interrupt restores pending steers to composer",
     let r =
       S.manual_interrupt_restore
         ~pending:[ "queued while streaming" ] ~queued:[ "later" ]
         ~draft:""
     in
     r.S.restored_to_composer = [ "queued while streaming" ]
     && r.S.interrupts);
    ("esc interrupt sends all pending steers keeps draft",
     let r =
       S.esc_interrupt_restore ~pending:[ "a"; "b" ]
         ~draft:"still editing"
     in
     r.S.sent_immediately = [ "a"; "b" ]
     && r.S.draft_kept = "still editing" && r.S.interrupts);
    ("interrupted steer precedes queued follow ups after parking",
     S.queue_front "interrupted steer" [ "queued follow-up" ]
     = [ "interrupted steer"; "queued follow-up" ]);
    ("ctrl c shutdown works with caps lock",
     S.ctrl_c_key_matches ~char:'C' ~ctrl:true
     && S.ctrl_c ~task_running:false ~double_press_quit_enabled:true
          ~draft:""
        = S.Ctrl_c_shutdown);
    ("ctrl c interrupts without arming quit double press disabled",
     S.ctrl_c ~task_running:true ~double_press_quit_enabled:false
       ~draft:""
     = S.Ctrl_c_interrupt_no_quit_arm);
    ("ctrl c cleared prompt recoverable via history",
     S.ctrl_c ~task_running:false ~double_press_quit_enabled:false
       ~draft:"draft message [Image #1]"
     = S.Ctrl_c_cleared_draft "draft message [Image #1]");
    ("review custom prompt submit trims empty does not send",
     S.review_custom_prompt_submit "  please audit dependencies  "
     = Some "please audit dependencies"
     && S.review_custom_prompt_submit "" = None
     && S.review_custom_prompt_submit "   " = None);
    ("review picker escape navigates back then dismisses",
     S.picker_escape ~at_top:false = S.Picker_back
     && S.picker_escape ~at_top:true = S.Picker_dismissed);
    ("review commit picker shows subjects without timestamps",
     S.commit_picker_row ~subject:"Fix bug Y" ~timestamp:"2026-12-26"
     = "Fix bug Y");
    ("budget limited turn restores queued without submitting",
     S.budget_limited_restore ~queued:[ "later" ] = ([ "later" ], false));
    ("interrupted pending steers message wording",
     S.steer_interrupt_message
     = "Model interrupted to submit steer instructions."
     && S.interrupted_message
        = "• Interrupted. Send a follow-up to continue.");
    ("enter submits steer while review running queues otherwise",
     S.review_enter_route ~review_running:true = S.Steer_pending
     && S.review_enter_route ~review_running:false
        = S.Steer_queued_message) ]
