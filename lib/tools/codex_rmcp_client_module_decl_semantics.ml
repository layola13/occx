(* Completeness deepening round 20 (2026-12-25, tools
   line): remaining named surface is 0 and the fn,
   non-fn item and impl-block layers are closed, so
   this round opens the module-declaration layer.
   Masked census over the 18 owning crates (upstream
   52baeae; registry/selftest/named-surface text
   excluded; string/comment/char-literal masked)
   finds 637 line-start module declarations (584
   file, 53 inline, all inline private; 558 private,
   68 pub(crate), 9 pub, 2 pub(super); 275 with
   attributes -- 446 total, 222 #[cfg], 220 #[path],
   2 #[allow], 1 #[expect], 1 doc line -- and 3 nested
   inside an inline module), every header absent
   verbatim from occx/lib/tools body text.  This
   module bodies the rmcp-client share
   (126 occurrences) semantic 1:1: each declaration
   is a real binding returning its source, name,
   visibility, kind, attributes verbatim, declaration
   header verbatim (whitespace collapsed), enclosing
   inline modules, the resolved target file for file
   modules (Rust 2018 path rules plus #[path] and
   crate-root tests/benches/bin handling; all 584
   resolve), and ordered direct members for inline
   modules (1065 across all modules).  Host
   effects stay with the caller via [run]'s check
   callback.  ococ overlap: ococ has no
   module-declaration surface; registered only, no
   replacement. *)

type decl_kind = File | Inline
type module_decl = {
  source : string; name : string; visibility : string;
  kind : decl_kind; attributes : string list;
  header : string; target : string;
  enclosing : string list; members : string list; }
let bodied_occurrences = 126
let run ~check decl = check decl
let count_kind kind decls =
  List.length (List.filter (fun d -> d.kind = kind) decls)
let file_decls decls = List.filter (fun d -> d.kind = File) decls
let inline_decls decls =
  List.filter (fun d -> d.kind = Inline) decls
let find_name name decls =
  List.filter (fun d -> d.name = name) decls
let has_attribute_prefix prefix decl =
  List.exists
    (fun a ->
      String.length a >= String.length prefix
      && String.sub a 0 (String.length prefix) = prefix)
    decl.attributes
let is_cfg_test decl =
  List.exists
    (fun a -> a = "#[cfg(test)]" || a = "#[cfg(all(test, unix))]")
    decl.attributes
let is_test_module decl = decl.name = "tests" || is_cfg_test decl
let total_members_of decls =
  List.fold_left (fun acc d -> acc + List.length d.members) 0 decls


module RmcpClientSrcAuthStatus = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/auth_status.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use axum::Json"; "use axum::Router"; "use axum::http::StatusCode";
        "use axum::http::header::WWW_AUTHENTICATE"; "use axum::routing::get";
        "use codex_exec_server::ExecServerError"; "use codex_exec_server::HttpRedirectPolicy";
        "use codex_exec_server::HttpRequestParams"; "use codex_exec_server::HttpRequestResponse";
        "use codex_exec_server::HttpResponseBodyStream";
        "use codex_exec_server::RouteAwareHttpClient"; "use codex_http_client::HttpClientFactory";
        "use codex_http_client::OutboundProxyPolicy"; "use futures::future::BoxFuture";
        "use pretty_assertions::assert_eq"; "use serial_test::serial";
        "use std::collections::HashMap"; "use std::ffi::OsString"; "use std::sync::Mutex";
        "use tokio::task::JoinHandle"; "use wiremock::Mock"; "use wiremock::MockServer";
        "use wiremock::ResponseTemplate"; "use wiremock::matchers::header";
        "use wiremock::matchers::method"; "use wiremock::matchers::path"; "struct TestServer";
        "fn test_http_client"; "impl Drop for TestServer"; "struct RecordingHttpClient";
        "impl HttpClient for RecordingHttpClient"; "fn assert_recorded_discovery_failure";
        "fn spawn_oauth_discovery_server"; "struct EnvVarGuard"; "impl EnvVarGuard";
        "impl Drop for EnvVarGuard";
        "fn disabled_oauth_store_reports_host_credentials_without_discovery";
        "fn determine_auth_status_uses_bearer_token_when_authorization_header_present";
        "fn determine_auth_status_uses_bearer_token_when_env_authorization_header_present";
        "fn oauth_metadata_preserves_login_without_probing_anonymous_tools";
        "fn oauth_discovery_does_not_follow_cross_origin_redirects";
        "fn determine_auth_status_preserves_transient_http_errors";
        "fn discover_streamable_http_oauth_does_not_use_authorization_server_scopes";
        "fn issuer_support_without_a_metadata_issuer_falls_back_to_distinct_callbacks";
        "fn routed_oauth_discovery_caps_local_discovery_timeout";
        "fn routed_oauth_discovery_preserves_requested_timeout";
        "fn routed_agent_plugin_oauth_discovery_stops_with_configured_headers";
        "fn discover_streamable_http_oauth_follows_protected_resource_metadata";
        "fn supports_oauth_login_does_not_require_scopes_supported"] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcElicitationClientService = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/elicitation_client_service.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use pretty_assertions::assert_eq"; "use rmcp::model::BooleanSchema";
        "use rmcp::model::ElicitRequestParams"; "use rmcp::model::ElicitationSchema";
        "use rmcp::model::PrimitiveSchemaDefinition"; "use serde_json::Value";
        "use serde_json::json"; "use super::*";
        "fn restore_context_meta_adds_elicitation_meta_and_removes_progress_token";
        "fn legacy_sep1034_elicitation_without_mode_preserves_schema_defaults";
        "fn parses_legacy_custom_elicitation_without_mode"; "fn parses_openai_form_custom_requests";
        "fn elicitation_response_result_serializes_response_meta";
        "fn typed_elicitation_result_preserves_response_meta";
        "fn typed_elicitation_result_rejects_non_object_meta"; "fn form_request"; "fn meta"] }
  let mod_user_verification_dispatch_tests () : module_decl =
    { source = "rmcp-client/src/elicitation_client_service.rs"; name = "user_verification_dispatch_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"user_verification_dispatch_tests.rs\"]"];
      header = "mod user_verification_dispatch_tests;"; target = "rmcp-client/src/user_verification_dispatch_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
    mod_user_verification_dispatch_tests ();
  ]
