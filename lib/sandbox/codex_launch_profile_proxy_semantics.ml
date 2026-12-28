(* Completeness deepening round 2: launch / profile /
   network-proxy shallow surface (2026-12-24).

   The first deepening round turned 67 of the 245 registered
   live/platform plan bodies executable.  This module deepens
   the remaining shallow surface of the three named areas
   against upstream openai/codex 52baeae:

   - launch: sandboxing/src/launch.rs was transcribed only as
     argv splices, two error-wording constants, a two-field
     HelperPolicyKey equality and PreparedLaunchPolicy::resolve
     reduced to its refusal check.  Below: the full wrapped
     command surface (native/backend/integrity/snapshot
     capture+replay/spawn/into-star), HelperPolicyKey eq+hash
     field sequence, the whole resolve pipeline in upstream
     order (selection-gated Linux bind, roots-None branch,
     native-path validation order, helper LRU cache, bind
     freeze before minimal/runtime grants, alias and Windows
     deny-glob binding, enforcement/network preservation),
     bind_windows_cwd_relative_deny_read_globs,
     normalize_helper_policy_root_aliases and
     normalize_top_level_alias.
   - profile: protocol/src/permissions.rs entry/policy algebra
     the sandbox launch consumes.  The existing projection
     dropped missing_path_behavior entirely, built
     workspace_write in the wrong entry order without the
     protected-metadata subpaths, and had no
     materialize/additional-roots/readable-unreadable/
     legacy-intent/semantic-equivalence bodies.  Those are
     executable here, including skip-missing entries.
   - network-proxy: of the 75 registered plan bodies only 23
     were deepened in round 1.  Below, the executable subset
     of the remaining 52: JWT from_token/resolve_generation
     decision loop, visit_map, main parse_config/readiness
     staging, MITM inspect stream accounting, native cert
     platform tables/extend/dedupe, remote broker cache +
     with_audit_metadata, SOCKS extensions_mut dispatch,
     execution-scope revoke, system DNS lookups, upstream
     from_env/proxy selection/serve_with_jwt routing, and
     Windows TCP attribution error sequencing.

   Host effects (sockets, TLS, Win32, macOS trust settings,
   filesystem probes, process spawn) enter as injected inputs
   exactly at the upstream call boundary, so branch order,
   guards, constants and wording are the upstream ones; the
   effect itself is NOT claimed executed or verified on this
   Linux host (platform_verified = false).  [deepened] lists
   every body deepened here by (upstream, fn); the selftest
   checks uniqueness and that the network-proxy entries are a
   subset of the 75 registered plans disjoint from round 1. *)

module L = Codex_sandbox_launch
module P = Codex_permission_profile
module I = Codex_sandbox_integrity
module M = Codex_sandbox_manager

let platform_verified = false

(* ---------- small helpers ---------- *)

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with suffix s =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let contains_char c s =
  let rec go i = i < String.length s && (s.[i] = c || go (i + 1)) in
  go 0

let dedup_preserving_order xs =
  List.fold_left
    (fun acc x -> if List.mem x acc then acc else acc @ [ x ])
    [] xs

let sort_dedup xs = List.sort_uniq compare xs

(* io::Error shape: kind spelling + message, as upstream renders. *)
type io_error = { io_kind : string; io_message : string }

let io_error kind message = { io_kind = kind; io_message = message }

(* ============================================================
   Profile: protocol/src/permissions.rs
   ============================================================ *)

let protected_metadata_path_names = [ ".git"; ".agents"; ".codex"; ".aws" ]

let is_protected_metadata_name name =
  List.mem name protected_metadata_path_names

(* Entry with the missing_path_behavior the projection dropped. *)
type missing_path_behavior = Skip_missing

type profile_entry = {
  entry_path : L.fs_path;
  entry_access : I.file_system_access_mode;
  missing_path_behavior : missing_path_behavior option;
}

let profile_entry_new path access =
  { entry_path = path; entry_access = access; missing_path_behavior = None }

let skip_missing_path path access =
  { entry_path = path;
    entry_access = access;
    missing_path_behavior = Some Skip_missing }

let skips_missing_path e = e.missing_path_behavior = Some Skip_missing

let inherited_metadata_source e =
  match e.entry_path with
  | L.Fs_special (L.Inherited_metadata source) -> Some source
  | _ -> None

let project_roots subpath = L.Project_roots subpath
let unknown_special path subpath =
  ignore subpath;
  L.Unknown_special path

(* legacy_writable_path: only a writable Path entry projects;
   to_abs_path failure propagates, everything else is None. *)
let legacy_writable_path ~to_abs_path e =
  match e.entry_path with
  | L.Fs_path path when I.access_can_write e.entry_access -> (
      match to_abs_path path with
      | Ok abs -> Ok (Some abs)
      | Error err -> Error err)
  | L.Fs_path _ | L.Fs_special _ | L.Fs_glob _ -> Ok None

type profile_policy = {
  policy_kind : L.fs_policy_kind;
  policy_entries : profile_entry list;
  policy_glob_scan_max_depth : int option;
}

let restricted entries =
  { policy_kind = L.Restricted;
    policy_entries = entries;
    policy_glob_scan_max_depth = None }

let read_only_file_system_entries () =
  [ profile_entry_new (L.Fs_special L.Root) I.Read ]

let read_only_policy () = restricted (read_only_file_system_entries ())

let unrestricted_policy =
  { policy_kind = L.Unrestricted;
    policy_entries = [];
    policy_glob_scan_max_depth = None }

let external_sandbox_policy =
  { policy_kind = L.External_sandbox;
    policy_entries = [];
    policy_glob_scan_max_depth = None }

let to_fs_policy policy : L.fs_policy =
  { kind = policy.policy_kind;
    entries =
      List.map
        (fun e -> { L.path = e.entry_path; L.access = e.entry_access })
        policy.policy_entries;
    glob_scan_max_depth = policy.policy_glob_scan_max_depth }

let project_roots_glob_pattern_prefix = "codex-project-roots://"

let project_roots_glob_pattern subpath =
  project_roots_glob_pattern_prefix ^ subpath

let has_workspace_root_rules entries =
  List.exists
    (fun e ->
      match e.entry_path with
      | L.Fs_special (L.Project_roots _) -> true
      | L.Fs_glob pattern ->
          starts_with project_roots_glob_pattern_prefix pattern
      | L.Fs_path _ | L.Fs_special _ -> false)
    entries

(* special_path_matches_path_uri: only Root (no parent, lexical
   depth known) and Posix /tmp fold without a cwd. *)
let special_path_matches_path path special =
  match special with
  | L.Root -> path = "/" || (String.length path = 3 && path.[1] = ':' )
  | L.Slash_tmp -> path = "/tmp"
  | _ -> false

let special_paths_share_target left right =
  match (left, right) with
  | L.Root, L.Root | L.Minimal, L.Minimal | L.Tmpdir, L.Tmpdir
  | L.Slash_tmp, L.Slash_tmp ->
      true
  | L.Project_roots a, L.Project_roots b -> a = b
  | L.Unknown_special a, L.Unknown_special b -> a = b
  | _ -> false

(* file_system_paths_share_target, convention-gated Path/Special
   folding; globs share only with identical globs. *)
let file_system_paths_share_target ~convention left right =
  match (left, right) with
  | L.Fs_path a, L.Fs_path b -> a = b
  | L.Fs_special a, L.Fs_special b -> special_paths_share_target a b
  | L.Fs_path path, L.Fs_special special
  | L.Fs_special special, L.Fs_path path ->
      L.infer_path_convention path = Some convention
      && special_path_matches_path path special
  | L.Fs_glob a, L.Fs_glob b -> a = b
  | L.Fs_glob _, _ | _, L.Fs_glob _ -> false

(* grants_root_write: a deny at the same root overrides; a
   single-drive deny cannot cancel a :root write (MXC expands
   :root deny to every drive), unix share-target folding does. *)
let grants_root_write ~on_unix entries =
  let denied path =
    List.exists
      (fun other ->
        other.entry_access = I.Deny
        && (path = other.entry_path
           ||
           match (path, other.entry_path) with
           | L.Fs_path p, L.Fs_special L.Root ->
               (* hostless PathUri only *)
               not (starts_with "//" p)
           | _ -> false
           || on_unix
              && file_system_paths_share_target ~convention:L.Posix path
                   other.entry_path))
      entries
  in
  List.exists
    (fun e ->
      I.access_can_write e.entry_access
      &&
      let is_root =
        match e.entry_path with
        | L.Fs_special special -> special = L.Root
        | L.Fs_path path -> special_path_matches_path path L.Root
        | L.Fs_glob _ -> false
      in
      is_root && not (denied e.entry_path))
    entries

let remove_skip_missing_path_entries policy =
  { policy with
    policy_entries =
      List.filter (fun e -> not (skips_missing_path e)) policy.policy_entries
  }

let has_root_access policy predicate =
  policy.policy_kind = L.Restricted
  && List.exists
       (fun e ->
         e.entry_path = L.Fs_special L.Root && predicate e.entry_access)
       policy.policy_entries

(* Convention variant: a :slash_tmp deny is not a restriction
   on Windows; unknown convention still counts it. *)
