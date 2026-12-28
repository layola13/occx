(* Cli round-15 Windows/macOS arms semantics (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Deepens the round-14 registered long tail item "Windows/
   macOS arms transcribed not executable on Linux x64": the
   cfg-gated cli arms are pinned as data plus executable pure
   semantics wherever the arm's decision logic is platform-
   independent (path mapping, URL encoding, cfg predicate
   evaluation, arm availability per target_os, step ordering).
   The genuinely OS-bound effects (codesign, hdiutil,
   powershell.exe, Appx package queries, seatbelt, Windows
   sandbox session spawn) stay as named effect steps in the
   plans; nothing here pretends to execute them on Linux.

   Upstream sources (baseline 52baeae): cli/src/app_cmd.rs,
   cli/src/desktop_app/{mod,mac,windows}.rs, cli/src/main.rs
   (App variant cfg), cli/src/doctor/desktop/platform.rs,
   cli/src/wsl_paths.rs, cli/src/sandbox_setup.rs,
   cli/src/sandbox_uninstall.rs, cli/src/debug_sandbox.rs.
   Credential-shaped constants (signing team identifier) are
   deliberately not transcribed; the verification step is
   named, its requirement string is not.

   Reuse: in-library only -- Codex_cli_dispatch (subcommand
   inventory) for arm naming.  ococ lib/platform.ml checked:
   opencode platform semantics, no codex desktop-app/doctor/
   sandbox wording, nothing carried verbatim per lion
   criterion; no link to ocaml_opencode_lib.  New-write share:
   100% of this module. *)

(* ================================================================ *)
(* 1. cfg predicate evaluation over target_os                       *)
(* ================================================================ *)

type target_os = Os_linux | Os_macos | Os_windows | Os_other of string

let target_os_name = function
  | Os_linux -> "linux"
  | Os_macos -> "macos"
  | Os_windows -> "windows"
  | Os_other name -> name

type cfg_pred =
  | Cfg_target_os of string
  | Cfg_unix
  | Cfg_windows
  | Cfg_any of cfg_pred list
  | Cfg_all of cfg_pred list
  | Cfg_not of cfg_pred

let rec cfg_holds os = function
  | Cfg_target_os name -> target_os_name os = name
  | Cfg_unix -> os <> Os_windows
  | Cfg_windows -> os = Os_windows
  | Cfg_any preds -> List.exists (cfg_holds os) preds
  | Cfg_all preds -> List.for_all (cfg_holds os) preds
  | Cfg_not pred -> not (cfg_holds os pred)

let cfg_macos_or_windows =
  Cfg_any [ Cfg_target_os "macos"; Cfg_target_os "windows" ]

(* ================================================================ *)
(* 2. Platform arm inventory (cli crate cfg surface)                *)
(* ================================================================ *)

type platform_arm = {
  pa_name : string;
  pa_source : string;
  pa_cfg : cfg_pred;
  pa_absent_behaviour : string;
  (* what the user sees where the arm is not compiled *)
}

let platform_arms =
  [
    {
      pa_name = "app (Desktop app open/install)";
      pa_source = "cli/src/main.rs Subcommand::App + app_cmd.rs";
      pa_cfg = cfg_macos_or_windows;
      pa_absent_behaviour =
        "subcommand not in the clap tree: `codex app` is an \
         unrecognised-subcommand error (exit 2), absent from \
         --help";
    };
    {
      pa_name = "desktop_app::mac";
      pa_source = "cli/src/desktop_app/mac.rs";
      pa_cfg = Cfg_target_os "macos";
      pa_absent_behaviour = "module not compiled";
    };
    {
      pa_name = "desktop_app::windows";
      pa_source = "cli/src/desktop_app/windows.rs";
      pa_cfg = Cfg_target_os "windows";
      pa_absent_behaviour = "module not compiled";
    };
    {
      pa_name = "doctor desktop installed_app (macOS)";
      pa_source = "cli/src/doctor/desktop/platform.rs";
      pa_cfg = Cfg_target_os "macos";
      pa_absent_behaviour =
        "installed_app() returns Ok(None); application_running \
         is constantly false";
    };
    {
      pa_name = "doctor desktop installed_app (Windows)";
      pa_source = "cli/src/doctor/desktop/platform.rs";
      pa_cfg = Cfg_target_os "windows";
      pa_absent_behaviour =
        "installed_app() returns Ok(None); application_running \
         is constantly false";
    };
    {
      pa_name = "debug sandbox seatbelt arm";
      pa_source = "cli/src/debug_sandbox.rs (macos)";
      pa_cfg = Cfg_target_os "macos";
      pa_absent_behaviour =
        "other OS arm selected (linux bwrap / windows session)";
    };
    {
      pa_name = "debug sandbox linux arm";
      pa_source = "cli/src/debug_sandbox.rs (linux)";
      pa_cfg = Cfg_target_os "linux";
      pa_absent_behaviour =
        "other OS arm selected (macos seatbelt / windows \
         session)";
    };
    {
      pa_name = "debug sandbox windows session arm";
      pa_source = "cli/src/debug_sandbox.rs (windows)";
      pa_cfg = Cfg_target_os "windows";
      pa_absent_behaviour =
        "other OS arm selected (linux bwrap / macos seatbelt)";
    };
    {
      pa_name = "sandbox setup (elevated)";
      pa_source = "cli/src/sandbox_setup.rs";
      pa_cfg = Cfg_windows;
      pa_absent_behaviour =
        "command parses; run bails: requires --elevated / \
         Windows-only path";
    };
    {
      pa_name = "sandbox uninstall";
      pa_source = "cli/src/sandbox_uninstall.rs";
      pa_cfg = Cfg_windows;
      pa_absent_behaviour =
        "bails: `codex sandbox uninstall` is only supported \
         on Windows";
    };
    {
      pa_name = "wsl path normalisation";
      pa_source = "cli/src/wsl_paths.rs";
      pa_cfg = Cfg_unix;
      pa_absent_behaviour =
        "is_wsl() false off WSL; paths pass through unchanged";
    };
  ]

let arms_available_on os =
  List.filter (fun arm -> cfg_holds os arm.pa_cfg) platform_arms

let app_subcommand_available os = cfg_holds os cfg_macos_or_windows

(* ================================================================ *)
(* 3. app arm: shared entry + per-OS step plans                     *)
(* ================================================================ *)

(* app_cmd::run_app: workspace = canonicalize(path) with
   fallback to the raw path on error (unwrap_or), default path
   ".", --download-url override threaded through.  The cfg
   dispatch is compile-time: exactly one of the two blocks
   exists in a given build, and the Subcommand::App variant
   itself is cfg(any(macos, windows)) so run_app is never
   reachable on Linux. *)
type app_entry = {
  ae_workspace : string;
  ae_download_url_override : string option;
}

let app_entry ~canonicalize ~path ~download_url_override =
  {
    ae_workspace =
      (match canonicalize path with Some p -> p | None -> path);
    ae_download_url_override = download_url_override;
  }

let app_default_path = "."

(* macOS plan (desktop_app/mac.rs run_mac_app_open_or_install):
   search /Applications then ~/Applications, per directory
   ChatGPT.app before Codex.app, bundle identity checked via
   plutil CFBundleIdentifier; found -> stderr "Opening Desktop
   app at {path}..." then verify signature (codesign --verify
   --deep --strict with designated requirement) and
   `open -a {app} codex://threads/new?path=...`; not found ->
   stderr "Desktop app not found; downloading installer...",
   DMG URL by architecture (arm64 vs x64, override wins),
   download (curl), mount (hdiutil attach), copy bundle
   (ditto) into a user applications directory, detach, then
   the same verify+open.  Every progress line is stderr; the
   arm prints nothing to stdout. *)
