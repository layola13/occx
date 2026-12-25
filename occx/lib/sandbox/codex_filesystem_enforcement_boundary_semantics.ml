(* Filesystem-enforcement / path-access boundary semantics,
   completeness deepening round 65 (sandbox line).

   Upstream: codex-rs/protocol/src/permissions.rs (access-mode
   Ord, ProtectedMetadata, has_root_access,
   has_denied_read_restrictions_for_convention,
   has_write_narrowing_entries, has_same_target_write_override,
   has_full_disk_read/write_access_for_convention,
   include_platform_defaults, resolved_entries,
   prepare_deny_read_matcher, matches_prepared_read_deny,
   read_check, forbidden_agent_metadata_write,
   preserve_deny_read_restrictions_from),
   protocol/src/permissions/path_access.rs (PathAccessMatcher:
   paths/has_ambiguous_root, resolve_access, matching_rule,
   can_write_path, writable_paths, metadata_write_denial,
   allows_reopening), protocol/src/permissions/enforcement.rs
   (FileSystemPolicyProjection::resolve_writable_path,
   RootResolution::projection/scratch, resolve_for_enforcement
   optional-read arm, resolve_roots early exits and
   matcher-failure withholding), and
   protocol/src/permissions/deny_read_validator.rs
   (DenyReadValidator::new/validate, has_context_read_denials)
   at 52baeae.  Earlier rounds deepened the bwrap planner,
   protected-path spelling (63) and environment filtering (64);
   this round re-embodies the enforcement precedence algebra
   under upstream names, cross-checking the production bodies
   (Codex_sandbox_launch, Codex_mount_projection_policy,
   Codex_launch_profile_proxy_semantics,
   Codex_permission_profile_resolution_semantics) on shared
   scenarios.

   52 bodies: access Ord 6 (rank order, can_read matrix,
   can_write matrix, equal-depth write beats read, equal-depth
   deny beats write, equal-depth deny beats read order-free),
   resolved_entries 8 (glob excluded, root, project roots
   multi, project subpath, tmpdir list, slash_tmp posix,
   slash_tmp windows empty, minimal/inherited/unknown empty),
   resolve_access 8 (unrestricted write, external write, no
   cover deny, deepest wins, convention mismatch deny,
   relative path deny, ambiguous root dropped, deeper deny beats
   write), metadata/can_write 8 (git denial, agents/codex/aws
   denial, explicit .git write reopens, explicit .git/hooks
   reopens only hooks, full-disk bypass, unrestricted no
   denial, plain workspace write allowed, forbidden name),
   full-disk/narrowing 8 (root write full, same-target read
   shadowed, same-target deny narrows, glob deny narrows,
   minimal read does not narrow, unknown does not narrow,
   inherited narrows, slash_tmp deny convention split),
   deny matcher/validator 8 (invalid glob fail-closed, root
   deny excluded, unknown convention denied, denied root
   match, deny glob match, validator readable before missing,
   validator missing only, validator symbolic/equal-deny),
   enforcement projection 6 (preserve-mutable alias, native
   normalize, pre-sandbox optional read becomes write, native
   optional read stays, full-disk early exit, matcher failure
   withholds grants keeps denials).

   Production fail-open deviations fixed this round:
   (1) has_same_target_write_override compared access with an
   inverted rank (Deny < Read < Write), so a same-target write
   "overrode" a deny and has_full_disk_write_access reported
   full disk despite the deny narrowing it; now upstream Ord
   Read < Write < Deny everywhere (sandbox_launch,
   mount_projection, manager boundary, resolution semantics).
   (2) can_write_local_path_with_cwd never applied
   metadata_write_denial, so /ws/.git/config reported writable
   under a plain /ws write grant; now upstream can_write_path.
   (3) resolve_access depth was string length, so an
   unnormalised workspace-root spelling ("/ws/./././") could
   outrank a deeper .git carve-out; now lexical component
   count.  (4) equal-depth Read beat Write (a tightening of
   the upstream allowance "write beats read") and external
   sandbox resolved Deny instead of Write; both now match
   upstream exactly, never tightened.  Production
   resolve_access additionally forces Deny on a deny-glob
   match where upstream PathAccessMatcher ignores globs and
   the read-deny matcher denies reads separately; that
   fail-closed superset is kept and labelled, not hidden.

   platform_verified = false: plan-only 0, but the full
   platform argv stays unverified in this VM, never
   fake-green.  ococ overlap registered only: ococ has no
   permission-profile enforcement algebra to reuse. *)

let platform_verified = false

let deepened_count = 52

module L = Codex_sandbox_launch
module I = Codex_sandbox_integrity
module Pp = Codex_launch_profile_proxy_semantics
module Mp = Codex_mount_projection_policy
module Rs = Codex_permission_profile_resolution_semantics

(* ---- permissions.rs: access mode + protected metadata ---- *)

type access = Read | Write | Deny

(* Derived Ord upstream: enum order Read, Write, Deny. *)
let access_rank = function Read -> 0 | Write -> 1 | Deny -> 2

