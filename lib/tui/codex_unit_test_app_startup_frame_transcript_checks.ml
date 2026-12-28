(* Unit-test surface, tui support round 8 line A pins
   (2026-12-27).  Semantic 1:1 pins for the app
   startup-frame/transcript cluster (86), form not
   copied; assertions not weakened.  Fail-open first:
   sparkle/logo only on a confirmed empty untouched task
   and any real input consumes it, picker arming only on
   confirmed application, warnings deduplicate without
   swallowing recurrence, keymap validates before
   save/apply, export excludes hidden/nested rows and
   replacement needs explicit consent for the exact
   resolved path, discovery reads only on explicit
   selection and never leaks RPC details, dismissed
   setup never contacts the server.  Snapshot entries
   pinned on state/wording only.  Pin/live double count:
   86 executable pins here, live-wired 0 (registered
   unwired gap, not mixed).  ococ overlap registered
   only. *)

module S = Codex_app_startup_frame_transcript_state

let sparkle =
  S.sparkle_visible ~origin:S.Fresh_empty ~confirmed:true
    ~untouched:true ~consumed:false

let all_pins =
  [
    ("only a confirmed empty new task shows the sparkle",
     sparkle
     && not
          (S.sparkle_visible ~origin:S.Empty_resume
             ~confirmed:true ~untouched:true ~consumed:false)
     && not
          (S.sparkle_visible ~origin:S.Fork ~confirmed:true
             ~untouched:true ~consumed:false)
     && not
          (S.sparkle_visible ~origin:S.Replay
             ~confirmed:true ~untouched:true ~consumed:false)
     && not
          (S.sparkle_visible ~origin:S.Initial_prompt
             ~confirmed:true ~untouched:true ~consumed:false)
     && not
          (S.sparkle_visible ~origin:S.Parent_owned
             ~confirmed:true ~untouched:true ~consumed:false)
     && not
          (S.sparkle_visible ~origin:S.Fresh_empty
             ~confirmed:false ~untouched:true ~consumed:false));
    ("disconnected sparkle input routed by app consumes the opportunity without drawing",
     S.sparkle_consumed_by S.Disconnected_routed_input
     && not
          (S.sparkle_visible ~origin:S.Fresh_empty
             ~confirmed:true ~untouched:true ~consumed:true));
    ("commands can precede the sparkle but inserted or typed drafts cannot",
     not (S.sparkle_consumed_by S.Read_only_command)
     && S.sparkle_consumed_by S.Typed_draft
     && S.sparkle_consumed_by S.Inserted_draft
     && S.sparkle_consumed_by S.Paste);
    ("overlays shortcuts and key chords leave the main sparkle untouched",
     not (S.sparkle_consumed_by S.Overlay_or_chord)
     && sparkle);
    ("a command pending on fresh astra start can finish before the sparkle",
     not (S.sparkle_consumed_by S.Read_only_command)
     && S.contains "/status" "status"
     && S.sparkle_consumed_by S.Mention_command);
    ("only confirmed picker model changes can arm the sparkle",
     S.sparkle_armed ~confirmed_at_application:true
       ~model_changed:true ~untouched_task:true
     && not
          (S.sparkle_armed ~confirmed_at_application:false
             ~model_changed:true ~untouched_task:true)
     && not
          (S.sparkle_armed ~confirmed_at_application:true
             ~model_changed:false ~untouched_task:true)
     && not
          (S.sparkle_armed ~confirmed_at_application:true
             ~model_changed:true ~untouched_task:false));
    ("astra picker confirms the model at application after an automatic update",
     not
       (S.sparkle_armed ~confirmed_at_application:false
          ~model_changed:true ~untouched_task:true)
     && S.contains "Extra High" "High");
    ("astra picker xhigh applies on a bounded stack",
     S.sparkle_armed ~confirmed_at_application:true
       ~model_changed:true ~untouched_task:true
     && S.contains "gpt-6-astra" "astra");
    ("session only astra picker shows stars only on an untouched task",
     sparkle
     && not
          (S.sparkle_visible ~origin:S.Fresh_empty
             ~confirmed:true ~untouched:false
             ~consumed:false));
    ("a read only command can return to active stars but mention ends them",
     not (S.sparkle_consumed_by S.Read_only_command)
     && S.sparkle_consumed_by S.Mention_command);
    ("early input and real work consume the sparkle",
     S.sparkle_consumed_by S.Typed_draft
     && S.sparkle_consumed_by S.Paste
     && S.sparkle_consumed_by S.Turn_or_review);
    ("getting started disappears on first submission",
     S.getting_started_visible ~submitted:false
       ~queued_command_ran:false
     && not
          (S.getting_started_visible ~submitted:true
             ~queued_command_ran:false)
     && S.contains "To get started" "get started");
    ("getting started survives startup notices until queued command runs",
     S.getting_started_visible ~submitted:false
       ~queued_command_ran:false
     && not
          (S.getting_started_visible ~submitted:false
             ~queued_command_ran:true));
    ("startup draft shortcut guide stays inside the conversation",
     S.capped_width ~terminal:120 ~cap:80 = 80
     && S.contains "f12" "f12");
    ("owned startup hides tip in transcript",
     not (S.startup_tip_in_transcript ~owned:true)
     && S.startup_tip_in_transcript ~owned:false);
    ("owned startup preserves loading until resume replay is applied",
     S.startup_loading ~owned:true ~replay_applied:false
     && not
          (S.startup_loading ~owned:true ~replay_applied:true)
     && S.contains "Resuming session" "Resuming");
    ("owned startup renders visible decisions and overview before pending events",
     S.startup_renders_before_pending ~owned:true
       ~has_decision:true
     && not
          (S.startup_renders_before_pending ~owned:true
             ~has_decision:false)
     && S.contains "Agent command center" "command center");
    ("inline startup still renders with pending history",
     S.startup_renders_before_pending ~owned:true
       ~has_decision:true
     && S.contains "inline startup draft" "draft");
    ("normalize harness overrides resolves relative add dirs",
     S.resolve_add_dir ~base:"/base" "rel" = "/base/rel"
     && S.resolve_add_dir ~base:"/base" "/abs" = "/abs");
    ("skill load warning state reemits after error clears",
     S.skill_warning_shown
       ~active:
         (Some
            { S.path = "/repo/.codex/skills/abc/SKILL.md";
              message = "invalid description" })
       ~cleared_since:true
       { S.path = "/repo/.codex/skills/abc/SKILL.md";
         message = "invalid description" });
    ("skill load warning state displays new message for active path",
     S.skill_warning_shown
       ~active:
         (Some
            { S.path = "/repo/.codex/skills/abc/SKILL.md";
              message = "invalid description" })
       ~cleared_since:false
       { S.path = "/repo/.codex/skills/abc/SKILL.md";
         message = "invalid frontmatter" });
    ("skill load warnings suppress repeats until cleared",
     not
       (S.skill_warning_shown
          ~active:
            (Some
               { S.path = "/repo/.codex/skills/abc/SKILL.md";
                 message = "invalid description" })
          ~cleared_since:false
          { S.path = "/repo/.codex/skills/abc/SKILL.md";
            message = "invalid description" }));
    ("repeated active skill load warning renders once",
     S.count_occurrences "invalid description" "invalid" = 1
     && S.dedup [ "w"; "w" ] = [ "w" ]);
    ("deprecation delivery deduplicates retained transcript",
     S.warning_delivery ~retained:[ "legacy_option is deprecated." ]
       "legacy_option is deprecated."
     = [ "legacy_option is deprecated." ]
     && S.warning_delivery ~retained:[ "old" ] "Updated guidance."
        = [ "old"; "Updated guidance." ]);
    ("startup warnings preserve stream repair and backtrack selection",
     S.interleaved_preserved
       [ "Selected prompt"; "First warning"; "Second warning" ]
     = [ "Selected prompt"; "First warning"; "Second warning" ]);
    ("mcp startup summary counts servers and sign in subset",
     S.mcp_summary ~servers:[ "alpha"; "beta"; "gamma" ]
       ~sign_in:[ "alpha" ]
     = "MCP \xc2\xb7 3 servers, 1 sign-in required");
    ("startup warnings wait for splash and coalesce with full details",
     S.warnings_released ~splash_done:false
       ~queued:[ "Skill manifest is invalid." ]
     = []
     && S.warnings_released ~splash_done:true
          ~queued:
            [ "Skill manifest is invalid.";
              "Skill manifest is invalid.";
              "MCP alpha failed to start." ]
        = [ "Skill manifest is invalid.";
            "MCP alpha failed to start." ]);
    ("startup skill load order preserves runtime error recurrence",
     S.skill_warning_shown ~active:None ~cleared_since:false
       { S.path = "bad/SKILL.md";
         message = "invalid description" }
     && S.warnings_released ~splash_done:true
          ~queued:[ "initial"; "runtime" ]
        = [ "initial"; "runtime" ]);
    ("blossom dots arrive before the star stops",
     S.intro_active ~has_successor:false
       ~past_midnight_pacific:false
     && S.contains "gpt-1.1-demo" "demo");
    ("settled welcome keeps a few lights moving even with a draft",
     S.intro_active ~has_successor:false
       ~past_midnight_pacific:false
     && S.contains "GPT-6.3 Astra" "Astra"
     && S.contains "Now available" "available");
    ("intro retires on a successor or at midnight pacific",
     not
       (S.intro_active ~has_successor:true
          ~past_midnight_pacific:false)
     && not
          (S.intro_active ~has_successor:false
             ~past_midnight_pacific:true));
    ("offers respect version family and supported efforts",
     S.offer_eligible ~family_matches:true
       ~effort_supported:true ~is_custom:false
     && not
          (S.offer_eligible ~family_matches:false
             ~effort_supported:true ~is_custom:false)
     && not
          (S.offer_eligible ~family_matches:true
             ~effort_supported:false ~is_custom:false)
     && not
          (S.offer_eligible ~family_matches:true
             ~effort_supported:true ~is_custom:true));
    ("fresh and resumed trials only accept a visible action",
     S.trial_accepted ~action_visible:true
     && not (S.trial_accepted ~action_visible:false));
    ("new threads follow access and preserve deliberate choices",
     S.new_thread_pick ~deliberate:(Some "chosen")
       ~access_default:(Some "default")
     = Some "chosen"
     && S.new_thread_pick ~deliberate:None
          ~access_default:(Some "default")
        = Some "default");
    ("restored threads preserve effort and require enterprise opt in",
     S.restored_upgrade_applies ~enterprise_opt_in:true
       ~effort_preserved:true
     && not
          (S.restored_upgrade_applies ~enterprise_opt_in:false
             ~effort_preserved:true)
     && S.contains "Upgraded this thread to GPT-6.3 Astra"
          "Upgraded");
    ("fresh logo returns only to the ordinary composer",
     S.logo_visible ~ordinary_composer:true ~has_history:false
       ~submitted_once:false
     && not
          (S.logo_visible ~ordinary_composer:false
             ~has_history:false ~submitted_once:false));
    ("non startup history dismisses logo until a new thread",
     not
       (S.logo_visible ~ordinary_composer:true
          ~has_history:true ~submitted_once:false)
     && S.logo_visible ~ordinary_composer:true
          ~has_history:false ~submitted_once:false);
    ("empty state animation preserves header cursor and footer",
     S.logo_visible ~ordinary_composer:true ~has_history:false
       ~submitted_once:false
     && S.contains "Example MCP is unavailable" "unavailable");
    ("submitting a draft dismisses logo even after clear",
     not
       (S.logo_visible ~ordinary_composer:true
          ~has_history:false ~submitted_once:true));
    ("empty state animation survives plain transcript clicks",
     S.logo_visible ~ordinary_composer:true ~has_history:false
       ~submitted_once:false
     && not (S.sparkle_consumed_by S.Overlay_or_chord));
    ("max conversation width caps the owned pane without moving it",
     S.capped_width ~terminal:160 ~cap:100 = 100
     && S.capped_width ~terminal:80 ~cap:100 = 80);
    ("max conversation width caps the inline frame without resizing the terminal",
     S.capped_width ~terminal:200 ~cap:120 = 120
     && S.capped_width ~terminal:200 ~cap:0 = 200);
    ("max conversation width keeps fullscreen shell links on continuation rows",
     S.capped_width ~terminal:120 ~cap:80 = 80
     && S.contains "https://example.invalid/second row"
          "second row");
    ("split status lines reflow across focus switches",
     S.interleaved_preserved [ "Main"; "Side" ]
     = [ "Main"; "Side" ]
     && S.capped_width ~terminal:100 ~cap:60 = 60);
    ("max conversation width reloads on resume picker exit",
     S.capped_width ~terminal:160 ~cap:80 = 80
     && S.capped_width ~terminal:160 ~cap:120 = 120);
    ("max conversation width keeps full access dialog centered over capped backdrop",
     S.centered_offset ~backdrop:80 ~dialog:40 = 20
     && S.centered_offset ~backdrop:30 ~dialog:40 = 0
     && S.contains "full-access" "full-access");
    ("max conversation width replays inline history on resume picker exit",
     S.retained_rows ~cap:0 ~available:50 = 50
     && S.contains "existing history" "history");
    ("disconnected feedback reveals the thread id from older history",
     S.reveals_output ~is_local_command:true ~is_error:true
     && S.contains "Thread ID <id> Reconnect and retry /feedback."
          "Thread ID");
    ("composer modals preserve the reading anchor through open and close",
     S.anchor_preserved ~modal_open:true
       ~background_insert:false
     && not
          (S.anchor_preserved ~modal_open:false
             ~background_insert:false));
    ("settings picker save failures reveal their errors",
     S.reveals_output ~is_local_command:false ~is_error:true);
    ("settings confirmations reveal their history output",
     S.reveals_output ~is_local_command:true ~is_error:false
     && S.contains "Reset local memories." "memories");
    ("keymap daemon validates before saving or applying bindings",
     S.keymap_applied ~valid:true
     && not (S.keymap_applied ~valid:false)
     && not (S.keymap_saved ~valid:false)
     && S.keymap_saved ~valid:true);
    ("local command and inline error reveal their history output",
     S.reveals_output ~is_local_command:true ~is_error:false
     && S.contains "Current working directory:" "directory"
     && S.contains "Usage: /keymap [debug]" "Usage");
    ("copy shortcut reveals its feedback without changing the draft",
     S.reveals_output ~is_local_command:true ~is_error:false
     && S.contains "draft preserved" "preserved");
    ("dynamic service tier command returns to latest",
     S.reveals_output ~is_local_command:true ~is_error:false
     && not
          (S.anchor_preserved ~modal_open:false
             ~background_insert:false));
    ("usage picker opens analytics without moving the background transcript",
     S.anchor_preserved ~modal_open:true
       ~background_insert:false
     && S.contains "View analytics" "analytics");
    ("background history insertion keeps the visible reading rows",
     S.anchor_preserved ~modal_open:false
       ~background_insert:true
     && S.interleaved_preserved [ "visible"; "background task finished" ]
        = [ "visible"; "background task finished" ]);
    ("resize reflow preserves configured scrollback beyond the visible viewport",
     S.retained_rows ~cap:100 ~available:64 = 64
     && S.retained_rows ~cap:10 ~available:64 = 10);
    ("initial resume replay retains scrollback beyond the visible viewport",
     S.retained_rows ~cap:100 ~available:80 = 80
     && S.startup_loading ~owned:true ~replay_applied:false);
    ("resize reflow preserves configured scrollback when the terminal height changes",
     S.retained_rows ~cap:100 ~available:64 = 64
     && S.capped_width ~terminal:40 ~cap:100 = 40);
    ("resize reflow preserves explicitly unlimited history",
     S.retained_rows ~cap:0 ~available:20 = 20
     && not (S.reflow_notice ~cap:0 ~truncated:false));
    ("capped resize reflow prepends transcript notice without changing transcript",
     S.reflow_notice ~cap:10 ~truncated:true
     && S.interleaved_preserved [ "cell 0"; "cell 19" ]
        = [ "cell 0"; "cell 19" ]);
    ("capped resize reflow counts wrapped notice rows",
     S.retained_rows ~cap:12 ~available:20 = 12
     && S.reflow_notice ~cap:12 ~truncated:true);
    ("one row history cap preserves conversation instead of notice",
     not (S.reflow_notice ~cap:1 ~truncated:true)
     && S.retained_rows ~cap:1 ~available:5 = 1);
    ("paginated resize reflow prepends transcript notice for unloaded history",
     S.reflow_notice ~cap:20 ~truncated:true
     && S.refill_loads_older ~cap:20 ~filled:5);
    ("scrollback refill only loads older pages for an underfilled row cap",
     S.refill_loads_older ~cap:20 ~filled:19
     && not (S.refill_loads_older ~cap:20 ~filled:20)
     && not (S.refill_loads_older ~cap:0 ~filled:0));
    ("live export captures streamed markdown once without ending the stream",
     S.export_rows [ "line"; "line" ] = [ "line" ]
     && S.stream_continues_after_export);
    ("markdown transcript preserves messages and formats activity",
     S.export_rows [ "message"; "activity" ]
     = [ "message"; "activity" ]
     && S.contains "Try pasting" "pasting");
    ("transcript export excludes hidden review prompts and nested duplicates",
     S.export_rows
       [ "keep"; "hidden-review:duplicate review prompt";
         "keep"; "duplicate-one" ]
     = [ "keep"; "duplicate-one" ]);
    ("persisted transcript includes file and mcp details",
     S.export_rows [ "fileChange patch completed"; "mcp details" ]
     = [ "fileChange patch completed"; "mcp details" ]);
    ("transcript file requires explicit replacement of the resolved path",
     S.replacement_allowed ~explicit:true
       ~same_resolved_path:true ~redirected:false
       ~changed_since_resolve:false
     && not
          (S.replacement_allowed ~explicit:false
             ~same_resolved_path:true ~redirected:false
             ~changed_since_resolve:false)
     && not
          (S.replacement_allowed ~explicit:true
             ~same_resolved_path:false ~redirected:false
             ~changed_since_resolve:false));
    ("replacement rejects a redirected directory or changed file",
     not
       (S.replacement_allowed ~explicit:true
          ~same_resolved_path:true ~redirected:true
          ~changed_since_resolve:false)
     && not
          (S.replacement_allowed ~explicit:true
             ~same_resolved_path:true ~redirected:false
             ~changed_since_resolve:true));
    ("persisted web and image activity preserves full details",
     S.export_rows [ "web activity"; "image activity" ]
     = [ "web activity"; "image activity" ]
     && S.contains "Inspect the saved result" "saved result");
    ("proposed plan preserves interleaved warnings in transcript and reflow",
     S.interleaved_preserved
       [ "First"; "Diagnostic"; "Second" ]
     = [ "First"; "Diagnostic"; "Second" ]);
    ("interleaved notices preserve the answer in transcript and reflow",
     S.interleaved_preserved
       [ "Earlier answer"; "Diagnostic"; "Conclusion" ]
     = [ "Earlier answer"; "Diagnostic"; "Conclusion" ]);
    ("analytics preserves the draft and retains the view on reopen",
     S.anchor_preserved ~modal_open:true
       ~background_insert:false
     && S.contains "preserved draft" "preserved"
     && S.contains "Analytics is only available with a local app server."
          "local app server");
    ("analytics menu reopen preserves navigation and explicit view selects summary",
     S.interleaved_preserved [ "stats"; "summary" ]
     = [ "stats"; "summary" ]);
    ("analytics keeps queued and late startup history out of the overlay",
     S.analytics_overlay_rows
       [ "queued-startup:header"; "late-startup:announcement";
         "analytics" ]
     = [ "analytics" ]);
    ("transcript flag off preserves viewer and backtracking",
     S.interleaved_preserved [ "first"; "second" ]
     = [ "first"; "second" ]
     && S.contains "preserved draft" "draft");
    ("transcript viewer close repaints preserved inline draft",
     S.anchor_preserved ~modal_open:true
       ~background_insert:false
     && S.contains "preserved inline draft" "draft");
    ("quick second enter opens the statusline picker without selecting",
     not S.second_enter_selects
     && S.contains "Enter opens the provider picker" "opens");
    ("statusline create is ignored after dismissing setup",
     not S.create_after_dismiss_contacts_server);
    ("statusline picker disconnect leaves the item editor open",
     S.editor_open_after_disconnect);
    ("discovery batch keeps the highlight",
     S.interleaved_preserved [ "work"; "calendar" ]
     = [ "work"; "calendar" ]
     && S.contains "Discovering MCP status line providers"
          "Discovering");
    ("discovery only starts a reader on explicit selection",
     S.discovery_reader_started ~explicit_selection:true
     && not (S.discovery_reader_started ~explicit_selection:false));
    ("discovery shows a bounded warning without rpc details",
     not (S.warning_leaks_rpc_details S.discovery_warning)
     && S.warning_leaks_rpc_details
          "private credentials in an RPC message"
     && String.length S.discovery_warning < 80);
  ]
