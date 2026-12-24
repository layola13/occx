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
  (* Full Linux errno table for the Unix.error constructors
     (fix round 16: the partial table dropped the
     "(os error N)" suffix for EMFILE/ENFILE/EDQUOT-class
     failures a generate write can really hit). *)
  let errno =
    match err with
    | Unix.EPERM -> 1 | Unix.ENOENT -> 2 | Unix.ESRCH -> 3
    | Unix.EINTR -> 4 | Unix.EIO -> 5 | Unix.ENXIO -> 6
    | Unix.E2BIG -> 7 | Unix.ENOEXEC -> 8 | Unix.EBADF -> 9
    | Unix.ECHILD -> 10 | Unix.EAGAIN -> 11 | Unix.ENOMEM -> 12
    | Unix.EACCES -> 13 | Unix.EFAULT -> 14 | Unix.EBUSY -> 16
    | Unix.EEXIST -> 17 | Unix.EXDEV -> 18 | Unix.ENODEV -> 19
    | Unix.ENOTDIR -> 20 | Unix.EISDIR -> 21 | Unix.EINVAL -> 22
    | Unix.ENFILE -> 23 | Unix.EMFILE -> 24 | Unix.ENOTTY -> 25
    | Unix.EFBIG -> 27 | Unix.ENOSPC -> 28 | Unix.ESPIPE -> 29
    | Unix.EROFS -> 30 | Unix.EMLINK -> 31 | Unix.EPIPE -> 32
    | Unix.EDOM -> 33 | Unix.ERANGE -> 34 | Unix.EDEADLK -> 35
    | Unix.ENAMETOOLONG -> 36 | Unix.ENOLCK -> 37
    | Unix.ENOSYS -> 38 | Unix.ENOTEMPTY -> 39 | Unix.ELOOP -> 40
    | Unix.EWOULDBLOCK -> 11 | Unix.EOVERFLOW -> 75
    | Unix.ENOTSOCK -> 88 | Unix.EDESTADDRREQ -> 89
    | Unix.EMSGSIZE -> 90 | Unix.EPROTOTYPE -> 91
    | Unix.ENOPROTOOPT -> 92 | Unix.EPROTONOSUPPORT -> 93
    | Unix.ESOCKTNOSUPPORT -> 94 | Unix.EOPNOTSUPP -> 95
    | Unix.EPFNOSUPPORT -> 96 | Unix.EAFNOSUPPORT -> 97
    | Unix.EADDRINUSE -> 98 | Unix.EADDRNOTAVAIL -> 99
    | Unix.ENETDOWN -> 100 | Unix.ENETUNREACH -> 101
    | Unix.ENETRESET -> 102 | Unix.ECONNABORTED -> 103
    | Unix.ECONNRESET -> 104 | Unix.ENOBUFS -> 105
    | Unix.EISCONN -> 106 | Unix.ENOTCONN -> 107
    | Unix.ESHUTDOWN -> 108 | Unix.ETOOMANYREFS -> 109
    | Unix.ETIMEDOUT -> 110 | Unix.ECONNREFUSED -> 111
    | Unix.EHOSTDOWN -> 112 | Unix.EHOSTUNREACH -> 113
    | Unix.EALREADY -> 114 | Unix.EINPROGRESS -> 115
    | Unix.EUNKNOWNERR n -> n
  in
  Printf.sprintf "%s (os error %d)" (Unix.error_message err) errno

(* Rust DirBuilder::create_dir_all (fix round 16): empty
   path is Ok; mkdir success or EEXIST-with-is_dir is Ok;
   ENOENT creates the parent chain then retries; every
   other errno (EEXIST on a file, ENOTDIR through a file)
   propagates verbatim. The exists-check form turned an
   existing-file parent into Ok and a later write error. *)
let create_dir_all dir =
  let is_dir d =
    match Unix.stat d with
    | stats -> stats.Unix.st_kind = Unix.S_DIR
    | exception Unix.Unix_error _ -> false
  in
  let rec go d =
    if d = "" then Ok ()
    else
      try
        Unix.mkdir d 0o755;
        Ok ()
      with
      | Unix.Unix_error (Unix.EEXIST, _, _) ->
          if is_dir d then Ok () else Error Unix.EEXIST
      | Unix.Unix_error (Unix.ENOENT, _, _) -> (
          let parent = Filename.dirname d in
          if parent = d then Error Unix.ENOENT
          else
            match go parent with
            | Error _ as e -> e
            | Ok () -> (
                try
                  Unix.mkdir d 0o755;
                  Ok ()
                with
                | Unix.Unix_error (Unix.EEXIST, _, _) ->
                    if is_dir d then Ok () else Error Unix.EEXIST
                | Unix.Unix_error (err, _, _) -> Error err))
      | Unix.Unix_error (err, _, _) -> Error err
  in
  go dir

(* fs::read_to_string / fs::write with errno preserved
   (fix round 16): Sys_error collapses the errno class, so
   the trim phase could neither word Failed to read/write
   nor classify ENOSPC-on-write. *)
let read_file_entry path =
  try
    let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
    let buf = Buffer.create 4096 in
    let chunk = Bytes.create 8192 in
    let rec loop () =
      let n = Unix.read fd chunk 0 (Bytes.length chunk) in
      if n > 0 then begin
        Buffer.add_subbytes buf chunk 0 n;
        loop ()
      end
    in
    (try loop ()
     with Unix.Unix_error (err, _, _) ->
       Unix.close fd;
       raise (Unix.Unix_error (err, "read", path)));
    Unix.close fd;
    Ok (Buffer.contents buf)
  with Unix.Unix_error (err, _, _) -> Error err

let write_file_entry path contents =
  try
    let fd =
      Unix.openfile path
        [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ]
        0o644
    in
    let bytes = Bytes.of_string contents in
    let rec loop offset =
      if offset < Bytes.length bytes then
        let n =
          Unix.write fd bytes offset (Bytes.length bytes - offset)
        in
        loop (offset + n)
    in
    (try loop 0
     with Unix.Unix_error (err, _, _) ->
       Unix.close fd;
       raise (Unix.Unix_error (err, "write", path)));
    Unix.close fd;
    Ok ()
  with Unix.Unix_error (err, _, _) -> Error err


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

