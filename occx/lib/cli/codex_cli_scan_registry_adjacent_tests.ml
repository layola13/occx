(* Cli differential scan registry expansion: adjacent-
   crate test bodies (2026-12-23, no-network/no-debug;
   hard rule to 2026-12-24 07:36 CST).

   The integration-bodies registry registered 294
   surfaces.  This expansion adds 22: the execpolicy
   integration-test bodies, the exec-server standalone/
   reconcile integration tests, the adjacent-crate unit
   tests (websocket-auth, tcp-tunnel, utils/cli,
   execpolicy migration), the exec-server-cli unit
   tests, and the standing filename-norm re-check for
   this pass.  Registration only -- no comparison
   executed (hard rule; verdict not-run, the differential
   loop runs them after 2026-12-24 07:36 CST).

   Reuse: in-library Codex_cli_scan_registry entry type,
   Codex_cli_scan_registry_integration_cases cumulative
   list; ococ has no oracle registry, nothing carried
   verbatim per lion criterion; no link to
   ocaml_opencode_lib.  New-write share: 100%. *)

module S = Codex_cli_scan_registry
module Scan_integration = Codex_cli_scan_registry_integration_cases

let scan_entries_adjacent_tests =
  [
    (* execpolicy-test-bodies (5) *)
    S.entry "execpolicy-basic-evaluations" "execpolicy-test-bodies"
      "execpolicy/tests/basic.rs check evaluations + justifications"
      "codex_cli_execpolicy_test_cases" S.Golden_bytes
      "31 tests, strictest decision, heuristics fallback" "none known";
    S.entry "execpolicy-network-domains" "execpolicy-test-bodies"
      "network_rule compile to allowed/denied domain lists"
      "codex_cli_execpolicy_test_cases" S.Golden_bytes
      "allow/deny lists in source order, prompt excluded"
      "none known";
    S.entry "execpolicy-alias-expansion" "execpolicy-test-bodies"
      "first-token alias expansion vs tail Alts tokens"
      "codex_cli_execpolicy_test_cases" S.Golden_bytes
      "one rule per first alias, no cartesian tail" "none known";
    S.entry "execpolicy-host-resolution" "execpolicy-test-bodies"
      "host_executable declaration + resolution arms"
      "codex_cli_execpolicy_test_cases" S.Golden_bytes
      "allowlist/empty/no-mapping/exact-match outcomes"
      "windows .exe arm not executable on linux x64";
    S.entry "execpolicy-canonical-matching" "execpolicy-test-bodies"
      "canonical_matching examples + managed amendment rows"
      "codex_cli_execpolicy_test_cases" S.Golden_bytes
      "case-fold examples, amendment acceptance table"
      "none known";
    (* exec-server-standalone-tests (4) *)
    S.entry "exec-server-registration-bearer"
      "exec-server-standalone-tests"
      "exec-server-cli/tests/standalone.rs registration arms"
      "codex_cli_exec_server_standalone_tests" S.Exit_and_streams
      "plaintext registry rejected; stdin bearer used before/after sign-in"
      "mock registry only, no live network";
    S.entry "exec-server-stdio-helpers" "exec-server-standalone-tests"
      "standalone initialize/environment/reconcile/fs/process frames"
      "codex_cli_exec_server_standalone_tests" S.Exit_and_streams
      "version line, -32601 reconcile, exit 7 unsandboxed / 0 sandboxed"
      "sandbox arm needs system bubblewrap";
    S.entry "exec-server-plugin-reconcile" "exec-server-standalone-tests"
      "exec-server-cli/tests/plugin_reconcile.rs capability + login"
      "codex_cli_exec_server_standalone_tests" S.Exit_and_streams
      "capability by plugins flag, inventory auth headers"
      "mock service only, no live network";
    S.entry "exec-server-account-switch" "exec-server-standalone-tests"
      "token rotation accepted, account switch rejected"
      "codex_cli_exec_server_standalone_tests" S.Exit_and_streams
      "Disconnected or Server wording, one service request"
      "none known";
    (* adjacent-unit-test-bodies (5) *)
    S.entry "websocket-auth-unit-cases" "adjacent-unit-test-bodies"
      "websocket-auth/src/auth_tests.rs args + JWT arms"
      "codex_cli_adjacent_unit_test_cases" S.Golden_bytes
      "14 tests, guard substrings, 401 outcomes"
      "synthetic fixture tokens only";
    S.entry "tcp-tunnel-ssh-unit-cases" "adjacent-unit-test-bodies"
      "tcp-tunnel/src/ssh_tests.rs routing + credential isolation"
      "codex_cli_adjacent_unit_test_cases" S.Golden_bytes
      "CONNECT authority/headers, validation before credentials"
      "none known";
    S.entry "tcp-tunnel-peer-cases" "adjacent-unit-test-bodies"
      "tcp-tunnel transport/http2/websocket peer cases"
      "codex_cli_adjacent_unit_test_cases" S.Exit_and_streams
      "QUIC preference, H2 fallback, WS fallback, rejection terminal"
      "real-ssh case ignored upstream, env-gated";
    S.entry "utils-cli-unit-cases" "adjacent-unit-test-bodies"
      "utils/cli shared-options + override-usage tests"
      "codex_cli_adjacent_unit_test_cases" S.Golden_bytes
      "worktree merge, masked keys, migration hints verbatim"
      "none known";
    S.entry "execpolicy-migration-unit-case" "adjacent-unit-test-bodies"
      "execpolicy sandbox_migration_tests.rs banned allow rules"
      "codex_cli_adjacent_unit_test_cases" S.Golden_bytes
      "case-insensitive strip once, marker v1, rerun no-op"
      "none known";
    (* exec-server-unit-test-bodies (6) *)
    S.entry "exec-server-config-unit-cases" "exec-server-unit-test-bodies"
      "exec-server-cli config_tests.rs reconcile + host rules"
      "codex_cli_exec_server_unit_test_cases" S.Golden_bytes
      "project layer ignored, assertion modes, api-key hosts"
      "none known";
    S.entry "exec-server-args-unit-cases" "exec-server-unit-test-bodies"
      "exec-server-cli exec_server_args_tests.rs parse/validate rows"
      "codex_cli_exec_server_unit_test_cases" S.Exit_and_streams
      "clap ErrorKind table, validation wording verbatim"
      "standalone help snapshot in adjacent artifacts";
    S.entry "exec-server-credential-unit-cases"
      "exec-server-unit-test-bodies"
      "exec-server-cli credential pipe lifecycle + latch rows"
      "codex_cli_exec_server_unit_test_cases" S.Golden_bytes
      "rotation, malformed latch, EOF, expiry, schema rejects"
      "synthetic fixture tokens only";
    S.entry "exec-server-auth-rotation-cases"
      "exec-server-unit-test-bodies"
      "exec-server-cli auth disk rotation + identity guards"
      "codex_cli_exec_server_unit_test_cases" S.Golden_bytes
      "account/user/plan/agent-identity rejection arms"
      "synthetic fixture tokens only";
    S.entry "exec-server-auth-concurrency-cases"
      "exec-server-unit-test-bodies"
      "concurrent rotation + cancelled-caller refresh arms"
      "codex_cli_exec_server_unit_test_cases" S.Exit_and_streams
      "self-exec modes, mock whoami/refresh, stored outcomes"
      "mock endpoints only, no live network";
    S.entry "exec-server-sigv4-unit-cases" "exec-server-unit-test-bodies"
      "SigV4 signing preservation + error arms, telemetry shutdown"
      "codex_cli_exec_server_unit_test_cases" S.Golden_bytes
      "payload/metadata preserved, scope shape, parent disconnect"
      "synthetic fixture keys only";
    (* filename-norm (2, standing) *)
    S.entry "filename-norm-adjacent-test-modules" "filename-norm"
      "occx/lib/cli new filenames this pass"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "execpolicy_test_cases/exec_server_standalone_tests/\
       adjacent_unit_test_cases/exec_server_unit_test_cases/\
       scan_registry_adjacent_tests all semantic"
      "standing item: re-check every round";
    S.entry "filename-norm-inventory-adjacent-tests" "filename-norm"
      "occx/lib/cli .ml inventory after this pass"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "81 .ml files, zero serial/index residue"
      "standing item: re-check every round";
  ]

