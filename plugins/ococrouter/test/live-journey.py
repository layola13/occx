#!/usr/bin/env python3
"""occx <-> openairouter live journey.
Router: real lion Release binary 0.1.211. Upstream: mock cxu gateway
(no real credentials on this machine). occx: real built binary exec.
"""
import json, os, shutil, subprocess, sys, threading, urllib.request, urllib.error
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ROOT = os.environ.get("OCCX_LIVE_WORK", os.path.expanduser("~/workspace/.tmp-cache/openairouter-live"))
ROUTER_BIN = os.environ.get("OPENAIROUTER_BIN", os.path.join(ROOT, "openairouter/openairouter"))
OCCX = os.environ.get("OCCX_BIN", os.path.expanduser("~/workspace/ococ/_build/default/bin/main.exe"))
SQREQ = os.environ.get("SQREQUEST_BIN", os.path.expanduser("~/workspace/ococ/_build/default/ococref/sqrequest/sqrequest.exe"))
PLUGIN = os.environ.get("OCOCROUTER_BIN", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "bin", "ococrouter"))
WORK = os.path.join(ROOT, "journey-work")
FAILS = []
def check(cond, label, extra=""):
    print(("PASS " if cond else "FAIL ") + label + ((" :: " + str(extra)[:300]) if extra and not cond else ""))
    if not cond: FAILS.append(label)

class Gateway:
    def __init__(self):
        self.requests = []
        outer = self
        class H(BaseHTTPRequestHandler):
            def log_message(self, *a): pass
            def do_POST(self):
                body = self.rfile.read(int(self.headers.get("Content-Length") or 0))
                try: payload = json.loads(body or b"{}")
                except Exception: payload = {}
                outer.requests.append({"path": self.path, "headers": dict(self.headers), "json": payload})
                resp = outer.respond(payload)
                data = json.dumps(resp).encode()
                # honor streaming: occx asks stream=true; router may forward.
                # Emit SSE if requested so both shapes are exercised.
                if payload.get("stream"):
                    events = sse_events(resp)
                    data = "".join("data: %s\n\n" % json.dumps(e) for e in events).encode()
                    ctype = "text/event-stream"
                else:
                    ctype = "application/json"
                self.send_response(200)
                self.send_header("Content-Type", ctype)
                self.send_header("Content-Length", str(len(data)))
                self.end_headers(); self.wfile.write(data)
        self.server = ThreadingHTTPServer(("127.0.0.1", 0), H)
        self.port = self.server.server_address[1]
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
    def respond(self, payload):
        items = payload.get("input") or []
        has_output = any(i.get("type") == "function_call_output" for i in items if isinstance(i, dict))
        text = json.dumps(items)
        if has_output:
            out = [i.get("output","") for i in items if isinstance(i,dict) and i.get("type")=="function_call_output"]
            return text_resp("TOOL_DONE output=%s" % str(out)[:200])
        if "TOOLROUND" in text:
            return {"id":"resp_t","object":"response","status":"completed","model":payload.get("model"),
              "output":[{"type":"function_call","id":"fc_1","call_id":"call_shell1","name":"shell",
                "arguments":json.dumps({"command":"printf OCCX_ROUTER_TOOL_OK > router-tool-marker.txt && cat router-tool-marker.txt"}),
                "status":"completed"}],
              "usage":{"input_tokens":10,"output_tokens":5,"total_tokens":15}}
        return text_resp("HI_FROM_MOCK_GATEWAY")

def text_resp(text):
    return {"id":"resp_1","object":"response","status":"completed","model":"model-x",
      "output":[{"type":"message","id":"msg_1","role":"assistant","status":"completed",
        "content":[{"type":"output_text","text":text,"annotations":[]}]}],
      "usage":{"input_tokens":10,"output_tokens":5,"total_tokens":15}}

