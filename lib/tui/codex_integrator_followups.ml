(* Integrator steps, tui side (round 12).

   Executes, as far as this library can, the four
   integrator followups Codex_root_engine_pipeline registered:
   1. parameterise url parse + inject config
      domain_to_ascii -- done in Codex_url_whatwg
      (parse_with / web_destination_with / osc8_
      hyperlink_with / trusted_file_destination_with,
      unparameterised names keep subset semantics);
      this module is the injection record the root
      fills and the equivalence checks it must pass.
   2. proposed aliases + body11 stage -- validated
      here as data (uniqueness, target shape, stage
      position); adding them to root files remains the
      integrator's edit, outside occx/lib/tui.
   3. connect mini/notty effects -- the effect
      interpreter below: an effect program over the
      round-11 injected-effect boundary, interpreted
      against a recording backend with scripted inputs.
      This is the semantics the real mini/notty wiring
      must reproduce trace-for-trace; it performs no
      IO itself.
   4. golden captures -- Codex_golden_interpreter.

   ococ reuse (iron rule): mini/mini_live scrollback +
   footer + loop, tui_notty paint/events/OSC/winsize,
   tui_input editor/grapheme kernel, tui_dialog
   picker, permission.ml hybrid Once/Always/Reject
   popup, tui_util engine under Codex_buffer_grapheme_diff.
   No dune dependency per CONTRACT section 6; engines
   are named per effect exactly as round 11 mapped
   them, and the interpreter trace is the contract
   they are wired against. *)

module UW = Codex_url_whatwg
module IW = Codex_idna_domain_ascii
module RW = Codex_root_engine_pipeline
module FS = Codex_frame_sync
module GR = Codex_golden_registry

(* ---- 1. domain_to_ascii injection ---- *)

type injection = {
  domain_to_ascii : IW.tui_domain_to_ascii;
  (* true when the root injected config's full UTS #46
     through IW.adapt; false = round-10 subset *)
  is_full_uts46 : bool;
}

let subset_injection =
  { domain_to_ascii = UW.domain_to_ascii; is_full_uts46 = false }

let injection_of_config config =
  { domain_to_ascii = IW.adapt config; is_full_uts46 = true }

let parse injection input =
  UW.parse_with ~domain_to_ascii:injection.domain_to_ascii input

let web_destination injection destination =
  UW.web_destination_with
    ~domain_to_ascii:injection.domain_to_ascii destination

let osc8_hyperlink injection destination text =
  UW.osc8_hyperlink_with
    ~domain_to_ascii:injection.domain_to_ascii destination text

let trusted_file_destination injection destination =
  UW.trusted_file_destination_with
    ~domain_to_ascii:injection.domain_to_ascii destination

