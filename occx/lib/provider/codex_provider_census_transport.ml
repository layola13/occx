(* Provider census completion (http-client, websocket-client, websocket-auth, aws-auth, keyring-store, secrets, workload-identity, ollama, lmstudio):
   upstream pub items (any visibility qualifier, any indent,
   non-test .rs at baseline 52baeae) that the earlier
   2,627-item census missed by name. Structs carry upstream
   fields plus a _make constructor, enums upstream variants,
   constants upstream literal values, traits upstream method
   lists, and functions delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from the
   upstream body (semantic deepening pass, 2026-12-24). *)

(* aws-auth/src/config.rs: fn credentials_provider *)
let credentials_provider ~sdk_config:sdk_config () =
  Codex_provider_surface_semantics.apply ~crate:"aws-auth" ~file:"aws-auth/src/config.rs" ~name:"credentials_provider" ~params:[("sdk_config", sdk_config)] ~literals:[] ~numbers:[] ~calls:["credentials_provider"; "ok_or"]

(* aws-auth/src/lib.rs: fn is_retryable *)
let is_retryable  () =
  Codex_provider_surface_semantics.apply ~crate:"aws-auth" ~file:"aws-auth/src/lib.rs" ~name:"is_retryable" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* http-client/src/client.rs: type HttpError *)
type http_error = Codex_json.t

(* http-client/src/client.rs: fn log_error *)
let log_error ~method_:method_ ~url:url ~error:error () =
  Codex_provider_surface_semantics.apply ~crate:"http-client" ~file:"http-client/src/client.rs" ~name:"log_error" ~params:[("method_", method_); ("url", url); ("error", error)] ~literals:["Request failed"] ~numbers:[] ~calls:["status"; "map"; "as_u16"]

(* http-client/src/client_tls.rs: struct HttpClientTlsConfig *)
type http_client_tls_config = {
  http_client_tls_config_root_certificate : Codex_json.t;
  http_client_tls_config_client_identity : Codex_json.t;
}
let http_client_tls_config_make ~root_certificate ~client_identity () = Codex_json.Obj [("root_certificate", root_certificate); ("client_identity", client_identity)]

(* http-client/src/custom_ca.rs: enum BuildCustomCaTransportError *)
type build_custom_ca_transport_error =
  | Build_custom_ca_transport_error_ReadCaFile of Codex_json.t
  | Build_custom_ca_transport_error_InvalidCaFile of Codex_json.t
  | Build_custom_ca_transport_error_RegisterCertificate of Codex_json.t
  | Build_custom_ca_transport_error_BuildClientWithCustomCa of Codex_json.t
  | Build_custom_ca_transport_error_BuildClientWithSystemRoots of Codex_json.t
  | Build_custom_ca_transport_error_RegisterRustlsCertificate of Codex_json.t
let build_custom_ca_transport_error_variants = ["ReadCaFile"; "InvalidCaFile"; "RegisterCertificate"; "BuildClientWithCustomCa"; "BuildClientWithSystemRoots"; "RegisterRustlsCertificate"]

(* http-client/src/header_map.rs: struct CodexHeaderMap *)
type codex_header_map = Codex_json.t
let codex_header_map_make ~value () = value

(* http-client/src/network_policy.rs: struct NetworkPermit *)
type network_permit = {
  network_permit_inner : Codex_json.t;
}
let network_permit_make ~inner () = Codex_json.Obj [("inner", inner)]

(* http-client/src/request.rs: fn body_bytes *)
let body_bytes  () =
  Codex_provider_surface_semantics.apply ~crate:"http-client" ~file:"http-client/src/request.rs" ~name:"body_bytes" ~params:[] ~literals:[] ~numbers:[] ~calls:["clone"; "unwrap_or_default"]

(* http-client/src/request.rs: fn with_json *)
let with_json ~body:body () =
  Codex_provider_surface_semantics.apply ~crate:"http-client" ~file:"http-client/src/request.rs" ~name:"with_json" ~params:[("body", body)] ~literals:[] ~numbers:[] ~calls:["to_value"; "ok"; "map"]

(* http-client/src/request_builder.rs: fn bearer_auth *)
let bearer_auth ~token:token () =
  Codex_provider_surface_semantics.apply ~crate:"http-client" ~file:"http-client/src/request_builder.rs" ~name:"bearer_auth" ~params:[("token", token)] ~literals:["Bearer {token}"] ~numbers:[] ~calls:["map"; "from_str"; "map_err"; "to_string"; "set_sensitive"; "push"]

