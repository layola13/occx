(* Platform process spawning (Windows stage 2).

   [Unix.fork] does not exist on Windows (mingw OCaml raises
   [Failure "Unix.fork not implemented"]), so every fork+exec site
   goes through [spawn] instead:

   - Unix: the exact historical fork+dup2+exec shape (setsid,
     chdir, exec failure exits 127 in the child), so Linux/macOS
     behaviour is unchanged.
   - Windows: [Unix.create_process_env] (CreateProcess).  There is
     no setsid (ignored), no per-child cwd in the OCaml API (the
     parent chdirs under a lock for the duration of the spawn --
     the window is one CreateProcess call), and an exec failure
     raises [Unix.Unix_error] in the parent instead of exiting
     127 in the child; callers that need the 127 shape catch it.

   Pipe/console readiness: [Unix.select] on Windows only works
   on sockets, never on pipes or the console.  [select] below is
   the pipe-safe replacement for the transport/sqlite paths and
   the console-safe replacement for TUI stdin (stage 3): on Unix
   it is [Unix.select] verbatim; on Windows pipe fds are polled
   with PeekNamedPipe and console fds with PeekConsoleInput
   (spawn_stubs.c) in short slices while socket fds go through
   [Unix.select] with a zero timeout per slice.  Regular files
   and character devices (NUL) are always readable, as POSIX
   select reports them. *)

let is_windows = Sys.os_type = "Win32"

let devnull_path = if is_windows then "NUL" else "/dev/null"

let open_devnull ?(perm = 0o666) flags = Unix.openfile devnull_path flags perm

(* CSPRNG bytes: BCryptGenRandom on Windows (no /dev/urandom
   there -- opening it crashed bare startup on real hardware),
   /dev/urandom read loop on POSIX.  Raises Failure on error. *)
external random_bytes : int -> bytes = "caml_spawn_random_bytes"

external fd_is_pipe : Unix.file_descr -> bool = "caml_spawn_fd_is_pipe"

(* 0 other/socket, 1 pipe, 2 console, 3 always-ready (disk/char) *)
external fd_kind : Unix.file_descr -> int = "caml_spawn_fd_kind"

external pipe_available : Unix.file_descr -> bool
  = "caml_spawn_pipe_available"

external console_available : Unix.file_descr -> bool
  = "caml_spawn_console_available"

(* Windows existence probe (OpenProcess + zero-timeout wait in
   spawn_stubs.c); see the kill section below for why the POSIX
   [Unix.kill pid 0] shape cannot be used there. *)
external process_alive : int -> bool = "caml_spawn_process_alive"

(* Real Windows pid for a Spawn.spawn pid (which is the process
   HANDLE value on Win32, kept so Unix.waitpid works), 0 when
   the value is not a process handle (external real pid), and
   the identity on Unix. *)
external real_pid : int -> int = "caml_spawn_real_pid"

let cwd_mutex = Mutex.create ()

let with_cwd ?(optional = false) cwd f =
  match cwd with
  | None -> f ()
  | Some dir ->
      Mutex.lock cwd_mutex;
      Fun.protect
        ~finally:(fun () -> Mutex.unlock cwd_mutex)
        (fun () ->
          let old = Sys.getcwd () in
          match Unix.chdir dir with
          | () ->
              Fun.protect
                ~finally:(fun () -> try Unix.chdir old with _ -> ())
                f
          | exception Unix.Unix_error (error, _, _) ->
              if optional then f ()
              else raise (Unix.Unix_error (error, "chdir", dir)))

