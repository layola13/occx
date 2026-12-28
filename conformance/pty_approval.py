#!/usr/bin/env python3
"""PTY verification of the stage-1 hybrid permission popup.

Runs `codex exec` under a real pty against the mock Responses
backend (config approval_policy=untrusted, so exec_command asks),
waits for the codex approval overlay wording, presses 'y' (Once),
and checks the command ran and the turn completed.  Usage:
pty_approval.py BIN CODEX_HOME WORKDIR SQREQUEST
Environment CODEX_HOME config must already point at the mock.
"""
import fcntl
import os
import termios
import pty
import select
import subprocess
import sys
import time

bin_path, codex_home, workdir, sqreq = sys.argv[1:5]
env = dict(os.environ)
env.update({
    "CODEX_HOME": codex_home,
    "OCCX_MOCK_KEY": "test-key",
    "OCCX_SQREQUEST_PATH": sqreq,
    "TERM": "xterm-256color",
})
master, slave = pty.openpty()
def make_controlling_tty():
    os.setsid()
    fcntl.ioctl(slave, termios.TIOCSCTTY, 0)

proc = subprocess.Popen(
    [bin_path, "exec", "-C", workdir, "read greeting"],
    stdin=slave, stdout=slave, stderr=slave, env=env, close_fds=True,
    preexec_fn=make_controlling_tty)
os.close(slave)
out = b""
sent = False
deadline = time.time() + 30
while time.time() < deadline:
    r, _, _ = select.select([master], [], [], 0.5)
    if master in r:
        try:
            chunk = os.read(master, 4096)
        except OSError:
            break
        if not chunk:
            break
        out += chunk
        if not sent and b"Yes, proceed" in out:
            os.write(master, b"y")
            sent = True
    if proc.poll() is not None:
        # drain
        try:
            while True:
                r, _, _ = select.select([master], [], [], 0.2)
                if master not in r:
                    break
                chunk = os.read(master, 4096)
                if not chunk:
                    break
                out += chunk
        except OSError:
            pass
        break
rc = proc.wait(timeout=10)
text = out.decode("utf-8", "replace")
checks = {
    "popup wording": "Would you like to run the following command?" in text,
    "overlay option": "Yes, proceed" in text,
    "always option": "don't ask again" in text,
    "reject option": "No, continue without running it" in text,
    "key sent": sent,
    "turn completed": "Tool round complete" in text,
    "exit 0": rc == 0,
}
for name, ok in checks.items():
    print(("ok - pty approval " if ok else "FAIL - pty approval ") + name)
if not all(checks.values()):
    print(text)
    sys.exit(1)
