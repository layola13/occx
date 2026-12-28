(* Crate goldens executable body, round 16 (tools
   side): the byte-verify machinery registered after
   rounds 11-15, made executable over injected file
   contents. Measured inventory at upstream 52baeae,
   .snap frontmatter parse/render round-trip, filename
   grammar, insta assertion decision table, pending
   .snap.new handling, and body comparison with the
   normalizations the verify pass may apply. No golden
   is executed against a live binary here (hard rule to
   2026-12-24 07:36 CST); this is the comparator the
   post-rule pass drives.

   Upstream: insta 1.46.3 snapshot format as present in
   tree (1,991 .snap files measured), core guardian/
   session Settings usage. ococ reuse (copy-style):
   Codex_crate_goldens registry, Codex_insta_goldens_settings_body settings/env modes, Codex_deflate_rsa_codec_body snap render/compare, Codex_precomputed_export_compare
   canonical JSON, Codex_ryu_float_rendering_body float
   rendering, reused unchanged. *)

module Goldens = Codex_crate_goldens
module Precision = Codex_insta_goldens_settings_body
module Codec = Codex_deflate_rsa_codec_body
module Compare = Codex_precomputed_export_compare
module Ryu = Codex_ryu_float_rendering_body
module Json = Codex_json

(* ============================================================ *)
(* 1. Measured inventory at 52baeae                             *)
(* ============================================================ *)

(* Per top-level crate directory, counted from the tree:
   tui dominates; tools-adjacent core sets are suite,
   world_state, unified_exec, guardian, session. *)
let measured_by_crate =
  [ ("tui", 1670);
    ("core", 264);
    ("cli", 27);
    ("ext", 14);
    ("mermaid", 9);
    ("app-server", 5);
    ("codex-mcp", 1);
    ("exec-server-cli", 1) ]

let measured_total =
  List.fold_left (fun acc (_, n) -> acc + n) 0 measured_by_crate

let measured_core_by_dir =
  [ ("core/tests/suite/snapshots", 241);
    ("core/src/context/world_state/snapshots", 15);
    ("core/src/unified_exec/snapshots", 4);
    ("core/src/guardian/snapshots", 3);
    ("core/src/session/snapshots", 1) ]

let measured_core_total =
  List.fold_left (fun acc (_, n) -> acc + n) 0 measured_core_by_dir

(* Frontmatter census over all 1,991 files: source is
   universal, expression present in all but one (a tui
   history_cell snapshot rendered without an expression
   header), assertion_line in 256. No other keys occur;
   there is no insta.yaml in tree. *)
let frontmatter_census =
  [ ("source", 1991); ("expression", 1990); ("assertion_line", 256) ]

let missing_expression_snapshot =
  "tui/src/history_cell/snapshots/\
   codex_tui__history_cell__tests__\
   delegated_message_list_spacing_in_scrollback_and_transcript.snap"

(* Tools-adjacent snapshot names verbatim (unified_exec
   stdin-approval reasons + guardian layouts): the
   smallest complete byte-verify set for this line. *)
let unified_exec_snapshots =
  [ "codex_core__unified_exec__stdin_approval__tests__internal_grant";
    "codex_core__unified_exec__stdin_approval__tests__network_mode";
    "codex_core__unified_exec__stdin_approval__tests__proxy_bypass";
    "codex_core__unified_exec__stdin_approval__tests__\
     reduced_permissions" ]

let guardian_snapshots =
  [ "codex_core__guardian__tests__\
     guardian_followup_review_request_layout";
    "codex_core__guardian__tests__guardian_review_request_layout";
    "codex_core__guardian__tests__\
     network_access_guardian_prompt_layout" ]

(* ============================================================ *)
(* 2. .snap frontmatter parse/render                            *)
(* ============================================================ *)

type snap_file = {
  source : string;
  expression : string option;
  assertion_line : int option;
  body : string;
}

type snap_parse_error =
  | Snap_missing_opening_fence
  | Snap_missing_closing_fence
  | Snap_missing_source
  | Snap_unknown_key of string
  | Snap_bad_assertion_line of string

let snap_parse_error_display = function
  | Snap_missing_opening_fence -> "snapshot missing opening --- fence"
  | Snap_missing_closing_fence -> "snapshot missing closing --- fence"
  | Snap_missing_source -> "snapshot header missing source"
  | Snap_unknown_key key -> "snapshot header unknown key: " ^ key
  | Snap_bad_assertion_line text ->
      "snapshot header bad assertion_line: " ^ text

(* Header grammar: "---\n", key: value lines, "---\n",
   then the body verbatim. Values may contain ": "
   (expressions do); split at the first colon. *)