let spawn ?env ?cwd ?(cwd_optional = false) ?(setsid = false)
    ?(search_path = true) ?exec_fail_message ~prog ~argv ~stdin ~stdout
    ~stderr () =
  if is_windows then
    with_cwd ~optional:cwd_optional cwd (fun () ->
        Unix.create_process_env prog argv
          (Option.value env ~default:(Unix.environment ()))
          stdin stdout stderr)
  else
    match Unix.fork () with
    | 0 ->
        (try
           if setsid then ignore (Unix.setsid ());
           (match cwd with
            | None -> ()
            | Some dir -> (
                try Unix.chdir dir
                with Unix.Unix_error _ ->
                  if not cwd_optional then Unix._exit 127));
           Unix.dup2 stdin Unix.stdin;
           Unix.dup2 stdout Unix.stdout;
           Unix.dup2 stderr Unix.stderr;
           (match (env, search_path) with
            | Some env, true -> Unix.execvpe prog argv env
            | Some env, false -> Unix.execve prog argv env
            | None, true -> Unix.execvp prog argv
            | None, false -> Unix.execv prog argv)
         with exn ->
           (* Report on the child's stderr (often a pipe the
              parent reads) so exec failure is not a bare EOF. *)
           (match exec_fail_message with
            | Some make -> (
                try
                  let message = make exn ^ "\n" in
                  ignore
                    (Unix.write Unix.stderr
                       (Bytes.unsafe_of_string message)
                       0 (String.length message))
                with _ -> ())
            | None -> ()));
        Unix._exit 127
    | pid -> pid

(* Double-fork detached work (migration): Unix keeps the exact
   double-fork; Windows has no fork, so the work runs on a thread
   in-process.  The work must therefore be self-contained and
   must not call [exit]. *)
let fork_detached f =
  if is_windows then ignore (Thread.create f ())
  else
    match Unix.fork () with
    | 0 -> (
        (match Unix.fork () with
         | 0 -> (try f () with _ -> ())
         | _pid -> ()
         | exception Unix.Unix_error _ -> ());
        Unix._exit 0)
    | pid -> (try ignore (Unix.waitpid [] pid) with _ -> ())
    | exception Unix.Unix_error _ -> ()

(* Fork a child running [f] (daemon-in-process): Unix only.
   Windows raises [Failure]; callers must have a re-exec path
   there (pty daemon re-execs the opencode binary). *)
let fork_child f =
  if is_windows then failwith "Unix.fork not implemented"
  else
    match Unix.fork () with
    | 0 ->
        (try f () with _ -> ());
        Unix._exit 0
    | pid -> pid

