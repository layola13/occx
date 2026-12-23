(* Crate-golden deciding-case matrices (round 12).

   Deepens the round-11 registration
   (Codex_golden_registry, Codex_emoji_registration,
   Codex_idna_domain_ascii) from one probe per convention to
   the full deciding matrix each convention needs, and
   proves coverage mechanically: every X9 alternative,
   every L1 sub-rule scan question, every UCD delta
   kind, every sync_update alternative x injection, and
   the shortcode/RGI intake gates each have at least
   one locally constructible probe whose pinned and
   alternative expectations actually differ (computed
   by the transcribed engines, never asserted).  Probes
   whose expectations coincide are kept, labelled
   non-deciding, because knowing a probe cannot decide
   is what stops a capture being wasted on it -- the
   BN-in-RTL-paragraph case from round 11 is the type
   specimen.

   Nothing here invents crate data: expectations are
   either computed from the 15.1.0 pin by transcribed
   code, or stated as constraints / intake outcomes.
   The capture itself remains post-hard-rule.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live + tui_notty paint the
   surfaces these goldens pin; tui_input grapheme
   kernel; permission.ml hybrid popup.  Reused in
   code: Codex_bidi_paragraph levels, Codex_bidi_
   conventions alternatives, Codex_ucd_delta registry,
   Codex_emoji_registration intake, Codex_golden_
   registry classifiers, Codex_precomputed_compare
   constraints. *)

module GR = Codex_golden_registry
module BC = Codex_bidi_conventions
module BP = Codex_bidi_paragraph
module UC = Codex_unicode_context
module UD = Codex_ucd_delta
module ER = Codex_emoji_registration
module PC = Codex_precomputed_compare

(* ---- X9 matrix: initiator x paragraph direction ---- *)

(* Code points (Bidi_Class in comments). *)
let cp_l = 0x61 (* L *)
let cp_r = 0x05d0 (* R *)
let cp_al = 0x0627 (* AL *)
let cp_en = 0x31 (* EN *)
let cp_ws = 0x20 (* WS *)
let cp_bn = 0x200d (* BN, ZWJ *)
let cp_rle = 0x202b
let cp_lre = 0x202a
let cp_rlo = 0x202e
let cp_lro = 0x202d
let cp_pdf = 0x202c
let cp_rli = 0x2067
let cp_lri = 0x2066
let cp_fsi = 0x2068
let cp_pdi = 0x2069

type x9_cell = {
  cell_id : string;
  cps : int list;
  alternative : BC.x9_alternative;
  deciding : bool; (* computed, not asserted *)
  note : string;
}

let x9_cell cell_id cps alternative note =
  let probe =
    { GR.probe_id = cell_id; cps; alternative; rationale = note }
  in
  { cell_id; cps; alternative;
    deciding = GR.x9_probe_distinguishes probe; note }

(* Initiators: embedding/override initiators are
   X9-removed; isolate initiators (RLI/LRI/FSI) and PDI
   are not -- their levels are visible in BidiTest and
   no convention flip applies to them.  The matrix
   registers both so a capture that moves an isolate
   initiator is classified Resolution_delta, not
   mistaken for the initiator convention. *)
