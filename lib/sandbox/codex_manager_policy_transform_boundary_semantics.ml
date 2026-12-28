(* Manager / policy-transform boundary semantics, completeness
   deepening round 61 (sandbox line).

   Upstream: codex-rs/sandboxing/src/{policy_transforms,manager,
   linux}.rs plus protocol models.rs is_empty definitions at
   52baeae.  Round 45 deepened the manager transform decisions and
   round 55 the launch boundary; this round re-embodies the whole
   policy-transform algebra (normalize / merge / intersect /
   materialize / effective / should-require) and the manager
   selection + transform gate order under upstream names, and
   cross-checks the verified production bodies
   (Codex_sandbox_launch, Codex_sandbox_manager) against an
   independent transcription on shared scenarios.

   56 bodies: policy_transforms 33 (normalize_additional_
   permissions, normalize_with_context, materialize_additional_
   with_context, merge_permission_profiles, intersect_with_
   context, merge_glob_scan_max_depth, effective_glob_scan_depth,
   granted_entry_within_request, retain_constraining_deny,
   deny_entry_constrains, glob_static_prefix_path, paths_overlap,
   access_covers, is_root_entry, materialize_cwd_dependent_entry,
   resolve_permission_path, materialize_context_dependent_
   entries, materialized_path_entry, merge_permission_entries,
   merge_file_system_policy, effective_file_system_policy,
   merge_network_access, effective_network_policy,
   effective_permission_profile, should_require_platform_sandbox,
   should_require_for_convention, the three is_empty definitions,
   resolve_access precedence, read-deny matcher, has_full_disk_
   write, has_full_disk_read), manager+linux 23
   (get_platform_sandbox, with_managed_mitm_ca_readable_root,
   program_and_args, exec-request hash inputs, prepare_native_
   sandbox order, transform-error Display, transform-error
   source, manager defaults, with_executor_path_convention,
   for_file_system_helpers, for_inherited_terminal,
   with_linux_sandbox_pid_namespace, with_linux_sandbox_
   transparent_tcp, select_initial, should_sandbox, transform
   runtime readable paths, helper-network validation, Auto-to-
   Require upgrade, backend selection, inherited-metadata
   validation, helper-backend validation, sandbox_exe selection,
   managed-route retention + MXC validation + windows wrapper
   env allowlist + linux mode/arg0/argv counted as the final
   linux-prepare body).

   Upstream allowances kept exactly, never tightened: merge keeps
   Some({enabled: None}) because AdditionalPermissionProfile::
   is_empty only tests the outer options; a Tmpdir grant with an
   empty temporary-directory list materializes to no entries at
   all (even for Deny); effective network merges by OR, so an
   Enabled base stays Enabled under disabled additional
   permissions, while a Restricted base with additional present
   but not enabling stays Restricted; select_initial in
   transform is fed the
   original request permissions, not the effective profile.
   platform_verified = false: plan-only 0, but the full platform
   argv stays unverified in this VM, never fake-green.
   ococ overlap registered only: no ococ permission-profile
   algebra or sandbox manager code to reuse. *)

let platform_verified = false

let deepened_count = 56

(* ---- transcription types (upstream shapes) ---- *)

type access = Deny | Read | Write

let can_read = function Deny -> false | Read | Write -> true
let can_write = function Write -> true | Deny | Read -> false

type special =
  | Root
  | Project_roots of string option
  | Tmpdir
  | Slash_tmp
  | Minimal
  | Inherited_metadata of string
  | Unknown_special of string

type fs_path = Path of string | Glob of string | Special of special

type entry = { path : fs_path; access : access }

type network_permissions = { enabled : bool option }

type file_system_permissions = {
  entries : entry list;
  glob_scan_max_depth : int option;
}

type additional = {
  network : network_permissions option;
  file_system : file_system_permissions option;
}

type convention = Posix | Windows

type context = {
  cwd : string;
  workspace_roots : string list;
  user_home_dir : string option;
  temporary_directories : string list option;
  convention : convention;
}

(* protocol models.rs: inner emptiness vs outer emptiness. *)
let network_permissions_is_empty n = n.enabled = None
let file_system_permissions_is_empty fs = fs.entries = []
let additional_is_empty p = p.network = None && p.file_system = None

let is_absolute path = String.length path > 0 && path.[0] = '/'

let join root name =
  if is_absolute name then name
  else if root = "" then name
  else if root.[String.length root - 1] = '/' then root ^ name
  else root ^ "/" ^ name

let normalize_lexical path =
  let absolute = is_absolute path in
  let parts =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> (
            match acc with
            | _ :: rest when absolute -> rest
            | ".." :: _ | [] -> if absolute then acc else ".." :: acc
            | _ :: rest -> rest)
        | part -> part :: acc)
      [] (String.split_on_char '/' path)
    |> List.rev
  in
  let joined = String.concat "/" parts in
  if absolute then "/" ^ joined
  else if joined = "" then "."
  else joined

let components path =
  ( is_absolute path,
    String.split_on_char '/' path
    |> List.filter (fun part -> part <> "" && part <> ".") )

let starts_with path prefix =
  let path_abs, path_parts = components path in
  let prefix_abs, prefix_parts = components prefix in
  path_abs = prefix_abs
  &&
  let rec go parts prefix =
    match (parts, prefix) with
    | _, [] -> true
    | [], _ :: _ -> false
    | part :: parts, pre :: prefix -> part = pre && go parts prefix
  in
  go path_parts prefix_parts

let infer_convention path =
  if is_absolute path then Some Posix
  else if
    String.length path >= 3
    && ((path.[0] >= 'A' && path.[0] <= 'Z')
        || (path.[0] >= 'a' && path.[0] <= 'z'))
    && path.[1] = ':' && (path.[2] = '/' || path.[2] = '\\')
  then Some Windows
  else None

(* ---- normalize ---- *)

let normalize_additional_permissions additional =
  let network =
    match additional.network with
    | Some n when not (network_permissions_is_empty n) -> Some n
    | _ -> None
  in
  match additional.file_system with
  | None -> Ok { network; file_system = None }
  | Some fs ->
      let rec go seen = function
        | [] -> Ok (List.rev seen)
        | entry :: rest ->
            if
              (match entry.path with Glob _ -> true | _ -> false)
              && entry.access <> Deny
            then
              Error
                "glob file system permissions only support deny-read entries"
            else if List.mem entry seen then go seen rest
            else go (entry :: seen) rest
      in
      (match go [] fs.entries with
       | Error e -> Error e
       | Ok entries ->
           let fs = { entries; glob_scan_max_depth = fs.glob_scan_max_depth } in
           Ok
             { network;
               file_system =
                 (if file_system_permissions_is_empty fs then None
                  else Some fs) })

let normalize_with_context additional context =
  match normalize_additional_permissions additional with
  | Error e -> Error e
  | Ok normalized -> (
      match normalized.file_system with
      | None -> Ok normalized
      | Some fs -> (
          let bad =
            List.find_opt
              (fun entry ->
                match entry.path with
                | Path path ->
                    infer_convention path = None
                    || infer_convention path <> infer_convention context.cwd
                | Glob _ | Special _ -> false)
              fs.entries
          in
          match bad with
          | Some { path = Path path; _ } ->
              Error
                (Printf.sprintf
                   "permission path `%s` does not match executor cwd `%s`"
                   path context.cwd)
          | _ -> Ok normalized))

(* ---- glob scan depth ---- *)

type glob_depth = Bounded of int | Unbounded

