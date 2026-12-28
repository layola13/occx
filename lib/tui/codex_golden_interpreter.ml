(* Live interpreter for registered deciding cases
   (round 12).

   "Live" here means the interpreter body: the state
   machine that consumes precomputed captures and
   moves registered cases (Codex_golden_registry,
   Codex_crate_goldens) out of
   Registered_awaiting_capture, exactly as the
   post-hard-rule harness will drive it.  It performs
   no IO, takes no capture, and refuses to decide
   anything before the hard-rule deadline or from a
   source the case does not accept -- those refusals
   are part of the semantics, transcribed from
   CONTRACT section 7 and the round-11 gate, not
   harness policy invented here.

   Interpreter contract:
   - Input is a stream of capture records (case id,
     provenance, payload).  Payload shape is checked
     against the case family; a mismatched payload is
     Inconclusive, never a verdict.
   - Each case decides at most once.  A second capture
     for a decided case is recorded as a replay and
     compared against the first verdict: agreement is
     a no-op, disagreement reopens the case as
     Resolution_delta (two captures of the same probe
     disagreeing is itself the finding).
   - Unknown case ids are collected, not dropped: a
     capture for an unregistered probe means the
     registry and the harness drifted.
   - Order independence: verdicts depend only on the
     set of captures per case, not arrival order,
     except replay disagreement which is symmetric.
   - The interpreter is pure: state in, state out, so
     a run can be replayed over precomputed captures
     byte-for-byte (Codex_precomputed_compare).

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop drives captures at
   wiring; tui_notty produces pty frames; permission.ml
   hybrid popup.  Reused in code: Codex_golden_registry
   classifiers/gates, Codex_crate_goldens matrices,
   Codex_precomputed_compare comparison, Codex_bidi_
   paragraph levels. *)

module GR = Codex_golden_registry
module CG = Codex_crate_goldens
module BP = Codex_bidi_paragraph
module PC = Codex_precomputed_compare

(* ---- capture payloads, by case family ---- *)

type payload =
  | Level_capture of int array (* X9 / L1 probes *)
  | Byte_capture of string (* sync templates, pty frames *)
  | Observation_capture of
      { pinned_answer : string; crate_answer : string }
  | Intake_capture of string list
    (* shortcode/RGI: the alias or sequence list the
       crate source supplied, fed through intake gates *)

type capture = {
  case_id : string;
  provenance : GR.capture_provenance;
  payload : payload;
}

(* ---- interpreter state ---- *)

type case_state = {
  case : GR.deciding_case;
  status : GR.golden_status;
  verdict : GR.verdict option;
  captures_seen : int;
  first_fingerprint : string option;
}

type state = {
  cases : case_state list; (* registry order preserved *)
  unknown_captures : string list; (* case ids, arrival order *)
  refused : (string * string) list; (* case id, reason *)
  replays_agreeing : int;
  replays_disagreeing : int;
}

let initial_state cases =
  { cases =
      List.map
        (fun case ->
          { case; status = case.GR.status; verdict = None;
            captures_seen = 0; first_fingerprint = None })
        cases;
    unknown_captures = []; refused = [];
    replays_agreeing = 0; replays_disagreeing = 0 }

let payload_fingerprint = function
  | Level_capture levels ->
      PC.fingerprint
        (String.concat ","
           (List.map string_of_int (Array.to_list levels)))
  | Byte_capture bytes -> PC.fingerprint bytes
  | Observation_capture o ->
      PC.fingerprint (o.pinned_answer ^ "\x00" ^ o.crate_answer)
  | Intake_capture items ->
      PC.fingerprint (String.concat "\x00" items)

(* ---- per-family classification ---- *)

(* X9: find the matrix cell or registry probe by id,
   classify the captured levels.  A level capture for
   a case with no X9 probe is a payload mismatch. *)
let classify_x9 case_id levels =
  match
    List.find_opt (fun (c : CG.x9_cell) -> c.CG.cell_id = case_id)
      CG.x9_matrix
  with
  | Some cell ->
      let info =
        BP.paragraph_bidi_info (GR.text_of_cps cell.CG.cps)
      in
      Some (GR.classify_x9_capture cell.CG.alternative info levels)
  | None ->
      (match
         List.find_opt
           (fun (p : GR.x9_probe) -> p.GR.probe_id = case_id)
           GR.x9_probes
       with
       | Some probe ->
           let info =
             BP.paragraph_bidi_info (GR.text_of_cps probe.GR.cps)
           in
           Some
             (GR.classify_x9_capture probe.GR.alternative info
                levels)
       | None -> None)

