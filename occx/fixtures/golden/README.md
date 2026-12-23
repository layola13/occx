# Golden fixtures (frozen 2026-12-23, P0)

Provenance and口径 — read before trusting these as 1:1 evidence:

- `cli-commands.txt` — machine-extracted by
  `../../conformance/extract_cli_commands.py` from upstream
  `codex-rs/cli/src/main.rs` (Subcommand enum) at baseline
  `52baeae` (shallow clone HEAD, 2026-12-23). 28 rows:
  24 visible + 4 hidden, Linux view (macOS/Windows-only `app`
  cfg-gated out upstream). This is source-derived, NOT captured
  from an upstream binary.
- `help.txt`, `version.txt` — occx output frozen as regression
  goldens. `help.txt` was regenerated 2026-12-23 (vertical slice
  step 1) when bin/main was wired to the clap-behaviour parse layer:
  it is now rendered from the spec tables transcribed from upstream
  derive definitions at baseline `52baeae`, superseding the earlier
  skeleton help. Still NOT byte-diffed against a real upstream
  binary (OCCX-001, no binary on this machine); clap wrapping and
  styling may differ. Do not cite as upstream-verbatim.

Next freeze step (P1): obtain/build upstream binary at a known
release, capture `--help`, every subcommand `--help`,
`--version`, exec JSONL and rollout samples under a temp
CODEX_HOME, and replace/augment these with binary captures.
- `sse/responses-hi.sse` — local mock Responses stream (golden
  class c, CONTRACT.md section 7), frozen 2026-12-23 vertical
  slice step 2. Event names/shapes transcribed from upstream
  codex-api sse/responses.rs at 52baeae; payload values are
  synthetic (resp_mock_1, "Hello from mock"). Replayed by
  `../../conformance/mock_responses.py`; proves occx transport +
  SSE machine + exec JSONL wiring, NOT real-backend inference.
