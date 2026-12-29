#!/bin/sh
# Fixture selftest: mock openairouter + temp CODEX_HOME.
set -eu
cd "$(dirname "$0")/.."
dune build --root . -j 2 src/ococrouter.exe
BIN=_build/default/src/ococrouter.exe
TMP=$(mktemp -d)
trap 'kill $SRV 2>/dev/null; rm -rf "$TMP"' EXIT
mkdir -p "$TMP/home"
printf 'model = "orig-model"\nmodel_provider = "orig"\n\n[mcp_servers.keep]\ncommand = "x"\n' > "$TMP/home/config.toml"
cp "$TMP/home/config.toml" "$TMP/orig.toml"
python3 - "$TMP" <<'PY' &
import http.server, json, sys
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        if self.headers.get("Authorization") != "Bearer test-token":
            body = b'{"error":{"message":"bad token","type":"auth","code":"invalid_token"}}'
            self.send_response(401)
        elif self.path == "/v1/health":
            body = json.dumps({"status":"ok","routerVersion":"t","relays":1,"free":1}).encode()
            self.send_response(200)
        elif self.path == "/v1/relays":
            body = json.dumps({"relays":[{"provider":"myrelay","group":"default","protocol":"openai-response",
              "models":[{"id":"some/model","contextWindow":200000,"maxOutputTokens":64000,"maxMessageTokens":200000}]}],
              "free":[{"id":"iceman","contextWindow":200000,"maxOutputTokens":64000,"maxMessageTokens":200000}]}).encode()
            self.send_response(200)
        else:
            body = b'{}'; self.send_response(404)
        self.send_header("Content-Type","application/json")
        self.send_header("Content-Length",str(len(body))); self.end_headers()
        self.wfile.write(body)
s = http.server.HTTPServer(("127.0.0.1",0), H)
open(sys.argv[1]+"/port","w").write(str(s.server_address[1]))
s.serve_forever()
PY
SRV=$!
while [ ! -f "$TMP/port" ]; do sleep 0.1; done
export CODEX_HOME="$TMP/home"
export OCOCROUTER_URL="http://127.0.0.1:$(cat "$TMP/port")/v1"
export OCOCROUTER_TOKEN=test-token
pass=0; ok() { pass=$((pass+1)); echo "ok $pass - $1"; }

$BIN models | grep -q 'relay:myrelay/default/some/model' && ok "discovery relay model (slash in name)"
$BIN models | grep -q 'free:iceman' && ok "discovery free model"
$BIN connect | grep -q 'free:iceman' && ok "/connect no-arg lists catalog"
$BIN connect relay:myrelay/default/some/model --effort high | grep -q 'effort=high' && ok "connect model+effort"
grep -q 'model_reasoning_effort = "high"' "$CODEX_HOME/config.toml" && ok "effort written"
grep -q 'model_provider = "openairouter"' "$CODEX_HOME/config.toml" && ok "provider written"
grep -q 'wire_api = "responses"' "$CODEX_HOME/config.toml" && ok "responses wire api"
grep -q 'requires_openai_auth = false' "$CODEX_HOME/config.toml" && ok "no openai auth"
grep -q '\[mcp_servers.keep\]' "$CODEX_HOME/config.toml" && ok "user config preserved"
cmp "$CODEX_HOME/config.toml.openairouter.bak" "$TMP/orig.toml" && ok "backup byte-exact"
$BIN connect free:iceman --effort xhigh >/dev/null && grep -q 'model = "free:iceman"' "$CODEX_HOME/config.toml" && ok "reconnect switches model"
cmp "$CODEX_HOME/config.toml.openairouter.bak" "$TMP/orig.toml" && ok "backup not overwritten on reconnect"
if $BIN connect free:iceman --effort turbo 2>/dev/null; then echo "FAIL bad effort accepted"; exit 1; else ok "bad effort rejected"; fi
if $BIN connect relay:nope/x/y 2>/dev/null; then echo "FAIL bad model accepted"; exit 1; else ok "unknown model rejected"; fi
if OCOCROUTER_TOKEN=wrong $BIN models 2>/dev/null; then echo "FAIL bad token accepted"; exit 1; else ok "401 token rejected"; fi
$BIN effort | grep -q 'current reasoning effort: xhigh' && ok "/effort no-arg shows current"
$BIN effort | grep -q 'xhigh  <- current' && ok "/effort marks current level"
$BIN effort low | grep -q 'effort=low' && grep -q 'model_reasoning_effort = "low"' "$CODEX_HOME/config.toml" && ok "/effort low sets depth"
grep -q 'model = "free:iceman"' "$CODEX_HOME/config.toml" && grep -q '\[mcp_servers.keep\]' "$CODEX_HOME/config.toml" && ok "/effort preserves rest of config"
$BIN thinking medium >/dev/null && grep -q 'model_reasoning_effort = "medium"' "$CODEX_HOME/config.toml" && ok "/thinking alias sets depth"
cp "$CODEX_HOME/config.toml" "$TMP/before-bad-effort.toml"
if $BIN effort turbo 2>/dev/null; then echo "FAIL bad /effort accepted"; exit 1; else ok "bad /effort rejected"; fi
cmp "$CODEX_HOME/config.toml" "$TMP/before-bad-effort.toml" && ok "bad /effort writes nothing"
$BIN off | grep -q 'byte-restored' && ok "off byte-restore"
printf 'model = "orig-model"\nmodel_provider = "orig"\n\nmodel_reasoning_effort = "medium"\n[mcp_servers.keep]\ncommand = "x"\n' > "$TMP/orig-effort.toml"
cmp "$CODEX_HOME/config.toml" "$TMP/orig-effort.toml" || { echo "FAIL explicit /effort not preserved across off"; exit 1; }
ok "explicit /effort while connected survives off (connect-time effort alone would not)"
grep -q 'model_provider = "orig"' "$CODEX_HOME/config.toml" && ok "off restored original provider"
test ! -f "$CODEX_HOME/config.toml.openairouter.bak" && ok "backup removed"
$BIN off >/dev/null && cmp "$CODEX_HOME/config.toml" "$TMP/orig-effort.toml" || { echo "FAIL off not idempotent"; exit 1; }
ok "off idempotent"

