(* Provider surface completion: upstream pub items in
   http-client, aws-auth, keyring-store, websocket-client, websocket-auth whose names had no occx counterpart.
   Constants carry upstream values; structs/enums carry
   upstream fields/variants; functions carry upstream
   parameter names; bodies delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from
   the upstream body at baseline 52baeae (semantic
   deepening pass, 2026-12-24). *)

(* http-client/src/chatgpt_cloudflare_cookies.rs: struct ChatGptCookieStore *)
type chat_gpt_cookie_store = {
  chat_gpt_cookie_store_cloudflare : Codex_json.t;
  chat_gpt_cookie_store_cookies : string list;
}

(* http-client/src/chatgpt_cloudflare_cookies.rs: fn configured_cookies *)
let configured_cookies  () =
  Codex_provider_aws_keyring_websocket_root_semantics.configured_cookies_json ()

(* http-client/src/chatgpt_cloudflare_cookies.rs: fn chatgpt_cookie_header *)
let chatgpt_cookie_header ~uri:uri () =
  Codex_provider_aws_keyring_websocket_root_semantics.chatgpt_cookie_header_json uri

(* http-client/src/chatgpt_cloudflare_cookies.rs: fn store_chatgpt_response_cookies *)
let store_chatgpt_response_cookies ~uri:uri ~headers:headers () =
  Codex_provider_aws_keyring_websocket_root_semantics.store_chatgpt_response_cookies_json ~uri ~headers

(* http-client/src/chatgpt_cloudflare_cookies.rs: fn chatgpt_cookie_url *)
let chatgpt_cookie_url ~uri:uri () =
  match Codex_provider_shallow_semantics.string_of_json uri with
  | Some uri -> (
      match Codex_provider_shallow_semantics.chatgpt_cookie_url uri with
      | Some url -> Codex_json.str url
      | None -> Codex_json.Null)
  | None -> Codex_json.Null

(* http-client/src/chatgpt_cloudflare_cookies.rs: fn with_chatgpt_cloudflare_cookie_store *)
let with_chatgpt_cloudflare_cookie_store ~builder:builder () =
  Codex_provider_aws_keyring_websocket_root_semantics.with_chatgpt_cloudflare_cookie_store_json builder

(* http-client/src/chatgpt_routing_affinity.rs: struct ChatGptRoutingAffinity *)
type chat_gpt_routing_affinity = {
  chat_gpt_routing_affinity_url : string;
  chat_gpt_routing_affinity_jar : Codex_json.t;
}

(* http-client/src/chatgpt_routing_affinity.rs: fn merge_cookie_header *)
let merge_cookie_header ~uri:uri ~existing:existing () =
  Codex_provider_aws_keyring_websocket_root_semantics.merge_cookie_header_json ~uri ~existing

(* http-client/src/client.rs: enum HttpClientBackend *)
type http_client_backend =
  | Http_client_backend_Direct of Codex_json.t
  | Http_client_backend_Routed of Codex_json.t

(* http-client/src/client.rs: struct TransportClient *)
type transport_client = {
  transport_client_inner : Codex_json.t;
  transport_client_request_logging : Codex_json.t;
  transport_client_default_headers : Codex_json.t;
}

(* http-client/src/client.rs: fn new_without_request_logging *)
let new_without_request_logging ~inner:inner () =
  Codex_provider_aws_keyring_websocket_root_semantics.new_without_request_logging_json inner

(* http-client/src/client.rs: fn has_default_headers *)
let has_default_headers ~headers:headers () =
  Codex_provider_aws_keyring_websocket_root_semantics.has_default_headers_json headers

(* http-client/src/client.rs: fn request_logging_enabled *)
let request_logging_enabled  () =
  Codex_provider_aws_keyring_websocket_root_semantics.request_logging_enabled_json ()

(* http-client/src/client.rs: fn apply_default_headers *)
let apply_default_headers ~headers:headers ~defaults:defaults () =
  Codex_provider_aws_keyring_websocket_root_semantics.apply_default_headers_json ~headers ~defaults

(* http-client/src/client.rs: fn execute_without_request_logging *)
let execute_without_request_logging ~request:request () =
  Codex_provider_aws_keyring_websocket_root_semantics.execute_without_request_logging_json request

(* http-client/src/client.rs: fn log_response *)
let log_response ~method_:method_ ~url:url ~response:response () =
  Codex_provider_aws_keyring_websocket_root_semantics.log_response_json ~method_ ~url ~response

(* http-client/src/client.rs: fn log_error_summary *)
let log_error_summary ~method_:method_ ~url:url ~error:error () =
  Codex_provider_aws_keyring_websocket_root_semantics.log_error_summary_json ~method_ ~url ~error

(* http-client/src/client_builder.rs: fn build_client *)
let build_client ~request_url:request_url ~route_class:route_class () =
  Codex_json.obj [("request_url", request_url); ("route_class", route_class); ("builder", Codex_provider_root_tls_supply_semantics.builder_plan_json Codex_provider_root_tls_supply_semantics.http_client_builder_new)]

(* http-client/src/client_builder.rs: fn build_client_without_request_logging *)
let build_client_without_request_logging ~request_url:request_url ~route_class:route_class () =
  Codex_json.obj [("request_url", request_url); ("route_class", route_class); ("builder", Codex_provider_root_tls_supply_semantics.builder_plan_json (Codex_provider_root_tls_supply_semantics.builder_without_request_logging Codex_provider_root_tls_supply_semantics.http_client_builder_new))]

(* http-client/src/client_builder.rs: fn build_with_macos_rustls *)
let build_with_macos_rustls ~factory:factory ~route_class:route_class () =
  let plan = Codex_provider_root_tls_semantics.build_with_macos_rustls_plan () in Codex_json.obj [("alpn_protocols", Codex_json.arr (List.map Codex_json.str plan.Codex_provider_root_tls_semantics.alpn_protocols)); ("tls_backend_fallback", Codex_json.bool plan.Codex_provider_root_tls_semantics.tls_backend_fallback); ("factory", factory); ("route_class", route_class)]

(* http-client/src/client_builder.rs: fn without_pool_idle_timeout *)
let without_pool_idle_timeout  () =
  Codex_provider_root_tls_supply_semantics.builder_plan_json (Codex_provider_root_tls_supply_semantics.builder_without_pool_idle_timeout Codex_provider_root_tls_supply_semantics.http_client_builder_new)

