(* Cli unit-test surface, thirteenth executable-pinning round
   (2026-12-27; upstream 52baeae).  Cluster: the residual 11
   after round 12, all previously registered platform/D-class.

   Registry (cli line only, no cross-track sum):
   - Denominator 447; pinned before: 436; remaining was 11.
   - Reclassification under lion classes: 9 of the 11 have a
     semantic core that runs for real on this host -- A pure
     (windows batch executable path incl. cross-volume,
     dev-drive volume-flag classification + check verdicts),
     B mock-IO at the classified platform seam with real
     filesystem/process fixtures (janitor windows removal and
     open-lock flow over real dirs,
     windows update command resolution over real PATH dirs,
     pid_tracker descendant collection over the real /proc
     graph with real spawned children/subshells).  This round
     pins those 9 executably.  Cumulative pinned: 445 of 447.
   - Remaining 2, blocked/D with needs stated, not fake-pinned:
     main interactive_tui_future_stays_bounded (D-class Rust
     future size, no OCaml counterpart), doctor
     blocked_probe_fixture (#[ignore] subprocess fixture by
     upstream design; the bounded-probe timeout case it serves
     is already pinned).  Skip count: 2 registered, zero silent.
   - Native-arm residual, stated not hidden: cmd.exe batch
     execution, share_mode(0) open, DeviceIoControl volume
     flags, kqueue/proc_listchildpids and PATHEXT batch-shim
     execution still need a Windows/macOS host to verify the
     platform arm itself; the semantics above those seams are
     what is pinned here.
   - Deviations found and fixed (fail-open first):
     windows_update_path_entries accepted any entry containing
     a later colon-backslash segment (e.g. .\C:\evil) as absolute, letting
     a relative decoy reach the updater; janitor_cleanup
     swallowed every read_dir error as Ok (upstream propagates
     non-NotFound) and followed symlinked dirs (upstream
     DirEntry::file_type does not); windows_batch_executable_path
     was absent, so a batch alias could only embed the absolute
     (possibly unicode) executable path the upstream test
     exists to keep out of the batch file.
   - Negative neighbours pinned alongside: sharing-violation
     and missing-lock skips vs access-denied error, removal
     error keeps the blocked helper while the stale dir is
     removed, relative/drive-relative PATH entries never
     resolve, PATHEXT order, dev-drive uninspectable warns
     (never trusted), tracker rejects non-positive roots and
     does not collect unrelated pids.

   Assertions are upstream input -> output/status/error
   semantics 1:1, never loosened. *)

open Codex_cli_parse

module A = Arg0
module E = Effect_decisions
module L = Debug_sandbox_launch
module V = Doctor_windows_dev_drive

let temp_dir tag =
  let base = Filename.get_temp_dir_name () in
  let rec go attempt =
    let path =
      Printf.sprintf "%s/occx-ut13-cli-%s-%d-%d" base tag (Unix.getpid ())
        attempt
    in
    try
      Unix.mkdir path 0o700;
      path
    with Unix.Unix_error (Unix.EEXIST, _, _) -> go (attempt + 1)
  in
  go 0

let rec remove_tree path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR ->
      (try Unix.chmod path 0o700 with Unix.Unix_error _ -> ());
      Array.iter
        (fun entry -> remove_tree (Filename.concat path entry))
        (Sys.readdir path);
      Unix.rmdir path
  | _ -> Sys.remove path
  | exception Unix.Unix_error _ -> ()

let write path text =
  let oc = open_out_bin path in
  output_string oc text;
  close_out oc

let read path =
  let ic = open_in_bin path in
  let text = really_input_string ic (in_channel_length ic) in
  close_in ic;
  text

let mkdir_all path =
  let rec go p =
    if p = "" || p = "/" || Sys.file_exists p then ()
    else (
      go (Filename.dirname p);
      try Unix.mkdir p 0o777 with Unix.Unix_error (Unix.EEXIST, _, _) -> ())
  in
  go path

(* ---- arg0 windows batch alias (2) ---- *)

