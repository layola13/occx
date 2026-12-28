(* Live interpreter body + root driver + precomputed comparison +
   crate goldens, deepened (T8 semantic round 12).  Rounds 9-11
   transcribed the host plans, execution-body decisions and
   event->effects folds; this round transcribes the interpreter
   that runs those folds upstream -- the task/channel/select
   topology of app-server/src/lib.rs, message_processor.rs,
   outgoing_message.rs and app-server-transport -- as data plus
   pure step functions, deepens the bin/main app-server entry
   driver (cli/src/main.rs dispatch arm, guard order, per-
   subcommand execution sequence), the precomputed-exports
   comparison semantics (app-server-protocol/src/
   precomputed_exports.rs + the two committed .json.zst archives,
   counted locally), the crate golden semantics (the 6 insta
   snapshots, header/naming/compare rules), and the registration
   of the four named live flows (stdio handshake, mock turn, MCP
   connect, feedback archive) with canonical traces and
   invariants.  Semantics only: nothing here spawns a task or
   thread, opens a socket, runs a login/dialogue flow, dials MCP,
   decompresses an archive at runtime, or writes a feedback
   archive (12h hard rule to 2026-12-24 07:36 CST).  Archive
   counts below were measured once from the committed upstream
   files during transcription and are frozen as constants; the
   compare functions operate on caller-supplied association
   lists, never on the archives themselves.

   Upstream (openai/codex 52baeae, codex-rs/):
   - Interpreter   app-server/src/{lib,message_processor,
                   outgoing_message}.rs + app-server-transport/
                   src/transport/{mod,stdio,websocket,
                   unix_socket}.rs task/channel/select topology
   - Root_driver   cli/src/main.rs AppServerCommand arm
                   (lines 1385-1670) + AppServerCommand /
                   AppServerSubcommand / daemon subcommand
                   clap shapes (lines 578-760)
   - Precomputed   app-server-protocol/src/precomputed_exports.rs
                   (214 lines, whole) + precomputed_exports_
                   tests.rs (69) + schema/precomputed/*.json.zst
                   measured entry counts + schema/{typescript,
                   json} committed tree counts
   - Goldens_deep  the 6 .snap files in app-server/tests/suite/
                   v2/snapshots + codex-mcp/src/snapshots, their
                   assert_snapshot! call sites, insta header /
                   naming / compare semantics
   - Flow_registry rounds 10-11 folds (codex_appserver_stdio_turn_mcp_execution,
                   codex_appserver_stdio_turn_mcp_feedback_effects) registered as canonical
                   traces + invariants, verification deferred
   - Precision     cross-cutting constants/ordering corners
                   gathered from the same files

   Reuse (iron rule, CONTRACT section 6): Codex_json (ococ
   lib/json.ml accessor shape), Codex_rpc error codes (ococ
   mcp/acp framing ancestry), Codex_transport constants +
   websocket codec shape (ococ lib/websocket.ml),
   Codex_feedback_archive limits, Codex_appserver_stdio_turn_mcp_feedback_effects folds and
   registries (round 11), Codex_appserver_daemon_transport_wiring schema reference surface
   (round 9).  ococ has no tokio-style task runtime, app-server
   root driver, precomputed schema archives, or insta goldens,
   so those layers are new writes over the reused tables.  No
   dune dependency on the ococ main library. *)

module J = Codex_json
module R = Codex_rpc
module Transport = Codex_transport
module Fx = Codex_appserver_stdio_turn_mcp_feedback_effects

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub hay needle =
  let hn = String.length hay and nn = String.length needle in
  if nn = 0 then true
  else
    let rec go i =
      if i + nn > hn then false
      else if String.sub hay i nn = needle then true
      else go (i + 1)
    in
    go 0

let split_on_char sep s =
  let rec go start i acc =
    if i = String.length s then
      List.rev (String.sub s start (i - start) :: acc)
    else if s.[i] = sep then
      go (i + 1) (i + 1) (String.sub s start (i - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

(* ================================================================= *)
(* Interpreter: the live body that executes the round 9-11 plans.    *)
(* Upstream is a tokio multi-task program; the occx live body is a   *)
(* mechanical interpreter over this topology: every task, channel,   *)
(* select site and cancellation edge is a named row, and the pure    *)
(* step functions below fix poll order, full/closed behaviour and    *)
(* teardown order so a differential trace can be checked offline.    *)
(* ================================================================= *)

module Interpreter = struct
  (* ---- task inventory -------------------------------------------
     kind: Tokio_task = tokio::spawn on the runtime;
     Os_thread = std::thread::spawn (dedicated I/O, may block);
     Join_set = member of a JoinSet reaped by the owner loop;
     Inline = runs on the caller's task, no spawn. *)
  type task_kind = Tokio_task | Os_thread | Join_set_member | Inline

  type join_policy =
    | Await_result (* handle.await, result decides exit *)
    | Await_ignore (* let _ = handle.await *)
    | Abort_on_drop (* AbortOnDropHandle: drop aborts *)
    | Abort_explicit (* task.abort() at a named point *)
    | Detached (* handle dropped, task runs to channel close *)
    | Reaped (* JoinSet join_next in owner loop *)

  type task_row = {
    name : string;
    spawn_site : string;
    kind : task_kind;
    cancelled_by : string list;
    join : join_policy;
    exit_condition : string;
  }

  let tasks =
    [
      { name = "outbound_router";
        spawn_site = "app-server/src/lib.rs:1005 tokio::spawn";
        kind = Tokio_task;
        cancelled_by = [ "outbound_control_rx closed"; "outgoing_rx closed" ];
        join = Await_ignore;
        exit_condition =
          "either channel closes; biased select drains control \
           events before envelopes, so Opened/Closed/DisconnectAll \
           are never starved by a full outgoing queue" };
      { name = "processor_loop";
        spawn_site = "app-server/src/lib.rs:1051 tokio::spawn";
        kind = Tokio_task;
        cancelled_by =
          [ "transport_event_rx closed"; "outbound router closed";
            "stdio connection closed (single-client mode)";
            "shutdown_state Finish (graceful or forced)" ];
        join = Await_result;
        exit_condition =
          "returns AppServerExit::Forced only when managed_daemon \
           && shutdown forced, else Graceful; awaited before the \
           outbound router in run_main" };
      { name = "daemon_recovery_consume";
        spawn_site = "lib.rs processor task: daemon_thread_recovery::start_recovery";
        kind = Tokio_task;
        cancelled_by = [ "recovery_task.abort() on ready-to-exit and on loop exit" ];
        join = Abort_explicit;
        exit_condition =
          "managed_daemon only; start failure warns \
           \"failed to consume daemon recovery snapshot: {err}\" \
           and continues with None, never fatal" };
      { name = "daemon_snapshot_save";
        spawn_site = "lib.rs: tokio::spawn inside Box::pin snapshot future";
        kind = Tokio_task;
        cancelled_by = [ "drop(snapshot) after loop exit (AbortOnDropHandle)" ];
        join = Abort_on_drop;
        exit_condition =
          "runs independently because snapshot locks can require \
           the event loop to make progress; save failure warns \
           \"failed to save threads during daemon shutdown: {err}\"; \
           snapshot_finished starts true when not managed_daemon" };
      { name = "connection_cleanup";
        spawn_site = "lib.rs:1245 connection_cleanup_tasks.spawn";
        kind = Join_set_member;
        cancelled_by = [ "abort() on forced shutdown"; "drain() on graceful" ];
        join = Reaped;
        exit_condition =
          "one per ConnectionClosed; reap_next branch in the \
           processor select keeps the set bounded; graceful exit \
           drains, forced exit aborts without draining" };
      { name = "thread_listener_attach";
        spawn_site = "lib.rs:1334 thread_listener_tasks.spawn";
        kind = Join_set_member;
        cancelled_by = [ "drop(thread_listener_tasks) after loop exit" ];
        join = Reaped;
        exit_condition =
          "one per thread_created broadcast; join_next error warns \
           \"thread listener attachment failed: {err}\"; attach \
           can wait on snapshot locks, hence off the main loop" };
      { name = "transport_acceptors";
        spawn_site = "lib.rs transport_accept_handles (websocket/unix)";
        kind = Tokio_task;
        cancelled_by = [ "transport_shutdown_token.cancel()" ];
        join = Await_ignore;
        exit_condition =
          "awaited in order after otel reloader; stdio has no \
           acceptor, its connection is opened inline" };
      { name = "otel_reloader";
        spawn_site = "lib.rs:995 otel_reloader::spawn";
        kind = Tokio_task;
        cancelled_by = [ "drop(otel_shutdown) sender" ];
        join = Await_ignore;
        exit_condition = "awaited after transport token cancel" };
      { name = "codex_home_metrics";
        spawn_site = "lib.rs:975 codex_home_metrics::spawn";
        kind = Tokio_task;
        cancelled_by = [ "transport_shutdown_token clone" ];
        join = Detached;
        exit_condition = "fire-and-forget; no handle kept" };
      { name = "models_refresh_worker";
        spawn_site = "message_processor.rs:480 models_refresh_worker::spawn";
        kind = Tokio_task;
        cancelled_by = [ "processor drop" ];
        join = Detached;
        exit_condition = "spawned in MessageProcessor::new, before any connection" };
      { name = "turn_cost_worker";
        spawn_site = "message_processor.rs:481 TurnCostWorker::spawn";
        kind = Tokio_task;
        cancelled_by = [ "processor drop" ];
        join = Detached;
        exit_condition = "spawned in MessageProcessor::new alongside models refresh" };
      { name = "request_handlers";
        spawn_site = "message_processor.rs process_request spawn per request";
        kind = Tokio_task;
        cancelled_by =
          [ "connection disconnect token"; "rpc gate close + 30s drain" ];
        join = Detached;
        exit_condition =
          "serialization-scope queues decide spawn vs inline \
           enqueue (round 5); handler completion sends through \
           OutgoingMessageSender, never writes the socket itself" };
      { name = "stdio_stdin_reader";
        spawn_site = "transport/stdio.rs:121 std::thread::spawn";
        kind = Os_thread;
        cancelled_by = [ "EOF on stdin"; "process exit via watchdog" ];
        join = Detached;
        exit_condition =
          "blocking BufRead lines forwarded over buffer-1 channel; \
           dedicated thread so SIGTERM can abandon a blocked pipe \
           without holding the runtime open" };
      { name = "stdio_stdout_writer";
        spawn_site = "transport/stdio.rs:135 std::thread::spawn";
        kind = Os_thread;
        cancelled_by = [ "stdout channel closed"; "write error" ];
        join = Detached;
        exit_condition =
          "buffer-1 (StdoutMessage, oneshot) channel; BufWriter \
           with 64KiB file-response buffer for FsReadFileBytes \
           streaming; oneshot acks each frame write" };
      { name = "stdio_signal_watchdog";
        spawn_site = "transport/stdio.rs:94 std::thread::spawn";
        kind = Os_thread;
        cancelled_by = [ "never; Once-armed deadline" ];
        join = Detached;
        exit_condition =
          "arms the shared EOF/SIGTERM 45s deadline even when \
           logging or the Tokio runtime is blocked; expiry exits \
           the process with code 1 (round 10/11)" };
      { name = "stdio_connection";
        spawn_site = "transport/stdio.rs:208 tokio::spawn";
        kind = Tokio_task;
        cancelled_by = [ "shutdown_signal token"; "stdin EOF"; "writer close" ];
        join = Detached;
        exit_condition =
          "select over stdin_rx / writer_rx / shutdown; owns the \
           single stdio ConnectionId for the process lifetime" };
    ]

  let task_count = List.length tasks

  let tasks_of_kind kind = List.filter (fun t -> t.kind = kind) tasks

  (* ---- channel inventory ----------------------------------------
     capacity None = unbounded.  full_policy is what the producer
     observes when the bounded channel is full; this is the
     backpressure contract the interpreter must reproduce. *)
  type full_policy =
    | Wait (* send().await parks the producer *)
    | Overload_error (* try_send full -> -32001 to the requester *)
    | Drop_optional (* optional notification dropped, slot kept *)
    | Disconnect_slow (* slow connection disconnected *)
    | Replace_in_place (* coalesce: overwrite queued same-key item *)

  type channel_row = {
    name : string;
    capacity : int option;
    producer : string;
    consumer : string;
    full : full_policy;
    closed_means : string;
  }

  let channel_capacity = Transport.channel_capacity (* 128 *)

  let channels =
    [
      { name = "transport_event";
        capacity = Some channel_capacity;
        producer = "transports (stdio/ws/unix/remote-control)";
        consumer = "processor_loop";
        full = Overload_error;
        closed_means =
          "processor loop breaks \"transport_channel_closed\"; \
           sender dropped explicitly after processor spawn \
           (drop(transport_event_tx)) so transports own lifetime" };
      { name = "outgoing_envelope";
        capacity = Some channel_capacity;
        producer = "OutgoingMessageSender (all processors)";
        consumer = "outbound_router";
        full = Wait;
        closed_means = "outbound router breaks, logs channel closed" };
      { name = "outbound_control";
        capacity = Some channel_capacity;
        producer = "processor_loop (Opened/Closed/DisconnectAll)";
        consumer = "outbound_router (biased first)";
        full = Wait;
        closed_means =
          "send failure in processor loop breaks \
           \"outbound_router_closed\"" };
      { name = "startup_warnings";
        capacity = None;
        producer = "MessageProcessor::new workers";
        consumer = "processor_loop, gated on any initialized session";
        full = Wait;
        closed_means =
          "unbounded: warnings queue until a session initializes; \
           recv branch disabled until then, never dropped" };
      { name = "thread_created_broadcast";
        capacity = None;
        producer = "thread processors";
        consumer = "processor_loop thread_created_rx";
        full = Drop_optional;
        closed_means =
          "broadcast: Lagged warns \"thread_created receiver \
           lagged; skipping resync\" and continues without \
           resync; Closed sets listen_for_threads=false" };
      { name = "running_turn_count_watch";
        capacity = Some 1;
        producer = "turn admission / bespoke handling";
        consumer = "processor_loop (borrow_and_update each iteration)";
        full = Replace_in_place;
        closed_means =
          "watch: only latest value kept; changed() error during \
           drain warns \"running-turn watcher closed during \
           graceful restart drain\"" };
      { name = "active_admissions_watch";
        capacity = Some 1;
        producer = "turn_admission";
        consumer = "processor_loop (sampled before running count)";
        full = Replace_in_place;
        closed_means =
          "sampled first each iteration: a submission can publish \
           a running turn before releasing its permit, and \
           shutdown must observe that new turn" };
      { name = "remote_control_status_watch";
        capacity = Some 1;
        producer = "remote_control_handle";
        consumer = "processor_loop";
        full = Replace_in_place;
        closed_means =
          "changed() error -> continue; equal status -> continue \
           (no duplicate RemoteControlStatusChanged broadcast)" };
      { name = "stdio_stdin_forward";
        capacity = Some 1;
        producer = "stdio_stdin_reader thread";
        consumer = "stdio_connection task";
        full = Wait;
        closed_means = "EOF: connection closes, watchdog armed" };
      { name = "stdio_stdout_forward";
        capacity = Some 1;
        producer = "stdio_connection task";
        consumer = "stdio_stdout_writer thread";
        full = Wait;
        closed_means = "writer thread exits; oneshot ack per frame" };
      { name = "connection_writer";
        capacity = Some channel_capacity;
        producer = "outbound_router route_outgoing_envelope";
        consumer = "per-connection writer (ws/unix/stdio)";
        full = Disconnect_slow;
        closed_means =
          "websocket writer queue is 32*1024 envelopes deep at \
           the transport layer; reserved slots: ThreadSearch\
           Partial=1, McpToolCallProgress=2 (round 5/10)" };
      { name = "server_request_oneshot";
        capacity = Some 1;
        producer = "process_response / process_error";
        consumer = "awaiting handler (approval/elicitation/input)";
        full = Replace_in_place;
        closed_means =
          "sender dropped on disconnect resolves the waiter with \
           the bespoke decline/cancel fallback (round 5)" };
    ]

  let channel_count = List.length channels

  (* enqueue_incoming_message (transport/mod.rs:221) full/closed
     decision, the one place inbound backpressure is decided:
     closed -> false (transport tears down); full + request ->
     overload error envelope to that connection's writer, and if
     even that try_send is full the event is dropped silently
     (false only on closed); full + non-request -> wait. *)
  type incoming_kind = Incoming_request | Incoming_other

  type enqueue_outcome =
    | Enqueued
    | Transport_dead (* try_send Closed *)
    | Overload_replied (* -32001 queued to writer *)
    | Overload_dropped (* writer also full: silent drop *)
    | Wait_for_space (* non-request parks on send().await *)

  let enqueue_decision ~channel_full ~channel_closed ~writer_full kind =
    if channel_closed then Transport_dead
    else if not channel_full then Enqueued
    else
      match kind with
      | Incoming_request ->
          if writer_full then Overload_dropped else Overload_replied
      | Incoming_other -> Wait_for_space

  let overload_code = R.overloaded_error_code (* -32001 *)

  (* ---- select sites ---------------------------------------------
     biased = branches polled in written order, first ready wins;
     unbiased = tokio randomizes ready-branch choice.  The
     interpreter must preserve biased order exactly and may
     choose any ready branch at unbiased sites. *)
  type select_row = {
    site : string;
    biased : bool;
    branches : string list; (* written order *)
    note : string;
  }

  let select_sites =
    [
      { site = "lib.rs outbound_router loop";
        biased = true;
        branches = [ "outbound_control_rx.recv"; "outgoing_rx.recv" ];
        note = "control before envelopes: a Closed/DisconnectAll \
                is applied before routing further envelopes" };
      { site = "lib.rs processor_loop";
        biased = false;
        branches =
          [ "snapshot (gated: shutdown requested && admissions=0 \
             && !snapshot_finished)";
            "shutdown_signal (gated: graceful restart enabled && \
             !forced)";
            "running_turn_count changed (gated: shutdown requested)";
            "active_admissions changed (gated: shutdown requested)";
            "transport_event_rx.recv";
            "startup_warnings_rx.recv (gated: any initialized)";
            "connection_cleanup_tasks.reap_next";
            "thread_listener_tasks.join_next (gated: non-empty)";
            "remote_control_status changed";
            "thread_created_rx.recv (gated: listen && !ready_to_exit)" ];
        note =
          "unbiased, but ready_to_exit is recomputed at loop top \
           before the select, and admissions/running counts are \
           sampled with borrow_and_update before that: shutdown \
           observation is not left to select fairness" };
      { site = "outgoing_message.rs acquire_turn (per-connection semaphore)";
        biased = true;
        branches = [ "disconnect.cancelled"; "turn.acquire" ];
        note = "Semaphore::new(1) per connection: disconnect wins \
                over a simultaneously-available permit, so no \
                envelope is routed to a closing connection" };
      { site = "outgoing_message.rs send_request eligibility";
        biased = true;
        branches =
          [ "disconnect check"; "eligibility snapshot";
            "callback registration"; "recheck" ];
        note = "three biased selects in sequence (round 10): \
                snapshot/register/recheck order is observable" };
      { site = "message_processor.rs server-request wait";
        biased = false;
        branches = [ "oneshot response"; "disconnect"; "timeout" ];
        note = "response vs disconnect race resolves to the \
                bespoke fallback when disconnect wins" };
      { site = "transport/stdio.rs connection task";
        biased = false;
        branches = [ "stdin_rx.recv"; "writer_rx.recv"; "shutdown token" ];
        note = "EOF and writer-close both end the connection; \
                watchdog thread is independent of this select" };
    ]

  (* ---- processor loop event dispatch ---------------------------- *)
  type transport_event =
    | Daemon_shutdown
    | Connection_opened
    | Connection_closed of { stdio : bool }
    | Incoming of incoming_kind
    | Incoming_response
    | Incoming_notification
    | Incoming_error
    | Unknown_connection_message
    | Rpc_gate_closed_message

  type loop_action =
    | Continue
    | Break of string (* exit_reason literal *)
    | Cancel_new_connection (* ready_to_exit: refuse opened *)
    | Spawn_cleanup
    | Dispatch_request_then_finish_initialize
    | Dispatch_response
    | Dispatch_notification
    | Dispatch_error
    | Drop_with_warning of string
    | Drop_silent

  (* The ready_to_exit gate runs before dispatch: while finishing,
     every event except DaemonShutdown is refused; a freshly
     opened connection's disconnect token is cancelled so its
     transport tears down instead of leaking. *)
  let dispatch_event ~ready_to_exit ~single_client_mode event =
    if ready_to_exit && event <> Daemon_shutdown then
      match event with
      | Connection_opened -> Cancel_new_connection
      | _ -> Continue
    else
      match event with
      | Daemon_shutdown -> Continue (* on_signal Forceable *)
      | Connection_opened -> Continue (* register session+outbound *)
      | Connection_closed { stdio } ->
          if single_client_mode && stdio then
            Break "stdio_connection_closed"
          else Spawn_cleanup
      | Incoming Incoming_request -> Dispatch_request_then_finish_initialize
      | Incoming Incoming_other -> Dispatch_request_then_finish_initialize
      | Incoming_response -> Dispatch_response
      | Incoming_notification -> Dispatch_notification
      | Incoming_error -> Dispatch_error
      | Unknown_connection_message ->
          Drop_with_warning "dropping message from unknown connection"
      | Rpc_gate_closed_message -> Drop_silent

  (* Exit reasons are string literals in the loop; they surface
     in the processor-exit log line and in trace_mcp_oauth_
     shutdown(exit_reason) when the transport token was not
     already cancelled. *)
  let exit_reasons =
    [ "forced_shutdown_requested"; "shutdown_requested";
      "transport_channel_closed"; "outbound_router_closed";
      "stdio_connection_closed" ]

  (* ConnectionOpened ordering: session created, outbound state
     registered with the router FIRST (awaited send), only then
     inserted into the connections map -- an envelope routed in
     between finds the outbound state but the processor has not
     yet seen the connection, never the reverse.  ConnectionClosed
     ordering: remove from map (absent -> continue, idempotent),
     cancel disconnect, close rpc_gate (awaited), notify router
     Closed, spawn cleanup, then single-client stdio break check
     (remote-control shutdown token cancelled before the break
     so pending enrollment stops before RPCs drain). *)
  let connection_opened_order =
    [ "create ConnectionSessionState::with_auth(origin, auth)";
      "build OutboundConnectionState(writer, routing, disconnect)";
      "await outbound_control Opened (error -> break \
       outbound_router_closed)";
      "insert into connections map" ]

  let connection_closed_order =
    [ "remove from connections (absent -> continue)";
      "session.disconnect.cancel()";
      "note stdio origin";
      "await session.rpc_gate.close()";
      "send outbound_control Closed (record success)";
      "spawn connection_cleanup: processor.connection_closed";
      "if router send failed -> break outbound_router_closed";
      "if single_client_mode && stdio: cancel remote-control \
       shutdown token, break stdio_connection_closed" ]

  (* Incoming dispatch: request path is two-phase -- process_
     request returns an optional initialize activation, and only
     the loop calls finish_json_initialize(activation,
     remote_control_status.clone()) after it, so the initialize
     response and the status snapshot are ordered after every
     earlier event the loop has processed.  Responses,
     notifications and errors go straight to the processor. *)
  let incoming_dispatch_order =
    [ "lookup session (unknown -> warn + drop)";
      "rpc_gate.is_closed -> drop silently";
      "Request: await process_request; on activation await \
       finish_json_initialize with cloned remote-control status";
      "Response: await process_response";
      "Notification: await process_notification";
      "Error: await process_error" ]

  (* Thread-created subscriber selection: every connection whose
     client name is known and is not the message-board client;
     unnamed (uninitialized) connections are excluded, the board
     is excluded because it only injects mail and subscribing it
     keeps idle children loaded. *)
  let message_board_client_name = "codex_message_board"

  let is_thread_subscriber client_name =
    match client_name with
    | Some name -> name <> message_board_client_name
    | None -> false

  (* ---- shutdown / teardown interpreter --------------------------
     Loop-top ready_to_exit computation, then the post-loop
     teardown sequence.  Forced and graceful diverge exactly
     here: forced aborts cleanup and skips every drain. *)
  type shutdown_phase =
    | Running
    | Drain_requested (* signal seen, turns/admissions pending *)
    | Ready_to_exit
    | Disconnecting_clients
    | Torn_down

  type teardown_step =
    | Abort_recovery_task
    | Trace_mcp_oauth_shutdown of string
    | Cancel_transport_token
    | Disconnect_all_outbound
    | Drop_snapshot_future
    | Drop_thread_listener_set
    | Join_all_connection_closed
    | Drain_cleanup_tasks
    | Drain_background_tasks
    | Shutdown_threads
    | Abort_cleanup_tasks
    | Log_processor_exit
    | Await_outbound_router
    | Drop_otel_shutdown
    | Await_otel_reloader
    | Await_transport_acceptors
    | Finish_statsig

  (* Post-loop sequence in lib.rs, parameterized by forced.
     Note the asymmetry: processor_handle is awaited first and a
     Forced result returns from run_main immediately, skipping
     router/otel/acceptor/statsig teardown entirely -- the CLI
     then process::exit(0)s (Root_driver).  Graceful runs the
     full sequence. *)
  let teardown_plan ~forced ~managed_daemon =
    let common =
      [ Abort_recovery_task; Drop_snapshot_future;
        Drop_thread_listener_set ]
    in
    let drain =
      if forced then [ Abort_cleanup_tasks ]
      else
        [ Join_all_connection_closed; Drain_cleanup_tasks;
          Drain_background_tasks; Shutdown_threads ]
    in
    let after_processor =
      if forced && managed_daemon then []
      else
        [ Await_outbound_router; Cancel_transport_token;
          Drop_otel_shutdown; Await_otel_reloader;
          Await_transport_acceptors; Finish_statsig ]
    in
    common @ drain @ [ Log_processor_exit ] @ after_processor

  (* ready_to_exit side effects, in loop order, before the
     select: abort recovery, trace+cancel transport token once
     finished (snapshot done or forced), forced managed daemon
     breaks immediately, else DisconnectAll exactly once
     (clients_disconnected latch), break when finished. *)
  let ready_to_exit_effects ~forced ~managed_daemon ~snapshot_finished
      ~clients_disconnected =
    let finished = snapshot_finished || forced in
    [ "abort recovery_task if present" ]
    @ (if finished then
         [ "trace_mcp_oauth_shutdown(forced_shutdown_requested|\
            shutdown_requested)";
           "transport_shutdown_token.cancel()" ]
       else [])
    @ (if managed_daemon && forced then
         [ "break forced_shutdown_requested" ]
       else [])
    @ (if not clients_disconnected then
         [ "send OutboundControlEvent::DisconnectAll (awaited)";
           "clients_disconnected = true" ]
       else [])
    @ if finished then [ "break shutdown_requested" ] else []

  (* Cancellation tokens in play, and who cancels each.  Tokens
     are never reset; a cancelled token stays cancelled, which
     is why reconnect creates fresh session state. *)
  type token_row = {
    token : string;
    created : string;
    cancelled_by : string;
    observed_by : string;
  }

  let tokens =
    [
      { token = "transport_shutdown_token";
        created = "run_main_with_transport_options";
        cancelled_by =
          "processor loop on finished shutdown; run_main after \
           outbound router exits (idempotent second cancel)";
        observed_by = "acceptors, metrics, stdio connection" };
      { token = "remote_control_shutdown_token";
        created = "run_main";
        cancelled_by =
          "processor loop on stdio close in single-client mode, \
           before RPC drain";
        observed_by = "remote-control enrollment/websocket tasks" };
      { token = "session.disconnect";
        created = "ConnectionSessionState::with_auth per connection";
        cancelled_by = "processor loop on ConnectionClosed";
        observed_by =
          "request handlers, outgoing acquire_turn, server-\
           request waiters of that connection" };
      { token = "connection disconnect_sender";
        created = "transport per websocket/unix connection";
        cancelled_by =
          "outbound router DisconnectAll; processor loop refusing \
           a connection opened during ready_to_exit";
        observed_by = "transport writer/reader tasks" };
      { token = "stdio shutdown_signal";
        created = "transport/stdio.rs start_stdio_connection";
        cancelled_by = "EOF/SIGTERM watchdog thread";
        observed_by = "stdio connection task select" };
      { token = "otel_shutdown";
        created = "run_main (sender half)";
        cancelled_by = "drop(otel_shutdown) after router await";
        observed_by = "otel_reloader task" };
    ]

  (* Outbound router routing decision per envelope kind
     (route_outgoing_envelope): targeted envelopes go to one
     connection's writer queue subject to DeliveryPolicy
     audience filtering; broadcasts fan out to every registered
     outbound state passing experimental/opt-out filters;
     unknown connection ids are dropped, never queued. *)
  type envelope_kind =
    | Targeted_response
    | Targeted_notification
    | Broadcast_notification
    | Server_request

  type route_outcome =
    | Route_to_connection
    | Fan_out_filtered
    | Drop_unknown_connection
    | Drop_filtered_audience

  let route_decision ~connection_known ~audience_accepts = function
    | Broadcast_notification ->
        if audience_accepts then Fan_out_filtered
        else Drop_filtered_audience
    | Targeted_response | Targeted_notification | Server_request ->
        if not connection_known then Drop_unknown_connection
        else if audience_accepts then Route_to_connection
        else Drop_filtered_audience

  let interpreter_complete =
    task_count >= 16 && channel_count >= 12
    && List.length select_sites >= 6 && List.length tokens >= 6
end

(* ================================================================= *)
(* Root_driver: bin/main app-server entry driver, deepened.          *)
(* Round 11 registered the arg groups and subcommand inventory;      *)
(* this is the execution sequence of the cli/src/main.rs             *)
(* Subcommand::AppServer arm (1385-1670) as an ordered driver:       *)
(* guard order, value assembly, per-subcommand bodies, exit          *)
(* mapping.  The occx bin/main wiring deltas recorded in round 11    *)
(* are re-registered against the exact upstream step each one        *)
(* diverges from.  Plan only: no root file is edited this round.     *)
(* ================================================================= *)

module Root_driver = struct
  (* ---- clap shape (cli/src/main.rs:578-760) ---------------------
     Field order is help order.  Flattened groups contribute their
     own flags at the flatten point. *)
  type arg_row = {
    field : string;
    flag : string;
    kind : string;
    hidden : bool;
    note : string;
  }

  let app_server_args =
    [
      { field = "server_startup"; flag = "(flatten ServerStartupOptions)";
        kind = "group"; hidden = false;
        note = "legacy server flags; apply() folds into root \
                config overrides and returns legacy warnings" };
      { field = "startup_config"; flag = "(flatten StartupConfigArgs)";
        kind = "group"; hidden = false;
        note = "print_startup_config / startup_oauth modes" };
      { field = "cloud_skills_snapshot"; flag = "--cloud-skills-snapshot PATH";
        kind = "Option<PathBuf>"; hidden = false;
        note = "frozen cloud skills JSON instead of live service" };
      { field = "subcommand"; flag = "(subcommand)";
        kind = "Option<AppServerSubcommand>"; hidden = false;
        note = "omit to run the server; daemon|proxy|generate-ts|\
                generate-json-schema|generate-internal-json-schema" };
      { field = "code_mode_host"; flag = "(flatten AppServerCodeModeHostArgs)";
        kind = "group"; hidden = false; note = "code-mode host transport" };
      { field = "strict_config"; flag = "--strict-config";
        kind = "bool default false"; hidden = false;
        note = "ORed with root --strict-config before any guard" };
      { field = "listen"; flag = "--listen URL";
        kind = "AppServerTransport"; hidden = false;
        note = "default stdio://; stdio://|unix://[PATH]|\
                ws://IP:PORT|off" };
      { field = "stdio"; flag = "--stdio";
        kind = "bool"; hidden = false;
        note = "conflicts_with listen at clap level: both present \
                is a parse error, never a precedence choice" };
      { field = "remote_control"; flag = "--remote-control";
        kind = "bool"; hidden = true;
        note = "enable for this process without persistence" };
      { field = "managed_daemon"; flag = "--managed-daemon";
        kind = "bool"; hidden = true;
        note = "save loaded threads during managed shutdown" };
      { field = "plugin_mcp_launch"; flag = "(flatten PluginMcpLaunchArgs)";
        kind = "group"; hidden = false; note = "plugin MCP launch mode" };
      { field = "analytics_default_enabled";
        flag = "--analytics-default-enabled";
        kind = "bool"; hidden = false;
        note = "analytics off by default for app-server; VSCode \
                extension opts in; config.toml can still opt out" };
      { field = "auth"; flag = "(flatten WebsocketAuthArgs)";
        kind = "group"; hidden = false;
        note = "try_into_settings() validated only on the run path, \
                after transport selection" };
    ]

  type daemon_subcommand =
    | Bootstrap of { remote_control : bool }
    | Start
    | Restart
    | Update of { from_cli : bool; yes : bool }
    | Enable_remote_control
    | Disable_remote_control
    | Stop
    | Version
    | Pid_update_loop of {
        check_package_ownership : bool;
        restore_release : string option;
      }

  let daemon_subcommand_name = function
    | Bootstrap _ -> "bootstrap"
    | Start -> "start"
    | Restart -> "restart"
    | Update _ -> "update"
    | Enable_remote_control -> "enable-remote-control"
    | Disable_remote_control -> "disable-remote-control"
    | Stop -> "stop"
    | Version -> "version"
    | Pid_update_loop _ -> "pid-update-loop"

  (* clap constraints inside the daemon group: update --yes
     requires --from-cli (short -y); pid-update-loop and its
     flags are hidden; bootstrap --remote-control is the only
     bootstrap flag.  Proxy takes --sock SOCKET_PATH parsed by
     parse_socket_path into AbsolutePathBuf.  Generate commands
     take -o/--out DIR (required), generate-ts also -p/--prettier
     and --experimental, generate-json-schema --experimental,
     generate-internal-json-schema is hidden and has no
     experimental flag (always the stable internal set). *)
  let clap_constraints =
    [ "--stdio conflicts_with --listen";
      "daemon update --yes (-y) requires --from-cli";
      "generate-ts -o/--out required; -p/--prettier optional; \
       --experimental default false";
      "generate-json-schema -o/--out required; --experimental \
       default false";
      "generate-internal-json-schema hidden; -o/--out only";
      "proxy --sock parsed as AbsolutePathBuf";
      "--remote-control, --managed-daemon, pid-update-loop hidden" ]

  (* ---- driver guard order ---------------------------------------
     Exact sequence before the subcommand match.  Each guard's
     failure is an anyhow error out of main (exit 1 with the
     message), except clap parse errors (exit 2) which happen
     before this arm is reached. *)
  type guard = {
    step : int;
    condition : string;
    failure : string;
  }

  let guards =
    [
      { step = 1;
        condition = "destructure AppServerCommand; \
                     log_dir_requested = server_startup.\
                     log_dir_requested() captured before apply()";
        failure = "none (pure)" };
      { step = 2;
        condition = "strict_config = app_server_strict_config || \
                     root_strict_config";
        failure = "none (pure)" };
      { step = 3;
        condition = "subcommand.is_some() && server_startup != \
                     ServerStartupOptions::default()";
        failure =
          "server startup flags require a direct `codex \
           app-server` launch. For a managed daemon, set these \
           options in config.toml." };
      { step = 4;
        condition = "legacy_option_warnings = server_startup.\
                     apply(&mut root_config_overrides)";
        failure = "none; warnings carried into runtime_options" };
      { step = 5;
        condition = "reject_strict_config_for_app_server_\
                     subcommand(strict_config, subcommand)";
        failure = "strict-config rejected with any subcommand" };
      { step = 6;
        condition = "reject_remote_mode_for_app_server_subcommand\
                     (root_remote, root_remote_auth_token_env, \
                     subcommand)";
        failure = "root --remote rejected with any subcommand" };
      { step = 7;
        condition = "startup_config.print_startup_config || \
                     startup_config.startup_oauth";
        failure =
          "startup configuration modes cannot run a subcommand; \
           on success print_startup_config runs and main returns \
           Ok(None) without touching server_validation's error" };
      { step = 8;
        condition = "server_validation.map_err(anyhow::Error::msg)?";
        failure =
          "deferred server-flag validation error surfaces only \
           here, after startup-config modes have had their chance" };
    ]

  (* Pre-arm state the driver depends on: remote_control_disabled
     is taken from the environment exactly once earlier in main
     (take_remote_control_disabled_env removes the var), and
     server_validation was computed before dispatch.  Both are
     inputs to this arm, not recomputed inside it. *)
  let pre_arm_inputs =
    [ "remote_control_disabled: take_remote_control_disabled_env() \
       (env var consumed once, before dispatch)";
      "server_validation: Result computed pre-dispatch, error \
       deferred to guard step 8";
      "arg0_paths: resolved executable paths, cloned into \
       run_main_with_transport_options";
      "root_config_overrides: mutated in place by guard step 4";
      "root_remote / root_remote_auth_token_env: guard step 6" ]

  (* ---- run-server assembly -------------------------------------- *)
  type remote_control_startup_mode =
    | Enabled_ephemeral
    | Disabled_ephemeral
    | Resolve_persisted

  (* match (remote_control, remote_control_disabled): the flag
     wins over the env kill-switch; neither persists. *)
  let remote_control_mode ~flag ~env_disabled =
    match (flag, env_disabled) with
    | true, _ -> Enabled_ephemeral
    | false, true -> Disabled_ephemeral
    | false, false -> Resolve_persisted

  let remote_control_mode_name = function
    | Enabled_ephemeral -> "EnabledEphemeral"
    | Disabled_ephemeral -> "DisabledEphemeral"
    | Resolve_persisted -> "ResolvePersisted"

  (* transport selection: stdio flag short-circuits the listen
     value (which clap already guaranteed is the default when
     --stdio is present, by conflicts_with). *)
  let select_transport ~stdio ~listen = if stdio then "stdio://" else listen

  (* maintain_stderr_log runs only for managed_daemon over a unix
     socket, and its result is discarded (let _ =): a log failure
     never blocks daemon start. *)
  let maintain_stderr_log_applies ~managed_daemon ~transport_is_unix =
    managed_daemon && transport_is_unix

  let runtime_options_fields =
    [ "log_dir_requested (guard step 1)";
      "legacy_option_warnings (guard step 4)";
      "cloud_skills_snapshot";
      "code_mode_host_transport = code_mode_host.into()";
      "managed_daemon";
      "plugin_mcp_launch";
      "remote_control_startup_mode (match above)";
      "..Default::default() for the remaining fields" ]

  let run_main_call =
    [ "run_main_with_transport_options(arg0_paths.clone(), \
       root_config_overrides, LoaderOverrides::default(), \
       strict_config, analytics_default_enabled, transport, \
       SessionSource::VSCode, auth_settings, runtime_options)";
      "auth.try_into_settings()? runs before the call, after \
       transport selection and stderr-log maintenance";
      "SessionSource is hard-coded VSCode for the CLI entry, \
       independent of the connecting client" ]

  (* Exit mapping: Forced -> process::exit(0) immediately
     (runtime teardown can wait forever for blocked rollout
     I/O); Graceful -> fall through to Ok(None), normal exit 0.
     Errors anywhere in the arm propagate as anyhow -> exit 1. *)
  type driver_exit = Exit_zero_forced | Exit_zero_graceful | Exit_error

  let exit_of_run_main = function
    | `Forced -> Exit_zero_forced
    | `Graceful -> Exit_zero_graceful
    | `Error _ -> Exit_error

  let exit_code = function
    | Exit_zero_forced | Exit_zero_graceful -> 0
    | Exit_error -> 1

  (* ---- daemon subcommand bodies --------------------------------- *)
  (* start/restart feature-override extraction: root config
     overrides -> CLI overrides layer -> features table ->
     BTreeMap (sorted by name) -> per-feature boolean.  Alias
     precedence: imagegenext is skipped when image_generation is
     also present (Features::apply_map parity).  A table value
     reads its toggle field (feature_toggle_field(name)); a
     missing toggle field skips the entry silently; an unknown
     feature key or non-bool enablement is a hard error naming
     the action. *)
  type feature_value =
    | Bool of bool
    | Table of (string * feature_value) list
    | Other

  let feature_error_unknown ~action name =
    Printf.sprintf
      "daemon %s requires a boolean feature toggle: %s" action name

  let feature_error_not_bool ~action name =
    Printf.sprintf
      "daemon %s requires a boolean enablement for features.%s"
      action name

  (* [known] resolves a feature key to its canonical key and
     toggle field name; None = unknown feature. *)
  let extract_feature_overrides ~action ~known features =
    let names = List.map fst features in
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | (name, value) :: rest ->
          if name = "imagegenext" && List.mem "image_generation" names
          then go acc rest
          else
            let value =
              match value with
              | Table fields -> (
                  match known name with
                  | Some (_, toggle) -> List.assoc_opt toggle fields
                  | None -> Some value)
              | _ -> Some value
            in
            (match value with
             | None -> go acc rest (* missing toggle field: skip *)
             | Some v -> (
                 match known name with
                 | None -> Error (feature_error_unknown ~action name)
                 | Some (canonical, _) -> (
                     match v with
                     | Bool enabled -> go ((canonical, enabled) :: acc) rest
                     | _ -> Error (feature_error_not_bool ~action name))))
    in
    go [] features

  type daemon_plan = {
    subcommand : string;
    steps : string list;
    prints_json : bool;
  }

  let daemon_plans =
    [
      { subcommand = "bootstrap";
        steps =
          [ "codex_app_server_daemon::bootstrap({remote_control_\
             enabled})";
            "println! serde_json::to_string(&output) (compact, \
             one line)" ];
        prints_json = true };
      { subcommand = "start|restart";
        steps =
          [ "parse root config overrides (error -> anyhow msg)";
            "build_cli_overrides_layer; take features table";
            "extract_feature_overrides (alias precedence above)";
            "LifecycleCommand::Start|Restart { feature_overrides }";
            "print_app_server_daemon_output(command)" ];
        prints_json = true };
      { subcommand = "update --from-cli";
        steps =
          [ "update_from_cli(confirm closure: daemon_install::\
             confirm_install(request, yes))";
            "daemon_telemetry::record_command(kind=\"this_cli\") \
             recorded whether or not update succeeded";
            "result? propagated after telemetry";
            "Some(output) -> println! compact JSON; None -> silent" ];
        prints_json = true };
      { subcommand = "enable-remote-control|disable-remote-control";
        steps =
          [ "print_app_server_remote_control_output(Enabled|\
             Disabled)" ];
        prints_json = true };
      { subcommand = "stop|version";
        steps =
          [ "print_app_server_daemon_output(LifecycleCommand::\
             Stop|Version)" ];
        prints_json = true };
      { subcommand = "pid-update-loop --check-package-ownership";
        steps =
          [ "return Ok(None) immediately: presence of the flag in \
             clap is the support probe, no updater started, no \
             config loaded" ];
        prints_json = false };
      { subcommand = "update (no --from-cli) | pid-update-loop";
        steps =
          [ "parse root config overrides; ConfigBuilder::default()\
             .cli_overrides(..).build() (error kept as value)";
            "updater_http_client_factory(config)? -- config error \
             surfaces here, not at build";
            "update: daemon::update(factory).map(Some), telemetry \
             kind=\"public_stable\", then result?, print if Some";
            "pid-update-loop: run_pid_update_loop(factory, \
             restore_release) -- never returns under normal \
             operation" ];
        prints_json = true };
    ]

  (* Match-arm order matters: pid-update-loop with
     check_package_ownership is matched before the combined
     update/pid-update-loop arm, and update --from-cli before
     both; the combined arm re-matches the subcommand inside to
     pick update vs loop, with unreachable!() on the else. *)
  let daemon_match_order =
    [ "Bootstrap"; "Start|Restart"; "Update{from_cli:true}";
      "EnableRemoteControl"; "DisableRemoteControl"; "Stop";
      "Version"; "PidUpdateLoop{check_package_ownership:true}";
      "Update{from_cli:false} | PidUpdateLoop{check:false}" ]

  (* ---- proxy / generate bodies ---------------------------------- *)
  let proxy_plan =
    [ "socket_path = --sock value, else \
       app_server_control_socket_path(find_codex_home()?)";
      "app_server_proxy::run(socket_path): byte relay stdio <-> \
       unix socket, half-close propagates (round 11)";
      "no config load, no auth settings, no runtime options" ]

  let generate_plans =
    [ ("generate-ts",
       [ "GenerateTsOptions { experimental_api, ..Default::\
          default() } -- indices on, headers ensured, prettier on";
         "generate_ts_with_options(out_dir, prettier.as_deref(), \
          options)" ]);
      ("generate-json-schema",
       [ "generate_json_with_experimental(out_dir, experimental)" ]);
      ("generate-internal-json-schema",
       [ "generate_internal_json_schema(out_dir) -- always stable \
          set, no experimental switch exists" ]) ]

  (* ---- occx wiring deltas, pinned to upstream steps -------------
     Round 11 recorded 6 deltas; each is pinned here to the exact
     driver step it diverges from so the integrator fix is a
     local edit, not a redesign.  This round edits no root file. *)
  type wiring_delta = {
    delta : string;
    upstream_step : string;
    occx_today : string;
    fix : string;
  }

  let wiring_deltas =
    [
      { delta = "stdio/listen precedence";
        upstream_step = "clap conflicts_with + select_transport";
        occx_today = "bin/main picks listen over stdio silently";
        fix = "reject both-present as parse error (exit 2), else \
               stdio flag wins" };
      { delta = "guard order";
        upstream_step = "guards steps 3-8 before subcommand match";
        occx_today = "subcommand dispatch precedes startup-flag \
                      and strict-config guards";
        fix = "hoist guards in table order; defer \
               server_validation error to step 8" };
      { delta = "startup-config modes";
        upstream_step = "guard step 7: print/oauth before \
                         server_validation, Ok(None) return";
        occx_today = "no print_startup_config arm";
        fix = "add arm ahead of validation surfacing" };
      { delta = "runtime options assembly";
        upstream_step = "runtime_options_fields + SessionSource::\
                         VSCode + auth.try_into_settings order";
        occx_today = "entry_options built ad hoc in bin/main";
        fix = "assemble in field order; validate auth after \
               transport selection" };
      { delta = "remote-control mode";
        upstream_step = "remote_control_mode flag-over-env match";
        occx_today = "env kill-switch read at server start";
        fix = "take env once pre-dispatch; flag wins" };
      { delta = "forced exit";
        upstream_step = "AppServerExit::Forced -> process::exit(0)";
        occx_today = "graceful return path for both exits";
        fix = "exit(0) immediately on Forced, skipping teardown" };
      { delta = "daemon feature overrides";
        upstream_step = "extract_feature_overrides alias precedence";
        occx_today = "daemon start/restart not wired";
        fix = "port extraction verbatim incl. imagegenext skip \
               and silent missing-toggle skip" };
      { delta = "update telemetry";
        upstream_step = "record_command before result? in both \
                         update arms, kinds this_cli/public_stable";
        occx_today = "no telemetry hook";
        fix = "record on failure too; kind by arm" };
    ]

  let driver_complete =
    List.length guards = 8 && List.length daemon_plans = 7
    && List.length wiring_deltas >= 8
    && remote_control_mode ~flag:true ~env_disabled:true
       = Enabled_ephemeral
end

(* ================================================================= *)
(* Precomputed: comparison semantics of the committed schema         *)
(* archives.  app-server-protocol/src/precomputed_exports.rs whole:  *)
(* two include_bytes! zstd archives, each a JSON object of three     *)
(* BTreeMap<String,String> (typescript / json_schema /               *)
(* internal_json_schema).  Counts measured from the committed        *)
(* archives at 52baeae during transcription; compare/write rules     *)
(* are pure functions over association lists.                        *)
(* ================================================================= *)

module Precomputed = struct
  let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"

  let stable_archive =
    "schema/precomputed/app-server-exports-stable.json.zst"

  let experimental_archive =
    "schema/precomputed/app-server-exports-experimental.json.zst"

  (* Archive byte sizes on disk (compressed) and decoded content
     totals (sum of map value lengths). *)
  let stable_compressed_bytes = 186_613
  let experimental_compressed_bytes = 201_075
  let stable_content_bytes = 5_307_915
  let experimental_content_bytes = 6_221_767

  type export_set = Stable | Experimental

  type set_counts = {
    typescript : int;
    json_schema : int;
    internal_json_schema : int;
    ts_with_header : int;
    ts_index_files : int;
    json_with_trailing_newline : int;
  }

  let counts = function
    | Stable ->
        { typescript = 851; json_schema = 335;
          internal_json_schema = 1; ts_with_header = 851;
          ts_index_files = 2; json_with_trailing_newline = 0 }
    | Experimental ->
        { typescript = 1041; json_schema = 501;
          internal_json_schema = 0; ts_with_header = 1041;
          ts_index_files = 2; json_with_trailing_newline = 0 }

  (* Precision corners in the measured data:
     - every typescript entry in both sets carries the generated
       header (851/851, 1041/1041), so ensure_headers=false
       strips exactly one header from every non-index file;
     - exactly 2 index.ts files per set (index.ts, v2/index.ts),
       and index files keep their header even when
       ensure_headers=false (is_index forces archived contents);
     - no json_schema entry ends with a newline (0/335, 0/501):
       written schema files have no trailing newline;
     - experimental internal_json_schema is EMPTY while stable
       holds the single RolloutLine.json -- which is why
       generate_internal_json_schema hard-codes the stable set;
     - keys are BTreeMap-ordered (byte-lexicographic) in both
       archives, so write order is deterministic and diffs are
       stable; first typescript key AbsolutePathBuf.ts, last
       v2/index.ts; first json key ApplyPatchApprovalParams.json,
       last v2/WindowsWorldWritableWarningNotification.json. *)
  let first_ts_key = "AbsolutePathBuf.ts"
  let last_ts_key = "v2/index.ts"
  let first_json_key = "ApplyPatchApprovalParams.json"
  let last_json_key = "v2/WindowsWorldWritableWarningNotification.json"
  let internal_only_key = "RolloutLine.json"

  (* Stable vs experimental diff, measured: typescript +191
     experimental-only, 1 stable-only (v2/ThreadTurnsListTurn.ts,
     replaced by the experimental turn shape), 32 changed, 818
     identical; json_schema +166 experimental-only, 0
     stable-only, 35 changed, 300 identical; internal 1
     stable-only.  Experimental is therefore NOT a superset:
     one typescript file disappears. *)
  type diff_counts = {
    only_stable : int;
    only_experimental : int;
    changed : int;
    identical : int;
  }

  let typescript_diff =
    { only_stable = 1; only_experimental = 191; changed = 32;
      identical = 818 }

  let json_schema_diff =
    { only_stable = 0; only_experimental = 166; changed = 35;
      identical = 300 }

  let internal_diff =
    { only_stable = 1; only_experimental = 0; changed = 0;
      identical = 0 }

  let stable_only_ts = [ "v2/ThreadTurnsListTurn.ts" ]

  (* Committed tree parity: schema/typescript holds 851 files and
     schema/json 335 -- exactly the stable counts, i.e. the
     committed tree is the stable set written out, and the
     experimental set exists only inside its archive. *)
  let committed_typescript_files = 851
  let committed_json_files = 335

  (* ---- load path ------------------------------------------------ *)
  type load_step =
    | Select_archive of export_set
    | Zstd_decode_all
    | Json_decode_maps

  let load_plan experimental_api =
    [ Select_archive (if experimental_api then Experimental else Stable);
      Zstd_decode_all; Json_decode_maps ]

  let load_error_contexts =
    [ "decompress precomputed app-server protocol exports";
      "decode precomputed app-server protocol exports" ]

  (* Entry-point selection: generate_types = ts then json (both
     stable, default options); generate_ts default options;
     generate_json stable; generate_json_with_experimental by
     flag; generate_internal_json_schema always stable. *)
  type generate_entry =
    | Generate_types
    | Generate_ts
    | Generate_ts_with_options
    | Generate_json
    | Generate_json_with_experimental
    | Generate_internal_json_schema

  let entry_sets = function
    | Generate_types -> [ ("typescript", Stable); ("json_schema", Stable) ]
    | Generate_ts -> [ ("typescript", Stable) ]
    | Generate_ts_with_options -> [ ("typescript", Stable) ]
    | Generate_json -> [ ("json_schema", Stable) ]
    | Generate_json_with_experimental ->
        (* flag selects the set at call time; see load_plan *)
        [ ("json_schema", Stable); ("json_schema", Experimental) ]
    | Generate_internal_json_schema ->
        [ ("internal_json_schema", Stable) ]

  (* GenerateTsOptions default: indices true, headers true,
     prettier true, experimental false. *)
  type ts_options = {
    generate_indices : bool;
    ensure_headers : bool;
    run_prettier : bool;
    experimental_api : bool;
  }

  let default_ts_options =
    { generate_indices = true; ensure_headers = true;
      run_prettier = true; experimental_api = false }

  (* ---- write semantics ------------------------------------------ *)
  (* validated_relative_path: empty path or any component that is
     not Normal (RootDir, CurDir, ParentDir, Prefix) is rejected
     with "invalid precomputed export path: {path}".  Note a
     leading "./" is CurDir and rejected; "a//b" collapses to
     Normal components in Rust Path and passes; a trailing slash
     is ignored by components(). *)
  let path_components path =
    split_on_char '/' path |> List.filter (fun c -> c <> "")

  let validated_relative_path path =
    if path = "" then
      Error (Printf.sprintf "invalid precomputed export path: %s" path)
    else if starts_with "/" path then
      Error (Printf.sprintf "invalid precomputed export path: %s" path)
    else
      let comps = split_on_char '/' path in
      if
        List.exists
          (fun c -> c = "." || c = "..")
          comps
      then
        Error
          (Printf.sprintf "invalid precomputed export path: %s" path)
      else Ok (path_components path)

  let is_index_ts path =
    match List.rev (split_on_char '/' path) with
    | "index.ts" :: _ -> true
    | _ -> false

  (* write_typescript_exports per entry, in BTreeMap order:
     index files skipped when generate_indices=false; contents
     are the archived bytes verbatim when ensure_headers or
     is_index, else header-stripped if present (strip_prefix
     fallback keeps contents unchanged when absent). *)
  type ts_write_decision = Skip_index | Write_verbatim | Write_stripped

  let ts_write_decision options path =
    let index = is_index_ts path in
    if index && not options.generate_indices then Skip_index
    else if options.ensure_headers || index then Write_verbatim
    else Write_stripped

  let strip_generated_header contents =
    if starts_with generated_ts_header contents then
      String.sub contents
        (String.length generated_ts_header)
        (String.length contents - String.length generated_ts_header)
    else contents

  (* write_export: validate, join under out_dir, create_dir_all
     parent (context "Failed to create {parent}"), fs::write
     (context "Failed to write {path}"); a path with no parent
     is the unreachable context "precomputed export path should
     have a parent".  Writes are not atomic and not fsynced:
     a crash mid-generate leaves a partial tree, and re-running
     overwrites in place.  Existing extra files in out_dir are
     never deleted -- generate is additive only. *)
  let write_error_contexts =
    [ "precomputed export path should have a parent";
      "Failed to create {parent}"; "Failed to write {path}";
      "Failed to read {path}" ]

  let write_is_atomic = false
  let write_deletes_extras = false

  (* Prettier step: only when run_prettier && prettier path given
     && at least one ts file written.  Invocation:
     prettier --write --log-level warn <files...>; spawn failure
     context "Failed to invoke Prettier at {bin}", non-zero exit
     bails "Prettier failed with status {status}".  The CLI
     generate-ts passes prettier only when -p is given, so the
     default CLI run never invokes it despite run_prettier=true
     in the options default. *)
  let prettier_args = [ "--write"; "--log-level"; "warn" ]

  let prettier_runs options ~prettier_given ~files_written =
    options.run_prettier && prettier_given && files_written > 0

  let prettier_error_contexts =
    [ "Failed to invoke Prettier at {bin}";
      "Prettier failed with status {status}" ]

  (* trim_trailing_whitespace_in_ts_files runs after prettier,
     over exactly the written files: read_to_string, trim
     trailing space/tab per line (split_inclusive('\n') keeps
     line endings; a final line without newline is trimmed
     without gaining one; '\r' is NOT trimmed), rewrite only
     when changed. *)
  let trim_trailing_line_whitespace content =
    let trim_end s =
      let rec go i =
        if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t') then
          go (i - 1)
        else String.sub s 0 i
      in
      go (String.length s)
    in
    let buf = Buffer.create (String.length content) in
    let rec lines start i =
      if i = String.length content then begin
        if start < i then
          Buffer.add_string buf
            (trim_end (String.sub content start (i - start)))
      end
      else if content.[i] = '\n' then begin
        Buffer.add_string buf
          (trim_end (String.sub content start (i - start)));
        Buffer.add_char buf '\n';
        lines (i + 1) (i + 1)
      end
      else lines start (i + 1)
    in
    lines 0 0;
    Buffer.contents buf

  (* ---- comparison semantics -------------------------------------
     The differential check the integrator runs post-transcription:
     decode both archives, classify every key.  Comparison is
     byte equality of contents; there is no normalization, no
     JSON canonicalization, no line-ending folding anywhere in
     the upstream path -- the archives are the golden bytes. *)
  type key_class =
    | Only_in_stable
    | Only_in_experimental
    | Changed
    | Identical

  let classify stable experimental =
    let keys =
      List.sort_uniq String.compare
        (List.map fst stable @ List.map fst experimental)
    in
    List.map
      (fun k ->
        ( k,
          match (List.assoc_opt k stable, List.assoc_opt k experimental) with
          | Some _, None -> Only_in_stable
          | None, Some _ -> Only_in_experimental
          | Some a, Some b -> if a = b then Identical else Changed
          | None, None -> Identical ))
      keys

  let summarize classified =
    List.fold_left
      (fun acc (_, cls) ->
        match cls with
        | Only_in_stable ->
            { acc with only_stable = acc.only_stable + 1 }
        | Only_in_experimental ->
            { acc with only_experimental = acc.only_experimental + 1 }
        | Changed -> { acc with changed = acc.changed + 1 }
        | Identical -> { acc with identical = acc.identical + 1 })
      { only_stable = 0; only_experimental = 0; changed = 0;
        identical = 0 }
      classified

  (* Upstream tests (precomputed_exports_tests.rs) as semantics:
     1. precomputed_exports_are_written_to_disk: generate ts
        (default options, no prettier), json stable, internal
        into a tempdir; collect_export_files_recursive of each
        tree must equal the decoded maps exactly -- the write
        path is lossless and additive-extras are the only way
        disk and archive diverge.
     2. typescript_export_options_preserve_generator_behavior:
        generate_indices=false + ensure_headers=false -> no
        index.ts anywhere in the tree and no file starts with
        the generated header.  (Both hold on the measured data:
        2 index files skipped, header stripped from all 849
        remaining.) *)
  let upstream_tests =
    [ "precomputed_exports_are_written_to_disk";
      "typescript_export_options_preserve_generator_behavior" ]

  let no_indices_no_headers_file_count =
    (counts Stable).typescript - (counts Stable).ts_index_files
  (* 849 *)

  let precomputed_complete =
    (counts Stable).typescript = committed_typescript_files
    && (counts Stable).json_schema = committed_json_files
    && typescript_diff.only_stable
       + typescript_diff.changed + typescript_diff.identical
       = (counts Stable).typescript
    && json_schema_diff.only_experimental + json_schema_diff.changed
       + json_schema_diff.identical
       = (counts Experimental).json_schema
    && trim_trailing_line_whitespace "a  \n b\t\nc " = "a\n b\nc"
end

(* ================================================================= *)
(* Goldens_deep: crate golden semantics.  Round 11 registered the    *)
(* inventory; this round transcribes what each golden pins, the      *)
(* insta file format / naming / compare rules, and the per-crate     *)
(* test surface the goldens sit in.  Registration only: no golden    *)
(* is executed and no snapshot is regenerated (hard rule).           *)
(* ================================================================= *)

module Goldens_deep = struct
  let insta_version = "1.46.3" (* workspace Cargo.toml *)

  (* Per-crate surface at 52baeae (measured): .rs files, total
     lines, files containing #[test]/#[tokio::test], .snap count.
     Only app-server and codex-mcp depend on insta among the
     appserver crates; the other six have zero snapshots and
     assert inline. *)
  type crate_row = {
    crate_name : string;
    rs_files : int;
    rs_lines : int;
    test_files : int;
    snapshots : int;
    insta_dependency : bool;
  }

  let crates =
    [
      { crate_name = "app-server"; rs_files = 436; rs_lines = 243_372;
        test_files = 238; snapshots = 5; insta_dependency = true };
      { crate_name = "app-server-protocol"; rs_files = 98;
        rs_lines = 43_925; test_files = 26; snapshots = 0;
        insta_dependency = false };
      { crate_name = "app-server-transport"; rs_files = 37;
        rs_lines = 19_692; test_files = 20; snapshots = 0;
        insta_dependency = false };
      { crate_name = "app-server-daemon"; rs_files = 37;
        rs_lines = 13_379; test_files = 15; snapshots = 0;
        insta_dependency = false };
      { crate_name = "app-server-client"; rs_files = 36;
        rs_lines = 14_468; test_files = 18; snapshots = 0;
        insta_dependency = false };
      { crate_name = "app-server-test-client"; rs_files = 9;
        rs_lines = 3_939; test_files = 2; snapshots = 0;
        insta_dependency = false };
      { crate_name = "codex-mcp"; rs_files = 73; rs_lines = 36_538;
        test_files = 29; snapshots = 1; insta_dependency = true };
      { crate_name = "feedback"; rs_files = 16; rs_lines = 4_290;
        test_files = 9; snapshots = 0; insta_dependency = false };
    ]

  let total_snapshots =
    List.fold_left (fun acc c -> acc + c.snapshots) 0 crates
  (* 6 *)

  type golden = {
    file : string;
    lines : int;
    source : string; (* insta header source: field *)
    expression : string; (* insta header expression: field, unescaped *)
    pins : string; (* the behaviour the body freezes *)
    redactions : string list;
    contract_class : string;
  }

  let goldens =
    [
      { file =
          "app-server/tests/suite/v2/snapshots/all__suite__v2__\
           guardian_v2__v3_sync__recorded_v3_review_request_history.snap";
        lines = 185;
        source = "app-server/tests/suite/v2/guardian_v3_sync_tests.rs";
        expression =
          "context_snapshot::format_context_snapshot(\"Review two \
           recorded release commands on the same thread without \
           executing either.\", &entries, &ContextSnapshotOptions::\
           default().rewrite_known_segments())";
        pins =
          "guardian v3 sync review request history rendering: \
           recorded commands reviewed without execution, known \
           segments rewritten by the context-snapshot formatter";
        redactions = [ "known-segment rewrite (ids/paths normalized)" ];
        contract_class = "CONTRACT s7 golden: context snapshot" };
      { file =
          "app-server/tests/suite/v2/snapshots/all__suite__v2__\
           thread_resume__account_tests__thread_resume_account_mismatch.snap";
        lines = 8;
        source = "app-server/tests/suite/v2/thread_resume_account_tests.rs";
        expression = "serde_json::to_string_pretty(&error.error)?";
        pins =
          "thread/resume account mismatch error body exactly: \
           code -32600, message \"This thread was created with a \
           different ChatGPT account or workspace. Sign in with \
           the original account to resume it.\"";
        redactions = [];
        contract_class = "CONTRACT s7 golden: error body" };
      { file =
          "app-server/tests/suite/v2/snapshots/all__suite__v2__\
           thread_resume__model_written_goal_as_untrusted_tool_output.snap";
        lines = 10;
        source = "app-server/tests/suite/v2/thread_resume.rs";
        expression = "serde_json::to_string_pretty(&wire_item)?";
        pins =
          "model-written goal replayed as untrusted tool output: \
           function_call_output name goal_objective namespace \
           agent, output text verbatim, sorted JSON keys";
        redactions = [];
        contract_class = "CONTRACT s7 golden: wire item" };
      { file =
          "app-server/tests/suite/v2/snapshots/all__suite__v2__\
           thread_sample__sample_compacted_parent_with_pending_tool_call.snap";
        lines = 74;
        source = "app-server/tests/suite/v2/thread_sample.rs";
        expression =
          "context_snapshot::format_context_snapshot(\"A child \
           samples a compacted parent while a tool call is \
           pending. The parent then receives the real tool \
           result.\", &entries, &ContextSnapshotOptions::default().\
           rewrite_known_segments())";
        pins =
          "thread/sample of a compacted parent with a pending \
           tool call: sampled context shape before the real tool \
           result lands on the parent";
        redactions = [ "known-segment rewrite" ];
        contract_class = "CONTRACT s7 golden: context snapshot" };
      { file =
          "app-server/tests/suite/v2/snapshots/all__suite__v2__\
           thread_sample__sample_inherits_parent_context.snap";
        lines = 205;
        source = "app-server/tests/suite/v2/thread_sample.rs";
        expression =
          "context_snapshot::format_request_history_snapshot(\"A \
           parent uses high effort with custom instructions, \
           client tools, permission tools, and priority service. \
           A medium-effort sample, prediction fork, and subsequent \
           parent turn preserve the same request context and high \
           request-effort baseline.\", &requests, \
           &ContextSnapshotOptions::default().\
           include_request_settings())";
        pins =
          "sample/prediction-fork request-context inheritance: \
           medium-effort sample keeps the parent's high \
           request-effort baseline, custom instructions, client \
           and permission tools, priority service tier";
        redactions = [ "request settings included, ids normalized" ];
        contract_class = "CONTRACT s7 golden: request history" };
      { file =
          "codex-mcp/src/snapshots/codex_mcp__connection_manager__\
           tests__mcp_init_error_display_quotes_server_names.snap";
        lines = 19;
        source = "codex-mcp/src/connection_manager_tests.rs";
        expression = "displays.join(\"\\n\\n\")";
        pins =
          "MCP init error display quoting: server names with \
           scope/dot (npm:@scope/package.name, server.name) are \
           quoted in the [mcp_servers.\"...\"] config hint; \
           timeout wording \"timed out after 30 seconds\" with \
           startup_timeout_sec hint, GitHub OAuth/PAT hint with \
           bearer_token_env_var = CODEX_GITHUB_PERSONAL_ACCESS_TOKEN";
        redactions = [ "startup_timeout_sec = XX (value redacted)" ];
        contract_class = "CONTRACT s7 golden: error display" };
    ]

  let golden_total_lines =
    List.fold_left (fun acc g -> acc + g.lines) 0 goldens
  (* 501 *)

  (* ---- insta file format ----------------------------------------
     ---\n source: <path>\n expression: "<rust expr, escaped>"\n
     ---\n <body>.  The expression is a quoted string with Rust
     escaping; multi-line expressions are folded into the header
     with literal \n escapes.  Body is the exact Display/pretty
     output; comparison is byte equality after insta's trailing-
     newline normalization (a single trailing newline is not
     significant).  Inline snapshots (assert_snapshot!(x, @"..."))
     exist in thread_sample.rs and are not files. *)
  type snap_header = { source : string; expression : string }

  let parse_header text =
    let lines = split_on_char '\n' text in
    match lines with
    | "---" :: rest -> (
        let rec take acc = function
          | "---" :: body -> Some (List.rev acc, body)
          | line :: rest -> take (line :: acc) rest
          | [] -> None
        in
        match take [] rest with
        | Some (header_lines, _body) ->
            let field name =
              List.find_map
                (fun line ->
                  if starts_with (name ^ ": ") line then
                    Some
                      (String.sub line (String.length name + 2)
                         (String.length line - String.length name - 2))
                  else None)
                header_lines
            in
            (match (field "source", field "expression") with
             | Some source, Some expression ->
                 Some { source; expression }
             | _ -> None)
        | None -> None)
    | _ -> None

  (* Naming rule: <crate/module path with __ separators>__<test
     module path>__<snapshot name>.snap, under snapshots/ beside
     the test file (suite tests: tests/suite/v2/snapshots/, unit
     tests: src/snapshots/).  The all__suite__v2__ prefix is the
     integration-test binary name (all) plus module path. *)
  let snapshot_name_parts file =
    let base =
      match List.rev (split_on_char '/' file) with
      | name :: _ -> name
      | [] -> file
    in
    let base =
      if ends_with ".snap" base then
        String.sub base 0 (String.length base - 5)
      else base
    in
    let rec split_double s =
      if contains_sub s "__" then
        let i =
          let rec find i =
            if String.sub s i 2 = "__" then i else find (i + 1)
          in
          find 0
        in
        String.sub s 0 i
        :: split_double
             (String.sub s (i + 2) (String.length s - i - 2))
      else [ s ]
    in
    split_double base

  (* Compare semantics: exact body bytes modulo one trailing
     newline; header source/expression must match the call site
     or insta rewrites the header on accept.  Redactions (XX,
     known-segment rewrites) are applied by the test before
     assert_snapshot!, never by insta itself -- the .snap body
     already contains XX.  Update path is INSTA_UPDATE / cargo
     insta accept, a post-transcription activity. *)
  let normalize_body body =
    if ends_with "\n" body then
      String.sub body 0 (String.length body - 1)
    else body

  let bodies_equal a b = normalize_body a = normalize_body b

  let update_mechanism =
    "INSTA_UPDATE=always / cargo insta accept (post-transcription; \
     never during the transcription rounds)"

  (* Schema goldens are the other golden family: 335 committed
     stable json documents + 851 committed typescript files =
     the stable precomputed set written out (Precomputed module);
     the experimental set (501 json / 1041 ts) is archive-only.
     Suite layout: app-server/tests/suite/v2 is the integration
     suite binary `all`; unit tests live beside sources as
     *_tests.rs. *)
  let schema_golden_files =
    Precomputed.committed_json_files
    + Precomputed.committed_typescript_files
  (* 1186 *)

  let goldens_complete =
    total_snapshots = 6 && golden_total_lines = 501
    && List.length goldens = 6
    && bodies_equal "x\n" "x"
    && snapshot_name_parts
         "codex_mcp__connection_manager__tests__mcp_init_error_\
          display_quotes_server_names.snap"
       = [ "codex_mcp"; "connection_manager"; "tests";
           "mcp_init_error_display_quotes_server_names" ]
end

(* ================================================================= *)
(* Flow_registry: the four named live flows, registration deepened.   *)
(* Rounds 10-11 transcribed decisions and effect folds; here each     *)
(* flow is registered with its canonical trace, the invariants a     *)
(* differential run must check, and its verification class.  All     *)
(* verification is deferred past the hard rule; nothing runs.        *)
(* ================================================================= *)

module Flow_registry = struct
  type flow = {
    name : string;
    upstream : string list;
    occx : string list;
    canonical_trace : string list;
    invariants : string list;
    deferred_verification : string;
  }

  let flows =
    [
      { name = "stdio handshake";
        upstream =
          [ "app-server-transport/src/transport/stdio.rs";
            "app-server-transport/src/transport/mod.rs";
            "app-server/src/message_processor.rs";
            "app-server/src/request_processors/initialize_processor.rs" ];
        occx =
          [ "Codex_appserver_stdio_turn_mcp_execution.Stdio_handshake";
            "Codex_appserver_stdio_turn_mcp_feedback_effects.Stdio_effects";
            "Codex_appserver_task_topology_root_driver.Interpreter" ];
        canonical_trace =
          [ "register signal handlers before opening stdio";
            "spawn stdin reader thread (buffer-1 forward)";
            "spawn stdout writer thread (buffer-1, 64KiB file buffer)";
            "open stdio connection, emit ConnectionOpened";
            "read initialize request line; sniff client name once";
            "deserialize params (Already check after deserialize)";
            "validate headers; commit session";
            "send initialize response (userAgent/codexHome/platform)";
            "accept initialized notification; enable startup warnings";
            "serve requests until EOF/SIGTERM";
            "arm 45s watchdog on EOF/SIGTERM; drain; exit 0 clean, \
             exit 1 on watchdog expiry" ];
        invariants =
          [ "at most one frame in flight per direction (buffer-1)";
            "initialize sniffed exactly once; second initialize \
             is Already, checked after deserialize";
            "overload -32001 only for requests; responses wait";
            "serialize failure -> -32603 replacement for responses, \
             silent drop for notifications";
            "FsReadFileBytes bypasses complete-frame serialization";
            "watchdog is Once-armed and independent of runtime \
             blockage" ];
        deferred_verification =
          "spawn occx app-server --stdio, drive initialize/\
           initialized/model-list over pipes, diff frames against \
           upstream binary capture" };
      { name = "mock turn";
        upstream =
          [ "app-server/src/bespoke_event_handling.rs";
            "app-server/src/request_processors/thread_processor.rs";
            "app-server/src/request_processors/turn_processor.rs" ];
        occx =
          [ "Codex_server.mock_core_hook";
            "Codex_appserver_stdio_turn_mcp_feedback_effects.Mock_turn";
            "Codex_thread_store" ];
        canonical_trace =
          [ "thread/start -> thread/started";
            "turn/start submits Op before turn/started is emitted";
            "turn/started";
            "userMessage item/started + item/completed";
            "mock hook echoes input (occx-only, not upstream)";
            "agentMessage item/started";
            "item/agentMessage/delta";
            "item/completed; private/raw response items cleared";
            "rollout persisted before turn/completed";
            "turn/completed (completed); interrupt -> aborted; \
             late terminal preserves finishes_latest_turn" ];
        invariants =
          [ "mock hook is an integrator smoke hook, explicitly not \
             upstream behaviour";
            "already-active turn and unknown thread rejected before \
             submission";
            "notification order is the upstream bespoke order, \
             independent of hook internals";
            "hook error -> error notification + turn/completed \
             (failed); all-empty result leaves turn inProgress" ];
        deferred_verification =
          "thread/start + turn/start against mock hook over stdio, \
           diff notification sequence against registered trace" };
      { name = "MCP connect";
        upstream =
          [ "codex-mcp/src/connection_manager.rs";
            "codex-mcp/src/rmcp_client.rs";
            "app-server/src/request_processors/mcp_processor.rs" ];
        occx =
          [ "Codex_mcp_client"; "Codex_mcp";
            "Codex_appserver_stdio_turn_mcp_execution.Mcp_connect";
            "Codex_appserver_stdio_turn_mcp_feedback_effects.Mcp_connect" ];
        canonical_trace =
          [ "collect enabled servers; required sorted first";
            "resolve registration names; retain elicitation router \
             for EMA";
            "spawn stdio child (inherited env + overrides) or \
             streamable-HTTP client";
            "initialize (protocol 2025-06-18) within startup timeout";
            "notifications/initialized";
            "tools/list paginated (100 pages / 2048 items / 64KiB \
             cursor / repeated-cursor error)";
            "publish catalog; required gate opens or blocks";
            "tools/call gated by approval mode";
            "shutdown vs shutdown-shared ordering on teardown" ];
        invariants =
          [ "disabled servers registered notStarted, never spawned";
            "required-server failure is fatal at session build";
            "startup timeout default 30s, tool timeout default 120s";
            "init error display quotes scoped/dotted server names \
             (golden) and redacts the timeout value as XX";
            "retry-failed-HTTP servers skipped/bumped, read-only \
             filter applied before registration" ];
        deferred_verification =
          "connect against a real local MCP server config, diff \
           initialize/tools-list frames and catalog shape" };
      { name = "feedback archive";
        upstream =
          [ "feedback/src/archive.rs"; "feedback/src/rollout_archive.rs";
            "feedback/src/upload.rs"; "feedback/src/report_upload.rs";
            "app-server/src/request_processors/feedback_processor.rs" ];
        occx =
          [ "Codex_feedback_archive"; "Codex_appserver_stdio_turn_mcp_execution.Feedback_exec";
            "Codex_appserver_stdio_turn_mcp_feedback_effects.Feedback_fx" ];
        canonical_trace =
          [ "validate classification/thread id; save path absolute";
            "acquire 1 of 3 concurrency permits (held to the end)";
            "collect logs -> extra -> diagnostics -> paths, \
             first-wins dedupe";
            "write report.json";
            "write attachments/NNNN/basename under byte budget, \
             128-attachment cap";
            "write manifest.json last";
            "deflated ZIP to tempfile in parent, fsync, \
             persist_noclobber";
            "upload: rollouts.tar.gz, retry without images, then \
             individual fallback";
            "release permit last" ];
        invariants =
          [ "upload-disabled gate checked before save-path gate";
            "3-permit overload is -32001 with upstream wording";
            "existing destination rejected (noclobber), never \
             overwritten";
            "manifest is the last entry; budget accounting covers \
             report + buffers + manifest uncompressed";
            "prepare error fatal for save, nonfatal for upload" ];
        deferred_verification =
          "feedback/save to a temp path, unzip and diff entry \
           order/manifest/report against upstream archive" };
    ]

  let flow_count = List.length flows

  (* Trace legality: a recorded trace is legal iff every
     canonical step appears in order (subsequence check), so
     extra interleaved notifications do not fail the check but
     reordering does. *)
  let trace_is_legal canonical recorded =
    let rec go canon = function
      | [] -> canon = []
      | step :: rest -> (
          match canon with
          | [] -> true
          | head :: tail ->
              if step = head then go tail rest else go canon rest)
    in
    go canonical recorded

  let registry_complete =
    flow_count = 4
    && List.for_all
         (fun f ->
           f.canonical_trace <> [] && f.invariants <> []
           && trace_is_legal f.canonical_trace f.canonical_trace)
         flows
end

(* ================================================================= *)
(* Precision: cross-cutting constants and ordering corners.          *)
(* ================================================================= *)

module Precision = struct
  (* (name, value, source) -- every number an interpreter or
     differential check needs, in one table. *)
  let constants =
    [
      ("transport channel capacity", "128",
       "app-server-transport CHANNEL_CAPACITY");
      ("websocket writer queue", "32768 envelopes",
       "transport/websocket.rs");
      ("stdio forward buffers", "1 frame each direction",
       "transport/stdio.rs mpsc::channel(1)");
      ("stdio file-response buffer", "65536 bytes",
       "transport/stdio.rs FILE_RESPONSE_BUFFER_SIZE");
      ("stdio shutdown watchdog", "45s, exit 1",
       "transport/stdio.rs");
      ("connection rpc drain timeout", "30s",
       "message_processor CONNECTION_RPC_DRAIN_TIMEOUT");
      ("turn admission pause bound", "10s", "turn_admission");
      ("outgoing reserved slots", "search=1 progress=2",
       "outgoing_message DeliveryPolicy");
      ("per-connection outgoing semaphore", "1 permit",
       "outgoing_message Semaphore::new(1)");
      ("mcp startup timeout default", "30s", "codex-mcp config");
      ("mcp tool timeout default", "120s", "codex-mcp config");
      ("mcp tools/list pagination", "100 pages / 2048 items / \
                                      64KiB cursor",
       "codex-mcp rmcp_client");
      ("mcp protocol version", "2025-06-18", "rmcp initialize");
      ("feedback concurrency permits", "3", "feedback_processor");
      ("feedback attachment cap", "128", "feedback archive");
      ("feedback event cap", "1MiB", "feedback save_feedback");
      ("daemon log tails", "2 x 256KiB", "feedback daemon logs");
      ("turn input limit", "1<<20 bytes", "turn_processor");
      ("overload error code", "-32001", "JSON-RPC server error");
      ("serialize failure code", "-32603", "JSON-RPC internal");
      ("invalid request code", "-32600", "JSON-RPC");
      ("method not found code", "-32601", "JSON-RPC");
      ("invalid params code", "-32602", "JSON-RPC");
      ("server request reject code", "-1", "outgoing_message");
      ("first server request id", "0", "outgoing_message");
      ("zstd stream level / window log", "-7 / 20",
       "websocket_compression");
      ("precomputed stable ts/json/internal", "851/335/1",
       "measured archive");
      ("precomputed experimental ts/json/internal", "1041/501/0",
       "measured archive");
      ("insta snapshots appserver crates", "6 files, 501 lines",
       "measured");
    ]

  (* RequestId ordering: String < Integer, and "1" <> 1.  Pending
     server-request cancellation drains in this order. *)
  type request_id = Id_string of string | Id_int of int

  let compare_request_id a b =
    match (a, b) with
    | Id_string x, Id_string y -> String.compare x y
    | Id_int x, Id_int y -> compare x y
    | Id_string _, Id_int _ -> -1
    | Id_int _, Id_string _ -> 1

  (* Ordering corners registry: each is a place where a naive
     interpreter diverges observably. *)
  let ordering_corners =
    [
      "outbound router: control events before envelopes (biased)";
      "processor loop: admissions sampled before running count, \
       both before ready_to_exit, all before select";
      "ConnectionOpened: router registration awaited before map \
       insert";
      "ConnectionClosed: rpc_gate close awaited before router \
       Closed and cleanup spawn";
      "initialize: deserialize before Already; finish_json_\
       initialize after process_request returns activation";
      "root driver: startup-config modes before server_validation \
       error; telemetry before result? in update arms";
      "daemon match: pid-update-loop check arm before combined \
       update/loop arm";
      "feedback: upload-disabled gate before save-path gate; \
       manifest last; permit released last";
      "precomputed: BTreeMap byte order is write order; \
       experimental set is not a superset (1 ts file removed)";
      "goldens: redactions applied by tests pre-assert, body \
       compare is byte equality modulo one trailing newline";
      "watch channels keep only the latest value; broadcast \
       lagged receivers skip resync";
      "forced shutdown skips every drain and, for managed \
       daemon, skips router/otel/acceptor teardown entirely";
    ]

  let precision_complete =
    List.length constants >= 28
    && compare_request_id (Id_string "1") (Id_int 1) < 0
    && List.length ordering_corners >= 12
end

(* Remaining long tail after round 12: the actual runtime behind
   the interpreter topology (tokio tasks/threads/sockets in the
   occx live body), thread_processor start/resume/fork/list inner
   bodies, daemon install/update machinery bodies, remote-control
   transport runtime, in-process embedder body, cloud backend,
   generated TS/Python schema bodies beyond the precomputed
   archives, and golden/suite execution (registered, not run). *)
let remaining_long_tail =
  [ "live runtime behind Interpreter topology (tasks/threads/\
     sockets/processes)";
    "thread_processor start/resume/fork/list inner bodies";
    "daemon install/update machinery bodies (managed_install, \
     prepare_install, update_loop, migration, release_pruning)";
    "remote-control transport runtime";
    "in-process embedder body";
    "cloud backend (app-server-client cloud.rs + cloud_backend/)";
    "generated TS/Python schema bodies beyond precomputed archives";
    "golden/suite execution and differential traces (registered, \
     deferred past hard rule)" ]

let round12_complete =
  Interpreter.interpreter_complete && Root_driver.driver_complete
  && Precomputed.precomputed_complete && Goldens_deep.goldens_complete
  && Flow_registry.registry_complete && Precision.precision_complete
  && Fx.round11_registration_ok
