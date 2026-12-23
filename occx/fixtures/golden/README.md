# Golden fixtures (frozen 2026-12-23, P0)

Provenance and口径 — read before trusting these as 1:1 evidence:

- `cli-commands.txt` — machine-extracted by
  `../../conformance/extract_cli_commands.py` from upstream
  `codex-rs/cli/src/main.rs` (Subcommand enum) at baseline
  `52baeae` (shallow clone HEAD, 2026-12-23). 28 rows:
  24 visible + 4 hidden, Linux view (macOS/Windows-only `app`
  cfg-gated out upstream). This is source-derived, NOT captured
  from an upstream binary.
- `help.txt`, `version.txt` — current occx skeleton output,
  frozen as regression goldens. They are shaped after upstream
  (bin_name `codex`, two-line usage, about lines from the enum)
  but are NOT yet byte-diffed against a real upstream binary;
  clap wrapping/option sections will differ. Do not cite as
  upstream-verbatim.

Next freeze step (P1): obtain/build upstream binary at a known
release, capture `--help`, every subcommand `--help`,
`--version`, exec JSONL and rollout samples under a temp
CODEX_HOME, and replace/augment these with binary captures.
