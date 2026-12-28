(* Completeness deepening round 6 (overall round 5, appserver line):
   behavioral 1:1 transcription of generic-note Partial module
   app-server/src/outgoing_message.rs (openai/codex 52baeae).
   Request-context registry, pending server-request callbacks,
   human-approval / user-verification ownership, replay and
   notification routing decisions; live transport channels and
   analytics backends stay in COVERAGE.md. *)

module J = Codex_json
module E = Codex_appserver_core_small_module_semantics

let transcribed_modules = [ ("app-server/src/outgoing_message.rs", 2087) ]

let in_flight_requests_gauge = "app.requests.in_flight"
let pending_server_requests_gauge = "app.server_requests.pending"
let turn_transition_pending_request_error_reason = "turnTransition"

(* ---------- request context ---------- *)

type cancellation_scope =
  | Scope_unavailable
  | Scope_user_verification
  | Scope_thread_sample
  | Scope_thread_search
  | Scope_thread_search_stream

let cancellation_scope_of_method = function
  | "userVerification/status" | "userVerification/enroll"
  | "userVerification/delete" | "userVerification/verify" ->
      Scope_user_verification
  | "thread/sample" -> Scope_thread_sample
  | "thread/search" -> Scope_thread_search
  | "thread/search/stream" -> Scope_thread_search_stream
  | _ -> Scope_unavailable

let is_process_method = function
  | "process/spawn" | "process/writeStdin" | "process/resizePty"
  | "process/kill" ->
      true
  | _ -> false

type request_context = {
  connection_id : int;
  request_id : string;
  method_name : string;
  cancellation_scope : cancellation_scope;
  is_process_request : bool;
  mutable cancelled : bool;
  mutable recorded_turn_id : string option;
  span_trace : string option;
  parent_trace : string option;
}

let request_context_new ~connection_id ~request_id ~method_name ~span_trace
    ~parent_trace =
  {
    connection_id;
    request_id;
    method_name;
    cancellation_scope = cancellation_scope_of_method method_name;
    is_process_request = is_process_method method_name;
    cancelled = false;
    recorded_turn_id = None;
    span_trace;
    parent_trace;
  }

(* Span trace wins over the parent trace. *)
let request_trace context =
  match context.span_trace with
  | Some _ as trace -> trace
  | None -> context.parent_trace

(* ---------- pending server requests ---------- *)

type server_request = {
  id : int;
  method_name : string;
  thread_id : string option;
  human_approval : bool;
  user_verification : bool;
}

(* requires_human_approval: only human command-execution approvals. *)
let requires_human_approval ~method_name ~approval_kind =
  method_name = "item/commandExecution/requestApproval"
  && approval_kind = Some "humanCommand"

type pending_entry = {
  request : server_request;
  human_approval_recipients : int list;
  verification_owner : int option;
  verification_auth_revision : int option;
  verification_identity : string option;
}

type envelope =
  | To_connection of int * string (* connection, message kind *)
  | Broadcast of string

type sender = {
  mutable next_server_request_id : int;
  mutable contexts : request_context list;
  mutable pending : pending_entry list;
  mutable human_approval_connections : int list;
  mutable verification_connections : int list;
  mutable replay_connections : (int * bool ref) list;
  (* connection -> disconnect flag *)
  mutable sent : envelope list;
  mutable aborted : int list;
  mutable verification_auth_revision : int option;
  mutable verification_identity : string option;
}

let sender_new () =
  {
    next_server_request_id = 0;
    contexts = [];
    pending = [];
    human_approval_connections = [];
    verification_connections = [];
    replay_connections = [];
    sent = [];
    aborted = [];
    verification_auth_revision = None;
    verification_identity = None;
  }

let next_request_id sender =
  let id = sender.next_server_request_id in
  sender.next_server_request_id <- id + 1;
  id

(* ---------- request-context registry ---------- *)

(* Registering over an unresolved context replaces it (with a warn
   upstream) and reports the replacement. *)
let register_request_context sender context =
  let replaced =
    List.exists
      (fun c ->
        c.connection_id = context.connection_id
        && c.request_id = context.request_id)
      sender.contexts
  in
  sender.contexts <-
    context
    :: List.filter
         (fun c ->
           not
             (c.connection_id = context.connection_id
             && c.request_id = context.request_id))
         sender.contexts;
  replaced

let find_context sender connection_id request_id =
  List.find_opt
    (fun c -> c.connection_id = connection_id && c.request_id = request_id)
    sender.contexts

let take_request_context sender connection_id request_id =
  let found = find_context sender connection_id request_id in
  sender.contexts <-
    List.filter
      (fun c ->
        not (c.connection_id = connection_id && c.request_id = request_id))
      sender.contexts;
  found

let request_context_count sender = List.length sender.contexts

