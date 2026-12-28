(* Live execution backend + service semantics, round 15 (sandbox
   side): the remaining sandbox-adjacent upstream surfaces not yet
   transcribed in rounds 1-14, as executable decisions / ordered
   effect plans / golden tables. Nothing here forks, execs, spawns,
   binds a pipe/socket, installs a filter, impersonates a token, or
   calls a platform/SDK API: 12h hard rule to 2026-12-24 07:36 CST,
   transcription only, no network/login/dialogue testing, no
   debugging, macOS seatbelt / Windows+MXC arms (OCCX-057/058) are
   parameter semantics only and never execute on this Linux host.

   Upstream (openai/codex 52baeae):
   - utils/sandbox-summary/src/{lib,sandbox_summary}.rs (330 lines
     incl. tests): summarize_permission_profile[_category].
   - core/src/sandboxing/mod.rs (328): ExecRequest /
     PreparedLocalExecRequest / DirectSandboxCommand, prepare order,
     env insertions, execute_env delegation.
   - cli/src/debug_sandbox.rs (1,404) + debug_sandbox/{seatbelt,
     pid_tracker,cloud_config}.rs: `codex sandbox` debug entry for
     seatbelt/linux/windows(+MXC) live backends, denial logger,
     kqueue pid tracker, cloud-config bootstrap, two-pass legacy
     read-only config load.
   - windows-sandbox-service/src/{lib,main,uninstall_policy,
     machine_policy,installation_record,service}.rs +
     ipc/{request,home}.rs + ipc.rs loop: provisioning service
     run-mode parse, framed-request validation, managed-policy
     validation, home pinning order, SCM/event-log semantics.
   - shell-command grammar table: workspace Cargo pins
     (tree-sitter 0.25.10, tree-sitter-bash 0.25,
     tree-sitter-powershell =0.26.4) + bash.rs consumption gates,
     over the round-7 allowlists unchanged.
   - crate goldens for the above test files (registry below).

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): Codex_sandbox_manager.sandbox_type,
   Codex_permission_profile enforcement/network shapes (projected),
   Codex_shell_lowering bash allowlists + load-grammar panic wording,
   Codex_platform_host.host_platform / first_failure shape,
   Codex_platform_spawn_pipeline helper-arm registration (bin/main
   section-1 root wiring is the integrator's; section 8 registers
   the debug-sandbox entry arms against that table), and
   Codex_sandbox_golden_expectations golden-host classification. ococ
   checked: no sandbox-summary / debug-sandbox / windows-service /
   seatbelt-denial-logger code exists to carry over (pty/tool_bash
   carry opencode semantics, CONTRACT section 6), noted here. *)

(* ---- 0. shared shapes ---- *)

type host_platform = Codex_platform_host.host_platform

let first_failure = Codex_platform_host.first_failure

(* core/src/spawn.rs env keys, inserted by both core sandboxing and
   the debug-sandbox entry (macOS seatbelt arm only for the first). *)
let codex_sandbox_env_var = "CODEX_SANDBOX"
let codex_sandbox_network_disabled_env_var = "CODEX_SANDBOX_NETWORK_DISABLED"
let seatbelt_env_value = "seatbelt"

(* ---- 1. utils/sandbox-summary: summarize_permission_profile ---- *)

(* Projection of PermissionProfile + FileSystemSandboxPolicy entries
   exactly as summarize_with_detail reads them: profile kind, network
   enabled, full-disk-write-with-context verdict, and the write-
   capable entries in policy order. can_write_path verdicts for cwd
   and each workspace root are inputs (protocol line owns the typed
   policy); every branch below is upstream order. *)
type summary_special =
  | S_project_roots_none
  | S_project_roots_some of string
  | S_root
  | S_tmpdir
  | S_slash_tmp
  | S_minimal
  | S_inherited_metadata
  | S_unknown

type summary_entry_path =
  | S_path of string (* PathUri Display spelling *)
  | S_special of summary_special
  | S_glob_pattern

type summary_entry = { se_path : summary_entry_path; se_can_write : bool }

type summary_profile =
  | S_disabled
  | S_external
  | S_managed of {
      sm_full_disk_write : bool;
      sm_entries : summary_entry list;
    }

type summary_detail = Category_only | Include_writable_roots

type summary_input = {
  si_profile : summary_profile;
  si_network_enabled : bool;
  si_cwd : string; (* PathUri Display *)
  si_cwd_opaque : bool;
  si_cwd_posix : bool; (* infer_path_convention = Posix *)
  si_can_write_cwd : bool;
  (* workspace roots: (Display spelling, inferred native spelling,
     can_write_path verdict) in caller order *)
  si_workspace_roots : (string * string * bool) list;
}

let summarize_with_detail ~detail input =
  let network = input.si_network_enabled in
  let finish summary =
    if network then summary ^ " (network access enabled)" else summary
  in
  match input.si_profile with
  | S_disabled -> "danger-full-access" (* early return: no suffix *)
  | S_external -> finish "external-sandbox"
  | S_managed { sm_full_disk_write; sm_entries } ->
      if sm_full_disk_write then
        (* early return: network picks the label, no suffix *)
        if network then "danger-full-access" else "external-sandbox"
      else begin
        let workspace_writable = ref false in
        let other_writes = ref false in
        let tmpdir_writable = ref false in
        let slash_tmp_writable = ref false in
        List.iter
          (fun entry ->
            if entry.se_can_write then
              match entry.se_path with
              | S_path path ->
                  if path = input.si_cwd then workspace_writable := true
                  else other_writes := true
              | S_special special -> (
                  match special with
                  | S_project_roots_none -> workspace_writable := true
                  | S_project_roots_some _ -> other_writes := true
                  | S_root -> other_writes := true
                  | S_tmpdir -> tmpdir_writable := true
                  | S_slash_tmp -> slash_tmp_writable := true
                  | S_minimal | S_inherited_metadata | S_unknown -> ())
              | S_glob_pattern -> ())
          sm_entries;
        let summary =
          if
            !workspace_writable
            && (input.si_cwd_opaque || input.si_can_write_cwd)
          then
            match detail with
            | Category_only -> "workspace-write"
            | Include_writable_roots ->
                let entries = ref [ "workdir" ] in
                if !slash_tmp_writable then entries := !entries @ [ "/tmp" ];
                if !tmpdir_writable then entries := !entries @ [ "$TMPDIR" ];
                let roots =
                  input.si_workspace_roots
                  |> List.filter (fun (display, _, _) ->
                         display <> input.si_cwd)
                  |> List.filter (fun (_, _, can_write) -> can_write)
                  |> List.map (fun (_, native, _) -> native)
                in
                Printf.sprintf "workspace-write [%s]"
                  (String.concat ", " (!entries @ roots))
          else if
            !workspace_writable || !other_writes || !tmpdir_writable
            || (input.si_cwd_posix && !slash_tmp_writable)
          then "custom permissions"
          else "read-only"
        in
        finish summary
      end

let summarize_permission_profile input =
  summarize_with_detail ~detail:Include_writable_roots input

let summarize_permission_profile_category input =
  summarize_with_detail ~detail:Category_only input

