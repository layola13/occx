#!/usr/bin/env python3
"""Extract the top-level Subcommand table from upstream
codex-rs/cli/src/main.rs as TSV: name<TAB>alias<TAB>hidden<TAB>about.

Independent of the OCaml transcription in occx/lib/codex_cli.ml;
conformance/run.sh diffs this output against the frozen fixture
and checks the skeleton help against it.  Linux view: cfg-gated
macOS/Windows-only variants (app) are skipped.
"""
import re
import sys

src = open(sys.argv[1]).read()
start = src.index("enum Subcommand {")
body = src[start:]
# enum ends at the first closing brace at column 0
body = body[: body.index("\n}\n")]

def kebab(name):
    return re.sub(r"(?<!^)(?=[A-Z])", "-", name).lower()

rows = []
about = None
hidden = False
alias = "-"
skip = False
for line in body.splitlines()[1:]:
    s = line.strip()
    if s.startswith("///"):
        if about is None:
            about = s[3:].strip()
    elif "hide = true" in s:
        hidden = True
    elif "visible_alias" in s:
        alias = re.search(r'"([^"]+)"', s).group(1)
    elif s.startswith("#[cfg(") and "target_os" in s:
        skip = True
    elif re.match(r"^[A-Z][A-Za-z0-9]*\b", s) and about is not None:
        variant = re.match(r"^([A-Z][A-Za-z0-9]*)", s).group(1)
        if not skip:
            rows.append(
                "\t".join([kebab(variant), alias, "hidden" if hidden else "visible", about])
            )
        about, hidden, alias, skip = None, False, "-", False

print("\n".join(rows))