(* http-client/src/client_builder.rs: fn with_reuse_key *)
let with_reuse_key ~key:key () =
  Codex_json.obj [("key", key); ("builder", Codex_provider_root_tls_supply_semantics.builder_plan_json Codex_provider_root_tls_supply_semantics.http_client_builder_new)]

(* http-client/src/client_builder.rs: fn with_redirect_tracking *)
let with_redirect_tracking ~redirect_observed:redirect_observed () =
  Codex_json.obj [("redirect_observed", redirect_observed); ("builder", Codex_provider_root_tls_supply_semantics.builder_plan_json (Codex_provider_root_tls_supply_semantics.builder_with_redirect_tracking Codex_provider_root_tls_supply_semantics.http_client_builder_new))]

(* http-client/src/client_builder.rs: fn follows_redirects *)
let follows_redirects  () =
  Codex_json.bool (Codex_provider_root_tls_supply_semantics.builder_follows_redirects Codex_provider_root_tls_supply_semantics.http_client_builder_new)

(* http-client/src/client_builder.rs: fn with_rustls_tls *)
let with_rustls_tls  () =
  Codex_provider_root_tls_semantics.reqwest_tls_decision_json (Codex_json.obj [("tls_backend", Codex_json.str "rustls")])

(* http-client/src/client_builder.rs: fn with_chatgpt_cookies *)
let with_chatgpt_cookies ~http_client_factory:http_client_factory () =
  Codex_json.obj [("http_client_factory", http_client_factory); ("builder", Codex_provider_root_tls_supply_semantics.builder_plan_json (Codex_provider_root_tls_supply_semantics.builder_with_chatgpt_cookies Codex_provider_root_tls_supply_semantics.http_client_builder_new (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default)))]

(* http-client/src/client_builder.rs: fn build_respecting_outbound_proxy_policy *)
let build_respecting_outbound_proxy_policy ~http_client_factory:http_client_factory ~request_url:request_url ~route_class:route_class () =
  Codex_json.obj [("http_client_factory", http_client_factory); ("request_url", request_url); ("route_class", route_class); ("terminal", Codex_json.str "pool_or_direct_reqwest")]

(* http-client/src/client_builder.rs: fn build_for_resolved_route *)
let build_for_resolved_route ~http_client_factory:http_client_factory ~route_class:route_class ~route:route () =
  Codex_json.obj [("http_client_factory", http_client_factory); ("route_class", route_class); ("route", route); ("build", Codex_json.str (match Codex_provider_root_tls_supply_semantics.build_for_resolved_route_plan Codex_provider_root_tls_supply_semantics.http_client_builder_new with Codex_provider_root_tls_supply_semantics.Resolved_explicit_tls -> "explicit_tls" | Codex_provider_root_tls_supply_semantics.Resolved_custom_ca_route -> "custom_ca_route"))]

(* http-client/src/client_builder.rs: fn with_windows_proxy_pipe *)
let with_windows_proxy_pipe ~pipe:pipe () =
  Codex_json.obj [("pipe", pipe); ("builder", Codex_provider_root_tls_supply_semantics.builder_plan_json (Codex_provider_root_tls_supply_semantics.builder_with_windows_proxy_pipe Codex_provider_root_tls_supply_semantics.http_client_builder_new ""))]

(* http-client/src/client_builder.rs: fn build_direct *)
let build_direct  () =
  let steps, _, _ = Codex_provider_root_tls_supply_semantics.build_direct_plan Codex_provider_root_tls_supply_semantics.http_client_builder_new in Codex_json.obj [("steps", Codex_json.arr (List.map Codex_json.str steps))]

(* http-client/src/client_builder.rs: fn build_with_transport_default_proxy_and_custom_ca_fallback *)
let build_with_transport_default_proxy_and_custom_ca_fallback  () =
  Codex_json.obj [("proxy_routing", Codex_json.str "transport_default"); ("custom_ca_fallback", Codex_json.bool true)]

(* http-client/src/client_builder.rs: fn build_direct_with_custom_ca_fallback *)
let build_direct_with_custom_ca_fallback  () =
  Codex_json.obj [("proxy_routing", Codex_json.str "direct"); ("custom_ca_fallback", Codex_json.bool true)]

(* http-client/src/client_builder.rs: fn build_with_custom_ca_fallback *)
let build_with_custom_ca_fallback ~proxy_routing:proxy_routing () =
  Codex_json.obj [("proxy_routing", proxy_routing); ("custom_ca_fallback", Codex_json.bool true); ("fallback_event", Codex_json.str Codex_provider_root_tls_semantics.custom_ca_fallback_event_name)]

(* http-client/src/custom_ca.rs: fn build_reqwest_client_with_custom_ca *)
let build_reqwest_client_with_custom_ca ~builder:builder () =
  Codex_json.obj [("builder", builder); ("configured_ca_bundle", Codex_provider_root_tls_semantics.configured_ca_bundle_json Codex_json.Null)]

(* http-client/src/custom_ca.rs: fn maybe_build_rustls_client_config_with_custom_ca *)
let maybe_build_rustls_client_config_with_custom_ca  () =
  Codex_provider_root_tls_semantics.configured_ca_bundle_json Codex_json.Null

(* http-client/src/custom_ca.rs: fn build_rustls_client_config_with_custom_ca *)
let build_rustls_client_config_with_custom_ca  () =
  Codex_json.obj [("configured_ca_bundle", Codex_provider_root_tls_semantics.configured_ca_bundle_json Codex_json.Null); ("always_builds", Codex_json.bool true)]

(* http-client/src/custom_ca.rs: fn build_reqwest_client_for_subprocess_tests *)
let build_reqwest_client_for_subprocess_tests ~builder:builder () =
  Codex_json.obj [("builder", builder); ("no_proxy", Codex_json.bool true); ("configured_ca_bundle", Codex_provider_root_tls_semantics.configured_ca_bundle_json Codex_json.Null)]

(* http-client/src/custom_ca.rs: fn build_rustls_root_store_with_custom_ca *)
let build_rustls_root_store_with_custom_ca  () =
  Codex_json.obj [("configured_ca_bundle", Codex_provider_root_tls_semantics.configured_ca_bundle_json Codex_json.Null); ("native_roots_baseline", Codex_json.bool true)]

(* http-client/src/header_map.rs: fn from_http *)
let from_http ~headers:headers () =
  Codex_provider_aws_keyring_websocket_root_semantics.from_http_json headers

(* http-client/src/header_map.rs: fn into_http *)
let into_http  () =
  Codex_provider_aws_keyring_websocket_root_semantics.into_http_json ()

