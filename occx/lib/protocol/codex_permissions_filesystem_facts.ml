(* Permissions filesystem-fact gathering, host form (T2
   protocol round 26; transcription only, no differential
   execution).

   Earlier rounds transcribed the permission decision logic
   behind injected probes: Codex_permissions_protected_targets
   fs_probe, Codex_permissions_policy_queries metadata_probe,
   and the canonicalization helpers in
   Codex_permissions_enforcement. The remaining named partial
   was the fact gathering itself -- the inline std::fs calls
   upstream makes while deciding. This module transcribes
   those calls 1:1 against the host (Unix), so the probes can
   be wired with real facts instead of test doubles:

   - protocol/src/permissions.rs: Path::is_dir / is_file /
     exists / try_exists (incl. the Linux ELOOP drop for
     looping write grants and the PrepareLinuxMounts
     exists filter), Path::canonicalize fallbacks for
     resolved gitdirs and ambient nested projects,
     resolve_file_system_special_path Tmpdir/SlashTmp arms
     (TMPDIR env, empty check, /tmp is_dir gate),
     normalize_effective_absolute_path (symlink_metadata
     ancestor walk + canonicalize_preserving_symlinks),
     default_read_only_subpaths_for_writable_root fact order,
     is_git_pointer_file / read_gitdir_pointer /
     resolve_gitdir_from_file with upstream log wording.
   - protocol/src/permissions/protected_targets.rs:
     fs::symlink_metadata / fs::read_link / canonicalize
     facts behind metadata_link_paths,
     protect_metadata_symlink_targets, resolve_denied_path,
     protected_link_paths, missing_prefix / physical_path
     (absent = NotFound | NotADirectory, InvalidFilename
     prefix proof).
   - utils/absolute-path/src/lib.rs + absolutize.rs +
     system_aliases.rs: AbsolutePathBuf construction
     (maybe_expand_home_directory, resolve_path_against_base,
     from_absolute_path, from_absolute_path_checked with the
     "path is not absolute: {}" wording, join / join_literal,
     canonicalize), absolutize / absolutize_from /
     normalize_path, canonicalize_preserving_symlinks and
     canonicalize_existing_preserving_symlinks with
     should_preserve_logical_path, normalize_system_aliases
     (top-level alias only, NotFound is not an error).

   Precision correction recorded: the round-14
   Codex_permissions_enforcement.canonicalize_preserving_
   symlinks resolves every component (plain canonicalize
   shape); upstream preserves the logical path whenever a
   nested symlink ancestor (parent-of-parent exists) would
   rewrite it. The functions below follow upstream; the
   older helper is left untouched for its existing callers
   and the delta is registered in the scan registry.

   Reuse (iron rule): path normalization/join/parent from
   Codex_protocol_auxiliary_types, probe record shapes from
   Codex_permissions_protected_targets and
   Codex_permissions_policy_queries unchanged, Windows
   device-path normalization from Codex_path_uri. ococ has
   no codex permission-profile FS surface; no dune
   dependency on the ococ library. Paths stay strings;
   Windows paths are data (cfg arms recorded, not run). *)

module Aux = Codex_protocol_auxiliary_types
module Protected = Codex_permissions_protected_targets
module Policy_queries = Codex_permissions_policy_queries
module Path_uri = Codex_path_uri

(* ============================================================
   1. io::ErrorKind naming (std::io::Error::kind) *)

