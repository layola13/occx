(* Integrator root wiring + crate-golden / oracle
   pty registration, round 15.

   State of the root as read at e3f4dd17 (read-only;
   no root file is edited by this round):
   occx/lib/codex_integration.ml carries exactly nine
   Tui_* aliases (slash, chatwidget, unicode_context,
   grapheme_emoji, bidi_paragraph, emoji_rgi,
   bidi_masking, paint_exec, ucd_delta) and
   occx/lib/codex_engine.ml carries the round-10
   body10_pipeline with Tui_surface_conventions
   seventh of eight.  Rounds 11-14 registered their
   proposed aliases/stages tui-side
   (Codex_root_engine_pipeline, Codex_integrator_followups); none
   have landed root-side yet.  This module is the
   cumulative, integrator-ready registration for
   rounds 12-15 plus the effect connections and the
   golden/oracle-pty registry aggregation, so the
   integrator applies one list, in order, instead of
   archaeology across four COVERAGE entries.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live scrollback+footer+loop,
   tui_notty paint/events/OSC/winsize, tui_input
   editor/grapheme kernel, tui_dialog picker,
   permission.ml hybrid Once/Always/Reject popup.
   Estimate: 0 lines moved. *)

module RW = Codex_root_engine_pipeline
module IS = Codex_integrator_followups
module GR = Codex_golden_registry

(* ---- root state as read ---- *)

let root_aliases_present =
  [ "Tui_slash"; "Tui_chatwidget"; "Tui_unicode_context";
    "Tui_grapheme_emoji"; "Tui_bidi_paragraph";
    "Tui_emoji_rgi"; "Tui_bidi_masking"; "Tui_paint_exec";
    "Tui_ucd_delta" ]

let root_pipeline_present = "body10_pipeline (8 stages)"
let tui_stage_position = 6 (* 0-based, seventh of eight *)

(* ---- cumulative proposed aliases, rounds 11-15 ---- *)

(* Pattern: module Tui_x = Codex_tui.Codex_x in
   codex_integration.ml.  Round 11 list is
   Codex_root_engine_pipeline.proposed_integration_aliases;
   rounds 12-15 add theirs below.  Historical
   pre-round-10 modules without aliases stay
   unaliased: the integrator aliases surface
   conventions, not every transcription module. *)
let aliases_round12 =
  [ ("Tui_precomputed_compare",
     "Codex_tui.Codex_precomputed_compare");
    ("Tui_crate_goldens", "Codex_tui.Codex_crate_goldens");
    ("Tui_golden_interpreter",
     "Codex_tui.Codex_golden_interpreter");
    ("Tui_integrator_followups",
     "Codex_tui.Codex_integrator_followups");
    ("Tui_precision_numeric_edges",
     "Codex_tui.Codex_precision_numeric_edges") ]

let aliases_round13 =
  [ ("Tui_custom_terminal_paint", "Codex_tui.Codex_custom_terminal_paint");
    ("Tui_daemon_menu_presentation", "Codex_tui.Codex_daemon_menu_presentation");
    ("Tui_remote_control", "Codex_tui.Codex_remote_control");
    ("Tui_backend_banner", "Codex_tui.Codex_backend_banner");
    ("Tui_precision_width_emoji_bidi", "Codex_tui.Codex_precision_width_emoji_bidi") ]

let aliases_round14 =
  [ ("Tui_tui_event_loop", "Codex_tui.Codex_tui_event_loop");
    ("Tui_clipboard_editor",
     "Codex_tui.Codex_clipboard_editor");
    ("Tui_git_diff_command", "Codex_tui.Codex_git_diff_command");
    ("Tui_precision_clock_color_goal", "Codex_tui.Codex_precision_clock_color_goal") ]

let aliases_round15 =
  [ ("Tui_clipboard_backend",
     "Codex_tui.Codex_clipboard_backend");
    ("Tui_clipboard_paste_image",
     "Codex_tui.Codex_clipboard_paste_image");
    ("Tui_emoji_data", "Codex_tui.Codex_emoji_data");
    ("Tui_fsmonitor_probe",
     "Codex_tui.Codex_fsmonitor_probe");
    ("Tui_integrator_alias_registry",
     "Codex_tui.Codex_integrator_alias_registry") ]

let proposed_aliases_cumulative =
  RW.proposed_integration_aliases @ aliases_round12
  @ aliases_round13 @ aliases_round14 @ aliases_round15

(* Validation as data: alias names unique, Tui_
   shaped, targets Codex_tui.Codex_* shaped, and no
   collision with aliases already present root-side. *)
let alias_shape_ok (alias, target) =
  String.length alias > 4
  && String.sub alias 0 4 = "Tui_"
  && String.length target > 15
  && String.sub target 0 15 = "Codex_tui.Codex"

let aliases_valid =
  let names = List.map fst proposed_aliases_cumulative in
  List.length names = List.length (List.sort_uniq compare names)
  && List.for_all alias_shape_ok proposed_aliases_cumulative
  && List.for_all
       (fun name -> not (List.mem name root_aliases_present))
       names

