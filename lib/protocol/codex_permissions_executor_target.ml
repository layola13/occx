(* Executor-context policy target operations (completeness
   deepening round 4, protocol line, 2026-12-24).

   Upstream: protocol/src/permissions/target.rs
   (ReadDenyMatcher::try_new_with_context,
   for_approved_command, can_read_path,
   with_materialized_project_roots_for_path_uris,
   workspace_write_with_path_uris,
   get_unreadable_roots/globs_with_context,
   validate_managed_deny_read, validate_context_paths),
   permissions/deny_read_validator.rs (DenyReadValidator,
   has_context_read_denials), permissions/local_aliases.rs
   (prepare_local_matching, LocalFileSystemPolicyMatcher),
   and the PathUri materialization core of permissions.rs
   (try_materialize_project_roots_with_path_uris,
   resolve_scoped_workspace_path, has_workspace_root_rules,
   read_path_matcher). Earlier rounds transcribed the
   native-string forms (Codex_permissions_enforcement,
   Codex_permissions_materialization,
   Codex_permissions_policy_queries) and the URI matcher
   (Codex_permissions_uri_matcher); the executor-context
   compositions above had no production body, which the
   target/local_aliases shallow pins exposed. These
   operations never consult controller paths or environment:
   every path fact comes from the supplied context.

   Reuse (iron rule): PathUri operations are Codex_path_uri
   unchanged, matching is Codex_permissions_uri_matcher
   unchanged, entry/policy types are Codex_models unchanged,
   the workspace-write template and deny preservation are
   Codex_permissions_policy_queries unchanged, and the macOS
   metadata case-alias decision is
   Codex_permissions_enforcement unchanged (its filesystem
   case-sensitivity probe stays injected; the macOS arm is
   selected explicitly because this host is Linux, mirroring
   the upstream cfg). Fs_path strings are PathUri spellings
   or legacy absolute native spellings (the established
   representation). *)

module Models = Codex_models
module Aux = Codex_protocol_auxiliary_types
module Uri = Codex_path_uri
module Matcher = Codex_permissions_uri_matcher
module Policy = Codex_permissions_policy_queries
module Enforcement = Codex_permissions_enforcement

type uri_context = Matcher.uri_context

let invalid_path_message =
  "managed filesystem denial cannot be materialized safely"

let shadowed_message =
  "managed filesystem denial is shadowed by a selected profile grant"

(* has_context_read_denials (deny_read_validator.rs): a
   slash-tmp denial is inert under a non-POSIX executor. *)
let has_context_read_denials ctx (policy : Models.file_system_sandbox_policy) =
  policy.Models.fs_kind = Models.Fs_kind_restricted
  && List.exists
       (fun (entry : Models.file_system_sandbox_entry) ->
         entry.Models.entry_access = Models.Access_deny
         && not
              (entry.Models.entry_path
               = Models.Fs_special Models.Special_slash_tmp
              && Uri.infer_path_convention ctx.Matcher.uc_cwd
                 <> Some Uri.Posix))
       policy.Models.fs_entries

(* validate_context_paths (target.rs): cwd, workspace roots
   and every concrete entry path must share the executor
   convention with a known lexical depth; tmpdir denials need
   executor temporary-directory metadata; project-root
   subpaths must join under every root; home-relative deny
   globs need a valid executor home. *)
let validate_context_paths ctx (policy : Models.file_system_sandbox_policy) =
  match Uri.infer_path_convention ctx.Matcher.uc_cwd with
  | None -> Error invalid_path_message
  | Some convention ->
      let valid path =
        Uri.infer_path_convention path = Some convention
        && Uri.lexical_depth path <> None
      in
      if
        (not (valid ctx.Matcher.uc_cwd))
        || List.exists
             (fun root -> not (valid root))
             ctx.Matcher.uc_workspace_roots
      then Error invalid_path_message
      else
        let rec check entries =
          match entries with
          | [] -> Ok ()
          | (entry : Models.file_system_sandbox_entry) :: rest -> (
              match entry.Models.entry_path with
              | Models.Fs_path path -> (
                  match Matcher.path_uri_of_entry_path path with
                  | Some uri when valid uri -> check rest
                  | _ -> Error invalid_path_message)
              | Models.Fs_special Models.Special_tmpdir -> (
                  match ctx.Matcher.uc_temporary_directories with
                  | None ->
                      Error
                        "executor temporary-directory metadata is \
                         unavailable for managed filesystem denials"
                  | Some directories ->
                      if List.exists (fun path -> not (valid path)) directories
                      then
                        Error
                          "executor temporary-directory metadata cannot \
                           be materialized safely"
                      else check rest)
              | Models.Fs_special
                  (Models.Special_project_roots { subpath = Some subpath })
                when List.exists
                       (fun root ->
                         match Uri.join root subpath with
                         | Ok _ -> false
                         | Error _ -> true)
                       ctx.Matcher.uc_workspace_roots ->
                  Error invalid_path_message
              | Models.Fs_glob_pattern pattern
                when (Matcher.starts_with ~prefix:"~/" pattern
                     || (convention = Uri.Windows
                        && Matcher.starts_with ~prefix:"~\\" pattern))
                     && not
                          (match ctx.Matcher.uc_user_home_dir with
                           | Some home -> valid home
                           | None -> false) ->
                  Error invalid_path_message
              | _ -> check rest)
        in
        check policy.Models.fs_entries

