(* Precomputed-capture comparison semantics (round 12).

   Upstream anchors: codex-rs/tui snapshot tests (insta
   .snap, 1,670 files at 52baeae), VT100Backend buffer
   assertions, PtyCodex captures, and the crate-data
   goldens registered in Codex_golden_registry (X9/L1
   level arrays, UCD delta observations, sync_update
   byte templates).  CONTRACT section 7: differential
   testing against oracle 0.164.0-alpha.9, three-way
   classification (transcription bug / known diff from
   version skew / wording-or-flags surface).

   Rounds 10-11 registered deciding cases and their
   classifiers.  This module is the comparison layer
   underneath them: given a precomputed expectation and
   a precomputed capture (both plain data -- taking the
   capture is post-hard-rule work and never happens
   here), decide equality, locate the first difference,
   and classify it.  No tolerance anywhere: byte-exact
   means byte-exact, level arrays compare elementwise,
   and the only permitted normalisations are the ones
   Codex_golden_registry.normalization_rules allows,
   applied in a fixed order, each application recorded
   so a normalised match is never mistaken for a raw
   match.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live + tui_notty produce the
   frames being compared at wiring; permission.ml the
   hybrid popup; tui_util the grapheme engine under
   Codex_buffer_grapheme_diff.  Reused in code:
   Codex_golden_registry verdicts/normalisation rules,
   Codex_bidi_conventions x-level projection,
   Codex_frame_sync markers. *)

module GR = Codex_golden_registry
module BC = Codex_bidi_conventions
module FS = Codex_frame_sync

(* ---- byte comparison ---- *)

type byte_diff = {
  first_offset : int; (* first differing byte index *)
  expected_byte : int option; (* None = expected ended *)
  captured_byte : int option; (* None = capture ended *)
  common_prefix : int;
  common_suffix : int;
  expected_len : int;
  captured_len : int;
}

let compare_bytes expected captured =
  if expected = captured then None
  else begin
    let le = String.length expected
    and lc = String.length captured in
    let limit = min le lc in
    let prefix = ref 0 in
    while !prefix < limit
          && expected.[!prefix] = captured.[!prefix] do
      incr prefix
    done;
    let suffix = ref 0 in
    while !suffix < limit - !prefix
          && expected.[le - 1 - !suffix]
             = captured.[lc - 1 - !suffix] do
      incr suffix
    done;
    Some
      { first_offset = !prefix;
        expected_byte =
          (if !prefix < le then Some (Char.code expected.[!prefix])
           else None);
        captured_byte =
          (if !prefix < lc then Some (Char.code captured.[!prefix])
           else None);
        common_prefix = !prefix;
        common_suffix = !suffix;
        expected_len = le;
        captured_len = lc }
  end

let bytes_equal a b = compare_bytes a b = None

(* Context window around the first difference, for the
   diff report.  Bytes are shown escaped: a raw ESC in
   a report would repaint the reporter's terminal, and
   a raw trailing space is invisible -- both are
   exactly the bytes these goldens exist to pin. *)
let escape_byte c =
  match c with
  | '\x1b' -> "\\e"
  | '\n' -> "\\n"
  | '\r' -> "\\r"
  | '\t' -> "\\t"
  | ' ' -> "\\s"
  | c when Char.code c >= 0x21 && Char.code c <= 0x7e ->
      String.make 1 c
  | c -> Printf.sprintf "\\x%02x" (Char.code c)

let escape_string s =
  let buf = Buffer.create (String.length s * 2) in
  String.iter (fun c -> Buffer.add_string buf (escape_byte c)) s;
  Buffer.contents buf

let diff_context ~radius s offset =
  let lo = max 0 (offset - radius) in
  let hi = min (String.length s) (offset + radius + 1) in
  if lo >= hi then ""
  else escape_string (String.sub s lo (hi - lo))

(* Fingerprint for registry bookkeeping: two captures
   with the same fingerprint and length are treated as
   the same precomputed input for dedup purposes only;
   verdicts always come from the full comparison. *)
let fingerprint s =
  Printf.sprintf "%d:%s" (String.length s)
    (Digest.to_hex (Digest.string s))

(* ---- normalisation pipeline ---- *)

(* The allowed normalisations, in application order.
   Order matters: CRLF folding before trailing-space
   trimming would hide a "\r " sequence; the registry
   forbids trimming raw trailing spaces at all, so the
   pipeline simply has no such step.  Forbidden rules
   (strip sync markers, collapse SGR, trim raw trailing
   spaces) are rejected at pipeline construction, not
   silently ignored: a comparison that asks for one is
   a bug in the harness, and it must fail loudly
   before it can manufacture a pass. *)
