# Android (Termux arm64)

Phone-first: designed for a small portrait screen plus soft
keyboard; tablets just get a bigger terminal. No APK for now.

## Install (Termux from F-Droid/GitHub, not the Play build)

```sh
pkg install glibc-repo
pkg install glibc sqlite zstd git ca-certificates
tar xzf opencode-fast-android-termux-arm64.tar.gz
cd opencode
./opencode
```

Recommended Termux extra-keys row (Esc/Ctrl/Tab are not on a
soft keyboard): long-press the keyboard toggle, or set in
`~/.termux/termux.properties`:

```
extra-keys = [['ESC','/','-','HOME','UP','END','PGUP'],['TAB','CTRL','ALT','LEFT','DOWN','RIGHT','PGDN']]
```

## How it works (simplest route, no recompilation)

The published `linux-arm64` binaries only need
`libc.so.6`/`libm.so.6`/`ld-linux-aarch64.so.1`. CI
(`.github/workflows/android.yml`) reuses that release asset,
`patchelf`s the ELF interpreter to Termux's glibc loader
(`$PREFIX/glibc/lib/ld-linux-aarch64.so.1`, from the
`glibc-repo` + `glibc` packages) and ships a wrapper that
unsets Termux's bionic `LD_PRELOAD`/`LD_LIBRARY_PATH` before
exec. Children (sqlite3, git, bash) stay native Termux
bionic programs found via PATH.

Gate: native arm64 runner + `termux/termux-docker:aarch64`,
same real-test gate as Windows (serve-stdio, mock hi, shell
tool round, PTY TUI render + input-echo + focus flood + hi
reply, free-model hi) at a phone-shaped 44x24 PTY. No
artifact is publishable if the gate is red.

Fallbacks if this route fails on device: musl-static arm64
relink (Alpine OCaml, full CI rebuild, static binary runs
anywhere), then NDK/DkML bionic cross-compile. APK is a
separate, much larger project: terminal emulator + JNI PTY,
jniLibs packaging under Android 10+ W^X exec restrictions,
signing, Play targetSdk/16 KB page-size policy and
foreground-service background limits.
