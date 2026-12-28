(* Platform spawn execution semantics: linux / macOS / Windows
   spawn parameters, environment construction, handle/descriptor
   ownership and exit semantics.

   Upstream (openai/codex 52baeae):
   - codex-rs/sandboxing/src/spawn.rs (spawn_process dispatch)
   - codex-rs/core/src/spawn.rs (spawn_child_async, env vars,
     stdio policy, pre-exec setup)
   - codex-rs/utils/pty/src/{lib,child,child_command,posix_child,
     pipe,pty,process,process_group,linux_process_group,
     child_reaper,unix_io,linux_fds,spawn_helper,
     spawn_helper_main,windows_input}.rs
   - codex-rs/utils/pty/src/win/{mod,conpty,job,procthreadattr,
     psuedocon}.rs (ConPTY + Job Object, P2 semantics only)
   - codex-rs/windows-sandbox-rs/src/{spawn_prep,process,
     conpty/mod,proc_thread_attr,env,launch_environment,
     stdio_bridge}.rs (restricted-token spawn preparation and
     CreateProcessAsUser parameters, P2 semantics only)
   - codex-rs/utils/process/src/lib.rs (background_command)

   P2 platforms (macOS seatbelt session, Windows) are transcribed
   as parameter/decision semantics and never executed here; the
   Linux arms record the exact syscall sequence the host layer
   performs. Reuse: spawn request/backend types from
   Codex_sandbox_integrity, session shapes from
   Codex_platform_spawn / Codex_session_spawn, C-stub shape from
   ococ lib/spawn_stubs.c + lib/pty_stubs.c (see sandbox_stubs.c).
   ococ has no codex spawn semantics to reuse. *)

module I = Codex_sandbox_integrity
module P = Codex_platform_spawn

type host_platform = P.host_platform =
  | Host_linux
  | Host_macos
  | Host_windows

(* ---- sandboxing/spawn.rs dispatch ---- *)

type child_fds =
  | Fds_inherited of int list (* legacy escalation sockets *)
  | Fds_attached of int list (* launch attachments, incl. CLOEXEC *)

let child_fds_slice = function
  | Fds_inherited fds | Fds_attached fds -> fds

type spawn_options = {
  tty : bool;
  stdin_open : bool;
  inherited_fds : child_fds;
}

type spawn_dispatch =
  | Dispatch_windows_session (* restricted-token backend *)
  | Dispatch_pty
  | Dispatch_pipe_stdin_open
  | Dispatch_pipe_no_stdin
  | Dispatch_unavailable of string

let windows_spawn_unavailable =
  "Windows sandbox process spawn is unavailable on this platform"

(* tty wins over stdin_open; terminal-query responder wraps tty
   output on every backend. *)
let spawn_dispatch ~platform ~is_windows_restricted_token ~tty ~stdin_open =
  if is_windows_restricted_token then
    match platform with
    | Host_windows -> Dispatch_windows_session
    | Host_linux | Host_macos -> Dispatch_unavailable windows_spawn_unavailable
  else if tty then Dispatch_pty
  else if stdin_open then Dispatch_pipe_stdin_open
  else Dispatch_pipe_no_stdin

let spawn_wraps_terminal_queries ~tty = tty
let spawn_tracing_name = "codex.process.spawn"

(* Windows session request construction (command = program ::
   args, timeout none, overrides default empty/false). *)
type windows_session_params = {
  command : string list;
  timeout_ms : int option;
  read_roots_override : string list option;
  read_roots_include_platform_defaults : bool;
  write_roots_override : string list option;
  deny_read_paths_override : string list;
  deny_write_paths_override : string list;
  tty : bool;
  stdin_open : bool;
}

let windows_session_params ~program ~args ~tty ~stdin_open ~overrides =
  let read_roots_override, include_defaults, write_roots_override,
      deny_read, deny_write =
    match overrides with
    | None -> (None, false, None, [], [])
    | Some (read, include_defaults, write, deny_read, deny_write) ->
        (read, include_defaults, write, deny_read, deny_write)
  in
  { command = program :: args;
    timeout_ms = None;
    read_roots_override;
    read_roots_include_platform_defaults = include_defaults;
    write_roots_override;
    deny_read_paths_override = deny_read;
    deny_write_paths_override = deny_write;
    tty;
    stdin_open }

(* ---- core/spawn.rs: spawn_child_async ---- *)

let codex_sandbox_network_disabled_env_var = "CODEX_SANDBOX_NETWORK_DISABLED"
let codex_sandbox_env_var = "CODEX_SANDBOX"
let seatbelt_sandbox_env_value = "seatbelt"

type stdio_policy = Stdio_redirect_for_shell_tool | Stdio_inherit

(* Environment construction order: drop non-inheritable vars,
   apply network proxy env, env_clear + explicit env, then set
   CODEX_SANDBOX_NETWORK_DISABLED=1 when network is restricted.
   [is_non_inheritable] is the protocol shell-environment list
   (case-insensitive match upstream). *)
let spawn_child_env ~env ~is_non_inheritable ~network_env
    ~network_enabled =
  let env =
    List.filter (fun (name, _) -> not (is_non_inheritable name)) env
  in
  let env =
    List.fold_left
      (fun env (name, value) ->
        (name, value) :: List.remove_assoc name env)
      env network_env
  in
  if network_enabled then env
  else
    (codex_sandbox_network_disabled_env_var, "1")
    :: List.remove_assoc codex_sandbox_network_disabled_env_var env

(* Stdio: shell-tool redirect = stdin null (commands must not
   hang on stdin), stdout/stderr piped; inherit = all inherited.
   kill_on_drop always true. *)
