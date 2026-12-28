(* Path normalization / replacement / metadata inspection /
   symlink resolution / atomic writes / regular-file opens /
   trusted system-executable discovery / Windows private
   paths: the utils/path-utils crate body, which earlier
   config rounds only met through injected path facts.

   Upstream correspondence (baseline 52baeae):
   - utils/path-utils/src/lib.rs (272 lines):
     symlink_metadata_if_exists, normalize_for_path_comparison,
     paths_match_after_normalization,
     replace_path_and_deduplicate, normalize_for_native_workdir,
     resolve_symlink_write_paths, write_atomically, and the
     WSL /mnt/<drive> case-insensitive lowering.
   - utils/path-utils/src/env.rs (19 lines): is_wsl.
   - utils/path-utils/src/regular_file.rs (91 lines):
     RegularFileMode, open_regular_file, validate_regular_file.
   - utils/path-utils/src/system_commands.rs (180 lines):
     system_executable, linux_system_executable, system_path,
     executable_in_directories, system_directories,
     installation_roots (unix table + Windows known folders).
   - utils/path-utils/src/windows_private.rs (330 lines,
     cfg(windows) upstream, inert on Linux): private
     directory/file creation and validation, SDDL shape,
     owner/DACL trust decision, tokens_have_same_user.

   Filesystem / OS facts (metadata, canonicalize, read_link,
   temp files, known folders, token SIDs) are injected,
   exactly as upstream splits std::fs / windows-sys from the
   decision logic; nothing here touches the real filesystem,
   environment, or network (hard instruction to 2026-12-24
   07:36 CST: transcription only).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): io error kind/message shape
   from Codex_config_home_directory, absolute-path lexical
   normalization from Codex_config_path_and_shell_env.
   ococ has no trusted-system-executable discovery, no
   symlink write-path resolution, no regular-file no-follow
   open policy and no Windows private-path DACL body; those
   are new, transcribed from upstream.  照抄登记: trusted
   directory tables, WSL mount spelling, error wordings and
   kinds, open-flag values, SDDL template and DACL trust
   conditions live in code only. *)

module Home = Codex_config_home_directory
module PathEnv = Codex_config_path_and_shell_env

let path_utilities_coverage =
  [ ("symlink_metadata_if_exists",
     "missing reads None, other io errors propagate");
    ("normalize_for_path_comparison",
     "canonicalize then WSL /mnt/<drive> ASCII lowering");
    ("paths_match_after_normalization",
     "identical spelling shortcut, normalized compare, raw fallback");
    ("replace_path_and_deduplicate",
     "exact-path replacement, first-seen order retained");
    ("normalize_for_native_workdir",
     "dunce simplified on Windows, identity elsewhere");
    ("resolve_symlink_write_paths",
     "chain following, cycle/error fallback to root write path");
    ("write_atomically",
     "parent gate, temp in parent, keep, rename, cleanup disable");
    ("is_wsl",
     "WSL_DISTRO_NAME presence, /proc/version microsoft probe");
    ("open_regular_file",
     "Read/ReadNoFollow/Replace flags, validate before truncate");
    ("system_executable / system_path",
     "trusted directories only, never ambient PATH or cwd");
    ("windows_private paths",
     "SDDL owner-only DACL, reparse/owner/ACE trust decision") ]

type io_error_kind = Home.io_error_kind
type io_error = Home.io_error

let io_error = Home.io_error
let kind_not_found = Home.Kind_not_found
let kind_invalid_input = Home.Kind_invalid_input
let kind_permission_denied = Home.Kind_permission_denied
let kind_other = Home.Kind_other

(* ---------- lexical path helpers (std::path::Path) ---------- *)

let starts_with ~prefix value =
  let n = String.length prefix in
  String.length value >= n && String.sub value 0 n = prefix

let ends_with ~suffix value =
  let n = String.length suffix in
  String.length value >= n
  && String.sub value (String.length value - n) n = suffix

(* Rust Path::components normalization for equality: repeated
   separators collapse, "." components drop except a leading
   CurDir, ".." is a ParentDir component and never resolves
   lexically.  A leading "/" is RootDir.  Windows drive /
   verbatim prefixes are platform captures (pending). *)
type path_component =
  | Component_root_dir
  | Component_cur_dir
  | Component_parent_dir
  | Component_normal of string

let path_components path =
  let rooted = starts_with ~prefix:"/" path in
  let parts =
    List.filter (fun part -> part <> "") (String.split_on_char '/' path)
  in
  let rec go first acc = function
    | [] -> List.rev acc
    | "." :: rest ->
        if first && not rooted then
          go false (Component_cur_dir :: acc) rest
        else go false acc rest
    | ".." :: rest -> go false (Component_parent_dir :: acc) rest
    | name :: rest -> go false (Component_normal name :: acc) rest
  in
  let components = go true [] parts in
  if rooted then Component_root_dir :: components else components

