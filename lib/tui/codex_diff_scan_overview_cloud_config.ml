(* Differential scan list, agents overview / cloud rows /
   config persistence / background requests: registration
   only, NO capture executed.  25 NEW entries (220-244
   cumulative; entry 244 is the standing filename-norm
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
  S24.filename_norm_standing_check
let verdict = "not-run"

let new_entries =
  [
    entry "overview status group labels title"
      "app/agents_overview_view.rs group/title"
      "codex_app_agents_overview_rows_grouping"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 waiting working idle error rows, blank title"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "overview archive blank startup guards"
      "app/agents_overview.rs PendingArchive/blank/startup"
      "codex_app_agents_overview_rows_grouping"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 archive pending, blank release fail, unused startup"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "overview open dock offline selection"
      "app/agents_overview.rs open_agents_overview"
      "codex_app_agents_overview_rows_grouping"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 dock vs pane, offline notice, removal successor"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "overview grouping pinned status order"
      "app/agents_overview_grouping.rs visible_indices"
      "codex_app_agents_overview_rows_grouping"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 project directory status model, pinned archived"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "overview workspace group workers"
      "app/agents_overview_grouping.rs WorkspaceGroups"
      "codex_app_agents_overview_rows_grouping"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 many worktree cwds, cloud rows, reopen"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "overview search sort filter more"
      "app/agents_overview_view.rs search state"
      "codex_app_agents_overview_rows_grouping"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 search empty relevance, status filter, show more"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "overview discovery pinned paging"
      "app/agents_overview_discovery.rs list_pinned_threads"
      "codex_app_agents_overview_actions_discovery"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 pinned pages, repeated cursor, unsupported server"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "overview discovery merge search cursor"
      "app/agents_overview_discovery.rs next_batch/search"
      "codex_app_agents_overview_actions_discovery"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 cloud vs local sources, search relevance page"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "overview pins shared device resolve"
      "app/agents_overview_pins.rs target/resolve"
      "codex_app_agents_overview_actions_discovery"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 shared device both unknown, missing pin batch"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "overview actions archive delete pin"
      "app/agents_overview_actions.rs confirm/toggle"
      "codex_app_agents_overview_actions_discovery"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 archive delete pin unpin, sign-in failure"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "overview threads refresh usage details"
      "app/agents_overview_threads.rs + usage/details"
      "codex_app_agents_overview_actions_discovery"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 refresh coalesce, usage lines, detail preview"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "overview new worktree preload archive"
      "app/agents_overview_new.rs + preload/archive"
      "codex_app_agents_overview_actions_discovery"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 new worktree gates, cloud preview timeout"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "cloud rows access wanted capacity"
      "app/cloud_rows.rs check_access/update"
      "codex_app_cloud_rows_selection"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 revoked login, editing front, 128 cap"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "cloud rows observe notification retry"
      "app/cloud_rows.rs observe_cloud_row"
      "codex_app_cloud_rows_selection"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 disconnect, rename, closed, archived, truncated"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "cloud rows finish prepared selected"
      "app/cloud_rows.rs finish_cloud_row"
      "codex_app_cloud_rows_selection"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 prepared commit, selected install, error retry"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "cloud selection admission retry prompt"
      "app/cloud_rows/selection.rs Admission/prompt"
      "codex_app_cloud_rows_selection"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 cancel selection, retry draft vs submission"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "cloud focus editor gates install"
      "app/cloud_rows/selection.rs focus/install"
      "codex_app_cloud_rows_selection"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x36 voice fork permission gates, cross backend"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "cloud archived open verify timeout"
      "app/cloud_rows/selection.rs open_archived"
      "codex_app_cloud_rows_selection"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 archived open verify fail and success"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "config rebuild resume fallback"
      "app/config_persistence.rs rebuild/resume"
      "codex_app_config_persistence_permissions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 remote cwd rebuild, same cwd fallback"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "config permission select pending"
      "app/config_persistence.rs select_permission_profile"
      "codex_app_config_persistence_permissions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 builtin reselect, custom reselect, pending"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "config adopt attached server inherited"
      "app/config_persistence.rs adopt_*"
      "codex_app_config_persistence_permissions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 confirmed mismatch, builtin reviewer, inherited"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "config feature guardian overridden"
      "app/config_persistence.rs update_feature_flags"
      "codex_app_config_persistence_permissions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 guardian enable disable, overridden write"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "config memory reasoning theme pet"
      "app/config_persistence.rs memory/reasoning/sync"
      "codex_app_config_persistence_permissions"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 memory toggle reset, ultra clear, theme pet"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "background rate mcp plugin feedback"
      "app/background_requests.rs rate/mcp/plugins/feedback"
      "codex_app_background_requests_catalog"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 rate origins, mcp names, plugin 404, feedback zip"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
    entry "overview cloud config filename norm standing"
      "occx/lib/tui filename list"
      "codex_diff_scan_overview_cloud_config"
      [ Golden_snapshot ]
      "each round ls filenames reject serial or non-semantic names"
      "verdict not-run; async/handles injected, hybrid permission unchanged";
  ]

let new_entry_count = List.length new_entries
let cumulative_entry_count =
  S24.cumulative_entry_count + new_entry_count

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