let mac_app_steps ~found ~apple_silicon ~has_override =
  let open_steps =
    [
      "verify-bundle-signature (codesign)";
      "eprintln Opening workspace {workspace}...";
      "open -a {app} codex://threads/new?path={workspace}";
    ]
  in
  if found then
    "search /Applications, ~/Applications (ChatGPT.app, Codex.app)"
    :: "eprintln Opening Desktop app at {app_path}..." :: open_steps
  else
    [
      "search /Applications, ~/Applications (ChatGPT.app, Codex.app)";
      "eprintln Desktop app not found; downloading installer...";
      (if has_override then "download-url = --download-url override"
       else if apple_silicon then "download-url = arm64 DMG"
       else "download-url = x64 DMG");
      "download DMG (curl) to temp dir";
      "mount DMG (hdiutil attach), parse mount point";
      "copy bundle (ditto) to user applications dir";
      "detach DMG (hdiutil detach)";
      "eprintln Launching Desktop app from {installed_app}...";
    ]
    @ open_steps

(* is_apple_silicon_mac: native aarch64, or Rosetta-translated
   (sysctl.proc_translated), or hw.optional.arm64 -- the two
   sysctl probes make an x86_64 binary under Rosetta still pick
   the arm64 DMG. *)
let is_apple_silicon ~arch ~proc_translated ~hw_optional_arm64 =
  arch = "aarch64" || proc_translated || hw_optional_arm64

