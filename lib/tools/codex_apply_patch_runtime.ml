(* Apply-patch runtime approval / sandbox-context derivation
   (tools side, unit-test round 22).
   Upstream: core/src/tools/runtimes/apply_patch.rs
   (ApplyPatchApprovalKey, ApplyPatchRequest::approval_action,
   ApplyPatchRuntime Approvable impl: approval_action /
   wants_no_sandbox_approval / exec_approval_requirement,
   ToolRuntime sandbox_cwd / uses_executor_managed_process_
   sandbox, file_system_sandbox_context_for_attempt),
   core/src/tools/sandboxing.rs (executor_windows_sandbox_
   level / executor_windows_sandbox_selection / configured_
   windows_sandbox_selection), sandboxing/src/policy_
   transforms.rs (effective_file_system_sandbox_policy /
   effective_network_sandbox_policy / effective_permission_
   profile with merge_glob_scan_max_depth), protocol/src/
   models.rs (PermissionProfile enforcement /
   from_runtime_permissions_with_enforcement, FileSystem
   Permissions::from_read_write_roots), apply-patch/src/lib.rs
   (ApplyPatchAction::new_add_for_test shape).
   PathUri values travel as file:// URI strings, as in
   codex_patch_safety_permissions. The run() execution body
   (filesystem apply, delta telemetry, sandbox-denial
   detection) stays with the assembly apply_patch handler;
   this module is the approval/sandbox-context derivation the
   orchestrator calls before it. Wiring gap registered in
   DIFFERENTIAL_SCAN_VERDICTS.md round 22: the assembly does
   not yet thread this runtime (its own sandbox-violation
   check + approve_patch host callback remain, fail-closed).
   ococ reuse: none -- ococ has no codex apply_patch runtime,
   approval cache keys or filesystem sandbox contexts. *)

module Json = Codex_json
module Perms = Codex_request_permissions
module Approval = Codex_approval_policy_objects
module Safety = Codex_patch_safety_permissions

(* ---------- turn environment / request ---------- *)

type turn_environment = {
  environment_id : string;
  cwd : string; (* PathUri *)
  user_home_dir : string option; (* PathUri *)
  is_remote : bool;
}

type patch_file_change = Add_change of string

type apply_patch_action = {
  action_cwd : string; (* PathUri *)
  patch : string;
  action_changes : (string * patch_file_change) list;
}

(* ApplyPatchAction::new_add_for_test: filename is the path
   basename, cwd its parent; both expect() upstream, so a
   root/empty path is an error here, never a defaulted cwd. *)
let new_add_for_test path content =
  match (Safety.uri_basename path, Safety.uri_parent path) with
  | Some filename, Some parent ->
      Ok
        {
          action_cwd = parent;
          patch =
            Printf.sprintf
              "*** Begin Patch\n*** Update File: %s\n@@\n+ %s\n*** End Patch"
              filename content;
          action_changes = [ (path, Add_change content) ];
        }
  | _ -> Error "path should not be empty / should have parent"

type apply_patch_request = {
  turn_environment : turn_environment;
  action : apply_patch_action;
  file_paths : string list; (* PathUri list *)
  changes : (string * Json.t) list;
  exec_approval_requirement : Approval.exec_approval_requirement;
  additional_permissions : Perms.profile option;
  permissions_preapproved : bool;
}

(* ApplyPatchRequest::approval_action: environment id, action
   cwd, file paths (foreign-convention URIs preserved
   verbatim), patch text and changes travel unchanged. *)
let request_approval_action request call_id =
  Approval.Apply_patch
    {
      id = call_id;
      environment_id = request.turn_environment.environment_id;
      cwd = request.action.action_cwd;
      files = request.file_paths;
      patch = request.action.patch;
      changes = request.changes;
      permissions_preapproved = request.permissions_preapproved;
    }

(* ---------- Approvable / ToolRuntime surface ---------- *)

let runtime_approval_action request call_id =
  Ok (request_approval_action request call_id)

(* wants_no_sandbox_approval: Never never wants the no-sandbox
   approval path; Granular follows allows_sandbox_approval
   (the sandbox_approval flag alone); OnRequest and
   UnlessTrusted want it. *)
let wants_no_sandbox_approval = function
  | Approval.Ask_never -> false
  | Approval.Ask_granular { allows_sandbox_approval } ->
      allows_sandbox_approval
  | Approval.Ask_on_request -> true
  | Approval.Ask_unless_trusted -> true

