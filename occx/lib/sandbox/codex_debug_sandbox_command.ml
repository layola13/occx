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
   (spawn failure): anyhow renders the io::Error Display, not
   its Debug -- Error: No such file or directory (os error 2).
   Pass 11 real-run vs oracle: -C nonexistent / -C <file> /
   missing program under a disabled profile / nonexistent
   state cwd all render this shape (verdict 445). *)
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
  Printf.sprintf "%s (os error %d)" (Unix.error_message error)
    (errno_of_unix_error error)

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

(* ---- pass 10 supply: -P profile + --sandbox-state-json ----
   Root landed validation-only consumption at 84f42475 (pass 9
   verdicts 440/441): unknown -P names and syntactically invalid
   state JSON now error before launch, but a valid builtin or
   defined profile and a valid sandbox state still do not change
   the launched profile (real-run pass 10: -P :workspace and
   -P :danger-full-access run read-only; a disabled state runs
   read-only with the network marker set; state cwd, readable
   roots and disable-network are not applied). The pure
   resolution layer below is the sandbox-side supply the root
   arm consumes next: name validation wording, builtin profile
   launch shapes, and a SandboxState parser/resolver with
   serde-shaped errors (codex-mcp sandbox_metadata.rs
   SandboxState, protocol models.rs PermissionProfileDe,
   debug_sandbox.rs start_command_under_sandbox order: state
   parse, state cwd, config load, base profile from state with
   External substituted read-only, readable-root /
   disable-network rewrite, disabled + disable-network bail).
   ococ has no debug-sandbox equivalent (overlap registered
   only). *)

type profile_launch = {
  launch_enforcement : enforcement;
  launch_profile_json : string;
  launch_network_enabled : bool;
}

let built_in_permission_profiles =
  [ ":read-only"; ":workspace"; ":danger-full-access" ]

(* default_permissions resolution errors (core config
   permissions.rs), verbatim. [defined_profiles] is None when
   the effective config has no [permissions] table at all and
   Some names when the table exists (possibly empty: an empty
   table yields the undefined-profile error, not the
   missing-table error -- oracle pass 10). Builtins resolve
   with or without a table. *)
let permission_profile_name_error ~defined_profiles name =
  if List.mem name built_in_permission_profiles then None
  else if String.length name > 0 && name.[0] = ':' then
    Some
      (Printf.sprintf
         "default_permissions refers to unknown built-in profile \
          `%s`"
         name)
  else
    match defined_profiles with
    | None ->
        Some "default_permissions requires a `[permissions]` table"
    | Some names ->
        if List.mem name names then None
        else
          Some
            (Printf.sprintf
               "default_permissions refers to undefined profile `%s`"
               name)

(* Builtin profile launch shapes in the legacy SandboxPolicy
   JSON the Linux helper already accepts (the same shapes the
   root arm builds for sandbox_mode): :read-only is managed
   read-only with restricted network, :workspace is managed
   workspace-write rooted at the command cwd with restricted
   network, :danger-full-access is Disabled with network
   enabled and no marker. Defined [permissions.<name>]
   profiles resolve in cli/core config; this covers builtins
   only. *)
let builtin_permission_profile_launch ~cwd = function
  | ":read-only" ->
      Some
        { launch_enforcement = Managed;
          launch_profile_json =
            "{\"type\":\"read-only\",\"network_access\":false}";
          launch_network_enabled = false }
  | ":workspace" ->
      Some
        { launch_enforcement = Managed;
          launch_profile_json =
            Printf.sprintf
              "{\"type\":\"workspace-write\",\"writable_roots\":[%S],\
               \"network_access\":false,\
               \"exclude_tmpdir_env_var\":false,\
               \"exclude_slash_tmp\":false}"
              cwd;
          launch_network_enabled = false }
  | ":danger-full-access" ->
      Some
        { launch_enforcement = Disabled;
          launch_profile_json = "{\"type\":\"danger-full-access\"}";
          launch_network_enabled = true }
  | _ -> None

(* SandboxState JSON: span-tracking parse so serde error
   positions (line/column of the offending value end, missing
   field at the closing brace, duplicate field at the duplicate
   value end) render verbatim. *)
type state_json =
  | SNull
  | SBool of bool
  | SNumber of string
  | SString of string
  | SArray of state_json list
  | SObject of (string * state_json) list

type state_span = { span_start : int; span_end : int }
(* span_end is one past the last byte; serde column for a value
   error is the 1-based column of its last byte. *)

exception State_json_error of string

let state_line_col text offset =
  let line = ref 1 in
  let col = ref 0 in
  for i = 0 to min offset (String.length text) - 1 do
    if text.[i] = '\n' then begin
      incr line;
      col := 0
    end
    else incr col
  done;
  (!line, !col)

let state_error_at text offset msg =
  let line, col = state_line_col text offset in
  raise
    (State_json_error
       (Printf.sprintf "%s at line %d column %d" msg line col))

