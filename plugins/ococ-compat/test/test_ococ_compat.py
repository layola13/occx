#!/usr/bin/env python3
"""Selftests for ococ-compat with fixture homes. No network."""
import json
import os
import subprocess
import sys
import tempfile

BIN = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                   "..", "bin", "ococ-compat")
FAIL = []


def check(name, cond):
    print(("ok  " if cond else "FAIL") + " " + name)
    if not cond:
        FAIL.append(name)


def run(env, *args, stdin=None):
    return subprocess.run([sys.executable, BIN, *args], env=env,
                          input=stdin, capture_output=True, text=True)


def main():
    with tempfile.TemporaryDirectory() as tmp:
        cfg_dir = os.path.join(tmp, "config", "opencode")
        os.makedirs(cfg_dir)
        codex_home = os.path.join(tmp, "codex")
        config = {
            "model": "myrelay/gpt-x",
            "provider": {
                "myrelay": {
                    "npm": "@ai-sdk/openai",
                    "name": "My Relay",
                    "options": {"baseURL": "https://relay.example/v1",
                                "apiKey": "sk-secret-value"},
                    "models": {"gpt-x": {"name": "GPT X",
                                         "limit": {"context": 200000}}},
                },
                "anthropic": {
                    "npm": "@ai-sdk/anthropic",
                    "options": {"baseURL": "https://api.anthropic.com"},
                    "models": {"claude-y": {}},
                },
                "opencode": {
                    "models": {
                        "big-pickle": {"cost": {"input": 0}},
                        "paid-z": {"cost": {"input": 3}},
                    },
                },
            },
            "plugin": ["some-plugin"],
            "agent": {"build": {}},
            "mcp": {"fs": {}},
        }
        with open(os.path.join(cfg_dir, "opencode.json"), "w") as fh:
            json.dump(config, fh)
        env = dict(os.environ, XDG_CONFIG_HOME=os.path.join(tmp, "config"),
                   CODEX_HOME=codex_home)
        env.pop("OPENCODE_CONFIG", None)

        out = run(env, "doctor")
        status = json.loads(out.stdout)
        check("doctor providers", "myrelay" in status["providers"])
        check("doctor free marked",
              status["free_models"] == ["opencode/big-pickle"])
        check("doctor warnings honest", len(status["warnings"]) == 2)

        out = run(env, "config")
        check("config provider block",
              "[model_providers.myrelay]" in out.stdout)
        check("config secret not copied",
              "sk-secret-value" not in out.stdout)
        check("config env_key emitted",
              'env_key = "OCOC_MYRELAY_API_KEY"' in out.stdout)
        check("config anthropic skipped to gateway",
              "skipped provider anthropic" in out.stdout)
        check("config selected model",
              'model = "gpt-x"' in out.stdout)

        out = run(env, "catalog")
        catalog = json.loads(out.stdout)
        caps = [m["context_window"] for m in catalog["models"]]
        check("catalog caps positive", all(c > 0 for c in caps))
        free = [m for m in catalog["models"] if m["free"]]
        check("catalog free flagged", len(free) == 1
              and "shape-gated" in free[0]["display_name"])

        out = run(env, "slash", "models")
        check("slash models ok", json.loads(out.stdout)["ok"])
        out = run(env, "slash", "themes")
        check("slash panel incompatible explicit",
              out.returncode == 1
              and "incompatible" in out.stdout)
        out = run(env, "slash", "nope")
        check("slash unknown rejected", out.returncode == 1)

        out = run(env, "profile")
        check("profile has prompt + mapping",
              "System prompt baseline" in out.stdout
              and "todowrite" in out.stdout)

        # install / uninstall round-trip preserves user content
        os.makedirs(codex_home)
        cfg_path = os.path.join(codex_home, "config.toml")
        with open(cfg_path, "w") as fh:
            fh.write('model = "mine"\n')
        run(env, "install")
        with open(cfg_path) as fh:
            installed = fh.read()
        check("install keeps user line + block",
              'model = "mine"' in installed
              and "ococ-compat" in installed)
        run(env, "uninstall")
        with open(cfg_path) as fh:
            restored = fh.read()
        check("uninstall removes block only",
              restored == 'model = "mine"\n')

        # MCP stdio round-trip
        requests = "\n".join(json.dumps(r) for r in [
            {"jsonrpc": "2.0", "id": 1, "method": "initialize",
             "params": {}},
            {"jsonrpc": "2.0", "id": 2, "method": "tools/list"},
            {"jsonrpc": "2.0", "id": 3, "method": "tools/call",
             "params": {"name": "ococ_slash",
                        "arguments": {"command": "themes"}}},
            {"jsonrpc": "2.0", "id": 4, "method": "tools/call",
             "params": {"name": "ococ_status", "arguments": {}}},
        ]) + "\n"
        out = run(env, "mcp", stdin=requests)
        replies = [json.loads(l) for l in out.stdout.splitlines()]
        check("mcp initialize", replies[0]["result"]["serverInfo"]
              ["name"] == "ococ-compat")
        check("mcp tools listed",
              len(replies[1]["result"]["tools"]) == 5)
        check("mcp panel slash explicit",
              "incompatible" in replies[2]["result"]["content"][0]
              ["text"])
        check("mcp status real",
              "myrelay" in replies[3]["result"]["content"][0]["text"])

        # ---- dual-plugin conflict: router connected ----
        router_cfg = ('# >>> ococrouter (managed by '
                      'ococrouter/openairouter) >>>\n'
                      'model = "free:iceman"\n'
                      'model_provider = "openairouter"\n'
                      'model_reasoning_effort = "high"\n\n'
                      '[model_providers.openairouter]\n'
                      'base_url = "http://127.0.0.1:9/v1"\n'
                      'wire_api = "responses"\n')
        with open(cfg_path, "w") as fh:
            fh.write(router_cfg)
        out = run(env, "profile")
        check("router connected: profile refused",
              out.returncode == 1 and "openairouter" in out.stderr
              and "System prompt" not in out.stdout)
        for surface in ("models", "catalog", "config",
                        "gateway-config", "install"):
            out = run(env, surface)
            with open(cfg_path) as fh:
                unchanged = fh.read() == router_cfg
            check("router connected: %s refused, nothing written"
                  % surface,
                  out.returncode == 1 and "openairouter" in out.stderr
                  and unchanged)
        out = run(env, "slash", "models")
        check("router connected: slash models refused",
              out.returncode == 1
              and not json.loads(out.stdout)["ok"])
        out = run(env, "slash", "connect")
        check("router connected: slash connect owned by router",
              out.returncode == 1
              and "ococrouter" in out.stdout)
        out = run(env, "slash", "agents")
        check("router connected: slash state commands remain",
              out.returncode == 0 and json.loads(out.stdout)["ok"])
        out = run(env, "doctor")
        status = json.loads(out.stdout)
        check("router connected: free labeling single-sourced",
              status["free_models"] is None
              and "openairouter" in status["free_models_source"]
              and status["router_connected"]
              and status["config_owner"] == "ococrouter/openairouter")
        requests = "\n".join(json.dumps(r) for r in [
            {"jsonrpc": "2.0", "id": 1, "method": "tools/call",
             "params": {"name": "ococ_profile", "arguments": {}}},
            {"jsonrpc": "2.0", "id": 2, "method": "tools/call",
             "params": {"name": "ococ_models", "arguments": {}}},
            {"jsonrpc": "2.0", "id": 3, "method": "tools/call",
             "params": {"name": "ococ_status", "arguments": {}}},
        ]) + "\n"
        out = run(env, "mcp", stdin=requests)
        replies = [json.loads(l) for l in out.stdout.splitlines()]
        check("router connected: mcp profile refused",
              replies[0]["result"]["isError"]
              and "openairouter" in
              replies[0]["result"]["content"][0]["text"])
        check("router connected: mcp models refused",
              replies[1]["result"]["isError"])
        check("router connected: mcp status remains",
              not replies[2]["result"]["isError"])

        # pre-existing conflict state: both markers present
        with open(cfg_path, "a") as fh:
            fh.write("# >>> ococ-compat (managed block, do not "
                     "edit) >>>\n[model_providers.myrelay]\n"
                     "# <<< ococ-compat <<<\n")
        out = run(env, "doctor")
        status = json.loads(out.stdout)
        check("conflict state reported",
              status["config_owner"] == "conflict")
        warn = " ".join(status["warnings"])
        check("conflict remediation order uninstall-then-off",
              "1) ococ-compat uninstall 2) ococrouter off" in warn)
        out = run(env, "profile")
        check("conflict profile refusal same remediation order",
              out.returncode == 1
              and "1) ococ-compat uninstall 2) ococrouter off"
              in out.stderr)
        with open(cfg_path) as fh:
            conflict_cfg = fh.read()
        out = run(env, "install")
        with open(cfg_path) as fh:
            unchanged = fh.read() == conflict_cfg
        check("conflict install refused, same order, nothing written",
              out.returncode == 1 and unchanged
              and "1) ococ-compat uninstall 2) ococrouter off"
              in out.stderr)
        # a stale compat backup must never revive the block
        with open(cfg_path + ".bak-ococ-compat", "w") as fh:
            fh.write("# >>> ococ-compat (managed block, do not "
                     "edit) >>>\n# <<< ococ-compat <<<\n")
        run(env, "uninstall")
        with open(cfg_path) as fh:
            after = fh.read()
        check("uninstall remediation keeps router state",
              "ococ-compat" not in after
              and 'model_provider = "openairouter"' in after)
        run(env, "uninstall")
        with open(cfg_path) as fh:
            after2 = fh.read()
        check("uninstall again does not revive compat block",
              "ococ-compat" not in after2 and after2 == after)
        out = run(env, "profile")
        check("profile still refused until router off",
              out.returncode == 1)

        # single-quoted TOML literal string is connected state too
        with open(cfg_path, "w") as fh:
            fh.write("model = 'free:iceman'\n"
                     "model_provider = 'openairouter'\n")
        out = run(env, "doctor")
        status = json.loads(out.stdout)
        check("single-quoted provider detected connected",
              status["router_connected"]
              and status["config_owner"] == "ococrouter/openairouter"
              and status["free_models"] is None)
        for surface in ("profile", "models", "catalog", "install"):
            out = run(env, surface)
            check("single-quoted connected: %s refused" % surface,
                  out.returncode == 1
                  and "openairouter" in out.stderr)

        # router off simulated: static surface works again
        with open(cfg_path, "w") as fh:
            fh.write('model = "mine"\n')
        out = run(env, "profile")
        check("router off: profile available again",
              out.returncode == 0
              and "System prompt baseline" in out.stdout)
        out = run(env, "install")
        check("router off: install allowed again",
              out.returncode == 0)
        run(env, "uninstall")

    print("FAILURES: %d" % len(FAIL))
    return 1 if FAIL else 0


if __name__ == "__main__":
    sys.exit(main())
