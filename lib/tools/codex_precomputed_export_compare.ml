(* Precomputed comparison + crate goldens + precision edges
   (tools side, round 12). Transcription only: no golden is
   run, fetched or compared against a live binary here (hard
   rule to 2026-12-24 07:36 CST); this module is the compare
   engine and the edge arithmetic a post-hard-rule verify
   pass executes mechanically.

   Upstream, by section:
   1. app-server-protocol/src/precomputed_exports.rs -- the
      precomputed-export compare/write semantics (stable vs
      experimental sets, BTreeMap order, GENERATED header,
      index handling, path validation, trailing-whitespace
      trim, prettier step) as the model for comparing any
      precomputed surface, tools catalog/spec snapshots
      included. The protocol line owns the payload; the
      comparison rules are shared.
   2. insta snapshot bodies (crate goldens, deepening round
      11's registry in Codex_crate_goldens, reused unchanged):
      filename grammar, header/body split, body compare with
      registered normalizations, diff classification input.
   3. Precision edges across the tools surface: f64->u64
      truncation/saturation, yield/clamp boundaries, patch
      budget rounding, f32 dot-product rounding, token
      estimation, saturating counters, id/revision exhaustion.

   ococ reuse: Codex_json, Codex_crate_goldens registry and
   Codex_image_decision dimension math reused unchanged;
   ococ goldens pin opencode surfaces and are not reused. *)

module Json = Codex_json
module Goldens = Codex_crate_goldens
module Decision = Codex_image_decision

(* ============================================================ *)
(* 1. Precomputed exports: sets, order, write/compare rules     *)
(* ============================================================ *)

let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"

type export_set = Stable | Experimental

let export_set_of_experimental = function
  | true -> Experimental
  | false -> Stable

let export_archive_name = function
  | Stable -> "app-server-exports-stable.json.zst"
  | Experimental -> "app-server-exports-experimental.json.zst"

(* PrecomputedExports: three BTreeMap<String,String> --
   typescript, json_schema, internal_json_schema. Iteration
   is byte-lexicographic by relative path; duplicate keys are
   impossible by construction (serde map decode, last wins
   in the JSON object before the map is built). Load errors:
   zstd context "decompress precomputed app-server protocol
   exports", JSON context "decode precomputed app-server
   protocol exports". Internal schema always loads Stable,
   even for experimental callers. *)
let decompress_context = "decompress precomputed app-server protocol exports"
let decode_context = "decode precomputed app-server protocol exports"
let internal_schema_set = Stable

type generate_ts_options = {
  generate_indices : bool;
  ensure_headers : bool;
  run_prettier : bool;
  experimental_api : bool;
}

let default_ts_options =
  {
    generate_indices = true;
    ensure_headers = true;
    run_prettier = true;
    experimental_api = false;
  }

(* write_typescript_exports per entry, in map order: index.ts
   (file_name exactly) skipped when generate_indices=false;
   contents verbatim when ensure_headers or is_index, else
   GENERATED_TS_HEADER stripped when present (absent header
   is not an error). generate_types = generate_ts then
   generate_json; generate_json writes json_schema only. *)
let is_index_path path =
  let base =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  base = "index.ts"

let strip_generated_header contents =
  let n = String.length generated_ts_header in
  if String.length contents >= n && String.sub contents 0 n = generated_ts_header
  then String.sub contents n (String.length contents - n)
  else contents

type ts_write_decision = Skip_index | Write_verbatim | Write_stripped of string

let ts_write_decision options ~relative_path ~archived_contents =
  let index = is_index_path relative_path in
  if index && not options.generate_indices then Skip_index
  else if options.ensure_headers || index then Write_verbatim
  else Write_stripped (strip_generated_header archived_contents)

(* validated_relative_path: empty path or any component that
   is not Normal (RootDir, CurDir, ParentDir, Prefix) bails
   "invalid precomputed export path: {path}". Note "a//b"
   and "a/./b" normalize through components(): CurDir inside
   is dropped by Path::components except a leading "./",
   which yields CurDir and is rejected. *)
let invalid_export_path path =
  Printf.sprintf "invalid precomputed export path: %s" path

let validated_relative_path path =
  if path = "" then Error (invalid_export_path path)
  else if String.length path > 0 && path.[0] = '/' then
    Error (invalid_export_path path)
  else begin
    let parts = String.split_on_char '/' path in
    let bad =
      List.exists (fun p -> p = ".." || p = "") parts
      || (match parts with "." :: _ -> true | _ -> false)
    in
    if bad then Error (invalid_export_path path) else Ok path
  end

(* write_export: parent must exist as a path component
   ("precomputed export path should have a parent" -- a bare
   filename joined to out_dir still has out_dir as parent),
   create_dir_all(parent) context "Failed to create {parent}",
   write context "Failed to write {path}". No atomic rename,
   no fsync: a crash can leave a torn export, and compare
   must treat that as a diff, not corruption. *)
let export_parent_context = "precomputed export path should have a parent"

(* Prettier step: only when run_prettier, a prettier path is
   given, and at least one TS file was written; argv
   --write --log-level warn <files...>; spawn failure context
   "Failed to invoke Prettier at {path}", nonzero status
   "Prettier failed with status {status}". Trailing-whitespace
   trim runs after prettier, over exactly the written files,
   rewriting only files that change. *)
let prettier_argv files = [ "--write"; "--log-level"; "warn" ] @ files

let prettier_spawn_context path =
  Printf.sprintf "Failed to invoke Prettier at %s" path

let prettier_failed status =
  Printf.sprintf "Prettier failed with status %s" status

(* trim_trailing_line_whitespace: per line (split_inclusive
   '\n'), strip trailing spaces/tabs only -- '\r' is kept, so
   a CRLF line keeps its '\r' and spaces before it are NOT
   trimmed; the final unterminated line is trimmed too. *)
let trim_trailing_line_whitespace content =
  let lines = String.split_on_char '\n' content in
  let trim_end s =
    let rec cut i =
      if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t') then cut (i - 1)
      else i
    in
    String.sub s 0 (cut (String.length s))
  in
  String.concat "\n" (List.map trim_end lines)

(* Compare semantics for a precomputed surface: byte equality
   after the same transforms the writer applies (header rule,
   index skip, trailing trim for TS). A file present on disk
   but absent from the map is stale, not compared; a map
   entry absent on disk is missing; order of first diff is
   map order. *)
type compare_outcome =
  | Compare_equal
  | Compare_diff of string (* first differing path *)
  | Compare_missing of string
  | Compare_stale of string list

let compare_exports ~expected ~actual =
  let rec loop = function
    | [] ->
        let stale =
          List.filter_map
            (fun (path, _) ->
              if List.mem_assoc path expected then None else Some path)
            actual
        in
        if stale = [] then Compare_equal else Compare_stale stale
    | (path, contents) :: rest -> (
        match List.assoc_opt path actual with
        | None -> Compare_missing path
        | Some on_disk ->
            if on_disk = contents then loop rest else Compare_diff path)
  in
  loop expected

(* Canonical JSON compare for tools precomputed surfaces
   (tool specs, catalog snapshots): object key order is
   normalized by sorting, array order is significant, Int
   and integral Float compare equal (serde_json Number
   equality across representations is value-based for the
   integers tools emit), strings byte-equal, duplicate keys
   keep the last occurrence (serde_json Map insert). *)
let rec canonicalize = function
  | Json.Object fields ->
      let dedup =
        List.fold_left
          (fun acc (k, v) -> (k, canonicalize v) :: List.remove_assoc k acc)
          [] fields
      in
      Json.Object (List.sort (fun (a, _) (b, _) -> String.compare a b) dedup)
  | Json.Array items -> Json.Array (List.map canonicalize items)
  | Json.Float f when Float.is_integer f && Float.abs f < 9.007199254740992e15
    ->
      Json.Int (int_of_float f)
  | Json.Raw_number text -> (
      match Json.to_int_opt (Json.Raw_number text) with
      | Some i
        when Float.abs (float_of_int i) < 9.007199254740992e15
             && (match float_of_string_opt text with
                 | Some f -> Float.is_integer f
                 | None -> false) ->
          Json.Int i
      | _ -> (
          match float_of_string_opt text with
          | Some f -> Json.Float f
          | None -> Json.Raw_number text))
  | other -> other

let rec json_equal a b =
  match (canonicalize a, canonicalize b) with
  | Json.Null, Json.Null -> true
  | Json.Bool x, Json.Bool y -> x = y
  | Json.Int x, Json.Int y -> x = y
  | Json.Float x, Json.Float y -> x = y
  | Json.String x, Json.String y -> x = y
  | Json.Array xs, Json.Array ys ->
      List.length xs = List.length ys && List.for_all2 json_equal xs ys
  | Json.Object xs, Json.Object ys ->
      List.length xs = List.length ys
      && List.for_all2 (fun (ka, va) (kb, vb) -> ka = kb && json_equal va vb) xs ys
  | _ -> false

(* First-diff path for a canonical compare: "$.a.b[2]" style,
   object keys in sorted order, array index order; a missing
   key/index reports the parent path with the absent member. *)
let first_json_diff a b =
  let rec go path a b =
    match (canonicalize a, canonicalize b) with
    | Json.Object xs, Json.Object ys ->
        let rec walk = function
          | [] -> (
              match
                List.find_opt (fun (k, _) -> not (List.mem_assoc k xs)) ys
              with
              | Some (k, _) -> Some (path ^ "." ^ k)
              | None -> None)
          | (k, va) :: rest -> (
              match List.assoc_opt k ys with
              | None -> Some (path ^ "." ^ k)
              | Some vb -> (
                  match go (path ^ "." ^ k) va vb with
                  | Some _ as diff -> diff
                  | None -> walk rest))
        in
        walk xs
    | Json.Array xs, Json.Array ys ->
        let rec walk i xs ys =
          match (xs, ys) with
          | [], [] -> None
          | [], _ | _, [] -> Some (Printf.sprintf "%s[%d]" path i)
          | x :: xs', y :: ys' -> (
              match go (Printf.sprintf "%s[%d]" path i) x y with
              | Some _ as diff -> diff
              | None -> walk (i + 1) xs' ys')
        in
        walk 0 xs ys
    | x, y -> if json_equal x y then None else Some path
  in
  go "$" a b

(* ============================================================ *)
(* 2. Crate goldens: filename grammar + body compare            *)
(* ============================================================ *)

(* .snap filename: crate__module__test[__name].snap, double
   underscore separators; single underscores live inside
   segments. An explicit snapshot name replaces the test-name
   suffix position. ".snap.new" is insta's pending file and
   never a golden. *)
type snap_name = {
  crate_ : string;
  module_path : string list;
  test : string;
  explicit_name : string option;
}

let split_double_underscore s =
  let n = String.length s in
  let rec loop i start acc =
    if i + 1 < n && s.[i] = '_' && s.[i + 1] = '_' then
      loop (i + 2) (i + 2) (String.sub s start (i - start) :: acc)
    else if i < n then loop (i + 1) start acc
    else List.rev (String.sub s start (n - start) :: acc)
  in
  loop 0 0 []

let parse_snap_filename filename =
  let suffix = ".snap" in
  let n = String.length filename and m = String.length suffix in
  if n <= m || String.sub filename (n - m) m <> suffix then None
  else begin
    let stem = String.sub filename 0 (n - m) in
    match split_double_underscore stem with
    | crate_ :: rest when List.length rest >= 2 ->
        let rec split_last = function
          | [ last ] -> ([], last)
          | x :: xs ->
              let init, last = split_last xs in
              (x :: init, last)
          | [] -> ([], "")
        in
        let module_path, test = split_last rest in
        Some { crate_; module_path; test; explicit_name = None }
    | _ -> None
  end

let is_pending_snap filename =
  let suffix = ".snap.new" in
  let n = String.length filename and m = String.length suffix in
  n > m && String.sub filename (n - m) m = suffix

(* Body compare: header (source/expression) is provenance,
   not compared content -- a moved test updates source:
   without a body diff. Body compares byte-exact after the
   registered volatile normalizations of the round-11
   registry; trailing newline at EOF is significant (insta
   writes exactly one). *)
let snap_bodies_equal ~expected ~actual =
  Goldens.snap_body expected = Goldens.snap_body actual

let snap_header_source text =
  Option.map (fun h -> h.Goldens.source) (Goldens.parse_snap_header text)

(* Diff classification input for CONTRACT section 7: identical
   after normalization -> no diff; version-skew surface ->
   known-diff; rendering/interaction -> fix now; wording/flag
   surface -> align only when the release target is the older
   binary. Delegates to the registry classifier. *)
let classify_golden_diff = Goldens.classify_diff

(* Measured registry invariants carried from round 11. *)
let golden_total = Goldens.measured_total_snapshots
let golden_counts_reconcile = Goldens.registry_counts_reconcile

(* ============================================================ *)
(* 3. Precision edges                                           *)
(* ============================================================ *)

(* f64 -> u64 (timers, delays): trunc toward zero, saturate
   at u64::MAX; NaN/inf/negative handled by callers before
   the cast (normalize_delay_ms maps them to 0). The f64
   nearest u64::MAX is 2^64, so min(trunc, 2^64) then cast
   saturates in Rust; OCaml keeps the float bound explicit. *)
let u64_max_as_f64 = 18446744073709551616.0

let f64_to_u64_saturating f =
  if Float.is_nan f then 0.0
  else if f <= 0.0 then 0.0
  else min (Float.trunc f) u64_max_as_f64

(* Yield clamps (unified_exec): empty poll 5000..max, non-
   empty 250..30000; code-mode grace threshold is inclusive
   at exactly 10_000ms. Saturating add for the grace: a
   yield of u64::MAX ms + 1s stays u64::MAX upstream
   (Duration saturating_add), then min with the limit. *)
let clamp_yield_ms ~empty ~requested ~max_ms =
  if empty then max 5000 (min requested max_ms)
  else max 250 (min requested 30000)

let grace_applies yield_ms = yield_ms >= 10_000

(* Patch budget: dimensions_fit uses div_ceil patches and a
   u64 patch count; output_dimensions_for_limits rounds the
   max-dimension scale (round half away from zero, f64
   round) then floors the patch scale. A 1xN image never
   shrinks below 1 on either axis. *)
let patch_count ~width ~height =
  Decision.div_ceil width Decision.prompt_image_patch_size
  * Decision.div_ceil height Decision.prompt_image_patch_size

let fits_high_detail ~width ~height =
  Decision.dimensions_fit width height Decision.high_detail_limits

let fits_original_detail ~width ~height =
  Decision.dimensions_fit width height Decision.original_detail_limits

(* f32 rounding (BM25 dot product): each product and partial
   sum is rounded to f32 in query-term order; OCaml float is
   f64, so round via Int32 bits. -0.0 + 0.0 = 0.0; NaN never
   arises from finite tf/idf. *)
let f32_round f = Int32.float_of_bits (Int32.bits_of_float f)

let f32_dot products =
  List.fold_left
    (fun acc p -> f32_round (acc +. f32_round p))
    0.0 products

(* Token estimation edges: byte length / 4 ceiling for the
   truncation estimator; empty text is 0 tokens, 1..4 bytes
   is 1. The estimator counts bytes, not chars: a 4-byte
   UTF-8 scalar is 1 token by this rule. *)
let estimate_tokens bytes = (bytes + 3) / 4

(* Saturating counters: omission u64, timeout/tool-call id
   u64 saturating_add (id sticks at MAX, duplicates possible
   only after 2^64 calls), catalog revision checked_add
   (overflow rejects admission instead of wrapping), cell id
   checked_add (overflow is CellIdSpaceExhausted). *)
type counter_policy = Saturating | Checked_reject | Checked_error

let counter_policy_of = function
  | `Omission | `Timeout_id | `Tool_call_id -> Saturating
  | `Catalog_revision -> Checked_reject
  | `Cell_id -> Checked_error

(* Duration comparisons are exact; the 50ms post-exit cap and
   250ms warm pool wait are inclusive deadlines (elapsed >=
   bound fires). Percentage/byte caps compare strictly
   greater: exactly at cap is admitted everywhere in the
   image/fs surface (79MiB, 10,240,000px, 64KiB diagnostic
   capacity, 4096 positioned notices). *)
let at_cap_admitted ~size ~cap = size <= cap
let deadline_fired ~elapsed_ms ~bound_ms = elapsed_ms >= bound_ms

(* Integer division edges: pool capacity limit/16 floors
   (15 fds -> 0 -> floored to 1 helper); base64 encoded_len
   (n+2)/3*4; header prefix 96KiB/3*4 = 131072 chars exactly;
   sanitizer base64 cap ceil(79MiB/3)*4. *)
let header_prefix_chars = 96 * 1024 / 3 * 4
let sanitizer_base64_cap = ((79 * 1024 * 1024 + 2) / 3) * 4

(* Float formatting for precomputed JSON: serde_json prints
   the shortest round-trip decimal (ryu); integral floats in
   tool specs print without a fraction in Value form but as
   e.g. 1.0 when the field is typed f64. Compare therefore
   goes through canonicalize, never string equality, for
   numbers. *)
let number_compare_via_canonical = true
