(* Crate goldens + precision body semantics, round 15
   (tools side). Rounds 11-14 registered the goldens
   registry, compare engine and insta render/compare; this
   module transcribes the remaining executable semantics:
   insta Settings resolution as codex actually uses it
   (clone_current, set_snapshot_path("snapshots"),
   set_prepend_module_to_snapshot(false), explicit snapshot
   names), INSTA_* environment update modes, assertion-kind
   rendering, filter/redaction application order, the exact
   tools-adjacent snapshot inventory at 52baeae, guardian
   path normalization, and the precision edges the verify
   pass must classify (float rendering, JSON escaping,
   integer saturation, duration/byte formatting). No golden
   is run or compared against a live binary here (hard rule
   to 2026-12-24 07:36 CST); byte-verify execution stays
   registered for after the rule lifts.

   Upstream: insta 1.46.3 (workspace Cargo.toml; no
   insta.yaml in tree, defaults apply), core/src/guardian/
   tests.rs + core/src/session/tests.rs Settings usage,
   core/tests/common/lib.rs INSTA_WORKSPACE_ROOT handling,
   measured .snap inventory at ~/workspace/codex 52baeae
   (1,991 total; core 264). Precision surfaces:
   serde_json number/string rendering, ryu float formatting
   as surfaced through tool outputs, std Duration Debug,
   and the saturating/checked arithmetic split already
   registered in Codex_precomputed_export_compare.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_crate_goldens registry, Codex_deflate_rsa_codec_body
   snap render/compare, Codex_precomputed_export_compare canonical
   JSON compare, Codex_json. ococ goldens pin opencode
   surfaces and are not reused. *)

module Goldens = Codex_crate_goldens
module Codec = Codex_deflate_rsa_codec_body
module Compare = Codex_precomputed_export_compare
module Json = Codex_json

(* ============================================================ *)
(* 1. insta Settings as codex uses them                         *)
(* ============================================================ *)

type settings = {
  snapshot_path : string option; (* relative to the test file *)
  prepend_module_to_snapshot : bool;
  snapshot_suffix : string option;
  omit_expression : bool;
  sort_maps : bool;
  filters : (string * string) list; (* regex, replacement *)
}

let settings_default =
  { snapshot_path = None;
    prepend_module_to_snapshot = true;
    snapshot_suffix = None;
    omit_expression = false;
    sort_maps = false;
    filters = [] }

(* The exact codex pattern (guardian/session tests): clone
   current, pin the snapshots directory beside the test
   module, disable module prepending because the explicit
   name already carries the full crate__module__test path. *)
let codex_settings =
  { settings_default with
    snapshot_path = Some "snapshots";
    prepend_module_to_snapshot = false }

(* Settings are thread-local and bind-scoped: clone_current
   snapshots the ambient settings, bind restores them after
   the closure even on panic. Nested binds shadow. *)
type settings_stack = settings list

let settings_current = function
  | [] -> settings_default
  | current :: _ -> current

let settings_bind stack settings = settings :: stack
let settings_unbind = function [] -> [] | _ :: rest -> rest

(* Snapshot file naming: explicit name wins verbatim;
   otherwise crate__module__test[__suffix], with the module
   path prepended only when prepend_module_to_snapshot.
   The file lands in <test dir>/<snapshot_path or
   "snapshots">/<name>.snap; a pending write is .snap.new. *)
let snapshot_name settings ~crate_name ~module_path ~test_name
    ~explicit_name =
  match explicit_name with
  | Some name -> name
  | None ->
      let base =
        if settings.prepend_module_to_snapshot then
          String.concat "__" [ crate_name; module_path; test_name ]
        else test_name
      in
      (match settings.snapshot_suffix with
       | Some suffix -> base ^ "__" ^ suffix
       | None -> base)

let snapshot_file_path settings ~test_dir ~name =
  let dir = Option.value settings.snapshot_path ~default:"snapshots" in
  Printf.sprintf "%s/%s/%s.snap" test_dir dir name

let pending_snapshot_path path = path ^ ".new"

(* INSTA_WORKSPACE_ROOT: core/tests/common sets it to the
   workspace root when unset so suite snapshots resolve
   regardless of the test binary's cwd; an existing value
   is never overwritten. *)
