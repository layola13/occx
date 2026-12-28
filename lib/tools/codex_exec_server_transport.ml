(* Live exec-server socket/process semantics (tools side,
   round 9).
   Upstream: exec-server/src/server/transport.rs (listen URL
   ws://IP:PORT | stdio | stdio-mux, default ws://127.0.0.1:0,
   websocket auth requires a websocket listener, origin-header
   rejection, readiness handler, noise listener authorization
   timeout), exec-server/src/server/session_registry.rs
   (recovery retention, detached TTL, RPC output retention,
   attach/resume/detach/expire), exec-server/src/server/
   processor.rs (connection run, queued client responses
   completed on disconnect), exec-server/src/connection.rs
   (channel capacity, stdio message cap, termination grace,
   websocket keepalive), exec-server/src/websocket_pong_
   watchdog.rs, exec-server/src/client_inbound_request_limit.rs,
   exec-server/src/client_transport.rs (registry retries and
   timeouts, noise recovery/provisioned connect timeouts),
   exec-server/src/fs_helper_pool.rs (LRU helper slots),
   exec-server/src/local_process.rs + process.rs (process table;
   execution itself is codex_exec.ml). Method table and RPC
   envelopes stay in codex_exec_server_surface.ml /
   codex_exec_server_rpc.ml.
   No socket is opened and no process spawned: listener, session
   and pool object semantics are transcribed.
   ococ reuse: process execution reuses codex_exec.ml (ococ
   forkpty engine, tty and pipe modes) when wired; the server
   object layer has no ococ counterpart. *)

let default_listen_url = "ws://127.0.0.1:0"
let channel_capacity = 128
let max_stdio_jsonrpc_message_len = 64 * 1024 * 1024
let stdio_termination_grace_secs = 2
let websocket_keepalive_interval_secs = 30
let websocket_pong_timeout_secs = 60
let websocket_pong_timeout_reason = "pong_timeout"
let max_client_inbound_request_len = 8 * 1024
let first_noise_authorization_timeout_secs = 20
let recovery_retention_secs = 80
let detached_session_ttl_secs = recovery_retention_secs
let rpc_output_retention_secs = recovery_retention_secs
let max_stdio_stderr_log_line_len = 8 * 1024
let environment_client_name = "codex-environment"
let initial_registry_max_retries = 4
let registry_request_timeout_secs = 6
let initial_registry_operation_timeout_secs = 14
let speculative_noise_retry_timeout_secs = 10 * 60
let provisioned_environment_connect_timeout_secs = 5 * 60

(* ---------- server/transport.rs ---------- *)

type stdio_mode = Stdio_plain | Stdio_multiplexed

type listen_transport =
  | Listen_websocket of string (* socket addr *)
  | Listen_stdio of stdio_mode

type listen_url_error =
  | Unsupported_listen_url of string
  | Invalid_websocket_listen_url of string

let listen_url_error_message = function
  | Unsupported_listen_url url ->
      Printf.sprintf
        "unsupported --listen URL `%s`; expected `ws://IP:PORT`, `stdio`, \
         or `stdio-mux`"
        url
  | Invalid_websocket_listen_url url ->
      Printf.sprintf
        "invalid websocket --listen URL `%s`; expected `ws://IP:PORT`" url

let looks_like_socket_addr s =
  match String.rindex_opt s ':' with
  | None -> false
  | Some i ->
      let port = String.sub s (i + 1) (String.length s - i - 1) in
      port <> ""
      && String.for_all (fun c -> c >= '0' && c <= '9') port
      && i > 0

let parse_listen_url url =
  if url = "stdio-mux" then Ok (Listen_stdio Stdio_multiplexed)
  else if url = "stdio" || url = "stdio://" then
    Ok (Listen_stdio Stdio_plain)
  else if String.length url > 5 && String.sub url 0 5 = "ws://" then
    let addr = String.sub url 5 (String.length url - 5) in
    if looks_like_socket_addr addr then Ok (Listen_websocket addr)
    else Error (Invalid_websocket_listen_url url)
  else Error (Unsupported_listen_url url)

(* WebSocket auth settings with a stdio listener are a hard
   startup error, checked before serving. *)