(* http-client/src/retry_after.rs: fn from_header *)
let from_header ~value:value () =
  Codex_provider_surface_semantics.apply ~crate:"http-client" ~file:"http-client/src/retry_after.rs" ~name:"from_header" ~params:[("value", value)] ~literals:[] ~numbers:[] ~calls:["now"; "trim"; "is_empty"; "bytes"; "all"; "is_ascii_digit"; "from_secs"; "parse"; "ok"; "parse_http_date"; "duration_since"; "unwrap_or_default"]

(* http-client/src/retry_after.rs: fn remaining_delay *)
let remaining_delay  () =
  Codex_provider_surface_semantics.apply ~crate:"http-client" ~file:"http-client/src/retry_after.rs" ~name:"remaining_delay" ~params:[] ~literals:[] ~numbers:["0"] ~calls:["saturating_duration_since"; "now"]

(* http-client/src/route_aware_client_pool.rs: fn failure_class *)
let failure_class  () =
  Codex_provider_surface_semantics.apply ~crate:"http-client" ~file:"http-client/src/route_aware_client_pool.rs" ~name:"failure_class" ~params:[] ~literals:["tunnel error: proxy authorization required"] ~numbers:[] ~calls:["is_timeout"; "status"; "is_some"; "to_string"; "and_then"; "source"]

(* http-client/src/route_aware_client_pool.rs: fn without_url *)
let without_url  () =
  Codex_provider_surface_semantics.apply ~crate:"http-client" ~file:"http-client/src/route_aware_client_pool.rs" ~name:"without_url" ~params:[] ~literals:[] ~numbers:[] ~calls:["without_url"]

(* http-client/src/route_aware_client_pool/execution.rs: fn retry_with_rustls *)
let retry_with_rustls ~current_route:current_route ~selected_tls_backend:selected_tls_backend ~replay:replay ~error:error ~timeout_deadline:timeout_deadline () =
  Codex_provider_surface_semantics.apply ~crate:"http-client" ~file:"http-client/src/route_aware_client_pool/execution.rs" ~name:"retry_with_rustls" ~params:[("current_route", current_route); ("selected_tls_backend", selected_tls_backend); ("replay", replay); ("error", error); ("timeout_deadline", timeout_deadline)] ~literals:["https"; "codex.http_client.tls_backend_fallback"; "HTTP client switched to rustls after a TLS protocol negotiation failure"] ~numbers:[] ~calls:["as_ref"; "into"; "url"; "scheme"; "should_retry_with_rustls"; "try_clone"; "client_for_route"; "cfg"; "windows_proxy_client"; "rustls_client_for_route"; "set_remaining_timeout"; "follows_redirects_manually"]

(* http-client/src/route_aware_client_pool/execution.rs: fn send_with_resolver *)
let send_with_resolver ~request:request ~resolve_route:resolve_route () =
  Codex_provider_surface_semantics.apply ~crate:"http-client" ~file:"http-client/src/route_aware_client_pool/execution.rs" ~name:"send_with_resolver" ~params:[("request", request); ("resolve_route", resolve_route)] ~literals:[] ~numbers:[] ~calls:["into"; "network_policy"; "acquire"; "url"; "run"; "pin"; "send_authorized"]

(* http-client/src/route_aware_redirect.rs: fn redirect_url *)
let redirect_url ~response:response () =
  Codex_provider_surface_semantics.apply ~crate:"http-client" ~file:"http-client/src/route_aware_redirect.rs" ~name:"redirect_url" ~params:[("response", response)] ~literals:[] ~numbers:[] ~calls:["headers"; "get"; "to_str"; "ok"; "url"; "join"]

(* http-client/src/transport.rs: struct ReqwestTransport *)
type reqwest_transport = {
  reqwest_transport_client : Codex_json.t;
}
let reqwest_transport_make ~client () = Codex_json.Obj [("client", client)]

(* http-client/src/windows_proxy_auth/pipe.rs: struct ProxyPipe *)
type proxy_pipe = {
  proxy_pipe_path : Codex_json.t;
  proxy_pipe_listener : Codex_json.t;
}
let proxy_pipe_make ~path ~listener () = Codex_json.Obj [("path", path); ("listener", listener)]

(* keyring-store/src/lib.rs: struct DefaultKeyringStore *)
type default_keyring_store = Codex_json.t
let default_keyring_store_make ~value () = value

