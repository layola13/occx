(* Exec-server RPC server/client semantics (tools side,
   OCCX-040).
   Upstream: exec-server/src/client.rs (ExecServerClient,
   ConnectionStatus, ExecServerError, timeouts/caps),
   exec-server/src/connection.rs (channel capacity, stdio
   message bound, termination grace), exec-server/src/
   client_recovery.rs (session recovery/replay),
   exec-server/src/remote/reconnect_backoff.rs,
   exec-server-protocol rpc.rs (envelopes, already in
   codex_exec_server_surface.ml).
   Sockets/processes are host injection; connection lifecycle,
   request correlation, ordered process events, recovery and
   error classification are transcribed. No network here.
   ococ reuse: codex_exec_server_surface.ml wire types reused
   as-is; ococ lib/browser_rpc.ml is opencode-shaped. *)

module Json = Codex_json
module Surface = Codex_exec_server_surface

let connect_timeout_secs = 10
let initialize_timeout_secs = 10
let environment_info_timeout_secs = 30
let environment_status_timeout_secs = 10
let stop_reply_timeout_secs = 10
let process_event_channel_capacity = 256
let process_event_retained_bytes = 1024 * 1024
let max_pending_process_events = 256
let max_pending_process_event_bytes = 1024 * 1024
let channel_capacity = 128
let max_stdio_jsonrpc_message_len = 64 * 1024 * 1024
let stdio_termination_grace_secs = 2
let session_recovery_timeout_secs = 50
let session_replay_reserve_secs = 5
let session_recovery_retry_interval_ms = 100
let registry_recovery_initial_retry_ms = 500
let registry_recovery_max_retry_secs = 5
let reconnect_initial_backoff_secs = 1
let reconnect_max_backoff_secs = 30
let stable_connection_duration_secs = 120

(* ---- errors (ExecServerError wording verbatim) ---- *)

type exec_server_error =
  | Start_cancelled
  | Spawn_failed of string
  | Websocket_connect_timeout of { url : string; timeout_secs : int }
  | Websocket_connect of { url : string; source : string }
  | Websocket_configuration of string
  | Initialize_timed_out of int
  | Environment_info_timed_out of int
  | Rpc_timed_out of { method_ : string; timeout_secs : int }
  | Transport_closed
  | Disconnected of string
  | Provisioning_failed of string
  | Json_error of string
  | Http_request_failed of string
  | Request_not_sent of string
  | Authentication_required of string
  | Protocol_error of string
  | Provisioning_mode_conflict of string
  | Server_rejected of { code : int; message : string }

let exec_server_error_message = function
  | Start_cancelled -> "process start cancelled"
  | Spawn_failed source ->
      Printf.sprintf "failed to spawn exec-server: %s" source
  | Websocket_connect_timeout { url; timeout_secs } ->
      Printf.sprintf
        "timed out connecting to exec-server websocket `%s` after %ds"
        url timeout_secs
  | Websocket_connect { url; source } ->
      Printf.sprintf "failed to connect to exec-server websocket `%s`: %s"
        url source
  | Websocket_configuration message ->
      Printf.sprintf "failed to configure exec-server websocket: %s"
        message
  | Initialize_timed_out timeout_secs ->
      Printf.sprintf
        "timed out waiting for exec-server initialize handshake after %ds"
        timeout_secs
  | Environment_info_timed_out timeout_secs ->
      Printf.sprintf
        "exec-server metadata lookup timed out after %ds before sending \
         environment/info"
        timeout_secs
  | Rpc_timed_out { method_; timeout_secs } ->
      Printf.sprintf
        "exec-server protocol error: timed out waiting for exec-server \
         `%s` response after %ds"
        method_ timeout_secs
  | Transport_closed -> "exec-server transport closed"
  | Disconnected message -> message
  | Provisioning_failed message ->
      Printf.sprintf "environment unavailable: %s" message
  | Json_error message ->
      Printf.sprintf
        "failed to serialize or deserialize exec-server JSON: %s" message
  | Http_request_failed message ->
      Printf.sprintf "HTTP request failed: %s" message
  | Request_not_sent message ->
      Printf.sprintf "request not sent: %s" message
  | Authentication_required message ->
      Printf.sprintf "authentication required: %s" message
  | Protocol_error message ->
      Printf.sprintf "exec-server protocol error: %s" message
  | Provisioning_mode_conflict environment_id ->
      Printf.sprintf
        "environment `%s` is already registered with a different \
         provisioning mode"
        environment_id
  | Server_rejected { code; message } ->
      Printf.sprintf "exec-server rejected request (%d): %s" code message