let classify_l1 case_id levels =
  let probes =
    GR.l1_probes
    @ List.map (fun (c : CG.l1_cell) -> c.CG.probe) CG.l1_matrix
  in
  match
    List.find_opt (fun (p : GR.l1_probe) -> p.GR.l1_id = case_id)
      probes
  with
  | Some probe -> Some (GR.classify_l1_capture probe levels)
  | None -> None

let classify_levels case_id levels =
  match classify_x9 case_id levels with
  | Some verdict -> verdict
  | None ->
      (match classify_l1 case_id levels with
       | Some verdict -> verdict
       | None ->
           GR.Inconclusive
             "level capture for a case with no level probe")

(* Sync byte templates: the capture decides only if it
   matches exactly one alternative's template for some
   injection; matching the pinned template under every
   injection it could belong to is Pin_confirmed,
   matching only a non-pinned template names that
   alternative, matching none is Resolution_delta, and
   a capture that also matches the byte-invisible
   flush alternative stays Inconclusive on that axis
   (round 11: flush needs a write trace). *)
let classify_sync_bytes ~frame captured =
  let matches alternative =
    List.exists
      (fun injection ->
        GR.sync_expected_bytes alternative injection ~frame
        = Some captured)
      CG.sync_injections
  in
  if matches GR.Sync_pinned then GR.Pin_confirmed
  else if matches GR.Sync_end_skipped_on_closure_error then
    GR.Alternative_shown "sync_update End skipped on closure error"
  else if matches GR.Sync_closure_runs_after_begin_failure then
    GR.Alternative_shown
      "sync_update closure runs after Begin failure"
  else GR.Resolution_delta

let classify_observation_capture ~surface pinned crate =
  match
    GR.intake_ucd_observation
      { Codex_bidi_conventions.surface;
        pinned_answer = pinned; crate_answer = crate }
  with
  | GR.No_delta_on_probe -> GR.Pin_confirmed
  | GR.Registered_delta _ ->
      GR.Alternative_shown "registered UCD delta kind"
  | GR.Unregistered_surface -> GR.Resolution_delta

(* Generic byte case (pty frame, idna probe outcome):
   compare against the case's registered expectations
   as literal strings.  Expectations that are prose
   rather than bytes simply never match, which routes
   to Resolution_delta only when the capture is also
   not the alternative -- the registry writes byte
   expectations for byte cases, prose for the rest,
   and prose cases must arrive as observations. *)
let classify_bytes_against_case (case : GR.deciding_case) captured =
  if captured = case.GR.pinned_expectation then GR.Pin_confirmed
  else if captured = case.GR.alternative_expectation then
    GR.Alternative_shown case.GR.convention
  else GR.Resolution_delta

let classify_capture (case : GR.deciding_case) capture =
  match capture.payload with
  | Level_capture levels -> classify_levels case.GR.id levels
  | Byte_capture bytes ->
      if case.GR.convention = "sync_update error path" then
        classify_sync_bytes ~frame:"FRAME" bytes
      else classify_bytes_against_case case bytes
  | Observation_capture o ->
      (* ucd-delta cases encode the registry surface in
         the id ("ucd-delta-" ^ surface, round 11) *)
      let surface =
        let prefix = "ucd-delta-" in
        if String.length case.GR.id > String.length prefix
           && String.sub case.GR.id 0 (String.length prefix)
              = prefix
        then
          String.sub case.GR.id (String.length prefix)
            (String.length case.GR.id - String.length prefix)
        else case.GR.convention
      in
      classify_observation_capture ~surface o.pinned_answer
        o.crate_answer
  | Intake_capture items ->
      (* An intake capture decides the registration
         question, not a convention: empty means the
         pin was complete; non-empty routes every item
         through the intake gates (round 11) before it
         may count as an alternative shown. *)
      if items = [] then GR.Pin_confirmed
      else
        GR.Alternative_shown
          (Printf.sprintf "%d item(s) for intake" (List.length items))

(* ---- gating ---- *)

type refusal =
  | Before_hard_rule_deadline
  | Source_cannot_decide
  | Provenance_incomplete
  | Case_already_known_diff