let batch_unicode () =
  (* Upstream fixture shape: profile under a unicode directory,
     alias in .codex/tmp/arg0, executable in bin.  The batch
     file must reach the executable through %~dp0-relative
     addressing with no unicode bytes for cmd.exe's code page
     to mangle (native cmd.exe exit-37 arm needs Windows). *)
  let root = temp_dir "batch" in
  let profile = root ^ "/\xe7\x94\xa8\xe6\x88\xb7" in
  let alias_directory = profile ^ "/.codex/tmp/arg0" in
  let executable_directory = profile ^ "/bin" in
  mkdir_all alias_directory;
  mkdir_all executable_directory;
  write (executable_directory ^ "/cmd.exe") "MZ";
  let windows_executable =
    "C:\\Users\\\xe7\x94\xa8\xe6\x88\xb7\\bin\\cmd.exe"
  in
  let windows_alias = "C:\\Users\\\xe7\x94\xa8\xe6\x88\xb7\\.codex\\tmp\\arg0" in
  let executable_path =
    A.windows_batch_executable_path ~executable:windows_executable
      ~alias_directory:windows_alias
  in
  let body =
    A.windows_batch_alias_body_for ~executable:windows_executable
      ~alias_directory:windows_alias
  in
  let batch_path = alias_directory ^ "/apply_patch.bat" in
  write batch_path body;
  let on_disk = read batch_path in
  let ascii_only =
    let rec go i =
      i >= String.length on_disk || (Char.code on_disk.[i] < 128 && go (i + 1))
    in
    go 0
  in
  let result =
    executable_path = "%~dp0..\\..\\..\\bin\\cmd.exe"
    && on_disk
       = "@echo off\n\"%~dp0..\\..\\..\\bin\\cmd.exe\" \
          --codex-run-as-apply-patch %*\n"
    && ascii_only
    (* differentials: same dir, nested exe, drive-letter case *)
    && A.windows_batch_executable_path ~executable:"C:\\tools\\codex.exe"
         ~alias_directory:"C:\\tools"
       = "%~dp0codex.exe"
    && A.windows_batch_executable_path
         ~executable:"C:\\tools\\bin\\codex.exe" ~alias_directory:"c:\\tools"
       = "%~dp0bin\\codex.exe"
    && A.windows_batch_executable_path
         ~executable:"\\\\server\\share\\bin\\codex.exe"
         ~alias_directory:"\\\\server\\share\\tmp\\arg0"
       = "%~dp0..\\..\\bin\\codex.exe"
  in
  remove_tree root;
  result

let batch_cross_volume () =
  A.windows_batch_executable_path ~executable:"D:\\Tools\\codex.exe"
    ~alias_directory:"C:\\Users\\person\\.codex\\tmp\\arg0"
  = "D:\\Tools\\codex.exe"
  (* different UNC share likewise has no relative form *)
  && A.windows_batch_executable_path
       ~executable:"\\\\server\\other\\codex.exe"
       ~alias_directory:"\\\\server\\share\\tmp\\arg0"
     = "\\\\server\\other\\codex.exe"

(* ---- arg0 janitor windows arms (2) ---- *)

let real_open_lock lock_path =
  match Unix.openfile lock_path [ Unix.O_RDWR ] 0 with
  | fd -> A.Windows_lock_opened fd
  | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
      A.Windows_lock_open_failed A.windows_error_file_not_found
  | exception Unix.Unix_error _ -> A.Windows_lock_open_failed 5

let real_try_lock fd = Ok (A.try_lock_exclusive fd)