(* ---- stage registration ---- *)

(* One body stage per round, inserted immediately
   after the previous tui stage, keeping tui seventh
   of eight relative to neighbours (sandbox before,
   appserver after).  Stage names follow the round-11
   Tui_golden_registration proposal. *)
let proposed_stages =
  [ (11, "Tui_golden_registration");
    (12, "Tui_crate_golden_depth");
    (13, "Tui_live_paint_daemon");
    (14, "Tui_live_clipboard_diff");
    (15, "Tui_clipboard_backend_emoji_fsmonitor") ]

let stage_insertion_rule =
  "insert each round stage directly after the previous \
   tui stage in body10_pipeline order; never reorder \
   the eight track stages"

(* ---- effect connections ---- *)

(* Round-11 injected effects, now with the round
   13-15 bodies behind each: what the integrator
   connects, and to which transcribed semantics.
   Clipboard_and_osc52 and External_editor_spawn
   were placeholders at round 11; they now have
   full bodies. *)
type effect_connection = {
  effect : RW.injected_effect;
  tui_body : string;
  ococ_engine : string;
  state : IS.step_state;
}

let effect_connections =
  [ { effect = RW.Stdin_bytes;
      tui_body = "Codex_tui_event_loop event intake";
      ococ_engine = "tui_notty events + tui_input kernel";
      state = IS.Awaiting_integrator };
    { effect = RW.Stdout_sink;
      tui_body = "Codex_custom_terminal_paint + Codex_frame_sync";
      ococ_engine = "mini_live paint loop + tui_notty OSC";
      state = IS.Awaiting_integrator };
    { effect = RW.Terminal_size_query;
      tui_body = "Codex_custom_terminal_paint resize/viewport";
      ococ_engine = "tui_notty winsize";
      state = IS.Awaiting_integrator };
    { effect = RW.Clock_ms;
      tui_body =
        "Codex_terminal limiter + clipboard deadlines";
      ococ_engine = "mini_live frame scheduling";
      state = IS.Awaiting_integrator };
    { effect = RW.App_server_channel;
      tui_body = "Codex_daemon_menu_presentation + remote_control";
      ococ_engine = "root engine, no ococ analogue";
      state = IS.Awaiting_integrator };
    { effect = RW.Config_snapshot;
      tui_body = "Codex_root_engine_pipeline startup pipeline";
      ococ_engine = "config track, no ococ analogue";
      state = IS.Awaiting_integrator };
    { effect = RW.Domain_to_ascii_injection;
      tui_body = "Codex_integrator_followups parse_with";
      ococ_engine = "config track domain_to_ascii";
      state = IS.Awaiting_integrator };
    { effect = RW.Clipboard_and_osc52;
      tui_body =
        "Codex_clipboard_backend worker + paste_body";
      ococ_engine = "tui_notty OSC 52";
      state = IS.Awaiting_integrator };
    { effect = RW.External_editor_spawn;
      tui_body =
        "Codex_clipboard_editor run_editor + tui_event_loop \
         paused-input handoff";
      ococ_engine = "mini suspend/resume";
      state = IS.Awaiting_integrator } ]

let all_effects_connected_tui_side =
  List.length effect_connections
  = List.length RW.injected_effects
  && List.for_all
       (fun e ->
         List.exists (fun c -> c.effect = e) effect_connections)
       RW.injected_effects

(* Approval stays the CONTRACT section 9 hybrid:
   codex overlay wording/keybindings over ococ
   permission.ml Once/Always/Reject; round 13-15
   added no approval surface. *)
let approval_wiring = RW.approval_keybindings

(* ---- crate goldens / oracle pty registry ---- *)

(* Every deciding golden registered rounds 13-15,
   aggregated by id with its capture source class.
   Capture itself is post-hard-rule by instruction;
   this registry is what the integrator/selftest
   consumes when the deadline lifts.  Source classes
   decide the capture route: crate source is a data
   acquisition, oracle pty is a frame capture
   against /opt/hatch-image/bin/codex (never the
   occx binary), upstream tests are snapshot diffs,
   host/oracle platform cases need that platform. *)
type capture_route =
  | Crate_source_data
  | Oracle_pty_frame
  | Upstream_snapshot
  | Platform_oracle
  | Host_library_data

type registered_golden = {
  id : string;
  module_name : string;
  route : capture_route;
}

let route_of_source source =
  let has sub =
    let n = String.length source and m = String.length sub in
    let rec go i =
      i + m <= n
      && (String.sub source i m = sub || go (i + 1))
    in
    go 0
  in
  if has "pty" then Oracle_pty_frame
  else if has "crate" then Crate_source_data
  else if has "snapshot" || has "upstream" then
    Upstream_snapshot
  else if has "glibc" || has "musl" || has "host" then
    Host_library_data
  else Platform_oracle

let register module_name cases =
  List.map
    (fun (id, source) ->
      { id; module_name; route = route_of_source source })
    cases

