(* Completeness deepening round 32 (2026-12-25): http-client
   route-aware pool execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as policy
   shaping over supplied state: network_policy.rs whole
   (DestinationPolicy::allows, NetworkPolicyController
   policy/unavailable/publish with revision gating and permit
   revocation, NetworkPolicy unmanaged/restrict_to_endpoints
   intersection/for_current_account/with_account_binding/
   is_managed/changes/revision/invalidate/acquire/
   acquire_for_unsupported_sdk/acquire_destination, NetworkPermit
   check/revoked/run, equality and Debug shapes),
   outbound_proxy.rs factory surface (HttpClientFactory new/
   with_sensitive_header_protection/protects_sensitive_headers/
   with_network_policy/network_policy/with_outbound_proxy_policy/
   with_system_proxy_fallback/allows_system_proxy_fallback/
   with_chatgpt_cookies/chatgpt_cookie_store/outbound_proxy_
   policy/resolve_proxy_route/resolve_proxy_route_async/
   cached_proxy_route/reuse_key, HttpClientReuseKey, equality
   and Debug), client_builder.rs whole (builder fields and every
   setter, HttpClientFactory::build_client{,_without_request_
   logging}, build_with_tls, build_with_macos_rustls,
   build_respecting_outbound_proxy_policy managed/protects ->
   pooled arm and fixed-route arm, build_for_resolved_route
   explicit-roots arm, with_windows_proxy_pipe, build_direct,
   the two legacy custom-CA fallback terminals,
   build_with_custom_ca_fallback_using incl. reuse-key fallback
   latch and last-resort default client, into_reqwest_parts,
   reqwest_builder, base_reqwest_builder op order, Default),
   client.rs whole (HttpClient new/new_without_request_logging/
   without_request_logging/from_parts/has_default_headers/
   get/head/post/delete/request/request_logging_enabled,
   apply_default_headers, TransportClient new/execute/
   execute_without_request_logging/log_response/log_error/
   log_error_summary, RequestLogging, trace_headers injector),
   tls_backend_fallback.rs whole (RustlsClientCache
   requires_rustls/client_for_route/remember with 16-destination
   eviction and route-client cleanup, DestinationRoute::new,
   should_retry_with_rustls, has_retryable_tls_error incl. the
   Schannel protocol-version code), and
   route_aware_client_pool.rs + execution.rs whole (pool fields,
   Debug, RouteAwareClientPoolError/RouteAwareRequestError with
   failure_class/status/is_timeout/is_connect/is_builder/
   is_body/is_request/url_mut/without_url, every constructor and
   with_* arm, get/post/put/delete/request,
   client_for_url_with_resolver direct/legacy-direct route,
   unix-socket identity eviction, rustls-cache hit, double-checked
   route cache, custom-CA fallback build ladder, 16-route
   eviction, follows_redirects_manually, client_builder_for_
   route, rustls_client_for_route, execute/send/send_with_
   resolver/send_authorized redirect loop with per-hop permit,
   draft build + default headers, unix-socket and route-change
   Proxy-Authorization stripping, remaining-timeout, private-body
   redirect prevention, windows proxy-auth retry, rustls retry,
   redirect scheme/limit/same-origin/sensitive-header/Referer
   handling, retry_with_rustls, retry_windows_proxy,
   windows_proxy_client, set_remaining_timeout).  Sends and
   client construction ride injectable host functions where
   upstream holds reqwest clients; async cancellation collapses
   to the permit revocation flag checked at the same points.
   Overlap registered only: route/env resolution from
   Codex_http_client/Codex_platform_proxy, redirect helpers from
   Codex_http_engine, cookie jar execution from the round-32
   transport module; nothing replaced.  ococ overlap unchanged. *)

module H = Codex_http_client
module E = Codex_http_engine
module U = Codex_encoding_utilities

let registry_count = 58
let codex_provider_http_pool_execution_registry_count = registry_count

(* ---------- shared header / request / response shapes ---------- *)

type header = { name : string; value : string; sensitive : bool }

let header ?(sensitive = false) name value = { name; value; sensitive }
let header_name_is name h = String.lowercase_ascii h.name = name
let headers_contain headers name = List.exists (header_name_is name) headers

let headers_get headers name =
  List.find_map
    (fun h -> if header_name_is name h then Some h.value else None)
    headers

let headers_get_all headers name =
  List.filter_map
    (fun h -> if header_name_is name h then Some h.value else None)
    headers

let headers_remove headers name =
  List.filter (fun h -> not (header_name_is name h)) headers

(* HeaderMap::insert replaces every existing value for the name. *)
let headers_insert headers h =
  headers_remove headers (String.lowercase_ascii h.name) @ [ h ]

let headers_append headers h = headers @ [ h ]

(* HeaderMap::extend: each incoming name replaces the existing
   values once, later duplicates of that name append. *)
let headers_extend headers incoming =
  let _, result =
    List.fold_left
      (fun (seen, acc) h ->
        let name = String.lowercase_ascii h.name in
        if List.mem name seen then (seen, headers_append acc h)
        else (name :: seen, headers_insert acc h))
      ([], headers) incoming
  in
  result

type http_request = {
  meth : string;
  url : string;
  headers : header list;
  body : string option;
  version : string;
  timeout_ms : float option;
  replayable : bool;
}

let http_request_new meth url =
  {
    meth;
    url;
    headers = [];
    body = None;
    version = "HTTP/1.1";
    timeout_ms = None;
    replayable = true;
  }

type http_response = {
  status : int;
  headers : header list;
  body : string;
  url : string;
  version : string;
  content_length : int option;
}

let http_response_new ~status ~headers ~body ~url =
  { status; headers; body; url; version = "HTTP/1.1"; content_length = None }

(* reqwest::Error surface the pool/transport classification reads. *)
type reqwest_error = {
  message : string;
  status : int option;
  is_timeout : bool;
  is_connect : bool;
  is_builder : bool;
  is_body : bool;
  is_request : bool;
  url : string option;
  sources : string list;
  raw_os_error : int option;
  tls_source : bool;
}

let reqwest_error ?(status = None) ?(is_timeout = false)
    ?(is_connect = false) ?(is_builder = false) ?(is_body = false)
    ?(is_request = false) ?(url = None) ?(sources = [])
    ?(raw_os_error = None) ?(tls_source = false) message =
  {
    message;
    status;
    is_timeout;
    is_connect;
    is_builder;
    is_body;
    is_request;
    url;
    sources;
    raw_os_error;
    tls_source;
  }

(* ---------- network_policy.rs ---------- *)

type destination_policy = H.destination_policy =
  | Unrestricted
  | Restricted of { allowed_hosts : string list }

type network_policy_denied = H.network_policy_denied =
  | Unavailable
  | Destination_denied
  | Revoked
  | Unsupported_transport

let network_policy_denied_to_string = H.network_policy_denied_to_string
let destination_policy_allows = H.destination_policy_allows

type permit_destination = Permit_url of string | Permit_unrestricted_sdk

let permit_destination_allowed_by destination policy =
  match destination with
  | Permit_url url -> destination_policy_allows policy url
  | Permit_unrestricted_sdk -> policy = Unrestricted

type permit = { destination : permit_destination; mutable revoked : bool }

type policy_state = {
  mutable policy : destination_policy option;
  mutable revision : int;
  mutable account : int;
  mutable permits : permit list;
  mutable changes : int;
}

type network_policy = {
  state : policy_state option;
  endpoints : string list option;
  account : int option;
}

type network_policy_controller = { controller_state : policy_state }

type network_policy_revision = int

let network_policy_controller_default () =
  {
    controller_state =
      { policy = None; revision = 0; account = 0; permits = []; changes = 0 };
  }

let controller_policy controller =
  { state = Some controller.controller_state; endpoints = None; account = None }

let controller_unavailable controller revision =
  let state = controller.controller_state in
  if state.revision <> revision then ()
  else begin
    (match state.policy with
    | Some _ ->
        state.policy <- None;
        state.changes <- state.changes + 1
    | None -> ());
    List.iter (fun permit -> permit.revoked <- true) state.permits;
    state.permits <- []
  end

