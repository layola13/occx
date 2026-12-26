(* Unit-test surface, sixth expansion pins (tui line,
   2026-12-26).  Semantic 1:1 pins for chatwidget
   slash_commands + permissions main-path tests, form not
   copied; assertions not weakened.  Fail-open first:
   disabled pets / side / review / task-blocked dispatch,
   parent-owned compact, unknown/disabled/auto-review
   permission rejection, full-access confirmation,
   diff-profile workspace matching.  Snapshot/render
   entries pinned on state/wording assertion only.
   Windows sandbox arms are census-blocked, not pinned.
   ococ overlap registered only; no replacement. *)

module S = Codex_chatwidget_slash_permission_state
module G = Codex_slash_command_gating

let cmd name =
  match Codex_slash.of_string name with
  | Some c -> c
  | None -> failwith ("unknown command " ^ name)

let gate ?(pets = true) ?(side = false) ?(task = S.idle_task) source name =
  S.dispatch_gate
    { S.task; pets_enabled = pets; side_conversation = side }
    source (cmd name)

let running =
  { S.idle_task with agent_turn_running = true;
    turn_running_or_admitted = true; task_running = true }

let all_flags = G.all_enabled_flags

let queued ?(persistent_action = false) ?(persistent_available = true)
    ?(plan_active = false) ?(flags = all_flags) ?(tiers = [])
    ?(drain_ctx = S.idle_drain) text =
  S.queued_slash_submit ~persistent_action ~persistent_available
    ~plan_active ~drain_ctx flags tiers text

let profiles =
  [ { S.profile_id = ":read-only"; allowed = true };
    { S.profile_id = ":workspace"; allowed = true };
    { S.profile_id = ":danger-full-access"; allowed = true };
    { S.profile_id = "locked-down"; allowed = true };
    { S.profile_id = "server-only"; allowed = true } ]

let select ?(guardian = true) ?(disabled = fun _ -> None)
    ?(policy = None) ?(reviewer = None) id =
  S.try_select_permission_profile ~guardian_enabled:guardian ~profiles
    ~disabled ~requested_policy:policy ~requested_reviewer:reviewer id

let workspace =
  { S.is_local_daemon = true; has_default_environment = true;
    thread_settings_confirmed = true; read_only_history = false;
    environment_is_server_local = true; cwd_is_only_root = true;
    environment_cwd_is_session_cwd = true; has_thread = true;
    session_roots_are_session_cwd_only = true;
    session_flags_permission_keys = false;
    active_profile_id = Some "project"; profile_disabled = false;
    config_server_applied = true; application_network_enabled = false }

let shape =
  { S.managed = true; disabled = false; writable_roots_empty = false;
    cwd_writable = true; full_disk_write = false;
    network_matches_preset = true }

