(* Completeness deepening round 8 (2026-12-24, tools line):
   pub type/const layer (see
   Codex_exec_server_protocol_types_semantics for the census:
   1,048 occurrences, 383 absent).  This module bodies the 52
   occurrences in the code-mode family: code-mode 7,
   code-mode-host 12, code-mode-protocol 19,
   code-mode-runtime 14 (upstream codex 52baeae).  Trait
   defaults, enum defaults, serde tags/renames, generation
   cell-id mapping and error wording are upstream-verbatim;
   host-owned async/V8/gRPC effects (sessions, delegates,
   channels, permits, isolates) are parameters.  ococ overlap:
   registered only, no replacement. *)

module Json = Codex_json

(* ---- code-mode-protocol session.rs: future aliases,
   CodeModeSessionCellExecutionLimits, CodeModeOutputTruncation,
   CodeModeSessionOptions, CodeModeSessionDelegate,
   CodeModeSessionProvider ---- *)

type 'a code_mode_session_result_future = unit -> ('a, string) result
type 'a code_mode_session_provider_future =
  'a code_mode_session_result_future

type tool_invocation_future = Json.t code_mode_session_result_future
type notification_future = unit code_mode_session_result_future

type code_mode_session_cell_execution_limits = {
  max_yield_time_ms : int option;
  max_heap_size_bytes : int option;
}

let code_mode_session_cell_execution_limits_default =
  { max_yield_time_ms = None; max_heap_size_bytes = None }

(* Client (default): caller applies its own budget.  Server:
   host applies the observation budget before transmitting. *)
type code_mode_output_truncation = Client | Server

let code_mode_output_truncation_default = Client

type code_mode_session_options = {
  cell_execution_limits : code_mode_session_cell_execution_limits;
  output_truncation : code_mode_output_truncation;
  heartbeat_interval_s : int;
}

let code_mode_session_options_default =
  {
    cell_execution_limits = code_mode_session_cell_execution_limits_default;
    output_truncation = code_mode_output_truncation_default;
    heartbeat_interval_s = 0;
  }

(* CodeModeNestedToolCall (runtime.rs) *)
type code_mode_tool_kind = Function | Freeform

let code_mode_tool_kind_to_string = function
  | Function -> "function"
  | Freeform -> "freeform"

let code_mode_tool_kind_of_string = function
  | "function" -> Some Function
  | "freeform" -> Some Freeform
  | _ -> None

type code_mode_nested_tool_call = {
  cell_id : string;
  runtime_tool_call_id : string;
  tool_name : string;
  tool_kind : code_mode_tool_kind;
  input : Json.t option;
}

let code_mode_nested_tool_call_to_json call =
  Json.Object
    [
      ("cell_id", Json.String call.cell_id);
      ("runtime_tool_call_id", Json.String call.runtime_tool_call_id);
      ("tool_name", Json.String call.tool_name);
      ("tool_kind", Json.String (code_mode_tool_kind_to_string call.tool_kind));
      ("input", match call.input with Some v -> v | None -> Json.Null);
    ]

(* CodeModeSessionDelegate: host callbacks owned by one
   execution; cell_closed fires at the terminal state. *)
type code_mode_session_delegate = {
  invoke_tool : code_mode_nested_tool_call -> tool_invocation_future;
  notify : string -> string -> string -> notification_future;
  cell_closed : string -> unit;
}

(* CodeModeSessionProvider with upstream trait defaults:
   availability Ok, metrics Unsupported, default options,
   limits only when default, server truncation rejected. *)