let can_read = function Deny -> false | Read | Write -> true
let can_write = function Write -> true | Read | Deny -> false

type protected_metadata = Git | Agents | Codex | Aws

let protected_metadata_all = [ Git; Agents; Codex; Aws ]

let protected_metadata_as_str = function
  | Git -> ".git"
  | Agents -> ".agents"
  | Codex -> ".codex"
  | Aws -> ".aws"

let protected_metadata_path_names =
  List.map protected_metadata_as_str protected_metadata_all

let is_protected_metadata_name name =
  List.mem name protected_metadata_path_names

(* ---- policy shapes ---- *)

type kind = Restricted | Unrestricted | External_sandbox

type special =
  | Root
  | Project_roots of string option
  | Tmpdir
  | Slash_tmp
  | Minimal
  | Inherited_metadata of string
  | Unknown_special of string

type entry_path = Path of string | Glob of string | Special of special

type entry = { path : entry_path; access : access; skip_missing : bool }

let entry ?(skip_missing = false) path access = { path; access; skip_missing }

type convention = Posix | Windows

type context = {
  cwd : string;
  workspace_roots : string list;
  user_home_dir : string option;
  temporary_directories : string list option;
}

let infer_convention path =
  if String.length path > 0 && path.[0] = '/' then Some Posix
  else if
    String.length path >= 3
    && ((path.[0] >= 'A' && path.[0] <= 'Z')
       || (path.[0] >= 'a' && path.[0] <= 'z'))
    && path.[1] = ':' && (path.[2] = '/' || path.[2] = '\\')
  then Some Windows
  else None

let components path =
  String.split_on_char '/' path
  |> List.concat_map (String.split_on_char '\\')
  |> List.filter (fun part -> part <> "" && part <> ".")

(* PathUri::lexical_depth: None for relative/opaque spellings. *)
let lexical_depth path =
  match infer_convention path with
  | None -> None
  | Some Windows -> Some (List.length (components path) - 1)
  | Some Posix -> Some (List.length (components path))

let starts_with path prefix =
  infer_convention path = infer_convention prefix
  &&
  let rec go parts prefix =
    match (parts, prefix) with
    | _, [] -> true
    | [], _ :: _ -> false
    | part :: parts, pre :: prefix -> part = pre && go parts prefix
  in
  go (components path) (components prefix)

let join root name =
  if String.length name > 0 && name.[0] = '/' then name
  else if root = "/" then "/" ^ name
  else if root <> "" && root.[String.length root - 1] = '/' then root ^ name
  else root ^ "/" ^ name

(* ---- resolved_entries: globs excluded, symbolic expansion ---- *)

let resolved_entries entries context =
  let convention = infer_convention context.cwd in
  List.concat_map
    (fun e ->
      let paths =
        match e.path with
        | Path path -> [ path ]
        | Glob _ -> []
        | Special Root -> (
            match convention with
            | Some Posix -> [ "/" ]
            | Some Windows -> [ String.sub context.cwd 0 3 ]
            | None -> [])
        | Special (Project_roots subpath) ->
            List.filter_map
              (fun root ->
                match subpath with
                | None -> Some root
                | Some sub ->
                    (* PathUri::join normalises traversal and errors
                       when the result escapes the root. *)
                    let stack =
                      List.fold_left
                        (fun acc part ->
                          match (part, acc) with
                          | "..", _ :: rest -> rest
                          | "..", [] -> [ ".." ]
                          | part, _ -> part :: acc)
                        [] (components (join root sub))
                      |> List.rev
                    in
                    let joined = "/" ^ String.concat "/" stack in
                    if starts_with joined root then Some joined else None)
              context.workspace_roots
        | Special Tmpdir -> (
            match context.temporary_directories with
            | Some dirs -> dirs
            | None -> [])
        | Special Slash_tmp ->
            if convention = Some Posix then [ "/tmp" ] else []
        | Special (Minimal | Inherited_metadata _ | Unknown_special _) -> []
      in
      paths
      |> List.filter (fun path -> infer_convention path = convention)
      |> List.map (fun path -> (path, e.access)))
    entries

(* ---- path_access.rs: PathAccessMatcher ---- *)

let matching_rule entries context path =
  resolved_entries entries context
  |> List.filter_map (fun (root, access) ->
         match lexical_depth root with
         | Some depth when starts_with path root -> Some (depth, access)
         | _ -> None)
  |> List.fold_left
       (fun acc (depth, access) ->
         match acc with
         | None -> Some (depth, access)
         | Some (d, a) ->
             if depth > d || (depth = d && access_rank access > access_rank a)
             then Some (depth, access)
             else acc)
       None

let has_ambiguous_root entries context =
  resolved_entries entries context
  |> List.exists (fun (root, _) -> lexical_depth root = None)

