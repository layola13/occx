(* Completeness deepening round 2 (2026-12-24, tools line):
   code-mode-host gRPC shallow surface (22 registry-only
   occurrences, upstream codex 52baeae): conversions,
   validation identifier_with_limit, events send_now, routing
   complete/cancel_invocation, session control/reserve/admit/
   abandon/delegate permits and event sends, waits
   yield/retire/cancel, TCP transport, and the service-test
   execute_events helper.  Session state is a direct state
   machine; tokio permits/channels, the runtime session and
   the tonic/axum transport are host parameters with upstream
   decision sequence and error wording verbatim.  Constants:
   MAX_ACTIVE_CELLS 2048, MAX_RECENT_REQUEST_IDS 4096,
   MAX_PENDING_DELEGATE_CALLS 4096, MAX_IN_FLIGHT_REQUESTS
   8192, MAX_FRAME_BYTES 64MiB, MAX_IDENTIFIER_BYTES 256. *)

let max_active_cells = 2048
let max_recent_request_ids = 4096
let max_pending_delegate_calls = 4096
let max_in_flight_requests = max_pending_delegate_calls * 2
let max_frame_bytes = 64 * 1024 * 1024
let max_identifier_bytes = 256
let max_tool_call_id_bytes = 16 * 1024
let max_buffered_control_events =
  (max_pending_delegate_calls * 2) + max_active_cells

type status_error = { code : string; message : string }

let invalid_argument message =
  Error { code = "invalid_argument"; message }

let cancelled message = Error { code = "cancelled"; message }
let already_exists message = Error { code = "already_exists"; message }
let not_found message = Error { code = "not_found"; message }
let internal message = Error { code = "internal"; message }

let resource_exhausted message =
  Error { code = "resource_exhausted"; message }

(* BoundedIds (grpc/session.rs): FIFO-evicted id set. *)
module Bounded_ids = struct
  type t = { mutable ids : string list; mutable order : string list }

  let create () = { ids = []; order = [] }
  let contains t id = List.mem id t.ids

  let remember t id =
    if List.mem id t.ids then false
    else (
      t.ids <- id :: t.ids;
      t.order <- t.order @ [ id ];
      while List.length t.order > max_recent_request_ids do
        match t.order with
        | expired :: rest ->
            t.order <- rest;
            t.ids <- List.filter (fun x -> x <> expired) t.ids
        | [] -> ()
      done;
      true)

  let remove t id =
    if List.mem id t.ids then (
      t.ids <- List.filter (fun x -> x <> id) t.ids;
      true)
    else false
end

(* validation.rs *)
module Validation = struct
  let bounded value maximum field =
    if String.length value > maximum then
      invalid_argument
        (Printf.sprintf "code-mode %s exceeds %d bytes" field maximum)
    else Ok ()

  (* identifier_with_limit (validation.rs:12) *)
  let identifier_with_limit value field maximum =
    if value = "" then
      invalid_argument
        (Printf.sprintf "code-mode %s must not be empty" field)
    else bounded value maximum field

  let identifier value field =
    identifier_with_limit value field max_identifier_bytes
end

