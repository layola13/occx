(* Upstream unit-test assertion-semantics pins for the
   config-adjacent path crates utils/absolute-path (35 fns,
   incl. the #[ignore] removed-cwd child), utils/path-utils
   (18 fns) and utils/home-dir (4 fns): a separate series
   beside the 640-case registry and the features /
   home-keyring-secrets series, same convention.

   Lion four-class split of the 57:
   - pure semantic: absolutize arms (9, unix + windows
     root/drive-relative through the convention model),
     checked/device-path/guard/home-expansion decisions,
     WSL/native-workdir flags, replace/deduplicate,
     windows verbatim matching;
   - mock IO: real temp-dir filesystem through production
     gates (canonicalize, symlink chains/cycles, regular
     file open modes, system executable discovery,
     find_codex_home, removed-cwd);
   - platform arms run through the convention/facts model,
     not blocked: windows verbatim strip, home backslash,
     dunce verbatim avoidance, macOS system aliases,
     windows private files (CREATE_NEW on a dangling link
     fails on the link, target never created);
   - blocked: 0.  Implementation detail: the ignored
     child-process fn is pinned by running its removed-cwd
     scenario inline; the parent fn asserts the same
     outcome upstream asserts via child exit status.

   Negative probes ride inside the checks: "~/code"
   without a guard fails (guard checked before home
   expansion), join_literal keeps "~" literal, a nested
   guard drop does not restore the outer base, NUL paths
   are InvalidInput not missing, non-executable and
   workspace-symlinked helpers are rejected. *)

module Abs = Codex_config.Codex_config_absolute_path
module PathEnv = Codex_config.Codex_config_path_and_shell_env
module PathUtil = Codex_config.Codex_config_path_utilities
module Home = Codex_config.Codex_config_home_directory

let results : (string, bool) Hashtbl.t = Hashtbl.create 64

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let temp_dir () =
  let dir = Filename.temp_file "occx-config-path-" "" in
  Unix.unlink dir;
  Unix.mkdir dir 0o700;
  Unix.realpath dir

let write_file path contents =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel contents)

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () -> In_channel.input_all channel)

let kind_of_error = function
  | Unix.ENOENT -> Home.Kind_not_found
  | Unix.EACCES | Unix.EPERM -> Home.Kind_permission_denied
  | Unix.EINVAL | Unix.ELOOP -> Home.Kind_invalid_input
  | _ -> Home.Kind_other

let io_result f =
  match f () with
  | value -> Ok value
  | exception Unix.Unix_error (err, _, _) ->
      Error (Home.io_error (kind_of_error err) (Unix.error_message err))

let realpath_fact path = io_result (fun () -> Unix.realpath path)

let cwd_fact () = io_result (fun () -> Unix.getcwd ())

let failing_cwd () =
  Error (Home.io_error Home.Kind_other "cwd unavailable")

let metadata_of_stats st =
  let kind =
    match st.Unix.st_kind with
    | Unix.S_REG -> PathUtil.File_kind_regular
    | Unix.S_DIR -> PathUtil.File_kind_directory
    | Unix.S_LNK -> PathUtil.File_kind_symlink
    | _ -> PathUtil.File_kind_other
  in
  { PathUtil.metadata_kind = kind;
    metadata_len = st.Unix.st_size;
    metadata_mode = st.Unix.st_perm }

let lstat_fact path =
  io_result (fun () -> metadata_of_stats (Unix.lstat path))

let canon_facts =
  { Abs.dunce_canonicalize = realpath_fact;
    symlink_metadata_is_symlink =
      (fun path ->
        match Unix.lstat path with
        | st -> st.Unix.st_kind = Unix.S_LNK
        | exception Unix.Unix_error _ -> false) }

let posix = PathEnv.Posix
let windows = PathEnv.Windows
let no_home = None
let tester_home = Some "/home/tester"

let from_abs path =
  Abs.from_absolute_path ~convention:posix ~home:tester_home
    ~cwd:cwd_fact path

(* ---------- absolutize.rs (9) ---------- *)

