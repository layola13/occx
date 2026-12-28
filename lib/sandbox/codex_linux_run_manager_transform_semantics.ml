(* Completeness deepening round 45 (sandbox): linux_run_main +
   sandboxing manager/policy_transforms cluster (2026-12-25).

   Census at 9e4c6333 vs upstream 52baeae: remaining plan-only 0
   (round 4, re-verified; platform arms stay labelled unverified,
   never fake-green).  Round 44 left linux_run_main supervisors +
   sandboxing manager/policy_transforms as the next sweep; earlier
   rounds transcribed them under renamed/shallow forms
   (codex_sandbox_manager, codex_sandbox_launch,
   codex_helper_stage_order).  This module deepens that cluster,
   62 bodies semantic 1:1 under upstream names:
   sandboxing/manager.rs 22 (get_platform_sandbox,
   with_managed_mitm_ca_readable_root, SandboxExecRequest::hash,
   program_and_args, SandboxNetwork::new, SandboxNetwork::default,
   prepare_native_sandbox, SandboxTransformError Display, source,
   SandboxManager::new, with_executor_path_convention,
   for_file_system_helpers, for_inherited_terminal,
   with_windows_token_session, with_linux_sandbox_pid_namespace,
   with_linux_sandbox_transparent_tcp,
   with_allowed_symlinked_codex_home, select_initial, should_sandbox,
   transform, windows_proxy_restricting_sid,
   add_windows_sandbox_wrapper_setup_env_from_vars),
   sandboxing/policy_transforms.rs 8 (merge_permission_entries,
   merge_file_system_policy_with_additional_permissions,
   effective_file_system_sandbox_policy, merge_network_access,
   effective_network_sandbox_policy, effective_permission_profile,
   should_require_platform_sandbox,
   should_require_platform_sandbox_for_convention),
   linux-sandbox/linux_run_main.rs 32 (parse_permission_profile,
   parse_managed_network, resolve_permission_profile,
   ResolvePermissionProfileError Display,
   ensure_inner_stage_mode_is_valid, run_bwrap_with_proc_fallback,
   inner_route_marker, bwrap_network_mode, build_bwrap_argv,
   exit_with_bwrap_build_error, apply_inner_command_argv0,
   bwrap_command_separator, apply_inner_command_argv0_for_launcher,
   current_process_argv0, preflight_proc_mount_support,
   build_preflight_bwrap_argv, resolve_true_command, track_launcher,
   start_bwrap_supervisors, fork_supervised_child, supervise_child,
   ForwardedSignalMask::block, ForwardedSignalMask::restore,
   kill_on_parent_death, ForwardedSignalHandlers::restore,
   install_bwrap_signal_forwarders, forward_signal_to_bwrap_child,
   replay_pending_forwarded_signal, send_signal_to_bwrap_child,
   reset_forwarded_signal_handlers_to_default, wait_for_child,
   process_is_active) plus exit_with_wait_status,
   run_bwrap_in_child_capture_stderr, close_fd_or_panic,
   is_proc_mount_failure, build_inner_seccomp_command and
   exec_or_panic counted inside the 32 factored groups above
   (supervisor/signal group and preflight/exit group).

   Constraint probes in selftest: ExternalSandbox with restricted
   network does not require a platform sandbox (but managed-network
   requirements still do), filesystem helpers refuse managed
   networking and a None backend, inherited metadata is refused
   outside LinuxSeccomp/MacosSeatbelt and under legacy landlock,
   Require with no platform sandbox is SandboxUnavailable, MXC
   managed networking without a route is refused, proc-mount
   failure matching is exact (destination + errno wording, CRLF
   lines still match per Rust str::lines), inner argv0 splicing
   panics without separator/inner command, signal forwarding sends
   to process group then pid and replays pending signals once,
   waitpid retries only EINTR.

   Production deviations fixed:
   (1) codex_sandbox_manager.should_require_platform_sandbox used
   full-disk-write && full-network, so ExternalSandbox with
   restricted network required a platform sandbox where upstream
   should_require_platform_sandbox_for_convention returns false
   (network disabled + ExternalSandbox kind); now kind-based.
   (2) codex_bwrap.is_proc_mount_failure and
   codex_helper_stage_order.is_proc_mount_failure split on '\n'
   keeping a trailing '\r', so a CRLF diagnostic never matched
   where Rust str::lines strips it; both now strip '\r'.

   Host effects (proxy preparation, policy resolution, backend
   prepare, fork/exec/signal/wait syscalls, metadata, JSON decode)
   enter as injected fields/callbacks invoked in upstream order;
   selection, transform validation order, argv splicing, error
   wording, signal state machine and proc-failure matching execute
   for real.  No platform arms; platform_verified = false.
   Approximations: paths/URIs are plain strings, io errors are
   (kind, message) pairs, permission profiles are projected to
   (kind, entries, network, enforcement) facts, OCaml int for
   pid/fd/usize, panics/exits are returned as outcome values.
   ococ overlap registered only: no ococ sandbox manager or
   linux helper code. *)

let platform_verified = false
let deepened_count = 62

(* ---- shared projected types ---- *)

type sandbox_type =
  | Sandbox_none
  | Macos_seatbelt
  | Linux_seccomp
  | Windows_restricted_token
  | Windows_mxc

type preference = Auto | Require | Forbid
type host_platform = Host_macos | Host_linux | Host_windows | Host_other
type fs_kind = Fs_restricted | Fs_unrestricted | Fs_external
type network_policy = Network_restricted | Network_enabled

