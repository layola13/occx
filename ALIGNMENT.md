# occx alignment record

Baseline and decision freeze for the OCaml replica of Codex.
Plan: `docs/analysis/OCCX-PLAN.md` (tasks OCCX-001–074,
P0 = OCCX-001–022). Status: `P0.md`.

## Baseline freeze (OCCX-001)

- Upstream source baseline: openai/codex HEAD `52baeae`
  (shallow clone, captured 2026-12-23). This is the source
  reference for all P0 transcription and extraction.
- Dual freeze: source HEAD + upstream binary version
  `codex-cli 0.164.0-alpha.9`, captured 2026-12-23 from
  `/opt/hatch-image/bin/codex` on the dev machine (surface
  captures in `fixtures/golden/oracle/`, enforced by
  `conformance/oracle_diff.py`). The binary predates the source
  baseline, so per-case diffs are mostly version skew and are
  registered in `conformance/oracle_known_diffs.txt`.
- No rolling during P0: the baseline does not move until P0
  closes; any later roll goes through OCCX-073.

## Decisions (plan §8, all resolved 2026-12-23)

Approved by muse (relay 86438) per the plan's recommended
defaults; 8-1 was decided by the user directly.

| # | Decision |
|---|---|
| 8-1 | Binary name is `codex`, fully 1:1; internal project name occx |
| 8-2 | Dual freeze (source HEAD + upstream binary); no rolling during P0 |
| 8-3 | Default feature surface is the 1:1 target; experimental surfaces are placeholders matching visible behaviour |
| 8-4 | app-server is required (P0 minimal, P1 expansion); no self-built SDK (compatibility verification only); no ACP surface |
| 8-5 | sandbox: probe external `bwrap` first, evaluate bundling at packaging time; seccomp via C stubs |
| 8-6 | auth staged: P0 ChatGPT OAuth + API key + device flow; keyring P1; remaining AuthModes P2 |
| 8-7 | Linux x64 first; macOS / Windows / arm64 P2; Android / musl P3 |
| 8-8 | Built-in models.json data copied as-is (Apache-2.0 in-repo file, provenance noted) + remote refresh per upstream |
| 8-9 | Two-file release package (codex + sqrequest) registered as a known difference; single-file revisited in P3 (OCCX-069) |
| 8-10 | Coexist with ococ on the same branch (codex_* modules, dual binaries); measure size before deciding on splitting |

## Known differences register

- Release package is two files (`codex` + `sqrequest`)
  vs upstream single file (8-9). Revisit in P3.
- Help output byte-diffed against the oracle binary: 3/69 cases
  byte-exact (version, unknown-flag errors), 66 registered
  known diffs (version skew + completion generator subset).
  See `conformance/oracle_known_diffs.txt`.

## P0 assembly order

Per plan dependencies: OCCX-001 baseline binary capture,
OCCX-005 TOML parser, OCCX-007 semantic types, OCCX-010
clap-behaviour CLI layer, then OCCX-006/011–022. Small
steps, self-verified (unit tests green before advancing),
major nodes reported to muse for acceptance.