let x9_matrix =
  [ x9_cell "x9-rle-ltr" [ cp_l; cp_rle; cp_r; cp_pdf; cp_l ]
      BC.Initiators_at_pushed_level
      "pin: RLE at embedding level 0; alt: pushed level 1";
    x9_cell "x9-lre-ltr" [ cp_l; cp_lre; cp_l; cp_pdf; cp_l ]
      BC.Initiators_at_pushed_level
      "pin 0; alt least even greater = 2";
    x9_cell "x9-rle-rtl" [ cp_r; cp_rle; cp_r; cp_pdf ]
      BC.Initiators_at_pushed_level
      "RTL paragraph: pin 1; alt least odd greater = 3";
    x9_cell "x9-lre-rtl" [ cp_r; cp_lre; cp_l; cp_pdf ]
      BC.Initiators_at_pushed_level "pin 1; alt 2";
    x9_cell "x9-rlo-ltr" [ cp_l; cp_rlo; cp_l; cp_pdf ]
      BC.Initiators_at_pushed_level "override follows embedding rule";
    x9_cell "x9-lro-rtl" [ cp_r; cp_lro; cp_r; cp_pdf ]
      BC.Initiators_at_pushed_level "override in RTL paragraph";
    x9_cell "x9-nested-rle-lre"
      [ cp_l; cp_rle; cp_lre; cp_l; cp_pdf; cp_pdf; cp_l ]
      BC.Initiators_at_pushed_level
      "nested initiators: each judged at its own embedding";
    x9_cell "x9-pdf-after-rle" [ cp_l; cp_rle; cp_r; cp_pdf; cp_l ]
      BC.Pdf_at_pre_pop_level
      "pin post-pop 0; alt pre-pop, constraint > pin";
    x9_cell "x9-pdf-after-lre-rtl" [ cp_r; cp_lre; cp_l; cp_pdf ]
      BC.Pdf_at_pre_pop_level "pin 1; alt pre-pop 2";
    x9_cell "x9-pdf-unmatched" [ cp_l; cp_pdf; cp_l ]
      BC.Pdf_at_pre_pop_level
      "unmatched PDF pops nothing: pin and alt coincide, \
       non-deciding by construction";
    x9_cell "x9-bn-plain-ltr" [ cp_l; cp_bn; cp_l ]
      BC.Bn_at_paragraph_level
      "BN at paragraph level already: non-deciding";
    x9_cell "x9-bn-plain-rtl" [ cp_r; cp_bn; cp_r ]
      BC.Bn_at_paragraph_level
      "BN in RTL paragraph: embedding = paragraph, non-deciding";
    x9_cell "x9-bn-in-rle" [ cp_l; cp_rle; cp_r; cp_bn; cp_pdf ]
      BC.Bn_at_paragraph_level
      "BN at embedding 1 in paragraph 0: deciding";
    x9_cell "x9-bn-in-lre-rtl"
      [ cp_r; cp_lre; cp_l; cp_bn; cp_l; cp_pdf ]
      BC.Bn_at_paragraph_level
      "BN at embedding 2 in paragraph 1: deciding";
    x9_cell "x9-bn-after-pdf" [ cp_l; cp_rle; cp_r; cp_pdf; cp_bn ]
      BC.Bn_at_paragraph_level
      "BN after pop is back at paragraph level: non-deciding";
    x9_cell "x9-al-embedding" [ cp_l; cp_rle; cp_al; cp_en; cp_pdf ]
      BC.Initiators_at_pushed_level
      "AL+EN inside RLE: visible levels pin the embedding, \
       initiator position decides the convention" ]

let x9_deciding_cells =
  List.filter (fun c -> c.deciding) x9_matrix

let x9_non_deciding_cells =
  List.filter (fun c -> not c.deciding) x9_matrix

(* Isolate initiators are outside X9: registering the
   fact as data so the interpreter can refuse to apply
   an X9 alternative to them. *)
let isolate_initiators_not_x9_removed =
  [ ("RLI", cp_rli); ("LRI", cp_lri); ("FSI", cp_fsi);
    ("PDI", cp_pdi) ]

let is_x9_removed_cp cp =
  List.mem cp [ cp_rle; cp_lre; cp_rlo; cp_lro; cp_pdf; cp_bn ]

(* Expected constraint array for a cell under its
   alternative: exact levels everywhere except PDF
   positions under the pre-pop alternative, which are
   Greater_than the pin. *)
let x9_constraints cell =
  let info = BP.paragraph_bidi_info (GR.text_of_cps cell.cps) in
  List.init (Array.length info.BP.levels) (fun i ->
      match GR.alternative_level cell.alternative info i with
      | GR.Exact n -> PC.Exactly n
      | GR.Greater_than_pinned ->
          PC.Greater_than info.BP.levels.(i))

let x9_pinned_levels cell =
  (BP.paragraph_bidi_info (GR.text_of_cps cell.cps)).BP.levels

(* ---- L1 matrix: sub-rule x scan question ---- *)

(* L1 has three sub-rules (separators B/S, WS preceding
   a separator, trailing WS).  Only the WS scans have a
   convention question (contiguous vs skip-removed);
   rule 1 is unconditional.  The matrix covers each
   scan against each removed class that can interrupt
   it: BN, embedding initiator, PDF, and a visible
   non-WS class (which stops both scans -- the control
   cell proving the alternative is about removed code
   points, not about scanning further in general). *)
type l1_cell = {
  l1_cell_id : string;
  probe : GR.l1_probe;
  deciding : bool;
  sub_rule : string;
}

let l1_cell l1_cell_id sub_rule classes levels para_level rationale =
  let probe =
    { GR.l1_id = l1_cell_id; classes; levels; para_level;
      rationale }
  in
  { l1_cell_id; probe; deciding = GR.l1_probe_distinguishes probe;
    sub_rule }