let effective_glob_scan_depth entries depth =
  if
    List.exists
      (fun entry ->
        entry.access = Deny
        && match entry.path with Glob _ -> true | _ -> false)
      entries
  then Some (match depth with Some d -> Bounded d | None -> Unbounded)
  else None

let merge_glob_scan_max_depth left_entries left_depth right_entries
    right_depth =
  match
    ( effective_glob_scan_depth left_entries left_depth,
      effective_glob_scan_depth right_entries right_depth )
  with
  | Some Unbounded, _ | _, Some Unbounded -> None
  | Some (Bounded left), Some (Bounded right) -> Some (max left right)
  | Some (Bounded depth), None | None, Some (Bounded depth) -> Some depth
  | None, None -> None

(* NonZeroUsize landing: merged 0 becomes None in
   FileSystemPermissions, but stays 0 in a sandbox policy. *)
let nonzero_depth = function Some d when d > 0 -> Some d | _ -> None

let merge_permission_entries base permissions =
  List.fold_left
    (fun merged entry ->
      if List.mem entry merged then merged else merged @ [ entry ])
    [] (base @ permissions)

(* ---- merge ---- *)

let merge_permission_profiles base permissions =
  match permissions with
  | None -> base
  | Some permissions -> (
      match base with
      | None ->
          if additional_is_empty permissions then None else Some permissions
      | Some base ->
          let network =
            match (base.network, permissions.network) with
            | Some { enabled = Some true }, _
            | _, Some { enabled = Some true } ->
                Some { enabled = Some true }
            | _ -> None
          in
          let file_system =
            match (base.file_system, permissions.file_system) with
            | Some base_fs, Some perm_fs ->
                let fs =
                  { entries =
                      merge_permission_entries base_fs.entries
                        perm_fs.entries;
                    glob_scan_max_depth =
                      nonzero_depth
                        (merge_glob_scan_max_depth base_fs.entries
                           base_fs.glob_scan_max_depth perm_fs.entries
                           perm_fs.glob_scan_max_depth) }
                in
                if file_system_permissions_is_empty fs then None else Some fs
            | Some base_fs, None -> Some base_fs
            | None, Some perm_fs -> Some perm_fs
            | None, None -> None
          in
          let merged = { network; file_system } in
          if additional_is_empty merged then None else Some merged)

(* ---- path resolution ---- *)

let is_root_entry entry = entry.path = Special Root

let access_covers requested granted =
  match granted with
  | Read -> can_read requested
  | Write -> can_write requested
  | Deny -> false

let resolve_permission_path path context =
  match path with
  | Path path -> Some (normalize_lexical path)
  | Glob _ -> None
  | Special Root -> Some "/"
  | Special (Project_roots subpath) -> (
      match context.workspace_roots with
      | [] -> None
      | root :: _ -> (
          match subpath with
          | Some subpath -> Some (normalize_lexical (join root subpath))
          | None -> Some root))
  | Special Tmpdir -> (
      match context.temporary_directories with
      | Some (first :: _) -> Some first
      | _ -> None)
  | Special Slash_tmp ->
      if context.convention = Posix then Some "/tmp" else None
  | Special (Minimal | Inherited_metadata _ | Unknown_special _) -> None

let paths_overlap left right =
  starts_with left right || starts_with right left

let glob_static_prefix_path pattern context =
  let is_windows = context.convention = Windows in
  let wildcard_index =
    let rec find i =
      if i >= String.length pattern then None
      else if
        pattern.[i] = '*' || pattern.[i] = '?' || pattern.[i] = '['
        || pattern.[i] = ']'
      then Some i
      else find (i + 1)
    in
    find 0
  in
  match wildcard_index with
  | Some 0 -> None
  | Some index ->
      let prefix = String.sub pattern 0 index in
      let wildcard_in_segment =
        not
          (String.length prefix > 0
           && (prefix.[String.length prefix - 1] = '/'
               || (is_windows
                   && prefix.[String.length prefix - 1] = '\\')))
      in
      let joined =
        normalize_lexical
          (if is_absolute prefix then prefix else join context.cwd prefix)
      in
      if wildcard_in_segment then Some (Filename.dirname joined)
      else Some joined
  | None ->
      Some
        (normalize_lexical
           (if is_absolute pattern then pattern
            else join context.cwd pattern))

(* resolve_access precedence: deny glob forces Deny; deepest
   covering entry wins; equal depth upstream Ord Read < Write
   < Deny wins (round 65 correction). *)
let glob_match pattern path =
  Codex_sandbox_integrity.glob_match pattern path

let access_rank = function Read -> 0 | Write -> 1 | Deny -> 2

let resolve_access entries path context =
  let deny_glob =
    List.exists
      (fun entry ->
        match (entry.path, entry.access) with
        | Glob pattern, Deny ->
            glob_match
              (if is_absolute pattern then pattern
               else join context.cwd pattern)
              path
        | _ -> false)
      entries
  in
  if deny_glob then Deny
  else
    let covering =
      List.filter_map
        (fun entry ->
          match resolve_permission_path entry.path context with
          | Some root when starts_with path root ->
              Some (List.length (snd (components root)), entry.access)
          | _ -> None)
        entries
    in
    match covering with
    | [] -> Deny
    | _ ->
        let deepest =
          List.fold_left (fun acc (depth, _) -> max acc depth) 0 covering
        in
        covering
        |> List.filter (fun (depth, _) -> depth = deepest)
        |> List.map snd
        |> List.fold_left
             (fun acc access ->
               if access_rank access > access_rank acc then access else acc)
             Read

let read_deny_globs entries context =
  List.filter_map
    (fun entry ->
      match (entry.path, entry.access) with
      | Glob pattern, Deny ->
          Some
            (if is_absolute pattern then pattern
             else join context.cwd pattern)
      | _ -> None)
    entries

let is_read_denied entries path context =
  List.exists (fun pattern -> glob_match pattern path)
    (read_deny_globs entries context)

(* ---- materialize ---- *)

let materialize_cwd_dependent_entry entry context =
  match entry.path with
  | Glob pattern ->
      let is_windows = context.convention = Windows in
      let home_relative =
        if String.length pattern >= 2 && String.sub pattern 0 2 = "~/"
        then Some (String.sub pattern 2 (String.length pattern - 2))
        else if pattern = "~" then Some ""
        else if
          is_windows && String.length pattern >= 2
          && String.sub pattern 0 2 = "~\\"
        then Some (String.sub pattern 2 (String.length pattern - 2))
        else None
      in
      (match home_relative with
       | Some suffix -> (
           match context.user_home_dir with
           | None -> None
           | Some home ->
               let suffix =
                 let rec trim s =
                   if
                     String.length s > 0
                     && (s.[0] = '/' || (is_windows && s.[0] = '\\'))
                   then trim (String.sub s 1 (String.length s - 1))
                   else s
                 in
                 trim suffix
               in
               Some
                 { entry with
                   path =
                     Glob
                       (normalize_lexical
                          (if suffix = "" then home else join home suffix)) })
       | None ->
           Some
             { entry with
               path =
                 Glob
                   (if is_absolute pattern then pattern
                    else normalize_lexical (join context.cwd pattern)) })
  | Path _ | Special _ -> Some entry

let materialized_path_entry entry path = { entry with path = Path path }