let all_pins =
  [ (* ---- slash dispatch gates / queued drain ---- *)
    ("queued unknown slash reports error when dequeued",
     queued "/nope" = S.Queued_unrecognized "nope"
     && S.unrecognized_message "nope"
        = "Unrecognized command '/nope'. Type \"/\" for a list of \
           supported commands.");
    ("queued slash with path name submits literal",
     queued "/foo/bar baz" = S.Queued_literal "/foo/bar baz"
     && queued "hello" = S.Queued_literal "hello");
    ("queued persistent unavailable errors and continues",
     queued ~persistent_action:true ~persistent_available:false "/goal x"
     = S.Queued_persistent_unavailable);
    ("queued bare resume stops drain picker resumes queue",
     match queued "/resume" with
     | S.Queued_dispatch_bare (c, S.Drain_stop) ->
         c.Codex_slash.variant = "Resume"
     | _ -> false);
    ("queued plan active continues drain",
     match queued ~plan_active:true "/plan" with
     | S.Queued_dispatch_bare (_, S.Drain_continue) -> true
     | _ -> false);
    ("queued status copy raw continue drain",
     List.for_all
       (fun name ->
         S.queued_drain_result S.idle_drain (cmd name)
         = S.Drain_continue)
       [ "status"; "copy"; "raw"; "pwd"; "usage"; "mcp"; "rename";
         "recap"; "stop" ]);
    ("queued modal picker commands stop drain",
     List.for_all
       (fun name ->
         S.queued_drain_result S.idle_drain (cmd name) = S.Drain_stop)
       [ "model"; "permissions"; "new"; "clear"; "fork"; "compact";
         "review"; "quit"; "logout"; "pets"; "archive"; "delete" ]);
    ("queued drain stops while pending or modal except status view",
     S.queued_drain_result
       { S.idle_drain with pending_or_running = true } (cmd "status")
     = S.Drain_stop
     && S.queued_drain_result
          { S.idle_drain with modal_or_popup_active = true } (cmd "status")
        = S.Drain_stop
     && S.queued_drain_result
          { S.idle_drain with modal_or_popup_active = true;
            active_view_is_status = true }
          (cmd "status")
        = S.Drain_continue);
    ("queued cd drain depends on changeable thread",
     S.queued_drain_result S.idle_drain (cmd "cd") = S.Drain_stop
     && S.queued_drain_result
          { S.idle_drain with can_change_working_directory = false }
          (cmd "cd")
        = S.Drain_continue
     && S.queued_drain_result
          { S.idle_drain with has_thread = false } (cmd "cd")
        = S.Drain_continue);
    ("queued worktree drain depends on managed availability",
     S.queued_drain_result S.idle_drain (cmd "worktree") = S.Drain_stop
     && S.queued_drain_result
          { S.idle_drain with managed_worktree_available = false }
          (cmd "worktree")
        = S.Drain_continue);
    ("queued goal side conversation rejected continues",
     S.queued_drain_result
       { S.idle_drain with side_conversation = true } (cmd "goal")
     = S.Drain_continue
     && S.queued_drain_result S.idle_drain (cmd "goal") = S.Drain_stop);
    ("queued command without inline args submits literal",
     queued "/diff extra" = S.Queued_literal "/diff extra");
    ("queued inline args dispatch trimmed with drain result",
     match queued "/rename   Better title  " with
     | S.Queued_dispatch_args (c, "Better title", S.Drain_continue) ->
         c.Codex_slash.variant = "Rename"
     | _ -> false);
    ("queued service tier continues and args literal",
     let tier =
       { G.tier_id = "fast"; tier_name = "fast";
         tier_description = "Fast" }
     in
     queued ~tiers:[ tier ] "/fast" = S.Queued_service_tier "fast"
     && queued ~tiers:[ tier ] "/fast now"
        = S.Queued_literal "/fast now");
    ("disabled pets dispatch silent typed and queued alias",
     gate ~pets:false S.Live "pets" = S.Gate_silent
     && gate ~pets:false S.Queued "pet" = S.Gate_silent
     && gate ~pets:true S.Live "pets" = S.Gate_dispatch);
    ("side conversation unavailable command rejected",
     (match gate ~side:true S.Live "model" with
      | S.Gate_error msg ->
          msg
          = "'/model' is unavailable in side conversations. Press \
             Ctrl+C to return to the main thread first."
      | _ -> false)
     && gate ~side:true S.Live "copy" = S.Gate_dispatch
     && gate ~side:true S.Live "archive" = S.Gate_dispatch);
    ("side command unavailable while review running",
     (match
        gate ~task:{ S.idle_task with review_mode = true } S.Live "side"
      with
      | S.Gate_error msg ->
          msg = "'/side' is unavailable while code review is running."
      | _ -> false)
     && gate S.Live "btw" = S.Gate_dispatch);
    ("task blocked disable commands rejected while running",
     (match gate ~task:running S.Live "cd" with
      | S.Gate_error msg ->
          msg = "'/cd' is disabled while a task is in progress."
      | _ -> false)
     && gate S.Live "cd" = S.Gate_dispatch
     && gate ~task:running S.Live "status" = S.Gate_dispatch);
    ("resume blocked while agent turn running",
     gate ~task:running S.Live "resume" <> S.Gate_dispatch
     && gate S.Live "resume" = S.Gate_dispatch);
    ("session switch blocked pending submission or unresumable busy",
     S.blocked_by_active_task
       { S.idle_task with has_pending_submission = true } S.Live
       (cmd "new")
     && S.blocked_by_active_task
          { running with has_thread = false } S.Live (cmd "clear")
     && not
          (S.blocked_by_active_task running S.Live (cmd "clear"))
     && not
          (S.blocked_by_active_task
             { running with read_only_history = true; has_thread = false }
             S.Live (cmd "clear")));
    ("live queue commands blocked parent owned or persistent turn",
     S.blocked_by_active_task
       { running with blocks_direct_input = true } S.Live (cmd "compact")
     && S.blocked_by_active_task
          { running with persistent_turn = true } S.Live (cmd "review")
     && not (S.blocked_by_active_task running S.Live (cmd "compact"))
     && not
          (S.blocked_by_active_task
             { running with blocks_direct_input = true } S.Queued
             (cmd "compact")));
    ("live review blocked by draft images or queued followups",
     S.blocked_by_active_task
       { running with composer_has_local_images = true } S.Live
       (cmd "review")
     && S.blocked_by_active_task
          { S.idle_task with has_queued_follow_ups = true } S.Live
          (cmd "review")
     && not (S.blocked_by_active_task running S.Live (cmd "review")));
    ("cd blocked pending start export blocked suppressed queue",
     S.blocked_by_active_task
       { S.idle_task with user_turn_pending_start = true } S.Live
       (cmd "cd")
     && S.blocked_by_active_task
          { S.idle_task with suppress_queue_autosend = true } S.Live
          (cmd "export")
     && not (S.blocked_by_active_task S.idle_task S.Live (cmd "export")));
    ("live queue command queues while turn running",
     S.live_dispatch_queues
       { S.task = running; pets_enabled = true; side_conversation = false }
       (cmd "compact")
     && not
          (S.live_dispatch_queues
             { S.task = S.idle_task; pets_enabled = true;
               side_conversation = false }
             (cmd "compact")));
    ("ctrl d quits without prompt not with modal",
     S.ctrl_d_quits ~modal_open:false
     && not (S.ctrl_d_quits ~modal_open:true));
    ("bare and inline slash recorded in local recall",
     S.recorded_in_local_recall "/diff"
     && S.recorded_in_local_recall "/rename Better title"
     && S.recorded_in_local_recall "/raw maybe"
     && S.recorded_in_local_recall "/usage weekly");
    ("unrecognized slash not added to local recall",
     not (S.recorded_in_local_recall "/nope")
     && not (S.recorded_in_local_recall "hello")
     && not (S.recorded_in_local_recall "/"));
    (* ---- goal ---- *)
    ("goal extra os objective set draft confirm if exists",
     S.goal_dispatch ~feature_enabled:true ~has_thread:true ~live:true
       "--tokens 98.5K improve benchmark coverage"
     = S.Goal_set_draft "--tokens 98.5K improve benchmark coverage");
    ("goal bare opens menu or usage without thread",
     S.goal_dispatch ~feature_enabled:true ~has_thread:true ~live:true ""
     = S.Goal_open_menu
     && S.goal_dispatch ~feature_enabled:true ~has_thread:false ~live:true
          ""
        = S.Goal_usage S.goal_usage_hint);
    ("goal control commands emit clear pause resume edit",
     S.goal_dispatch ~feature_enabled:true ~has_thread:true ~live:true
       "clear"
     = S.Goal_clear
     && S.goal_dispatch ~feature_enabled:true ~has_thread:true ~live:true
          "Pause"
        = S.Goal_set_status "paused"
     && S.goal_dispatch ~feature_enabled:true ~has_thread:true ~live:true
          "resume"
        = S.Goal_set_status "active"
     && S.goal_dispatch ~feature_enabled:true ~has_thread:false ~live:true
          "edit"
        = S.Goal_edit);
    ("goal control without thread shows full usage hint",
     S.goal_dispatch ~feature_enabled:true ~has_thread:false ~live:true
       "pause"
     = S.Goal_usage
         "The session must start before you can change a goal.");
    ("goal objective without thread queues live only",
     S.goal_dispatch ~feature_enabled:true ~has_thread:false ~live:true
       "ship it"
     = S.Goal_queue_for_thread_start "/goal ship it"
     && S.goal_dispatch ~feature_enabled:true ~has_thread:false
          ~live:false "ship it"
        = S.Goal_usage
            "The session must start before you can set a goal.");
    ("goal feature disabled silent",
     S.goal_dispatch ~feature_enabled:false ~has_thread:true ~live:true
       "ship it"
     = S.Goal_feature_off);
    (* ---- usage / inline arms ---- *)
    ("signed out usage reports chatgpt login requirement",
     let ctx =
       { S.member_usage_hidden = false; requires_openai_auth = true;
         quota_source_is_account = true; available = false }
     in
     S.usage_dispatch ctx ""
     = S.Usage_error "Sign in with ChatGPT to use /usage."
     && S.usage_dispatch ctx "weekly"
        = S.Usage_error "Sign in with ChatGPT to use /usage.");
    ("usage gateway without login suggests status",
     S.usage_dispatch
       { S.member_usage_hidden = false; requires_openai_auth = false;
         quota_source_is_account = false; available = false }
       "daily"
     = S.Usage_error
         "/usage is unavailable for this provider. Use /status to check \
          usage.");
    ("usage views open requested summary mode",
     let ctx =
       { S.member_usage_hidden = false; requires_openai_auth = true;
         quota_source_is_account = true; available = true }
     in
     S.usage_dispatch ctx "" = S.Usage_open_menu
     && S.usage_dispatch ctx "daily" = S.Usage_open_view "daily"
     && S.usage_dispatch ctx "weekly" = S.Usage_open_view "weekly"
     && S.usage_dispatch ctx "cumulative"
        = S.Usage_open_view "cumulative");
    ("usage invalid view reports usage",
     let ctx =
       { S.member_usage_hidden = false; requires_openai_auth = true;
         quota_source_is_account = true; available = true }
     in
     S.usage_dispatch ctx "monthly"
     = S.Usage_error "Usage: /usage [daily|weekly|cumulative]"
     && S.usage_dispatch { ctx with member_usage_hidden = true } "monthly"
        = S.Usage_error "Usage: /usage");
    ("raw toggles and accepts on off args",
     S.raw_dispatch "on" = S.Inline_toggle_raw true
     && S.raw_dispatch "OFF" = S.Inline_toggle_raw false
     && S.raw_dispatch "maybe"
        = S.Inline_error "Usage: /raw [on|off]");
    ("pwd cwd display and usage error",
     S.pwd_dispatch ~cwd:"/tmp/project" ""
     = S.Inline_info "Current working directory: /tmp/project"
     && S.pwd_dispatch ~cwd:"/tmp/project" "extra"
        = S.Inline_error "Usage: /pwd");
    ("rc arguments direct user to menu",
     S.rc_dispatch "" = S.Inline_event "RemoteControlMenu"
     && S.rc_dispatch "disable"
        = S.Inline_error
            "Open /rc and choose Disable to turn off remote control.");
    ("keymap invalid args show usage debug opens inspector",
     S.keymap_dispatch "" = S.Inline_event "OpenKeymapPicker"
     && S.keymap_dispatch "debug" = S.Inline_event "OpenKeymapDebug"
     && S.keymap_dispatch "bogus"
        = S.Inline_error "Usage: /keymap [debug]");
    ("voice args settings mute stop usage",
     S.voice_dispatch "settings" = S.Inline_event "OpenRealtimeSettings"
     && S.voice_dispatch "mute" = S.Inline_event "VoiceControlMute"
     && S.voice_dispatch "bogus"
        = S.Inline_error "Usage: /voice [settings|mute|stop]");
    ("mcp inventory verbose login and invalid usage",
     S.mcp_dispatch ~has_thread:true ""
     = S.Inline_event "McpOutputToolsAndAuthOnly"
     && S.mcp_dispatch ~has_thread:true "VERBOSE"
        = S.Inline_event "McpOutputFull"
     && S.mcp_dispatch ~has_thread:true "login my server"
        = S.Inline_event "StartMcpLogin:my server"
     && S.mcp_dispatch ~has_thread:false "login srv"
        = S.Inline_error "MCP sign-in requires an active session."
     && S.mcp_dispatch ~has_thread:true "bogus"
        = S.Inline_error
            "Usage: /mcp [verbose | login <name> [--environment <id>]]");
    ("pets disable aliases and named selection",
     List.for_all
       (fun a -> S.pets_dispatch a = S.Inline_pet_disabled)
       [ "disable"; "disabled"; "hide"; "hidden"; "off"; "none"; "OFF" ]
     && S.pets_dispatch "cat" = S.Inline_select_pet "cat"
     && S.pets_dispatch "" = S.Inline_event "OpenPetsPicker");
    ("export destination loaded only while running",
     S.export_dispatch ~pending_or_running:true "out.md"
     = S.Inline_event "ExportTranscript:loaded_only=true:out.md"
     && S.export_dispatch ~pending_or_running:false "out.md"
        = S.Inline_event "ExportTranscript:loaded_only=false:out.md"
     && S.export_dispatch ~pending_or_running:false ""
        = S.Inline_event "ShowTranscriptExportPopup");
    ("resume with arg requests named session",
     S.resume_dispatch "my session"
     = S.Inline_event "ResumeSessionByIdOrName:my session"
     && S.resume_dispatch "" = S.Inline_event "OpenResumePicker");
    ("rename inline sets name bare opens prompt",
     S.rename_dispatch ~allowed:true "Better title"
     = S.Inline_event "SetThreadName:Better title"
     && S.rename_dispatch ~allowed:true ""
        = S.Inline_event "ShowRenamePrompt"
     && S.rename_dispatch ~allowed:false "x" <> S.Inline_event "SetThreadName:x");
    (* ---- bare arms / confirmations ---- *)
    ("slash exit aliases request exit logout idle direct",
     S.bare_dispatch "Exit" ~has_thread:true ~blocks_direct_input:false
       ~rollout_path:None
     = S.Bare_event "ExitShutdownFirst"
     && S.bare_dispatch "Quit" ~has_thread:true
          ~blocks_direct_input:false ~rollout_path:None
        = S.Bare_event "ExitShutdownFirst"
     && S.session_confirmation "Logout" ~task_running:false
          ~pending_or_running:false ~side_conversation:false
          ~has_thread:true
        = S.Bare_event "Logout");
    ("running session actions require explicit confirmation",
     match
       S.session_confirmation "Logout" ~task_running:true
         ~pending_or_running:true ~side_conversation:false
         ~has_thread:true
     with
     | S.Bare_confirmation c ->
         c.title = "Log out of Codex?" && c.confirm = "Yes, log out"
         && c.wait_for_picker
     | _ -> false);
    ("archive confirmation warning tracks running task",
     (match
        S.session_confirmation "Archive" ~task_running:true
          ~pending_or_running:true ~side_conversation:false
          ~has_thread:true
      with
      | S.Bare_confirmation c ->
          c.warning
          = "This will stop the current turn and archive the session."
          && c.cancel = "No, don't archive"
      | _ -> false)
     && S.session_confirmation "Archive" ~task_running:false
          ~pending_or_running:false ~side_conversation:true
          ~has_thread:true
        = S.Bare_event "RequestSideArchive");
    ("delete confirmation cannot be undone",
     match
       S.session_confirmation "Delete" ~task_running:false
         ~pending_or_running:false ~side_conversation:false
         ~has_thread:true
     with
     | S.Bare_confirmation c ->
         c.title = "Delete this session?"
         && c.warning
            = "Also deletes subagents and saved side chats. Cannot be \
               undone."
     | _ -> false);
    ("compact parent owned blocked recap app need thread",
     S.bare_dispatch "Compact" ~has_thread:true ~blocks_direct_input:true
       ~rollout_path:None
     = S.Bare_error "parent-owned-input"
     && S.bare_dispatch "Compact" ~has_thread:true
          ~blocks_direct_input:false ~rollout_path:None
        = S.Bare_event "Compact"
     && S.bare_dispatch "Recap" ~has_thread:false
          ~blocks_direct_input:false ~rollout_path:None
        = S.Bare_error
            "Session is still starting; try /recap again in a moment."
     && S.bare_dispatch "App" ~has_thread:false
          ~blocks_direct_input:false ~rollout_path:None
        = S.Bare_error
            "Session is still starting; try /app again in a moment.");
    ("stop clear memory stub rollout arms",
     S.bare_dispatch "Stop" ~has_thread:true ~blocks_direct_input:false
       ~rollout_path:None
     = S.Bare_event "CleanBackgroundTerminals"
     && S.bare_dispatch "Clear" ~has_thread:true
          ~blocks_direct_input:false ~rollout_path:None
        = S.Bare_event "ClearUi"
     && S.bare_dispatch "MemoryDrop" ~has_thread:true
          ~blocks_direct_input:false ~rollout_path:None
        = S.Bare_info "Memory maintenance: Not available in TUI yet."
     && S.bare_dispatch "Rollout" ~has_thread:true
          ~blocks_direct_input:false ~rollout_path:(Some "/tmp/r.jsonl")
        = S.Bare_info "Current rollout path: /tmp/r.jsonl"
     && S.bare_dispatch "Rollout" ~has_thread:true
          ~blocks_direct_input:false ~rollout_path:None
        = S.Bare_info "Rollout path is not available yet.");
    (* ---- permissions ---- *)
    ("diff profile requires matching local daemon workspace",
     S.diff_permission_profile workspace = Some "project"
     && S.diff_permission_profile
          { workspace with thread_settings_confirmed = false }
        = None
     && S.diff_permission_profile
          { workspace with cwd_is_only_root = false }
        = None
     && S.diff_permission_profile
          { workspace with environment_is_server_local = false }
        = None
     && S.diff_permission_profile
          { workspace with session_flags_permission_keys = true }
        = None
     && S.diff_permission_profile
          { workspace with is_local_daemon = false }
        = None
     && S.diff_permission_profile
          { workspace with read_only_history = true }
        = None);
    ("pull request lookup profile skip daemon default",
     S.pull_request_lookup workspace = S.Lookup_profile "project"
     && S.pull_request_lookup
          { workspace with application_network_enabled = true }
        = S.Lookup_skip
     && S.pull_request_lookup
          { workspace with config_server_applied = false }
        = S.Lookup_skip
     && S.pull_request_lookup
          { workspace with active_profile_id = None;
            profile_disabled = true }
        = S.Lookup_profile ":danger-full-access"
     && S.pull_request_lookup
          { workspace with active_profile_id = None }
        = S.Lookup_daemon_default
     && S.pull_request_lookup { workspace with is_local_daemon = false }
        = S.Lookup_daemon_default);
    ("permissions unknown profile rejected",
     select "unknown-profile"
     = S.Select_rejected
         "Unknown permission profile `unknown-profile`. Run \
          `/permissions` to see available profiles.");
    ("permissions disabled profile rejected with reason",
     select
       ~disabled:(fun id ->
         if id = ":read-only" then Some "not allowed" else None)
       ":read-only"
     = S.Select_rejected
         "Permission profile `:read-only` is unavailable: not allowed.");
    ("approve for me hidden and rejected when guardian disabled",
     select ~guardian:false ":approve-for-me"
     = S.Select_rejected S.approve_for_me_unavailable
     && select ~guardian:false ~reviewer:(Some "auto_review") ":workspace"
        = S.Select_rejected S.approve_for_me_unavailable);
    ("profile selection named event only custom label",
     match select "locked-down" with
     | S.Select_ok (sel, false) ->
         sel.selected_profile_id = "locked-down"
         && sel.approval_policy = None && sel.reviewer = None
         && sel.display_label = "locked-down"
     | _ -> false);
    ("ask for approval alias resolves workspace user",
     match select ":ask-for-approval" with
     | S.Select_ok (sel, false) ->
         sel.selected_profile_id = ":workspace"
         && sel.approval_policy = Some "on-request"
         && sel.reviewer = Some "user"
         && sel.display_label = "Ask for approval"
     | _ -> false);
    ("approve for me alias resolves workspace auto review",
     match select ":approve-for-me" with
     | S.Select_ok (sel, false) ->
         sel.selected_profile_id = ":workspace"
         && sel.approval_policy = Some "on-request"
         && sel.reviewer = Some "auto_review"
         && sel.display_label = "Approve for me"
     | _ -> false);
    ("permissions command auto review mode selection",
     match
       select ~policy:(Some "on-request") ~reviewer:(Some "auto_review")
         ":workspace"
     with
     | S.Select_ok (sel, false) ->
         sel.display_label = "Approve for me"
         && sel.reviewer = Some "auto_review"
     | _ -> false);
    ("full access always opens confirmation",
     match select ":danger-full-access" with
     | S.Select_ok (sel, true) ->
         sel.display_label = "Full Access"
         && sel.approval_policy = Some "never"
         && sel.reviewer = Some "user"
     | _ -> false);
    ("server only profile routed as named selection",
     match select "server-only" with
     | S.Select_ok (sel, false) ->
         sel.selected_profile_id = "server-only"
         && sel.display_label = "server-only"
     | _ -> false);
    ("permission popup order guardian gate custom profiles",
     S.permission_popup_items ~guardian_enabled:true ~profiles
       ~active_profile_id:(Some ":workspace")
     = [ ("Ask for approval", true, None);
         ("Approve for me", false, None); ("Full Access", false, None);
         ("Read Only", false, None); ("locked-down", false, None);
         ("server-only", false, None) ]
     && (S.permission_popup_items ~guardian_enabled:false ~profiles
           ~active_profile_id:(Some ":workspace")
         |> List.map (fun (n, _, _) -> n)
         |> List.mem "Approve for me")
        = false);
    ("permission popup empty catalog and missing active profile",
     S.permission_popup_items ~guardian_enabled:true ~profiles:[]
       ~active_profile_id:(Some "current-profile")
     = [ ("current-profile", true, Some "Not available on this server") ]
     && S.permission_popup_items ~guardian_enabled:true ~profiles:[]
          ~active_profile_id:None
        = []);
    ("preset matching workspace write extra roots",
     S.preset_matches_current ~current_approval:"on-request"
       ~preset_approval:"on-request" ~preset_id:"auto" shape
     && not
          (S.preset_matches_current ~current_approval:"never"
             ~preset_approval:"on-request" ~preset_id:"auto" shape));
    ("preset matching non cwd writable not read only",
     not
       (S.preset_matches_current ~current_approval:"on-request"
          ~preset_approval:"on-request" ~preset_id:"read-only" shape)
     && S.preset_matches_current ~current_approval:"on-request"
          ~preset_approval:"on-request" ~preset_id:"read-only"
          { shape with writable_roots_empty = true; cwd_writable = false }
     && S.preset_matches_current ~current_approval:"never"
          ~preset_approval:"never" ~preset_id:"full-access"
          { shape with disabled = true });
    ("approvals popup navigation skips disabled shortcut inert",
     let rows = [ true; false; true; false ] in
     S.next_enabled_index rows 0 = 2
     && S.next_enabled_index rows 2 = 0
     && not (S.shortcut_selects rows 1)
     && S.shortcut_selects rows 2);
    ("permissions history cell change current and confirmed full access",
     S.permissions_history_cell ~label:"Approve for me" ~confirmed:true
     = Some "Permissions updated to Approve for me"
     && S.permissions_history_cell ~label:"Full Access" ~confirmed:false
        = None
     && S.permissions_history_cell ~label:"Full Access" ~confirmed:true
        = Some "Permissions updated to Full Access");
    (* discovery reducer (existing surface, this chunk) *)
    ("permission discovery stale result discarded",
     let module P = Codex_clipboard_permission_surface in
     let state =
       { P.inline_selection = None; discovery_cached = false;
         menu_opened = false; popup_request_id = Some "second";
         recovered_queue = false; has_queued_follow_ups = false;
         pending_steers_empty = true; has_initial_user_message = false;
         suppress_queue_autosend = false }
     in
     P.permission_popup_request_is_current state "second"
     && not (P.permission_popup_request_is_current state "first"));
    ("permission args parse quoted profile reviewer policy",
     let module P = Codex_clipboard_permission_surface in
     (match
        P.parse_permission_profile_args
          ~parse_granular:(fun v ->
            if v = "{granular}" then Some v else None)
          ~positionals:[ "team review" ]
          ~approval_value:(Some "{granular}")
          ~reviewer_value:(Some "user")
      with
      | Ok args ->
          args.profile_id = "team review"
          && args.approval_policy = Some "{granular}"
          && args.reviewer = Some "user"
      | Error _ -> false)
     && (match
           P.parse_permission_profile_args
             ~parse_granular:(fun _ -> None)
             ~positionals:[ ":workspace" ] ~approval_value:None
             ~reviewer_value:(Some "bogus")
         with
         | Error _ -> true
         | Ok _ -> false)) ]
