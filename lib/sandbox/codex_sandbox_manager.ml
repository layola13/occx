(* Sandbox manager, Linux backend argv, violation detection,
   policy transforms, spawn surface.

   Upstream: codex-rs/sandboxing/src/{lib,manager,linux,
   linux_pid_namespace,violation,spawn,policy_transforms}.rs,
   codex-rs/protocol/src/sandbox.rs (SandboxType).
   Baseline: openai/codex HEAD 52baeae.

   PermissionProfile / FileSystemSandboxPolicy typed forms belong
   to the protocol line (CONTRACT section 1); here transforms run
   on the SandboxPolicy-level shape this track owns, and the
   profile-JSON string is passed through opaquely exactly as
   sandboxing/src/linux.rs emits it. launch.rs + linux_policy.rs
   helper-policy binding/encoding is transcribed in
   Codex_sandbox_launch; argv order and flag spellings are here.
   seatbelt.rs/windows.rs types + policy shapes are in
   Codex_seatbelt_windows (P2 platform execution, PLAN 8-7). ococ reuse: none applicable -- ococ has no
   sandbox manager (permission.ml is the approval popup, a
   different surface; CONTRACT section 9 hybrid gate). *)

open Codex_sandbox_policy

(* ---- SandboxType (protocol/src/sandbox.rs) ---- *)

type sandbox_type =
  | None_type
  | Macos_seatbelt
  | Linux_seccomp
  | Windows_restricted_token
  | Windows_mxc

let sandbox_type_metric_tag = function
  | None_type -> "none"
  | Macos_seatbelt -> "seatbelt"
  | Linux_seccomp -> "linux_seccomp"
  | Windows_restricted_token -> "windows_restricted_token"
  | Windows_mxc -> "windows_mxc"

(* manager.rs SandboxablePreference *)
type sandboxable_preference = Auto | Require | Forbid

(* manager.rs get_platform_sandbox, Linux-first host *)
let get_platform_sandbox ~windows_sandbox_enabled =
  ignore windows_sandbox_enabled;
  Some Linux_seccomp

(* policy_transforms.rs should_require_platform_sandbox: a sandbox
   is required unless filesystem and network are both unrestricted
   (managed-network requirements always require it). *)
let should_require_platform_sandbox policy
    ~has_managed_network_requirements =
  (* policy_transforms.rs should_require_platform_sandbox_for_convention:
     managed requirements always require; network disabled requires
     unless ExternalSandbox kind; network enabled requires only for
     Restricted without full disk write. *)
  if has_managed_network_requirements then true
  else if not (has_full_network_access policy) then
    file_system_sandbox_kind policy <> External_sandbox_kind
  else
    match file_system_sandbox_kind policy with
    | Restricted -> not (has_full_disk_write_access policy)
    | Unrestricted | External_sandbox_kind -> false

(* manager.rs SandboxManager::should_sandbox / select_initial *)
let should_sandbox policy pref ~has_managed_network_requirements =
  match pref with
  | Forbid -> false
  | Require -> true
  | Auto ->
      should_require_platform_sandbox policy
        ~has_managed_network_requirements

let select_initial policy pref ~windows_sandbox_type
    ~has_managed_network_requirements =
  if not (should_sandbox policy pref ~has_managed_network_requirements)
  then None_type
  else
    match
      get_platform_sandbox
        ~windows_sandbox_enabled:(windows_sandbox_type <> None_type)
    with
    | Some t -> t
    | None -> None_type

(* ---- manager.rs request/error types ---- *)

type sandbox_command = {
  program : string;
  args : string list;
  cwd : string;
  env : (string * string) list;
  managed_network_json : string option;
}

type sandbox_exec_request = {
  command : string list;
  native_program : string option;
  attached_fds : int list;
  cwd : string;
  sandbox_policy_cwd : string;
  env : (string * string) list;
  sandbox : sandbox_type;
  permission_profile_json : string;
  arg0 : string option;
}

let program_and_args req =
  match req.command with
  | [] -> None
  | program :: args ->
      Some
        ( (match req.native_program with
           | Some p -> p
           | None -> program),
          args )

type sandbox_selection =
  | Explicit of sandbox_type
  | Platform of {
      preference : sandboxable_preference;
      windows_sandbox : sandbox_type;
    }

type sandbox_network = {
  enforce_managed_network : bool;
  environment_id : string option;
}

type sandbox_executables =
  | Launcher of string option
  | Executor of {
      codex : string;
      linux_sandbox : string option;
      arg0 : string option;
    }