let parse_state_json text =
  let n = String.length text in
  let pos = ref 0 in
  let peek () = if !pos < n then Some text.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (text.[!pos] = ' ' || text.[!pos] = '\t'
         || text.[!pos] = '\n' || text.[!pos] = '\r')
    do
      incr pos
    done
  in
  let rec parse_value () =
    skip_ws ();
    let start = !pos in
    match peek () with
    | None ->
        (* serde EOF column is the byte count, not +1. *)
        let line, col = state_line_col text !pos in
        raise
          (State_json_error
             (Printf.sprintf
                "EOF while parsing a value at line %d column %d" line
                col))
    | Some '{' ->
        incr pos;
        skip_ws ();
        if peek () = Some '}' then begin
          incr pos;
          (SObject [], { span_start = start; span_end = !pos })
        end
        else
          let rec fields acc =
            skip_ws ();
            (match peek () with
             | Some '"' -> ()
             | Some '}' ->
                 state_error_at text (!pos + 1) "trailing comma"
             | _ ->
                 state_error_at text (!pos + 1) "key must be a string");
            let key =
              match parse_value () with SString k, _ -> k | _ -> ""
            in
            skip_ws ();
            (match peek () with
             | Some ':' -> incr pos
             | _ -> state_error_at text (!pos + 1) "expected `:`");
            let value, _ = parse_value () in
            skip_ws ();
            match peek () with
            | Some ',' ->
                incr pos;
                fields ((key, value) :: acc)
            | Some '}' ->
                incr pos;
                ( SObject (List.rev ((key, value) :: acc)),
                  { span_start = start; span_end = !pos } )
            | _ ->
                state_error_at text (!pos + 1) "expected `,` or `}`"
          in
          fields []
    | Some '[' ->
        incr pos;
        skip_ws ();
        if peek () = Some ']' then begin
          incr pos;
          (SArray [], { span_start = start; span_end = !pos })
        end
        else
          let rec items acc =
            let value, _ = parse_value () in
            skip_ws ();
            match peek () with
            | Some ',' ->
                incr pos;
                items (value :: acc)
            | Some ']' ->
                incr pos;
                ( SArray (List.rev (value :: acc)),
                  { span_start = start; span_end = !pos } )
            | _ ->
                state_error_at text (!pos + 1) "expected `,` or `]`"
          in
          items []
    | Some '"' ->
        let s = parse_string () in
        (SString s, { span_start = start; span_end = !pos })
    | Some ('t' | 'f' | 'n') ->
        let word, value =
          match text.[!pos] with
          | 't' -> ("true", SBool true)
          | 'f' -> ("false", SBool false)
          | _ -> ("null", SNull)
        in
        let lw = String.length word in
        let rec check i =
          if i = lw then begin
            pos := start + lw;
            (value, { span_start = start; span_end = !pos })
          end
          else if start + i >= n then begin
            pos := n;
            let line, col = state_line_col text n in
            raise
              (State_json_error
                 (Printf.sprintf
                    "EOF while parsing a value at line %d column %d"
                    line col))
          end
          else if text.[start + i] <> word.[i] then
            state_error_at text (start + i + 1) "expected ident"
          else check (i + 1)
        in
        check 0
    | Some c when c = '-' || (c >= '0' && c <= '9') ->
        let number = parse_number () in
        (SNumber number, { span_start = start; span_end = !pos })
    | Some _ -> state_error_at text (!pos + 1) "expected value"
  and parse_string () =
    incr pos;
    let buf = Buffer.create 32 in
    let rec go () =
      if !pos >= n then begin
        let line, col = state_line_col text n in
        raise
          (State_json_error
             (Printf.sprintf
                "EOF while parsing a string at line %d column %d" line
                col))
      end;
      match text.[!pos] with
      | '"' ->
          incr pos;
          Buffer.contents buf
      | '\\' ->
          incr pos;
          if !pos >= n then go ()
          else begin
            (match text.[!pos] with
             | '"' -> Buffer.add_char buf '"'
             | '\\' -> Buffer.add_char buf '\\'
             | '/' -> Buffer.add_char buf '/'
             | 'b' -> Buffer.add_char buf '\b'
             | 'f' -> Buffer.add_char buf '\012'
             | 'n' -> Buffer.add_char buf '\n'
             | 'r' -> Buffer.add_char buf '\r'
             | 't' -> Buffer.add_char buf '\t'
             | 'u' ->
                 if !pos + 4 < n then begin
                   let hex = String.sub text (!pos + 1) 4 in
                   (match int_of_string_opt ("0x" ^ hex) with
                    | Some code when code < 0x80 ->
                        Buffer.add_char buf (Char.chr code)
                    | Some code when code < 0x800 ->
                        Buffer.add_char buf
                          (Char.chr (0xC0 lor (code lsr 6)));
                        Buffer.add_char buf
                          (Char.chr (0x80 lor (code land 0x3F)))
                    | Some code ->
                        Buffer.add_char buf
                          (Char.chr (0xE0 lor (code lsr 12)));
                        Buffer.add_char buf
                          (Char.chr
                             (0x80 lor ((code lsr 6) land 0x3F)));
                        Buffer.add_char buf
                          (Char.chr (0x80 lor (code land 0x3F)))
                    | None ->
                        state_error_at text (!pos + 1)
                          "invalid escape");
                   pos := !pos + 4
                 end
                 else
                   state_error_at text (!pos + 1) "invalid escape"
             | _ -> state_error_at text (!pos + 1) "invalid escape");
            incr pos;
            go ()
          end
      | c ->
          Buffer.add_char buf c;
          incr pos;
          go ()
    in
    go ()
  and parse_number () =
    let start = !pos in
    if peek () = Some '-' then incr pos;
    (match peek () with
     | Some '0' ->
         incr pos;
         (match peek () with
          | Some c when c >= '0' && c <= '9' ->
              state_error_at text (!pos + 1) "invalid number"
          | _ -> ())
     | Some c when c >= '1' && c <= '9' ->
         while
           match peek () with
           | Some c -> c >= '0' && c <= '9'
           | None -> false
         do
           incr pos
         done
     | _ -> state_error_at text (!pos + 1) "invalid number");
    if peek () = Some '.' then begin
      incr pos;
      while
        match peek () with
        | Some c -> c >= '0' && c <= '9'
        | None -> false
      do
        incr pos
      done
    end;
    (match peek () with
     | Some ('e' | 'E') ->
         incr pos;
         (match peek () with
          | Some ('+' | '-') -> incr pos
          | _ -> ());
         while
           match peek () with
           | Some c -> c >= '0' && c <= '9'
           | None -> false
         do
           incr pos
         done
     | _ -> ());
    String.sub text start (!pos - start)
  in
  (* Field spans for object members are recovered by re-scanning
     the raw text for member value ends in validation below via
     [state_member_spans]; the top-level span is returned here. *)
  let value, span = parse_value () in
  skip_ws ();
  if !pos <> n then
    state_error_at text (!pos + 1) "trailing characters";
  (value, span)