(* Rust ErrorKind names for the errnos the permission paths
   branch on. ENAMETOOLONG is InvalidFilename in current
   Rust (the missing_prefix PATH_MAX arm); ELOOP is
   FilesystemLoop; ENOTDIR/EISDIR keep their dedicated
   kinds. Unmapped errnos are Uncategorized, matching
   std's fallback. *)
let io_error_kind_of_unix_error = function
  | Unix.ENOENT -> "NotFound"
  | Unix.EPERM | Unix.EACCES -> "PermissionDenied"
  | Unix.ECONNREFUSED -> "ConnectionRefused"
  | Unix.ECONNRESET -> "ConnectionReset"
  | Unix.ECONNABORTED -> "ConnectionAborted"
  | Unix.ENOTCONN -> "NotConnected"
  | Unix.EADDRINUSE -> "AddrInUse"
  | Unix.EADDRNOTAVAIL -> "AddrNotAvailable"
  | Unix.EPIPE -> "BrokenPipe"
  | Unix.EEXIST -> "AlreadyExists"
  | Unix.EAGAIN -> "WouldBlock"
  | Unix.EINVAL -> "InvalidInput"
  | Unix.ETIMEDOUT -> "TimedOut"
  | Unix.EINTR -> "Interrupted"
  | Unix.ENOMEM -> "OutOfMemory"
  | Unix.ENOSPC -> "StorageFull"
  | Unix.ENOTDIR -> "NotADirectory"
  | Unix.EISDIR -> "IsADirectory"
  | Unix.ELOOP -> "FilesystemLoop"
  | Unix.ENAMETOOLONG -> "InvalidFilename"
  | Unix.ENOSYS -> "Unsupported"
  | _ -> "Uncategorized"

type io_error = { io_kind : string; io_message : string; io_errno : int option }

let io_error_of_unix_error err fn_name arg =
  { io_kind = io_error_kind_of_unix_error err;
    io_message =
      Printf.sprintf "%s (%s) %s" (Unix.error_message err) fn_name arg;
    io_errno = None }

let absent_io_error err = err.io_kind = "NotFound" || err.io_kind = "NotADirectory"

(* ============================================================
   2. Metadata facts (std::fs::metadata / symlink_metadata) *)

type metadata_facts = {
  mf_is_symlink : bool;
  mf_is_dir : bool;
  mf_is_file : bool;
  mf_len : int64;
  mf_readonly : bool;
}

let metadata_facts_of_stats (stats : Unix.stats) =
  { mf_is_symlink = stats.Unix.st_kind = Unix.S_LNK;
    mf_is_dir = stats.Unix.st_kind = Unix.S_DIR;
    mf_is_file = stats.Unix.st_kind = Unix.S_REG;
    mf_len = Int64.of_int stats.Unix.st_size;
    mf_readonly = stats.Unix.st_perm land 0o222 = 0 }

(* fs::symlink_metadata: does not follow the final link. *)
let symlink_metadata path =
  match Unix.lstat path with
  | stats -> Ok (metadata_facts_of_stats stats)
  | exception Unix.Unix_error (err, fn_name, arg) ->
      Error (io_error_of_unix_error err fn_name arg)

(* fs::metadata: follows links; dangling link is NotFound. *)
let metadata path =
  match Unix.stat path with
  | stats -> Ok (metadata_facts_of_stats stats)
  | exception Unix.Unix_error (err, fn_name, arg) ->
      Error (io_error_of_unix_error err fn_name arg)

(* Path::is_symlink / is_dir / is_file: metadata success and
   kind match; every error (missing, dangling, loop,
   permission) reads as false. is_file is regular-file only:
   FIFOs, sockets and devices are not files (the earlier
   host_metadata_probe counted them; corrected here). *)
let path_is_symlink path =
  match symlink_metadata path with
  | Ok facts -> facts.mf_is_symlink
  | Error _ -> false

let path_is_dir path =
  match metadata path with Ok facts -> facts.mf_is_dir | Error _ -> false

let path_is_file path =
  match metadata path with Ok facts -> facts.mf_is_file | Error _ -> false

(* Path::exists: fs::try_exists collapsed to bool. *)
let path_exists path =
  match metadata path with Ok _ -> true | Error _ -> false

(* Path::try_exists: Ok(true) present, Ok(false) only for
   NotFound, Err for everything else (ELOOP included --
   the Linux looping-grant drop branches on the raw errno). *)
let path_try_exists path =
  match metadata path with
  | Ok _ -> Ok true
  | Error err when err.io_kind = "NotFound" -> Ok false
  | Error err -> Error err

let try_exists_is_eloop path =
  match path_try_exists path with
  | Error err -> err.io_kind = "FilesystemLoop"
  | Ok _ -> false

(* fs::read_link: target as written, relative stays relative. *)
let read_link path =
  match Unix.readlink path with
  | target -> Ok target
  | exception Unix.Unix_error (err, fn_name, arg) ->
      Error (io_error_of_unix_error err fn_name arg)

(* fs::canonicalize / dunce::canonicalize on Unix: realpath.
   Errors keep their kind (NotFound for missing/dangling,
   FilesystemLoop for loops, NotADirectory mid-path). *)
let canonicalize path =
  match Unix.realpath path with
  | resolved -> Ok resolved
  | exception Unix.Unix_error (err, fn_name, arg) ->
      Error (io_error_of_unix_error err fn_name arg)

(* std::fs::read_to_string: bytes must be valid UTF-8, else
   InvalidData ("stream did not contain valid UTF-8"). *)
let utf8_is_valid s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else if c < 0xC2 then false
      else if c < 0xE0 then cont i 1 0x80
      else if c < 0xF0 then cont i 2 0x800
      else if c < 0xF5 then cont i 3 0x10000
      else false
  and cont i extra min_value =
    if i + extra >= n then false
    else
      let value = ref (Char.code s.[i] land (0x7F lsr (extra + 1))) in
      let ok = ref true in
      for k = 1 to extra do
        let cc = Char.code s.[i + k] in
        if cc land 0xC0 <> 0x80 then ok := false
        else value := (!value lsl 6) lor (cc land 0x3F)
      done;
      !ok && !value >= min_value && !value <= 0x10FFFF
      && not (!value >= 0xD800 && !value <= 0xDFFF)
      && go (i + extra + 1)
  in
  go 0

let read_to_string path =
  let read_bytes () =
    let ic = open_in_bin path in
    let buf = Buffer.create 256 in
    (try
       while true do
         Buffer.add_channel buf ic 4096
       done
     with End_of_file -> ());
    close_in ic;
    Buffer.contents buf
  in
  match read_bytes () with
  | contents ->
      if utf8_is_valid contents then Ok contents
      else
        Error
          { io_kind = "InvalidData";
            io_message = "stream did not contain valid UTF-8";
            io_errno = None }
  | exception Sys_error message ->
      (* open_in_bin collapses errno into the message; the
         kind is recovered from the metadata fact so callers
         branching on NotFound still see it. *)
      let kind =
        match metadata path with
        | Error err -> err.io_kind
        | Ok _ -> "Uncategorized"
      in
      Error { io_kind = kind; io_message = message; io_errno = None }

(* ============================================================
   3. AbsolutePathBuf construction (utils/absolute-path) *)

let is_absolute_path path = String.length path > 0 && path.[0] = '/'

(* absolutize::normalize_path: CurDir dropped, ParentDir pops
   (above root stays at root), empty result is ".". *)
let absolutize_normalize_path path =
  let absolute = is_absolute_path path in
  let parts =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> ( match acc with _ :: rest -> rest | [] -> acc)
        | p -> p :: acc)
      [] (String.split_on_char '/' path)
    |> List.rev
  in
  let joined = (if absolute then "/" else "") ^ String.concat "/" parts in
  if joined = "" then "." else joined

