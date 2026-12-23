(* exec_command/write_stdin PTY + platform spawn edges,
   round 5 (tools side).
   Upstream: utils/pty/src/{lib,process,pipe,pty,
   process_group,child_command,child_reaper,windows_input,
   linux_fds,spawn_helper}.rs, core/src/unified_exec/
   {mod,process,process_state}.rs.
   The running pipe/PTY sessions live in codex_exec.ml
   (ococ forkpty engine reused there); this module
   transcribes the handle/terminator/signal state machines
   and spawn contract edges around them so wiring matches
   upstream exactly. No process is spawned here. *)

(* ---- constants ---- *)

let default_output_bytes_cap = 1024 * 1024
let read_chunk_bytes = 8_192
let writer_channel_capacity = 128
let stdout_channel_capacity = 128
let stderr_channel_capacity = 128
let pty_stderr_channel_capacity = 1 (* PTY merges stderr; dummy channel *)
let driver_channel_capacity = 256
let combined_broadcast_capacity = 256
let dead_writer_channel_capacity = 1
let cancellation_termination_grace_ms = 50
let reap_batch_size = 64
let reap_poll_timeout_ms = 10
let would_block_sleep_ms = 5
let spawn_helper_arg = "--codex-run-as-process-setup"
let spawn_helper_max_env_bytes = 8 * 1024 * 1024
let spawn_helper_report_prefix = 0
let spawn_helper_exe = "/proc/self/exe"

let min_yield_time_ms = 250
let windows_initial_exec_yield_floor_ms = 10_000
let min_empty_yield_time_ms = 5_000
let max_yield_time_ms = 30_000
let default_max_background_terminal_timeout_ms = 300_000
let default_max_output_tokens = 10_000
let unified_exec_output_max_bytes = 1024 * 1024
let unified_exec_output_max_tokens = unified_exec_output_max_bytes / 4
let max_unified_exec_processes = 64
let max_trace_id_bytes = 256

(* trace_id: empty or over-256-byte ids are dropped, not
   truncated. *)
let trace_id id =
  if id <> "" && String.length id <= max_trace_id_bytes then Some id else None

(* clamp_yield_time: Windows floors the initial exec yield
   at 10s before the shared [250, 30000] clamp. *)
let clamp_yield_time ~windows yield_time_ms =
  let yield_time_ms =
    if windows then max yield_time_ms windows_initial_exec_yield_floor_ms
    else yield_time_ms
  in
  max min_yield_time_ms (min max_yield_time_ms yield_time_ms)