let l1_matrix =
  [ l1_cell "l1-r2-ws-bn-s" "rule2 preceding WS"
      [ UC.Bidi_l; UC.Bidi_ws; UC.Bidi_bn; UC.Bidi_s ]
      [ 0; 1; 1; 1 ] 0 "BN interrupts the pin scan";
    l1_cell "l1-r2-ws-rle-s" "rule2 preceding WS"
      [ UC.Bidi_l; UC.Bidi_ws; UC.Bidi_rle; UC.Bidi_s ]
      [ 0; 1; 0; 1 ] 0 "initiator interrupts the pin scan";
    l1_cell "l1-r2-ws-pdf-s" "rule2 preceding WS"
      [ UC.Bidi_l; UC.Bidi_ws; UC.Bidi_pdf; UC.Bidi_s ]
      [ 0; 1; 0; 1 ] 0 "PDF interrupts the pin scan";
    l1_cell "l1-r2-ws-ws-bn-s" "rule2 preceding WS"
      [ UC.Bidi_l; UC.Bidi_ws; UC.Bidi_ws; UC.Bidi_bn; UC.Bidi_s ]
      [ 0; 1; 1; 1; 1 ] 0 "two WS before BN: both or neither";
    l1_cell "l1-r2-ws-on-s" "rule2 preceding WS"
      [ UC.Bidi_l; UC.Bidi_ws; UC.Bidi_on; UC.Bidi_s ]
      [ 0; 1; 1; 1 ] 0
      "control: visible ON stops both scans, non-deciding";
    l1_cell "l1-r2-ws-s" "rule2 preceding WS"
      [ UC.Bidi_l; UC.Bidi_ws; UC.Bidi_s ] [ 0; 1; 1 ] 0
      "control: WS directly before S resets under both";
    l1_cell "l1-r3-trailing-ws-bn" "rule3 trailing WS"
      [ UC.Bidi_l; UC.Bidi_ws; UC.Bidi_bn ] [ 0; 1; 1 ] 0
      "trailing BN after WS";
    l1_cell "l1-r3-trailing-ws-rle" "rule3 trailing WS"
      [ UC.Bidi_l; UC.Bidi_ws; UC.Bidi_rle ] [ 0; 1; 0 ] 0
      "trailing initiator after WS";
    l1_cell "l1-r3-trailing-ws" "rule3 trailing WS"
      [ UC.Bidi_l; UC.Bidi_ws ] [ 0; 1 ] 0
      "control: plain trailing WS resets under both";
    l1_cell "l1-r1-separator" "rule1 separators"
      [ UC.Bidi_l; UC.Bidi_s; UC.Bidi_l ] [ 0; 1; 0 ] 0
      "control: separator resets unconditionally";
    l1_cell "l1-r2-rtl-para" "rule2 preceding WS"
      [ UC.Bidi_r; UC.Bidi_ws; UC.Bidi_bn; UC.Bidi_s ]
      [ 1; 2; 2; 1 ] 1
      "RTL paragraph, WS raised to 2: reset target is 1, \
       so the scan question stays visible" ]

let l1_deciding_cells = List.filter (fun c -> c.deciding) l1_matrix

(* ---- UCD delta matrix: one cell per registry entry ---- *)

type ucd_cell = {
  surface : string;
  kind : UD.delta_kind;
  locally_decidable : bool;
  intake_route : string;
}

let ucd_matrix =
  List.map
    (fun (e : UD.delta_entry) ->
      { surface = e.UD.surface; kind = e.UD.kind;
        locally_decidable = e.UD.locally_decidable;
        intake_route =
          "classify_observation -> delta kind -> upgrade path; \
           never a point patch" })
    UD.delta_registry

(* Every delta kind in the registry must be reachable
   from some observation classification; a kind with no
   surface would be dead registration. *)
let ucd_kinds_covered =
  List.sort_uniq compare (List.map (fun c -> c.kind) ucd_matrix)

(* ---- sync_update matrix: alternative x injection ---- *)

type sync_cell = {
  alternative : GR.sync_alternative;
  injection : GR.sync_injection;
  byte_decidable : bool;
  needs_write_trace : bool;
}

let sync_alternatives =
  [ GR.Sync_pinned; GR.Sync_end_skipped_on_closure_error;
    GR.Sync_flush_skipped_on_closure_error;
    GR.Sync_closure_runs_after_begin_failure ]

let sync_injections =
  [ GR.Inject_none; GR.Inject_begin_failure;
    GR.Inject_closure_error; GR.Inject_end_failure;
    GR.Inject_flush_failure ]

let sync_matrix =
  List.concat_map
    (fun alternative ->
      List.map
        (fun injection ->
          let template =
            GR.sync_expected_bytes alternative injection
              ~frame:"FRAME"
          in
          { alternative; injection;
            byte_decidable = template <> None;
            needs_write_trace = template = None })
        sync_injections)
    sync_alternatives

(* The flush-skipped alternative is byte-invisible in
   every injection: its cells must route to a
   write-chunking trace, and the interpreter must
   return Inconclusive for them from bytes alone. *)
let sync_flush_cells_need_trace =
  List.for_all
    (fun c ->
      c.alternative <> GR.Sync_flush_skipped_on_closure_error
      || c.needs_write_trace)
    sync_matrix

