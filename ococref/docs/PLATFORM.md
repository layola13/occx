# Platform interface

All platform conditions in the OCaml layer go through
`lib/platform.ml`. C stubs keep their `_WIN32`/`__APPLE__`/
`__linux__` guards (implementation layer). Pure parameterized
functions (codemode `Path.win32/posix`, release target tables,
permission path shapes) keep their explicit platform argument:
that is original semantics, not host detection. Their host
defaults read `Platform.node_platform`.

| Interface | Covers |
|---|---|
| `Platform.os/arch/node_platform/is_*` | identity incl. Cygwin split, `is_wsl`, `mem_total_kb` |
| `Platform.Paths` | home/data/cache/config/state/tmp/bin/log/repos/db roots |
| `Platform.Which` | PATH/PATHEXT, bundled-exe-dir discovery (Windows/macOS) |
| `Platform.Process` | spawn/fork_detached/kill/kill_tree, pipe+console-safe select, random_bytes, devnull, sockopt timeouts |
| `Platform.Terminal` | raw/console mode, controlling terminal, line CR |
| `Platform.Shell` | shell resolution (pwsh/gitbash/zsh/posix), args/meta |
| `Platform.Deps` | dependency discovery, per-OS package manager (brew/apt/pacman/dnf; Windows bundled, no prompt) |
| `Platform.Ca` | CA anchor policy (env file > system store/bundle; macOS `/etc/ssl/cert.pem`, Windows crypt32 in sqrequest) |
| `Platform.Git` | git executable resolution (macOS `/usr/bin/git` shim dodge) |
| `Platform.Open` | default opener argv (explorer.exe/open/xdg-open) |
| `Platform.Clipboard` | host clipboard write commands + argv shape |
| `Platform.Android` | Termux prefix, real-device vs docker detection, linker64 path; spawn/exec rewrite in `Platform.Process` |

sqrequest is a standalone binary and cannot link the main
library; it mirrors the identity/CSPRNG/CA/timeout contract in
`sqrequest/sq_platform.ml`.

## macOS / Linux arm64

CI (`.github/workflows/macos.yml`, native runners, no
cross-compilation): `macos-15` (arm64) and `ubuntu-24.04-arm`
build with OCaml 4.14.1, run the platform tests, then the same
real-test gate as Windows (`bench/windows_gate.py`: serve-stdio,
mock hi, shell tool round, PTY TUI render + input-echo + hi
reply, free-model hi) before packaging a tarball artifact
(`opencode-fast` + `sqrequest` side by side).

macOS notes: XDG layout under `$HOME` (original behaviour),
`/bin/zsh` shell fallback, system `sqlite3` satisfies the deps
gate, `forkpty` from `<util.h>`/`-lutil`. Not yet done: code
signing/notarization, Intel macOS runner, bundled zstd.

## Focus switching (all platforms)

Mode 1004 focus reporting is enabled on every raw surface
(main TUI, mini, mini-live/plugin frontend) on Linux, macOS,
Linux arm64 and Windows alike. On focus-in the surface
re-asserts mouse/paste/focus DECSET (throttled) and flags a
full repaint; while focus-out is reported the main TUI skips
painting and ticks at idle rate, so no frame debt accumulates
on a hidden terminal to chew through on refocus. The input
decoder queue is O(1) enqueue/dequeue with hover coalescing,
so a motion/drag flood queued while unfocused cannot make
the key behind it wait O(n^2). The gate injects focus out/in
+ hover and drag floods + a resize storm on POSIX PTY and
ConPTY and asserts post-flood echo, idle CPU, and the 1004
re-assert (POSIX).

## Android / Termux

`os` stays Linux (POSIX semantics); Android is a userland
variant detected in `Platform.Android` (Termux `PREFIX` +
`TERMUX_VERSION`, real device via `/system/build.prop` or an
Android kernel release -- termux-docker fakes the prefix but
execve works there, so the rewrite must not fire). Play
Termux cannot execve app-data files (SELinux W^X);
termux-exec rewrites to `/system/bin/linker64 <elf>`, so
every spawn goes through `Platform.Process`
(`spawn`/`create_process[_env]`/`exec_self`), which rewrites
musl-static helpers (strip bionic preload), bionic tools
(ensure `LD_PRELOAD=libtermux-exec.so`) and scripts
(interpreter via linker64) -- no caller spells linker64.
ELF shape is build-time (lld `-static-pie` + PT_PHDR +
`-z norelro`, argv entry stub dropping the linker64-inserted
elf path): `bin/link_flags.ml`, `sqrequest/link_flags.ml`,
`.github/scripts/android-entry.S`, gated in CI by the
bionic-linker simulation (`bench/android_sim_gate.py`).
Package: musl-static arm64, bundled
sqlite3/zstd/sqrequest/CA, zero pkg install. Detail:
`docs/ANDROID.md`. User real-phone verified 2026-12-22
(hi/TUI pass, performance good); merged to main same day.