(* write_stdin yield clamps: empty poll (pure wait) floors at
   5000, non-empty input floors at 250; both cap at the
   manager's max_write_stdin_yield_time_ms. *)
let clamp_write_stdin_yield ~input_empty ~max_yield yield_time_ms =
  let floor = if input_empty then min_empty_yield_time_ms else min_yield_time_ms in
  max floor (min max_yield yield_time_ms)

(* ---- exit status ---- *)

type exit_status = Exited of int | Signaled of int | Exit_unknown

(* exit_code_from_status: normal code wins; Unix signal
   death is 128+signal; anything else is -1. *)
let exit_code_from_status = function
  | Exited code -> code
  | Signaled signal -> 128 + signal
  | Exit_unknown -> -1

(* Driver exit channel failure also reports -1. *)
let driver_exit_code = function Some code -> code | None -> -1

(* ---- terminal size / resize ---- *)

type terminal_size = { rows : int; cols : int }

let default_terminal_size = { rows = 24; cols = 80 }

(* PtySize pixel dimensions are always 0. *)
let pty_size_pixels _size = (0, 0)

let resize_lock_handles_error = "failed to lock PTY handles"
let resize_lock_resizer_error = "failed to lock PTY resizer"
let resize_not_pty_error = "process is not attached to a PTY"

(* Resize order: local PTY handles first (TIOCSWINSZ on the
   master fd); only when there are no local handles does the
   driver resizer run; neither is the not-a-PTY error. *)
type resize_backend = Resize_local_pty | Resize_driver | Resize_none

let resize_outcome = function
  | Resize_local_pty | Resize_driver -> Ok ()
  | Resize_none -> Error resize_not_pty_error

(* ---- ProcessHandle state machine ---- *)

(* Handle parts are taken at most once: writer_tx, killer,
   writer/wait handles. Exit code is write-once (OnceLock);
   has_exited is exactly "exit code present". *)
type process_handle = {
  mutable writer_open : bool;
  mutable killer_present : bool;
  mutable exit_code : int option;
  mutable graceful_permit_available : bool;
  mutable graceful_closed : bool;
  mutable readers_aborted : bool;
  mutable writer_aborted : bool;
  mutable wait_dropped_not_aborted : bool;
}

let create_process_handle () =
  {
    writer_open = true;
    killer_present = true;
    exit_code = None;
    graceful_permit_available = true;
    graceful_closed = false;
    readers_aborted = false;
    writer_aborted = false;
    wait_dropped_not_aborted = false;
  }

let has_exited handle = handle.exit_code <> None

let set_exit_code handle code =
  match handle.exit_code with
  | Some _ -> false
  | None ->
      handle.exit_code <- Some code;
      true

(* writer_sender after close_stdin returns a sender whose
   receiver is already dropped: sends fail immediately
   rather than queueing. *)
type writer_sender = Writer_live | Writer_dead

let writer_sender handle = if handle.writer_open then Writer_live else Writer_dead

let close_stdin handle = handle.writer_open <- false

(* request_terminate: takes the killer and kills, leaving
   reader/writer tasks alive so output drains to EOF.
   Idempotent: second call has no killer. *)
let request_terminate handle =
  if handle.killer_present then begin
    handle.killer_present <- false;
    true
  end
  else false

(* terminate: request_terminate + abort readers and writer;
   the wait handle is dropped, NOT aborted, so a queued PTY
   waiter still reaps the child. Drop = terminate. *)
let terminate handle =
  ignore (request_terminate handle);
  handle.readers_aborted <- true;
  handle.writer_aborted <- true;
  handle.wait_dropped_not_aborted <- true

(* signal: lock failure or absent killer is silent Ok. On
   Windows a successful interrupt consumes the killer
   (interrupt terminates); on Unix the killer stays. *)
type signal_result = Signal_ok | Signal_unsupported of string

let unsupported_interrupt_error =
  "process interrupt is not supported by this process backend"

let signal_interrupt handle ~windows ~backend_supports =
  if not handle.killer_present then Signal_ok
  else if not backend_supports then Signal_unsupported unsupported_interrupt_error
  else begin
    if windows then handle.killer_present <- false;
    Signal_ok
  end

(* terminate_gracefully: first caller holds the only permit;
   SIGTERM (request_exit) is sent only if not already
   exited; if sent, wait the full 50ms grace even if the
   leader exits first (group members may lag); then
   terminate and close the semaphore so later callers and
   wait_for_graceful_termination return immediately. *)
type graceful_plan = {
  send_term : bool;
  grace_ms : int;
  then_terminate : bool;
}

let terminate_gracefully_plan handle ~request_exit_succeeds =
  if handle.graceful_closed || not handle.graceful_permit_available then None
  else begin
    handle.graceful_permit_available <- false;
    let send_term = (not (has_exited handle)) && request_exit_succeeds in
    Some
      {
        send_term;
        grace_ms = (if send_term then cancellation_termination_grace_ms else 0);
        then_terminate = true;
      }
  end

let finish_graceful_termination handle =
  terminate handle;
  handle.graceful_closed <- true

(* ---- ChildTerminator backends ---- *)

type terminator_kind =
  | Terminator_pipe_unix (* SIGINT/SIGTERM/SIGKILL to process group *)
  | Terminator_pipe_windows_job
  | Terminator_pipe_windows_process (* TerminateProcess(pid, 1) *)
  | Terminator_pty_killer
  | Terminator_closure of { interrupt_terminates : bool }
  | Terminator_unsupported_platform

(* ClosureTerminator: interrupt is unsupported unless the
   Windows non-tty driver case, where interrupt = kill.
   Kill invokes the closure every time it is called (the
   closure itself is not taken). *)
let closure_signal ~interrupt_terminates =
  if interrupt_terminates then Signal_ok
  else Signal_unsupported unsupported_interrupt_error

let windows_terminate_exit_code = 1

(* ---- process_group.rs ---- *)

(* detach_from_tty: setsid; EPERM (already group leader)
   falls back to setpgid(0,0); other errors propagate. *)
type detach_outcome = Detached_session | Detached_group_fallback | Detach_error of string

let detach_outcome ~setsid_errno =
  match setsid_errno with
  | None -> Detached_session
  | Some 1 (* EPERM *) -> Detached_group_fallback
  | Some errno -> Detach_error (Printf.sprintf "setsid failed: errno %d" errno)

(* Parent-death signal (Linux): PR_SET_PDEATHSIG=SIGTERM,
   then re-check getppid against the pre-spawn parent pid;
   if it changed, raise SIGTERM immediately (parent died
   between fork and prctl). *)
type pdeathsig_outcome = Pdeathsig_armed | Pdeathsig_raise_term | Pdeathsig_error

let pdeathsig_outcome ~prctl_ok ~ppid_changed =
  if not prctl_ok then Pdeathsig_error
  else if ppid_changed then Pdeathsig_raise_term
  else Pdeathsig_armed

(* Group signaling: ESRCH / NotFound means the group is
   gone: terminate returns Ok(false), kill/interrupt return
   Ok. Other errors propagate. macOS retries a
   PermissionDenied group signal against individual members
   (re-checking each member's pgid, leader last), and
   succeeds if at least one member was signalled. *)
type group_signal_outcome =
  | Group_signalled
  | Group_gone
  | Group_permission_denied
  | Group_error of string

let group_signal_result ~errno =
  match errno with
  | None -> Group_signalled
  | Some 3 (* ESRCH *) -> Group_gone
  | Some 13 (* EACCES *) -> Group_permission_denied
  | Some errno -> Group_error (Printf.sprintf "killpg failed: errno %d" errno)

let terminate_group_delivered = function
  | Group_signalled -> Ok true
  | Group_gone -> Ok false
  | Group_permission_denied -> Error "permission denied"
  | Group_error message -> Error message

(* wait_for_process_group_exit polls signal 0 every <=10ms
   until the group is gone or grace expires; a zombie or
   recycled pgid may keep it visible past resource release,
   so expiry is not an error. *)
let group_exit_poll_interval_ms remaining_ms = min remaining_ms 10

(* macOS member fallback buffer starts at 16 pids and
   doubles while proc_listpgrppids fills it completely. *)
let member_buffer_next_capacity current filled =
  if filled < current then None else Some (current * 2)

let invalid_pgid_error = "invalid process group ID"
let group_too_large_error = "process group is too large"

let valid_pgid pgid = pgid > 0

(* ---- child_command.rs spawn contract ---- *)

type process_mode = Mode_inherit | Mode_new_group | Mode_new_session
type descriptor_policy = Descriptors_inherit | Descriptors_explicit
type spawn_fallback = Fallback_compatible | Fallback_return_error
type child_drop_policy = Drop_kill_and_reap | Drop_reap_only
type child_stdin = Stdin_piped | Stdin_null | Stdin_file

(* Defaults: env cleared (only explicit vars), kill_on_drop,
   piped stdio, inherit mode/descriptors, compatible
   fallback, kill-and-reap. Windows adds CREATE_NO_WINDOW.
   NUL bytes in program/args/env are remembered from the
   original inputs even when std would replace them. *)
type command_defaults = {
  env_cleared : bool;
  kill_on_drop : bool;
  process_mode : process_mode;
  descriptor_policy : descriptor_policy;
  fallback : spawn_fallback;
  drop_policy : child_drop_policy;
  stdin : child_stdin;
}

let command_defaults =
  {
    env_cleared = true;
    kill_on_drop = true;
    process_mode = Mode_inherit;
    descriptor_policy = Descriptors_inherit;
    fallback = Fallback_compatible;
    drop_policy = Drop_kill_and_reap;
    stdin = Stdin_piped;
  }

let contains_nul text = String.contains text '\000'

(* Empty program is rejected before spawn with backend
   wording; cwd is entered by the OS during spawn (never
   silently substituted with HOME as portable-pty does). *)
let missing_program_error ~pty =
  if pty then "missing program for PTY spawn" else "missing program for pipe spawn"

let validate_program ~pty program =
  if program = "" then Error (missing_program_error ~pty) else Ok ()

(* attach_fds: empty list installs no pre_exec hook at all;
   otherwise fds are made inheritable in the child only,
   via async-signal-safe fcntl. *)
let attach_fds_installs_hook fds = fds <> []

(* Linux fd cleanup is best-effort: failures do not prevent
   launch and may leave unrelated descriptors inherited. *)
let fd_cleanup_failure_blocks_launch = false

(* ---- reader/writer loops ---- *)

type read_outcome =
  | Read_bytes of int
  | Read_eof
  | Read_interrupted
  | Read_would_block
  | Read_error

type reader_action = Reader_emit_and_continue | Reader_stop | Reader_retry | Reader_sleep_retry

(* Pipe reader: EOF or hard error stops; Interrupted
   retries immediately. PTY (portable) reader additionally
   sleeps 5ms on WouldBlock. Chunks are at most 8192 bytes
   and send failures are ignored (receiver gone). *)
let pipe_reader_action = function
  | Read_bytes _ -> Reader_emit_and_continue
  | Read_interrupted -> Reader_retry
  | Read_eof | Read_error | Read_would_block -> Reader_stop

let pty_reader_action = function
  | Read_bytes _ -> Reader_emit_and_continue
  | Read_interrupted -> Reader_retry
  | Read_would_block -> Reader_sleep_retry
  | Read_eof | Read_error -> Reader_stop

(* combine_output_receivers: stdout/stderr merge into one
   broadcast(256); each side closes independently; the
   combiner ends only when both are closed. Lagged
   broadcast receivers skip missed chunks (driver reader). *)
type stream_side = Side_open | Side_closed

let combiner_done stdout stderr = stdout = Side_closed && stderr = Side_closed

(* Driver stream reader: before exit is observed it races
   exit vs output; after exit it waits indefinitely for the
   driver to close the sender (no fixed grace, so tail
   bytes are never dropped by a timer). *)
type driver_reader_mode = Driver_racing_exit | Driver_draining_until_close

let driver_reader_mode ~exit_seen =
  if exit_seen then Driver_draining_until_close else Driver_racing_exit

(* ---- windows_input.rs ---- *)

(* ConPTY input normalizer, stateful across writes: BS ->
   DEL, LF -> CR unless previous byte was CR (CRLF collapses
   even split across writes), everything else verbatim.
   previous_was_cr tracks the raw input byte, so CR CR LF
   yields CR CR. *)
type windows_input_normalizer = { mutable previous_was_cr : bool }

let create_windows_input_normalizer () = { previous_was_cr = false }

let normalize_windows_input normalizer bytes =
  let out = Buffer.create (String.length bytes) in
  String.iter
    (fun byte ->
      (match byte with
       | '\x08' -> Buffer.add_char out '\x7f'
       | '\n' -> if not normalizer.previous_was_cr then Buffer.add_char out '\r'
       | _ -> Buffer.add_char out byte);
      normalizer.previous_was_cr <- byte = '\r')
    bytes;
  Buffer.contents out

(* ---- child_reaper.rs ---- *)

(* Shared reaper thread "codex-child-reaper" is reserved
   before launch so drop never creates a thread or waits.
   Polls only transferred pids: WNOHANG waitpid, retained
   while running or EINTR; bursts batch up to 64 per scan,
   10ms recv timeout while pending. *)
let reaper_thread_name = "codex-child-reaper"

type reap_poll = Reap_running | Reap_done | Reap_interrupted | Reap_error

let reap_retain = function
  | Reap_running | Reap_interrupted -> true
  | Reap_done | Reap_error -> false

let reap_batch_take available = min available (reap_batch_size - 1)

(* ---- unified_exec process edges ---- *)

(* Post-exit: output collection waits at most 50ms for pipe
   closure after exit (descendants may hold inherited
   pipes); late network denial gets a 100ms grace. *)
let post_exit_close_wait_cap_ms = 50
let late_network_denial_grace_ms = 100
let network_access_denied_message =
  "Network access was denied by the Codex sandbox network proxy."

let max_stdin_approval_bytes = 8_000
let interrupt_input = "\x03"

(* Process ids: random in production, deterministic only in
   tests / explicit test override. *)
type process_id_mode = Process_ids_random | Process_ids_deterministic

let process_id_mode ~in_test ~force_deterministic =
  if in_test || force_deterministic then Process_ids_deterministic
  else Process_ids_random

(* Prune: at 64 processes, exited LRU first, protecting the
   8 most recent; locked (interacting) entries are skipped
   at insert-time prune (state machine in codex_exec.ml). *)
let prune_protect_recent = 8

let prune_needed process_count = process_count >= max_unified_exec_processes