let scan_entry_count_adjacent_tests =
  List.length scan_entries_adjacent_tests

let scan_entries_all =
  Scan_integration.scan_entries_all @ scan_entries_adjacent_tests

let scan_entry_count_all = List.length scan_entries_all

let scan_categories_adjacent_tests =
  List.sort_uniq compare
    (List.map (fun e -> e.S.se_category) scan_entries_adjacent_tests)

let scan_count_in_category_adjacent_tests category =
  List.length
    (List.filter (fun e -> e.S.se_category = category)
       scan_entries_adjacent_tests)

let scan_names_unique_all_adjacent_tests () =
  let names = List.map (fun e -> e.S.se_name) scan_entries_all in
  List.length (List.sort_uniq compare names) = List.length names

let render_scan_table_adjacent_tests () =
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
      scan_entries_adjacent_tests
  in
  header ^ String.concat "" rows

let scan_adjacent_tests_check () =
  [
    ("22 new scan entries", scan_entry_count_adjacent_tests = 22);
    ("316 scan entries total", scan_entry_count_all = 294 + 22);
    ("scan names unique overall", scan_names_unique_all_adjacent_tests ());
    ( "5 new categories",
      List.length scan_categories_adjacent_tests = 5 );
    ( "filename-norm standing item re-registered",
      scan_count_in_category_adjacent_tests "filename-norm" = 2 );
    ( "every new entry concrete",
      List.for_all
        (fun e -> e.S.se_upstream <> "" && e.S.se_exit <> "")
        scan_entries_adjacent_tests );
    ( "table renders header plus rows",
      List.length
        (String.split_on_char '\n' (render_scan_table_adjacent_tests ()))
      = scan_entry_count_adjacent_tests + 3 );
  ]
