(* Completeness deepening round 5 (sandbox): executor-context
   permission-profile target bodies (2026-12-24).

   Companion to Codex_permission_profile_resolution_semantics:
   protocol/src/permissions/target.rs (try_new_with_context,
   for_approved_command, with_materialized_project_roots_for_path_uris,
   workspace_write_with_path_uris, get_unreadable_roots_with_context,
   get_unreadable_globs_with_context, validate_managed_deny_read,
   validate_context_paths), deny_read_validator.rs
   (has_context_read_denials + DenyReadValidator), and the
   permissions.rs compatibility/sorting tail
   (sorted_absolute_paths, sorted_writable_roots,
   compatibility_writable_roots_for_permission_profile,
   remote_compatibility_sandbox_policy,
   compatibility_sandbox_policy_for_permission_profile,
   protected_metadata_names_need_direct_runtime_enforcement).
   Semantic 1:1 against upstream 52baeae, wording verbatim;
   host effects via the resolution module's host_probe,
   platform_verified = false for macOS/Windows arms. *)

module R = Codex_permission_profile_resolution_semantics
module L = Codex_sandbox_launch
module P = Codex_permission_profile
module I = Codex_sandbox_integrity
module SP = Codex_sandbox_policy

let platform_verified = false

let invalid_path = "managed filesystem denial cannot be materialized safely"
let shadowed = "managed filesystem denial is shadowed by a selected profile grant"

(* has_context_read_denials (deny_read_validator.rs): restricted
   Deny entries, except :slash_tmp on non-Posix executors. *)
let has_context_read_denials policy context =
  policy.R.kind = P.Fs_restricted
  && List.exists
       (fun e ->
         e.R.access = I.Deny
         && not
              (match e.R.path with
               | L.Fs_special L.Slash_tmp ->
                   R.infer_path_convention context.R.cwd <> Some L.Posix
               | _ -> false))
       policy.R.entries

(* validate_context_paths (target.rs), upstream check order. *)
let validate_context_paths policy context =
  match R.infer_path_convention context.R.cwd with
  | None -> Error invalid_path
  | Some convention ->
      let valid path =
        R.infer_path_convention path = Some convention
        && R.lexical_depth path <> None
      in
      if
        (not (valid context.R.cwd))
        || List.exists (fun path -> not (valid path))
             context.R.workspace_roots
      then Error invalid_path
      else
        let rec go = function
          | [] -> Ok ()
          | e :: rest -> (
              match e.R.path with
              | L.Fs_path path when not (valid path) ->
                  Error invalid_path
              | L.Fs_special L.Tmpdir -> (
                  match context.R.temporary_directories with
                  | None ->
                      Error
                        "executor temporary-directory metadata is \
                         unavailable for managed filesystem denials"
                  | Some dirs ->
                      if List.exists (fun d -> not (valid d)) dirs then
                        Error
                          "executor temporary-directory metadata cannot \
                           be materialized safely"
                      else go rest)
              | L.Fs_special (L.Project_roots (Some subpath))
                when List.exists
                       (fun root ->
                         not
                           (R.path_starts_with (R.join_path root subpath)
                              root))
                       context.R.workspace_roots ->
                  Error invalid_path
              | L.Fs_glob pattern
                when (R.starts_with "~/" pattern
                      || (convention = L.Windows
                          && R.starts_with "~\\" pattern))
                     && not
                          (match context.R.user_home_dir with
                           | Some home -> valid home
                           | None -> false) ->
                  Error invalid_path
              | _ -> go rest)
        in
        go policy.R.entries

(* try_new_with_context (target.rs): strict matcher, executor
   paths only; None when no context read denials. *)
let try_new_with_context policy context =
  if not (has_context_read_denials policy context) then Ok None
  else
    match validate_context_paths policy context with
    | Error err -> Error err
    | Ok () -> (
        match R.prepare_deny_read_matcher policy context R.Return_error with
        | Error err -> Error err
        | Ok prepared ->
            Ok
              (Some
                 { R.native_cwd = None;
                   R.matcher_home = None;
                   R.matcher_temp_dirs = [];
                   R.prepared }))

(* try_materialize over path URIs (shared with resolution):
   home-relative deny subpaths and unresolvable non-write rules
   fail closed to a root Deny; write failures drop the entry. *)