type stdio_assignment = {
  stdin : [ `Null | `Inherit | `Piped ];
  stdout : [ `Piped | `Inherit ];
  stderr : [ `Piped | `Inherit ];
  kill_on_drop : bool;
}

let stdio_assignment = function
  | Stdio_redirect_for_shell_tool ->
      { stdin = `Null; stdout = `Piped; stderr = `Piped; kill_on_drop = true }
  | Stdio_inherit ->
      { stdin = `Inherit; stdout = `Inherit; stderr = `Inherit;
        kill_on_drop = true }

(* pre_exec sequence (unix): detach from tty for shell-tool
   redirect; Linux parent-death SIGTERM with parent pid captured
   before spawn; macOS close inherited fds except none. arg0 and
   attached fds are unix-only. *)
type pre_exec_step =
  | Pre_detach_from_tty
  | Pre_set_parent_death_signal of int
  | Pre_close_inherited_fds_except of int list
  | Pre_make_fds_inheritable of int list

let spawn_child_pre_exec ~platform ~stdio_policy ~parent_pid ~attached_fds =
  let steps = [] in
  let steps =
    if stdio_policy = Stdio_redirect_for_shell_tool then
      Pre_detach_from_tty :: steps
    else steps
  in
  let steps =
    match platform with
    | Host_linux -> Pre_set_parent_death_signal parent_pid :: steps
    | Host_macos | Host_windows -> steps
  in
  let steps =
    match platform with
    | Host_macos -> Pre_close_inherited_fds_except [] :: steps
    | Host_linux | Host_windows -> steps
  in
  let steps =
    match platform with
    | Host_linux | Host_macos ->
        if attached_fds = [] then steps
        else Pre_make_fds_inheritable attached_fds :: steps
    | Host_windows -> steps
  in
  List.rev steps

(* background_command: CREATE_NO_WINDOW on Windows, plain else. *)
let create_no_window_flag = 0x0800_0000

let background_command_creation_flags = function
  | Host_windows -> create_no_window_flag
  | Host_linux | Host_macos -> 0

(* ---- utils/pty child_command.rs: explicit launch contract ---- *)

type process_mode = Mode_inherit | Mode_new_group | Mode_new_session
type descriptor_policy = Descriptors_inherit | Descriptors_explicit
type spawn_fallback = Fallback_compatible | Fallback_return_error
type child_drop_policy = Drop_kill_and_reap | Drop_reap_only

type child_stdin = Stdin_piped | Stdin_null | Stdin_file of int

type command_spec = {
  program : string;
  args : string list;
  env : (string * string) list; (* explicit only; env_clear first *)
  cwd : string option;
  arg0 : string option;
  process_mode : process_mode;
  descriptor_policy : descriptor_policy;
  fallback : spawn_fallback;
  stdin : child_stdin;
  drop_policy : child_drop_policy;
  inherited_fds : int list;
  terminate_on_parent_death : bool; (* linux *)
  stdout_file : int option;
  stderr_file : int option;
}

(* Command::new defaults: env cleared, kill_on_drop, all stdio
   piped, CREATE_NO_WINDOW on Windows. *)
let default_command_spec program =
  { program;
    args = [];
    env = [];
    cwd = None;
    arg0 = None;
    process_mode = Mode_inherit;
    descriptor_policy = Descriptors_inherit;
    fallback = Fallback_compatible;
    stdin = Stdin_piped;
    drop_policy = Drop_kill_and_reap;
    inherited_fds = [];
    terminate_on_parent_death = false;
    stdout_file = None;
    stderr_file = None }

let command_kill_on_drop spec = spec.drop_policy = Drop_kill_and_reap

(* NUL validation: program/args/cwd/arg0 originals retain their
   validation even when std replaces them. *)
let contains_nul s =
  let rec go i = i < String.length s && (s.[i] = '\000' || go (i + 1)) in
  go 0

let nul_validation_error = "nul byte found in provided data"
let posix_c_string_nul_error = "nul byte in MCP command"

let command_validate spec =
  if
    contains_nul spec.program
    || List.exists contains_nul spec.args
    || (match spec.cwd with Some cwd -> contains_nul cwd | None -> false)
    || (match spec.arg0 with Some arg0 -> contains_nul arg0 | None -> false)
  then Error nul_validation_error
  else Ok ()

(* preserve_fds: keep live inheritable descriptors above stderr
   at their existing numbers; closed/CLOEXEC excluded; never
   duplicated or closed (POSIX record locks). *)
let preserve_fds_filter ~fd_flags fds =
  List.filter
    (fun fd ->
      fd > 2
      &&
      match fd_flags fd with
      | Some flags -> flags land 1 = 0 (* FD_CLOEXEC = 1 *)
      | None -> false)
    fds

(* Native (posix_spawn) selection: macOS when relative program,
   explicit descriptors, return-error fallback, new session or
   inherited fds; Linux only new-session without parent-death.
   Empty program never native. *)
let use_native_spawn ~platform spec =
  if spec.program = "" then false
  else
    match platform with
    | Host_macos ->
        (not (String.length spec.program > 0 && spec.program.[0] = '/'))
        || spec.descriptor_policy = Descriptors_explicit
        || spec.fallback = Fallback_return_error
        || spec.process_mode = Mode_new_session
        || spec.inherited_fds <> []
    | Host_linux ->
        spec.process_mode = Mode_new_session
        && not spec.terminate_on_parent_death
    | Host_windows -> false

(* Tokio fallback pre_exec condition + step order: detach
   (new session), parent-death, close explicit, make inheritable. *)
let tokio_fallback_pre_exec ~platform spec ~parent_pid =
  let new_session = spec.process_mode = Mode_new_session in
  let explicit = spec.descriptor_policy = Descriptors_explicit in
  if
    not
      (new_session || explicit || spec.inherited_fds <> []
      || (platform = Host_linux && spec.terminate_on_parent_death))
  then []
  else
    let steps = [] in
    let steps = if new_session then Pre_detach_from_tty :: steps else steps in
    let steps =
      if platform = Host_linux && spec.terminate_on_parent_death then
        Pre_set_parent_death_signal parent_pid :: steps
      else steps
    in
    let steps =
      if explicit then
        Pre_close_inherited_fds_except spec.inherited_fds :: steps
      else steps
    in
    List.rev (Pre_make_fds_inheritable spec.inherited_fds :: steps)

(* NewGroup on the Tokio path is process_group(0). *)
let tokio_process_group spec =
  match spec.process_mode with Mode_new_group -> Some 0 | _ -> None

(* ---- posix_child.rs: native posix_spawn parameters ---- *)

(* Spawn attribute flags. POSIX_SPAWN_SETSID: Linux libc value
   0x80, macOS extension 0x0400; SETPGROUP 0x02, SETSIGDEF 0x04,
   macOS CLOEXEC_DEFAULT 0x4000. *)
let posix_spawn_setpgroup = 0x02
let posix_spawn_setsigdef = 0x04
let posix_spawn_setsid_linux = 0x80
let posix_spawn_setsid_macos = 0x0400
let posix_spawn_cloexec_default_macos = 0x4000

let posix_spawn_flags ~platform spec =
  let group_flags =
    match spec.process_mode with
    | Mode_inherit -> 0
    | Mode_new_group -> posix_spawn_setpgroup
    | Mode_new_session -> (
        match platform with
        | Host_macos -> posix_spawn_setsid_macos
        | Host_linux | Host_windows -> posix_spawn_setsid_linux)
  in
  let descriptor_flags =
    match (platform, spec.descriptor_policy) with
    | Host_macos, Descriptors_explicit -> posix_spawn_cloexec_default_macos
    | _ -> 0
  in
  group_flags lor descriptor_flags lor posix_spawn_setsigdef

(* SIGPIPE is reset to default in the child (setsigdefault). *)
let posix_spawn_default_signals = [ 13 (* SIGPIPE *) ]

(* File actions order: addchdir (when cwd), dup2 stdio sources
   onto 0/1/2, then inherited fds (macOS addinherit_np, Linux
   dup2 onto themselves). *)
type spawn_file_action =
  | Action_chdir of string
  | Action_dup2 of { source : int; target : int }
  | Action_inherit of int

let posix_spawn_file_actions ~platform spec ~stdio_sources =
  let actions =
    match spec.cwd with Some cwd -> [ Action_chdir cwd ] | None -> []
  in
  let actions =
    actions
    @ List.mapi
        (fun target source -> Action_dup2 { source; target })
        stdio_sources
  in
  actions
  @ List.map
      (fun fd ->
        match platform with
        | Host_macos -> Action_inherit fd
        | Host_linux | Host_windows -> Action_dup2 { source = fd; target = fd })
      spec.inherited_fds

(* Native spawn refusals that fall back (Ok(None)) under
   Compatible fallback: Linux explicit descriptors; Linux PATH
   search without child PATH (libc default preserved); missing
   addchdir_np on glibc; macOS EBADF file actions (high fds);
   EINVAL attributes; ENOEXEC; any PATH-search failure;
   NewSession EINVAL/EPERM. *)
type native_spawn_refusal =
  | Refuse_linux_explicit_descriptors
  | Refuse_linux_path_search_without_child_path
  | Refuse_missing_addchdir
  | Refuse_ebadf_file_action
  | Refuse_einval_attributes
  | Refuse_enoexec
  | Refuse_path_search_failed
  | Refuse_new_session_einval_eperm

let native_refusal_falls_back ~fallback refusal =
  match fallback with
  | Fallback_return_error -> false
  | Fallback_compatible -> (
      match refusal with
      | Refuse_linux_explicit_descriptors
      | Refuse_linux_path_search_without_child_path
      | Refuse_missing_addchdir ->
          true (* unconditional Ok(None) upstream *)
      | Refuse_ebadf_file_action | Refuse_einval_attributes
      | Refuse_enoexec | Refuse_path_search_failed
      | Refuse_new_session_einval_eperm ->
          true)

(* PATH search: bare names (no '/') search the child's PATH
   ourselves (posix_spawnp would use the parent's); macOS
   default "/usr/bin:/bin" when unset; empty entry = "." on
   macOS, spelling preserved for shebang $0; candidate length
   >= PATH_MAX refuses (ENAMETOOLONG under ReturnError). *)
let spawn_searches_path program =
  not (String.contains program '/')

let macos_default_search_path = "/usr/bin:/bin"
let path_max = 4096

let path_search_candidates ~platform ~path ~program =
  let dirs = String.split_on_char ':' path in
  List.map
    (fun dir ->
      let dir =
        if dir = "" && platform = Host_macos then "." else dir
      in
      if dir = "" then program else dir ^ "/" ^ program)
    dirs

(* Errnos that continue the PATH search; others break. *)
let path_search_continues ~platform errno =
  (* ENOENT=2 ENOTDIR=20 EACCES=13; macOS ELOOP=62
     ENAMETOOLONG=63; linux-gnu ESTALE=116 ENODEV=19 ETIMEDOUT=110 *)
  List.mem errno [ 2; 20; 13 ]
  || (platform = Host_macos && List.mem errno [ 62; 63 ])
  || (platform = Host_linux && List.mem errno [ 116; 19; 110 ])

(* child_fd: duplicate above stdio (F_DUPFD_CLOEXEC, min 3) so
   dup2 cannot clobber when parent stdio is closed. *)
let child_fd_minimum = 3

(* Native child exit ownership: pid owned until reaped; try_wait
   caches status, ECHILD relinquishes; kill = SIGKILL (ESRCH
   tolerated) then wait; drop kills + reaps on a
   "codex-child-reaper" thread (inline on spawn failure), or
   transfers to the shared reaper under ReapOnly. *)
let child_reaper_thread_name = "codex-child-reaper"
let sigchld_stream_closed_error = "SIGCHLD stream closed"
let child_transferred_to_reaper_error = "child already transferred to reaper"

type exit_status =
  | Exited of int
  | Signaled of int
  | Stopped of int

(* exit_code_from_status: code, else 128+signal on unix, else -1. *)
let exit_code_from_status = function
  | Exited code -> code
  | Signaled signal -> 128 + signal
  | Stopped _ -> -1

(* portable-pty ExitStatus: signal deaths encode as
   128+signal too, but success is code==0 only. *)
let portable_exit_success = function Exited 0 -> true | _ -> false

(* ---- child.rs / child_reaper.rs ---- *)

type child_kind = Child_tokio | Child_tokio_reap_only | Child_native

(* wait closes stdin first; wait_with_output drains both pipes
   concurrently and keeps them open until exit (tokio#4309);
   kill closes stdin, kills direct child only. *)
let child_wait_closes_stdin = true
let child_kill_tree_policy_is_callers = true

(* Shared reaper: batch 64, 10ms poll, retain on EINTR, worker
   reserved before launch so drop never creates a thread. *)
let reaper_batch_size = 64
let reaper_poll_ms = 10

(* ---- process_group.rs ---- *)

let cancellation_termination_grace_ms = 50

(* detach_from_tty: setsid, EPERM falls back to setpgid(0,0). *)
type detach_outcome = Detached_session | Detached_group_fallback | Detach_error of int

let detach_outcome_of_setsid_result = function
  | Ok () -> Detached_session
  | Error 1 (* EPERM *) -> Detached_group_fallback
  | Error errno -> Detach_error errno

(* set_parent_death_signal (Linux): prctl PR_SET_PDEATHSIG
   SIGTERM, then raise SIGTERM if getppid already changed. *)
let parent_death_signal = 15 (* SIGTERM *)

let parent_death_race_action ~captured_parent_pid ~current_parent_pid =
  if current_parent_pid <> captured_parent_pid then `Raise_sigterm else `Ok

(* Group signaling: ESRCH/NotFound = Ok(false)/Ok(()), other
   errors propagate. macOS PermissionDenied retries members via
   proc_listpgrppids (buffer 16 doubling, leader signalled
   last, membership re-checked with getpgid). *)
let invalid_process_group_id_error = "invalid process group ID"
let process_group_too_large_error = "process group is too large"
let macos_member_buffer_initial = 16

let macos_group_signal_order ~leader members =
  let non_leaders = List.filter (fun pid -> pid <> leader) members in
  let leaders = List.filter (fun pid -> pid = leader) members in
  non_leaders @ leaders

(* wait_for_exit polling: 10ms slices until grace deadline. *)
let group_exit_poll_ms = 10

(* Linux pidfd group termination (6.9+): pidfd_open, probe
   signal 0, SIGTERM group; grace wait reaping leader, only
   ESRCH confirms exit; then SIGKILL + 1s wait. Only Ok(false)
   permits numeric-pgid fallback. *)
let pidfd_kill_wait_seconds = 1
let missing_process_group_leader_error = "missing process group leader"

(* ---- pipe.rs ---- *)

let pipe_missing_program_error = "missing program for pipe spawn"
let missing_child_pid_error = "missing child pid"
let missing_child_process_handle_error = "missing child process handle"
let output_read_buffer_bytes = 8_192
let pipe_channel_capacity = 128

(* Pipe spawn command: NewSession + Explicit descriptors +
   inherit fds (unix), Linux parent-death, ReapOnly drop,
   stdin piped/null. Windows: job created before spawn,
   assigned after (race accepted), failure falls back to
   pid termination with a warning. *)
let pipe_command_spec ~program ~args ~cwd ~env ~arg0 ~stdin_open
    ~inherited_fds =
  { (default_command_spec program) with
    args;
    cwd = Some cwd;
    env;
    arg0;
    process_mode = Mode_new_session;
    descriptor_policy = Descriptors_explicit;
    inherited_fds;
    terminate_on_parent_death = true;
    drop_policy = Drop_reap_only;
    stdin = (if stdin_open then Stdin_piped else Stdin_null) }

let windows_pipe_containment_warning ~pid ~error =
  Printf.sprintf
    "Windows pipe process tree containment unavailable for pid %d: %s" pid
    error

let windows_pipe_preserve_descendants_warning ~error =
  Printf.sprintf
    "Windows pipe failed to preserve descendants after root exit: %s" error

(* Windows kill_process: OpenProcess(PROCESS_TERMINATE),
   TerminateProcess(exit 1), CloseHandle. *)
let windows_terminate_exit_code = 1
let process_terminate_access = 0x0001

(* Interrupt: unix SIGINT to group; Windows kill; else
   unsupported-signal error. *)
let unsupported_interrupt_error =
  "process interrupt is not supported by this process backend"

(* ---- pty.rs ---- *)

let pty_missing_program_error = "missing program for PTY spawn"
let default_terminal_rows = 24
let default_terminal_cols = 80
let pty_stderr_channel_capacity = 1

type terminal_size = { rows : int; cols : int }

let default_terminal_size =
  { rows = default_terminal_rows; cols = default_terminal_cols }

(* PtySize pixel dimensions are always 0. *)
let pty_pixel_size = (0, 0)

(* resolve_pty_program (unix, no inherited fds): names starting
   with a normal component search child PATH (cwd-joined dirs,
   X_OK non-dir); ./ ../ / names join cwd directly. *)
let pty_path_resolution_error = "Unable to resolve the PATH"

let pty_executable_not_found_error program =
  Printf.sprintf "Unable to find executable %s in PTY PATH" program

let pty_program_searches_path program =
  (* first component Normal: not /, ./, ../ *)
  not
    (program = "" || program.[0] = '/'
    || (String.length program >= 2 && String.sub program 0 2 = "./")
    || (String.length program >= 3 && String.sub program 0 3 = "../"))

(* uses_portable_status: Inherited empty or Attached = portable
   status + SendEof stdin close + default SHELL injection;
   Inherited non-empty = legacy status, NoEof. *)
let pty_uses_portable_status = function
  | Fds_inherited [] -> true
  | Fds_inherited _ -> false
  | Fds_attached _ -> true

type stdin_close_behavior = Close_send_eof | Close_no_eof

let pty_stdin_close_behavior fds =
  if pty_uses_portable_status fds then Close_send_eof else Close_no_eof

let pty_injects_default_shell ~fds ~env_has_shell =
  pty_uses_portable_status fds && not env_has_shell

(* openpty failure wording; master/slave both CLOEXEC. *)
let openpty_failure_error error =
  Printf.sprintf "failed to openpty: %s" error

(* configure_child_terminal: reset SIGCHLD/HUP/INT/QUIT/TERM/
   ALRM to SIG_DFL, clear signal mask, setsid, TIOCSCTTY on
   fd 0. Async-signal-safe; also the legacy pre_exec. *)
(* Signal numbers are Linux; macOS SIGCHLD is 20, the rest match. *)
let child_terminal_reset_signals_linux =
  [ 17; 1; 2; 3; 15; 14 (* SIGCHLD HUP INT QUIT TERM ALRM *) ]

(* close_inherited_fds_except variants:
   - Linux: close_range(CLOEXEC) over gaps in keep-list, then
     /proc/self/fd getdents64 fallback marking CLOEXEC.
   - macOS: proc_pidinfo list (1024 stack entries), close
     inheritable only; fallbacks sized table, then RLIMIT_NOFILE.
   - other unix: /dev/fd enumeration, keep CLOEXEC (exec-error
     pipe), best-effort.
   All keep stdio + preserved fds; failures never block launch. *)
let macos_fd_list_stack_entries = 1024
let linux_getdents_buffer_bytes = 4096
let linux_close_range_first = 3

(* Linux close_range gap walk: ranges between kept fds. *)
let linux_close_range_gaps preserved =
  let kept =
    List.sort compare (List.filter (fun fd -> fd >= 3) preserved)
  in
  let rec go first = function
    | [] -> [ (first, max_int) ]
    | fd :: rest ->
        if fd = first then go (first + 1) rest
        else (first, fd - 1) :: go (fd + 1) rest
  in
  go linux_close_range_first kept

(* make_fds_inheritable: clear FD_CLOEXEC in child only;
   attach_fds is a no-op for the empty list. *)
let attach_fds_noop fds = fds = []

(* unix_io PtyIo: dup master, O_NONBLOCK, readiness I/O;
   reader 8192 buffer, EIO = EOF; writer SendEof writes
   newline + VEOF when VEOF != 0. *)
let pty_io_requires_tokio_error =
  "PTY I/O requires a Tokio runtime with I/O enabled"

let pty_eof_bytes ~veof =
  if veof = 0 then [] else [ 0x0A; veof ]

(* Portable (non-unix) PTY: env_clear + explicit env, cwd,
   arg0 replaces program on Windows; reader WouldBlock sleeps
   5ms; stderr channel exists but unused. *)
let portable_pty_would_block_sleep_ms = 5

(* ---- spawn_helper (Linux fresh-image setup) ---- *)

let spawn_helper_arg = "--codex-run-as-process-setup"
let spawn_helper_max_env_bytes = 8 * 1024 * 1024
let spawn_helper_report_prefix = 0
let spawn_helper_exe = "/proc/self/exe"
let spawn_helper_invalid_report_error = "invalid spawn helper report"
let spawn_helper_failure_exit_code = 127

type spawn_helper_setup = Setup_pipe | Setup_pty

let spawn_helper_setup_arg = function
  | Setup_pipe -> "pipe"
  | Setup_pty -> "pty"

(* Helper argv: [arg, control_fd, parent_pid, pipe|pty,
   inherited_fds_csv, cwd-or-".", program, arg0-or-program,
   args...]; helper env is empty, environment transfers over
   the control socket as u32-LE length + NUL-joined k=v. *)
let spawn_helper_argv ~control_fd ~parent_pid ~setup ~inherited_fds ~cwd
    ~program ~arg0 ~args =
  [ spawn_helper_arg;
    string_of_int control_fd;
    string_of_int parent_pid;
    spawn_helper_setup_arg setup;
    String.concat "," (List.map string_of_int inherited_fds);
    (match cwd with Some cwd -> cwd | None -> ".");
    program;
    (match arg0 with Some arg0 -> arg0 | None -> program) ]
  @ args

let spawn_helper_env_payload env =
  String.concat ""
    (List.map (fun (k, v) -> k ^ "=" ^ v ^ "\000") env)

let spawn_helper_env_too_large payload =
  String.length payload > spawn_helper_max_env_bytes

(* Report protocol: read up to 6 bytes. Empty = bootstrap
   failed before dispatch, target never ran, direct spawn is
   safe (kill+reap helper). [0] = exec acknowledged. [0]+errno
   LE = setup failure. Anything else is invalid. *)
type spawn_helper_report =
  | Report_bootstrap_failed
  | Report_exec_acknowledged
  | Report_setup_failed of int
  | Report_invalid

let spawn_helper_parse_report bytes =
  let n = String.length bytes in
  if n = 0 then Report_bootstrap_failed
  else if (n <> 1 && n <> 5) || Char.code bytes.[0] <> spawn_helper_report_prefix
  then Report_invalid
  else if n = 5 then
    let errno =
      Char.code bytes.[1]
      lor (Char.code bytes.[2] lsl 8)
      lor (Char.code bytes.[3] lsl 16)
      lor (Char.code bytes.[4] lsl 24)
    in
    Report_setup_failed errno
  else Report_exec_acknowledged

(* init_spawn_helper: argv[1] == helper arg dispatches before
   threads/init; empty argv reads /proc/self/cmdline (musl
   constructors); registration requires /proc/self/exe metadata.
   Unregistered executables keep existing spawn behavior. *)
let spawn_helper_dispatches argv =
  match argv with _ :: arg :: _ -> arg = spawn_helper_arg | _ -> false

(* Helper main validation: control fd > 2 and open, parent pid
   > 0, setup pipe|pty, preserved csv parses, then cwd/program/
   arg0 present; any failure exits 127 with no diagnostics
   (argv/env may contain secrets). Control fd gets CLOEXEC so
   the report socket closes exactly at target exec. Setup:
   pipe = detach + parent-death, pty = configure terminal;
   then close inherited except preserved, read env (cap 8MiB,
   E2BIG), entries must contain '=', write prefix, exec. *)
let spawn_helper_control_fd_valid ~fd ~is_open = fd > 2 && is_open
let spawn_helper_no_diagnostics = true

(* Cancellation of a starting child kills both process group
   and pid (covers both sides of setsid + pre-ack window). *)
let starting_child_kill_targets pid = [ -pid; pid ]

(* ---- process.rs handle semantics ---- *)

let default_output_bytes_cap = 1024 * 1024
let combine_output_channel_capacity = 256
let driver_channel_capacity = 256

(* ProcessHandle: writer_sender after close returns a dead
   channel (capacity 1, receiver dropped); resize prefers local
   PTY handles (TIOCSWINSZ, pixel 0), then driver resizer, else
   "process is not attached to a PTY"; lock failures worded. *)
let resize_not_pty_error = "process is not attached to a PTY"
let resize_lock_handles_error = "failed to lock PTY handles"
let resize_lock_resizer_error = "failed to lock PTY resizer"

(* signal: lock/killer absent = Ok; Windows successful signal
   consumes the killer. terminate: kill + abort readers/writer,
   wait handle dropped not aborted (waiter must reap).
   terminate_gracefully: single permit, request_exit, 50ms
   grace, terminate, close semaphore. Drop = terminate. *)
let process_handle_drop_terminates = true

(* spawn_from_driver: exit code defaults -1 when the exit
   channel closes empty; after exit is seen, stream readers
   wait for broadcast close (no fixed grace) and skip lagged
   chunks; Windows interrupt terminates only for non-tty
   drivers with a terminator. *)
let driver_exit_default_code = -1

let driver_interrupt_terminates ~platform ~has_terminator ~tty =
  platform = Host_windows && has_terminator && not tty

(* ---- windows_input.rs normalizer ---- *)

(* ConPTY input: LF -> CR, CRLF collapses (even split across
   writes), BS (0x08) -> DEL (0x7F), rest unchanged. *)
type windows_tty_input_normalizer = { previous_was_cr : bool }

let windows_input_normalizer_new = { previous_was_cr = false }

let windows_input_normalize state bytes =
  let buf = Buffer.create (String.length bytes) in
  let previous_was_cr = ref state.previous_was_cr in
  String.iter
    (fun byte ->
      (match byte with
      | '\008' -> Buffer.add_char buf '\127'
      | '\n' -> if not !previous_was_cr then Buffer.add_char buf '\r'
      | c -> Buffer.add_char buf c);
      previous_was_cr := byte = '\r')
    bytes;
  ({ previous_was_cr = !previous_was_cr }, Buffer.contents buf)

(* ---- win/job.rs Job Object semantics (P2) ---- *)

let job_object_limit_kill_on_job_close = 0x0000_2000
let job_object_limit_breakaway_ok = 0x0000_0800
let create_suspended_flag = 0x0000_0004
let create_unicode_environment_flag = 0x0000_0400
let extended_startupinfo_present_flag = 0x0008_0000
let startf_use_std_handles = 0x0000_0100
let still_active_exit_code = 259

(* create: KILL_ON_JOB_CLOSE | BREAKAWAY_OK;
   create_without_breakaway: KILL_ON_JOB_CLOSE only;
   preserve_descendants: BREAKAWAY_OK only (disables kill and
   kill-on-close), idempotent, races terminate by lock order. *)
let job_create_limit_flags =
  job_object_limit_kill_on_job_close lor job_object_limit_breakaway_ok

let job_create_without_breakaway_flags = job_object_limit_kill_on_job_close
let job_preserve_descendants_flags = job_object_limit_breakaway_ok
let job_state_lock_poisoned_error = "job state lock poisoned"

(* prepare_suspended_spawn replaces all creation flags with
   CREATE_NO_WINDOW | CREATE_SUSPENDED + kill_on_drop, so job
   assignment happens before the child runs. *)
let job_prepare_suspended_flags =
  create_no_window_flag lor create_suspended_flag

(* assign_and_resume: open with SET_QUOTA|TERMINATE|
   SUSPEND_RESUME|SYNCHRONIZE, assign, NtResumeProcess; resume
   failure terminates (exit 1) and errors with NTSTATUS hex;
   assignment failure resumes uncontained with a warning. *)
let process_set_quota_access = 0x0100
let process_suspend_resume_access = 0x0800
let synchronize_access = 0x0010_0000
let process_query_limited_information_access = 0x1000

let job_assign_resume_access =
  process_set_quota_access lor process_terminate_access
  lor process_suspend_resume_access lor synchronize_access

let job_resume_failure_error ~status =
  Printf.sprintf "failed to resume suspended process: NTSTATUS %#x" status

let job_contained_resume_failure_error ~status =
  Printf.sprintf "failed to resume contained process: NTSTATUS %#x" status

let job_assignment_unavailable_warning ~pid ~error =
  Printf.sprintf "Windows process job assignment unavailable for pid %d: %s"
    pid error

(* spawn_background fallback: any contained-spawn failure
   removes suspension (CREATE_NO_WINDOW) and retries plain.
   spawn_running_background: assign after start, drop job on
   assignment failure. *)
let job_background_fallback_flags = create_no_window_flag

(* terminate_and_wait: stop root, rescan members (16-word list
   doubling on ERROR_MORE_DATA), confirm IsProcessInJob before
   signaling (pid reuse), PermissionDenied on stop = already
   exited, bounded waits capped below INFINITE (u32::MAX-1 ms),
   deadline = TimedOut; TerminateOnDrop guard. *)
let job_member_list_initial_words = 16
let job_wait_max_millis = 4_294_967_294 (* u32::MAX - 1 *)

let job_terminate_on_drop_warning ~error =
  Printf.sprintf
    "Failed to terminate Windows job after an interrupted restart: %s" error

(* ---- win/psuedocon.rs + conpty.rs (P2) ---- *)

let pseudoconsole_resize_quirk = 0x2
let pseudoconsole_passthrough_mode = 0x8
let min_conpty_build = 17_763

let conpty_supported ~build =
  match build with Some build -> build >= min_conpty_build | None -> false

let conpty_unsupported_message =
  "this system does not support conpty.  Windows 10 October 2018 or newer \
   is required"

let conpty_create_failure_error ~hresult =
  Printf.sprintf "failed to create psuedo console: HRESULT %d" hresult

let conpty_resize_failure_error ~cols ~rows ~hresult =
  Printf.sprintf "failed to resize console to %dx%d: HRESULT: %d" cols rows
    hresult

let conpty_release_failure_warning ~hresult =
  Printf.sprintf "failed to release pseudoconsole ownership: HRESULT %d"
    hresult

let conpty_writer_taken_error = "writer already taken"

(* ConPTY spawn: job created first; STARTUPINFOEXW with
   STARTF_USESTDHANDLES and INVALID_HANDLE_VALUE std handles;
   attribute list capacity 2 (pseudoconsole + job list, atomic
   containment required); CreateProcessW inherit=false, flags
   EXTENDED_STARTUPINFO_PRESENT | CREATE_UNICODE_ENVIRONMENT;
   thread handle closed, creation handles dropped after attach,
   ReleasePseudoConsole when available (Win11 24H2+). *)
let proc_thread_attribute_job_list = 0x0002_000D
let proc_thread_attribute_pseudoconsole = 0x0002_0016
let proc_thread_attribute_handle_list = 0x0002_0002
let conpty_attribute_capacity = 2

let conpty_creation_flags =
  extended_startupinfo_present_flag lor create_unicode_environment_flag

let initialize_proc_thread_attribute_list_error ~error =
  Printf.sprintf "InitializeProcThreadAttributeList failed: %s" error

let update_proc_thread_attribute_error ~error =
  Printf.sprintf "UpdateProcThreadAttribute failed: %s" error

(* cwd resolution: explicit cwd, else USERPROFILE when a
   directory, else none; NUL rejected; absolutized. *)
let conpty_cwd_nul_error = "working directory contains a NUL"
let conpty_missing_program_error = "missing program name"

let conpty_invalid_argument_error arg =
  Printf.sprintf "invalid encoding for command line argument %S" arg

(* Default program: ComSpec env or cmd.exe. PATH search uses
   PATHEXT (default .EXE) with extension replacement. *)
let conpty_default_program ~comspec =
  match comspec with Some comspec -> comspec | None -> "cmd.exe"

let conpty_default_pathext = ".EXE"

(* Environment block: k=v\0... \0 (UTF-16 upstream). *)
let windows_env_block env =
  String.concat "" (List.map (fun (k, v) -> k ^ "=" ^ v ^ "\000") env)
  ^ "\000"

(* append_quoted: quote when empty or containing space/tab/
   newline/VT/quote; backslashes doubled before quote/end. *)
let windows_quote_arg arg =
  let needs_quote =
    arg = ""
    || String.exists
         (fun c -> c = ' ' || c = '\t' || c = '\n' || c = '\011' || c = '"')
         arg
  in
  if not needs_quote then arg
  else
    let buf = Buffer.create (String.length arg + 2) in
    Buffer.add_char buf '"';
    let n = String.length arg in
    let i = ref 0 in
    while !i < n do
      let backslashes = ref 0 in
      while !i < n && arg.[!i] = '\\' do
        incr i;
        incr backslashes
      done;
      if !i >= n then
        for _ = 1 to !backslashes * 2 do
          Buffer.add_char buf '\\'
        done
      else if arg.[!i] = '"' then begin
        for _ = 1 to (!backslashes * 2) + 1 do
          Buffer.add_char buf '\\'
        done;
        Buffer.add_char buf '"';
        incr i
      end
      else begin
        for _ = 1 to !backslashes do
          Buffer.add_char buf '\\'
        done;
        Buffer.add_char buf arg.[!i];
        incr i
      end
    done;
    Buffer.add_char buf '"';
    Buffer.contents buf

let windows_command_line argv =
  String.concat " " (List.map windows_quote_arg argv)

(* WinChild exit: GetExitCodeProcess STILL_ACTIVE = running;
   completion preserves descendants; wait = WaitForSingleObject
   INFINITE then exit code; kill warns instead of erroring;
   Future poll spawns a waiter thread per Pending poll. *)
let win_child_preserve_warning ~error =
  Printf.sprintf "ConPTY failed to preserve descendants after root exit: %s"
    error

let win_child_kill_warning ~error =
  Printf.sprintf "ConPTY failed to terminate process tree: %s" error

let win_child_exit_status_error_context =
  "Failed to retrieve process exit status"

(* ---- windows-sandbox spawn_prep.rs (P2 semantics) ---- *)

type spawn_prep_options = {
  inherit_path : bool;
  add_git_safe_directory : bool;
}

(* prepare_spawn_context_common order: resolve permissions,
   normalize null-device env, pager defaults, optional PATH
   inheritance, optional git safe.directory, ensure codex_home,
   create <codex_home>/.sandbox (logs base), log start, compute
   uses_write_capabilities. Legacy adds no-network env when the
   policy blocks network. *)
let windows_sandbox_logs_dir_name = ".sandbox"

let spawn_prep_common_steps options =
  [ "resolve_permissions"; "normalize_null_device_env";
    "ensure_non_interactive_pager" ]
  @ (if options.inherit_path then [ "inherit_path_env" ] else [])
  @ (if options.add_git_safe_directory then [ "inject_git_safe_directory" ]
     else [])
  @ [ "ensure_codex_home_exists"; "create_sandbox_base"; "log_start";
      "uses_write_capabilities_for_cwd" ]

(* Legacy session security: write-capability roots need at
   least one root capability SID (verbatim refusal); otherwise
   readonly token with the readonly cap SID. Capability roots
   sorted by canonical path, deduped; matching root = deepest
   containing; deny roots = overlapping, or all when none
   overlap. Null device allowed only for workspace-write. *)
let workspace_write_no_capability_sids_error =
  "workspace-write sandbox has no writable root capability SIDs"

let deny_capability_roots ~overlapping ~all =
  if overlapping = [] then all else overlapping

(* ---- windows-sandbox env.rs ---- *)

let env_assoc name env = List.assoc_opt name env

let env_set_default name value env =
  if List.mem_assoc name env then env else (name, value) :: env

let env_set name value env = (name, value) :: List.remove_assoc name env

(* normalize_null_device_env: trimmed lowercase "/dev/null" or
   "\\dev\\null" spellings become "NUL". *)
let normalize_null_device_value value =
  let trimmed =
    let s = String.lowercase_ascii value in
    let rec trim_left i =
      if i < String.length s && (s.[i] = ' ' || s.[i] = '\t') then
        trim_left (i + 1)
      else i
    in
    let rec trim_right i =
      if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t') then
        trim_right (i - 1)
      else i
    in
    String.sub s (trim_left 0) (trim_right (String.length s) - trim_left 0)
  in
  if trimmed = "/dev/null" || trimmed = "\\\\dev\\\\null" then "NUL"
  else value

let ensure_non_interactive_pager env =
  env
  |> env_set_default "GIT_PAGER" "more.com"
  |> env_set_default "PAGER" "more.com"
  |> env_set_default "LESS" ""

let inherit_path_env ~parent_path ~parent_pathext env =
  let env =
    match (env_assoc "PATH" env, parent_path) with
    | None, Some path -> env_set "PATH" path env
    | _ -> env
  in
  match (env_assoc "PATHEXT" env, parent_pathext) with
  | None, Some pathext -> env_set "PATHEXT" pathext env
  | _ -> env

(* apply_no_network_to_env defaults (existing values win except
   SBX_NONET_ACTIVE which is forced), denybin stubs for ssh/scp
   (.bat/.cmd "@echo off\r\nexit /b 1\r\n" under ~/.sbx-denybin),
   curl/wget stubs removed, denybin prepended to PATH,
   PATHEXT reordered .BAT/.CMD first. *)
let no_network_env_defaults =
  [ ("HTTP_PROXY", "http://127.0.0.1:9");
    ("HTTPS_PROXY", "http://127.0.0.1:9");
    ("ALL_PROXY", "http://127.0.0.1:9");
    ("NO_PROXY", "localhost,127.0.0.1,::1");
    ("PIP_NO_INDEX", "1");
    ("PIP_DISABLE_PIP_VERSION_CHECK", "1");
    ("NPM_CONFIG_OFFLINE", "true");
    ("CARGO_NET_OFFLINE", "true");
    ("GIT_HTTP_PROXY", "http://127.0.0.1:9");
    ("GIT_HTTPS_PROXY", "http://127.0.0.1:9");
    ("GIT_SSH_COMMAND", "cmd /c exit 1");
    ("GIT_ALLOW_PROTOCOLS", "") ]

let denybin_dir_name = ".sbx-denybin"
let denybin_stub_content = "@echo off\r\nexit /b 1\r\n"
let denybin_tools = [ "ssh"; "scp" ]
let denybin_removed_tools = [ "curl"; "wget" ]
let no_home_dir_error = "no home dir"

let apply_no_network_env env =
  let env = env_set "SBX_NONET_ACTIVE" "1" env in
  List.fold_left
    (fun env (name, value) -> env_set_default name value env)
    env no_network_env_defaults

let prepend_path_entry ~prefix ~existing =
  let parts = String.split_on_char ';' existing in
  match parts with
  | first :: _ when String.lowercase_ascii first = String.lowercase_ascii prefix ->
      existing
  | _ -> if existing = "" then prefix else prefix ^ ";" ^ existing

let reorder_pathext_for_stubs pathext =
  let exts =
    List.filter (fun e -> e <> "") (String.split_on_char ';' pathext)
  in
  let upper = List.map String.uppercase_ascii exts in
  let front =
    List.filter_map
      (fun want ->
        let rec find i = function
          | [] -> None
          | e :: rest ->
              if List.nth upper i = want then Some e else find (i + 1) rest
        in
        find 0 exts)
      [ ".BAT"; ".CMD" ]
  in
  let rest =
    List.filter
      (fun e ->
        let u = String.uppercase_ascii e in
        u <> ".BAT" && u <> ".CMD")
      exts
  in
  String.concat ";" (front @ rest)

let default_pathext = ".COM;.EXE;.BAT;.CMD"

(* ---- windows-sandbox process.rs / conpty (P2) ---- *)

(* make_env_block: entries sorted by uppercase key then exact
   spelling, deduped case-insensitively keeping the first
   spelling; k=v\0 terminated by an extra \0. *)
let ordered_env_entries env =
  let sorted =
    List.sort
      (fun (a, _) (b, _) ->
        match compare (String.uppercase_ascii a) (String.uppercase_ascii b) with
        | 0 -> compare a b
        | c -> c)
      env
  in
  let rec dedup seen = function
    | [] -> []
    | ((k, _) as entry) :: rest ->
        let upper = String.uppercase_ascii k in
        if List.mem upper seen then dedup seen rest
        else entry :: dedup (upper :: seen) rest
  in
  dedup [] sorted

let make_env_block env = windows_env_block (ordered_env_entries env)

(* create_process_as_user parameters: job created first
   ("create process job" context); console mode NoWindow adds
   CREATE_NO_WINDOW when a token is present; desktop-app policy
   attribute preserved; std handles inheritable
   (STARTF_USESTDHANDLES); flags CREATE_UNICODE_ENVIRONMENT |
   EXTENDED_STARTUPINFO_PRESENT | console flags; failure
   surfaces raw OS error with context. *)
let create_process_job_context = "create process job"

type console_mode = Console_no_window | Console_inherit

let create_process_as_user_flags ~has_token ~console_mode =
  let console_flags =
    match (has_token, console_mode) with
    | true, Console_no_window -> create_no_window_flag
    | _ -> 0
  in
  create_unicode_environment_flag lor extended_startupinfo_present_flag
  lor console_flags

let get_std_handle_failure_error ~code =
  Printf.sprintf "GetStdHandle failed: %d" code

let set_handle_information_failure_error ~code =
  Printf.sprintf "SetHandleInformation failed: %d" code

(* spawn_process_with_pipes: CreatePipe stdin/stdout/stderr in
   order, verbatim failure wording per pipe. *)
let create_pipe_failure_error ~which ~code =
  Printf.sprintf "CreatePipe %s failed: %d" which code

let create_pipe_order = [ "stdin"; "stdout"; "stderr" ]

(* Sandbox ConPTY spawn mirrors utils/pty: STARTF_USESTDHANDLES,
   job + pseudoconsole + desktop-app attributes, flags
   EXTENDED_STARTUPINFO_PRESENT | CREATE_UNICODE_ENVIRONMENT. *)
let sandbox_conpty_creation_flags = conpty_creation_flags

(* proc_thread_attr (windows-sandbox): handle list 0x20002,
   job list 0x2000D, pseudoconsole 0x20016; desktop-app policy
   = BREAKAWAY_DISABLE_PROCESS_TREE | BREAKAWAY_OVERRIDE;
   size probe then initialize; zero size = last error. *)
let desktop_app_policy_flags =
  [ "PROCESS_CREATION_DESKTOP_APP_BREAKAWAY_DISABLE_PROCESS_TREE";
    "PROCESS_CREATION_DESKTOP_APP_BREAKAWAY_OVERRIDE" ]

(* ---- launch_environment.rs ---- *)

let launch_payload_env_arg = "--launch-payload-env"
let launch_payload_env_threshold_utf16 = 24_000

(* Payloads over 24000 UTF-16 units move to chunked env
   transport; small launches keep the argv protocol. Inherited
   transport keys are always stripped first. *)
let launch_needs_environment ~utf16_len =
  utf16_len > launch_payload_env_threshold_utf16

(* ---- stdio_bridge.rs ---- *)

let stdio_forward_chunk_bytes = 8 * 1024

(* forward_sandbox_session_stdio returns the session exit code
   after forwarding stdin/stdout/stderr concurrently. *)
let stdio_bridge_returns_exit_code = true

(* ---- macOS seatbelt session spawn parameters (P2) ---- *)

(* Seatbelt wrapping happens in prepare; session spawn is the
   plain PTY/pipe path of /usr/bin/sandbox-exec with -p/-f
   profile, -D parameters, --, command (argv in
   Codex_platform_spawn.seatbelt_session_argv). CODEX_SANDBOX=
   seatbelt marks the child environment. Native posix_spawn is
   preferred (relative program / explicit descriptors / new
   session / inherited fds); descriptor cleanup is the
   proc_pidinfo sweep; group signals retry members on EPERM. *)
let seatbelt_executable = P.seatbelt_executable

let seatbelt_child_env env =
  env_set codex_sandbox_env_var seatbelt_sandbox_env_value env

(* ---- Linux session spawn parameters ---- *)

(* Linux wrapped commands spawn through the helper stages
   (outer bwrap -> inner seccomp -> supervisor) transcribed in
   Codex_linux_sandbox; the direct pipe/pty path is NewSession
   + explicit descriptors + parent-death SIGTERM, via the
   spawn helper when registered, else native/Tokio fallback.
   Exit codes: 128+signal, -1 on wait error. *)
let linux_pipe_spawn_uses_helper_first = true
let linux_wait_error_exit_code = -1

(* Summary decision: which execution arm a prepared request
   takes on each platform. *)
type execution_arm =
  | Arm_linux_helper_stages
  | Arm_linux_pipe_pty
  | Arm_macos_seatbelt_exec
  | Arm_macos_pipe_pty
  | Arm_windows_restricted_token
  | Arm_windows_conpty_job
  | Arm_windows_pipe_job
  | Arm_unavailable of string

let execution_arm ~platform ~sandbox_is_windows_restricted
    ~sandbox_is_seatbelt ~sandbox_is_linux ~tty =
  match platform with
  | Host_linux ->
      if sandbox_is_windows_restricted then
        Arm_unavailable windows_spawn_unavailable
      else if sandbox_is_linux then Arm_linux_helper_stages
      else Arm_linux_pipe_pty
  | Host_macos ->
      if sandbox_is_windows_restricted then
        Arm_unavailable windows_spawn_unavailable
      else if sandbox_is_seatbelt then Arm_macos_seatbelt_exec
      else Arm_macos_pipe_pty
  | Host_windows ->
      if sandbox_is_windows_restricted then Arm_windows_restricted_token
      else if tty then Arm_windows_conpty_job
      else Arm_windows_pipe_job