let insta_workspace_root ~existing ~workspace_root =
  match existing with Some _ -> existing | None -> Some workspace_root

(* ============================================================ *)
(* 2. INSTA_UPDATE modes                                        *)
(* ============================================================ *)

type update_mode =
  | Update_auto (* default: write .snap.new on mismatch, fail *)
  | Update_always (* overwrite .snap, pass *)
  | Update_new (* write .snap.new, pass *)
  | Update_unseen (* write only missing, fail on mismatch *)
  | Update_no (* never write, fail on mismatch/missing *)
  | Update_force_pass (* write .snap.new, always pass *)

let update_mode_of_env = function
  | None | Some "" | Some "auto" -> Update_auto
  | Some "always" -> Update_always
  | Some "new" -> Update_new
  | Some "unseen" -> Update_unseen
  | Some "no" -> Update_no
  | Some "force-pass" -> Update_force_pass
  | Some _ -> Update_auto (* unknown values fall back to auto *)

(* CI detection: INSTA_FORCE_PASS / CI env turns auto into
   no-write behavior so CI never mutates the tree. *)
let effective_update_mode ~env_update ~ci ~force_pass =
  if force_pass then Update_force_pass
  else
    match update_mode_of_env env_update with
    | Update_auto when ci -> Update_no
    | mode -> mode

type assertion_outcome =
  | Assert_pass
  | Assert_fail_write_pending
  | Assert_fail_no_write
  | Assert_write_and_pass
  | Assert_write_pending_and_pass

let assertion_decision mode ~existing_matches ~existing_present =
  if existing_present && existing_matches then Assert_pass
  else
    match mode with
    | Update_auto -> Assert_fail_write_pending
    | Update_always -> Assert_write_and_pass
    | Update_new -> Assert_write_pending_and_pass
    | Update_unseen ->
        if existing_present then Assert_fail_no_write
        else Assert_write_pending_and_pass
    | Update_no -> Assert_fail_no_write
    | Update_force_pass -> Assert_write_pending_and_pass

(* cargo insta accept/reject over pending files: accept
   renames .snap.new over .snap (creating when new), reject
   deletes the pending file; a pending file identical to
   the existing snapshot is stale and dropped either way
   (Codec.snap_new_decision). *)
type pending_action = Pending_accept | Pending_reject | Pending_drop_stale

let pending_action ~accept ~existing ~pending =
  match Codec.snap_new_decision ~existing ~pending with
  | Codec.Snap_new_stale_delete -> Pending_drop_stale
  | _ -> if accept then Pending_accept else Pending_reject

(* ============================================================ *)
(* 3. Assertion-kind rendering                                  *)
(* ============================================================ *)