let try_materialize_project_roots_with_path_uris policy roots =
  let rec go acc = function
    | [] -> Some { policy with R.entries = List.rev acc }
    | e :: rest ->
        let subpath_glob =
          match e.R.path with
          | L.Fs_special (L.Project_roots subpath) -> Some (subpath, false)
          | L.Fs_glob pattern
            when R.starts_with ":workspace_roots/" pattern ->
              Some
                ( Some
                    (String.sub pattern 17
                       (String.length pattern - 17)),
                  true )
          | _ -> None
        in
        (match subpath_glob with
         | None -> go (e :: acc) rest
         | Some (subpath, is_glob) ->
             if
               e.R.access = I.Deny
               && (match subpath with
                   | Some subpath ->
                       R.starts_with "~/" subpath
                       || R.starts_with "~\\" subpath
                   | None -> false)
             then None
             else
               let materialized =
                 List.filter_map
                   (fun root ->
                     let path =
                       match subpath with
                       | None -> Some root
                       | Some subpath ->
                           let joined = R.join_path root subpath in
                           if
                             R.starts_with "/" subpath
                             || List.mem ".." (R.split_on '/' subpath)
                             || not (R.path_starts_with joined root)
                           then None
                           else Some joined
                     in
                     match path with
                     | Some path when is_glob ->
                         Some
                           { e with R.path = L.Fs_glob path }
                     | Some path ->
                         Some { e with R.path = L.Fs_path path }
                     | None when not (R.can_write e.R.access) ->
                         Some
                           { R.path = L.Fs_path root;
                             R.access = I.Deny;
                             R.skip_missing = e.R.skip_missing }
                     | None -> None)
                   roots
               in
               go (List.rev materialized @ acc) rest)
  in
  go [] policy.R.entries

(* with_materialized_project_roots_for_path_uris: symbols kept,
   concrete entries appended when not already present; total
   materialization failure clears all grants. *)
let with_materialized_project_roots_for_path_uris policy roots =
  match try_materialize_project_roots_with_path_uris policy roots with
  | None -> R.restricted []
  | Some materialized ->
      let entries =
        List.fold_left
          (fun acc e -> if List.mem e acc then acc else acc @ [ e ])
          policy.R.entries materialized.R.entries
      in
      { policy with R.entries }

(* workspace_write_with_path_uris *)
let workspace_write_with_path_uris probe roots exclude_tmpdir_env_var
    exclude_slash_tmp =
  with_materialized_project_roots_for_path_uris
    (R.workspace_write probe [] exclude_tmpdir_env_var exclude_slash_tmp)
    roots

(* for_approved_command (target.rs): root + root-metadata write
   unless explicitly denied; any retained-denial failure keeps
   the original policy. *)
let for_approved_command policy context =
  if policy.R.kind <> P.Fs_restricted then policy
  else
    let approved =
      R.preserve_deny_read_restrictions_from
        (R.restricted [ R.entry_new (L.Fs_special L.Root) I.Write ])
        policy
    in
    if
      context.R.workspace_roots = []
      && R.has_workspace_root_rules approved.R.entries
    then policy
    else
      match
        try_materialize_project_roots_with_path_uris approved
          context.R.workspace_roots
      with
      | None -> policy
      | Some approved -> (
          match R.file_system_root context with
          | None -> policy
          | Some root -> (
              match try_new_with_context approved context with
              | Error _ -> policy
              | Ok matcher ->
                  let denied path =
                    match matcher with
                    | Some matcher ->
                        R.is_read_denied_uri matcher path context
                    | None -> false
                  in
                  if
                    (not
                       (R.can_write
                          (R.resolve_access approved root context)))
                    || denied root
                  then policy
                  else
                    let rec add entries = function
                      | [] -> Some { approved with R.entries }
                      | name :: rest -> (
                          match R.join_descendant root name with
                          | Error _ -> None
                          | Ok path ->
                              if denied path then add entries rest
                              else
                                add
                                  (entries
                                   @ [ R.entry_new (L.Fs_path path)
                                         I.Write ])
                                  rest)
                    in
                    (match
                       add approved.R.entries
                         R.protected_metadata_path_names
                     with
                     | Some approved -> approved
                     | None -> policy)))

