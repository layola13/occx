(* Remote-control websocket / client-tracker / retry decision core
   (completeness deepening round 40; appserver round39 dispatch).

   Semantic 1:1 transcription of the decision core behind blocked
   census entries in app-server-transport remote_control websocket.rs,
   client_tracker.rs, tests/retry_tests.rs, websocket_retry_tests.rs,
   segment_tests.rs and server_api_tests.rs.  Live websocket/HTTP/TLS,
   sqlite enrollment, auth endpoints and real timers stay behind these
   decisions (host effects and clock readings are injected inputs);
   nothing here claims a socket, login or reconnect ran.  The one
   entry whose core assertion is the platform TLS stack itself
   (invalid custom CA reaching the server) stays blocked.  ococ
   overlap (JSON framing) registered only, no ococ code linked. *)

module J = Codex_json

let transcribed_modules =
  [
    "app-server-transport/src/transport/remote_control/websocket.rs";
    "app-server-transport/src/transport/remote_control/client_tracker.rs";
    "app-server-transport/src/transport/remote_control/tests/retry_tests.rs";
    "app-server-transport/src/transport/remote_control/websocket_retry_tests.rs";
    "app-server-transport/src/transport/remote_control/segment_tests.rs";
    "app-server-transport/src/transport/remote_control/server_api_tests.rs";
    "app-server-transport/src/transport/remote_control/segment.rs";
    "app-server-transport/src/transport/remote_control/server_api.rs";
    "app-server-transport/src/transport/remote_control/auth.rs";
  ]

(* ---- constants (upstream verbatim) ---- *)

let protocol_version = "3"
let installation_id_header = "x-codex-installation-id"
let subscribe_cursor_header = "x-codex-subscribe-cursor"
let ping_interval_secs = 10
let pong_timeout_secs = 60
let active_idle_timeout_secs = ping_interval_secs * 3
let account_id_retry_interval_secs = 1
let reconnect_backoff_initial_secs = 5
let reconnect_backoff_reset_after_secs = 60
let reconnect_backoff_cap_secs = 30
let websocket_connect_timeout_secs = 30
let connection_shutdown_timeout_secs = 5
let missing_remote_app_server_detail = "Remote app server not found"
let segment_target_bytes = 100 * 1024
let segment_max_bytes = 150 * 1024
let reassembled_max_bytes = 100 * 1024 * 1024
let segment_count_max = 1024
let segment_assembly_max_count = 128
let channel_capacity = 128
let client_idle_timeout_secs = 10 * 60
let idle_sweep_interval_secs = 30
let transport_event_send_timeout_secs = 5
let retry_after_jitter_max_millis = 30_000
let internal_error_code = -32603

(* ---- bounded outbound buffer: insert / ack / replay ---- *)

type outbound_envelope = {
  client_id : string;
  stream_id : string;
  seq_id : int;
  segment_id : int option;
}

type outbound_buffer = outbound_envelope list

let outbound_insert buffer envelope = buffer @ [ envelope ]
let outbound_used buffer = List.length buffer

(* ack cursor is (acked_seq_id, acked_segment_id or +inf); an envelope
   cursor is (seq_id, segment_id or 0).  Only the addressed
   (client, stream) buffer is retained-filtered. *)
let outbound_ack buffer ~client_id ~stream_id ~acked_seq_id
    ~acked_segment_id =
  let acked_segment =
    match acked_segment_id with Some s -> s | None -> max_int
  in
  List.filter
    (fun e ->
      if e.client_id <> client_id || e.stream_id <> stream_id then true
      else
        let segment = match e.segment_id with Some s -> s | None -> 0 in
        (e.seq_id, segment) > (acked_seq_id, acked_segment))
    buffer

(* On (re)connect the writer replays every retained envelope before
   draining new server events. *)
let outbound_replay buffer = buffer

(* Writer capacity gate: new server events are only received while the
   retained count is below CHANNEL_CAPACITY; ping/shutdown still run. *)
let writer_accepts_server_event ~used = used < channel_capacity

(* ---- per-stream seq assignment ---- *)

type seq_table = ((string * string) * int) list

