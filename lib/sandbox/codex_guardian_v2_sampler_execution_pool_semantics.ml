(* Completeness deepening round 33 (sandbox): guardian-v2 sampler
   execution + connection-pool cluster (2026-12-25).  Census at
   59dc9713 vs upstream 52baeae: remaining plan-only 0 (round 4,
   re-verified; platform arms stay labelled unverified, never
   fake-green).  Round 32 left sampler/execution.rs and
   sampler/connection_pool.rs as the last guardian-v2 production
   files; this module deepens 50 bodies semantic 1:1 under
   upstream names, factored stages counted where upstream inlines
   them in one large body (the round-32 observation precedent):
   execution.rs 22 (RetainedCompletion::{record validity, record,
   finish reusable, finish}, SamplingExecution::
   {retryable classification, retry_after_failure 401 arm,
   retry_after_failure budget, account-changed/ensure-owner,
   run attempt reset, run lease select, run lease-owner check,
   run access-programs, run service-tier, run turn-metadata,
   run client-metadata, run stream select, run delta stage,
   run item-done stage, run completed stage, run event-error
   stage, run}, record_token_usage);
   connection_pool.rs 28 (ConnectionPool::{new, clear, replenish,
   prewarm, start_refill gate, refill spawn-opens, refill join,
   lease admission, client_setup, responses_request_kind,
   runtime_connection gates, runtime_connection error taxonomy,
   lease idle-pop validity, lease websocket arm, lease http arm,
   http transport cache, http transport init, lease final
   auth-check + metrics, headers, headers originator/request-id,
   open_connection, open_connection_with_setup identity,
   connector TLS once-cell, connect timeout + metrics,
   connect auth-check + pooled construction},
   ConnectionLease::{stream_request websocket,
   stream_request http, reuse}).
   That completes every production file of ext/guardian-v2.
   Host effects (provider/auth resolution, websocket/HTTP
   transport, TLS connector, clocks, uuid, metrics, tracing,
   task spawn) enter as injected callbacks/inputs invoked in
   upstream order; decision order, bounds, wording and state
   transitions execute for real.  No platform arms;
   platform_verified = false.  Approximations: async bodies
   resolve synchronously through the injected host (biased
   selects check the owner-changed ready flag before each await
   point, so the owner arm wins ties; the refill JoinSet joins
   FIFO and a replenish handle runs when joined/prewarmed or
   immediately when spawned from lease, preserving final pool
   state); durations are integer milliseconds; provider/auth/
   transport payloads are opaque host projections, never logged;
   semaphore permits are explicit counters released where
   upstream RAII drops them.  ococ overlap registered only: no
   ococ guardian-v2 sampler execution/pool code. *)

let platform_verified = false
let deepened_count = 50

module C = Codex_guardian_v2_conversation_observation_sampler_semantics
module L = Codex_guardian_v2_lifecycle_decisions_semantics

type metrics = C.metrics
type luna_sampler_error = C.luna_sampler_error

let sat_add a b = if a > max_int - b then max_int else a + b

(* ---- shared projections ---- *)

type request_mode = Regular | Guardian_classifier

