(* Integrator root wiring, census stage: cumulative
   aliases, effect notes, scan/golden aggregation.
   No root file edited; extends
   Codex_integrator_overview_cloud_config_stage.
   ococ reuse (header-named, no dune dep): mini/
   mini_live, tui_notty, tui_input, tui_dialog,
   permission.ml, tui_util.  0 moved. *)
module Prev = Codex_integrator_overview_cloud_config_stage
module Registry = Codex_integrator_alias_registry
module G = Codex_goldens_census_peer_orchestration
module S = Codex_diff_scan_census_peer_orchestration

let aliases_census_stage =
  [ ("Tui_census_tui_crate",
     "Codex_tui.Codex_census_tui_crate");
    ("Tui_app_peer_orchestration_dispatch",
     "Codex_tui.Codex_app_peer_orchestration_dispatch");
    ("Tui_app_peer_orchestration_lifecycle",
     "Codex_tui.Codex_app_peer_orchestration_lifecycle");
    ("Tui_app_peer_orchestration_events",
     "Codex_tui.Codex_app_peer_orchestration_events");
    ("Tui_selftest_semantics_registry",
     "Codex_tui.Codex_selftest_semantics_registry");
    ("Tui_goldens_census_peer_orchestration",
     "Codex_tui.Codex_goldens_census_peer_orchestration");
    ("Tui_diff_scan_census_peer_orchestration",
     "Codex_tui.Codex_diff_scan_census_peer_orchestration");
    ("Tui_integrator_census_stage",
     "Codex_tui.Codex_integrator_census_stage") ]

let root_alias_retargets = Prev.root_alias_retargets

let proposed_aliases_cumulative =
  Prev.proposed_aliases_cumulative @ aliases_census_stage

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
  @ [ (26, "Tui_census_peer_orchestration_scan") ]

let stage_insertion_rule = Prev.stage_insertion_rule

type effect_note = {
  effect : string; tui_app : string; ococ_engine : string;
}

let effect_notes_census =
  [ { effect = "app-server orchestration";
      tui_app = "dispatch, routing, lifecycle, reconnect";
      ococ_engine = "appserver track transport, injected" };
    { effect = "stdout paint";
      tui_app = "startup frame, overview, side panes";
      ococ_engine = "tui_notty paint, mini_live frames" };
    { effect = "mouse/keyboard";
      tui_app = "key routing, chords, picker selection";
      ococ_engine = "tui_notty mouse, tui_input editor" };
    { effect = "filesystem/worktree";
      tui_app = "working directory, managed worktree";
      ococ_engine = "config/tools tracks, injected" };
    { effect = "approval";
      tui_app = "turn permissions, colliding approvals";
      ococ_engine = "permission.ml hybrid Once/Always/Reject" } ]

let scan_new_entry_count = S.new_entry_count
let scan_cumulative_entry_count = S.cumulative_entry_count
let scan_registry_valid = S.scan_registry_valid
let scan_verdict = S.verdict
let scan_pty_new_count = List.length S.pty_new_entries
let scan_narrow_resize_new_count =
  List.length S.narrow_resize_new_entries
let filename_norm_standing_check =
  S.filename_norm_standing_check

let golden_case_count_census = G.deciding_case_count
let golden_verdict = G.verdict
let recomputed_pins_hold_census = G.recomputed_pins_all_hold

type checklist_item = {
  item : string;
  state : [ `Done_tui_side | `Awaiting_integrator
          | `Post_hard_rule ];
}

let checklist =
  [ { item = "tui crate census 53 areas classified";
      state = `Done_tui_side };
    { item = "peer dispatch/routing/input bodies";
      state = `Done_tui_side };
    { item = "peer lifecycle/startup/resume bodies";
      state = `Done_tui_side };
    { item = "peer events/requests/reconnect/side bodies";
      state = `Done_tui_side };
    { item = "selftest semantics registry";
      state = `Done_tui_side };
    { item = "deciding goldens registered (census/peer)";
      state = `Done_tui_side };
    { item = "differential scan +25 (269 cumulative, not-run)";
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
