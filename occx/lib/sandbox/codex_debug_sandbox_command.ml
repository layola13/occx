(* debug-sandbox command body (codex sandbox): run a command under
   the Linux sandbox helper and exit with its wait status.

   Upstream: codex-rs/cli/src/debug_sandbox.rs
   (run/start_command_under_{seatbelt,linux_sandbox,windows_
   sandbox}, start_command_under_sandbox, spawn_debug_sandbox_
   child, StartedSandboxChild::wait_and_exit,
   ManagedRequirementsMode, load_debug_sandbox_config legacy
   read-only second pass) + cli/src/main.rs Sandbox arm +
   cli/src/exit_status.rs handle_exit_status, over
   codex-rs/sandboxing/src/{manager,linux}.rs prepare.
   Baseline: openai/codex HEAD 52baeae.

   The cli/core lines own config loading, permission-profile
   resolution from the configuration stack, managed network
   proxy startup, credential-file rules and subcommand dispatch;
   this module is the sandbox-side entry they call once those
   are resolved into [linux_sandbox_command]. The helper is
   exec'd with the codex-linux-sandbox argv0 alias so its arg0
   dispatch enters Codex_linux_sandbox.run_main; spawning it
   under the binary's own name was the differential D1 failure.
   ococ has no debug-sandbox code to reuse. *)

(* PermissionProfile::enforcement (protocol/src/models.rs):
   Managed runs the platform backend, Disabled/External select
   SandboxBackend::None and spawn the command directly. *)
type enforcement = Managed | Disabled | External

type linux_sandbox_command = {
  sandbox_exe : string option;
  sandbox_policy_cwd : string;
  command_cwd : string;
  permission_profile_json : string;
  enforcement : enforcement;
  (* permission_profile.network_sandbox_policy().is_enabled() *)
  network_enabled : bool;
  (* create_env(shell_environment_policy, thread_id=None) result:
     the complete child environment. [] inherits the parent
     environment (integrator shorthand; upstream always passes
     the explicit map). *)
  env : (string * string) list;
  transparent_tcp : bool;
  use_legacy_landlock : bool;
  managed_network_json : string option;
  expected_cwd_identity : string option;
  inherit_pid_namespace : bool;
  command : string list;
}

(* ManagedRequirementsMode::for_profile_invocation: an explicit
   permissions profile without --include-managed-config ignores
   managed requirements. *)
let managed_requirements_include ~permissions_profile
    ~include_managed_config =
  not (permissions_profile <> None && not include_managed_config)

(* load_debug_sandbox_config_with_codex_home: legacy configs
   default `codex sandbox` to read-only instead of inheriting
   ambient sandbox_mode, unless the config uses permission
   profiles (effective config has default_permissions, which an
   explicit -P also sets) or the invocation explicitly passes a
   legacy sandbox_mode CLI override. True means the integrator
   rebuilds config with sandbox_mode=ReadOnly (second pass). *)
let legacy_readonly_second_pass ~config_uses_permission_profiles
    ~cli_override_keys =
  (not config_uses_permission_profiles)
  && not (List.mem "sandbox_mode" cli_override_keys)

(* start_command_under_sandbox decision layer (round 5 supply
   completion; config/profile resolution stays cli/core, these
   are the verbatim branch decisions and bail wordings the
   integrator applies while resolving). *)

(* --sandbox-state-json parse failure and non-native state cwd
   context wordings (anyhow shapes, verbatim). *)
let invalid_sandbox_state_json err =
  "invalid --sandbox-state-json value: " ^ err

let sandbox_state_cwd_not_native =
  "sandbox state cwd is not native to this host"

(* includes_managed_requirements: a sandbox state, an explicit
   ignore-managed-requirements loader override, or
   ManagedRequirementsMode::Ignore each suppress managed
   requirements (and with them statsig activation). *)
let includes_managed_requirements ~sandbox_state_present
    ~ignore_managed_requirements ~managed_requirements_mode_include =
  (not sandbox_state_present)
  && (not ignore_managed_requirements)
  && managed_requirements_mode_include