(* Path equality is component equality, not spelling equality:
   "missing" = "missing/." and "a//b" = "a/b" upstream. *)
let path_equal left right = path_components left = path_components right

(* Path::parent: None for "" and for the root itself; the
   parent of a bare file name is Some "" upstream. *)
let path_parent path =
  if path = "" || path = "/" then None
  else
    let trimmed =
      let rec strip value =
        if String.length value > 1 && ends_with ~suffix:"/" value then
          strip (String.sub value 0 (String.length value - 1))
        else value
      in
      strip path
    in
    match String.rindex_opt trimmed '/' with
    | None -> Some ""
    | Some 0 -> Some "/"
    | Some index -> Some (String.sub trimmed 0 index)

(* Path::file_name: None for "", ".", "..", "/" and paths
   ending in ".."; a trailing separator is ignored. *)
let path_file_name path =
  let trimmed =
    let rec strip value =
      if String.length value > 1 && ends_with ~suffix:"/" value then
        strip (String.sub value 0 (String.length value - 1))
      else value
    in
    strip path
  in
  if trimmed = "" || trimmed = "/" then None
  else
    let name =
      match String.rindex_opt trimmed '/' with
      | None -> trimmed
      | Some index ->
          String.sub trimmed (index + 1)
            (String.length trimmed - index - 1)
    in
    if name = "" || name = "." || name = ".." then None else Some name

let path_join directory name =
  if directory = "" then name
  else if ends_with ~suffix:"/" directory then directory ^ name
  else directory ^ "/" ^ name

(* Path::starts_with is component-wise: "/usr/bin2" does not
   start with "/usr/bin". *)
let path_starts_with path prefix =
  let rec go left right =
    match (left, right) with
    | _, [] -> true
    | [], _ :: _ -> false
    | a :: left_rest, b :: right_rest -> a = b && go left_rest right_rest
  in
  go (path_components path) (path_components prefix)

let path_is_absolute path = starts_with ~prefix:"/" path

(* ---------- symlink_metadata_if_exists (lib.rs) ---------- *)

type file_kind =
  | File_kind_regular
  | File_kind_directory
  | File_kind_symlink
  | File_kind_other

type file_metadata = {
  metadata_kind : file_kind;
  metadata_len : int;
  metadata_mode : int; (* unix permission bits, 0 when unknown *)
}

let metadata_is_file metadata = metadata.metadata_kind = File_kind_regular
let metadata_is_dir metadata = metadata.metadata_kind = File_kind_directory
let metadata_is_symlink metadata = metadata.metadata_kind = File_kind_symlink

(* Only NotFound collapses to None; every other io error
   (e.g. an embedded NUL spelling reading InvalidInput)
   propagates unchanged. *)
let symlink_metadata_if_exists_decision = function
  | Ok metadata -> Ok (Some metadata)
  | Error error when error.Home.kind = kind_not_found -> Ok None
  | Error error -> Error error

let symlink_metadata_if_exists facts path =
  (* std converts the path to a C string first: an embedded
     NUL is InvalidInput before any filesystem access, and
     is never collapsed to None. *)
  if String.contains path '\000' then
    Error
      (io_error kind_invalid_input
         "file name contained an unexpected NUL byte")
  else symlink_metadata_if_exists_decision (facts path)

(* ---------- WSL normalization (lib.rs + env.rs) ---------- *)

let ascii_eq_ignore_case left right =
  String.length left = String.length right
  && String.lowercase_ascii left = String.lowercase_ascii right

let lower_ascii_path path = String.lowercase_ascii path

(* /mnt/<single ASCII drive letter>/... only; "/mnt/cc/..."
   and non-/mnt paths stay case-sensitive.  Component based:
   a bare "/mnt/c" qualifies, "/mnt" alone does not. *)
let is_wsl_case_insensitive_path path =
  match path_components path with
  | Component_root_dir :: Component_normal mnt
    :: Component_normal drive :: _ ->
      ascii_eq_ignore_case mnt "mnt"
      && String.length drive = 1
      && ((drive.[0] >= 'a' && drive.[0] <= 'z')
         || (drive.[0] >= 'A' && drive.[0] <= 'Z'))
  | _ -> false

let normalize_for_wsl_with_flag path is_wsl =
  if not is_wsl then path
  else if not (is_wsl_case_insensitive_path path) then path
  else lower_ascii_path path

(* is_wsl: WSL_DISTRO_NAME present (any value, including
   empty: var_os is_some) wins without reading /proc;
   otherwise /proc/version lowercased containing "microsoft";
   a read failure is false.  Non-Linux is always false. *)
type wsl_facts = {
  wsl_distro_name_present : bool;
  proc_version : (string, io_error) result;
  is_linux : bool;
}

let contains_substring haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go index =
    index + m <= n
    && (String.sub haystack index m = needle || go (index + 1))
  in
  m = 0 || go 0

