(* arg0 dispatch: one binary, several helper identities.

   Upstream: codex-rs/arg0/src/lib.rs (arg0_dispatch /
   arg0_dispatch_or_else / prepare_aliases_in_home / janitor_cleanup /
   load_dotenv set_filtered), arg0/src/linux_startup_env.rs
   (scrub_value), arg0/src/janitor_tests.rs.

   Constants copied from their defining crates:
   - CODEX_LINUX_SANDBOX_ARG0 .... sandboxing/src/linux.rs
   - CODEX_CORE_APPLY_PATCH_ARG1 . apply-patch/src/lib.rs
   - CODEX_ARG0_EXEC_HELPER_ARG1 . exec-server/src/arg0_exec_helper.rs
   - CODEX_FS_HELPER_ARG1 ........ exec-server/src/fs_helper.rs
   - CODEX_WINDOWS_MXC_ARG1 ...... mxc-sandbox/src/lib.rs
   - CODEX_WINDOWS_SANDBOX_ARG1 .. windows-sandbox-rs/src/wrapper.rs

   Reuse note (ococ): ococ has no arg0-multicall dispatch (its helpers
   are separate binaries: sqrequest, mini); nothing to reuse, and the
   names/semantics here are codex's, so this is a fresh transcription
   of the pure decision logic.  Process-spawning side effects (running
   the linux sandbox / apply_patch / fs helper mains, symlink creation,
   flock) belong to the integrator/bin wiring; this module returns the
   dispatch decision and the path/env computations verbatim.

   Execution layer at the bottom of this module: run_dispatch drives
   the helper mains supplied by the integrator (sandbox/tools/
   appserver tracks own those bodies), the in-place environ scrub is
   codex_arg0_stubs.c (linux_startup_env.rs byte rule), dotenv
   loading, alias preparation and janitor cleanup are real. *)

let terminal_resume_token_env = "OSC7577_TOKEN"
let legacy_resume_token_env = "PROGRAM_RESUME_TOKEN"
let apply_patch_arg0 = "apply_patch"
let misspelled_apply_patch_arg0 = "applypatch"
let lock_filename = ".lock"
let codex_linux_sandbox_arg0 = "codex-linux-sandbox"
let codex_core_apply_patch_arg1 = "--codex-run-as-apply-patch"
let codex_arg0_exec_helper_arg1 = "--codex-run-as-arg0-exec-helper"
let codex_fs_helper_arg1 = "--codex-run-as-fs-helper"
let codex_windows_mxc_arg1 = "--__codex-windows-mxc"
let codex_windows_sandbox_arg1 = "--run-as-windows-sandbox"
let illegal_env_var_prefix = "CODEX_"

(* Arg0DispatchPaths (arg0/src/lib.rs).  main_execve_wrapper_exe is
   always absent upstream, retained for retired-wrapper clients. *)
type dispatch_paths = {
  codex_self_exe : string option;
  codex_linux_sandbox_exe : string option;
  main_execve_wrapper_exe : string option;
}

let empty_dispatch_paths =
  {
    codex_self_exe = None;
    codex_linux_sandbox_exe = None;
    main_execve_wrapper_exe = None;
  }

type dispatch =
  | Linux_sandbox (* exe_name = codex-linux-sandbox, or inner-exe-fd *)
  | Apply_patch_main (* exe_name = apply_patch | applypatch *)
  | Windows_mxc (* argv1 = --__codex-windows-mxc *)
  | Arg0_exec_helper (* argv1, unix only upstream *)
  | Fs_helper (* argv1 = --codex-run-as-fs-helper *)
  | Windows_sandbox_wrapper (* argv1, windows only upstream *)
  | Apply_patch_arg1 of string option (* argv1 + optional PATCH arg *)
  | Main (* fall through to the real CLI *)

let exe_name_of argv0 =
  match String.rindex_opt argv0 '/' with
  | Some i -> String.sub argv0 (i + 1) (String.length argv0 - i - 1)
  | None -> argv0

let dirname_of path =
  match String.rindex_opt path '/' with
  | Some 0 -> "/"
  | Some i -> String.sub path 0 i
  | None -> ""

(* arg0_dispatch decision order, verbatim: inner-exe-fd marker (Linux,
   older bwrap cannot override argv[0]) before exe_name checks, then
   argv1 helper markers in upstream order. *)