let mac_app_search_dirs ~home =
  "/Applications"
  :: (match home with
     | Some home -> [ home ^ "/Applications" ]
     | None -> [])

let mac_app_candidate_names = [ "ChatGPT.app"; "Codex.app" ]

(* Windows plan (desktop_app/windows.rs
   run_windows_app_open_or_install): installed check via
   powershell Get-StartApps AppID pattern; installed -> stderr
   "Opening workspace {display} in the Desktop app..." and
   Start-Process the codex:// URL; not installed -> stderr
   "Desktop app not found; opening Windows installer...", open
   installer URL (override wins); only when opening the
   default installer URL fails AND no override was given, fall
   back to the Microsoft Store web URL; finally stderr "After
   installing the Desktop app, open workspace {display}." and
   exit Ok -- the arm never waits for installation. *)
let windows_app_steps ~installed ~has_override ~installer_open_ok =
  if installed then
    [
      "powershell Get-StartApps AppID check";
      "eprintln Opening workspace {display} in the Desktop app...";
      "Start-Process codex://threads/new?path={workspace}";
    ]
  else
    [
      "powershell Get-StartApps AppID check";
      "eprintln Desktop app not found; opening Windows installer...";
      (if has_override then "Start-Process {--download-url override}"
       else "Start-Process {windows installer URL}");
    ]
    @ (if (not installer_open_ok) && not has_override then
         [ "Start-Process {Microsoft Store web URL} (fallback)" ]
       else [])
    @ [ "eprintln After installing the Desktop app, open workspace {display}." ]

(* ================================================================ *)
(* 4. Executable pure semantics shared by both arms                 *)
(* ================================================================ *)

(* codex_new_thread_url: form_urlencoded path pair.  Encoding
   is application/x-www-form-urlencoded: alphanumerics and
   * - . _ pass through, space becomes +, everything else
   %XX uppercase hex.  The workspace is lossy-UTF8 first. *)
let form_urlencode s =
  let hex = "0123456789ABCDEF" in
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '*' | '-' | '.' | '_' ->
          Buffer.add_char buf c
      | ' ' -> Buffer.add_char buf '+'
      | c ->
          Buffer.add_char buf '%';
          Buffer.add_char buf hex.[Char.code c lsr 4];
          Buffer.add_char buf hex.[Char.code c land 0x0f])
    s;
  Buffer.contents buf

let codex_new_thread_url workspace =
  "codex://threads/new?path=" ^ form_urlencode workspace

(* windows display_workspace_path: strip the extended-length
   prefix for display only (the URL keeps the verbatim path):
   \\?\UNC\server\share -> \\server\share, \\?\C:\... -> C:\...,
   anything else unchanged. *)