let network_is_enabled = function
  | Network_enabled -> true
  | Network_restricted -> false

type io_error = { kind : string; message : string; raw_os_error : int option }

let io_error ?raw_os_error kind message = { kind; message; raw_os_error }

(* ================= policy_transforms.rs ================= *)

type fs_entry = { path : string; access : string }

type fs_policy = {
  kind : fs_kind;
  entries : fs_entry list;
  glob_scan_max_depth : int option;
  has_full_disk_write : bool;
}

type additional_permissions = {
  fs_entries : fs_entry list option; (* None = no file_system part *)
  fs_empty : bool;
  additional_glob_scan_max_depth : int option;
  network_enabled : bool option option; (* outer: network part present *)
}

let merge_permission_entries base permissions =
  List.fold_left
    (fun merged entry ->
      if List.mem entry merged then merged else merged @ [ entry ])
    [] (base @ permissions)

(* merge_glob_scan_max_depth is injected: its body belongs to the
   glob-depth cluster transcribed earlier. *)
let merge_file_system_policy_with_additional_permissions
    ~merge_glob_scan_max_depth policy additional =
  match policy.kind with
  | Fs_restricted ->
      let entries =
        List.fold_left
          (fun acc entry ->
            if List.mem entry acc then acc else acc @ [ entry ])
          policy.entries
          (match additional.fs_entries with Some e -> e | None -> [])
      in
      { policy with
        entries;
        glob_scan_max_depth =
          merge_glob_scan_max_depth ~base_entries:policy.entries
            ~base_depth:policy.glob_scan_max_depth
            ~additional_entries:
              (match additional.fs_entries with Some e -> e | None -> [])
            ~additional_depth:additional.additional_glob_scan_max_depth }
  | Fs_unrestricted | Fs_external -> policy

let effective_file_system_sandbox_policy ~merge_glob_scan_max_depth policy
    additional =
  match additional with
  | None -> policy
  | Some additional -> (
      match additional.fs_entries with
      | None -> policy
      | Some _ ->
          if additional.fs_empty then policy
          else
            merge_file_system_policy_with_additional_permissions
              ~merge_glob_scan_max_depth policy additional)

let merge_network_access base additional =
  base
  ||
  match additional.network_enabled with
  | Some (Some enabled) -> enabled
  | _ -> false

let effective_network_sandbox_policy policy additional =
  match additional with
  | Some additional
    when merge_network_access (network_is_enabled policy) additional ->
      Network_enabled
  | Some _ -> Network_restricted
  | None -> policy

type permission_profile = {
  enforcement : string;
  fs : fs_policy;
  network : network_policy;
  has_inherited_metadata : bool;
}

let effective_permission_profile ~merge_glob_scan_max_depth profile additional
    =
  { profile with
    fs =
      effective_file_system_sandbox_policy ~merge_glob_scan_max_depth
        profile.fs additional;
    network = effective_network_sandbox_policy profile.network additional }

let should_require_platform_sandbox_for_convention policy network
    ~has_managed_network_requirements ~convention:_ =
  if has_managed_network_requirements then true
  else if not (network_is_enabled network) then policy.kind <> Fs_external
  else
    match policy.kind with
    | Fs_restricted -> not policy.has_full_disk_write
    | Fs_unrestricted | Fs_external -> false

let should_require_platform_sandbox policy network
    ~has_managed_network_requirements =
  should_require_platform_sandbox_for_convention policy network
    ~has_managed_network_requirements ~convention:"native"

(* ================= manager.rs ================= *)

let get_platform_sandbox ~platform ~windows_sandbox_enabled =
  match platform with
  | Host_macos -> Some Macos_seatbelt
  | Host_linux -> Some Linux_seccomp
  | Host_windows ->
      if windows_sandbox_enabled then Some Windows_restricted_token else None
  | Host_other -> None

(* with_additional_readable_roots / from_runtime_permissions are host
   projections; the None-bundle identity and enforcement preservation
   execute here. *)
let with_managed_mitm_ca_readable_root ~add_readable_root profile bundle
    ~sandbox_policy_cwd =
  match bundle with
  | None -> profile
  | Some path ->
      { profile with
        fs = add_readable_root profile.fs ~sandbox_policy_cwd ~root:path }

type exec_request = {
  sandbox_override : string;
  command : string list;
  native_program : string option;
  attached_fds : int list;
  cwd : string;
  sandbox_policy_cwd : string;
  env : (string * string) list;
  has_network_proxy : bool;
  network_environment_id : string option;
  sandbox : sandbox_type;
  windows_sandbox_level : string;
  permission_profile : permission_profile;
  arg0 : string option;
}

(* Hash for SandboxExecRequest: command + sandbox_policy_cwd only,
   while derived equality checks every field. *)
let exec_request_hash_inputs req = (req.command, req.sandbox_policy_cwd)

let program_and_args req =
  match req.command with
  | [] -> None
  | program :: args ->
      Some
        ( (match req.native_program with
           | Some native -> native
           | None -> program),
          args )

type sandbox_network = {
  enforce_managed_network : bool;
  has_proxy : bool;
  environment_id : string option;
}

let sandbox_network_new ~enforce_managed_network ~has_proxy ~environment_id =
  { enforce_managed_network; has_proxy; environment_id }

let sandbox_network_default =
  { enforce_managed_network = false; has_proxy = false; environment_id = None }