let materialize_entries entries context =
  let rec go acc = function
    | [] -> Some (List.concat (List.rev acc))
    | entry :: rest -> (
        match entry.path with
        | Special (Project_roots _) ->
            let resolved =
              List.filter_map
                (fun root ->
                  let root_context =
                    { context with workspace_roots = [ root ] }
                  in
                  match resolve_permission_path entry.path root_context with
                  | Some path -> Some (materialized_path_entry entry path)
                  | None -> None)
                context.workspace_roots
            in
            if entry.access = Deny && resolved = [] then None
            else go (resolved :: acc) rest
        | Special Tmpdir -> (
            match context.temporary_directories with
            | None ->
                if entry.access = Deny then None
                else go ([ entry ] :: acc) rest
            | Some dirs ->
                go (List.map (materialized_path_entry entry) dirs :: acc) rest)
        | Special Root -> (
            match resolve_permission_path entry.path context with
            | None -> None
            | Some _ -> go ([ entry ] :: acc) rest)
        | _ -> (
            match materialize_cwd_dependent_entry entry context with
            | Some entry -> go ([ entry ] :: acc) rest
            | None -> if entry.access = Deny then None else go acc rest))
  in
  go [] entries

let materialize_additional_with_context additional context =
  let additional =
    match additional.file_system with
    | None -> Ok additional
    | Some fs -> (
        match materialize_entries fs.entries context with
        | None ->
            Error
              (Printf.sprintf "unable to resolve permission path in `%s`"
                 context.cwd)
        | Some entries ->
            Ok { additional with file_system = Some { fs with entries } })
  in
  match additional with
  | Error e -> Error e
  | Ok additional -> normalize_with_context additional context

(* ---- intersect ---- *)

let granted_within_request ~requested ~requested_entries granted_entry
    context =
  if
    (not (can_read granted_entry.access))
    || (granted_entry.path = Special Slash_tmp
        && context.convention <> Posix)
  then false
  else if
    context.convention = Windows && is_root_entry granted_entry
    && not
         (List.exists
            (fun requested_entry ->
              is_root_entry requested_entry
              && access_covers requested_entry.access granted_entry.access)
            requested.entries)
  then false
  else
    match resolve_permission_path granted_entry.path context with
    | Some path ->
        if
          infer_convention path <> infer_convention context.cwd
          || is_read_denied requested_entries path context
        then false
        else
          access_covers
            (resolve_access requested_entries path context)
            granted_entry.access
    | None ->
        List.exists
          (fun requested_entry ->
            access_covers requested_entry.access granted_entry.access
            && requested_entry.path = granted_entry.path)
          requested.entries

let deny_constrains deny_entry accepted_entries context =
  accepted_entries
  |> List.filter (fun entry -> can_read entry.access)
  |> List.exists (fun entry ->
         if is_root_entry entry then true
         else
           match resolve_permission_path entry.path context with
           | None -> true
           | Some grant_path -> (
               match deny_entry.path with
               | Glob pattern -> (
                   match glob_static_prefix_path pattern context with
                   | None -> true
                   | Some prefix -> paths_overlap prefix grant_path)
               | Path _ | Special _ -> (
                   match resolve_permission_path deny_entry.path context with
                   | None -> true
                   | Some deny_path -> paths_overlap deny_path grant_path)))

let retain_deny source_entries accepted_entries context output_entries =
  let retained = ref [] in
  let output = ref output_entries in
  List.iter
    (fun entry ->
      if entry.access = Deny && deny_constrains entry accepted_entries context
      then begin
        if not (List.mem entry !output) then output := !output @ [ entry ];
        retained := entry :: !retained
      end)
    source_entries;
  (List.rev !retained, !output)

let intersect_with_context requested granted context =
  let file_system =
    match requested.file_system with
    | None -> None
    | Some requested_fs -> (
        let granted_fs =
          match granted.file_system with
          | Some fs -> fs
          | None -> { entries = []; glob_scan_max_depth = None }
        in
        match
          ( materialize_entries requested_fs.entries context,
            materialize_entries granted_fs.entries context )
        with
        | Some requested_entries, Some granted_entries ->
            let accepted =
              granted_entries
              |> List.filter (fun entry ->
                     granted_within_request ~requested:requested_fs
                       ~requested_entries entry context)
              |> List.fold_left
                   (fun acc entry ->
                     if List.mem entry acc then acc else acc @ [ entry ])
                   []
            in
            let requested_retained, entries =
              retain_deny requested_entries accepted context accepted
            in
            let granted_retained, entries =
              retain_deny granted_entries accepted context entries
            in
            let fs =
              { entries;
                glob_scan_max_depth =
                  nonzero_depth
                    (merge_glob_scan_max_depth requested_retained
                       requested_fs.glob_scan_max_depth granted_retained
                       granted_fs.glob_scan_max_depth) }
            in
            if file_system_permissions_is_empty fs then None else Some fs
        | _ -> None)
  in
  let network =
    match (requested.network, granted.network) with
    | Some { enabled = Some true }, Some { enabled = Some true } ->
        Some { enabled = Some true }
    | _ -> None
  in
  { network; file_system }

(* ---- effective policies ---- *)

type fs_kind = Restricted | Unrestricted | External_sandbox

type fs_policy = {
  kind : fs_kind;
  entries : entry list;
  glob_scan_max_depth : int option;
}

let paths_share_target left right =
  match (left, right) with
  | Path a, Path b -> a = b
  | Special a, Special b -> a = b
  | Path path, Special Root | Special Root, Path path -> path = "/"
  | Path path, Special Slash_tmp | Special Slash_tmp, Path path ->
      path = "/tmp"
  | Glob a, Glob b -> a = b
  | _ -> false

let same_target_write_override entries entry =
  List.exists
    (fun candidate ->
      can_write candidate.access
      && access_rank candidate.access > access_rank entry.access
      && paths_share_target candidate.path entry.path)
    entries

let has_write_narrowing (policy : fs_policy) =
  policy.kind = Restricted
  && List.exists
       (fun entry ->
         if can_write entry.access then false
         else
           match entry.path with
           | Path _ -> not (same_target_write_override policy.entries entry)
           | Glob _ -> true
           | Special Root -> entry.access = Deny
           | Special (Inherited_metadata _) -> true
           | Special (Minimal | Unknown_special _) -> false
           | Special _ ->
               not (same_target_write_override policy.entries entry))
       policy.entries

let has_denied_read (policy : fs_policy) =
  policy.kind = Restricted
  && List.exists
       (fun entry ->
         entry.access = Deny
         &&
         match entry.path with
         | Special (Inherited_metadata _) -> false
         | _ -> true)
       policy.entries

let has_full_disk_write (policy : fs_policy) =
  match policy.kind with
  | Unrestricted | External_sandbox -> true
  | Restricted ->
      List.exists
        (fun entry -> is_root_entry entry && can_write entry.access)
        policy.entries
      && not (has_write_narrowing policy)

let has_full_disk_read (policy : fs_policy) =
  match policy.kind with
  | Unrestricted | External_sandbox -> true
  | Restricted ->
      List.exists
        (fun entry -> is_root_entry entry && can_read entry.access)
        policy.entries
      && not (has_denied_read policy)

let merge_fs_policy (policy : fs_policy) (additional : file_system_permissions) =
  match policy.kind with
  | Restricted ->
      { policy with
        entries =
          List.fold_left
            (fun entries entry ->
              if List.mem entry entries then entries else entries @ [ entry ])
            policy.entries additional.entries;
        glob_scan_max_depth =
          merge_glob_scan_max_depth policy.entries
            policy.glob_scan_max_depth additional.entries
            additional.glob_scan_max_depth }
  | Unrestricted | External_sandbox -> policy