(* Goldens from sandbox_summary.rs tests (inputs projected). *)
let summary_goldens =
  let base =
    {
      si_profile = S_external;
      si_network_enabled = false;
      si_cwd = "file:///repo";
      si_cwd_opaque = false;
      si_cwd_posix = true;
      si_can_write_cwd = false;
      si_workspace_roots = [ ("file:///repo", "/repo", false) ];
    }
  in
  let managed entries =
    S_managed { sm_full_disk_write = false; sm_entries = entries }
  in
  let write path = { se_path = path; se_can_write = true } in
  [
    ( "external restricted: no suffix",
      summarize_permission_profile base,
      "external-sandbox" );
    ( "read-only + network suffix",
      summarize_permission_profile
        {
          base with
          si_profile = managed [];
          si_network_enabled = true;
        },
      "read-only (network access enabled)" );
    ( "workspace-write roots + network, category drops roots",
      summarize_permission_profile
        {
          base with
          si_profile =
            managed [ write (S_special S_project_roots_none) ];
          si_network_enabled = true;
          si_cwd = "file:///repo/workdir";
          si_can_write_cwd = true;
          si_workspace_roots =
            [
              ("file:///repo/workdir", "/repo/workdir", true);
              ("file:///repo", "/repo", true);
            ];
        },
      "workspace-write [workdir, /repo] (network access enabled)" );
    ( "tmp roots order /tmp then $TMPDIR, hidden write root filtered",
      summarize_permission_profile
        {
          base with
          si_profile =
            managed
              [
                write (S_special S_project_roots_none);
                write (S_special S_tmpdir);
                write (S_special S_slash_tmp);
                write (S_path "file:///Users/test/.codex/memories");
              ];
          si_can_write_cwd = true;
          si_workspace_roots =
            [
              ("file:///repo", "/repo", true);
              ("file:///repo-extra", "/repo-extra", true);
            ];
        },
      "workspace-write [workdir, /tmp, $TMPDIR, /repo-extra]" );
    ( "executor path preserved, percent-decoded native spelling",
      summarize_permission_profile
        {
          base with
          si_profile =
            managed [ write (S_special S_project_roots_none) ];
          si_cwd = "file:///workspace/repo";
          si_can_write_cwd = true;
          si_workspace_roots =
            [
              ("file:///workspace/repo", "/workspace/repo", true);
              ( "file:///workspace/shared%20files",
                "/workspace/shared files",
                true );
            ];
        },
      "workspace-write [workdir, /workspace/shared files]" );
    ( "windows drive root native spelling",
      summarize_permission_profile
        {
          base with
          si_profile =
            managed [ write (S_special S_project_roots_none) ];
          si_cwd = "file:///C:/workspace/repo";
          si_cwd_posix = false;
          si_can_write_cwd = true;
          si_workspace_roots =
            [
              ("file:///C:/workspace/repo", "C:\\workspace\\repo", true);
              ( "file:///C:/workspace/shared%20files",
                "C:\\workspace\\shared files",
                true );
            ];
        },
      "workspace-write [workdir, C:\\workspace\\shared files]" );
    ( "UNC root native spelling",
      summarize_permission_profile
        {
          base with
          si_profile =
            managed [ write (S_special S_project_roots_none) ];
          si_cwd = "file://server/share/repo";
          si_cwd_posix = false;
          si_can_write_cwd = true;
          si_workspace_roots =
            [
              ("file://server/share/repo", "\\\\server\\share\\repo", true);
              ( "file://server/share/shared%20files",
                "\\\\server\\share\\shared files",
                true );
            ];
        },
          "workspace-write [workdir, \\\\server\\share\\shared files]" );
    ( "case-differing root is not cwd, stays listed",
      summarize_permission_profile
        {
          base with
          si_profile =
            managed [ write (S_special S_project_roots_none) ];
          si_cwd = "file:///C:/repo";
          si_cwd_posix = false;
          si_can_write_cwd = true;
          si_workspace_roots =
            [
              ("file:///C:/repo", "C:\\repo", true);
              ("file:///C:/REPO", "C:\\REPO", true);
            ];
        },
      "workspace-write [workdir, C:\\REPO]" );
    ( "only extra root writable: custom permissions",
      summarize_permission_profile
        {
          base with
          si_profile =
            managed [ write (S_path "file:///workspace/shared%20files") ];
          si_cwd = "file:///workspace/repo";
          si_workspace_roots =
            [
              ("file:///workspace/repo", "/workspace/repo", false);
              ( "file:///workspace/shared%20files",
                "/workspace/shared files",
                true );
            ];
        },
      "custom permissions" );
    ( "opaque cwd project-root subpath writes stay custom",
      summarize_permission_profile
        {
          base with
          si_profile =
            managed
              [ write (S_special (S_project_roots_some "src")) ];
          si_cwd_opaque = true;
        },
      "custom permissions" );
    ( "disabled early return ignores network suffix",
      summarize_permission_profile
        { base with si_profile = S_disabled; si_network_enabled = true },
      "danger-full-access" );
    ( "managed full-disk-write without network is external-sandbox",
      summarize_permission_profile
        {
          base with
          si_profile =
            S_managed { sm_full_disk_write = true; sm_entries = [] };
        },
      "external-sandbox" );
    ( "slash-tmp only on non-posix cwd is read-only",
      summarize_permission_profile
        {
          base with
          si_profile = managed [ write (S_special S_slash_tmp) ];
          si_cwd_posix = false;
        },
      "read-only" );
    ( "glob write entries never move the category",
      summarize_permission_profile
        {
          base with
          si_profile = managed [ write S_glob_pattern ];
        },
      "read-only" );
  ]

let summary_goldens_hold =
  List.for_all (fun (_, actual, expected) -> actual = expected) summary_goldens

(* ---- 2. core/src/sandboxing/mod.rs ---- *)

(* ExecRequest::new defaults: native_program None, attached_fds [],
   network None, network_environment_id None, sandbox_policy_cwd =
   cwd clone, sandbox_override NoOverride, and every exec_server_*
   field None/false. windows_sandbox_workspace_roots is the caller's
   vec verbatim in new(); from_sandbox_exec_request recomputes it. *)
type core_exec_defaults = {
  ced_native_program : string option;
  ced_attached_fds : int list;
  ced_network_present : bool;
  ced_network_environment_id : string option;
  ced_sandbox_policy_cwd_is_cwd : bool;
  ced_sandbox_override : string;
  ced_exec_server_fields_none : bool;
  ced_enforce_managed_network : bool;
}

let core_exec_new_defaults =
  {
    ced_native_program = None;
    ced_attached_fds = [];
    ced_network_present = false;
    ced_network_environment_id = None;
    ced_sandbox_policy_cwd_is_cwd = true;
    ced_sandbox_override = "NoOverride";
    ced_exec_server_fields_none = true;
    ced_enforce_managed_network = false;
  }

(* PreparedLocalExecRequest::direct_command: None iff the backend is
   WindowsRestrictedToken (token session must use its session
   launcher) or program_and_args is None (empty command); otherwise
   program/args/arg0/attachments/cwd/env are borrowed, not cloned.
   from_wrapped consumes into_command_request first (its refusal
   propagates before any ExecRequest exists). *)
type direct_command_decision =
  | Direct_borrow of { dc_attachments : int list }
  | Direct_none_windows_token
  | Direct_none_no_program

let direct_command_decision ~sandbox ~program_and_args ~attached_fds =
  if sandbox = Codex_sandbox_manager.Windows_restricted_token then
    Direct_none_windows_token
  else
    match program_and_args with
    | None -> Direct_none_no_program
    | Some _ -> Direct_borrow { dc_attachments = attached_fds }

(* native_windows(): Some(launch) iff WindowsRestrictedToken. *)
let native_windows_present sandbox =
  sandbox = Codex_sandbox_manager.Windows_restricted_token

(* prepare_local_sandbox order: workspace_roots default [] ->
   manager.transform -> into_command_request -> stamp
   sandbox_override -> from_sandbox_exec_request. The override is
   stamped after transform, so transform never sees it. *)
let prepare_local_steps =
  [
    "workspace_roots.unwrap_or_default";
    "manager.transform(request)";
    "into_command_request()";
    "request.sandbox_override = sandbox_override";
    "from_sandbox_exec_request(request, options, workspace_roots)";
  ]

