(* Permissions protected-target / target / path-access bodies
   (T2 protocol; transcription only, hard rule until
   2026-12-24 07:36 CST: compile sanity only).

   Upstream (codex 52baeae): codex-rs/protocol/src/
   permissions/protected_targets.rs (Protection,
   protect_ambient_metadata, metadata_link_paths,
   protect_metadata_symlink_targets, SeatbeltEntries
   allows_grant/resolve_for_seatbelt, resolve_denied_path,
   protected_link_paths, physical_path, missing_prefix),
   permissions/target.rs (ReadDenyMatcher::try_new_with_context,
   for_approved_command, workspace_write_with_path_uris,
   get_unreadable_roots_with_context, validate_context_paths,
   validate_managed_deny_read), permissions/path_access.rs
   (PathAccessMatcher resolve/matching/metadata denial,
   writable_paths, allows_reopening),
   permissions/local_aliases.rs (prepare_local_matching),
   permissions/deny_read_validator.rs (validator types),
   permissions/windows_glob.rs (scan type).
   Earlier rounds transcribed the path-policy engine in
   Codex_protocol_auxiliary_types / Codex_permissions_
   enforcement; the symlink-target protection and executor-
   context operations above were still unnamed here.

   Filesystem probes are injected records (the pattern this
   track uses for host effects); decision logic, wording and
   constants are transcribed 1:1. Reuse: writable-root shape
   from Codex_permissions_enforcement, protected metadata
   names from Codex_protocol_types. No dune dependency on
   the ococ library. *)

module Enforcement = Codex_permissions_enforcement

(* ============================================================
   1. Path helpers over lexical absolute paths *)

let is_absolute path = String.length path > 0 && path.[0] = '/'

let path_components path =
  String.split_on_char '/' path |> List.filter (fun s -> s <> "")

let path_depth path = List.length (path_components path)

let starts_with_path ~prefix path =
  prefix = path
  || (String.length path > String.length prefix
      && String.sub path 0 (String.length prefix) = prefix
      && (prefix = "/" || path.[String.length prefix] = '/'))

let strip_prefix_path ~prefix path =
  if path = prefix then Some ""
  else if starts_with_path ~prefix path then
    let n = String.length prefix in
    Some (String.sub path (n + 1) (String.length path - n - 1))
  else None

