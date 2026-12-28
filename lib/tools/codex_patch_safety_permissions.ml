(* Patch safety / write-permission derivation (tools side).
   Upstream: core/src/safety.rs (PatchSandboxRoute,
   PatchPolicyMatcher, assess_patch_safety,
   is_write_patch_constrained_to_writable_paths,
   patch_rejection_reason), core/src/tools/handlers/
   apply_patch.rs (file_paths_for_action,
   write_permissions_for_paths, ApplyPatchArgumentDiffConsumer,
   convert_apply_patch_hunks_to_protocol, pre/post tool-use
   payloads), protocol/src/permissions.rs
   (FileSystemSandboxPolicy constructors, resolved_entries,
   has_full_disk_write_access_with_context /
   has_write_narrowing_entries, has_configured_writable_roots),
   protocol/src/permissions/path_access.rs (PathAccessMatcher
   resolve_access / can_write_path / metadata_write_denial),
   protocol/src/permissions/local_aliases.rs
   (prepare_local_matching: on Linux the configured policy is
   borrowed unchanged; the macOS system-alias and
   case-alias normalization arms are platform-blocked here,
   registered in DIFFERENTIAL_SCAN_VERDICTS.md, never
   fake-pinned), protocol/src/models.rs (PermissionProfile
   constructors, FileSystemPermissions::from_read_write_
   path_uris / legacy_read_write_roots), sandboxing/src/
   manager.rs get_platform_sandbox (Linux: LinuxSeccomp
   always available) and policy_transforms
   normalize_additional_permissions_with_context.
   PathUri values travel as their file:// URI strings; the
   lexical model below is utils/path-uri (convention
   inference, segment containment with Windows ASCII
   case-insensitivity, encoded-separator fail-closed,
   parent anchor at the drive/UNC root).  Opaque fallback
   URIs (non-UTF8 native bytes) are not modeled: they fail
   closed through the convention/depth checks instead of
   containing themselves, registered as a residual.
   ococ reuse: none -- ococ lib/permission.ml is the
   opencode approval interaction, not codex filesystem
   policy matching; the entry/profile types are reused from
   codex_request_permissions.ml, which already transcribes
   the protocol wire shapes. *)

module Json = Codex_json
module Perms = Codex_request_permissions
module Patch = Codex_apply_patch
module Approval = Codex_approval_policy_objects

(* ---------- PathUri lexical model ---------- *)

type path_convention = Posix | Windows

let starts_with_prefix ~prefix s =
  let plen = String.length prefix in
  String.length s >= plen && String.sub s 0 plen = prefix

let uri_host uri =
  if not (starts_with_prefix ~prefix:"file://" uri) then None
  else
    let rest = String.sub uri 7 (String.length uri - 7) in
    match String.index_opt rest '/' with
    | Some 0 -> None
    | Some i -> Some (String.sub rest 0 i)
    | None -> if rest = "" then None else Some rest

let uri_path_part uri =
  if not (starts_with_prefix ~prefix:"file://" uri) then uri
  else
    let rest = String.sub uri 7 (String.length uri - 7) in
    match String.index_opt rest '/' with
    | Some i -> String.sub rest i (String.length rest - i)
    | None -> "/"

let uri_segments uri =
  String.split_on_char '/' (uri_path_part uri)
  |> List.filter (fun segment -> segment <> "")

let is_drive_segment segment =
  String.length segment = 2
  && segment.[1] = ':'
  && ((segment.[0] >= 'a' && segment.[0] <= 'z')
     || (segment.[0] >= 'A' && segment.[0] <= 'Z'))

let infer_path_convention uri =
  if not (starts_with_prefix ~prefix:"file://" uri) then None
  else if uri_host uri <> None then Some Windows
  else
    match uri_segments uri with
    | first :: _ when is_drive_segment first -> Some Windows
    | _ -> Some Posix

let percent_decode segment =
  let buf = Buffer.create (String.length segment) in
  let hex_value c =
    if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
    else if c >= 'a' && c <= 'f' then Some (Char.code c - Char.code 'a' + 10)
    else if c >= 'A' && c <= 'F' then Some (Char.code c - Char.code 'A' + 10)
    else None
  in
  let rec go i =
    if i < String.length segment then
      if
        segment.[i] = '%'
        && i + 2 < String.length segment
        && hex_value segment.[i + 1] <> None
        && hex_value segment.[i + 2] <> None
      then begin
        let hi = Option.get (hex_value segment.[i + 1]) in
        let lo = Option.get (hex_value segment.[i + 2]) in
        Buffer.add_char buf (Char.chr ((hi * 16) + lo));
        go (i + 3)
      end
      else begin
        Buffer.add_char buf segment.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

