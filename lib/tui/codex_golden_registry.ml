(* Crate-data / pty / byte-exact golden registration,
   round 11.  Upstream: codex-rs/tui at 52baeae.
   Rounds 8-10 pinned the conventions and named the
   deciding goldens in prose (Codex_ucd_delta
   conventions, Codex_bidi_conventions alternatives,
   Codex_frame_sync sync_update pin).  This module
   transcribes the registration semantics themselves:
   what a deciding golden is, how each pinned choice
   is probed with a locally constructible input, what
   the pinned and alternative expectations are, how a
   captured observation is classified (pin confirmed /
   alternative shown / resolution delta / inconclusive),
   and what provenance a capture must carry before it
   may decide anything.  No crate data, oracle output
   or pty capture is invented or performed here: the
   hard rule (until 2026-12-24 07:36 CST) bans network
   testing, pty capture and debugging, so every case
   below is a registration -- input, expectations and
   classifier -- awaiting a post-hard-rule capture.
   ococ reuse: mini/mini_live + tui_notty are the paint
   engine at wiring, permission the popup, tui_util
   the grapheme engine under Codex_buffer_grapheme_diff; none
   carries golden data.  Reused: Codex_bidi_paragraph
   levels/removed, Codex_bidi_conventions x_levels /
   flip alternatives / L1 decomposition,
   Codex_ucd_delta delta registry + conventions,
   Codex_frame_sync sync markers + completeness
   predicate, Codex_paint_exec byte rendering,
   Codex_terminal escape alphabet, per CONTRACT
   section 6.  New-written: registry, probes,
   classifiers, provenance gates. *)

module UC = Codex_unicode_context
module BP = Codex_bidi_paragraph
module BC = Codex_bidi_conventions
module UD = Codex_ucd_delta
module FS = Codex_frame_sync

(* ---- provenance and the hard-rule gate ---- *)

(* Where a deciding capture may come from.  The three
   sources decide different things and are never
   interchangeable (CONTRACT section 7): crate source
   data decides table/convention questions, the oracle
   binary decides rendering questions subject to
   version skew, a pty capture of our own binary
   decides nothing about upstream until paired with
   one of the first two. *)
type capture_source =
  | Crate_source_data
    (* vendored crate tables / BidiTest-style files
       from unicode-bidi 0.3.18, emojis 0.9.1, etc. *)
  | Oracle_binary_pty
    (* upstream codex-cli 0.164.0-alpha.9 under a pty;
       predates source baseline 52baeae *)
  | Upstream_test_snapshot
    (* insta .snap files in the upstream tree itself:
       1,670 under codex-rs/tui at 52baeae *)
  | Own_binary_pty
    (* occx codex under a pty: the subject, never
       the oracle *)

type golden_status =
  | Registered_awaiting_capture
  | Decided_pin_confirmed
  | Decided_alternative_shown
  | Decided_resolution_delta
    (* capture matches neither expectation: a real
       transcription bug, not a convention flip *)
  | Known_diff_version_skew
    (* CONTRACT section 7 three-way classification:
       oracle predates source, diff registered with
       binary version + baseline + surface, xfail *)

(* Hard rule gate: no capture of any source may be
   taken, and no registered case may move out of
   Registered_awaiting_capture, before the deadline.
   Registration itself (this module) is transcription
   and is allowed. *)
let hard_rule_deadline = "2026-12-24 07:36 CST"
let capture_allowed ~now_cst = now_cst >= hard_rule_deadline

let may_decide ~now_cst source =
  capture_allowed ~now_cst && source <> Own_binary_pty

(* A capture without provenance decides nothing: the
   record a post-hard-rule run must fill in, mirroring
   CONTRACT section 7's known-diff registration
   (binary version, source baseline, diff surface). *)
type capture_provenance = {
  source : capture_source;
  oracle_version : string option;
    (* Some "0.164.0-alpha.9" for Oracle_binary_pty *)
  source_baseline : string; (* "52baeae" *)
  surface : string;
  terminal_size : (int * int) option;
    (* pty captures: cols x rows, always recorded;
       a screen golden without its size is void *)
  captured_at_cst : string;
}