(* Re-scan an object/array literal's immediate member
   (key end, value end) offsets, in source order, for serde
   error positions (duplicate field reports at the duplicate
   key end; value errors at the value end). The text is
   known-valid JSON at this point. *)
let state_member_ends text =
  let n = String.length text in
  let pos = ref 0 in
  let skip_ws () =
    while
      !pos < n
      && (text.[!pos] = ' ' || text.[!pos] = '\t'
         || text.[!pos] = '\n' || text.[!pos] = '\r')
    do
      incr pos
    done
  in
  let rec skip_value () =
    skip_ws ();
    if !pos < n then
      match text.[!pos] with
      | '{' ->
          incr pos;
          skip_ws ();
          if !pos < n && text.[!pos] = '}' then incr pos
          else
            let rec members () =
              skip_value ();
              skip_ws ();
              if !pos < n && text.[!pos] = ':' then incr pos;
              skip_value ();
              skip_ws ();
              if !pos < n && text.[!pos] = ',' then begin
                incr pos;
                members ()
              end
              else if !pos < n && text.[!pos] = '}' then incr pos
            in
            members ()
      | '[' ->
          incr pos;
          skip_ws ();
          if !pos < n && text.[!pos] = ']' then incr pos
          else
            let rec items () =
              skip_value ();
              skip_ws ();
              if !pos < n && text.[!pos] = ',' then begin
                incr pos;
                items ()
              end
              else if !pos < n && text.[!pos] = ']' then incr pos
            in
            items ()
      | '"' ->
          incr pos;
          while !pos < n && text.[!pos] <> '"' do
            if text.[!pos] = '\\' then incr pos;
            if !pos < n then incr pos
          done;
          if !pos < n then incr pos
      | _ ->
          while
            !pos < n
            && (match text.[!pos] with
                | ',' | '}' | ']' | ' ' | '\t' | '\n' | '\r' ->
                    false
                | _ -> true)
          do
            incr pos
          done
  in
  skip_ws ();
  let ends = ref [] in
  (if !pos < n && (text.[!pos] = '{' || text.[!pos] = '[') then begin
     let is_object = text.[!pos] = '{' in
     incr pos;
     skip_ws ();
     if
       !pos < n
       && ((is_object && text.[!pos] = '}')
          || ((not is_object) && text.[!pos] = ']'))
     then incr pos
     else
       let rec members () =
         let key_end =
           if is_object then begin
             skip_value ();
             let key_end = !pos in
             skip_ws ();
             if !pos < n && text.[!pos] = ':' then incr pos;
             key_end
           end
           else !pos
         in
         skip_value ();
         ends := (key_end, !pos) :: !ends;
         skip_ws ();
         if !pos < n && text.[!pos] = ',' then begin
           incr pos;
           members ()
         end
       in
       members ()
   end);
  List.rev !ends