let janitor_removal_error () =
  let root = temp_dir "janitor-removal" in
  let blocked = root ^ "/one" in
  let stale = root ^ "/two" in
  Unix.mkdir blocked 0o777;
  Unix.mkdir stale 0o777;
  write (blocked ^ "/" ^ A.lock_filename) "";
  write (stale ^ "/" ^ A.lock_filename) "";
  let helper = blocked ^ "/helper.bat" in
  write helper "held";
  (* The held helper (share_mode(0)) makes remove_dir_all fail
     on Windows; that failure is the classified platform seam
     here, the other directory is really removed. *)
  let remove_dir_all path : (unit, A.janitor_error) result =
    if path = blocked then
      Error
        {
          A.janitor_message = "failed to remove directory (os error 32)";
          A.janitor_not_found = false;
        }
    else A.remove_dir_all_result path
  in
  let result =
    A.janitor_cleanup_windows_with ~open_lock_exclusive:real_open_lock
      ~try_lock:real_try_lock ~remove_dir_all ~temp_root:root
  in
  let ok =
    (match result with Error _ -> true | Ok () -> false)
    && Sys.file_exists helper
    && not (Sys.file_exists stale)
  in
  remove_tree root;
  ok

let janitor_open_lock () =
  let root = temp_dir "janitor-open" in
  let dir = root ^ "/initializing" in
  Unix.mkdir dir 0o777;
  write (dir ^ "/" ^ A.lock_filename) "";
  (* Owner has opened .lock share_mode(0) but not locked it:
     the janitor open fails ERROR_SHARING_VIOLATION. *)
  let owner_holds_open = ref true in
  let open_lock lock_path =
    if !owner_holds_open then
      A.Windows_lock_open_failed A.windows_error_sharing_violation
    else real_open_lock lock_path
  in
  let cleanup () =
    A.janitor_cleanup_windows_with ~open_lock_exclusive:open_lock
      ~try_lock:real_try_lock ~remove_dir_all:A.remove_dir_all_result
      ~temp_root:root
  in
  let skipped = cleanup () = Ok () && Sys.file_exists dir in
  owner_holds_open := false;
  let removed = cleanup () = Ok () && not (Sys.file_exists dir) in
  (* Negative neighbours: access-denied open is an error and
     keeps the dir (never delete on doubt); missing lock and
     would-block lock both skip without error. *)
  let denied_dir = root ^ "/denied" in
  Unix.mkdir denied_dir 0o777;
  write (denied_dir ^ "/" ^ A.lock_filename) "";
  let denied =
    A.janitor_cleanup_windows_with
      ~open_lock_exclusive:(fun _ -> A.Windows_lock_open_failed 5)
      ~try_lock:real_try_lock ~remove_dir_all:A.remove_dir_all_result
      ~temp_root:root
  in
  let denied_kept =
    (match denied with Error _ -> true | Ok () -> false)
    && Sys.file_exists denied_dir
  in
  remove_tree denied_dir;
  let no_lock = root ^ "/no-lock" in
  Unix.mkdir no_lock 0o777;
  let held = root ^ "/held" in
  Unix.mkdir held 0o777;
  write (held ^ "/" ^ A.lock_filename) "";
  let skipped_both =
    A.janitor_cleanup_windows_with ~open_lock_exclusive:real_open_lock
      ~try_lock:(fun _ -> Ok false)
      ~remove_dir_all:A.remove_dir_all_result ~temp_root:root
    = Ok ()
    && Sys.file_exists no_lock && Sys.file_exists held
  in
  remove_tree root;
  skipped && removed && denied_kept && skipped_both

(* ---- debug_sandbox pid_tracker (3) ---- *)

let spawn_sleep seconds =
  Unix.create_process "/bin/sleep" [| "/bin/sleep"; seconds |] Unix.stdin
    Unix.stdout Unix.stderr

let list_child_pids_case () =
  let child = spawn_sleep "5" in
  let parent = Unix.getpid () in
  let rec poll attempts =
    if List.mem child (L.list_child_pids parent) then true
    else if attempts <= 0 then false
    else (
      Unix.sleepf 0.01;
      poll (attempts - 1))
  in
  let found = poll 100 in
  (try Unix.kill child Sys.sigkill with Unix.Unix_error _ -> ());
  (try ignore (Unix.waitpid [] child) with Unix.Unix_error _ -> ());
  found && L.list_child_pids 0 = [] && L.list_child_pids (-1) = []