(* Injection invariants, checkable for any injected
   function, including config's: empty host handling
   and the file scheme must not flip, because the
   adapter (not the injected function) owns them.
   A wiring that breaks these is wrong however good
   its UTS #46 tables are. *)
let injection_preserves_empty_host injection =
  (match parse injection "file:///" with
   | Ok url -> url.UW.host = Some UW.Empty_host_value
   | Error _ -> false)
  && (match parse injection "http://" with
      | Error UW.Empty_host -> true
      | _ -> false)
  && web_destination injection "http://" = None
  && trusted_file_destination injection "file:///tmp/x" <> None

(* The forbidden-domain post-check runs on the injected
   function's output, so even a function that returns
   forbidden code points cannot smuggle them into a
   host: injection changes acceptance only through
   domain-to-ASCII itself. *)
let injection_cannot_smuggle_forbidden () =
  let hostile _cps = Ok "exa mple.com" in
  match
    UW.parse_with ~domain_to_ascii:hostile "http://example.com/"
  with
  | Error UW.Invalid_domain_character -> true
  | _ -> false

(* Subset equivalence: with the subset injected, the
   parameterised parser is the old parser, on probes
   spanning every divergence class round 11 named. *)
let subset_equivalence_probes =
  [ "http://example.com/"; "http:example.com";
    "https://EXAMPLE.COM:443/a/../b?x=1#frag";
    "file:///tmp/x"; "file://localhost/tmp/x";
    "http://127.1/"; "http://[::1]:8080/";
    "http://user:pass@example.com/";
    "http://example.com:99999/"; "mailto:someone@example.com";
    "http://xn--nxasmq6b.example/" ]

let subset_equivalence_holds =
  List.for_all
    (fun probe ->
      parse subset_injection probe = UW.parse probe
      && web_destination subset_injection probe
         = UW.web_destination probe)
    subset_equivalence_probes

(* ---- 2. aliases + stage validation ---- *)

type alias_problem =
  | Duplicate_alias_name of string
  | Alias_name_shape of string
  | Alias_target_shape of string
  | Alias_target_not_tui_module of string

(* The tui modules an alias may target: this library's
   own module list, as registered in the dune file.
   Round-12 modules are included so their aliases can
   be proposed in the same step. *)
let tui_module_names =
  [ "Codex_url_whatwg"; "Codex_frame_sync";
    "Codex_emoji_registry"; "Codex_bidi_conventions";
    "Codex_golden_registry"; "Codex_emoji_registration";
    "Codex_idna_domain_ascii"; "Codex_root_engine_pipeline";
    "Codex_precomputed_compare"; "Codex_crate_goldens";
    "Codex_golden_interpreter"; "Codex_integrator_followups";
    "Codex_precision_numeric_edges"; "Codex_bidi_masking";
    "Codex_paint_exec"; "Codex_ucd_delta" ]

let proposed_aliases_round12 =
  RW.proposed_integration_aliases
  @ [ ("Tui_precomputed_compare",
       "Codex_tui.Codex_precomputed_compare");
      ("Tui_crate_goldens", "Codex_tui.Codex_crate_goldens");
      ("Tui_golden_interpreter",
       "Codex_tui.Codex_golden_interpreter");
      ("Tui_integrator_followups",
       "Codex_tui.Codex_integrator_followups");
      ("Tui_precision_numeric_edges",
       "Codex_tui.Codex_precision_numeric_edges") ]

let validate_aliases aliases =
  let names = List.map fst aliases in
  let problems = ref [] in
  List.iter
    (fun (name, target) ->
      if List.length (List.filter (( = ) name) names) > 1 then
        problems := Duplicate_alias_name name :: !problems;
      if
        String.length name < 5
        || String.sub name 0 4 <> "Tui_"
      then problems := Alias_name_shape name :: !problems;
      let prefix = "Codex_tui." in
      if
        String.length target <= String.length prefix
        || String.sub target 0 (String.length prefix) <> prefix
      then problems := Alias_target_shape target :: !problems
      else begin
        let module_name =
          String.sub target (String.length prefix)
            (String.length target - String.length prefix)
        in
        if not (List.mem module_name tui_module_names) then
          problems :=
            Alias_target_not_tui_module target :: !problems
      end)
    aliases;
  List.rev !problems

let aliases_valid = validate_aliases proposed_aliases_round12 = []

(* Stage position: tui seventh of eight (round 11),
   golden registration after it, appserver last.  The
   integrator inserts body11 without reordering the
   existing stages; this predicate is the check. *)
let stage_insertion_ok stages =
  let rec index_of x i = function
    | [] -> None
    | y :: rest -> if x = y then Some i else index_of x (i + 1) rest
  in
  match
    ( index_of "Tui_surface_conventions" 0 stages,
      index_of RW.proposed_body11_tui_stage 0 stages,
      index_of "Appserver_exec_body" 0 stages )
  with
  | Some tui, Some golden, Some appserver ->
      tui < golden && golden < appserver
  | _ -> false

(* ---- 3. mini/notty effect interpreter ---- *)

(* Effect program over the round-11 boundary.  Each
   constructor names its ococ engine; the interpreter
   records a trace the real wiring must reproduce. *)
type effect =
  | Enter_terminal (* tui_notty: raw mode, kitty, focus, paste *)
  | Paint_startup_draft of string (* mini_live footer *)
  | Paint_frame of string (* mini_live + tui_notty, sync-wrapped *)
  | Flush_history of string (* mini scrollback *)
  | Read_stdin (* tui_notty events + tui_input *)
  | Query_size (* tui_notty winsize *)
  | Read_clock (* mini_live frame scheduling *)
  | Emit_osc52 of string (* tui_notty OSC 52 *)
  | Emit_osc9 of string (* notification *)
  | Spawn_external_editor (* mini suspend/resume *)
  | Approval_popup (* permission.ml hybrid gate *)
  | Restore_terminal (* unconditional, round 11 *)

let engine_for_effect = function
  | Enter_terminal | Restore_terminal ->
      RW.ococ_engine_for RW.Stdout_sink
  | Paint_startup_draft _ | Paint_frame _ | Flush_history _ ->
      RW.ococ_engine_for RW.Stdout_sink
  | Read_stdin -> RW.ococ_engine_for RW.Stdin_bytes
  | Query_size -> RW.ococ_engine_for RW.Terminal_size_query
  | Read_clock -> RW.ococ_engine_for RW.Clock_ms
  | Emit_osc52 _ -> RW.ococ_engine_for RW.Clipboard_and_osc52
  | Emit_osc9 _ -> RW.ococ_engine_for RW.Stdout_sink
  | Spawn_external_editor ->
      RW.ococ_engine_for RW.External_editor_spawn
  | Approval_popup -> "permission.ml hybrid Once/Always/Reject"

type scripted_inputs = {
  stdin_chunks : string list;
  sizes : (int * int) list;
  clock_ms : int list;
  approval_replies : RW.approval_reply list;
  fail_at : int option; (* effect index that raises *)
}

type trace_entry = {
  index : int;
  effect_name : string;
  engine : string;
  bytes_out : string; (* "" when the effect emits nothing *)
  value : string; (* scripted value consumed, if any *)
}

type run_result = {
  trace : trace_entry list;
  stdout : string; (* concatenation of bytes_out *)
  restored : bool;
  failure : string option;
  inputs_left : scripted_inputs;
}

let effect_name = function
  | Enter_terminal -> "enter_terminal"
  | Paint_startup_draft _ -> "paint_startup_draft"
  | Paint_frame _ -> "paint_frame"
  | Flush_history _ -> "flush_history"
  | Read_stdin -> "read_stdin"
  | Query_size -> "query_size"
  | Read_clock -> "read_clock"
  | Emit_osc52 _ -> "emit_osc52"
  | Emit_osc9 _ -> "emit_osc9"
  | Spawn_external_editor -> "spawn_external_editor"
  | Approval_popup -> "approval_popup"
  | Restore_terminal -> "restore_terminal"

(* Byte shapes: frames are sync-wrapped (round 10),
   history flush is not, OSC 52/9 use the terminal
   alphabet.  Startup draft paints inside one
   sync_update (round 10 wrap sites). *)
let effect_bytes = function
  | Paint_frame frame -> FS.wrap_frame frame
  | Paint_startup_draft draft -> FS.wrap_frame draft
  | Flush_history text -> text
  | Emit_osc52 payload ->
      "\x1b]52;c;" ^ payload ^ "\x07"
  | Emit_osc9 message -> "\x1b]9;" ^ message ^ "\x07"
  | Enter_terminal | Restore_terminal | Read_stdin | Query_size
  | Read_clock | Spawn_external_editor | Approval_popup -> ""

(* The interpreter: run effects in order, consume
   scripted inputs, stop at the injected failure --
   but Restore_terminal runs unconditionally after a
   failure if the program entered the terminal,
   mirroring TerminalRestoreGuard (round 11: restore
   on every exit path, result precedence to the
   original failure). *)
let interpret inputs program =
  let trace = ref [] in
  let stdout = Buffer.create 256 in
  let stdin = ref inputs.stdin_chunks in
  let sizes = ref inputs.sizes in
  let clock = ref inputs.clock_ms in
  let replies = ref inputs.approval_replies in
  let entered = ref false in
  let restored = ref false in
  let failure = ref None in
  let pop r default =
    match !r with
    | [] -> default
    | x :: rest -> r := rest; x
  in
  let record index effect value =
    let bytes = effect_bytes effect in
    Buffer.add_string stdout bytes;
    trace :=
      { index; effect_name = effect_name effect;
        engine = engine_for_effect effect; bytes_out = bytes;
        value }
      :: !trace
  in
  let rec go index = function
    | [] -> ()
    | effect :: rest ->
        if inputs.fail_at = Some index then begin
          failure :=
            Some
              (Printf.sprintf "injected failure at %s"
                 (effect_name effect));
          (* guard: restore still runs *)
          if !entered && not !restored then begin
            record index Restore_terminal "guard";
            restored := true
          end
        end
        else begin
          (match effect with
           | Enter_terminal -> entered := true; record index effect ""
           | Restore_terminal ->
               restored := true; record index effect ""
           | Read_stdin ->
               record index effect (pop stdin "")
           | Query_size ->
               let cols, rows = pop sizes (80, 24) in
               record index effect
                 (Printf.sprintf "%dx%d" cols rows)
           | Read_clock ->
               record index effect
                 (string_of_int (pop clock 0))
           | Approval_popup ->
               let reply = pop replies RW.Reject in
               record index effect
                 (match reply with
                  | RW.Approve_once -> "once"
                  | RW.Approve_always -> "always"
                  | RW.Reject -> "reject")
           | Paint_startup_draft _ | Paint_frame _
           | Flush_history _ | Emit_osc52 _ | Emit_osc9 _
           | Spawn_external_editor -> record index effect "");
          go (index + 1) rest
        end
  in
  go 0 program;
  { trace = List.rev !trace;
    stdout = Buffer.contents stdout;
    restored = !restored;
    failure = !failure;
    inputs_left =
      { stdin_chunks = !stdin; sizes = !sizes; clock_ms = !clock;
        approval_replies = !replies; fail_at = inputs.fail_at } }

(* Trace invariants the wiring must keep: restore is
   last when present, every Paint_frame's bytes are a
   complete sync frame, history flush is never
   sync-wrapped, and stdout is exactly the trace's
   bytes in order. *)
let trace_well_formed result =
  let names = List.map (fun e -> e.effect_name) result.trace in
  let restore_last =
    match List.rev names with
    | "restore_terminal" :: _ -> true
    | _ -> not result.restored
  in
  let frames_complete =
    List.for_all
      (fun e ->
        e.effect_name <> "paint_frame"
        || FS.last_marker_is_end e.bytes_out)
      result.trace
  in
  let stdout_matches =
    result.stdout
    = String.concat "" (List.map (fun e -> e.bytes_out) result.trace)
  in
  restore_last && frames_complete && stdout_matches

(* Startup program from round 11's pipeline, as an
   effect program the interpreter can run: enter,
   draft paint during bootstrap, policy switch frame,
   app frames, restore. *)
let startup_program =
  [ Enter_terminal; Paint_startup_draft "draft"; Query_size;
    Paint_frame "policy-switch"; Read_stdin; Paint_frame "app";
    Restore_terminal ]

let startup_trace_ok =
  let result =
    interpret
      { stdin_chunks = [ "q" ]; sizes = [ (120, 40) ];
        clock_ms = []; approval_replies = []; fail_at = None }
      startup_program
  in
  trace_well_formed result && result.restored
  && result.failure = None

let startup_failure_still_restores =
  List.for_all
    (fun fail_at ->
      let result =
        interpret
          { stdin_chunks = []; sizes = []; clock_ms = [];
            approval_replies = []; fail_at = Some fail_at }
          startup_program
      in
      fail_at = 0 || result.restored)
    [ 0; 1; 2; 3; 4; 5; 6 ]

(* ---- integrator checklist state ---- *)

type step_state = Done_tui_side | Awaiting_integrator | Post_hard_rule

let checklist =
  [ ("parameterise url parse (parse_with)", Done_tui_side);
    ("inject config domain_to_ascii at root",
     Awaiting_integrator);
    ("add proposed aliases to codex_integration.ml",
     Awaiting_integrator);
    ("add Tui_golden_registration stage", Awaiting_integrator);
    ("connect mini/notty/permission effects",
     Awaiting_integrator);
    ("golden captures per registry", Post_hard_rule);
    ("selftest run / login / dialogue", Post_hard_rule) ]

let _ = GR.hard_rule_deadline
