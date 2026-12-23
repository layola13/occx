(* Cli round-18 semantics facade (2026-12-23, no-network/
   no-debug; hard rule to 2026-12-24 07:36 CST).

   Clears the round-17 registered long tail on the cli
   side as far as transcription reaches:

   1. bin/main root wiring: Codex_cli_round18_root pins
      the exact replacement source text, per-arm effect
      signatures over the round-17 registry, the argv
      smoke set, the integrator verification checklist
      and bin_main_plan_v5.  bin/main itself remains
      integrator-owned and untouched.
   2. Live execution bodies: Codex_cli_round18_live
      transcribes cli/tests (43 files, 288 tests) --
      harness semantics plus the full test inventory the
      differential loop replays.  Nothing executed.
   3. Crate goldens: Codex_cli_round18_goldens carries
      all 27 insta .snap files byte-for-byte with header
      parsing and exact-body verdicts.
   4. Precision corners: Codex_cli_round18_precision
      pins insta assertion semantics over all 69
      assert_snapshot sites (inline/named/unnamed,
      dedent, allow_duplicates, with_settings, explicit
      normalisation, header-drift class).
   5. Differential scan list: Codex_cli_round18_scan
      adds 57 surfaces (112 total); COVERAGE.md carries
      the same table.  Registration only.

   Nothing was run live (hard rule): minimum compile
   sanity only. *)

include Codex_cli_round18_root
include Codex_cli_round18_live
include Codex_cli_round18_goldens
include Codex_cli_round18_precision
include Codex_cli_round18_scan
