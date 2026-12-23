(* Linux sandbox helper: CLI surface, bwrap launch with proc
   fallback, inner seccomp stage, and the small satellite modules.

   Upstream: codex-rs/linux-sandbox/src/{lib,main,linux_run_main,
   launcher,exec_util,fd_mount,inner_exe,bazel_bwrap,wslg,
   credential_file,credential_file_env,daemon_mounts,helper_mounts,
   proxy_lifecycle,proxy_routing,managed_tcp,managed_tcp_dns,
   managed_tcp_pending,managed_tcp_stack,tcp_namespace,
   tcp_net_setup}.rs. Baseline: openai/codex HEAD 52baeae.

   Execution model (linux_run_main.rs run_main): 1. bubblewrap
   constructs the filesystem view; 2. the inner stage
   (--apply-seccomp-then-exec) applies no_new_privs + seccomp;
   3. execvp the user command. The inner stage needs the codex
   binary to re-exec itself as codex-linux-sandbox -- that wiring
   is bin/main (integrator), outside this partition.
   [apply_seccomp_then_exec] below is that stage, ready to wire.
   Until then [run_sandboxed] enforces the identical filter via
   bwrap's --seccomp fd (bwrap sets no_new_privs itself), so the
   containment is real today; the argv shape difference is the
   documented interim deviation, not a semantic one.

   STUB(linux_run_main.rs): synthetic-mount registry + concurrent
   cleanup, signal forwarding to the bwrap child, helper reuse.
   STUB(proxy_routing.rs/managed_tcp*.rs/tcp_*.rs): managed proxy
   bridges, transparent TCP TUN stack, synthetic DNS -- network
   isolation (unshare-net + seccomp) is real; domain allowlisting
   rides the managed proxy (network-proxy crate, OCCX-054/067),
   with execpolicy compiled_network_domains as its input.
   STUB(credential_file*.rs/daemon_mounts.rs/helper_mounts.rs):
   sealed credential overlays and daemon socket masking need the
   protocol line's launch binding. Constants/surfaces below.
   ococ reuse: process spawn shape follows ococ spawn engine
   conventions; no ococ sandbox code exists to reuse. *)

open Codex_sandbox_policy

(* lib.rs *)
let bundled_bwrap_digest_verification_failure_exit_code = 8

(* linux_run_main.rs constants *)
let synthetic_mount_marker_synthetic = "synthetic\n"
let synthetic_directory_marker = "directory\n"
let synthetic_mount_marker_existing = "existing\n"
let first_non_stdio_fd = 3

let forwarded_signals =
  [ Sys.sighup; Sys.sigint; Sys.sigquit; Sys.sigterm; Sys.sigusr1;
    Sys.sigusr2 ]

(* ---- LinuxSandboxCommand (linux_run_main.rs clap surface) ---- *)

type linux_sandbox_command = {
  sandbox_policy_cwd : string;
  command_cwd : string option;
  expected_cwd_identity : string option;
  permission_profile_json : string option;
  expected_helper_mounts : string option;
  use_legacy_landlock : bool;
  apply_seccomp_then_exec : bool;
  pin_inner_helper_with_fallback : string option;
  bundled_bwrap_fd : int option;
  allow_unsealed_bwrap : bool;
  inner_route_fd : int option;
  bundled_bwrap_rejected : bool;
  inner_exe_fd : int option;
  launcher_statm_fds : int list;
  managed_network_json : string option;
  proxy_route_spec : string option;
  transparent_tcp : bool;
  transparent_tcp_fds : int list;
  verify_fd_mounts : string list;
  credential_file_command_env_fd : int option;
  credential_file_source_fds : int list;
  credential_file_masked_fds : int list;
  credential_file_paths : string list;
  verify_credential_procfs : bool;
  no_proc : bool;
  inherit_pid_namespace : bool;
  command : string list;
}

