(* Differential-loop scan registry expansion: external
   table byte-verify surfaces from the round-26 owning-
   crate census (tools side).  Registration only: no
   comparison is executed here; every entry verdict is
   not-run.  Extends the oauth/ema registry with the
   residual items classified in
   Codex_external_table_census_body: tree-sitter table
   data, unicode/nucleo/regex tables, miniz byte-identity
   and legacy_fields regeneration.
   ococ reuse (copy-style): Codex_differential_scan_body
   entry type, Codex_differential_scan_diagnostics_policy_body
   detailed_entry, and Codex_differential_scan_oauth_ema_body
   combined count reused unchanged. *)

module Scan = Codex_differential_scan_body
module Scan_diagnostics_policy =
  Codex_differential_scan_diagnostics_policy_body
module Scan_oauth_ema = Codex_differential_scan_oauth_ema_body

let detailed = Scan_diagnostics_policy.detailed
let census_module = "codex_external_table_census_body"

let table_census_scan_entries =
  [
    detailed "tree-sitter bash node-types byte diff"
      "tree-sitter-bash 0.25.1 src/node-types.json" census_module
      Scan.Wire_bytes "table-data-not-vendored"
      "harness: extract crate, run lr node-types differ"
      "bash node-types.json vs codex_tree_sitter_grammar table"
      "kind/field/children/subtypes identical, no extra kinds";
    detailed "tree-sitter powershell node-types byte diff"
      "tree-sitter-powershell 0.26.4 src/node-types.json"
      census_module Scan.Wire_bytes "table-data-not-vendored"
      "harness: extract crate, run lr node-types differ"
      "powershell node-types.json vs grammar table"
      "kind/field/children/subtypes identical";
    detailed "tree-sitter bash LR table extraction"
      "tree-sitter-bash 0.25.1 src/parser.c" census_module
      Scan.Wire_bytes "table-data-not-vendored"
      "harness: parser.c extractor + OCaml emitter round-trip"
      "generated parse/lex/external tables"
      "extracted rows re-emit byte-identical; state/symbol counts match";
    detailed "tree-sitter powershell LR table extraction"
      "tree-sitter-powershell 0.26.4 src/parser.c" census_module
      Scan.Wire_bytes "table-data-not-vendored"
      "harness: parser.c extractor + OCaml emitter round-trip"
      "generated parse/lex tables"
      "extracted rows re-emit byte-identical";
    detailed "tree-sitter consumer kind inventory"
      "shell-command + apply-patch kind/field references"
      census_module Scan.State_compare "none-known"
      "harness: grep kind()/child_by_field_name/query kinds"
      "bash 21 kinds, powershell 21 kinds, 4 field names"
      "every referenced kind known to grammar tables";
    detailed "apply-patch query capture parity"
      "apply-patch/src/invocation.rs APPLY_PATCH_QUERY"
      census_module Scan.State_compare "none-known"
      "harness: query cursor over heredoc fixtures"
      "apply_patch/applypatch, cd && apply_patch, non-matches"
      "captures apply/apply_name/cd_name/cd_path/heredoc/statement identical";
    detailed "unicode property range tables"
      "regex-syntax 0.8.8 generated unicode tables" census_module
      Scan.Wire_bytes "major-block-transcription"
      "harness: dump \\p{..} ranges per property/script/gc"
      "Alphabetic/White_Space/scripts/general categories"
      "range sets identical incl. boundary codepoints";
    detailed "unicode fold and grapheme tables"
      "unicode-segmentation 1.12.0 + CaseFolding" census_module
      Scan.Wire_bytes "widened-table-transcription"
      "harness: fold/decompose/grapheme-break corpus"
      "Hangul, combining, ZWJ/emoji, GB9c sequences"
      "folded strings and cluster boundaries identical";
    detailed "unicode width tables"
      "unicode-width 0.1.14 and 0.2.1" census_module
      Scan.Render_bytes "two-pins"
      "harness: width per codepoint both pins"
      "ambiguous, emoji, control, combining ranges"
      "width identical; pin divergence list explicit";
    detailed "nucleo score constants and DP"
      "nucleo-matcher 0.3.1 Pattern score/indices" census_module
      Scan.Score_order "fzf-v2-shaped-constants"
      "harness: score corpus vs file-search session"
      "boundary/camel/diacritic/consecutive/gap cases"
      "scores, order and matched indices identical";
    detailed "regex-syntax error wordings"
      "regex-syntax 0.8.8 parse errors" census_module
      Scan.Error_wording "wordings-registered"
      "harness: invalid pattern corpus"
      "look-around, backreference, octal, bad bounds/classes/flags"
      "message and span identical per pattern";
    detailed "regex-lite full-value wrap"
      "regex-lite 0.1.8 via config mcp_requirements" census_module
      Scan.State_compare "none-known"
      "harness: \\A(?:expr)\\z matcher corpus"
      "alternation, anchors, empty, unicode classes"
      "match/no-match identical";
    detailed "miniz deflate byte identity"
      "flate2 1.1.8 GzEncoder Compression::default (miniz_oxide 0.8.9)"
      census_module Scan.Wire_bytes "probe-order-internal"
      "harness: compress fixture corpora, byte diff"
      "empty, small, repetitive, random, >32KiB inputs"
      "gzip bytes identical or first-divergence classified";
    detailed "legacy fields regeneration diff"
      "utils/cli/src/legacy_fields.rs fields()" census_module
      Scan.Wire_bytes "none-known"
      "harness: legacy_regen_diff over vendored source"
      "295 entries at 52baeae; re-run per upstream bump"
      "missing/extra/drift all empty; count equal";
    detailed "owning crate census recount"
      "codex-rs owning crates at next upstream bump" census_module
      Scan.State_compare "none-known"
      "harness: recount files/lines/fn names per census method"
      "14 crate rows, production vs test split"
      "deltas mapped to occx homes; no unowned crate";
  ]

let table_census_scan_entry_count =
  List.length table_census_scan_entries

let combined_scan_entry_count =
  Scan_oauth_ema.combined_scan_entry_count
  + table_census_scan_entry_count

let table_census_scan_surfaces_unique =
  let surfaces =
    List.map
      (fun e -> e.Scan_diagnostics_policy.base.Scan.surface)
      table_census_scan_entries
  in
  List.length surfaces = List.length (List.sort_uniq compare surfaces)

let table_census_scan_all_detailed =
  List.for_all
    (fun e ->
      e.Scan_diagnostics_policy.command <> ""
      && e.Scan_diagnostics_policy.input <> ""
      && e.Scan_diagnostics_policy.expected <> "")
    table_census_scan_entries

(* Verdict registry: registration only, nothing executed. *)
let table_census_scan_verdicts =
  List.map
    (fun e -> (e.Scan_diagnostics_policy.base.Scan.surface, "not-run"))
    table_census_scan_entries
