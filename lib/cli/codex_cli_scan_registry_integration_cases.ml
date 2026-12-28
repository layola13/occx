(* Cli differential scan registry expansion: integration-
   test bodies + env-display goldens + root wiring plan
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   The artifacts registry registered 278 surfaces.  This
   expansion adds 16: the seven cli/tests body files
   transcribed in codex_cli_integration_test_cases, the
   format_env_display divergence goldens, the bin/main
   root wiring plan steps, and the standing filename-norm
   re-check for this pass.  Registration only -- no
   comparison executed (hard rule; the differential loop
   runs them after 2026-12-24 07:36 CST, in the stage
   order of codex_cli_root_wiring_plan.scan_replay_stages).

   Reuse: in-library Codex_cli_scan_registry entry type,
   Codex_cli_scan_registry_artifacts cumulative list;
   ococ has no oracle registry, nothing carried verbatim
   per lion criterion; no link to ocaml_opencode_lib.
   New-write share: 100%. *)

module S = Codex_cli_scan_registry
module Scan_artifacts = Codex_cli_scan_registry_artifacts

let scan_entries_integration_bodies =
  [
    (* integration-test-bodies (7) *)
    S.entry "itest-debug-models" "integration-test-bodies"
      "cli/tests/debug_models.rs bundled/default JSON"
      "codex_cli_integration_test_cases" S.Exit_and_streams
      "0, stdout JSON with non-empty models array" "none known";
    S.entry "itest-execpolicy-check" "integration-test-bodies"
      "cli/tests/execpolicy.rs check JSON + justification"
      "codex_cli_integration_test_cases" S.Golden_bytes
      "decision forbidden, matchedRules prefixRuleMatch"
      "none known";
    S.entry "itest-debug-clear-memories" "integration-test-bodies"
      "cli/tests/debug_clear_memories.rs state reset"
      "codex_cli_integration_test_cases" S.Exit_and_streams
      "0, stdout contains Cleared memory state; counts 0"
      "state db absent arm stays absent";
    S.entry "itest-exec-mcp-shutdown" "integration-test-bodies"
      "cli/tests/exec_mcp_shutdown.rs 5 mode arms (unix)"
      "codex_cli_integration_test_cases" S.Exit_and_streams
      "exit 0/1 per arm, cleanup token drained/done/empty"
      "unix only; synthetic dummy key fixture";
    S.entry "itest-rollout-trace" "integration-test-bodies"
      "cli/tests/rollout_trace.rs recording acceptance"
      "codex_cli_integration_test_cases" S.Exit_and_streams
      "trace-reduce 0, state.json recording_status pinned"
      "mock responses only, no live network";
    S.entry "itest-statsig-startup" "integration-test-bodies"
      "cli/tests/statsig_startup.rs 11 launch-mode arms"
      "codex_cli_integration_test_cases" S.Exit_and_streams
      "one statsig POST per arm, endpoint by sign-in/mode"
      "skip gate env name only; key value never transcribed";
    S.entry "itest-winget-daemon" "integration-test-bodies"
      "cli/tests/app_server_daemon_windows.rs WinGet layout"
      "codex_cli_integration_test_cases" S.Exit_and_streams
      "daemon start/update/reselect, manifests rewritten"
      "windows only, not executable on linux x64";
    (* env-display-goldens (3) *)
    S.entry "env-display-divergence" "env-display-goldens"
      "utils/cli format_env_display body vs 2 test expectations"
      "codex_cli_env_display_goldens" S.Golden_bytes
      "body: NAME=***** for every var; test: first var \
       <redacted>"
      "upstream body/test divergence, body wins (lion)";
    S.entry "env-display-agreeing" "env-display-goldens"
      "format_env_display empty + sorted pairs"
      "codex_cli_env_display_goldens" S.Golden_bytes
      "\"-\" empty; A=*****, B=***** sorted" "none known";
    S.entry "env-display-precision" "env-display-goldens"
      "format_env_display duplicates/order/empty-name arms"
      "codex_cli_env_display_goldens" S.Golden_bytes
      "vars unsorted, duplicates kept, =***** empty name"
      "derived from body, no upstream test";
    (* root-wiring-plan (4) *)
    S.entry "root-wiring-steps" "root-wiring-plan"
      "bin/main rewiring step order + blockers"
      "codex_cli_root_wiring_plan" S.Golden_bytes
      "11 steps, integrator owns bin/main application"
      "bin/main itself integrator-owned, untouched here";
    S.entry "root-wiring-platform-arms" "root-wiring-plan"
      "windows/macos OS-bound effect arms"
      "codex_cli_root_wiring_plan" S.Golden_bytes
      "8 arms named as plan steps"
      "not executable on linux x64";
    S.entry "root-wiring-replay-stages" "root-wiring-plan"
      "scan/integration/unit replay execution order"
      "codex_cli_root_wiring_plan" S.Golden_bytes
      "5 stages gated on hard-rule lift"
      "registration only, not executed";
    S.entry "root-wiring-exit-status" "root-wiring-plan"
      "cli/src/exit_status.rs unix/windows mapping"
      "codex_cli_root_wiring_plan + codex_cli_root_exit_router"
      S.Exit_and_streams "code, else 128+signal, else 1"
      "windows arm has no signal case";
    (* filename-norm standing re-check (2) *)
    S.entry "filename-norm-new-modules" "filename-norm"
      "occx/lib/cli new filenames this pass"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "integration_test_bodies/env_display_goldens/\
       root_wiring_plan/scan_registry_integration_bodies \
       all semantic"
      "standing item: re-check every round";
    S.entry "filename-norm-inventory-grown" "filename-norm"
      "occx/lib/cli .ml inventory after this pass"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "91 .ml files, zero serial/index residue"
      "standing item: re-check every round";
  ]

let scan_entry_count_integration_bodies =
  List.length scan_entries_integration_bodies

let scan_entries_all =
  Scan_artifacts.scan_entries_all @ scan_entries_integration_bodies

let scan_entry_count_all = List.length scan_entries_all

let scan_categories_integration_bodies =
  List.sort_uniq compare
    (List.map (fun e -> e.S.se_category)
       scan_entries_integration_bodies)

let scan_count_in_category_integration_bodies category =
  List.length
    (List.filter (fun e -> e.S.se_category = category)
       scan_entries_integration_bodies)

let scan_names_unique_all_integration_bodies () =
  let names = List.map (fun e -> e.S.se_name) scan_entries_all in
  List.length (List.sort_uniq compare names) = List.length names

let render_scan_table_integration_bodies () =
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
      scan_entries_integration_bodies
  in
  header ^ String.concat "" rows

let scan_integration_bodies_check () =
  [
    ("16 new scan entries", scan_entry_count_integration_bodies = 16);
    ("294 scan entries total", scan_entry_count_all = 278 + 16);
    ("scan names unique overall",
     scan_names_unique_all_integration_bodies ());
    ("4 new categories",
     List.length scan_categories_integration_bodies = 4);
    ("filename-norm standing item re-registered",
     scan_count_in_category_integration_bodies "filename-norm" = 2);
    ( "every new entry concrete",
      List.for_all
        (fun e -> e.S.se_upstream <> "" && e.S.se_exit <> "")
        scan_entries_integration_bodies );
    ( "table renders header plus rows",
      List.length
        (String.split_on_char '\n'
           (render_scan_table_integration_bodies ()))
      = scan_entry_count_integration_bodies + 3 );
  ]