let empty_command =
  { sandbox_policy_cwd = "";
    command_cwd = None;
    expected_cwd_identity = None;
    permission_profile_json = None;
    expected_helper_mounts = None;
    use_legacy_landlock = false;
    apply_seccomp_then_exec = false;
    pin_inner_helper_with_fallback = None;
    bundled_bwrap_fd = None;
    allow_unsealed_bwrap = false;
    inner_route_fd = None;
    bundled_bwrap_rejected = false;
    inner_exe_fd = None;
    launcher_statm_fds = [];
    managed_network_json = None;
    proxy_route_spec = None;
    transparent_tcp = false;
    transparent_tcp_fds = [];
    verify_fd_mounts = [];
    credential_file_command_env_fd = None;
    credential_file_source_fds = [];
    credential_file_masked_fds = [];
    credential_file_paths = [];
    verify_credential_procfs = false;
    no_proc = false;
    inherit_pid_namespace = false;
    command = [] }

(* Parse the helper argv (after argv0). Unknown flags are an error
   in clap shape; trailing var arg after -- is the command. *)
let parse_linux_sandbox_command argv =
  let cmd = ref empty_command in
  let error = ref None in
  let int_of_flag flag v =
    match int_of_string_opt v with
    | Some n -> n
    | None ->
        error := Some (Printf.sprintf "invalid value '%s' for '%s'" v flag);
        0
  in
  let rec go = function
    | [] -> ()
    | "--" :: rest -> cmd := { !cmd with command = rest }
    | "--sandbox-policy-cwd" :: v :: rest ->
        cmd := { !cmd with sandbox_policy_cwd = v };
        go rest
    | "--command-cwd" :: v :: rest ->
        cmd := { !cmd with command_cwd = Some v };
        go rest
    | "--permission-profile" :: v :: rest ->
        cmd := { !cmd with permission_profile_json = Some v };
        go rest
    | "--managed-network" :: v :: rest ->
        cmd := { !cmd with managed_network_json = Some v };
        go rest
    | "--proxy-route-spec" :: v :: rest ->
        cmd := { !cmd with proxy_route_spec = Some v };
        go rest
    | "--use-legacy-landlock" :: rest ->
        cmd := { !cmd with use_legacy_landlock = true };
        go rest
    | "--apply-seccomp-then-exec" :: rest ->
        cmd := { !cmd with apply_seccomp_then_exec = true };
        go rest
    | "--no-proc" :: rest ->
        cmd := { !cmd with no_proc = true };
        go rest
    | "--inherit-pid-namespace" :: rest ->
        cmd := { !cmd with inherit_pid_namespace = true };
        go rest
    | "--transparent-tcp" :: rest ->
        cmd := { !cmd with transparent_tcp = true };
        go rest
    | "--allow-unsealed-bwrap" :: rest ->
        cmd := { !cmd with allow_unsealed_bwrap = true };
        go rest
    | "--bundled-bwrap-rejected" :: rest ->
        cmd := { !cmd with bundled_bwrap_rejected = true };
        go rest
    | "--verify-credential-procfs" :: rest ->
        cmd := { !cmd with verify_credential_procfs = true };
        go rest
    | "--verify-fd-mount" :: v :: rest ->
        cmd := { !cmd with verify_fd_mounts = !cmd.verify_fd_mounts @ [ v ] };
        go rest
    | "--credential-file-path" :: v :: rest ->
        cmd :=
          { !cmd with credential_file_paths = !cmd.credential_file_paths @ [ v ] };
        go rest
    | arg :: rest -> (
        let eq_flag name =
          let prefix = name ^ "=" in
          let lp = String.length prefix in
          if String.length arg > lp && String.sub arg 0 lp = prefix then
            Some (String.sub arg lp (String.length arg - lp))
          else None
        in
        match eq_flag "--expected-cwd-identity" with
        | Some v ->
            cmd := { !cmd with expected_cwd_identity = Some v };
            go rest
        | None -> (
            match eq_flag "--pin-inner-helper-with-fallback" with
            | Some v ->
                cmd := { !cmd with pin_inner_helper_with_fallback = Some v };
                go rest
            | None -> (
                match eq_flag "--bundled-bwrap-fd" with
                | Some v ->
                    cmd :=
                      { !cmd with
                        bundled_bwrap_fd =
                          Some (int_of_flag "--bundled-bwrap-fd" v) };
                    go rest
                | None -> (
                    match eq_flag "--inner-route-fd" with
                    | Some v ->
                        cmd :=
                          { !cmd with
                            inner_route_fd =
                              Some (int_of_flag "--inner-route-fd" v) };
                        go rest
                    | None -> (
                        match eq_flag "--expected-helper-mounts" with
                        | Some v ->
                            cmd := { !cmd with expected_helper_mounts = Some v };
                            go rest
                        | None ->
                            if String.length arg > 0 && arg.[0] = '-' then
                              error :=
                                Some
                                  (Printf.sprintf
                                     "unexpected argument '%s' found" arg)
                            else cmd := { !cmd with command = arg :: rest })))))
  in
  go argv;
  match !error with Some e -> Error e | None -> Ok !cmd