let next_seq_id (table : seq_table) ~client_id ~stream_id =
  let key = (client_id, stream_id) in
  let seq = match List.assoc_opt key table with Some n -> n | None -> 1 in
  let table =
    (key, seq + 1) :: List.remove_assoc key table
  in
  (seq, table)

(* ---- client chunk observation / reassembly gate ---- *)

type chunk = {
  c_client_id : string;
  c_stream_id : string option;
  c_seq_id : int option;
  c_segment_id : int;
  c_segment_count : int;
  c_message_size_bytes : int;
  c_payload : string;
}

type assembly = {
  a_stream_id : string;
  a_seq_id : int;
  a_segment_count : int;
  a_message_size_bytes : int;
  a_next_segment_id : int;
  a_raw : string;
}

type websocket_state = {
  completed_cursor : ((string * string option) * int) list;
  assemblies : (string * assembly) list;
  subscribe_cursor : string option;
}

let empty_state =
  { completed_cursor = []; assemblies = []; subscribe_cursor = None }

type observation = Forward of string | Pending | Dropped

let should_ignore_chunk state ~client_id ~stream_id ~seq_id ~segment_id =
  match List.assoc_opt client_id state.assemblies with
  | Some a ->
      a.a_stream_id = stream_id
      && (seq_id < a.a_seq_id
         || (seq_id = a.a_seq_id && segment_id < a.a_next_segment_id))
  | None -> false

let remove_assembly state ~client_id ~stream_id =
  match List.assoc_opt client_id state.assemblies with
  | Some a when a.a_stream_id = stream_id ->
      { state with assemblies = List.remove_assoc client_id state.assemblies }
  | _ -> state

let chunk_is_invalid c =
  c.c_segment_count = 0
  || c.c_segment_count > segment_count_max
  || c.c_segment_id >= c.c_segment_count
  || c.c_message_size_bytes = 0
  || c.c_message_size_bytes > reassembled_max_bytes
  || c.c_payload = ""

(* observe_client_message: completed-cursor replay drops first, then
   stale/duplicate chunks are ignored (so an oversized stale or
   duplicate chunk cannot destroy the live assembly), then an
   oversized wire frame drops and invalidates the stream assembly,
   then the reassembler state machine runs.  Completion forwards but
   does NOT advance the completed cursor: that happens only in
   record_delivery, so replay before delivery is allowed again. *)
let observe_chunk state ~wire_size_bytes c =
  match (c.c_seq_id, c.c_stream_id) with
  | None, _ | _, None -> (state, Dropped)
  | Some seq_id, Some stream_id ->
      let completed =
        List.assoc_opt (c.c_client_id, Some stream_id) state.completed_cursor
      in
      if match completed with Some last -> last >= seq_id | None -> false
      then (state, Dropped)
      else if
        should_ignore_chunk state ~client_id:c.c_client_id ~stream_id
          ~seq_id ~segment_id:c.c_segment_id
      then (state, Dropped)
      else if wire_size_bytes > segment_max_bytes then
        (remove_assembly state ~client_id:c.c_client_id ~stream_id, Dropped)
      else if chunk_is_invalid c then
        (remove_assembly state ~client_id:c.c_client_id ~stream_id, Dropped)
      else
        let existing = List.assoc_opt c.c_client_id state.assemblies in
        let assembly =
          match existing with
          | Some a when a.a_stream_id = stream_id -> a
          | _ ->
              {
                a_stream_id = stream_id;
                a_seq_id = seq_id;
                a_segment_count = c.c_segment_count;
                a_message_size_bytes = c.c_message_size_bytes;
                a_next_segment_id = 0;
                a_raw = "";
              }
        in
        let put a =
          {
            state with
            assemblies =
              (c.c_client_id, a)
              :: List.remove_assoc c.c_client_id state.assemblies;
          }
        in
        if seq_id < assembly.a_seq_id then (state, Dropped)
        else if
          assembly.a_seq_id <> seq_id
          || assembly.a_segment_count <> c.c_segment_count
          || assembly.a_message_size_bytes <> c.c_message_size_bytes
        then
          (* metadata mismatch resets (drops) the assembly *)
          (remove_assembly state ~client_id:c.c_client_id ~stream_id, Dropped)
        else if c.c_segment_id < assembly.a_next_segment_id then
          (state, Pending)
        else if c.c_segment_id <> assembly.a_next_segment_id then
          (* out-of-order chunk drops the assembly; replay allowed *)
          (remove_assembly state ~client_id:c.c_client_id ~stream_id, Dropped)
        else
          let raw = assembly.a_raw ^ c.c_payload in
          let next = assembly.a_next_segment_id + 1 in
          if next < c.c_segment_count then
            ( put
                {
                  assembly with
                  a_raw = raw;
                  a_next_segment_id = next;
                },
              Pending )
          else if String.length raw <> c.c_message_size_bytes then
            ( remove_assembly state ~client_id:c.c_client_id ~stream_id,
              Dropped )
          else
            ( remove_assembly state ~client_id:c.c_client_id ~stream_id,
              Forward raw )