let contains_encoded_separator convention segment =
  let lower = String.lowercase_ascii segment in
  let rec find needle i =
    let nlen = String.length needle in
    i + nlen <= String.length lower
    && (String.sub lower i nlen = needle || find needle (i + 1))
  in
  find "%2f" 0 || (convention = Windows && find "%5c" 0)

(* containment_path_segments: None when a segment hides a
   native separator behind percent-encoding (fail closed). *)
let containment_segments uri =
  match infer_path_convention uri with
  | None -> None
  | Some convention ->
      let segments = uri_segments uri in
      if List.exists (contains_encoded_separator convention) segments then
        None
      else Some (List.map percent_decode segments)

let lexical_depth uri =
  Option.map List.length (containment_segments uri)

let uri_of_segments host segments =
  let authority = match host with Some host -> host | None -> "" in
  "file://" ^ authority ^ "/" ^ String.concat "/" segments

let uri_parent uri =
  match infer_path_convention uri with
  | None -> None
  | Some convention ->
      let anchor_depth = if convention = Windows then 1 else 0 in
      let segments = uri_segments uri in
      if List.length segments <= anchor_depth then None
      else
        let rec drop_last = function
          | [] -> []
          | [ _ ] -> []
          | head :: rest -> head :: drop_last rest
        in
        Some (uri_of_segments (uri_host uri) (drop_last segments))

let rec uri_ancestors uri =
  uri
  :: (match uri_parent uri with
     | Some parent -> uri_ancestors parent
     | None -> [])

let file_system_root_of_cwd cwd =
  match lexical_depth cwd with
  | None -> None
  | Some _ -> (
      match List.rev (uri_ancestors cwd) with
      | root :: _ -> Some root
      | [] -> None)

let uri_basename uri =
  match List.rev (uri_segments uri) with
  | last :: _ -> Some (percent_decode last)
  | [] -> None

let segment_equal convention a b =
  match convention with
  | Posix -> a = b
  | Windows -> String.lowercase_ascii a = String.lowercase_ascii b

let uri_starts_with uri base =
  if uri = base then true
  else if uri_host uri <> uri_host base then false
  else
    match (infer_path_convention uri, infer_path_convention base) with
    | Some convention, Some base_convention when convention = base_convention
      -> (
        match (containment_segments uri, containment_segments base) with
        | Some segments, Some base_segments ->
            let rec prefix segments base_segments =
              match (segments, base_segments) with
              | _, [] -> true
              | [], _ :: _ -> false
              | segment :: segments, base_segment :: base_segments ->
                  segment_equal convention segment base_segment
                  && prefix segments base_segments
            in
            prefix segments base_segments
        | _ -> false)
    | _ -> false

let split_native_segments convention path =
  let path =
    match convention with
    | Posix -> path
    | Windows -> String.map (fun c -> if c = '\\' then '/' else c) path
  in
  String.split_on_char '/' path

(* PathUri::join, lexical subset: relative append with ./..
   normalization that cannot escape the root anchor, absolute
   POSIX replacement, Windows root-relative keeps the drive. *)
let uri_join uri path =
  if String.contains path '\000' then Error path
  else if path = "" then Ok uri
  else
    match infer_path_convention uri with
    | None -> Error uri
    | Some convention ->
        let anchor_depth = if convention = Windows then 1 else 0 in
        let base_segments = uri_segments uri in
        let absolute_posix =
          convention = Posix && starts_with_prefix ~prefix:"/" path
        in
        let windows_root_relative =
          convention = Windows
          && String.length path >= 1
          && (path.[0] = '/' || path.[0] = '\\')
          && not
               (String.length path >= 2
               && (path.[1] = '/' || path.[1] = '\\'))
        in
        let initial =
          if absolute_posix then []
          else if windows_root_relative then
            match base_segments with first :: _ -> [ first ] | [] -> []
          else base_segments
        in
        let segments =
          List.fold_left
            (fun acc segment ->
              match segment with
              | "" | "." -> acc
              | ".." ->
                  if List.length acc > anchor_depth then
                    let rec drop_last = function
                      | [] -> []
                      | [ _ ] -> []
                      | head :: rest -> head :: drop_last rest
                    in
                    drop_last acc
                  else acc
              | segment -> acc @ [ segment ])
            initial
            (split_native_segments convention path)
        in
        Ok (uri_of_segments (uri_host uri) segments)

