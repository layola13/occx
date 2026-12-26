(* Protocol round 14, part 2: permissions Windows convention /
   glob + enforcement projection + target/validator semantics
   (T2 protocol, 2026-12-23; transcription only, hard rule).

   Upstream: codex-rs/protocol/src/permissions.rs (3194 lines)
   and permissions/{windows_glob,enforcement,target,
   deny_read_validator,local_aliases,path_access,
   protected_targets}.rs, plus utils/absolute-path
   system_aliases.rs and utils/path-uri PathConvention.
   Rounds 2-5 transcribed the POSIX path-policy engine in
   Codex_protocol_auxiliary_types (resolved entries, deepest-root +
   deny>write>read precedence, deny-read globs, metadata
   write denial, intersection) and registered as long tail:
   "permissions Windows convention/glob + enforcement
   projection (bwrap/seatbelt plans) + symlink
   canonicalization depth". This module closes that tail:
   the Windows path convention (drive/UNC/device roots,
   backslash segments, ASCII case-insensitive identity),
   windows_deny_read_glob_scan verbatim, Windows glob
   matching over both separators, the
   FileSystemPolicyProjection / RootResolution /
   ResolvedFileSystemPermissions enforcement surface
   (resolve_for_enforcement with the PreSandboxExecutable
   optional-read flip, resolve_for_linux_mounts with
   unassigned reads), target.rs executor-context operations
   (for_approved_command, unreadable roots/globs with
   context, validate_context_paths wording verbatim),
   deny_read_validator.rs (violation priority: first readable
   path beats missing required deny), local_aliases.rs
   metadata case-alias normalization as a pure function with
   the filesystem case-sensitivity probe injected, and
   symlink canonicalization depth
   (normalize_effective_absolute_path ancestor walk,
   normalize_system_aliases top-level-only rule,
   canonicalize_preserving_symlinks).

   Reuse (iron rule): the POSIX engine, glob matcher, entry
   types and policy context are Codex_protocol_auxiliary_types /
   Codex_models unchanged; ococ's sandbox code is opencode
   approval semantics with no codex permission-profile
   surface, so nothing is copied from it and there is no dune
   dependency on the ococ library. Paths stay strings (the
   round-2 representation); Windows paths are data, never
   touched on this Linux host. *)

module Models = Codex_models
module Extra = Codex_protocol_auxiliary_types

let ( >>= ) r f = match r with Ok v -> f v | Error e -> Error e

(* ============ PathConvention (utils/path-uri) ================ *)

type path_convention = Posix | Windows

let is_ascii_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')

(* Infer the convention from a raw path spelling: a drive
   letter prefix (C:\ or C:/), a UNC prefix (\\server\share),
   or a device prefix (\\?\, \\.\) is Windows; a leading /
   is Posix; anything else (relative, ~, opaque) has no
   convention, mirroring PathUri::infer_path_convention
   returning None for opaque/relative URIs. *)
let infer_path_convention path =
  let len = String.length path in
  if len >= 2 && path.[0] = '\\' && path.[1] = '\\' then Some Windows
  else if
    len >= 3 && is_ascii_alpha path.[0] && path.[1] = ':'
    && (path.[2] = '\\' || path.[2] = '/')
  then Some Windows
  else if len >= 1 && path.[0] = '/' then Some Posix
  else None

(* PathConvention::path_segments: split on the convention's
   separators (Windows accepts both \ and /), keeping empty
   segments for the caller to filter, as upstream does. *)
let path_segments convention path =
  match convention with
  | Posix -> String.split_on_char '/' path
  | Windows ->
      let buf = Buffer.create (String.length path) in
      String.iter
        (fun c -> Buffer.add_char buf (if c = '\\' then '/' else c))
        path;
      String.split_on_char '/' (Buffer.contents buf)

let windows_normalize_separators path =
  String.map (fun c -> if c = '\\' then '/' else c) path

