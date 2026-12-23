(* Process spawn/socket effect body (tools side): the
   live-effect semantics beneath Codex_spawn_socket_dial
   _body and Codex_exec_server_body, transcribed 1:1 from
   upstream exec-server/src/process.rs (ExecProcess /
   ExecBackend traits, event log replay), uds/src/lib.rs
   (private socket directory, stale path, bind/connect)
   and websocket-client/src/{lib,dialer}.rs ordering
   already surfaced in the dial body.  Decision/state
   body only: nothing is spawned, bound or connected
   (hard rule to 2026-12-24 07:36 CST); owner lines wire
   real spawn/socket effects against these steps.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_spawn_socket_dial_body connector/dial decisions
   and Codex_pty_spawn_contract wait/signal shapes are
   reused unchanged; ococ process/websocket opencode
   shapes are not reused.  All 1:1 copied first. *)

module Dial = Codex_spawn_socket_dial_body

(* ---- process.rs: sandbox type mapping ---- *)

type protocol_sandbox_type =
  | Sandbox_none
  | Sandbox_macos_seatbelt
  | Sandbox_linux_seccomp
  | Sandbox_windows_restricted_token
  | Sandbox_windows_mxc

(* None means the peer did not report its sandbox type;
   it is distinct from a reported None. *)
let sandbox_type_from_protocol = function
  | None -> None
  | Some Sandbox_none -> Some "none"
  | Some Sandbox_macos_seatbelt -> Some "macos-seatbelt"
  | Some Sandbox_linux_seccomp -> Some "linux-seccomp"
  | Some Sandbox_windows_restricted_token ->
      Some "windows-restricted-token"
  | Some Sandbox_windows_mxc -> Some "windows-mxc"

(* ---- ExecProcessEvent ---- *)

type output_stream = Stream_stdout | Stream_stderr | Stream_pty

type exec_process_event =
  | Event_output of { seq : int; stream : output_stream; chunk : string }
  | Event_exited of {
      seq : int;
      exit_code : int;
      sandbox_denied : bool option;
    }
  | Event_closed of { seq : int }
  | Event_failed of string

(* Failed is intentionally unsequenced: synthesized by
   the client on session/transport failure, not emitted
   by the process. *)
let event_seq = function
  | Event_output { seq; _ } -> Some seq
  | Event_exited { seq; _ } -> Some seq
  | Event_closed { seq } -> Some seq
  | Event_failed _ -> None

(* Retained length charges output bytes and failure
   message bytes; lifecycle events are free. *)
let event_retained_len = function
  | Event_output { chunk; _ } -> String.length chunk
  | Event_failed message -> String.length message
  | Event_exited _ | Event_closed _ -> 0

(* ---- ExecProcessEventLog: replay + live fan-out ---- *)

(* History bounded by event count AND retained bytes:
   count protects against many tiny events, bytes against
   a few very large chunks.  Publish appends, evicts from
   the front while either bound is exceeded (an oversize
   single event evicts itself), then fans out live;
   poisoned history lock is recovered into_inner.
   Subscribe snapshots replay and joins the live channel
   under the same lock, so no event is lost or doubled
   between replay and live. *)
type event_log = {
  event_capacity : int;
  byte_capacity : int;
  mutable history : exec_process_event list;
  mutable retained_bytes : int;
  mutable exit_reported : bool;
  mutable live_subscribers : int;
}

let event_log_new ~event_capacity ~byte_capacity =
  {
    event_capacity;
    byte_capacity;
    history = [];
    retained_bytes = 0;
    exit_reported = false;
    live_subscribers = 0;
  }

let event_log_publish log event =
  log.retained_bytes <- log.retained_bytes + event_retained_len event;
  log.history <- log.history @ [ event ];
  let rec evict () =
    if
      List.length log.history > log.event_capacity
      || log.retained_bytes > log.byte_capacity
    then
      match log.history with
      | [] -> ()
      | evicted :: rest ->
          log.history <- rest;
          log.retained_bytes <-
            max 0 (log.retained_bytes - event_retained_len evicted);
          evict ()
  in
  evict ()

(* report_exit/exit_reported use Release/Acquire atomics:
   exit may be reported while output is still replaying. *)
let event_log_report_exit log = log.exit_reported <- true
let event_log_exit_reported log = log.exit_reported