(* record_client_message_delivery: subscribe cursor and the completed
   chunk cursor advance only here, after forwarding succeeds. *)
let record_delivery state ~client_id ~stream_id ~seq_id ~cursor =
  let state =
    match cursor with
    | Some cursor -> { state with subscribe_cursor = Some cursor }
    | None -> state
  in
  match seq_id with
  | None -> state
  | Some seq_id ->
      let key = (client_id, stream_id) in
      {
        state with
        completed_cursor =
          (key, seq_id) :: List.remove_assoc key state.completed_cursor;
      }

(* Stream/client invalidation clears the completed cursor so the same
   seq may be replayed on the fresh stream. *)
let invalidate_stream_cursor state ~client_id ~stream_id =
  {
    state with
    completed_cursor =
      List.remove_assoc (client_id, Some stream_id) state.completed_cursor;
  }

let invalidate_client_cursor state ~client_id =
  {
    state with
    completed_cursor =
      List.filter (fun ((id, _), _) -> id <> client_id) state.completed_cursor;
  }

(* ---- split / serialization failure ---- *)

type split_outcome =
  | Split_single
  | Split_chunks
  | Split_error_envelope of (int * string)

(* A response that fails serialization (e.g. non-UTF-8 path) becomes a
   JSON-RPC internal error naming the failure, keeping id/client/
   stream/seq; a non-response serialization failure is a hard error,
   represented here by Split_error_envelope only for responses. *)
let split_decision ~is_server_message ~is_response ~serialized_len
    ~serialization_error =
  if not is_server_message then Split_single
  else
    match serialization_error with
    | Some err ->
        if is_response then
          Split_error_envelope
            (internal_error_code, "failed to serialize response: " ^ err)
        else Split_single
    | None ->
        if serialized_len <= segment_max_bytes then Split_single
        else Split_chunks

(* ---- websocket connect outcome classification ---- *)

type connect_outcome =
  | Connected
  | Replace_stale_enrollment (* explicit missing-server 404 *)
  | Preserve_enrollment_generic_404
  | Overload_retry_after (* 429/503: record retry-after deadline *)
  | Auth_failed_clear_token (* 401/403: clear server token if matches *)
  | Permission_denied_network_policy
  | Connect_failed

let reports_missing_remote_app_server ~status ~body =
  status = 404
  &&
  match body with
  | None -> false
  | Some body -> (
      match J.parse body with
      | Ok json -> J.string_field "detail" json = Some missing_remote_app_server_detail
      | Error _ -> false)

let classify_connect ~status ~body ~network_policy_denied =
  if network_policy_denied then Permission_denied_network_policy
  else if reports_missing_remote_app_server ~status ~body then
    Replace_stale_enrollment
  else if status = 404 then Preserve_enrollment_generic_404
  else if status = 429 || status = 503 then Overload_retry_after
  else if status = 401 || status = 403 then Auth_failed_clear_token
  else if status = 101 then Connected
  else Connect_failed

(* Enrollment preparation gates, in upstream order: sqlite state db is
   required, then ChatGPT auth with an account id; a missing
   enrollment after the enrollment step is an internal error. *)
type prepare_gate =
  | Prepare_ok
  | Prepare_requires_sqlite
  | Prepare_requires_chatgpt_auth
  | Prepare_missing_enrollment

let prepare_gate ~has_state_db ~has_chatgpt_auth ~has_account_id
    ~enrollment_present =
  if not has_state_db then Prepare_requires_sqlite
  else if not (has_chatgpt_auth && has_account_id) then
    Prepare_requires_chatgpt_auth
  else if not enrollment_present then Prepare_missing_enrollment
  else Prepare_ok

