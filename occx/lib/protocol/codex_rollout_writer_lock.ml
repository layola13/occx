(* writer_lock.rs (round 19): WriterLockCoordinator /
   WriterLockGuard, executable. Upstream flock semantics:
   separate opens conflict even within one process, shared
   holders coexist, exclusive excludes both, and dropping a
   guard removes its file only when coordination can be
   taken exclusively at once. POSIX lockf is per-process,
   so held (path, mode, fd) triples are registered
   in-process as the authoritative model (the maintenance
   lock precedent in Codex_rollout_filesystem); lockf
   F_TLOCK is still taken for exclusive holders so other
   processes are excluded too. OCaml has no Drop: guard
   release is the explicit [release_guard] call, and the
   coordination wait bound is a coordinator field
   (upstream constant 30s) so pins can exercise the
   TimedOut boundary without sleeping 30s. ococ overlap
   registered only: ococ has no codex writer-lock surface;
   nothing reused. *)

let writer_lock_dir = "thread-writer-locks"
let coordination_lock_file = ".coordination.lock"
let coordination_wait_secs = 30.0
let coordination_poll_secs = 0.05

type error_kind = Would_block | Timed_out | Not_found | Other_error

type io_error = { kind : error_kind; message : string }

let error kind message = Error { kind; message }

type lock_mode = Shared | Exclusive

(* In-process flock registry: path -> (mode, fd) holders. *)
let held_locks : (string * (lock_mode * Unix.file_descr) list) list ref =
  ref []

let holders_of path =
  Option.value (List.assoc_opt path !held_locks) ~default:[]

let register_holder path mode fd =
  held_locks :=
    (path, (mode, fd) :: holders_of path)
    :: List.remove_assoc path !held_locks

let unregister_holder path fd =
  let rest =
    List.filter (fun (_, held) -> held <> fd) (holders_of path)
  in
  held_locks :=
    (if rest = [] then List.remove_assoc path !held_locks
     else (path, rest) :: List.remove_assoc path !held_locks)

let try_lock_file path fd mode =
  let holders = holders_of path in
  let conflict =
    match mode with
    | Shared ->
        List.exists (fun (held_mode, _) -> held_mode = Exclusive) holders
    | Exclusive -> holders <> []
  in
  if conflict then error Would_block "would block"
  else begin
    (match mode with
     | Exclusive -> (
         try Unix.lockf fd Unix.F_TLOCK 0
         with Unix.Unix_error _ -> ())
     | Shared -> ());
    register_holder path mode fd;
    Ok ()
  end

let unlock_file path fd =
  unregister_holder path fd;
  try Unix.lockf fd Unix.F_ULOCK 0 with Unix.Unix_error _ -> ()

let close_locked_file path fd =
  unlock_file path fd;
  try Unix.close fd with Unix.Unix_error _ -> ()

type coordinator = {
  directory : string;
  mutable cleanup_attempted : bool;
  mutable wait_secs : float;
}

let coordinator_new codex_home =
  { directory = Filename.concat codex_home writer_lock_dir;
    cleanup_attempted = false;
    wait_secs = coordination_wait_secs }

let coordination_path coordinator =
  Filename.concat coordinator.directory coordination_lock_file

let thread_lock_path coordinator thread_id =
  Filename.concat coordinator.directory (thread_id ^ ".lock")

let open_lock_file path ~create =
  let flags =
    Unix.O_RDWR :: (if create then [ Unix.O_CREAT ] else [])
  in
  try Ok (Unix.openfile path flags 0o644)
  with Unix.Unix_error (Unix.ENOENT, _, _) ->
    error Not_found ("no such file: " ^ path)
  | Unix.Unix_error (err, _, _) ->
      error Other_error (Unix.error_message err ^ ": " ^ path)

(* open_coordination: create the lock directory, open (creating)
   the coordination file; the caller locks it. *)
let open_coordination coordinator =
  Codex_rollout.mkdir_p coordinator.directory;
  open_lock_file (coordination_path coordinator) ~create:true

(* The fs::File::lock_shared / try_lock surface, for callers
   (and pins) modelling another process opening coordination. *)
let try_lock_shared coordinator fd =
  try_lock_file (coordination_path coordinator) fd Shared

let try_lock_exclusive coordinator fd =
  try_lock_file (coordination_path coordinator) fd Exclusive

let unlock_coordination coordinator fd =
  close_locked_file (coordination_path coordinator) fd

let wait_for_coordination coordinator try_lock =
  let deadline = Unix.gettimeofday () +. coordinator.wait_secs in
  let rec loop () =
    match try_lock () with
    | Ok () -> Ok ()
    | Error { kind = Would_block; _ } ->
        if Unix.gettimeofday () < deadline then begin
          Unix.sleepf coordination_poll_secs;
          loop ()
        end
        else
          error Timed_out
            "timed out waiting for the thread writer coordination \
             lock; another Codex process may be suspended on this \
             or another host"
    | Error e -> Error e
  in
  loop ()

type guard = {
  guard_coordinator : coordinator;
  guard_path : string;
  mutable guard_file : Unix.file_descr option;
}