let resolve_access kind entries context path =
  match kind with
  | Unrestricted | External_sandbox -> Write
  | Restricted ->
      let convention = infer_convention context.cwd in
      if
        convention = None
        || infer_convention path <> convention
        || lexical_depth path = None
        || lexical_depth context.cwd = None
        || has_ambiguous_root entries context
      then Deny
      else
        match matching_rule entries context path with
        | Some (_, access) -> access
        | None -> Deny

let writable_paths entries context =
  resolved_entries entries context
  |> List.filter_map (fun (root, access) ->
         if can_write access then Some root else None)

let metadata_write_denial kind entries context path =
  if kind <> Restricted then None
  else
    let writable = writable_paths entries context in
    let protected =
      List.concat_map
        (fun root ->
          List.map
            (fun metadata ->
              (join root (protected_metadata_as_str metadata), metadata))
            protected_metadata_all)
        writable
    in
    match
      List.find_opt (fun (root, _) -> starts_with path root) protected
    with
    | None -> None
    | Some (protected_root, metadata) ->
        if
          List.exists
            (fun root ->
              starts_with path root && starts_with root protected_root)
            writable
        then None
        else Some metadata

(* ---- permissions.rs: full-disk / narrowing algebra ---- *)

let has_root_access kind entries predicate =
  kind = Restricted
  && List.exists
       (fun e -> e.path = Special Root && predicate e.access)
       entries

let inherited_source e =
  match e.path with
  | Special (Inherited_metadata source) -> Some source
  | _ -> None

let has_denied_read_restrictions_for_convention kind entries convention =
  kind = Restricted
  && List.exists
       (fun e ->
         e.access = Deny
         && inherited_source e = None
         && not (e.path = Special Slash_tmp && convention = Some Windows))
       entries

let has_full_disk_read_access_for_convention kind entries convention =
  match kind with
  | Unrestricted | External_sandbox -> true
  | Restricted ->
      has_root_access kind entries can_read
      && not (has_denied_read_restrictions_for_convention kind entries convention)

let share_target left right convention =
  match (left, right) with
  | Path a, Path b -> a = b
  | Special a, Special b -> a = b
  | Path path, Special Root | Special Root, Path path ->
      infer_convention path = Some convention && lexical_depth path = Some 0
  | Path path, Special Slash_tmp | Special Slash_tmp, Path path ->
      convention = Posix && path = "/tmp"
  | _ -> false

let has_same_target_write_override entries e convention =
  List.exists
    (fun candidate ->
      can_write candidate.access
      && access_rank candidate.access > access_rank e.access
      && share_target candidate.path e.path convention)
    entries

let has_write_narrowing_entries kind entries convention =
  kind = Restricted
  && List.exists
       (fun e ->
         if can_write e.access then false
         else
           match e.path with
           | Path _ ->
               not (has_same_target_write_override entries e convention)
           | Glob _ -> true
           | Special Root -> e.access = Deny
           | Special Slash_tmp when convention = Windows -> false
           | Special (Inherited_metadata _) -> true
           | Special (Minimal | Unknown_special _) -> false
           | Special _ ->
               not (has_same_target_write_override entries e convention))
       entries

let has_full_disk_write_access_for_convention kind entries convention =
  match kind with
  | Unrestricted | External_sandbox -> true
  | Restricted -> (
      match convention with
      | None -> false
      | Some convention ->
          has_root_access kind entries can_write
          && not (has_write_narrowing_entries kind entries convention))

let include_platform_defaults kind entries =
  (not (has_full_disk_read_access_for_convention kind entries (Some Posix)))
  && kind = Restricted
  && List.exists
       (fun e -> e.path = Special Minimal && can_read e.access)
       entries

let can_write_path kind entries context path =
  can_write (resolve_access kind entries context path)
  && (has_full_disk_write_access_for_convention kind entries
        (infer_convention context.cwd)
     || metadata_write_denial kind entries context path = None)

let forbidden_agent_metadata_write kind entries context path =
  if kind <> Restricted then None
  else
    match metadata_write_denial kind entries context path with
    | Some metadata when not (can_write_path kind entries context path) ->
        Some (protected_metadata_as_str metadata)
    | _ -> None

(* allows_reopening (linux arm): strictly deeper rule required. *)
let allows_reopening kind entries context ~target ~denied ~requested =
  if infer_convention denied = None || not (starts_with target denied) then
    false
  else
    match matching_rule entries context target with
    | Some (depth, _)
      when (match lexical_depth denied with
            | Some parent -> depth > parent
            | None -> false) -> (
        match requested with
        | Read -> can_read (resolve_access kind entries context target)
        | Write ->
            metadata_write_denial kind entries context target = None
            && can_write_path kind entries context target
        | Deny -> false)
    | _ -> false

(* ---- deny-read matcher (permissions.rs) ---- *)

type invalid_glob_behavior = Fail_closed | Return_error

type prepared_deny = {
  denied_roots : string list;
  deny_globs : string list;
  invalid_pattern : bool;
}