(* A sandbox state's External profile carries no recreatable
   filesystem permissions, so the consumer substitutes a locally
   enforceable read-only profile instead of spawning unsandboxed;
   every other state profile is used as-is. Returns the
   enforcement the integrator must resolve the profile to. *)
let sandbox_state_enforcement = function
  | External -> Managed
  | (Managed | Disabled) as enforcement -> enforcement

(* The readable-root / disable-network rewrite applies only to a
   non-Disabled base profile when at least one of the two
   sandbox-state flags is present. *)
let sandbox_state_profile_rewrite ~enforcement
    ~readable_root_count ~sandbox_state_disable_network =
  enforcement <> Disabled
  && (readable_root_count > 0 || sandbox_state_disable_network)

(* --transparent-tcp ORs with the config network-proxy spec. *)
let transparent_tcp_effective ~flag ~config_spec_transparent_tcp =
  flag || config_spec_transparent_tcp

(* workspace_roots are supplied to the transform only without a
   sandbox state (the state profile already materialized them). *)
let workspace_roots_supplied ~sandbox_state_present =
  not sandbox_state_present

(* Managed network proxy startup failure wording (anyhow). *)
let network_proxy_start_error err =
  "failed to start managed network proxy: " ^ err

(* Credential-file rules are collected only on Linux, without a
   sandbox state, and not for piped (shared-launch) children. *)
let credential_rules_collected ~os ~sandbox_state_present ~piped =
  os = "linux" && (not sandbox_state_present) && not piped

(* Duplicate rule paths are a hard ensure failure, checked in
   rule order before any proxy work. *)
let validate_credential_rule_paths paths =
  let rec go seen = function
    | [] -> Ok ()
    | path :: rest ->
        if List.mem path seen then
          Error "conflicting credential rules for the same file"
        else go (path :: seen) rest
  in
  go [] paths

(* Credential proxy admission, upstream ensure order: managed
   requirements must be included, then the launch must be
   bubblewrap (LinuxSeccomp) with network enabled, no legacy
   landlock and no transparent TCP, then a managed network
   proxy must exist. Only called with a non-empty rule set. *)
let validate_credential_proxy ~includes_managed_requirements
    ~sandbox_is_linux_seccomp ~network_enabled
    ~use_legacy_landlock ~transparent_tcp ~has_network_proxy =
  if not includes_managed_requirements then
    Error
      "use --include-managed-config with --permission-profile to \
       check credential file policy"
  else if
    (not sandbox_is_linux_seccomp)
    || (not network_enabled) || use_legacy_landlock
    || transparent_tcp
  then
    Error
      "credential files require bubblewrap with an explicit \
       managed network proxy"
  else if not has_network_proxy then
    Error "credential files require a managed network proxy"
  else Ok ()

(* start_command_under_sandbox bail wordings (verbatim), in
   upstream check order. [sandbox_state_disable_network] is the
   --sandbox-state-disable-network flag; the readable-root /
   disable-network profile rewrite itself is protocol-owned. *)
let validate_start cmd ~sandbox_state_disable_network =
  if cmd.enforcement = Disabled && sandbox_state_disable_network
  then
    Error
      "--sandbox-state-disable-network cannot be applied to a \
       disabled permission profile"
  else if
    cmd.enforcement <> Managed && cmd.transparent_tcp
  then Error "--transparent-tcp requires a managed Linux sandbox"
  else if cmd.command = [] then
    Error "sandbox command must not be empty"
  else if
    cmd.transparent_tcp && cmd.managed_network_json = None
  then Error "--transparent-tcp requires a managed network proxy"
  else Ok ()

(* spawn_debug_sandbox_child: CODEX_SANDBOX_NETWORK_DISABLED=1
   when the network policy is not enabled (core/src/spawn.rs
   CODEX_SANDBOX_NETWORK_DISABLED_ENV_VAR). *)
let network_disabled_env_var = "CODEX_SANDBOX_NETWORK_DISABLED"