let validate_transport_auth transport ~websocket_auth_configured =
  match transport with
  | Listen_stdio _ when websocket_auth_configured ->
      Error "WebSocket auth requires a WebSocket listener, not stdio"
  | _ -> Ok ()

(* Browser-origin requests are rejected at upgrade; the
   readiness endpoint answers without auth. *)
let websocket_upgrade_decision ~has_origin_header ~authorized =
  if has_origin_header then `Reject_origin
  else if not authorized then `Reject_unauthorized
  else `Upgrade

let readiness_status = 200

(* Noise listener: the first authorization must arrive within
   the timeout or the connection is dropped; stop() cancels the
   listener and waiters observe cancellation. *)
type noise_listener = { mutable stopped : bool }

let create_noise_listener () = { stopped = false }
let stop_noise_listener listener = listener.stopped <- true

let noise_authorization_decision ~elapsed_secs ~authorized =
  if elapsed_secs > first_noise_authorization_timeout_secs then
    `Drop_timeout
  else if authorized then `Accept
  else `Drop_unauthorized

(* ---------- server/session_registry.rs ---------- *)

type attachment_state =
  | Attached of string (* connection id *)
  | Detached_since of int (* unix secs *)

type session_entry = {
  session_id : string;
  mutable attachment : attachment_state;
  mutable process_count : int;
}

type session_registry = {
  mutable entries : session_entry list;
  mutable shut_down : bool;
}

let create_session_registry () = { entries = []; shut_down = false }

type resume_outcome =
  | Resume_new_session
  | Resume_existing_session
  | Resume_rejected_attached_elsewhere
  | Resume_rejected_expired
  | Resume_rejected_shutdown

(* attach: an unknown session id creates an entry; a detached
   entry inside the recovery retention resumes (processes and
   retained RPC output survive); an attached entry rejects a
   second connection; an expired detached entry is dropped. *)
let attach_session registry ~session_id ~connection_id ~now_secs =
  if registry.shut_down then Resume_rejected_shutdown
  else
    match
      List.find_opt (fun e -> e.session_id = session_id) registry.entries
    with
    | None ->
        registry.entries <-
          {
            session_id;
            attachment = Attached connection_id;
            process_count = 0;
          }
          :: registry.entries;
        Resume_new_session
    | Some entry -> (
        match entry.attachment with
        | Attached current when current <> connection_id ->
            Resume_rejected_attached_elsewhere
        | Attached _ -> Resume_existing_session
        | Detached_since detached_at ->
            if now_secs - detached_at > detached_session_ttl_secs then (
              registry.entries <-
                List.filter (fun e -> e.session_id <> session_id)
                  registry.entries;
              Resume_rejected_expired)
            else (
              entry.attachment <- Attached connection_id;
              Resume_existing_session))

(* detach only applies to the owning connection; the entry and
   its processes live on for the recovery window. *)
let detach_session registry ~session_id ~connection_id ~now_secs =
  match
    List.find_opt (fun e -> e.session_id = session_id) registry.entries
  with
  | Some ({ attachment = Attached current; _ } as entry)
    when current = connection_id ->
      entry.attachment <- Detached_since now_secs;
      true
  | _ -> false

let expire_detached_sessions registry ~now_secs =
  let before = List.length registry.entries in
  registry.entries <-
    List.filter
      (fun entry ->
        match entry.attachment with
        | Attached _ -> true
        | Detached_since detached_at ->
            now_secs - detached_at <= detached_session_ttl_secs)
      registry.entries;
  before - List.length registry.entries

let shutdown_registry registry =
  registry.shut_down <- true;
  registry.entries <- []

let is_session_attached registry session_id =
  match
    List.find_opt (fun e -> e.session_id = session_id) registry.entries
  with
  | Some { attachment = Attached _; _ } -> true
  | _ -> false

(* ---------- connection.rs / watchdog / inbound limits ---------- *)

let check_stdio_message_len len =
  if len > max_stdio_jsonrpc_message_len then
    Error "stdio JSON-RPC message too large"
  else Ok ()

(* Pong watchdog: a ping unanswered past the timeout closes the
   connection with the fixed reason. *)
