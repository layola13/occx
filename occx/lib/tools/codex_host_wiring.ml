(* Host wiring body semantics (tools side, round 10): the
   syscall / driver / engine layer beneath the round-9 live
   objects, transcribed 1:1 as explicit plans, sequences and
   state machines over injected results. Nothing is spawned,
   opened, connected or run here (hard rule); every ordering,
   flag, errno classification and error wording below is the
   upstream one, so the integrator wires real effects 1:1.

   Upstream, by section:
   1. process spawn: utils/pty/src/{child_command,posix_child,
      child,child_reaper,process_group,linux_process_group}.rs,
      exec-server/src/fs_sandbox.rs spawn_command,
      rmcp-client/src/stdio_server_launcher.rs command build.
   2. sockets: exec-server/src/server/transport.rs (axum
      listener), exec-server/src/connection.rs (stdio/websocket
      JsonRpcConnection bodies), exec-server/src/client_
      transport.rs websocket config, rmcp-client/src/
      parent_socket.rs.
   3. HTTP: http-client/src/client_builder.rs reqwest builder
      body, rmcp-client/src/{http_client_adapter,
      oauth_http_client}.rs redirect/timeout wiring.
   4. SQLite driver: state/src/sqlite.rs + sqlite/{connection,
      busy_retry}.rs (sqlx options, PRAGMA sequence, pool
      variants, busy codes).
   5. image codec: utils/image/src/{lib,sanitizer}.rs bodies
      (guess/decode/metadata/resize/encode stage order).
   6. V8 host: code-mode-runtime/src/v8_init.rs + runtime/
      mod.rs isolate/thread/command-loop wiring.

   ococ reuse: real process execution already reuses the ococ
   forkpty engine unchanged in codex_exec.ml (killpg stub,
   dup2 wiring); ococ lib/{sqlite_store,image_resize,
   http_engine,websocket,pty_socket}.ml carry opencode shapes
   (sqlite3 CLI child, ffmpeg engine, Bun-shaped transport)
   and are not reused for codex host semantics. Image format
   type and preserve decision reuse Codex_image_decision
   unchanged (round-10 Gif fix lives there). *)

module Decision = Codex_image_decision

(* ============================================================ *)
(* 1. Process spawn body                                        *)
(* ============================================================ *)

(* ---- child_command.rs: Command defaults ---- *)

type process_mode =
  | Process_inherit (* parent session/group/ctty *)
  | Process_new_group (* group led by child, same session *)
  | Process_new_session (* setsid, detached from ctty *)

type descriptor_policy = Descriptors_inherit | Descriptors_explicit
type spawn_fallback = Fallback_compatible | Fallback_return_error
type child_drop_policy = Drop_kill_and_reap | Drop_reap_only

type child_stdin = Stdin_piped | Stdin_null | Stdin_file of int

(* Command::new: env_clear, kill_on_drop(true), piped
   stdin/stdout/stderr, CREATE_NO_WINDOW on Windows; defaults
   Inherit / Inherit / Compatible / Piped / KillAndReap. *)
type spawn_command = {
  program : string;
  args : string list;
  arg0 : string option;
  env : (string * string option) list; (* None = removal *)
  cwd : string option;
  process_mode : process_mode;
  descriptor_policy : descriptor_policy;
  fallback : spawn_fallback;
  stdin : child_stdin;
  drop_policy : child_drop_policy;
  inherited_fds : int list;
  terminate_on_parent_death : bool; (* linux parent_pid set *)
  stdout_file : int option;
  stderr_file : int option;
}

let spawn_command_new program =
  { program; args = []; arg0 = None; env = []; cwd = None;
    process_mode = Process_inherit;
    descriptor_policy = Descriptors_inherit;
    fallback = Fallback_compatible; stdin = Stdin_piped;
    drop_policy = Drop_kill_and_reap; inherited_fds = [];
    terminate_on_parent_death = false; stdout_file = None;
    stderr_file = None }

let spawn_env_cleared = true
let spawn_kill_on_drop_default = true
let spawn_windows_creation_flags = [ "CREATE_NO_WINDOW" ]

let kill_on_drop_of_drop_policy = function
  | Drop_kill_and_reap -> true
  | Drop_reap_only -> false

(* saw_nul: program/arg/cwd/arg0 containing a NUL byte is
   remembered even though std replaces it with a placeholder;
   validate() rejects before any spawn attempt. *)
let contains_nul s = String.contains s '\000'

let spawn_saw_nul cmd =
  contains_nul cmd.program
  || List.exists contains_nul cmd.args
  || (match cmd.cwd with Some c -> contains_nul c | None -> false)
  || (match cmd.arg0 with Some a -> contains_nul a | None -> false)

let spawn_validate cmd =
  if spawn_saw_nul cmd then
    Error ( "InvalidInput", "nul byte found in provided data" )
  else Ok ()

(* preserve_fds: keep only fds > STDERR with F_GETFD success
   and FD_CLOEXEC clear; never duplicated or closed (closing
   even a duplicate releases POSIX record locks).
   inherit_fds: verbatim list, CLOEXEC included. *)
let preserve_fds_filter ~getfd_flags fds =
  List.filter
    (fun fd ->
      fd > 2
      &&
      match getfd_flags fd with
      | Some flags -> flags land 1 (* FD_CLOEXEC *) = 0
      | None -> false)
    fds

let inherit_fds_verbatim fds = fds

(* ---- native (posix_spawn) vs Tokio compatibility backend ---- *)

type spawn_platform = Platform_linux_gnu | Platform_linux_musl
  | Platform_macos | Platform_other_unix | Platform_windows

(* use_native gate in Command::spawn. macOS: relative program,
   Explicit descriptors, ReturnError fallback, NewSession, or
   inherited fds. Linux: NewSession without parent-death.
   Empty program never native. NativeChild::spawn may still
   return Ok(None) -> compatibility backend. *)
let spawn_use_native ~platform cmd =
  if cmd.program = "" then false
  else
    match platform with
    | Platform_macos ->
        (not (String.length cmd.program > 0 && cmd.program.[0] = '/'))
        || cmd.descriptor_policy = Descriptors_explicit
        || cmd.fallback = Fallback_return_error
        || cmd.process_mode = Process_new_session
        || cmd.inherited_fds <> []
    | Platform_linux_gnu | Platform_linux_musl ->
        cmd.process_mode = Process_new_session
        && not cmd.terminate_on_parent_death
    | Platform_other_unix | Platform_windows -> false

(* NativeChild::spawn early Ok(None) exits, in order. *)
type native_spawn_bail =
  | Bail_linux_explicit_descriptors (* linux: policy <> Inherit *)
  | Bail_linux_search_without_child_path
      (* bare program, no PATH in child env: keep libc default *)
  | Bail_no_addchdir_symbol (* glibc dlsym miss *)
  | Bail_macos_ebadf_file_action (* high fd, Compatible only *)
  | Bail_einval_spawnattr_flags (* Compatible only *)
  | Bail_path_too_long_compatible (* >= PATH_MAX, Compatible *)
  | Bail_compatible_result of int (* errno, see classifier *)

let native_bail_is_fallback = function
  | Bail_linux_explicit_descriptors
  | Bail_linux_search_without_child_path | Bail_no_addchdir_symbol
  | Bail_macos_ebadf_file_action | Bail_einval_spawnattr_flags
  | Bail_path_too_long_compatible | Bail_compatible_result _ ->
      true

(* Errno numbers (Linux) used by the classifiers below. *)
let errno_enoent = 2
let errno_eacces = 13
let errno_echild = 10
let errno_einval = 22
let errno_enametoolong = 36
let errno_enoexec = 8
let errno_eperm = 1
let errno_ebadf = 9
let errno_esrch = 3
let errno_eintr = 4
let errno_enotdir = 20
let errno_eloop = 40
let errno_estale = 116
let errno_enodev = 19
let errno_etimedout = 110
let path_max = 4096

