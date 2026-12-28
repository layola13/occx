(* Differential scan list, navigation/workspace +
   config panel + backend selection: registration
   only, NO capture executed (hard rule until
   2026-12-24 07:36 CST).  25 NEW entries (170-194
   cumulative; entry 193 is the standing filename-norm
   scan, rechecked every round).  Global deviations as
   registry: oracle alpha.9 vs source 52baeae drift
   first; hybrid permission gate; copy-style ococ reuse
   (mini/notty/input/dialog/permission/tui_util, no
   dune dep); registered approximations.  TUI entries
   name PTY size + keys. *)
module S17 = Codex_diff_scan_registry
module S18 = Codex_diff_scan_sleep_daemon
module S19 = Codex_diff_scan_blossom_clipboard
module S20 = Codex_diff_scan_braille_sidebar
module S21 = Codex_diff_scan_sidebar_document
module S22 = Codex_diff_scan_app_orchestration

type compare_method = S17.compare_method =
  | Pty_screen | Pty_narrow_resize | Pty_key_sequence
  | Byte_stream | Golden_snapshot | Platform_oracle

type scan_entry = S17.scan_entry = {
  surface : string; upstream : string;
  occx_module : string; methods : compare_method list;
  keys_or_input : string; known_deviation : string;
}

let entry = S17.entry

let filename_norm_standing_check =
  S22.filename_norm_standing_check