let uri_join_descendant uri path =
  match uri_join uri path with
  | Error _ as e -> e
  | Ok descendant ->
      let windows = infer_path_convention uri = Some Windows in
      if
        starts_with_prefix ~prefix:"/" path
        || (windows
           && (starts_with_prefix ~prefix:"\\" path
              || List.exists
                   (fun segment -> String.contains segment ':')
                   (split_native_segments Windows path)))
        || not (uri_starts_with descendant uri)
      then Error path
      else Ok descendant

(* to_abs_path on this (Linux/POSIX) host: foreign conventions
   are rejected, never projected onto a host path. *)
let uri_to_abs_path uri =
  match infer_path_convention uri with
  | Some Posix -> (
      match containment_segments uri with
      | Some segments -> Ok ("/" ^ String.concat "/" segments)
      | None -> Error uri)
  | _ -> Error uri

let uri_of_abs_path path = "file://" ^ path

(* ---------- FileSystemSandboxPolicy ---------- *)

type fs_sandbox_kind = Restricted | Unrestricted | External_sandbox

type fs_sandbox_policy = {
  kind : fs_sandbox_kind;
  glob_scan_max_depth : int option;
  entries : Perms.fs_entry list;
}

type policy_context = {
  cwd : string; (* PathUri *)
  workspace_roots : string list; (* PathUri list *)
  user_home_dir : string option;
  temporary_directories : string list option;
}

let local_context cwd =
  {
    cwd;
    workspace_roots = [ cwd ];
    user_home_dir = None;
    temporary_directories = None;
  }

let entry path access : Perms.fs_entry =
  { path; access; missing_path_behavior = None }

let skip_missing_entry path access : Perms.fs_entry =
  { path; access; missing_path_behavior = Some "skip" }

let special_entry value access = entry (Perms.Special value) access

let restricted_policy entries =
  { kind = Restricted; glob_scan_max_depth = None; entries }

let read_only_policy () =
  restricted_policy [ special_entry Perms.Root Perms.Read ]

let unrestricted_policy () =
  { kind = Unrestricted; glob_scan_max_depth = None; entries = [] }

let external_sandbox_policy () =
  { kind = External_sandbox; glob_scan_max_depth = None; entries = [] }

let protected_metadata_names = [ ".git"; ".agents"; ".codex"; ".aws" ]

let special_paths_share_target left right =
  match (left, right) with
  | Perms.Root, Perms.Root
  | Perms.Minimal, Perms.Minimal
  | Perms.Tmpdir, Perms.Tmpdir
  | Perms.Slash_tmp, Perms.Slash_tmp ->
      true
  | ( Perms.Project_roots { subpath = left },
      Perms.Project_roots { subpath = right } ) ->
      left = right
  | ( Perms.Unknown_special { path = left; subpath = left_subpath },
      Perms.Unknown_special { path = right; subpath = right_subpath } ) ->
      left = right && left_subpath = right_subpath
  | _ -> false

let special_path_matches_uri value uri =
  match value with
  | Perms.Root -> lexical_depth uri <> None && uri_parent uri = None
  | Perms.Slash_tmp ->
      infer_path_convention uri = Some Posix
      && lexical_depth uri = Some 1
      && uri_basename uri = Some "tmp"
  | _ -> false

let file_system_paths_share_target left right convention =
  match (left, right) with
  | Perms.Path left, Perms.Path right -> left = right
  | Perms.Special left, Perms.Special right ->
      special_paths_share_target left right
  | Perms.Path path, Perms.Special value
  | Perms.Special value, Perms.Path path ->
      infer_path_convention path = Some convention
      && special_path_matches_uri value path
  | Perms.Glob_pattern left, Perms.Glob_pattern right -> left = right
  | Perms.Glob_pattern _, _ | _, Perms.Glob_pattern _ -> false

let append_default_read_only_entry entries path =
  if
    List.exists
      (fun (existing : Perms.fs_entry) ->
        file_system_paths_share_target existing.path path Posix)
      entries
  then entries
  else entries @ [ skip_missing_entry path Perms.Read ]

let is_dir path =
  try (Unix.stat path).Unix.st_kind = Unix.S_DIR with _ -> false

let is_file path =
  try (Unix.stat path).Unix.st_kind = Unix.S_REG with _ -> false