(* from_sandbox_exec_request first-failure order. Integrity checks
   run unconditionally (awaited, result discarded) after the windows
   roots conversion and before overrides resolution; env mutation
   happens last, on the request's own env map. *)
type core_prepare_input = {
  cp_sandbox : Codex_sandbox_manager.sandbox_type;
  cp_windows_roots_convertible : bool;
  cp_sandbox_cwd_convertible : bool;
  cp_overrides_resolve : (unit, string) result;
  cp_network_enabled : bool;
  cp_platform : host_platform;
}

type core_prepare_outcome =
  | Cp_invalid_windows_roots of string
  | Cp_invalid_sandbox_cwd of string
  | Cp_overrides_unsupported of string (* truncated to 900 tokens *)
  | Cp_prepared of {
      cp_windows_roots_kept : bool;
      cp_overrides_present : bool;
      cp_env_insertions : (string * string) list;
    }

let overrides_error_token_budget = 900

(* truncate_middle_with_token_budget(error, 900).0: exact middle
   truncation is utils-string (core line); the budget + the fact
   only element .0 is kept are the sandbox-side semantics. *)
let core_prepare_decision input =
  let windows_token =
    input.cp_sandbox = Codex_sandbox_manager.Windows_restricted_token
  in
  if windows_token && not input.cp_windows_roots_convertible then
    Cp_invalid_windows_roots
      "invalid Windows sandbox workspace roots: {err}"
  else if windows_token && not input.cp_sandbox_cwd_convertible then
    Cp_invalid_sandbox_cwd "invalid sandbox cwd: {err}"
  else
    match (windows_token, input.cp_overrides_resolve) with
    | true, Error message -> Cp_overrides_unsupported message
    | _ ->
        let insertions = ref [] in
        if not input.cp_network_enabled then
          insertions :=
            (codex_sandbox_network_disabled_env_var, "1") :: !insertions;
        (* cfg(target_os = "macos") compile-time gate, then runtime
           backend check: on Linux/Windows builds the insertion does
           not exist even for a seatbelt-typed request. *)
        if
          input.cp_platform = Codex_platform_host.Host_macos
          && input.cp_sandbox = Codex_sandbox_manager.Macos_seatbelt
        then
          insertions :=
            (codex_sandbox_env_var, seatbelt_env_value) :: !insertions;
        Cp_prepared
          {
            cp_windows_roots_kept = windows_token;
            cp_overrides_present = windows_token;
            cp_env_insertions = List.rev !insertions;
          }

let core_prepare_steps =
  [
    "windows roots: to_abs_path each (token backend only, else [])";
    "run_integrity_checks((&request).into()).await (discarded)";
    "windows overrides: sandbox_policy_cwd.to_abs_path";
    "WindowsSandboxFilesystemOverrides::resolve (token backend only)";
    "network disabled -> env CODEX_SANDBOX_NETWORK_DISABLED=1";
    "macos cfg + MacosSeatbelt -> env CODEX_SANDBOX=seatbelt";
    "assemble ExecRequest (exec_server_* all None/false)";
  ]

(* execute_env = execute_exec_request_with_after_spawn(.., None);
   both move launch/expiration/capture_policy/windows roots/
   overrides into capture_sandbox_request and drop every
   exec_server_* field (remote fields never reach local capture). *)
let execute_delegation_fields =
  [
    "launch";
    "ExecOptions{expiration,capture_policy}";
    "windows_sandbox_workspace_roots";
    "windows_sandbox_filesystem_overrides";
    "stdout_stream";
    "after_spawn";
  ]

let execute_dropped_fields =
  [
    "exec_server_env_config";
    "exec_server_shell_snapshot";
    "exec_server_sandbox";
    "exec_server_enforce_managed_network";
    "exec_server_managed_network";
    "exec_server_network_proxy";
  ]

(* ---- 3. cli debug_sandbox: live backend entry arms ---- *)

(* SandboxType (cli-local, distinct from sandboxing::SandboxType):
   Seatbelt exists only under cfg(target_os="macos"); Linux carries
   transparent_tcp; Windows is compiled everywhere and bails at
   runtime off-Windows. Entry points: run_* = start_* + wait_and_
   exit (piped=false); start_* retains StartedSandboxChild (child +
   credential launch (linux) + network proxy + statsig + denial
   logger (macos)) so proxy/credentials outlive the child. *)
type debug_sandbox_kind =
  | Dbg_seatbelt (* macos cfg only *)
  | Dbg_linux of { transparent_tcp : bool }
  | Dbg_windows

let debug_entry_arms =
  [
    ("run_command_under_seatbelt", "macos", "start(piped=false)+wait_and_exit");
    ( "run_command_under_seatbelt",
      "not-macos",
      "bail: Seatbelt sandbox is only available on macOS" );
    ("start_command_under_seatbelt", "macos", "log_denials+allow_unix_sockets");
    ("run_command_under_linux_sandbox", "all", "start(piped=false)+wait_and_exit");
    ("start_command_under_linux_sandbox", "all", "transparent_tcp, no denials");
    ("run_command_under_windows_sandbox", "all", "run_command_under_sandbox");
  ]

(* ManagedRequirementsMode::for_profile_invocation: Ignore iff a
   permissions profile was named AND managed config not included. *)
type managed_requirements_mode = Mr_include | Mr_ignore

let managed_requirements_mode ~permissions_profile ~include_managed_config =
  if permissions_profile <> None && not include_managed_config then Mr_ignore
  else Mr_include

(* includes_managed_requirements (start_command_under_sandbox):
   no sandbox_state AND loader does not ignore managed requirements
   AND mode Include. Gates statsig + credential-file policy. *)
let includes_managed_requirements ~has_sandbox_state
    ~loader_ignores_managed ~mode =
  (not has_sandbox_state) && (not loader_ignores_managed) && mode = Mr_include

(* Base profile selection: sandbox_state External is downgraded to
   locally enforceable read_only (outer sandbox may not be shared);
   other state profiles clone verbatim; no state -> config profile.
   Disabled + disable-network bails; readable roots / disable-
   network rebuild via from_runtime_permissions only when not
   Disabled. *)
type debug_profile_kind = Dp_disabled | Dp_external | Dp_managed

type debug_profile_outcome =
  | Dpo_bail_disabled_disable_network
  | Dpo_profile of {
      dpo_kind : debug_profile_kind;
      dpo_rebuilt : bool;
      dpo_network_restricted : bool;
    }

let debug_profile_decision ~state_kind ~config_kind ~readable_roots
    ~disable_network =
  let kind =
    match state_kind with
    | Some Dp_external -> Dp_managed (* read_only() *)
    | Some kind -> kind
    | None -> config_kind
  in
  if kind = Dp_disabled && disable_network then
    Dpo_bail_disabled_disable_network
  else
    let rebuilt =
      kind <> Dp_disabled && (readable_roots <> [] || disable_network)
    in
    Dpo_profile
      {
        dpo_kind = kind;
        dpo_rebuilt = rebuilt;
        dpo_network_restricted = disable_network && rebuilt;
      }

let debug_disabled_disable_network_wording =
  "--sandbox-state-disable-network cannot be applied to a disabled \
   permission profile"

(* transparent_tcp: Linux arm ORs the CLI flag with the config
   network spec's transparent_tcp; seatbelt/windows arms force
   false. Enforcement Disabled|External + transparent_tcp bails
   before backend selection; Managed maps kind->backend, with the
   Windows arm diverting to the session runner (exit process with
   its code, statsig finished first) or bailing off-Windows, and
   MXC selected before the restricted-token session. *)
type debug_enforcement = De_disabled | De_external | De_managed

type debug_backend_outcome =
  | Dbo_bail_transparent_tcp_managed
  | Dbo_backend of Codex_sandbox_manager.sandbox_type
  | Dbo_windows_session_exit (* run session, finish statsig, exit(code) *)
  | Dbo_bail_windows_only

let debug_transparent_tcp ~kind ~config_spec_transparent_tcp =
  match kind with
  | Dbg_linux { transparent_tcp } ->
      transparent_tcp || config_spec_transparent_tcp
  | Dbg_seatbelt | Dbg_windows -> false

let debug_backend_decision ~platform ~kind ~enforcement ~transparent_tcp
    ~windows_use_mxc =
  match enforcement with
  | De_disabled | De_external ->
      if transparent_tcp then Dbo_bail_transparent_tcp_managed
      else Dbo_backend Codex_sandbox_manager.None_type
  | De_managed -> (
      match kind with
      | Dbg_seatbelt -> Dbo_backend Codex_sandbox_manager.Macos_seatbelt
      | Dbg_linux _ -> Dbo_backend Codex_sandbox_manager.Linux_seccomp
      | Dbg_windows ->
          if platform <> Codex_platform_host.Host_windows then
            Dbo_bail_windows_only
          else if windows_use_mxc then
            Dbo_backend Codex_sandbox_manager.Windows_mxc
          else Dbo_windows_session_exit)

let debug_transparent_tcp_wording =
  "--transparent-tcp requires a managed Linux sandbox"

let debug_transparent_tcp_proxy_wording =
  "--transparent-tcp requires a managed network proxy"

let debug_windows_only_wording = "Windows sandbox is only available on Windows"
let debug_seatbelt_only_wording = "Seatbelt sandbox is only available on macOS"

(* windows_sandbox_type: state.use_mxc forces WindowsMxc (parent CLI
   override preserved, fail-closed if native MXC unavailable), else
   config.effective_local_windows_sandbox_type(). use_legacy_
   landlock likewise state-first, else config feature. *)
let debug_windows_use_mxc ~state_use_mxc ~config_use_mxc =
  match state_use_mxc with Some v -> v | None -> config_use_mxc

(* sandbox_exe for SandboxExecutables::Launcher: linux helper from
   config, MXC = current_exe, None/seatbelt/restricted-token = None.
   Empty command bails "sandbox command must not be empty" only
   after proxy start + credential-proxy construction. *)
let debug_sandbox_exe_source = function
  | Codex_sandbox_manager.Linux_seccomp -> "config.codex_linux_sandbox_exe"
  | Codex_sandbox_manager.Windows_mxc -> "std::env::current_exe()"
  | Codex_sandbox_manager.None_type
  | Codex_sandbox_manager.Macos_seatbelt
  | Codex_sandbox_manager.Windows_restricted_token ->
      "None"

(* start_command_under_sandbox first-failure order (wording where
   upstream pins it). Credential rules are read only on Linux +
   Linux kind + no sandbox_state + not piped; stderr matching a
   credential path exits(1) silently (a diagnostic would append to
   the credential); duplicate rule paths bail. Statsig starts only
   under managed requirements + enabled + config-server applied,
   activating EmbeddedNetworkPolicy first. *)
let debug_start_steps =
  [
    "parse sandbox_state_json (invalid --sandbox-state-json value: {err})";
    "state cwd -> options.cwd (sandbox state cwd is not native to this host)";
    "state codex_linux_sandbox_exe overrides argument";
    "load_debug_sandbox_config(parse_overrides, strict=false)";
    "linux credential rules (stderr match -> exit 1 silent)";
    "conflicting credential rules for the same file";
    "statsig (managed + enabled + config-server ok) else None";
    "create_env(shell_environment_policy, thread_id=None)";
    "base profile (state External -> read_only)";
    "disabled + disable-network bail";
    "readable-roots/disable-network rebuild";
    "transparent_tcp + enforcement backend selection";
    "windows session divert (exit) / windows-only bail";
    "denial logger (macos, log_denials && seatbelt backend)";
    "network proxy start (backend != None && spec present)";
    "failed to start managed network proxy: {err}";
    "credential proxy gates (managed config, bwrap+network+no-landlock+no-tcp)";
    "sandbox_exe selection; empty command bail";
    "manager for_inherited_terminal (linux/macos) else new()";
    "transparent_tcp without network bail";
    "with_linux_sandbox_transparent_tcp; workspace_roots iff no state";
    "macos seatbelt env CODEX_SANDBOX=seatbelt";
    "manager.transform(Explicit(sandbox), Launcher(sandbox_exe), level Disabled)";
    "credential prepare (None -> exit 1) else into_direct_command";
    "spawn_debug_sandbox_child; denial_logger.on_child_spawn";
  ]

let debug_credential_wordings =
  [
    "conflicting credential rules for the same file";
    "use --include-managed-config with --permission-profile to check \
     credential file policy";
    "credential files require bubblewrap with an explicit managed network \
     proxy";
    "credential files require a managed network proxy";
    "sandbox command must not be empty";
    "invalid Windows sandbox workspace roots";
  ]

(* Transform request field assembly: managed_network/additional_
   permissions None, selection Explicit, network = proxy presence +
   proxy + environment_id None, sandbox_policy_cwd = cwd,
   windows_sandbox_level Disabled always (debug entry never passes
   a level; the windows session arm reads it from config). *)
let debug_transform_fields =
  [
    ("command.managed_network", "None");
    ("command.additional_permissions", "None");
    ("selection", "SandboxSelection::Explicit(sandbox)");
    ("network.environment_id", "None");
    ("sandbox_policy_cwd", "cwd");
    ("executables", "SandboxExecutables::Launcher(sandbox_exe)");
    ("windows_sandbox_level", "WindowsSandboxLevel::Disabled");
  ]

(* spawn_debug_sandbox_child: network restricted -> env
   CODEX_SANDBOX_NETWORK_DISABLED=1 on the Tokio command (after
   transform, so it overrides any transformed value); piped sets
   all three stdio piped, else inherited; kill_on_drop(true). *)
let debug_spawn_child ~network_enabled ~piped =
  ( (if network_enabled then [] else [ (codex_sandbox_network_disabled_env_var, "1") ]),
    (if piped then "stdin/stdout/stderr piped" else "inherited"),
    true (* kill_on_drop *) )

(* wait_and_exit order: credential launch wait (linux, if present)
   else child wait; denial report (macos, if logger) printed to
   stderr BEFORE statsig finish and exit-status handling; report
   header always printed when a logger exists, even if empty. *)
let debug_wait_steps =
  [
    "credential_launch.wait(child) | child.wait()";
    "denial_logger.finish() -> report to stderr (macos)";
    "StatsigRuntime::finish(statsig)";
    "handle_exit_status(status) (never returns normally)";
  ]

let denial_report_lines denials =
  "\n=== Sandbox denials ==="
  :: (match denials with
     | [] -> [ "None found." ]
     | _ ->
         List.map
           (fun (name, capability) -> Printf.sprintf "(%s) %s" name capability)
           denials)

(* Windows session arm (cfg windows): file_system from
   to_runtime_permissions, remove_skip_missing_path_entries (setup
   reconciles deny ACLs; empty would discard denies), materialize
   project roots, resolve deny-read paths; session profile is
   config effective profile when no state, else the rebuilt
   profile; request fields pinned below; errors print
   "windows sandbox failed: {err}" and return 1; success forwards
   stdio and returns its code. *)
let debug_windows_session_fields =
  [
    ("proxy_settings_mode", "Preserve");
    ("proxy_enforced", "false");
    ("network_proxy_restricting_sid", "None");
    ("timeout_ms", "None");
    ("read_roots_override", "None");
    ("read_roots_include_platform_defaults", "false");
    ("write_roots_override", "None");
    ("deny_read_paths_override", "resolved deny paths");
    ("deny_write_paths_override", "empty");
    ("tty", "false");
    ("stdin_open", "true");
    ("windows_sandbox_level", "WindowsSandboxLevel::from_config(config)");
  ]

let debug_windows_session_error err = "windows sandbox failed: " ^ err

(* ---- 4. debug_sandbox/seatbelt.rs denial logger (macos P2) ---- *)

let denial_log_predicate =
  "(((processID == 0) AND (senderImagePath CONTAINS \"/Sandbox\")) OR \
   (subsystem == \"com.apple.sandbox.reporting\"))"

let denial_log_argv =
  [ "log"; "stream"; "--style"; "ndjson"; "--predicate"; denial_log_predicate ]

(* DenialLogger::new: spawn log stream (stdin/stderr null, stdout
   piped, kill_on_drop); any failure -> None (logging is best
   effort, never blocks the sandbox). Reader task accumulates raw
   bytes line-chunked until EOF/error. on_child_spawn records the
   root pid tracker only if child.id() is Some. finish: empty pid
   set returns [] WITHOUT killing the log stream (early return
   leaks it to kill_on_drop); otherwise kill+wait log, join reader
   (panic -> empty), lossy UTF-8, per line JSON eventMessage ->
   parse_message -> pid in set -> dedup (name,capability) first
   occurrence wins, order preserved. *)
let denial_finish_steps =
  [
    "pid_set = tracker.stop() | {}";
    "empty pid_set -> return [] (log stream not killed)";
    "log_stream.kill(); log_stream.wait() (errors ignored)";
    "reader join (Err -> empty bytes)";
    "String::from_utf8_lossy; lines; JSON eventMessage";
    "parse_message; pid in set; dedup (name, capability)";
  ]

(* parse_message: ^Sandbox:\s*(.+?)\((\d+)\)\s+deny\(.*?\)\s*(.+)$
   Non-greedy name (first parenthesised digit run that lets the rest
   match), pid parsed i32 (overflow -> None), capability is the
   remainder verbatim (args included). Executable without regex:
   scan for "(digits)" candidates left to right. *)
let parse_denial_message msg =
  let n = String.length msg in
  let prefix = "Sandbox:" in
  if n < 8 || String.sub msg 0 8 <> prefix then None
  else
    let i = ref 8 in
    while !i < n && (msg.[!i] = ' ' || msg.[!i] = '\t') do
      incr i
    done;
    let name_start = !i in
    let is_digit c = c >= '0' && c <= '9' in
    let rec try_at pos =
      if pos >= n then None
      else if msg.[pos] <> '(' then try_at (pos + 1)
      else
        let j = ref (pos + 1) in
        while !j < n && is_digit msg.[!j] do
          incr j
        done;
        if !j = pos + 1 || !j >= n || msg.[!j] <> ')' then try_at (pos + 1)
        else
          let pid_str = String.sub msg (pos + 1) (!j - pos - 1) in
          let k = ref (!j + 1) in
          let ws_start = !k in
          while !k < n && (msg.[!k] = ' ' || msg.[!k] = '\t') do
            incr k
          done;
          if
            !k = ws_start || !k + 5 > n
            || String.sub msg !k 5 <> "deny("
          then try_at (pos + 1)
          else
            (* deny\(.*?\) non-greedy: first ')' after deny( *)
            let m = ref (!k + 5) in
            while !m < n && msg.[!m] <> ')' do
              incr m
            done;
            if !m >= n then try_at (pos + 1)
            else
              let k2 = ref (!m + 1) in
              let ws2 = !k2 in
              while !k2 < n && (msg.[!k2] = ' ' || msg.[!k2] = '\t') do
                incr k2
              done;
              if !k2 = ws2 || !k2 >= n then try_at (pos + 1)
              else
                match int_of_string_opt pid_str with
                | None -> None
                | Some pid ->
                    if pid > 2147483647 then None
                    else
                      Some
                        ( pid,
                          String.sub msg name_start (pos - name_start),
                          String.sub msg !k2 (n - !k2) )
    in
    try_at name_start

let collect_denials ~pid_set ~event_messages =
  let seen = ref [] in
  List.filter_map
    (fun msg ->
      match parse_denial_message msg with
      | Some (pid, name, capability)
        when List.mem pid pid_set
             && not (List.mem (name, capability) !seen) ->
          seen := (name, capability) :: !seen;
          Some (name, capability)
      | _ -> None)
    event_messages

(* ---- 5. debug_sandbox/pid_tracker.rs (macos P2) ---- *)

(* PidTracker::new: root_pid <= 0 -> None; kqueue() result unchecked
   at construction (negative fd handled inside track_descendants).
   stop: trigger EVFILT_USER NOTE_TRIGGER ident 1, join (panic ->
   empty set). *)
let pid_tracker_new root_pid = if root_pid <= 0 then None else Some root_pid
let pid_tracker_stop_ident = 1
let pid_tracker_events_cap = 32

(* list_child_pids growth: capacity 16, count<=0 -> []; returned <
   capacity truncates; else capacity = max(2*capacity, returned+16)
   (saturating mul) and retry. *)
let list_child_pids_next_capacity ~capacity ~returned =
  if returned < capacity then None
  else Some (max (capacity * 2) (returned + 16))

(* pid_is_alive: pid<=0 false; kill(pid,0)==0 true; else EPERM only. *)
let pid_is_alive_decision ~pid ~kill_result =
  if pid <= 0 then false
  else match kill_result with `Ok -> true | `Err errno -> errno = 1 (* EPERM *)

(* watch_pid: EVFILT_PROC EV_ADD|EV_CLEAR, NOTE_FORK|EXEC|EXIT;
   ESRCH -> ProcessGone, other errno -> Other (warn + unwatched). *)
type watch_outcome = Watch_ok | Watch_gone | Watch_other of string

let watch_pid_decision ~pid ~kevent_errno =
  if pid <= 0 then Watch_gone
  else
    match kevent_errno with
    | None -> Watch_ok
    | Some 3 (* ESRCH *) -> Watch_gone
    | Some errno -> Watch_other (Printf.sprintf "errno %d" errno)

let watch_pid_warn pid err = Printf.sprintf "failed to watch pid %d: %s" pid err

(* add_pid_watch: seen insert drives recursion; active insert gates
   the kevent; ProcessGone/Other remove from active and return
   without recursing (pid stays in seen). *)
let add_pid_watch_steps =
  [
    "pid<=0 return";
    "newly_seen = seen.insert(pid); should_recurse = newly_seen";
    "active.insert -> watch_pid; Ok -> should_recurse=true";
    "ProcessGone/Other -> active.remove, return (seen kept)";
    "should_recurse -> watch_children(list_child_pids)";
  ]

(* track_descendants loop: kq<0 or stop-event registration failure
   -> {root} (closing kq only in the second case); active empty ->
   root dead breaks, else re-add root watch, still empty continues
   (busy retry); kevent EINTR continues, other error breaks, 0
   continues; per event: stop ident breaks inner+outer, EV_ERROR
   ESRCH unwatches, NOTE_FORK watches children, NOTE_EXIT
   unwatches (EXEC noted but no action); close kq; return seen
   (dead pids remain: denials from exited descendants still count). *)
let track_descendants_steps =
  [
    "kq<0 -> {root}";
    "register_stop_event fails -> {root}, close(kq)";
    "add_pid_watch(root)";
    "loop: active empty + root dead -> break; re-watch root";
    "kevent(events_cap=32, no timeout); EINTR continue; err break";
    "EVFILT_USER ident 1 -> stop; EV_ERROR/ESRCH unwatch";
    "NOTE_FORK -> watch_children; NOTE_EXIT -> unwatch";
    "close(kq); return seen";
  ]

(* ---- 6. debug_sandbox config load + cloud_config ---- *)

(* bootstrap_cloud_config_bundle: default loader (no fetch) when
   sandbox_state_json present or mode Ignore; else resolve codex
   home, cwd absolutized (relative_to_current_dir / current_dir),
   EmbeddedNetworkPolicy::load, bootstrap layer-stack load with
   default cloud bundle, bind bootstrap auth, loader with
   enable_codex_api_key_env=false. No credential values are
   transcribed; auth binding is config/provider line. *)
let cloud_bundle_decision ~has_sandbox_state_json ~mode =
  if has_sandbox_state_json || mode = Mr_ignore then `Default_loader
  else `Bootstrap_fetch

let cloud_bundle_steps =
  [
    "gate: sandbox_state_json | Ignore -> CloudConfigBundleLoader::default()";
    "resolve_codex_home()";
    "cwd absolutize (relative_to_current_dir | current_dir)";
    "EmbeddedNetworkPolicy::load(loader_overrides)";
    "load_config_toml_with_layer_stack(default cloud bundle)";
    "bind_bootstrap_auth(bootstrap_auth_config)";
    "chatgpt_config_bundle_loader_for_storage(enable_api_key_env=false)";
  ]

(* load_debug_sandbox_config_with_codex_home: permissions_profile
   appends ("default_permissions", profile) AFTER caller overrides
   (later wins); first build; return it iff effective config has
   default_permissions or caller passed legacy sandbox_mode;
   otherwise rebuild with harness sandbox_mode=ReadOnly (legacy
   `codex sandbox` default, ambient sandbox_mode ignored). Both
   builds validate_windows_mxc_requirement. Ignore mode sets
   loader ignore_managed_requirements=true; codex_home also sets
   fallback_cwd. *)
let debug_config_decision ~effective_has_default_permissions
    ~cli_overrides =
  let legacy_override =
    List.exists (fun (key, _) -> key = "sandbox_mode") cli_overrides
  in
  if effective_has_default_permissions || legacy_override then
    `First_build
  else `Rebuild_read_only

let debug_config_steps =
  [
    "cloud bundle bootstrap";
    "append default_permissions override (profile named)";
    "build #1 (cli+harness overrides, loader, strict flag)";
    "validate_windows_mxc_requirement";
    "default_permissions present | sandbox_mode override -> return";
    "build #2 with sandbox_mode=ReadOnly harness override";
  ]

(* ---- 7. windows-sandbox-service (OCCX-058 P2) ---- *)

(* lib.rs: modules cfg(windows) except uninstall_policy
   cfg(any(windows,test)); RunMode::Foreground cfg(debug_assertions)
   only; off-Windows run() bails verbatim. main.rs parse_mode:
   [] / [--service] -> Service, [--foreground] debug-only, single
   unknown -> unrecognized (Debug-quoted), >1 -> at most one. *)
type service_run_mode = Svc_service | Svc_foreground

let service_off_windows_wording =
  "the Codex sandbox service is only available on Windows"

let parse_service_mode ~debug_assertions args =
  match args with
  | [] -> Ok Svc_service
  | [ "--service" ] -> Ok Svc_service
  | [ "--foreground" ] when debug_assertions -> Ok Svc_foreground
  | [ arg ] -> Error (Printf.sprintf "unrecognized service argument %S" arg)
  | _ -> Error "expected at most one service argument"

(* ipc.rs constants. *)
let ipc_max_request_bytes = 4096
let ipc_max_response_message_bytes = 512
let ipc_request_idle_timeout_secs = 5
let ipc_pipe_user_access = "0x0012019b"

(* ServiceUnavailable: expected limitation, client falls back to the
   elevated helper; authentication/policy rejections stay errors.
   Display is the bare message. RegistrationInterrupted propagates
   fatally; other errors become Error{message} responses and are
   eprintln!'d; Unavailable becomes the Unavailable response. *)
type ipc_error_class =
  | Ipc_fatal_registration_interrupted
  | Ipc_unavailable_fallback
  | Ipc_error_response of string

(* response_error_message: alternate-format chain, control chars ->
   space, truncated so total bytes <= 512 (a char that would cross
   the cap ends the message; never split UTF-8). *)
let response_error_message message =
  let buf = Buffer.create 512 in
  let rec go i =
    if i < String.length message then begin
      let c = message.[i] in
      let c = if c < ' ' || c = '\x7f' then ' ' else c in
      if Buffer.length buf + 1 > ipc_max_response_message_bytes then ()
      else begin
        Buffer.add_char buf c;
        go (i + 1)
      end
    end
  in
  go 0;
  Buffer.contents buf

(* ipc/request.rs validate_request, executable over the decoded
   frame (framing codec is windows-sandbox-rs, round 9/10):
   size cap before parse; exactly one frame; version pin; response
   message rejected; home validation; refresh requires registered
   core; port lists zero-rejected then sort+dedup (settings, http,
   socks in that order); listeners must be a subset of settings. *)
type service_request_kind =
  | Req_register_installation
  | Req_provision_sandbox
  | Req_provision_response

type service_request_input = {
  sr_byte_len : int;
  sr_frame : (int * service_request_kind) option; (* version, kind *)
  sr_trailing_bytes : bool;
  sr_protocol_version : int;
  sr_codex_home : string;
  sr_registered_core : bool;
  sr_refresh_only : bool;
  sr_proxy_ports : int list;
  sr_http_ports : int list;
  sr_socks_ports : int list;
}

type service_request_outcome =
  | Sro_error of string
  | Sro_register of string
  | Sro_provision of {
      sro_proxy_ports : int list;
      sro_http_ports : int list;
      sro_socks_ports : int list;
    }

let validate_service_home home =
  if
    home = ""
    || String.contains home '\x00'
    || String.contains home '\r'
    || String.contains home '\n'
  then
    Error "Codex home is empty or contains an invalid control character"
  else Ok ()

let normalize_ports ports =
  if List.mem 0 ports then
    Error "provisioning request includes an invalid proxy port"
  else Ok (List.sort_uniq compare ports)

let validate_service_request input =
  if input.sr_byte_len > ipc_max_request_bytes then
    Sro_error "provisioning request exceeds size limit"
  else
    match input.sr_frame with
    | None -> Sro_error "provisioning client sent an empty request"
    | Some (version, kind) ->
        if input.sr_trailing_bytes then
          Sro_error "provisioning requests must contain exactly one IPC frame"
        else if version <> input.sr_protocol_version then
          Sro_error
            (Printf.sprintf "unsupported provisioning request version: %d"
               version)
        else
          match kind with
          | Req_provision_response -> Sro_error "expected a service request"
          | Req_register_installation -> (
              match validate_service_home input.sr_codex_home with
              | Error e -> Sro_error e
              | Ok () -> Sro_register input.sr_codex_home)
          | Req_provision_sandbox -> (
              match validate_service_home input.sr_codex_home with
              | Error e -> Sro_error e
              | Ok () ->
                  if input.sr_refresh_only && not input.sr_registered_core
                  then
                    Sro_error "registration refresh requires registered Core"
                  else
                    match
                      ( normalize_ports input.sr_proxy_ports,
                        normalize_ports input.sr_http_ports,
                        normalize_ports input.sr_socks_ports )
                    with
                    | Error e, _, _ | _, Error e, _ | _, _, Error e ->
                        Sro_error e
                    | Ok proxy, Ok http, Ok socks ->
                        if
                          List.exists
                            (fun p -> not (List.mem p proxy))
                            (http @ socks)
                        then
                          Sro_error
                            "provisioning listener is absent from the proxy \
                             settings"
                        else
                          Sro_provision
                            {
                              sro_proxy_ports = proxy;
                              sro_http_ports = http;
                              sro_socks_ports = socks;
                            })

(* machine_policy.rs validate_requirements, executable: elevated
   mode must be settable; no network requirements -> ok; network
   disabled rejects local binding / any proxy ports; local binding
   denied; required http/socks ports reject the first differing
   listener port (in listener order); unclassified settings ports
   (in neither listener list nor equal to a required port) reject
   when either required port is set. validate_provisioning_request
   short-circuits registered+refresh before any cloud fetch;
   otherwise impersonates the client on a current-thread runtime
   (panic wording pinned), loads bootstrap config with
   chatgpt_base_url cleared, fetches cloud bundle without cache,
   reloads managed config; contexts pinned below. *)
type machine_policy_input = {
  mp_elevated_permitted : bool;
  mp_network_present : bool;
  mp_network_enabled : bool option;
  mp_allow_local_binding_req : bool option;
  mp_http_port_req : int option;
  mp_socks_port_req : int option;
  mp_settings_local_binding : bool;
  mp_settings_proxy_ports : int list;
  mp_http_ports : int list;
  mp_socks_ports : int list;
}

let validate_machine_policy input =
  if not input.mp_elevated_permitted then
    Error "managed policy does not permit the elevated Windows sandbox"
  else if not input.mp_network_present then Ok ()
  else if
    input.mp_network_enabled = Some false
    && (input.mp_settings_local_binding || input.mp_settings_proxy_ports <> [])
  then Error "managed policy disables sandbox network access"
  else if
    input.mp_settings_local_binding
    && input.mp_allow_local_binding_req = Some false
  then Error "managed policy does not permit local network binding"
  else
    let differing required ports =
      match required with
      | None -> None
      | Some req -> List.find_opt (fun p -> p <> req) ports
    in
    match differing input.mp_http_port_req input.mp_http_ports with
    | Some actual ->
        Error
          (Printf.sprintf "managed policy does not permit HTTP proxy port %d"
             actual)
    | None -> (
        match differing input.mp_socks_port_req input.mp_socks_ports with
        | Some actual ->
            Error
              (Printf.sprintf
                 "managed policy does not permit SOCKS proxy port %d" actual)
        | None ->
            if input.mp_http_port_req = None && input.mp_socks_port_req = None
            then Ok ()
            else
              match
                List.find_opt
                  (fun p ->
                    (not (List.mem p input.mp_http_ports))
                    && (not (List.mem p input.mp_socks_ports))
                    && input.mp_http_port_req <> Some p
                    && input.mp_socks_port_req <> Some p)
                  input.mp_settings_proxy_ports
              with
              | Some port ->
                  Error
                    (Printf.sprintf
                       "managed policy does not permit unclassified proxy \
                        port %d"
                       port)
              | None -> Ok ())

let machine_policy_contexts =
  [
    "start managed configuration runtime";
    "failed to impersonate provisioning client on configuration runtime \
     thread: {error}";
    "configuration runtime worker failed to impersonate the provisioning \
     client";
    "load bootstrap configuration";
    "resolve cloud configuration authentication";
    "initialize cloud configuration authentication";
    "load managed configuration";
    "enforce managed provisioning requirements";
  ]

let machine_policy_refresh_short_circuit ~registered_core ~refresh_only =
  registered_core && refresh_only

(* uninstall_policy.rs clean_uninstall_enabled: missing config ->
   preinstalled default; unreadable/unparseable -> false; desktop.
   uninstall_codex_home bool wins, non-bool -> false, absent ->
   preinstalled. AbsolutePathBufGuard(home) held during parse. *)
type uninstall_config = Uc_missing | Uc_unreadable | Uc_value of bool option

let clean_uninstall_enabled ~preinstalled config =
  match config with
  | Uc_missing -> preinstalled
  | Uc_unreadable -> false
  | Uc_value None -> preinstalled
  | Uc_value (Some value) -> value

(* ipc/home.rs prepare_codex_home order: directory_count 3
   registered / 4 legacy (home, .sandbox, .sandbox-secrets,
   .sandbox-bin); validate local path; drive type fixed (3) on
   requested root AND canonical root (ServiceUnavailable wording);
   parent must exist; pin ancestors; pin home; canonicalize;
   re-pin if canonical differs; per directory access READ_ATTRIBUTES
   |ADD_FILE|ADD_SUBDIRECTORY (+WRITE_DAC except home); sandbox-bin
   ACCESS_DENIED -> ServiceUnavailable elevated-repair context;
   non-home dirs get a guard file + reparse-point child scan
   (refusing reparse point {path}); pin_directory adds FILE_TRAVERSE
   and shares READ|WRITE (no delete sharing). *)
let service_drive_fixed = 3

let service_home_directories ~registered =
  let all = [ ""; ".sandbox"; ".sandbox-secrets"; ".sandbox-bin" ] in
  if registered then List.filteri (fun i _ -> i < 3) all else all

let service_home_wordings =
  [
    "Codex home must be located on a fixed local drive";
    "Codex home must have an existing parent directory";
    "find the root of the requested Codex home";
    "canonicalize Codex home {path}";
    "sandbox binary directory needs elevated repair";
    "requesting user must be permitted to write Codex home {path}";
    "requesting user must be permitted to write and modify sandbox \
     directory ACL {path}";
    "refusing reparse point {path}";
    "pin {path}";
  ]

(* installation_record.rs: desktop marker .desktop-created under
   home, cache home = profile/.cache (validated local); load_runtime
   filters runtime.is_some; package-family compare ASCII
   case-insensitive; save takes setup lock 5_000ms, clears runtime,
   admits owner against fresh record, preserves fresh runtime;
   resolve_restored_home: canonicalize failure -> None, unchanged
   or retiring -> None, else pin ancestors+home (+secrets/accounts
   validation when accounts nonempty). *)
let desktop_installation_marker = ".desktop-created"
let installation_save_lock_timeout_ms = 5_000

let restored_home_decision ~canonical_ok ~unchanged ~retiring =
  canonical_ok && (not unchanged) && not retiring

(* service.rs SCM/event semantics: event ids, message cap 1024
   UTF-16 units, status order START_PENDING -> harden DACL ->
   package lifecycle -> runtime -> STOPPED; fatal reason mapping
   RegistrationInterrupted / StartupFailed (still START_PENDING) /
   BrokerFailed; stopped-with-error reports SERVICE_SPECIFIC_ERROR;
   dispatcher already-initialized / status-handle re-register
   wordings; foreground mode prints "{name} listening on {pipe}". *)
let service_event_ids =
  [
    ("EVENT_SERVICE_STARTED", 1000);
    ("EVENT_SERVICE_STOP_REQUESTED", 1001);
    ("EVENT_SERVICE_STOPPED", 1002);
    ("EVENT_SERVICE_FAILED", 1003);
    ("EVENT_PROVISIONING_SUCCEEDED", 2000);
    ("EVENT_PROVISIONING_FAILED", 2001);
    ("EVENT_REQUEST_REJECTED", 2002);
    ("EVENT_CLEANUP_STARTED", 3002);
    ("EVENT_CLEANUP_FINISHED", 3003);
    ("EVENT_CLEANUP_DETAIL", 3004);
  ]

let service_max_event_message_units = 1024

type service_stop_reason =
  | Ssr_registration_interrupted
  | Ssr_startup_failed
  | Ssr_broker_failed

let service_fatal_reason ~registration_interrupted ~still_start_pending =
  if registration_interrupted then Ssr_registration_interrupted
  else if still_start_pending then Ssr_startup_failed
  else Ssr_broker_failed

let service_steps =
  [
    "windows_sandbox_service_name/pipe_name";
    "SERVICE_STATE.set (dispatcher already initialized)";
    "StartServiceCtrlDispatcherW (table + null terminator)";
    "RegisterServiceCtrlHandlerExW";
    "report START_PENDING; harden_service_dacl";
    "PackageLifecycle::new(uninstalling)";
    "runtime_lifecycle::run";
    "log EVENT_SERVICE_STOPPED; report STOPPED NO_ERROR";
  ]

(* ipc.rs run loop: shutdown pre-check; open listener; on_ready
   (publish provisioning listener readiness); refresh session
   before blocking; accept; refresh again before dispatch (never
   dispatch after cleanup stops listener, incl. disconnected
   wakeup); disconnected -> continue; authorize client process
   (failure disconnects + continues, no response); handle; classify
   error; write one framed response; write_response waits <=1s for
   client close, polling PeekNamedPipe every 10ms, shutdown-aware;
   refresh listener for next connection. accept: ConnectNamedPipe
   ok / ERROR_PIPE_CONNECTED -> Connected; NO_DATA/BROKEN_PIPE ->
   disconnect + Disconnected. *)
let ipc_run_steps =
  [
    "shutdown? return Ok";
    "ProvisioningListener::open; on_ready";
    "refresh_session (refresh the recorded sandbox owner)";
    "accept_pipe_connection";
    "refresh_session (restore the signed-in user's uninstall listener)";
    "disconnected -> continue";
    "authorize_client_process (Err -> disconnect, continue)";
    "handle_request; classify response";
    "write_response (1s close wait, 10ms peek poll)";
    "shutdown? break; listener.refresh()";
  ]

let ipc_write_response_wait_ms = 1_000
let ipc_write_response_poll_ms = 10

(* ---- 8. tree-sitter grammar table + bin/main registration ---- *)

(* Workspace Cargo pins (codex-rs/Cargo.toml) and shell-command
   deps; grammar C compile + parser.c extraction execution stay
   registered (round 12 extractor ready). bash.rs consumption:
   try_parse_shell sets language (panic "load bash grammar"),
   parses with old_tree None; word-only sequence rejects on
   has_error first, then the round-7 allowlists; command nodes
   re-sorted by start_byte (stack walk is LIFO); extract_bash_
   command exact [shell;-lc|-c;script] + zsh/bash/sh detection. *)
let grammar_pins =
  [
    ("tree-sitter", "0.25.10");
    ("tree-sitter-bash", "0.25");
    ("tree-sitter-powershell", "=0.26.4");
  ]

let grammar_table_rows =
  [
    ( "bash",
      Codex_shell_lowering.bash_allowed_named_kinds,
      Codex_shell_lowering.bash_allowed_punct_tokens );
    ( "powershell",
      Codex_shell_lowering.powershell_allowed_named_kinds,
      [] );
  ]

let bash_parse_steps =
  [
    "Parser::new; set_language(BASH) expect \"load bash grammar\"";
    "parse(src, old_tree=None)";
    "root has_error -> None (fail closed)";
    "named kinds in allowlist; word/number literal check";
    "punct tokens in allowlist or whitespace-only";
    "command nodes sort_by start_byte";
    "parse_plain_command_from_node each (any None -> None)";
  ]

(* bin/main section-1 root wiring registration (integrator owns
   bin/main; this track does not edit it): debug-sandbox entry arms
   sit behind normal CLI parsing (codex sandbox <backend>), NOT in
   the arg0 helper dispatch; the linux arm re-enters via
   SandboxExecutables::Launcher(helper exe) whose argv0 dispatch is
   round 8/11/12's table. MXC debug arm re-enters current_exe,
   whose argv1 MXC helper arm is section-1. Seatbelt arm spawns
   /usr/bin/sandbox-exec directly, no re-entry. *)
let bin_main_registration =
  [
    ("codex sandbox seatbelt", "macos", "start_command_under_seatbelt");
    ("codex sandbox linux", "all", "start_command_under_linux_sandbox");
    ("codex sandbox windows", "all", "run_command_under_windows_sandbox");
    ("helper re-entry linux", "linux", "argv0 codex-linux-sandbox dispatch");
    ("helper re-entry mxc", "windows", "argv1 MXC helper dispatch");
    ("seatbelt spawn", "macos", "/usr/bin/sandbox-exec, no re-entry");
  ]

(* ---- 9. crate goldens registry (round-15 files) ---- *)

(* (crate/file, lines, host class) measured at 52baeae; counts are
   golden diffs on pin bump, same rule as round 14. *)
let round15_test_files =
  [
    ("utils/sandbox-summary sandbox_summary tests", 330, "pure");
    ("cli debug_sandbox tests", 1404, "host");
    ("cli debug_sandbox/cloud_config_tests.rs", 185, "host");
    ("cli debug_sandbox/pid_tracker tests", 372, "platform-p2");
    ("windows-sandbox-service ipc_tests.rs", 901, "platform-p2");
    ("windows-sandbox-service machine_policy_tests.rs", 334, "platform-p2");
    ("windows-sandbox-service uninstall_policy_tests.rs", 74, "pure");
    ("windows-sandbox-service main_tests.rs", 44, "pure");
    ("windows-sandbox-service installation_record_tests.rs", 25, "platform-p2");
  ]

let round15_goldens_hold =
  summary_goldens_hold
  && parse_service_mode ~debug_assertions:false [] = Ok Svc_service
  && parse_service_mode ~debug_assertions:false [ "--foreground" ]
     = Error "unrecognized service argument \"--foreground\""
  && parse_service_mode ~debug_assertions:true [ "--foreground" ]
     = Ok Svc_foreground
  && managed_requirements_mode ~permissions_profile:(Some ":workspace")
       ~include_managed_config:false
     = Mr_ignore
  && debug_backend_decision ~platform:Codex_platform_host.Host_linux
       ~kind:(Dbg_linux { transparent_tcp = true })
       ~enforcement:De_external ~transparent_tcp:true
       ~windows_use_mxc:false
     = Dbo_bail_transparent_tcp_managed
  && parse_denial_message "Sandbox: cat(1234) deny(1) file-read-data /etc/x"
     = Some (1234, "cat", "file-read-data /etc/x")
  && collect_denials ~pid_set:[ 7 ]
       ~event_messages:
         [
           "Sandbox: a(7) deny(1) file-read-data";
           "Sandbox: a(7) deny(1) file-read-data";
           "Sandbox: b(8) deny(1) network-outbound";
         ]
     = [ ("a", "file-read-data") ]
  && denial_report_lines [] = [ "\n=== Sandbox denials ==="; "None found." ]
  && String.length (response_error_message (String.make 600 'x')) = 512
  && validate_machine_policy
       {
         mp_elevated_permitted = true;
         mp_network_present = true;
         mp_network_enabled = Some true;
         mp_allow_local_binding_req = None;
         mp_http_port_req = Some 8080;
         mp_socks_port_req = None;
         mp_settings_local_binding = false;
         mp_settings_proxy_ports = [ 8080; 9999 ];
         mp_http_ports = [ 8080 ];
         mp_socks_ports = [];
       }
     = Error "managed policy does not permit unclassified proxy port 9999"
  && clean_uninstall_enabled ~preinstalled:true Uc_missing
  && service_home_directories ~registered:true
     = [ ""; ".sandbox"; ".sandbox-secrets" ]
  && List.length grammar_pins = 3
  && List.length bin_main_registration = 6
