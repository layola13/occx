(* Permission-policy query surface (T2 protocol; transcription
   only, hard rule until 2026-12-24 07:36 CST).

   Upstream: codex-rs/protocol/src/permissions.rs -- the
   FileSystemSandboxEntry / ReadDenyMatcher / FileSystemSandboxPolicy
   query and legacy-projection methods that earlier rounds named
   but did not give bodies under their upstream names
   (skips_missing_path, legacy_writable_path, ReadDenyMatcher
   constructors and checks, grants_root_write entry form,
   has_workspace_root_rules, remove_skip_missing_path_entries,
   has_explicit_non_write_entry_for_local_path_with_cwd,
   has_denied_read_restrictions_for_convention,
   from_legacy_sandbox_policy_preserving_deny_entries,
   preserve_deny_read_restrictions_from, workspace_write /
   workspace_write_template, from_legacy_sandbox_policy_for_cwd,
   with_workspace_write_cwd, full-disk read/write convention
   forms, include_platform_defaults, local read/write matchers,
   with_additional_readable/writable_roots,
   needs_direct_runtime_enforcement, is_semantically_equivalent_to,
   readable/configured/writable/unreadable roots and globs,
   with_expanded_deny_globs, to_legacy_sandbox_policy with its
   three projections, resolved_entries context form,
   compatibility/remote-compatibility sandbox policies,
   default_read_only_subpaths_for_writable_root), plus
   protocol/src/models.rs SandboxPermissions predicates,
   FileSystemPermissions::from_read_write_path_uris,
   ActivePermissionProfile constructors, and the PermissionProfile
   derivations (intersect_with_read_only,
   from_runtime_permissions_with_enforcement,
   from_legacy_sandbox_policy_template/for_cwd,
   has_inherited_metadata, has_workspace_root_rules,
   legacy_sandbox_policy_label, to_legacy_sandbox_policy_template,
   to_runtime_permissions), and permission_profile_snapshot.rs
   active-profile workspace-root binding.

   Reuse (iron rule): entry/policy/profile types and JSON shapes
   are Codex_models unchanged; the POSIX resolved-entry engine,
   glob matcher, read-deny matcher preparation and access
   resolution are Codex_protocol_auxiliary_types unchanged; the
   enforcement projection, writable-root record, path-convention
   inference and dedup are Codex_permissions_enforcement
   unchanged; the legacy SandboxPolicy record is
   Codex_config_types unchanged. ococ's sandbox code carries
   opencode approval semantics with no codex permission-profile
   surface, so nothing is copied from it and there is no dune
   dependency on the ococ library. Filesystem probes that
   upstream performs inline (is_dir/is_file/gitdir pointer) are
   injected as a probe record so the decision order stays
   verbatim without touching the host. Paths stay strings (the
   established representation); Windows paths are data. *)

module Models = Codex_models
module Aux = Codex_protocol_auxiliary_types
module Enforcement = Codex_permissions_enforcement
module Config = Codex_config_types
module Protected = Codex_permissions_protected_targets

type entry = Models.file_system_sandbox_entry
type policy = Models.file_system_sandbox_policy
type access = Models.file_system_access_mode
type convention = Enforcement.path_convention

let native_convention = Enforcement.Posix

(* AbsolutePathBuf::from_absolute_path absolutizes a relative
   cwd against the process cwd (legacy relative-cwd pin). *)
let absolutize_cwd cwd =
  if String.length cwd > 0 && cwd.[0] = '/' then Aux.normalize_path cwd
  else Aux.normalize_path (Sys.getcwd () ^ "/" ^ cwd)

let ctx_of_cwd cwd : Aux.policy_context =
  let cwd = absolutize_cwd cwd in
  { Aux.ctx_cwd = cwd;
    ctx_workspace_roots = [ cwd ];
    ctx_user_home_dir =
      (match Sys.getenv_opt "HOME" with
       | Some home when home <> "" -> Some home
       | _ -> None);
    ctx_temporary_directories =
      Some
        (match Sys.getenv_opt "TMPDIR" with
         | Some dir when dir <> "" && Filename.is_relative dir = false ->
             [ dir ]
         | _ -> []) }

let is_absolute path =
  String.length path > 0 && path.[0] = '/'

(* resolve_candidate_path: absolute stays, relative joins cwd;
   a relative cwd absolutizes against the process cwd. *)
let resolve_candidate_path path cwd =
  if is_absolute path then Some (Aux.normalize_path path)
  else Some (Aux.path_join (absolutize_cwd cwd) path)

let absolute_root_path_for_cwd _cwd = "/"

(* ---- SandboxPermissions (models.rs) ---- *)

type sandbox_permissions =
  | Use_default
  | Require_escalated
  | With_additional_permissions

let sandbox_permissions_default = Use_default

let sandbox_permissions_to_string = function
  | Use_default -> "use_default"
  | Require_escalated -> "require_escalated"
  | With_additional_permissions -> "with_additional_permissions"

let sandbox_permissions_of_string = function
  | "use_default" -> Ok Use_default
  | "require_escalated" -> Ok Require_escalated
  | "with_additional_permissions" -> Ok With_additional_permissions
  | s -> Error ("unknown variant `" ^ s ^ "` for sandbox_permissions")

let requires_escalated_permissions = function
  | Require_escalated -> true
  | Use_default | With_additional_permissions -> false

let requests_sandbox_override = function
  | Use_default -> false
  | Require_escalated | With_additional_permissions -> true

let uses_additional_permissions = function
  | With_additional_permissions -> true
  | Use_default | Require_escalated -> false

(* ---- FileSystemSandboxEntry methods ---- *)

let skips_missing_path (e : entry) = Models.fs_entry_skips_missing e

let inherited_metadata_source (e : entry) =
  Models.fs_entry_inherited_metadata_source e

(* legacy_writable_path: only an explicit writable path entry
   projects; special paths and globs are the adapter's separate
   concern. A non-absolute concrete path is the io error arm. *)
let legacy_writable_path (e : entry) : (string option, string) result =
  match e.Models.entry_path with
  | Models.Fs_path path when Models.access_can_write e.Models.entry_access ->
      if is_absolute path then Ok (Some (Aux.normalize_path path))
      else Error ("path is not absolute: " ^ path)
  | Models.Fs_path _ | Models.Fs_special _ | Models.Fs_glob_pattern _ ->
      Ok None

(* project_roots_glob_pattern / has_workspace_root_rules over the
   raw entry list (not the resolved roots). *)
let project_roots_glob_pattern subpath =
  Aux.project_roots_glob_pattern subpath

let has_workspace_root_rules entries =
  List.exists
    (fun (e : entry) ->
      match e.Models.entry_path with
      | Models.Fs_special (Models.Special_project_roots _) -> true
      | Models.Fs_glob_pattern pattern ->
          let prefix = Aux.project_roots_glob_pattern_prefix in
          String.length pattern >= String.length prefix
          && String.sub pattern 0 (String.length prefix) = prefix
      | Models.Fs_path _ | Models.Fs_special _ -> false)
    entries

(* special_path_matches_path_uri (permissions.rs): only the
   cwd-independent specials fold against a concrete path --
   Root is a lexical root (depth known, no parent: "/",
   a drive root, a URI root), SlashTmp is exactly "/tmp"
   under the POSIX convention. Fs_path strings are PathUri
   or legacy absolute spellings. *)
