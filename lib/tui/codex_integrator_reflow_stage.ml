(* Integrator root wiring, round 16: cumulative aliases
   and stage for rounds 11-16, effect connections for
   the round-16 live bodies, golden registry aggregation.

   Root state unchanged since round 15 read (e3f4dd17):
   nine Tui_* aliases present, body10_pipeline; no root
   file is edited by this round.  This module extends
   Codex_integrator_alias_registry by one round so the
   integrator still applies one list, in order.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live scrollback+footer+loop,
   tui_notty paint/events/OSC/winsize, tui_input
   editor/grapheme, tui_dialog picker, permission.ml
   hybrid Once/Always/Reject popup.  Estimate: 0 lines
   moved. *)

module R15 = Codex_integrator_alias_registry
module G16 = Codex_goldens_reflow_motion

let aliases_round16 =
  [ ("Tui_transcript_reflow_motion", "Codex_tui.Codex_transcript_reflow_motion");
    ("Tui_precision_palette_motion", "Codex_tui.Codex_precision_palette_motion");
    ("Tui_goldens_reflow_motion", "Codex_tui.Codex_goldens_reflow_motion");
    ("Tui_integrator_reflow_stage",
     "Codex_tui.Codex_integrator_reflow_stage") ]

let proposed_aliases_cumulative =
  R15.proposed_aliases_cumulative @ aliases_round16

let aliases_valid =
  let names = List.map fst proposed_aliases_cumulative in
  List.length names = List.length (List.sort_uniq compare names)
  && List.for_all R15.alias_shape_ok proposed_aliases_cumulative
  && List.for_all
       (fun name -> not (List.mem name R15.root_aliases_present))
       names

let proposed_stages =
  R15.proposed_stages
  @ [ (16, "Tui_reflow_history_selection_motion") ]

let stage_insertion_rule = R15.stage_insertion_rule

(* Round-16 bodies behind the round-11 injected effects:
   stdout+flush now also carries insert-history scroll
   regions and OSC 10/11 palette queries; clock drives
   reflow debounce, multi-click, loading/shimmer frames;
   stdin mouse events drive rendered selection; config
   snapshot carries screen-reader marker/animations;
   OSC 52 copy is reached via is_copy_key. *)
type effect_note = {
  effect : string;
  tui_body16 : string;
  ococ_engine : string;
}

let effect_notes16 =
  [ { effect = "stdout+flush";
      tui_body16 =
        "insert_history_plan/write_spans_plan, palette query";
      ococ_engine = "tui_notty paint/OSC" };
    { effect = "clock";
      tui_body16 =
        "reflow debounce 75ms, multi-click 400ms, \
         loading 100ms, blink 600ms, shimmer sweeps";
      ococ_engine = "mini_live frame scheduling" };
    { effect = "stdin";
      tui_body16 = "rendered_selection handle_mouse/event";
      ococ_engine = "tui_notty events, tui_input editor" };
    { effect = "config snapshot";
      tui_body16 =
        "screen_reader marker/animations, system motion, \
         statusline metrics eligibility";
      ococ_engine = "config track snapshot (injected)" };
    { effect = "OSC 52";
      tui_body16 = "is_copy_key gate before clipboard copy";
      ococ_engine = "tui_notty OSC, clipboard backend r15" };
    { effect = "size";
      tui_body16 = "reflow note_width/visible_history_rows";
      ococ_engine = "tui_notty winsize, mini scrollback" } ]

(* Golden aggregation: rounds 14+15 registered cases
   (root15) plus round-16 deciding cases, ids unique
   across the union. *)
let goldens_round16 = G16.cases
let golden_ids16 = List.map (fun c -> c.G16.id) goldens_round16

let golden_ids_unique16 =
  List.length golden_ids16
  = List.length (List.sort_uniq compare golden_ids16)
  && R15.golden_ids_unique

let capture_gate = G16.capture_gate

type checklist_item = {
  item : string;
  state : [ `Done_tui_side | `Awaiting_integrator
          | `Post_hard_rule ];
}

let checklist =
  [ { item = "round-16 live bodies transcribed";
      state = `Done_tui_side };
    { item = "round-16 precision corners as predicates";
      state = `Done_tui_side };
    { item = "round-16 deciding goldens registered";
      state = `Done_tui_side };
    { item = "cumulative aliases rounds 11-16 validated";
      state = `Done_tui_side };
    { item = "apply aliases + stages root-side";
      state = `Awaiting_integrator };
    { item = "inject config domain_to_ascii (round 11)";
      state = `Awaiting_integrator };
    { item = "connect mini/notty/permission effects";
      state = `Awaiting_integrator };
    { item = "connect clock/mouse/palette effects (r16)";
      state = `Awaiting_integrator };
    { item = "crate/oracle/platform captures";
      state = `Post_hard_rule };
    { item = "pty byte-exact frames + selftest run";
      state = `Post_hard_rule };
    { item = "login/dialogue flows";
      state = `Post_hard_rule } ]

let checklist_counts =
  let count s =
    List.length (List.filter (fun i -> i.state = s) checklist)
  in
  (count `Done_tui_side, count `Awaiting_integrator,
   count `Post_hard_rule)
