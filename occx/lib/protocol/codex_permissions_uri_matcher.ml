(* Executor-context URI path matching (completeness deepening
   round 3, protocol line, 2026-12-24).

   Upstream: protocol/src/permissions/path_access.rs
   (PathAccessMatcher resolve/matching/metadata denial) plus
   the FileSystemSandboxPolicy URI surface in
   protocol/src/permissions.rs (resolved_entries(context),
   file_system_root, resolve_access/can_write_path PathUri
   forms, prepare_deny_read_matcher/matches_prepared_read_deny,
   deny_read_globs home resolution, build_read_deny_glob
   convention rules, ProtectedMetadata). Earlier rounds
   transcribed the POSIX string engine
   (Codex_protocol_auxiliary_types) and a callback-shaped
   PathAccessMatcher (Codex_permissions_protected_targets);
   the concrete PathUri form -- Windows executor paths,
   percent-encoded components/separators, opaque fallback
   URIs failing closed -- had no production body, which the
   permissions_tests.rs shallow pins exposed.

   Reuse (iron rule): PathUri parse/containment/depth/join
   are Codex_path_uri unchanged, entry/policy types are
   Codex_models unchanged, the glob matcher is
   Codex_protocol_auxiliary_types unchanged, Windows glob
   case/separator folding is Codex_permissions_enforcement
   unchanged. ococ has no executor-context permission
   matcher; no dune dependency on the ococ library.
   Fs_path strings are PathUri spellings or legacy absolute
   native spellings (the established representation). *)

module Models = Codex_models
module Aux = Codex_protocol_auxiliary_types
module Enforcement = Codex_permissions_enforcement
module Uri = Codex_path_uri

type uri_context = {
  uc_cwd : Uri.path_uri;
  uc_workspace_roots : Uri.path_uri list;
  uc_user_home_dir : Uri.path_uri option;
  uc_temporary_directories : Uri.path_uri list option;
}

type protected_metadata =
  | Protected_git
  | Protected_agents
  | Protected_codex
  | Protected_aws

let protected_metadata_all =
  [ Protected_git; Protected_agents; Protected_codex; Protected_aws ]

let protected_metadata_as_str = function
  | Protected_git -> ".git"
  | Protected_agents -> ".agents"
  | Protected_codex -> ".codex"
  | Protected_aws -> ".aws"

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* An Fs_path string as a PathUri: a file:// spelling parses
   as-is; a legacy absolute native spelling converts under
   its inferred convention. Anything else has no URI form. *)
let path_uri_of_entry_path path =
  if starts_with ~prefix:"file://" path then
    match Uri.path_uri_parse path with Ok uri -> Some uri | Error _ -> None
  else
    match Enforcement.infer_path_convention path with
    | Some Enforcement.Posix ->
        Uri.from_absolute_native_path path Uri.Posix
    | Some Enforcement.Windows ->
        Uri.from_absolute_native_path path Uri.Windows
    | None -> None

(* file_system_root (permissions.rs): lexical depth must be
   known; the root is the last ancestor. *)
let file_system_root ctx =
  match Uri.lexical_depth ctx.uc_cwd with
  | None -> None
  | Some _ -> (
      match List.rev (Uri.ancestors ctx.uc_cwd) with
      | root :: _ -> Some root
      | [] -> None)

(* resolved_entries(context): symbolic roots resolve against
   the executor context only (no filesystem); glob patterns
   are excluded; every resolved path must share the cwd
   convention. SlashTmp resolves only under POSIX. *)
let resolved_entries_uri ctx (policy : Models.file_system_sandbox_policy) =
  let convention = Uri.infer_path_convention ctx.uc_cwd in
  List.concat_map
    (fun (entry : Models.file_system_sandbox_entry) ->
      let paths =
        match entry.Models.entry_path with
        | Models.Fs_path path -> (
            match path_uri_of_entry_path path with
            | Some uri -> [ uri ]
            | None -> [])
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
                    | Some sub -> (
                        match Uri.join root sub with
                        | Ok joined -> Some joined
                        | Error _ -> None))
                  ctx.uc_workspace_roots
            | Models.Special_tmpdir ->
                Option.value ctx.uc_temporary_directories ~default:[]
            | Models.Special_slash_tmp
              when convention = Some Uri.Posix -> (
                match Uri.join ctx.uc_cwd "/tmp" with
                | Ok tmp -> [ tmp ]
                | Error _ -> [])
            | Models.Special_slash_tmp | Models.Special_minimal
            | Models.Special_inherited_metadata _
            | Models.Special_unknown _ ->
                [])
      in
      paths
      |> List.filter (fun path -> Uri.infer_path_convention path = convention)
      |> List.map (fun path -> (path, entry.Models.entry_access)))
    policy.Models.fs_entries