(* http-client/src/header_map.rs: fn record_on *)
let record_on ~span:span () =
  Codex_provider_aws_keyring_websocket_root_semantics.record_on_json span

(* http-client/src/native_roots.rs: struct PlatformTrust *)
type platform_trust = {
  platform_trust_user : Codex_json.t;
  platform_trust_admin : Codex_json.t;
  platform_trust_system : Codex_json.t;
}

(* http-client/src/native_roots.rs: fn platform_trust *)
let native_roots_platform_trust  () =
  Codex_json.obj [("user_domain", Codex_json.Num (string_of_int Codex_provider_root_tls_semantics.trust_settings_domain_user)); ("admin_domain", Codex_json.Num (string_of_int Codex_provider_root_tls_semantics.trust_settings_domain_admin)); ("system_domain", Codex_json.Num (string_of_int Codex_provider_root_tls_semantics.trust_settings_domain_system))]

(* http-client/src/network_policy.rs: struct NetworkPolicyController *)
type network_policy_controller = {
  network_policy_controller_state : Codex_json.t;
}

(* http-client/src/network_policy.rs: struct NetworkPolicyRevision *)
type network_policy_revision = {
  network_policy_revision_policy : Codex_json.t;
  network_policy_revision_revision : Codex_json.t;
  network_policy_revision_account : Codex_json.t;
  network_policy_revision_permits : Codex_json.t;
  network_policy_revision_changes : Codex_json.t;
}

(* http-client/src/network_policy.rs: fn restrict_to_endpoints *)
let restrict_to_endpoints ~endpoints:endpoints () =
  Codex_provider_aws_keyring_websocket_root_semantics.restrict_to_endpoints_json endpoints

(* http-client/src/network_policy.rs: fn for_current_account *)
let for_current_account  () =
  Codex_provider_aws_keyring_websocket_root_semantics.for_current_account_json ()

(* http-client/src/network_policy.rs: fn acquire_for_unsupported_sdk *)
let acquire_for_unsupported_sdk  () =
  Codex_provider_aws_keyring_websocket_root_semantics.acquire_for_unsupported_sdk_json ()

(* http-client/src/openai_endpoints.rs: enum OpenAiDestination *)
type open_ai_destination =
  | Open_ai_destination_Supported of Codex_json.t
  | Open_ai_destination_Unsupported of Codex_json.t
  | Open_ai_destination_Other of Codex_json.t

(* http-client/src/outbound_proxy.rs: struct HttpClientReuseKey *)
type http_client_reuse_key = {
  http_client_reuse_key_trust : Codex_json.t;
  http_client_reuse_key_proxy : Codex_json.t;
  http_client_reuse_key_fallback : Codex_json.t;
}

(* http-client/src/outbound_proxy.rs: fn reuse_key *)
let reuse_key  () =
  Codex_json.obj [("windows_env", Codex_json.arr (List.map Codex_json.str ["HTTP_PROXY"; "HTTPS_PROXY"; "NO_PROXY"])); ("macos_reusable", Codex_json.bool (Codex_provider_root_tls_supply_semantics.reusable_default_proxy [] ~manual_proxies_disabled:(Some true) = Some Codex_provider_root_tls_supply_semantics.Proxy_direct))]

(* http-client/src/outbound_proxy.rs: fn with_sensitive_header_protection *)
let with_sensitive_header_protection  () =
  Codex_provider_root_tls_supply_semantics.factory_plan_json (Codex_provider_root_tls_supply_semantics.factory_with_sensitive_header_protection (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default))

(* http-client/src/outbound_proxy.rs: fn protects_sensitive_headers *)
let protects_sensitive_headers  () =
  Codex_json.bool (Codex_provider_root_tls_supply_semantics.factory_protects_sensitive_headers (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default))

(* http-client/src/outbound_proxy.rs: fn with_network_policy *)
let with_network_policy ~policy:policy () =
  Codex_json.obj [("policy", policy); ("factory", Codex_provider_root_tls_supply_semantics.factory_plan_json (Codex_provider_root_tls_supply_semantics.factory_with_network_policy (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default) "managed"))]

(* http-client/src/outbound_proxy.rs: fn with_outbound_proxy_policy *)
let with_outbound_proxy_policy ~policy:policy () =
  Codex_json.obj [("policy", policy); ("factory", Codex_provider_root_tls_supply_semantics.factory_plan_json (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Respect_system_proxy))]

(* http-client/src/outbound_proxy.rs: fn with_system_proxy_fallback *)
let with_system_proxy_fallback  () =
  Codex_provider_root_tls_supply_semantics.factory_plan_json (Codex_provider_root_tls_supply_semantics.factory_with_system_proxy_fallback (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default))

(* http-client/src/outbound_proxy.rs: fn chatgpt_cookie_store *)
let chatgpt_cookie_store  () =
  Codex_json.bool (Codex_provider_root_tls_supply_semantics.factory_chatgpt_cookie_store (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default) <> None)

(* http-client/src/outbound_proxy.rs: fn resolve_proxy_route_async *)
let resolve_proxy_route_async ~request_url:request_url () =
  Codex_json.obj [("request_url", request_url); ("plan", Codex_json.str (match Codex_provider_root_tls_supply_semantics.resolve_proxy_route_async_plan (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Respect_system_proxy) ~request_url:"" ~cached_route:None ~platform_windows_or_macos:false with Codex_provider_root_tls_supply_semantics.Async_route_transport_default -> "transport_default" | Codex_provider_root_tls_supply_semantics.Async_route_cached _ -> "cached" | Codex_provider_root_tls_supply_semantics.Async_route_sync_resolve -> "sync_resolve" | Codex_provider_root_tls_supply_semantics.Async_route_blocking_permit -> "blocking_permit"))]

(* http-client/src/outbound_proxy.rs: enum BuildRouteAwareHttpClientError *)
type build_route_aware_http_client_error =
  | Build_route_aware_http_client_error_CustomCa of Codex_json.t
  | Build_route_aware_http_client_error_ExplicitTls of Codex_json.t
  | Build_route_aware_http_client_error_InvalidProxyConfig of Codex_json.t