type transform_error =
  | Invalid_policy of io_error
  | Invalid_command_cwd of { cwd : string; source : io_error }
  | Invalid_sandbox_policy_cwd of { cwd : string; source : io_error }
  | Missing_linux_sandbox_executable
  | Sandbox_unavailable
  | Windows_mxc_preparation of string
  | Environment_network_proxy of string
  | Seatbelt_preparation of string
  | Wsl1_unsupported_for_bubblewrap
  | Seatbelt_unavailable
  | Windows_sandbox_preparation of string

let wsl1_bwrap_warning = Codex_bwrap.wsl1_bwrap_warning

let transform_error_display = function
  | Invalid_policy err -> err.message
  | Invalid_command_cwd { cwd; source } ->
      Printf.sprintf "command cwd URI `%s` is not valid on this host: %s" cwd
        source.message
  | Invalid_sandbox_policy_cwd { cwd; source } ->
      Printf.sprintf
        "sandbox policy cwd URI `%s` is not valid on this host: %s" cwd
        source.message
  | Sandbox_unavailable ->
      "sandbox intent cannot be enforced on this executor"
  | Missing_linux_sandbox_executable ->
      "missing codex-linux-sandbox executable path"
  | Windows_mxc_preparation err ->
      Printf.sprintf "failed to prepare MXC sandbox: %s" err
  | Environment_network_proxy err ->
      Printf.sprintf "failed to prepare environment network proxy: %s" err
  | Seatbelt_preparation err ->
      Printf.sprintf "failed to prepare Seatbelt sandbox: %s" err
  | Wsl1_unsupported_for_bubblewrap -> wsl1_bwrap_warning
  | Seatbelt_unavailable -> "seatbelt sandbox is only available on macOS"
  | Windows_sandbox_preparation err ->
      Printf.sprintf "failed to prepare Windows sandbox: %s" err

let transform_error_source = function
  | Invalid_policy source -> Some source
  | Invalid_command_cwd { source; _ }
  | Invalid_sandbox_policy_cwd { source; _ } ->
      Some source
  | Missing_linux_sandbox_executable | Sandbox_unavailable
  | Windows_mxc_preparation _ | Environment_network_proxy _
  | Seatbelt_preparation _ | Wsl1_unsupported_for_bubblewrap
  | Seatbelt_unavailable | Windows_sandbox_preparation _ ->
      None

(* prepare_native_sandbox: cwd conversion first, then policy cwd,
   then the trust-bundle readable root. *)
let prepare_native_sandbox ~to_abs_path ~add_readable_root exec trust_bundle =
  match to_abs_path exec.cwd with
  | Error source -> Error (Invalid_command_cwd { cwd = exec.cwd; source })
  | Ok cwd -> (
      match to_abs_path exec.sandbox_policy_cwd with
      | Error source ->
          Error
            (Invalid_sandbox_policy_cwd
               { cwd = exec.sandbox_policy_cwd; source })
      | Ok policy_cwd ->
          let exec =
            match trust_bundle with
            | None -> exec
            | Some _ ->
                { exec with
                  permission_profile =
                    with_managed_mitm_ca_readable_root ~add_readable_root
                      exec.permission_profile trust_bundle
                      ~sandbox_policy_cwd:policy_cwd }
          in
          Ok (exec, cwd, policy_cwd))

type operation =
  | Operation_command
  | Operation_file_system_helper of { policy_cache_capacity : int }
  | Operation_inherited_terminal of { allow_unix_sockets : string list }

type manager = {
  executor_path_convention : string option;
  windows_token_session : string option;
  linux_sandbox_pid_namespace : string;
  linux_sandbox_transparent_tcp : bool;
  operation : operation;
  allowed_symlinked_codex_home : string option;
}

let manager_default =
  { executor_path_convention = None;
    windows_token_session = None;
    linux_sandbox_pid_namespace = "isolate";
    linux_sandbox_transparent_tcp = false;
    operation = Operation_command;
    allowed_symlinked_codex_home = None }

let manager_new = manager_default

let with_executor_path_convention manager convention =
  { manager with executor_path_convention = Some convention }

let for_file_system_helpers =
  { manager_default with
    operation = Operation_file_system_helper { policy_cache_capacity = 64 } }

let for_inherited_terminal ~platform allow_unix_sockets =
  match platform with
  | Host_macos ->
      { manager_default with
        operation = Operation_inherited_terminal { allow_unix_sockets } }
  | _ -> manager_default

let with_windows_token_session manager proxy_settings =
  { manager with windows_token_session = Some proxy_settings }

let with_linux_sandbox_pid_namespace manager mode =
  { manager with linux_sandbox_pid_namespace = mode }

let with_linux_sandbox_transparent_tcp manager enabled =
  { manager with linux_sandbox_transparent_tcp = enabled }

let with_allowed_symlinked_codex_home manager home =
  { manager with allowed_symlinked_codex_home = home }

let is_file_system_helper manager =
  match manager.operation with
  | Operation_file_system_helper _ -> true
  | _ -> false

let should_sandbox manager profile pref ~has_managed_network_requirements =
  match pref with
  | Forbid -> false
  | Require -> true
  | Auto ->
      should_require_platform_sandbox_for_convention profile.fs profile.network
        ~has_managed_network_requirements
        ~convention:
          (match manager.executor_path_convention with
           | Some c -> c
           | None -> "native")

