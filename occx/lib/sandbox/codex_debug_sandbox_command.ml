(* debug-sandbox command body (codex sandbox): run a command under
   the Linux sandbox helper and exit with its wait status.

   Upstream: codex-rs/cli/src/debug_sandbox.rs
   (run_command_under_linux_sandbox / start_command_under_linux_
   sandbox, seatbelt/windows off-platform refusals) over
   codex-rs/sandboxing/src/{manager,linux}.rs prepare. Baseline:
   openai/codex HEAD 52baeae.

   The cli/core lines own config loading, permission-profile
   resolution from the configuration stack, and subcommand
   dispatch; this module is the sandbox-side entry they call once
   the profile JSON and helper executable are resolved. The helper
   is exec'd with the codex-linux-sandbox argv0 alias so its
   arg0 dispatch enters Codex_linux_sandbox.run_main; spawning it
   under the binary's own name was the differential D1 failure.
   ococ has no debug-sandbox code to reuse. *)

type linux_sandbox_command = {
  sandbox_exe : string option;
  sandbox_policy_cwd : string;
  command_cwd : string;
  permission_profile_json : string;
  transparent_tcp : bool;
  use_legacy_landlock : bool;
  managed_network_json : string option;
  expected_cwd_identity : string option;
  inherit_pid_namespace : bool;
  command : string list;
}

(* prepare_linux argv + arg0 (Codex_sandbox_manager), as a plain
   (program, argv) pair ready for exec: argv[0] is the alias. *)
let linux_helper_argv cmd =
  let req : Codex_sandbox_manager.sandbox_exec_request =
    { command = cmd.command;
      native_program = None;
      attached_fds = [];
      cwd = cmd.command_cwd;
      sandbox_policy_cwd = cmd.sandbox_policy_cwd;
      env = [];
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

(* StartedSandboxChild::wait_and_exit: fork the helper, forward
   its exit code; a signal death exits 128+signal. Returns the
   process exit code for the cli dispatch. *)
let run_command_under_linux_sandbox cmd =
  match linux_helper_argv cmd with
  | Error e ->
      Printf.eprintf "Error: %s\n%!" e;
      1
  | Ok (exe, argv) -> (
      match Unix.fork () with
      | 0 ->
          (try Unix.chdir cmd.command_cwd with _ -> ());
          (try Unix.execvp exe (Array.of_list argv)
           with Unix.Unix_error (error, _, _) ->
             Printf.eprintf "Error: failed to execute %s: %s\n%!" exe
               (Unix.error_message error);
             exit 1)
      | pid ->
          let _, status = Codex_linux_sandbox.wait_for_child pid in
          (match status with
           | Unix.WEXITED n -> n
           | Unix.WSIGNALED signal ->
               128 + Codex_linux_sandbox.os_signal_number signal
           | Unix.WSTOPPED signal ->
               128 + Codex_linux_sandbox.os_signal_number signal))

(* Off-platform arms (debug_sandbox.rs cfg refusals, verbatim). *)
let seatbelt_only_on_macos = "Seatbelt sandbox is only available on macOS"
let windows_only_on_windows = "Windows sandbox is only available on Windows"

let run_command_under_seatbelt () =
  Printf.eprintf "Error: %s\n%!" seatbelt_only_on_macos;
  1

let run_command_under_windows_sandbox () =
  Printf.eprintf "Error: %s\n%!" windows_only_on_windows;
  1

(* Platform arm selection for the cli dispatch effect
   (cli/src/main.rs Sandbox arm + dispatch_arms ae_run_sandbox
   shape): the integrator resolves config/profile and hands the
   resolved command here with the host OS name; this never
   returns -- wait_and_exit semantics exit with the child's
   code, off-platform arms exit 1 with the refusal wording, and
   an unknown OS bails with the upstream unsupported wording.
   On this Linux host only the linux arm can run; seatbelt /
   windows names arrive only if the integrator misroutes. *)
let sandbox_unsupported_os =
  "`codex sandbox` is not supported on this operating system"

let run_sandbox_arm ~os cmd =
  match os with
  | "linux" -> exit (run_command_under_linux_sandbox cmd)
  | "macos" -> exit (run_command_under_seatbelt ())
  | "windows" -> exit (run_command_under_windows_sandbox ())
  | _ ->
      Printf.eprintf "Error: %s\n%!" sandbox_unsupported_os;
      exit 1
