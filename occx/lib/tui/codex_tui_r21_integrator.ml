(* Integrator root wiring, round 21: cumulative
   aliases rounds 11-21, stage 21, effect notes,
   scan/golden aggregation.  No root file edited;
   extends Codex_integrator_root20.  ococ reuse
   (header-named, no dune dep): mini/mini_live,
   tui_notty, tui_input, tui_dialog, permission.ml,
   tui_util.  0 moved. *)
module R20 = Codex_integrator_root20
module R15 = Codex_integrator_root15
module G21 = Codex_tui_r21_goldens
module S21 = Codex_diff_scan21

let aliases_round21 =
  [ ("Tui_r21_sidebar", "Codex_tui.Codex_tui_r21_sidebar");
    ("Tui_r21_document", "Codex_tui.Codex_tui_r21_document");
    ("Tui_r21_subagents",
     "Codex_tui.Codex_tui_r21_subagents");
    ("Tui_r21_input", "Codex_tui.Codex_tui_r21_input");
    ("Tui_r21_goldens", "Codex_tui.Codex_tui_r21_goldens");
    ("Tui_diff_scan21", "Codex_tui.Codex_diff_scan21");
    ("Tui_r21_integrator",
     "Codex_tui.Codex_tui_r21_integrator") ]

let proposed_aliases_cumulative =
  R20.proposed_aliases_cumulative @ aliases_round21

let aliases_valid =
  let names = List.map fst proposed_aliases_cumulative in
  List.length names = List.length (List.sort_uniq compare names)
  && List.for_all R15.alias_shape_ok proposed_aliases_cumulative
  && List.for_all
       (fun name -> not (List.mem name R15.root_aliases_present))
       names

let proposed_stages =
  R20.proposed_stages
  @ [ (21, "Tui_sidebar_app_document_subagents_input_scan") ]

let stage_insertion_rule = R20.stage_insertion_rule

type effect_note = {
  effect : string;
  tui_r21 : string;
  ococ_engine : string;
}

let effect_notes21 =
  [ { effect = "stdout paint";
      tui_r21 =
        "pane/document/close/subagent rows, footer plans";
      ococ_engine = "tui_notty paint/OSC, mini_live frames" };
    { effect = "mouse/selection";
      tui_r21 =
        "pointer press/release equality, chooser guards, document mouse";
      ococ_engine = "tui_notty mouse, tui_input selection" };
    { effect = "filesystem watch";
      tui_r21 =
        "folder caps, symlink/parent watch, cloud snapshot, windows poll plans";
      ococ_engine = "platform oracle; appserver fs track" };
    { effect = "desktop handoff";
      tui_r21 =
        "desktop request deadline/advance, path copy feedback";
      ococ_engine =
        "precision20 portal/LaunchServices plans, permission.ml shape" };
    { effect = "app-server threads";
      tui_r21 =
        "saved-chat flights, subagent outcomes, close/archive decisions";
      ococ_engine = "appserver track transport, injected" } ]

let scan_new_entry_count = S21.new_entry_count
let scan_cumulative_entry_count = S21.cumulative_entry_count
let scan_registry_valid = S21.scan_registry_valid
let scan_pty_new_count = List.length S21.pty_new_entries
let scan_narrow_resize_new_count =
  List.length S21.narrow_resize_new_entries

let golden_case_count21 = G21.deciding_case_count
let recomputed_pins_hold21 = G21.recomputed_pins_all_hold

type checklist_item = {
  item : string;
  state : [ `Done_tui_side | `Awaiting_integrator
          | `Post_hard_rule ];
}

let checklist =
  [ { item = "round-21 app/sidebar orchestration bodies";
      state = `Done_tui_side };
    { item = "round-21 deciding goldens registered";
      state = `Done_tui_side };
    { item = "differential scan +24 (144 cumulative)";
      state = `Done_tui_side };
    { item = "cumulative aliases rounds 11-21 validated";
      state = `Done_tui_side };
    { item = "apply aliases + stages root-side";
      state = `Awaiting_integrator };
    { item = "inject config domain_to_ascii (round 11)";
      state = `Awaiting_integrator };
    { item = "connect mini/notty/permission effects";
      state = `Awaiting_integrator };
    { item = "connect sidebar/document/watch/flight effects (r21)";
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