(* get_unreadable_roots_with_context *)
let get_unreadable_roots_with_context policy context =
  if policy.R.kind <> P.Fs_restricted then Ok []
  else if
    context.R.temporary_directories = None
    && List.exists
         (fun e ->
           e.R.access = I.Deny
           && (match e.R.path with
               | L.Fs_special L.Tmpdir -> true
               | _ -> false))
         policy.R.entries
  then Error "executor did not report its denied temporary directories"
  else
    let root = R.file_system_root context in
    let seen = ref [] in
    Ok
      (R.resolved_entries policy context
       |> List.filter (fun (path, access) ->
              access = I.Deny
              && not
                   (match root with
                    | Some root ->
                        R.path_starts_with path root
                        && R.path_starts_with root path
                    | None -> false)
              && not (List.mem path !seen)
              && (seen := path :: !seen; true))
       |> List.map fst)

(* get_unreadable_globs_with_context *)
let get_unreadable_globs_with_context policy context =
  R.deny_read_globs policy context

(* DenyReadValidator + validate_managed_deny_read *)
type deny_read_violation =
  | Missing_required_deny
  | Readable_path of string

type deny_read_validator = {
  required_entries : R.entry list;
  validator_matcher : R.prepared_read_deny_matcher option;
}

let deny_read_validator_new required context =
  if not (has_context_read_denials required context) then
    Ok { required_entries = required.R.entries; validator_matcher = None }
  else
    match R.prepare_deny_read_matcher required context R.Return_error with
    | Error err -> Error err
    | Ok prepared ->
        Ok
          { required_entries = required.R.entries;
            validator_matcher = Some prepared }

let deny_read_validator_validate validator selected context =
  let missing =
    List.exists
      (fun e -> not (List.mem e selected.R.entries))
      validator.required_entries
  in
  let violating =
    List.find_map
      (fun e ->
        if not (R.can_read e.R.access) then None
        else
          match e.R.path with
          | L.Fs_path path ->
              if
                R.infer_path_convention path
                <> R.infer_path_convention context.R.cwd
              then None
              else if
                match validator.validator_matcher with
                | Some prepared ->
                    R.matches_prepared_read_deny path context prepared
                | None -> false
              then Some path
              else None
          | _ -> None)
      selected.R.entries
  in
  (* first conflicting path wins over missing-entry reporting *)
  match violating with
  | Some path -> Error (Readable_path path)
  | None ->
      if missing then Error Missing_required_deny else Ok ()

let validate_managed_deny_read policy required context =
  match deny_read_validator_new required context with
  | Error err -> Error err
  | Ok validator -> (
      match deny_read_validator_validate validator policy context with
      | Ok () -> Ok ()
      | Error _ -> Error shadowed)

(* ---------- sorting / compatibility tail ---------- *)

let sorted_absolute_paths paths = List.sort compare paths

let sorted_writable_roots roots =
  roots
  |> List.map (fun r ->
         { r with
           R.read_only_subpaths =
             sorted_absolute_paths r.R.read_only_subpaths;
           R.protected_metadata_names =
             List.sort_uniq compare r.R.protected_metadata_names })
  |> List.sort (fun a b -> compare a.R.root b.R.root)

(* protected_metadata_names_need_direct_runtime_enforcement *)
let protected_metadata_names_need_direct_runtime_enforcement probe policy
    legacy cwd =
  let legacy_policy = R.policy_of_legacy probe legacy in
  let legacy_roots =
    R.get_writable_roots_with_cwd_impl probe legacy_policy cwd R.Native
  in
  R.get_writable_roots_with_cwd_impl probe policy cwd R.Native
  |> List.exists (fun root ->
         match
           List.find_opt (fun c -> c.R.root = root.R.root) legacy_roots
         with
         | None -> root.R.protected_metadata_names <> []
         | Some legacy_root ->
             List.exists
               (fun name ->
                 not
                   (List.mem (R.join_path root.R.root name)
                      legacy_root.R.read_only_subpaths))
               root.R.protected_metadata_names)

(* compatibility_sandbox_policy_for_permission_profile: direct
   legacy projection, else workspace-write fallback preserving
   implicit temp grants only when the policy matches workspace
   defaults modulo entry order. *)