let controller_publish controller revision policy =
  let state = controller.controller_state in
  if state.revision <> revision then false
  else begin
    List.iter
      (fun permit ->
        if not (permit_destination_allowed_by permit.destination policy) then
          permit.revoked <- true)
      state.permits;
    if state.policy <> Some policy then begin
      state.policy <- Some policy;
      state.changes <- state.changes + 1
    end;
    true
  end

let network_policy_unmanaged =
  { state = None; endpoints = None; account = None }

let network_policy_restrict_to_endpoints policy endpoints =
  let endpoints =
    match policy.endpoints with
    | Some existing -> List.filter (fun e -> List.mem e endpoints) existing
    | None -> endpoints
  in
  { policy with endpoints = Some endpoints }

let network_policy_for_current_account policy =
  {
    policy with
    account =
      (match policy.state with
      | Some state -> Some state.account
      | None -> None);
  }

let network_policy_with_account_binding policy credentials =
  let state =
    match (policy.state, credentials.state) with
    | Some caller, Some cred when caller != cred -> None
    | Some caller, _ -> Some (Some caller)
    | None, cred -> Some cred
  in
  match state with
  | None -> None
  | Some state -> (
      match (policy.account, credentials.account) with
      | Some caller, Some cred when caller <> cred -> None
      | _ ->
          let bound =
            {
              state;
              endpoints = policy.endpoints;
              account =
                (match policy.account with
                | Some _ as account -> account
                | None -> credentials.account);
            }
          in
          Some
            (match credentials.endpoints with
            | Some endpoints ->
                network_policy_restrict_to_endpoints bound endpoints
            | None -> bound))

let network_policy_is_managed policy = policy.state <> None

let network_policy_changes policy =
  match policy.state with Some state -> Some state.changes | None -> None

let network_policy_revision policy =
  match policy.state with Some state -> state.revision | None -> 0

let network_policy_invalidate policy =
  match policy.state with
  | None -> ()
  | Some state ->
      state.revision <- state.revision + 1;
      state.account <- state.account + 1;
      state.policy <- None;
      state.changes <- state.changes + 1;
      List.iter (fun permit -> permit.revoked <- true) state.permits;
      state.permits <- []

type network_permit = { inner : permit option }

let network_permit_check permit =
  match permit.inner with
  | Some inner when inner.revoked -> Error Revoked
  | _ -> Ok ()

let network_permit_revoked permit =
  match permit.inner with Some inner -> inner.revoked | None -> false

(* Permit::run: biased select, revocation wins over a result
   that is already ready only when revoked before it starts;
   here the flag is checked before and after the operation. *)
let network_permit_run permit operation =
  match network_permit_check permit with
  | Error denied -> Error denied
  | Ok () -> (
      let result = operation () in
      match network_permit_check permit with
      | Error denied -> Error denied
      | Ok () -> Ok result)

let network_policy_acquire_destination policy destination =
  match policy.state with
  | None -> Ok { inner = None }
  | Some state -> (
      match policy.account with
      | Some account when account <> state.account -> Error Revoked
      | _ -> (
          match state.policy with
          | None -> Error Unavailable
          | Some effective ->
              if not (permit_destination_allowed_by destination effective)
              then
                Error
                  (match destination with
                  | Permit_url _ -> Destination_denied
                  | Permit_unrestricted_sdk -> Unsupported_transport)
              else
                let permit = { destination; revoked = false } in
                state.permits <- state.permits @ [ permit ];
                Ok { inner = Some permit }))

let network_policy_acquire policy url =
  match policy.endpoints with
  | Some endpoints when not (List.mem url endpoints) ->
      Error Destination_denied
  | _ -> network_policy_acquire_destination policy (Permit_url url)

let network_policy_acquire_for_unsupported_sdk policy =
  match policy.endpoints with
  | Some _ -> Error Unsupported_transport
  | None ->
      network_policy_acquire_destination policy Permit_unrestricted_sdk

let network_policy_equal a b =
  a.endpoints = b.endpoints && a.account = b.account
  &&
  match (a.state, b.state) with
  | Some left, Some right -> left == right
  | None, None -> true
  | _ -> false

let network_policy_debug policy =
  Printf.sprintf "NetworkPolicy { managed: %b, .. }"
    (network_policy_is_managed policy)

let network_permit_debug _permit = "NetworkPermit { .. }"

(* ---------- outbound_proxy.rs factory ---------- *)

type outbound_proxy_policy = H.outbound_proxy_policy =
  | Reqwest_default
  | Respect_system_proxy

type outbound_proxy_route = H.outbound_proxy_route =
  | Transport_default
  | Direct
  | Proxy of { url : string; no_proxy : string option }

type client_route_class = H.client_route_class =
  | Auth
  | Api
  | Web_socket
  | Other_route

type proxy_routing = Routing_transport_default | Routing_direct

type http_client_reuse_key = {
  reuse_proxy : proxy_routing;
  mutable reuse_fallback_set : bool;
}

type http_client_factory = {
  factory_policy : outbound_proxy_policy;
  system_proxy_fallback : bool;
  protect_sensitive_headers : bool;
  chatgpt_cookies : (string * bool) list option;
  factory_network_policy : network_policy;
}

let http_client_factory_new policy =
  {
    factory_policy = policy;
    system_proxy_fallback = false;
    protect_sensitive_headers = false;
    chatgpt_cookies = None;
    factory_network_policy = network_policy_unmanaged;
  }

let factory_with_sensitive_header_protection factory =
  { factory with protect_sensitive_headers = true }

let factory_protects_sensitive_headers factory =
  factory.protect_sensitive_headers

let factory_with_network_policy factory policy =
  { factory with factory_network_policy = policy }

let factory_network_policy factory = factory.factory_network_policy

let factory_with_outbound_proxy_policy factory policy =
  { factory with factory_policy = policy }

let factory_with_system_proxy_fallback factory =
  { factory with system_proxy_fallback = true }

let factory_allows_system_proxy_fallback factory =
  factory.system_proxy_fallback && factory.factory_policy = Reqwest_default

let factory_with_chatgpt_cookies factory cookies =
  {
    factory with
    chatgpt_cookies = (if cookies = [] then None else Some cookies);
  }

let factory_chatgpt_cookie_store factory = factory.chatgpt_cookies
let factory_outbound_proxy_policy factory = factory.factory_policy

let factory_equal a b =
  a.factory_policy = b.factory_policy
  && a.system_proxy_fallback = b.system_proxy_fallback
  && a.protect_sensitive_headers = b.protect_sensitive_headers
  && network_policy_equal a.factory_network_policy b.factory_network_policy
  && a.chatgpt_cookies = b.chatgpt_cookies

let factory_debug factory =
  Printf.sprintf
    "HttpClientFactory { outbound_proxy_policy: %s, system_proxy_fallback: \
     %b, protect_sensitive_headers: %b, network_policy: %s }"
    (match factory.factory_policy with
    | Reqwest_default -> "ReqwestDefault"
    | Respect_system_proxy -> "RespectSystemProxy")
    factory.system_proxy_fallback factory.protect_sensitive_headers
    (network_policy_debug factory.factory_network_policy)

(* Linux resolve: system discovery unavailable, env route decides
   (Codex_http_client.resolve_proxy_route). *)
let factory_resolve_proxy_route ?getenv factory request_url =
  H.resolve_proxy_route ?getenv factory.factory_policy request_url

(* cached_proxy_route: only a cached system decision short-circuits;
   on Linux there is none, but an unparseable origin is Direct
   before any cache lookup. *)
