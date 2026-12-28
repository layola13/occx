(* Crate goldens / deciding cases, agents overview /
   cloud rows / config persistence / background requests.
   Registration only; no capture executed (verdict
   not-run).  ococ reuse (header-named, no dune dep):
   mini/mini_live, tui_notty, tui_input, tui_dialog,
   permission.ml, tui_util.  0 lines moved. *)
module R = Codex_app_agents_overview_rows_grouping
module A = Codex_app_agents_overview_actions_discovery
module C = Codex_app_cloud_rows_selection
module P = Codex_app_config_persistence_permissions
module B = Codex_app_background_requests_catalog
module S = Codex_diff_scan_overview_cloud_config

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
    case "overview group waiting approval" Oracle_pty
      "active waiting approval vs working vs idle"
      "Needs input, Working, Ready labels" "status order" Pin;
    case "overview subagent error finished" Crate_data
      "system error subagent vs root"
      "subagent Inactive, root Needs input" "both Needs" Pin;
    case "overview title first line untitled" Oracle_pty
      "blank and multiline titles"
      "Untitled task, first line" "preview fallback" Pin;
    case "overview archive protects restored" Oracle_pty
      "pending archive restored target"
      "restored not protected" "archive blocks all" Pin;
    case "overview blank release retry" Crate_data
      "unsubscribe error current key"
      "RetryAfter current, warn" "released" Pin;
    case "overview grouping directory unpersisted" Oracle_pty
      "select Directory grouping"
      "no config write" "persisted directory" Pin;
    case "overview pinned rank before visible" Oracle_pty
      "pinned low rank vs recent unpinned"
      "pinned first by rank" "recency first" Pin;
    case "overview status grouping archived split" Oracle_pty
      "archived pinned vs unpinned same group"
      "archived unpinned after pinned" "group only" Pin;
    case "overview workspace workers capped" Crate_data
      "many cwds worktrees on"
      "max 4 workers, snapshot unresolved" "unbounded" Pin;
    case "overview search relevance empty" Oracle_pty
      "empty search relevance sort"
      "Updated effective" "Relevance kept" Pin;
    case "discovery pinned unsupported codes" Crate_data
      "server -32601 and archived no state db"
      "Ok None unsupported" "error propagates" Pin;
    case "discovery pinned repeated cursor" Crate_data
      "same next cursor twice"
      "repeated cursor error" "loop ends" Pin;
    case "discovery cloud other source exhausted" Oracle_pty
      "cloud next batch"
      "interactive only" "exec source queried" Pin;
    case "pins unknown no device target" Oracle_pty
      "shared unknown unpinned"
      "no pin target" "device pin allowed" Pin;
    case "pins shared and device notice" Oracle_pty
      "unpin shared with device pin"
      "Unpinned in Cloud plus device note" "silent" Pin;
    case "pins resolve batch deadline" Crate_data
      "many missing device pins"
      "batch 8, 2s, retry 10 recheck 60" "all at once" Pin;
    case "overview action confirm wording" Oracle_pty
      "archive delete confirm"
      "Archive/Delete quoted name, Cancel" "generic" Pin;
    case "overview usage lines" Oracle_pty
      "usage finish current pending"
      "Tokens in out, Est credits" "raw counts" Pin;
    case "cloud rows access revoked wording" Oracle_pty
      "login revoked vs catalog stale"
      "sign-in changed vs connection changed" "one error" Pin;
    case "cloud rows wanted editing front cap" Oracle_pty
      "editing key beyond 128 revealed"
      "editing first, truncate 128" "revealed order" Pin;
    case "cloud rows preload concurrency bypass" Crate_data
      "32 loading focused open"
      "focused bypasses, unfocused skips" "all skip" Pin;
    case "cloud rows retry backoff clamp" Crate_data
      "repeated row failure"
      "double clamp 1 to 30" "fixed retry" Pin;
    case "cloud selection admission drop revokes" Oracle_pty
      "cancel selection buffered success"
      "write revoked, preload kept" "send enabled" Pin;
    case "cloud focus voice gate" Oracle_pty
      "focus cloud during voice"
      "end voice error, no switch" "switch proceeds" Pin;
    case "cloud archived open unverified" Oracle_pty
      "archived open verify fails"
      "login cleared, check sign-in" "unarchive offered" Pin;
    case "config resume explicit only" Crate_data
      "no launch overrides resume"
      "RestoreFromThread" "launch defaults" Pin;
    case "config builtin already selected" Oracle_pty
      "reselect builtin profile"
      "no RPC, submit pending" "server roundtrip" Pin;
    case "config custom profile always server" Oracle_pty
      "reselect custom profile"
      "RPC reloads definition" "short circuit" Pin;
    case "config overridden feature sync" Oracle_pty
      "feature write overridden"
      "saved not applied, effective sync" "live applied" Pin;
    case "config guardian enable companions" Oracle_pty
      "enable guardian approval"
      "Approve for me, on-request, workspace-write"
      "flag only" Pin;
    case "config memory generation thread mode" Crate_data
      "toggle generate with thread"
      "thread memory mode set" "config only" Pin;
    case "background rate origin source timeout" Crate_data
      "periodic vs startup prefetch"
      "periodic active 15s, startup account unbounded"
      "uniform" Pin;
    case "background plugin error next step" Oracle_pty
      "404 shared plugin error"
      "workspace access next step" "raw error" Pin;
    case "background mcp closed agent omit" Crate_data
      "inventory closed agent thread"
      "thread id omitted" "closed id sent" Pin;
    case "filename norm standing scan overview cloud config"
      Oracle_pty
      "ls occx/lib/tui filenames this round"
      "no serial or non-semantic names"
      "rename debt accumulates" Pin;
  ]

let deciding_case_count = List.length deciding_cases
let verdict = "not-run"

let recomputed_pins =
  [ ("app_agents_overview_rows_grouping",
     R.app_agents_overview_rows_grouping_pins_hold);
    ("app_agents_overview_actions_discovery",
     A.app_agents_overview_actions_discovery_pins_hold);
    ("app_cloud_rows_selection",
     C.app_cloud_rows_selection_pins_hold);
    ("app_config_persistence_permissions",
     P.app_config_persistence_permissions_pins_hold);
    ("app_background_requests_catalog",
     B.app_background_requests_catalog_pins_hold);
    ("scan overview cloud config valid", S.scan_registry_valid);
    ("scan overview cloud config new 25", S.new_entry_count = 25);
    ("scan cumulative 244", S.cumulative_entry_count = 244) ]

let recomputed_pins_all_hold = List.for_all snd recomputed_pins

(* Upstream test counts by grep at 52baeae (fn count in
   named test files / inline test modules). *)
let upstream_test_counts =
  [ ("agents_overview_tests_fns", 75);
    ("agents_overview_actions_tests_fns", 22);
    ("agents_overview_discovery_tests_fns", 34);
    ("agents_overview_pins_tests_fns", 4);
    ("agents_overview_usage_tests_fns", 2);
    ("cloud_rows_tests_fns", 12);
    ("config_persistence_inline_test_fns", 21);
    ("background_requests_inline_test_fns", 10) ]