let goldens_round14 =
  register "Codex_tui_event_loop"
    (List.map
       (fun (c : Codex_tui_event_loop.golden_case) -> (c.id, c.source))
       Codex_tui_event_loop.golden_cases)
  @ register "Codex_clipboard_editor"
      (List.map
         (fun (c : Codex_clipboard_editor.golden_case) ->
           (c.id, c.source))
         Codex_clipboard_editor.golden_cases)
  @ register "Codex_git_diff_command"
      (List.map
         (fun (c : Codex_git_diff_command.golden_case) ->
           (c.id, c.source))
         Codex_git_diff_command.golden_cases)
  @ register "Codex_precision_clock_color_goal"
      (List.map
         (fun (c : Codex_precision_clock_color_goal.golden_case) ->
           (c.id, c.source))
         Codex_precision_clock_color_goal.golden_cases)

let goldens_round15 =
  register "Codex_clipboard_backend"
    (List.map
       (fun (c : Codex_clipboard_backend.golden_case) ->
         (c.id, c.source))
       Codex_clipboard_backend.golden_cases)
  @ register "Codex_clipboard_paste_image"
      (List.map
         (fun (c : Codex_clipboard_paste_image.golden_case) ->
           (c.id, c.source))
         Codex_clipboard_paste_image.golden_cases)
  @ register "Codex_emoji_data"
      (List.map
         (fun (c : Codex_emoji_data.golden_case) ->
           (c.id, c.source))
         Codex_emoji_data.golden_cases)
  @ register "Codex_fsmonitor_probe"
      (List.map
         (fun (c : Codex_fsmonitor_probe.golden_case) ->
           (c.id, c.source))
         Codex_fsmonitor_probe.golden_cases)

let goldens_registered = goldens_round14 @ goldens_round15

let golden_ids_unique =
  let ids = List.map (fun g -> g.id) goldens_registered in
  List.length ids = List.length (List.sort_uniq compare ids)

let goldens_by_route route =
  List.filter (fun g -> g.route = route) goldens_registered

(* Oracle pty frame semantics: a frame capture is
   decidable only with complete provenance (oracle
   binary + version, terminal size, env, input
   script) per Codex_golden_registry; frames are
   sync-wrapped (Codex_frame_sync), history flush
   unwrapped, OSC 52/9 byte shapes from
   Codex_integrator_followups; own binary is never the
   oracle; version skew is a classification only
   with complete provenance (round-12 CONTRACT
   three-way diff).  Registration here pins which
   cases need frames vs data. *)
let oracle_pty_cases = goldens_by_route Oracle_pty_frame
let crate_data_cases = goldens_by_route Crate_source_data

let capture_gate = GR.hard_rule_deadline

(* ---- updated integrator checklist ---- *)

let checklist =
  [ ("parameterise url parse (parse_with)", IS.Done_tui_side);
    ("clipboard backend bodies (worker/primary/wsl)",
     IS.Done_tui_side);
    ("clipboard paste bodies (text/image/html)",
     IS.Done_tui_side);
    ("emoji-data table semantics + delta registry",
     IS.Done_tui_side);
    ("fsmonitor probe policy at tui boundary",
     IS.Done_tui_side);
    ("cumulative aliases rounds 11-15 registered",
     IS.Done_tui_side);
    ("golden/oracle-pty registry aggregated r14+r15",
     IS.Done_tui_side);
    ("inject config domain_to_ascii at root",
     IS.Awaiting_integrator);
    ("add cumulative aliases to codex_integration.ml",
     IS.Awaiting_integrator);
    ("add round stages 11-15 to codex_engine.ml",
     IS.Awaiting_integrator);
    ("connect mini/notty/permission/clipboard effects",
     IS.Awaiting_integrator);
    ("golden captures per registry", IS.Post_hard_rule);
    ("crate data acquisition (emojis/arboard/wl)",
     IS.Post_hard_rule);
    ("selftest run / login / dialogue", IS.Post_hard_rule) ]

let checklist_counts =
  let count state =
    List.length (List.filter (fun (_, s) -> s = state) checklist)
  in
  ( count IS.Done_tui_side,
    count IS.Awaiting_integrator,
    count IS.Post_hard_rule )

(* ---- corners ---- *)

let corner_aliases =
  aliases_valid
  && List.length proposed_aliases_cumulative
     = List.length RW.proposed_integration_aliases + 5 + 5
       + 4 + 5
  && all_effects_connected_tui_side
  && golden_ids_unique
  && List.length goldens_round15 = 5 + 5 + 5 + 4
  && checklist_counts = (7, 4, 3)

let corner_routes =
  route_of_source "oracle pty frame" = Oracle_pty_frame
  && route_of_source "emojis crate source" = Crate_source_data
  && route_of_source "upstream snapshot" = Upstream_snapshot
  && route_of_source "glibc nl_langinfo" = Host_library_data
  && route_of_source "WSL oracle" = Platform_oracle