let parse_snap_file text =
  let lines = String.split_on_char '\n' text in
  match lines with
  | "---" :: rest -> (
      let rec take_header acc = function
        | [] -> Error Snap_missing_closing_fence
        | "---" :: body_lines ->
            Ok (List.rev acc, String.concat "\n" body_lines)
        | line :: more -> take_header (line :: acc) more
      in
      match take_header [] rest with
      | Error _ as e -> e
      | Ok (header_lines, body) ->
          let rec fields source expression assertion_line = function
            | [] -> (
                match source with
                | None -> Error Snap_missing_source
                | Some source ->
                    Ok { source; expression; assertion_line; body })
            | line :: more -> (
                match String.index_opt line ':' with
                | None -> Error (Snap_unknown_key line)
                | Some colon ->
                    let key = String.sub line 0 colon in
                    let value =
                      String.sub line (colon + 1)
                        (String.length line - colon - 1)
                      |> String.trim
                    in
                    match key with
                    | "source" ->
                        fields (Some value) expression assertion_line
                          more
                    | "expression" ->
                        fields source (Some value) assertion_line more
                    | "assertion_line" -> (
                        match int_of_string_opt value with
                        | Some n ->
                            fields source expression (Some n) more
                        | None -> Error (Snap_bad_assertion_line value))
                    | other -> Error (Snap_unknown_key other))
          in
          fields None None None header_lines)
  | _ -> Error Snap_missing_opening_fence

(* Render is the exact inverse for files insta writes:
   source, expression when present, assertion_line when
   present, body unchanged (including its trailing
   newline shape). *)
let render_snap_file snap =
  let buf = Buffer.create (String.length snap.body + 128) in
  Buffer.add_string buf "---\n";
  Buffer.add_string buf ("source: " ^ snap.source ^ "\n");
  (match snap.expression with
  | Some expression ->
      Buffer.add_string buf ("expression: " ^ expression ^ "\n")
  | None -> ());
  (match snap.assertion_line with
  | Some line ->
      Buffer.add_string buf
        (Printf.sprintf "assertion_line: %d\n" line)
  | None -> ());
  Buffer.add_string buf "---\n";
  Buffer.add_string buf snap.body;
  Buffer.contents buf

let snap_round_trip_ok text =
  match parse_snap_file text with
  | Ok snap -> render_snap_file snap = text
  | Error _ -> false

(* ============================================================ *)
(* 3. Filename grammar                                          *)
(* ============================================================ *)

(* Snapshot filenames: <crate>__<module path segments
   joined by __>__<test name>[__<suffix>].snap, with an
   optional @<variant> before the extension in insta's
   general grammar (unused in this tree). Pending files
   append .snap.new. *)
type snap_filename = {
  segments : string list;
  variant : string option;
  pending : bool;
}

let parse_snap_filename name =
  let pending = String.ends_with ~suffix:".snap.new" name in
  let base =
    if pending then
      String.sub name 0 (String.length name - String.length ".new")
    else name
  in
  if not (String.ends_with ~suffix:".snap" base) then None
  else
    let stem =
      String.sub base 0 (String.length base - String.length ".snap")
    in
    let stem, variant =
      match String.index_opt stem '@' with
      | Some at ->
          ( String.sub stem 0 at,
            Some
              (String.sub stem (at + 1)
                 (String.length stem - at - 1)) )
      | None -> (stem, None)
    in
    let rec split acc text =
      let len = String.length text in
      let rec find i =
        if i + 1 >= len then None
        else if text.[i] = '_' && text.[i + 1] = '_' then Some i
        else find (i + 1)
      in
      match find 0 with
      | None -> List.rev (text :: acc)
      | Some i ->
          split
            (String.sub text 0 i :: acc)
            (String.sub text (i + 2) (len - i - 2))
    in
    Some { segments = split [] stem; variant; pending }

let render_snap_filename parsed =
  String.concat "__" parsed.segments
  ^ (match parsed.variant with
    | Some variant -> "@" ^ variant
    | None -> "")
  ^ ".snap"
  ^ if parsed.pending then ".new" else ""

(* Name derivation with codex Settings: prepend_module
   off and explicit names, so the filename is exactly
   the explicit name; with prepending on, the module
   path (crate::a::b) becomes crate__a__b__ prefix. *)
let snapshot_filename ~prepend_module ~module_path ~name ~suffix =
  let base =
    if prepend_module then
      String.concat "__"
        (String.split_on_char ':' module_path
        |> List.filter (fun s -> s <> ""))
      ^ "__" ^ name
    else name
  in
  base
  ^ (match suffix with
    | Some suffix -> "__" ^ suffix
    | None -> "")
  ^ ".snap"

(* ============================================================ *)
(* 4. Assertion decision table                                  *)
(* ============================================================ *)

(* INSTA_UPDATE modes and effective-mode resolution are
   transcribed in round 15; the decision over one
   assertion: identical bodies always pass; differing
   bodies pass only in force-pass, write pending in
   auto/no modes per environment, and rewrite the
   snapshot in always mode. New snapshots (no existing
   file) follow the same table with identical=false. *)
(* Reused unchanged from round 15. *)
let assertion_decision = Precision.assertion_decision

(* Pending accept moves .snap.new over .snap; reject
   deletes it; a pending file whose body now matches
   the snapshot is stale and accept is a no-op rewrite. *)
