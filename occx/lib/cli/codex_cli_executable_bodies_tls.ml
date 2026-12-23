(* Cli round-16 semantics facade (2026-12-23, no-network/
   no-debug; hard rule to 2026-12-24 07:36 CST).

   Clears the round-15 registered long tail on the cli side:

   1. bin/main root wiring: Codex_cli_root_exit_router is the
      executable form of bin_main_plan_body_specs -- handle_app_exit
      and run_update_action bodies, update-command decisions,
      finish_tui routing, driver-trace validation and the
      spec-checked arm router.  bin/main itself remains
      integrator-owned and untouched.
   2. Live execution bodies: Codex_cli_process_terminal_bodies is the
      cli-owned bodies themselves (spawn status/capture with
      timeout escalation, atomic 0600 write, mkdir -p,
      tempdir, try-lock, absolute-PATH resolution, confirm,
      read_stdin_secret, terminal gates, prompt
      normalisation), returning exit outcomes as values.
   3. Crate goldens: Codex_cli_deflate_optimal_parse pins the
      exact bit-cost model, optimal-parse bound, level
      strategy dispatch and framing; compressed-block byte
      identity with a live crate remains unclaimed pending
      crate-captured vectors.
   4. Precision corners: Codex_cli_tls_post_handshake pins
      the TLS extension registry/GREASE, HelloRetryRequest,
      downgrade sentinels, middlebox CCS, session tickets,
      PSK binder, KeyUpdate ratchet, EncryptedExtensions /
      CertificateRequest parse and alert precision.

   Nothing was run live (12h hard rule): minimum compile
   sanity only. *)

include Codex_cli_process_terminal_bodies
include Codex_cli_root_exit_router
include Codex_cli_deflate_optimal_parse
include Codex_cli_tls_post_handshake
