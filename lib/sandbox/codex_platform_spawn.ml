(* Platform session spawn semantics, full surface: seatbelt /
   Windows restricted-token + elevated / MXC.

   Upstream (openai/codex 52baeae):
   - codex-rs/sandboxing/src/spawn.rs (spawn_process backend
     selection, WindowsSandboxSpawnRequest -> session request)
   - codex-rs/sandboxing/src/manager.rs (SandboxTransformError
     wording, backend prepare dispatch)
   - codex-rs/sandboxing/src/seatbelt.rs (create_seatbelt_command_args
     argv shape; profile text in Codex_seatbelt_windows)
   - codex-rs/sandboxing/src/windows.rs, windows_mxc.rs (prepare,
     MXC metrics/first-report)
   - codex-rs/windows-sandbox-rs/src/unified_exec/{mod.rs,
     backends/{legacy,elevated,windows_common}.rs} (session spawn,
     backend selection refusals, ConPTY/runner error wording)
   - codex-rs/mxc-sandbox/src/{lib,transport,availability,native,
     windows,policy}.rs (MXC argv, env transport, exit codes,
     policy error taxonomy)
   - codex-rs/windows-sandbox-rs/src/environment_transport.rs
     (bounded launcher env encoding)

   Linux host: every platform arm is transcribed as argv/profile/
   error-classification semantics and is inert here (the spawn
   decision returns the upstream off-platform wording). Reuse:
   spawn request types + backend selection from
   Codex_sandbox_integrity, seatbelt/windows prepare shapes from
   Codex_seatbelt_windows, MXC first-report from
   Codex_session_spawn. ococ has no platform sandbox code; C stub
   shape for pipe/PTY follows ococ lib/spawn_stubs.c (see
   sandbox_stubs.c). *)

module I = Codex_sandbox_integrity
module M = Codex_sandbox_manager
module S = Codex_seatbelt_windows

type host_platform = Host_linux | Host_macos | Host_windows

let host_platform = Host_linux

(* ---- SandboxTransformError wording (manager.rs) ---- *)

type sandbox_transform_error =
  | Seatbelt_preparation of string
  | Seatbelt_unavailable
  | Windows_mxc_preparation of string
  | Windows_preparation of string
  | Linux_preparation of string

let sandbox_transform_error_to_string = function
  | Seatbelt_preparation err ->
      Printf.sprintf "failed to prepare Seatbelt sandbox: %s" err
  | Seatbelt_unavailable -> "seatbelt sandbox is only available on macOS"
  | Windows_mxc_preparation err -> err
  | Windows_preparation err -> err
  | Linux_preparation err -> err

(* ---- spawn.rs: full decision incl. platform arms ---- *)

type spawn_plan =
  | Plan_pty (* tty, terminal-query responder wraps output *)
  | Plan_pipe_stdin_open
  | Plan_pipe_no_stdin
  | Plan_windows_session of windows_session_request
  | Plan_seatbelt_wrapped (* already wrapped in prepare; plain spawn *)

and windows_session_request = {
  permission_profile_json : string;
  workspace_roots : string list;
  codex_home : string;
  command : string list; (* program :: args *)
  cwd : string;
  env : (string * string) list;
  windows_sandbox_level : I.windows_sandbox_level;
  proxy_enforced : bool;
  network_proxy_restricting_sid : string option;
  proxy_settings_mode : string;
  timeout_ms : int option;
  read_roots_override : string list option;
  read_roots_include_platform_defaults : bool;
  write_roots_override : string list option;
  deny_read_paths_override : string list;
  deny_write_paths_override : string list;
  tty : bool;
  stdin_open : bool;
}

let missing_windows_spawn_request_error = "missing Windows sandbox spawn request"
let windows_codex_home_error = "windows sandbox: failed to resolve codex_home"
let windows_program_not_utf8_error = "Windows sandbox program path is not UTF-8"

let windows_spawn_unavailable_error =
  "Windows sandbox process spawn is unavailable on this platform"

(* spawn_process: WindowsRestrictedToken builds the session request
   (overrides default: read/write override None, platform-defaults
   false, deny overrides empty); off Windows it bails. Seatbelt and
   Linux wrapping already happened in prepare, so their session
   spawn is the plain PTY/pipe path. tty wraps the terminal-query
   responder (finish_spawn). *)