let read_small_file path =
  try
    let channel = open_in_bin path in
    let contents = really_input_string channel (in_channel_length channel) in
    close_in channel;
    Some contents
  with _ -> None

(* default_read_only_subpaths_for_writable_root: existing
   top-level .git (dir, or pointer file plus its gitdir),
   .agents, .aws; .codex also when missing only for the
   workspace root itself (protect_missing_dot_codex). *)
let default_read_only_subpaths_for_writable_root root
    ~protect_missing_dot_codex =
  match uri_to_abs_path root with
  | Error _ -> []
  | Ok root_path ->
      let subpaths = ref [] in
      let push path =
        let uri = uri_of_abs_path path in
        if not (List.mem uri !subpaths) then subpaths := !subpaths @ [ uri ]
      in
      let git = root_path ^ "/.git" in
      if is_dir git || is_file git then begin
        if is_file git then
          (match read_small_file git with
          | Some contents ->
              let first_line =
                match String.split_on_char '\n' contents with
                | line :: _ -> String.trim line
                | [] -> ""
              in
              if starts_with_prefix ~prefix:"gitdir:" first_line then
                let gitdir =
                  String.trim
                    (String.sub first_line 7 (String.length first_line - 7))
                in
                if gitdir <> "" then
                  push
                    (if starts_with_prefix ~prefix:"/" gitdir then gitdir
                     else root_path ^ "/" ^ gitdir)
          | None -> ());
        push git
      end;
      let agents = root_path ^ "/.agents" in
      if is_dir agents then push agents;
      let codex = root_path ^ "/.codex" in
      if protect_missing_dot_codex || is_dir codex then push codex;
      let aws = root_path ^ "/.aws" in
      if is_dir aws then push aws;
      !subpaths

let workspace_write_template writable_roots ~exclude_tmpdir_env_var
    ~exclude_slash_tmp =
  let entries = [ special_entry Perms.Root Perms.Read ] in
  let entries =
    entries
    @ [
        special_entry (Perms.Project_roots { subpath = None }) Perms.Write;
      ]
  in
  let entries =
    if exclude_slash_tmp then entries
    else entries @ [ special_entry Perms.Slash_tmp Perms.Write ]
  in
  let entries =
    if exclude_tmpdir_env_var then entries
    else entries @ [ special_entry Perms.Tmpdir Perms.Write ]
  in
  let entries =
    entries
    @ List.map (fun root -> entry (Perms.Path root) Perms.Write) writable_roots
  in
  let entries =
    List.fold_left
      (fun entries name ->
        append_default_read_only_entry entries
          (Perms.Special (Perms.Project_roots { subpath = Some name })))
      entries protected_metadata_names
  in
  restricted_policy entries

let workspace_write_policy writable_roots ~exclude_tmpdir_env_var
    ~exclude_slash_tmp =
  let policy =
    workspace_write_template writable_roots ~exclude_tmpdir_env_var
      ~exclude_slash_tmp
  in
  let entries =
    List.fold_left
      (fun entries root ->
        List.fold_left
          (fun entries protected ->
            append_default_read_only_entry entries (Perms.Path protected))
          entries
          (default_read_only_subpaths_for_writable_root root
             ~protect_missing_dot_codex:false))
      policy.entries writable_roots
  in
  { policy with entries }

let resolved_entries policy context =
  let convention = infer_path_convention context.cwd in
  List.concat_map
    (fun (entry : Perms.fs_entry) ->
      let paths =
        match entry.path with
        | Perms.Path path -> [ path ]
        | Perms.Glob_pattern _ -> []
        | Perms.Special value -> (
            match value with
            | Perms.Root -> (
                match file_system_root_of_cwd context.cwd with
                | Some root -> [ root ]
                | None -> [])
            | Perms.Project_roots { subpath } ->
                List.filter_map
                  (fun root ->
                    match subpath with
                    | Some subpath -> (
                        match uri_join root subpath with
                        | Ok joined -> Some joined
                        | Error _ -> None)
                    | None -> Some root)
                  context.workspace_roots
            | Perms.Tmpdir -> (
                match context.temporary_directories with
                | Some dirs -> dirs
                | None -> [])
            | Perms.Slash_tmp when convention = Some Posix -> (
                match uri_join context.cwd "/tmp" with
                | Ok tmp -> [ tmp ]
                | Error _ -> [])
            | Perms.Slash_tmp | Perms.Minimal
            | Perms.Inherited_metadata _ | Perms.Unknown_special _ ->
                [])
      in
      paths
      |> List.filter (fun path -> infer_path_convention path = convention)
      |> List.map (fun path -> (path, entry.access)))
    policy.entries

