# Oracle captures (upstream binary, frozen 2026-12-23)

Byte-exact differential goldens (golden class a, CONTRACT.md
section 7), captured from the upstream codex binary found on the
dev machine at `/opt/hatch-image/bin/codex`:

- version: `codex-cli 0.164.0-alpha.9`
- sha256: `38a8634b3b86ae11e262328bed4c615d2031731226508b6f65dd10958e41548a`
- size: 306,508,968 bytes, ELF x86-64 static-pie
- The binary itself is NOT in the repo (306MB, VM image layer; may
  vanish on VM replacement). These captures persist.

Capture conditions: isolated `CODEX_HOME` under `$HOME` (a
CODEX_HOME under `/tmp` makes the oracle print a PATH-alias warning
to stderr), `TERM=xterm-256color`, stdin `/dev/null`, stdout/stderr
separated, 10s timeout each. Re-verified live against the binary
2026-12-23 (help long/short, version, exec help, completion,
unknown-flag errors all match captures byte-for-byte).

Contents (`captures/`, sha256 in `MANIFEST.sha256`): `--version`,
`--help` (136 lines, long form), `-h` (98 lines, short form; they
differ), `--help` for 25 top-level + 34 second-level commands,
completion for bash/zsh/fish/elvish/powershell, unknown-flag errors
(top level and exec, exit 2). 69 cases total.

Version skew warning: the oracle binary predates the transcribed
source baseline `52baeae` (apply/cloud still present, `-c` wording
not yet Deprecated, newer exec/app-server flags absent). Spec
tables follow the source; renderer behaviour is oracle-verified.
Per-case known diffs are registered in
`../../../conformance/oracle_known_diffs.txt` and enforced by
`../../../conformance/oracle_diff.py`. Goldens update only on
upstream evidence.

Not captured: TUI pty screens, real inference, login flows.