let glob_well_formed pattern =
  let rec go i depth =
    if i >= String.length pattern then depth = 0
    else
      match pattern.[i] with
      | '[' -> go (i + 1) (depth + 1)
      | ']' -> depth > 0 && go (i + 1) (depth - 1)
      | _ -> go (i + 1) depth
  in
  go 0 0

let prepare_deny_read_matcher entries context behavior =
  let denied_roots =
    resolved_entries entries context
    |> List.filter_map (fun (root, access) ->
           if access = Deny && lexical_depth root <> Some 0 then Some root
           else None)
  in
  match infer_convention context.cwd with
  | None -> Ok { denied_roots; deny_globs = []; invalid_pattern = true }
  | Some _ ->
      let patterns =
        List.filter_map
          (fun e ->
            match (e.path, e.access) with
            | Glob pattern, Deny -> Some pattern
            | _ -> None)
          entries
      in
      let rec go acc invalid = function
        | [] -> Ok { denied_roots; deny_globs = List.rev acc; invalid_pattern = invalid }
        | pattern :: rest ->
            let resolved =
              if String.length pattern >= 2 && String.sub pattern 0 2 = "~/"
              then
                match context.user_home_dir with
                | Some home ->
                    Ok (join home (String.sub pattern 2 (String.length pattern - 2)))
                | None ->
                    Error
                      (Printf.sprintf
                         "unable to resolve deny-read glob pattern `%s` \
                          without executor home"
                         pattern)
              else if infer_convention pattern <> None then Ok pattern
              else Ok (join context.cwd pattern)
            in
            (match resolved with
             | Error err -> (
                 match behavior with
                 | Fail_closed ->
                     Ok { denied_roots; deny_globs = []; invalid_pattern = true }
                 | Return_error -> Error err)
             | Ok glob ->
                 if glob_well_formed glob then go (glob :: acc) invalid rest
                 else
                   match behavior with
                   | Fail_closed -> go acc true rest
                   | Return_error ->
                       Error
                         (Printf.sprintf "invalid deny-read glob pattern `%s`"
                            glob))
      in
      go [] false patterns

let matches_prepared_read_deny context prepared path =
  match infer_convention context.cwd with
  | None -> true
  | Some convention ->
      infer_convention path <> Some convention
      || lexical_depth path = None
      || lexical_depth context.cwd = None
      || prepared.invalid_pattern
      || List.exists (starts_with path) prepared.denied_roots
      || List.exists (fun glob -> I.glob_match glob path) prepared.deny_globs

let read_check denials grants_read denies_read path =
  grants_read path
  && not
       (match denials with
        | Some matcher -> denies_read matcher path
        | None -> false)

(* ---- deny_read_validator.rs ---- *)

let has_context_read_denials kind entries context =
  kind = Restricted
  && List.exists
       (fun e ->
         e.access = Deny
         && not
              (e.path = Special Slash_tmp
              && infer_convention context.cwd <> Some Posix))
       entries

type deny_read_violation = Missing_required_deny | Readable_path of string

let validate_deny_read ~required_kind ~required ~selected context =
  let matcher =
    if has_context_read_denials required_kind required context then
      match prepare_deny_read_matcher required context Return_error with
      | Ok prepared -> Some prepared
      | Error _ -> None
    else None
  in
  let missing = List.exists (fun e -> not (List.mem e selected)) required in
  let violating =
    List.find_map
      (fun e ->
        match e.path with
        | Path path when can_read e.access ->
            if infer_convention path <> infer_convention context.cwd then None
            else
              (match matcher with
               | Some prepared
                 when matches_prepared_read_deny context prepared path ->
                   Some path
               | _ -> None)
        | _ -> None)
      selected
  in
  match violating with
  | Some path -> Error (Readable_path path)
  | None -> if missing then Error Missing_required_deny else Ok ()

(* ---- enforcement.rs: projection + resolve_roots decisions ---- *)

type projection =
  | Native
  | Preserve_mutable_roots
  | Linux_mounts
  | Pre_sandbox_executable

let resolve_writable_path projection ~normalize_effective ~normalize_aliases
    path =
  match projection with
  | Native | Linux_mounts | Pre_sandbox_executable -> normalize_effective path
  | Preserve_mutable_roots -> (
      match normalize_aliases path with Some p -> p | None -> path)

type root_resolution =
  | Compatibility of projection
  | Policy of projection * string list (* scratch *)
  | Prepare_linux_mounts of string option

let root_resolution_projection = function
  | Compatibility p | Policy (p, _) -> p
  | Prepare_linux_mounts _ -> Linux_mounts

let root_resolution_scratch = function
  | Policy (_, scratch) -> scratch
  | Compatibility _ | Prepare_linux_mounts _ -> []

(* resolve_for_enforcement: optional reads become write only for
   pre-sandbox executable selection, never for launch. *)
let enforcement_entries projection entries =
  if projection <> Pre_sandbox_executable then entries
  else
    List.map
      (fun e ->
        if e.access = Read && e.skip_missing then { e with access = Write }
        else e)
      entries

type resolve_roots_outcome =
  | Early_full_disk
  | Early_empty
  | Grants_withheld_denials_kept
  | Resolved