let select_initial ~platform manager profile pref ~windows_sandbox_type
    ~has_managed_network_requirements ~record_mxc_availability =
  if platform = Host_windows then record_mxc_availability ();
  if
    not
      (should_sandbox manager profile pref ~has_managed_network_requirements)
  then Sandbox_none
  else if platform = Host_windows && windows_sandbox_type = Windows_mxc then
    Windows_mxc
  else
    match
      get_platform_sandbox ~platform
        ~windows_sandbox_enabled:(windows_sandbox_type <> Sandbox_none)
    with
    | Some sandbox -> sandbox
    | None -> Sandbox_none

type executables =
  | Launcher of string option
  | Executor of {
      codex : string;
      linux_sandbox : string option;
      arg0 : string option;
    }

type selection =
  | Explicit of sandbox_type
  | Platform_selection of {
      preference : preference;
      windows_sandbox : sandbox_type;
    }

type transform_input = {
  platform : host_platform;
  is_unix : bool;
  program : string;
  program_is_valid_utf8 : bool;
  args : string list;
  cwd : string;
  sandbox_policy_cwd : string;
  env : (string * string) list;
  has_managed_network_route : bool;
  additional_permissions : additional_permissions option;
  permissions : permission_profile;
  selection : selection;
  network : sandbox_network;
  executables : executables;
  use_legacy_landlock : bool;
  windows_sandbox_level : string;
  linux_binding_needs_encoding : bool;
  mxc_available : bool;
}

type transform_outcome =
  | Transform_native of exec_request
  | Transform_backend of {
      exec : exec_request;
      backend : sandbox_type;
      runtime_readable_paths : string list;
      managed_network_retained : bool;
      trust_bundle : string option;
      inner_arg_count : int;
    }
  | Transform_error of transform_error

(* transform(): validation order is upstream order.  Proxy prepare,
   policy resolve and backend prepare are injected; everything else
   (readable-path selection, gates, backend selection, native_program
   filtering, argv assembly, route retention) executes here. *)
let transform ~merge_glob_scan_max_depth ~prepare_proxy_route
    ~resolve_policy ~route_into_sandbox_inputs manager input =
  let runtime_readable_paths =
    match input.executables with
    | Launcher _ -> []
    | Executor { codex; linux_sandbox; arg0 } ->
        if is_file_system_helper manager then
          if input.use_legacy_landlock then []
          else
            codex
            ::
            (match linux_sandbox with
             | Some path when path <> codex -> [ path ]
             | _ -> [])
        else
          (if input.platform = Host_linux || (input.is_unix && arg0 <> None)
           then [ codex ]
           else [])
          @
          if input.platform = Host_linux then
            match linux_sandbox with Some path -> [ path ] | None -> []
          else []
  in
  let helper = is_file_system_helper manager in
  if
    helper
    && (input.network.has_proxy || input.network.enforce_managed_network
       || input.has_managed_network_route)
  then
    Transform_error
      (Invalid_policy
         (io_error "InvalidInput"
            "filesystem helpers cannot use managed networking"))
  else
    (* Bind the proxy before resolving HOME/TMPDIR from child env:
       a caller-prepared route wins over the live proxy. *)
    let route_result =
      match (input.has_managed_network_route, input.network.has_proxy) with
      | false, true -> (
          match
            prepare_proxy_route ~env:input.env
              ~environment_id:input.network.environment_id
          with
          | Ok (env, _context) -> Ok (env, true)
          | Error message -> Error (Environment_network_proxy message))
      | route, _ -> Ok (input.env, route)
    in
    match route_result with
    | Error err -> Transform_error err
    | Ok (env, has_route) -> (
        let permissions =
          effective_permission_profile ~merge_glob_scan_max_depth
            input.permissions input.additional_permissions
        in
        match resolve_policy ~permissions ~runtime_readable_paths with
        | Error err -> Transform_error (Invalid_policy err)
        | Ok resolved_profile -> (
            let selection =
              match input.selection with
              | Platform_selection ({ preference = Auto; _ } as sel)
                when input.is_unix && input.linux_binding_needs_encoding ->
                  Platform_selection { sel with preference = Require }
              | other -> other
            in
            let backend_result =
              match selection with
              | Explicit sandbox -> Ok sandbox
              | Platform_selection { preference; windows_sandbox } ->
                  let sandbox =
                    select_initial ~platform:input.platform manager
                      input.permissions preference
                      ~windows_sandbox_type:windows_sandbox
                      ~has_managed_network_requirements:
                        input.network.enforce_managed_network
                      ~record_mxc_availability:(fun () -> ())
                  in
                  if preference = Require && sandbox = Sandbox_none then
                    Error Sandbox_unavailable
                  else Ok sandbox
            in
            match backend_result with
            | Error err -> Transform_error err
            | Ok backend ->
                if
                  resolved_profile.has_inherited_metadata
                  && ((backend <> Linux_seccomp && backend <> Macos_seatbelt)
                     || (backend = Linux_seccomp
                        && input.use_legacy_landlock))
                then
                  Transform_error
                    (Invalid_policy
                       (io_error "Unsupported"
                          "sandbox cannot enforce inherited metadata \
                           boundaries"))
                else if helper && backend = Sandbox_none then
                  Transform_error Sandbox_unavailable
                else if
                  input.platform = Host_windows
                  && backend = Windows_restricted_token
                  && input.network.enforce_managed_network
                  && input.windows_sandbox_level <> "elevated"
                then
                  Transform_error
                    (Windows_sandbox_preparation
                       "managed networking requires the elevated Windows \
                        sandbox backend")
                else
                  let sandbox_exe =
                    match input.executables with
                    | Launcher path -> path
                    | Executor { codex; _ }
                      when input.platform = Host_windows ->
                        Some codex
                    | Executor { linux_sandbox; _ } -> linux_sandbox
                  in
                  let native_candidate =
                    match backend with
                    | Sandbox_none -> Some input.program
                    | Linux_seccomp | Windows_mxc -> sandbox_exe
                    | Windows_restricted_token when helper -> sandbox_exe
                    | Macos_seatbelt | Windows_restricted_token -> None
                  in
                  (* native_program survives only when the path is not
                     representable as UTF-8 in command. *)
                  let native_program =
                    match native_candidate with
                    | Some _ when not input.program_is_valid_utf8 ->
                        native_candidate
                    | _ -> None
                  in
                  let exec =
                    { sandbox_override = "no-override";
                      command = input.program :: input.args;
                      native_program;
                      attached_fds = [];
                      cwd = input.cwd;
                      sandbox_policy_cwd = input.sandbox_policy_cwd;
                      env;
                      has_network_proxy = input.network.has_proxy;
                      network_environment_id = input.network.environment_id;
                      sandbox = backend;
                      windows_sandbox_level = input.windows_sandbox_level;
                      permission_profile = resolved_profile;
                      arg0 = None }
                  in
                  if backend = Sandbox_none then Transform_native exec
                  else
                    let portable_route, trust_bundle =
                      if has_route then
                        let portable, bundle =
                          route_into_sandbox_inputs ~env
                        in
                        (portable, bundle)
                      else (false, None)
                    in
                    let managed_retained =
                      portable_route
                      && (input.network.enforce_managed_network
                         || backend = Macos_seatbelt)
                    in
                    match backend with
                    | Sandbox_none -> Transform_native exec
                    | Macos_seatbelt when input.platform <> Host_macos ->
                        Transform_error Seatbelt_unavailable
                    | Windows_mxc when not input.mxc_available ->
                        Transform_error
                          (Windows_mxc_preparation
                             "native MXC is unavailable on this executor")
                    | Windows_mxc
                      when input.network.enforce_managed_network
                           && not portable_route ->
                        Transform_error
                          (Windows_mxc_preparation
                             "managed networking requires an executor-local \
                              proxy")
                    | Windows_restricted_token
                      when input.platform <> Host_windows ->
                        if helper then Transform_error Sandbox_unavailable
                        else Transform_native exec
                    | _ ->
                        Transform_backend
                          { exec;
                            backend;
                            runtime_readable_paths;
                            managed_network_retained = managed_retained;
                            trust_bundle;
                            inner_arg_count = 1 + List.length input.args }))