type 'session code_mode_session_provider = {
  availability : unit -> (unit, string) result;
  sample_process_metrics : unit -> (Json.t, string) result;
  create_session : unit -> ('session, string) result;
  default_session_options : unit -> code_mode_session_options;
  create_session_with_limits :
    code_mode_session_cell_execution_limits -> ('session, string) result;
  create_session_with_options :
    code_mode_session_options -> ('session, string) result;
}

let code_mode_session_provider_make ~create_session =
  let create_session_with_limits limits =
    if limits = code_mode_session_cell_execution_limits_default then
      create_session ()
    else Error "code-mode session provider does not support resource limits"
  in
  {
    availability = (fun () -> Ok ());
    sample_process_metrics = (fun () -> Ok (Json.String "unsupported"));
    create_session;
    default_session_options = (fun () -> code_mode_session_options_default);
    create_session_with_limits;
    create_session_with_options =
      (fun options ->
        match options.output_truncation with
        | Client -> create_session_with_limits options.cell_execution_limits
        | Server ->
            Error
              "code-mode session provider does not support server output \
               truncation");
  }

(* ---- code-mode-protocol catalog.rs / description.rs /
   process_metrics.rs / response.rs / runtime.rs / grpc ---- *)

(* ToolCatalogFormat: Legacy is the default. *)
type tool_catalog_format = Legacy | Structured

let tool_catalog_format_default = Legacy

(* CodeModeProcessMetrics: process_start_time_seconds is a
   Unix timestamp, stable for the process. *)
type code_mode_process_metrics = {
  process_id : int;
  process_start_time_seconds : float;
  cpu_seconds_total : float;
  resident_memory_bytes : int;
}

(* CodeModeProcessMetricsSample: Unsupported (capability) and
   NotRunning (owner knows no host runs; never inferred from
   an RPC status) are distinct from a failed sample. *)
type code_mode_process_metrics_sample =
  | Unsupported
  | Not_running
  | Snapshot of code_mode_process_metrics

(* FunctionCallOutputContentItem: serde tag = "type",
   rename_all = "snake_case"; image detail omitted when None. *)
type function_call_output_content_item =
  | Input_text of { text : string }
  | Input_image of { image_url : string; detail : string option }
  | Input_audio of { audio_url : string }

let function_call_output_content_item_to_json = function
  | Input_text { text } ->
      Json.Object
        [ ("type", Json.String "input_text"); ("text", Json.String text) ]
  | Input_image { image_url; detail } ->
      Json.Object
        ([ ("type", Json.String "input_image");
           ("image_url", Json.String image_url) ]
        @ match detail with
          | Some detail -> [ ("detail", Json.String detail) ]
          | None -> [])
  | Input_audio { audio_url } ->
      Json.Object
        [ ("type", Json.String "input_audio");
          ("audio_url", Json.String audio_url) ]

let function_call_output_content_item_of_json json =
  match Json.member "type" json with
  | Some (Json.String "input_text") -> (
      match Json.member "text" json with
      | Some (Json.String text) -> Some (Input_text { text })
      | _ -> None)
  | Some (Json.String "input_image") -> (
      match Json.member "image_url" json with
      | Some (Json.String image_url) ->
          let detail =
            match Json.member "detail" json with
            | Some (Json.String detail) -> Some detail
            | _ -> None
          in
          Some (Input_image { image_url; detail })
      | _ -> None)
  | Some (Json.String "input_audio") -> (
      match Json.member "audio_url" json with
      | Some (Json.String audio_url) -> Some (Input_audio { audio_url })
      | _ -> None)
  | _ -> None

(* WaitToPendingRequest *)
type wait_to_pending_request = { cell_id : string }

let wait_to_pending_request_to_json request =
  Json.Object [ ("cell_id", Json.String request.cell_id) ]

(* ExecuteToPendingOutcome / WaitToPendingOutcome: externally
   tagged enums; Completed/LiveCell/MissingCell carry a
   RuntimeResponse (host-shaped Json.t here). *)
type execute_to_pending_outcome =
  | Pending of {
      cell_id : string;
      content_items : function_call_output_content_item list;
      pending_tool_call_ids : string list;
    }
  | Completed of Json.t

let execute_to_pending_outcome_to_json = function
  | Pending { cell_id; content_items; pending_tool_call_ids } ->
      Json.Object
        [
          ( "Pending",
            Json.Object
              [
                ("cell_id", Json.String cell_id);
                ( "content_items",
                  Json.Array
                    (List.map function_call_output_content_item_to_json
                       content_items) );
                ( "pending_tool_call_ids",
                  Json.Array
                    (List.map (fun id -> Json.String id) pending_tool_call_ids)
                );
              ] );
        ]
  | Completed response -> Json.Object [ ("Completed", response) ]

type wait_to_pending_outcome =
  | Live_cell of execute_to_pending_outcome
  | Missing_cell of Json.t

let wait_to_pending_outcome_to_json = function
  | Live_cell outcome ->
      Json.Object [ ("LiveCell", execute_to_pending_outcome_to_json outcome) ]
  | Missing_cell response -> Json.Object [ ("MissingCell", response) ]

(* RESULT_BUFFERED_FOR_NS_METADATA (grpc/mod.rs): decimal
   nanoseconds a completed result was buffered before a wait
   or terminate retrieved it; omitted when none retrieved. *)
let result_buffered_for_ns_metadata = "codex-code-mode-result-buffered-for-ns"

(* ---- code-mode disabled.rs / grpc_session ---- *)

(* DisabledCodeModeSessionProvider: every entry point rejects
   with the same wording; limits delegate to create_session. *)
let disabled_code_mode_session_provider : unit code_mode_session_provider =
  let reject () = Error "code-mode host is disabled" in
  {
    availability = reject;
    sample_process_metrics =
      (fun () -> Ok (Json.String "unsupported"));
    create_session = reject;
    default_session_options = (fun () -> code_mode_session_options_default);
    create_session_with_limits = (fun _limits -> reject ());
    create_session_with_options = (fun _options -> reject ());
  }

(* GenerationDelegate: generation 1 keeps cell ids bare, later
   generations prefix "g<generation>:"; remote ids must carry
   the current prefix or belong to a stale generation. *)
type generation_delegate = {
  delegate : code_mode_session_delegate;
  generation : int;
}

let public_cell_id generation cell_id =
  if generation = 1 then cell_id
  else Printf.sprintf "g%d:%s" generation cell_id

let remote_cell_id generation cell_id =
  if generation = 1 then Ok cell_id
  else
    let prefix = Printf.sprintf "g%d:" generation in
    if
      String.length cell_id >= String.length prefix
      && String.sub cell_id 0 (String.length prefix) = prefix
    then
      Ok
        (String.sub cell_id (String.length prefix)
           (String.length cell_id - String.length prefix))
    else Error "cell belongs to a stale code-mode host generation"

let generation_delegate_as_delegate generation_delegate =
  let generation = generation_delegate.generation in
  let delegate = generation_delegate.delegate in
  {
    invoke_tool =
      (fun invocation ->
        delegate.invoke_tool
          { invocation with cell_id = public_cell_id generation invocation.cell_id });
    notify =
      (fun call_id cell_id text ->
        delegate.notify call_id (public_cell_id generation cell_id) text);
    cell_closed =
      (fun cell_id -> delegate.cell_closed (public_cell_id generation cell_id));
  }

(* GrpcCallKind: Admission may start/replace the host;
   Observation samples without extending its lifetime. *)
type grpc_call_kind = Admission | Observation

let grpc_call_kind_may_start_host = function
  | Admission -> true
  | Observation -> false

let grpc_call_kind_extends_lifetime = function
  | Admission -> true
  | Observation -> false

(* WaitSlot: one active wait per slot, serialized by its lock. *)
type wait_slot = { active : bool ref }

let wait_slot_new () = { active = ref false }

let wait_slot_try_acquire slot =
  if !(slot.active) then false
  else (
    slot.active := true;
    true)

let wait_slot_release slot = slot.active := false

(* SharedTransport: Url lazily builds and caches a client per
   bound factory; Connected returns the supplied client. *)
type 'client shared_transport =
  | Url of {
      endpoint : string;
      cached : (string * 'client) option ref;
    }
  | Connected of 'client

let shared_transport_new endpoint = Url { endpoint; cached = ref None }
let shared_transport_connected client = Connected client

let shared_transport_client ~bound_factory ~connect = function
  | Connected client -> Ok client
  | Url { endpoint; cached } -> (
      match !cached with
      | Some (factory, client) when factory = bound_factory -> Ok client
      | _ -> (
          match connect endpoint bound_factory with
          | Ok client ->
              cached := Some (bound_factory, client);
              Ok client
          | Error _ as error -> error))

(* GrpcCodeModeSessionProvider: transport plus completion
   permits and the shared next-generation counter (reloaded
   threads share it rather than reusing a cell namespace). *)
type 'client grpc_code_mode_session_provider = {
  transport : 'client shared_transport;
  completion_permits : int ref;
  next_generation : int ref;
}

let grpc_code_mode_session_provider_next_generation provider =
  incr provider.next_generation;
  !(provider.next_generation)

(* ReconnectableSession: binding is opened lazily under a
   single opening permit; the negotiated output-truncation
   mode belongs to the logical session and survives shutdown
   releasing the binding; unset reads as the default (Client). *)
type 'session reconnectable_session = {
  options : code_mode_session_options;
  binding : ('session * int) option ref;
  output_truncation : code_mode_output_truncation option ref;
  opening : bool ref;
  shutdown_requested : bool ref;
}

let reconnectable_session_new options =
  {
    options;
    binding = ref None;
    output_truncation = ref None;
    opening = ref false;
    shutdown_requested = ref false;
  }

let reconnectable_session_output_truncation session =
  match !(session.output_truncation) with
  | Some mode -> mode
  | None -> code_mode_output_truncation_default

let reconnectable_session_publish session binding negotiated_mode =
  session.binding := Some binding;
  (match !(session.output_truncation) with
   | None -> session.output_truncation := Some negotiated_mode
   | Some _ -> ());
  session.opening := false

let reconnectable_session_shutdown session =
  session.shutdown_requested := true;
  session.binding := None

(* ---- code-mode-host ---- *)

(* CodeModeProcessMetricsCollector: bounded read-only
   observation captured before sandbox entry. *)
type code_mode_process_metrics_collector =
  unit -> (code_mode_process_metrics, string) result

(* GrpcDelegate: weak session; a dead session rejects with
   "code-mode session is closed" before any permit is taken. *)
type 'session grpc_delegate = { session : 'session option ref }

let grpc_delegate_upgrade delegate =
  match !(delegate.session) with
  | Some session -> Ok session
  | None -> Error "code-mode session is closed"

(* EventSender: bounded queue (MAX_PENDING_DELEGATE_CALLS * 2
   + MAX_ACTIVE_CELLS permits); writer exit or a failed output
   send cancels the closed token. *)
type 'event event_sender = {
  queue : 'event list ref;
  permits : int ref;
  closed : bool ref;
}

