# Vendored notty

Source: notty 0.2.3 by David Kaloper Meršinjak
(<https://github.com/pqwy/notty>), ISC license (see `LICENSE.md`),
copied from the installed opam package sources:

- `notty.ml`, `notty.mli` — unmodified
- `no-uucp/*.ml`, `no-uucp/*.mli` — unmodified (the no-uucp build
  variant upstream ships; still depends on the pure-OCaml `uutf`
  package, which builds on mingw)
- `unix/notty_unix.ml`, `unix/notty_unix.mli` — `.mli` unmodified;
  `.ml` carries Win32 guards, all behind `Sys.os_type = "Win32"` so
  POSIX behavior is upstream-identical:
  - console VT input/output mode instead of termios
    (`tcgetattr`/`tcsetattr`)
  - ANSI capability on a Windows console even without `TERM`
  - console-size polling thread in `Term.Winch.add` instead of
    `SIGWINCH`
  - `Term.event`/`Term.pending` poll console input readiness
    (`PeekConsoleInput`, stage 3) in slices instead of blocking
    in `Unix.read`, so a polled resize is delivered without
    waiting for the next key
- `winsize.c` — written for ococ, not upstream code. Upstream's
  `native/winsize.c` includes `<sys/ioctl.h>` unconditionally and
  does not build on Windows/mingw. This stub uses `ioctl(TIOCGWINSZ)`
  on POSIX and `GetConsoleScreenBufferInfo` plus console-mode setup
  (`ENABLE_VIRTUAL_TERMINAL_INPUT` /
  `ENABLE_VIRTUAL_TERMINAL_PROCESSING`, UTF-8 code pages) under
  `_WIN32`, keeping upstream's packed size encoding.

Why vendored: upstream notty 0.2.3 does not build on Windows, and
pinning the notty-community fork fails in CI because its opam package
name is not `notty`. Vendoring keeps one code path on every platform:
`lib/dune` depends on `notty` / `notty.unix` as before, resolved from
this directory by the dune workspace, and `ocaml_opencode.opam` no
longer depends on the `notty` package (only on `uutf`).