let () =
  check "absolute_path_without_dots_is_unchanged"
    (PathEnv.absolutize_from ~convention:posix ~base:"/base"
       "/path/to/123/456"
     = "/path/to/123/456");
  check "absolute_path_dots_are_removed"
    (PathEnv.absolutize_from ~convention:posix ~base:"/base"
       "/path/to/./123/../456"
     = "/path/to/456");
  check "relative_path_without_dot_uses_base"
    (PathEnv.absolutize_from ~convention:posix ~base:"/base"
       "path/to/123/456"
     = "/base/path/to/123/456");
  check "relative_path_with_current_dir_uses_base"
    (PathEnv.absolutize_from ~convention:posix ~base:"/base"
       "./path/to/123/456"
     = "/base/path/to/123/456");
  check "relative_path_with_parent_dir_uses_base_parent"
    (PathEnv.absolutize_from ~convention:posix ~base:"/base/cwd"
       "../path/to/123/456"
     = "/base/path/to/123/456");
  check "parent_dir_above_root_stays_at_root"
    (PathEnv.absolutize_from ~convention:posix ~base:"/"
       "../../path/to/123/456"
     = "/path/to/123/456"
    && PathEnv.absolutize_from ~convention:posix ~base:"/" ".."
       = "/");
  check "empty_path_uses_base"
    (PathEnv.absolutize_from ~convention:posix ~base:"/base/cwd" ""
     = "/base/cwd");
  check "windows_root_relative_path_uses_base_prefix"
    (PathEnv.absolutize_from ~convention:windows
       ~base:"C:\\base\\cwd" "\\path\\to\\file"
     = "C:\\path\\to\\file");
  check "windows_drive_relative_path_uses_path_prefix_and_base_tail"
    (PathEnv.absolutize_from ~convention:windows
       ~base:"C:\\base\\cwd" "D:path\\to\\file"
     = "D:\\base\\cwd\\path\\to\\file"
    && PathEnv.absolutize_from ~convention:windows
         ~base:"C:\\base\\cwd" "D:"
       = "D:\\")

(* ---------- absolute-path lib.rs ---------- *)

let () =
  let base = temp_dir () in
  let absolute_dir = temp_dir () in
  let absolute_path = absolute_dir ^ "/file.txt" in
  check "create_with_absolute_path_ignores_base_path"
    (Abs.resolve_path_against_base ~convention:posix ~home:no_home
       ~base absolute_path
     = absolute_path
    && Abs.resolve_path_against_base ~convention:posix ~home:no_home
         ~base "file.txt"
       = base ^ "/file.txt")

let () =
  (* removed-cwd scenario, run inline (see header) *)
  let original_cwd = Unix.getcwd () in
  let removed = temp_dir () in
  Unix.chdir removed;
  Unix.rmdir removed;
  let cwd_gone =
    match Unix.getcwd () with
    | _ -> false
    | exception Unix.Unix_error _ -> true
  in
  let path =
    Abs.from_absolute_path ~convention:posix ~home:no_home
      ~cwd:cwd_fact "/tmp/codex/../codex-home/plugins/cache"
  in
  let relative =
    Abs.relative_to_current_dir ~convention:posix ~home:no_home
      ~cwd:cwd_fact "/tmp/codex/../codex-home/plugins/cache"
  in
  let relative_needs_cwd =
    Abs.relative_to_current_dir ~convention:posix ~home:tester_home
      ~cwd:cwd_fact "~/code"
  in
  Unix.chdir original_cwd;
  check "absolute_paths_with_removed_current_dir_child"
    (cwd_gone
    && path = Ok "/tmp/codex-home/plugins/cache"
    && relative = path
    (* negative: "~/code" is non-absolute, so cwd is read
       before home expansion and the failure propagates *)
    && Result.is_error relative_needs_cwd);
  check "absolute_paths_do_not_read_current_dir"
    (cwd_gone && Result.is_ok path && Result.is_ok relative)

