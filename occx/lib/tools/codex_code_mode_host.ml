(* Code-mode JS engine / host process semantics (tools side).
   Upstream: code-mode-protocol/src/{host,session,runtime,
   response}.rs (frame/pending/bounded-output limits,
   CodeModeSession/Provider traits, Execute/Wait/Terminate
   requests, WaitOutcome, RuntimeResponse),
   code-mode/src/grpc_session/{mod,operations,callbacks,
   deadline,reconnect,state,transport}.rs (binding, routing
   header, shutdown error, admission), code-mode-host/src/
   {transport,grpc/{session,routing,events,waits,validation}}
   .rs (listen URL, session table), code-mode-runtime/src/
   service.rs (yield grace, missing-cell responses).
   No JS engine is embedded or run: the host process is
   injection, this module is its protocol/lifecycle/error
   classification. Handler semantics stay in
   codex_code_mode_runtime.ml.
   ococ reuse: ococ lib/codemode*.ml is the opencode JS host
   (legacy, to be removed per AGENTS.md) and is not reused;
   codex host protocol has no ococ counterpart. *)

module Json = Codex_json

let max_frame_bytes = 64 * 1024 * 1024
let max_pending_delegate_calls = 4_096
let legacy_max_pending_delegate_calls = 1_024
let bounded_output_max_bytes = 1024 * 1024
let bounded_output_max_image_bytes = 8 * 1024 * 1024
let bounded_output_max_audio_bytes = 62 * 1024 * 1024
let default_exec_yield_time_ms = 10_000
let default_wait_yield_time_ms = 10_000
let default_max_output_tokens_per_exec_call = 10_000
let yield_grace_period_ms = 1_000
let min_yield_time_for_grace_ms = 10_000
let shutdown_error = "code mode session is shutting down"
let route_header = "x-code-mode-route"
let max_in_flight_completions = 64
let default_listen_url = "grpc+stdio://"

(* Host listen URL classification (transport.rs). *)
type host_transport = Grpc_stdio | Grpc_tcp of string

let classify_listen_url url =
  match url with
  | "grpc+stdio://" | "stdio" | "stdio://" -> Ok Grpc_stdio
  | _ ->
      if String.length url > 7 && String.sub url 0 7 = "grpc://" then
        Ok (Grpc_tcp url)
      else Error (Printf.sprintf "unsupported code mode host listen url: %s" url)

(* Frame bound: oversized frames are a transport error before
   any decode. *)
let check_frame bytes =
  if bytes > max_frame_bytes then
    Error
      (Printf.sprintf "code mode frame exceeds %d bytes" max_frame_bytes)
  else Ok ()

(* ---- session / cell lifecycle ---- *)

type cell_state =
  | Cell_running
  | Cell_yielded
  | Cell_completed
  | Cell_terminated
  | Cell_missing

type host_session = {
  mutable shutting_down : bool;
  mutable cells : (string * cell_state) list;
  mutable pending_delegate_calls : int;
  mutable in_flight_completions : int;
  mutable next_cell : int;
  legacy_pending_limit : bool;
}

let create_host_session ?(legacy_pending_limit = false) () =
  { shutting_down = false; cells = []; pending_delegate_calls = 0;
    in_flight_completions = 0; next_cell = 0; legacy_pending_limit }

let pending_limit session =
  if session.legacy_pending_limit then legacy_max_pending_delegate_calls
  else max_pending_delegate_calls

(* Execute admission: shutdown rejects with the verbatim
   shutdown error; delegate-call and completion caps reject
   before a cell is created. *)
let admit_execute session =
  if session.shutting_down then Error shutdown_error
  else if session.pending_delegate_calls >= pending_limit session then
    Error "code mode pending delegate call limit reached"
  else if session.in_flight_completions >= max_in_flight_completions then
    Error "code mode in-flight completion limit reached"
  else begin
    session.next_cell <- session.next_cell + 1;
    let cell_id = Printf.sprintf "cell-%d" session.next_cell in
    session.cells <- session.cells @ [ (cell_id, Cell_running) ];
    Ok cell_id
  end