(* absolutize::path_with_base (non-Windows arm). *)
let path_with_base path base_path =
  if is_absolute_path path then path else Aux.path_join base_path path

(* absolutize::absolutize_from *)
let absolutize_from path base_path =
  absolutize_normalize_path (path_with_base path base_path)

(* absolutize::absolutize: relative resolves against the
   process cwd; cwd lookup is the only fallible step. *)
let absolutize path =
  if is_absolute_path path then Ok (absolutize_normalize_path path)
  else
    match Sys.getcwd () with
    | cwd -> Ok (absolutize_from path cwd)
    | exception Sys_error message ->
        Error { io_kind = "NotFound"; io_message = message; io_errno = None }

(* AbsolutePathBufGuard::home_directory: the guard value when
   set (tests), else dirs::home_dir ($HOME on Unix). *)
let home_directory = ref None

let guard_home_directory () =
  match !home_directory with
  | Some _ as home -> home
  | None -> ( try Some (Sys.getenv "HOME") with Not_found -> None)

(* maybe_expand_home_directory: tilde alone and tilde-slash
   only; tilde-user is not expanded; the Windows
   tilde-backslash arm is data here. *)
let maybe_expand_home_directory path =
  let strip_prefix prefix s =
    let n = String.length prefix in
    if String.length s >= n && String.sub s 0 n = prefix then
      Some (String.sub s n (String.length s - n))
    else None
  in
  match strip_prefix "~" path, guard_home_directory () with
  | Some rest, Some home ->
      if rest = "" then home
      else
        (match strip_prefix "/" rest with
         | Some tail ->
             let tail =
               let rec trim s =
                 if String.length s > 0 && s.[0] = '/' then
                   trim (String.sub s 1 (String.length s - 1))
                 else s
               in
               trim tail
             in
             Aux.path_join home tail
         | None -> path)
  | _ -> path

