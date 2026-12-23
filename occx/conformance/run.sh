#!/bin/sh
# occx P0 conformance: skeleton binary vs frozen golden fixtures,
# plus (when CODEX_SRC points at an upstream checkout) fixture vs
# upstream source re-extraction.
# Usage: occx/conformance/run.sh [path-to-occx-binary]
set -eu
cd "$(dirname "$0")/../.."
BIN="${1:-_build/default/occx/bin/main.exe}"
FIX=occx/fixtures/golden
fail=0
check() { # name, expected-file, actual-file
  if diff -u "$2" "$3" >/dev/null; then echo "ok - $1"; else
    echo "FAIL - $1"; diff -u "$2" "$3" || true; fail=1; fi
}
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
"$BIN" --help > "$tmp/help.txt"
"$BIN" --version > "$tmp/version.txt"
check "help golden" "$FIX/help.txt" "$tmp/help.txt"
check "version golden" "$FIX/version.txt" "$tmp/version.txt"
# every visible fixture command appears in help; hidden ones do not
while IFS="$(printf '\t')" read -r name alias vis about; do
  if [ "$vis" = visible ]; then
    grep -q "^  $name " "$tmp/help.txt" || { echo "FAIL - $name missing from help"; fail=1; }
  else
    if grep -q "^  $name " "$tmp/help.txt"; then echo "FAIL - hidden $name in help"; fail=1; fi
  fi
done < "$FIX/cli-commands.txt"
echo "ok - fixture visibility vs help"
# unknown subcommand: exit 2, clap-shaped error
if "$BIN" frobnicate >"$tmp/out" 2>"$tmp/err"; then echo "FAIL - unknown accepted"; fail=1;
else [ $? -eq 2 ] || { echo "FAIL - unknown exit != 2"; fail=1; }; fi
grep -q "error: unrecognized subcommand 'frobnicate'" "$tmp/err" \
  && echo "ok - unknown subcommand" || { echo "FAIL - unknown message"; fail=1; }
# CODEX_HOME pointing nowhere is fatal before dispatch
if CODEX_HOME=/nonexistent-occx "$BIN" exec hi >"$tmp/out" 2>"$tmp/err"; then
  echo "FAIL - bad CODEX_HOME accepted"; fail=1
else grep -q 'CODEX_HOME points to "/nonexistent-occx", but that path does not exist' "$tmp/err" \
  && echo "ok - CODEX_HOME fatal" || { echo "FAIL - CODEX_HOME message"; cat "$tmp/err"; fail=1; }
fi
if [ -n "${CODEX_SRC:-}" ]; then
  python3 occx/conformance/extract_cli_commands.py \
    "$CODEX_SRC/codex-rs/cli/src/main.rs" > "$tmp/cli-commands.txt"
  check "cli-commands vs upstream $CODEX_SRC" "$FIX/cli-commands.txt" "$tmp/cli-commands.txt"
else
  echo "skip - upstream re-extraction (set CODEX_SRC)"
fi
exit $fail