# ---- dual-plugin conflict: single config.toml owner ----
printf '# >>> ococ-compat (managed block, do not edit) >>>\n[model_providers.myrelay]\n# <<< ococ-compat <<<\n' >> "$CODEX_HOME/config.toml"
cp "$CODEX_HOME/config.toml" "$TMP/compat.toml"
if $BIN connect free:iceman --effort high 2>"$TMP/err"; then echo "FAIL connect over compat block accepted"; exit 1; else ok "connect refused while ococ-compat block present"; fi
grep -q 'single owner' "$TMP/err" && grep -q 'ococ-compat uninstall' "$TMP/err" && ok "connect refusal names remediation"
cmp "$CODEX_HOME/config.toml" "$TMP/compat.toml" && ok "refused connect writes nothing"
test ! -f "$CODEX_HOME/config.toml.openairouter.bak" && ok "refused connect makes no backup"
$BIN status | grep -q 'config owner: ococ-compat' && ok "status reports compat owner"
if $BIN effort low 2>"$TMP/err"; then echo "FAIL effort wrote over compat-owned config"; exit 1; else ok "effort refused while ococ-compat owns config"; fi
grep -q 'ococ-compat owns' "$TMP/err" && grep -q 'uninstall first' "$TMP/err" && ok "effort refusal names owner + remediation"
cmp "$CODEX_HOME/config.toml" "$TMP/compat.toml" && ok "refused effort writes nothing"
cp "$TMP/orig.toml" "$CODEX_HOME/config.toml"
$BIN connect free:iceman --effort high >/dev/null && ok "connect allowed after compat uninstall"
grep -q '>>> ococrouter' "$CODEX_HOME/config.toml" && ok "router ownership marker written"
$BIN connect relay:myrelay/default/some/model >/dev/null
test "$(grep -c '>>> ococrouter' "$CODEX_HOME/config.toml")" = 1 && ok "reconnect keeps single marker"
$BIN status | grep -q 'config owner: ococrouter/openairouter' && ok "status reports router owner"
printf '# >>> ococ-compat (managed block, do not edit) >>>\n# <<< ococ-compat <<<\n' >> "$CODEX_HOME/config.toml"
cp "$CODEX_HOME/config.toml" "$TMP/conflict.toml"
if $BIN off 2>"$TMP/err"; then echo "FAIL off wiped compat block"; exit 1; else ok "off refused over compat block added after connect"; fi
grep -q '1) ococ-compat uninstall 2) ococrouter off' "$TMP/err" && ok "off refusal fixes remediation order uninstall-then-off"
cmp "$CODEX_HOME/config.toml" "$TMP/conflict.toml" && ok "refused off writes nothing"
if $BIN effort low 2>"$TMP/err"; then echo "FAIL effort wrote in conflict state"; exit 1; else ok "effort refused in conflict state"; fi
grep -q '1) ococ-compat uninstall 2) ococrouter off' "$TMP/err" && ok "effort conflict refusal same remediation order"
cmp "$CODEX_HOME/config.toml" "$TMP/conflict.toml" && ok "refused conflict effort writes nothing"
$BIN status | grep -q 'config owner: CONFLICT' && ok "status reports conflict"
$BIN status | grep -q '1) ococ-compat uninstall 2) ococrouter off' && ok "status conflict same remediation order"
# compat block surviving only in the router backup must not revive:
printf '# >>> ococ-compat (managed block, do not edit) >>>\n[model_providers.myrelay]\n# <<< ococ-compat <<<\n' >> "$CODEX_HOME/config.toml.openairouter.bak"
grep -v 'ococ-compat' "$TMP/conflict.toml" > "$CODEX_HOME/config.toml"
$BIN off | grep -q 'does not revive' && ok "off strips compat block left in backup"
cmp "$CODEX_HOME/config.toml" "$TMP/orig.toml" || { echo "FAIL compat block revived"; exit 1; }
ok "uninstall + off does not revive compat block"
# ---- single-quoted TOML connected detection ----
printf "model = 'free:iceman'\nmodel_provider = 'openairouter'\nmodel_reasoning_effort = 'low'\n" > "$CODEX_HOME/config.toml"
$BIN status | grep -q 'config owner: ococrouter/openairouter' && ok "single-quoted model_provider detected as connected"
$BIN effort | grep -q 'current reasoning effort: low' && ok "single-quoted effort value read"
$BIN effort high >/dev/null && grep -q 'model_reasoning_effort = "high"' "$CODEX_HOME/config.toml" && ok "effort writes while single-quote connected"
$BIN off >/dev/null && grep -q 'model_reasoning_effort = "high"' "$CODEX_HOME/config.toml" && ok "off without backup keeps explicit effort"
if grep -q 'openairouter' "$CODEX_HOME/config.toml"; then echo "FAIL off left single-quoted provider"; exit 1; else ok "off removes single-quoted provider keys"; fi
echo "selftest: $pass passed (with bypass probes)"