let has_root_access policy predicate =
  policy.kind = Restricted
  && List.exists
       (fun (entry : Perms.fs_entry) ->
         entry.path = Perms.Special Perms.Root && predicate entry.access)
       policy.entries

let access_rank = function
  | Perms.Read -> 0
  | Perms.Write -> 1
  | Perms.Deny -> 2

let has_same_target_write_override policy (entry : Perms.fs_entry) convention =
  List.exists
    (fun (candidate : Perms.fs_entry) ->
      Perms.access_can_write candidate.access
      && access_rank candidate.access > access_rank entry.access
      && file_system_paths_share_target candidate.path entry.path convention)
    policy.entries

let has_write_narrowing_entries policy convention =
  policy.kind = Restricted
  && List.exists
       (fun (entry : Perms.fs_entry) ->
         if Perms.access_can_write entry.access then false
         else
           match entry.path with
           | Perms.Path _ ->
               not (has_same_target_write_override policy entry convention)
           | Perms.Glob_pattern _ -> true
           | Perms.Special value -> (
               match value with
               | Perms.Root -> entry.access = Perms.Deny
               | Perms.Slash_tmp when convention = Windows -> false
               | Perms.Inherited_metadata _ -> true
               | Perms.Minimal | Perms.Unknown_special _ -> false
               | _ ->
                   not
                     (has_same_target_write_override policy entry convention)))
       policy.entries

let has_full_disk_write_access_for_convention policy convention =
  match policy.kind with
  | Unrestricted | External_sandbox -> true
  | Restricted -> (
      match convention with
      | Some convention ->
          has_root_access policy Perms.access_can_write
          && not (has_write_narrowing_entries policy convention)
      | None -> false)

let has_full_disk_write_access policy context =
  has_full_disk_write_access_for_convention policy
    (infer_path_convention context.cwd)

(* PathAccessMatcher *)
let resolve_access policy context path =
  match policy.kind with
  | Unrestricted | External_sandbox -> Perms.Write
  | Restricted ->
      let convention = infer_path_convention context.cwd in
      if
        convention = None
        || infer_path_convention path <> convention
        || lexical_depth path = None
        || lexical_depth context.cwd = None
      then Perms.Deny
      else
        let entries =
          List.map
            (fun (root, access) -> (root, access, lexical_depth root))
            (resolved_entries policy context)
        in
        let has_ambiguous_root =
          List.exists (fun (_, _, depth) -> depth = None) entries
        in
        if has_ambiguous_root then Perms.Deny
        else
          let best =
            List.fold_left
              (fun best (root, access, depth) ->
                match depth with
                | Some depth when uri_starts_with path root -> (
                    match best with
                    | Some (best_depth, best_access)
                      when best_depth > depth
                           || (best_depth = depth
                              && access_rank best_access
                                 >= access_rank access) ->
                        best
                    | _ -> Some (depth, access))
                | _ -> best)
              None entries
          in
          (match best with Some (_, access) -> access | None -> Perms.Deny)

let writable_roots policy context =
  resolved_entries policy context
  |> List.filter (fun (_, access) -> Perms.access_can_write access)
  |> List.map fst

let metadata_write_denial policy context path =
  if policy.kind <> Restricted then None
  else
    let roots = writable_roots policy context in
    let protected =
      List.concat_map
        (fun root ->
          List.filter_map
            (fun name ->
              match uri_join_descendant root name with
              | Ok protected -> Some (protected, name)
              | Error _ -> None)
            protected_metadata_names)
        roots
    in
    match
      List.find_opt (fun (root, _) -> uri_starts_with path root) protected
    with
    | None -> None
    | Some (protected_root, name) ->
        if
          List.exists
            (fun root ->
              uri_starts_with path root
              && uri_starts_with root protected_root)
            roots
        then None
        else Some name

let can_write_path policy context path =
  Perms.access_can_write (resolve_access policy context path)
  && (has_full_disk_write_access policy context
     || metadata_write_denial policy context path = None)

let has_configured_writable_roots policy context =
  (not (has_full_disk_write_access policy context))
  && List.exists
       (fun (path, access) ->
         Perms.access_can_write access && can_write_path policy context path)
       (resolved_entries policy context)

(* ---------- PermissionProfile ---------- *)

type network_policy = Network_restricted | Network_enabled

