(* Cli round-20 semantics facade (2026-12-23, no-network/
   no-debug; hard rule to 2026-12-24 07:36 CST).

   Clears the adjacent-crate long tail: the five crates
   whose flag groups flatten into the cli spec were only
   transcribed at the flag surface through round 19.

   1. Inventory: Codex_cli_round20_adjacent pins all
      65 files / 142 tests / 92 dependency entries / env
      names of utils/cli, websocket-auth,
      exec-server-cli, tcp-tunnel, execpolicy.
   2. utils/cli bodies: Codex_cli_round20_utils_cli +
      Codex_cli_round20_legacy_fields (frozen schema,
      295 paths) -- env display, terminal sanitize,
      resume hints, -c entries/legacy_keys/guardian
      positions, override-usage record, conversation
      and server-startup deprecation semantics, shared
      options merge.
   3. execpolicy bodies: Codex_cli_round20_execpolicy --
      standalone check JSON, load plan, error taxonomy,
      amend formatting/locked-append decision, sandbox
      migration stripping, parser globals validation.
   4. Tunnel/auth bodies: Codex_cli_round20_tunnel_auth
      -- websocket-auth settings/policy/authorize,
      tcp-tunnel target/setup/ssh/transport decisions,
      exec-server-cli standalone/remote-auth/credential/
      telemetry semantics.
   5. Root: Codex_cli_round20_root bin_main_plan_v6 +
      standalone entry table (bin/main untouched).
   6. Scan: Codex_cli_round20_scan adds 48 concrete
      surfaces (224 total in this partition);
      registration only, nothing executed.

   Remaining after this round is integrator/other-track
   work only: bin/main rewiring, rules-engine/TUI/
   app-server/provider bodies, live transports,
   scan/integration replay after the hard rule, miniz
   crate-schedule byte identity, Windows/macOS OS-bound
   effects.  Nothing was run live. *)

include Codex_cli_round20_adjacent
include Codex_cli_round20_legacy_fields
include Codex_cli_round20_utils_cli
include Codex_cli_round20_execpolicy
include Codex_cli_round20_tunnel_auth
include Codex_cli_round20_root
include Codex_cli_round20_scan