(* ensure_inner_stage_mode_is_valid + run_main panics, verbatim *)
let validate_command cmd =
  if cmd.command = [] then Error "No command specified to execute."
  else if (not cmd.apply_seccomp_then_exec) && cmd.verify_fd_mounts <> []
  then
    Error "--verify-fd-mount is only supported in the inner sandbox stage"
  else if
    cmd.transparent_tcp
    && (cmd.managed_network_json = None || cmd.use_legacy_landlock
       || cmd.no_proc)
  then
    Error "transparent TCP requires managed networking, bubblewrap, and procfs"
  else Ok ()

(* ---- inner stage: apply seccomp, then exec (never returns) ---- *)

let apply_seccomp_then_exec policy ~managed_network ~proxy_routing command =
  Codex_seccomp.apply_to_current_thread policy ~managed_network
    ~proxy_routing ();
  match command with
  | [] -> invalid_arg "No command specified to execute."
  | program :: _ ->
      Unix.execvp program (Array.of_list command)

(* ---- bwrap launch (launcher.rs exec_bwrap shape) ---- *)

type run_result = { exit_code : int; stdout : string; stderr : string }

let read_all fd =
  let buf = Buffer.create 4096 in
  let chunk = Bytes.create 4096 in
  let rec go () =
    match Unix.read fd chunk 0 4096 with
    | 0 -> ()
    | n ->
        Buffer.add_subbytes buf chunk 0 n;
        go ()
    | exception Unix.Unix_error (Unix.EINTR, _, _) -> go ()
  in
  go ();
  Buffer.contents buf

(* Run [command] under bubblewrap for [policy]. Restricted network
   gets --unshare-net plus the seccomp filter via --seccomp fd
   (interim for the inner-helper stage, see header). Proc mount
   failure retries once with mount_proc=false
   (run_bwrap_with_proc_fallback). Danger-full-access with full
   network runs unwrapped, as upstream. *)
let run_sandboxed ?bwrap_program ~policy ~sandbox_policy_cwd ~command_cwd
    ?(mount_proc = true) ?(inherit_pid_namespace = false) command =
  let program =
    match bwrap_program with
    | Some p -> p
    | None -> (
        match Codex_bwrap.find_system_bwrap_in_path () with
        | Some p -> p
        | None -> Codex_bwrap.system_bwrap_program)
  in
  let network_mode = Codex_bwrap.network_mode_for_policy policy in
  let options =
    { Codex_bwrap.default_bwrap_options with
      mount_proc; inherit_pid_namespace; network_mode }
  in
  let seccomp_mode =
    Codex_seccomp.mode_for_policy policy ~managed_network:false
      ~proxy_routing:None
  in
  let attempt options =
    match
      Codex_bwrap.create_bwrap_command_args ~command ~policy
        ~sandbox_policy_cwd ~command_cwd options
    with
    | Error e -> Error e
    | Ok args ->
        let unwrapped = args = command in
        (* seccomp fd: memfd holding the BPF program, inheritable *)
        let seccomp_args, seccomp_fd =
          if unwrapped then ([], None)
          else
            match seccomp_mode with
            | None -> ([], None)
            | Some mode ->
                let prog =
                  Codex_seccomp.compile_bpf
                    (Codex_seccomp.filter_for_mode mode)
                in
                let fd =
                  Codex_bwrap.move_fd_above_stdio
                    (Codex_bwrap.memfd_overlay prog)
                in
                Codex_bwrap.clear_cloexec fd;
                ([ "--seccomp"; string_of_int fd ], Some fd)
        in
        let argv =
          if unwrapped then command
          else
            Codex_bwrap.insert_as_pid_1
              (program :: (seccomp_args @ args))
        in
        let prog = if unwrapped then List.hd command else program in
        let out_r, out_w = Unix.pipe () in
        let err_r, err_w = Unix.pipe () in
        let pid =
          match Unix.fork () with
          | 0 ->
              (try Unix.chdir command_cwd with _ -> ());
              Unix.dup2 out_w Unix.stdout;
              Unix.dup2 err_w Unix.stderr;
              Unix.close out_r;
              Unix.close err_r;
              (try Unix.execvp prog (Array.of_list argv)
               with _ -> exit 127)
          | pid -> pid
        in
        Unix.close out_w;
        Unix.close err_w;
        let stdout = read_all out_r in
        let stderr = read_all err_r in
        Unix.close out_r;
        Unix.close err_r;
        (match seccomp_fd with
         | Some fd -> Unix.close (Obj.magic fd)
         | None -> ());
        let _, status = Unix.waitpid [] pid in
        let exit_code =
          match status with
          | Unix.WEXITED n -> n
          | Unix.WSIGNALED n -> 128 + n
          | Unix.WSTOPPED n -> 128 + n
        in
        Ok { exit_code; stdout; stderr }
  in
  match attempt options with
  | Ok r
    when options.mount_proc && r.exit_code <> 0
         && Codex_bwrap.is_proc_mount_failure r.stderr ->
      attempt { options with mount_proc = false }
  | other -> other