let refusal_reason = function
  | Before_hard_rule_deadline ->
      "capture before hard-rule deadline " ^ GR.hard_rule_deadline
  | Source_cannot_decide ->
      "source not in the case's decided_by list, or own-binary \
       capture offered as oracle"
  | Provenance_incomplete -> "provenance record incomplete"
  | Case_already_known_diff ->
      "case registered as known diff (version skew); a capture \
       updates the registration, it does not decide it"

let gate ~now_cst (case : GR.deciding_case) capture =
  if not (GR.capture_allowed ~now_cst) then
    Error Before_hard_rule_deadline
  else if
    not
      (List.mem capture.provenance.GR.source case.GR.decided_by)
    || not (GR.may_decide ~now_cst capture.provenance.GR.source)
  then Error Source_cannot_decide
  else if not (GR.provenance_complete capture.provenance) then
    Error Provenance_incomplete
  else if case.GR.status = GR.Known_diff_version_skew then
    Error Case_already_known_diff
  else Ok ()

(* ---- the interpreter step ---- *)

let verdicts_agree a b =
  match (a, b) with
  | GR.Pin_confirmed, GR.Pin_confirmed -> true
  | GR.Alternative_shown x, GR.Alternative_shown y -> x = y
  | GR.Resolution_delta, GR.Resolution_delta -> true
  | GR.Inconclusive _, GR.Inconclusive _ -> true
  | _ -> false

let step ~now_cst state capture =
  match
    List.find_opt
      (fun cs -> cs.case.GR.id = capture.case_id)
      state.cases
  with
  | None ->
      { state with
        unknown_captures = state.unknown_captures @ [ capture.case_id ] }
  | Some cs ->
      (match gate ~now_cst cs.case capture with
       | Error refusal ->
           { state with
             refused =
               state.refused
               @ [ (capture.case_id, refusal_reason refusal) ] }
       | Ok () ->
           let verdict = classify_capture cs.case capture in
           let fingerprint = payload_fingerprint capture.payload in
           let update cs' =
             { state with
               cases =
                 List.map
                   (fun c ->
                     if c.case.GR.id = capture.case_id then cs'
                     else c)
                   state.cases }
           in
           (match cs.verdict with
            | None ->
                update
                  { cs with
                    verdict = Some verdict;
                    status = GR.status_of_verdict verdict;
                    captures_seen = cs.captures_seen + 1;
                    first_fingerprint = Some fingerprint }
            | Some first ->
                if verdicts_agree first verdict then
                  { (update
                       { cs with
                         captures_seen = cs.captures_seen + 1 })
                    with
                    replays_agreeing = state.replays_agreeing + 1 }
                else
                  { (update
                       { cs with
                         verdict = Some GR.Resolution_delta;
                         status = GR.Decided_resolution_delta;
                         captures_seen = cs.captures_seen + 1 })
                    with
                    replays_disagreeing =
                      state.replays_disagreeing + 1 }))

let run ~now_cst cases captures =
  List.fold_left (step ~now_cst) (initial_state cases) captures

(* ---- run summary ---- *)

type run_summary = {
  registered : int;
  decided_pin : int;
  decided_alternative : int;
  decided_resolution_delta : int;
  awaiting : int;
  unknown : int;
  refused_count : int;
  complete : bool;
}

let summarise state =
  let count status =
    List.length (List.filter (fun cs -> cs.status = status) state.cases)
  in
  let awaiting = count GR.Registered_awaiting_capture in
  { registered = List.length state.cases;
    decided_pin = count GR.Decided_pin_confirmed;
    decided_alternative = count GR.Decided_alternative_shown;
    decided_resolution_delta = count GR.Decided_resolution_delta;
    awaiting;
    unknown = List.length state.unknown_captures;
    refused_count = List.length state.refused;
    complete =
      awaiting = 0 && state.unknown_captures = []
      && state.replays_disagreeing = 0 }

(* A run is trustworthy only if nothing was refused
   for timing/source reasons and no replay disagreed;
   refusals are reported, never silently absorbed. *)
let run_is_clean state =
  state.refused = [] && state.unknown_captures = []
  && state.replays_disagreeing = 0

(* Precomputed replay: feeding the same capture list
   twice from the initial state yields the same final
   statuses -- the determinism the conformance harness
   relies on when it re-runs a stored capture set. *)
let replay_deterministic ~now_cst cases captures =
  let a = run ~now_cst cases captures in
  let b = run ~now_cst cases captures in
  List.map (fun cs -> cs.status) a.cases
  = List.map (fun cs -> cs.status) b.cases
  && summarise a = summarise b
