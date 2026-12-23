(* Cli round-17 semantics facade (2026-12-23, no-network/
   no-debug; hard rule to 2026-12-24 07:36 CST).

   Clears the round-16 registered long tail on the cli side
   and registers the differential scan list:

   1. bin/main root wiring: Codex_cli_round17_root is the
      integrator handoff contract -- arm registry validation
      over all 29 subcommands, root invocation
      classification, final exit mapping, child-spawn env
      contract, bin_main_plan_v4.  bin/main itself remains
      integrator-owned and untouched.
   2. Crate goldens: Codex_cli_round17_goldens pins the
      capture-verdict classifier, version-skew masking rules
      and format-determined byte goldens (zlib/gzip headers,
      sync-flush marker, stored-block splitting, CRC/Adler
      check values, base64 vectors); compressed-block crate
      identity stays registered unclaimed.
   3. Precision corners: Codex_cli_round17_precision pins
      clap colour/width decisions, the suggestion rule, the
      error template table and token classification.
   4. Differential scan list: Codex_cli_round17_scan is the
      registry (55 surfaces); COVERAGE.md carries the same
      table.  Registration only -- no comparison is run
      this round (hard rule).

   Nothing was run live: minimum compile sanity only. *)

include Codex_cli_round17_root
include Codex_cli_round17_goldens
include Codex_cli_round17_precision
include Codex_cli_round17_scan
