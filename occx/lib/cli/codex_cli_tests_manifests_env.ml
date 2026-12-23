(* Cli round-19 semantics facade (2026-12-23, no-network/
   no-debug; hard rule to 2026-12-24 07:36 CST).

   Clears the remaining registered long tail inside the
   cli partition's own directories:

   1. Exec integration tests: Codex_cli_exec_integration_tests
      transcribes exec/tests (24 files, 8,697 lines, 136
      tests + fixture) -- harness semantics, suite module
      order/gates, per-file surface, full (file, name,
      kind) inventory.  Nothing executed.
   2. Build manifests: Codex_cli_crate_manifests
      transcribes cli/exec/arg0 Cargo.toml (packages,
      targets, 169 dependency entries with feature
      lists), the three BUILD.bazel files, cli/build.rs
      and cli/e2e_benches/codex_help.rs.
   3. Env surface: Codex_cli_env_surface pins the whole
      cli/exec/arg0 env inventory (76 names, 442 sites,
      per-scope counts), const-only names, family and
      credential-shape classification, and the arg0
      dotenv filter decision 1:1.  Names only, no values.
   4. Src unit tests: Codex_cli_src_unit_tests
      inventories all 447 #[test]/#[tokio::test] cases in
      cli/src + exec/src + arg0/src (49 files).
   5. Differential scan list: Codex_cli_scan_registry_nested_help
      adds 64 surfaces (176 total in this partition);
      COVERAGE.md carries the same table.  Registration
      only, no comparison executed (hard rule).

   Remaining after this round is integrator/other-track
   work only: bin/main rewiring, non-cli arm bodies,
   scan/integration replay execution after the hard
   rule, miniz crate-schedule byte identity, Windows/
   macOS OS-bound effects.  Nothing was run live. *)

include Codex_cli_exec_integration_tests
include Codex_cli_crate_manifests
include Codex_cli_env_surface
include Codex_cli_src_unit_tests
include Codex_cli_scan_registry_nested_help