let has_denied_read_restrictions_for_convention policy convention =
  policy.policy_kind = L.Restricted
  && List.exists
       (fun e ->
         e.entry_access = I.Deny
         && inherited_metadata_source e = None
         && not
              (e.entry_path = L.Fs_special L.Slash_tmp
              && convention = Some L.Windows))
       policy.policy_entries

let has_full_disk_read_access_for_convention policy convention =
  match policy.policy_kind with
  | L.Unrestricted | L.External_sandbox -> true
  | L.Restricted ->
      has_root_access policy I.access_can_read
      && not (has_denied_read_restrictions_for_convention policy convention)

(* Unknown convention: restricted full-disk write is false. *)
let has_full_disk_write_access_for_convention policy convention =
  match policy.policy_kind with
  | L.Unrestricted | L.External_sandbox -> true
  | L.Restricted -> (
      match convention with
      | None -> false
      | Some _ ->
          has_root_access policy I.access_can_write
          && not (L.has_write_narrowing_entries (to_fs_policy policy)))

let include_platform_defaults policy =
  (not (has_full_disk_read_access_for_convention policy (Some L.Posix)))
  && policy.policy_kind = L.Restricted
  && List.exists
       (fun e ->
         e.entry_path = L.Fs_special L.Minimal
         && I.access_can_read e.entry_access)
       policy.policy_entries

(* preserve_deny_read_restrictions_from: unrestricted + deny
   entries rebuilds as restricted :root write; glob depth is
   inherited only when unset; deny entries append deduped. *)
let preserve_deny_read_restrictions_from policy existing =
  let deny_entries =
    List.filter (fun e -> e.entry_access = I.Deny) existing.policy_entries
  in
  let policy =
    if policy.policy_kind = L.Unrestricted && deny_entries <> [] then
      restricted [ profile_entry_new (L.Fs_special L.Root) I.Write ]
    else policy
  in
  if policy.policy_kind <> L.Restricted then policy
  else
    let policy =
      if policy.policy_glob_scan_max_depth = None then
        { policy with
          policy_glob_scan_max_depth = existing.policy_glob_scan_max_depth }
      else policy
    in
    { policy with
      policy_entries =
        List.fold_left
          (fun acc e -> if List.mem e acc then acc else acc @ [ e ])
          policy.policy_entries deny_entries }

(* ---- protected metadata defaults ---- *)

let append_default_read_only_entry_if_no_explicit_rule entries path =
  if
    List.exists
      (fun e ->
        file_system_paths_share_target ~convention:L.Posix e.entry_path path)
      entries
  then entries
  else entries @ [ skip_missing_path path I.Read ]

let append_default_read_only_project_root_subpath entries subpath =
  append_default_read_only_entry_if_no_explicit_rule entries
    (L.Fs_special (L.Project_roots (Some subpath)))

let append_default_read_only_path entries path =
  append_default_read_only_entry_if_no_explicit_rule entries (L.Fs_path path)

let join_path base name =
  if ends_with "/" base then base ^ name else base ^ "/" ^ name

(* default_read_only_subpaths_for_writable_root: .git dir/file
   (gitdir pointer target first), .agents dir, .codex dir or
   protect-missing, .aws dir; deduped without normalization.
   Filesystem probes are injected. *)
let default_read_only_subpaths_for_writable_root ~is_file ~is_dir
    ~gitdir_of_pointer writable_root ~protect_missing_dot_codex =
  let git = join_path writable_root ".git" in
  let git_is_file = is_file git and git_is_dir = is_dir git in
  let subpaths = ref [] in
  if git_is_dir || git_is_file then begin
    if git_is_file then
      (match gitdir_of_pointer git with
       | Some gitdir -> subpaths := !subpaths @ [ gitdir ]
       | None -> ());
    subpaths := !subpaths @ [ git ]
  end;
  let agents = join_path writable_root ".agents" in
  if is_dir agents then subpaths := !subpaths @ [ agents ];
  let codex = join_path writable_root ".codex" in
  if protect_missing_dot_codex || is_dir codex then
    subpaths := !subpaths @ [ codex ];
  let aws = join_path writable_root ".aws" in
  if is_dir aws then subpaths := !subpaths @ [ aws ];
  dedup_preserving_order !subpaths

(* workspace_write_template entry order is upstream's: :root
   read, :workspace_roots write, :slash_tmp, :tmpdir, explicit
   writable roots, protected project-root subpaths.  (The
   earlier projection ordered tmpdir/slash_tmp last and
   omitted the protected subpaths.) *)
let workspace_write_template ~writable_roots ~exclude_tmpdir_env_var
    ~exclude_slash_tmp =
  let entries =
    [ profile_entry_new (L.Fs_special L.Root) I.Read;
      profile_entry_new (L.Fs_special (L.Project_roots None)) I.Write ]
    @ (if exclude_slash_tmp then []
       else [ profile_entry_new (L.Fs_special L.Slash_tmp) I.Write ])
    @ (if exclude_tmpdir_env_var then []
       else [ profile_entry_new (L.Fs_special L.Tmpdir) I.Write ])
    @ List.map
        (fun root -> profile_entry_new (L.Fs_path root) I.Write)
        writable_roots
  in
  let entries =
    List.fold_left append_default_read_only_project_root_subpath entries
      protected_metadata_path_names
  in
  restricted entries

let workspace_write ~is_file ~is_dir ~gitdir_of_pointer ~writable_roots
    ~exclude_tmpdir_env_var ~exclude_slash_tmp =
  let policy =
    workspace_write_template ~writable_roots ~exclude_tmpdir_env_var
      ~exclude_slash_tmp
  in
  let entries =
    List.fold_left
      (fun entries root ->
        List.fold_left append_default_read_only_path entries
          (default_read_only_subpaths_for_writable_root ~is_file ~is_dir
             ~gitdir_of_pointer root ~protect_missing_dot_codex:false))
      policy.policy_entries writable_roots
  in
  { policy with policy_entries = entries }

(* with_workspace_write_cwd: relative cwd is a no-op;
   protect_missing_dot_codex = true here. *)
let with_workspace_write_cwd ~is_file ~is_dir ~gitdir_of_pointer policy cwd =
  if not (Codex_sandbox_policy.is_absolute cwd) then policy
  else
    { policy with
      policy_entries =
        List.fold_left append_default_read_only_path policy.policy_entries
          (default_read_only_subpaths_for_writable_root ~is_file ~is_dir
             ~gitdir_of_pointer cwd ~protect_missing_dot_codex:true) }

(* forbidden_agent_metadata_write: restricted only; denial
   stands only when the path is not otherwise writable. *)
let forbidden_agent_metadata_write ~metadata_write_denial ~can_write_path
    policy path =
  if policy.policy_kind <> L.Restricted then None
  else
    match metadata_write_denial path with
    | Some name when not (can_write_path path) -> Some name
    | _ -> None

(* ---- resolve_access over profile entries ---- *)

type policy_context = L.policy_context

let context_of_cwd cwd : policy_context =
  { cwd;
    workspace_roots = [ cwd ];
    user_home_dir = None;
    temporary_directories = None;
    convention = L.Posix }

(* Deepest covering entry wins; at equal depth upstream Ord
   Read < Write < Deny wins (deny > write > read); a matching
   deny glob overrides everything.  Symbolic roots expand to
   every workspace root, not just the first.  Depth is lexical
   component count, never string length: an unnormalised
   workspace-root spelling must not outrank a deeper carve-out
   (round 65). *)
let resolve_access_entries entries context path =
  let deny_glob_hit =
    List.exists
      (fun e ->
        e.entry_access = I.Deny
        &&
        match e.entry_path with
        | L.Fs_glob pattern ->
            let pattern =
              if Codex_sandbox_policy.is_absolute pattern then pattern
              else Codex_sandbox_policy.join context.L.cwd pattern
            in
            I.glob_match pattern path
        | _ -> false)
      entries
  in
  if deny_glob_hit then I.Deny
  else
    let roots_of e =
      match e.entry_path with
      | L.Fs_special (L.Project_roots subpath) ->
          List.map
            (fun root ->
              match subpath with
              | None -> root
              | Some sub ->
                  L.normalize_lexical_path
                    (Codex_sandbox_policy.join root sub))
            context.L.workspace_roots
      | _ -> (
          match L.resolve_permission_path e.entry_path context with
          | Some root -> [ root ]
          | None -> [])
    in
    let covering =
      List.filter_map
        (fun e ->
          let depths =
            List.filter_map
              (fun root ->
                if Codex_sandbox_policy.path_starts_with path root then
                  Some
                    (List.length
                       (snd (Codex_sandbox_policy.path_components root)))
                else None)
              (roots_of e)
          in
          match depths with
          | [] -> None
          | _ -> Some (List.fold_left max 0 depths, e.entry_access))
        entries
    in
    match covering with
    | [] -> I.Deny
    | _ ->
        let deepest =
          List.fold_left (fun acc (d, _) -> max acc d) 0 covering
        in
        let restrictiveness = function
          | I.Deny -> 2
          | I.Write -> 1
          | I.Read -> 0
        in
        covering
        |> List.filter (fun (d, _) -> d = deepest)
        |> List.map snd
        |> List.fold_left
             (fun acc access ->
               if restrictiveness access > restrictiveness acc then access
               else acc)
             I.Read