let event_sender_new permits =
  { queue = ref []; permits = ref permits; closed = ref false }

let event_sender_send sender event =
  if !(sender.closed) then Error "closed"
  else if !(sender.permits) <= 0 then Error "no permit"
  else (
    decr sender.permits;
    sender.queue := !(sender.queue) @ [ event ];
    Ok ())

let event_sender_close sender = sender.closed := true

(* GrpcCodeModeHost: leased sessions over gRPC, static tool
   preloads, optional process metrics. *)
type 'state grpc_code_mode_host = {
  state : 'state;
  tool_preloads : string list;
  process_metrics : code_mode_process_metrics_collector option;
}

(* ExecutionState / ToolSubscription / PendingInvocation
   (grpc/session.rs) *)
type execution_state = {
  execution_id : string;
  traceparent : string option;
  tool_call_sequence : int;
}

type tool_subscription = { id : string; filters : string list }

type pending_invocation = { subscription_id : string }

(* ActiveWait / WaitRegistration (grpc/waits.rs): yield and
   cancellation are separate tokens; retirement is its own. *)
type active_wait = {
  cancellation : bool ref;
  yield_signal : bool ref;
  retired : bool ref;
}

let active_wait_new () =
  {
    cancellation = ref false;
    yield_signal = ref false;
    retired = ref false;
  }