let compatibility_sandbox_policy_for_permission_profile probe policy
    network_enabled cwd =
  match R.to_legacy_sandbox_policy probe policy network_enabled cwd with
  | Ok legacy -> legacy
  | Error _ ->
      let temp_access value =
        let path =
          R.resolve_file_system_special_path probe value None
        in
        let granted =
          List.mem
            (R.entry_new (L.Fs_special value) I.Write)
            policy.R.entries
        in
        let writable =
          match path with
          | Some path ->
              let context =
                { R.cwd;
                  R.workspace_roots = [ cwd ];
                  R.user_home_dir = probe.R.home_dir;
                  R.temporary_directories =
                    Some (R.local_temporary_directories probe) }
              in
              Some (R.can_write_path policy path context)
          | None when granted -> None
          | None -> Some false
        in
        (writable, granted)
      in
      let tmpdir_writable, tmpdir_granted = temp_access L.Tmpdir in
      let slash_tmp_writable, slash_tmp_granted =
        temp_access L.Slash_tmp
      in
      let preserve_temp_grants =
        (tmpdir_writable = None || slash_tmp_writable = None)
        &&
        let roots =
          policy.R.entries
          |> List.filter_map (fun e ->
                 match e.R.path with
                 | L.Fs_path path when R.can_write e.R.access ->
                     Some path
                 | _ -> None)
        in
        let defaults =
          with_materialized_project_roots_for_path_uris
            (R.workspace_write probe [] (not tmpdir_granted)
               (not slash_tmp_granted))
            roots
        in
        policy.R.kind = defaults.R.kind
        && policy.R.glob_scan_max_depth = defaults.R.glob_scan_max_depth
        && List.sort compare policy.R.entries
           = List.sort compare defaults.R.entries
      in
      let policy =
        { policy with
          R.entries =
            List.filter
              (fun e ->
                not (R.can_write e.R.access)
                || not
                     (match e.R.path with
                      | L.Fs_special (L.Tmpdir | L.Slash_tmp) -> true
                      | _ -> false))
              policy.R.entries }
      in
      let writable_roots =
        R.get_writable_roots_with_cwd_impl probe policy cwd R.Native
        |> List.map (fun r -> r.R.root)
        |> List.filter (fun root -> root <> cwd)
      in
      SP.Workspace_write
        { writable_roots;
          network_access = network_enabled;
          exclude_tmpdir_env_var =
            not
              (match tmpdir_writable with
               | Some w -> w
               | None -> preserve_temp_grants);
          exclude_slash_tmp =
            not
              (match slash_tmp_writable with
               | Some w -> w
               | None -> preserve_temp_grants) }

(* remote_compatibility_sandbox_policy *)
let remote_compatibility_sandbox_policy probe policy network_enabled cwd =
  match
    R.to_legacy_sandbox_policy_with_projection probe policy
      network_enabled (R.Legacy_remote_response cwd)
  with
  | Ok legacy -> legacy
  | Error _ ->
      compatibility_sandbox_policy_for_permission_profile probe policy
        network_enabled cwd

(* compatibility_writable_roots_for_permission_profile *)
let compatibility_writable_roots_for_permission_profile probe policy
    network_enabled cwd =
  let legacy =
    compatibility_sandbox_policy_for_permission_profile probe policy
      network_enabled cwd
  in
  R.get_writable_roots_with_cwd_impl probe
    (R.policy_of_legacy probe legacy) cwd R.Native

(* ---------- deepened registry (round 5, profile) ---------- *)