(* normalize_path_for_platform: Windows device-path aliases
   only on Windows; identity on this host. The pure
   normalize_windows_device_path itself is Codex_path_uri. *)
let normalize_path_for_platform path = path

let normalize_windows_device_path = Path_uri.normalize_windows_device_path

(* AbsolutePathBuf::resolve_path_against_base *)
let resolve_path_against_base path base_path =
  let expanded = normalize_path_for_platform (maybe_expand_home_directory path) in
  let base = normalize_path_for_platform base_path in
  absolutize_from expanded base

(* AbsolutePathBuf::from_absolute_path *)
let from_absolute_path path =
  let expanded = normalize_path_for_platform (maybe_expand_home_directory path) in
  absolutize expanded

(* AbsolutePathBuf::from_absolute_path_checked: relative
   input is InvalidInput with upstream wording. *)
let from_absolute_path_checked path =
  let expanded = normalize_path_for_platform (maybe_expand_home_directory path) in
  if not (is_absolute_path expanded) then
    Error
      { io_kind = "InvalidInput";
        io_message = Printf.sprintf "path is not absolute: %s" path;
        io_errno = None }
  else Ok (absolutize_from expanded "/")

(* AbsolutePathBuf::current_dir / relative_to_current_dir *)
let current_dir () =
  match Sys.getcwd () with
  | cwd -> from_absolute_path cwd
  | exception Sys_error message ->
      Error { io_kind = "NotFound"; io_message = message; io_errno = None }

let relative_to_current_dir path =
  if is_absolute_path path then from_absolute_path path
  else
    match Sys.getcwd () with
    | cwd -> Ok (resolve_path_against_base path cwd)
    | exception Sys_error message ->
        Error { io_kind = "NotFound"; io_message = message; io_errno = None }

(* AbsolutePathBuf::join / join_literal (literal keeps a
   leading "~" unexpanded). *)
let absolute_join root path = resolve_path_against_base path root

let absolute_join_literal root suffix = absolutize_from suffix root

