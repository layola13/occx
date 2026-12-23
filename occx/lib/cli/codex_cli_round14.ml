(* Cli round-14 semantics facade (2026-12-23, no-network/no-debug).
   Upstream baseline 52baeae.  Clears the round-13 registered
   long tail on the cli side:

   1. bin/main root wiring semantics (cli driver/plan):
      Codex_cli_round14_root executes the cli-owned dispatch_cli
      arms (features list/enable/disable, update/doctor/
      execpolicy/debug/sandbox sequencing, reject-remote gate)
      and pins the integrator wiring manifest + bin/main plan.
      bin/main itself remains integrator-owned.
   2. Live body: Codex_cli_round14_crypto (SHA-384/512, AES-GCM,
      ChaCha20-Poly1305), Codex_cli_round14_ecc (X25519, ECDSA
      P-256/P-384, Ed25519) and Codex_cli_round14_live (TLS 1.3
      record protection for all three rustls suites, key update,
      CertificateVerify, ECDSA/Ed25519/RSA-PSS chain links).
   3. Crate goldens: published NIST/RFC/FIPS vectors checked in
      Codex_cli_round14_live.crypto_goldens (hand-derived, not
      crate-captured; hard rule).
   4. Precision corners: reject-remote display names,
      FeatureToggles validation order, enable/disable asymmetry,
      exec-server strict OR, prepend order, loader-overrides
      profile shape, handle_app_exit / daemon-update order.

   Nothing was run live (12h hard rule to 2026-12-24 07:36 CST):
   minimum compile sanity only. *)

include Codex_cli_round14_crypto
include Codex_cli_round14_ecc
include Codex_cli_round14_live
include Codex_cli_round14_root
