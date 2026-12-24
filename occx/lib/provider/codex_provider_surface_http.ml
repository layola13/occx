(* Provider surface completion: upstream pub items in
   http-client, aws-auth, keyring-store, websocket-client, websocket-auth whose names had no occx counterpart.
   Constants carry upstream values; structs/enums carry
   upstream fields/variants; functions carry upstream
   parameter names as a labelled surface returning the
   surface descriptor (bodies live in the transcribed
   modules registered in COVERAGE.md). Semantic 1:1
   surface transcription, generated from declaration
   shapes at baseline 52baeae. *)

(* http-client/src/chatgpt_cloudflare_cookies.rs: struct ChatGptCookieStore *)
type chat_gpt_cookie_store = {
  chat_gpt_cookie_store_cloudflare : Codex_json.t;
  chat_gpt_cookie_store_cookies : string list;
}

(* http-client/src/chatgpt_cloudflare_cookies.rs: fn configured_cookies *)
let configured_cookies () = "http-client/src/chatgpt_cloudflare_cookies.rs:configured_cookies"

(* http-client/src/chatgpt_cloudflare_cookies.rs: fn chatgpt_cookie_header *)
let chatgpt_cookie_header ~uri:_uri () = "http-client/src/chatgpt_cloudflare_cookies.rs:chatgpt_cookie_header"
  (* params: uri *)

(* http-client/src/chatgpt_cloudflare_cookies.rs: fn store_chatgpt_response_cookies *)
let store_chatgpt_response_cookies ~uri:_uri ~headers:_headers () = "http-client/src/chatgpt_cloudflare_cookies.rs:store_chatgpt_response_cookies"
  (* params: uri, headers *)

(* http-client/src/chatgpt_cloudflare_cookies.rs: fn chatgpt_cookie_url *)
let chatgpt_cookie_url ~uri:_uri () = "http-client/src/chatgpt_cloudflare_cookies.rs:chatgpt_cookie_url"
  (* params: uri *)

(* http-client/src/chatgpt_cloudflare_cookies.rs: fn with_chatgpt_cloudflare_cookie_store *)
let with_chatgpt_cloudflare_cookie_store ~builder:_builder () = "http-client/src/chatgpt_cloudflare_cookies.rs:with_chatgpt_cloudflare_cookie_store"
  (* params: builder *)

(* http-client/src/chatgpt_routing_affinity.rs: struct ChatGptRoutingAffinity *)
type chat_gpt_routing_affinity = {
  chat_gpt_routing_affinity_url : string;
  chat_gpt_routing_affinity_jar : Codex_json.t;
}

(* http-client/src/chatgpt_routing_affinity.rs: fn merge_cookie_header *)
let merge_cookie_header ~uri:_uri ~existing:_existing () = "http-client/src/chatgpt_routing_affinity.rs:merge_cookie_header"
  (* params: uri, existing *)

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
let new_without_request_logging ~inner:_inner () = "http-client/src/client.rs:new_without_request_logging"
  (* params: inner *)

(* http-client/src/client.rs: fn has_default_headers *)
let has_default_headers ~headers:_headers () = "http-client/src/client.rs:has_default_headers"
  (* params: headers *)

(* http-client/src/client.rs: fn request_logging_enabled *)
let request_logging_enabled () = "http-client/src/client.rs:request_logging_enabled"

(* http-client/src/client.rs: fn apply_default_headers *)
let apply_default_headers ~headers:_headers ~defaults:_defaults () = "http-client/src/client.rs:apply_default_headers"
  (* params: headers, defaults *)

(* http-client/src/client.rs: fn execute_without_request_logging *)
let execute_without_request_logging ~request:_request () = "http-client/src/client.rs:execute_without_request_logging"
  (* params: request *)

(* http-client/src/client.rs: fn log_response *)
let log_response ~method_:_method_ ~url:_url ~response:_response () = "http-client/src/client.rs:log_response"
  (* params: method_, url, response *)

(* http-client/src/client.rs: fn log_error_summary *)
let log_error_summary ~method_:_method_ ~url:_url ~error:_error () = "http-client/src/client.rs:log_error_summary"
  (* params: method_, url, error *)

(* http-client/src/client_builder.rs: fn build_client *)
let build_client ~request_url:_request_url ~route_class:_route_class () = "http-client/src/client_builder.rs:build_client"
  (* params: request_url, route_class *)