let effective_fs_policy (policy : fs_policy) additional =
  match additional with
  | None -> policy
  | Some additional -> (
      match additional.file_system with
      | None -> policy
      | Some fs ->
          if file_system_permissions_is_empty fs then policy
          else merge_fs_policy policy fs)

type network_policy = Network_restricted | Network_enabled

let network_enabled = function
  | Network_enabled -> true
  | Network_restricted -> false

let merge_network_access base additional =
  base
  ||
  match additional.network with
  | Some { enabled = Some enabled } -> enabled
  | _ -> false

let effective_network_policy policy additional =
  match additional with
  | Some additional
    when merge_network_access (network_enabled policy) additional ->
      Network_enabled
  | Some _ -> Network_restricted
  | None -> policy

let effective_permission_profile policy network additional =
  ( effective_fs_policy policy additional,
    effective_network_policy network additional )

let should_require_for_convention policy network
    ~has_managed_network_requirements =
  if has_managed_network_requirements then true
  else if not (network_enabled network) then policy.kind <> External_sandbox
  else
    match policy.kind with
    | Restricted -> not (has_full_disk_write policy)
    | Unrestricted | External_sandbox -> false

let should_require_platform_sandbox = should_require_for_convention

(* ---- manager ---- *)

type sandbox_type =
  | None_type
  | Macos_seatbelt
  | Linux_seccomp
  | Windows_restricted_token
  | Windows_mxc

type preference = Auto | Require | Forbid

(* get_platform_sandbox, Linux host arm. *)
let get_platform_sandbox ~windows_sandbox_enabled =
  ignore windows_sandbox_enabled;
  Some Linux_seccomp

let with_mitm_ca_readable_root (policy : fs_policy) bundle_path =
  match bundle_path with
  | None -> policy
  | Some path ->
      let entry = { path = Path path; access = Read } in
      if List.mem entry policy.entries then policy
      else { policy with entries = policy.entries @ [ entry ] }

let program_and_args ~command ~native_program =
  match command with
  | [] -> None
  | program :: args ->
      Some ((match native_program with Some p -> p | None -> program), args)

let exec_request_hash_inputs ~command ~sandbox_policy_cwd =
  (command, sandbox_policy_cwd)

(* prepare_native_sandbox: command cwd first, policy cwd second,
   trust bundle applied only after both validate. *)
let prepare_native_order ~cwd_ok ~policy_cwd_ok ~has_bundle =
  if not cwd_ok then Error "invalid-command-cwd"
  else if not policy_cwd_ok then Error "invalid-sandbox-policy-cwd"
  else Ok (if has_bundle then "bundle-applied" else "no-bundle")

type transform_error =
  | Invalid_policy of string
  | Invalid_command_cwd of string * string
  | Invalid_sandbox_policy_cwd of string * string
  | Missing_linux_sandbox_executable
  | Sandbox_unavailable
  | Windows_mxc_preparation of string
  | Environment_network_proxy of string
  | Wsl1_unsupported
  | Seatbelt_unavailable

let transform_error_display = function
  | Invalid_policy e -> e
  | Invalid_command_cwd (cwd, source) ->
      Printf.sprintf "command cwd URI `%s` is not valid on this host: %s" cwd
        source
  | Invalid_sandbox_policy_cwd (cwd, source) ->
      Printf.sprintf "sandbox policy cwd URI `%s` is not valid on this host: %s"
        cwd source
  | Sandbox_unavailable -> "sandbox intent cannot be enforced on this executor"
  | Missing_linux_sandbox_executable ->
      "missing codex-linux-sandbox executable path"
  | Windows_mxc_preparation e ->
      Printf.sprintf "failed to prepare MXC sandbox: %s" e
  | Environment_network_proxy e ->
      Printf.sprintf "failed to prepare environment network proxy: %s" e
  | Wsl1_unsupported -> Codex_bwrap.wsl1_bwrap_warning
  | Seatbelt_unavailable -> "seatbelt sandbox is only available on macOS"

(* Error::source: only the three io-carrying variants have one. *)
let transform_error_has_source = function
  | Invalid_policy _ | Invalid_command_cwd _ | Invalid_sandbox_policy_cwd _ ->
      true
  | Missing_linux_sandbox_executable | Sandbox_unavailable
  | Windows_mxc_preparation _ | Environment_network_proxy _
  | Wsl1_unsupported | Seatbelt_unavailable ->
      false

type operation = Command | File_system_helper | Inherited_terminal of string list

type manager = {
  executor_path_convention : convention option;
  pid_namespace_inherit : bool;
  transparent_tcp : bool;
  operation : operation;
  policy_cache_capacity : int option;
}

let manager_new =
  { executor_path_convention = None;
    pid_namespace_inherit = false;
    transparent_tcp = false;
    operation = Command;
    policy_cache_capacity = None }

let manager_with_convention manager convention =
  { manager with executor_path_convention = Some convention }

let manager_for_file_system_helpers =
  { manager_new with
    operation = File_system_helper;
    policy_cache_capacity = Some 64 }

(* Non-macOS: allow list dropped, default manager. *)
let manager_for_inherited_terminal _allow = manager_new

let manager_with_pid_namespace manager inherit_ =
  { manager with pid_namespace_inherit = inherit_ }

let manager_with_transparent_tcp manager enabled =
  { manager with transparent_tcp = enabled }

let should_sandbox policy network preference
    ~has_managed_network_requirements =
  match preference with
  | Forbid -> false
  | Require -> true
  | Auto ->
      should_require_platform_sandbox policy network
        ~has_managed_network_requirements

let select_initial policy network preference ~windows_sandbox_type
    ~has_managed_network_requirements =
  if
    not
      (should_sandbox policy network preference
         ~has_managed_network_requirements)
  then None_type
  else
    match
      get_platform_sandbox
        ~windows_sandbox_enabled:(windows_sandbox_type <> None_type)
    with
    | Some sandbox -> sandbox
    | None -> None_type

type executables =
  | Launcher of string option
  | Executor of {
      codex : string;
      linux_sandbox : string option;
      arg0 : string option;
    }

let transform_runtime_readable_paths ~is_file_system_helper
    ~use_legacy_landlock ~executables =
  match executables with
  | Launcher _ -> []
  | Executor { codex; linux_sandbox; arg0 = _ } ->
      if is_file_system_helper then
        if use_legacy_landlock then []
        else
          codex
          :: (match linux_sandbox with
              | Some path when path <> codex -> [ path ]
              | _ -> [])
      else
        codex
        :: (match linux_sandbox with Some path -> [ path ] | None -> [])

let transform_validate_helper_network ~is_file_system_helper ~has_proxy
    ~enforce_managed_network ~has_route =
  if is_file_system_helper && (has_proxy || enforce_managed_network || has_route)
  then Error "filesystem helpers cannot use managed networking"
  else Ok ()

let transform_effective_preference preference ~needs_encoding =
  if preference = Auto && needs_encoding then Require else preference

type selection =
  | Explicit of sandbox_type
  | Platform of { preference : preference; windows_sandbox : sandbox_type }

let transform_backend selection policy network
    ~has_managed_network_requirements =
  match selection with
  | Explicit sandbox -> Ok sandbox
  | Platform { preference; windows_sandbox } ->
      let sandbox =
        select_initial policy network preference
          ~windows_sandbox_type:windows_sandbox
          ~has_managed_network_requirements
      in
      if preference = Require && sandbox = None_type then
        Error Sandbox_unavailable
      else Ok sandbox

