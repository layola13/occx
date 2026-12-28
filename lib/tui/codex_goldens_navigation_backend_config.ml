(* Crate goldens / deciding cases, navigation +
   workspace + config panel + backend selection.
   Registration only; no capture executed (hard rule).
   ococ reuse (header-named, no dune dep): mini/
   mini_live, tui_notty, tui_input, tui_dialog,
   permission.ml, tui_util.  0 lines moved. *)
module N = Codex_app_agent_navigation_workspace
module C = Codex_app_config_panel_preferences
module B = Codex_app_backend_selection_switch
module S = Codex_diff_scan_navigation_backend_config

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
  [ case "navigation upsert keeps spawn order" Crate_data
      "re-upsert first agent closed with new role"
      "order unchanged, running cleared, path kept"
      "moved to end" Pin;
    case "navigation delayed activity no revive" Crate_data
      "stopped thread, running hint arrives"
      "stays stopped, path updated"
      "revived running" Pin;
    case "navigation refresh coalesce stale" Crate_data
      "same-root refresh twice, clear, stale finish"
      "second None, stale finish None"
      "last request wins" Pin;
    case "navigation hidden untracked no exclusion" Crate_data
      "archive notice for unknown thread, no refresh"
      "excluded set stays empty, thread stopped"
      "exclusion accumulates" Pin;
    case "navigation adjacent wraps skips hidden" Oracle_pty
      "alt+Right past hidden middle agent"
      "wraps to main in spawn order"
      "lands on hidden agent" Pin;
    case "navigation label path backticks" Oracle_pty
      "path-backed child displayed, root displayed"
      "`/root/first` vs Main [default]"
      "nickname label for both" Pin;
    case "workspace split minimum width" Oracle_pty
      "viewport widths 85 and 86, center 36"
      "no split at 85, split 36+2+48 at 86"
      "split shrinks chat below 48" Pin;
    case "workspace center width clamp" Crate_data
      "width 10 and 500 at total 100"
      "24 and 50"
      "unclamped stored width" Pin;
    case "workspace divider gutter ownership" Oracle_pty
      "drag on both gutter cells, fraction animating"
      "handle only at fraction 1.0, width 2"
      "single-cell handle during motion" Pin;
    case "workspace focus right needs return" Oracle_pty
      "pane-right press, can_return false"
      "swallowed, center keeps focus"
      "focus moves anyway" Pin;
    case "workspace mouse drag owner" Oracle_pty
      "press center, drag into conversation, release"
      "center owns drag/up outside its pane"
      "conversation steals selection" Pin;
    case "workspace ctrl-c exit" Oracle_pty
      "ctrl-c in dock, view does not handle"
      "Exit ShutdownFirst"
      "key forwarded to composer" Pin;
    case "config panel remote launch cwd" Crate_data
      "remote workspace, launch cwd differs from active"
      "preferences reload from launch cwd"
      "active cwd wins" Pin;
    case "config panel raw reasoning opt-out" Crate_data
      "launch config enables, active chat disabled, cwd differs"
      "stays disabled"
      "launch directory lifts opt-out" Pin;
    case "config panel summary overridden notice" Oracle_pty
      "requested auto, effective differs"
      "Saved overridden wording, cached pair stored"
      "plain saved wording" Pin;
    case "config panel summary cached fallback" Oracle_pty
      "effective equals requested, differs from fallback"
      "cached-settings wording"
      "plain saved wording" Pin;
    case "config panel save reload failure" Oracle_pty
      "edit applies, reload fails"
      "Saved but could not reload, no adoption"
      "adoption from stale settings" Pin;
    case "config panel notifications off clears test" Oracle_pty
      "disable notifications with test pending"
      "pending notification and test cleared"
      "test still fires" Pin;
    case "config panel vim notice" Oracle_pty
      "enable start-in-vim, effective"
      "Saved applies to new composers"
      "no notice" Pin;
    case "config panel notification test generation" Crate_data
      "schedule, reschedule attempt, stale timer fires"
      "already-scheduled wording, stale generation no-op"
      "second timer replaces first" Pin;
    case "backend blank release pin blocks" Crate_data
      "pending pin change with ready blank releases"
      "no release until pin settles"
      "release proceeds" Pin;
    case "backend blank guarded keep" Oracle_pty
      "blank thread pinned / unsent input / established"
      "marker cleared, session kept"
      "discarded as blank" Pin;
    case "backend switch voice gate order" Oracle_pty
      "voice owner plus unavailable connection"
      "unavailable error first, voice second"
      "voice error first" Pin;
    case "backend carry draft saved environment" Crate_data
      "saved env from other backend, cloud target"
      "environment not carried, preferred resolved"
      "foreign environment carried" Pin;
    case "backend trust cancel current task" Oracle_pty
      "trust prompt cancelled with thread displayed"
      "returns to current task, silent Ok"
      "exit or blank session" Pin;
    case "backend replaced blank discard" Oracle_pty
      "cloud switch, queued follow-ups on source"
      "source blank kept while queue exists"
      "source discarded" Pin;
    case "backend default host save failure" Oracle_pty
      "switch succeeds, default-host edit fails"
      "Switched but could not save wording, switch stands"
      "switch rolled back" Pin;
    case "backend resume warm root" Oracle_pty
      "loaded root prepared with handoff"
      "context switch without bootstrap, activate, bind"
      "full bootstrap anyway" Pin;
    case "backend resume bootstrap cancelled" Oracle_pty
      "cloud bootstrap cancelled by user"
      "silent continue, no picker error"
      "picker error shown" Pin;
    case "filename norm standing scan navigation" Crate_data
      "ls occx/lib/tui filenames this round"
      "no serial/index/non-semantic suffix names remain"
      "rename debt accumulates" Pin;
  ]

let deciding_case_count = List.length deciding_cases

let recomputed_pins =
  [ ("app_agent_navigation_workspace",
     N.app_agent_navigation_workspace_pins_hold);
    ("app_config_panel_preferences",
     C.app_config_panel_preferences_pins_hold);
    ("app_backend_selection_switch",
     B.app_backend_selection_switch_pins_hold);
    ("scan navigation valid", S.scan_registry_valid);
    ("scan navigation new 25", S.new_entry_count = 25);
    ("scan cumulative 194", S.cumulative_entry_count = 194) ]

let recomputed_pins_all_hold = List.for_all snd recomputed_pins

(* Upstream test counts by grep at 52baeae: agent_
   navigation inline tests 6; config_panel_tests fn
   count includes helpers, registered as grep count. *)
let upstream_test_counts =
  [ ("agent_navigation_tests", 6);
    ("config_panel_tests_fns", 44) ]