end

module RmcpClientSrcEmaAuth = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/ema_auth.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"ema_auth_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/ema_auth_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcEmaAuthPolicy = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/ema_auth_policy.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"ema_auth_policy_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/ema_auth_policy_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcEmaExchange = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/ema_exchange.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"ema_exchange_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/ema_exchange_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcEmaHttpClient = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/ema_http_client.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"ema_http_client_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/ema_http_client_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcEmaHttpClientTests = struct
  let mod_regressions () : module_decl =
    { source = "rmcp-client/src/ema_http_client_tests.rs"; name = "regressions";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"ema_http_client_regression_tests.rs\"]"];
      header = "mod regressions;"; target = "rmcp-client/src/ema_http_client_regression_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_regressions ();
  ]
end

module RmcpClientSrcEmaIdentity = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/ema_identity.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"ema_identity_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/ema_identity_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcEnterpriseOauthLogin = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/enterprise_oauth_login.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"enterprise_oauth_login_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcEnterpriseOauthLoginTests = struct
  let mod_logout () : module_decl =
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; name = "logout";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"enterprise_oauth_logout_tests.rs\"]"];
      header = "mod logout;"; target = "rmcp-client/src/enterprise_oauth_logout_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_logout ();
  ]
end

module RmcpClientSrcExecutorProcessTransport = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/executor_process_transport.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"executor_process_transport_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/executor_process_transport_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcHttpClientAdapter = struct
  let mod_recovery_handshake_cleanup () : module_decl =
    { source = "rmcp-client/src/http_client_adapter.rs"; name = "recovery_handshake_cleanup";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"recovery_handshake_cleanup.rs\"]"];
      header = "mod recovery_handshake_cleanup;"; target = "rmcp-client/src/recovery_handshake_cleanup.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/http_client_adapter.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"http_client_adapter_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/http_client_adapter_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_recovery_handshake_cleanup ();
    mod_tests ();
  ]
end