type permission_profile =
  | Managed of { file_system : fs_sandbox_policy; network : network_policy }
  | Disabled_profile
  | External_profile of { network : network_policy }

let profile_read_only () =
  Managed { file_system = read_only_policy (); network = Network_restricted }

let profile_workspace_write_with writable_roots network
    ~exclude_tmpdir_env_var ~exclude_slash_tmp =
  Managed
    {
      file_system =
        workspace_write_policy writable_roots ~exclude_tmpdir_env_var
          ~exclude_slash_tmp;
      network;
    }

let profile_workspace_write () =
  profile_workspace_write_with [] Network_restricted
    ~exclude_tmpdir_env_var:false ~exclude_slash_tmp:false

let profile_from_runtime_permissions file_system network =
  match file_system.kind with
  | External_sandbox -> External_profile { network }
  | Restricted | Unrestricted -> Managed { file_system; network }

let profile_file_system_policy = function
  | Managed { file_system; _ } -> file_system
  | Disabled_profile -> unrestricted_policy ()
  | External_profile _ -> external_sandbox_policy ()

(* ---------- safety.rs ---------- *)

type windows_sandbox_level = Windows_disabled | Windows_restricted_token

type patch_sandbox_route =
  | Executor_managed
  | Platform of windows_sandbox_level

type patch_policy_matcher = {
  configured_policy : fs_sandbox_policy;
  context : policy_context;
  sandbox_route : patch_sandbox_route;
}

(* prepare_matching: ExecutorManaged matches the configured
   policy lexically; Platform prepares local matching, which
   on Linux borrows the policy unchanged (macOS alias
   normalization is platform-blocked, see header). *)
let prepare_matching route configured_policy context =
  Ok { configured_policy; context; sandbox_route = route }

let matcher_can_write_path matcher path =
  Ok (can_write_path matcher.configured_policy matcher.context path)

type patch_change =
  | Change_add
  | Change_delete
  | Change_update of { move_path : string option }

type patch_action = { changes : (string * patch_change) list }

let action_is_empty action = action.changes = []

let make_add_action path = { changes = [ (path, Change_add) ] }

let is_write_patch_constrained_to_writable_paths action matcher =
  if has_full_disk_write_access matcher.configured_policy matcher.context then
    Ok true
  else
    let rec go = function
      | [] -> Ok true
      | (path, change) :: rest -> (
          match matcher_can_write_path matcher path with
          | Error _ as e -> e
          | Ok false -> Ok false
          | Ok true -> (
              match change with
              | Change_update { move_path = Some dest } -> (
                  match matcher_can_write_path matcher dest with
                  | Error _ as e -> e
                  | Ok false -> Ok false
                  | Ok true -> go rest)
              | _ -> go rest))
    in
    go action.changes

let patch_rejected_outside_project_reason =
  "writing outside of the project; rejected by user approval settings"

let patch_rejected_read_only_reason =
  "writing is blocked by read-only sandbox; rejected by user approval settings"

let patch_rejection_reason profile policy context =
  let has_no_writable_roots =
    not (has_configured_writable_roots policy context)
  in
  match profile with
  | Managed _
    when (not (has_full_disk_write_access policy context))
         && has_no_writable_roots ->
      patch_rejected_read_only_reason
  | Managed _ | Disabled_profile | External_profile _ ->
      patch_rejected_outside_project_reason

type safety_check = Auto_approve | Ask_user | Reject of string

(* get_platform_sandbox on Linux is always LinuxSeccomp,
   regardless of the Windows level; the Windows arm (level
   gates availability) and macOS seatbelt are not this host. *)
let platform_sandbox_available _windows_sandbox_enabled = true

let assess_patch_safety action policy profile matcher =
  if action_is_empty action then Ok (Reject "empty patch")
  else
    match policy with
    | Approval.Ask_unless_trusted -> Ok Ask_user
    | Approval.Ask_never | Approval.Ask_on_request | Approval.Ask_granular _
      -> (
        let rejects_sandbox_approval =
          match policy with
          | Approval.Ask_never -> true
          | Approval.Ask_granular { allows_sandbox_approval } ->
              not allows_sandbox_approval
          | _ -> false
        in
        let sandbox_available =
          match matcher.sandbox_route with
          | Executor_managed -> true
          | Platform level ->
              platform_sandbox_available (level <> Windows_disabled)
        in
        match is_write_patch_constrained_to_writable_paths action matcher with
        | Error _ as e -> e
        | Ok constrained ->
            if
              constrained
              && (match profile with
                 | Disabled_profile | External_profile _ -> true
                 | Managed _ -> sandbox_available)
            then Ok Auto_approve
            else if rejects_sandbox_approval then
              Ok
                (Reject
                   (patch_rejection_reason profile matcher.configured_policy
                      matcher.context))
            else Ok Ask_user)

