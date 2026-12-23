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
# byte-exact differential vs upstream oracle captures
# (codex-cli 0.164.0-alpha.9; known diffs registered, mostly
# version skew vs source baseline 52baeae)
python3 occx/conformance/oracle_diff.py "$BIN" || fail=1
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
# exec is real since vertical slice step 2: with no credentials it
# parses, loads config, then fails at provider resolution
if CODEX_HOME="$tmp/home" OPENAI_API_KEY= CODEX_API_KEY= "$BIN" exec --json -C "$tmp/work" hi >"$tmp/out" 2>"$tmp/err"; then
  echo "FAIL - exec without credentials exited 0"; fail=1
else grep -q "not logged in" "$tmp/err" && grep -q '"type":"turn.failed"' "$tmp/out" \
  && echo "ok - exec parse+config+auth gate" || { echo "FAIL - exec auth gate"; cat "$tmp/out" "$tmp/err"; fail=1; }
fi
# bad user config is fatal; --ignore-user-config skips it
printf 'model = [\n' > "$tmp/home/config.toml"
if CODEX_HOME="$tmp/home" "$BIN" exec hi >"$tmp/out" 2>"$tmp/err"; then
  echo "FAIL - bad config accepted"; fail=1
else grep -q "config.toml" "$tmp/err" \
  && echo "ok - bad config fatal" || { echo "FAIL - bad config message"; cat "$tmp/err"; fail=1; }
fi
if CODEX_HOME="$tmp/home" OPENAI_API_KEY= CODEX_API_KEY= "$BIN" exec --ignore-user-config hi >"$tmp/out" 2>"$tmp/err"; then
  echo "FAIL - ignore-user-config exited 0"; fail=1
else grep -q "not logged in" "$tmp/err" \
  && echo "ok - ignore-user-config" || { echo "FAIL - ignore-user-config"; cat "$tmp/err"; fail=1; }
fi
# completion generates from spec tables (five shells; byte-exact
# vs oracle is registered known-diff, see oracle_known_diffs.txt)
"$BIN" completion bash > "$tmp/comp.bash"
grep -q "_codex()" "$tmp/comp.bash" \
  && echo "ok - completion bash" || { echo "FAIL - completion bash"; fail=1; }
if "$BIN" completion elvish >"$tmp/out" 2>"$tmp/err" && [ -s "$tmp/out" ]; then
  echo "ok - completion elvish generates"
else echo "FAIL - completion elvish"; cat "$tmp/err"; fail=1; fi
# CODEX_HOME pointing nowhere is fatal before dispatch
if CODEX_HOME=/nonexistent-occx "$BIN" exec hi >"$tmp/out" 2>"$tmp/err"; then
  echo "FAIL - bad CODEX_HOME accepted"; fail=1
else grep -q 'CODEX_HOME points to "/nonexistent-occx", but that path does not exist' "$tmp/err" \
  && echo "ok - CODEX_HOME fatal" || { echo "FAIL - CODEX_HOME message"; cat "$tmp/err"; fail=1; }
fi

# vertical slice step 2: one streaming round over sqrequest against
# a local mock Responses backend replaying the frozen SSE golden
# (golden class c).  Real-backend inference is NOT covered here.
SQREQ="${OCCX_SQREQUEST_PATH:-}"
[ -n "$SQREQ" ] || SQREQ=$(command -v sqrequest || true)
[ -n "$SQREQ" ] || { [ -x "$HOME/.opencode/bin/sqrequest" ] && SQREQ="$HOME/.opencode/bin/sqrequest"; }
if [ -n "$SQREQ" ]; then
  python3 occx/conformance/mock_responses.py \
    "$FIX/sse/responses-hi.sse" "$tmp/capture.jsonl" > "$tmp/port" &
  mock_pid=$!
  trap 'kill $mock_pid 2>/dev/null || true; rm -rf "$tmp"' EXIT
  for i in 1 2 3 4 5 6 7 8 9 10; do [ -s "$tmp/port" ] && break; sleep 0.3; done
  port=$(cat "$tmp/port")
  cat > "$tmp/home/config.toml" <<EOF2