let new_entries =
  [
    entry "agent navigation spawn order upsert"
      "app/agent_navigation.rs upsert/record_sub_agent_activity"
      "codex_app_agent_navigation_workspace"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 spawn two agents, re-upsert closed, delayed activity"
      "app-server thread discovery other track";
    entry "agent navigation picker refresh visibility"
      "app/agent_navigation.rs begin/queue/finish_picker_refresh"
      "codex_app_agent_navigation_workspace"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 /subagents refresh, archive/unarchive mid-refresh"
      "picker rows tui_dialog shape";
    entry "agent navigation adjacent label subtitle"
      "app/agent_navigation.rs adjacent/active_agent_label"
      "codex_app_agent_navigation_workspace"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 alt+Left alt+Right wrap, hidden skip, footer label"
      "shortcut spans injected";
    entry "conversation workspace split divider"
      "app/conversation_workspace.rs split_areas/center_divider_area"
      "codex_app_agent_navigation_workspace"
      [ Pty_screen; Pty_narrow_resize; Pty_key_sequence ]
      "PTY 120x36 resize to 86 and 85, drag gutter divider"
      "pane motion injected";
    entry "conversation workspace key dispatch"
      "app/conversation_workspace.rs dispatch_workspace_key"
      "codex_app_agent_navigation_workspace"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 focus main/right/left, hide sidebars, voice toggle"
      "keymap bindings injected";
    entry "conversation workspace view key ctrl-c"
      "app/conversation_workspace.rs dispatch_workspace_view_key"
      "codex_app_agent_navigation_workspace"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 select transcript, ctrl-c handled/unhandled, complete close"
      "exit mode app track";
    entry "conversation workspace mouse owner"
      "app/conversation_workspace.rs handle_workspace_mouse"
      "codex_app_agent_navigation_workspace"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 press center row, drag outside, press conversation"
      "mouse reporting tui_notty";
    entry "conversation workspace draft paint"
      "app/conversation_workspace.rs DraftCommandCenter"
      "codex_app_agent_navigation_workspace"
      [ Pty_screen; Pty_narrow_resize ]
      "PTY 120x36 and 80x24 draft starting task named/blank"
      "overview view clone injected";
    entry "config panel local settings cwd"
      "app/config_panel.rs load_local_settings"
      "codex_app_config_panel_preferences"
      [ Golden_snapshot ]
      "golden remote launch cwd vs active cwd, raw reasoning opt-out"
      "config loader other track";
    entry "config panel reasoning summary save"
      "app/config_panel.rs update_reasoning_summary"
      "codex_app_config_panel_preferences"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 set summary auto, overridden/cached/offline/timeout"
      "app-server config write other track; no login";
    entry "config panel preference save adopt"
      "app/config_panel.rs save_config_preference"
      "codex_app_config_panel_preferences"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 toggle notifications/status colors/vim, reload failure"
      "config edits other track";
    entry "config panel preference effective matrix"
      "app/config_panel.rs effective check"
      "codex_app_config_panel_preferences"
      [ Golden_snapshot ]
      "golden copy-on-select/scroll/condition/paste/layout/resume values"
      "resolved settings injected";
    entry "config panel notification test timer"
      "app/config_panel.rs schedule/send_config_notification_test"
      "codex_app_config_panel_preferences"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 schedule twice, stale generation, focused notice"
      "terminal notification tui_notty";
    entry "backend blank session release"
      "app/backend_selection.rs release_abandoned_startup"
      "codex_app_backend_selection_switch"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 unused startup, pin change, retry-after root"
      "app-server unsubscribe other track";
    entry "backend blank discard guards"
      "app/backend_selection.rs release_blank_session"
      "codex_app_backend_selection_switch"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 pinned/unsent/established blank, cloud unsubscribe"
      "overview state injected";
    entry "backend new session gates"
      "app/backend_selection.rs switch_to_new_backend_session gates"
      "codex_app_backend_selection_switch"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 unavailable/voice/sandbox/settings gates in order"
      "no login; backend registry injected";
    entry "backend carry draft cloud switch"
      "app/backend_selection.rs CarryDraft responsive cloud"
      "codex_app_backend_selection_switch"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 carry draft to cloud, saved env same/foreign owner"
      "cloud handoff other track";
    entry "backend fresh session trust bootstrap"
      "app/backend_selection.rs Fresh bootstrap/trust"
      "codex_app_backend_selection_switch"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 fresh named session, remote cwd trust cancel/exit"
      "onboarding trust other track";
    entry "backend adopt draft restore replaced blank"
      "app/backend_selection.rs adopt/restore/discard replaced"
      "codex_app_backend_selection_switch"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 adopt fresh, confirm handoff, queued source kept"
      "draft pump injected";
    entry "backend default host environment persist"
      "app/backend_selection.rs default_hosts/default_cloud_environments"
      "codex_app_backend_selection_switch"
      [ Golden_snapshot ]
      "golden edit paths set/clear, mirror copies, save failure wording"
      "config edits other track; no credentials";
    entry "backend switch context bind account"
      "app/backend_selection.rs switch_backend_context/bind_account"
      "codex_app_backend_selection_switch"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 switch backend, staging widget, statusline policy"
      "catalog/account injected";
    entry "backend resume session gates warm root"
      "app/backend_selection.rs resume_backend_session"
      "codex_app_backend_selection_switch"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 resume same/other owner, warm root, bootstrap cancel"
      "session picker other track";
    entry "navigation backend config rename aliases"
      "integrator alias registry"
      "codex_integrator_navigation_stage"
      [ Golden_snapshot ]
      "golden cumulative aliases unique, stage appended"
      "root file integrator-owned";
    entry "filename norm standing scan navigation round"
      "occx/lib/tui directory listing"
      "codex_diff_scan_navigation_backend_config"
      [ Golden_snapshot ]
      "each round: ls filenames, reject digits/round/index/longtail/misc/depth/corners/live/areas/body/wiring suffixes"
      "standing item; semantic class names only";
    entry "navigation backend config goldens disjoint"
      "goldens navigation backend config + scan registry"
      "codex_goldens_navigation_backend_config"
      [ Golden_snapshot ]
      "golden deciding cases and surfaces unique disjoint from prior 169"
      "registration only, no capture";
  ]

let new_entry_count = List.length new_entries
let cumulative_entry_count =
  S22.cumulative_entry_count + new_entry_count

let scan_registry_valid =
  let surfaces = List.map (fun e -> e.surface) new_entries in
  let old =
    List.map (fun e -> e.surface) S17.scan_entries
    @ List.map (fun e -> e.surface) S18.new_entries
    @ List.map (fun e -> e.surface) S19.new_entries
    @ List.map (fun e -> e.surface) S20.new_entries
    @ List.map (fun e -> e.surface) S21.new_entries
    @ List.map (fun e -> e.surface) S22.new_entries
  in
  List.length surfaces
  = List.length (List.sort_uniq compare surfaces)
  && List.for_all (fun s -> not (List.mem s old)) surfaces
  && List.for_all
       (fun e ->
         e.methods <> [] && e.upstream <> ""
         && e.occx_module <> "" && e.known_deviation <> ""
         && e.keys_or_input <> "")
       new_entries

let pty_new_entries =
  List.filter
    (fun e ->
      List.exists
        (function
          | Pty_screen | Pty_narrow_resize | Pty_key_sequence ->
              true
          | _ -> false)
        e.methods)
    new_entries

let narrow_resize_new_entries =
  List.filter
    (fun e -> List.mem Pty_narrow_resize e.methods)
    new_entries