(* ---- shortcode / RGI intake deciding cases ---- *)

(* Intake outcomes are decidable locally (the gates are
   transcribed); what needs crate data is the input
   list.  Each case below is a synthetic intake record
   -- labelled synthetic, registering the gate, not
   claiming the alias exists -- with the rejection or
   acceptance the gate must produce once real crate
   data arrives.  [now] is post-deadline so the timing
   gate does not mask the gate under test; the timing
   gate has its own case. *)
let post_deadline = "2026-12-24 08:00 CST"
let pre_deadline = "2026-12-23 21:00 CST"

type intake_case = {
  case_id : string;
  expect_accept : bool;
  run : unit -> bool; (* true = accepted *)
}

let shortcode_case case_id ~now_cst alias emoji evidence
    expect_accept =
  { case_id; expect_accept;
    run =
      (fun () ->
        match
          ER.intake_shortcode ~now_cst ~registered_newer:[]
            ER.empty_registry.ER.shortcodes
            { ER.alias; emoji; evidence }
        with
        | Ok _ -> true
        | Error _ -> false) }

let intake_cases =
  [ shortcode_case "sc-timing-gate" ~now_cst:pre_deadline
      "synthetic_alias" "\xF0\x9F\x91\x8D"
      (ER.Crate_source_data "synthetic") false;
    shortcode_case "sc-ucd-cannot-register-shortcodes"
      ~now_cst:post_deadline "synthetic_alias"
      "\xF0\x9F\x91\x8D"
      (ER.Ucd_emoji_test "synthetic") false;
    shortcode_case "sc-colon-in-alias" ~now_cst:post_deadline
      "bad:alias" "\xF0\x9F\x91\x8D"
      (ER.Crate_source_data "synthetic") false;
    shortcode_case "sc-space-in-alias" ~now_cst:post_deadline
      "bad alias" "\xF0\x9F\x91\x8D"
      (ER.Crate_source_data "synthetic") false;
    shortcode_case "sc-duplicate-evidenced-alias-same-emoji"
      ~now_cst:post_deadline "thumbsup" "\xF0\x9F\x91\x8D"
      (ER.Crate_source_data "synthetic") true
      (* idempotent re-registration, round 11 *);
    shortcode_case "sc-duplicate-alias-other-emoji"
      ~now_cst:post_deadline "thumbsup" "\xF0\x9F\x8E\x89"
      (ER.Crate_source_data "synthetic") false;
    shortcode_case "sc-absent-emoji" ~now_cst:post_deadline
      "synthetic_alias" "not-an-emoji"
      (ER.Crate_source_data "synthetic") false ]

let intake_cases_consistent =
  List.for_all (fun c -> c.run () = c.expect_accept) intake_cases

(* ---- coverage proof ---- *)

type coverage = {
  x9_alternatives_with_deciding_cell : int;
  l1_sub_rules_with_deciding_cell : int;
  ucd_surfaces : int;
  sync_cells : int;
  sync_byte_decidable_cells : int;
  intake_cases : int;
}

let coverage =
  let x9_alts =
    List.sort_uniq compare
      (List.map (fun (c : x9_cell) -> c.alternative) x9_deciding_cells)
  in
  let l1_rules =
    List.sort_uniq compare
      (List.map (fun (c : l1_cell) -> c.sub_rule) l1_deciding_cells)
  in
  { x9_alternatives_with_deciding_cell = List.length x9_alts;
    l1_sub_rules_with_deciding_cell = List.length l1_rules;
    ucd_surfaces = List.length ucd_matrix;
    sync_cells = List.length sync_matrix;
    sync_byte_decidable_cells =
      List.length (List.filter (fun c -> c.byte_decidable) sync_matrix);
    intake_cases = List.length intake_cases }

(* Coverage is complete when: all three X9 alternatives
   (initiators / PDF / BN) have a deciding cell, both
   L1 WS-scan sub-rules do, every UCD registry surface
   has a cell, and the sync matrix is the full 4x5. *)
let coverage_complete =
  coverage.x9_alternatives_with_deciding_cell >= 3
  && coverage.l1_sub_rules_with_deciding_cell >= 2
  && coverage.ucd_surfaces = List.length UD.delta_registry
  && coverage.sync_cells = 20
  && sync_flush_cells_need_trace
  && intake_cases_consistent

(* All deciding cases from every registry, one list,
   ids unique -- the interpreter's input surface. *)
let all_deciding_cases =
  GR.registry @ ER.deciding_cases
  @ Codex_idna_domain_ascii.deciding_cases

let all_case_ids_unique =
  let ids = List.map (fun (c : GR.deciding_case) -> c.GR.id)
      all_deciding_cases in
  List.length (List.sort_uniq compare ids) = List.length ids
