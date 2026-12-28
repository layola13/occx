(* Differential scan list, census / peer app
   orchestration / selftest semantics: registration
   only, NO capture executed.  25 NEW entries (245-269
   cumulative; entry 269 is the standing filename-norm
   scan, rechecked every round).  Verdict not-run.
   Global deviations as registry: oracle drift first;
   hybrid permission gate; copy-style ococ reuse
   (mini/notty/input/dialog/permission/tui_util, no dune
   dep); registered approximations.  TUI entries name
   PTY size + keys. *)
module S17 = Codex_diff_scan_registry
module S18 = Codex_diff_scan_sleep_daemon
module S19 = Codex_diff_scan_blossom_clipboard
module S20 = Codex_diff_scan_braille_sidebar
module S21 = Codex_diff_scan_sidebar_document
module S22 = Codex_diff_scan_app_orchestration
module S23 = Codex_diff_scan_navigation_backend_config
module S24 = Codex_diff_scan_backend_cloud
module S25 = Codex_diff_scan_overview_cloud_config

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
  S25.filename_norm_standing_check
let verdict = "not-run"

let new_entries =
  [
    entry "census area totals"
      "tui crate census 53 areas"
      "codex_census_tui_crate"
      [ Golden_snapshot ]
      "ls upstream tui, wc/grep census vs registry"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "census inventory status split"
      "codex_inventory 936/593/0"
      "codex_census_tui_crate"
      [ Golden_snapshot ]
      "inventory entries by status"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "dispatch dot separate path"
      "app/event_dispatch.rs Dot"
      "codex_app_peer_orchestration_dispatch"
      [ Pty_key_sequence ]
      "PTY 100x30 dot event vs normal dispatch"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "dispatch exit arm window"
      "app/event_dispatch.rs exit mode"
      "codex_app_peer_orchestration_dispatch"
      [ Pty_key_sequence ]
      "PTY 100x30 ctrl-c twice inside/outside 2s"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "dispatch archive delete guards"
      "app/event_dispatch.rs archive/delete"
      "codex_app_peer_orchestration_dispatch"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 archive before thread start"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "routing owner claim foreign"
      "app/thread_routing.rs ownership"
      "codex_app_peer_orchestration_dispatch"
      [ Pty_screen ]
      "PTY 120x36 foreign-owned thread op"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "routing drain budget queue"
      "app/thread_routing.rs queued events"
      "codex_app_peer_orchestration_dispatch"
      [ Pty_key_sequence ]
      "PTY 100x30 20 queued events drain passes"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "routing same thread resume ignore"
      "app/thread_routing.rs resume"
      "codex_app_peer_orchestration_dispatch"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 resume active thread"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "routing turn permissions profile"
      "app/thread_routing.rs turn permissions"
      "codex_app_peer_orchestration_dispatch"
      [ Pty_screen ]
      "PTY 100x30 profile vs legacy sandbox override"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "input key route overlay chord"
      "app/input.rs key routing"
      "codex_app_peer_orchestration_dispatch"
      [ Pty_key_sequence ]
      "PTY 100x30 overlay, chord, keymap view open"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "input side backtrack esc reject"
      "app/input.rs backtrack esc"
      "codex_app_peer_orchestration_dispatch"
      [ Pty_key_sequence ]
      "PTY 120x36 esc in side pane"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "startup permission default cyber"
      "app/startup.rs fresh config"
      "codex_app_peer_orchestration_lifecycle"
      [ Pty_screen ]
      "PTY 100x30 cyber model explicit override"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "startup protected modal discard"
      "app/startup.rs protected view"
      "codex_app_peer_orchestration_lifecycle"
      [ Pty_key_sequence ]
      "PTY 100x30 keys during protected startup"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "lifecycle thread read error routes"
      "app/session_lifecycle.rs read errors"
      "codex_app_peer_orchestration_lifecycle"
      [ Pty_screen ]
      "PTY 100x30 terminal vs transient read error"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "lifecycle attach live discovered"
      "app/session_lifecycle.rs picker attach"
      "codex_app_peer_orchestration_lifecycle"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 agent picker select live/discovered"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "lifecycle adjacent wrap backfill"
      "app/session_lifecycle.rs adjacent"
      "codex_app_peer_orchestration_lifecycle"
      [ Pty_key_sequence ]
      "PTY 100x30 alt+right wrap past last agent"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "resume cloud interrupt navigation"
      "app/resume_preparation.rs cloud resume"
      "codex_app_peer_orchestration_lifecycle"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 navigate during cloud resume"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "new session default source order"
      "app/new_session.rs defaults"
      "codex_app_peer_orchestration_lifecycle"
      [ Pty_screen ]
      "PTY 100x30 session vs launch vs fallback model"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "thread views park retain reset"
      "app/thread_views.rs parked views"
      "codex_app_peer_orchestration_lifecycle"
      [ Pty_screen ]
      "PTY 120x36 park, reset, side retain"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "events replay skip routes"
      "app/thread_events.rs replay"
      "codex_app_peer_orchestration_events"
      [ Pty_screen ]
      "PTY 100x30 voice handoff private items replay"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "events parked turn mcp progress"
      "app/thread_events.rs parked/mcp"
      "codex_app_peer_orchestration_events"
      [ Pty_screen ]
      "PTY 100x30 parked turn, mcp progress switch"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "requests resolution own thread"
      "app/app_server_requests.rs correlation"
      "codex_app_peer_orchestration_events"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 colliding approvals two threads"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "reconnect offline overview retry"
      "app/reconnect.rs overview"
      "codex_app_peer_orchestration_events"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 offline retry vs exit confirm"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "side discard cleanup keep visible"
      "app/side.rs discard"
      "codex_app_peer_orchestration_events"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 side discard cleanup failure"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "census peer filename norm standing"
      "occx/lib/tui filename list"
      "codex_diff_scan_census_peer_orchestration"
      [ Golden_snapshot ]
      "each round ls filenames reject serial or non-semantic names"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
  ]

let new_entry_count = List.length new_entries
let cumulative_entry_count =
  S25.cumulative_entry_count + new_entry_count

let scan_registry_valid =
  let surfaces = List.map (fun e -> e.surface) new_entries in
  let old =
    List.map (fun e -> e.surface) S17.scan_entries
    @ List.map (fun e -> e.surface) S18.new_entries
    @ List.map (fun e -> e.surface) S19.new_entries
    @ List.map (fun e -> e.surface) S20.new_entries
    @ List.map (fun e -> e.surface) S21.new_entries
    @ List.map (fun e -> e.surface) S22.new_entries
    @ List.map (fun e -> e.surface) S23.new_entries
    @ List.map (fun e -> e.surface) S24.new_entries
    @ List.map (fun e -> e.surface) S25.new_entries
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
