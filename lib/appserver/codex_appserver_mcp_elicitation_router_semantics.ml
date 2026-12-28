(* Completeness deepening round 23 (appserver line): executable
   elicitation-router semantics for codex-mcp/src/elicitation.rs
   (openai/codex 52baeae), the 13 elicitation_tests.rs census
   entries that stayed Blocked on the live router: abandonment
   ordering/exactly-once, bounded-channel backpressure across
   close, closed-receiver cleanup, close joining elected terminal
   actions and rejecting retained-router admission, published
   responder invalidation, failed-delivery abandonment, prompting
   without an automatic decision, closed-channel cleanup, reused
   senders following latest per-server permission authority, and
   the user-verification app gate (requires hosted Apps + host
   activation even when policy would approve/decline, cancels
   with approvalUnavailable otherwise, drops pending on cancel,
   rejects attached servers even under the plugin service name).
   Live MCP transport/client surfacing stays pending per
   COVERAGE.md.  ococ overlap registered only. *)

let transcribed_modules =
  [
    ("codex-mcp/src/elicitation.rs", 795);
    ("codex-mcp/src/elicitation_tests.rs", 1131);
  ]

type action = Accept | Decline | Cancel

type response = {
  action : action;
  content : Codex_json.t option;
  meta : Codex_json.t option;
}

let approved_response =
  { action = Accept; content = Some (Codex_json.Object []); meta = None }

let strict_auto_review_decline =
  { action = Decline; content = None; meta = None }

let user_verification_unavailable =
  {
    action = Cancel;
    content = None;
    meta =
      Some
        (Codex_json.Object
           [
             ( "openai/userVerificationReason",
               Codex_json.String "approvalUnavailable" );
           ]);
  }

let failed_delivery_error = "failed to deliver MCP elicitation request"
let router_closed_error = "elicitation router closed"

(* ---------- event channel (bounded or unbounded) ---------- *)

type event =
  | Elicitation_request of {
      server_name : string;
      environment_id : string option;
      id : string;
    }
  | Elicitation_abandoned of { server_name : string; id : string }
  | Other of string

type channel = {
  capacity : int option;
  mutable queue : event list;
  mutable closed : bool;
}

let channel_new ?capacity () = { capacity; queue = []; closed = false }
let channel_close channel = channel.closed <- true
let channel_is_empty channel = channel.queue = []

let channel_has_space channel =
  (not channel.closed)
  &&
  match channel.capacity with
  | None -> true
  | Some capacity -> List.length channel.queue < capacity

let channel_enqueue channel event =
  if channel_has_space channel then (
    channel.queue <- channel.queue @ [ event ];
    true)
  else false

let channel_recv channel =
  match channel.queue with
  | [] -> None
  | head :: tail ->
      channel.queue <- tail;
      Some head

(* ---------- router ---------- *)

type waiter = {
  mutable outcome : (response, string) result option;
  mutable alive : bool;
}

type pending_entry = {
  server_name : string;
  environment_id : string option;
  id : string;
  channel : channel;
  waiter : waiter;
  mutable published : bool;
  mutable elected : bool;
}

type router = {
  mutable pending : pending_entry list;
  mutable next_id : int;
  mutable closed : bool;
  mutable elected_actions : int;
  mutable close_waiting : bool;
}

let router_new () =
  {
    pending = [];
    next_id = 0;
    closed = false;
    elected_actions = 0;
    close_waiting = false;
  }

let pending_count router = List.length router.pending
let active_elicitations router = pending_count router

let find_entry router ~server_name ~id =
  List.find_opt
    (fun entry -> entry.server_name = server_name && entry.id = id)
    router.pending

let remove_entry router entry =
  router.pending <-
    List.filter (fun candidate -> candidate != entry) router.pending

(* Publish unpublished entries in request order while their
   channel has space.  A bounded channel therefore preserves
   backpressure: the request event only appears once capacity
   frees, even if the router was closed in the meantime. *)
let pump router =
  let rec loop = function
    | [] -> ()
    | entry :: rest ->
        if entry.published then loop rest
        else if
          channel_enqueue entry.channel
            (Elicitation_request
               {
                 server_name = entry.server_name;
                 environment_id = entry.environment_id;
                 id = entry.id;
               })
        then (
          entry.published <- true;
          loop rest)
        else loop rest
  in
  loop router.pending

let channel_recv_and_pump router (channel : channel) =
  let event = channel_recv channel in
  pump router;
  event

(* request_user_interaction admission.  A closed router rejects
   retained-router admission; a receiver already closed before
   publication fails immediately and leaves nothing pending. *)
let start_request router (channel : channel) ~server_name ~environment_id :
    (string * waiter, string) result =
  if router.closed then Error router_closed_error
  else if channel.closed then Error failed_delivery_error
  else
    let id = Printf.sprintf "elicitation-%d" router.next_id in
    router.next_id <- router.next_id + 1;
    let waiter = { outcome = None; alive = true } in
    let entry =
      {
        server_name;
        environment_id;
        id;
        channel;
        waiter;
        published = false;
        elected = false;
      }
    in
    router.pending <- router.pending @ [ entry ];
    pump router;
    Ok (id, waiter)

(* Test-fixture insertion of an already-published responder whose
   oneshot receiver may already be gone. *)
let insert_published router (channel : channel) ~server_name ~id ~waiter_alive =
  let waiter = { outcome = None; alive = waiter_alive } in
  let entry =
    {
      server_name;
      environment_id = None;
      id;
      channel;
      waiter;
      published = true;
      elected = false;
    }
  in
  router.pending <- router.pending @ [ entry ];
  waiter

let emit_abandonment entry =
  if entry.published then
    ignore
      (channel_enqueue entry.channel
         (Elicitation_abandoned
            { server_name = entry.server_name; id = entry.id }))