let provenance_complete p =
  p.source_baseline <> "" && p.surface <> ""
  && (match p.source with
      | Oracle_binary_pty -> p.oracle_version <> None
      | Crate_source_data | Upstream_test_snapshot -> true
      | Own_binary_pty -> p.terminal_size <> None)
  && capture_allowed ~now_cst:p.captured_at_cst

(* ---- generic deciding-case shape ---- *)

type verdict =
  | Pin_confirmed
  | Alternative_shown of string (* which alternative *)
  | Resolution_delta
  | Inconclusive of string
    (* capture cannot distinguish: e.g. flush order
       is not byte-visible, see sync section *)

type deciding_case = {
  id : string;
  convention : string;
    (* Codex_ucd_delta.conventions name, or the
       sync_update / pty surface *)
  probe : string;
    (* locally constructible input description *)
  pinned_expectation : string;
  alternative_expectation : string;
  decided_by : capture_source list;
  status : golden_status;
}

let status_of_verdict = function
  | Pin_confirmed -> Decided_pin_confirmed
  | Alternative_shown _ -> Decided_alternative_shown
  | Resolution_delta -> Decided_resolution_delta
  | Inconclusive _ -> Registered_awaiting_capture

(* ---- X9 byte-level deciding cases ---- *)

(* Probe texts are built from code points whose
   15.1 bidi class is not in dispute (RLE U+202B,
   LRE U+202A, RLO U+202E, LRO U+202D, PDF U+202C,
   BN via ZWJ U+200D, B via U+000A is a paragraph
   split upstream and is probed through bidi_info,
   not here).  The pinned expectation is computed by
   the transcribed engine; the alternative expectation
   is the flip of Codex_bidi_conventions applied to
   the affected positions only.  A crate golden
   therefore decides the convention iff it differs
   from the pin exactly on flip-affected positions
   and equals the alternative there; a difference at
   any visible position is a resolution delta. *)

let cp_rle = 0x202b
let cp_lre = 0x202a
let cp_rlo = 0x202e
let cp_lro = 0x202d
let cp_pdf = 0x202c
let cp_zwj = 0x200d (* BN *)
let cp_hebrew_alef = 0x05d0 (* R *)
let cp_arabic_alef = 0x0627 (* AL *)

let text_of_cps cps =
  let buf = Buffer.create 32 in
  List.iter (Codex_fuzzy_match.encode_cp buf) cps;
  Buffer.contents buf

(* Alternative level at a flip-affected position.
   Initiators: pushed level = least odd/even greater
   than the pinned pre-push level (RLE/RLO odd,
   LRE/LRO even).  BN: paragraph level exactly.
   PDF: pre-pop level is not recoverable from the
   pinned record alone (it is pinned+1 or pinned+2
   depending on the embedding parity), so the
   alternative is registered as a constraint, not a
   value -- a golden showing PDF level > pinned with
   visible levels unchanged shows the alternative,
   whatever the exact value. *)
type alternative_level =
  | Exact of int
  | Greater_than_pinned

let alternative_level alternative (info : BP.paragraph_info) i =
  match alternative with
  | BC.Pinned -> Exact info.BP.levels.(i)
  | BC.Initiators_at_pushed_level ->
      (match info.BP.original_classes.(i) with
       | UC.Bidi_rle | UC.Bidi_rlo ->
           Exact (BP.least_odd_greater info.BP.levels.(i))
       | UC.Bidi_lre | UC.Bidi_lro ->
           Exact (BP.least_even_greater info.BP.levels.(i))
       | _ -> Exact info.BP.levels.(i))
  | BC.Pdf_at_pre_pop_level -> Greater_than_pinned
  | BC.Bn_at_paragraph_level -> Exact info.BP.para_level

(* Classify a captured per-code-point level array
   against one X9 alternative. *)