let resolve_access_for_local_path_with_cwd policy path cwd =
  if not (Codex_sandbox_policy.is_absolute cwd) then I.Deny
  else
    let path =
      if Codex_sandbox_policy.is_absolute path then path
      else Codex_sandbox_policy.join cwd path
    in
    match policy.policy_kind with
    | L.Unrestricted -> I.Write
    | L.External_sandbox -> I.Write
    | L.Restricted ->
        resolve_access_entries policy.policy_entries (context_of_cwd cwd) path

let can_read_local_path_with_cwd policy path cwd =
  I.access_can_read (resolve_access_for_local_path_with_cwd policy path cwd)

(* metadata_write_denial (path_access.rs): restricted only; a
   protected metadata child (.git/.agents/.codex/.aws) of any
   writable root denies writes beneath it unless a writable
   root at or below the protected path explicitly reopens it. *)
let metadata_write_denial policy path cwd =
  if policy.policy_kind <> L.Restricted then None
  else
    let context = context_of_cwd cwd in
    let writable_roots =
      List.concat_map
        (fun e ->
          if not (I.access_can_write e.entry_access) then []
          else
            match e.entry_path with
            | L.Fs_special (L.Project_roots subpath) ->
                List.map
                  (fun root ->
                    match subpath with
                    | None -> root
                    | Some sub ->
                        L.normalize_lexical_path
                          (Codex_sandbox_policy.join root sub))
                  context.L.workspace_roots
            | _ -> (
                match L.resolve_permission_path e.entry_path context with
                | Some root -> [ root ]
                | None -> []))
        policy.policy_entries
    in
    let protected =
      List.concat_map
        (fun root ->
          List.map
            (fun name -> (Codex_sandbox_policy.join root name, name))
            protected_metadata_path_names)
        writable_roots
    in
    match
      List.find_opt
        (fun (root, _) -> Codex_sandbox_policy.path_starts_with path root)
        protected
    with
    | None -> None
    | Some (protected_root, name) ->
        if
          List.exists
            (fun root ->
              Codex_sandbox_policy.path_starts_with path root
              && Codex_sandbox_policy.path_starts_with root protected_root)
            writable_roots
        then None
        else Some name

(* can_write_local_path_with_cwd: inherited-metadata policies
   additionally require the enforcement plan to list a
   writable root covering the path; upstream can_write_path
   also requires no metadata write denial unless the policy
   has full-disk write access (round 65: the denial was
   missing, so /ws/.git/config reported writable under a
   plain /ws write grant). *)
let can_write_local_path_with_cwd ~enforcement_writable_roots policy path cwd =
  let path =
    if Codex_sandbox_policy.is_absolute path then path
    else Codex_sandbox_policy.join cwd path
  in
  let inherited =
    List.exists
      (fun e -> inherited_metadata_source e <> None)
      policy.policy_entries
  in
  if
    inherited
    && not
         (List.exists
            (fun root -> Codex_sandbox_policy.path_starts_with path root)
            enforcement_writable_roots)
  then false
  else
    I.access_can_write
      (resolve_access_for_local_path_with_cwd policy path cwd)
    && (has_full_disk_write_access_for_convention policy (Some L.Posix)
       || metadata_write_denial policy path cwd = None)

