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
let spawn_and_wait ~cwd ~env ~exe ~argv =
  let env_array =
    Array.of_list (List.map (fun (k, v) -> k ^ "=" ^ v) env)
  in
  let read_fd, write_fd = Unix.pipe ~cloexec:true () in
  match Unix.fork () with
  | 0 ->
      Unix.close read_fd;
      (try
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
      let buf = Bytes.create 16 in
      let n = Unix.read read_fd buf 0 16 in
      Unix.close read_fd;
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
    ?(sandbox_state_disable_network = false) cmd =
  match validate_start cmd ~sandbox_state_disable_network with
  | Error e ->
      Printf.eprintf "Error: %s\n%!" e;
      1
  | Ok () -> (
      match cmd.enforcement with
      | Disabled | External ->
          let program = List.hd cmd.command in
          spawn_and_wait ~cwd:cmd.command_cwd ~env:(child_env cmd)
            ~exe:program ~argv:cmd.command
      | Managed -> (
          match linux_helper_argv cmd with
          | Error e ->
              Printf.eprintf "Error: %s\n%!" e;
              1
          | Ok (exe, argv) ->
              spawn_and_wait ~cwd:cmd.command_cwd
                ~env:(child_env cmd) ~exe ~argv))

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