(* conversions.rs *)
module Conversions = struct
  type session_limits = {
    max_yield_time_ms : int option;
    max_heap_size_bytes : int option;
  }

  (* session_limits (conversions.rs:20): missing limits are
     the proto default; a heap size that does not fit usize
     is invalid_argument.  [heap_fits_usize] is the host
     platform check. *)
  let session_limits limits ~heap_fits_usize =
    let limits =
      match limits with
      | Some limits -> limits
      | None ->
          { max_yield_time_ms = None; max_heap_size_bytes = None }
    in
    match limits.max_heap_size_bytes with
    | Some bytes when not (heap_fits_usize bytes) ->
        invalid_argument "maximum heap size exceeds this platform"
    | _ -> Ok limits

  type output_truncation = Server_truncation | Client_truncation

  (* observation_budget (conversions.rs:34): client-side
     truncation means no server budget at all. *)
  let observation_budget max_output_tokens truncation
      ~fits_usize =
    if truncation = Client_truncation then Ok None
    else
      match max_output_tokens with
      | None -> Ok None
      | Some value ->
          if fits_usize value then Ok (Some value)
          else invalid_argument "output budget is too large"

  type content_item =
    | Text of string
    | Image of { image_url : string; detail : string option }
    | Audio of string

  type runtime_response =
    | Yielded of {
        cell_id : string;
        content_items : content_item list;
        host_duration_ns : int option;
      }
    | Terminated of {
        cell_id : string;
        content_items : content_item list;
        host_duration_ns : int option;
      }
    | Result of {
        cell_id : string;
        content_items : content_item list;
        error_text : string option;
        host_duration_ns : int option;
      }

  type execution_outcome = {
    cell_id : string;
    content_items : content_item list;
    outcome : [ `Yielded | `Terminated | `Completed of string option ];
    code_mode_host_duration_ns : int;
  }

  (* execution_outcome (conversions.rs:120): a missing host
     duration is the MissingCodeModeHostDuration error; the
     nanosecond count saturates at u64::MAX (host supplies
     the already-saturated value). *)
  let execution_outcome = function
    | Yielded { cell_id; content_items; host_duration_ns } -> (
        match host_duration_ns with
        | None -> Error "missing code-mode host duration"
        | Some ns ->
            Ok
              { cell_id; content_items; outcome = `Yielded;
                code_mode_host_duration_ns = ns })
    | Terminated { cell_id; content_items; host_duration_ns } -> (
        match host_duration_ns with
        | None -> Error "missing code-mode host duration"
        | Some ns ->
            Ok
              { cell_id; content_items; outcome = `Terminated;
                code_mode_host_duration_ns = ns })
    | Result { cell_id; content_items; error_text; host_duration_ns }
      -> (
        match host_duration_ns with
        | None -> Error "missing code-mode host duration"
        | Some ns ->
            Ok
              { cell_id; content_items;
                outcome = `Completed error_text;
                code_mode_host_duration_ns = ns })

  (* wait_response (conversions.rs:167): live vs missing cell
     state, plus the result-buffered metadata when present. *)
  let wait_response ~buffered_for_ns outcome =
    let state =
      match outcome with
      | `Live_cell response ->
          Result.map (fun o -> `Live_cell o)
            (execution_outcome response)
      | `Missing_cell response ->
          Result.map (fun o -> `Missing_cell o)
            (execution_outcome response)
    in
    Result.map
      (fun state -> (state, buffered_for_ns))
      state
end

(* events.rs: bounded control-event queue *)
module Event_sender = struct
  type t = {
    mutable closed : bool;
    mutable permits_taken : int;
    capacity : int;
    enqueue : string -> unit;
    encoded_len : string -> int;
  }

  let create ~enqueue ~encoded_len =
    { closed = false; permits_taken = 0;
      capacity = max_buffered_control_events; enqueue; encoded_len }

  let validate_event t event =
    if t.encoded_len event > max_frame_bytes then
      Error
        (Printf.sprintf
           "code-mode session event exceeds the %d-byte gRPC \
            message limit"
           max_frame_bytes)
    else Ok event

  (* send_now (events.rs:102): validate first, then closed,
     then try-acquire; a full or closed queue cancels the
     stream.  [cell_permit] rides along and is released by
     the writer after delivery (host). *)
  let send_now t event ~cell_permit =
    match validate_event t event with
    | Error _ as error -> error
    | Ok message ->
        if t.closed then
          Error "code-mode session event stream is closed"
        else if t.permits_taken >= t.capacity then (
          t.closed <- true;
          Error "code-mode session event queue is full")
        else (
          t.permits_taken <- t.permits_taken + 1;
          ignore cell_permit;
          t.enqueue message;
          Ok ())
end