let classify_x9_capture alternative (info : BP.paragraph_info)
    captured =
  let n = Array.length info.BP.levels in
  if Array.length captured <> n then
    Inconclusive "level array length differs from probe"
  else begin
    let affected = BC.flip_affected_positions alternative info in
    let visible_diff = ref [] in
    let affected_match_alt = ref true in
    let affected_match_pin = ref true in
    Array.iteri
      (fun i level ->
        if List.mem i affected then begin
          if level <> info.BP.levels.(i) then
            affected_match_pin := false;
          (match alternative_level alternative info i with
           | Exact alt -> if level <> alt then affected_match_alt := false
           | Greater_than_pinned ->
               if level <= info.BP.levels.(i) then
                 affected_match_alt := false)
        end
        else if level <> info.BP.levels.(i) then
          visible_diff := i :: !visible_diff)
      captured;
    if !visible_diff <> [] then Resolution_delta
    else if !affected_match_pin then Pin_confirmed
    else if !affected_match_alt then
      Alternative_shown
        (match alternative with
         | BC.Pinned -> "pinned"
         | BC.Initiators_at_pushed_level ->
             "initiators at pushed level"
         | BC.Pdf_at_pre_pop_level -> "PDF at pre-pop level"
         | BC.Bn_at_paragraph_level -> "BN at paragraph level")
    else Resolution_delta
  end

type x9_probe = {
  probe_id : string;
  cps : int list;
  alternative : BC.x9_alternative;
  rationale : string;
}

let x9_probes =
  [ { probe_id = "x9-rle-in-ltr";
      cps = [ 0x61; cp_rle; cp_hebrew_alef; cp_pdf; 0x62 ];
      alternative = BC.Initiators_at_pushed_level;
      rationale =
        "RLE at paragraph level 0: pin 0, alternative 1; \
         PDF position also present but judged by its own case" };
    { probe_id = "x9-lre-in-rtl";
      cps = [ cp_hebrew_alef; cp_lre; 0x61; cp_pdf ];
      alternative = BC.Initiators_at_pushed_level;
      rationale =
        "LRE inside RTL paragraph (level 1): pin 1, \
         alternative least even greater = 2" };
    { probe_id = "x9-rlo-lro-override";
      cps = [ 0x61; cp_rlo; 0x62; cp_pdf; cp_lro; cp_hebrew_alef; cp_pdf ];
      alternative = BC.Initiators_at_pushed_level;
      rationale = "override initiators follow the same push rule" };
    { probe_id = "x9-pdf-pop";
      cps = [ 0x61; cp_rle; cp_hebrew_alef; cp_pdf; 0x62 ];
      alternative = BC.Pdf_at_pre_pop_level;
      rationale =
        "PDF after RTL embedding: pin is post-pop 0, \
         alternative is pre-pop 1 (constraint > pin)" };
    { probe_id = "x9-bn-zwj-in-rtl";
      cps = [ cp_hebrew_alef; cp_zwj; cp_hebrew_alef ];
      alternative = BC.Bn_at_paragraph_level;
      rationale =
        "ZWJ (BN) inside RTL: pin is current embedding, \
         alternative is paragraph level; in a level-1 \
         paragraph they coincide, so the deciding probe \
         nests the BN inside an LRE embedding" };
    { probe_id = "x9-bn-nested";
      cps =
        [ cp_hebrew_alef; cp_lre; 0x61; cp_zwj; 0x62; cp_pdf ];
      alternative = BC.Bn_at_paragraph_level;
      rationale =
        "BN at embedding level 2 in paragraph level 1: \
         pin 2, alternative 1 -- the only BN probe that \
         distinguishes" } ]

(* A probe only decides if pin and alternative
   actually differ on it; registering a probe whose
   expectations coincide would waste the capture.
   This predicate is the registration-time check. *)