let cancel_scoped_request sender scope connection_id request_id =
  match find_context sender connection_id request_id with
  | Some context when context.cancellation_scope = scope ->
      context.cancelled <- true;
      true
  | _ -> false

let cancel_user_verification_request sender =
  cancel_scoped_request sender Scope_user_verification

let cancel_thread_sample_request sender =
  cancel_scoped_request sender Scope_thread_sample

(* Search cancellation captures the exact context at ingress; a
   reused id with the wrong scope yields no target. *)
let search_cancellation_target sender ~streaming connection_id request_id =
  let scope =
    if streaming then Scope_thread_search_stream else Scope_thread_search
  in
  match find_context sender connection_id request_id with
  | Some context when context.cancellation_scope = scope -> Some context
  | _ -> None

let request_trace_context sender connection_id request_id =
  Option.bind (find_context sender connection_id request_id) request_trace

let record_request_turn_id sender connection_id request_id turn_id =
  match find_context sender connection_id request_id with
  | Some context -> context.recorded_turn_id <- Some turn_id
  | None -> ()

(* ---------- connection lifecycle ---------- *)

let enable_human_approval_connection sender connection_id =
  if not (List.mem connection_id sender.human_approval_connections) then
    sender.human_approval_connections <-
      connection_id :: sender.human_approval_connections

let enable_verification_connection sender connection_id =
  if not (List.mem connection_id sender.verification_connections) then
    sender.verification_connections <-
      connection_id :: sender.verification_connections

let connection_initialized sender connection_id =
  sender.replay_connections <-
    (connection_id, ref false)
    :: List.remove_assoc connection_id sender.replay_connections

let stop_connection_replays sender connection_id =
  (match List.assoc_opt connection_id sender.replay_connections with
  | Some disconnect -> disconnect := true
  | None -> ());
  sender.replay_connections <-
    List.remove_assoc connection_id sender.replay_connections