let acquire_thread_lock coordinator thread_id coordination_fd =
  let path = thread_lock_path coordinator thread_id in
  let finish result =
    close_locked_file (coordination_path coordinator) coordination_fd;
    result
  in
  match open_lock_file path ~create:true with
  | Error e ->
      finish
        (error Other_error
           (Printf.sprintf "failed to open thread writer lock %s: %s"
              path e.message))
  | Ok fd -> (
      match try_lock_file path fd Exclusive with
      | Ok () ->
          finish
            (Ok
               { guard_coordinator = coordinator;
                 guard_path = path;
                 guard_file = Some fd })
      | Error { kind = Would_block; _ } ->
          Unix.close fd;
          finish
            (error Would_block
               (Printf.sprintf "thread %s already has an active writer"
                  thread_id))
      | Error e ->
          Unix.close fd;
          finish
            (error Other_error
               (Printf.sprintf
                  "failed to acquire thread writer lock %s: %s" path
                  e.message)))

let remove_stale_thread_locks coordinator =
  match Sys.readdir coordinator.directory with
  | exception Sys_error _ -> ()
  | entries ->
      Array.iter
        (fun name ->
          if Filename.check_suffix name ".lock" then begin
            let stem =
              String.sub name 0 (String.length name - 5)
            in
            match Codex_ids.Thread_id.from_string stem with
            | Error _ -> ()
            | Ok _ -> (
                let path = Filename.concat coordinator.directory name in
                match open_lock_file path ~create:false with
                | Error _ -> ()
                | Ok fd -> (
                    match try_lock_file path fd Exclusive with
                    | Ok () ->
                        close_locked_file path fd;
                        (try Unix.unlink path
                         with Unix.Unix_error _ -> ())
                    | Error _ -> Unix.close fd))
          end)
        entries

(* acquire: first acquisition tries exclusive coordination at
   once and sweeps stale locks under it; otherwise it waits
   (bounded) for shared coordination. Never queues the sweep
   behind another writer. *)
let acquire coordinator thread_id =
  match open_coordination coordinator with
  | Error e -> Error e
  | Ok fd ->
      let first = not coordinator.cleanup_attempted in
      coordinator.cleanup_attempted <- true;
      let exclusive =
        if first then
          match try_lock_exclusive coordinator fd with
          | Ok () -> true
          | Error { kind = Would_block; _ } -> false
          | Error _ -> false
        else false
      in
      if exclusive then begin
        remove_stale_thread_locks coordinator;
        acquire_thread_lock coordinator thread_id fd
      end
      else
        match
          wait_for_coordination coordinator (fun () ->
              try_lock_shared coordinator fd)
        with
        | Ok () -> acquire_thread_lock coordinator thread_id fd
        | Error e ->
            Unix.close fd;
            Error e

(* try_acquire_for_repair: shared coordination immediately,
   no waiting and no stale sweep. *)
let try_acquire_for_repair coordinator thread_id =
  match open_coordination coordinator with
  | Error e -> Error e
  | Ok fd -> (
      match try_lock_shared coordinator fd with
      | Ok () -> acquire_thread_lock coordinator thread_id fd
      | Error e ->
          Unix.close fd;
          Error e)

type publication_guard = {
  publication_coordinator : coordinator;
  publication_fd : Unix.file_descr;
}

let release_publication publication =
  unlock_coordination publication.publication_coordinator
    publication.publication_fd

(* try_acquire_for_publication: hold exclusive coordination
   through publication after probing the thread idle; the
   probe itself is released (every writer takes coordination
   before opening its thread lock). An existing but unlocked
   lock file is idle; file existence is not ownership. *)
let try_acquire_for_publication coordinator thread_id =
  match open_coordination coordinator with
  | Error e -> Error e
  | Ok fd -> (
      match
        wait_for_coordination coordinator (fun () ->
            try_lock_exclusive coordinator fd)
      with
      | Error e ->
          Unix.close fd;
          Error e
      | Ok () ->
          let held =
            { publication_coordinator = coordinator;
              publication_fd = fd }
          in
          let path = thread_lock_path coordinator thread_id in
          (match open_lock_file path ~create:false with
           | Error { kind = Not_found; _ } -> Ok (Some held)
           | Error e ->
               release_publication held;
               Error e
           | Ok probe -> (
               match try_lock_file path probe Exclusive with
               | Ok () ->
                   close_locked_file path probe;
                   Ok (Some held)
               | Error { kind = Would_block; _ } ->
                   Unix.close probe;
                   release_publication held;
                   Ok None
               | Error e ->
                   Unix.close probe;
                   release_publication held;
                   Error e)))

(* WriterLockGuard::drop: remove the lock file only if
   exclusive coordination is available immediately; a busy
   coordination leaves the file for the next writer, but the
   guard's own lock is still released either way. *)
let release_guard guard =
  let coordinator = guard.guard_coordinator in
  let close_own () =
    match guard.guard_file with
    | Some fd ->
        guard.guard_file <- None;
        close_locked_file guard.guard_path fd
    | None -> ()
  in
  match open_coordination coordinator with
  | Error _ -> close_own ()
  | Ok fd -> (
      match try_lock_exclusive coordinator fd with
      | Ok () ->
          close_own ();
          (try Unix.unlink guard.guard_path
           with Unix.Unix_error _ -> ());
          unlock_coordination coordinator fd
      | Error _ ->
          Unix.close fd;
          close_own ())