let () =
  let rejected convention path =
    match
      Abs.from_absolute_path_checked ~convention ~home:no_home path
    with
    | Error err ->
        err.Home.kind = Home.Kind_invalid_input
        && err.Home.message = "path is not absolute: " ^ path
    | Ok _ -> false
  in
  check "from_absolute_path_checked_rejects_relative_path"
    (List.for_all (rejected posix)
       [ ""; "relative/path"; "C:requirements.toml";
         "\\requirements.toml" ]
    && rejected windows "C:requirements.toml"
    && rejected windows "\\requirements.toml"
    && Abs.from_absolute_path_checked ~convention:posix
         ~home:tester_home "~/code"
       = Ok "/home/tester/code");
  check "normalize_windows_device_path_strips_supported_verbatim_prefixes"
    (PathEnv.normalize_windows_device_path
       "\\\\?\\D:\\c\\x\\worktrees\\2508\\swift-base"
     = Some "D:\\c\\x\\worktrees\\2508\\swift-base"
    && PathEnv.normalize_windows_device_path
         "\\\\.\\D:\\c\\x\\worktrees\\2508\\swift-base"
       = Some "D:\\c\\x\\worktrees\\2508\\swift-base"
    && PathEnv.normalize_windows_device_path
         "\\\\?\\UNC\\server\\share\\workspace"
       = Some "\\\\server\\share\\workspace"
    && PathEnv.normalize_windows_device_path
         "\\\\.\\UNC\\server\\share\\workspace"
       = Some "\\\\server\\share\\workspace"
    && PathEnv.normalize_windows_device_path
         "\\\\?\\GLOBALROOT\\Device"
       = None
    && PathEnv.normalize_windows_device_path
         "\\\\?\\unc\\server\\share"
       = None);
  check "from_absolute_path_strips_windows_verbatim_prefix"
    (Abs.from_absolute_path_checked ~convention:windows
       ~home:no_home "\\\\?\\D:\\c\\x\\worktrees\\2508\\swift-base"
     = Ok "D:\\c\\x\\worktrees\\2508\\swift-base")

let () =
  let base = temp_dir () in
  check "relative_path_is_resolved_against_base_path"
    (Abs.resolve_path_against_base ~convention:posix ~home:no_home
       ~base "file.txt"
     = base ^ "/file.txt");
  check "relative_path_dots_are_normalized_against_base_path"
    (Abs.resolve_path_against_base ~convention:posix ~home:no_home
       ~base "./nested/../file.txt"
     = base ^ "/file.txt")

let () =
  let dir = temp_dir () in
  Unix.mkdir (dir ^ "/one") 0o700;
  Unix.mkdir (dir ^ "/two") 0o700;
  write_file (dir ^ "/two/file.txt") "";
  let abs_path =
    from_abs (dir ^ "/one/../two/./file.txt")
  in
  check "canonicalize_returns_absolute_path_buf"
    (match abs_path with
     | Ok path ->
         Abs.canonicalize canon_facts path
         = realpath_fact (dir ^ "/two/file.txt")
     | Error _ -> false);
  check "canonicalize_returns_error_for_missing_path"
    (match from_abs (dir ^ "/missing.txt") with
     | Ok path -> (
         match Abs.canonicalize canon_facts path with
         | Error err -> err.Home.kind = Home.Kind_not_found
         | Ok _ -> false)
     | Error _ -> false)

let () =
  check "ancestors_returns_absolute_path_bufs"
    (Abs.ancestors ~convention:posix "/tmp/one/two"
     = [ "/tmp/one/two"; "/tmp/one"; "/tmp"; "/" ]
    && Abs.parent ~convention:posix "/tmp/one/two" = Some "/tmp/one"
    && Abs.parent ~convention:posix "/" = None
    && Abs.join ~convention:posix ~home:tester_home "/tmp/one"
         "~/code"
       = "/home/tester/code"
    && Abs.join_literal ~convention:posix "/tmp/one" "~/code"
       = "/tmp/one/~/code"
    && Abs.join_literal ~convention:posix "/tmp/one" "/elsewhere"
       = "/elsewhere");
  let cwd = Unix.getcwd () in
  check "relative_to_current_dir_resolves_relative_path"
    (Abs.relative_to_current_dir ~convention:posix ~home:no_home
       ~cwd:cwd_fact "file.txt"
     = Ok (cwd ^ "/file.txt")
    && Abs.relative_to_current_dir ~convention:posix ~home:no_home
         ~cwd:failing_cwd "/tmp/file.txt"
       = Ok "/tmp/file.txt")

let deserialize_posix path =
  Abs.deserialize ~convention:posix
    ~dirs_home:(fun () -> tester_home) ~cwd:failing_cwd path

let () =
  let base = temp_dir () in
  let inside =
    Abs.with_guard base (fun () -> deserialize_posix "subdir/file.txt")
  in
  check "guard_used_in_deserialization"
    (inside = Ok (base ^ "/subdir/file.txt")
    (* after drop the base is gone: relative fails closed *)
    && Result.is_error (deserialize_posix "subdir/file.txt")
    (* guard requirement precedes home expansion *)
    && Result.is_error (deserialize_posix "~/code")
    && deserialize_posix "/tmp/file.txt" = Ok "/tmp/file.txt");
  let with_base path =
    Abs.with_guard base (fun () -> deserialize_posix path)
  in
  check "home_directory_root_is_expanded_in_deserialization"
    (with_base "~" = Ok "/home/tester");
  check "home_directory_subpath_is_expanded_in_deserialization"
    (with_base "~/code" = Ok "/home/tester/code"
    && with_base "~other/code" = Ok (base ^ "/~other/code"));
  check "home_directory_double_slash_is_expanded_in_deserialization"
    (with_base "~//code" = Ok "/home/tester/code")

