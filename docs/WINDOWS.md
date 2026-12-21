# Windows paths and sqrequest discovery

Scope of this branch slice: `lib/global_paths.ml` (global
directory roots) and sqrequest discovery in `lib/sqrequest.ml`.
Linux/POSIX behavior is unchanged; everything below is gated on
`Sys.os_type = "Win32"` (native Windows OCaml). Cygwin keeps the
POSIX path layout (its home and paths are POSIX-shaped), while
sqrequest candidate ordering already treated Cygwin as Windows
and still does.

## Global paths (`lib/global_paths.ml`)

The record shape, field order (`home data cache config state
tmp bin log repos db`, as in `opencode debug paths`), and the
override variables keep the original `global.ts` shape on every
platform. Only the default roots move:

| field  | win32 default                                             |
|--------|-----------------------------------------------------------|
| home   | `%USERPROFILE%` (Node `os.homedir()`), then `HOMEDRIVE`+`HOMEPATH`, then `HOME` |
| config | `%APPDATA%\opencode` (roaming)                            |
| data   | `%LOCALAPPDATA%\opencode`                                 |
| cache  | `%LOCALAPPDATA%\opencode\cache`                           |
| state  | `%LOCALAPPDATA%\opencode\state`                           |
| tmp    | `%TMP%\opencode`, then `%TEMP%`, then `TMPDIR`, then `%LOCALAPPDATA%\Temp\opencode` |
| bin    | `<cache>\bin`                                             |
| log    | `<data>\log`                                              |
| repos  | `<data>\repos`                                            |
| db     | `<data>\opencode.db`                                      |

Unset `APPDATA`/`LOCALAPPDATA` fall back to the standard
profile layout (`<home>\AppData\Roaming` / `<home>\AppData\Local`).
Cache and state nest under the local app directory so they do
not collide with data, which owns the directory itself (log,
repos, and the database live there, as on POSIX).

Precedence, highest first:

1. `OPENCODE_CONFIG_DIR` (config only, empty value ignored),
   `OPENCODE_DB` (db only, `:memory:` kept, empty value resolves
   to the data directory), `OPENCODE_TEST_HOME` (reported home
   only; roots still resolve from the real home).
2. Explicit `XDG_DATA_HOME` / `XDG_CACHE_HOME` /
   `XDG_CONFIG_HOME` / `XDG_STATE_HOME` (empty value ignored):
   a Windows user who already has an XDG layout keeps it.
3. The APPDATA/LOCALAPPDATA defaults above.

Win32 paths are joined with backslashes (`path.win32.join`
shape). `OPENCODE_DB` resolution follows `path.win32.resolve`:
drive-absolute (`C:\...`, `C:/...`) and UNC
(`\\server\share\...`) values win, root-relative values
(`\...`) keep the data directory's drive/share, `.`/`..`
collapse without escaping the root. One known approximation:
a drive-relative value (`C:foo`) on a different drive than the
data directory resolves against that drive's root, because
Node's per-drive cwd is not tracked here.

`Global_paths.of_env_for ~os_type env` is the pure entry point
(`of_env` passes `Sys.os_type`), so the win32 layout is
testable on Linux.

## sqrequest discovery (`lib/sqrequest.ml`)

Discovery order is unchanged: `$OPENCODE_SQREQUEST`, next to
the executable, `PATH`, then fallback directories (cwd, home
bin dirs, config/cache dirs). Win32 specifics:

- Candidate names, host OS first: `sqrequest`,
  `sqrequest-windows-x64.exe`, `sqrequest-windows-arm64.exe`,
  `sqrequest-win32-x64.exe`, `sqrequest-win32-arm64.exe`,
  `sqrequest.exe`, then the other-OS asset names, then any
  other `sqrequest-*.exe` in the directory (generic scan,
  case-insensitive prefix). Keeping the downloaded asset name
  (`sqrequest-windows-x64.exe`) next to the executable works
  without renaming, as on Linux.