(* AuthOwner: identity equality is host identity; is_current and
   the changed() future's readiness enter as callbacks. *)
type auth_owner = {
  owner_id : string;
  owner_is_current : unit -> bool;
  owner_changed_ready : unit -> bool;
}

(* watch::Receiver<AuthChangeState>: has_changed errors (sender
   dropped) read as changed, matching unwrap_or(true) upstream. *)
type auth_changes = {
  mutable ac_generation : int;
  mutable ac_seen_generation : int;
  ac_sender_dropped : bool;
}

let auth_changes_new generation =
  { ac_generation = generation;
    ac_seen_generation = generation;
    ac_sender_dropped = false }

let auth_changes_has_changed changes =
  changes.ac_sender_dropped
  || changes.ac_generation <> changes.ac_seen_generation

let auth_changes_borrow_and_update changes =
  changes.ac_seen_generation <- changes.ac_generation;
  changes.ac_generation

type codex_auth = { auth_uses_codex_backend : bool; auth_id : string }

type provider_info = {
  info_supports_websockets : bool;
  info_websocket_connect_timeout_ms : int;
  info_stream_idle_timeout_ms : int;
  info_is_openai : bool;
  info_requires_openai_auth : bool;
  info_env_key_present : bool;
  info_experimental_bearer_token_present : bool;
  info_provider_auth_present : bool;
  info_aws_present : bool;
  info_runtime_auth_present : bool;
}

type api_provider = {
  provider_identity : string;
  provider_url_for_path : string -> string;
  provider_headers : (string * string) list;
  mutable provider_retry_max_attempts : int;
}

type http_client_factory = { factory_network_policy : string }

type redirect_policy = Redirect_follow | Redirect_reject

(* resolve_request output (codex_model_provider): routing and
   credential payloads stay host-side. *)
type resolved_setup = {
  resolved_provider : api_provider;
  resolved_auth : codex_auth option;
  resolved_api_auth : string;
  resolved_http_client_factory : http_client_factory;
  resolved_runtime_id : string option;
  resolved_auth_owner : auth_owner option;
  resolved_redirect_policy : redirect_policy;
  resolved_auth_revision : int option;
  resolved_key : string;
  resolved_auth_changes : auth_changes option;
}

type client_setup = {
  setup_provider : api_provider;
  setup_auth : string;
  setup_http_client_factory : http_client_factory;
  setup_runtime_id : string option;
  setup_auth_owner : auth_owner option;
  setup_request_kind : request_mode;
  setup_redirect_policy : redirect_policy;
  setup_key : string;
  setup_auth_changes : auth_changes option;
}

(* ResponsesWebsocketConnection projection: stream_request takes
   the ResponsesWsRequest::ResponseCreate payload (the request
   itself here) with connection_reused=true, turn_state=None. *)
type websocket_connection = {
  ws_id : string;
  ws_is_closed : unit -> bool;
  ws_stream_request :
    C.responses_api_request -> (C.response_stream, C.api_failure) result;
}

type http_client = {
  http_id : string;
  http_stream_request :
    C.responses_api_request -> responses_options ->
    (C.response_stream, C.api_failure) result;
}

and responses_options = {
  options_session_id : string option;
  options_thread_id : string option;
  options_extra_headers : (string * string) list;
}

type pooled_connection = {
  pooled_connection : websocket_connection;
  pooled_request_kind : request_mode;
  pooled_thread_id : string;
  pooled_expires_at_ms : int;
  pooled_auth_changes : auth_changes option;
  pooled_key : string;
  pooled_runtime_id : string option;
  pooled_auth_owner : auth_owner option;
  (* _permit: the sockets-semaphore permit held while opening,
     idle, leased and draining; released on drop. *)
  mutable pooled_permit_held : bool;
}

type connection =
  | Connection_websocket of pooled_connection
  | Connection_http of http_client

type http_transport = {
  transport_url : string;
  transport_network_policy : string;
  transport_redirect_policy : redirect_policy;
  mutable transport_client : http_client option;
}

type connect_outcome =
  | Connect_timed_out
  | Connect_done of (websocket_connection, C.api_failure) result

type pool_host = {
  ph_now_ms : unit -> int;
  ph_new_thread_id : unit -> string;
  ph_provider_info : unit -> provider_info;
  ph_resolve_request : unit -> (resolved_setup, string) result;
  ph_session_id : string;
  ph_originator : string option;
  ph_default_originator : string;
  ph_header_value_valid : string -> bool;
  ph_warn_invalid_originator : string -> unit;
  ph_metrics : metrics option;
  ph_default_http_client_factory : http_client_factory;
  (* spawn_blocking(WebSocketConnector::new) then the connector
     constructor: join error vs TLS configure error wording. *)
  ph_spawn_tls_setup : unit -> (unit, string) result;
  ph_new_websocket_connector :
    http_client_factory -> (string, string) result;
  ph_connector_with_account_binding : string -> string -> string option;
  ph_default_headers : unit -> (string * string) list;
  ph_connect_websocket :
    connector:string ->
    provider:api_provider ->
    auth:string ->
    headers:(string * string) list ->
    default_headers:(string * string) list ->
    timeout_ms:int ->
    connect_outcome;
  ph_create_http_client :
    http_client_factory -> string -> redirect_policy ->
    (http_client, string) result;
  (* classifications semaphore acquire: Error is the closed-
     semaphore message rendered into ApiError::Stream. *)
  ph_acquire_classification : unit -> (unit, string) result;
  (* HTTP stream_request bounded by stream_idle_timeout: the
     timeout arm is reported explicitly. *)
  ph_http_stream :
    http_client -> C.responses_api_request -> responses_options ->
    timeout_ms:int -> (C.response_stream, C.api_failure) result option;
}

type connection_pool = {
  pool_host : pool_host;
  mutable pool_idle : pooled_connection list;
  mutable pool_classification_permits : int;
  mutable pool_socket_permits : int;
  mutable pool_replenishing_held : bool;
  mutable pool_retry_after_ms : int option;
  mutable pool_http_transport : http_transport option;
  mutable pool_websocket_connector : string option;
}

type connection_lease = {
  lease_thread_id : string;
  lease_request_kind : request_mode;
  lease_auth_owner : auth_owner option;
  lease_connection : connection;
  lease_pool : connection_pool;
  mutable lease_permit_held : bool;
  mutable lease_consumed : bool;
}

let connect_cooldown_ms = 5 * 60 * 1000
let max_websocket_age_ms = 55 * 60 * 1000
let max_concurrent_opens = 4
let refill_low_watermark = C.initial_websocket_connections / 2
let responses_websockets_beta = "responses_websockets=2026-02-06"
let account_routing_header = "x-openai-account-routing-override"

let api_stream_error message =
  C.Err_api (L.Api_stream, message)

let api_failure_to_error = function
  | C.Failure_other (error, message) -> C.Err_api (error, message)
  | C.Failure_response_incomplete _ ->
      C.Err_api (L.Api_response_incomplete, "")

let release_socket_permit pool pooled =
  if pooled.pooled_permit_held then begin
    pooled.pooled_permit_held <- false;
    pool.pool_socket_permits <- pool.pool_socket_permits + 1
  end

let drop_pooled pool pooled = release_socket_permit pool pooled

let release_classification_permit pool lease =
  if lease.lease_permit_held then begin
    lease.lease_permit_held <- false;
    pool.pool_classification_permits <-
      pool.pool_classification_permits + 1
  end

(* ConnectionLease drop without reuse: the websocket socket is
   discarded (not returned idle), both permits released. *)
let drop_lease lease =
  if not lease.lease_consumed then begin
    lease.lease_consumed <- true;
    (match lease.lease_connection with
     | Connection_websocket pooled -> drop_pooled lease.lease_pool pooled
     | Connection_http _ -> ());
    release_classification_permit lease.lease_pool lease
  end

(* ---- connection_pool.rs: construction and clearing ---- *)

let connection_pool_new host =
  { pool_host = host;
    pool_idle = [];
    pool_classification_permits = C.max_concurrent_requests;
    pool_socket_permits = C.max_concurrent_requests;
    pool_replenishing_held = false;
    pool_retry_after_ms = None;
    pool_http_transport = None;
    pool_websocket_connector = None }

let connection_pool_clear pool =
  List.iter (drop_pooled pool) pool.pool_idle;
  pool.pool_idle <- []

(* ---- headers / request kind ---- *)

let header_insert headers name value =
  (name, value) :: List.remove_assoc name headers

(* build_session_headers: invalid values are silently skipped by
   insert_header upstream. *)
let build_session_headers host session_id thread_id =
  let headers = [] in
  let headers =
    match session_id with
    | Some id when host.ph_header_value_valid id ->
        header_insert headers "session-id" id
    | _ -> headers
  in
  match thread_id with
  | Some id when host.ph_header_value_valid id ->
      header_insert headers "thread-id" id
  | _ -> headers

(* add_originator_header: the default originator is a no-op,
   invalid values warn and are ignored. *)
let add_originator_header host headers originator =
  if originator = host.ph_default_originator then headers
  else if host.ph_header_value_valid originator then
    header_insert headers "originator" originator
  else begin
    host.ph_warn_invalid_originator originator;
    headers
  end

let connection_pool_headers pool thread_id request_kind =
  let host = pool.pool_host in
  let headers =
    build_session_headers host (Some host.ph_session_id) (Some thread_id)
  in
  let headers =
    if request_kind = Guardian_classifier then
      header_insert headers "x-codex-guardian" "classifier"
    else headers
  in
  let headers = header_insert headers "x-openai-subagent" "guardian" in
  let window_id = thread_id ^ ":0" in
  if not (host.ph_header_value_valid window_id) then
    Error
      (api_stream_error
         ("invalid classifier window ID: invalid header value"))
  else
    let headers = header_insert headers "x-codex-window-id" window_id in
    let headers =
      header_insert headers "x-openai-internal-codex-responses-lite" "true"
    in
    let headers =
      match host.ph_originator with
      | Some originator -> add_originator_header host headers originator
      | None -> headers
    in
    let headers =
      if host.ph_header_value_valid thread_id then
        header_insert headers "x-client-request-id" thread_id
      else headers
    in
    Ok headers

let connection_pool_responses_request_kind pool auth =
  let info = pool.pool_host.ph_provider_info () in
  if
    (match auth with
     | Some auth -> auth.auth_uses_codex_backend
     | None -> false)
    && info.info_is_openai && info.info_requires_openai_auth
    && not info.info_env_key_present
    && not info.info_experimental_bearer_token_present
    && not info.info_provider_auth_present
    && not info.info_aws_present
  then Guardian_classifier
  else Regular

(* ---- client_setup ---- *)

let connection_pool_client_setup pool =
  match pool.pool_host.ph_resolve_request () with
  | Error message -> Error (C.Err_provider message)
  | Ok resolved ->
      let generation =
        Option.map auth_changes_borrow_and_update
          resolved.resolved_auth_changes
      in
      if generation <> resolved.resolved_auth_revision then
        Error
          (api_stream_error
             "authentication changed while resolving routing")
      else
        Ok
          { setup_provider = resolved.resolved_provider;
            setup_auth = resolved.resolved_api_auth;
            setup_http_client_factory =
              resolved.resolved_http_client_factory;
            setup_runtime_id = resolved.resolved_runtime_id;
            setup_auth_owner = resolved.resolved_auth_owner;
            setup_request_kind =
              connection_pool_responses_request_kind pool
                resolved.resolved_auth;
            setup_redirect_policy = resolved.resolved_redirect_policy;
            setup_key = resolved.resolved_key;
            setup_auth_changes = resolved.resolved_auth_changes }

(* ---- open_connection_with_setup ---- *)

(* websocket_connector OnceCell get_or_try_init: a failed init
   leaves the cell empty for the next opener. *)
let websocket_connector pool =
  match pool.pool_websocket_connector with
  | Some connector -> Ok connector
  | None -> (
      let host = pool.pool_host in
      match host.ph_spawn_tls_setup () with
      | Error error ->
          Error
            (C.Failure_other
               (L.Api_stream,
                "websocket TLS setup task failed: " ^ error))
      | Ok () -> (
          match
            host.ph_new_websocket_connector
              host.ph_default_http_client_factory
          with
          | Error error ->
              Error
                (C.Failure_other
                   (L.Api_stream,
                    "failed to configure websocket TLS: " ^ error))
          | Ok connector ->
              pool.pool_websocket_connector <- Some connector;
              Ok connector))

let open_connection_with_setup pool setup =
  let host = pool.pool_host in
  let thread_id = host.ph_new_thread_id () in
  match connection_pool_headers pool thread_id setup.setup_request_kind with
  | Error error -> Error error
  | Ok headers ->
      let headers =
        header_insert headers "openai-beta" responses_websockets_beta
      in
      let info = host.ph_provider_info () in
      let started_at = host.ph_now_ms () in
      let result =
        match websocket_connector pool with
        | Error failure -> Error (api_failure_to_error failure)
        | Ok connector -> (
            match
              host.ph_connector_with_account_binding connector
                setup.setup_http_client_factory.factory_network_policy
            with
            | None ->
                Error
                  (C.Err_api
                     ( L.Api_transport L.Transport_build,
                       "websocket credentials and transport have \
                        different account policies" ))
            | Some bound -> (
                match
                  host.ph_connect_websocket ~connector:bound
                    ~provider:setup.setup_provider ~auth:setup.setup_auth
                    ~headers
                    ~default_headers:(host.ph_default_headers ())
                    ~timeout_ms:info.info_websocket_connect_timeout_ms
                with
                | Connect_timed_out -> Error C.Err_connection_timeout
                | Connect_done (Ok connection) -> Ok connection
                | Connect_done (Error failure) ->
                    Error (api_failure_to_error failure)))
      in
      (match host.ph_metrics with
       | None -> ()
       | Some metrics ->
           let outcome =
             match result with Ok _ -> "success" | Error _ -> "failure"
           in
           let tags =
             [ ("endpoint", "/responses"); ("outcome", outcome) ]
             @ (match result with
                | Ok _ -> []
                | Error error ->
                    [ ( "failure_reason",
                        C.luna_sampler_error_failure_reason error ) ])
           in
           metrics.histogram "codex.guardian_v2.connection.duration_ms"
             (max 0 (host.ph_now_ms () - started_at))
             tags);
      (match result with
       | Error error -> Error error
       | Ok connection ->
           if
             match setup.setup_auth_changes with
             | Some changes -> auth_changes_has_changed changes
             | None -> false
           then
             Error
               (C.Err_api
                  ( L.Api_transport L.Transport_build,
                    "authentication changed while connecting" ))
           else
             Ok
               { pooled_connection = connection;
                 pooled_request_kind = setup.setup_request_kind;
                 pooled_thread_id = thread_id;
                 pooled_expires_at_ms =
                   host.ph_now_ms () + max_websocket_age_ms;
                 pooled_auth_changes = setup.setup_auth_changes;
                 pooled_key = setup.setup_key;
                 pooled_runtime_id = setup.setup_runtime_id;
                 pooled_auth_owner = setup.setup_auth_owner;
                 pooled_permit_held = true })

let open_connection pool =
  match connection_pool_client_setup pool with
  | Error error -> Error error
  | Ok setup -> open_connection_with_setup pool setup

(* ---- refill (start_refill / replenish / prewarm) ---- *)

(* One background worker fills the pool with bounded concurrent
   opens before it empties; opening timeouts pause replenishment
   (cooldown) without discarding healthy in-flight opens, and
   any failure stops spawning new opens while in-flight opens
   still drain into the pool. *)
let refill_worker pool =
  let opening = ref [] in
  let failed = ref false in
  let rec loop () =
    let idle = List.length pool.pool_idle in
    let rec spawn () =
      if
        (not !failed)
        && idle + List.length !opening
           < C.initial_websocket_connections
        && List.length !opening < max_concurrent_opens
        && pool.pool_socket_permits > 0
      then begin
        pool.pool_socket_permits <- pool.pool_socket_permits - 1;
        opening := !opening @ [ fun () -> open_connection pool ];
        spawn ()
      end
    in
    spawn ();
    match !opening with
    | [] -> ()
    | next :: rest ->
        opening := rest;
        (match next () with
         | Ok connection ->
             if
               List.length pool.pool_idle
               < C.initial_websocket_connections
             then pool.pool_idle <- pool.pool_idle @ [ connection ]
             else drop_pooled pool connection
         | Error error ->
             failed := true;
             pool.pool_socket_permits <- pool.pool_socket_permits + 1;
             if error = C.Err_connection_timeout then
               pool.pool_retry_after_ms <-
                 Some (pool.pool_host.ph_now_ms () + connect_cooldown_ms));
        loop ()
  in
  loop ()

(* Returns the refill handle when one starts; runtime sources
   must be reauthenticated when a classification is admitted, so
   they never refill, and the cooldown gate never sleeps. *)
let start_refill pool =
  let info = pool.pool_host.ph_provider_info () in
  if info.info_runtime_auth_present then None
  else
    match pool.pool_retry_after_ms with
    | Some deadline when pool.pool_host.ph_now_ms () < deadline -> None
    | _ ->
        pool.pool_retry_after_ms <- None;
        Some
          (fun () ->
            refill_worker pool;
            pool.pool_replenishing_held <- false)

(* Never waits for another opener or sleeps through the
   cooldown: try_lock_owned only. *)
let connection_pool_replenish pool =
  if pool.pool_replenishing_held then None
  else begin
    pool.pool_replenishing_held <- true;
    match start_refill pool with
    | Some handle -> Some handle
    | None ->
        pool.pool_replenishing_held <- false;
        None
  end

(* Explicit prewarming waits for any existing refill before
   checking readiness; the synchronous host runs a held refill
   inline first. *)
let connection_pool_prewarm pool =
  if pool.pool_replenishing_held then
    (* A refill is already running host-side; readiness is
       checked after it, which the host models by completing it
       before this call returns its state. *)
    ()
  else begin
    pool.pool_replenishing_held <- true;
    match start_refill pool with
    | Some handle -> handle ()
    | None -> pool.pool_replenishing_held <- false
  end

(* ---- runtime_connection ---- *)

let runtime_connection pool setup =
  let host = pool.pool_host in
  let info = host.ph_provider_info () in
  if setup.setup_runtime_id = None || not info.info_supports_websockets
  then Ok None
  else if
    match pool.pool_retry_after_ms with
    | Some deadline -> host.ph_now_ms () < deadline
    | None -> false
  then Ok None
  else if pool.pool_socket_permits <= 0 then Ok None
  else begin
    pool.pool_socket_permits <- pool.pool_socket_permits - 1;
    match open_connection_with_setup pool setup with
    | Ok connection -> Ok (Some connection)
    | Error C.Err_connection_timeout ->
        pool.pool_socket_permits <- pool.pool_socket_permits + 1;
        pool.pool_retry_after_ms <-
          Some (host.ph_now_ms () + connect_cooldown_ms);
        Ok None
    | Error
        (C.Err_api
           ( L.Api_transport (L.Transport_policy | L.Transport_build),
             _ ) as error) ->
        pool.pool_socket_permits <- pool.pool_socket_permits + 1;
        Error error
    | Error
        (C.Err_api
           (L.Api_transport (L.Transport_http status), _) as error)
      when status = 401 || status = 403 || status = 429 ->
        pool.pool_socket_permits <- pool.pool_socket_permits + 1;
        Error error
    | Error _ ->
        (* Unsupported upgrades and connection failures can still
           use HTTP. *)
        pool.pool_socket_permits <- pool.pool_socket_permits + 1;
        Ok None
  end

(* ---- lease ---- *)

let idle_connection_valid pool setup connection =
  connection.pooled_key = setup.setup_key
  && connection.pooled_runtime_id = setup.setup_runtime_id
  && (match (connection.pooled_auth_owner, setup.setup_auth_owner) with
      | None, None -> true
      | Some a, Some b -> a.owner_id = b.owner_id
      | _ -> false)
  && (match connection.pooled_auth_changes with
      | None -> true
      | Some changes -> not (auth_changes_has_changed changes))
  && pool.pool_host.ph_now_ms () < connection.pooled_expires_at_ms
  && not (connection.pooled_connection.ws_is_closed ())

(* Pops idle sockets (LIFO) discarding stale ones until a valid
   socket or an empty pool. *)
let pop_valid_idle pool setup =
  let rec loop () =
    match List.rev pool.pool_idle with
    | [] -> None
    | connection :: rest_rev ->
        pool.pool_idle <- List.rev rest_rev;
        if idle_connection_valid pool setup connection then
          Some connection
        else begin
          drop_pooled pool connection;
          loop ()
        end
  in
  loop ()

let http_transport_for pool setup provider =
  let host = pool.pool_host in
  (* Sampling owns the retry budget across both transports. *)
  provider.provider_retry_max_attempts <- 0;
  let url = provider.provider_url_for_path "/responses" in
  let redirect_policy =
    if List.mem_assoc account_routing_header provider.provider_headers
    then Redirect_reject
    else setup.setup_redirect_policy
  in
  let transport =
    match pool.pool_http_transport with
    | Some cached
      when cached.transport_url = url
           && cached.transport_redirect_policy = redirect_policy
           && cached.transport_network_policy
              = setup.setup_http_client_factory.factory_network_policy ->
        cached
    | _ ->
        let transport =
          { transport_url = url;
            transport_network_policy =
              setup.setup_http_client_factory.factory_network_policy;
            transport_redirect_policy = redirect_policy;
            transport_client = None }
        in
        pool.pool_http_transport <- Some transport;
        transport
  in
  match transport.transport_client with
  | Some client -> Ok (client, url, redirect_policy)
  | None -> (
      match
        host.ph_create_http_client setup.setup_http_client_factory url
          redirect_policy
      with
      | Error message ->
          Error
            (C.Err_api (L.Api_transport L.Transport_build, message))
      | Ok client ->
          transport.transport_client <- Some client;
          Ok (client, url, redirect_policy))

let connection_pool_lease pool =
  let host = pool.pool_host in
  let started = host.ph_now_ms () in
  match host.ph_acquire_classification () with
  | Error message -> Error (api_stream_error message)
  | Ok () ->
      if pool.pool_classification_permits <= 0 then
        Error (api_stream_error "classification semaphore closed")
      else begin
        pool.pool_classification_permits <-
          pool.pool_classification_permits - 1;
        let admitted = host.ph_now_ms () in
        let release () =
          pool.pool_classification_permits <-
            pool.pool_classification_permits + 1
        in
        match connection_pool_client_setup pool with
        | Error error ->
            release ();
            Error error
        | Ok setup -> (
            match runtime_connection pool setup with
            | Error error ->
                release ();
                Error error
            | Ok fresh_connection ->
                let setup_finished = host.ph_now_ms () in
                let connection =
                  if setup.setup_runtime_id <> None then fresh_connection
                  else pop_valid_idle pool setup
                in
                let leased =
                  match connection with
                  | Some pooled ->
                      if
                        List.length pool.pool_idle
                        <= refill_low_watermark
                      then
                        (match connection_pool_replenish pool with
                         | Some handle -> handle ()
                         | None -> ());
                      Ok
                        ( Connection_websocket pooled,
                          pooled.pooled_thread_id,
                          pooled.pooled_request_kind )
                  | None -> (
                      (match connection_pool_replenish pool with
                       | Some handle -> handle ()
                       | None -> ());
                      match
                        http_transport_for pool setup setup.setup_provider
                      with
                      | Error error -> Error error
                      | Ok (client, _, _) ->
                          Ok
                            ( Connection_http client,
                              host.ph_new_thread_id (),
                              setup.setup_request_kind ))
                in
                match leased with
                | Error error ->
                    release ();
                    Error error
                | Ok (connection, thread_id, request_kind) ->
                    if
                      match setup.setup_auth_changes with
                      | Some changes -> auth_changes_has_changed changes
                      | None -> false
                    then begin
                      (match connection with
                       | Connection_websocket pooled ->
                           drop_pooled pool pooled
                       | Connection_http _ -> ());
                      release ();
                      Error
                        (api_stream_error
                           "authentication changed while leasing")
                    end
                    else begin
                      (match host.ph_metrics with
                       | None -> ()
                       | Some metrics ->
                           let transport =
                             match connection with
                             | Connection_websocket _ -> "websocket"
                             | Connection_http _ -> "http"
                           in
                           List.iter
                             (fun (stage, duration) ->
                               metrics.histogram
                                 "codex.guardian_v2.connection.lease.duration_ms"
                                 (max 0 duration)
                                 [ ("stage", stage);
                                   ("transport", transport) ])
                             [ ("admission", admitted - started);
                               ("setup", setup_finished - admitted);
                               ("total", host.ph_now_ms () - started) ]);
                      Ok
                        { lease_thread_id = thread_id;
                          lease_request_kind = request_kind;
                          lease_auth_owner = setup.setup_auth_owner;
                          lease_connection = connection;
                          lease_pool = pool;
                          lease_permit_held = true;
                          lease_consumed = false }
                    end)
      end

(* ---- ConnectionLease stream_request / reuse ---- *)

let connection_lease_stream_request lease request =
  let pool = lease.lease_pool in
  let host = pool.pool_host in
  match lease.lease_connection with
  | Connection_websocket pooled ->
      pooled.pooled_connection.ws_stream_request request
  | Connection_http client -> (
      match
        connection_pool_headers pool lease.lease_thread_id
          lease.lease_request_kind
      with
      | Error error ->
          Error
            (C.Failure_other
               (L.Api_stream, C.luna_sampler_error_to_string error))
      | Ok extra_headers -> (
          let options =
            { options_session_id = Some host.ph_session_id;
              options_thread_id = Some lease.lease_thread_id;
              options_extra_headers = extra_headers }
          in
          let info = host.ph_provider_info () in
          match
            host.ph_http_stream client request options
              ~timeout_ms:info.info_stream_idle_timeout_ms
          with
          | None ->
              Error
                (C.Failure_other
                   (L.Api_transport L.Transport_timeout, ""))
          | Some result -> result))

(* Only a non-runtime, still-open websocket returns to the idle
   pool; HTTP and runtime sockets are discarded.  The
   classification permit drops with the lease either way. *)
let connection_lease_reuse lease =
  if not lease.lease_consumed then begin
    lease.lease_consumed <- true;
    (match lease.lease_connection with
     | Connection_websocket pooled
       when pooled.pooled_runtime_id = None
            && not (pooled.pooled_connection.ws_is_closed ()) ->
         lease.lease_pool.pool_idle <-
           lease.lease_pool.pool_idle @ [ pooled ]
     | Connection_websocket pooled -> drop_pooled lease.lease_pool pooled
     | Connection_http _ -> ());
    release_classification_permit lease.lease_pool lease
  end

(* ---- execution.rs: RetainedCompletion ---- *)

let retained_item_valid item =
  match item.C.item_kind with
  | "message" ->
      item.C.item_role = Some "assistant"
      && List.for_all
           (fun (kind, _) -> kind = "output_text")
           item.C.item_content
  | "reasoning" -> (
      match item.C.item_encrypted_content with
      | Some content -> content <> ""
      | None -> false)
  | _ -> false

let retained_completion_record estimate_tokens completion item =
  match completion.C.completion_output with
  | None -> ()
  | Some output ->
      let tokens = estimate_tokens item in
      if
        tokens > completion.C.completion_remaining_tokens
        || tokens > 10_000
        || not (retained_item_valid item)
      then
        (* Retention failure does not invalidate an already
           published score. *)
        completion.C.completion_output <- None
      else begin
        completion.C.completion_remaining_tokens <-
          completion.C.completion_remaining_tokens - tokens;
        completion.C.completion_output <- Some (output @ [ item ])
      end

let retained_completion_reusable completion result =
  match result with
  | Ok score ->
      (score = "high" || score = "low")
      && (match completion.C.completion_early_score with
          | None -> true
          | Some early -> early = score)
  | Error _ -> false

let retained_completion_finish completion result telemetry =
  let reusable = retained_completion_reusable completion result in
  (match completion.C.completion_ready with
   | Some ready ->
       completion.C.completion_ready <- None;
       C.sampling_telemetry_deliver telemetry ready result
   | None -> ());
  match completion.C.completion_output with
  | Some output when reusable && output <> [] -> Some output
  | _ -> None

(* ---- execution.rs: record_token_usage ---- *)

let token_usage_cached_input usage =
  max 0 usage.C.usage_cached_input_tokens

let token_usage_non_cached_input usage =
  max 0 (usage.C.usage_input_tokens - token_usage_cached_input usage)

(* tokens_in_context_window is total_tokens upstream. *)
let token_usage_tokens_in_context_window usage = usage.C.usage_total_tokens

let record_token_usage (metrics : metrics option) usage =
  match (metrics, usage) with
  | Some metrics, Some usage ->
      List.iter
        (fun (token_type, value) ->
          metrics.histogram C.classification_token_usage_metric value
            [ ("token_type", token_type) ])
        [ ("total", max 0 usage.C.usage_total_tokens);
          ("input", max 0 usage.C.usage_input_tokens);
          ("cached_input", token_usage_cached_input usage);
          ( "cache_write_input",
            max 0 usage.C.usage_cache_write_input_tokens );
          ("non_cached_input", token_usage_non_cached_input usage);
          ("output", max 0 usage.C.usage_output_tokens);
          ( "reasoning_output",
            max 0 usage.C.usage_reasoning_output_tokens ) ]
  | _ -> ()

(* ---- execution.rs: SamplingExecution ---- *)

type unauthorized_recovery = {
  recovery_has_next : unit -> bool;
  recovery_next : unit -> (unit, string) result;
}

type execution_host = {
  eh_pool : connection_pool;
  (* SamplingExecution.auth_owner live object (round 32 carried
     only its identity on the execution record). *)
  eh_auth_owner : auth_owner option;
  eh_make_auth_recovery : unit -> unauthorized_recovery option;
  eh_provider_auth : unit -> codex_auth option;
  eh_cyber_access_program_for_auth :
    codex_auth option -> string -> (string list option, string) result;
  eh_estimate_input_tokens : C.response_item -> int;
  eh_response_host : C.response_host;
  eh_runtime_present : bool;
}

let max_sampling_retries = 2

let responses_lite_metadata_key =
  "ws_request_header_x_openai_internal_codex_responses_lite"

let turn_metadata_key = "x-codex-turn-metadata"

let account_changed_error =
  C.Err_provider "account changed during Luna classification"

let ensure_account_owner owner =
  match owner with
  | Some owner when not (owner.owner_is_current ()) ->
      Error account_changed_error
  | _ -> Ok ()

(* Biased select arm: an absent owner pends forever, so only a
   present owner whose changed() future is ready wins. *)
let owner_changed_wins owner =
  match owner with
  | Some owner -> owner.owner_changed_ready ()
  | None -> false

type retry_classification =
  | Retryable
  | Not_retryable
  | Unauthorized

let retry_classification = function
  | C.Err_connection_timeout -> Retryable
  | C.Err_api (error, _) -> (
      match error with
      | L.Api_retryable | L.Api_rate_limit_exceeded | L.Api_stream
      | L.Api_websocket_message_too_large | L.Api_content_filter
      | L.Api_server_overloaded | L.Api_policy_capacity_unavailable
      | L.Api_flex_unavailable ->
          Retryable
      | L.Api_transport
          ( L.Transport_retry_limit | L.Transport_timeout
          | L.Transport_connection | L.Transport_network ) ->
          Retryable
      | L.Api_transport (L.Transport_http status) | L.Api_api status ->
          if status = 401 then Unauthorized
          else if (status >= 500 && status <= 599) || status = 429 then
            Retryable
          else Not_retryable
      | L.Api_transport
          ( L.Transport_build | L.Transport_response_too_large
          | L.Transport_policy )
      | L.Api_context_window_exceeded | L.Api_response_incomplete
      | L.Api_spend_limit_exceeded | L.Api_quota_exceeded
      | L.Api_usage_not_included | L.Api_session_budget_exceeded
      | L.Api_rate_limit | L.Api_invalid_request
      | L.Api_invalid_audio_input | L.Api_model_not_found
      | L.Api_invalid_prompt | L.Api_inference_hook_denied
      | L.Api_access_program_not_enabled | L.Api_strong_session_required
      | L.Api_content_policy_violation | L.Api_misalignment_policy_violation
      | L.Api_cyber_policy | L.Api_bio_policy ->
          Not_retryable)
  | C.Err_provider _ | C.Err_missing_output | C.Err_output_too_large
  | C.Err_root_evidence_unavailable | C.Err_superseded
  | C.Err_input_too_large | C.Err_queue_full ->
      Not_retryable

(* The 401 arm does not consume the ordinary retry budget:
   recovery.has_next/next gate it, the pool is cleared, and the
   retry is recorded as http_401/auth_recovery. *)
let retry_after_failure host execution error auth_recovery retries =
  match retry_classification error with
  | Unauthorized -> (
      match !auth_recovery with
      | None -> false
      | Some recovery ->
          if
            (not (recovery.recovery_has_next ()))
            || Result.is_error (recovery.recovery_next ())
          then false
          else begin
            connection_pool_clear host.eh_pool;
            C.record_retry execution.C.exec_config.C.cfg_metrics
              "http_401" "auth_recovery";
            true
          end)
  | Retryable when !retries < max_sampling_retries ->
      retries := !retries + 1;
      C.record_retry execution.C.exec_config.C.cfg_metrics
        (C.luna_sampler_error_failure_reason error)
        "transport";
      true
  | Retryable | Not_retryable -> false

let json_escape s =
  let buffer = Buffer.create (String.length s + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buffer "\\\""
      | '\\' -> Buffer.add_string buffer "\\\\"
      | '\n' -> Buffer.add_string buffer "\\n"
      | '\r' -> Buffer.add_string buffer "\\r"
      | '\t' -> Buffer.add_string buffer "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buffer
            (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buffer c)
    s;
  Buffer.contents buffer

let turn_metadata_json execution thread_id =
  let fields =
    [ ("session_id", execution.C.exec_config.C.cfg_session_id);
      ("thread_id", thread_id);
      ( "guardian_classifier_source_thread_id",
        execution.C.exec_config.C.cfg_thread_id );
      ("turn_id", execution.C.exec_turn_id);
      ("parent_turn_id", execution.C.exec_parent_turn_id);
      ("thread_source", "guardian_classifier");
      ("turn_trigger", "guardian_classifier") ]
    @ (match execution.C.exec_root_turn_id with
       | Some root -> [ ("root_turn_id", root) ]
       | None -> [])
  in
  "{"
  ^ String.concat ","
      (List.map
         (fun (key, value) ->
           "\"" ^ key ^ "\":\"" ^ json_escape value ^ "\"")
         fields)
  ^ "}"

let client_metadata execution lease =
  let thread_id = lease.lease_thread_id in
  let metadata =
    [ ("session_id", execution.C.exec_config.C.cfg_session_id);
      ("thread_id", thread_id);
      ("turn_id", execution.C.exec_turn_id);
      ("parent_turn_id", execution.C.exec_parent_turn_id);
      ("x-openai-subagent", "guardian");
      (* Classifier requests do not advance their own context
         window. *)
      ("x-codex-window-id", thread_id ^ ":0");
      (responses_lite_metadata_key, "true") ]
  in
  let metadata =
    match execution.C.exec_root_turn_id with
    | Some root -> metadata @ [ ("root_turn_id", root) ]
    | None -> metadata
  in
  let metadata =
    metadata
    @ [ (turn_metadata_key, turn_metadata_json execution thread_id) ]
  in
  match (lease.lease_request_kind, execution.C.exec_parent_response_id) with
  | Guardian_classifier, Some parent ->
      metadata @ [ ("parent_response_id", parent) ]
  | _ -> metadata

type consume_outcome =
  | Consume_retry
  | Consume_done of (string, luna_sampler_error) result

let sampling_execution_run host execution completion telemetry =
  let owner = host.eh_auth_owner in
  let retries = ref 0 in
  let auth_recovery = ref (host.eh_make_auth_recovery ()) in
  let retention_budget = completion.C.completion_remaining_tokens in
  let rec attempt () =
    match ensure_account_owner owner with
    | Error error -> Error error
    | Ok () ->
        telemetry.C.telemetry_attempts <-
          sat_add telemetry.C.telemetry_attempts 1;
        completion.C.completion_output <- Some [];
        completion.C.completion_remaining_tokens <- retention_budget;
        if owner_changed_wins owner then Error account_changed_error
        else
          match connection_pool_lease host.eh_pool with
          | Error error ->
              if
                retry_after_failure host execution error auth_recovery
                  retries
              then attempt ()
              else Error error
          | Ok lease -> (
              let owner_mismatch =
                match owner with
                | None -> false
                | Some owner -> (
                    match lease.lease_auth_owner with
                    | Some lease_owner ->
                        lease_owner.owner_id <> owner.owner_id
                    | None -> true)
              in
              if owner_mismatch then begin
                drop_lease lease;
                Error account_changed_error
              end
              else
                let access_programs =
                  match execution.C.exec_cyber_access_program with
                  | None ->
                      (* Omitted programs need no auth lookup, which
                         can refresh credentials. *)
                      Ok None
                  | Some program ->
                      if owner_changed_wins owner then
                        Error account_changed_error
                      else
                        let auth = host.eh_provider_auth () in
                        (match
                           host.eh_cyber_access_program_for_auth auth
                             program
                         with
                         | Ok programs -> Ok programs
                         | Error message -> Error (C.Err_provider message))
                in
                match access_programs with
                | Error error ->
                    drop_lease lease;
                    Error error
                | Ok programs -> (
                    match ensure_account_owner owner with
                    | Error error ->
                        drop_lease lease;
                        Error error
                    | Ok () ->
                        execution.C.exec_request.C.api_access_programs <-
                          programs;
                        execution.C.exec_request.C.api_service_tier <-
                          (if
                             lease.lease_request_kind
                             = Guardian_classifier
                           then None
                           else
                             execution.C.exec_config.C.cfg_service_tier);
                        execution.C.exec_request.C.api_client_metadata <-
                          Some (client_metadata execution lease);
                        if owner_changed_wins owner then begin
                          drop_lease lease;
                          Error account_changed_error
                        end
                        else
                          match
                            connection_lease_stream_request lease
                              execution.C.exec_request
                          with
                          | Error failure ->
                              let error = api_failure_to_error failure in
                              drop_lease lease;
                              if
                                retry_after_failure host execution error
                                  auth_recovery retries
                              then attempt ()
                              else Error error
                          | Ok stream ->
                              consume_stream lease stream))
  and consume_stream lease stream =
    let pending =
      C.pending_response_new stream
        { C.lease_reuse = (fun () -> connection_lease_reuse lease) }
        execution.C.exec_config.C.cfg_metrics execution.C.exec_usage
    in
    let output = ref "" in
    let drop_pending () =
      C.pending_response_drop host.eh_response_host
        ~runtime_present:host.eh_runtime_present pending
    in
    let rec consume () =
      if owner_changed_wins owner then
        Consume_done (Error account_changed_error)
      else
        match C.pending_response_next host.eh_response_host pending with
        | None -> Consume_done (Error C.Err_missing_output)
        | Some event -> (
            match ensure_account_owner owner with
            | Error error -> Consume_done (Error error)
            | Ok () -> (
                match event with
                | Error failure ->
                    let error = api_failure_to_error failure in
                    if completion.C.completion_ready = None then
                      Consume_done (Error error)
                    else if
                      retry_after_failure host execution error
                        auth_recovery retries
                    then Consume_retry
                    else Consume_done (Error error)
                | Ok (C.Event_output_text_delta delta) ->
                    if completion.C.completion_ready = None then consume ()
                    else if delta = "" then consume ()
                    else if String.length delta > C.max_output_bytes then
                      Consume_done (Error C.Err_output_too_large)
                    else begin
                      (* The first output token is the complete
                         classification; later output cannot revise
                         it and only drains for reuse/accounting. *)
                      completion.C.completion_early_score <- Some delta;
                      (match completion.C.completion_ready with
                       | Some ready ->
                           completion.C.completion_ready <- None;
                           C.sampling_telemetry_deliver telemetry ready
                             (Ok delta)
                       | None -> ());
                      consume ()
                    end
                | Ok (C.Event_output_item_done item) ->
                    retained_completion_record
                      host.eh_estimate_input_tokens completion item;
                    if
                      item.C.item_kind = "message"
                      && item.C.item_role = Some "assistant"
                    then
                      List.iter
                        (fun (kind, text) ->
                          if kind = "output_text" then
                            output := !output ^ text)
                        item.C.item_content;
                    if String.length !output > C.max_output_bytes then
                      Consume_done (Error C.Err_output_too_large)
                    else consume ()
                | Ok (C.Event_completed { completed_token_usage; _ }) ->
                    completion.C.completion_reported_tokens <-
                      (match completed_token_usage with
                       | Some usage ->
                           let tokens =
                             token_usage_tokens_in_context_window usage
                           in
                           if tokens > 0 then Some tokens else None
                       | None -> None);
                    C.pending_response_reuse pending;
                    if !output <> "" then Consume_done (Ok !output)
                    else Consume_done (Error C.Err_missing_output)
                | Ok C.Event_other ->
                    if String.length !output > C.max_output_bytes then
                      Consume_done (Error C.Err_output_too_large)
                    else consume ()))
    in
    match consume () with
    | Consume_retry ->
        drop_pending ();
        attempt ()
    | Consume_done result ->
        (* Every non-completed exit drops PendingResponse:
           interrupt, bounded drain, then lease reuse.  The
           completed arm already took it via reuse. *)
        if pending.C.pending_response <> None then drop_pending ();
        result
  in
  attempt ()
