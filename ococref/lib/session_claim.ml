(* Cross-process execution ownership for a session.

   The original runs execution in one background server process:
   every TUI is a client, so two terminals opening the same
   session share one execution and closing a terminal does not
   interrupt it. This replica drives turns in the TUI process
   itself, so ownership has to be explicit across processes:

   - While a turn drives, the owning process holds an flock on
     state/session-locks/<session>.lock. The lock dies with the
     process (close terminal, crash, SIGKILL), which is exactly
     the signal that distinguishes a live foreign turn from a
     stale claim left by a dead process.
   - The durable claim itself is session_v2.time_suspended, as in
     the original store.claim/release: set when execution starts,
     released by terminal settlement, preserved across shutdown
     so the next start resumes the interrupted turn.

   A second terminal switching to a foreign-owned session must
   not drive it concurrently (two drivers persist divergent
   histories under colliding message seqs and silently lose
   turns) and must not materialize a fresh session over it. It
   views the persisted history, shows busy, refreshes while the
   owner runs, and queues prompts until ownership frees. *)

let mutex = Mutex.create ()
let held : (string, Unix.file_descr * int ref) Hashtbl.t = Hashtbl.create 8

let lock_dir () =
  Filename.concat (Platform.Paths.current ()).Platform.Paths.state
    "session-locks"

let sanitize id =
  String.map
    (fun c ->
      if
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '_' || c = '-'
      then c
      else '_')
    id

let lock_path id = Filename.concat (lock_dir ()) (sanitize id ^ ".lock")

(* Cross-process interrupt request flag: SIGUSR1 alone proved
   unreliable in the field (owner main thread blocked in select/
   read defers the OCaml handler; Windows has no SIGUSR1 at all),
   so the requester also drops this file and the owner polls it
   from its drive poller. Content: "<requester-pid> <unix-time>". *)
let interrupt_path id =
  Filename.concat (lock_dir ()) (sanitize id ^ ".interrupt")

let clear_interrupt id =
  try Unix.unlink (interrupt_path id) with _ -> ()

let interrupt_requested id ~since =
  try
    let ic = open_in (interrupt_path id) in
    let text =
      try really_input_string ic (in_channel_length ic) with _ -> ""
    in
    close_in ic;
    match String.split_on_char ' ' (String.trim text) with
    | [ _pid; at ] -> (
        match float_of_string_opt at with
        | Some at -> at >= since -. 1.
        | None -> true)
    | _ -> true
  with _ -> false

let mkdir_p dir =
  let rec go path =
    if path = "" || path = "." || Sys.file_exists path then ()
    else begin
      go (Filename.dirname path);
      try Unix.mkdir path 0o755
      with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
    end
  in
  go dir

let open_lock id =
  mkdir_p (lock_dir ());
  Unix.openfile (lock_path id)
    [ Unix.O_CREAT; Unix.O_RDWR; Unix.O_CLOEXEC ]
    0o600

let try_lock fd =
  try
    Unix.lockf fd Unix.F_TLOCK 0;
    true
  with Unix.Unix_error ((Unix.EACCES | Unix.EAGAIN), _, _) -> false

(* Acquire ownership for this process. [false] means another
   process is driving the session right now. Re-entrant for
   nested drives of the same session in this process. *)
let acquire id =
  Mutex.lock mutex;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock mutex)
    (fun () ->
      match Hashtbl.find_opt held id with
      | Some (_, depth) ->
          incr depth;
          true
      | None -> (
          try
            let fd = open_lock id in
            if try_lock fd then begin
              (try
                 ignore (Unix.lseek fd 0 Unix.SEEK_SET);
                 ignore (Unix.ftruncate fd 0);
                 let pid = string_of_int (Unix.getpid ()) in
                 ignore (Unix.write_substring fd pid 0 (String.length pid))
               with _ -> ());
              clear_interrupt id;
              Hashtbl.replace held id (fd, ref 1);
              true
            end
            else begin
              Unix.close fd;
              false
            end
          with _ ->
            (* Locking unavailable (read-only state dir, exotic
               fs): fall back to process-local ownership rather
               than refusing to run at all. *)
            true))

let release id =
  Mutex.lock mutex;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock mutex)
    (fun () ->
      match Hashtbl.find_opt held id with
      | Some (fd, depth) ->
          decr depth;
          if !depth <= 0 then begin
            Hashtbl.remove held id;
            (try Unix.lockf fd Unix.F_ULOCK 0 with _ -> ());
            (try Unix.close fd with _ -> ())
          end
      | None -> ())

let owned_by_self id =
  Mutex.lock mutex;
  let owned = Hashtbl.mem held id in
  Mutex.unlock mutex;
  owned

let foreign_cache : (string, float * bool) Hashtbl.t = Hashtbl.create 8

(* Another process is driving this session right now. Cached
   briefly: tab status asks per frame. *)
let rec foreign_active id =
  if owned_by_self id then false
  else
    let now = Unix.gettimeofday () in
    match Hashtbl.find_opt foreign_cache id with
    | Some (at, value) when now -. at < 0.5 -> value
    | _ ->
        let value = foreign_active_uncached id in
        Hashtbl.replace foreign_cache id (now, value);
        value

and foreign_active_uncached id =
    try
      let fd = open_lock id in
      if try_lock fd then begin
        (try Unix.lockf fd Unix.F_ULOCK 0 with _ -> ());
        Unix.close fd;
        false
      end
      else begin
        Unix.close fd;
        true
      end
    with _ -> false

(* The pid the owner wrote into the lock file at acquire time. *)
let owner_pid id =
  try
    let ic = open_in (lock_path id) in
    let text =
      try really_input_string ic (in_channel_length ic)
      with _ -> ""
    in
    close_in ic;
    match int_of_string_opt (String.trim text) with
    | Some pid when pid > 1 -> Some pid
    | _ -> None
  with _ -> None

(* Ask the foreign owner to interrupt its turn, the replica
   equivalent of the original's shared-server session.interrupt
   from any terminal: without it a reopened terminal queues
   prompts behind a stuck/long foreign turn forever and esc does
   nothing (the local live phase is Idle), which reads as
   "session cannot continue". The owner installs a SIGUSR1
   handler that sets its drive interrupt flags. Only signal a
   pid that still holds the lock (foreign_active) and is not us. *)
let request_interrupt id =
  if owned_by_self id || not (foreign_active id) then false
  else
    match owner_pid id with
    | Some pid when pid <> Unix.getpid () ->
        let wrote =
          try
            mkdir_p (lock_dir ());
            let oc = open_out (interrupt_path id) in
            Printf.fprintf oc "%d %.3f" (Unix.getpid ())
              (Unix.gettimeofday ());
            close_out oc;
            true
          with _ -> false
        in
        (try Platform.Process.kill pid Platform.Process.Usr1 with _ -> ());
        wrote
    | _ -> false