let path_uri_host path =
  (* scheme://host/... host component, if any *)
  let len = String.length path in
  let rec find_scheme i =
    if i + 2 < len && path.[i] = ':' && path.[i + 1] = '/'
       && path.[i + 2] = '/'
    then Some (i + 3)
    else if
      i < len
      && ((path.[i] >= 'a' && path.[i] <= 'z')
          || (path.[i] >= 'A' && path.[i] <= 'Z')
          || (path.[i] >= '0' && path.[i] <= '9')
          || path.[i] = '+' || path.[i] = '-' || path.[i] = '.')
    then find_scheme (i + 1)
    else None
  in
  if len > 0 && ((path.[0] >= 'a' && path.[0] <= 'z')
                 || (path.[0] >= 'A' && path.[0] <= 'Z'))
  then
    match find_scheme 1 with
    | None -> None
    | Some start ->
        let stop =
          match String.index_from_opt path start '/' with
          | Some i -> i
          | None -> len
        in
        let host = String.sub path start (stop - start) in
        if host = "" then None else Some host
  else None

let path_uri_path_part path =
  (* strip scheme://host, keep the path component *)
  let len = String.length path in
  match path_uri_host path with
  | Some _ -> (
      match String.index_opt path '/' with
      | _ -> (
          (* first '/' after "://" *)
          let rec go i =
            if i + 2 < len && path.[i] = ':' && path.[i + 1] = '/'
               && path.[i + 2] = '/'
            then
              match String.index_from_opt path (i + 3) '/' with
              | Some j -> String.sub path j (len - j)
              | None -> "/"
            else go (i + 1)
          in
          go 0))
  | None ->
      if len >= 7 && String.sub path 0 7 = "file://" then
        String.sub path 7 (len - 7)
      else path

let special_path_matches_path_uri value path =
  match value with
  | Models.Special_root ->
      let part = path_uri_path_part path in
      Aux.normalize_path part = "/"
      || Aux.path_is_windows_spelling part
         && (let p =
               String.map (fun c -> if c = '/' then '\\' else c) part
             in
             String.length p = 3 && p.[1] = ':' && p.[2] = '\\'
             || String.length p = 2 && p.[1] = ':')
  | Models.Special_slash_tmp ->
      (not (Aux.path_is_windows_spelling path))
      && Aux.normalize_path (path_uri_path_part path) = "/tmp"
  | _ -> false

(* special_paths_share_target (permissions.rs): inherited
   metadata boundaries never share a target. *)
let special_paths_share_target a b =
  match a, b with
  | Models.Special_root, Models.Special_root
  | Models.Special_minimal, Models.Special_minimal
  | Models.Special_tmpdir, Models.Special_tmpdir
  | Models.Special_slash_tmp, Models.Special_slash_tmp -> true
  | ( Models.Special_project_roots { subpath = x },
      Models.Special_project_roots { subpath = y } ) -> x = y
  | ( Models.Special_unknown { path = x; subpath = xs },
      Models.Special_unknown { path = y; subpath = ys } ) ->
      x = y && xs = ys
  | _ -> false

(* file_system_paths_share_target (permissions.rs), native
   (POSIX) convention: PathUri equality for concrete paths
   (canonicalized spelling), glob-pattern equality, and
   the special fold above. *)
let file_system_paths_share_target a b =
  match a, b with
  | Models.Fs_path x, Models.Fs_path y ->
      Aux.normalize_path (path_uri_path_part x)
      = Aux.normalize_path (path_uri_path_part y)
      && path_uri_host x = path_uri_host y
  | Models.Fs_special x, Models.Fs_special y ->
      special_paths_share_target x y
  | Models.Fs_path path, Models.Fs_special value
  | Models.Fs_special value, Models.Fs_path path ->
      (* infer_path_convention == native (POSIX): a legacy
         absolute path or a hostless file URI; env:// and
         other opaque URIs infer no convention *)
      (String.length path > 0 && path.[0] = '/'
       || (String.length path >= 8
           && String.sub path 0 8 = "file:///"))
      && special_path_matches_path_uri value path
  | Models.Fs_glob_pattern x, Models.Fs_glob_pattern y -> x = y
  | Models.Fs_glob_pattern _, _ | _, Models.Fs_glob_pattern _ -> false

(* grants_root_write, entry form: a deny at the same root
   overrides a write; child restrictions only narrow it.
   MXC expands a :root deny to every drive, so a concrete
   root path is denied by :root only when its URL has no
   host (a single drive deny cannot cancel a :root write
   on the remaining drives). *)
let entry_is_root (e : entry) =
  match e.Models.entry_path with
  | Models.Fs_special Models.Special_root -> true
  | Models.Fs_path path ->
      special_path_matches_path_uri Models.Special_root path
  | Models.Fs_glob_pattern _ | Models.Fs_special _ -> false

let grants_root_write entries =
  let denied (path : Models.file_system_path) =
    List.exists
      (fun (other : entry) ->
        other.Models.entry_access = Models.Access_deny
        && (path = other.Models.entry_path
            || (match path, other.Models.entry_path with
                | Models.Fs_path p, Models.Fs_special Models.Special_root ->
                    path_uri_host p = None
                | _ -> false)
            || file_system_paths_share_target path other.Models.entry_path))
      entries
  in
  List.exists
    (fun (e : entry) ->
      Models.access_can_write e.Models.entry_access
      && entry_is_root e
      && not (denied e.Models.entry_path))
    entries

(* ---- policy constructors / entry surgery ---- *)

let policy_read_only () = Models.fs_policy_read_only ()
let policy_unrestricted = Models.fs_policy_unrestricted
let policy_external_sandbox = Models.fs_policy_external
let policy_restricted entries = Models.fs_policy_restricted entries
let policy_default () = policy_read_only ()

let remove_skip_missing_path_entries (p : policy) : policy =
  { p with
    Models.fs_entries =
      List.filter (fun e -> not (skips_missing_path e)) p.Models.fs_entries }

let resolve_entry_path ctx (path : Models.file_system_path) =
  match path with
  | Models.Fs_path p ->
      let p = Aux.entry_path_native_string p in
      if is_absolute p then Some (Aux.normalize_path p) else None
  | Models.Fs_glob_pattern _ -> None
  | Models.Fs_special Models.Special_root ->
      Some (absolute_root_path_for_cwd ctx.Aux.ctx_cwd)
  | Models.Fs_special sp -> (
      match Aux.resolve_special_path ctx sp with
      | first :: _ -> Some first
      | [] -> None)

let has_explicit_non_write_entry_for_local_path_with_cwd (p : policy) path cwd =
  match resolve_candidate_path path cwd with
  | None -> false
  | Some resolved ->
      let ctx = ctx_of_cwd cwd in
      List.exists
        (fun (e : entry) ->
          (not (skips_missing_path e))
          && (not (Models.access_can_write e.Models.entry_access))
          && resolve_entry_path ctx e.Models.entry_path = Some resolved)
        p.Models.fs_entries

let has_root_access (p : policy) predicate =
  p.Models.fs_kind = Models.Fs_kind_restricted
  && List.exists
       (fun (e : entry) ->
         e.Models.entry_path = Models.Fs_special Models.Special_root
         && predicate e.Models.entry_access)
       p.Models.fs_entries

let has_denied_read_restrictions_for_convention (p : policy) convention =
  p.Models.fs_kind = Models.Fs_kind_restricted
  && List.exists
       (fun (e : entry) ->
         e.Models.entry_access = Models.Access_deny
         && inherited_metadata_source e = None
         && not
              (e.Models.entry_path
               = Models.Fs_special Models.Special_slash_tmp
               && convention = Some Enforcement.Windows))
       p.Models.fs_entries

let has_denied_read_restrictions (p : policy) =
  has_denied_read_restrictions_for_convention p (Some native_convention)

(* has_write_narrowing_entries / has_same_target_write_override:
   a shadowed read entry (same-target write wins) must not
   downgrade full-disk write. *)
let has_same_target_write_override (p : policy) (entry : entry) =
  List.exists
    (fun (candidate : entry) ->
      Models.access_can_write candidate.Models.entry_access
      && Models.access_precedence candidate.Models.entry_access
         > Models.access_precedence entry.Models.entry_access
      && file_system_paths_share_target candidate.Models.entry_path
           entry.Models.entry_path)
    p.Models.fs_entries

let has_write_narrowing_entries (p : policy) convention =
  p.Models.fs_kind = Models.Fs_kind_restricted
  && List.exists
       (fun (e : entry) ->
         if Models.access_can_write e.Models.entry_access then false
         else
           match e.Models.entry_path with
           | Models.Fs_path _ -> not (has_same_target_write_override p e)
           | Models.Fs_glob_pattern _ -> true
           | Models.Fs_special value -> (
               match value with
               | Models.Special_root ->
                   e.Models.entry_access = Models.Access_deny
               | Models.Special_slash_tmp
                 when convention = Enforcement.Windows ->
                   false
               | Models.Special_inherited_metadata _ -> true
               | Models.Special_minimal | Models.Special_unknown _ -> false
               | _ -> not (has_same_target_write_override p e)))
       p.Models.fs_entries

let has_full_disk_read_access_for_convention (p : policy) convention =
  match p.Models.fs_kind with
  | Models.Fs_kind_unrestricted | Models.Fs_kind_external_sandbox -> true
  | Models.Fs_kind_restricted ->
      has_root_access p Models.access_can_read
      && not (has_denied_read_restrictions_for_convention p convention)

let has_full_disk_read_access (p : policy) =
  has_full_disk_read_access_for_convention p (Some native_convention)

let has_full_disk_write_access_for_convention (p : policy) convention =
  match p.Models.fs_kind with
  | Models.Fs_kind_unrestricted | Models.Fs_kind_external_sandbox -> true
  | Models.Fs_kind_restricted -> (
      match convention with
      | None -> false
      | Some convention ->
          has_root_access p Models.access_can_write
          && not (has_write_narrowing_entries p convention))

let has_full_disk_write_access (p : policy) =
  has_full_disk_write_access_for_convention p (Some native_convention)

let has_full_disk_write_access_with_context (p : policy) ctx =
  has_full_disk_write_access_for_convention p
    (Enforcement.infer_path_convention ctx.Aux.ctx_cwd)

let include_platform_defaults (p : policy) =
  (not (has_full_disk_read_access p))
  && p.Models.fs_kind = Models.Fs_kind_restricted
  && List.exists
       (fun (e : entry) ->
         e.Models.entry_path = Models.Fs_special Models.Special_minimal
         && Models.access_can_read e.Models.entry_access)
       p.Models.fs_entries

(* ---- default read-only metadata subpaths (FS probes injected) ---- *)

type metadata_probe = {
  probe_is_dir : string -> bool;
  probe_is_file : string -> bool;
  probe_exists : string -> bool;
  probe_read_file : string -> (string, string) result;
}

let host_metadata_probe =
  { probe_is_dir = (fun p -> try Sys.is_directory p with _ -> false);
    probe_is_file =
      (fun p -> Sys.file_exists p && not (try Sys.is_directory p with _ -> false));
    probe_exists = Sys.file_exists;
    probe_read_file =
      (fun p ->
        try
          let ic = open_in_bin p in
          let buf = Buffer.create 256 in
          (try
             while true do
               Buffer.add_channel buf ic 4096
             done
           with End_of_file -> ());
          close_in ic;
          Ok (Buffer.contents buf)
        with Sys_error e -> Error e) }

let protected_metadata_git_path_name = ".git"
let protected_metadata_agents_path_name = ".agents"
let protected_metadata_codex_path_name = ".codex"
let protected_metadata_aws_path_name = ".aws"

let is_git_pointer_file probe path =
  probe.probe_is_file path
  && Aux.path_basename path = protected_metadata_git_path_name

(* read_gitdir_pointer: `gitdir: <path>` trimmed; every mismatch
   arm logs upstream and yields None (Ok(None)); a read error is
   the Err arm. *)
let read_gitdir_pointer probe dot_git =
  match probe.probe_read_file dot_git with
  | Error e -> Error e
  | Ok contents -> (
      let trimmed = String.trim contents in
      match String.index_opt trimmed ':' with
      | Some i when String.trim (String.sub trimmed 0 i) = "gitdir" ->
          let raw =
            String.trim
              (String.sub trimmed (i + 1) (String.length trimmed - i - 1))
          in
          if raw = "" then Ok None
          else (
            match Aux.path_parent dot_git with
            | None -> Ok None
            | Some base ->
                (* base.join(raw) then AbsolutePathBuf::
                   from_absolute_path: an absolute raw replaces
                   the base and "." / ".." segments absolutize
                   away. *)
                (* Path::join + from_absolute_path (fix round
                   15): absolute replaces base; ~ is literal
                   after the join, home expansion never fires. *)
                let joined =
                  if is_absolute raw then raw
                  else Aux.path_join base raw
                in
                Ok (Some (Aux.normalize_path joined)))
      | _ -> Ok None)

let resolve_gitdir_from_file probe dot_git =
  match read_gitdir_pointer probe dot_git with
  | Error _ | Ok None -> None
  | Ok (Some target) ->
      if is_absolute target && probe.probe_exists target then Some target
      else None

let default_read_only_subpaths_for_writable_root probe writable_root
    protect_missing_dot_codex =
  let subpaths = ref [] in
  let top_git = Aux.path_join writable_root protected_metadata_git_path_name in
  let git_is_file = probe.probe_is_file top_git in
  let git_is_dir = probe.probe_is_dir top_git in
  if git_is_dir || git_is_file then begin
    if git_is_file && is_git_pointer_file probe top_git then
      (match resolve_gitdir_from_file probe top_git with
       | Some gitdir -> subpaths := gitdir :: !subpaths
       | None -> ());
    subpaths := top_git :: !subpaths
  end;
  let top_agents =
    Aux.path_join writable_root protected_metadata_agents_path_name
  in
  if probe.probe_is_dir top_agents then subpaths := top_agents :: !subpaths;
  let top_codex =
    Aux.path_join writable_root protected_metadata_codex_path_name
  in
  if protect_missing_dot_codex || probe.probe_is_dir top_codex then
    subpaths := top_codex :: !subpaths;
  let top_aws = Aux.path_join writable_root protected_metadata_aws_path_name in
  if probe.probe_is_dir top_aws then subpaths := top_aws :: !subpaths;
  Enforcement.dedup_absolute_paths ~normalize_effective:false
    (List.rev !subpaths)

let append_default_read_only_entry_if_no_explicit_rule entries path =
  if
    List.exists
      (fun (e : entry) -> file_system_paths_share_target e.Models.entry_path path)
      entries
  then entries
  else entries @ [ Models.fs_entry_skip_missing path Models.Access_read ]

let append_default_read_only_path_if_no_explicit_rule entries path =
  append_default_read_only_entry_if_no_explicit_rule entries
    (Models.Fs_path path)

let append_default_read_only_project_root_subpath_if_no_explicit_rule entries
    subpath =
  append_default_read_only_entry_if_no_explicit_rule entries
    (Models.Fs_special
       (Models.Special_project_roots { subpath = Some subpath }))

(* workspace_write_template: unresolved symbolic template;
   admission binds native workspace metadata. *)
let workspace_write_template writable_roots exclude_tmpdir_env_var
    exclude_slash_tmp =
  let entries =
    [ Models.fs_entry (Models.Fs_special Models.Special_root) Models.Access_read;
      Models.fs_entry
        (Models.Fs_special
           (Models.Special_project_roots { subpath = None }))
        Models.Access_write ]
  in
  let entries =
    if exclude_slash_tmp then entries
    else
      entries
      @ [ Models.fs_entry
            (Models.Fs_special Models.Special_slash_tmp)
            Models.Access_write ]
  in
  let entries =
    if exclude_tmpdir_env_var then entries
    else
      entries
      @ [ Models.fs_entry
            (Models.Fs_special Models.Special_tmpdir)
            Models.Access_write ]
  in
  let entries =
    entries
    @ List.map
        (fun path -> Models.fs_entry (Models.Fs_path path) Models.Access_write)
        writable_roots
  in
  let entries =
    List.fold_left append_default_read_only_project_root_subpath_if_no_explicit_rule
      entries [ ".git"; ".agents"; ".codex"; ".aws" ]
  in
  policy_restricted entries

let workspace_write probe writable_roots exclude_tmpdir_env_var
    exclude_slash_tmp =
  let template =
    workspace_write_template writable_roots exclude_tmpdir_env_var
      exclude_slash_tmp
  in
  let entries =
    List.fold_left
      (fun entries root ->
        List.fold_left append_default_read_only_path_if_no_explicit_rule entries
          (default_read_only_subpaths_for_writable_root probe root false))
      template.Models.fs_entries writable_roots
  in
  { template with Models.fs_entries = entries }

let with_workspace_write_cwd probe (p : policy) cwd =
  let cwd = absolutize_cwd cwd in
  { p with
      Models.fs_entries =
        List.fold_left append_default_read_only_path_if_no_explicit_rule
          p.Models.fs_entries
          (default_read_only_subpaths_for_writable_root probe cwd true) }

(* ---- legacy SandboxPolicy conversions ---- *)

let sandbox_policy_has_full_network_access = function
  | Config.Danger_full_access -> true
  | Config.Read_only { network_access } -> network_access
  | Config.Workspace_write { network_access; _ } -> network_access
  | Config.External_sandbox { network_access } ->
      network_access = Config.Network_enabled

(* SandboxPolicy::get_writable_roots_with_cwd (protocol.rs):
   WorkspaceWrite only; explicit roots, then cwd, then /tmp on
   Unix unless excluded, then $TMPDIR unless excluded (upstream
   reads the env var on every platform despite the macOS comment).
   Each root's read-only subpaths are the existence-based default
   metadata subpaths, .codex protected even when missing only for
   the cwd root. *)
let sandbox_policy_get_writable_roots_with_cwd probe sandbox_policy cwd =
  match sandbox_policy with
  | Config.Danger_full_access | Config.External_sandbox _
  | Config.Read_only _ ->
      []
  | Config.Workspace_write
      { writable_roots; exclude_tmpdir_env_var; exclude_slash_tmp; _ } ->
      let roots = ref writable_roots in
      if is_absolute cwd then roots := !roots @ [ cwd ];
      if (not exclude_slash_tmp) && probe.probe_is_dir "/tmp" then
        roots := !roots @ [ "/tmp" ];
      if not exclude_tmpdir_env_var then (
        match Sys.getenv_opt "TMPDIR" with
        | Some tmpdir when tmpdir <> "" && is_absolute tmpdir ->
            roots := !roots @ [ tmpdir ]
        | _ -> ());
      List.map
        (fun root ->
          { Enforcement.wr_root = root;
            wr_read_only_subpaths =
              default_read_only_subpaths_for_writable_root probe root
                (is_absolute cwd && root = cwd);
            wr_protected_entries = [];
            wr_protected_metadata_names = [] })
        !roots

(* WritableRoot::is_path_writable (protocol.rs): under the
   root, outside every read-only subpath, not a protected
   entry, and the first relative component is not a
   protected metadata name. Rust Path comparison is
   component-wise, so "." / duplicate-separator / trailing
   -separator spellings must not slip past the protected
   clauses (round 54 sandbox scan, mirroring the
   Codex_config_types transcription). *)
let writable_root_is_path_writable (root : Enforcement.writable_root) path =
  let components p =
    ( String.length p > 0 && p.[0] = '/',
      List.filter
        (fun component -> component <> "" && component <> ".")
        (String.split_on_char '/' p) )
  in
  let under root path =
    let root_absolute, root_components = components root in
    let path_absolute, path_components = components path in
    let rec prefix = function
      | [], _ -> true
      | _ :: _, [] -> false
      | r :: rs, p :: ps -> r = p && prefix (rs, ps)
    in
    root_absolute = path_absolute && prefix (root_components, path_components)
  in
  under root.wr_root path
  && not
       (List.exists
          (fun sub -> under sub path)
          root.wr_read_only_subpaths)
  && not
       (List.exists
          (fun entry -> components entry = components path)
          root.wr_protected_entries)
  && not
       (let _, root_components = components root.wr_root in
        let _, path_components = components path in
        let rec drop n = function
          | [] -> []
          | _ :: rest as xs -> if n <= 0 then xs else drop (n - 1) rest
        in
        match drop (List.length root_components) path_components with
        | first :: _ -> List.mem first root.wr_protected_metadata_names
        | [] -> false)

let network_sandbox_policy_of_sandbox_policy sandbox_policy =
  if sandbox_policy_has_full_network_access sandbox_policy then
    Models.Network_enabled
  else Models.Network_restricted

let file_system_policy_of_sandbox_policy probe = function
  | Config.Danger_full_access -> policy_unrestricted
  | Config.External_sandbox _ -> policy_external_sandbox
  | Config.Read_only _ -> policy_read_only ()
  | Config.Workspace_write
      { writable_roots; exclude_tmpdir_env_var; exclude_slash_tmp; _ } ->
      workspace_write probe writable_roots exclude_tmpdir_env_var
        exclude_slash_tmp

let from_legacy_sandbox_policy_for_cwd probe sandbox_policy cwd =
  let p = file_system_policy_of_sandbox_policy probe sandbox_policy in
  match sandbox_policy with
  | Config.Workspace_write { writable_roots; _ } ->
      let p = with_workspace_write_cwd probe p cwd in
      { p with
        Models.fs_entries =
          List.fold_left
            (fun entries root ->
              List.fold_left append_default_read_only_path_if_no_explicit_rule
                entries
                (default_read_only_subpaths_for_writable_root probe root false))
            p.Models.fs_entries writable_roots }
  | _ -> p

let preserve_deny_entries_into (p : policy) (existing : policy) =
  let deny_entries =
    List.filter
      (fun (e : entry) -> e.Models.entry_access = Models.Access_deny)
      existing.Models.fs_entries
  in
  let p =
    if p.Models.fs_kind = Models.Fs_kind_unrestricted && deny_entries <> []
    then
      policy_restricted
        [ Models.fs_entry (Models.Fs_special Models.Special_root)
            Models.Access_write ]
    else p
  in
  if p.Models.fs_kind <> Models.Fs_kind_restricted then p
  else
    let glob_scan_max_depth =
      match p.Models.glob_scan_max_depth with
      | Some _ as v -> v
      | None -> existing.Models.glob_scan_max_depth
    in
    let entries =
      List.fold_left
        (fun entries deny_entry ->
          if List.mem deny_entry entries then entries
          else entries @ [ deny_entry ])
        p.Models.fs_entries deny_entries
    in
    { p with Models.glob_scan_max_depth = glob_scan_max_depth;
      fs_entries = entries }

let preserve_deny_read_restrictions_from (p : policy) (existing : policy) =
  preserve_deny_entries_into p existing

let from_legacy_sandbox_policy_preserving_deny_entries probe sandbox_policy
    cwd (existing : policy) =
  let rebuilt = from_legacy_sandbox_policy_for_cwd probe sandbox_policy cwd in
  if rebuilt.Models.fs_kind <> Models.Fs_kind_restricted then rebuilt
  else
    let rebuilt =
      { rebuilt with
        Models.glob_scan_max_depth = existing.Models.glob_scan_max_depth }
    in
    let entries =
      List.fold_left
        (fun entries (deny_entry : entry) ->
          if List.mem deny_entry entries then entries
          else entries @ [ deny_entry ])
        rebuilt.Models.fs_entries
        (List.filter
           (fun (e : entry) -> e.Models.entry_access = Models.Access_deny)
           existing.Models.fs_entries)
    in
    { rebuilt with Models.fs_entries = entries }

(* ---- ReadDenyMatcher (context / local constructors + checks) ---- *)

type read_deny_matcher = {
  rdm_native_cwd : string option;
  rdm_user_home_dir : string option;
  rdm_temporary_directories : string list;
  rdm_prepared : Aux.read_deny_matcher;
}

type invalid_deny_read_glob_behavior = Fail_closed | Return_error

let read_deny_matcher_from_context (p : policy) ctx =
  if
    not
      (List.exists
         (fun (e : entry) -> e.Models.entry_access = Models.Access_deny)
         p.Models.fs_entries)
  then None
  else
    match Aux.prepare_read_deny_matcher ctx p with
    | Error _ -> None
    | Ok prepared ->
        Some
          { rdm_native_cwd = None;
            rdm_user_home_dir = None;
            rdm_temporary_directories = [];
            rdm_prepared = prepared }

let read_deny_matcher_build (p : policy) cwd behavior =
  if not (has_denied_read_restrictions p) then Ok None
  else if not (is_absolute cwd) then
    Error ("invalid read-deny cwd: path is not absolute: " ^ cwd)
  else
    let ctx = ctx_of_cwd cwd in
    match Aux.prepare_read_deny_matcher ctx p with
    | Error e -> (
        match behavior with
        | Return_error -> Error e
        | Fail_closed ->
            Ok
              (Some
                 { rdm_native_cwd = Some cwd;
                   rdm_user_home_dir = ctx.Aux.ctx_user_home_dir;
                   rdm_temporary_directories =
                     Option.value ctx.Aux.ctx_temporary_directories ~default:[];
                   rdm_prepared =
                     { Aux.denied_roots = []; deny_globs = [];
                       invalid_pattern = true } }))
    | Ok prepared ->
        if prepared.Aux.invalid_pattern && behavior = Return_error then
          Error "invalid deny-read glob pattern"
        else
          Ok
            (Some
               { rdm_native_cwd = Some cwd;
                 rdm_user_home_dir = ctx.Aux.ctx_user_home_dir;
                 rdm_temporary_directories =
                   Option.value ctx.Aux.ctx_temporary_directories ~default:[];
                 rdm_prepared = prepared })

let try_new_for_local_paths (p : policy) cwd =
  read_deny_matcher_build p cwd Return_error

let is_read_denied_uri matcher _ctx path =
  Aux.read_deny_matcher_matches matcher.rdm_prepared
    (Aux.normalize_path path)

let is_local_path_read_denied matcher path =
  match matcher.rdm_native_cwd with
  | None -> true
  | Some cwd -> (
      match resolve_candidate_path path cwd with
      | None -> true
      | Some resolved ->
          let ctx =
            { Aux.ctx_cwd = cwd;
              ctx_workspace_roots = [ cwd ];
              ctx_user_home_dir = matcher.rdm_user_home_dir;
              ctx_temporary_directories =
                Some matcher.rdm_temporary_directories }
          in
          is_read_denied_uri matcher ctx resolved)

let is_local_path_read_denied_with_canonical_path matcher path canonical_path =
  is_local_path_read_denied matcher path
  || is_local_path_read_denied matcher canonical_path

let read_check denials grants_read denies_read path =
  grants_read path
  && not
       (match denials with
        | Some matcher -> denies_read matcher path
        | None -> false)

(* ---- local access queries / matchers ---- *)

let resolve_access_for_local_path_with_cwd (p : policy) path cwd =
  match resolve_candidate_path path cwd with
  | None -> Models.Access_deny
  | Some resolved -> Aux.resolve_access (ctx_of_cwd cwd) p resolved

let can_read_local_path_with_cwd (p : policy) path cwd =
  Models.access_can_read (resolve_access_for_local_path_with_cwd p path cwd)

let local_read_path_matcher (p : policy) cwd =
  match try_new_for_local_paths p cwd with
  | Error e -> Error e
  | Ok denials ->
      Ok
        (fun path ->
          read_check denials
            (fun path -> can_read_local_path_with_cwd p path cwd)
            is_local_path_read_denied path)

let read_path_matcher (p : policy) ctx path =
  read_check (read_deny_matcher_from_context p ctx)
    (fun path ->
      Models.access_can_read (Aux.resolve_access ctx p (Aux.normalize_path path)))
    (fun matcher path -> is_read_denied_uri matcher ctx path)
    path

(* Host fs_probe for the protected-targets fold (unit-test
   round 2 wiring: can_write_local_path_with_cwd with an
   inherited boundary must consult the enforcement plan
   with metadata-link protection applied, upstream
   permissions.rs; the bare Enforcement projection left a
   dropped project's link target writable). *)
let host_fs_probe : Protected.fs_probe =
  let kind_of_error = function
    | Unix.ENOENT -> "NotFound"
    | Unix.ENOTDIR -> "NotADirectory"
    | Unix.EACCES | Unix.EPERM -> "PermissionDenied"
    | Unix.ELOOP -> "FilesystemLoop"
    | Unix.ENAMETOOLONG -> "InvalidFilename"
    | _ -> "Other"
  in
  { Protected.symlink_metadata =
      (fun path ->
        match Unix.lstat path with
        | stats ->
            Ok
              ( stats.Unix.st_kind = Unix.S_LNK,
                stats.Unix.st_kind = Unix.S_DIR )
        | exception Unix.Unix_error (err, _, _) ->
            Error (kind_of_error err));
    Protected.read_link =
      (fun path ->
        match Unix.readlink path with
        | target -> Ok target
        | exception Unix.Unix_error (err, _, _) ->
            Error (kind_of_error err));
    Protected.canonicalize =
      (fun path ->
        match Enforcement.canonicalize_following_symlinks path with
        | Ok canonical ->
            if Sys.file_exists path || (try ignore (Unix.lstat path); true with _ -> false)
            then Ok canonical
            else Error "NotFound"
        | Error _ -> Error "NotFound");
    Protected.is_git_pointer_file =
      is_git_pointer_file host_metadata_probe;
    Protected.read_gitdir_pointer =
      (fun path ->
        match read_gitdir_pointer host_metadata_probe path with
        | Ok target -> Ok target
        | Error _ -> Error "Other");
    Protected.normalize_system_aliases =
      (fun path ->
        match Enforcement.normalize_system_aliases path with
        | Ok normalized -> Ok normalized
        | Error _ -> Error "Other") }

let host_is_linux =
  match host_metadata_probe.probe_read_file "/proc/sys/kernel/ostype" with
  | Ok contents -> String.trim contents = "Linux"
  | Error _ -> false

let can_write_local_path_with_cwd (p : policy) path cwd =
  let inherited =
    List.filter_map inherited_metadata_source p.Models.fs_entries
  in
  if inherited <> [] then
    match
      Enforcement.resolve_for_enforcement (ctx_of_cwd cwd) p
        Enforcement.Projection_native
    with
    | Error _ -> false
    | Ok resolved ->
        let ctx = ctx_of_cwd cwd in
        let metadata_roots =
          Aux.resolved_entries ctx p
          |> List.filter (fun (_, access) -> Models.access_can_write access)
          |> List.map fst
        in
        let is_source root = List.mem root metadata_roots in
        (match
           Protected.protect_metadata_symlink_targets host_fs_probe
             ~is_macos:(not host_is_linux) ~is_linux:host_is_linux
             resolved.Enforcement.rfp_writable_roots
             Protected.Other_projection is_source inherited
         with
         | Error _ -> false
         | Ok roots ->
             List.exists
               (fun root -> writable_root_is_path_writable root path)
               roots)
        && Aux.can_write_path ctx p
             (Option.value (resolve_candidate_path path cwd) ~default:path)
  else
    match resolve_candidate_path path cwd with
    | None -> false
    | Some resolved -> Aux.can_write_path (ctx_of_cwd cwd) p resolved

let with_additional_readable_roots (p : policy) cwd roots =
  if has_full_disk_read_access p then p
  else
    { p with
      Models.fs_entries =
        List.fold_left
          (fun entries path ->
            if can_read_local_path_with_cwd { p with Models.fs_entries = entries } path cwd
            then entries
            else entries @ [ Models.fs_entry (Models.Fs_path path) Models.Access_read ])
          p.Models.fs_entries roots }

let with_additional_writable_roots (p : policy) cwd roots =
  { p with
    Models.fs_entries =
      List.fold_left
        (fun entries path ->
          if can_write_local_path_with_cwd { p with Models.fs_entries = entries } path cwd
          then entries
          else entries @ [ Models.fs_entry (Models.Fs_path path) Models.Access_write ])
        p.Models.fs_entries roots }

(* ---- resolved entries (context form) / roots ---- *)

let file_system_root ctx =
  if is_absolute ctx.Aux.ctx_cwd then Some "/" else None

let resolved_entries_context (p : policy) ctx =
  let convention = Enforcement.infer_path_convention ctx.Aux.ctx_cwd in
  List.concat_map
    (fun (e : entry) ->
      let paths =
        match e.Models.entry_path with
        | Models.Fs_path path -> [ Aux.entry_path_native_string path ]
        | Models.Fs_glob_pattern _ -> []
        | Models.Fs_special value -> (
            match value with
            | Models.Special_root -> (
                match file_system_root ctx with
                | Some root -> [ root ]
                | None -> [])
            | Models.Special_project_roots { subpath } ->
                List.filter_map
                  (fun root ->
                    match subpath with
                    | None -> Some root
                    | Some sub ->
                        if is_absolute sub then None
                        else Some (Aux.path_join root sub))
                  ctx.Aux.ctx_workspace_roots
            | Models.Special_tmpdir ->
                Option.value ctx.Aux.ctx_temporary_directories ~default:[]
            | Models.Special_slash_tmp
              when convention = Some Enforcement.Posix ->
                [ "/tmp" ]
            | Models.Special_slash_tmp | Models.Special_minimal
            | Models.Special_inherited_metadata _ | Models.Special_unknown _ ->
                [])
      in
      paths
      |> List.filter (fun path ->
             Enforcement.infer_path_convention path = convention)
      |> List.map (fun path -> (path, e.Models.entry_access)))
    p.Models.fs_entries

type resolved_entry = {
  re_path : string;
  re_access : access;
  re_ambient_temp_root : bool;
  re_optional_read : bool;
}

let resolved_entries_with_bound_tmpdir (p : policy) cwd implicit_tmpdir_root =
  let ctx = ctx_of_cwd cwd in
  List.filter_map
    (fun (e : entry) ->
      match resolve_entry_path ctx e.Models.entry_path with
      | None -> None
      | Some path ->
          let bound_tmpdir =
            (match e.Models.entry_path with
             | Models.Fs_path _ -> true
             | _ -> false)
            && implicit_tmpdir_root = Some path
          in
          Some
            { re_path = path;
              re_access = e.Models.entry_access;
              re_optional_read =
                e.Models.entry_access = Models.Access_read
                && skips_missing_path e;
              re_ambient_temp_root =
                bound_tmpdir
                || (match e.Models.entry_path with
                    | Models.Fs_special
                        (Models.Special_tmpdir | Models.Special_slash_tmp) ->
                        true
                    | _ -> false) })
    p.Models.fs_entries

let resolved_entries_with_cwd (p : policy) cwd =
  resolved_entries_with_bound_tmpdir p cwd None

let matches_write_access (p : policy) cwd (e : resolved_entry) =
  Models.access_can_write e.re_access
  = can_write_local_path_with_cwd p e.re_path cwd

let readable_roots_of (p : policy) cwd entries =
  Enforcement.dedup_absolute_paths ~normalize_effective:true
    (entries
     |> List.filter (fun (e : resolved_entry) ->
            (not e.re_optional_read)
            || not
                 (match Aux.path_parent e.re_path with
                  | Some parent ->
                      Models.access_can_read
                        (Aux.resolve_access (ctx_of_cwd cwd) p parent)
                  | None -> false))
     |> List.filter (fun e -> Models.access_can_read e.re_access)
     |> List.filter (fun e ->
            Models.access_can_read
              (Aux.resolve_access (ctx_of_cwd cwd) p e.re_path))
     |> List.map (fun e -> e.re_path))

let get_configured_readable_roots_with_cwd (p : policy) cwd =
  if not (is_absolute cwd) then []
  else readable_roots_of p cwd (resolved_entries_with_cwd p cwd)

let get_readable_roots_with_cwd (p : policy) cwd =
  if has_full_disk_read_access p then []
  else get_configured_readable_roots_with_cwd p cwd

let get_writable_roots_with_cwd (p : policy) cwd =
  if has_full_disk_write_access p then []
  else
    match
      Enforcement.resolve_for_enforcement (ctx_of_cwd cwd) p
        Enforcement.Projection_native
    with
    | Ok resolved -> resolved.Enforcement.rfp_writable_roots
    | Error _ -> []

let get_writable_roots_with_cwd_preserving_mutable_paths (p : policy) cwd =
  if has_full_disk_write_access p then []
  else
    match
      Enforcement.resolve_for_enforcement (ctx_of_cwd cwd) p
        Enforcement.Projection_preserve_mutable_roots
    with
    | Ok resolved -> resolved.Enforcement.rfp_writable_roots
    | Error _ -> []

let has_legacy_full_disk_write_access (p : policy) =
  has_full_disk_write_access p
  && List.for_all
       (fun e -> match legacy_writable_path e with Ok _ -> true | Error _ -> false)
       p.Models.fs_entries

let has_legacy_write_intent (p : policy) cwd =
  List.exists
    (fun (e : entry) ->
      Models.access_can_write e.Models.entry_access
      && (match e.Models.entry_path with
          | Models.Fs_path _ -> true
          | Models.Fs_glob_pattern _ -> false
          | Models.Fs_special value -> (
              match value with
              | Models.Special_root | Models.Special_tmpdir
              | Models.Special_project_roots { subpath = None } ->
                  true
              | Models.Special_project_roots { subpath = Some _ } ->
                  is_absolute cwd
              | Models.Special_slash_tmp -> true (* cfg!(unix) *)
              | Models.Special_minimal
              | Models.Special_inherited_metadata _
              | Models.Special_unknown _ ->
                  false)))
    p.Models.fs_entries

let has_configured_writable_roots (p : policy) ctx =
  (not (has_full_disk_write_access_with_context p ctx))
  && List.exists
       (fun (path, access) ->
         Models.access_can_write access
         && Aux.can_write_path ctx p path)
       (resolved_entries_context p ctx)

let has_configured_writable_roots_with_cwd (p : policy) cwd =
  if is_absolute cwd then has_configured_writable_roots p (ctx_of_cwd cwd)
  else false

let configured_writable_roots_with_cwd (p : policy) cwd =
  if has_full_disk_write_access p || not (is_absolute cwd) then []
  else
    Enforcement.dedup_absolute_paths ~normalize_effective:true
      (resolved_entries_with_cwd p cwd
       |> List.filter (fun e ->
              Models.access_can_write e.re_access
              && matches_write_access p cwd e)
       |> List.map (fun e -> e.re_path))

let unreadable_roots_of cwd entries projection =
  let root = if is_absolute cwd then Some "/" else None in
  let denied =
    entries
    |> List.filter (fun (e : resolved_entry) -> e.re_access = Models.Access_deny)
    |> List.filter (fun e -> root <> Some e.re_path)
    |> List.map (fun e -> e.re_path)
  in
  if projection <> Enforcement.Projection_linux_mounts then
    Enforcement.dedup_absolute_paths ~normalize_effective:true denied
  else
    let roots =
      Enforcement.dedup_absolute_paths ~normalize_effective:true denied
    in
    List.fold_left
      (fun roots path ->
        if Aux.path_parent path <> None && not (List.mem path roots) then
          roots @ [ path ]
        else roots)
      roots denied

let get_unreadable_roots_with_cwd_impl (p : policy) cwd projection =
  if p.Models.fs_kind <> Models.Fs_kind_restricted then []
  else
    (* A deny shadowed by a readable grant at the same path is
       dropped upstream via the matcher; the resolved-access
       check is the same decision on this engine. *)
    let entries =
      resolved_entries_with_cwd p cwd
      |> List.filter (fun e ->
             e.re_access <> Models.Access_deny
             || not
                  (Models.access_can_read
                     (Aux.resolve_access (ctx_of_cwd cwd) p e.re_path)))
    in
    unreadable_roots_of cwd entries projection

let get_unreadable_roots_with_cwd (p : policy) cwd =
  get_unreadable_roots_with_cwd_impl p cwd Enforcement.Projection_native

let get_unreadable_roots_with_cwd_preserving_symlinks (p : policy) cwd =
  get_unreadable_roots_with_cwd_impl p cwd Enforcement.Projection_linux_mounts

let get_unreadable_globs_with_cwd (p : policy) cwd =
  if p.Models.fs_kind <> Models.Fs_kind_restricted then []
  else
    p.Models.fs_entries
    |> List.filter (fun (e : entry) -> e.Models.entry_access = Models.Access_deny)
    |> List.filter_map (fun (e : entry) ->
           match e.Models.entry_path with
           | Models.Fs_glob_pattern pattern ->
               Some
                 (if is_absolute pattern then pattern
                  else Aux.path_join cwd pattern)
           | Models.Fs_path _ | Models.Fs_special _ -> None)
    |> List.sort_uniq String.compare

let with_expanded_deny_globs (p : policy) paths =
  { p with
    Models.fs_entries =
      List.filter
        (fun (e : entry) ->
          match e.Models.entry_path with
          | Models.Fs_glob_pattern _ -> false
          | _ -> true)
        p.Models.fs_entries
      @ List.map
          (fun path ->
            Models.fs_entry (Models.Fs_path path) Models.Access_deny)
          paths }

(* ---- to_legacy_sandbox_policy, three projections ---- *)

type legacy_sandbox_policy_projection =
  | Legacy_cwd of string
  | Legacy_remote_response of string
  | Legacy_template

let to_legacy_sandbox_policy_with_projection (p : policy) network_policy
    projection : (Config.sandbox_policy, string) result =
  let network_enabled = Models.network_is_enabled network_policy in
  match p.Models.fs_kind with
  | Models.Fs_kind_external_sandbox ->
      Ok
        (Config.External_sandbox
           { network_access =
               (if network_enabled then Config.Network_enabled
                else Config.Network_restricted) })
  | Models.Fs_kind_unrestricted ->
      Ok
        (if network_enabled then Config.Danger_full_access
         else
           Config.External_sandbox
             { network_access = Config.Network_restricted })
  | Models.Fs_kind_restricted -> (
      let cwd =
        match projection with
        | Legacy_cwd cwd | Legacy_remote_response cwd -> Some cwd
        | Legacy_template -> None
      in
      let ctx =
        match cwd with Some cwd -> ctx_of_cwd cwd | None -> ctx_of_cwd "/"
      in
      let workspace_root_writable = ref false in
      let writable_roots = ref [] in
      let tmpdir_writable = ref false in
      let slash_tmp_writable = ref false in
      let error = ref None in
      List.iter
        (fun (e : entry) ->
          if !error = None then
            match e.Models.entry_path with
            | Models.Fs_glob_pattern _ -> ()
            | Models.Fs_path _ -> (
                match legacy_writable_path e with
                | Error msg -> error := Some msg
                | Ok None -> ()
                | Ok (Some path) ->
                    if cwd = Some path then workspace_root_writable := true
                    else writable_roots := path :: !writable_roots)
            | Models.Fs_special value -> (
                match value with
                | Models.Special_root | Models.Special_minimal -> ()
                | Models.Special_project_roots { subpath } ->
                    if subpath = None && Models.access_can_write e.Models.entry_access
                    then workspace_root_writable := true
                    else if Models.access_can_write e.Models.entry_access then
                      (match resolve_entry_path ctx e.Models.entry_path with
                       | Some path -> writable_roots := path :: !writable_roots
                       | None -> ())
                | Models.Special_tmpdir ->
                    if Models.access_can_write e.Models.entry_access then
                      tmpdir_writable := true
                | Models.Special_slash_tmp ->
                    if Models.access_can_write e.Models.entry_access then
                      slash_tmp_writable := true
                | Models.Special_inherited_metadata _ ->
                    error :=
                      Some
                        "legacy policy cannot represent an inherited \
                         metadata boundary"
                | Models.Special_unknown _ -> ()))
        p.Models.fs_entries;
      match !error with
      | Some msg -> Error msg
      | None ->
          let writable_roots = List.rev !writable_roots in
          if has_full_disk_write_access p then
            Ok
              (if network_enabled then Config.Danger_full_access
               else
                 Config.External_sandbox
                   { network_access = Config.Network_restricted })
          else if
            !workspace_root_writable
            || (match projection with
                | Legacy_remote_response _ -> writable_roots <> []
                | _ -> false)
          then
            Ok
              (Config.Workspace_write
                 { writable_roots =
                     (match projection with
                      | Legacy_cwd _ | Legacy_remote_response _ ->
                          Enforcement.dedup_absolute_paths
                            ~normalize_effective:false writable_roots
                      | Legacy_template -> writable_roots);
                   network_access = network_enabled;
                   exclude_tmpdir_env_var = not !tmpdir_writable;
                   exclude_slash_tmp = not !slash_tmp_writable })
          else if
            match cwd with
            | Some cwd -> has_legacy_write_intent p cwd
            | None -> false
          then
            Error
              "permissions profile requests filesystem writes outside \
               the workspace root, which is not supported until the \
               runtime enforces FileSystemSandboxPolicy directly"
          else Ok (Config.Read_only { network_access = network_enabled }))

let to_legacy_sandbox_policy (p : policy) network_policy cwd =
  to_legacy_sandbox_policy_with_projection p network_policy (Legacy_cwd cwd)

(* semantic signature / equivalence / direct-enforcement need *)
let semantic_signature (p : policy) cwd =
  match
    Enforcement.resolve_for_enforcement (ctx_of_cwd cwd) p
      Enforcement.Projection_native
  with
  | Error e -> Error e
  | Ok resolved ->
      Ok
        { resolved with
          Enforcement.rfp_readable_roots =
            Enforcement.sorted_absolute_paths
              resolved.Enforcement.rfp_readable_roots;
          rfp_writable_roots =
            Enforcement.sorted_writable_roots
              resolved.Enforcement.rfp_writable_roots;
          rfp_unreadable_roots =
            Enforcement.sorted_absolute_paths
              resolved.Enforcement.rfp_unreadable_roots;
          rfp_glob_scan_max_depth = None }

let is_semantically_equivalent_to (p : policy) (other : policy) cwd =
  match semantic_signature p cwd, semantic_signature other cwd with
  | Ok a, Ok b -> a = b
  | _ -> false

let legacy_runtime_file_system_policy_for_cwd probe sandbox_policy cwd =
  match sandbox_policy with
  | Config.Workspace_write
      { writable_roots; exclude_tmpdir_env_var; exclude_slash_tmp; _ } ->
      let entries =
        [ Models.fs_entry (Models.Fs_special Models.Special_root)
            Models.Access_read;
          Models.fs_entry
            (Models.Fs_special
               (Models.Special_project_roots { subpath = None }))
            Models.Access_write ]
      in
      let entries =
        if exclude_slash_tmp then entries
        else
          entries
          @ [ Models.fs_entry (Models.Fs_special Models.Special_slash_tmp)
                Models.Access_write ]
      in
      let entries =
        if exclude_tmpdir_env_var then entries
        else
          entries
          @ [ Models.fs_entry (Models.Fs_special Models.Special_tmpdir)
                Models.Access_write ]
      in
      let entries =
        entries
        @ List.map
            (fun path ->
              Models.fs_entry (Models.Fs_path path) Models.Access_write)
            writable_roots
      in
      let entries =
        if is_absolute cwd then
          List.fold_left append_default_read_only_path_if_no_explicit_rule
            entries
            (default_read_only_subpaths_for_writable_root probe cwd true)
        else entries
      in
      let entries =
        List.fold_left
          (fun entries root ->
            List.fold_left append_default_read_only_path_if_no_explicit_rule
              entries
              (default_read_only_subpaths_for_writable_root probe root false))
          entries writable_roots
      in
      policy_restricted entries
  | _ -> file_system_policy_of_sandbox_policy probe sandbox_policy

(* SandboxPolicy::get_writable_roots_with_cwd: legacy roots
   carry no protected metadata names or entries. *)
let sandbox_policy_writable_roots_with_cwd probe sandbox_policy cwd =
  sandbox_policy_get_writable_roots_with_cwd probe sandbox_policy cwd

let protected_metadata_names_need_direct_runtime_enforcement probe
    (p : policy) legacy_policy cwd =
  let legacy_roots =
    sandbox_policy_writable_roots_with_cwd probe legacy_policy cwd
  in
  List.exists
    (fun (root : Enforcement.writable_root) ->
      match
        List.find_opt
          (fun (candidate : Enforcement.writable_root) ->
            candidate.Enforcement.wr_root = root.Enforcement.wr_root)
          legacy_roots
      with
      | None -> root.Enforcement.wr_protected_metadata_names <> []
      | Some legacy_root ->
          List.exists
            (fun name ->
              let metadata_path = Aux.path_join root.Enforcement.wr_root name in
              not
                (List.mem metadata_path
                   legacy_root.Enforcement.wr_read_only_subpaths))
            root.Enforcement.wr_protected_metadata_names)
    (get_writable_roots_with_cwd p cwd)

let needs_direct_runtime_enforcement probe (p : policy) network_policy cwd =
  if p.Models.fs_kind <> Models.Fs_kind_restricted then false
  else
    match to_legacy_sandbox_policy p network_policy cwd with
    | Error _ -> true
    | Ok legacy_policy ->
        protected_metadata_names_need_direct_runtime_enforcement probe p
          legacy_policy cwd
        || not
             (is_semantically_equivalent_to p
                (legacy_runtime_file_system_policy_for_cwd probe legacy_policy
                   cwd)
                cwd)

(* ---- PermissionProfile derivations (models.rs) ---- *)

type permission_profile = Models.permission_profile

let active_permission_profile_new id : Models.active_permission_profile =
  { Models.id = id; extends = None }

let active_permission_profile_read_only () =
  active_permission_profile_new Models.built_in_permission_profile_read_only

let permission_profile_default : permission_profile =
  Models.Permission_managed
    { file_system =
        Models.Managed_restricted { entries = []; glob_scan_max_depth = None };
      network = Models.Network_restricted }

let permission_profile_read_only () =
  Models.Permission_managed
    { file_system =
        Models.managed_fs_from_sandbox_policy (policy_read_only ());
      network = Models.Network_restricted }

let profile_file_system_policy (profile : permission_profile) : policy =
  match profile with
  | Models.Permission_managed { file_system; _ } ->
      Models.managed_fs_to_sandbox_policy file_system
  | Models.Permission_disabled -> policy_unrestricted
  | Models.Permission_external _ -> policy_external_sandbox

let profile_network_policy (profile : permission_profile) =
  match profile with
  | Models.Permission_managed { network; _ } -> network
  | Models.Permission_external { network } -> network
  | Models.Permission_disabled -> Models.Network_enabled

let profile_enforcement (profile : permission_profile) =
  match profile with
  | Models.Permission_managed _ -> Models.Enforce_managed
  | Models.Permission_disabled -> Models.Enforce_disabled
  | Models.Permission_external _ -> Models.Enforce_external

let from_runtime_permissions_with_enforcement enforcement (fs : policy)
    network : permission_profile =
  match fs.Models.fs_kind with
  | Models.Fs_kind_external_sandbox -> Models.Permission_external { network }
  | Models.Fs_kind_unrestricted when enforcement = Models.Enforce_disabled ->
      Models.Permission_disabled
  | Models.Fs_kind_restricted | Models.Fs_kind_unrestricted ->
      Models.Permission_managed
        { file_system = Models.managed_fs_from_sandbox_policy fs; network }

let from_runtime_permissions (fs : policy) network =
  let enforcement =
    match fs.Models.fs_kind with
    | Models.Fs_kind_restricted | Models.Fs_kind_unrestricted ->
        Models.Enforce_managed
    | Models.Fs_kind_external_sandbox -> Models.Enforce_external
  in
  from_runtime_permissions_with_enforcement enforcement fs network

let intersect_with_read_only (profile : permission_profile) =
  let fs = profile_file_system_policy profile in
  match fs.Models.fs_kind with
  | Models.Fs_kind_external_sandbox -> None
  | Models.Fs_kind_unrestricted ->
      Some (from_runtime_permissions (policy_read_only ()) Models.Network_restricted)
  | Models.Fs_kind_restricted ->
      let entries =
        List.map
          (fun (e : entry) ->
            { e with
              Models.entry_access =
                (match e.Models.entry_access with
                 | Models.Access_read | Models.Access_write ->
                     Models.Access_read
                 | Models.Access_deny -> Models.Access_deny) })
          fs.Models.fs_entries
      in
      Some
        (from_runtime_permissions
           { fs with Models.fs_entries = entries }
           Models.Network_restricted)

let sandbox_enforcement_from_legacy_sandbox_policy = function
  | Config.Danger_full_access -> Models.Enforce_disabled
  | Config.External_sandbox _ -> Models.Enforce_external
  | Config.Read_only _ | Config.Workspace_write _ -> Models.Enforce_managed

let profile_from_legacy_sandbox_policy_template probe sandbox_policy =
  match sandbox_policy with
  | Config.Workspace_write
      { writable_roots; exclude_tmpdir_env_var; exclude_slash_tmp; _ } ->
      from_runtime_permissions
        (workspace_write_template writable_roots exclude_tmpdir_env_var
           exclude_slash_tmp)
        (network_sandbox_policy_of_sandbox_policy sandbox_policy)
  | _ ->
      from_runtime_permissions_with_enforcement
        (sandbox_enforcement_from_legacy_sandbox_policy sandbox_policy)
        (file_system_policy_of_sandbox_policy probe sandbox_policy)
        (network_sandbox_policy_of_sandbox_policy sandbox_policy)

let profile_from_legacy_sandbox_policy_for_cwd probe sandbox_policy cwd =
  from_runtime_permissions_with_enforcement
    (sandbox_enforcement_from_legacy_sandbox_policy sandbox_policy)
    (from_legacy_sandbox_policy_for_cwd probe sandbox_policy cwd)
    (network_sandbox_policy_of_sandbox_policy sandbox_policy)

let profile_workspace_write probe writable_roots network
    exclude_tmpdir_env_var exclude_slash_tmp =
  Models.Permission_managed
    { file_system =
        Models.managed_fs_from_sandbox_policy
          (workspace_write probe writable_roots exclude_tmpdir_env_var
             exclude_slash_tmp);
      network }

let profile_has_inherited_metadata (profile : permission_profile) =
  match profile with
  | Models.Permission_managed
      { file_system = Models.Managed_restricted { entries; _ }; _ } ->
      List.exists (fun e -> inherited_metadata_source e <> None) entries
  | _ -> false

let profile_has_workspace_root_rules (profile : permission_profile) =
  match profile with
  | Models.Permission_managed
      { file_system = Models.Managed_restricted { entries; _ }; _ } ->
      has_workspace_root_rules entries
  | _ -> false

let legacy_sandbox_policy_label (profile : permission_profile) cwd =
  match profile with
  | Models.Permission_disabled -> "danger-full-access"
  | Models.Permission_external _ -> "external-sandbox"
  | Models.Permission_managed { network; _ } ->
      let fs = profile_file_system_policy profile in
      if has_legacy_full_disk_write_access fs then
        if Models.network_is_enabled network then "danger-full-access"
        else "external-sandbox"
      else if has_legacy_write_intent fs cwd then "workspace-write"
      else "read-only"

let profile_to_legacy_sandbox_policy (profile : permission_profile) cwd =
  match profile with
  | Models.Permission_managed { file_system; network } ->
      to_legacy_sandbox_policy
        (Models.managed_fs_to_sandbox_policy file_system)
        network cwd
  | Models.Permission_disabled -> Ok Config.Danger_full_access
  | Models.Permission_external { network } ->
      Ok
        (Config.External_sandbox
           { network_access =
               (if Models.network_is_enabled network then
                  Config.Network_enabled
                else Config.Network_restricted) })

let profile_to_legacy_sandbox_policy_template probe
    (profile : permission_profile) =
  match
    to_legacy_sandbox_policy_with_projection
      (profile_file_system_policy profile)
      (profile_network_policy profile)
      Legacy_template
  with
  | Error e -> Error e
  | Ok legacy ->
      if profile_from_legacy_sandbox_policy_template probe legacy <> profile
      then
        Error
          "permission profile cannot be represented by a legacy sandbox \
           template"
      else Ok legacy

let to_runtime_permissions (profile : permission_profile) =
  (profile_file_system_policy profile, profile_network_policy profile)

(* FileSystemPermissions::from_read_write_path_uris: same entry
   order as the roots form (reads then writes), no glob depth. *)
let from_read_write_path_uris read write =
  Models.fsp_from_read_write_roots read write

(* ---- compatibility projections (permissions.rs tail) ---- *)

let compatibility_sandbox_policy_for_permission_profile probe
    (profile : permission_profile) cwd =
  match profile_to_legacy_sandbox_policy profile cwd with
  | Ok legacy -> legacy
  | Error _ ->
      let fs, network_policy = to_runtime_permissions profile in
      let temp_access value =
        let path =
          match value with
          | Models.Special_tmpdir -> (
              (* resolve_file_system_special_path: TMPDIR via
                 from_absolute_path (normalized); relative or
                 empty is unresolved. *)
              match Sys.getenv_opt "TMPDIR" with
              | Some dir when dir <> "" && is_absolute dir ->
                  Some (Aux.normalize_path dir)
              | _ -> None)
          | Models.Special_slash_tmp ->
              (* unix only, and only when /tmp is a directory *)
              if
                match Unix.stat "/tmp" with
                | stats -> stats.Unix.st_kind = Unix.S_DIR
                | exception Unix.Unix_error _ -> false
              then Some "/tmp"
              else None
          | _ -> None
        in
        let granted =
          List.mem
            (Models.fs_entry (Models.Fs_special value) Models.Access_write)
            fs.Models.fs_entries
        in
        let writable =
          match path with
          | Some path -> Some (can_write_local_path_with_cwd fs path cwd)
          | None when granted -> None
          | None -> Some false
        in
        (writable, granted)
      in
      let tmpdir_writable, tmpdir_granted = temp_access Models.Special_tmpdir in
      let slash_tmp_writable, slash_tmp_granted =
        temp_access Models.Special_slash_tmp
      in
      let preserve_temp_grants =
        (tmpdir_writable = None || slash_tmp_writable = None)
        && begin
             let roots =
               List.filter_map
                 (fun (e : entry) ->
                   match e.Models.entry_path with
                   | Models.Fs_path path
                     when Models.access_can_write e.Models.entry_access ->
                       Some path
                   | _ -> None)
                 fs.Models.fs_entries
             in
             let defaults =
               workspace_write probe [] (not tmpdir_granted)
                 (not slash_tmp_granted)
             in
             (* materialize_project_roots_with_path_uris over the
                explicit roots, then set equality of entries *)
             let materialized =
               List.concat_map
                 (fun (e : entry) ->
                   match e.Models.entry_path with
                   | Models.Fs_special
                       (Models.Special_project_roots { subpath }) ->
                       List.map
                         (fun root ->
                           { e with
                             Models.entry_path =
                               Models.Fs_path
                                 (match subpath with
                                  | None -> root
                                  | Some sub -> Aux.path_join root sub) })
                         roots
                   | _ -> [ e ])
                 defaults.Models.fs_entries
             in
             fs.Models.fs_kind = defaults.Models.fs_kind
             && fs.Models.glob_scan_max_depth
                = defaults.Models.glob_scan_max_depth
             (* HashSet equality upstream: duplicates collapse *)
             && List.sort_uniq compare fs.Models.fs_entries
                = List.sort_uniq compare materialized
           end
      in
      let fs =
        { fs with
          Models.fs_entries =
            List.filter
              (fun (e : entry) ->
                (not (Models.access_can_write e.Models.entry_access))
                || not
                     (match e.Models.entry_path with
                      | Models.Fs_special
                          (Models.Special_tmpdir | Models.Special_slash_tmp) ->
                          true
                      | _ -> false))
              fs.Models.fs_entries }
      in
      (* cwd_abs = from_absolute_path(cwd).ok(): normalized
         spelling, None for a relative cwd (no root filtered) *)
      let cwd_abs =
        if is_absolute cwd then Some (Aux.normalize_path cwd) else None
      in
      let writable_roots =
        get_writable_roots_with_cwd fs cwd
        |> List.map (fun (r : Enforcement.writable_root) ->
               r.Enforcement.wr_root)
        |> List.filter (fun root -> cwd_abs <> Some root)
      in
      Config.Workspace_write
        { writable_roots;
          network_access = Models.network_is_enabled network_policy;
          exclude_tmpdir_env_var =
            not (Option.value tmpdir_writable ~default:preserve_temp_grants);
          exclude_slash_tmp =
            not
              (Option.value slash_tmp_writable ~default:preserve_temp_grants) }

let remote_compatibility_sandbox_policy probe (profile : permission_profile)
    cwd =
  let fs, network = to_runtime_permissions profile in
  match
    to_legacy_sandbox_policy_with_projection fs network
      (Legacy_remote_response cwd)
  with
  | Ok legacy -> legacy
  | Error _ ->
      compatibility_sandbox_policy_for_permission_profile probe profile cwd

let compatibility_writable_roots_for_permission_profile probe
    (profile : permission_profile) cwd =
  sandbox_policy_writable_roots_with_cwd probe
    (compatibility_sandbox_policy_for_permission_profile probe profile cwd)
    cwd

(* ---- PermissionProfileSnapshot (permission_profile_snapshot.rs) ---- *)

type profile_workspace_root = string

let profile_workspace_root_as_uri root = root

(* From<AbsolutePathBuf> stores PathUri::from_abs_path and
   From<PathUri> stores the already-parsed URI, so the stored
   spelling is the canonical URI string (host lowercased,
   percent/dot spellings normalized) while path case is
   preserved exactly for snapshot equality. *)
let profile_workspace_root_of_abs_path path =
  Codex_path_uri.path_uri_to_string (Codex_path_uri.from_abs_path path)

let profile_workspace_root_of_uri uri =
  match Codex_path_uri.path_uri_parse uri with
  | Ok parsed -> Codex_path_uri.path_uri_to_string parsed
  | Error _ -> uri

(* Snapshot equality compares the stored URI spelling without
   folding Windows case. *)
let profile_workspace_root_equal a b = a = b

type permission_profile_snapshot = {
  snap_permission_profile : permission_profile;
  snap_active_permission_profile : Models.active_permission_profile option;
  snap_profile_workspace_roots : profile_workspace_root list;
}

let snapshot_legacy permission_profile =
  { snap_permission_profile = permission_profile;
    snap_active_permission_profile = None;
    snap_profile_workspace_roots = [] }

let snapshot_active_with_profile_workspace_roots permission_profile
    active_permission_profile profile_workspace_roots =
  { snap_permission_profile = permission_profile;
    snap_active_permission_profile = Some active_permission_profile;
    snap_profile_workspace_roots = profile_workspace_roots }

let snapshot_active permission_profile active_permission_profile =
  snapshot_active_with_profile_workspace_roots permission_profile
    active_permission_profile []

let snapshot_from_session_snapshot permission_profile active_permission_profile =
  match active_permission_profile with
  | Some active -> snapshot_active permission_profile active
  | None -> snapshot_legacy permission_profile

let snapshot_permission_profile snapshot = snapshot.snap_permission_profile

let snapshot_active_permission_profile snapshot =
  snapshot.snap_active_permission_profile

let snapshot_profile_workspace_roots snapshot =
  snapshot.snap_profile_workspace_roots
