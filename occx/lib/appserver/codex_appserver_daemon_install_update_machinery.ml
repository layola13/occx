(* Daemon install/update machinery semantics (T8 appserver): the
   managed-install resolution, CLI package preparation, scheduled
   and manual update loop, legacy migration, release pruning,
   installer lock, background-command environment preservation and
   bounded stderr log of app-server-daemon, which earlier rounds
   registered only as lifecycle decisions.  Every item is an
   executable pure fold / decision function / ordered plan:
   nothing downloads an installer, spawns a daemon or updater,
   takes a lock, or runs a login/dialogue flow (12h hard rule to
   2026-12-24 07:36 CST); live execution and differential
   execution stay deferred past the hard rule.  All 1:1 first,
   masking later (user rule): upstream constants, environment
   names and error wordings in scope are copied verbatim below;
   no credential value exists in this surface, so none is
   registered.

   Upstream (openai/codex 52baeae):
   - Managed_install  app-server-daemon/src/managed_install.rs
                      (291 lines: package_root, managed_codex_bin,
                      is_stable_standalone_release, support probes,
                      ExecutableIdentity, parse_codex_version)
   - Prepare_install  prepare_install.rs (635) +
                      prepare_install_windows.rs (228)
   - Update_loop      update_loop.rs (1,041: CliUpdate,
                      request_background_update_check, run_with_http,
                      update_once, run_installer_script,
                      cancel_installer, fetch_installer_script)
   - Manual_update    manual_update.rs (293)
   - Migration        migration.rs (192)
   - Release_pruning  release_pruning.rs (251)
   - Install_lock     install_lock.rs (143)
   - Background_command background_command.rs (92)
   - Stderr_log       backend/stderr_log.rs (231) +
                      backend/windows.rs (327) elevation/job arms
   - Differential_scan scan registry extension mirrored in
                      COVERAGE.md; registration only
   - Precision        constants + ordering corners

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry); Codex_appserver_thread_daemon_remote string
   helpers.  ococ has no managed daemon package or updater, so
   those bodies are new writes over the reused wire/error
   shapes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let trim = H.trim
let starts_with = H.starts_with
let ends_with = H.ends_with
let contains_sub = H.contains_sub
let join_path = H.join_path
let basename = H.basename
let dedupe_preserve = H.dedupe_preserve

(* Shared result vocabulary: upstream anyhow errors travel as the
   verbatim message string; io kinds that change control flow are
   named explicitly where the decision depends on them. *)
type io_kind =
  | Not_found
  | Connection_refused
  | Permission_denied
  | Would_block
  | Already_exists
  | Interrupted
  | Other_io

let io_kind_wire = function
  | Not_found -> "NotFound"
  | Connection_refused -> "ConnectionRefused"
  | Permission_denied -> "PermissionDenied"
  | Would_block -> "WouldBlock"
  | Already_exists -> "AlreadyExists"
  | Interrupted -> "Interrupted"
  | Other_io -> "Other"

(* ---------------------------------------------------------------- *)
(* Managed_install: package root, binary, stable release, identity.  *)
(* ---------------------------------------------------------------- *)

module Managed_install = struct
  (* package_root presence probe: symlink_metadata error other than
     NotFound still counts as present. *)
  let present = function
    | `Exists -> true
    | `Error Not_found -> false
    | `Error _ -> true

  type root_inputs = {
    dedicated_current : [ `Exists | `Error of io_kind ];
    daemon_pid : [ `Exists | `Error of io_kind ];
    daemon_update_pid : [ `Exists | `Error of io_kind ];
    legacy_pid : [ `Exists | `Error of io_kind ];
    legacy_update_pid : [ `Exists | `Error of io_kind ];
    standalone_current : [ `Exists | `Error of io_kind ];
    daemon_stderr_log : [ `Exists | `Error of io_kind ];
    daemon_updater_stderr_log : [ `Exists | `Error of io_kind ];
    app_server_stderr_log : [ `Exists | `Error of io_kind ];
    app_server_updater_stderr_log : [ `Exists | `Error of io_kind ];
  }

  type package_layout = Dedicated_daemon | Legacy_standalone

  let layout_root_name = function
    | Dedicated_daemon -> "packages/app-server-daemon"
    | Legacy_standalone -> "packages/standalone"

  (* New daemons own their packages regardless of how the calling
     CLI was installed; legacy logs identify a stopped standalone
     daemon only while its selection exists.  Dedicated wins on
     current or either dedicated pid file; standalone needs a
     legacy pid file, or current plus no dedicated stderr logs
     plus at least one legacy stderr log; otherwise dedicated. *)
  let package_root (i : root_inputs) =
    if
      present i.dedicated_current || present i.daemon_pid
      || present i.daemon_update_pid
    then Dedicated_daemon
    else if
      present i.legacy_pid || present i.legacy_update_pid
      || (present i.standalone_current
          && not (present i.daemon_stderr_log)
          && not (present i.daemon_updater_stderr_log)
          && (present i.app_server_stderr_log
              || present i.app_server_updater_stderr_log))
    then Legacy_standalone
    else Dedicated_daemon

  let package_root_path ~codex_home i =
    join_path codex_home (layout_root_name (package_root i))

  let managed_codex_file_name ~windows =
    if windows then "codex.exe" else "codex"

  (* Resolve both packaged and legacy binaries without requiring a
     valid install: packaged current/bin/<name> wins when it is a
     file, or when legacy is not a file and (windows or the root
     is the dedicated daemon root); otherwise legacy
     current/<name>. *)
  let managed_codex_bin ~codex_home ~windows ~packaged_is_file
      ~legacy_is_file inputs =
    let root = package_root_path ~codex_home inputs in
    let current = join_path root "current" in
    let name = managed_codex_file_name ~windows in
    let packaged = join_path (join_path current "bin") name in
    let legacy = join_path current name in
    if
      packaged_is_file
      || ((not legacy_is_file)
          && (windows || ends_with "app-server-daemon" root))
    then packaged
    else legacy

  let release_targets =
    [ "aarch64-apple-darwin"; "x86_64-apple-darwin";
      "aarch64-unknown-linux-gnu"; "x86_64-unknown-linux-gnu";
      "aarch64-unknown-linux-musl"; "x86_64-unknown-linux-musl";
      "aarch64-pc-windows-msvc"; "x86_64-pc-windows-msvc" ]

  let strip_suffix suffix s =
    let n = String.length s and m = String.length suffix in
    if n >= m && String.sub s (n - m) m = suffix then
      Some (String.sub s 0 (n - m))
    else None

  (* Version part of a release name: strip "-<target>" for the
     first matching target, then exactly three non-empty all-digit
     dot components. *)
  let release_version release_name =
    let rec find = function
      | [] -> None
      | target :: rest -> (
          match strip_suffix ("-" ^ target) release_name with
          | Some version -> Some version
          | None -> find rest)
    in
    match find release_targets with
    | None -> None
    | Some version ->
        let parts = String.split_on_char '.' version in
        let digit c = c >= '0' && c <= '9' in
        let component_ok p =
          p <> ""
          &&
          let rec all i =
            i >= String.length p || (digit p.[i] && all (i + 1))
          in
          all 0
        in
        if List.length parts = 3 && List.for_all component_ok parts
        then Some version
        else None

  (* Only latest-channel stable releases may run the public
     latest-version updater.  GNU packages seeding the standalone
     directory retain legacy eligibility (not stable here); the
     auto-update-version file must equal the release name exactly
     (no trimming), and the canonical binary must live under the
     canonical release. *)
  let is_stable_standalone_release ~root_is_standalone
      ~release_parent_is_releases ~release_name ~auto_update_version
      ~bin_under_release =
    if not release_parent_is_releases then false
    else if root_is_standalone && ends_with "-gnu" release_name then
      false
    else
      match release_version release_name with
      | None -> false
      | Some _ ->
          auto_update_version = Some release_name && bin_under_release

  (* Support probe: run "<bin> app-server daemon <args...>" with
     null stdio, kill-on-drop, 5s timeout; success status only.
     Older managed binaries can serve requests without owning an
     updater, hence pid-update-loop --help as the capability. *)
  let support_probe_timeout_secs = 5
  let update_loop_probe_args = [ "pid-update-loop"; "--help" ]
  let migration_probe_args =
    [ "pid-update-loop"; "--check-package-ownership" ]

  let probe_argv ~codex_bin args =
    codex_bin :: "app-server" :: "daemon" :: args

  let probe_supported ~timed_out ~exit_success =
    (not timed_out) && exit_success

  let resolved_managed_codex_bin_error path =
    "failed to resolve managed Codex binary " ^ path

  (* managed_codex_version: "<bin> --version", kill-on-drop;
     failures keep the three distinct contexts below. *)
  let version_argv codex_bin = [ codex_bin; "--version" ]

  let version_invoke_error path =
    "failed to invoke managed Codex binary " ^ path

  let version_status_error path status =
    "managed Codex binary " ^ path ^ " exited with status " ^ status

  let version_utf8_error path =
    "managed Codex version was not utf-8: " ^ path

  (* parse_codex_version: second whitespace token, non-empty. *)
  let parse_codex_version output =
    let tokens =
      String.split_on_char ' ' output
      |> List.concat_map (String.split_on_char '\t')
      |> List.concat_map (String.split_on_char '\n')
      |> List.filter (fun t -> t <> "")
    in
    match tokens with
    | _ :: version :: _ when version <> "" -> Ok version
    | _ -> Error "managed Codex version output was malformed"

  (* ExecutableIdentity: blake3 digest (32 bytes) plus optional
     path_digest distinguishing release generations whose bytes
     are identical; same_contents compares digest only, equality
     compares both.  Serialized path_digest is skipped when None
     and defaults to None. *)
  type executable_identity = {
    digest : string;
    path_digest : string option;
  }

  let identity_fields = [ "digest"; "path_digest" ]
  let digest_bytes = 32

  let same_contents a b = a.digest = b.digest
  let identity_equal a b = a = b

  let identity_json id =
    let base = [ ("digest", J.str id.digest) ] in
    match id.path_digest with
    | None -> J.obj base
    | Some p -> J.obj (base @ [ ("path_digest", J.str p) ])

  (* executable_identity runs on spawn_blocking (debug binaries can
     be hundreds of MB): canonicalize-or-original path, stream the
     digest, then attach path_digest of the canonical path; task
     failure context is pinned. *)
  let identity_task_error = "executable identity task failed"
  let identity_read_error path = "failed to read executable " ^ path

  (* Parallel hashing only on macos/aarch64: workers =
     min(available_parallelism, 4); single worker, non-file, or
     file below 8MiB falls back to the streaming reader; rayon
     pool build failure also falls back; Interrupted reads retry. *)
  let parallel_hash_buffer_bytes = 8 * 1024 * 1024
  let parallel_hash_max_workers = 4

  let parallel_hash_decision ~macos_arm64 ~workers ~is_file ~len =
    if not macos_arm64 then `Streaming_reader
    else
      let workers = min workers parallel_hash_max_workers in
      if workers <= 1 || not is_file || len < parallel_hash_buffer_bytes
      then `Streaming_reader
      else `Parallel workers

  (* path_digest: blake3 over unix OsStr bytes, or windows UTF-16
     little-endian units. *)
  let path_digest_input ~windows path =
    if windows then `Utf16_le_units path else `Os_str_bytes path