- Only `.exe` candidates count as executable on win32
  (`Unix.access X_OK` there only proves existence), so a stray
  extensionless or Linux binary named `sqrequest` never shadows
  `sqrequest.exe`, and non-`.exe` files are not reported as
  "found but not executable" (there is no chmod fix on Windows).
- `PATH` splits on `;`, not `:` (a `:` split shreds drive
  letters). Backslash `argv0`/`Sys.executable_name` values
  (`.\occ.exe`, `bin\occ.exe`, `C:\...\occ.exe`, UNC) resolve
  lexically to their directory; a bare name resolves through
  `PATH` with or without its `.exe`.
- `OPENCODE_SQREQUEST` accepts backslash paths, and a bare
  name (`OPENCODE_SQREQUEST=sqrequest`) also tries
  `sqrequest.exe` on `PATH`.
- Fallback directories read the home from `USERPROFILE`
  (falling back to `HOME`) and add `%APPDATA%\opencode`,
  `%LOCALAPPDATA%\opencode\cache\bin`,
  `%LOCALAPPDATA%\opencode\bin`, and `%LOCALAPPDATA%\opencode`
  — the global-paths roots above. The discovery cache key
  includes `USERPROFILE`/`APPDATA`/`LOCALAPPDATA`.
- The missing-sqrequest error names the Windows asset
  (`sqrequest-windows-x64.exe`), joins searched `PATH`
  directories with `;`, and the loud spawn-failure fallback
  name is `sqrequest.exe`.

`Sqrequest.candidate_names_for`, `path_dirs_for`,
`generic_candidate_name_for`, `exe_dirs_of_for`,
`extra_search_dirs_of_for`, and `missing_message_of_for` take
`~os_type` explicitly (and `exe_dir_of` an optional one) so
win32 behavior is testable on Linux; the existing entry
points keep their signatures and Linux results.

## Install (special package)

Download `special-opencode-fast-windows-x64.zip`, unzip anywhere,
run `opencode-fast.exe`. No installer, no PATH setup required.

Bundled dependencies (chosen for zero user setup): `sqlite3.exe`
(required, session/credential DB) and `zstd.exe` (optional,
request compression with plain fallback) ship inside the zip next
to `opencode-fast.exe`, together with `sqrequest.exe` (required
for free models). Users do not need winget/choco. The exe is not
code-signed yet, so SmartScreen may warn on first run
("More info" -> "Run anyway").

## Not covered here

- No Windows build or CI run yet: this slice was verified by
  Linux build/tests plus pure win32-shape checks, not on a
  Windows machine. The TUI/PTY, shell selection, process
  spawning, and installer/release packaging for Windows are
  separate work.
- Whether the upstream original keeps an XDG layout on Windows
  instead of APPDATA/LOCALAPPDATA roots should be re-checked
  against `global.ts` before a Windows release ships; the
  explicit-XDG-wins rule above keeps both layouts reachable,
  but the default decides where existing Windows users' data
  is found.

## Stage 2: process spawning (fork removal)

`Unix.fork` does not exist on Windows, so all 22 fork+exec sites
now go through `lib/spawn.ml`: Unix keeps the exact
fork+dup2+exec shape (exec failure exits 127), Windows uses
`Unix.create_process_env` (exec failure raises `Unix.Unix_error`
in the parent; callers convert to their historical failure
shape). Per-child cwd on Windows is a parent chdir under a lock
for the duration of the spawn. `Spawn.select` is the pipe-safe
readiness poll (Windows `Unix.select` only works on sockets;
pipes are polled with PeekNamedPipe in `lib/spawn_stubs.c`), and
`/dev/null` opens go through `Spawn.devnull_path` (`NUL`).
Shell commands run via `COMSPEC`/`cmd.exe /c` on Windows.
Still stage 3/4: TUI Console VT on real hardware, ConPTY,
PowerShell shell execution, process-group kill.