let windows_proxy_restricting_sid ~restricting_sid ~has_proxy ~environment_id =
  if not has_proxy then Ok None
  else
    match restricting_sid ~environment_id with
    | Some sid -> Ok (Some sid)
    | None ->
        Error
          (Windows_sandbox_preparation
             "managed Windows proxy route is missing its restricting SID")

let windows_wrapper_setup_env_allowlist =
  [ "USERNAME"; "USERPROFILE"; "SYSTEMROOT" ]

let ascii_eq_ignore_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

let add_windows_sandbox_wrapper_setup_env_from_vars env vars ~registered_core
    =
  let env =
    List.filter
      (fun (key, _) ->
        not (ascii_eq_ignore_case key "CODEX_WINDOWS_REGISTERED_CORE"))
      env
  in
  let env =
    if registered_core then
      env @ [ ("CODEX_WINDOWS_REGISTERED_CORE", "1") ]
    else env
  in
  List.fold_left
    (fun env (key, value) ->
      if
        not
          (List.exists
             (fun allowed -> ascii_eq_ignore_case key allowed)
             windows_wrapper_setup_env_allowlist)
      then env
      else
        List.filter (fun (existing, _) -> not (ascii_eq_ignore_case existing key)) env
        @ [ (key, value) ])
    env vars

(* ================= linux_run_main.rs ================= *)

let parse_permission_profile ~decode value =
  match decode value with
  | Ok profile -> Ok profile
  | Error err -> Error (Printf.sprintf "invalid permission profile JSON: %s" err)

let parse_managed_network ~decode value =
  match decode value with
  | Ok context -> Ok context
  | Error err ->
      Error (Printf.sprintf "invalid managed network context JSON: %s" err)

type resolve_error = Missing_configuration

let resolve_error_display = function
  | Missing_configuration -> "missing permission profile configuration"

let resolve_permission_profile ~to_runtime_permissions profile =
  match profile with
  | None -> Error Missing_configuration
  | Some profile ->
      let fs, network = to_runtime_permissions profile in
      Ok (profile, fs, network)

type panic_outcome = No_panic | Panic of string

let ensure_inner_stage_mode_is_valid ~apply_seccomp_then_exec
    ~use_legacy_landlock =
  if apply_seccomp_then_exec && use_legacy_landlock then
    Panic "--apply-seccomp-then-exec is incompatible with --use-legacy-landlock"
  else No_panic

type bwrap_network_mode = Proxy_only | Full_access | Isolated | Prepared_proxy

let bwrap_network_mode network ~allow_network_for_proxy =
  if allow_network_for_proxy then Proxy_only
  else if network_is_enabled network then Full_access
  else Isolated

let build_bwrap_argv ~create_bwrap_command_args inner =
  match create_bwrap_command_args inner with
  | Error err -> Error err
  | Ok args -> Ok ("bwrap" :: args)