type normalization_step =
  | Fold_crlf_to_lf
  | Strip_final_newline
  | Replace_home_path of string (* captured $HOME -> ~ *)
  | Replace_tmp_path of string

type pipeline_rejection =
  | Forbidden_normalization of string
  | Unknown_normalization of string

let step_name = function
  | Fold_crlf_to_lf -> "fold CRLF to LF"
  | Strip_final_newline -> "strip one final newline"
  | Replace_home_path _ -> "replace home path"
  | Replace_tmp_path _ -> "replace tmp path"

let forbidden_names =
  [ "strip DECSET 2026 markers before comparing";
    "collapse SGR sequences or sort paint commands";
    "trim trailing spaces per row in raw bytes";
    "strip ANSI escapes"; "sort lines"; "case-fold" ]

let validate_pipeline names =
  let rec go = function
    | [] -> Ok ()
    | name :: rest ->
        if List.mem name forbidden_names then
          Error (Forbidden_normalization name)
        else if
          (List.exists
             (fun r -> r.GR.rule = name)
             GR.normalization_rules
           && GR.normalization_allowed name)
          || List.mem name
               [ "fold CRLF to LF"; "strip one final newline";
                 "replace home path"; "replace tmp path" ]
        then go rest
        else Error (Unknown_normalization name)
  in
  go names

let replace_all ~needle ~by s =
  if needle = "" then s
  else begin
    let buf = Buffer.create (String.length s) in
    let n = String.length s and m = String.length needle in
    let i = ref 0 in
    while !i < n do
      if !i + m <= n && String.sub s !i m = needle then begin
        Buffer.add_string buf by;
        i := !i + m
      end
      else begin
        Buffer.add_char buf s.[!i];
        incr i
      end
    done;
    Buffer.contents buf
  end

let apply_step step s =
  match step with
  | Fold_crlf_to_lf -> replace_all ~needle:"\r\n" ~by:"\n" s
  | Strip_final_newline ->
      let n = String.length s in
      if n > 0 && s.[n - 1] = '\n' then String.sub s 0 (n - 1)
      else s
  | Replace_home_path home -> replace_all ~needle:home ~by:"~" s
  | Replace_tmp_path tmp -> replace_all ~needle:tmp ~by:"$TMP" s

(* Apply a pipeline, recording which steps actually
   changed the bytes.  A match that needed a step is
   reported as normalised, never as raw. *)
let apply_pipeline steps s =
  List.fold_left
    (fun (acc, applied) step ->
      let next = apply_step step acc in
      if next = acc then (acc, applied)
      else (next, step_name step :: applied))
    (s, []) steps
  |> fun (result, applied) -> (result, List.rev applied)

type comparison =
  | Raw_equal
  | Normalised_equal of string list (* steps that fired *)
  | Different of byte_diff

let compare_with_pipeline steps expected captured =
  match compare_bytes expected captured with
  | None -> Raw_equal
  | Some _ ->
      let expected', applied_e = apply_pipeline steps expected in
      let captured', applied_c = apply_pipeline steps captured in
      if expected' = captured' then
        Normalised_equal (applied_e @ applied_c)
      else
        (match compare_bytes expected' captured' with
         | Some d -> Different d
         | None -> Raw_equal (* unreachable *))

(* ---- level-array comparison (X9 / L1) ---- *)

type level_diff = {
  index : int;
  expected_level : int option; (* None in BidiTest 'x' *)
  captured_level : int;
}

(* BidiTest projection: removed positions are 'x' in
   the expected field.  Comparing a capture against
   the projection therefore has three outcomes per
   position: visible levels must match exactly, 'x'
   positions are unconstrained by BidiTest (that is
   the whole X9 convention question), and a length
   mismatch voids the comparison. *)
let compare_x_levels expected captured =
  if List.length expected <> Array.length captured then
    Error "level array length differs from probe"
  else
    Ok
      (List.filter_map
         (fun (i, exp) ->
           match exp with
           | None -> None
           | Some level ->
               if level = captured.(i) then None
               else
                 Some
                   { index = i; expected_level = Some level;
                     captured_level = captured.(i) })
         (List.mapi (fun i e -> (i, e)) expected))

let x_levels_match expected captured =
  compare_x_levels expected captured = Ok []

(* Constraint comparison for alternatives that are
   not exact values (PDF at pre-pop level is only
   known to exceed the pin).  A constraint is checked,
   never upgraded to an equality the source does not
   support. *)
type level_constraint =
  | Exactly of int
  | Greater_than of int
  | At_most of int
  | Unconstrained