let x9_probe_distinguishes probe =
  let info = BP.paragraph_bidi_info (text_of_cps probe.cps) in
  List.exists
    (fun i ->
      match alternative_level probe.alternative info i with
      | Exact alt -> alt <> info.BP.levels.(i)
      | Greater_than_pinned -> true)
    (BC.flip_affected_positions probe.alternative info)

(* ---- L1 deciding cases ---- *)

(* L1 scope (paragraph vs per-row) is decided by
   upstream source, not by a golden: bidi.rs never
   calls reorder_line (round 10).  What a golden can
   still decide is the whitespace-scan convention:
   contiguous WS only (pin) vs skipping X9-removed
   code points while scanning (alternative).  Probes
   are class arrays, exactly the BidiCharacterTest
   shape: WS BN S and trailing WS BN. *)
type l1_probe = {
  l1_id : string;
  classes : UC.bidi_class list;
  levels : int list;
  para_level : int;
  rationale : string;
}

let l1_probes =
  [ { l1_id = "l1-ws-bn-separator";
      classes = [ UC.Bidi_r; UC.Bidi_ws; UC.Bidi_bn; UC.Bidi_s ];
      levels = [ 1; 1; 1; 1 ]; para_level = 1;
      rationale =
        "WS before BN before S: pin leaves WS at 1 \
         (scan stops at BN), alternative resets WS; \
         para_level 1 makes the reset invisible, so \
         the deciding form uses para_level 0 with \
         embedding levels 1" };
    { l1_id = "l1-ws-bn-separator-ltr";
      classes = [ UC.Bidi_l; UC.Bidi_ws; UC.Bidi_bn; UC.Bidi_s ];
      levels = [ 0; 1; 1; 1 ]; para_level = 0;
      rationale =
        "deciding form: pin WS stays 1, skip-removed \
         alternative resets WS to paragraph 0" };
    { l1_id = "l1-trailing-ws-bn";
      classes = [ UC.Bidi_l; UC.Bidi_ws; UC.Bidi_bn ];
      levels = [ 0; 1; 1 ]; para_level = 0;
      rationale =
        "trailing WS then BN at range end: rule (3) \
         scan-stop question, same alternative" };
    { l1_id = "l1-ws-initiator-separator";
      classes = [ UC.Bidi_l; UC.Bidi_ws; UC.Bidi_rle; UC.Bidi_s ];
      levels = [ 0; 1; 0; 1 ]; para_level = 0;
      rationale =
        "initiator between WS and S stops the pin scan \
         exactly as BN does (both X9-removed)" } ]

let l1_expectations probe =
  let classes = Array.of_list probe.classes in
  let levels = Array.of_list probe.levels in
  let last = Array.length classes - 1 in
  ( UD.l1_reset ~para_level:probe.para_level classes levels 0 last,
    UD.l1_reset ~skip_removed:true ~para_level:probe.para_level
      classes levels 0 last )

let l1_probe_distinguishes probe =
  let pinned, alternative = l1_expectations probe in
  pinned <> alternative

let classify_l1_capture probe captured =
  let pinned, alternative = l1_expectations probe in
  if captured = pinned then Pin_confirmed
  else if captured = alternative then
    Alternative_shown "L1 scan skips X9-removed"
  else Resolution_delta

(* ---- UCD-delta deciding cases ---- *)

(* One deciding case per delta-registry entry
   (round 9).  The pinned answer is locally computable
   for the surfaces below; the crate answer is not
   known and is never written down -- the case
   registers how the observation will be classified
   when a crate source or oracle capture exists
   (Codex_bidi_conventions.classify_observation). *)
let ucd_delta_cases =
  List.map
    (fun (entry : UD.delta_entry) ->
      { id = "ucd-delta-" ^ entry.UD.surface;
        convention = "UCD pin";
        probe =
          "probe the " ^ entry.UD.surface
          ^ " surface at code points/sequences whose \
             assignment postdates 15.1 (set supplied by \
             the crate source at capture time, not here)";
        pinned_expectation = entry.UD.pinned_behaviour;
        alternative_expectation = entry.UD.crate_behaviour;
        decided_by = [ Crate_source_data; Oracle_binary_pty ];
        status = Registered_awaiting_capture })
    UD.delta_registry

