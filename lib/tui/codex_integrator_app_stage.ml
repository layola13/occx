(* Integrator root wiring, app-orchestration stage:
   cumulative aliases, effect notes, scan/golden
   aggregation, rename debt for root aliases.  No root
   file edited; extends Codex_integrator_sidebar_stage.
   ococ reuse (header-named, no dune dep): mini/
   mini_live, tui_notty, tui_input, tui_dialog,
   permission.ml, tui_util.  0 moved. *)
module Prev = Codex_integrator_sidebar_stage
module Registry = Codex_integrator_alias_registry
module G = Codex_goldens_app_orchestration
module S = Codex_diff_scan_app_orchestration

let aliases_app_stage =
  [ ("Tui_app_account_activity",
     "Codex_tui.Codex_app_account_activity");
    ("Tui_app_config_feedback",
     "Codex_tui.Codex_app_config_feedback");
    ("Tui_app_agent_status_message",
     "Codex_tui.Codex_app_agent_status_message");
    ("Tui_goldens_app_orchestration",
     "Codex_tui.Codex_goldens_app_orchestration");
    ("Tui_diff_scan_app_orchestration",
     "Codex_tui.Codex_diff_scan_app_orchestration");
    ("Tui_integrator_app_stage",
     "Codex_tui.Codex_integrator_app_stage") ]

(* Root rename debt (integrator-owned file
   occx/lib/codex_integration.ml): the existing alias
   Tui_grapheme_emoji must retarget from the renamed
   grapheme-emoji module.  All other root Tui_* targets
   keep their names. *)
let root_alias_retargets =
  [ ("Tui_grapheme_emoji",
     "Codex_tui.Codex_grapheme_emoji_sequence") ]

let proposed_aliases_cumulative =
  Prev.proposed_aliases_cumulative @ aliases_app_stage

let aliases_valid =
  let names = List.map fst proposed_aliases_cumulative in
  List.length names = List.length (List.sort_uniq compare names)
  && List.for_all Registry.alias_shape_ok
       proposed_aliases_cumulative
  && List.for_all
       (fun name -> not (List.mem name Registry.root_aliases_present))
       names

let proposed_stages =
  Prev.proposed_stages
  @ [ (22, "Tui_app_account_config_agent_scan") ]

let stage_insertion_rule = Prev.stage_insertion_rule

type effect_note = {
  effect : string; tui_app : string; ococ_engine : string;
}

let effect_notes_app =
  [ { effect = "app-server account/config/feedback";
      tui_app = "email refresh, toggles, features, feedback staging plans";
      ococ_engine = "appserver track transport, injected" };
    { effect = "stdout paint";
      tui_app = "status cell, composer hint, notices, selection feedback";
      ococ_engine = "tui_notty paint, mini_live frames" };
    { effect = "mouse/selection";
      tui_app = "rendered selection routing, click replay, copy/open link";
      ococ_engine = "tui_notty mouse, tui_input selection" };
    { effect = "approval";
      tui_app = "file-change diff recovery before approval";
      ococ_engine = "permission.ml hybrid Once/Always/Reject" } ]

let scan_new_entry_count = S.new_entry_count
let scan_cumulative_entry_count = S.cumulative_entry_count
let scan_registry_valid = S.scan_registry_valid
let scan_pty_new_count = List.length S.pty_new_entries
let scan_narrow_resize_new_count =
  List.length S.narrow_resize_new_entries
let filename_norm_standing_check =
  S.filename_norm_standing_check

let golden_case_count_app = G.deciding_case_count
let recomputed_pins_hold_app = G.recomputed_pins_all_hold

type checklist_item = {
  item : string;
  state : [ `Done_tui_side | `Awaiting_integrator
          | `Post_hard_rule ];
}

let checklist =
  [ { item = "semantic filename rename, no serial/index names";
      state = `Done_tui_side };
    { item = "app account/config/agent orchestration bodies";
      state = `Done_tui_side };
    { item = "deciding goldens registered (app orchestration)";
      state = `Done_tui_side };
    { item = "differential scan +25 (169 cumulative)";
      state = `Done_tui_side };
    { item = "filename-norm standing scan registered";
      state = `Done_tui_side };
    { item = "apply aliases + stages + grapheme retarget root-side";
      state = `Awaiting_integrator };
    { item = "connect mini/notty/permission effects";
      state = `Awaiting_integrator };
    { item = "execute differential scan list (pty/key/byte)";
      state = `Post_hard_rule };
    { item = "crate/oracle/platform captures";
      state = `Post_hard_rule };
    { item = "login/dialogue flows + selftest run";
      state = `Post_hard_rule } ]

let checklist_counts =
  let count s =
    List.length (List.filter (fun i -> i.state = s) checklist)
  in
  (count `Done_tui_side, count `Awaiting_integrator,
   count `Post_hard_rule)
