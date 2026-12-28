(* Permission-profile transforms, launch preparation, Linux policy
   environment binding.

   Upstream: codex-rs/sandboxing/src/policy_transforms.rs,
   codex-rs/sandboxing/src/launch.rs (WrappedSandboxCommand,
   PreparedLaunchPolicy::resolve, HelperPolicyKey),
   codex-rs/sandboxing/src/linux_policy.rs (LinuxBinding,
   bind_linux_policy_environment / bind_linux_paths,
   linux_helper_permissions decision). Baseline: openai/codex
   HEAD 52baeae.

   PermissionProfile typed form is the protocol line's (CONTRACT
   section 1); [additional_permissions]/[fs_entry] here are the
   entry-level projection the transforms operate on.
   resolve_access precedence (deepest covering entry, most
   Ord at equal depth, deny-glob override, symbolic
   roots) is transcribed in Codex_mount_projection_policy; PathUri
   convention inference beyond Posix/drive-letter stays
   protocol-side. Windows/macOS arms of launch.rs are in
   Codex_seatbelt_windows (P2), Linux arm transcribed here.
   ococ reuse: none applicable (no permission-profile algebra in
   ococ; permission.ml is the approval popup). *)

open Codex_sandbox_policy
module I = Codex_sandbox_integrity

type access = I.file_system_access_mode

type special_path =
  | Root
  | Project_roots of string option (* subpath *)
  | Tmpdir
  | Slash_tmp
  | Minimal
  | Inherited_metadata of string
  | Unknown_special of string

type fs_path =
  | Fs_path of string
  | Fs_glob of string
  | Fs_special of special_path

type fs_entry = { path : fs_path; access : access }

type network_permissions = { enabled : bool option }

type file_system_permissions = {
  entries : fs_entry list;
  glob_scan_max_depth : int option; (* NonZeroUsize upstream *)
}

type additional_permissions = {
  network : network_permissions option;
  file_system : file_system_permissions option;
}

let network_permissions_is_empty n = n.enabled = None
let file_system_permissions_is_empty fs = fs.entries = []

(* AdditionalPermissionProfile::is_empty (protocol models.rs):
   only the outer options count -- Some({enabled: None}) is not
   empty, so merge keeps it.  Inner emptiness is filtered by
   normalize, not here. *)
let additional_permissions_is_empty p =
  p.network = None && p.file_system = None

type path_convention = Posix | Windows

type policy_context = {
  cwd : string;
  workspace_roots : string list;
  user_home_dir : string option;
  temporary_directories : string list option;
  convention : path_convention;
}

(* ---- normalize_additional_permissions ---- *)

let normalize_additional_permissions additional =
  let network =
    match additional.network with
    | Some n when not (network_permissions_is_empty n) -> Some n
    | _ -> None
  in
  match additional.file_system with
  | None -> Ok { network; file_system = None }
  | Some fs ->
      let rec go entries = function
        | [] -> Ok (List.rev entries)
        | entry :: rest ->
            if
              (match entry.path with Fs_glob _ -> true | _ -> false)
              && entry.access <> I.Deny
            then
              Error
                "glob file system permissions only support deny-read entries"
            else if List.mem entry entries then go entries rest
            else go (entry :: entries) rest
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

(* Fs_path convention inference, Posix host subset: absolute POSIX
   paths are Posix; drive-letter paths are Windows. *)
let infer_path_convention path =
  if is_absolute path then Some Posix
  else if
    String.length path >= 3
    && ((path.[0] >= 'A' && path.[0] <= 'Z')
        || (path.[0] >= 'a' && path.[0] <= 'z'))
    && path.[1] = ':' && (path.[2] = '/' || path.[2] = '\\')
  then Some Windows
  else None

let normalize_additional_permissions_with_context additional context =
  match normalize_additional_permissions additional with
  | Error e -> Error e
  | Ok normalized -> (
      match normalized.file_system with
      | None -> Ok normalized
      | Some fs ->
          let bad =
            List.find_opt
              (fun (entry : fs_entry) ->
                match entry.path with
                | Fs_path path ->
                    infer_path_convention path = None
                    || infer_path_convention path
                       <> infer_path_convention context.cwd
                | Fs_glob _ | Fs_special _ -> false)
              fs.entries
          in
          match bad with
          | Some { path = Fs_path path; _ } ->
              Error
                (Printf.sprintf
                   "permission path `%s` does not match executor cwd `%s`"
                   path context.cwd)
          | _ -> Ok normalized)

(* ---- glob scan depth ---- *)

type glob_scan_depth = Bounded of int | Unbounded

let effective_glob_scan_depth entries depth =
  if
    List.exists
      (fun (entry : fs_entry) ->
        entry.access = I.Deny
        && match entry.path with Fs_glob _ -> true | _ -> false)
      entries
  then
    Some (match depth with Some d -> Bounded d | None -> Unbounded)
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

(* merge results land in FileSystemPermissions.glob_scan_max_depth,
   a NonZeroUsize upstream: a merged 0 becomes None. *)
let nonzero_depth = function Some depth when depth > 0 -> Some depth | _ -> None

let merge_permission_entries base permissions =
  List.fold_left
    (fun merged entry ->
      if List.mem entry merged then merged else merged @ [ entry ])
    [] (base @ permissions)

(* ---- merge_permission_profiles ---- *)

let merge_permission_profiles base permissions =
  match permissions with
  | None -> base
  | Some permissions -> (
      match base with
      | None ->
          if additional_permissions_is_empty permissions then None
          else Some permissions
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
          if additional_permissions_is_empty merged then None else Some merged)

(* ---- path resolution helpers ---- *)

let is_root_entry entry = entry.path = Fs_special Root

let access_covers requested granted =
  match granted with
  | I.Read -> I.access_can_read requested
  | I.Write -> I.access_can_write requested
  | I.Deny -> false

(* Lexical PathBuf join normalization: `.` components drop and
   `..` pops the previous component (project_roots subpaths
   like "." or "../outside" in policy_transforms_tests). *)
let normalize_lexical_path path =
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