(* Recoverability: transport/disconnect/timeout may recover via
   session resume; protocol/server/auth errors do not. *)
let error_is_recoverable = function
  | Transport_closed | Disconnected _ | Rpc_timed_out _
  | Initialize_timed_out _ | Websocket_connect _ ->
      true
  | _ -> false

(* ---- connection lifecycle ---- *)

type connection_status =
  | Connected
  | Recovering
  | Failed of string

type environment_connection_state =
  | Env_connected
  | Env_recovering
  | Env_disconnected

(* publish_environment_connection_state mapping; a terminal
   failure always wakes waiters even if the state value is
   unchanged. *)
let environment_state_of ~rpc_disconnected = function
  | Connected when not rpc_disconnected -> Env_connected
  | Connected | Recovering -> Env_recovering
  | Failed _ -> Env_disconnected

let should_publish ~current ~next ~is_terminal_failure =
  current <> next || is_terminal_failure

type client = {
  mutable status : connection_status;
  mutable session_id : string option;
  mutable retired : bool;
  mutable next_request_id : int;
  mutable pending : (int * string) list;
  mutable environment_info_cached : bool;
}

let create_client () =
  { status = Recovering; session_id = None; retired = false;
    next_request_id = 0; pending = []; environment_info_cached = false }

let ensure_not_retired client =
  if client.retired then Error (Disconnected "exec-server client retired")
  else Ok ()

let can_reconnect client =
  (not client.retired) && client.session_id <> None

let connected_client client =
  match client.status with Connected -> Some client | _ -> None

(* fail_fast: a failed client errors immediately instead of
   queueing behind recovery. *)
let fail_fast client =
  match client.status with
  | Failed message -> Error (Disconnected message)
  | Connected | Recovering -> Ok client

(* Request correlation: ids monotonic; responses for unknown
   ids are protocol errors; disconnect fails all pending. *)
let register_request client method_ =
  client.next_request_id <- client.next_request_id + 1;
  client.pending <- client.pending @ [ (client.next_request_id, method_) ];
  client.next_request_id

let resolve_request client id =
  match List.assoc_opt id client.pending with
  | None ->
      Error
        (Protocol_error
           (Printf.sprintf "response for unknown request id %d" id))
  | Some method_ ->
      client.pending <-
        List.filter (fun (i, _) -> i <> id) client.pending;
      Ok method_

let fail_all_pending client message =
  let pending = client.pending in
  client.pending <- [];
  List.map (fun (id, method_) -> (id, method_, message)) pending

(* Initialize handshake order: initialize request, initialized
   notification, environment/info; session id from initialize
   result enables recovery. *)
let handshake_order =
  [ Surface.initialize_method; Surface.initialized_method;
    Surface.environment_info_method ]

let method_timeout_secs method_ =
  if method_ = Surface.initialize_method then initialize_timeout_secs
  else if method_ = Surface.environment_info_method then
    environment_info_timeout_secs
  else if method_ = Surface.environment_status_method then
    environment_status_timeout_secs
  else connect_timeout_secs

(* Server dispatch: unknown methods are rejected, requests
   before initialize are protocol errors (except initialize). *)
type server_state = { mutable initialized : bool; mutable session_id : string }

let create_server session_id = { initialized = false; session_id }

let server_dispatch server method_ =
  if method_ = Surface.initialize_method then begin
    server.initialized <- true;
    Ok `Initialize
  end
  else if not server.initialized then
    Error
      (Protocol_error
         (Printf.sprintf "request before initialize: %s" method_))
  else if List.mem method_ Surface.all_methods then Ok `Dispatch
  else
    Error
      (Server_rejected
         { code = -32601;
           message = Printf.sprintf "method not found: %s" method_ })

(* Stdio framing bound + termination grace. *)
let check_stdio_message_len len =
  if len > max_stdio_jsonrpc_message_len then
    Error (Protocol_error "exec-server stdio message too large")
  else Ok ()