(* grpc/session.rs + routing.rs + waits.rs state *)
module Session = struct
  type execution = {
    execution_id : string;
    traceparent : string option;
    mutable tool_call_sequence : int;
  }

  type wait = {
    mutable wait_cancelled : bool;
    mutable yield_signalled : bool;
    mutable retired : bool;
  }

  type t = {
    id : string;
    mutable closed : bool;
    mutable cells : (string * execution) list;
    mutable pending_executions : string list;
    mutable pending_closures : string list;
    seen_executions : Bounded_ids.t;
    mutable execution_yields : (string * bool ref) list;
    yielded_executions : Bounded_ids.t;
    mutable pending_invocations : (string * string) list;
    seen_invocations : Bounded_ids.t;
    mutable waits : (string * wait) list;
    seen_waits : Bounded_ids.t;
    cancelled_waits : Bounded_ids.t;
    yielded_waits : Bounded_ids.t;
    events : Event_sender.t;
    mutable client_delegate_taken : int;
    client_delegate_capacity : int;
    mutable host_delegate_taken : int;
    mutable control_taken : int;
    mutable cells_changed_notifications : int;
  }

  let create ~id ~events ~client_delegate_capacity =
    { id; closed = false; cells = []; pending_executions = [];
      pending_closures = []; seen_executions = Bounded_ids.create ();
      execution_yields = []; yielded_executions = Bounded_ids.create ();
      pending_invocations = []; seen_invocations = Bounded_ids.create ();
      waits = []; seen_waits = Bounded_ids.create ();
      cancelled_waits = Bounded_ids.create ();
      yielded_waits = Bounded_ids.create (); events;
      client_delegate_taken = 0; client_delegate_capacity;
      host_delegate_taken = 0; control_taken = 0;
      cells_changed_notifications = 0 }

  (* control_permit (session.rs:218, GrpcHostState) *)
  let control_permit t =
    if t.control_taken >= max_in_flight_requests then
      resource_exhausted
        "code-mode host has too many in-flight control requests"
    else (
      t.control_taken <- t.control_taken + 1;
      Ok ())

  (* reserve_execution (session.rs:294) *)
  let reserve_execution t execution_id =
    match Validation.identifier execution_id "execution ID" with
    | Error _ as error -> error
    | Ok () ->
        if t.closed then cancelled "code-mode session is closed"
        else if
          List.mem execution_id t.pending_executions
          || List.exists
               (fun (_, e) -> e.execution_id = execution_id)
               t.cells
          || not (Bounded_ids.remember t.seen_executions execution_id)
        then
          already_exists
            (Printf.sprintf "code-mode execution ID `%s` was reused"
               execution_id)
        else (
          t.pending_executions <- execution_id :: t.pending_executions;
          let yield_signal = ref false in
          if Bounded_ids.remove t.yielded_executions execution_id
          then yield_signal := true;
          t.execution_yields <-
            (execution_id, yield_signal) :: t.execution_yields;
          Ok yield_signal)

  let send_cell_closed t cell_id execution =
    ignore
      (Event_sender.send_now t.events
         (Printf.sprintf "cell_closed:%s:%s:%d" execution.execution_id
            cell_id execution.tool_call_sequence)
         ~cell_permit:(Some ()))

  (* admit_execution (session.rs:325) *)
  let admit_execution t ~execution_id ~cell_id ~traceparent =
    if not (List.mem execution_id t.pending_executions) then
      cancelled "code-mode execution was abandoned"
    else (
      t.pending_executions <-
        List.filter (fun id -> id <> execution_id)
          t.pending_executions;
      if List.mem_assoc cell_id t.cells then
        internal "code-mode runtime reused an active cell ID"
      else
        let execution =
          { execution_id; traceparent; tool_call_sequence = 0 }
        in
        t.cells <- (cell_id, execution) :: t.cells;
        let was_pending_closure =
          List.mem cell_id t.pending_closures
        in
        t.pending_closures <-
          List.filter (fun id -> id <> cell_id) t.pending_closures;
        let closed_execution =
          if was_pending_closure then (
            t.cells <-
              List.filter (fun (id, _) -> id <> cell_id) t.cells;
            Some execution)
          else None
        in
        t.cells_changed_notifications <-
          t.cells_changed_notifications + 1;
        (match closed_execution with
         | Some execution -> send_cell_closed t cell_id execution
         | None -> ());
        Ok ())

  (* abandon_execution (session.rs:357): drops the pending
     reservation and yield signal; an admitted cell is
     terminated by the host task. *)
  let abandon_execution t execution_id ~terminate_cell =
    t.pending_executions <-
      List.filter (fun id -> id <> execution_id) t.pending_executions;
    t.execution_yields <-
      List.filter (fun (id, _) -> id <> execution_id)
        t.execution_yields;
    match
      List.find_opt
        (fun (_, e) -> e.execution_id = execution_id)
        t.cells
    with
    | Some (cell_id, _) -> terminate_cell cell_id
    | None -> ()

  (* delegate_permit (session.rs:436): client permit first,
     then host; a host failure releases the client permit. *)
  let delegate_permit t =
    if t.client_delegate_taken >= t.client_delegate_capacity then
      Error "code-mode session has too many pending delegate calls"
    else (
      t.client_delegate_taken <- t.client_delegate_taken + 1;
      if t.host_delegate_taken >= max_pending_delegate_calls then (
        t.client_delegate_taken <- t.client_delegate_taken - 1;
        Error "code-mode host has too many pending delegate calls")
      else (
        t.host_delegate_taken <- t.host_delegate_taken + 1;
        Ok ()))

  (* send_event (session.rs:446): async queue send; the
     waiting/cancellation race is the host's, the closed and
     validation wording is upstream. *)
  let send_event t event ~cancelled:cancelled_flag =
    match Event_sender.validate_event t.events event with
    | Error _ as error -> error
    | Ok message ->
        if t.events.Event_sender.closed then
          Error "code-mode session event stream is closed"
        else if cancelled_flag then
          Error "code-mode session event was cancelled"
        else if
          t.events.Event_sender.permits_taken
          >= t.events.Event_sender.capacity
        then Error "code-mode session event queue is closed"
        else (
          t.events.Event_sender.permits_taken <-
            t.events.Event_sender.permits_taken + 1;
          t.events.Event_sender.enqueue message;
          Ok ())

  (* send_event_now (session.rs:454) *)
  let send_event_now t event ~cell_permit =
    Event_sender.send_now t.events event ~cell_permit

  (* complete_invocation (routing.rs:215): a seen-but-not-
     pending invocation completes silently; an unknown one
     is not_found. *)
  let complete_invocation t invocation_id ~respond =
    match List.assoc_opt invocation_id t.pending_invocations with
    | Some subscription_id ->
        t.pending_invocations <-
          List.filter
            (fun (id, _) -> id <> invocation_id)
            t.pending_invocations;
        respond subscription_id;
        Ok ()
    | None ->
        if Bounded_ids.contains t.seen_invocations invocation_id
        then Ok ()
        else
          not_found
            (Printf.sprintf "unknown code-mode tool invocation %s"
               invocation_id)

  (* cancel_invocation (routing.rs:238): only a pending
     invocation emits ToolCallCancelled. *)
  let cancel_invocation t invocation_id =
    if List.mem_assoc invocation_id t.pending_invocations then (
      t.pending_invocations <-
        List.filter
          (fun (id, _) -> id <> invocation_id)
          t.pending_invocations;
      ignore
        (send_event_now t
           ("tool_call_cancelled:" ^ invocation_id)
           ~cell_permit:None))

  (* yield_execution (waits.rs:86) *)
  let yield_execution t id =
    match Validation.identifier id "execution ID" with
    | Error _ as error -> error
    | Ok () -> (
        match List.assoc_opt id t.execution_yields with
        | Some signal ->
            signal := true;
            Ok ()
        | None ->
            if not (Bounded_ids.contains t.seen_executions id) then
              ignore (Bounded_ids.remember t.yielded_executions id);
            Ok ())

  (* yield_wait (waits.rs:97) *)
  let yield_wait t id =
    match Validation.identifier id "wait ID" with
    | Error _ as error -> error
    | Ok () -> (
        match List.assoc_opt id t.waits with
        | Some wait ->
            wait.yield_signalled <- true;
            Ok ()
        | None ->
            if not (Bounded_ids.contains t.seen_waits id) then
              ignore (Bounded_ids.remember t.yielded_waits id);
            Ok ())

  (* retire_execution_observation (waits.rs:108) *)
  let retire_execution_observation t id =
    t.execution_yields <-
      List.filter (fun (x, _) -> x <> id) t.execution_yields

  (* cancel_wait (waits.rs:116): an active wait is cancelled
     and awaited until retired (host); an unseen wait id is
     remembered as cancelled for its future registration. *)
  let cancel_wait t id ~await_retired =
    match Validation.identifier id "wait ID" with
    | Error _ as error -> error
    | Ok () -> (
        match List.assoc_opt id t.waits with
        | Some wait ->
            wait.wait_cancelled <- true;
            await_retired wait;
            Ok ()
        | None ->
            if not (Bounded_ids.contains t.seen_waits id) then
              ignore (Bounded_ids.remember t.cancelled_waits id);
            Ok ())