let spawn_plan_of_request ~platform ~codex_home (req : I.spawn_request) =
  if req.I.sandbox = M.Windows_restricted_token then
    match platform with
    | Host_windows -> (
        match req.I.windows_sandbox with
        | None -> Error missing_windows_spawn_request_error
        | Some windows -> (
            match codex_home with
            | None -> Error windows_codex_home_error
            | Some codex_home ->
                let overrides = windows.I.filesystem_overrides in
                Ok
                  (Plan_windows_session
                     { permission_profile_json =
                         windows.I.permission_profile_json;
                       workspace_roots = windows.I.workspace_roots;
                       codex_home;
                       command = req.I.program :: req.I.args;
                       cwd = req.I.cwd;
                       env = req.I.env;
                       windows_sandbox_level =
                         windows.I.windows_sandbox_level;
                       proxy_enforced = windows.I.proxy_enforced;
                       network_proxy_restricting_sid =
                         windows.I.network_proxy_restricting_sid;
                       proxy_settings_mode = windows.I.proxy_settings_mode;
                       timeout_ms = None;
                       (* overrides map field-for-field (spawn.rs):
                          Some [] stays Some [], deny lists and
                          platform-defaults are carried *)
                       read_roots_override =
                         Option.bind overrides (fun o ->
                             o.M.read_roots_override);
                       read_roots_include_platform_defaults =
                         (match overrides with
                          | Some o ->
                              o.M.read_roots_include_platform_defaults
                          | None -> false);
                       write_roots_override =
                         Option.bind overrides (fun o ->
                             o.M.write_roots_override);
                       deny_read_paths_override =
                         (match overrides with
                          | Some o -> o.M.additional_deny_read_paths
                          | None -> []);
                       deny_write_paths_override =
                         (match overrides with
                          | Some o -> o.M.additional_deny_write_paths
                          | None -> []);
                       tty = req.I.tty;
                       stdin_open = req.I.stdin_open })))
    | Host_linux | Host_macos -> Error windows_spawn_unavailable_error
  else if req.I.tty then Ok Plan_pty
  else if req.I.stdin_open then Ok Plan_pipe_stdin_open
  else Ok Plan_pipe_no_stdin

let spawn_wraps_terminal_queries (req : I.spawn_request) = req.I.tty
let spawn_tracing_name = "codex.process.spawn"

(* ---- seatbelt session argv (seatbelt.rs) ---- *)

let seatbelt_executable = "/usr/bin/sandbox-exec"

(* create_seatbelt_command_args output shape: sandbox-exec, then
   -p <profile> or -f <profile-file>, -D NAME=value parameters in
   declaration order, --, then the command argv verbatim. Profile
   assembly itself is Codex_seatbelt_windows
   .create_seatbelt_command_args_with_profile. *)
type seatbelt_profile_source =
  | Seatbelt_profile_inline of string
  | Seatbelt_profile_file of string

let seatbelt_session_argv ~profile ~parameters ~command =
  let profile_args =
    match profile with
    | Seatbelt_profile_inline text -> [ "-p"; text ]
    | Seatbelt_profile_file path -> [ "-f"; path ]
  in
  let parameter_args =
    List.concat_map
      (fun (name, path) -> [ "-D"; Printf.sprintf "%s=%s" name path ])
      parameters
  in
  seatbelt_executable :: (profile_args @ parameter_args @ ("--" :: command))

(* Manager dispatch: MacosSeatbelt prepare is macOS-only; elsewhere
   SeatbeltUnavailable. SeatbeltPreparation wraps profile errors. *)
let seatbelt_prepare_decision ~platform ~profile_result =
  match platform with
  | Host_macos -> (
      match profile_result with
      | Ok argv -> Ok argv
      | Error err -> Error (Seatbelt_preparation err))
  | Host_linux | Host_windows -> Error Seatbelt_unavailable

(* ---- Windows unified-exec backend selection ---- *)

type windows_backend = Backend_elevated | Backend_legacy

let managed_networking_requires_elevated =
  "managed networking requires the elevated Windows sandbox backend"

let restricting_sid_requires_elevated =
  "network proxy restricting SID requires the elevated Windows sandbox backend"

let restricted_read_only_requires_elevated =
  "Restricted read-only access requires the elevated Windows sandbox backend"