(* ---------- kill: signal mapping + process-tree kill ----------

   Windows has no POSIX signals and no process groups, and the
   [Sys.sig*] numbers for signals Windows does not have (sigkill,
   sighup, sigusr1, sigtstp, ...) collapse to one unavailable
   value there, so an [int] signal cannot tell "kill it" from
   "interrupt its turn" (session_claim's SIGUSR1) once compiled
   for Win32.  Callers therefore name the signal with this type;
   on Unix it maps straight back to the [Sys] number and [kill]
   is [Unix.kill] verbatim (negative pid = process group, pid 0
   = own group, signal 0 = existence probe), so Linux behaviour
   is unchanged.

   Windows mapping (original cross-spawn-spawner killGroup /
   killOne): a terminating signal (Term/Kill/Int/Hup) ends the
   process -- [kill] terminates just it (TerminateProcess via
   [Unix.kill] with SIGKILL, [taskkill /F] as fallback), and
   [kill_tree] runs [taskkill /pid <pid> /T /F] whatever the
   terminating signal was, falling back to terminating the root
   alone when taskkill fails (already-dead root, no taskkill).
   [Probe] is the existence check: OCaml's Win32 [Unix.kill]
   implements only [Sys.sigkill] -- [Unix.kill pid 0] and
   [Unix.kill pid Sys.sigterm] raise EINVAL there -- so the
   probe goes through [process_alive] (OpenProcess + wait) and
   single-process termination through [Unix.kill pid
   Sys.sigkill] (TerminateProcess).  Usr1/Tstp have no Windows
   equivalent and raise [Unix_error (EINVAL, "kill", _)] instead
   of silently terminating the target -- callers already catch
   [Unix_error] around these (session_claim then reports the
   interrupt as not delivered, terminal.suspend is non-Windows).

   Negative-pid guard: a negative pid never reaches Win32 or
   taskkill.  [kill (-pid) signal] on Windows means the tree
   rooted at [pid], exactly what the Unix group kill meant for
   a setsid child; [kill_tree] requires a positive pid on every
   platform, and [kill 0 _] on Windows is a probe of self or
   EINVAL, never a group terminate. *)

type signal = Probe | Term | Kill | Int | Hup | Usr1 | Tstp | Number of int

let signal_number = function
  | Probe -> 0
  | Term -> Sys.sigterm
  | Kill -> Sys.sigkill
  | Int -> Sys.sigint
  | Hup -> Sys.sighup
  | Usr1 -> Sys.sigusr1
  | Tstp -> Sys.sigtstp
  | Number number -> number

type kill_action =
  | Probe_process
  | Terminate_process
  | Terminate_tree
  | Unsupported_signal

(* Pure Windows decision, testable on Linux: [tree] is the
   kill_tree shape, a negative [pid] is the group shape.  A
   [Number] is a raw [Sys] value from a variable-signal caller
   (pty/machine_link/service, which only ever build Term/Kill/
   Int/Hup): the POSIX numbers for HUP/INT/KILL/TERM and the
   collapsed unavailable value (negative) terminate, 0 probes,
   anything else (e.g. SIGUSR1's POSIX number) is unsupported. *)
let windows_kill_action ~tree pid signal =
  let terminating =
    match signal with
    | Term | Kill | Int | Hup -> true
    | Number number ->
        number < 0 || List.mem number [ 1; 2; 9; 15 ]
    | Probe | Usr1 | Tstp -> false
  in
  let probe =
    match signal with Probe | Number 0 -> true | _ -> false
  in
  if pid = 0 then if probe then Probe_process else Unsupported_signal
  else if probe then Probe_process
  else if not terminating then Unsupported_signal
  else if tree || pid < 0 then Terminate_tree
  else Terminate_process

(* Original argv order: taskkill /pid <pid> /T /F. *)
let taskkill_argv ~tree pid =
  if tree then [| "taskkill"; "/pid"; string_of_int pid; "/T"; "/F" |]
  else [| "taskkill"; "/pid"; string_of_int pid; "/F" |]

let run_taskkill ~tree pid =
  (* taskkill needs the real pid; a spawn pid is the process
     handle value on Windows (see real_pid). *)
  let pid = match real_pid pid with 0 -> pid | real -> real in
  let devnull = open_devnull [ Unix.O_RDWR ] in
  match
    spawn ~prog:"taskkill" ~argv:(taskkill_argv ~tree pid)
      ~stdin:devnull ~stdout:devnull ~stderr:devnull ()
  with
  | child ->
      Unix.close devnull;
      (match Unix.waitpid [] child with
       | _, Unix.WEXITED 0 -> true
       | _ -> false
       | exception Unix.Unix_error _ -> false)
  | exception Unix.Unix_error _ ->
      Unix.close devnull;
      false

let terminate_one_windows pid =
  (* Sigkill is the one signal Win32 Unix.kill implements
     (TerminateProcess); sigterm raises EINVAL there. *)
  match Unix.kill pid Sys.sigkill with
  | () -> true
  | exception Unix.Unix_error _ -> run_taskkill ~tree:false pid

let probe_windows pid =
  if pid <> 0 && not (process_alive (abs pid)) then
    raise (Unix.Unix_error (Unix.ESRCH, "kill", string_of_int pid))

let kill_tree_windows pid =
  run_taskkill ~tree:true pid || terminate_one_windows pid

let kill pid signal =
  Debug_log.logf "spawn kill pid=%d signal=%d own=%d stack=%s" pid
    (signal_number signal) (Unix.getpid ())
    (Printexc.raw_backtrace_to_string (Printexc.get_callstack 8));
  if not is_windows then Unix.kill pid (signal_number signal)
  else
    match windows_kill_action ~tree:false pid signal with
    | Probe_process -> probe_windows pid
    | Terminate_process ->
        if not (terminate_one_windows pid) then
          raise (Unix.Unix_error (Unix.ESRCH, "kill", string_of_int pid))
    | Terminate_tree ->
        if not (kill_tree_windows (-pid)) then
          raise (Unix.Unix_error (Unix.ESRCH, "kill", string_of_int pid))
    | Unsupported_signal ->
        raise (Unix.Unix_error (Unix.EINVAL, "kill", string_of_int pid))

(* Process-group/tree kill for a setsid child: Unix signals the
   group then the leader (each best-effort, as the historical
   pairs did); Windows taskkills the tree with the root-only
   fallback.  Best-effort once the signal is a terminating one:
   an already-dead tree is not an error for cancel/stop paths.
   [pid] must be positive -- a group/tree root, never 0 or a
   pre-negated group id. *)
let kill_tree pid signal =
  Debug_log.logf "spawn kill_tree pid=%d signal=%d own=%d stack=%s" pid
    (signal_number signal) (Unix.getpid ())
    (Printexc.raw_backtrace_to_string (Printexc.get_callstack 8));
  if pid <= 0 then
    raise (Unix.Unix_error (Unix.EINVAL, "kill", string_of_int pid))
  else if not is_windows then begin
    (try Unix.kill (-pid) (signal_number signal) with _ -> ());
    try Unix.kill pid (signal_number signal) with _ -> ()
  end
  else
    match windows_kill_action ~tree:true pid signal with
    | Probe_process -> probe_windows pid
    | Terminate_tree | Terminate_process -> ignore (kill_tree_windows pid)
    | Unsupported_signal ->
        raise (Unix.Unix_error (Unix.EINVAL, "kill", string_of_int pid))

(* Pipe/console-safe select.  Returns (readable, writable,
   exceptional) like [Unix.select].  On Windows a console reader
   is readable only when a queued input record will produce
   bytes on read (key-down/mouse; resize/focus/key-up records
   are discarded by the stub and resize is polled by size), so
   a caller that then reads never blocks past its timeout. *)
let select readers writers except timeout =
  if not is_windows then Unix.select readers writers except timeout
  else
    let deadline =
      if timeout < 0. then infinity else Unix.gettimeofday () +. timeout
    in
    (* Classify by probing Unix.select itself: GetFileType on a
       Winsock socket can report FILE_TYPE_PIPE, which made
       fd_kind call listening/client sockets pipes and
       PeekNamedPipe never reported them readable, so serve
       never accepted (CI gate POST hung 30s).  A socket answers
       a zero-timeout select; a pipe/console/file raises. *)
    let probe fd =
      try
        let r, w, e = Unix.select [ fd ] [ fd ] [ fd ] 0.0 in
        `Socket (r <> [], w <> [], e <> [])
      with Unix.Unix_error _ -> `Polled
    in
    let rec loop () =
      let readable = ref [] and writable = ref [] and exceptional = ref [] in
      List.iter
        (fun fd ->
          match probe fd with
          | `Socket (true, _, _) -> readable := fd :: !readable
          | `Socket _ -> ()
          | `Polled ->
              let ready =
                match fd_kind fd with
                | 1 -> pipe_available fd
                | 2 -> console_available fd
                | _ -> true
              in
              if ready then readable := fd :: !readable)
        readers;
      List.iter
        (fun fd ->
          match probe fd with
          | `Socket (_, true, _) -> writable := fd :: !writable
          | `Socket _ -> ()
          | `Polled ->
              (* Pipe/console/disk writers have no readiness query
                 without blocking; report them writable. *)
              writable := fd :: !writable)
        writers;
      List.iter
        (fun fd ->
          match probe fd with
          | `Socket (_, _, true) -> exceptional := fd :: !exceptional
          | _ -> ())
        except;
      if !readable <> [] || !writable <> [] || !exceptional <> [] then
        (!readable, !writable, !exceptional)
      else if Unix.gettimeofday () >= deadline then ([], [], [])
      else begin
        Thread.delay 0.005;
        loop ()
      end
    in
    loop ()

(* [Unix.set_nonblock] on a Windows pipe is not supported; the
   pipe-safe [select] above is the readiness mechanism there. *)
let set_nonblock fd = if not is_windows then Unix.set_nonblock fd

(* Socket read/write timeout in seconds.  OCaml win32unix passes
   a struct timeval to setsockopt, but Windows SO_RCVTIMEO /
   SO_SNDTIMEO expect a DWORD millisecond count and read tv_sec
   as milliseconds (60.0 -> 60ms, CI gate ETIMEDOUT); encode the
   millisecond count in the tv_sec field there. *)
let set_sockopt_timeout fd option secs =
  let value =
    if is_windows then float_of_int (int_of_float (secs *. 1000.))
    else secs
  in
  Unix.setsockopt_float fd option value