type assertion_kind =
  | Assert_snapshot (* Display / string verbatim *)
  | Assert_debug_snapshot (* {:#?} pretty Debug *)
  | Assert_json_snapshot (* serde_json pretty, sorted if set *)
  | Assert_yaml_snapshot
  | Assert_csv_snapshot

(* JSON snapshot rendering: 2-space pretty print; map keys
   in insertion order unless sort_maps; the rendered body
   is what the .snap stores (no trailing newline added by
   the renderer -- the file format adds exactly one). *)
let rec render_json_pretty indent = function
  | Json.Null -> "null"
  | Json.Bool b -> if b then "true" else "false"
  | Json.Int i -> string_of_int i
  | Json.Float f -> Json.to_string (Json.Float f)
  | Json.Raw_number text -> text
  | Json.String s -> Json.to_string (Json.String s)
  | Json.Array [] -> "[]"
  | Json.Array items ->
      let inner = indent ^ "  " in
      "[\n"
      ^ String.concat ",\n"
          (List.map (fun v -> inner ^ render_json_pretty inner v) items)
      ^ "\n" ^ indent ^ "]"
  | Json.Object [] -> "{}"
  | Json.Object fields ->
      let inner = indent ^ "  " in
      "{\n"
      ^ String.concat ",\n"
          (List.map
             (fun (k, v) ->
               inner ^ Json.to_string (Json.String k) ^ ": "
               ^ render_json_pretty inner v)
             fields)
      ^ "\n" ^ indent ^ "}"

let render_assertion settings kind value =
  match kind with
  | Assert_json_snapshot ->
      let value =
        if settings.sort_maps then Compare.canonicalize value else value
      in
      render_json_pretty "" value
  | Assert_snapshot -> (
      match value with Json.String s -> s | other -> Json.to_string other)
  | Assert_debug_snapshot | Assert_yaml_snapshot | Assert_csv_snapshot ->
      Json.to_string value

(* Filters apply to the rendered text in registration
   order, before comparison; redactions apply to the value
   tree before rendering. Codex registers no insta filters
   at 52baeae -- normalization is done in test code
   (guardian path normalization below), which is why the
   registry records filters as an empty set. *)
let codex_registered_filters = []
let codex_registered_redactions = []

let apply_filters ~regex_replace settings text =
  List.fold_left
    (fun acc (pattern, replacement) -> regex_replace pattern replacement acc)
    text settings.filters

(* Guardian snapshot normalization: workspace-absolute
   paths are rewritten to a stable placeholder so the
   golden does not pin the checkout location; both slash
   directions are handled for windows paths. *)
let normalize_guardian_snapshot_paths ~workspace_root text =
  let replace_all haystack needle replacement =
    if needle = "" then haystack
    else
      let n = String.length haystack and m = String.length needle in
      let buf = Buffer.create n in
      let rec go i =
        if i + m <= n && String.sub haystack i m = needle then (
          Buffer.add_string buf replacement;
          go (i + m))
        else if i < n then (
          Buffer.add_char buf haystack.[i];
          go (i + 1))
      in
      go 0;
      Buffer.contents buf
  in
  let windows_root =
    String.map (fun c -> if c = '/' then '\\' else c) workspace_root
  in
  text
  |> fun t -> replace_all t workspace_root "<workspace>"
  |> fun t -> replace_all t windows_root "<workspace>"

(* ============================================================ *)
(* 4. Exact tools-adjacent inventory at 52baeae                  *)
(* ============================================================ *)

(* Measured this round (find core -name '*.snap'): suite
   241, world_state 15, unified_exec 4, guardian 3, session
   1; core/src/tools 0. The unified_exec and guardian names
   are exact; suite names are categorized in the registry. *)
let unified_exec_snapshots =
  [ "codex_core__unified_exec__stdin_approval__tests__internal_grant";
    "codex_core__unified_exec__stdin_approval__tests__network_mode";
    "codex_core__unified_exec__stdin_approval__tests__proxy_bypass";
    "codex_core__unified_exec__stdin_approval__tests__reduced_permissions" ]

let guardian_snapshots =
  [ "codex_core__guardian__tests__guardian_followup_review_request_layout";
    "codex_core__guardian__tests__guardian_review_request_layout";
    "codex_core__guardian__tests__network_access_guardian_prompt_layout" ]

let core_snapshot_dirs =
  [ ("core/tests/suite/snapshots", 241);
    ("core/src/context/world_state/snapshots", 15);
    ("core/src/unified_exec/snapshots", 4);
    ("core/src/guardian/snapshots", 3);
    ("core/src/session/snapshots", 1) ]

let core_snapshot_total =
  List.fold_left (fun acc (_, n) -> acc + n) 0 core_snapshot_dirs

let inventory_reconciles =
  core_snapshot_total = Goldens.core_measured_total
  && List.length unified_exec_snapshots = 4
  && List.length guardian_snapshots = 3

(* Snapshot filename grammar: crate__module__test[__name];
   the module segment itself contains no "__" in codex
   names, so splitting on "__" is exact for the inventory. *)
let parse_snapshot_filename name =
  let name =
    if String.ends_with ~suffix:".snap" name then
      String.sub name 0 (String.length name - 5)
    else name
  in
  let rec split acc s =
    let rec find i =
      if i + 2 <= String.length s && String.sub s i 2 = "__" then Some i
      else if i + 2 <= String.length s then find (i + 1)
      else None
    in
    match find 0 with
    | None -> List.rev (s :: acc)
    | Some i ->
        split
          (String.sub s 0 i :: acc)
          (String.sub s (i + 2) (String.length s - i - 2))
  in
  split [] name

(* ============================================================ *)
(* 5. Precision edges                                           *)
(* ============================================================ *)

(* serde_json string escaping: quote, backslash and the
   short escapes \b \f \n \r \t; other control chars as
   \u00XX lowercase hex; DEL and non-ASCII pass through as
   UTF-8 (no \u escaping of printable text). *)
let json_escape_char c =
  match c with
  | '"' -> Some "\\\""
  | '\\' -> Some "\\\\"
  | '\b' -> Some "\\b"
  | '\012' -> Some "\\f"
  | '\n' -> Some "\\n"
  | '\r' -> Some "\\r"
  | '\t' -> Some "\\t"
  | c when Char.code c < 0x20 ->
      Some (Printf.sprintf "\\u%04x" (Char.code c))
  | _ -> None

let json_escape_string s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match json_escape_char c with
      | Some escaped -> Buffer.add_string buf escaped
      | None -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

(* Float rendering classification (ryu via serde_json):
   finite floats render shortest-round-trip, integral
   floats keep a fractional part in JSON ("1.0"), exponent
   form below 1e-4 / at-or-above 1e16 in ryu's JSON mode,
   NaN/infinities are null in JSON and spelled in Debug.
   The verify pass classifies, it does not reimplement ryu. *)
type float_render_class =
  | Float_integral
  | Float_decimal
  | Float_exponent
  | Float_non_finite

let float_render_class f =
  if Float.is_nan f || Float.is_infinite f then Float_non_finite
  else if f = 0.0 then Float_integral
  else
    let a = abs_float f in
    if a < 1e-4 || a >= 1e16 then Float_exponent
    else if Float.is_integer f then Float_integral
    else Float_decimal

let float_json_render f =
  match float_render_class f with
  | Float_non_finite -> "null"
  | Float_integral -> Printf.sprintf "%.1f" f
  | Float_decimal | Float_exponent -> Json.to_string (Json.Float f)

(* Integer bounds at JSON/tool boundaries: i64/u64 values
   beyond f64's exact-integer range lose precision through
   JS numbers (code-mode) but round-trip exactly through
   serde_json arbitrary precision off -- u64 max is the
   largest exact JSON integer codex emits. *)
let f64_exact_integer_limit = 9007199254740991 (* 2^53 - 1 *)
let json_u64_max = "18446744073709551615"
let json_i64_min = "-9223372036854775808"

let int_survives_js_number i = abs i <= f64_exact_integer_limit

(* Saturating vs checked arithmetic at caps (registered in
   Codex_precomputed_export_compare; the decision table here is
   what the verify pass checks each surface against). *)
type arithmetic_policy = Saturating | Checked_error | Wrapping

let saturating_add ~cap a b = min cap (a + b)
let checked_add ~cap a b = if a + b > cap then None else Some (a + b)

(* Duration Debug rendering (std): largest unit first,
   sub-second precision trimmed to ns/us/ms as needed. *)
let duration_debug ~secs ~nanos =
  if secs > 0 then
    if nanos = 0 then Printf.sprintf "%ds" secs
    else
      let frac = Printf.sprintf "%09d" nanos in
      let rec trim s =
        if String.ends_with ~suffix:"0" s then
          trim (String.sub s 0 (String.length s - 1))
        else s
      in
      Printf.sprintf "%d.%ss" secs (trim frac)
  else if nanos >= 1_000_000 then
    let ms = nanos / 1_000_000 and rem = nanos mod 1_000_000 in
    if rem = 0 then Printf.sprintf "%dms" ms
    else Printf.sprintf "%d.%03dms" ms (rem / 1000)
  else if nanos >= 1000 then
    let us = nanos / 1000 and rem = nanos mod 1000 in
    if rem = 0 then Printf.sprintf "%dµs" us
    else Printf.sprintf "%d.%03dµs" us rem
  else Printf.sprintf "%dns" nanos

(* Byte-size rendering in tool outputs is raw counts; the
   only humanized sizes are in logs. Percent values in
   context-remaining style outputs clamp to 0..=100. *)
let clamp_percent p = max 0 (min 100 p)

(* Diff classification entry point, reused from the
   registry so the verify pass has one rule. *)
let classify = Goldens.classify_diff
let verify_steps = Goldens.verify_steps
let snap_render = Codec.snap_render