let resolve_permission_path path context =
  match path with
  | Fs_path path -> Some (normalize_lexical_path path)
  | Fs_glob _ -> None
  | Fs_special Root -> Some "/"
  | Fs_special (Project_roots subpath) -> (
      match context.workspace_roots with
      | [] -> None
      | root :: _ -> (
          match subpath with
          | Some subpath -> Some (normalize_lexical_path (join root subpath))
          | None -> Some root))
  | Fs_special Tmpdir -> (
      match context.temporary_directories with
      | Some (first :: _) -> Some first
      | _ -> None)
  | Fs_special Slash_tmp ->
      if context.convention = Posix then Some "/tmp" else None
  | Fs_special (Minimal | Inherited_metadata _ | Unknown_special _) -> None

let paths_overlap left right =
  path_starts_with left right || path_starts_with right left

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
      (* context.cwd.join(prefix): PathUri join absolutizes
         lexically, collapsing ./.. components. *)
      let joined =
        normalize_lexical_path
          (if is_absolute prefix then prefix else join context.cwd prefix)
      in
      if wildcard_in_segment then Some (Filename.dirname joined)
      else Some joined
  | None ->
      Some
        (normalize_lexical_path
           (if is_absolute pattern then pattern
            else join context.cwd pattern))

(* resolve_access (PathAccessMatcher): a deny-glob match forces
   Deny; otherwise the deepest covering entry wins and at equal
   depth upstream max() over (depth, access) with the derived
   Ord Read < Write < Deny decides (deny beats write, write
   beats read), regardless of entry order; no covering entry
   is Deny.  Depth is lexical component count, never string
   length: an unnormalised spelling must not outrank a deeper
   carve-out.  Round 65 corrected the earlier Deny > Read >
   Write tightening and string-length depth. *)
let access_rank = function I.Read -> 0 | I.Write -> 1 | I.Deny -> 2

let lexical_depth path = List.length (snd (path_components path))

let resolve_access entries path context =
  let deny_glob_matches =
    List.exists
      (fun (entry : fs_entry) ->
        match (entry.path, entry.access) with
        | Fs_glob pattern, I.Deny ->
            I.glob_match
              (if is_absolute pattern then pattern
               else join context.cwd pattern)
              path
        | _ -> false)
      entries
  in
  if deny_glob_matches then I.Deny
  else
    let covering =
      List.filter_map
        (fun (entry : fs_entry) ->
          match resolve_permission_path entry.path context with
          | Some root when path_starts_with path root ->
              Some (lexical_depth root, entry.access)
          | _ -> None)
        entries
    in
    match covering with
    | [] -> I.Deny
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
             I.Read

let read_deny_matcher_of_entries entries context =
  let globs =
    List.filter_map
      (fun (entry : fs_entry) ->
        match (entry.path, entry.access) with
        | Fs_glob pattern, I.Deny ->
            Some
              (if is_absolute pattern then pattern
               else join context.cwd pattern)
        | _ -> None)
      entries
  in
  match globs with [] -> None | _ -> Some { I.deny_globs = globs }

(* ---- materialize context-dependent entries ---- *)

let materialize_cwd_dependent_entry entry context =
  match entry.path with
  | Fs_glob pattern ->
      let is_windows = context.convention = Windows in
      let home_relative =
        if
          String.length pattern >= 2
          && String.sub pattern 0 2 = "~/"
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
                     Fs_glob
                       (normalize_lexical_path
                          (if suffix = "" then home else join home suffix)) })
       | None ->
           Some
             { entry with
               path =
                 Fs_glob
                   (if is_absolute pattern then pattern
                    else normalize_lexical_path (join context.cwd pattern)) })
  | Fs_path _ | Fs_special _ -> Some entry

let materialized_path_entry entry path = { entry with path = Fs_path path }

let materialize_context_dependent_entries entries context =
  let rec go acc = function
    | [] -> Some (List.concat (List.rev acc))
    | entry :: rest -> (
        match entry.path with
        | Fs_special (Project_roots _) ->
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
            if entry.access = I.Deny && resolved = [] then None
            else go (resolved :: acc) rest
        | Fs_special Tmpdir -> (
            match context.temporary_directories with
            | None ->
                if entry.access = I.Deny then None
                else go ([ entry ] :: acc) rest
            | Some dirs ->
                go
                  (List.map (materialized_path_entry entry) dirs :: acc)
                  rest)
        | Fs_special Root -> (
            match resolve_permission_path entry.path context with
            | None -> None
            | Some _ -> go ([ entry ] :: acc) rest)
        | _ -> (
            match materialize_cwd_dependent_entry entry context with
            | Some entry -> go ([ entry ] :: acc) rest
            | None ->
                if entry.access = I.Deny then None else go acc rest))
  in
  go [] entries

(* Resolves cwd-dependent permission entries without filtering
   their authority. Unlike intersection, this preserves narrower
   grants beneath denied paths. *)
let materialize_additional_permissions_with_context additional context =
  let additional =
    match additional.file_system with
    | None -> Ok additional
    | Some fs -> (
        match materialize_context_dependent_entries fs.entries context with
        | None ->
            Error
              (Printf.sprintf "unable to resolve permission path in `%s`"
                 context.cwd)
        | Some entries ->
            Ok
              { additional with
                file_system = Some { fs with entries } })
  in
  match additional with
  | Error e -> Error e
  | Ok additional ->
      normalize_additional_permissions_with_context additional context

(* ---- intersect_permission_profiles_with_context ---- *)

