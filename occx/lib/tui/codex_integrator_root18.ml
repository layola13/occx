(* Integrator root wiring, round 18: cumulative aliases
   and stage for rounds 11-18, effect connections for
   round-18 bodies, scan/golden aggregation.  No root
   file edited; extends Codex_integrator_root17.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live, tui_notty, tui_input,
   tui_dialog, permission.ml hybrid popup, tui_util.
   Estimate: 0 lines moved. *)

module R17 = Codex_integrator_root17
module R15 = Codex_integrator_root15
module G18 = Codex_crate_goldens18
module S18 = Codex_diff_scan18

let aliases_round18 =
  [ ("Tui_live_body18", "Codex_tui.Codex_live_body18");
    ("Tui_clipboard_editor18",
     "Codex_tui.Codex_clipboard_editor18");
    ("Tui_daemon_remote18", "Codex_tui.Codex_daemon_remote18");
    ("Tui_precision18", "Codex_tui.Codex_precision18");
    ("Tui_crate_goldens18", "Codex_tui.Codex_crate_goldens18");
    ("Tui_diff_scan18", "Codex_tui.Codex_diff_scan18");
    ("Tui_integrator_root18",
     "Codex_tui.Codex_integrator_root18") ]

let proposed_aliases_cumulative =
  R17.proposed_aliases_cumulative @ aliases_round18

let aliases_valid =
  let names = List.map fst proposed_aliases_cumulative in
  List.length names = List.length (List.sort_uniq compare names)
  && List.for_all R15.alias_shape_ok proposed_aliases_cumulative
  && List.for_all
       (fun name -> not (List.mem name R15.root_aliases_present))
       names

let proposed_stages =
  R17.proposed_stages
  @ [ (18, "Tui_sleep_blossom_tooltip_daemon_hyperlink_scan") ]

let stage_insertion_rule = R17.stage_insertion_rule

type effect_note = {
  effect : string;
  tui_body18 : string;
  ococ_engine : string;
}

let effect_notes18 =
  [ { effect = "OS sleep monitor";
      tui_body18 =
        "logind inhibitor / powerd notify / Win32 callback publish plans";
      ococ_engine = "platform oracle; mini_live voice owner" };
    { effect = "stdout paint";
      tui_body18 =
        "blossom Braille cells, tooltip lines, OSC8 hyperlink marking";
      ococ_engine = "tui_notty paint/OSC, mini_live scrollback" };
    { effect = "mouse/clock";
      tui_body18 =
        "stage click replay, 50ms frame, fade/spin visible-time clock";
      ococ_engine = "tui_notty events, mini_live frame scheduling" };
    { effect = "clipboard";
      tui_body18 =
        "markdown-copy selection + HTML rich format plans";
      ococ_engine = "tui_input selection, clipboard worker (r15)" };
    { effect = "daemon/app-server";
      tui_body18 =
        "exclusion/compatibility/recovery/menu/remote decisions";
      ococ_engine = "tui_dialog picker, permission.ml confirm shape" };
    { effect = "filesystem/git";
      tui_body18 =
        "trusted-file canonical verdicts, /diff warnings/headings";
      ococ_engine = "workspace-command track (injected)" };
    { effect = "network prewarm";
      tui_body18 = "announcement tip fetch plan (2s, cache-only read)";
      ococ_engine = "provider track HTTP (injected, deferred)" } ]

let scan_new_entry_count = S18.new_entry_count
let scan_cumulative_entry_count = S18.cumulative_entry_count
let scan_registry_valid = S18.scan_registry_valid
let scan_pty_new_count = List.length S18.pty_new_entries
let scan_narrow_resize_new_count =
  List.length S18.narrow_resize_new_entries

let golden_case_count18 = G18.deciding_case_count
let recomputed_pins_hold18 = G18.recomputed_pins_all_hold

type checklist_item = {
  item : string;
  state : [ `Done_tui_side | `Awaiting_integrator
          | `Post_hard_rule ];
}

let checklist =
  [ { item = "round-18 live/clipboard/daemon/precision bodies";
      state = `Done_tui_side };
    { item = "round-18 deciding goldens registered";
      state = `Done_tui_side };
    { item = "differential scan +24 (72 cumulative)";
      state = `Done_tui_side };
    { item = "cumulative aliases rounds 11-18 validated";
      state = `Done_tui_side };
    { item = "apply aliases + stages root-side";
      state = `Awaiting_integrator };
    { item = "inject config domain_to_ascii (round 11)";
      state = `Awaiting_integrator };
    { item = "connect mini/notty/permission effects";
      state = `Awaiting_integrator };
    { item = "connect sleep/blossom/daemon/remote effects (r18)";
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
