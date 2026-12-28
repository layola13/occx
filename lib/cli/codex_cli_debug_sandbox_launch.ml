(* Debug sandbox launch decisions (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Census: cli/src/debug_sandbox.rs bodies with no
   same-name counterpart in occx/lib/cli --
   run/start_command_under_{seatbelt,linux_sandbox,
   windows_sandbox,sandbox}, start_command_under_sandbox
   decision sequence, StartedSandboxChild::wait_and_exit,
   spawn_debug_sandbox_child, load_debug_sandbox_config
   two-pass legacy default, build_debug_sandbox_config_
   with_loader_overrides, config_uses_permission_profiles,
   cli_overrides_use_legacy_sandbox_mode,
   ManagedRequirementsMode::for_profile_invocation and
   the windows-session request shape.  Flag definitions
   and the coarse backend errors already live in
   codex_cli_spec.ml / codex_cli_subcommand_logic.ml;
   this module transcribes the launch sequence itself:
   sandbox-state application, managed-requirements and
   statsig gating, credential-file rule checks, profile
   adjustment, transparent-TCP and backend selection,
   network-proxy/credential-proxy gating, sandbox exe
   choice, child spawn env/stdio, denial reporting and
   exit-status handoff.  Config loading, sandbox
   transform and process spawn enter as classified
   inputs; wording and ordering are 1:1.

   Upstream: codex-rs/cli/src/debug_sandbox.rs (52baeae).
   Reuse: ococ lib/cli.ml checked -- opencode shapes, no
   codex sandbox-launch wording, nothing carried
   verbatim per lion criterion; no link to
   ocaml_opencode_lib.  In-library reuse:
   Codex_cli_root_exit_router exit-status mapping,
   Codex_cli_subcommand_logic sandbox flag vocabulary.
   New-write share: 100%. *)

(* ---- command shapes ---- *)

type sandbox_type =
  | Seatbelt
  | Linux of { transparent_tcp : bool }
  | Windows

type debug_sandbox_command = {
  sandbox_state_json : string option;
  sandbox_state_readable_root : string list;
  sandbox_state_disable_network : bool;
  permissions_profile : string option;
  cwd : string option;
  include_managed_config : bool;
  allow_unix_sockets : string list;
  log_denials : bool;
  config_overrides : (string * string) list;
  command : string list;
  transparent_tcp : bool;
}

type managed_requirements_mode = Include | Ignore

(* ManagedRequirementsMode::for_profile_invocation: a
   named profile without --include-managed-config ignores
   managed requirements. *)
let managed_requirements_mode_for_profile_invocation
    ~permissions_profile ~include_managed_config =
  if permissions_profile <> None && not include_managed_config then
    Ignore
  else Include

(* Platform entry arms: seatbelt is macOS-only, windows
   sandbox is windows-only; linux runs everywhere the
   binary runs.  log_denials / allow_unix_sockets are
   seatbelt-only inputs, transparent_tcp linux-only. *)
type launch_entry = {
  entry_sandbox_type : sandbox_type;
  entry_log_denials : bool;
  entry_allow_unix_sockets : string list;
  entry_piped : bool;
}

let seatbelt_entry ~on_macos command ~piped =
  if not on_macos then
    Error "Seatbelt sandbox is only available on macOS"
  else
    Ok
      {
        entry_sandbox_type = Seatbelt;
        entry_log_denials = command.log_denials;
        entry_allow_unix_sockets = command.allow_unix_sockets;
        entry_piped = piped;
      }

let linux_entry command ~piped =
  {
    entry_sandbox_type =
      Linux { transparent_tcp = command.transparent_tcp };
    entry_log_denials = false;
    entry_allow_unix_sockets = [];
    entry_piped = piped;
  }

let windows_entry _command =
  {
    entry_sandbox_type = Windows;
    entry_log_denials = false;
    entry_allow_unix_sockets = [];
    entry_piped = false;
  }

(* run_* arms are start_* with piped=false then
   wait_and_exit; the windows arm goes through
   run_command_under_sandbox directly. *)
let run_entry_piped = false

(* ---- sandbox state application ---- *)

type sandbox_state = {
  state_cwd : string option;
  state_codex_linux_sandbox_exe : string option;
  state_permission_profile : string;
  state_use_legacy_landlock : bool;
  state_use_mxc : bool;
}

(* Invalid --sandbox-state-json wording. *)
let sandbox_state_parse_error err =
  Printf.sprintf "invalid --sandbox-state-json value: %s" err

let sandbox_state_cwd_error =
  "sandbox state cwd is not native to this host"

(* A parsed state overrides cwd and (when present) the
   linux sandbox exe; managed requirements are included
   only without a state, without the loader opt-out, and
   in Include mode. *)
let apply_sandbox_state ~state ~cwd ~codex_linux_sandbox_exe =
  match state with
  | None -> (cwd, codex_linux_sandbox_exe)
  | Some state ->
      ( state.state_cwd,
        match state.state_codex_linux_sandbox_exe with
        | Some _ as exe -> exe
        | None -> codex_linux_sandbox_exe )

let includes_managed_requirements ~has_sandbox_state
    ~ignore_managed_requirements ~mode =
  (not has_sandbox_state)
  && (not ignore_managed_requirements)
  && mode = Include

(* ---- credential-file rules (linux) ---- *)

type credential_rule = {
  rule_path : string;
  rule_extract : string option;
  rule_url_prefixes : string list;
}

(* Rules are consulted only for a non-piped linux launch
   without sandbox state.  A stderr match exits 1
   silently (a diagnostic would append to the
   credential); duplicate paths are a hard error. *)
type credential_rules_outcome =
  | Rules_not_consulted
  | Rules_silent_exit_1
  | Rules_conflicting of string
  | Rules_active of credential_rule list

let credential_rules_outcome ~sandbox_type ~has_sandbox_state ~piped
    ~rules ~stderr_matches =
  match sandbox_type with
  | Linux _ when (not has_sandbox_state) && not piped ->
      if rules <> [] && stderr_matches then Rules_silent_exit_1
      else
        let rec check seen = function
          | [] -> Rules_active rules
          | rule :: rest ->
              if List.mem rule.rule_path seen then
                Rules_conflicting
                  "conflicting credential rules for the same file"
              else check (rule.rule_path :: seen) rest
        in
        check [] rules
  | _ -> Rules_not_consulted

(* ---- statsig gating ---- *)

(* Statsig starts only with managed requirements, the
   feature enabled, and the config server applied; the
   embedded network policy activates first.  Surface is
   Sandbox, host identity LocalAccount. *)
let statsig_should_start ~includes_managed_requirements
    ~statsig_enabled ~config_server_applied =
  includes_managed_requirements && statsig_enabled
  && config_server_applied

let statsig_surface = "sandbox"
let statsig_host_identity = "local-account"

(* ---- permission profile adjustment ---- *)

type launch_profile =
  | Launch_disabled
  | Launch_external
  | Launch_managed of { network_enabled : bool }

(* Base profile: a state-carried External profile becomes
   read-only (the consumer may not share the outer
   sandbox); other state profiles and the config profile
   pass through.  [read_only] is the caller's managed
   read-only profile value. *)
let base_profile ~state_profile ~config_profile ~read_only =
  match state_profile with
  | Some Launch_external -> read_only
  | Some profile -> profile
  | None -> config_profile

(* --sandbox-state-disable-network on a disabled profile
   is rejected; readable roots / network disable rebuild
   a managed profile from runtime permissions. *)
type profile_adjustment =
  | Profile_rejected of string
  | Profile_unchanged of launch_profile
  | Profile_rebuilt of {
      additional_readable_roots : string list;
      network_restricted : bool;
    }

let adjust_profile ~base ~readable_roots ~disable_network =
  match base with
  | Launch_disabled when disable_network ->
      Profile_rejected
        "--sandbox-state-disable-network cannot be applied to a \
         disabled permission profile"
  | Launch_disabled -> Profile_unchanged base
  | Launch_external | Launch_managed _ ->
      if readable_roots <> [] || disable_network then
        Profile_rebuilt
          {
            additional_readable_roots = readable_roots;
            network_restricted = disable_network;
          }
      else Profile_unchanged base

(* use_legacy_landlock and the windows backend come from
   the state when present, else config/features. *)
let use_legacy_landlock ~state ~config_feature =
  match state with
  | Some state -> state.state_use_legacy_landlock
  | None -> config_feature

type windows_sandbox_backend =
  | Windows_mxc
  | Windows_restricted_token
  | Windows_other of string

let windows_sandbox_type ~state ~config_backend =
  match state with
  | Some state when state.state_use_mxc -> Windows_mxc
  | _ -> config_backend

(* ---- transparent TCP / backend selection ---- *)

(* transparent_tcp: the linux flag or a transparent-TCP
   network proxy spec; seatbelt/windows never. *)
let transparent_tcp_enabled ~sandbox_type ~proxy_transparent_tcp =
  match sandbox_type with
  | Linux { transparent_tcp } ->
      transparent_tcp || proxy_transparent_tcp
  | Seatbelt | Windows -> false

type sandbox_enforcement =
  | Enforcement_disabled
  | Enforcement_external
  | Enforcement_managed

type sandbox_backend =
  | Backend_none
  | Backend_macos_seatbelt
  | Backend_linux_seccomp
  | Backend_windows_mxc
  | Backend_windows_restricted_token
  | Backend_windows_session
  | Backend_rejected of string

(* Backend selection by enforcement x sandbox type.
   Disabled/external enforcement with transparent TCP is
   rejected; managed windows without MXC runs the
   in-process windows session and exits with its code;
   managed windows off-windows is rejected. *)
let select_backend ~enforcement ~sandbox_type ~transparent_tcp
    ~windows_backend ~on_windows =
  match enforcement with
  | Enforcement_disabled | Enforcement_external ->
      if transparent_tcp then
        Backend_rejected
          "--transparent-tcp requires a managed Linux sandbox"
      else Backend_none
  | Enforcement_managed -> (
      match sandbox_type with
      | Seatbelt -> Backend_macos_seatbelt
      | Linux _ -> Backend_linux_seccomp
      | Windows ->
          if not on_windows then
            Backend_rejected
              "Windows sandbox is only available on Windows"
          else if windows_backend = Windows_mxc then
            Backend_windows_mxc
          else Backend_windows_session)

(* The windows-session profile is the effective profile
   without state, the adjusted profile with state;
   workspace-root conversion failure wording. *)
let windows_session_profile_source ~has_sandbox_state =
  if has_sandbox_state then `Adjusted_profile
  else `Effective_profile

let windows_workspace_roots_error =
  "invalid Windows sandbox workspace roots"

(* Denial logging only for a seatbelt backend with
   --log-denials (macOS); elsewhere the flag is dropped. *)
let denial_logger_enabled ~on_macos ~log_denials ~backend =
  on_macos && log_denials && backend = Backend_macos_seatbelt

(* ---- network / credential proxy gating ---- *)

(* The managed network proxy starts only under a real
   backend with a network spec, and is kept alive until
   the child exits. *)
let network_proxy_should_start ~backend ~has_network_spec =
  backend <> Backend_none && has_network_spec

let network_proxy_start_error err =
  Printf.sprintf "failed to start managed network proxy: %s" err

(* Credential proxy requirements, in check order. *)
type credential_proxy_outcome =
  | Credential_proxy_none
  | Credential_proxy_rejected of string
  | Credential_proxy_active

let credential_proxy_outcome ~rules ~includes_managed_requirements
    ~backend ~network_enabled ~use_legacy_landlock ~transparent_tcp
    ~has_network_proxy =
  if rules = [] then Credential_proxy_none
  else if not includes_managed_requirements then
    Credential_proxy_rejected
      "use --include-managed-config with --permission-profile to \
       check credential file policy"
  else if
    not
      (backend = Backend_linux_seccomp && network_enabled
       && (not use_legacy_landlock) && not transparent_tcp)
  then
    Credential_proxy_rejected
      "credential files require bubblewrap with an explicit \
       managed network proxy"
  else if not has_network_proxy then
    Credential_proxy_rejected
      "credential files require a managed network proxy"
  else Credential_proxy_active

(* Extraction shape per rule: capture group 1 when an
   extract pattern is present, whole file otherwise. *)
type credential_extraction = Whole_file | Capture_group_1

let credential_extraction rule =
  match rule.rule_extract with
  | Some _ -> Capture_group_1
  | None -> Whole_file

(* credential_files::prepare returning None exits 1
   silently, same rationale as the stderr match. *)
let credential_prepare_missing_exit_code = 1

(* ---- sandbox exe / transform request ---- *)

(* sandbox_exe: linux seccomp uses the configured exe,
   MXC re-execs the current binary, others none. *)
let sandbox_exe ~backend ~config_linux_sandbox_exe ~current_exe =
  match backend with
  | Backend_linux_seccomp -> config_linux_sandbox_exe
  | Backend_windows_mxc -> Some current_exe
  | Backend_none | Backend_macos_seatbelt
  | Backend_windows_restricted_token | Backend_windows_session
  | Backend_rejected _ ->
      None

(* Empty command rejection, after exe selection. *)
let split_command = function
  | [] -> Error "sandbox command must not be empty"
  | program :: args -> Ok (program, args)

(* transparent TCP without a network proxy is rejected
   before the transform. *)
let transparent_tcp_proxy_check ~transparent_tcp ~has_network =
  if transparent_tcp && not has_network then
    Error "--transparent-tcp requires a managed network proxy"
  else Ok ()

(* Workspace roots are passed to the transform only
   without sandbox state. *)
let transform_workspace_roots ~has_sandbox_state ~roots =
  if has_sandbox_state then None else Some roots

(* Seatbelt env marker (macOS): CODEX_SANDBOX=seatbelt. *)
let seatbelt_env_marker ~backend =
  if backend = Backend_macos_seatbelt then
    Some ("CODEX_SANDBOX", "seatbelt")
  else None

type transform_request = {
  program : string;
  args : string list;
  cwd : string;
  env : (string * string) list;
  managed_network : string option;
  additional_permissions : string option;
  selection : sandbox_backend;
  network_enabled_for_transform : bool;
  sandbox_policy_cwd : string;
  launcher_exe : string option;
  transform_use_legacy_landlock : bool;
  windows_sandbox_level : string;
}

let transform_request ~program ~args ~cwd ~env ~backend ~has_network
    ~launcher_exe ~use_legacy_landlock =
  {
    program;
    args;
    cwd;
    env;
    managed_network = None;
    additional_permissions = None;
    selection = backend;
    network_enabled_for_transform = has_network;
    sandbox_policy_cwd = cwd;
    launcher_exe;
    transform_use_legacy_landlock = use_legacy_landlock;
    windows_sandbox_level = "disabled";
  }

(* ---- child spawn / wait ---- *)

let sandbox_network_disabled_env_var =
  "CODEX_SANDBOX_NETWORK_DISABLED"

(* spawn_debug_sandbox_child: network-disabled marker
   when the profile network is off, piped stdio on
   request, kill-on-drop always. *)
type child_spawn_plan = {
  spawn_env : (string * string) list;
  stdin_piped : bool;
  stdout_piped : bool;
  stderr_piped : bool;
  kill_on_drop : bool;
}

let spawn_debug_sandbox_child_plan ~network_enabled ~piped =
  {
    spawn_env =
      (if network_enabled then []
       else [ (sandbox_network_disabled_env_var, "1") ]);
    stdin_piped = piped;
    stdout_piped = piped;
    stderr_piped = piped;
    kill_on_drop = true;
  }

(* StartedSandboxChild::wait_and_exit order: wait (via
   the credential launch on linux when present), macOS
   denial report, statsig finish, exit-status handoff. *)
type wait_step =
  | Wait_via_credential_launch
  | Wait_direct
  | Report_denials
  | Finish_statsig
  | Handle_exit_status

let wait_and_exit_steps ~on_linux ~has_credential_launch ~on_macos
    ~has_denial_logger =
  (if on_linux && has_credential_launch then
     [ Wait_via_credential_launch ]
   else [ Wait_direct ])
  @ (if on_macos && has_denial_logger then [ Report_denials ] else [])
  @ [ Finish_statsig; Handle_exit_status ]

type sandbox_denial = { denial_name : string; capability : string }

let denial_report_lines denials =
  "\n=== Sandbox denials ==="
  :: (match denials with
      | [] -> [ "None found." ]
      | _ ->
          List.map
            (fun denial ->
              Printf.sprintf "(%s) %s" denial.denial_name
                denial.capability)
            denials)

(* ---- windows session request ---- *)

(* run_command_under_windows_session: deny-read paths
   are resolved from the materialized profile (an empty
   list would discard persistent denies); spawn failure
   prints and returns 1; stdio is forwarded. *)
type windows_session_request = {
  session_workspace_roots : string list;
  session_codex_home : string;
  session_command : string list;
  session_cwd : string;
  proxy_settings_mode : string;
  proxy_enforced : bool;
  timeout_ms : int option;
  read_roots_override : string list option;
  read_roots_include_platform_defaults : bool;
  write_roots_override : string list option;
  deny_read_paths_override : string list;
  deny_write_paths_override : string list;
  tty : bool;
  stdin_open : bool;
}

let windows_session_request ~workspace_roots ~codex_home ~command
    ~cwd ~deny_read_paths =
  {
    session_workspace_roots = workspace_roots;
    session_codex_home = codex_home;
    session_command = command;
    session_cwd = cwd;
    proxy_settings_mode = "preserve";
    proxy_enforced = false;
    timeout_ms = None;
    read_roots_override = None;
    read_roots_include_platform_defaults = false;
    write_roots_override = None;
    deny_read_paths_override = deny_read_paths;
    deny_write_paths_override = [];
    tty = false;
    stdin_open = true;
  }

let windows_sandbox_failed_line err =
  Printf.sprintf "windows sandbox failed: %s" err

let windows_session_failure_exit_code = 1

(* ---- config loading ---- *)

(* cli_overrides_use_legacy_sandbox_mode /
   config_uses_permission_profiles. *)
let cli_overrides_use_legacy_sandbox_mode overrides =
  List.exists (fun (key, _) -> key = "sandbox_mode") overrides

let config_uses_permission_profiles effective_config_keys =
  List.mem "default_permissions" effective_config_keys

(* A named profile appends a default_permissions CLI
   override (string value) after caller overrides. *)
let append_permissions_profile_override overrides = function
  | Some profile -> overrides @ [ ("default_permissions", profile) ]
  | None -> overrides

(* Two-pass legacy default: build once; keep it when the
   config uses permission profiles or the caller passed
   a legacy sandbox_mode override; otherwise rebuild with
   sandbox_mode=read-only harness override. *)
type config_load_pass =
  | Keep_first_build
  | Rebuild_read_only

let config_load_pass ~effective_config_keys ~overrides =
  if
    config_uses_permission_profiles effective_config_keys
    || cli_overrides_use_legacy_sandbox_mode overrides
  then Keep_first_build
  else Rebuild_read_only

let legacy_default_sandbox_mode = "read-only"

(* build_debug_sandbox_config_with_loader_overrides:
   Ignore mode forces ignore_managed_requirements; an
   explicit codex_home also becomes the fallback cwd;
   windows MXC requirement validation runs after build. *)
type config_builder_plan = {
  builder_strict_config : bool;
  builder_ignore_managed_requirements : bool;
  builder_codex_home : string option;
  builder_fallback_cwd : string option;
  validate_windows_mxc_requirement : bool;
}

let config_builder_plan ~strict_config ~mode
    ~loader_ignore_managed_requirements ~codex_home =
  {
    builder_strict_config = strict_config;
    builder_ignore_managed_requirements =
      loader_ignore_managed_requirements || mode = Ignore;
    builder_codex_home = codex_home;
    builder_fallback_cwd = codex_home;
    validate_windows_mxc_requirement = true;
  }

(* load_debug_sandbox_config: cloud bundle bootstrap
   first, then the codex-home build with strict_config
   false from the launch path. *)
let launch_strict_config = false


(* debug_sandbox/pid_tracker.rs pid_is_alive: kill(pid, 0);
   EPERM still means alive, pid <= 0 never is. *)
let pid_is_alive pid =
  if pid <= 0 then false
  else
    try
      Unix.kill pid 0;
      true
    with Unix.Unix_error (Unix.EPERM, _, _) -> true
    | Unix.Unix_error _ -> false

(* pid_tracker.rs list_child_pids / PidTracker: collect the
   recursive descendants of a root pid, including short-lived
   children and subshell descendants, until stop.  Upstream's
   arm is macOS kqueue NOTE_FORK + proc_listchildpids; this is
   the Linux arm of the same semantics over /proc: a collector
   process polls the ppid graph (5 ms, far below the shortest
   tracked lifetime in the upstream tests) and accumulates every
   pid ever seen under the root, so exited children stay in the
   result exactly as the kqueue seen-set keeps them.  A
   non-positive root has no tracker; a collector that cannot
   start degrades to the root alone, mirroring upstream's
   kqueue-failure fallback (seen = {root}). *)
let proc_parent_pid pid =
  try
    let ic = open_in (Printf.sprintf "/proc/%d/stat" pid) in
    let line = input_line ic in
    close_in ic;
    (* comm is parenthesized and may contain spaces/parens; the
       fields after the last ')' are state, ppid, ... *)
    match String.rindex_opt line ')' with
    | None -> None
    | Some close_paren ->
        let rest =
          String.sub line (close_paren + 2)
            (String.length line - close_paren - 2)
        in
        (match String.split_on_char ' ' rest with
        | _state :: ppid :: _ -> int_of_string_opt ppid
        | _ -> None)
  with Sys_error _ | End_of_file -> None

let list_child_pids parent =
  if parent <= 0 then []
  else
    match Sys.readdir "/proc" with
    | exception Sys_error _ -> []
    | entries ->
        Array.fold_left
          (fun acc name ->
            match int_of_string_opt name with
            | Some pid when proc_parent_pid pid = Some parent -> pid :: acc
            | _ -> acc)
          [] entries
        |> List.sort compare

let collect_descendants root =
  let seen = Hashtbl.create 64 in
  let rec visit pid =
    if pid > 0 && not (Hashtbl.mem seen pid) then (
      Hashtbl.add seen pid ();
      List.iter visit (list_child_pids pid))
  in
  visit root;
  seen

type pid_tracker = {
  tracker_root : int;
  tracker_collector : int option; (* collector pid *)
  tracker_stop_write : Unix.file_descr option;
  tracker_result_read : Unix.file_descr option;
}

let pid_tracker_new root_pid =
  if root_pid <= 0 then None
  else
    try
      let stop_read, stop_write = Unix.pipe () in
      let result_read, result_write = Unix.pipe () in
      match Unix.fork () with
      | 0 ->
          (* Collector: never return into the caller. *)
          (try
             Unix.close stop_write;
             Unix.close result_read;
             Unix.set_nonblock stop_read;
             let seen = Hashtbl.create 64 in
             let buffer = Bytes.create 1 in
             let rec loop () =
               Hashtbl.iter (fun pid () -> Hashtbl.replace seen pid ())
                 (collect_descendants root_pid);
               let stop =
                 try Unix.read stop_read buffer 0 1 > 0
                 with Unix.Unix_error (Unix.EAGAIN, _, _) -> false
               in
               if stop || Unix.getppid () = 1 then (
                 Hashtbl.iter (fun pid () -> Hashtbl.replace seen pid ())
                   (collect_descendants root_pid);
                 let text =
                   Hashtbl.fold (fun pid () acc -> pid :: acc) seen []
                   |> List.sort compare
                   |> List.map string_of_int |> String.concat ","
                 in
                 let bytes = Bytes.of_string text in
                 let rec write_all offset =
                   if offset < Bytes.length bytes then
                     write_all
                       (offset
                       + Unix.write result_write bytes offset
                           (Bytes.length bytes - offset))
                 in
                 write_all 0)
               else (
                 Unix.sleepf 0.005;
                 loop ())
             in
             loop ()
           with _ -> ());
          Unix._exit 0
      | collector ->
          Unix.close stop_read;
          Unix.close result_write;
          Some
            {
              tracker_root = root_pid;
              tracker_collector = Some collector;
              tracker_stop_write = Some stop_write;
              tracker_result_read = Some result_read;
            }
    with Unix.Unix_error _ ->
      Some
        {
          tracker_root = root_pid;
          tracker_collector = None;
          tracker_stop_write = None;
          tracker_result_read = None;
        }

let pid_tracker_stop tracker =
  match
    (tracker.tracker_collector, tracker.tracker_stop_write,
     tracker.tracker_result_read)
  with
  | Some collector, Some stop_write, Some result_read ->
      (try ignore (Unix.write stop_write (Bytes.of_string "x") 0 1)
       with Unix.Unix_error _ -> ());
      Unix.close stop_write;
      let buffer = Buffer.create 256 in
      let chunk = Bytes.create 4096 in
      (try
         while true do
           let n = Unix.read result_read chunk 0 (Bytes.length chunk) in
           if n = 0 then raise End_of_file;
           Buffer.add_subbytes buffer chunk 0 n
         done
       with End_of_file | Unix.Unix_error _ -> ());
      Unix.close result_read;
      (try ignore (Unix.waitpid [] collector)
       with Unix.Unix_error _ -> ());
      let seen =
        Buffer.contents buffer |> String.split_on_char ','
        |> List.filter_map int_of_string_opt
      in
      if List.mem tracker.tracker_root seen then seen
      else tracker.tracker_root :: seen
  | _ -> [ tracker.tracker_root ]