let child_env cmd =
  let base =
    if cmd.env <> [] then cmd.env
    else
      Array.to_list (Unix.environment ())
      |> List.filter_map (fun entry ->
             match String.index_opt entry '=' with
             | Some i ->
                 Some
                   ( String.sub entry 0 i,
                     String.sub entry (i + 1)
                       (String.length entry - i - 1) )
             | None -> None)
  in
  if cmd.network_enabled then base
  else
    (network_disabled_env_var, "1")
    :: List.filter (fun (k, _) -> k <> network_disabled_env_var) base

(* prepare_linux argv + arg0 (Codex_sandbox_manager), as a plain
   (program, argv) pair ready for exec: argv[0] is the alias. *)
let linux_helper_argv cmd =
  let req : Codex_sandbox_manager.sandbox_exec_request =
    { command = cmd.command;
      native_program = None;
      attached_fds = [];
      cwd = cmd.command_cwd;
      sandbox_policy_cwd = cmd.sandbox_policy_cwd;
      env = child_env cmd;
      sandbox = Codex_sandbox_manager.Linux_seccomp;
      permission_profile_json = cmd.permission_profile_json;
      arg0 = None }
  in
  match
    Codex_sandbox_manager.prepare_linux ~sandbox_exe:cmd.sandbox_exe
      ~pid_namespace:
        (if cmd.inherit_pid_namespace then
           Codex_sandbox_manager.Inherit
         else Codex_sandbox_manager.Isolate)
      ~transparent_tcp:cmd.transparent_tcp
      ~use_legacy_landlock:cmd.use_legacy_landlock
      ~managed_network_json:cmd.managed_network_json
      ~expected_cwd_identity:cmd.expected_cwd_identity req
  with
  | Error e -> Error (Codex_sandbox_manager.sandbox_transform_error_to_string e)
  | Ok prepared -> (
      match (prepared.command, prepared.arg0) with
      | exe :: args, Some arg0 -> Ok (exe, arg0 :: args)
      | _ -> Error "missing Linux sandbox executable")

(* anyhow main Termination shape for a propagated io::Error
   (spawn failure): Error: Os { code: N, kind: K, message: "..." } *)
let io_error_kind = function
  | Unix.ENOENT -> "NotFound"
  | Unix.EACCES | Unix.EPERM -> "PermissionDenied"
  | Unix.ECONNREFUSED -> "ConnectionRefused"
  | Unix.EPIPE -> "BrokenPipe"
  | Unix.EEXIST -> "AlreadyExists"
  | Unix.EINVAL -> "InvalidInput"
  | Unix.ENOTDIR -> "NotADirectory"
  | Unix.EISDIR -> "IsADirectory"
  | _ -> "Other"

(* errno <-> Unix.error for the spawn error pipe (common cases;
   unknown errnos render as EIO-shaped Other). *)
let errno_of_unix_error = function
  | Unix.EPERM -> 1
  | Unix.ENOENT -> 2
  | Unix.EINTR -> 4
  | Unix.EIO -> 5
  | Unix.EACCES -> 13
  | Unix.EEXIST -> 17
  | Unix.ENOTDIR -> 20
  | Unix.EISDIR -> 21
  | Unix.EINVAL -> 22
  | Unix.EPIPE -> 32
  | Unix.ENOSPC -> 28
  | Unix.EROFS -> 30
  | Unix.ENAMETOOLONG -> 36
  | Unix.ELOOP -> 40
  | Unix.ECONNREFUSED -> 111
  | _ -> 5

let unix_error_of_errno = function
  | 1 -> Unix.EPERM
  | 2 -> Unix.ENOENT
  | 4 -> Unix.EINTR
  | 13 -> Unix.EACCES
  | 17 -> Unix.EEXIST
  | 20 -> Unix.ENOTDIR
  | 21 -> Unix.EISDIR
  | 22 -> Unix.EINVAL
  | 28 -> Unix.ENOSPC
  | 30 -> Unix.EROFS
  | 32 -> Unix.EPIPE
  | 36 -> Unix.ENAMETOOLONG
  | 40 -> Unix.ELOOP
  | 111 -> Unix.ECONNREFUSED
  | _ -> Unix.EIO