type wait_registration = { session_id : string; id : string; wait : active_wait }

let wait_registration_yield registration =
  registration.wait.yield_signal := true

let wait_registration_cancel registration =
  registration.wait.cancellation := true

let wait_registration_retire registration =
  registration.wait.retired := true

(* Test-support delegates (tests/support): HostHarness owns
   the child process and endpoint; LargeToolResultDelegate
   gates on started/release semaphores; RecordingDelegate
   records results, invocations, notifications and closures. *)
type host_harness = { endpoint : string; child_alive : bool ref }

type large_tool_result_delegate = {
  started : int ref;
  release : int ref;
}

type recording_delegate = {
  results_by_input : (string * Json.t) list ref;
  invocations : code_mode_nested_tool_call list ref;
  notifications : (string * string * string) list ref;
  notification_delivered : int ref;
  closed_cells : string list ref;
}

let recording_delegate_new () =
  {
    results_by_input = ref [];
    invocations = ref [];
    notifications = ref [];
    notification_delivered = ref 0;
    closed_cells = ref [];
  }

let recording_delegate_as_delegate recording ~result_for =
  {
    invoke_tool =
      (fun invocation ->
        recording.invocations := !(recording.invocations) @ [ invocation ];
        fun () -> Ok (result_for invocation));
    notify =
      (fun call_id cell_id text ->
        recording.notifications :=
          !(recording.notifications) @ [ (call_id, cell_id, text) ];
        incr recording.notification_delivered;
        fun () -> Ok ());
    cell_closed =
      (fun cell_id ->
        recording.closed_cells := !(recording.closed_cells) @ [ cell_id ]);
  }