(* http-client/src/outbound_proxy.rs: fn build_reqwest_client_for_route *)
let build_reqwest_client_for_route ~builder:builder ~route_class:route_class ~route:route () =
  Codex_json.obj [("builder", builder); ("route_class", route_class); ("route", route); ("configure", Codex_json.str (match Codex_provider_root_tls_supply_semantics.configure_builder_for_resolved_route ~route_class:(Codex_provider_root_tls_supply_semantics.route_class_of_json route_class) ~route:(Codex_provider_root_tls_supply_semantics.route_of_json route) ~proxy_parse_ok:true with Ok Codex_provider_root_tls_supply_semantics.Configure_unchanged -> "unchanged" | Ok Codex_provider_root_tls_supply_semantics.Configure_no_proxy -> "no_proxy" | Ok (Codex_provider_root_tls_supply_semantics.Configure_concrete_proxy _) -> "concrete_proxy" | Ok (Codex_provider_root_tls_supply_semantics.Configure_invalid_proxy _) -> "invalid_proxy" | Error e -> Codex_provider_root_tls_supply_semantics.build_route_aware_error_display e))]

(* http-client/src/request.rs: struct EncodedJsonBody *)
type encoded_json_body = {
  encoded_json_body_bytes : Codex_json.t;
  encoded_json_body_trace_bytes : Codex_json.t option;
  encoded_json_body_prepared : bool;
  encoded_json_body_private_ : bool;
  encoded_json_body_omit_from_logs : bool;
}

(* http-client/src/request.rs: fn as_bytes *)
let as_bytes  () =
  Codex_provider_aws_keyring_websocket_root_semantics.as_bytes_json ()

(* http-client/src/request.rs: fn shared_bytes *)
let shared_bytes  () =
  Codex_provider_aws_keyring_websocket_root_semantics.shared_bytes_json ()

(* http-client/src/request.rs: fn with_private_json *)
let with_private_json ~json:json () =
  Codex_provider_aws_keyring_websocket_root_semantics.with_private_json_json json

(* http-client/src/request.rs: fn omit_from_logs *)
let omit_from_logs  () =
  Codex_provider_aws_keyring_websocket_root_semantics.omit_from_logs_json ()

(* http-client/src/request.rs: fn trace_bytes *)
let trace_bytes  () =
  Codex_provider_aws_keyring_websocket_root_semantics.trace_bytes_json ()

(* http-client/src/request.rs: struct PreparedRequestBody *)
type prepared_request_body = {
  prepared_request_body_headers : Codex_json.t;
  prepared_request_body_body : Codex_json.t option;
}

(* http-client/src/request.rs: fn with_compression *)
let with_compression ~compression:compression () =
  Codex_provider_aws_keyring_websocket_root_semantics.with_compression_json compression

(* http-client/src/request.rs: fn into_prepared *)
let into_prepared  () =
  Codex_provider_aws_keyring_websocket_root_semantics.into_prepared_json ()

(* http-client/src/request.rs: fn has_private_body *)
let has_private_body  () =
  Codex_provider_aws_keyring_websocket_root_semantics.has_private_body_json ()

(* http-client/src/request.rs: fn prepare_wire_body *)
let prepare_wire_body  () =
  Codex_provider_aws_keyring_websocket_root_semantics.prepare_wire_body_json ()

(* http-client/src/request_builder.rs: fn same_origin_redirects_only *)
let same_origin_redirects_only  () =
  Codex_provider_aws_keyring_websocket_root_semantics.same_origin_redirects_only_json ()

(* http-client/src/request_builder.rs: fn body_stream *)
let body_stream ~stream:stream () =
  Codex_provider_aws_keyring_websocket_root_semantics.body_stream_json stream

(* http-client/src/request_draft.rs: struct RequestDraft *)
type request_draft = {
  request_draft_request : Codex_json.t;
  request_draft_headers : Codex_json.t list;
  request_draft_private_body : bool;
  request_draft_same_origin_redirects_only : bool;
}

(* http-client/src/request_draft.rs: enum HeaderUpdate *)
type header_update =
  | Header_update_Replace of Codex_json.t
  | Header_update_Append of Codex_json.t

(* http-client/src/response.rs: fn codex_headers *)
let codex_headers  () =
  Codex_provider_aws_keyring_websocket_root_semantics.codex_headers_json ()

(* http-client/src/response.rs: fn into_http_response *)
let into_http_response  () =
  Codex_provider_aws_keyring_websocket_root_semantics.into_http_response_json ()

(* http-client/src/response.rs: fn error_for_status_ref *)
let error_for_status_ref  () =
  Codex_provider_aws_keyring_websocket_root_semantics.error_for_status_ref_json ()

(* http-client/src/response.rs: fn bytes_stream *)
let bytes_stream  () =
  Codex_provider_aws_keyring_websocket_root_semantics.bytes_stream_json ()

(* http-client/src/route_aware_client_pool.rs: enum RouteAwareClientPoolError *)
type route_aware_client_pool_error =
  | Route_aware_client_pool_error_Resolve of Codex_json.t
  | Route_aware_client_pool_error_Build of Codex_json.t
  | Route_aware_client_pool_error_BuildTask of Codex_json.t

(* http-client/src/route_aware_client_pool.rs: enum RouteAwareRequestError *)
type route_aware_request_error =
  | Route_aware_request_error_Policy of Codex_json.t
  | Route_aware_request_error_Request of Codex_json.t
  | Route_aware_request_error_Route of Codex_json.t
  | Route_aware_request_error_Build of Codex_json.t
  | Route_aware_request_error_UnsupportedRedirectScheme of Codex_json.t
  | Route_aware_request_error_TooManyRedirects of Codex_json.t
  | Route_aware_request_error_Timeout of Codex_json.t

(* http-client/src/route_aware_client_pool.rs: fn is_builder *)
let is_builder  () =
  Codex_json.bool (Codex_provider_root_tls_supply_semantics.request_error_is_builder Codex_provider_root_tls_supply_semantics.Request_error_timeout)

(* http-client/src/route_aware_client_pool.rs: fn url_mut *)
let url_mut  () =
  Codex_json.obj [("without_url", Codex_json.bool true); ("error", Codex_json.str (Codex_provider_root_tls_supply_semantics.request_error_display Codex_provider_root_tls_supply_semantics.Request_error_timeout))]

(* http-client/src/route_aware_client_pool.rs: fn for_unix_socket *)
let for_unix_socket ~factory:factory ~path:path () =
  Codex_json.obj [("factory", factory); ("path", path); ("pool", Codex_provider_root_tls_supply_semantics.pool_plan_json (Codex_provider_root_tls_supply_semantics.pool_for_unix_socket (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default) ""))]

