(* Integrator root wiring, round 19: cumulative aliases
   rounds 11-19, stage 19, effect notes, scan/golden
   aggregation.  No root file edited; extends
   Codex_integrator_sleep_stage.  ococ reuse (header-named,
   no dune dep): mini/mini_live, tui_notty, tui_input,
   tui_dialog, permission.ml, tui_util.  0 moved. *)
module R18 = Codex_integrator_sleep_stage
module R15 = Codex_integrator_alias_registry
module G19 = Codex_goldens_blossom_daybreak
module S19 = Codex_diff_scan_blossom_clipboard

let aliases_round19 =
  [ ("Tui_blossom_geometry", "Codex_tui.Codex_blossom_geometry");
    ("Tui_clipboard_copy_grid",
     "Codex_tui.Codex_clipboard_copy_grid");
    ("Tui_precision_hyperlink_daybreak", "Codex_tui.Codex_precision_hyperlink_daybreak");
    ("Tui_goldens_blossom_daybreak",
     "Codex_tui.Codex_goldens_blossom_daybreak");
    ("Tui_diff_scan_blossom_clipboard", "Codex_tui.Codex_diff_scan_blossom_clipboard");
    ("Tui_integrator_blossom_stage",
     "Codex_tui.Codex_integrator_blossom_stage") ]

let proposed_aliases_cumulative =
  R18.proposed_aliases_cumulative @ aliases_round19

let aliases_valid =
  let names = List.map fst proposed_aliases_cumulative in
  List.length names = List.length (List.sort_uniq compare names)
  && List.for_all R15.alias_shape_ok proposed_aliases_cumulative
  && List.for_all
       (fun name -> not (List.mem name R15.root_aliases_present))
       names

let proposed_stages =
  R18.proposed_stages
  @ [ (19, "Tui_blossom_table_worker_hyperlink_daybreak_vis_scan") ]

let stage_insertion_rule = R18.stage_insertion_rule

type effect_note = {
  effect : string;
  tui_body19 : string;
  ococ_engine : string;
}

let effect_notes19 =
  [ { effect = "stdout paint";
      tui_body19 =
        "blossom field/coverage/lighting, OSC8 cell marking";
      ococ_engine = "tui_notty paint/OSC, mini_live frames" };
    { effect = "mouse/selection";
      tui_body19 =
        "table cell hit/copy, block ancestry, worker scopes";
      ococ_engine = "tui_input selection, tui_notty mouse" };
    { effect = "clipboard OS";
      tui_body19 =
        "worker leases, WSL writers, PRIMARY local route";
      ococ_engine = "platform oracle; UI emits escapes" };
    { effect = "model/program";
      tui_body19 = "daybreak per-turn + notice decisions";
      ococ_engine = "tui_dialog picker, config track" };
    { effect = "filesystem/browser";
      tui_body19 =
        "inline-vis resolve/link/materialize viewer plans";
      ococ_engine =
        "permission.ml confirm shape, workspace track" } ]

let scan_new_entry_count = S19.new_entry_count
let scan_cumulative_entry_count = S19.cumulative_entry_count
let scan_registry_valid = S19.scan_registry_valid
let scan_pty_new_count = List.length S19.pty_new_entries
let scan_narrow_resize_new_count =
  List.length S19.narrow_resize_new_entries

let golden_case_count19 = G19.deciding_case_count
let recomputed_pins_hold19 = G19.recomputed_pins_all_hold

type checklist_item = {
  item : string;
  state : [ `Done_tui_side | `Awaiting_integrator
          | `Post_hard_rule ];
}

let checklist =
  [ { item = "round-19 live/clipboard/precision bodies";
      state = `Done_tui_side };
    { item = "round-19 deciding goldens registered";
      state = `Done_tui_side };
    { item = "differential scan +24 (96 cumulative)";
      state = `Done_tui_side };
    { item = "cumulative aliases rounds 11-19 validated";
      state = `Done_tui_side };
    { item = "apply aliases + stages root-side";
      state = `Awaiting_integrator };
    { item = "inject config domain_to_ascii (round 11)";
      state = `Awaiting_integrator };
    { item = "connect mini/notty/permission effects";
      state = `Awaiting_integrator };
    { item = "connect blossom/worker/daybreak/vis effects (r19)";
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