module RmcpClientSrcHttpClientRedirect = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/http_client_redirect.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"http_client_redirect_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/http_client_redirect_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcHttpHeaders = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/http_headers.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"http_headers_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/http_headers_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcLib = struct
  let mod_auth_status () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "auth_status";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod auth_status;"; target = "rmcp-client/src/auth_status.rs";
      enclosing = [];
      members = [] }
  let mod_bounded_stdio_transport () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "bounded_stdio_transport";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod bounded_stdio_transport;"; target = "rmcp-client/src/bounded_stdio_transport.rs";
      enclosing = [];
      members = [] }
  let mod_elicitation_client_service () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "elicitation_client_service";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod elicitation_client_service;"; target = "rmcp-client/src/elicitation_client_service.rs";
      enclosing = [];
      members = [] }
  let mod_ema_auth () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "ema_auth";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ema_auth;"; target = "rmcp-client/src/ema_auth.rs";
      enclosing = [];
      members = [] }
  let mod_ema_auth_policy () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "ema_auth_policy";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ema_auth_policy;"; target = "rmcp-client/src/ema_auth_policy.rs";
      enclosing = [];
      members = [] }
  let mod_ema_claims () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "ema_claims";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ema_claims;"; target = "rmcp-client/src/ema_claims.rs";
      enclosing = [];
      members = [] }
  let mod_ema_exchange () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "ema_exchange";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ema_exchange;"; target = "rmcp-client/src/ema_exchange.rs";
      enclosing = [];
      members = [] }
  let mod_ema_http_client () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "ema_http_client";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ema_http_client;"; target = "rmcp-client/src/ema_http_client.rs";
      enclosing = [];
      members = [] }
  let mod_ema_identity () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "ema_identity";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ema_identity;"; target = "rmcp-client/src/ema_identity.rs";
      enclosing = [];
      members = [] }
  let mod_ema_resource () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "ema_resource";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ema_resource;"; target = "rmcp-client/src/ema_resource.rs";
      enclosing = [];
      members = [] }
  let mod_enterprise_oauth_login () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "enterprise_oauth_login";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod enterprise_oauth_login;"; target = "rmcp-client/src/enterprise_oauth_login.rs";
      enclosing = [];
      members = [] }
  let mod_event_notification_transport () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "event_notification_transport";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod event_notification_transport;"; target = "rmcp-client/src/event_notification_transport.rs";
      enclosing = [];
      members = [] }
  let mod_executor_process_transport () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "executor_process_transport";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod executor_process_transport;"; target = "rmcp-client/src/executor_process_transport.rs";
      enclosing = [];
      members = [] }
  let mod_http_client_adapter () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "http_client_adapter";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod http_client_adapter;"; target = "rmcp-client/src/http_client_adapter.rs";
      enclosing = [];
      members = [] }
  let mod_http_client_redirect () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "http_client_redirect";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod http_client_redirect;"; target = "rmcp-client/src/http_client_redirect.rs";
      enclosing = [];
      members = [] }
  let mod_http_headers () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "http_headers";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod http_headers;"; target = "rmcp-client/src/http_headers.rs";
      enclosing = [];
      members = [] }
  let mod_http_request_auth () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "http_request_auth";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod http_request_auth;"; target = "rmcp-client/src/http_request_auth.rs";
      enclosing = [];
      members = [] }
  let mod_in_process_transport () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "in_process_transport";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod in_process_transport;"; target = "rmcp-client/src/in_process_transport.rs";
      enclosing = [];
      members = [] }
  let mod_local_stdio_io () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "local_stdio_io";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod local_stdio_io;"; target = "rmcp-client/src/local_stdio_io/mod.rs";
      enclosing = [];
      members = [] }
  let mod_local_stdio_transport () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "local_stdio_transport";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod local_stdio_transport;"; target = "rmcp-client/src/local_stdio_transport.rs";
      enclosing = [];
      members = [] }
  let mod_logging_client_handler () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "logging_client_handler";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod logging_client_handler;"; target = "rmcp-client/src/logging_client_handler.rs";
      enclosing = [];
      members = [] }
  let mod_oauth () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "oauth";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod oauth;"; target = "rmcp-client/src/oauth.rs";
      enclosing = [];
      members = [] }
  let mod_oauth_callback () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "oauth_callback";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod oauth_callback;"; target = "rmcp-client/src/oauth_callback.rs";
      enclosing = [];
      members = [] }
  let mod_oauth_client_credentials () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "oauth_client_credentials";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod oauth_client_credentials;"; target = "rmcp-client/src/oauth_client_credentials.rs";
      enclosing = [];
      members = [] }
  let mod_oauth_client_registration () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "oauth_client_registration";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod oauth_client_registration;"; target = "rmcp-client/src/oauth_client_registration.rs";
      enclosing = [];
      members = [] }
  let mod_oauth_discovery () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "oauth_discovery";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod oauth_discovery;"; target = "rmcp-client/src/oauth_discovery.rs";
      enclosing = [];
      members = [] }
  let mod_oauth_http_client () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "oauth_http_client";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod oauth_http_client;"; target = "rmcp-client/src/oauth_http_client.rs";
      enclosing = [];
      members = [] }
  let mod_oauth_refresh_mode () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "oauth_refresh_mode";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod oauth_refresh_mode;"; target = "rmcp-client/src/oauth_refresh_mode.rs";
      enclosing = [];
      members = [] }
  let mod_oauth_refresh_telemetry () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "oauth_refresh_telemetry";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod oauth_refresh_telemetry;"; target = "rmcp-client/src/oauth_refresh_telemetry.rs";
      enclosing = [];
      members = [] }
  let mod_ordered_byte_transport () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "ordered_byte_transport";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ordered_byte_transport;"; target = "rmcp-client/src/ordered_byte_transport.rs";
      enclosing = [];
      members = [] }
  let mod_parent_socket () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "parent_socket";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod parent_socket;"; target = "rmcp-client/src/parent_socket.rs";
      enclosing = [];
      members = [] }
  let mod_perform_oauth_login () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "perform_oauth_login";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod perform_oauth_login;"; target = "rmcp-client/src/perform_oauth_login.rs";
      enclosing = [];
      members = [] }
  let mod_program_resolver () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "program_resolver";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod program_resolver;"; target = "rmcp-client/src/program_resolver.rs";
      enclosing = [];
      members = [] }
  let mod_protocol_mode () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "protocol_mode";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod protocol_mode;"; target = "rmcp-client/src/protocol_mode.rs";
      enclosing = [];
      members = [] }
  let mod_request_cancellation () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "request_cancellation";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod request_cancellation;"; target = "rmcp-client/src/request_cancellation.rs";
      enclosing = [];
      members = [] }
  let mod_request_input () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "request_input";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod request_input;"; target = "rmcp-client/src/request_input.rs";
      enclosing = [];
      members = [] }
  let mod_rmcp_client () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "rmcp_client";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod rmcp_client;"; target = "rmcp-client/src/rmcp_client.rs";
      enclosing = [];
      members = [] }
  let mod_service_error () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "service_error";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod service_error;"; target = "rmcp-client/src/service_error.rs";
      enclosing = [];
      members = [] }
  let mod_startup_error () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "startup_error";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod startup_error;"; target = "rmcp-client/src/startup_error.rs";
      enclosing = [];
      members = [] }
  let mod_stdio_server_launcher () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "stdio_server_launcher";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod stdio_server_launcher;"; target = "rmcp-client/src/stdio_server_launcher.rs";
      enclosing = [];
      members = [] }
  let mod_tool_list_changes () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "tool_list_changes";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_list_changes;"; target = "rmcp-client/src/tool_list_changes.rs";
      enclosing = [];
      members = [] }
  let mod_tool_task () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "tool_task";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_task;"; target = "rmcp-client/src/tool_task.rs";
      enclosing = [];
      members = [] }
  let mod_trace_context () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "trace_context";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod trace_context;"; target = "rmcp-client/src/trace_context.rs";
      enclosing = [];
      members = [] }
  let mod_user_verification () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "user_verification";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod user_verification;"; target = "rmcp-client/src/user_verification.rs";
      enclosing = [];
      members = [] }
  let mod_utils () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "utils";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod utils;"; target = "rmcp-client/src/utils.rs";
      enclosing = [];
      members = [] }
  let mod_www_authenticate () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "www_authenticate";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod www_authenticate;"; target = "rmcp-client/src/www_authenticate.rs";
      enclosing = [];
      members = [] }
  let mod_request_hook () : module_decl =
    { source = "rmcp-client/src/lib.rs"; name = "request_hook";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod request_hook;"; target = "rmcp-client/src/request_hook.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_auth_status ();
    mod_bounded_stdio_transport ();
    mod_elicitation_client_service ();
    mod_ema_auth ();
    mod_ema_auth_policy ();
    mod_ema_claims ();
    mod_ema_exchange ();
    mod_ema_http_client ();
    mod_ema_identity ();
    mod_ema_resource ();
    mod_enterprise_oauth_login ();
    mod_event_notification_transport ();
    mod_executor_process_transport ();
    mod_http_client_adapter ();
    mod_http_client_redirect ();
    mod_http_headers ();
    mod_http_request_auth ();
    mod_in_process_transport ();
    mod_local_stdio_io ();
    mod_local_stdio_transport ();
    mod_logging_client_handler ();
    mod_oauth ();
    mod_oauth_callback ();
    mod_oauth_client_credentials ();
    mod_oauth_client_registration ();
    mod_oauth_discovery ();
    mod_oauth_http_client ();
    mod_oauth_refresh_mode ();
    mod_oauth_refresh_telemetry ();
    mod_ordered_byte_transport ();
    mod_parent_socket ();
    mod_perform_oauth_login ();
    mod_program_resolver ();
    mod_protocol_mode ();
    mod_request_cancellation ();
    mod_request_input ();
    mod_rmcp_client ();
    mod_service_error ();
    mod_startup_error ();
    mod_stdio_server_launcher ();
    mod_tool_list_changes ();
    mod_tool_task ();
    mod_trace_context ();
    mod_user_verification ();
    mod_utils ();
    mod_www_authenticate ();
    mod_request_hook ();
  ]