def sse_events(resp):
    evs = [{"type":"response.created","sequence_number":0,"response":dict(resp, output=[], status="in_progress")}]
    seq = 1
    for idx, item in enumerate(resp["output"]):
        evs.append({"type":"response.output_item.added","sequence_number":seq,"output_index":idx,
                    "item":dict(item, status="in_progress")}); seq += 1
        if item["type"] == "message":
            txt = item["content"][0]["text"]
            evs.append({"type":"response.content_part.added","sequence_number":seq,"output_index":idx,
                        "content_index":0,"item_id":item["id"],
                        "part":{"type":"output_text","text":"","annotations":[]}}); seq += 1
            evs.append({"type":"response.output_text.delta","sequence_number":seq,"output_index":idx,
                        "content_index":0,"item_id":item["id"],"delta":txt}); seq += 1
            evs.append({"type":"response.output_text.done","sequence_number":seq,"output_index":idx,
                        "content_index":0,"item_id":item["id"],"text":txt}); seq += 1
            evs.append({"type":"response.content_part.done","sequence_number":seq,"output_index":idx,
                        "content_index":0,"item_id":item["id"],"part":item["content"][0]}); seq += 1
        if item["type"] == "function_call":
            evs.append({"type":"response.function_call_arguments.delta","sequence_number":seq,
                        "output_index":idx,"item_id":item["id"],"delta":item["arguments"]}); seq += 1
            evs.append({"type":"response.function_call_arguments.done","sequence_number":seq,
                        "output_index":idx,"item_id":item["id"],"arguments":item["arguments"]}); seq += 1
        evs.append({"type":"response.output_item.done","sequence_number":seq,"output_index":idx,"item":item}); seq += 1
    evs.append({"type":"response.completed","sequence_number":seq,"response":resp})
    return evs

def run(cmd, env, cwd=None, timeout=120):
    p = subprocess.run(cmd, env=env, cwd=cwd, capture_output=True, text=True, timeout=timeout, stdin=subprocess.DEVNULL)
    return p.returncode, p.stdout, p.stderr

