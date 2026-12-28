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

    print("FAILURES: %d" % len(FAIL))
    return 1 if FAIL else 0


if __name__ == "__main__":
    sys.exit(main())