let prepare_error = function
  | Prepare_ok -> None
  | Prepare_requires_sqlite -> Some "remote control requires sqlite state db"
  | Prepare_requires_chatgpt_auth ->
      Some "remote control requires ChatGPT authentication"
  | Prepare_missing_enrollment ->
      Some "missing remote control enrollment after enrollment step"

(* HTTP error detail formatting: request IDs always appended for HTTP
   errors, body preview only when a non-empty body is present. *)
let connect_error_message ~url ~error ~is_http ~request_ids ~body_preview =
  let base =
    Printf.sprintf
      "failed to connect app-server remote control websocket `%s`: %s" url
      error
  in
  if not is_http then base
  else
    let with_ids = base ^ ", request IDs: " ^ request_ids in
    match body_preview with
    | Some body when body <> "" -> with_ids ^ ", body: " ^ body
    | _ -> with_ids

(* Token clearing / enrollment replacement only apply when the current
   enrollment is the same enrollment the failed attempt used; a
   rotated token is never cleared by a stale failure. *)
let clear_token_if_matches ~same_enrollment ~token_present =
  same_enrollment && token_present

let replace_enrollment_if_matches ~same_enrollment = same_enrollment

(* ---- auth-change watch / recovery marking ---- *)

(* mark_recovery_auth_change_seen: only the single revision produced
   by recovery itself is marked seen; a racing second revision stays
   pending so the reconnect loop still reacts. *)
let recovery_revision_marked_seen ~before ~after = after = before + 1

(* wait_for_auth_change: a queued auth change is usable only after the
   server retry delay expires; without a delay it is immediate. *)
let auth_change_ready_at ~queued_at ~server_delay_secs =
  match server_delay_secs with
  | None -> queued_at
  | Some delay -> queued_at + delay

(* ---- reconnect backoff ---- *)

(* next_reconnect_delay: attaching a controller after an idle period
   restarts fast retries; a controller gets 4 extra attempts at the
   initial delay (5 total) before doubling; backoff doubles from 5s
   capped at 30s, jittered to [0.5, 1.0] of the nominal delay.  A
   legacy reinitialize does not renew fast retries because the
   controller never left (retried_with_controller stays true). *)
type backoff_state = { attempt : int; retried_with_controller : bool }

let backoff_nominal_secs ~attempt ~has_controller =
  let extra = if has_controller then 4 else 0 in
  let exponent = max 0 (attempt - extra) in
  let rec pow2 n = if n <= 0 then 1 else 2 * pow2 (n - 1) in
  min reconnect_backoff_cap_secs
    (reconnect_backoff_initial_secs * pow2 (min exponent 10))

let next_reconnect_delay state ~has_controller ~jitter_fraction =
  let attempt =
    if has_controller && not state.retried_with_controller then 0
    else state.attempt
  in
  let nominal = backoff_nominal_secs ~attempt ~has_controller in
  let jitter = max 0.5 (min 1.0 jitter_fraction) in
  let delay = float_of_int nominal *. jitter in
  ( delay,
    { attempt = attempt + 1; retried_with_controller = has_controller } )

(* A healthy connection lasting at least the reset window resets the
   attempt counter; shutdown cancels any pending backoff wait. *)
let backoff_reset_after_healthy ~healthy_secs =
  healthy_secs >= reconnect_backoff_reset_after_secs

type wait_outcome = Wait_elapsed | Wait_cancelled_by_shutdown

let backoff_wait ~shutdown_requested =
  if shutdown_requested then Wait_cancelled_by_shutdown else Wait_elapsed

(* ---- retry-after parsing / deadline ---- *)

(* parse_retry_after: delta-seconds or HTTP-date; a deadline in the
   past is discarded.  Jitter in [0, 30s] is added once per response,
   keeping the server deadline as a lower bound.  Times are epoch
   seconds here; the HTTP-date arm is injected as a parsed epoch. *)
let parse_retry_after ~received_at ~delta_seconds ~http_date_epoch =
  let retry_at =
    match delta_seconds with
    | Some seconds when seconds >= 0 -> Some (received_at + seconds)
    | Some _ -> None
    | None -> http_date_epoch
  in
  match retry_at with
  | Some at when at >= received_at -> Some at
  | _ -> None