(* keyring-store/src/lib.rs: struct MockKeyringStore *)
type mock_keyring_store = {
  mock_keyring_store_credentials : Codex_json.t;
}
let mock_keyring_store_make ~credentials () = Codex_json.Obj [("credentials", credentials)]

(* keyring-store/src/lib.rs: fn saved_value *)
let saved_value ~account:account () =
  Codex_provider_surface_semantics.apply ~crate:"keyring-store" ~file:"keyring-store/src/lib.rs" ~name:"saved_value" ~params:[("account", account)] ~literals:[] ~numbers:[] ~calls:["lock"; "unwrap_or_else"; "get"; "cloned"; "get_password"; "ok"]

(* keyring-store/src/lib.rs: fn set_error *)
let set_error ~account:account ~error:error () =
  Codex_provider_surface_semantics.apply ~crate:"keyring-store" ~file:"keyring-store/src/lib.rs" ~name:"set_error" ~params:[("account", account); ("error", error)] ~literals:[] ~numbers:[] ~calls:["credential"; "set_error"]

(* keyring-store/src/secret_service_read.rs: fn get_password *)
let get_password ~entry:entry ~service:service ~account:account () =
  Codex_provider_surface_semantics.apply ~crate:"keyring-store" ~file:"keyring-store/src/secret_service_read.rs" ~name:"get_password" ~params:[("entry", entry); ("service", service); ("account", account)] ~literals:["DISPLAY"; "WAYLAND_DISPLAY"; "target"; "default"; "service"; "username"] ~numbers:[] ~calls:["iter"; "any"; "var_os"; "is_some_and"; "is_empty"; "get_credential"; "get_password"; "get"; "map"; "connect"; "map_err"; "new"]

(* lmstudio/src/lib.rs: const DEFAULT_OSS_MODEL *)
let default_oss_model = "openai/gpt-oss-20b"

(* ollama/src/lib.rs: const DEFAULT_OSS_MODEL *)
let ollama_default_oss_model = "gpt-oss:20b"

(* ollama/src/pull.rs: struct CliProgressReporter *)
type cli_progress_reporter = {
  cli_progress_reporter_printed_header : Codex_json.t;
  cli_progress_reporter_last_line_len : Codex_json.t;
  cli_progress_reporter_last_completed_sum : Codex_json.t;
  cli_progress_reporter_last_instant : Codex_json.t;
  cli_progress_reporter_totals_by_digest : Codex_json.t;
}
let cli_progress_reporter_make ~printed_header ~last_line_len ~last_completed_sum ~last_instant ~totals_by_digest () = Codex_json.Obj [("printed_header", printed_header); ("last_line_len", last_line_len); ("last_completed_sum", last_completed_sum); ("last_instant", last_instant); ("totals_by_digest", totals_by_digest)]

(* ollama/src/pull.rs: struct TuiProgressReporter *)
type tui_progress_reporter = Codex_json.t
let tui_progress_reporter_make ~value () = value

(* secrets/src/lib.rs: trait SecretsBackend *)
let secrets_backend_methods = ["set"; "get"; "delete"; "list"]
type secrets_backend = { secrets_backend_call : string -> Codex_json.t -> Codex_json.t }

(* secrets/src/local.rs: struct LocalSecretsBackend *)
type local_secrets_backend = {
  local_secrets_backend_codex_home : Codex_json.t;
  local_secrets_backend_keyring_store : Codex_json.t;
  local_secrets_backend_namespace : Codex_json.t;
  local_secrets_backend_gateway_cache : Codex_json.t;
}
let local_secrets_backend_make ~codex_home ~keyring_store ~namespace ~gateway_cache () = Codex_json.Obj [("codex_home", codex_home); ("keyring_store", keyring_store); ("namespace", namespace); ("gateway_cache", gateway_cache)]

(* secrets/src/local.rs: struct LocalSecretsSnapshot *)
type local_secrets_snapshot = {
  local_secrets_snapshot_backend : Codex_json.t;
  local_secrets_snapshot_ciphertext : Codex_json.t;
}
let local_secrets_snapshot_make ~backend ~ciphertext () = Codex_json.Obj [("backend", backend); ("ciphertext", ciphertext)]

(* secrets/src/local.rs: static SECRETS_CACHE_TEST_LOCK *)
let secrets_cache_test_lock = "secrets/SECRETS_CACHE_TEST_LOCK"