type event_receiver = {
  mutable replay : exec_process_event list;
  keepalive : bool;
}

let event_log_subscribe log =
  log.live_subscribers <- log.live_subscribers + 1;
  { replay = log.history; keepalive = false }

(* empty(): broadcast channel(1) with the sender kept
   alive, so recv stays pending forever without events. *)
let empty_receiver_capacity = 1
let empty_receiver () = { replay = []; keepalive = true }

type recv_outcome =
  | Recv_replay of exec_process_event
  | Recv_live_pending
  | Recv_lagged_recover_via_read

(* Replay drains before live.  Lagged means the receiver
   fell behind the bounded live channel; recovery is
   ExecProcess::read from the last delivered seq, then
   pushed events continue. *)
let receiver_recv receiver =
  match receiver.replay with
  | event :: rest ->
      receiver.replay <- rest;
      Recv_replay event
  | [] -> Recv_live_pending

let lagged_recovery = Recv_lagged_recover_via_read

(* Upstream bound test: capacity 8 events / 3 bytes,
   a 5-byte output then Exited/Closed replays only
   Exited and Closed (the output evicted itself). *)
let replay_bound_example () =
  let log = event_log_new ~event_capacity:8 ~byte_capacity:3 in
  event_log_publish log
    (Event_output { seq = 1; stream = Stream_stdout; chunk = "large" });
  event_log_publish log
    (Event_exited { seq = 2; exit_code = 0; sandbox_denied = Some false });
  event_log_publish log (Event_closed { seq = 3 });
  List.filter_map event_seq log.history

(* ---- ExecProcess trait defaults ---- *)

(* exit_reported defaults false; terminate_gracefully
   defaults to terminate; abandon_start spawns a task
   that terminates and ignores the result, owning
   termination of an unregistered process after its
   caller stops waiting. *)
let default_exit_reported = false
let graceful_falls_back_to_terminate = true
let abandon_start_ignores_result = true

type process_operation =
  | Op_read of {
      after_seq : int option;
      max_bytes : int option;
      wait_ms : int option;
    }
  | Op_write of string
  | Op_signal of string
  | Op_terminate
  | Op_terminate_gracefully

(* read is request/response paging over retained output;
   subscribe_events is the streaming API; both must be
   supported by every backend. *)
let operation_is_streaming = function
  | Op_read _ | Op_write _ | Op_signal _ | Op_terminate
  | Op_terminate_gracefully ->
      false

(* ---- ExecBackend trait defaults ---- *)

let prewarm_unsupported_error =
  "exec backend does not support shell snapshot prewarming"

let network_policy_unsupported_error =
  "exec backend does not support remote network policy decisions"

type start_options = {
  network_policy_decider_present : bool;
  cancel_before_start : bool option;
}

type start_decision =
  | Start_dispatch
  | Start_protocol_error of string
  | Start_cancelled

(* start_with_options order: a network-policy decider is
   rejected first, then a cancelled cancel_before_start
   token yields StartCancelled without dispatch (prevent
   dispatch after connection setup if caller cancelled),
   else plain start.  Prewarm failures must remain
   retryable by real commands; remote backends stay on
   the lazy path. *)
let start_decision options =
  if options.network_policy_decider_present then
    Start_protocol_error network_policy_unsupported_error
  else if options.cancel_before_start = Some true then Start_cancelled
  else Start_dispatch

let prewarm_failure_retryable = true

(* ---- uds/src/lib.rs: private socket directory ---- *)

let socket_dir_mode = 0o700
let socket_dir_permission_bits = 0o777

type socket_dir_decision =
  | Socket_dir_created
  | Socket_dir_fix_mode_to_0700
  | Socket_dir_already_private
  | Socket_dir_not_a_directory of string
  | Socket_dir_propagate_error

(* Unix: create 0700; AlreadyExists falls through to a
   symlink_metadata check (a symlink to a dir is not a
   dir here); non-dir is AlreadyExists with verbatim
   wording; any mode other than exact 0700 under 0777 is
   repaired with set_permissions (fixes insecure modes
   and unusable owner-only modes like 0600).  Windows
   rejects existing directories without the protected
   owner/DACL instead of repairing. *)