(* apply_patch approvals are decided upstream by
   assess_patch_safety; the orchestrator must run that flow
   instead of the global exec approval policy, so the
   request's own requirement is always returned. *)
let exec_approval_requirement request =
  Some request.exec_approval_requirement

let sandbox_cwd request = Some request.turn_environment.cwd

let uses_executor_managed_process_sandbox request =
  request.turn_environment.is_remote

(* ---------- windows sandbox selection (sandboxing.rs) ---------- *)

type sandbox_type =
  | Sandbox_none
  | Sandbox_macos_seatbelt
  | Sandbox_linux_seccomp
  | Sandbox_windows_restricted_token
  | Sandbox_windows_mxc

type windows_sandbox_level =
  | Level_disabled
  | Level_restricted_token
  | Level_elevated

type windows_sandbox_selection =
  | Selection_disabled
  | Selection_restricted_token
  | Selection_elevated
  | Selection_mxc

let cwd_is_windows cwd =
  Safety.infer_path_convention cwd = Some Safety.Windows

(* A windows-convention executor cwd with no configured level
   still gets RestrictedToken (never silently unsandboxed);
   WindowsMxc keeps its own selection path. *)
let executor_windows_sandbox_level windows_sandbox_type
    windows_sandbox_level cwd =
  if
    windows_sandbox_type <> Sandbox_windows_mxc
    && windows_sandbox_level = Level_disabled
    && cwd_is_windows cwd
  then Level_restricted_token
  else windows_sandbox_level

let configured_windows_sandbox_selection windows_sandbox_type
    windows_sandbox_level cwd =
  if not (cwd_is_windows cwd) then Selection_disabled
  else if windows_sandbox_type = Sandbox_windows_mxc then
    Selection_mxc
  else
    match windows_sandbox_level with
    | Level_disabled -> Selection_disabled
    | Level_restricted_token -> Selection_restricted_token
    | Level_elevated -> Selection_elevated

let executor_windows_sandbox_selection windows_sandbox_type
    windows_sandbox_level cwd =
  configured_windows_sandbox_selection windows_sandbox_type
    (executor_windows_sandbox_level windows_sandbox_type
       windows_sandbox_level cwd)
    cwd

(* ---------- effective permissions (policy_transforms.rs) ---------- *)

(* FileSystemPermissions::from_read_write_roots: read entries
   then write entries, glob depth unset. Paths are PathUris
   here (from_read_write_path_uris upstream). *)
let file_system_permissions_from_read_write_roots ~read ~write :
    Perms.file_system_permissions =
  let entries_of access = function
    | None -> []
    | Some paths ->
        List.map
          (fun path -> Safety.entry (Perms.Path path) access)
          paths
  in
  {
    entries = entries_of Perms.Read read @ entries_of Perms.Write write;
    glob_scan_max_depth = None;
  }

type glob_scan_depth = Bounded of int | Unbounded

let effective_glob_scan_depth entries depth =
  if
    List.exists
      (fun (entry : Perms.fs_entry) ->
        entry.access = Perms.Deny
        &&
        match entry.path with
        | Perms.Glob_pattern _ -> true
        | _ -> false)
      entries
  then
    Some
      (match depth with
      | Some depth -> Bounded depth
      | None -> Unbounded)
  else None

let merge_glob_scan_max_depth left_entries left_depth right_entries
    right_depth =
  match
    ( effective_glob_scan_depth left_entries left_depth,
      effective_glob_scan_depth right_entries right_depth )
  with
  | Some Unbounded, _ | _, Some Unbounded -> None
  | Some (Bounded left), Some (Bounded right) -> Some (max left right)
  | Some (Bounded depth), None | None, Some (Bounded depth) ->
      Some depth
  | None, None -> None

(* merge_file_system_policy_with_additional_permissions: only
   a Restricted policy absorbs additional entries (deduped,
   appended in order); Unrestricted / ExternalSandbox policies
   are returned unchanged -- additional permissions neither
   widen nor narrow them. *)
let effective_file_system_sandbox_policy policy additional =
  match additional with
  | None -> policy
  | Some (additional : Perms.profile) -> (
      match additional.file_system with
      | None -> policy
      | Some file_system ->
          if Perms.file_system_is_empty file_system then policy
          else
            match policy.Safety.kind with
            | Safety.Unrestricted | Safety.External_sandbox -> policy
            | Safety.Restricted ->
                let entries =
                  List.fold_left
                    (fun entries entry ->
                      if List.mem entry entries then entries
                      else entries @ [ entry ])
                    policy.Safety.entries file_system.entries
                in
                {
                  policy with
                  Safety.entries;
                  glob_scan_max_depth =
                    merge_glob_scan_max_depth policy.Safety.entries
                      policy.Safety.glob_scan_max_depth
                      file_system.entries
                      file_system.glob_scan_max_depth;
                })

(* effective_network_sandbox_policy: no additional profile
   keeps the base policy; with one, network is Enabled only
   when the base already enables it or the additional profile
   explicitly enables it -- an absent/false flag never
   enables, and never disables an enabled base. *)
let effective_network_sandbox_policy base additional =
  match additional with
  | None -> base
  | Some (additional : Perms.profile) ->
      let additional_enabled =
        match additional.network with
        | Some network -> network.Perms.enabled = Some true
        | None -> false
      in
      if base = Safety.Network_enabled || additional_enabled then
        Safety.Network_enabled
      else Safety.Network_restricted

type sandbox_enforcement =
  | Enforcement_managed
  | Enforcement_disabled
  | Enforcement_external

let profile_enforcement = function
  | Safety.Managed _ -> Enforcement_managed
  | Safety.Disabled_profile -> Enforcement_disabled
  | Safety.External_profile _ -> Enforcement_external

let profile_network_policy = function
  | Safety.Managed { network; _ } -> network
  | Safety.External_profile { network } -> network
  | Safety.Disabled_profile -> Safety.Network_enabled

(* PermissionProfile::from_runtime_permissions_with_enforcement *)
let profile_from_runtime_permissions_with_enforcement enforcement
    file_system network =
  match file_system.Safety.kind with
  | Safety.External_sandbox -> Safety.External_profile { network }
  | Safety.Unrestricted when enforcement = Enforcement_disabled ->
      Safety.Disabled_profile
  | Safety.Restricted | Safety.Unrestricted ->
      Safety.Managed { file_system; network }

let profile_from_runtime_permissions file_system network =
  let enforcement =
    match file_system.Safety.kind with
    | Safety.Restricted | Safety.Unrestricted -> Enforcement_managed
    | Safety.External_sandbox -> Enforcement_external
  in
  profile_from_runtime_permissions_with_enforcement enforcement
    file_system network

(* effective_permission_profile: enforcement is preserved, so
   a Disabled profile stays Disabled and an External profile
   stays External even when additional permissions are
   supplied; the executor (exec-server) profile is the base,
   never the locally materialized one. *)
let effective_permission_profile profile additional =
  let file_system =
    effective_file_system_sandbox_policy
      (Safety.profile_file_system_policy profile)
      additional
  in
  let network =
    effective_network_sandbox_policy
      (profile_network_policy profile)
      additional
  in
  profile_from_runtime_permissions_with_enforcement
    (profile_enforcement profile)
    file_system network

(* ---------- file system sandbox context ---------- *)

type sandbox_override =
  | No_override
  | Escalated_sandbox_with_restrictions
  | Bypass_sandbox_first_attempt

type sandbox_attempt = {
  sandbox_override : sandbox_override;
  sandbox_requested : bool;
  (* locally materialized profile; not what the executor runs *)
  permissions : Safety.permission_profile;
  exec_server_permissions : Safety.permission_profile;
  sandbox_cwd : string; (* PathUri *)
  workspace_roots : string list; (* PathUri list *)
  use_legacy_landlock : bool;
  windows_sandbox_type : sandbox_type;
  windows_sandbox_level : windows_sandbox_level;
}

type file_system_sandbox_context = {
  context_sandbox_override : sandbox_override;
  context_permissions : Safety.permission_profile;
  context_cwd : string;
  context_workspace_roots : string list;
  context_user_home_dir : string option;
  context_temporary_directories : string list option;
  context_windows_sandbox_selection : windows_sandbox_selection;
  context_windows_sandbox_proxy_settings_mode : string option;
  context_use_legacy_landlock : bool;
}

(* file_system_sandbox_context_for_attempt: no sandbox
   requested means no context at all (never a widened
   default); otherwise the executor profile merged with the
   request's additional permissions, the attempt cwd/roots,
   the turn environment's user home, and the executor windows
   selection derived from the attempt cwd convention. *)
let file_system_sandbox_context_for_attempt request attempt =
  if not attempt.sandbox_requested then None
  else
    Some
      {
        context_sandbox_override = attempt.sandbox_override;
        context_permissions =
          effective_permission_profile attempt.exec_server_permissions
            request.additional_permissions;
        context_cwd = attempt.sandbox_cwd;
        context_workspace_roots = attempt.workspace_roots;
        context_user_home_dir =
          request.turn_environment.user_home_dir;
        context_temporary_directories = None;
        context_windows_sandbox_selection =
          executor_windows_sandbox_selection
            attempt.windows_sandbox_type
            attempt.windows_sandbox_level attempt.sandbox_cwd;
        context_windows_sandbox_proxy_settings_mode = None;
        context_use_legacy_landlock = attempt.use_legacy_landlock;
      }