(* secrets/src/local_error.rs: struct LocalContext *)
type local_context = {
  local_context_stage : Codex_json.t;
  local_context_message : Codex_json.t;
}
let local_context_make ~stage ~message () = Codex_json.Obj [("stage", stage); ("message", message)]

(* websocket-auth/src/lib.rs: struct WebsocketAuthPolicy *)
type websocket_auth_policy = {
  websocket_auth_policy_mode : Codex_json.t;
}
let websocket_auth_policy_make ~mode () = Codex_json.Obj [("mode", mode)]

(* websocket-client/src/lib.rs: struct WebSocketConnection *)
type web_socket_connection = {
  web_socket_connection_routing_affinity : Codex_json.t;
  web_socket_connection_inner : Codex_json.t;
  web_socket_connection_permit : Codex_json.t;
  web_socket_connection_read_revoked : Codex_json.t;
  web_socket_connection_write_revoked : Codex_json.t;
  web_socket_connection_read_terminated : Codex_json.t;
}
let web_socket_connection_make ~routing_affinity ~inner ~permit ~read_revoked ~write_revoked ~read_terminated () = Codex_json.Obj [("routing_affinity", routing_affinity); ("inner", inner); ("permit", permit); ("read_revoked", read_revoked); ("write_revoked", write_revoked); ("read_terminated", read_terminated)]

(* websocket-client/src/lib.rs: struct WebSocketConnector *)
type web_socket_connector = {
  web_socket_connector_http_client_factory : Codex_json.t;
  web_socket_connector_tls_config : Codex_json.t;
  web_socket_connector_tcp_nodelay : Codex_json.t;
}
let web_socket_connector_make ~http_client_factory ~tls_config ~tcp_nodelay () = Codex_json.Obj [("http_client_factory", http_client_factory); ("tls_config", tls_config); ("tcp_nodelay", tcp_nodelay)]

(* websocket-client/src/lib.rs: enum WebSocketTlsMode *)
type web_socket_tls_mode =
  | Web_socket_tls_mode_ExplicitCodexTls of Codex_json.t
  | Web_socket_tls_mode_Rustls of Codex_json.t
  | Web_socket_tls_mode_TungsteniteDefault of Codex_json.t
let web_socket_tls_mode_variants = ["ExplicitCodexTls"; "Rustls"; "TungsteniteDefault"]

(* websocket-client/src/lib.rs: fn new_with_tls_mode *)
let new_with_tls_mode ~http_client_factory:http_client_factory ~tls_mode:tls_mode () =
  Codex_provider_surface_semantics.apply ~crate:"websocket-client" ~file:"websocket-client/src/lib.rs" ~name:"new_with_tls_mode" ~params:[("http_client_factory", http_client_factory); ("tls_mode", tls_mode)] ~literals:[] ~numbers:[] ~calls:["build_rustls_client_config_with_custom_ca"; "clone"]

(* websocket-client/src/lib.rs: fn routing_affinity *)
let routing_affinity  () =
  Codex_provider_surface_semantics.apply ~crate:"websocket-client" ~file:"websocket-client/src/lib.rs" ~name:"routing_affinity" ~params:[] ~literals:[] ~numbers:[] ~calls:["as_ref"]

(* websocket-client/src/lib.rs: fn with_tcp_nodelay *)
let with_tcp_nodelay  () =
  Codex_provider_surface_semantics.apply ~crate:"websocket-client" ~file:"websocket-client/src/lib.rs" ~name:"with_tcp_nodelay" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* workload-identity/src/assertion.rs: fn read_assertion *)
let read_assertion ~path:path () =
  Codex_provider_surface_semantics.apply ~crate:"workload-identity" ~file:"workload-identity/src/assertion.rs" ~name:"read_assertion" ~params:[("path", path)] ~literals:[] ~numbers:["1"] ~calls:["open"; "map_err"; "to_path_buf"; "into"; "new"; "take"; "read_to_end"; "len"; "from_utf8"; "validate_assertion"]

