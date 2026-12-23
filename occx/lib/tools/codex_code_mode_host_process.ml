(* Live code-mode JS engine host process semantics (tools side,
   round 9).
   Upstream: code-mode-host/src/main.rs (CLI: --listen default
   grpc+stdio://, --otel-trace-listen / --otel-trace-exporter
   conflict, current-thread runtime, OTEL shutdown timeout,
   trace-transport failure races the main transport),
   code-mode-host/src/lib.rs (HostLimits: MAX_ACTIVE_CELLS,
   MAX_IN_FLIGHT_REQUESTS, MAX_RECENT_REQUEST_IDS,
   OUTGOING_CHANNEL_CAPACITY, try-acquire permits),
   code-mode-host/src/transport.rs (listen URL classification
   and error wording), code-mode-host/src/grpc_stdio.rs +
   grpc_transport.rs, code-mode-host/src/grpc/{session,routing,
   events,waits,validation}.rs (session table, route header),
   code-mode/src/grpc_session/{mod,operations,callbacks,
   deadline,reconnect,state,transport}.rs (binding generation,
   shutdown error, admission; protocol surface already in
   codex_code_mode_host.ml, V8 isolate semantics in
   codex_code_mode_v8.ml).
   No JS engine is embedded or run and no host process is
   spawned: process supervision, limits and session-table
   semantics are transcribed over injected effects.
   ococ reuse: ococ lib/codemode*.ml is the legacy opencode JS
   host (to be removed per AGENTS.md) and is not reused. *)

module Host = Codex_code_mode_host

let default_listen_url = "grpc+stdio://"
let otel_shutdown_timeout_secs = 5
let max_active_cells = 2_048
let max_in_flight_requests = Host.max_pending_delegate_calls * 2
let max_recent_request_ids = 4_096
let outgoing_channel_capacity = Host.max_pending_delegate_calls * 2

(* transport.rs parse: grpc+stdio:// (aliases stdio, stdio://)
   or grpc://IP:PORT; anything else is the fixed error. *)
type listen_transport = Listen_grpc_stdio | Listen_grpc_tcp of string

let parse_listen_url url =
  if url = "grpc+stdio://" || url = "stdio" || url = "stdio://" then
    Ok Listen_grpc_stdio
  else if
    String.length url > 7 && String.sub url 0 7 = "grpc://"
  then Ok (Listen_grpc_tcp (String.sub url 7 (String.length url - 7)))
  else
    Error
      (Printf.sprintf
         "unsupported --listen URL `%s`; expected `grpc://IP:PORT`, \
          `grpc+stdio://`, `stdio`, or `stdio://`"
         url)

(* main.rs CLI conflicts: the hidden UI-plugin flag conflicts
   with every listen/trace flag; trace listen and trace exporter
   conflict with each other. *)
type host_cli = {
  listen : string;
  otel_trace_listen : string option;
  otel_trace_exporter : string option;
  codex_ui_plugin_process : bool;
}

let validate_host_cli cli =
  if
    cli.codex_ui_plugin_process
    && (cli.otel_trace_listen <> None || cli.otel_trace_exporter <> None)
  then Error "--codex-ui-plugin-process conflicts with trace flags"
  else if cli.otel_trace_listen <> None && cli.otel_trace_exporter <> None
  then Error "--otel-trace-listen conflicts with --otel-trace-exporter"
  else
    match parse_listen_url cli.listen with
    | Ok transport -> Ok transport
    | Error message -> Error message

(* Trace exporter endpoint: the trace websocket's own endpoint
   wins over the configured exporter URL. *)
let trace_exporter_endpoint cli ~trace_listen_endpoint =
  match trace_listen_endpoint with
  | Some _ as endpoint -> endpoint
  | None -> cli.otel_trace_exporter

(* HostLimits permits are try-acquire: a full host rejects new
   cells/requests immediately instead of queueing. *)
type host_limits = {
  mutable request_permits_taken : int;
  mutable cell_permits_taken : int;
}

let create_host_limits () =
  { request_permits_taken = 0; cell_permits_taken = 0 }

let try_request_permit limits =
  if limits.request_permits_taken >= max_in_flight_requests then false
  else (
    limits.request_permits_taken <- limits.request_permits_taken + 1;
    true)

let release_request_permit limits =
  limits.request_permits_taken <- max 0 (limits.request_permits_taken - 1)

let try_cell_permit limits =
  if limits.cell_permits_taken >= max_active_cells then false
  else (
    limits.cell_permits_taken <- limits.cell_permits_taken + 1;
    true)

let release_cell_permit limits =
  limits.cell_permits_taken <- max 0 (limits.cell_permits_taken - 1)

(* Recent request ids: a bounded ring used to drop duplicate
   delegate completions; the oldest id is evicted past capacity. *)
type recent_request_ids = { mutable ids : string list }

let create_recent_request_ids () = { ids = [] }

let note_request_id recent id =
  if List.mem id recent.ids then `Duplicate
  else (
    recent.ids <- id :: recent.ids;
    if List.length recent.ids > max_recent_request_ids then
      recent.ids <-
        List.filteri (fun i _ -> i < max_recent_request_ids) recent.ids;
    `New)

