(* Generate export IO (T2 protocol, differential fix
   round 15): Rust io::Error Display, create_dir_all with
   errno result, and the Prettier spawn/status contract
   (precomputed_exports.rs Command::new --write --log-level
   warn). Split from codex_binary_protocol_entry to keep
   that file under the 2000-line cap; no protocol shapes
   live here, only host IO wording. *)

(* Rust io::Error Display: "{strerror} (os error {errno})".
   Fix round 15: create/write failures split with upstream
   contexts (Failed to create {parent} / Failed to write
   {path}); mkdir Unix_error previously escaped uncaught
   and Sys_error wording leaked OCaml's filename prefix. *)
let io_error_display (err : Unix.error) =
  let errno =
    match err with
    | Unix.EPERM -> 1 | Unix.ENOENT -> 2 | Unix.EINTR -> 4
    | Unix.EIO -> 5 | Unix.EACCES -> 13 | Unix.EEXIST -> 17
    | Unix.ENOTDIR -> 20 | Unix.EISDIR -> 21 | Unix.EINVAL -> 22
    | Unix.ENOSPC -> 28 | Unix.EROFS -> 30 | Unix.ENAMETOOLONG -> 36
    | Unix.ELOOP -> 40 | _ -> 0
  in
  if errno = 0 then Unix.error_message err
  else
    Printf.sprintf "%s (os error %d)" (Unix.error_message err) errno

let create_dir_all dir =
  let rec go d =
    if d = "" || d = "." || Sys.file_exists d then Ok ()
    else
      match go (Filename.dirname d) with
      | Error _ as e -> e
      | Ok () -> (
          try
            Unix.mkdir d 0o755;
            Ok ()
          with
          | Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
          | Unix.Unix_error (err, _, _) -> Error err)
  in
  go dir


(* Command::new spawn: PATH search for a bare name, spawn
   errors classified ENOENT vs EACCES (directory /
   non-executable), ExitStatus Display for exit code and
   signal alike. *)
let run_prettier_entry ~prettier_bin written =
  (* Command::new spawn (fix round 15): PATH
     search for a bare name, spawn errors
     classified ENOENT vs EACCES (directory /
     non-executable), ExitStatus Display for
     exit code and signal alike; the shell
     route collapsed signals to 255 and the
     invoke wording carried a broken literal. *)
  let resolved =
    if String.contains prettier_bin '/' then
      Some prettier_bin
    else
      match Sys.getenv_opt "PATH" with
      | None -> None
      | Some path ->
          String.split_on_char ':' path
          |> List.find_map (fun dir ->
                 let candidate =
                   Filename.concat
                     (if dir = "" then "." else dir)
                     prettier_bin
                 in
                 if Sys.file_exists candidate then
                   Some candidate
                 else None)
  in
  let spawn_error err =
    Error
      (Printf.sprintf
         "Failed to invoke Prettier at %s: %s"
         prettier_bin (io_error_display err))
  in
  (match resolved with
   | None -> spawn_error Unix.ENOENT
   | Some bin -> (
       match Unix.stat bin with
       | exception Unix.Unix_error (err, _, _) ->
           spawn_error err
       | stats
         when stats.Unix.st_kind = Unix.S_DIR
              || stats.Unix.st_perm land 0o111 = 0 ->
           spawn_error Unix.EACCES
       | _ -> (
           try
             let pid =
               Unix.create_process bin
                 (Array.of_list
                    (prettier_bin :: "--write"
                     :: "--log-level" :: "warn"
                     :: written))
                 Unix.stdin Unix.stdout Unix.stderr
             in
             let _, status = Unix.waitpid [] pid in
             match status with
             | Unix.WEXITED 0 -> Ok ()
             | Unix.WEXITED code ->
                 Error
                   (Printf.sprintf
                      "Prettier failed with status \
                       exit status: %d"
                      code)
             | Unix.WSIGNALED signal ->
                 let name =
                   match signal with
                   | 1 -> "SIGHUP" | 2 -> "SIGINT"
                   | 6 -> "SIGABRT" | 9 -> "SIGKILL"
                   | 11 -> "SIGSEGV" | 13 -> "SIGPIPE"
                   | 15 -> "SIGTERM"
                   | _ -> "SIG" ^ string_of_int signal
                 in
                 Error
                   (Printf.sprintf
                      "Prettier failed with status \
                       signal: %d (%s)"
                      signal name)
             | Unix.WSTOPPED signal ->
                 Error
                   (Printf.sprintf
                      "Prettier failed with status \
                       stopped (signal %d)"
                      signal)
           with Unix.Unix_error (err, _, _) ->
             spawn_error err)))

