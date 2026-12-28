(* Crate goldens / deciding cases, app orchestration.
   Registration only; no capture executed (hard rule).
   ococ reuse (header-named, no dune dep): mini/
   mini_live, tui_notty, tui_input, tui_dialog,
   permission.ml, tui_util.  0 lines moved. *)
module A = Codex_app_account_activity
module C = Codex_app_config_feedback
module M = Codex_app_agent_status_message
module S = Codex_diff_scan_app_orchestration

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
  [ case "account email stale identity" Crate_data
      "account change/reconnect during 30s read"
      "snapshot mismatch drops loaded event"
      "last response wins" Pin;
    case "account email non-chatgpt silent" Crate_data
      "api-key account response"
      "no event, no warning"
      "empty email event" Pin;
    case "activity pending reverse search" Upstream_snapshot
      "same call id finished older, unfinished newer"
      "newest unfinished member replaced"
      "oldest match" Pin;
    case "activity cleared transcript insert" Oracle_pty
      "clear while background command runs, then complete"
      "completed cell inserted fresh"
      "result dropped" Pin;
    case "activity reasoning page fold" Upstream_snapshot
      "hidden details between visible groups across page"
      "fold into older before join attempt"
      "join across hidden details" Pin;
    case "archived unarchive non-archived ignore" Crate_data
      "ThreadUnarchived on live channel"
      "no state change, no resume event"
      "resume anyway" Pin;
    case "archived writer conflict keeps flag" Oracle_pty
      "resume displayed archived thread, writer conflict"
      "archived flag kept, archived view stays"
      "flag cleared on attempt" Pin;
    case "backend preference chatgpt no id" Crate_data
      "ChatGPT auth without user id"
      "scope None, never local fallback"
      "local scope" Pin;
    case "backend preference cli env precedence" Crate_data
      "explicit CLI cloud environment, empty defaults"
      "saved env id=name shared=false, no catalog fetch"
      "defaults consulted" Pin;
    case "composer hint width two" Oracle_pty
      "width 2 and 3, no modal, following"
      "None at 2, usage notice width 1 at 3"
      "width 0 notice" Pin;
    case "config toggle queued equal success" Crate_data
      "queue same value while write in flight, success"
      "pending removed, notify once, no second write"
      "rewrite same value" Pin;
    case "config toggle queued error retry silent" Crate_data
      "queue differing value, first write errors"
      "retry writes, first error not notified"
      "error notified then retry" Pin;
    case "config toggle overridden effective" Crate_data
      "OkOverridden without enabled in effective value"
      "saved value None, picker cache unchanged"
      "requested value cached" Pin;
    case "feature memory legacy key" Crate_data
      "enable Memories for new threads"
      "both feature key and memory_tool edits written"
      "single edit" Pin;
    case "feature save contended" Oracle_pty
      "second save while first in progress"
      "exact in-progress warning + Err reply"
      "queued save" Pin;
    case "feedback log tail cap" Crate_data
      "client log 1MiB+100 bytes"
      "last 1048576 bytes staged"
      "first bytes staged" Pin;
    case "feedback zip unsupported method" Platform_oracle
      "feedback/save method unsupported"
      "Update the Codex server to save a feedback ZIP"
      "raw RPC error" Pin;
    case "file change approval stale pending" Oracle_pty
      "recovered changes but request no longer pending"
      "falls through to normal event handling"
      "approval shown anyway" Pin;
    case "footer selection warnings page key" Oracle_pty
      "warnings context, PageDown with selection"
      "selection cleared, event not consumed"
      "selection copies" Pin;
    case "history group interrupted itemless" Crate_data
      "interrupted turn, no items, loaded view"
      "group boundary emitted at carried end"
      "turn skipped" Pin;
    case "agent status dedupe latest" Upstream_snapshot
      "same item started then completed with new text"
      "completed summary once, chronological order"
      "both summaries" Pin;
    case "agent status preview last lines" Upstream_snapshot
      "activity wraps to 5 lines at width 40"
      "last 3 lines, indent 4"
      "first 3 lines" Pin;
    case "consolidation notice partition" Upstream_snapshot
      "notice between stream fragments"
      "fragments consolidate, notice after, order kept"
      "notice absorbed" Pin;
    case "consolidation empty preserve" Crate_data
      "no fragments, Preserve reflow, native width"
      "Preserve returned unchanged"
      "IfResizeReflowRan" Pin;
    case "filename norm standing scan" Crate_data
      "ls occx/lib/tui filenames each round"
      "no serial/index/non-semantic suffix names remain"
      "rename debt accumulates" Pin;
  ]

let deciding_case_count = List.length deciding_cases

let recomputed_pins =
  [ ("app_account_activity", A.app_account_activity_pins_hold);
    ("app_config_feedback", C.app_config_feedback_pins_hold);
    ("app_agent_status_message",
     M.app_agent_status_message_pins_hold);
    ("scan app valid", S.scan_registry_valid);
    ("scan app new 25", S.new_entry_count = 25);
    ("scan cumulative 169", S.cumulative_entry_count = 169) ]

let recomputed_pins_all_hold = List.for_all snd recomputed_pins

(* Upstream test counts by grep at 52baeae. *)
let upstream_test_counts =
  [ ("activity_groups_tests", 4);
    ("composer_hints_tests", 4);
    ("experimental_features_tests", 4);
    ("history_completion_tests", 3);
    ("agent_status_feed_tests", 2) ]