(* Host process supervision: spawn once per binding generation;
   an exited host fails in-flight cells with the shutdown error
   and the next execute reopens (joining an in-flight reopen).
   The host is shared by independent chats and subagents, so
   process death is a session-table event, not a chat event. *)
type host_process = {
  mutable state : [ `Not_started | `Running of int | `Exited of string
                  | `Shutting_down ];
  mutable generation : int;
  mutable reopen_in_flight : bool;
}

let create_host_process () =
  { state = `Not_started; generation = 0; reopen_in_flight = false }

type host_start_decision =
  | Host_already_running of int
  | Host_spawn of int (* new generation *)
  | Host_join_reopen
  | Host_shutting_down

let host_start_decision process =
  match process.state with
  | `Running pid -> Host_already_running pid
  | `Shutting_down -> Host_shutting_down
  | `Not_started | `Exited _ ->
      if process.reopen_in_flight then Host_join_reopen
      else (
        process.reopen_in_flight <- true;
        process.generation <- process.generation + 1;
        Host_spawn process.generation)

let host_spawned process pid =
  process.reopen_in_flight <- false;
  process.state <- `Running pid

let host_exited process reason =
  process.reopen_in_flight <- false;
  process.state <- `Exited reason;
  Host.shutdown_error

let host_shutdown process = process.state <- `Shutting_down

(* Session table: sessions are keyed by binding id and routed by
   the x-code-mode-route header; a stale generation's callbacks
   are dropped (callback_is_current in codex_code_mode_host.ml). *)
type session_table = {
  mutable sessions : (string * Host.host_session) list;
}

let create_session_table () = { sessions = [] }

let open_session table binding_id =
  match List.assoc_opt binding_id table.sessions with
  | Some session -> session
  | None ->
      let session = Host.create_host_session () in
      table.sessions <- (binding_id, session) :: table.sessions;
      session

let close_session table binding_id =
  (match List.assoc_opt binding_id table.sessions with
  | Some session -> Host.shutdown session
  | None -> ());
  table.sessions <- List.remove_assoc binding_id table.sessions

let session_count table = List.length table.sessions

(* Deadline handling (grpc_session/deadline.rs): an execute/wait
   deadline that expires yields the cell (it keeps running);
   only terminate or host shutdown kills it. *)
type deadline_outcome = Deadline_yielded | Deadline_completed
  | Deadline_terminated

let deadline_outcome ~completed ~terminated =
  if terminated then Deadline_terminated
  else if completed then Deadline_completed
  else Deadline_yielded

(* Process metrics collector is initialized before sandbox entry
   (run_main_with_process_metrics); metrics never block cells. *)
type process_metrics = {
  mutable active_cells : int;
  mutable completed_cells : int;
  mutable failed_cells : int;
}

let create_process_metrics () =
  { active_cells = 0; completed_cells = 0; failed_cells = 0 }

let metrics_cell_started metrics =
  metrics.active_cells <- metrics.active_cells + 1

let metrics_cell_finished metrics ~failed =
  metrics.active_cells <- max 0 (metrics.active_cells - 1);
  if failed then metrics.failed_cells <- metrics.failed_cells + 1
  else metrics.completed_cells <- metrics.completed_cells + 1
