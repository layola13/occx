(* Integrator root wiring, overview/cloud/config stage:
   cumulative aliases, effect notes, scan/golden
   aggregation.  No root file edited; extends
   Codex_integrator_backend_cloud_stage.
   ococ reuse (header-named, no dune dep): mini/
   mini_live, tui_notty, tui_input, tui_dialog,
   permission.ml, tui_util.  0 moved. *)
module Prev = Codex_integrator_backend_cloud_stage
module Registry = Codex_integrator_alias_registry
module G = Codex_goldens_overview_cloud_config
module S = Codex_diff_scan_overview_cloud_config

let aliases_overview_cloud_config_stage =
  [ ("Tui_app_agents_overview_rows_grouping",
     "Codex_tui.Codex_app_agents_overview_rows_grouping");
    ("Tui_app_agents_overview_actions_discovery",
     "Codex_tui.Codex_app_agents_overview_actions_discovery");
    ("Tui_app_cloud_rows_selection",
     "Codex_tui.Codex_app_cloud_rows_selection");
    ("Tui_app_config_persistence_permissions",
     "Codex_tui.Codex_app_config_persistence_permissions");
    ("Tui_app_background_requests_catalog",
     "Codex_tui.Codex_app_background_requests_catalog");
    ("Tui_goldens_overview_cloud_config",
     "Codex_tui.Codex_goldens_overview_cloud_config");
    ("Tui_diff_scan_overview_cloud_config",
     "Codex_tui.Codex_diff_scan_overview_cloud_config");
    ("Tui_integrator_overview_cloud_config_stage",
     "Codex_tui.Codex_integrator_overview_cloud_config_stage") ]

let root_alias_retargets = Prev.root_alias_retargets

let proposed_aliases_cumulative =
  Prev.proposed_aliases_cumulative
  @ aliases_overview_cloud_config_stage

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
  @ [ (25, "Tui_overview_cloud_config_background_scan") ]

let stage_insertion_rule = Prev.stage_insertion_rule

type effect_note = {
  effect : string; tui_app : string; ococ_engine : string;
}

let effect_notes_overview_cloud_config =
  [ { effect = "app-server overview/cloud";
      tui_app = "discovery, pins, cloud rows admission";
      ococ_engine = "appserver track transport, injected" };
    { effect = "stdout paint";
      tui_app = "Command Center rows, grouping, retry picker";
      ococ_engine = "tui_notty paint, mini_live frames" };
    { effect = "mouse/keyboard";
      tui_app = "overview navigation, search, rename";
      ococ_engine = "tui_notty mouse, tui_input editor" };
    { effect = "filesystem config/pins";
      tui_app = "grouping edit, device pins, config writes";
      ococ_engine = "config track, injected" };
    { effect = "approval";
      tui_app = "archive/delete confirm, permission profile";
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

let golden_case_count_overview_cloud_config =
  G.deciding_case_count
let golden_verdict = G.verdict
let recomputed_pins_hold_overview_cloud_config =
  G.recomputed_pins_all_hold

type checklist_item = {
  item : string;
  state : [ `Done_tui_side | `Awaiting_integrator
          | `Post_hard_rule ];
}

let checklist =
  [ { item = "agents overview rows/grouping bodies";
      state = `Done_tui_side };
    { item = "agents overview actions/discovery/pins bodies";
      state = `Done_tui_side };
    { item = "cloud rows/selection bodies";
      state = `Done_tui_side };
    { item = "config persistence/permissions bodies";
      state = `Done_tui_side };
    { item = "background requests/catalog bodies";
      state = `Done_tui_side };
    { item = "deciding goldens registered (overview/cloud/config)";
      state = `Done_tui_side };
    { item = "differential scan +25 (244 cumulative, not-run)";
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
