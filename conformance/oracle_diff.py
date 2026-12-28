#!/usr/bin/env python3
"""Byte-exact differential check against the upstream oracle binary.

Captures (occx/fixtures/golden/oracle/captures/) were taken from the
upstream codex binary codex-cli 0.164.0-alpha.9 under an isolated
CODEX_HOME (under $HOME -- a CODEX_HOME under /tmp makes the oracle
print a PATH-alias warning to stderr), TERM=xterm-256color,
stdin=/dev/null, stdout/stderr separated.  Goldens update only on
upstream evidence (CONTRACT.md section 7).

Each capture stem maps to one argv; occx must match stdout, stderr
and exit code byte-for-byte.  Cases that do not yet match are
registered in oracle_known_diffs.txt with a category; this script
fails if an unregistered case differs, or if a registered case
starts passing (stale register -- remove the line and claim it).

Usage: oracle_diff.py [path-to-occx-binary] [--verbose]
"""

import os
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
CAP = ROOT / "occx" / "fixtures" / "golden" / "oracle" / "captures"
REGISTER = ROOT / "occx" / "conformance" / "oracle_known_diffs.txt"

TOP = [
    "agents", "exec", "review", "login", "logout", "mcp", "plugin",
    "app-server", "remote-control", "completion", "update", "doctor",
    "sandbox", "debug", "apply", "resume", "queue", "archive",
    "delete", "migrate-rollouts", "unarchive", "fork", "cloud",
    "exec-server", "features", "help",
]


def argv_for(stem):
    if stem == "version":
        return ["--version"], 0
    if stem == "help":
        return ["--help"], 0
    if stem == "help-short":
        return ["-h"], 0
    if stem.startswith("completion-"):
        return ["completion", stem[len("completion-"):]], 0
    if stem == "err-unknown-flag":
        return ["--definitely-unknown-flag-xyz"], 2
    if stem == "err-exec-unknown-flag":
        return ["exec", "--definitely-unknown-flag-xyz"], 2
    if stem.startswith("help-"):
        rest = stem[len("help-"):]
        for top in sorted(TOP, key=len, reverse=True):
            if rest == top:
                return [top, "--help"], 0
            if rest.startswith(top + "-"):
                return [top, rest[len(top) + 1:], "--help"], 0
    raise ValueError(f"no argv mapping for capture {stem}")


def load_register():
    known = {}
    for line in REGISTER.read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        stem, category, note = line.split("\t", 2)
        known[stem] = (category, note)
    return known


def main():
    args = [a for a in sys.argv[1:] if a != "--verbose"]
    verbose = "--verbose" in sys.argv
    binary = args[0] if args else str(
        ROOT / "_build" / "default" / "occx" / "bin" / "main.exe")
    known = load_register()
    stems = sorted({p.name.rsplit(".", 1)[0] for p in CAP.iterdir()})
    # CODEX_HOME must live under $HOME, not /tmp (oracle warning).
    home = tempfile.mkdtemp(prefix=".occx-oracle-home-", dir=pathlib.Path.home())
    env = dict(os.environ, CODEX_HOME=home, TERM="xterm-256color")
    passed, registered, failures = 0, 0, []
    try:
        for stem in stems:
            argv, want_exit = argv_for(stem)
            run = subprocess.run(
                [binary] + argv, stdin=subprocess.DEVNULL,
                capture_output=True, env=env, timeout=15)
            want_out = (CAP / f"{stem}.stdout").read_bytes()
            want_err = (CAP / f"{stem}.stderr").read_bytes()
            ok = (run.stdout == want_out and run.stderr == want_err
                  and run.returncode == want_exit)
            if ok and stem in known:
                failures.append(
                    f"{stem}: now byte-exact but still in known-diffs "
                    f"register ({known[stem][0]}); remove the line")
            elif ok:
                passed += 1
                if verbose:
                    print(f"ok - oracle {stem}")
            elif stem in known:
                registered += 1
                if verbose:
                    print(f"known-diff - oracle {stem} ({known[stem][0]})")
            else:
                failures.append(
                    f"{stem}: argv={argv} exit={run.returncode}/{want_exit} "
                    f"stdout={len(run.stdout)}/{len(want_out)}B "
                    f"stderr={len(run.stderr)}/{len(want_err)}B")
    finally:
        subprocess.run(["rm", "-rf", home], check=False)
    print(f"oracle byte-diff: {passed} exact, {registered} registered "
          f"known-diffs, {len(failures)} failures, {len(stems)} cases")
    for failure in failures:
        print(f"FAIL - oracle {failure}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