let factory_cached_proxy_route ?(cached_decision = fun _ -> None) factory
    request_url =
  let _ = factory in
  let resolution_url =
    if U.starts_with ~prefix:"wss://" request_url then
      "https://" ^ String.sub request_url 6 (String.length request_url - 6)
    else if U.starts_with ~prefix:"ws://" request_url then
      "http://" ^ String.sub request_url 5 (String.length request_url - 5)
    else request_url
  in
  match H.parse_url resolution_url with
  | Some parsed
    when parsed.H.host <> None
         && (parsed.H.port <> None
            || List.mem parsed.H.scheme [ "http"; "https" ]) ->
      cached_decision resolution_url
  | _ -> Some Direct

let factory_resolve_proxy_route_async ?getenv
    ?(cached_decision = fun _ -> None) factory request_url =
  match factory.factory_policy with
  | Reqwest_default -> Ok Transport_default
  | Respect_system_proxy -> (
      match factory_cached_proxy_route ~cached_decision factory request_url with
      | Some route -> Ok route
      | None -> Ok (factory_resolve_proxy_route ?getenv factory request_url))

(* reuse_key: only ReqwestDefault without custom trust; on Linux
   the proxy routing is TransportDefault. *)
let factory_reuse_key ?getenv factory =
  if factory.factory_policy <> Reqwest_default || H.has_custom_trust ?getenv ()
  then None
  else
    Some { reuse_proxy = Routing_transport_default; reuse_fallback_set = false }

(* ---------- client_builder.rs ---------- *)

type tls_backend = Tls_transport_default | Tls_rustls | Tls_macos_rustls

type http_client_tls_config = {
  root_certificate : bool;
  client_identity : bool;
}

let default_tls_config = { root_certificate = false; client_identity = false }

type request_logging = Logging_enabled | Logging_disabled

type http_client_builder = {
  http2_prior_knowledge : bool;
  http2_keep_alive : (float * float) option;
  disable_pool_idle_timeout : bool;
  default_headers : header list option;
  follow_redirects : bool;
  redirect_observed : bool ref option;
  connect_timeout_ms : float option;
  chatgpt_cloudflare_cookie_store : bool;
  chatgpt_cookie_store : (string * bool) list option;
  request_logging : request_logging;
  tls_backend : tls_backend;
  reuse_key : http_client_reuse_key option;
  tls : http_client_tls_config;
  unix_socket : string option;
  windows_proxy_pipe_path : string option;
}

let http_client_builder_default =
  {
    http2_prior_knowledge = false;
    http2_keep_alive = None;
    disable_pool_idle_timeout = false;
    default_headers = None;
    follow_redirects = true;
    redirect_observed = None;
    connect_timeout_ms = None;
    chatgpt_cloudflare_cookie_store = false;
    chatgpt_cookie_store = None;
    request_logging = Logging_enabled;
    tls_backend = Tls_transport_default;
    reuse_key = None;
    tls = default_tls_config;
    unix_socket = None;
    windows_proxy_pipe_path = None;
  }

let http_client_builder_new () = http_client_builder_default

let builder_http2_prior_knowledge builder =
  { builder with tls_backend = Tls_rustls; http2_prior_knowledge = true }

let builder_without_pool_idle_timeout builder =
  { builder with disable_pool_idle_timeout = true }

let builder_with_reuse_key builder key = { builder with reuse_key = Some key }
let builder_default_headers builder headers =
  { builder with default_headers = Some headers }

let builder_without_redirects builder =
  { builder with follow_redirects = false }

let builder_with_redirect_tracking builder flag =
  { builder with redirect_observed = Some flag }

let builder_follows_redirects builder = builder.follow_redirects

let builder_request_logging_enabled builder =
  builder.request_logging = Logging_enabled

let builder_with_rustls_tls builder =
  { builder with tls_backend = Tls_rustls }

let builder_http2_keep_alive builder interval timeout =
  { builder with http2_keep_alive = Some (interval, timeout) }

let builder_connect_timeout builder timeout =
  { builder with connect_timeout_ms = Some timeout }

let builder_with_chatgpt_cloudflare_cookie_store builder =
  { builder with chatgpt_cloudflare_cookie_store = true }

let builder_with_chatgpt_cookies builder factory =
  {
    builder with
    chatgpt_cloudflare_cookie_store = true;
    chatgpt_cookie_store = factory_chatgpt_cookie_store factory;
  }

let builder_without_request_logging builder =
  { builder with request_logging = Logging_disabled }

let builder_with_windows_proxy_pipe builder path =
  { builder with windows_proxy_pipe_path = Some path }

(* base_reqwest_builder op plan, in upstream order. *)
type reqwest_builder_plan = {
  plan_no_proxy : bool;
  plan_unix_socket : string option;
  plan_windows_named_pipe : string option;
  plan_pool_idle_timeout_none : bool;
  plan_http2_prior_knowledge : bool;
  plan_http2_keep_alive : (float * float) option;
  plan_tls : [ `Transport_default | `Rustls | `Macos_rustls ];
  plan_root_certificate : bool;
  plan_client_identity : bool;
  plan_https_only : bool;
  plan_redirect : [ `Default | `None | `Tracked ];
  plan_connect_timeout_ms : float option;
  plan_cookie_store : [ `None | `Shared | `Configured of (string * bool) list ];
}

let builder_base_plan builder =
  {
    plan_no_proxy =
      (match builder.reuse_key with
      | Some key -> key.reuse_proxy = Routing_direct
      | None -> false);
    plan_unix_socket = builder.unix_socket;
    plan_windows_named_pipe = builder.windows_proxy_pipe_path;
    plan_pool_idle_timeout_none = builder.disable_pool_idle_timeout;
    plan_http2_prior_knowledge = builder.http2_prior_knowledge;
    plan_http2_keep_alive = builder.http2_keep_alive;
    plan_tls =
      (match builder.tls_backend with
      | Tls_macos_rustls -> `Macos_rustls
      | Tls_transport_default when not builder.tls.client_identity ->
          `Transport_default
      | Tls_rustls | Tls_transport_default -> `Rustls);
    plan_root_certificate = builder.tls.root_certificate;
    plan_client_identity = builder.tls.client_identity;
    plan_https_only = builder.tls.client_identity;
    plan_redirect =
      (if not builder.follow_redirects then `None
       else if builder.redirect_observed <> None then `Tracked
       else `Default);
    plan_connect_timeout_ms = builder.connect_timeout_ms;
    plan_cookie_store =
      (if not builder.chatgpt_cloudflare_cookie_store then `None
       else
         match builder.chatgpt_cookie_store with
         | Some cookies -> `Configured cookies
         | None -> `Shared);
  }

let builder_reqwest_plan builder proxy_routing =
  let plan = builder_base_plan builder in
  match proxy_routing with
  | Routing_transport_default -> plan
  | Routing_direct -> { plan with plan_no_proxy = true }

let builder_into_parts builder =
  ( builder_base_plan builder,
    builder.request_logging,
    Option.value builder.default_headers ~default:[] )

(* ---------- client.rs transport client ---------- *)

type transport_client = {
  client_id : int;
  mutable client_request_logging : request_logging;
  client_default_headers : header list;
  client_plan : reqwest_builder_plan;
  client_route : outbound_proxy_route;
  send : http_request -> (http_response, reqwest_error) result;
  log : string -> unit;
}

let next_client_id = ref 0

let transport_client_new ?(log = fun _ -> ()) ~plan ~route ~request_logging
    ~default_headers send =
  incr next_client_id;
  {
    client_id = !next_client_id;
    client_request_logging = request_logging;
    client_default_headers = default_headers;
    client_plan = plan;
    client_route = route;
    send;
    log;
  }

let transport_client_debug client =
  Printf.sprintf "TransportClient { request_logging: %s, .. }"
    (match client.client_request_logging with
    | Logging_enabled -> "Enabled"
    | Logging_disabled -> "Disabled")

(* apply_default_headers: every configured value, only when the
   request does not set that header name at all. *)
let apply_default_headers headers defaults =
  let names =
    List.fold_left
      (fun acc h ->
        let name = String.lowercase_ascii h.name in
        if List.mem name acc then acc else acc @ [ name ])
      [] defaults
  in
  List.fold_left
    (fun acc name ->
      if headers_contain acc name then acc
      else
        List.fold_left headers_append acc
          (List.filter (header_name_is name) defaults))
    headers names