let rec state_json_to_string = function
  | SNull -> "null"
  | SBool b -> if b then "true" else "false"
  | SNumber number -> number
  | SString s -> Printf.sprintf "%S" s
  | SArray items ->
      "[" ^ String.concat "," (List.map state_json_to_string items)
      ^ "]"
  | SObject fields ->
      "{"
      ^ String.concat ","
          (List.map
             (fun (k, v) ->
               Printf.sprintf "%S:%s" k (state_json_to_string v))
             fields)
      ^ "}"

let state_field fields key = List.assoc_opt key fields

let state_network_enabled = function
  | Some (SString "enabled") -> Some true
  | Some (SString "restricted") -> Some false
  | _ -> None

let state_entry_valid = function
  | SObject entry -> (
      match (state_field entry "path", state_field entry "access") with
      | Some (SObject path), Some (SString access)
        when List.mem access [ "read"; "write"; "deny"; "none" ] -> (
          match state_field path "type" with
          | Some (SString "path") -> (
              match state_field path "path" with
              | Some (SString _) -> true
              | _ -> false)
          | Some (SString "glob_pattern") -> (
              match state_field path "pattern" with
              | Some (SString _) -> true
              | _ -> false)
          | Some (SString "special") -> (
              match state_field path "value" with
              | Some (SObject special) -> (
                  match state_field special "kind" with
                  | Some
                      (SString
                         ( "root" | "minimal" | "project_roots"
                         | "tmpdir" | "slash_tmp"
                         | "current_working_directory" | "unknown" )) ->
                      true
                  | Some (SString "inherited_metadata") -> (
                      match state_field special "source" with
                      | Some (SString _) -> true
                      | _ -> false)
                  | _ -> false)
              | _ -> false)
          | _ -> false)
      | _ -> false)
  | _ -> false

let state_entries_valid = function
  | Some (SArray entries) -> List.for_all state_entry_valid entries
  | _ -> false

(* PermissionProfileDe: tagged managed/disabled/external, or
   legacy {network?, file_system?} with unknown fields denied.
   Any mismatch is the untagged-enum error at the profile value
   end. Returns (enforcement, network_enabled) with External
   already substituted to the read-only managed launch. *)
let state_profile_launch profile =
  match profile with
  | SObject fields -> (
      match state_field fields "type" with
      | Some (SString "disabled") -> Some (Disabled, true)
      | Some (SString "external") -> (
          match state_network_enabled (state_field fields "network") with
          | Some _ -> Some (Managed, false)
          | None -> None)
      | Some (SString "managed") -> (
          match
            ( state_field fields "file_system",
              state_network_enabled (state_field fields "network") )
          with
          | Some (SObject fs), Some network -> (
              match state_field fs "type" with
              | Some (SString "unrestricted") -> Some (Managed, network)
              | Some (SString "restricted") ->
                  if state_entries_valid (state_field fs "entries")
                  then Some (Managed, network)
                  else None
              | _ -> None)
          | _ -> None)
      | Some _ -> None
      | None ->
          let keys = List.map fst fields in
          if
            not
              (List.for_all
                 (fun k -> k = "network" || k = "file_system")
                 keys)
          then None
          else
            let network =
              match state_field fields "network" with
              | None | Some SNull -> Some false
              | Some (SObject net) -> (
                  match state_field net "enabled" with
                  | None | Some SNull -> Some false
                  | Some (SBool b) -> Some b
                  | _ -> None)
              | _ -> None
            in
            let fs_ok =
              match state_field fields "file_system" with
              | None | Some SNull -> true
              | Some (SObject fs) ->
                  state_entries_valid (state_field fs "entries")
              | _ -> false
            in
            (match network with
             | Some network when fs_ok -> Some (Managed, network)
             | _ -> None))
  | _ -> None

type sandbox_state_launch = {
  state_profile : profile_launch;
  state_cwd : string;
  state_codex_linux_sandbox_exe : string option;
  state_use_legacy_landlock : bool;
  state_use_mxc : bool;
}

let state_type_name = function
  | SNull -> "null"
  | SBool b -> Printf.sprintf "boolean `%b`" b
  | SNumber number ->
      if String.contains number '.' || String.contains number 'e'
         || String.contains number 'E'
      then Printf.sprintf "floating point `%s`" number
      else Printf.sprintf "integer `%s`" number
  | SString s -> Printf.sprintf "string %S" s
  | SArray _ -> "sequence"
  | SObject _ -> "map"

let percent_decode s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if
        s.[i] = '%' && i + 2 < n
        && int_of_string_opt ("0x" ^ String.sub s (i + 1) 2) <> None
      then begin
        Buffer.add_char buf
          (Char.chr
             (Option.get
                (int_of_string_opt ("0x" ^ String.sub s (i + 1) 2))));
        go (i + 3)
      end
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

(* PathUri sandboxCwd to a native path: file:///abs and
   file:relative resolve; a non-file scheme is the serde
   unsupported-scheme error; no scheme is the relative-URL
   error; a host or Windows drive is the not-native context
   error (anyhow shape, no invalid-json prefix). *)