model = "gpt-mock"
model_provider = "mock"
[model_providers.mock]
name = "Mock"
base_url = "http://127.0.0.1:$port/v1"
env_key = "OCCX_MOCK_KEY"
wire_api = "responses"
EOF2
  if CODEX_HOME="$tmp/home" OCCX_MOCK_KEY=test-key OCCX_SQREQUEST_PATH="$SQREQ" \
      "$BIN" exec --json -C "$tmp/work" hi >"$tmp/out" 2>"$tmp/err"; then
    grep -q '"type":"thread.started"' "$tmp/out" \
      && grep -q '"text":"Hello from mock"' "$tmp/out" \
      && grep -q '"type":"turn.completed"' "$tmp/out" \
      && grep -q '"input_tokens":11' "$tmp/out" \
      && echo "ok - exec mock SSE round (json)" \
      || { echo "FAIL - exec mock SSE round"; cat "$tmp/out" "$tmp/err"; fail=1; }
  else
    echo "FAIL - exec mock SSE round exit"; cat "$tmp/out" "$tmp/err"; fail=1
  fi
  # request shape captured by the mock: POST /v1/responses, auth
  # present, stream=true, store=false, user input item verbatim
  python3 - "$tmp/capture.jsonl" <<'PYEOF' && echo "ok - mock request shape" || { echo "FAIL - mock request shape"; cat "$tmp/capture.jsonl"; fail=1; }
import json, sys
cap = json.loads(open(sys.argv[1]).readline())
assert cap["path"] == "/v1/responses", cap
assert cap["authorization"] is True
body = cap["body"]
assert body["model"] == "gpt-mock" and body["stream"] is True and body["store"] is False
assert body["input"][-1] == {"type": "message", "role": "user",
  "content": [{"type": "input_text", "text": "hi"}]}, body["input"]
PYEOF
  # plain (non-json) mode prints the final agent message
  if CODEX_HOME="$tmp/home" OCCX_MOCK_KEY=test-key OCCX_SQREQUEST_PATH="$SQREQ" \
      "$BIN" exec -C "$tmp/work" hi >"$tmp/out" 2>"$tmp/err"; then
    grep -qx "Hello from mock" "$tmp/out" \
      && echo "ok - exec mock SSE round (plain)" \
      || { echo "FAIL - exec plain"; cat "$tmp/out" "$tmp/err"; fail=1; }
  else
    echo "FAIL - exec plain exit"; cat "$tmp/out" "$tmp/err"; fail=1
  fi

  # vertical slice step 3: one read-only tool end to end.  Mock
  # round 1 asks exec_command to cat a file and try a write.
  # Stage-1 decision: sandbox execution deferred, command runs
  # directly behind the hybrid permission gate (on-request allows
  # ordinary commands); round 2 completes after
  # function_call_output.  The write succeeding is the registered
  # known deviation, asserted here so it cannot pass silently.
  kill $mock_pid 2>/dev/null || true
  printf 'hello from greeting\n' > "$tmp/work/greeting.txt"
  rm -f "$tmp/capture2.jsonl" "$tmp/port2"
  python3 occx/conformance/mock_responses.py \
    "$FIX/sse/responses-tool-call.sse,$FIX/sse/responses-tool-done.sse" \
    "$tmp/capture2.jsonl" > "$tmp/port2" &
  mock_pid=$!
  for i in 1 2 3 4 5 6 7 8 9 10; do [ -s "$tmp/port2" ] && break; sleep 0.3; done
  port=$(cat "$tmp/port2")
  cat > "$tmp/home/config.toml" <<EOF2