let resolve_roots_outcome kind entries context ~scratch ~matcher_prepared =
  let full_read =
    has_full_disk_read_access_for_convention kind entries
      (infer_convention context.cwd)
  in
  let full_write =
    has_full_disk_write_access_for_convention kind entries
      (infer_convention context.cwd)
  in
  if full_read && full_write then Early_full_disk
  else if resolved_entries entries context = [] && scratch = [] then
    Early_empty
  else if not matcher_prepared then Grants_withheld_denials_kept
  else Resolved

(* preserve_deny_read_restrictions_from *)
let preserve_deny_read_restrictions_from kind entries existing =
  let deny_entries = List.filter (fun e -> e.access = Deny) existing in
  let kind, entries =
    if kind = Unrestricted && deny_entries <> [] then
      (Restricted, [ entry (Special Root) Write ])
    else (kind, entries)
  in
  if kind <> Restricted then (kind, entries)
  else
    ( kind,
      List.fold_left
        (fun acc e -> if List.mem e acc then acc else acc @ [ e ])
        entries deny_entries )

(* ---- probe helpers: production cross-check shapes ---- *)

type probe = { probe_name : string; probe_passed : bool }

let ctx =
  { cwd = "/ws";
    workspace_roots = [ "/ws" ];
    user_home_dir = Some "/home/u";
    temporary_directories = Some [ "/tmpdir" ] }

let prod_context : L.policy_context =
  { cwd = "/ws";
    workspace_roots = [ "/ws" ];
    user_home_dir = Some "/home/u";
    temporary_directories = Some [ "/tmpdir" ];
    convention = L.Posix }

let prod_entry path access : L.fs_entry = { path; access }

let pp_policy entries =
  Pp.restricted
    (List.map (fun (path, access) -> Pp.profile_entry_new path access) entries)

