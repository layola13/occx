(* Live-effect execution semantics (tools side, round 11): the
   running state machines beneath round 10's host-wiring plans
   (codex_process_socket_host_body.ml). Each section is the upstream effect
   loop transcribed 1:1 as a pure step function over injected
   effect results -- chunk sizes, channel capacities, select
   order, error classification and wording are the upstream
   ones; nothing is spawned, connected, queried, decoded or
   run here (hard rule to 2026-12-24 07:36 CST). The
   integrator drives these machines with real effects.

   Upstream, by section:
   1. process IO: utils/pty/src/{pipe,pty,unix_io,process}.rs
      (reader/writer pumps, ProcessHandle terminate/drop,
      combine_output_receivers, spawn_from_driver).
   2. sockets: exec-server/src/connection.rs (stdio reader/
      writer tasks, websocket task select loop, disconnect /
      malformed event emission). Corrects round 10: the 30s
      keepalive ping belongs to the axum server socket
      (from_axum_websocket), not client/direct sockets.
   3. HTTP execution: http-client/src/{transport,response,
      retry_after,route_aware_redirect}.rs (execute/stream,
      bounded body, redirect hop construction, Retry-After).
   4. SQLite execution: state/src/runtime/{logs_maintenance,
      reclamation}.rs + sqlx fetch/execute modes as used
      across state/src (statement lifecycle, checkpoint,
      incremental vacuum pass, log prune loop).
   5. image codec execution: utils/image/src/{lib,
      sanitizer}.rs (decode/encode stage execution, cache
      resolve, data-url caps). Decision math stays in
      Codex_image_decision, reused unchanged.
   6. V8 execution: code-mode-runtime/src/runtime/{mod,
      module_loader,timers}.rs (module evaluate, command
      loop, microtask checkpoint, timer schedule/fire,
      completion state).

   ococ reuse: real PTY execution already reuses the ococ
   forkpty engine unchanged in codex_exec.ml; ococ
   lib/{pty,sqlite_store,image_resize,ai_http_runtime,
   codemode_exec}.ml carry opencode shapes (Bun-shaped
   transport, sqlite3 CLI child, ffmpeg engine, JS host)
   and are not reused for codex effect semantics, per the
   reuse criterion. *)

module Wiring = Codex_process_socket_host_body
module Decision = Codex_image_decision

(* ============================================================ *)
(* 1. Process IO pumps (utils/pty)                              *)
(* ============================================================ *)

(* pipe.rs / pty.rs / unix_io.rs: every reader uses an 8192
   byte stack buffer; writer/stdout/stderr channels are
   mpsc(128); the PTY stderr receiver is a dummy mpsc(1)
   whose sender is dropped immediately (stderr is merged
   into the PTY master stream). *)
let io_chunk_bytes = 8192
let process_channel_capacity = 128
let pty_dummy_stderr_capacity = 1
let driver_channel_capacity = 256
let combine_broadcast_capacity = 256

type read_result =
  | Read_bytes of int (* > 0 *)
  | Read_eof (* Ok(0) *)
  | Read_interrupted (* ErrorKind::Interrupted *)
  | Read_would_block (* portable PTY reader only *)
  | Read_error of string (* incl. unix PTY EIO on slave close *)

type reader_action =
  | Reader_send_chunk of int (* buf[..n] copy, send result ignored *)
  | Reader_retry
  | Reader_sleep_retry of int (* ms *)
  | Reader_break

(* pipe read_output_stream + unix_io reader: identical
   classification; a failed channel send is ignored (output
   caps may close the receiver before the child exits) and
   the loop keeps reading until EOF/error. *)
let pipe_reader_step = function
  | Read_bytes n -> Reader_send_chunk n
  | Read_eof -> Reader_break
  | Read_interrupted -> Reader_retry
  | Read_would_block -> Reader_break
  | Read_error _ -> Reader_break

(* portable-pty blocking reader: WouldBlock sleeps 5ms and
   retries instead of breaking. *)
let portable_pty_reader_step = function
  | Read_would_block -> Reader_sleep_retry 5
  | other -> pipe_reader_step other

let reader_send_failure_ignored = true

(* Writer pumps. Pipe writer: write_all + flush per message,
   both errors ignored, loop until channel closes, then the
   stdin handle drops (EOF to child). Portable PTY writer:
   same under a Mutex, Windows input normalizer first.
   Unix PTY writer: readiness write_all loop; first error
   returns immediately (no flush concept on the master). *)
type writer_kind = Writer_pipe | Writer_portable_pty | Writer_unix_pty

type writer_event =
  | Writer_message of int (* byte length *)
  | Writer_channel_closed
  | Writer_write_failed
  | Writer_flush_failed

type writer_action =
  | Writer_write_all_flush_ignore_errors
  | Writer_write_all_or_return
  | Writer_continue
  | Writer_return
  | Writer_close_stdin_eof
  | Writer_send_eof_sequence
  | Writer_no_eof

let writer_step kind = function
  | Writer_message _ -> (
      match kind with
      | Writer_pipe | Writer_portable_pty ->
          Writer_write_all_flush_ignore_errors
      | Writer_unix_pty -> Writer_write_all_or_return)
  | Writer_write_failed -> (
      match kind with
      | Writer_unix_pty -> Writer_return
      | Writer_pipe | Writer_portable_pty -> Writer_continue)
  | Writer_flush_failed -> Writer_continue
  | Writer_channel_closed -> (
      match kind with
      | Writer_pipe -> Writer_close_stdin_eof
      | Writer_portable_pty -> Writer_no_eof
      | Writer_unix_pty -> Writer_send_eof_sequence)

(* unix_io write_all: partial writes advance the slice;
   Ok(0) is WriteZero; Interrupted retries; WouldBlock is
   handled by AsyncFd readiness (never surfaces). *)
type write_result =
  | Wrote of int
  | Wrote_zero
  | Write_interrupted
  | Write_error of string

type write_all_action =
  | Write_advance of int (* remaining bytes *)
  | Write_done
  | Write_retry
  | Write_fail of string (* ErrorKind name *)

let write_all_step ~remaining = function
  | Wrote n ->
      let remaining = remaining - n in
      if remaining <= 0 then Write_done else Write_advance remaining
  | Wrote_zero -> Write_fail "WriteZero"
  | Write_interrupted -> Write_retry
  | Write_error kind -> Write_fail kind

(* StdinCloseBehavior: SendEof (portable-status PTY: no
   inherited fds, or attached fds) writes '\n' + VEOF from
   tcgetattr c_cc[VEOF] when VEOF != 0, waiting for input
   queue room; NoEof (inherited-fd PTY) writes nothing.
   tcgetattr failure silently skips the sequence. *)
type stdin_close_behavior = Send_eof | No_eof

let stdin_close_behavior ~uses_portable_status =
  if uses_portable_status then Send_eof else No_eof

let eof_sequence ~tcgetattr_ok ~veof =
  if tcgetattr_ok && veof <> 0 then Some [ '\n'; Char.chr veof ]
  else None