end

(* ---------------------------------------------------------------- *)
(* Prepare_install: CLI package staging, validation, selection.      *)
(* ---------------------------------------------------------------- *)

module Prepare_install = struct
  (* InstallRequest fields, declaration order: the complete CLI
     package offered for a daemon installation. *)
  let install_request_fields =
    [ "source"; "version"; "destination"; "installed_version";
      "restart_required" ]

  type install_mode = Missing | Replace

  let install_mode_wire = function
    | Missing -> "Missing"
    | Replace -> "Replace"

  (* prepare (Missing) runs while the caller holds the operation
     lock and always confirms; update_from_cli (Replace) checks
     platform, windows elevation, update policy, then confirms;
     cancel returns None without changing the installation. *)
  let update_from_cli_plan =
    [ "ensure_supported_platform";
      "windows: ensure_not_elevated";
      "Daemon::from_environment";
      "update_policy::ensure_allowed";
      "load_settings";
      "prepare_from_package(Replace, confirm)";
      "cancel -> None";
      "probe running version (best effort)";
      "UpdateOutput{Updated, pinned message}" ]

  let pinned_message =
    "The CLI package is selected and pinned. Run `codex \
     app-server daemon update` to return to production updates."

  let prepare_missing_short_circuit ~previous_root_is_dedicated
      ~backend_running ~probe_ok ~current_present
      ~ensure_bin_ok =
    (* Missing mode preserves existing selections: a legacy root, a
       running backend, or a probing socket means nothing to do;
       an existing current only needs the binary ensured. *)
    if
      (not previous_root_is_dedicated) || backend_running || probe_ok
    then `Done_true
    else if current_present then
      if ensure_bin_ok then `Done_true else `Ensure_bin_error
    else `Proceed

  let guard_wordings =
    [ ("settings_home", "daemon settings path has no Codex home");
      ("package_location_changed",
       "daemon package location changed; retry the command");
      ("unmanaged_running",
       "app server is running but is not managed by codex \
        app-server daemon");
      ("repair_running",
       "stop the daemon with `codex app-server daemon stop` before \
        repairing its package");
      ("selection_changed",
       "daemon selection changed; retry the command");
      ("no_package",
       "this CLI has no complete local package; install a packaged \
        Codex CLI or use the standalone installer");
      ("home_inside_source",
       "CODEX_HOME must be outside the source CLI package");
      ("platform_mismatch",
       "the CLI package does not match this platform or executable");
      ("package_changed",
       "the CLI package changed while preparing the daemon or \
        differs from the running executable");
      ("version_mismatch",
       "the CLI package version does not match its executable");
      ("existing_release_differs",
       "an existing daemon release has different contents; \
        refusing to overwrite it");
      ("selection_awaiting",
       "daemon selection changed while awaiting confirmation; \
        retry the command");
      ("running_state_awaiting",
       "daemon running state changed while awaiting confirmation; \
        retry the command");
      ("both_must_stop",
       "the daemon or updater is starting or running; both must be \
        stopped before repairing the package");
      ("selection_socket_preparing",
       "daemon selection or socket ownership changed while \
        preparing its package; retry the command");
      ("location_socket_preparing",
       "daemon package location or socket ownership changed while \
        preparing its package; retry the command");
      ("selected_start_failed",
       "daemon package selected but could not start; retry with \
        `codex app-server daemon start`") ]

  let incomplete_selection_error current =
    "cannot replace " ^ current
    ^ "; move the incomplete selection aside before retrying"

  let cannot_verify_pid_error path =
    "cannot verify daemon PID file " ^ path

  (* Order inside prepare_from_package: home/root resolution,
     Missing short-circuit, create root + recheck root, backend vs
     probe, selection snapshot (canonical release + raw link +
     installed flag, so two dangling selections differ), repair
     guards, source/manifest/target/entrypoint validation,
     running identity, confirm (Replace) or diagnostic (Missing),
     operation lock (Replace only) + policy + settings reload,
     install lock, rechecks, stage + tree digest + manifest bytes
     + staged exe digest vs running identity, WinGet rewrite,
     validate staged package, binary version, release naming,
     repair pid-namespace checks, publish or reuse release,
     follows-latest, stop updater/backend (Replace+installed)
     with restore-on-failure, marker, current selection +
     record_selection (warn only), restart backend, prune (debug
     only). *)
  let prepare_plan =
    [ "resolve home, previous_root, dedicated root";
      "ensure managed bin under previous_root";
      "Missing short-circuit";
      "create_dir_all root; recheck package_root";
      "backend running or probe must fail";
      "snapshot selection: canonical, link, installed";
      "repair guards when not installed";
      "source package required; CODEX_HOME outside source";
      "read codex-package.json manifest";
      "platform_target; entrypoint or WinGet layout";
      "validate_package(source)";
      "running executable identity";
      "Replace: confirm InstallRequest; Missing: diagnostic";
      "Replace: operation lock, policy, reload settings";
      "acquire_install_lock(root)";
      "recheck root, selection, running state";
      "stage under releases/.staging.*";
      "package_tree copy + digest; rehash source; manifest bytes";
      "staged exe digest equals running identity digest";
      "WinGet: move exe/host, voice checksum key, manifest entry";
      "validate_package(stage)";
      "staged binary version; stable must match manifest";
      "release name: version-target or local-digest-target";
      "not installed: both pid namespaces stopped, probe fails";
      "publish release or verify existing tree digest";
      "follows_latest marker decision";
      "Replace+installed: stop updater, discard recovery, stop";
      "auto-update-version marker write or remove";
      "select current; record_selection warn-only";
      "restart backend and wait ready";
      "release_pruning::prune debug-only" ]

  let installing_diagnostic ~version ~root =
    "Installing daemon from CLI version " ^ version ^ " into " ^ root
    ^ "..."

  (* Confirmation request: installed_version is a 5s-timeout
     best-effort version probe of the selected binary;
     restart_required is backend presence. *)
  let confirm_installed_version_timeout_secs = 5

  (* WinGet detection: windows, layoutVersion == 1, entrypoint
     "codex-<target>.exe".  Rewrite moves the exe and
     codex-code-mode-host.exe under bin/, renames the voice
     manifest sha256 key, rewrites manifest entrypoint pretty,
     then rehashes the final tree. *)
  let winget_layout ~windows ~layout_version ~entrypoint ~target =
    windows && layout_version = 1
    && entrypoint = "codex-" ^ target ^ ".exe"

  let winget_moves ~target =
    [ ("codex-" ^ target ^ ".exe", "bin/codex.exe");
      ("codex-code-mode-host.exe", "bin/codex-code-mode-host.exe") ]

  let winget_voice_manifest = "codex-resources/voice/manifest.json"
  let winget_voice_errors =
    [ "invalid WinGet voice manifest checksums";
      "WinGet voice manifest is missing the CLI checksum" ]

  (* Staged exe path: macos CodexCLI.app bundle wins when present. *)
  let staged_exe ~macos ~app_bundle_present ~source_entrypoint =
    if macos && app_bundle_present then
      "CodexCLI.app/Contents/MacOS/codex"
    else source_entrypoint

  (* stable_version: semver parse, no prerelease, no build, not
     0.0.0. *)
  let stable_version value =
    let parts = String.split_on_char '.' value in
    match parts with
    | [ major; minor; patch ] ->
        let digits s =
          s <> ""
          &&
          let rec all i =
            i >= String.length s
            || ((s.[i] >= '0' && s.[i] <= '9') && all (i + 1))
          in
          all 0
        in
        if
          digits major && digits minor && digits patch
          && not (major = "0" && minor = "0" && patch = "0")
        then Some value
        else None
    | _ -> None

  (* Release naming: stable+Missing keeps "<version>-<target>"
     (latest channel); everything else is pinned
     "local-<tree-digest>-<target>".  A Replace target directory
     that lost its executable is kept intact and the name is
     rehashed: local-<blake3(name)>-<target>, repeatedly. *)
  let release_name ~stable ~mode ~version ~digest ~target =
    if stable && mode = Missing then version ^ "-" ^ target
    else "local-" ^ digest ^ "-" ^ target

  let alternate_release_name ~name_digest ~target =
    "local-" ^ name_digest ^ "-" ^ target

  (* follows_latest: Missing + stable + (standalone current is not
     the source, or standalone auto-update-version equals the
     source directory name). *)
  let follows_latest ~mode ~stable ~standalone_current_is_source
      ~standalone_marker_is_source_name =
    mode = Missing && stable
    && ((not standalone_current_is_source)
        || standalone_marker_is_source_name)

  (* package_tree: hash the complete tree and optionally copy the
     same bytes.  Stack walk (entries sorted, pushed, popped, so
     reverse-sorted visit order); the unix "codex" -> "bin/codex"
     alias is skipped; escaping links and directory links are
     rejected; relative file links materialize through canonical
     containment.  Hash input per entry: relative path bytes, NUL,
     then "directory", or "file" + blake3 digest + unix mode&0o777
     little-endian.  Digest reuse only for a private staging
     directory (destination None with a populated map). *)
  let package_tree_errors =
    [ "package link escapes its root";
      "package contains a directory link";
      "package contains an unsupported file" ]

  let package_tree_alias_skipped ~unix ~relative ~link_target =
    unix && relative = "codex" && link_target = Some "bin/codex"

  let package_tree_hash_step ~relative ~kind =
    relative ^ "\000" ^ kind

  let package_tree_digest_reuse ~destination_is_none ~cached =
    destination_is_none && cached

  (* validate_package: required files in order; unix non-manifest
     files must have any execute bit. *)
  let required_package_files ~windows ~linux ~entrypoint =
    let host =
      if windows then "bin/codex-code-mode-host.exe"
      else "bin/codex-code-mode-host"
    in
    let base =
      [ "codex-package.json"; entrypoint; host;
        (if windows then "codex-path/rg.exe" else "codex-path/rg") ]
    in
    if windows then
      base
      @ [ "codex-resources/codex-command-runner.exe";
          "codex-resources/codex-windows-sandbox-setup.exe" ]
    else if linux then base @ [ "codex-resources/bwrap" ]
    else base

  let missing_package_file_error name =
    "local Codex package is missing " ^ name
    ^ "; reinstall the CLI or use the standalone installer"

  let non_executable_package_file_error name =
    "local Codex package file " ^ name
    ^ " is not executable; reinstall the CLI or use the standalone \
       installer"

  let platform_target ~os ~arch ~gnu_env =
    match (os, arch) with
    | "macos", "aarch64" -> Ok "aarch64-apple-darwin"
    | "macos", "x86_64" -> Ok "x86_64-apple-darwin"
    | "linux", "aarch64" ->
        Ok
          (if gnu_env then "aarch64-unknown-linux-gnu"
           else "aarch64-unknown-linux-musl")
    | "linux", "x86_64" ->
        Ok
          (if gnu_env then "x86_64-unknown-linux-gnu"
           else "x86_64-unknown-linux-musl")
    | "windows", "aarch64" -> Ok "aarch64-pc-windows-msvc"
    | "windows", "x86_64" -> Ok "x86_64-pc-windows-msvc"
    | _ ->
        Error
          ("unsupported packaged daemon platform " ^ os ^ "/" ^ arch)

  (* Windows staging (prepare_install_windows.rs): publish_release
     copies through a same-directory temporary then renames,
     validate_selection rejects reparse-point current/releases,
     select_release replaces the current junction only after the
     target validates; failures keep the previous selection. *)
  let windows_publish_plan =
    [ "validate_selection(root)";
      "publish_release: temp sibling copy";
      "rename temp into release";
      "select_release: junction swap after validation" ]