let cell_state_of session cell_id =
  match List.assoc_opt cell_id session.cells with
  | Some state -> state
  | None -> Cell_missing

let set_cell_state session cell_id state =
  session.cells <-
    List.map
      (fun (id, old) -> if id = cell_id then (id, state) else (id, old))
      session.cells

(* RuntimeResponse kinds *)
type runtime_response =
  | Yielded_response of { cell_id : string; output : string }
  | Completed_response of { output : string }
  | Terminated_response of { output : string }
  | Error_response of string

(* WaitOutcome: live cell, missing cell (synthetic response),
   pending, completed. Waiting on a missing cell never hangs:
   it returns the missing-cell response immediately. *)
type wait_outcome =
  | Wait_live of runtime_response
  | Wait_missing of runtime_response
  | Wait_pending of { cell_id : string }
  | Wait_completed of runtime_response

let missing_cell_response cell_id =
  Error_response (Printf.sprintf "code mode cell not found: %s" cell_id)

let wait_outcome session cell_id ~yield_expired =
  match cell_state_of session cell_id with
  | Cell_missing -> Wait_missing (missing_cell_response cell_id)
  | Cell_completed -> Wait_completed (Completed_response { output = "" })
  | Cell_terminated ->
      Wait_completed (Terminated_response { output = "" })
  | Cell_yielded ->
      Wait_live (Yielded_response { cell_id; output = "" })
  | Cell_running ->
      if yield_expired then
        Wait_live (Yielded_response { cell_id; output = "" })
      else Wait_pending { cell_id }

(* Terminate: running/yielded cells terminate; completed and
   missing cells report their existing outcome; terminate is
   idempotent. *)
let terminate session cell_id =
  match cell_state_of session cell_id with
  | Cell_running | Cell_yielded ->
      set_cell_state session cell_id Cell_terminated;
      Wait_completed (Terminated_response { output = "" })
  | Cell_completed -> Wait_completed (Completed_response { output = "" })
  | Cell_terminated ->
      Wait_completed (Terminated_response { output = "" })
  | Cell_missing -> Wait_missing (missing_cell_response cell_id)

(* Shutdown: fence admission, terminate live cells, delegate
   callbacks after shutdown are dropped. *)
let shutdown session =
  session.shutting_down <- true;
  session.cells <-
    List.map
      (fun (id, state) ->
        match state with
        | Cell_running | Cell_yielded -> (id, Cell_terminated)
        | other -> (id, other))
      session.cells

(* ---- delegate calls (host -> client tool invocation) ---- *)

type delegate_call = {
  cell_id : string;
  runtime_tool_call_id : string;
  tool_name : string;
  arguments : Json.t;
}

let admit_delegate_call session =
  if session.shutting_down then Error shutdown_error
  else if session.pending_delegate_calls >= pending_limit session then
    Error "code mode pending delegate call limit reached"
  else begin
    session.pending_delegate_calls <- session.pending_delegate_calls + 1;
    Ok ()
  end

let complete_delegate_call session =
  session.pending_delegate_calls <-
    max 0 (session.pending_delegate_calls - 1)

(* Nested tool permits: request permit and cell permit are
   separate semaphores; exhaustion is an immediate error, not
   a queue. *)
type permit_pool = { capacity : int; mutable taken : int }

let try_acquire pool =
  if pool.taken >= pool.capacity then Error "no permits available"
  else begin
    pool.taken <- pool.taken + 1;
    Ok ()
  end

let release_permit pool = pool.taken <- max 0 (pool.taken - 1)

(* ---- yield timing ---- *)

(* resolve_yield_timeout: yields at or above the grace floor
   get the grace period added; short yields are exact. *)
let resolve_yield_timeout_ms yield_time_ms =
  if yield_time_ms >= min_yield_time_for_grace_ms then
    yield_time_ms + yield_grace_period_ms
  else yield_time_ms

