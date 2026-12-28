# Android (Termux arm64)

Phone-first: designed for a small portrait screen plus soft
keyboard; tablets just get a bigger terminal. No APK for now.

Build tutorial (packaged run, Actions build, local Alpine
reproduction, on-phone source build status, real-device
pitfalls): `docs/ANDROID-TERMUX-BUILD.md`.

## Install: one command, zero pkg (Google Play Termux OK)

Normal users should not need F-Droid Termux or any risk
warning. The formal package is musl static-pie with
everything bundled (opencode-fast, sqrequest, sqlite3,
zstd, CA bundle; brotli/zstd decoders linked into
sqrequest). No glibc-repo, no glibc-runner, no patchelf,
no `pkg install` at all:

```sh
tar xzf opencode-fast-android-termux-musl-arm64.tar.gz
cd opencode
./opencode            # extract-and-run from Termux home
# or, to put it on PATH (still zero pkg):
./install.sh && opencode
```

Keep the files in Termux home / `$PREFIX`, not `/sdcard`
(Android W^X blocks exec there). git/rg/ffmpeg are optional
system tools: install them with pkg only if you want those
features; the deps gate only warns. sqlite3 is the only
required dependency and it ships in the package.

DNS: musl reads `/etc/resolv.conf`, which Android lacks.
sqrequest falls back to plain UDP DNS (A+AAAA) against
`$OCC_DNS_SERVERS`, `$PREFIX/etc/resolv.conf` nameservers,
then 1.1.1.1/8.8.8.8 (`OCC_DNS_FALLBACK=1` forces it for
testing). CA anchors: bundled `ca-certificates.crt` beside
the binaries, or `$PREFIX/etc/tls/cert.pem`, or
`SSL_CERT_FILE`.

Recommended Termux extra-keys row (Esc/Ctrl/Tab are not on a
soft keyboard): long-press the keyboard toggle, or set in
`~/.termux/termux.properties`:

```
extra-keys = [['ESC','/','-','HOME','UP','END','PGUP'],['TAB','CTRL','ALT','LEFT','DOWN','RIGHT','PGDN']]
```

## Alternatives (not the main path)

- **proot-distro**: in Play Termux, `pkg install
  proot-distro`, install Debian/Ubuntu, run the plain
  linux-arm64 release inside. Works, but first install is
  hundreds of MB and several steps — a fallback, not the
  product path.
- **serve Web UI**: zero install on the phone — run
  `opencode serve` on a computer/VPS and open it in the
  phone browser. Best for non-technical users who do not
  need a local terminal; needs a reachable host.
- **glibc POC** (`opencode-fast-android-termux-arm64`,
  patchelf + glibc-runner reusing the linux-arm64 asset):
  fastest to test, but needs F-Droid Termux + glibc-repo,
  which ordinary users will not do. Kept only as a POC.

## How it works

CI (`.github/workflows/android.yml`, job `musl-static`)
builds in Alpine arm64: OCaml 4.14.1 + `OCC_STATIC=1`
static-pie linked with lld and `-z norelro`, static
sqlite3 CLI from the amalgamation, static zstd CLI, CA
bundle copied in. The job fails if any bundled binary is
not ET_DYN, lacks a PT_PHDR segment, or has an ELF INTERP,
NEEDED entry, or GNU_RELRO segment, and it runs every
bundled binary through a bionic linker64 launch simulation
(`.github/scripts/bionic-linker-sim.c`).

Play Termux cannot execve files in the app data directory
(SELinux W^X, targetSdk >= 29); termux-exec rewrites execs
to `/system/bin/linker64 <elf>`, so bionic's linker loads
our binaries, not the kernel. Three real-device failures,
all passing the docker direct-exec gate first:
1. GNU ld static-pie (no PT_PHDR): bionic aborts "Could
   not find a PHDR: broken executable?".
2. Static ET_EXEC: bionic rejects "unexpected e_type: 2"
   (Android only accepts PIE).
3. lld static-pie with PT_PHDR: segfault at startup.
   Bionic applies RELATIVE relocations itself and then
   mprotects GNU_RELRO read-only; musl's rcrt1 entry
   re-applies relocations by writing through them, and the
   first write into a locked RELRO page faults (63k such
   targets in opencode-fast). `-z norelro` on every bundled
   binary removes the segment; musl's re-relocation is
   then idempotent. Reproduced locally with the linker
   simulation: RELRO build segfaults, norelro runs.

Child processes get the same treatment in
`Platform.Process.spawn`: on Termux, spawns of app-data
files are rewritten to linker64 explicitly (our musl
process has no termux-exec preload, so direct execve would
be SELinux-denied) — static musl helpers with the bionic
preload stripped, bionic Termux tools (sh/git) and scripts
with `LD_PRELOAD=libtermux-exec.so` ensured. Gate:
native arm64 runner + `termux/termux-docker:aarch64`, same
real-test gate as Windows (serve-stdio, mock hi, shell tool
round, PTY TUI render + input-echo + focus flood + hi
reply, free-model hi) at a phone-shaped 44x24 PTY, with no
pkg-installed deps and `OCC_DNS_FALLBACK=1`. No artifact is
publishable if the gate is red. Real-device proof (SELinux
exec, Play Termux) still needs a phone test; the container
cannot prove it.

NDK/DkML bionic cross-compile and Termux-native builds are
not used (estimated weeks, no benefit over musl-static
here). APK is a separate, much larger project: terminal
emulator + JNI PTY, jniLibs packaging under Android 10+
W^X exec restrictions, signing, Play targetSdk/16 KB
page-size policy and foreground-service background limits.