(* Dropping the native waiter abandons exactly once, ordered
   after the request event; siblings stay pending.  A closed
   receiver cleans up without delivery or replay. *)
let drop_waiter router ~server_name ~id =
  match find_entry router ~server_name ~id with
  | None -> ()
  | Some entry ->
      remove_entry router entry;
      entry.waiter.alive <- false;
      if entry.waiter.outcome = None then
        entry.waiter.outcome <- Some (Error "elicitation abandoned");
      emit_abandonment entry

(* Aborting the spawned request future: pending is dropped and
   the active count returns to zero. *)
let abort_waiter = drop_waiter

(* resolve: unknown/already-removed ids error; a failed oneshot
   delivery (waiter gone) errors and abandons the published
   request exactly once. *)
let resolve router ~server_name ~id response : (unit, string) result =
  match find_entry router ~server_name ~id with
  | None -> Error "no pending elicitation request"
  | Some entry ->
      remove_entry router entry;
      if entry.waiter.alive then (
        entry.waiter.outcome <- Some (Ok response);
        Ok ())
      else (
        emit_abandonment entry;
        Error "failed to deliver elicitation response")

(* take_responder elects a terminal action: close must join it. *)
type responder = { entry : pending_entry; mutable emitted : bool }
type terminal_action = { mutable dropped : bool }

let take_responder router ~server_name ~id =
  match find_entry router ~server_name ~id with
  | None -> None
  | Some entry ->
      entry.elected <- true;
      router.elected_actions <- router.elected_actions + 1;
      Some ({ entry; emitted = false }, { dropped = false })

type close_outcome = Close_done | Close_pending

(* close: admission stops immediately; published responders are
   invalidated (abandonment enqueued before close returns) while
   unpublished backpressured requests survive to publish and
   resolve.  With an elected terminal action outstanding, close
   stays pending until it is joined. *)
let close_router router : close_outcome =
  router.closed <- true;
  if router.elected_actions > 0 then (
    router.close_waiting <- true;
    Close_pending)
  else (
    let published, unpublished =
      List.partition (fun entry -> entry.published) router.pending
    in
    List.iter
      (fun entry ->
        if entry.waiter.outcome = None then
          entry.waiter.outcome <- Some (Error router_closed_error);
        emit_abandonment entry)
      published;
    router.pending <- unpublished;
    Close_done)

let finish_elected router responder terminal =
  if responder.emitted && terminal.dropped && router.elected_actions > 0
  then (
    router.elected_actions <- router.elected_actions - 1;
    remove_entry router responder.entry;
    if responder.entry.waiter.outcome = None then
      responder.entry.waiter.outcome <- Some (Error router_closed_error);
    if router.close_waiting && router.elected_actions = 0 then (
      router.close_waiting <- false;
      ignore (close_router router)))

let emit_responder_abandonment router responder terminal =
  if not responder.emitted then (
    responder.emitted <- true;
    emit_abandonment responder.entry);
  finish_elected router responder terminal

let drop_terminal_action router responder terminal =
  terminal.dropped <- true;
  finish_elected router responder terminal

let close_is_pending router = router.close_waiting

(* ---------- prompting without an automatic decision ---------- *)

type elicitation_kind = Form | Form_user_input | Url | Strict_marker

(* Fold of the prompt sequence: every non-marker elicitation
   prompts (reviewer consulted first when present, returning no
   decision) and resolves with the client response; the strict
   marker declines without prompting.  Reviewer calls therefore
   total requests + 1 when a reviewer exists. *)
let prompt_sequence ~has_reviewer kinds response =
  let prompted = ref 0 in
  let reviewer_calls = ref 0 in
  let responses =
    List.map
      (fun kind ->
        if has_reviewer then incr reviewer_calls;
        match kind with
        | Strict_marker -> strict_auto_review_decline
        | Form | Form_user_input | Url ->
            incr prompted;
            response)
      kinds
  in
  (!prompted, !reviewer_calls, responses)

(* ---------- reused senders / latest authority ---------- *)

type permission_profile = Read_only | Disabled

type server_authority = {
  enabled : bool;
  hosted_apps : bool;
  auth_present : bool;
  attached_permission : permission_profile;
}

type authority_table = {
  mutable servers : (string * server_authority) list;
  thread_permission : permission_profile;
}

let authority_update table servers = table.servers <- servers

(* A reused sender holds only its server key; each send consults
   the latest authority.  Hosted Apps use thread permissions even
   when a local environment is attached; a disabled server, or
   hosted Apps without auth, declines.  Under approval Never a
   Disabled profile accepts and Read_only declines. *)
let sender_action table ~server_name =
  match List.assoc_opt server_name table.servers with
  | None -> Decline
  | Some authority ->
      if not authority.enabled then Decline
      else if authority.hosted_apps && not authority.auth_present then
        Decline
      else
        let permission =
          if authority.hosted_apps then table.thread_permission
          else authority.attached_permission
        in
        (match permission with Disabled -> Accept | Read_only -> Decline)

(* ---------- user-verification gate ---------- *)

type verification_gate = {
  hosted_apps_source : bool;
  has_event_receiver : bool;
  host_activated : bool;
}

type verification_decision =
  | Prompt_user_verification
  | Cancel_unavailable of response

(* User verification always requires the app: approval policy and
   reviewer are never consulted.  Attached servers are rejected
   by source kind, even under the plugin service name; a missing
   receiver or a receiver without host activation cancels with
   approvalUnavailable instead of waiting. *)
let user_verification_decision gate =
  if
    gate.hosted_apps_source && gate.has_event_receiver
    && gate.host_activated
  then Prompt_user_verification
  else Cancel_unavailable user_verification_unavailable