(* ---- satellite module surfaces/constants ---- *)

(* bazel_bwrap.rs *)
let bazel_bwrap_env_var = "CARGO_BIN_EXE_bwrap"

(* credential_file.rs / credential_file_env.rs *)
let credential_file_max_entries = 512
let credential_file_env_max_bytes = 2 * 1024 * 1024

(* managed_tcp.rs / managed_tcp_dns.rs / managed_tcp_stack.rs *)
let managed_tcp_timeout_s = 10
let managed_tcp_dns_max_names = 8192
let managed_tcp_dns_v4_base = "198.18.0.0"
let managed_tcp_stack_mtu = 1500
let managed_tcp_stack_max_flows = 128
let managed_tcp_stack_window = 32 * 1024

(* proxy_lifecycle.rs *)
let proxy_listener_message = 1

(* proxy_routing.rs *)
let host_bridge_ready = 1
let loopback_interface_name = "lo"
let proxy_handoff_timeout_s = 30

let is_proxy_env_key key =
  let lower = String.lowercase_ascii key in
  List.mem lower
    [ "http_proxy"; "https_proxy"; "all_proxy"; "no_proxy"; "ftp_proxy" ]

let default_proxy_port = function
  | "http" -> 80
  | "https" -> 443
  | "socks5" | "socks5h" -> 1080
  | _ -> 80

let is_loopback_host host =
  List.mem (String.lowercase_ascii host)
    [ "localhost"; "127.0.0.1"; "::1"; "[::1]" ]

(* tcp_net_setup.rs *)
let transparent_tcp_setup_arg = "--setup-transparent-tcp"
let resolv_conf = "/etc/resolv.conf"
let resolver_denied_message =
  "transparent TCP requires readable /etc/resolv.conf"

(* wslg.rs: duplicate distro root must be hidden/rejected *)
let wslg_ensure_supported_path path =
  if path_starts_with path Codex_bwrap.wslg_distro_root then
    Error
      (Printf.sprintf
         "path %s is under the WSLg duplicate distro root %s" path
         Codex_bwrap.wslg_distro_root)
  else Ok ()

(* fd_mount.rs verify_fd_mounts: markers are "<fd>:<dest>" *)
let parse_verify_fd_mount marker =
  match String.index_opt marker ':' with
  | None -> Error "invalid --verify-fd-mount marker"
  | Some i ->
      let fd_s = String.sub marker 0 i in
      let dest =
        String.sub marker (i + 1) (String.length marker - i - 1)
      in
      (match int_of_string_opt fd_s with
       | Some fd when fd >= first_non_stdio_fd -> Ok (fd, dest)
       | _ -> Error "invalid --verify-fd-mount marker")

let verify_fd_mounts markers =
  let rec go = function
    | [] -> Ok ()
    | m :: rest -> (
        match parse_verify_fd_mount m with
        | Error e -> Error e
        | Ok (fd, _dest) ->
            if Codex_bwrap.fd_is_open fd then go rest
            else Error (Printf.sprintf "fd mount %d is not open" fd))
  in
  go markers

(* exec_util.rs make_files_inheritable *)
let make_files_inheritable fds = List.iter Codex_bwrap.clear_cloexec fds
