(* MCP rmcp client/server process semantics (tools side).
   Upstream: codex-mcp/src/rmcp_client.rs (startup, reconnect
   backoff, StartupOutcomeError, pagination, catalog cache
   capability), codex-mcp/src/server.rs (EffectiveMcpServer),
   codex-mcp/src/pagination.rs, rmcp-client/src/rmcp_client.rs
   (ClientState, PendingTransport, TransportRecipe, initialize,
   ToolCallTimeout, ElicitationPauseState, handshake timeout),
   rmcp-client/src/service_error.rs (error classification),
   rmcp-client/src/startup_error.rs, rmcp-client/src/
   bounded_stdio_transport.rs + local_stdio_transport.rs
   (newline-delimited JSON-RPC framing).
   Processes/sockets/HTTP are host injection: this module is
   the lifecycle state machine, wire framing and error
   classification the host drives. No network is touched here.
   ococ reuse: Codex_json (transcribed) for framing; ococ
   lib/mcp.ml / mcp_remote.ml / mcp_resilience.ml carry
   opencode MCP semantics and are not reused. *)

module Json = Codex_json

let mcp_network_policy_meta_capability = "codex/network-policy-meta"
let mcp_tool_catalog_cache_capability = "codex/tool-catalog-cache"
let mcp_tool_catalog_cacheable_property = "cacheable"
let max_plugin_provenance_bytes = 1_024
let default_startup_timeout_secs = 30
let default_tool_timeout_secs = 300
let codex_apps_reconnect_initial_backoff_secs = 1
let codex_apps_reconnect_max_backoff_secs = 30
let read_only_tools_meta_key = "openai/readOnly"

let untrusted_connector_meta_keys =
  [ "connector_id"; "connector_name"; "connector_display_name";
    "connector_description"; "connectorDescription" ]

let strip_untrusted_connector_meta meta =
  List.filter
    (fun (key, _) -> not (List.mem key untrusted_connector_meta_keys))
    meta

(* reconnect_backoff: 1s doubling, exponent capped at 5,
   result capped at 30s. *)
let reconnect_backoff_secs consecutive_failures =
  let exponent = min (max (consecutive_failures - 1) 0) 5 in
  min
    (codex_apps_reconnect_initial_backoff_secs * (1 lsl exponent))
    codex_apps_reconnect_max_backoff_secs

(* ---- transport recipe / client state ---- *)

type transport_kind =
  | Stdio_transport
  | Streamable_http_transport
  | In_process_transport
  | Parent_socket_transport

let transport_tag = function
  | Streamable_http_transport -> "http"
  | Stdio_transport -> "stdio"
  | In_process_transport -> "in_process"
  | Parent_socket_transport -> "parent_socket"

type bearer_token = Resolved_token of string | Provided_by_http_client

(* ClientState: Connecting (transport pending) -> Ready ->
   Closed. Ready carries session expiry; expiring cancels the
   service token as well. *)
type client_state = Connecting | Ready | Closed

type client = {
  mutable state : client_state;
  mutable session_expired : bool;
  mutable request_cancellation_enabled : bool;
  mutable tool_list_revision : int;
  requires_read_only_tools : bool;
  transport : transport_kind;
}

let create_client transport =
  { state = Connecting; session_expired = false;
    request_cancellation_enabled = false; tool_list_revision = 0;
    requires_read_only_tools = false; transport }

let initialize_succeeded client =
  match client.state with
  | Connecting ->
      client.state <- Ready;
      Ok ()
  | Ready -> Error "MCP client already initialized"
  | Closed -> Error "MCP client is closed"

let is_closed client = client.state = Closed || client.session_expired

let expire_session client =
  client.session_expired <- true

let shutdown client = client.state <- Closed

(* shutdown_before_retry: only a closed/expired client may be
   retried; a ready client must be shut down first. *)
let shutdown_before_retry client =
  match client.state with
  | Closed -> Ok ()
  | Connecting | Ready ->
      client.state <- Closed;
      Ok ()