let stdio_shutdown_order =
  [ "close_stdin"; "wait_grace_2s"; "terminate"; "kill" ]

(* ---- ordered process events ---- *)

(* OrderedSessionEvents: events publish in sequence order;
   out-of-order events buffer up to caps; a gap beyond retained
   bytes synthesizes a failure response. *)
type process_event = {
  seq : int;
  process_id : string;
  kind : string;
  bytes : int;
}

type ordered_events = {
  mutable next_seq : int;
  mutable buffered : process_event list;
  mutable buffered_bytes : int;
  mutable failure : string option;
}

let create_ordered_events () =
  { next_seq = 0; buffered = []; buffered_bytes = 0; failure = None }

let publish_ordered_event state event =
  if state.failure <> None then Error "process events failed"
  else if event.seq < state.next_seq then
    (* duplicate / already published: dropped *)
    Ok []
  else if event.seq = state.next_seq then begin
    state.next_seq <- state.next_seq + 1;
    let ready = ref [ event ] in
    let rec drain () =
      match
        List.find_opt (fun e -> e.seq = state.next_seq) state.buffered
      with
      | Some next ->
          state.buffered <-
            List.filter (fun e -> e.seq <> next.seq) state.buffered;
          state.buffered_bytes <- state.buffered_bytes - next.bytes;
          state.next_seq <- state.next_seq + 1;
          ready := !ready @ [ next ];
          drain ()
      | None -> ()
    in
    drain ();
    Ok !ready
  end
  else if List.length state.buffered >= max_pending_process_events
          || state.buffered_bytes + event.bytes
             > max_pending_process_event_bytes
  then begin
    state.failure <-
      Some "process events are no longer retained while recovering";
    Error (Option.get state.failure)
  end
  else begin
    state.buffered <- state.buffered @ [ event ];
    state.buffered_bytes <- state.buffered_bytes + event.bytes;
    Ok []
  end

(* Recovery replay validation wording. *)
let recovery_sequence_error ~recovered_seq ~target_seq =
  if recovered_seq > target_seq then
    Some
      (Printf.sprintf
         "recovered process output sequence %d exceeds target sequence %d"
         recovered_seq target_seq)
  else None

let recovery_missing_exit_code =
  "recovering exited process did not include its exit code"

let recovery_timeout_message ~disconnect_message ~timeout_secs =
  Printf.sprintf
    "%s; failed to resume exec-server session: recovery timed out \
     after %ds"
    disconnect_message timeout_secs

let recovery_missing_session_message ~disconnect_message =
  Printf.sprintf
    "%s; failed to resume exec-server session: missing session id"
    disconnect_message

(* Session recovery decision: needs a session id, budget is
   recovery timeout minus replay reserve. *)
let recovery_budget_secs =
  session_recovery_timeout_secs - session_replay_reserve_secs

let recovery_decision (client : client) =
  match client.session_id with
  | None -> Error "missing session id"
  | Some _ when client.retired -> Error "exec-server client retired"
  | Some session_id -> Ok session_id

(* ---- reconnect backoff (remote) ---- *)

(* Delay is jittered in [backoff/2, backoff]; backoff doubles
   to the cap and resets only after a stable connection. *)
type reconnect_backoff = { mutable delay_secs : int }

let create_reconnect_backoff () =
  { delay_secs = reconnect_initial_backoff_secs }

let reconnect_delay_ms backoff random_sample =
  let upper_ms = backoff.delay_secs * 1000 in
  let lower_ms = upper_ms / 2 in
  let delay =
    lower_ms + (random_sample mod (upper_ms - lower_ms + 1))
  in
  backoff.delay_secs <-
    min (backoff.delay_secs * 2) reconnect_max_backoff_secs;
  delay

let reconnect_connection_closed backoff ~connected_for_secs =
  if connected_for_secs >= stable_connection_duration_secs then
    backoff.delay_secs <- reconnect_initial_backoff_secs

(* Registry recovery retry interval doubles to its cap. *)
let registry_retry_interval_ms attempt =
  min
    (registry_recovery_initial_retry_ms * (1 lsl min attempt 4))
    (registry_recovery_max_retry_secs * 1000)