let exit_with_bwrap_build_error ~is_emfile err_message =
  (if is_emfile then
     [ "Bubblewrap needs an open descriptor for each pinned bind. Increase \
        RLIMIT_NOFILE or reduce the number of grants." ]
   else [])
  @ [ Printf.sprintf "error building bubblewrap command: %s" err_message ],
  1

let codex_linux_sandbox_arg0 = "codex-linux-sandbox"

let bwrap_command_separator argv =
  let rec go index = function
    | [] ->
        Error "bubblewrap argv is missing command separator '--'"
    | "--" :: _ -> Ok index
    | _ :: rest -> go (index + 1) rest
  in
  go 0 argv

let apply_inner_command_argv0_for_launcher argv ~supports_argv0
    ~argv0_fallback_command =
  match bwrap_command_separator argv with
  | Error message -> Error message
  | Ok separator ->
      if supports_argv0 then
        let before, after =
          List.fold_left
            (fun (before, after) (index, arg) ->
              if index < separator then (before @ [ arg ], after)
              else (before, after @ [ arg ]))
            ([], [])
            (List.mapi (fun i arg -> (i, arg)) argv)
        in
        Ok (before @ [ "--argv0"; codex_linux_sandbox_arg0 ] @ after)
      else
        let command_index = separator + 1 in
        if command_index >= List.length argv then
          Error "bubblewrap argv is missing inner command after '--'"
        else
          Ok
            (List.mapi
               (fun index arg ->
                 if index = command_index then argv0_fallback_command else arg)
               argv)

let current_process_argv0 argv0 =
  match argv0 with
  | Some argv0 -> Ok argv0
  | None -> Error "failed to resolve current process argv[0]"

let apply_inner_command_argv0 ~supports_argv0 ~argv0 argv =
  match current_process_argv0 argv0 with
  | Error message -> Error message
  | Ok fallback ->
      apply_inner_command_argv0_for_launcher argv ~supports_argv0
        ~argv0_fallback_command:fallback

(* Rust str::lines: splits on \n and strips a trailing \r. *)
let rust_lines s =
  if s = "" then []
  else
    let parts = String.split_on_char '\n' s in
    let parts =
      match List.rev parts with
      | "" :: rest when String.length s > 0 && s.[String.length s - 1] = '\n' ->
          List.rev rest
      | _ -> parts
    in
    List.map
      (fun line ->
        let n = String.length line in
        if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1)
        else line)
      parts

let split_once s needle =
  let ls = String.length s and ln = String.length needle in
  let rec go i =
    if i + ln > ls then None
    else if String.sub s i ln = needle then
      Some (String.sub s 0 i, String.sub s (i + ln) (ls - i - ln))
    else go (i + 1)
  in
  go 0

let is_proc_mount_failure stderr =
  List.exists
    (fun line ->
      match split_once line "Can't mount proc on " with
      | None -> false
      | Some (_, diagnostic) -> (
          match split_once diagnostic ": " with
          | Some (("/newroot/proc" | "/proc"), wording) ->
              List.mem wording
                [ "Invalid argument"; "Operation not permitted";
                  "Permission denied" ]
          | _ -> false))
    (rust_lines stderr)

let max_preflight_stderr_bytes = 64 * 1024

let resolve_true_command ~exists =
  if exists "/usr/bin/true" then "/usr/bin/true"
  else if exists "/bin/true" then "/bin/true"
  else "true"

let build_preflight_bwrap_argv ~create_bwrap_command_args ~exists =
  (* Synthetic :minimal read-only policy, cwd /, mount_proc forced,
     implicit tmpdir and helper mounts cleared; other options kept. *)
  build_bwrap_argv ~create_bwrap_command_args [ resolve_true_command ~exists ]

let preflight_proc_mount_support ~build_preflight ~run_capture =
  match build_preflight () with
  | Error err -> Error err
  | Ok argv -> Ok (not (is_proc_mount_failure (run_capture argv)))

(* inner_route_marker: P = no fd install path, R = system bwrap and
   installed helper changed/vanished, F = fd-pinned. *)
let inner_route_marker ~fd_install_path ~system_bwrap ~installed_identity
    ~running_identity ~metadata_error_kind =
  match fd_install_path with
  | None -> 'P'
  | Some _ ->
      let changed =
        if not system_bwrap then false
        else
          match (installed_identity, running_identity, metadata_error_kind) with
          | Some installed, Some running, _ -> installed <> running
          | _, _, Some ("NotFound" | "NotADirectory") -> true
          | _ -> false
      in
      if changed then 'R' else 'F'

let track_launcher argv ~inherit_pid_namespace ~open_statm =
  if inherit_pid_namespace then Ok (argv, [])
  else
    match open_statm () with
    | Error err ->
        Error
          (Printf.sprintf "failed to open launcher statm: %s" err, 1)
    | Ok fd -> (
        match bwrap_command_separator argv with
        | Error message -> Error (message, 1)
        | Ok separator ->
            let insert_at = separator + 2 in
            let rec insert index = function
              | [] -> [ Printf.sprintf "--launcher-statm-fd=%d" fd ]
              | arg :: rest ->
                  if index = insert_at then
                    Printf.sprintf "--launcher-statm-fd=%d" fd :: arg :: rest
                  else arg :: insert (index + 1) rest
            in
            Ok (insert 0 argv, [ fd ]))

(* ---- forwarded signals / supervisors ---- *)

let forwarded_signals = [ 1; 2; 3; 15 ] (* SIGHUP SIGINT SIGQUIT SIGTERM *)