type sandbox_transform_error =
  | Invalid_policy of string
  | Invalid_command_cwd of { cwd : string; source : string }
  | Invalid_sandbox_policy_cwd of { cwd : string; source : string }
  | Missing_linux_sandbox_executable
  | Sandbox_unavailable
  | Windows_mxc_preparation of string
  | Environment_network_proxy of string
  | Wsl1_unsupported_for_bubblewrap
  | Seatbelt_unavailable

(* Display wording verbatim (manager.rs). *)
let sandbox_transform_error_to_string = function
  | Invalid_policy e -> e
  | Invalid_command_cwd { cwd; source } ->
      Printf.sprintf "command cwd URI `%s` is not valid on this host: %s"
        cwd source
  | Invalid_sandbox_policy_cwd { cwd; source } ->
      Printf.sprintf
        "sandbox policy cwd URI `%s` is not valid on this host: %s" cwd
        source
  | Sandbox_unavailable ->
      "sandbox intent cannot be enforced on this executor"
  | Missing_linux_sandbox_executable ->
      "missing codex-linux-sandbox executable path"
  | Windows_mxc_preparation e ->
      Printf.sprintf "failed to prepare MXC sandbox: %s" e
  | Environment_network_proxy e ->
      Printf.sprintf "failed to prepare environment network proxy: %s" e
  | Wsl1_unsupported_for_bubblewrap -> Codex_bwrap.wsl1_bwrap_warning
  | Seatbelt_unavailable -> "seatbelt sandbox is only available on macOS"

(* ---- linux.rs backend ---- *)

(* linux_pid_namespace.rs *)
type linux_sandbox_pid_namespace = Isolate | Inherit

let codex_linux_sandbox_arg0 = "codex-linux-sandbox"

(* linux.rs uses_legacy_landlock: proxy routing needs bubblewrap's
   isolated network namespace. *)
let uses_legacy_landlock ~requested ~enforce_managed_network =
  requested && not enforce_managed_network

type linux_sandbox_mode =
  | Bubblewrap of { managed_network_json : string option }
  | Legacy_landlock

let linux_sandbox_mode_resolve ~use_legacy_landlock ~managed_network_json =
  if
    uses_legacy_landlock ~requested:use_legacy_landlock
      ~enforce_managed_network:(managed_network_json <> None)
  then Legacy_landlock
  else Bubblewrap { managed_network_json }

(* create_linux_sandbox_command_args_for_permission_profile:
   profile JSON flag before helper feature flags, then -- command. *)
let create_linux_sandbox_command_args ~command ~command_cwd
    ~permission_profile_json ~sandbox_policy_cwd mode =
  let args =
    [ "--sandbox-policy-cwd"; sandbox_policy_cwd; "--command-cwd";
      command_cwd; "--permission-profile"; permission_profile_json ]
  in
  let args =
    match mode with
    | Bubblewrap { managed_network_json = Some json } ->
        args @ [ "--managed-network"; json ]
    | Bubblewrap { managed_network_json = None } -> args
    | Legacy_landlock -> args @ [ "--use-legacy-landlock" ]
  in
  args @ [ "--" ] @ command

(* Linux backend prepare: wrap [exec] with the helper executable.
   Flag insertion order transcribed: expected-cwd-identity, then
   inherit-pid-namespace, then transparent-tcp are each inserted
   at the front, so transparent-tcp ends up first. *)