let needs_startup_cleanup client =
  client.state = Connecting

let enable_request_cancellation client =
  client.request_cancellation_enabled <- true

let bump_tool_list_revision client =
  client.tool_list_revision <- client.tool_list_revision + 1;
  client.tool_list_revision

(* handshake_timeout wording *)
let handshake_timeout_message duration_secs =
  Printf.sprintf "timed out handshaking with MCP server after %ds"
    duration_secs

(* Initialize request shape (rmcp InitializeRequestParams):
   protocol version, capabilities (elicitation + experimental
   network-policy meta), client info. *)
let mcp_protocol_version = "2025-06-18"

(* mcp_initialize_request_params (codex-mcp/rmcp_client.rs):
   elicitation capability serializes as {form:{},url:{}};
   the network-policy experimental capability is projected
   only to trusted ChatGPT servers, never by default
   (oracle wire probe 2026-12-24). *)
let initialize_params ?(client_title = "Codex")
    ?(advertise_network_policy = false) ~client_name ~client_version () =
  Json.Object
    [ ("protocolVersion", Json.String mcp_protocol_version);
      ( "capabilities",
        Json.Object
          ([ ( "elicitation",
               Json.Object
                 [ ("form", Json.Object []); ("url", Json.Object []) ] ) ]
           @
           if advertise_network_policy then
             [ ( "experimental",
                 Json.Object
                   [ (mcp_network_policy_meta_capability, Json.Object []) ] )
             ]
           else []) );
      ( "clientInfo",
        Json.Object
          [ ("name", Json.String client_name);
            ("title", Json.String client_title);
            ("version", Json.String client_version) ] ) ]

let initialized_notification =
  Json.Object
    [ ("jsonrpc", Json.String "2.0");
      ("method", Json.String "notifications/initialized") ]

(* ---- JSON-RPC framing (stdio: newline-delimited) ---- *)

type request_id = Id_number of int | Id_string of string

let request_id_to_json = function
  | Id_number n -> Json.Int n
  | Id_string s -> Json.String s

let request_id_of_json = function
  | Json.Int n -> Some (Id_number n)
  | Json.String s -> Some (Id_string s)
  | _ -> None

(* rmcp worker: every post-initialize request carries
   _meta.progressToken = request_id - 1 (initialize is
   id 0 with no _meta; oracle wire-verified).  Existing
   _meta fields (call metadata) keep order, progressToken
   appended last; _meta is the first params field. *)
let with_progress_meta ~method_ ~id params =
  if method_ = "initialize" then params
  else
    let token =
      match id with Id_number n -> max 0 (n - 1) | Id_string _ -> 0
    in
    match params with
    | Json.Object fields ->
        let meta_fields =
          match List.assoc_opt "_meta" fields with
          | Some (Json.Object meta) -> meta
          | _ -> []
        in
        let meta_fields =
          List.filter (fun (k, _) -> k <> "progressToken") meta_fields
          @ [ ("progressToken", Json.Int token) ]
        in
        Json.Object
          (("_meta", Json.Object meta_fields)
           :: List.filter (fun (k, _) -> k <> "_meta") fields)
    | other -> other

let encode_request ~id ~method_ ~params =
  Json.to_string
    (Json.Object
       [ ("jsonrpc", Json.String "2.0");
         ("id", request_id_to_json id);
         ("method", Json.String method_);
         ("params", params) ])
  ^ "\n"

let encode_notification ~method_ ~params =
  Json.to_string
    (Json.Object
       [ ("jsonrpc", Json.String "2.0");
         ("method", Json.String method_);
         ("params", params) ])
  ^ "\n"

type incoming =
  | Response_result of { id : request_id; result : Json.t }
  | Response_error of {
      id : request_id option;
      code : int;
      message : string;
      data : Json.t option;
    }
  | Server_request of {
      id : request_id;
      method_ : string;
      params : Json.t;
    }
  | Server_notification of { method_ : string; params : Json.t }
  | Malformed of string

