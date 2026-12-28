# Golden fixtures (frozen 2026-12-23, P0)

Provenance and口径 — read before trusting these as 1:1 evidence:

- `cli-commands.txt` — machine-extracted by
  `../../conformance/extract_cli_commands.py` from upstream
  `codex-rs/cli/src/main.rs` (Subcommand enum) at baseline
  `52baeae` (shallow clone HEAD, 2026-12-23). 28 rows:
  24 visible + 4 hidden, Linux view (macOS/Windows-only `app`
  cfg-gated out upstream). This is source-derived, NOT captured
  from an upstream binary.
- `help.txt` — occx output frozen as a regression golden, rendered
  from the spec tables transcribed from upstream derive
  definitions at baseline `52baeae`. Regenerated 2026-12-23 after
  the oracle byte-diff renderer fixes (next-line help, long/short
  forms). Not upstream-verbatim: see oracle/ for the real thing.
- `version.txt` — byte-identical to the oracle binary
  (`codex-cli 0.164.0-alpha.9`).
- `oracle/` — upstream binary surface captures (69 cases) with
  provenance README and sha256 manifest; enforced by
  `../../conformance/oracle_diff.py`, known diffs registered in
  `../../conformance/oracle_known_diffs.txt` (mostly version skew:
  oracle predates source baseline).
- `sse/responses-hi.sse` — local mock Responses stream (golden
  class c, CONTRACT.md section 7), frozen 2026-12-23 vertical
  slice step 2. Event names/shapes transcribed from upstream
  codex-api sse/responses.rs at 52baeae; payload values are
  synthetic (resp_mock_1, "Hello from mock"). Replayed by
  `../../conformance/mock_responses.py`; proves occx transport +
  SSE machine + exec JSONL wiring, NOT real-backend inference.