model = "gpt-mock"
model_provider = "mock"
sandbox_mode = "read-only"
approval_policy = "on-request"
[model_providers.mock]
name = "Mock"
base_url = "http://127.0.0.1:$port/v1"
env_key = "OCCX_MOCK_KEY"
wire_api = "responses"
EOF2
  if CODEX_HOME="$tmp/home" OCCX_MOCK_KEY=test-key OCCX_SQREQUEST_PATH="$SQREQ" \
      "$BIN" exec --json -C "$tmp/work" "read greeting" >"$tmp/out" 2>"$tmp/err"; then
    grep -q '"type":"command_execution"' "$tmp/out" \
      && grep -q 'hello from greeting' "$tmp/out" \
      && grep -q '"text":"Tool round complete"' "$tmp/out" \
      && [ -e "$tmp/work/should_not_exist.txt" ] \
      && echo "ok - exec tool round (direct run, stage-1 deviation)" \
      || { echo "FAIL - exec tool round"; cat "$tmp/out" "$tmp/err"; ls "$tmp/work"; fail=1; }
  else
    echo "FAIL - exec tool round exit"; cat "$tmp/out" "$tmp/err"; fail=1
  fi
  python3 - "$tmp/capture2.jsonl" <<'PYEOF' && echo "ok - tool output header + tools array" || { echo "FAIL - tool capture"; cat "$tmp/capture2.jsonl"; fail=1; }
import json, sys
caps = [json.loads(l) for l in open(sys.argv[1])]
assert len(caps) == 2, caps
tools = caps[0]["body"]["tools"]
assert any(t.get("name") == "exec_command" for t in tools), tools
items = caps[1]["body"]["input"]
outs = [i for i in items if i.get("type") == "function_call_output"]
assert len(outs) == 1 and outs[0]["call_id"] == "call_mock_1", items
out = outs[0]["output"]
for needle in ["Chunk ID: ", "Wall time: ", "Process exited with code 0",
               "Original token count: ", "Output:", "hello from greeting"]:
    assert needle in out, (needle, out)
PYEOF

  # permission popup under a real pty: approval_policy=untrusted
  # asks, overlay wording/keys are codex, interaction opencode
  kill $mock_pid 2>/dev/null || true
  rm -f "$tmp/capture3.jsonl" "$tmp/port3" "$tmp/work/should_not_exist.txt"
  python3 occx/conformance/mock_responses.py \
    "$FIX/sse/responses-tool-call.sse,$FIX/sse/responses-tool-done.sse" \
    "$tmp/capture3.jsonl" > "$tmp/port3" &
  mock_pid=$!
  for i in 1 2 3 4 5 6 7 8 9 10; do [ -s "$tmp/port3" ] && break; sleep 0.3; done
  port=$(cat "$tmp/port3")
  cat > "$tmp/home/config.toml" <<EOF2
model = "gpt-mock"
model_provider = "mock"
approval_policy = "untrusted"
[model_providers.mock]
name = "Mock"
base_url = "http://127.0.0.1:$port/v1"
env_key = "OCCX_MOCK_KEY"
wire_api = "responses"
EOF2
  python3 occx/conformance/pty_approval.py "$BIN" "$tmp/home" "$tmp/work" "$SQREQ" \
    || fail=1

  # vertical slice step 4: rollout persistence + resume.  The mock
  # rounds above wrote sessions/rollout-*.jsonl; resume --last
  # replays prior response items into the next request.
  rollout_file=$(find "$tmp/home/sessions" -name 'rollout-*.jsonl' | sort | tail -1)
  if [ -n "$rollout_file" ] \
      && grep -q '"type":"session_meta"' "$rollout_file" \
      && grep -q '"type":"response_item"' "$rollout_file" \
      && grep -q '"type":"event_msg"' "$rollout_file" \
      && [ -f "$tmp/home/history.jsonl" ]; then
    echo "ok - rollout written (session_meta/response_item/event_msg/history)"
  else
    echo "FAIL - rollout written"; find "$tmp/home" -type f; fail=1
  fi
  # restore mock provider config (pty section overwrote approval)
  kill $mock_pid 2>/dev/null || true
  rm -f "$tmp/capture4.jsonl" "$tmp/port4"
  python3 occx/conformance/mock_responses.py \
    "$FIX/sse/responses-hi.sse" "$tmp/capture4.jsonl" > "$tmp/port4" &
  mock_pid=$!
  for i in 1 2 3 4 5 6 7 8 9 10; do [ -s "$tmp/port4" ] && break; sleep 0.3; done
  port=$(cat "$tmp/port4")
  cat > "$tmp/home/config.toml" <<EOF2
