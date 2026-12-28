(* Precision byte-verify: crate goldens registry (tools
   side, round 11). Registration semantics only -- no
   golden is run, fetched or compared here (hard rule);
   this module records where upstream goldens live, what
   bytes they pin, how they are normalized, and how a
   post-hard-rule byte-verify pass classifies diffs, so
   the verification round is mechanical.

   Measured at upstream 52baeae in ~/workspace/codex
   (find codex-rs -name '*.snap'): 1,991 insta snapshots
   total; tui 1,670, core 264, cli 27, ext 14, mermaid 9,
   app-server 5, exec-server-cli 1, codex-mcp 1
   (sums to 1,991). Tools-relevant: core/tests/suite/
   snapshots 241, core/src/context/world_state/snapshots
   15, core/src/unified_exec/snapshots 4, core/src/
   guardian/snapshots 3, core/src/tools 0 (tool unit tests
   assert inline, not via insta). Suite snapshot filename
   hits: tool 50, plugin 23, mcp 22, guardian 26, exec 16,
   request_ 12, code_mode 11, multi_agent 3, shell 1,
   unified 1, apply_patch 0 (categories overlap).
   insta = 1.46.3 (workspace Cargo.toml); no insta.yaml /
   .insta.yaml in tree, so defaults apply.

   ococ reuse: none -- ococ goldens pin opencode surfaces.
   CONTRACT.md section 7 diff classification is reused
   as the registry's classification rule. *)

(* ============================================================ *)
(* Insta snapshot format semantics                              *)
(* ============================================================ *)

(* A .snap file is YAML front matter between --- lines
   (source: <path relative to crate root>, expression:
   <the asserted expression, quoted when multiline>),
   then the rendered value verbatim. The filename encodes
   crate__module__test[__name].snap; an explicit snapshot
   name replaces the test-name suffix. *)
type snap_header = {
  source : string;
  expression : string option;
}

let parse_snap_header text =
  let lines = String.split_on_char '\n' text in
  match lines with
  | "---" :: rest -> (
      let rec take acc = function
        | "---" :: body -> Some (List.rev acc, body)
        | line :: tl -> take (line :: acc) tl
        | [] -> None
      in
      match take [] rest with
      | None -> None
      | Some (header, _body) ->
          let field prefix =
            List.find_map
              (fun line ->
                let n = String.length prefix in
                if String.length line >= n
                   && String.sub line 0 n = prefix
                then
                  Some
                    (String.trim
                       (String.sub line n (String.length line - n)))
                else None)
              header
          in
          (match field "source:" with
           | Some source ->
               Some { source; expression = field "expression:" }
           | None -> None))
  | _ -> None

(* Body is everything after the second --- line, byte for
   byte including the trailing newline. *)
let snap_body text =
  let marker = "\n---\n" in
  let n = String.length marker and len = String.length text in
  let rec find i =
    if i + n > len then None
    else if String.sub text i n = marker then
      Some (String.sub text (i + n) (len - i - n))
    else find (i + 1)
  in
  find 0

type snap_kind =
  | Snap_display (* assert_snapshot!: Display verbatim *)
  | Snap_debug (* assert_debug_snapshot!: Debug pretty *)
  | Snap_json (* assert_json_snapshot!: serde_json pretty *)
  | Snap_yaml (* assert_yaml_snapshot! *)

(* Redactions replace volatile fields before rendering;
   tools goldens redact ids/paths/timestamps inside the
   formatted request snapshots rather than via insta
   settings (no insta.yaml in tree). *)
let insta_version = "1.46.3"
let insta_config_present = false

(* ============================================================ *)
(* Measured registry (upstream 52baeae)                         *)
(* ============================================================ *)

type golden_set = {
  crate_name : string;
  directory : string;
  count : int;
  tools_relevant : bool;
  pins : string;
}

let measured_golden_sets =
  [ { crate_name = "codex-core"; directory = "core/tests/suite/snapshots";
      count = 241; tools_relevant = true;
      pins = "labeled request windows: tool exposure, deferred \
              namespaces, mcp output, code-mode timing, plugin \
              install, pending input" };
    { crate_name = "codex-core";
      directory = "core/src/context/world_state/snapshots";
      count = 15; tools_relevant = true;
      pins = "tools/top_level_tools catalog + namespace \
              transitions, description truncation" };
    { crate_name = "codex-core";
      directory = "core/src/unified_exec/snapshots";
      count = 4; tools_relevant = true;
      pins = "stdin approval reason wording (internal grant, \
              network mode, proxy bypass, reduced permissions)" };
    { crate_name = "codex-core";
      directory = "core/src/guardian/snapshots";
      count = 3; tools_relevant = true;
      pins = "guardian review request layout incl. network \
              access prompt" };
    { crate_name = "codex-core"; directory = "core/src/session/snapshots";
      count = 1; tools_relevant = false;
      pins = "fork startup context diff" };
    { crate_name = "codex-tui"; directory = "tui (all snapshots)";
      count = 1670; tools_relevant = false;
      pins = "terminal rendering; tui line owns" };
    { crate_name = "codex-cli"; directory = "cli (all snapshots)";
      count = 27; tools_relevant = false; pins = "cli surfaces" };
    { crate_name = "ext"; directory = "ext (all snapshots)";
      count = 14; tools_relevant = false; pins = "extensions" };
    { crate_name = "codex-mermaid"; directory = "mermaid (all snapshots)";
      count = 9; tools_relevant = false; pins = "mermaid rendering" };
    { crate_name = "codex-app-server";
      directory = "app-server (all snapshots)";
      count = 5; tools_relevant = false; pins = "app-server wire" };
    { crate_name = "codex-exec-server-cli";
      directory = "exec-server-cli (all snapshots)";
      count = 1; tools_relevant = true; pins = "exec-server cli" };
    { crate_name = "codex-mcp"; directory = "codex-mcp (all snapshots)";
      count = 1; tools_relevant = true; pins = "mcp surface" };
 ]

let measured_total_snapshots = 1991

let measured_sum =
  List.fold_left (fun acc set -> acc + set.count) 0 measured_golden_sets

(* core total 264 = 241 + 15 + 4 + 3 + 1, exactly the five
   located sets; all counts are exact directory counts. *)
let core_measured_total = 264

let tools_relevant_snapshot_count =
  List.fold_left
    (fun acc set -> if set.tools_relevant then acc + set.count else acc)
    0 measured_golden_sets

(* Suite filename category hits (overlapping). *)
let suite_category_hits =
  [ ("tool", 50); ("guardian", 26); ("plugin", 23); ("mcp", 22);
    ("exec", 16); ("request_", 12); ("code_mode", 11);
    ("multi_agent", 3); ("shell", 1); ("unified", 1);
    ("apply_patch", 0) ]

(* ============================================================ *)
(* Precision surfaces: what byte-verify must pin                *)
(* ============================================================ *)

type tolerance =
  | Byte_exact (* identical bytes *)
  | Byte_exact_after_normalization of string list
  | Semantic_equal (* parsed value equality, order matters *)
  | Numeric_exact (* f32/f64 bit equality *)

type precision_surface = {
  surface : string;
  occx_module : string;
  oracle : string;
  tolerance : tolerance;
  normalization : string list;
}

let volatile_normalizations =
  [ "uuid/thread ids"; "timestamps"; "absolute temp paths";
    "ports"; "process ids" ]

let precision_surfaces =
  [ { surface = "tool spec JSON (responses api)";
      occx_module = "codex_tool_spec / codex_spec_plan";
      oracle = "suite request snapshots + spec unit tests";
      tolerance = Semantic_equal;
      normalization = [] };
    { surface = "json schema sanitize/prune/compaction";
      occx_module = "codex_json_schema";
      oracle = "tools/src/json_schema tests";
      tolerance = Semantic_equal; normalization = [] };
    { surface = "tool_search BM25 ranking + f32 dot";
      occx_module = "codex_bm25_scoring / codex_tool_search_ranking";
      oracle = "tool_search_index_tests + bm25 crate";
      tolerance = Numeric_exact; normalization = [] };
    { surface = "porter stemmer + stop words";
      occx_module = "codex_tool_search";
      oracle = "tool_search tests";
      tolerance = Byte_exact; normalization = [] };
    { surface = "truncation head/tail + omission marker";
      occx_module = "codex_truncation / codex_exec";
      oracle = "output-truncation tests";
      tolerance = Byte_exact; normalization = [] };
    { surface = "apply_patch diff + delta";
      occx_module = "codex_apply_patch / codex_apply_patch_fuzzy_context";
      oracle = "apply-patch tests (no insta goldens)";
      tolerance = Byte_exact; normalization = [ "temp paths" ] };
    { surface = "exec output header + CapturedStream";
      occx_module = "codex_exec / codex_unified_exec_process_state";
      oracle = "unified_exec tests + stdin_approval snapshots";
      tolerance = Byte_exact_after_normalization volatile_normalizations;
      normalization = volatile_normalizations };
    { surface = "mcp naming budget + sha1 collision hash";
      occx_module = "codex_mcp_tools / codex_mcp_name_approval";
      oracle = "codex-mcp tools tests";
      tolerance = Byte_exact; normalization = [] };
    { surface = "exec-server JSON-RPC frames";
      occx_module = "codex_exec_server_surface / codex_effect_execution_machines";
      oracle = "exec-server-protocol tests";
      tolerance = Semantic_equal; normalization = [ "request ids" ] };
    { surface = "image dimensions + preserve/re-encode decision";
      occx_module = "codex_image_decision / codex_image_pixel_codec";
      oracle = "utils/image image_tests";
      tolerance = Byte_exact; normalization = [] };
    { surface = "image encoded bytes (png/jpeg/webp)";
      occx_module = "codex_effect_execution_machines (host codec)";
      oracle = "image crate =0.25.9 + png =0.18.1 encoders";
      tolerance = Byte_exact;
      normalization = [ "encoder version pin" ] };
    { surface = "sqlite schema + pragma sequence";
      occx_module = "codex_process_socket_host_body / codex_goals_sqlite_pool";
      oracle = "state migrations + sqlite_tests";
      tolerance = Semantic_equal; normalization = [] };
    { surface = "tree-sitter node-types + parse tables";
      occx_module = "codex_tree_sitter_grammar / codex_tree_sitter_lr";
      oracle = "grammar crates node-types.json + parser.c";
      tolerance = Byte_exact; normalization = [] };
    { surface = "code-mode JS surface wording";
      occx_module = "codex_code_mode_v8 / codex_effect_execution_machines";
      oracle = "code-mode-runtime service tests";
      tolerance = Byte_exact; normalization = [] };
    { surface = "deferred tool exposure transitions";
      occx_module = "codex_spec_plan / codex_tool_router_turn_pipeline";
      oracle = "mcp_tool_exposure suite snapshots";
      tolerance =
        Byte_exact_after_normalization volatile_normalizations;
      normalization = volatile_normalizations };
    { surface = "world-state tools catalog rendering";
      occx_module = "codex_spec_plan";
      oracle = "world_state tools/top_level_tools snapshots";
      tolerance = Byte_exact; normalization = [] };
    { surface = "guardian review request layout";
      occx_module = "codex_guardian_elicitation";
      oracle = "guardian snapshots";
      tolerance =
        Byte_exact_after_normalization volatile_normalizations;
      normalization = volatile_normalizations };
    { surface = "plugin bundle receipt + manifest";
      occx_module = "codex_plugin_bundle";
      oracle = "plugin-materialization tests";
      tolerance = Semantic_equal; normalization = [ "temp paths" ] } ]

let precision_surface_count = List.length precision_surfaces

(* ============================================================ *)
(* Byte-verify procedure + diff classification                  *)
(* ============================================================ *)

(* Post-hard-rule pass, per surface: capture occx output
   for the golden's input, normalize both sides with the
   registered normalizations, compare at the registered
   tolerance, classify any diff. Oracle binary is
   codex-cli 0.164.0-alpha.9, predating source 52baeae
   (CONTRACT section 7): never roll the spec back. *)
type diff_class =
  | Diff_none
  | Diff_version_skew (* register xfail/known-diff *)
  | Diff_rendering_fix_now (* version-independent *)
  | Diff_wording_binary_first (* only if release = old binary *)
  | Diff_defect

let classify_diff ~identical ~version_skew_surface
    ~version_independent ~release_is_oracle_binary =
  if identical then Diff_none
  else if version_independent then Diff_rendering_fix_now
  else if version_skew_surface then
    if release_is_oracle_binary then Diff_wording_binary_first
    else Diff_version_skew
  else Diff_defect

type verify_step =
  | Verify_capture_occx
  | Verify_load_golden
  | Verify_normalize_both
  | Verify_compare_tolerance
  | Verify_classify_diff
  | Verify_register_known_diff

let verify_steps =
  [ Verify_capture_occx; Verify_load_golden; Verify_normalize_both;
    Verify_compare_tolerance; Verify_classify_diff;
    Verify_register_known_diff ]

(* A known-diff registration carries binary version,
   source baseline and diff surface (CONTRACT section 7). *)
type known_diff = {
  binary_version : string;
  source_baseline : string;
  diff_surface : string;
  class_ : diff_class;
}

let oracle_binary_version = "codex-cli 0.164.0-alpha.9"
let source_baseline = "52baeae"

let register_known_diff ~diff_surface ~class_ =
  { binary_version = oracle_binary_version;
    source_baseline; diff_surface; class_ }

(* Registry self-checks the integrator can run without
   executing goldens: counts reconcile, every surface has
   an oracle and a module, no duplicate surface names. *)
let registry_counts_reconcile =
  measured_sum <= measured_total_snapshots
  && tools_relevant_snapshot_count > 0

let registry_surfaces_complete =
  List.for_all
    (fun s -> s.oracle <> "" && s.occx_module <> "")
    precision_surfaces

let registry_surface_names_unique =
  let names = List.map (fun s -> s.surface) precision_surfaces in
  List.length names = List.length (List.sort_uniq compare names)