end

module RmcpClientSrcLocalStdioIoMod = struct
  let mod_windows () : module_decl =
    { source = "rmcp-client/src/local_stdio_io/mod.rs"; name = "windows";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(windows)]"];
      header = "mod windows;"; target = "rmcp-client/src/local_stdio_io/windows.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_windows ();
  ]
end

module RmcpClientSrcLocalStdioIoWindows = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/local_stdio_io/windows.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"windows_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/local_stdio_io/windows_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcOauthEmaIdentity = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/oauth/ema_identity.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"ema_identity_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/oauth/ema_identity_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcOauthRefreshLock = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/oauth/refresh_lock.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"refresh_lock_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/oauth/refresh_lock_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcOauthStoreLock = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/oauth/store_lock.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tests/store_lock_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcOauth = struct
  let mod_credential_store () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "credential_store";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod credential_store;"; target = "rmcp-client/src/oauth/credential_store.rs";
      enclosing = [];
      members = [] }
  let mod_ema_identity () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "ema_identity";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ema_identity;"; target = "rmcp-client/src/oauth/ema_identity.rs";
      enclosing = [];
      members = [] }
  let mod_enterprise_generation () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "enterprise_generation";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod enterprise_generation;"; target = "rmcp-client/src/oauth/enterprise_generation.rs";
      enclosing = [];
      members = [] }
  let mod_issuer_binding () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "issuer_binding";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod issuer_binding;"; target = "rmcp-client/src/oauth/issuer_binding.rs";
      enclosing = [];
      members = [] }
  let mod_refresh_lock () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "refresh_lock";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod refresh_lock;"; target = "rmcp-client/src/oauth/refresh_lock.rs";
      enclosing = [];
      members = [] }
  let mod_refresh_transaction () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "refresh_transaction";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod refresh_transaction;"; target = "rmcp-client/src/oauth/refresh_transaction.rs";
      enclosing = [];
      members = [] }
  let mod_resolved_store () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "resolved_store";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod resolved_store;"; target = "rmcp-client/src/oauth/resolved_store.rs";
      enclosing = [];
      members = [] }
  let mod_runtime () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "runtime";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod runtime;"; target = "rmcp-client/src/oauth/runtime.rs";
      enclosing = [];
      members = [] }
  let mod_store_lock () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "store_lock";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod store_lock;"; target = "rmcp-client/src/oauth/store_lock.rs";
      enclosing = [];
      members = [] }
  let mod_telemetry () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "telemetry";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod telemetry;"; target = "rmcp-client/src/oauth/telemetry.rs";
      enclosing = [];
      members = [] }
  let mod_transport () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "transport";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod transport;"; target = "rmcp-client/src/oauth/transport.rs";
      enclosing = [];
      members = [] }
  let mod_test_support () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "test_support";
      visibility = "pub(crate)"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"oauth/test_support.rs\"]"];
      header = "pub(crate) mod test_support;"; target = "rmcp-client/src/oauth/test_support.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use anyhow::Result";
        "use codex_keyring_store::tests::MockKeyringStore";
        "use codex_secrets::compute_keyring_account"; "use keyring::Error as KeyringError";
        "use pretty_assertions::assert_eq"; "use std::sync::Arc"; "mod credential_store_tests";
        "mod persistor_tests"; "mod telemetry_tests"; "use super::test_support::TempCodexHome";
        "fn stored_oauth_credentials_ignore_derived_expiration_and_track_token_changes";
        "fn resolve_oauth_tokens_from_store_policy_uses_keyring_when_available";
        "fn load_oauth_tokens_falls_back_when_missing_in_keyring";
        "fn load_oauth_tokens_falls_back_when_keyring_errors";
        "fn exact_store_operations_do_not_adopt_or_mutate_the_other_store";
        "fn save_oauth_tokens_prefers_keyring_when_available";
        "fn save_oauth_tokens_writes_fallback_when_keyring_fails";
        "fn fallback_file_is_private_at_creation"; "fn fallback_file_updates_the_existing_file";
        "fn fallback_file_write_does_not_follow_symlinks";
        "fn save_oauth_tokens_with_secrets_backend_writes_encrypted_storage";
        "fn load_oauth_tokens_with_secrets_backend_reads_encrypted_storage";
        "fn load_oauth_tokens_with_secrets_backend_ignores_direct_entry";
        "fn save_oauth_tokens_with_secrets_backend_falls_back_to_file_when_keyring_fails";
        "fn delete_oauth_tokens_with_secrets_backend_removes_secrets_and_file";
        "fn delete_oauth_tokens_removes_all_storage";
        "fn enterprise_file_cleanup_preserves_legacy_local_credentials";
        "fn delete_oauth_tokens_file_mode_removes_keyring_only_entry";
        "fn delete_oauth_tokens_propagates_keyring_errors";
        "fn refresh_expires_in_from_timestamp_restores_future_durations";
        "fn refresh_expires_in_from_timestamp_marks_expired_tokens";
        "fn oauth_tokens_are_usable_when_expiry_is_unknown";
        "fn oauth_tokens_are_usable_when_unexpired_without_refresh_token";
        "fn oauth_tokens_are_usable_when_expired_but_refreshable";
        "fn oauth_tokens_are_not_usable_when_expired_and_unrefreshable";
        "fn oauth_tokens_are_not_usable_when_near_expiry_and_unrefreshable";
        "fn oauth_tokens_are_not_usable_when_client_id_is_blank";
        "fn oauth_tokens_are_not_usable_when_access_token_is_blank";
        "fn oauth_tokens_are_not_usable_when_required_refresh_token_is_blank";
        "fn assert_tokens_match_without_expiry"; "fn assert_token_response_match_without_expiry";
        "fn sample_tokens"] }
  let mod_credential_store_tests () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "credential_store_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"credential_store_tests.rs\"]"];
      header = "mod credential_store_tests;"; target = "rmcp-client/src/oauth/tests/credential_store_tests.rs";
      enclosing = ["tests"];
      members = [] }
  let mod_persistor_tests () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "persistor_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"persistor_tests.rs\"]"];
      header = "mod persistor_tests;"; target = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      enclosing = ["tests"];
      members = [] }
  let mod_telemetry_tests () : module_decl =
    { source = "rmcp-client/src/oauth.rs"; name = "telemetry_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"telemetry_tests.rs\"]"];
      header = "mod telemetry_tests;"; target = "rmcp-client/src/oauth/tests/telemetry_tests.rs";
      enclosing = ["tests"];
      members = [] }
  let all = [
    mod_credential_store ();
    mod_ema_identity ();
    mod_enterprise_generation ();
    mod_issuer_binding ();
    mod_refresh_lock ();
    mod_refresh_transaction ();
    mod_resolved_store ();
    mod_runtime ();
    mod_store_lock ();
    mod_telemetry ();
    mod_transport ();
    mod_test_support ();
    mod_tests ();
    mod_credential_store_tests ();
    mod_persistor_tests ();
    mod_telemetry_tests ();
  ]