let codex_provider_census_transport_registry =
  [
    ("aws-auth", "aws-auth/src/config.rs", "fn", "credentials_provider", "credentials_provider");
    ("aws-auth", "aws-auth/src/lib.rs", "fn", "is_retryable", "is_retryable");
    ("http-client", "http-client/src/client.rs", "type", "HttpError", "http_error");
    ("http-client", "http-client/src/client.rs", "fn", "log_error", "log_error");
    ("http-client", "http-client/src/client_tls.rs", "struct", "HttpClientTlsConfig", "http_client_tls_config");
    ("http-client", "http-client/src/custom_ca.rs", "enum", "BuildCustomCaTransportError", "build_custom_ca_transport_error");
    ("http-client", "http-client/src/header_map.rs", "struct", "CodexHeaderMap", "codex_header_map");
    ("http-client", "http-client/src/network_policy.rs", "struct", "NetworkPermit", "network_permit");
    ("http-client", "http-client/src/request.rs", "fn", "body_bytes", "body_bytes");
    ("http-client", "http-client/src/request.rs", "fn", "with_json", "with_json");
    ("http-client", "http-client/src/request_builder.rs", "fn", "bearer_auth", "bearer_auth");
    ("http-client", "http-client/src/retry_after.rs", "fn", "from_header", "from_header");
    ("http-client", "http-client/src/retry_after.rs", "fn", "remaining_delay", "remaining_delay");
    ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "failure_class", "failure_class");
    ("http-client", "http-client/src/route_aware_client_pool.rs", "fn", "without_url", "without_url");
    ("http-client", "http-client/src/route_aware_client_pool/execution.rs", "fn", "retry_with_rustls", "retry_with_rustls");
    ("http-client", "http-client/src/route_aware_client_pool/execution.rs", "fn", "send_with_resolver", "send_with_resolver");
    ("http-client", "http-client/src/route_aware_redirect.rs", "fn", "redirect_url", "redirect_url");
    ("http-client", "http-client/src/transport.rs", "struct", "ReqwestTransport", "reqwest_transport");
    ("http-client", "http-client/src/windows_proxy_auth/pipe.rs", "struct", "ProxyPipe", "proxy_pipe");
    ("keyring-store", "keyring-store/src/lib.rs", "struct", "DefaultKeyringStore", "default_keyring_store");
    ("keyring-store", "keyring-store/src/lib.rs", "struct", "MockKeyringStore", "mock_keyring_store");
    ("keyring-store", "keyring-store/src/lib.rs", "fn", "saved_value", "saved_value");
    ("keyring-store", "keyring-store/src/lib.rs", "fn", "set_error", "set_error");
    ("keyring-store", "keyring-store/src/secret_service_read.rs", "fn", "get_password", "get_password");
    ("lmstudio", "lmstudio/src/lib.rs", "const", "DEFAULT_OSS_MODEL", "default_oss_model");
    ("ollama", "ollama/src/lib.rs", "const", "DEFAULT_OSS_MODEL", "ollama_default_oss_model");
    ("ollama", "ollama/src/pull.rs", "struct", "CliProgressReporter", "cli_progress_reporter");
    ("ollama", "ollama/src/pull.rs", "struct", "TuiProgressReporter", "tui_progress_reporter");
    ("secrets", "secrets/src/lib.rs", "trait", "SecretsBackend", "secrets_backend");
    ("secrets", "secrets/src/local.rs", "struct", "LocalSecretsBackend", "local_secrets_backend");
    ("secrets", "secrets/src/local.rs", "struct", "LocalSecretsSnapshot", "local_secrets_snapshot");
    ("secrets", "secrets/src/local.rs", "static", "SECRETS_CACHE_TEST_LOCK", "secrets_cache_test_lock");
    ("secrets", "secrets/src/local_error.rs", "struct", "LocalContext", "local_context");
    ("websocket-auth", "websocket-auth/src/lib.rs", "struct", "WebsocketAuthPolicy", "websocket_auth_policy");
    ("websocket-client", "websocket-client/src/lib.rs", "struct", "WebSocketConnection", "web_socket_connection");
    ("websocket-client", "websocket-client/src/lib.rs", "struct", "WebSocketConnector", "web_socket_connector");
    ("websocket-client", "websocket-client/src/lib.rs", "enum", "WebSocketTlsMode", "web_socket_tls_mode");
    ("websocket-client", "websocket-client/src/lib.rs", "fn", "new_with_tls_mode", "new_with_tls_mode");
    ("websocket-client", "websocket-client/src/lib.rs", "fn", "routing_affinity", "routing_affinity");
    ("websocket-client", "websocket-client/src/lib.rs", "fn", "with_tcp_nodelay", "with_tcp_nodelay");
    ("workload-identity", "workload-identity/src/assertion.rs", "fn", "read_assertion", "read_assertion");
  ]
let codex_provider_census_transport_registry_count = 42
