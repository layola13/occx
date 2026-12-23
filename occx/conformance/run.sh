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
# vertical slice step 1: main wired to clap parse layer + config loader.
# Isolated CODEX_HOME so parsed commands never read the real ~/.codex.
mkdir -p "$tmp/home" "$tmp/work"
printf 'model = "gpt-x"\n' > "$tmp/home/config.toml"
# unknown flag: exit 2, clap-shaped error with did-you-mean
if "$BIN" exec --jsoon >"$tmp/out" 2>"$tmp/err"; then echo "FAIL - unknown flag accepted"; fail=1;
else [ $? -eq 2 ] || { echo "FAIL - unknown flag exit != 2"; fail=1; }; fi
grep -q "error: unexpected argument '--jsoon' found" "$tmp/err" \
  && grep -q "tip: a similar argument exists: '--json'" "$tmp/err" \
  && echo "ok - unknown flag" || { echo "FAIL - unknown flag message"; cat "$tmp/err"; fail=1; }
# unrecognised first word is the interactive prompt (upstream positional
# fallback), parsed + config loaded, execution stub exit 1
if CODEX_HOME="$tmp/home" "$BIN" frobnicate >"$tmp/out" 2>"$tmp/err"; then
  echo "FAIL - prompt fallback stub exited 0"; fail=1
else grep -q "interactive TUI parsed and config loaded" "$tmp/err" \
  && echo "ok - prompt fallback" || { echo "FAIL - prompt fallback"; cat "$tmp/err"; fail=1; }
fi
# exec parses typed options and loads layered config before stub dispatch
if CODEX_HOME="$tmp/home" "$BIN" exec --json -C "$tmp/work" hi >"$tmp/out" 2>"$tmp/err"; then
  echo "FAIL - exec stub exited 0"; fail=1
else grep -q "'exec' parsed and config loaded (2 layers)" "$tmp/err" \
  && echo "ok - exec parse+config" || { echo "FAIL - exec parse+config"; cat "$tmp/err"; fail=1; }
fi
# bad user config is fatal; --ignore-user-config skips it
printf 'model = [\n' > "$tmp/home/config.toml"
if CODEX_HOME="$tmp/home" "$BIN" exec hi >"$tmp/out" 2>"$tmp/err"; then
  echo "FAIL - bad config accepted"; fail=1
else grep -q "config.toml" "$tmp/err" \
  && echo "ok - bad config fatal" || { echo "FAIL - bad config message"; cat "$tmp/err"; fail=1; }
fi
if CODEX_HOME="$tmp/home" "$BIN" exec --ignore-user-config hi >"$tmp/out" 2>"$tmp/err"; then
  echo "FAIL - ignore-user-config stub exited 0"; fail=1
else grep -q "config loaded (1 layers)" "$tmp/err" \
  && echo "ok - ignore-user-config" || { echo "FAIL - ignore-user-config"; cat "$tmp/err"; fail=1; }
fi
# completion generates from spec tables; elvish is an explicit stub
"$BIN" completion bash > "$tmp/comp.bash"
grep -q "_codex()" "$tmp/comp.bash" \
  && echo "ok - completion bash" || { echo "FAIL - completion bash"; fail=1; }
if "$BIN" completion elvish >"$tmp/out" 2>"$tmp/err"; then
  echo "FAIL - completion elvish stub exited 0"; fail=1
else grep -q "not yet implemented" "$tmp/err" \
  && echo "ok - completion elvish stub" || { echo "FAIL - completion elvish"; cat "$tmp/err"; fail=1; }
fi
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