let constraint_holds constraint_ level =
  match constraint_ with
  | Exactly n -> level = n
  | Greater_than n -> level > n
  | At_most n -> level <= n
  | Unconstrained -> true

let constraints_hold constraints captured =
  List.length constraints = Array.length captured
  && List.for_all
       (fun (i, c) -> constraint_holds c captured.(i))
       (List.mapi (fun i c -> (i, c)) constraints)

(* ---- frame comparison (pty byte-exact) ---- *)

(* A captured frame is complete only when its last
   sync marker is End (round 10 predicate); comparing
   an incomplete frame against a golden would classify
   a truncated capture as a rendering diff.  Completeness
   is checked before equality, and an incomplete frame
   is Inconclusive, never Different. *)
type frame_comparison =
  | Frame_equal
  | Frame_normalised_equal of string list
  | Frame_different of byte_diff
  | Frame_incomplete_capture
  | Frame_incomplete_expectation

let compare_frames steps expected captured =
  if not (FS.last_marker_is_end expected) then
    Frame_incomplete_expectation
  else if not (FS.last_marker_is_end captured) then
    Frame_incomplete_capture
  else
    match compare_with_pipeline steps expected captured with
    | Raw_equal -> Frame_equal
    | Normalised_equal applied -> Frame_normalised_equal applied
    | Different d -> Frame_different d

(* Split a multi-frame capture at sync End markers.
   Bytes before the first Begin are preamble (enter
   alt screen, kitty flags) and are compared as their
   own segment; nesting is uncounted upstream, so an
   inner End closes the segment exactly as it commits
   the outer frame on a real terminal. *)
let split_frames output =
  let end_marker = FS.end_bytes in
  let m = String.length end_marker in
  let n = String.length output in
  let segments = ref [] in
  let start = ref 0 in
  let i = ref 0 in
  while !i + m <= n do
    if String.sub output !i m = end_marker then begin
      segments :=
        String.sub output !start (!i + m - !start) :: !segments;
      start := !i + m;
      i := !start
    end
    else incr i
  done;
  if !start < n then
    segments := String.sub output !start (n - !start) :: !segments;
  List.rev !segments

let compare_frame_sequences steps expected captured =
  let expected_frames = split_frames expected in
  let captured_frames = split_frames captured in
  if List.length expected_frames <> List.length captured_frames
  then
    Error
      (Printf.sprintf "frame count %d vs %d"
         (List.length expected_frames)
         (List.length captured_frames))
  else
    Ok
      (List.map2 (compare_frames steps) expected_frames
         captured_frames)

(* ---- summary / classification ---- *)

type summary = {
  total : int;
  raw_equal : int;
  normalised_equal : int;
  different : int;
  inconclusive : int;
}

let empty_summary =
  { total = 0; raw_equal = 0; normalised_equal = 0;
    different = 0; inconclusive = 0 }

let add_verdict summary verdict =
  let summary = { summary with total = summary.total + 1 } in
  match verdict with
  | GR.Pin_confirmed ->
      { summary with raw_equal = summary.raw_equal + 1 }
  | GR.Alternative_shown _ | GR.Resolution_delta ->
      { summary with different = summary.different + 1 }
  | GR.Inconclusive _ ->
      { summary with inconclusive = summary.inconclusive + 1 }

let summarise verdicts = List.fold_left add_verdict empty_summary verdicts

(* CONTRACT section 7 three-way classification of a
   differing precomputed pair.  Version skew may only
   be claimed with complete provenance naming the
   oracle version; without it a diff is a transcription
   bug until proven otherwise. *)
type diff_classification =
  | Transcription_bug
  | Known_diff_version_skew of string (* oracle version *)
  | Wording_or_flags_surface
  | Not_a_diff

let classify_diff ~surface_is_wording_or_flags provenance comparison =
  match comparison with
  | Raw_equal | Normalised_equal _ -> Not_a_diff
  | Different _ ->
      if surface_is_wording_or_flags then Wording_or_flags_surface
      else
        (match provenance.GR.oracle_version with
         | Some version
           when provenance.GR.source = GR.Oracle_binary_pty
                && GR.provenance_complete provenance ->
             Known_diff_version_skew version
         | _ -> Transcription_bug)

(* Determinism guard: comparing the same precomputed
   pair twice must give the same result; the pipeline
   is pure, so this is a statement about the harness,
   recorded so a future stateful normaliser cannot
   sneak in unnoticed. *)
let comparison_is_deterministic steps expected captured =
  compare_with_pipeline steps expected captured
  = compare_with_pipeline steps expected captured

let _ = BC.x_level_string (* projection reused by callers *)
