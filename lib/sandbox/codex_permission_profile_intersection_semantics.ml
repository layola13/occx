(* Completeness deepening round 10: launch/profile recheck
   (2026-12-24).

   Launch/profile census at b16bc685 vs upstream 52baeae:
   sandboxing/src/launch.rs is deepened (round 2 launch/profile
   module + launch core), protocol/src/permissions.rs entry
   algebra / resolution / target semantics are deepened
   (rounds 2/5), and sandboxing policy_transforms intersection
   (intersect_permission_profiles_with_context) is executable --
   but protocol/src/permission_profile_intersection.rs (644
   lines), the already-effective profile intersection the
   launch/resume path consumes, had no body at all in occx
   (no intersect_effective_permission_profiles anywhere).
   This module transcribes it semantic 1:1 under upstream
   names: PermissionIntersectionError (Display wordings),
   intersect_effective_permission_profiles (external refusal,
   cwd/entry materialization gates, network AND, Disabled and
   equal/unrestricted fast paths, shared :minimal defaults,
   inherited-metadata boundaries, :tmpdir common-temp arms,
   deny matchers, :slash_tmp binding, metadata-link source
   collection, non-metadata optional refusal, legacy
   resolve_for_enforcement grants on non-metadata-link
   platforms, path sort/dedup, deny sort, glob-depth merge,
   per-path effective-access intersection with inherited-read
   demotion, metadata boundary retention, Linux metadata-link
   escape refusal, keep-tmp / skip / retained-write rules,
   root-path rebinding, skip-missing metadata entries,
   slash-tmp rebind, shared-defaults / common-temp /
   boundary tail order), bind_slash_tmp, is_metadata_name,
   normalize_policy (platform-defaults refusal, macOS mutable
   alias arm, metadata-symlink literal arm, canonicalize vs
   physical_path choice, symlinked-restriction refusal, glob
   and special arms), entry_path, slash_tmp_root,
   physical_path, effective_access, intersect_access.

   Entries/policies/probe reuse round 5's resolution semantics
   (skip_missing entry shape, host_probe with real Linux
   local_probe); filesystem probes (exists / is_symlink /
   canonicalize / canonicalize_preserving_symlinks /
   normalize_system_aliases) enter through that probe at the
   upstream call boundary, and resolve_for_enforcement through
   [intersection_ops] (its readable/writable roots are the
   enforcement plan shape).  macOS/Windows arms are platform
   decision tables on probe.platform and remain unverified on
   this Linux host (platform_verified = false).  ococ overlap
   registered only: no ococ permission-profile algebra. *)

let platform_verified = false

module I = Codex_sandbox_integrity
module L = Codex_sandbox_launch
module P = Codex_permission_profile
module R = Codex_permission_profile_resolution_semantics

type access = I.file_system_access_mode
type entry = R.entry
type policy = R.policy

(* PermissionProfile with the skip-missing entry shape the
   intersection needs (round 5 entry); Managed carries the
   file-system policy projection directly. *)
type permission_profile =
  | Managed of { policy : policy; network : P.network_sandbox_policy }
  | Disabled
  | External of { network : P.network_sandbox_policy }

let file_system_sandbox_policy profile =
  match profile with
  | Managed { policy; _ } -> policy
  | Disabled -> R.unrestricted_policy
  | External _ -> R.external_sandbox_policy

let network_sandbox_policy profile =
  match profile with
  | Managed { network; _ } | External { network } -> network
  | Disabled -> P.Network_enabled

(* PermissionProfile::from_runtime_permissions: external kind
   is External, everything else Managed (unrestricted stays
   Managed-unrestricted; only enforcement-disabled makes
   Disabled, which this constructor does not pass). *)
let from_runtime_permissions policy network =
  match policy.R.kind with
  | P.Fs_external_sandbox -> External { network }
  | P.Fs_restricted | P.Fs_unrestricted -> Managed { policy; network }

type permission_intersection_error =
  | External_sandbox
  | Platform_defaults
  | Unsupported_path of string

let permission_intersection_error_display = function
  | External_sandbox ->
      "externally enforced filesystem permissions cannot be intersected \
       safely"
  | Platform_defaults ->
      "platform-default filesystem permissions cannot be intersected safely"
  | Unsupported_path message ->
      Printf.sprintf "unsupported permission path: %s" message