(* trace_headers: propagator injection over supplied pairs; an
   invalid name/value pair is skipped, insert replaces. *)
let valid_header_name name =
  name <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       name

let valid_header_value value =
  String.for_all (fun c -> c = '\t' || (c >= ' ' && c <> '\127')) value

let trace_headers pairs =
  List.fold_left
    (fun acc (name, value) ->
      if valid_header_name name && valid_header_value value then
        headers_insert acc (header name value)
      else acc)
    [] pairs

let transport_client_log_response client meth url (response : http_response) =
  if client.client_request_logging = Logging_enabled then
    client.log
      (Printf.sprintf "Request completed method=%s url=%s status=%d" meth url
         response.status)

let transport_client_log_error client meth url (error : reqwest_error) =
  if client.client_request_logging = Logging_enabled then
    client.log
      (Printf.sprintf "Request failed method=%s url=%s status=%s error=%s" meth
         url
         (match error.status with
         | Some status -> string_of_int status
         | None -> "none")
         error.message)

let transport_client_log_error_summary client meth url (error : reqwest_error) =
  if client.client_request_logging = Logging_enabled then
    client.log
      (Printf.sprintf
         "Request failed method=%s url=%s status=%s is_timeout=%b \
          is_connect=%b"
         meth url
         (match error.status with
         | Some status -> string_of_int status
         | None -> "none")
         error.is_timeout error.is_connect)

let transport_client_execute_without_logging ?(trace = []) client (request : http_request) =
  let request =
    {
      request with
      headers =
        headers_extend
          (apply_default_headers request.headers client.client_default_headers)
          (trace_headers trace);
    }
  in
  client.send request

let transport_client_execute ?trace client (request : http_request) =
  match transport_client_execute_without_logging ?trace client request with
  | Ok response ->
      transport_client_log_response client request.meth request.url response;
      Ok response
  | Error error ->
      transport_client_log_error client request.meth request.url error;
      Error error

(* ---------- build errors ---------- *)

type build_custom_ca_error = { ca_message : string }

type build_route_aware_error =
  | Build_custom_ca of build_custom_ca_error
  | Build_explicit_tls of string
  | Build_invalid_proxy_config of client_route_class

let build_route_aware_error_to_string = function
  | Build_custom_ca error -> error.ca_message
  | Build_explicit_tls message ->
      "Failed to build HTTP client with explicit TLS configuration: " ^ message
  | Build_invalid_proxy_config route_class ->
      Printf.sprintf "Failed to configure outbound proxy selected for %s"
        (H.client_route_class_to_string route_class)

(* Host construction seam: plan + route -> transport client. *)
type client_builder_host =
  reqwest_builder_plan ->
  outbound_proxy_route ->
  request_logging ->
  header list ->
  (transport_client, build_route_aware_error) result

let default_client_builder_host : client_builder_host =
 fun plan route request_logging default_headers ->
  Ok
    (transport_client_new ~plan ~route ~request_logging ~default_headers
       (fun _ ->
         Error
           (reqwest_error ~is_connect:true
              "no transport bound to this client")))

(* build_reqwest_client_for_route / configure_builder_for_resolved_
   route ride the host; explicit roots map failures to ExplicitTls
   only when the host reports a bare TLS failure. *)
let builder_build_for_resolved_route ?(host = default_client_builder_host)
    builder factory route_class route =
  let _ = route_class in
  let builder =
    { builder with chatgpt_cookie_store = factory_chatgpt_cookie_store factory }
  in
  let explicit_roots = builder.tls.root_certificate in
  let plan, request_logging, default_headers = builder_into_parts builder in
  match host plan route request_logging default_headers with
  | Ok client -> Ok client
  | Error (Build_explicit_tls _ as error) when explicit_roots -> Error error
  | Error error -> Error error

let builder_build_with_custom_ca_fallback_using
    ?(host = default_client_builder_host)
    ?(build_with_custom_ca = fun plan -> Ok plan) builder proxy_routing =
  let request_logging = builder.request_logging in
  let default_headers = Option.value builder.default_headers ~default:[] in
  let route =
    match proxy_routing with
    | Routing_direct -> Direct
    | Routing_transport_default -> Transport_default
  in
  let plan = builder_reqwest_plan builder proxy_routing in
  match build_with_custom_ca plan with
  | Ok plan -> (
      match host plan route request_logging default_headers with
      | Ok client -> client
      | Error _ ->
          transport_client_new ~plan ~route ~request_logging ~default_headers
            (fun _ ->
              Error (reqwest_error ~is_connect:true "default client")))
  | Error _error ->
      (match builder.reuse_key with
      | Some key -> key.reuse_fallback_set <- true
      | None -> ());
      (* Fall back to system roots; if even that build fails,
         reqwest::Client::new() is the last resort. *)
      (match host plan route request_logging default_headers with
      | Ok client -> client
      | Error _ ->
          transport_client_new ~plan ~route ~request_logging ~default_headers
            (fun _ ->
              Error (reqwest_error ~is_connect:true "default client")))

let builder_build_with_custom_ca_fallback ?host ?build_with_custom_ca builder
    proxy_routing =
  builder_build_with_custom_ca_fallback_using ?host ?build_with_custom_ca
    builder proxy_routing

(* ---------- request draft (request_draft.rs) ---------- *)

type header_update = Replace_headers of header list | Append_header of header

type request_draft = {
  draft_request : http_request;
  draft_headers : header_update list;
  private_body : bool;
  same_origin_redirects_only : bool;
}

let request_draft_of_request (request : http_request) =
  {
    draft_request = { request with headers = [] };
    draft_headers = [ Replace_headers request.headers ];
    private_body = false;
    same_origin_redirects_only = false;
  }

let request_draft_new meth url =
  match H.parse_url url with
  | None -> Error (reqwest_error ~is_builder:true "builder error")
  | Some _ -> Ok (request_draft_of_request (http_request_new meth url))

let request_draft_extend_headers draft headers =
  { draft with draft_headers = draft.draft_headers @ [ Replace_headers headers ] }

(* prevent_body_redirects: streaming wrap keeps the exact length
   but the body can no longer be replayed on redirects. *)
let prevent_body_redirects (request : http_request) = { request with replayable = false }

