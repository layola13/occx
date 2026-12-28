(* Permission-profile project-roots materialization
   (T2 protocol, differential fix round 10): the
   try_materialize_project_roots_with_path_uris decision
   core from protocol/src/permissions.rs, split out of
   Codex_protocol_auxiliary_types when the exact
   transcription (glob-prefix arm, home-relative deny
   clear-all, scoped-path rejection, glob-directory
   validation, deny-root fallback) pushed that module
   past the 2000-line file rule. The glob prefix constant
   itself stays in Codex_protocol_auxiliary_types
   (codex-project-roots:// verbatim).

   Reuse: entry/policy types are Codex_models unchanged;
   path normalization/join and the policy context are
   Codex_protocol_auxiliary_types unchanged. No ococ
   counterpart (opencode has no codex permission-profile
   materialization); no dune dependency on the ococ
   library. *)

module Models = Codex_models
module Aux = Codex_protocol_auxiliary_types

(* PathConvention::home_relative_suffix (utils/path-uri):
   "~" alone or "~/..." (Windows also "~\\..."); named-user
   "~someone/..." is NOT home-relative. [windows] selects
   the convention; returns the suffix after '~'. *)
let home_relative_suffix ~windows path =
  if String.length path = 0 || path.[0] <> '~' then None
  else
    let suffix = String.sub path 1 (String.length path - 1) in
    if
      suffix = "" || suffix.[0] = '/'
      || (windows && suffix.[0] = '\\')
    then Some suffix
    else None

let path_convention_of_root root =
  if Aux.path_is_windows_spelling root then Some `Windows
  else if String.length root > 0 && root.[0] = '/' then Some `Posix
  else None

(* resolve_scoped_workspace_path (permissions.rs): reject
   absolute subpaths, traversal/dot segments, and Windows
   drive changes; the joined path must stay under the root. *)
let resolve_scoped_workspace_path root subpath =
  match path_convention_of_root root with
  | None -> None
  | Some convention ->
      let windows = convention = `Windows in
      let segments =
        if windows then
          String.split_on_char '/'
            (String.map (fun c -> if c = '\\' then '/' else c) subpath)
        else String.split_on_char '/' subpath
      in
      if
        (String.length subpath > 0 && subpath.[0] = '/')
        || (windows && String.length subpath > 0 && subpath.[0] = '\\')
        || List.exists (fun s -> s = "." || s = "..") segments
        || (windows && List.exists (fun s -> String.contains s ':') segments)
      then None
      else
        let joined =
          if subpath = "" then Aux.normalize_path root
          else if windows then
            (* inferred_native_path_string: backslash separators *)
            let root' =
              String.map (fun c -> if c = '/' then '\\' else c) root
            in
            let root' =
              if root'.[String.length root' - 1] = '\\' then
                String.sub root' 0 (String.length root' - 1)
              else root'
            in
            root' ^ "\\"
            ^ String.map (fun c -> if c = '/' then '\\' else c) subpath
          else Aux.path_join root subpath
        in
        if windows then Some joined
        else if Aux.path_starts_with joined root then Some joined
        else None

(* PathUri::validate_glob_directory (config_path.rs): the
   literal root must insert into a glob unchanged -- no
   glob metacharacters, and no backslash under POSIX. *)
let validate_glob_directory root =
  match path_convention_of_root root with
  | None -> false
  | Some convention ->
      let has_meta =
        String.exists
          (fun c ->
            c = '*' || c = '?' || c = '[' || c = ']' || c = '{' || c = '}')
          root
      in
      (not has_meta)
      && not (convention = `Posix && String.contains root '\\')

(* try_materialize_project_roots_with_path_uris
   (permissions.rs): ProjectRoots specials and
   codex-project-roots:// globs expand per workspace root.
   A Deny whose subpath is home-relative under any root's
   convention clears ALL grants (None here; the infallible
   form substitutes restricted-empty). An unresolvable
   scoped path or unsafe glob directory falls back to a
   Deny at the root for non-write access, and clears all
   grants for write access. *)
let try_materialize_project_roots_with_roots roots
    (policy : Models.file_system_sandbox_policy) :
    Models.file_system_sandbox_policy option =
  let clear_all = ref false in
  let expand_entry (e : Models.file_system_sandbox_entry) =
    let subpath_and_glob =
      match e.entry_path with
      | Models.Fs_special (Models.Special_project_roots { subpath }) ->
          Some (subpath, false)
      | Models.Fs_glob_pattern pattern ->
          let prefix = Aux.project_roots_glob_pattern_prefix in
          if
            String.length pattern >= String.length prefix
            && String.sub pattern 0 (String.length prefix) = prefix
          then
            Some
              ( Some
                  (String.sub pattern (String.length prefix)
                     (String.length pattern - String.length prefix)),
                true )
          else None
      | _ -> None
    in
    match subpath_and_glob with
    | None -> [ e ]
    | Some (subpath, is_glob) ->
        if
          e.entry_access = Models.Access_deny
          && (match subpath with
              | Some s ->
                  List.exists
                    (fun root ->
                      match path_convention_of_root root with
                      | Some convention ->
                          home_relative_suffix
                            ~windows:(convention = `Windows) s
                          <> None
                      | None -> false)
                    roots
              | None -> false)
        then clear_all := true;
        List.filter_map
          (fun root ->
            let path =
              if is_glob && not (validate_glob_directory root) then None
              else
                match subpath with
                | None -> Some root
                | Some s -> resolve_scoped_workspace_path root s
            in
            match path with
            | Some joined ->
                Some
                  { e with
                    entry_path =
                      (if is_glob then Models.Fs_glob_pattern joined
                       else Models.Fs_path joined) }
            | None ->
                if Models.access_can_write e.entry_access then begin
                  clear_all := true;
                  None
                end
                else
                  Some
                    { e with
                      entry_path = Models.Fs_path root;
                      entry_access = Models.Access_deny })
          roots
  in
  let entries = List.concat_map expand_entry policy.fs_entries in
  if !clear_all then None else Some { policy with Models.fs_entries = entries }

let materialize_project_roots_with_roots roots policy =
  match try_materialize_project_roots_with_roots roots policy with
  | Some materialized -> materialized
  | None -> Models.fs_policy_restricted []

let materialize_project_roots ctx (policy : Models.file_system_sandbox_policy) =
  let roots =
    if ctx.Aux.ctx_workspace_roots = [] then [ ctx.Aux.ctx_cwd ]
    else ctx.Aux.ctx_workspace_roots
  in
  materialize_project_roots_with_roots roots policy

let try_materialize_project_roots ctx
    (policy : Models.file_system_sandbox_policy) =
  let roots =
    if ctx.Aux.ctx_workspace_roots = [] then [ ctx.Aux.ctx_cwd ]
    else ctx.Aux.ctx_workspace_roots
  in
  try_materialize_project_roots_with_roots roots policy