let deny_read_overrides_require_elevated =
  "deny-read overrides require the elevated Windows sandbox backend"

(* spawn_windows_sandbox_session_with_desktop: Elevated level goes
   to the runner-IPC backend; every other level is legacy
   restricted-token, which refuses managed networking and a
   restricting SID before spawning. Legacy additionally refuses
   restricted read-only profiles and deny-read overrides. *)
let windows_backend_of_request (req : windows_session_request)
    ~restricted_read_only =
  match req.windows_sandbox_level with
  | I.Elevated -> Ok Backend_elevated
  | I.Disabled | I.Restricted_token ->
      if req.proxy_enforced then Error managed_networking_requires_elevated
      else if req.network_proxy_restricting_sid <> None then
        Error restricting_sid_requires_elevated
      else if restricted_read_only then
        Error restricted_read_only_requires_elevated
      else if req.deny_read_paths_override <> [] then
        Error deny_read_overrides_require_elevated
      else Ok Backend_legacy

(* Legacy/elevated session error wording (backends/*.rs), verbatim. *)
let legacy_missing_process_job_error =
  "spawned ConPTY is missing its process job"

let legacy_missing_stderr_handle_error =
  "separate stderr handle should be present"

let legacy_missing_stderr_channel_error =
  "separate stderr channel should be present"

let legacy_write_file_error err = Printf.sprintf "WriteFile failed: %s" err

let legacy_write_file_zero_bytes_error =
  "WriteFile returned success but wrote 0 bytes"

let legacy_conpty_lock_error = "failed to lock ConPTY handle"
let legacy_not_pty_error = "process is not attached to a PTY"

let legacy_terminate_tree_error err =
  Printf.sprintf "legacy spawn failed to terminate process tree: %s" err

let legacy_preserve_descendants_error err =
  Printf.sprintf
    "legacy spawn failed to preserve descendants after root exit: %s" err

let elevated_runner_handshake_error err =
  Printf.sprintf "runner handshake task failed: %s" err

let runner_read_failed_error err = Printf.sprintf "runner read failed: %s" err
let runner_resize_pipe_closed_error = "runner resize pipe closed"
let runner_error_line message = Printf.sprintf "runner error: %s\n" message

(* Session shape shared by both backends: tty = ConPTY with resize
   pipe, stdin_open = runner/legacy stdin writer task, exit code
   from the job/runner, private desktop name optional. *)
type windows_session_shape = {
  use_conpty : bool;
  stdin_writer : bool;
  private_desktop_name : string option;
}

let windows_session_shape (req : windows_session_request) ~private_desktop_name =
  { use_conpty = req.tty;
    stdin_writer = req.stdin_open;
    private_desktop_name }

(* ---- MXC (mxc-sandbox + sandboxing windows_mxc.rs) ---- *)

let mxc_arg1 = "--__codex-windows-mxc"
let mxc_missing_executable_error = "missing Codex executable path"

let mxc_unicode_policy_cwd_error =
  "MXC requires a Unicode policy working directory"

let mxc_dedicated_ports_error =
  "MXC managed networking requires dedicated proxy ports"

let mxc_nonzero_ports_error = "MXC proxy ports must be nonzero"

let mxc_client_only_loopback_unsupported =
  "MXC cannot enforce managed networking with allow_local_binding=false: \
   native host-loopback access is bidirectional"

let mxc_invalid_launcher_request_error = "invalid MXC launcher request"
let mxc_unicode_env_names_error = "MXC requires Unicode environment variable names"
let mxc_unicode_env_values_error =
  "MXC requires Unicode environment variable values"

let mxc_requires_windows_message = "MXC sandbox execution requires Windows"
let mxc_command_timed_out_error = "MXC command timed out"
let mxc_waiting_error = "waiting for the MXC command"

let mxc_launcher_error_line err = Printf.sprintf "MXC launcher: %s" err

(* validate_managed_network, in upstream order. *)
let mxc_validate_managed_network ~loopback_ports ~allow_local_binding =
  if loopback_ports = [] then Error mxc_dedicated_ports_error
  else if List.mem 0 loopback_ports then Error mxc_nonzero_ports_error
  else if not allow_local_binding then
    Error mxc_client_only_loopback_unsupported
  else Ok ()

(* create_command_args: argv is [arg1] plus the resolved CODEX_HOME
   when present; the command/policy payload travels in bounded
   launcher-only env vars (environment_transport) that the helper
   scrubs before starting the sandboxed command.
   default_child_env = every env key is a transport key. *)
type mxc_command_payload = {
  permission_profile_json : string;
  sandbox_policy_cwd : string;
  managed_network : bool;
  command : string list;
  default_child_env : bool;
}

let mxc_create_command_args ~sandbox_policy_cwd_is_unicode ~managed_network
    ~loopback_ports ~allow_local_binding ~codex_home =
  if not sandbox_policy_cwd_is_unicode then
    Error mxc_unicode_policy_cwd_error
  else
    let network_check =
      if managed_network then
        mxc_validate_managed_network ~loopback_ports ~allow_local_binding
      else Ok ()
    in
    match network_check with
    | Error e -> Error e
    | Ok () ->
        Ok
          (mxc_arg1
           :: (match codex_home with Some home -> [ home ] | None -> []))

(* windows_mxc prepare: missing exe is a preparation error; the
   wrapped command is exe :: args; helper-metadata metrics compare
   the install stamp (same/changed/unknown), parents/parents_changed
   counted once per parent process. *)
let mxc_prepare_command ~sandbox_exe ~args =
  match sandbox_exe with
  | None -> Error (Windows_mxc_preparation mxc_missing_executable_error)
  | Some exe -> Ok (exe :: args)

let mxc_helper_metadata_metric = "codex.windows_mxc.helper_metadata"
let mxc_parents_metric = "codex.windows_mxc.parents"
let mxc_parents_changed_metric = "codex.windows_mxc.parents_changed"
let mxc_available_metric = "codex.windows_mxc.available"

let mxc_helper_metadata_outcome = function
  | Some true -> "same"
  | Some false -> "changed"
  | None -> "unknown"

(* availability: probe must succeed, carry no error, and report the
   base container API present; cached once. Off Windows: false. *)
let mxc_is_available ~platform ~probe_ok ~probe_error ~base_container_api_present =
  match platform with
  | Host_windows -> probe_ok && (not probe_error) && base_container_api_present
  | Host_linux | Host_macos -> false

(* spawn_exit_code: launcher diagnostics outside common exit codes.
   CreateProcessSecurityEnvironment preserves the Win32 number for
   HRESULT_FROM_WIN32 (0x8007xxxx) as 1_100_000 + win32, else
   1_000_006; BackendUnavailable 1_000_002, PolicyValidation
   1_000_003, MalformedRequest 1_000_004, other 1_000_005.
   run_main prepare failure exits 1_000_001, wait failure 1,
   off-Windows 1 with the requires-Windows message. *)
type mxc_error_code =
  | Mxc_backend_unavailable
  | Mxc_policy_validation
  | Mxc_malformed_request
  | Mxc_other_error

let mxc_spawn_exit_code ~operation ~native_code ~code =
  if operation = Some "CreateProcessSecurityEnvironment" then
    match native_code with
    | Some hex
      when String.length hex = 10
           && String.sub hex 0 6 = "0x8007" -> (
        match int_of_string_opt ("0x" ^ String.sub hex 6 4) with
        | Some win32 -> 1_100_000 + win32
        | None -> 1_000_006)
    | _ -> 1_000_006
  else
    match code with
    | Mxc_backend_unavailable -> 1_000_002
    | Mxc_policy_validation -> 1_000_003
    | Mxc_malformed_request -> 1_000_004
    | Mxc_other_error -> 1_000_005

let mxc_prepare_exit_code = 1_000_001
let mxc_wait_failure_exit_code = 1
let mxc_off_windows_exit_code = 1

(* transport encode: host-owned SystemDrive/LOCALAPPDATA (and
   SystemRoot for default child env) must be nonempty Unicode;
   existing case-insensitive spellings are replaced. Decode scrubs
   the transport vars and clears env for default_child_env. *)
let mxc_host_env_keys ~default_child_env =
  [ "SystemDrive"; "LOCALAPPDATA" ]
  @ if default_child_env then [ "SystemRoot" ] else []

let mxc_host_env_error key =
  Printf.sprintf "MXC requires nonempty Unicode host %s" key

let mxc_transport_encode_env ~default_child_env ~host_env env =
  let rec go keys env =
    match keys with
    | [] -> Ok env
    | key :: rest -> (
        match List.assoc_opt key host_env with
        | Some value when value <> "" ->
            let env =
              List.filter
                (fun (name, _) ->
                  String.lowercase_ascii name <> String.lowercase_ascii key)
                env
            in
            go rest ((key, value) :: env)
        | _ -> Error (mxc_host_env_error key))
  in
  go (mxc_host_env_keys ~default_child_env) env

(* policy.rs error taxonomy (PolicyError). *)
type mxc_policy_error =
  | Mxc_empty_command
  | Mxc_unsupported_symbolic_path
  | Mxc_relative_policy_cwd
  | Mxc_relative_command_cwd
  | Mxc_policy_resolution of string
  | Mxc_non_unicode_command_cwd
  | Mxc_non_unicode_policy_path
  | Mxc_indeterminate_volume_alias of string
  | Mxc_conflicting_volume_denial of string
  | Mxc_enumerate_volume of string

let mxc_policy_error_kind = function
  | Mxc_empty_command -> "empty_command"
  | Mxc_unsupported_symbolic_path -> "unsupported_symbolic_path"
  | Mxc_relative_policy_cwd -> "relative_policy_cwd"
  | Mxc_relative_command_cwd -> "relative_command_cwd"
  | Mxc_policy_resolution _ -> "policy_resolution"
  | Mxc_non_unicode_command_cwd -> "non_unicode_command_cwd"
  | Mxc_non_unicode_policy_path -> "non_unicode_policy_path"
  | Mxc_indeterminate_volume_alias _ -> "indeterminate_volume_alias"
  | Mxc_conflicting_volume_denial _ -> "conflicting_volume_denial"
  | Mxc_enumerate_volume _ -> "enumerate_volume"

(* prepare_file_system_policy order: materialize temporary paths,
   expand deny globs, full-disk-write short-circuit, then volume
   roots + implicit read roots materialization. *)
type mxc_fs_policy_stage =
  | Mxc_materialize_temporary_paths
  | Mxc_expand_deny_globs
  | Mxc_full_disk_write_short_circuit
  | Mxc_materialize_volume_roots

let mxc_fs_policy_stages ~has_full_disk_write =
  [ Mxc_materialize_temporary_paths; Mxc_expand_deny_globs ]
  @
  if has_full_disk_write then [ Mxc_full_disk_write_short_circuit ]
  else [ Mxc_materialize_volume_roots ]

(* native launch: inherited stdio, job ownership, spawn/wait phase
   logging, Exited(code) passthrough, TimedOut refusal. *)
type mxc_wait_result = Mxc_exited of int | Mxc_timed_out

let mxc_launch_outcome = function
  | Mxc_exited code -> Ok code
  | Mxc_timed_out -> Error mxc_command_timed_out_error

let mxc_log_launch_line pid event = Printf.sprintf "MXC pid=%d %s" pid event

(* ---- platform dispatch summary (manager prepare arms) ---- *)

type backend_prepare_plan =
  | Prepare_linux_seccomp
  | Prepare_seatbelt
  | Prepare_windows_restricted_token
  | Prepare_windows_mxc
  | Prepare_none

let backend_prepare_plan (sandbox : M.sandbox_type) =
  match sandbox with
  | M.None_type -> Prepare_none
  | M.Linux_seccomp -> Prepare_linux_seccomp
  | M.Macos_seatbelt -> Prepare_seatbelt
  | M.Windows_restricted_token -> Prepare_windows_restricted_token
  | M.Windows_mxc -> Prepare_windows_mxc

(* Off-platform prepare refusals, verbatim where upstream has them;
   Linux arms are the live path (Codex_linux_sandbox). *)
let prepare_refusal ~platform (sandbox : M.sandbox_type) =
  match (platform, sandbox) with
  | Host_linux, M.Macos_seatbelt -> Some Seatbelt_unavailable
  | Host_linux, M.Windows_restricted_token ->
      Some (Windows_preparation windows_spawn_unavailable_error)
  | Host_linux, M.Windows_mxc ->
      Some (Windows_mxc_preparation mxc_requires_windows_message)
  | Host_macos, M.Windows_restricted_token ->
      Some (Windows_preparation windows_spawn_unavailable_error)
  | Host_macos, M.Windows_mxc ->
      Some (Windows_mxc_preparation mxc_requires_windows_message)
  | _ -> None