let anyhow_io_error (error : Unix.error) =
  Printf.sprintf "Os { code: %d, kind: %s, message: %S }"
    (errno_of_unix_error error) (io_error_kind error)
    (Unix.error_message error)

(* spawn_debug_sandbox_child + wait_and_exit: fork, chdir to the
   command cwd, exec with the resolved environment; a spawn
   failure (chdir/exec) is reported by the parent in the anyhow
   shape above and exits 1, a signal death exits 128+signal
   (exit_status.rs handle_exit_status). The error pipe is
   CLOEXEC, so a successful exec closes it silently. *)
let spawn_and_wait ?(piped = false) ~cwd ~env ~exe ~argv () =
  let env_array =
    Array.of_list (List.map (fun (k, v) -> k ^ "=" ^ v) env)
  in
  let read_fd, write_fd = Unix.pipe ~cloexec:true () in
  (* spawn_debug_sandbox_child piped: stdin/stdout/stderr pipes
     for shared-launch consumers. This entry point owns the
     wait, so it forwards the child's stdout/stderr to its own
     and closes the child's stdin (EOF); kill_on_drop has no
     counterpart once the wait is owned here. *)
  let stdin_read, stdin_write =
    if piped then Unix.pipe ~cloexec:true ()
    else (Unix.stdin, Unix.stdin)
  in
  let stdout_read, stdout_write =
    if piped then Unix.pipe ~cloexec:true ()
    else (Unix.stdout, Unix.stdout)
  in
  let stderr_read, stderr_write =
    if piped then Unix.pipe ~cloexec:true ()
    else (Unix.stderr, Unix.stderr)
  in
  match Unix.fork () with
  | 0 ->
      Unix.close read_fd;
      (try
         if piped then (
           Unix.dup2 stdin_read Unix.stdin;
           Unix.dup2 stdout_write Unix.stdout;
           Unix.dup2 stderr_write Unix.stderr;
           List.iter Unix.close
             [ stdin_read; stdin_write; stdout_read; stdout_write;
               stderr_read; stderr_write ]);
         Unix.chdir cwd;
         Unix.execvpe exe (Array.of_list argv) env_array
       with Unix.Unix_error (error, _, _) ->
         let msg =
           string_of_int (errno_of_unix_error error)
         in
         ignore (Unix.write write_fd (Bytes.of_string msg) 0
                   (String.length msg));
         exit 127)
  | pid ->
      Unix.close write_fd;
      if piped then (
        List.iter Unix.close [ stdin_read; stdout_write; stderr_write ];
        Unix.close stdin_write);
      let buf = Bytes.create 16 in
      let n = Unix.read read_fd buf 0 16 in
      Unix.close read_fd;
      if piped then (
        let chunk = Bytes.create 8192 in
        let rec drain open_fds =
          match open_fds with
          | [] -> ()
          | _ ->
              let ready, _, _ = Unix.select open_fds [] [] (-1.0) in
              let remaining =
                List.filter
                  (fun fd ->
                    if not (List.mem fd ready) then true
                    else
                      let count = Unix.read fd chunk 0 8192 in
                      if count = 0 then (
                        Unix.close fd;
                        false)
                      else (
                        let sink =
                          if fd = stdout_read then Unix.stdout
                          else Unix.stderr
                        in
                        let rec write_all offset =
                          if offset < count then
                            write_all
                              (offset
                              + Unix.write sink chunk offset
                                  (count - offset))
                        in
                        write_all 0;
                        true))
                  open_fds
              in
              drain remaining
        in
        drain [ stdout_read; stderr_read ]);
      let _, status = Codex_linux_sandbox.wait_for_child pid in
      if n > 0 then (
        let errno = int_of_string (Bytes.sub_string buf 0 n) in
        Printf.eprintf "Error: %s\n%!"
          (anyhow_io_error
             (unix_error_of_errno errno));
        1)
      else
        match status with
        | Unix.WEXITED n -> n
        | Unix.WSIGNALED signal ->
            128 + Codex_linux_sandbox.os_signal_number signal
        | Unix.WSTOPPED _ -> 1

