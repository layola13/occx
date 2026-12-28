(* Differential scan list, round 21: registration
   only, NO capture executed (hard rule until
   2026-12-24 07:36 CST).  24 NEW entries (121-144
   cumulative).  Global deviations as round 17:
   oracle alpha.9 vs source 52baeae drift first;
   hybrid permission gate; copy-style ococ reuse
   (mini/notty/input/dialog/permission/tui_util, no
   dune dep); registered approximations (ThreadId/
   Uuid/PathUri strings, Style tags, async plans).
   TUI entries name PTY size + keys. *)
module S17 = Codex_diff_scan_registry
module S18 = Codex_diff_scan_sleep_daemon
module S19 = Codex_diff_scan_blossom_clipboard
module S20 = Codex_diff_scan_braille_sidebar

type compare_method = S17.compare_method =
  | Pty_screen | Pty_narrow_resize | Pty_key_sequence
  | Byte_stream | Golden_snapshot | Platform_oracle

type scan_entry = S17.scan_entry = {
  surface : string;
  upstream : string;
  occx_module : string;
  methods : compare_method list;
  keys_or_input : string;
  known_deviation : string;
}

let entry = S17.entry

let new_entries =
  [ entry "sidebar pane show restore history"
      "app/sidebar.rs show/restore_content"
      "codex_sidebar_orchestration"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x40; open chooser/chat/document/subagents, hide, restore, manual switch clears link history"
      "PaneMotion fraction injected; slide frames wall-clock";
    entry "sidebar pane tab visits adjacent"
      "app/sidebar.rs visit/recent/adjacent/selected_chat"
      "codex_sidebar_orchestration"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "PTY 100x30 -> 60x24; cycle tabs forward/back wrap, close selected, background fork ready"
      "visit order vs tab order pinned";
    entry "sidebar document title collisions"
      "app/sidebar.rs document_title"
      "codex_sidebar_orchestration"
      [ Golden_snapshot; Pty_screen ]
      "PTY 100x30 same basename in 3 dirs + identical path twice + Diff tab; widths 12/22"
      "document_label truncation engine injected";
    entry "sidebar discovery saved chats reorder"
      "app/sidebar.rs set_discovery/update_saved_chats"
      "codex_sidebar_orchestration"
      [ Golden_snapshot; Pty_key_sequence ]
      "PTY 80x24 discovery idle/loading/failed, saved list reorder/attach, Down/Enter"
      "app-server discovery other track; fixtures only";
    entry "sidebar link follow return"
      "app/sidebar_visibility.rs follow/return"
      "codex_sidebar_orchestration"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "PTY 120x40 -> 70x24; follow document/agent links A-B-A, Esc/close returns, hidden origin dismiss"
      "reading-state identity injected; zoom restore rule";
    entry "sidebar hide restore agent mismatch"
      "app/sidebar_visibility.rs hide/restore_sidebar"
      "codex_sidebar_orchestration"
      [ Pty_key_sequence ]
      "PTY 100x30 hide from main/sidebar focus, restore subagents detail present/absent/mismatched"
      "focus parent composer effect other track";
    entry "sidebar model document queue gate"
      "app/sidebar_model_documents.rs"
      "codex_sidebar_orchestration"
      [ Golden_snapshot; Pty_screen ]
      "PTY widths 99/100/140 queued model docs, zoomed, divider drag, panel focus, chat visible"
      "MIN_SPLIT_WIDTH 100; no live model request";
    entry "sidebar close confirmation geometry"
      "app/sidebar_close.rs Confirmation::paint/handle"
      "codex_sidebar_orchestration"
      [ Pty_screen; Pty_narrow_resize; Pty_key_sequence ]
      "PTY 80x24 and 30x10 close tab with losses; Tab/Left/Right/Enter/Esc, click Cancel/Close"
      "hybrid permission shape; textwrap approximated";
    entry "sidebar archive execute forget"
      "app/sidebar_close.rs execute/forget_archived"
      "codex_sidebar_orchestration"
      [ Pty_key_sequence; Golden_snapshot ]
      "PTY 100x30 archive temporary vs saved, displayed vs background, archived/deleted/unarchived notifications"
      "app-server archive/unsubscribe other track";
    entry "sidebar document loaded limits"
      "app/sidebar_document.rs loaded/go_to/source_target"
      "codex_sidebar_document"
      [ Golden_snapshot; Pty_screen ]
      "PTY 100x30 text 1MiB edge, 10000 lines edge, markdown vs code, location link column grapheme"
      "highlight/markdown engines injected; limits 1:1";
    entry "sidebar document folder navigate back"
      "app/sidebar_document.rs navigate"
      "codex_sidebar_document"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "PTY 90x28 folder -> subfolder -> file, Backspace back, restore choice/scroll, resize"
      "Directory geometry from sidebar_chooser_tabstrip";
    entry "sidebar document open existing model cap"
      "app/sidebar_document.rs open_document_tab"
      "codex_sidebar_document"
      [ Golden_snapshot; Pty_key_sequence ]
      "PTY 120x40 reopen same file folder/file/unknown, user vs model origin, 8 model tabs cap warning"
      "MAX_MODEL_DOCUMENTS 8; resolver injected";
    entry "sidebar document paint footer states"
      "app/sidebar_document.rs paint + footer.rs"
      "codex_sidebar_document"
      [ Pty_screen; Pty_narrow_resize; Byte_stream ]
      "PTY 100x30 and 55x18 loading/failed/image/directory/ready/snapshot, resize hint, Esc labels"
      "Style tags; 45ms selection tick wall-clock";
    entry "sidebar document input dispatch"
      "app/sidebar_document.rs handle_document_input"
      "codex_sidebar_document"
      [ Pty_key_sequence ]
      "PTY 100x30 Esc order desktop/scroll/search/link/highlight, Tab link cycle, Enter open, paste search, mouse drag"
      "TranscriptView interaction injected";
    entry "sidebar document path actions copy"
      "app/sidebar_document/path_actions.rs"
      "codex_sidebar_document"
      [ Pty_key_sequence; Golden_snapshot ]
      "PTY 80x24 c copy path confirmed/unconfirmed/busy, p toggle path, o/f desktop keys bound/unbound"
      "clipboard worker other module; 5s feedback";
    entry "sidebar document desktop request advance"
      "app/sidebar_document/desktop_request.rs"
      "codex_sidebar_document"
      [ Platform_oracle; Golden_snapshot ]
      "desktop handoff verify changed/busy/portal timeout/open timeout, Linux success clears, 4s expiry"
      "10s deadline + chooser timeout; platform oracle";
    entry "sidebar document diff tab refresh"
      "app/sidebar_document/diff.rs"
      "codex_sidebar_document"
      [ Pty_screen; Golden_snapshot ]
      "PTY 100x30 /diff empty/non-repo/error/large patch 128-line chunks, refresh same tab, stale cwd removal"
      "git runner host oracle; ANSI decode injected";
    entry "sidebar document watch folder symlink"
      "app/sidebar_document/watch.rs"
      "codex_sidebar_document"
      [ Platform_oracle; Golden_snapshot ]
      "folder 2048 entries/1MiB names edge, symlink target watch, cloud snapshot once, windows poll 5s/3s"
      "fs watch + cap-std host oracle; 3s folder timeout";
    entry "sidebar document open error headings"
      "app/sidebar_document/open_error.rs + image_actions.rs"
      "codex_sidebar_document"
      [ Golden_snapshot; Pty_narrow_resize ]
      "PTY 60x20 not-found/permission/too-large/manual-open/binary/windows, image unavailable buttons 21 wide"
      "error downcast kinds injected; wording 1:1";
    entry "sidebar subagent status retention"
      "app/sidebar_agent_status.rs observe/supersedes"
      "codex_sidebar_subagents"
      [ Golden_snapshot ]
      "seeded notifications spawn-after-complete, idle after done, starting after running, collab states"
      "outcome retention rules pinned; labels/glyphs 1:1";
    entry "sidebar subagent overview rows open"
      "app/sidebar_subagents.rs chooser_rows/open/close"
      "codex_sidebar_subagents"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 members confirmed/unconfirmed/starting, sort active/done, Enter agent, Esc return root/chooser"
      "navigation entries injected; picker name engine";
    entry "sidebar input pointer press release"
      "app/sidebar_input.rs handle_sidebar_pointer"
      "codex_sidebar_input_files"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "PTY 110x32 -> 65x22 click/middle-click tabs close/add/hide/overflow/row/footer/restore, stale press, strip wheel"
      "painted input-state equality gate; mouse oracle";
    entry "sidebar chooser input execute guards"
      "app/sidebar_input_chooser.rs decode/execute"
      "codex_sidebar_input_files"
      [ Pty_key_sequence ]
      "PTY 90x28 p file path, wheel +-3, waiting gate, stale revision+choice guard, Back/Hide/Open targets"
      "activation-key suppression injected";
    entry "sidebar files inventory loading flights"
      "app/sidebar_files.rs + sidebar_loading.rs"
      "codex_sidebar_input_files"
      [ Golden_snapshot; Pty_key_sequence ]
      "PTY 100x30 file pages cursor loop, review/voice filter, patch/image rows; saved chat flights cap 2, close-check, release queue"
      "history pagination + app-server other tracks; limit 100";
  ]

let new_entry_count = List.length new_entries
let cumulative_entry_count =
  S20.cumulative_entry_count + new_entry_count

let scan_registry_valid =
  let surfaces = List.map (fun e -> e.surface) new_entries in
  let old =
    List.map (fun e -> e.surface) S17.scan_entries
    @ List.map (fun e -> e.surface) S18.new_entries
    @ List.map (fun e -> e.surface) S19.new_entries
    @ List.map (fun e -> e.surface) S20.new_entries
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