end

module RmcpClientSrcOauthCallback = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/oauth_callback.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"oauth_callback_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/oauth_callback_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcOauthCallbackInput = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/oauth_callback_input.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"oauth_callback_input_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/oauth_callback_input_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcOauthClientRegistration = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/oauth_client_registration.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"oauth_client_registration_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/oauth_client_registration_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcOauthDiscovery = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/oauth_discovery.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"oauth_discovery_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/oauth_discovery_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcOauthHttpClient = struct
  let mod_security_tests () : module_decl =
    { source = "rmcp-client/src/oauth_http_client.rs"; name = "security_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"oauth_http_client_security_tests.rs\"]"];
      header = "mod security_tests;"; target = "rmcp-client/src/oauth_http_client_security_tests.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/oauth_http_client.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use http::HeaderValue"; "use pretty_assertions::assert_eq"; "use super::*";
        "fn agent_plugin_oauth_stops_only_for_sensitive_headers"; "fn policy"] }
  let all = [
    mod_security_tests ();
    mod_tests ();
  ]
end

module RmcpClientSrcOrderedByteTransport = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/ordered_byte_transport.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"ordered_byte_transport_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/ordered_byte_transport_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcParentSocket = struct
  let mod_windows () : module_decl =
    { source = "rmcp-client/src/parent_socket.rs"; name = "windows";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(windows)]"; "#[path = \"parent_socket_windows.rs\"]"];
      header = "mod windows;"; target = "rmcp-client/src/parent_socket_windows.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/parent_socket.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(all(test, any(target_os = \"linux\", target_os = \"macos\")))]"; "#[path = \"parent_socket_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/parent_socket_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_windows ();
    mod_tests ();
  ]
end