(* PATH search loop: keep trying the next directory on these
   errnos; any other result breaks. macOS adds ELOOP/
   ENAMETOOLONG, linux-gnu adds ESTALE/ENODEV/ETIMEDOUT. *)
let path_search_continues ~platform errno =
  errno = errno_enoent || errno = errno_enotdir
  || errno = errno_eacces
  || (platform = Platform_macos
      && (errno = errno_eloop || errno = errno_enametoolong))
  || (platform = Platform_linux_gnu
      && (errno = errno_estale || errno = errno_enodev
          || errno = errno_etimedout))

(* After the spawn result: Compatible fallback retries through
   Tokio on ENOEXEC (shell fallback), any failed PATH search,
   or NewSession EINVAL/EPERM. ReturnError propagates. *)
let native_result_falls_back ~fallback ~search_path ~process_mode
    errno =
  fallback = Fallback_compatible && errno <> 0
  && (errno = errno_enoexec
      || search_path
      || (process_mode = Process_new_session
          && (errno = errno_einval || errno = errno_eperm)))

(* Manual child-PATH search (posix_spawnp would use the
   parent's PATH): unset PATH defaults to /usr/bin:/bin;
   empty entry becomes "." on macOS only; spelling preserved
   for shebang interpreters incl. trailing slashes; candidate
   >= PATH_MAX is ENAMETOOLONG (or fallback). *)
let path_search_default = "/usr/bin:/bin"

let path_candidate ~platform ~directory ~program =
  let directory =
    if directory = "" && platform = Platform_macos then "."
    else directory
  in
  let joined =
    if directory = "" then program
    else directory ^ "/" ^ program
  in
  if String.length joined >= path_max then
    Error errno_enametoolong
  else Ok joined

let split_child_path path =
  (* std::env::split_paths: ':' separated, empty entries kept *)
  String.split_on_char ':' path

(* argv/envp construction: argv[0] is arg0 or the program
   spelling verbatim; env entries with None value dropped,
   "key=value" joined; NUL in any C string is InvalidInput
   "nul byte in MCP command" (c_string). *)
let spawn_argv cmd =
  (match cmd.arg0 with Some a -> a | None -> cmd.program)
  :: cmd.args

let spawn_envp cmd =
  List.filter_map
    (fun (k, v) ->
      match v with Some v -> Some (k ^ "=" ^ v) | None -> None)
    cmd.env

let c_string_error = ("InvalidInput", "nul byte in MCP command")

(* stdio wiring plan: stdin Piped = io::pipe (reader to child,
   writer kept as ChildStdin), Null = /dev/null open, File =
   try_clone; stdout/stderr file = try_clone else pipe.
   child_fd raises every child end above stdio via
   F_DUPFD_CLOEXEC with minimum 3 so dup2 cannot clobber. *)
type spawn_stdio_plan = {
  stdin_source : [ `Pipe_reader | `Dev_null | `Cloned_fd of int ];
  parent_stdin_writer : bool;
  stdout_source : [ `Pipe_writer | `Cloned_fd of int ];
  parent_stdout_reader : bool;
  stderr_source : [ `Pipe_writer | `Cloned_fd of int ];
  parent_stderr_reader : bool;
  child_fds_minimum : int; (* F_DUPFD_CLOEXEC floor *)
}

let spawn_stdio_plan cmd =
  let stdin_source, parent_stdin_writer =
    match cmd.stdin with
    | Stdin_piped -> (`Pipe_reader, true)
    | Stdin_null -> (`Dev_null, false)
    | Stdin_file fd -> (`Cloned_fd fd, false)
  in
  let out file =
    match file with
    | Some fd -> (`Cloned_fd fd, false)
    | None -> (`Pipe_writer, true)
  in
  let stdout_source, parent_stdout_reader = out cmd.stdout_file in
  let stderr_source, parent_stderr_reader = out cmd.stderr_file in
  { stdin_source; parent_stdin_writer; stdout_source;
    parent_stdout_reader; stderr_source; parent_stderr_reader;
    child_fds_minimum = 3 }

(* posix_spawn file actions + attributes, in build order:
   addchdir(cwd)?, adddup2 child ends onto 0/1/2, inherited
   fds (macOS addinherit_np, linux adddup2 fd->fd), pgroup
   attr for NewGroup, SIGPIPE in sigdefault set, flags =
   group | descriptor (macOS Explicit = POSIX_SPAWN_CLOEXEC_
   DEFAULT) | POSIX_SPAWN_SETSIGDEF. SIGCHLD subscribed
   BEFORE spawn so an instant exit cannot be missed; reaper
   sender reserved before spawn for ReapOnly. *)
type spawn_file_action =
  | Action_chdir of string
  | Action_dup2 of { source : int; target : int }
  | Action_inherit_np of int

let spawn_file_actions ~platform cmd ~child_fds =
  let chdir =
    match cmd.cwd with Some cwd -> [ Action_chdir cwd ] | None -> []
  in
  let stdio =
    List.mapi
      (fun target source -> Action_dup2 { source; target })
      child_fds
  in
  let inherited =
    List.map
      (fun fd ->
        match platform with
        | Platform_macos -> Action_inherit_np fd
        | _ -> Action_dup2 { source = fd; target = fd })
      cmd.inherited_fds
  in
  chdir @ stdio @ inherited

let posix_spawn_setsid_macos = 0x0400

let spawn_attr_flags ~platform cmd =
  let group =
    match cmd.process_mode with
    | Process_inherit -> []
    | Process_new_group -> [ "POSIX_SPAWN_SETPGROUP" ]
    | Process_new_session -> [ "POSIX_SPAWN_SETSID" ]
  in
  let descriptor =
    match (platform, cmd.descriptor_policy) with
    | Platform_macos, Descriptors_explicit ->
        [ "POSIX_SPAWN_CLOEXEC_DEFAULT" ]
    | _ -> []
  in
  group @ descriptor @ [ "POSIX_SPAWN_SETSIGDEF" ]

let spawn_sigdefault = [ "SIGPIPE" ]
let spawn_subscribe_sigchld_before_spawn = true
let spawn_reserve_reaper_before_spawn = Drop_reap_only

(* ---- compatibility (Tokio/std fork) backend body ---- *)

(* Order: validate, NewGroup -> process_group(0), native
   attempt, stdin Stdio mapping, pre_exec hook installed iff
   new_session || explicit_fds || inherited <> [] ||
   parent_pid set; hook body order: detach_from_tty,
   set_parent_death_signal, close_inherited_fds_except,
   make_fds_inheritable. stdout/stderr files override pipes.
   Reaper sender reserved before inner.spawn for ReapOnly. *)
type pre_exec_step =
  | Pre_exec_detach_from_tty
  | Pre_exec_parent_death_signal
  | Pre_exec_close_inherited_except of int list
  | Pre_exec_make_inheritable of int list

let pre_exec_steps cmd =
  let needed =
    cmd.process_mode = Process_new_session
    || cmd.descriptor_policy = Descriptors_explicit
    || cmd.inherited_fds <> []
    || cmd.terminate_on_parent_death
  in
  if not needed then []
  else
    (if cmd.process_mode = Process_new_session then
       [ Pre_exec_detach_from_tty ]
     else [])
    @ (if cmd.terminate_on_parent_death then
         [ Pre_exec_parent_death_signal ]
       else [])
    @ (if cmd.descriptor_policy = Descriptors_explicit then
         [ Pre_exec_close_inherited_except cmd.inherited_fds ]
       else [])
    @ [ Pre_exec_make_inheritable cmd.inherited_fds ]

(* process_group.rs bodies: detach = setsid, EPERM tolerated
   only when already group leader (fallback setpgid(0,0) in
   round-5 pty edges); parent-death = prctl(PR_SET_PDEATHSIG,
   SIGTERM) then getppid re-check, raise(SIGTERM) if changed;
   non-linux set_parent_death_signal is a no-op Ok. *)
let parent_death_signal = 15 (* SIGTERM *)
let cancellation_termination_grace_ms = 50

type group_signal = Group_sigint | Group_sigterm | Group_sigkill

let group_signal_number = function
  | Group_sigint -> 2
  | Group_sigterm -> 15
  | Group_sigkill -> 9

(* signal_process_group_id: killpg; ESRCH = Ok(false) for
   terminate (delivered flag), other errors propagate;
   macOS retries denied signals against group members. *)
let group_signal_outcome ~errno =
  if errno = 0 then `Delivered
  else if errno = errno_esrch then `No_such_group
  else `Error errno

(* linux_process_group.rs: pidfd_open(pid, 0) then
   pidfd_send_signal with PIDFD_SIGNAL_PROCESS_GROUP; SIGTERM,
   wait grace, SIGKILL; unsupported kernel -> Ok(false) so the
   caller falls back to killpg. Works after leader exit. *)
type pidfd_terminate_step =
  | Pidfd_open of int
  | Pidfd_send_group of group_signal
  | Pidfd_wait_grace_ms of int
  | Pidfd_unsupported_fallback_killpg

let pidfd_terminate_plan ~pid ~term_grace_ms =
  [ Pidfd_open pid; Pidfd_send_group Group_sigterm;
    Pidfd_wait_grace_ms term_grace_ms;
    Pidfd_send_group Group_sigkill ]

(* wait_for_process_group_exit: poll killpg(pgid, 0) until
   ESRCH or grace expiry. *)
let group_exit_probe_signal = 0

(* ---- child ownership: try_wait / wait / kill / drop ---- *)

type child_kind = Child_native | Child_tokio | Child_tokio_reap_only

(* NativeChild: pid owned until reaped; try_wait caches
   status, ECHILD relinquishes pid (reuse guard); wait loops
   try_wait + SIGCHLD recv, Interrupted retries, closed
   SIGCHLD stream = Other "SIGCHLD stream closed"; kill =
   SIGKILL (ESRCH tolerated) then wait. *)
let sigchld_closed_error = ("Other", "SIGCHLD stream closed")

type native_wait_step =
  | Wait_try_waitpid_wnohang
  | Wait_await_sigchld
  | Wait_done of int (* raw status *)
  | Wait_error of int

let native_wait_step ~try_wait_result =
  match try_wait_result with
  | `Exited status -> Wait_done status
  | `Running -> Wait_await_sigchld
  | `Error errno when errno = errno_eintr ->
      Wait_try_waitpid_wnohang
  | `Error errno -> Wait_error errno

let native_kill_tolerates_esrch = true

(* Drop: try_wait first; ReapOnly hands pid/child to shared
   reaper; KillAndReap SIGKILLs then reaps on a fresh
   "codex-child-reaper" thread, inline if thread spawn fails
   (never a zombie). TokioReapOnly drop sends to reaper;
   plain Tokio drop is kill_on_drop. wait() closes retained
   stdin first; wait_with_output drains both pipes while
   waiting; transferred child errors "child already
   transferred to reaper". *)
let child_reaper_thread_name = "codex-child-reaper"
let transferred_child_error =
  ("Other", "child already transferred to reaper")

type child_drop_action =
  | Drop_send_to_reaper
  | Drop_sigkill_then_reaper_thread
  | Drop_sigkill_then_inline_reap
  | Drop_kill_on_drop
  | Drop_nothing_already_reaped

let child_drop_action ~kind ~already_reaped ~reaper_thread_spawned =
  if already_reaped then Drop_nothing_already_reaped
  else
    match kind with
    | Child_tokio_reap_only -> Drop_send_to_reaper
    | Child_tokio -> Drop_kill_on_drop
    | Child_native ->
        if reaper_thread_spawned then
          Drop_sigkill_then_reaper_thread
        else Drop_sigkill_then_inline_reap

(* child_reaper.rs shared worker: one thread for the process
   lifetime, sender reserved pre-launch; batch 64, 10ms
   recv_timeout amortization; retain only still-running
   (waitpid WNOHANG = 0 or EINTR; Tokio try_wait None/EINTR);
   receiver disconnect with empty pending exits. *)
let reaper_batch_size = 64
let reaper_recv_timeout_ms = 10

let reaper_retains ~waitpid_result ~errno =
  waitpid_result = 0
  || (waitpid_result = -1 && errno = errno_eintr)

(* ---- concrete spawn call sites ---- *)

(* fs_sandbox.rs spawn_command: empty program+args is
   invalid_request "fs sandbox command was empty"; inherit
   attached fds + arg0 (unix), cwd required (PathUri ->
   abs path, io_error), non-inheritable env vars retained
   out, stdin as given, fallback ReturnError (known
   executable, no fork retry), macOS Explicit descriptors. *)
let fs_helper_empty_command_error = "fs sandbox command was empty"

let fs_helper_spawn_command ~program ~args ~attached_fds ~arg0
    ~cwd ~env ~stdin ~platform =
  let cmd = spawn_command_new program in
  { cmd with args; arg0; cwd = Some cwd; env; stdin;
    inherited_fds = attached_fds;
    fallback = Fallback_return_error;
    descriptor_policy =
      (if platform = Platform_macos then Descriptors_explicit
       else Descriptors_inherit) }

(* stdio_server_launcher.rs command build: resolved program,
   current_dir(cwd), envs, args; Windows JobObject created
   without breakaway, prepare_suspended_spawn before spawn,
   assign_and_resume after; spawn on spawn_blocking (async
   caller may cancel mid-spawn); local_stdio_io::spawn. *)
type mcp_stdio_spawn_plan = {
  resolved_program : string;
  cwd : string;
  env_count : int;
  arg_count : int;
  windows_job_suspended : bool;
  blocking_worker : bool;
}

let mcp_stdio_spawn_plan ~resolved_program ~cwd ~envs ~args
    ~platform =
  { resolved_program; cwd; env_count = List.length envs;
    arg_count = List.length args;
    windows_job_suspended = (platform = Platform_windows);
    blocking_worker = true }

(* ============================================================ *)
(* 2. Sockets body                                              *)
(* ============================================================ *)

(* ---- exec-server listener (server/transport.rs) ---- *)

(* TcpListener::bind(bind_address), local_addr read back,
   processor built, info log + println "ws://{local_addr}"
   flushed to stdout (the parent discovers the port there),
   then axum serve with graceful shutdown only for the noise
   listener (plain listener shutdown future pends forever). *)
type ws_listener_step =
  | Listener_bind
  | Listener_local_addr
  | Listener_build_processor
  | Listener_print_ws_url_flush
  | Listener_serve_axum

let ws_listener_steps =
  [ Listener_bind; Listener_local_addr; Listener_build_processor;
    Listener_print_ws_url_flush; Listener_serve_axum ]

let ws_listener_announce local_addr = "ws://" ^ local_addr
let ws_listener_log local_addr =
  "codex-exec-server listening on ws://" ^ local_addr
let stdio_listener_log = "codex-exec-server listening on stdio"

(* Router: "/" any-method upgrade, "/readyz" GET -> 200,
   Origin-reject middleware layered over both (403 + warn
   with method/uri), ConnectInfo<SocketAddr> peer address. *)
type ws_route = Route_upgrade_root | Route_readyz

let ws_routes = [ ("/", Route_upgrade_root); ("/readyz", Route_readyz) ]
let readyz_status = 200
let origin_reject_status = 403
let origin_reject_log =
  "rejecting exec-server websocket listener request with Origin header"

(* Upgrade handler order: authorize_upgrade(headers, policy)
   -> (status, message) on error; noise only: try_acquire one
   of 64 permits else 503, max_message/max_frame =
   256KiB; task token registered before on_upgrade; response
   echoes x-request-id request header when present. Plain
   path: JsonRpcConnection::from_axum_websocket labelled
   "exec-server websocket {peer_addr}". *)
let noise_listener_permits = 64
let noise_ws_max_message_size = 256 * 1024
let noise_ws_max_frame_size = 256 * 1024
let noise_permit_exhausted_status = 503
let first_noise_authorization_timeout_secs = 20
let ws_request_id_header = "x-request-id"

let ws_upgrade_label peer_addr =
  "exec-server websocket " ^ peer_addr

type ws_upgrade_decision =
  | Upgrade_reject_auth of int * string
  | Upgrade_reject_no_permit
  | Upgrade_accept of { noise_caps : bool; echo_request_id : bool }

let ws_upgrade_decision ~auth_error ~is_noise ~permit_available
    ~has_request_id =
  match auth_error with
  | Some (status, message) -> Upgrade_reject_auth (status, message)
  | None ->
      if is_noise && not permit_available then
        Upgrade_reject_no_permit
      else
        Upgrade_accept
          { noise_caps = is_noise; echo_request_id = has_request_id }

(* Noise first-authorization race: run multiplexed env;
   authorized notify -> run to completion; 20s sleep ->
   shutdown.cancel() then still await run. *)
type noise_auth_race =
  | Noise_run_finished
  | Noise_authorized_run_to_completion
  | Noise_timeout_cancel_then_await

let noise_auth_race ~finished_first ~authorized_first =
  if finished_first then Noise_run_finished
  else if authorized_first then Noise_authorized_run_to_completion
  else Noise_timeout_cancel_then_await

(* Noise<->axum message mapping: Binary/Text/Ping/Pong pass
   through; Close/Frame collapse to Close(None) inbound,
   Close(None) outbound. *)
type ws_frame_kind =
  | Frame_text | Frame_binary | Frame_ping | Frame_pong
  | Frame_close | Frame_raw

let noise_to_axum_frame = function
  | Frame_close | Frame_raw -> Frame_close
  | k -> k

let axum_to_noise_frame = function Frame_close -> Frame_close | k -> k

(* ---- JsonRpcConnection bodies (connection.rs) ---- *)

let jsonrpc_channel_capacity = 128
let max_stdio_jsonrpc_message_len = 64 * 1024 * 1024
let max_client_inbound_request_len = 8 * 1024
let stdio_termination_grace_secs = 2
let websocket_keepalive_interval_secs = 30

(* stdio reader: BufReader, read_limit = max_len + 1 (one
   byte past so an unterminated oversized line is detected),
   newline-delimited JSON; client side additionally caps
   inbound requests at 8KiB (client_inbound_message_exceeded_
   limit). Writer: BufWriter, serialize + "\n" + flush per
   message. Events: Message / QueuedRequest (span + queued_at
   at receipt) / MalformedMessage / Disconnected. *)
let stdio_read_limit max_len = max_len + 1

type stdio_line_outcome =
  | Line_message
  | Line_malformed of string
  | Line_oversized
  | Line_eof_disconnected

let stdio_line_outcome ~len ~max_len ~parse_ok ~eof =
  if eof && len = 0 then Line_eof_disconnected
  else if len > max_len then Line_oversized
  else if parse_ok then Line_message
  else Line_malformed "malformed JSON-RPC message"

let client_inbound_exceeded ~len ~is_request =
  is_request && len > max_client_inbound_request_len

(* websocket reader: Text/Binary both parse as JSON-RPC,
   Close disconnects, Ping/Pong/Frame ignored (tungstenite
   auto-pong); writer sends Text frames; keepalive Ping
   (empty payload) every 30s on axum server sockets only
   (from_axum_websocket), none on client/direct sockets
   (ping_interval None; round-11 correction). *)
type ws_inbound_action =
  | Ws_parse_jsonrpc | Ws_disconnect | Ws_ignore

let ws_inbound_action = function
  | Frame_text | Frame_binary -> Ws_parse_jsonrpc
  | Frame_close -> Ws_disconnect
  | Frame_ping | Frame_pong | Frame_raw -> Ws_ignore

let ws_outbound_frame = Frame_text
let ws_keepalive_ping_payload_len = 0

let ws_ping_interval ~axum_server =
  if axum_server then Some websocket_keepalive_interval_secs else None

(* Client websocket config: WebSocketConfig::default()
   (tungstenite defaults: 64MiB max message, 16MiB max
   frame, no read buffer cap beyond defaults) -- the client
   rejects overlong requests itself at 8KiB but accepts
   large responses. *)
let client_ws_config_is_tungstenite_default = true

(* Stdio child supervisor: watch terminate flag (swap-once,
   Drop of handle also terminates); wait() first -> log +
   kill_process_tree; terminate first -> terminate tree,
   2s grace wait, then kill tree + wait. Tree kill: unix
   terminate/kill process group, on error warn + start_kill
   direct child; windows taskkill /PID n /T /F with null
   stdio, failure -> direct kill; no pid -> direct kill. *)
type stdio_supervisor_outcome =
  | Supervisor_child_exited_kill_tree
  | Supervisor_terminated_within_grace
  | Supervisor_grace_expired_kill_tree

let stdio_supervisor_outcome ~exited_first ~exited_within_grace =
  if exited_first then Supervisor_child_exited_kill_tree
  else if exited_within_grace then
    Supervisor_terminated_within_grace
  else Supervisor_grace_expired_kill_tree

let windows_taskkill_argv pid =
  [ "taskkill"; "/PID"; string_of_int pid; "/T"; "/F" ]

type tree_kill_plan =
  | Tree_kill_group of group_signal
  | Tree_kill_taskkill of int
  | Tree_kill_direct

let tree_kill_plan ~platform ~pid ~group_signal_failed signal =
  match pid with
  | None -> Tree_kill_direct
  | Some pid -> (
      match platform with
      | Platform_windows -> Tree_kill_taskkill pid
      | Platform_linux_gnu | Platform_linux_musl | Platform_macos
      | Platform_other_unix ->
          if group_signal_failed then Tree_kill_direct
          else Tree_kill_group signal)

(* ---- parent_socket.rs: authenticated unix socket ---- *)

(* Address supplied by host process, never by MCP declaration.
   is_launcher: advertised pid must be the immediate parent.
   connect (unix): absolute path + pid > 0 else InvalidInput
   wording; parent dir via symlink_metadata must be a dir,
   uid == geteuid, mode & 0o777 == 0o700 else PermissionDenied
   wording; UnixStream::connect; peer_cred pid == host pid
   and uid == euid else PermissionDenied wording. Checked on
   every connection. *)
let parent_socket_invalid_input =
  "MCP socket requires an absolute path and positive host PID"
let parent_socket_bad_dir =
  "MCP socket requires a user-owned directory with mode 0700"
let parent_socket_bad_peer =
  "MCP socket owner differs from launch host"

type parent_socket_check =
  | Parent_socket_ok
  | Parent_socket_invalid_input
  | Parent_socket_bad_dir
  | Parent_socket_bad_peer

let parent_socket_check ~path_absolute ~pid ~dir_is_dir ~dir_uid
    ~euid ~dir_mode ~peer_pid ~peer_uid =
  if (not path_absolute) || pid <= 0 then
    Parent_socket_invalid_input
  else if
    (not dir_is_dir) || dir_uid <> euid
    || dir_mode land 0o777 <> 0o700
  then Parent_socket_bad_dir
  else if peer_pid <> Some pid || peer_uid <> euid then
    Parent_socket_bad_peer
  else Parent_socket_ok

let parent_socket_is_launcher ~parent_pid ~advertised_pid =
  parent_pid = Some advertised_pid

(* ============================================================ *)
(* 3. HTTP body                                                 *)
(* ============================================================ *)

(* ---- http-client client_builder.rs: reqwest builder ---- *)

type tls_backend =
  | Tls_transport_default
  | Tls_rustls
  | Tls_macos_rustls_platform_verifier

type http_builder_config = {
  http2_prior_knowledge : bool;
  http2_keep_alive : (int * int) option; (* interval, timeout secs *)
  disable_pool_idle_timeout : bool;
  follow_redirects : bool;
  redirect_tracking : bool;
  connect_timeout_secs : int option;
  tls_backend : tls_backend;
  root_certificate : bool;
  client_identity : bool;
  unix_socket : string option;
  windows_named_pipe : string option;
  chatgpt_cookie_store : bool;
  proxy_routing : [ `Transport_default | `Direct ];
}

let http_builder_default =
  { http2_prior_knowledge = false; http2_keep_alive = None;
    disable_pool_idle_timeout = false; follow_redirects = true;
    redirect_tracking = false; connect_timeout_secs = None;
    tls_backend = Tls_transport_default; root_certificate = false;
    client_identity = false; unix_socket = None;
    windows_named_pipe = None; chatgpt_cookie_store = false;
    proxy_routing = `Transport_default }

(* Builder mutations that force rustls: http2_prior_knowledge
   and with_rustls_tls set TlsBackend::Rustls; macOS platform
   verifier disables TLS-backend fallback (retry would replace
   the verifier). Client identity forces rustls + https_only.
   Root certificate disables built-in roots. *)
let http_builder_http2_prior_knowledge cfg =
  { cfg with http2_prior_knowledge = true;
             tls_backend = Tls_rustls }

let http_builder_without_redirects cfg =
  { cfg with follow_redirects = false }

let http_builder_without_pool_idle_timeout cfg =
  { cfg with disable_pool_idle_timeout = true }

(* base_reqwest_builder step order, as data. *)
type reqwest_builder_step =
  | Reqwest_no_proxy
  | Reqwest_unix_socket of string
  | Reqwest_windows_named_pipe of string
  | Reqwest_pool_idle_timeout_none
  | Reqwest_http2_prior_knowledge
  | Reqwest_http2_keep_alive of int * int
  | Reqwest_use_preconfigured_tls
  | Reqwest_use_rustls_tls
  | Reqwest_root_certificate_no_builtin
  | Reqwest_identity_https_only
  | Reqwest_redirect_none
  | Reqwest_redirect_tracked_default
  | Reqwest_connect_timeout of int
  | Reqwest_cookie_provider

let reqwest_builder_steps cfg =
  (if cfg.proxy_routing = `Direct then [ Reqwest_no_proxy ]
   else [])
  @ (match cfg.unix_socket with
     | Some path -> [ Reqwest_unix_socket path ]
     | None -> [])
  @ (match cfg.windows_named_pipe with
     | Some path -> [ Reqwest_windows_named_pipe path ]
     | None -> [])
  @ (if cfg.disable_pool_idle_timeout then
       [ Reqwest_pool_idle_timeout_none ]
     else [])
  @ (if cfg.http2_prior_knowledge then
       [ Reqwest_http2_prior_knowledge ]
     else [])
  @ (match cfg.http2_keep_alive with
     | Some (interval, timeout) ->
         [ Reqwest_http2_keep_alive (interval, timeout) ]
     | None -> [])
  @ (match cfg.tls_backend with
     | Tls_macos_rustls_platform_verifier ->
         [ Reqwest_use_preconfigured_tls ]
     | Tls_transport_default when not cfg.client_identity -> []
     | Tls_rustls | Tls_transport_default ->
         [ Reqwest_use_rustls_tls ])
  @ (if cfg.root_certificate then
       [ Reqwest_root_certificate_no_builtin ]
     else [])
  @ (if cfg.client_identity then [ Reqwest_identity_https_only ]
     else [])
  @ (if not cfg.follow_redirects then [ Reqwest_redirect_none ]
     else if cfg.redirect_tracking then
       [ Reqwest_redirect_tracked_default ]
     else [])
  @ (match cfg.connect_timeout_secs with
     | Some secs -> [ Reqwest_connect_timeout secs ]
     | None -> [])
  @ (if cfg.chatgpt_cookie_store then [ Reqwest_cookie_provider ]
     else [])

(* Redirect tracking policy: store true (Relaxed) on every
   attempt, then defer to reqwest Policy::default (10 hops). *)
let reqwest_default_redirect_limit = 10

(* ---- rmcp http adapter / oauth redirect wiring ---- *)

type redirect_mode =
  | Redirect_mode_default
  | Redirect_mode_disabled
  | Redirect_mode_agent_plugin_v1

type http_redirect_policy = Redirect_follow | Redirect_stop

let header_mcp_protocol_version = "mcp-protocol-version"
let protocol_version_2026_07_28 = "2026-07-28"
let header_agent_assertion = "x-openai-agent-assertion"

(* mcp_redirect_policy: Stop when mode Disabled, agent
   assertion header present, Authorization starts with
   "AgentAssertion ", protocol version is 2026-07-28, or
   AgentPluginV1 with configured headers / Authorization. *)
let mcp_redirect_policy ~mode ~has_agent_assertion_header
    ~authorization ~protocol_version ~has_configured_headers =
  let agent_assertion_auth =
    match authorization with
    | Some v ->
        String.length v >= 15
        && String.sub v 0 15 = "AgentAssertion "
    | None -> false
  in
  if
    mode = Redirect_mode_disabled || has_agent_assertion_header
    || agent_assertion_auth
    || protocol_version = Some protocol_version_2026_07_28
    || (mode = Redirect_mode_agent_plugin_v1
        && (has_configured_headers || authorization <> None))
  then Redirect_stop
  else Redirect_follow

let event_stream_response_timeout_secs = 30
let recovery_cleanup_auth_timeout_secs = 120
let max_oauth_http_redirects = 10

let oauth_redirects_exceeded_error =
  Printf.sprintf "OAuth HTTP request exceeded %d redirects"
    max_oauth_http_redirects

let oauth_unsupported_redirect_policy_error =
  "unsupported OAuth HTTP redirect policy"

(* oauth_http_client: executor follows all or none, so
   credentialed same-origin redirects are replayed manually:
   follow_same_origin only when resource-only headers exist
   and policy is Follow; each hop re-checks origin, count
   capped at 10, whole operation under one timeout. *)
let oauth_follow_same_origin ~has_resource_only_headers ~policy =
  has_resource_only_headers && policy = Redirect_follow

type oauth_redirect_step =
  | Oauth_redirect_follow_same_origin
  | Oauth_redirect_stop_cross_origin
  | Oauth_redirect_exceeded

let oauth_redirect_step ~redirects_so_far ~same_origin =
  if redirects_so_far >= max_oauth_http_redirects then
    Oauth_redirect_exceeded
  else if same_origin then Oauth_redirect_follow_same_origin
  else Oauth_redirect_stop_cross_origin

(* ============================================================ *)
(* 4. SQLite driver body                                        *)
(* ============================================================ *)

(* ---- sqlx connect options per pool variant ---- *)

type sqlite_pool_variant =
  | Pool_read_write
  | Pool_in_memory
  | Pool_read_only
  | Pool_legacy_logs_cleanup

type sqlite_connect_options = {
  filename : string option;
  in_memory : bool;
  create_if_missing : bool;
  read_only : bool;
  synchronous_normal : bool;
  busy_timeout_secs : int option; (* None = sqlx default 5s *)
  log_statements_off : bool;
  temp_store_memory : bool;
}

(* connect_read_write_pool: filename, create_if_missing only
   for Runtime kind (PrivateImages must exist), synchronous
   NORMAL, statement logging off. connect_once then overrides
   busy_timeout (5s WAL / 60s rollback). *)
let sqlite_rw_options ~path ~is_runtime_kind =
  { filename = Some path; in_memory = false;
    create_if_missing = is_runtime_kind; read_only = false;
    synchronous_normal = true; busy_timeout_secs = None;
    log_statements_off = true; temp_store_memory = false }

(* open_in_memory_pool: max_connections 1, no max_lifetime /
   idle_timeout, test_before_acquire false (checkout ping off
   so a cancelled acquire cannot discard the database),
   pragma temp_store=MEMORY. *)
let sqlite_memory_options =
  { filename = None; in_memory = true; create_if_missing = false;
    read_only = false; synchronous_normal = false;
    busy_timeout_secs = None; log_statements_off = true;
    temp_store_memory = true }

let sqlite_memory_pool_max_connections = 1
let sqlite_memory_test_before_acquire = false

(* open_read_only_pool: create_if_missing false, read_only
   true, max_connections 1, busy_timeout only if supplied.
   Legacy logs cleanup: busy_timeout ZERO, max 1, skipped
   entirely when file absent or NFS+enforce-delete. *)
let sqlite_read_only_options ~path ~busy_timeout_secs =
  { filename = Some path; in_memory = false;
    create_if_missing = false; read_only = true;
    synchronous_normal = false; busy_timeout_secs;
    log_statements_off = true; temp_store_memory = false }

let sqlite_legacy_cleanup_options ~path =
  { (sqlite_read_only_options ~path ~busy_timeout_secs:(Some 0))
    with read_only = false }

let sqlite_single_connection_variants =
  [ Pool_in_memory; Pool_read_only; Pool_legacy_logs_cleanup ]

(* ---- connect_once: pool sizing + after_connect ---- *)

type journal_policy =
  | Journal_initialize_wal
  | Journal_initialize_delete
  | Journal_require_delete

let journal_prefers_rollback = function
  | Journal_initialize_delete | Journal_require_delete -> true
  | Journal_initialize_wal -> false

let default_busy_timeout_secs = 5
let rollback_busy_timeout_secs = 60
let rollback_acquire_timeout_secs = 120

(* (busy_timeout, max_connections, acquire_timeout option):
   rollback 60s/2/120s, WAL 5s/5/sqlx-default. *)
let connect_once_pool_shape policy =
  if journal_prefers_rollback policy then
    (rollback_busy_timeout_secs, 2,
     Some rollback_acquire_timeout_secs)
  else (default_busy_timeout_secs, 5, None)

(* after_connect per connection, in order: read journal_mode;
   RequireDelete + not "delete" -> Protocol error wording;
   journal "delete" -> synchronous=EXTRA. First init error
   is returned directly via a buffer-1 channel (sqlx would
   retry and mask it as PoolTimedOut): try_send success maps
   the error to PoolClosed for the opener race (biased
   select), later lazy connections keep normal sqlx errors. *)
let require_delete_error journal =
  Printf.sprintf
    "NFS database requires DELETE journaling, found %s" journal

type after_connect_step =
  | After_connect_read_journal_mode
  | After_connect_require_delete_check
  | After_connect_synchronous_extra

let after_connect_steps ~policy ~journal =
  [ After_connect_read_journal_mode ]
  @ (if policy = Journal_require_delete then
       [ After_connect_require_delete_check ]
     else [])
  @ (if journal = "delete" then
       [ After_connect_synchronous_extra ]
     else [])

let init_error_channel_buffer = 1
let init_error_first_wins_over_pool_timed_out = true

(* ---- connect_once: one-time initialization ---- *)

(* After pool opens, acquire one connection: empty =
   NOT EXISTS sqlite_schema. If empty: fresh WAL file
   (page_count 0) first synchronous=NORMAL (avoid EXTRA
   header syncs); auto_vacuum read, if 0 set INCREMENTAL
   (Runtime) / FULL (PrivateImages); journal_mode = WAL or
   DELETE per policy. Non-empty databases keep their mode.
   Then re-read journal_mode and match synchronous: wal ->
   NORMAL, delete -> EXTRA, other modes untouched.
   return_to_pool awaited (async drop could open a 2nd
   connection). Any init error closes the pool. *)
type sqlite_init_step =
  | Init_acquire_connection
  | Init_check_empty_schema
  | Init_synchronous_normal_fresh_wal
  | Init_read_auto_vacuum
  | Init_set_auto_vacuum of string
  | Init_set_journal_mode of string
  | Init_reread_journal_mode
  | Init_match_synchronous of string
  | Init_return_to_pool
  | Init_close_pool_on_error

let sqlite_init_steps ~policy ~is_private_images ~empty
    ~page_count ~auto_vacuum_mode ~resulting_journal =
  [ Init_acquire_connection; Init_check_empty_schema ]
  @ (if empty then
       (if policy = Journal_initialize_wal && page_count = 0 then
          [ Init_synchronous_normal_fresh_wal ]
        else [])
       @ [ Init_read_auto_vacuum ]
       @ (if auto_vacuum_mode = 0 then
            [ Init_set_auto_vacuum
                (if is_private_images then
                   "PRAGMA auto_vacuum = FULL"
                 else "PRAGMA auto_vacuum = INCREMENTAL") ]
          else [])
       @ [ Init_set_journal_mode
             (match policy with
              | Journal_initialize_wal ->
                  "PRAGMA journal_mode = WAL"
              | Journal_initialize_delete
              | Journal_require_delete ->
                  "PRAGMA journal_mode = DELETE") ]
     else [])
  @ [ Init_reread_journal_mode ]
  @ (match resulting_journal with
     | "wal" -> [ Init_match_synchronous "PRAGMA synchronous = NORMAL" ]
     | "delete" ->
         [ Init_match_synchronous "PRAGMA synchronous = EXTRA" ]
     | _ -> [])
  @ [ Init_return_to_pool ]

let sqlite_empty_query =
  "SELECT NOT EXISTS (SELECT 1 FROM sqlite_schema)"

(* ---- open_pool_inner / connect_read_write_pool order ---- *)

(* prepare_logs_directory, NFS probe (parent dir; logs-home
   and home probes cached, other dirs fresh OnceCell,
   spawn_blocking is_nfs), journal policy, RequireDelete
   holds the NFS migration lock through initialization,
   connect with retry_on_busy, quick_check capped at 100ms,
   corruption: close + backup + reconnect only under
   BackupAndRebuild, else keep pool; validation error closes
   pool and propagates. *)
let quick_check_budget_ms = 100
let corruption_log = "SQLite quick check detected corruption"
let backup_preserved_log =
  "Preserved corrupt SQLite database before rebuilding"

type sqlite_open_step =
  | Open_prepare_logs_directory
  | Open_probe_nfs
  | Open_hold_migration_lock
  | Open_connect_retry_on_busy
  | Open_quick_check
  | Open_close_backup_reconnect
  | Open_close_on_validation_error

let sqlite_open_steps ~policy ~quick_check ~backup_and_rebuild =
  [ Open_prepare_logs_directory; Open_probe_nfs ]
  @ (if policy = Journal_require_delete then
       [ Open_hold_migration_lock ]
     else [])
  @ [ Open_connect_retry_on_busy; Open_quick_check ]
  @ (match quick_check with
     | `Corrupted when backup_and_rebuild ->
         [ Open_close_backup_reconnect ]
     | `Validation_error -> [ Open_close_on_validation_error ]
     | `Ok | `Corrupted -> [])

(* ---- busy_retry.rs ---- *)

(* Delays [100ms, 200ms]: at most 3 attempts. Only received
   BUSY errors retry; cancellation never (a commit whose
   result was lost may have succeeded). Each attempt must
   drop/roll back its transaction first (BUSY_SNAPSHOT
   starts fresh). retry_on_busy scans the anyhow chain;
   retry_when checks the error directly. *)
let busy_retry_delays_ms = [ 100; 200 ]
let busy_retry_max_attempts = 3

(* SQLITE_BUSY=5, BUSY_RECOVERY=261, BUSY_SNAPSHOT=517,
   BUSY_TIMEOUT=773 (extended codes parsed from sqlx
   DatabaseError code string). *)
let sqlite_busy_codes = [ 5; 261; 517; 773 ]
let sqlite_is_busy_code code = List.mem code sqlite_busy_codes

type busy_retry_decision =
  | Busy_retry_after_ms of int
  | Busy_give_up

let busy_retry_decision ~attempt_index ~is_busy =
  if not is_busy then Busy_give_up
  else
    match List.nth_opt busy_retry_delays_ms attempt_index with
    | Some delay -> Busy_retry_after_ms delay
    | None -> Busy_give_up

(* begin_immediate: BEGIN IMMEDIATE under retry_when.
   fetch_one_write / fetch_optional_write: begin_immediate,
   fetch inside tx, decode row BEFORE commit, commit;
   RETURNING row exposed only after commit. Single-statement
   autocommit writes replay identical bound inputs with the
   same persistent flag. *)
let begin_immediate_sql = "BEGIN IMMEDIATE"

type write_query_step =
  | Write_begin_immediate
  | Write_fetch_row
  | Write_decode_row
  | Write_commit

let write_query_steps =
  [ Write_begin_immediate; Write_fetch_row; Write_decode_row;
    Write_commit ]

(* ============================================================ *)
(* 5. Image codec body                                          *)
(* ============================================================ *)

(* Legacy prepare_for_prompt stage order: guess_format ->
   ImageReader::with_format -> into_decoder -> metadata
   (ICC filtered to RGB signature bytes 16..20 = "RGB ",
   EXIF as-is, both ok().flatten()) -> DynamicImage::
   from_decoder -> dimensions -> resize_for_prompt ->
   preserve check (Png/Jpeg/WebP only, round-10 fix) ->
   encode_image(target) -> EncodedImage{sanitized_color:
   None}. Source return keeps Weak bytes + encoded_len. *)
type legacy_codec_step =
  | Legacy_guess_format
  | Legacy_into_decoder
  | Legacy_read_metadata
  | Legacy_decode_pixels
  | Legacy_resize
  | Legacy_preserve_source
  | Legacy_encode

let legacy_codec_steps ~format ~resize_needed =
  [ Legacy_guess_format; Legacy_into_decoder; Legacy_read_metadata;
    Legacy_decode_pixels; Legacy_resize ]
  @
  if (not resize_needed) && Decision.can_preserve_source_bytes format
  then [ Legacy_preserve_source ]
  else [ Legacy_encode ]

(* ICC keep rule: profile bytes 16..20 must equal "RGB "
   (CMYK/YCCK JPEG profiles would mislabel RGB output). *)
let icc_profile_kept profile =
  String.length profile >= 20
  && String.sub profile 16 4 = "RGB "

(* encode_image: preferred Jpeg->Jpeg, WebP->WebP, else Png;
   PNG/WebP convert to_rgba8 first, JPEG encodes DynamicImage
   directly; metadata applied to encoder BEFORE write_image
   (ICC then EXIF, Unsupported mapped to Encode error);
   qualities: JPEG 85, WebP lossless, PNG default encoder. *)
let encode_target = Decision.encode_target_format

type encode_step =
  | Encode_to_rgba8
  | Encode_set_icc_profile
  | Encode_set_exif_metadata
  | Encode_write_image

let encode_steps ~format ~has_icc ~has_exif =
  (match format with
   | Decision.Png | Decision.Webp -> [ Encode_to_rgba8 ]
   | _ -> [])
  @ (if has_icc then [ Encode_set_icc_profile ] else [])
  @ (if has_exif then [ Encode_set_exif_metadata ] else [])
  @ [ Encode_write_image ]

let legacy_jpeg_quality = 85
let sanitizer_jpeg_quality = 90
let webp_lossless = true

(* format_to_mime: jpeg/gif/webp named, everything else
   (incl. Png and unknown) image/png. *)
let format_to_mime = function
  | Decision.Jpeg -> "image/jpeg"
  | Decision.Gif -> "image/gif"
  | Decision.Webp -> "image/webp"
  | Decision.Png | Decision.Bmp | Decision.Other_format _ ->
      "image/png"

(* Sanitizer stage order: input cap -> guessed format gate
   (Png/Gif->Png, Jpeg/WebP->Jpeg, else Unsupported with
   mime or "unknown") -> catch_unwind{ into_decoder,
   dimensions pixel cap BEFORE decode, ICC, EXIF orientation
   JPEG-only, from_decoder } (panic -> Decoding error
   "image decoder rejected malformed data") ->
   apply_orientation -> source dims recorded -> WebP
   into_rgb8 alpha drop -> resize -> ICC->sRGB (Rgb8/Rgba8
   only, moxcms float transform, failures silently keep
   pixels) -> encode (PNG Fast+Adaptive / JPEG q90) ->
   output cap -> EncodedImage{sanitized_color: Some}. *)
type sanitizer_step =
  | San_input_cap
  | San_format_gate
  | San_into_decoder
  | San_pixel_cap_before_decode
  | San_read_icc_orientation
  | San_decode_pixels
  | San_apply_orientation
  | San_drop_webp_alpha
  | San_resize
  | San_icc_to_srgb
  | San_encode
  | San_output_cap

let sanitizer_steps ~format ~has_orientation ~has_icc =
  [ San_input_cap; San_format_gate; San_into_decoder;
    San_pixel_cap_before_decode; San_read_icc_orientation;
    San_decode_pixels ]
  @ (if has_orientation then [ San_apply_orientation ] else [])
  @ (if format = Decision.Webp then [ San_drop_webp_alpha ]
     else [])
  @ [ San_resize ]
  @ (if has_icc then [ San_icc_to_srgb ] else [])
  @ [ San_encode; San_output_cap ]

let sanitizer_malformed_error = "image decoder rejected malformed data"
let sanitizer_png_compression = "Fast"
let sanitizer_png_filter = "Adaptive"
let icc_transform_prefer_fixed_point = false

(* Resize bodies: ResizeToFit = image.resize(2048, 2048,
   Triangle) preserving aspect; ResizeWithLimits =
   resize_exact(target, Triangle); Original = None. *)
type resize_body =
  | Resize_none
  | Resize_fit_triangle of int * int
  | Resize_exact_triangle of int * int

let resize_body ~mode ~target =
  match (mode, target) with
  | Decision.Original, _ -> Resize_none
  | Decision.Resize_to_fit, Some _ ->
      Resize_fit_triangle
        (Decision.max_dimension, Decision.max_dimension)
  | Decision.Resize_with_limits _, Some (w, h) ->
      Resize_exact_triangle (w, h)
  | _, None -> Resize_none

(* image_dimensions: header slice only (96KiB), guessed
   format, decoder dimensions without pixel decode;
   encoded_dimensions decodes base64 prefix of
   IMAGE_HEADER_BYTES/3*4 chars. *)
let dimensions_header_bytes = Decision.image_header_bytes
let encoded_dimensions_prefix_chars =
  Decision.image_header_bytes / 3 * 4

(* ============================================================ *)
(* 6. V8 host wiring body                                       *)
(* ============================================================ *)

(* ---- v8_init.rs: process-wide platform ---- *)

type v8_jit_mode = V8_jit_enabled | V8_jit_disabled

let v8_jit_description = function
  | V8_jit_enabled -> "enabled"
  | V8_jit_disabled -> "disabled"

(* OnceLock<Result<_, String>>: first caller wins. Same mode
   again = Ok; different mode = Err wording; stored init
   error cloned to every later caller. ensure_v8_initialized
   defaults to Enabled (code mode JIT on unless pre-set). *)
type v8_init_state =
  | V8_uninitialized
  | V8_initialized of v8_jit_mode
  | V8_init_failed of string

type v8_init_outcome =
  | V8_init_run of v8_jit_mode
  | V8_init_already_ok
  | V8_init_mode_conflict of string
  | V8_init_replay_error of string

let v8_initialize ~state ~requested =
  match state with
  | V8_uninitialized -> V8_init_run requested
  | V8_initialized mode when mode = requested -> V8_init_already_ok
  | V8_initialized mode ->
      V8_init_mode_conflict
        (Printf.sprintf "V8 was already initialized with JIT %s"
           (v8_jit_description mode))
  | V8_init_failed error -> V8_init_replay_error error

let v8_default_jit_mode = V8_jit_enabled

(* initialize_v8_with_mode order: ICU common data 78
   (deno_core_icudata) -> flags disabling Maglev/Turbolev/
   TurboFan array-builtin inlining (pinned-V8 sort bug) ->
   --jitless iff Disabled -> new_default_platform(0, false)
   shared -> initialize_platform -> V8::initialize. Platform
   handle retained for process lifetime, never disposed. *)
type v8_platform_step =
  | V8_set_icu_data_78
  | V8_set_flags of string
  | V8_new_default_platform
  | V8_initialize_platform
  | V8_initialize_engine

let v8_sort_bug_flags =
  "--no-maglev --no-turbolev --no-turbo-inline-array-builtins"

let v8_platform_steps mode =
  [ V8_set_icu_data_78; V8_set_flags v8_sort_bug_flags ]
  @ (match mode with
     | V8_jit_disabled -> [ V8_set_flags "--jitless" ]
     | V8_jit_enabled -> [])
  @ [ V8_new_default_platform; V8_initialize_platform;
      V8_initialize_engine ]

let v8_icu_error code =
  Printf.sprintf "failed to initialize ICU data: %d" code

let v8_platform_thread_pool_size = 0
let v8_platform_idle_task_support = false
let v8_sandbox_enabled_required = true

(* ---- runtime/mod.rs: spawn_runtime ---- *)

(* ensure_v8_initialized first (error propagates), unbounded
   std mpsc command + control channels, sync_channel(1) for
   the isolate handle, supervised OS thread entering the
   Tokio runtime handle, caller blocks on handle recv;
   recv failure = "failed to initialize code mode runtime".
   Thread panic (catch_unwind): failure handler called with
   wording + ThreadPanicked event, in that order. *)
let v8_isolate_handle_channel_capacity = 1
let v8_runtime_init_error = "failed to initialize code mode runtime"
let v8_thread_panic_reason = "code-mode V8 runtime thread panicked"

type v8_spawn_step =
  | V8_ensure_initialized
  | V8_create_channels
  | V8_spawn_supervised_thread
  | V8_await_isolate_handle

let v8_spawn_steps =
  [ V8_ensure_initialized; V8_create_channels;
    V8_spawn_supervised_thread; V8_await_isolate_handle ]

(* ---- run_runtime: isolate lifecycle on its thread ---- *)

(* Isolate::new(CreateParams::default()) -- no heap limits,
   no snapshot, default ArrayBuffer allocator; thread_safe_
   handle sent before anything else (send failure = silent
   return); dynamic-import callback installed; scope +
   Context::new(default) + ContextScope; RuntimeState slot
   (next ids start at 1); install_globals (error -> Result
   with empty writes); Started event; evaluate_main_module;
   completion check; command loop. One isolate + one context
   per cell, isolate never leaves its thread except the
   handle (terminate_execution from outside). *)
let v8_create_params_is_default = true
let v8_heap_limits_configured = false
let v8_next_tool_call_id_start = 1
let v8_next_timeout_id_start = 1

type v8_isolate_step =
  | Isolate_new_default_params
  | Isolate_send_thread_safe_handle
  | Isolate_set_dynamic_import_callback
  | Isolate_enter_scope
  | Isolate_new_context
  | Isolate_set_runtime_state_slot
  | Isolate_install_globals
  | Isolate_send_started
  | Isolate_evaluate_main_module
  | Isolate_completion_check
  | Isolate_command_loop

let v8_isolate_steps =
  [ Isolate_new_default_params; Isolate_send_thread_safe_handle;
    Isolate_set_dynamic_import_callback; Isolate_enter_scope;
    Isolate_new_context; Isolate_set_runtime_state_slot;
    Isolate_install_globals; Isolate_send_started;
    Isolate_evaluate_main_module; Isolate_completion_check;
    Isolate_command_loop ]

(* Command loop: next command (Pending event emitted while
   waiting; PauseUntilResumed gates on control Continue/
   Resume/Terminate, command channel disconnect ends loop),
   dispatch ToolResponse/ToolError/TimeoutFired/
   ObservePendingFrontier(no-op)/Terminate(break),
   perform_microtask_checkpoint after EVERY command,
   completion re-check, settled pending promise dropped.
   Resolve/invoke errors send Result and return. *)
type v8_runtime_command =
  | Cmd_tool_response of string
  | Cmd_tool_error of string
  | Cmd_timeout_fired of int
  | Cmd_observe_pending_frontier
  | Cmd_terminate

type v8_control_command =
  | Control_continue | Control_resume | Control_terminate

type v8_loop_action =
  | Loop_resolve_tool_ok
  | Loop_resolve_tool_error
  | Loop_invoke_timeout
  | Loop_observe_only
  | Loop_break_terminate

let v8_loop_action = function
  | Cmd_tool_response _ -> Loop_resolve_tool_ok
  | Cmd_tool_error _ -> Loop_resolve_tool_error
  | Cmd_timeout_fired _ -> Loop_invoke_timeout
  | Cmd_observe_pending_frontier -> Loop_observe_only
  | Cmd_terminate -> Loop_break_terminate

let v8_microtask_checkpoint_after_each_command = true

(* next_runtime_command: try_recv first (queued command wins
   without a Pending event); Empty -> emit Pending, then
   PauseUntilResumed waits control: Continue = blocking
   command recv, Resume = re-loop (another Pending),
   Terminate = synthetic Terminate; control disconnect ends;
   command disconnect ends. *)
type v8_next_command =
  | Next_queued_command
  | Next_disconnected_end
  | Next_emit_pending_then_control
  | Next_blocking_command_recv
  | Next_synthetic_terminate

let v8_next_command ~try_recv ~control =
  match try_recv with
  | `Command -> Next_queued_command
  | `Disconnected -> Next_disconnected_end
  | `Empty -> (
      match control with
      | None -> Next_emit_pending_then_control
      | Some Control_continue -> Next_blocking_command_recv
      | Some Control_resume -> Next_emit_pending_then_control
      | Some Control_terminate -> Next_synthetic_terminate)

(* send_scope_result: stored writes cloned from slot (empty
   if slot gone); error_text suppressed when exit_requested
   (error rendering may run JS getters incl. exit(); capture
   only after isolate calls return). Result event is a
   blocking_send on the event channel. *)
let v8_result_error_suppressed ~exit_requested ~has_error =
  exit_requested && has_error

(* RuntimeEvent channel: Started / Pending / ContentItem /
   YieldRequested / ToolCall / Notify / Result / ThreadPanicked
   (surface in codex_code_mode_v8.ml); all sends blocking,
   send failures ignored (let _ =). *)
let v8_event_sends_are_blocking_and_ignored = true

(* Termination from outside: IsolateHandle::terminate_
   execution interrupts running JS; the loop's Terminate
   command only takes effect between commands (pending
   frontier), so a busy cell needs the handle path. *)
type v8_terminate_path =
  | Terminate_via_isolate_handle
  | Terminate_via_command_loop

let v8_terminate_path ~js_currently_running =
  if js_currently_running then Terminate_via_isolate_handle
  else Terminate_via_command_loop

(* ============================================================ *)
(* Cross-cutting wiring invariants                              *)
(* ============================================================ *)

(* Every host body above shares: effects reserved before the
   point of no return (reaper sender, SIGCHLD subscription,
   isolate handle channel, init-error channel, noise permit
   + task token), first-error-wins over retry masking
   (SQLite init, spawn fallback classification), and drop =
   terminate (child handles, stdio transport handle, pool
   close on init failure). *)
let wiring_reserve_before_spawn =
  [ "reaper sender"; "SIGCHLD subscription";
    "isolate handle sync_channel(1)"; "sqlite init-error channel";
    "noise permit + task token" ]

let wiring_drop_terminates =
  [ "child handle"; "stdio transport handle";
    "sqlite pool on init error" ]