(* Windows identity is ASCII case-insensitive per component
   (the executor's filesystem semantics; non-ASCII case
   folding is the host's, not modelled). *)
let windows_ascii_lower s =
  String.map
    (fun c -> if c >= 'A' && c <= 'Z' then Char.chr (Char.code c + 32) else c)
    s

let windows_path_equal a b =
  windows_ascii_lower (windows_normalize_separators a)
  = windows_ascii_lower (windows_normalize_separators b)

(* Lexical normalization under the Windows convention:
   separators unified to \, drive letter uppercased, .
   dropped, .. pops (never above the drive/UNC root),
   duplicate separators collapsed except the UNC leading
   pair. *)
let windows_normalize_path path =
  let len = String.length path in
  let prefix, rest =
    if len >= 2 && path.[0] = '\\' && path.[1] = '\\' then
      (* UNC or device: keep \\ plus server\share as root *)
      let segs =
        path_segments Windows (String.sub path 2 (len - 2))
        |> List.filter (fun s -> s <> "")
      in
      (match segs with
       | server :: share :: rest_segs ->
           ("\\\\" ^ server ^ "\\" ^ share, rest_segs)
       | [ server ] -> ("\\\\" ^ server, [])
       | [] -> ("\\\\", []))
    else if len >= 2 && is_ascii_alpha path.[0] && path.[1] = ':' then
      let drive =
        String.make 1
          (if path.[0] >= 'a' then Char.chr (Char.code path.[0] - 32)
           else path.[0])
        ^ ":"
      in
      (drive, path_segments Windows (String.sub path 2 (len - 2)))
    else ("", path_segments Windows path)
  in
  let parts =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> (match acc with _ :: rest -> rest | [] -> acc)
        | p -> p :: acc)
      [] rest
    |> List.rev
  in
  match (prefix, parts) with
  | "", [] -> "."
  | "", _ -> String.concat "\\" parts
  | p, [] -> p ^ "\\"
  | p, _ -> p ^ "\\" ^ String.concat "\\" parts

let windows_path_starts_with path root =
  let path = windows_ascii_lower (windows_normalize_path path) in
  let root = windows_ascii_lower (windows_normalize_path root) in
  let root_trimmed =
    if String.length root > 1 && root.[String.length root - 1] = '\\' then
      String.sub root 0 (String.length root - 1)
    else root
  in
  path = root || path = root_trimmed
  || (String.length path > String.length root_trimmed
      && String.sub path 0 (String.length root_trimmed + 1)
         = root_trimmed ^ "\\")

let windows_path_depth path =
  path_segments Windows (windows_normalize_path path)
  |> List.filter (fun s -> s <> "" && not (String.contains s ':'))
  |> List.length

(* The filesystem root of a Windows path: drive root (C:\),
   UNC share root (\\server\share\), or None for relative. *)
let windows_file_system_root path =
  let len = String.length path in
  if len >= 2 && path.[0] = '\\' && path.[1] = '\\' then
    match
      path_segments Windows (String.sub path 2 (len - 2))
      |> List.filter (fun s -> s <> "")
    with
    | server :: share :: _ -> Some ("\\\\" ^ server ^ "\\" ^ share ^ "\\")
    | _ -> None
  else if len >= 2 && is_ascii_alpha path.[0] && path.[1] = ':' then
    Some (String.sub (windows_normalize_path path) 0 3)
  else None

(* ============ windows_glob.rs ================================
   Literal scan root and maximum traversal depth for a Windows
   deny glob, transcribed verbatim: the first glob
   metacharacter (star, question, bracket) bounds the literal prefix; the root
   is the prefix up to its last separator (keeping the
   separator for a drive root C:\ or a leading separator);
   with no separator the root is "." and the whole pattern is
   the suffix. A ** component makes the depth the configured
   bound (possibly unbounded); otherwise the depth is the
   component count clamped by the configured bound. *)

type windows_deny_read_glob_scan = {
  wgs_root : string;
  wgs_pattern_suffix : string;
  wgs_max_depth : int option;
}

let windows_deny_read_glob_scan pattern configured_max_depth =
  let len = String.length pattern in
  let first_glob =
    let rec go i =
      if i >= len then len
      else if pattern.[i] = '*' || pattern.[i] = '?' || pattern.[i] = '['
      then i
      else go (i + 1)
    in
    go 0
  in
  let literal_prefix = String.sub pattern 0 first_glob in
  let last_sep =
    let rec go i =
      if i < 0 then None
      else if literal_prefix.[i] = '/' || literal_prefix.[i] = '\\' then
        Some i
      else go (i - 1)
    in
    go (String.length literal_prefix - 1)
  in
  let root, pattern_suffix =
    match last_sep with
    | Some index ->
        let drive_root =
          index > 0 && literal_prefix.[index - 1] = ':'
        in
        let end_pos = if index = 0 || drive_root then index + 1 else index in
        ( String.sub literal_prefix 0 end_pos,
          String.sub pattern (index + 1) (len - index - 1) )
    | None -> (".", pattern)
  in
  let components =
    path_segments Windows pattern_suffix
    |> List.filter (fun c -> c <> "")
  in
  let max_depth =
    if List.mem "**" components then configured_max_depth
    else
      Some
        (match configured_max_depth with
         | None -> List.length components
         | Some depth -> min depth (List.length components))
  in
  {
    wgs_root = root;
    wgs_pattern_suffix = pattern_suffix;
    wgs_max_depth = max_depth;
  }

(* Windows glob matching: both separators are segment
   boundaries, matching is ASCII case-insensitive, * stays
   within a segment, ** crosses segments, ? is one
   non-separator character, [...] is a character class with
   ranges and !/^ negation. Reuses the round-2 POSIX matcher
   by normalizing separators and case on both sides. *)
let windows_glob_match pattern path =
  Extra.glob_match
    (windows_ascii_lower (windows_normalize_separators pattern))
    (windows_ascii_lower (windows_normalize_separators path))

let windows_glob_is_valid pattern = Extra.glob_is_valid pattern

(* ============ symlink canonicalization depth =================
   normalize_effective_absolute_path (permissions.rs): walk
   ancestors from the full path upward; the first ancestor
   that exists (symlink_metadata succeeds) and canonicalizes
   is replaced by its canonical form, the missing suffix
   reattached verbatim. canonicalize_preserving_symlinks is
   the dunce::canonicalize shape: resolve the ancestor chain
   component by component, following symlinks, without the
   Windows \\?\ prefix dunce strips. On this Linux host the
   resolver is Unix.readlink iteration with a 40-hop bound
   (the kernel's ELOOP limit). *)

let max_symlink_hops = 40

let rec resolve_symlink_chain path hops =
  if hops > max_symlink_hops then Error "Too many levels of symbolic links"
  else
    match Unix.readlink path with
    | target ->
        let resolved =
          if String.length target > 0 && target.[0] = '/' then target
          else Extra.path_join (Filename.dirname path) target
        in
        resolve_symlink_chain (Extra.normalize_path resolved) (hops + 1)
    | exception Unix.Unix_error (Unix.EINVAL, _, _) -> Ok path
    | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok path
    | exception Unix.Unix_error (err, _, _) ->
        Error (Unix.error_message err)

(* Canonicalize an existing path following every symlink
   component, the way realpath/dunce do. *)
let canonicalize_following_symlinks path =
  let absolute = Extra.normalize_path path in
  let parts =
    String.split_on_char '/' absolute |> List.filter (fun p -> p <> "")
  in
  let rec go prefix = function
    | [] -> Ok (if prefix = "" then "/" else prefix)
    | part :: rest -> (
        let candidate = prefix ^ "/" ^ part in
        match resolve_symlink_chain candidate 0 with
        | Error e -> Error e
        | Ok resolved -> go resolved rest)
  in
  go "" parts

(* canonicalize_preserving_symlinks (utils/absolute-path):
   keep the logical spelling when a nested symlink (an
   ancestor below a top-level alias) would rewrite it;
   canonicalization failure yields the logical path. The
   round-14 body resolved every symlink, so symlinked
   writable roots collapsed to their targets (permissions
   deepening round 3 pins). *)
let should_preserve_logical_path logical =
  let rec ancestors p =
    p
    :: (match Extra.path_parent p with
        | Some parent -> ancestors parent
        | None -> [])
  in
  List.exists
    (fun ancestor ->
      match Unix.lstat ancestor with
      | stats ->
          stats.Unix.st_kind = Unix.S_LNK
          && (match Extra.path_parent ancestor with
              | Some parent -> Extra.path_parent parent <> None
              | None -> false)
      | exception Unix.Unix_error _ -> false)
    (ancestors logical)

let canonicalize_preserving_symlinks path =
  let logical = Extra.normalize_path path in
  match canonicalize_following_symlinks logical with
  | Ok canonical when should_preserve_logical_path logical
                      && canonical <> logical ->
      Ok logical
  | Ok canonical -> Ok canonical
  | Error _ -> Ok logical

let path_exists_lexically path =
  match Unix.lstat path with
  | _ -> true
  | exception Unix.Unix_error _ -> false

let normalize_effective_absolute_path path =
  let raw = Extra.normalize_path path in
  let rec ancestors p =
    p :: (match Extra.path_parent p with Some parent -> ancestors parent | None -> [])
  in
  let rec go = function
    | [] -> raw
    | ancestor :: rest ->
        if not (path_exists_lexically ancestor) then go rest
        else
          (match canonicalize_preserving_symlinks ancestor with
           | Error _ -> go rest
           | Ok normalized_ancestor ->
               let suffix =
                 if ancestor = "/" then
                   String.sub raw 1 (String.length raw - 1)
                 else if raw = ancestor then ""
                 else
                   String.sub raw (String.length ancestor + 1)
                     (String.length raw - String.length ancestor - 1)
               in
               if suffix = "" then normalized_ancestor
               else Extra.path_join normalized_ancestor suffix)
  in
  go (ancestors raw)

(* normalize_system_aliases (utils/absolute-path): only a
   top-level alias (/tmp -> /private/tmp on macOS) is
   resolved; mutable components below the root keep their
   logical spelling even if they are symlinks or missing.
   A missing top-level component is not an error. *)
let normalize_system_aliases path =
  let raw = Extra.normalize_path path in
  let parts =
    String.split_on_char '/' raw |> List.filter (fun p -> p <> "")
  in
  match parts with
  | [] -> Ok raw
  | top :: rest ->
      let top_level = "/" ^ top in
      (match Unix.lstat top_level with
       | stats ->
           if stats.Unix.st_kind <> Unix.S_LNK then Ok raw
           else
             canonicalize_following_symlinks top_level
             |> Result.map (fun canonical ->
                    List.fold_left Extra.path_join canonical rest)
       | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok raw
       | exception Unix.Unix_error (err, _, _) ->
           Error (Unix.error_message err))

(* dedup_absolute_paths / sorted_absolute_paths /
   sorted_writable_roots (permissions.rs): dedup keeps first
   occurrence order, optionally on effective paths; sorting
   is component-wise path order (string order on normalized
   absolute paths agrees except for separator-vs-character
   cases, so compare segment lists). *)
let path_component_compare a b =
  let segs p =
    String.split_on_char '/' (Extra.normalize_path p)
    |> List.filter (fun s -> s <> "")
  in
  compare (segs a) (segs b)

let dedup_absolute_paths ~normalize_effective paths =
  let seen = Hashtbl.create 16 in
  List.filter_map
    (fun path ->
      let dedup_path =
        if normalize_effective then normalize_effective_absolute_path path
        else path
      in
      if Hashtbl.mem seen dedup_path then None
      else begin
        Hashtbl.add seen dedup_path ();
        Some dedup_path
      end)
    paths

let sorted_absolute_paths paths =
  List.sort path_component_compare paths

(* WritableRoot (protocol.rs): protected_entries is the
   BTreeSet of entries protected from replacement in their
   physical and root-local spellings (fix round 14: the
   field was missing, so protect_metadata_symlink_targets
   had nowhere to record Entry protections). Kept sorted
   and deduplicated, BTreeSet order. *)
type writable_root = {
  wr_root : string;
  wr_read_only_subpaths : string list;
  wr_protected_entries : string list;
  wr_protected_metadata_names : string list;
}

let sorted_writable_roots roots =
  roots
  |> List.map (fun root ->
         {
           root with
           wr_read_only_subpaths =
             sorted_absolute_paths root.wr_read_only_subpaths;
           wr_protected_entries =
             List.sort_uniq String.compare root.wr_protected_entries;
           wr_protected_metadata_names =
             List.sort_uniq String.compare root.wr_protected_metadata_names;
         })
  |> List.sort (fun a b -> path_component_compare a.wr_root b.wr_root)

(* ============ enforcement.rs =================================
   FileSystemPolicyProjection: how a sandbox binds filesystem
   roots after access and precedence are resolved. *)

type file_system_policy_projection =
  | Projection_native
  | Projection_preserve_mutable_roots
  | Projection_linux_mounts
  | Projection_pre_sandbox_executable

let projection_resolve_writable_path projection path =
  match projection with
  | Projection_native | Projection_linux_mounts
  | Projection_pre_sandbox_executable ->
      normalize_effective_absolute_path path
  | Projection_preserve_mutable_roots -> (
      match normalize_system_aliases path with
      | Ok normalized -> normalized
      | Error _ -> path)

type root_resolution =
  | Resolution_compatibility of file_system_policy_projection
  | Resolution_policy of {
      rp_projection : file_system_policy_projection;
      rp_scratch : string list;
    }
  | Resolution_prepare_linux_mounts of {
      rpl_implicit_tmpdir_root : string option;
    }

let root_resolution_projection = function
  | Resolution_compatibility p -> p
  | Resolution_policy { rp_projection; _ } -> rp_projection
  | Resolution_prepare_linux_mounts _ -> Projection_linux_mounts

let root_resolution_scratch = function
  | Resolution_policy { rp_scratch; _ } -> rp_scratch
  | Resolution_compatibility _ | Resolution_prepare_linux_mounts _ -> []

type resolved_file_system_permissions = {
  rfp_has_full_disk_read_access : bool;
  rfp_has_full_disk_write_access : bool;
  rfp_include_platform_defaults : bool;
  rfp_readable_roots : string list;
  rfp_writable_roots : writable_root list;
  rfp_unreadable_roots : string list;
  rfp_unreadable_globs : string list;
  rfp_glob_scan_max_depth : int option;
}

(* Host facts for default_read_only_subpaths_for_writable_
   root (permissions.rs), copy-style from the filesystem-
   facts host form (later module, cannot be called here):
   .git dir/file (pointer gitdir first), .agents dir,
   .codex dir or missing-protected, .aws dir. *)
let host_is_dir path =
  match Unix.stat path with
  | stats -> stats.Unix.st_kind = Unix.S_DIR
  | exception Unix.Unix_error _ -> false

let host_is_file path =
  match Unix.stat path with
  | stats -> stats.Unix.st_kind = Unix.S_REG
  | exception Unix.Unix_error _ -> false

let host_resolve_gitdir_from_file dot_git =
  let contents =
    match open_in_bin dot_git with
    | ic ->
        let buf = Buffer.create 256 in
        (try
           while true do
             Buffer.add_channel buf ic 4096
           done
         with End_of_file -> ());
        close_in ic;
        Some (Buffer.contents buf)
    | exception Sys_error _ -> None
  in
  match contents with
  | None -> None
  | Some contents -> (
      let trimmed = String.trim contents in
      match String.index_opt trimmed ':' with
      | Some i when String.trim (String.sub trimmed 0 i) = "gitdir" ->
          let raw =
            String.trim
              (String.sub trimmed (i + 1)
                 (String.length trimmed - i - 1))
          in
          if raw = "" then None
          else
            let joined =
              (* Path::join: absolute replaces the base; a
                 leading ~ is a literal segment here (home
                 expansion in from_absolute_path only fires
                 on a path starting with ~, which the joined
                 path never does). *)
              if String.length raw > 0 && raw.[0] = '/' then raw
              else
                match Extra.path_parent dot_git with
                | Some base -> Extra.path_join base raw
                | None -> raw
            in
            let target = Extra.normalize_path joined in
            if
              String.length target > 0 && target.[0] = '/'
              && Sys.file_exists target
            then Some target
            else None
      | _ -> None)

let default_read_only_subpaths_host writable_root
    protect_missing_dot_codex =
  let subpaths = ref [] in
  let push p = subpaths := p :: !subpaths in
  let top_git = Extra.path_join writable_root ".git" in
  let git_is_file = host_is_file top_git in
  if host_is_dir top_git || git_is_file then begin
    if git_is_file then
      (match host_resolve_gitdir_from_file top_git with
       | Some gitdir -> push gitdir
       | None -> ());
    push top_git
  end;
  let top_agents = Extra.path_join writable_root ".agents" in
  if host_is_dir top_agents then push top_agents;
  let top_codex = Extra.path_join writable_root ".codex" in
  if protect_missing_dot_codex || host_is_dir top_codex then
    push top_codex;
  let top_aws = Extra.path_join writable_root ".aws" in
  if host_is_dir top_aws then push top_aws;
  dedup_absolute_paths ~normalize_effective:false
    (List.rev !subpaths)

(* resolve_roots (enforcement.rs) over the round-2 engine:
   full-disk read+write short-circuits with empty root lists;
   readable roots are withheld under full-disk read, writable
   roots under full-disk write; scratch grants (Seatbelt)
   join the writable set; unreadable roots are always
   reported (explicit denials survive a matcher failure);
   unassigned reads are readable roots outside every writable
   mount, returned for the Linux-mounts caller. Fix round
   15: read_only_subpaths are the existence-based
   default_read_only_subpaths (explicit resolved entries
   filtered, narrower explicit non-write carveouts added,
   dedup keep-first) and protected_metadata_names are
   matcher-based (name protected iff every spelling of
   root/name is not writable); the round-2 shape conflated
   both as all four metadata children. *)
let resolve_roots ctx (policy : Models.file_system_sandbox_policy) resolution =
  let projection = root_resolution_projection resolution in
  let scratch = root_resolution_scratch resolution in
  let has_full_read = Extra.has_full_disk_read_access ctx policy in
  let has_full_write = Extra.has_full_disk_write_access ctx policy in
  let base =
    {
      rfp_has_full_disk_read_access = has_full_read;
      rfp_has_full_disk_write_access = has_full_write;
      rfp_include_platform_defaults =
        Extra.include_platform_defaults ctx policy;
      rfp_readable_roots = [];
      rfp_writable_roots = [];
      rfp_unreadable_roots = [];
      rfp_unreadable_globs = Extra.get_unreadable_globs ctx policy;
      rfp_glob_scan_max_depth = policy.glob_scan_max_depth;
    }
  in
  if has_full_read && has_full_write then Ok (base, [])
  else
    let entries = Extra.resolved_entries ctx policy in
    if entries = [] && scratch = [] then
      Ok
        ( {
            base with
            rfp_unreadable_roots = Extra.get_unreadable_roots ctx policy;
          },
          [] )
    else
      let readable_roots =
        if has_full_read then []
        else
          (* readable_roots: policy order, dedup on effective
             paths (which preserve nested symlink spellings). *)
          dedup_absolute_paths ~normalize_effective:true
            (entries
             |> List.filter (fun (_, access) ->
                    Models.access_can_read access)
             |> List.filter (fun (path, _) ->
                    Models.access_can_read
                      (Extra.resolve_access ctx policy path))
             |> List.map fst)
      in
      let writable_roots, unassigned_reads =
        if has_full_write then ([], [])
        else
          let effective_cwd =
            projection_resolve_writable_path projection ctx.Extra.ctx_cwd
          in
          (* Prepared entries: matches_write_access filters a
             grant shadowed at its own specificity (write+deny
             at one root materializes no writable root), and
             resolved gitdirs join as read carveouts so a
             gitdir target outside its alias root is protected
             under the root that actually contains it
             (permissions deepening round 3 pins). Roots keep
             policy order. *)
          let prepared =
            entries
            |> List.filter (fun (path, access) ->
                   Models.access_can_write access
                   = Extra.can_write_path ctx policy path)
            |> List.map (fun (path, access) ->
                   (path, projection_resolve_writable_path projection path,
                    access))
          in
          let gitdir_entries =
            if
              projection = Projection_native
              || projection = Projection_linux_mounts
            then
              prepared
              |> List.filter_map (fun (_, effective, access) ->
                     if not (Models.access_can_write access) then None
                     else
                       let dot_git = Extra.path_join effective ".git" in
                       if host_is_file dot_git then
                         match host_resolve_gitdir_from_file dot_git with
                         | Some gitdir
                           when not
                                  (List.exists
                                     (fun (entry_path, _) ->
                                       entry_path = gitdir)
                                     entries) ->
                             let effective_gitdir =
                               match canonicalize_following_symlinks gitdir with
                               | Ok canonical -> canonical
                               | Error _ ->
                                   normalize_effective_absolute_path gitdir
                             in
                             Some
                               (gitdir, effective_gitdir, Models.Access_read)
                         | _ -> None
                       else None)
            else []
          in
          let prepared = prepared @ gitdir_entries in
          (* inherits_root_metadata (permissions.rs): under
             Linux mounts a writable filesystem root absorbs
             direct-child protected-metadata write entries;
             they inherit the root instead of reopening as
             separate mounts. *)
          let inherits_root_metadata =
            projection = Projection_linux_mounts
            && List.exists
                 (fun (raw, _, access) ->
                   Models.access_can_write access
                   && Extra.path_parent raw = None)
                 prepared
          in
          let writable_projected =
            dedup_absolute_paths ~normalize_effective:false
              (prepared
               |> List.filter (fun (raw, _, access) ->
                      Models.access_can_write access
                      && not
                           (inherits_root_metadata
                           && Extra.path_parent raw = Some "/"
                           && List.mem (Extra.path_basename raw)
                                Extra.protected_metadata_path_names_full))
               |> List.map (fun (_, effective, _) -> effective))
          in
          let roots =
            writable_projected
            |> List.map (fun projected ->
                   let raw_roots =
                     prepared
                     |> List.filter (fun (_, effective, access) ->
                            Models.access_can_write access
                            && effective = projected)
                     |> List.map (fun (raw, _, _) -> raw)
                   in
                   let names, subpaths =
                     if projection = Projection_pre_sandbox_executable
                     then ([], [])
                     else
                       let names =
                         List.filter
                           (fun name ->
                             not
                               (Extra.can_write_path ctx policy
                                  (Extra.path_join projected name))
                             && List.for_all
                                  (fun raw ->
                                    not
                                      (Extra.can_write_path ctx policy
                                         (Extra.path_join raw name)))
                                  raw_roots)
                           Extra.protected_metadata_path_names_full
                       in
                       let defaults =
                         default_read_only_subpaths_host projected
                           (effective_cwd = projected)
                         |> List.filter (fun path ->
                                not
                                  (List.exists
                                     (fun (entry_path, _) ->
                                       entry_path = path)
                                     entries))
                       in
                       let carveouts =
                         List.filter_map
                           (fun (entry_path, effective_path, access) ->
                             if Models.access_can_write access then None
                             else if
                               entry_path <> projected
                               && Extra.path_starts_with entry_path projected
                             then Some entry_path
                             else if
                               effective_path <> projected
                               && Extra.path_starts_with effective_path
                                    projected
                             then Some effective_path
                             else None)
                           prepared
                       in
                       ( names,
                         dedup_absolute_paths
                           ~normalize_effective:false
                           (defaults @ carveouts) )
                   in
                   {
                     wr_root = projected;
                     wr_read_only_subpaths = subpaths;
                     wr_protected_entries = [];
                     wr_protected_metadata_names = names;
                   })
          in
          let roots =
            List.fold_left
              (fun acc scratch_root ->
                if List.exists (fun r -> r.wr_root = scratch_root) acc then
                  acc
                else
                  acc
                  @ [
                      {
                        wr_root = scratch_root;
                        wr_read_only_subpaths = [];
                        wr_protected_entries = [];
                        wr_protected_metadata_names = [];
                      };
                    ])
              roots scratch
          in
          let unassigned =
            List.filter
              (fun read_root ->
                not
                  (List.exists
                     (fun r -> Extra.path_starts_with read_root r.wr_root)
                     roots))
              readable_roots
          in
          (roots, unassigned)
      in
      Ok
        ( {
            base with
            rfp_readable_roots = readable_roots;
            rfp_writable_roots = writable_roots;
            rfp_unreadable_roots = Extra.get_unreadable_roots ctx policy;
          },
          unassigned_reads )

(* resolve_for_enforcement: the PreSandboxExecutable flip --
   optional-read entries (legacy workspace policies encode
   discovered gitdirs as skip-missing reads) count as
   writable only for host helper selection, never for launch;
   every other projection resolves the policy as configured. *)
let resolve_for_enforcement ctx (policy : Models.file_system_sandbox_policy)
    projection =
  let optional_read (entry : Models.file_system_sandbox_entry) =
    entry.entry_access = Models.Access_read
    && Models.fs_entry_skips_missing entry
  in
  let policy =
    if
      projection = Projection_pre_sandbox_executable
      && List.exists optional_read policy.fs_entries
    then
      {
        policy with
        Models.fs_entries =
          List.map
            (fun entry ->
              if optional_read entry then
                { entry with Models.entry_access = Models.Access_write }
              else entry)
            policy.fs_entries;
      }
    else policy
  in
  resolve_roots ctx policy
    (Resolution_policy { rp_projection = projection; rp_scratch = [] })
  |> Result.map fst

let resolve_for_linux_mounts ctx policy implicit_tmpdir_root =
  resolve_roots ctx policy
    (Resolution_prepare_linux_mounts
       { rpl_implicit_tmpdir_root = implicit_tmpdir_root })

(* ============ target.rs ======================================
   Executor-context operations that never consult controller
   paths or environment. Wording verbatim. *)

let invalid_path_message =
  "managed filesystem denial cannot be materialized safely"

let shadowed_message =
  "managed filesystem denial is shadowed by a selected profile grant"

let has_context_read_denials ctx (policy : Models.file_system_sandbox_policy) =
  policy.fs_kind = Models.Fs_kind_restricted
  && List.exists
       (fun (entry : Models.file_system_sandbox_entry) ->
         entry.entry_access = Models.Access_deny
         && not
              (entry.entry_path
               = Models.Fs_special Models.Special_slash_tmp
              && infer_path_convention ctx.Extra.ctx_cwd <> Some Posix))
       policy.fs_entries

let entry_concrete_path (entry : Models.file_system_sandbox_entry) =
  match entry.entry_path with
  | Models.Fs_path path -> Some (Extra.entry_path_native_string path)
  | _ -> None

(* validate_context_paths: every concrete path must share the
   cwd convention and have a lexical depth; tmpdir denials
   need executor temporary-directory metadata; home-relative
   deny globs need a valid executor home. *)
let validate_context_paths ctx (policy : Models.file_system_sandbox_policy) =
  match infer_path_convention ctx.Extra.ctx_cwd with
  | None -> Error invalid_path_message
  | Some convention ->
      let valid path = infer_path_convention path = Some convention in
      if
        (not (valid ctx.ctx_cwd))
        || List.exists (fun root -> not (valid root)) ctx.ctx_workspace_roots
      then Error invalid_path_message
      else
        let rec check = function
          | [] -> Ok ()
          | (entry : Models.file_system_sandbox_entry) :: rest -> (
              match entry.entry_path with
              | Models.Fs_path path ->
                  if valid path then check rest
                  else Error invalid_path_message
              | Models.Fs_special Models.Special_tmpdir -> (
                  match ctx.ctx_temporary_directories with
                  | None ->
                      Error
                        "executor temporary-directory metadata is \
                         unavailable for managed filesystem denials"
                  | Some directories ->
                      if List.exists (fun d -> not (valid d)) directories
                      then
                        Error
                          "executor temporary-directory metadata cannot \
                           be materialized safely"
                      else check rest)
              | Models.Fs_glob_pattern pattern ->
                  let home_relative =
                    (String.length pattern >= 2
                     && String.sub pattern 0 2 = "~/")
                    || (convention = Windows && String.length pattern >= 2
                        && String.sub pattern 0 2 = "~\\")
                  in
                  if
                    home_relative
                    && not
                         (match ctx.ctx_user_home_dir with
                          | Some home -> valid home
                          | None -> false)
                  then Error invalid_path_message
                  else check rest
              | Models.Fs_special _ -> check rest)
        in
        check policy.fs_entries

(* ReadDenyMatcher::try_new_with_context (target.rs): no
   context denials => no matcher; otherwise validate the
   executor paths, then prepare strict (ReturnError).
   Fix round 14 composition: the gate, validation and
   prepare existed in three modules with no caller wiring
   them together (#225). *)
let try_new_read_deny_matcher_with_context ctx
    (policy : Models.file_system_sandbox_policy) =
  if not (has_context_read_denials ctx policy) then Ok None
  else
    match validate_context_paths ctx policy with
    | Error e -> Error e
    | Ok () -> (
        match
          Extra.prepare_read_deny_matcher_with_behavior
            Extra.Invalid_glob_return_error ctx policy
        with
        | Ok matcher -> Ok (Some matcher)
        | Error e -> Error e)

(* get_unreadable_roots_with_context: restricted only; a
   denied :tmpdir without executor metadata is an error, not
   an omission; the filesystem-root denial is omitted so it
   does not obscure narrower readable paths; first-occurrence
   dedup, policy order. *)
let get_unreadable_roots_with_context ctx
    (policy : Models.file_system_sandbox_policy) =
  if policy.fs_kind <> Models.Fs_kind_restricted then Ok []
  else if
    ctx.Extra.ctx_temporary_directories = None
    && List.exists
         (fun (entry : Models.file_system_sandbox_entry) ->
           entry.entry_access = Models.Access_deny
           && entry.entry_path = Models.Fs_special Models.Special_tmpdir)
         policy.fs_entries
  then Error "executor did not report its denied temporary directories"
  else
    let filesystem_root =
      match infer_path_convention ctx.ctx_cwd with
      | Some Windows -> windows_file_system_root ctx.ctx_cwd
      | _ -> Some "/"
    in
    let seen = Hashtbl.create 16 in
    Ok
      (Extra.resolved_entries ctx policy
       |> List.filter (fun (path, access) ->
              access = Models.Access_deny
              && not
                   (match filesystem_root with
                    | Some root ->
                        Extra.path_starts_with path root
                        && Extra.path_starts_with root path
                    | None -> false)
              && not (Hashtbl.mem seen path)
              && (Hashtbl.add seen path (); true))
       |> List.map fst)

let get_unreadable_globs_with_context ctx policy =
  Extra.deny_read_glob_patterns ctx policy

(* has_workspace_root_rules over the raw entry list
   (permissions.rs), local copy: policy-queries is later in
   dune order than this module. *)
let has_workspace_root_rules entries =
  List.exists
    (fun (entry : Models.file_system_sandbox_entry) ->
      match entry.entry_path with
      | Models.Fs_special (Models.Special_project_roots _) -> true
      | Models.Fs_glob_pattern pattern ->
          let prefix = Extra.project_roots_glob_pattern_prefix in
          String.length pattern >= String.length prefix
          && String.sub pattern 0 (String.length prefix) = prefix
      | Models.Fs_path _ | Models.Fs_special _ -> false)
    entries

(* for_approved_command: root + root-metadata write for an
   approved command unless explicitly denied; any retained
   denial that cannot be resolved or denies the root keeps
   the original policy. Non-restricted policies pass through.
   Round 48 negative probe: the empty-workspace-roots guard
   and the try-materialize failure arm (target.rs) were
   missing here; the executor-target transcription had
   both, so an unresolvable project-roots denial widened
   to root write in this form. *)
let for_approved_command ctx (policy : Models.file_system_sandbox_policy) =
  if policy.fs_kind <> Models.Fs_kind_restricted then policy
  else
    let approved =
      Models.fs_policy_restricted
        [ Models.fs_entry (Models.Fs_special Models.Special_root)
            Models.Access_write ]
      |> fun p -> Extra.preserve_deny_read_restrictions_from p policy
    in
    if
      ctx.Extra.ctx_workspace_roots = []
      && has_workspace_root_rules approved.fs_entries
    then policy
    else
      match
        Codex_permissions_materialization.try_materialize_project_roots ctx
          approved
      with
      | None -> policy
      | Some approved ->
    let root =
      match infer_path_convention ctx.Extra.ctx_cwd with
      | Some Windows -> windows_file_system_root ctx.ctx_cwd
      | _ -> Some "/"
    in
    match root with
    | None -> policy
    | Some root ->
        let read_denied path =
          match Extra.prepare_read_deny_matcher ctx approved with
          | Ok matcher -> Extra.read_deny_matcher_matches matcher path
          | Error _ -> true
        in
        if
          (not (Models.access_can_write (Extra.resolve_access ctx approved root)))
          || read_denied root
        then policy
        else
          let metadata_entries =
            Extra.protected_metadata_path_names_full
            |> List.filter_map (fun name ->
                   let path =
                     if root = "/" then "/" ^ name
                     else Extra.path_join root name
                   in
                   if read_denied path then None
                   else
                     Some
                       (Models.fs_entry (Models.Fs_path path)
                          Models.Access_write))
          in
          {
            approved with
            Models.fs_entries = approved.fs_entries @ metadata_entries;
          }

(* with_materialized_project_roots_for_path_uris: symbolic
   entries are preserved and concrete roots appended;
   materialization failure (unknown home-relative denial)
   clears all grants to an empty restricted policy. *)
let with_materialized_project_roots ctx
    (policy : Models.file_system_sandbox_policy) =
  match Codex_permissions_materialization.try_materialize_project_roots ctx policy with
  | None -> Models.fs_policy_restricted []
  | Some materialized ->
      let additions =
        List.filter
          (fun entry -> not (List.mem entry policy.fs_entries))
          materialized.fs_entries
      in
      { policy with Models.fs_entries = policy.fs_entries @ additions }

(* ============ deny_read_validator.rs ========================= *)

type deny_read_violation =
  | Violation_missing_required_deny
  | Violation_readable_path of string
  | Violation_invalid_required_deny of string

(* validate: the first conflicting readable concrete path is
   reported even when a required entry is also missing;
   symbolic entries are not expanded; an equally specific
   deny does not exempt a concrete readable grant. *)
let deny_read_validate ctx ~required (selected : Models.file_system_sandbox_policy)
    =
  let missing_required_deny =
    List.exists
      (fun entry -> not (List.mem entry selected.fs_entries))
      required.Models.fs_entries
  in
  (* DenyReadValidator::new prepares strict (ReturnError);
     a preparation error is a violation, never no-matcher
     (fix round 14). *)
  (* DenyReadValidator::new errors on a malformed required
     deny glob before any validation (unit-test round 12:
     the old fail-closed matcher still validated a selected
     policy with no readable concrete grant). *)
  let matcher =
    if has_context_read_denials ctx required then
      match
        Extra.prepare_read_deny_matcher_with_behavior
          Extra.Invalid_glob_return_error ctx required
      with
      | Ok m -> Ok (Some m)
      | Error e -> Error (Violation_invalid_required_deny e)
    else Ok None
  in
  match matcher with
  | Error violation -> Error violation
  | Ok matcher ->
  let violating_root =
    List.find_map
      (fun (entry : Models.file_system_sandbox_entry) ->
        if not (Models.access_can_read entry.entry_access) then None
        else
          match entry_concrete_path entry with
          | None -> None
          | Some path ->
              if
                infer_path_convention path
                <> infer_path_convention ctx.Extra.ctx_cwd
              then None
              else
                match matcher with
                | Some m when Extra.read_deny_matcher_matches m path ->
                    Some path
                | _ -> None)
      selected.fs_entries
  in
  match violating_root with
  | Some path -> Error (Violation_readable_path path)
  | None ->
      if missing_required_deny then Error Violation_missing_required_deny
      else Ok ()

let validate_managed_deny_read ctx ~required selected =
  (* DenyReadValidator::new error propagates verbatim; only
     a validation violation maps to SHADOWED (target.rs). *)
  let prepared =
    if has_context_read_denials ctx required then
      Extra.prepare_read_deny_matcher_with_behavior
        Extra.Invalid_glob_return_error ctx required
      |> Result.map (fun _ -> ())
    else Ok ()
  in
  match prepared with
  | Error e -> Error e
  | Ok () -> (
      match deny_read_validate ctx ~required selected with
      | Ok () -> Ok ()
      | Error _ -> Error shadowed_message)

(* ============ local_aliases.rs ===============================
   normalize_metadata_case_alias (macOS): only ASCII case
   aliases leading to protected metadata are matched. The
   component directly under the writable root must be a case
   alias of a protected name; every differing ancestor
   component must sit on a case-insensitive filesystem
   (probe injected here; upstream pathconf _PC_CASE_SENSITIVE
   with nearest-existing-ancestor inheritance and
   fail-closed unknown). Exact metadata names still need
   root alias normalization even on a case-sensitive
   filesystem. The result is root/<canonical name>/<rest>. *)

let normalize_metadata_case_alias ~is_case_insensitive_filesystem path root =
  let path_parts =
    String.split_on_char '/' (Extra.normalize_path path)
    |> List.filter (fun p -> p <> "")
  in
  let root_parts =
    String.split_on_char '/' (Extra.normalize_path root)
    |> List.filter (fun p -> p <> "")
  in
  let rec drop n parts =
    if n = 0 then parts
    else match parts with [] -> [] | _ :: rest -> drop (n - 1) rest
  in
  match drop (List.length root_parts) path_parts with
  | [] -> Ok None
  | name :: relative -> (
      match
        List.find_opt
          (fun metadata ->
            windows_ascii_lower name = windows_ascii_lower metadata)
          Extra.protected_metadata_path_names_full
      with
      | None -> Ok None
      | Some metadata_name ->
          let rec ancestors_ok parent expected actual =
            match (expected, actual) with
            | [], _ -> Ok true
            | e :: e_rest, a :: a_rest ->
                if e = a then
                  ancestors_ok (parent ^ "/" ^ e) e_rest a_rest
                else if windows_ascii_lower e <> windows_ascii_lower a then
                  Ok false
                else
                  is_case_insensitive_filesystem parent
                  |> Result.map (fun insensitive -> insensitive)
                  |> fun r ->
                  (match r with
                   | Error e -> Error e
                   | Ok false -> Ok false
                   | Ok true ->
                       ancestors_ok (parent ^ "/" ^ e) e_rest a_rest)
            | _ -> Ok false
          in
          ancestors_ok "" root_parts path_parts >>= fun ancestors_ok ->
          if not ancestors_ok then Ok None
          else if name <> metadata_name then
            is_case_insensitive_filesystem root
            |> Result.map (fun insensitive ->
                   if not insensitive then None
                   else
                     Some
                       (List.fold_left Extra.path_join
                          (Extra.path_join root metadata_name)
                          relative))
          else
            Ok
              (Some
                 (List.fold_left Extra.path_join
                    (Extra.path_join root metadata_name)
                    relative)))

(* is_case_insensitive_filesystem probe shape: missing paths
   inherit the nearest existing ancestor; unknown never
   authorizes (Error), matching upstream wording. On Linux
   the probe is not consulted by the matcher (cfg macos);
   this records the contract for the integrator. *)
let case_sensitivity_unavailable_message =
  "filesystem case sensitivity is unavailable"

let no_existing_metadata_parent_message = "no existing metadata parent"

(* Registry of the round-14 permissions closure. *)
let permissions_r14_registry =
  [
    ("windows_glob.rs scan", "windows_deny_read_glob_scan verbatim");
    ("Windows convention", "infer/segments/normalize/identity/root");
    ("Windows glob match", "windows_glob_match over round-2 matcher");
    ("enforcement.rs", "projection/resolution/resolve_for_*");
    ("target.rs", "approved command/unreadable/validate wording");
    ("deny_read_validator.rs", "violation priority transcribed");
    ("local_aliases.rs", "metadata case alias, probe injected");
    ( "symlink canonicalization",
      "effective/system-alias/componentwise resolvers" );
    ( "bwrap/seatbelt plan rendering",
      "sandbox track owns argv/profile rendering; projection \
       record is the input" );
  ]