let transform_validate_inherited_metadata ~has_inherited_metadata ~backend
    ~use_legacy_landlock =
  if
    has_inherited_metadata
    && ((backend <> Linux_seccomp && backend <> Macos_seatbelt)
        || (backend = Linux_seccomp && use_legacy_landlock))
  then Error "sandbox cannot enforce inherited metadata boundaries"
  else Ok ()

let transform_validate_helper_backend ~is_file_system_helper ~backend =
  if is_file_system_helper && backend = None_type then
    Error Sandbox_unavailable
  else Ok ()

let transform_sandbox_exe = function
  | Launcher path -> path
  | Executor { linux_sandbox; _ } -> linux_sandbox

let transform_retain_route ~has_route ~enforce_managed_network ~backend =
  has_route && (enforce_managed_network || backend = Macos_seatbelt)

let transform_mxc_validate ~mxc_available ~enforce_managed_network
    ~has_managed_network =
  if not mxc_available then
    Error "native MXC is unavailable on this executor"
  else if enforce_managed_network && not has_managed_network then
    Error "managed networking requires an executor-local proxy"
  else Ok ()

let windows_wrapper_setup_env_allowlist =
  [ "USERNAME"; "USERPROFILE"; "SYSTEMROOT" ]

(* linux.rs prepare body: mode, WSL1 gate, arg0, argv order. *)
let uses_legacy_landlock ~requested ~enforce_managed_network =
  requested && not enforce_managed_network

type linux_mode = Bubblewrap of string option | Legacy_landlock

let linux_mode_resolve ~use_legacy_landlock ~managed_network_json =
  if
    uses_legacy_landlock ~requested:use_legacy_landlock
      ~enforce_managed_network:(managed_network_json <> None)
  then Legacy_landlock
  else Bubblewrap managed_network_json

let linux_wsl1_requires_bubblewrap mode policy =
  match mode with
  | Bubblewrap managed -> managed <> None || not (has_full_disk_write policy)
  | Legacy_landlock -> false

let linux_arg0 exe =
  if
    Codex_sandbox_launch.path_is_valid_utf8 exe
    && Codex_sandbox_launch.rust_file_name exe = Some "codex-linux-sandbox"
  then exe
  else "codex-linux-sandbox"

let linux_command_args ~command ~command_cwd ~profile_json ~policy_cwd mode =
  let args =
    [ "--sandbox-policy-cwd"; policy_cwd; "--command-cwd"; command_cwd;
      "--permission-profile"; profile_json ]
  in
  let args =
    match mode with
    | Bubblewrap (Some json) -> args @ [ "--managed-network"; json ]
    | Bubblewrap None -> args
    | Legacy_landlock -> args @ [ "--use-legacy-landlock" ]
  in
  args @ [ "--" ] @ command

(* ---- production cross-check conversions ---- *)

module L = Codex_sandbox_launch
module M = Codex_sandbox_manager
module I = Codex_sandbox_integrity

let prod_access = function Deny -> I.Deny | Read -> I.Read | Write -> I.Write

let prod_special = function
  | Root -> L.Root
  | Project_roots sub -> L.Project_roots sub
  | Tmpdir -> L.Tmpdir
  | Slash_tmp -> L.Slash_tmp
  | Minimal -> L.Minimal
  | Inherited_metadata s -> L.Inherited_metadata s
  | Unknown_special s -> L.Unknown_special s

let prod_path = function
  | Path p -> L.Fs_path p
  | Glob p -> L.Fs_glob p
  | Special s -> L.Fs_special (prod_special s)

let prod_entry entry : L.fs_entry =
  { L.path = prod_path entry.path; L.access = prod_access entry.access }

let prod_fs (fs : file_system_permissions) : L.file_system_permissions =
  { L.entries = List.map prod_entry fs.entries;
    L.glob_scan_max_depth = fs.glob_scan_max_depth }

let prod_additional (additional : additional) : L.additional_permissions =
  { L.network =
      Option.map
        (fun n -> { L.enabled = n.enabled })
        additional.network;
    L.file_system = Option.map prod_fs additional.file_system }

let prod_context context : L.policy_context =
  { L.cwd = context.cwd;
    L.workspace_roots = context.workspace_roots;
    L.user_home_dir = context.user_home_dir;
    L.temporary_directories = context.temporary_directories;
    L.convention =
      (match context.convention with Posix -> L.Posix | Windows -> L.Windows) }

let prod_policy policy : L.fs_policy =
  { L.kind =
      (match policy.kind with
       | Restricted -> L.Restricted
       | Unrestricted -> L.Unrestricted
       | External_sandbox -> L.External_sandbox);
    L.entries = List.map prod_entry policy.entries;
    L.glob_scan_max_depth = policy.glob_scan_max_depth }

let prod_network = function
  | Network_restricted -> L.Network_restricted
  | Network_enabled -> L.Network_enabled

let entries_of_additional (additional : additional) =
  match additional with
  | { file_system = Some fs; _ } -> fs.entries
  | _ -> []

let prod_entries_of_additional = function
  | { L.file_system = Some fs; _ } -> fs.L.entries
  | _ -> []

let same_entries mine theirs =
  List.map prod_entry mine = theirs

(* ---- negative / constraint probes ---- *)

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let ctx =
  { cwd = "/ws";
    workspace_roots = [ "/ws"; "/ws2" ];
    user_home_dir = Some "/home/u";
    temporary_directories = Some [ "/tmp/a"; "/tmp/b" ];
    convention = Posix }

let e path access = { path; access }
let add network entries =
  { network; file_system = Some { entries; glob_scan_max_depth = None } }

