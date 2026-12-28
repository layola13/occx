(* Integrator root wiring, round 20: cumulative
   aliases rounds 11-20, stage 20, effect notes,
   scan/golden aggregation.  No root file edited;
   extends Codex_integrator_blossom_stage.  ococ reuse
   (header-named, no dune dep): mini/mini_live,
   tui_notty, tui_input, tui_dialog, permission.ml,
   tui_util.  0 moved. *)
module R19 = Codex_integrator_blossom_stage
module R15 = Codex_integrator_alias_registry
module G20 = Codex_goldens_braille_sidebar
module S20 = Codex_diff_scan_braille_sidebar

let aliases_round20 =
  [ ("Tui_braille_device_login", "Codex_tui.Codex_braille_device_login");
    ("Tui_sidebar_chooser_tabstrip", "Codex_tui.Codex_sidebar_chooser_tabstrip");
    ("Tui_precision_sidebar_file_image", "Codex_tui.Codex_precision_sidebar_file_image");
    ("Tui_goldens_braille_sidebar",
     "Codex_tui.Codex_goldens_braille_sidebar");
    ("Tui_diff_scan_braille_sidebar", "Codex_tui.Codex_diff_scan_braille_sidebar");
    ("Tui_integrator_braille_stage",
     "Codex_tui.Codex_integrator_braille_stage") ]

let proposed_aliases_cumulative =
  R19.proposed_aliases_cumulative @ aliases_round20

let aliases_valid =
  let names = List.map fst proposed_aliases_cumulative in
  List.length names = List.length (List.sort_uniq compare names)
  && List.for_all R15.alias_shape_ok proposed_aliases_cumulative
  && List.for_all
       (fun name -> not (List.mem name R15.root_aliases_present))
       names

let proposed_stages =
  R19.proposed_stages
  @ [ (20, "Tui_braille_device_sidebar_file_image_scan") ]

let stage_insertion_rule = R19.stage_insertion_rule

type effect_note = {
  effect : string;
  tui_body20 : string;
  ococ_engine : string;
}

let effect_notes20 =
  [ { effect = "stdout paint";
      tui_body20 =
        "Braille raster cells, chooser/tab/directory rows, image label";
      ococ_engine = "tui_notty paint/OSC, mini_live frames" };
    { effect = "mouse/selection";
      tui_body20 =
        "tab/row/footer targets, wheel scroll, hover styles";
      ococ_engine = "tui_notty mouse, tui_input selection" };
    { effect = "desktop handoff";
      tui_body20 =
        "portal/LaunchServices/ShellExecute file plans, identity guards";
      ococ_engine =
        "platform oracle; permission.ml confirm shape" };
    { effect = "app-server auth";
      tui_body20 =
        "device-login gate/provider/probe/event decisions";
      ococ_engine = "appserver track transport, injected" };
    { effect = "image protocol";
      tui_body20 =
        "sidebar image fit/cache/placement, kitty direct upload";
      ococ_engine = "tui_notty image lifecycle" } ]

let scan_new_entry_count = S20.new_entry_count
let scan_cumulative_entry_count = S20.cumulative_entry_count
let scan_registry_valid = S20.scan_registry_valid
let scan_pty_new_count = List.length S20.pty_new_entries
let scan_narrow_resize_new_count =
  List.length S20.narrow_resize_new_entries

let golden_case_count20 = G20.deciding_case_count
let recomputed_pins_hold20 = G20.recomputed_pins_all_hold

type checklist_item = {
  item : string;
  state : [ `Done_tui_side | `Awaiting_integrator
          | `Post_hard_rule ];
}

let checklist =
  [ { item = "round-20 braille/device/sidebar/file/image bodies";
      state = `Done_tui_side };
    { item = "round-20 deciding goldens registered";
      state = `Done_tui_side };
    { item = "differential scan +24 (120 cumulative)";
      state = `Done_tui_side };
    { item = "cumulative aliases rounds 11-20 validated";
      state = `Done_tui_side };
    { item = "apply aliases + stages root-side";
      state = `Awaiting_integrator };
    { item = "inject config domain_to_ascii (round 11)";
      state = `Awaiting_integrator };
    { item = "connect mini/notty/permission effects";
      state = `Awaiting_integrator };
    { item = "connect braille/sidebar/portal/device effects (r20)";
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