let socket_dir_decision ~create_outcome ~is_dir ~mode ~path =
  match create_outcome with
  | `Created -> Socket_dir_created
  | `Other_error -> Socket_dir_propagate_error
  | `Already_exists ->
      if not is_dir then
        Socket_dir_not_a_directory
          (Printf.sprintf
             "socket directory path exists and is not a directory: %s"
             path)
      else if mode land socket_dir_permission_bits <> socket_dir_mode
      then Socket_dir_fix_mode_to_0700
      else Socket_dir_already_private

(* is_stale_socket_path: Unix checks the file type is a
   socket (symlink_metadata, missing path errors);
   Windows existence is the only stale signal. *)
type stale_decision = Stale_yes | Stale_no | Stale_missing_error

let stale_decision_unix ~exists ~is_socket =
  if not exists then Stale_missing_error
  else if is_socket then Stale_yes
  else Stale_no

let stale_decision_windows ~exists =
  if exists then Stale_yes else Stale_no

(* connect: InvalidInput (advertised path exceeds
   sun_path) canonicalizes and retries once, since the
   symlink target may be a short socket path; every
   other error propagates.  bind is a direct UnixListener
   bind; accept discards the peer address. *)
type connect_decision =
  | Connect_ok
  | Connect_canonicalize_retry
  | Connect_propagate

let connect_decision ~error_kind =
  match error_kind with
  | None -> Connect_ok
  | Some "InvalidInput" -> Connect_canonicalize_retry
  | Some _ -> Connect_propagate

let accept_discards_peer_address = true

(* Windows ensure_non_elevated_peer: peer must belong to
   the current user with neither process elevated; call
   before sending any application data. *)
let peer_check_before_application_data = true

(* AsyncRead/AsyncWrite delegate poll_read/poll_write/
   poll_flush/poll_shutdown unchanged to the platform
   stream; shutdown is the write half-close. *)
type stream_poll = Poll_read | Poll_write | Poll_flush | Poll_shutdown

(* ---- spawn/socket effect ordering ---- *)

(* The owner-line effect sequence for one exec launch,
   composed from the transcribed bodies: backend gate,
   spawn with env/PATH/fd plan (dial body), event-log
   publish order output* -> exited -> closed, read
   paging, signal/terminate escalation, abandon on
   caller drop.  Failed may replace the tail when the
   session/transport dies. *)
type spawn_effect_step =
  | Backend_start_gate
  | Spawn_child_process
  | Publish_output_events
  | Publish_exited_event
  | Publish_closed_event
  | Serve_retained_reads
  | Signal_or_terminate
  | Abandon_unregistered

let spawn_effect_steps =
  [
    Backend_start_gate;
    Spawn_child_process;
    Publish_output_events;
    Publish_exited_event;
    Publish_closed_event;
    Serve_retained_reads;
    Signal_or_terminate;
    Abandon_unregistered;
  ]

(* Socket rendezvous sequence: prepare private dir,
   stale check, bind, accept, peer check (windows),
   framed IO, half-close shutdown. *)
type socket_effect_step =
  | Prepare_private_directory
  | Check_stale_path
  | Bind_listener
  | Accept_stream
  | Check_peer_elevation
  | Framed_read_write
  | Shutdown_write_half

let socket_effect_steps =
  [
    Prepare_private_directory;
    Check_stale_path;
    Bind_listener;
    Accept_stream;
    Check_peer_elevation;
    Framed_read_write;
    Shutdown_write_half;
  ]

(* WebSocket dial effect sequence reuses the dial body
   ordering: permit, cookie, route, happy-eyeballs dial
   (250ms stagger), upgrade, cookie capture on Ok and on
   rejected upgrade, affinity pin only on Ok. *)
let websocket_dial_steps = Dial.connect_steps
let happy_eyeballs_delay_ms = 250

(* Cancellation shapes: spawn cancellation before start
   is StartCancelled with no dispatch; after start the
   caller abandoning owns termination via abandon_start;
   socket connect cancellation drops the stream (no
   half-open rendezvous cleanup beyond stale check on
   the next bind). *)
type cancellation_shape =
  | Cancel_before_dispatch
  | Cancel_abandon_terminates
  | Cancel_drop_stream

let registered_precision_gaps =
  [
    "broadcast lagged count semantics";
    "windows uds peer elevation check details";
    "sun_path length limit per platform";
    "daemon_directory shared socket naming";
  ]