let state_cwd_native text value_end uri =
  let invalid msg = state_error_at text value_end msg in
  let starts prefix =
    String.length uri >= String.length prefix
    && String.sub uri 0 (String.length prefix) = prefix
  in
  if starts "file://" then
    let rest = String.sub uri 7 (String.length uri - 7) in
    if String.length rest > 0 && rest.[0] = '/' then
      let path = percent_decode rest in
      if
        String.length path >= 3
        && path.[1] >= 'A' && path.[1] <= 'Z' && path.[2] = ':'
      then
        raise
          (State_json_error
             (Printf.sprintf
                "%s\n\nCaused by:\n    '%s' is invalid on 'linux'"
                sandbox_state_cwd_not_native uri))
      else path
    else
      raise
        (State_json_error
           (Printf.sprintf
              "%s\n\nCaused by:\n    '%s' is invalid on 'linux'"
              sandbox_state_cwd_not_native uri))
  else if starts "file:" then
    percent_decode (String.sub uri 5 (String.length uri - 5))
  else
    match String.index_opt uri ':' with
    | Some i when i > 0 ->
        invalid
          (Printf.sprintf "unsupported path URI scheme `%s`"
             (String.sub uri 0 i))
    | _ -> invalid "invalid URI: relative URL without a base"

(* Parse and resolve --sandbox-state-json. Error strings are
   the full message after "Error: " (invalid-json prefix
   included, except the not-native cwd context). Field errors
   fire in source order before missing-field checks, matching
   serde derive; unknown fields are ignored; the sequence form
   [profile, exe, cwd, useLegacyLandlock?, useMxc?] is the
   serde struct sequence shape. *)
let parse_sandbox_state_json text =
  try
    let value, span = parse_state_json text in
    let ends = state_member_ends text in
    let end_at index =
      match List.nth_opt ends index with
      | Some (_, e) -> e
      | None -> span.span_end
    in
    let key_end_at index =
      match List.nth_opt ends index with
      | Some (e, _) -> e
      | None -> span.span_end
    in
    let invalid_at offset msg =
      let line, col = state_line_col text offset in
      raise
        (State_json_error
           (Printf.sprintf
              "invalid --sandbox-state-json value: %s at line %d \
               column %d"
              msg line col))
    in
    let check_profile index profile =
      match state_profile_launch profile with
      | Some launch -> launch
      | None ->
          invalid_at (end_at index)
            "data did not match any variant of untagged enum \
             PermissionProfileDe"
    in
    let check_exe index = function
      | SNull -> None
      | SString path -> Some path
      | other ->
          invalid_at (end_at index)
            (Printf.sprintf "invalid type: %s, expected path string"
               (state_type_name other))
    in
    let check_cwd index = function
      | SString uri -> (
          (* PathUri errors report one past the string value end,
             where serde has peeked the delimiter. *)
          try state_cwd_native text (end_at index + 1) uri
          with State_json_error msg ->
            if
              String.length msg >= 8
              && String.sub msg 0 8 = "invalid "
            then
              raise
                (State_json_error
                   ("invalid --sandbox-state-json value: " ^ msg))
            else if
              String.length msg >= 12
              && String.sub msg 0 12 = "unsupported "
            then
              raise
                (State_json_error
                   ("invalid --sandbox-state-json value: " ^ msg))
            else raise (State_json_error msg))
      | other ->
          invalid_at (end_at index)
            (Printf.sprintf "invalid type: %s, expected a string"
               (state_type_name other))
    in
    let check_bool index = function
      | SBool b -> b
      | other ->
          invalid_at (end_at index)
            (Printf.sprintf "invalid type: %s, expected a boolean"
               (state_type_name other))
    in
    let build profile profile_value cwd exe legacy mxc =
      let enforcement, network = profile in
      let profile_json =
        match profile_value with
        | SObject fields
          when state_field fields "type" = Some (SString "external")
          ->
            "{\"type\":\"read-only\",\"network_access\":false}"
        | _ -> state_json_to_string profile_value
      in
      { state_profile =
          { launch_enforcement = enforcement;
            launch_profile_json = profile_json;
            launch_network_enabled =
              (if enforcement = Disabled then true else network) };
        state_cwd = cwd;
        state_codex_linux_sandbox_exe = exe;
        state_use_legacy_landlock = legacy;
        state_use_mxc = mxc }
    in
    match value with
    | SObject fields ->
        let seen = ref [] in
        let profile = ref None in
        let profile_value = ref SNull in
        let cwd = ref None in
        let exe = ref None in
        let legacy = ref false in
        let mxc = ref false in
        List.iteri
          (fun index (key, field_value) ->
            if
              List.mem key
                [ "permissionProfile"; "codexLinuxSandboxExe";
                  "sandboxCwd"; "useLegacyLandlock"; "useMxc" ]
            then begin
              if List.mem key !seen then
                invalid_at (key_end_at index)
                  (Printf.sprintf "duplicate field `%s`" key);
              seen := key :: !seen;
              match key with
              | "permissionProfile" ->
                  profile := Some (check_profile index field_value);
                  profile_value := field_value
              | "codexLinuxSandboxExe" ->
                  exe := check_exe index field_value
              | "sandboxCwd" -> cwd := Some (check_cwd index field_value)
              | "useLegacyLandlock" ->
                  legacy := check_bool index field_value
              | _ -> mxc := check_bool index field_value
            end)
          fields;
        (match !profile with
         | None ->
             invalid_at span.span_end
               "missing field `permissionProfile`"
         | Some profile -> (
             match !cwd with
             | None ->
                 invalid_at span.span_end "missing field `sandboxCwd`"
             | Some cwd ->
                 Ok (build profile !profile_value cwd !exe !legacy !mxc)))
    | SArray items ->
        let count = List.length items in
        if count < 3 || count > 5 then
          invalid_at span.span_end
            (Printf.sprintf
               "invalid length %d, expected struct SandboxState \
                with 5 elements"
               count);
        let profile_value = List.nth items 0 in
        let profile = check_profile 0 profile_value in
        let exe = check_exe 1 (List.nth items 1) in
        let cwd = check_cwd 2 (List.nth items 2) in
        let legacy =
          if count > 3 then check_bool 3 (List.nth items 3) else false
        in
        let mxc =
          if count > 4 then check_bool 4 (List.nth items 4) else false
        in
        Ok (build profile profile_value cwd exe legacy mxc)
    | other ->
        invalid_at span.span_end
          (Printf.sprintf "invalid type: %s, expected struct SandboxState"
             (state_type_name other))
  with State_json_error msg ->
    if
      String.length msg >= 8 && String.sub msg 0 8 = "invalid "
      || String.length msg >= 13
         && String.sub msg 0 13 = "sandbox state"
    then Error msg
    else Error ("invalid --sandbox-state-json value: " ^ msg)

