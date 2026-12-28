(* Cli round-15 semantics facade (2026-12-23, no-network/
   no-debug; hard rule to 2026-12-24 07:36 CST).

   Clears the round-14 registered long tail on the cli side:

   1. ECDSA P-521 chain/CertificateVerify: Codex_cli_ecdsa_p521
      adds secp521r1 to the round-14 Jacobian machinery, SPKI
      v3, chain links v3 and CertificateVerify scheme 0x0603;
      P-521 stays verify-only (no key_share group), matching
      the rustls default provider asymmetry.
   2. miniz goldens/schedule: Codex_cli_miniz_schedule_goldens pins the
      flate2->miniz constant tables, zlib/gzip header
      derivation, stored-block chunking, a token-granularity
      code-buffer schedule model and format-determined byte
      goldens; compressed-block byte identity remains
      unclaimed pending crate-captured vectors.
   3. Windows/macOS arms: Codex_cli_platform_arms pins the
      cfg arm inventory, app/desktop/doctor/sandbox arm plans
      and executable pure semantics (WSL path mapping, display
      path, thread URL) for arms not executable on Linux x64.
   4. bin/main root wiring: Codex_cli_root_body_plan deepens the
      driver/effect-body plan -- per-arm body specifications
      for all 22 integrator arms, exit mapping, router plan
      and gap checklist.  bin/main itself remains
      integrator-owned and untouched.

   Nothing was run live (12h hard rule): minimum compile
   sanity only. *)

include Codex_cli_ecdsa_p521
include Codex_cli_miniz_schedule_goldens
include Codex_cli_platform_arms
include Codex_cli_root_body_plan