(* PtyIo::new: dup master fd, F_GETFL/F_SETFL |= O_NONBLOCK
   (duplicates share the flag, so reads and writes both use
   readiness), AsyncFd::new under catch_unwind; no IO driver
   panics into this exact error. *)
let pty_io_no_driver_error =
  "PTY I/O requires a Tokio runtime with I/O enabled"

type pty_io_step =
  | Pty_dup_master
  | Pty_set_nonblock
  | Pty_async_fd_new

let pty_io_steps = [ Pty_dup_master; Pty_set_nonblock; Pty_async_fd_new ]

(* pipe spawn execution order (spawn_process_with_stdin_mode):
   empty program bail; Command build (unix: arg0, NewSession,
   Explicit descriptors, inherit_fds; linux terminate_on_
   parent_death; cwd/envs/args; ReapOnly; stdin mode);
   linux spawn_helper Setup::Pipe first, fallback direct;
   windows job assign after spawn (race accepted, warn +
   Process terminator on failure); take stdin/stdout/stderr;
   channels 128; writer task (or dropped receiver + empty
   task when no stdin); stdout/stderr reader tasks over
   BufReader; wait task sets OnceLock then oneshot. *)
let pipe_missing_program_error = "missing program for pipe spawn"
let pty_missing_program_error = "missing program for PTY spawn"
let missing_child_pid_error = "missing child pid"
let missing_child_handle_error = "missing child process handle"

type pipe_spawn_step =
  | Pipe_check_program
  | Pipe_build_command
  | Pipe_spawn_helper_or_direct
  | Pipe_windows_job_assign
  | Pipe_take_stdio
  | Pipe_make_channels
  | Pipe_spawn_writer
  | Pipe_spawn_readers
  | Pipe_spawn_wait
  | Pipe_build_handle

let pipe_spawn_steps =
  [ Pipe_check_program; Pipe_build_command;
    Pipe_spawn_helper_or_direct; Pipe_windows_job_assign;
    Pipe_take_stdio; Pipe_make_channels; Pipe_spawn_writer;
    Pipe_spawn_readers; Pipe_spawn_wait; Pipe_build_handle ]

let windows_job_warn pid err =
  Printf.sprintf
    "Windows pipe process tree containment unavailable for pid %d: %s"
    pid err

let windows_preserve_descendants_warn err =
  "Windows pipe failed to preserve descendants after root exit: " ^ err

(* Wait task: exit_code_from_status (code, else 128+signal
   unix, else -1); wait error -> -1; OnceLock set before
   oneshot send, both results ignored. Portable PTY status
   goes through portable_pty::ExitStatus::exit_code. *)
let exit_code_from_status ~code ~signal =
  match code with
  | Some c -> c
  | None -> ( match signal with Some s -> 128 + s | None -> -1)

let wait_error_exit_code = -1

type exit_publication = Exit_set_oncelock_then_oneshot

let exit_publication = Exit_set_oncelock_then_oneshot

(* ProcessHandle execution semantics (process.rs). *)
type terminal_size = { rows : int; cols : int }

let default_terminal_size = { rows = 24; cols = 80 }

(* writer_sender after close_stdin / poisoned lock: a fresh
   mpsc(1) with the receiver already dropped, so sends fail
   immediately instead of panicking. *)
let dead_writer_channel_capacity = 1

type resize_outcome =
  | Resize_ioctl_tiocswinsz (* unix master fd, x/y pixel 0 *)
  | Resize_portable_master
  | Resize_driver_callback
  | Resize_not_a_pty
  | Resize_lock_failed of string

let resize_outcome ~handles_present ~unix ~resizer_present
    ~lock_failed =
  match lock_failed with
  | Some which -> Resize_lock_failed which
  | None ->
      if handles_present then
        if unix then Resize_ioctl_tiocswinsz
        else Resize_portable_master
      else if resizer_present then Resize_driver_callback
      else Resize_not_a_pty

let resize_lock_handles_error = "failed to lock PTY handles"
let resize_lock_resizer_error = "failed to lock PTY resizer"
let resize_not_pty_error = "process is not attached to a PTY"

(* request_terminate: take killer (once), kill, ignore
   result; reader/writer tasks stay alive for draining.
   signal: poisoned lock or taken killer -> Ok(()); windows
   takes the killer after a successful signal. *)
type signal_outcome =
  | Signal_ok_no_killer
  | Signal_delivered_keep_killer
  | Signal_delivered_take_killer
  | Signal_error of string

let signal_outcome ~lock_ok ~killer_present ~windows ~result =
  if not lock_ok then Signal_ok_no_killer
  else if not killer_present then Signal_ok_no_killer
  else
    match result with
    | Error e -> Signal_error e
    | Ok () ->
        if windows then Signal_delivered_take_killer
        else Signal_delivered_keep_killer

let unsupported_interrupt_error =
  "process interrupt is not supported by this process backend"

(* terminate_gracefully: single semaphore permit; first
   caller wins, later callers wait then return on the
   closed semaphore. request_exit only when not exited and
   killer present; sleep the 50ms cancellation grace only
   when the request was actually sent; then terminate();
   then close the semaphore. wait_for_graceful_termination
   just acquires (and drops) -- it returns after the final
   group signal, even if the leader exited on TERM. *)
let graceful_grace_ms = 50

type graceful_step =
  | Graceful_acquire_permit
  | Graceful_request_exit
  | Graceful_sleep_ms of int
  | Graceful_terminate
  | Graceful_close_semaphore

let graceful_steps ~exited ~killer_present ~request_exit_sent =
  [ Graceful_acquire_permit ]
  @ (if (not exited) && killer_present then [ Graceful_request_exit ]
     else [])
  @ (if request_exit_sent then [ Graceful_sleep_ms graceful_grace_ms ]
     else [])
  @ [ Graceful_terminate; Graceful_close_semaphore ]

(* terminate(): request_terminate, abort stdout/stderr
   readers, abort writer, drop (not abort) the wait handle
   so a queued waiter still reaps. Drop = terminate(). *)
type terminate_step =
  | Terminate_request_kill
  | Terminate_abort_readers
  | Terminate_abort_writer
  | Terminate_drop_wait_handle

let terminate_steps =
  [ Terminate_request_kill; Terminate_abort_readers;
    Terminate_abort_writer; Terminate_drop_wait_handle ]

let drop_is_terminate = true

(* combine_output_receivers: broadcast(256); select over
   stdout/stderr with per-stream open flags; send errors
   ignored (lagging receivers drop chunks); both closed ->
   task ends, broadcast sender drops. *)
type combine_state = { stdout_open : bool; stderr_open : bool }

type combine_event =
  | Combine_stdout_chunk
  | Combine_stderr_chunk
  | Combine_stdout_closed
  | Combine_stderr_closed