(* Observation intake: equal answers close the case
   as pin-confirmed for that probe; differing answers
   classify into the registered delta kind and route
   to the upgrade path -- never to a local patch that
   invents the newer data point by point. *)
type ucd_observation_outcome =
  | No_delta_on_probe
  | Registered_delta of UD.delta_kind
  | Unregistered_surface

let intake_ucd_observation obs =
  if obs.BC.pinned_answer = obs.BC.crate_answer then
    No_delta_on_probe
  else
    match BC.classify_observation obs with
    | Some kind -> Registered_delta kind
    | None -> Unregistered_surface

(* ---- sync_update error-path byte order ---- *)

(* Codex_frame_sync pinned crossterm
   SynchronizedUpdate::sync_update as: queue Begin,
   run closure, queue End even on closure error,
   flush, return closure value; Begin failure skips
   the closure, End failure skips the flush.  The
   fork source (openai-oss-forks crossterm rev
   dba8a0c) is not vendored, so the error paths are
   registered here as deciding cases.  Alternatives
   a capture could show, in decreasing plausibility
   for a `?`-chained implementation:
   (a) End skipped when the closure errors
       (begin?; closure()?; end?; flush?);
   (b) flush before End queueing is flushed with it
       -- byte-identical, see below;
   (c) End queued but flush skipped on closure error;
   (d) Begin failure still runs the closure.
   Byte visibility: Begin/End/frame bytes are visible
   in a pty capture; flush is a write-syscall
   boundary and is NOT byte-visible unless the
   capture records write chunking.  Cases (b)/(c)
   are therefore inconclusive from bytes alone and
   need a write-trace golden. *)
type sync_alternative =
  | Sync_pinned
  | Sync_end_skipped_on_closure_error
  | Sync_flush_skipped_on_closure_error
  | Sync_closure_runs_after_begin_failure

type sync_injection =
  | Inject_none
  | Inject_begin_failure
  | Inject_closure_error
  | Inject_end_failure
  | Inject_flush_failure

(* Expected byte template under an alternative, with
   [frame] the closure's own bytes.  None means the
   template is not byte-distinguishable (flush
   placement) or the injection cannot produce bytes
   (Begin failure under the pin). *)
let rec sync_expected_bytes alternative injection ~frame =
  let b = FS.begin_bytes and e = FS.end_bytes in
  match (alternative, injection) with
  | Sync_pinned, Inject_none -> Some (b ^ frame ^ e)
  | Sync_pinned, Inject_begin_failure -> Some ""
  | Sync_pinned, Inject_closure_error -> Some (b ^ frame ^ e)
  | Sync_pinned, Inject_end_failure -> Some (b ^ frame)
  | Sync_pinned, Inject_flush_failure -> Some (b ^ frame ^ e)
  | Sync_end_skipped_on_closure_error, Inject_closure_error ->
      Some (b ^ frame)
  | Sync_end_skipped_on_closure_error, _ ->
      sync_expected_bytes Sync_pinned injection ~frame
  | Sync_flush_skipped_on_closure_error, _ -> None
  | Sync_closure_runs_after_begin_failure, Inject_begin_failure ->
      Some frame
  | Sync_closure_runs_after_begin_failure, _ ->
      sync_expected_bytes Sync_pinned injection ~frame

(* Which injections distinguish which alternative
   from the pin, byte-wise. *)
let sync_case_distinguishes alternative injection =
  match
    ( sync_expected_bytes Sync_pinned injection ~frame:"F",
      sync_expected_bytes alternative injection ~frame:"F" )
  with
  | Some pinned, Some alt -> pinned <> alt
  | _ -> false

