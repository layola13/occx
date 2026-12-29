#!/bin/sh
# ococplugin selftest: discovery, trust three-state, tools/commands,
# hook mapping (constraint fail-closed, observation visible,
# unsupported explicit), approval negative probe, MCP, install-hooks.
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
BIN="$ROOT/bin/ococplugin"
TMP=$(mktemp -d "${TMPDIR:-/tmp}/ococplugin-selftest.XXXXXX")
trap 'rm -rf "$TMP"' EXIT
PASS=0; FAIL=0
ok() { PASS=$((PASS+1)); echo "ok $PASS - $1"; }
bad() { FAIL=$((FAIL+1)); echo "FAIL - $1"; }
check() { # check <name> <condition...>
  name=$1; shift
  if "$@" >/dev/null 2>&1; then ok "$name"; else bad "$name"; fi
}
contains() { case "$1" in *"$2"*) return 0;; *) return 1;; esac; }

export HOME="$TMP/home"
export CODEX_HOME="$TMP/codex-home"
export OCOCPLUGIN_GLOBAL_DIR="$TMP/global-opencode"
export OCOCPLUGIN_PROJECT_DIR="$TMP/project/.opencode"
export FIXTURE_MARKER_DIR="$TMP/markers"
mkdir -p "$HOME" "$CODEX_HOME" "$FIXTURE_MARKER_DIR" \
  "$OCOCPLUGIN_GLOBAL_DIR/plugins/fixture" \
  "$OCOCPLUGIN_GLOBAL_DIR/plugin" \
  "$OCOCPLUGIN_PROJECT_DIR/plugins/projplug"

# fixture server plugin (compiled OCaml executable, ococ layout) + tui part
ocamlopt -o "$OCOCPLUGIN_GLOBAL_DIR/plugins/fixture/server" \
  "$ROOT/test/fixture_server.ml" 2>"$TMP/ocamlopt.log" || {
  echo "fixture compile failed"; cat "$TMP/ocamlopt.log"; exit 1; }
cp "$OCOCPLUGIN_GLOBAL_DIR/plugins/fixture/server" \
   "$OCOCPLUGIN_GLOBAL_DIR/plugins/fixture/tui"
cp "$OCOCPLUGIN_GLOBAL_DIR/plugins/fixture/server" \
   "$OCOCPLUGIN_PROJECT_DIR/plugins/projplug/server"
# JS plugin: explicit migration problem, never executed
printf 'export default {}\n' > "$OCOCPLUGIN_GLOBAL_DIR/plugin/legacy.js"
# config entries: options + remove + npm specifier
cat > "$OCOCPLUGIN_GLOBAL_DIR/opencode.jsonc" <<EOF
{
  // comment with https://example.invalid/url inside config
  "plugin": [
    {"package": "./plugins/fixture", "options": {"greeting": "hi"}},
    "some-npm-plugin",
    "-$OCOCPLUGIN_PROJECT_DIR/plugins/projplug",
  ],
}
EOF

# 1. discovery + untrusted: listed, not executed
OUT=$("$BIN" doctor 2>"$TMP/err"); ERR=$(cat "$TMP/err")
check "doctor discovers fixture" contains "$OUT" "fixture [global]"
check "doctor shows untrusted" contains "$OUT" "untrusted (not executed"
check "doctor js migration explicit" contains "$OUT" "JS/TS plugin not supported"
check "doctor npm specifier explicit" contains "$OUT" "install via ococ first"
check "doctor remove op drops project plugin" sh -c "! printf '%s' \"\$0\" | grep -q projplug" "$OUT"
check "untrusted not loaded (no marker)" test ! -e "$FIXTURE_MARKER_DIR/loaded"
check "doctor hook surface classified" contains "$OUT" "tool.execute.before: mapped -> PreToolUse (constraint, fail-closed)"
check "doctor unsupported hook explicit" contains "$OUT" "aisdk.sdk: UNSUPPORTED"