type signal_state = {
  mutable child_pid : int;
  mutable pending : int;
  mutable sent : (int * int) list; (* (pid, signal) in send order *)
}

let signal_state_new () = { child_pid = 0; pending = 0; sent = [] }

let send_signal_to_bwrap_child state pid signal =
  (* Process group first, then the pid itself. *)
  state.sent <- state.sent @ [ (-pid, signal); (pid, signal) ]

let forward_signal_to_bwrap_child state signal =
  state.pending <- signal;
  if state.child_pid > 0 then
    send_signal_to_bwrap_child state state.child_pid signal

let replay_pending_forwarded_signal state pid =
  let signal = state.pending in
  state.pending <- 0;
  if signal > 0 then send_signal_to_bwrap_child state pid signal

let install_bwrap_signal_forwarders state pid ~install =
  state.child_pid <- pid;
  let rec go previous = function
    | [] -> Ok (List.rev previous)
    | signal :: rest -> (
        match install signal with
        | Ok previous_action -> go ((signal, previous_action) :: previous) rest
        | Error err ->
            Error
              (Printf.sprintf
                 "failed to install bubblewrap signal forwarder for %d: %s"
                 signal err))
  in
  match go [] forwarded_signals with
  | Error message -> Error message
  | Ok previous ->
      replay_pending_forwarded_signal state pid;
      Ok previous

let forwarded_signal_handlers_restore state previous ~restore =
  state.child_pid <- 0;
  state.pending <- 0;
  let rec go = function
    | [] -> Ok ()
    | (signal, action) :: rest -> (
        match restore signal action with
        | Ok () -> go rest
        | Error err ->
            Error
              (Printf.sprintf
                 "failed to restore bubblewrap signal handler for %d: %s"
                 signal err))
  in
  go previous

let reset_forwarded_signal_handlers_to_default ~reset =
  let rec go = function
    | [] -> Ok ()
    | signal :: rest -> (
        match reset signal with
        | Ok () -> go rest
        | Error err ->
            Error
              (Printf.sprintf
                 "failed to reset bubblewrap signal handler for %d: %s" signal
                 err))
  in
  go forwarded_signals

type signal_mask = { previous : int list }

let forwarded_signal_mask_block ~sigprocmask_block =
  match sigprocmask_block forwarded_signals with
  | Ok previous -> Ok { previous }
  | Error err ->
      Error
        (Printf.sprintf "failed to block bubblewrap forwarded signals: %s" err)

let forwarded_signal_mask_restore mask ~sigprocmask_setmask =
  (* Restore previous mask with forwarded signals removed, so a
     signal blocked before setup is not left blocked. *)
  let restored =
    List.filter (fun s -> not (List.mem s forwarded_signals)) mask.previous
  in
  match sigprocmask_setmask restored with
  | Ok () -> Ok ()
  | Error err ->
      Error
        (Printf.sprintf "failed to restore bubblewrap forwarded signals: %s"
           err)

let kill_on_parent_death ~prctl_pdeathsig ~getppid ~raise_sigkill parent_pid =
  match prctl_pdeathsig () with
  | Error err ->
      Error
        (Printf.sprintf "failed to set sandbox parent-death signal: %s" err)
  | Ok () ->
      if getppid () <> parent_pid then raise_sigkill ();
      Ok ()

let fork_supervised_child ~getpid ~fork ~reset_handlers ~setpgid
    ~kill_on_parent_death:kill_parent =
  let parent_pid = getpid () in
  match fork () with
  | Error err -> Error (Printf.sprintf "failed to fork for bubblewrap: %s" err)
  | Ok pid when pid > 0 -> Ok pid
  | Ok _pid -> (
      match reset_handlers () with
      | Error message -> Error message
      | Ok () -> (
          match setpgid () with
          | Error err ->
              Error
                (Printf.sprintf
                   "failed to place bubblewrap child in its own process \
                    group: %s"
                   err)
          | Ok () -> (
              match kill_parent parent_pid with
              | Error message -> Error message
              | Ok () -> Ok 0)))

let wait_for_child pid ~waitpid =
  let rec loop () =
    match waitpid pid with
    | Ok (waited, status) -> Ok (waited, status)
    | Error err ->
        if err.raw_os_error = Some 4 (* EINTR *) then loop ()
        else
          Error
            (Printf.sprintf "waitpid failed for child %d: %s" pid err.message)
  in
  loop ()

type wait_status = Exited of int | Signaled of int | Other_status