end

(* ---------------------------------------------------------------- *)
(* Update_loop: CliUpdate, background check, scheduled loop,         *)
(* installer script execution and cancellation.                      *)
(* ---------------------------------------------------------------- *)

module Update_loop = struct
  type trigger = Scheduled | Cli | Manual | Restore_production of string

  let trigger_wire = function
    | Scheduled -> "Scheduled"
    | Cli -> "Cli"
    | Manual -> "Manual"
    | Restore_production _ -> "RestoreProduction"

  type control = Continue | Stop

  let control_wire = function Continue -> "Continue" | Stop -> "Stop"

  (* CliUpdate::pending: environment daemon resolution NotFound is
     None (not an error); allowed() gate; platform support;
     windows elevated prints the skip line and returns None. *)
  let cli_pending_plan =
    [ "Daemon::from_environment (NotFound -> None)";
      "CliUpdate::allowed";
      "ensure_supported_platform";
      "windows elevated -> eprintln skip, None";
      "Some(CliUpdate)" ]

  let elevated_skip_line =
    "Skipping the background server update. Run it from a \
     non-elevated terminal."

  (* allowed(): not stable + not managed release is silent false;
     otherwise the first failing reason is diagnosed.  Order:
     stable/managed, auto_update_enabled, update policy. *)
  let cli_allowed ~stable ~managed_release ~auto_update_enabled
      ~policy_allowed =
    if not stable then
      if not managed_release then `Silent_false
      else
        `Diagnosed_false
          "the installed version is pinned or outside the stable \
           channel"
    else if not auto_update_enabled then
      `Diagnosed_false "automatic updates are disabled"
    else if not policy_allowed then
      `Diagnosed_false "managed policy disables updates"
    else `Allowed

  let cli_skip_diagnostic reason =
    "Skipping the background server update because " ^ reason ^ "."

  (* CliUpdate::run maps the CliUpdateSkipped sentinel to None;
     real failures propagate.  Display is pinned. *)
  let cli_update_skipped_display = "daemon update skipped"

  let cli_run_outcome = function
    | `Skipped -> `None
    | `Updated output -> `Some output
    | `Failed message -> `Error message

  (* run_with_http: legacy pid file goes to migration; otherwise
     operation lock, installation identity recheck, ensure_allowed
     (Cli), then the manual installer locally because the manual
     socket can restore pins. *)
  let cli_run_plan ~legacy_pid_file =
    if legacy_pid_file then [ "migration::run(Cli)" ]
    else
      [ "acquire_operation_lock";
        "current_installation pid_file identity";
        "ensure_allowed(Cli)";
        "manual_update::run(foreground_cancellation, Cli)" ]

  let installation_changed_error =
    "daemon installation changed during the update"

  (* request_manual_update: legacy pid file + supported goes to
     migration (Manual); otherwise the socket request path. *)
  let manual_entry ~legacy_pid_file ~supported =
    if legacy_pid_file && supported then `Migration_manual
    else `Socket_request

  (* Same frame length as "update\n"; older workers discard
     unknown requests. *)
  let check_request = "check?\n"
  let update_request = "update\n"
  let request_frame_bytes = 7

  (* request_background_update_check: ensure the managed updater
     is running and ask it to advance its first scheduled check.
     Shutdown cancels waits but lets an in-progress launch finish
     publishing its PID.  30s deadline, biased select shutdown /
     deadline / operation lock; settings + stable + running
     backend gates; launch at most once and only when no worker
     (including one-shot manual) is starting or running; after a
     launch the deadline resets to 30s; connect NotFound /
     ConnectionRefused retries with delay doubling from
     START_POLL_INTERVAL capped at 1s, lock dropped while
     sleeping; other send results return as-is. *)
  let background_check_deadline_secs = 30
  let background_check_delay_cap_ms = 1000

  let background_check_gates ~auto_update_enabled ~stable
      ~backend_running =
    auto_update_enabled && stable && backend_running

  let background_check_retry_delay_ms ~start_poll_ms ~doublings =
    let rec go delay n =
      if n <= 0 then min delay background_check_delay_cap_ms
      else go (min (delay * 2) background_check_delay_cap_ms) (n - 1)
    in
    go start_poll_ms doublings

  let background_check_send_outcome = function
    | `Shutdown -> `Ok_unit
    | `Deadline -> `Ok_unit
    | `Sent -> `Ok_unit
    | `Connect_error Not_found -> `Retry
    | `Connect_error Connection_refused -> `Retry
    | `Connect_error _ -> `Propagate

  let initial_update_delay_secs = 5 * 60
  let restart_retry_interval_ms = 50
  (* Manual responses are capped after JSON serialization; the
     2KiB tail leaves room for status, envelope and worst-case
     six-byte JSON escapes. *)
  let installer_stderr_tail_bytes = 2 * 1024
  let installer_stderr_drain_timeout_secs = 1
  let install_url_unix = "https://chatgpt.com/codex/install.sh"
  let install_url_windows = "https://chatgpt.com/codex/install.ps1"

  let install_url ~windows =
    if windows then install_url_windows else install_url_unix

  (* run(): daemon from environment, stderr log beside the update
     pid file (with_extension "stderr.log"), route-aware HTTP
     pool without request logging, current updater identity. *)
  let updater_stderr_log_name pid_file =
    let base = basename pid_file in
    let stem =
      match String.rindex_opt base '.' with
      | Some i -> String.sub base 0 i
      | None -> base
    in
    stem ^ ".stderr.log"

  (* run_with_http startup: unix SIGTERM handler first (context
     pinned); linux/macos legacy identity promotion for both
     backends, failures ignored; windows ownership wait + job;
     private socket directory (parent required), bind private
     daemon socket (unix) or remove-then-bind (windows);
     windows mark_ready; managed handoff need = resolved managed
     bin identity differs or resolution fails; auto-update
     defaults true on settings load error; initial delay only
     when no restore, no handoff, auto-update on: 5min else 15s. *)
  let terminate_handler_error =
    "failed to install updater shutdown handler"

  let socket_parent_error = "updater socket has no parent"
  let listener_closed_error = "updater listener closed"
  let accept_error = "failed to accept updater request"

  let needs_managed_handoff ~resolved_ok ~identity_equal =
    (not resolved_ok) || not identity_equal

  let initial_next_check_secs ~restore_release ~needs_handoff
      ~auto_update_enabled =
    if
      restore_release = None && not needs_handoff && auto_update_enabled
    then initial_update_delay_secs
    else 15

  (* Loop arms, biased: terminate -> Ok; accept -> manual request
     disposition; sleep_until(next_check) -> scheduled arm.
     Check disposition advances only an initial delay to now.
     Stop returns.  After a one-shot update, auto-update now off
     drains queued requests for 100ms then exits via the
     scheduled arm; Unchanged continues untouched; otherwise
     handoff pending and immediate next check.  Handler errors
     become Continue. *)
  type request_disposition = Check | Continue_req | Unchanged | Stop_req

  let disposition_wire = function
    | Check -> "Check"
    | Continue_req -> "Continue"
    | Unchanged -> "Unchanged"
    | Stop_req -> "Stop"

  let after_request ~disposition ~initial_delay ~auto_update_now_off =
    match disposition with
    | Check ->
        if initial_delay then `Next_check_now_continue
        else `Continue_unchanged
    | Stop_req -> `Return_ok
    | Unchanged -> `Continue_unchanged
    | Continue_req ->
        if auto_update_now_off then `Drain_100ms
        else `Handoff_pending_now

  let drain_after_disable_ms = 100

  (* Scheduled arm: pending restore_release means the authorizing
     CLI exited -> return; policy false -> return, policy error ->
     diagnostic + 60s retry; settings auto-update off -> return,
     settings error -> 60s retry; windows ownership recheck;
     handoff adoption (below); update_once(Scheduled); a restart
     outcome schedules immediate handoff, errors are diagnosed
     under "scheduled_update", Stop returns; next delay from
     settings (off -> exit, error -> 60s, else interval with 60s
     floor argument). *)
  let policy_unavailable_diagnostic =
    "warning: daemon update policy is unavailable; retrying"

  let scheduled_retry_secs = 60
  let handoff_retry_secs = 30

  let next_update_delay ~settings_ok ~auto_update_enabled
      ~interval_secs =
    if not settings_ok then Some 60
    else if not auto_update_enabled then None
    else Some interval_secs

  let handoff_refresh_warning message =
    "warning: failed to refresh managed updater: " ^ message ^ "\n"

  (* adopt_managed_updater: same identity -> Continue; managed
     binary without update-loop support -> Stop; unix reexecs
     "app-server daemon pid-update-loop" in the state dir (exec
     failure context pinned); windows takes the listener, replaces
     the updater, and on failure waits for ownership, removes and
     rebinds the socket before propagating, because a failed
     replacement may still own the PID. *)
  let adopt_decision ~identity_equal ~supports_update_loop ~windows =
    if identity_equal then `Continue
    else if not supports_update_loop then `Stop
    else if windows then `Replace_windows
    else `Reexec_unix

  let reexec_argv managed_bin =
    [ managed_bin; "app-server"; "daemon"; "pid-update-loop" ]

  let reexec_error managed_bin =
    "failed to replace updater with managed Codex binary "
    ^ managed_bin

  let updater_pid_parent_error = "updater pid path has no parent"

  (* ensure_allowed: Cli rechecks CliUpdate::allowed and raises
     the skipped sentinel; other triggers use update policy. *)
  let ensure_allowed_plan = function
    | Cli -> [ "CliUpdate::allowed or CliUpdateSkipped" ]
    | Scheduled | Manual | Restore_production _ ->
        [ "update_policy::ensure_allowed" ]

  (* foreground_cancellation: unix SIGTERM or ctrl-c, windows
     ctrl-c; one listener is kept through download, installation
     and restart retries. *)
  let foreground_cancellation_signals ~windows =
    if windows then [ "ctrl_c" ] else [ "SIGTERM"; "ctrl_c" ]

  (* update_once order: ensure_allowed; Scheduled auto-update off
     -> Stop; unstable selection -> Continue (retry after
     interval); selected release + codex home; installer mode and
     guard env; fetch script (cancellation -> Stop) under
     installer_fetch diagnostics; guard substring required;
     daemon-only package requires CODEX_INSTALL_DAEMON_ONLY in
     script; ensure_allowed again; Scheduled off again -> Stop;
     unstable again -> Continue; package root unchanged; run
     installer under installer_run diagnostics (unix Stop ->
     Stop, windows cancellation races); non-Scheduled must land
     on stable latest; unstable -> Continue; resolve managed bin;
     package_selected event (trigger scheduled/manual); restart
     mode; restart loop. *)
  let update_once_plan =
    [ "ensure_allowed(trigger)";
      "Scheduled + auto-update off -> Stop";
      "release_selection_unstable -> Continue";
      "selected_release; codex home from package root";
      "installer mode + guard env name";
      "fetch_installer_script or cancellation -> Stop";
      "script contains guard env name";
      "daemon-only root: script contains CODEX_INSTALL_DAEMON_ONLY";
      "ensure_allowed(trigger) again";
      "Scheduled + auto-update off -> Stop";
      "release_selection_unstable -> Continue";
      "package_root(home) unchanged";
      "run_installer_script (installer_run diagnostics)";
      "non-Scheduled: stable latest selected";
      "release_selection_unstable -> Continue";
      "resolved managed bin; package_selected event";
      "restart mode selection";
      "try_restart_if_running loop" ]

  let package_root_home_error = "daemon package root has no Codex home"

  let restore_selection_changed_error =
    "daemon selection changed; retry the update"

  let installer_guard_error guard =
    "standalone installer does not support " ^ guard
    ^ " guarded updates"

  let daemon_only_unsupported_error =
    "installer does not support daemon-owned packages"

  let package_root_changed_error =
    "daemon package root changed during the update; retry the \
     command"

  let not_stable_after_install_error =
    "installer did not select a stable latest release; retry the \
     update"

  let installer_mode_env = function
    | `Update release -> ("1", "0", release, "0")
    | `Restore_production release -> ("0", "1", release, "0")
    | `Migration -> ("0", "0", "", "1")

  let installer_guard_name = function
    | Restore_production _ -> "CODEX_INSTALL_IF_CURRENT"
    | Scheduled | Cli | Manual -> "CODEX_INSTALL_IF_LATEST"

  (* Restart mode: Cli/Manual/Restore always
     IfBinaryOrVersionChanged; Scheduled only when the managed
     identity changed, else IfVersionChanged (updater adoption
     does not imply daemon replacement). *)
  let restart_mode ~trigger ~identity_changed =
    match trigger with
    | Cli | Manual | Restore_production _ -> "IfBinaryOrVersionChanged"
    | Scheduled ->
        if identity_changed then "IfBinaryOrVersionChanged"
        else "IfVersionChanged"

  (* Restart loop outcomes: cancellation -> Stop; Busy retries
     every 50ms; Restarted/NotRunning return Continue+outcome;
     AlreadyCurrent under IfBinaryOrVersionChanged revalidates
     stable + same managed bin; NotReady under Scheduled+
     IfBinaryOrVersionChanged returns the outcome; other
     NotReady/AlreadyCurrent require Scheduled (else wording) and
     Continue only while stable, with no outcome. *)
  let restart_outcome_decision ~outcome ~trigger ~mode ~stable
      ~same_managed_bin =
    match outcome with
    | `Busy -> `Retry_after_ms restart_retry_interval_ms
    | `Restarted -> `Continue_with "Restarted"
    | `Not_running -> `Continue_with "NotRunning"
    | `Already_current when mode = "IfBinaryOrVersionChanged" ->
        if stable && same_managed_bin then
          `Continue_with "AlreadyCurrent"
        else `Error "managed daemon changed during the update; retry"
    | `Not_ready
      when trigger = Scheduled && mode = "IfBinaryOrVersionChanged" ->
        `Continue_with "NotReady"
    | `Not_ready | `Already_current ->
        if trigger <> Scheduled then
          `Error
            "managed daemon could not restart; retry when it is \
             ready"
        else if stable then `Continue_no_outcome
        else `Stop_no_outcome

  (* release_selection_unstable: stable, or RestoreProduction with
     manual support, is stable; otherwise only Scheduled may
     retry, others error. *)
  let release_selection_unstable ~stable ~trigger ~manual_supported =
    if
      stable
      || (match trigger with
          | Restore_production _ -> manual_supported
          | _ -> false)
    then `Stable
    else if trigger = Scheduled then `Unstable_retry
    else
      `Error "standalone install selection changed during the update"

  (* selected_release: home is settings_file parent.parent; root
     is package_root(home); release is canonical root/current;
     name is its file name lossy. *)
  let selected_release_errors =
    [ "daemon settings path has no Codex home";
      "managed release has no name" ]

  let current_updater_identity_error =
    "failed to resolve current updater executable"

  (* run_installer_script environment, in set order.  CODEX_HOME is
     package_root.parent.parent; daemon-only flag from the root
     suffix; release always latest; non-interactive always 1. *)
  let installer_env ~codex_home ~daemon_only_root ~mode =
    let latest, current, previous, defer = installer_mode_env mode in
    [ ("CODEX_HOME", codex_home);
      ("CODEX_INSTALL_DEFER_SELECTION", defer);
      ("CODEX_INSTALL_DAEMON_ONLY", if daemon_only_root then "1" else "0");
      ("CODEX_RELEASE", "latest");
      ("CODEX_NON_INTERACTIVE", "1");
      ("CODEX_INSTALL_IF_LATEST", latest);
      ("CODEX_INSTALL_IF_CURRENT", current);
      ("CODEX_UPDATE_FROM_RELEASE", previous) ]

  (* Shell: unix /bin/sh -s in its own process group; windows
     SystemRoot must be set and absolute, PowerShell with
     CREATE_NO_WINDOW and the UTF-8 Invoke-Expression command.
     Cli trigger isolates cwd in a tempdir (unix: cwd /, TMPDIR
     absolute tempdir) so relative PATH entries resolve from /. *)
  let installer_shell_unix = [ "/bin/sh"; "-s" ]

  let installer_shell_windows_args =
    [ "-NoLogo"; "-NoProfile"; "-NonInteractive"; "-ExecutionPolicy";
      "Bypass"; "-Command";
      "[Console]::OutputEncoding = \
       [System.Text.UTF8Encoding]::new($false); try { \
       Invoke-Expression ([Console]::In.ReadToEnd()) } catch { \
       Write-Error $_; exit 1 }" ]

  let system_root_errors =
    [ "SystemRoot is not set"; "SystemRoot must be absolute" ]

  let installer_spawn_error = "failed to invoke standalone Codex updater"

  let installer_stderr_unavailable_error =
    "standalone Codex updater stderr was unavailable"

  let installer_stdin_unavailable_error =
    "standalone Codex updater stdin was unavailable"

  let installer_write_error =
    "failed to pass standalone Codex updater to shell"

  let installer_wait_error =
    "failed to wait for standalone Codex updater"

  (* Stderr tail ring: 4096-byte reads; a read at least the tail
     size keeps only its last 2048 bytes; smaller reads drain the
     front to retain 2048-read then append; lock failure ends the
     task silently.  Success aborts the task; failure drains up to
     1s, then lossy-UTF8 trimmed detail joins the status wording. *)
  let stderr_read_chunk_bytes = 4096

  let stderr_tail_after ~tail ~chunk =
    let cap = installer_stderr_tail_bytes in
    let chunk_len = String.length chunk in
    if chunk_len >= cap then
      String.sub chunk (chunk_len - cap) cap
    else
      let retained = cap - chunk_len in
      let tail_len = String.length tail in
      let kept =
        if tail_len > retained then
          String.sub tail (tail_len - retained) retained
        else tail
      in
      kept ^ chunk

  let installer_failure_error ~status ~detail =
    let detail = trim detail in
    if detail = "" then
      "standalone Codex updater exited with status " ^ status
    else
      "standalone Codex updater exited with status " ^ status ^ ":\n"
      ^ detail

  (* cancel_installer (unix): group SIGTERM so the shell trap
     releases the installer lock, 2s, group SIGKILL while the
     shell stays unreaped (pid cannot be reused), remove
     install.lock.d only when its pid file names this shell, then
     reap.  No pid / unconvertible pid is a no-op. *)
  let cancel_installer_plan =
    [ "kill(-pid, SIGTERM)"; "sleep 2s"; "kill(-pid, SIGKILL)";
      "remove install.lock.d if pid file matches";
      "wait child" ]

  let cancel_term_grace_secs = 2

  (* fetch_installer_script: GET install URL; success body bytes;
     unsuccessful status wording without buffering the body.
     Transport contexts pinned. *)
  let fetch_status_error status =
    "standalone Codex updater request failed with status "
    ^ string_of_int status

  let fetch_contexts =
    [ "failed to fetch standalone Codex updater";
      "failed to read standalone Codex updater" ]

  (* Windows Signal::recv awaits the daemon shutdown signal and
     always yields Some: an unreadable control path stops the
     updater rather than disabling shutdown. *)
  let windows_signal_always_some = true

  let diagnostics_events =
    [ "installer_fetch"; "installer_run"; "scheduled_update";
      "package_selected" ]

  let package_selected_json ~release ~trigger =
    J.obj
      [ ("release", J.opt_string release);
        ( "trigger",
          J.str (if trigger = Scheduled then "scheduled" else "manual") )
      ]
end

(* ---------------------------------------------------------------- *)
(* Manual_update: socket forwarding, support, request handling.      *)
(* ---------------------------------------------------------------- *)

module Manual_update = struct
  let max_response_bytes = 16 * 1024
  let replacement_deadline_secs = 30
  let replacement_poll_ms = 50
  (* Within 1s of the replacement deadline, a dead worker returns
     to the normal startup path instead of timing out. *)
  let replacement_recheck_window_secs = 29

  (* request() connection acquisition: replacement deadline loop
     (connect, else recheck worker liveness near deadline, else
     timeout wording, 50ms sleep); first connect failure takes
     the operation lock, retries connect, then unsupported check
     (not supported, or unmanaged probing daemon), stops the old
     updater backend, starts a one-shot worker from the current
     exe with restore_release when not stable, and waits up to
     30s for the socket. *)
  let request_connect_plan =
    [ "connect manual update socket";
      "replacement: poll 50ms until 30s deadline";
      "near deadline + worker dead: restart startup path";
      "first failure: operation lock, retry connect";
      "unsupported gate";
      "stop pid update loop backend";
      "start one-shot worker (current exe, restore release)";
      "wait 30s for socket, 50ms polls" ]

  let replacement_timeout_error =
    "timed out waiting for the replacement daemon updater"

  let startup_timeout_error =
    "timed out waiting for the daemon updater to accept a manual \
     request"

  let disconnected_error = "daemon updater disconnected before responding"
  let invalid_response_error = "invalid response from daemon updater"

  (* Transport: windows peer elevation check, write "update\n",
     read at most 16KiB to EOF.  Empty response: PermissionDenied
     propagates immediately; otherwise replacement deadline is
     armed (30s) and the loop retries after 50ms.  Non-empty
     response still surfaces transport errors.  Outcome is
     Result<UpdateOutput, String> JSON; the error string becomes
     the anyhow message. *)
  let empty_response_decision ~permission_denied ~past_deadline =
    if permission_denied then `Propagate
    else if past_deadline then `Error disconnected_error
    else `Retry_after_ms replacement_poll_ms

  (* Unsupported outcome from a scheduled/older updater while this
     daemon is supported: replace it under the operation lock even
     with identical bytes, but only when not stable (a pin needs
     restoring); stable returns the outcome as-is. *)
  let unsupported_outcome_decision ~supported ~stable =
    if supported && not stable then `Stop_worker_and_retry
    else `Return_outcome

  let supported ~stable ~managed_release = stable || managed_release

  (* is_managed_release: selected release parent is canonical
     root/releases, managed bin is a file, canonical bin under
     the release; any resolution failure is false. *)
  let is_managed_release ~release_parent_is_releases ~bin_is_file
      ~bin_under_release =
    release_parent_is_releases && bin_is_file && bin_under_release

  let unsupported_message =
    "This command requires a daemon package selected from its \
     managed releases directory."

  (* unsupported(): installed version and running version are both
     best-effort probes; status Unsupported. *)
  let unsupported_output_fields =
    [ "status"; "installed_version"; "running_version";
      "managed_codex_path"; "message" ]

  (* handle_request: windows non-elevated peer failure is
     Unchanged; exactly 7 request bytes within 5s or Unchanged;
     "check?\n" is Check; anything but "update\n" is Unchanged;
     restore_release is taken single-use (ordinary socket
     requests cannot undo a pin) choosing RestoreProduction vs
     Manual; interrupted io error -> Stop after attempting the
     response write; unsupported outcome -> Unchanged; else
     Continue.  Response write errors propagate unless
     interrupted. *)
  let handle_read_timeout_secs = 5

  let classify_request_frame frame =
    if frame = Update_loop.check_request then `Check
    else if frame = Update_loop.update_request then `Update
    else `Unchanged

  let handle_outcome_disposition ~interrupted ~unsupported =
    if interrupted then Update_loop.Stop_req
    else if unsupported then Update_loop.Unchanged
    else Update_loop.Continue_req

  (* run(): unsupported when (not stable and not
     RestoreProduction+supported) or unmanaged probing daemon;
     previous release + identity snapshot; update_once; Stop
     control becomes Interrupted io error; installed version is
     required (not best-effort) after; updated = release path
     changed or contents differ; running version best-effort;
     message by restart outcome, other outcomes unreachable. *)
  let run_unsupported_gate ~stable ~trigger ~supported
      ~managed_running ~probe_ok =
    let eligible =
      stable
      || (match trigger with
          | Update_loop.Restore_production _ -> supported
          | _ -> false)
    in
    (not eligible) || ((not managed_running) && probe_ok)

  let updated_decision ~previous_release ~current_release
      ~same_contents =
    previous_release <> current_release || not same_contents

  let restart_message = function
    | `Restarted ->
        "The managed installation is ready and the running daemon \
         was restarted. Active or queued work may have been \
         interrupted."
    | `Already_current ->
        "The managed installation and running daemon are already \
         current; the daemon was left running."
    | `Not_running ->
        "The managed installation is ready; no daemon was running \
         when the updater checked."
    | `Other ->
        "successful manual update has a restart outcome"

  let status_wire ~updated = if updated then "Updated" else "NoUpdate"
end

(* ---------------------------------------------------------------- *)
(* Migration: legacy standalone to dedicated daemon package.          *)
(* ---------------------------------------------------------------- *)

module Migration = struct
  (* Preparation leaves the legacy selection intact; publishing
     current is the cutover.  Explicit update only. *)
  let migration_plan =
    [ "operation lock (legacy)";
      "ensure_allowed(trigger)";
      "previous selection ends standalone + supported";
      "root = packages/app-server-daemon";
      "unmanaged probing daemon -> unsupported";
      "fetch installer or cancellation Interrupted";
      "script contains CODEX_INSTALL_DEFER_SELECTION";
      "ensure_allowed(trigger) again";
      "eprintln Preparing the daemon update";
      "run installer Migration mode into dedicated root";
      "acquire_install_lock(root)";
      "canonical .migration-current release";
      "release parent releases + auto-update-version equals name";
      "binary version; release name starts version-";
      "supports pid-update-loop --check-package-ownership";
      "windows ensure_detached_launch";
      "ensure_allowed(trigger) again";
      "legacy selection unchanged; cancellation check";
      "cutover: stop legacy updater, recheck, discard recovery,";
      "stop running daemon with grace, rename pending to current";
      "cutover failure: restore legacy updater (warn), propagate";
      "selected daemon pid/update names + managed bin";
      "restart if was running; wait ready";
      "ensure managed updater (warn only)";
      "UpdateOutput Updated + moved message" ]

  let preparing_line root =
    "Preparing the daemon update in " ^ root ^ "..."

  let wordings =
    [ ("selection_changed", "daemon selection changed; retry the update");
      ("root_home", "package root has no Codex home");
      ("defer_unsupported",
       "the published installer does not support daemon migration \
        yet; the legacy installation was left unchanged");
      ("not_prepared", "installer did not prepare a daemon package");
      ("no_name", "prepared release has no name");
      ("not_latest",
       "installer did not prepare a latest-channel daemon package");
      ("version_mismatch",
       "prepared daemon version does not match its release");
      ("ownership_unsupported",
       "the latest production release does not support daemon \
        migration yet; the legacy daemon was left running");
      ("select_failed",
       "failed to select the new daemon package; retry the update");
      ("migrated_start_failed",
       "daemon migrated but could not start; retry with `codex \
        app-server daemon start`");
      ("migrated_not_ready",
       "daemon migrated but is not ready; retry with `codex \
        app-server daemon start`") ]

  let restore_updater_warning message =
    "warning: failed to restore the legacy updater after migration \
     failed: " ^ message

  let updater_start_warning message =
    "warning: daemon migrated but its updater could not start: "
    ^ message

  let moved_message =
    "The daemon was updated and moved to its dedicated package. The \
     legacy CLI package was left unchanged."

  let entrypoint ~windows = if windows then "bin/codex.exe" else "bin/codex"
  let pending_name = ".migration-current"
  let marker_name = "auto-update-version"

  (* Prepared release validation: parent is canonical releases,
     marker equals release name exactly, name starts with
     "<version>-". *)
  let prepared_release_ok ~parent_is_releases ~marker ~name ~version =
    parent_is_releases && marker = name
    && starts_with (version ^ "-") name
end

(* ---------------------------------------------------------------- *)
(* Release_pruning: selection history and idle release retirement.    *)
(* ---------------------------------------------------------------- *)

module Release_pruning = struct
  (* Manifest fields read from codex-package.json. *)
  let manifest_fields = [ "version"; "target"; "entrypoint" ]

  (* selection_identity: unix "dev ino ctime.ctime_nsec" with
     9-digit nanos; windows USN journal record (1024-byte buffer,
     V2 record, usn > 0) formatted "<file_id:x> <usn:x>". *)
  let unix_selection_identity ~dev ~ino ~ctime ~ctime_nsec =
    Printf.sprintf "%d %d %d.%09d" dev ino ctime ctime_nsec

  let windows_usn_buffer_bytes = 1024
  let windows_usn_control_code = 0x0009_00eb

  let windows_selection_identity ~returned ~record_version ~usn
      ~file_id =
    if returned >= 32 && record_version = 2 && usn > 0 then
      Ok (Printf.sprintf "%x %x" file_id usn)
    else Error "no reliable daemon selection journal record"

  (* record_selection, after changing selection under the
     installer lock: history file is exactly
     "<name>\n<previous>\n<identity>\n" via tempfile persist;
     previous from a shared install is retained by name too. *)
  let selection_history ~name ~previous ~identity =
    name ^ "\n" ^ previous ^ "\n" ^ identity ^ "\n"

  let history_file_name = "selection-history"

  (* owned_mount: only ordinary files/directories; windows reparse
     points rejected and mount is 0; linux reads mnt_id from
     /proc/self/fdinfo (device ids alone cannot distinguish
     same-device bind mounts; missing procfs disables pruning);
     other unix uses dev. *)
  let owned_mount_errors =
    [ "not an ordinary package entry"; "package entry is a reparse point";
      "unknown package mount"; "invalid package mount" ]

  let parse_mnt_id fdinfo =
    let lines = String.split_on_char '\n' fdinfo in
    let rec find = function
      | [] -> Error "unknown package mount"
      | line :: rest ->
          if starts_with "mnt_id:" line then
            let value = trim (String.sub line 7 (String.length line - 7)) in
            match int_of_string_opt value with
            | Some n -> Ok n
            | None -> Error "invalid package mount"
          else find rest
    in
    find lines

  (* prune gates: real dedicated root (never shared alias or
     in-progress migration: no .migration-current), packages/root/
     releases same mount, history exactly matches current name +
     previous + identity, previous is empty or a bare file name,
     managed-or-not-probing daemon, running worker path digests
     known.  Wordings pinned. *)
  let prune_gate_wordings =
    [ "missing Codex home"; "invalid daemon package directory";
      "missing previous selection"; "missing selection";
      "invalid or stale daemon selection"; "unmanaged daemon";
      "unknown running package" ]

  let history_valid ~history ~name ~previous ~identity =
    history = selection_history ~name ~previous ~identity
    && (previous = "" || basename previous = previous)

  (* Per-release retirement: skip selected, previous, caller
     ancestor, foreign mount; manifest must parse; name is
     "<version>-<target>" or "local-<blake3-hex>-<target>";
     entrypoint bin/codex[.exe]; executable canonicalizes; not a
     running worker digest; whole tree same mount (unix codex ->
     bin/codex alias exempt); retire by rename into
     releases/.retired.*/release then remove_dir_all, never
     retrying deletion after retirement.  Best-effort single
     pass: inspect idle packages before retirement. *)
  let release_name_managed ~name ~version ~target ~local_digest_hex_ok =
    name = version ^ "-" ^ target
    ||
    let prefix = "local-" and suffix = "-" ^ target in
    starts_with prefix name && ends_with suffix name
    &&
    let digest_len =
      String.length name - String.length prefix - String.length suffix
    in
    digest_len > 0
    && local_digest_hex_ok
         (String.sub name (String.length prefix) digest_len)

  let entrypoint_managed = function
    | "bin/codex" | "bin/codex.exe" -> true
    | _ -> false

  let retired_prefix = ".retired."
  let retired_inner_name = "release"

  let prune_plan =
    [ "require dedicated root + same mount + no migration pending";
      "canonical releases + selected; read selection-history";
      "history exact match; previous bare name";
      "server running or probe fails";
      "collect running worker path digests";
      "scan releases: skip selected/previous/caller/foreign";
      "manifest + managed name + entrypoint checks";
      "skip running executable digest";
      "tree mount walk (alias exempt)";
      "rename into .retired.*/release; remove_dir_all" ]
end

(* ---------------------------------------------------------------- *)
(* Install_lock: installer coordination lock.                        *)
(* ---------------------------------------------------------------- *)

module Install_lock = struct
  let lock_file_name = "install.lock"
  let lock_dir_name = "install.lock.d"
  let acquire_deadline_secs = 30
  let poll_ms = 50
  let stale_grace_secs = 600

  (* Unix tool detection shell: macos prefers lockf, then flock,
     else directory lock (exit 0/1/2); other unix flock else
     directory.  Unknown exit is the detection error. *)
  let detection_script ~macos =
    if macos then
      "if command -v lockf >/dev/null 2>&1; then exit 0; elif \
       command -v flock >/dev/null 2>&1; then exit 1; else exit 2; \
       fi"
    else
      "if command -v flock >/dev/null 2>&1; then exit 1; else exit \
       2; fi"

  let detection_outcome = function
    | Some 0 -> `Lockf
    | Some 1 -> `Flock
    | Some 2 -> `Directory
    | _ -> `Error "failed to detect daemon installer lock tools"

  (* Directory lock: publish complete metadata atomically (older
     shell installers remove an empty lock directory as stale):
     tempdir install-lock-* with pid + started_at, symlink to
     install.lock.d; AlreadyExists waits; dead owner (missing/
     unparsable/nonpositive pid, or kill(pid,0) ESRCH) plus age at
     least 600s steals by remove_dir_all; deadline wording with
     the directory path.  Drop removes the symlink only. *)
  let directory_owner_files = [ "pid"; "started_at" ]
  let directory_temp_prefix = "install-lock-"

  let directory_steal_decision ~owner_dead ~age_secs =
    owner_dead && age_secs >= stale_grace_secs

  let directory_timeout_error dir =
    "timed out waiting for daemon installer lock " ^ dir

  let directory_acquire_error =
    "failed to acquire daemon installer directory lock"

  (* File lock: create, no truncate, write; windows share_mode 0;
     unix lockf F_TLOCK or flock LOCK_EX|LOCK_NB matching the
     installer; WouldBlock (or windows raw 32 / PermissionDenied)
     retries every 50ms to the 30s deadline; other errors carry
     the acquire context. *)
  let file_lock_retry ~kind ~raw_os_error ~windows =
    kind = Would_block
    || (windows
        && (raw_os_error = Some 32 || kind = Permission_denied))

  let file_timeout_error lock =
    "timed out waiting for daemon installer lock " ^ lock

  let file_acquire_error = "failed to acquire daemon installer lock"
end

(* ---------------------------------------------------------------- *)
(* Background_command: cwd recovery + environment preservation.      *)
(* ---------------------------------------------------------------- *)

module Background_command = struct
  (* Recovers background startup after the launching directory is
     removed; process-scoped paths are preserved, usable unix cwd
     defaults retained for clients.  Unix cwd probe: NotFound is
     missing, other errors propagate; windows always sets cwd to
     the state dir, unix only when missing. *)
  let cwd_decision ~windows ~cwd_missing =
    if windows || cwd_missing then `State_dir else `Inherit

  (* CODEX_HOME: non-empty value is absolutized; a symlink alias
     canonicalizing to the resolved home is preserved, else the
     resolved home when it is unicode, else the absolute original
     (the resolver ignores non-unicode env values). *)
  let codex_home_preserved ~alias_canonical_is_home ~home_unicode =
    if alias_canonical_is_home then `Alias
    else if home_unicode then `Resolved_home
    else `Absolute_original

  (* Preserved path variables, in order (windows adds
     CODEX_SQLITE_HOME first).  CA names match CUSTOM_CA_ENV_KEYS.
     Values are absolutized before cwd changes; empty values and
     home-expanding values are skipped; sqlite/npm values are
     trimmed first. *)
  let preserved_env_names ~windows =
    (if windows then [ "CODEX_SQLITE_HOME" ] else [])
    @ [ "CODEX_CA_CERTIFICATE"; "SSL_CERT_FILE"; "REQUESTS_CA_BUNDLE";
        "CURL_CA_BUNDLE"; "NODE_EXTRA_CA_CERTS"; "GIT_SSL_CAINFO";
        "CARGO_HTTP_CAINFO"; "PIP_CERT"; "BUNDLE_SSL_CA_CERT";
        "npm_config_cafile"; "NPM_CONFIG_CAFILE"; "AWS_CONFIG_FILE";
        "AWS_SHARED_CREDENTIALS_FILE"; "AWS_WEB_IDENTITY_TOKEN_FILE";
        "AWS_CONTAINER_AUTHORIZATION_TOKEN_FILE" ]

  let trimmed_env_names =
    [ "CODEX_SQLITE_HOME"; "npm_config_cafile"; "NPM_CONFIG_CAFILE" ]

  (* Home expansion: npm cafile "~/..." or "~\\..."; sqlite/AWS
     config/credentials a leading "~" path component. *)
  let expands_home ~name ~value =
    if name = "npm_config_cafile" || name = "NPM_CONFIG_CAFILE" then
      starts_with "~/" value || starts_with "~\\" value
    else if
      List.mem name
        [ "CODEX_SQLITE_HOME"; "AWS_CONFIG_FILE";
          "AWS_SHARED_CREDENTIALS_FILE" ]
    then value = "~" || starts_with "~/" value
    else false

  let preserve_decision ~name ~value =
    let value =
      if List.mem name trimmed_env_names then trim value else value
    in
    if value = "" || expands_home ~name ~value then `Skip
    else `Absolutize value

  (* SSL_CERT_DIR: split paths, drop empties, absolutize each,
     rejoin. *)
  let ssl_cert_dir_entries value =
    String.split_on_char ':' value |> List.filter (fun p -> p <> "")
