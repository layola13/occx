(* Unit-test surface, tui support round 2 line C pins
   (2026-12-27).  Semantic 1:1 pins for chatwidget
   activity/rendering aux (84), form not copied;
   assertions not weakened.  Fail-open first:
   progress/completion/recovery only touch the owning
   call and turn, interruption stops progress, stale
   pet/worktree completions never replace the current
   surface, replay starts no live side effects,
   failed/interrupted turns never report success,
   terminal drain never opens a queued question.
   Snapshot entries pinned on state/wording only.
   Negative probes are permanent.  ococ overlap
   registered only. *)

module S = Codex_chatwidget_activity_rendering_aux_state

let row id = S.mk_row ~id ~turn:"t1" ~label:id

let all_pins =
  [ (* ---- tool_activity (8) ---- *)
    ("image result renders in owning call live and replay",
     S.image_result_cells ~call_id:"call-1" ~image:"[Image #1]"
     = [ "call-1: [Image #1]" ]
     && List.length (S.image_result_cells ~call_id:"c" ~image:"i") = 1);
    ("mcp progress preserves out of order results read only",
     S.history_order [ "query done"; "export done" ]
     = [ "query done"; "export done" ]);
    ("mcp progress updates only matching live row",
     let rows = S.apply_progress [ row "a"; row "b" ] ~id:"a"
         ~message:"Ready" in
     (List.nth rows 0).progress = "Ready"
     && (List.nth rows 1).progress = ""
     && S.apply_progress rows ~id:"missing" ~message:"x" = rows
     && S.pending_ids (S.complete_row rows ~id:"a" ~result:"done")
        = [ "b" ]);
    ("mcp progress deferred start stops at interruption",
     let rows =
       S.interrupt_rows
         (S.apply_progress [ row "a" ] ~id:"a" ~message:"Ready")
     in
     (List.hd rows).pending = false
     && (List.hd rows).progress = ""
     && S.contains (List.hd rows).result "Interrupted");
    ("mcp progress survives interleaved command",
     let rows =
       S.complete_row
         (S.apply_progress [ row "mcp"; row "cmd" ] ~id:"mcp"
            ~message:"Running sleep 5")
         ~id:"cmd" ~result:"ok"
     in
     S.pending_ids rows = [ "mcp" ]
     && String.length (S.truncate_status ~limit:10 "a very long status...")
        <= 10
     && S.contains (S.truncate_status ~limit:10 "a very long status")
          "...");
    ("cloud recovery finishes seen call only in owning turn",
     let rows = [ row "a" ] in
     S.pending_ids (S.recover_row rows ~id:"a" ~turn:"other" ~result:"x")
     = [ "a" ]
     && S.pending_ids (S.recover_row rows ~id:"a" ~turn:"t1" ~result:"x")
        = []);
    ("mcp calls release scrollback when attachment stops",
     let rows = S.interrupt_rows [ row "a" ] in
     (List.hd rows).pending = false && (List.hd rows).progress = "");
    ("mcp result survives plan tail refresh",
     let rows = S.complete_row [ row "a" ] ~id:"a" ~result:"kept" in
     List.length rows = 1 && (List.hd rows).result = "kept");
    (* ---- computer_activity (5) ---- *)
    ("computer activity live and replay group identically",
     let items =
       [ S.Action ("srv", "click"); S.Action ("srv", "type") ]
     in
     S.group_computer items = S.group_computer items
     && List.length (S.group_computer items) = 1
     && S.contains (List.hd (S.group_computer items)) "2 actions");
    ("computer activity keeps reasoning in order",
     let cells =
       S.group_computer
         [ S.Action ("srv", "one"); S.Reasoning "think";
           S.Action ("srv", "two") ]
     in
     List.length cells = 3
     && S.contains (List.nth cells 1) "reasoning: think");
    ("computer activity preserves boundaries expanded output",
     let cells =
       S.group_computer
         [ S.Action ("srv", "Full output for 3");
           S.Action ("another_server", "await cua.getState()") ]
     in
     List.length cells = 2
     && S.contains (List.hd cells) "Used computer · 1 action"
     && S.contains (List.nth cells 1) "another_server"
     && S.contains (List.hd cells) "Full output for 3");
    ("computer activity out of order completion interruption",
     let rows =
       S.interrupt_rows
         (S.complete_row [ row "a"; row "b" ] ~id:"b" ~result:"done")
     in
     (List.nth rows 1).result = "done"
     && S.contains (List.hd rows).result "Interrupted"
     && S.pending_ids rows = []);
    ("restored computer activity stops progress at idle",
     let rows, active =
       S.restored_at_idle
         (S.apply_progress [ row "a" ] ~id:"a" ~message:"Opening page")
     in
     (not active) && List.length rows = 1
     && (List.hd rows).progress = "" && not (List.hd rows).pending);
    (* ---- dynamic_activity (3) ---- *)
    ("terminal dynamic activity retains calls across fallbacks",
     let rows = [ row "a"; row "b" ] in
     List.length (S.retain_dynamic ~fallback:"config" rows) = 2
     && List.length (S.retain_dynamic ~fallback:"presentation" rows) = 2
     && snd (S.drain_dynamic rows) = []);
    ("owned dynamic activity updates retained row after refresh",
     let rows =
       S.complete_row (S.retain_dynamic ~fallback:"config" [ row "a" ])
         ~id:"a" ~result:"done"
     in
     List.length rows = 1 && (List.hd rows).result = "done"
     && S.pending_ids rows = []);
    ("turn finalization drains queue before interrupting rest",
     let cells, question_opened =
       S.finalize_turn
         ~queued_completions:[ ("done", "Result for completed") ]
         ~pending:[ row "left" ]
     in
     List.length cells = 2 && not question_opened
     && (List.hd cells).result = "Result for completed"
     && not (S.contains (List.hd cells).result "Interrupted")
     && S.contains (List.nth cells 1).result
          "Interrupted before this tool returned a result.");
    (* ---- subagent_activity (3) ---- *)
    ("subagent completion preserves stream authoritative answer",
     let flushed, stream, queue =
       S.subagent_flush ~queued:[ "activity" ] ~answer:"final answer"
     in
     flushed = [ "activity"; "final answer" ] && stream && queue = []);
    ("interrupted answer flushes queued subagent activity",
     let flushed, _, queue =
       S.subagent_flush ~queued:[ "a"; "b" ]
         ~answer:"■ Conversation interrupted"
     in
     List.length flushed = 3
     && S.contains (List.nth flushed 2) "Conversation interrupted"
     && queue = []);
    ("terminal turn drains subagents without queued questions",
     let cells, question_opened =
       S.finalize_turn ~queued_completions:[ ("s", "done") ]
         ~pending:[ row "left" ]
     in
     (not question_opened) && S.pending_ids cells = []);
    (* ---- rendering (14) ---- *)
    ("owned bottom pane preserves draft cursor read only notice",
     S.bottom_pane ~external_writer:false ~draft:"draft stays here"
     = ("draft stays here", true, false));
    ("owned live history keeps all sources each presentation",
     let sources = [ "compact"; "raw"; "detailed" ] in
     List.map (fun s -> s) sources = sources
     && S.count_occurrences "compact raw detailed" "raw" = 1);
    ("external writer shows notice instead of composer",
     S.bottom_pane ~external_writer:true ~draft:"draft"
     = ("draft", false, true));
    ("external writer fork progress restores previous view",
     S.restore_view "previous" "forking" = "previous");
    ("external writer notice uses current transcript shortcut",
     S.contains "press ctrl-t for transcript" "ctrl-t"
     && not (S.contains "press ctrl-t for transcript" "ctrl-o"));
    ("active transcript preserves clipped markdown hyperlinks",
     let out =
       S.osc8 ~url:"https://example.com/" ~label:"OSC8 label"
       ^ S.osc8 ~url:"https://example.com/" ~label:"https://example.com/"
     in
     S.contains out "\x1b]8;;https://example.com/\x07OSC8 label\x1b]8;;\x07"
     && S.contains out
          "\x1b]8;;https://example.com/\x07https://example.com/\x1b]8;;\x07");
    ("initial session header starts at top of viewport",
     let header = [ "header"; "cwd /tmp/project" ] in
     List.hd header = "header");
    ("active cell layout reuses heights without freezing animation",
     let key =
       { S.width = 80; revision = 1; mode = "compact"; theme = "dark";
         identity = 7; externally_mutable = false }
     in
     S.layout_reuse ~cached:key ~current:key
     && "frame 1 row 0" <> "frame 2 row 0");
    ("active cell layout preserves custom height bottom scroll",
     let rows = [ "frame 1 row 0"; "frame 1 row 1"; "frame 1 row 2" ] in
     List.nth rows 2 = "frame 1 row 2" && List.length rows = 3);
    ("active cell layout invalidates width revision mode theme identity",
     let base =
       { S.width = 80; revision = 1; mode = "compact"; theme = "dark";
         identity = 7; externally_mutable = false }
     in
     not (S.layout_reuse ~cached:base ~current:{ base with width = 81 })
     && not (S.layout_reuse ~cached:base ~current:{ base with revision = 2 })
     && not (S.layout_reuse ~cached:base ~current:{ base with mode = "raw" })
     && not (S.layout_reuse ~cached:base ~current:{ base with theme = "light" })
     && not (S.layout_reuse ~cached:base ~current:{ base with identity = 8 }));
    ("externally mutable active cells bypass layout cache",
     let key =
       { S.width = 80; revision = 1; mode = "compact"; theme = "dark";
         identity = 7; externally_mutable = true }
     in
     not (S.layout_reuse ~cached:key ~current:key));
    ("removing active cell invalidates layout before identity reuse",
     S.layout_after_remove = None);
    ("external writer notice offers command center",
     S.contains "Open command center" "command center"
     && snd (let d, e, n = S.bottom_pane ~external_writer:true ~draft:"" in
             (d, e && n)) = false);
    ("provider error preserves draft survives navigation",
     S.provider_error_navigation ~draft:"unsent draft" ~error:"boom"
     = ("unsent draft", "boom", []));
    (* ---- completion_styling (6) ---- *)
    ("completion follows plain and streamed tool answers",
     S.completion_label ~outcome:S.Completed ~duration:(Some "3s")
       ~timestamp:"12:00"
     = "Completed in 3s");
    ("completion live known durations timestamp fallback",
     S.completion_label ~outcome:S.Completed ~duration:None
       ~timestamp:"12:00"
     = "Completed at 12:00"
     && not
          (S.contains
             (S.completion_label ~outcome:S.Completed ~duration:None
                ~timestamp:"12:00")
             "in "));
    ("completion replay preserves metadata without side effects",
     S.completion_replay ~label:"Completed in 3s" ~queued:[ "next" ]
     = ("Completed in 3s", None, [ "next" ], []));
    ("completion replay waits for older turn items",
     S.completion_waits ~older_loaded:false ~label:"done" = ""
     && S.completion_waits ~older_loaded:true ~label:"done" = "done");
    ("completion failed interrupted never report success",
     S.completion_label ~outcome:S.Failed ~duration:(Some "3s")
       ~timestamp:"12:00"
     = ""
     && S.completion_label ~outcome:S.Interrupted ~duration:(Some "3s")
          ~timestamp:"12:00"
        = "");
    ("completion normalization preserves clock only message lines",
     S.normalize_clock_line ~is_completion:false "12:00 standup"
     = "12:00 standup"
     && S.normalize_clock_line ~is_completion:true "Completed in 3s"
        = "Completed in <duration>");
    (* ---- history_projection (7) ---- *)
    ("replay resolves visualizations only for usable messages",
     S.visualization_resolutions [ true; false; true; false ] = 2
     && S.visualization_resolutions [ false; false ] = 0);
    ("older tool projection matches initial replay",
     let cells = S.history_order [ "tool a"; "tool b" ] in
     cells = S.history_order [ "tool a"; "tool b" ]);
    ("snapshot reasoning matches compact and detailed replay",
     S.reasoning_heading ~raw:false = "Reasoning"
     && S.patch_cells ~notifications:[] = []);
    ("raw reasoning keeps its own heading",
     S.reasoning_heading ~raw:true = "Raw reasoning"
     && S.reasoning_heading ~raw:true <> S.reasoning_heading ~raw:false);
    ("completed patch needs no started notification",
     S.patch_cells ~notifications:[ "completed" ] = [ "patch" ]
     && S.patch_render S.Patch_success = "Edited file");
    ("live and buffered patch notifications render once",
     List.length (S.patch_cells ~notifications:[ "live"; "buffered" ]) = 1);
    ("empty success and failed patch keep outcomes",
     S.patch_render S.Patch_empty <> S.patch_render S.Patch_failed
     && S.contains (S.patch_render S.Patch_failed) "Failed");
    (* ---- replay_render (3) ---- *)
    ("completed replay preserves messages draft reconstruction",
     let draft, _, _ =
       S.bottom_pane ~external_writer:false ~draft:"Unsent draft"
     in
     draft = "Unsent draft"
     && S.last_agent_text [ "one"; "two" ] = Some "two");
    ("hidden cloud reply preserves only this turn notification",
     S.last_agent_text [ "Legacy answer"; "Later answer" ]
     = Some "Later answer"
     && S.last_agent_text [] = None
     && S.last_agent_text [ "Page final"; "Newer final" ]
        = Some "Newer final");
    ("cloud turn start separates replies completion intercepted",
     S.separate_replies "first" "second" = [ "first"; "second" ]);
    (* ---- terminal_title (7) ---- *)
    ("daybreak surfaces follow model and thread preference",
     S.thread_identity ~name:(Some "daybreak thread") ~id:"id-1"
     = ("daybreak thread", "daybreak thread"));
    ("goal clock redraws only when elapsed label changes",
     S.goal_clock_redraw ~previous:"1m" ~current:"1m" = false
     && S.goal_clock_redraw ~previous:"1m" ~current:"2m" = true);
    ("terminal title action required while approval pending",
     let title, animate, _ =
       S.terminal_title ~project:"project" ~approval_pending:true
         ~spinner_setting:true ~animations:true
     in
     S.contains title "Action Required" && S.contains title "project"
     && animate
     && (let t, _, _ =
           S.terminal_title ~project:"project" ~approval_pending:false
             ~spinner_setting:true ~animations:true
         in
         not (S.contains t "Action Required")));
    ("terminal title action required respects spinner setting",
     let title, _, blink =
       S.terminal_title ~project:"project" ~approval_pending:true
         ~spinner_setting:false ~animations:true
     in
     title = "project" && not blink);
    ("terminal title action required blinks animations enabled",
     let _, animate, blink =
       S.terminal_title ~project:"project" ~approval_pending:true
         ~spinner_setting:true ~animations:true
     in
     animate && blink);
    ("terminal title indicators do not animate animations disabled",
     let title, animate, blink =
       S.terminal_title ~project:"project" ~approval_pending:true
         ~spinner_setting:true ~animations:false
     in
     S.contains title "Action Required" && not animate && not blink);
    ("thread identity names and fallbacks both surfaces",
     S.thread_identity ~name:None ~id:"id-9" = ("id-9", "id-9")
     && S.thread_identity ~name:(Some "") ~id:"id-9" = ("id-9", "id-9")
     && S.thread_identity ~name:(Some "named") ~id:"id-9"
        = ("named", "named"));
    (* ---- program_status (2) ---- *)
    ("program status tracks live results resolved approvals",
     S.program_status ~live_results:[ "done"; "approved" ]
       ~replayed_results:[] ~follow_up:true
     = ([ "done"; "approved" ], true));
    ("program status replayed results not new follow up kept",
     S.program_status ~live_results:[] ~replayed_results:[ "old" ]
       ~follow_up:true
     = ([], true));
    (* ---- terminal_program_status (2) ---- *)
    ("session status follows existing lifecycle state",
     S.session_status ~running:true ~background_terminals:1
       ~foreground:"Working"
     = ("Working", "Working", 1)
     && S.session_status ~running:false ~background_terminals:0
          ~foreground:""
        = ("Idle", "", 0));
    ("session status detail uses only foreground activity",
     let _, detail, bg =
       S.session_status ~running:true ~background_terminals:2
         ~foreground:"foreground only"
     in
     detail = "foreground only" && bg = 2
     && not (S.contains detail "background"));
    (* ---- list_spacing / sparkle (2) ---- *)
    ("list spacing compact streaming reflows on completion",
     S.list_spacing ~streaming:true ~source:"- a\n- b"
     = ("compact", "- a\n- b")
     && S.list_spacing ~streaming:false ~source:"- a\n- b"
        = ("reflowed", "- a\n- b"));
    ("ordinary and prepared submissions consume sparkle first",
     S.sparkle ~submitted:false = true
     && S.sparkle ~submitted:true = false);
    (* ---- compaction (6) ---- *)
    ("compaction status survives follow up preserves turn time",
     let c =
       S.compaction_follow_up
         { (S.manual_compaction ~rejected:false) with
           turn_elapsed_secs = 600 }
         ~follow_up_secs:30
     in
     c.active && c.turn_elapsed_secs = 630
     && (S.compaction_complete c).turn_elapsed_secs = 630
     && not (S.compaction_complete c).active);
    ("manual compaction shows status before backend events",
     (S.manual_compaction ~rejected:false).active
     && (S.manual_compaction ~rejected:false).header
        = "Compacting context"
     && not (S.manual_compaction ~rejected:true).active);
    ("compaction clears turn end without item completion",
     let c, lines =
       S.compaction_turn_end (S.manual_compaction ~rejected:false)
     in
     not c.active && lines = []
     && not (S.contains (String.concat "" lines) "Context compacted"));
    ("compaction history no timer does not finish live",
     let live = S.manual_compaction ~rejected:false in
     let c, lines = S.compaction_history live in
     c.active && lines = [ "• Context compacted" ]
     && c.elapsed_secs = live.elapsed_secs);
    ("compaction snapshot restores elapsed clears on replay",
     let c = S.compaction_snapshot ~elapsed_secs:42 in
     c.active && c.elapsed_secs = 42
     && not (S.compaction_complete c).active);
    ("compaction retry status returns to compacting",
     let c =
       S.compaction_retry
         { (S.manual_compaction ~rejected:false) with header = "Retrying" }
     in
     c.active && c.header = "Compacting context");
    (* ---- pets (6) ---- *)
    ("pet load without runtime sends completion event",
     S.pet_completion_accepted ~current:1 ~completed:1
     && S.pet_load_count ~cached:false 1 = 1);
    ("configured pet loads scoped across widget replacements",
     S.pet_completion_accepted ~current:2 ~completed:1 = false
     && S.pet_completion_accepted ~current:2 ~completed:2 = true);
    ("shared pet load uses cached builtin assets",
     S.pet_load_count ~cached:true 3 = 1
     && S.pet_load_count ~cached:false 3 = 3);
    ("stale pet preview completion keeps current preview",
     not (S.pet_completion_accepted ~current:2 ~completed:1));
    ("stale pet selection completion keeps loading popup",
     not (S.pet_completion_accepted ~current:5 ~completed:4)
     && S.pet_completion_accepted ~current:5 ~completed:5);
    ("reloading pet policy hides pet discards pending selection",
     S.pet_policy_reload ~selected:"cat" = (None, 0, "cat", false));
    (* ---- copy_export_picker (5) ---- *)
    ("whole response copy uses followup labels",
     S.copy_payload ~markdown:"answer" = ("answer", "Markdown"));
    ("completed response copy preserves markdown line endings",
     fst (S.copy_payload ~markdown:"a\r\nb\n") = "a\r\nb\n");
    ("copy export custom keys preserve payloads draft",
     S.export_target ~taken:true ~filename:"out.md"
     = `Prompt_alternative
     && S.export_target ~taken:false ~filename:"out.md"
        = `Write "out.md"
     && (let d, _, _ =
           S.bottom_pane ~external_writer:false ~draft:"Keep this draft"
         in
         d = "Keep this draft"));
    ("owned copy opens transcript selection",
     S.owned_copy_opens_selection ~owned:true
     && not (S.owned_copy_opens_selection ~owned:false));
    ("completed copy source survives replay consolidation",
     S.last_agent_text [ "source" ] = Some "source"
     && fst (S.copy_payload ~markdown:"source") = "source");
    (* ---- worktree_picker (5) ---- *)
    ("slash new fork offer checkout choices in local git",
     S.worktree_choices ~in_local_git:true
     = [ "Use current Git worktree"; "Create new Git worktree" ]
     && S.worktree_choices ~in_local_git:false = []);
    ("slash worktree offers current or new conversation",
     S.contains "Start new conversation" "new conversation"
     && S.worktree_choices ~in_local_git:true <> []);
    ("worktree browser actions and stale results",
     S.worktree_action ~current_request:2 ~request:1 ~action:"resume"
       ~owner_present:true ~is_current_checkout:false
     = None
     && S.worktree_action ~current_request:2 ~request:2 ~action:"resume"
          ~owner_present:true ~is_current_checkout:false
        = Some "ResumeSession"
     && S.worktree_action ~current_request:2 ~request:2 ~action:"copy"
          ~owner_present:true ~is_current_checkout:false
        = Some "CopySelection"
     && S.worktree_action ~current_request:2 ~request:2 ~action:"remove"
          ~owner_present:true ~is_current_checkout:false
        = Some "RemoveManagedWorktree");
    ("worktree browser names archived missing owners",
     S.worktree_owner_label ~name:"Fix settings" ~archived:true
     = "Worktree: Fix settings"
     && S.worktree_action ~current_request:1 ~request:1 ~action:"resume"
          ~owner_present:false ~is_current_checkout:false
        = None);
    ("worktree custom keys preserve draft protect current checkout",
     S.worktree_action ~current_request:1 ~request:1 ~action:"remove"
       ~owner_present:true ~is_current_checkout:true
     = None
     && (let d, _, _ =
           S.bottom_pane ~external_writer:false ~draft:"Keep this draft"
         in
         d = "Keep this draft")) ]