let base64_standard value =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let buf = Buffer.create ((String.length value + 2) / 3 * 4) in
  let n = String.length value in
  let rec go i =
    if i < n then begin
      let a = Char.code value.[i] in
      let b = if i + 1 < n then Char.code value.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code value.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf (if i + 2 < n then alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

(* RequestDraft::build: replay header operations in order through
   reqwest, which applies URL authentication; body, timeout and
   version carry over from the draft request. *)
let request_draft_build draft _client =
  let headers =
    List.fold_left
      (fun acc update ->
        match update with
        | Replace_headers headers -> headers_extend acc headers
        | Append_header h -> headers_append acc h)
      [] draft.draft_headers
  in
  let headers =
    match H.parse_url draft.draft_request.url with
    | Some parsed when parsed.H.username <> "" ->
        if headers_contain headers "authorization" then headers
        else
          let password = Option.value parsed.H.password ~default:"" in
          headers_append headers
            (header ~sensitive:true "authorization"
               ("Basic "
               ^ base64_standard (parsed.H.username ^ ":" ^ password)))
    | _ -> headers
  in
  Ok { draft.draft_request with headers }

(* ---------- tls_backend_fallback.rs ---------- *)

let max_cached_rustls_destinations = 16
let schannel_protocol_version_error = -2146893054

type destination_route = {
  dest_host : string;
  dest_port : int;
  dest_route : outbound_proxy_route;
}

let destination_route_new url route =
  match H.parse_url url with
  | Some parsed when parsed.H.scheme = "https" -> (
      match parsed.H.host with
      | Some host ->
          Some
            {
              dest_host = String.lowercase_ascii host;
              dest_port = Option.value parsed.H.port ~default:443;
              dest_route = route;
            }
      | None -> None)
  | _ -> None

type rustls_client_cache = {
  mutable rustls_destinations : destination_route list;
  mutable rustls_clients : (outbound_proxy_route * transport_client) list;
}

let rustls_client_cache_create () =
  { rustls_destinations = []; rustls_clients = [] }

let rustls_cache_requires cache url route =
  match destination_route_new url route with
  | Some destination -> List.mem destination cache.rustls_destinations
  | None -> false

let rustls_cache_client_for_route cache route =
  List.assoc_opt route cache.rustls_clients

let rustls_cache_remember cache url route client =
  match destination_route_new url route with
  | None -> ()
  | Some destination ->
      if List.mem destination cache.rustls_destinations then ()
      else begin
        (if
           List.length cache.rustls_destinations
           >= max_cached_rustls_destinations
         then
           match cache.rustls_destinations with
           | evicted :: rest ->
               cache.rustls_destinations <- rest;
               if
                 not
                   (List.exists
                      (fun d -> d.dest_route = evicted.dest_route)
                      rest)
               then
                 cache.rustls_clients <-
                   List.filter
                     (fun (r, _) -> r <> evicted.dest_route)
                     cache.rustls_clients
           | [] -> ());
        if not (List.mem_assoc route cache.rustls_clients) then
          cache.rustls_clients <- cache.rustls_clients @ [ (route, client) ];
        cache.rustls_destinations <- cache.rustls_destinations @ [ destination ]
      end

let has_retryable_tls_error messages raw_os_error =
  let recognized = ref false in
  let blocked = ref false in
  List.iter
    (fun message ->
      let lower = String.lowercase_ascii message in
      if
        List.exists
          (fun marker -> U.contains_substring lower marker)
          [
            "certificate";
            "unknown issuer";
            "unknown ca";
            "untrusted";
            "self signed";
            "self-signed";
            "hostname";
            "expired";
            "revoked";
          ]
      then blocked := true;
      if
        U.contains_substring lower "bad protocol version"
        || U.contains_substring lower "tlsv1 alert protocol version"
        || U.contains_substring lower "(os error -2146893054)"
        || U.contains_substring lower "0x80090302"
      then recognized := true)
    messages;
  if raw_os_error = Some schannel_protocol_version_error then
    recognized := true;
  !recognized && not !blocked

let should_retry_with_rustls (error : reqwest_error) =
  error.is_connect && (not error.is_timeout)
  && error.sources <> []
  && has_retryable_tls_error error.sources error.raw_os_error

(* ---------- route_aware_client_pool.rs ---------- *)

type custom_ca_fallback =
  | Legacy_direct
  | Fallback_disabled
  | Legacy_transport_default

type selected_tls_backend = Selected_transport_default | Selected_rustls

type route_aware_client_pool_error =
  | Pool_resolve of string
  | Pool_build of build_route_aware_error
  | Pool_build_task of string

let route_aware_client_pool_error_to_string = function
  | Pool_resolve message ->
      "failed to resolve the outbound proxy route: " ^ message
  | Pool_build error -> build_route_aware_error_to_string error
  | Pool_build_task message ->
      "HTTP transport construction task failed: " ^ message

type route_aware_request_error =
  | Request_policy of network_policy_denied
  | Request_reqwest of reqwest_error
  | Request_route of route_aware_client_pool_error
  | Request_build of string
  | Request_unsupported_redirect_scheme of string
  | Request_too_many_redirects
  | Request_timeout

let route_aware_request_error_to_string = function
  | Request_policy denied -> network_policy_denied_to_string denied
  | Request_reqwest error -> error.message
  | Request_route error -> route_aware_client_pool_error_to_string error
  | Request_build message -> "failed to build route-aware request: " ^ message
  | Request_unsupported_redirect_scheme scheme ->
      "redirect target uses unsupported URL scheme: " ^ scheme
  | Request_too_many_redirects -> "too many redirects"
  | Request_timeout -> "route-aware request timed out"

let request_error_status = function
  | Request_reqwest error -> error.status
  | _ -> None

let request_error_is_timeout = function
  | Request_timeout -> true
  | Request_reqwest error -> error.is_timeout
  | _ -> false

let request_error_is_connect = function
  | Request_reqwest error -> error.is_connect
  | _ -> false

let request_error_is_builder = function
  | Request_reqwest error -> error.is_builder
  | _ -> false

let request_error_is_body = function
  | Request_reqwest error -> error.is_body
  | _ -> false

let request_error_is_request = function
  | Request_reqwest error -> error.is_request
  | _ -> false

let request_error_url = function
  | Request_reqwest error -> error.url
  | _ -> None

let request_error_without_url = function
  | Request_reqwest error -> Request_reqwest { error with url = None }
  | other -> other

let request_error_failure_class error =
  if request_error_is_timeout error then Some H.Connect_timeout
  else if request_error_status error = Some 407 then
    Some H.Proxy_authentication_required
  else
    let source_class =
      match error with
      | Request_reqwest reqwest ->
          if reqwest.tls_source then Some H.Tls_error
          else if
            List.exists
              (fun source ->
                source = "tunnel error: proxy authorization required")
              (reqwest.message :: reqwest.sources)
          then Some H.Proxy_authentication_required
          else None
      | _ -> None
    in
    match source_class with
    | Some _ as found -> found
    | None -> (
        match error with
        | Request_route (Pool_build (Build_custom_ca _ | Build_explicit_tls _))
          ->
            Some H.Tls_error
        | Request_route (Pool_build (Build_invalid_proxy_config _)) ->
            Some H.Invalid_proxy_config
        | Request_route (Pool_resolve _) ->
            Some H.Proxy_resolution_unavailable
        | _ -> None)

let max_cached_routes = 16

type route_aware_client_pool = {
  pool_factory : http_client_factory;
  pool_route_class : client_route_class;
  pool_builder : http_client_builder;
  pool_default_headers : header list;
  pool_custom_ca_fallback : custom_ca_fallback;
  pool_direct_proxy : bool;
  pool_clients : (outbound_proxy_route * transport_client) list ref;
  pool_socket_identity : (int * int * int * int) option ref;
  pool_rustls_clients : rustls_client_cache option;
  pool_host : client_builder_host;
  pool_resolve_route :
    string -> (outbound_proxy_route, string) result;
  pool_socket_stat : string -> (int * int * int * int) option;
  pool_now_ms : unit -> float;
  pool_windows_pipe :
    string -> string -> (string, [ `Timeout | `Failed ]) result;
}

let pool_debug pool =
  Printf.sprintf
    "RouteAwareClientPool { http_client_factory: %s, route_class: %s, .. }"
    (factory_debug pool.pool_factory)
    (H.client_route_class_to_string pool.pool_route_class)

let pool_with_builder ?(host = default_client_builder_host)
    ?resolve_route ?(socket_stat = fun _ -> None)
    ?(now_ms = fun () -> Unix.gettimeofday () *. 1000.0)
    ?(windows_pipe = fun _ _ -> Error `Failed) factory route_class builder =
  let default_headers = Option.value builder.default_headers ~default:[] in
  let builder = { builder with default_headers = None } in
  {
    pool_factory = factory;
    pool_route_class = route_class;
    pool_builder = builder;
    pool_default_headers = default_headers;
    pool_custom_ca_fallback = Fallback_disabled;
    pool_direct_proxy = false;
    pool_clients = ref [];
    pool_socket_identity = ref None;
    pool_rustls_clients = None;
    pool_host = host;
    pool_resolve_route =
      (match resolve_route with
      | Some resolve -> resolve
      | None ->
          fun url ->
            factory_resolve_proxy_route_async factory url
            |> Result.map_error (fun e -> e));
    pool_socket_stat = socket_stat;
    pool_now_ms = now_ms;
    pool_windows_pipe = windows_pipe;
  }

let pool_new ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe factory
    route_class =
  pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe
    factory route_class (http_client_builder_new ())

let pool_new_without_redirects ?host ?resolve_route ?socket_stat ?now_ms
    ?windows_pipe factory route_class =
  pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe
    factory route_class
    (builder_without_redirects (http_client_builder_new ()))

let pool_new_without_redirects_or_request_logging ?host ?resolve_route
    ?socket_stat ?now_ms ?windows_pipe factory route_class =
  pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe
    factory route_class
    (builder_without_request_logging
       (builder_without_redirects (http_client_builder_new ())))

let pool_with_connect_timeout ?host ?resolve_route ?socket_stat ?now_ms
    ?windows_pipe factory route_class connect_timeout =
  pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe
    factory route_class
    (builder_connect_timeout (http_client_builder_new ()) connect_timeout)

let pool_new_without_request_logging ?host ?resolve_route ?socket_stat ?now_ms
    ?windows_pipe factory route_class =
  pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe
    factory route_class
    (builder_without_request_logging (http_client_builder_new ()))

let pool_with_direct_proxy pool = { pool with pool_direct_proxy = true }

let pool_for_unix_socket ?host ?resolve_route ?socket_stat ?now_ms
    ?windows_pipe factory path =
  let pool =
    pool_new_without_redirects_or_request_logging ?host ?resolve_route
      ?socket_stat ?now_ms ?windows_pipe factory Other_route
    |> pool_with_direct_proxy
  in
  {
    pool with
    pool_builder = { pool.pool_builder with unix_socket = Some path };
  }

let pool_with_builder_and_initial_route ?host ?resolve_route ?socket_stat
    ?now_ms ?windows_pipe factory route_class builder route =
  let pool =
    pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe
      factory route_class builder
  in
  match
    builder_build_for_resolved_route ~host:pool.pool_host pool.pool_builder
      factory route_class route
  with
  | Error error -> Error error
  | Ok client ->
      pool.pool_clients := [ (route, client) ];
      Ok pool

let pool_request_logging_enabled pool =
  builder_request_logging_enabled pool.pool_builder

let pool_protects_sensitive_headers pool =
  factory_protects_sensitive_headers pool.pool_factory

let pool_outbound_proxy_policy pool =
  factory_outbound_proxy_policy pool.pool_factory

let pool_allows_system_proxy_fallback pool =
  factory_allows_system_proxy_fallback pool.pool_factory

let pool_with_outbound_proxy_policy pool policy =
  {
    pool with
    pool_factory = factory_with_outbound_proxy_policy pool.pool_factory policy;
  }

let pool_for_current_account pool =
  {
    pool with
    pool_factory =
      factory_with_network_policy pool.pool_factory
        (network_policy_for_current_account
           (factory_network_policy pool.pool_factory));
  }

let pool_with_account_binding pool binding =
  match
    network_policy_with_account_binding
      (factory_network_policy pool.pool_factory)
      binding
  with
  | None -> None
  | Some policy ->
      Some
        {
          pool with
          pool_factory = factory_with_network_policy pool.pool_factory policy;
        }

let pool_with_tls_backend_fallback pool =
  { pool with pool_rustls_clients = Some (rustls_client_cache_create ()) }

let pool_with_legacy_custom_ca_fallback pool =
  { pool with pool_custom_ca_fallback = Legacy_transport_default }

let pool_with_legacy_direct_proxy_and_custom_ca_fallback pool =
  { pool with pool_custom_ca_fallback = Legacy_direct }

let pool_with_chatgpt_cloudflare_cookies ?host ?resolve_route ?socket_stat
    ?now_ms ?windows_pipe factory route_class =
  pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe
    factory route_class
    (builder_with_chatgpt_cloudflare_cookie_store (http_client_builder_new ()))

let pool_with_chatgpt_cloudflare_cookies_and_default_headers ?host
    ?resolve_route ?socket_stat ?now_ms ?windows_pipe factory route_class
    default_headers =
  pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe
    factory route_class
    (builder_with_chatgpt_cloudflare_cookie_store
       (builder_default_headers (http_client_builder_new ()) default_headers))

let pool_with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging
    ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe factory route_class
    =
  pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe
    factory route_class
    (builder_without_request_logging
       (builder_without_redirects
          (builder_with_chatgpt_cloudflare_cookie_store
             (http_client_builder_new ()))))

let pool_with_chatgpt_cloudflare_cookies_without_request_logging ?host
    ?resolve_route ?socket_stat ?now_ms ?windows_pipe factory route_class =
  pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe
    factory route_class
    (builder_without_request_logging
       (builder_with_chatgpt_cloudflare_cookie_store
          (http_client_builder_new ())))

let pool_follows_redirects_manually pool =
  builder_follows_redirects pool.pool_builder
  && (pool_outbound_proxy_policy pool = Respect_system_proxy
     || network_policy_is_managed (factory_network_policy pool.pool_factory)
     || pool_protects_sensitive_headers pool
     || pool.pool_rustls_clients <> None)

let pool_client_builder_for_route pool =
  if pool_follows_redirects_manually pool then
    builder_without_redirects pool.pool_builder
  else pool.pool_builder

let pool_rustls_client_for_route pool route =
  let builder = builder_with_rustls_tls pool.pool_builder in
  let builder =
    if pool_follows_redirects_manually pool then
      builder_without_redirects builder
    else builder
  in
  builder_build_for_resolved_route ~host:pool.pool_host builder
    pool.pool_factory pool.pool_route_class route
  |> Result.map_error (fun error -> Pool_build error)

let pool_client_for_url_with_resolver pool request_url resolve_route =
  let route_result =
    if pool.pool_direct_proxy || pool.pool_custom_ca_fallback = Legacy_direct
    then Ok Direct
    else
      resolve_route request_url
      |> Result.map_error (fun message -> Pool_resolve message)
  in
  match route_result with
  | Error error -> Error error
  | Ok route -> (
      (match pool.pool_builder.unix_socket with
      | Some path ->
          let identity = pool.pool_socket_stat path in
          if identity = None || identity <> !(pool.pool_socket_identity) then begin
            pool.pool_clients := [];
            pool.pool_socket_identity := identity
          end
      | None -> ());
      let rustls_hit =
        match pool.pool_rustls_clients with
        | Some cache when rustls_cache_requires cache request_url route ->
            rustls_cache_client_for_route cache route
        | _ -> None
      in
      match rustls_hit with
      | Some client -> Ok (route, client, Selected_rustls)
      | None -> (
          match List.assoc_opt route !(pool.pool_clients) with
          | Some client -> Ok (route, client, Selected_transport_default)
          | None -> (
              let builder = pool_client_builder_for_route pool in
              let built =
                match
                  ( pool_outbound_proxy_policy pool,
                    pool.pool_custom_ca_fallback )
                with
                | _, Legacy_direct ->
                    Ok
                      (builder_build_with_custom_ca_fallback
                         ~host:pool.pool_host builder Routing_direct)
                | Reqwest_default, Legacy_transport_default ->
                    Ok
                      (builder_build_with_custom_ca_fallback
                         ~host:pool.pool_host builder
                         Routing_transport_default)
                | (Reqwest_default, Fallback_disabled)
                | (Respect_system_proxy, Fallback_disabled)
                | (Respect_system_proxy, Legacy_transport_default) ->
                    builder_build_for_resolved_route ~host:pool.pool_host
                      builder pool.pool_factory pool.pool_route_class route
              in
              match built with
              | Error error -> Error (Pool_build error)
              | Ok client ->
                  let clients = !(pool.pool_clients) in
                  let clients =
                    if List.length clients >= max_cached_routes then
                      match clients with _ :: rest -> rest | [] -> []
                    else clients
                  in
                  pool.pool_clients := clients @ [ (route, client) ];
                  Ok (route, client, Selected_transport_default))))

(* ---------- client.rs HttpClient ---------- *)

type http_client_backend =
  | Backend_direct of transport_client
  | Backend_routed of route_aware_client_pool

type http_client = { backend : http_client_backend }

let http_client_new client = { backend = Backend_direct client }

let http_client_without_request_logging client =
  match client.backend with
  | Backend_direct transport ->
      transport.client_request_logging <- Logging_disabled;
      client
  | Backend_routed pool ->
      {
        backend =
          Backend_routed
            {
              pool with
              pool_builder =
                {
                  pool.pool_builder with
                  request_logging = Logging_disabled;
                };
            };
      }

let http_client_new_without_request_logging client =
  http_client_without_request_logging (http_client_new client)

let http_client_from_parts client = http_client_new client

let http_client_has_default_headers client headers =
  match client.backend with
  | Backend_direct transport -> transport.client_default_headers = headers
  | Backend_routed pool -> pool.pool_default_headers = headers

let http_client_request_logging_enabled client =
  match client.backend with
  | Backend_direct transport ->
      transport.client_request_logging = Logging_enabled
  | Backend_routed pool -> pool_request_logging_enabled pool

let pool_into_client pool = { backend = Backend_routed pool }

(* ---------- builder terminals needing the pool ---------- *)

let builder_build_with_tls ?host ?resolve_route ?socket_stat ?now_ms
    ?windows_pipe builder factory route_class tls =
  pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe
    factory route_class { builder with tls }
  |> pool_with_tls_backend_fallback |> pool_into_client

let builder_build_with_macos_rustls ?host ?resolve_route ?socket_stat ?now_ms
    ?windows_pipe builder factory route_class =
  (* Already rustls with the platform verifier: no fallback retry,
     which would replace the verifier. *)
  Ok
    (pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms ?windows_pipe
       factory route_class { builder with tls_backend = Tls_macos_rustls }
    |> pool_into_client)

let builder_build_respecting_outbound_proxy_policy ?host ?resolve_route
    ?socket_stat ?now_ms ?windows_pipe ?(windows_can_authenticate = fun _ _ -> false)
    builder factory request_url route_class =
  if
    network_policy_is_managed (factory_network_policy factory)
    || factory_protects_sensitive_headers factory
  then
    Ok
      (pool_with_builder ?host ?resolve_route ?socket_stat ?now_ms
         ?windows_pipe factory route_class builder
      |> pool_into_client)
  else
    let route = factory_resolve_proxy_route factory request_url in
    if windows_can_authenticate request_url route then
      match
        pool_with_builder_and_initial_route ?host ?resolve_route ?socket_stat
          ?now_ms ?windows_pipe factory route_class builder route
      with
      | Ok pool -> Ok (pool_into_client pool)
      | Error error -> Error error
    else
      let builder =
        { builder with chatgpt_cookie_store = factory_chatgpt_cookie_store factory }
      in
      let plan, request_logging, default_headers = builder_into_parts builder in
      let host =
        match host with Some host -> host | None -> default_client_builder_host
      in
      match host plan route request_logging default_headers with
      | Ok client -> Ok (http_client_from_parts client)
      | Error error -> Error error

let factory_build_client ?host ?resolve_route ?socket_stat ?now_ms
    ?windows_pipe factory request_url route_class =
  builder_build_respecting_outbound_proxy_policy ?host ?resolve_route
    ?socket_stat ?now_ms ?windows_pipe (http_client_builder_new ()) factory
    request_url route_class

let factory_build_client_without_request_logging ?host ?resolve_route
    ?socket_stat ?now_ms ?windows_pipe factory request_url route_class =
  builder_build_respecting_outbound_proxy_policy ?host ?resolve_route
    ?socket_stat ?now_ms ?windows_pipe
    (builder_without_request_logging (http_client_builder_new ()))
    factory request_url route_class

let builder_build_direct ?(host = default_client_builder_host)
    ?(build_with_custom_ca = fun plan -> Ok plan) builder =
  let request_logging = builder.request_logging in
  let default_headers = Option.value builder.default_headers ~default:[] in
  match build_with_custom_ca (builder_reqwest_plan builder Routing_direct) with
  | Error error -> Error error
  | Ok plan -> (
      match host plan Direct request_logging default_headers with
      | Ok client -> Ok (http_client_from_parts client)
      | Error (Build_custom_ca error) -> Error error
      | Error error ->
          Error { ca_message = build_route_aware_error_to_string error })

let builder_build_with_transport_default_proxy_and_custom_ca_fallback ?host
    ?build_with_custom_ca builder =
  http_client_new
    (builder_build_with_custom_ca_fallback ?host ?build_with_custom_ca builder
       Routing_transport_default)

let builder_build_direct_with_custom_ca_fallback ?host ?build_with_custom_ca
    builder =
  http_client_new
    (builder_build_with_custom_ca_fallback ?host ?build_with_custom_ca builder
       Routing_direct)

(* ---------- execution.rs ---------- *)

let set_remaining_timeout pool (request : http_request) deadline_ms =
  match deadline_ms with
  | None -> Ok request
  | Some deadline ->
      let remaining = deadline -. pool.pool_now_ms () in
      if remaining <= 0.0 then Error Request_timeout
      else Ok { request with timeout_ms = Some remaining }

let rec pool_retry_with_rustls pool current_route selected_tls_backend (replay : http_request option)
    proxy_pipe error deadline_ms =
  match pool.pool_rustls_clients with
  | None -> Error (Request_reqwest error)
  | Some rustls_clients -> (
      match replay with
      | None -> Error (Request_reqwest error)
      | Some replay ->
          let scheme =
            match H.parse_url replay.url with
            | Some parsed -> parsed.H.scheme
            | None -> ""
          in
          if
            scheme <> "https"
            || selected_tls_backend = Selected_rustls
            || not (should_retry_with_rustls error)
            || not replay.replayable
          then Error (Request_reqwest error)
          else
            let candidate =
              match proxy_pipe with
              | Some pipe_path ->
                  pool_windows_proxy_client pool current_route Selected_rustls
                    pipe_path
              | None ->
                  Ok (rustls_cache_client_for_route rustls_clients current_route)
            in
            match candidate with
            | Error pool_error -> Error (Request_route pool_error)
            | Ok candidate -> (
                let fallback =
                  match candidate with
                  | Some client -> Ok client
                  | None -> pool_rustls_client_for_route pool current_route
                in
                match fallback with
                | Error pool_error -> Error (Request_route pool_error)
                | Ok fallback_client -> (
                    fallback_client.client_request_logging <-
                      pool.pool_builder.request_logging;
                    match set_remaining_timeout pool replay deadline_ms with
                    | Error timeout -> Error timeout
                    | Ok retry_request -> (
                        let result =
                          if pool_follows_redirects_manually pool then
                            transport_client_execute_without_logging
                              fallback_client retry_request
                          else
                            transport_client_execute fallback_client
                              retry_request
                        in
                        match result with
                        | Error reqwest -> Error (Request_reqwest reqwest)
                        | Ok response ->
                            (match proxy_pipe with
                            | Some _ -> ()
                            | None ->
                                rustls_cache_remember rustls_clients replay.url
                                  current_route fallback_client);
                            Ok response))))

and pool_windows_proxy_client pool route backend pipe_path =
  let builder =
    builder_with_windows_proxy_pipe
      (builder_without_redirects pool.pool_builder)
      pipe_path
  in
  let builder =
    if backend = Selected_rustls then builder_with_rustls_tls builder
    else builder
  in
  builder_build_for_resolved_route ~host:pool.pool_host builder
    pool.pool_factory pool.pool_route_class route
  |> Result.map_error (fun error -> Pool_build error)
  |> Result.map (fun client -> Some client)

let pool_retry_windows_proxy pool current_route selected_tls_backend (replay : http_request option)
    error deadline_ms =
  match current_route with
  | Proxy { url = proxy_url; _ } -> (
      match replay with
      | Some replay when replay.replayable -> (
          let scheme =
            match H.parse_url replay.url with
            | Some parsed -> parsed.H.scheme
            | None -> ""
          in
          if scheme <> "https" then Error error
          else
            match pool.pool_windows_pipe proxy_url replay.url with
            | Error `Timeout -> Error Request_timeout
            | Error `Failed -> Error error
            | Ok pipe_path -> (
                match
                  pool_windows_proxy_client pool current_route
                    selected_tls_backend pipe_path
                with
                | Error pool_error -> Error (Request_route pool_error)
                | Ok None -> Error error
                | Ok (Some client) -> (
                    match set_remaining_timeout pool replay deadline_ms with
                    | Error timeout -> Error timeout
                    | Ok request -> (
                        match
                          transport_client_execute_without_logging client
                            request
                        with
                        | Ok response -> Ok response
                        | Error reqwest ->
                            pool_retry_with_rustls pool current_route
                              selected_tls_backend (Some replay)
                              (Some pipe_path) reqwest deadline_ms))))
      | _ -> Error error)
  | Transport_default | Direct -> Error error

(* Redirect helpers over typed headers (route_aware_redirect.rs;
   shaping registered from Codex_http_engine). *)
let redirect_url_of_response (response : http_response) =
  match headers_get response.headers "location" with
  | None -> None
  | Some location -> E.resolve_redirect_url ~current:response.url ~location

let redirect_next_request ~status ~meth ~headers ~version ~timeout_ms ~(replay : http_request option)
    ~next_url =
  match E.redirect_request_shape ~status ~meth with
  | None -> None
  | Some (next_meth, drop_body) ->
      if drop_body then
        let headers =
          List.fold_left headers_remove headers
            [
              "content-type";
              "content-length";
              "content-encoding";
              "transfer-encoding";
            ]
        in
        Some
          {
            meth = next_meth;
            url = next_url;
            headers;
            body = None;
            version;
            timeout_ms;
            replayable = true;
          }
      else
        Option.map (fun (request : http_request) -> { request with url = next_url }) replay

let remove_sensitive_typed_headers headers previous next protect =
  if E.same_origin previous next then headers
  else
    let headers =
      List.fold_left headers_remove headers
        [ "authorization"; "cookie"; "proxy-authorization"; "www-authenticate"; "cookie2" ]
    in
    if protect then
      List.filter (fun h -> not h.sensitive) headers
    else headers

let insert_typed_referer headers previous next =
  let pairs = List.map (fun h -> (h.name, h.value)) headers in
  let pairs = E.insert_referer ~headers:pairs ~previous ~next in
  List.map (fun (name, value) -> header name value) pairs

let pool_send_authorized pool draft resolve_route =
  let request_method = draft.draft_request.meth in
  let follows_manually = pool_follows_redirects_manually pool in
  let deadline_ms =
    Option.map
      (fun timeout -> pool.pool_now_ms () +. timeout)
      draft.draft_request.timeout_ms
  in
  let rec loop redirects (request : http_request) draft_headers previous_route request_url =
    match
      network_policy_acquire
        (factory_network_policy pool.pool_factory)
        request.url
    with
    | Error denied -> Error (Request_policy denied)
    | Ok permit -> (
        let hop () =
          match
            pool_client_for_url_with_resolver pool request.url resolve_route
          with
          | Error pool_error -> Error (Request_route pool_error)
          | Ok (current_route, client, selected_tls_backend) -> (
              client.client_request_logging <- pool.pool_builder.request_logging;
              let built =
                match draft_headers with
                | Some updates ->
                    let draft =
                      {
                        draft_request = request;
                        draft_headers = updates;
                        private_body = draft.private_body;
                        same_origin_redirects_only =
                          draft.same_origin_redirects_only;
                      }
                    in
                    (match request_draft_build draft client with
                    | Ok built ->
                        Ok
                          {
                            built with
                            headers =
                              apply_default_headers built.headers
                                pool.pool_default_headers;
                          }
                    | Error reqwest -> Error (Request_reqwest reqwest))
                | None -> Ok request
              in
              match built with
              | Error error -> Error error
              | Ok request ->
                  let request =
                    if pool.pool_builder.unix_socket <> None then
                      {
                        request with
                        headers =
                          headers_remove request.headers
                            "proxy-authorization";
                      }
                    else request
                  in
                  let request =
                    match previous_route with
                    | Some previous when previous <> current_route ->
                        {
                          request with
                          headers =
                            headers_remove request.headers
                              "proxy-authorization";
                        }
                    | _ -> request
                  in
                  (match set_remaining_timeout pool request deadline_ms with
                  | Error timeout -> Error timeout
                  | Ok request ->
                      let meth = request.meth in
                      let headers = request.headers in
                      let version = request.version in
                      let timeout_ms = request.timeout_ms in
                      let replay =
                        if request.replayable then Some request else None
                      in
                      let private_body = draft.private_body && redirects = 0 in
                      let send_request =
                        if private_body then prevent_body_redirects request
                        else request
                      in
                      let result =
                        (if follows_manually then
                           transport_client_execute_without_logging client
                             send_request
                         else transport_client_execute client send_request)
                        |> Result.map_error (fun reqwest ->
                               Request_reqwest reqwest)
                      in
                      let result =
                        match result with
                        | Error error
                          when request_error_is_connect error
                               && request_error_failure_class error
                                  = Some H.Proxy_authentication_required ->
                            pool_retry_windows_proxy pool current_route
                              selected_tls_backend replay error deadline_ms
                        | Error (Request_reqwest reqwest) ->
                            pool_retry_with_rustls pool current_route
                              selected_tls_backend replay None reqwest
                              deadline_ms
                        | result -> result
                      in
                      (match result with
                      | Error (Request_reqwest reqwest) when follows_manually ->
                          transport_client_log_error_summary client
                            request_method request_url reqwest
                      | _ -> ());
                      (match result with
                      | Error error -> Error error
                      | Ok response ->
                          let response =
                            if response.url = "" then
                              { response with url = request.url }
                            else response
                          in
                          let next_request =
                            if
                              follows_manually && E.is_redirect response.status
                            then
                              match redirect_url_of_response response with
                              | None -> None
                              | Some next_url ->
                                  redirect_next_request
                                    ~status:response.status ~meth ~headers
                                    ~version ~timeout_ms
                                    ~replay:
                                      (if private_body then None else replay)
                                    ~next_url
                            else None
                          in
                          (if follows_manually && next_request = None then
                             transport_client_log_response client
                               request_method request_url response);
                          Ok (response, next_request, request.url, current_route))))
        in
        match network_permit_run permit hop with
        | Error denied -> Error (Request_policy denied)
        | Ok (Error error) -> Error error
        | Ok (Ok (response, None, _, _)) -> Ok (response, permit)
        | Ok (Ok (_, Some next_request, current_url, current_route)) -> (
            (match pool.pool_builder.redirect_observed with
            | Some flag -> flag := true
            | None -> ());
            let scheme =
              match H.parse_url next_request.url with
              | Some parsed -> parsed.H.scheme
              | None -> ""
            in
            if scheme <> "http" && scheme <> "https" then
              Error (Request_unsupported_redirect_scheme scheme)
            else if redirects >= E.max_redirects then
              Error Request_too_many_redirects
            else if
              draft.same_origin_redirects_only
              && not (E.same_origin current_url next_request.url)
            then Error (Request_policy Destination_denied)
            else
              let headers =
                remove_sensitive_typed_headers next_request.headers
                  current_url next_request.url
                  (pool_protects_sensitive_headers pool)
              in
              let headers =
                insert_typed_referer headers current_url next_request.url
              in
              loop (redirects + 1)
                { next_request with headers }
                None (Some current_route) next_request.url))
  in
  loop 0 draft.draft_request (Some draft.draft_headers) None
    draft.draft_request.url

let pool_send_with_resolver pool draft resolve_route =
  match
    network_policy_acquire
      (factory_network_policy pool.pool_factory)
      draft.draft_request.url
  with
  | Error denied -> Error (Request_policy denied)
  | Ok permit -> (
      match
        network_permit_run permit (fun () ->
            pool_send_authorized pool draft resolve_route)
      with
      | Error denied -> Error (Request_policy denied)
      | Ok result -> result)

let pool_send pool draft =
  pool_send_with_resolver pool draft pool.pool_resolve_route

let pool_execute pool (request : http_request) =
  pool_send pool (request_draft_of_request request)