type path_access_entry = {
  pae_root : Uri.path_uri;
  pae_access : Models.file_system_access_mode;
  pae_depth : int option;
}

type path_access_matcher = {
  pam_policy : Models.file_system_sandbox_policy;
  pam_context : uri_context;
  pam_entries : path_access_entry list;
  pam_has_ambiguous_root : bool;
}

let path_access_matcher_new policy context =
  let entries =
    List.map
      (fun (root, access) ->
        { pae_root = root; pae_access = access;
          pae_depth = Uri.lexical_depth root })
      (resolved_entries_uri context policy)
  in
  { pam_policy = policy;
    pam_context = context;
    pam_entries = entries;
    pam_has_ambiguous_root =
      List.exists
        (fun entry -> entry.pae_depth = None && not (Uri.is_opaque entry.pae_root))
        entries }

(* matching_rule: deepest root wins; equal depth by conflict
   precedence deny > write > read (access Ord upstream is
   declaration order read < write < deny for max()). *)
let matching_rule matcher path =
  matcher.pam_entries
  |> List.filter_map (fun entry ->
         match entry.pae_depth with
         | Some depth when Uri.starts_with_uri path entry.pae_root ->
             Some (depth, entry.pae_access)
         | _ -> None)
  |> List.fold_left
       (fun best candidate ->
         match best with
         | None -> Some candidate
         | Some (depth, access) ->
             let candidate_depth, candidate_access = candidate in
             if
               candidate_depth > depth
               || (candidate_depth = depth
                   && Models.access_precedence candidate_access
                      > Models.access_precedence access)
             then Some candidate
             else best)
       None

let resolve_access_matcher matcher path =
  match matcher.pam_policy.Models.fs_kind with
  | Models.Fs_kind_unrestricted | Models.Fs_kind_external_sandbox ->
      Models.Access_write
  | Models.Fs_kind_restricted ->
      let convention = Uri.infer_path_convention matcher.pam_context.uc_cwd in
      if
        convention = None
        || Uri.infer_path_convention path <> convention
        || Uri.lexical_depth path = None
        || Uri.lexical_depth matcher.pam_context.uc_cwd = None
        || matcher.pam_has_ambiguous_root
      then Models.Access_deny
      else
        match matching_rule matcher path with
        | Some (_, access) -> access
        | None -> Models.Access_deny

let writable_paths matcher =
  matcher.pam_entries
  |> List.filter (fun entry -> Models.access_can_write entry.pae_access)
  |> List.map (fun entry -> entry.pae_root)

let metadata_write_denial_matcher matcher path =
  if matcher.pam_policy.Models.fs_kind <> Models.Fs_kind_restricted then None
  else
    let protected =
      List.concat_map
        (fun root ->
          List.filter_map
            (fun metadata ->
              match Uri.join_descendant root (protected_metadata_as_str metadata) with
              | Ok protected -> Some (protected, metadata)
              | Error _ -> None)
            protected_metadata_all)
        (writable_paths matcher)
    in
    match
      List.find_opt (fun (root, _) -> Uri.starts_with_uri path root) protected
    with
    | None -> None
    | Some (protected_root, metadata) ->
        if
          List.exists
            (fun root ->
              Uri.starts_with_uri path root
              && Uri.starts_with_uri root protected_root)
            (writable_paths matcher)
        then None
        else Some metadata

(* has_full_disk_write_access_with_context: the convention
   is the executor cwd's, not the host's. *)
let has_full_disk_write_access_uri ctx (policy : Models.file_system_sandbox_policy) =
  let convention =
    match Uri.infer_path_convention ctx.uc_cwd with
    | Some Uri.Posix -> Some Enforcement.Posix
    | Some Uri.Windows -> Some Enforcement.Windows
    | None -> None
  in
  match policy.Models.fs_kind with
  | Models.Fs_kind_unrestricted | Models.Fs_kind_external_sandbox -> true
  | Models.Fs_kind_restricted -> (
      match convention with
      | None -> false
      | Some convention ->
          List.exists
            (fun (entry : Models.file_system_sandbox_entry) ->
              entry.Models.entry_path = Models.Fs_special Models.Special_root
              && Models.access_can_write entry.Models.entry_access)
            policy.Models.fs_entries
          && not
               (List.exists
                  (fun (entry : Models.file_system_sandbox_entry) ->
                    if Models.access_can_write entry.Models.entry_access then
                      false
                    else
                      match entry.Models.entry_path with
                      | Models.Fs_path _ ->
                          not
                            (List.exists
                               (fun (candidate : Models.file_system_sandbox_entry) ->
                                 Models.access_can_write
                                   candidate.Models.entry_access
                                 && Models.access_precedence
                                      candidate.Models.entry_access
                                    > Models.access_precedence
                                        entry.Models.entry_access
                                 && candidate.Models.entry_path
                                    = entry.Models.entry_path)
                               policy.Models.fs_entries)
                      | Models.Fs_glob_pattern _ -> true
                      | Models.Fs_special value -> (
                          match value with
                          | Models.Special_root ->
                              entry.Models.entry_access = Models.Access_deny
                          | Models.Special_slash_tmp
                            when convention = Enforcement.Windows ->
                              false
                          | Models.Special_inherited_metadata _ -> true
                          | Models.Special_minimal
                          | Models.Special_unknown _ ->
                              false
                          | _ ->
                              not
                                (List.exists
                                   (fun (candidate : Models.file_system_sandbox_entry) ->
                                     Models.access_can_write
                                       candidate.Models.entry_access
                                     && Models.access_precedence
                                          candidate.Models.entry_access
                                        > Models.access_precedence
                                            entry.Models.entry_access
                                     && candidate.Models.entry_path
                                        = entry.Models.entry_path)
                                   policy.Models.fs_entries)))
                  policy.Models.fs_entries))

