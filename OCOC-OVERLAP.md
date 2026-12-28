# ococ overlap scan registry (phase after consistency)

User directive (2026-12-24): after the differential loop scans to
consistency convergence, continue scanning the parts that overlap
ococ, and use ococ's code as much as possible because it is
verified. Order is fixed:

1. Differential loop first: scan against the original codex until
   consistency converges (pass N+1 verifies pass N, asymptotic).
2. Then the ococ-overlap phase: module-by-module comparison of
   occx against ococ `lib/` and `sqrequest/`; where functionality
   overlaps, replace with ococ's verified implementation; after
   each replacement re-run the differential scan acceptance to
   prove no regression.
3. This round only registers candidates. No early replacement.

Replacement rules for the later phase:
- Copy-style reuse stands (no direct `ocaml_opencode_lib` linking
  unless the user re-decides); carry the verified code over.
- Lion's criterion still applies: code carrying opencode
  names/semantics is discarded or rewritten; engine code without
  opencode semantics is carried.
- Every swap keeps the module header noting the ococ source and
  the upstream codex surface it serves; verdicts for the affected
  surfaces must be re-run and stay consistent (or improve).
- New files: <=2000 lines, semantic class/module names only.

## Candidates (registered 2026-12-24, fix round 5)

| Area | occx side | ococ verified side | Notes |
|---|---|---|---|
| Permission engine | occx/lib/codex_permission.ml, tools approval | lib/permission.ml | Allow/Deny/Ask, wildcard, Once/Always/Reject; hybrid popup wording stays codex |
| TUI engine | occx/lib/tui/* | lib/mini*, vendored notty, lib/tui_util.ml | grapheme UAX#29 already carried; renderer/input/dialog engines candidates |
| JSON | protocol Codex_json | lib/json.ml | value model, number text (ryu shape), parsing |
| MCP | tools/appserver rmcp | lib/mcp* | transport, framing, client lifecycle |
| PTY / process | tools exec, sandbox spawn | lib/pty*, platform C stubs (forkpty) | spawn, resize, kill semantics |
| Platform layer | sandbox/config platform | lib/platform*, sqrequest/sq_platform.ml | paths, env, XDG discovery |
| sqrequest transport | provider transport | sqrequest/ (sq_tls, bear_*, sq_dns) | TLS/HTTP/SSE transport; currently subprocess, candidate to carry engine |
| Crypto | config/cli/provider crypto | sqrequest/bear_tls_server.ml, bear_chacha.ml, lib/x25519.ml | SHA/HMAC/AES-GCM/ChaCha20-Poly1305/bignum/curves already partly carried |
| Diff / patch | tools apply_patch | lib/diff*, patch code | apply_patch semantics already codex-shaped; diff rendering overlap |
| Shell analysis | tools/sandbox shell-command | lib/shell* | parsing, quoting, prefix rules |
| Fuzzy / search | tools file-search | lib/fuzzy.ml, lib/fs_search.ml | nucleo-style scoring, fs walk |
| Config watch | config | lib/config_watch.ml, config_discovery.ml | discovery order stays codex; watch mechanics overlap |
| SQLite | protocol/appserver state | ococ sqlite engine usage | incremental persistence patterns |
| WebSocket | appserver/provider ws | lib/websocket* framing | codec/framing overlap |
| Unicode | protocol/tui tables | lib/tui_util.ml and friends | width/grapheme/bidi engines |

Each track appends its own candidates to its COVERAGE.md during
fix rounds; this file is the consolidated registry. The overlap
phase starts only after consistency convergence is declared.