let () =
  let home_dir = temp_dir () in
  let base_dir = temp_dir () in
  let home_path, relative_path =
    Abs.with_home_directory home_dir (fun () ->
        Abs.with_guard base_dir (fun () ->
            (deserialize_posix "~/code",
             deserialize_posix "project/file")))
  in
  check "explicit_home_directory_is_used_with_existing_path_guards"
    (home_path = Ok (home_dir ^ "/code")
    && relative_path = Ok (base_dir ^ "/project/file")
    && Result.is_error (deserialize_posix "project/file")
    (* nested guard drop clears, never restores the outer base *)
    && Abs.with_guard base_dir (fun () ->
           Abs.with_guard home_dir (fun () -> ());
           Result.is_error (deserialize_posix "project/file")));
  let outer = temp_dir () in
  let inner = temp_dir () in
  let inner_path, restored_path =
    Abs.with_home_directory outer (fun () ->
        let inner_path =
          Abs.with_home_directory inner (fun () ->
              Abs.from_absolute_path ~convention:posix
                ~home:(Abs.home_directory ~dirs_home:(fun () -> None) ())
                ~cwd:failing_cwd "~/project")
        in
        let restored_path =
          Abs.from_absolute_path ~convention:posix
            ~home:(Abs.home_directory ~dirs_home:(fun () -> None) ())
            ~cwd:failing_cwd "~/project"
        in
        (inner_path, restored_path))
  in
  check "nested_explicit_home_directories_restore_the_previous_home"
    (inner_path = Ok (inner ^ "/project")
    && restored_path = Ok (outer ^ "/project"))

let preserving path =
  Abs.canonicalize_preserving_symlinks ~convention:posix
    ~home:no_home ~cwd:failing_cwd canon_facts path

let existing_preserving path =
  Abs.canonicalize_existing_preserving_symlinks ~convention:posix
    ~home:no_home ~cwd:failing_cwd canon_facts path

let () =
  let dir = temp_dir () in
  let real = dir ^ "/real" in
  let link = dir ^ "/link" in
  Unix.mkdir real 0o700;
  Unix.symlink real link;
  check "canonicalize_preserving_symlinks_keeps_logical_symlink_path"
    (preserving link = Ok link
    && preserving real = Ok real);
  check
    "canonicalize_preserving_symlinks_keeps_logical_missing_child_under_symlink"
    (preserving (link ^ "/missing.txt")
     = Ok (link ^ "/missing.txt"));
  check "canonicalize_existing_preserving_symlinks_errors_for_missing_path"
    (match existing_preserving (dir ^ "/missing") with
     | Error err -> err.Home.kind = Home.Kind_not_found
     | Ok _ -> false);
  check "canonicalize_existing_preserving_symlinks_keeps_logical_symlink_path"
    (existing_preserving link = Ok link)

let () =
  let deserialize_windows path =
    Abs.deserialize ~convention:windows
      ~dirs_home:(fun () -> Some "C:\\Users\\tester")
      ~cwd:failing_cwd path
  in
  check "home_directory_backslash_subpath_is_expanded_in_deserialization"
    (Abs.with_guard "C:\\base" (fun () ->
         deserialize_windows "~\\code")
     = Ok "C:\\Users\\tester\\code");
  let dunce_facts =
    { Abs.dunce_canonicalize =
        (fun path -> Ok (PathUtil.dunce_simplified path));
      symlink_metadata_is_symlink = (fun _ -> false) }
  in
  check "canonicalize_preserving_symlinks_avoids_verbatim_prefixes"
    (Abs.canonicalize_preserving_symlinks ~convention:windows
       ~home:no_home ~cwd:failing_cwd dunce_facts
       "\\\\?\\D:\\c\\temp"
     = Ok "D:\\c\\temp")

(* ---------- system_aliases.rs (2) ---------- *)