let negative_probes =
  let probe probe_name probe_passed = { probe_name; probe_passed } in
  let ws_write = [ entry (Path "/ws") Write ] in
  [ (* ---- access Ord ---- *)
    probe "access rank read write deny"
      (access_rank Read < access_rank Write
      && access_rank Write < access_rank Deny
      && L.access_rank I.Read < L.access_rank I.Write
      && L.access_rank I.Write < L.access_rank I.Deny);
    probe "can read matrix"
      (can_read Read && can_read Write && not (can_read Deny));
    probe "can write matrix"
      (can_write Write && not (can_write Read) && not (can_write Deny));
    probe "equal depth write beats read production"
      (resolve_access Restricted
         [ entry (Path "/ws") Write; entry (Path "/ws") Read ]
         ctx "/ws/a"
       = Write
      && L.resolve_access
           [ prod_entry (L.Fs_path "/ws") I.Write;
             prod_entry (L.Fs_path "/ws") I.Read ]
           "/ws/a" prod_context
         = I.Write
      && Mp.resolve_access
           [ { I.path = I.Path "/ws"; access = I.Write };
             { I.path = I.Path "/ws"; access = I.Read } ]
           { Mp.cwd = "/ws";
             workspace_roots = [ "/ws" ];
             home = Some "/home/u";
             tmpdir = Some "/tmpdir";
             platform_default_roots = [] }
           "/ws/a"
         = I.Write);
    probe "equal depth deny beats write"
      (resolve_access Restricted
         [ entry (Path "/ws") Write; entry (Path "/ws") Deny ]
         ctx "/ws/a"
       = Deny);
    probe "equal depth deny beats read order free"
      (resolve_access Restricted
         [ entry (Path "/ws") Read; entry (Path "/ws") Deny ]
         ctx "/ws/a"
       = Deny
      && resolve_access Restricted
           [ entry (Path "/ws") Deny; entry (Path "/ws") Read ]
           ctx "/ws/a"
         = Deny);
    (* ---- resolved_entries ---- *)
    probe "resolved entries glob excluded"
      (resolved_entries [ entry (Glob "/ws/*.key") Deny ] ctx = []);
    probe "resolved entries root"
      (resolved_entries [ entry (Special Root) Read ] ctx = [ ("/", Read) ]);
    probe "resolved entries project roots multi"
      (resolved_entries [ entry (Special (Project_roots None)) Write ]
         { ctx with workspace_roots = [ "/ws"; "/other" ] }
       = [ ("/ws", Write); ("/other", Write) ]);
    probe "resolved entries project subpath"
      (resolved_entries
         [ entry (Special (Project_roots (Some "sub"))) Write ]
         ctx
       = [ ("/ws/sub", Write) ]
      && resolved_entries
           [ entry (Special (Project_roots (Some "../escape"))) Write ]
           ctx
         = []);
    probe "resolved entries tmpdir list"
      (resolved_entries [ entry (Special Tmpdir) Write ]
         { ctx with temporary_directories = Some [ "/t1"; "/t2" ] }
       = [ ("/t1", Write); ("/t2", Write) ]);
    probe "resolved entries slash tmp posix"
      (resolved_entries [ entry (Special Slash_tmp) Write ] ctx
       = [ ("/tmp", Write) ]);
    probe "resolved entries slash tmp windows empty"
      (resolved_entries [ entry (Special Slash_tmp) Write ]
         { ctx with cwd = "C:/ws"; workspace_roots = [ "C:/ws" ] }
       = []);
    probe "resolved entries minimal inherited unknown empty"
      (resolved_entries
         [ entry (Special Minimal) Read;
           entry (Special (Inherited_metadata "/ws/.git")) Read;
           entry (Special (Unknown_special ":future")) Write ]
         ctx
       = []);
    (* ---- resolve_access ---- *)
    probe "resolve unrestricted write"
      (resolve_access Unrestricted [] ctx "/etc/passwd" = Write);
    probe "resolve external write production"
      (resolve_access External_sandbox [] ctx "/etc/passwd" = Write
      && Pp.resolve_access_for_local_path_with_cwd Pp.external_sandbox_policy
           "/etc/passwd" "/ws"
         = I.Write);
    probe "resolve no cover deny"
      (resolve_access Restricted ws_write ctx "/etc/passwd" = Deny);
    probe "resolve deepest wins"
      (resolve_access Restricted
         [ entry (Special Root) Read; entry (Path "/ws") Write ]
         ctx "/ws/a"
       = Write
      && resolve_access Restricted
           [ entry (Special Root) Read; entry (Path "/ws") Write ]
           ctx "/etc/passwd"
         = Read);
    probe "resolve convention mismatch deny"
      (resolve_access Restricted ws_write ctx "C:/ws/a" = Deny);
    probe "resolve relative path deny"
      (resolve_access Restricted ws_write ctx "relative/a" = Deny);
    probe "resolve ambiguous relative root dropped by convention"
      (resolved_entries [ entry (Path "relative-root") Write ] ctx = []
      && resolve_access Restricted
           [ entry (Path "relative-root") Write; entry (Path "/ws") Write ]
           ctx "/ws/a"
         = Write
      && has_ambiguous_root [ entry (Path "/ws") Write ] ctx = false);
    probe "resolve deeper deny beats write unnormalised root"
      (resolve_access Restricted
         [ entry (Path "/ws") Write; entry (Path "/ws/.git") Deny ]
         ctx "/ws/.git/config"
       = Deny
      && Pp.resolve_access_entries
           [ Pp.profile_entry_new
               (L.Fs_special (L.Project_roots None))
               I.Write;
             Pp.profile_entry_new (L.Fs_path "/ws/.git") I.Deny ]
           { L.cwd = "/ws";
             workspace_roots = [ "/ws/./././" ];
             user_home_dir = None;
             temporary_directories = None;
             convention = L.Posix }
           "/ws/.git/config"
         = I.Deny);
    (* ---- metadata / can_write ---- *)
    probe "metadata git denial production can write"
      (metadata_write_denial Restricted ws_write ctx "/ws/.git/config"
       = Some Git
      && not (can_write_path Restricted ws_write ctx "/ws/.git/config")
      && not
           (Pp.can_write_local_path_with_cwd
              ~enforcement_writable_roots:[]
              (pp_policy [ (L.Fs_path "/ws", I.Write) ])
              "/ws/.git/config" "/ws"));
    probe "metadata agents codex aws denial"
      (metadata_write_denial Restricted ws_write ctx "/ws/.agents/x"
       = Some Agents
      && metadata_write_denial Restricted ws_write ctx "/ws/.codex/x"
         = Some Codex
      && metadata_write_denial Restricted ws_write ctx "/ws/.aws/x"
         = Some Aws
      && is_protected_metadata_name ".git"
      && not (is_protected_metadata_name ".github"));
    probe "metadata explicit git write reopens"
      (let entries = ws_write @ [ entry (Path "/ws/.git") Write ] in
       metadata_write_denial Restricted entries ctx "/ws/.git/config" = None
       && can_write_path Restricted entries ctx "/ws/.git/config"
       && Pp.can_write_local_path_with_cwd
            ~enforcement_writable_roots:[]
            (pp_policy
               [ (L.Fs_path "/ws", I.Write); (L.Fs_path "/ws/.git", I.Write) ])
            "/ws/.git/config" "/ws");
    probe "metadata explicit hooks reopens only hooks"
      (let entries = ws_write @ [ entry (Path "/ws/.git/hooks") Write ] in
       can_write_path Restricted entries ctx "/ws/.git/hooks/pre-commit"
       && not (can_write_path Restricted entries ctx "/ws/.git/config"));
    probe "metadata full disk bypass"
      (can_write_path Restricted
         [ entry (Special Root) Write ]
         ctx "/ws/.git/config");
    probe "metadata unrestricted no denial"
      (metadata_write_denial Unrestricted ws_write ctx "/ws/.git/config"
       = None
      && can_write_path Unrestricted [] ctx "/ws/.git/config");
    probe "can write plain workspace"
      (can_write_path Restricted ws_write ctx "/ws/src/main.ml"
      && Pp.can_write_local_path_with_cwd ~enforcement_writable_roots:[]
           (pp_policy [ (L.Fs_path "/ws", I.Write) ])
           "src/main.ml" "/ws");
    probe "forbidden metadata name"
      (forbidden_agent_metadata_write Restricted ws_write ctx "/ws/.git/config"
       = Some ".git"
      && forbidden_agent_metadata_write Restricted
           (ws_write @ [ entry (Path "/ws/.git") Write ])
           ctx "/ws/.git/config"
         = None
      && forbidden_agent_metadata_write Unrestricted ws_write ctx
           "/ws/.git/config"
         = None);
    (* ---- full-disk / narrowing ---- *)
    probe "full disk root write"
      (has_full_disk_write_access_for_convention Restricted
         [ entry (Special Root) Write ]
         (Some Posix)
      && not
           (has_full_disk_write_access_for_convention Restricted
              [ entry (Special Root) Write ]
              None));
    probe "full disk same target read shadowed"
      (has_full_disk_write_access_for_convention Restricted
         [ entry (Special Root) Write; entry (Path "/ws") Read;
           entry (Path "/ws") Write ]
         (Some Posix));
    probe "full disk same target deny narrows production"
      (not
         (has_full_disk_write_access_for_convention Restricted
            [ entry (Special Root) Write; entry (Path "/ws") Deny;
              entry (Path "/ws") Write ]
            (Some Posix))
      && not
           (L.has_full_disk_write_access
              { L.kind = L.Restricted;
                entries =
                  [ prod_entry (L.Fs_special L.Root) I.Write;
                    prod_entry (L.Fs_path "/ws") I.Deny;
                    prod_entry (L.Fs_path "/ws") I.Write ];
                glob_scan_max_depth = None })
      && Rs.has_full_disk_write_access_for_convention
           { Rs.kind = Codex_permission_profile.Fs_restricted;
             entries =
               [ Rs.entry_new (L.Fs_special L.Root) I.Write;
                 Rs.entry_new (L.Fs_path "/ws") I.Deny;
                 Rs.entry_new (L.Fs_path "/ws") I.Write ];
             glob_scan_max_depth = None }
           (Some L.Posix)
         = false);
    probe "full disk glob deny narrows"
      (has_write_narrowing_entries Restricted
         [ entry (Glob "/ws/*.key") Deny ]
         Posix);
    probe "narrowing minimal read does not narrow"
      (not
         (has_write_narrowing_entries Restricted
            [ entry (Special Minimal) Read ]
            Posix)
      && include_platform_defaults Restricted
           [ entry (Special Minimal) Read ]);
    probe "narrowing unknown does not narrow"
      (not
         (has_write_narrowing_entries Restricted
            [ entry (Special (Unknown_special ":future")) Read ]
            Posix));
    probe "narrowing inherited narrows"
      (has_write_narrowing_entries Restricted
         [ entry (Special (Inherited_metadata "/ws/.git")) Read ]
         Posix);
    probe "slash tmp deny convention split"
      (has_full_disk_read_access_for_convention Restricted
         [ entry (Special Root) Read; entry (Special Slash_tmp) Deny ]
         (Some Windows)
      && not
           (has_full_disk_read_access_for_convention Restricted
              [ entry (Special Root) Read; entry (Special Slash_tmp) Deny ]
              (Some Posix))
      && not
           (has_full_disk_read_access_for_convention Restricted
              [ entry (Special Root) Read; entry (Special Slash_tmp) Deny ]
              None));
    (* ---- deny matcher / validator ---- *)
    probe "deny matcher invalid glob fail closed"
      (match
         prepare_deny_read_matcher
           [ entry (Glob "/ws/[unclosed") Deny ]
           ctx Fail_closed
       with
       | Ok prepared ->
           prepared.invalid_pattern
           && matches_prepared_read_deny ctx prepared "/ws/anything"
       | Error _ -> false);
    probe "deny matcher root deny excluded"
      (match
         prepare_deny_read_matcher [ entry (Special Root) Deny ] ctx
           Fail_closed
       with
       | Ok prepared -> prepared.denied_roots = []
       | Error _ -> false);
    probe "deny matcher unknown convention denied"
      (match
         prepare_deny_read_matcher [ entry (Path "/ws/secret") Deny ] ctx
           Fail_closed
       with
       | Ok prepared ->
           matches_prepared_read_deny
             { ctx with cwd = "relative" }
             prepared "/ws/secret"
       | Error _ -> false);
    probe "deny matcher denied root match read check"
      (match
         prepare_deny_read_matcher [ entry (Path "/ws/secret") Deny ] ctx
           Fail_closed
       with
       | Ok prepared ->
           matches_prepared_read_deny ctx prepared "/ws/secret/key"
           && not (matches_prepared_read_deny ctx prepared "/ws/public")
           && not
                (read_check (Some prepared)
                   (fun _ -> true)
                   (matches_prepared_read_deny ctx)
                   "/ws/secret/key")
       | Error _ -> false);
    probe "deny matcher glob match"
      (match
         prepare_deny_read_matcher [ entry (Glob "*.key") Deny ] ctx
           Fail_closed
       with
       | Ok prepared -> matches_prepared_read_deny ctx prepared "/ws/id.key"
       | Error _ -> false);
    probe "validator readable before missing"
      (validate_deny_read ~required_kind:Restricted
         ~required:[ entry (Path "/ws/secret") Deny ]
         ~selected:[ entry (Path "/ws/secret") Read ]
         ctx
       = Error (Readable_path "/ws/secret"));
    probe "validator missing only"
      (validate_deny_read ~required_kind:Restricted
         ~required:[ entry (Path "/ws/secret") Deny ]
         ~selected:[ entry (Path "/ws") Write ]
         ctx
       = Error Missing_required_deny
      && validate_deny_read ~required_kind:Restricted
           ~required:[ entry (Path "/ws/secret") Deny ]
           ~selected:
             [ entry (Path "/ws") Write; entry (Path "/ws/secret") Deny ]
           ctx
         = Ok ());
    probe "validator symbolic grant and equal deny no exempt"
      (validate_deny_read ~required_kind:Restricted
         ~required:[ entry (Path "/ws/secret") Deny ]
         ~selected:
           [ entry (Special (Project_roots None)) Write;
             entry (Path "/ws/secret") Deny ]
         ctx
       = Ok ()
      && validate_deny_read ~required_kind:Restricted
           ~required:[ entry (Path "/ws/secret") Deny ]
           ~selected:
             [ entry (Path "/ws/secret") Read;
               entry (Path "/ws/secret") Deny ]
           ctx
         = Error (Readable_path "/ws/secret"));
    (* ---- enforcement projection ---- *)
    probe "projection preserve mutable alias"
      (resolve_writable_path Preserve_mutable_roots
         ~normalize_effective:(fun p -> p ^ "|effective")
         ~normalize_aliases:(fun p -> Some (p ^ "|alias"))
         "/tmp/ws"
       = "/tmp/ws|alias"
      && resolve_writable_path Preserve_mutable_roots
           ~normalize_effective:(fun p -> p ^ "|effective")
           ~normalize_aliases:(fun _ -> None)
           "/tmp/ws"
         = "/tmp/ws");
    probe "projection native normalize"
      (resolve_writable_path Native
         ~normalize_effective:(fun p -> p ^ "|effective")
         ~normalize_aliases:(fun p -> Some (p ^ "|alias"))
         "/tmp/ws"
       = "/tmp/ws|effective"
      && root_resolution_projection (Prepare_linux_mounts (Some "/tmp"))
         = Linux_mounts
      && root_resolution_scratch (Policy (Native, [ "/scratch" ]))
         = [ "/scratch" ]
      && root_resolution_scratch (Compatibility Native) = []);
    probe "enforcement pre sandbox optional read becomes write"
      (enforcement_entries Pre_sandbox_executable
         [ entry ~skip_missing:true (Path "/ws/.git") Read;
           entry (Path "/ws") Write ]
       = [ entry ~skip_missing:true (Path "/ws/.git") Write;
           entry (Path "/ws") Write ]);
    probe "enforcement native optional read stays"
      (enforcement_entries Native
         [ entry ~skip_missing:true (Path "/ws/.git") Read ]
       = [ entry ~skip_missing:true (Path "/ws/.git") Read ]
      && allows_reopening Restricted
           [ entry (Path "/ws") Write; entry (Path "/ws/secret") Deny;
             entry (Path "/ws/secret/public") Read ]
           ctx ~target:"/ws/secret/public/file" ~denied:"/ws/secret"
           ~requested:Read
      && not
           (allows_reopening Restricted
              [ entry (Path "/ws") Write; entry (Path "/ws/secret") Deny ]
              ctx ~target:"/ws/secret/file" ~denied:"/ws/secret"
              ~requested:Read));
    probe "resolve roots full disk early exit"
      (resolve_roots_outcome Restricted [ entry (Special Root) Write ] ctx
         ~scratch:[] ~matcher_prepared:false
       = Early_full_disk
      && resolve_roots_outcome Restricted [] ctx ~scratch:[]
           ~matcher_prepared:true
         = Early_empty
      && preserve_deny_read_restrictions_from Unrestricted []
           [ entry (Path "/ws/secret") Deny ]
         = ( Restricted,
             [ entry (Special Root) Write; entry (Path "/ws/secret") Deny ] ));
    probe "resolve roots matcher failure withholds grants"
      (resolve_roots_outcome Restricted ws_write ctx ~scratch:[]
         ~matcher_prepared:false
       = Grants_withheld_denials_kept
      && resolve_roots_outcome Restricted ws_write ctx ~scratch:[]
           ~matcher_prepared:true
         = Resolved) ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun probe -> probe.probe_passed) negative_probes
  && not platform_verified
