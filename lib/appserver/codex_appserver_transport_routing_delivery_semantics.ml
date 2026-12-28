(* Completeness deepening round 21 (appserver line): executable
   outbound routing/delivery state machine for app-server/src/
   transport.rs (openai/codex 52baeae), covering the 17 census
   entries in transport_tests.rs and the 4 registration entries in
   message_processor_initialize_tests.rs that stayed Blocked on
   multi-connection writer queues / registration-broadcast join.

   Mirrored rules: a ConnectionRouting publishes its DeliveryPolicy
   exactly once (after the initialize reply send returns); only the
   publisher's OpenBroadcasts token opens broadcasts.  Before
   publication only targeted messages pass, with stable defaults
   (no experimental API, no opt-outs).  Broadcasts require an open
   policy; experimental notifications require the capability;
   opt-outs match exact notification method names only and never
   apply to server requests.  Approval requests strip
   additionalPermissions for non-experimental recipients.
   Optional progress notifications (thread/search/partial reserves
   1 slot, item/mcpToolCall/progress reserves MCP_INPUT_SLOTS=2)
   are dropped rather than disconnecting a slow connection.
   Required messages disconnect a full disconnect-on-full writer,
   and wait (pending) on a stdio-style writer.  Broadcast
   recipients are snapshotted before any writer wait, so a client
   joining mid-broadcast starts with the next broadcast.
   Registration order: embedded clients open broadcasts before
   connection registration; JSON clients receive targeted startup
   messages first and open broadcasts only after registration.
   Live sockets stay pending per COVERAGE.md.  ococ overlap
   registered only. *)

module J = Codex_json

let transcribed_modules =
  [
    ("app-server/src/transport.rs", 268);
    ("app-server/src/transport_tests.rs", 662);
    ("app-server/src/message_processor_initialize_tests.rs", 335);
  ]

(* The first elicitation can publish both a thread status change
   and the input request. *)
let mcp_input_slots = 2

(* ---------- delivery policy / connection routing ---------- *)

type delivery_policy = {
  experimental_api : bool;
  opted_out : string list;
  broadcasts_open : bool ref;
}

let delivery_policy_new ~experimental_api ~opted_out =
  { experimental_api; opted_out; broadcasts_open = ref false }

let policy_opts_out policy method_ = List.mem method_ policy.opted_out

type connection_routing = { published : delivery_policy option ref }

let connection_routing_new () = { published = ref None }

type open_broadcasts = { policy : delivery_policy }

(* Publish succeeds exactly once; a second publish is refused and
   yields no token. *)
let routing_publish routing policy =
  match !(routing.published) with
  | Some _ -> None
  | None ->
      routing.published := Some policy;
      Some { policy }

let open_broadcasts token = token.policy.broadcasts_open := true

let routing_ready ~experimental_api ~opted_out =
  let routing = connection_routing_new () in
  let policy = delivery_policy_new ~experimental_api ~opted_out in
  (match routing_publish routing policy with
   | Some token -> open_broadcasts token
   | None -> ());
  routing

(* ---------- messages ---------- *)

type message_kind =
  | Notification of { method_ : string }
  | Approval_request
  | Other_message

type message = { kind : message_kind; payload : J.t }