(* Readable-root / disable-network rewrite over a resolved
   state launch (debug_sandbox.rs): applies only to a
   non-Disabled base profile; disable-network forces the
   network restricted in both the marker and the profile JSON;
   readable roots append read entries to a managed restricted
   or legacy file_system entry list (deny entries keep
   precedence upstream, so an appended read does not override
   a deny). Disabled + disable-network is the validate_start
   bail, checked by the caller. *)
let apply_sandbox_state_rewrite launch ~readable_roots
    ~disable_network =
  let profile = launch.state_profile in
  if
    profile.launch_enforcement = Disabled
    || (readable_roots = [] && not disable_network)
  then launch
  else
    let parsed, _ = parse_state_json profile.launch_profile_json in
    let rewrite_fields fields =
      let fields =
        if disable_network then
          match state_field fields "type" with
          | Some (SString "managed") ->
              List.map
                (fun (k, v) ->
                  if k = "network" then (k, SString "restricted")
                  else (k, v))
                fields
          | Some (SString "read-only") ->
              List.map
                (fun (k, v) ->
                  if k = "network_access" then (k, SBool false)
                  else (k, v))
                fields
          | _ ->
              ("network", SObject [ ("enabled", SBool false) ])
              :: List.filter (fun (k, _) -> k <> "network") fields
        else fields
      in
      if readable_roots = [] then fields
      else
        let root_entries =
          List.map
            (fun root ->
              SObject
                [ ( "path",
                    SObject
                      [ ("type", SString "path");
                        ("path", SString root) ] );
                  ("access", SString "read") ])
            readable_roots
        in
        let append_entries fs_fields =
          List.map
            (fun (k, v) ->
              if k = "entries" then
                match v with
                | SArray entries -> (k, SArray (entries @ root_entries))
                | _ -> (k, v)
              else (k, v))
            fs_fields
        in
        match state_field fields "file_system" with
        | Some (SObject fs) ->
            List.map
              (fun (k, v) ->
                if k = "file_system" then
                  (k, SObject (append_entries fs))
                else (k, v))
              fields
        | _ -> fields
    in
    let profile_json =
      match parsed with
      | SObject fields -> state_json_to_string (SObject (rewrite_fields fields))
      | _ -> profile.launch_profile_json
    in
    { launch with
      state_profile =
        { profile with
          launch_profile_json = profile_json;
          launch_network_enabled =
            profile.launch_network_enabled && not disable_network } }

(* ---- pass 11 supply: defined profiles + launch selection ----
   Root consumed the pass 10 supply (4eb5cbd9): builtin -P and
   --sandbox-state-json effects flipped (verdicts 440/441 pass
   11 acceptance). Remaining true-diffs are the config-driven
   paths root does not consume yet: 443 default_permissions
   from -c / config file (builtin or defined) has no effect,
   444 a defined [permissions.<name>] without
   default_permissions fails occx config load before -P can
   supply it, and new 446 an ambient sandbox_mode in the
   config file is honored where upstream forces read-only
   unless sandbox_mode arrives as a -c override or permission
   profiles are active (debug_sandbox.rs
   load_debug_sandbox_config: -P is pushed as a
   default_permissions cli override before config load, then
   config_uses_permission_profiles / legacy-override decide
   the forced-read-only second pass). The pure layer below is
   the sandbox-side supply for that consumption: launch-source
   selection in upstream precedence, the profiles-without-
   default gate over the effective selection (-P already
   injected), and defined-profile resolution (extends chain,
   builtin parents, filesystem entries, network, workspace
   roots) into the managed profile JSON the helper accepts.
   Root extracts the [permissions] table from effective config
   into defined_permission_profile records; scoped filesystem
   tables flatten to "<key>/<subpath>" keys. ococ has no
   debug-sandbox equivalent (overlap registered only). *)

