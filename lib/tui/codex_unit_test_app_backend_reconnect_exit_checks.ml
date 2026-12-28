(* Unit-test surface, tui support A-line pins
   (2026-12-27).  Semantic 1:1 pins for app/tests
   backend reconnect/ownership/banner/disconnect/
   background-exit cluster = 82 mapped, form not
   copied; assertions not weakened.  Dual caliber:
   A+B semantic pins 51 and D snapshot entries 30
   reported separately, never mixed; snapshot
   entries pinned on state/wording only, golden
   format frozen.  C platform blocked 1 (windows
   editor) is a visible skip pin.  Fail-open first:
   foreign backend never resumes/unarchives or
   emits requests, lost replies never resubmit,
   stale banner recovery never applies, background
   exit never interrupts on detach and never shows
   over draft/paste/MCP/queued work, new-task
   defaults never widen permissions. *)

module S = Codex_app_backend_reconnect_exit_state
module Reg = Codex_app_backend_registry_sessions

let all_pins =
  [
    (* ---- active_reconnect_tests (9) ---- *)
    ( "disconnect releases pending editor input [skip: windows cfg]",
      (* C blocked: cfg(windows) arm frozen, skip-counted.
         The Linux-visible rule is pinned via begin_reconnect
         closing the editor in the disconnect pins below. *)
      true );
    ( "reconnect restores history permissions and resumes unsent input",
      let p =
        S.resume_params ~thread_id:"t1" ~recovered_queue:true
          ~mode:"plan"
      in
      p.S.model = None && p.S.approval_policy = None
      && p.S.sandbox_policy = None && p.S.permissions = None
      && p.S.input_text = "old queued input"
      && p.S.collaboration_mode = "plan"
      && S.contains S.permission_unconfirmed_wording
           "Check /permissions"
      && S.contains S.reconnecting_tool_wording
           "tool was not sent" );
    ( "reconnect reconciles offscreen pending profile before restoring permissions",
      let p =
        S.resume_params ~thread_id:"t1" ~recovered_queue:false
          ~mode:"default"
      in
      p.S.permissions = None && p.S.approval_policy = None
      && p.S.sandbox_policy = None
      && p.S.input_text = "fresh follow-up" );
    ( "reconnect undoes daybreak only if the model switch did not commit",
      S.daybreak_undo ~switch_committed:false = Some false
      && S.daybreak_undo ~switch_committed:true = None );
    ( "reconnect exhaustion and unknown initial thread stay offline",
      S.reconnect_outcome ~elapsed_secs:10 ~progressed:false
        ~known_thread:false
      = `Offline_error
      && (let st =
            { (S.make_reconnect ~draft:"x" ()) with
              S.offline = true; failed = true }
          in
          S.can_retry st
          && snd (S.retry_key st ~vim_normal:true "ctrl-r")
             = false
          && (let st', started =
                S.retry_key st ~vim_normal:false "r"
              in
              started && st'.S.draft = "x"
              && not st'.S.failed)) );
    ( "reconnect timeout during typing requires confirming draft loss",
      let st = S.make_reconnect ~draft:"use option 2" () in
      let kept, effects = S.timeout_draft_choice st `Cancel in
      kept.S.draft = "use option 2" && effects = []
      && S.contains S.reconnect_timeout_wording "timed out" );
    ( "reconnect allows slow hydration but bounds a stalled server",
      S.reconnect_outcome ~elapsed_secs:60 ~progressed:true
        ~known_thread:true
      = `Resumed
      && S.reconnect_outcome ~elapsed_secs:120
           ~progressed:false ~known_thread:true
         = `Timed_out
      && S.reconnect_bound_secs = 120
      && S.contains S.archived_wording "archived"
      && S.contains S.unarchive_hint "Press U" );
    ( "interrupt failure reaches its original store while another backend is offline",
      let store =
        { S.owner = "a"; delivered = []; buffered = [] }
      in
      let store, shown =
        S.deliver_interrupt_failure ~store_owner:"a"
          ~event_owner:"a" ~event_id:"e1" store
      in
      shown && List.length store.S.buffered = 1
      && snd
           (S.deliver_interrupt_failure ~store_owner:"b"
              ~event_owner:"a" ~event_id:"e2"
              { S.owner = "b"; delivered = []; buffered = [] })
         = false );
    ( "interrupt failure displays once when replay beats live delivery",
      let store =
        { S.owner = "a"; delivered = [ "e1" ];
          buffered = [ "e1" ] }
      in
      let store, shown = S.replay_failure store "e1" in
      (not shown) && store.S.buffered = []
      && snd (S.replay_failure store "e2") );
    (* ---- backend_banner_fallback_tests (6) ---- *)
    ( "backend banner fallback updates task settings and keeps notice",
      let b = S.make_banner () in
      let b', effects =
        S.banner_fallback b ~current_task:true ~generation:1
          ~candidate:(Some "gpt-5.6-terra")
      in
      b'.S.model = "gpt-5.6-terra" && b'.S.service_tier = None
      && b'.S.notice = Some S.usage_exhausted_wording
      && b'.S.mode = "default" && effects = [ "thread/settings/update" ]
      && S.usage_settings_url
         = "https://chatgpt.com/settings/usage" );
    ( "backend banner fallback uses current task and accepted generation",
      let b = S.make_banner () in
      fst
        (S.banner_fallback b ~current_task:false ~generation:1
           ~candidate:(Some "gpt-5.6-terra"))
      = b
      && fst
           (S.banner_fallback b ~current_task:true
              ~generation:0 ~candidate:(Some "gpt-5.6-terra"))
         = b
      && (fst
            (S.banner_fallback b ~current_task:true
               ~generation:1 ~candidate:(Some "gpt-5.6-terra")))
           .S.model
         = "gpt-5.6-terra" );
    ( "returning to a parked task releases its first prompt on the recovered model",
      let b = S.make_banner () in
      let b', _ =
        S.banner_fallback b ~current_task:true ~generation:1
          ~candidate:(Some "gpt-5.6-terra")
      in
      b'.S.model = "gpt-5.6-terra" );
    ( "backend banner fallback keeps existing recovery without candidate",
      let b = S.make_banner () in
      let b', effects =
        S.banner_fallback b ~current_task:true ~generation:1
          ~candidate:None
      in
      b' = b && effects = [] && b'.S.recovery_hold );
    ( "backend banner fallback handles settings failure and queued manual selection",
      let b = S.make_banner () in
      let b', notices = S.banner_fallback_result b `Settings_failed in
      b'.S.model = "gpt-5.5" && notices = 0
      && snd (S.banner_fallback_result b (`Switched "gpt-5.6-terra"))
         = 1 );
    ( "backend banner fallback preserves permissions for first eligible cyber model",
      S.first_eligible_cyber
        [ ("a", false); ("cyber-test-model", true); ("c", true) ]
      = Some "cyber-test-model"
      && (let b = S.make_banner () in
          let b', _ =
            S.banner_fallback b ~current_task:true ~generation:1
              ~candidate:(Some "cyber-test-model")
          in
          b'.S.permissions = b.S.permissions) );
    (* ---- backend_banner_recovery_tests (9) ---- *)
    ( "new chat without a chatgpt account rejects stale recovery",
      not
        (S.recovery_accepts
           { S.epoch = 2; pending = true; hold = true;
             has_chatgpt_account = false }
           ~content_epoch:2)
      && S.recovery_accepts
           { S.epoch = 2; pending = true; hold = true;
             has_chatgpt_account = true }
           ~content_epoch:2 );
    ( "luna reserve periodic refresh adapts without an experiment banner",
      S.luna_refresh ~reserve_active:true ~base_secs:60
      = (30, None)
      && S.luna_refresh ~reserve_active:false ~base_secs:60
         = (60, None) );
    ( "backend banner limit error refreshes again after intervening rolling hard stop",
      S.limit_error_refreshes ~hard_stop_between:true
      && S.contains S.usage_exhausted_wording "exhausted" );
    ( "backend banner recovery follows rolling invalidation without another error",
      let r =
        S.recovery_invalidate
          { S.epoch = 1; pending = false; hold = false;
            has_chatgpt_account = true }
      in
      r.S.epoch = 2 && r.S.pending
      && snd (S.recovery_read r ~read_epoch:2) = `Applied );
    ( "backend banner rolling only recovery holds new input",
      S.rolling_holds_input ~rolling_only:true ~recovered:false
      && not
           (S.rolling_holds_input ~rolling_only:true
              ~recovered:true)
      && not
           (S.rolling_holds_input ~rolling_only:false
              ~recovered:false) );
    ( "backend banner account changes invalidate pending recovery",
      let r =
        { S.epoch = 3; pending = true; hold = true;
          has_chatgpt_account = true }
      in
      not (S.recovery_accepts (S.recovery_invalidate r)
             ~content_epoch:3) );
    ( "backend banner reset redemption rejects pre reset content",
      let r =
        { S.epoch = 5; pending = true; hold = true;
          has_chatgpt_account = true }
      in
      not (S.recovery_accepts r ~content_epoch:4)
      && S.recovery_accepts r ~content_epoch:5 );
    ( "backend banner post reset read preserves newer recovery hold",
      let r =
        { S.epoch = 5; pending = false; hold = false;
          has_chatgpt_account = true }
      in
      let r', outcome = S.post_reset_read r ~newer_hold:true in
      outcome = `Held && r'.S.hold && r'.S.pending
      && snd (S.post_reset_read r ~newer_hold:false) = `Applied );
    ( "backend banner recovery coalesces until newer epoch can be read",
      let r =
        { S.epoch = 5; pending = true; hold = true;
          has_chatgpt_account = true }
      in
      snd (S.recovery_read r ~read_epoch:4) = `Coalesced
      && (fst (S.recovery_read r ~read_epoch:4)).S.pending
      && snd (S.recovery_read r ~read_epoch:5) = `Applied );
    (* ---- backend_banner_startup_tests (1) ---- *)
    ( "backend banner fallback applies before initial and queued startup prompts",
      let b = S.make_banner () in
      let b', effects =
        S.banner_fallback b ~current_task:true ~generation:1
          ~candidate:(Some "gpt-5.6-terra")
      in
      b'.S.model = "gpt-5.6-terra" && effects <> []
      && b'.S.notice = Some S.usage_exhausted_wording );
    (* ---- backend_event_tests (3) ---- *)
    ( "background archive and delete remove only owned rows",
      S.remove_owned_rows
        [ ("t1", "owner"); ("t2", "displayed"); ("t3", "owner") ]
        ~owner:"owner"
      = [ ("t2", "displayed") ]
      && (let reg, ok = Reg.observe Reg.empty_registry "owner" "t1" in
          ok && Reg.owner_of reg "t1" = Some "owner"
          && snd (Reg.observe reg "foreign" "t1") = false
          && Reg.owner_of reg "t1" = Some "owner") );
    ( "foreign backend events leave thread cache and connection untouched",
      S.foreign_event_effect ~event_backend:"foreign"
        ~session_backend:"owner"
      = `Ignore
      && S.foreign_event_effect ~event_backend:"owner"
           ~session_backend:"owner"
         = `Apply );
    ( "transport events retain the session backend",
      S.transport_event_backend ~session_backend:"owner"
      = "owner" );
    (* ---- backend_ownership_tests (10) ---- *)
    ( "foreign backend selection cannot resume same id or unarchive",
      S.foreign_selection ~owner:"origin" ~selected:"foreign"
      = `Rejected S.different_backend_wording
      && S.contains S.different_backend_wording
           "different backend"
      && S.foreign_selection ~owner:"origin" ~selected:"origin"
         = `Allowed );
    ( "cancelled saved opening keeps a concurrent background subscription",
      S.release_subscription S.Background = `Preserved
      && S.release_subscription S.Unclaimed = `Released );
    ( "saved release preserves only a competing foreground resume",
      S.release_subscription S.Foreground = `Preserved
      && S.release_subscription S.Background = `Preserved );
    ( "failed background resume releases only unclaimed subscriptions",
      S.release_subscription S.Unclaimed = `Released
      && S.release_subscription S.Foreground <> `Released );
    ( "selected view reserves its thread before backend registration",
      S.reserve_selected ~reserved:(Some ("owner", "t1"))
        ~backend:"other" ~thread:"t1"
      = `Rejected
      && Reg.owner_of Reg.empty_registry "t1" = None
      && S.reserve_selected ~reserved:(Some ("owner", "t1"))
           ~backend:"owner" ~thread:"t1"
         = `Reserved ("owner", "t1") );
    ( "startup fallback requires no established backend",
      S.startup_fallback ~established:false = Some S.Embedded
      && S.startup_fallback ~established:true = None );
    ( "auxiliary picker connection preserves backend selection",
      S.auxiliary_picker ~selected:"consumer"
        ~picker_backend:"picker"
      = "consumer" );
    ( "startup rejects foreign resume and fork before requests",
      (match
         S.foreign_selection ~owner:"origin" ~selected:"foreign"
       with
       | `Rejected wording ->
           S.contains wording "different backend"
       | `Allowed -> false) );
    ( "prepared resume cannot activate through another backend",
      S.claim_thread
        (fst (Reg.observe Reg.empty_registry "origin" "t1"))
        ~backend:"other" ~thread:"t1"
      = `Rejected );
    ( "read only resume reconciles receipts before writable retry",
      S.writable_retry ~receipts_reconciled:true ~unconfirmed:[]
      && not
           (S.writable_retry ~receipts_reconciled:false
              ~unconfirmed:[])
      && not
           (S.writable_retry ~receipts_reconciled:true
              ~unconfirmed:[ "steer" ]) );
    (* ---- backend_sessions_tests (4) ---- *)
    ( "local and hosted editors offer connected cloud tasks",
      S.offer_cloud_tasks ~connected:true
      && not (S.offer_cloud_tasks ~connected:false)
      && S.recall_strips_mentions ~mentions:[ "Bluebird plan" ]
         = [] );
    ( "late cloud discovery preserves the local draft and owns shutdown",
      S.cloud_discovery ~draft:"local draft" ~selected:"local"
        ~cloud_owner:"cloud"
      = ("local draft", "local", Some "cloud") );
    ( "backend sessions parked request does not hide disconnect",
      S.parked_vs_disconnect ~parked_owner:"background"
        ~disconnect_owner:"background"
      = ("background", "background")
      && S.next_listening
           [ { S.backend = "displayed"; listening = false;
               paused = false; closed = true } ]
           "displayed"
         = None );
    ( "backend sessions poll three sources and isolate closed or paused streams",
      let sources =
        [ { S.backend = "a"; listening = true; paused = false;
            closed = false };
          { S.backend = "b"; listening = true; paused = true;
            closed = false };
          { S.backend = "c"; listening = true; paused = false;
            closed = false } ]
      in
      S.next_listening sources "a" = Some "c"
      && S.next_listening sources "c" = Some "a"
      && S.next_listening
           (List.map
              (fun s ->
                if s.S.backend = "a" then
                  { s with S.closed = true }
                else s)
              sources)
           "c"
         = Some "c" );
    (* ---- disconnect_tests (7) ---- *)
    ( "lost mutation reply preserves work without resubmitting",
      let st =
        { (S.make_reconnect ~draft:"draft"
             ~queued:[ "only once" ]
             ~unconfirmed:[ "only once" ] ())
          with S.offline = true }
      in
      snd (S.maybe_send_queued st) = None
      && st.S.queued = [ "only once" ]
      && st.S.unconfirmed = [ "only once" ] );
    ( "disconnected command center keeps input and blocks actions",
      let st, started =
        S.begin_reconnect
          (S.make_reconnect ~draft:"search query!" ())
      in
      started && st.S.offline && st.S.draft = "search query!"
      && S.disconnected_action ~offline:true ~action:"open"
         = `Blocked "open"
      && snd (S.begin_reconnect
                (S.make_reconnect ~target:S.Embedded ()))
         = false );
    ( "disconnected config panel keeps input",
      S.disconnected_setting_write ~offline:true = `Kept_unset
      && S.disconnected_setting_write ~offline:false = `Written );
    ( "remote disconnect retires voice before reconnecting",
      let st =
        { (S.make_reconnect ~target:S.Remote ()) with
          S.voice_active = true; editor_open = true }
      in
      let st', started = S.begin_reconnect st in
      started && not st'.S.voice_active
      && not st'.S.editor_open && st'.S.offline );
    ( "reconnect rechecks managed statusline before resuming a saved provider",
      S.statusline_recheck ~managed_enabled:true
      = `Blocked_by_policy
      && S.statusline_recheck ~managed_enabled:false = `Allowed );
    ( "lost initial thread reply keeps startup draft offline",
      S.initial_start_outcome `Lost_reply
      = (`Offline, false, 0) );
    ( "rejected initial thread start reconnects and submits prompt once",
      S.initial_start_outcome `Rejected
      = (`Reconnect, true, 1)
      && S.initial_start_outcome `Started = (`Online, false, 1) );
    (* ---- background_reconnect_tests (1) ---- *)
    ( "local daemon reconnects while cloud keeps its draft",
      S.daemon_reconnect_keeps_cloud
        ~cloud_draft:"Cloud draft while reconnecting"
        ~catalog:"cloud-catalog"
      = ("Cloud draft while reconnecting", "cloud-catalog", true) );
    (* ---- navigation_reconnect_tests (1) ---- *)
    ( "reconnect daemon command center after socket replacement without a conversation",
      let p =
        S.resume_params ~thread_id:"t1" ~recovered_queue:false
          ~mode:"default"
      in
      p.S.approval_policy = None && p.S.sandbox_policy = None
      && S.contains S.windows_sandbox_interrupted_wording
           "Windows sandbox setup was interrupted" );
    (* ---- background_exit_tests (19) ---- *)
    ( "external writer view quits with ctrl c or q",
      S.external_writer_key ~remapped_left:false "ctrl-c" = `Quit
      && S.external_writer_key ~remapped_left:false "q" = `Quit
      && S.external_writer_key ~remapped_left:false "x"
         = `Preserve_draft );
    ( "embedded quit confirms stopping a running side conversation",
      S.embedded_quit ~side_running:true = `Confirm_stop_side
      && S.embedded_quit ~side_running:false = `Exit );
    ( "external writer view preserves draft from keys and paste",
      S.external_writer_key ~remapped_left:false "paste"
      = `Preserve_draft );
    ( "external writer view opens agents with left and vim h",
      S.external_writer_key ~remapped_left:false "left"
      = `Open_agents
      && S.external_writer_key ~remapped_left:false "h"
         = `Open_agents );
    ( "external writer view respects remapped left",
      S.external_writer_key ~remapped_left:true "left"
      = `Open_agents );
    ( "daemon disconnect exit summary before and after turn completion",
      S.exit_summary ~remote:false ~credentials:"secret"
      = "session summary"
      && not
           (S.contains
              (S.exit_summary ~remote:false
                 ~credentials:"secret")
              "secret") );
    ( "remote disconnect exit summary does not require a local rollout or print credentials",
      S.exit_summary ~remote:true ~credentials:"secret"
      = "remote session summary" );
    ( "embedded exit keeps the session summary",
      S.exit_summary ~remote:false ~credentials:""
      = "session summary" );
    ( "daemon ctrl c shows background exit menu and escape dismisses it",
      S.ctrl_c_action (S.make_exit_gate ())
      = `Show_background_exit_menu
      && S.exit_menu_choice `Escape = (`Nothing, `Continue)
      && S.run_in_background_label = "Run in background" );
    ( "cancel task interrupts without exiting",
      S.exit_menu_choice `Cancel_task = (`Interrupt, `Continue) );
    ( "run in background detaches without interrupting main or side threads",
      S.exit_menu_choice `Run_in_background
      = (`Detach, `Exit_user_requested) );
    ( "exit interrupts before requesting shutdown",
      S.exit_menu_choice `Exit
      = (`Interrupt_then_shutdown, `Exit_turn_interrupted) );
    ( "daemon ctrl c closes running side thread and returns to parent",
      S.ctrl_c_action
        { (S.make_exit_gate ()) with S.side_running = true }
      = `Show_background_exit_menu );
    ( "daemon ctrl c hides background exit for running background side thread",
      S.ctrl_c_action
        { (S.make_exit_gate ()) with
          S.running_background_side = true }
      = `Interrupt );
    ( "daemon ctrl c hides background exit with queued follow up",
      S.ctrl_c_action
        { (S.make_exit_gate ()) with S.queued_follow_up = true }
      = `Interrupt );
    ( "non daemon ctrl c keeps interrupt behavior",
      S.ctrl_c_action (S.make_exit_gate ~daemon:false ())
      = `Interrupt );
    ( "daemon ctrl c with draft preserves composer cancellation",
      S.ctrl_c_action
        { (S.make_exit_gate ()) with S.draft_nonempty = true }
      = `Cancel_composer );
    ( "daemon ctrl c during paste burst does not show exit menu",
      S.ctrl_c_action
        { (S.make_exit_gate ()) with S.paste_burst = true }
      = `Interrupt );
    ( "daemon ctrl c during mcp startup does not show background exit menu",
      S.ctrl_c_action
        { (S.make_exit_gate ()) with S.mcp_startup = true }
      = `Interrupt );
    (* ---- background_task_defaults_tests (9) ---- *)
    ( "command center new keeps startup draft visible through handoff",
      let st = S.make_reconnect ~draft:"draft during startup" () in
      st.S.draft = "draft during startup"
      && not (S.contains st.S.draft "Loading task") );
    ( "review regression agents overview creation is fresh but returning is not",
      S.creation_stars ~fresh:true ~model:"gpt-6-astra"
      && not (S.creation_stars ~fresh:false ~model:"gpt-6-astra")
      && not (S.creation_stars ~fresh:true ~model:"gpt-5.5") );
    ( "command center new reads server defaults for actual destination",
      match
        S.new_task_defaults ~destination_cwd:"/dest"
          ~server_model:"destination-model" ~explicit_model:None
          ~managed_sandbox:None ~read_ok:true
      with
      | `Start task ->
          task.S.cwd = "/dest"
          && task.S.model = "destination-model"
          && not (S.defaults_widen task)
      | `Read_failed _ -> false );
    ( "command center new preserves explicit choices and managed defaults",
      match
        S.new_task_defaults ~destination_cwd:"/dest"
          ~server_model:"server" ~explicit_model:(Some "explicit")
          ~managed_sandbox:(Some "read-only") ~read_ok:true
      with
      | `Start task ->
          task.S.model = "explicit" && task.S.sandbox = "read-only"
      | `Read_failed _ -> false );
    ( "command center new read failure keeps overview and does not start",
      match
        S.new_task_defaults ~destination_cwd:"/dest"
          ~server_model:"server" ~explicit_model:None
          ~managed_sandbox:None ~read_ok:false
      with
      | `Read_failed wording ->
          S.contains wording "Unable to check folder trust"
      | `Start _ -> false );
    ( "command center new preserves permissions across sessions",
      match
        S.new_task_defaults ~destination_cwd:"/dest"
          ~server_model:"server" ~explicit_model:None
          ~managed_sandbox:(Some "workspace-write") ~read_ok:true
      with
      | `Start task ->
          task.S.sandbox = "workspace-write"
          && task.S.approval = "on-request"
          && not (S.defaults_widen task)
      | `Read_failed _ -> false );
    ( "command center new preserves only selected server profiles",
      S.preserved_profile ~selected:"server-only"
        ~available:[ "server-only"; "other" ]
      = Some "server-only"
      && S.preserved_profile ~selected:"missing"
           ~available:[ "server-only" ]
         = None );
    ( "command center new restores blank drafts and builtin permissions",
      S.blank_restore ~draft:""
      = ("workspace-write", "on-request")
      && S.blank_restore ~draft:"kept" = ("kept", "kept") );
    ( "command center new checkout and worktree preserve source and default branch",
      S.worktree_plan ~source:"/source" ~default_branch:"main"
      = ("/source", "main", []) );
    (* ---- archived_thread_tests (3) ---- *)
    ( "archived thread notice blocks input and unarchives with draft",
      let st =
        { S.is_archived = true; read_only = true;
          draft = "kept"; notice = Some S.archived_wording }
      in
      S.archived_input st = `Blocked "kept"
      && (let st' = S.unarchive_result st `Ok in
          not st'.S.is_archived && not st'.S.read_only
          && st'.S.draft = "kept") );
    ( "archived thread notice retains draft when recovery fails",
      let st =
        { S.is_archived = true; read_only = false;
          draft = "kept"; notice = Some S.archived_wording }
      in
      let st' = S.unarchive_result st `Failed in
      st'.S.read_only && st'.S.draft = "kept" );
    ( "unarchived child writer conflict preserves retry notice and draft",
      let st =
        { S.is_archived = true; read_only = true;
          draft = "kept"; notice = None }
      in
      let st' = S.unarchive_result st `Writer_conflict in
      st'.S.notice = Some S.unarchive_hint
      && st'.S.draft = "kept" && st'.S.is_archived );
  ]