let can_write_path_matcher matcher path =
  Models.access_can_write (resolve_access_matcher matcher path)
  && (has_full_disk_write_access_uri matcher.pam_context matcher.pam_policy
      || metadata_write_denial_matcher matcher path = None)

(* FileSystemSandboxPolicy::resolve_access / can_write_path
   (PathUri forms). *)
let resolve_access_uri policy path ctx =
  resolve_access_matcher (path_access_matcher_new policy ctx) path

let can_write_path_uri policy path ctx =
  can_write_path_matcher (path_access_matcher_new policy ctx) path

(* ---- prepared read-deny matcher (permissions.rs) ---- *)

type invalid_deny_read_glob_behavior = Fail_closed | Return_error

type prepared_read_deny_matcher = {
  prd_denied_roots : Uri.path_uri list;
  prd_deny_globs : string list;
  prd_invalid_pattern : bool;
}

(* deny_read_globs: home-relative patterns resolve against
   the executor home (leading separators of the suffix
   trimmed); every other pattern joins onto the cwd. The
   joined native spelling is the glob pattern. *)
let deny_read_glob_patterns_uri ctx (policy : Models.file_system_sandbox_policy) =
  let is_windows = Uri.infer_path_convention ctx.uc_cwd = Some Uri.Windows in
  let results =
    List.filter_map
      (fun (entry : Models.file_system_sandbox_entry) ->
        match entry.Models.entry_path with
        | Models.Fs_glob_pattern pattern
          when entry.Models.entry_access = Models.Access_deny ->
            let home_suffix =
              if starts_with ~prefix:"~/" pattern then
                Some (String.sub pattern 2 (String.length pattern - 2))
              else if is_windows && starts_with ~prefix:"~\\" pattern then
                Some (String.sub pattern 2 (String.length pattern - 2))
              else None
            in
            (* A relative pattern inserts the root directory
               literally into the glob: metacharacters in the
               executor home/cwd facts must fail closed rather
               than widen or narrow the denial
               (validate_glob_directory upstream). Absolute
               patterns carry their own literal text. *)
            let root_and_pattern =
              match home_suffix with
              | Some suffix -> (
                  match ctx.uc_user_home_dir with
                  | None ->
                      Error
                        (Printf.sprintf
                           "unable to resolve deny-read glob pattern `%s` \
                            without executor home"
                           pattern)
                  | Some home ->
                      let rec trim i =
                        if
                          i < String.length suffix
                          && (suffix.[i] = '/'
                              || (is_windows && suffix.[i] = '\\'))
                        then trim (i + 1)
                        else String.sub suffix i (String.length suffix - i)
                      in
                      Ok (home, trim 0))
              | None -> Ok (ctx.uc_cwd, pattern)
            in
            let resolved =
              match root_and_pattern with
              | Error e -> Error e
              | Ok (root, relative_pattern) ->
                  let pattern_is_absolute =
                    starts_with ~prefix:"/" relative_pattern
                    || (is_windows
                       && (starts_with ~prefix:"\\" relative_pattern
                          || (String.length relative_pattern >= 3
                             && relative_pattern.[1] = ':'
                             && (relative_pattern.[2] = '/'
                                || relative_pattern.[2] = '\\'))))
                  in
                  let root_native = Uri.inferred_native_path_string root in
                  let root_has_metacharacters =
                    String.exists
                      (fun c ->
                        c = '*' || c = '?' || c = '[' || c = ']' || c = '{'
                        || c = '}')
                      root_native
                    || ((not is_windows) && String.contains root_native '\\')
                  in
                  if (not pattern_is_absolute) && root_has_metacharacters
                  then
                    Error
                      (Printf.sprintf
                         "unable to resolve deny-read glob pattern `%s`"
                         pattern)
                  else
                    match Uri.join root relative_pattern with
                    | Ok joined -> Ok (Uri.inferred_native_path_string joined)
                    | Error _ ->
                        Error
                          (Printf.sprintf
                             "unable to resolve deny-read glob pattern `%s`"
                             pattern)
            in
            Some resolved
        | _ -> None)
      policy.Models.fs_entries
  in
  match List.find_opt (function Error _ -> true | Ok _ -> false) results with
  | Some (Error e) -> Error e
  | _ ->
      Ok
        (List.filter_map (function Ok p -> Some p | Error _ -> None) results)

