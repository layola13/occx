(* Cli differential scan registry expansion: adjacent
   artifacts + filename-norm standing item
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   The flattened-group registry registered 264 surfaces.
   This expansion adds 14: the adjacent-crate artifact
   bodies transcribed in codex_cli_adjacent_artifacts
   (exec-server standalone help snapshot, tcp-tunnel /
   execpolicy READMEs, execpolicy example policy,
   tcp-tunnel real-ssh harness), the module-rename
   handoff surfaces, and the standing filename-norm
   scan item -- every future pass re-checks that no
   serial/index/non-semantic filename (roundNN, _rNN,
   partN, vN, longtail, live-star, misc, extra, deep,
   tail) has crept back into occx/lib/cli.  Each entry
   is concrete to command/input/expected surface.
   Registration only -- no comparison executed (hard
   rule; the differential loop runs them after
   2026-12-24 07:36 CST).  Oracle identity and
   version-skew masking follow the scan-registry rules
   in codex_cli_scan_registry.

   Reuse: in-library Codex_cli_scan_registry entry
   type, Codex_cli_scan_registry_flattened cumulative
   list; ococ has no oracle registry, nothing carried
   verbatim per lion criterion; no link to
   ocaml_opencode_lib.  New-write share: 100%. *)

module S = Codex_cli_scan_registry
module Scan_flattened = Codex_cli_scan_registry_flattened

let scan_entries_artifacts =
  [
    (* adjacent-artifacts (6) *)
    S.entry "artifact-standalone-help-snap" "adjacent-artifacts"
      "exec-server-cli standalone --help snapshot body"
      "codex_cli_adjacent_artifacts" S.Golden_bytes
      "137 lines / 4308 bytes, header source+assertion_line+expression"
      "oracle older; mask per scan-registry rules";
    S.entry "artifact-standalone-help-options" "adjacent-artifacts"
      "standalone help long-option inventory in body order"
      "codex_cli_adjacent_artifacts" S.Golden_bytes
      "listen/remote-transport/exit-on-stdin-close documented"
      "none known";
    S.entry "artifact-tcp-tunnel-readme" "adjacent-artifacts"
      "tcp-tunnel/README.md SSH portal transport contract"
      "codex_cli_adjacent_artifacts" S.Golden_bytes
      "26 lines / 2409 bytes verbatim" "none known";
    S.entry "artifact-execpolicy-readme" "adjacent-artifacts"
      "execpolicy/README.md sections and fences"
      "codex_cli_adjacent_artifacts" S.Golden_bytes
      "99 lines / 4651 bytes, 5 headings, starlark/bash/json fences"
      "none known";
    S.entry "artifact-execpolicy-example" "adjacent-artifacts"
      "execpolicy/examples/example.codexpolicy rule inventory"
      "codex_cli_adjacent_artifacts + codex_cli_execpolicy_bodies"
      S.Golden_bytes "8 prefix_rules, forbidden/prompt/allow decisions"
      "example not recommended for actual use (upstream header)";
    S.entry "artifact-real-ssh-harness" "adjacent-artifacts"
      "tcp-tunnel/tests/real-ssh.sh env gate + test invocation"
      "codex_cli_adjacent_artifacts" S.Golden_bytes
      "PORTALS_TEST_* names, real_ssh_delivery_over_http3 ignored test"
      "opt-in linux harness, not executed (hard rule)";
    (* module-rename (4) *)
    S.entry "rename-mapping-complete" "module-rename"
      "old -> new module table for serial/non-semantic filenames"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "58 renames, targets unique and present in inventory"
      "old names registry data only";
    S.entry "rename-dune-sync" "module-rename"
      "occx/lib/cli/dune module list after rename"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "every renamed target listed, no old module listed"
      "bin/main integrator-owned";
    S.entry "rename-parse-aliases" "module-rename"
      "codex_cli_parse facade aliases after rename"
      "codex_cli_parse" S.Golden_bytes
      "semantic aliases only, no serial alias" "none known";
    S.entry "rename-coverage-sync" "module-rename"
      "COVERAGE.md module references after rename"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "references point at semantic module names"
      "historical pass headings retained as provenance";
    (* filename-norm standing item (4) *)
    S.entry "filename-norm-inventory" "filename-norm"
      "occx/lib/cli .ml/.mli filename inventory, every pass"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "all filenames semantic, zero serial/index residue"
      "standing item: re-check every round";
    S.entry "filename-norm-serial-shapes" "filename-norm"
      "roundNN/_rNN/partN/vN/precisionNN/liveNN filename shapes"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "predicate rejects every serial shape"
      "standing item: re-check every round";
    S.entry "filename-norm-nonsemantic-suffixes" "filename-norm"
      "longtail/tail/deep/misc/extra/live_* filename suffixes"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "predicate rejects every non-semantic suffix"
      "standing item: re-check every round";
    S.entry "filename-norm-upstream-tokens" "filename-norm"
      "upstream-semantic numeric tokens (p521 curve name)"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "semantic numeric tokens accepted, not flagged as index"
      "standing item: re-check every round";
  ]

let scan_entry_count_artifacts = List.length scan_entries_artifacts

let scan_entries_all =
  Scan_flattened.scan_entries_all @ scan_entries_artifacts

let scan_entry_count_all = List.length scan_entries_all

let scan_categories_artifacts =
  List.sort_uniq compare
    (List.map (fun e -> e.S.se_category) scan_entries_artifacts)

let scan_count_in_category_artifacts category =
  List.length
    (List.filter (fun e -> e.S.se_category = category)
       scan_entries_artifacts)

let scan_names_unique_all_artifacts () =
  let names = List.map (fun e -> e.S.se_name) scan_entries_all in
  List.length (List.sort_uniq compare names) = List.length names

let render_scan_table_artifacts () =
  let header =
    "| surface | upstream | occx module | method | \
     exit/streams | known deviation |\n\
     |---|---|---|---|---|---|\n"
  in
  let rows =
    List.map
      (fun e ->
        Printf.sprintf "| %s | %s | %s | %s | %s | %s |\n" e.S.se_name
          e.S.se_upstream e.S.se_occx
          (S.scan_method_name e.S.se_method)
          e.S.se_exit e.S.se_deviation)
      scan_entries_artifacts
  in
  header ^ String.concat "" rows

let scan_artifacts_check () =
  [
    ("14 new scan entries", scan_entry_count_artifacts = 14);
    ("278 scan entries total", scan_entry_count_all = 264 + 14);
    ("scan names unique overall", scan_names_unique_all_artifacts ());
    ("3 new categories", List.length scan_categories_artifacts = 3);
    ( "filename-norm standing item registered",
      scan_count_in_category_artifacts "filename-norm" = 4 );
    ( "every new entry concrete",
      List.for_all
        (fun e -> e.S.se_upstream <> "" && e.S.se_exit <> "")
        scan_entries_artifacts );
    ( "table renders header plus rows",
      List.length
        (String.split_on_char '\n' (render_scan_table_artifacts ()))
      = scan_entry_count_artifacts + 3 );
  ]