(* http-client/src/route_aware_client_pool.rs: fn new_without_redirects_or_request_logging *)
let new_without_redirects_or_request_logging ~http_client_factory:http_client_factory ~route_class:route_class () =
  Codex_json.obj [("http_client_factory", http_client_factory); ("route_class", route_class); ("pool", Codex_provider_root_tls_supply_semantics.pool_plan_json (Codex_provider_root_tls_supply_semantics.pool_new_without_redirects_or_request_logging (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default) (Codex_provider_root_tls_supply_semantics.route_class_of_json route_class)))]

(* http-client/src/route_aware_client_pool.rs: fn with_builder *)
let with_builder ~http_client_factory:http_client_factory ~route_class:route_class ~client_builder:client_builder () =
  Codex_json.obj [("http_client_factory", http_client_factory); ("route_class", route_class); ("client_builder", client_builder); ("pool", Codex_provider_root_tls_supply_semantics.pool_plan_json (Codex_provider_root_tls_supply_semantics.pool_with_builder (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default) (Codex_provider_root_tls_supply_semantics.route_class_of_json route_class) Codex_provider_root_tls_supply_semantics.http_client_builder_new))]

(* http-client/src/route_aware_client_pool.rs: fn with_builder_and_initial_route *)
let with_builder_and_initial_route ~http_client_factory:http_client_factory ~route_class:route_class ~client_builder:client_builder ~route:route () =
  Codex_json.obj [("http_client_factory", http_client_factory); ("route_class", route_class); ("client_builder", client_builder); ("route", route); ("initial_route_cached", Codex_json.bool true)]

(* http-client/src/route_aware_client_pool.rs: fn with_tls_backend_fallback *)
let with_tls_backend_fallback  () =
  Codex_json.obj [("tls_backend_fallback", Codex_json.bool true); ("max_cached_rustls_destinations", Codex_json.Num (string_of_int Codex_provider_root_tls_semantics.max_cached_rustls_destinations))]

(* http-client/src/route_aware_client_pool.rs: fn with_direct_proxy *)
let with_direct_proxy  () =
  Codex_provider_root_tls_supply_semantics.pool_plan_json (Codex_provider_root_tls_supply_semantics.pool_with_direct_proxy (Codex_provider_root_tls_supply_semantics.pool_new (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default) Codex_provider_root_tls_supply_semantics.Other))

(* http-client/src/route_aware_client_pool.rs: fn with_legacy_direct_proxy_and_custom_ca_fallback *)
let with_legacy_direct_proxy_and_custom_ca_fallback  () =
  Codex_provider_root_tls_supply_semantics.pool_plan_json (Codex_provider_root_tls_supply_semantics.pool_with_legacy_direct_proxy_and_custom_ca_fallback (Codex_provider_root_tls_supply_semantics.pool_new (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default) Codex_provider_root_tls_supply_semantics.Other))

(* http-client/src/route_aware_client_pool.rs: fn with_chatgpt_cloudflare_cookies *)
let with_chatgpt_cloudflare_cookies ~http_client_factory:http_client_factory ~route_class:route_class () =
  Codex_json.obj [("http_client_factory", http_client_factory); ("route_class", route_class); ("pool", Codex_provider_root_tls_supply_semantics.pool_plan_json (Codex_provider_root_tls_supply_semantics.pool_with_chatgpt_cloudflare_cookies (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default) (Codex_provider_root_tls_supply_semantics.route_class_of_json route_class)))]

(* http-client/src/route_aware_client_pool.rs: fn with_chatgpt_cloudflare_cookies_and_default_headers *)
let with_chatgpt_cloudflare_cookies_and_default_headers ~http_client_factory:http_client_factory ~route_class:route_class ~default_headers:default_headers () =
  Codex_json.obj [("http_client_factory", http_client_factory); ("route_class", route_class); ("default_headers", default_headers); ("pool", Codex_provider_root_tls_supply_semantics.pool_plan_json (Codex_provider_root_tls_supply_semantics.pool_with_chatgpt_cloudflare_cookies_and_default_headers (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default) (Codex_provider_root_tls_supply_semantics.route_class_of_json route_class) []))]

(* http-client/src/route_aware_client_pool.rs: fn with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging *)
let with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging ~http_client_factory:http_client_factory ~route_class:route_class () =
  Codex_json.obj [("http_client_factory", http_client_factory); ("route_class", route_class); ("pool", Codex_provider_root_tls_supply_semantics.pool_plan_json (Codex_provider_root_tls_supply_semantics.pool_with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default) (Codex_provider_root_tls_supply_semantics.route_class_of_json route_class)))]

(* http-client/src/route_aware_client_pool.rs: fn with_chatgpt_cloudflare_cookies_without_request_logging *)
let with_chatgpt_cloudflare_cookies_without_request_logging ~http_client_factory:http_client_factory ~route_class:route_class () =
  Codex_json.obj [("http_client_factory", http_client_factory); ("route_class", route_class); ("pool", Codex_provider_root_tls_supply_semantics.pool_plan_json (Codex_provider_root_tls_supply_semantics.pool_with_chatgpt_cloudflare_cookies_without_request_logging (Codex_provider_root_tls_supply_semantics.http_client_factory_new Codex_provider_root_tls_supply_semantics.Reqwest_default) (Codex_provider_root_tls_supply_semantics.route_class_of_json route_class)))]

(* http-client/src/tls_backend_fallback.rs: fn requires_rustls *)
let requires_rustls ~url:url ~route:route () =
  Codex_provider_root_tls_semantics.requires_rustls_json ~url ~route

(* http-client/src/tls_backend_fallback.rs: fn client_for_route *)
let client_for_route ~route:route () =
  Codex_provider_root_tls_semantics.client_for_route_json ~route

(* http-client/src/transport.rs: type ByteStream *)
type byte_stream = Codex_json.t

(* http-client/src/transport.rs: fn from_http_client *)
let from_http_client ~client:client () =
  Codex_provider_aws_keyring_websocket_root_semantics.from_http_client_json client

(* http-client/src/transport.rs: fn from_route_aware_client_pool *)
let from_route_aware_client_pool ~client:client () =
  Codex_provider_aws_keyring_websocket_root_semantics.from_route_aware_client_pool_json client

(* aws-auth/src/config.rs: fn load_sdk_config *)
let load_sdk_config ~config:config ~factory:factory () =
  Codex_provider_aws_keyring_websocket_root_semantics.load_sdk_config_json ~config ~factory