(* AbsolutePathBufGuard + Deserialize (fix round 16, #49):
   the deserialization base guard was the one absolute-path
   surface with no occx body -- relative paths deserialized
   without a guard are the verbatim serde custom error,
   with a guard they resolve against it, absolute paths
   ignore it. Guard state is process-global here (upstream
   thread-local; occx protocol callers are single-threaded
   per deserialize, the same convention home_directory
   already uses). with_home_directory restores the previous
   override exactly as HomeDirectoryGuard drop does. *)
let deserialization_base_path = ref None

let with_absolute_path_guard base_path operation =
  let previous = !deserialization_base_path in
  deserialization_base_path := Some base_path;
  let result =
    try operation ()
    with exn ->
      deserialization_base_path := previous;
      raise exn
  in
  deserialization_base_path := previous;
  result

let with_home_directory home operation =
  let previous = !home_directory in
  home_directory := Some home;
  let result =
    try operation ()
    with exn ->
      home_directory := previous;
      raise exn
  in
  home_directory := previous;
  result

let absolute_path_deserialization_base path =
  match !deserialization_base_path with
  | None when not (is_absolute_path path) ->
      Error "AbsolutePathBuf deserialized without a base path"
  | base -> Ok base

let absolute_path_deserialize_entry path =
  match absolute_path_deserialization_base path with
  | Error _ as e -> e
  | Ok (Some base) -> Ok (resolve_path_against_base path base)
  | Ok None -> (
      match from_absolute_path path with
      | Ok resolved -> Ok resolved
      | Error err -> Error err.io_message)

(* AbsolutePathBuf::parent / ancestors *)
let absolute_parent = Aux.path_parent

let absolute_ancestors path =
  let rec go acc p =
    match Aux.path_parent p with
    | None -> List.rev (p :: acc)
    | Some parent -> go (p :: acc) parent
  in
  go [] (absolutize_normalize_path path)

(* ============================================================
   4. Canonicalization preserving symlinks (absolute-path) *)

(* should_preserve_logical_path: any ancestor that is a
   symlink and has a grandparent (i.e. is not a top-level
   system alias like /tmp -> /private/tmp). *)
let should_preserve_logical_path logical =
  List.exists
    (fun ancestor ->
      match symlink_metadata ancestor with
      | Ok facts ->
          facts.mf_is_symlink
          && (match Aux.path_parent ancestor with
              | Some parent -> Aux.path_parent parent <> None
              | None -> false)
      | Error _ -> false)
    (absolute_ancestors logical)

(* canonicalize_preserving_symlinks: canonicalize when
   possible, but keep the logical spelling when a nested
   symlink would rewrite it; failure yields the logical
   absolute path (not an error). *)
let canonicalize_preserving_symlinks path =
  match from_absolute_path path with
  | Error _ as err -> err
  | Ok logical ->
      let preserve = should_preserve_logical_path logical in
      (match canonicalize path with
       | Ok canonical when preserve && canonical <> logical -> Ok logical
       | Ok canonical -> Ok canonical
       | Error _ -> Ok logical)

(* canonicalize_existing_preserving_symlinks: same, but
   canonicalization failure propagates. *)
let canonicalize_existing_preserving_symlinks path =
  match from_absolute_path path with
  | Error _ as err -> err
  | Ok logical -> (
      match canonicalize path with
      | Error _ as err -> err
      | Ok canonical ->
          if should_preserve_logical_path logical && canonical <> logical then
            Ok logical
          else Ok canonical)

(* AbsolutePathBuf::normalize_system_aliases: resolve only a
   top-level alias; missing top-level component is Ok(self);
   other metadata errors propagate; suffix keeps its logical
   spelling even when it is a symlink or missing. *)
let normalize_system_aliases path =
  let normalized = absolutize_normalize_path path in
  let parts =
    String.split_on_char '/' normalized |> List.filter (fun p -> p <> "")
  in
  match parts with
  | [] -> Ok normalized
  | top :: rest -> (
      let top_level = "/" ^ top in
      match symlink_metadata top_level with
      | Ok facts when facts.mf_is_symlink -> (
          match canonicalize top_level with
          | Error _ as err -> err
          | Ok canonical_top ->
              from_absolute_path
                (List.fold_left Aux.path_join canonical_top rest))
      | Ok _ -> Ok normalized
      | Error err when err.io_kind = "NotFound" -> Ok normalized
      | Error _ as err -> err)

(* normalize_effective_absolute_path (permissions.rs): first
   ancestor (from the full path upward) whose
   symlink_metadata succeeds and which canonicalize_
   preserving_symlinks accepts replaces that prefix; the
   missing suffix is reattached verbatim. *)
let normalize_effective_absolute_path path =
  let raw = absolutize_normalize_path path in
  let rec go = function
    | [] -> raw
    | ancestor :: rest -> (
        match symlink_metadata ancestor with
        | Error _ -> go rest
        | Ok _ -> (
            match canonicalize_preserving_symlinks ancestor with
            | Error _ -> go rest
            | Ok normalized_ancestor ->
                let suffix =
                  if ancestor = raw then ""
                  else if ancestor = "/" then
                    String.sub raw 1 (String.length raw - 1)
                  else
                    String.sub raw
                      (String.length ancestor + 1)
                      (String.length raw - String.length ancestor - 1)
                in
                let joined =
                  if suffix = "" then normalized_ancestor
                  else Aux.path_join normalized_ancestor suffix
                in
                (match from_absolute_path joined with
                 | Ok normalized -> normalized
                 | Error _ -> go rest)))
  in
  go (absolute_ancestors raw)

(* ============================================================
   5. Special-path and entry-filter facts (permissions.rs) *)

(* resolve_file_system_special_path Tmpdir arm: TMPDIR unset
   or empty is None; a relative TMPDIR still absolutizes
   against cwd (from_absolute_path), failure is None. *)
let resolve_tmpdir_special_path () =
  match Sys.getenv_opt "TMPDIR" with
  | None -> None
  | Some "" -> None
  | Some tmpdir -> (
      match from_absolute_path tmpdir with Ok path -> Some path | Error _ -> None)

(* SlashTmp arm: Unix only, /tmp must be a directory. *)
let resolve_slash_tmp_special_path () =
  if path_is_dir "/tmp" then Some "/tmp" else None

(* Prepared-entry filter facts: on Linux with metadata
   protection under the Native projection, a write entry
   whose effective path try_exists fails with ELOOP is
   dropped (the launcher cannot mount it); under
   PrepareLinuxMounts a write entry must exists(). *)
type root_resolution = Prepare_linux_mounts | Other_resolution

let prepared_entry_kept ~protect_metadata_targets ~projection_is_native
    ~resolution ~can_write ~effective_path =
  if
    protect_metadata_targets && projection_is_native && can_write
    && try_exists_is_eloop effective_path
  then false
  else
    resolution <> Prepare_linux_mounts || not can_write
    || path_exists effective_path

(* Resolved-gitdir effective path: canonicalize, else the
   normalize_effective_absolute_path fallback. *)
let gitdir_effective_path path =
  match canonicalize path with
  | Ok canonical -> (
      match from_absolute_path canonical with
      | Ok absolute -> absolute
      | Error _ -> normalize_effective_absolute_path path)
  | Error _ -> normalize_effective_absolute_path path

(* Ambient nested-project facts: physical root/projects are
   canonicalize-or-self; a project counts as nested when it
   differs from and sits under the physical root. *)
let canonicalize_or_self path =
  match canonicalize path with Ok canonical -> canonical | Error _ -> path

let starts_with_path ~prefix path =
  prefix = path
  || (String.length path > String.length prefix
      && String.sub path 0 (String.length prefix) = prefix
      && (prefix = "/" || path.[String.length prefix] = '/'))

let ambient_nested_projects ~root ~metadata_roots =
  let physical_root = canonicalize_or_self root in
  List.filter_map
    (fun project ->
      let physical = canonicalize_or_self project in
      if physical <> physical_root && starts_with_path ~prefix:physical_root physical
      then Some physical
      else None)
    metadata_roots

(* outside_project retain predicate: rebase in-root paths
   onto the physical root before the nested check; a
   read-only subpath is also dropped when its canonical
   form lands inside a nested project. *)
let ambient_outside_project ~root ~physical_root ~nested_projects path =
  let rebased =
    if starts_with_path ~prefix:root path && path <> root then
      let suffix =
        String.sub path (String.length root + 1)
          (String.length path - String.length root - 1)
      in
      absolute_join_literal physical_root suffix
    else path
  in
  not
    (List.exists
       (fun project -> starts_with_path ~prefix:project rebased)
       nested_projects)

let ambient_read_only_subpath_kept ~root ~physical_root ~nested_projects path =
  ambient_outside_project ~root ~physical_root ~nested_projects path
  && not
       (match canonicalize path with
        | Ok physical ->
            not
              (ambient_outside_project ~root ~physical_root ~nested_projects
                 physical)
        | Error _ -> false)

(* ============================================================
   6. Gitdir pointer facts (permissions.rs) *)

let protected_metadata_git_path_name = ".git"
let protected_metadata_agents_path_name = ".agents"
let protected_metadata_codex_path_name = ".codex"
let protected_metadata_aws_path_name = ".aws"

let is_git_pointer_file path =
  path_is_file path && Aux.path_basename path = protected_metadata_git_path_name

(* read_gitdir_pointer: read error is Err (logged upstream);
   every shape mismatch is Ok(None) with its log line. The
   log wording is returned alongside so callers can emit it
   verbatim; None log means a clean pointer. *)
let read_gitdir_pointer path =
  match read_to_string path with
  | Error err ->
      ( Error err,
        Some
          (Printf.sprintf "Failed to read %s for gitdir pointer: %s" path
             err.io_message) )
  | Ok contents -> (
      let trimmed = String.trim contents in
      let mismatch =
        ( Ok None,
          Some
            (Printf.sprintf
               "Expected %s to contain a gitdir pointer, but it did not \
                match `gitdir: <path>`."
               path) )
      in
      match String.index_opt trimmed ':' with
      | Some i when String.trim (String.sub trimmed 0 i) = "gitdir" -> (
          let raw =
            String.trim
              (String.sub trimmed (i + 1) (String.length trimmed - i - 1))
          in
          if raw = "" then
            ( Ok None,
              Some
                (Printf.sprintf
                   "Expected %s to contain a gitdir pointer, but it was \
                    empty."
                   path) )
          else
            match Aux.path_parent path with
            | None ->
                ( Ok None,
                  Some
                    (Printf.sprintf
                       "Unable to resolve parent directory for %s." path) )
            | Some base ->
                (* Path::join: absolute raw replaces base
                   (fix round 15: path_join concatenated). *)
                ( Ok
                    (Some
                       (if String.length raw > 0 && raw.[0] = '/'
                        then raw
                        else Aux.path_join base raw)),
                  None ))
      | _ -> mismatch)

(* resolve_gitdir_from_file: pointer target absolutized and
   must exists(). *)
let resolve_gitdir_from_file path =
  match read_gitdir_pointer path with
  | Error _, _ | Ok None, _ -> None
  | Ok (Some target), _ -> (
      match from_absolute_path target with
      | Error _ -> None
      | Ok gitdir_path ->
          if path_exists gitdir_path then Some gitdir_path else None)

(* default_read_only_subpaths_for_writable_root, host form:
   fact order is .git (file+pointer gitdir first, then the
   .git path itself), .agents dir, .codex dir-or-missing-
   protected, .aws dir; dedup keep-first. *)
let default_read_only_subpaths_for_writable_root writable_root
    protect_missing_dot_codex =
  let subpaths = ref [] in
  let push p = subpaths := p :: !subpaths in
  let top_git = Aux.path_join writable_root protected_metadata_git_path_name in
  let git_is_file = path_is_file top_git in
  let git_is_dir = path_is_dir top_git in
  if git_is_dir || git_is_file then begin
    if git_is_file && is_git_pointer_file top_git then
      (match resolve_gitdir_from_file top_git with
       | Some gitdir -> push gitdir
       | None -> ());
    push top_git
  end;
  let top_agents =
    Aux.path_join writable_root protected_metadata_agents_path_name
  in
  if path_is_dir top_agents then push top_agents;
  let top_codex =
    Aux.path_join writable_root protected_metadata_codex_path_name
  in
  if protect_missing_dot_codex || path_is_dir top_codex then push top_codex;
  let top_aws = Aux.path_join writable_root protected_metadata_aws_path_name in
  if path_is_dir top_aws then push top_aws;
  let seen = Hashtbl.create 8 in
  List.filter
    (fun p ->
      if Hashtbl.mem seen p then false
      else begin
        Hashtbl.add seen p ();
        true
      end)
    (List.rev !subpaths)

(* ============================================================
   7. Host probe wiring for the injected-probe modules *)

(* Codex_permissions_protected_targets.fs_probe, host form.
   symlink_metadata collapses to (is_symlink, is_dir) with
   the ErrorKind name as the error, exactly the shape the
   decision logic branches on (absent / InvalidFilename). *)
let host_fs_probe : Protected.fs_probe =
  { Protected.symlink_metadata =
      (fun path ->
        match symlink_metadata path with
        | Ok facts -> Ok (facts.mf_is_symlink, facts.mf_is_dir)
        | Error err -> Error err.io_kind);
    Protected.read_link =
      (fun path ->
        match read_link path with
        | Ok target -> Ok target
        | Error err -> Error err.io_kind);
    Protected.canonicalize =
      (fun path ->
        match canonicalize path with
        | Ok resolved -> Ok resolved
        | Error err -> Error err.io_kind);
    Protected.is_git_pointer_file = is_git_pointer_file;
    Protected.read_gitdir_pointer =
      (fun path ->
        match read_gitdir_pointer path with
        | Ok target, _ -> Ok target
        | Error err, _ -> Error err.io_kind);
    Protected.normalize_system_aliases =
      (fun path ->
        match normalize_system_aliases path with
        | Ok normalized -> Ok normalized
        | Error err -> Error err.io_kind) }

(* Codex_permissions_policy_queries.metadata_probe, host
   form with the precise is_file (regular file only). *)
let host_metadata_probe : Policy_queries.metadata_probe =
  { Policy_queries.probe_is_dir = path_is_dir;
    Policy_queries.probe_is_file = path_is_file;
    Policy_queries.probe_exists = path_exists;
    Policy_queries.probe_read_file =
      (fun path ->
        match read_to_string path with
        | Ok contents -> Ok contents
        | Error err -> Error err.io_message) }

(* missing_prefix / physical_path fact shapes, host form
   (protected_targets.rs): absent errors prove missing;
   InvalidFilename only when a shorter prefix proves it. *)
let missing_prefix path err =
  if absent_io_error err then Some path
  else if err.io_kind <> "InvalidFilename" then None
  else
    (* Upstream: ancestors root-first, first erroring prefix
       decides (fix round 14; was find_map skipping
       non-absent errors). *)
    let rec go = function
      | [] -> None
      | prefix :: rest -> (
          match symlink_metadata prefix with
          | Ok _ -> go rest
          | Error prefix_err ->
              if absent_io_error prefix_err then Some prefix else None)
    in
    go (absolute_ancestors path)

let rec physical_path path =
  match canonicalize path with
  | Ok base -> Ok base
  | Error err -> (
      match missing_prefix path err with
      | None -> Error err
      | Some missing -> (
          match Aux.path_parent missing with
          | None -> Error err
          | Some ancestor -> (
              match physical_path ancestor with
              | Error _ as err -> err
              | Ok base ->
                  if ancestor = path then Ok base
                  else
                    let suffix =
                      String.sub path
                        (String.length ancestor + 1)
                        (String.length path - String.length ancestor - 1)
                    in
                    Ok (Aux.path_join base suffix))))

(* ============================================================
   8. Protected-target host entries (fix round 14)

   The decision logic in Codex_permissions_protected_targets
   ran only behind injected probes (#167/#168/#170); these
   entries execute it against the host filesystem through
   host_fs_probe, so sandbox/root call one function and
   supply no probe. Platform arms follow the host: the
   Linux PermissionDenied literal-denial arm on Linux, the
   macOS system-alias arm on macOS (Sys.os_type is "Unix"
   for both, so the kernel name decides). *)

let host_is_linux =
  match read_to_string "/proc/sys/kernel/ostype" with
  | Ok contents -> String.trim contents = "Linux"
  | Error _ -> false

let host_is_macos =
  (not host_is_linux) && Sys.file_exists "/usr/bin/sw_vers"

let protected_link_paths_entry target metadata_link =
  Protected.protected_link_paths host_fs_probe ~is_macos:host_is_macos
    ~is_linux:host_is_linux target metadata_link

let metadata_link_paths_entry source =
  Protected.metadata_link_paths host_fs_probe ~is_macos:host_is_macos
    ~is_linux:host_is_linux source

let resolve_denied_path_entry path =
  Protected.resolve_denied_path host_fs_probe ~is_macos:host_is_macos
    ~is_linux:host_is_linux path

let protect_metadata_symlink_targets_entry roots projection is_source
    inherited =
  Protected.protect_metadata_symlink_targets host_fs_probe
    ~is_macos:host_is_macos ~is_linux:host_is_linux roots projection
    is_source inherited

let protect_ambient_metadata_entry root projection =
  Protected.protect_ambient_metadata host_fs_probe
    ~is_macos:host_is_macos ~is_linux:host_is_linux root projection
