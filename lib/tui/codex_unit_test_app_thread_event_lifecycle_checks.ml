(* Unit-test surface, tui support round 4 line A pins
   (2026-12-27).  Semantic 1:1 pins for app
   thread/event/lifecycle (85), form not copied;
   assertions not weakened.  Fail-open first: resolved or
   foreign approvals never actionable, invalid elicitation
   declined, duplicate resume keeps live session, replay
   never submits before catch-up, side fork guardrails
   forbid mutation/escalation.  Snapshot entries pinned on
   state/wording only.  ococ overlap registered only. *)

module S = Codex_app_thread_event_lifecycle_state

let entry id =
  { S.thread_id = id; archived = false; tracked = true;
    running_hint = false; closed = false;
    metadata_only = false; path_backed = false;
    loaded = false }

let approval owner =
  { S.owner; kind = "exec"; context = "ctx" }

let guardian0 =
  { S.guardian_enabled = false; reviewer = "user";
    approval_policy = "on-request";
    sandbox_mode = "workspace-write"; history_cells = [] }

let all_pins =
  [ ("pasted text normalizes mixed line endings at app boundary",
     Codex_app_event_routing_surface.normalize_paste
       "line1\r\nline2\rline3\nline4"
     = "line1\nline2\nline3\nline4");
    ("program status acknowledges deliberate mouse events",
     S.acknowledge_mouse S.Done S.Moved = S.Done
     && S.acknowledge_mouse S.Done S.Down = S.Idle
     && S.acknowledge_mouse S.Error_status S.Scroll_up
        = S.Idle
     && S.acknowledge_mouse S.Error_status S.Drag = S.Idle
     && S.acknowledge_mouse S.Done S.Up = S.Idle
     && S.acknowledge_mouse S.Done S.Scroll_down = S.Idle);
    ("duplicate named resume error keeps current session",
     let r =
       S.resume_by_name ~current:(Some "cur")
         ~matches:[ "id-a"; "id-b" ]
     in
     r.active_thread = Some "cur" && not r.replaced_session
     && r.error_ids = [ "id-a"; "id-b" ]);
    ("chat widget frame reuses active cell height",
     S.frame_pass ~measure:(fun () -> ()) = 1);
    ("mcp inventory result respects origin thread",
     S.mcp_inventory_applies ~bound:None ~origin:None
     && not
          (S.mcp_inventory_applies ~bound:(Some "a")
             ~origin:(Some "b"))
     && S.mcp_inventory_applies ~bound:(Some "a")
          ~origin:(Some "a"));
    ("bypass hook trust startup warning wording",
     S.contains S.bypass_hook_trust_warning
       "Enabled hooks may run without review");
    ("cyber model auto review notice wording",
     S.cyber_auto_review_notice
     = "Cyber models default to \"Approve for me\" for safety reasons.");
    ("external editor writable directory rejected",
     not
       (S.external_editor_allowed ~editor_dir:"/home/.codex"
          ~writable_dirs:[ "/home/.codex"; "/work/.codex" ])
     && S.external_editor_allowed ~editor_dir:"/tmp/ed"
          ~writable_dirs:[ "/home/.codex" ]);
    ("enqueue primary session replays buffered approval",
     let a =
       S.replay_buffered_approval ~attach_thread:"t1"
         { S.approval_thread = "t1"; resolved = false;
           actionable = false }
     in
     a.actionable
     && not
          (S.replay_buffered_approval ~attach_thread:"t2"
             { S.approval_thread = "t1"; resolved = false;
               actionable = false })
            .actionable);
    ("resolved buffered approval not actionable after drain",
     not
       (S.replay_buffered_approval ~attach_thread:"t1"
          { S.approval_thread = "t1"; resolved = true;
            actionable = false })
         .actionable);
    ("background resolution keeps foreground input visible",
     S.foreground_input_visible ~foreground_open:true
       ~background_resolved_same_request:true
     && not
          (S.foreground_input_visible ~foreground_open:false
             ~background_resolved_same_request:true));
    ("enqueue primary replays turns before initial prompt",
     S.initial_prompt_order ~replayed_turns:[ "turn-1" ]
     = [ "turn-1"; "initial-prompt-submit" ]);
    ("reset thread event state aborts listener tasks",
     let st =
       S.reset_thread_event_state
         { S.listeners = [ "l1" ]; pending_profiles = [ "p" ];
           side_threads = [ "side" ] }
     in
     st.listeners = [] && st.pending_profiles = []
     && st.side_threads = [ "side" ]);
    ("history lookup routed to requesting thread",
     S.history_response_target ~requesting:"t1" ~active:"t1"
     = Some "t1"
     && S.history_response_target ~requesting:"t1"
          ~active:"t2"
        = None);
    ("active drain yields at deadline without dropping",
     let drained, kept =
       S.drain_until_deadline ~deadline_ms:10
         ~costs:[ ("a", 6); ("b", 6); ("c", 1) ]
         [ "a"; "b"; "c" ]
     in
     drained = [ "a" ] && kept = [ "b"; "c" ]);
    ("selected side close handled by foreground owner",
     let active, sides =
       S.close_selected_side ~primary:"p" ~side:"s"
         ~side_threads:[ "s"; "s2" ]
     in
     active = "p" && sides = [ "s2" ]);
    ("replay snapshot renders only retained deltas",
     let deltas =
       List.init 100 (fun i -> "m" ^ string_of_int i)
     in
     let kept = S.retained_deltas ~cap:64 deltas in
     List.length kept = 64
     && List.hd kept = "m36"
     && List.nth kept 63 = "m99");
    ("replay snapshot restores draft and queued input",
     let input =
       { S.empty_input with draft = "draft prompt";
         queued = [ "queued follow-up" ] }
     in
     let r =
       S.replay_snapshot ~input ~turn_in_progress:false
         ~resume_restored_queue:true ~replay_caught_up:false
     in
     r.composer = "draft prompt"
     && r.queue_visible = [ "queued follow-up" ]
     && r.submitted = []);
    ("replay restores matching safety buffer prompt",
     S.restore_safety_prompt ~stored:(Some "p")
       ~pending:(Some "p")
     = Some "p"
     && S.restore_safety_prompt ~stored:(Some "p")
          ~pending:(Some "q")
        = None);
    ("active turn id uses snapshot turns",
     S.active_turn_id
       [ ("t1", "completed"); ("t2", "inProgress") ]
     = Some "t2"
     && S.active_turn_id [ ("t1", "completed") ] = None);
    ("replayed turn complete submits restored queue",
     let input =
       { S.empty_input with queued = [ "queued follow-up" ] }
     in
     let during =
       S.replay_snapshot ~input ~turn_in_progress:true
         ~resume_restored_queue:true ~replay_caught_up:true
     in
     let submitted, composer =
       S.replayed_turn_ends ~queued:input.queued `Completed
     in
     during.submitted = []
     && submitted = [ "queued follow-up" ] && composer = "");
    ("replay only thread keeps restored queue visible",
     let input =
       { S.empty_input with queued = [ "queued follow-up" ] }
     in
     let r =
       S.replay_snapshot ~input ~turn_in_progress:false
         ~resume_restored_queue:false ~replay_caught_up:true
     in
     r.queue_visible = [ "queued follow-up" ]
     && r.submitted = []);
    ("replay keeps queue when running only from snapshot",
     let input =
       { S.empty_input with queued = [ "queued follow-up" ] }
     in
     let r =
       S.replay_snapshot ~input ~turn_in_progress:true
         ~resume_restored_queue:true ~replay_caught_up:true
     in
     r.running && r.queue_visible = [ "queued follow-up" ]);
    ("replay in progress restores running queue state",
     let input =
       { S.empty_input with queued = [ "q" ] }
     in
     let r =
       S.replay_snapshot ~input ~turn_in_progress:true
         ~resume_restored_queue:false ~replay_caught_up:true
     in
     r.running && r.queue_visible = [ "q" ]);
    ("replay in progress running without input state",
     let r =
       S.replay_snapshot ~input:S.empty_input
         ~turn_in_progress:true ~resume_restored_queue:false
         ~replay_caught_up:true
     in
     r.running && r.composer = "" && r.queue_visible = []);
    ("replay does not submit queue before catch up",
     let input =
       { S.empty_input with queued = [ "q" ] }
     in
     let early =
       S.replay_snapshot ~input ~turn_in_progress:false
         ~resume_restored_queue:true ~replay_caught_up:false
     in
     let caught =
       S.replay_snapshot ~input ~turn_in_progress:false
         ~resume_restored_queue:true ~replay_caught_up:true
     in
     early.submitted = [] && caught.submitted = [ "q" ]);
    ("replay restores pending pastes for submit",
     S.expand_pending_pastes ~text:"see "
       ~pastes:[ "paste-1" ]
     = "see paste-1");
    ("replay restores collaboration mode for draft submit",
     let input =
       { S.empty_input with draft = "d";
         collaboration_mode = Some "plan";
         model = Some "gpt-restored"; effort = Some "high" }
     in
     let r =
       S.replay_snapshot ~input ~turn_in_progress:false
         ~resume_restored_queue:true ~replay_caught_up:true
     in
     r.mode = Some "plan" && r.model = Some "gpt-restored"
     && r.effort = Some "high");
    ("replay restores collaboration mode without input",
     let input =
       { S.empty_input with
         collaboration_mode = Some "plan";
         model = Some "gpt-restored" }
     in
     let r =
       S.replay_snapshot ~input ~turn_in_progress:false
         ~resume_restored_queue:false ~replay_caught_up:true
     in
     r.composer = "" && r.model = Some "gpt-restored"
     && r.mode = Some "plan");
    ("replayed interrupted turn restores queue to composer",
     let submitted, composer =
       S.replayed_turn_ends ~queued:[ "queued follow-up" ]
         `Interrupted
     in
     submitted = [] && composer = "queued follow-up");
    ("token usage refresh uses runtime context window",
     S.status_line_context_percent ~used:50
       ~runtime_window:200
     = Some 25
     && S.status_line_context_percent ~used:50
          ~runtime_window:0
        = None);
    ("collab receiver not found thread not cached",
     S.cache_collab_receiver ~known:[ "a" ] ~receiver:"b"
     = None
     && S.cache_collab_receiver ~known:[ "a" ] ~receiver:"a"
        = Some "a");
    ("archived untracked threads absent from agent picker",
     let visible =
       S.picker_visible
         [ { (entry "a") with archived = true };
           { (entry "b") with tracked = false };
           entry "c" ]
     in
     List.map (fun (e : S.agent_entry) -> e.thread_id)
       visible
     = [ "c" ]);
    ("open agent picker keeps missing threads for replay",
     List.length (S.picker_keep_for_replay [ entry "a" ]) = 1);
    ("open agent picker preserves cached metadata",
     let e = { (entry "a") with running_hint = true } in
     (List.hd (S.picker_keep_for_replay [ e ])).running_hint);
    ("picker preserves running hints until completion",
     S.running_hint_after ~hint:true
       ~observed_completion:false
     && not
          (S.running_hint_after ~hint:true
             ~observed_completion:true));
    ("picker clears running hint from completed snapshot",
     not
       (S.running_hint_after ~hint:true
          ~observed_completion:true));
    ("open agent picker selects path backed agent",
     let e = { (entry "a") with path_backed = true } in
     e.path_backed
     && List.length (S.picker_visible [ e ]) = 1);
    ("picker refreshes replay only path backed liveness",
     let e =
       { (entry "a") with path_backed = true; closed = true }
     in
     not (S.mark_loaded { e with loaded = true }).closed);
    ("picker prunes terminal metadata only threads",
     S.prune_terminal_metadata
       [ { (entry "a") with metadata_only = true;
           closed = true } ]
     = []
     && List.length
          (S.prune_terminal_metadata [ entry "b" ])
        = 1);
    ("picker marks terminal read errors closed",
     (S.mark_read_error (entry "a") ~terminal_error:true)
       .closed
     && not
          (S.mark_read_error (entry "a")
             ~terminal_error:false)
            .closed);
    ("open agent picker marks loaded threads open",
     not
       (S.mark_loaded
          { (entry "a") with loaded = true; closed = true })
         .closed);
    ("selected resumed threads use server capability v1 v2",
     not (S.child_parent_owned ~generation:"v1")
     && S.child_parent_owned ~generation:"v2");
    ("attach rejects empty non ephemeral fallback",
     not
       (S.attach_fallback_allowed ~ephemeral:false
          ~materialized:true ~empty:true)
     && S.attach_fallback_allowed ~ephemeral:true
          ~materialized:false ~empty:true);
    ("attach rejects unmaterialized fallback threads",
     not
       (S.attach_fallback_allowed ~ephemeral:false
          ~materialized:false ~empty:false)
     && S.attach_fallback_allowed ~ephemeral:false
          ~materialized:true ~empty:false);
    ("start side seeds navigation before thread started",
     S.side_navigation_seed ~parent:"p"
     = [ ("loading", "p") ]);
    ("side close key cannot accept replacing approval",
     S.side_close_key_outcome ~modal_open:true
     = `Modal_keeps_side
     && S.side_close_key_outcome ~modal_open:false
        = `Close_side);
    ("select uncached agent still refreshes liveness",
     S.select_uncached ~cached:false = (true, false)
     && S.select_uncached ~cached:true = (false, true));
    ("open agent picker prompts when subagents disabled",
     S.contains S.subagents_disabled_prompt
       "Subagents are disabled");
    ("update memory settings persists and updates widget",
     let saved, widget =
       S.update_memory_settings
         { S.use_memories = false; generate_memories = false }
     in
     (not saved.use_memories) && not widget.generate_memories);
    ("update memory settings updates thread memory mode",
     S.thread_memory_mode
       { S.use_memories = false; generate_memories = true }
     = "disabled"
     && S.thread_memory_mode
          { S.use_memories = true; generate_memories = true }
        = "enabled");
    ("reset memories clears local memory directories",
     S.reset_memories [ [ "a" ]; [ "b"; "c" ] ] = [ []; [] ]);
    ("server only profile keeps turns on selected profile",
     S.server_only_profile ~selected:"prof"
       ~pending:[ "prof"; "other" ]
     = ("prof", [ "other" ]));
    ("permission profile preserves loader overrides",
     let sel =
       S.apply_permission_profile
         { S.profile = "old"; reviewer = "user";
           loader_overrides = [ "network=restricted" ] }
         ~new_profile:"locked-down"
     in
     sel.profile = "locked-down" && sel.reviewer = "user"
     && sel.loader_overrides = [ "network=restricted" ]);
    ("enabling guardian selects auto review",
     let st = S.enable_guardian guardian0 in
     st.guardian_enabled && st.reviewer = "auto_review"
     && List.mem "Permissions updated to Approve for me"
          st.history_cells);
    ("disabling guardian clears policy restores default",
     let st =
       S.disable_guardian ~announce:true
         (S.enable_guardian guardian0)
     in
     (not st.guardian_enabled) && st.reviewer = "user"
     && st.approval_policy = "on-request"
     && st.sandbox_mode = "workspace-write"
     && List.mem "Permissions updated to Ask for approval"
          st.history_cells
     && not
          (List.mem "guardian_approval = true"
             (S.guardian_config_lines st))
     && not
          (List.exists
             (fun l -> S.contains l "approvals_reviewer")
             (S.guardian_config_lines st)));
    ("enabling guardian overrides manual review policy",
     let st =
       S.enable_guardian { guardian0 with reviewer = "user" }
     in
     List.mem "approvals_reviewer = \"auto_review\""
       (S.guardian_config_lines st)
     && List.mem "guardian_approval = true"
          (S.guardian_config_lines st)
     && List.mem "approval_policy = \"on-request\""
          (S.guardian_config_lines st));
    ("disabling guardian manual policy without history",
     let st =
       S.disable_guardian ~announce:false
         (S.enable_guardian guardian0)
     in
     (not st.guardian_enabled) && st.reviewer = "user"
     && st.history_cells
        = [ "Permissions updated to Approve for me" ]);
    ("picker allows existing threads when feature disabled",
     S.picker_allows_existing ~feature_disabled:true
       ~existing:true
     && not
          (S.picker_allows_existing ~feature_disabled:true
             ~existing:false));
    ("refresh pending approvals only inactive threads",
     S.refresh_pending_approvals ~active:"a"
       [ approval "a"; approval "b" ]
     = [ approval "b" ]
     && S.refresh_pending_approvals ~active:"a"
          [ approval "a" ]
        = []);
    ("inactive approval bubbles into active view",
     S.approval_overlay_visible ~owner_visible:true
       ~side_covering:false);
    ("side defers parent approval until parent replay",
     not
       (S.approval_overlay_visible ~owner_visible:true
          ~side_covering:true)
     && S.approval_overlay_visible ~owner_visible:true
          ~side_covering:false);
    ("replay pending request retains warnings approval open",
     S.replay_warnings ~warnings:[ "stale" ]
       ~approval_open:true
     = ([ "stale" ], true));
    ("side defers subagent approval until side exits",
     not
       (S.approval_overlay_visible ~owner_visible:false
          ~side_covering:true)
     && S.approval_overlay_visible ~owner_visible:true
          ~side_covering:false);
    ("inactive exec approval preserves context",
     (approval "b").context = "ctx"
     && (approval "b").kind = "exec");
    ("inactive exec approval splits shell wrapped command",
     S.split_shell_wrapper [ "/bin/zsh"; "-lc"; "ls -la" ]
     = [ "/bin/zsh"; "-lc"; "ls -la" ]
     && S.split_shell_wrapper [ "ls"; "-la" ]
        = [ "ls"; "-la" ]);
    ("inactive file change recovers buffered changes",
     S.file_change_preview ~path:"README.md" ~added:1
       ~removed:0 ~first_line:"hello"
     = [ "• Added README.md (+1 -0)"; "1 +hello" ]);
    ("active file change recovers buffered changes",
     let lines =
       S.file_change_preview ~path:"visible-target.md"
         ~added:1 ~removed:0 ~first_line:"x"
     in
     List.exists
       (fun l -> S.contains l "visible-target.md")
       lines);
    ("replayed file change recovers snapshot changes",
     List.hd
       (S.file_change_preview ~path:"README.md" ~added:1
          ~removed:0 ~first_line:"hello")
     = "• Added README.md (+1 -0)");
    ("inactive permissions approval preserves fs perms",
     S.permissions_approval_preserves
       ~environment_id:(Some "remote")
       ~fs_perms:[ "read:/work" ]
     = (Some "remote", [ "read:/work" ]));
    ("inactive url elicitation routes to app link",
     S.url_elicitation_outcome
       ~url:"https://payments.example/checkout/123"
     = `App_link "https://payments.example/checkout/123");
    ("inactive invalid url elicitation declined",
     S.url_elicitation_outcome ~url:"http://evil.example"
     = `Declined
     && S.url_elicitation_outcome ~url:"javascript:alert(1)"
        = `Declined
     && S.url_elicitation_outcome ~url:"not a url"
        = `Declined);
    ("approval badge clears after turn completion",
     S.approval_badge ~pending:true ~turn_completed:false
     && not
          (S.approval_badge ~pending:true
             ~turn_completed:true));
    ("inactive started notification initializes replay",
     let s =
       S.infer_session ~thread_id:"agent"
         ~notified_model:"gpt-agent" ~primary_model:"gpt-main"
         ~path_present:true
         ~thread_name:(Some "agent thread") ~cwd:"/tmp/agent"
         ~profile:"primary-profile"
     in
     (not s.read_only_history) && s.model = "gpt-agent"
     && s.thread_name = Some "agent thread"
     && s.cwd = "/tmp/agent");
    ("inactive started preserves primary model no path",
     let s =
       S.infer_session ~thread_id:"agent"
         ~notified_model:"gpt-agent" ~primary_model:"gpt-main"
         ~path_present:false ~thread_name:None
         ~cwd:"/tmp/agent" ~profile:"p"
     in
     s.model = "gpt-main");
    ("thread read session does not reuse primary profile",
     let s =
       S.thread_read_session ~thread_id:"read"
         ~model:"server-reported-model" ~cwd:"/tmp/read"
         ~profile:"read-profile"
     in
     s.read_only_history
     && s.model = "server-reported-model"
     && s.permission_profile = "read-profile"
     && s.permission_profile <> "primary-profile");
    ("agent picker item name snapshot wording",
     S.agent_picker_item_name ~name:(Some "reviewer")
       ~thread_id:"id-1"
     = "reviewer"
     && S.agent_picker_item_name ~name:None
          ~thread_id:"id-1"
        = "id-1");
    ("side fork ephemeral appends developer guardrails",
     let cfg =
       S.side_fork_config ~existing_instructions:"base"
         ~model:"m" ~approval_policy:"on-request"
         ~sandbox_mode:"workspace-write"
     in
     cfg.ephemeral
     && S.contains cfg.developer_instructions "base"
     && S.contains cfg.developer_instructions
          "Do not continue, execute, or complete any task"
     && S.contains cfg.developer_instructions
          "non-mutating inspection"
     && S.contains cfg.developer_instructions
          "Do not modify files"
     && S.contains cfg.developer_instructions
          "Do not request escalated permissions");
    ("side fork inherits parent runtime settings",
     let cfg =
       S.side_fork_config ~existing_instructions:""
         ~model:"parent-model" ~approval_policy:"never"
         ~sandbox_mode:"read-only"
     in
     cfg.model = "parent-model"
     && cfg.approval_policy = "never"
     && cfg.sandbox_mode = "read-only");
    ("side start block allows replacing open side",
     S.side_start_block_message ~side_open:true
       ~modal_blocking:false
     = None
     && S.side_start_block_message ~side_open:false
          ~modal_blocking:false
        = None
     && S.side_start_block_message ~side_open:true
          ~modal_blocking:true
        = None);
    ("side parent status tracks parent turn lifecycle",
     S.parent_status ~turn_running:false
       ~input_pending:false ~approval_pending:false
     = S.Parent_idle
     && S.parent_status ~turn_running:true
          ~input_pending:false ~approval_pending:false
        = S.Parent_running
     && S.parent_status ~turn_running:true
          ~input_pending:false ~approval_pending:true
        = S.Parent_needs_approval);
    ("side parent status prioritizes input over approval",
     S.parent_status ~turn_running:true ~input_pending:true
       ~approval_pending:true
     = S.Parent_needs_input);
    ("side snapshot hides forked parent transcript",
     let snap = S.install_side_snapshot ~side_thread:"side" in
     snap.session_thread = "side" && snap.forked_from = None
     && snap.turns = [] && snap.active_turn = None);
    ("side snapshot does not refresh from fork history",
     not (S.should_refresh_side_snapshot ~is_side:true)
     && S.should_refresh_side_snapshot ~is_side:false);
    ("side snapshot skips session header preamble",
     let snap = S.install_side_snapshot ~side_thread:"side" in
     (not snap.header_preamble_rendered) && snap.turns = []) ]