(* build_read_deny_glob validity: literal separator, unclosed
   class literal, backslash escape only under POSIX,
   case-insensitive only under Windows. The matcher engine
   already treats an unclosed class literally. *)
let deny_glob_is_valid convention pattern =
  let pattern =
    match convention with
    | Uri.Windows -> String.map (fun c -> if c = '\\' then '/' else c) pattern
    | Uri.Posix -> pattern
  in
  Aux.glob_is_valid pattern

let prepare_deny_read_matcher_uri policy ctx behavior =
  let root = file_system_root ctx in
  let denied_roots =
    resolved_entries_uri ctx policy
    |> List.filter (fun (_, access) -> access = Models.Access_deny)
    |> List.filter (fun (denied, _) ->
           not
             (match root with
              | Some root ->
                  Uri.starts_with_uri denied root
                  && Uri.starts_with_uri root denied
              | None -> false))
    |> List.map fst
  in
  match Uri.infer_path_convention ctx.uc_cwd with
  | None ->
      Ok
        { prd_denied_roots = denied_roots; prd_deny_globs = [];
          prd_invalid_pattern = true }
  | Some convention -> (
      match deny_read_glob_patterns_uri ctx policy with
      | Error e -> (
          match behavior with
          | Fail_closed ->
              Ok
                { prd_denied_roots = denied_roots; prd_deny_globs = [];
                  prd_invalid_pattern = true }
          | Return_error -> Error e)
      | Ok patterns -> (
          match
            List.find_opt (fun p -> not (deny_glob_is_valid convention p)) patterns
          with
          | Some invalid when behavior = Return_error ->
              Error
                (Printf.sprintf
                   "invalid deny-read glob pattern `%s`: invalid glob pattern"
                   invalid)
          | invalid_opt ->
              Ok
                { prd_denied_roots = denied_roots;
                  prd_deny_globs =
                    List.filter (deny_glob_is_valid convention) patterns;
                  prd_invalid_pattern = invalid_opt <> None }))

(* CompiledDenyGlobs::is_match: POSIX matches decoded path
   bytes (a literal backslash in a filename stays literal);
   Windows matches the native spelling with separators
   unified, case-insensitively. Individual matchers, never
   the GlobSet filename shortcut. *)
let deny_glob_matches convention pattern path =
  match convention with
  | Uri.Posix -> Aux.glob_match pattern (Uri.decoded_path_bytes path)
  | Uri.Windows ->
      Enforcement.windows_glob_match pattern
        (Uri.inferred_native_path_string path)

let matches_prepared_read_deny_uri path ctx prepared =
  match Uri.infer_path_convention ctx.uc_cwd with
  | None -> true
  | Some convention ->
      if
        Uri.infer_path_convention path <> Some convention
        || Uri.lexical_depth path = None
        || Uri.lexical_depth ctx.uc_cwd = None
      then true
      else
        prepared.prd_invalid_pattern
        || List.exists (Uri.starts_with_uri path) prepared.prd_denied_roots
        || List.exists
             (fun pattern -> deny_glob_matches convention pattern path)
             prepared.prd_deny_globs

(* ReadDenyMatcher::from_context / is_read_denied_uri: no
   deny entries means no matcher; preparation failures fail
   closed inside the matcher. *)
type read_deny_matcher_uri = { rdm_prepared : prepared_read_deny_matcher }

let read_deny_matcher_from_context_uri policy ctx =
  if
    not
      (List.exists
         (fun (entry : Models.file_system_sandbox_entry) ->
           entry.Models.entry_access = Models.Access_deny)
         policy.Models.fs_entries)
  then None
  else
    match prepare_deny_read_matcher_uri policy ctx Fail_closed with
    | Ok prepared -> Some { rdm_prepared = prepared }
    | Error _ ->
        Some
          { rdm_prepared =
              { prd_denied_roots = []; prd_deny_globs = [];
                prd_invalid_pattern = true } }

let is_read_denied_uri matcher path ctx =
  matches_prepared_read_deny_uri path ctx matcher.rdm_prepared