# hook dispatch while untrusted: constraint hook does not run, notice visible
"$BIN" hook PreToolUse '{"tool_name":"Bash","tool_input":{"command":"echo forbidden"}}' \
  >"$TMP/out" 2>"$TMP/err"; CODE=$?
check "untrusted hook not run (no marker)" test ! -e "$FIXTURE_MARKER_DIR/hook-before"
check "untrusted skip notice visible" contains "$(cat "$TMP/err")" "skipped: untrusted"

# 2. trust -> capabilities, tools, commands
"$BIN" trust fixture >"$TMP/out" 2>&1
check "trust pins hash" contains "$(cat "$TMP/out")" "trusted fixture"
OUT=$("$BIN" doctor 2>"$TMP/err")
check "doctor caps tools MCP name" contains "$OUT" "fixture__echo"
check "doctor caps commands" contains "$OUT" "greet"
check "doctor hooks mapped" contains "$OUT" "tool.execute.before"
check "doctor hooks unsupported per plugin" contains "$OUT" "hooks UNSUPPORTED: aisdk.sdk, session.title"
check "doctor transforms unsupported" contains "$OUT" "transforms UNSUPPORTED"
check "doctor tui unsupported" contains "$OUT" "tui/frontend: UNSUPPORTED"
check "reverse storage RPC served" test -e "$FIXTURE_MARKER_DIR/storage-ok"

# approval negative probe: no --approve, tool must not execute
rm -f "$FIXTURE_MARKER_DIR/tool-ran"
"$BIN" call fixture echo '{"text":"hi"}' >"$TMP/out" 2>"$TMP/err"; CODE=$?
check "call without approve refused" test "$CODE" -ne 0
check "call without approve not executed" test ! -e "$FIXTURE_MARKER_DIR/tool-ran"
OUT=$("$BIN" call --approve fixture echo '{"text":"hi"}' 2>"$TMP/err")
check "call with approve runs" contains "$OUT" "echo-ok"
check "tool marker after approve" test -e "$FIXTURE_MARKER_DIR/tool-ran"
check "execute.before/after wrap tool call" test -e "$FIXTURE_MARKER_DIR/hook-after"
OUT=$("$BIN" command --approve fixture greet '{}' 2>"$TMP/err")
check "server command runs" contains "$OUT" "hello-from-fixture"

# 3. hook mapping live
"$BIN" hook PreToolUse '{"tool_name":"Bash","tool_input":{"command":"echo forbidden"}}' \
  >"$TMP/out" 2>"$TMP/err"; CODE=$?
check "constraint hook blocks forbidden (exit 2)" test "$CODE" -eq 2
check "block decision JSON" contains "$(cat "$TMP/out")" '"decision":"block"'
"$BIN" hook PreToolUse '{"tool_name":"Bash","tool_input":{"command":"echo ok"}}' \
  >"$TMP/out" 2>"$TMP/err"; CODE=$?
check "constraint hook allows ok" test "$CODE" -eq 0
check "shell create.before fires for Bash" test -e "$FIXTURE_MARKER_DIR/hook-shell"
"$BIN" hook PostToolUse '{"tool_name":"Bash","tool_input":{},"tool_response":{}}' \
  >"$TMP/out" 2>"$TMP/err"; CODE=$?
check "post tool hook runs" test "$CODE" -eq 0
"$BIN" hook PermissionRequest '{"tool_name":"Bash","tool_input":{"command":"deny-me"}}' \
  >"$TMP/out" 2>"$TMP/err"; CODE=$?
