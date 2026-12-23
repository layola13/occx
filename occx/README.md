# occx — OCaml replica of Codex

Goal: reimplement openai/codex in OCaml (no Rust), 1:1
differential against upstream, reusing ococ assets. Lives on
the `occx` branch of this repo alongside opencode-fast;
user-visible binary name `codex` (public_name), internal
project name occx. Baseline: upstream HEAD `52baeae`
(2026-12-23). See `docs/analysis/OCCX-PLAN.md` for the full
plan (P0 = OCCX-001–022) and `P0.md` for current status.

Build (OCaml 4.14.1, dune 3.14 locally; upstream ococ uses
dune 3.25):

    dune build occx/bin/main.exe
    dune runtest occx/test
    CODEX_SRC=~/workspace/codex sh occx/conformance/run.sh

Layout: `lib/` (codex_* modules), `bin/` (entry, public_name
codex), `test/`, `fixtures/golden/` (frozen, provenance in its
README), `conformance/` (diff harness + upstream extractor),
`docs/analysis/` (inventory reports + plan snapshot).