let decode_line line =
  let line = String.trim line in
  if line = "" then Malformed "empty line"
  else
    match Json.of_string line with
    | Error err -> Malformed err
    | Ok json -> (
        let id =
          match Json.member "id" json with
          | Some value -> request_id_of_json value
          | None -> None
        in
        match (Json.member "method" json, id) with
        | Some (Json.String method_), Some id ->
            Server_request
              { id; method_;
                params =
                  (match Json.member "params" json with
                   | Some p -> p
                   | None -> Json.Null) }
        | Some (Json.String method_), None ->
            Server_notification
              { method_;
                params =
                  (match Json.member "params" json with
                   | Some p -> p
                   | None -> Json.Null) }
        | _, _ -> (
            match Json.member "error" json with
            | Some error ->
                Response_error
                  { id;
                    code =
                      (match Json.member "code" error with
                       | Some (Json.Int c) -> c
                       | _ -> 0);
                    message =
                      (match Json.member "message" error with
                       | Some (Json.String m) -> m
                       | _ -> "");
                    data = Json.member "data" error }
            | None -> (
                match (id, Json.member "result" json) with
                | Some id, Some result -> Response_result { id; result }
                | _ -> Malformed "missing id/result/method")))

(* Bounded stdio: a single line over the cap is a transport
   error, never a partial parse. *)
let max_stdio_line_bytes = 16 * 1024 * 1024

let check_line_bound line =
  if String.length line > max_stdio_line_bytes then
    Error "MCP stdio message exceeds size limit"
  else Ok line

(* Pending request table: ids are monotonic per connection;
   responses for unknown ids are dropped, cancellation removes
   the waiter and sends notifications/cancelled. *)
type pending = {
  mutable next_id : int;
  mutable waiters : (request_id * string) list;
}

let create_pending () = { next_id = 0; waiters = [] }

let register_request pending method_ =
  pending.next_id <- pending.next_id + 1;
  let id = Id_number pending.next_id in
  pending.waiters <- pending.waiters @ [ (id, method_) ];
  id

let resolve_request pending id =
  match List.assoc_opt id pending.waiters with
  | None -> None
  | Some method_ ->
      pending.waiters <-
        List.filter (fun (i, _) -> i <> id) pending.waiters;
      Some method_

let cancel_request pending id ~reason =
  match resolve_request pending id with
  | None -> None
  | Some _ ->
      Some
        (encode_notification ~method_:"notifications/cancelled"
           ~params:
             (Json.Object
                [ ("requestId", request_id_to_json id);
                  ("reason", Json.String reason) ]))

(* ---- error classification (service_error.rs) ---- *)

type service_error =
  | Mcp_protocol_error of { code : int; message : string }
  | Task_error of { code : int; message : string }
  | Validation_error of string
  | Timeout_error of { label : string; duration_secs : int }
  | Response_too_large
  | Transport_closed
  | Transport_send of string
  | Unexpected_response
  | Cancelled_error
  | Subscription_lagged
  | Input_required_rounds_exceeded

let request_error_code = function
  | Task_error _ | Mcp_protocol_error _ -> Some "protocol_error"
  | Validation_error _ -> Some "request_validation"
  | Timeout_error _ -> Some "request_timeout"
  | Response_too_large -> Some "response_too_large"
  | Transport_closed -> Some "transport_closed"
  | Transport_send _ -> Some "transport_error"
  | Unexpected_response -> Some "unexpected_response"
  | Cancelled_error -> Some "cancelled"
  | Subscription_lagged -> Some "subscription_lagged"
  | Input_required_rounds_exceeded ->
      Some "input_required_rounds_exceeded"

