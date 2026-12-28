(* Differential scan list, backend registry/sessions/
   threads/events + cloud open/switch/reads:
   registration only, NO capture executed (hard rule
   until 2026-12-24 07:36 CST).  25 NEW entries
   (195-219 cumulative; entry 219 is the standing
   filename-norm scan, rechecked every round).
   Verdict for every entry: not-run.  Global deviations
   as registry: oracle alpha.9 vs source 52baeae drift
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
module S23 = Codex_diff_scan_navigation_backend_config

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
  S23.filename_norm_standing_check

let verdict = "not-run"

let new_entries =
  [
    entry "backend registry ownership label routing"
      "app/backend_registry.rs observe/connect/disconnect"
      "codex_app_backend_registry_sessions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 two backends, conflicting thread owner, disconnect cloud"
      "verdict not-run; handles as tags";
    entry "cloud account skills lookup publish"
      "app/backend_registry.rs begin/finish_cloud_account_skills"
      "codex_app_backend_registry_sessions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 mention popup, refresh overlap, rows unchanged"
      "verdict not-run; catalog injected";
    entry "cloud login check slow hide"
      "app/backend_registry.rs check_cloud_login/finish"
      "codex_app_backend_registry_sessions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 slow login check, stale check id, access lost"
      "verdict not-run; frame interval injected";
    entry "cloud state retire epoch search"
      "app/backend_registry.rs retire_cloud_state"
      "codex_app_backend_registry_sessions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 cloud file open, connection lost vs account lost"
      "verdict not-run; sidebar docs other module";
    entry "discovered cloud register replace"
      "app/backend_registry.rs register_discovered_cloud"
      "codex_app_backend_registry_sessions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 discovery new owner and existing slot replace"
      "verdict not-run; async shutdown plan";
    entry "backend sessions slots names preference"
      "app/backend_sessions.rs slot/displayed_name/preference_key"
      "codex_app_backend_registry_sessions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 picker names Cloud Local Connection, bad key"
      "verdict not-run; picker tui_dialog shape";
    entry "backend sessions preferred next listening"
      "app/backend_sessions.rs preferred/next_listening_backend"
      "codex_app_backend_registry_sessions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 cycle listening backends wrap, preference hit"
      "verdict not-run; keymap injected";
    entry "backend sessions fair poll queue"
      "app/backend_sessions.rs next_event/next_update"
      "codex_app_backend_registry_sessions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 foreign server request queued, resolved purge, disconnect clear"
      "verdict not-run; tokio poll as plan";
    entry "cloud discovery confirm login"
      "app/backend_sessions.rs next_discovered_cloud/confirm_cloud_login"
      "codex_app_backend_registry_sessions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 buffered false during modal, queued input wins"
      "verdict not-run; credential read injected";
    entry "backend threads capture restore agents"
      "app/backend_threads.rs capture/restore_parked_agents"
      "codex_app_backend_threads_events"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 navigate root agents, voice owner blocks capture"
      "verdict not-run; views injected";
    entry "backend threads unsubscribe idle cloud"
      "app/backend_threads.rs unsubscribe_idle_thread"
      "codex_app_backend_threads_events"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 cloud pending turn keeps store, local unsubscribe"
      "verdict not-run; async unsubscribe plan";
    entry "backend threads release idle warm slot"
      "app/backend_threads.rs release_idle_threads"
      "codex_app_backend_threads_events"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 parked roots sorted, newest warm, agent after root"
      "verdict not-run; store locks as plan";
    entry "parked root event routing"
      "app/backend_threads.rs observe_parked_root_event"
      "codex_app_backend_threads_events"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 inventory closed gap, lagged forget, rate limit push"
      "verdict not-run; notifications as tags";
    entry "parked notification observe retire"
      "app/backend_threads.rs observe_parked_notification"
      "codex_app_backend_threads_events"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 unexpected turn start subscribed vs replay-only"
      "verdict not-run; store injected";
    entry "backend disconnect invalidate side"
      "app/backend_events.rs disconnect_backend"
      "codex_app_backend_threads_events"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 disconnect owner, pin change taken, views retired"
      "verdict not-run; hybrid permission unchanged";
    entry "polled backend event background routing"
      "app/backend_events.rs handle_polled_backend_event"
      "codex_app_backend_threads_events"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 non-selected lifecycle, resolved, voice delivery"
      "verdict not-run; app-server other track";
    entry "cloud inventory invalidate poll"
      "app/backend_events.rs invalidate/poll_cloud_inventory"
      "codex_app_backend_threads_events"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 status known return, dirty mark, pin check due"
      "verdict not-run; overview refresh plan";
    entry "cloud environment picker default error"
      "app/cloud_environments.rs loading_view/cloud_environment_picker"
      "codex_app_cloud_open_switch_reads"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 80x24 loading, error subtitle, search environments, Enter Default"
      "verdict not-run; picker tui_dialog shape";
    entry "cloud open preview reader phases"
      "app/cloud_open.rs preview_reader/set_phase/update_history"
      "codex_app_cloud_open_switch_reads"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 preparing footer, committing footer, identical snapshot"
      "verdict not-run; transcript cells injected";
    entry "cloud open event cancel navigation"
      "app/cloud_open.rs handle_cloud_open_event/wait_for_cloud_open"
      "codex_app_cloud_open_switch_reads"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 Esc back preparing, Esc committing swallowed, ctrl-c exit"
      "verdict not-run; pager keymap injected";
    entry "cloud switch restricted input hint"
      "app/cloud_switch_wait.rs handle_cloud_switch_event/show hint"
      "codex_app_cloud_open_switch_reads"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 type draft connecting, paste CRLF, ctrl-c modal gate"
      "verdict not-run; composer tui_input shape";
    entry "cloud switch drain fork handoff"
      "app/cloud_switch_wait.rs drain/wait_for_cloud_switch/finish handoff"
      "codex_app_cloud_open_switch_reads"
      [ Pty_screen; Pty_narrow_resize; Pty_key_sequence ]
      "PTY 100x30 resize 80x24 during drain, failed frame, fork cloud"
      "verdict not-run; clipboard deadlines plan";
    entry "cloud task reads record confirm"
      "app/cloud_task_reads.rs record/confirm/observe/refresh"
      "codex_app_cloud_open_switch_reads"
      [ Golden_snapshot ]
      "mention selection, server adds target attempt, revert reset"
      "verdict not-run; mention ids injected";
    entry "cloud task receipts retained proof"
      "app/cloud_task_reads.rs Receipts save/retained"
      "codex_app_cloud_open_switch_reads"
      [ Golden_snapshot ]
      "receipt uuid filename, legacy vs paginated first page limit"
      "verdict not-run; sha256 hex injected";
    entry "backend cloud filename norm standing"
      "occx/lib/tui filename list"
      "codex_diff_scan_backend_cloud"
      [ Golden_snapshot ]
      "each round ls filenames reject serial or non-semantic names"
      "verdict not-run; standing item";
  ]

let new_entry_count = List.length new_entries
let cumulative_entry_count =
  S23.cumulative_entry_count + new_entry_count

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