let decide ~argv0 ~args =
  let exe_name = exe_name_of argv0 in
  let inner_exe_fd =
    dirname_of argv0 = "/proc/self/fd"
    &&
    let marker = "--inner-exe-fd=" ^ exe_name in
    let rec scan = function
      | [] -> false
      | "--" :: _ -> false
      | a :: rest -> a = marker || scan rest
    in
    scan args
  in
  if inner_exe_fd then Linux_sandbox
  else if exe_name = codex_linux_sandbox_arg0 then Linux_sandbox
  else if exe_name = apply_patch_arg0 || exe_name = misspelled_apply_patch_arg0
  then Apply_patch_main
  else
    match args with
    | argv1 :: rest ->
        if argv1 = codex_windows_mxc_arg1 then Windows_mxc
        else if argv1 = codex_arg0_exec_helper_arg1 then Arg0_exec_helper
        else if argv1 = codex_fs_helper_arg1 then Fs_helper
        else if argv1 = codex_windows_sandbox_arg1 then Windows_sandbox_wrapper
        else if argv1 = codex_core_apply_patch_arg1 then
          Apply_patch_arg1 (match rest with p :: _ -> Some p | [] -> None)
        else Main
    | [] -> Main

(* Error wording when --codex-run-as-apply-patch lacks its PATCH. *)
let apply_patch_arg1_missing_error =
  "Error: " ^ codex_core_apply_patch_arg1
  ^ " requires a UTF-8 PATCH argument."

(* load_dotenv / set_filtered: ~/.codex/.env may not create or modify
   CODEX_* variables (case-insensitive) nor the resume-token vars. *)
let dotenv_key_allowed key =
  let upper = String.uppercase_ascii key in
  let starts prefix =
    String.length upper >= String.length prefix
    && String.sub upper 0 (String.length prefix) = prefix
  in
  (not (starts illegal_env_var_prefix))
  && upper <> terminal_resume_token_env
  && upper <> legacy_resume_token_env

(* linux_startup_env::scrub_value byte rule: overwrite the value bytes
   of every "KEY=..." environ entry with '*', preserving delimiters.
   Pure form over entry strings; the in-place version is
   scrub_and_unset (codex_arg0_stubs.c) at the bottom. *)
let scrub_entry ~key entry =
  let prefix = key ^ "=" in
  if
    String.length entry >= String.length prefix
    && String.sub entry 0 (String.length prefix) = prefix
  then
    prefix
    ^ String.make (String.length entry - String.length prefix) '*'
  else entry

let scrub_keys = [ terminal_resume_token_env; legacy_resume_token_env ]

(* prepare_aliases_in_home layout: $CODEX_HOME/tmp/arg0-<os>/codex-arg0*
   (0700 on unix), .lock inside, alias symlinks apply_patch /
   applypatch (+ codex-linux-sandbox on Linux). *)
let alias_temp_root ~codex_home ~os = codex_home ^ "/tmp/arg0-" ^ os

let alias_names ~os =
  [ apply_patch_arg0; misspelled_apply_patch_arg0 ]
  @ if os = "linux" then [ codex_linux_sandbox_arg0 ] else []

