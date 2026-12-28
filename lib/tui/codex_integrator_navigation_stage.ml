(* Integrator root wiring, navigation/backend/config
   stage: cumulative aliases, effect notes, scan/golden
   aggregation.  No root file edited; extends
   Codex_integrator_app_stage.
   ococ reuse (header-named, no dune dep): mini/
   mini_live, tui_notty, tui_input, tui_dialog,
   permission.ml, tui_util.  0 moved. *)
module Prev = Codex_integrator_app_stage
module Registry = Codex_integrator_alias_registry
module G = Codex_goldens_navigation_backend_config
module S = Codex_diff_scan_navigation_backend_config

let aliases_navigation_stage =
  [ ("Tui_app_agent_navigation_workspace",
     "Codex_tui.Codex_app_agent_navigation_workspace");
    ("Tui_app_config_panel_preferences",
     "Codex_tui.Codex_app_config_panel_preferences");
    ("Tui_app_backend_selection_switch",
     "Codex_tui.Codex_app_backend_selection_switch");
    ("Tui_goldens_navigation_backend_config",
     "Codex_tui.Codex_goldens_navigation_backend_config");
    ("Tui_diff_scan_navigation_backend_config",
     "Codex_tui.Codex_diff_scan_navigation_backend_config");
    ("Tui_integrator_navigation_stage",
     "Codex_tui.Codex_integrator_navigation_stage") ]

let root_alias_retargets = Prev.root_alias_retargets

let proposed_aliases_cumulative =
  Prev.proposed_aliases_cumulative @ aliases_navigation_stage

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
  @ [ (23, "Tui_navigation_workspace_backend_config_scan") ]

let stage_insertion_rule = Prev.stage_insertion_rule

type effect_note = {
  effect : string; tui_app : string; ococ_engine : string;
}

let effect_notes_navigation =
  [ { effect = "app-server backend/session";
      tui_app = "blank release, switch, resume, claim plans";
      ococ_engine = "appserver track transport, injected" };
    { effect = "stdout paint";
      tui_app = "dock split/divider, picker label, panel notices";
      ococ_engine = "tui_notty paint, mini_live frames" };
    { effect = "mouse/keyboard";
      tui_app = "workspace focus, drag owner, agent cycling";
      ococ_engine = "tui_notty mouse, tui_input editor" };
    { effect = "config persistence";
      tui_app = "preference edits, default host/environment";
      ococ_engine = "config track edits, injected" };
    { effect = "approval";
      tui_app = "pending-permission root switch block";
      ococ_engine = "permission.ml hybrid Once/Always/Reject" } ]

let scan_new_entry_count = S.new_entry_count
let scan_cumulative_entry_count = S.cumulative_entry_count
let scan_registry_valid = S.scan_registry_valid
let scan_pty_new_count = List.length S.pty_new_entries
let scan_narrow_resize_new_count =
  List.length S.narrow_resize_new_entries
let filename_norm_standing_check =
  S.filename_norm_standing_check

let golden_case_count_navigation = G.deciding_case_count
let recomputed_pins_hold_navigation =
  G.recomputed_pins_all_hold

type checklist_item = {
  item : string;
  state : [ `Done_tui_side | `Awaiting_integrator
          | `Post_hard_rule ];
}

let checklist =
  [ { item = "agent navigation + conversation workspace bodies";
      state = `Done_tui_side };
    { item = "config panel preference persistence bodies";
      state = `Done_tui_side };
    { item = "backend selection switch/resume bodies";
      state = `Done_tui_side };
    { item = "deciding goldens registered (navigation/backend/config)";
      state = `Done_tui_side };
    { item = "differential scan +25 (194 cumulative)";
      state = `Done_tui_side };
    { item = "filename-norm standing scan rechecked";
      state = `Done_tui_side };
    { item = "apply aliases + stage + grapheme retarget root-side";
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