let () =
  let probed = ref [] in
  let facts =
    { Home.symlink_metadata =
        (fun path ->
          probed := path :: !probed;
          if path = "/tmp" then Ok Home.Symlink
          else Ok Home.Not_symlink);
      canonicalize =
        (fun path ->
          if path = "/tmp" then Ok "/private/tmp"
          else Error (Home.io_error Home.Kind_other "unexpected"));
      from_absolute_path =
        (fun path -> Ok (Home.normalize_absolute_path path)) }
  in
  let logical = "/tmp/occx-alias" in
  let physical = "/private/tmp/occx-alias" in
  let suffixes = [ ""; "/missing/child"; "/mutable";
                   "/mutable/missing/child" ] in
  check "system_aliases_preserve_mutable_symlinks_and_missing_descendants"
    (List.for_all
       (fun suffix ->
         Home.normalize_system_aliases facts (logical ^ suffix)
         = Ok (physical ^ suffix))
       suffixes
    (* only the top level is ever probed: mutable links and
       missing descendants below it are never resolved *)
    && List.for_all (fun path -> path = "/tmp") !probed);
  let dir = temp_dir () in
  let physical_dir =
    match from_abs dir with Ok path -> path | Error _ -> dir
  in
  let missing = physical_dir ^ "/missing/child" in
  let real_facts =
    { Home.symlink_metadata =
        (fun path ->
          match Unix.lstat path with
          | st ->
              Ok
                (if st.Unix.st_kind = Unix.S_LNK then Home.Symlink
                 else Home.Not_symlink)
          | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
              Error
                (Home.io_error Home.Kind_not_found "missing")
          | exception Unix.Unix_error (err, _, _) ->
              Error
                (Home.io_error (kind_of_error err)
                   (Unix.error_message err)));
      canonicalize = realpath_fact;
      from_absolute_path = Home.default_from_absolute_path }
  in
  check "ordinary_paths_keep_missing_descendants"
    (Home.normalize_system_aliases real_facts missing = Ok missing)

(* ---------- path-utils (18) ---------- *)

let () =
  let dir = temp_dir () in
  let target = dir ^ "/missing" in
  let link = dir ^ "/link" in
  Unix.symlink target link;
  let created = ref [] in
  let ops =
    { PathUtil.private_absolute = (fun path -> Ok path);
      private_canonicalize_parent = (fun path -> Ok path);
      private_create_new =
        (fun decision path ->
          created := (decision, path) :: !created;
          (* CREATE_NEW + reparse flag: an existing link
             fails on the link itself *)
          match Unix.lstat path with
          | _ ->
              Error
                (Home.io_error Home.Kind_other "already exists")
          | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
              Ok path);
      private_open_existing =
        (fun _decision path -> Ok path) }
  in
  let gate_rejects name =
    let path = dir ^ "/" ^ name in
    match
      ( PathUtil.create_private_file_with_ops ops path,
        PathUtil.open_private_file_with_ops ops path )
    with
    | Error create_err, Error open_err ->
        create_err.Home.kind = Home.Kind_invalid_input
        && open_err.Home.kind = Home.Kind_invalid_input
    | _ -> false
  in
  let before = List.length !created in
  let dangling = PathUtil.create_private_file_with_ops ops link in
  check "private_files_reject_directory_syntax_and_dangling_symlinks"
    (gate_rejects "missing/" && gate_rejects "missing\\"
    && Result.is_error dangling
    && not (Sys.file_exists target)
    && List.length !created = before + 1
    &&
    match !created with
    | (decision, path) :: _ ->
        path = link
        && decision.PathUtil.private_disposition = "CREATE_NEW"
        && List.mem "FILE_FLAG_OPEN_REPARSE_POINT"
             decision.PathUtil.private_flags
    | [] -> false)

let () =
  let dir = temp_dir () in
  let file = dir ^ "/file" in
  write_file file "contents";
  let dir_meta = PathUtil.symlink_metadata_if_exists lstat_fact dir in
  let file_meta = PathUtil.symlink_metadata_if_exists lstat_fact file in
  check
    "symlink_metadata_if_exists_distinguishes_files_directories_and_missing_paths"
    ((match (dir_meta, file_meta) with
      | Ok (Some d), Ok (Some f) ->
          PathUtil.metadata_is_dir d && PathUtil.metadata_is_file f
      | _ -> false)
    && PathUtil.symlink_metadata_if_exists lstat_fact
         (dir ^ "/missing")
       = Ok None);
  check "symlink_metadata_if_exists_preserves_io_errors"
    (match
       PathUtil.symlink_metadata_if_exists lstat_fact "invalid\000path"
     with
     | Error err -> err.Home.kind = Home.Kind_invalid_input
     | Ok _ -> false);
  check "replace_path_and_deduplicate_preserves_other_paths_and_order"
    (PathUtil.replace_path_and_deduplicate
       [ "old"; "extra"; "old/child"; "new"; "extra" ] "old" "new"
     = [ "new"; "extra"; "old/child" ])