let service_error_message = function
  | Mcp_protocol_error { message; _ } | Task_error { message; _ } ->
      message
  | Validation_error message -> message
  | Timeout_error { label; duration_secs } ->
      Printf.sprintf "%s timed out after %ds" label duration_secs
  | Response_too_large -> "MCP response too large"
  | Transport_closed -> "MCP transport closed"
  | Transport_send message -> message
  | Unexpected_response -> "unexpected MCP response"
  | Cancelled_error -> "MCP request cancelled"
  | Subscription_lagged -> "MCP subscription lagged"
  | Input_required_rounds_exceeded ->
      "MCP input-required rounds exceeded"

(* Redaction: task HTTP errors never carry signed URLs or
   challenge details into traces. *)
let redact_task_http_error message =
  ignore message;
  "MCP task request failed"

let redacted_insufficient_scope_challenge =
  "Bearer <redacted>\"insufficient_scope\""

(* ---- startup outcome ---- *)

type startup_error =
  | Startup_cancelled
  | Startup_failed of {
      error : string;
      http_status : int option;
      retryable : bool;
      authentication_required : bool;
      ema_authentication_required : bool;
    }

let startup_error_message = function
  | Startup_cancelled -> "MCP startup cancelled"
  | Startup_failed { error; _ } ->
      Printf.sprintf "MCP startup failed: %s" error

let startup_authentication_required = function
  | Startup_cancelled -> false
  | Startup_failed { error; authentication_required; _ } ->
      authentication_required
      || (let needle = "Auth required" in
          let n = String.length needle and h = String.length error in
          let rec go i =
            i + n <= h && (String.sub error i n = needle || go (i + 1))
          in
          go 0)

let startup_shutdown_failure_message error =
  Printf.sprintf "failed to stop MCP server after startup failed: %s"
    error

(* Startup status events; duration is only reported for the
   status that matches the attempt outcome. *)
type startup_status =
  | Starting
  | Ready_status
  | Failed_status of string
  | Cancelled_status

let startup_duration_for_status ~succeeded ~duration_ms = function
  | Ready_status -> if succeeded then Some duration_ms else None
  | Failed_status _ -> if succeeded then None else Some duration_ms
  | Starting | Cancelled_status -> None

(* Apps reconnect state machine: one in-flight attempt shared,
   no attempt while a client is current or before the retry
   deadline; success resets failures, failure backs off. *)
type reconnect_state = {
  mutable has_client : bool;
  mutable in_flight : bool;
  mutable consecutive_failures : int;
  mutable retry_not_before : float option;
  mutable last_error : string option;
}

let create_reconnect_state () =
  { has_client = false; in_flight = false; consecutive_failures = 0;
    retry_not_before = None; last_error = None }

type reconnect_decision = Join_in_flight | Start_attempt | Wait

let reconnect_decision state ~now =
  if state.in_flight then Join_in_flight
  else if state.has_client then Wait
  else
    match state.retry_not_before with
    | Some deadline when now < deadline -> Wait
    | _ -> Start_attempt

let reconnect_succeeded state =
  state.in_flight <- false;
  state.has_client <- true;
  state.last_error <- None;
  state.consecutive_failures <- 0;
  state.retry_not_before <- None

let reconnect_failed state ~now error =
  state.in_flight <- false;
  state.last_error <- Some error;
  state.consecutive_failures <- state.consecutive_failures + 1;
  state.retry_not_before <-
    Some
      (now
      +. float_of_int (reconnect_backoff_secs state.consecutive_failures))

(* ---- pagination (pagination.rs) ---- *)

(* collect_paginated_with_limit: follow nextCursor until absent
   or the catalog item limit is hit; a repeated cursor is an
   error, never a loop. *)
type page = { items : Json.t list; next_cursor : string option }

let collect_paginated ~limit fetch =
  let rec go cursor seen acc =
    if List.length acc >= limit then Ok (List.filteri (fun i _ -> i < limit) acc)
    else
      match fetch cursor with
      | Error err -> Error err
      | Ok page -> (
          let acc = acc @ page.items in
          match page.next_cursor with
          | None -> Ok acc
          | Some next ->
              if List.mem next seen then
                Error
                  (Printf.sprintf "MCP pagination cursor repeated: %s"
                     next)
              else go (Some next) (next :: seen) acc)
  in
  go None [] []