(* Path::join: an absolute suffix replaces the root
   (fix round 14: absolute symlink targets were appended
   under the link's directory instead of replacing it). *)
let join_path root suffix =
  if suffix = "" then root
  else if suffix.[0] = '/' then suffix
  else if root = "/" then "/" ^ suffix
  else if root = "" then suffix
  else root ^ "/" ^ suffix

let parent_path path =
  match String.rindex_opt path '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub path 0 i)

let file_name path =
  match String.rindex_opt path '/' with
  | Some i when i + 1 < String.length path ->
      Some (String.sub path (i + 1) (String.length path - i - 1))
  | _ -> None

let ancestors_inclusive path =
  let rec go acc p =
    match parent_path p with
    | None -> p :: acc
    | Some parent when parent = p -> p :: acc
    | Some parent -> go (p :: acc) parent
  in
  List.rev (go [] path)

(* ============================================================
   2. Protection + injected filesystem (protected_targets.rs) *)

type protection = Protection_subtree | Protection_entry

type fs_probe = {
  symlink_metadata : string -> (bool * bool, string) result;
    (* Ok (is_symlink, is_dir); Error kind name *)
  read_link : string -> (string, string) result;
  canonicalize : string -> (string, string) result;
  is_git_pointer_file : string -> bool;
  read_gitdir_pointer : string -> (string option, string) result;
  normalize_system_aliases : string -> (string, string) result;
}

let absent_kind kind = kind = "NotFound" || kind = "NotADirectory"

(* missing_prefix: absent errors prove missing; InvalidFilename
   (PATH_MAX) only if a shorter prefix proves it. Upstream
   walks ancestors root-first and the FIRST erroring prefix
   decides (absent proves missing, anything else is fatal);
   fix round 14: the old find_map skipped non-absent errors
   and could prove missing from a deeper prefix. *)
let missing_prefix probe path err_kind =
  if absent_kind err_kind then Some path
  else if err_kind <> "InvalidFilename" then None
  else
    let rec go = function
      | [] -> None
      | prefix :: rest -> (
          match probe.symlink_metadata prefix with
          | Ok _ -> go rest
          | Error kind -> if absent_kind kind then Some prefix else None)
    in
    go (List.rev (ancestors_inclusive path))

(* physical_path: resolve the existing prefix, keep suffix. *)
let rec physical_path probe path =
  match probe.canonicalize path with
  | Ok base -> Ok base
  | Error kind -> (
      match missing_prefix probe path kind with
      | None -> Error kind
      | Some missing -> (
          match parent_path missing with
          | None -> Error kind
          | Some ancestor -> (
              match physical_path probe ancestor with
              | Error e -> Error e
              | Ok base -> (
                  match strip_prefix_path ~prefix:ancestor path with
                  | Some suffix -> Ok (join_path base suffix)
                  | None -> Error "strip_prefix"))))

(* protected_link_paths: walk symlink chains keeping every
   link from being retargeted. Metadata protection covers the
   first missing component; a literal denial keeps the full
   suffix so siblings remain readable. Cycle => no Subtree
   destination. 40-link cap with upstream wording.
   Fix round 14 rewrite as the upstream state machine
   (protected_targets.rs 'links loop): the old recursion
   never walked the components remaining after a symlink
   (metadata destinations lost their suffix), dropped the
   traversed-parent entries on a cycle, appended absolute
   symlink targets under the link directory, and lost the
   requires-directory "/." tail. *)
let protected_link_paths probe ~is_macos ~is_linux target metadata_link =
  let literal_denial = metadata_link = None in
  let paths = ref [] in
  (* active: (link, pending tail) in push order, oldest first *)
  let active = ref [] in
  (match metadata_link with
   | Some link ->
       active := [ (link, "") ];
       paths := [ (link, Protection_subtree) ]
   | None -> ());
  let traversed_parents = ref [] in
  let unresolved_suffix = ref "" in
  let terminal = ref Protection_subtree in
  let push_suffix suffix =
    (* PathBuf::push: absolute replaces, empty is a no-op *)
    if suffix <> "" then
      unresolved_suffix :=
        if suffix.[0] = '/' then suffix
        else if !unresolved_suffix = "" then suffix
        else !unresolved_suffix ^ "/" ^ suffix
  in
  let components_of target =
    String.split_on_char '/' target
    |> List.filter (fun s -> s <> "" && s <> ".")
  in
  let requires_directory_of target =
    let n = String.length target in
    n > 0
    && (target.[n - 1] = '/'
       || (n > 1 && String.sub target (n - 2) 2 = "/."))
  in
  (* 'links loop: [path] is the resolved prefix so far (""
     before the root component, as upstream PathBuf::new).
     Returns Ok (Some destination) | Ok None (cycle). *)
  let rec links target path =
    let requires_directory = requires_directory_of target in
    let unresolved_tail rest =
      let joined = String.concat "/" rest in
      if requires_directory then
        if joined = "" then "." else joined ^ "/."
      else joined
    in
    (* Literal-denial finish: keep the resolved prefix and the
       entire denied suffix (this link's rest, then each
       enclosing link's pending tail, innermost first). *)
    let finish path rest =
      if not literal_denial then Ok (Some path)
      else
        let suffixes =
          unresolved_tail rest
          :: List.map snd (List.rev !active)
        in
        if
          List.exists
            (fun suffix ->
              List.mem ".." (String.split_on_char '/' suffix))
            suffixes
        then
          Error
            "cannot resolve parent traversal below an unresolved \
             deny-read target"
        else begin
          List.iter push_suffix suffixes;
          Ok (Some path)
        end
    in
    let rec step path = function
      | [] -> (
          (* Finish this link's target, then walk the remaining
             path from its resolved directory. *)
          match List.rev !active with
          | [] -> Ok (Some path)
          | (_, remaining) :: older ->
              active := List.rev older;
              links remaining path)
      | ".." :: rest -> (
          let base = if path = "" then "." else path in
          match probe.canonicalize base with
          | Error e -> Error e
          | Ok directory ->
              traversed_parents := !traversed_parents @ [ directory ];
              let popped =
                match parent_path path with
                | Some parent -> parent
                | None -> if path = "/" then "/" else ""
              in
              step popped rest)
      | name :: rest -> (
          let candidate = join_path path name in
          match probe.symlink_metadata candidate with
          | Ok (true, _) -> (
              (* macOS seals top-level aliases such as /tmp. *)
              let system_path =
                if is_macos then probe.normalize_system_aliases candidate
                else Ok candidate
              in
              match system_path with
              | Error e -> Error e
              | Ok system_path when is_macos && system_path <> candidate ->
                  links
                    (join_path system_path (unresolved_tail rest))
                    candidate
              | Ok _ -> (
                  match probe.read_link candidate with
                  | Error e -> Error e
                  | Ok next -> (
                      let parent =
                        match parent_path candidate with
                        | Some parent -> parent
                        | None -> "/"
                      in
                      match probe.canonicalize parent with
                      | Error e -> Error e
                      | Ok directory ->
                          let link = join_path directory name in
                          if
                            List.exists
                              (fun (resolving, _) -> resolving = link)
                              !active
                          then Ok None
                          else if List.length !paths = 40 then
                            Error
                              (Printf.sprintf
                                 "too many links in protected path %s"
                                 link)
                          else begin
                            active :=
                              !active
                              @ [ (link, unresolved_tail rest) ];
                            paths :=
                              !paths @ [ (link, Protection_entry) ];
                            links (join_path directory next) ""
                          end)))
          | Ok (false, true) -> step candidate rest
          | Ok (false, false) ->
              if
                requires_directory || rest <> []
                || List.exists (fun (_, tail) -> tail <> "") !active
              then terminal := Protection_entry;
              finish candidate rest
          | Error kind
            when is_linux && literal_denial
                 && kind = "PermissionDenied" ->
              push_suffix name;
              finish path rest
          | Error kind when absent_kind kind -> finish candidate rest
          | Error kind -> Error kind)
    in
    (* Absolute targets restart at the root component;
       relative remaining tails continue from [path]. *)
    let initial_path =
      if target <> "" && target.[0] = '/' then "/" else path
    in
    step initial_path (components_of target)
  in
  match links target "" with
  | Error e -> Error e
  | Ok destination -> (
      let with_traversed paths =
        let extra =
          List.filter
            (fun directory ->
              not
                (List.exists
                   (fun (path, _) ->
                     starts_with_path ~prefix:directory path)
                   paths))
            !traversed_parents
          |> List.map (fun d -> (d, Protection_entry))
        in
        paths @ extra
      in
      match destination with
      | None -> Ok (with_traversed !paths)
      | Some destination -> (
          match physical_path probe destination with
          | Error e -> Error e
          | Ok physical ->
              let paths =
                if literal_denial then begin
                  let with_entry =
                    if !terminal = Protection_entry then
                      !paths @ [ (physical, Protection_entry) ]
                    else !paths
                  in
                  (* Join before normalizing so a leading ~
                     stays literal; absolutize then drops "."
                     components (the requires-directory tail). *)
                  let suffix =
                    String.split_on_char '/' !unresolved_suffix
                    |> List.filter (fun s -> s <> "" && s <> ".")
                    |> String.concat "/"
                  in
                  let denied =
                    if suffix = "" then physical
                    else if !unresolved_suffix.[0] = '/' then
                      "/" ^ suffix
                    else physical ^ "/" ^ suffix
                  in
                  with_entry @ [ (denied, Protection_subtree) ]
                end
                else !paths @ [ (physical, !terminal) ]
              in
              Ok (with_traversed paths)))

(* metadata_link_paths: canonical parent + literal file name,
   relative target (including .. after a symlink) kept intact. *)
let metadata_link_paths probe ~is_macos ~is_linux source =
  match parent_path source with
  | None -> Error "InvalidInput"
  | Some parent -> (
      match (probe.canonicalize parent, file_name source) with
      | Error e, _ -> Error e
      | _, None -> Error "InvalidInput"
      | Ok directory, Some name -> (
          let link = join_path directory name in
          match probe.read_link link with
          | Error e -> Error e
          | Ok target ->
              protected_link_paths probe ~is_macos ~is_linux
                (join_path directory target) (Some link)))

(* resolve_denied_path: first Subtree entry, cycle is an error
   with upstream wording. *)
let resolve_denied_path probe ~is_macos ~is_linux path =
  match protected_link_paths probe ~is_macos ~is_linux path None with
  | Error e -> Error e
  | Ok entries -> (
      match
        List.find_map
          (fun (p, protection) ->
            if protection = Protection_subtree then Some p else None)
          entries
      with
      | Some p -> Ok p
      | None -> Error (Printf.sprintf "cyclic denied path %s" path))

(* ============================================================
   3. Writable-root protection application *)

type file_system_policy_projection =
  | Preserve_mutable_roots
  | Linux_mounts
  | Other_projection

type writable_root = Enforcement.writable_root

(* protect_metadata_symlink_targets decision core: collect
   protected (source, paths) pairs, then fold exclusions into
   each root comparing physical paths but writing exclusions
   back under the original root. *)
let collect_protected_sources probe ~is_macos ~is_linux roots is_source
    inherited =
  let local =
    List.concat_map
      (fun root ->
        if is_source root.Enforcement.wr_root then
          List.map
            (fun name ->
              (join_path root.Enforcement.wr_root name, false))
            root.Enforcement.wr_protected_metadata_names
        else [])
      roots
  in
  let sources = local @ List.map (fun s -> (s, true)) inherited in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (source, retained) :: rest -> (
        let retained_paths =
          if not retained then Ok []
          else
            match (parent_path source, file_name source) with
            | Some parent, Some name -> (
                match physical_path probe parent with
                | Error e -> Error e
                | Ok physical_parent ->
                    let base =
                      [ (join_path physical_parent name,
                         Protection_subtree) ]
                    in
                    if probe.is_git_pointer_file source then
                      match probe.read_gitdir_pointer source with
                      | Error e -> Error e
                      | Ok None -> Ok base
                      | Ok (Some target) -> (
                          match
                            protected_link_paths probe ~is_macos ~is_linux
                              target (Some source)
                          with
                          | Error e -> Error e
                          | Ok extra -> Ok (base @ extra))
                    else Ok base)
            | _ -> Error "InvalidInput"
        in
        match retained_paths with
        | Error e -> Error e
        | Ok base -> (
            match probe.symlink_metadata source with
            | Ok (true, _) -> (
                match metadata_link_paths probe ~is_macos ~is_linux source with
                | Error e -> Error e
                | Ok extra ->
                    let paths = base @ extra in
                    go ((source, paths) :: acc) rest)
            | Ok _ ->
                if base = [] then go acc rest
                else go ((source, base) :: acc) rest
            | Error kind when missing_prefix probe source kind <> None ->
                if base = [] then go acc rest
                else go ((source, base) :: acc) rest
            | Error kind -> Error kind))
  in
  go [] sources

(* protect_metadata_symlink_targets fold (fix round 14:
   only the collect half existed; the exclusion fold was an
   injected callback nobody supplied, so Entry protections
   and root-local exclusions were never recorded).
   Compare physical paths, but put each exclusion back
   under the original root: resolving an alias here can
   restrict a grant, it never redirects the grant. *)
let protect_metadata_symlink_targets probe ~is_macos ~is_linux roots
    projection is_source inherited =
  match
    collect_protected_sources probe ~is_macos ~is_linux roots is_source
      inherited
  with
  | Error e -> Error e
  | Ok [] -> Ok roots
  | Ok protected -> (
      let rec physical_roots acc = function
        | [] -> Ok (List.rev acc)
        | root :: rest -> (
            match physical_path probe root.Enforcement.wr_root with
            | Error e -> Error e
            | Ok physical -> physical_roots (physical :: acc) rest)
      in
      match physical_roots [] roots with
      | Error e -> Error e
      | Ok physical_roots ->
          let insert_entry entries entry =
            if List.mem entry entries then entries
            else List.sort_uniq String.compare (entry :: entries)
          in
          let apply root physical_root =
            List.fold_left
              (fun root (source, paths) ->
                if
                  is_source root.Enforcement.wr_root
                  && starts_with_path ~prefix:source
                       root.Enforcement.wr_root
                then
                  (* The policy explicitly reopened this part of
                     the protected metadata. *)
                  root
                else
                  List.fold_left
                    (fun root (path, protection) ->
                      let suffix =
                        strip_prefix_path ~prefix:physical_root path
                      in
                      let exclusion =
                        match suffix with
                        | Some suffix ->
                            Some
                              (join_path root.Enforcement.wr_root suffix)
                        | None ->
                            if
                              starts_with_path ~prefix:path physical_root
                            then
                              (* A write grant inside a traversal
                                 directory cannot replace it; a grant
                                 rooted inside the protected target
                                 must not reopen it either. *)
                              if
                                projection = Linux_mounts
                                && protection = Protection_entry
                                && not
                                     (List.exists
                                        (fun physical ->
                                          starts_with_path ~prefix:physical
                                            path)
                                        physical_roots)
                              then None
                              else Some root.Enforcement.wr_root
                            else None
                      in
                      match exclusion with
                      | None -> root
                      | Some exclusion -> (
                          match protection with
                          | Protection_entry
                            when projection <> Linux_mounts ->
                              let entries =
                                root.Enforcement.wr_protected_entries
                              in
                              let entries =
                                if suffix <> None then
                                  insert_entry entries exclusion
                                else entries
                              in
                              { root with
                                Enforcement.wr_protected_entries =
                                  insert_entry entries path }
                          | Protection_entry | Protection_subtree ->
                              (* A bind mount must protect the entire
                                 root-local subtree to seal its entry. *)
                              if
                                List.mem exclusion
                                  root.Enforcement.wr_read_only_subpaths
                              then root
                              else
                                { root with
                                  Enforcement.wr_read_only_subpaths =
                                    root.Enforcement.wr_read_only_subpaths
                                    @ [ exclusion ] }))
                    root paths)
              root protected
          in
          Ok (List.map2 apply roots physical_roots))

(* protect_ambient_metadata: a failed temp grant stays
   read-only even under a broader scratch grant; Linux
   cannot pin a symlink inode while its parent stays
   writable. Fix round 14: executes the real fold above
   (was an injected callback) and cannot_mount walks
   ancestors leaf-first stopping at the root (upstream
   take_while; the old filter also probed ancestors above
   the root). *)
let protect_ambient_metadata probe ~is_macos ~is_linux root projection =
  let resolved =
    protect_metadata_symlink_targets probe ~is_macos ~is_linux [ root ]
      projection (fun _ -> true) []
  in
  let cannot_mount =
    projection = Linux_mounts
    && List.exists
         (fun sub ->
           let rec take_until_root = function
             | [] -> []
             | ancestor :: _ when ancestor = root.Enforcement.wr_root ->
                 []
             | ancestor :: rest -> ancestor :: take_until_root rest
           in
           ancestors_inclusive sub |> take_until_root
           |> List.exists (fun a ->
                  match probe.symlink_metadata a with
                  | Ok (true, _) -> true
                  | _ -> false))
         (match resolved with
          | Ok [ protected ] ->
              protected.Enforcement.wr_read_only_subpaths
          | _ -> [])
    || projection = Linux_mounts
       && List.exists
         (fun sub ->
           let rec take_until_root = function
             | [] -> []
             | ancestor :: _ when ancestor = root.Enforcement.wr_root ->
                 []
             | ancestor :: rest -> ancestor :: take_until_root rest
           in
           ancestors_inclusive sub |> take_until_root
           |> List.exists (fun a ->
                  match probe.symlink_metadata a with
                  | Ok (true, _) -> true
                  | _ -> false))
         root.Enforcement.wr_read_only_subpaths
  in
  match resolved with
  | Ok [ protected ] when not cannot_mount -> protected
  | _ ->
      { root with
        Enforcement.wr_read_only_subpaths = [ root.Enforcement.wr_root ];
        wr_protected_metadata_names = [] }

(* ============================================================
   4. SeatbeltEntries (macOS) *)

type seatbelt_denial = {
  sd_named : string;
  sd_target : string option;
  sd_spellings : string list;
}

type seatbelt_entries = {
  se_protected : string list;
  se_denials : seatbelt_denial list;
}

let seatbelt_entries_default = { se_protected = []; se_denials = [] }

(* A grant can reopen a denial only if both its configured
   name and its destination are strict descendants. *)
let seatbelt_allows_grant entries name target =
  List.for_all
    (fun deny ->
      if starts_with_path ~prefix:deny.sd_named name then
        name <> deny.sd_named
        &&
        match deny.sd_target with
        | Some parent ->
            target <> parent && starts_with_path ~prefix:parent target
        | None -> false
      else
        not
          (List.exists
             (fun path ->
               starts_with_path ~prefix:path name
               || starts_with_path ~prefix:path target)
             deny.sd_spellings))
    entries.se_denials

(* resolve_for_seatbelt denial folding: literal denials keep
   every spelling (logical, physical prefixes with literal
   suffix, subtree target); Entry links are protected. *)
let seatbelt_utf8_deny_error =
  "Seatbelt deny-read paths must be valid UTF-8"

(* Rust str validity: entry.to_str() is None on any invalid
   UTF-8 sequence (overlong, surrogate, out of range, or
   truncated). *)
let is_valid_utf8 s =
  let n = String.length s in
  let cont i = i < n && Char.code s.[i] land 0xC0 = 0x80 in
  let byte i = Char.code s.[i] land 0x3F in
  let rec go i =
    if i >= n then true
    else
      let b0 = Char.code s.[i] in
      if b0 < 0x80 then go (i + 1)
      else if b0 >= 0xC2 && b0 <= 0xDF && cont (i + 1) then
        go (i + 2)
      else if b0 >= 0xE0 && b0 <= 0xEF && cont (i + 1) && cont (i + 2)
      then
        let cp =
          ((b0 land 0x0F) lsl 12) lor (byte (i + 1) lsl 6)
          lor byte (i + 2)
        in
        cp >= 0x800 && not (cp >= 0xD800 && cp <= 0xDFFF)
        && go (i + 3)
      else if
        b0 >= 0xF0 && b0 <= 0xF4 && cont (i + 1) && cont (i + 2)
        && cont (i + 3)
      then
        let cp =
          ((b0 land 0x07) lsl 18) lor (byte (i + 1) lsl 12)
          lor (byte (i + 2) lsl 6) lor byte (i + 3)
        in
        cp >= 0x10000 && cp <= 0x10FFFF && go (i + 4)
      else false
  in
  go 0

let seatbelt_denial_of_unreadable probe ~is_linux path =
  match probe.normalize_system_aliases path with
  | Error e -> Error e
  | Ok logical -> (
      match
        protected_link_paths probe ~is_macos:true ~is_linux path None
      with
      | Error e -> Error e
      | Ok entries ->
          let protected = ref [] in
          let spellings = ref [ logical ] in
          let target = ref None in
          let utf8_error = ref None in
          List.iter
            (fun (entry, protection) ->
              (* entry.to_str() must be Some upstream *)
              if not (is_valid_utf8 entry) then
                utf8_error := Some seatbelt_utf8_deny_error;
              match protection with
              | Protection_entry -> protected := entry :: !protected
              | Protection_subtree ->
                  target := Some entry;
                  spellings := entry :: !spellings)
            entries;
          (match !utf8_error with
           | Some e -> Error e
           | None ->
               let spelling_error = ref None in
               (* Upstream breaks at the first prefix that
                  canonicalizes to itself; shallower prefixes
                  are never probed. *)
               let rec walk = function
                 | [] -> ()
                 | prefix :: rest -> (
                     match probe.canonicalize prefix with
                     | Ok physical when physical = prefix -> ()
                     | Ok physical ->
                         (match strip_prefix_path ~prefix logical with
                          | Some suffix ->
                              spellings :=
                                join_path physical suffix :: !spellings
                          | None ->
                              spelling_error := Some "strip_prefix");
                         walk rest
                     | Error kind when absent_kind kind -> walk rest
                     | Error kind ->
                         spelling_error :=
                           Some
                             (Printf.sprintf
                                "cannot resolve denied path %s: %s"
                                prefix kind);
                         walk rest)
               in
               walk (ancestors_inclusive logical);
               (match !spelling_error with
                | Some e -> Error e
                | None ->
                    Ok
                      ( List.sort_uniq String.compare !protected,
                        { sd_named = logical; sd_target = !target;
                          sd_spellings =
                            List.sort_uniq String.compare !spellings } ))))

(* ============================================================
   5. Executor-context policy operations (target.rs) *)

let invalid_path_message =
  "managed filesystem denial cannot be materialized safely"

let shadowed_message =
  "managed filesystem denial is shadowed by a selected profile grant"

type path_convention = Convention_posix | Convention_windows

type sandbox_entry_path =
  | Entry_path of string
  | Entry_special_root
  | Entry_special_tmpdir
  | Entry_special_project_roots of string option
  | Entry_glob_pattern of string

type access_mode = Access_read | Access_write | Access_deny

type sandbox_entry = { se_path : sandbox_entry_path; se_access : access_mode }

type policy_kind = Kind_restricted | Kind_unrestricted | Kind_external

type sandbox_policy = { sp_kind : policy_kind; sp_entries : sandbox_entry list }

type policy_context = {
  pc_cwd : string;
  pc_workspace_roots : string list;
  pc_temporary_directories : string list option;
  pc_user_home_dir : string option;
  pc_convention : path_convention option;
  pc_path_convention : string -> path_convention option;
  pc_lexical_depth : string -> int option;
}

(* validate_context_paths: every executor path must share the
   cwd convention and have a lexical depth; tmpdir/project-
   roots/home-glob entries need their context metadata. *)
let validate_context_paths policy context =
  match context.pc_convention with
  | None -> Error invalid_path_message
  | Some convention ->
      let valid path =
        context.pc_path_convention path = Some convention
        && context.pc_lexical_depth path <> None
      in
      if
        (not (valid context.pc_cwd))
        || List.exists (fun p -> not (valid p)) context.pc_workspace_roots
      then Error invalid_path_message
      else
        let rec check = function
          | [] -> Ok ()
          | entry :: rest -> (
              match entry.se_path with
              | Entry_path path when not (valid path) ->
                  Error invalid_path_message
              | Entry_special_tmpdir -> (
                  match context.pc_temporary_directories with
                  | None ->
                      Error
                        "executor temporary-directory metadata is \
                         unavailable for managed filesystem denials"
                  | Some dirs ->
                      if List.exists (fun p -> not (valid p)) dirs then
                        Error
                          "executor temporary-directory metadata cannot \
                           be materialized safely"
                      else check rest)
              | Entry_special_project_roots (Some subpath) ->
                  if
                    context.pc_workspace_roots <> []
                    && (String.contains subpath '\000'
                        || subpath = ".."
                        || starts_with_path ~prefix:".." subpath)
                  then Error invalid_path_message
                  else check rest
              | Entry_glob_pattern pattern ->
                  let home_glob =
                    starts_with_path ~prefix:"~" pattern
                    && String.length pattern > 1
                    && (pattern.[1] = '/'
                        || (convention = Convention_windows
                            && pattern.[1] = '\\'))
                  in
                  if
                    home_glob
                    && not
                         (match context.pc_user_home_dir with
                          | Some home -> valid home
                          | None -> false)
                  then Error invalid_path_message
                  else check rest
              | _ -> check rest)
        in
        check policy.sp_entries

(* try_new_with_context gate: no context denials => no matcher;
   otherwise validate then prepare (injected). *)
let try_new_with_context ~has_context_read_denials ~prepare policy context =
  if not (has_context_read_denials policy context) then Ok None
  else
    match validate_context_paths policy context with
    | Error e -> Error e
    | Ok () -> (
        match prepare policy context with
        | Ok prepared -> Ok (Some prepared)
        | Error e -> Error e)

(* get_unreadable_roots_with_context: restricted only, tmpdir
   denial without executor metadata fails, filesystem-root
   denial omitted, duplicates removed in order. *)
let get_unreadable_roots_with_context ~resolved_entries
    ~filesystem_root policy context =
  if policy.sp_kind <> Kind_restricted then Ok []
  else if
    context.pc_temporary_directories = None
    && List.exists
         (fun e ->
           e.se_access = Access_deny && e.se_path = Entry_special_tmpdir)
         policy.sp_entries
  then Error "executor did not report its denied temporary directories"
  else
    let seen = ref [] in
    Ok
      (resolved_entries policy context
       |> List.filter_map (fun (path, access) ->
              if access <> Access_deny then None
              else if
                match filesystem_root with
                | Some root ->
                    starts_with_path ~prefix:root path
                    && starts_with_path ~prefix:path root
                | None -> false
              then None
              else if List.mem path !seen then None
              else begin
                seen := path :: !seen;
                Some path
              end))

(* workspace_write_with_path_uris: defaults built without
   inspecting the execution host filesystem, then project
   roots materialized; failure clears all grants upstream in
   with_materialized_project_roots_for_path_uris. *)
let with_materialized_project_roots ~try_materialize policy roots =
  match try_materialize policy roots with
  | None -> { sp_kind = Kind_restricted; sp_entries = [] }
  | Some materialized ->
      let extra =
        List.filter
          (fun e -> not (List.mem e policy.sp_entries))
          materialized.sp_entries
      in
      { policy with sp_entries = policy.sp_entries @ extra }

(* for_approved_command decision skeleton: restricted only;
   root write grant plus protected-metadata write entries
   unless denied; any failure keeps the original policy. *)
let approved_command_entries ~root ~is_read_denied =
  let root_entry =
    { se_path = Entry_path root; se_access = Access_write }
  in
  let metadata_entries =
    Codex_protocol_types.protected_metadata_names
    |> List.filter_map (fun name ->
           let path = join_path root name in
           if is_read_denied path then None
           else Some { se_path = Entry_path path; se_access = Access_write })
  in
  root_entry :: metadata_entries

(* validate_managed_deny_read maps any violation to SHADOWED. *)
let validate_managed_deny_read ~validate required policy context =
  match validate required policy context with
  | Ok () -> Ok ()
  | Error _ -> Error shadowed_message

(* ============================================================
   6. PathAccessMatcher (path_access.rs) *)

type path_access_entry = {
  pae_root : string;
  pae_access : access_mode;
  pae_depth : int option;
}

type path_access_matcher = {
  pam_kind : policy_kind;
  pam_entries : path_access_entry list;
  pam_has_ambiguous_root : bool;
  pam_convention : path_convention option;
  pam_path_convention : string -> path_convention option;
  pam_lexical_depth : string -> int option;
  pam_cwd_depth : int option;
  pam_full_disk_write : bool;
}

let access_can_read = function
  | Access_read | Access_write -> true
  | Access_deny -> false

let access_can_write = function Access_write -> true | _ -> false

(* AccessMode ordering for max(): Read < Write < Deny in the
   derived Ord upstream (declaration order), so an equally
   specific deny wins (unit-test round 12 fix: the inverted
   rank let a write grant beat an equal-depth deny). *)
let access_rank = function
  | Access_read -> 0
  | Access_write -> 1
  | Access_deny -> 2

let path_access_matcher_new ~kind ~resolved_entries ~is_opaque context
    policy =
  let entries =
    List.map
      (fun (root, access) ->
        { pae_root = root; pae_access = access;
          pae_depth = context.pc_lexical_depth root })
      (resolved_entries policy context)
  in
  { pam_kind = kind; pam_entries = entries;
    pam_has_ambiguous_root =
      List.exists
        (fun e -> e.pae_depth = None && not (is_opaque e.pae_root))
        entries;
    pam_convention = context.pc_convention;
    pam_path_convention = context.pc_path_convention;
    pam_lexical_depth = context.pc_lexical_depth;
    pam_cwd_depth = context.pc_lexical_depth context.pc_cwd;
    pam_full_disk_write = false }

let matching_rule matcher path =
  matcher.pam_entries
  |> List.filter_map (fun entry ->
         match entry.pae_depth with
         | Some depth when starts_with_path ~prefix:entry.pae_root path ->
             Some (depth, entry.pae_access)
         | _ -> None)
  |> List.fold_left
       (fun best candidate ->
         match best with
         | None -> Some candidate
         | Some (d, a) ->
             let cd, ca = candidate in
             if cd > d || (cd = d && access_rank ca > access_rank a)
             then Some candidate
             else best)
       None

let resolve_access matcher path =
  match matcher.pam_kind with
  | Kind_unrestricted | Kind_external -> Access_write
  | Kind_restricted ->
      if
        matcher.pam_convention = None
        || matcher.pam_path_convention path <> matcher.pam_convention
        || matcher.pam_lexical_depth path = None
        || matcher.pam_cwd_depth = None
        || matcher.pam_has_ambiguous_root
      then Access_deny
      else
        match matching_rule matcher path with
        | Some (_, access) -> access
        | None -> Access_deny

let writable_paths matcher =
  matcher.pam_entries
  |> List.filter (fun e -> access_can_write e.pae_access)
  |> List.map (fun e -> e.pae_root)

(* metadata_write_denial: protected metadata under a writable
   root denies writes unless a writable root at or below the
   protected path reopens it. *)
let metadata_write_denial matcher path =
  if matcher.pam_kind <> Kind_restricted then None
  else
    let protected =
      List.concat_map
        (fun root ->
          List.map
            (fun name -> (join_path root name, name))
            Codex_protocol_types.protected_metadata_names)
        (writable_paths matcher)
    in
    match
      List.find_opt
        (fun (root, _) -> starts_with_path ~prefix:root path)
        protected
    with
    | None -> None
    | Some (protected_root, name) ->
        if
          List.exists
            (fun root ->
              starts_with_path ~prefix:root path
              && starts_with_path ~prefix:protected_root root)
            (writable_paths matcher)
        then None
        else Some name

let can_write_path matcher path =
  access_can_write (resolve_access matcher path)
  && (matcher.pam_full_disk_write
      || metadata_write_denial matcher path = None)

(* allows_reopening (Linux): a physical deny found through a
   link or glob can only be reopened by a more specific rule
   at the target; an alias grant alone never suffices. *)
let allows_reopening matcher ~target ~denied ~requested
    ~can_write_local_path =
  if not (starts_with_path ~prefix:denied target) then false
  else
    match matching_rule matcher target with
    | Some (depth, _) when depth > path_depth denied -> (
        match requested with
        | Access_read -> access_can_read (resolve_access matcher target)
        | Access_write ->
            metadata_write_denial matcher target = None
            && can_write_local_path target
        | Access_deny -> false)
    | _ -> false

(* ============================================================
   7. Validator / alias / glob scan types *)

type deny_read_violation = { drv_path : string; drv_reason : string }

type deny_read_validator = { drv_required : sandbox_policy }

let deny_read_validator_new required = { drv_required = required }

type local_file_system_policy_matcher = {
  lfpm_entries : path_access_entry list;
  lfpm_aliases : (string * string) list;
}

(* prepare_local_matching: resolve local aliases once, then
   match lexically against the prepared entries. *)
let prepare_local_matching ~resolve_alias entries aliases =
  { lfpm_entries =
      List.map
        (fun e -> { e with pae_root = resolve_alias e.pae_root })
        entries;
    lfpm_aliases = aliases }

type windows_deny_read_glob_scan = {
  wdrgs_pattern : string;
  wdrgs_matched : string list;
}