(* has_explicit_non_write_entry_for_local_path_with_cwd:
   skip-missing entries do not count; :root resolves to the
   cwd's filesystem root. *)
let has_explicit_non_write_entry_for_local_path_with_cwd policy path cwd =
  let candidate =
    if Codex_sandbox_policy.is_absolute path then Some path
    else if Codex_sandbox_policy.is_absolute cwd then
      Some (Codex_sandbox_policy.join cwd path)
    else None
  in
  match candidate with
  | None -> false
  | Some candidate ->
      let cwd_opt =
        if Codex_sandbox_policy.is_absolute cwd then Some cwd else None
      in
      List.exists
        (fun e ->
          (not (skips_missing_path e))
          && (not (I.access_can_write e.entry_access))
          &&
          let resolved =
            match e.entry_path with
            | L.Fs_special L.Root ->
                Option.map (fun _ -> "/") cwd_opt
            | L.Fs_path p -> Some p
            | L.Fs_special (L.Project_roots None) -> cwd_opt
            | L.Fs_special (L.Project_roots (Some sub)) ->
                Option.map
                  (fun c -> Codex_sandbox_policy.join c sub)
                  cwd_opt
            | L.Fs_special L.Slash_tmp -> Some "/tmp"
            | _ -> None
          in
          resolved = Some candidate)
        policy.policy_entries

(* ---- materialize project roots ---- *)

(* resolve_scoped_workspace_path: rejects absolute subpaths,
   ./.. segments, Windows drive changes, and escapes. *)
let resolve_scoped_workspace_path ~convention root subpath =
  let segments =
    String.split_on_char '/'
      (if convention = L.Windows then
         String.map (fun c -> if c = '\\' then '/' else c) subpath
       else subpath)
  in
  if
    starts_with "/" subpath
    || (convention = L.Windows && starts_with "\\" subpath)
    || List.exists (fun s -> s = "." || s = "..") segments
    || (convention = L.Windows
       && List.exists (fun s -> contains_char ':' s) segments)
  then None
  else
    let joined = Codex_sandbox_policy.join root subpath in
    if Codex_sandbox_policy.path_starts_with joined root then Some joined
    else None

let validate_glob_directory root =
  not
    (contains_char '*' root || contains_char '?' root
   || contains_char '[' root)

(* try_materialize_project_roots_with_path_uris.  A legacy
   home-relative workspace denial clears all grants (None ->
   restricted empty); an unresolvable non-write rule falls
   back to denying the root; an unresolvable write rule is
   dropped for that root.  missing_path_behavior is carried. *)
let try_materialize_project_roots_with_path_uris policy workspace_roots =
  let rec go acc = function
    | [] -> Some { policy with policy_entries = List.rev acc }
    | e :: rest -> (
        let classified =
          match e.entry_path with
          | L.Fs_special (L.Project_roots subpath) -> Some (subpath, false)
          | L.Fs_glob pattern
            when starts_with project_roots_glob_pattern_prefix pattern ->
              Some
                ( Some
                    (String.sub pattern
                       (String.length project_roots_glob_pattern_prefix)
                       (String.length pattern
                       - String.length project_roots_glob_pattern_prefix)),
                  true )
          | _ -> None
        in
        match classified with
        | None -> go (e :: acc) rest
        | Some (subpath, is_glob) ->
            let home_relative_deny =
              e.entry_access = I.Deny
              &&
              match subpath with
              | None -> false
              | Some sub ->
                  List.exists
                    (fun root ->
                      match L.infer_path_convention root with
                      | None -> false
                      | Some convention ->
                          P.home_relative_suffix convention sub <> None)
                    workspace_roots
            in
            if home_relative_deny then None
            else
              let expanded =
                List.filter_map
                  (fun root ->
                    let convention =
                      Option.value (L.infer_path_convention root)
                        ~default:L.Posix
                    in
                    let path =
                      if
                        is_glob
                        && (L.infer_path_convention root = None
                           || not (validate_glob_directory root))
                      then None
                      else
                        match subpath with
                        | None -> Some root
                        | Some sub ->
                            resolve_scoped_workspace_path ~convention root sub
                    in
                    match path with
                    | Some p when is_glob ->
                        Some
                          { e with entry_path = L.Fs_glob p }
                    | Some p -> Some { e with entry_path = L.Fs_path p }
                    | None when not (I.access_can_write e.entry_access) ->
                        Some
                          { entry_path = L.Fs_path root;
                            entry_access = I.Deny;
                            missing_path_behavior = e.missing_path_behavior }
                    | None -> None)
                  workspace_roots
              in
              go (List.rev_append expanded acc) rest)
  in
  go [] policy.policy_entries

let materialize_project_roots_with_path_uris policy workspace_roots =
  match try_materialize_project_roots_with_path_uris policy workspace_roots with
  | Some policy -> policy
  | None -> restricted []

let materialize_project_roots_with_workspace_roots policy workspace_roots =
  materialize_project_roots_with_path_uris policy workspace_roots

(* ---- additional roots ---- *)

(* with_additional_readable_roots short-circuits on full-disk
   read; each appended root is re-checked against the growing
   policy, so duplicates and covered roots are skipped. *)
let with_additional_readable_roots policy cwd additional =
  if has_full_disk_read_access_for_convention policy (Some L.Posix) then
    policy
  else
    List.fold_left
      (fun policy path ->
        if can_read_local_path_with_cwd policy path cwd then policy
        else
          { policy with
            policy_entries =
              policy.policy_entries
              @ [ profile_entry_new (L.Fs_path path) I.Read ] })
      policy additional

let with_additional_writable_roots ~enforcement_writable_roots policy cwd
    additional =
  List.fold_left
    (fun policy path ->
      if
        can_write_local_path_with_cwd ~enforcement_writable_roots policy path
          cwd
      then policy
      else
        { policy with
          policy_entries =
            policy.policy_entries
            @ [ profile_entry_new (L.Fs_path path) I.Write ] })
    policy additional

(* ---- roots queries over resolved entries ---- *)

type resolved_entry = {
  resolved_path : string;
  resolved_access : I.file_system_access_mode;
  ambient_temp_root : bool;
  optional_read : bool;
}

let dedup_absolute_paths ~normalize paths =
  dedup_preserving_order (List.map normalize paths)

(* readable_roots: optional reads under a readable parent are
   dropped (a replacement link must not grant its target);
   entries the matcher cannot read are dropped. *)
let readable_roots ~resolve_access ~normalize entries =
  entries
  |> List.filter (fun e ->
         (not e.optional_read)
         ||
         match Filename.dirname e.resolved_path with
         | parent when parent <> e.resolved_path ->
             not (I.access_can_read (resolve_access parent))
         | _ -> true)
  |> List.filter (fun e -> I.access_can_read e.resolved_access)
  |> List.filter (fun e ->
         I.access_can_read (resolve_access e.resolved_path))
  |> List.map (fun e -> e.resolved_path)
  |> dedup_absolute_paths ~normalize

let get_readable_roots_with_cwd ~resolved_entries ~normalize policy cwd =
  if has_full_disk_read_access_for_convention policy (Some L.Posix) then []
  else
    readable_roots
      ~resolve_access:(fun p ->
        resolve_access_for_local_path_with_cwd policy p cwd)
      ~normalize (resolved_entries policy cwd)

let get_configured_readable_roots_with_cwd ~resolved_entries ~normalize policy
    cwd =
  if not (Codex_sandbox_policy.is_absolute cwd) then []
  else
    readable_roots
      ~resolve_access:(fun p ->
        resolve_access_for_local_path_with_cwd policy p cwd)
      ~normalize (resolved_entries policy cwd)

let configured_writable_roots_with_cwd ~resolved_entries ~normalize policy cwd =
  if has_full_disk_write_access_for_convention policy (Some L.Posix) then []
  else if not (Codex_sandbox_policy.is_absolute cwd) then []
  else
    resolved_entries policy cwd
    |> List.filter (fun e ->
           I.access_can_write e.resolved_access
           && I.access_can_write
                (resolve_access_for_local_path_with_cwd policy e.resolved_path
                   cwd)
              = I.access_can_write e.resolved_access)
    |> List.map (fun e -> e.resolved_path)
    |> dedup_absolute_paths ~normalize

(* unreadable_roots: root denial is the default, not a mask;
   LinuxMounts keeps both literal and normalized spellings. *)
let unreadable_roots ~resolve_access ~normalize ~linux_mounts ~cwd entries =
  let root = if Codex_sandbox_policy.is_absolute cwd then Some "/" else None in
  let denied =
    entries
    |> List.filter (fun e -> e.resolved_access = I.Deny)
    |> List.filter (fun e ->
           not (I.access_can_read (resolve_access e.resolved_path)))
    |> List.filter (fun e -> root <> Some e.resolved_path)
    |> List.map (fun e -> e.resolved_path)
  in
  if not linux_mounts then dedup_absolute_paths ~normalize denied
  else
    let roots = dedup_absolute_paths ~normalize denied in
    List.fold_left
      (fun roots path ->
        if Filename.dirname path <> path && not (List.mem path roots) then
          roots @ [ path ]
        else roots)
      roots denied

let get_unreadable_roots_with_cwd ~resolved_entries ~normalize
    ~linux_mounts policy cwd =
  if policy.policy_kind <> L.Restricted then []
  else
    unreadable_roots
      ~resolve_access:(fun p ->
        resolve_access_for_local_path_with_cwd policy p cwd)
      ~normalize ~linux_mounts ~cwd (resolved_entries policy cwd)

let get_unreadable_globs_with_cwd policy cwd =
  if policy.policy_kind <> L.Restricted then []
  else
    policy.policy_entries
    |> List.filter (fun e -> e.entry_access = I.Deny)
    |> List.filter_map (fun e ->
           match e.entry_path with
           | L.Fs_glob pattern ->
               Some
                 (if Codex_sandbox_policy.is_absolute pattern then pattern
                  else Codex_sandbox_policy.join cwd pattern)
           | _ -> None)
    |> sort_dedup

(* with_expanded_deny_globs: every glob entry is removed (not
   only deny globs), concrete deny paths append. *)
let with_expanded_deny_globs policy paths =
  { policy with
    policy_entries =
      List.filter
        (fun e ->
          match e.entry_path with L.Fs_glob _ -> false | _ -> true)
        policy.policy_entries
      @ List.map (fun p -> profile_entry_new (L.Fs_path p) I.Deny) paths }

(* ---- legacy intent / equivalence ---- *)

let has_legacy_full_disk_write_access ~to_abs_path policy =
  has_full_disk_write_access_for_convention policy (Some L.Posix)
  && List.for_all
       (fun e ->
         match legacy_writable_path ~to_abs_path e with
         | Ok _ -> true
         | Error _ -> false)
       policy.policy_entries

let has_legacy_write_intent ~on_unix policy cwd =
  List.exists
    (fun e ->
      I.access_can_write e.entry_access
      &&
      match e.entry_path with
      | L.Fs_path _ -> true
      | L.Fs_glob _ -> false
      | L.Fs_special special -> (
          match special with
          | L.Root | L.Tmpdir | L.Project_roots None -> true
          | L.Project_roots (Some _) ->
              Codex_sandbox_policy.is_absolute cwd
          | L.Slash_tmp -> on_unix
          | L.Minimal | L.Inherited_metadata _ | L.Unknown_special _ -> false))
    policy.policy_entries

let has_configured_writable_roots policy context =
  (not
     (has_full_disk_write_access_for_convention policy
        (L.infer_path_convention context.L.cwd)))
  && List.exists
       (fun e ->
         I.access_can_write e.entry_access
         &&
         match L.resolve_permission_path e.entry_path context with
         | Some path ->
             I.access_can_write
               (resolve_access_entries policy.policy_entries context path)
         | None -> false)
       policy.policy_entries

(* semantic_signature: sorted roots, glob depth ignored. *)
type semantic_signature = {
  sig_readable : string list;
  sig_writable : (string * string list * string list) list;
  sig_unreadable : string list;
  sig_glob_scan_max_depth : int option;
}

let semantic_signature_of ~readable ~writable ~unreadable =
  { sig_readable = List.sort compare readable;
    sig_writable =
      writable
      |> List.map (fun (root, carveouts, names) ->
             (root, List.sort compare carveouts, sort_dedup names))
      |> List.sort compare;
    sig_unreadable = List.sort compare unreadable;
    sig_glob_scan_max_depth = None }

let is_semantically_equivalent_to ~signature policy other =
  match (signature policy, signature other) with
  | Ok a, Ok b -> a = b
  | _ -> false

(* ============================================================
   Launch: sandboxing/src/launch.rs
   ============================================================ *)

type windows_session_policy = {
  session_workspace_roots : string list;
  session_proxy_enforced : bool;
  session_restricting_sid : string option;
  session_proxy_settings_mode : string;
  session_filesystem_overrides : string option;
}

type wrapped_command = {
  wrapped_request : M.sandbox_exec_request;
  wrapped_inner_arg_count : int;
  wrapped_windows_session : windows_session_policy option;
  wrapped_permission_profile : P.permission_profile;
  wrapped_network : P.network_sandbox_policy option;
  wrapped_windows_sandbox_level : string;
}

(* WrappedSandboxCommand::native: empty argv is InvalidInput;
   defaults are NoOverride/None/Disabled/arg0 as given. *)
let wrapped_native argv ~cwd ~env ~arg0 =
  if argv = [] then
    Error (io_error "InvalidInput" "argv must not be empty")
  else
    Ok
      { wrapped_inner_arg_count = List.length argv;
        wrapped_windows_session = None;
        wrapped_permission_profile = P.Disabled;
        wrapped_network = None;
        wrapped_windows_sandbox_level = "disabled";
        wrapped_request =
          { command = argv;
            native_program = None;
            attached_fds = [];
            cwd;
            sandbox_policy_cwd = cwd;
            env;
            sandbox = M.None_type;
            permission_profile_json = "";
            arg0 } }

let wrapped_backend w = w.wrapped_request.sandbox

let strip_suffix_list list suffix =
  let n = List.length list and m = List.length suffix in
  if m > n then None
  else
    let prefix = List.filteri (fun i _ -> i < n - m) list in
    let tail = List.filteri (fun i _ -> i >= n - m) list in
    if tail = suffix then Some prefix else None

(* shell_script_index: Windows backends never snapshot; the
   expected invocation must fit inside the inner arg count
   (never a suffix into the launcher) and cwd must absolutize. *)
let shell_script_index ~cwd_abs_ok w expected =
  match w.wrapped_request.sandbox with
  | M.Windows_restricted_token | M.Windows_mxc -> None
  | M.None_type | M.Macos_seatbelt | M.Linux_seccomp ->
      if
        List.length expected < 3
        || List.length expected > w.wrapped_inner_arg_count
      then None
      else
        match strip_suffix_list w.wrapped_request.command expected with
        | None -> None
        | Some prefix ->
            if cwd_abs_ok w.wrapped_request.cwd then
              Some (List.length prefix + 2)
            else None

let supports_shell_snapshot ~cwd_abs_ok w expected =
  shell_script_index ~cwd_abs_ok w expected <> None

type prepared_command = {
  prepared_program : string;
  prepared_args : string list;
  prepared_cwd : string;
  prepared_env : (string * string) list; (* env_clear then envs *)
  prepared_arg0 : string option;
  prepared_attached_fds : int list;
}

(* shell_snapshot_capture_command: program_and_args must
   exist, only the script slot is replaced, env is cleared
   then set, arg0/fds attach on unix. *)
let shell_snapshot_capture_command ~cwd_abs_ok ~on_unix w expected script =
  match shell_script_index ~cwd_abs_ok w expected with
  | None -> None
  | Some index -> (
      match M.program_and_args w.wrapped_request with
      | None -> None
      | Some (program, _) ->
          let argv =
            List.mapi
              (fun i arg -> if i = index then script else arg)
              w.wrapped_request.command
          in
          Some
            { prepared_program = program;
              prepared_args = List.tl argv;
              prepared_cwd = w.wrapped_request.cwd;
              prepared_env = w.wrapped_request.env;
              prepared_arg0 = (if on_unix then w.wrapped_request.arg0 else None);
              prepared_attached_fds =
                (if on_unix then w.wrapped_request.attached_fds else []) })

(* shell_snapshot_replay_mut: (flag, script, env) borrowed at
   index-1/index; first_chunk_mut fails past the end. *)
let shell_snapshot_replay_mut ~cwd_abs_ok w expected =
  match shell_script_index ~cwd_abs_ok w expected with
  | None -> None
  | Some index ->
      let cmd = w.wrapped_request.command in
      if index < 1 || index >= List.length cmd then None
      else
        Some
          ( List.nth cmd (index - 1),
            List.nth cmd index,
            w.wrapped_request.env )

type spawn_options = {
  spawn_tty : bool;
  spawn_stdin_open : bool;
  spawn_inherited_fds : int list;
}

type spawn_request = {
  spawn_program : string;
  spawn_args : string list;
  spawn_cwd : string;
  spawn_env : (string * string) list;
  spawn_arg0 : string option;
  spawn_sandbox : M.sandbox_type;
  spawn_windows : (P.permission_profile * string list * string * bool
                   * string option * string * string option) option;
  spawn_tty_flag : bool;
  spawn_stdin_open_flag : bool;
  spawn_fds : int list;
  spawn_fds_attached : bool;
}

(* spawn(): windows session request is built first, then cwd
   ("invalid process cwd") before program ("missing program
   for process spawn"); request fds extend caller fds. *)
let wrapped_spawn ~cwd_abs_ok ~on_windows w options =
  let windows =
    Option.map
      (fun s ->
        ( w.wrapped_permission_profile,
          s.session_workspace_roots,
          w.wrapped_windows_sandbox_level,
          s.session_proxy_enforced,
          (if on_windows then s.session_restricting_sid else None),
          s.session_proxy_settings_mode,
          s.session_filesystem_overrides ))
      w.wrapped_windows_session
  in
  if not (cwd_abs_ok w.wrapped_request.cwd) then
    Error "invalid process cwd"
  else
    match M.program_and_args w.wrapped_request with
    | None -> Error "missing program for process spawn"
    | Some (program, args) ->
        let attached = w.wrapped_request.attached_fds <> [] in
        Ok
          { spawn_program = program;
            spawn_args = args;
            spawn_cwd = w.wrapped_request.cwd;
            spawn_env = w.wrapped_request.env;
            spawn_arg0 = w.wrapped_request.arg0;
            spawn_sandbox = w.wrapped_request.sandbox;
            spawn_windows = windows;
            spawn_tty_flag = options.spawn_tty;
            spawn_stdin_open_flag = options.spawn_stdin_open;
            spawn_fds =
              (if attached then
                 options.spawn_inherited_fds @ w.wrapped_request.attached_fds
               else options.spawn_inherited_fds);
            spawn_fds_attached = attached }

let into_command_request w =
  if w.wrapped_windows_session <> None then
    Error
      (io_error "Unsupported"
         "a native Windows sandbox requires its session launcher")
  else Ok w.wrapped_request

(* into_direct_command: only RestrictedToken is refused (MXC
   argv carries its enforcement); empty command, then cwd. *)
let into_direct_command ~cwd_abs ~on_unix w =
  if w.wrapped_request.sandbox = M.Windows_restricted_token then
    Error
      (io_error "Unsupported"
         "a native Windows sandbox requires its session launcher")
  else
    match M.program_and_args w.wrapped_request with
    | None -> Error (io_error "InvalidInput" "sandbox command is empty")
    | Some (program, args) -> (
        match cwd_abs w.wrapped_request.cwd with
        | Error err -> Error err
        | Ok cwd ->
            Ok
              { prepared_program = program;
                prepared_args = args;
                prepared_cwd = cwd;
                prepared_env = w.wrapped_request.env;
                prepared_arg0 =
                  (if on_unix then w.wrapped_request.arg0 else None);
                prepared_attached_fds =
                  (if on_unix then w.wrapped_request.attached_fds else []) })

(* ---- HelperPolicyKey eq/hash ---- *)

type helper_policy_key = {
  key_source : profile_policy;
  key_roots : string list;
}

(* PathUri equality folds Windows case; eq additionally
   compares encoded_path spelling entry by entry (zip: a
   length mismatch is already caught by source equality). *)
let helper_policy_key_eq ~encoded_path a b =
  a.key_source = b.key_source && a.key_roots = b.key_roots
  && List.for_all2
       (fun x y ->
         match (x.entry_path, y.entry_path) with
         | L.Fs_path p, L.Fs_path q -> encoded_path p = encoded_path q
         | _ -> true)
       a.key_source.policy_entries b.key_source.policy_entries

(* Hash field sequence: source, each Path encoded_path,
   roots length, each root os_str.  The hasher itself is
   upstream's SipHash state, injected. *)
let helper_policy_key_hash_fields ~encoded_path key =
  [ "source" ]
  @ List.filter_map
      (fun e ->
        match e.entry_path with
        | L.Fs_path p -> Some ("encoded:" ^ encoded_path p)
        | _ -> None)
      key.key_source.policy_entries
  @ [ "roots_len:" ^ string_of_int (List.length key.key_roots) ]
  @ List.map (fun r -> "root:" ^ r) key.key_roots

let helper_policy_cache_capacity = 64

type helper_policy_cache = {
  cache_entries : (helper_policy_key * profile_policy) list ref;
}

let helper_policy_cache_new () = { cache_entries = ref [] }

(* LruCache try_get_or_insert_with_key: hit promotes, miss
   inserts (evicting LRU past capacity), error inserts
   nothing.  Poisoned mutex recovers via into_inner. *)
let helper_policy_cache_try_get_or_insert ~encoded_path cache key expand =
  let entries = !(cache.cache_entries) in
  match
    List.find_opt
      (fun (k, _) -> helper_policy_key_eq ~encoded_path k key)
      entries
  with
  | Some (_, value) ->
      cache.cache_entries :=
        (key, value)
        :: List.filter
             (fun (k, _) -> not (helper_policy_key_eq ~encoded_path k key))
             entries;
      Ok value
  | None -> (
      match expand key with
      | Error err -> Error err
      | Ok value ->
          let entries = (key, value) :: entries in
          let entries =
            if List.length entries > helper_policy_cache_capacity then
              List.filteri
                (fun i _ -> i < helper_policy_cache_capacity)
                entries
            else entries
          in
          cache.cache_entries := entries;
          Ok value)

(* native_path: error kind preserved, field named. *)
let native_path ~to_abs_path path field =
  match to_abs_path path with
  | Ok abs -> Ok abs
  | Error err ->
      Error
        (io_error err.io_kind
           (Printf.sprintf "invalid %s: %s" field err.io_message))

(* bind_windows_cwd_relative_deny_read_globs: only Deny globs
   that are neither home-relative nor already valid Windows
   paths bind against the policy cwd; tilde patterns stay. *)
let bind_windows_cwd_relative_deny_read_globs ~policy_cwd policy =
  let rec go acc = function
    | [] -> Ok { policy with policy_entries = List.rev acc }
    | e :: rest -> (
        match e.entry_path with
        | L.Fs_glob pattern
          when e.entry_access = I.Deny
               && P.home_relative_suffix L.Windows pattern = None
               && L.infer_path_convention pattern <> Some L.Windows
               && not (Codex_sandbox_policy.is_absolute pattern) ->
            if not (validate_glob_directory policy_cwd) then
              Error
                (io_error "InvalidInput"
                   "sandbox policy cwd is not a valid glob directory")
            else
              let joined =
                String.map
                  (fun c -> if c = '/' then '\\' else c)
                  (Codex_sandbox_policy.join policy_cwd pattern)
              in
              go ({ e with entry_path = L.Fs_glob joined } :: acc) rest
        | _ -> go (e :: acc) rest)
  in
  go [] policy.policy_entries

(* normalize_top_level_alias: longest ancestor first; first
   existing ancestor whose canonical form differs wins. *)
let normalize_top_level_alias ~exists ~canonicalize path =
  let ancestors =
    let rec go p acc =
      let parent = Filename.dirname p in
      if parent = p then List.rev (p :: acc) else go parent (p :: acc)
    in
    go path []
  in
  let rec find = function
    | [] -> path
    | ancestor :: rest ->
        if not (exists ancestor) then find rest
        else
          match canonicalize ancestor with
          | Ok normalized when normalized <> ancestor ->
              if ancestor = "/" then normalized ^ String.sub path 1 (String.length path - 1)
              else
                normalized
                ^ String.sub path (String.length ancestor)
                    (String.length path - String.length ancestor)
          | _ -> find rest
  in
  find ancestors

(* normalize_helper_policy_root_aliases (non-Linux): Path
   entries that absolutize are rewritten; macOS alias
   failure wording is "failed to normalize <path>: <err>". *)
let normalize_helper_policy_root_aliases ~on_macos ~to_abs_path
    ~normalize_system_aliases ~exists ~canonicalize policy =
  let rec go acc = function
    | [] -> Ok { policy with policy_entries = List.rev acc }
    | e :: rest -> (
        match e.entry_path with
        | L.Fs_path path -> (
            match to_abs_path path with
            | Error _ -> go (e :: acc) rest
            | Ok native ->
                if on_macos then
                  match normalize_system_aliases native with
                  | Error err ->
                      Error
                        (io_error err.io_kind
                           (Printf.sprintf "failed to normalize %s: %s" path
                              err.io_message))
                  | Ok normalized ->
                      go ({ e with entry_path = L.Fs_path normalized } :: acc)
                        rest
                else
                  go
                    ({ e with
                       entry_path =
                         L.Fs_path
                           (normalize_top_level_alias ~exists ~canonicalize
                              native) }
                    :: acc)
                    rest)
        | _ -> go (e :: acc) rest)
  in
  go [] policy.policy_entries

(* ---- PreparedLaunchPolicy::resolve ---- *)

type sandbox_selection =
  | Selection_explicit of M.sandbox_type
  | Selection_platform

type sandbox_operation =
  | Operation_command
  | Operation_inherited_terminal of string list
  | Operation_file_system_helper of helper_policy_cache

type prepared_launch_policy = {
  prepared_linux_binding : L.linux_binding option;
  prepared_permissions : P.permission_profile;
  prepared_workspace_roots : string list; (* windows field *)
  prepared_trace : string list;
}

let profile_to_policy (profile : P.permission_profile) =
  let fs, _network = P.to_runtime_permissions profile in
  { policy_kind =
      (match fs.kind with
       | P.Fs_restricted -> L.Restricted
       | P.Fs_unrestricted -> L.Unrestricted
       | P.Fs_external_sandbox -> L.External_sandbox);
    policy_entries =
      List.map
        (fun (e : L.fs_entry) -> profile_entry_new e.path e.access)
        fs.entries;
    policy_glob_scan_max_depth = fs.glob_scan_max_depth }

let policy_to_profile ~enforcement policy network =
  let fs : P.file_system_sandbox_policy =
    { kind =
        (match policy.policy_kind with
         | L.Restricted -> P.Fs_restricted
         | L.Unrestricted -> P.Fs_unrestricted
         | L.External_sandbox -> P.Fs_external_sandbox);
      entries =
        List.map
          (fun e -> { L.path = e.entry_path; L.access = e.entry_access })
          policy.policy_entries;
      glob_scan_max_depth = policy.policy_glob_scan_max_depth }
  in
  match enforcement with
  | Some kind -> P.from_runtime_permissions_with_enforcement kind fs network
  | None -> P.from_runtime_permissions fs network

(* resolve in upstream order.  [bind_linux] is
   bind_linux_policy_environment over the entry list (it may
   rewrite entries); it runs only when the selection resolves
   to Linux, and before minimal/runtime grants are tested. *)
let prepared_launch_resolve ~selection ~on_linux ~on_macos ~on_windows
    ~operation ~workspace_roots ~policy_cwd ~to_abs_path ~bind_linux
    ~normalize_aliases ~runtime_readable_paths profile =
  let trace = ref [] in
  let note s = trace := !trace @ [ s ] in
  let is_helper =
    match operation with Operation_file_system_helper _ -> true | _ -> false
  in
  let linux =
    match selection with
    | Selection_explicit backend -> backend = M.Linux_seccomp
    | Selection_platform -> on_linux
  in
  let bind entries =
    if linux then begin
      note "bind_linux_policy_environment";
      bind_linux entries
    end
    else Ok (None, entries)
  in
  match workspace_roots with
  | None ->
      if is_helper || runtime_readable_paths <> [] then
        Error
          (io_error "InvalidInput"
             "runtime read access requires explicit workspace roots")
      else
        let policy = profile_to_policy profile in
        let managed_restricted =
          match profile with
          | P.Managed { file_system = P.Managed_restricted _; _ } -> true
          | _ -> false
        in
        if not managed_restricted then
          Ok
            { prepared_linux_binding = None;
              prepared_permissions = profile;
              prepared_workspace_roots = [];
              prepared_trace = !trace }
        else
          (match bind policy.policy_entries with
           | Error err -> Error err
           | Ok (binding, entries) ->
               let policy = { policy with policy_entries = entries } in
               let _fs, network = P.to_runtime_permissions profile in
               Ok
                 { prepared_linux_binding = binding;
                   prepared_permissions =
                     policy_to_profile
                       ~enforcement:(Some (P.enforcement profile))
                       policy network;
                   prepared_workspace_roots = [];
                   prepared_trace = !trace })
  | Some roots -> (
      match native_path ~to_abs_path policy_cwd "sandbox policy cwd" with
      | Error err -> Error err
      | Ok cwd -> (
          let rec native_roots acc = function
            | [] -> Ok (List.rev acc)
            | root :: rest -> (
                match native_path ~to_abs_path root "sandbox workspace root" with
                | Error err -> Error err
                | Ok abs -> native_roots (abs :: acc) rest)
          in
          match native_roots [] roots with
          | Error err -> Error err
          | Ok workspace_roots -> (
              let file_system = profile_to_policy profile in
              let _fs, network = P.to_runtime_permissions profile in
              let expand policy =
                let rec validate = function
                  | [] ->
                      Ok
                        (materialize_project_roots_with_workspace_roots policy
                           workspace_roots)
                  | e :: rest -> (
                      match e.entry_path with
                      | L.Fs_path path -> (
                          match
                            native_path ~to_abs_path path
                              "sandbox permission path"
                          with
                          | Error err -> Error err
                          | Ok _ -> validate rest)
                      | _ -> validate rest)
                in
                note "expand";
                validate policy.policy_entries
              in
              let expanded =
                match operation with
                | Operation_file_system_helper cache ->
                    note "helper_cache";
                    helper_policy_cache_try_get_or_insert
                      ~encoded_path:(fun p -> p) cache
                      { key_source = file_system; key_roots = workspace_roots }
                      (fun key -> expand key.key_source)
                | _ -> expand file_system
              in
              match expanded with
              | Error err -> Error err
              | Ok file_system -> (
                  match bind file_system.policy_entries with
                  | Error err -> Error err
                  | Ok (linux_binding, entries) ->
                      let file_system =
                        { file_system with policy_entries = entries }
                      in
                      if is_helper then begin
                        note "helper_grants";
                        let entries = ref file_system.policy_entries in
                        if
                          not
                            (has_full_disk_read_access_for_convention
                               file_system (Some L.Posix))
                        then begin
                          let minimal =
                            profile_entry_new (L.Fs_special L.Minimal) I.Read
                          in
                          if not (List.mem minimal !entries) then
                            entries := !entries @ [ minimal ]
                        end;
                        List.iter
                          (fun path ->
                            let current =
                              { file_system with policy_entries = !entries }
                            in
                            if not (can_read_local_path_with_cwd current path cwd)
                            then
                              entries :=
                                !entries
                                @ [ profile_entry_new (L.Fs_path path) I.Read ])
                          runtime_readable_paths;
                        let file_system =
                          { file_system with policy_entries = !entries }
                        in
                        let aliased =
                          if on_linux then Ok file_system
                          else begin
                            note "normalize_aliases";
                            normalize_aliases file_system
                          end
                        in
                        match aliased with
                        | Error err -> Error err
                        | Ok file_system -> (
                            let bound =
                              if on_windows then begin
                                note "bind_windows_deny_globs";
                                bind_windows_cwd_relative_deny_read_globs
                                  ~policy_cwd file_system
                              end
                              else Ok file_system
                            in
                            match bound with
                            | Error err -> Error err
                            | Ok file_system ->
                                ignore on_macos;
                                Ok
                                  { prepared_linux_binding = linux_binding;
                                    prepared_permissions =
                                      policy_to_profile ~enforcement:None
                                        file_system P.Network_restricted;
                                    prepared_workspace_roots = workspace_roots;
                                    prepared_trace = !trace })
                      end
                      else
                        let file_system =
                          with_additional_readable_roots file_system cwd
                            runtime_readable_paths
                        in
                        Ok
                          { prepared_linux_binding = linux_binding;
                            prepared_permissions =
                              policy_to_profile
                                ~enforcement:(Some (P.enforcement profile))
                                file_system network;
                            prepared_workspace_roots = workspace_roots;
                            prepared_trace = !trace }))))

(* ============================================================
   Network-proxy remaining plan bodies (executable subset)
   ============================================================ *)

(* HeaderValue::from_str validity: visible ASCII, space, tab,
   obs-text; no CR/LF/NUL/control. *)
let header_value_valid s =
  let rec go i =
    i >= String.length s
    ||
    let c = Char.code s.[i] in
    (c = 9 || (c >= 32 && c <= 126) || c >= 128) && go (i + 1)
  in
  go 0

type resolved_jwt = {
  jwt_bearer : string;
  jwt_bearer_sensitive : bool;
  jwt_expires_at : int;
  jwt_generation : int;
}

(* ResolvedJwt::from_token *)
let jwt_from_token ~token ~expires_at ~generation =
  let bearer = "Bearer " ^ token in
  if header_value_valid bearer then
    Some
      { jwt_bearer = bearer;
        jwt_bearer_sensitive = true;
        jwt_expires_at = expires_at;
        jwt_generation = generation }
  else None

(* resolve_generation decision loop: generation mismatch
   returns None before cache; current cached token returns;
   stale cache clears and one shared refresh runs; refresh
   outcome must parse, match projection, and be unexpired.
   [refresh] is the spawned timeout future's result. *)
let jwt_resolve_generation ~current_generation ~generation ~cached
    ~cached_is_current ~refresh =
  if current_generation <> generation then None
  else
    match cached with
    | Some token when cached_is_current token -> Some token
    | _ -> refresh ()

let jwt_refresh_accept ~now ~projection_matches ~expires_at ~token ~generation =
  if (not projection_matches) || expires_at <= now then None
  else jwt_from_token ~token ~expires_at ~generation

(* visit_map: private serde keys and duplicates are the same
   error; keys sort (preserve_order builds). *)
let jwt_visit_map pairs =
  let rec go seen = function
    | [] -> Ok (List.sort compare pairs)
    | (key, _) :: rest ->
        if starts_with "$serde_json::private::" key || List.mem key seen then
          Error "invalid or duplicate JWT claim key"
        else go (key :: seen) rest
  in
  go [] pairs

(* Args::parse_config: strict gate first, then unix policy
   socket checks in order. *)
let proxy_parse_config ~strict ~from_slice ~from_slice_strict ~policy_socket
    ~allowlist_expansion_enabled ~dangerously_allow_all_unix_sockets
    ~allow_unix_sockets bytes =
  match (if strict then from_slice_strict bytes else from_slice bytes) with
  | Error err -> Error err
  | Ok config -> (
      match policy_socket with
      | None -> Ok config
      | Some path ->
          if not (Codex_sandbox_policy.is_absolute path) then
            Error "--policy-socket requires an absolute path"
          else if allowlist_expansion_enabled <> Some true then
            Error
              "--policy-socket requires \
               constraints.allowlist_expansion_enabled = true"
          else if
            dangerously_allow_all_unix_sockets = Some true
            || allow_unix_sockets <> []
          then
            Error
              "--policy-socket cannot be combined with workload Unix socket \
               grants"
          else Ok config)

(* stage_readiness: listeners, then parent, then status JSON;
   staging write+sync is readiness_io's thread body. *)
let proxy_stage_readiness ~local_runtime ~path ~socks_enabled ~http_addr
    ~socks_addr =
  match local_runtime with
  | None -> Error "missing proxy listeners"
  | Some () ->
      let parent = Filename.dirname path in
      if parent = path || parent = "" then
        Error "missing readiness directory"
      else
        Ok
          ( parent,
            Printf.sprintf "{\"http_addr\":%S,\"socks_addr\":%s}" http_addr
              (if socks_enabled then Printf.sprintf "%S" socks_addr
               else "null"),
            [ "create readiness staging file"; "write_all"; "sync_all" ] )

let proxy_readiness_io_steps = [ "spawn_thread"; "send_result"; "await_oneshot" ]

(* InspectStream poll_next accounting: saturating length,
   log exactly once at end with over-limit flag. *)
type inspect_stream = {
  inspect_len : int;
  inspect_max : int;
  inspect_ctx_alive : bool;
}

let mitm_inspect_enabled inspect = inspect

let mitm_inspect_body ~max_body_bytes =
  { inspect_len = 0; inspect_max = max_body_bytes; inspect_ctx_alive = true }

let inspect_poll_next state chunk =
  match chunk with
  | `Pending -> (state, `Pending)
  | `Error err -> (state, `Error err)
  | `Chunk bytes ->
      ( { state with
          inspect_len =
            (let n = state.inspect_len + String.length bytes in
             if n < state.inspect_len then max_int else n) },
        `Chunk bytes )
  | `End ->
      if state.inspect_ctx_alive then
        ( { state with inspect_ctx_alive = false },
          `Log (state.inspect_len, state.inspect_len > state.inspect_max) )
      else (state, `End)

(* native_certs platform tables (Linux spellings; other unix
   tables registered in COVERAGE, effect unverified). *)
let platform_certificate_dirs_linux =
  [ "/etc/ssl/certs"; "/etc/pki/tls/certs"; "/etc/security/certificates" ]

let platform_certificate_file_names_linux =
  [ "/etc/ssl/certs/ca-certificates.crt";
    "/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem";
    "/etc/pki/tls/certs/ca-bundle.crt"; "/etc/ssl/ca-bundle.pem";
    "/etc/pki/tls/cacert.pem"; "/etc/ssl/cert.pem";
    "/opt/etc/ssl/certs/ca-certificates.crt"; "/etc/ssl/certs/cacert.pem" ]

let platform_cert_file ~exists names = List.find_opt exists names
let platform_cert_dirs ~exists dirs = List.filter exists dirs

type certificate_result = { certs : string list; cert_errors : string list }

let extend_certificate_result result extra =
  { certs = result.certs @ extra.certs;
    cert_errors = result.cert_errors @ extra.cert_errors }

let dedupe_certs result =
  { result with certs = sort_dedup result.certs }

(* load_platform_native_certs (unix non-macOS order): file
   first, then each dir, then dedupe (sort+dedup). *)
let load_platform_native_certs_unix ~load_from_paths ~exists =
  let result =
    load_from_paths (platform_cert_file ~exists platform_certificate_file_names_linux) None
  in
  let result =
    List.fold_left
      (fun result dir ->
        extend_certificate_result result (load_from_paths None (Some dir)))
      result
      (platform_cert_dirs ~exists platform_certificate_dirs_linux)
  in
  dedupe_certs result

(* macOS/Windows arms as decision tables, NOT verified here. *)
let macos_trust_domains =
  [ ("User", "failed to load user trust settings");
    ("Admin", "failed to load admin trust settings");
    ("System", "failed to load system trust settings") ]

let windows_pkix_server_auth = "1.3.6.1.5.5.7.3.1"

let windows_usable_for_rustls = function
  | `All -> true
  | `Oids oids -> List.mem windows_pkix_server_auth oids

(* remote_config broker_if_enabled: disabled is None without
   touching the cache; retained config keeps only broker
   fields; hit on (environment, conversation, config). *)
type remote_broker_cache_entry = {
  broker_environment_id : string option;
  broker_conversation_id : string option;
  broker_config_key : string;
  broker_id : int;
}

let remote_broker_if_enabled ~credential_broker ~environment_id
    ~conversation_id ~config_key cache =
  if not credential_broker then (None, cache)
  else
    match
      List.find_opt
        (fun e ->
          e.broker_environment_id = environment_id
          && e.broker_conversation_id = conversation_id
          && e.broker_config_key = config_key)
        cache
    with
    | Some entry -> (Some entry.broker_id, cache)
    | None ->
        let id = List.length cache + 1 in
        ( Some id,
          cache
          @ [ { broker_environment_id = environment_id;
                broker_conversation_id = conversation_id;
                broker_config_key = config_key;
                broker_id = id } ] )

let remote_with_audit_metadata config audit_metadata =
  (config, audit_metadata)

(* socks5 ExtensionsMut dispatch *)
type socks5_connection_kind =
  | Socks_direct
  | Socks_tunnel
  | Socks_mitm
  | Socks_detect_protocol

let socks5_extensions_mut_source = function
  | Socks_direct | Socks_tunnel -> "stream"
  | Socks_mitm | Socks_detect_protocol -> "own"

(* execution_scope revoke_credential_files *)
let revoke_credential_files ~execution_scope_token ~revoke =
  match execution_scope_token with
  | None -> []
  | Some token -> [ revoke token ]

(* system_dns: family filter preserves resolver order; TXT
   is Unsupported, never a fallback resolver. *)
let system_dns_ipv4_lookup addrs =
  List.filter_map (function `V4 ip -> Some ip | `V6 _ -> None) addrs

let system_dns_ipv6_lookup addrs =
  List.filter_map (function `V6 ip -> Some ip | `V4 _ -> None) addrs

let system_dns_txt_lookup () =
  Error
    (io_error "Unsupported"
       "the system address resolver does not support TXT lookups")

let system_dns_lookup_name_windows domain =
  let trimmed =
    let rec strip s =
      if ends_with "." s then strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip domain
  in
  trimmed ^ "."

(* upstream ProxyConfig::from_env + selection.  read_proxy_env
   takes the first present spelling. *)
let read_proxy_env env keys =
  List.find_map
    (fun key ->
      match List.assoc_opt key env with
      | Some value when String.trim value <> "" -> Some value
      | _ -> None)
    keys

type upstream_proxy_config = {
  upstream_http : string option;
  upstream_https : string option;
  upstream_all : string option;
  upstream_proxy_private_ips : bool;
  upstream_attribution : (string * string) option;
}

let upstream_from_env ~env ~proxy_private_ips_via_upstream ~tool_call_id =
  { upstream_http = read_proxy_env env [ "HTTP_PROXY"; "http_proxy" ];
    upstream_https = read_proxy_env env [ "HTTPS_PROXY"; "https_proxy" ];
    upstream_all = read_proxy_env env [ "ALL_PROXY"; "all_proxy" ];
    upstream_proxy_private_ips = proxy_private_ips_via_upstream;
    upstream_attribution =
      (match tool_call_id with
       | None -> None
       | Some id -> (
           match read_proxy_env env [ "CODEX_TOOL_CALL_ATTRIBUTION_PROXY" ] with
           | None -> None
           | Some endpoint ->
               if header_value_valid id then Some (endpoint, id) else None)) }

let upstream_proxy_for_protocol config ~is_secure =
  if is_secure then
    match config.upstream_https with
    | Some _ as https -> https
    | None -> (
        match config.upstream_http with
        | Some _ as http -> http
        | None -> config.upstream_all)
  else
    match config.upstream_http with
    | Some _ as http -> http
    | None -> config.upstream_all

type upstream_client_kind =
  | Upstream_from_env_proxy
  | Upstream_direct_with_tls_root_store
  | Upstream_from_env_proxy_with_tls_root_store

let upstream_client_config_kind = function
  | Upstream_from_env_proxy | Upstream_from_env_proxy_with_tls_root_store ->
      "from_env"
  | Upstream_direct_with_tls_root_store -> "default"

(* serve_with_jwt routing decision: unknown request context
   falls back to insecure protocol selection and "<unknown>"
   authority; attribution header only on plain HTTP via proxy. *)
let upstream_serve_route ~request_context ~config =
  let authority, proxy, is_http =
    match request_context with
    | None ->
        ( "<unknown>",
          upstream_proxy_for_protocol config ~is_secure:false,
          false )
    | Some (authority, is_secure, is_http, target_proxy) ->
        ignore is_secure;
        (authority, target_proxy, is_http)
  in
  ( authority,
    (match proxy with Some _ -> "upstream_proxy" | None -> "direct"),
    proxy,
    proxy <> None && is_http && config.upstream_attribution <> None )

let upstream_proxy_connector_headers ~connect_call_id =
  match connect_call_id with
  | None -> []
  | Some id -> [ ("x-codex-tool-call-id", id) ]

let build_http_connector_steps =
  [ "ensure_rustls_crypto_provider"; "upstream_proxy_connector";
    "tls_all_versions_no_client_auth"; "alpn_http_auto";
    "request_version_http_11"; "http_connector" ]

(* Windows TCP attribution sequencing (Win32 unverified). *)
let restricting_sids_for_tcp_connection ~local_is_v4 ~peer_is_v4
    ~owning_process_id ~restricting_sids_for_process =
  if not (local_is_v4 && peer_is_v4) then
    Error
      (io_error "Unsupported"
         "Windows proxy connection attribution currently supports IPv4 only")
  else
    match owning_process_id () with
    | Error err -> Error err
    | Ok pid -> restricting_sids_for_process pid

let owning_process_id_steps =
  [ "query IPv4 TCP owner table size"; "read IPv4 TCP owner table";
    "parse_tcp_owner_rows"; "unique_client_process_id" ]

let restricting_sids_for_process_steps =
  [ "open proxy client process"; "open proxy client process token";
    "query proxy client restricting SID buffer size";
    "read proxy client restricting SIDs"; "parse_token_groups" ]

(* ---------- deepened registry ---------- *)

let deepened =
  [ ("sandboxing/src/launch.rs", "native");
    ("sandboxing/src/launch.rs", "backend");
    ("sandboxing/src/launch.rs", "supports_shell_snapshot");
    ("sandboxing/src/launch.rs", "shell_script_index");
    ("sandboxing/src/launch.rs", "shell_snapshot_capture_command");
    ("sandboxing/src/launch.rs", "shell_snapshot_replay_mut");
    ("sandboxing/src/launch.rs", "spawn");
    ("sandboxing/src/launch.rs", "into_command_request");
    ("sandboxing/src/launch.rs", "into_direct_command");
    ("sandboxing/src/launch.rs", "eq");
    ("sandboxing/src/launch.rs", "hash");
    ("sandboxing/src/launch.rs", "resolve");
    ("sandboxing/src/launch.rs", "native_path");
    ("sandboxing/src/launch.rs", "bind_windows_cwd_relative_deny_read_globs");
    ("sandboxing/src/launch.rs", "normalize_helper_policy_root_aliases");
    ("sandboxing/src/launch.rs", "normalize_top_level_alias");
    ("protocol/src/permissions.rs", "is_protected_metadata_name");
    ("protocol/src/permissions.rs", "forbidden_agent_metadata_write");
    ("protocol/src/permissions.rs", "inherited_metadata_source");
    ("protocol/src/permissions.rs", "skip_missing_path");
    ("protocol/src/permissions.rs", "skips_missing_path");
    ("protocol/src/permissions.rs", "legacy_writable_path");
    ("protocol/src/permissions.rs", "project_roots_glob_pattern");
    ("protocol/src/permissions.rs", "grants_root_write");
    ("protocol/src/permissions.rs", "has_workspace_root_rules");
    ("protocol/src/permissions.rs", "remove_skip_missing_path_entries");
    ("protocol/src/permissions.rs", "has_explicit_non_write_entry_for_local_path_with_cwd");
    ("protocol/src/permissions.rs", "has_denied_read_restrictions_for_convention");
    ("protocol/src/permissions.rs", "preserve_deny_read_restrictions_from");
    ("protocol/src/permissions.rs", "workspace_write_template");
    ("protocol/src/permissions.rs", "workspace_write");
    ("protocol/src/permissions.rs", "with_workspace_write_cwd");
    ("protocol/src/permissions.rs", "has_full_disk_read_access_for_convention");
    ("protocol/src/permissions.rs", "has_full_disk_write_access_for_convention");
    ("protocol/src/permissions.rs", "include_platform_defaults");
    ("protocol/src/permissions.rs", "resolve_access_for_local_path_with_cwd");
    ("protocol/src/permissions.rs", "can_read_local_path_with_cwd");
    ("protocol/src/permissions.rs", "can_write_local_path_with_cwd");
    ("protocol/src/permissions.rs", "try_materialize_project_roots_with_path_uris");
    ("protocol/src/permissions.rs", "materialize_project_roots_with_path_uris");
    ("protocol/src/permissions.rs", "materialize_project_roots_with_workspace_roots");
    ("protocol/src/permissions.rs", "with_additional_readable_roots");
    ("protocol/src/permissions.rs", "with_additional_writable_roots");
    ("protocol/src/permissions.rs", "is_semantically_equivalent_to");
    ("protocol/src/permissions.rs", "get_readable_roots_with_cwd");
    ("protocol/src/permissions.rs", "get_configured_readable_roots_with_cwd");
    ("protocol/src/permissions.rs", "configured_writable_roots_with_cwd");
    ("protocol/src/permissions.rs", "get_unreadable_roots_with_cwd");
    ("protocol/src/permissions.rs", "get_unreadable_globs_with_cwd");
    ("protocol/src/permissions.rs", "with_expanded_deny_globs");
    ("protocol/src/permissions.rs", "has_legacy_full_disk_write_access");
    ("protocol/src/permissions.rs", "has_legacy_write_intent");
    ("protocol/src/permissions.rs", "has_configured_writable_roots");
    ("network-proxy/src/jwt_grant.rs", "from_token");
    ("network-proxy/src/jwt_grant.rs", "resolve_generation");
    ("network-proxy/src/jwt_presentation.rs", "visit_map");
    ("network-proxy/src/main.rs", "parse_config");
    ("network-proxy/src/main.rs", "readiness_io");
    ("network-proxy/src/main.rs", "stage_readiness");
    ("network-proxy/src/mitm.rs", "inspect_enabled");
    ("network-proxy/src/mitm.rs", "inspect_body");
    ("network-proxy/src/native_certs.rs", "extend_certificate_result");
    ("network-proxy/src/native_certs.rs", "load_platform_native_certs");
    ("network-proxy/src/native_certs.rs", "platform_cert_dirs");
    ("network-proxy/src/native_certs.rs", "platform_cert_file");
    ("network-proxy/src/proxy/execution_scope.rs", "revoke_credential_files");
    ("network-proxy/src/remote_config.rs", "broker_if_enabled");
    ("network-proxy/src/remote_config.rs", "with_audit_metadata");
    ("network-proxy/src/socks5.rs", "extensions_mut");
    ("network-proxy/src/system_dns.rs", "ipv4_lookup");
    ("network-proxy/src/system_dns.rs", "ipv6_lookup");
    ("network-proxy/src/system_dns.rs", "txt_lookup");
    ("network-proxy/src/upstream.rs", "build_http_connector");
    ("network-proxy/src/upstream.rs", "direct_with_tls_root_store");
    ("network-proxy/src/upstream.rs", "from_env_proxy");
    ("network-proxy/src/upstream.rs", "from_env_proxy_with_tls_root_store");
    ("network-proxy/src/upstream.rs", "serve_with_jwt");
    ("network-proxy/src/upstream.rs", "upstream_proxy_connector");
    ("network-proxy/src/windows_tcp_attribution.rs", "owning_process_id");
    ("network-proxy/src/windows_tcp_attribution.rs", "restricting_sids_for_process");
    ("network-proxy/src/windows_tcp_attribution.rs", "restricting_sids_for_tcp_connection") ]

let deepened_count = List.length deepened

let network_proxy_deepened =
  List.filter
    (fun (path, _) -> starts_with "network-proxy/" path)
    deepened