let tracker_spawned_children () =
  match L.pid_tracker_new (Unix.getpid ()) with
  | None -> false
  | Some tracker ->
      let child = spawn_sleep "0.1" in
      (try ignore (Unix.waitpid [] child) with Unix.Unix_error _ -> ());
      let seen = L.pid_tracker_stop tracker in
      List.mem (Unix.getpid ()) seen
      && List.mem child seen
      && not (List.mem 1 seen)
      && L.pid_tracker_new 0 = None
      && L.pid_tracker_new (-3) = None

let tracker_bash_subshell () =
  match L.pid_tracker_new (Unix.getpid ()) with
  | None -> false
  | Some tracker ->
      let read_fd, write_fd = Unix.pipe () in
      let child =
        Unix.create_process "/bin/bash"
          [| "/bin/bash"; "-c"; "(sleep 0.1 & echo $!; wait)" |]
          Unix.stdin write_fd Unix.stderr
      in
      Unix.close write_fd;
      let buffer = Buffer.create 64 in
      let chunk = Bytes.create 256 in
      (try
         while true do
           let n = Unix.read read_fd chunk 0 (Bytes.length chunk) in
           if n = 0 then raise End_of_file;
           Buffer.add_subbytes buffer chunk 0 n
         done
       with End_of_file -> ());
      Unix.close read_fd;
      (try ignore (Unix.waitpid [] child) with Unix.Unix_error _ -> ());
      let subshell_pid =
        int_of_string_opt (String.trim (Buffer.contents buffer))
      in
      let seen = L.pid_tracker_stop tracker in
      (match subshell_pid with
      | Some pid -> List.mem pid seen
      | None -> false)

(* ---- doctor windows dev drive (1) ---- *)

let dev_drive_case () =
  (* The system volume: fixed drive, query reports no Dev
     Drive flag (or ERROR_INVALID_PARAMETER where the query is
     unsupported) -- flags & DEV_VOLUME = 0 either way. *)
  let system_flags =
    V.volume_flags ~drive_type:V.Drive_fixed ~query:(Ok 0)
  in
  let unsupported_flags =
    V.volume_flags ~drive_type:V.Drive_fixed
      ~query:(Error V.error_invalid_parameter)
  in
  let non_fixed =
    V.volume_flags ~drive_type:V.Drive_remote
      ~query:(Error V.error_invalid_parameter)
  in
  let unknown =
    V.volume_flags ~drive_type:V.Drive_unknown ~query:(Ok 0)
  in
  let no_root =
    V.volume_flags ~drive_type:V.Drive_no_root_dir ~query:(Ok 0)
  in
  let query_error =
    V.volume_flags ~drive_type:V.Drive_fixed ~query:(Error 5)
  in
  let verdict flags =
    V.check ~worktree:(Some "C:\\repo") ~windows_build:(Some 26100) ~flags
  in
  let not_dev = verdict (Ok 0) in
  let untrusted = verdict (Ok V.dev_volume) in
  let trusted = verdict (Ok (V.dev_volume lor V.trusted_volume)) in
  let uninspectable = verdict query_error in
  let no_worktree =
    V.check ~worktree:None ~windows_build:(Some 26100) ~flags:(Ok 0)
  in
  let old_windows =
    V.check ~worktree:(Some "C:\\repo") ~windows_build:(Some 22000)
      ~flags:(Ok (V.dev_volume lor V.trusted_volume))
  in
  system_flags = Ok 0 && unsupported_flags = Ok 0 && non_fixed = Ok 0
  && (match unknown with
     | Error e -> e.V.volume_error_kind = "NotFound"
     | Ok _ -> false)
  && (match no_root with
     | Error e -> e.V.volume_error_kind = "NotFound"
     | Ok _ -> false)
  && not_dev.Doctor.status = Doctor.Warning
  && not_dev.Doctor.summary
     = "this worktree is not on a Windows Dev Drive; moving it to a trusted \
        Dev Drive can significantly improve repository and filesystem \
        performance"
  && untrusted.Doctor.status = Doctor.Warning
  && untrusted.Doctor.summary
     = "the active Git worktree is on an untrusted Windows Dev Drive"
  && trusted.Doctor.status = Doctor.Ok_status
  && trusted.Doctor.summary
     = "the active Git worktree is on a trusted Windows Dev Drive"
  && uninspectable.Doctor.status = Doctor.Warning
  && uninspectable.Doctor.summary
     = "the active Git worktree's Windows Dev Drive state could not be \
        inspected"
  && no_worktree.Doctor.summary = "no Git worktree is active"
  && old_windows.Doctor.summary
     = "Windows Dev Drives are unavailable on this Windows version"