exception Intersection_error of permission_intersection_error

let unsupported message = raise (Intersection_error (Unsupported_path message))

(* resolve_for_enforcement plan shape: readable roots +
   writable roots (root + read-only subpaths). *)
type enforcement_plan = {
  readable_roots : string list;
  writable_roots : R.writable_root list;
}

type intersection_ops = {
  probe : R.host_probe;
  resolve_for_enforcement :
    policy -> string -> (enforcement_plan, string) result;
}

let default_intersection_ops =
  { probe = R.local_probe;
    resolve_for_enforcement =
      (fun policy cwd ->
        Ok
          { readable_roots = [];
            writable_roots =
              R.get_writable_roots_with_cwd_impl R.local_probe policy cwd
                R.Native }) }

let metadata_links probe =
  probe.R.platform = R.Linux || probe.R.platform = R.Macos

let on_linux probe = probe.R.platform = R.Linux
let on_macos probe = probe.R.platform = R.Macos
let on_unix probe = probe.R.platform <> R.Windows

let can_read = R.can_read
let can_write = R.can_write

let context_of probe cwd : R.context =
  { cwd;
    workspace_roots = [ cwd ];
    user_home_dir = probe.R.home_dir;
    temporary_directories = Some (R.local_temporary_directories probe) }

(* AbsolutePathBuf::from_absolute_path_checked. *)
let from_absolute_path_checked path =
  if R.is_absolute_path path then Ok path
  else Error (Printf.sprintf "path is not absolute: %s" path)

(* PathUri::to_abs_path on a literal path entry: absolute only. *)
let to_abs_path path =
  if R.is_absolute_path path then Ok path
  else Error (Printf.sprintf "path is not absolute: %s" path)

let project_roots_glob_pattern_prefix = "codex-project-roots://"

let project_roots_glob_pattern subpath =
  project_roots_glob_pattern_prefix ^ subpath

(* FileSystemSpecialPath Debug rendering for UnsupportedPath. *)
let special_debug = function
  | L.Root -> "Root"
  | L.Project_roots subpath ->
      Printf.sprintf "ProjectRoots { subpath: %s }"
        (match subpath with
         | None -> "None"
         | Some subpath -> Printf.sprintf "Some(%S)" subpath)
  | L.Tmpdir -> "Tmpdir"
  | L.Slash_tmp -> "SlashTmp"
  | L.Minimal -> "Minimal"
  | L.Inherited_metadata source ->
      Printf.sprintf "InheritedMetadata { source: %S }" source
  | L.Unknown_special name -> name

(* include_platform_defaults (permissions.rs): restricted, not
   full-disk-read, with a readable :minimal entry. *)
let include_platform_defaults probe policy =
  (not
     (R.has_full_disk_read_access_for_convention policy
        (R.infer_path_convention "/")))
  && policy.R.kind = P.Fs_restricted
  && List.exists
       (fun e ->
         match e.R.path with
         | L.Fs_special L.Minimal -> can_read e.R.access
         | _ -> false)
       policy.R.entries
  |> fun result -> ignore probe; result

let has_full_disk_read_access policy =
  R.has_full_disk_read_access_for_convention policy
    (R.infer_path_convention "/")