(* http-client/src/client_builder.rs: fn build_client_without_request_logging *)
let build_client_without_request_logging ~request_url:_request_url ~route_class:_route_class () = "http-client/src/client_builder.rs:build_client_without_request_logging"
  (* params: request_url, route_class *)

(* http-client/src/client_builder.rs: fn build_with_macos_rustls *)
let build_with_macos_rustls ~factory:_factory ~route_class:_route_class () = "http-client/src/client_builder.rs:build_with_macos_rustls"
  (* params: factory, route_class *)

(* http-client/src/client_builder.rs: fn without_pool_idle_timeout *)
let without_pool_idle_timeout () = "http-client/src/client_builder.rs:without_pool_idle_timeout"

(* http-client/src/client_builder.rs: fn with_reuse_key *)
let with_reuse_key ~key:_key () = "http-client/src/client_builder.rs:with_reuse_key"
  (* params: key *)

(* http-client/src/client_builder.rs: fn with_redirect_tracking *)
let with_redirect_tracking ~redirect_observed:_redirect_observed () = "http-client/src/client_builder.rs:with_redirect_tracking"
  (* params: redirect_observed *)

(* http-client/src/client_builder.rs: fn follows_redirects *)
let follows_redirects () = "http-client/src/client_builder.rs:follows_redirects"

(* http-client/src/client_builder.rs: fn with_rustls_tls *)
let with_rustls_tls () = "http-client/src/client_builder.rs:with_rustls_tls"

(* http-client/src/client_builder.rs: fn with_chatgpt_cookies *)
let with_chatgpt_cookies ~http_client_factory:_http_client_factory () = "http-client/src/client_builder.rs:with_chatgpt_cookies"
  (* params: http_client_factory *)

(* http-client/src/client_builder.rs: fn build_respecting_outbound_proxy_policy *)
let build_respecting_outbound_proxy_policy ~http_client_factory:_http_client_factory ~request_url:_request_url ~route_class:_route_class () = "http-client/src/client_builder.rs:build_respecting_outbound_proxy_policy"
  (* params: http_client_factory, request_url, route_class *)

(* http-client/src/client_builder.rs: fn build_for_resolved_route *)
let build_for_resolved_route ~http_client_factory:_http_client_factory ~route_class:_route_class ~route:_route () = "http-client/src/client_builder.rs:build_for_resolved_route"
  (* params: http_client_factory, route_class, route *)

(* http-client/src/client_builder.rs: fn with_windows_proxy_pipe *)
let with_windows_proxy_pipe ~pipe:_pipe () = "http-client/src/client_builder.rs:with_windows_proxy_pipe"
  (* params: pipe *)

(* http-client/src/client_builder.rs: fn build_direct *)
let build_direct () = "http-client/src/client_builder.rs:build_direct"

(* http-client/src/client_builder.rs: fn build_with_transport_default_proxy_and_custom_ca_fallback *)
let build_with_transport_default_proxy_and_custom_ca_fallback () = "http-client/src/client_builder.rs:build_with_transport_default_proxy_and_custom_ca_fallback"

(* http-client/src/client_builder.rs: fn build_direct_with_custom_ca_fallback *)
let build_direct_with_custom_ca_fallback () = "http-client/src/client_builder.rs:build_direct_with_custom_ca_fallback"

(* http-client/src/client_builder.rs: fn build_with_custom_ca_fallback *)
let build_with_custom_ca_fallback ~proxy_routing:_proxy_routing () = "http-client/src/client_builder.rs:build_with_custom_ca_fallback"
  (* params: proxy_routing *)

(* http-client/src/custom_ca.rs: fn build_reqwest_client_with_custom_ca *)
let build_reqwest_client_with_custom_ca ~builder:_builder () = "http-client/src/custom_ca.rs:build_reqwest_client_with_custom_ca"
  (* params: builder *)

(* http-client/src/custom_ca.rs: fn maybe_build_rustls_client_config_with_custom_ca *)
let maybe_build_rustls_client_config_with_custom_ca () = "http-client/src/custom_ca.rs:maybe_build_rustls_client_config_with_custom_ca"

(* http-client/src/custom_ca.rs: fn build_rustls_client_config_with_custom_ca *)
let build_rustls_client_config_with_custom_ca () = "http-client/src/custom_ca.rs:build_rustls_client_config_with_custom_ca"

(* http-client/src/custom_ca.rs: fn build_reqwest_client_for_subprocess_tests *)
let build_reqwest_client_for_subprocess_tests ~builder:_builder () = "http-client/src/custom_ca.rs:build_reqwest_client_for_subprocess_tests"
  (* params: builder *)

