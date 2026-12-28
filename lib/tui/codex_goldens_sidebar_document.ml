(* Crate goldens / deciding cases, round 21.
   Registration only; no capture executed (hard rule).
   ococ reuse (header-named, no dune dep): mini/
   mini_live, tui_notty, tui_input, tui_dialog,
   permission.ml, tui_util.  0 lines moved. *)
module A = Codex_sidebar_orchestration
module D = Codex_sidebar_document
module G = Codex_sidebar_subagents
module I = Codex_sidebar_input_files
module S = Codex_diff_scan_sidebar_document

type capture_route =
  | Crate_data | Oracle_pty | Upstream_snapshot
  | Platform_oracle | Host_library

type classifier = Pin | Convention | Resolution | Inconclusive

type deciding_case = {
  name : string;
  route : capture_route;
  probe : string;
  pinned : string;
  alternative : string;
  classifier : classifier;
}

let case name route probe pinned alternative classifier =
  { name; route; probe; pinned; alternative; classifier }

let deciding_cases =
  [ case "show clears link history" Upstream_snapshot
      "manual switch vs restore_content"
      "show with changed content clears; restore keeps origins"
      "both keep" Pin;
    case "chat ready background fork" Upstream_snapshot
      "fork completes while chooser selected elsewhere"
      "visit inserted at front, selection unchanged"
      "visit appended" Pin;
    case "adjacent tab no visit" Crate_data
      "step -1/+1 with empty visits"
      "last/first tab respectively"
      "None" Pin;
    case "document title depth" Upstream_snapshot
      "same basename different parents"
      "depth = max common suffix + 1, capped parts"
      "basename only" Pin;
    case "link follow duplicate return" Upstream_snapshot
      "A -> B -> A successful"
      "history retains no second return point for A"
      "stack grows" Pin;
    case "return hidden origin" Oracle_pty
      "origin focus None"
      "dismiss(content), zoom cleared, returns true"
      "restore chooser" Pin;
    case "model queue width gate" Crate_data
      "width 99 vs 100"
      "MIN_SPLIT_WIDTH 100 blocks below"
      "any width" Pin;
    case "close losses temporary archive" Upstream_snapshot
      "temporary chat archive losses"
      "lose history, not remove-from-side-chats"
      "both listed" Pin;
    case "close confirmation tiny" Oracle_pty
      "area 30x10 long message"
      "Resize to review · Esc to cancel, no buttons"
      "clipped buttons" Pin;
    case "document source limits" Crate_data
      "code 1MiB+1 / 10001 lines; plain markdown large"
      "code+cloud-markdown capped; local markdown uncapped bytes"
      "all capped" Pin;
    case "document existing model user" Upstream_snapshot
      "model opens user tab other thread"
      "return None; same thread directory also None"
      "reuse always" Pin;
    case "model documents cap" Upstream_snapshot
      "9th model tab"
      "warning Close a model-opened sidebar tab..., None"
      "evict oldest" Pin;
    case "escape label order" Oracle_pty
      "link vs highlight vs neither"
      "clear link / clear highlight / close"
      "always close" Pin;
    case "path copy reveal" Upstream_snapshot
      "unconfirmed copy, pending dismissed"
      "reveal path unless pending reveal cleared by dismiss"
      "never reveal" Pin;
    case "desktop linux success clear" Platform_oracle
      "Linux handoff Ok"
      "Idle immediately, no Request sent feedback"
      "finished 4s" Pin;
    case "diff chunk continuation" Crate_data
      "patch 129 lines"
      "128-line chunks, stream continuation, empty italic label"
      "single cell" Pin;
    case "folder directory caps" Platform_oracle
      "2048th entry / name bytes 1MiB"
      "index < 2048 and bytes <= 1MiB else DirectoryTooLarge"
      "unbounded" Pin;
    case "watch symlink request" Platform_oracle
      "change under symlink target vs tab path"
      "symlink request matches target prefix only"
      "tab path always" Pin;
    case "open error os suffix" Crate_data
      "fs/readFile No such file (os error 2)"
      "File not found warning-bold + moved hint"
      "generic could not open" Pin;
    case "agent outcome retention" Upstream_snapshot
      "completed then idle/spawn hint"
      "done retained; only explicit start clears"
      "idle overwrites" Pin;
    case "agent row selectable" Upstream_snapshot
      "unconfirmed running vs confirmed starting"
      "both unselectable; statuses unavailable/Starting"
      "running selectable" Pin;
    case "pointer stale press" Oracle_pty
      "press, revision changes, release same target"
      "consumed, no action (press equality)"
      "release acts" Pin;
    case "chooser stale key guard" Oracle_pty
      "painted revision+choice both differ"
      "guard key, no open; one differing is safe"
      "either differing blocks" Pin;
    case "files merge confirmed cached" Upstream_snapshot
      "page merge with confirmed prefix + cached tail"
      "new, confirmed restored, confirmed boundary, cached restored"
      "replace all" Pin;
    case "saved flight cap waiting" Upstream_snapshot
      "2 active flights, third open"
      "Waiting; release sends StartQueuedSavedChat"
      "third flight starts" Pin;
    case "saved close check" Upstream_snapshot
      "ThreadClosed reported + live prepared"
      "thread_read NotLoaded/terminal => Closed, else Open/error"
      "install live" Pin;
  ]

let deciding_case_count = List.length deciding_cases

let recomputed_pins =
  [ ("sidebar_orchestration", A.sidebar_orchestration_pins_hold);
    ("sidebar_document", D.sidebar_document_pins_hold);
    ("sidebar_subagents", G.sidebar_subagents_pins_hold);
    ("sidebar_input_files", I.sidebar_input_files_pins_hold);
    ("scan21 valid", S.scan_registry_valid);
    ("scan21 new 24", S.new_entry_count = 24);
    ("scan21 cumulative 144", S.cumulative_entry_count = 144) ]

let recomputed_pins_all_hold =
  List.for_all snd recomputed_pins

(* Upstream inline test counts by grep at 52baeae. *)
let upstream_test_counts =
  [ ("sidebar_agent_status_tests", 4);
    ("sidebar_document_tests", 9);
    ("sidebar_files_tests", 9);
    ("sidebar_open_in_codex_tests", 1);
    ("sidebar_windows_preview_tests", 2);
    ("sidebar_document cloud_tests", 2);
    ("sidebar_document diff_tests", 2);
    ("sidebar_document path_actions_tests", 8);
    ("sidebar_chooser_hover_tests", 1);
    ("sidebar_file_path_tests", 7) ]