(* ---------- handlers/apply_patch.rs ---------- *)

let file_paths_for_action action =
  List.concat_map
    (fun (path, change) ->
      path
      ::
      (match change with
      | Change_update { move_path = Some dest } -> [ dest ]
      | _ -> []))
    action.changes

let profile_from_read_write_path_uris ~read ~write : Perms.profile =
  let entries =
    (match read with
    | Some paths ->
        List.map (fun path -> entry (Perms.Path path) Perms.Read) paths
    | None -> [])
    @
    match write with
    | Some paths ->
        List.map (fun path -> entry (Perms.Path path) Perms.Write) paths
    | None -> []
  in
  {
    network = None;
    file_system = Some { entries; glob_scan_max_depth = None };
  }

(* LegacyReadWriteRoots: read/write are None when empty. *)
let legacy_read_write_roots (profile : Perms.profile) =
  match profile.file_system with
  | None -> Some (None, None)
  | Some fs ->
      if fs.glob_scan_max_depth <> None then None
      else
        let rec go read write = function
          | [] ->
              Some
                ( (if read = [] then None else Some (List.rev read)),
                  if write = [] then None else Some (List.rev write) )
          | (entry : Perms.fs_entry) :: rest -> (
              match entry.path with
              | Perms.Path path -> (
                  match uri_to_abs_path path with
                  | Error _ -> None
                  | Ok abs -> (
                      match entry.access with
                      | Perms.Read -> go (abs :: read) write rest
                      | Perms.Write -> go read (abs :: write) rest
                      | Perms.Deny -> None))
              | _ -> None)
        in
        go [] [] fs.entries

let normalize_additional_permissions_with_context profile context =
  match Perms.normalize_additional_permissions profile with
  | Error _ as e -> e
  | Ok normalized -> (
      match normalized.file_system with
      | None -> Ok normalized
      | Some fs ->
          let rec check = function
            | [] -> Ok normalized
            | (entry : Perms.fs_entry) :: rest -> (
                match entry.path with
                | Perms.Path path ->
                    if
                      infer_path_convention path = None
                      || infer_path_convention path
                         <> infer_path_convention context.cwd
                      || (match uri_join path "." with
                         | Ok _ -> false
                         | Error _ -> true)
                    then
                      Error
                        (Printf.sprintf
                           "permission path `%s` does not match executor \
                            cwd `%s`"
                           path context.cwd)
                    else check rest
                | _ -> check rest)
          in
          check fs.entries)

let write_permissions_for_paths file_paths matcher =
  let rec go write_paths = function
    | [] -> Ok write_paths
    | path :: rest -> (
        (* Skip already-writable targets before deriving parent
           permissions: a writable directory must not grant its
           parent. *)
        match matcher_can_write_path matcher path with
        | Error _ as e -> e
        | Ok true -> go write_paths rest
        | Ok false ->
            let parent =
              match uri_parent path with
              | Some parent -> parent
              | None -> (
                  match matcher.sandbox_route with
                  | Platform _ -> (
                      match uri_to_abs_path path with
                      | Ok abs -> (
                          match
                            let dir = Filename.dirname abs in
                            if dir = abs then None else Some dir
                          with
                          | Some dir -> uri_of_abs_path dir
                          | None -> path)
                      | Error _ -> path)
                  | Executor_managed -> path)
            in
            (match matcher_can_write_path matcher parent with
            | Error _ as e -> e
            | Ok true -> go write_paths rest
            | Ok false -> go (parent :: write_paths) rest))
  in
  match go [] file_paths with
  | Error _ as e -> e
  | Ok write_paths ->
      let write_paths =
        List.sort_uniq String.compare write_paths
      in
      if write_paths = [] then Ok None
      else
        let permissions =
          profile_from_read_write_path_uris ~read:(Some [])
            ~write:(Some write_paths)
        in
        Ok
          (match matcher.sandbox_route with
          | Platform _ -> (
              match Perms.normalize_additional_permissions permissions with
              | Ok normalized -> Some normalized
              | Error _ -> None)
          | Executor_managed -> (
              match
                normalize_additional_permissions_with_context permissions
                  matcher.context
              with
              | Ok normalized -> Some normalized
              | Error _ -> None))