let classify_sync_capture injection ~frame captured =
  let pinned = sync_expected_bytes Sync_pinned injection ~frame in
  if Some captured = pinned then Pin_confirmed
  else
    let alternatives =
      [ Sync_end_skipped_on_closure_error;
        Sync_closure_runs_after_begin_failure ]
    in
    match
      List.find_opt
        (fun alt ->
          sync_expected_bytes alt injection ~frame = Some captured)
        alternatives
    with
    | Some Sync_end_skipped_on_closure_error ->
        Alternative_shown "End skipped on closure error"
    | Some Sync_closure_runs_after_begin_failure ->
        Alternative_shown "closure runs after Begin failure"
    | _ ->
        if injection = Inject_flush_failure then
          Inconclusive
            "flush placement is not byte-visible; needs \
             write-chunking trace"
        else Resolution_delta

(* Error propagation shape at the 9 wrap sites
   (round 10 inventory): every site uses `??`, outer
   io error from begin/end/flush, inner from the
   closure.  Under the pin a closure error surfaces
   only after End+flush; under alternative (a) it
   surfaces with the terminal left in synchronized
   mode -- the user-visible consequence that makes
   this case worth deciding. *)
let sync_error_consequence = function
  | Sync_pinned ->
      "closure error surfaces after End queued and \
       flushed; terminal never left synchronized"
  | Sync_end_skipped_on_closure_error ->
      "closure error leaves DECSET 2026 set; next \
       frame's Begin is a no-op and its End commits \
       both frames"
  | Sync_flush_skipped_on_closure_error ->
      "End queued but unflushed; bytes sit in the \
       stdout buffer until the next write"
  | Sync_closure_runs_after_begin_failure ->
      "frame bytes emitted unsynchronized after a \
       failed Begin"

(* ---- pty / byte-exact golden classes ---- *)

(* CONTRACT section 7 golden class (d): TUI pty
   screen capture.  Upstream's own test surface at
   52baeae, transcribed as the registration inventory
   (counts from the tree, not from running anything):
   - 1,670 insta .snap files under codex-rs/tui,
     1,919 assert_snapshot/assert_debug_snapshot
     call sites: Buffer/text snapshots, not bytes;
   - tests/test_backend.rs VT100Backend (src/
     test_backend.rs): renders into a vt100 screen
     model for suite assertions;
   - tests/suite/focus_palette.rs PtyCodex: real
     openpty spawn of the binary, screen_contains /
     wait_for_screen over a vt100 parse, startup
     query answering, last-marker completeness;
   - openpty unit tests: custom_terminal.rs,
     tui_panic_tests.rs, tui_startup_tests.rs,
     app/tests/startup.rs;
   - suite snapshots: 5 .snap under tests/suite/
     snapshots (daemon compatibility, focus palette).
   Byte-exact goldens (raw escape stream equality)
   exist upstream only as targeted byte assertions
   (sync markers, query replies), not as whole-frame
   fixtures -- whole-frame byte equality is our
   conformance choice, registered as such. *)
type golden_class =
  | Buffer_snapshot (* insta .snap: cell grid text *)
  | Vt100_screen (* parsed screen contents *)
  | Pty_screen_contains (* substring over vt100 parse *)
  | Raw_bytes_exact (* escape stream byte equality *)
  | Raw_bytes_contains (* marker/query byte presence *)

type golden_class_facts = {
  golden_class : golden_class;
  upstream_evidence : string;
  decides : string;
  blind_to : string;
}

let golden_classes =
  [ { golden_class = Buffer_snapshot;
      upstream_evidence = "1,670 .snap files, 1,919 assert sites";
      decides = "layout, wording, style runs as text";
      blind_to = "escape byte order, sync wrapping, flush" };
    { golden_class = Vt100_screen;
      upstream_evidence = "tests/test_backend.rs VT100Backend";
      decides = "final screen state after a byte stream";
      blind_to = "intermediate frames, redundant paints" };
    { golden_class = Pty_screen_contains;
      upstream_evidence = "tests/suite/focus_palette.rs PtyCodex";
      decides = "startup/exit behaviour of the real binary";
      blind_to = "exact layout outside the needle" };
    { golden_class = Raw_bytes_exact;
      upstream_evidence =
        "targeted byte assertions only upstream; \
         whole-frame fixtures are occx conformance";
      decides = "paint order, ModifierDiff, OSC 8, sync wrap";
      blind_to = "nothing byte-wise; brittle to version skew" };
    { golden_class = Raw_bytes_contains;
      upstream_evidence =
        "daemon_startup/worktree_stack last-marker predicate";
      decides = "marker presence and tail completeness";
      blind_to = "frame contents between markers" } ]