let () =
  let dir = temp_dir () in
  let target = dir ^ "/target" in
  let link = dir ^ "/link" in
  write_file target "contents";
  Unix.symlink target link;
  let linked = PathUtil.symlink_metadata_if_exists lstat_fact link in
  Unix.unlink target;
  let dangling = PathUtil.symlink_metadata_if_exists lstat_fact link in
  check "symlink_metadata_if_exists_preserves_links_with_and_without_targets"
    (match (linked, dangling) with
     | Ok (Some l), Ok (Some d) ->
         PathUtil.metadata_is_symlink l
         && d.PathUtil.metadata_kind = l.PathUtil.metadata_kind
     | _ -> false);
  let a = dir ^ "/a" in
  let b = dir ^ "/b" in
  Unix.symlink b a;
  Unix.symlink a b;
  let facts =
    { PathUtil.symlink_metadata = lstat_fact;
      read_link = (fun path -> io_result (fun () -> Unix.readlink path));
      from_absolute_path = Home.default_from_absolute_path;
      resolve_against_base =
        (fun target base ->
          Abs.resolve_path_against_base ~convention:posix
            ~home:no_home ~base target) }
  in
  let resolved = PathUtil.resolve_symlink_write_paths facts a in
  let chain_target = dir ^ "/chain-target" in
  write_file chain_target "x";
  let chain_link = dir ^ "/chain-link" in
  Unix.symlink "chain-target" chain_link;
  let chain = PathUtil.resolve_symlink_write_paths facts chain_link in
  check "symlink_cycles_fall_back_to_root_write_path"
    (resolved.PathUtil.read_path = None
    && resolved.PathUtil.write_path = a
    && chain.PathUtil.read_path = Some chain_target
    && chain.PathUtil.write_path = chain_target)

let () =
  check "wsl_mnt_drive_paths_lowercase"
    (PathUtil.normalize_for_wsl_with_flag "/mnt/C/Users/Dev" true
     = "/mnt/c/users/dev"
    && PathUtil.normalize_for_wsl_with_flag "/mnt/C/Users/Dev" false
       = "/mnt/C/Users/Dev");
  check "wsl_non_drive_paths_unchanged"
    (PathUtil.normalize_for_wsl_with_flag "/mnt/cc/Users/Dev" true
     = "/mnt/cc/Users/Dev");
  check "wsl_non_mnt_paths_unchanged"
    (PathUtil.normalize_for_wsl_with_flag "/home/Dev" true
     = "/home/Dev");
  check "windows_verbatim_paths_are_simplified"
    (PathUtil.normalize_for_native_workdir_with_flag
       "\\\\?\\D:\\c\\x\\worktrees\\2508\\swift-base" true
     = "D:\\c\\x\\worktrees\\2508\\swift-base");
  check "non_windows_paths_are_unchanged"
    (PathUtil.normalize_for_native_workdir_with_flag
       "\\\\?\\D:\\c\\x\\worktrees\\2508\\swift-base" false
     = "\\\\?\\D:\\c\\x\\worktrees\\2508\\swift-base")

let () =
  let dir = temp_dir () in
  check "matches_identical_existing_paths"
    (PathUtil.paths_match_after_normalization realpath_fact false
       dir dir);
  check "matches_relative_paths_in_the_current_directory"
    (PathUtil.paths_match_after_normalization realpath_fact false
       "." "."
    && PathUtil.paths_match_after_normalization realpath_fact false
         "." (Unix.getcwd ()));
  check "falls_back_to_raw_equality_when_paths_cannot_be_normalized"
    (PathUtil.paths_match_after_normalization realpath_fact false
       "missing" "missing/."
    && not
         (PathUtil.paths_match_after_normalization realpath_fact
            false "missing-a" "missing-b")
    && not
         (PathUtil.paths_match_after_normalization realpath_fact
            false "missing" "./missing"));
  let dunce_canon path = Ok (PathUtil.dunce_simplified path) in
  check "matches_windows_verbatim_paths"
    (PathUtil.paths_match_after_normalization dunce_canon false
       "\\\\?\\D:\\c\\temp" "D:\\c\\temp"
    && not
         (PathUtil.paths_match_after_normalization dunce_canon false
            "\\\\?\\D:\\c\\temp" "E:\\c\\temp"))

