#!/usr/bin/env python3
"""Android linker64-simulation spawn gate.

Runs the staged musl opencode-fast through bionic-linker-sim
(the way Play Termux launches it: /system/bin/linker64 <elf>)
in a faked real-Android environment (PREFIX/TERMUX_VERSION,
/system/build.prop, /system/bin/linker64 = the simulator,
package staged under /data/data/...).  Two headless mock
turns in the same HOME: the second run opens an existing
database, which is exactly where the sqlite3 probe spawn
died "cannot execute sqlite3: Permission denied" on the
real phone (2026-12-22) while every docker gate passed.
Serve self-spawn and sqlite3/sqrequest/zstd spawns must all
route through Platform.Process (linker64 rewrite).

Usage: python3 bench/android_sim_gate.py <linker-sim> <opencode-fast>
"""
import json, os, subprocess, sys, tempfile, threading
from http.server import HTTPServer

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from windows_gate import Mock  # noqa: E402


def main():
    sim, exe = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
    server = HTTPServer(('127.0.0.1', 0), Mock)
    port = server.server_address[1]
    threading.Thread(target=server.serve_forever, daemon=True).start()

    root = tempfile.mkdtemp(prefix='android-sim-gate-')
    home = os.path.join(root, 'home')
    proj = os.path.join(root, 'proj')
    cfg = os.path.join(root, 'config')
    for d in (home, proj, cfg):
        os.makedirs(d)
    with open(os.path.join(cfg, 'opencode.json'), 'w') as f:
        json.dump({"model": "mock/mock-1",
                   "provider": {"mock": {
                       "npm": "@ai-sdk/openai-compatible", "name": "Mock",
                       "options": {"baseURL": f"http://127.0.0.1:{port}/v1",
                                   "apiKey": "test"},
                       "models": {"mock-1": {"name": "Mock 1", "limit":
                                   {"context": 200000, "output": 32000}}}}},
                   "permission": {"shell": "allow", "bash": "allow"}}, f)

    env = dict(os.environ)
    env.update({
        'HOME': home,
        'OPENCODE_CONFIG_DIR': cfg,
        'XDG_CONFIG_HOME': os.path.join(root, 'xdg-config'),
        'XDG_DATA_HOME': os.path.join(root, 'xdg-data'),
        'XDG_CACHE_HOME': os.path.join(root, 'xdg-cache'),
        'XDG_STATE_HOME': os.path.join(root, 'xdg-state'),
        'TMPDIR': root,
        'TERM': 'xterm-256color',
        'OPENCODE_PRINT_LOGS': '1',
        'OCC_SPAWN_DEBUG': '1',
    })

    print('sim gate PATH=', env.get('PATH'), 'PREFIX=', env.get('PREFIX'),
          'exe=', exe, flush=True)
    failed = []

    def run(name, args, needle=None):
        try:
            r = subprocess.run([sim, exe] + args, cwd=proj, env=env,
                               timeout=90, capture_output=True, text=True,
                               errors='replace')
            out = (r.stdout or '') + (r.stderr or '')
            code = r.returncode
        except subprocess.TimeoutExpired as e:
            out = ((e.stdout or b'').decode(errors='replace')
                   if isinstance(e.stdout, bytes) else (e.stdout or ''))
            code = None
        bad = ('Permission denied' in out or 'cannot execute' in out
               or 'Standalone server exited' in out)
        ok = code == 0 and not bad and (needle is None or needle in out)
        print(f"{'PASS' if ok else 'FAIL'} {name} exit={code}", flush=True)
        if not ok:
            failed.append(name)
            print(out[-8000:], flush=True)
        return out

    run('sim-mini-help', ['mini', '--help'], 'mini')
    # First turn creates the database; second turn reopens it
    # (sqlite probe spawn -- the real-phone failure).
    run('sim-run-hi-1', ['run', '-m', 'mock/mock-1', 'hi'], 'hello from mock')
    run('sim-run-hi-2-existing-db', ['run', '-m', 'mock/mock-1', 'hi'],
        'hello from mock')

    if failed:
        print('android sim gate FAILED:', ', '.join(failed))
        return 1
    print('android sim gate: all pass')
    return 0


if __name__ == '__main__':
    sys.exit(main())