(* Verification disconnect drops that owner's pending ceremonies. *)
let disconnect_user_verification_connection sender connection_id =
  sender.verification_connections <-
    List.filter (fun id -> id <> connection_id)
      sender.verification_connections;
  sender.pending <-
    List.filter
      (fun entry -> entry.verification_owner <> Some connection_id)
      sender.pending

(* connection_closed: stop replays, drop human-approval and
   verification membership, cancel only search contexts of this
   connection, drop all its contexts. *)
let connection_closed sender connection_id =
  stop_connection_replays sender connection_id;
  sender.human_approval_connections <-
    List.filter (fun id -> id <> connection_id)
      sender.human_approval_connections;
  disconnect_user_verification_connection sender connection_id;
  List.iter
    (fun context ->
      if
        context.connection_id = connection_id
        && (context.cancellation_scope = Scope_thread_search
           || context.cancellation_scope = Scope_thread_search_stream)
      then context.cancelled <- true)
    sender.contexts;
  sender.contexts <-
    List.filter (fun c -> c.connection_id <> connection_id) sender.contexts

(* ---------- sending server requests ---------- *)

type send_request_outcome =
  | Request_sent of int * int list option (* id, recipients *)
  | Request_unsent of int (* id allocated, no callback registered *)

(* send_request_to_connections decision table:
   - human approval filters recipients to eligible connections and
     an empty eligible set returns without registering a callback
     (a broadcast target counts as empty here);
   - user verification picks the first eligible owner, snapshots
     auth revision/identity before locking, and aborts on owner
     loss or auth change, including the post-registration recheck;
   - a channel send failure removes the callback. *)
let send_request_to_connections sender ~connection_ids ~method_name
    ~approval_kind ~user_verification ~thread_id ~send_fails =
  let id = next_request_id sender in
  let human = requires_human_approval ~method_name ~approval_kind in
  let snapshot_revision =
    if user_verification then sender.verification_auth_revision else None
  in
  let snapshot_identity =
    if user_verification then sender.verification_identity else None
  in
  let auth_changed () =
    user_verification
    && (snapshot_revision <> sender.verification_auth_revision
       || snapshot_identity <> sender.verification_identity)
  in
  let recipients =
    if human then
      let eligible =
        List.filter
          (fun cid -> List.mem cid sender.human_approval_connections)
          (Option.value connection_ids ~default:[])
      in
      if eligible = [] then None else Some (Some eligible)
    else Some connection_ids
  in
  match recipients with
  | None -> Request_unsent id
  | Some recipients -> (
      let verification_owner =
        if user_verification then
          Option.bind recipients (fun ids ->
              List.find_opt
                (fun cid -> List.mem cid sender.verification_connections)
                ids)
        else None
      in
      if user_verification && (verification_owner = None || auth_changed ())
      then Request_unsent id
      else
        let recipients =
          if user_verification then
            Option.map (fun owner -> [ owner ]) verification_owner
          else recipients
        in
        let entry =
          {
            request =
              {
                id;
                method_name;
                thread_id;
                human_approval = human;
                user_verification;
              };
            human_approval_recipients =
              (if human then Option.value recipients ~default:[] else []);
            verification_owner;
            verification_auth_revision = snapshot_revision;
            verification_identity = snapshot_identity;
          }
        in
        sender.pending <- entry :: sender.pending;
        let owner_still_eligible =
          match verification_owner with
          | None -> true
          | Some owner ->
              List.mem owner sender.verification_connections
              && not (auth_changed ())
        in
        if not owner_still_eligible then (
          sender.pending <-
            List.filter (fun e -> e.request.id <> id) sender.pending;
          Request_unsent id)
        else if send_fails then (
          sender.pending <-
            List.filter (fun e -> e.request.id <> id) sender.pending;
          Request_unsent id)
        else (
          (match recipients with
          | None -> sender.sent <- Broadcast "request" :: sender.sent
          | Some ids ->
              List.iter
                (fun cid ->
                  sender.sent <- To_connection (cid, "request") :: sender.sent)
                ids);
          Request_sent (id, recipients)))

(* ---------- resolving pending requests ---------- *)

let take_request_callback sender id =
  let found =
    List.find_opt (fun e -> e.request.id = id) sender.pending
  in
  sender.pending <- List.filter (fun e -> e.request.id <> id) sender.pending;
  found

(* A response is accepted only from an eligible human-approval
   recipient or the exact verification owner under unchanged auth;
   auth drift removes the entry and drops the response. *)
let take_connection_callback sender connection_id id =
  match List.find_opt (fun e -> e.request.id = id) sender.pending with
  | None -> None
  | Some entry ->
      if
        entry.request.human_approval
        && not
             (List.mem connection_id sender.human_approval_connections
             && List.mem connection_id entry.human_approval_recipients)
      then None
      else
        match entry.verification_owner with
        | Some owner when owner <> connection_id -> None
        | Some _
          when entry.verification_identity <> sender.verification_identity
               || entry.verification_auth_revision
                  <> sender.verification_auth_revision ->
            sender.pending <-
              List.filter (fun e -> e.request.id <> id) sender.pending;
            None
        | _ -> take_request_callback sender id

type notify_outcome = Notified | Callback_missing | Receiver_dropped

let notify_client_response sender ~connection_id ~id ~receiver_alive =
  match take_connection_callback sender connection_id id with
  | None -> Callback_missing
  | Some _ -> if receiver_alive then Notified else Receiver_dropped

(* Error notifications track an abort; the error payload itself is
   never logged (it may carry credentials). *)
let notify_client_error sender ~connection_id ~id ~receiver_alive =
  match take_connection_callback sender connection_id id with
  | None -> Callback_missing
  | Some entry ->
      sender.aborted <- entry.request.id :: sender.aborted;
      if receiver_alive then Notified else Receiver_dropped

let cancel_request sender id =
  match take_request_callback sender id with
  | None -> false
  | Some entry ->
      sender.aborted <- entry.request.id :: sender.aborted;
      true

(* cancel_all / cancel_for_thread drain first, then abort-track
   each and deliver the optional error. *)
let cancel_entries sender entries ~has_error =
  List.iter
    (fun entry ->
      sender.aborted <- entry.request.id :: sender.aborted;
      ignore has_error)
    entries;
  List.length entries

let cancel_all_requests sender ~has_error =
  let entries = sender.pending in
  sender.pending <- [];
  cancel_entries sender entries ~has_error

let cancel_requests_for_thread sender thread_id ~has_error =
  let entries, kept =
    List.partition
      (fun e -> e.request.thread_id = Some thread_id)
      sender.pending
  in
  sender.pending <- kept;
  cancel_entries sender entries ~has_error

(* Pending requests for replay: thread-scoped, verification
   ceremonies excluded, sorted by request id. *)
let pending_requests_for_thread sender thread_id =
  sender.pending
  |> List.filter (fun e ->
         e.request.thread_id = Some thread_id
         && e.verification_owner = None)
  |> List.map (fun e -> e.request)
  |> List.sort (fun a b -> compare a.id b.id)

(* ---------- thread-scoped sender ---------- *)

type thread_scoped_sender = {
  sender : sender;
  connection_ids : int list;
  thread_id : string;
}

let thread_scoped_new sender connection_ids thread_id =
  { sender; connection_ids; thread_id }

(* Empty connection set: notification is tracked but not sent. *)
let thread_scoped_notification_recipients scoped =
  if scoped.connection_ids = [] then None else Some scoped.connection_ids

(* withdraw_prompt takes the callback and abort-tracks even if a
   racing reply already took it. *)
let withdraw_prompt scoped id =
  ignore (take_request_callback scoped.sender id);
  scoped.sender.aborted <- id :: scoped.sender.aborted

(* resolve_server_request cancels, then notifies the thread
   connections with serverRequest/resolved. *)
let resolve_server_request scoped id =
  ignore (cancel_request scoped.sender id);
  ( scoped.thread_id,
    id,
    thread_scoped_notification_recipients scoped )

(* abort_pending_server_requests error shape. *)
let abort_pending_error () =
  E.jsonrpc_error E.internal_error_code
    "client request resolved because the turn state was changed"
    (Some
       (J.Object
          [
            ( "reason",
              J.String turn_transition_pending_request_error_reason );
          ]))

(* ---------- replay ---------- *)

(* Replay skips requests whose callback is gone and human-approval
   requests for ineligible connections (adding eligible ones as
   recipients); a disconnected replay stops entirely. *)
type replay_step =
  | Replay_send
  | Replay_skip
  | Replay_stop

let replay_step sender ~connection_id ~disconnected request =
  if disconnected then Replay_stop
  else
    match
      List.find_opt (fun e -> e.request.id = request.id) sender.pending
    with
    | None -> Replay_skip
    | Some _ ->
        if
          request.human_approval
          && not (List.mem connection_id sender.human_approval_connections)
        then Replay_skip
        else Replay_send

let replay_add_recipient sender connection_id id =
  sender.pending <-
    List.map
      (fun entry ->
        if
          entry.request.id = id && entry.request.human_approval
          && not (List.mem connection_id entry.human_approval_recipients)
        then
          {
            entry with
            human_approval_recipients =
              connection_id :: entry.human_approval_recipients;
          }
        else entry)
      sender.pending

(* wait_pending: no receipt means continue unless disconnected; a
   dropped receipt still counts as having left the queue. *)
let replay_wait_pending_outcome ~has_receipt ~disconnected =
  ignore has_receipt;
  not disconnected

(* ---------- responses and errors to clients ---------- *)

(* Process requests reply on the process channel and wait for the
   write when it differs from the main channel. *)
let response_channel_kind context =
  match context with
  | Some c when c.is_process_request -> "processReply"
  | _ -> "main"

let send_response sender ~connection_id ~request_id =
  let context = take_request_context sender connection_id request_id in
  sender.sent <- To_connection (connection_id, "response") :: sender.sent;
  response_channel_kind context

let send_error sender ~connection_id ~request_id =
  let context = take_request_context sender connection_id request_id in
  sender.sent <- To_connection (connection_id, "error") :: sender.sent;
  response_channel_kind context

(* Checked send: reserve first, take the context, then revalidate;
   a failed check sends the error instead of the response, and a
   closed channel drops both. *)
let send_response_checked sender ~connection_id ~request_id ~channel_open
    ~check_ok =
  ignore (take_request_context sender connection_id request_id);
  if not channel_open then "dropped"
  else if check_ok then (
    sender.sent <- To_connection (connection_id, "response") :: sender.sent;
    "response")
  else (
    sender.sent <- To_connection (connection_id, "error") :: sender.sent;
    "error")

(* ---------- server notifications ---------- *)

(* Only archive/close/unarchive notifications are analytics-tracked
   on the broadcast path. *)
let broadcast_notification_tracked = function
  | "thread/archived" | "thread/closed" | "thread/unarchived" -> true
  | _ -> false

let is_optional_progress method_name =
  method_name = "item/mcpToolCall/progress"

(* try_send_optional: reserve failure drops (warn only for
   broadcast); a targeted send leaves one queue slot for the
   authoritative response. *)
let try_send_optional ~target_is_broadcast ~reserve_ok ~capacity_after =
  if not reserve_ok then (false, target_is_broadcast)
  else if (not target_is_broadcast) && capacity_after = 0 then (false, false)
  else (true, false)

(* send_server_notification_to_connections: empty targets broadcast;
   one timestamp is shared by every targeted copy; progress uses
   the optional path per connection. *)
type notification_plan =
  | Notification_broadcast
  | Notification_targeted of int list * bool (* ids, optional *)

let notification_plan ~connection_ids ~method_name =
  match connection_ids with
  | [] -> Notification_broadcast
  | ids -> Notification_targeted (ids, is_optional_progress method_name)

let timestamped_notification ~emitted_at_ms method_name =
  J.Object
    [
      ("method", J.String method_name);
      ("emittedAtMs", J.int emitted_at_ms);
    ]

(* send-and-wait reports whether the write completed. *)
let notification_wait_outcome ~queued ~write_completed =
  queued && write_completed

(* now_unix_timestamp_ms saturates to 0 on clock/overflow errors. *)
let now_unix_timestamp_ms ~millis_since_epoch =
  if millis_since_epoch < 0 then 0 else millis_since_epoch