let effective_exec_yield_ms = function
  | None -> default_exec_yield_time_ms
  | Some ms -> ms

let effective_wait_yield_ms = function
  | None -> default_wait_yield_time_ms
  | Some ms -> ms

(* ---- bounded output ---- *)

type output_kind = Text_output | Image_output | Audio_output

let bounded_output_limit = function
  | Text_output -> bounded_output_max_bytes
  | Image_output -> bounded_output_max_image_bytes
  | Audio_output -> bounded_output_max_audio_bytes

type output_truncation = No_truncation | Truncate_to_budget of int

let bound_output kind bytes =
  let limit = bounded_output_limit kind in
  if bytes <= limit then `Within bytes else `Truncated limit

(* ---- error classification ---- *)

(* GrpcSessionOpenError / RequestError: admission status vs
   admission timeout are distinct; operation failures carry
   the operation name. *)
type host_error =
  | Admission_status of string
  | Admission_timeout of string
  | Operation_failed of { operation : string; message : string }
  | Operation_timed_out of { operation : string; message : string }
  | Host_unavailable of string
  | Script_error of string
  | Delegate_error of string

let host_error_message = function
  | Admission_status message -> message
  | Admission_timeout message -> message
  | Operation_failed { operation; message } ->
      Printf.sprintf "%s failed: %s" operation message
  | Operation_timed_out { operation; message } ->
      Printf.sprintf "%s timed out: %s" operation message
  | Host_unavailable message -> message
  | Script_error message -> message
  | Delegate_error message -> message

let host_error_is_retryable = function
  | Admission_timeout _ | Operation_timed_out _ | Host_unavailable _ ->
      true
  | Admission_status _ | Operation_failed _ | Script_error _
  | Delegate_error _ ->
      false

(* Provider availability: unavailable provider reports its
   reason once (warning-once lives in the runtime module);
   create_session is only called when available. *)
type provider_availability = Available | Unavailable of string

let provider_gate = function
  | Available -> Ok ()
  | Unavailable reason -> Error reason

(* Reconnect: a dropped binding reopens once; in-flight
   operations on the old binding fail, new operations wait
   for the new binding. Generation increments per reopen so
   stale callbacks are dropped. *)
type binding = {
  mutable generation : int;
  mutable connected : bool;
  mutable reopen_in_flight : bool;
}

let create_binding () =
  { generation = 0; connected = true; reopen_in_flight = false }

let binding_dropped binding =
  binding.connected <- false

type reopen_decision = Join_reopen | Start_reopen | Already_connected

let reopen_decision binding =
  if binding.connected then Already_connected
  else if binding.reopen_in_flight then Join_reopen
  else Start_reopen

let reopen_succeeded binding =
  binding.generation <- binding.generation + 1;
  binding.connected <- true;
  binding.reopen_in_flight <- false;
  binding.generation

let callback_is_current binding generation =
  binding.connected && generation = binding.generation

(* Routing: every host request carries the route header naming
   its session binding; unrouted requests are rejected. *)
let route_headers binding_id =
  [ (route_header, binding_id); ("traceparent", "") ]

let validate_route ~expected = function
  | Some route when route = expected -> Ok ()
  | Some _ -> Error "code mode route mismatch"
  | None -> Error "code mode route header missing"

(* Host process lifecycle: spawn -> open binding -> open
   session -> serve -> shutdown; exit before binding is an
   admission failure, exit during serve fails in-flight ops. *)
type host_process_state =
  | Host_spawning
  | Host_binding
  | Host_serving
  | Host_shutting_down
  | Host_exited of int

let host_exit_outcome state code =
  match state with
  | Host_spawning | Host_binding ->
      Admission_status
        (Printf.sprintf "code mode host exited during startup (code %d)"
           code)
  | Host_serving | Host_shutting_down | Host_exited _ ->
      Host_unavailable
        (Printf.sprintf "code mode host exited (code %d)" code)