(* ---- main windows update resolution (1) ---- *)

let windows_update_resolution () =
  let trusted = temp_dir "update-trusted" in
  let cwd = Unix.getcwd () in
  let decoy_name =
    Printf.sprintf ".occx-ut13-decoy-%d" (Unix.getpid ())
  in
  let decoy = cwd ^ "/" ^ decoy_name in
  mkdir_all decoy;
  let commands = [ "npm.cmd"; "pnpm.cmd"; "bun.exe" ] in
  List.iter
    (fun command ->
      write (decoy ^ "/" ^ command) "decoy";
      write (trusted ^ "/" ^ command) "trusted")
    commands;
  let resolved_ok =
    List.for_all
      (fun command ->
        E.resolve_windows_update_command_from_path ~command
          ~path_env:(decoy_name ^ ";" ^ trusted) ()
        = Ok (trusted ^ "/" ^ command))
      commands
  in
  (* Relative-only PATH must not resolve the cwd decoy. *)
  let cwd_command =
    Printf.sprintf ".occx-ut13-cwd-%d.cmd" (Unix.getpid ())
  in
  write (cwd ^ "/" ^ cwd_command) "decoy";
  let relative_only =
    E.resolve_windows_update_command_from_path ~command:cwd_command
      ~path_env:"." ()
  in
  let relative_only_ok =
    relative_only
    = Error
        (Printf.sprintf
           "Could not find an absolute update command `%s` on PATH. Please \
            update manually: https://developers.openai.com/codex/cli/"
           cwd_command)
  in
  Sys.remove (cwd ^ "/" ^ cwd_command);
  (* Negative neighbours: relative entries smuggling a later
     colon-backslash segment and drive-relative entries are not absolute;
     absolute entries without the command are not-found;
     PATHEXT order picks .EXE over .CMD. *)
  let entries_ok =
    E.windows_update_path_entries
      ".\\C:\\evil;C:evil;foo:\\bar;C:\\tools;\\\\server\\share;\\rooted"
    = [ "C:\\tools"; "\\\\server\\share"; "\\rooted" ]
  in
  let not_found =
    E.resolve_windows_update_command_from_path ~command:"missing.cmd"
      ~path_env:trusted ()
    = Error "could not find update command `missing.cmd` on PATH"
  in
  write (trusted ^ "/npm.EXE") "exe";
  write (trusted ^ "/npm.CMD") "cmd";
  let pathext_ok =
    E.resolve_windows_update_command_from_path ~command:"npm"
      ~path_env:trusted ()
    = Ok (trusted ^ "/npm.EXE")
  in
  remove_tree decoy;
  remove_tree trusted;
  resolved_ok && relative_only_ok && entries_ok && not_found && pathext_ok

let probes () =
  [
    ("arg0 windows_batch_alias_preserves_unicode_executable_paths", batch_unicode ());
    ("arg0 windows_batch_alias_preserves_cross_volume_executable_paths", batch_cross_volume ());
    ("arg0 janitor_keeps_cleaning_after_a_removal_error", janitor_removal_error ());
    ("arg0 janitor_skips_dirs_with_open_lock_before_the_owner_locks_it", janitor_open_lock ());
    ("pid_tracker list_child_pids_includes_spawned_child", list_child_pids_case ());
    ("pid_tracker pid_tracker_collects_spawned_children", tracker_spawned_children ());
    ("pid_tracker pid_tracker_collects_bash_subshell_descendants", tracker_bash_subshell ());
    ("doctor the_windows_system_volume_is_not_a_dev_drive", dev_drive_case ());
    ("main windows_update_command_resolution_ignores_relative_path_entries", windows_update_resolution ());
  ]