let prepare_linux ~sandbox_exe ~pid_namespace ~transparent_tcp
    ~use_legacy_landlock ~managed_network_json ~expected_cwd_identity
    (req : sandbox_exec_request) =
  match sandbox_exe with
  | None -> Error Missing_linux_sandbox_executable
  | Some exe ->
      let mode =
        linux_sandbox_mode_resolve ~use_legacy_landlock
          ~managed_network_json
      in
      let args =
        create_linux_sandbox_command_args ~command:req.command
          ~command_cwd:req.cwd
          ~permission_profile_json:req.permission_profile_json
          ~sandbox_policy_cwd:req.sandbox_policy_cwd mode
      in
      let args =
        match expected_cwd_identity with
        | Some id -> ("--expected-cwd-identity=" ^ id) :: args
        | None -> args
      in
      let args =
        if pid_namespace = Inherit then "--inherit-pid-namespace" :: args
        else args
      in
      let args =
        if transparent_tcp then "--transparent-tcp" :: args else args
      in
      (* linux.rs: arg0 is the exe path itself only when it is
         valid UTF-8 (exe.to_str()) and its Path::file_name is
         the helper basename; otherwise the bare basename. *)
      let arg0 =
        let valid_utf8 =
          let n = String.length exe in
          let cont i = i < n && Char.code exe.[i] land 0xC0 = 0x80 in
          let rec go i =
            if i >= n then true
            else
              let c = Char.code exe.[i] in
              if c < 0x80 then go (i + 1)
              else if c >= 0xC2 && c <= 0xDF then cont (i + 1) && go (i + 2)
              else if c = 0xE0 then
                i + 1 < n && Char.code exe.[i + 1] >= 0xA0
                && Char.code exe.[i + 1] <= 0xBF && cont (i + 2)
                && go (i + 3)
              else if (c >= 0xE1 && c <= 0xEC) || c = 0xEE || c = 0xEF then
                cont (i + 1) && cont (i + 2) && go (i + 3)
              else if c = 0xED then
                i + 1 < n && Char.code exe.[i + 1] >= 0x80
                && Char.code exe.[i + 1] <= 0x9F && cont (i + 2)
                && go (i + 3)
              else if c = 0xF0 then
                i + 1 < n && Char.code exe.[i + 1] >= 0x90
                && Char.code exe.[i + 1] <= 0xBF && cont (i + 2)
                && cont (i + 3) && go (i + 4)
              else if c >= 0xF1 && c <= 0xF3 then
                cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
              else if c = 0xF4 then
                i + 1 < n && Char.code exe.[i + 1] >= 0x80
                && Char.code exe.[i + 1] <= 0x8F && cont (i + 2)
                && cont (i + 3) && go (i + 4)
              else false
          in
          go 0
        in
        let file_name =
          let parts =
            String.split_on_char '/' exe
            |> List.filter (fun part -> part <> "" && part <> ".")
          in
          match List.rev parts with
          | ".." :: _ | [] -> None
          | part :: _ -> Some part
        in
        if valid_utf8 && file_name = Some codex_linux_sandbox_arg0 then exe
        else codex_linux_sandbox_arg0
      in
      Ok { req with command = exe :: args; arg0 = Some arg0 }

(* ---- policy_transforms.rs (SandboxPolicy-level) ---- *)

(* merge_network_access: enabled only if both enable it when
   intersecting; either enables it when merging grants. *)
let merge_network_access a b = a || b
let intersect_network_access a b = a && b

(* effective_network_sandbox_policy / effective_permission_profile
   at policy level: additional permissions can only widen a
   workspace-write root set, never a read-only policy's write
   access (materialize_additional_permissions). *)
let effective_policy base ~additional_writable_roots
    ~additional_network =
  match base with
  | Workspace_write w ->
      Workspace_write
        { w with
          writable_roots = w.writable_roots @ additional_writable_roots;
          network_access = w.network_access || additional_network }
  | Read_only r ->
      Read_only { network_access = r.network_access || additional_network }
  | other -> other

(* intersect_permission_profiles: the more restrictive of two
   policies wins (read-only < workspace-write < danger). *)
let policy_rank = function
  | Read_only _ -> 0
  | Workspace_write _ -> 1
  | External_sandbox _ -> 2
  | Danger_full_access -> 3

let intersect_policies a b =
  let network =
    intersect_network_access (has_full_network_access a)
      (has_full_network_access b)
  in
  let base = if policy_rank a <= policy_rank b then a else b in
  match base with
  | Read_only _ -> Read_only { network_access = network }
  | Workspace_write w ->
      Workspace_write { w with network_access = network }
  | other -> other

(* ---- violation.rs ---- *)

let exit_code_signal_base = 128
let sigsys = 31

let sandbox_denied_keywords =
  [ ("operation not permitted", "operation_not_permitted");
    ("permission denied", "permission_denied");
    ("read-only file system", "read_only_file_system");
    ("seccomp", "policy_denied");
    ("sandbox", "policy_denied");
    ("landlock", "policy_denied");
    ("failed to write file", "failed_to_write_file") ]

type exec_output = {
  exit_code : int;
  stdout : string;
  stderr : string;
  aggregated_output : string;
}

type sandbox_denial = {
  backend : string;
  reason : string;
  output : string option;
}

let filesystem_reason_from_output out =
  if out.exit_code = 0 then None
  else
    let sections = [ out.stderr; out.stdout; out.aggregated_output ] in
    let rec search = function
      | [] -> None
      | section :: rest ->
          let lower = String.lowercase_ascii section in
          let hit =
            List.find_opt
              (fun (needle, _) -> Codex_bwrap.contains lower needle)
              sandbox_denied_keywords
          in
          (match hit with
           | Some (_, reason) -> Some (reason, section)
           | None -> search rest)
    in
    search sections