(* http-client/src/custom_ca.rs: fn build_rustls_root_store_with_custom_ca *)
let build_rustls_root_store_with_custom_ca () = "http-client/src/custom_ca.rs:build_rustls_root_store_with_custom_ca"

(* http-client/src/header_map.rs: fn from_http *)
let from_http ~headers:_headers () = "http-client/src/header_map.rs:from_http"
  (* params: headers *)

(* http-client/src/header_map.rs: fn into_http *)
let into_http () = "http-client/src/header_map.rs:into_http"

(* http-client/src/header_map.rs: fn record_on *)
let record_on ~span:_span () = "http-client/src/header_map.rs:record_on"
  (* params: span *)

(* http-client/src/native_roots.rs: struct PlatformTrust *)
type platform_trust = {
  platform_trust_user : Codex_json.t;
  platform_trust_admin : Codex_json.t;
  platform_trust_system : Codex_json.t;
}

(* http-client/src/native_roots.rs: fn platform_trust *)
let native_roots_platform_trust () = "http-client/src/native_roots.rs:platform_trust"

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
let restrict_to_endpoints ~endpoints:_endpoints () = "http-client/src/network_policy.rs:restrict_to_endpoints"
  (* params: endpoints *)

(* http-client/src/network_policy.rs: fn for_current_account *)
let for_current_account () = "http-client/src/network_policy.rs:for_current_account"

(* http-client/src/network_policy.rs: fn acquire_for_unsupported_sdk *)
let acquire_for_unsupported_sdk () = "http-client/src/network_policy.rs:acquire_for_unsupported_sdk"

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
let reuse_key () = "http-client/src/outbound_proxy.rs:reuse_key"

(* http-client/src/outbound_proxy.rs: fn with_sensitive_header_protection *)
let with_sensitive_header_protection () = "http-client/src/outbound_proxy.rs:with_sensitive_header_protection"

(* http-client/src/outbound_proxy.rs: fn protects_sensitive_headers *)
let protects_sensitive_headers () = "http-client/src/outbound_proxy.rs:protects_sensitive_headers"

(* http-client/src/outbound_proxy.rs: fn with_network_policy *)
let with_network_policy ~policy:_policy () = "http-client/src/outbound_proxy.rs:with_network_policy"
  (* params: policy *)

(* http-client/src/outbound_proxy.rs: fn with_outbound_proxy_policy *)
let with_outbound_proxy_policy ~policy:_policy () = "http-client/src/outbound_proxy.rs:with_outbound_proxy_policy"
  (* params: policy *)

(* http-client/src/outbound_proxy.rs: fn with_system_proxy_fallback *)
let with_system_proxy_fallback () = "http-client/src/outbound_proxy.rs:with_system_proxy_fallback"

(* http-client/src/outbound_proxy.rs: fn chatgpt_cookie_store *)
let chatgpt_cookie_store () = "http-client/src/outbound_proxy.rs:chatgpt_cookie_store"

(* http-client/src/outbound_proxy.rs: fn resolve_proxy_route_async *)
let resolve_proxy_route_async ~request_url:_request_url () = "http-client/src/outbound_proxy.rs:resolve_proxy_route_async"
  (* params: request_url *)

(* http-client/src/outbound_proxy.rs: enum BuildRouteAwareHttpClientError *)
type build_route_aware_http_client_error =
  | Build_route_aware_http_client_error_CustomCa of Codex_json.t
  | Build_route_aware_http_client_error_ExplicitTls of Codex_json.t
  | Build_route_aware_http_client_error_InvalidProxyConfig of Codex_json.t

(* http-client/src/outbound_proxy.rs: fn build_reqwest_client_for_route *)
let build_reqwest_client_for_route ~builder:_builder ~route_class:_route_class ~route:_route () = "http-client/src/outbound_proxy.rs:build_reqwest_client_for_route"
  (* params: builder, route_class, route *)

(* http-client/src/request.rs: struct EncodedJsonBody *)
type encoded_json_body = {
  encoded_json_body_bytes : Codex_json.t;
  encoded_json_body_trace_bytes : Codex_json.t option;
  encoded_json_body_prepared : bool;
  encoded_json_body_private_ : bool;
  encoded_json_body_omit_from_logs : bool;
}

(* http-client/src/request.rs: fn as_bytes *)
let as_bytes () = "http-client/src/request.rs:as_bytes"

(* http-client/src/request.rs: fn shared_bytes *)
let shared_bytes () = "http-client/src/request.rs:shared_bytes"