type pending_action = Pending_accept | Pending_reject | Pending_keep

let pending_decision ~action ~pending_matches_existing =
  match action with
  | Pending_accept ->
      if pending_matches_existing then `Accept_noop else `Accept_move
  | Pending_reject -> `Reject_delete
  | Pending_keep -> `Keep

(* ============================================================ *)
(* 5. Body comparison + normalizations                          *)
(* ============================================================ *)

type body_compare =
  | Body_identical
  | Body_differs of { first_diff_line : int }
  | Body_missing_snapshot
  | Body_stale_snapshot

(* First differing line is 1-based over body lines;
   a trailing-newline-only difference counts as a diff
   on the final line (insta compares exact strings). *)
let compare_bodies ~expected ~actual =
  if expected = actual then Body_identical
  else
    let expected_lines = String.split_on_char '\n' expected in
    let actual_lines = String.split_on_char '\n' actual in
    let rec find line = function
      | [], [] -> line
      | [], _ :: _ | _ :: _, [] -> line
      | e :: es, a :: rest ->
          if e = a then find (line + 1) (es, rest) else line
    in
    Body_differs
      { first_diff_line = find 1 (expected_lines, actual_lines) }

(* Volatile normalizations the verify pass may apply,
   each named so a pass under normalization is reported
   as such, never as byte-identical: CRLF folding,
   trailing-whitespace trim (CR kept, per precomputed
   compare), absolute-path redaction to the workspace
   root placeholder. *)
type normalization =
  | Normalize_crlf
  | Normalize_trailing_whitespace
  | Normalize_workspace_path of string

let apply_normalization normalization text =
  match normalization with
  | Normalize_crlf ->
      let buf = Buffer.create (String.length text) in
      let rec go i =
        if i < String.length text then begin
          if
            text.[i] = '\r' && i + 1 < String.length text
            && text.[i + 1] = '\n'
          then begin
            Buffer.add_char buf '\n';
            go (i + 2)
          end
          else begin
            Buffer.add_char buf text.[i];
            go (i + 1)
          end
        end
      in
      go 0;
      Buffer.contents buf
  | Normalize_trailing_whitespace ->
      String.split_on_char '\n' text
      |> List.map (fun line ->
             let rec trim n =
               if
                 n > 0
                 && (line.[n - 1] = ' ' || line.[n - 1] = '\t')
               then trim (n - 1)
               else n
             in
             String.sub line 0 (trim (String.length line)))
      |> String.concat "\n"
  | Normalize_workspace_path root ->
      let needle = root in
      let buf = Buffer.create (String.length text) in
      let rec go i =
        if i >= String.length text then ()
        else if
          i + String.length needle <= String.length text
          && String.sub text i (String.length needle) = needle
        then begin
          Buffer.add_string buf "[WORKSPACE]";
          go (i + String.length needle)
        end
        else begin
          Buffer.add_char buf text.[i];
          go (i + 1)
        end
      in
      go 0;
      Buffer.contents buf

let compare_with_normalizations ~normalizations ~expected ~actual =
  let expected =
    List.fold_left
      (fun text n -> apply_normalization n text)
      expected normalizations
  in
  let actual =
    List.fold_left
      (fun text n -> apply_normalization n text)
      actual normalizations
  in
  compare_bodies ~expected ~actual

(* JSON assertion bodies compare canonically (key sort,
   float rendering through ryu) when the snapshot is a
   JSON assertion; text assertions compare exact. *)
type assertion_kind = Assert_text | Assert_json | Assert_debug

let compare_assertion ~kind ~expected ~actual =
  match kind with
  | Assert_text | Assert_debug -> compare_bodies ~expected ~actual
  | Assert_json ->
      if (match (Json.of_string expected, Json.of_string actual) with
       | Ok e, Ok a -> Compare.json_equal e a
       | _ -> false) then
        Body_identical
      else compare_bodies ~expected ~actual

(* ============================================================ *)
(* 6. Verify-pass registry                                      *)
(* ============================================================ *)

(* Ordered verify sets for this line, smallest first:
   unified_exec + guardian (tools-adjacent), then core
   suite categories, then the full tree. Each set names
   its oracle: upstream .snap at 52baeae. *)
type verify_set = {
  name : string;
  count : int;
  oracle : string;
}

let verify_sets =
  [ { name = "unified_exec+guardian"; count = 7;
      oracle = "core/src/{unified_exec,guardian}/snapshots" };
    { name = "core"; count = measured_core_total;
      oracle = "core/**/snapshots" };
    { name = "all"; count = measured_total;
      oracle = "codex-rs/**/snapshots at 52baeae" } ]

let inventory_reconciles =
  measured_total = 1991 && measured_core_total = 264
  && Goldens.measured_total_snapshots = measured_total

let float_rendering_oracle = Ryu.serde_json_f64

let _ = Codec.snap_render
let _ = Precision.codex_settings