let sandbox_denial_detect sandbox_type out =
  let backend =
    match sandbox_type with
    | None_type -> None
    | Macos_seatbelt -> Some "seatbelt"
    | Linux_seccomp -> Some "linux_sandbox"
    | Windows_restricted_token -> Some "windows_sandbox"
    | Windows_mxc -> Some "windows_mxc"
  in
  match backend with
  | None -> None
  | Some backend -> (
      match filesystem_reason_from_output out with
      | Some (reason, output) ->
          Some { backend; reason; output = Some output }
      | None ->
          (* Only a seccomp SIGSYS is sufficient without a message. *)
          if
            sandbox_type = Linux_seccomp
            && out.exit_code = exit_code_signal_base + sigsys
          then Some { backend; reason = "sigsys"; output = None }
          else None)

let is_likely_executor_managed_sandbox_denied out =
  filesystem_reason_from_output out <> None

let extract_denied_path_from_text text =
  (* Upstream loop order: per line (Rust lines(): trailing \r
     stripped, no final empty line), per marker in table order;
     a marker whose candidate is not path-like does not end the
     search -- the next marker on the same line is still tried. *)
  let markers =
    [ ": operation not permitted"; ": permission denied";
      ": read-only file system" ]
  in
  let lines =
    if text = "" then []
    else
      let parts = String.split_on_char '\n' text in
      let parts =
        if text.[String.length text - 1] = '\n' then
          match List.rev parts with
          | _ :: rest -> List.rev rest
          | [] -> []
        else parts
      in
      List.map
        (fun line ->
          let n = String.length line in
          if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1)
          else line)
        parts
  in
  let marker_start line marker =
    let lm = String.length marker in
    let rec go i =
      if i >= String.length line then None
      else if
        line.[i] = ':' && i + lm <= String.length line
        && String.lowercase_ascii (String.sub line i lm) = marker
      then Some i
      else go (i + 1)
    in
    go 0
  in
  List.find_map
    (fun line ->
      List.find_map
        (fun marker ->
          match marker_start line marker with
          | None -> None
          | Some idx ->
              let prefix = String.sub line 0 idx in
              let candidate =
                match
                  let rec rfind i =
                    if i < 0 then None
                    else if
                      i + 1 < String.length prefix
                      && prefix.[i] = ':' && prefix.[i + 1] = ' '
                    then Some i
                    else rfind (i - 1)
                  in
                  rfind (String.length prefix - 2)
                with
                | Some i ->
                    String.sub prefix (i + 2)
                      (String.length prefix - i - 2)
                | None -> prefix
              in
              let candidate = trim candidate in
              (* Rust trim_matches removes every leading/trailing
                 occurrence, not one matched pair. *)
              let candidate =
                let strip_all c s =
                  let n = String.length s in
                  let i = ref 0 in
                  while !i < n && s.[!i] = c do
                    incr i
                  done;
                  let j = ref (n - 1) in
                  while !j >= !i && s.[!j] = c do
                    decr j
                  done;
                  if !j < !i then "" else String.sub s !i (!j - !i + 1)
                in
                strip_all '\'' (strip_all '"' candidate)
              in
              if
                is_absolute candidate
                || (String.length candidate >= 2
                   && String.sub candidate 0 2 = "./")
                || (String.length candidate >= 3
                   && String.sub candidate 0 3 = "../")
              then Some candidate
              else None)
        markers)
    lines

let sandbox_denial_denied_path denial =
  match denial.output with
  | None -> None
  | Some output -> extract_denied_path_from_text output

(* ---- spawn.rs surface ---- *)

(* spawn.rs SpawnOptions: terminal and standard I/O options for
   a prepared command; inherited_fds are ChildFds descriptor
   numbers. *)
type spawn_options = {
  tty : bool;
  stdin_open : bool;
  inherited_fds : int list;
}

(* spawn.rs PTY/pipe spawn: Codex_mount_projection_policy (ococ
   pty_stubs engine shape); this module transforms argv. *)

(* ---- seatbelt.rs / windows.rs surface (P2, PLAN 8-7) ---- *)

let macos_path_to_seatbelt_executable = "/usr/bin/sandbox-exec"

(* windows.rs WindowsSandboxFilesystemOverrides, field-for-field:
   read/write overrides are options (Some [] is distinct from
   None), platform-defaults is explicit, and both deny lists
   ride along. *)
type windows_sandbox_filesystem_overrides = {
  read_roots_override : string list option;
  read_roots_include_platform_defaults : bool;
  write_roots_override : string list option;
  additional_deny_read_paths : string list;
  additional_deny_write_paths : string list;
}

(* seatbelt.rs/windows.rs/windows_mxc.rs profile generation:
   Codex_seatbelt_windows (types + policy shapes, P2); surface
   and error wording above. *)