module RmcpClientSrcParentSocketWindows = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/parent_socket_windows.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"parent_socket_windows_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/parent_socket_windows_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcPerformOauthLogin = struct
  let mod_callback_input () : module_decl =
    { source = "rmcp-client/src/perform_oauth_login.rs"; name = "callback_input";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"oauth_callback_input.rs\"]"];
      header = "mod callback_input;"; target = "rmcp-client/src/oauth_callback_input.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/perform_oauth_login.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use std::collections::HashMap"; "use std::io::Read"; "use std::io::Write";
        "use std::net::TcpStream"; "use std::sync::Arc"; "use std::sync::atomic::AtomicUsize";
        "use std::sync::atomic::Ordering"; "use axum::Json"; "use axum::Router";
        "use axum::routing::get"; "use axum::routing::post";
        "use codex_config::McpServerOAuthConfig"; "use codex_config::types::AuthKeyringBackendKind";
        "use codex_config::types::OAuthCredentialsStoreMode";
        "use codex_exec_server::ExecServerError"; "use codex_exec_server::HttpClient";
        "use codex_exec_server::HttpRequestParams"; "use codex_exec_server::HttpRequestResponse";
        "use codex_exec_server::HttpResponseBodyStream";
        "use codex_exec_server::RouteAwareHttpClient"; "use codex_http_client::HttpClientFactory";
        "use codex_http_client::OutboundProxyPolicy"; "use futures::future::BoxFuture";
        "use http::HeaderMap"; "use oauth2::TokenResponse"; "use pretty_assertions::assert_eq";
        "use rmcp::transport::auth::AuthError";
        "use rmcp::transport::auth::ProtectedResourceMetadataInvalidReason"; "use serde_json::json";
        "use tokio::net::TcpListener"; "use url::Url"; "use wiremock::Mock";
        "use wiremock::MockServer"; "use wiremock::ResponseTemplate";
        "use wiremock::matchers::path"; "use super::CallbackOutcome";
        "use super::McpOAuthClientRegistration"; "use super::OAuthHttpClientAdapter";
        "use super::OAuthHttpContext"; "use super::OAuthLoginPurpose";
        "use super::OAuthProviderError"; "use super::OauthLoginFlow";
        "use super::StreamableHttpRedirectMode"; "use super::append_callback_id_to_redirect_uri";
        "use super::append_query_param"; "use super::callback_id_from_server_url";
        "use super::callback_path_from_redirect_uri"; "use super::login_discovery_error";
        "use super::parse_oauth_callback"; "use super::perform_oauth_login";
        "use super::perform_oauth_login_silent"; "use super::resolve_authorization_manager";
        "use super::start_authorization"; "use crate::oauth::stored_oauth_credentials";
        "use crate::oauth::test_support::TempCodexHome"; "struct RecordingHttpClient";
        "impl HttpClient for RecordingHttpClient"; "fn spawn_oauth_metadata_server";
        "fn send_oauth_callback"; "fn ordinary_oauth_login_persists_issuer_without_a_refresh_token";
        "fn configured_client_preserves_exact_scopes_and_redirect_without_registration";
        "fn oauth_callback_validates_rfc_9207_issuer_before_token_exchange";
        "fn disabled_oauth_store_rejects_login_before_binding_callback";
        "fn login_discovery_errors_omit_metadata_and_issuer_urls";
        "fn interactive_oauth_login_uses_supplied_http_client";
        "fn silent_login_omits_signed_metadata_urls_for_both_registration_modes";
        "fn silent_oauth_login_uses_supplied_http_client";
        "fn parse_oauth_callback_accepts_default_path";
        "fn parse_oauth_callback_preserves_rfc_9207_issuer";
        "fn parse_oauth_callback_accepts_custom_path";
        "fn parse_oauth_callback_accepts_callback_id_path";
        "fn parse_oauth_callback_rejects_missing_callback_id_path";
        "fn parse_oauth_callback_rejects_wrong_path";
        "fn parse_oauth_callback_returns_provider_error";
        "fn callback_path_comes_from_redirect_uri"; "fn callback_id_is_bound_to_server_url";
        "fn callback_id_is_appended_to_redirect_uri_path";
        "fn callback_id_is_appended_before_redirect_uri_query";
        "fn portless_loopback_callbacks_use_the_active_listener_port";
        "fn forwarded_loopback_callbacks_keep_their_registered_origin";
        "fn append_query_param_adds_resource_to_absolute_url";
        "fn append_query_param_ignores_empty_values";
        "fn append_query_param_handles_unparseable_url"] }
  let all = [
    mod_callback_input ();
    mod_tests ();
  ]
end