(* ReadDenyMatcher::try_new_with_context: no context denials
   means no matcher; otherwise validate the executor paths,
   then prepare strict (ReturnError). *)
let try_new_read_deny_matcher_with_context ctx policy =
  if not (has_context_read_denials ctx policy) then Ok None
  else
    match validate_context_paths ctx policy with
    | Error e -> Error e
    | Ok () -> (
        match
          Matcher.prepare_deny_read_matcher_uri policy ctx
            Matcher.Return_error
        with
        | Ok prepared ->
            Ok (Some { Matcher.rdm_prepared = prepared })
        | Error e -> Error e)

(* can_read_path / read_path_matcher (target.rs,
   permissions.rs): exact-root read access from executor
   paths, with deny globs checked separately and malformed
   globs failing closed. *)
let can_read_path_uri policy path ctx =
  Models.access_can_read (Matcher.resolve_access_uri policy path ctx)

let read_path_matcher_uri policy ctx path =
  can_read_path_uri policy path ctx
  && not
       (match Matcher.read_deny_matcher_from_context_uri policy ctx with
        | Some matcher -> Matcher.is_read_denied_uri matcher path ctx
        | None -> false)

(* resolve_scoped_workspace_path (permissions.rs): reject
   absolute subpaths, traversal/dot segments and Windows
   drive changes; the joined path must stay under the root. *)
let resolve_scoped_workspace_path_uri root subpath =
  match Uri.infer_path_convention root with
  | None -> None
  | Some convention ->
      let segments = Uri.path_segments convention subpath in
      if
        Matcher.starts_with ~prefix:"/" subpath
        || (convention = Uri.Windows
           && Matcher.starts_with ~prefix:"\\" subpath)
        || List.exists (fun segment -> segment = "." || segment = "..") segments
        || (convention = Uri.Windows
           && List.exists
                (fun segment -> String.contains segment ':')
                segments)
      then None
      else
        match Uri.join root subpath with
        | Ok path when Uri.starts_with_uri path root -> Some path
        | _ -> None

(* PathUri::validate_glob_directory: the literal root must
   insert into a glob unchanged -- no glob metacharacters,
   and no backslash under POSIX. *)
let validate_glob_directory_uri root =
  match Uri.infer_path_convention root with
  | None -> false
  | Some convention ->
      let native = Uri.inferred_native_path_string root in
      (not
         (String.exists
            (fun c ->
              c = '*' || c = '?' || c = '[' || c = ']' || c = '{' || c = '}')
            native))
      && not (convention = Uri.Posix && String.contains native '\\')

(* try_materialize_project_roots_with_path_uris
   (permissions.rs): project-roots specials and
   codex-project-roots:// globs expand per workspace root. A
   deny whose subpath is home-relative under any root's
   convention clears all grants (None; the infallible form
   substitutes restricted-empty). An unresolvable scoped
   path or unsafe glob directory falls back to a deny at the
   root for non-write access, and clears all grants for
   write access. *)