(* Normalization a pty capture must undergo before
   comparison, and what must never be normalized
   away.  Each rule names its reason; a diff that
   survives normalization is classified by the
   CONTRACT three-way rule, not re-normalized. *)
type normalization_rule = {
  rule : string;
  reason : string;
  forbidden : bool;
    (* true: applying this would hide a real diff *)
}

let normalization_rules =
  [ { rule = "record terminal size with the capture";
      reason = "layout is size-dependent; size is provenance";
      forbidden = false };
    { rule = "scrub absolute paths (CODEX_HOME, cwd, tmpdirs)";
      reason = "machine-dependent, not behaviour";
      forbidden = false };
    { rule = "scrub timestamps, durations, session/thread ids";
      reason = "run-dependent values in status/history";
      forbidden = false };
    { rule = "answer startup terminal queries deterministically";
      reason =
        "PtyCodex answer_startup_queries: DA1/palette/\
         cursor replies change the paint path";
      forbidden = false };
    { rule = "wait for last sync marker = End before reading";
      reason =
        "Codex_frame_sync.last_marker_is_end completeness \
         predicate from daemon/worktree tests";
      forbidden = false };
    { rule = "strip DECSET 2026 markers before comparing";
      reason = "sync wrapping is itself under test";
      forbidden = true };
    { rule = "collapse SGR sequences or sort paint commands";
      reason = "ModifierDiff order is byte-exact surface";
      forbidden = true };
    { rule = "trim trailing spaces per row in raw bytes";
      reason = "ClearToEnd vs explicit spaces differ in bytes";
      forbidden = true } ]

let normalization_allowed rule =
  not
    (List.exists
       (fun r -> r.rule = rule && r.forbidden)
       normalization_rules)

(* Capture completeness gate before any comparison:
   no unmatched Begin at the tail (round 10), and
   provenance complete. *)
let capture_ready provenance output =
  provenance_complete provenance && FS.last_marker_is_end output

(* Three-way diff classification (CONTRACT section 7):
   version-skew known diffs are registered, never
   fixed by rolling the spec back; version-independent
   rendering diffs are fixed immediately; wording/flag
   surfaces align to the binary only if it is the
   release target. *)
type diff_class =
  | Version_skew_known_diff
  | Rendering_diff_fix_now
  | Wording_surface_release_target_only

let classify_pty_diff ~surface_is_wording_or_flags
    ~surface_existed_at_oracle ~release_target_is_oracle =
  if not surface_existed_at_oracle then Version_skew_known_diff
  else if surface_is_wording_or_flags then
    if release_target_is_oracle then Rendering_diff_fix_now
    else Wording_surface_release_target_only
  else Rendering_diff_fix_now

(* ---- the registry ---- *)

let x9_cases =
  List.map
    (fun probe ->
      { id = probe.probe_id;
        convention =
          (match probe.alternative with
           | BC.Initiators_at_pushed_level ->
               "X9 initiator byte level"
           | BC.Pdf_at_pre_pop_level -> "X9 PDF byte level"
           | BC.Bn_at_paragraph_level -> "BN byte level"
           | BC.Pinned -> "X9 pinned");
        probe = probe.rationale;
        pinned_expectation =
          "levels from Codex_bidi_paragraph on the probe text";
        alternative_expectation =
          "flip-affected positions at the alternative level, \
           visible positions identical";
        decided_by = [ Crate_source_data ];
        status = Registered_awaiting_capture })
    x9_probes