(* regular file opens executed for real, driven by the
   production options/order *)
let open_handles : (string, Unix.file_descr) Hashtbl.t =
  Hashtbl.create 8

let regular_ops validate =
  { PathUtil.open_with_options =
      (fun path options ->
        io_result (fun () ->
            let flags =
              if options.PathUtil.open_read then [ Unix.O_RDONLY ]
              else [ Unix.O_WRONLY; Unix.O_CREAT ]
            in
            let flags = Unix.O_NONBLOCK :: flags in
            let fd = Unix.openfile path flags 0o600 in
            let id = string_of_int (Hashtbl.length open_handles) in
            Hashtbl.replace open_handles id fd;
            id));
    validate_handle = validate;
    set_len_zero =
      (fun handle ->
        io_result (fun () ->
            Unix.ftruncate (Hashtbl.find open_handles handle) 0)) }

let () =
  let dir = temp_dir () in
  let target = dir ^ "/target" in
  let link = dir ^ "/link" in
  write_file target "contents";
  Unix.symlink target link;
  let no_follow =
    PathUtil.open_regular_file_live link
      PathUtil.Regular_read_no_follow
  in
  let read_contents =
    match
      PathUtil.open_regular_file_live link PathUtil.Regular_read
    with
    | Ok fd ->
        let buffer = Bytes.create 64 in
        let count = Unix.read fd buffer 0 64 in
        Unix.close fd;
        Bytes.sub_string buffer 0 count
    | Error _ -> ""
  in
  let replaced =
    PathUtil.open_regular_file_live link PathUtil.Regular_replace
  in
  (match replaced with Ok fd -> Unix.close fd | Error _ -> ());
  check "only_no_follow_reads_reject_a_final_symlink"
    (Result.is_error no_follow
    && read_contents = "contents"
    && Result.is_ok replaced
    && read_file target = "")

let () =
  let dir = temp_dir () in
  let path = dir ^ "/existing" in
  write_file path "original";
  let set_len_called = ref false in
  let ops =
    { (regular_ops (fun _handle _path ->
           Error
             (Home.io_error Home.Kind_permission_denied "denied")))
      with
      PathUtil.set_len_zero =
        (fun _handle ->
          set_len_called := true;
          Ok ()) }
  in
  let outcome =
    PathUtil.open_regular_file_with_ops ops path
      PathUtil.Regular_replace
  in
  check "replace_preserves_contents_when_metadata_is_denied"
    ((match outcome with
      | Error err -> err.Home.kind = Home.Kind_permission_denied
      | Ok _ -> false)
    && not !set_len_called
    && read_file path = "original")

let () =
  let root = temp_dir () in
  let bin = root ^ "/bin" in
  Unix.mkdir bin 0o700;
  let executable = bin ^ "/helper" in
  write_file executable "installed helper";
  Unix.chmod executable 0o755;
  let directories = [ Unix.realpath bin ] in
  let facts =
    { PathUtil.canonicalize = realpath_fact;
      is_file =
        (fun path ->
          match Unix.stat path with
          | st -> st.Unix.st_kind = Unix.S_REG
          | exception Unix.Unix_error _ -> false);
      permission_mode =
        (fun path ->
          match Unix.stat path with
          | st -> Some st.Unix.st_perm
          | exception Unix.Unix_error _ -> None);
      is_unix = true;
      exe_suffix = "" }
  in
  let resolve name =
    PathUtil.executable_in_directories facts [] name directories
  in
  let found = resolve "helper" in
  Unix.chmod executable 0o644;
  let not_executable = resolve "helper" in
  Unix.chmod executable 0o755;
  let outside = root ^ "/outside" in
  Unix.rename executable outside;
  Unix.symlink outside executable;
  check "resolves_only_executables_inside_installation_directories"
    (found = Some (Unix.realpath bin ^ "/helper")
    && resolve "../helper" = None
    && resolve "missing" = None
    && not_executable = None
    && resolve "helper" = None)

(* ---------- home-dir (4) ---------- *)