(* convert_apply_patch_hunks_to_protocol: the key is the hunk
   source path, never the move destination. *)
type protocol_file_change =
  | File_add of { content : string }
  | File_delete of { content : string }
  | File_update of { unified_diff : string; move_path : string option }

let hunk_source_path = function
  | Patch.Add_file { path; _ } -> path
  | Patch.Delete_file { path } -> path
  | Patch.Update_file { path; _ } -> path

let convert_hunks_to_protocol hunks =
  List.map
    (fun hunk ->
      let change =
        match hunk with
        | Patch.Add_file { contents; _ } -> File_add { content = contents }
        | Patch.Delete_file _ -> File_delete { content = "" }
        | Patch.Update_file { chunks; move_path; _ } ->
            File_update
              {
                unified_diff = Patch.format_update_chunks_for_progress chunks;
                move_path;
              }
      in
      (hunk_source_path hunk, change))
    hunks

(* ApplyPatchArgumentDiffConsumer: 500ms buffer; the clock and
   environment resolution are injected effects (mock IO), the
   buffering/pending semantics are upstream. *)
let argument_diff_buffer_interval_ms = 500

type patch_apply_updated_event = {
  environment_cwd : (string * string) option;
  call_id : string;
  changes : (string * protocol_file_change) list;
}

type diff_consumer = {
  parser : Patch.streaming_parser;
  mutable last_sent_at_ms : int option;
  mutable pending : patch_apply_updated_event option;
}

let create_diff_consumer () =
  {
    parser = Patch.create_streaming_parser ();
    last_sent_at_ms = None;
    pending = None;
  }

let diff_consumer_push_delta consumer ~now_ms ~resolve_env call_id delta =
  match Patch.push_delta consumer.parser delta with
  | Error _ -> None
  | Ok [] -> None
  | Ok hunks ->
      let event =
        {
          environment_cwd = resolve_env consumer.parser.environment_id;
          call_id;
          changes = convert_hunks_to_protocol hunks;
        }
      in
      (match consumer.last_sent_at_ms with
      | Some last_sent_at
        when now_ms - last_sent_at < argument_diff_buffer_interval_ms ->
          consumer.pending <- Some event;
          None
      | _ ->
          consumer.pending <- None;
          consumer.last_sent_at_ms <- Some now_ms;
          Some event)

let diff_consumer_finish consumer ~now_ms =
  match Patch.finish consumer.parser with
  | Error err ->
      Error
        (Patch.apply_patch_parse_error_message
           (Patch.parse_error_to_string err))
  | Ok _ ->
      let event = consumer.pending in
      consumer.pending <- None;
      if event <> None then consumer.last_sent_at_ms <- Some now_ms;
      Ok event

(* consume_diff gate: streaming events feature off means no
   events at all, and the parser is not fed. *)
let diff_consumer_consume consumer ~streaming_events_enabled ~now_ms
    ~resolve_env call_id delta =
  if not streaming_events_enabled then None
  else diff_consumer_push_delta consumer ~now_ms ~resolve_env call_id delta

(* Hook payloads: only a freeform (custom) payload carries the
   patch text as the command-shaped hook input. *)
type tool_payload = Custom_payload of string | Other_payload

let apply_patch_hook_tool_name = "apply_patch"

let apply_patch_payload_command = function
  | Custom_payload input -> Some input
  | Other_payload -> None

type pre_tool_use_payload = {
  pre_tool_name : string;
  pre_tool_input : Json.t;
}

let pre_tool_use_payload payload =
  Option.map
    (fun command ->
      {
        pre_tool_name = apply_patch_hook_tool_name;
        pre_tool_input = Json.Object [ ("command", Json.String command) ];
      })
    (apply_patch_payload_command payload)

type post_tool_use_payload = {
  post_tool_cwd : string option;
  post_tool_name : string;
  post_tool_use_id : string;
  post_parent_tool_use_id : string option;
  post_tool_input : Json.t;
  post_tool_response : Json.t;
}

let post_tool_use_payload ~call_id payload ~tool_response ~tool_cwd =
  match (tool_response, apply_patch_payload_command payload) with
  | Some response, Some command ->
      Some
        {
          post_tool_cwd = tool_cwd;
          post_tool_name = apply_patch_hook_tool_name;
          post_tool_use_id = call_id;
          post_parent_tool_use_id = None;
          post_tool_input =
            Json.Object [ ("command", Json.String command) ];
          post_tool_response = response;
        }
  | _ -> None