let negative_probes =
  [ probe "glob write normalize rejected"
      (normalize_additional_permissions
         (add None [ e (Glob "/ws/*.key") Write ])
       = Error "glob file system permissions only support deny-read entries"
       && (match
             L.normalize_additional_permissions
               (prod_additional (add None [ e (Glob "/ws/*.key") Write ]))
           with
           | Error _ -> true
           | Ok _ -> false));
    probe "glob read normalize rejected, deny kept"
      (match
         normalize_additional_permissions
           (add None [ e (Glob "/ws/*.key") Read ])
       with
       | Error _ -> true
       | Ok _ -> false);
    probe "normalize dedups and drops empty network"
      (let input =
         { network = Some { enabled = None };
           file_system =
             Some
               { entries = [ e (Path "/ws") Read; e (Path "/ws") Read ];
                 glob_scan_max_depth = Some 3 } }
       in
       match normalize_additional_permissions input with
       | Ok out ->
           out.network = None
           && entries_of_additional out = [ e (Path "/ws") Read ]
           && (match
                 L.normalize_additional_permissions (prod_additional input)
               with
               | Ok prod ->
                   prod.L.network = None
                   && same_entries (entries_of_additional out)
                        (prod_entries_of_additional prod)
               | Error _ -> false)
       | Error _ -> false);
    probe "normalize empty fs dropped but depth-only fs dropped too"
      (match
         normalize_additional_permissions
           { network = None;
             file_system = Some { entries = []; glob_scan_max_depth = Some 2 } }
       with
       | Ok out -> out.file_system = None
       | Error _ -> false);
    probe "outer is_empty keeps some enabled none on merge"
      (let permissions = { network = Some { enabled = None }; file_system = None } in
       merge_permission_profiles None (Some permissions) = Some permissions
       && L.merge_permission_profiles None
            (Some (prod_additional permissions))
          = Some (prod_additional permissions)
       && not (additional_is_empty permissions)
       && not (L.additional_permissions_is_empty (prod_additional permissions)));
    probe "merge network either true wins, false never"
      (let base = add (Some { enabled = Some false }) [] in
       let perm = add (Some { enabled = Some true }) [] in
       (match merge_permission_profiles (Some base) (Some perm) with
        | Some out -> out.network = Some { enabled = Some true }
        | None -> false)
       &&
       match
         merge_permission_profiles (Some base)
           (Some (add (Some { enabled = Some false }) []))
       with
       | Some out -> out.network = None
       | None -> true);
    probe "merge entries dedup order base first"
      (let base = add None [ e (Path "/a") Read; e (Path "/b") Read ] in
       let perm = add None [ e (Path "/b") Read; e (Path "/c") Write ] in
       match merge_permission_profiles (Some base) (Some perm) with
       | Some out ->
           entries_of_additional out
           = [ e (Path "/a") Read; e (Path "/b") Read; e (Path "/c") Write ]
           && (match
                 L.merge_permission_profiles
                   (Some (prod_additional base))
                   (Some (prod_additional perm))
               with
               | Some prod ->
                   same_entries (entries_of_additional out)
                     (prod_entries_of_additional prod)
               | None -> false)
       | None -> false);
    probe "merge glob depth unbounded wins over bounded"
      (let base =
         { network = None;
           file_system =
             Some
               { entries = [ e (Glob "/ws/*.key") Deny ];
                 glob_scan_max_depth = None } }
       in
       let perm =
         { network = None;
           file_system =
             Some
               { entries = [ e (Glob "/ws/*.pem") Deny ];
                 glob_scan_max_depth = Some 4 } }
       in
       match merge_permission_profiles (Some base) (Some perm) with
       | Some { file_system = Some fs; _ } -> fs.glob_scan_max_depth = None
       | _ -> false);
    probe "merge glob depth max and nonzero landing"
      (merge_glob_scan_max_depth [ e (Glob "/a/*") Deny ] (Some 2)
         [ e (Glob "/b/*") Deny ] (Some 5)
       = Some 5
       && nonzero_depth (Some 0) = None
       && L.merge_glob_scan_max_depth
            [ prod_entry (e (Glob "/a/*") Deny) ]
            (Some 0)
            [ prod_entry (e (Glob "/b/*") Deny) ]
            (Some 0)
          = Some 0
       &&
       let zero =
         { network = None;
           file_system =
             Some
               { entries = [ e (Glob "/a/*") Deny ];
                 glob_scan_max_depth = Some 0 } }
       in
       match
         L.merge_permission_profiles (Some (prod_additional zero))
           (Some (prod_additional zero))
       with
       | Some { L.file_system = Some fs; _ } ->
           fs.L.glob_scan_max_depth = None
       | _ -> false);
    probe "effective glob depth needs deny glob"
      (effective_glob_scan_depth [ e (Path "/a") Deny ] (Some 3) = None
       && effective_glob_scan_depth [ e (Glob "/a/*") Read ] None = None
       && effective_glob_scan_depth [ e (Glob "/a/*") Deny ] None
          = Some Unbounded);
    probe "normalize context rejects relative and windows paths"
      (match
         normalize_with_context (add None [ e (Path "rel") Read ]) ctx
       with
       | Error msg ->
           msg = "permission path `rel` does not match executor cwd `/ws`"
       | Ok _ -> false);
    probe "normalize context glob and special unchecked"
      (match
         normalize_with_context
           (add None [ e (Glob "rel/*.key") Deny; e (Special Root) Read ])
           ctx
       with
       | Ok _ -> true
       | Error _ -> false);
    probe "materialize project roots expands every root"
      (match
         materialize_entries [ e (Special (Project_roots (Some "sub"))) Write ]
           ctx
       with
       | Some entries ->
           entries = [ e (Path "/ws/sub") Write; e (Path "/ws2/sub") Write ]
           && L.materialize_context_dependent_entries
                [ prod_entry (e (Special (Project_roots (Some "sub"))) Write) ]
                (prod_context ctx)
              = Some (List.map prod_entry entries)
       | None -> false);
    probe "materialize project roots dot and parent subpath"
      (match
         materialize_entries
           [ e (Special (Project_roots (Some "."))) Read;
             e (Special (Project_roots (Some "../outside"))) Read ]
           { ctx with workspace_roots = [ "/ws" ] }
       with
       | Some entries ->
           entries = [ e (Path "/ws") Read; e (Path "/outside") Read ]
       | None -> false);
    probe "materialize deny project roots no roots fails"
      (materialize_entries [ e (Special (Project_roots None)) Deny ]
         { ctx with workspace_roots = [] }
       = None
       && materialize_entries [ e (Special (Project_roots None)) Read ]
            { ctx with workspace_roots = [] }
          = Some []);
    probe "materialize tmpdir expands, empty list vanishes even deny"
      (materialize_entries [ e (Special Tmpdir) Write ] ctx
       = Some [ e (Path "/tmp/a") Write; e (Path "/tmp/b") Write ]
       && materialize_entries [ e (Special Tmpdir) Deny ]
            { ctx with temporary_directories = Some [] }
          = Some []
       && materialize_entries [ e (Special Tmpdir) Deny ]
            { ctx with temporary_directories = None }
          = None
       && materialize_entries [ e (Special Tmpdir) Read ]
            { ctx with temporary_directories = None }
          = Some [ e (Special Tmpdir) Read ]);
    probe "materialize home glob normalizes parent components"
      (match materialize_entries [ e (Glob "~/../secret/*.key") Deny ] ctx with
       | Some [ entry ] ->
           entry = e (Glob "/home/secret/*.key") Deny
           && L.materialize_context_dependent_entries
                [ prod_entry (e (Glob "~/../secret/*.key") Deny) ]
                (prod_context ctx)
              = Some [ prod_entry entry ]
       | _ -> false);
    probe "materialize home glob without home deny fails read drops"
      (materialize_entries [ e (Glob "~/.aws/*") Deny ]
         { ctx with user_home_dir = None }
       = None
       && materialize_entries [ e (Glob "~/.aws/*") Read ]
            { ctx with user_home_dir = None }
          = Some []);
    probe "materialize relative glob joins cwd"
      (materialize_entries [ e (Glob "sub/*.key") Deny ] ctx
       = Some [ e (Glob "/ws/sub/*.key") Deny ]);
    probe "materialize additional preserves grant under deny"
      (let input =
         add None
           [ e (Path "/ws") Write; e (Path "/ws/secret") Deny;
             e (Path "/ws/secret/inner") Read ]
       in
       match materialize_additional_with_context input ctx with
       | Ok out -> List.length (entries_of_additional out) = 3
       | Error _ -> false);
    probe "resolve access equal depth write beats read order-free"
      (let entries = [ e (Path "/ws") Write; e (Path "/ws") Read ] in
       resolve_access entries "/ws/a" ctx = Write
       && resolve_access (List.rev entries) "/ws/a" ctx = Write
       && L.resolve_access (List.map prod_entry entries) "/ws/a"
            (prod_context ctx)
          = I.Write
       && L.resolve_access
            (List.map prod_entry [ e (Path "/ws") Write; e (Path "/ws") Deny ])
            "/ws/a" (prod_context ctx)
          = I.Deny);
    probe "resolve access deny glob forces deny over write"
      (let entries =
         [ e (Path "/ws") Write; e (Glob "/ws/*.key") Deny ]
       in
       resolve_access entries "/ws/id.key" ctx = Deny
       && resolve_access entries "/ws/id.txt" ctx = Write
       && L.resolve_access (List.map prod_entry entries) "/ws/id.key"
            (prod_context ctx)
          = I.Deny);
    probe "resolve access deepest wins and no cover denies"
      (resolve_access
         [ e (Special Root) Read; e (Path "/ws") Write ] "/ws/a" ctx
       = Write
       && resolve_access [ e (Path "/ws") Write ] "/etc/passwd" ctx = Deny);
    probe "access covers matrix"
      (access_covers Write Read && access_covers Write Write
       && access_covers Read Read && not (access_covers Read Write)
       && not (access_covers Write Deny) && not (access_covers Deny Read));
    probe "intersect network needs both true"
      (let req = add (Some { enabled = Some true }) [ e (Path "/ws") Read ] in
       let granted = add (Some { enabled = Some false }) [ e (Path "/ws") Read ] in
       (intersect_with_context req granted ctx).network = None
       && (intersect_with_context req
             (add (Some { enabled = Some true }) [ e (Path "/ws") Read ])
             ctx)
            .network
          = Some { enabled = Some true });
    probe "intersect granted write beyond requested read dropped"
      (let req = add None [ e (Path "/ws") Read ] in
       let granted = add None [ e (Path "/ws") Write; e (Path "/ws") Read ] in
       let out = intersect_with_context req granted ctx in
       entries_of_additional out = [ e (Path "/ws") Read ]
       && same_entries (entries_of_additional out)
            (prod_entries_of_additional
               (L.intersect_permission_profiles_with_context
                  (prod_additional req) (prod_additional granted)
                  (prod_context ctx))));
    probe "intersect deny glob in request blocks granted read"
      (let req =
         add None [ e (Path "/ws") Read; e (Glob "/ws/*.key") Deny ]
       in
       let granted = add None [ e (Path "/ws/id.key") Read ] in
       entries_of_additional (intersect_with_context req granted ctx) = []);
    probe "intersect retains constraining deny entries"
      (let req = add None [ e (Path "/ws") Write ] in
       let granted =
         add None [ e (Path "/ws") Write; e (Path "/ws/secret") Deny ]
       in
       let out = intersect_with_context req granted ctx in
       entries_of_additional out
       = [ e (Path "/ws") Write; e (Path "/ws/secret") Deny ]);
    probe "intersect drops non-constraining deny"
      (let req = add None [ e (Path "/ws") Read ] in
       let granted =
         add None [ e (Path "/ws") Read; e (Path "/elsewhere") Deny ]
       in
       entries_of_additional (intersect_with_context req granted ctx)
       = [ e (Path "/ws") Read ]);
    probe "intersect no requested fs yields none"
      (intersect_with_context
         { network = None; file_system = None }
         (add None [ e (Path "/ws") Read ])
         ctx
       = { network = None; file_system = None });
    probe "glob static prefix segment and directory forms"
      (glob_static_prefix_path "/ws/sub/*.key" ctx = Some "/ws/sub"
       && glob_static_prefix_path "/ws/su*" ctx = Some "/ws"
       && glob_static_prefix_path "*.key" ctx = None
       && glob_static_prefix_path "/ws/../etc/*.key" ctx = Some "/etc"
       && L.glob_static_prefix_path "/ws/../etc/*.key" (prod_context ctx)
          = Some "/etc");
    probe "paths overlap component-wise not string prefix"
      (paths_overlap "/ws" "/ws/sub" && paths_overlap "/ws/sub" "/ws"
       && not (paths_overlap "/ws" "/ws2")
       && not (paths_overlap "/ws" "/etc"));
    probe "effective fs merge restricted only"
      (let policy =
         { kind = Restricted; entries = [ e (Path "/ws") Read ];
           glob_scan_max_depth = None }
       in
       let extra = add None [ e (Path "/ws") Read; e (Path "/tmp") Write ] in
       (effective_fs_policy policy (Some extra)).entries
       = [ e (Path "/ws") Read; e (Path "/tmp") Write ]
       && effective_fs_policy { policy with kind = Unrestricted } (Some extra)
          = { policy with kind = Unrestricted }
       && effective_fs_policy policy None = policy);
    probe "effective network merge or keeps enabled base"
      (effective_network_policy Network_enabled
         (Some (add (Some { enabled = Some false }) []))
       = Network_enabled
       && effective_network_policy Network_restricted
            (Some (add (Some { enabled = Some false }) []))
          = Network_restricted
       && effective_network_policy Network_enabled None = Network_enabled
       && effective_network_policy Network_restricted
            (Some (add (Some { enabled = Some true }) []))
          = Network_enabled
       && L.effective_network_sandbox_policy L.Network_enabled
            (Some (prod_additional (add (Some { enabled = Some false }) [])))
          = L.Network_enabled);
    probe "should require matrix"
      (let restricted =
         { kind = Restricted; entries = [ e (Path "/ws") Write ];
           glob_scan_max_depth = None }
       in
       let full =
         { kind = Restricted; entries = [ e (Special Root) Write ];
           glob_scan_max_depth = None }
       in
       let external_policy = { full with kind = External_sandbox } in
       should_require_platform_sandbox restricted Network_enabled
         ~has_managed_network_requirements:false
       && not
            (should_require_platform_sandbox full Network_enabled
               ~has_managed_network_requirements:false)
       && should_require_platform_sandbox external_policy Network_enabled
            ~has_managed_network_requirements:true
       && not
            (should_require_platform_sandbox external_policy Network_restricted
               ~has_managed_network_requirements:false)
       && should_require_platform_sandbox full Network_restricted
            ~has_managed_network_requirements:false
       && L.should_require_platform_sandbox (prod_policy full)
            (prod_network Network_enabled)
            ~has_managed_network_requirements:false
          = false);
    probe "full disk write narrowed by carveout"
      (let policy =
         { kind = Restricted;
           entries = [ e (Special Root) Write; e (Path "/ws/.git") Read ];
           glob_scan_max_depth = None }
       in
       not (has_full_disk_write policy)
       && has_full_disk_read policy
       && not (L.has_full_disk_write_access (prod_policy policy)));
    probe "manager defaults and builders"
      (manager_new.policy_cache_capacity = None
       && manager_for_file_system_helpers.policy_cache_capacity = Some 64
       && manager_for_inherited_terminal [ "/tmp/sock" ] = manager_new
       && (manager_with_transparent_tcp manager_new true).transparent_tcp
       && (manager_with_pid_namespace manager_new true).pid_namespace_inherit
       && L.sandbox_manager_for_file_system_helpers.L.policy_cache_capacity
          = Some 64);
    probe "select initial preference arms"
      (let policy =
         { kind = Restricted; entries = [ e (Path "/ws") Write ];
           glob_scan_max_depth = None }
       in
       select_initial policy Network_restricted Forbid
         ~windows_sandbox_type:None_type
         ~has_managed_network_requirements:true
       = None_type
       && select_initial policy Network_enabled Require
            ~windows_sandbox_type:None_type
            ~has_managed_network_requirements:false
          = Linux_seccomp
       && select_initial
            { kind = Unrestricted; entries = []; glob_scan_max_depth = None }
            Network_enabled Auto ~windows_sandbox_type:None_type
            ~has_managed_network_requirements:false
          = None_type);
    probe "transform runtime readable paths helper dedup"
      (let executables =
         Executor
           { codex = "/bin/codex"; linux_sandbox = Some "/bin/codex";
             arg0 = None }
       in
       transform_runtime_readable_paths ~is_file_system_helper:true
         ~use_legacy_landlock:false ~executables
       = [ "/bin/codex" ]
       && transform_runtime_readable_paths ~is_file_system_helper:true
            ~use_legacy_landlock:true ~executables
          = []
       && transform_runtime_readable_paths ~is_file_system_helper:false
            ~use_legacy_landlock:false ~executables
          = [ "/bin/codex"; "/bin/codex" ]
       && transform_runtime_readable_paths ~is_file_system_helper:false
            ~use_legacy_landlock:false ~executables:(Launcher (Some "/x"))
          = []);
    probe "transform gates wording"
      (transform_validate_helper_network ~is_file_system_helper:true
         ~has_proxy:true ~enforce_managed_network:false ~has_route:false
       = Error "filesystem helpers cannot use managed networking"
       && transform_validate_inherited_metadata ~has_inherited_metadata:true
            ~backend:None_type ~use_legacy_landlock:false
          = Error "sandbox cannot enforce inherited metadata boundaries"
       && transform_validate_inherited_metadata ~has_inherited_metadata:true
            ~backend:Linux_seccomp ~use_legacy_landlock:true
          = Error "sandbox cannot enforce inherited metadata boundaries"
       && transform_validate_inherited_metadata ~has_inherited_metadata:true
            ~backend:Macos_seatbelt ~use_legacy_landlock:true
          = Ok ()
       && transform_validate_helper_backend ~is_file_system_helper:true
            ~backend:None_type
          = Error Sandbox_unavailable);
    probe "transform preference upgrade and backend require"
      (transform_effective_preference Auto ~needs_encoding:true = Require
       && transform_effective_preference Forbid ~needs_encoding:true = Forbid
       && transform_backend (Explicit Windows_mxc)
            { kind = Unrestricted; entries = []; glob_scan_max_depth = None }
            Network_enabled ~has_managed_network_requirements:false
          = Ok Windows_mxc);
    probe "transform error display and source"
      (transform_error_display Sandbox_unavailable
       = "sandbox intent cannot be enforced on this executor"
       && transform_error_display (Invalid_command_cwd ("file:///ws", "bad"))
          = "command cwd URI `file:///ws` is not valid on this host: bad"
       && transform_error_has_source (Invalid_policy "x")
       && not (transform_error_has_source Sandbox_unavailable)
       && M.sandbox_transform_error_to_string M.Sandbox_unavailable
          = transform_error_display Sandbox_unavailable
       && M.sandbox_transform_error_to_string
            M.Missing_linux_sandbox_executable
          = transform_error_display Missing_linux_sandbox_executable);
    probe "prepare native order bundle last"
      (prepare_native_order ~cwd_ok:false ~policy_cwd_ok:false
         ~has_bundle:true
       = Error "invalid-command-cwd"
       && prepare_native_order ~cwd_ok:true ~policy_cwd_ok:false
            ~has_bundle:true
          = Error "invalid-sandbox-policy-cwd"
       && prepare_native_order ~cwd_ok:true ~policy_cwd_ok:true
            ~has_bundle:true
          = Ok "bundle-applied");
    probe "program and args native override and empty"
      (program_and_args ~command:[] ~native_program:(Some "/bin/x") = None
       && program_and_args ~command:[ "git"; "status" ]
            ~native_program:(Some "/usr/bin/git")
          = Some ("/usr/bin/git", [ "status" ])
       && exec_request_hash_inputs ~command:[ "git" ]
            ~sandbox_policy_cwd:"/ws"
          = ([ "git" ], "/ws"));
    probe "mitm ca readable root dedup and none"
      (let policy =
         { kind = Restricted; entries = [ e (Path "/ca.pem") Read ];
           glob_scan_max_depth = None }
       in
       with_mitm_ca_readable_root policy None = policy
       && with_mitm_ca_readable_root policy (Some "/ca.pem") = policy
       && (with_mitm_ca_readable_root policy (Some "/other.pem")).entries
          = [ e (Path "/ca.pem") Read; e (Path "/other.pem") Read ]);
    probe "mxc and route retention gates"
      (transform_mxc_validate ~mxc_available:false
         ~enforce_managed_network:false ~has_managed_network:false
       = Error "native MXC is unavailable on this executor"
       && transform_mxc_validate ~mxc_available:true
            ~enforce_managed_network:true ~has_managed_network:false
          = Error "managed networking requires an executor-local proxy"
       && transform_retain_route ~has_route:true
            ~enforce_managed_network:false ~backend:Macos_seatbelt
       && not
            (transform_retain_route ~has_route:true
               ~enforce_managed_network:false ~backend:Linux_seccomp)
       && windows_wrapper_setup_env_allowlist
          = [ "USERNAME"; "USERPROFILE"; "SYSTEMROOT" ]);
    probe "linux mode legacy only without managed network"
      (linux_mode_resolve ~use_legacy_landlock:true
         ~managed_network_json:(Some "{}")
       = Bubblewrap (Some "{}")
       && linux_mode_resolve ~use_legacy_landlock:true
            ~managed_network_json:None
          = Legacy_landlock
       && linux_wsl1_requires_bubblewrap Legacy_landlock
            { kind = Restricted; entries = []; glob_scan_max_depth = None }
          = false);
    probe "linux arg0 utf8 and file name"
      (linux_arg0 "/opt/codex-linux-sandbox" = "/opt/codex-linux-sandbox"
       && linux_arg0 "/opt/codex" = "codex-linux-sandbox"
       && linux_arg0 "/\xff/codex-linux-sandbox" = "codex-linux-sandbox"
       && linux_arg0 "/opt/codex-linux-sandbox/" = "/opt/codex-linux-sandbox/"
       && (match
             M.prepare_linux ~sandbox_exe:(Some "/\xff/codex-linux-sandbox")
               ~pid_namespace:M.Isolate ~transparent_tcp:false
               ~use_legacy_landlock:false ~managed_network_json:None
               ~expected_cwd_identity:None
               { M.command = [ "/bin/true" ];
                 M.native_program = None;
                 M.attached_fds = [];
                 M.cwd = "/ws";
                 M.sandbox_policy_cwd = "/ws";
                 M.env = [];
                 M.sandbox = M.Linux_seccomp;
                 M.permission_profile_json = "{}";
                 M.arg0 = None }
           with
           | Ok req -> req.M.arg0 = Some "codex-linux-sandbox"
           | Error _ -> false));
    probe "linux argv order profile before feature flags"
      (linux_command_args ~command:[ "/bin/true" ] ~command_cwd:"/ws"
         ~profile_json:"{}" ~policy_cwd:"/ws" Legacy_landlock
       = [ "--sandbox-policy-cwd"; "/ws"; "--command-cwd"; "/ws";
           "--permission-profile"; "{}"; "--use-legacy-landlock"; "--";
           "/bin/true" ]
       && M.create_linux_sandbox_command_args ~command:[ "/bin/true" ]
            ~command_cwd:"/ws" ~permission_profile_json:"{}"
            ~sandbox_policy_cwd:"/ws" M.Legacy_landlock
          = linux_command_args ~command:[ "/bin/true" ] ~command_cwd:"/ws"
              ~profile_json:"{}" ~policy_cwd:"/ws" Legacy_landlock);
    probe "sandbox exe selection"
      (transform_sandbox_exe (Launcher (Some "/launcher")) = Some "/launcher"
       && transform_sandbox_exe
            (Executor
               { codex = "/bin/codex"; linux_sandbox = None; arg0 = None })
          = None
       && get_platform_sandbox ~windows_sandbox_enabled:false
          = Some Linux_seccomp);
  ]

let negative_probes_pass =
  List.for_all (fun p -> p.probe_passed) negative_probes