end

(* ---------------------------------------------------------------- *)
(* Stderr_log + windows backend arms.                                *)
(* ---------------------------------------------------------------- *)

module Stderr_log = struct
  let max_previous_log_bytes = 256 * 1024
  let max_current_log_bytes = 1024 * 1024
  let queued_records = 64
  let max_record_bytes = 16 * 1024

  (* LOGGER OnceLock: dropping WorkerGuard would wait for a
     potentially stalled disk, so it lives for the process.
     NonBlocking is lossy with a 64-record buffered-lines limit.
     PRUNING_ENABLED starts true; handoff holds it through startup
     and leaves predecessor pruning disabled on success; try_lock
     everywhere so a stalled worker cannot block handoff. *)
  let start_once = true
  let lossy_queue = true

  (* stderr_writer: complete records only; oversized records are
     discarded before copying but report full length; without a
     logger, ordinary stderr.  Flush is a no-op with a logger. *)
  let write_decision ~logger_started ~bytes_len =
    if not logger_started then `Direct_stderr
    else if bytes_len <= max_record_bytes then `Queued
    else `Discarded_report_full

  (* LogFile write: all filesystem work on the worker; append mode
     is enabled once (can_prune caches success); prune attempt
     before opening append handle; flush no-op.  Unix enable_append
     sets O_APPEND on stderr fd; windows ReOpenFile append-only
     (FILE_GENERIC_WRITE without FILE_WRITE_DATA, share
     read/write/delete) + SetStdHandle, original handle retained. *)
  let log_file_plan =
    [ "enable_append once; cache can_prune";
      "prune if can_prune (best effort)";
      "open create+append once";
      "write_all; report length" ]

  (* prune: try_lock, enabled, regular file, len > 1MiB, then
     preserve_tail and truncate in place holding the lock so
     inherited handles stay connected. *)
  let prune_decision ~lock_acquired ~enabled ~is_file ~len =
    lock_acquired && enabled && is_file && len > max_current_log_bytes

  (* preserve_tail: missing/non-file/empty is Ok; read last
     256KiB, write <name>.log.previous.tmp, rename to
     <name>.log.previous, remove tmp on failure.  preserve()
     runs it on spawn_blocking and diagnoses failures under
     "stderr_preservation". *)
  let previous_log_name path =
    let base = basename path in
    let stem =
      match String.rindex_opt base '.' with
      | Some i -> String.sub base 0 i
      | None -> base
    in
    stem ^ ".log.previous"

  let previous_tmp_name path = previous_log_name path ^ ".tmp"
  let preservation_diagnostic = "stderr_preservation"

  let tail_start ~len =
    max 0 (len - max_previous_log_bytes)

  (* Windows backend: elevation query contexts, ensure_not_elevated
     wording, detached-launch restriction (job object kills
     background processes, e.g. cargo run), suspended probe
     terminate/reap contexts, process open/start-time/wait/
     terminate contexts, try_lock_file, updater/installer jobs
     with kill-on-close containment. *)
  let windows_wordings =
    [ "failed to query daemon launcher token";
      "failed to query daemon launcher elevation";
      "start the Windows daemon from a non-elevated terminal; \
       shared clients must not inherit administrator privileges";
      "this Windows launcher prevents background processes from \
       outliving it (for example, cargo run); build and run \
       codex.exe directly to use the background server";
      "cannot launch detached daemon";
      "failed to terminate suspended launch probe";
      "failed to reap suspended launch probe";
      "failed to open daemon process";
      "failed to query daemon creation time";
      "failed to wait for daemon process";
      "failed to terminate daemon process";
      "failed to lock daemon state";
      "installer process handle is unavailable";
      "failed to create updater job";
      "failed to contain updater installer processes" ]

  let spawn_without_inheriting_stdio_names = [ "stdout"; "stderr" ]

  let clear_inheritance_error name =
    "failed to clear launcher " ^ name ^ " inheritance"
end

(* ---------------------------------------------------------------- *)
(* Differential_scan: registry extension, registration only.          *)
(* ---------------------------------------------------------------- *)

module Differential_scan = struct
  let entries =
    [ "daemon package root layout|app-server-daemon/src/managed_install.rs|codex_appserver_daemon_install_update_machinery Managed_install|state-compare|dedicated wins legacy logs gate standalone";
      "daemon managed bin layout|app-server-daemon/src/managed_install.rs|codex_appserver_daemon_install_update_machinery Managed_install|state-compare|packaged file wins legacy fallback pinned";
      "daemon stable release name|app-server-daemon/src/managed_install.rs|codex_appserver_daemon_install_update_machinery Managed_install|state-compare|target suffix three digit components marker exact";
      "daemon support probe|app-server-daemon/src/managed_install.rs|codex_appserver_daemon_install_update_machinery Managed_install|state-compare|five second timeout null stdio success only";
      "daemon executable identity|app-server-daemon/src/managed_install.rs|codex_appserver_daemon_install_update_machinery Managed_install|file-compare|digest contents path digest generation split";
      "daemon prepare missing short circuit|app-server-daemon/src/prepare_install.rs|codex_appserver_daemon_install_update_machinery Prepare_install|state-compare|legacy root running probe preserve selection";
      "daemon prepare confirm replace|app-server-daemon/src/prepare_install.rs|codex_appserver_daemon_install_update_machinery Prepare_install|state-compare|cancel leaves installation unchanged";
      "daemon package tree digest|app-server-daemon/src/prepare_install.rs|codex_appserver_daemon_install_update_machinery Prepare_install|file-compare|alias skipped escaping link rejected mode hashed";
      "daemon package validation|app-server-daemon/src/prepare_install.rs|codex_appserver_daemon_install_update_machinery Prepare_install|state-compare|required files order executable bit unix";
      "daemon release naming pin|app-server-daemon/src/prepare_install.rs|codex_appserver_daemon_install_update_machinery Prepare_install|state-compare|stable missing latest else local digest";
      "daemon winget rewrite|app-server-daemon/src/prepare_install.rs|codex_appserver_daemon_install_update_machinery Prepare_install|file-compare|exe host voice checksum manifest entrypoint";
      "daemon follows latest marker|app-server-daemon/src/prepare_install.rs|codex_appserver_daemon_install_update_machinery Prepare_install|state-compare|missing stable source marker decision";
      "daemon cli update allowed|app-server-daemon/src/update_loop.rs|codex_appserver_daemon_install_update_machinery Update_loop|state-compare|reason order pinned managed silent false";
      "daemon background update check|app-server-daemon/src/update_loop.rs|codex_appserver_daemon_install_update_machinery Update_loop|state-compare|launch at most once check frame seven bytes";
      "daemon updater initial delay|app-server-daemon/src/update_loop.rs|codex_appserver_daemon_install_update_machinery Update_loop|state-compare|five minutes only no restore no handoff auto";
      "daemon scheduled policy retry|app-server-daemon/src/update_loop.rs|codex_appserver_daemon_install_update_machinery Update_loop|state-compare|policy error sixty seconds false exits";
      "daemon adopt managed updater|app-server-daemon/src/update_loop.rs|codex_appserver_daemon_install_update_machinery Update_loop|state-compare|identity support reexec windows replace split";
      "daemon update once guards|app-server-daemon/src/update_loop.rs|codex_appserver_daemon_install_update_machinery Update_loop|state-compare|guard env substring daemon only substring";
      "daemon installer environment|app-server-daemon/src/update_loop.rs|codex_appserver_daemon_install_update_machinery Update_loop|state-compare|eight env vars mode matrix pinned";
      "daemon installer stderr tail|app-server-daemon/src/update_loop.rs|codex_appserver_daemon_install_update_machinery Update_loop|state-compare|two kib ring drain one second detail trim";
      "daemon installer cancel|app-server-daemon/src/update_loop.rs|codex_appserver_daemon_install_update_machinery Update_loop|state-compare|group term two seconds kill lock owner check";
      "daemon manual update socket|app-server-daemon/src/manual_update.rs|codex_appserver_daemon_install_update_machinery Manual_update|state-compare|sixteen kib cap replacement deadline retry";
      "daemon manual request frame|app-server-daemon/src/manual_update.rs|codex_appserver_daemon_install_update_machinery Manual_update|state-compare|seven bytes five seconds check update unchanged";
      "daemon manual unsupported replace|app-server-daemon/src/manual_update.rs|codex_appserver_daemon_install_update_machinery Manual_update|state-compare|older updater replaced only when pinned";
      "daemon migration cutover|app-server-daemon/src/migration.rs|codex_appserver_daemon_install_update_machinery Migration|state-compare|prepare leaves legacy publish current cutover";
      "daemon migration prepared validation|app-server-daemon/src/migration.rs|codex_appserver_daemon_install_update_machinery Migration|state-compare|marker name version prefix ownership probe";
      "daemon selection history|app-server-daemon/src/release_pruning.rs|codex_appserver_daemon_install_update_machinery Release_pruning|file-compare|name previous identity three lines exact";
      "daemon release pruning gates|app-server-daemon/src/release_pruning.rs|codex_appserver_daemon_install_update_machinery Release_pruning|state-compare|dedicated root same mount history exact";
      "daemon release retirement|app-server-daemon/src/release_pruning.rs|codex_appserver_daemon_install_update_machinery Release_pruning|state-compare|managed name tree mount retired rename";
      "daemon install lock tools|app-server-daemon/src/install_lock.rs|codex_appserver_daemon_install_update_machinery Install_lock|state-compare|lockf flock directory exit code matrix";
      "daemon install lock directory steal|app-server-daemon/src/install_lock.rs|codex_appserver_daemon_install_update_machinery Install_lock|state-compare|dead owner six hundred second grace";
      "daemon background env preserve|app-server-daemon/src/background_command.rs|codex_appserver_daemon_install_update_machinery Background_command|state-compare|absolutize skip empty home expanding trimmed";
      "daemon stderr log bounds|app-server-daemon/src/backend/stderr_log.rs|codex_appserver_daemon_install_update_machinery Stderr_log|file-compare|one mib current two five six kib previous";
      "daemon stderr record queue|app-server-daemon/src/backend/stderr_log.rs|codex_appserver_daemon_install_update_machinery Stderr_log|state-compare|sixty four lossy sixteen kib discard full";
      "daemon windows elevation job|app-server-daemon/src/backend/windows.rs|codex_appserver_daemon_install_update_machinery Stderr_log|state-compare|non elevated wording detached restriction";
      "filename norm scan daemon machinery|occx/lib/appserver|codex_appserver_daemon_install_update_machinery Differential_scan|file-compare|standing item zero residue" ]

  let entry_count = List.length entries
  let first_index = 259
  let last_index = first_index + entry_count - 1
end

module Precision = struct
  let constants =
    [ ("INITIAL_UPDATE_DELAY_SECS", "300");
      ("RESTART_RETRY_INTERVAL_MS", "50");
      ("INSTALLER_STDERR_TAIL_BYTES", "2048");
      ("MAX_RESPONSE_BYTES", "16384");
      ("PARALLEL_HASH_BUFFER_BYTES", "8388608");
      ("MAX_CURRENT_LOG_BYTES", "1048576");
      ("MAX_PREVIOUS_LOG_BYTES", "262144");
      ("install_lock_deadline_secs", "30");
      ("install_lock_stale_grace_secs", "600") ]

  let ordering_corners =
    [ "dedicated package root beats legacy pid evidence";
      "auto-update-version marker compared without trimming";
      "confirm happens before operation and install locks";
      "staged tree rehash precedes WinGet rewrite";
      "check frame advances only the initial delay";
      "ensure_allowed runs before and after installer fetch";
      "restore_release is taken single-use by manual request";
      "migration publishes current only at cutover";
      "pruning history must match identity exactly";
      "directory lock metadata publishes before symlink";
      "stderr prune truncates in place holding the lock";
      "oversized stderr record reports full length" ]

  let self_check_values =
    [ Update_loop.initial_update_delay_secs;
      Manual_update.max_response_bytes;
      Stderr_log.max_current_log_bytes;
      Differential_scan.entry_count;
      List.length Managed_install.release_targets;
      String.length Update_loop.check_request ]
end