let deepened =
  [ ("protocol/src/permissions.rs", "matches_write_access");
    ("protocol/src/permissions.rs", "read_check");
    ("protocol/src/permissions.rs", "from_context");
    ("protocol/src/permissions.rs", "is_read_denied_uri");
    ("protocol/src/permissions.rs",
     "is_local_path_read_denied_with_canonical_path");
    ("protocol/src/permissions.rs", "path_uri_from_raw");
    ("protocol/src/permissions.rs", "raw_path_from_uri");
    ("protocol/src/permissions.rs",
     "from_legacy_sandbox_policy_preserving_deny_entries");
    ("protocol/src/permissions.rs", "from_legacy_sandbox_policy_for_cwd");
    ("protocol/src/permissions.rs",
     "has_full_disk_write_access_with_context");
    ("protocol/src/permissions.rs", "local_read_path_matcher");
    ("protocol/src/permissions.rs", "read_path_matcher");
    ("protocol/src/permissions.rs", "matches_prepared_read_deny");
    ("protocol/src/permissions.rs",
     "has_configured_writable_roots_with_cwd");
    ("protocol/src/permissions.rs",
     "get_writable_roots_with_cwd_preserving_mutable_paths");
    ("protocol/src/permissions.rs", "get_writable_roots_with_cwd_impl");
    ("protocol/src/permissions.rs",
     "get_unreadable_roots_with_cwd_preserving_symlinks");
    ("protocol/src/permissions.rs", "get_unreadable_roots_with_cwd_impl");
    ("protocol/src/permissions.rs", "to_legacy_sandbox_policy");
    ("protocol/src/permissions.rs",
     "to_legacy_sandbox_policy_with_projection");
    ("protocol/src/permissions.rs", "resolved_entries_with_cwd");
    ("protocol/src/permissions.rs", "resolved_entries_with_bound_tmpdir");
    ("protocol/src/permissions.rs", "resolve_file_system_path");
    ("protocol/src/permissions.rs", "resolve_entry_path");
    ("protocol/src/permissions.rs", "resolve_candidate_path");
    ("protocol/src/permissions.rs", "with_local_policy_context");
    ("protocol/src/permissions.rs", "file_system_root");
    ("protocol/src/permissions.rs", "local_temporary_directories");
    ("protocol/src/permissions.rs", "absolute_root_path_for_cwd");
    ("protocol/src/permissions.rs", "build_read_deny_glob");
    ("protocol/src/permissions.rs", "resolve_file_system_special_path");
    ("protocol/src/permissions.rs", "sorted_absolute_paths");
    ("protocol/src/permissions.rs", "sorted_writable_roots");
    ("protocol/src/permissions.rs", "normalize_effective_absolute_path");
    ("protocol/src/permissions.rs",
     "compatibility_writable_roots_for_permission_profile");
    ("protocol/src/permissions.rs", "remote_compatibility_sandbox_policy");
    ("protocol/src/permissions.rs",
     "compatibility_sandbox_policy_for_permission_profile");
    ("protocol/src/permissions.rs",
     "legacy_runtime_file_system_policy_for_cwd");
    ("protocol/src/permissions.rs",
     "append_default_read_only_project_root_subpath_if_no_explicit_rule");
    ("protocol/src/permissions.rs",
     "append_default_read_only_path_if_no_explicit_rule");
    ("protocol/src/permissions.rs", "has_explicit_resolved_path_entry");
    ("protocol/src/permissions.rs",
     "protected_metadata_names_for_writable_root");
    ("protocol/src/permissions.rs",
     "protected_metadata_names_need_direct_runtime_enforcement");
    ("protocol/src/permissions.rs", "read_gitdir_pointer");
    ("protocol/src/permissions/deny_read_validator.rs",
     "has_context_read_denials");
    ("protocol/src/permissions/enforcement.rs", "resolve_writable_path");
    ("protocol/src/permissions/local_aliases.rs", "prepare_local_matching");
    ("protocol/src/permissions/local_aliases.rs",
     "normalize_metadata_case_alias");
    ("protocol/src/permissions/local_aliases.rs",
     "is_case_insensitive_filesystem");
    ("protocol/src/permissions/path_access.rs", "writable_paths");
    ("protocol/src/permissions/protected_targets.rs",
     "protect_ambient_metadata");
    ("protocol/src/permissions/protected_targets.rs", "metadata_link_paths");
    ("protocol/src/permissions/protected_targets.rs",
     "protect_metadata_symlink_targets");
    ("protocol/src/permissions/target.rs", "try_new_with_context");
    ("protocol/src/permissions/target.rs", "for_approved_command");
    ("protocol/src/permissions/target.rs", "can_read_path");
    ("protocol/src/permissions/target.rs",
     "with_materialized_project_roots_for_path_uris");
    ("protocol/src/permissions/target.rs",
     "workspace_write_with_path_uris");
    ("protocol/src/permissions/target.rs",
     "get_unreadable_roots_with_context");
    ("protocol/src/permissions/target.rs",
     "get_unreadable_globs_with_context");
    ("protocol/src/permissions/target.rs", "validate_managed_deny_read");
    ("protocol/src/permissions/target.rs", "validate_context_paths") ]

let deepened_count = List.length deepened