end

(* grpc_transport.rs *)
module Transport = struct
  (* bind_tcp_listener (grpc_transport.rs:66): bind failure
     carries the address context; TCP_NODELAY is set. *)
  let bind_tcp_listener ~bind_address ~bind =
    match bind bind_address with
    | Ok listener -> Ok (listener, true)
    | Error err ->
        Error
          (Printf.sprintf
             "failed to bind code-mode gRPC host to %s: %s"
             bind_address err)

  (* run_tcp_listener (grpc_transport.rs:24): bind, publish
     the http:// listen address on stdout, serve gRPC with
     zstd + frame caps and /healthz; non-HTTP/2 requests are
     refused except GET /healthz.  The serve loop is the
     host's; [request_allowed] is the middleware decision. *)
  let request_allowed ~is_http2 ~is_get ~path =
    is_http2 || (is_get && path = "/healthz")

  let run_tcp_listener ~bind_address ~bind ~local_address ~publish
      ~serve =
    match bind_tcp_listener ~bind_address ~bind with
    | Error _ as error -> error
    | Ok (listener, _nodelay) -> (
        match local_address listener with
        | Error err ->
            Error
              (Printf.sprintf
                 "failed to read code-mode gRPC listen address: %s"
                 err)
        | Ok address ->
            publish ("http://" ^ address);
            (match serve listener with
             | Ok () -> Ok ()
             | Error err ->
                 Error
                   (Printf.sprintf
                      "code-mode gRPC TCP listener failed: %s" err)))
end

(* service_tests.rs execute_events helper *)
module Service_test_helpers = struct
  (* execute_events (service_tests.rs:131): the first stream
     event must be Started; anything else panics upstream. *)
  let execute_events ~execute =
    match execute () with
    | Error err -> failwith ("execute cell: " ^ err)
    | Ok (first_event, stream) -> (
        match first_event with
        | Some (`Started cell_id) -> (cell_id, stream)
        | Some _ | None ->
            failwith
              "expected execution admission before its outcome")
end

let deepened_occurrences = 22