type defined_permission_profile = {
  profile_extends : string option;
  (* (path-or-special, access) in config order; access is the
     TOML spelling read/write/none (deny accepted). Special
     keys: :root :minimal :workspace_roots :project_roots
     :tmpdir :slash_tmp, optionally scoped ":workspace_roots/
     <subpath>"; glob keys keep their pattern spelling. *)
  profile_filesystem : (string * string) list;
  profile_network_enabled : bool option;
  (* Enabled workspace_roots entries only. *)
  profile_workspace_roots : string list;
}

let empty_defined_permission_profile =
  { profile_extends = None; profile_filesystem = [];
    profile_network_enabled = None; profile_workspace_roots = [] }

(* Launch-source precedence (debug_sandbox.rs): a sandbox
   state wins outright; -P is injected as the
   default_permissions override so it beats a config
   default_permissions and any sandbox_mode; a -c
   default_permissions beats a -c sandbox_mode override in
   either order (pass 11 real-run), but a -c sandbox_mode
   override beats a config-file default_permissions (config
   :workspace + -c sandbox_mode='read-only' is denied, config
   :read-only + -c sandbox_mode='workspace-write' writes);
   a config-file default_permissions beats an ambient
   config-file sandbox_mode; otherwise the forced
   read-only default applies and an ambient config-file
   sandbox_mode is ignored (verdict 446). *)
type sandbox_launch_source =
  | Launch_from_state
  | Launch_from_profile_name of string
  | Launch_from_default_permissions of string
  | Launch_from_legacy_sandbox_mode_override
  | Launch_forced_read_only

let select_sandbox_launch_source ~state_present ~profile_name
    ~cli_default_permissions ~config_default_permissions
    ~cli_sandbox_mode_override =
  if state_present then Launch_from_state
  else
    match profile_name with
    | Some name -> Launch_from_profile_name name
    | None -> (
        match cli_default_permissions with
        | Some name -> Launch_from_default_permissions name
        | None ->
            if cli_sandbox_mode_override then
              Launch_from_legacy_sandbox_mode_override
            else
              match config_default_permissions with
              | Some name -> Launch_from_default_permissions name
              | None -> Launch_forced_read_only)

(* The [permissions]-without-default gate (core config
   mod.rs), evaluated over the effective selection: -P has
   already been injected as default_permissions, so a defined
   profile selected by -P does not trip it (verdict 444); an
   empty [permissions] table defines no profiles and does not
   trip it either (pass 11: empty table + -P nosuch is the
   undefined-profile error, empty table alone runs); a legacy
   sandbox_mode selection suppresses it. *)
let permissions_profiles_gate_error ~defined_profile_count
    ~effective_default_permissions ~legacy_sandbox_mode_selected =
  if
    defined_profile_count > 0
    && effective_default_permissions = None
    && not legacy_sandbox_mode_selected
  then
    Some
      "config defines `[permissions]` profiles but does not set \
       `default_permissions`"
  else None

(* Builtin parent filesystem entries (extensible_builtin_
   parent_profile: :read-only and :workspace only;
   :danger-full-access is not extensible). *)
let builtin_parent_filesystem = function
  | ":read-only" -> Some [ (":root", "read") ]
  | ":workspace" ->
      Some
        [ (":root", "read"); (":workspace_roots", "write");
          (":tmpdir", "write"); (":slash_tmp", "write") ]
  | _ -> None

let profile_entry_json ~cwd ~workspace_roots (key, access) =
  let access = if access = "none" then "deny" else access in
  let special kind =
    Printf.sprintf
      "{\"path\":{\"type\":\"special\",\"value\":{\"kind\":%S}},\
       \"access\":%S}"
      kind access
  in
  let path_entry path =
    Printf.sprintf
      "{\"path\":{\"type\":\"path\",\"path\":%S},\"access\":%S}" path
      access
  in
  let scoped prefix =
    if
      String.length key > String.length prefix
      && String.sub key 0 (String.length prefix) = prefix
      && key.[String.length prefix] = '/'
    then
      Some
        (String.sub key (String.length prefix + 1)
           (String.length key - String.length prefix - 1))
    else None
  in
  match key with
  | ":root" -> [ special "root" ]
  | ":minimal" -> [ special "minimal" ]
  | ":tmpdir" -> [ special "tmpdir" ]
  | ":slash_tmp" -> [ special "slash_tmp" ]
  | ":workspace_roots" | ":project_roots" ->
      (* Materialize project roots: cwd plus configured roots,
         the with_materialized_project_roots step. *)
      List.map path_entry (cwd :: workspace_roots)
  | _ -> (
      match scoped ":workspace_roots" with
      | Some subpath ->
          List.map
            (fun root -> path_entry (root ^ "/" ^ subpath))
            (cwd :: workspace_roots)
      | None -> (
          match scoped ":project_roots" with
          | Some subpath ->
              List.map
                (fun root -> path_entry (root ^ "/" ^ subpath))
                (cwd :: workspace_roots)
          | None ->
              if
                String.contains key '*' || String.contains key '?'
                || String.contains key '['
              then
                [ Printf.sprintf
                    "{\"path\":{\"type\":\"glob_pattern\",\
                     \"pattern\":%S},\"access\":%S}"
                    key access ]
              else
                let path =
                  if String.length key > 0 && key.[0] = '/' then key
                  else cwd ^ "/" ^ key
                in
                [ path_entry path ]))

(* Resolve a builtin or defined profile name to a launch.
   [defined_profiles] is None when the effective config has
   no [permissions] table, Some entries otherwise (possibly
   empty). Errors are the upstream wordings verbatim
   (permissions.rs / permissions_toml.rs resolution errors).
   Child filesystem entries override parent entries with the
   same key; child network/workspace-roots override when
   present. A defined profile with no filesystem entries
   compiles to a restricted profile with no entries (upstream
   warns; the launch itself is that empty restricted set). *)
let permission_profile_launch ~cwd ~defined_profiles name =
  match builtin_permission_profile_launch ~cwd name with
  | Some launch -> Ok launch
  | None ->
      if String.length name > 0 && name.[0] = ':' then
        Error
          (Printf.sprintf
             "default_permissions refers to unknown built-in \
              profile `%s`"
             name)
      else
        match defined_profiles with
        | None ->
            Error "default_permissions requires a `[permissions]` table"
        | Some profiles -> (
            let rec resolve visited name =
              if List.mem name visited then
                let rec from_cycle = function
                  | x :: xs when x = name -> x :: xs
                  | _ :: xs -> from_cycle xs
                  | [] -> []
                in
                Error
                  (Printf.sprintf
                     "permissions profile inheritance cycle \
                      detected: %s"
                     (String.concat " -> "
                        (from_cycle visited @ [ name ])))
              else
                match List.assoc_opt name profiles with
                | None ->
                    if visited = [] then
                      Error
                        (Printf.sprintf
                           "default_permissions refers to undefined \
                            profile `%s`"
                           name)
                    else
                      Error
                        (Printf.sprintf
                           "permissions profile `%s` extends \
                            undefined profile `%s`"
                           (List.hd (List.rev visited)) name)
                | Some profile -> (
                    match profile.profile_extends with
                    | None -> Ok profile
                    | Some parent -> (
                        match builtin_parent_filesystem parent with
                        | Some entries ->
                            Ok
                              { profile with
                                profile_filesystem =
                                  List.filter
                                    (fun (key, _) ->
                                      not
                                        (List.mem_assoc key
                                           profile.profile_filesystem))
                                    entries
                                  @ profile.profile_filesystem }
                        | None ->
                            if
                              String.length parent > 0
                              && parent.[0] = ':'
                            then
                              Error
                                (Printf.sprintf
                                   "permissions profile `%s` cannot \
                                    extend unsupported built-in \
                                    profile `%s`"
                                   name parent)
                            else
                              match resolve (visited @ [ name ]) parent with
                              | Error _ as e -> e
                              | Ok parent_profile ->
                                  let filesystem =
                                    List.filter
                                      (fun (key, _) ->
                                        not
                                          (List.mem_assoc key
                                             profile.profile_filesystem))
                                      parent_profile.profile_filesystem
                                    @ profile.profile_filesystem
                                  in
                                  Ok
                                    { profile_extends = None;
                                      profile_filesystem = filesystem;
                                      profile_network_enabled =
                                        (match
                                           profile.profile_network_enabled
                                         with
                                        | Some _ as v -> v
                                        | None ->
                                            parent_profile
                                              .profile_network_enabled);
                                      profile_workspace_roots =
                                        (if
                                           profile.profile_workspace_roots
                                           <> []
                                         then
                                           profile.profile_workspace_roots
                                         else
                                           parent_profile
                                             .profile_workspace_roots) }))
            in
            match resolve [] name with
            | Error _ as e -> e
            | Ok profile ->
                let entries =
                  List.concat_map
                    (profile_entry_json ~cwd
                       ~workspace_roots:profile.profile_workspace_roots)
                    profile.profile_filesystem
                in
                let network_enabled =
                  profile.profile_network_enabled = Some true
                in
                Ok
                  { launch_enforcement = Managed;
                    launch_profile_json =
                      Printf.sprintf
                        "{\"type\":\"managed\",\"file_system\":\
                         {\"type\":\"restricted\",\"entries\":[%s]},\
                         \"network\":%S}"
                        (String.concat "," entries)
                        (if network_enabled then "enabled"
                         else "restricted");
                    launch_network_enabled = network_enabled })