let retry_after_with_jitter ~retry_at ~jitter_millis =
  let jitter = max 0 (min retry_after_jitter_max_millis jitter_millis) in
  retry_at + (jitter / 1000)

(* Enrollment state deadline: recording keeps the maximum deadline;
   checking rejects new network work while the deadline is future.
   Requests admitted before the deadline was published may finish. *)
let record_retry_after ~current ~incoming =
  match (current, incoming) with
  | None, x -> x
  | x, None -> x
  | Some a, Some b -> Some (max a b)

let retry_after_blocks ~now ~retry_at =
  match retry_at with Some at -> at > now | None -> false

(* ---- writer / reader heartbeat decisions ---- *)

type writer_tick = Send_ping | Send_envelope | Wait_capacity | Writer_stopped

let writer_tick ~shutdown ~ping_due ~used ~has_envelope =
  if shutdown then Writer_stopped
  else if ping_due then Send_ping
  else if not (writer_accepts_server_event ~used) then Wait_capacity
  else if has_envelope then Send_envelope
  else Wait_capacity

type reader_event =
  | Reader_text
  | Reader_pong
  | Reader_ping_or_frame
  | Reader_binary
  | Reader_closed

type reader_action =
  | Reader_forward
  | Reader_reset_pong_deadline
  | Reader_ignore
  | Reader_drop_binary
  | Reader_stream_ended_error

let reader_action = function
  | Reader_text -> Reader_forward
  | Reader_pong -> Reader_reset_pong_deadline
  | Reader_ping_or_frame -> Reader_ignore
  | Reader_binary -> Reader_drop_binary
  | Reader_closed -> Reader_stream_ended_error

(* Pong deadline: only pong frames reset it; text resets the active
   idle deadline.  Idle timeout fires only while a controller is
   attached; otherwise the idle deadline re-arms. *)
let pong_timed_out ~now ~last_pong_at = now - last_pong_at >= pong_timeout_secs

type idle_action = Idle_rearm | Idle_timeout_error | Idle_wait

let idle_action ~now ~last_activity_at ~has_controller =
  if now - last_activity_at < active_idle_timeout_secs then Idle_wait
  else if has_controller then Idle_timeout_error
  else Idle_rearm

(* join_connection_workers: workers get the shutdown timeout to
   finish, then stuck workers are aborted. *)
type join_action = Join_wait | Join_abort_stuck | Join_done

let join_action ~elapsed_secs ~workers_remaining =
  if workers_remaining = 0 then Join_done
  else if elapsed_secs >= connection_shutdown_timeout_secs then
    Join_abort_stuck
  else Join_wait

(* ---- client tracker decisions ---- *)

type tracked_client = {
  tc_client_id : string;
  tc_stream_id : string;
  tc_connection_id : int;
  tc_last_activity_at : int;
  tc_last_inbound_seq_id : int option;
  tc_disconnected : bool;
}

let client_is_alive ~now client =
  now - client.tc_last_activity_at < client_idle_timeout_secs

(* Relay-owned backend_ clients are not controllers. *)
let is_live_controller ~now client =
  let id = client.tc_client_id in
  not (String.length id >= 8 && String.sub id 0 8 = "backend_")
  && not client.tc_disconnected
  && client_is_alive ~now client

let has_controller ~now clients =
  List.exists (is_live_controller ~now) clients

(* begin_client_activity: if every controller expired since the last
   retry, fast-retry eligibility is restored. *)
let begin_activity_retried_flag ~retried_with_controller ~now clients =
  if retried_with_controller && not (has_controller ~now clients) then false
  else retried_with_controller

type stream_resolution =
  | Stream_given of string
  | Stream_legacy_reuse of string
  | Stream_legacy_fresh
  | Stream_legacy_ping_fresh
  | Stream_drop_empty

(* Legacy clients without stream_id: initialize rotates to a fresh
   stream (removing the legacy mapping), other messages reuse the
   legacy stream, ping gets a fresh stream for the pong, anything
   else without a legacy stream is dropped (empty stream id). *)