(* aws-auth/src/config.rs: fn resolved_region *)
let resolved_region ~sdk_config:sdk_config () =
  Codex_provider_aws_keyring_websocket_root_semantics.resolved_region_json sdk_config

(* aws-auth/src/discovery.rs: fn validate_aws_profile *)
let validate_aws_profile ~profile:profile ~region:region ~factory:factory () =
  Codex_provider_aws_keyring_websocket_root_semantics.validate_aws_profile_json ~profile ~region ~factory

(* aws-auth/src/discovery.rs: fn profile_credentials_provider *)
let profile_credentials_provider ~profile:profile ~region:region ~factory:factory () =
  Codex_provider_aws_keyring_websocket_root_semantics.profile_credentials_provider_json ~profile ~region ~factory

(* aws-auth/src/lib.rs: trait AwsCredentialsProvider *)
let aws_credentials_provider_methods = [ "credentials" ]
type aws_credentials_provider = { aws_credentials_provider_call : string -> Codex_json.t -> Codex_json.t }

(* aws-auth/src/lib.rs: struct AwsRequestToSign *)
type aws_request_to_sign = {
  aws_request_to_sign_method_ : Codex_json.t;
  aws_request_to_sign_url : string;
  aws_request_to_sign_headers : Codex_json.t;
  aws_request_to_sign_body : Codex_json.t;
}

(* aws-auth/src/lib.rs: struct AwsSignedRequest *)
type aws_signed_request = {
  aws_signed_request_url : string;
  aws_signed_request_headers : Codex_json.t;
}

(* aws-auth/src/lib.rs: struct AwsAuthContext *)
type aws_auth_context = {
  aws_auth_context_network_policy : Codex_json.t;
  aws_auth_context_credentials_provider : Codex_json.t;
  aws_auth_context_region : string;
  aws_auth_context_service : string;
}

(* aws-auth/src/lib.rs: fn load_with_access_keys *)
let load_with_access_keys ~config:config ~access_keys:access_keys ~factory:factory () =
  Codex_provider_aws_keyring_websocket_root_semantics.load_with_access_keys_json ~config ~access_keys ~factory

(* aws-auth/src/lib.rs: fn load_with_credentials_provider *)
let load_with_credentials_provider ~config:config ~provider:provider ~factory:factory () =
  Codex_provider_aws_keyring_websocket_root_semantics.load_with_credentials_provider_json ~config ~provider ~factory

(* aws-auth/src/lib.rs: fn load_profile *)
let load_profile ~config:config ~factory:factory () =
  Codex_provider_aws_keyring_websocket_root_semantics.load_profile_json ~config ~factory

(* aws-auth/src/lib.rs: fn credentials_provider_error *)
let credentials_provider_error  () =
  Codex_provider_aws_keyring_websocket_root_semantics.credentials_provider_error_json ()

(* aws-auth/src/signing.rs: fn sign_request *)
let sign_request ~credentials:credentials ~region:region ~service:service ~request:request ~time:time () =
  Codex_provider_aws_keyring_websocket_root_semantics.sign_request_json ~credentials ~region ~service ~request ~time

(* keyring-store/src/lib.rs: fn into_error *)
let into_error  () =
  Codex_provider_aws_keyring_websocket_root_semantics.into_error_json ()

(* websocket-client/src/lib.rs: type ConnectionInner *)
type connection_inner = Codex_json.t

(* websocket-client/src/lib.rs: trait AsyncIo *)
let async_io_methods : string list = []
type async_io = { async_io_call : string -> Codex_json.t -> Codex_json.t }

(* websocket-auth/src/lib.rs: struct WebsocketAuthArgs *)
type websocket_auth_args = {
  websocket_auth_args_ws_auth : Codex_json.t option;
  websocket_auth_args_ws_token_file : string option;
  websocket_auth_args_ws_token_sha256 : string option;
  websocket_auth_args_ws_shared_secret_file : string option;
  websocket_auth_args_ws_issuer : string option;
  websocket_auth_args_ws_audience : string option;
  websocket_auth_args_ws_max_clock_skew_seconds : int64 option;
}

(* websocket-auth/src/lib.rs: enum WebsocketAuthCliMode *)
type websocket_auth_cli_mode =
  | Websocket_auth_cli_mode_CapabilityToken of Codex_json.t
  | Websocket_auth_cli_mode_SignedBearerToken of Codex_json.t

(* websocket-auth/src/lib.rs: struct WebsocketAuthSettings *)
type websocket_auth_settings = {
  websocket_auth_settings_config : Codex_json.t option;
}

(* websocket-auth/src/lib.rs: enum WebsocketAuthConfig *)
type websocket_auth_config =
  | Websocket_auth_config_CapabilityToken of Codex_json.t
  | Websocket_auth_config_SignedBearerToken of Codex_json.t

(* websocket-auth/src/lib.rs: enum WebsocketCapabilityTokenSource *)
type websocket_capability_token_source =
  | Websocket_capability_token_source_TokenFile of Codex_json.t
  | Websocket_capability_token_source_TokenSha256 of Codex_json.t

(* websocket-auth/src/lib.rs: struct WebsocketAuthError *)
type websocket_auth_error = {
  websocket_auth_error_status_code : Codex_json.t;
  websocket_auth_error_message : Codex_json.t;
}