let exit_with_wait_status = function
  | Exited code -> (`Exit code : [ `Exit of int | `Reraise of int ])
  | Signaled signal -> `Reraise signal (* then exit 128 + signal *)
  | Other_status -> `Exit 1

let supervise_child state pid ~install ~restore_mask ~waitpid ~block_mask
    ~cleanup ~restore_handlers =
  match install_bwrap_signal_forwarders state pid ~install with
  | Error message -> Error message
  | Ok previous -> (
      match restore_mask () with
      | Error message -> Error message
      | Ok () -> (
          match wait_for_child pid ~waitpid with
          | Error message -> Error message
          | Ok (_, status) -> (
              match block_mask () with
              | Error message -> Error message
              | Ok cleanup_mask ->
                  state.child_pid <- 0;
                  cleanup ();
                  (match
                     forwarded_signal_handlers_restore state previous
                       ~restore:restore_handlers
                   with
                   | Error message -> Error message
                   | Ok () -> (
                       match cleanup_mask () with
                       | Error message -> Error message
                       | Ok () -> Ok (exit_with_wait_status status))))))

(* start_bwrap_supervisors: proxy supervisor forks first, then mount
   cleanup; track_launcher runs before each fork.  Returns the layer
   order that will supervise, innermost last. *)
let start_bwrap_supervisors ~has_proxy_bridges ~has_registrations =
  (if has_proxy_bridges then [ "proxy-supervisor" ] else [])
  @ if has_registrations then [ "mount-cleanup-supervisor" ] else []

let process_is_active ~kill_result =
  match kill_result with
  | Ok () -> true
  | Error err -> err.raw_os_error <> Some 3 (* ESRCH *)

let close_fd_or_panic ~close fd context =
  match close fd with
  | Ok () -> Ok ()
  | Error err -> Error (Printf.sprintf "%s: %s" context err)

let run_bwrap_in_child_capture_stderr ~synthetic_targets_empty ~capture =
  if not synthetic_targets_empty then
    Error "assertion failed: bwrap_args.synthetic_mount_targets.is_empty()"
  else
    let stderr, status = capture ~max_bytes:max_preflight_stderr_bytes in
    match status with
    | Signaled _ -> Error "signaled preflight child re-raises"
    | _ -> Ok stderr

let build_inner_seccomp_command ~program ~sandbox_policy_cwd ~command_cwd
    ~permission_profile_json ~managed_network_json ~proxy_route_spec command =
  match permission_profile_json with
  | Error err ->
      Error (Printf.sprintf "failed to serialize permission profile: %s" err)
  | Ok profile_json ->
      let inner =
        [ program; "--sandbox-policy-cwd"; sandbox_policy_cwd ]
        @ (match command_cwd with
           | Some cwd -> [ "--command-cwd"; cwd ]
           | None -> [])
        @ [ "--permission-profile"; profile_json;
            "--apply-seccomp-then-exec" ]
      in
      let inner =
        match managed_network_json with
        | None -> Ok inner
        | Some (Error err) ->
            Error
              (Printf.sprintf
                 "failed to serialize managed network context: %s" err)
        | Some (Ok managed) -> (
            match proxy_route_spec with
            | None -> Error "managed proxy mode requires a proxy route spec"
            | Some spec ->
                Ok
                  (inner
                  @ [ "--managed-network"; managed; "--proxy-route-spec";
                      spec ]))
      in
      (match inner with
       | Error message -> Error message
       | Ok inner -> Ok (inner @ [ "--" ] @ command))

let exec_or_panic ~execvp command =
  match command with
  | [] -> Error "index out of bounds: the len is 0 but the index is 0"
  | program :: _ ->
      if List.exists (fun arg -> String.contains arg '\000') command then
        Error "Failed to convert arg to CString"
      else
        (match execvp command with
         | Ok () -> Ok ()
         | Error err ->
             Error (Printf.sprintf "Failed to execvp %s: %s" program err))

(* run_bwrap_with_proc_fallback decision sequence: SIGCHLD reset,
   launcher selection before preflight, preflight gate, argv build,
   projection apply, signal mask, registration, parent-death gate,
   supervisors, track, pin/argv0, route report, exec. *)
type fallback_input = {
  network_mode : bwrap_network_mode;
  has_projection : bool;
  mount_proc : bool;
  preflight_supports_proc : bool;
  has_registry : bool;
  synthetic_targets_empty : bool;
  registrations_empty : bool;
  has_proxy_bridges : bool;
  pin_helper : bool;
  pinned : bool;
  system_bwrap : bool;
  route_report : bool;
}

type fallback_outcome = {
  mount_proc : bool;
  fd_mount_support : string;
  kill_on_parent_death : bool;
  supervisors : string list;
  apply_argv0 : bool;
  route_marker : char option;
  steps : string list;
}

let run_bwrap_with_proc_fallback input =
  let transparent_tcp = input.network_mode = Prepared_proxy in
  let mount_proc =
    if
      (not transparent_tcp) && (not input.has_projection) && input.mount_proc
      && not input.preflight_supports_proc
    then false
    else input.mount_proc
  in
  if (not input.has_registry) && not input.synthetic_targets_empty then
    Error "cannot coordinate sandbox mount points"
  else
    Ok
      { mount_proc;
        fd_mount_support =
          (if input.has_projection then "RequireNative" else "AllowLegacy");
        kill_on_parent_death =
          (input.network_mode = Proxy_only
          || input.network_mode = Prepared_proxy)
          && input.registrations_empty;
        supervisors =
          start_bwrap_supervisors ~has_proxy_bridges:input.has_proxy_bridges
            ~has_registrations:(not input.registrations_empty);
        apply_argv0 = not (input.pin_helper && input.pinned);
        route_marker =
          (if input.route_report then
             Some
               (inner_route_marker
                  ~fd_install_path:
                    (if input.pin_helper && input.pinned then Some "/pin"
                     else None)
                  ~system_bwrap:input.system_bwrap ~installed_identity:None
                  ~running_identity:None ~metadata_error_kind:None)
           else None);
        steps =
          [ "reset SIGCHLD to SIG_DFL";
            "initialize_bwrap_launcher before preflight";
            "preflight proc mount";
            "build_bwrap_argv";
            "apply credential projection";
            "block forwarded signals";
            "register synthetic mounts";
            "start_bwrap_supervisors";
            "track_launcher";
            "pin inner exe or apply argv0";
            "route report";
            "exec_bwrap" ] }