let resolve_stream ~stream_id ~is_initialize ~is_ping ~legacy_stream_id =
  match stream_id with
  | Some id -> Stream_given id
  | None ->
      if is_initialize then Stream_legacy_fresh
      else
        match legacy_stream_id with
        | Some id -> Stream_legacy_reuse id
        | None -> if is_ping then Stream_legacy_ping_fresh else Stream_drop_empty

type inbound_decision =
  | Inbound_forward
  | Inbound_drop_duplicate
  | Inbound_keep_live_stream (* replayed initialize on live stream *)
  | Inbound_open_connection
  | Inbound_drop_unknown_client

(* Duplicate seq handling: non-initialize duplicates drop; a replayed
   initialize on a live non-legacy stream only refreshes activity; a
   legacy reinitialize replaces the connection and resets inbound seq
   tracking.  A fresh initialize on a new stream opens a new
   connection for the same client. *)
let inbound_decision ~is_initialize ~is_legacy ~seq_id ~existing ~now =
  match existing with
  | None -> if is_initialize then Inbound_open_connection else Inbound_drop_unknown_client
  | Some client ->
      let duplicate =
        match (seq_id, client.tc_last_inbound_seq_id) with
        | Some seq, Some last -> last >= seq
        | _ -> false
      in
      if duplicate && not is_initialize then Inbound_drop_duplicate
      else if duplicate && (not is_legacy) && is_live_controller ~now client
      then Inbound_keep_live_stream
      else if is_initialize then Inbound_open_connection
      else Inbound_forward

(* Inbound seq is recorded only after successful forwarding, so a
   timed-out forward does not advance dedupe state; legacy initialize
   seq is not recorded (its stream rotates). *)
let record_inbound_seq ~forwarded ~is_initialize ~is_legacy ~seq_id client =
  if forwarded && seq_id <> None && not (is_initialize && is_legacy) then
    { client with tc_last_inbound_seq_id = seq_id }
  else client

(* Initialize whose forwarding times out: the half-open connection is
   removed, disconnected, and its close event is spawned detached so
   reconnect is not blocked on the same backpressure. *)
type initialize_failure = {
  remove_client : bool;
  cancel_disconnect : bool;
  spawn_detached_close : bool;
}

let initialize_forward_failure =
  {
    remove_client = true;
    cancel_disconnect = true;
    spawn_detached_close = true;
  }

(* Transport-event forwarding: ConnectionClosed is detached (spawned)
   so caller abort cannot lose it and it waits for queue capacity
   without the send timeout; every other event times out after 5s
   when the queue stays full, and a dropped receiver stops. *)
type transport_send = Send_detached_close | Send_timed | Send_stopped

let transport_send ~is_connection_closed ~receiver_dropped ~queue_full
    ~waited_secs =
  if receiver_dropped then Send_stopped
  else if is_connection_closed then Send_detached_close
  else if queue_full && waited_secs >= transport_event_send_timeout_secs then
    Send_stopped
  else Send_timed

(* Outbound worker: disconnect/shutdown cancellation breaks forwarding
   even while blocked on a full server-event queue; exit cancels the
   disconnect token and reports (connection, client key) for
   bookkeeping.  A cancelled outbound task still emits
   ConnectionClosed via bookkeeping unless the stream was reused by a
   newer connection. *)
type outbound_action = Outbound_forward | Outbound_break

let outbound_action ~disconnect_cancelled ~shutdown ~queue_full =
  ignore queue_full;
  if disconnect_cancelled || shutdown then Outbound_break
  else Outbound_forward

let bookkeep_emits_close ~current_connection_id ~finished_connection_id =
  match current_connection_id with
  | Some current -> current = finished_connection_id
  | None -> true

(* close_client removes the client (and its legacy mapping when it
   points at this stream), cancels disconnect, then forwards close;
   closing an unknown client is a no-op success. *)
let close_client_known ~exists = exists

let legacy_mapping_cleared_on_close ~legacy_stream_id ~closing_stream_id =
  legacy_stream_id = Some closing_stream_id

(* Expired-client sweep closes clients idle at least the idle timeout
   and invalidates their segment assembly and chunk cursor. *)
let expired_clients ~now clients =
  List.filter (fun c -> not (client_is_alive ~now c)) clients