(* run_command_under_linux_sandbox: validate (upstream bail
   order), then Managed goes through the helper, Disabled /
   External spawn the command directly (SandboxBackend::None,
   wrapped.into_direct_command). Returns the process exit code
   for the cli dispatch. *)
let run_command_under_linux_sandbox
    ?(sandbox_state_disable_network = false) ?(piped = false) cmd =
  match validate_start cmd ~sandbox_state_disable_network with
  | Error e ->
      Printf.eprintf "Error: %s\n%!" e;
      1
  | Ok () -> (
      match cmd.enforcement with
      | Disabled | External ->
          let program = List.hd cmd.command in
          spawn_and_wait ~piped ~cwd:cmd.command_cwd
            ~env:(child_env cmd) ~exe:program ~argv:cmd.command ()
      | Managed -> (
          match linux_helper_argv cmd with
          | Error e ->
              Printf.eprintf "Error: %s\n%!" e;
              1
          | Ok (exe, argv) ->
              spawn_and_wait ~piped ~cwd:cmd.command_cwd
                ~env:(child_env cmd) ~exe ~argv ()))

(* Off-platform arms (debug_sandbox.rs cfg refusals, verbatim).
   On Linux both are unreachable through the host-typed CLI
   args; they exist for the integrator's OS dispatch. *)
let seatbelt_only_on_macos = "Seatbelt sandbox is only available on macOS"
let windows_only_on_windows = "Windows sandbox is only available on Windows"

let run_command_under_seatbelt () =
  Printf.eprintf "Error: %s\n%!" seatbelt_only_on_macos;
  1

let run_command_under_windows_sandbox () =
  Printf.eprintf "Error: %s\n%!" windows_only_on_windows;
  1

(* Platform arm selection for the cli dispatch effect
   (cli/src/main.rs Sandbox arm): the integrator resolves
   config/profile and hands the resolved command here with the
   host OS name; this never returns -- wait_and_exit semantics
   exit with the child's code, off-platform arms exit 1 with
   the refusal wording, and an unknown OS bails with the
   upstream unsupported wording. *)
let sandbox_unsupported_os =
  "`codex sandbox` is not supported on this operating system"

let run_sandbox_arm ~os
    ?(sandbox_state_disable_network = false) cmd =
  match os with
  | "linux" ->
      exit
        (run_command_under_linux_sandbox
           ~sandbox_state_disable_network cmd)
  | "macos" -> exit (run_command_under_seatbelt ())
  | "windows" -> exit (run_command_under_windows_sandbox ())
  | _ ->
      Printf.eprintf "Error: %s\n%!" sandbox_unsupported_os;
      exit 1

(* start_command_under_sandbox remaining decision layer (round 6
   supply): backend selection, lifetime gates and the exact
   first-failure order across the whole start sequence, so the
   integrator cannot reorder bails by calling the pieces above
   in the wrong sequence. Config/profile/proxy/credential host
   execution stays cli/core; every branch and wording here is
   transcribed from debug_sandbox.rs 52baeae. ococ has no
   debug-sandbox equivalent to reuse (registered only). *)

type sandbox_backend =
  | Backend_none
  | Backend_linux_seccomp
  | Backend_macos_seatbelt
  | Backend_windows_restricted_token
  | Backend_windows_mxc

(* SandboxType request: only the Linux arm carries
   --transparent-tcp; Seatbelt/Windows arms force it false. *)
type sandbox_type_request =
  | Seatbelt_request
  | Linux_request of bool (* transparent_tcp flag *)
  | Windows_request

let transparent_tcp_requested ~config_spec_transparent_tcp = function
  | Linux_request flag ->
      transparent_tcp_effective ~flag ~config_spec_transparent_tcp
  | Seatbelt_request | Windows_request -> false

(* Backend selection: Disabled/External select None (bailing
   first on transparent TCP); Managed dispatches on the request
   arm, with the Windows arm splitting on MXC selection and
   bailing off-Windows. The on-Windows restricted-token arm
   runs the session inline upstream and exits with its code;
   Backend_windows_restricted_token marks that arm for the
   integrator (platform, OCCX-058). *)
let select_backend ~os ~enforcement ~request
    ~config_spec_transparent_tcp ~windows_use_mxc =
  let transparent_tcp =
    transparent_tcp_requested ~config_spec_transparent_tcp request
  in
  match enforcement with
  | Disabled | External ->
      if transparent_tcp then
        Error "--transparent-tcp requires a managed Linux sandbox"
      else Ok (Backend_none, transparent_tcp)
  | Managed -> (
      match request with
      | Seatbelt_request -> Ok (Backend_macos_seatbelt, false)
      | Linux_request _ -> Ok (Backend_linux_seccomp, transparent_tcp)
      | Windows_request ->
          if os <> "windows" then Error windows_only_on_windows
          else if windows_use_mxc then Ok (Backend_windows_mxc, false)
          else Ok (Backend_windows_restricted_token, false))

(* use_legacy_landlock / windows MXC selection come from the
   sandbox state when present, else from config. *)
let use_legacy_landlock_selected ~state_value ~config_value =
  match state_value with Some value -> value | None -> config_value

let windows_mxc_selected ~state_use_mxc ~config_use_mxc =
  match state_use_mxc with
  | Some true -> true
  | Some false | None -> config_use_mxc

(* The state-carried helper exe wins over the CLI-supplied one. *)
let effective_linux_sandbox_exe ~state_exe ~arg_exe =
  match state_exe with Some _ -> state_exe | None -> arg_exe

(* Statsig starts only when managed requirements are included,
   statsig is enabled and the config-server layer applied. *)
let statsig_started ~includes_managed_requirements ~statsig_enabled
    ~config_server_applied =
  includes_managed_requirements && statsig_enabled
  && config_server_applied

(* The managed network proxy starts only for a real backend
   with a network spec, and outlives the child. *)
let network_proxy_started ~backend ~has_network_spec =
  backend <> Backend_none && has_network_spec

(* Denial logging is macOS-seatbelt only (log_denials). *)
let denial_logger_started ~os ~log_denials ~backend =
  os = "macos" && log_denials && backend = Backend_macos_seatbelt

(* wait_and_exit denial report rendering (macOS only upstream;
   kept as pure lines so the platform arm cannot drift). *)
let denial_report_lines denials =
  "" :: "=== Sandbox denials ==="
  ::
  (match denials with
   | [] -> [ "None found." ]
   | denials ->
       List.map
         (fun (name, capability) ->
           Printf.sprintf "(%s) %s" name capability)
         denials)

(* sandbox_exe handed to the transform: config helper for
   LinuxSeccomp, current exe for MXC, none otherwise. *)
type sandbox_exe_source =
  | Config_linux_sandbox_exe
  | Current_exe
  | No_sandbox_exe

let sandbox_exe_source = function
  | Backend_linux_seccomp -> Config_linux_sandbox_exe
  | Backend_windows_mxc -> Current_exe
  | Backend_none | Backend_macos_seatbelt
  | Backend_windows_restricted_token ->
      No_sandbox_exe

(* Credential rules whose path matches stderr exit silently with
   code 1 (an error diagnostic would append to the credential);
   a credential prepare returning None does the same. *)
let credential_stderr_silent_exit ~rule_count ~stderr_matches =
  rule_count > 0 && stderr_matches

let credential_prepare_silent_exit ~rule_count ~prepare_returned =
  rule_count > 0 && not prepare_returned

(* Windows session arm inputs: without a state the effective
   config profile is used, with a state the resolved profile;
   non-native workspace roots bail with this context wording. *)
let windows_session_uses_effective_profile ~sandbox_state_present =
  not sandbox_state_present

let windows_workspace_roots_invalid =
  "invalid Windows sandbox workspace roots"

(* load_debug_sandbox_config decision pieces: an explicit
   permissions profile appends a default_permissions CLI
   override; ManagedRequirementsMode::Ignore forces
   ignore_managed_requirements in the loader overrides;
   config_uses_permission_profiles reads default_permissions
   from the effective config; the legacy override check is an
   exact sandbox_mode key match. *)
let permissions_profile_override = function
  | None -> []
  | Some profile -> [ ("default_permissions", profile) ]

let loader_ignore_managed_requirements ~mode_include ~loader_value =
  (not mode_include) || loader_value

let config_uses_permission_profiles effective_keys =
  List.mem "default_permissions" effective_keys

let cli_overrides_use_legacy_sandbox_mode override_keys =
  List.mem "sandbox_mode" override_keys

type start_outcome =
  | Start_ok
  | Start_error of string
  | Start_silent_exit_1

(* Exact first-failure order of start_command_under_sandbox:
   state JSON parse, state cwd nativeness, credential stderr
   silent exit, duplicate credential paths, disable-network on
   a disabled profile, transparent TCP without managed
   enforcement, Windows arm off-Windows / invalid workspace
   roots, managed proxy startup, credential proxy admission,
   empty command, transparent TCP without a proxy. *)
let start_first_failure ~sandbox_state_json_error
    ~sandbox_state_cwd_not_native_flag ~credential_rule_paths
    ~credential_stderr_matches ~enforcement
    ~sandbox_state_disable_network ~request
    ~config_spec_transparent_tcp ~os ~windows_use_mxc
    ~windows_workspace_roots_valid ~has_network_spec
    ~network_proxy_start_failure ~includes_managed_requirements
    ~network_enabled ~use_legacy_landlock ~has_network_proxy
    ~command =
  let transparent_tcp =
    transparent_tcp_requested ~config_spec_transparent_tcp request
  in
  match sandbox_state_json_error with
  | Some err -> Start_error (invalid_sandbox_state_json err)
  | None ->
      if sandbox_state_cwd_not_native_flag then
        Start_error sandbox_state_cwd_not_native
      else if
        credential_stderr_silent_exit
          ~rule_count:(List.length credential_rule_paths)
          ~stderr_matches:credential_stderr_matches
      then Start_silent_exit_1
      else
        match validate_credential_rule_paths credential_rule_paths with
        | Error e -> Start_error e
        | Ok () ->
            if enforcement = Disabled && sandbox_state_disable_network
            then
              Start_error
                "--sandbox-state-disable-network cannot be \
                 applied to a disabled permission profile"
            else
              match
                select_backend ~os ~enforcement ~request
                  ~config_spec_transparent_tcp ~windows_use_mxc
              with
              | Error e -> Start_error e
              | Ok (backend, _) ->
                  if
                    backend = Backend_windows_restricted_token
                    && not windows_workspace_roots_valid
                  then Start_error windows_workspace_roots_invalid
                  else if
                    network_proxy_started ~backend ~has_network_spec
                    && network_proxy_start_failure <> None
                  then
                    Start_error
                      (network_proxy_start_error
                         (Option.get network_proxy_start_failure))
                  else if
                    credential_rule_paths <> []
                    &&
                    match
                      validate_credential_proxy
                        ~includes_managed_requirements
                        ~sandbox_is_linux_seccomp:
                          (backend = Backend_linux_seccomp)
                        ~network_enabled ~use_legacy_landlock
                        ~transparent_tcp ~has_network_proxy
                    with
                    | Error _ -> true
                    | Ok () -> false
                  then
                    Start_error
                      (match
                         validate_credential_proxy
                           ~includes_managed_requirements
                           ~sandbox_is_linux_seccomp:
                             (backend = Backend_linux_seccomp)
                           ~network_enabled ~use_legacy_landlock
                           ~transparent_tcp ~has_network_proxy
                       with
                       | Error e -> e
                       | Ok () -> assert false)
                  else if command = [] then
                    Start_error "sandbox command must not be empty"
                  else if transparent_tcp && not has_network_proxy
                  then
                    Start_error
                      "--transparent-tcp requires a managed \
                       network proxy"
                  else Start_ok