module RmcpClientSrcProgramResolver = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/program_resolver.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use crate::utils::create_env_for_mcp_server";
        "use anyhow::Result"; "use std::fs"; "use std::path::Path"; "use tempfile::TempDir";
        "use tokio::process::Command"; "fn test_unix_executes_script_without_extension";
        "fn test_windows_fails_without_extension"; "fn test_windows_succeeds_with_extension";
        "fn test_resolved_program_executes_successfully"; "struct TestExecutableEnv";
        "impl TestExecutableEnv"] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcProtocolMode = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/protocol_mode.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "fn protocol_modes_select_compatible_sdk_lifecycles";
        "fn stdio_requires_both_the_modern_feature_and_a_server_opt_in";
        "fn stdio_rejects_unknown_protocol_markers";
        "fn legacy_stdio_does_not_interpret_existing_protocol_markers"] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcRecoveryHandshakeCleanup = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"recovery_handshake_cleanup_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/recovery_handshake_cleanup_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcRequestHook = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/request_hook.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"request_hook_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/request_hook_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcRmcpClient = struct
  let mod_session_expiry_transport () : module_decl =
    { source = "rmcp-client/src/rmcp_client.rs"; name = "session_expiry_transport";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"session_expiry_transport.rs\"]"];
      header = "mod session_expiry_transport;"; target = "rmcp-client/src/session_expiry_transport.rs";
      enclosing = [];
      members = [] }
  let mod_stdio_handshake () : module_decl =
    { source = "rmcp-client/src/rmcp_client.rs"; name = "stdio_handshake";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"stdio_handshake.rs\"]"];
      header = "mod stdio_handshake;"; target = "rmcp-client/src/stdio_handshake.rs";
      enclosing = [];
      members = [] }
  let mod_streamable_http_retry () : module_decl =
    { source = "rmcp-client/src/rmcp_client.rs"; name = "streamable_http_retry";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"streamable_http_retry.rs\"]"];
      header = "mod streamable_http_retry;"; target = "rmcp-client/src/streamable_http_retry.rs";
      enclosing = [];
      members = [] }
  let mod_tool_input_tests () : module_decl =
    { source = "rmcp-client/src/rmcp_client.rs"; name = "tool_input_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tool_input_tests.rs\"]"];
      header = "mod tool_input_tests;"; target = "rmcp-client/src/tool_input_tests.rs";
      enclosing = [];
      members = [] }
  let mod_user_verification_cancellation_tests () : module_decl =
    { source = "rmcp-client/src/rmcp_client.rs"; name = "user_verification_cancellation_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"user_verification_cancellation_tests.rs\"]"];
      header = "mod user_verification_cancellation_tests;"; target = "rmcp-client/src/user_verification_cancellation_tests.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/rmcp_client.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use std::time::Duration"; "use pretty_assertions::assert_eq"; "use tokio::time";
        "use super::*"; "fn client_operation_timeout_rounds_duration";
        "fn active_time_timeout_pauses_while_elicitation_is_pending"] }
  let all = [
    mod_session_expiry_transport ();
    mod_stdio_handshake ();
    mod_streamable_http_retry ();
    mod_tool_input_tests ();
    mod_user_verification_cancellation_tests ();
    mod_tests ();
  ]
end

module RmcpClientSrcServiceError = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/service_error.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"service_error_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/service_error_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcStdioServerLauncher = struct
  let mod_private () : module_decl =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; name = "private";
      visibility = "private"; kind = Inline;
      attributes = [];
      header = "mod private {"; target = "";
      enclosing = [];
      members = ["trait Sealed"] }
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use codex_protocol::config_types::EnvironmentVariablePattern";
        "use codex_protocol::config_types::ShellEnvironmentPolicy";
        "use codex_protocol::shell_environment"; "use pretty_assertions::assert_eq";
        "fn idle_local_mcp_pipe_reads_leave_blocking_io_available";
        "fn remote_env_policy_uses_core_env_without_remote_source_vars";
        "fn remote_env_policy_includes_remote_source_vars_without_full_env";
        "fn remote_env_policy_effectively_filters_unrequested_vars"] }
  let all = [
    mod_private ();
    mod_tests ();
  ]
end

module RmcpClientSrcStreamableHttpRetry = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/streamable_http_retry.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"streamable_http_retry_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/streamable_http_retry_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcToolTask = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/tool_task.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tool_task_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/tool_task_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcTraceContext = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/trace_context.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"trace_context_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/trace_context_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcUserVerification = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/user_verification.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"user_verification_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/user_verification_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcUtils = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/utils.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq"; "use serial_test::serial";
        "use std::ffi::OsStr"; "struct EnvVarGuard"; "impl EnvVarGuard";
        "impl Drop for EnvVarGuard"; "fn create_env_honors_overrides";
        "fn create_env_includes_additional_whitelisted_variables";
        "fn create_remote_env_overlay_only_forwards_explicit_variables";
        "fn create_remote_env_overlay_does_not_copy_remote_source_variables";
        "fn remote_mcp_env_var_names_returns_remote_source_names";
        "fn create_local_env_rejects_remote_source_variables";
        "fn create_env_preserves_path_when_it_is_not_utf8"] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientSrcWwwAuthenticate = struct
  let mod_tests () : module_decl =
    { source = "rmcp-client/src/www_authenticate.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"www_authenticate_tests.rs\"]"];
      header = "mod tests;"; target = "rmcp-client/src/www_authenticate_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module RmcpClientTestsMcp2026Discovery = struct
  let mod_tool_call_session_meta_tests () : module_decl =
    { source = "rmcp-client/tests/mcp_2026_discovery.rs"; name = "tool_call_session_meta_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"mcp_2026_discovery/tool_call_session_meta_tests.rs\"]"];
      header = "mod tool_call_session_meta_tests;"; target = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tool_call_session_meta_tests ();
  ]
end

module RmcpClientTestsMcp2026Mrtr = struct
  let mod_native_verification () : module_decl =
    { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; name = "native_verification";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"mcp_2026_mrtr/native_verification_tests.rs\"]"];
      header = "mod native_verification;"; target = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs";
      enclosing = [];
      members = [] }
  let mod_tasks () : module_decl =
    { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; name = "tasks";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"mcp_2026_mrtr/tasks.rs\"]"];
      header = "mod tasks;"; target = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_native_verification ();
    mod_tasks ();
  ]
end

module RmcpClientTestsMcpEvents = struct
  let mod_streamable_http_test_support () : module_decl =
    { source = "rmcp-client/tests/mcp_events.rs"; name = "streamable_http_test_support";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod streamable_http_test_support;"; target = "rmcp-client/tests/streamable_http_test_support.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_streamable_http_test_support ();
  ]