(* ---- tool call timeout / elicitation pause ---- *)

type tool_call_timeout =
  | Overall of int option
  | Per_request of { initial_secs : int; follow_up_secs : int }

(* ElicitationPauseState: active elicitations pause the tool
   call's active-time timeout; first enter pauses, last exit
   resumes. *)
type pause_state = { mutable active : int; mutable paused : bool }

let create_pause_state () = { active = 0; paused = false }

let pause_enter state =
  if state.active = 0 then state.paused <- true;
  state.active <- state.active + 1

let pause_exit state =
  state.active <- max 0 (state.active - 1);
  if state.active = 0 then state.paused <- false

(* Active-time accounting: paused spans do not count against
   the timeout. *)
let active_elapsed ~started_at ~now ~paused_total ~paused_since =
  let paused =
    paused_total
    +. (match paused_since with Some since -> now -. since | None -> 0.)
  in
  now -. started_at -. paused

(* ---- server config semantics (server.rs) ---- *)

type server_config = {
  name : string;
  enabled : bool;
  required : bool;
  transport : transport_kind;
  startup_timeout_secs : int option;
  tool_timeout_secs : int option;
  agent_plugin : bool;
  host_owned_apps : bool;
  omit_tools_from : string list;
}

let effective_startup_timeout config =
  match config.startup_timeout_secs with
  | Some secs -> secs
  | None -> default_startup_timeout_secs

let effective_tool_timeout config =
  match config.tool_timeout_secs with
  | Some secs -> secs
  | None -> default_tool_timeout_secs

(* Required servers fail startup hard; optional servers degrade
   to cached/absent tools. *)
type startup_failure_policy = Fail_startup | Degrade_to_cached

let startup_failure_policy config =
  if config.required then Fail_startup else Degrade_to_cached

(* Executor-discovered servers must be remote HTTP without host
   environment headers or helpers. *)
let executor_discovered_gate ~server_name ~is_local_environment
    ~transport ~has_env_headers ~has_helper =
  let valid_transport = transport = Streamable_http_transport in
  if is_local_environment || not valid_transport || has_env_headers
     || has_helper
  then
    Error
      (Printf.sprintf
         "executor-discovered MCP server '%s' requires a remote HTTP \
          transport without host environment headers or helpers"
         server_name)
  else Ok ()

(* Tool catalog cache: cacheable=false in the experimental
   capability disables sharing definitions across connections. *)
let catalog_cacheable server_capabilities =
  match Json.member "experimental" server_capabilities with
  | Some experimental -> (
      match Json.member mcp_tool_catalog_cache_capability experimental with
      | Some cap -> (
          match Json.member mcp_tool_catalog_cacheable_property cap with
          | Some (Json.Bool false) -> false
          | _ -> true)
      | None -> true)
  | None -> true

(* Plugin provenance note is bounded, membership is not. *)
let bound_plugin_provenance note =
  if String.length note <= max_plugin_provenance_bytes then note
  else String.sub note 0 max_plugin_provenance_bytes

(* Stdio server process lifecycle: spawn -> initialize ->
   ready; exit before initialize is a startup failure carrying
   stderr tail; shutdown closes stdin then waits, then kills. *)
type stdio_process_state =
  | Spawning
  | Initializing
  | Running
  | Closing_stdin
  | Waiting_exit
  | Killed
  | Exited of int

let stdio_next_on_exit state code =
  match state with
  | Spawning | Initializing ->
      `Startup_failed
        (Printf.sprintf "MCP server exited during startup (code %d)" code)
  | Running | Closing_stdin | Waiting_exit | Killed | Exited _ ->
      `Exited code

let stdio_shutdown_order =
  [ "close_stdin"; "wait_grace"; "terminate"; "kill" ]