let combine_step state = function
  | Combine_stdout_chunk | Combine_stderr_chunk -> (state, `Forward)
  | Combine_stdout_closed ->
      let state = { state with stdout_open = false } in
      (state, if state.stderr_open then `Continue else `Break)
  | Combine_stderr_closed ->
      let state = { state with stderr_open = false } in
      (state, if state.stdout_open then `Continue else `Break)

(* spawn_from_driver: broadcast -> mpsc(256) forwarders.
   Before exit is seen, select exit-watch vs recv; after
   exit, no timer -- keep forwarding until the driver
   closes its broadcast sender (explicit shutdown contract,
   tail bytes are never dropped by a grace period).
   Lagged -> continue; Closed -> break; downstream send
   error -> break. Wait task: exit_rx error -> -1, set
   OnceLock, watch true, oneshot. *)
type driver_forward_state = Driver_before_exit | Driver_after_exit

type driver_recv =
  | Driver_chunk
  | Driver_lagged of int
  | Driver_closed
  | Driver_exit_seen

type driver_action =
  | Driver_forward
  | Driver_continue
  | Driver_break
  | Driver_switch_after_exit

let driver_step state event =
  match (state, event) with
  | Driver_before_exit, Driver_exit_seen ->
      (Driver_after_exit, Driver_switch_after_exit)
  | _, Driver_chunk -> (state, Driver_forward)
  | _, Driver_lagged _ -> (state, Driver_continue)
  | _, Driver_closed -> (state, Driver_break)
  | Driver_after_exit, Driver_exit_seen -> (state, Driver_continue)

let driver_downstream_send_error_breaks = true
let driver_exit_error_code = -1

(* Unix PTY spawn execution: resolve program on child PATH
   only when no descriptors (arg0 preserved); openpty;
   PtyIo::new before spawn; SHELL default from portable-pty
   builder when portable-status and env lacks SHELL; slave
   cloned to stdin/stdout/stderr files; linux spawn_helper
   Setup::Pty else pre_exec configure_child_terminal;
   drop slave in parent; channels 128/128/1; io.spawn;
   wait task (linux async, else spawn_blocking). *)
type pty_spawn_step =
  | Pty_resolve_program
  | Pty_openpty
  | Pty_io_new
  | Pty_default_shell
  | Pty_clone_slave_stdio
  | Pty_spawn_helper_or_preexec
  | Pty_drop_slave
  | Pty_make_channels
  | Pty_spawn_io
  | Pty_spawn_wait
  | Pty_build_handle

let pty_spawn_steps =
  [ Pty_resolve_program; Pty_openpty; Pty_io_new;
    Pty_default_shell; Pty_clone_slave_stdio;
    Pty_spawn_helper_or_preexec; Pty_drop_slave;
    Pty_make_channels; Pty_spawn_io; Pty_spawn_wait;
    Pty_build_handle ]

let pty_resolve_program ~descriptors_empty = descriptors_empty

let pty_default_shell ~uses_portable_status ~env_has_shell =
  uses_portable_status && not env_has_shell

(* ============================================================ *)
(* 2. Socket task execution (exec-server connection.rs)         *)
(* ============================================================ *)

(* CHANNEL_CAPACITY 128 both directions; disconnected is a
   watch<bool> starting false. send_disconnected sets the
   watch first, then enqueues Disconnected (awaiting room
   on a full incoming queue); send_malformed_message only
   enqueues, default reason when none is supplied. *)
let jsonrpc_channel_capacity = Wiring.jsonrpc_channel_capacity

type connection_event =
  | Event_message
  | Event_queued_request (* span + queued_at stamped at receipt *)
  | Event_malformed of string
  | Event_disconnected of string option

let malformed_default_reason = "malformed JSON-RPC message"

type disconnect_emission = Disconnect_watch_then_enqueue

let disconnect_emission = Disconnect_watch_then_enqueue

(* Stdio reader task loop, per line:
   take(read_limit = max+1).read_line; Ok(0) -> disconnected
   (no reason), break. Strip trailing \n then \r. A line
   still over max ending in \r gets one extra byte of
   lookahead: \n pops the \r (valid CRLF at the boundary),
   any other byte / UnexpectedEof leaves it, other read
   errors disconnect with the read-failure wording.
   len > max -> disconnected exceeds-maximum, break.
   Blank (trim empty) -> continue. Parse; client inbound
   request cap checked on the raw line length before the
   parse result is used; over -> disconnected, break.
   Ok -> enqueue Message, enqueue failure breaks.
   Parse error -> MalformedMessage, loop continues.
   Read error -> disconnected read-failure, break. *)
type stdio_read_event =
  | Stdio_eof
  | Stdio_line of {
      len : int; (* after terminator strip *)
      blank : bool;
      parse_ok : bool;
      inbound_request_over : int option; (* Some max_len *)
      enqueue_ok : bool;
    }
  | Stdio_oversized of int (* len *)
  | Stdio_read_error of string

type stdio_reader_action =
  | Stdio_disconnect of string option
  | Stdio_continue
  | Stdio_enqueue_message
  | Stdio_enqueue_malformed of string
  | Stdio_break_silent

let stdio_exceeds_message label max_len =
  Printf.sprintf
    "JSON-RPC message from %s exceeds maximum length of %d bytes"
    label max_len

let stdio_read_failed_message label err =
  Printf.sprintf "failed to read JSON-RPC message from %s: %s" label
    err

let stdio_parse_failed_message label err =
  Printf.sprintf "failed to parse JSON-RPC message from %s: %s" label
    err

let stdio_write_failed_message label err =
  Printf.sprintf "failed to write JSON-RPC message to %s: %s" label
    err

let stdio_reader_step ~label ~max_len = function
  | Stdio_eof -> Stdio_disconnect None
  | Stdio_read_error err ->
      Stdio_disconnect (Some (stdio_read_failed_message label err))
  | Stdio_oversized _ ->
      Stdio_disconnect (Some (stdio_exceeds_message label max_len))
  | Stdio_line line ->
      if line.blank then Stdio_continue
      else
        match line.inbound_request_over with
        | Some cap ->
            Stdio_disconnect (Some (stdio_exceeds_message label cap))
        | None ->
            if line.parse_ok then
              if line.enqueue_ok then Stdio_enqueue_message
              else Stdio_break_silent
            else
              Stdio_enqueue_malformed
                (stdio_parse_failed_message label "serde error")

(* CRLF boundary lookahead classification. *)
type crlf_lookahead =
  | Lookahead_newline (* pop the \r *)
  | Lookahead_other_byte (* keep line as-is, byte consumed *)
  | Lookahead_unexpected_eof (* keep line as-is *)
  | Lookahead_read_error of string (* disconnect *)

let crlf_lookahead_action = function
  | Lookahead_newline -> `Pop_cr
  | Lookahead_other_byte | Lookahead_unexpected_eof -> `Keep
  | Lookahead_read_error _ -> `Disconnect

(* Stdio writer task: BufWriter; per message serialize
   (error -> io::Error::other of its Display), write bytes,
   write "\n", flush. On write failure: close outgoing_rx
   FIRST (unblock response senders) before enqueueing the
   disconnect on a possibly-full incoming queue, then
   break. Channel close ends the task silently. *)
type stdio_writer_event =
  | Stdio_outgoing_message
  | Stdio_outgoing_closed
  | Stdio_write_failed of string

type stdio_writer_action =
  | Stdio_write_line_flush
  | Stdio_writer_end
  | Stdio_close_outgoing_then_disconnect of string

let stdio_writer_step ~label = function
  | Stdio_outgoing_message -> Stdio_write_line_flush
  | Stdio_outgoing_closed -> Stdio_writer_end
  | Stdio_write_failed err ->
      Stdio_close_outgoing_then_disconnect
        (stdio_write_failed_message label err)

(* Websocket task: one task, tokio::select! over three
   arms (not biased; readiness order is runtime-chosen):
   outgoing recv, ping tick, incoming next. Outgoing
   channel close breaks the loop with no disconnect event.
   Send failure -> disconnected with reason, break.
   Ping: interval_at(now + period, period), missed ticks
   Skip; empty payload; failure -> disconnected
   ping wording, break. Incoming: Message enqueues
   (failure breaks silently), Close / stream end ->
   disconnected no reason, Overlong -> disconnected
   exceeds-maximum, Ignore (Ping/Pong/Frame) continues,
   parse error -> MalformedMessage continues, transport
   error -> disconnected read wording. *)
type ws_task_arm = Ws_arm_outgoing | Ws_arm_ping | Ws_arm_incoming

let ws_task_arms = [ Ws_arm_outgoing; Ws_arm_ping; Ws_arm_incoming ]
let ws_select_biased = false
let ws_ping_missed_tick_behavior = "Skip"
let ws_ping_first_tick_after_period = true

(* Keepalive ownership (corrects round 10): only the axum
   server socket gets Some(30s); client from_websocket and
   direct websocket get None. Test builds use 25ms. *)
let ws_keepalive_secs = 30
let ws_keepalive_test_ms = 25

type ws_socket_kind = Ws_client | Ws_direct | Ws_axum_server

let ws_keepalive = function
  | Ws_axum_server -> Some ws_keepalive_secs
  | Ws_client | Ws_direct -> None

(* Inbound request cap ownership: client socket Some(8KiB);
   direct and axum sockets None (transport caps still
   apply). *)
let ws_inbound_request_cap = function
  | Ws_client -> Some Wiring.max_client_inbound_request_len
  | Ws_direct | Ws_axum_server -> None

type ws_incoming_event =
  | Ws_in_message of bool (* enqueue ok *)
  | Ws_in_close
  | Ws_in_stream_end
  | Ws_in_overlong of int
  | Ws_in_ignore
  | Ws_in_parse_error of string
  | Ws_in_transport_error of string

type ws_task_action =
  | Ws_enqueue_message
  | Ws_break_silent
  | Ws_disconnect of string option
  | Ws_enqueue_malformed of string
  | Ws_continue

let ws_ping_failed_message label err =
  Printf.sprintf "failed to write websocket ping to %s: %s" label err

let ws_read_failed_message label err =
  Printf.sprintf "failed to read websocket JSON-RPC message from %s: %s"
    label err

let ws_parse_failed_message label err =
  Printf.sprintf "failed to parse websocket JSON-RPC message from %s: %s"
    label err

let ws_incoming_step ~label = function
  | Ws_in_message enqueue_ok ->
      if enqueue_ok then Ws_enqueue_message else Ws_break_silent
  | Ws_in_close | Ws_in_stream_end -> Ws_disconnect None
  | Ws_in_overlong cap ->
      Ws_disconnect (Some (stdio_exceeds_message label cap))
  | Ws_in_ignore -> Ws_continue
  | Ws_in_parse_error err ->
      Ws_enqueue_malformed (ws_parse_failed_message label err)
  | Ws_in_transport_error err ->
      Ws_disconnect (Some (ws_read_failed_message label err))

(* Frame parse: Text parses from str, Binary from slice;
   the inbound cap is checked against encoded length and
   the parsed message kind before the parse result is
   surfaced (an overlong request wins over a parse error
   only when the message parsed as a request). *)
type ws_frame_parse =
  | Frame_parsed_message
  | Frame_parsed_close
  | Frame_parsed_overlong of int
  | Frame_parsed_ignore
  | Frame_parse_error

let ws_frame_parse ~kind ~parse_ok ~overlong_cap =
  match kind with
  | Wiring.Frame_close -> Frame_parsed_close
  | Wiring.Frame_ping | Wiring.Frame_pong | Wiring.Frame_raw ->
      Frame_parsed_ignore
  | Wiring.Frame_text | Wiring.Frame_binary -> (
      match overlong_cap with
      | Some cap -> Frame_parsed_overlong cap
      | None ->
          if parse_ok then Frame_parsed_message else Frame_parse_error)

(* ============================================================ *)
(* 3. HTTP execution (http-client)                              *)
(* ============================================================ *)

(* Retry-After capture: wall clock sampled before the
   monotonic receipt instant so a scheduling pause cannot
   shorten the deadline. All-digit (after trim) = delay
   seconds; otherwise HTTP-date minus now, saturating at
   zero for past dates; unparseable / overflow -> None.
   remaining_delay saturates at zero after the deadline. *)
type retry_after_parse =
  | Retry_after_delay_secs of int
  | Retry_after_http_date of int (* delay secs, >= 0 *)
  | Retry_after_absent

let retry_after_parse ~value ~http_date_delay =
  let value = String.trim value in
  if value = "" then Retry_after_absent
  else if
    String.for_all (fun c -> c >= '0' && c <= '9') value
  then
    match int_of_string_opt value with
    | Some secs -> Retry_after_delay_secs secs
    | None -> Retry_after_absent
  else
    match http_date_delay with
    | Some delay -> Retry_after_http_date (max 0 delay)
    | None -> Retry_after_absent

let retry_after_remaining ~deadline_ms ~now_ms =
  max 0 (deadline_ms - now_ms)

let retry_after_sample_order = [ "wall_clock"; "monotonic_receipt" ]

(* Route-aware redirect hops: reqwest redirects disabled
   when the pool must re-resolve each hop; MAX_REDIRECTS
   10; statuses 301/302/303/307/308 only; Location joined
   against the response URL (relative allowed); missing /
   non-UTF8 / unjoinable Location stops following and the
   redirect response itself is returned. *)
let http_max_redirects = 10

let http_is_redirect status =
  List.mem status [ 301; 302; 303; 307; 308 ]

type redirect_body =
  | Redirect_drop_body (* fresh request, content headers removed *)
  | Redirect_replay_body (* cloned request, URL swapped *)
  | Redirect_not_redirect

(* Method rewriting: 301/302 POST -> GET + drop; 303 any
   non-HEAD -> GET + drop (HEAD stays HEAD, body still
   dropped); 307/308 and non-POST 301/302 replay as-is.
   Replay requires a cloneable body; without one the hop
   is not constructed. Version and timeout carry over on
   the drop-body path. *)
let redirect_plan ~status ~meth ~replay_available =
  match status with
  | 301 | 302 ->
      if meth = "POST" then ("GET", Redirect_drop_body)
      else if replay_available then (meth, Redirect_replay_body)
      else (meth, Redirect_not_redirect)
  | 303 ->
      let meth = if meth = "HEAD" then "HEAD" else "GET" in
      (meth, Redirect_drop_body)
  | 307 | 308 ->
      if replay_available then (meth, Redirect_replay_body)
      else (meth, Redirect_not_redirect)
  | _ -> (meth, Redirect_not_redirect)

let redirect_drop_headers =
  [ "content-type"; "content-length"; "content-encoding";
    "transfer-encoding" ]

(* Cross-origin hop: Authorization, Cookie,
   Proxy-Authorization, WWW-Authenticate and cookie2 are
   removed; with sensitive-header protection, every header
   carrying a sensitive value goes too. Same-origin keeps
   everything. Origin = scheme + host + port-or-default. *)
let redirect_sensitive_headers =
  [ "authorization"; "cookie"; "proxy-authorization";
    "www-authenticate"; "cookie2" ]

let redirect_strip_headers ~same_origin ~protect_sensitive
    ~sensitive_names =
  if same_origin then []
  else
    redirect_sensitive_headers
    @ if protect_sensitive then sensitive_names else []

(* Referer: always removed first; https -> http downgrade
   inserts nothing; otherwise previous URL with username/
   password/fragment cleared, and cross-origin additionally
   path "/" + query cleared; unparseable value inserts
   nothing. *)
type referer_plan =
  | Referer_none
  | Referer_full_sanitized
  | Referer_origin_root

let referer_plan ~prev_scheme ~next_scheme ~same_origin =
  if next_scheme = "http" && prev_scheme = "https" then Referer_none
  else if same_origin then Referer_full_sanitized
  else Referer_origin_root

let too_many_redirects_error = "too many redirects"

let unsupported_redirect_scheme_error scheme =
  "redirect target uses unsupported URL scheme: " ^ scheme

(* Transport execute: trace first; send; status/headers/
   Retry-After captured before body read; body bounded or
   plain. Non-success: body decoded as UTF-8 text when
   possible; ResponseTooLarge and Policy errors propagate
   as themselves even on error status; other bounded-body
   failures become body=None so auth/retry status is not
   hidden; unbounded body failures propagate. Success:
   body error propagates. *)
type transport_error_kind =
  | Transport_policy
  | Transport_connection
  | Transport_timeout
  | Transport_network
  | Transport_build
  | Transport_response_too_large of int
  | Transport_http of int (* status *)

type execute_outcome =
  | Execute_ok
  | Execute_http_error of bool (* body present *)
  | Execute_propagate of transport_error_kind

let execute_outcome ~status_success ~bounded ~body_result =
  match body_result with
  | Ok body_present ->
      if status_success then Execute_ok
      else Execute_http_error body_present
  | Error kind -> (
      match kind with
      | Transport_response_too_large _ | Transport_policy ->
          Execute_propagate kind
      | _ ->
          if status_success then Execute_propagate kind
          else if bounded then Execute_http_error false
          else Execute_propagate kind)

(* Error mapping: URL stripped first; Policy stays Policy;
   connect -> Connection; timeout -> Timeout; else
   Network(Display). Route errors -> Build; unsupported
   scheme / too many redirects -> Network. *)
type http_error_class =
  | Http_err_policy
  | Http_err_connect
  | Http_err_timeout
  | Http_err_other
  | Http_err_route
  | Http_err_unsupported_scheme
  | Http_err_too_many_redirects

let map_http_error = function
  | Http_err_policy -> Transport_policy
  | Http_err_connect -> Transport_connection
  | Http_err_timeout -> Transport_timeout
  | Http_err_other -> Transport_network
  | Http_err_route -> Transport_build
  | Http_err_unsupported_scheme | Http_err_too_many_redirects ->
      Transport_network

(* Bounded body stream: declared content_length over the
   cap fails before any chunk is read; each chunk must fit
   the remaining budget whole (a chunk straddling the cap
   is ResponseTooLarge, never truncated); remaining
   decrements per chunk; EOF ends. bounded_response_bytes
   concatenates the same stream. *)
type bounded_state = { max_bytes : int; remaining : int }

type bounded_event =
  | Bounded_declared_length of int option
  | Bounded_chunk of int
  | Bounded_eof

type bounded_action =
  | Bounded_accept of int (* new remaining *)
  | Bounded_too_large
  | Bounded_end

let bounded_step state = function
  | Bounded_declared_length (Some len) when len > state.max_bytes ->
      Bounded_too_large
  | Bounded_declared_length _ -> Bounded_accept state.remaining
  | Bounded_chunk len ->
      if len <= state.remaining then
        Bounded_accept (state.remaining - len)
      else Bounded_too_large
  | Bounded_eof -> Bounded_end

(* Stream setup deadline bounds send + error-body read,
   never the successful body lifetime. Error-status body
   in stream mode: bounded path re-decodes via a buffered
   response for charset/BOM/replacement parity; failures
   become body=None except TooLarge/Policy; unbounded
   text failure becomes None except Policy. *)
type stream_error_body =
  | Stream_body_text
  | Stream_body_none
  | Stream_body_propagate of transport_error_kind

let stream_error_body ~bounded ~body_result =
  match body_result with
  | Ok true -> Stream_body_text
  | Ok false -> Stream_body_none
  | Error kind -> (
      match kind with
      | Transport_policy -> Stream_body_propagate kind
      | Transport_response_too_large _ when bounded ->
          Stream_body_propagate kind
      | _ -> Stream_body_none)

(* Send path: private-body flag captured before prepare;
   prepare_wire_body failure is Build; invalid method
   bytes fall back to GET; prepared headers extend the
   draft; timeout and body installed; private bodies get
   prevent_body_redirects on the direct backend. *)
let invalid_method_fallback = "GET"

type send_backend = Send_fixed_routed | Send_fixed_direct | Send_route_aware

let send_steps backend ~private_body =
  [ "capture_private"; "prepare_wire_body"; "draft_new";
    "extend_headers"; "set_timeout"; "set_body" ]
  @ (match backend with
     | Send_fixed_direct when private_body ->
         [ "prevent_body_redirects"; "execute" ]
     | Send_fixed_direct -> [ "execute" ]
     | Send_fixed_routed | Send_route_aware -> [ "pool_send" ])

(* Response permit execution: bytes/text/json/chunk run
   under permit.run (revocation races the read);
   error_for_status checks the permit before the status;
   bytes_stream unfolds permit-checked chunks, first error
   ends the stream. PolicyBody poll: permit check or
   revoked-ready drops the inner body and yields one
   Revoked error frame; afterwards Ready(None);
   is_end_stream / size_hint delegate or default. *)
type policy_body_state = Policy_body_open | Policy_body_dropped

type policy_poll =
  | Policy_poll_revoked_error
  | Policy_poll_frame
  | Policy_poll_end

let policy_body_poll state ~permit_ok ~revoked_ready =
  match state with
  | Policy_body_dropped -> (state, Policy_poll_end)
  | Policy_body_open ->
      if (not permit_ok) || revoked_ready then
        (Policy_body_dropped, Policy_poll_revoked_error)
      else (state, Policy_poll_frame)

(* ============================================================ *)
(* 4. SQLite statement execution (state runtime)                *)
(* ============================================================ *)

(* sqlx fetch modes as used across state/src: execute
   returns rows_affected; fetch_one errors RowNotFound on
   zero rows and ignores extras; fetch_optional is None on
   zero; fetch_all collects; query_scalar decodes column 0
   of the first row; query_as decodes the tuple in column
   order. Bind parameters are positional ?. *)
type fetch_mode =
  | Fetch_execute
  | Fetch_one
  | Fetch_optional
  | Fetch_all
  | Fetch_scalar
  | Fetch_as

type fetch_outcome =
  | Fetch_rows_affected of int
  | Fetch_row
  | Fetch_no_row
  | Fetch_row_not_found
  | Fetch_rows of int

let fetch_outcome mode ~rows ~rows_affected =
  match mode with
  | Fetch_execute -> Fetch_rows_affected rows_affected
  | Fetch_one | Fetch_scalar | Fetch_as ->
      if rows = 0 then Fetch_row_not_found else Fetch_row
  | Fetch_optional -> if rows = 0 then Fetch_no_row else Fetch_row
  | Fetch_all -> Fetch_rows rows

(* Transaction execution: begin_with("BEGIN IMMEDIATE")
   takes the write lock up front (busy-retry wrapper in
   round 10); statements run on &mut *tx; commit/rollback
   consume it; dropping without commit rolls back. A
   dedicated connection closed by the caller means an
   interrupted transaction cannot leak into foreground
   work (reclamation). *)
type tx_state = Tx_open | Tx_committed | Tx_rolled_back

type tx_event = Tx_commit | Tx_rollback | Tx_drop | Tx_statement

let tx_step state event =
  match (state, event) with
  | Tx_open, Tx_commit -> (Tx_committed, `Ok)
  | Tx_open, Tx_rollback -> (Tx_rolled_back, `Ok)
  | Tx_open, Tx_drop -> (Tx_rolled_back, `Ok)
  | Tx_open, Tx_statement -> (Tx_open, `Ok)
  | _, _ -> (state, `Already_finished)

(* Logs maintenance execution (logs_maintenance.rs):
   interval_at(now, period), missed ticks Skip, weak
   runtime ref (no strong ref held while waiting); closed
   pool ends the task; legacy pool opened per sweep
   (missing legacy DB not created, open failure warns and
   continues); prune current then legacy; first sweep only
   also runs wal_checkpoint(PASSIVE) per pool; legacy pool
   closed after each sweep. *)
let log_retention_seconds = 10 * 24 * 60 * 60
let log_database_budget_bytes = 64 * 1024 * 1024

type logs_sweep_step =
  | Logs_tick
  | Logs_upgrade_runtime
  | Logs_check_closed
  | Logs_open_legacy
  | Logs_prune_current
  | Logs_prune_legacy
  | Logs_checkpoint_first_sweep
  | Logs_close_legacy

let logs_sweep_steps ~first_sweep ~has_legacy =
  [ Logs_tick; Logs_upgrade_runtime; Logs_check_closed;
    Logs_open_legacy; Logs_prune_current ]
  @ (if has_legacy then [ Logs_prune_legacy ] else [])
  @ (if first_sweep then [ Logs_checkpoint_first_sweep ] else [])
  @ if has_legacy then [ Logs_close_legacy ] else []

let logs_open_legacy_warn err =
  "failed to open legacy diagnostic logs for cleanup: " ^ err

let logs_prune_warn err = "failed to prune diagnostic logs: " ^ err

let logs_checkpoint_warn err =
  "failed to checkpoint diagnostic logs: " ^ err

(* prune_by_age_and_size loop: DELETE ts < now - retention
   (saturating sub); occupied = (page_count -
   freelist_count) * page_size (free pages excluded, file
   does not shrink); stop when occupied <= budget or
   retention already 1 (newest second always kept);
   otherwise retention = max(retention/2, 1) and repeat. *)
type prune_action = Prune_done | Prune_halve_retention of int

let prune_step ~occupied_bytes ~budget_bytes ~retention_seconds =
  if occupied_bytes <= budget_bytes || retention_seconds = 1 then
    Prune_done
  else Prune_halve_retention (max (retention_seconds / 2) 1)

let prune_delete_sql = "DELETE FROM logs WHERE ts < ?"

let prune_occupied_sql =
  "SELECT (page_count - freelist_count) * page_size FROM \
   pragma_page_count(), pragma_freelist_count(), pragma_page_size()"

(* Reclamation pass execution (reclamation.rs): progress
   handler every 1 VM op aborts when shutdown changed or
   deadline passed (SQLITE_INTERRUPT); admission reads
   journal/auto_vacuum/page_size/page_count/freelist in
   one query; only WAL + incremental (mode 2) + >= 64MiB
   free + >= 25% free proceeds, else Idle; checkpoint must
   complete (busy=0, frames=done, frames>=0) else
   Contended; reserve = max(RESERVE/page_size, pages/10);
   data_version snapshot; per batch: BEGIN IMMEDIATE,
   re-read freelist inside the tx, free <= reserve ->
   rollback + Idle; batch = min(batch_pages, budget left,
   free - reserve); incremental_vacuum(batch); commit;
   checkpoint again (incomplete -> Contended); sleep 5ms;
   data_version changed -> Contended. *)
let reclamation_min_free_bytes = 64 * 1024 * 1024
let reclamation_batch_sleep_ms = 5
let reclamation_progress_ops = 1

type reclamation_outcome =
  | Reclaim_idle
  | Reclaim_active
  | Reclaim_contended
  | Reclaim_interrupted
  | Reclaim_shutdown

let reclamation_admitted ~journal ~auto_vacuum ~page_size ~pages
    ~free =
  journal = "wal" && auto_vacuum = 2
  && free * page_size >= reclamation_min_free_bytes
  && free >= pages / 4

let checkpoint_complete ~busy ~frames ~done_frames =
  busy = 0 && frames >= 0 && frames = done_frames

let reclamation_reserve ~reserve_bytes ~page_size ~pages =
  max (reserve_bytes / page_size) (pages / 10)

let reclamation_batch ~batch_pages ~budget_left ~free ~reserve =
  min (min batch_pages budget_left) (free - reserve)

(* Error classification: extended code masked & 0xff;
   BUSY/LOCKED -> Contended, INTERRUPT -> Interrupted,
   anything else propagates. Shutdown overrides the
   outcome; Active past deadline (no interrupt raised)
   becomes Interrupted. *)
let sqlite_busy = 5
let sqlite_locked = 6
let sqlite_interrupt = 9

let reclamation_outcome_after_error code =
  match code land 0xff with
  | 5 | 6 -> Some Reclaim_contended
  | 9 -> Some Reclaim_interrupted
  | _ -> None

let reclamation_final_outcome ~outcome ~shutdown_changed
    ~deadline_passed =
  if shutdown_changed then Reclaim_shutdown
  else if outcome = Reclaim_active && deadline_passed then
    Reclaim_interrupted
  else outcome

(* ============================================================ *)
(* 5. Image codec execution (utils/image)                       *)
(* ============================================================ *)

(* Legacy prepare execution order: guess format from bytes
   (not extension); into_decoder; capture ICC (kept only
   when bytes 16..20 = "RGB ") and EXIF before pixel
   decode; DynamicImage::from_decoder; resize_for_prompt;
   no resize + preservable format -> source bytes verbatim
   (cache entry records encoded_len, resolve re-reads the
   caller's buffer); otherwise encode_image with metadata
   applied to the encoder before write_image. *)
type legacy_step =
  | Legacy_guess_format
  | Legacy_into_decoder
  | Legacy_capture_metadata
  | Legacy_decode_pixels
  | Legacy_resize
  | Legacy_preserve_source
  | Legacy_encode

let legacy_steps ~resized ~preservable =
  [ Legacy_guess_format; Legacy_into_decoder;
    Legacy_capture_metadata; Legacy_decode_pixels; Legacy_resize ]
  @
  if (not resized) && preservable then [ Legacy_preserve_source ]
  else [ Legacy_encode ]

let icc_rgb_signature = "RGB "
let icc_signature_range = (16, 20)

(* Resize execution: ResizeToFit only when a side exceeds
   2048, image.resize (aspect-preserving) Triangle;
   ResizeWithLimits resize_exact to the patch-budget
   target (Decision math), equal target = no resize;
   Original never resizes. *)
let image_max_dimension = 2048
let image_resize_filter = "Triangle"

type resize_mode = Resize_to_fit | Resize_with_limits | Resize_original

let resize_executes mode ~width ~height ~target =
  match mode with
  | Resize_to_fit ->
      width > image_max_dimension || height > image_max_dimension
  | Resize_with_limits -> target <> (width, height)
  | Resize_original -> false

(* Encode execution per target format: Jpeg stays Jpeg
   (quality 85, encode_image on the DynamicImage), WebP
   stays WebP (lossless, RGBA8 raw), everything else Png
   (default PngEncoder, RGBA8 raw). ICC then EXIF are set
   on the encoder first; a set failure is Encode with an
   Unsupported source. *)
type encode_plan = {
  target : string;
  quality : int option;
  lossless : bool;
  raw_rgba8 : bool;
}

let encode_plan preferred =
  match preferred with
  | "jpeg" ->
      { target = "jpeg"; quality = Some 85; lossless = false;
        raw_rgba8 = false }
  | "webp" ->
      { target = "webp"; quality = None; lossless = true;
        raw_rgba8 = true }
  | _ ->
      { target = "png"; quality = None; lossless = false;
        raw_rgba8 = true }

let encode_metadata_order = [ "icc_profile"; "exif" ]

(* Sanitizer execution: input cap 79MiB before guess;
   format gate Png/Gif -> Png out, Jpeg/WebP -> Jpeg out,
   else UnsupportedImageFormat with mime or "unknown";
   catch_unwind around decoder construction + pixel cap
   (10,240,000, checked from header dimensions before
   decode) + ICC capture + JPEG-only orientation + pixel
   decode -- a panic becomes Decoding "image decoder
   rejected malformed data"; apply orientation; source
   dims recorded after orientation; WebP alpha dropped to
   RGB8 before resize; resize; ICC convert (8-bit RGB/
   RGBA only, float transform, failure keeps original);
   encode Png Fast+Adaptive or Jpeg q90; output cap
   79MiB; sanitized_color = final color type. *)
let sanitizer_max_bytes = 79 * 1024 * 1024
let sanitizer_max_decoded_pixels = 10_240_000
let sanitizer_malformed_message = "image decoder rejected malformed data"

type sanitizer_step =
  | San_input_cap
  | San_guess_and_gate
  | San_catch_unwind_decode
  | San_apply_orientation
  | San_record_source_dims
  | San_drop_webp_alpha
  | San_resize
  | San_icc_convert
  | San_encode
  | San_output_cap

let sanitizer_steps ~is_webp =
  [ San_input_cap; San_guess_and_gate; San_catch_unwind_decode;
    San_apply_orientation; San_record_source_dims ]
  @ (if is_webp then [ San_drop_webp_alpha ] else [])
  @ [ San_resize; San_icc_convert; San_encode; San_output_cap ]

let sanitizer_output_format = function
  | "png" | "gif" -> Some "png"
  | "jpeg" | "webp" -> Some "jpeg"
  | _ -> None

let sanitizer_png_compression = "Fast"
let sanitizer_png_filter = "Adaptive"
let sanitizer_jpeg_quality = 90

let sanitizer_pixel_cap_exceeded ~width ~height =
  width * height > sanitizer_max_decoded_pixels

(* ICC conversion gate: only Rgb8/Rgba8 layouts; parse or
   transform failure returns the image unchanged. *)
let icc_convert_layout = function
  | "rgba8" -> Some "Rgba"
  | "rgb8" -> Some "Rgb"
  | _ -> None

let icc_transform_prefer_fixed_point = false

(* Data-url execution: prefix "data:" case-insensitive;
   base64 payload length capped before decode
   (encoded_len with padding), decoded length capped
   after; invalid base64 wording carries the decoder
   error. Header dimension probe reads at most
   96KiB * 4/3 base64 chars. *)
let image_header_bytes = 96 * 1024
let data_url_prefix = "data:"

let encoded_header_probe_chars = image_header_bytes / 3 * 4

let invalid_base64_message err = "invalid base64 payload: " ^ err

type data_url_cap =
  | Data_url_ok
  | Data_url_encoded_too_large
  | Data_url_decoded_too_large

let data_url_cap ~encoded_len ~max_encoded ~decoded_len ~max_decoded =
  if encoded_len > max_encoded then Data_url_encoded_too_large
  else if decoded_len > max_decoded then Data_url_decoded_too_large
  else Data_url_ok

(* Cache execution: 64MiB budget; cost is encoded_len for
   source entries (retained for eviction after callers
   drop bytes) and output length otherwise; a racing
   insert of the same image keeps the first entry. *)
let image_cache_max_bytes = 64 * 1024 * 1024

let cache_cost ~is_source ~encoded_len ~output_len =
  if is_source then encoded_len else output_len

(* ============================================================ *)
(* 6. V8 execution (code-mode-runtime)                          *)
(* ============================================================ *)

(* spawn_runtime execution: ensure_v8_initialized first;
   unbounded command/control channels; sync_channel(1) for
   the isolate handle; supervised thread enters the tokio
   runtime guard, catch_unwind -> task failure handler
   wording + ThreadPanicked event; caller blocks on the
   handle, recv failure is the init error wording. *)
let v8_init_failed_error = "failed to initialize code mode runtime"
let v8_thread_panicked_error = "code-mode V8 runtime thread panicked"
let v8_isolate_handle_channel_capacity = 1

type v8_spawn_step =
  | V8_ensure_initialized
  | V8_make_channels
  | V8_spawn_supervised_thread
  | V8_recv_isolate_handle

let v8_spawn_steps =
  [ V8_ensure_initialized; V8_make_channels;
    V8_spawn_supervised_thread; V8_recv_isolate_handle ]

(* run_runtime execution: isolate + handle sent before any
   JS (send failure returns silently); dynamic-import
   callback installed; context + slot state (ids from 1);
   install_globals failure -> Result with empty writes;
   Started event; evaluate_main_module; completion check;
   command loop. *)
type v8_run_step =
  | V8_new_isolate
  | V8_send_handle
  | V8_install_import_callback
  | V8_new_context
  | V8_set_slot_state
  | V8_install_globals
  | V8_send_started
  | V8_evaluate_main
  | V8_completion_check
  | V8_command_loop

let v8_run_steps =
  [ V8_new_isolate; V8_send_handle; V8_install_import_callback;
    V8_new_context; V8_set_slot_state; V8_install_globals;
    V8_send_started; V8_evaluate_main; V8_completion_check;
    V8_command_loop ]

(* evaluate_main_module: TryCatch throughout; source
   string alloc, origin "exec_main.mjs" (resource name and
   source-map url both), compile_module, instantiate with
   resolve callback, evaluate; microtask checkpoint after
   evaluate; promise result kept as Global, non-promise
   completes immediately. Every failure renders the caught
   exception or the unknown wording. *)
let v8_main_resource_name = "exec_main.mjs"
let v8_unknown_exception = "unknown code mode exception"
let v8_alloc_source_error = "failed to allocate exec source"
let v8_alloc_origin_error = "failed to allocate script origin"
let v8_alloc_source_map_error = "failed to allocate source map url"
let v8_read_promise_error = "failed to read exec promise"

type v8_eval_step =
  | Eval_alloc_source
  | Eval_script_origin
  | Eval_compile_module
  | Eval_instantiate
  | Eval_evaluate
  | Eval_microtask_checkpoint
  | Eval_keep_promise

let v8_eval_steps =
  [ Eval_alloc_source; Eval_script_origin; Eval_compile_module;
    Eval_instantiate; Eval_evaluate; Eval_microtask_checkpoint;
    Eval_keep_promise ]

(* completion_state: exit_requested completes with no
   error (never pump a terminating isolate again); no
   promise completes; Pending stays; Fulfilled completes;
   Rejected completes with the rendered result. *)
type promise_state = Promise_pending | Promise_fulfilled | Promise_rejected

type completion =
  | Completion_pending
  | Completion_done of string option

let completion_state ~exit_requested ~promise =
  if exit_requested then Completion_done None
  else
    match promise with
    | None -> Completion_done None
    | Some Promise_pending -> Completion_pending
    | Some Promise_fulfilled -> Completion_done None
    | Some Promise_rejected -> Completion_done (Some "rejected")

(* Command loop: Terminate breaks with no Result event;
   ToolResponse/ToolError resolve (failure -> Result with
   error, return); TimeoutFired invokes (failure -> same);
   ObservePendingFrontier is a no-op that still runs the
   checkpoint + completion check. After every command:
   microtask checkpoint, completion check, then a settled
   promise is dropped from pending tracking. *)
type runtime_command =
  | Cmd_terminate
  | Cmd_tool_response
  | Cmd_tool_error
  | Cmd_timeout_fired
  | Cmd_observe_pending_frontier

type command_action =
  | Command_break_no_result
  | Command_resolve_then_checkpoint
  | Command_invoke_then_checkpoint
  | Command_checkpoint_only

let command_action = function
  | Cmd_terminate -> Command_break_no_result
  | Cmd_tool_response | Cmd_tool_error -> Command_resolve_then_checkpoint
  | Cmd_timeout_fired -> Command_invoke_then_checkpoint
  | Cmd_observe_pending_frontier -> Command_checkpoint_only

(* next_runtime_command: try_recv first (queued command
   wins without a Pending event); disconnected ends the
   loop; empty emits Pending, then PauseUntilResumed waits
   on control: Continue blocks on command recv, Resume
   loops (re-emitting Pending if still empty), Terminate
   synthesizes Cmd_terminate; control disconnect ends. *)
type next_command_state =
  | Next_queued
  | Next_disconnected
  | Next_empty_pause
  | Next_control_continue
  | Next_control_resume
  | Next_control_terminate
  | Next_control_disconnected

type next_command_action =
  | Next_take_queued
  | Next_end_loop
  | Next_emit_pending_wait_control
  | Next_block_on_command
  | Next_loop_again
  | Next_synthesize_terminate

let next_command_step = function
  | Next_queued -> Next_take_queued
  | Next_disconnected | Next_control_disconnected -> Next_end_loop
  | Next_empty_pause -> Next_emit_pending_wait_control
  | Next_control_continue -> Next_block_on_command
  | Next_control_resume -> Next_loop_again
  | Next_control_terminate -> Next_synthesize_terminate

(* resolve_tool_response: resolver removed first (unknown
   id wording); nested scope releases delivery handles;
   Ok serializes JSON (MCP results marked), Err rejects
   with a string value; caught exception after resolve/
   reject still errors the cell. *)
let unknown_tool_call_error id =
  Printf.sprintf "unknown tool call `%s`" id

let serialize_tool_response_error = "failed to serialize tool response"
let alloc_tool_error_error = "failed to allocate tool error"
let runtime_state_unavailable_error = "runtime state unavailable"

(* Timers: setTimeout requires a function callback; delay
   number_value normalized (non-finite / <= 0 -> 0, trunc,
   saturate u64); conversion may run JS exit() -- checked
   after, returning None with no timer; id from
   next_timeout_id saturating; tokio sleep task sends
   TimeoutFired, AbortOnDrop cancels on clear/isolate
   drop. clearTimeout: missing/null/undefined id is a
   no-op; non-numeric errors; non-finite / <= 0 no-op;
   exit_requested skips removal. invoke removes first;
   unknown id is Ok; callback called with undefined
   receiver, no args; exception renders or unknown. *)
let set_timeout_callback_error = "setTimeout expects a function callback"
let clear_timeout_id_error = "clearTimeout expects a numeric timeout id"

let normalize_delay_ms delay =
  if Float.is_nan delay || Float.is_infinite delay || delay <= 0.0
  then 0
  else int_of_float (Float.trunc delay)

type clear_timeout_arg =
  | Clear_missing
  | Clear_null_or_undefined
  | Clear_non_numeric
  | Clear_number of float

type clear_timeout_action =
  | Clear_noop
  | Clear_error of string
  | Clear_remove of int

let clear_timeout_step = function
  | Clear_missing | Clear_null_or_undefined -> Clear_noop
  | Clear_non_numeric -> Clear_error clear_timeout_id_error
  | Clear_number n ->
      if Float.is_nan n || Float.is_infinite n || n <= 0.0 then
        Clear_noop
      else Clear_remove (int_of_float (Float.trunc n))

let timer_id_saturating_add id = if id = max_int then id else id + 1

(* send_scope_result: stored writes cloned from the slot
   after all JS calls return (error rendering can run
   getters incl. exit()); error suppressed when
   exit_requested. *)
let result_error_suppressed ~exit_requested = exit_requested