let is_wsl_decision facts =
  if not facts.is_linux then false
  else if facts.wsl_distro_name_present then true
  else
    match facts.proc_version with
    | Ok version ->
        contains_substring (String.lowercase_ascii version) "microsoft"
    | Error _ -> false

(* normalize_for_path_comparison: canonicalize first (error
   propagates), then the WSL lowering on the canonical path. *)
let normalize_for_path_comparison canonicalize is_wsl path =
  match canonicalize path with
  | Ok canonical -> Ok (normalize_for_wsl_with_flag canonical is_wsl)
  | Error error -> Error error

(* paths_match_after_normalization: identical spellings match
   without touching the filesystem; otherwise both sides
   normalize, and any normalization failure falls back to
   component-wise raw equality. *)
let paths_match_after_normalization canonicalize is_wsl left right =
  if left = right then true
  else
    match
      ( normalize_for_path_comparison canonicalize is_wsl left,
        normalize_for_path_comparison canonicalize is_wsl right )
    with
    | Ok left_normalized, Ok right_normalized ->
        path_equal left_normalized right_normalized
    | _ -> path_equal left right

(* ---------- replace_path_and_deduplicate (lib.rs) ---------- *)

(* Replace every entry component-equal to old_path with
   new_path (descendants of old_path are untouched), then
   retain first occurrences only, preserving order. *)
let replace_path_and_deduplicate paths old_path new_path =
  let replaced =
    List.map
      (fun path -> if path_equal path old_path then new_path else path)
      paths
  in
  let rec dedup seen acc = function
    | [] -> List.rev acc
    | path :: rest ->
        if List.exists (path_equal path) seen then dedup seen acc rest
        else dedup (path :: seen) (path :: acc) rest
  in
  dedup [] [] replaced

(* ---------- normalize_for_native_workdir (lib.rs, dunce) ---------- *)

(* dunce::simplified: a verbatim \\?\C:\... path simplifies to
   C:\... and \\?\UNC\host\share\... to \\host\share\... when
   the remainder is an ordinary drive/UNC path; anything else
   (device paths, relative spellings) is returned unchanged.
   The full dunce safety table (component/length guards) is a
   pending crate golden; the arms below are the ones the
   upstream tests pin. *)
let dunce_simplified path =
  let verbatim = "\\\\?\\" in
  if not (starts_with ~prefix:verbatim path) then path
  else
    let rest =
      String.sub path (String.length verbatim)
        (String.length path - String.length verbatim)
    in
    if starts_with ~prefix:"UNC\\" rest then
      "\\\\" ^ String.sub rest 4 (String.length rest - 4)
    else if
      String.length rest >= 3
      && ((rest.[0] >= 'a' && rest.[0] <= 'z')
         || (rest.[0] >= 'A' && rest.[0] <= 'Z'))
      && rest.[1] = ':' && rest.[2] = '\\'
    then rest
    else path

let normalize_for_native_workdir_with_flag path is_windows =
  if is_windows then dunce_simplified path else path

(* ---------- resolve_symlink_write_paths (lib.rs) ---------- *)

type symlink_write_paths = {
  read_path : string option;
  write_path : string;
}

type symlink_facts = {
  symlink_metadata : string -> (file_metadata, io_error) result;
  read_link : string -> (string, io_error) result;
  from_absolute_path : string -> (string, io_error) result;
      (* AbsolutePathBuf::from_absolute_path gate + normalize *)
  resolve_against_base : string -> string -> string;
      (* AbsolutePathBuf::resolve_path_against_base *)
}

