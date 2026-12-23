(* Crate goldens / deciding cases, backend registry/
   sessions/threads/events + cloud open/switch/reads.
   Registration only; no capture executed (hard rule,
   verdict not-run).  ococ reuse (header-named, no dune
   dep): mini/mini_live, tui_notty, tui_input,
   tui_dialog, permission.ml, tui_util.  0 lines moved. *)
module R = Codex_app_backend_registry_sessions
module T = Codex_app_backend_threads_events
module C = Codex_app_cloud_open_switch_reads
module S = Codex_diff_scan_backend_cloud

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
    case "registry first owner wins" Crate_data
      "conflicting observe for same thread"
      "first owner kept, false, warn"
      "last owner wins" Pin;
    case "registry disconnect keeps identity" Oracle_pty
      "disconnect cloud, label thread"
      "handle dropped, cloud label kept"
      "identity forgotten" Pin;
    case "skills lookup single flight" Oracle_pty
      "begin lookup twice"
      "second None until finish"
      "parallel lookups" Pin;
    case "skills finish stale id ignored" Crate_data
      "finish with old request id"
      "no publish, pending kept"
      "stale rows publish" Pin;
    case "skills error keeps checking" Oracle_pty
      "finish Err while login checking"
      "invalidate keeps checking, warn"
      "checking cleared" Pin;
    case "login slow check hides rows" Oracle_pty
      "check exceeds frame interval"
      "rows hidden, catalog kept, 15s spawn"
      "catalog retired" Pin;
    case "retire account lost all files" Crate_data
      "account access lost, two backends docs"
      "all cloud docs replaced, epoch reset"
      "only owner docs" Pin;
    case "discovered cloud replace slot" Oracle_pty
      "existing slot rediscovery"
      "ownership kept, old shutdown spawned"
      "new slot appended" Pin;
    case "sessions displayed names" Oracle_pty
      "slots cloud, local, third listening"
      "Cloud, Local, Connection 3"
      "registration names" Pin;
    case "preference key shape unique" Crate_data
      "key with space or duplicate"
      "assert, key unset"
      "key accepted" Pin;
    case "preferred listening fallback" Oracle_pty
      "preference key silent"
      "first listening backend"
      "no backend" Pin;
    case "next listening wraps excludes current" Oracle_pty
      "cycle past last listening"
      "wraps, current skipped"
      "current reselected" Pin;
    case "fair poll foreign request queued" Crate_data
      "non-owner server request arrives"
      "queued pending, scan continues"
      "delivered to wrong backend" Pin;
    case "resolved purges pending request" Oracle_pty
      "ServerRequestResolved after queue"
      "matching pending removed"
      "request resurfaces" Pin;
    case "discovery buffered false rejected" Oracle_pty
      "false buffered during modal"
      "login untrusted"
      "buffered success trusted" Pin;
    case "capture agents voice blocks" Crate_data
      "voice owner present, navigate"
      "no agent parked"
      "agents captured" Pin;
    case "restore agents original store" Oracle_pty
      "return to task root"
      "channel rebuilt from parked store"
      "fresh store replay" Pin;
    case "unsubscribe cloud pending keeps" Oracle_pty
      "cloud idle probe pending turn"
      "Ok false, store poll armed"
      "root forgotten" Pin;
    case "release warm slot newest root" Crate_data
      "three idle roots parked_at order"
      "newest reusable kept"
      "all released" Pin;
    case "release agent after root guard" Oracle_pty
      "agent root still parked"
      "agent kept this sweep"
      "agent released first" Pin;
    case "parked inventory closed gap" Oracle_pty
      "inventory ThreadClosed cloud row"
      "history gap marked"
      "stream continues" Pin;
    case "parked unexpected start truncated" Crate_data
      "subscribed turn start no completion"
      "buffer truncated, stream kept"
      "subscription retired" Pin;
    case "disconnect pin change taken" Oracle_pty
      "disconnect owner with pending pin"
      "pin change dropped, toggles retained-filtered"
      "pin applies later" Pin;
    case "polled lifecycle resets overview" Oracle_pty
      "non-selected ThreadArchived"
      "refresh cancelled, discovery reset"
      "overview stale" Pin;
    case "cloud inventory status known early" Crate_data
      "status change known overview thread"
      "track repaint, no refresh"
      "full refresh" Pin;
    case "environment picker error default" Oracle_pty
      "saved environments load error"
      "Default only, error subtitle"
      "picker empty" Pin;
    case "cloud open committing esc swallowed" Oracle_pty
      "Esc during Committing"
      "reader stays, no cancel"
      "back to center" Pin;
    case "cloud open snapshot revoked handle" Crate_data
      "catalog no longer current"
      "snapshot withheld"
      "stale preview shown" Pin;
    case "switch hint failed draft kept" Oracle_pty
      "switch fails after typing"
      "did-not-open hint, draft kept"
      "draft discarded" Pin;
    case "switch paste crlf normalized" Oracle_pty
      "paste CRLF and CR text"
      "LF only in composer"
      "raw CR inserted" Pin;
    case "task reads server cannot add" Crate_data
      "confirm mentions unselected target"
      "only selected admitted"
      "server target admitted" Pin;
    case "receipts uuid filename only" Oracle_pty
      "client id not uuid"
      "no receipt file written"
      "arbitrary filename" Pin;
    case "filename norm standing scan backend cloud" Oracle_pty
      "ls occx/lib/tui filenames this round"
      "no serial or non-semantic names"
      "rename debt accumulates" Pin;
  ]

let deciding_case_count = List.length deciding_cases
let verdict = "not-run"

let recomputed_pins =
  [ ("app_backend_registry_sessions",
     R.app_backend_registry_sessions_pins_hold);
    ("app_backend_threads_events",
     T.app_backend_threads_events_pins_hold);
    ("app_cloud_open_switch_reads",
     C.app_cloud_open_switch_reads_pins_hold);
    ("scan backend cloud valid", S.scan_registry_valid);
    ("scan backend cloud new 25", S.new_entry_count = 25);
    ("scan cumulative 219", S.cumulative_entry_count = 219) ]

let recomputed_pins_all_hold = List.for_all snd recomputed_pins

(* Upstream test counts by grep at 52baeae (fn count in
   the named test files, helpers included). *)
let upstream_test_counts =
  [ ("backend_sessions_tests_fns", 5);
    ("cloud_environments_tests_fns", 2);
    ("cloud_open_tests_fns", 3);
    ("cloud_task_reads_tests_fns", 1) ]