let pong_watchdog_decision ~secs_since_ping ~pong_received =
  if pong_received then `Alive
  else if secs_since_ping > websocket_pong_timeout_secs then
    `Close websocket_pong_timeout_reason
  else `Waiting

(* Client inbound requests (server -> client) are capped far
   below the general message cap. *)
let check_client_inbound_request_len len =
  if len > max_client_inbound_request_len then
    Error "client inbound request too large"
  else Ok ()

(* Stderr log lines from a stdio child are truncated to the cap
   before logging. *)
let truncate_stderr_log_line line =
  if String.length line <= max_stdio_stderr_log_line_len then line
  else String.sub line 0 max_stdio_stderr_log_line_len

(* ---------- client_transport.rs: registry + recovery ---------- *)

(* Initial registry operations retry a bounded number of times
   inside the operation timeout; each attempt has its own
   request timeout. *)
let registry_attempt_allowed ~attempt =
  attempt < initial_registry_max_retries

let registry_attempt_budget_secs ~elapsed_secs =
  max 0 (initial_registry_operation_timeout_secs - elapsed_secs)

(* ---------- fs_helper_pool.rs ---------- *)

(* Sandboxed FS helpers are pooled per sandbox key in an LRU of
   slots; checkout reserves the slot, a dead helper is replaced
   on next checkout, and admission fails (falling back to a
   one-shot helper) when every slot is checked out. *)
type helper_slot = {
  key : string;
  mutable helper_pid : int option;
  mutable checked_out : bool;
  mutable last_used : int;
}

type helper_pool = {
  capacity : int;
  mutable slots : helper_slot list;
  mutable clock : int;
}

let create_helper_pool ~capacity = { capacity; slots = []; clock = 0 }

type helper_checkout =
  | Helper_reused of int
  | Helper_spawn_new
  | Helper_pool_full_fallback

let checkout_helper pool ~key =
  pool.clock <- pool.clock + 1;
  match List.find_opt (fun s -> s.key = key) pool.slots with
  | Some slot when not slot.checked_out -> (
      slot.checked_out <- true;
      slot.last_used <- pool.clock;
      match slot.helper_pid with
      | Some pid -> Helper_reused pid
      | None -> Helper_spawn_new)
  | Some _ -> Helper_pool_full_fallback
  | None ->
      if List.length pool.slots < pool.capacity then (
        pool.slots <-
          {
            key;
            helper_pid = None;
            checked_out = true;
            last_used = pool.clock;
          }
          :: pool.slots;
        Helper_spawn_new)
      else
        (* Evict the least-recently-used idle slot. *)
        let idle =
          List.filter (fun s -> not s.checked_out) pool.slots
        in
        (match idle with
        | [] -> Helper_pool_full_fallback
        | first :: rest ->
            let lru =
              List.fold_left
                (fun acc s -> if s.last_used < acc.last_used then s else acc)
                first rest
            in
            pool.slots <-
              {
                key;
                helper_pid = None;
                checked_out = true;
                last_used = pool.clock;
              }
              :: List.filter (fun s -> s.key <> lru.key) pool.slots;
            Helper_spawn_new)

let checkin_helper pool ~key ~pid =
  match List.find_opt (fun s -> s.key = key) pool.slots with
  | Some slot ->
      slot.checked_out <- false;
      slot.helper_pid <- pid
  | None -> ()

(* A framed exchange that fails (short read, bad frame) retires
   the helper instead of returning it to the pool. *)
let helper_exchange_outcome ~frame_ok =
  if frame_ok then `Return_to_pool else `Retire_helper

(* ---------- process table ---------- *)

(* Server-side process entries survive connection detach (they
   belong to the session); exit removes the entry after its
   retained output window. *)
type process_entry = {
  process_id : string;
  session_id : string;
  mutable exited : bool;
  mutable exit_code : int option;
}

type process_table = { mutable entries : process_entry list }

let create_process_table () = { entries = [] }

let register_process table ~process_id ~session_id =
  table.entries <-
    { process_id; session_id; exited = false; exit_code = None }
    :: table.entries

let note_process_exit table ~process_id ~exit_code =
  match List.find_opt (fun e -> e.process_id = process_id) table.entries with
  | Some entry ->
      entry.exited <- true;
      entry.exit_code <- exit_code
  | None -> ()

let processes_for_session table session_id =
  List.filter (fun e -> e.session_id = session_id) table.entries

let drop_session_processes table session_id =
  table.entries <-
    List.filter (fun e -> e.session_id <> session_id) table.entries