let l1_cases =
  List.map
    (fun probe ->
      { id = probe.l1_id;
        convention = "L1 whitespace scan";
        probe = probe.rationale;
        pinned_expectation = "contiguous-WS scan (BN/initiator stops)";
        alternative_expectation = "scan skips X9-removed";
        decided_by = [ Crate_source_data ];
        status = Registered_awaiting_capture })
    l1_probes

let sync_cases =
  [ { id = "sync-closure-error-end";
      convention = "sync_update error path";
      probe = "erroring draw closure inside Tui::draw wrap site";
      pinned_expectation = "Begin frame End, then error surfaces";
      alternative_expectation = "Begin frame, error, no End";
      decided_by = [ Crate_source_data; Oracle_binary_pty ];
      status = Registered_awaiting_capture };
    { id = "sync-begin-failure";
      convention = "sync_update error path";
      probe = "stdout write failure at Begin queueing";
      pinned_expectation = "closure never runs, no bytes";
      alternative_expectation = "closure runs unsynchronized";
      decided_by = [ Crate_source_data ];
      status = Registered_awaiting_capture };
    { id = "sync-end-failure-flush";
      convention = "sync_update error path";
      probe = "End queueing failure after successful closure";
      pinned_expectation = "flush skipped, error surfaces";
      alternative_expectation = "flush still attempted";
      decided_by = [ Crate_source_data ];
      status =
        Registered_awaiting_capture
        (* byte-inconclusive: flush is not byte-visible *) };
    { id = "sync-flush-order";
      convention = "sync_update error path";
      probe = "write-chunking trace of one wrapped frame";
      pinned_expectation = "single flush after End";
      alternative_expectation = "flush before End / per command";
      decided_by = [ Crate_source_data ];
      status = Registered_awaiting_capture } ]

let pty_cases =
  [ { id = "pty-startup-first-frame";
      convention = "pty byte-exact";
      probe = "spawn in pty at recorded size, answer queries, \
               wait last-marker End";
      pinned_expectation =
        "first frame bytes from Codex_paint_exec + frame_sync";
      alternative_expectation = "oracle binary first frame";
      decided_by = [ Oracle_binary_pty ];
      status = Registered_awaiting_capture };
    { id = "pty-approval-popup";
      convention = "pty byte-exact";
      probe = "approval overlay paint (hybrid permission gate)";
      pinned_expectation = "codex wording, opencode popup shape";
      alternative_expectation = "oracle approval overlay";
      decided_by = [ Oracle_binary_pty ];
      status = Registered_awaiting_capture };
    { id = "pty-resize-reflow";
      convention = "pty byte-exact";
      probe = "SIGWINCH resize during idle, draw_with_resize_reflow";
      pinned_expectation = "wrapped reflow frame, history replay";
      alternative_expectation = "oracle resize frame";
      decided_by = [ Oracle_binary_pty ];
      status = Registered_awaiting_capture };
    { id = "pty-exit-restore";
      convention = "pty byte-exact";
      probe = "quit key, capture restore sequence to exit";
      pinned_expectation =
        "TerminalRestoreGuard restore bytes, exit info";
      alternative_expectation = "oracle restore bytes";
      decided_by = [ Oracle_binary_pty ];
      status = Registered_awaiting_capture } ]

let registry = x9_cases @ l1_cases @ ucd_delta_cases @ sync_cases @ pty_cases

let registry_ids_unique =
  let ids = List.map (fun c -> c.id) registry in
  List.length ids
  = List.length (List.sort_uniq String.compare ids)

(* Every convention named in round 9 has at least one
   deciding case here, except L1 scope, which upstream
   source already decides. *)
let conventions_covered =
  List.for_all
    (fun (conv : UD.convention) ->
      conv.UD.name = "L1 scope in bidi.rs"
      || List.exists (fun c -> c.convention = conv.UD.name) registry)
    UD.conventions