let display_workspace_path path =
  let starts prefix =
    String.length path >= String.length prefix
    && String.sub path 0 (String.length prefix) = prefix
  in
  if starts "\\\\?\\UNC\\" then
    "\\\\" ^ String.sub path 8 (String.length path - 8)
  else if starts "\\\\?\\" then
    String.sub path 4 (String.length path - 4)
  else path

(* wsl_paths::win_path_to_wsl, transcribed executable: drive
   letter + ':' + slash/backslash, tail backslashes become
   slashes, empty tail maps to /mnt/{drive} with no trailing
   slash.  Anything else (relative, UNC, unix) is None. *)
let win_path_to_wsl path =
  let n = String.length path in
  if
    n < 3 || path.[1] <> ':'
    || (path.[2] <> '\\' && path.[2] <> '/')
    || not
         ((path.[0] >= 'A' && path.[0] <= 'Z')
         || (path.[0] >= 'a' && path.[0] <= 'z'))
  then None
  else begin
    let drive = Char.lowercase_ascii path.[0] in
    let tail =
      String.map
        (fun c -> if c = '\\' then '/' else c)
        (String.sub path 3 (n - 3))
    in
    if tail = "" then Some (Printf.sprintf "/mnt/%c" drive)
    else Some (Printf.sprintf "/mnt/%c/%s" drive tail)
  end

let normalize_for_wsl ~is_wsl path =
  if not is_wsl then path
  else match win_path_to_wsl path with Some mapped -> mapped | None -> path

(* ================================================================ *)
(* 5. Doctor desktop discovery plans                                *)
(* ================================================================ *)

(* installed_app(): windows -> Appx FindPackagesByPackageFamily
   over the package family, count 0 = not installed (Ok None),
   query failure = DiscoveryError; macos -> bundle search with
   plist identity + build number; other OS -> Ok(None) with no
   probing at all.  application_running: macos compares the
   candidate pid's executable path (proc_pidpath) under
   {bundle}/Contents/MacOS; windows compares the process
   package family (OpenProcess + GetPackageFamilyName,
   two-call sizing dance: ERROR_INSUFFICIENT_BUFFER then
   fill); other OS constantly false.  A pid that fails
   i32 conversion, a dead process, or a non-UTF16 family name
   all collapse to false/None, never an error. *)
type doctor_desktop_plan = {
  dd_discovery : string;
  dd_running_check : string;
  dd_absent : string;
}

let doctor_desktop_plan os =
  match os with
  | Os_windows ->
      {
        dd_discovery =
          "FindPackagesByPackageFamily(PACKAGE_FILTER_HEAD); \
           count=0 -> None; failure -> DiscoveryError";
        dd_running_check =
          "OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION) + \
           GetPackageFamilyName two-call sizing; family \
           equality";
        dd_absent = "check reports desktop app not installed";
      }
  | Os_macos ->
      {
        dd_discovery =
          "bundle search + Info.plist identity/build; failure \
           -> DiscoveryError";
        dd_running_check =
          "proc_pidpath(pid) under {bundle}/Contents/MacOS";
        dd_absent = "check reports desktop app not installed";
      }
  | Os_linux | Os_other _ ->
      {
        dd_discovery = "Ok(None), no probing";
        dd_running_check = "constantly false";
        dd_absent = "desktop check omitted/not-applicable shape";
      }

(* ================================================================ *)
(* 6. Sandbox setup/uninstall + debug-sandbox OS dispatch           *)
(* ================================================================ *)