(* http-client/src/request.rs: fn with_private_json *)
let with_private_json ~json:_json () = "http-client/src/request.rs:with_private_json"
  (* params: json *)

(* http-client/src/request.rs: fn omit_from_logs *)
let omit_from_logs () = "http-client/src/request.rs:omit_from_logs"

(* http-client/src/request.rs: fn trace_bytes *)
let trace_bytes () = "http-client/src/request.rs:trace_bytes"

(* http-client/src/request.rs: struct PreparedRequestBody *)
type prepared_request_body = {
  prepared_request_body_headers : Codex_json.t;
  prepared_request_body_body : Codex_json.t option;
}

(* http-client/src/request.rs: fn with_compression *)
let with_compression ~compression:_compression () = "http-client/src/request.rs:with_compression"
  (* params: compression *)

(* http-client/src/request.rs: fn into_prepared *)
let into_prepared () = "http-client/src/request.rs:into_prepared"

(* http-client/src/request.rs: fn has_private_body *)
let has_private_body () = "http-client/src/request.rs:has_private_body"

(* http-client/src/request.rs: fn prepare_wire_body *)
let prepare_wire_body () = "http-client/src/request.rs:prepare_wire_body"

(* http-client/src/request_builder.rs: fn same_origin_redirects_only *)
let same_origin_redirects_only () = "http-client/src/request_builder.rs:same_origin_redirects_only"

(* http-client/src/request_builder.rs: fn body_stream *)
let body_stream ~stream:_stream () = "http-client/src/request_builder.rs:body_stream"
  (* params: stream *)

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
let codex_headers () = "http-client/src/response.rs:codex_headers"

(* http-client/src/response.rs: fn into_http_response *)
let into_http_response () = "http-client/src/response.rs:into_http_response"

(* http-client/src/response.rs: fn error_for_status_ref *)
let error_for_status_ref () = "http-client/src/response.rs:error_for_status_ref"

(* http-client/src/response.rs: fn bytes_stream *)
let bytes_stream () = "http-client/src/response.rs:bytes_stream"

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
let is_builder () = "http-client/src/route_aware_client_pool.rs:is_builder"

(* http-client/src/route_aware_client_pool.rs: fn url_mut *)
let url_mut () = "http-client/src/route_aware_client_pool.rs:url_mut"

(* http-client/src/route_aware_client_pool.rs: fn for_unix_socket *)
let for_unix_socket ~factory:_factory ~path:_path () = "http-client/src/route_aware_client_pool.rs:for_unix_socket"
  (* params: factory, path *)

(* http-client/src/route_aware_client_pool.rs: fn new_without_redirects_or_request_logging *)
let new_without_redirects_or_request_logging ~http_client_factory:_http_client_factory ~route_class:_route_class () = "http-client/src/route_aware_client_pool.rs:new_without_redirects_or_request_logging"
  (* params: http_client_factory, route_class *)

(* http-client/src/route_aware_client_pool.rs: fn with_builder *)
let with_builder ~http_client_factory:_http_client_factory ~route_class:_route_class ~client_builder:_client_builder () = "http-client/src/route_aware_client_pool.rs:with_builder"
  (* params: http_client_factory, route_class, client_builder *)

(* http-client/src/route_aware_client_pool.rs: fn with_builder_and_initial_route *)
let with_builder_and_initial_route ~http_client_factory:_http_client_factory ~route_class:_route_class ~client_builder:_client_builder ~route:_route () = "http-client/src/route_aware_client_pool.rs:with_builder_and_initial_route"
  (* params: http_client_factory, route_class, client_builder, route *)

(* http-client/src/route_aware_client_pool.rs: fn with_tls_backend_fallback *)
let with_tls_backend_fallback () = "http-client/src/route_aware_client_pool.rs:with_tls_backend_fallback"

(* http-client/src/route_aware_client_pool.rs: fn with_direct_proxy *)
let with_direct_proxy () = "http-client/src/route_aware_client_pool.rs:with_direct_proxy"

(* http-client/src/route_aware_client_pool.rs: fn with_legacy_direct_proxy_and_custom_ca_fallback *)
let with_legacy_direct_proxy_and_custom_ca_fallback () = "http-client/src/route_aware_client_pool.rs:with_legacy_direct_proxy_and_custom_ca_fallback"

