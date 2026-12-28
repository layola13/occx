(* Crate goldens / deciding cases, census / peer app
   orchestration / selftest semantics.  Registration
   only; no capture executed (verdict not-run).
   ococ reuse (header-named, no dune dep): mini/
   mini_live, tui_notty, tui_input, tui_dialog,
   permission.ml, tui_util.  0 lines moved. *)
module C = Codex_census_tui_crate
module D = Codex_app_peer_orchestration_dispatch
module L = Codex_app_peer_orchestration_lifecycle
module E = Codex_app_peer_orchestration_events
module T = Codex_selftest_semantics_registry
module S = Codex_diff_scan_census_peer_orchestration

type capture_route =
  | Crate_data | Oracle_pty | Upstream_snapshot
  | Platform_oracle | Host_library

type classifier = Pin | Convention | Resolution | Inconclusive

type deciding_case = {
  name : string; route : capture_route; probe : string;
  pinned : string; alternative : string;
  classifier : classifier;
}

let case name route probe pinned alternative classifier =
  { name; route; probe; pinned; alternative; classifier }

let deciding_cases =
  [
    case "census totals pin" Crate_data
      "1529 files 678520 lines"
      "53 areas sum to totals" "area drift" Pin;
    case "inventory stub zero" Crate_data
      "surface/test/stub split"
      "936/593/0" "stub remains" Pin;
    case "dispatch dot separate" Oracle_pty
      "dot event dispatch"
      "separate path" "main match" Pin;
    case "exit arm second ctrl-c" Oracle_pty
      "ctrl-c inside 2s"
      "exit now" "re-arm" Pin;
    case "archive needs thread" Oracle_pty
      "archive before start"
      "reject wording" "queued archive" Pin;
    case "owner foreign reject" Crate_data
      "foreign claimed thread"
      "read-only wording" "steal ownership" Pin;
    case "drain budget eight" Crate_data
      "20 queued events"
      "8 per pass" "unbounded drain" Pin;
    case "same resume ignored" Oracle_pty
      "resume active"
      "already viewing" "reselect" Pin;
    case "turn permissions profile" Crate_data
      "profile available no override"
      "active profile" "legacy sandbox" Pin;
    case "keymap view blocks shortcuts" Oracle_pty
      "shortcut while keymap open"
      "composer route" "app shortcut" Pin;
    case "side backtrack esc" Oracle_pty
      "esc side pane"
      "rejected" "backtrack" Pin;
    case "cyber approve default" Oracle_pty
      "cyber no explicit"
      "approve for me" "ask default" Pin;
    case "explicit override kept" Crate_data
      "explicit plus cyber"
      "explicit kept" "cyber wins" Pin;
    case "read error terminal closed" Crate_data
      "terminal read error"
      "mark closed" "preserve live" Pin;
    case "include turns fallback" Crate_data
      "unmaterialized include-turns fail"
      "fallback no turns" "error surface" Pin;
    case "attach live first" Oracle_pty
      "live and discovered"
      "attach live" "restore discovered" Pin;
    case "adjacent wraps" Crate_data
      "last plus one"
      "first agent" "clamp" Pin;
    case "cloud resume navigation interrupt" Oracle_pty
      "navigate mid resume"
      "interrupt" "finish resume" Pin;
    case "default source order" Crate_data
      "launch only"
      "launch setting" "fallback" Pin;
    case "park needs account match" Crate_data
      "account mismatch"
      "cannot park" "park anyway" Pin;
    case "replay discarded fragment" Crate_data
      "discarded fragment"
      "skip replay" "replay all" Pin;
    case "mcp progress last only" Crate_data
      "five progress updates"
      "replay one" "replay five" Pin;
    case "colliding approvals own thread" Oracle_pty
      "same id two threads"
      "own thread only" "first match" Pin;
    case "auth refresh never unsupported" Crate_data
      "chatgpt auth refresh"
      "never unsupported" "reject unsupported" Pin;
    case "reconnect offline no retry" Oracle_pty
      "offline cannot retry"
      "unavailable overview" "retry loop" Pin;
    case "side cleanup keep visible" Oracle_pty
      "discard cleanup fails"
      "keep visible" "force discard" Pin;
    case "working dir busy reject" Oracle_pty
      "change dir while busy"
      "idle-only wording" "queue change" Pin;
    case "selftest fail fast" Crate_data
      "failing check"
      "FAIL name exit 1" "continue summary" Pin;
    case "selftest sections sixteen" Crate_data
      "section census"
      "16 sections 120 checks" "drift" Pin;
    case "filename norm standing census peer" Oracle_pty
      "ls occx/lib/tui filenames"
      "no serial names" "rename debt" Pin;
  ]

let deciding_case_count = List.length deciding_cases
let verdict = "not-run"

let recomputed_pins =
  [ ("census_tui_crate", C.census_tui_crate_pins_hold);
    ("app_peer_orchestration_dispatch",
     D.app_peer_orchestration_dispatch_pins_hold);
    ("app_peer_orchestration_lifecycle",
     L.app_peer_orchestration_lifecycle_pins_hold);
    ("app_peer_orchestration_events",
     E.app_peer_orchestration_events_pins_hold);
    ("selftest_semantics_registry",
     T.selftest_semantics_registry_pins_hold);
    ("scan census peer valid", S.scan_registry_valid);
    ("scan census peer new 25", S.new_entry_count = 25);
    ("scan cumulative 269", S.cumulative_entry_count = 269) ]

let recomputed_pins_all_hold = List.for_all snd recomputed_pins

(* Upstream test counts by grep at 52baeae (fn count in
   named files / test attributes). *)
let upstream_test_counts =
  [ ("event_dispatch_fns", 13);
    ("thread_routing_fns", 75);
    ("startup_fns", 23);
    ("session_lifecycle_fns", 43);
    ("thread_events_test_attrs", 13);
    ("app_server_requests_test_attrs", 10);
    ("side_test_attrs", 4);
    ("crate_test_attrs", 7407) ]