let granted_entry_within_request ~requested ~requested_entries
    ~requested_deny_matcher granted_entry context =
  if
    (not (I.access_can_read granted_entry.access))
    || (granted_entry.path = Fs_special Slash_tmp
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
          infer_path_convention path <> infer_path_convention context.cwd
          || (match requested_deny_matcher with
              | Some matcher -> I.is_local_path_read_denied matcher path
              | None -> false)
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

let deny_entry_constrains_accepted_grant deny_entry accepted_entries context =
  accepted_entries
  |> List.filter (fun (entry : fs_entry) -> I.access_can_read entry.access)
  |> List.exists (fun (entry : fs_entry) ->
         if is_root_entry entry then true
         else
           match resolve_permission_path entry.path context with
           | None -> true
           | Some grant_path -> (
               match deny_entry.path with
               | Fs_glob pattern -> (
                   match glob_static_prefix_path pattern context with
                   | None -> true
                   | Some prefix -> paths_overlap prefix grant_path)
               | Fs_path _ | Fs_special _ -> (
                   match resolve_permission_path deny_entry.path context with
                   | None -> true
                   | Some deny_path -> paths_overlap deny_path grant_path)))

let retain_constraining_deny_entries source_entries accepted_entries context
    output_entries =
  let retained = ref [] in
  let output = ref output_entries in
  List.iter
    (fun (entry : fs_entry) ->
      if entry.access = I.Deny
         && deny_entry_constrains_accepted_grant entry accepted_entries
              context
      then begin
        if not (List.mem entry !output) then output := !output @ [ entry ];
        retained := entry :: !retained
      end)
    source_entries;
  (List.rev !retained, !output)

let intersect_permission_profiles_with_context requested granted context =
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
          ( materialize_context_dependent_entries requested_fs.entries
              context,
            materialize_context_dependent_entries granted_fs.entries context )
        with
        | Some requested_entries, Some granted_entries ->
            let requested_deny_matcher =
              read_deny_matcher_of_entries requested_entries context
            in
            let accepted_entries =
              granted_entries
              |> List.filter (fun (entry : fs_entry) ->
                     granted_entry_within_request ~requested:requested_fs
                       ~requested_entries ~requested_deny_matcher entry
                       context)
              |> List.fold_left
                   (fun acc entry ->
                     if List.mem entry acc then acc else acc @ [ entry ])
                   []
            in
            let requested_retained, entries =
              retain_constraining_deny_entries requested_entries
                accepted_entries context accepted_entries
            in
            let granted_retained, entries =
              retain_constraining_deny_entries granted_entries
                accepted_entries context entries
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

type fs_policy_kind = Restricted | Unrestricted | External_sandbox

type fs_policy = {
  kind : fs_policy_kind;
  entries : fs_entry list;
  glob_scan_max_depth : int option;
}

(* has_full_disk_*_access (protocol permissions.rs): a root
   grant is full only without narrowing entries -- a deny/read
   carveout under a writable root (root_write_policy_with_
   carveouts_still_uses_platform_sandbox), a deny glob, or a
   denied-read restriction under a readable root. A same-target
   write override at higher access un-narrows its entry. *)
let fs_paths_share_target left right =
  match (left, right) with
  | Fs_path a, Fs_path b -> a = b
  | Fs_special a, Fs_special b -> a = b
  | Fs_path path, Fs_special Root | Fs_special Root, Fs_path path ->
      path = "/"
  | Fs_path path, Fs_special Slash_tmp | Fs_special Slash_tmp, Fs_path path ->
      path = "/tmp"
  | Fs_glob a, Fs_glob b -> a = b
  | _ -> false

let has_same_target_write_override entries (entry : fs_entry) =
  List.exists
    (fun (candidate : fs_entry) ->
      I.access_can_write candidate.access
      && access_rank candidate.access > access_rank entry.access
      && fs_paths_share_target candidate.path entry.path)
    entries

let has_write_narrowing_entries policy =
  policy.kind = Restricted
  && List.exists
       (fun (entry : fs_entry) ->
         if I.access_can_write entry.access then false
         else
           match entry.path with
           | Fs_path _ ->
               not (has_same_target_write_override policy.entries entry)
           | Fs_glob _ -> true
           | Fs_special Root -> entry.access = I.Deny
           | Fs_special (Inherited_metadata _) -> true
           | Fs_special (Minimal | Unknown_special _) -> false
           | Fs_special _ ->
               not (has_same_target_write_override policy.entries entry))
       policy.entries

let has_denied_read_restrictions policy =
  policy.kind = Restricted
  && List.exists
       (fun (entry : fs_entry) ->
         entry.access = I.Deny
         &&
         match entry.path with
         | Fs_special (Inherited_metadata _) -> false
         | _ -> true)
       policy.entries

let has_full_disk_write_access policy =
  match policy.kind with
  | Unrestricted | External_sandbox -> true
  | Restricted ->
      List.exists
        (fun (entry : fs_entry) ->
          is_root_entry entry && I.access_can_write entry.access)
        policy.entries
      && not (has_write_narrowing_entries policy)

let has_full_disk_read_access policy =
  match policy.kind with
  | Unrestricted | External_sandbox -> true
  | Restricted ->
      List.exists
        (fun (entry : fs_entry) ->
          is_root_entry entry && I.access_can_read entry.access)
        policy.entries
      && not (has_denied_read_restrictions policy)

let merge_file_system_policy_with_additional (policy : fs_policy)
    (additional : file_system_permissions) =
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

let effective_file_system_sandbox_policy policy additional =
  match additional with
  | None -> policy
  | Some additional -> (
      match additional.file_system with
      | None -> policy
      | Some fs ->
          if file_system_permissions_is_empty fs then policy
          else merge_file_system_policy_with_additional policy fs)

type network_sandbox_policy = Network_restricted | Network_enabled

let network_policy_is_enabled = function
  | Network_enabled -> true
  | Network_restricted -> false

let merge_network_access base additional =
  base
  ||
  match additional.network with
  | Some { enabled = Some enabled } -> enabled
  | _ -> false

let effective_network_sandbox_policy policy additional =
  match additional with
  | Some additional
    when merge_network_access (network_policy_is_enabled policy) additional ->
      Network_enabled
  | Some _ -> Network_restricted
  | None -> policy

let should_require_platform_sandbox policy network
    ~has_managed_network_requirements =
  if has_managed_network_requirements then true
  else if not (network_policy_is_enabled network) then
    policy.kind <> External_sandbox
  else
    match policy.kind with
    | Restricted -> not (has_full_disk_write_access policy)
    | Unrestricted | External_sandbox -> false

(* ---- launch.rs: WrappedSandboxCommand ---- *)

type wrapped_sandbox_command = {
  request : Codex_sandbox_manager.sandbox_exec_request;
  inner_arg_count : int;
  windows_session : bool; (* Some WindowsSessionPolicy upstream *)
}

let wrapped_native argv ~cwd ~env ~arg0 =
  if argv = [] then Error "argv must not be empty"
  else
    Ok
      { inner_arg_count = List.length argv;
        windows_session = false;
        request =
          { command = argv;
            native_program = None;
            attached_fds = [];
            cwd;
            sandbox_policy_cwd = cwd;
            env;
            sandbox = Codex_sandbox_manager.None_type;
            permission_profile_json = "";
            arg0 } }

let wrapped_backend wrapped = wrapped.request.sandbox

let wrapped_integrity_request wrapped sandbox_override =
  I.sandbox_integrity_request_of_exec_request wrapped.request
    ~sandbox_override
    ~permission_profile_json:wrapped.request.permission_profile_json

let strip_suffix list suffix =
  let n = List.length list and m = List.length suffix in
  if m > n then None
  else
    let prefix = List.filteri (fun i _ -> i < n - m) list in
    let tail = List.filteri (fun i _ -> i >= n - m) list in
    if tail = suffix then Some prefix else None

(* shell_script_index: an argv[0] helper may precede the shell
   inside the sandbox. Only the submitted invocation can match,
   never a suffix reaching into the enclosing sandbox launcher. *)
let shell_script_index wrapped expected =
  match wrapped.request.sandbox with
  | Codex_sandbox_manager.Windows_restricted_token
  | Codex_sandbox_manager.Windows_mxc ->
      None
  | Codex_sandbox_manager.None_type
  | Codex_sandbox_manager.Macos_seatbelt
  | Codex_sandbox_manager.Linux_seccomp ->
      if
        List.length expected < 3
        || List.length expected > wrapped.inner_arg_count
      then None
      else
        match strip_suffix wrapped.request.command expected with
        | None -> None
        | Some prefix -> Some (List.length prefix + 2)

let supports_shell_snapshot wrapped expected =
  shell_script_index wrapped expected <> None

(* shell_snapshot_capture_command argv: replace only the matched
   shell script. *)
let shell_snapshot_capture_argv wrapped expected script =
  match shell_script_index wrapped expected with
  | None -> None
  | Some index ->
      Some
        (List.mapi
           (fun i arg -> if i = index then script else arg)
           wrapped.request.command)

let into_command_request wrapped =
  if wrapped.windows_session then
    Error "a native Windows sandbox requires its session launcher"
  else Ok wrapped.request

let into_direct_command_argv wrapped =
  if
    wrapped.request.sandbox
    = Codex_sandbox_manager.Windows_restricted_token
  then Error "a native Windows sandbox requires its session launcher"
  else
    match Codex_sandbox_manager.program_and_args wrapped.request with
    | None -> Error "sandbox command is empty"
    | Some (program, args) -> Ok (program :: args)

(* spawn() inherited-fd merge: request attachments extend the
   caller's inherited fds. *)
let spawn_inherited_fds wrapped options_fds =
  if wrapped.request.attached_fds = [] then options_fds
  else options_fds @ wrapped.request.attached_fds

let spawn_invalid_cwd = "invalid process cwd"
let spawn_missing_program = "missing program for process spawn"

type sandbox_operation =
  | Operation_command
  | Operation_file_system_helper
  | Operation_inherited_terminal of string list (* macOS, P2 *)

(* HelperPolicyKey equality: PathUri equality folds Windows case;
   preserve the exact spelling for case-sensitive directories and
   for validation of incoming path URIs. *)
let helper_policy_key_equal ~source_a ~roots_a ~source_b ~roots_b =
  source_a = source_b && roots_a = roots_b

(* PreparedLaunchPolicy::resolve refusal + helper-policy additions
   (Linux arm): an empty workspace list stays empty, even when the
   policy contains :workspace_roots. *)
let prepared_launch_validate ~is_file_system_helper ~workspace_roots
    ~runtime_readable_paths =
  match workspace_roots with
  | None ->
      if is_file_system_helper || runtime_readable_paths <> [] then
        Error "runtime read access requires explicit workspace roots"
      else Ok ()
  | Some _ -> Ok ()

let native_path_error field error =
  Printf.sprintf "invalid %s: %s" field error

(* File-system helper: :minimal read entry when not full-read, plus
   read grants for runtime paths the policy cannot already read.
   Freeze the materialized rules before testing whether trusted
   helper paths need a read grant. *)
let helper_policy_entries (policy : fs_policy) ~cwd ~runtime_readable_paths =
  let entries = ref policy.entries in
  if not (has_full_disk_read_access policy) then begin
    let minimal = { path = Fs_special Minimal; access = I.Read } in
    if not (List.mem minimal !entries) then
      entries := !entries @ [ minimal ]
  end;
  let context =
    { cwd;
      workspace_roots = [];
      user_home_dir = None;
      temporary_directories = None;
      convention = Posix }
  in
  List.iter
    (fun path ->
      if not (I.access_can_read (resolve_access !entries path context))
      then entries := !entries @ [ { path = Fs_path path; access = I.Read } ])
    runtime_readable_paths;
  !entries

(* ---- linux_policy.rs: binding ---- *)

type bound_cwd = { path : string; identity : string }

type linux_binding = {
  command_cwd : bound_cwd option;
  ceiling : access option;
  implicit_tmpdir_root : string option;
  original_legacy : fs_entry list option;
}

(* for_policy: decide once, after runtime grants have been added.
   Both sandbox selection and the helper use the same decision.
   Keep the original ceiling only when the bound policy would
   exceed it. *)
let linux_binding_for_policy binding policy =
  let ceiling =
    match binding.ceiling with
    | None -> None
    | Some ceiling ->
        if
          has_full_disk_write_access policy
          || ((not (I.access_can_read ceiling))
              && has_full_disk_read_access policy)
        then Some ceiling
        else None
  in
  { binding with ceiling }

let linux_binding_needs_encoding binding = binding.ceiling <> None

let linux_legacy_grants_changed =
  "binding this Linux policy would change legacy Landlock grants"

(* linux_helper_permissions decision: encode a real root grant as
   a Linux path if binding would enable the helper's full-disk
   shortcut. Keep this representation at the helper boundary:
   legacy policies distinguish a writable [/] from the symbolic
   :root grant.  [full_read] is has_full_disk_read_access (a
   denied-read restriction defeats it, so no :root Read entry is
   appended then).  The legacy equivalence check runs whenever an
   original legacy policy was captured, even when the ceiling is
   gone and nothing is encoded: an unrepresentable original must
   stay unrepresentable (Unsupported), never silently pass.
   [legacy_equivalent original encoded] is the injected
   legacy_grants comparison (to_legacy + rebind + semantic
   equivalence upstream); its errors propagate. *)
let linux_helper_encode_entries (entries : fs_entry list) binding
    ~legacy_equivalent =
  match binding with
  | None -> Ok None
  | Some binding ->
      if (not (linux_binding_needs_encoding binding))
         && binding.original_legacy = None
      then Ok None
      else
        let encoded =
          match binding.ceiling with
          | None -> entries
          | Some ceiling ->
              let full_read =
                has_full_disk_read_access
                  { kind = Restricted;
                    entries;
                    glob_scan_max_depth = None }
              in
              let entries =
                List.map
                  (fun (entry : fs_entry) ->
                    if is_root_entry entry && I.access_can_read entry.access
                    then { entry with path = Fs_path "/" }
                    else entry)
                  entries
              in
              if full_read && I.access_can_read ceiling then
                entries @ [ { path = Fs_special Root; access = I.Read } ]
              else entries
        in
        (match binding.original_legacy with
         | None -> Ok ()
         | Some original -> (
             match legacy_equivalent original encoded with
             | Error _ as error -> error
             | Ok true -> Ok ()
             | Ok false -> Error linux_legacy_grants_changed))
        |> (function
             | Error _ as error -> error
             | Ok () ->
                 Ok
                   (match binding.ceiling with
                    | None -> None
                    | Some _ -> Some encoded))

(* bind_linux_paths: give the Linux helper the paths selected by
   the original launch environment. In particular, a relative
   TMPDIR belongs to the command cwd, which can differ from the
   sandbox policy cwd. [home] resolves HOME env / passwd. *)
let home_relative_suffix value =
  if String.length value >= 2 && String.sub value 0 2 = "~/" then
    Some (String.sub value 1 (String.length value - 1))
  else if value = "~" then Some ""
  else None

(* PathUri::validate_config_path_text (Posix arm): only a NUL is
   rejected.  Wording is LegacyAppPathStringError::
   UnsupportedConfigPath with Rust Debug quoting. *)
let unsupported_config_path_error path =
  let buf = Buffer.create (String.length path + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\x00' -> Buffer.add_string buf "\\0"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buf c)
    path;
  Buffer.add_char buf '"';
  Printf.sprintf "unsupported configuration path %s using POSIX path syntax"
    (Buffer.contents buf)

let validate_config_path_text_posix path =
  if String.contains path '\x00' then
    Error (unsupported_config_path_error path)
  else Ok ()

(* PathUri::validate_glob_directory (Posix): a literal directory
   inserted into a glob must carry no glob metacharacters and no
   backslash (which would escape the next pattern character). *)
let validate_glob_directory_posix directory =
  let directory = normalize_lexical_path directory in
  match validate_config_path_text_posix directory with
  | Error _ as error -> error
  | Ok () ->
      if
        String.exists
          (fun c ->
            c = '*' || c = '?' || c = '[' || c = ']' || c = '{' || c = '}'
            || c = '\\')
          directory
      then Error (unsupported_config_path_error directory)
      else Ok directory

(* bind_linux_paths resolve(): validate the text, then
   PathUri::from_host_native_path absolutizes lexically (`.`/`..`/
   duplicate separators collapse, `..` clamps at the root) and
   rejects a relative result. *)
let resolve_bound_path path =
  match validate_config_path_text_posix path with
  | Error _ as error -> error
  | Ok () ->
      if not (is_absolute path) then
        Error (Printf.sprintf "path is not absolute: %s" path)
      else Ok (normalize_lexical_path path)

let bind_linux_paths (entries : fs_entry list) ~command_cwd ~env ~policy_cwd ~home =
  let env_home =
    match List.assoc_opt "HOME" env with
    | Some home when home <> "" -> Some home
    | _ -> home
  in
  let tmpdir =
    match List.assoc_opt "TMPDIR" env with
    | Some tmpdir when tmpdir <> "" -> Some tmpdir
    | _ -> None
  in
  let entries =
    if tmpdir = None then
      List.filter (fun (entry : fs_entry) -> entry.path <> Fs_special Tmpdir) entries
    else entries
  in
  let resolved_cwd = ref None in
  let tmpdir_writes = ref 0 in
  let implicit_tmpdir_root = ref None in
  let rec go acc (entries : fs_entry list) = match entries with
    | [] -> Ok (List.rev acc)
    | entry :: rest -> (
        match entry.path with
        | Fs_special Tmpdir -> (
            match tmpdir with
            | None -> Error "invalid input"
            | Some value ->
                let path =
                  match (home_relative_suffix value, env_home) with
                  | Some suffix, Some home ->
                      let suffix =
                        let rec trim s =
                          if String.length s > 0 && s.[0] = '/' then
                            trim (String.sub s 1 (String.length s - 1))
                          else s
                        in
                        trim suffix
                      in
                      if suffix = "" then home else join home suffix
                  | _ -> value
                in
                let path_result =
                  if is_absolute path then Ok path
                  else
                    (* getcwd in the helper follows symlinks *)
                    match !resolved_cwd with
                    | Some cwd -> Ok (join cwd.path path)
                    | None -> (
                        try
                          let st = Unix.stat command_cwd in
                          let cwd =
                            { path = Unix.realpath command_cwd;
                              identity =
                                Printf.sprintf "%d:%d" st.Unix.st_dev
                                  st.Unix.st_ino }
                          in
                          resolved_cwd := Some cwd;
                          Ok (join cwd.path path)
                        with Unix.Unix_error (e, _, _) ->
                          Error (Unix.error_message e))
                in
                match path_result with
                | Error e -> Error e
                | Ok path -> (
                    match resolve_bound_path path with
                    | Error e -> Error e
                    | Ok path ->
                        if I.access_can_write entry.access then begin
                          incr tmpdir_writes;
                          implicit_tmpdir_root := Some path
                        end;
                        go ({ entry with path = Fs_path path } :: acc) rest))
        | Fs_glob pattern when entry.access = I.Deny -> (
            match home_relative_suffix pattern with
            | None -> go (entry :: acc) rest
            | Some suffix -> (
                match env_home with
                | None ->
                    Error
                      (Printf.sprintf
                         "unable to resolve deny-read glob pattern `%s` without executor home"
                         pattern)
                | Some home ->
                    let directory =
                      if is_absolute home then home
                      else join policy_cwd home
                    in
                    let suffix =
                      let rec trim s =
                        if String.length s > 0 && s.[0] = '/' then
                          trim (String.sub s 1 (String.length s - 1))
                        else s
                      in
                      trim suffix
                    in
                    (* The home directory is inserted into the glob
                       literally: validate_glob_directory rejects
                       metacharacters/backslashes in it, and the
                       joined pattern absolutizes lexically. *)
                    match validate_glob_directory_posix directory with
                    | Error e -> Error e
                    | Ok directory -> (
                        match
                          resolve_bound_path
                            (if suffix = "" then directory
                             else join directory suffix)
                        with
                        | Error e -> Error e
                        | Ok pattern ->
                            go
                              ({ entry with path = Fs_glob pattern } :: acc)
                              rest)))
        | _ -> go (entry :: acc) rest)
  in
  match go [] entries with
  | Error e -> Error e
  | Ok entries ->
      (* An explicit writable grant for the same path keeps its
         repository metadata protections. *)
      let implicit_tmpdir_root =
        match !implicit_tmpdir_root with
        | None -> None
        | Some tmpdir ->
            let writable_grants =
              List.filter
                (fun (entry : fs_entry) ->
                  I.access_can_write entry.access
                  &&
                  match entry.path with
                  | Fs_path path ->
                      is_absolute path
                      && normalize_lexical_path path = tmpdir
                  | Fs_special Root -> tmpdir = "/"
                  | _ -> false)
                entries
            in
            if List.length writable_grants = !tmpdir_writes then
              Some tmpdir
            else None
      in
      Ok (entries, !resolved_cwd, implicit_tmpdir_root)

(* bind_linux_policy_environment: freezing :tmpdir can make it
   alias an existing rule in either direction. Keep the approved
   policy's process confinement even if its concrete grants now
   look broader. *)
let bind_linux_policy_environment (entries : fs_entry list) ~command_cwd ~env ~policy_cwd
    ~legacy_landlock ~home =
  let binds_tmpdir =
    List.exists (fun (entry : fs_entry) -> entry.path = Fs_special Tmpdir) entries
  in
  let policy =
    { kind = Restricted; entries; glob_scan_max_depth = None }
  in
  let full_disk_access_ceiling =
    if (not binds_tmpdir) || has_full_disk_write_access policy then None
    else if has_full_disk_read_access policy then Some I.Read
    else Some I.Deny
  in
  let check_legacy =
    legacy_landlock
    && (binds_tmpdir
        || List.exists
             (fun (entry : fs_entry) ->
               match entry.path with
               | Fs_glob pattern ->
                   entry.access = I.Deny
                   && home_relative_suffix pattern <> None
               | _ -> false)
             entries)
  in
  let original_legacy = if check_legacy then Some entries else None in
  match bind_linux_paths entries ~command_cwd ~env ~policy_cwd ~home with
  | Error e -> Error e
  | Ok (entries, command_cwd_bound, implicit_tmpdir_root) ->
      let binding =
        if
          full_disk_access_ceiling <> None || check_legacy
          || command_cwd_bound <> None || implicit_tmpdir_root <> None
        then
          Some
            { command_cwd = command_cwd_bound;
              ceiling = full_disk_access_ceiling;
              implicit_tmpdir_root;
              original_legacy }
        else None
      in
      Ok (entries, binding)

(* ---- manager.rs: SandboxManager + transform decisions ---- *)

module M = Codex_sandbox_manager

type sandbox_manager = {
  executor_path_convention : path_convention option;
  linux_sandbox_pid_namespace : M.linux_sandbox_pid_namespace;
  linux_sandbox_transparent_tcp : bool;
  operation : sandbox_operation;
  policy_cache_capacity : int option;
}

let sandbox_manager_new =
  { executor_path_convention = None;
    linux_sandbox_pid_namespace = M.Isolate;
    linux_sandbox_transparent_tcp = false;
    operation = Operation_command;
    policy_cache_capacity = None }

let sandbox_manager_with_executor_path_convention manager convention =
  { manager with executor_path_convention = Some convention }

(* Creates a manager that applies the narrower runtime profile
   required by filesystem helpers. *)
let sandbox_manager_for_file_system_helpers =
  { sandbox_manager_new with
    operation = Operation_file_system_helper;
    policy_cache_capacity = Some 64 }

(* Prepare commands that inherit the controlling terminal. On
   macOS this also grants access to the named Unix sockets and
   denies terminal input injection (P2 there; no-op on Linux). *)
let sandbox_manager_for_inherited_terminal _allow_unix_sockets =
  sandbox_manager_new

(* Applies a trusted executor startup policy, never a command or
   repository setting. *)
let sandbox_manager_with_pid_namespace manager mode =
  { manager with linux_sandbox_pid_namespace = mode }

(* Route managed Linux command traffic through the transparent TCP
   adapter. *)
let sandbox_manager_with_transparent_tcp manager enabled =
  { manager with linux_sandbox_transparent_tcp = enabled }

let get_platform_sandbox ~windows_sandbox_enabled =
  (* Linux host *)
  ignore windows_sandbox_enabled;
  Some M.Linux_seccomp

(* Returns whether the request needs a sandbox, independently of
   whether this host can provide a concrete sandbox
   implementation. *)
let manager_should_sandbox _manager policy network preference
    ~has_managed_network_requirements =
  match preference with
  | M.Forbid -> false
  | M.Require -> true
  | M.Auto ->
      should_require_platform_sandbox policy network
        ~has_managed_network_requirements

let manager_select_initial manager policy network preference
    ~windows_sandbox_type ~has_managed_network_requirements =
  if
    not
      (manager_should_sandbox manager policy network preference
         ~has_managed_network_requirements)
  then M.None_type
  else
    match
      get_platform_sandbox
        ~windows_sandbox_enabled:(windows_sandbox_type <> M.None_type)
    with
    | Some sandbox -> sandbox
    | None -> M.None_type

(* transform(): runtime readable paths from executor executables.
   Only executor-provisioned helpers can receive runtime read
   access. *)
let transform_runtime_readable_paths ~is_file_system_helper
    ~use_legacy_landlock ~executables ~arg0_present =
  match executables with
  | M.Launcher _ -> []
  | M.Executor { codex; linux_sandbox; arg0 = _ } ->
      if is_file_system_helper then
        if use_legacy_landlock then []
        else
          codex
          :: (match linux_sandbox with
              | Some path when path <> codex -> [ path ]
              | _ -> [])
      else begin
        (* Linux host: codex always, linux_sandbox when present *)
        ignore arg0_present;
        codex
        :: (match linux_sandbox with Some path -> [ path ] | None -> [])
      end

let transform_validate_helper_network ~is_file_system_helper ~has_proxy
    ~enforce_managed_network ~has_managed_network_route =
  if
    is_file_system_helper
    && (has_proxy || enforce_managed_network || has_managed_network_route)
  then Error "filesystem helpers cannot use managed networking"
  else Ok ()

(* Auto preference upgrades to Require when the Linux binding
   needs root-grant encoding. *)
let transform_effective_preference preference ~linux_binding_needs_encoding =
  if preference = M.Auto && linux_binding_needs_encoding then M.Require
  else preference

let transform_backend selection manager policy network
    ~has_managed_network_requirements =
  match selection with
  | M.Explicit sandbox -> Ok sandbox
  | M.Platform { preference; windows_sandbox } ->
      let sandbox =
        manager_select_initial manager policy network preference
          ~windows_sandbox_type:windows_sandbox
          ~has_managed_network_requirements
      in
      if preference = M.Require && sandbox = M.None_type then
        Error M.Sandbox_unavailable
      else Ok sandbox

let transform_validate_inherited_metadata ~has_inherited_metadata ~backend
    ~use_legacy_landlock =
  if
    has_inherited_metadata
    && ((backend <> M.Linux_seccomp && backend <> M.Macos_seatbelt)
        || (backend = M.Linux_seccomp && use_legacy_landlock))
  then Error "sandbox cannot enforce inherited metadata boundaries"
  else Ok ()

let transform_validate_helper_backend ~is_file_system_helper ~backend =
  if is_file_system_helper && backend = M.None_type then
    Error M.Sandbox_unavailable
  else Ok ()

(* sandbox_exe selection from executables (Linux host). *)
let transform_sandbox_exe = function
  | M.Launcher path -> path
  | M.Executor { linux_sandbox; _ } -> linux_sandbox

(* Managed network route retention: only enforced routes (or
   seatbelt) survive into the backend. *)
let transform_retain_managed_network ~has_route ~enforce_managed_network
    ~backend =
  has_route && (enforce_managed_network || backend = M.Macos_seatbelt)

let transform_mxc_validate ~mxc_available ~enforce_managed_network
    ~has_managed_network =
  if not mxc_available then
    Error "native MXC is unavailable on this executor"
  else if enforce_managed_network && not has_managed_network then
    Error "managed networking requires an executor-local proxy"
  else Ok ()

let windows_wrapper_setup_env_allowlist =
  [ "USERNAME"; "USERPROFILE"; "SYSTEMROOT" ]
(* ShellExecuteExW needs SystemRoot to elevate the setup helper.
   Windows-only (P2); registered. *)

(* with_managed_mitm_ca_readable_root: add the trust bundle as a
   readable root when present. *)
let with_managed_mitm_ca_readable_root policy bundle_path =
  match bundle_path with
  | None -> policy
  | Some path ->
      let entry = { path = Fs_path path; access = I.Read } in
      if List.mem entry policy.entries then policy
      else { policy with entries = policy.entries @ [ entry ] }

(* SandboxExecRequest hash inputs: the arguments include the
   platform policy. Derived equality checks every launch field,
   including the environment, even when the arguments match. *)
let exec_request_hash_inputs (req : M.sandbox_exec_request) =
  (req.command, req.sandbox_policy_cwd)

(* ---- linux.rs: mode + prepare decisions ---- *)

type linux_sandbox_mode =
  | Bubblewrap_mode of { managed_network_json : string option }
  | Legacy_landlock_mode

(* Proxy routing needs bubblewrap's isolated network namespace. *)
let uses_legacy_landlock ~requested ~enforce_managed_network =
  requested && not enforce_managed_network

let linux_sandbox_mode_resolve ~use_legacy_landlock ~managed_network_json =
  if
    uses_legacy_landlock ~requested:use_legacy_landlock
      ~enforce_managed_network:(managed_network_json <> None)
  then Legacy_landlock_mode
  else Bubblewrap_mode { managed_network_json }

(* ensure_supported_on_wsl1 *)
let linux_mode_ensure_supported_on_wsl1 mode policy =
  let requires_bubblewrap =
    match mode with
    | Bubblewrap_mode { managed_network_json } ->
        managed_network_json <> None
        || not (has_full_disk_write_access policy)
    | Legacy_landlock_mode -> false
  in
  if requires_bubblewrap then Error M.Wsl1_unsupported_for_bubblewrap
  else Ok ()

let codex_linux_sandbox_arg0 = "codex-linux-sandbox"

(* Rust Path::file_name: the last Normal component; a trailing
   `.` is skipped, a trailing `..` or a bare root yields None. *)
let rust_file_name path =
  let parts =
    String.split_on_char '/' path |> List.filter (fun part -> part <> "")
  in
  let rec last = function
    | [] -> None
    | [ ".." ] -> None
    | [ "." ] -> None
    | [ part ] -> Some part
    | _ :: rest -> last rest
  in
  (* `a/b/.` has file_name `b`: drop trailing `.` components,
     but a lone `.`/`..` stays None via [last]. *)
  let rec drop_trailing_dots = function
    | [] -> []
    | [ "." ] as single -> single
    | parts -> (
        match List.rev parts with
        | "." :: rest -> drop_trailing_dots (List.rev rest)
        | _ -> parts)
  in
  last (drop_trailing_dots parts)

(* Path::to_str: None unless the bytes are valid UTF-8. *)
let path_is_valid_utf8 s =
  let n = String.length s in
  let cont i = i < n && Char.code s.[i] land 0xC0 = 0x80 in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xC2 && c <= 0xDF then cont (i + 1) && go (i + 2)
      else if c = 0xE0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0xA0
        && Char.code s.[i + 1] <= 0xBF
        && cont (i + 2) && go (i + 3)
      else if (c >= 0xE1 && c <= 0xEC) || c = 0xEE || c = 0xEF then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c = 0xED then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80
        && Char.code s.[i + 1] <= 0x9F
        && cont (i + 2) && go (i + 3)
      else if c = 0xF0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x90
        && Char.code s.[i + 1] <= 0xBF
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c >= 0xF1 && c <= 0xF3 then
        cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c = 0xF4 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80
        && Char.code s.[i + 1] <= 0x8F
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else false
  in
  go 0

(* Linux::prepare arg0: the exe path itself only when it is valid
   UTF-8 and its file_name is the helper basename. *)
let linux_helper_arg0 exe =
  if
    path_is_valid_utf8 exe
    && rust_file_name exe = Some codex_linux_sandbox_arg0
  then exe
  else codex_linux_sandbox_arg0

(* --transparent-tcp is emitted only with a managed route whose
   context requests it or when the manager flag is set on a routed
   launch: route.is_some_and(|ctx| ctx.transparent_tcp || flag).
   Without a route the flag alone emits nothing. *)
let transparent_tcp_emitted ~route_transparent_tcp ~manager_transparent_tcp =
  match route_transparent_tcp with
  | None -> false
  | Some context_flag -> context_flag || manager_transparent_tcp

(* create_linux_sandbox_command_args_for_permission_profile: the
   profile JSON flag is emitted before helper feature flags so the
   argv order matches the helper's CLI shape. A managed context
   selects proxy isolation; a default context keeps its
   restrictive policy when an older caller supplies no additional
   details. *)
let create_linux_sandbox_command_args ~command ~command_cwd
    ~permission_profile_json ~sandbox_policy_cwd mode =
  [ "--sandbox-policy-cwd"; sandbox_policy_cwd; "--command-cwd";
    command_cwd; "--permission-profile"; permission_profile_json ]
  @ (match mode with
     | Bubblewrap_mode { managed_network_json = Some context } ->
         [ "--managed-network"; context ]
     | Bubblewrap_mode { managed_network_json = None } -> []
     | Legacy_landlock_mode -> [ "--use-legacy-landlock" ])
  @ [ "--" ] @ command

(* Linux::prepare argv assembly: only the outer launcher builds
   mounts. An older helper can still read the ordinary profile and
   enforce the frozen literal paths. Feature flags insert at the
   front in upstream order (transparent-tcp, inherit-pid-namespace,
   expected-cwd-identity end up outermost-first). *)
let linux_prepare_argv ~sandbox_exe ~command ~command_cwd
    ~permission_profile_json ~sandbox_policy_cwd ~mode ~bound_cwd_identity
    ~inherit_pid_namespace ~transparent_tcp =
  match sandbox_exe with
  | None -> Error M.Missing_linux_sandbox_executable
  | Some exe ->
      let args =
        create_linux_sandbox_command_args ~command ~command_cwd
          ~permission_profile_json ~sandbox_policy_cwd mode
      in
      let args =
        match bound_cwd_identity with
        | Some identity ->
            Printf.sprintf "--expected-cwd-identity=%s" identity :: args
        | None -> args
      in
      let args =
        (* Only the startup opt-in requires a helper that
           understands PID inheritance. *)
        if inherit_pid_namespace then "--inherit-pid-namespace" :: args
        else args
      in
      let args =
        if transparent_tcp then "--transparent-tcp" :: args else args
      in
      (* Without bwrap --argv0, the Linux helper uses its own
         argv[0] as the inner executable. *)
      Ok (exe :: args, linux_helper_arg0 exe)

(* pinned::prepare self-helper rewrite (gate: codex_linux_pin_
   sandbox_helpers): command[0] becomes /proc/self/exe with the
   pin flag, sealed-bundle flag, and route-report fd inserted. *)
type sealed_bwrap_state =
  | Sealed_pending
  | Sealed_ready of int option
  | Sealed_rejected
  | Sealed_unsupported

let pinned_prepare_argv command ~saved_exe ~sealed ~route_report_fd =
  match command with
  | [] -> command
  | _program :: rest ->
      let flags =
        [ Printf.sprintf "--pin-inner-helper-with-fallback=%s" saved_exe ]
      in
      let bundle_flag =
        match sealed with
        | Sealed_ready (Some fd) ->
            [ Printf.sprintf "--bundled-bwrap-fd=%d" fd ]
        | Sealed_unsupported -> [ "--allow-unsealed-bwrap" ]
        | Sealed_rejected -> [ "--bundled-bwrap-rejected" ]
        | Sealed_pending | Sealed_ready None -> []
      in
      let route_flag =
        match route_report_fd with
        | Some fd -> [ Printf.sprintf "--inner-route-fd=%d" fd ]
        | None -> []
      in
      (* upstream inserts bundle/route flags at index 2, so the
         last inserted ends up first *)
      "/proc/self/exe" :: flags @ route_flag @ bundle_flag @ rest

(* pinned::prepare attached fds: the sealed bundle fd is pushed
   before the route-report fd, even though the route flag is
   inserted ahead of the bundle flag in argv.  native_program is
   cleared on every gated rewrite. *)
let pinned_prepare command ~saved_exe ~sealed ~route_report_fd =
  let argv = pinned_prepare_argv command ~saved_exe ~sealed ~route_report_fd in
  let attached_fds =
    (match sealed with Sealed_ready (Some fd) -> [ fd ] | _ -> [])
    @ (match route_report_fd with Some fd -> [ fd ] | None -> [])
  in
  (argv, attached_fds, None)

(* SealedBwrap transition on a Pending seal attempt: Ok settles
   Ready, InvalidData settles Rejected, Unsupported settles
   Unsupported, and any other error stays Pending so the next
   gated launch retries the seal. *)
let pinned_seal_transition = function
  | Ok file -> Sealed_ready file
  | Error `Invalid_data -> Sealed_rejected
  | Error `Unsupported -> Sealed_unsupported
  | Error `Other -> Sealed_pending

let pinned_seal_outcome = function
  | Ok (Some _) -> Some "sealed"
  | Ok None -> None
  | Error `Unsupported -> Some "unsupported"
  | Error `Other -> Some "error"

let pinned_seal_metric = "codex.linux_sandbox.bwrap_seal.duration"
let pinned_gate = "codex_linux_pin_sandbox_helpers"