check "permission.evaluate denies (exit 2)" test "$CODE" -eq 2
"$BIN" hook UserPromptSubmit '{"prompt":"hi"}' >"$TMP/out" 2>"$TMP/err"; CODE=$?
check "session.prompt runs" test -e "$FIXTURE_MARKER_DIR/hook-prompt"
"$BIN" hook PreModelRequest '{}' >"$TMP/out" 2>"$TMP/err"; CODE=$?
check "observation hook failure does not block" test "$CODE" -eq 0
check "observation failure visible" contains "$(cat "$TMP/err")" "observation hook session.context"
"$BIN" hook aisdk.sdk '{}' >"$TMP/out" 2>"$TMP/err"; CODE=$?
check "unsupported hook explicit error" test "$CODE" -eq 2
check "unsupported reason named" contains "$(cat "$TMP/err")" "unsupported in occx"

# 4. hash mismatch: one byte changed -> not executed again
printf 'x' >> "$OCOCPLUGIN_GLOBAL_DIR/plugins/fixture/server"
rm -f "$FIXTURE_MARKER_DIR/hook-before"
"$BIN" hook PreToolUse '{"tool_name":"Bash","tool_input":{"command":"echo forbidden"}}' \
  >"$TMP/out" 2>"$TMP/err"; CODE=$?
check "hash mismatch hook not run" test ! -e "$FIXTURE_MARKER_DIR/hook-before"
check "hash mismatch notice visible" contains "$(cat "$TMP/err")" "hash-mismatch"
"$BIN" trust fixture >/dev/null 2>&1
"$BIN" hook PreToolUse '{"tool_name":"Bash","tool_input":{"command":"echo forbidden"}}' \
  >"$TMP/out" 2>"$TMP/err"; CODE=$?
check "re-trust restores constraint hook" test "$CODE" -eq 2

# 5. MCP: initialize, tools/list, tools/call, doctor/hooks tools
MCP_IN='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05"}}
{"jsonrpc":"2.0","method":"notifications/initialized"}
{"jsonrpc":"2.0","id":2,"method":"tools/list"}
{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"fixture__echo","arguments":{"text":"hi"}}}
{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"ococplugin_hooks","arguments":{}}}
{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"ococplugin_command","arguments":{"plugin":"fixture","command":"greet","input":{}}}}'
OUT=$(printf '%s\n' "$MCP_IN" | "$BIN" mcp 2>"$TMP/err")
check "mcp initialize" contains "$OUT" '"name":"ococplugin"'
check "mcp tools/list exposes fixture tool" contains "$OUT" 'fixture__echo'
check "mcp tool call runs" contains "$OUT" 'echo-ok'
check "mcp hooks tool lists mapping" contains "$OUT" 'tool.execute.before: mapped'
check "mcp command tool runs" contains "$OUT" 'hello-from-fixture'

# 6. install-hooks merge/idempotent/uninstall
printf '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"echo keep-me"}]}]}}\n' \
  > "$CODEX_HOME/hooks.json"
"$BIN" install-hooks >"$TMP/out" 2>&1
check "install-hooks writes entries" contains "$(cat "$CODEX_HOME/hooks.json")" "ococplugin"
check "install-hooks preserves existing" contains "$(cat "$CODEX_HOME/hooks.json")" "keep-me"
"$BIN" install-hooks >/dev/null 2>&1
COUNT=$(grep -o 'hook PreToolUse' "$CODEX_HOME/hooks.json" | wc -l)
check "install-hooks idempotent" test "$COUNT" -eq 1
"$BIN" uninstall-hooks >/dev/null 2>&1
check "uninstall removes ours" sh -c "! grep -q ococplugin \"\$0\"" "$CODEX_HOME/hooks.json"
check "uninstall keeps existing" contains "$(cat "$CODEX_HOME/hooks.json")" "keep-me"

# doctor --json shape
OUT=$("$BIN" doctor --json 2>/dev/null)
check "doctor json plugins" contains "$OUT" '"name":"fixture"'
check "doctor json hook points" contains "$OUT" '"hook":"tool.execute.before"'

echo "ococplugin selftest: $PASS passed, $FAIL failed"
test "$FAIL" -eq 0