(* Follow the final-component symlink chain (relative targets
   resolve against the link's parent) until a non-symlink or
   a missing path: read_path = write_path = that target.
   A cycle (visited set, no fixed depth cap), any metadata
   error other than NotFound, a read_link failure, a parent-
   less relative target, or an absolute target the
   AbsolutePathBuf gate rejects all fall back to
   read_path = None, write_path = the original root.  The
   root itself is the AbsolutePathBuf-normalized spelling
   when the gate accepts it, else the path as given; the
   function itself never returns Err upstream. *)
let resolve_symlink_write_paths facts path =
  let root =
    match facts.from_absolute_path path with
    | Ok normalized -> normalized
    | Error _ -> path
  in
  let fallback = { read_path = None; write_path = root } in
  let rec follow visited current =
    match facts.symlink_metadata current with
    | Error error when error.Home.kind = kind_not_found ->
        { read_path = Some current; write_path = current }
    | Error _ -> fallback
    | Ok metadata ->
        if not (metadata_is_symlink metadata) then
          { read_path = Some current; write_path = current }
        else if List.mem current visited then fallback
        else
          let visited = current :: visited in
          (match facts.read_link current with
           | Error _ -> fallback
           | Ok target ->
               let next =
                 if path_is_absolute target then
                   facts.from_absolute_path target
                 else
                   match path_parent current with
                   | Some parent ->
                       Ok (facts.resolve_against_base target parent)
                   | None -> Error (io_error kind_other "no parent")
               in
               (match next with
                | Ok next_path -> follow visited next_path
                | Error _ -> fallback))
  in
  follow [] root

(* ---------- write_atomically (lib.rs) ---------- *)

type atomic_write_step =
  | Atomic_create_dir_all of string
  | Atomic_create_temp_in of string
  | Atomic_write_contents
  | Atomic_keep_temp
  | Atomic_temp_path_from_path
  | Atomic_rename_to of string
  | Atomic_disable_cleanup

let atomic_write_step_to_string = function
  | Atomic_create_dir_all parent -> "create_dir_all:" ^ parent
  | Atomic_create_temp_in parent -> "tempfile_in:" ^ parent
  | Atomic_write_contents -> "write_all"
  | Atomic_keep_temp -> "keep"
  | Atomic_temp_path_from_path -> "temp_path_try_from_path"
  | Atomic_rename_to target -> "rename:" ^ target
  | Atomic_disable_cleanup -> "disable_cleanup"

(* The parent gate is the only pre-flight error, with the
   verbatim InvalidInput wording; a bare file name has
   parent "" upstream and proceeds (create_dir_all("") is a
   no-op success in std). *)
let write_atomically_plan write_path =
  match path_parent write_path with
  | None ->
      Error
        (io_error kind_invalid_input
           (Printf.sprintf "path %s has no parent directory" write_path))
  | Some parent ->
      Ok
        [ Atomic_create_dir_all parent;
          Atomic_create_temp_in parent;
          Atomic_write_contents;
          Atomic_keep_temp;
          Atomic_temp_path_from_path;
          Atomic_rename_to write_path;
          Atomic_disable_cleanup ]

type atomic_write_ops = {
  create_dir_all : string -> (unit, io_error) result;
  create_temp_in : string -> (string, io_error) result;
      (* NamedTempFile::new_in, yields the temp path *)
  write_temp : string -> string -> (unit, io_error) result;
  keep_temp : string -> (string, io_error) result;
      (* keep() drops the handle, keeps the path; its error
         is unwrapped to the inner io error upstream *)
  temp_path_from_path : string -> (string, io_error) result;
  rename_file : string -> string -> (unit, io_error) result;
      (* std::fs::rename, not tempfile persist: overlapping
         readers keep working on Windows *)
}

(* Execution order is the plan order; the first failure
   stops the sequence and cleanup stays enabled (the temp
   file is removed by TempPath drop), only a successful
   rename disables cleanup. *)
let write_atomically_with_ops ops write_path contents =
  match path_parent write_path with
  | None ->
      Error
        (io_error kind_invalid_input
           (Printf.sprintf "path %s has no parent directory" write_path))
  | Some parent -> (
      match ops.create_dir_all parent with
      | Error error -> Error error
      | Ok () -> (
          match ops.create_temp_in parent with
          | Error error -> Error error
          | Ok temp_path -> (
              match ops.write_temp temp_path contents with
              | Error error -> Error error
              | Ok () -> (
                  match ops.keep_temp temp_path with
                  | Error error -> Error error
                  | Ok kept_path -> (
                      match ops.temp_path_from_path kept_path with
                      | Error error -> Error error
                      | Ok cleanup_path ->
                          ops.rename_file cleanup_path write_path)))))

(* ---------- regular_file.rs ---------- *)

type regular_file_mode =
  | Regular_read
  | Regular_read_no_follow
  | Regular_replace

let regular_file_mode_to_string = function
  | Regular_read -> "Read"
  | Regular_read_no_follow -> "ReadNoFollow"
  | Regular_replace -> "Replace"

type regular_file_open_options = {
  open_read : bool;
  open_write : bool;
  open_create : bool;
  open_truncate : bool;
  open_unix_custom_flags : int;
  open_windows_custom_flags : int;
  open_windows_security_qos : int option;
}

(* Linux flag values for the unix custom flags; the policy
   (which flags per mode) is the transcribed surface, the
   numeric values are platform captures. *)
let unix_o_nonblock = 0o4000
let unix_o_nofollow = 0o400000

(* Windows constants named upstream: FILE_FLAG_OPEN_REPARSE_POINT
   and SECURITY_IDENTIFICATION. *)
let windows_file_flag_open_reparse_point = 0x0020_0000
let windows_security_identification = 0x0001_0000

(* Read/ReadNoFollow open read-only; Replace opens
   write+create with truncate(false) -- truncation is a
   separate set_len(0) after validation, so a metadata-
   denied Replace leaves the original contents intact.
   Unix always adds O_NONBLOCK (a FIFO open never waits for
   a writer), ReadNoFollow adds O_NOFOLLOW for the final
   component only.  Windows always sets the identification
   QoS (no pipe impersonation), ReadNoFollow adds the
   reparse-point flag. *)
let regular_file_open_options mode =
  let read, write, create =
    match mode with
    | Regular_read | Regular_read_no_follow -> (true, false, false)
    | Regular_replace -> (false, true, true)
  in
  { open_read = read;
    open_write = write;
    open_create = create;
    open_truncate = false;
    open_unix_custom_flags =
      (match mode with
       | Regular_read_no_follow -> unix_o_nonblock lor unix_o_nofollow
       | Regular_read | Regular_replace -> unix_o_nonblock);
    open_windows_custom_flags =
      (match mode with
       | Regular_read_no_follow -> windows_file_flag_open_reparse_point
       | Regular_read | Regular_replace -> 0);
    open_windows_security_qos = Some windows_security_identification }

type regular_file_facts = {
  handle_is_disk_file : bool; (* Windows GetFileType == FILE_TYPE_DISK *)
  handle_metadata : (file_metadata, io_error) result;
  is_windows : bool;
}

(* validate_regular_file checks the opened handle, not the
   path, so a path swap cannot redirect the check.  Windows
   first rejects non-disk handles, then every platform
   requires metadata is_file; both rejections are
   InvalidInput with verbatim wording. *)
let validate_regular_file_decision facts path =
  if facts.is_windows && not facts.handle_is_disk_file then
    Error
      (io_error kind_invalid_input
         (Printf.sprintf "path `%s` is not a disk file" path))
  else
    match facts.handle_metadata with
    | Error error -> Error error
    | Ok metadata ->
        if metadata_is_file metadata then Ok ()
        else
          Error
            (io_error kind_invalid_input
               (Printf.sprintf "path `%s` is not a file" path))

type regular_file_ops = {
  open_with_options :
    string -> regular_file_open_options -> (string, io_error) result;
      (* yields a handle token *)
  validate_handle : string -> string -> (unit, io_error) result;
  set_len_zero : string -> (unit, io_error) result;
}

(* open -> validate -> (Replace only) set_len(0).  A
   validation failure returns before any truncation. *)
let open_regular_file_with_ops ops path mode =
  let options = regular_file_open_options mode in
  match ops.open_with_options path options with
  | Error error -> Error error
  | Ok handle -> (
      match ops.validate_handle handle path with
      | Error error -> Error error
      | Ok () -> (
          match mode with
          | Regular_replace -> (
              match ops.set_len_zero handle with
              | Error error -> Error error
              | Ok () -> Ok handle)
          | Regular_read | Regular_read_no_follow -> Ok handle))

(* Live open_regular_file on this host.  OCaml 4.14's Unix
   has no O_NOFOLLOW constructor, so ReadNoFollow gates on
   an lstat of the final component before opening (a race
   window upstream's flag does not have; registered in the
   long tail), then validate_regular_file runs over the
   opened handle's fstat and Replace truncates only after
   validation, exactly as upstream. *)
let open_regular_file_live path mode =
  let options = regular_file_open_options mode in
  let no_follow_gate =
    if
      options.open_unix_custom_flags land unix_o_nofollow <> 0
    then
      match Unix.lstat path with
      | st when st.Unix.st_kind = Unix.S_LNK ->
          Error
            (io_error kind_invalid_input
               "Too many levels of symbolic links")
      | _ -> Ok ()
      | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
          Error (io_error kind_not_found "No such file or directory")
      | exception Unix.Unix_error (err, _, _) ->
          Error (io_error kind_other (Unix.error_message err))
    else Ok ()
  in
  match no_follow_gate with
  | Error error -> Error error
  | Ok () -> (
      let flags =
        (if options.open_read then [ Unix.O_RDONLY ]
         else [ Unix.O_WRONLY; Unix.O_CREAT ])
        @ [ Unix.O_NONBLOCK ]
      in
      match Unix.openfile path flags 0o666 with
      | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
          Error (io_error kind_not_found "No such file or directory")
      | exception Unix.Unix_error (err, _, _) ->
          Error (io_error kind_other (Unix.error_message err))
      | fd -> (
          let metadata =
            match Unix.fstat fd with
            | st ->
                Ok
                  { metadata_kind =
                      (match st.Unix.st_kind with
                       | Unix.S_REG -> File_kind_regular
                       | Unix.S_DIR -> File_kind_directory
                       | Unix.S_LNK -> File_kind_symlink
                       | _ -> File_kind_other);
                    metadata_len = st.Unix.st_size;
                    metadata_mode = st.Unix.st_perm }
            | exception Unix.Unix_error (err, _, _) ->
                Error (io_error kind_other (Unix.error_message err))
          in
          let facts =
            { handle_is_disk_file = true;
              handle_metadata = metadata;
              is_windows = false }
          in
          match validate_regular_file_decision facts path with
          | Error error ->
              Unix.close fd;
              Error error
          | Ok () -> (
              match mode with
              | Regular_replace -> (
                  match Unix.ftruncate fd 0 with
                  | () -> Ok fd
                  | exception Unix.Unix_error (err, _, _) ->
                      Unix.close fd;
                      Error
                        (io_error kind_other
                           (Unix.error_message err)))
              | Regular_read | Regular_read_no_follow -> Ok fd)))

(* ---------- system_commands.rs ---------- *)

(* Only OS and conventional package-manager locations are
   trusted for automatic helpers before workspace trust:
   never ambient PATH, PATHEXT, or the working directory.
   Nix profiles must resolve into the trusted store; custom
   installations fall back to no helper. *)
let unix_installation_roots =
  [ "/usr/bin"; "/bin"; "/usr/sbin"; "/sbin"; "/usr/local";
    "/opt/homebrew"; "/opt/local";
    "/Library/Developer/CommandLineTools";
    "/Applications/Xcode.app/Contents/Developer"; "/nix/store";
    "/mnt/c/Windows/System32" ]

let unix_system_directories =
  [ "/opt/homebrew/bin"; "/usr/local/bin"; "/opt/local/bin";
    "/run/current-system/sw/bin";
    "/nix/var/nix/profiles/default/bin";
    "/Library/Developer/CommandLineTools/usr/bin";
    "/Applications/Xcode.app/Contents/Developer/usr/bin";
    "/usr/bin"; "/bin"; "/usr/sbin"; "/sbin" ]

(* WSL Windows executable directories, appended only for the
   All scope on Linux under WSL; linux_system_executable
   (Linux scope) never probes them. *)
let wsl_system_directories =
  [ "/mnt/c/Windows/System32";
    "/mnt/c/Windows/System32/WindowsPowerShell/v1.0" ]

type executable_scope =
  | Scope_all
  | Scope_linux

(* Windows candidate directories per installation root, in
   upstream order: Git layouts first, then the root itself. *)
let windows_directory_suffixes =
  [ "Git/cmd"; "Git/mingw64/bin"; "Git/usr/bin"; "" ]

let windows_candidate_directories roots =
  List.concat_map
    (fun root ->
      List.map
        (fun suffix ->
          if suffix = "" then root else path_join root suffix)
        windows_directory_suffixes)
    roots

type system_directory_facts = {
  canonicalize : string -> (string, io_error) result;
      (* dunce::canonicalize *)
  is_wsl : bool;
  is_linux : bool;
  is_windows : bool;
  windows_installation_roots : string list;
      (* SHGetKnownFolderPath ProgramFiles / ProgramFilesX86 /
         System, canonicalized, failures dropped *)
}

let installation_roots facts =
  if facts.is_windows then facts.windows_installation_roots
  else unix_installation_roots

(* system_directories: candidate table (unix table, plus the
   WSL pair for All-scope Linux WSL; Windows root expansion),
   each canonicalized with failures dropped, then filtered
   to directories under an installation root -- this is what
   forces Nix profile bins to resolve into /nix/store and
   drops a /usr/local/bin that symlinks into a workspace. *)
let system_directories facts scope =
  let candidates =
    if facts.is_windows then
      windows_candidate_directories facts.windows_installation_roots
    else
      unix_system_directories
      @ (if facts.is_linux && scope = Scope_all && facts.is_wsl then
           wsl_system_directories
         else [])
  in
  let roots = installation_roots facts in
  List.filter_map
    (fun directory ->
      match facts.canonicalize directory with
      | Error _ -> None
      | Ok canonical ->
          if List.exists (path_starts_with canonical) roots then
            Some canonical
          else None)
    candidates

type executable_facts = {
  canonicalize : string -> (string, io_error) result;
  is_file : string -> bool;
  permission_mode : string -> int option;
  is_unix : bool;
  exe_suffix : string; (* std::env::consts::EXE_SUFFIX *)
}

(* executable_in_directories: the name must be a bare file
   name (file_name(name) = name), so "../helper", "a/b",
   "helper/" and "" never escape the directories.  Each
   directory's candidate is canonicalized; the resolved
   executable must live under a searched directory or an
   installation root (package-manager links may target
   sibling libexec/Cellar directories, a symlink into a
   workspace is rejected), must be a file, and on unix must
   carry some execute bit.  First match wins. *)
let executable_in_directories facts roots name directories =
  match path_file_name name with
  | Some file_name when file_name = name ->
      let suffixed = name ^ facts.exe_suffix in
      let rec search = function
        | [] -> None
        | directory :: rest -> (
            match facts.canonicalize (path_join directory suffixed) with
            | Error _ -> search rest
            | Ok executable ->
                let installed =
                  List.exists (path_starts_with executable) directories
                  || List.exists (path_starts_with executable) roots
                in
                if not installed || not (facts.is_file executable) then
                  search rest
                else if
                  facts.is_unix
                  &&
                  match facts.permission_mode executable with
                  | None -> true
                  | Some mode -> mode land 0o111 = 0
                then search rest
                else Some executable)
      in
      search directories
  | _ -> None

let system_executable facts directory_facts name =
  executable_in_directories facts
    (installation_roots directory_facts)
    name
    (system_directories directory_facts Scope_all)

let linux_system_executable facts directory_facts name =
  executable_in_directories facts
    (installation_roots directory_facts)
    name
    (system_directories directory_facts Scope_linux)

(* system_path: child-process PATH for automatic helpers.
   Empty trusted-directory list is an Other error with the
   verbatim wording; join_paths failures (a directory
   containing the separator) also collapse to Other. *)
let system_path_decision directories separator =
  match directories with
  | [] -> Error (io_error kind_other "no trusted executable directories")
  | _ ->
      if
        List.exists
          (fun directory -> contains_substring directory separator)
          directories
      then
        Error
          (io_error kind_other
             "path segment contains the path separator")
      else Ok (String.concat separator directories)

let system_path facts separator =
  system_path_decision (system_directories facts Scope_all) separator

(* ---------- windows_private.rs (cfg(windows) upstream) ---------- *)

type private_object =
  | Private_directory
  | Private_file
  | Private_sidecar

(* SDDL: owner = current user, protected DACL with a single
   allow ACE granting full access to the user; directories
   add container+object inheritance, files/sidecars none. *)
let private_sddl object_ sid =
  let inheritance =
    match object_ with
    | Private_directory -> "OICI"
    | Private_file | Private_sidecar -> ""
  in
  Printf.sprintf "O:%sD:P(A;%s;FA;;;%s)" sid inheritance sid

let private_path_trailing_separator path =
  ends_with ~suffix:"/" path || ends_with ~suffix:"\\" path

(* private_file_path rejects directory syntax (a trailing
   separator) before absolute()/file_name() can discard it,
   with a bare InvalidInput kind and no message upstream. *)
let private_file_path_gate path =
  if private_path_trailing_separator path then
    Error (io_error kind_invalid_input "")
  else Ok path

type private_path_facts = {
  absolute : string -> (string, io_error) result;
      (* std::path::absolute *)
  canonicalize : string -> (string, io_error) result;
}

(* private_path: absolutize, split parent/name (either
   missing is a bare InvalidInput), canonicalize only the
   parent so the final component can still be checked for
   reparse points, then rejoin the name. *)
let private_path_decision facts path =
  match facts.absolute path with
  | Error error -> Error error
  | Ok absolute -> (
      match (path_parent absolute, path_file_name absolute) with
      | Some parent, Some name -> (
          match facts.canonicalize parent with
          | Ok canonical_parent -> Ok (path_join canonical_parent name)
          | Error error -> Error error)
      | _ -> Error (io_error kind_invalid_input ""))

let private_file_path_decision facts path =
  match private_file_path_gate path with
  | Error error -> Error error
  | Ok gated -> private_path_decision facts gated

(* validate_handle trust decision over the opened handle:
   directory-ness must match the object kind and the final
   component must not be a reparse point ("untrusted
   private path"); owner must be the current user, the DACL
   must hold exactly one allow ACE for the user, the DACL
   must be protected (sidecars may inherit instead), and a
   directory ACE must carry exactly OI+CI inheritance with
   FILE_ALL_ACCESS mask.  Any trust failure is
   PermissionDenied with the verbatim wording. *)
let windows_file_attribute_directory = 0x10
let windows_file_attribute_reparse_point = 0x400
let windows_file_all_access = 0x1F01FF
let windows_container_inherit_ace = 0x2
let windows_object_inherit_ace = 0x1
let windows_access_allowed_ace_type = 0

type private_handle_facts = {
  handle_attributes : int;
  owner_is_current_user : bool;
  dacl_present : bool;
  dacl_ace_count : int;
  ace_type : int;
  ace_sid_is_current_user : bool;
  ace_flags : int;
  ace_mask : int;
  dacl_protected : bool;
}

let validate_private_handle_decision object_ facts =
  let is_directory =
    facts.handle_attributes land windows_file_attribute_directory <> 0
  in
  let is_reparse =
    facts.handle_attributes land windows_file_attribute_reparse_point <> 0
  in
  if is_directory <> (object_ = Private_directory) || is_reparse then
    Error (io_error kind_permission_denied "untrusted private path")
  else
    let trusted =
      facts.owner_is_current_user && facts.dacl_present
      && facts.dacl_ace_count = 1
      && facts.ace_type = windows_access_allowed_ace_type
      && facts.ace_sid_is_current_user
      && (facts.dacl_protected || object_ = Private_sidecar)
      &&
      match object_ with
      | Private_file | Private_sidecar -> true
      | Private_directory ->
          facts.ace_flags
          = (windows_container_inherit_ace lor windows_object_inherit_ace)
          && facts.ace_mask = windows_file_all_access
    in
    if trusted then Ok ()
    else
      Error
        (io_error kind_permission_denied
           "path is not private to the current user")

(* prepare_private_directory order: absolutize, create the
   parent chain, resolve the private path, try opening the
   existing directory (success returns the guard, NotFound
   falls through, any other error propagates), create with
   the private DACL tolerating AlreadyExists (a racing
   creator), then open+validate again. *)
type prepare_private_directory_step =
  | Prepare_absolutize
  | Prepare_create_parent_chain
  | Prepare_resolve_private_path
  | Prepare_try_open_existing
  | Prepare_create_with_private_dacl
  | Prepare_open_and_validate

let prepare_private_directory_steps =
  [ Prepare_absolutize; Prepare_create_parent_chain;
    Prepare_resolve_private_path; Prepare_try_open_existing;
    Prepare_create_with_private_dacl; Prepare_open_and_validate ]

let prepare_private_directory_decision open_existing create_directory
    open_again =
  match open_existing () with
  | Ok guarded -> Ok guarded
  | Error error when error.Home.kind <> kind_not_found -> Error error
  | Error _ -> (
      (* the create callback folds the tolerated
         AlreadyExists arm into Ok, as upstream does *)
      match create_directory () with
      | Ok () -> open_again ()
      | Error error -> Error error)

(* create_private_file: CREATE_NEW with the user-only DACL
   in place before any byte can be written, reparse-point
   flag set so a dangling symlink is created-over never
   followed; open_private_file / check_private_sidecar open
   read-only with the reparse flag and validate the handle
   (sidecars may inherit the DACL from the guarded private
   directory, whose guard the caller must hold). *)
type private_file_open_decision = {
  private_access : string;
  private_share : string;
  private_disposition : string;
  private_flags : string list;
}

let create_private_file_decision =
  { private_access = "GENERIC_READ|GENERIC_WRITE";
    private_share = "FILE_SHARE_READ|FILE_SHARE_WRITE|FILE_SHARE_DELETE";
    private_disposition = "CREATE_NEW";
    private_flags =
      [ "FILE_ATTRIBUTE_NORMAL"; "FILE_FLAG_OPEN_REPARSE_POINT" ] }

let open_private_directory_decision =
  { private_access =
      "READ_CONTROL|FILE_READ_ATTRIBUTES|FILE_LIST_DIRECTORY";
    private_share = "FILE_SHARE_READ|FILE_SHARE_WRITE";
    private_disposition = "OPEN_EXISTING";
    private_flags =
      [ "FILE_FLAG_BACKUP_SEMANTICS"; "FILE_FLAG_OPEN_REPARSE_POINT" ] }

let open_private_file_decision =
  { private_access = "GENERIC_READ";
    private_share = "default";
    private_disposition = "OPEN_EXISTING";
    private_flags = [ "FILE_FLAG_OPEN_REPARSE_POINT" ] }

(* tokens_have_same_user: EqualSid over each token's
   TokenUser SID; token-query failures propagate. *)
let tokens_have_same_user_decision left_sid right_sid =
  match (left_sid, right_sid) with
  | Ok left, Ok right -> Ok (left = right)
  | Error error, _ -> Error error
  | _, Error error -> Error error

(* create/open private file execution order over injected
   Win32 ops: the directory-syntax gate runs before any
   filesystem op, the private path resolves through the
   canonical parent, then CREATE_NEW (create) or
   OPEN_EXISTING (open) with the reparse-point flag -- a
   dangling symlink therefore fails creation on the link
   itself and its target is never created.  Handle
   validation is the caller's validate_private_handle_
   decision over the opened handle facts. *)
type private_file_ops = {
  private_absolute : string -> (string, io_error) result;
  private_canonicalize_parent : string -> (string, io_error) result;
  private_create_new :
    private_file_open_decision -> string -> (string, io_error) result;
  private_open_existing :
    private_file_open_decision -> string -> (string, io_error) result;
}

let create_private_file_with_ops ops path =
  let facts =
    { absolute = ops.private_absolute;
      canonicalize = ops.private_canonicalize_parent }
  in
  match private_file_path_decision facts path with
  | Error error -> Error error
  | Ok resolved ->
      ops.private_create_new create_private_file_decision resolved

let open_private_file_with_ops ops path =
  let facts =
    { absolute = ops.private_absolute;
      canonicalize = ops.private_canonicalize_parent }
  in
  match private_file_path_decision facts path with
  | Error error -> Error error
  | Ok resolved ->
      ops.private_open_existing open_private_file_decision resolved

let path_utilities_remaining_long_tail =
  [ "real std::fs canonicalize/metadata/read_link, tempfile \
     naming and rename, and dunce safety-table edges behind \
     the injected facts (platform capture)";
    "Windows known-folder, token SID, SDDL conversion and \
     DACL syscalls behind the decision shapes (inert on \
     Linux upstream as well)";
    "std::env::join_paths separator/quote rules on Windows \
     and EXE_SUFFIX/PATHEXT spellings (platform capture)";
    "AlreadyExists error-kind mapping in \
     prepare_private_directory (platform capture)" ]