(* ---- code-mode-runtime ---- *)

(* ToolPreload (service.rs): trusted JS installed in cells
   exposing the named nested tool, evaluated before the cell
   module in the same V8 context. *)
type tool_preload = {
  tool : string;
  tool_name : string;
  tool_namespace : string option;
  source : string;
}

(* CellEventFuture (cell_actor/types.rs) *)
type cell_event_future = unit -> (Json.t, string) result

(* CellHost / SessionRuntimeDelegate: session-owned callbacks;
   closed must not return until routing to the cell stops. *)
type cell_host = {
  invoke_tool : Json.t -> (Json.t, string) result;
  notify : string -> string -> (unit, string) result;
  commit_completion : (string * Json.t) list -> Json.t -> Json.t;
  closed : unit -> unit;
}

type session_runtime_delegate = {
  invoke_tool : Json.t -> (Json.t, string) result;
  notify : string -> string -> string -> (unit, string) result;
  cell_closed : string -> unit;
}

(* CellCommand: observe the next frontier, reply on the
   oneshot. *)
type cell_command =
  | Observe of {
      observation : Json.t;
      response : (Json.t, string) result -> unit;
    }

(* CollectedOutput: retained items plus loss gaps, private
   until rendered after the observation budget. *)
type collected_output = { items : Json.t list; gaps : Json.t list }

let collected_output_default = { items = []; gaps = [] }

(* RuntimeEventSender / RuntimeEventReceiver: legacy unbounded
   vs bounded channel ends. *)
type 'event runtime_event_sender =
  | Legacy_sender of ('event -> unit)
  | Bounded_sender of ('event -> (unit, string) result)

type 'event runtime_event_receiver =
  | Legacy_receiver of (unit -> 'event option)
  | Bounded_receiver of (unit -> 'event option)

let runtime_event_sender_send sender event =
  match sender with
  | Legacy_sender send ->
      send event;
      Ok ()
  | Bounded_sender send -> send event

let runtime_event_receiver_recv = function
  | Legacy_receiver recv -> recv ()
  | Bounded_receiver recv -> recv ()

(* PendingRuntimeMode: PauseUntilResumed in production;
   Continue exists only under cfg(test). *)
type pending_runtime_mode = Continue_for_test | Pause_until_resumed

(* ObserveMode: yield after a duration, or the pending
   frontier. *)
type observe_mode = Yield_after of float | Pending_frontier

(* CreateCellRequest: transport-neutral; the owning session
   assigns the cell id on admission. *)
type create_cell_request = {
  output_truncation : code_mode_output_truncation;
  tool_call_id : string;
  enabled_tools : Json.t;
  tool_preloads : tool_preload list;
  source : string;
}

(* OutputReservation / QueuedOutput (ui/transport.rs): a turn
   or close reservation holds its permit; rejected holds the
   permit only to release it. *)
type output_reservation =
  | Turn_reservation
  | Close_reservation of { retired : bool ref }
  | Rejected_reservation

type queued_output = {
  packets : Json.t list;
  reservation : output_reservation;
}

(* IsolateExecutionWatchdog (ui/watchdog.rs): observer plus
   the watchdog thread handle, joined on drop. *)
type isolate_execution_watchdog = {
  observer : string;
  thread : (unit -> unit) option ref;
}

let isolate_execution_watchdog_disarm watchdog =
  match !(watchdog.thread) with
  | Some join ->
      watchdog.thread := None;
      join ()
  | None -> ()

let bodied_occurrences = 52