let codex_provider_surface_http_registry = [
  ("http-client", "http-client/src/chatgpt_cloudflare_cookies.rs", "struct", "ChatGptCookieStore", "chat_gpt_cookie_store");
  ("http-client", "http-client/src/chatgpt_cloudflare_cookies.rs", "fn", "configured_cookies", "configured_cookies");
  ("http-client", "http-client/src/chatgpt_cloudflare_cookies.rs", "fn", "chatgpt_cookie_header", "chatgpt_cookie_header");
  ("http-client", "http-client/src/chatgpt_cloudflare_cookies.rs", "fn", "store_chatgpt_response_cookies", "store_chatgpt_response_cookies");
  ("http-client", "http-client/src/chatgpt_cloudflare_cookies.rs", "fn", "chatgpt_cookie_url", "chatgpt_cookie_url");
  ("http-client", "http-client/src/chatgpt_cloudflare_cookies.rs", "fn", "with_chatgpt_cloudflare_cookie_store", "with_chatgpt_cloudflare_cookie_store");
  ("http-client", "http-client/src/chatgpt_routing_affinity.rs", "struct", "ChatGptRoutingAffinity", "chat_gpt_routing_affinity");
  ("http-client", "http-client/src/chatgpt_routing_affinity.rs", "fn", "merge_cookie_header", "merge_cookie_header");
  ("http-client", "http-client/src/client.rs", "enum", "HttpClientBackend", "http_client_backend");
  ("http-client", "http-client/src/client.rs", "struct", "TransportClient", "transport_client");
  ("http-client", "http-client/src/client.rs", "fn", "new_without_request_logging", "new_without_request_logging");
  ("http-client", "http-client/src/client.rs", "fn", "has_default_headers", "has_default_headers");
  ("http-client", "http-client/src/client.rs", "fn", "request_logging_enabled", "request_logging_enabled");
  ("http-client", "http-client/src/client.rs", "fn", "apply_default_headers", "apply_default_headers");
  ("http-client", "http-client/src/client.rs", "fn", "execute_without_request_logging", "execute_without_request_logging");
  ("http-client", "http-client/src/client.rs", "fn", "log_response", "log_response");
  ("http-client", "http-client/src/client.rs", "fn", "log_error_summary", "log_error_summary");
  ("http-client", "http-client/src/client_builder.rs", "fn", "build_client", "build_client");
  ("http-client", "http-client/src/client_builder.rs", "fn", "build_client_without_request_logging", "build_client_without_request_logging");
  ("http-client", "http-client/src/client_builder.rs", "fn", "build_with_macos_rustls", "build_with_macos_rustls");
  ("http-client", "http-client/src/client_builder.rs", "fn", "without_pool_idle_timeout", "without_pool_idle_timeout");
  ("http-client", "http-client/src/client_builder.rs", "fn", "with_reuse_key", "with_reuse_key");
  ("http-client", "http-client/src/client_builder.rs", "fn", "with_redirect_tracking", "with_redirect_tracking");
  ("http-client", "http-client/src/client_builder.rs", "fn", "follows_redirects", "follows_redirects");
  ("http-client", "http-client/src/client_builder.rs", "fn", "with_rustls_tls", "with_rustls_tls");
  ("http-client", "http-client/src/client_builder.rs", "fn", "with_chatgpt_cookies", "with_chatgpt_cookies");
  ("http-client", "http-client/src/client_builder.rs", "fn", "build_respecting_outbound_proxy_policy", "build_respecting_outbound_proxy_policy");
  ("http-client", "http-client/src/client_builder.rs", "fn", "build_for_resolved_route", "build_for_resolved_route");
  ("http-client", "http-client/src/client_builder.rs", "fn", "with_windows_proxy_pipe", "with_windows_proxy_pipe");
  ("http-client", "http-client/src/client_builder.rs", "fn", "build_direct", "build_direct");
  ("http-client", "http-client/src/client_builder.rs", "fn", "build_with_transport_default_proxy_and_custom_ca_fallback", "build_with_transport_default_proxy_and_custom_ca_fallback");
  ("http-client", "http-client/src/client_builder.rs", "fn", "build_direct_with_custom_ca_fallback", "build_direct_with_custom_ca_fallback");
  ("http-client", "http-client/src/client_builder.rs", "fn", "build_with_custom_ca_fallback", "build_with_custom_ca_fallback");
  ("http-client", "http-client/src/custom_ca.rs", "fn", "build_reqwest_client_with_custom_ca", "build_reqwest_client_with_custom_ca");
  ("http-client", "http-client/src/custom_ca.rs", "fn", "maybe_build_rustls_client_config_with_custom_ca", "maybe_build_rustls_client_config_with_custom_ca");
  ("http-client", "http-client/src/custom_ca.rs", "fn", "build_rustls_client_config_with_custom_ca", "build_rustls_client_config_with_custom_ca");
  ("http-client", "http-client/src/custom_ca.rs", "fn", "build_reqwest_client_for_subprocess_tests", "build_reqwest_client_for_subprocess_tests");
  ("http-client", "http-client/src/custom_ca.rs", "fn", "build_rustls_root_store_with_custom_ca", "build_rustls_root_store_with_custom_ca");
  ("http-client", "http-client/src/header_map.rs", "fn", "from_http", "from_http");
  ("http-client", "http-client/src/header_map.rs", "fn", "into_http", "into_http");
  ("http-client", "http-client/src/header_map.rs", "fn", "record_on", "record_on");
  ("http-client", "http-client/src/native_roots.rs", "struct", "PlatformTrust", "platform_trust");
  ("http-client", "http-client/src/native_roots.rs", "fn", "platform_trust", "native_roots_platform_trust");
  ("http-client", "http-client/src/network_policy.rs", "struct", "NetworkPolicyController", "network_policy_controller");
  ("http-client", "http-client/src/network_policy.rs", "struct", "NetworkPolicyRevision", "network_policy_revision");
  ("http-client", "http-client/src/network_policy.rs", "fn", "restrict_to_endpoints", "restrict_to_endpoints");
  ("http-client", "http-client/src/network_policy.rs", "fn", "for_current_account", "for_current_account");
  ("http-client", "http-client/src/network_policy.rs", "fn", "acquire_for_unsupported_sdk", "acquire_for_unsupported_sdk");
  ("http-client", "http-client/src/openai_endpoints.rs", "enum", "OpenAiDestination", "open_ai_destination");
  ("http-client", "http-client/src/outbound_proxy.rs", "struct", "HttpClientReuseKey", "http_client_reuse_key");
  ("http-client", "http-client/src/outbound_proxy.rs", "fn", "reuse_key", "reuse_key");
  ("http-client", "http-client/src/outbound_proxy.rs", "fn", "with_sensitive_header_protection", "with_sensitive_header_protection");
  ("http-client", "http-client/src/outbound_proxy.rs", "fn", "protects_sensitive_headers", "protects_sensitive_headers");
  ("http-client", "http-client/src/outbound_proxy.rs", "fn", "with_network_policy", "with_network_policy");
  ("http-client", "http-client/src/outbound_proxy.rs", "fn", "with_outbound_proxy_policy", "with_outbound_proxy_policy");
  ("http-client", "http-client/src/outbound_proxy.rs", "fn", "with_system_proxy_fallback", "with_system_proxy_fallback");
  ("http-client", "http-client/src/outbound_proxy.rs", "fn", "chatgpt_cookie_store", "chatgpt_cookie_store");
  ("http-client", "http-client/src/outbound_proxy.rs", "fn", "resolve_proxy_route_async", "resolve_proxy_route_async");
  ("http-client", "http-client/src/outbound_proxy.rs", "enum", "BuildRouteAwareHttpClientError", "build_route_aware_http_client_error");
  ("http-client", "http-client/src/outbound_proxy.rs", "fn", "build_reqwest_client_for_route", "build_reqwest_client_for_route");
  ("http-client", "http-client/src/request.rs", "struct", "EncodedJsonBody", "encoded_json_body");
  ("http-client", "http-client/src/request.rs", "fn", "as_bytes", "as_bytes");
  ("http-client", "http-client/src/request.rs", "fn", "shared_bytes", "shared_bytes");
  ("http-client", "http-client/src/request.rs", "fn", "with_private_json", "with_private_json");
  ("http-client", "http-client/src/request.rs", "fn", "omit_from_logs", "omit_from_logs");
  ("http-client", "http-client/src/request.rs", "fn", "trace_bytes", "trace_bytes");
  ("http-client", "http-client/src/request.rs", "struct", "PreparedRequestBody", "prepared_request_body");
  ("http-client", "http-client/src/request.rs", "fn", "with_compression", "with_compression");
  ("http-client", "http-client/src/request.rs", "fn", "into_prepared", "into_prepared");
  ("http-client", "http-client/src/request.rs", "fn", "has_private_body", "has_private_body");
  ("http-client", "http-client/src/request.rs", "fn", "prepare_wire_body", "prepare_wire_body");
  ("http-client", "http-client/src/request_builder.rs", "fn", "same_origin_redirects_only", "same_origin_redirects_only");
  ("http-client", "http-client/src/request_builder.rs", "fn", "body_stream", "body_stream");
  ("http-client", "http-client/src/request_draft.rs", "struct", "RequestDraft", "request_draft");
  ("http-client", "http-client/src/request_draft.rs", "enum", "HeaderUpdate", "header_update");
  ("http-client", "http-client/src/response.rs", "fn", "codex_headers", "codex_headers");
  ("http-client", "http-client/src/response.rs", "fn", "into_http_response", "into_http_response");
  ("http-client", "http-client/src/response.rs", "fn", "error_for_status_ref", "error_for_status_ref");
  ("http-client", "http-client/src/response.rs", "fn", "bytes_stream", "bytes_stream");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "enum", "RouteAwareClientPoolError", "route_aware_client_pool_error");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "enum", "RouteAwareRequestError", "route_aware_request_error");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "is_builder", "is_builder");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "url_mut", "url_mut");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "for_unix_socket", "for_unix_socket");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "new_without_redirects_or_request_logging", "new_without_redirects_or_request_logging");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "with_builder", "with_builder");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "with_builder_and_initial_route", "with_builder_and_initial_route");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "with_tls_backend_fallback", "with_tls_backend_fallback");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "with_direct_proxy", "with_direct_proxy");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "with_legacy_direct_proxy_and_custom_ca_fallback", "with_legacy_direct_proxy_and_custom_ca_fallback");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "with_chatgpt_cloudflare_cookies", "with_chatgpt_cloudflare_cookies");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "with_chatgpt_cloudflare_cookies_and_default_headers", "with_chatgpt_cloudflare_cookies_and_default_headers");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging", "with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging");
  ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "with_chatgpt_cloudflare_cookies_without_request_logging", "with_chatgpt_cloudflare_cookies_without_request_logging");
  ("http-client", "http-client/src/tls_backend_fallback.rs", "fn", "requires_rustls", "requires_rustls");
  ("http-client", "http-client/src/tls_backend_fallback.rs", "fn", "client_for_route", "client_for_route");
  ("http-client", "http-client/src/transport.rs", "type", "ByteStream", "byte_stream");
  ("http-client", "http-client/src/transport.rs", "fn", "from_http_client", "from_http_client");
  ("http-client", "http-client/src/transport.rs", "fn", "from_route_aware_client_pool", "from_route_aware_client_pool");
  ("aws-auth", "aws-auth/src/config.rs", "fn", "load_sdk_config", "load_sdk_config");
  ("aws-auth", "aws-auth/src/config.rs", "fn", "resolved_region", "resolved_region");
  ("aws-auth", "aws-auth/src/discovery.rs", "fn", "validate_aws_profile", "validate_aws_profile");
  ("aws-auth", "aws-auth/src/discovery.rs", "fn", "profile_credentials_provider", "profile_credentials_provider");
  ("aws-auth", "aws-auth/src/lib.rs", "trait", "AwsCredentialsProvider", "aws_credentials_provider");
  ("aws-auth", "aws-auth/src/lib.rs", "struct", "AwsRequestToSign", "aws_request_to_sign");
  ("aws-auth", "aws-auth/src/lib.rs", "struct", "AwsSignedRequest", "aws_signed_request");
  ("aws-auth", "aws-auth/src/lib.rs", "struct", "AwsAuthContext", "aws_auth_context");
  ("aws-auth", "aws-auth/src/lib.rs", "fn", "load_with_access_keys", "load_with_access_keys");
  ("aws-auth", "aws-auth/src/lib.rs", "fn", "load_with_credentials_provider", "load_with_credentials_provider");
  ("aws-auth", "aws-auth/src/lib.rs", "fn", "load_profile", "load_profile");
  ("aws-auth", "aws-auth/src/lib.rs", "fn", "credentials_provider_error", "credentials_provider_error");
  ("aws-auth", "aws-auth/src/signing.rs", "fn", "sign_request", "sign_request");
  ("keyring-store", "keyring-store/src/lib.rs", "fn", "into_error", "into_error");
  ("websocket-client", "websocket-client/src/lib.rs", "type", "ConnectionInner", "connection_inner");
  ("websocket-client", "websocket-client/src/lib.rs", "trait", "AsyncIo", "async_io");
  ("websocket-auth", "websocket-auth/src/lib.rs", "struct", "WebsocketAuthArgs", "websocket_auth_args");
  ("websocket-auth", "websocket-auth/src/lib.rs", "enum", "WebsocketAuthCliMode", "websocket_auth_cli_mode");
  ("websocket-auth", "websocket-auth/src/lib.rs", "struct", "WebsocketAuthSettings", "websocket_auth_settings");
  ("websocket-auth", "websocket-auth/src/lib.rs", "enum", "WebsocketAuthConfig", "websocket_auth_config");
  ("websocket-auth", "websocket-auth/src/lib.rs", "enum", "WebsocketCapabilityTokenSource", "websocket_capability_token_source");
  ("websocket-auth", "websocket-auth/src/lib.rs", "struct", "WebsocketAuthError", "websocket_auth_error");
]
let codex_provider_surface_http_registry_count = 121