end

module RmcpClientTestsStreamableHttpOauthStartup = struct
  let mod_streamable_http_test_support () : module_decl =
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; name = "streamable_http_test_support";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod streamable_http_test_support;"; target = "rmcp-client/tests/streamable_http_test_support.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_streamable_http_test_support ();
  ]
end

module RmcpClientTestsStreamableHttpOauthStorePinning = struct
  let mod_streamable_http_test_support () : module_decl =
    { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; name = "streamable_http_test_support";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod streamable_http_test_support;"; target = "rmcp-client/tests/streamable_http_test_support.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_streamable_http_test_support ();
  ]
end

module RmcpClientTestsStreamableHttpOauthToolCall = struct
  let mod_streamable_http_test_support () : module_decl =
    { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; name = "streamable_http_test_support";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod streamable_http_test_support;"; target = "rmcp-client/tests/streamable_http_test_support.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_streamable_http_test_support ();
  ]
end

module RmcpClientTestsStreamableHttpRecovery = struct
  let mod_streamable_http_test_support () : module_decl =
    { source = "rmcp-client/tests/streamable_http_recovery.rs"; name = "streamable_http_test_support";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod streamable_http_test_support;"; target = "rmcp-client/tests/streamable_http_test_support.rs";
      enclosing = [];
      members = [] }
  let mod_telemetry_tests () : module_decl =
    { source = "rmcp-client/tests/streamable_http_recovery.rs"; name = "telemetry_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"streamable_http_recovery/telemetry_tests.rs\"]"];
      header = "mod telemetry_tests;"; target = "rmcp-client/tests/streamable_http_recovery/telemetry_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_streamable_http_test_support ();
    mod_telemetry_tests ();
  ]
end

module RmcpClientTestsStreamableHttpRemote = struct
  let mod_streamable_http_test_support () : module_decl =
    { source = "rmcp-client/tests/streamable_http_remote.rs"; name = "streamable_http_test_support";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod streamable_http_test_support;"; target = "rmcp-client/tests/streamable_http_test_support.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_streamable_http_test_support ();
  ]
end

module RmcpClientTestsStreamableHttpUserAgent = struct
  let mod_streamable_http_test_support () : module_decl =
    { source = "rmcp-client/tests/streamable_http_user_agent.rs"; name = "streamable_http_test_support";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod streamable_http_test_support;"; target = "rmcp-client/tests/streamable_http_test_support.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_streamable_http_test_support ();
  ]
end

let all_decls =
  List.concat [
    RmcpClientSrcAuthStatus.all;
    RmcpClientSrcElicitationClientService.all;
    RmcpClientSrcEmaAuth.all;
    RmcpClientSrcEmaAuthPolicy.all;
    RmcpClientSrcEmaExchange.all;
    RmcpClientSrcEmaHttpClient.all;
    RmcpClientSrcEmaHttpClientTests.all;
    RmcpClientSrcEmaIdentity.all;
    RmcpClientSrcEnterpriseOauthLogin.all;
    RmcpClientSrcEnterpriseOauthLoginTests.all;
    RmcpClientSrcExecutorProcessTransport.all;
    RmcpClientSrcHttpClientAdapter.all;
    RmcpClientSrcHttpClientRedirect.all;
    RmcpClientSrcHttpHeaders.all;
    RmcpClientSrcLib.all;
    RmcpClientSrcLocalStdioIoMod.all;
    RmcpClientSrcLocalStdioIoWindows.all;
    RmcpClientSrcOauthEmaIdentity.all;
    RmcpClientSrcOauthRefreshLock.all;
    RmcpClientSrcOauthStoreLock.all;
    RmcpClientSrcOauth.all;
    RmcpClientSrcOauthCallback.all;
    RmcpClientSrcOauthCallbackInput.all;
    RmcpClientSrcOauthClientRegistration.all;
    RmcpClientSrcOauthDiscovery.all;
    RmcpClientSrcOauthHttpClient.all;
    RmcpClientSrcOrderedByteTransport.all;
    RmcpClientSrcParentSocket.all;
    RmcpClientSrcParentSocketWindows.all;
    RmcpClientSrcPerformOauthLogin.all;
    RmcpClientSrcProgramResolver.all;
    RmcpClientSrcProtocolMode.all;
    RmcpClientSrcRecoveryHandshakeCleanup.all;
    RmcpClientSrcRequestHook.all;
    RmcpClientSrcRmcpClient.all;
    RmcpClientSrcServiceError.all;
    RmcpClientSrcStdioServerLauncher.all;
    RmcpClientSrcStreamableHttpRetry.all;
    RmcpClientSrcToolTask.all;
    RmcpClientSrcTraceContext.all;
    RmcpClientSrcUserVerification.all;
    RmcpClientSrcUtils.all;
    RmcpClientSrcWwwAuthenticate.all;
    RmcpClientTestsMcp2026Discovery.all;
    RmcpClientTestsMcp2026Mrtr.all;
    RmcpClientTestsMcpEvents.all;
    RmcpClientTestsStreamableHttpOauthStartup.all;
    RmcpClientTestsStreamableHttpOauthStorePinning.all;
    RmcpClientTestsStreamableHttpOauthToolCall.all;
    RmcpClientTestsStreamableHttpRecovery.all;
    RmcpClientTestsStreamableHttpRemote.all;
    RmcpClientTestsStreamableHttpUserAgent.all;
  ]
let total_members = total_members_of all_decls