(* Experimental notification methods (common.rs #[experimental]);
   everything else is stable, including auth-recovery, account and
   remote-control status notifications. *)
let notification_experimental_reason method_ =
  match method_ with
  | "thread/realtime/started" -> Some "thread/realtime/started"
  | "project/changed" -> Some "project/changed"
  | "thread/search/partial" -> Some "thread/search/partial"
  | "thread/prediction/updated" -> Some "thread/prediction/updated"
  | "thread/queue/changed" -> Some "thread/queue/changed"
  | "thread/project/updated" -> Some "thread/project/updated"
  | "thread/environment/connected" -> Some "thread/environment/connected"
  | "thread/environment/disconnected" -> Some "thread/environment/disconnected"
  | "thread/settings/updated" -> Some "thread/settings/updated"
  | "thread/sample/textDelta" -> Some "thread/sample/textDelta"
  | "autoApprovalReview/strictReviewRequired" ->
      Some "autoApprovalReview/strictReviewRequired"
  | "process/outputDelta" -> Some "process/outputDelta"
  | "process/exited" -> Some "process/exited"
  | "mcpServer/event/stream/notification" ->
      Some "mcpServer/event/stream/notification"
  | "turn/moderationMetadata" -> Some "turn/moderationMetadata"
  | _ -> None

(* Optional progress leaves reserved room for required messages. *)
let reserved_slots = function
  | Notification { method_ = "thread/search/partial" } -> Some 1
  | Notification { method_ = "item/mcpToolCall/progress" } ->
      Some mcp_input_slots
  | _ -> None

let notification_message method_ payload =
  { kind = Notification { method_ }; payload }

(* ---------- connections ---------- *)

type connection = {
  id : int;
  capacity : int;
  queue : message list ref;
  writer_closed : bool ref;
  routing : connection_routing;
  disconnect_on_full : bool;
  disconnected : bool ref;
}

let connection_new ~id ~capacity ~routing ~disconnect_on_full =
  {
    id;
    capacity;
    queue = ref [];
    writer_closed = ref false;
    routing;
    disconnect_on_full;
    disconnected = ref false;
  }

let queue_length connection = List.length !(connection.queue)
let queue_capacity_remaining connection = connection.capacity - queue_length connection

let drain_one connection =
  match !(connection.queue) with
  | [] -> None
  | first :: rest ->
      connection.queue := rest;
      Some first

type audience = Targeted | Broadcast

type recipient = {
  connection : connection;
  experimental_api : bool;
}

(* OutboundConnectionState::select.  Before publication only
   targeted messages can pass, with stable defaults. *)
let select connection audience message =
  let policy = !(connection.routing.published) in
  let broadcasts_open =
    match policy with
    | Some policy -> !(policy.broadcasts_open)
    | None -> false
  in
  if audience = Broadcast && not broadcasts_open then None
  else
    let experimental_api =
      match policy with Some policy -> policy.experimental_api | None -> false
    in
    match message.kind with
    | Notification { method_ } ->
        if
          (not experimental_api)
          && notification_experimental_reason method_ <> None
        then None
        else if
          match policy with
          | Some policy ->
              policy.opted_out <> [] && policy_opts_out policy method_
          | None -> false
        then None
        else Some { connection; experimental_api }
    | Approval_request | Other_message ->
        (* Method opt-outs only apply to notifications. *)
        Some { connection; experimental_api }

(* strip_experimental_fields: additionalPermissions is removed for
   non-experimental recipients, per recipient. *)
let strip_experimental_fields payload =
  match payload with
  | J.Object fields ->
      J.Object
        (List.map
           (fun (key, value) ->
             if key = "params" then
               match value with
               | J.Object params ->
                   ( key,
                     J.Object
                       (List.filter
                          (fun (name, _) -> name <> "additionalPermissions")
                          params) )
               | other -> (key, other)
             else (key, value))
           fields)
  | other -> other

type send_outcome =
  | Delivered
  | Dropped_reserved
  | Disconnected
  | Waiting

(* send_message_to_connection, with the async wait represented as
   [Waiting]: the caller drains the writer and retries the same
   recipient, mirroring writer.send().await on stdio connections. *)
let send_to_recipient recipient message =
  let connection = recipient.connection in
  let message =
    if (not recipient.experimental_api) && message.kind = Approval_request then
      { message with payload = strip_experimental_fields message.payload }
    else message
  in
  match reserved_slots message.kind with
  | Some slots ->
      if queue_capacity_remaining connection <= slots then Dropped_reserved
      else if !(connection.writer_closed) then begin
        connection.disconnected := true;
        Disconnected
      end
      else begin
        connection.queue := !(connection.queue) @ [ message ];
        Delivered
      end
  | None ->
      if !(connection.writer_closed) then begin
        connection.disconnected := true;
        Disconnected
      end
      else if queue_capacity_remaining connection > 0 then begin
        connection.queue := !(connection.queue) @ [ message ];
        Delivered
      end
      else if connection.disconnect_on_full then begin
        connection.disconnected := true;
        Disconnected
      end
      else Waiting

type route_outcome =
  | Routed of send_outcome
  | Filtered
  | No_such_connection

(* route_outgoing_envelope, targeted arm.  Filtering runs before
   any disconnect decision, so a muted message on a full writer
   neither delivers nor disconnects. *)
let route_to_connection connections ~id message =
  match List.find_opt (fun c -> c.id = id) connections with
  | None -> No_such_connection
  | Some connection -> (
      match select connection Targeted message with
      | None -> Filtered
      | Some recipient -> Routed (send_to_recipient recipient message))

(* Broadcast recipients are collected before any send, so a client
   that joins (opens broadcasts) during a writer wait starts with
   the next broadcast.  [pending] holds the snapshotted recipients
   still waiting on a full stdio-style writer. *)
type broadcast_state = {
  pending : (recipient * message) list;
  outcomes : (int * send_outcome) list;
}

let broadcast_snapshot connections message =
  List.filter_map
    (fun connection -> select connection Broadcast message)
    connections

let route_broadcast connections message =
  let recipients = broadcast_snapshot connections message in
  let rec go pending outcomes = function
    | [] -> { pending = List.rev pending; outcomes = List.rev outcomes }
    | recipient :: rest -> (
        match send_to_recipient recipient message with
        | Waiting -> go ((recipient, message) :: pending) outcomes rest
        | outcome -> go pending ((recipient.connection.id, outcome) :: outcomes) rest)
  in
  go [] [] recipients

let resume_broadcast state =
  let rec go pending outcomes = function
    | [] -> { pending = List.rev pending; outcomes }
    | (recipient, message) :: rest -> (
        match send_to_recipient recipient message with
        | Waiting -> go ((recipient, message) :: pending) outcomes rest
        | outcome ->
            go pending (outcomes @ [ (recipient.connection.id, outcome) ]) rest)
  in
  go [] state.outcomes state.pending

(* ---------- registration order ---------- *)

type registration_kind = Embedded | Json

type registration_step =
  | Publish_policy
  | Open_broadcasts
  | Targeted_startup_messages
  | Connection_registration

(* Embedded startup may broadcast during registration; JSON startup
   queues targeted messages for the joining client before it can
   receive broadcasts, opening only after registration. *)
let registration_steps = function
  | Embedded ->
      [ Publish_policy; Open_broadcasts; Connection_registration ]
  | Json ->
      [
        Publish_policy;
        Targeted_startup_messages;
        Connection_registration;
        Open_broadcasts;
      ]