model = "gpt-mock"
model_provider = "mock"
[model_providers.mock]
name = "Mock"
base_url = "http://127.0.0.1:$port/v1"
env_key = "OCCX_MOCK_KEY"
wire_api = "responses"
EOF2
  printf 'again\n' | CODEX_HOME="$tmp/home" OCCX_MOCK_KEY=test-key OCCX_SQREQUEST_PATH="$SQREQ" \
      "$BIN" exec resume --last - >"$tmp/out" 2>"$tmp/err"
  if [ $? -eq 0 ]; then
    grep -qx "Hello from mock" "$tmp/out" \
      && echo "ok - exec resume --last" \
      || { echo "FAIL - exec resume"; cat "$tmp/out" "$tmp/err"; fail=1; }
  else
    echo "FAIL - exec resume exit"; cat "$tmp/out" "$tmp/err"; fail=1
  fi
  python3 - "$tmp/capture4.jsonl" <<'PYEOF' && echo "ok - resume replays prior items" || { echo "FAIL - resume replay"; cat "$tmp/capture4.jsonl"; fail=1; }
import json, sys
cap = json.loads(open(sys.argv[1]).readline())
items = cap["body"]["input"]
texts = [c.get("text") for i in items for c in i.get("content", [])]
assert "again" in texts and len(items) >= 3, items
PYEOF
  # old HOME / old session: legacy rollout without ordinal, with
  # an unknown future item type, resumes without choking
  mkdir -p "$tmp/oldhome/sessions/2025/01/02"
  old_id="01900000-0000-7000-8000-000000000001"
  cat > "$tmp/oldhome/sessions/2025/01/02/rollout-2025-01-02T03-04-05-$old_id.jsonl" <<EOF2
{"timestamp":"2025-01-02T03:04:05.000Z","type":"session_meta","payload":{"session_id":"$old_id","id":"$old_id","timestamp":"2025-01-02T03:04:05.000Z","cwd":"$tmp/work","originator":"codex_cli_rs","cli_version":"0.1.0","source":"cli","model_provider":"mock"}}
{"timestamp":"2025-01-02T03:04:06.000Z","type":"future_unknown_item","payload":{"x":1}}
{"timestamp":"2025-01-02T03:04:07.000Z","type":"response_item","payload":{"type":"message","role":"user","content":[{"type":"input_text","text":"old prompt"}]}}
EOF2
  cp "$tmp/home/config.toml" "$tmp/oldhome/config.toml"
  if CODEX_HOME="$tmp/oldhome" OCCX_MOCK_KEY=test-key OCCX_SQREQUEST_PATH="$SQREQ" \
      "$BIN" exec resume "$old_id" "continue old" >"$tmp/out" 2>"$tmp/err"; then
    grep -qx "Hello from mock" "$tmp/out" \
      && echo "ok - old HOME legacy rollout resume" \
      || { echo "FAIL - old rollout resume"; cat "$tmp/out" "$tmp/err"; fail=1; }
  else
    echo "FAIL - old rollout resume exit"; cat "$tmp/out" "$tmp/err"; fail=1
  fi
  kill $mock_pid 2>/dev/null || true
else
  echo "skip - mock SSE round (no sqrequest binary found)"
fi

if [ -n "${CODEX_SRC:-}" ]; then
  python3 occx/conformance/extract_cli_commands.py \
    "$CODEX_SRC/codex-rs/cli/src/main.rs" > "$tmp/cli-commands.txt"
  check "cli-commands vs upstream $CODEX_SRC" "$FIX/cli-commands.txt" "$tmp/cli-commands.txt"
else
  echo "skip - upstream re-extraction (set CODEX_SRC)"
fi
exit $fail
