(* Integrator root wiring, backend/cloud stage:
   cumulative aliases, effect notes, scan/golden
   aggregation.  No root file edited; extends
   Codex_integrator_navigation_stage.
   ococ reuse (header-named, no dune dep): mini/
   mini_live, tui_notty, tui_input, tui_dialog,
   permission.ml, tui_util.  0 moved. *)
module Prev = Codex_integrator_navigation_stage
module Registry = Codex_integrator_alias_registry
module G = Codex_goldens_backend_cloud
module S = Codex_diff_scan_backend_cloud

let aliases_backend_cloud_stage =
  [ ("Tui_app_backend_registry_sessions",
     "Codex_tui.Codex_app_backend_registry_sessions");
    ("Tui_app_backend_threads_events",
     "Codex_tui.Codex_app_backend_threads_events");
    ("Tui_app_cloud_open_switch_reads",
     "Codex_tui.Codex_app_cloud_open_switch_reads");
    ("Tui_goldens_backend_cloud",
     "Codex_tui.Codex_goldens_backend_cloud");
    ("Tui_diff_scan_backend_cloud",
     "Codex_tui.Codex_diff_scan_backend_cloud");
    ("Tui_integrator_backend_cloud_stage",
     "Codex_tui.Codex_integrator_backend_cloud_stage") ]

let root_alias_retargets = Prev.root_alias_retargets

let proposed_aliases_cumulative =
  Prev.proposed_aliases_cumulative @ aliases_backend_cloud_stage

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
  @ [ (24, "Tui_backend_cloud_registry_threads_scan") ]

let stage_insertion_rule = Prev.stage_insertion_rule

type effect_note = {
  effect : string; tui_app : string; ococ_engine : string;
}

let effect_notes_backend_cloud =
  [ { effect = "app-server backend/session";
      tui_app = "registry, fair poll, parked stores, event routing";
      ococ_engine = "appserver track transport, injected" };
    { effect = "stdout paint";
      tui_app = "environment picker, preview footer, switch hint";
      ococ_engine = "tui_notty paint, mini_live frames" };
    { effect = "mouse/keyboard";
      tui_app = "restricted switch input, reader navigation, paste";
      ococ_engine = "tui_notty mouse, tui_input editor" };
    { effect = "filesystem receipts";
      tui_app = "cloud mention turn locators, atomic write";
      ococ_engine = "config/protocol tracks, injected" };
    { effect = "approval";
      tui_app = "foreign server request queueing, resolved purge";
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

let golden_case_count_backend_cloud = G.deciding_case_count
let golden_verdict = G.verdict
let recomputed_pins_hold_backend_cloud =
  G.recomputed_pins_all_hold

type checklist_item = {
  item : string;
  state : [ `Done_tui_side | `Awaiting_integrator
          | `Post_hard_rule ];
}

let checklist =
  [ { item = "backend registry + sessions bodies";
      state = `Done_tui_side };
    { item = "backend threads + events bodies";
      state = `Done_tui_side };
    { item = "cloud environments/open/switch/reads bodies";
      state = `Done_tui_side };
    { item = "deciding goldens registered (backend/cloud)";
      state = `Done_tui_side };
    { item = "differential scan +25 (219 cumulative, not-run)";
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