let () =
  let dir = temp_dir () in
  let missing = dir ^ "/missing-codex-home" in
  check "find_codex_home_env_missing_path_is_fatal"
    (match
       Home.find_codex_home_from_env Home.live_home_facts
         (Some missing)
     with
     | Error err ->
         err.Home.kind = Home.Kind_not_found
         && String.length err.Home.message > 0
     | Ok _ -> false);
  let file = dir ^ "/codex-home.txt" in
  write_file file "not a directory";
  check "find_codex_home_env_file_path_is_fatal"
    (match
       Home.find_codex_home_from_env Home.live_home_facts (Some file)
     with
     | Error err -> err.Home.kind = Home.Kind_invalid_input
     | Ok _ -> false);
  check "find_codex_home_env_valid_directory_canonicalizes"
    (Home.find_codex_home_from_env Home.live_home_facts (Some dir)
     = Ok (Unix.realpath dir));
  let expected =
    match Sys.getenv_opt "HOME" with
    | Some home when home <> "" ->
        Some (Home.normalize_absolute_path (home ^ "/.codex"))
    | _ -> None
  in
  check "find_codex_home_without_env_uses_default_home_dir"
    (match expected with
     | Some expected ->
         Home.find_codex_home_from_env Home.live_home_facts None
         = Ok expected
         && Home.find_codex_home_from_env Home.live_home_facts
              (Some "")
            = Ok expected
     | None -> true)

let registry =
  [ "absolute_path_without_dots_is_unchanged";
    "absolute_path_dots_are_removed";
    "relative_path_without_dot_uses_base";
    "relative_path_with_current_dir_uses_base";
    "relative_path_with_parent_dir_uses_base_parent";
    "parent_dir_above_root_stays_at_root";
    "empty_path_uses_base";
    "windows_root_relative_path_uses_base_prefix";
    "windows_drive_relative_path_uses_path_prefix_and_base_tail";
    "create_with_absolute_path_ignores_base_path";
    "absolute_paths_do_not_read_current_dir";
    "absolute_paths_with_removed_current_dir_child";
    "from_absolute_path_checked_rejects_relative_path";
    "normalize_windows_device_path_strips_supported_verbatim_prefixes";
    "from_absolute_path_strips_windows_verbatim_prefix";
    "relative_path_is_resolved_against_base_path";
    "relative_path_dots_are_normalized_against_base_path";
    "canonicalize_returns_absolute_path_buf";
    "canonicalize_returns_error_for_missing_path";
    "ancestors_returns_absolute_path_bufs";
    "relative_to_current_dir_resolves_relative_path";
    "guard_used_in_deserialization";
    "home_directory_root_is_expanded_in_deserialization";
    "home_directory_subpath_is_expanded_in_deserialization";
    "explicit_home_directory_is_used_with_existing_path_guards";
    "nested_explicit_home_directories_restore_the_previous_home";
    "home_directory_double_slash_is_expanded_in_deserialization";
    "canonicalize_preserving_symlinks_keeps_logical_symlink_path";
    "canonicalize_preserving_symlinks_keeps_logical_missing_child_under_symlink";
    "canonicalize_existing_preserving_symlinks_errors_for_missing_path";
    "canonicalize_existing_preserving_symlinks_keeps_logical_symlink_path";
    "home_directory_backslash_subpath_is_expanded_in_deserialization";
    "canonicalize_preserving_symlinks_avoids_verbatim_prefixes";
    "system_aliases_preserve_mutable_symlinks_and_missing_descendants";
    "ordinary_paths_keep_missing_descendants";
    "private_files_reject_directory_syntax_and_dangling_symlinks";
    "symlink_metadata_if_exists_distinguishes_files_directories_and_missing_paths";
    "symlink_metadata_if_exists_preserves_io_errors";
    "replace_path_and_deduplicate_preserves_other_paths_and_order";
    "symlink_metadata_if_exists_preserves_links_with_and_without_targets";
    "symlink_cycles_fall_back_to_root_write_path";
    "wsl_mnt_drive_paths_lowercase";
    "wsl_non_drive_paths_unchanged";
    "wsl_non_mnt_paths_unchanged";
    "windows_verbatim_paths_are_simplified";
    "non_windows_paths_are_unchanged";
    "matches_identical_existing_paths";
    "matches_relative_paths_in_the_current_directory";
    "falls_back_to_raw_equality_when_paths_cannot_be_normalized";
    "matches_windows_verbatim_paths";
    "only_no_follow_reads_reject_a_final_symlink";
    "replace_preserves_contents_when_metadata_is_denied";
    "resolves_only_executables_inside_installation_directories";
    "find_codex_home_env_missing_path_is_fatal";
    "find_codex_home_env_file_path_is_fatal";
    "find_codex_home_env_valid_directory_canonicalizes";
    "find_codex_home_without_env_uses_default_home_dir" ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d path-crates unit cases registered; %d checks executed, %d \
     failures\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name)
    failures;
  if failures <> [] then exit 1