(* can_read_local_path_with_cwd / can_write_local_path_with_cwd:
   resolve_access over the local context; the write arm keeps
   upstream's inherited-metadata enforcement gate. *)
let can_read_local_path_with_cwd probe policy path cwd =
  R.can_read_path policy path (context_of probe cwd)

let is_path_writable (root : R.writable_root) path =
  R.path_starts_with path root.root
  && not
       (List.exists
          (fun subpath -> R.path_starts_with path subpath)
          root.read_only_subpaths)

let can_write_local_path_with_cwd ops policy path cwd =
  let inherited =
    List.exists
      (fun e -> R.inherited_metadata_source e <> None)
      policy.R.entries
  in
  if
    inherited
    && not
         (match ops.resolve_for_enforcement policy cwd with
          | Ok plan ->
              List.exists
                (fun root -> is_path_writable root path)
                plan.writable_roots
          | Error _ -> false)
  then false
  else R.can_write_path policy path (context_of ops.probe cwd)

(* ReadDenyMatcher::try_new_for_local_paths: None without
   denied-read restrictions, ReturnError preparation. *)
let try_new_for_local_paths probe policy cwd =
  let has_denials =
    policy.R.kind = P.Fs_restricted
    && List.exists
         (fun e ->
           e.R.access = I.Deny && R.inherited_metadata_source e = None)
         policy.R.entries
  in
  if not has_denials then Ok None
  else if not (R.is_absolute_path cwd) then
    Error (Printf.sprintf "invalid read-deny cwd: path is not absolute: %s" cwd)
  else
    match
      R.prepare_deny_read_matcher policy (context_of probe cwd) R.Return_error
    with
    | Error err -> Error err
    | Ok prepared ->
        Ok
          (Some
             { R.native_cwd = Some cwd;
               matcher_home = probe.R.home_dir;
               matcher_temp_dirs = R.local_temporary_directories probe;
               prepared })

let is_metadata_name path =
  match R.basename path with
  | Some name -> R.is_protected_metadata_name name
  | None -> false

let bind_slash_tmp entries symbolic literal =
  List.map
    (fun e -> if e.R.path = symbolic then { e with R.path = literal } else e)
    entries

(* physical_path: first canonicalizable ancestor + literal
   suffix; error is the path display. *)
let physical_path probe path =
  let rec go = function
    | [] -> Error (Unsupported_path path)
    | ancestor :: rest -> (
        match probe.R.canonicalize ancestor with
        | Ok physical -> (
            match R.strip_prefix_path path ancestor with
            | Some suffix ->
                Ok
                  (if suffix = "" then physical
                   else R.join_path physical suffix)
            | None -> go rest)
        | Error _ -> go rest)
  in
  go (R.ancestors path)

let slash_tmp_root probe =
  match from_absolute_path_checked "/tmp" with
  | Error err -> Error (Unsupported_path err)
  | Ok tmp -> physical_path probe tmp

let entry_path entry cwd =
  match entry.R.path with
  | L.Fs_path path -> (
      match to_abs_path path with
      | Ok path -> Ok (Some path)
      | Error err -> Error (Unsupported_path err))
  | L.Fs_special L.Root -> (
      match List.rev (R.ancestors cwd) with
      | root :: _ when R.is_absolute_path root -> Ok (Some root)
      | _ -> Error (Unsupported_path cwd))
  | L.Fs_special (L.Tmpdir | L.Slash_tmp) -> Ok None
  | L.Fs_special value -> Error (Unsupported_path (special_debug value))
  | L.Fs_glob _ -> Ok None

let normalize_policy probe policy =
  if include_platform_defaults probe policy then Error Platform_defaults
  else
    let rec go acc = function
      | [] -> Ok { policy with R.entries = List.rev acc }
      | entry :: rest -> (
          match entry.R.path with
          | L.Fs_path raw -> (
              match to_abs_path raw with
              | Error err -> Error (Unsupported_path err)
              | Ok path ->
                  (* Seatbelt validates mutable write aliases on
                     the execution host. *)
                  if on_macos probe && can_write entry.R.access then
                    match probe.R.normalize_system_aliases path with
                    | Error err -> Error (Unsupported_path err)
                    | Ok normalized ->
                        go
                          ({ entry with R.path = L.Fs_path normalized } :: acc)
                          rest
                  else if
                    (* Keep metadata symlinks literal for launch.
                       Reject mutable aliases in their parent. *)
                    entry.R.access = I.Read
                    && metadata_links probe
                    && is_metadata_name path
                    && probe.R.is_symlink path
                    &&
                    match R.parent_path path with
                    | Some parent -> (
                        match probe.R.canonicalize parent with
                        | Ok physical ->
                            probe.R.canonicalize_preserving_symlinks parent
                            = Ok physical
                            && R.basename path <> None
                        | Error _ -> false)
                    | None -> false
                  then
                    let parent =
                      match R.parent_path path with
                      | Some parent -> parent
                      | None -> path
                    in
                    let physical =
                      match probe.R.canonicalize parent with
                      | Ok physical -> physical
                      | Error _ -> parent
                    in
                    let name =
                      match R.basename path with
                      | Some name -> name
                      | None -> ""
                    in
                    go
                      ({ entry with
                         R.path = L.Fs_path (R.join_path physical name) }
                      :: acc)
                      rest
                  else
                    let try_exists =
                      match probe.R.symlink_metadata_error path with
                      | None -> Ok true
                      | Some "NotFound" -> Ok false
                      | Some err -> Error err
                    in
                    let physical_result =
                      if
                        can_write entry.R.access
                        || (entry.R.access = I.Read
                            && (not (R.skips_missing_path entry))
                            && try_exists <> Ok false)
                      then
                        match probe.R.canonicalize path with
                        | Ok physical -> Ok physical
                        | Error err ->
                            Error
                              (Unsupported_path
                                 (Printf.sprintf "%s: %s" path err))
                      else physical_path probe path
                    in
                    match physical_result with
                    | Error err -> Error err
                    | Ok physical ->
                        let logical =
                          List.find_map
                            (fun ancestor ->
                              if probe.R.symlink_metadata_error ancestor <> None
                              then None
                              else
                                match
                                  probe.R.canonicalize_preserving_symlinks
                                    ancestor
                                with
                                | Error _ -> None
                                | Ok preserved -> (
                                    match R.strip_prefix_path path ancestor with
                                    | None -> None
                                    | Some suffix ->
                                        if R.is_absolute_path preserved then
                                          Some
                                            (if suffix = "" then preserved
                                             else R.join_path preserved suffix)
                                        else None))
                            (R.ancestors path)
                        in
                        if
                          (not (can_write entry.R.access))
                          && logical <> Some physical
                        then
                          Error
                            (Unsupported_path
                               (Printf.sprintf "symlinked restriction: %s"
                                  path))
                        else
                          go
                            ({ entry with R.path = L.Fs_path physical } :: acc)
                            rest)
          | L.Fs_glob pattern
            when entry.R.access <> I.Deny || R.skips_missing_path entry ->
              Error
                (Unsupported_path
                   (Printf.sprintf "glob permissions: %s" pattern))
          | L.Fs_glob _ -> go (entry :: acc) rest
          | L.Fs_special (L.Root | L.Tmpdir) -> go (entry :: acc) rest
          | L.Fs_special L.Slash_tmp ->
              if on_unix probe && not (can_write entry.R.access) then
                match slash_tmp_root probe with
                | Error err -> Error err
                | Ok root ->
                    go ({ entry with R.path = L.Fs_path root } :: acc) rest
              else go (entry :: acc) rest
          | L.Fs_special L.Minimal -> Error Platform_defaults
          | L.Fs_special value ->
              Error (Unsupported_path (special_debug value)))
    in
    go [] policy.R.entries

let effective_access probe policy denies path cwd =
  if
    match denies with
    | Some matcher -> R.is_local_path_read_denied matcher path
    | None -> false
  then I.Deny
  else if
    can_write_local_path_with_cwd
      { probe; resolve_for_enforcement = default_intersection_ops.resolve_for_enforcement }
      policy path cwd
  then I.Write
  else if can_read_local_path_with_cwd probe policy path cwd then I.Read
  else I.Deny

let intersect_access left right =
  match (left, right) with
  | I.Deny, _ | _, I.Deny -> I.Deny
  | I.Write, I.Write -> I.Write
  | (I.Read | I.Write), _ -> I.Read

(* ============================================================ *)
(* intersect_effective_permission_profiles                      *)
(* ============================================================ *)

let intersect_effective_permission_profiles ops authority requested cwd =
  let probe = ops.probe in
  try
    (match (authority, requested) with
     | External _, _ | _, External _ ->
         raise (Intersection_error External_sandbox)
     | _ -> ());
    (match from_absolute_path_checked cwd with
     | Ok _ -> ()
     | Error err -> unsupported err);
    List.iter
      (fun profile ->
        List.iter
          (fun entry ->
            match entry.R.path with
            | L.Fs_path path -> (
                match to_abs_path path with
                | Ok _ -> ()
                | Error err -> unsupported err)
            | L.Fs_special (L.Project_roots _) ->
                unsupported "workspace permissions must already be materialized"
            | L.Fs_glob pattern
              when R.starts_with (project_roots_glob_pattern "") pattern ->
                unsupported pattern
            | L.Fs_glob _ | L.Fs_special _ -> ())
          (file_system_sandbox_policy profile).R.entries)
      [ authority; requested ];
    let authority_policy = ref (file_system_sandbox_policy authority) in
    let requested_policy = ref (file_system_sandbox_policy requested) in
    let root_path = L.Fs_special L.Root in
    let network =
      if
        P.network_is_enabled (network_sandbox_policy authority)
        && P.network_is_enabled (network_sandbox_policy requested)
      then P.Network_enabled
      else P.Network_restricted
    in
    let early =
      match (authority, requested) with
      | Disabled, Disabled -> Some Disabled
      | _ ->
          if !authority_policy = !requested_policy then
            Some (from_runtime_permissions !authority_policy network)
          else if !authority_policy.R.kind = P.Fs_unrestricted then
            Some (from_runtime_permissions !requested_policy network)
          else if !requested_policy.R.kind = P.Fs_unrestricted then
            Some (from_runtime_permissions !authority_policy network)
          else None
    in
    match early with
    | Some profile -> Ok profile
    | None ->
        (* Intersect common defaults but keep either side's
           no-write restrictions. *)
        let minimal = R.entry_new (L.Fs_special L.Minimal) I.Read in
        let shared_defaults =
          List.mem minimal !authority_policy.R.entries
          && List.mem minimal !requested_policy.R.entries
        in
        let boundaries = ref [] in
        let retain_boundaries policy =
          { policy with
            R.entries =
              List.filter
                (fun e ->
                  match R.inherited_metadata_source e with
                  | Some source ->
                      if not (List.mem source !boundaries) then
                        boundaries := !boundaries @ [ source ];
                      false
                  | None -> (not shared_defaults) || e <> minimal)
                policy.R.entries }
        in
        authority_policy := retain_boundaries !authority_policy;
        requested_policy := retain_boundaries !requested_policy;
        (match normalize_policy probe !authority_policy with
         | Ok policy -> authority_policy := policy
         | Error err -> raise (Intersection_error err));
        (match normalize_policy probe !requested_policy with
         | Ok policy -> requested_policy := policy
         | Error err -> raise (Intersection_error err));
        let tmpdir = L.Fs_special L.Tmpdir in
        let temp_entries policy =
          List.filter (fun e -> e.R.path = tmpdir) policy.R.entries
        in
        let common_temp =
          match
            (temp_entries !authority_policy, temp_entries !requested_policy)
          with
          | [ left ], [ right ]
            when List.for_all
                   (fun e ->
                     can_write e.R.access && not (R.skips_missing_path e))
                   [ left; right ] ->
              Some (R.entry_new tmpdir left.R.access)
          | [], [] -> None
          | [ entry ], [] | [], [ entry ]
            when can_write entry.R.access
                 && not (R.skips_missing_path entry) ->
              None
          | _ ->
              unsupported
                ":tmpdir restrictions require executor-local bindings"
        in
        let drop_tmpdir policy =
          { policy with
            R.entries =
              List.filter (fun e -> e.R.path <> tmpdir) policy.R.entries }
        in
        authority_policy := drop_tmpdir !authority_policy;
        requested_policy := drop_tmpdir !requested_policy;
        let authority_denies =
          match try_new_for_local_paths probe !authority_policy cwd with
          | Ok denies -> denies
          | Error err -> unsupported err
        in
        let requested_denies =
          match try_new_for_local_paths probe !requested_policy cwd with
          | Ok denies -> denies
          | Error err -> unsupported err
        in
        let slash_tmp = R.entry_new (L.Fs_special L.Slash_tmp) I.Write in
        let shared_tmp =
          List.map
            (fun policy -> List.mem slash_tmp policy.R.entries)
            [ !authority_policy; !requested_policy ]
        in
        let tmp_root =
          if on_unix probe && List.mem true shared_tmp then
            match slash_tmp_root probe with
            | Ok root -> Some root
            | Error err -> raise (Intersection_error err)
          else None
        in
        let literal_tmp =
          Option.map
            (fun root -> R.entry_new (L.Fs_path root) I.Write)
            tmp_root
        in
        let explicit_tmp = ref false in
        let unrestricted_reads =
          has_full_disk_read_access !authority_policy
          && has_full_disk_read_access !requested_policy
        in
        let paths = ref [] in
        let denies = ref [] in
        let glob_depth = ref None in
        let legacy_grants = ref [] in
        let metadata_sources = ref [] in
        List.iter
          (fun policy_ref ->
            let policy = !policy_ref in
            (* Older optional reads can be either grants or
               exclusions.  Only that compatibility path needs a
               projected policy before launch on Unix. *)
            let legacy =
              if
                (not (metadata_links probe))
                || List.exists R.skips_missing_path policy.R.entries
              then
                match ops.resolve_for_enforcement policy cwd with
                | Ok plan -> Some plan
                | Error err -> unsupported err
              else None
            in
            let writable_roots =
              match legacy with
              | Some plan -> plan.writable_roots
              | None -> []
            in
            let full_read = has_full_disk_read_access policy in
            (* Record the physical root before collecting
               protected names. *)
            (match literal_tmp with
             | Some tmp ->
                 if List.mem tmp policy.R.entries then explicit_tmp := true;
                 policy_ref :=
                   { policy with
                     R.entries =
                       bind_slash_tmp policy.R.entries slash_tmp.R.path
                         tmp.R.path }
             | None -> ());
            let policy = !policy_ref in
            List.iter
              (fun entry ->
                if entry.R.access = I.Deny && not (List.mem entry !denies)
                then denies := !denies @ [ entry ];
                (match entry.R.path with
                 | L.Fs_glob _ ->
                     glob_depth :=
                       Some
                         (match !glob_depth with
                          | None -> policy.R.glob_scan_max_depth
                          | Some (Some previous) ->
                              Option.map
                                (fun depth -> max previous depth)
                                policy.R.glob_scan_max_depth
                          | Some None -> None)
                 | _ -> ());
                match entry_path entry cwd with
                | Error err -> raise (Intersection_error err)
                | Ok None -> ()
                | Ok (Some path) ->
                    if
                      metadata_links probe && can_write entry.R.access
                      && R.parent_path path <> None
                    then
                      List.iter
                        (fun name ->
                          let source = R.join_path path name in
                          if
                            not
                              (can_write_local_path_with_cwd ops policy source
                                 cwd)
                          then begin
                            if not (List.mem source !metadata_sources) then
                              metadata_sources := !metadata_sources @ [ source ];
                            paths := !paths @ [ source ]
                          end)
                        R.protected_metadata_path_names;
                    (* A previous resume can leave a metadata read
                       without its original project. *)
                    let read =
                      metadata_links probe && entry.R.access = I.Read
                    in
                    let metadata = read && is_metadata_name path in
                    let source =
                      metadata
                      && (probe.R.is_symlink path
                          || (R.skips_missing_path entry
                              &&
                              match R.parent_path path with
                              | Some parent ->
                                  can_read_local_path_with_cwd probe policy
                                    parent cwd
                              | None -> false))
                    in
                    let inherited =
                      source || (metadata && full_read)
                      || (read && unrestricted_reads)
                    in
                    if source && not (List.mem path !metadata_sources) then
                      metadata_sources := !metadata_sources @ [ path ];
                    (* A normalized Linux target may be the child's
                       only read grant. *)
                    if
                      R.skips_missing_path entry
                      && (not inherited)
                      && not
                           (on_linux probe && read && probe.R.exists path
                            &&
                            match entry.R.path with
                            | L.Fs_path _ -> true
                            | _ -> false)
                      && (entry.R.access <> I.Read
                          || not
                               (List.exists
                                  (fun (root : R.writable_root) ->
                                    List.mem path root.read_only_subpaths
                                    || List.mem path
                                         (R.default_read_only_subpaths_for_writable_root
                                            probe root.root false)
                                    || (R.parent_path path = Some root.root
                                        && is_metadata_name path))
                                  writable_roots))
                    then unsupported "non-metadata optional permissions";
                    paths := !paths @ [ path ])
              policy.R.entries;
            if not (metadata_links probe) then
              match legacy with
              | None -> ()
              | Some plan ->
                  paths := !paths @ plan.readable_roots;
                  List.iter
                    (fun (root : R.writable_root) ->
                      paths := !paths @ [ root.root ];
                      paths :=
                        !paths
                        @ List.map
                            (fun name -> R.join_path root.root name)
                            R.protected_metadata_path_names;
                      paths := !paths @ root.read_only_subpaths)
                    plan.writable_roots;
                  legacy_grants := !legacy_grants @ [ plan.writable_roots ])
          [ authority_policy; requested_policy ];
        let sources =
          [ (!authority_policy, authority_denies);
            (!requested_policy, requested_denies) ]
        in
        let sorted_paths =
          List.sort
            (fun left right ->
              let depth path =
                match R.lexical_depth path with
                | Some depth -> depth
                | None -> 0
              in
              let by_depth = compare (depth left) (depth right) in
              if by_depth <> 0 then by_depth else compare left right)
            !paths
          |> List.fold_left
               (fun acc path ->
                 if List.mem path acc then acc else acc @ [ path ])
               []
        in
        let sorted_denies =
          List.sort
            (fun a b ->
              compare
                (match a.R.path with
                 | L.Fs_path path -> Printf.sprintf "Path { path: %S }" path
                 | L.Fs_glob pattern ->
                     Printf.sprintf "GlobPattern { pattern: %S }" pattern
                 | L.Fs_special value ->
                     Printf.sprintf "Special { value: %s }"
                       (special_debug value))
                (match b.R.path with
                 | L.Fs_path path -> Printf.sprintf "Path { path: %S }" path
                 | L.Fs_glob pattern ->
                     Printf.sprintf "GlobPattern { pattern: %S }" pattern
                 | L.Fs_special value ->
                     Printf.sprintf "Special { value: %s }"
                       (special_debug value)))
            !denies
        in
        let intersection =
          ref
            { (R.restricted sorted_denies) with
              R.glob_scan_max_depth =
                (match !glob_depth with
                 | Some depth -> depth
                 | None -> None) }
        in
        let intersection_denies =
          match try_new_for_local_paths probe !intersection cwd with
          | Ok denies -> denies
          | Error err -> unsupported err
        in
        let retained_writes = ref [] in
        List.iter
          (fun path ->
            let accesses =
              List.map
                (fun (policy, denies) ->
                  effective_access probe policy denies path cwd)
                sources
            in
            let left, right =
              match accesses with
              | [ left; right ] -> (left, right)
              | _ -> (I.Deny, I.Deny)
            in
            let access = ref (intersect_access left right) in
            (* Dropping a source keeps its target restricted
               unless independently reopened. *)
            let inherited_read =
              can_write !access
              && List.exists
                   (fun roots ->
                     let covering =
                       List.filter
                         (fun (root : R.writable_root) ->
                           R.path_starts_with path root.root)
                         roots
                     in
                     covering <> []
                     && List.for_all
                          (fun (root : R.writable_root) ->
                            List.exists
                              (fun subpath ->
                                R.path_starts_with path subpath)
                              root.read_only_subpaths)
                          covering)
                   !legacy_grants
            in
            if inherited_read then access := I.Read;
            let current =
              effective_access probe !intersection intersection_denies path
                cwd
            in
            let entry_matches entry =
              match entry_path entry cwd with
              | Ok (Some entry_path) -> entry_path = path
              | _ -> false
            in
            let optional_metadata =
              List.exists
                (fun (policy, _) ->
                  List.exists
                    (fun entry ->
                      R.skips_missing_path entry && entry_matches entry)
                    policy.R.entries)
                sources
            in
            let required_restriction =
              List.exists
                (fun (policy, _) ->
                  List.exists
                    (fun entry ->
                      (not (R.skips_missing_path entry))
                      && (not (can_write entry.R.access))
                      && entry_matches entry)
                    policy.R.entries)
                sources
            in
            let skip = ref false in
            (* The launch host rechecks exclusions without adding
               read grants. *)
            if List.mem path !metadata_sources then begin
              (match R.parent_path path with
               | Some parent when List.mem parent !retained_writes -> ()
               | _ ->
                   if not (List.mem path !boundaries) then
                     boundaries := !boundaries @ [ path ]);
              if
                (not required_restriction) && can_read current
                && !access = I.Read
              then skip := true
              else if
                (* Bubblewrap follows the source of an explicit
                   read bind. *)
                on_linux probe && !access = I.Read
                && (not unrestricted_reads)
                && probe.R.is_symlink path
              then
                match probe.R.canonicalize path with
                | Error err -> unsupported err
                | Ok target ->
                    if
                      List.exists
                        (fun (policy, denies) ->
                          not
                            (can_read
                               (effective_access probe policy denies target
                                  cwd)))
                        sources
                    then
                      unsupported
                        (Printf.sprintf
                           "metadata link escapes readable roots: %s" path)
            end;
            if not !skip then begin
              (* A shared temp root still owns metadata even under
                 a broader write. *)
              let keep_tmp =
                shared_tmp = [ true; true ] && can_write !access
                && tmp_root = Some path
              in
              if
                !access = current && (not keep_tmp)
                && (not required_restriction)
                && ((not optional_metadata) || !access = I.Deny
                    || (metadata_links probe && common_temp = None))
              then ()
              else begin
                if can_write !access && !access <> current then
                  if not (List.mem path !retained_writes) then
                    retained_writes := !retained_writes @ [ path ];
                let entry_path_value =
                  if
                    R.parent_path path = None
                    && R.path_starts_with cwd path
                    && List.for_all
                         (fun (policy, _) ->
                           List.exists
                             (fun entry -> entry.R.path = root_path)
                             policy.R.entries)
                         sources
                  then root_path
                  else L.Fs_path path
                in
                let optional_metadata = optional_metadata || inherited_read in
                let entry =
                  if
                    optional_metadata && (not required_restriction)
                    && !access = I.Read
                  then R.entry_skip_missing_path entry_path_value !access
                  else R.entry_new entry_path_value !access
                in
                if not (List.mem entry !intersection.R.entries) then
                  intersection :=
                    { !intersection with
                      R.entries = !intersection.R.entries @ [ entry ] }
              end
            end)
          sorted_paths;
        (* Rebinding an indirect /tmp on a later launch would
           move the write without moving its read-only
           descendants.  Keep that grant physical. *)
        (if shared_tmp = [ true; true ] then
           match (literal_tmp, tmp_root) with
           | Some tmp, Some root
             when root = "/tmp" || (on_macos probe && root = "/private/tmp")
             -> (
               let rec index_of index = function
                 | [] -> None
                 | entry :: rest ->
                     if entry = tmp then Some index
                     else index_of (index + 1) rest
               in
               match index_of 0 !intersection.R.entries with
               | None -> ()
               | Some index ->
                   if !explicit_tmp then
                     intersection :=
                       { !intersection with
                         R.entries = !intersection.R.entries @ [ slash_tmp ] }
                   else
                     intersection :=
                       { !intersection with
                         R.entries =
                           List.mapi
                             (fun i entry ->
                               if i = index then slash_tmp else entry)
                             !intersection.R.entries })
           | _ -> ());
        if shared_defaults then
          intersection :=
            { !intersection with
              R.entries = !intersection.R.entries @ [ minimal ] };
        (match common_temp with
         | Some temp ->
             intersection :=
               { !intersection with
                 R.entries = !intersection.R.entries @ [ temp ] }
         | None -> ());
        (* The launch host may still grant scratch writes after
           the last explicit write is gone. *)
        let sorted_boundaries = List.sort compare !boundaries in
        List.iter
          (fun source ->
            intersection :=
              { !intersection with
                R.entries =
                  !intersection.R.entries
                  @ [ R.entry_new
                        (L.Fs_special (L.Inherited_metadata source))
                        I.Deny ] })
          sorted_boundaries;
        Ok (from_runtime_permissions !intersection network)
  with Intersection_error err -> Error err

(* ---- deepened registry ---- *)

let deepened =
  List.map
    (fun fn -> ("protocol/src/permission_profile_intersection.rs", fn))
    [ "PermissionIntersectionError";
      "intersect_effective_permission_profiles"; "bind_slash_tmp";
      "is_metadata_name"; "normalize_policy"; "entry_path";
      "slash_tmp_root"; "physical_path"; "effective_access";
      "intersect_access" ]

let deepened_count = List.length deepened