let try_materialize_project_roots_with_path_uris roots
    (policy : Models.file_system_sandbox_policy) =
  let clear_all = ref false in
  let expand_entry (entry : Models.file_system_sandbox_entry) =
    let subpath_and_glob =
      match entry.Models.entry_path with
      | Models.Fs_special (Models.Special_project_roots { subpath }) ->
          Some (subpath, false)
      | Models.Fs_glob_pattern pattern ->
          let prefix = Aux.project_roots_glob_pattern_prefix in
          if Matcher.starts_with ~prefix pattern then
            Some
              ( Some
                  (String.sub pattern (String.length prefix)
                     (String.length pattern - String.length prefix)),
                true )
          else None
      | _ -> None
    in
    match subpath_and_glob with
    | None -> [ entry ]
    | Some (subpath, is_glob) ->
        if
          entry.Models.entry_access = Models.Access_deny
          && (match subpath with
              | Some subpath ->
                  List.exists
                    (fun root ->
                      match Uri.infer_path_convention root with
                      | Some convention ->
                          Uri.home_relative_suffix convention subpath <> None
                      | None -> false)
                    roots
              | None -> false)
        then clear_all := true;
        List.filter_map
          (fun root ->
            let path =
              if is_glob && not (validate_glob_directory_uri root) then None
              else
                match subpath with
                | None -> Some root
                | Some subpath -> resolve_scoped_workspace_path_uri root subpath
            in
            match path with
            | Some joined ->
                Some
                  { entry with
                    Models.entry_path =
                      (if is_glob then
                         Models.Fs_glob_pattern
                           (Uri.inferred_native_path_string joined)
                       else Models.Fs_path (Uri.path_uri_to_string joined))
                  }
            | None ->
                if Models.access_can_write entry.Models.entry_access then begin
                  clear_all := true;
                  None
                end
                else
                  Some
                    { entry with
                      Models.entry_path =
                        Models.Fs_path (Uri.path_uri_to_string root);
                      Models.entry_access = Models.Access_deny })
          roots
  in
  let entries = List.concat_map expand_entry policy.Models.fs_entries in
  if !clear_all then None else Some { policy with Models.fs_entries = entries }

let materialize_project_roots_with_path_uris roots policy =
  match try_materialize_project_roots_with_path_uris roots policy with
  | Some materialized -> materialized
  | None -> Models.fs_policy_restricted []

(* materialize_project_roots_with_workspace_roots: native
   roots convert at the boundary, then the URI form. *)
let materialize_project_roots_with_workspace_roots roots policy =
  materialize_project_roots_with_path_uris (List.map Uri.from_abs_path roots)
    policy

(* with_materialized_project_roots_for_path_uris: symbolic
   entries are preserved and concrete roots appended;
   materialization failure clears all grants. *)
let with_materialized_project_roots_for_path_uris roots
    (policy : Models.file_system_sandbox_policy) =
  match try_materialize_project_roots_with_path_uris roots policy with
  | None -> Models.fs_policy_restricted []
  | Some materialized ->
      let additions =
        List.filter
          (fun entry -> not (List.mem entry policy.Models.fs_entries))
          materialized.Models.fs_entries
      in
      { policy with Models.fs_entries = policy.Models.fs_entries @ additions }

let has_workspace_root_rules entries =
  List.exists
    (fun (entry : Models.file_system_sandbox_entry) ->
      match entry.Models.entry_path with
      | Models.Fs_special (Models.Special_project_roots _) -> true
      | Models.Fs_glob_pattern pattern ->
          Matcher.starts_with ~prefix:Aux.project_roots_glob_pattern_prefix
            pattern
      | _ -> false)
    entries