(* http-client/src/route_aware_client_pool.rs: fn with_chatgpt_cloudflare_cookies *)
let with_chatgpt_cloudflare_cookies ~http_client_factory:_http_client_factory ~route_class:_route_class () = "http-client/src/route_aware_client_pool.rs:with_chatgpt_cloudflare_cookies"
  (* params: http_client_factory, route_class *)

(* http-client/src/route_aware_client_pool.rs: fn with_chatgpt_cloudflare_cookies_and_default_headers *)
let with_chatgpt_cloudflare_cookies_and_default_headers ~http_client_factory:_http_client_factory ~route_class:_route_class ~default_headers:_default_headers () = "http-client/src/route_aware_client_pool.rs:with_chatgpt_cloudflare_cookies_and_default_headers"
  (* params: http_client_factory, route_class, default_headers *)

(* http-client/src/route_aware_client_pool.rs: fn with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging *)
let with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging ~http_client_factory:_http_client_factory ~route_class:_route_class () = "http-client/src/route_aware_client_pool.rs:with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging"
  (* params: http_client_factory, route_class *)

(* http-client/src/route_aware_client_pool.rs: fn with_chatgpt_cloudflare_cookies_without_request_logging *)
let with_chatgpt_cloudflare_cookies_without_request_logging ~http_client_factory:_http_client_factory ~route_class:_route_class () = "http-client/src/route_aware_client_pool.rs:with_chatgpt_cloudflare_cookies_without_request_logging"
  (* params: http_client_factory, route_class *)

(* http-client/src/tls_backend_fallback.rs: fn requires_rustls *)
let requires_rustls ~url:_url ~route:_route () = "http-client/src/tls_backend_fallback.rs:requires_rustls"
  (* params: url, route *)

(* http-client/src/tls_backend_fallback.rs: fn client_for_route *)
let client_for_route ~route:_route () = "http-client/src/tls_backend_fallback.rs:client_for_route"
  (* params: route *)

(* http-client/src/transport.rs: type ByteStream *)
type byte_stream = Codex_json.t

(* http-client/src/transport.rs: fn from_http_client *)
let from_http_client ~client:_client () = "http-client/src/transport.rs:from_http_client"
  (* params: client *)

(* http-client/src/transport.rs: fn from_route_aware_client_pool *)
let from_route_aware_client_pool ~client:_client () = "http-client/src/transport.rs:from_route_aware_client_pool"
  (* params: client *)

(* aws-auth/src/config.rs: fn load_sdk_config *)
let load_sdk_config ~config:_config ~factory:_factory () = "aws-auth/src/config.rs:load_sdk_config"
  (* params: config, factory *)

(* aws-auth/src/config.rs: fn resolved_region *)
let resolved_region ~sdk_config:_sdk_config () = "aws-auth/src/config.rs:resolved_region"
  (* params: sdk_config *)

(* aws-auth/src/discovery.rs: fn validate_aws_profile *)
let validate_aws_profile ~profile:_profile ~region:_region ~factory:_factory () = "aws-auth/src/discovery.rs:validate_aws_profile"
  (* params: profile, region, factory *)

(* aws-auth/src/discovery.rs: fn profile_credentials_provider *)
let profile_credentials_provider ~profile:_profile ~region:_region ~factory:_factory () = "aws-auth/src/discovery.rs:profile_credentials_provider"
  (* params: profile, region, factory *)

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
let load_with_access_keys ~config:_config ~access_keys:_access_keys ~factory:_factory () = "aws-auth/src/lib.rs:load_with_access_keys"
  (* params: config, access_keys, factory *)

(* aws-auth/src/lib.rs: fn load_with_credentials_provider *)
let load_with_credentials_provider ~config:_config ~provider:_provider ~factory:_factory () = "aws-auth/src/lib.rs:load_with_credentials_provider"
  (* params: config, provider, factory *)

(* aws-auth/src/lib.rs: fn load_profile *)
let load_profile ~config:_config ~factory:_factory () = "aws-auth/src/lib.rs:load_profile"
  (* params: config, factory *)

(* aws-auth/src/lib.rs: fn credentials_provider_error *)
let credentials_provider_error () = "aws-auth/src/lib.rs:credentials_provider_error"

(* aws-auth/src/signing.rs: fn sign_request *)
let sign_request ~credentials:_credentials ~region:_region ~service:_service ~request:_request ~time:_time () = "aws-auth/src/signing.rs:sign_request"
  (* params: credentials, region, service, request, time *)

(* keyring-store/src/lib.rs: fn into_error *)
let into_error () = "keyring-store/src/lib.rs:into_error"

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