def main():
    shutil.rmtree(WORK, ignore_errors=True)
    home = os.path.join(WORK, "home"); codex_home = os.path.join(WORK, "codex-home")
    proj = os.path.join(WORK, "proj"); bindir = os.path.join(WORK, "bin")
    for d in (home, codex_home, proj, bindir, os.path.join(proj, ".tmp")): os.makedirs(d)
    os.symlink(OCCX, os.path.join(bindir, "codex"))
    os.symlink(SQREQ, os.path.join(bindir, "sqrequest"))
    gw = Gateway()
    store_dir = os.path.join(home, ".config/opencode"); os.makedirs(store_dir)
    fixture = {"schema":"cxu.v1","gateway":{"enabled":True,"token":"gateway-fixture-token"},
      "providers":[{"id":"prov1","name":"Provider One","kind":"responsesRelay",
        "baseUrl":"https://relay.example/v1","apiKey":"provider-fixture-key",
        "groups":[{"id":"grp1","name":"Group One","status":"enabled",
          "responseProtocol":"openai-responses","models":["model-x","model-y"],
          "keys":["group-fixture-key"],"contextWindow":128000}]}]}
    store = os.path.join(store_dir, "cxu.json")
    json.dump(fixture, open(store, "w"))
    json.dump({"port": gw.port}, open(os.path.join(store_dir, "cxu-gateway.json"), "w"))
    # pre-existing user config (byte-restore target)
    orig_config = 'model = "orig-model"\n\n[mcp_servers.keep]\ncommand = "keep-me"\n'
    cfg = os.path.join(codex_home, "config.toml"); open(cfg, "w").write(orig_config)

    env = dict(os.environ)
    env.update({"HOME": home, "CXU_STORE": store,
                "OPENAIROUTER_TOKEN": "router-fixture-token",
                "OPENAIROUTER_FREE_MODELS": "big-pickle,deepseek-v4.1-flash-free",
                "PATH": bindir + ":" + env["PATH"], "TMPDIR": os.path.join(proj, ".tmp")})
    for k in list(env):
        if k.startswith("OPENAIROUTER_UPSTREAM") or "proxy" in k.lower(): del env[k]
    router = subprocess.Popen([ROUTER_BIN, "serve", "--port", "0"], env=env,
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    line = router.stdout.readline()
    print("router:", line.strip())
    port = int(line.rsplit(":", 1)[1].strip().strip("/"))
    base = "http://127.0.0.1:%d/v1" % port
    penv = dict(env); penv.update({"CODEX_HOME": codex_home,
        "OCOCROUTER_URL": base, "OCOCROUTER_TOKEN": "router-fixture-token"})
    try:
        # 1 discovery via plugin
        rc, out, err = run([PLUGIN, "models"], penv)
        print(out); print(err, file=sys.stderr)
        check(rc == 0 and "relay:prov1/grp1/model-x" in out, "discovery lists relay model", out+err)
        check("free:big-pickle" in out, "discovery lists free model", out)
        check("fixture" not in out, "discovery leaks no fixture secrets", out)
        # 2 connect + effort
        rc, out, err = run([PLUGIN, "connect", "relay:prov1/grp1/model-x", "--effort", "high"], penv)
        print(out, err)
        check(rc == 0, "connect rc", out+err)
        written = open(cfg).read(); print("--- config after connect ---\n" + written)
        check('model_provider = "openairouter"' in written and "model-x" in written
              and 'model_reasoning_effort = "high"' in written
              and "keep-me" in written, "config written + user config preserved")
        check("provider-fixture-key" not in written and "group-fixture-key" not in written,
              "no upstream keys in config")
        # 3 occx hi real entry
        rc, out, err = run([os.path.join(bindir,"codex"), "exec", "--skip-git-repo-check", "hi"],
                           penv, cwd=proj)
        print("hi rc", rc, "\n", out, err)
        check(rc == 0 and "HI_FROM_MOCK_GATEWAY" in out, "occx hi through router", out+err)
        # 4 tool round
        rc, out, err = run([os.path.join(bindir,"codex"), "exec", "--skip-git-repo-check",
                            "-s", "workspace-write", "TOOLROUND please run the shell tool"],
                           penv, cwd=proj)
        print("tool rc", rc, "\n", out, err)
        marker = os.path.join(proj, "router-tool-marker.txt")
        check(rc == 0 and "TOOL_DONE" in out, "occx tool round completes", out+err)
        check(os.path.exists(marker) and open(marker).read() == "OCCX_ROUTER_TOOL_OK",
              "tool really executed in occx (marker on disk)")
        # upstream shape assertions
        check(len(gw.requests) >= 3, "gateway saw >=3 requests", len(gw.requests))
        for i, r in enumerate(gw.requests):
            j = r["json"]
            tools = [t.get("name") for t in j.get("tools") or []]
            print("gw req", i, r["path"], "model", j.get("model"), "tools", len(tools),
                  "stream", j.get("stream"))
            check(r["path"] == "/cxu/prov1/grp1/v1/responses", "relay gateway path %d" % i, r["path"])
            check(j.get("model") == "model-x", "upstream model %d" % i, j.get("model"))
            check("OpenCode" in (j.get("instructions") or ""), "opencode prompt injected %d" % i)
            check("exec_command" not in tools and "shell" in tools,
                  "occx tools stripped, opencode tools present %d" % i, tools[:10])
        # 5 off byte-restore + current/new shell
        rc, out, err = run([PLUGIN, "off"], penv)
        print(out, err)
        check(rc == 0 and open(cfg).read() == orig_config, "off byte-restores config")
        check(not os.path.exists(cfg + ".openairouter.bak"), "backup removed after off")
        clean = {"HOME": home, "PATH": env["PATH"]}
        rc, out, err = run(["bash", "-lc", "env | cut -d= -f1 | grep -i openairouter || true; alias | grep -i codex || true"], clean)
        check("openairouter" not in out.lower() and "alias codex" not in out, "new shell no router residue", out)
    finally:
        router.terminate()
        try: router.wait(timeout=5)
        except Exception: router.kill()
    print("\n%d failures" % len(FAILS), FAILS)
    return 1 if FAILS else 0

if __name__ == "__main__":
    sys.exit(main())