(* workspace_write_with_path_uris: workspace-write defaults
   without inspecting the execution host's filesystem. *)
let workspace_write_with_path_uris roots exclude_tmpdir_env_var
    exclude_slash_tmp =
  Policy.workspace_write_template [] exclude_tmpdir_env_var exclude_slash_tmp
  |> with_materialized_project_roots_for_path_uris roots

(* get_unreadable_roots_with_context: restricted only; a
   denied tmpdir without executor metadata is an error, not
   an omission; the filesystem-root denial is omitted so it
   does not obscure narrower readable paths; first-occurrence
   dedup in policy order. *)
let get_unreadable_roots_with_context_uri ctx
    (policy : Models.file_system_sandbox_policy) =
  if policy.Models.fs_kind <> Models.Fs_kind_restricted then Ok []
  else if
    ctx.Matcher.uc_temporary_directories = None
    && List.exists
         (fun (entry : Models.file_system_sandbox_entry) ->
           entry.Models.entry_access = Models.Access_deny
           && entry.Models.entry_path
              = Models.Fs_special Models.Special_tmpdir)
         policy.Models.fs_entries
  then Error "executor did not report its denied temporary directories"
  else
    let filesystem_root = Matcher.file_system_root ctx in
    let seen = ref [] in
    Ok
      (Matcher.resolved_entries_uri ctx policy
       |> List.filter (fun (path, access) ->
              access = Models.Access_deny
              && not
                   (match filesystem_root with
                    | Some root ->
                        Uri.starts_with_uri path root
                        && Uri.starts_with_uri root path
                    | None -> false)
              && not (List.exists (Uri.path_uri_equal path) !seen)
              && (seen := path :: !seen; true))
       |> List.map fst)

(* get_unreadable_globs_with_context: deny glob text resolved
   using the execution host's convention and home. *)
let get_unreadable_globs_with_context_uri ctx policy =
  Matcher.deny_read_glob_patterns_uri ctx policy

(* DenyReadValidator (deny_read_validator.rs): raw concrete
   grants are checked; symbolic entries are not expanded; an
   equally specific deny does not exempt a concrete readable
   grant; the first conflicting path is reported even when a
   required entry is also missing. *)
type deny_read_violation =
  | Violation_missing_required_deny
  | Violation_readable_path of Uri.path_uri

type deny_read_validator = {
  drv_required_entries : Models.file_system_sandbox_entry list;
  drv_matcher : Matcher.prepared_read_deny_matcher option;
}

let deny_read_validator_new ctx (required : Models.file_system_sandbox_policy) =
  if not (has_context_read_denials ctx required) then
    Ok { drv_required_entries = required.Models.fs_entries; drv_matcher = None }
  else
    match
      Matcher.prepare_deny_read_matcher_uri required ctx Matcher.Return_error
    with
    | Ok prepared ->
        Ok
          { drv_required_entries = required.Models.fs_entries;
            drv_matcher = Some prepared }
    | Error e -> Error e

let deny_read_validator_validate ctx validator
    (selected : Models.file_system_sandbox_policy) =
  let missing_required_deny =
    List.exists
      (fun entry -> not (List.mem entry selected.Models.fs_entries))
      validator.drv_required_entries
  in
  let violating_root =
    List.find_map
      (fun (entry : Models.file_system_sandbox_entry) ->
        if not (Models.access_can_read entry.Models.entry_access) then None
        else
          match entry.Models.entry_path with
          | Models.Fs_path path -> (
              match Matcher.path_uri_of_entry_path path with
              | Some uri
                when Uri.infer_path_convention uri
                     = Uri.infer_path_convention ctx.Matcher.uc_cwd
                     && (match validator.drv_matcher with
                         | Some prepared ->
                             Matcher.matches_prepared_read_deny_uri uri ctx
                               prepared
                         | None -> false) ->
                  Some uri
              | _ -> None)
          | _ -> None)
      selected.Models.fs_entries
  in
  match violating_root with
  | Some path -> Error (Violation_readable_path path)
  | None ->
      if missing_required_deny then Error Violation_missing_required_deny
      else Ok ()

(* validate_managed_deny_read (target.rs): the validator
   preparation error propagates verbatim; only a validation
   violation maps to the shadowed wording. *)
let validate_managed_deny_read_uri ctx ~required selected =
  match deny_read_validator_new ctx required with
  | Error e -> Error e
  | Ok validator -> (
      match deny_read_validator_validate ctx validator selected with
      | Ok () -> Ok ()
      | Error _ -> Error shadowed_message)

(* for_approved_command (target.rs): root and root-metadata
   write for an approved command unless explicitly denied.
   If a retained denial cannot be resolved or denies the
   root, the original policy is kept. Non-restricted
   policies pass through. *)
let for_approved_command_uri ctx (policy : Models.file_system_sandbox_policy) =
  if policy.Models.fs_kind <> Models.Fs_kind_restricted then policy
  else
    let approved =
      Policy.preserve_deny_read_restrictions_from
        (Models.fs_policy_restricted
           [ Models.fs_entry (Models.Fs_special Models.Special_root)
               Models.Access_write ])
        policy
    in
    if
      ctx.Matcher.uc_workspace_roots = []
      && has_workspace_root_rules approved.Models.fs_entries
    then policy
    else
      match
        try_materialize_project_roots_with_path_uris
          ctx.Matcher.uc_workspace_roots approved
      with
      | None -> policy
      | Some approved -> (
          match Matcher.file_system_root ctx with
          | None -> policy
          | Some root -> (
              match try_new_read_deny_matcher_with_context ctx approved with
              | Error _ -> policy
              | Ok matcher ->
                  let read_denied path =
                    match matcher with
                    | Some matcher ->
                        Matcher.is_read_denied_uri matcher path ctx
                    | None -> false
                  in
                  if
                    (not
                       (Models.access_can_write
                          (Matcher.resolve_access_uri approved root ctx)))
                    || read_denied root
                  then policy
                  else
                    let rec add_metadata names entries =
                      match names with
                      | [] -> Some entries
                      | name :: rest -> (
                          match Uri.join_descendant root name with
                          | Error _ -> None
                          | Ok path ->
                              if read_denied path then
                                add_metadata rest entries
                              else
                                add_metadata rest
                                  (entries
                                  @ [ Models.fs_entry
                                        (Models.Fs_path
                                           (Uri.path_uri_to_string path))
                                        Models.Access_write ]))
                    in
                    match
                      add_metadata Aux.protected_metadata_path_names_full
                        approved.Models.fs_entries
                    with
                    | None -> policy
                    | Some entries ->
                        { approved with Models.fs_entries = entries }))

(* ---- local_aliases.rs ----

   Prepare local policy paths in the sandbox's trusted
   system-alias namespace. On non-macOS hosts the configured
   policy is borrowed unchanged; the macOS arm materializes
   symbolic roots through the selected environment and
   resolves trusted top-level aliases, and metadata checks
   account for native ASCII case aliases. [macos] selects
   the cfg arm explicitly on this Linux host;
   [normalize_aliases] and [is_case_insensitive_filesystem]
   are the host probes (upstream normalize_system_aliases
   and pathconf _PC_CASE_SENSITIVE with nearest-existing-
   ancestor inheritance, fail-closed on unknown). *)
type local_policy_matcher = {
  lpm_matching : Matcher.path_access_matcher;
  lpm_macos : bool;
  lpm_normalize_aliases : string -> (string, string) result;
  lpm_is_case_insensitive_filesystem : string -> (bool, string) result;
}

let prepare_local_matching ?(macos = false)
    ?(normalize_aliases = Enforcement.normalize_system_aliases)
    ?(is_case_insensitive_filesystem =
      fun _ -> Error Enforcement.case_sensitivity_unavailable_message)
    (policy : Models.file_system_sandbox_policy) ctx =
  if not macos then
    Ok
      { lpm_matching = Matcher.path_access_matcher_new policy ctx;
        lpm_macos = false; lpm_normalize_aliases = normalize_aliases;
        lpm_is_case_insensitive_filesystem = is_case_insensitive_filesystem }
  else
    (* Preserve non-path entries, including globs that
       constrain full-disk grants; materialize symbolic roots
       using the selected environment. *)
    let retained =
      List.filter
        (fun (entry : Models.file_system_sandbox_entry) ->
          match entry.Models.entry_path with
          | Models.Fs_glob_pattern _ -> true
          | Models.Fs_special
              ( Models.Special_root | Models.Special_minimal
              | Models.Special_inherited_metadata _
              | Models.Special_unknown _ ) ->
              true
          | _ -> false)
        policy.Models.fs_entries
    in
    let rec normalize_roots resolved entries =
      match resolved with
      | [] -> Ok entries
      | (root, access) :: rest ->
          if Uri.is_opaque root then normalize_roots rest entries
          else
            match Uri.to_abs_path root with
            | Error _ ->
                Error
                  (Printf.sprintf "failed to normalize %s: %s"
                     (Uri.path_uri_to_string root)
                     "invalid file URI path")
            | Ok native -> (
                match normalize_aliases native with
                | Error error ->
                    Error
                      (Printf.sprintf "failed to normalize %s: %s"
                         (Uri.path_uri_to_string root) error)
                | Ok normalized ->
                    normalize_roots rest
                      (entries
                      @ [ Models.fs_entry (Models.Fs_path normalized) access ]))
    in
    match
      normalize_roots (Matcher.resolved_entries_uri ctx policy) retained
    with
    | Error e -> Error e
    | Ok entries ->
        let policy = { policy with Models.fs_entries = entries } in
        Ok
          { lpm_matching = Matcher.path_access_matcher_new policy ctx;
            lpm_macos = true; lpm_normalize_aliases = normalize_aliases;
            lpm_is_case_insensitive_filesystem =
              is_case_insensitive_filesystem }

let local_with_path matcher path evaluate =
  if not matcher.lpm_macos then Ok (evaluate path)
  else
    match Uri.to_abs_path path with
    | Error _ ->
        Error
          (Printf.sprintf "failed to normalize %s: %s"
             (Uri.path_uri_to_string path) "invalid file URI path")
    | Ok native -> (
        match matcher.lpm_normalize_aliases native with
        | Error error ->
            Error
              (Printf.sprintf "failed to normalize %s: %s"
                 (Uri.path_uri_to_string path) error)
        | Ok normalized -> Ok (evaluate (Uri.from_abs_path normalized)))

(* LocalFileSystemPolicyMatcher::can_write_path: the
   case-alias second view may only deny an already allowed
   write; explicit metadata grants and narrower restrictions
   keep their precedence in the normalized view. *)
let local_can_write_path matcher path =
  let evaluate path =
    let writable = Matcher.can_write_path_matcher matcher.lpm_matching path in
    if
      (not matcher.lpm_macos) || not writable
      || Matcher.has_full_disk_write_access_uri
           matcher.lpm_matching.Matcher.pam_context
           matcher.lpm_matching.Matcher.pam_policy
    then Ok writable
    else
      match Uri.to_abs_path path with
      | Error _ ->
          Error
            (Printf.sprintf "failed to normalize %s: %s"
               (Uri.path_uri_to_string path) "invalid file URI path")
      | Ok native_path ->
          let rec check_roots roots =
            match roots with
            | [] -> Ok true
            | root :: rest ->
                if Uri.is_opaque root then check_roots rest
                else
                  match Uri.to_abs_path root with
                  | Error _ ->
                      Error
                        (Printf.sprintf "failed to normalize %s: %s"
                           (Uri.path_uri_to_string root)
                           "invalid file URI path")
                  | Ok root_native -> (
                      match
                        Enforcement.normalize_metadata_case_alias
                          ~is_case_insensitive_filesystem:
                            matcher.lpm_is_case_insensitive_filesystem
                          native_path root_native
                      with
                      | Error e -> Error e
                      | Ok None -> check_roots rest
                      | Ok (Some candidate) ->
                          let policy =
                            matcher.lpm_matching.Matcher.pam_policy
                          in
                          let rec normalize_entries entries acc =
                            match entries with
                            | [] -> Ok (List.rev acc)
                            | (entry : Models.file_system_sandbox_entry)
                              :: rest -> (
                                match entry.Models.entry_path with
                                | Models.Fs_path entry_path -> (
                                    match
                                      Matcher.path_uri_of_entry_path
                                        entry_path
                                    with
                                    | Some uri -> (
                                        match Uri.to_abs_path uri with
                                        | Error _ ->
                                            Error
                                              "invalid file URI path"
                                        | Ok entry_native -> (
                                            match
                                              Enforcement
                                              .normalize_metadata_case_alias
                                                ~is_case_insensitive_filesystem:
                                                  matcher
                                                    .lpm_is_case_insensitive_filesystem
                                                entry_native root_native
                                            with
                                            | Error e -> Error e
                                            | Ok None ->
                                                normalize_entries rest
                                                  (entry :: acc)
                                            | Ok (Some normalized) ->
                                                normalize_entries rest
                                                  ({ entry with
                                                     Models.entry_path =
                                                       Models.Fs_path
                                                         normalized }
                                                   :: acc)))
                                    | None ->
                                        normalize_entries rest (entry :: acc))
                                | _ -> normalize_entries rest (entry :: acc))
                          in
                          match
                            normalize_entries policy.Models.fs_entries []
                          with
                          | Error e -> Error e
                          | Ok entries ->
                              let policy =
                                { policy with Models.fs_entries = entries }
                              in
                              if
                                Matcher.can_write_path_uri policy
                                  (Uri.from_abs_path candidate)
                                  matcher.lpm_matching.Matcher.pam_context
                              then check_roots rest
                              else Ok false)
          in
          check_roots (Matcher.writable_paths matcher.lpm_matching)
  in
  match local_with_path matcher path evaluate with
  | Ok result -> result
  | Error e -> Error e

(* LocalFileSystemPolicyMatcher::resolve_access: failures to
   establish native path equivalence deny. *)
let local_resolve_access matcher path =
  match
    local_with_path matcher path (fun path ->
        Matcher.resolve_access_matcher matcher.lpm_matching path)
  with
  | Ok access -> access
  | Error _ -> Models.Access_deny