(* sandbox_setup::run: without --elevated it bails "`codex
   sandbox setup` currently requires --elevated" on every OS;
   the elevated body is the Windows ACL setup (identity
   resolution: --user needs --codex-home, --current-user reads
   the environment, neither is an error).  sandbox_uninstall
   parses everywhere and bails off Windows with "`codex
   sandbox uninstall` is only supported on Windows". *)
let sandbox_setup_gate ~elevated =
  if elevated then Ok ()
  else Error "`codex sandbox setup` currently requires --elevated"

let sandbox_setup_identity_gate ~user ~current_user ~codex_home =
  match (user, current_user, codex_home) with
  | Some _, _, None -> Error "--codex-home is required with --user"
  | Some _, _, Some _ -> Ok "explicit user + codex-home"
  | None, true, _ -> Ok "current user from environment"
  | None, false, _ -> Error "--user or --current-user is required"

let sandbox_uninstall_gate os =
  match os with
  | Os_windows -> Ok ()
  | _ ->
      Error "`codex sandbox uninstall` is only supported on Windows"

(* debug_sandbox OS dispatch: macos seatbelt (sandbox-exec
   profile, denial logger), linux bwrap/landlock+seccomp,
   windows sandbox session spawn with deny-read ACL
   reconciliation (empty deny list would discard persistent
   denies, so the profile's denies are materialised first).
   Exit code is the sandboxed command's exit code on every OS;
   the arm itself only errors before spawn. *)
let debug_sandbox_backend os =
  match os with
  | Os_macos -> "seatbelt (sandbox-exec) + denial logger"
  | Os_linux -> "bwrap + landlock/seccomp"
  | Os_windows -> "windows sandbox session + deny-read ACL reconcile"
  | Os_other name -> "unsupported OS: " ^ name

(* ================================================================ *)
(* 7. Hand-derived platform goldens (upstream test shapes)          *)
(* ================================================================ *)

type platform_golden = {
  pl_case : string;
  pl_expected : string;
  pl_actual : string;
}

let platform_goldens () =
  [
    {
      pl_case = "win_path_to_wsl basic";
      pl_expected = "/mnt/c/Temp/codex.zip";
      pl_actual =
        Option.value (win_path_to_wsl "C:\\Temp\\codex.zip")
          ~default:"<none>";
    };
    {
      pl_case = "win_path_to_wsl forward slashes";
      pl_expected = "/mnt/d/Work/codex.tgz";
      pl_actual =
        Option.value (win_path_to_wsl "D:/Work/codex.tgz")
          ~default:"<none>";
    };
    {
      pl_case = "win_path_to_wsl unix path none";
      pl_expected = "<none>";
      pl_actual =
        Option.value (win_path_to_wsl "/home/user/codex")
          ~default:"<none>";
    };
    {
      pl_case = "win_path_to_wsl drive root";
      pl_expected = "/mnt/c";
      pl_actual =
        Option.value (win_path_to_wsl "C:\\") ~default:"<none>";
    };
    {
      pl_case = "normalize_for_wsl noop off WSL";
      pl_expected = "C:\\Temp\\x";
      pl_actual = normalize_for_wsl ~is_wsl:false "C:\\Temp\\x";
    };
    {
      pl_case = "display_workspace_path extended prefix";
      pl_expected = "C:\\Users\\fcoury\\code\\codex";
      pl_actual =
        display_workspace_path "\\\\?\\C:\\Users\\fcoury\\code\\codex";
    };
    {
      pl_case = "display_workspace_path UNC prefix";
      pl_expected = "\\\\server\\share\\codex";
      pl_actual =
        display_workspace_path "\\\\?\\UNC\\server\\share\\codex";
    };
    {
      pl_case = "codex_new_thread_url windows path";
      pl_expected =
        "codex://threads/new?path=C%3A%5CUsers%5Cakuma%5Crepos%5Ckoba";
      pl_actual = codex_new_thread_url "C:\\Users\\akuma\\repos\\koba";
    };
    {
      pl_case = "app subcommand absent on linux";
      pl_expected = "false";
      pl_actual = string_of_bool (app_subcommand_available Os_linux);
    };
    {
      pl_case = "app subcommand present on macos+windows";
      pl_expected = "true";
      pl_actual =
        string_of_bool
          (app_subcommand_available Os_macos
          && app_subcommand_available Os_windows);
    };
    {
      pl_case = "sandbox uninstall bails off windows";
      pl_expected = "error";
      pl_actual =
        (match sandbox_uninstall_gate Os_linux with
        | Error _ -> "error"
        | Ok () -> "ok");
    };
  ]

let platform_goldens_check () =
  List.map
    (fun g -> (g.pl_case, g.pl_expected = g.pl_actual))
    (platform_goldens ())