(* validate_codex_home_for_aliases (release builds). *)
let validate_codex_home_for_aliases ~codex_home ~temp_root =
  let under =
    codex_home = temp_root
    || (String.length codex_home > String.length temp_root
       && String.sub codex_home 0 (String.length temp_root + 1)
          = temp_root ^ "/")
  in
  if under then
    Error
      ( `Invalid_input,
        Printf.sprintf
         "Cannot create Codex helper binaries because CODEX_HOME resolves \
          to %S under the system temporary directory %S. Set CODEX_HOME to \
          an existing writable directory outside the system temporary \
          directory."
           codex_home temp_root )
  else Ok ()

(* path_env_with_entry: prepend, ':' separator on unix. *)
let path_env_with_entry ~entry existing =
  match existing with None -> entry | Some p -> entry ^ ":" ^ p

(* path_env_with_package_path_dir: the install context's
   package codex-path dir prepended to PATH, when present. *)
let path_env_with_package_path_dir ~package_path_dir existing =
  match package_path_dir with
  | None -> None
  | Some dir -> Some (path_env_with_entry ~entry:dir existing)

(* prepare_path_env_var_with_aliases warning wording. *)
let aliases_warning err =
  "WARNING: proceeding, even though we could not create PATH aliases: " ^ err

let janitor_warning err =
  "WARNING: failed to clean up stale arg0 temp dirs: " ^ err

(* janitor_cleanup decision (janitor_tests.rs): a per-session dir is
   stale iff its .lock can be exclusively locked (owner exited);
   locked dirs and non-dirs are kept.  [try_lock] is injected so the
   integrator supplies flock; returns dirs to remove. *)
let janitor_stale_dirs ~try_lock entries =
  List.filter_map
    (fun (name, is_dir) ->
      if is_dir && try_lock (name ^ "/" ^ lock_filename) then Some name
      else None)
    entries

(* linux_sandbox_exe_path fallback: alias path, else current exe. *)
let linux_sandbox_exe_path paths ~current_exe =
  match paths.codex_linux_sandbox_exe with
  | Some p -> Some p
  | None -> current_exe

(* ---- execution layer: helper-main dispatch, environ scrub,
   dotenv, alias preparation, janitor (arg0/src/lib.rs +
   linux_startup_env.rs).  Helper mains themselves live in the
   sandbox/tools/appserver tracks; the integrator supplies them as
   [handlers], this module owns the dispatch order, exit codes and
   filesystem/env effects transcribed from upstream. ---- *)

external scrub_and_unset : string -> unit = "codex_arg0_scrub_and_unset"

(* File::try_lock: flock LOCK_EX|LOCK_NB (codex_arg0_stubs.c);
   false only on would-block, other failures raise Unix_error. *)
external try_lock_exclusive : Unix.file_descr -> bool
  = "codex_arg0_try_lock_exclusive"

(* arg0_dispatch prologue: scrub + remove both resume-token vars
   before any helper starts (single-threaded startup invariant). *)
let scrub_resume_tokens () = List.iter scrub_and_unset scrub_keys

type helper_handlers = {
  linux_sandbox_main : unit -> int; (* never returns upstream *)
  apply_patch_main : unit -> int; (* argv0 form *)
  windows_mxc_main : unit -> int;
  arg0_exec_helper_main : unit -> int;
  fs_helper_main : unit -> int;
  windows_sandbox_wrapper_main : unit -> int;
  (* --codex-run-as-apply-patch PATCH: Ok () -> 0, Error _ -> 1;
     missing PATCH prints apply_patch_arg1_missing_error, exit 1. *)
  apply_patch_arg : string -> (unit, string) result;
}

type dispatch_outcome =
  | Helper_exited of int
  | Main_continue (* fall through to the real CLI *)

(* arg0_dispatch decision + execution, upstream order.  [os] gates the
   cfg'd arms: arg0 exec helper is unix-only, the windows sandbox
   wrapper windows-only; on other platforms those argv1 markers fall
   through to Main exactly as upstream cfg removal does. *)
let run_dispatch ~os ~argv0 ~args handlers =
  scrub_resume_tokens ();
  match decide ~argv0 ~args with
  | Linux_sandbox -> Helper_exited (handlers.linux_sandbox_main ())
  | Apply_patch_main -> Helper_exited (handlers.apply_patch_main ())
  | Windows_mxc -> Helper_exited (handlers.windows_mxc_main ())
  | Arg0_exec_helper ->
      if os = "windows" then Main_continue
      else Helper_exited (handlers.arg0_exec_helper_main ())
  | Fs_helper -> Helper_exited (handlers.fs_helper_main ())
  | Windows_sandbox_wrapper ->
      if os = "windows" then
        Helper_exited (handlers.windows_sandbox_wrapper_main ())
      else Main_continue
  | Apply_patch_arg1 (Some patch) -> (
      match handlers.apply_patch_arg patch with
      | Ok () -> Helper_exited 0
      | Error _ -> Helper_exited 1)
  | Apply_patch_arg1 None ->
      prerr_endline apply_patch_arg1_missing_error;
      Helper_exited 1
  | Main -> Main_continue

(* load_dotenv / set_filtered: parse $CODEX_HOME/.env (dotenvy line
   shape: KEY=VALUE, optional export prefix, quotes, # comments) and
   set only allowed keys.  Missing file / unreadable lines are
   skipped, as upstream. *)
let parse_dotenv_line line =
  let line = String.trim line in
  if line = "" || line.[0] = '#' then None
  else
    let line =
      if
        String.length line > 7 && String.sub line 0 7 = "export "
      then String.trim (String.sub line 7 (String.length line - 7))
      else line
    in
    match String.index_opt line '=' with
    | None -> None
    | Some i ->
        let key = String.trim (String.sub line 0 i) in
        let raw =
          String.trim
            (String.sub line (i + 1) (String.length line - i - 1))
        in
        let value =
          let n = String.length raw in
          if
            n >= 2
            && ((raw.[0] = '"' && raw.[n - 1] = '"')
               || (raw.[0] = '\'' && raw.[n - 1] = '\''))
          then String.sub raw 1 (n - 2)
          else
            (* unquoted: trailing comment starts at " #" *)
            let rec cut j =
              if j + 1 >= n then raw
              else if raw.[j] = ' ' && raw.[j + 1] = '#' then
                String.trim (String.sub raw 0 j)
              else cut (j + 1)
            in
            cut 0
        in
        if key = "" then None else Some (key, value)

let load_dotenv ~codex_home =
  let path = codex_home ^ "/.env" in
  if Sys.file_exists path && not (Sys.is_directory path) then
    try
      let ic = open_in path in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () ->
          let rec loop () =
            match input_line ic with
            | line ->
                (match parse_dotenv_line line with
                | Some (key, value) when dotenv_key_allowed key ->
                    Unix.putenv key value
                | _ -> ());
                loop ()
            | exception End_of_file -> ()
          in
          loop ())
    with Sys_error _ -> ()

(* ---- alias preparation / janitor (prepare_aliases_in_home,
   janitor_cleanup, try_lock_dir) ---- *)

type alias_guard = {
  alias_dir : string;
  lock_fd : Unix.file_descr;
  guard_paths : dispatch_paths;
  updated_path_env : string;
}

let mkdir_all dir =
  let rec go path =
    if path = "" || path = "/" || Sys.file_exists path then ()
    else (
      go (dirname_of path);
      try Unix.mkdir path 0o777 with Unix.Unix_error (Unix.EEXIST, _, _) -> ())
  in
  go dir

let remove_tree path =
  let rec go p =
    match Unix.lstat p with
    | { Unix.st_kind = Unix.S_DIR; _ } ->
        Array.iter
          (fun name -> go (p ^ "/" ^ name))
          (Sys.readdir p);
        Unix.rmdir p
    | _ -> Unix.unlink p
    | exception Unix.Unix_error (Unix.ENOENT, _, _) -> ()
  in
  go path

(* try_lock_dir: open .lock read/write (no create); missing lock file
   means the dir is not a live session dir -> keep.  Returns the fd
   holding the exclusive lock when acquired. *)
let try_lock_dir dir =
  let lock_path = dir ^ "/" ^ lock_filename in
  match Unix.openfile lock_path [ Unix.O_RDWR ] 0 with
  | fd -> (
      match try_lock_exclusive fd with
      | true -> Some fd
      | false ->
          Unix.close fd;
          None
      | exception exn ->
          Unix.close fd;
          raise exn)
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> None

(* janitor_cleanup core (janitor_cleanup + try_lock_dir upstream):
   remove stale per-session dirs under temp_root.  A dir is stale
   only when its .lock can be exclusively locked; missing/held/
   still-initializing locks keep the dir.  First error wins, but
   cleanup keeps going after a lock or removal error on one entry;
   NotFound races (another process removed the entry after it was
   listed, or temp_root itself is gone) are ignored, every other
   read_dir error propagates.  [acquire_lock] and [remove_stale]
   are the platform arms: unix renames while locked then deletes,
   windows closes the handle then remove_dir_all.  remove_stale
   owns closing the lock fd. *)
type lock_acquisition =
  | Lock_acquired of Unix.file_descr
  | Lock_unavailable (* missing, held, or owner still initializing *)

type janitor_error = { janitor_message : string; janitor_not_found : bool }

let janitor_error_of_unix = function
  | Unix.Unix_error (Unix.ENOENT, _, _) ->
      { janitor_message = Unix.error_message Unix.ENOENT;
        janitor_not_found = true }
  | Unix.Unix_error (err, _, _) ->
      { janitor_message = Unix.error_message err; janitor_not_found = false }
  | exn -> { janitor_message = Printexc.to_string exn; janitor_not_found = false }

let janitor_cleanup_with ~acquire_lock ~remove_stale ~temp_root =
  match Unix.opendir temp_root with
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok ()
  | exception exn -> Error (janitor_error_of_unix exn).janitor_message
  | dir ->
      let names = ref [] in
      (try
         while true do
           let name = Unix.readdir dir in
           if name <> "." && name <> ".." then names := name :: !names
         done
       with End_of_file -> ());
      Unix.closedir dir;
      let first_error = ref None in
      let record err =
        if (not err.janitor_not_found) && !first_error = None then
          first_error := Some err.janitor_message
      in
      List.iter
        (fun name ->
          let path = temp_root ^ "/" ^ name in
          try
            (* DirEntry::file_type does not follow symlinks. *)
            match (Unix.lstat path).Unix.st_kind with
            | Unix.S_DIR -> (
                match acquire_lock path with
                | Error err -> record err
                | Ok Lock_unavailable -> ()
                | Ok (Lock_acquired fd) -> (
                    match remove_stale path fd with
                    | Ok () -> ()
                    | Error err -> record err))
            | _ -> ()
          with exn -> record (janitor_error_of_unix exn))
        !names;
      (match !first_error with None -> Ok () | Some e -> Error e)

(* janitor_cleanup, unix arm: rename while locked so initializers
   cannot publish at the old path, then close the lock before
   deletion to avoid NFS silly rename. *)
let janitor_cleanup ~temp_root =
  janitor_cleanup_with ~temp_root
    ~acquire_lock:(fun path ->
      try
        Ok
          (match try_lock_dir path with
          | Some fd -> Lock_acquired fd
          | None -> Lock_unavailable)
      with exn -> Error (janitor_error_of_unix exn))
    ~remove_stale:(fun path fd ->
      try
        let name = Filename.basename path in
        let retired =
          temp_root ^ "/.retired-" ^ string_of_int (Unix.getpid ()) ^ "-"
          ^ name
        in
        Unix.rename path retired;
        Unix.close fd;
        remove_tree retired;
        Ok ()
      with exn ->
        (try Unix.close fd with Unix.Unix_error _ -> ());
        Error (janitor_error_of_unix exn))

(* Windows arm of try_lock_dir: the lock file is opened with
   share_mode(0), so an owner that has merely opened .lock (not
   yet locked it) makes the janitor's open fail with
   ERROR_SHARING_VIOLATION; that dir is initializing and must be
   skipped, never deleted and never an error.  A missing lock
   file (ERROR_FILE_NOT_FOUND) likewise keeps the dir.  Any other
   open error, and any try_lock error other than WouldBlock,
   propagates.  [open_lock_exclusive] is the classified platform
   seam (share_mode(0) open); the classification and the whole
   cleanup flow above it are production logic. *)
let windows_error_sharing_violation = 32
let windows_error_file_not_found = 2

type windows_lock_open =
  | Windows_lock_opened of Unix.file_descr
  | Windows_lock_open_failed of int (* raw OS error *)

let janitor_cleanup_windows_with ~open_lock_exclusive ~try_lock
    ~remove_dir_all ~temp_root =
  janitor_cleanup_with ~temp_root
    ~acquire_lock:(fun path ->
      match open_lock_exclusive (path ^ "/" ^ lock_filename) with
      | Windows_lock_open_failed code
        when code = windows_error_sharing_violation
             || code = windows_error_file_not_found ->
          Ok Lock_unavailable
      | Windows_lock_open_failed code ->
          Error
            {
              janitor_message =
                Printf.sprintf "failed to open lock file (os error %d)" code;
              janitor_not_found = false;
            }
      | Windows_lock_opened fd -> (
          match try_lock fd with
          | Ok true -> Ok (Lock_acquired fd)
          | Ok false ->
              Unix.close fd;
              Ok Lock_unavailable
          | Error err ->
              Unix.close fd;
              Error err))
    ~remove_stale:(fun path fd ->
      (* No initializer had this lock file open, and new sessions
         create their own directory.  Close the handle so Windows
         can delete it, then remove_dir_all. *)
      Unix.close fd;
      remove_dir_all path)

(* remove_dir_all as a janitor remove_stale result. *)
let remove_dir_all_result path =
  try
    remove_tree path;
    Ok ()
  with exn -> Error (janitor_error_of_unix exn)

(* prepare_aliases_in_home: $CODEX_HOME/tmp/arg0-<os>/codex-arg0*
   (0700 root), janitor first (warning on failure), .lock held for
   the guard's lifetime, alias symlinks to the current exe. *)
let prepare_aliases_in_home ~codex_home ~os ~current_exe ~existing_path =
  try
    mkdir_all codex_home;
    let temp_root = alias_temp_root ~codex_home ~os in
    mkdir_all temp_root;
    Unix.chmod temp_root 0o700;
    (match janitor_cleanup ~temp_root with
    | Ok () -> ()
    | Error err -> prerr_endline (janitor_warning err));
    let rec fresh_dir attempt =
      let dir =
        Printf.sprintf "%s/codex-arg0%d-%d" temp_root (Unix.getpid ()) attempt
      in
      try
        Unix.mkdir dir 0o700;
        dir
      with Unix.Unix_error (Unix.EEXIST, _, _) -> fresh_dir (attempt + 1)
    in
    let alias_dir = fresh_dir 0 in
    let lock_fd =
      Unix.openfile
        (alias_dir ^ "/" ^ lock_filename)
        [ Unix.O_RDWR; Unix.O_CREAT ] 0o600
    in
    if not (try_lock_exclusive lock_fd) then
      raise
        (Unix.Unix_error
           (Unix.EAGAIN, "try_lock", alias_dir ^ "/" ^ lock_filename));
    List.iter
      (fun name -> Unix.symlink current_exe (alias_dir ^ "/" ^ name))
      (alias_names ~os);
    let guard_paths =
      {
        codex_self_exe = Some current_exe;
        codex_linux_sandbox_exe =
          (if os = "linux" then
             Some (alias_dir ^ "/" ^ codex_linux_sandbox_arg0)
           else None);
        main_execve_wrapper_exe = None;
      }
    in
    Ok
      {
        alias_dir;
        lock_fd;
        guard_paths;
        updated_path_env =
          path_env_with_entry ~entry:alias_dir existing_path;
      }
  with
  | Unix.Unix_error (err, fn, _) ->
      Error (Printf.sprintf "%s: %s" fn (Unix.error_message err))
  | Sys_error msg -> Error msg

(* Arg0PathEntryGuard drop: release the lock, remove the session dir. *)
let release_alias_guard guard =
  (try Unix.close guard.lock_fd with Unix.Unix_error _ -> ());
  try remove_tree guard.alias_dir with Unix.Unix_error _ | Sys_error _ -> ()

(* prepare_path_env_var_with_aliases: package PATH dir is
   computed first and handed to alias preparation; on alias
   failure warn and proceed with the package PATH alone, so a
   broken alias setup cannot drop the bundled helpers dir. *)
let prepare_path_env_var_with_aliases ~package_path_dir ~existing_path
    prepare_aliases =
  let package_path =
    path_env_with_package_path_dir ~package_path_dir existing_path
  in
  let path_for_aliases =
    match package_path with Some _ -> package_path | None -> existing_path
  in
  match prepare_aliases path_for_aliases with
  | Ok (guard, updated_path) -> (Some guard, Some updated_path)
  | Error err ->
      prerr_endline (aliases_warning err);
      (None, package_path)

let prepare_path_env ~package_path_dir ~codex_home ~os ~current_exe
    ~existing_path =
  prepare_path_env_var_with_aliases ~package_path_dir ~existing_path
    (fun path_for_aliases ->
      match
        validate_codex_home_for_aliases ~codex_home
          ~temp_root:(Filename.get_temp_dir_name ())
      with
      | Error (_, err) -> Error err
      | Ok () -> (
          match
            prepare_aliases_in_home ~codex_home ~os ~current_exe
              ~existing_path:path_for_aliases
          with
          | Ok guard -> Ok (guard, guard.updated_path_env)
          | Error err -> Error err))

(* run_main_with_arg0_guard: dispatch paths are derived from
   the guard (linux sandbox alias preferred, current exe
   fallback, linux only), main runs, and only then is the
   guard released -- aliases stay alive for the whole main,
   including on exception (upstream drop on unwind). *)
let run_main_with_arg0_guard ~os guard ~current_exe main_fn =
  let paths =
    {
      main_execve_wrapper_exe = None;
      codex_self_exe = current_exe;
      codex_linux_sandbox_exe =
        (if os = "linux" then
           linux_sandbox_exe_path
             (match guard with
             | Some guard -> guard.guard_paths
             | None -> empty_dispatch_paths)
             ~current_exe
         else None);
    }
  in
  Fun.protect
    ~finally:(fun () ->
      match guard with Some guard -> release_alias_guard guard | None -> ())
    (fun () -> main_fn paths)

(* windows_batch_executable_path (windows arm of
   prepare_aliases_in_home): the .bat alias must not embed the
   absolute executable path when a relative one exists, because
   cmd.exe reads batch files in the console code page and a
   unicode profile path would be mangled; %~dp0 plus the path
   relative to the alias directory is code-page independent.
   Cross-volume (or otherwise prefix-incompatible) executables
   have no relative form and fall back to the absolute path
   verbatim.  This is pathdiff::diff_paths filtered to relative
   results, with Windows prefix/component semantics. *)
type windows_path_prefix =
  | Windows_drive of char (* X:\ or X:/ *)
  | Windows_unc of string * string (* \\server\share *)
  | Windows_rooted (* \foo, current drive *)
  | Windows_relative

let windows_path_components path =
  let len = String.length path in
  let is_sep c = c = '\\' || c = '/' in
  let prefix, rest =
    if len >= 2 && is_sep path.[0] && is_sep path.[1] then
      (* UNC: server and share are part of the prefix. *)
      let parts =
        String.split_on_char '\\' path
        |> List.concat_map (String.split_on_char '/')
        |> List.filter (fun p -> p <> "")
      in
      match parts with
      | server :: share :: rest -> (Windows_unc (server, share), rest)
      | _ -> (Windows_relative, parts)
    else if
      len >= 3
      && ((path.[0] >= 'A' && path.[0] <= 'Z')
         || (path.[0] >= 'a' && path.[0] <= 'z'))
      && path.[1] = ':' && is_sep path.[2]
    then
      ( Windows_drive (Char.lowercase_ascii path.[0]),
        String.sub path 3 (len - 3)
        |> String.split_on_char '\\'
        |> List.concat_map (String.split_on_char '/') )
    else if len >= 1 && is_sep path.[0] then
      ( Windows_rooted,
        String.split_on_char '\\' path
        |> List.concat_map (String.split_on_char '/') )
    else
      ( Windows_relative,
        String.split_on_char '\\' path
        |> List.concat_map (String.split_on_char '/') )
  in
  let normalized =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> (
            match acc with
            | [] -> if prefix = Windows_relative then [ ".." ] else []
            | ".." :: _ -> ".." :: acc
            | _ :: rest -> rest)
        | _ -> part :: acc)
      [] rest
    |> List.rev
  in
  (prefix, normalized)

let windows_prefix_equal a b =
  match (a, b) with
  | Windows_drive x, Windows_drive y -> x = y
  | Windows_unc (s1, h1), Windows_unc (s2, h2) ->
      String.lowercase_ascii s1 = String.lowercase_ascii s2
      && String.lowercase_ascii h1 = String.lowercase_ascii h2
  | Windows_rooted, Windows_rooted -> true
  | Windows_relative, Windows_relative -> true
  | _ -> false

let windows_batch_executable_path ~executable ~alias_directory =
  let exe_prefix, exe_parts = windows_path_components executable in
  let alias_prefix, alias_parts = windows_path_components alias_directory in
  if not (windows_prefix_equal exe_prefix alias_prefix) then executable
  else
    let rec common exe alias =
      match (exe, alias) with
      | e :: exe_rest, a :: alias_rest
        when String.lowercase_ascii e = String.lowercase_ascii a ->
          common exe_rest alias_rest
      | _ -> (exe, alias)
    in
    let exe_rest, alias_rest = common exe_parts alias_parts in
    let relative =
      List.map (fun _ -> "..") alias_rest @ exe_rest |> String.concat "\\"
    in
    "%~dp0" ^ relative

(* Batch alias body (windows arm of prepare_aliases_in_home). *)
let windows_batch_alias_body ~exe =
  Printf.sprintf "@echo off\n\"%s\" %s %%*\n" exe codex_core_apply_patch_arg1

let windows_batch_alias_body_for ~executable ~alias_directory =
  windows_batch_alias_body
    ~exe:(windows_batch_executable_path ~executable ~alias_directory)

let thread_stack_size_bytes = 16 * 1024 * 1024 (* async-utils THREAD_STACK_SIZE_BYTES *)
