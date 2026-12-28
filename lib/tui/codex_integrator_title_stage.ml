(* Integrator root wiring, round 17: cumulative aliases
   and stage for rounds 11-17, effect connections for
   the round-17 live bodies, differential scan-list and
   golden aggregation.  No root file is edited by this
   round; this module extends Codex_integrator_reflow_stage
   by one round so the integrator still applies one
   list, in order.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live scrollback+footer+loop,
   tui_notty paint/events/OSC/winsize, tui_input
   editor/grapheme, tui_dialog picker, permission.ml
   hybrid Once/Always/Reject popup, tui_util width
   engine.  Estimate: 0 lines moved. *)

module R16 = Codex_integrator_reflow_stage
module R15 = Codex_integrator_alias_registry
module G17 = Codex_goldens_title_table
module S17 = Codex_diff_scan_registry

let aliases_round17 =
  [ ("Tui_terminal_title_status", "Codex_tui.Codex_terminal_title_status");
    ("Tui_precision_table_text", "Codex_tui.Codex_precision_table_text");
    ("Tui_goldens_title_table", "Codex_tui.Codex_goldens_title_table");
    ("Tui_diff_scan_registry", "Codex_tui.Codex_diff_scan_registry");
    ("Tui_integrator_title_stage",
     "Codex_tui.Codex_integrator_title_stage") ]

let proposed_aliases_cumulative =
  R16.proposed_aliases_cumulative @ aliases_round17

let aliases_valid =
  let names = List.map fst proposed_aliases_cumulative in
  List.length names = List.length (List.sort_uniq compare names)
  && List.for_all R15.alias_shape_ok proposed_aliases_cumulative
  && List.for_all
       (fun name -> not (List.mem name R15.root_aliases_present))
       names

let proposed_stages =
  R16.proposed_stages
  @ [ (17, "Tui_title_status_table_text_scan") ]

let stage_insertion_rule = R16.stage_insertion_rule

(* Round-17 bodies behind the injected effects: stdout
   carries OSC 0 title / OSC 7501+21337 program status;
   env/terminal probe feeds title encoding, web-link and
   program-status support verdicts; clock/fs carry
   workspace-headline refresh and version.json dismissal;
   OS sleep monitor publishes into the shared mailbox;
   metrics counter takes terminal-size buckets. *)
type effect_note = {
  effect : string;
  tui_body17 : string;
  ococ_engine : string;
}

let effect_notes17 =
  [ { effect = "stdout+flush";
      tui_body17 =
        "set/clear title OSC 0, program status 7501/21337, dialog child records";
      ococ_engine = "tui_notty paint/OSC, mini_live loop" };
    { effect = "env/terminal probe";
      tui_body17 =
        "screen_active, VTE version, iTerm2/multiplexer, terminal name";
      ococ_engine = "tui_notty probe shape (injected verdicts)" };
    { effect = "clock";
      tui_body17 =
        "workspace headline 5min refresh, sleep observation instants";
      ococ_engine = "mini_live frame scheduling" };
    { effect = "filesystem";
      tui_body17 = "version.json read/dismiss write plan";
      ococ_engine = "config-track home resolution (injected)" };
    { effect = "OS sleep monitor";
      tui_body17 = "publish/replace/begin/observed_at mailbox state";
      ococ_engine = "platform oracle; no ococ equivalent" };
    { effect = "metrics";
      tui_body17 = "terminal-size bucket counter + launch tags";
      ococ_engine = "metrics track (injected), consent flag passthrough" };
    { effect = "stdin";
      tui_body17 =
        "user-prompt context heading, thread label / turn tip render";
      ococ_engine = "tui_input editor, tui_dialog picker" } ]

(* Differential scan list: registered, not executed. *)
let scan_entry_count = S17.scan_entry_count
let scan_registry_valid = S17.scan_registry_valid
let scan_pty_entry_count = List.length S17.pty_entries

let golden_case_count17 = G17.deciding_case_count
let recomputed_pins_hold17 = G17.recomputed_pins_all_hold

type checklist_item = {
  item : string;
  state : [ `Done_tui_side | `Awaiting_integrator
          | `Post_hard_rule ];
}

let checklist =
  [ { item = "round-17 live bodies transcribed";
      state = `Done_tui_side };
    { item = "round-17 precision corners transcribed";
      state = `Done_tui_side };
    { item = "round-17 deciding goldens registered";
      state = `Done_tui_side };
    { item = "differential scan list registered (48 surfaces)";
      state = `Done_tui_side };
    { item = "cumulative aliases rounds 11-17 validated";
      state = `Done_tui_side };
    { item = "apply aliases + stages root-side";
      state = `Awaiting_integrator };
    { item = "inject config domain_to_ascii (round 11)";
      state = `Awaiting_integrator };
    { item = "connect mini/notty/permission effects";
      state = `Awaiting_integrator };
    { item = "connect title/status/sleep/metrics effects (r17)";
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
