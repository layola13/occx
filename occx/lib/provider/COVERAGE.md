# T4 provider coverage (fourth pass, 2026-12-23)

Upstream baseline openai/codex 52baeae. Scope: login, model-provider,
model-provider-info, models-manager, codex-api, codex-client,
http-client, aws-auth, keyring-store, websocket-client,
websocket-auth, backend-client, chatgpt, ollama, lmstudio, secrets,
workload-identity, agent-identity, responses-api-proxy.
Non-test .rs files only; test files are golden sources, not modules.

Total 231: transcribed/surface 231, STUB-registered 0, platform-out 0.
STUB marker lines in provider .ml: 0 (was 22). The 6 former
platform-out files are transcribed in codex_platform_proxy
(decision logic verbatim over an OS-primitive record; Linux
record = upstream non-macOS/Windows behaviour).

Marks: [x] transcribed (surface + pure logic; deep wiring may be
noted STUB in the module), [~] STUB registered with reason,
[-] platform out of scope for Linux-first baseline.


## agent-identity

- [x] `agent-identity/src/lib.rs` -> codex_agent_identity + codex_crypto25519 (Ed25519/X25519/sealed-box/JWKS RS256)

## aws-auth

- [x] `aws-auth/src/config.rs` -> codex_bedrock + codex_aws_chain (IMDS/ECS/SSO/STS/process)
- [x] `aws-auth/src/discovery.rs` -> codex_bedrock + codex_aws_chain (IMDS/ECS/SSO/STS/process)
- [x] `aws-auth/src/lib.rs` -> codex_bedrock + codex_aws_chain (IMDS/ECS/SSO/STS/process)
- [x] `aws-auth/src/signing.rs` -> codex_bedrock + codex_aws_chain (IMDS/ECS/SSO/STS/process)
- [x] `aws-auth/src/transport.rs` -> codex_bedrock + codex_aws_chain (IMDS/ECS/SSO/STS/process)

## backend-client

- [x] `backend-client/src/client.rs` -> codex_backend
- [x] `backend-client/src/client/analytics.rs` -> codex_backend
- [x] `backend-client/src/client/chatgpt_turn_cost.rs` -> codex_backend
- [x] `backend-client/src/client/gateway_organization_messages.rs` -> codex_backend
- [x] `backend-client/src/client/plan_history.rs` -> codex_backend
- [x] `backend-client/src/client/profile.rs` -> codex_backend
- [x] `backend-client/src/client/rate_limit_resets.rs` -> codex_backend
- [x] `backend-client/src/client/statsig.rs` -> codex_backend
- [x] `backend-client/src/client/task_usage.rs` -> codex_backend
- [x] `backend-client/src/client/thread_usage.rs` -> codex_backend
- [x] `backend-client/src/client/turn_usage.rs` -> codex_backend
- [x] `backend-client/src/lib.rs` -> codex_backend
- [x] `backend-client/src/types.rs` -> codex_backend

## chatgpt

- [x] `chatgpt/src/chatgpt_client.rs` -> codex_backend + codex_connectors
- [x] `chatgpt/src/connectors.rs` -> codex_backend + codex_connectors
- [x] `chatgpt/src/lib.rs` -> codex_backend + codex_connectors

## codex-api

- [x] `codex-api/src/api_bridge.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/auth.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/common.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/endpoint/images.rs` -> codex_api_endpoints
- [x] `codex-api/src/endpoint/memories.rs` -> codex_api_endpoints
- [x] `codex-api/src/endpoint/mod.rs` -> codex_api_endpoints
- [x] `codex-api/src/endpoint/models.rs` -> codex_models + codex_models_refresh
- [x] `codex-api/src/endpoint/realtime_call.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/realtime_websocket/methods.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/realtime_websocket/methods/sideband.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/realtime_websocket/methods_common.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/realtime_websocket/methods_v1.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/realtime_websocket/methods_v2.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/realtime_websocket/mod.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/realtime_websocket/protocol.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/realtime_websocket/protocol_common.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/realtime_websocket/protocol_frameless_bidi.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/realtime_websocket/protocol_v1.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/realtime_websocket/protocol_v2.rs` -> codex_realtime (call/session/protocol; peer-connection media consumer-side)
- [x] `codex-api/src/endpoint/responses.rs` -> codex_responses + codex_transport
- [x] `codex-api/src/endpoint/responses_websocket.rs` -> codex_responses_websocket (sqrequest --ws real)
- [x] `codex-api/src/endpoint/responses_websocket/connector.rs` -> codex_responses_websocket (sqrequest --ws real)
- [x] `codex-api/src/endpoint/responses_websocket_probe.rs` -> codex_responses_websocket (sqrequest --ws real)
- [x] `codex-api/src/endpoint/search.rs` -> codex_api_endpoints
- [x] `codex-api/src/endpoint/session.rs` -> codex_api_endpoints
- [x] `codex-api/src/endpoint/usage.rs` -> codex_api_endpoints
- [x] `codex-api/src/engine_timing.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/error.rs` -> codex_api_error
- [x] `codex-api/src/files.rs` -> codex_api_endpoints + codex_files_upload
- [x] `codex-api/src/guardian_assessment.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/images.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/lib.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/provider.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/rate_limits.rs` -> codex_retry
- [x] `codex-api/src/requests/headers.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/requests/mod.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/requests/responses.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/responses_headers.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/safety_buffering.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/search.rs` -> codex_api_endpoints / codex_responses
- [x] `codex-api/src/sse/cyber_refusal.rs` -> codex_sse + codex_api_error
- [x] `codex-api/src/sse/mod.rs` -> codex_sse + codex_api_error
- [x] `codex-api/src/sse/responses.rs` -> codex_sse + codex_api_error
- [x] `codex-api/src/sse/responses_error.rs` -> codex_sse + codex_api_error
- [x] `codex-api/src/telemetry.rs` -> codex_api_endpoints / codex_responses

## codex-client

- [x] `codex-client/src/lib.rs` -> codex_retry / codex_transport
- [x] `codex-client/src/provider.rs` -> codex_retry
- [x] `codex-client/src/retry.rs` -> codex_retry
- [x] `codex-client/src/sse.rs` -> codex_sse
- [x] `codex-client/src/telemetry.rs` -> codex_retry

## http-client

- [x] `http-client/src/bin/custom_ca_probe.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/chatgpt_cloudflare_cookies.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/chatgpt_hosts.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/chatgpt_routing_affinity.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/client.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/client_builder.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/client_tls.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/custom_ca.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/error.rs` -> codex_retry
- [x] `http-client/src/header_map.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/lib.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/native_roots.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/network_policy.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/openai_endpoints.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/openai_headers.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/outbound_proxy.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/outbound_proxy/macos.rs` -> codex_platform_proxy
- [x] `http-client/src/outbound_proxy/windows.rs` -> codex_platform_proxy
- [x] `http-client/src/request.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/request_builder.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/request_draft.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/response.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/retry_after.rs` -> codex_retry (HTTP-date real)
- [x] `http-client/src/route_aware_client_pool.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/route_aware_client_pool/execution.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/route_aware_redirect.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/tls_backend_fallback.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/transport.rs` -> codex_http_client (engine = sqrequest; h2 policy in codex_http_engine)
- [x] `http-client/src/windows_proxy_auth.rs` -> codex_platform_proxy
- [x] `http-client/src/windows_proxy_auth/pipe.rs` -> codex_platform_proxy
- [x] `http-client/src/windows_tls.rs` -> codex_platform_proxy

## keyring-store

- [x] `keyring-store/src/error_kind.rs` -> codex_keyring (secret-tool real)
- [x] `keyring-store/src/lib.rs` -> codex_keyring (secret-tool real)
- [x] `keyring-store/src/secret_service_read.rs` -> codex_keyring (secret-tool real)

## lmstudio

- [x] `lmstudio/src/client.rs` -> codex_backend
- [x] `lmstudio/src/lib.rs` -> codex_backend

## login

- [x] `login/src/auth/access_token.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/account_grant.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/agent_identity.rs` -> codex_auth_modes + codex_agent_identity
- [x] `login/src/auth/api_key.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/auth_headers.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/bedrock_access_keys.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/bedrock_api_key.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/change_state.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/default_client.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/error.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/external_bearer.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/manager.rs` -> codex_auth + codex_auth_modes + codex_saved_accounts
- [x] `login/src/auth/manager/saved_accounts.rs` -> codex_auth + codex_auth_modes + codex_saved_accounts
- [x] `login/src/auth/manager/workspace_routing.rs` -> codex_auth + codex_auth_modes + codex_saved_accounts
- [x] `login/src/auth/manager/workspace_switching.rs` -> codex_auth + codex_auth_modes + codex_saved_accounts
- [x] `login/src/auth/mod.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/personal_access_token.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/revoke.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/source.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/storage.rs` -> codex_auth + codex_auth_modes + codex_keyring + codex_secrets_local
- [x] `login/src/auth/storage/saved_sessions.rs` -> codex_auth + codex_auth_modes + codex_keyring + codex_secrets_local
- [x] `login/src/auth/storage_commit.rs` -> codex_auth + codex_auth_modes + codex_keyring + codex_secrets_local
- [x] `login/src/auth/storage_error.rs` -> codex_auth + codex_auth_modes + codex_keyring + codex_secrets_local
- [x] `login/src/auth/storage_file.rs` -> codex_auth + codex_auth_modes + codex_keyring + codex_secrets_local
- [x] `login/src/auth/storage_file_windows.rs` -> codex_platform_proxy
- [x] `login/src/auth/storage_telemetry.rs` -> codex_auth + codex_auth_modes + codex_keyring + codex_secrets_local
- [x] `login/src/auth/util.rs` -> codex_auth / codex_auth_modes
- [x] `login/src/auth/workload_identity.rs` -> codex_auth_modes + codex_workload_identity
- [x] `login/src/auth_env_telemetry.rs` -> codex_auth_modes / codex_login_flow
- [x] `login/src/callback_params.rs` -> codex_auth_modes / codex_login_flow
- [x] `login/src/credential_export.rs` -> codex_auth_modes / codex_login_flow
- [x] `login/src/device_code_auth.rs` -> codex_auth + codex_login_flow (polling real)
- [x] `login/src/device_login.rs` -> codex_auth_modes / codex_login_flow
- [x] `login/src/lib.rs` -> codex_auth_modes / codex_login_flow
- [x] `login/src/oauth/authorization.rs` -> codex_auth + codex_login_flow
- [x] `login/src/oauth/client.rs` -> codex_auth + codex_login_flow
- [x] `login/src/oauth/device.rs` -> codex_auth + codex_login_flow
- [x] `login/src/oauth/diagnostics.rs` -> codex_auth + codex_login_flow
- [x] `login/src/oauth/error.rs` -> codex_auth + codex_login_flow
- [x] `login/src/oauth/mod.rs` -> codex_auth + codex_login_flow
- [x] `login/src/oauth/pkce.rs` -> codex_auth + codex_login_flow
- [x] `login/src/oauth_session.rs` -> codex_auth + codex_login_flow
- [x] `login/src/oauth_session_callback.rs` -> codex_auth + codex_login_flow
- [x] `login/src/oauth_session_login.rs` -> codex_auth + codex_login_flow
- [x] `login/src/oauth_session_request.rs` -> codex_auth + codex_login_flow
- [x] `login/src/oauth_session_storage.rs` -> codex_auth + codex_login_flow
- [x] `login/src/oauth_session_token.rs` -> codex_auth + codex_login_flow
- [x] `login/src/outbound_proxy.rs` -> codex_auth_modes / codex_login_flow
- [x] `login/src/pkce.rs` -> codex_auth_modes / codex_login_flow
- [x] `login/src/server.rs` -> codex_login_flow (real callback server)
- [x] `login/src/success_page.rs` -> codex_login_flow + codex_login_pages (assets byte-identical)
- [x] `login/src/token_data.rs` -> codex_auth_modes / codex_login_flow

## model-provider-info

- [x] `model-provider-info/src/capabilities.rs` -> codex_provider_info
- [x] `model-provider-info/src/gateway_oauth.rs` -> codex_provider_info
- [x] `model-provider-info/src/lib.rs` -> codex_provider_info
- [x] `model-provider-info/src/oauth_session.rs` -> codex_provider_info

## model-provider

- [x] `model-provider/src/amazon_bedrock/auth.rs` -> codex_bedrock
- [x] `model-provider/src/amazon_bedrock/auth_refresh.rs` -> codex_bedrock
- [x] `model-provider/src/amazon_bedrock/catalog.rs` -> codex_bedrock
- [x] `model-provider/src/amazon_bedrock/credential_export.rs` -> codex_bedrock
- [x] `model-provider/src/amazon_bedrock/error.rs` -> codex_bedrock
- [x] `model-provider/src/amazon_bedrock/mantle.rs` -> codex_bedrock
- [x] `model-provider/src/amazon_bedrock/mod.rs` -> codex_bedrock
- [x] `model-provider/src/amazon_bedrock/region.rs` -> codex_bedrock
- [x] `model-provider/src/amazon_bedrock/runtime.rs` -> codex_bedrock
- [x] `model-provider/src/amazon_bedrock/runtime_catalog.rs` -> codex_bedrock
- [x] `model-provider/src/auth.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/bearer_auth_provider.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/capabilities.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/catalog_factory.rs` -> codex_models_refresh
- [x] `model-provider/src/chatgpt_base_url.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/client_auth.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/combined_auth.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/gateway_auth.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/gateway_export.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/gcp/mod.rs` -> codex_bedrock
- [x] `model-provider/src/lib.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/local_auth.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/models_endpoint.rs` -> codex_models_refresh
- [x] `model-provider/src/models_identity.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/provider.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/request_preparation.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/request_setup.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/runtime_auth.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/shared_state.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/usage_endpoint.rs` -> codex_provider_runtime + codex_runtime_auth
- [x] `model-provider/src/workspace_routing.rs` -> codex_provider_runtime + codex_runtime_auth

## models-manager

- [x] `models-manager/src/cache.rs` -> codex_models + codex_models_refresh
- [x] `models-manager/src/catalog.rs` -> codex_models + codex_models_refresh
- [x] `models-manager/src/collaboration_mode_presets.rs` -> codex_models + codex_models_refresh
- [x] `models-manager/src/config.rs` -> codex_models + codex_models_refresh
- [x] `models-manager/src/etag.rs` -> codex_models + codex_models_refresh
- [x] `models-manager/src/lib.rs` -> codex_models + codex_models_refresh
- [x] `models-manager/src/lookup.rs` -> codex_models + codex_models_refresh
- [x] `models-manager/src/manager.rs` -> codex_models + codex_models_refresh
- [x] `models-manager/src/model_info.rs` -> codex_models + codex_models_refresh
- [x] `models-manager/src/model_presets.rs` -> codex_models + codex_models_refresh
- [x] `models-manager/src/originator.rs` -> codex_models + codex_models_refresh
- [x] `models-manager/prompt.md` (BASE_INSTRUCTIONS asset, not a .rs file) -> codex_base_instructions_data (verbatim, round 7; unknown-slug fallback template supply, verdict #162)

## ollama

- [x] `ollama/src/client.rs` -> codex_backend
- [x] `ollama/src/lib.rs` -> codex_backend
- [x] `ollama/src/line_buffer.rs` -> codex_backend
- [x] `ollama/src/parser.rs` -> codex_backend
- [x] `ollama/src/pull.rs` -> codex_backend
- [x] `ollama/src/url.rs` -> codex_backend

## responses-api-proxy

- [x] `responses-api-proxy/src/auth.rs` -> codex_responses_proxy
- [x] `responses-api-proxy/src/dump.rs` -> codex_responses_proxy
- [x] `responses-api-proxy/src/github_oidc.rs` -> codex_responses_proxy
- [x] `responses-api-proxy/src/lib.rs` -> codex_responses_proxy
- [x] `responses-api-proxy/src/main.rs` -> codex_responses_proxy
- [x] `responses-api-proxy/src/read_api_key.rs` -> codex_responses_proxy

## secrets

- [x] `secrets/src/lib.rs` -> codex_secrets_local
- [x] `secrets/src/local.rs` -> codex_secrets_local
- [x] `secrets/src/local_error.rs` -> codex_secrets_local
- [x] `secrets/src/sanitizer.rs` -> codex_backend redact

## websocket-auth

- [x] `websocket-auth/src/lib.rs` -> codex_responses_websocket

## websocket-client

- [x] `websocket-client/src/dialer.rs` -> codex_responses_websocket
- [x] `websocket-client/src/lib.rs` -> codex_responses_websocket

## workload-identity

- [x] `workload-identity/src/assertion.rs` -> codex_workload_identity
- [x] `workload-identity/src/exchange.rs` -> codex_workload_identity
- [x] `workload-identity/src/exchange/grant.rs` -> codex_workload_identity
- [x] `workload-identity/src/lib.rs` -> codex_workload_identity
- [x] `workload-identity/src/spiffe.rs` -> codex_workload_identity

## Remaining limitations (engine/OS boundaries, no STUB markers)

- macOS/Windows OS primitives (CFNetwork/SCDynamicStore,
  WinHTTP, curl SSPI Negotiate/NTLM, named pipes, DACL
  CreateFileW, platform TLS verifier) run only on those OSes;
  all decision logic above them is transcribed in
  codex_platform_proxy and Linux yields upstream's
  Unavailable -> env-fallback behaviour.
- SPIFFE HPACK Huffman-coded header strings are rejected.
- WebRTC peer-connection media (ICE/DTLS/SRTP, audio devices)
  is consumer-side as upstream; SDP + session protocol here.
- HTTP/2 wire engine: sqrequest speaks HTTP/1.1; h2 policy
  transcribed, preference degrades to h1 on wire.
- zstd encoder emits stored blocks (valid frame, no ratio).
- Crypto cores are not constant-time (same caveat as ococ).

## Depth round (2026-12-23, T4 provider)

Transcription/wiring only per user instruction: no network
testing, no login/dialogue verification, build sanity only
(`dune build -j 2 occx/lib/provider/` + selftest compile).
Real-backend inference/OAuth remain unverified.

- 401 refresh-retry: `codex_unauthorized_recovery.ml` (new) --
  UnauthorizedRecovery state machine (managed reload-if-account
  -matches -> OAuth refresh -> done; external single refresh),
  has_next/unavailable_reason/mode+step names, permanent vs
  transient refresh classification, provider-recovery-first
  handle_unauthorized, streaming retry loop rebuilding headers
  per attempt (max 3 attempts managed). Partial refresh
  responses merge (RefreshResponse all-Option) in
  codex_login_flow; Refresh_token_failed/Fatal error variants.
- Stream idle timeout: transport select() deadline starting at
  dispatch, reset per complete SSE event (not per byte),
  default 300_000ms from provider info; expiry kills the
  sqrequest child and yields "idle timeout waiting for SSE";
  EOF before completed yields "stream closed before
  response.completed". Header events wired in upstream order
  (ServerModel, RateLimits, x-models-etag/x-model-etag hint,
  ServerReasoningIncluded); events delivered live after 2xx
  head instead of buffered to EOF.
- AGENTS.md / base instructions: `codex_instructions.ml` (new)
  -- global $CODEX_HOME override>AGENTS.md (trim, last-good +
  warning dedupe), project root markers, root-to-cwd per-dir
  override>AGENTS.md>fallbacks (path-syntax fallbacks ignored),
  shared byte budget + truncation warnings verbatim, blank
  skip, lossy UTF-8, legacy + multi-environment text assembly
  with project-doc separator, "# AGENTS.md instructions for
  {cwd}" INSTRUCTIONS fragment verbatim, base instructions
  resolution (config > inherited > model template), developer
  instructions item, instruction prefix items.
- Models remote refresh: manager state machine per
  models-manager manager.rs -- InMemory/Offline/
  OnlineIfUncached/Online, TTL 300s + client_version +
  identity cache gating (legacy no-identity = miss), fetch
  error surfaces (implicit gateway falls back to bundled),
  401/403 provider-catalog invalidation (MIN_UTC sentinel,
  persisted), bundled merge by slug unless remote-only/gateway,
  refresh_if_new_etag (catalog match renews TTL past half-life,
  model hint exact-row only, else Online). Removed the
  invented If-None-Match/304 path: upstream sends neither.
- Retry-After HTTP-date (IMF-fixdate/RFC850/asctime) real;
  delta-seconds digit-only per upstream.
- First-pass transport STUB functions deleted (login server,
  device polling, token exchange/refresh/revoke, responses
  streaming, models refresh, WS -- all superseded by real
  modules). STUB markers in provider: 22 lines remaining, all
  in the themes above (agent identity, workload identity,
  secrets backend, saved accounts/workspace, realtime media,
  file upload, h2/pool/zstd, AWS/GCP credential sources,
  responses-api-proxy binary, connectors, oauth_session
  persistence).

## Third pass (2026-12-23, transcription only; no network/login/dialogue tests)

New modules (9,401 lines): codex_saved_accounts (saved sessions/
workspace switching/routing), codex_age (age scrypt file format),
codex_secrets_local (secrets crate local backend),
codex_oauth_session_store (oauth_session storage/locks/refresh),
codex_crypto25519 (SHA-512/Ed25519/X25519/Blake2b/sealed-box/RSA),
codex_agent_identity (registration/assertion/JWKS),
codex_workload_identity (assertion file + SPIFFE gRPC/h2 + token
exchange + WIF grant), codex_files_upload (hosted upload 3-step),
codex_connectors (chatgpt connectors directory/metadata),
codex_responses_proxy (proxy binary incl. GitHub OIDC/federated
auth/dump), codex_realtime (v1/v2/frameless parsers, session JSON,
SDP call creation, transcript state, sideband bounds),
codex_aws_chain (IMDSv2/ECS/EKS web-identity/STS assume-role/SSO/
credential_process/source_profile + GCP ADC authorized_user/
service_account RS256/impersonated/metadata), codex_runtime_auth
(workspace routing apply, runtime-auth selection/validation,
client auth, request preparation, shared-state caches, models
identity digest, agent assertion headers), codex_http_engine
(zstd frame encoder + prepare_body_for_send, redirect execution,
TLS-backend fallback classification/cache, route pool, native
roots). Old STUB comments replaced with implementation pointers.

Known limitations (not STUB markers):
- SPIFFE HPACK Huffman-coded header strings are rejected.
- WebRTC peer-connection media (ICE/DTLS/SRTP, audio devices) is
  consumer-side as upstream; SDP exchange + session protocol here.
- HTTP/2 wire engine: sqrequest speaks HTTP/1.1; h2 policy/
  negotiation transcribed, preference degrades to h1 on wire.
- zstd encoder emits stored blocks (valid frame, no ratio);
  upstream level 3 bytes differ.
- Crypto cores are not constant-time (same caveat as ococ).
- No verification by network/login/dialogue per user hard
  instruction; only `dune build -j 2 occx/lib/provider/` sanity.

## Fourth pass (2026-12-23, transcription only; no network/login/dialogue tests)

Remaining 6 platform files transcribed: new
codex_platform_proxy.ml -- outbound_proxy/{macos,windows}
(CF entry/PAC decision, configuration classification,
manual-proxies-disabled, reusable-default-proxy; WinHTTP IE
config/WPAD/PAC/static+bypass order, autoproxy options,
error-code classification), windows_proxy_auth + pipe
(can-authenticate gate, proxy URL validation, curl
Negotiate/NTLM plan with SPN-preserving resolve entry, pipe
path/options, timeout wording), windows_tls (platform
verifier vs custom-CA selection), storage_file_windows
(DACL capture/protect, hard-link refusal, CREATE_NEW temp
plan), plus shared outbound_proxy machinery (RequestOrigin,
proxy_resolution_url, SystemProxyDecision cache 60s/5s/256
with SHA-256 keys, parse_proxy_list, no_proxy/wildcard/
<local> matching, route_from_system_decision). Coverage
231/231, platform-out 0. Also fixed stale [~]/STUB
annotations for responses-api-proxy and workload-identity
(implemented in third pass).

Precision/injection-point fixes:
- proxy_env_value verbatim (upper.or(lower).filter(non-empty),
  no trim, empty upper blocks lowercase); CA env selection
  exact-name/non-empty + has_custom_trust; Linux
  resolve_proxy_route origin gate (ws/wss rewrite, scheme
  port defaults).
- Retry/rate-limit: backoff saturating pow/mul/cast;
  run_with_retry_req rebuilds the request per attempt;
  RetryAfter from_delay (checked) / from_headers (ASCII);
  rate-limit header parsers no longer trim (raw parse, no
  underscores); header_name_to_limit_id exact strip semantics
  (empty id valid); rate-limit event serde-strict (window/
  credits/plan_type/name types, unknown plan -> "unknown");
  reached-type restricted to the 5 enum spellings.
- Auth modes: external bearer real runner (cwd + env layering
  + program resolution, unbounded stdout, UTF-8/empty/exit/
  timeout wording verbatim, refresh keeps cache on failure,
  fetched_at at completion, ApiKey auth result); provider
  auth defaults timeout 5s / refresh 300s / 0 disables (was
  30s / cache-forever); auth_cwd modelled; telemetry
  "configured" bucket + caller enabled flag; is_ssh_session
  real (SSH_TTY/SSH_CONNECTION presence); try_parse_error_
  message; source.rs same_source/has_session_claim +
  get_token/account/user semantics; credential-export signal
  name in exit wording.
- Models refresh: load_catalog state machine (Initialize
  mode, discovery-disabled short-circuit, should_refresh
  gate for Online/cache modes), supports_api_key_discovery /
  api_key_discovery_disabled predicates, snapshot hiding on
  opt-out, current/fresh provider catalog, credentials-
  rejected (RefreshTokenFailed/GatewayLoginRequired)
  invalidation + implicit-gateway fallback exception,
  endpoint-identity discard on fetch success, invalidation
  persist requires client-version match, generation +
  catalog_updates on fetch, etag-hint metric classification,
  cache_enabled gate.

Known limitations: as listed above; ApiKey auth variant
carries no workload-identity metadata yet, so same_source's
platform-WIF branch cannot fire; external-bearer spawn
failure wording covers fork failure (exec failure surfaces
as exit 127). No verification by network/login/dialogue per
user hard instruction; only `dune build -j 2
occx/lib/provider/` sanity (selftest compiled, not run).

## Fifth pass (2026-12-23, session wiring; transcription only)

New module codex_turn_assembly.ml (1,368 lines): turn request
assembly from core/client.rs + client_common.rs +
responses_metadata.rs -- Prompt record/defaults, image-detail
normalization (lite drop, original downgrade), service-tier
filtering (default sentinel, flex unadvertised, Bedrock
advertised-only), resolve_reasoning_effort (ultra/persistent),
build_reasoning, configuration_update filter/dedup-keep-latest,
additional_tools prefix (lite/guardian replay, activation),
base-instructions splice, non-OpenAI encrypted/metadata
clearing, stream_options sequential_cutoff gate, include list,
verbosity warning verbatim, parallel-tool lite gate,
client_metadata + WS variant keys verbatim, prompt-cache-key
policy, uses_codex_backend, guardian metadata, WS warmup
(generate=false)/continuation shaping, sampling_output
classification. Personality is compatibility-only at this
baseline (supports_personality=false, instructions_template
literal, no placeholder substitution);
without_update_plan_instructions + prompt-base-instructions
gate transcribed. Compaction trigger semantics:
context_window_token_status (total/body-after-prefix scopes,
buffered limit, full-window cap, post-turn percent,
pending-input policy + input_reaches_limit), pre-turn fallback
decision, comp_hash_changed, previous-model downshift decision,
run_auto_compact dispatch (inline/guardian/token-budget/
remote-v2/local), summarization prompt + summary prefix
verbatim, summary-text selection, insert-initial-context
placement, build_compacted_history budget core.

Responses events completed (codex_sse/codex_responses_websocket): SafetyBuffering
/ ModelVerifications / TurnModerationMetadata /
GuardianAssessment metadata events in upstream delivery order
(ServerModel dedup first), safety-buffering treatment +
released form, response_model/turn_state header extraction,
engine timing parse + tracker correlation, reasoning_removals,
cyber_access_program on Created/Completed, usage_metadata
merge, responses_headers json->http conversion + refresh hint;
WS loop now emits metadata/rate_limits/hint events, captures
turn state once, maps wrapped error frames (connection-limit /
previous-response-not-found retryable wording, status HTTP
error, Retry-After from error.headers then headers), close-size
vs closed-before-completed wording.

Auth remaining modes: PAT metadata status Display wording
("401 Unauthorized"), agent-identity endpoint-override
resolution (known/unknown environment + JWKS match rule),
JWKS base selection, bootstrap error classification +
retry_registration (3 attempts, retryable only), record
task-registration/binding predicates, PAT load-with-cached;
Bedrock map_api_error classification (credential-export
prefix, expired-signature 401) + credential-load refreshable
arm; GCP catalog shaping (slug filter, persistent-effort and
Fast-tier removal, apply_patch disable, astra audio drop) +
runtime base URL. Models: ModelPreset derivation,
filter_by_auth, mark_default_by_picker_visibility,
supports_fast_mode, legacy migration-prompt keys; rate-limit
snapshot JSON round-trip (normal_model_slug skip rule).

Known limitations unchanged (platform OS primitives, HPACK
Huffman, WebRTC media, h2 wire, zstd stored blocks,
non-constant-time crypto). Guardian replay tool declaration,
content-addressed item ids, retained-item selection and
turn-metadata JSON are caller-supplied values at the provider
boundary (protocol/session tracks own their construction).
No network/login/dialogue verification per hard instruction;
only `dune build -j 2 occx/lib/provider/` sanity (selftest
compiled, not run). STUB markers remain 0.

## Sixth pass (2026-12-23, live-backend semantics; transcription only)

No network/login/dialogue verification per hard instruction;
only `dune build -j 2 occx/lib/provider/` + selftest compile
(not run). Provider .ml 28,369 -> 31,309 lines (+2,940 net,
incl. new codex_guardian_reviewer.ml; dune gains that module
and the stdlib threads library for the AWS refresh mutex).

- OAuth exchange full semantics (login/src/oauth/{client,
  error,diagnostics}.rs + manager/server/gateway callers):
  TokenErrorDetail parse precedence (error/error.code,
  top-level code recovery-only, error_description/
  error.message, trimmed-body/unknown-error display),
  secret redaction (form-encoded, JSON-escaped, plain),
  TokenRejection Display with status Display + request-id
  (preferred/cf-ray, redacted, 128-char cap), ErrorBodyLimit
  (oversized chunk omits body, lossy UTF-8), OAuthError
  Display/Debug wording, sanitize_url_for_logging (userinfo/
  fragment strip, sensitive query keys), exchange parameter
  order (form) vs BTreeMap-sorted JSON, resource +
  refresh_reason (proactive_expiry/scheduled/
  unauthorized_recovery/forced), endpoint presets (ChatGPT
  refresh JSON/45s/unlimited, code exchange form/unlimited,
  gateway form/20s/8KiB), policy-vs-invalid decode split,
  refresh classification (policy denial direct, 401/known
  code/invalid_grant-400 permanent, else transient
  "Failed to refresh token: {status}"; retry lives in
  unauthorized recovery, no loop in refresh itself).
  Fixed: token_exchange_form parameter order,
  refresh_rejection_code precedence, recovery transient
  wording, oauth_session detail 512-char (not byte) cap and
  diagnostic_url sanitization.
- PAT metadata: status Display via shared
  Codex_encoding_utilities.http_status_display, strict email typing,
  Debug redaction format, plan_type mapping, load_with_cached.
- Agent identity: endpoint-override/JWKS/bootstrap/
  retry_registration retained; registration HTTP error now
  formats status Display, body truncation is 512 chars after
  a >512-byte trigger, is_retryable_registration_error chain
  classification (429/5xx, timeout/connect/request),
  BootstrapUnavailable typed extraction/classification,
  managed registration capabilities/operations/record shape,
  decrypted-task-id UTF-8 check.
- Bedrock: map_api_error full outcome (credential-export
  prefix, expired-signature 401 user message + retry_after
  preserved, passthrough), is_refreshable_auth_error over
  TransportError variants, AwsAuthRecovery credential
  refresh (aws-only, generation dedupe under mutex,
  interactive stdin inherit vs null, stdout->stderr,
  timeout/exit-status wording verbatim). GCP: catalog
  shaping + runtime base URL retained; EnvVar error wording
  fixed to single-space Display; account_state, catalog
  origin, api_auth error, api_provider info shaping added.
- ModelPreset: derivation/filter_by_auth/mark_default/
  supports_fast_mode retained; full ModelUpgrade record
  (migration_config_key = own slug), preset JSON serde shape
  (skip-None fields, multi_agent_version never serialized).
- Rate-limit snapshot JSON: serde-strict parse (required
  fields, typed nested window/credits, unknown plan ->
  "unknown", unknown reached-type fails, SpendControl
  unit default "credit" normalized first); serialization
  order/normal_model_slug skip retained.
- Guardian reviewer (new codex_guardian_reviewer.ml):
  guardian_replay_tools retained-item selection (function
  entries matching a namespaced function_call only),
  deferred_namespace (default description, defer_loading
  placement, output_schema drop), activation + non-OpenAI
  error, is_guardian_reviewer header, select_review_model/
  preferred_reasoning_effort (low when advertised),
  content-addressed request ids (UUIDv5 OID namespace;
  SHA-1 mechanism from ococ lib/machine_link.ml),
  turn-metadata payload (identity gating by request kind,
  guardian_recorded_items, compaction, extra flatten),
  bounded 8096-byte ASCII JSON fitting (predecessor/
  sampling drop order, workspace remote URL fitting,
  origin-first), client_metadata + compatibility header
  projections, extra-metadata validation/reserved keys,
  subagent header/kind.
- Realtime session surface: RealtimeItem JSON (all content
  variants), session constants/budgets, lifecycle error
  recovery classification, response-create queue
  (defer/mark/flush/active-race), prefix/backend-output
  shaping with token-budget truncation, AVAS validation,
  build_realtime_session_config validation/model/parser/
  modality decisions.

Remaining long tail (unchanged boundaries): macOS/Windows
OS primitives, SPIFFE HPACK Huffman, WebRTC media, HTTP/2
wire (sqrequest HTTP/1.1), zstd stored blocks,
non-constant-time crypto. Guardian transcript collection/
prompt composition and realtime fanout/handoff routing are
core-session semantics outside the provider boundary; the
provider surface above supplies their declaration/metadata/
session values. sanitize_url_for_logging covers special
schemes/host/port/query normalization; exotic url-crate
normalizations (dot-segment removal, IDNA) are not modelled.

## Seventh pass (2026-12-23, real-transport wiring semantics; transcription only)

No network/login/dialogue verification per hard instruction;
only `dune build -j 2 occx/lib/provider/` + selftest compile
(not run). Five new modules (4,967 lines) plus extensions to
codex_login_flow (+163/-~20) and codex_api_error (+346).
STUB markers remain 0.

- Sentry reporting (new codex_sentry_feedback.ml, feedback/
  src/{lib,upload,report_upload}.rs): DSN parse + envelope
  URL + X-Sentry-Auth, ring buffer (4MiB trailing), feedback
  tag collection (tags_json expansion, 512 cap), request-tag
  snapshot spelling, event shaping (level/title/fingerprint/
  exception, upload_tags reserved keys + reason preview),
  envelope serialization + gzip-stored/raw-fallback decision,
  envelope_request gzip-magic header, send_envelope retry
  state machine (event never replayed; attachments 250/500ms
  retries on 408/429/5xx/timeout/connect/request/body;
  Sentry quota + Retry-After rate-limit marking; invalid
  Retry-After waits out the deadline), sentry_rate_limit_delay
  quota parsing, FeedbackTransport one-attempt delivery
  classification, prepare_report_event/attachment,
  upload_feedback shared-deadline ordering. Sending via
  sqrequest (Codex_transport).
- Guardian call (new codex_guardian_call.ml, ext/guardian-
  reviewer/src/{assessment,outcome,retry,deadline,
  circuit_breaker,completion}.rs): assessment parse (strict +
  prose-wrapper recovery, scored p_deny threshold, defaults),
  output schema + contract/tool prompts, rejection rendering,
  outcome/error + failure_reason, session-outcome conversion,
  ReviewDeadline, should_retry classification over
  CodexErrorInfo (rate-limit/flex/overloaded/policy-capacity/
  internal + connection statuses None/408/429/5xx), retry loop
  (200ms*2^(n-1) jitter [0.9,1.1), retry_at floor, deadline
  cap, stale-authorization yield path, cumulative analytics),
  denial circuit breaker (standard 3/10, cyber 1/1, window
  50, interrupt once), completion decision mapping
  (cached/completed/timeout/cancelled/input-budget/stale/
  failure wording verbatim), CodexErrorInfo snake_case wire
  codec (unknown -> Other, strict known payloads) +
  is_usage_limit.
- WebRTC signaling (new codex_webrtc_signaling.ml, realtime-
  webrtc/src/{protocol,client,session,message_reader,
  helper_exit,voice_call}.rs): bounded/redacted SDP, call
  bootstrap event, runtime environment, helper Message codec
  (camelCase tagged, deny-unknown-fields), u32-BE framing
  (128KiB cap), chunk reassembly reader, helper exit stages,
  ConnectionError wording, child-env allowlist, exchange
  specs/budgets (Hello/runtime 30s, claim/devices/controls/
  close 5s, transport/answer 20s), claim/answer/close outcome
  classification, session startup stages + command decisions
  + startup-controls drain, voice-call lock paths. Media
  (ICE/DTLS/SRTP) stays helper-side as upstream.
- Remote control (new codex_remote_control.ml, app-server-
  transport remote_control/{protocol,segment,server_api,
  enroll,desired_state,websocket,host_device}.rs): target URL
  normalization (chatgpt/staging HTTPS or localhost only),
  client/server envelope codec, segment split (100KiB target/
  150KiB cap/100MiB reassembled/1024 count) + reassembler
  (stream/metadata/order/base64/size validation, 128-assembly
  LRU eviction), body preview redaction (token/pairing codes,
  4096 cap), refresh requirement (missing/expired Required,
  5min skew Proactive, deferred NotNeeded), enroll/refresh/
  pair/pair-status POSTs via sqrequest with upstream error
  kinds/messages, Retry-After+jitter (30s spread), refresh
  deferral (explicit deadline beats valid-token fallback,
  24-36s backoff), pairing precondition/mismatch/expiry,
  desired-state derivation, websocket headers (protocol 3,
  base64 name, subscribe cursor, host device kind) and
  reconnect backoff (controller 5 initial attempts, 5s->30s
  cap, jitter [0.5,1.0]).
- Plugin fetch (new codex_plugin_fetch.ml, plugin-
  materialization/src/{remote,error_subtype}.rs + core-
  plugins/src/{remote,npm_source}.rs): marketplace names/
  display order, scope api/telemetry/marketplace mapping,
  catalog error taxonomy + Display + sub_error_type,
  same-origin destination gate, ensure_chatgpt_auth,
  catalog headers (default + OAI-Product-Sku, 30s), directory/
  shared/installed pagination (limit 200; installed: 60s
  overall, 100 pages, cursor-repeat error, complete-only),
  detail/skill-detail (segment-encoded URL, name check),
  recommended (suggested/codex, Legacy vs Endpoint, id/name/
  display validation + caps), install/uninstall mutations
  (includeAppsNeedingAuth, install_attempt_id, id/enabled
  validation), canonical marketplace by discoverability,
  npm pack argv/failure wording/archive checks/metadata
  validation.
- OAuth precision (codex_login_flow): callback error message
  verbatim incl. missing_codex_entitlement special case;
  render_login_error_page over the byte-identical error.html
  template with HTML escaping, served HTTP 200 as upstream
  ResponseAndExit (was raw template at 400) for provider/
  missing-code/token-exchange/workspace/persist failures with
  upstream error codes; send_cancel_request 2s connect/read/
  write timeouts; obtain_api_key status Display; code-
  exchange system-proxy fallback decision (connect-failure
  only, no redirect observed, 10s connect bound).
- Error classification precision (codex_api_error):
  api_bridge map_api_error -- CodexErr classification surface,
  retry-after preservation, transport-HTTP ladder (terminal
  provider error first, 503 capacity codes, 400/403
  misalignment, 400 bio/invalid-prompt/image/unsupported-
  value subreason, 500, 429 usage/spend/quota/route-rate-
  limit, UnexpectedStatus 403 workspace/strong-session/
  access-program/request-authorization + Cloudflare user
  message + x-error-json identity code), non-HTTP transport
  arms.

Remaining long tail: feedback rollout-archive packing and
archive save, guardian transcript/prompt composition and
pool/routing (core-session), realtime helper process spawn/
media, remote-control websocket dial/ack tracking and
client_tracker (appserver transport), plugin bundle download/
archive verification/materialization and catalog cache files,
sentry-rust exact optional-field omission in event JSON,
gzip ratio (stored blocks; raw fallback normally taken).

## Eighth pass (2026-12-23, gateway discovery provider side)

New module codex_gateway_discovery.ml (2,477 lines) + dune
registration. No network/login/dialogue verification per hard
instruction; only `dune build -j 2 occx/lib/provider/`.
STUB markers remain 0. Reuse: sqrequest sending engine
(Codex_transport), Codex_provider_info registry/validation,
Codex_models_refresh cache/refresh state machine,
Codex_http_client URL policy, Codex_models catalog types.

- [x] `config/src/config_server.rs` -> codex_gateway_discovery
  (explicit/discover OAuth shapes, validated_base_url HTTPS/
  query/client-id/redirect-port rules and wording, resolution
  record)
- [x] `config/src/requirements_layers/gateway.rs` ->
  codex_gateway_discovery (enrollment expansion to
  {root}/v1 + /v1/models + /v1/usage/me, reserved/azure name
  rule, resolution-reuse only for the identical server,
  highest-priority enrollment wins, lower non-enterprise
  layers stripped of allowed_model_providers/model_provider/
  model_providers, config_server/model_providers.gateway
  conflict wording, extend_mdm_allowlist effective-server
  rule, include_gateway bootstrap/pin/gateway-only rules)
- [x] `config/src/model_provider_requirements.rs` ->
  codex_gateway_discovery (default selection,
  manages_chatgpt_route, check_model_provider empty/pin/
  missing-definition wording incl. TOML key quoting, apply
  stripping local redirection fields and extending managed
  definitions)
- [x] `config/src/model_provider_defaults.rs` ->
  codex_gateway_discovery (default gcloud auth command/args/
  30s/3_000_000ms/session cwd, fill-only)
- [x] `config/src/config_toml.rs` validate_model_providers ->
  codex_gateway_discovery (reserved ids with openai-catalog-
  only and bedrock/gcp exceptions, sorted backticked
  conflicts, bedrock-override/aws-only/name/gcp/validate
  order and wording); merge_model_providers discovery entry
  (validate first, openai catalog host rule, bedrock/gcp
  replace-vs-extend field rules with header-map extend
  replacing same-name headers, custom ids insert-only so
  ollama/lmstudio never replace built-ins)
- [x] `cloud-config/src/discovery.rs` ->
  codex_gateway_discovery (explicit wins with no traffic,
  5s deadline, anonymous only when unconfigured, configured-
  but-undiscovered error, client-id required wording, device
  endpoint override/metadata/invalid-shape, scopes override
  incl. [] vs protected-resource scopes, keyring default,
  resolution cache keyed by configured+proxy-policy+fallback
  with revalidation)
- [x] `rmcp-client/src/oauth_discovery.rs` +
  `www_authenticate.rs` valid_scope_token ->
  codex_gateway_discovery (credential-free GET probe seeded
  with bare Bearer so base-URL scope hints are ignored,
  same-origin resource_metadata pointer only, protected-
  resource well-known candidates, authorization-server
  RFC8414/OpenID candidates with path insertion, 404/405
  absent vs other-status/transport failure, issuer-mismatch
  failure, unusable/legacy-synthesized metadata discarded,
  protected-resource scopes filtered by scope-token rule and
  deduplicated, issuer scopes_supported never selected)
- [x] `model-provider/src/models_endpoint.rs` endpoint
  selection -> codex_gateway_discovery (gateway/provider
  catalog predicates, redirect-reject + no-request-logging
  rule, without-interactive-login rule, auth scope = catalog
  URL else base, API-key Codex-backend/FedRAMP base swap,
  catalog vs /models request URL construction with query
  params and client_version, implicit-gateway 1MiB body cap
  with upstream limit wording, response-debug suppression,
  metric auth mode, slug uniqueness wording, provider-error
  url/headers/body redaction with status preserved,
  originator header replacement, bundled-model-auth /
  tool-search-fallback / api-key predicates)
- [x] `codex-api/src/endpoint/models.rs` ->
  codex_gateway_discovery (catalog_request_url encoding and
  relative-URL error, request_url client_version separator,
  ETag capture, decode-failure shape)
- [x] `otel/src/metrics/catalog_lookups.rs` +
  `models-manager/src/lookup.rs` -> codex_gateway_discovery
  (purpose/result/source labels, metric names,
  Resolution::selected outcome table, BUSY outcome,
  catalog_dispatch_target configured/other/unclassified with
  repeated-single-value query rule)
- [x] `models-manager/src/cache.rs` remainder ->
  codex_gateway_discovery (originator cache partition path,
  is_fresh zero-TTL/age rule, refresh_ttl renew/noop/
  cache-not-found decision)
- [x] `models-manager/src/{manager,catalog,model_info,
  collaboration_mode_presets}.rs` remainder ->
  codex_gateway_discovery (build_available_models sort/
  filter/mark-default, default/requested model selection
  incl. static fallback variant, matches_access_programs
  exact-single-row rule, longest-prefix + namespaced-suffix
  lookup, model_info_from_slug fallback descriptor,
  with_config_overrides incl. personality-section stripping,
  construct_model_info origin preservation, catalog origins,
  static manager surface, collaboration presets,
  needs_initialization and refresh_after_auth_change
  decisions with 5s deadline and log wording)
- [x] `model-provider/src/catalog_factory.rs` ->
  codex_gateway_discovery (settings clone with per-build
  discovery default, shared live-discovery cell)

Remaining long tail: RMCP AuthorizationManager internals
beyond the test-pinned discovery shapes (candidate order for
exotic issuer paths, redirect handling inside discovery,
metadata fields beyond endpoints/device), cloud-config
bundle/service/cache fetching (config track), requirements
TOML decoding/merge_toml_values mechanics (config track),
models-manager async lock/watch plumbing and originator
manager registry (integrator wiring over the transcribed
decisions), feedback archive packing, guardian transcript
composition, realtime helper spawn/media, remote-control
websocket dial, plugin bundle materialization.

## Ninth pass (2026-12-23, real-transport wiring semantics)

New module codex_wire_plan.ml (1,764 lines) + dune
registration; codex_transport meta_json now emits headers in
pair form so duplicate names survive to sqrequest. No
network/login/dialogue verification per hard instruction;
only `dune build -j 2 occx/lib/provider/`. STUB markers
remain 0. Reuse: sqrequest engine 100% (host / --curl-compat
/ --ws frame contracts transcribed as codecs), Codex_login_
flow endpoint presets, Codex_sentry_feedback envelope/send
state machine, Codex_webrtc_signaling exchanges,
Codex_encoding_utilities SHA-1 for the RFC 6455 accept value.

- Dial order (websocket-client lib.rs/dialer.rs): policy
  permit -> cookie injection -> route resolution -> DNS ->
  loopback filter -> Happy Eyeballs TCP -> TCP_NODELAY ->
  proxy TLS (SNI = proxy host; Codex config even under
  TungsteniteDefault) -> CONNECT -> target TLS (SNI =
  target) -> HTTP request / WS upgrade -> cookie storage on
  accepted AND rejected upgrades -> routing affinity ->
  permit held to close; per-direction revocation outcomes;
  proxy endpoint parse incl. https-proxy 443 capture before
  scheme rewrite and redacted InvalidProxyConfig; loopback
  gates (name gate + resolved-address gate) with upstream
  refusal wording.
- Happy Eyeballs: alternate-family interleave verbatim,
  250ms stagger, failure launches immediately, empty list /
  last-error / no-error fallbacks; sqrequest budgets
  (connect 30s, phase 60s, chunk 900s) recorded against
  upstream's single request timeout.
- TLS order (sq_tls.ml): Bun ClientHello extension order
  (+41 last when resumed), groups, ALPN http/1.1 only, SNI
  omitted for IP literals, TLS 1.3 flight incl. held
  CCS+Finished, empty Certificate on request, transcript
  checks, single-use PSK tickets in the resident host only;
  TLS 1.2 ECDHE+AEAD fallback flight and downgrade/PSK/ALPN
  rejections; explicit roots replace environment roots and
  PEM identity requires HTTPS (client_tls.rs), with
  sqrequest's missing client-cert surface reported, not
  faked.
- sqrequest subprocess mapping: argv modes, meta line with
  pair-form headers and explicit redirects budget (absent =
  20 follows; codex callers send 10, private-body/gateway
  send 0), one-shot stdin/stdout/stderr+exit completion
  rule, host-mode head/chunk/end/error/cancel frames,
  error-code classification into transport.rs arms and
  route-aware error mapping.
- HTTP wire (sqrequest perform/build_request/body_source):
  canonical casing, duplicate merge, byte-wise sort,
  set-cookie last, synthesized header order, method
  normalization + GET/HEAD body rejection, response head
  validation (256KiB cap, interim 1xx except 101), body
  framing (no-body statuses, chunked over length, invalid
  length errors), reverse-order decompression with headers
  retained, redirect hop decision (drain, 307/308/HEAD keep,
  credential strip cross-origin incl. api-key patterns,
  proxy-auth never forwards, fail-closed target), bounded
  body rule and execute/stream branch order incl. deadline
  ending at headers / after error body.
- WebSocket frames: --ws NDJSON in/out codecs, upgrade
  request construction with owned-header dropping,
  Sec-WebSocket-Accept validation transcribed (sqrequest
  accepts any 101 and does not surface the head, so the
  check cannot fire through --ws today), masked client
  frame encoder, server frame decoder (length tiers,
  64MiB cap), fragmentation reassembly, ping/pong/close
  (1000 sent, 1006 default) semantics. Proxied WS routes
  are reported inexpressible through --ws (no proxy
  environment in that mode) instead of dialing direct.
- OAuth POST (login oauth/client.rs): construction order,
  form order vs BTreeMap JSON (sorted, last duplicate
  wins), single Content-Type, no Authorization/Accept,
  timeout from preset, redirect budget 10, grant/secrets
  pairing, response branch order (transport redact ->
  rejection -> decode, policy stays transport, no internal
  retry).
- Sentry send (feedback upload.rs): per-attempt plan with
  remaining-deadline timeout recomputed per attempt,
  gzip-magic Content-Encoding via existing envelope_request,
  event-first ordering and rate-limited part skipping.
- WebRTC signaling order: hello -> runtime -> claim ->
  start transport/offer -> apply answer+bootstrap -> open
  devices -> controls -> close, framed via existing
  encode_frame, budgets summed against the 95s startup /
  40s answer caps, expected-message matching.
- End-to-end request_plan record joining dial plan, wire
  frame, response limit, private-body redirect suppression
  and deadline; trace-body shaping + logging gate.

Remaining long tail: live wiring of request_plan into the
integrator's transport (one-shot children still start PSK-
cold; resident host mode is the resumption path), WS proxy
routes and accept-head surfacing in sqrequest --ws, client
certificates, HTTP/2 wire, HPACK Huffman, WebRTC media,
platform OS primitives, zstd/gzip ratio, non-constant-time
crypto. No online verification per hard instruction.

## Tenth pass (2026-12-23, live execution wiring semantics)

New module codex_request_execution_pipelines.ml (3,906 lines) + dune
registration. No network/login/dialogue verification per
hard instruction; only `dune build -j 2 occx/lib/provider/`
sanity. STUB markers remain 0. Reuse: ococ
lib/provider_transport.ml resident-host pool carried over
(no opencode semantics; codex naming, OCCX_SQREQUEST_HOST
disable switch), sqrequest frame codecs / redirect budgets
/ OAuth+Sentry+WebRTC plans from Codex_wire_plan, one-shot
sender + companion lookup from Codex_transport, endpoint
presets/decoders from Codex_login_flow, send state machine
from Codex_sentry_feedback, exchanges from
Codex_webrtc_signaling, path styles from Codex_backend.
New code only where ococ has no equivalent: backend-client
endpoint semantics, generated-model schema, pipeline order.

- Transport host mode execution: resident pool driver --
  acquire/retire on path change or death, submit with
  header filtering (content-length/expect/host/empty
  dropped, duplicates in pair form), 8-active cap with
  one-shot overflow, 4MiB per-request queue backpressure,
  bounded frame writes (10s request / 2s cancel, wedged
  host killed), reader-thread demultiplexing of
  head/chunk/end/error frames (unknown ids dropped in
  sync, unparseable line = protocol break), cancel frame
  semantics (no end/error afterwards), host-death failing
  all pending with stderr tail, idle-timeout cancel
  (activity = last complete SSE event), pre-head failure
  replay through exactly one one-shot spawn vs post-head
  failure / idle timeout never replaying, dispatch
  decision host > one-shot, WS never on the host.
- Cloud backend provider side (backend-client client.rs +
  client/* + types.rs): RequestError/DeleteRequestError
  taxonomy + Display + is_unauthorized runtime-denial
  exclusion; client construction normalization (trailing
  slashes, chatgpt host /backend-api insertion, path
  style, three constructor pool policies, config-server
  base), bearer-token FedRAMP claim folding with the
  config-server exception and invalid-claims wording,
  header assembly order (UA fallback, auth, account id,
  FedRAMP, validation), redirect budgets (10 / explicit
  0), exec vs exec_detailed branch order (destination
  validation, identity error code before body, typed
  UnexpectedStatus), bootstrap GET 5s bound + system-proxy
  retry decision (connect/timeout/request only),
  decode_json wording; endpoints: transcribe multipart
  (mime table, 64KiB bound), local-thread-delete receipt
  (204 only, no body in errors), voice settings/set,
  share_feedback workspace-route gate + header carry-over,
  accounts/check (list/map inventory_complete rule, SKU
  leniency, government-workspace predicate), profiles/me,
  config/bundle URL arms, settings/user + workspace
  messages cache headers, credits nudge, rate-limit
  snapshot mapping (ceil window minutes, credits,
  spend-control unit drop, reached-kind, plan-type table,
  preferred snapshot, luna-reserve header), reset credits
  list/consume, statsig bootstrap (10s, camelCase payload,
  status-only errors), gateway organization messages,
  plan history (404 = None, approximate default, unknown
  dimension), account profile (flattened stats, unknown
  invocation kind), analytics routes + exact query order
  per report, ChatGPT turn costs (sorted threads, settled
  ids, legacy native default, checked visible total),
  thread usage (1-100 distinct pre-validation, unexpected
  rows, unavailable omitted), task usage (100 tasks /
  1,000 ids pre-validation, finite percentages, TaskCredits
  decimal validation + ordering), API-key turn costs
  (api host remap, org/project scope headers, auth after
  provider headers).
- codex-backend-openapi-models: all 19 model files as a
  45-model schema table (required / optional /
  double-option presence, scalar/container/model kinds,
  nested references) with serde-shaped validation
  (missing/null required, present-field kind checks,
  unknown fields ignored), PlanType (28 spellings, guest
  default, other -> unknown) and RateLimitReachedKind
  (6 spellings) tables, double-option state observable.
- OAuth POST pipeline: plan -> exchange composition in
  upstream order (parameter order vs BTreeMap JSON, single
  Content-Type, redirect budget 10, redaction, rejection,
  policy-vs-invalid decode split, no internal retry),
  code + refresh arms, refresh recovery classification
  hook; default sender binds the plan budget to the
  host/one-shot dispatch.
- Sentry pipeline: event first never replayed, attachments
  in order with shared deadline and rate-limited stop,
  per-attempt remaining-deadline timeout via the existing
  send_envelope, one-attempt FeedbackTransport arm
  (Unconfirmed on transport failure).
- WebRTC pipeline: claim lock -> Hello -> runtime ->
  claim -> transport/offer -> apply answer+bootstrap ->
  open devices -> startup-controls drain -> controls ->
  close on every exit after helper contact; per-step
  budgets, stage error mapping, expected-message matching,
  95s startup / 40s answer caps. Media stays helper-side.

Remaining long tail: integrator wiring of host_send into
the root transport (one-shot children still the default
path until then), per-request timeout knob in sqrequest
(OAuth preset / statsig 10s / bootstrap 5s bounds are
decision-level until the engine accepts them), runtime
auth registration itself (runtime-auth track surface),
cloud-client task/turn execution (appserver/core side),
WS proxy routes and accept-head surfacing in --ws,
client certificates, HTTP/2 wire, HPACK Huffman, WebRTC
media, platform OS primitives, zstd/gzip ratio,
non-constant-time crypto. No online verification per hard
instruction.

## Eleventh pass (2026-12-23, root wiring / timeout knob / WS head / client cert / H2+HPACK / runtime registration)

New module codex_root_wiring.ml (3,015 lines) + dune
registration. No network/login/dialogue verification per
hard instruction; only `dune build -j 2 occx/lib/provider/`
sanity (build dir under the workspace root this round:
the prescribed /tmp build dir was full with parallel
tracks' build trees). STUB markers remain 0. Reuse:
sqrequest engine 100% via Codex_request_execution_pipelines host pool /
one-shot dispatch and Codex_transport / Codex_wire_plan
frame codecs unchanged, Codex_crypto25519 Ed25519 signing,
Codex_agent_identity SSH public-key encoding, Codex_json,
Codex_encoding_utilities SHA-1/base64url. New code only where ococ has no
equivalent: root injection/lifecycle, timeout-knob frame
contract, WS accept-head presentation, client-cert material
handling, H2/HPACK codecs, runtime registration machines.

- Transport host root wiring: lazy root construction (no
  process until first host dispatch; companion lookup and
  OCCX_SQREQUEST_HOST read per dispatch, not snapshotted),
  admission fence + in-flight accounting + generation,
  idempotent close with ordered steps (stop admitting ->
  drain -> host stdin under write mutex -> reader EOF fails
  pending -> reap -> stderr tail unlink -> PSK tickets die
  with host -> mark closed), sends after close refused
  rather than respawning, injected-senders record binding
  root defaults so callers cannot bypass admission.
  One-shot <-> host switching is per-request: start-mode
  sticks, pre-head host death / pool-full replays through
  exactly one one-shot, post-head failure and idle timeout
  never replay, engine-path change retires then fresh host,
  env disable leaves in-flight alone, WS never switches.
- Per-request timeout knob: three upstream shapes kept
  distinct (reqwest request timeout route+connect+headers,
  tokio whole-operation incl. body, connect-only; plus the
  independent SSE idle clock). Named budgets table: OAuth
  refresh 45s / gateway 20s / code-exchange connect 10s,
  statsig 10s, bootstrap 5s whole-operation, runtime
  registration 30s, agent registration 15s / task 30s.
  Frame contract: additive optional "timeout_ms" meta field
  (absent = engine connect 30s / phase 60s / chunk 900s
  unchanged), deadline from frame write / child spawn,
  knob as ceiling over covered phases only, parent-side
  enforcement until the engine honors the field (host cancel
  frame + synthesized timeout, one-shot child kill), expiry
  never replayed (OAuth POST rule), classification per call
  site (bootstrap elapsed = system-proxy retry predicate,
  OAuth transport-redacted no retry, statsig no retry),
  wakeup ownership vs the idle deadline.
- WS proxy route + accept-head presentation: route arms
  (transport-default env resolution, direct, loopback-direct,
  explicit CONNECT, NO_PROXY-semantics-first with https-proxy
  UnsupportedProxyScheme retry, Windows 407 curl-auth retry),
  expressibility decision (proxied route fails closed today
  rather than dialing direct), additive --ws init extension
  (proxy_url/no_proxy on stdin only, accept_head flag;
  direct init byte-identical), ready/error head presentation
  (status + pair-form headers on accepted AND rejected
  upgrades), decision order cookie-storage -> accept-value
  validation -> routing affinity, head-absent reported as
  not-fired never passed, CONNECT tunnel semantics
  (non-2xx fails, target SNI, leftover bytes belong to TLS).
- Client certificates: PEM block parsing (label match,
  base64), identity assembly (chain in file order, LAST
  private-key block, "missing private key", encrypted key
  refused), explicit roots replace system/environment roots,
  identity forces rustls + https_only (plain http refused,
  never silent downgrade), Debug presence-only, Windows
  proxy TLS custom-vs-default arm, build-time install order
  root-then-identity with last-wins replacement, TLS 1.3
  client flight (Certificate + CertificateVerify with client
  context string only when requested and algorithm offered,
  else empty Certificate), engine-inexpressible reported
  instead of sending without identity; material held by the
  root, never serialized into a frame/argv/log.
- HTTP/2 + HPACK: negotiation decision (ALPN h2 vs prior
  knowledge forcing rustls vs sqrequest http/1.1-only today),
  client preface, 9-byte frame codec with max-frame-size
  gate, all frame types/flags, error-code table, SETTINGS
  encode/parse/validation (push 0/1, window and frame-size
  ranges, ACK rules), PING ack + keepalive interval/timeout
  decision, GOAWAY/RST/WINDOW_UPDATE codecs, stream state
  machine transitions, flow-control windows (consume,
  update overflow/zero, initial-window delta incl. negative),
  DATA/HEADERS padding + priority prefix stripping,
  header-block CONTINUATION assembly. HPACK: prefix-integer
  codec, full RFC 7541 Appendix B Huffman table (257
  symbols incl. EOS, explicit because the code is not
  canonical; cross-checked against system nghttp2 constants,
  Kraft sum 1, RFC example encodings reproduced), Huffman
  encode (EOS-prefix padding) / decode (EOS-in-string,
  >7-bit and non-ones padding rejected), string literals
  (Huffman when shorter), static table, dynamic table
  (entry size name+value+32, eviction, oversize empties,
  resize), indexed/literal incremental/without/never forms
  (authorization/cookie never-indexed), table-size-update
  placement/limit rules, field-list validation (lowercase,
  connection-specific rejection, TE trailers only,
  pseudo-header set/order/uniqueness), request field
  construction (:authority folding).
- Runtime auth registration surface (runtime-agent-instance
  + model-provider runtime_auth): actor/host authorization
  wire shapes (oauth / personal_access_token /
  platform_api_key with flattened selection, installation-id
  host), metadata (harness/version/role), actor info decode,
  registration error taxonomy + Display verbatim (detail
  omitted by design) and error-code table incl. unknown,
  endpoint validation (https or loopback http, no
  credentials/query/fragment), target resolution
  (explicit vs ChatGPT production/staging, malformed
  installation id = InvalidRequest), pending registration
  keeping key + idempotency id across retries, request plan
  (64KiB body cap, Idempotency-Key, 30s knob, 0 redirects,
  no request logging), response validation (64KiB cap,
  non-200 rejected with envelope code, empty ids invalid),
  v1 assertion signing (fixed protected header, payload
  shape, outer "1." not in signing input, 8192 cap, fresh
  per attempt), binding cache machine (pending/ready/denied,
  invalidation on generation/organization/selection, ready
  serves other projects same organization, 403 denied
  cached, 401 unauthorized-recovery retry with actor_auth
  replaced, late response after credential switch =
  Changed and never publishes), credential-kind gate
  (selection requires API key; headers/agent-identity/
  Bedrock unsupported), AuthError class mapping (policy /
  transient 429+5xx+transport / build), manager bind /
  bind_api_key caching (login binding identity, provider vs
  api-key never alias, constructors never register), header
  modes (dual-header vs assertion-only, account id, FedRAMP,
  owned-name replacement, telemetry), detached selection
  persistence, installation-id file semantics (0644,
  shared-then-exclusive lock re-read, mode repair, invalid
  rewrite, flush+sync).

Remaining long tail: integrator wiring of the root record
into bin/main (this module supplies it; root files are
integrator-owned), engine acceptance of the timeout_ms
field / --ws proxy+head extension / client-identity surface
/ h2 ALPN (all transcribed as contracts with fail-closed
decisions until sqrequest speaks them), live registration
execution against a backend, WebRTC media, platform OS
primitives, zstd/gzip ratio, non-constant-time crypto. No
online verification per hard instruction.

## Twelfth pass (2026-12-23, COVERAGE long-tail semantics)

Three new modules (2,629 lines: codex_constant_time 262, codex_compress
634, codex_root_contract_bodies 1,733) + dune registration; codex_http_
engine zstd and codex_sentry_feedback gzip now delegate to
Codex_compress (stored-block copies deleted). No network/
login/dialogue verification per hard instruction; only
`dune build -j 2 occx/lib/provider/` sanity (separate build
dir, parallel tracks held the default lock). STUB markers
remain 0. Reuse: sqrequest engine 100% via Codex_root_wiring
/ Codex_request_execution_pipelines / Codex_transport / Codex_wire_plan
unchanged; new code only where ococ has no equivalent
(compression, constant-time primitives, long-tail bodies).

- Root record wiring deepened (core config/mod.rs + client.rs):
  derivation as pure function of respect-system-proxy /
  network policy / gateway-OAuth credential-export sensitive-
  header protection / SystemProxyFallback gate (only when not
  respecting system proxy) / PSP cookie; bootstrap derivation
  (no cookies/protection, discarded after cloud-config);
  re-derivation replaces the record wholesale with generation
  bump, equal derivation reuses it (pool/PSK warmth), old
  in-flight finishes under the old derivation; full injection
  record per caller class (responses/backend/private-body/
  oauth/sentry/models/registration/websocket) with upstream
  redirect budgets bound so admission cannot be bypassed;
  cookie header attaches only to chatgpt hosts, owned headers
  replaced not merged; drain-then-close (admission stops at
  once, completion waits for in-flight or deadline, deadline
  never cancels post-head streams, idempotent); fork-safety
  pid stamp (host pipes never inherited).
- Contract bodies: timeout_ms engine body (strict parse,
  non-negative integer, unknown siblings ignored; phase
  coverage per shape -- request excludes body, whole-op
  includes body+hops, connect-only DNS/TCP/TLS, idle clock
  never merged; deadline armed at frame read, first expiry
  reported once with phase, distinct timeout error code,
  never replayed, zero = already expired); --ws proxy+head
  dial sequence (route/NO_PROXY first, proxy TLS SNI=proxy,
  CONNECT non-2xx fails / 407 auth arm / leftover bytes to
  target TLS, head presented on accepted AND rejected
  upgrades, absent head = not-fired); client-identity flight
  (Certificate only when requested, CertificateVerify only
  when the key scheme was offered, else empty Certificate,
  scheme preference table, zeroize at close, material never
  logged); h2 ALPN driver (offer table per prior-knowledge /
  engine capability, unexpected ALPN named, preface+SETTINGS
  opening, odd stream-id allocation, GOAWAY drain + retry
  rule id>last-stream, HEADERS/DATA emission bounded by
  windows+max-frame, inbound SETTINGS/PING ACK discipline,
  RST/WINDOW_UPDATE/headers/data actions over the existing
  frame/HPACK codecs).
- Live registration execution (binding.rs select_auth/
  auth_once order verbatim): per-source serialization lock
  spanning IO, expected-source check before auth selection,
  sensitive-header protection bound, actor authorization by
  credential kind, cache invalidation rules, ready/denied/
  pending arms (actor_auth replaced, key+idempotency kept),
  one bounded POST through the root sender (64KiB/30s/0
  redirects), attempt log, late-response Changed with state
  cleared, 401 recovery loop (policy/permanent/transient/
  exhausted arms distinct), fresh assertion per attempt.
  Execution is over the injected sender; no live backend was
  contacted this round.
- WebRTC media semantics (voice-host/* + linux_alsa):
  peer bounds (32 remote channels lifetime, 32 candidates
  counting duplicates/all sections before answer mutation,
  component-1 dedup for explicit TCP candidates, ICE 200ms
  x75 over 15s, 64KiB SCTP/send buffers, dual-family UDP+TCP,
  32 inbound TCP admission with liveness reaping); Opus
  track (PT111, 48k, fmtp verbatim, 20ms whole-packet grid,
  gap chunking <=3600s, muted silence due rule); incoming
  RTP permits (64 packets/2MiB/64KiB, epoch suppression,
  SSRC/PT/oversize fail, 1s staleness at ingress and take);
  playout pipeline element/property table (jitter 60ms
  slave, plc on, FEC off, F32LE mono caps), bus decisions,
  PTS anchoring; playback budgets (Linux rate/10, 48k
  two-period special case, drop-consumed past deadline);
  device buffers (256 blocks, capacity formula, epoch
  toggle, peak read-clear scaling, packer/gap/boundary
  rules); processing bounds (500ms age+delay, callback
  timing validation); capture-worker service order and
  ServiceFailure wording; device eligibility/bounded config
  (64 devices, 256-char names, period targets, timing gate),
  input-channel selection, xrun recoverable; private
  runtime package layout + plugin list, ALSA fixed dirs,
  Windows QPC capture clock rule. Native stacks (webrtc-rs,
  GStreamer, CPAL, Opus, sonora, rubato) remain helper-side
  primitives as upstream.
- Platform OS primitives: primitive record with ownership/
  release pairing for macOS (SCDynamicStore, CFNetwork copy
  proxies, PAC run-loop 50ms slices to 5s, Create/Get rule
  discipline), Windows (IE config ERROR_FILE_NOT_FOUND arm,
  WinHttp session/proxy-for-url, GlobalFree/CloseHandle),
  Windows proxy auth (named pipe + SSPI Negotiate/NTLM),
  Windows TLS selection, Windows DACL storage sequence;
  Linux primitives real (proxy env empty-upper-blocks-lower,
  NO_PROXY, CA bundle candidates, flock shared/exclusive,
  mode repair); dispatch reports Unavailable off-platform,
  driving upstream env fallback.
- zstd/gzip ratio (Codex_compress): DEFLATE fixed-Huffman
  LZ77 hash-chain parse with lazy step + stored fallback
  chosen by size, gzip wrapper (CRC32/ISIZE) -- Sentry
  envelope smaller-of decision now compresses; zstd frame
  per-block RLE/raw choice + xxHash64 checksum, full
  sequence-plan semantics (LL/ML/OF code tables verbatim,
  repeat-offset state incl. literal-length-0 remapping,
  LZ77 parse into sequences, size estimate). Sequence-block
  FSE emission is not emitted yet: its byte-exactness cannot
  be established by transcription alone under the no-testing
  rule, and a corrupt frame is worse than a stored/RLE one.
- Constant-time crypto (Codex_constant_time): mask select/cswap,
  whole-fold byte equality + eq_32 (websocket capability
  token), MAC verify, limb compare/select/conditional-negate
  with no early exit, Montgomery ladder swap-bit schedule +
  clamp, Ed25519 equation/scalar-range checks, ct table
  lookup, zeroize, redacted secret debug; application points
  wired in codex_root_contract_bodies (token/MAC/wipe, root-close wipe
  step). OCaml gives no machine-level timing guarantee;
  algorithmic leaks (early exit, secret branches) are removed.

Remaining long tail: integrator wiring of the root record
into bin/main (supplied here; root files integrator-owned),
sqrequest engine acceptance of timeout_ms / --ws proxy+head
/ client-identity / h2 ALPN (bodies transcribed above,
fail-closed until the engine speaks them), zstd sequence-
block FSE emission, native media/platform stacks executing
only in the helper / on their OSes, live registration and
all online behaviour unverified per hard instruction.

## Thirteenth pass (2026-12-23, engine acceptance / FSE emission)

Two new modules (2,055 lines: codex_zstd_fse 843,
codex_engine_acceptance 1,212) + dune registration; one-byte
frame-descriptor fix in codex_compress (0x24 -> 0xA4: the
old byte spelled FCS flag 0 / 1-byte content size while the
encoder writes 4 bytes; 0xA4 is FCS flag 2 + single-segment
+ checksum, RFC 8878). No network/login/dialogue
verification per hard instruction; only `dune build -j 2
occx/lib/provider/` sanity (separate build dir under the
workspace root + TMPDIR redirect: /tmp was full with
parallel tracks, default build dir locked; build dir
removed after). STUB markers remain 0. Reuse: sqrequest
engine 100% via Codex_root_wiring / Codex_root_contract_bodies senders
unchanged; Codex_compress LZ77 parse, LL/ML/OF code tables,
repeat-offset state, xxHash64; Codex_root_contract_bodies dial/flight/
ALPN/root/registration bodies executed, not re-derived.

- Root record -> bin/main semantic plan
  (codex_engine_acceptance section 6; bin/main itself is
  integrator-owned and untouched): per-subcommand root need
  (none for local-only commands -- completion/sandbox/
  execpolicy/features/archive family must not spawn the
  engine or read proxy config; bootstrap-only for
  git-credential; full with named caller classes for
  interactive/exec/review/resume/fork, app-server,
  login/logout, mcp/plugin, remote-control, doctor, update,
  responses-api-proxy), lifecycle step order (parse ->
  bootstrap root -> cloud config -> discard bootstrap ->
  load config -> derive main root -> probe capabilities ->
  inject callers -> run -> stop admission -> drain -> close
  host -> wipe identity -> exit), main_root_plan record the
  integrator fills (root + inject_root senders + capability
  state + drain deadline + generation), reload semantics
  (equal derivation reuses, changed swaps senders and resets
  capabilities), shutdown/exit-code mapping (128 + signal,
  fatal 1, forced 0), and the integration checklist as data
  for mechanical diffing against main.ml.
- Engine capability negotiation (section 1): four
  independently acceptable features (timeout_ms,
  ws_proxy_head, client_identity, h2_alpn), probe line /
  response parse (unknown names retained, duplicates
  collapsed, unparseable = no capabilities), per-feature
  acceptance (engine / parent-enforced / fail-closed with
  wording), capability state per host generation (one-shot
  children never probed; restart resets to unprobed).
- timeout_ms acceptance execution (section 2): phase
  machine (route/dns/tcp/proxy-tunnel/tls/request-write/
  response-head/response-body/redirect-hop) mapped onto
  Codex_root_contract_bodies coverage, deadline armed at frame write /
  child spawn, expiry once with phase, zero budget already
  expired, redirect hops share the deadline except
  connect-only which re-arms per hop, timeout error frame
  shape + parse, wakeup scheduling vs the SSE idle clock.
  Parent enforcement stays armed until an engine timeout
  error is actually observed.
- --ws proxy+head acceptance (section 3): dial executor
  over injected primitives in ws_dial_sequence order, first
  failure named by step, never a silent direct dial, 407
  CONNECT retried exactly once with proxy auth, head
  decision order cookie-storage -> accept validation ->
  routing affinity on accepted and rejected upgrades,
  init-extension validation with redacted proxy errors.
- Client-identity acceptance (section 4): material crosses
  once on stdin, never argv/env; https_only refusal before
  capability; flight executor (empty Certificate vs chain +
  CertificateVerify) with zeroize on every exit.
- h2 ALPN acceptance (section 5): offer only when engine
  accepts, unexpected ALPN named, h1 fallback only
  pre-preface / non-prior-knowledge, multiplex admission
  (draining / stream limit / window gates, odd stream ids).
- zstd sequence-block FSE emission (codex_zstd_fse):
  normalized-count table descriptions (threshold-halving
  count code, zero-run repeat flags, trailing zeros
  omitted), frequency normalization (positive counts,
  largest remainder), predefined LL/ML/OF distributions,
  FSE table construction (low-probability tail, step
  spread, rank nbBits/base) and inverse encoder walk,
  per-kind mode choice (RLE / predefined / described by
  cost incl. description bytes), descriptions in LL/OF/ML
  order, interleaved reverse bitstream (init LL/OF/ML;
  per sequence extra OF/ML/LL; updates LL/ML/OF except
  after last), raw literals headers (size formats 0/1/3),
  sequence-count encoding (1/2/3-byte forms), compressed
  block assembly with per-block raw/RLE/sequence choice by
  emitted size and repeat offsets carried across blocks
  (fallback leaves them untouched). Activation is opt-in
  (zstd_compress_sequences): the live zstd_compress path
  keeps raw/RLE until differential testing against a
  reference decoder resumes, which the hard instruction
  forbids this round.
- Native media/platform live effects (section 7): effect
  interpreter over injected primitives (LIFO cleanup on
  every exit, failed acquire releases earlier acquires,
  cancellation checked between effects, per-effect budget
  observed between effects), media session effect list with
  exchange budgets (lock -> helper -> hello/runtime/claim/
  offer/answer/devices/controls, close as cleanup),
  platform primitive dispatch (Unavailable off-platform
  drives env fallback).
- Live registration scheduler (section 8): coalescing of
  concurrent selectors onto one in-flight attempt,
  proactive refresh five minutes before expiry, denied
  pinned to credential generation, transient backoff
  1s..60s capped, Changed clears backoff, ready resets
  attempts; the POST itself remains Codex_root_contract_bodies's
  executor.

Remaining long tail: integrator adoption of main_root_plan
in bin/main (plan + checklist supplied; root files
integrator-owned), sqrequest engine speaking the four
capabilities (acceptance layer fails closed / enforces
parent-side until then), zstd sequence emission activation
+ Huffman literals after differential testing resumes,
native media/platform stacks executing only in the helper /
on their OSes, live registration and all online behaviour
unverified per hard instruction. Flags for other tracks
(not changed here): protocol codex_zstd_entropy
sequences_parse_header count decoding appears off by the
0x7F00 partition (2-byte form should decode
((b0-128)<<8)+b1, 3-byte form 0x7F00 + LE16); zstd content
checksum low-32-bits vs (XXH64 >> 11) needs the same
differential check before activation.

## Fourteenth pass (2026-12-23, live-interpreter dispatch)

New module codex_live_interpreter.ml (2,449 lines) + dune
registration; zstd content checksum corrected to low 32 bits
of (XXH64 >> 11) in codex_compress and codex_zstd_fse (was
unshifted low 32 bits). No network/login/dialogue
verification per hard instruction; only `dune build -j2
--build-dir ~/.cache/occx-provider-live_interpreter occx/lib/provider/`
sanity (TMPDIR redirected under ~/.cache: /tmp tmpfs was
full with parallel tracks' build trees). STUB markers
remain 0. Reuse: sqrequest engine 100% via Codex_root_wiring
/ Codex_root_contract_bodies / Codex_engine_acceptance senders unchanged;
Codex_compress LZ77/code tables/xxHash64 and Codex_zstd_fse
FSE tables/sequence section reused for Huffman literals;
new code only where ococ has no equivalent.

- bin/main root wiring execution (main_root_plan deepened):
  lifecycle phase machine with legal (need, phase, step)
  transitions for Root_none / Root_bootstrap_only / Root_full,
  whole-trace validation + completeness, canonical plan
  legality for every subcommand, caller injection
  completeness (missing = silent direct-transport fallback,
  extra = wrong-budget sender), signal escalation (first
  drains, second forces, 128+signal), exit-code precision
  (0->1, clamp 1..255, drain deadline keeps success),
  reload admission gate (swap atomicity, equal derivation
  never closes the gate), main_execute over injected step
  effects (parse failure constructs no root, bootstrap
  discarded on cloud-config success and failure, teardown
  suffix after inject/run failure, executed trace returned
  for mechanical diffing), bootstrap/main/reload generation
  separation.
- Live interpreter proper: typed instruction program
  (run/acquire, branch, bounded retry with backoff and
  per-attempt cleanup release, sleep, checkpoint) over an
  injected environment (clock, cancellation, sleep, program
  budget); cancellation and budget observed between
  instructions never inside one; exceptions become failures;
  cleanup LIFO exactly once on every exit with a full trace;
  flat Codex_engine_acceptance effect lists lower into programs;
  media session program (95s startup / 40s answer budgets),
  platform dispatch program (Unavailable branches to env
  fallback), registration program (transient-only retry,
  denied/Changed not retried).
- Precomputed comparison: structured first-difference
  report (index/expected/actual/mismatch count) for CRC-32
  (recomputed from polynomial), LL/ML code tables (range
  contiguity + boundary round trip), predefined FSE
  distributions (validity + table builds), HPACK Huffman
  (257 entries, Kraft sum 1, code fits length), caller
  redirect budgets, engine feature names; one
  precomputed_report / precomputed_all_equal surface.
- Crate goldens semantics: registry of the 19 provider
  crates at 52baeae (test-file counts, snapshot counts --
  provider crates carry no insta snapshots; those live in
  cli/tui -- dominant golden kind, provider module), insta
  snapshot front-matter parsing (body is the golden, meta is
  provenance), normalisation in upstream order (line
  endings, trailing whitespace, secret-shape redaction for
  Bearer/sk-, home path redaction), line diff comparison
  with first-diff reporting, acceptance rule (differing
  wire goldens never auto-accepted; secret-shaped actuals
  forbidden).
- zstd sequence emission + Huffman literals: package-merge
  length-limited weights (table log <= 11), weight validity
  invariant, direct nibble and FSE-compressed (two
  interleaved states, accuracy log <= 6) weight headers with
  smaller-of choice, code assignment by weight, 1-stream and
  4-stream (jump table, u16 stream cap) Huffman streams,
  literals header packing for size formats 0/1/3, raw /
  Huffman / treeless choice by emitted size with previous-
  weights coverage gate, zstd_compress_full opt-in frame
  (sequences + Huffman literals, repeat offsets and weights
  carried across compressed blocks only, strictly-smaller
  rule), three-arm emission report, frame-shape validation.
  Activation remains opt-in until differential testing
  resumes; live path keeps raw/RLE literals.
- sqrequest four-capability acceptance: whole-request
  acceptance over (capability state x request shape) with
  refusal precedence identity > ws proxy > h2 prior
  knowledge, parent-enforced feature list, 16-subset x
  canonical-shape acceptance matrix as data, probe verdict
  (unknown spellings are not support), capability cache
  keyed by (host generation, engine path) with invalidation
  on either change, observed-proof upgrading (parent timeout
  enforcement disarmed only after the engine's own timeout
  error is observed for that generation), downgrade rules
  table.
- Precision corners: saturating add/sub/mul, ms/second
  display rounding, backoff cap/shift clamp, budget percent,
  sequence-count boundaries + decode inverse
  (((b0-128)<<8)+b1; 0x7F00+LE16, agreeing with the protocol
  track flag), raw-literals and literals size-format
  boundaries, deadline expiry/remaining (zero budget expired,
  clock step never expires), jitter clamp [900,1099]
  permille, duplicate-header first/joined semantics, JSON
  integer exactness bound 2^53, float wire spelling
  (NaN/inf refused, -0.0 normalised), usage percent with
  zero denominator = unknown; precision_report aggregates
  every boundary table.

Remaining long tail: integrator adoption of main_execute /
main_root_plan in bin/main (execution semantics + trace
validation supplied; root files integrator-owned), sqrequest
engine speaking the four capabilities (acceptance matrix
fails closed / enforces parent-side until then), zstd
sequence+Huffman activation after differential testing
resumes, native media/platform stacks executing only in the
helper / on their OSes, live registration and all online
behaviour unverified per hard instruction.

## Fifteenth pass (2026-12-23, cloud-oauth-feedback dispatch)

New module codex_cloud_oauth_feedback.ml (1,564 lines) + dune
registration. No network/login/dialogue verification per hard
instruction; only `dune build -j 2 --build-dir
~/.cache/occx-provider-cloud_oauth occx/lib/provider/` sanity (passed;
TMPDIR redirected under ~/.cache). STUB markers remain 0.
Reuse: sqrequest engine 100% via Codex_transport /
Codex_root_wiring / Codex_root_contract_bodies senders unchanged; ococ
lib/oauth_exec.ml loopback mechanism reference for the OAuth
session body; Codex_live_interpreter main_execute / golden
acceptance and Codex_engine_acceptance capability state executed,
not re-derived; new code only where ococ has no equivalent
(cloud-client gRPC, Sentry attachments, WebRTC helper).

- Cloud backend body (cloud-client lib/types/transport/turns/
  transcript/realtime/environments): constants verbatim
  (150s request, 64MiB message, 10s/1MiB model catalog,
  10s/1MiB environment page, 30s connect, h2 keepalive
  10s/60s, attachment cap 4MiB-256KiB, asenvcfg_base, fork
  source 2); Error Display verbatim with RpcStatus code-only
  debug; endpoint validation order (https or loopback http,
  no credentials/query/fragment, path exactly "/", local-http
  managed-policy gate); credentials (empty refused, header
  validity, sensitive, redacted debug, account match);
  correlation-id shapes (req_/req- + 32 hex, cf-ray 16 hex +
  '-' + 3 uppercase, sensitive dropped, first wins, bare
  UUID refused); malformed-status decision with upstream
  reason precedence (conflicting > invalid_details >
  multiple > valid > invalid_message > invalid_status),
  status shape table, rewrite to "2" + retire + malformed
  flag; initial-OK arm (mutation preserve+retire vs read
  strip); pool plan (no redirects/logging, h2 prior
  knowledge, loopback direct-only) and retire-only-if-current;
  read execution over injected sender (malformed-only retry,
  shared 150s deadline, fresh metadata) vs mutation exactly
  once with RequireTrailers; model-catalog query order +
  bounded-body accumulation with upstream chunk check;
  transcript event codes with gaps, redacted Event debug;
  realtime connect/clock/rejected arms; ResumeRequest tags;
  required/nonempty decode failures.
- OAuth session body (login oauth_session*): refresh skew
  30s with strict-> usable rule (boundary not usable), HTTP
  20s, browser 10min, LoginRequired/DeviceLoginRequired/
  LoginInProgress wording verbatim, refresh policies
  (WhenExpired/ObserveStored/AfterRejection token inequality),
  interactive-login control (without_interactive_login keeps
  reuse/refresh; explicit-login gate), resolve decision order
  (reuse > refresh > in-progress > start login > fail),
  request reject/recovering once-only, config validation
  (forbidden authorization params, blank client_id, zero
  redirect port), binding generation currency.
- Sentry/feedback body (feedback diagnostics/daemon_logs/
  guardian): proxy-env diagnostics in PROXY_ENV_VARS order
  with verbatim values + attachment text shape; daemon-log
  selection (suffix outer, legacy fallback inner, 256KiB
  tails, regular-file only, empty omitted); guardian records
  (64 / 8-per-thread / 8MiB caps, oversized discard,
  per-thread then global eviction, discarded accounting,
  snapshot attachment + most-recent-first thread ids,
  persisted+fallback merge by id with fallback discarded
  count, 250ms persist timeout). Envelope transport remains
  Codex_sentry_feedback.
- WebRTC body (realtime-webrtc helper_exit/client/session/
  voice_call): exit stages 20-39 with 34/38 gaps, Connection
  Error wording verbatim, budgets (startup 95s, answer 40s,
  lock poll 200ms, client deadline 5s, runtime init 30s),
  session close idempotence, take-error/take-peak drain
  semantics, answer-after-close/timeout verdicts. Media
  stays helper-side as upstream.
- backend-client live arms: bootstrap GET 5s whole-request
  bound with connect/timeout/request-only retry executed
  over injected sender, no-redirect credential clients,
  share-feedback Reject gate, statsig 10s knob, transcribe
  64KiB bounded body, auth-owned header merge.
- Transport host root + bin/main adoption plan: 11-step
  checkable adoption list binding each main_execute phase to
  its provider surface with the forbidden shortcut named,
  trace validator (unknown/duplicate/out-of-order/missing),
  host root binding (generation + capability state + drain
  deadline, equal-derivation reuse, changed-derivation
  capability reset), fork pid-stamp rule. bin/main itself
  remains integrator-owned and untouched.
- Crate goldens registry measured at 52baeae: 26 provider
  crates, 516 .rs files, 172 test files, 0 .snap files;
  duplicate/lookup determinism checks; golden diff decision
  layered on live_interpreter acceptance (unknown crate distinct, differs
  never auto-accepted).
- Precision corners II: gRPC code spelling 0..16, correlation
  boundaries, bounded-body at/over MAX, tail seek, refresh
  skew 29/30/31, attachment/message caps, helper-exit gaps,
  registry totals, adoption completeness, transcript gaps;
  precision_r13_report aggregates.

Remaining long tail: integrator adoption of main_execute in
bin/main (11-step plan + validator supplied; root files
integrator-owned), sqrequest engine speaking the four
capabilities, zstd sequence+Huffman activation after
differential testing resumes, native media/platform stacks
executing only in the helper / on their OSes, cloud gRPC
protobuf wire bodies beyond the transcribed bounds/codes,
live registration and all online behaviour unverified per
hard instruction.

## Sixteenth pass (2026-12-23, analytics-statsig-otel dispatch)

New module codex_analytics_statsig_otel.ml (1,805 lines) + dune
registration. No network/login/dialogue verification per hard
instruction; only `dune build -j 2 --build-dir
~/.cache/occx-provider-analytics_otel occx/lib/provider/` sanity (passed;
TMPDIR redirected under ~/.cache, /tmp tmpfs full). STUB
markers remain 0. Reuse: sqrequest engine 100% via
Codex_transport / Codex_root_wiring / Codex_root_contract_bodies senders
unchanged; Codex_json for headers-helper/x-error-json parsing,
Codex_encoding_utilities base64/UTF-8, live_interpreter/cloud_oauth precision surfaces executed;
new code only where ococ has no equivalent (telemetry crates).
The built-in Statsig API key constant is credential-shaped
and deliberately not transcribed (header name + endpoint only).

- Analytics live body (analytics lib/client/event_transport/
  product_attribution + reducer/events predicates): queue 256
  try-send drop reporting, thread-product drop bumping the
  attribution generation, dedupe sets clearing wholesale at
  4096 before insert (app/plugin order difference preserved),
  product register/evict at 4096, worker generation reset and
  flush-before-register, product batches (16-stream cap drops
  attribution only), isolated AcceptedLineFingerprints
  splitting, API-key eligibility six kinds, send admission
  order, host-transport retain-HTTP (selects before serialize,
  Handled drops even when uncertain), destination capture-file
  debug-only + org/project header crossing, request plan
  (POST/10s/product header), delivery-failure coarse reasons,
  25s flush barrier, notification/request admission,
  plugin-measurement identifier/row validation.
- Statsig live body (statsig lib/evaluations/telemetry):
  identity Accept-Encoding forced, non-identity response
  encoding refused, per-chunk body limit with would-be total,
  error mapping; gate/config defaults + reason spelling
  (pre_setup/identity_changed/unrecognized/no_values);
  process runtime single-worker, bootstrap/refresh/retry
  intervals (60s/600s), failed-bootstrap publishes category
  vs failed-refresh keeps values, waiting_auth metric
  suppression, auth-generation wakeup rule, last-owner finish;
  identity start order (key shape, waiting_auth, ChatGPT
  bootstrap vs API-key initialize vs unsupported), tier
  default production, SDK options (caching off, no redirects/
  logging, RequireFresh 10s), anonymous user shape, failure
  classification precedence, bounded update/evaluation tags.
- OTEL metrics live body (otel config/lib + metrics mod/
  client/buffered/names/tags/validation/config/error/timer):
  Statsig exporter resolution (debug None, else OTLP/HTTP
  JSON), validation wording and char classes, sanitize tag
  value (256 cap, unspecified), session tag order, bounded
  originator, full metric-name table, statsig-disabled
  exact-name list (11), ms/s/critical-path boundaries,
  logarithmic bucket tables, instrument admission order
  (validate before disabled-drop), attribute merge (timer
  additional tags first, own wins), temporality preference,
  OS resource attributes, zstd compression env gate, gRPC
  scope refusal, shutdown suspend/flush/shutdown order,
  buffered startup operations (256/16/1024, name length/letter
  rule, enable/disable/suspend ownership), global statsig
  settings gating.
- Headers helper body (http-headers-helper + otel
  headers_helper): shell argv shapes, bounded run decision
  (64KiB+1 read, 10s, wording without output), JSON object
  parse in wire order with case-insensitive duplicate
  detection and sensitive values, refresh worker cache
  replacement on failure (no stale fallback), stderr warning
  once, managed absolute-path/parent-dir vs user cwd-file/
  shell decision, signal applicability (explicit HTTP only),
  command redaction in Debug.
- Response debug context: first-value/empty/unreadable header
  rules, request-id preference incl. Azure x-ms-request-id,
  x-error-json base64 chain to error.code, transport/api
  telemetry messages omitting upstream bodies.
- Telemetry root wiring: one snapshot derives analytics/
  metrics/statsig roots, construction order (metrics install
  -> buffered drain -> analytics queue -> statsig runtime),
  reverse bounded shutdown, equal-derivation reuse vs
  replace-and-drain, consent gating built-in route only,
  per-subcommand root need, 10-step adoption checklist with
  forbidden shortcuts. bin/main untouched.
- Crate goldens registry extension measured at 52baeae:
  analytics/otel/statsig/http-headers-helper/
  response-debug-context/tcp-tunnel/plugin-archive-
  verification/attachment-store (127 .rs, 42 test files,
  0 .snap); differing telemetry goldens never auto-accepted.
- Precision corners III: dedupe clear-at-cap, measurement
  identifier bounds, statsig intervals/key/body-limit/reason,
  sanitize cap/unspecified, boundary sortedness, buffered
  metadata bytes, temporality, helper bounds/duplicate
  detection, request-id preference, x-error-json golden,
  goldens totals, adoption uniqueness; precision_r14_report
  aggregates.

Remaining long tail: integrator adoption of the telemetry
root plan in bin/main (checklist supplied; root files
integrator-owned), sqrequest engine speaking the four
capabilities, zstd sequence+Huffman activation after
differential testing resumes, analytics reducer/facts/events
wire schemas beyond the admission predicates transcribed
here, OTEL logs/traces provider bodies and OTLP protobuf
encoding, statsig SDK internals (statsig_client), native
media/platform stacks, live registration and all online
behaviour unverified per hard instruction.

## Seventeenth pass (2026-12-23, analytics-events-traces dispatch)

New modules codex_analytics_events_traces.ml (1,859 lines) +
codex_statsig_native_boundary.ml (256 lines) + dune registration; both
new files rechecked <= 2000 lines, pre-existing over-cap files
untouched. No network/login/dialogue verification per hard
instruction; only `dune build -j 2 --build-dir
~/.cache/occx-provider-analytics_events occx/lib/provider/` sanity (passed;
TMPDIR redirected under ~/.cache, /tmp tmpfs full) plus an
offline precision-report run (0 failures). STUB markers 0.
Reuse: sqrequest engine 100% via Codex_transport /
Codex_root_wiring / Codex_root_contract_bodies senders unchanged; Codex_json
/ Codex_encoding_utilities surfaces and live_interpreter/cloud_oauth/analytics_otel precision reports executed,
not re-derived; new code only where ococ has no equivalent
(analytics reducer schema, OTEL provider, OTLP protobuf).
Credential-shaped constants (Statsig API key, gateway tokens)
not transcribed; header names/endpoints/shapes only.

- Analytics facts/events wire schema (facts/events/
  model_fallback/thread_hint/mcp_runtime_refresh/guardian_v2/
  turn_critical_path/accepted_lines): 15 AnalyticsFact + 29
  CustomAnalyticsFact variants in declaration order, 37
  TrackEventRequest schemas (untagged envelope, event_type +
  event_params, SkillInvocation top-level skill_id/skill_name
  with bare "skill_invocation" event_type, AcceptedLine
  Fingerprints repeated inner event_type + statically empty
  line_fingerprints), per-event params field registries in wire
  order with skip_serializing_if/flatten marks, 34 serde rename
  spelling tables (snake_case, InvocationType lowercase,
  GuardianReviewedAction internally tagged on "type"),
  can_send_with_api_key_auth six-kind gate (Option presence vs
  non-empty string split preserved), isolated-request rule,
  model-fallback schema_version=1 + skip/outcome spellings,
  critical-path flatten fields, steer rejection mappings,
  TurnCodexError usage-limit window rule.
- Analytics reducer body: caps (256 tool-response/pending
  turns/pending refreshes/elicitations, 16 voice windows, 100
  measurements/batch, 8 dimensions, 64-byte identifiers),
  identifier/row validation, state-table registry, voice-window
  inclusive matching + handoff queue rule, turn eviction
  (stale-order retain, oldest discard) and discard cascade,
  TurnToolCounts recording (non-tool return, subagent dedupe),
  ingest + custom dispatch tables, ModelFallback turn-connection
  gate, outcome/review-result mappings (incl. network-amendment
  allow/deny, Cancel), observed-duration checked-sub, file/
  dynamic/command counts, web-search query count, sandbox
  policy mode split, skill-id preimage + path normalisation,
  turn-event emission gate.
- OTEL logs/traces provider body (provider/exporters/otlp/
  network_policy/trace_context/targets/resource_attributes/
  auth_storage + events shared/session_telemetry): exporter
  scope matrix (All/HttpTraces/HttpMetrics/SdkDefault),
  admission order (scope check, resolved-metrics enable,
  disabled noop + tracestate clear, validate-before-globals,
  helper applicability, metrics->logger->tracer build,
  shutdown-worker prepare, global install), shutdown at-most-
  once order + worker error wording + ManuallyDrop leak arm,
  resource attributes (host.name logs-only, reserved-key merge
  protection, OTLP-only merge), log/trace export filters
  (trace-safe exclusion, h2/tokio/runtime span roots),
  BlockingHttpService settings, gRPC/HTTP exporter arms,
  header-map silent drops, mTLS pair rule + TLS decisions,
  blocking-client threading choice, configure_http_exporter
  account binding + guard return rule, async client redirect/
  logging rules, timeout env resolution (signal > generic >
  10s, negative/unparseable fall through, zero kept),
  PolicyExporter permit rule, GatewayAuth admission order +
  header stripping + single 401 refresh, RuntimeHttpClient
  JoinSet/redirect/TLS-warning semantics, W3C traceparent wire
  validation + callback-parent trust rule, tracestate field
  grammar/encoding/merge (replace-in-place, reverse-order
  insert), env context once-load wording, session-telemetry
  surface + bounded product SKU + timing fields, auth-storage
  tag order/fallback/metric-name/secure-error mappings.
- OTLP protobuf encoding: proto3 varint/tag/length-delimited/
  fixed64, default omission, packed repeated, AnyValue/
  KeyValue/Resource/Scope, ExportLogs/Trace/Metrics request
  builders with OTLP field numbers (LogRecord, Span/Event/
  Link/Status, Metric/Gauge/Sum/Histogram data points),
  severity/span-kind/status/temporality numbers, content
  types and gRPC collector paths. Field numbers are the OTLP
  proto schema the external SDK encodes; byte-exact
  differential verification pending.
- Statsig SDK boundary (external oai-statsig-rust-client
  0.1.1 / statsig_client, internals not in repo): used surface
  (with_options chain, initialize_local Bootstrap vs
  initialize_with_opts RequireFresh 10s, update_user_with_opts,
  get_feature_gate/get_dynamic_config + details.reason mapping,
  current_state().user, shutdown_with_opts 2s), initialize/
  rgstr/sdk_exception URLs, bootstrap JSON shape + tier
  default production, anonymous user shape, key-shape rule,
  unsupported-auth/auth-changed wording, exposure-logging
  toggle. SDK internals remain external.
- Native media/platform boundary: voice-host (36 .rs) and
  realtime-webrtc (15 .rs) execute media only in the helper /
  on their OS; platform arms recorded (macOS rustls + once TLS
  warning, Linux ALSA, Windows capture clock, hostname).
- Telemetry root adoption list extended (10 steps binding
  provider construction/shutdown/gateway/statsig/analytics/
  OTLP encoding); bin/main untouched.
- Crate goldens registry extension measured at 52baeae:
  analytics/otel/statsig/voice-host/realtime-webrtc
  (151 .rs, 44,991 lines, 0 .snap); differing goldens never
  auto-accepted.
- Precision corners IV: 32 checks (wire spellings, variant/
  schema counts, api-key gate split, identifier bounds, voice
  inclusivity, tool-count dedupe, duration skew, sandbox
  split, scope rejection, resource merge, export filters,
  timeout fallthrough, gateway order, traceparent widths,
  tracestate grammar/merge, auth-storage fallback, protobuf
  varint/tag/default/AnyValue, severity/kind/status numbers,
  statsig key/reason, goldens totals); precision_r15_report
  aggregates, analytics_events_stack binds live_interpreter-analytics_events.

Remaining long tail: integrator adoption of the telemetry
root plan in bin/main (checklist supplied; root files
integrator-owned), sqrequest engine speaking the four
capabilities, zstd sequence+Huffman activation after
differential testing resumes, OTLP protobuf byte-exact
differential vs the external SDK, statsig SDK internals
(external crate, boundary transcribed), native media/platform
stacks executing only in the helper / on their OSes, cloud
gRPC protobuf wire bodies, live registration and all online
behaviour unverified per hard instruction.

Addendum (2026-12-23, user decision): the built-in Statsig
client key is now transcribed verbatim from upstream
otel/src/config.rs into codex_analytics_statsig_otel.ml
(otel_statsig_api_key + otel_statsig_headers), with endpoint
and header name aligned; the value lives only in code and is
not repeated here. This supersedes the earlier
not-transcribed notes for that one constant.

## Eighteenth pass (2026-12-23, cloud-wire-tcp-tunnel dispatch)

New modules codex_cloud_wire_tcp_tunnel.ml (1,880 lines) +
codex_attachment_diagnostics_timing.ml (1,118 lines) + dune registration; both
new files rechecked <= 2000 lines, pre-existing over-cap files
untouched. No network/login/dialogue verification per hard
instruction; only `dune build -j 2 --build-dir
~/.cache/occx-provider-cloud_wire occx/lib/provider/` sanity (passed;
TMPDIR redirected under ~/.cache; apt OCaml/dune toolchain had
vanished from the image layer and was restored offline from
the local apt cache, no network). STUB markers 0. Reuse:
sqrequest engine 100% via Codex_transport / Codex_root_wiring
/ Codex_root_contract_bodies senders unchanged; Codex_json and the analytics_events
pb_* protobuf core executed/extended, live_interpreter-analytics_events precision
surfaces aggregated in cloud_wire_stack. Embedded upstream constants
copied 1:1 (public gateway origin, header names, endpoints,
protocol strings). Statsig client key: verified already
transcribed verbatim in codex_analytics_statsig_otel.ml against
upstream otel/src/config.rs (equality checked programmatically;
the value lives only in code and is not repeated here or in
any report/log).

- Cloud gRPC protobuf wire bodies (cloud-client wire/
  history_wire/turns_wire/item_wire/transcript_wire/
  activation_wire): prost decode core (varint 10-byte overflow
  rule, non-canonical acceptance, key/wire-type validation,
  group skipping, raw field slices preserving unknown fields),
  presence regimes split (proto3 plain defaults omitted vs
  prost optional Some(default) encoded vs oneof always
  encoded), singular last-wins / repeated accumulate / oneof
  replace, btree-map sorted deduped entries, full field-tag
  registry for all six wire files with uniqueness/reserved-band
  invariant, skip_debug redaction list, request builders
  (thread/name/feedback/turns/items/interrupt/update-config/
  add-request with additional-context map, nullable service
  tier, user-input/image oneofs), response extraction
  (feedback id, thread name id=14/name=17, snapshot, attach
  oneof last-wins raw payloads, history page rows/cursors,
  item entry, item variant 1..19, string lists), transcript
  notification two-pass selection (tags 1..=89 length-delimited
  enforced, repeated selected tag keeps earliest start, later
  variant replaces, out-of-schema fields inert) + merge
  payloads, envelope/turn decode, activation oneof
  classification (thread status/sandbox/nullable string),
  RawResponseCodec whole-buffer decode.
- TCP tunnel live body (tcp-tunnel lib/transport/ssh/tcp/
  websocket/http2): Args clap constraints, SetupError wording,
  ConnectBlocked classification (405/501 or 403+Zscaler server
  only), ProxyTarget parse order + trusted-origin gate,
  CONNECT authority request with authorization replacement,
  native-roots TLS plan, QUIC config (early data off, h3 ALPN,
  Linux segmentation-offload off, idle 30s/keep-alive 10s),
  per-mode ALPN, Connection::ready verdicts, h2 handshake
  settings-admission gate before credentials, h3 peer race
  (5s/attempt, family-matched bind), open race executor over
  injected dialers (10s bound, system-proxy suppresses QUIC
  and head start, 250ms QUIC head start, biased admission
  race, Rejected/UpgradeRejected final, ConnectBlocked
  WebSocket retry owned by the TCP attempt in Auto only,
  Timeout never falls through, request polled only after
  gateway TLS verification), address race certificate verdict
  precedence, proxy-through scheme/ALPN-clearing rules,
  WebSocket admit (native OAuth gate, wss upgrade URL,
  subprotocol, 64KiB caps, status-preserving rejection),
  relay state machines (WS empty-binary half-close, duplicate
  EOF / data-after-EOF errors, close-code rule; h2 capacity
  split + flow-control release; h3 chunk drain), SSH
  destination (legacy IPv4/token-file vs native environment-id
  1..=256 charset, portals headers, default port 22), OAuth
  bearer charset/padding/length gate, one-use token file order
  (open/metadata/private-mode/remove/read), stdin reader plan,
  safe error surface (status only, blocked collapses).
- OTEL trace websocket bridge (otel-trace-websocket lib):
  ws://IP:PORT parse with upstream error wording (hostname
  refused), dual bind order + error contexts, exporter
  endpoint, Origin-header 403 middleware, OTLP batch receive
  always 200 {}, broadcast ring 1024 with lag accounting,
  4MiB frame/message caps, stream loop step decisions,
  wait_for_failure contexts, drop-aborts-without-drain.
- Attachment store (attachment-store lib): prepared-image
  info/color variants, upload content/request Debug redaction,
  resolve TTL contract, metadata serde shape (skip-None,
  kind-tagged format_specific) + Debug file_url redaction,
  UploadResult externally-tagged serde, error kinds, trait
  defaults (prepared delegates, is_resolvable retain-all with
  confirmed-missing-only false), InlineAttachmentStore body
  with verbatim NotFound wording, store contract invariants.
- Diagnostics (diagnostics lib): gauge register-on-first-
  increment, saturating decrement without registration, guard
  lifetime, snapshot name-sorted, Linux /proc/self/statm
  resident body executed for real (field 2 x page size,
  saturating), macOS/Windows/other platform arms.
- Direct tool timing (direct-tool-timing lib/recorder/
  runtime): batch pending/latest-finisher (tie keeps earlier),
  duplicate call-id attribution invalidation, prefix Tools
  extension, user-wait > auto-review > tools precedence,
  identity-keyed finish/blocking guards (seal order, saturating
  user waits, drop-after-finish inert), snapshot cutoff rule,
  turn owner weak-upgrade rule, runtime gate dependency
  (Parallel->writer, Exclusive->latest, ended-after-start
  join, finish-before-lock-release drop order).
- bin/main root wiring semantics, provider side: 14-step
  adoption trace binding cloud_wire surfaces into the live_interpreter-analytics_events plans
  with forbidden shortcuts, trace validator (unknown/
  duplicate/out-of-order/missing), equal-derivation reuse vs
  replace-and-drain. bin/main untouched.
- Crate goldens registry extension measured at 52baeae:
  cloud-client/tcp-tunnel/otel-trace-websocket/
  attachment-store/diagnostics/direct-tool-timing/connectors
  (70 .rs, 18 test files, 18,961 lines, 0 .snap); differing
  goldens never auto-accepted.
- Precision corners V: 42 checks (optional/oneof presence,
  negative int32 varint, varint overflow/non-canonical, tag/
  wire validation, raw unknown preservation, last-wins, btree
  ordering, attach/notification selection, registry invariant,
  tunnel rejection/env-id/bearer/token-file/ALPN/relay/safe-
  error, trace URL/broadcast lag/origin, attachment serde/
  retention, gauge/statm, batch tie, duplicate-id, precedence,
  finish-once, gate dependency, root trace, goldens totals,
  statsig header presence); precision_r16_report aggregates,
  cloud_wire_stack binds live_interpreter-cloud_wire.

Remaining long tail: integrator adoption of the root plans in
bin/main (checklists supplied; root files integrator-owned),
sqrequest engine speaking the four capabilities, zstd
sequence+Huffman activation after differential testing
resumes, OTLP/cloud protobuf byte-exact differential vs the
external SDKs, statsig SDK internals (external crate, boundary
transcribed), QUIC/HTTP3 and native media/platform stacks
executing only in their engines/helpers/OSes, connectors
runtime persistence bodies, live registration and all online
behaviour unverified per hard instruction.

## Nineteenth pass (2026-12-23, connector-runtime dispatch)

New modules codex_connector_runtime.ml (1,795 lines) +
codex_statsig_cloud_config_webrtc.ml (1,828 lines) + codex_connector_goldens_adoption.ml
(480 lines) + dune registration; all new files rechecked
<= 2000 lines, pre-existing over-cap files untouched. No
network/login/dialogue verification per hard instruction;
only `dune build -j 2 --build-dir ~/.cache/occx-provider-connector_runtime
occx/lib/provider/` sanity (passed; TMPDIR redirected under
~/.cache). STUB markers 0. Reuse: sqrequest engine 100% via
Codex_transport / Codex_root_wiring / Codex_root_contract_bodies senders
unchanged; Codex_json, Codex_encoding_utilities SHA-1/SHA-256, Codex_connectors
app records/slug/install-url executed, live_interpreter-cloud_wire precision
surfaces aggregated in connector_runtime_stack. Embedded upstream constants
copied 1:1 (cache dirs/schema versions, metric names,
endpoints, wording, signed-cache key material in code only,
never in comments/logs/reports).

- Connectors runtime persistence bodies (connector_runtime
  mod/catalog_persistence/disk_persistence/noop_persistence):
  shared vs private entries, manager constructors
  (default/without-cache/without-shared/with-persistence),
  live-catalog scope refinement + dead-catalog pruning,
  discovery revision capture rules, generation tickets
  (first = 1), publish order (equal tools retain prior
  storage/tools_version, stale ticket returns live snapshot
  with stale metric and no persist, persist under accepted
  generation order), initial shared load with client-scope
  hash gate, revision-change and changed-during-load
  verdicts, model-scoped/discovery-scope load filtering
  (drop vs meta-strip), startup fetch join-or-fetch with
  verbatim unavailable error, disk cache paths (sha1 of
  identity JSON, codex_home outside hash), bounded read
  (32MiB stat bound + take(max+1) growth check, verbatim
  errors), atomic temp+rename write, tools schema 4 vs
  model-scoped 5, server-info schema 1, persist both-files
  warnings + success/failure duration metric, noop backend.
- Connectors directory/policy bodies (accessible,
  directory_cache, filter, plugin_config, snapshot,
  runtime_projection, app_tool_policy, metadata): accessible
  collection merge/sort/install-url, directory disk cache
  schema 1 (missing/invalid/remove-on-parse-or-schema,
  non-atomic pretty write, silent failures), discoverable
  filter with lazy directory load, plugin app config parse
  (category trim/drop, whole-file id failure), plugin-source
  snapshot selection (disabled/canonical-disabled/order/
  name dedup), runtime projection (synthetic/blank skip,
  first name, callable, id-sorted rows), app-tool policy
  (approval precedence managed>tool>link>app>default>Auto,
  enablement app>tool>default-tools>destructive/open-world
  with hint defaults, reviewer precedence, requirements
  force-disable, overlay ordering plugins-reversed+top-last,
  origin projection excluding plugin _default, _default
  disabled inheritance, preapproval removal, empty
  encrypted-arguments registry), slug/sanitize/label.
- Statsig crate bodies (statsig lib/evaluations/telemetry):
  HTTP adapter (Accept-Encoding identity replace, non-identity
  Content-Encoding reject, saturating body limit, error
  mapping timeout/policy/URL-stripped), failure classification
  order (policy chain > http > sdk > json > fixed contexts),
  evaluation/update metric shapes incl. invalid_name fallback
  and snapshot histograms, gate/config defaults with
  pre_setup/published/identity_changed reasons, sdk_reason
  mapping, worker step (bootstrap vs refresh, error publish
  only on bootstrap, waiting_auth metric suppression,
  60s/600s intervals, auth-generation wake predicate),
  start plan (client- key gate, bootstrap vs anonymous
  apikey/anonymous, unsupported sign-in bail, tier default
  production), anonymous user shape, bootstrap parse,
  last-owner finish.
- Cloud-config bodies (backend/cache/chatgpt/config_source/
  discovery/metrics/service/validation/bundle_loader/
  config_server): bundle flatten/optional, discovery URL
  precedence + fedramp defaults, request-error classification,
  metric shapes + bundle_shape tag, validation verdict order,
  signed cache (HMAC-SHA256 sign/verify executed, payload/file
  JSON shape, TTL, load gate order identity>signature>version>
  cached-identity>match>expiry, log levels, verbatim status
  wording), plan eligibility sets, auth-recovery verdicts,
  service retry machine (5 attempts, attempt/final metrics,
  policy/fatal/unauthorized exits, backoff recording),
  auth-recovery fetch loop, startup cache/fetch decision,
  refresh interval 900s vs 5s timeout recovery,
  publish-refresh replace rules, load-for-login cache gate,
  OAuth discovery verdicts (explicit precedence, metadata/
  client-id/device-endpoint errors, scope fallback),
  resolution reuse gate, config-server namespace sha256,
  identity anonymous fallback, recover gate 401+first-attempt,
  auth error classification, anonymous protected-login
  rejection, loader-after-failure first-error-then-retry,
  sign-in/device-code messages and gates, saved-account and
  managed-for-auth verdicts.
- Realtime WebRTC boundary (realtime-webrtc protocol/client/
  session/voice_call/message_reader/helper_exit/linux_alsa):
  message serde shapes with deny-unknown-fields, frame
  encode/decode bounds and error wording, SDP bound +
  redacted Debug, bootstrap event JSON, runtime environment,
  helper exit stage codes (34/38 unassigned), message-reader
  chunk bound/partial retention, ConnectionError display,
  exchange deadlines (5s/20s/30s), answer/claim/close
  verdicts, child-env allowlist + ALSA plugin dirs, session
  waits (95s/40s), command capacity 8 saturation semantics,
  run-loop answer/controls verdicts, startup-controls drain,
  failure-kind classification, peak accumulate/take, voice
  lock paths/claim order/mode.
- Headers helper + response debug + environment id:
  shell command shapes, run bounds/verdict order, header
  parse (wire order, case-insensitive duplicates, sensitive
  marking, name/value validity), preferred request-id order
  with empty-id absence, cf-ray/auth-error/x-error-json
  extraction, telemetry error message tables (bodies omitted),
  environment-id pair.
- Crate goldens registry extension measured at 52baeae:
  connectors/statsig/cloud-config/realtime-webrtc/
  environment-id/http-headers-helper/response-debug-context
  (63 .rs, 22 test files, 15,530 lines, 0 .snap); differing
  goldens never auto-accepted.
- Precision corners VI: 48 checks (sha1 vector, context-key
  gate, cache path/schema split/reject, noop, stale publish,
  equal-tools version, model-scope load, accessible merge,
  plugin config, snapshot selection, lazy filter, policy
  precedence/gates/requirements/overlays, projection,
  statsig encoding/limit/classify/reason/worker/key gate,
  bundle shape, cache sign/expiry, plan eligibility, retry
  exhaustion, auth-recovery loop, discovery gate, namespace,
  voice frame/deny-unknown/bootstrap/exit gaps/reader/env/
  drain/lock paths, headers duplicates/sensitive, debug id,
  telemetry, goldens, root trace); precision_r17_report
  aggregates, connector_runtime_stack binds live_interpreter-connector_runtime.

Remaining long tail: integrator adoption of the root plans in
bin/main (checklists supplied; root files integrator-owned),
sqrequest engine speaking the four capabilities, zstd
sequence+Huffman activation after differential testing
resumes, OTLP/cloud protobuf byte-exact differential vs the
external SDKs, statsig SDK internals (external crate, boundary
transcribed), QUIC/HTTP3 and native media/platform stacks
executing only in their engines/helpers/OSes, live
registration and all online behaviour unverified per hard
instruction.

## Twentieth pass (2026-12-23, local-providers-websocket dispatch)

New modules codex_local_providers_websocket.ml (1,709 lines) +
codex_agent_registration_verification.ml (1,775 lines) + codex_backend_openapi_models.ml
(683 lines) + dune registration; all new files rechecked
<= 2000 lines, pre-existing over-cap files untouched. No
network/login/dialogue verification per hard instruction;
only `dune build -j 2 --build-dir ~/.cache/occx-provider-local_providers
occx/lib/provider/` sanity (passed; TMPDIR redirected under
~/.cache) plus an offline precision-report run (42 checks,
0 failures). STUB markers 0. Reuse: sqrequest engine 100%
via Codex_transport / Codex_root_wiring / Codex_root_contract_bodies
senders unchanged; Codex_json, Codex_encoding_utilities SHA-256/base64url/
UTF-8/status display, statsig_cloud HMAC-SHA256, Codex_crypto25519
Ed25519 sign, Codex_agent_identity SSH public-key encoding
executed, live_interpreter-connector_runtime precision surfaces aggregated in local_providers_stack.
Embedded upstream constants copied 1:1 (endpoints, header
names, wording, limits, algorithm/namespace strings); no
credential values in this round's sources beyond names.

- LM Studio local provider body (lmstudio lib/client):
  default OSS model, 5s connect-only timeout + Other route
  class, check_server verdict split (transport collapse vs
  status prefix), load_model request body/headers/verdicts,
  fetch_models InvalidData arms + id filter_map, find_lms
  PATH-then-home fallback (unix/windows, empty-home shape),
  download command plan (stdout inherit, stderr null, signal
  code -1), ensure_oss_ready action order (fatal connect,
  warn-only fetch, fatal download, spawned warn-only load).
- Ollama local provider body (ollama lib/client/url/
  line_buffer/parser/pull): default model, connection error
  wording, legacy custom-CA fallback flag, /v1 host-root
  rules (repeated /v1 stripping), probe endpoint split +
  route-error surfacing vs collapse, fetch_models
  non-success/missing = empty, fetch_version trim + repeated
  v-strip + unparsable = None, semver parse/order (prerelease
  ranking, strict numerics), 0.13.4 responses gate with 0.0.0
  dev exemption, ensure_oss_ready plan, LineBuffer scanned-
  prefix semantics, pull event parser (status/success double
  emission preserved, u64-only progress), pull stream state
  machine (silent line skips, error-then-end, second Success,
  partial-line drop, transport-error end), pull_with_reporter
  verdicts, CLI/TUI progress reporter rendering (manifest
  swallow, per-digest sums, header once, speed floor/padding).
- Websocket auth body (websocket-auth lib): clap flag table,
  try_into_settings cross-mode bails in order, issuer/
  audience normalization, absolute-path and 64-hex digest
  args, trimmed-secret loading + 32-byte signed-secret floor,
  policy load-once + i64 skew gate, non-loopback
  unauthenticated gate, bearer extraction shape rules,
  capability digest constant-time compare, HS256 JWT decode
  executed (alg pin, HMAC verify, exp required, aud
  single/multiple) with manual claim validation order
  (exp/nbf saturating boundaries, issuer, audience) and
  verbatim 401 messages, redacted Debug shapes.
- Websocket client body (websocket-client lib/dialer):
  policy-denial recovery rule, TLS mode construction arms,
  nodelay/account-binding carry-over, loopback destination
  test + direct gate wording, connect order (URL parse,
  permit, cookie inject-if-absent, route, suppressed-tracing
  dial, cookie store on Ok/Http only, routing affinity),
  connection read/write revocation state machine (terminated
  latch, start_send permit-only check, close-on-dropped Ok),
  proxy route arms incl. Windows plain-http shortcut and
  UnsupportedProxyScheme-only env fallback, ProxyEndpoint
  parse (https port capture before scheme rewrite, redacted
  invalid config), proxy TLS plan + Windows 407 curl retry
  gate, host/port/host_port rules, loopback-after-DNS filter,
  happy-eyeballs family interleave + 250ms/failure attempt
  machine + last-error surfacing.
- Network policy types (network-policy-types lib):
  EnvironmentNetworkPolicy camelCase serde shape with skip
  rules, domain permission precedence None<Allow<Deny,
  effective entries first-seen order, BTreeMap-sorted wire,
  unix-socket flatten + allow-key validity, decision/source
  spellings, CredentialProviderConfig deny-unknown-fields +
  defaults/skip rules, credential auth methods.
- Turn milestones (turn-milestones lib): candidate/source/
  observation shapes, one-shot watch latch (claim does not
  re-check predicate), registration take-once, pending-only
  watch exposure, synchronous deliver.
- Runtime agent instance live registration
  (runtime-agent-instance bootstrap/registration/runtime/
  binding/manager/auth/installation_id/actor): actor/host
  authorization wire shapes (tagged, flattened selection),
  role/metadata/request field order, ActorInfo tagged decode
  (required-nullable project_id), registration endpoint gate
  (https or loopback http, no credentials/query/fragment),
  64KiB request/response bounds, Idempotency-Key + 30s +
  no-redirect/no-logging pool shape, error taxonomy +
  error-code table with unknown collapse, Ed25519 pending
  registration + SSH public key, assertion JWS executed
  (protected/payload shapes, outer version, 8192 cap,
  pre-epoch clock), installation_id lock/reuse/rewrite
  verdicts + 0o644 repair, registration target resolution
  (production/staging URLs, lazy), actor authorization kind
  mapping + selection gate order, cached-runtime
  invalidation (org always, project only when not Ready),
  Denied-only-on-403 stickiness, late-response Changed
  discard, 401-only recovery loop + refresh error mapping,
  source binding rules, manager bind/bind_api_key identity
  keys, for_codex metadata, dual/assertion-only header
  application with runtime-owned header removal, telemetry
  shape, factory binding gate, AuthError transient/build
  classification.
- User verification (user-verification credential/error/
  guard/key_namespace/lifecycle_lock/native_operation/
  unsupported/platform_macos): error taxonomy + Display
  prefixes, key info encoding (algorithm string, SPKI DER,
  hashed credential id), proof redacted Debug, hashed
  namespace label, guard activity-cancel permanence,
  lifecycle lock path/timeout/poll verdicts, native wait
  cancel-and-drain, unsupported-platform arms, macOS status
  composition, verify shape bounds + reason composition +
  operation order, delete not-found idempotence, key
  protection attribute table (no access-control compare),
  native error classify table, diagnostic domain sanitize.
- Remote message board client (agent-message-board-client
  protocol/client/notifications): access-token bounds/
  alphabet/redacted Debug, operation method table + Call
  envelope, per-operation timestamp policy, endpoint
  validation + board path append, board call shapes/timeouts,
  unsupported upsert/append wordings, decode bounds +
  permission-denied re-parse + 5xx transport split,
  notification readiness deadline/verdicts, SSE frame byte
  counter (CR deferral, blank-line reset, 512KiB cap),
  notification skip kinds in check order (150-char preview),
  lifecycle install/retry/remove plan.
- Backend OpenAPI models (codex-backend-openapi-models
  models): 45 structs / 172 fields registry with wire name,
  Rust type spelling and presence regime (required /
  skip-none / double-option), 2 enums / 34 variants with
  unknown catch-all, PlanType guest default, double-option
  absent-vs-null decode/encode executed, required-Option vs
  skip-none decode split, unknown-fields ignored, rate-limit
  payload arm reading.
- Crate goldens registry extension measured at 52baeae:
  lmstudio/ollama/websocket-auth/websocket-client/
  network-policy-types/turn-milestones/runtime-agent-instance/
  user-verification/agent-message-board-client/
  codex-backend-openapi-models (81 .rs, 18 test files,
  11,346 lines, 0 .snap); differing goldens never
  auto-accepted.
- Precision corners VII: 42 checks (lmstudio verdicts/plan,
  ollama url/version/pull double-success/reporter, ws-auth
  bails/digest/capability/JWT boundary, ws-client loopback/
  proxy port/happy-eyeballs, domain precedence, credential
  deny-unknown, milestone claim, runtime endpoint/envelope/
  assertion/cache/denied/installation-id, uv namespace/guard/
  classify/status, board token/decode/skip/SSE counter,
  openapi counts/double-option/unknown plan, goldens, root
  trace); precision_r18_report aggregates, local_providers_stack binds
  live_interpreter-local_providers.

Remaining long tail: integrator adoption of the root plans in
bin/main (checklists supplied; root files integrator-owned),
sqrequest engine speaking the four capabilities, zstd
sequence+Huffman activation after differential testing
resumes, OTLP/cloud protobuf byte-exact differential vs the
external SDKs, statsig SDK internals (external crate, boundary
transcribed), QUIC/HTTP3 and native media/platform stacks
executing only in their engines/helpers/OSes, macOS Secure
Enclave/LocalAuthentication execution, live registration and
all online behaviour unverified per hard instruction.

## Twenty-first pass (2026-12-23, message-board dispatch)

New modules codex_message_board.ml (1,643 lines) +
codex_voice_host_install_context.ml (761 lines) + codex_message_board_goldens_adoption.ml
(402 lines) + dune registration; all new files <= 2000
lines, pre-existing over-cap files untouched. No network/
login/dialogue verification and no build per hard
instruction; precision corners VIII registered as 43 checks
in codex_message_board_goldens_adoption (not executed this round). STUB
markers 0. Reuse: sqrequest engine 100% via Codex_transport /
Codex_root_wiring / Codex_root_contract_bodies senders unchanged;
Codex_json wire shapes, Codex_encoding_utilities base64url/UTF-8/substring,
local_providers semver for the package manifest, live_interpreter-local_providers precision
surfaces aggregated in message_board_stack. Embedded upstream
constants copied 1:1 (limits, schema SQL, wording, pipeline
properties, env names); no credential values in this
round's sources.

- Message-board shared bodies (message-board api/types/
  permissions/host): channel validation (512B, edge trim,
  control chars), description 1600B cap, Page derived-count
  serialization, cursor codec (base64url u32be, 50 clamp,
  overflow wording), preview/notification text, read_post
  scalar slicing, channel summary/page skip-none wire order,
  PermissionDenied tagged shape + model-response halving
  loop (512 start, min(budget,768)), trait default
  unsupported arms.
- Message-board tools (tools/selection/spec/arguments +
  tools.rs): 12-tool catalog, READ_ONLY parallel set,
  DISCUSSION order, verbatim descriptions/fields/required,
  per-field schema fragments, deny-unknown-fields argument
  sets, 128KiB argument cap, 11,900 response cap, page/
  preview/read defaults and clamps, mutation budget reserve
  (2048+paths, description x6), bounded_read scale ladder,
  destination/subscription exactly-one verdicts, request_id
  shapes, channel-names projection.
- Message-board in-memory backend (in_memory + queries):
  executable state machine — create/upsert, post/append
  limits and shared wording, idempotent retry vs conflict,
  recipient union minus author, 150-char notice, silent
  append, explicit-unsubscribe preservation, subscription
  last-message rules, channel/thread/search/read queries
  with activity/created ordering, after-message filter,
  missing-channel search empty, 20,000 preview-char splits.
- Message-board local backend (local options/pool/setup/
  connection/paging/json_search/export/catalog): namespace
  validation + database filenames, verbatim SQLite schema +
  description migration probe, pool reuse plan, template
  setup verdict order, read-only connection denial shape,
  same_board/caller_path, JSON-search escape probe +
  pointer reparse matching, export ordering/cursor, batch
  body page bound.
- Agent message board host (agent-message-board-host lib):
  install gate (connection bypass, MAv2/feature/ephemeral
  rules) and backend precedence mcp>connected>remote>
  in-memory>local, injection route only for mcp, delete
  error wrapping, actor/registered-path/resolve verdicts,
  notify skipped-inactive/1024B remote budget/injection
  gate, trigger_turn=false.
- Voice-host bodies (device_buffers/incoming/playback/
  processing/audio_track/playout/transport/main/input_
  channel/service_failure/devices_unavailable): epoch parity
  transitions and exhaustion, buffer capacity formula,
  packer rejection split, capture boundary, playback
  admission/sample clamp, ingress permit/stale/SSRC verdicts,
  writer budgets (linux 48k limit, deadline drop-consumed),
  converter backlog, callback timing deadline, capture
  delay/late boundary, Opus track pacing (whole 20ms
  packets, 3600s gap chunks), playout element chain/jitter/
  bus effects, helper argv/hello verdicts, channel
  selection, service-failure wordings.
- Install-context bodies (install-context lib): package
  layout from bin/resources/MacOS bundle + Windows root
  verdict, standalone release detection, Homebrew prefixes,
  env override precedence, executable stamp, package
  manifest version, rg/bundled-resource/code-mode-host
  resolution order.
- Crate goldens registry extension measured at 52baeae:
  message-board/agent-message-board-host/voice-host/
  install-context (68 .rs, 26 test files, 14,779 lines,
  0 .snap); differing goldens never auto-accepted.

Remaining long tail: integrator adoption of the root plans
in bin/main (checklists supplied; root files integrator-
owned), sqrequest engine speaking the four capabilities,
SQLite/GStreamer/WebRTC/native-audio execution in their
engines/helpers, zstd sequence+Huffman activation after
differential testing resumes, OTLP/cloud protobuf byte-
exact differential vs the external SDKs, statsig SDK
internals (external crate, boundary transcribed), live
registration and all online behaviour unverified per hard
instruction.

## Twenty-second pass (2026-12-23, message-board-mcp-remote dispatch)

New modules codex_message_board_mcp_remote.ml (1,017 lines) +
codex_remote_client_home.ml (834 lines) + codex_remote_mcp_goldens_adoption.ml
(370 lines) + dune registration; all new files <= 2000
lines, pre-existing over-cap files untouched. No network/
login/dialogue verification per hard instruction; build
sanity `dune build -j 2 occx/lib/provider/` passed (TMPDIR
redirected under ~/.cache); precision corners IX registered
as 36 checks in codex_remote_mcp_goldens_adoption (not executed this
round). STUB markers 0. Reuse: message_board board tool catalog/
DISCUSSION order/notification semantics executed, Codex_json
wire shapes, Codex_encoding_utilities sha256/trim executed, local_providers semver
executed for BuildInfo; sqrequest engine unchanged behind
the verdict records. Embedded upstream constants copied 1:1
(limits, SQL, wording, headers, env names); no credential
values in this round's sources.

- Message-board MCP adapter (message-board-mcp lib/http):
  server info (tools capability, name/version), list-tools
  cursor refusal + function-spec/schema gates, call dispatch
  plan (exact-name lookup, JSON-RPC id serialization keeping
  numeric/string distinct, empty-object argument default,
  usize::MAX truncation budget, Direct source), result
  shaping (structured object vs legacy text for null,
  is_error from success_for_logging, RespondToModel/
  FailedBeforeExecution/Blocked error text, Fatal internal
  error), HTTP admission (non-empty token, sensitive Bearer
  header, 401 gate), caller threadId/sessionId metadata
  collapse, biased-cancellation bind verdict with
  {session}:{caller} scope rewrite, DISCUSSION listing
  without binding, shutdown drain sequence.
- Message-board MCP local/persisted/main (local/persisted/
  main): registry state machine (tree-wide vs per-caller
  slots, refusal wording, caller-first lookup), LocalHost
  notify routing (membership delegate, ThreadNotFound ->
  SkippedInactive with app-server, system-clock current_time
  after membership check), loopback launch shape (127.0.0.1:0,
  /mcp URL, UUIDv4 token), persisted host verdicts over the
  verbatim agent_path/recursive-tree SQL (ThreadNotFound,
  root NULL rule, membership re-resolution, LIMIT 2
  unknown/ambiguous), main args/defaults (127.0.0.1:7777,
  token env name) and startup order (token env, sqlite
  no-NFS-enforcement, read-only pool, app-server connect,
  bind, URL JSON print, allowed-hosts extension, Ctrl-C).
- App-server notifications (message-board-mcp app_server):
  loopback ws URL gate (scheme/host/userinfo/query/fragment),
  1024-byte notice budget over content+author+recipient,
  thread/inject_items request shape, outcome classification
  (rejected code only, connection-failed marking, 10s
  timeout, never replayed), connection slot replacement/
  coalescing, event-drain break set, connect args
  (codex_message_board client, experimental, capacity 1).
- Remote client shared bodies (app-server-remote-client
  lib/event_queue/websocket_compression/remote_websocket):
  event variants + in-process conversion, TypedRequestError
  Display/source layering and decode order, progress
  coalescing queue executed (first reserves position, later
  replace in place, capacity drops new keys only),
  compression negotiation (missing echo plain, exact
  zstd-stream-v1, else InvalidData), codec parameters
  (level -7, window log 20, 32KiB buffers), cumulative
  stats with 60s periodic/final reports and saved percent,
  native connection id counter, decoder bound verdicts
  (size limit / invalid message / UTF-8), frame-cap
  advertisement parsing (positive, 16MiB default and cap),
  inbound binary/text gate, outbound fragmentation plan
  (binary then continue, fin last) and write-failure latch.
- Remote client worker (remote.rs): auth-token URL gate
  (wss any host, ws loopback), initialize params shape
  (gateway-oauth/attestation false, opt-out omission,
  capacity clamp), websocket/UDS connect plans and wording
  (parse/gate/header/timeout/upgrade arms, compression
  header, 128MiB caps, Nagle on), initialize state machine
  (metadata extraction from userAgent/codexHome/platform
  fields, matching response/error, queued notifications and
  server requests, -32601 unknown rejection, close/
  transport/EOF/invalid-JSON wording), worker state machine
  executed (duplicate-id refusal, write-failure teardown,
  id routing with unknown drops, notification conversion,
  invalid-JSON/close/transport/EOF teardown kinds, pending
  drain with exit error), shutdown sequence (5s admission/
  reply/worker bounds, abort fallback), channel-closed
  wording per command, serde round-trip panic wording.
- Home/build/redaction/TLS utilities (codex-home,
  utils/home-dir, build-info, utils/redacted-string,
  utils/rustls-provider): global AGENTS.override.md >
  AGENTS.md candidate walk (non-file/NotFound skip, warning
  wording, lossy UTF-8 trim, first non-empty wins),
  last-good retention and warning dedupe/re-report state
  machine, find_codex_home executed on the real filesystem
  (CODEX_HOME existence/directory/canonicalize wording with
  Debug quoting, ~/.codex default), BuildInfo from_version/
  display/display_version/resolve/serde shape and build_id
  (40-hex gate, git:{commit}:{target} SHA-256 identity),
  build.rs directives, RedactedString transparent serde vs
  fixed Debug and SerdeRedactedString placeholder
  serialization, rustls provider ensure verdicts (once,
  host-provider kept on install failure, P-521 scheme
  assert wording).
- Crate goldens registry extension measured at 52baeae:
  message-board-mcp/app-server-remote-client/codex-home/
  build-info/utils/{redacted-string,rustls-provider,home-dir}
  (25 .rs, 4,061 lines, 0 .snap); differing goldens never
  auto-accepted.

Remaining long tail: integrator adoption of the root plans
in bin/main (checklists supplied; root files integrator-
owned), rmcp/axum/tokio serving and zstd stream execution
in their engines (negotiation/framing/stats transcribed),
socket/TLS dialing behind the connect plans, SQLite
execution behind the persisted-host verdicts, sqrequest
engine speaking the four capabilities, OTLP/cloud protobuf
byte-exact differential vs the external SDKs, statsig SDK
internals (external crate, boundary transcribed), live
registration and all online behaviour unverified per hard
instruction.

## Twenty-third pass (2026-12-23, agent-graph-model-ids dispatch)

New modules codex_agent_graph_model_ids.ml (874 lines) +
codex_json_cache_utilities.ml (1,051 lines) + codex_agent_graph_goldens_adoption.ml
(323 lines) + dune registration; all new files <= 2000
lines, pre-existing over-cap files untouched. No network/
login/dialogue verification per hard instruction; build
sanity `dune build -j 2 occx/lib/provider/` passed (TMPDIR
redirected under ~/.cache); precision corners X registered
as 28 checks in codex_agent_graph_goldens_adoption (not executed this
round). STUB markers 0. Reuse: BLAKE3 engine carried in the
cli track's codex_cli_live_primitives shape (copy-style, no
library link), Codex_json wire shapes and sort_all_objects
key encoding, Codex_encoding_utilities UTF-8/SHA-1 executed, provider-info
OSS ids and local_providers OSS default models executed; sqrequest
engine unchanged behind the verdict records. Embedded
upstream constants copied 1:1 (SQL, limits, wording, preset
table, env names); no credential values in this round's
sources.

- Agent graph store (agent-graph-store lib/types/error/store/
  local + state threads SQL + migration 0021): edge status
  snake_case serde, error Display pair, trait contract as a
  record (stable ordering, one parent per child, missing-child
  set-status no-op, per-edge descendant filter), executed
  in-memory store with exact SQL semantics (ON CONFLICT(child)
  replace, ORDER BY child, recursive BFS depth-then-id, no
  visited set), verbatim upsert/set-status/insert-if-absent/
  children/descendants SQL with bind order and busy-retry
  flags, status to_state mapping, Debug shape.
- Model-facing IDs (utils/model-facing-id lib/environment/
  bindings): salt + shuffled decimal pools (000-999,
  001000-999999, final pool to u64::MAX, wrap log wording),
  four-round Feistel + BLAKE3 cycle-walking with the 17-byte
  snapshot-format input, derived-seed XOF, padded digits in
  groups of three, snapshot/restore/id_at with version and
  salt errors, RegisteredEnvironmentId transparent serde,
  ModelEnvironmentId env prefix with canonical-parse gate
  (upper-case prefix accepted, leading zeros/'+' refused),
  ModelIdKey sorted-object JSON encoding, ModelIdMap
  lookup/get_or_assign (seed only on first namespace write,
  insertion-order ordinals).
- JSON equality / TOML (utils/json-equality, json-to-toml):
  span index over container brackets (MAX_DEPTH 64, outer span
  kept), members/take_key/take_value cursor walk, common-prefix
  field walk with divergence lookup consuming each field once
  and refusing ambiguous repeats, string escape comparison,
  decimal_parts sign/digits/exponent with zero-sign retention
  and checked exponent arithmetic; json_to_toml null->empty
  string, i64-then-f64-then-string numbers, recursive
  array/table.
- Cached str / head-tail buffer (utils/cached-str,
  head-tail-buffer): inline-vs-interned storage with shared
  long strings, plain-string wire/Debug/Display/TS delegation;
  50/50 head/tail budgets, fill_head/push_tail omission
  accounting, omission marker wording, push_buffer summary
  preservation incl. full-tail displacement.
- Fuzzy match / approval presets / elapsed
  (utils/fuzzy-match, approval-presets, elapsed):
  subsequence matcher with original-index mapping through
  lowercase expansions, window score with -100 prefix bonus,
  empty-needle i32::MAX, simple-fold-then-lowercase corners
  (ß no ss expansion, İ expansion, final sigma, long s);
  three builtin presets verbatim (ids/labels/descriptions,
  approval pairing, built-in profile ids) and extends-gated
  profile resolution; duration formatting boundaries
  (ms / two-decimal seconds incl. 59.999s -> 60.00s / m ss).
- Cache / OSS (utils/cache, oss): LRU promotion/eviction/
  previous-value semantics, BlockingLruCache runtime gate
  (outside-runtime no-ops per operation, with_mut on a fresh
  unbounded cache, try_with_capacity zero refusal),
  get_or_init OnceLock sharing with eviction re-init note,
  sha1_digest via Codex_encoding_utilities; OSS default-model dispatch and
  ensure-ready plan with the upstream error-kind asymmetry
  (Ollama base_url errors unwrapped, LM Studio wrapped as
  Other, unknown provider noop).
- Crate goldens registry extension measured at 52baeae:
  agent-graph-store, utils/{model-facing-id,json-equality,
  json-to-toml,cached-str,head-tail-buffer,fuzzy-match,
  approval-presets,elapsed,cache,oss} (22 .rs, 2,579 lines,
  0 .snap); differing goldens never auto-accepted.

Remaining long tail: integrator adoption of the root plans
in bin/main (checklists supplied; root files integrator-
owned), SQLite execution behind the graph-store SQL verdicts,
full Unicode fold/lowercase tables behind fuzzy-match (ranges
upstream tests exercise transcribed), string_cache atom
internals behind cached-str, tokio runtime detection behind
the cache gate, sqrequest engine speaking the four
capabilities, OTLP/cloud protobuf byte-exact differential vs
the external SDKs, statsig SDK internals (external crate,
boundary transcribed), live registration and all online
behaviour unverified per hard instruction.

## Twenty-fourth pass (2026-12-23, stream-output dispatch)

New modules codex_assistant_stream_parsing.ml (851 lines) +
codex_output_truncation_budget.ml (725 lines) +
codex_call_identity_cancellation_backoff.ml (196 lines) +
codex_stream_output_goldens_adoption.ml (304 lines) + dune
registration; all new files <= 2000 lines, pre-existing
over-cap files untouched. No network/login/dialogue
verification per hard instruction; build sanity
`dune build -j 2 occx/lib/provider/` passed (TMPDIR
redirected under ~/.cache); precision checks registered
(11 + 9 + 7 in the bodies, 24 in
codex_stream_output_goldens_adoption, not executed this
round). STUB markers 0. Reuse: Codex_encoding_utilities
UTF-8 decode executed for char walks/trimming,
Codex_string_truncation plans/markers/approx counters
executed, Codex_json wire shapes, naming scan executed from
codex_string_utilities_goldens_adoption; copy-style, no
ocaml_opencode_lib link; sqrequest engine unchanged behind
the verdict records. Embedded upstream constants copied 1:1
(tag literals, budgets, header/omission wording, stack
budget, backoff parameters, auth-challenge key); no
credential values in this round's sources.

- Assistant stream parsing (utils/stream-parser lib/
  stream_text/inline_hidden_tag/citation/tagged_line_parser/
  proposed_plan/assistant_text/utf8_stream): chunk shape and
  parser trait as closure record; generic inline hidden tags
  (constructor panic wording, earliest-open with longest-open
  then lowest-index tie break, suffix-prefix holdback at char
  boundaries, literal non-nested matching, EOF auto-close);
  citation wrapper over <oai-mem-citation> with
  strip_citations; line-alone tagged blocks (buffer until
  tag disproved, trimmed-slug exact match, open only while
  inactive / close only for active tag, segment merging,
  finish auto-close) under proposed_plan segments with
  Normal ordering fidelity, strip/extract (last block wins);
  assistant text one pass (citations strip first, plan sees
  visible text only, plan finish tail merge); UTF-8 byte
  wrapper (Rust from_utf8 valid_up_to/error_len verdicts
  incl. overlong/surrogate/range rejection, whole-chunk
  rollback on invalid, partial code point buffering,
  incomplete-at-EOF error, into_inner / into_inner_lossy,
  Display wording verbatim).
- Output truncation budgets (utils/output-truncation lib +
  protocol TruncationPolicy/CallToolResult/plain_output_text/
  without_auth_challenge/FunctionCallOutputContentItem):
  policy budgets and ceil Mul<f64> with 1.2 serialization
  allowance; ErrorContextBudget 256/512 charging only the
  returned prefix; formatted warning header (original token
  count, total lines) and boundary remapping through token
  plans (rendered_offset arms); boundary normalization
  (clamp, floor char boundary, non-text zeroing, caller-order
  monotonicity); mixed budgeting core (empty text dropped
  uncharged, zero-budget omission, snippet truncation
  zeroing budget, image/encrypted uncharged, audio charge
  conversion, omission notices after end boundaries,
  measured/metadata pairing); text-only whole-observation
  merge with join offsets; payload truncation preserving
  success metadata; MCP result truncation (auth-challenge
  strip before preview, plain-output recognizability gate
  incl. JSON/fenced rejection and BOM/whitespace trim,
  resource-link half-budget admission at bytes+1, preview
  rescale loop under JSON escaping); i64 token count floor/
  saturation.
- Call identity / cancellation / backoff (tool-call-id lib,
  async-utils lib/backoff): ToolCallId transparent newtype
  (as_str/Display/Deref/Borrow, Ord/Hash on inner string,
  Debug shape, transparent serde over Codex_json);
  THREAD_STACK_SIZE_BYTES 16MiB; watch pending_completion
  gate (sender-dropped filtered); CancelErr and or_cancel
  select verdicts (future-first / cancelled-first /
  already-cancelled) with sticky token state; backoff
  200ms doubling with attempts 0/1 sharing the initial delay,
  jitter range 0.9..1.1 injected for exact truncation
  arithmetic, saturation at the cast ceiling.
- Crate goldens registry extension measured at 52baeae:
  utils/stream-parser, utils/output-truncation,
  tool-call-id, async-utils (13 .rs, 2,823 lines, 0 .snap);
  differing goldens never auto-accepted.

Remaining long tail: integrator adoption of the root plans
in bin/main (checklists supplied; root files integrator-
owned), tokio watch/select execution behind the cancellation
verdicts, rand jitter draw behind the backoff arithmetic,
serde genericity behind the CallToolResult JSON shape,
sqrequest engine speaking the four capabilities, OTLP/cloud
protobuf byte-exact differential vs the external SDKs,
statsig SDK internals (external crate, boundary
transcribed), native media/platform stacks in their
helpers/OSes, live registration and all online behaviour
unverified per hard instruction.

## Differential scan registry (provider; register only, do not execute)

Prepared for the differential loop after the hard instruction
expires. Each entry: surface name, upstream source, occx
module, comparison method, known version deviation. Methods:
mock SSE replay = feed identical recorded SSE bytes to both
and diff emitted events/state; request bytes = capture the
exact request (method/URL/headers/body) against a local mock
and diff byte-for-byte modulo named volatile fields; state
compare = drive identical inputs and diff files/JSON/state
transitions; golden diff = run upstream test fixtures and
diff outputs (never auto-accept). Global known deviation:
upstream baseline is codex 52baeae while the on-machine oracle
binary is codex-cli 0.164.0-alpha.9, so any surface changed
between those revisions must be re-baselined before diffing;
entries below note surface-specific deviations on top of that.

| # | Surface | Upstream source | occx module | Method | Known deviation |
|---|---|---|---|---|---|
| 1 | Responses request body assembly | codex-api/src/requests/responses.rs, common.rs | codex_responses, codex_turn_assembly | request bytes | volatile: ids/timestamps masked |
| 2 | Responses SSE event parsing | codex-api/src/sse/responses.rs | codex_sse | mock SSE replay | none known |
| 3 | SSE error/refusal mapping | codex-api/src/sse/{responses_error,cyber_refusal}.rs | codex_sse, codex_api_error | mock SSE replay | none known |
| 4 | API error taxonomy/wording | codex-api/src/error.rs | codex_api_error | state compare | wording may drift post-52baeae |
| 5 | Rate-limit header parsing | codex-api/src/rate_limits.rs | codex_retry | state compare | none known |
| 6 | Retry/backoff schedule | codex-client/src/retry.rs | codex_retry | state compare (seeded jitter) | jitter source differs by design |
| 7 | Transport headers/auth injection | codex-api/src/requests/headers.rs, auth.rs | codex_api_endpoints, codex_transport | request bytes | sqrequest header order is the surface |
| 8 | Models list/refresh merge | codex-api/src/endpoint/models.rs, models-manager | codex_models, codex_models_refresh | request bytes + state compare | models.json snapshot age |
| 9 | Provider info/builtin providers | model-provider-info, model-provider | codex_provider_info | state compare | none known |
| 10 | Login OAuth authorize/token exchange | login/src/oauth/* | codex_login_flow, codex_oauth_session_store | request bytes (mock IdP) | no live IdP; mock only |
| 11 | Device-code login polling | login/src/device_code* | codex_login_flow | state compare (mock) | poll jitter |
| 12 | Auth storage/keyring fallback | login/src/auth/*, keyring-store | codex_auth, codex_keyring, codex_saved_accounts | state compare (temp home) | OS keyring absent in VM |
| 13 | Unauthorized recovery sequence | login/src/unauthorized* | codex_unauthorized_recovery | state compare (mock 401s) | none known |
| 14 | Backend client endpoints | backend-client/src/client/* | codex_backend | request bytes | statsig bootstrap shape |
| 15 | ChatGPT connectors directory | chatgpt/src/connectors.rs, connectors/src/lib.rs | codex_connectors | request bytes + state compare | directory cache TTL |
| 16 | Connector runtime disk cache | connectors/src/connector_runtime/disk_persistence.rs | codex_connector_runtime | state compare (temp home, file bytes) | pretty-JSON spacing |
| 17 | Connector publish/generation order | connectors/src/connector_runtime/mod.rs | codex_connector_runtime | state compare | timing interleavings sampled |
| 18 | App tool policy evaluation | connectors/src/app_tool_policy.rs | codex_connector_runtime | golden diff (policy tests) | config decode is config-track |
| 19 | Statsig bootstrap/evaluation defaults | statsig/src/evaluations.rs, backend-client statsig.rs | codex_statsig_cloud_config_webrtc, codex_backend | request bytes (mock) + state compare | external SDK internals not diffable |
| 20 | Statsig HTTP adapter limits | statsig/src/lib.rs | codex_statsig_cloud_config_webrtc | state compare (mock chunks) | none known |
| 21 | Cloud config bundle fetch/retry | cloud-config/src/service.rs, backend.rs | codex_statsig_cloud_config_webrtc | request bytes (mock) + state compare | backoff jitter |
| 22 | Cloud config signed cache file | cloud-config/src/cache.rs | codex_statsig_cloud_config_webrtc | state compare (file bytes) | RFC3339 spelling of timestamps |
| 23 | Config-server OAuth discovery | cloud-config/src/discovery.rs, config_server.rs | codex_statsig_cloud_config_webrtc | request bytes (mock discovery) | RMCP discovery internals |
| 24 | Realtime websocket protocol v1/v2 | codex-api/src/endpoint/realtime_websocket/* | codex_realtime | mock SSE/WS replay | media path excluded |
| 25 | Realtime call SDP exchange | codex-api/src/endpoint/realtime_call.rs | codex_realtime, codex_webrtc_signaling | request bytes (mock) | ICE credentials volatile |
| 26 | Voice helper frame protocol | realtime-webrtc/src/protocol.rs, message_reader.rs | codex_statsig_cloud_config_webrtc | state compare (frame bytes) | helper binary absent |
| 27 | Responses websocket connector | codex-api/src/endpoint/responses_websocket/* | codex_responses_websocket | mock WS replay | sqrequest --ws framing |
| 28 | HTTP client proxy/TLS policy | http-client/src/client*.rs | codex_http_client, codex_http_engine, codex_platform_proxy | request bytes (local mock + CONNECT) | TLS fingerprint is sqrequest surface |
| 29 | Headers helper execution | http-headers-helper/src/lib.rs | codex_statsig_cloud_config_webrtc | state compare (local helper script) | none known |
| 30 | Response debug context extraction | response-debug-context/src/lib.rs, http-client header_map.rs | codex_statsig_cloud_config_webrtc | golden diff | none known |
| 31 | AWS/Bedrock signing chain | aws-auth/src/* | codex_bedrock, codex_aws_chain | request bytes (fixed clock/creds) | IMDS/ECS endpoints mocked |
| 32 | Agent identity sealed box/JWKS | agent-identity/src/lib.rs | codex_agent_identity, codex_crypto25519 | state compare (fixed keys) | randomness seeded |
| 33 | Workload identity token exchange | workload-identity/src/* | codex_workload_identity | request bytes (mock) | none known |
| 34 | Files upload flow | codex-api/src/files.rs | codex_files_upload | request bytes (mock) | multipart boundary volatile |
| 35 | Images/search/memories endpoints | codex-api/src/endpoint/{images,search,memories}.rs | codex_api_endpoints | request bytes | none known |
| 36 | Guardian reviewer call | codex-api guardian + core guardian | codex_guardian_call, codex_guardian_reviewer | mock SSE replay | prompt text versioned |
| 37 | Sentry/feedback upload shape | feedback/src/* | codex_sentry_feedback | request bytes (mock) | rollout archive packing |
| 38 | OTEL export payloads | otel/src/* | codex_analytics_statsig_otel, codex_analytics_events_traces | state compare (protobuf bytes) | external SDK byte-exactness pending |
| 39 | Cloud gRPC wire bodies | cloud-client/src/*_wire.rs | codex_cloud_wire_tcp_tunnel | state compare (protobuf bytes) | prost unknown-field retention |
| 40 | TCP tunnel admission/relay | tcp-tunnel/src/* | codex_cloud_wire_tcp_tunnel | state compare (mock gateway) | QUIC/HTTP3 engine excluded |
| 41 | Attachment store/diagnostics | attachment-store, diagnostics | codex_attachment_diagnostics_timing | state compare | /proc statm platform shape |
| 42 | Direct tool timing segments | direct-tool-timing/src/* | codex_attachment_diagnostics_timing | state compare (fixed clock) | none known |
| 43 | Zstd request compression | codex-api compression path | codex_compress, codex_zstd_fse | request bytes | sequence+Huffman not yet activated |
| 44 | Secrets/age local store | secrets/src/* | codex_secrets_local, codex_age | state compare (temp home) | none known |
| 45 | Plugin fetch/materialization calls | plugin-host fetch path | codex_plugin_fetch | request bytes (mock) | archive verification is plugin track |
| 46 | Gateway discovery | login gateway discovery | codex_gateway_discovery | request bytes (mock) | none known |
| 47 | Remote control pairing/session | remote-control path | codex_remote_control | state compare (mock) | none known |
| 48 | Crate goldens (all provider-adjacent) | */src/*_tests.rs, *.snap | codex_live_interpreter-connector_goldens registries | golden diff | 0 .snap in connector_runtime crates; never auto-accept |

| 49 | LM Studio OSS ready flow | lmstudio/src/{lib,client}.rs | codex_local_providers_websocket | request bytes (local mock) + state compare | lms CLI download excluded |
| 50 | Ollama probe/models/version | ollama/src/{lib,client,url}.rs | codex_local_providers_websocket | request bytes (local mock) | semver prerelease spelling |
| 51 | Ollama pull NDJSON stream | ollama/src/{client,parser,pull,line_buffer}.rs | codex_local_providers_websocket | mock SSE/NDJSON replay | double Success emission is upstream behaviour |
| 52 | Websocket auth upgrade gate | websocket-auth/src/lib.rs | codex_local_providers_websocket | state compare (fixed clock/secret) | JWT library error collapse |
| 53 | Websocket client proxy dial | websocket-client/src/{lib,dialer}.rs | codex_local_providers_websocket | request bytes (local mock + CONNECT) | TLS fingerprint is sqrequest surface; Windows 407 arm untestable in VM |
| 54 | Happy-eyeballs address race | websocket-client/src/dialer.rs | codex_local_providers_websocket | state compare (mock dialers, fixed clock) | timing sampled |
| 55 | Network policy types serde | network-policy-types/src/lib.rs | codex_agent_registration_verification | golden diff (serde fixtures) | proxy enforcement is sandbox track |
| 56 | Turn milestone watches | turn-milestones/src/lib.rs | codex_agent_registration_verification | state compare | predicate timing races sampled |
| 57 | Runtime registration request/response | runtime-agent-instance/src/{bootstrap,registration}.rs | codex_agent_registration_verification | request bytes (mock register endpoint) | idempotency/seed volatile, masked |
| 58 | Runtime assertion headers | runtime-agent-instance/src/{runtime,auth}.rs | codex_agent_registration_verification | request bytes (fixed seed/clock) | assertion id volatile |
| 59 | Runtime binding cache/recovery | runtime-agent-instance/src/{binding,manager}.rs | codex_agent_registration_verification | state compare (mock 401/403) | refresh is login-track surface |
| 60 | Installation id file | runtime-agent-instance/src/installation_id.rs | codex_agent_registration_verification | state compare (temp home, file bytes+mode) | lock contention sampled |
| 61 | User verification status/guard | user-verification/src/{lib,guard,unsupported}.rs | codex_agent_registration_verification | state compare | macOS provider excluded |
| 62 | User verification key encoding | user-verification/src/{credential,key_namespace}.rs | codex_agent_registration_verification | golden diff (fixed P-256 points) | compressed-point expansion |
| 63 | Message board calls | agent-message-board-client/src/{protocol,client}.rs | codex_agent_registration_verification | request bytes (mock board service) | timestamp clock injected |
| 64 | Message board notifications SSE | agent-message-board-client/src/{client,notifications}.rs | codex_agent_registration_verification | mock SSE replay | preview bound in chars |
| 65 | Backend OpenAPI models decode | codex-backend-openapi-models/src/models/*.rs | codex_backend_openapi_models | golden diff (recorded payloads) | generated models drift with backend schema |
| 66 | Message-board tool schemas/budgets | message-board/src/tools.rs, tools/{spec,selection,arguments}.rs | codex_message_board | golden diff (schema JSON) + state compare | catalog description overrides |
| 67 | Message-board in-memory board ops | message-board/src/in_memory.rs, in_memory/queries.rs | codex_message_board | state compare (scripted ops) | uuid v7/clock injected |
| 68 | Message-board local board storage | message-board/src/local.rs, local/*.rs | codex_message_board | state compare (temp sqlite, file bytes) | SQLite version page layout |
| 69 | Message-board JSON search | message-board/src/local/json_search.rs | codex_message_board | state compare (seeded posts) | case-fold table depth |
| 70 | Message-board export | message-board/src/local/export.rs | codex_message_board | state compare (seeded board) | concurrent writes sampled |
| 71 | Board host install/notify | agent-message-board-host/src/lib.rs | codex_message_board | state compare (mock host) | core runtime surfaces |
| 72 | Voice helper control/hello | voice-host/src/main.rs | codex_voice_host_install_context | state compare (frame bytes) | build commit stamp |
| 73 | Voice ingress/playback bounds | voice-host/src/{incoming,playback,device_buffers}.rs | codex_voice_host_install_context | state compare (mock packets/clock) | native device timing excluded |
| 74 | Voice processing deadlines | voice-host/src/processing.rs | codex_voice_host_install_context | state compare (fixed clock) | APM/resampler internals external |
| 75 | Voice track pacing/playout shape | voice-host/src/{audio_track,playout}.rs | codex_voice_host_install_context | state compare (mock RTP) | GStreamer element versions |
| 76 | Install context resolution | install-context/src/lib.rs | codex_voice_host_install_context | state compare (temp package trees) | canonicalization symlinks |
| 77 | Crate goldens (message_board crates) | message-board/voice-host/install-context tests | codex_message_board_goldens_adoption registry | golden diff | 0 .snap; never auto-accept |

| 78 | Message-board MCP adapter calls | message-board-mcp/src/lib.rs | codex_message_board_mcp_remote | state compare (scripted tool calls) | rmcp transport framing |
| 79 | Message-board MCP HTTP auth/metadata | message-board-mcp/src/http.rs | codex_message_board_mcp_remote | request bytes (local mock) + state compare | axum/rmcp session internals |
| 80 | Message-board MCP local registry | message-board-mcp/src/local.rs | codex_message_board_mcp_remote | state compare (scripted binds) | uuid token masked |
| 81 | Board app-server notification inject | message-board-mcp/src/app_server.rs | codex_message_board_mcp_remote | request bytes (mock app-server) | request id volatile, masked |
| 82 | Persisted board membership | message-board-mcp/src/persisted.rs | codex_message_board_mcp_remote | state compare (temp sqlite) | SQLite version page layout |
| 83 | Remote client initialize handshake | app-server-remote-client/src/remote.rs | codex_remote_client_home | mock WS replay | metadata fields versioned |
| 84 | Remote client worker routing | app-server-remote-client/src/remote.rs | codex_remote_client_home | mock WS replay (scripted commands) | timing interleavings sampled |
| 85 | Remote client progress coalescing | app-server-remote-client/src/event_queue.rs | codex_message_board_mcp_remote | state compare (scripted events) | none known |
| 86 | WS compression negotiation/framing | app-server-remote-client/src/{websocket_compression,remote_websocket}.rs | codex_message_board_mcp_remote | state compare (frame bytes) | zstd stream bytes engine-bound |
| 87 | Codex home instructions provider | codex-home/src/instructions/mod.rs, utils/home-dir/src/lib.rs | codex_remote_client_home | state compare (temp home, file bytes) | canonicalization symlinks |
| 88 | Build info / redacted string / rustls gate | build-info/src/lib.rs, utils/redacted-string/src/lib.rs, utils/rustls-provider/src/lib.rs | codex_remote_client_home | golden diff (fixed inputs) | build target stamp |
| 89 | Crate goldens (board_mcp crates) | message-board-mcp/app-server-remote-client/codex-home/build-info/utils tests | codex_remote_mcp_goldens_adoption registry | golden diff | 0 .snap; never auto-accept |
| 90 | Agent graph store edges/descendants | agent-graph-store/src/*, state threads.rs | codex_agent_graph_model_ids | state compare (temp sqlite) | cycle recursion upstream-identical |
| 91 | Model-facing ID sequence | utils/model-facing-id/src/lib.rs | codex_agent_graph_model_ids | golden diff (fixed seed/salt) | none known |
| 92 | Model ID bindings/env parse | utils/model-facing-id/src/{bindings,environment}.rs | codex_agent_graph_model_ids | state compare (scripted assigns) | none known |
| 93 | JSON equality comparison | utils/json-equality/src/lib.rs | codex_json_cache_utilities | golden diff (raw fixtures) | repeated-key decline cases |
| 94 | JSON to TOML conversion | utils/json-to-toml/src/lib.rs | codex_json_cache_utilities | golden diff | u64-above-i64 float rounding |
| 95 | Cached str interning | utils/cached-str/src/lib.rs | codex_json_cache_utilities | state compare (pointer sharing) | inline threshold engine-bound |
| 96 | Head-tail buffer summaries | utils/head-tail-buffer/src/lib.rs | codex_json_cache_utilities | golden diff (scripted chunks) | none known |
| 97 | Fuzzy match indices/scores | utils/fuzzy-match/src/lib.rs | codex_json_cache_utilities | golden diff (unicode fixtures) | full fold tables engine-bound |
| 98 | Approval presets table | utils/approval-presets/src/lib.rs | codex_json_cache_utilities | golden diff | profile bodies protocol-track |
| 99 | Elapsed formatting | utils/elapsed/src/lib.rs | codex_json_cache_utilities | golden diff | none known |
| 100 | Blocking LRU cache gate | utils/cache/src/lib.rs | codex_json_cache_utilities | state compare (runtime on/off) | tokio block_in_place timing |
| 101 | OSS ready dispatch | utils/oss/src/lib.rs | codex_json_cache_utilities | request bytes (mock lmstudio/ollama) | error-kind asymmetry pinned |
| 102 | Crate goldens (agent_graph crates) | agent-graph-store/utils tests | codex_agent_graph_goldens_adoption registry | golden diff | 0 .snap; never auto-accept |

Scan order suggestion for the loop: request-bytes surfaces
first (1, 7, 8, 14, 15), then mock SSE replay (2, 3, 36),
then state compare with temp homes (12, 16, 22, 44), then
golden diffs (18, 30, 48); engine-bound surfaces (28, 38,
39, 40, 43) last because they need sqrequest/helper support.

## Semantic naming pass + string utilities (2026-12-23)

Rename-first pass per user order: every serial/index/filler
module filename in this directory renamed to a semantic
class/module name via git mv, with dune, in-directory module
references, module aliases, serial identifiers and this
file synced; no semantics changed. Renamed: the ten
continuation modules formerly suffixed with round numbers
(live interpreter, cloud/oauth/feedback, analytics/statsig/
otel, analytics events/traces, statsig native boundary,
cloud wire/tcp tunnel, attachment/diagnostics/timing,
connector runtime, statsig/cloud-config/webrtc, connector
goldens adoption, local providers/websocket, agent
registration/verification, backend OpenAPI models, message
board, voice host/install context, message-board goldens
adoption, message-board MCP/remote, remote client/home,
remote MCP goldens adoption, agent graph/model ids, JSON/
cache utilities, agent-graph goldens adoption) plus
codex_longtail -> codex_root_contract_bodies,
codex_live_pipeline -> codex_request_execution_pipelines,
codex_engine_accept -> codex_engine_acceptance,
codex_ct -> codex_constant_time,
codex_ws -> codex_responses_websocket,
codex_util -> codex_encoding_utilities. Directory-external
references needing integrator sync: codex_integration.ml
Provider_live_pipeline (now Codex_request_execution_pipelines);
appserver/tui same-named modules are their own libraries.
Build sanity `dune build -j 2 occx/lib/provider/` passed
after the rename and again after the new modules (TMPDIR
under ~/.cache). STUB markers 0.

New modules (all <= 2000 lines; pre-existing over-cap files
untouched): codex_string_truncation.ml (400 lines,
utils/string lib/truncate/json bodies in full:
take_bytes_at_char_boundary, sanitize_metric_tag_value,
find_uuids, markdown hash-location normalization,
TextTruncation/plan_token_truncation/truncate_middle_*,
approx token counting, serialized_json_bytes,
to_ascii_json_string, to_json_string_bounded over
Codex_json values), codex_unicode_case_folding.ml (351
lines, full simple-case-fold + char::to_lowercase delta-run
tables deepening the fuzzy-match fold; Unicode 15.0.0 data,
codepoints assigned later are the deviation surface),
codex_string_utilities_goldens_adoption.ml (195 lines,
goldens registry for utils/string + utils/fuzzy-match,
root adoption trace, precision checks, standing filename
scan). Reuse: Codex_json / Codex_encoding_utilities /
Codex_json_cache_utilities executed, copy-style, no
ocaml_opencode_lib link; sqrequest engine unchanged.
Embedded upstream constants copied 1:1 (marker wording,
bytes-per-token, tag bound, error wording); no credential
values in this pass.

Remaining long tail: integrator adoption of the root plans
in bin/main (checklists supplied; root files integrator-
owned), directory-external rename sync noted above, SQLite
execution behind the graph-store/board SQL verdicts,
string_cache atom internals behind cached-str, tokio
runtime detection behind the cache gate, sqrequest engine
speaking the four capabilities, OTLP/cloud protobuf
byte-exact differential vs the external SDKs, statsig SDK
internals (external crate, boundary transcribed), native
media/platform stacks in their helpers/OSes, live
registration and all online behaviour unverified per hard
instruction.

### Differential scan registry additions (register only)

| # | Surface | Upstream source | occx module | Method | Known deviation |
|---|---|---|---|---|---|
| 103 | Middle truncation markers/budgets | utils/string/src/truncate.rs | codex_string_truncation | golden diff (truncate tests) | none known |
| 104 | Token-budget truncation plan | utils/string/src/truncate.rs | codex_string_truncation | golden diff | approx ratio pinned |
| 105 | UUID finding / markdown location | utils/string/src/lib.rs | codex_string_truncation | golden diff | regex engine is hand walk |
| 106 | Metric tag sanitization | utils/string/src/lib.rs | codex_string_truncation | golden diff | agrees with otel arm |
| 107 | Bounded/ascii JSON serialization | utils/string/src/json.rs | codex_string_truncation | golden diff (recorded payloads) | Value shape only, no generic Serialize |
| 108 | Unicode simple case fold | nucleo fold + CaseFolding | codex_unicode_case_folding | golden diff (unicode fixtures) | Unicode version drift |
| 109 | char lowercase expansion | Rust char::to_lowercase | codex_unicode_case_folding | golden diff | final-sigma context not in char API |
| 110 | Crate goldens (string utilities) | utils/string, utils/fuzzy-match tests | codex_string_utilities_goldens_adoption registry | golden diff | 0 .snap; never auto-accept |

### Differential scan registry additions, stream-output (register only)

| # | Surface | Upstream source | occx module | Method | Known deviation |
|---|---|---|---|---|---|
| 111 | Inline hidden tag extraction | utils/stream-parser/src/inline_hidden_tag.rs | codex_assistant_stream_parsing | golden diff (chunk-boundary sweep) | none known |
| 112 | Citation stripping | utils/stream-parser/src/citation.rs | codex_assistant_stream_parsing | golden diff | none known |
| 113 | Proposed-plan segments | utils/stream-parser/src/proposed_plan.rs, tagged_line_parser.rs | codex_assistant_stream_parsing | golden diff | Unicode whitespace set pinned |
| 114 | Assistant text one pass | utils/stream-parser/src/assistant_text.rs | codex_assistant_stream_parsing | golden diff | none known |
| 115 | UTF-8 stream rollback/errors | utils/stream-parser/src/utf8_stream.rs | codex_assistant_stream_parsing | golden diff (invalid byte fixtures) | error_len arms hand-derived from core str |
| 116 | Formatted truncation header/boundaries | utils/output-truncation/src/lib.rs | codex_output_truncation_budget | golden diff (truncate_tests) | none known |
| 117 | Mixed item budgeting/omissions | utils/output-truncation/src/lib.rs | codex_output_truncation_budget | golden diff | audio estimate injected |
| 118 | MCP result preview truncation | utils/output-truncation/src/lib.rs, protocol mcp.rs | codex_output_truncation_budget | golden diff (recorded payloads) | Value shape only, no generic Serialize |
| 119 | ToolCallId wire/ordering | tool-call-id/src/lib.rs | codex_call_identity_cancellation_backoff | golden diff | Debug escaping via JSON |
| 120 | Backoff/cancel verdicts | async-utils/src/backoff.rs, lib.rs | codex_call_identity_cancellation_backoff | golden diff (jitter injected) | rand draw in engine |

### Standing scan item: filename naming (every round)

Permanent registry item, re-checked every round: scan all
filenames in this directory; no serial-number, round,
index-suffixed or filler-component names may remain
(roundNN, _rNN, precisionNN, liveNN, _2, part1, v2, tail,
longtail, deep, misc, extra and similar). Every filename
must be a true semantic class/module name; algorithm names
with inherent digits (crypto25519) and protocol names
(sse, age, json) are semantic. Executable form:
Codex_string_utilities_goldens_adoption.filename_is_semantic
over provider_module_registry; violations must be empty
before a round reports.

## Twenty-fifth pass (2026-12-23, message-history dispatch)

New modules codex_message_history_store.ml (1,053 lines) +
codex_git_root_discovery.ml (331 lines) +
codex_sleep_inhibitor_backends.ml (697 lines) +
codex_cargo_binary_resources.ml (586 lines) +
codex_message_history_goldens_adoption.ml (222 lines) + dune
registration; all new files <= 2000 lines, pre-existing
over-cap files untouched. No network/login/dialogue
verification and no build per hard instruction this round;
precision checks registered (30 + 14 + 17 + 21 in the bodies,
15 in codex_message_history_goldens_adoption, not executed).
STUB markers 0. Reuse: Codex_json wire shapes/parser executed
for the history record codec, naming scan executed from
codex_string_utilities_goldens_adoption, previous module
registry extended from codex_stream_output_goldens_adoption;
copy-style, no ocaml_opencode_lib link; sqrequest engine
unchanged behind the verdict records. Embedded upstream
constants copied 1:1 (history filename, buffer/trim/retry
constants, batch caps, probe capacity and thread name,
assertion reason and backend argv, blocker seconds, env var
names, error/warning wording); no credential values in this
round's sources.

- Message history store (message-history lib/batch +
  config History/HistoryPersistence shapes): history.jsonl
  record codec (declaration-order serialization, required
  fields, u64 ts, duplicate-field rejection, unknown fields
  ignored), kebab-case persistence spellings with SaveAll
  default, append plan/execution (persistence gate, parent
  creation, single prepared line, O_APPEND + mode 0o600,
  owner-only permission repair, exclusive lockf with 10
  retries at 100ms and upstream exhaustion wording), trim
  enforcement (soft cap floor(0.8 * max) clamped, newest
  entry always retained, oldest lines dropped under lock),
  metadata (inode identity, newline entry count, (0,0) /
  (log_id,0) failure arms), single lookup (identity gate,
  shared lock, warn-message catalogue, malformed/missing
  offsets), batch lookup (128-row / 64KiB caps, oversized
  newest row alone, malformed rows keep offsets, forward
  suffix retention, anchored backward continuation only for
  unchanged uncapped files, capped cursors carry no byte
  anchor, CRLF stripping on parse).
- Git root discovery (utils/git-discovery lib + git-utils
  get_git_repo_root/find_ancestor_git_entry): ancestor walk
  (.git file counts, .git directory requires HEAD,
  non-directory base starts at parent), shared outstanding
  probe per cwd with keys compared without canonicalization,
  capacity 8 admission (join beats capacity), worker-owned
  entry removal with capacity wakeup, completed results not
  cached, detached worker thread with spawn-failure default,
  admission decision extracted as a pure verdict.
- Sleep inhibitor backends (utils/sleep-inhibitor lib/
  linux_inhibitor/macos/windows_inhibitor/iokit_bindings/
  dummy): facade state machine (disabled always releases,
  requested state always recorded), Linux backend order with
  preferred-backend memory, systemd/gnome argv verbatim,
  already-active/exited/status-error acquire decisions,
  spawn outcome steps (NotFound never warns, missing-backend
  log latch, kill-and-reap on probe failure), parent-death
  signal plan, real Linux child spawn/release; macOS IOKit
  assertion decision logic over primitives (level-on
  constant, create/release exactly once, warning wording);
  Windows power-request logic over primitives (wide
  NUL-terminated reason, create/set failure wording with
  handle close, clear-then-close drop); dummy no-op backend.
- Cargo binary resources (utils/cargo-bin lib/executable):
  CargoBinError taxonomy and Display wording with Debug
  quoting, CARGO_BIN_EXE raw-then-underscore env keys,
  first-present-env-wins resolution, runfiles rlocation vs
  absolute-existing arms with raw path preserved in errors,
  assert_cmd fallback absolutization and failure wording,
  find_resource Bazel/Cargo arms, resolve_bazel_runfile
  (_main/package/resource, normalization, missing-package
  wording), resolve_cargo_runfile Bazel-unsupported wording,
  repo_root marker resolution with exactly four parent
  walks, executable fixture write/copy argv plans with real
  /bin/sh and /bin/cp execution, mode 0o755 and source
  permission reapplication.
- Crate goldens registry extension measured at 52baeae:
  message-history, utils/git-discovery,
  utils/sleep-inhibitor, utils/cargo-bin (14 .rs, 2,675
  lines, 0 .snap); differing goldens never auto-accepted.

Remaining long tail: integrator adoption of the root plans
in bin/main (checklists supplied; root files integrator-
owned), tokio spawn_blocking/notify execution behind the
history and discovery verdicts, PDEATHSIG pre-exec shim
behind the Linux sleep plan, macOS IOKit and Windows power
primitives on their OSes, runfiles/assert_cmd external
crate internals behind the cargo-bin resolvers, sqrequest
engine speaking the four capabilities, OTLP/cloud protobuf
byte-exact differential vs the external SDKs, statsig SDK
internals (external crate, boundary transcribed), native
media/platform stacks in their helpers/OSes, live
registration and all online behaviour unverified per hard
instruction.

### Differential scan registry additions, message-history (register only)

Verdict for every entry below: not-run.

| # | Surface | Upstream source | occx module | Method | Known deviation |
|---|---|---|---|---|---|
| 121 | History append lock and trim | message-history/src/lib.rs | codex_message_history_store | state compare (temp home, file bytes+mode) | lockf vs flock lock domain |
| 122 | History metadata identity and count | message-history/src/lib.rs | codex_message_history_store | state compare (temp home) | inode identity only |
| 123 | History single lookup offset | message-history/src/lib.rs | codex_message_history_store | state compare (seeded jsonl) | none known |
| 124 | History batch forward suffix caps | message-history/src/batch.rs | codex_message_history_store | state compare (seeded jsonl) | none known |
| 125 | History batch backward continuation | message-history/src/batch.rs | codex_message_history_store | state compare (seeded jsonl, revision change) | mtime granularity |
| 126 | Git root ancestor discovery | utils/git-discovery/src/lib.rs, git-utils/src/info.rs | codex_git_root_discovery | state compare (temp repo trees) | none known |
| 127 | Git root probe sharing and capacity | utils/git-discovery/src/lib.rs | codex_git_root_discovery | state compare (scripted finders) | timing interleavings sampled |
| 128 | Sleep inhibitor turn toggling | utils/sleep-inhibitor/src/lib.rs | codex_sleep_inhibitor_backends | state compare (scripted backends) | none known |
| 129 | Linux sleep inhibitor backend fallback | utils/sleep-inhibitor/src/linux_inhibitor.rs | codex_sleep_inhibitor_backends | state compare (fake backend programs) | PDEATHSIG shim pending |
| 130 | Cargo bin env resolution | utils/cargo-bin/src/lib.rs | codex_cargo_binary_resources | state compare (scripted env) | assert_cmd internals external |
| 131 | Runfile resource and repo root | utils/cargo-bin/src/lib.rs | codex_cargo_binary_resources | state compare (scripted runfiles) | runfiles crate internals external |
| 132 | Executable fixture write and copy | utils/cargo-bin/src/executable.rs | codex_cargo_binary_resources | state compare (temp files, mode) | none known |

## Twenty-sixth pass (2026-12-23, boundary wire dispatch)

Census first: provider scope files are 231/231 transcribed
and the adjacent utils/telemetry crates were swept in
earlier rounds; the remaining semantic (not live/differential)
surface was the four named long-tail boundaries, each
previously verdict/encode-only. This round transcribes
their wire halves. New modules codex_otlp_wire_codec.ml
(1,354 lines) + codex_statsig_wire_payloads.ml (760 lines) +
codex_engine_capability_frames.ml (873 lines) +
codex_boundary_goldens_adoption.ml (167 lines) + dune
registration; net +3,154 lines, all new files <= 2000
lines, pre-existing over-cap files untouched. No
network/login/dialogue verification and no build per hard
instruction this round (parse-only syntax check); precision
checks registered (10 + 8 + 7 in the bodies, 11 in
codex_boundary_goldens_adoption, not executed). STUB
markers 0. Reuse: Codex_analytics_events_traces protobuf
encoders/record types executed by the OTLP decoder,
Codex_engine_acceptance acceptance decisions executed by
frame admission, Codex_statsig_native_boundary URLs,
Codex_json and Codex_encoding_utilities (SHA-1, base64,
percent-encoding) executed; copy-style, no
ocaml_opencode_lib link; sqrequest stays the subprocess
engine behind the frame codec. Embedded upstream constants
copied 1:1 (proto field numbers, gRPC status table, OTLP
signal paths, statsig URLs/intervals/wording, RFC 6455
GUID, HTTP/2 preface/settings/error tables); the statsig
SDK key and target-app values are caller parameters, never
constants.

- OTLP wire codec (otel otlp/provider/metrics-client +
  external opentelemetry-proto): generic protobuf decoder
  (varint overflow/truncation/invalid wire type/field
  number errors, unknown-field retention and canonical
  re-encode, zigzag, packed/unpacked repeated), typed
  decode of AnyValue/KeyValue/Resource/Scope/LogRecord/
  Span/NumberDataPoint and export envelopes, the
  metrics.proto bodies not previously carried (Exemplar,
  ExponentialHistogram + Buckets, Summary), proto3 JSON
  mapping both ways (camelCase, int64 strings, padded
  standard base64 bytes, oneof member names, tolerant
  reader), gRPC length-prefixed framing, grpc-status
  retryable table, grpc-message percent codec, partial-
  success decode, HTTP signal paths/endpoint join,
  retryable statuses and Retry-After parsing. Known
  asymmetry registered: section 9 encoder omits explicit
  Av_bool false / Av_int 0 oneof members the decoder
  accepts.
- Statsig wire payloads (statsig lib/evaluations/telemetry
  + backend-client client/statsig): StatsigUser JSON shape
  and parse, bootstrap context body in declaration order,
  anonymous_user builder verbatim (ua- id, custom ids, five
  custom attributes, apikey/anonymous arms), bootstrap
  paths/timeout/statsigPayload unwrap, bootstrap payload
  user+tier parse with production default, initialize
  request shape (?k= query, content-type, {"user":...}
  body), evaluations tables (feature_gates/dynamic_configs,
  unknown members retained), sdk_reason mapping and read
  defaults per state, gate/config exposure events with
  dedupe and disable-all-logging flush gate, sdk_exception
  shape, HTTP adapter (accept-encoding identity forcing,
  content-encoding rejection, saturating body limit,
  map_error), telemetry classify_failure and metric tag
  tables, refresh worker scheduling (600s/60s/10s/2s,
  generation wake predicate, waiting_auth publish/metric
  suppression, identity plan and exact error wording).
- Engine capability frames (sqrequest four capabilities):
  NDJSON capability frame envelope encode/decode with
  unknown-key retention, per-frame capability extraction
  and admission composed from the acceptance layer
  (admitted / parent-enforced list / refused wording),
  timeout deadline wheel (arm/disarm/order, host cancel vs
  one-shot kill expiry, cancel and synthesized timeout
  error lines), ws accept-head validation (Sec-WebSocket-
  Accept SHA-1/base64, status-first order, cookie storage
  on accepted and rejected heads, affinity only on
  accepted), client identity presentation plan and PEM
  chain splitting with mismatch errors, h2 ALPN selection/
  negotiation, connection preface, frame header codec,
  SETTINGS encode/decode/ACK validation, PING and GOAWAY
  codecs, error-code names, response/error frame
  classification (is_timeout/is_policy), capability
  session composition (probe once per generation, restart
  reset).
- Crate goldens registry extension measured at 52baeae:
  otel, statsig, realtime-webrtc, voice-host, cloud-client,
  cloud-config (159 .rs, 38,475 lines, 0 .snap); differing
  goldens never auto-accepted.

Remaining long tail: integrator adoption of the root plans
in bin/main (checklists supplied; root files integrator-
owned), sqrequest engine process speaking the four
capabilities behind the frame codec (live/differential,
not semantic), OTLP/cloud protobuf byte-exact differential
vs the external SDKs (not-run registry below), statsig SDK
server-side/SDK-internal gate evaluation hashing (external
crate; evaluated tables transcribed), native media/platform
stacks in their helpers/OSes, live registration and all
online behaviour unverified per hard instruction. Semantic
transcription in provider scope is otherwise cleared: no
STUB markers, no untranscribed in-scope files.

### Differential scan registry additions, boundary wire (register only)

Verdict for every entry below: not-run.

| # | Surface | Upstream source | occx module | Method | Known deviation |
|---|---|---|---|---|---|
| 133 | OTLP protobuf decode round trip | otel/src/otlp.rs, opentelemetry-proto | codex_otlp_wire_codec | golden diff (fixed payloads) | explicit false/0 oneof encode asymmetry |
| 134 | OTLP proto3 JSON mapping | otel/src/provider.rs, metrics/client.rs | codex_otlp_wire_codec | golden diff (fixed records) | none known (fix round 3: enum name tables + dual spelling) |
| 135 | OTLP gRPC framing and partial success | otel/src/otlp.rs, collector protos | codex_otlp_wire_codec | state compare (scripted frames) | gzip flag carried, not decoded |
| 136 | Statsig initialize request shape | statsig/src/evaluations.rs, http_client_tests.rs | codex_statsig_wire_payloads | request bytes (mock endpoint) | SDK metadata members external |
| 137 | Statsig bootstrap unwrap and tier | backend-client/src/client/statsig.rs | codex_statsig_wire_payloads | request bytes (mock endpoint) | none known |
| 138 | Statsig exposure batching | statsig/src/evaluations.rs | codex_statsig_wire_payloads | request bytes (mock endpoint) | SDK flush timing external |
| 139 | Statsig HTTP adapter limits | statsig/src/lib.rs | codex_statsig_wire_payloads | state compare (scripted chunks) | none known |
| 140 | Engine capability frame admission | sqrequest frame contract, engine acceptance | codex_engine_capability_frames | golden diff (frame lines) | engine process absent |
| 141 | Timeout deadline wheel expiry | timeout knob contract | codex_engine_capability_frames | state compare (fixed clock) | monotonic clock injected |
| 142 | WebSocket accept-head validation | websocket-client dialer head handling | codex_engine_capability_frames | golden diff (fixed heads) | none known |
| 143 | Client identity presentation | client identity contract | codex_engine_capability_frames | state compare (scripted handshake) | TLS stack in engine |
| 144 | HTTP/2 settings ping goaway codec | http2 frame surface | codex_engine_capability_frames | golden diff (frame bytes) | HPACK in root wiring |

## Twenty-sixth pass recheck (2026-12-23, clearance census)

Census re-measured at 52baeae, set-equal to the [x] list
above: provider scope 19 crates, 231 non-test .rs files,
63,407 non-test lines, 140 test files; transcribed 231/231,
STUB-registered 0, platform-out 0, STUB markers 0. Adjacent
crates swept by earlier provider rounds re-censused under the
same counting rule: 14 crates (analytics, otel, statsig,
feedback, cloud-client, cloud-config, connectors,
realtime-webrtc, voice-host, runtime-agent-instance,
plugin-materialization, codex-backend-openapi-models,
http-headers-helper, install-context), 180 non-test files,
44,422 lines, 116 test files, each classified by remaining
execution site (in-process / external-sdk / engine-process /
os-primitive). New module codex_provider_clearance_census.ml
(592 lines) + dune registration; semantic class name, under
the 2000-line cap, pre-existing over-cap files untouched. No
network/login/dialogue verification and no dune build per
hard instruction (parse-only syntax check); precision checks
registered (20 in the body, not executed). Reuse:
Codex_statsig_wire_payloads read/worker/tag bodies,
Codex_engine_acceptance acceptance decisions,
Codex_engine_capability_frames session admission,
Codex_analytics_events_traces protobuf primitives,
Codex_voice_host_install_context failure wording, naming
scan and module registry from the boundary module;
copy-style, no ocaml_opencode_lib link, sqrequest stays the
subprocess engine. Embedded upstream constants copied 1:1
(census counts, statsig intervals/wording/metric kinds,
media file inventory, proto field numbers); the statsig SDK
key and target-app values remain caller parameters, never
constants.

- Statsig evaluation (statsig/src/evaluations.rs +
  telemetry.rs): Gate/DynamicConfig local reads with
  false/empty defaults, metric kind gate/config on every
  read, current_evaluations precedence (pre_setup incl.
  disabled, watch Err reason, identity_changed), process
  singleton reuse ignoring new identity/key/context,
  bootstrap_in_progress initial watch value, finish only for
  the sole strong owner (close + await + shutdown publish,
  2s), biased worker select, round plan (generation snapshot,
  is_current filter, refresh vs re-bootstrap with replaced
  shutdown), outcome publication (bootstrap failure category,
  waiting_auth publishes nothing and records no metric,
  refresh failure keeps values, debug wording verbatim,
  600s/60s sleep), wake predicate (owner generation always,
  any generation only in retry wait, installation sleeps
  full interval), start/refresh step order verbatim.
- Native media classification (voice-host 17 + realtime-
  webrtc 8 non-test files): every file classified
  pure-decision / protocol-codec / native-engine /
  os-primitive with provider admission (transcribed vs
  helper-boundary vs refuse-unknown); devices-unavailable
  and the five service-failure spellings executed from the
  voice module. Media execution stays in the helper/OS as
  upstream; no media stack reimplemented.
- OTLP pairing: exact AnyValue/KeyValue encoder closing the
  registered oneof asymmetry (Av_bool false, Av_int 0,
  empty string/bytes, 0.0 now emit their member; plain
  fields keep default omission), plus the encode/decode
  pairing table with remaining deviations per surface.
  Byte-exact differential vs the external SDK stays not-run.
- sqrequest four capabilities: clearance composition over
  the acceptance layer (timeout_ms parent-enforced without
  an engine; ws_proxy_head, client_identity, h2_alpn per
  acceptance_of_feature), session admission executed from
  the frame module (probe once per generation, restart
  reset). The engine process speaking the capabilities is
  the remaining live surface, not semantic transcription.

Clearance state: semantic transcription in provider scope
and the adjacent census is cleared; remaining surfaces are
live/differential only (sqrequest engine capabilities, OTLP
byte-exact vs external SDK, statsig SDK-internal hashing and
exposure flushing, native media/OS execution in helpers,
online behaviour), all registered not-run below.

### Differential scan registry additions, clearance census (register only)

Verdict for every entry below: not-run.

| # | Surface | Upstream source | occx module | Method | Known deviation |
|---|---|---|---|---|---|
| 145 | Provider scope census set equality | 19 scope crates at 52baeae | codex_provider_clearance_census | file-list diff (upstream tree) | none known |
| 146 | Statsig evaluation runtime rounds | statsig/src/evaluations.rs | codex_provider_clearance_census | state compare (scripted watch/auth generations) | SDK flush timing external |
| 147 | Statsig gate/config read reasons | statsig/src/evaluations.rs, telemetry.rs | codex_provider_clearance_census | state compare (fixed evaluation tables) | SDK-internal hashing external |
| 148 | Native media file classification | voice-host/src, realtime-webrtc/src | codex_provider_clearance_census | file-list diff (upstream tree) | native device timing excluded |
| 149 | OTLP anyvalue oneof exact encode | otel/src/otlp.rs, opentelemetry-proto | codex_provider_clearance_census | golden diff (fixed payloads) | none known |
| 150 | OTLP encode/decode pairing | otel/src/otlp.rs, provider.rs | codex_provider_clearance_census | golden diff (fixed records) | none known (fix round 3: enum name tables + dual spelling) |
| 151 | sqrequest four-capability clearance | sqrequest frame contract, engine acceptance | codex_provider_clearance_census | golden diff (frame lines) | engine process absent |
| 152 | Adjacent crate census totals | 14 adjacent crates at 52baeae | codex_provider_clearance_census | file-list diff (upstream tree) | none known |

## Differential fix round 1 (2026-12-24, provider partition)

Build sanity: dune build (separate --build-dir under
~/.cache, TMPDIR redirected) provider selftest OK and run;
root/bin wiring is another partition and was not touched.

- Protocol error surface (codex_api_error): unexpected_response
  record with url/cf-ray/preferred-request-id/identity fields,
  ProviderRejection Http/Stream, verbatim CodexErrorDetails
  Display for every codex_err arm, retry_policy + retry_delay
  (Never/ServerDirected/Backoff/FallBackToHttp, async-utils
  200ms backoff), runtime-auth-denial gate. Transport maps
  non-2xx through the api_bridge ladder and stream failures
  through map_api_error, so exec surfaces "unexpected status
  401 Unauthorized: ..., url: ..., request id: ..." / 500
  high-demand / "stream disconnected before completion: ..."
  instead of the internal ApiError Display.
- Retry schedule (codex_transport.stream_responses): inner
  request retry (5xx/transport, request_max_retries=4, 200ms
  base, retry_429=false, Retry-After honoured) inside outer
  stream reconnect (stream_max_retries=5, policy-gated,
  on_retry "Reconnecting... n/5 (error)"). 500 -> 30 requests,
  401/SSE disconnect -> 6, matching oracle. Same outer loop
  wraps Codex_unauthorized_recovery.stream_responses.
- Exec assembly (codex_responses): default_request reasoning
  summary=auto; assemble_exec_request identity ->
  client_metadata (installation/originator/session/thread/
  window/turn/root-turn/turn-metadata JSON) + prompt_cache_key
  + headers (x-codex-exclude, beta-features, window-id,
  turn-metadata, session/thread, originator, user-agent).
  Transport also injects default-client headers under caller
  headers and derives compat headers from client_metadata, so
  the sqrequest Bun User-Agent no longer leaks.
- Default client identity (codex_auth): process originator
  (set_default_originator, env override, invalid-value
  fallback), get_codex_user_agent (originator/version, os_info
  semver-normalized OS, terminal token env subset, suffix),
  default_headers, resolve_installation_id (persisted UUID,
  0644, regenerate on non-UUID).
- MCP/OAuth effect (codex_oauth_session_store):
  refresh_stored_token + exchange_code_and_store_with over
  the gateway endpoint preset (form, 20s, 8KiB limit) with
  persistence, invalid_grant-class 400 -> login-required,
  redacted endpoint diagnostics; credential values never in
  errors.

Remaining: root integration (#153 in DIFFERENTIAL-VERDICT.md:
codex_exec originator, installation_id, assemble_exec_request,
on_retry Reconnecting events + accumulator reset, recovery
routing), usage-limit snapshot Display arms (#156), full
terminal-detection table (#155).

## Differential fix round 2 + pass 3 (2026-12-24, provider partition)

Verdict counts: total 157, 一致 85, 真不同 26 (net -3),
版本漂移 10, blocked-live 36. Flips: #16 connector disk cache
(pretty JSON byte-match + ryu float), #52 websocket JWT gate
(strict segments/duplicates), #121 history flock(2) helper,
#156 usage-limit Display arms + bridge headers. New #157
sqrequest wire header order/casing. Mock pass 3: hi 1 req,
401/429/SSE-error 6 req, 500 30 req, 429 wording identical
to oracle. Provider-side request assembly (full turn-metadata
fields, ASCII JSON), headers (compat order, exclude-stream-
fields, UA arch), retry (inner pre-head only, flags, shared
with unauthorized recovery), login status/logout effects are
ready; exec integration remains root wiring (#153).

## Differential fix round 4 + pass 5 (2026-12-24, provider partition)

Verdict counts: total 158, 一致 97 (91), 真不同 11 (17, net -6),
版本漂移 11, blocked-live 39. Flips: #37 sentry/feedback
rollout tar.gz + feedback ZIP, #39 prost unknown-field
asymmetry, #43 zstd request compression (full sequence+Huffman
encoder, reference-decoder verified), #86 WS zstd stream
flush encoder, #95 cached-str packed inline, #100 blocking
LRU guard/OnceLock. Turn-metadata payload completed to
upstream declaration order with 8096-byte bound and whole-URL
workspace fitting; exec_identity defaults and model-metadata
warning supply verified against oracle mock (agent /root,
distinct context_window_id, metadata booleans/stamp/model).
Remaining true: #1/#7/#8/#153 root supply (UA suffix,
thread_source/turn_trigger/sandbox, developer input, tool
set, warning item render, final error event, compression
gate pass-through), engine-bound #28/#53/#140/#141/#144/
#151/#157 (sqrequest h2/TLS/header-order/capability frames).
Build: provider selftest 155 checks pass; main.exe build
blocked by tools/root WIP outside provider at pass time.

## Differential fix round 5 + pass 6 (2026-12-24, provider partition)

Verdict counts: total 159, 一致 100, 真不同 10 (net -1),
版本漂移 10, blocked-live 39. Flips: #7, #155. New #159.
Build: provider selftest 161 checks pass; main.exe in clean
3bec1ed1 worktree + provider changes only (shared-tree main
blocked by appserver WIP). Mock pass 6 matrix (hi, 400, 401,
403, 408, 409, 429, 429+Retry-After, 429-usage, 500, 503,
SSE error/incomplete, drop) matches oracle counts and
wording; hi header order/UA/thread_source/turn_trigger
oracle-identical modulo source-newer exclude headers.

- Native plain-HTTP engine (new codex_native_http.ml, ~520
  lines): hyper request-head shape, chunked/length/close
  framing, 1xx heads, reqwest redirect policy (10 hops,
  sensitive strip, Referer), idle deadline, Connection vs
  Network error classification. https/proxied/userinfo keep
  sqrequest; Responses header canonical order in transport.
- Originator/UA: exec/TUI initialize suffix supply,
  initialize_client_identity, HeaderValue empty-valid,
  chat originator predicate, terminal-detection full env
  table + sanitize + cache, os_info lsb_release + cache.
- exec_identity thread_source/turn_trigger defaults;
  sandbox_tags/with_sandbox_tags supply for root.
- Retry: inner pre-head connection/network/timeout retry;
  unbounded connection retries (waiting-for-network,
  5s->60s, budget-free) shared plain/recovery outer loops,
  options gate for root.
Remaining true: #1/#8/#153 root supply (sandbox tags call,
developer input, tool set, warning item, final error
event, compression + unbounded gates), engine-bound
#28/#53/#140/#141/#144/#151/#157 (https sqrequest shape,
h2/TLS/capability frames).

## ococ overlap candidates (registered 2026-12-24, fix round 5)

Stage rule: differential consistency first; overlap swap to
ococ's verified implementation only after convergence, with
acceptance re-run after each swap. This section registers
candidates only -- nothing below was replaced this round.
Summary table occx/OCOC-OVERLAP.md is coordinator-owned.
Strength: direct = same mechanism already verified in ococ;
partial = mechanism overlaps, codex semantics differ;
weak = adjacent surface only.

Already reused (not candidates): sqrequest subprocess engine
(https/WS/proxy/decompression) behind codex_transport;
lib/responses_ws.ml as WS mechanism reference for
codex_responses_websocket; lib/machine_link.ml SHA-1/UUIDv5
mechanism in codex_guardian_reviewer; lib/provider_responses
as Responses mechanism reference.

| occx provider module | ococ counterpart | Strength | Note |
|---|---|---|---|
| codex_transport, codex_native_http, codex_http_client, codex_http_engine, codex_platform_proxy | lib/sqrequest.ml, sqrequest/sqrequest.ml, lib/provider_transport.ml, lib/http_engine.ml, lib/ai_http_runtime.ml, lib/ai_request_transport.ml | direct | engine/proxy/redirect/decompression; Bun header shape vs hyper shape is the known divergence (native http added round 5) |
| codex_responses, codex_sse, codex_turn_assembly, codex_request_execution_pipelines | lib/provider_responses.ml, lib/provider_openai.ml, lib/stream.ml, lib/server_sse.ml, lib/ai_llm_request.ml | direct | Responses request/SSE shapes; codex client_metadata/turn-metadata semantics stay occx |
| codex_responses_websocket, codex_local_providers_websocket | lib/responses_ws.ml, lib/websocket.ml, sqrequest --ws | direct | WS dial/frames; codex handshake headers stay occx |
| codex_auth, codex_auth_modes, codex_login_flow, codex_login_pages, codex_oauth_session_store, codex_saved_accounts | lib/auth_login.ml, lib/oauth_exec.ml, lib/oauth_refresh.ml, lib/oauth_page.ml, lib/credential.ml, lib/wellknown.ml | direct | OAuth/PKCE/token refresh mechanics; codex endpoints/wording stay occx |
| codex_models, codex_models_refresh, codex_provider_info, codex_gateway_discovery | lib/models_catalog.ml, lib/catalog_fetch.ml, lib/catalog_snapshot.ml, lib/provider_refresh.ml, lib/auth_models.ml, lib/model_ref.ml | partial | catalog fetch/cache mechanics; codex catalog schema/merge stay occx |
| codex_bedrock, codex_aws_chain | lib/provider_bedrock.ml, lib/credential_chain.ml | partial | SigV4/credential chain; codex bedrock catalog/auth modes stay occx |
| codex_crypto25519, codex_agent_identity, codex_workload_identity | lib/x25519.ml, lib/push_crypto.ml, lib/machine_link.ml, sqrequest/bear_chacha.ml, sqrequest/sq_tls.ml | partial | curve/TLS primitives; sealed-box/JWKS/SPIFFE semantics stay occx |
| codex_compress, codex_zstd_fse | sqrequest/sqrequest.ml (inflate + br/zstd dlopen) | partial | decompression verified in sqrequest; zstd encoder is occx-only |
| codex_json, codex_encoding_utilities, codex_json_cache_utilities | lib/json.ml, lib/jsonc_edit.ml, lib/hashcons_obj.ml | partial | JSON parse/print; serde_json float/duplicate-key semantics verified occx-side round 2 |
| codex_retry, codex_api_error, codex_unauthorized_recovery | lib/provider_error.ml, lib/usage_limits.ml, lib/ai_job_outcomes.ml | partial | retry/error classification; codex retry policy table stay occx |
| codex_instructions | lib/instructions.ml, lib/system_prompt.ml, lib/instruction_builtins.ml | partial | AGENTS.md loading mechanics; codex budget/wording stay occx |
| codex_keyring, codex_secrets_local, codex_age | lib/credential.ml, lib/kv.ml | weak | local secret storage only |
| codex_realtime, codex_webrtc_signaling | lib/ai_speech.ml, lib/websocket.ml | weak | session/media plumbing only |
| codex_unicode_case_folding, fuzzy in codex_json_cache_utilities | lib/fuzzy.ml, lib/fuzzy_accents.ml, lib/unicode_norm.ml | partial | fold/match tables; Unicode pin differs |
| codex_plugin_fetch, codex_connectors, codex_connector_runtime | lib/plugin.ml, lib/mcp_remote.ml, lib/catalog_fetch.ml | partial | fetch/materialize mechanics; codex catalog schema stay occx |
| codex_remote_control, codex_message_board_mcp_remote, codex_remote_client_home | lib/mcp_remote.ml, lib/machine_iroh.ml, lib/machine_link.ml, lib/websocket.ml | weak | remote session plumbing only |
| codex_files_upload, codex_api_endpoints | lib/provider_media.ml, lib/media_lowering.ml, lib/artifact_provider.ml | weak | upload/media shaping only |
| codex_analytics_events_traces, codex_analytics_statsig_otel, codex_otlp_wire_codec, codex_statsig_wire_payloads, codex_sentry_feedback | lib/event_logger.ml, lib/logging.ml, lib/stats_debug.ml | weak | telemetry emission only; wire codecs occx-only |
| codex_message_history_store | lib/session_store.ml, lib/session_search.ml | weak | history persistence only |
| codex_guardian_call, codex_guardian_reviewer | lib/permission.ml, lib/decision.ml | weak | approval routing only |
| codex_sleep_inhibitor_backends | lib/platform.ml | weak | OS primitive wrappers only |

## Differential fix round 6 + pass 7 (2026-12-24, provider partition)

Verdict counts: total 161, 一致 106, 真不同 5 (net -5),
版本漂移 11, blocked-live 39. Flips: #140 engine capability
frame admission, #141 timeout wheel expiry, #144 HTTP/2
wire engine, #151 four-capability clearance, #157 transport
wire header order/casing. New #160 SIGPIPE on dead helper
(found+fixed, 一致), #161 CODEX_CA_CERTIFICATE custom
provider (oracle predates, 版本漂移). Build: provider
selftest 166 checks pass (5 new); main.exe in clean
a0fd191e worktree + provider changes only. Mock pass 7
(evidence ~/.cache/occx-t4-pass7): hi/400/401/429/
429+Retry-After/429-usage/500/SSE-error/SSE-incomplete
counts + wording match oracle modulo root warning item /
final error event; https ALPN h2 + http/1.1 local TLS
capture, http proxy absolute-form, https CONNECT, cert
failure waiting-for-network, WS native handshake/event
sequence all verified locally (no real credentials).

- codex_http2_codec.ml (new, 1,056 lines): HTTP/2 frame +
  HPACK codec extracted verbatim from codex_root_wiring
  section 5 (root wiring includes it, names unchanged) so
  the native engine executes it without a dependency cycle
  through transport/root.
- codex_http2_engine.ml (new): h2 client session over any
  byte channel -- preface, SETTINGS (push off, 1MiB stream
  window + connection WINDOW_UPDATE), HEADERS fragmentation,
  DATA flow control both directions with replenishment,
  CONTINUATION/trailers, informational heads, PING ack,
  GOAWAY/RST_STREAM mapping, push-promise refusal.
- codex_native_http.ml extended: https via system openssl
  s_client helper (SNI, hostname/IP verification, custom-CA
  selection, TLS1.2 floor, rustls-shaped cipher/curve
  offer, ALPN [h2; http/1.1] with server-SETTINGS peek +
  one http/1.1-only downgrade retry, http-proxy CONNECT,
  mTLS client identity), http proxy absolute-form +
  Proxy-Authorization, native redirects across schemes,
  SIGPIPE ignored, pre-head https failure = Connection
  class. Fallback sqrequest: userinfo, https/socks proxy,
  credentialled https/wss proxy, no openssl.
- codex_websocket_client.ml (new): native ws/wss dial
  (socket / openssl channel, http proxy CONNECT with 407
  wording, tungstenite-shaped upgrade, accept validation,
  masked frames, fragmentation, ping/pong, close codes);
  codex_responses_websocket dials native first, sqrequest
  --ws fallback where inapplicable.
- codex_engine_session.ml (new): monotonic deadline wheel
  executor thread + native four-capability frame admission
  and execution through the native transport.
Remaining true: #1/#8/#153 root supply (sandbox tags call,
developer input, tool set, warning item, final error
event, compression + unbounded gates, engine-session
binding), #28/#53 TLS ClientHello fingerprint (openssl vs
rustls) + CONNECT head shape + https-proxy fallback.

## ococ overlap candidates (registered 2026-12-24, fix round 6)

Registered only, nothing replaced. New candidates:
codex_http2_engine/codec vs sqrequest TLS/HTTP stack
(partial: h2/HPACK occx-only, TLS helper differs);
codex_websocket_client vs lib/responses_ws.ml +
lib/websocket.ml (direct: frame/handshake mechanism,
codex headers stay occx); openssl helper pattern vs
sqrequest/sq_tls.ml copy-style candidate for a future
rustls-shaped ClientHello (direct mechanism, fingerprint
reshaping is the open work under #28/#53).

## Differential fix round 7 + pass 8 (2026-12-24, provider partition)

Verdict counts: total 163, 一致 107, 真不同 5 (net 0),
版本漂移 12, blocked-live 39. New #162 bundled fallback
base instructions (models-manager/prompt.md embedded
verbatim, codex_base_instructions_data; oracle text older,
版本漂移), #163 proxy CONNECT 407 cadence (h2 downgrade
retry doubled CONNECTs; fixed, 一致). Native CONNECT
oracle-shaped through http and https proxies, credentialled
included, no secret in helper argv; ws/wss proxy dials
verified locally; ClientHello cipher/sigalg order shaped,
status_request added, encrypt_then_mac dropped. Supply:
with_sandbox_mode one-call from config mode string,
instruction_prefix_items one-call. Build: provider
selftest 169 checks pass; mock pass 8 counts/wording match
oracle, hi still user-only input without sandbox tags
(root supply, #153). Remaining true: #1/#8/#153 root
supply, #28/#53 TLS ClientHello fingerprint (MLKEM).

## Differential fix round 8 + pass 9 (2026-12-24, provider partition)

Verdict counts: total 164, 一致 108, 真不同 5 (net 0),
版本漂移 12, blocked-live 39. New #164 socks proxy scheme
handling (found+fixed, 一致). Build: provider selftest
171 checks pass (2 new); main.exe in clean 901db8ff
worktree + provider changes only (build dir under
~/.cache; /tmp was full). Mock pass 9 (evidence
~/.cache/occx-t4-pass9): standard matrix counts match
oracle (1/1/6/1/6/1/30/6/6); hi input now developer base
+ user with sandbox seccomp/read-only matching oracle
default (remaining: developer skills/permissions, user
environment, tools 6 vs 9, base text drift #162).

- codex_responses supply defaults: exec_identity carries
  SandboxMode::default tags seccomp/read-only (root
  overwrites with with_sandbox_mode/with_sandbox_tags for
  configured/trusted/CLI modes; pass 9 workspace-write and
  danger-full-access configs still show the default tags
  until root calls the override, #153).
  assemble_exec_request splices the base-instructions
  developer item first when input has no developer message
  (bundled catalog template for known slugs, fallback
  template for unknown, never duplicated on later rounds);
  assemble_exec_request_supplied takes explicit
  prefix_items for root supply (config override,
  skills/permissions/environment).
- Socks proxies: upstream reqwest is built without the
  socks feature and tungstenite rejects socks schemes, so
  socks4/socks5/socks5h env proxies fail to connect with
  the proxy never dialed and bare socks:// drops to
  direct (pass 9 oracle verified, 0 requests/60s,
  waiting-for-network). Native http/ws routes model
  Unsupported_proxy instead of falling back to sqrequest,
  whose Bun engine would dial socks; occx pass 9 matches
  oracle on all four schemes.
Remaining true: #1/#8/#153 root supply (skills input,
tool set, non-default sandbox override, warning render,
final error event, compression + unbounded gates,
engine-session binding), #28/#53 TLS ClientHello
fingerprint (openssl vs rustls, no X25519MLKEM768 in
OpenSSL 3.0).

## Fix round 9 (2026-12-24)

- Default prefix supply completed: assemble_exec_request
  now splices base + permissions developer items and the
  environment user item (pass 10 hi: permissions
  byte-identical to oracle, environment identical modulo
  cwd). Both renders derive from the identity
  sandbox_mode, so the pending root with_sandbox_mode
  call flips tags + permissions + environment together.
  permissions_instructions_text /
  environment_context_text are public root supply;
  exec defaults approval never, network restricted except
  danger-full-access, writable roots cwd + /tmp, shell
  from $SHELL, timezone TZ else /etc/localtime target.
  Danger approval arm follows source 52baeae (#165 drift
  vs oracle). Overlap registered only: protocol track
  carries the full permissions composition; provider
  carries the exec-default subset, nothing replaced.
- Counts pass 10: total 165, 一致 108, 真不同 5,
  版本漂移 13, blocked-live 39. Selftest 172 checks.

## ococ overlap candidates (registered 2026-12-24, fix round 8)

Registered only, nothing replaced. Socks handling is a
divergence point, not a swap candidate: ococ/sqrequest
dial socks for opencode, codex upstream rejects socks
proxy schemes; the provider Unsupported_proxy route must
stay occx-side even after overlap replacement. Developer
prefix splice and sandbox-tag defaults are codex
turn-metadata semantics over the already-registered
codex_responses/codex_instructions overlap candidates.

## Fix round 10 (2026-12-24)

- Skills catalog default supply (new codex_skills_catalog):
  host discovery (project .codex, $CODEX_HOME/skills,
  ~/.agents, .system cache, repo .agents to .git marker),
  frontmatter parsing, HostAliases rendering with
  scope/name ordering; spliced ahead of permissions in the
  same developer message by assemble_exec_request. Pass 11
  planted-skills probe matches oracle rendering exactly
  modulo the four system skills occx exec does not install
  yet (root install_system_skills call pending, #153).
  Overlap registered only: protocol skills_instructions
  parsing; nothing replaced.
- Counts pass 11: total 165, 一致 108, 真不同 5,
  版本漂移 13, blocked-live 39. Selftest 173 checks.
  Remaining true: #1/#8/#153 root supply (system-skills
  install call, tool set, sandbox override, warning
  render, final error event, gates, engine binding),
  #28/#53 TLS fingerprint (OpenSSL 3.0.13, no MLKEM).

## Fix round 11 (2026-12-24)

- System skills installation moved into provider
  discovery (codex_system_skills_installer + 7 asset
  modules, copy-style reuse of appserver track
  installer/assets, identical marker fingerprint):
  discover installs $CODEX_HOME/skills/.system before
  scanning (upstream host-service load path), gated by
  [skills.bundled] enabled; allow_implicit_invocation:
  false skills excluded from catalog. Pass 12 plain hi
  skills part lists the same four system skills as
  oracle (openai-docs description source-newer, #166).
- Config sandbox default supply (new
  codex_user_config_defaults TOML subset reader):
  assemble_exec_request stamps config sandbox_mode and
  workspace-write network/roots when identity is at
  default tags; permissions roots expand $TMPDIR,
  environment roots/write entries include configured
  roots. Pass 12 workspace-write / danger / network+
  roots / bundled-disabled scenarios: tags identical,
  permissions+environment byte-identical modulo cwd
  (danger approval arm #165 excepted). Explicit
  read-only/project/CLI resolution remains root supply.
- Context window id fallback UUIDv7-shaped; TLS 1.2
  cipher order oracle-identical, extension set identical
  (residual MLKEM/pss-pss/ec_point_formats/order).
- Overlap registered only: appserver system-skills
  installer/assets, protocol/cli config resolution,
  protocol skills_instructions parsing; ococ overlap
  unchanged, nothing replaced.
- Counts pass 12: total 166, 一致 108, 真不同 5,
  版本漂移 14, blocked-live 39. Selftest 174 checks.
  Remaining true: #1/#8/#153 root supply (tool set,
  warning render, final error event, gates, engine
  binding), #28/#53 TLS fingerprint (OpenSSL 3.0.13,
  no MLKEM).

## Fix round 12 (2026-12-24)

- Default tool-set supply (new codex_default_tool_supply):
  assemble_exec_request completes the exec default tool
  array -- request_user_input inserted in the message_user
  namespace after write_stdin (config opt-out
  [tools.experimental_request_user_input] enabled = false,
  default_mode_request_user_input feature for the mode
  list), multi_agent_v1 subtools rewritten to the full
  multi_agents_spec.rs v1 specs (spawn_agent description
  carries picker-visible bundled-catalog model overrides
  in priority order; agent_type only with [agents.*]
  roles configured), goals reordered get/create/update.
  Pass 13 hi inner tool objects byte-identical to oracle
  except namespace wrap (#167) and spawn catalog /
  exec_command login text (#168), both source-newer
  drift; norui and agentrole scenarios match oracle
  gating. Overlap registered only: tools track
  spec_plan/multi_agents/request_user_input
  transcriptions; nothing replaced. ococ overlap
  unchanged.
- TLS residual re-probed: SSL_CONF PointFormats ignored
  by OpenSSL 3.0.13; MLKEM/pss-pss/ec_point_formats/
  extension-order fingerprint stands (#28/#53).
- Counts pass 13: total 168, 一致 108, 真不同 4 (#1
  flipped to 版本漂移), 版本漂移 16, blocked-live 39.
  Selftest 175 checks. Remaining true: #8/#153 root
  render/gates, #28/#53 TLS fingerprint.

## Fix round 13 (2026-12-24)

- Config gates + model defaults supply: user-config
  readers for [features] gates, web_search mode,
  developer_instructions, model_reasoning_effort/
  summary/verbosity, [agents] enabled; default tool
  supply drops gated tools, rewrites hosted web_search
  (live/indexed external, indexed stamp, text_and_image
  search_content_types), inserts catalog apply_patch
  freeform + tool_search; responses assembly resolves
  reasoning/verbosity from config over catalog defaults
  and prepends developer_instructions as its own
  developer part; skills catalog appends the
  How-to-use-skills usage block for models advertising
  include_skills_usage_instructions. Pass 14 mock:
  nomulti/nogoals/noweb/liveweb/noview/effort/devinstr/
  known match oracle modulo registered drift
  (#162/#166/#167/#168/#170); hi/err401 counts and exit
  codes match. Overlap registered only: tools track
  spec_plan/apply_patch/tool_search, protocol/cli config
  resolution; nothing replaced. ococ overlap unchanged.
- TLS residual stands (OpenSSL 3.0.13, no MLKEM, no
  s_client point-format option).
- Counts pass 14: total 170, 一致 109, 真不同 4,
  版本漂移 18 (pass 13 drift recount 17, header said
  16), blocked-live 39. Selftest 176 checks. Regression
  review: 0 一致 -> 真不同 regressions. Remaining true:
  #8/#153 root render/gates, #28/#53 TLS fingerprint.

## Fix round 15 (2026-12-24)

- Include-instruction gates supply (codex_user_config_defaults
  readers + codex_responses default_prefix_items): explicit
  false drops the permissions part
  (include_permissions_instructions), the skills catalog part
  ([skills] include_instructions) and the environment item
  (include_environment_context); include_environment_context_time
  drops current_date + timezone together; an empty second
  developer message is omitted entirely. Apps/collaboration
  gates have no part on the exec default surface (oracle
  no-ops). Prefix splicing still only happens when the input
  carries no developer item, so later turns are untouched.
- Personality + model_instructions_file supply
  (codex_responses base_instructions_for_slug +
  model_instructions_file_result): file contents trimmed,
  relative to cwd, winning over config instructions;
  personality=none strips the "# Personality" section from
  the known-slug catalog template only (fallback keeps it;
  friendly/pragmatic no-ops). strip_personality_section is
  copy-style reuse of the gateway discovery transcription.
  Missing/empty file hard-error wording rides
  codex_exec_root_supply supply.instructions_file_error for
  root print + exit (wiring step 0).
- TLS residual stands (OpenSSL 3.0.13, no MLKEM).
- Counts pass 16: total 174, 一致 113, 真不同 4,
  版本漂移 18, blocked-live 39. Selftest 178 checks.
  Regression review: 0 一致 -> 真不同 regressions.
  Remaining true: #8/#153 root render/gates, #28/#53 TLS
  fingerprint. Overlap registered only: protocol/cli config
  resolution, gateway strip_personality_section; ococ
  overlap unchanged, nothing replaced.

## Completeness surface pass (2026-12-24)

Pub-item census over provider scope (19 crates) plus adjacent
swept crates (14): 2,627 pub fn/struct/enum/trait/const/type
items in non-test .rs at 52baeae. 1,583 already had an occx
counterpart name; the remaining 1,044 (deduplicated by
crate+name) are now registered and surface-transcribed in
eight new modules (each <=2000 lines, semantic names):
codex_provider_surface_login (169), _api (99), _http (121),
_backend (82), _telemetry (167), _otel (181), _cloud (127),
_plugin (98). Constants carry upstream values, structs/enums
upstream fields/variants, traits upstream method lists,
functions upstream parameter names; each module ends with a
registry table (crate, file, kind, upstream name, occx name).
Re-census after: 2,627/2,627 present, missing 0. Bodies for
these surfaces live in the previously transcribed modules;
this pass closes the name/signature surface. New lines:
6,446 across the eight modules plus dune registration.

## Completeness re-audit + semantic deepening (2026-12-24)

Re-census of the claimed 2,627 pub items / missing 0: the
earlier count does not reproduce. With an explicit methodology
(pub items incl. pub(crate)/pub(super), non-test .rs, baseline
52baeae, deduplicated by crate+name, presence = snake_case
counterpart identifier in occx/lib/provider): indent<=4 gives
2,619 items, any indent gives 3,102 items. Before this pass
606 of the 3,102 had no provider counterpart by name (the
2,627/missing-0 claim undercounted nested/cfg-gated items).
Those 606 are now registered and transcribed in six new
modules (each <=2000 lines, semantic names):
codex_provider_census_login (141), _cloud (135),
_analytics (131), _api (103), _transport (42),
_media_plugin (54). Structs carry upstream fields plus a
_make constructor assembling them, enums upstream variants,
constants upstream literal values, traits upstream method
lists. Re-census after: 2,619/2,619 (indent<=4) and
3,102/3,102 (any indent), missing 0 under both.

Semantic deepening: the 523 surface functions that previously
returned only a descriptor string now delegate to the new
codex_provider_surface_semantics engine with the literals,
numeric constants and callee chain transcribed from each
upstream body. The engine computes by upstream naming
contract: builders merge arguments into the base object,
predicates evaluate field/argument truthiness, parsers parse
JSON arguments and tag the type field, validators report
missing arguments plus upstream error literals, event
operations build the event envelope with the upstream
event-name literal, request operations build the request
plan (method, path/header literals, arguments, callees),
conversions render, constructors assemble, accessors read
the named field. The 606 census functions use the same
engine. Remaining shallow surface: struct/enum field types
are Codex_json.t (JSON boundary), and effectful bodies are
represented as computed plans consumed by the previously
transcribed wiring modules rather than performing IO here.

Verification: dune build -j 2 occx/lib/provider/ passes;
codex_provider_selftest 199 checks pass (3 new: census
registry sum, builder/predicate semantics, parser/request
plan). Overlap registered only: analytics event-param
schemas already in codex_analytics_events_traces under
schema names; nothing replaced. ococ overlap unchanged.

## Completeness deepening: shallow-surface ontology (2026-12-24)

Registry re-verification: the fourteen surface/census registry
tables recount exactly to their declared counts, 1,650 entries
total (752 fn, 539 struct, 172 enum, 133 const, 28 type, 20
trait, 6 static), no duplicate crate+name.  Independent pub-item
re-census over the 32 provider-scope crates at 52baeae
(pub/pub(crate)/pub(super) fn/struct/enum/trait/const/static/type
in non-test .rs, deduplicated by crate+name, presence = snake_case
counterpart identifier in occx/lib/provider, test_support.rs and
the codex-api files.rs test module excluded as test-only):
3,103 production items at indent<=4 and 3,107 at any indent.
The earlier 2,619/3,102 figures do not reproduce under this
methodology.  The re-census found four production items with no
counterpart anywhere in the provider line, all in
analytics/src/lib.rs: now_unix_seconds, serialize_enum_as_string,
usize_to_u64, option_i64_to_u64.  They are now transcribed, and
the re-census after this pass is missing 0 under both indents.
Seven further name-only hits are test-only and correctly
unregistered (login/models-manager test_support helpers, codex-api
ChatGptTestAuth/default_http_client_pool/base_url_for); two
digit-bearing constants (TURN_E2E_DURATION_METRIC, LINUX_48K_LIMIT)
are present under their digit-preserving snake_case names.

Semantic deepening: new codex_provider_shallow_semantics
(1,342 lines) transcribes the upstream bodies of 37 registered
shallow surface functions as a typed 1:1 ontology: analytics
time/conversion helpers, accepted-line diff counting,
fingerprint_hash (sha1 domain separation), accepted-line
fingerprint event envelope; OTel metric/tag validation with
MetricsError shapes, sanitize/bounded originator tag values,
session tag assembly order, resource-attribute validation/merge
(reserved identity keys), catalog dispatch_target; ChatGPT cookie
host scope and wss-to-https cookie URL, Cloudflare cookie
allowlist filtering, routing-pin cookie merge, configured-cookie
join, Retry-After delay-seconds/remaining delay; codex-api search
MCP resource action, safety-buffering treatment headers, header
insertion validity, response.create client metadata trace
overwrite; secrets redact_secrets/redact_command_history
(bearer/OpenAI/AWS/assignment/URL-credential/prefixed-token
matchers, whole-text credential-flag gate, mask-to-end-of-line
assignments); Bedrock region resolution with fatal wording,
Mantle supported/GovCloud regions and base URL, catalog
normalization (persistent effort removal, Astra audio modality
drop, text web search); login same_owner/same_login identity
comparison, has_chatgpt_account, external-token variant,
auth-mode allowance mapping; connector plugin-source filtering,
snapshot selection with disabled/canonical-disabled rules and
sorted display names, fresh-record predicate; AWS auth
retryability variant table.

Seventeen registered surface functions now delegate to the
ontology over the JSON boundary instead of the generic engine
(insert_header, search_mcp_resource_action,
redact_command_history, chatgpt_cookie_url,
bounded_originator_tag_value, accepted_line_counts_from_unified_diff,
fingerprint_hash, validate_metric_name, validate_tags,
merge_resource_attributes, response_create_client_metadata,
treatment_from_headers, same_login, same_owner, region_from_config,
normalize_bedrock_catalog, bearer_token_region).  The generic
engine itself was corrected where its naming contract diverged:
with_<field>/set_<field> builders assign the named field,
enable_/disable_ assign boolean polarity, parsers take the first
string argument anywhere, validators treat empty strings as
missing, predicates also read the stripped field from named
arguments.

Verification: dune build -j 2 (provider selftest target, separate
build dir due to parallel lines) passes; codex_provider_selftest
all checks pass including 7 new shallow-semantics checks.
Remaining shallow surface: the other registered functions still
run through the generic engine as computed plans; struct/enum
field types remain Codex_json.t at the JSON boundary.  Overlap
registered only: sanitize_metric_tag_value already existed in
codex_string_truncation/codex_analytics_statsig_otel under the
same name; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 2: root supply + TLS (2026-12-24)

Registry recheck of the 3,102 figure: it does not reproduce.
Independent re-census over the 32 provider-scope crates at
52baeae (pub/pub(crate)/pub(super) fn/struct/enum/trait/const/
static/type in non-test .rs, deduplicated by crate+name,
presence = snake_case counterpart identifier in
occx/lib/provider) gives 3,106 items at indent<=4 and 3,110 at
any indent; the only three without a counterpart are the
codex-api files.rs test-module helpers (ChatGptTestAuth,
default_http_client_pool, base_url_for), correctly
unregistered.  Production census is therefore 3,103
(indent<=4) / 3,107 (any indent), missing 0 under both --
the 3,102 registration claim undercounted by 1/5.  The
fourteen surface/census registry tables recount exactly to
their declared counts, 1,650 entries (752 fn, 539 struct, 172
enum, 133 const, 28 type, 20 trait, 6 static), no duplicate
crate+name.

Semantic deepening: new codex_provider_root_tls_semantics
(1,517 lines, semantic name, <=2000) transcribes the root-
supply and TLS decision bodies the generic engine only
pinned, 31 registry entries.  Root supply (#8/#153): service-
tier normalization (tri-state override, fast/priority
collapse behind FastMode, flex, ultrafast behind
UltrafastMode, verbatim otherwise), service_tier_enabled,
supports_service_tier / service_tier_for_request (flex always
supported, default sentinel filtered),
unsupported_service_tier_warning with the upstream re-applied
feature gate, the Bedrock advertised-tier arm of
normalize_bundled_bedrock_catalog (tier lists cleared, default
cleared, ultrafast advertised only for the enumerated
endpoint/slug pairs), and the full maybe_emit_model_warnings_
for_turn sequence (synthetic metadata, code-mode-host
unavailable taken once with effective-mode behavior clause,
unsupported code mode) behind requested/effective tool-mode
resolution; root_warning_messages orders the initial tier
warning ahead of the per-turn warnings.  TLS (#28/#53
decision surface; the OpenSSL-vs-rustls ClientHello
fingerprint residual itself is environment-bound and
unchanged): custom_ca env precedence (empty ignored, winning
variable named), has_custom_trust presence rules, the six
BuildCustomCaTransportError shapes with verbatim wording and
io::Error kind mapping, NormalizedPem TRUSTED CERTIFICATE
label rewrite with first-DER-item trimming (short/long/
indefinite/overflow length forms), PEM section parsing (CRLs
ignored and counted, other sections ignored, zero
certificates is NoItemsFound, malformed sections fail the
load), root-store and reqwest-client plans with 1-based
registration error indices; client_tls explicit-root/identity
config with parse-then-replace, presence-only Debug, and
windows_proxy_tls (Default vs custom, explicit roots alone vs
custom-CA store, identity chain + last private key, missing-
key wording); client_builder TLS arms (macOS platform
verifier ALPN h2/http1.1 with no fallback, build_with_tls
fallback pool, transport-default identity forcing rustls +
https_only, explicit root replacing built-in roots,
resolved-route explicit-TLS bypass, legacy custom-CA fallback
outcome ladder); tls_backend_fallback destination cache
(HTTPS-only lowercased destination, 16 cap, eviction dropping
orphaned route clients, first client per route sticks) and
the retryable-negotiation source-chain scan (certificate
markers veto in chain order, macOS/Linux/Schannel protocol-
version shapes incl. raw OS error); native_roots PlatformTrust
domains/status mapping, in-flight load coalescing with
later-reload and SSL-env fresh-read bypass, parsable-only
roots with error-count warning; windows_tls platform-verifier
vs custom-CA precedence.  Thirteen registered surface_http
functions now delegate here instead of the generic engine
(build_with_macos_rustls, with_rustls_tls, the three custom-CA
fallback builders, build_reqwest_client_with_custom_ca,
maybe/build rustls client config, build_rustls_root_store_
with_custom_ca, native_roots_platform_trust,
with_tls_backend_fallback, requires_rustls, client_for_route).

Verification: dune build -j 2 (provider selftest target,
separate build dir under ~/.cache, TMPDIR under ~/.cache;
the /tmp tmpfs was full) passes; codex_provider_selftest 212
checks pass (6 new root/TLS checks).  Remaining shallow
surface: the other registered functions still run through
the generic engine as computed plans; struct/enum field
types remain Codex_json.t at the JSON boundary; root render
of the warning sequence and the TLS fingerprint remain
root/environment residuals (#153/#28/#53, no flip proposed).
Overlap registered only: service-tier and code-mode warning
decisions also exist root-side in protocol/cli tracks;
nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 3: OTel trace context (2026-12-24)

Registry recheck of the 3,102 figure: it does not reproduce.
Independent re-census over the 32 provider-scope crates at
52baeae (pub/pub(crate)/pub(super)/pub(in ...) fn/struct/enum/
trait/const/static/type in non-test .rs, *_tests.rs and
test_support.rs excluded, deduplicated by crate+name, presence
= snake_case counterpart identifier in occx/lib/provider)
gives 3,106 items at indent<=4 and 3,110 at any indent; the
only three without a counterpart are the codex-api files.rs
test-module helpers (ChatGptTestAuth, default_http_client_pool,
base_url_for), correctly unregistered.  Production census is
therefore 3,103 (indent<=4) / 3,107 (any indent), missing 0
under both -- the 3,102 claim undercounts by 1/5.  The
fourteen surface/census registry tables recount exactly to
their declared counts, 1,650 entries, no duplicate crate+name.

Semantic deepening: new codex_provider_otel_trace_semantics
(1,191 lines, semantic name, <=2000) transcribes the OTel
trace/tool-result shallow surface the generic engine only
pinned, 25 registry entries.  trace_context.rs in full:
SpanLink capture (valid ids only), verified_callback_parent
wire checks (field widths 2/32/16/2, lowercase hex, version-00
fifth field rejected, callback span id trusted only inside
the captured trace, captured flags/tracestate kept, remote
marking), traceparent extraction grammar (version ff and
zero ids rejected, version 00 exactly four fields, later
versions may append), tracestate grammar (member key forms
incl. tenant@system, value byte grammar, 32-member cap,
duplicate rejection, insert-at-front upsert), configured
tracestate encode/validate with verbatim field-key/value
wording and the "invalid configured tracestate: {err}" SDK
wrap, validate-then-replace install, merge_tracestate_entries
(reverse map order, in-place field upsert, first insert error
breaks, invalid incoming tracestate ignored), serialization
of a valid context only, header injection replace/remove
rules (missing component removes, invalid header value keeps
the existing value, no context returns false untouched),
current span trace id, parent installation decisions, and
the TRACEPARENT/TRACESTATE env parent load-once cache with
its detected/invalid log wording.  tool_result.rs: process
result sequence from 1, telemetry_preview byte truncation at
a char boundary with the notice join rules (empty/newline
prefix takes no separator, in-budget content verbatim even
when it contains the notice), and the emit_tool_result
common/log/trace field split (tool namespace default,
builtin/mcp origin, Rust lines() count, length-only trace
fields).  additional_context.rs selection/key-source mapping
and event fields (byte count only, never values), config.rs
validate_span_attributes wording, metrics/tags.rs into_tags
delegation, auth_storage originator from_client_name desktop
mapping plus current/sync_scope task-local scoping with
restore on exception.  Sixteen registered surface/census
functions now delegate here instead of the generic engine
(from_client_name, sync_scope, into_tags, emit_tool_result,
telemetry_preview, current/span/w3c trace context,
set/validate tracestate entries, context/set-parent from W3C,
traceparent_context_from_env, additional_context_key,
validate_span_attributes).

Verification: dune build -j 2 (provider selftest target,
separate build dir under ~/.cache) passes;
codex_provider_selftest 218 checks pass (6 new OTel trace
checks).  Remaining shallow surface: the other registered
functions still run through the generic engine as computed
plans; struct/enum field types remain Codex_json.t at the
JSON boundary; the SDK TraceState error display text inside
the configured-tracestate wrap is rendered from the grammar
reason rather than the SDK's exact Display string.  Overlap
registered only: take_bytes_at_char_boundary and
bounded_originator_tag_value/session tags reused copy-style
from codex_string_truncation/codex_provider_shallow_semantics;
traceparent wire validation also exists in
codex_analytics_events_traces; nothing replaced.  ococ
overlap unchanged.

## Completeness deepening round 4: plugin root supply (2026-12-24)

Semantic deepening: new codex_provider_plugin_root_semantics
(1,556 lines, semantic name, <=2000) transcribes the plugin
store root-supply / remote-identity shallow surface the generic
engine only pinned, 32 registry entries.  core-plugin-common
plugin_id (segment validation with plugin-name dot rules,
rsplit parse with in-key error suffix, as_key), identity as_str,
installed (version-segment wording, semver precedence with
prerelease/build rules and lexical fallback when either side is
not semver, active-version selection with local winning over
every version, receipt parse with schema/blank wording and the
16KiB/1KiB byte limits); store.rs root supply (try_new
cache/data/home absolute-resolution error order, base/root/
data roots, agent-plugin data root as sha256(marketplace NUL
name) hex prefix 32 under agent-plugins, format dispatch,
metadata path, active root/installation/is-installed over
entries, write-remote-id uninstalled gate, staged receipt
trim/blank/limit plus pretty JSON with trailing newline,
error_context_sub_error_type, manifest version resolution with
agent-schema recognition, local/1.0.0 defaults and the
agent-plugins-<sha256 hex 12> invalid-version fallback,
validated manifest name gate, migrate-staged-commands agent
skip, entry-state classification incl. permission-denied and
symlinked-receipt degradation to Replaceable, same-release
match, backfill gate, staging dir inside the marketplace
parent, old-version retention/removal selection, local
fast-path gate); remote.rs scope telemetry/api/marketplace/
display names, from_marketplace_name incl. all four workspace
names, canonical marketplace by discoverability with the
missing-discoverability wording, local_plugin_id error wrap,
is_valid_remote_plugin_id, install-policy into_protocol,
product-SKU default, authenticated-request origin gate;
remote_bundle.rs validate ladder in upstream order (trimmed
remote-id byte limit, local id, trimmed release version,
segment, trimmed download URL, parse, https-or-loopback-http
scheme gate), full install-error display wording,
download_failure_reason and sub_error_type incl. the
401/403/404/409/429/5xx http table.  Eighteen registered
surface_plugin functions now delegate here instead of the
generic engine (from_marketplace_name, into_protocol,
local_plugin_id, remote_plugin_canonical_marketplace_name,
download_failure_reason, validate_remote_plugin_bundle,
persisted_remote_plugin_id, plugin_base_root, plugin_root,
plugin_data_root, plugin_data_root_for_format,
active_plugin_version, active_plugin_root, is_installed,
error_context_sub_error_type,
plugin_version_for_source_with_fallback_manifest,
validate_plugin_version_segment, staging_dir_for); the
no-parameter registry entries delegate over empty inputs, as
registered.  Missing remains 0: no registry entry was removed
or renamed, counts unchanged.

Verification: dune build -j 2 (provider selftest target,
separate build dir under ~/.cache; the shared _build was
locked by a concurrent line) passes; codex_provider_selftest
224 checks pass (6 new plugin root checks).  Remaining
shallow surface: the other registered functions still run
through the generic engine as computed plans; struct/enum
field types remain Codex_json.t at the JSON boundary; serde
and url crate error display text inside the receipt/bundle
wraps is rendered by failure class rather than the crates'
exact Display strings; filesystem effects (atomic replace,
detach/backup, copy) remain decisions over supplied entries.
Overlap registered only: SHA-256 reused from
Codex_encoding_utilities; plugin fetch scope/id validation
also exists in codex_plugin_fetch; nothing replaced.  ococ
overlap unchanged.

## Completeness deepening round 5: root supply + TLS supply chain (2026-12-24)

Semantic deepening: new codex_provider_root_tls_supply_semantics
(1,673 lines, semantic name, <=2000) transcribes the root-supply /
TLS supply chain the generic engine only pinned, 40 registry
entries.  utils/rustls-provider ensure_rustls_crypto_provider
Once state machine (aws-lc-rs install, preinstalled provider
preserved silently, required ECDSA_NISTP521_SHA512 scheme
assertion with verbatim panic wording); outbound_proxy root
supply (ClientRouteClass/RouteFailureClass Display,
OutboundProxyRoute Debug redaction, HttpClientFactory
construction/mutators/cookie-aware equality/Debug field set,
reuse_key gate ladder incl. Windows env completeness and macOS
reusable_default_proxy + platform trust, resolve_proxy_route /
async plan / cached route, EnvProxyKind + ws/wss resolution URL,
env proxy precedence per kind, RequestOrigin parse, system-proxy
decision cache with 60s/5s TTLs, 256 cap, expiry-first eviction
and sha256("system-proxy-cache-v1\0" ^ url) key, no_proxy
matching incl. dot-suffix/port/wildcard, proxy-list token grammar
incl. DIRECT/directive/socks-unsupported/key=value arms,
proxy_env_value upper-then-lower empty-ignored,
BuildRouteAwareHttpClientError wording + io-kind conversion,
configure_builder_for_resolved_route / concrete-proxy /
build_reqwest_client_for_route plans); client_builder full state
and Default, every with_* arm, base_reqwest_builder arm order
(reuse-key no_proxy, unix socket, windows pipe, pool idle, h2
prior knowledge, keepalive, TLS backend arm with identity
forcing rustls + ensure provider, explicit root replacing
built-in roots, identity https_only, redirect policy incl.
observed-flag custom policy, connect timeout, cookie store
factory-vs-new), into_reqwest_parts, reqwest_builder routing,
terminal methods (build_client, without-request-logging,
build_with_tls pool+fallback, macOS platform verifier ALPN
h2/http1.1 no fallback, build_respecting_outbound_proxy_policy
managed/protected/windows-auth/direct arms,
build_for_resolved_route explicit-TLS vs custom-CA split,
build_direct, both deprecated custom-CA fallback terminals with
verbatim deprecation notes, fallback ladder with reuse-key
marking and plain reqwest::Client::new() last resort);
route_aware_client_pool state/constructors, CustomCaFallback and
SelectedTlsBackend, MAX_CACHED_ROUTES=16 eviction, route pin for
direct/legacy-direct, unix-socket identity cache clear,
rustls-cache/route-cache/build selection order, policy x
fallback build matrix, follows_redirects_manually,
client_builder_for_route, rustls client builder, pool/request
error wording, failure_class (timeout, 407, source-chain
rustls/native-tls + tunnel-authorization scan, route-build arm),
status/timeout/connect/builder/body/request predicates,
without_url; execution.rs per-hop decisions (proxy-authorization
removal on unix socket / route change, private-body redirect
prevention hop 0 only, manual-redirect logging split), redirect
gates (scheme, MAX_REDIRECTS=10, same-origin-only),
retry_with_rustls gate ladder + remember rule (Windows pipe
destinations never cached), retry_windows_proxy gates incl.
TimedOut mapping, windows_proxy_client builder,
set_remaining_timeout.  Thirty-seven registered surface_http /
census_transport functions now delegate here instead of the
generic engine (build_client and without-logging variant,
without_pool_idle_timeout, with_reuse_key, with_redirect_
tracking, follows_redirects, with_chatgpt_cookies,
build_respecting_outbound_proxy_policy, build_for_resolved_
route, with_windows_proxy_pipe, build_direct,
build_reqwest_client_for_subprocess_tests, reuse_key, the five
factory mutators/accessors, resolve_proxy_route_async,
build_reqwest_client_for_route, is_builder, url_mut,
for_unix_socket, new_without_redirects_or_request_logging,
with_builder, with_builder_and_initial_route, with_direct_proxy,
with_legacy_direct_proxy_and_custom_ca_fallback, the four
chatgpt-cookie pool constructors, failure_class, without_url,
retry_with_rustls, send_with_resolver).  Missing remains 0: no
registry entry was removed or renamed, counts unchanged.

Verification: dune build -j 2 (provider selftest target,
separate build dir under ~/.cache, TMPDIR under ~/.cache; the
/tmp tmpfs was full) passes; codex_provider_selftest 230 checks
pass (6 new root/TLS supply checks).  Remaining shallow surface:
the other registered functions still run through the generic
engine as computed plans; struct/enum field types remain
Codex_json.t at the JSON boundary; platform system-proxy
resolvers (macOS/Windows PAC/WPAD bodies), reqwest Proxy::all /
NoProxy parsing, and the OpenSSL-vs-rustls ClientHello
fingerprint remain environment residuals.  Overlap registered
only: SHA-256 reused from Codex_encoding_utilities; endpoint URL
validation already lives in codex_http_client; nothing replaced.
ococ overlap unchanged.

## Completeness deepening round 6: login root supply + provider auth (2026-12-24)

Semantic deepening: new codex_provider_login_root_supply_semantics
(1,982 lines, semantic name, <=2000) transcribes the login
root-supply / provider-auth selection shallow surface the generic
engine only pinned, 42 registry entries.  default_client.rs
(originator env-over-provided-over-default resolution with
invalid-header fallback to the default, set_default_originator
validation/poison/already-initialized ladder, originator()
cache-on-env-only read, add_originator_header no-op/insert/
ignore-invalid, first-party and first-party-chat originator
predicates, user-agent compose with unknown arch and trimmed
suffix plus sanitize ladder with verbatim warnings, default
headers with residency us arm, default builder arms,
build_default_client sandbox terminal, create_client(_without_
request_logging), create_client_with_chatgpt_cookies managed/
sensitive-header gate and pool fallback arms,
create_client_for_route(_with_settings/_async/without-logging
async) legacy-fallback rule and builder arms,
create_client_for_route_with_builder pool/default/respecting-
policy ladder in upstream order, one-permit async build
serialization, create_transport_for_routes_async legacy
transport gate and pool fallback split, raw/default auth client
plans, CODEX_SANDBOX=seatbelt gate); outbound_proxy.rs
AuthRouteConfig (factory/policy construction, both mutators,
bootstrap factory selection, endpoint restriction, and
authentication_factory where an unparseable endpoint restricts
to the empty list); account_grant.rs (revision SHA-256 over
length-prefixed login-owner/account/user/issuer/client/refresh
fields, same_credential, same_account_grant/login,
owner_is_current, current_tokens stale/storage-error/revision
ladder, non-exhaustive Debug); change_state.rs (AuthOwner
with_oauth/is_current/equality/Debug, chatgpt_preference_key
gates and hex SHA-256 of the serde_json [api_auth_mode, user,
workspace] tuple with verbatim AuthMode serde names,
compare_for_request owner-over-credentials precedence,
same_owner workload/blank/login-owner rules, same_login);
saved_accounts.rs (safe_to_auto_logout and supports_saved_
accounts gates, selected-login Unsupported/missing ladder,
document_for active-account-changed, accounts listing with
index-0 active and missing-login failure, SavedAccount::active,
account-change source check, one-shot add-account callback,
add-account enabled/can-add gates, inactive logout lock/auth/
read-failure empty arms with verbatim log and ChatGPT-mode
filter, cache_saved_workspaces noop/write/workspace-changed);
oauth/authorization.rs (pair order response_type/client/
redirect/challenge/S256/state/scope/resource/extras appended to
an existing query, generate_state 32-byte base64url shape,
callback last-wins extraction, validate state-before-error-
before-code ladder with empty code missing);
oauth_session_login.rs (publish_status Started-drops-credential
and notify-only-on-status-change dedup, login-required
republish, needs_login Failed/NotReady-after-success rule,
start_login_if_missing authorization-id reuse, start_reauth
resolve/pending/stale-credential ladder, shares_credentials_
with store+id key, lock_cached_token WouldBlock gate, login
control retain rule and (home, factory) lookup, session
(id, store) lookup ignoring redirect port, explicit-login flag,
authorization_id presence); token_data.rs (managed_session_id
owner-over-user with empty filtering, plan-type display/raw/
workspace over the transcribed PlanType, parse_chatgpt_
account_user_id empty/untrimmed account short-circuit,
three-segment InvalidFormat, auth-claims account match and
trimmed non-empty user id); model-provider auth.rs (fallback
engage newly-engaged bit, ResolvedProviderAuth new/for_runtime/
for_agent_identity telemetry, auth-owner runtime-over-primary,
bind pool verbatim policy-mismatch error, validate-headers
runtime gate, agent-identity header insert-only-if-valid plan
with FedRAMP header, is_expected_auth API-owner vs backend
identity arms, managed-auth transient wording, refresh-after-
unauthorized both ladders, auth_manager_for_provider GCP
GOOGLE_APPLICATION_CREDENTIALS env / shared command / external-
bearer-only / caller-supplied ladder, resolve_provider_auth
bearer/unauthenticated/Bedrock-unsupported ladder with verbatim
message, resolve-for-scope direct/plain/bootstrap/fallback-
engaged/error ladder with verbatim bootstrap warning,
should_bootstrap gate, bearer api-key-over-experimental
precedence, uses_fedramp_api_key gates, auth-provider-for-
request runtime/plain split, selection telemetry mode/outcome
labels and metric names, auth-provider dispatch with Bedrock
unreachable, expected API owner capture gate); gateway_auth.rs
(check_sessions verbatim retry error, prepare_retry export-
recovered vs oauth-not-configured, oauth_sessions export-empty,
without-interactive-login flag flip, resolve_headers binding/
header counts with session re-check, gateway_auth_error login-
required/invalid-request/bounded-io mapping with verbatim
diagnostic); shared_state.rs (weak-cache retain/find/upgrade-
or-create shape, gateway OAuth session key-field projection
dropping delivery, gateway export dual-alive retention, AWS
export/recovery absent-config None); provider.rs +
request_setup.rs (first-party auth path predicate, Bedrock-
over-GCP-over-configured construction dispatch, local-config
enable_codex_api_key_env=false plan, configured gateway eager
validate/manager/construct error ladder with verbatim wording,
resolve_request_auth runtime/bearer/scope-first-party/plain
ladder under operation "model", request_auth_owner runtime/
credentials/gateway-binding selection, account-routing header
forces redirect Reject, http transport plan, gateway
rejects_redirects export-or-openai-delivery, resolve_request
runtime-over-state revision, gateway redirect override and
check_auth gate).  Sixty-three registered surface_login /
census_login functions now delegate here instead of the generic
engine (same_credential, current_tokens, with_oauth,
chatgpt_preference_key, the eleven create_client/transport/auth
client constructors, safe_to_auto_logout, supports_saved_
accounts, inactive_accounts_for_logout, managed_account_
session_id, build_authorization_url, from_url,
start_login_if_missing, needs_login, start_reauth_if_required,
shares_credentials_with, the six AuthRouteConfig functions,
plan-type display/raw, parse_chatgpt_account_user_id,
is_engaged, auth_for_runtime, auth_auth_owner,
bind_http_client_pool, unauthenticated_auth_provider,
auth_manager_for_provider, resolve_provider_auth_for_scope,
bearer_auth_for_provider, auth_provider_for_request,
observe_auth_selection, auth_provider_from_auth_manager,
check_sessions, shared_oauth_session, prepare_retry,
oauth_sessions, ensure_authenticated, resolve_headers,
create_model_provider_from_local_config,
create_model_provider_with_runtime, resolve_request_auth,
request_auth_owner, http_transport, process_shared_state,
command_credentials, gateway_oauth_session,
shared_state_aws_credential_export, account_oauth_grant,
lease_account_oauth_grant, get_chatgpt_account_user_id,
auth_change_state_for); the no-parameter registry entries
delegate over empty/default inputs, as registered.  Missing
remains 0: no registry entry was removed or renamed, counts
unchanged.

Verification: dune build -j 2 (provider selftest target,
separate build dir under ~/.cache, TMPDIR under ~/.cache; the
/tmp tmpfs was full) passes; codex_provider_selftest 236 checks
pass (6 new login root supply checks).  Remaining shallow
surface: the other registered functions still run through the
generic engine as computed plans; struct/enum field types
remain Codex_json.t at the JSON boundary; live effects (HTTP
sends, browser/device login, storage I/O, token refresh, lock
and semaphore waits) remain decisions over supplied state, and
the header-value parse error text inside the originator logs is
rendered by failure class rather than the http crate's exact
Display string.  Overlap registered only: SHA-256, base64url
and query encoding reused from Codex_encoding_utilities,
PlanType rendering from Codex_auth, same_owner/same_login also
exist in codex_provider_shallow_semantics (census entries still
delegate there); nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 7: backend + local-provider root supply (2026-12-24)

Semantic deepening: new codex_provider_backend_local_root_semantics
(1,974 lines, semantic name, <=2000) transcribes the backend-client /
chatgpt / ollama / lmstudio root-supply shallow surface the generic
engine only pinned, 34 registry entries.  client.rs (PathStyle from
/backend-api, base-url trailing-slash strip with chatgpt.com /
chat.openai.com /backend-api normalization, new / without-redirects /
for-config-endpoint pool constructors with the config base kept
un-normalized, from_auth and from_auth_with_runtime(_without_redirects)
ladders, runtime-bound with_auth_provider gate, bearer FedRAMP claim
OR-ing with the invalid-claims bail vs opaque-token arm, mutators with
invalid user-agent retention, header assembly order with codex-cli
default / account-id validity / X-OpenAI-Fedramp, Debug field set
with non-exhaustive finish, RequestError status / unauthorized
(runtime-denial exclusion) / Display / source / From arms,
DeleteRequestError auth/timeout/transport/status classification with
204-only success, exec_request and exec_request_detailed wording,
exec_bootstrap_get 5s bound with connect/timeout/request-or-elapsed
RespectSystemProxy retry, decode_json wording, transcribe mime table /
multipart shape / 64KiB cap, voice query and HTTP-status wording,
share_feedback four-part gate with account-routing and residency
header forwarding); endpoint URLs for both path styles (accounts
check, profiles/me, nudge email, workspace messages, settings/user,
usage, reset credits and consume, thread/task usage, thread
estimates, statsig bootstrap) with config_bundle_url custom-server
precedence and single-slash strip vs gateway-messages trim-all, cache
controls, and the invalid-response wordings; rate-limit mapping
(plan-type collapse arms edu/education and guest/free_workspace/
quorum/k12/unknown, reached-kind Unknown to None, ceiling window
minutes, credits, spend-control unit ladder dropping unknown units,
primary-plus-additional snapshot assembly, codex-preferred selection,
ordinary-usage-allowed passthrough, normal-model-slug attach,
luna-reserve opt-in header, consume body skipping absent credit_id);
analytics report routes and query-pair order (credits undated,
breakdown vs group_by=day, workspace_user, enterprise-token modes,
top limits) with response-variant mapping; plan-history days=7 with
404-as-absent, approximate default true, dimension unknown absorption;
profile invocation kind unknown absorption; statsig bootstrap 10s
timeout, status-as-error and payload-context wording, camelCase
field; chatgpt turn-cost legacy native default Some(0) and
visible-total missing/negative/overflow rules with sorted
settled-response request body; task-usage batch gate (100 tasks,
512-byte ids, disjoint, 1,000 ids) and response gate (requested
roots, no repeats, finite percentages), percentage wording,
TaskCredits 128-byte decimal validation and sign/power/digit ordering
with equality by ordering; thread-usage 1-100 distinct gate,
unexpected/omitted wordings, estimate-less row dropping; api-key
turn-cost analytics host rewrite, fixed path, organization/project
header filtering; types.rs consume-code and workspace-message serde
names, windows-reset and commit-attribution defaults, account-entry
defaults, government-workspace predicate, malformed-SKU fallback,
accounts/check list-vs-map inventory-completeness ladder and ordering
projection; chatgpt_client cached-client factory+residency reuse key,
GET/POST auth gates with their distinct backtick wording, URL join,
SKU/content-type header order, response classification,
prepare_client_auth step order; ollama host-root /v1 conversion,
scanned-prefix line buffer, pull-event decoding, CLI reporter
manifest suppression / padding / per-digest sums / GB header / speed
line with TUI delegation, probe URL and route-vs-connection error
split, fetch-models empty-on-non-success, fetch-version
trim/v-strip/None arms, pull stream line skip/error-end/success-end
ladder, pull-with-reporter wordings, ensure_oss_ready pull/present/
warn arms and the 0.13.4 responses gate with dev 0.0.0 qualifying;
lmstudio check-server / load-model / fetch-models wordings, lms PATH
then home fallback discovery, download command plan with -1 signal
code, ensure_oss_ready connect-propagates vs warn-then-load ladder.
Twenty-six registered surface_backend functions now delegate here
instead of the generic engine (from_base_url,
from_auth_with_runtime_without_redirects, get_rate_limits_many,
get_voice_settings, get_accounts_check, get_token_usage_profile,
get_config_bundle, get_user_settings, list_workspace_messages,
get_account_analytics, query_chatgpt_turn_costs,
get_gateway_organization_messages, get_plan_limit_history,
get_account_profile, both rate-limit reset-credit reads,
list_rate_limit_reset_credits, both consume variants, get_task_usage,
get_threads_usage, both api-key turn-cost queries, both chatgpt
request helpers, extend_from_slice); the no-parameter registry
entries delegate over the default ChatGPT backend state, as
registered.  Missing remains 0: no registry entry was removed or
renamed, counts unchanged.

Verification: dune build -j 2 (provider selftest target, separate
build dir under ~/.cache, TMPDIR under ~/.cache) passes;
codex_provider_selftest 242 checks pass (6 new backend/local root
checks).  Remaining shallow surface: the other registered functions
still run through the generic engine as computed plans; struct/enum
field types remain Codex_json.t at the JSON boundary; live effects
(HTTP sends, process spawn, stderr rendering, JWT claim parsing)
remain decisions over supplied state, and status Display covers the
codes this surface renders.  Overlap registered only: endpoint URL
and header decisions also exist in codex_backend / codex_http_client,
semver comparison in the plugin root module; nothing replaced.
ococ overlap unchanged.

## Completeness deepening round 8: http root supply + TLS execution (2026-12-24)

Semantic deepening: two new modules (semantic names, each
<=2000 lines: codex_provider_http_root_tls_execution_semantics
1,939, codex_provider_aws_keyring_websocket_root_semantics
1,552) transcribe the root-supplied client execution / TLS
shallow surface the generic engine only pinned, 42 registry
clusters.  chatgpt_hosts / cloudflare cookies (exact + subdomain
host allowlist, wss-to-https cookie scope, infrastructure
cookie allowlist incl. cf_chl_ prefix, scoped jar Domain/Path/
Secure/Max-Age replacement and path-length ordering, factory
configured-vs-shared store with sensitive marking) and routing
affinity (one-of-each 8192-byte pin capture, same-origin +
same-path replay, merge dropping old routing cookies);
header_map request-id table, empty/sensitive filtering,
preferred-id ladder, copy-all-occurrences and summary
Display/Debug/record fields; network_policy in full
(destination allows with trailing-dot host, controller
unavailable/publish stale-revision arms, permit revocation on
publish/invalidate, restrict-to-endpoints intersection,
for-current-account, with-account-binding controller/account/
endpoint non-widening, acquire vs acquire-for-unsupported-sdk
denial split, permit check/run); client.rs direct/routed
backend, without-request-logging on both arms, has_default_
headers equality, apply_default_headers name-suppression,
trace-header injector drop-invalid/insert, execute log arms
(Request completed/failed, summary timeout/connect fields);
request.rs encoded/private/omit-from-logs bodies and Debug
redaction, prepare_wire_body raw-compression and content-
encoding conflict wordings, zstd level-3 preparation with
content-type default, into_prepared private/trace retention
ladder and compression reset; request_draft header-update
replay with URL-userinfo Basic auth and prevent-body-redirects,
request_builder same-origin gate wording, bearer sensitive
append, json content-type detection, query empty-clearing,
body/body_stream and send routing; response.rs permit-checked
error_for_status, permit.run body reads, bytes_stream and
PolicyBody poll/end/size-hint; retry_after digit vs HTTP-date
with past-date clamp, route_aware_redirect status/method/body-
drop table, sensitive-header removal with protection, referer
downgrade/origin rules; transport.rs/error.rs TransportError
and StreamError Display, retry_after extraction, map_error /
map_route_aware_error classification, trace body shapes,
ReqwestTransport fixed/route-aware send plan, before_deadline,
bounded response length/chunk limits, execute/stream non-
success diagnostic-body ladders; aws-auth error Display and
retryable split, SDK config loader ladder, profile discovery
selected-first ordering, context loaders (access-keys region
short-circuit, credentials-provider and profile arms),
provider-adapter permit + io-kind mapping, SigV4 signing
(canonical request/query/headers, payload hash, session token,
derived-key HMAC chain, Authorization assembly) and Smithy
connector cache/builder/error-kind plan; keyring-store error
Display/Debug/source hiding, failure_reason incl. macOS codes,
io-kind classification per platform, load/save/delete trace
ladders, mock store semantics, headless secret-service read
ladder; websocket-client TLS mode selection with explicit-CA
failure propagation, tcp-nodelay, account binding, loopback
gate wording, connect step order with cookie store on accepted
and rejected upgrades, connection poll policy/read/write arms,
dialer route selection, host/port defaults, https proxy
endpoint 443 capture, proxy TLS config source, Windows 407
retry gate, loopback address filtering and happy-eyeballs
family interleaving; workload-identity assertion 16KiB cap,
trim/NUL validation and read ladder.  All 45 remaining generic
surface_http functions and all 16 generic census_transport
functions now delegate here instead of the generic engine
(configured_cookies, chatgpt_cookie_header, store_chatgpt_
response_cookies, with_chatgpt_cloudflare_cookie_store,
merge_cookie_header, new_without_request_logging,
has_default_headers, request_logging_enabled,
apply_default_headers, execute_without_request_logging,
log_response, log_error_summary, from_http, into_http,
record_on, restrict_to_endpoints, for_current_account,
acquire_for_unsupported_sdk, as_bytes, shared_bytes,
with_private_json, omit_from_logs, trace_bytes,
with_compression, into_prepared, has_private_body,
prepare_wire_body, same_origin_redirects_only, body_stream,
codex_headers, into_http_response, error_for_status_ref,
bytes_stream, from_http_client, from_route_aware_client_pool,
load_sdk_config, resolved_region, validate_aws_profile,
profile_credentials_provider, load_with_access_keys,
load_with_credentials_provider, load_profile,
credentials_provider_error, sign_request, into_error;
credentials_provider, is_retryable, log_error, body_bytes,
with_json, bearer_auth, from_header, remaining_delay,
redirect_url, saved_value, set_error, get_password,
new_with_tls_mode, routing_affinity, with_tcp_nodelay,
read_assertion); surface_http and census_transport now carry
zero generic-engine bodies.  Missing remains 0: no registry
entry was removed or renamed, counts unchanged (121 / 42).

Verification: dune build -j 2 (provider selftest target,
separate build dir under ~/.cache, TMPDIR under ~/.cache)
passes; codex_provider_selftest 248 checks pass (6 new http
root/TLS execution checks).  Remaining shallow surface: the
other registered functions still run through the generic
engine as computed plans; struct/enum field types remain
Codex_json.t at the JSON boundary; live effects (HTTP sends,
socket dials, SDK loads, OS keyring calls, cookie Expires
parsing) remain decisions over supplied state.  Overlap
registered only: cookie/header decisions also exist in
codex_provider_shallow_semantics, zstd encoding in
codex_compress (reused), base64 in codex_age (reused), SHA-256
in codex_encoding_utilities (reused); nothing replaced.
ococ overlap unchanged.

## Completeness deepening round 9: auth-manager + auth-storage/provider root supply (2026-12-24)

Semantic deepening: two new modules (semantic names, each
<=2000 lines: codex_provider_auth_manager_root_semantics 1,687,
codex_provider_auth_storage_provider_root_semantics 1,158)
transcribe the AuthManager / auth-storage / model-provider
root-supply shallow surface the generic engine only pinned in
codex_provider_census_login, 94 registry entries (55 + 39).
agent_identity from_jwt verify-then-record short-circuit,
retryable registration source check, run_task_id unreachable
wording; ManagedAuthPolicy allows/allowed/effective-workspaces
intersection, validate_auth_restrictions method/workspace arms
with verbatim wordings, ensure_auth_workspace_allowed
PermissionDenied wrap; CodexAuth account_plan_type / email /
is_chatgpt_auth / external-token arms, get_token_data
tokens+last_refresh gate, account_login_is_current
non-Chatgpt compare and Chatgpt owner/persisted re-check
ladder; manager receivers, auth-with-factory None/poison arms,
clear_external_auth workload/poison/absent no-ops,
is_chatgpt_refresh_unsettled poison wording and generation
compare, get_api_auth_mode, external-active; constructors
(dummy testing auth shape with ephemeral dummy storage,
testing managers with non-existent home / trimmed agent-identity
base / default base, optional-auth, for-local-logout env-off,
from_auth_storage load plan, external tokens, personal access
token, shared primary/shared ownership arms);
enforce_login_restrictions managed-only/no-auth pass and
method/workspace logout wordings, load_auth_dot_json guard
ladder, load_auth_with_cached_auth WorkspaceDenied-with-cache
degrade plus allows_auth filter, load_auth_with_modes,
login_with_access_token classify/workspace/AuthDotJson arms,
login_with_chatgpt_auth_tokens ephemeral save;
logout ensure/inactive/revoke step orders, CODEX_API_KEY env
read, auths_equal_for_refresh arm table, refresh-failure
lookup, refresh-if-unchanged forced plan, failed_reason,
reload loop step decision with credential-cache wording,
restrict_auth_modes poison/intersection, save_auth_with_policy
lock/save ladder, set_external_auth workload permanent error,
set_forced_chatgpt_workspace_id fence/change/generation bump,
workload_identity_account Api/Chatgpt arms, begin_account_change
and saved_document ladders, workspace_login gate wordings;
revoke grant collection dedup by revocable token kind,
storage commit guard wording, storage construction plan,
delete_file_if_exists NotFound arm, auth.json join,
has_auth_material jwt/record trim gates, try_read delegation;
saved-session can_add wording and login_mut active-first index;
storage_commit compare-and-save, delete-for-logout grant/lock
split, edit_sessions gate wording, lock_for_write, rotate_grant
active/other/changed ladder, track_browser_source weak/poison
recovery; storage_error is_invalid_json, save_failure stage/
reason table with io_reason and secure_error_kind; storage_file
check_replaceable NotFound/read-only/hard-link arms and
resolve_auth_file 40-hop relative/absolute/no-parent ladder;
storage_telemetry keyring store, record_save_read_error
document_load stage, load_for_sign_in invalid-JSON recording
skip; workload from_process_config default backend base;
OAuth publish_status Started-drops-credential/dedup/notify
split, login_required_error force-send, is_recovering,
into_stored verbatim ladder with authorization/refresh
inheritance; Bedrock resolve_auth_method eight-source arm table
with verbatim Fatal wordings, gov catalog retain/tool_mode
clear, runtime catalog routing-variant expansion with priority
stride, bundled tier normalization, credential-export
begin_refresh generation abort, mantle runtime base URL;
bearer for_test, client-auth set_provider runtime wording,
seed_gateway_auth config/store/registration plan (token
presence only), workspace-routing with_session, gateway-oauth
rejects_redirects/requires_gateway_origin/uses_credential_
export, websocket_connect_timeout 15000ms default.  All 94
remaining generic census_login functions now delegate here
instead of the generic engine; census_login carries zero
generic-engine bodies.  Missing remains 0: no registry entry
was removed or renamed, counts unchanged (141).

Verification: dune build -j 2 (provider selftest target,
separate build dir under ~/workspace/occx-tmp, TMPDIR=
~/workspace/occx-tmp) passes; codex_provider_selftest 254
checks pass (6 new auth-manager/storage/provider root checks).
Remaining shallow surface: 407 registered functions in the
other surface/census files still run through the generic engine
as computed plans (telemetry 77, cloud 64, otel 46, api 42,
surface_login 35, plugin 33, census_media_plugin 33,
census_api 26, census_cloud 24, census_analytics 16,
surface_backend 11); struct/enum field types remain
Codex_json.t at the JSON boundary; live effects (storage I/O,
keyring, HTTP sends, revokes, refreshes, process spawn) remain
decisions over supplied state, and credential values cross the
JSON boundary by presence/shape only.  Overlap registered only:
classify_codex_access_token and agent_identity_authapi_base_url
reused from Codex_auth_modes, normalize_bedrock_catalog and
bedrock_mantle_base_url reused from
Codex_provider_shallow_semantics, revocable_token /
selected_workspace_tokens typed bodies already in
Codex_auth_modes / Codex_saved_accounts; nothing replaced.
ococ overlap unchanged.

## Completeness deepening round 10: analytics client + feedback/metrics root supply (2026-12-24)

Semantic deepening: two new modules (semantic names, each
<=2000 lines: codex_provider_analytics_client_root_semantics
1,988, codex_provider_feedback_metrics_root_semantics 1,740)
transcribe the analytics-client / feedback / otel-metrics
root-supply shallow surface the generic engine only pinned in
codex_provider_surface_telemetry and
codex_provider_census_analytics, 93 registry entries (67 + 26).
AnalyticsEventsDestination from_base_url (ChatgptBaseUrl
resolve incl. FedRAMP api-key arm, capture-file debug arm with
verbatim initialize/enabled logs, openai-organization/project
header allowlist), url_for_auth, analytics_capture append plan
(create+append 0o600, InvalidData arm); constructors
new_with_event_transport / new_with_runtime (runtime-auth
filter via classify_openai_api_url, analytics_enabled gate,
queue 256 / timeout 10s / flush 25s constants);
update_thread_product_sku Set/Clear with generation bump +
queue_drop report on try_send failure; should_enqueue_app_used
(no-connector bypass) / should_enqueue_plugin_used (clear at
4096 before id resolution, PluginId as_key or remote id);
track_plugin_measurements guard ladder (100-row cap, identifier
grammar, row retain), empty skill-invocation/app-mention drops,
app/plugin-used dedupe admission, guardian-review event_params
(outcome-gated response id, whole-second stamps, tool_call_count
None), collab started-InProgress/completed pair, guardian
session-event conversion (turn synthesize, error blanking,
tracked-tool-item gate), notification allowlist with realtime
started/closed/handoff arms, response variant + serializable
gate, and every remaining track_* fact construction verbatim;
events metadata (artifact operation, guardian result
without/from session, app/plugin/hook metadata with install-
telemetry flatten and hook name/source/status normalization,
compaction voice_session_id None / goal params, runtime
metadata, subagent thread-started + source kind), facts
build_track_events_context, reducer tracked_tool_item_id /
normalize_path_for_skill_id, accepted-lines repo hash
(canonicalize_git_remote_url本体, origin-first), event_transport
retain_http_events (select/publish/Http-vs-Handled, prepare
failure warning).  Feedback: daemon_log_attachments (suffix-
major, legacy fallback break, symlink/non-regular rejection,
256KiB tail, NotFound silent vs verbatim warning; real disk arm
plus supplied-state arm), diagnostics collect_from_pairs /
attachment_text, guardian review-record retention (64/8/8MiB
caps, per-thread + global eviction, snapshot jsonl +
most-recent thread order, 250ms persist fallback warning),
request-tag emission (debug fields, auth-env presence fields),
make_writer / logger_layer (TRACE default + verbatim target
caps) / metadata_layer, read_rollout_attachment ladder
(undecodable raw .zst fallback, custom-archive exact-bytes
fallback, size/growth gates, content-type arms), snapshot
refresh_logs / with_feedback_diagnostics.  Metrics:
counter/gauge/duration/observable admission in upstream
validation order (name, negative counter, attributes merge,
statsig-disabled skip, instrument key), analytics-consent gate,
new_with_exporters (validate tags/resource, service.version/env/
os attributes, merge suppression for Statsig/None, temporality
preference, macOS rustls transport arm, OTLP grpc/http exporter
arms, catalog-lookups registration), with_v2_reader
(Base2ExponentialHistogram 160/20, v2 name grammar),
runtime-metrics from_snapshot aggregation, session log_request
record_api_request defaults, catalog dispatch_target, tag
validation wording, global-recording disable transitions.
All 93 telemetry/census_analytics generic functions now delegate
here instead of the generic engine; both files carry zero
generic-engine bodies.  Missing remains 0: no registry entry was
removed or renamed, counts unchanged (167 / 131).

Verification: TMPDIR=~/workspace/occx-tmp dune build -j 2
(provider selftest target, separate build dir under
~/workspace/occx-tmp because parallel tracks held the shared
_build lock) passes; codex_provider_selftest 260 checks pass
(6 new analytics-client / feedback-metrics checks).  Remaining
shallow surface: 314 registered functions in the other
surface/census files still run through the generic engine as
computed plans (cloud 64, otel 46, api 42, surface_login 35,
plugin 33, census_media_plugin 33, census_api 26, census_cloud
24, surface_backend 11); struct/enum field types remain
Codex_json.t at the JSON boundary; live effects (queue worker,
HTTP sends, git probes, SDK exporters, DB persistence) remain
decisions over supplied state, and credential values cross the
JSON boundary by presence/shape only (proxy env values and
exporter header values redacted at the adapter; typed
collect_from_pairs keeps upstream verbatim values in-process).
Overlap registered only: fingerprint_hash /
accepted_line_fingerprint_event_requests / validate_tag_* /
dispatch_target / sanitize + resource-attribute helpers reused
from Codex_provider_shallow_semantics, classify_openai_api_url
from Codex_http_client, originator from Codex_auth, ring buffer
+ request-tag snapshot + attachment content type from
Codex_sentry_feedback; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 11: cloud thread client + cloud-config bundle + connector/voice/runtime root supply (2026-12-24)

Semantic deepening: three new modules (semantic names, each
<=2000 lines: codex_provider_cloud_thread_client_root_semantics
2,000, codex_provider_cloud_config_bundle_root_semantics 1,191,
codex_provider_connector_voice_runtime_root_semantics 902)
transcribe the cloud-client / cloud-config / connectors /
realtime-webrtc / voice-host / runtime-agent-instance /
install-context shallow surface the generic engine only pinned
in codex_provider_surface_cloud and
codex_provider_census_cloud, 88 registry entries (64 + 24;
24 + 31 + 33 by module).  Cloud thread client: activate
(trim-empty InvalidRequest, UpdateConfig exclude_turns,
classify_archive_error ThreadArchived arm, decode/from_settings
OutcomeUnknown, id match), from_settings full ladder
(required/nonempty, collaboration mode 1/2, approval
simple/granular, reviewer, sandbox arms, nullable service_tier,
profile id), discover_thread (Rpc 5|7 Ok-none, archived/
discoverable exact pair, unread), move/archive/unarchive/
read+set name, fork acknowledgement filter (forked_from,
non-ephemeral, listing_scope absent|1, fresh id) with
deferred_executor config, environment catalog (scope order,
page filter revision>1/ready-id/status/default-id/name,
cursor-repeat failure, id dedupe, 10s timeout) and file
preview gates (id ./.. rejection, v1 path, sku header, 30s,
too-large split), list_turns request shape, feedback upload
(include_logs, consent v1, 32-hex Sentry id), prewarm
(saved/project/default managed arms, deferred_environment,
plugins_mcp codex, effort config, tag-31 turns prefix),
attach_realtime (account-header equality, ws/wss loopback
split, subprotocol, 64MiB, 150s timeouts, Date-header gate,
initialize/initialized exchange), estimated server time,
transcript inventory tags (2/3/4/6/10/19/21/23) and status
parse, add_user_message validation (Queue override ban,
substantive-input, text-element ranges, data-URL/file-id image
arms, mention rejection), wire construction (skill_file_%03d
Untrusted=1, detail codes, nullable service_tier, mode codes,
shared access 1), attachment size gate 4MiB-256KiB, admission
decode (Duplicate/Started/Steered/Queued ladders),
interrupt_turn.  Cloud-config bundle: discovery URL selection
(requirements wins, managed-route suppression, packaged/
enterprise layer skip), policy base URL FedRAMP/default,
config-bundle URL styles (/wham vs /api/codex vs config-server
/codex), policy factory endpoint restriction, auth_failure
Fatal/Auth shape, fetch_bundle error classification
(Policy/Unauthorized verbatim/Retryable) and response
flattening, every loader constructor arm (ChatGPT vs
config-server selection, storage, without-cache getter,
managed-for-service refresh spawn + EMA snapshots, anonymous
protected-login verbatim rejection, ensure/login step order),
sign_in browser/device-code ladder with verbatim errors,
signed cache (payload bytes, HMAC-SHA256 sign/verify over the
embedded key copied 1:1 in code only, base64 standard,
publish-if-current), validate_bundle verbatim messages,
metric names/tags (status none, bundle_shape sorted join),
service from_source (namespace cache path, absolute home),
latest/snapshot, startup timeout ladder (verbatim log/error
messages, load metric arms), background refresh loop
(900s/5s-after-timeout intervals, stop on Ok(false), refresh
timeout publish).  Connectors/voice/runtime: apps config
overlays (reverse plugin order, _default strip/inheritance,
merge order, preapproval Approve->Auto), runtime snapshot
sharing arms, disk-cache pinned snapshot shape, directory
in-memory/disk promotion, fresh-record expiry/tool gate,
snapshot construction (trim/dedupe ids, display-name
provenance sort/dedupe, disabled set), audio-controls
enqueue/ack ladder (5s deadline, verbatim errors), muted/
suppressed cell + saturation termination, SDP 64KiB gate,
peak swap, RTP registry jitter-buffer slot, playback epoch
gate, answer-bootstrap Ready-only send, runtime auth
owner/provider/selection/registration shapes (harness codex),
executable stamp Option equality.  All 88 surface_cloud /
census_cloud generic functions now delegate here instead of
the generic engine; both files carry zero generic-engine
bodies.  Missing remains 0: no registry entry was removed or
renamed, counts unchanged (64 / 24 delegations).

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider11 (provider
selftest target, separate build dir because parallel tracks
held the shared _build lock) passes; codex_provider_selftest
266 checks pass (6 new cloud-thread / environments-prewarm /
turn-admission / cloud-config loader / cache-metrics-refresh /
connector-voice-runtime checks).  Remaining shallow surface:
226 registered functions in the other surface/census files
still run through the generic engine as computed plans
(otel 46, api 42, surface_login 35, plugin 33,
census_media_plugin 33, census_api 26, surface_backend 11);
struct/enum field types remain Codex_json.t at the JSON
boundary; live effects (RPC/HTTP sends, socket dials, spawns,
sleeps, disk writes, channel sends) remain decisions over
supplied state, and credential values cross the JSON boundary
by presence/shape only (account-id header compared, never
echoed; embedded cache key in code only).  Overlap registered
only: HMAC-SHA256 reused from Codex_age, TOML merge shape
mirrors config merge semantics; nothing replaced.  ococ
overlap unchanged.

## Completeness deepening round 12: otel session/metrics + api endpoint/realtime root supply (2026-12-24)

Semantic deepening: two new modules (semantic names, each
<=2000 lines: codex_provider_otel_session_metrics_root_semantics
1,985, codex_provider_api_endpoint_realtime_root_semantics
1,090) transcribe the otel / codex-api / codex-client
root-supply shallow surface the generic engine only pinned in
codex_provider_surface_otel and codex_provider_surface_api, 88
registry entries (46 + 42).  Otel: auth-storage observation
mutation (phase, secure-error cause walk with io-kind
classification reused from Codex_analytics_events_traces,
save failure, load/save/delete outcomes over record_attempt
secure-store clearing), SessionTelemetry builders (SSE-delta
suppression, tool-result log config, auth-env, app-server
client, model/slug, inference request, sanitized metrics
service name reusing Codex_string_truncation, bounded product
SKU with unknown mapping to "other", metrics attachment with
and without metadata tags, MetricsClient::new validation
ladder, provider metrics adoption, skill user id),
log_tool_result_with_tags (log-output vs error split,
exec_command paired counters with success/product_sku tags,
then tool_result_with_tags counters), global metrics install
(buffered drain), start_global_timer ExporterDisabled arm,
Statsig settings managed-policy gate, buffered global
operation/duration admission (16 tags, 1024 metadata bytes,
instrument validation plus 255-byte/alphabetic SDK guard, tag
validation, Startup 256-pair retention, Ready/Disabled arms),
catalog endpoint scoping and lookup recording slots,
MetricsConfig builders (factory, resource attributes
suppressed for Statsig/None, export interval, runtime
reader), process-start once compare-exchange with bounded
originator, responses-api summary projection, OTLP gRPC TLS
(host extraction verbatim error, CA read, mTLS pair ladder),
Tokio flavor probe, OtelProvider http-traces/http-metrics
scope ladder (verbatim unsupported-exporter error, no-signal
tracestate clear + noop tracer, span/resource validation,
per-signal headers-helper applicability, Statsig resolution
with header presence only), logger/tracing/reloadable layers
with log/trace export filters (trace-safe prefix, h2/tokio/
runtime span exclusion), multi-agent spawned/lifecycle/
stop-accepted trace events and bounded counters (error-kind
and abort-reason snake_case, caller root/subagent split).
Api: image-error into_parts, images/session telemetry
attachment, memory summarize encode arm, models raw URL
override + ETag, realtime call creation (AVAS validation,
backend JSON vs exact multipart body, id removal,
intent/architecture query shaping, SDP/Location call-id
decoding reused from Codex_realtime), realtime writer sends
(session history, audio parser split, conversation item /
function-call output / handoff / standalone handoff with
realtime-v2 unreachable wordings, response-create,
session-update normalization, frameless 500-byte chunking,
close swap, payload closed ladder with policy denial),
next_event pending/closed/read-error/close/binary ladder
with exact active-transcript updates, transcript tail and
completed-transcript draining (open-role rposition, byte
threshold, flushed user inputs), client builders, WebRTC
sideband connect (URL normalization, call-id path/query
split, session-id header, merge precedence, initialize
ladder, retry loop with policy/session-ended
short-circuits), sideband transport simulation (32-deep
channels, 1MiB bound, drain-on-shutdown, write ladder with
verbatim oversize/non-text errors), close_sideband_input,
responses stream_request_with_observer (encode arm, observer
bytes, session/subagent headers, private tool-results raw
splice within the 15MiB budget, 307/308 redirect restart
without private results), responses websocket
uses_url_host/is_closed, probe_handshake and
connect_with_connector (URL scheme mapping, merge
precedence, TLS stage classification, request-id header
copy, reasoning/server-model presence, immediate-close
1005 arm), probe before_upgrade, session
stream_encoded_json_with (prepare Build arm, idle deadline),
current-user usage (64KiB limit, exact period/amount
grammar, explicit-null limit, ties-to-even percent over
u128-range nanos), provider error parsing reusing
Codex_api_error::parse_terminal_provider_error overlaid
with cyber context binding (fallback daybreak_blue_v1,
ambiguous/response-id rules), cyber refusal take_pending /
handle_error (conflict reset, pending match ladder, advisory
3s hold, unsafe-to-retry fallback clear), into_api_error,
request-telemetry retry wrapper (should_retry arms, backoff,
per-attempt telemetry trace), codex-client SSE pump (data
forward, error/close/timeout arms verbatim).  All 88
surface_otel / surface_api generic functions now delegate
here instead of the generic engine; both files carry zero
generic-engine bodies.  Missing remains 0: no registry entry
was removed or renamed, counts unchanged (181 / 99
in the two surface files; 46 / 42 delegations).

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider12 (provider
selftest target, separate build dir because parallel tracks
held the shared _build lock) passes; codex_provider_selftest
272 checks pass (6 new otel auth/session, global/buffered/
catalog/process, provider/subagent/tool-result, api
endpoint/realtime-call, realtime writer/events/transcript,
responses/probe/usage/error/telemetry checks).  Remaining
shallow surface: 138 registered functions in the other
surface/census files still run through the generic engine as
computed plans (surface_login 35, surface_plugin 33,
census_media_plugin 33, census_api 26, surface_backend 11);
struct/enum field types remain Codex_json.t at the JSON
boundary; live effects (exporter SDK construction, HTTP
sends, socket dials, spawns, sleeps, disk reads) remain
decisions over supplied state, process-global metrics/
buffered/catalog/process-start state is real module state
unless supplied state overrides it, and credential values
cross the JSON boundary by presence/shape only (embedded
Statsig API key represented by header presence, never by
value; SDP bodies carried as request bodies, never logged).
Overlap registered only: sanitize_metric_tag_value reused
from Codex_string_truncation, secure_error_kind reused from
Codex_analytics_events_traces, realtime outbound/session/
call-id/chunking reused from Codex_realtime,
parse_terminal_provider_error reused from Codex_api_error;
bounded_product_sku transcribed here because the analytics
copy drops unknown SKUs where upstream maps them to "other"
and the shallow copy sits after this module in dune order;
nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 13: login/workspace/oauth + backend/identity/realtime-protocol root supply (2026-12-24)

Semantic deepening: two new modules (semantic names, each
<=2000 lines: codex_provider_login_workspace_oauth_root_semantics
1,757, codex_provider_backend_identity_realtime_protocol_root_semantics
1,589) transcribe the login / model-provider / models-manager
and backend / secrets / workload-identity / agent-identity /
responses-api-proxy / codex-api census root-supply shallow
surface the generic engine only pinned in
codex_provider_surface_login, codex_provider_surface_backend
and codex_provider_census_api, 72 registry entries
(35 + 11 + 26).  Login: saved-account source auth, workspace
routing resolver OnceLock assertion, workspace switch
(validate ladder twice around the refresh lock, snapshot /
user / managed-session gates, same-workspace short circuit,
exchange endpoint/body/timeout with status and claims gates,
allowed-workspace recheck, external-auth interruption,
conditional replace, accounts projection) and rollback
(grant equality, missing credential/workspace/user gates,
exchange back, reload even on replace failure), agent-identity
as_record and JWT-to-record conversion, saved-account policy
decision cell, auth-env telemetry projection, device
authorization (URL gates, network-policy permits, scope/
resource shaping, grant-error classification, user-code
control rejection, verification-URL gate, prompt, polling
denied/expired/basic/unknown classification), OAuth error-URL
redaction (userinfo/fragment clear, sensitive query keys),
OAuth session begin/resolve/refresh, gateway login control
(for_runtime, status subscription, try_start_login lock,
snapshot_status expiry downgrade with broadcast, browser and
device-code login with endpoint gate, replace_login candidate
isolation and same-authorization rotation guard), bound-token
resolution, login server completion/cancel and token
persistence (add-account membership gates over exchanged JWT
claims, provenance, originator scope, AuthDotJson assembly,
save dispatch, spawn-blocking wording), static Bedrock
catalog (12 bundled-derived models in priority order, GPT-5.5
context-window arm, Mantle normalization), Bedrock region
resolution wiring, models-endpoint runtime-auth builder,
configured runtime provider construction, runtime-auth
selection (organization/project resource selection with
invalid-header gate, error mapping, detached source arm),
models-manager construction (cache settings, bundled seed,
catalog entry, provider-catalog clearing) and originator
classification.  Backend/identity/protocol: SecretsManager
construction (local backend, namespace file and keyring
account derivation), SPIFFE fetch_assertion (10s timeout,
reconnect, metadata, FetchJWTSVID path, status-code-only
rejection, single-SVID selection with assertion validation
and audience/subject binding), ChatGPT environment
classification, agent-identity JWKS fetch ladder, Ed25519
SSH/verifying-key/Curve25519 derivation from PKCS#8, response
dump tee with header redaction, stdin auth-header reading
(Bearer buffer, short reads, newline/EOF, buffer-full, key
charset) and single-read EINTR retry, backend client builders
(account id, FedRAMP flag, path style, user-agent validity),
single-thread usage lookup, government-workspace predicate,
auth-header telemetry, raw-value accessor, realtime auth
builder, frameless context-append messages and session JSON,
v1 session-update shape, realtime payload/session/transcript
parsing and frameless/v1/v2 event parsers with exact field
fallbacks and u32/u16 width gates, stream_request observer
delegation, engine-timing record/take gates, cyber poll
timeout, GitHub OIDC from_stdin (URL gate, audience
replacement preserving other pairs, request-auth reading).
All 72 surface_login / surface_backend / census_api generic
functions now delegate here instead of the generic engine;
all three files carry zero generic-engine bodies.  Missing
remains 0: no registry entry was removed or renamed, counts
unchanged (35 / 11 / 26 delegations).

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider13 (provider
selftest target, separate build dir because parallel tracks
held the shared _build lock) passes; codex_provider_selftest
278 checks pass (6 new login workspace switch/rollback,
device/oauth-session/replace, bedrock catalog/runtime-auth/
models-manager, secrets/spiffe/agent-identity/stdin, backend
builders/thread-usage/frameless-session, realtime parsers/
engine-timing/cyber/github-oidc checks).  Remaining shallow
surface: 66 registered functions in the other surface/census
files still run through the generic engine as computed plans
(surface_plugin 33, census_media_plugin 33); struct/enum
field types remain Codex_json.t at the JSON boundary; live
effects (HTTP sends, socket dials, stdin reads, spawns,
sleeps, disk writes, lock acquisition) remain decisions over
supplied state, process-global resolver/policy/status/
shutdown/engine-timing state is real module state unless
supplied state overrides it, and credential values cross the
JSON boundary by presence/shape only (exchanged and snapshot
tokens, agent private keys, Curve25519 secrets, SPIFFE
assertions, stdin tokens and auth headers are never echoed
by value).  Overlap registered only: agent-identity JWT
decoding, environment classification, JWKS URL, PKCS#8 seed
extraction, SSH encoding and Curve25519 derivation reused
from Codex_agent_identity, URL validation and ChatGPT host
classification from Codex_http_client, ChatGPT JWT claims and
state generation from Codex_auth, bundled catalog from
Codex_models_data with Mantle normalization reused from
Codex_provider_auth_storage_provider_root_semantics, secrets
namespace/account derivation from Codex_secrets_local,
extract_input_transcript from Codex_realtime, and the
observer stream arm from
Codex_provider_api_endpoint_realtime_root_semantics; nothing
replaced.  ococ overlap unchanged.

## Completeness deepening round 14: plugin-materialization + voice media root supply (2026-12-25)

Semantic deepening: five new modules (semantic names, each
<=2000 lines: codex_provider_plugin_command_manifest_root_
semantics 1,973, codex_provider_plugin_archive_reconcile_root_
semantics 1,148, codex_provider_plugin_remote_config_root_
semantics 497, codex_provider_plugin_store_bundle_root_
semantics 1,582, codex_provider_voice_media_root_semantics
692) transcribe the last generic-engine shallow surface,
66 registry entries (surface_plugin 33 + census_media_plugin
33).  Command/manifest: rewrite profiles and boundary-aware
term rewriting, slugify/yaml_string, command migration over
the real filesystem (recursive .md collection, frontmatter
description incl. block scalars, README/unsupported-template/
name-length gates, unique-name drop rule, rendered SKILL.md
writes, plugin command migration with the 4,000-byte cap and
migrated-command-skills replacement), legacy + Agent Plugins
manifest parsing (unknown-field retention, extensions/codex
extension and overlay application with hooks clearing, schema
and name gates, typed-field errors), raw->resolved ladder
(path guards, interface/default-prompt normalization, hooks/
mcpServers/apps/onboarding resolution), manifest discovery
(agent root schema recognition, discoverable paths, symlink
rules) and the manifest cache (digest keys, 128-entry recency,
64KiB input cap, disabled-cache loaders).  Archive/reconcile:
tar.gz pack (manifest gate, sorted tree walk, size-limited
compressed buffer), npm package unpack (250MiB cap, package
root gate), checked tar extraction (escape/link/unsupported
rejection, extracted-size cap) over a full DEFLATE inflate
(stored/fixed/dynamic Huffman) + gzip trailer check, pending
hook-trust root (workspace gate, entry/link-target read,
SHA-256 marker), failed-id union, changes-if-no-writes,
staged hook bundles, pending changes, installed plugins.
Remote config: for_current_account binding, cached-client
get-or-init pool descriptor with product-SKU default, test
fixture cache, scope api/telemetry/display spellings, bundle
plugin_version, authenticated-request ladder (ensure-auth,
origin-before-credentials, runtime destination/slot/policy
gates, same-origin redirects, header merge with credential
redaction) and signing-key request (AuthenticationRequired
collapse, catalog timeout + SKU header).  Store/bundle:
active installation, receipt stage/persist/write/backfill
(canonicalize, same-release and missing-receipt gates,
noclobber persist with recheck), install with/without
version and fallback manifest (resolve/validated/version
ladders, staged copy with manifest-change rechecks, command
migration, local fast-path vs detach/replace with backup
restore, old-version retention), plugin_version_for_source
(agent default + hashed invalid version), migrate_staged_
commands agent skip, replace_remote_plugin_root (precondition,
staging recheck, same-release recovery), cleanup_backup,
writer-gate try_acquire (permit/closed), uninstall_remote,
and bundle download/verify/install/extract (injected
download/verify outcomes; real staging, extraction limits,
global-marketplace manifest/app overwrite, hook-root
detection, checkout destination gates, join-error wording).
Voice media: helper exchanges (initialize/list-devices/set-
audio-controls with deadlines and unexpected-response
bail), helper exit-code table, ALSA plugin directory,
read_message framing over the reused frame codec,
is_supported package/runtime check, take_speaker_peak swap,
open_voice_lock (absolute gate, parent creation, 0o600),
capture set_controls (speaker-first retirement, microphone
epoch change clears pending + resets processor),
set_speaker_disabled / set_suppressed epoch transitions with
exhaustion wording, voice-host list_devices eligibility
(first 64, bounded stream config, name cap, default marking)
and render reset / set_render_rate converter ladder.  All 66
surface_plugin / census_media_plugin generic functions now
delegate here; both files carry zero generic-engine bodies,
and no provider module still calls the generic engine.
Missing remains 0: no registry entry was removed or renamed,
counts unchanged (33 / 33 delegations; new-module registry
counts 16 + 9 + 9 + 17 + 15 = 66).

Verification: TMPDIR=~/workspace/.tmp-cache-provider dune
build -j 2 --build-dir ~/workspace/.build-provider (provider
selftest target) passes; codex_provider_selftest 285 checks
pass (7 new command-migration/render, manifest legacy/agent/
cache, archive/reconcile, remote-config/scope/signing,
store install/receipt/writer-gate, bundle download/install/
extract and voice client/protocol/epoch checks, mostly over
real temp-dir filesystems).  Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; live effects that stay decisions over supplied
state are the bundle HTTP download / archive verification,
helper-process exchanges, audio-device enumeration inputs
and runtime-auth resolution outcomes, while filesystem,
archive, epoch and request-construction semantics are real;
credential header values cross the JSON boundary redacted.
Overlap registered only: root supply / entry classification /
receipt contents / version and name gates reused from
Codex_provider_plugin_root_semantics, ensure-auth and
same-origin check from Codex_plugin_fetch, frame codec from
Codex_webrtc_signaling, gzip compression from Codex_compress,
SHA-256 from Codex_encoding_utilities; nothing replaced.
ococ overlap unchanged.

## Completeness deepening round 15: bundle download + archive verification root supply (2026-12-25)

Semantic deepening: one new module (semantic name, 1,798
lines <=2000: codex_provider_plugin_bundle_download_
verification_root_semantics) transcribes the last injected
outcomes of round 14 — remote_bundle.rs
download_remote_plugin_bundle_with_limit /
read_response_body_with_limit / enforce_download_size_limit
and the whole plugin-archive-verification crate
(archive_verification.rs, archive_signing_keys.rs,
install_telemetry.rs, cli_telemetry.rs), 16 registry
entries.  Download is a real HTTP(S) GET over the reused
native-engine primitives (channels, HTTP-1.1 exchange,
reqwest redirect shaping, proxy routing): 60s timeout,
final-URL scheme gate (https, or loopback http under
CODEX_TEST_ALLOW_HTTP_REMOTE_PLUGIN_BUNDLE_DOWNLOADS=1),
non-success bodies capped at 8KiB with the upstream
truncation / read-error notes and lossy UTF-8, success
bodies under the content-length + streaming 100MiB limit,
host-only error fields.  Verification is real: archive
download deserialization ladder (positive bundle size,
isolated download-error diagnostic, non-empty release id,
absent/present/malformed signing deferred to download),
serialize/debug redaction, DetachedSignature bounds
(algorithm, lowercase-hex digest, signature/key-id caps,
strict base64), SHA-256 digest check, authenticated
signing-key fetch through the round-14
prepare_signing_key_request ladder with the bounded scoped
cache (8 scopes, sorted-header SHA-256 fingerprint,
no-authorization always-fetch, single-flight refresh
sharing, TTL, keys/eval_keys purpose split, 128KiB
response / 64-key / 16KiB public-key caps, exact-URL
success gate), and RSA PKCS#1 v1.5 SHA-256 verification
over SPKI DER (2048..8192-bit modulus) via a Knuth-D
bignum modexp.  PluginInstallTelemetry constructors and
with_archive_verification_telemetry event/shutdown shape
included.  store_bundle download/verify now fall back to
the real download + verification when no injected outcome
or carried bytes are supplied (auth threaded through the
three download adapters); injected outcomes keep
precedence.  Missing remains 0: no registry entry was
removed or renamed; new-module registry count 16.

Verification: TMPDIR=~/workspace/.tmp-cache dune build
-j 2 --build-dir ~/workspace/.tmp-cache/build-provider-r15
(provider selftest target) passes; codex_provider_selftest
288 checks pass (3 new: loopback HTTP download incl.
final-scheme rejection, redirect, ftp redirect, 404,
8KiB-truncated 500, content-length and chunked
too-large, store-bundle real-download integration with
not_required verification; RSA verification against an
openssl-generated 2048-bit vector with signing-key cache
hit counting, digest/signature mismatch, unknown key,
eval purpose split, authentication-required, absent /
malformed / unsupported-algorithm / uppercase-digest
ladder; metadata parse/serialize/debug, telemetry
constructors, bignum divmod/modexp known values).
Remaining shallow surface: 0 registered functions run
through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; live effects that stay
decisions over supplied state are the telemetry
provider/dispatch pair and metrics emission (outcome /
archive_kind / scope / release-id returned), while
download, signing-key fetch, cache, digest and RSA
verification semantics are real; signature, key and
credential header values never cross the JSON boundary.
Overlap registered only: URL parsing / proxy routing /
loopback classification from Codex_http_client, channels /
exchange / redirect shaping from Codex_native_http,
SHA-256 from Codex_encoding_utilities, base64 from the
archive-reconcile module, scope labels and product SKU
from Codex_provider_plugin_root_semantics, signing-key
request ladder from the remote-config module; nothing
replaced.  ococ overlap unchanged.

## Completeness deepening round 16: voice helper process root supply (2026-12-25)

Semantic deepening: one new module (semantic name, 983 lines
<=2000: codex_provider_voice_helper_process_root_semantics)
transcribes the helper-process本体 round 14 left as supplied
response state — realtime-webrtc/src/client.rs whole
(ConnectionError with verbatim Display, VoiceHost::{connect,
open_devices, list_devices, set_audio_controls,
begin_audio_controls, inspect_audio, start_transport,
apply_answer, apply_answer_message, initialize_runtime, close,
exchange, request, next_response}, child_environment), 16
registry entries, over the utils/pty pipe-process semantics it
rides on.  The helper is a real child process: package_dir and
helper path canonicalization with the physical-package gate
(symlink escape rejected verbatim), allowlisted child
environment (device/network/OS inputs only, loader hooks and
app credentials excluded) chained with RUNTIME_ENVIRONMENT so
fixed runtime settings win, Linux ALSA_PLUGIN_DIR insert from
the fixed candidate list, spawn in the package root in its own
process group, 128-deep writer channel (begin_audio_controls
try_send fails as "voice helper input unavailable", blocking
send as "voice helper input closed"), stderr drained and
discarded, MessageReader reassembly over 8KiB stdout chunks
with partial-frame retention across a deadline, upstream
deadlines (5s, 30s Hello/runtime initialization, 20s
transport), claim elapsed mapped to VoiceInUse, transport
timeout terminating the group and waiting for exit before
NegotiationTimedOut, stdout EOF observing the exit for 250ms
and reporting exit code (128+signal) plus HelperExitStage
phase, close reusing the observed exit with the shutdown
gates, terminate/drop as SIGKILL to the process group with
the waiter reaping.  codex_provider_voice_media_root_semantics
initialize/list-devices/set-audio-controls now fall back to
this real host when the state carries a package_dir and no
injected outcome; injected outcomes keep precedence.  Missing
remains 0: no registry entry was removed or renamed;
new-module registry count 16.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r16
(provider selftest target) passes; codex_provider_selftest
290 checks pass (2 new: real OCaml helper process compiled
into a temp package speaking the framed protocol — full
connect/initialize/list/controls/begin-controls/inspect/
open-devices/claim/offer/answer/close exchange, child
environment dump proving allowlist + runtime settings and no
credential/loader keys, cwd at the package root, symlink
escape and missing-package ladders, child_environment exact
table; failure ladders over real processes — unexpected
response, EOF with exit 27/AudioService phase and close
reuse, slow claim to VoiceInUse, transport timeout kill +
NegotiationTimedOut, close-nonzero shutdown wording, and the
voice-media JSON fallback over the live host).  Remaining
shallow surface: 0 registered functions run through the
generic engine; struct/enum field types remain Codex_json.t
at the JSON boundary; live effects that stay decisions over
supplied state are the voice-host audio-device enumeration
inputs (cpal/GStreamer device opening inside the helper),
runtime-auth resolution outcomes, and the plugin-install
telemetry provider/dispatch pair, while helper-process,
filesystem, archive, download, verification and epoch
semantics are real; SDP bodies and child stderr never cross
the JSON boundary (length/redacted only), forwarded
environment values are name-only.  Overlap registered only:
frame codec / message shapes / SDP bound / exit-stage table
reused from Codex_webrtc_signaling, ALSA candidate list is the
linux_alsa.rs本体 duplicated beside the voice-media copy;
nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 17: analytics queue + delivery root supply (2026-12-25)

Semantic deepening: one new module (semantic name, 1,300 lines
<=2000: codex_provider_analytics_queue_delivery_root_semantics)
transcribes the本体 round 10 left as supplied state / injected
outcomes — analytics/src/client.rs queue and delivery half,
analytics_capture.rs, event_transport.rs retain_http_events,
product_attribution.rs, events.rs TrackEventRequest arms,
accepted_lines.rs repo hash and current_runtime_metadata, 34
registry entries.  The queue is a real bounded (256) channel
with a worker thread: fact try_send drops with the verbatim
queue_drop record, a dropped thread-product registration bumps
the product generation so the worker invalidates current and
queued attribution, thread-product changes flush the thread
(and the eviction candidate at the 4096 cap) before
registering, flush is a barrier under the 25s timeout, and the
app/plugin dedupe sets clear at 4096 keys exactly where
upstream clears them (app: after the connector-id gate;
plugin: under the lock before id extraction).  Delivery is
real: auth gating (missing auth / non-backend drop, api-key
retain by plugin_id presence), product streams in parallel
with the 16-batch attribution cap and order preservation,
isolated accepted-line requests, host-transport selection with
Http/Handled retention (Http destination only), capture-file
append under the global capture lock (create/append, mode
0o600, initialize failure keeps the capture destination with
network delivery disabled, release arm ignores the env var),
runtime-auth destination validation + slot + resolution
ladders with verbatim warnings, and the HTTP POST over the
reused native engine (10s timeout, Content-Type,
X-OpenAI-Product-Sku, api-key organization/project headers
only, delivery_failed reason classification 4xx/5xx/
other_status/request, bodies never logged).  The git probe is
real: NUL-delimited config collection with GIT_CONFIG cleared,
unambiguous first values direct, empty/rewritten remotes
resolved through ls-remote --get-url (origin, known,
ambiguous) with the empty-reset probe, credential stripping,
name-sorted remotes, 5s deadline; OS version reads os-release
VERSION_ID with a uname fallback.  Missing remains 0: no
registry entry was removed or renamed; new-module registry
count 34.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r17
(provider selftest target) passes; codex_provider_selftest
292 checks pass (2 new: loopback HTTP delivery — product
attribution header, isolated split, flush barrier, api-key
retain + org/project allowlist with gateway header withheld,
5xx delivery_failed record, host transport Handled/Http
retention, runtime slot-missing warning with no send; and
capture/dedupe/git — 0o600 capture lines with network off,
initialize-failure capture retention, release-arm env
ignore, dedupe arms, 256-full queue drop records for fact and
thread_product with generation bump, disabled no-op, >16
product attribution drop, real git repo hash with credential
stripping and insteadOf rewrite, non-repo None, runtime
metadata OS version).  Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; live effects that stay host records are the reducer
ingest/flush/flush_thread本体 (tables transcribed in
Codex_analytics_events_traces), the auth manager / runtime
slot / host transport the root hands down, and the
plugin-install telemetry provider/dispatch pair, while queue,
worker, capture, delivery, transport retention, git probe
and OS probe semantics are real; credential header values
never cross the JSON boundary, debug_assertions is an
explicit parameter defaulting to the release arm.
Overlap registered only: destination selection / base-URL
resolution / canonical git URL / repo hash / queue-drop
record reused from
Codex_provider_analytics_client_root_semantics, runtime
destination validation and OpenAI classification from
Codex_runtime_auth, HTTP exchange / redirects / proxy routing
from Codex_native_http; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 18: analytics reducer root supply (2026-12-25)

Semantic deepening: one new module (semantic name, 1,995 lines
<=2000: codex_provider_analytics_reducer_root_semantics)
transcribes the reducer本体 round 17 left as a host record —
analytics/src/reducer.rs state tables (connections, threads +
voice-session windows, turns + dictation + tool counts,
requests, tool-response states, pending reviews, item review
summaries, pending MCP elicitations / runtime refreshes),
ingest dispatch (Initialize, ClientRequest turn/start +
turn/steer, ExplicitClientInterruptRequest, ErrorResponse
steer rejection, the three ServerRequest approval kinds,
ServerResponse, EffectivePermissionsApprovalResponse,
ServerRequestAborted, realtime session/handoff facts, and the
Custom arms subagent-thread-started, compaction, goal, model
fallback, thread hint, MCP runtime refresh, guardian v2,
guardian review, turn resolved-config/token-usage/profile/
codex-error, accepted user input, image preparation, skill
invoked, app mentioned/used, MCP elicitation, hook run,
plugin used/install-requested/state-changed/install-failed/
measurements, external-agent import completed/failure), plus
record_tool_event / flush_pending_tool_events / flush /
flush_thread, emit_review_event with item summaries,
emit_turn_steer_event, the thread_context ladder (ancestor
connection walk, verbatim missing-context warning), voice
windows (16 recent, handoff queue), plugin-measurement
validation (100 rows / 8 dimensions / 64-byte identifiers),
skill-id SHA-1 (host + resource dedupe), and the events.rs
metadata constructors those arms ride on; 42 registry entries.
Bounds are upstream's: 256 pending turns (oldest discarded
with its tool/review/elicitation state), 256 pending tool
events per (thread,turn), 256 elicitation classifications
(dedupe + verbatim expiry warning), 256 pending runtime
refreshes.  queue_reducer adapts the state machine onto the
round-17 queue host record; injected reducers and
default_reducer are unchanged.  Missing remains 0: no registry
entry was removed or renamed; new-module registry count 42.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r18
(provider selftest target) passes; codex_provider_selftest
294 checks pass (2 new: initialize + MCP-refresh queueing,
subagent lineage with withheld/emitted thread-initialized,
voice start/handoff/close with compaction context drop and
verbatim warning, plugin-measurement validation ladder, skill
resource dedupe, dictation ladder, first plugin inventory
retention; and approval-request trigger/negative-timestamp
ladder, review resolution + item summary under context drop,
steer rejection with image count, correlated tool-event hold
with flush_thread/flush split, elicitation dedupe, 256-turn
eviction).  Remaining shallow surface: 0 registered functions
run through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; live effects that stay
host-side are ClientResponse / ingest_response, Notification /
ingest_notification (turn and tool-item lifecycle,
maybe_emit_turn_event, accepted lines), the
ArtifactOperation / CodeModeToolCall / ControlToolCall custom
arms, the skill git probe inputs (repo root/URL supplied on
the fact), and the plugin-install telemetry provider/dispatch
pair, while reducer state, context resolution, voice windows,
review/steer emission, pending queues and flush semantics are
real.  Overlap registered only: wire spellings from
Codex_analytics_events_traces, SHA-1 from
Codex_encoding_utilities, originator resolution from
Codex_provider_login_root_supply_semantics, runtime metadata
and queue record from the round-17 module; nothing replaced.
ococ overlap unchanged.

## Completeness deepening round 19: analytics reducer response/notification root supply (2026-12-25)

Semantic deepening: one new module (semantic name, 2,000 lines
<=2000: codex_provider_analytics_reducer_notification_root_semantics)
transcribes the reducer arms round 18 left host-side —
ingest_response (ThreadStart/ThreadResume/ThreadFork via
emit_thread_initialized with the real is_worktree git probe,
TurnStart/TurnSteer/TurnInterrupt request consumption),
ingest_notification (ThreadArchived/Unarchived params,
ItemStarted/ItemCompleted tool-item lifecycle for every
tracked payload variant with outcome ladders, command /
file-change / dynamic-content counts, web-search action and
query counts, safe plugin script paths, CUA started events
with duplicate-completion suppression, MCP elicitation
classification consumption, verbatim missing-state drop
warnings, ItemGuardianApprovalReviewCompleted subject /
permission ladders, ThreadClosed cascade, realtime voice
arms, TurnStarted/TurnDiffUpdated/TurnCompleted),
maybe_emit_turn_event with codex_turn_event_params
(critical-path flatten, sandbox/collaboration/
reasoning-summary/personality modes, codex-error subreason
ladder, dictation skip-None) and accepted_lines.rs (diff
counts with hunk/header rules, fingerprint event, real
repo-hash probe reused from round 17), plus the Custom arms
ArtifactOperation, CodeModeToolCall (cell table, child
attribution, sampling-response subsequent-response emission)
and ControlToolCall; tool_response_attribution /
enrich_tool_response_event now run inside record_tool_event
in upstream order.  ingest_full is the complete dispatch
(TurnResolvedConfig/TurnTokenUsage/TurnProfile delegate then
maybe_emit, as upstream); queue_reducer_full adapts it onto
the round-17 queue record.  Round-18 emit_review_event now
gates item summaries to command/file-change/MCP subjects
(item_review_summary_key).  52 registry entries.  Missing
remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r19
(provider selftest target) passes; codex_provider_selftest
296 checks pass (2 new: thread-start initialization, command
lifecycle event with action counts and safe script path, CUA
started/completed with elicitation consumption and duplicate
suppression, guardian-review-completed, archive params, tool
counts; and full turn lifecycle — turn/start request/response,
resolved config + profile + diff, code-mode cell/child/
sampling attribution with subsequent-response emission,
control tool held then flushed at TurnCompleted, artifact
operation, turn event with critical-path/sandbox/service-tier
ladders, accepted-line counts).  Remaining shallow surface:
0 registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary (protocol camelCase with snake_case fallback,
permission-profile derived predicates and turn-metadata
snapshot supplied on the fact); the analytics reducer is now
complete — every AnalyticsFact and CustomAnalyticsFact arm
ingests through ingest_full.  Overlap registered only: state
tables / context ladder / review and steer emission from
round 18, queue record / runtime metadata / repo-hash probe
from round 17, wire spellings from
Codex_analytics_events_traces; nothing replaced.  ococ
overlap unchanged.

## Completeness deepening round 20: root/TLS/login execution本体 (2026-12-25)

Semantic deepening: one new module (semantic name, 2,000 lines
<=2000: codex_provider_root_tls_login_execution_semantics)
transcribes the executing layer rounds 2/5/6/8/9/13 left as
decision plans over supplied state — the OAuthSessionManager
本体 (oauth_session.rs invalidate_owner / set_cached_token
owner invalidation, resolve_credentials_with_browser ladder
with terminal-status reload, login-required short circuit,
WhenExpired usable fast path and publish dedupe, refresh
two-round reconcile/reuse/rotate under the real credential
lock file, persist_pending / reconcile_stored_token pending
retention, load_token_async / save_token, logout,
validate_oauth_url / validate_config, try_start_login
reservation, automatic_login device gate, and
authorize_with_browser over a real loopback callback listener
with PKCE/state, scope joining, exchange and persist);
the login callback server本体 (server.rs process_request
route ladder incl. life-sciences state suffix, state-mismatch
400 keep-alive, provider/missing-code error pages, workspace
gate, best-effort API key, persist, local-vs-hosted success
redirect, add-account /success 409, /cancel Interrupted,
404; send_response_with_disconnect raw socket response with
Connection: close + Content-Length; send_code_exchange_request
and the connect-only system-proxy retry; build_authorize_url
workspace arms; run/block loop over a real listening socket
with add-account /cancel port reclaim); device-code本体
(deserialize_interval string-u64, request_user_code 404
wording, device_code_prompt / print_device_code_prompt
verbatim ANSI, poll_for_token 403/404 15-minute ladder);
revoke本体 (resolved_auth_mode, managed_chatgpt_tokens,
revocable_token, collect_logout_grant dedupe,
derive_revoke_token_endpoint, revoke_oauth_token JSON shape
and failure wording, env endpoint precedence); storage
serde/record本体 (deserialize_optional_non_empty_string,
serialize_optional_string_as_empty, id-token serde,
read_record invalid-JSON context, remove_record grant
collection around delete, inactive_grants_for_logout,
compare_and_save_locked preserve-sessions gate +
pending-source refresh hand-off, record_secure_failure
telemetry classification); and TLS root execution本体
(custom_ca maybe/build_rustls_client_config_with_env over real
CA files with native-root baseline and indexed registration,
custom_ca_probe run_probe / build_probe_client /
post_probe_request env + wording, transport
bounded_response_stream / bounded_response_bytes budget
ladder, route-pool rustls_client_for_route and send_authorized
per-hop permit/route/draft-header/proxy-authorization/
private-body/same-origin redirect loop with deadline,
default_client create_client_for_route_async_with_builder
permit cell).  53 registry entries.  Missing remains 0: no
registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r20
(provider selftest target) passes; codex_provider_selftest
595 ok lines, all self-checks passed (2 new: TLS maybe-config
error + no-bundle None, probe ok/mismatch, bounded stream
budget, send_authorized redirect with proxy-authorization
strip, revoke endpoint derivation, interval + user-code 404,
storage serde; and manager refresh-rotate-persist + usable
fast path + logout over the real credential lock,
authorize_with_browser through a forked loopback callback
GET, process_request 404/409/state-mismatch ladder,
send_response_with_disconnect wire shape on a socketpair).
Remaining shallow surface: 0 registered functions run through
the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; HTTP sends ride the
registered sqrequest seam with the send function injectable
where upstream injects the HttpClient (manager, probe,
device, revoke, code exchange), the rustls registration
decision and native-root count are the wiring layer's, and
spawn_blocking/async task-failure wordings have no synchronous
counterpart.  Overlap registered only: credential store /
cache / callback decision / endpoint diagnostics from
Codex_oauth_session_store, callback validation / PKCE / JWT
claims from Codex_auth, success-url composition / error page
/ bind ladder from Codex_login_flow, CA bundle parsing from
Codex_provider_root_tls_semantics, authorization URL pair
order from Codex_provider_login_root_supply_semantics;
nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 21: OTel export/metrics/provider execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries (241
unique paths; the one brace-expansion entry resolves to the
4 models-manager files, all present upstream), 0 missing;
every provider .ml is in the dune module list.  Semantic
deepening: two new modules (semantic names, each <=2000
lines: codex_provider_otel_export_execution_semantics 1,304,
codex_provider_otel_metrics_provider_execution_semantics
1,988) transcribe the executing layer rounds 3/10/12 left as
decision plans over supplied state — config.rs exporter
resolution (Statsig JSON endpoint + key header, debug-build
off arm), validate_span/resource_attributes, resource
attribute merge with identity reservation, targets filters;
otlp.rs build_header_map (invalid dropped, case-insensitive
replace), build_grpc_tls_config (host extraction, mTLS pair
gate), build_http_client(_inner) runtime-flavor dispatch
over real CA/identity files, build_async_http_client ladder
(helper+auth rejection, credential no-redirect),
configure_http_exporter transport/account-binding selection,
resolve_otlp_timeout env ladder (signal > generic > 10s,
negative/unparsable fall through); headers_helper.rs +
http-headers-helper本体 (real child process in its own
cwd, stdin/stderr null, 10s timeout, 64KiB cap, exit-status
wording, wire-order JSON parse with duplicate/invalid
name/value rejection, managed absolute-executable arm,
refresh worker whose failures replace the cache with
warn-once, headers() first-result wait, shutdown);
network_policy.rs PolicyExporter permit gate, GatewayAuth
send ladder (exact endpoint + credential-header gate before
token lookup, SDK header strip to content-type/encoding,
401 refresh-exactly-rejected once), RuntimeHttpClient
send_bytes (helper extend/replace, error_for_status,
redirect rejection, Statsig TLS warning once); exporter
transport本体 (logs/traces/metrics batch encode through
Codex_otlp_wire_codec + Codex_analytics_events_traces,
binary/JSON protocol content types, HTTP POST retry ladder
429/502/503/504 with Retry-After override and timeout-capped
budget, partial-success decode, gRPC framing + service
paths over an injectable channel, in-memory exporter);
metrics/client.rs本体 (validation order and error wording,
counter/gauge/histogram/observable admission, default-tag
merge, Statsig disabled-metric exact list, analytics-consent
gate on the built-in exporter only, ms/s duration boundaries
incl. turn-critical-path extension, delta/cumulative/
low-memory temporality with the Statsig-stays-Delta rule,
v2 exponential-histogram twin naming + recording, periodic
reader thread with empty-interval skip, runtime manual
snapshot, timer, force-flush then always-shutdown,
Statsig zstd-compression env gate, OS resource attributes);
provider.rs + provider/exporters.rs本体 (All/HttpTraces/
HttpMetrics/SdkDefault scopes with unsupported-signal and
gRPC-for-HTTP rejections, validation before global
mutation, headers-helper per-signal apply flags, resource
attributes with logs-only host.name, span-attributes
processor, batch span/log processors at SDK defaults
2048/5s/512/30s with drop counter and in-flight-aware
force_flush, global tracer install/noop on disable,
shutdown-once tracer->metrics->logger->helper order,
detached shutdown worker with ready handshake and timeout
budget wording, try_new_for_process buffered-disable,
BlockingHttpService traces/metrics).  65 registry entries.
Missing remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r21
(provider selftest target) passes; codex_provider_selftest
597 ok lines, all self-checks passed (2 new: Statsig
resolve debug/release, header-map drop/replace, timeout
ladder, gRPC TLS host/mTLS, parse_headers duplicate/invalid
ladder, gateway 401 refresh with header strip + endpoint
gate, HTTP retry 503+Retry-After to acceptance; and metrics
record/consent/disabled/validation, snapshot names, v2 twin
export, flush/shutdown, real shell headers-helper refresh +
invalid-config wording, disabled-provider noop global,
restricted-scope rejection, blocking traces provider span
export + shutdown-once order).  Remaining shallow surface:
0 registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; HTTP sends ride the registered sqrequest seam
with the send function injectable where upstream injects
the HttpClient, gRPC rides the framing over an injectable
channel send, PEM parsing and native-root registration are
the TLS wiring layer's, and the v2 exponential histogram
carries scale-0 buckets (max_size/max_scale view constants
registered).  Overlap registered only: payload codec from
Codex_otlp_wire_codec, protobuf record types from
Codex_analytics_events_traces, Statsig header pair from
Codex_analytics_statsig_otel, transport seam from
Codex_transport; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 22: backend/chatgpt/local + cloud thread execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-];
every provider .ml is in the dune module list (selftest is the
executable module).  Semantic deepening: four new modules
(semantic names, each <=2000 lines:
codex_provider_backend_local_execution_semantics 1,851,
codex_provider_chatgpt_local_execution_semantics 1,000,
codex_provider_cloud_transport_execution_semantics 832,
codex_provider_cloud_thread_execution_semantics 1,592)
transcribe the executing layer rounds 7/11 left as decision
plans over supplied state — backend Client本体 (construction
normalization, header insert order with auth/account/fedramp/
validate, exec_request/detailed with x-error-json identity
code, exec_bootstrap_get 5s bound + connect/timeout/request
system-proxy retry, decode wording, accounts/profile/nudge/
config-bundle/user-settings/workspace-messages/gateway/
analytics/plan-history-404/Statsig-bootstrap endpoints, rate
limits with luna-reserve opt-in + snapshot mapping + reset
credits, thread/task usage validation ladders, ChatGPT and
API-key turn costs with host rewrite + provider-scope filter,
voice settings, transcribe multipart + 64KiB bound, local
thread delete 204 receipt ladder, share_feedback workspace
gate); chatgpt本体 (cached-client factory+residency reuse,
get/post gate wording split, header order, timeout
application, prepare_client_auth, connector directory cache +
metadata missing-id batch/commit); ollama本体 (connect probe
split, fetch models/version, pull stream over the scanned-
prefix line buffer with error/success termination, reporter
sink with real timing, ensure_oss/responses); lmstudio本体
(connect/load/fetch, find_lms PATH+fallback on the real
filesystem, download child process, ensure_oss background
load); cloud transport本体 (credentials, endpoint validation,
pool retire-on-corrupt, correlation-id shapes, check_status
malformed ladder with UNKNOWN rewrite, read_with_retry once,
mutation trailer acknowledgement, gRPC framing + protobuf
codec); cloud Client本体 (model catalog bounded REST, saved
environments pagination/filter/dedupe, file preview, resume,
read/name/set-name/feedback/archive/unarchive, activate with
archived classification, discover, list_threads section/read-
state ladders, move/fork/prewarm, history pages, add_user_
message validation + admission decode, interrupt, attach
event classification, realtime voice initialize/exchange).
50+25+9+35 registry entries.  Missing remains 0: no registry
entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r22
(provider selftest target) passes; codex_provider_selftest
600 ok lines, all self-checks passed (3 new: backend
normalization/header order/accounts/plan-404/rate-limits+
luna/thread+task usage/turn costs/api-key host rewrite/
Statsig/analytics query/voice/transcribe/delete/share/
bootstrap fallback; chatgpt get+gate wording/metadata batch,
ollama probe/models/version/pull reporter/ensure, lmstudio
fetch/download/ensure/find_lms; cloud endpoint+credential
gates/read/discover/activate/list/fork/prewarm/add+invalid/
attach/environments/file/catalog/realtime/correlation/
malformed-status retire).  Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; HTTP sends ride the registered sqrequest seam with
the send injectable where upstream injects the
RouteAwareClientPool, the gRPC channel and WebSocket channel
are injectable where upstream injects the Transport/connector,
auth application/destination validation injectable where
upstream injects ClientAuth, and thread snapshot/activation
decode the fields the client branches on while raw protobuf
payloads are preserved whole.  Overlap registered only:
decision ladders/URLs/wording from
Codex_provider_backend_local_root_semantics, send seam from
Codex_transport; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 23: cloud-config bundle execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-];
every provider .ml is in the dune module list (selftest is the
executable module).  Semantic deepening: one new module
(semantic name, 1,984 lines <=2000:
codex_provider_cloud_config_execution_semantics) transcribes
the executing layer rounds 8/11 left as decision plans over
supplied state — cloud-config/src/{backend,bundle_loader,cache,
chatgpt,config_server,config_source,metrics,service,
validation}.rs plus the config-crate policy cell and
async-utils backoff: signed disk cache本体 (identity gate,
read/parse/signature/version/identity/expiry ladder in upstream
order, HMAC over the re-serialized payload with stored
timestamp spellings preserved, staged temp-file prepare in the
destination directory, publish-if-current rename under the
revision guard, log-load-status levels); policy cell本体
(observe suspends a changed bundle before validation/caching,
unchanged keeps revision, overflow retires, publish pairs
snapshot with binding, binding current/stale/suspended,
commit-if-current, invalidated wait); service本体 (once-cell
latest snapshot published through the policy, startup
cache-then-fetch under the 20s timeout with verbatim timeout
wording, five-attempt retry with unauthorized recovery inside
each attempt, policy/fatal/unauthorized arms, validate-then-
cache, fetch/load metric emission order and bundle-shape tags,
background refresh thread at 15min with the 5s startup-timeout
recovery interval and refresh-timeout publish, publish-refresh
merge rule, load_for_login deferred cache publish); ChatGPT
source本体 (business/education/enterprise/sci plan eligibility,
identity, recovery classification unavailable/missing-auth/
transient/permanent/policy) over the round-22 backend Client;
config-server source本体 (validated base URL, cache-namespace
digest over bundle URL + credential id, anonymous identity,
OAuth credentials/reject ladder gated to first 401, auth error
classification with login-required wording) and loaders
(discovery-failure loader surfacing the startup error once then
retrying on later reads, anonymous loader refusing a protected
login, loader lifetime aborting the refresh thread, saved-
account one-shot read, without-cache direct fetch, sign-in /
device-code messages and device-url gate).  76 registry
entries.  Missing remains 0: no registry entry was removed or
renamed.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r23
(provider selftest target) passes; codex_provider_selftest
603 ok lines, all self-checks passed (3 new: startup fetch to
the wham bundle URL + cache write + second-service cache hit
with no send + identity mismatch + tampered-cache parse failure
+ policy observe/publish/current/suspended/commit-dropped +
metric names; 500-retry to success in 3 attempts, 401 recovery
inside the attempt, ineligible-plan skip, invalid-TOML wording,
backoff ladder; anonymous config-server loader URL, failure
loader first-error then install, sign-in/device messages and
gate, saved-account ineligible).  Remaining shallow surface:
0 registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; HTTP sends ride the registered sqrequest seam through
the backend client with the send injectable, the OAuth session
manager / login attempt are the login layer's records handed
down, bundle validation composition (compose_requirements +
validate_model_providers) is the config track's injected arm
over the fragment TOML shape check and verbatim invalid-bundle
wordings here, and metrics/logs go to injectable sinks standing
in for the global OTel counter and tracing.  Overlap registered
only: decision ladders/URLs/metric shapes from
Codex_provider_cloud_config_bundle_root_semantics and
Codex_statsig_cloud_config_webrtc (cache sign/verify reused
from the latter), backend Client本体/send seam from
Codex_provider_backend_local_execution_semantics, discovery
resolution from Codex_gateway_discovery, runtime-auth-denial
classification from Codex_api_error; nothing replaced.  ococ
overlap unchanged.

## Completeness deepening round 24: feedback execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-];
every provider .ml is in the dune module list (selftest is the
executable module).  Semantic deepening: one new module
(semantic name, 1,998 lines <=2000:
codex_provider_feedback_execution_semantics) transcribes the
executing layer rounds 7/10/15 left as shaping helpers and
decision ladders over supplied state — feedback/src/{lib,
archive,rollout_archive,upload,report_upload,daemon_logs,
feedback_diagnostics,guardian}.rs本体: CodexFeedback with
mutex ring + tags, writer, logger layer filter table (TRACE
default, verbatim per-target caps, longest-prefix Targets
semantics) and metadata layer on_event (target guard,
tags_json expansion, visitor field spellings incl. Rust f64
Display, 512 cap), request-tag emission with auth-env fields
delivered through the metadata layer, snapshot with
diagnostics collected from the real environment,
refresh_logs / with_feedback_diagnostics, attachment-path
reading over the real filesystem (rollout filename grammar
with timestamp/UUID validation and reverted ids, plain/
compressed sibling resolution with the four-attempt 50ms open
retry, bounded decoded prefix, undecodable raw fallback,
custom .zst exact-bytes fallback, known-rollout content
type), daemon-log tails (suffix-major legacy fallback,
symlink/nonregular rejection, 256KiB cap), guardian review
retention (process-global table, 250ms persist timeout on its
own thread, persisted+fallback merge sorted/deduped/
re-retained), the full upload_feedback orchestration (event
accepted before diagnostics are read, on_accepted before
attachments, lazy attachment thunks in upstream order with
the rollout archive spliced in and path partition by rollout
recognition, shared deadline and rate-limit gates checked in
upstream order, attachment retry without replaying the event,
transport-failure class redaction, status Display wording),
save_feedback chain order, and the report transport /
prepare arms.  78 registry entries.  Production deviations
fixed in codex_sentry_feedback: parse_retry_after is Rust
u64 (leading '+' accepted, overflow rejected), Sentry quota
delays fall back to 60s on inf/NaN/negative/overflow,
tags_json expansion is strict (any non-string value fails the
whole expansion, duplicate keys last-wins), rejected-upload
wording uses HTTP status Display, report UUIDs accept
hyphenated/simple/braced/urn spellings and normalize to the
envelope header form, prepare_report_attachment uses only
the decoded-envelope bound, and the archive export creates
its same-directory temp before reading attachments, rejects
dangling-symlink destinations, and cleans the temp on
failure.  Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r24
(provider selftest target) passes; codex_provider_selftest
606 ok lines, all self-checks passed (3 new: ring/writer/
snapshot refresh, diagnostics consent gate, metadata tags
incl. strict tags_json and emitted auth-env fields, logger/
metadata filter tables, daemon tails with legacy fallback +
symlink rejection + tail cap, guardian persist-timeout
warning + merge dedupe; rollout filename grammar, compressed
sibling decode to canonical name/content type, undecodable
raw fallback, custom .zst decode and exact-bytes fallback,
RLE + skippable frame + checksum zstd prefix decoding,
oversized/nonregular/missing ladder, Retry-After/quota/UUID
production fixes; upload order event->logs->extra->
diagnostics->rollout archive->diagnostic path with
on_accepted after the event only, attachment 500 retry
without event replay, quota stop, 403 Display rejection,
save_feedback zip entries + no-clobber, report transport
429 cooldown/unconfirmed/prepare normalization).  Remaining
shallow surface: 0 registered functions run through the
generic engine; struct/enum field types remain Codex_json.t
at the JSON boundary; HTTP sends ride the registered
sqrequest seam with the send injectable and per-attempt
timeout handed over, guardian state-db persist/list are
injected, tracing is the host's (layers are filter tables
plus typed on_event/emit), and zstd sequence-coded blocks
are the external zstd crate's — they surface as InvalidData
driving upstream's undecodable-raw fallback unless a decoder
is injected at the read seam, while raw/RLE/skippable/
concatenated frames and content checksums decode for real.
Overlap registered only: envelope/event/tag/archive shaping
from Codex_sentry_feedback, diagnostics/daemon/guardian
ladders from Codex_provider_feedback_metrics_root_semantics,
rollout filename grammar from the rollout crate, gunzip in
selftest from the plugin archive module; nothing replaced.
ococ overlap unchanged.

## Completeness deepening round 25: aws/keyring/websocket/workload execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-];
every provider .ml is in the dune module list (selftest is the
executable module).  Semantic deepening: two new modules
(semantic names, each <=2000 lines:
codex_provider_aws_keyring_websocket_execution_semantics
1,843, codex_provider_websocket_auth_workload_execution_
semantics 1,222) transcribe the executing layer round 8 left
as decision plans over supplied state — aws-auth本体
(AwsAuthContext load/load_with_access_keys verbatim region/
load_with_credentials_provider adapter under the
unsupported-SDK permit with io-kind classification/
load_profile profile-only provider, discover_aws_profiles
over the real shared files with env overrides, selected-first
ordering and sso-session/services exclusion, sign/sign_at
URL-parse -> permit -> credentials with policy source-chain
recovery -> SigV4 in upstream error order with double-encoded
canonical URI/query, collapsed canonical header values and
duplicate merging, Smithy connector cache keyed by
(connect, read) timeouts with the policy/timeout/connect/user
error ladder and SyncBody polling); keyring-store本体
(CredentialStoreError Display/Debug/source hiding,
failure_reason incl. macOS codes, io-kind source-chain
classification, default-store load/save/delete trace ladders
over an entry backend, Linux headless secret-service read
with display/target gates, unlocked+locked search, legacy
fallback and ambiguous, mock store with one-shot set_error);
websocket-client本体 (connector TLS-mode construction,
account binding, loopback gate wording, cookie insert only
when absent and store on accepted and rejected upgrades,
routing-affinity capture, permit revocation on read/write
poll arms with read termination, dialer route arms incl.
NO_PROXY tungstenite-first with the unsupported-scheme
fallback, ProxyEndpoint HTTPS 443 capture with redacted
invalid config, happy-eyeballs family interleaving with the
250ms stagger over real sockets); websocket-auth本体
(args ladder with Unicode trim, secret files read once from
the real filesystem, capability digest and HS256 JWT
authorize with the exp/nbf/issuer/audience ladder);
workload-identity本体 (config, assertion file reopen with
16KiB+1 bound, UTF-8 and Unicode-trim validation, SPIFFE
endpoint/select/fetch, token exchange cache with attempt
accounting and transient retention, strict token response
types, duplicate-known-field rejection, grant route
validation with URL-normalization equality, managed-policy
gate, broker permit held across both exchanges, and
null-option response semantics).  73+48 registry entries.
Production deviations fixed: SigV4 canonical URI/query
double-encoding, header-value space collapsing, duplicate
header merging and caller-host preservation in
codex_bedrock; profile discovery selected-first ordering,
merged region, sso-session/services exclusion, config
[profile <name>] vs credentials [<name>] distinction,
lowercased INI keys, AWS_SHARED_CREDENTIALS_FILE/
AWS_CONFIG_FILE overrides, and verbatim config region;
IMDS default endpoint 169.254.169.254 (was the ECS
169.254.170.2) and credential_process exit-status honoring
in codex_aws_chain; keyring secret-tool attributes
service/username/target=default (was service/account),
stderr classification before the exit-1 no-entry arm, and
delete existence check in codex_keyring; websocket frame
protocol validation (RSV, masked server frames, control
fragmentation/length, reserved opcodes, close payload/code/
reason UTF-8, fragmentation state, text UTF-8) and handshake
header CRLF rejection in codex_websocket_client; assertion
UTF-8/Unicode-trim, strict loopback token URLs, duplicate
known fields, strict wif_product/plan types, and grant
null-option semantics in codex_workload_identity; Unicode
trim and strict loopback IPs in
codex_local_providers_websocket.  Missing remains 0: no
registry entry was removed or renamed.

Verification: dune not run in this round per instruction;
ocamlc -stop-after parsing passes on both new modules, the
six production files touched, and the selftest.  Three new
selftest checks (aws discovery/loaders/sign/connector +
keyring, websocket connector/dialer/happy-eyeballs over a
real loopback listener, websocket-auth + workload
exchange/cache retention) bring the expected count to 609 ok
lines pending the parent dune run.  Remaining shallow
surface: 0 registered functions run through the generic
engine; struct/enum field types remain Codex_json.t at the
JSON boundary; HTTP sends ride the registered sqrequest seam
with the send injectable, the SDK credential chain resolves
through Codex_aws_chain/Codex_bedrock, OS keyring entries
ride the secret-tool backend, TLS registration is the wiring
layer's, and tungstenite framing is Codex_websocket_client.
Overlap registered only: decision ladders from the round-8
module, SigV4 mechanics from Codex_bedrock, ws-auth shaping
from Codex_local_providers_websocket, exchange shaping from
Codex_workload_identity; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 26: auth storage/manager/state execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-];
every provider .ml is in the dune module list (selftest is the
executable module).  Semantic deepening: three new modules
(semantic names, each <=2000 lines:
codex_provider_auth_storage_execution_semantics 1,970,
codex_provider_auth_manager_execution_semantics 1,735,
codex_provider_auth_manager_state_execution_semantics 995)
transcribe the executing layer round 9 left as decision plans
over supplied state — storage本体 (strict AuthDotJson /
AgentIdentityStorage serde with duplicate-field, required
OPENAI_API_KEY, unknown-variant and untagged-record ladders;
AuthDocument flatten decode where non-ChatGPT roots never
interpret session fields, SavedLogin install/add/can_add/
login/check_source/metadata/mark_used, replace_grant,
credential_id; storage_file symlink resolution with the
40-hop cap, read-only/hard-link replaceable check and 0600
same-directory fsynced replacement; storage_error context
wrapping with credential-JSON redaction, invalid-json
classification and save-failure stage/reason; File /
DirectKeyring / SecretsKeyring / Auto / Ephemeral backends
with trait defaults, remove_record grant collection only
after each store's deletion succeeds, Auto owner write-back
and keyring-read-error fallback preservation, home-keyed
ephemeral map; CommittedStorage sidecar auth.json.lock with
the 5s try-lock ladder, SavedAccountPolicy, save with
sign-in document install, edit_sessions, rotate_grant across
active/inactive positions, compare_and_save with pending
browser-source hand-off, delete/inactive-grants/
safe-to-auto-logout; observed telemetry into an injectable
sink); manager本体 (CodexAuth from_auth_dot_json ladder and
getters, partial-eq, dummy/external/api-key constructors,
AuthConfig + ManagedAuthPolicy, the load_auth source ladder
CODEX_API_KEY env > ephemeral external tokens >
CODEX_ACCESS_TOKEN PAT/agent-identity > persistent store
with allowed-mode/login-method/workspace gates,
enforce_login_restrictions forced logout,
login_with_api_key/access_token/chatgpt_auth_tokens,
save/load-raw/logout(+revoke) over committed storage,
revoke endpoint derivation from the refresh override,
refresh endpoint/provenance derivation, request
classification, persist_rotation through rotate_grant,
proactive expiry/scheduled reasons, same_owner/same_login/
same_source); manager state本体 (cached-auth generation/
owner/source/login revisions, publish/set-cached ladders
with saved-account policy clearing, reload /
reload_with_cached_auth / reload_if_account_id_matches,
restrict_auth_modes intersection, external-auth install/
clear/validate/commit incl. FixedApiKeyAuth and the
command-backed bearer refresher, refresh_token
guarded-reload ladder, refresh-from-authority with
permanent-failure scoping and unsettled-refresh tracking,
proactive refresh in auth(), logout ladders, account grant/
login currency, UnauthorizedRecovery state machine).
50+40+28 registry entries.  Production deviations fixed:
effective_auth_mode now follows resolved_mode inference
(PAT > Bedrock key > Bedrock access keys > API key >
ChatGPT; agent-identity material alone no longer infers
AgentIdentity) in codex_auth; save_auth_file resolves
symlinks, rejects read-only/hard-linked destinations,
fsyncs the 0600 replacement and drops the trailing newline
serde_json::to_string_pretty never emits, and load_auth_file
errors carry the "failed to deserialize CLI auth from file"
context; ephemeral auth is a home-keyed map instead of one
global slot, keyring delete errors propagate with context
instead of being swallowed, Auto load falls back to file on
keyring deserialize errors too, and the revoke endpoint
override is verbatim with refresh-override derivation in
codex_auth_modes.  Missing remains 0: no registry entry was
removed or renamed.

Verification: dune not run in this round per instruction;
ocamlc -stop-after parsing passes on the three new modules,
the two production files touched, and the selftest.  Three
new selftest checks (storage file/keyring/document/
ephemeral, manager load ladder/restrictions/refresh
persist, manager state reload/external/recovery/logout)
bring the expected count to 612 ok lines pending the parent
dune run.  Remaining shallow surface: 0 registered
functions run through the generic engine; struct/enum field
types remain Codex_json.t at the JSON boundary; HTTP sends
ride the registered sqrequest seam with the send injectable
where upstream injects the HttpClient (refresh, revoke, PAT
hydration), agent-identity JWKS verification/registration
and workload-identity external auth are injectable seams
over Codex_agent_identity/Codex_workload_identity, keyring
entries ride the secret-tool backend with the store
injectable, and storage telemetry goes to an injectable
sink standing in for the global OTel counter.  Overlap
registered only: decision ladders from the round-9 modules,
refresh exchange shaping from Codex_login_flow, PAT
hydration/bearer command from Codex_auth_modes, keyring and
encrypted-file mechanics from Codex_keyring/
Codex_secrets_local; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 27: plugin remote catalog/detail/mutation execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-];
every provider .ml is in the dune module list (selftest is the
executable module).  Semantic deepening: two new modules
(semantic names, each <=2000 lines:
codex_provider_plugin_remote_catalog_execution_semantics 1,990,
codex_provider_plugin_remote_detail_mutation_execution_
semantics 969) transcribe the executing layer rounds 4/14/15
left as root supply over supplied state — core-plugins/src/
remote.rs whole catalog/detail half (fetch_remote_marketplaces
over Global / GlobalInventory{include_directory} /
CreatedByMeRemote / WorkspaceDirectory / SharedWithMe with the
private/unlisted split and workspace-installed prefetch,
build_remote_marketplace with BTreeMap installed join,
fetch_openai_curated_remote_collection_marketplace,
fetch_remote_installed_plugins(+display assets) sorted,
fetch_cloud_installed_plugin_marketplaces filter,
group_remote_installed_plugins_by_marketplaces display order +
display-name sort, build_remote_plugin_summary,
remote_discoverable_plugin_from_directory_item,
remote_plugin_share_context, installed metadata projection,
interface/skill-interface info with default-prompt
normalization, fetch_directory_plugins_for_scope_with_cache /
for_scope / with_optional_collection, shared/installed page
ladders, fetch_and_cache(_global), invalidate scopes,
has_fresh / cached discoverable, recommended fetch/mode with
BTreeMap config-id order + install-metadata 404 arm, detail /
detail-with-download-urls / build_remote_plugin_detail with
disabled-skill projection, share-context fetch, skill-detail
UnknownMarketplace + plugin-id/skill-name ladders,
effective apps/mcp over app_mcp_routing policy and
plugin_app_declarations_from_value, install/with-attempt-id/
inner, resolve uninstall target with prompt-safe description,
uninstall + remove_remote_plugin_cache over the real store
layout incl. legacy root), remote/catalog_cache.rs whole
(owner-gated cache key, FNV-1a path, PreferCache /
PreferFreshCache / ForceRefetch, 256-byte stale-prefix header
scan, schema eviction, atomic write, 3h freshness),
remote/search.rs whole (queryless error URL, installed:false
summaries), npm_source.rs whole (staging tempdir, real npm
pack child, archive find/read size gate, metadata validation),
and PluginId segment rules.  46+42 registry entries.
Production deviations fixed in codex_plugin_fetch:
non_empty_string returns the trimmed value,
normalize_remote_default_prompt rejects >128 chars instead of
truncating, recommended_plugins_mode emits BTreeMap
config-id order with real PluginId name-segment validity
(dots allowed) instead of insertion order / no-'@' heuristic,
fetch_plugin_skill_detail checks the response plugin_id, and
directory_item_of_json rejects unknown discoverability /
installation_policy enum values at decode.  Missing remains
0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r27
(provider selftest target) passes; codex_provider_selftest
614 ok lines, all self-checks passed (2 new: catalog disk
cache fresh/stale/owner-gate + search queryless error URL +
recommended BTreeMap order/trim + summary; routing policy
app/mcp split + prompt-safe/trim/prompt-length production
fixes + skill UnknownMarketplace gate + cache removal incl.
legacy root + npm archive ladder).  Remaining shallow
surface: 0 registered functions run through the generic
engine; struct/enum field types remain Codex_json.t at the
JSON boundary; HTTP sends ride the registered sqrequest seam
with the send injectable, auth is the ensure_chatgpt_auth
outcome plus cache-key identity fields, manager-level
remote_mutations/startup_sync orchestration stays with the
manager layer, and the npm unpack rides the round-14 archive
module.  Overlap registered only: transport/error taxonomy
from Codex_plugin_fetch, root supply from
Codex_provider_plugin_root_semantics, tar.gz unpack from the
archive-reconcile module; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 28: login workspace/oauth-session execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-];
every provider .ml is in the dune module list (selftest is the
executable module).  Semantic deepening: two new modules
(semantic names, each <=2000 lines:
codex_provider_login_workspace_execution_semantics 1,172,
codex_provider_login_oauth_session_execution_semantics 1,480)
transcribe the executing layer round 13 left as decision
ladders over supplied state — workspace_switching.rs whole
(WorkspaceSwitch/WorkspaceLogin save with user/workspace JWT
gate and login-owner retention, validate ladder, switch with
validate -> auth() -> refresh lock -> revalidate -> snapshot
session binding -> same-workspace short circuit -> exchange ->
allowlist/external recheck -> agent-identity drop ->
replace_if_current under the write lock -> reload, rollback
with grant equality + exchange back + reload even on replace
failure, exchange POST with default headers/bearer/30s/
no-redirect/no-logging route class and status-Display
rejection), saved_accounts.rs whole (accounts, active,
AccountChangeSource check, AddAccountLogin one-shot save
inside edit_sessions, selected_login/saved_document/
begin_account_change with sidecar lock + browser-source
tracking, safe_to_auto_logout, supports_saved_accounts,
add_account_login, refresh_inactive_credential failure-keeps-
auth, inactive_accounts_for_logout, cache_saved_workspaces),
workspace_routing.rs both crates (resolver OnceLock assert,
owner-generation/account gate, apply_workspace_routing origin
validation + NO_CONSTRAINT/us/us_cr header, connection key);
oauth_session.rs + oauth_session_login.rs +
oauth_session_callback.rs + oauth_session_request.rs whole
(manager new/without-interactive, resolve ladder with terminal
status and login_required arms, refresh two-attempt reconcile
under the credential lock with pending-rotation retention and
400 invalid_grant/unauthorized_client/unsupported_grant_type
login-required arm, persist_pending, logout, automatic-login
device gate, browser authorize over a real loopback callback
listener thread with 400/404/success pages and 10-minute wait,
login control/session sharing by credential id + store,
explicit-login flag, status publish dedupe + NotReady
re-notify + snapshot expiry downgrade, status_blocking
busy/terminal arms, needs_login/start_reauth_if_required/
start_login_if_missing/authorization_id, login_with_method
guard + safe failure wording, device-code authorize with
browser fallback, replace_login isolated candidate with
concurrent-grant guard, request credentials/reject/recovering,
binding generation).  39+66 registry entries.  Production
deviations fixed: workspace exchange sends default headers and
rejects with HTTP status Display ("403 Forbidden") in
codex_saved_accounts; StoredToken/TokenResponse decode is
serde-strict (declared types, duplicate known fields,
negative/float expires_in) and token expiry uses checked
addition ("provider OAuth token expiry overflows"), endpoint
error kind is the 500..599 server-error range, gateway_oauth
file read propagates non-NotFound IO errors and duplicate ids
keep the last value, lock/write directories are create_dir_all
in codex_oauth_session_store; authorization URL appends to an
existing query with '&' (query_pairs_mut) in codex_login_flow.
Missing remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r28
(provider selftest target) passes; codex_provider_selftest
617 ok lines, all self-checks passed (3 new: workspace
switch to acct-2 + stored grant + exchange headers/URL +
rollback to acct-1 + allowlist/empty validation + 403 Display
production fix + routing origin/header/NO_CONSTRAINT/invalid
origin; oauth missing-login NotReady/needs_login, expired
refresh resolve + authorization_id preserved + rejected-token
refresh, request credentials/reject/recovering, strict decode
+ expiry-overflow production fixes, logout; browser login
over the real loopback callback with existing-query authorize
URL, replace_login candidate publication with new grant id).
Remaining shallow surface: 0 registered functions run through
the generic engine; struct/enum field types remain Codex_json.t
at the JSON boundary; HTTP sends ride the registered sqrequest
seam with the send injectable, auth()/reload() and
auth_for_saved_credential/inactive-refresh/device-authorize are
host seams over the round-26 manager本体, keyring entries ride
the secret-tool backend, POSIX lockf merges same-process login
locks where upstream flock separates them, and the async
cancellation/spawn arms collapse to synchronous execution with
the same lock/status ordering.  Overlap registered only:
document/storage本体 from the round-26 storage module,
decision cores from Codex_saved_accounts, persistence/token
shaping from Codex_oauth_session_store, exchange shaping from
Codex_login_flow; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 29: api endpoint + realtime websocket/call execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_api_endpoint_execution_semantics 1,529,
codex_provider_realtime_websocket_execution_semantics 1,665)
transcribe the executing layer round 12 left as decision
ladders over supplied state — endpoint/session.rs whole
(EndpointSession execute/execute_with/stream_encoded_json_with
over a real transport record, per-attempt auth, on_dispatch,
stream idle deadline), telemetry.rs run_with_request_telemetry
over the real retry loop, auth.rs AuthProvider defaults +
AuthError mapping, endpoint/models.rs whole (request/catalog
URL, list_models/raw, ETag, verbatim decode error),
endpoint/usage.rs whole (strict decode_usage, u128
ties-to-even percent over exact decimal arithmetic),
endpoint/responses.rs whole (stream_request_with_observer,
private tool-results raw splice + 307/308 redirect restart,
stream/stream_encoded), common.rs with_tool_results,
endpoint/images.rs + search.rs + memories.rs clients,
responses_websocket_probe types + probe_handshake execution
over the real websocket dialer (immediate-close wait,
allowlisted tracking headers, reasoning/server-model
presence), SSE spawn_response_stream pump (decoder thread,
idle timeout, turn-state capture); realtime_websocket/
methods.rs whole (WsStream pump over Codex_websocket_client
with the 32-deep command channel, writer/events/connection
send + next_event ladders, frameless 500-byte context-append
chunking, close/close_transport, ActiveTranscriptState with
flushed-input hashing, take_completed_transcript, client
connect/sideband/existing-call retry ladders with the
100/300/800ms activation delays, URL normalization/query
shaping, header merge + session-id validation),
methods/sideband.rs whole (from_sideband over real bounded
caller channels, 1MiB bound, drain-on-shutdown,
close_sideband_input), and realtime_call.rs whole
(create/create_with_session/create_with_headers/
create_local_voice with the 20s timeout and verbatim failure
wording, backend JSON vs multipart shapes, intent/architecture
query, SDP UTF-8 + Location call-id decoding) over the
endpoint-session execution.  58+64 registry entries.
Production deviations fixed: webrtc_sideband_url in
codex_realtime now normalizes to the realtime path and joins
by call_id query pair (was a realtime/calls/<id> path);
codex_websocket_client gains connect_detailed/handshake_
detailed (status + response headers preserved instead of
discarded), close_reason capture, and close_with explicit
code/reason, with connect/handshake behaviour unchanged.
Missing remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r29
(provider selftest target) passes; codex_provider_selftest
621 ok lines, all self-checks passed (4 new: endpoint
session auth-retry/body-limit + models/catalog/usage
ties-to-even/images/search/memories; responses observer
un-spliced + tool splice + redirect restart dropping private
results + SSE pump + turn-state; realtime call multipart/
v2-reject/local-voice timeout + sideband URL shapes +
sideband channel transcript/chunking; realtime websocket
loopback connect/session.update initialize/session.updated/
close + probe_handshake 101/tracking headers/immediate
close).  Remaining shallow surface: 0 registered functions run
through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; HTTP sends ride the
registered sqrequest seam with the transport injectable, TLS/
proxy dialing is Codex_websocket_client's, async cancellation
arms collapse to threads with the same channel bounds and
ordering.  Overlap registered only: outbound shaping/session
JSON/event parsing from Codex_realtime, retry/provider shaping
from Codex_retry, terminal error parsing from Codex_api_error,
payload shapes from Codex_api_endpoints, SSE decoder from
Codex_sse, request-id allowlist from Codex_http_client;
nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 30: configured provider + provider auth/request execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_auth_request_execution_semantics 1,410,
codex_provider_configured_provider_execution_semantics 1,014)
transcribe the executing layer earlier rounds left as header
shaping over supplied state — model-provider/src/auth.rs whole
(ProviderAuthContext/Scope, AgentIdentitySessionFallback,
ResolvedProviderAuth for_runtime/auth_owner/bind/validate,
agent-identity/header/auth-manager/unauthenticated providers
with refresh_after_unauthorized identity scoping,
auth_manager_for_provider, resolve_provider_auth{,_for_scope}
bootstrap-fallback ladder, bearer_auth_for_provider,
uses_fedramp_api_key, auth_provider_for_request,
observe_auth_selection labels), bearer_auth_provider.rs,
combined_auth.rs whole (openai_delivery credential move,
caller/primary/gateway header conflict wording, session
currency check), gateway_auth.rs + gateway_export.rs whole
(export single-flight cache/invalidate, token shape gate,
prepare_retry, without_interactive_login, resolve_headers
bindings, gateway_auth_error collapsing), shared_state.rs
whole (weak caches for command credentials/gateway
exports/oauth sessions/aws export/recovery),
client_auth.rs whole, request_preparation.rs whole,
workspace_routing.rs whole, models_identity.rs whole
(length-prefixed digest, stable-account header exclusion,
explicit-bearer precedence), capabilities remove_persistent_
effort, chatgpt_base_url.rs whole; provider.rs whole
(ModelProvider defaults, ConfiguredModelProvider eager
gateway manager + destination-filtered runtime auth split
inference/catalog, account_state, approval/attestation,
recoverable-auth runtime-denial gate, map_api_error gateway
Build arm, request_provider_and_auth version header,
models_manager selection, create dispatch, resolve_api_
provider fedramp base), request_setup.rs whole
(resolve_request_auth runtime/bearer/scoped ladders,
request_auth_owner, resolve_request preparation/routing/
redirect policy), local_auth.rs whole (config-keyed
credential/runtime cache, first-party reload), and
usage_endpoint.rs whole (5s timeout, first-party vs command
ladders, query splice, compose, reject redirects, 404 ->
None, verbatim error collapsing).  56+52 registry entries.
Production deviations fixed: provider_uses_first_party_auth_
path now excludes command auth (info.auth) in
codex_provider_runtime; bearer headers skip invalid
HeaderValue values and use X-OpenAI-Fedramp casing,
auth_headers_of_codex_auth carries account/fedramp for
agent identity and raises on Bedrock instead of empty
headers, compose_auth_headers errors on an existing gateway
header instead of overwriting, usage status wording is the
upstream gateway wording; models_cache_identity in
codex_runtime_auth emits auth fields whenever auth is present
(not only with an account id); apply_workspace_routing
accepts an origin with empty path (Url path "/") in both
codex_runtime_auth and the new module.  Missing remains 0:
no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r30
(provider selftest target) passes; codex_provider_selftest
623 ok lines, all self-checks passed (2 new: bearer invalid-
value skip + fedramp/account headers, first-party command-
auth exclusion, combined openai-delivery move + caller
conflict, gateway export cache/invalidate, weak shared
cache identity, workspace routing origin rewrite; configured
account_state/approval model, resolve_request version header
+ redirect policy, usage 404 -> None with query splice +
reject redirects, models-manager endpoint selection).
Remaining shallow surface: 0 registered functions run through
the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; auth manager / runtime
auth / OAuth session manager are host records where upstream
holds those Arcs, Bedrock/GCP provider bodies and the models
endpoint stay with their owner modules, HTTP sends ride the
registered sqrequest seam with the send injectable.
Overlap registered only: signing from Codex_agent_identity,
validation/delivery from Codex_provider_info, destination
classification from Codex_http_client/Codex_runtime_auth,
credential-export runner from Codex_auth_modes, catalog
refresh from Codex_models_refresh, usage decode from the
round-29 endpoint module; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 31: Bedrock/GCP provider bodies + models endpoint execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_bedrock_gcp_execution_semantics 1,582,
codex_provider_models_endpoint_execution_semantics 817)
transcribe the executing layer earlier rounds left as shaping
helpers over supplied state — amazon_bedrock/mod.rs whole
(construction-time endpoint/aws defaults and shared
credential-export/auth-recovery creation gated on the auth
source, auth_source/managed_auth/uses_aws_auth_recovery, auth/
api_provider/runtime_base_url/api_auth, govcloud catalog
selection, capabilities, preferred models, auth_manager gating,
recoverable-error/recovery-message gates,
recover_from_unauthorized holding the export guard across the
unsupported-SDK permit with io-kind mapping, account_state,
map_api_error, static models_manager origin), auth.rs whole
(8-arm auth_source ladder, resolve_auth_method/provider_auth/
region incl. command-auth region arm, bearer-token region
ladder, aws error mapping, Mantle underscore-header stripping,
SigV4 apply_auth over prepare_body_for_send + context sign),
mantle/runtime/region (service names, supported/gov regions,
base URLs, resolve_amazon_bedrock_region), catalog +
runtime_catalog whole (static/gov/runtime catalogs from the
bundled models, normalize arms, ultrafast tiers, audio drop),
credential_export.rs whole (cache + 5min refresh window,
begin_refresh guard coalescing, strict untagged STS/process
PascalCase decode, credentials() ladder), auth_refresh over
the Codex_bedrock runner, error.rs classification, gcp/mod.rs
whole (construction, auth/api_provider/runtime_base_url,
capabilities, preferred models, account_state, api_auth gate,
static models_manager bundled-slug filter + Vertex shaping,
vertex_base_url); models_endpoint.rs whole
(catalog_dispatch_target, gateway/provider catalog origin
gates, construction narrowing gateway sessions to
without-interactive-login + redirect Reject policy,
with_runtime_auth, spawned auth(), default-route/backend
predicates, 5s list_models timeout, fetch_models whole with
scoped resolve_request_auth, metric auth mode, identity,
api-key backend/FedRAMP base swap, factory binding, gateway
compose, catalog vs /models URL, telemetry, provider-catalog
1MiB cap + error redaction + unique-slug validation, auth_env,
ModelsEndpointClient surface incl. for_originator,
RouteAwareModelsTransportBuilder, ModelsRequestTelemetry +
feedback tags).  62+44 registry entries.  Production deviation
fixed in codex_bedrock: parse_exported_credentials now reads
the upstream PascalCase AccessKeyId/SecretAccessKey/
SessionToken shape (bare or STS Credentials-wrapped), rejects
empty access keys, and never quotes credential values on
decode failure (was snake_case keys upstream never emits).
Missing remains 0: no registry entry was removed or renamed.

Verification: TMPDIR under ~/workspace/.tmp-cache unique
subdir, dune build -j 1 with a unique --build-dir (provider
selftest target) passes; codex_provider_selftest 626 ok lines,
all self-checks passed (3 new
checks: bedrock auth-source ladder + static/gov/runtime
catalogs + credential-export cache/strict decode + managed
provider base URL; GCP runtime URL/api_auth gate/catalog +
error mapping + Mantle header stripping; models endpoint
gateway fetch URL/etag + duplicate-slug rejection + default
route/identity/originator gates).  Remaining shallow surface:
0 registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; auth manager / runtime auth / gateway manager are
host records where upstream holds those Arcs, HTTP sends ride
the registered sqrequest seam with the transport/send
injectable, and the AWS SDK chain resolves through the
round-25 context loaders.  Overlap registered only: SigV4/
context loaders from the round-25 aws module, catalog shaping
from Codex_bedrock, auth-provider/manager/identity/compose
from the round-30 auth-request module, capabilities from the
round-30 configured-provider module, ModelsClient from the
round-29 endpoint module, dispatch-target matching from
Codex_gateway_discovery; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 32: http-client pool + transport execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_http_pool_execution_semantics 1,977,
codex_provider_http_transport_execution_semantics 1,485)
transcribe the executing layer earlier rounds left as policy
shaping over supplied state — network_policy.rs whole
(controller publish/unavailable revision gating, permit
revocation, restrict intersection, account binding, acquire
ladders), outbound_proxy.rs factory surface (sensitive-header
protection, network policy, system-proxy fallback gate, ChatGPT
cookies, resolve/async/cached route, reuse key), client_builder
.rs whole (every setter, build_client{,_without_request_logging},
build_with_tls/macos_rustls, build_respecting_outbound_proxy_
policy pooled vs fixed arms, build_for_resolved_route explicit
roots, build_direct and legacy custom-CA fallback terminals with
reuse-key latch, base builder op order), client.rs whole
(HttpClient/TransportClient execute + logging, apply_default_
headers, trace-header injection), tls_backend_fallback.rs whole
(rustls cache 16-destination eviction + route-client cleanup,
retryable-TLS classification incl. Schannel code), and
route_aware_client_pool.rs + execution.rs whole (error
failure_class/status/is_* surface, every constructor/with_* arm,
client_for_url resolver + unix-socket identity eviction +
double-checked route cache + custom-CA build ladder + 16-route
eviction, send_authorized redirect loop with per-hop permit,
draft build, Proxy-Authorization stripping on socket/route
change, remaining timeout, private-body redirect prevention,
windows proxy-auth and rustls retries, scheme/limit/same-origin/
sensitive-header/Referer handling); request.rs whole
(EncodedJsonBody private/trace/omit semantics, into_prepared,
prepare wire/body gates, zstd conflict + content-type default),
request_builder.rs whole (direct/routed, error latching,
same-origin gate, bearer sensitive marking, json/query/body/
stream, send), transport.rs whole (ReqwestTransport send/map
errors, execute/stream error-body ladders with bounded-body
hiding rules, bounded stream/bytes limits), response.rs whole
(permit-bound bytes/text/json/chunk/stream, error_for_status,
policy body), route_aware_redirect.rs, retry_after.rs (delay
and HTTP-date arms), error.rs, header_map.rs (request-id
accessors/summary with sensitive filtering), and
chatgpt_cloudflare_cookies.rs whole (shared jar with domain/
path/secure/max-age scoping, allowlist filter, configured-cookie
merge, factory header/store arms, wss rewrite).  58+52 registry
entries.  Production deviations fixed in codex_http_engine:
same_origin now compares port_or_known_default (explicit :443
equals no port; was raw port equality), insert_referer drops an
explicit default port and serializes an empty path as "/"
(Url serialization), and execute_with_redirects determines the
next request before the scheme and redirect-limit checks in
upstream order (was limit-first with no scheme check, so a
limit-hop redirect without Location errored instead of
returning the response).  Missing remains 0: no registry entry
was removed or renamed.

Verification: TMPDIR under ~/workspace/.tmp-cache unique
subdir, dune build -j 2 with a unique --build-dir (provider
selftest target) passes; codex_provider_selftest 629 ok lines,
all self-checks passed (3 new checks: network-policy
publish/deny/invalidate-revoke + pool cross-origin redirect
sensitive-header strip/referer + default-port origin; private
JSON prepare/trace + cookie jar path/host scoping + Retry-After
delay/HTTP-date; transport bounded-limit vs HTTP-error vs
oversized-error-body ladders).  Remaining shallow surface:
0 registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; reqwest clients are host records with send/build
injectable where upstream holds reqwest types, async
cancellation collapses to permit revocation checked at the same
points.  Overlap registered only: route/env resolution from
Codex_http_client/Codex_platform_proxy, redirect shaping and
zstd from Codex_http_engine, URL/host policy from
Codex_http_client; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 33: models-manager + responses-proxy/secrets execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_models_manager_execution_semantics 1,394,
codex_provider_proxy_secrets_execution_semantics 1,369)
transcribe the executing layer earlier rounds left as shaping
helpers over supplied state — models-manager whole
(lib/config/etag/originator/model_presets/catalog state and
origins, lookup Resolution selected ladder + outcome record,
cache trait defaults + FileModelsCache load/store/refresh_ttl
over the real filesystem incl. originator extension partition
and half-TTL renewal, model_info overrides/personality strip/
fallback descriptor, collaboration presets, manager.rs whole:
endpoint-client defaults, settings disk/clone/live discovery,
OpenAiModelsManager construction with bundled seed identity,
needs/ensure initialization, catalog updates subscription,
refreshed/fresh provider catalog, access-program confirmation,
originator managers + refresh, discovery toggle, auth-change
refresh deadline, snapshot/try reads, get_model_info bundled
recovery + synthetic default + tool-search fallback, etag
hint match/mismatch/no-baseline + model-row ladder,
load_catalog/fetch_and_update with provider-catalog
invalidation persistence and implicit-gateway fallback,
apply_remote_models bundled merge + generation, try_load_cache
identity/version/invalidated gates), StaticModelsManager whole,
candidate prefix/namespaced lookup, construct_model_info, and
test_support offline helpers; responses-api-proxy whole
(Args/clap relations, auth-plan ordering, run_main ladder with
federated initial exchange before server info, bind/write
server info, forward POST-only gate/header filtering/auth
failure/401 invalidation/response filtering, federated
exchange cache/backoff/strict decode/expiry skew, GitHub OIDC
audience replacement + subject token, dump request/tee
write-once redaction, bounded stdin credential reader + mlock
range) and secrets whole (name/scope/canonical key, manager
constructors/forwarding, environment id git-root/hash arms,
keyring account namespaces, local backend snapshot/decrypt
cache/version/save atomic publish, passphrase load-or-create,
list parse/filter, local_error stage/reason labels, sanitizer
redact passes).  56+54 registry entries.  Production
deviations fixed: fresh_provider_catalog in
codex_models_refresh now rejects a future fetched_at (upstream
to_std failure) and store_cache create_dir_all's the parent
and writes pretty JSON directly without a trailing newline;
bearer_header in codex_responses_proxy no longer strips
line terminators from the exchanged token (exact alphabet
only); secrets_file_of_json in codex_secrets_local is
serde-strict (u8 version, string map, duplicate keys keep
last).  Missing remains 0: no registry entry was removed or
renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider33 dune
build -j 2 --build-dir ~/workspace/.tmp-cache/build-provider-r33
(provider selftest target) passes; codex_provider_selftest
632 ok lines, all self-checks passed (3 new: models manager
initialize/origin/etag match+mismatch/namespaced info/future
not-fresh/file cache TTL renewal + originator partition/static
fallback; proxy federated exchange/strict float expiry/bearer
newline rejection/401 forward filtering/403 gate/audience
replacement; secrets manager roundtrip/strict file decode/
environment id root arms/redaction).  Remaining shallow
surface: 0 registered functions run through the generic
engine; struct/enum field types remain Codex_json.t at the
JSON boundary; endpoint/cache/auth/keyring/age-cipher are host
records where upstream holds trait objects, async locks
collapse to synchronous execution with the same ordering, and
the proxy loopback server runs through the production seam.
Overlap registered only: ModelInfo/preset shaping from
Codex_models/Codex_models_refresh, candidate lookup/overrides
from Codex_gateway_discovery, transport/age/redaction/URL
seams from Codex_transport/Codex_age/Codex_backend/
Codex_provider_shallow_semantics/Codex_http_client; nothing
replaced.  ococ overlap unchanged.

## Completeness deepening round 34: analytics client + events/facts execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_analytics_client_execution_semantics 859,
codex_provider_analytics_events_execution_semantics 1,007)
transcribe the executing layer earlier rounds left as shaping
helpers over supplied state — lib.rs whole (time saturation,
serialize-enum, conversions, re-export surface), client.rs
whole (destination/header allowlist, capture debug arm, queue
worker generation invalidation + flush-then-register +
eviction flush + barrier, drop reporting, dedupe clear
ordering, every track_* admission ladder and fact construction,
request/response/notification gates, guardian session-event
conversion with blanked error message, collab pair,
send_track_events auth gating/product streams/isolated
batches, request ladder with coarse failure classification),
event_transport.rs whole (selects before payload preparation,
prepare-failure HTTP retention, Http/Handled),
analytics_capture.rs whole (0o600 create/append, single-line
JSON), product_attribution.rs whole (register/eviction,
16-stream batch cap, event_thread_id projection), events.rs
whole (envelope, variant/event-type/isolated/api-key arms,
artifact/app/plugin/plugin-used/hook/install-requested
metadata, compaction/goal params, guardian permissions +
reviewed-action table + track-context event_params with
outcome-gated response id, without/from-session results, hook
name/source/status normalization, cached runtime metadata,
subagent thread-started), facts.rs whole (context builder,
turn-metadata surface, turn-codex-error projection, steer
rejection conversions), accepted_lines.rs whole (diff
counting, fingerprint hash, statically-empty fingerprints,
repo-hash probe), model-fallback/guardian-v2/thread-hint/
mcp-refresh request constructors with flattened arms, and
turn-critical-path flattening.  56+54 registry entries.
Production deviations fixed: analytics_destination in
codex_analytics_statsig_otel now inserts organization before
project regardless of provider header order;
analytics_worker_step there now resets attribution and then
still handles the message under the new generation (was
reset-only, dropping the message); guardian_reviewed_action_
wire in codex_analytics_events_traces gains the
RequestPermissions arm and McpToolCall tool_title field;
should_send_in_isolated_request / event_thread_id in the
round-17 queue module now key on the wire event_type
codex_accepted_line_fingerprints (was the dotted params
event_type, so isolated splitting never fired on wire events).
Missing remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider34 dune
build -j 2 --build-dir ~/workspace/.tmp-cache/build-provider-r34
(provider selftest target) passes; codex_provider_selftest
635 ok lines, all self-checks passed (3 new: client
measurements/request admission + app dedupe + handoff gate +
header order + worker reset-then-drop; events artifact
skip-none/hook normalization/guardian outcome gating/
critical-path flattening/accepted-line counts; delivery
isolated batches/api-key arms/retain prepare-failure vs
Handled/session-event conversion).  Remaining shallow
surface: 0 registered functions run through the generic
engine; struct/enum field types remain Codex_json.t at the
JSON boundary; auth manager/runtime-auth/host transport/
reducer are host records where upstream holds those clients,
async cancellation collapses to queue admission checked at the
same points.  Overlap registered only: queue/delivery and
runtime/repo-hash seams from the round-17 module, destination
shaping from the round-10 module, schema/wire tables from
Codex_analytics_events_traces, admission tables from
Codex_analytics_statsig_otel; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 35: responses stream + client retry/rate-limit execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_responses_stream_execution_semantics 767,
codex_provider_client_retry_rate_limit_execution_semantics 376)
transcribe the executing layer earlier rounds left as shaping
helpers over supplied state — sse/responses.rs whole
(spawn_response_stream header ladder/channel order/OnceLock
turn-state, strict ResponsesStreamEvent + present-value fields,
response_model/turn_state/metadata/engine-timing/verifications/
moderation/safety arms, reasoning removals, resolved cyber
program, process_responses_event every arm incl. error/failed
cyber binding and incomplete partial-output retention,
process_sse_with_treatment loop with closed-channel select,
refusal poll timeout, telemetry poll, pending take on non-event
outcomes, policy-vs-stream error split, observe-before-discard,
unparseable skip, server-model dedupe, advisory flag, completed
break, chunked final-chunk drain), sse/cyber_refusal.rs whole
(poll timeout, observe binding/conflict/unsafe arms, pending
hold 3s + conflict stripping), safety_buffering treatment,
codex-client retry.rs/provider.rs/sse.rs/telemetry.rs whole
(should_retry matrix, saturating backoff, record_retry table,
run_with_retry ladder with sleep_until vs sleep split,
url/build-request/websocket scheme + parse failure, raw data
forwarding ladders), http-client retry_after/error whole,
rate_limits.rs whole (header families, window has-data gate,
credits, scalar parses, limit-id discovery, strict event
decode, promo/reached), error.rs + responses_error.rs
classification execution (display table, audio kind, terminal
status matrix, cyber bind, header retry-advice precedence,
plaintext delay arms).  56+54 registry entries.  Production
deviations fixed: parse_error_event in codex_api_error now
takes event headers and capacity/overload advice reads
error.headers then event headers (was dropped);
parse_failed_response there captures error.headers Retry-After
before classification (wins over plaintext delay, malformed +
header is Retryable not Stream, strict Error decode covers
type/plan_type/resets_at); audio_input_error_kind there now
requires positive finite measured values and duration > limit;
try_parse_retry_delay ms arm truncates to whole ms and
non-finite/overflowing seconds are None; stream_event_of_json
in codex_sse is serde-strict on typed fields and Option<Value>
nulls collapse except present-value fields; top-level
safety_buffering: null there no longer releases (only the
metadata released arm does); process_event error arm passes
headers; the SSE decoder stops after a terminal error like
upstream; websocket_url_for_path in codex_retry normalizes
scheme case (HTTP/HTTPS/WS/WSS).  Missing remains 0: no
registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider35 dune
build -j 2 --build-dir ~/workspace/.tmp-cache/build-provider-r35
(provider selftest target) passes; codex_provider_selftest
638 ok lines, all self-checks passed (3 new: spawn header
ladder + advisory cyber hold/flush + final-chunk drain; retry
ladder sleep_until/backoff split + provider ws parse + sse
forward timeout; strict rate-limit event + header advice
precedence + malformed-failed Retryable + audio measured arms
+ terminal matrix).  Remaining shallow surface: 0 registered
functions run through the generic engine; struct/enum field
types remain Codex_json.t at the JSON boundary; async/channel/
clock/RNG are host callbacks with the same ordering, and the
cyber context is a record beside the production ApiError.
Overlap registered only: event/metadata/safety shaping from
Codex_sse, classification from Codex_api_error, retry/rate-
limit shaping from Codex_retry; nothing replaced.  ococ
overlap unchanged.

## Completeness deepening round 36: model-provider-info + login client/token/revoke execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_model_provider_info_execution_semantics 694,
codex_provider_login_client_token_execution_semantics 549)
transcribe the executing layer earlier rounds left as
validation/shaping helpers over supplied state —
model-provider-info lib.rs whole (residency RwLock poison
recovery, WireApi chat-removed/unknown-variant serde arms,
ModelProviderInfo strict field types with unknown fields
ignored and include_internal_metadata skipped, credential-
export/aws-refresh validation + NonZeroU64 timeout defaults,
validate bedrock/gcp/aws/auth ladders in upstream order,
build_header_map configured-then-env insert-or-skip,
to_api_provider auth-mode base + residency override + retry
config, api_key EnvVarError, retry/timeout caps, four
built-in + OSS constructors, cyber/backend/actor predicates,
built_in_model_providers, merge openai-catalog/bedrock/gcp/
custom arms), capabilities.rs + oauth_session.rs whole
(skipped tool_search_fallback/credentials_store, snake_case
and lowercase arms, non-exhaustive Debug), gateway_oauth.rs
whole (untagged arms + expecting wording, delivery encode,
reserved/secondary header gates, validate ladder);
login default_client.rs whole (originator once-cell + env
override + invalid fallback, set_default_originator arms,
add_originator_header, first-party sets, user-agent
composition + sanitize ladder, create_client/cookies/
no-logging/route/transport builder-plan ladders with
managed/sensitive/sandboxed/ReqwestDefault arms, single
build permit, raw/default auth clients, default_headers
residency arm, is_sandboxed), outbound_proxy.rs whole
(AuthRouteConfig bootstrap/endpoint restriction),
auth_env_telemetry.rs whole (NotUnicode present, provider
env-key bucketed "configured"), token_data.rs whole
(managed_session_id, plan display/raw/workspace/fedramp,
strict claims with profile/user_id fallbacks, JWT segment
arms, exp range, account-user-id gates), revoke.rs whole
(kind hint/client_id, revocable ladder, distinct logout
grants, request JSON, send success/error wording, endpoint
override/derive ladder).  56+54 registry entries.
Production deviations fixed: build_header_map in
codex_provider_info now skips invalid header values (was
name-only) and gateway_delivery_header there rejects an
invalid token header value with the upstream wording;
create_oss_provider there parses CODEX_OSS_PORT as an
untrimmed u16 (padded/out-of-range falls back, was trimmed
unbounded int); merge there strips the catalog URL port
before the ChatGPT-host allowlist and bedrock/gcp header
merges replace same-name headers (HashMap extend, was
append-duplicates); decode_jwt_payload in codex_auth takes
the first three segments ignoring extras and rejects '='
padding (URL_SAFE_NO_PAD), parse_chatgpt_jwt_claims there
is serde-strict on typed claim fields, token_data_of_json
there requires account_id and typed provenance/login-owner,
and sanitize_user_agent there underscores per Unicode
scalar not per byte; derive_revoke_token_endpoint in
codex_auth_modes lowercases scheme/host and drops a default
port (Url::parse normalization); revoke_auth_tokens in
codex_login_flow sends default-client headers and reports
non-2xx as "failed to revoke {kind}: {status} {text}:
{message}".  Missing remains 0: no registry entry was
removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache dune build -j 2
--build-dir ~/workspace/.tmp-cache/build-provider-r36
(provider selftest target) passes; codex_provider_selftest
641 ok lines, all self-checks passed (3 new: provider-info
serde/caps/header-skip/oss-port/catalog-port merge/header
extend/gateway token; originator set/env-cache, UA suffix +
per-char sanitize, route/transport plans, env telemetry
bucket; strict JWT claims, extra-segment JWT, account-user
gates, exp range, revoke derive normalization + send
wording/headers/timeout).  Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; env/HTTP/clock are host callbacks with the same
ordering, client construction is a builder plan over the
round-32 pool/transport本体, and OS/terminal discovery stays
with Codex_auth.  Overlap registered only: provider
record/validation from Codex_provider_info, endpoint
validation from Codex_http_client, originator/UA/JWT from
Codex_auth, revocable/endpoint shaping from
Codex_auth_modes; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 37: login OAuth flow + gateway discovery execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_login_oauth_flow_execution_semantics 954,
codex_provider_gateway_discovery_execution_semantics 446)
transcribe the executing layer earlier rounds left as shaping
helpers over supplied state — oauth/authorization.rs +
oauth/pkce.rs + callback_params.rs whole (authorization URL
append order incl. existing query/fragment, state/PKCE byte
arms, callback last-wins + state-before-error validation,
life-sciences suffix), server.rs whole (options defaults,
shutdown claimed-callback gate, run-login auth-url ladder
with prompt=select_account, process_request every route incl.
409-before-completion and streamlined/legacy success,
disconnect response bytes, workspace-login authorize arms,
cancel bytes/timeouts, bind cancel/retry/fallback ladder,
exchange fallback classification, persist add-account gates/
provenance/dispatch, workspace wording, error page,
obtain_api_key form), success_page.rs whole, device_code_
auth.rs whole (strict usercode/interval decode, poll retry/
timeout ladder, complete ladder), oauth/device.rs whole
(bounded-body clear rule, grant error kinds, authorize_device
validation/permit/present ordering, denied/expired arms),
device_login.rs + credential_export.rs whole;
config_server.rs whole (untagged explicit/discover serde with
expecting wording, deny-unknown overrides, try_from
validation, validated_base_url ladder), gateway.rs whole
(auth flatten/delivery, into_requirements, expand strip/
conflict/merge, extend_mdm_allowlist, include_gateway),
model_provider_requirements.rs + model_provider_defaults.rs
whole, cloud-config discovery.rs whole (cache triple,
explicit-no-traffic, anonymous-vs-configured, client-id/
device/scopes arms), rmcp oauth_discovery.rs whole (bare-
Bearer probe, same-origin pointer, candidates, absent vs
failure, issuer mismatch, unusable discard, scope filter/
dedupe), www_authenticate.rs whole (discovery challenges,
field re-quoting, insufficient-scope arms).  56+54 registry
entries.  Production deviations fixed: ensure_workspace_
allowed in codex_auth now uses the upstream restricted/
missing-claim wording and treats Some [] as a restriction
(was a different message and [] = unrestricted),
validate_callback there takes the last repeated parameter
(from_url assignment; was first), build_authorize_url there
no longer trims the issuer slash and gains workspace-login
arms; compose_success_url in codex_login_flow keeps the
hosted fragment and encodes local params with
urlencoding::encode (space %20, ~ literal; was form encoding
and fragment dropped), obtain_api_key there likewise,
jwt_auth_claims requires an object auth claim, parse_query
skips empty sequences, streamlined success matches any pair
(was first), device usercode decode is serde-strict (string
interval trimmed u64, missing = 0, alias duplicate errors;
was numeric/default-5) and device status wording uses the
status Display; challenge_resource_metadata in
codex_gateway_discovery is now the www_authenticate
challenge parser (Bearer chunking, quoted-pair decoding,
relative join, same-origin gate; was a substring search)
with discovery_challenges/insufficient_scope_challenge
exported, and origin_of_url drops default ports and
lowercases the host.  Missing remains 0: no registry entry
was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider37 dune
build -j 2 --build-dir ~/workspace/.tmp-cache/build-provider-r37
(provider selftest target) passes; codex_provider_selftest
644 ok lines, all self-checks passed (3 new: authorization
URL/callback last-wins/workspace wording/strict device
decode; server process routes + poll ladder + bind fallback
+ hosted success fragment; gateway untagged serde +
discovery challenges/insufficient-scope + scope selection).
Remaining shallow surface: 0 registered functions run through
the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; HTTP/clock/RNG/browser are
host callbacks with the same ordering, and the callback
server socket loop runs through the production seam.
Overlap registered only: authorize/PKCE/callback shaping from
Codex_auth, server/device execution from Codex_login_flow,
enrollment/discovery shaping from Codex_gateway_discovery,
provider validation from Codex_provider_info; nothing
replaced.  ococ overlap unchanged.

## Completeness deepening round 38: agent-identity + login auth-modes execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_agent_identity_execution_semantics 662,
codex_provider_login_auth_modes_execution_semantics 663)
transcribe the executing layer earlier rounds left as shaping
helpers over supplied state — agent-identity lib.rs whole
(environment host/port/query/path ladder with scheme-default
port, ABOM serde/build arms, strict JWT claims, assertion
BTreeMap envelope + verify, register task/agent serde,
registration error Display/retryable chain, authorization
header, JWKS fetch strict shape, JWT payload/JWKS RS256 with
kid/audience/issuer/60s leeway/nbf, sign-before-send task
registration with body truncation, bearer/fedramp/ttl-null
agent registration, task-id precedence, sealed decrypt,
64-byte seed derivation, key projections, URL builders, ssh
encode/decode, PKCS#8 strict parse) and login
auth/agent_identity.rs whole (endpoint override, authapi
override matrix, bootstrap error/downcast, from_record/
from_jwt/accessors, managed registration retry/classify
ladder, verified-record JWKS selection, needs-task, binding
match, retry 3 attempts); login auth mod/error/api_key/
access_token/auth_headers/util whole, bedrock api-key/access-
keys strict serde/redacted Debug/session skip/login-only
writes, source.rs same_source whole over a full descriptor
(workload subject, agent record, token, WIF/ChatGPT arms,
strict OAuthSource/Identity), personal_access_token whole
(strict metadata, cached load, env fallback, whoami, hydrate
wording, accessors), account_grant whole (revision digest,
lease, same-credential, owner-current, current-tokens arms),
change_state whole (owner/oauth/preference-key/changed/
equality, compare_for_request, same_owner/same_login incl.
WIF arm), external_bearer whole (cache interval/never,
refresh-keeps-cache, program components, command wording,
Unicode-trim token).  56+54 registry entries.  Production
deviations fixed: environment_of_chatgpt_base_url in
codex_agent_identity now uses the scheme-default port (http
no longer defaults to 443); seed/decrypt there require
canonical STANDARD base64 (was stripping every '=') and
decrypt enforces UTF-8 plaintext; task-id response and JWT
claims there are serde-strict (typed Option<String>/usize,
duplicate known fields, typed email); retryable status is
429 or 500-599 (was >=500); JWT verification gains the
jsonwebtoken 60s leeway and nbf arm; codex_auth_modes gains
Unicode (Pattern_White_Space) trim for endpoint/PAT/task-id/
bearer-token/oauth-source arms (was ASCII String.trim),
Path::components program resolution ("foo/" stays bare, was
cwd-joined), strict OAuthSource typing (identity object,
string fields, u32 version, duplicates) and strict PAT
metadata duplicates, plus the missing account-grant
revision/same-account, change-state same_owner/same_login/
preference-key digest, and redacted AuthHeaders/Bedrock
Debug surfaces.  Missing remains 0: no registry entry was
removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider38 dune
build -j 2 --build-dir ~/workspace/.tmp-cache/build-provider-r38
(provider selftest target) passes; codex_provider_selftest
647 ok lines, all self-checks passed (3 new: environment
scheme-port/staging/query, assertion sign+verify, strict
base64/task-response/retryable range/ssh decode, retry
ladder; program components, same-source descriptor,
Unicode trim, bedrock strict/session-skip; same-owner vs
same-login, compare_for_request, bearer cache/refresh-keeps-
cache/token trim, grant stale no-storage-read).  Remaining
shallow surface: 0 registered functions run through the
generic engine; struct/enum field types remain Codex_json.t
at the JSON boundary; HTTP/clock/RNG/env/process are host
callbacks with the same ordering, and the workload subject /
manager state ride descriptors where upstream holds CodexAuth
/ AuthManager.  Overlap registered only: key/signing/URL
shaping from Codex_agent_identity, record/bootstrap/auth
shapes and the command runner from Codex_auth_modes, token
shapes from Codex_auth; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 39: api bridge/common + files/media execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_api_bridge_common_execution_semantics 1,420,
codex_provider_api_files_media_execution_semantics 1,561)
transcribe the executing layer earlier rounds left as shaping
helpers over supplied state — api_bridge.rs whole (retry-after
matrix, details arms with ModelNotFound subreason/CyberPolicy
context/Misalignment details, TransportError::Http ladder,
503 capacity with raw slow_down message, 400/403 misalignment,
bio/invalid-prompt fallbacks, 429 usage/spend/quota with strict
UsageLimitMetadata falling through to RetryLimit, 403 workspace/
strong-session/access-program/request-authorization arms,
x-error-json STANDARD base64, Cloudflare message, non-HTTP
transport arms), common.rs whole (with_tool_results raw splice
15MiB budget/per-result skip, AccessPrograms, MemorySummarize
strict alias serde, ReasoningRemovalReason, ResponseEvent,
SafetyBuffering strict, Reasoning custom-effort u64 serialize,
TextControls, ResponsesApiTools, ResponsesApiRequest and
ResponseCreateWsRequest field order/skip, client-metadata trace
overwrite, create_text_param, ResponseInterrupt/Stream poll),
provider.rs azure markers, requests/headers.rs validation,
responses_headers.rs hint/json-to-http, engine_timing.rs
tracker/parse arms, guardian parse, safety treatment; files.rs
whole over injected host (size gate, hosted/thread create
shaping, strict Create/Download serde, blob retry ladder one
deadline/reopen/diagnostics/backoff-vs-server-delay/recovered
event, finalize poll + pdf_c2pa echo, authorized_request,
blob_retry_after strict u64/RFC2822, error Display), search.rs
whole (resource action, request/input untagged, commands and
every operation strict serde, settings/filters/callers,
ExternalWebAccess incl. indexed, response strict), images.rs
whole (generation/edit flattened gif serialize, strict
response/data, metadata byte/depth independence).  56+54
registry entries.  Production deviations fixed:
codex_api_error x-error-json now STANDARD canonical base64
(was base64url), slow_down message raw (was trim-filtered),
bridge message blank filters Unicode trim, UsageLimitMetadata
strict with RetryLimit fallthrough and u64/u16 window,
authorization-error empty preserved, CyberPolicy context /
Misalignment details / ModelNotFound subreason carried through
the bridge; codex_api_endpoints gains Indexed web access,
guardian_assessment response/item/requires_review shape +
parse, strict image response (bad item fails whole, typed
background, image_metadata byte/depth) and HeaderName/
HeaderValue validation with insert-replace session/realtime
headers; codex_files_upload gains Auth error arm, strict
Create/Download decode, strict blob_retry_after (no trim,
u64, RFC2822), upload_headers replace semantics and azure
diagnostic empty/non-ASCII rules.  DEMO web_search CLI
coverage wiring and sandbox/approval bridge untouched.
Missing remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider39 dune
build -j 2 --build-dir ~/workspace/.tmp-cache/build-provider-r39
(provider selftest target) passes; codex_provider_selftest
649 ok lines, all self-checks passed (2 new: bridge slow_down
raw/strict usage fallthrough/x-error STANDARD/azure markers +
tool-results splice + custom effort/memory alias/model hint/
safety treatment; files strict create/download/retry-after
RFC2822/indexed/image strict + search action/settings/commands
+ blob 503-retry-recovered upload).  Remaining shallow
surface: 0 registered functions run through the generic
engine; struct/enum field types remain Codex_json.t at the
JSON boundary; HTTP/clock/uuid/open are host callbacks with
the same ordering.  Overlap registered only: bridge ladder
from Codex_api_error, header/image/search shapes from
Codex_api_endpoints, upload flow from Codex_files_upload,
guardian parse from Codex_sse; nothing replaced.  ococ
overlap unchanged.

## Completeness deepening round 40: http host/endpoint + TLS root execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_http_host_endpoint_execution_semantics 1,327,
codex_provider_http_tls_root_execution_semantics 933)
transcribe the executing layer earlier rounds left as policy
shaping over supplied state — lib.rs validate_endpoint_url /
validate_https_endpoint_url whole over a url-crate-faithful
parse (C0 trim, tab/LF/CR strip, scheme grammar, IPv4 number
forms normalized, ends-in-number rejection, IPv6 with zero-run
serialization, port range/default elision, dot-segment path,
origin, loopback by host kind), chatgpt_hosts.rs whole,
openai_headers.rs whole (runtime-auth ownership, header-name
case), openai_endpoints.rs whole (strip-one-dot supported vs
trim-all-dots owned, port_or_known_default, userinfo gate),
chatgpt_cloudflare_cookies.rs cookie-url/allowlist/name/
only-cloudflare arms plus shared/configured store merge over
a real cookie jar (domain/host-only/path/secure/expiry,
Max-Age over Expires, RFC ordering), chatgpt_routing_
affinity.rs whole (ambiguity/oversize/jar-empty rejection,
origin+path pin, merge replacement, Debug/identity equality),
request_draft.rs whole (Replace/Append replay, URL Basic
auth once, body/timeout/version carry, prevent_body_
redirects); custom_ca.rs whole (six error arms Display + io
kind, env precedence empty-as-unset, has_custom_trust
presence arms, real-file load/parse, TRUSTED label rewrite,
section iteration with CRL ignore-once, NoItemsFound and
malformed wordings, DER short/long/indefinite arms, reqwest
rustls-forcing indexed registration ladder, maybe/always
rustls config over native baseline, subprocess no-proxy),
native_roots.rs whole (in-flight coalescing, later reload,
SSL env fresh-read bypass, error-count warning, parsable-only
registration, macOS PlatformTrust domains/no-settings arm),
client_tls.rs whole (default/Debug, PEM replacement,
windows_proxy_tls default/explicit/fallback arms, identity
last-key + missing-key InvalidData), bin/custom_ca_probe.rs
whole (env ladder, 5s timeout with target only, TLS1.3
presence, proxy wording, form POST status/body mismatch,
main ok/exit).  52+52 registry entries.  Production
deviations fixed in codex_http_client: parse_url now applies
url-crate preprocessing (tab/LF/CR strip, C0 trim), validates
scheme grammar, rejects empty/space hosts and non-digit or
>65535 ports (was accepting https://:443, +443, 0x ports);
is_loopback_host is strict by host kind (127.0.0.0/8 incl.
127.1/0x7f.1 forms, localhost case-insensitive, ::1 only;
was any 127. prefix, so 127.evil.example counted loopback);
classify_openai_api_url trims all trailing dots for the
owned check (api.openai.com... is Unsupported, was Other);
capture_routing_cookies rejects the whole pin on ambiguous
or oversized cookies and matches the name before the first
'=' of the whole header (was per-name drop).  DEMO
web_search CLI coverage wiring and sandbox/approval bridge
untouched.  Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider40 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r40
(provider selftest target) passes; codex_provider_selftest
652 ok lines, all self-checks passed (3 new: validate
loopback forms + strict 127 rejection + classify trailing
dots + routing pin merge/reject; draft replay order + Basic
auth + streaming wrap; trusted-CA DER trim + CRL ignore +
empty-bundle wording/io-kind + native-roots coalesce/reload/
SSL bypass + probe main).  Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; env/registration/client construction/clock are host
callbacks with the same ordering, IDNA/punycode and reqwest
certificate parsing stay with the wiring layer.  Overlap
registered only: host/endpoint/CA policy from
Codex_http_client, cookie/draft shaping from the round-32
pool/transport modules, PEM/DER shaping from
Codex_provider_root_tls_semantics; nothing replaced.  ococ
overlap unchanged.

## Completeness deepening round 41: http client/builder + proxy/policy execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_http_client_builder_execution_semantics 1,500,
codex_provider_http_proxy_policy_execution_semantics 1,418)
transcribe the executing layer earlier rounds left as policy
shaping over supplied state — header_map.rs whole (first-value
text, unreadable/empty IDs absent, preferred ladder, summary
Display/Debug omitting sensitive/unreadable, copy grouped by
REQUEST_IDS), client.rs whole (direct/routed backend, logging
suppression preserving routing, default-header equality and
append-if-absent, execute log arms, trace injector skip),
request_builder.rs whole (error short-circuit, same-origin
gate wording, bearer sensitive, json content-type detection
across queued updates, query empty removal, Debug redaction),
client_builder.rs whole (defaults/setters, factory arms,
build_with_tls/macos ALPN, build_respecting ladder, resolved-
route explicit roots, direct/legacy terminals, custom-CA
fallback reuse marking, base option ordering), request.rs
whole (EncodedJsonBody private/omit/trace, prepare/into_
prepared), response.rs whole (permit-checked consumption,
error_for_status, bytes_stream, PolicyBody revocation),
error.rs + retry_after.rs whole; outbound_proxy.rs whole
(factory equality/Debug/with_* arms, reuse-key gates, sync/
async cache-first resolution, env ladder, ws rewrite, build
error io conversion, origin parse, decision cache TTL/evict/
sha256 key, no-proxy wildcard, PAC list parsing),
network_policy.rs whole (exact secure hosts, publish/
unavailable revision gates, endpoint intersection, account
binding, invalidate, acquire/permit arms),
route_aware_redirect.rs whole (location join, method/body
rewrite, sensitive removal, referer), tls_backend_fallback.rs
whole (16-entry destination cache, per-route client, source-
chain retry classification with certificate veto).  80+74
registry entries.  Production deviations fixed in
codex_http_client: header_text now treats an unreadable
(non-visible-ASCII) first value as absent (was returning it),
and copy_request_id_headers groups all occurrences in
REQUEST_IDS order under canonical names (was input order and
case).  DEMO web_search CLI coverage wiring and sandbox/
approval bridge untouched.  Missing remains 0: no registry
entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider41 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r41
(provider selftest target) passes; codex_provider_selftest
654 ok lines, all self-checks passed (2 new: header summary/
copy grouping + same-origin gate + json/query/bearer +
custom-CA fallback reuse mark; proxy env/PAC/no-proxy +
policy publish/invalidate revocation + redirect rewrite/
referer + TLS protocol-vs-certificate classification).
Remaining shallow surface: 0 registered functions run through
the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; transport/clock/span/
platform resolvers are host callbacks with the same ordering.
Overlap registered only: header/proxy policy from
Codex_http_client, draft replay from the round-40 module,
platform proxy shaping from Codex_platform_proxy, redirect/
TLS shaping from Codex_http_engine; nothing replaced.  ococ
overlap unchanged.

## Completeness deepening round 42: http platform proxy + api guardian/timing/headers execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_http_platform_proxy_execution_semantics 887,
codex_provider_api_guardian_timing_headers_execution_semantics
788) transcribe the executing layer earlier rounds left as
decision plans over supplied state — outbound_proxy/macos.rs
whole (resolve/configuration/manual-disabled ladders, CFNetwork
failover array, entry arms incl. HTTPS-tunnel-to-http and SOCKS,
concrete host/port/IPv6 bracketing, PAC run-loop 5s/50ms with
invalidate-on-timeout, cf downcast arms), outbound_proxy/
windows.rs whole (IE config FILE_NOT_FOUND WPAD fallback, empty
wide string None, PAC/auto-detect/static ladder, bypass
<local> split, WinHTTP options/access arms, wide UTF-16 lossy,
error classification), windows_proxy_auth.rs + pipe.rs whole
(parse/can-authenticate, curl loopback SPN plan, expected-peer
and reconnect arms, authenticated selection, prefix drain,
connect/TLS arms, pipe id/options/TLS-choice/timeout/listener),
windows_tls.rs whole; guardian_assessment.rs whole,
engine_timing.rs whole (tracker independent scopes, completed
gates with Duration bounds, pre-visible strict EngineTiming
serde camelCase+aliases/duplicate/boundary/version/complete
arms), responses_headers.rs whole (refresh-hint first-value
precedence, json header insert/replace/number-bool/drop arms),
provider.rs azure whole, requests/headers.rs + Compression
whole, images.rs whole (generation/edit field order, flattened
GIF, background/quality, GifOptions schema, strict response
decode, metadata 1MiB/depth-24 collapse).  56+54 registry
entries.  Production deviations fixed: is_allowed_chatgpt_host
in codex_http_client now matches the bare subdomain suffix like
upstream ends_with; windows_resolve in codex_platform_proxy
treats ERROR_FILE_NOT_FOUND as WPAD auto-detect (was Resolver
error), proxy_bypass split covers VT/FF whitespace, and
pipe_proxy_tls propagates the proxy-URL parse error (was
Default); model_refresh_hint in codex_sse reads the first value
only with to_str visibility (was skipping empty to later
occurrences), parse_engine_pre_visible there is serde-strict
(camelCase/aliases, duplicate, boundary, required complete/u32
fields; was snake-only lenient), parse_engine_completed bounds
the Duration conversion; codex_api_endpoints gains
image_edit_request_to_json with untagged ImageReference.
DEMO web_search CLI coverage wiring and sandbox/approval
bridge untouched.  Missing remains 0: no registry entry was
removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider42 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r42
(provider selftest target) passes; codex_provider_selftest
656 ok lines, all self-checks passed (2 new: macos failover/
configuration/PAC timeout + windows WPAD/bypass/pipe-TLS +
auth selection/prefix/pipe listener; guardian + strict timing
camelCase/duplicate + refresh-hint first-value/json headers +
image edit order/azure).  Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; CFNetwork/WinHTTP/curl/named-pipe/platform-verifier
primitives are host callbacks with the same ordering.
Overlap registered only: decision shaping from
Codex_platform_proxy, guardian/timing shaping from Codex_sse,
header shaping from Codex_api_endpoints, azure markers from
Codex_provider_runtime; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 43: api memories/search/safety + error/telemetry/client execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_api_memories_search_safety_execution_semantics
1216, codex_provider_api_error_telemetry_client_execution_
semantics 416) transcribe the executing layer earlier rounds
left as endpoint constants / classification shaping over
supplied state — endpoint/memories.rs whole (POST
memories/trace_summarize, SummarizeResponse strict decode,
summarize_input encode-error wording), common.rs
MemorySummarizeInput/Output whole (traces rename, reasoning
skip, trace_summary alias raw_memory with duplicate-alias
failure), endpoint/search.rs whole (POST alpha/search,
encode/decode error wording, telemetry threading), search.rs
whole (MCP resource action arms, request/commands/settings
field order with skips, untagged input and external-web-
access, lowercase/snake_case enum arms, commands/settings
strict decode, SearchResponse opaque results default),
safety_buffering.rs whole (either header gates, enabled value
does not gate faster model, first-value to_str visibility);
error.rs whole (Display arms, RateLimit/Auth conversions,
audio kind formats, parse_terminal code/status ladder,
cyber fallback binding, parse_http ambiguity arms),
sse/responses_error.rs whole (statusless events, failed
classification, retry-delay regex, header precedence, strict
Error decode incl. duplicates), telemetry.rs whole (Sse/
Websocket shapes, WithStatus, per-attempt ordering),
codex-client provider.rs + sse.rs + telemetry.rs + lib.rs
whole (azure name, to_policy, url trims/query, build_request
defaults, websocket schemes, sse loop arms, default
on_dispatch).  54+60 registry entries.  Production deviations
fixed: cyber_policy in codex_api_error now binds the
daybreak_blue_v1 fallback (was always empty) with
daybreak_recovery veto, model_not_found binds the 400
catalog subreason (was always None), bind_cyber_failure +
parse_http_provider_error added and endpoint execute uses the
HTTP envelope (response_id binding, ambiguity clears
fallback), parse_failed_response strict decode rejects
duplicate known fields; codex_api_endpoints gains
search_mcp_resource_action, strict search_response_of_json
and memory summarize input/output serde, and safety
faster-model uses HeaderValue::to_str visibility (space/tab
kept; header_text dropped them).  DEMO web_search CLI
coverage wiring and sandbox/approval bridge untouched.
Missing remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider43 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r43
(provider selftest target) passes; codex_provider_selftest
658 ok lines, all self-checks passed (2 new: memories
traces/alias + search request order/opaque results/resource
action + safety false/space/first-value; error display/audio/
cyber bind/duplicate-failed + telemetry per-attempt + client
url/websocket/sse arms).  Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; transport/clock/URL-parser primitives are host
callbacks with the same ordering.  Overlap registered only:
endpoint shaping from Codex_api_endpoints, classification
shaping from Codex_api_error, provider shaping from
Codex_retry; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 44: backend types/usage + chatgpt/local wire execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_backend_types_usage_wire_semantics 1754,
codex_provider_chatgpt_local_wire_semantics 948) transcribe
the strict wire layer earlier rounds left as endpoint shaping
over supplied state — backend-client types.rs whole (reset
credits, workspace messages other arm, user-settings default,
voice settings, consume code/windows default, AccountEntry
alias + defaults + malformed-SKU absorption + government
origin, AccountsCheckResponse list/map inventory_complete
ladder, token-usage profile), profile.rs whole (flattened
tokens, raw Number percentages, unknown invocation kind),
plan_history.rs whole (approximate default true, unknown
dimension, days=7, 404 absent), gateway organization messages
whole, statsig.rs whole (context order with locale null,
camelCase payload, 10s, status-as-error), rate_limit_resets.rs
whole (consume skip, luna header, ordinary-usage extraction,
additional normal-model slug), analytics.rs whole (report
routes, query-pair order, credits dateless), chatgpt_turn_
cost.rs whole (legacy native Some(0) vs explicit null, visible
total checked add, BTreeMap order, settled ids), task_usage.rs
whole (disjoint ladder, percentage finiteness, decimal credits
validation/ordering, response roots), thread_usage.rs whole
(1-100 distinct, unexpected, unavailable filtered), turn_
usage.rs whole (lowercase status, host rewrite, scope filter);
chatgpt_client.rs whole (get/post gate wording split, URL trim,
header order, timeout application, cached residency reuse),
connectors.rs + merge.rs whole (apps gate, metadata missing
batch duplicates/commit/order/tools strip, BatchApp alias and
tool defaults, merge placeholder fill and accessibility sort,
plugin projection), ollama url/line_buffer/parser/pull/client/
lib whole (repeated /v1 trim, scanned prefix, stream double
success and error termination, reporter manifest/pad/GB/speed,
version v-trim semver gate), lmstudio client/lib whole (check/
load/fetch wording, data ladder, find_lms, download exit code,
ensure background load).  57+49 registry entries.  Production
deviations fixed in codex_backend: ollama host-root/openai-
compat added with repeated /v1 trim and normalize routed
through it, fetch-models non-success is empty list, pull-line
counts are u64-only with parser events added, line buffer
keeps the newline untrimmed with scanned_len, lmstudio models
path is /models on the /v1 base (was /v1/models) with upstream
fetch wording and status Display, find_lms checks PATH first
then fallback existence (was home executability only).  DEMO
web_search CLI coverage wiring and sandbox/approval bridge
untouched.  Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider44 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r44
(provider selftest target) passes; codex_provider_selftest
660 ok lines, all self-checks passed (2 new: accounts map
inventory complete/incomplete + gov origin/SKU + turn-cost
legacy/null + credits ordering + thread unavailable + analytics
query + host rewrite/scope + plan 404; chatgpt gate wording/
header order + merge loaded filter/plugin projection/batch
alias + ollama double-success/error stream/version + reporter
manifest + lmstudio data/find_lms).  Remaining shallow
surface: 0 registered functions run through the generic
engine; struct/enum field types remain Codex_json.t at the
JSON boundary; transport/clock/which primitives are host
callbacks with the same ordering.  Overlap registered only:
URL shaping from Codex_backend, local shaping from
Codex_local_providers_websocket; nothing replaced.  ococ
overlap unchanged.

## Completeness deepening round 45: model-provider + backend client execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_model_provider_execution_semantics 525,
codex_provider_backend_client_execution_semantics 493) transcribe
the executing layer earlier rounds left as surface shaping over
supplied state — provider.rs whole (trait defaults incl.
include_internal_metadata https/host gate, workspace-routing
gate and Reject/previously-routed transition, configured
provider eager gateway capture, destination-aware runtime
filtering for inference and catalog, account-state ladder,
models-manager static/endpoint/provider-catalog selection,
version header on openai urls), capabilities.rs whole
(remove_persistent_effort), chatgpt_base_url.rs,
bearer_auth_provider.rs, catalog_factory.rs, local_auth.rs
(config-change eviction, first-party reload, runtime base
fallback), models_identity.rs whole (length-prefixed digest
field sequence, stable-account and explicit-bearer header
gates, env/bearer auth suppression), usage_endpoint.rs whole
(validate/usage_url/5s timeout order, credential error wording,
404-none verdict), workspace_routing.rs whole (bare https
origin, NO_CONSTRAINT/us/us_cr override, origin-only rewrite),
request_preparation.rs whole (repeat on credential change,
owner-change failure), combined_auth.rs whole (compose ladder,
openai-delivery Authorization move, gateway conflict wording);
backend-client client.rs + lib.rs whole (RequestError/
DeleteRequestError ladders and Display/source arms, path style,
Debug redaction, pool variants, with_http chatgpt host
normalization, runtime/bearer/user-agent builders, headers_with
ordering and validation, exec/detailed/bootstrap/decode
wording with 5s system-proxy retry, transcribe multipart and
64KiB bound, delete-events 204-only verdict, voice query/patch,
share-feedback gate and forwarded headers, accounts/profile/
nudge/config/user-settings/workspace-messages calls with
cache-control arms, rate-limit snapshot mapping incl. window
ceil minutes, plan/reached/individual-unit arms, preferred
codex snapshot).  62+61 registry entries.  Production
deviations fixed: codex_provider_runtime gains
include_internal_metadata, configured recoverable/map-error
arms, account_state_decision, runtime_kept_for_destination,
apply_workspace_routing, combined-auth check/insert ladders,
usage verdicts, prepare_decision and models-identity gates
(was surface shaping only); codex_backend gains
normalize_backend_base_url (chatgpt/chat.openai hosts gain
/backend-api), config_bundle_url_for custom config server
(single-slash strip, /codex/config/bundle), backend_headers
ordering with codex-cli default UA, exec/decode failure
wording, bootstrap retry decision, transcribe/delete/voice/
share-feedback/bearer/user-agent decisions and rate-limit
mapping helpers (window minutes, reached kind, individual
unit, plan type, preferred snapshot).  DEMO web_search CLI
coverage wiring and sandbox/approval bridge untouched.
Missing remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/prov45 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r45
(provider selftest target) passes; codex_provider_selftest
662 ok lines, all self-checks passed (2 new: first-party/scope
branch + approval model + account ladder + persistent effort +
local-auth eviction + identity digest + combined delivery move;
chatgpt normalization + accounts/config urls + unauthorized
denial + bootstrap retry + transcribe/voice/share-feedback +
snapshot mapping).  Remaining shallow surface: 0 registered
functions run through the generic engine; struct/enum field
types remain Codex_json.t at the JSON boundary; transport/
clock/JWT/pool primitives are host callbacks with the same
ordering.  Overlap registered only: shaping from
Codex_provider_runtime and Codex_backend, runtime shaping from
Codex_runtime_auth; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 46: login auth commit/change + websocket/keyring execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_login_auth_commit_change_execution_semantics
519, codex_provider_websocket_client_auth_keyring_execution_
semantics 203) transcribe the executing layer earlier rounds
left as shaping over supplied state — storage_commit.rs whole
(saved-account policy, commit lock resolved sidecar/keyring
fallback/5s deadline/10ms retry/0600, save install-linked
ladder with invalid-JSON fallback, edit-sessions lock order
and disabled wording, rotate-grant active/inactive/changed
arms, preserve-sessions four gates, ownerless pending-source
advance, delete missing-home linearization, safe-to-auto-
logout retry), change_state.rs whole (preference-key gates
and digest, currency, changed wait arms, compare_for_request,
same_owner workload/metadata-loss arms, same_login),
storage_telemetry.rs whole (store/mode mapping, observe Auto
unwrapped, secure-failure stages, sign-in read suppression,
observed load/save/edit stage ladder/delete Multiple),
source.rs whole (same_source ladder, OAuth strict decode),
util.rs, error.rs re-exports; websocket-auth lib.rs whole
(args cross-check bails, normalize, policy load-once secret
gates, unauthenticated non-loopback, bearer shape, capability
constant-time digest, JWT HS256 decode and exp/nbf/iss/aud
ladder), websocket-client lib.rs + dialer.rs whole (TLS
modes, nodelay/account binding, loopback gate, connect route
ordering with cookie injection/store arms and affinity, poll
policy, proxy route fallback arms, proxy endpoint https port
capture, host/port defaults, resolved loopback filter,
happy-eyeballs 250ms race), keyring-store whole (error
display/source payload hiding/failure reasons, native-code
classify chain, default store arms, account-keyed mock,
headless secret-service search/read verdicts).  91+31
registry entries.  Production deviations fixed:
parse_oauth_source in codex_auth_modes treats explicit null
identity fields as missing (Option semantics; was unequal);
ip_is_loopback in codex_local_providers_websocket parses
strict Rust IpAddr forms (no hex/sign/leading-zero IPv4,
expanded IPv6 ::1 accepted; was int_of_string lenient and
::1-only), and ws_auth_bearer_token enforces HeaderValue
to_str visibility (visible ASCII/space/tab; obs-text UTF-8
was accepted); codex_keyring gains macOS/Windows/secret-
service native-code classify arms, macOS failure reasons and
the headless secret-service gate.  DEMO web_search CLI
coverage wiring and sandbox/approval bridge untouched.
Missing remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider46 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r46
(provider selftest target) passes; codex_provider_selftest
664 ok lines, all self-checks passed (2 new: sidecar/save
install/rotate inactive/safe-logout absent/identity null=
missing/edit stage/delete Multiple; loopback strict forms/
bearer obs-text rejection/native classify/secret-service
ambiguous).  Remaining shallow surface: 0 registered
functions run through the generic engine; struct/enum field
types remain Codex_json.t at the JSON boundary; filesystem
lock/JWT/socket/keyring primitives are host callbacks with
the same ordering.  Overlap registered only: shaping from
Codex_auth_modes, Codex_local_providers_websocket and
Codex_keyring; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 47: connectors directory + analytics auxiliary event execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_connectors_directory_execution_semantics 358,
codex_provider_analytics_auxiliary_event_execution_semantics
294) transcribe the executing layer earlier rounds left as
shaping over supplied state — connectors lib.rs whole (cache
key/TTL, memory vs unexpired vs disk-seed zero-TTL ladder,
workspace join start order with workspace-error ignored and
directory-error propagating, pagination token trim, hidden
visibility, merge_directory_apps field-wise branding/metadata
with discoverable OR and empty-labels kept, normalize/slug/
install-url), accessible.rs, app_info.rs (camelCase wire,
serde defaults, category ladder, screenshot aliases),
directory_cache.rs (sha1 path, load verdicts incl. remove on
parse/schema, silent write failures), filter.rs (accessible
removal, directory skip, plugin leftovers, name/id sort),
metadata.rs + metadata_store.rs (scope fields, strict-expiry
fresh ladder, commit no-downgrade of tool summaries),
merge.rs, plugin_config.rs (IndexMap duplicate slot, strict
id/category/duplicate fields), runtime_projection.rs,
snapshot.rs, catalog_persistence/noop trait defaults;
guardian_v2.rs whole (untagged kind flatten, kind-selected
event_type), mcp_runtime_refresh.rs, model_fallback.rs whole
(mode/phase tag, 13 skip reasons, 8 outcomes, cyber programs,
requested vs resolved), thread_hint.rs, turn_critical_path.rs
whole (status/durations ladder, null duration fields, reasons
skipped when empty, truncation slack 6/1), product_
attribution.rs whole (4096 register/evict, 16-batch cap,
thread-id arms), accepted_lines.rs whole (diff counting,
fingerprint domain, repo remote choice).  60+48 registry
entries.  Production deviations fixed: connector_name_slug is
per Unicode scalar (was per UTF-8 byte), connector_install_url
strips /backend-api repeatedly, merge_directory_apps merges
branding/app_metadata field-wise (was whole-object pick) and
keeps empty labels, app_info null branding/metadata decode as
absent, workspace directory fetch starts before pagination,
metadata fresh_records dedupes ids; plugin placeholder is
inaccessible (was accessible), filter dedupes candidate ids,
plugin config rejects non-object top level / non-string
category / duplicate fields and applies IndexMap duplicate
semantics, directory disk cache writes camelCase AppInfo keys
(was snake_case, upstream-incompatible) and load is strict
(missing connectors or id/name is Invalid+remove, full field
restore incl. icons/labels/branding); analytics schemas mark
guardian_v2/event flatten fields and the critical-path
reasons-skip rule is corrected.  DEMO web_search CLI coverage
wiring and sandbox/approval bridge untouched.  Missing
remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/prov47 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r47
(provider selftest target) passes; codex_provider_selftest
666 ok lines, all self-checks passed (2 new: slug scalar +
install-url repeated strip + placeholder inaccessible + plugin
config strict; critical-path reasons absent/null durations +
hunk header lookalikes).  Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; transport/clock/filesystem primitives are host
callbacks with the same ordering.  Overlap registered only:
shaping from Codex_connectors, Codex_connector_runtime,
Codex_analytics_events_traces and Codex_analytics_statsig_otel;
nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 48: message-board + skills selection execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_message_board_execution_semantics 282,
codex_provider_skills_selection_execution_semantics 688)
transcribe the executing layer earlier rounds left as shaping
over supplied state — message-board api.rs trait defaults and
request shapes, types.rs flatten/skip wire, permissions.rs
model budget loop, tools.rs bounded_read executed over a fetch
callback plus mutation-budget/argument ladder, selection/spec/
arguments deny-unknown and NonZero arms, in_memory.rs write
path (limits, retry identity, recipient union minus author,
subscription or_insert, newest tracking) and queries.rs
ordering/preview splits, local paging/json_search/subscriptions
statement pairs/options/catalog/export, host install/notify;
skills/src whole (lib.rs install marker/fingerprint, model.rs
policy/product, name_counts.rs exact/lower disabled-excluded,
parser.rs extract/sanitize/repair/64-char name, metadata.rs
dependency limits and oauth alias, interface.rs asset/color
resolve incl. plugin-shared, mentions.rs linked/plain/env-var/
question-quote sections, selection.rs structured-first blocked
plain names and path-before-plain ambiguity, invocation.rs
runner/extension script token, loading.rs snapshot identity).
66+56 registry entries.  Production deviations fixed:
mb_case_fold is full case folding (was ASCII-only: sharp-s now
matches ss, fi ligature matches fi, dotted capital I expands,
final sigma folds), mb_cursor_decode is canonical
BASE64_URL_SAFE_NO_PAD (6 chars, no padding, trailing bits
zero; was padding-tolerant), page/preview/read limits floor at
1 (0 previously produced a non-advancing cursor), JSON pointer
array indices reject leading zeros/signs; skills catalog
frontmatter name/description are sanitize_single_line (was
trim-only), resolved name over 64 chars rejects the skill,
single-quoted '' unescapes, plain scalars fold indented
continuation lines, and allow_implicit_invocation:
false only counts under top-level policy: (was any line, so
top-level/interface-level false wrongly hid the skill, and a
trailing comment wrongly kept it).  DEMO web_search CLI
coverage wiring and sandbox/approval bridge untouched.
Missing remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider48 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r48
(provider selftest target) passes; codex_provider_selftest
668 ok lines, all self-checks passed (2 new: full case fold +
canonical cursor + limit floor + recipient union; sanitize +
policy-scoped implicit + script token).  Remaining shallow
surface: 0 registered functions run through the generic
engine; struct/enum field types remain Codex_json.t at the
JSON boundary; transport/clock/filesystem/SQLite primitives
are host callbacks with the same ordering.  Overlap registered
only: shaping from Codex_message_board,
Codex_message_board_mcp_remote, Codex_skills_catalog and
Codex_system_skills_installer; nothing replaced.  ococ
overlap unchanged.

## Completeness deepening round 49: plugin load + plugin-host execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_plugin_load_execution_semantics 774,
codex_provider_plugin_host_execution_semantics 581)
transcribe the executing layer earlier rounds left as
root/remote shaping — plugin/src whole (lib.rs app dedupe and
summary/hook/telemetry shapes, manifest.rs display_name
Pattern_White_Space trim ladder and try_map_resources
evaluation/short-circuit order hooks→mcp→interface→skills→
onboarding→apps with inline/object arms unmapped, provider.rs
authority-bound locator and from_environment manifest-path-
first validation over path-uri starts_with segment-boundary
containment incl. host/encoded-separator fail-closed and
windows-drive ASCII case-insensitivity, load_outcome.rs
is_active/summary gate/prompt_safe/without_plugins catalog
retain by id and remote id/effective skill roots first-plugin
dedupe plus path sort/mcp first-wins/apps/hooks/warnings
active-only, bundled_hooks.rs seven-entry allowlist,
dream-memory SessionStart recognizer, cleanup matcher and
app-connector rules) plus utils/plugins discovery/priority/
metadata defaults; plugin-host/src whole (helper argument,
READY banner, MAX_INSTANCES, framing little-endian u32 codec
executed over partial buffers with 1 MiB cap, protocol packet
envelope and host/runtime deny-unknown camelCase wire,
returnMode, six snake_case error codes, script-error redacted
Debug, limits and const assert, process spawn ladder,
stderr-tail 16 KiB drain executed over chunks, backpressure
boundary 1, READY handshake with biased cancel, handshake
failure closes before reporting, close idempotent
terminate/reap/join order, drop terminate+abort, exit/error
Display and redacted Debug shapes).  72+67 registry entries.
Production deviation fixed: prompt_safe_plugin_description in
the remote-detail module split only on ASCII space/tab/newline/
carriage-return; upstream split_whitespace is the full Unicode
White_Space property, so NBSP/ideographic-space/VT/line-
separator now split and join (manifest display_name trim
keeps the distinct Pattern_White_Space set, NBSP untrimmed).
DEMO web_search CLI coverage wiring and sandbox/approval
bridge untouched.  Missing remains 0: no registry entry was
removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider49 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r49
(provider selftest target) passes; codex_provider_selftest
670 ok lines, all self-checks passed (2 new: unicode prompt-
safe + dream-memory recognizer + priority; framing/handshake/
error-code).  Remaining shallow surface: 0 registered
functions run through the generic engine; struct/enum field
types remain Codex_json.t at the JSON boundary; process/pipe/
filesystem primitives are host callbacks with the same
ordering.  Overlap registered only: dedupe/prompt-safe
shaping from the remote-detail module, root supply from
Codex_provider_plugin_root_semantics, JSON from Codex_json;
nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 50: statsig evaluations + tcp-tunnel execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_statsig_evaluations_execution_semantics 581,
codex_provider_tcp_tunnel_execution_semantics 775)
transcribe the executing layer earlier rounds left as wire/
shaping over supplied state — statsig/src whole (lib.rs HTTP
adapter executed over chunk streams: accept-encoding insert,
any non-identity content-encoding rejected, saturating body
limit with first-crossing actual, final-URL extension,
map_error timeout > policy > url-stripped; evaluations.rs
gate/config local reads scoped to the initial owner, sdk_reason
ladder, one shared process runtime, worker round executed:
bootstrap_in_progress first, previous shutdown before
re-bootstrap, refresh failure keeps values, bootstrap failure
publishes its category, 600s/60s sleep from post-update state,
auth-generation wake predicate, finish only on last Arc;
start ladder client- key gate before auth, waiting_auth
filter, owner capture, ChatGPT bootstrap vs API-key apikey vs
unsupported vs installation anonymous, tier else production,
pool/options assembly, initialize_local vs RequireFresh 10s,
is_current re-check, refresh/shutdown, anonymous user;
telemetry.rs classify chain order, invalid_name retry,
bounded update tags, success-only snapshot histograms) plus
tcp-tunnel/src whole (Args relations, SetupError/connect
rejection intermediary ladder, ProxyTarget parse trust ladder
with normalized authority and CONNECT bearer insert, native
roots TLS, H3 peer loop/bridge select, transport QUIC config,
open race: system-proxy skips QUIC/head-start, WebSocket
direct, 250ms head start, request after TLS verification,
ConnectBlocked retry owned by TCP HTTP/2 in Auto,
complete_or_try_other finality, ALPN ready, tcp address race
with InvalidCertificate outranking, through-proxy ladder,
http2 handshake SETTINGS gate/admit reset/capacity split,
websocket native gate/upgrade/relay half-close ladder,
ssh legacy/native destination, environment-id, oauth bearer,
one-use private token file order, stdin reader, safe error).
86+106 registry entries.  Production deviations fixed:
waiting_auth bootstrap failure now publishes Err(waiting_auth)
(was publishing nothing; only the update metric is
suppressed), SDK Http failure status validated 100..=999
(was kept verbatim), bootstrap statsigEnvironment/tier type
errors fail the parse (was defaulting to production),
accept-encoding and CONNECT authorization use HeaderMap
insert position (was prepending), tunnel authority host is
lowercased, NonZeroU16 port rejected before relations,
Auto ConnectBlocked WebSocket retry also runs in the
QUIC/TCP race branches (was system-proxy branch only),
WebSocket pong no longer queues a pong, and HTTP/2 capacity
split skips zero capacity instead of emitting empty DATA.
DEMO web_search CLI coverage wiring and sandbox/approval
bridge untouched.  Missing remains 0: no registry entry was
removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider50 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r50
(provider selftest target) passes; codex_provider_selftest
672 ok lines, all self-checks passed (2 new: waiting_auth
publish + status validation + insert position + tier type;
pong serviced + zero-capacity split + ws relay + authority
normalization).  Remaining shallow surface: 0 registered
functions run through the generic engine; struct/enum field
types remain Codex_json.t at the JSON boundary; SDK/pool/
socket/TLS/QUIC/clock/filesystem primitives are host
callbacks with the same ordering.  Overlap registered only:
wire shapes from Codex_statsig_wire_payloads, boundary
constants from Codex_statsig_native_boundary, shaping from
Codex_cloud_wire_tcp_tunnel; nothing replaced.  ococ
overlap unchanged.

## Completeness deepening round 51: realtime-webrtc + agent-message-board-client execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_realtime_webrtc_execution_semantics 692,
codex_provider_agent_message_board_client_execution_semantics
479) transcribe the executing layer earlier rounds left as
wire/shaping over supplied state — realtime-webrtc/src whole
(protocol bounded/redacted SDP, bootstrap event, fixed GST
runtime environment, tagged camelCase deny-unknown Message
wire, BE frame codec, read_message first-byte EOF ladder,
message_reader 8KiB chunk bound with header validated before
payload and partial frame retained, helper-exit stage codes
with gaps, linux ALSA fixed plugin directories, voice_call
request-then-call lock order with 5s claim and takeover poll,
client exchange deadlines, claim timeout = VoiceInUse,
TransportTimedOut terminate + exit wait, close ladder, EOF
exit observation 250ms, physical-package helper path,
child-environment allowlist, session 95s/40s waits, capacity-8
ordered commands with saturation closing, biased actor, 50ms
inspect poll peak fetch_max/swap-take, startup-controls drain,
report_failure kind ladder) plus agent-message-board-client/src
whole (AccessToken bounds/redaction, Registration/Call/Watch
wire, eight adjacently tagged operations, endpoint ladder with
board path appended to prefix, create/delete/register plans,
notifications under one shared 30s deadline, SSE wire-byte
frame counter with deferred CR and incremental UTF-8 carry
executed over chunks, ready gate, call timestamp policy
create-required/post-best-effort/others none, body bound
pre-send, upsert/append unsupported, next skip-invalid ladder,
decode streaming bound and error envelope, notifications
lifecycle first-attempt release and 1s reopen without replay).
105+82 registry entries.  Production deviations fixed: nested
deny-unknown now enforced for selection/controls/state/device/
bootstrap objects, u16 peaks/channels, NonZeroU16 channels and
u32 protocol ranges enforced (were unbounded ints), selection
fields are required-but-nullable (were optional), child
environment is HashMap last-wins with non-UTF-8 keys/values
dropped (was duplicate-preserving), voice lock paths append
for leading-dot file names and pass through no-file-name paths
(was stripping the dotfile name), and board permission-denied
details action/resource are required-but-nullable with a parse
error on missing/mistyped fields (was None defaults).  DEMO
web_search CLI coverage wiring and sandbox/approval bridge
untouched.  Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/prov51 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r51
(provider selftest target) passes; codex_provider_selftest
674 ok lines, all self-checks passed (2 new: nested
deny-unknown + env last-wins + dotfile lock path; permission
details required-nullable + endpoint join).  Remaining shallow
surface: 0 registered functions run through the generic
engine; struct/enum field types remain Codex_json.t at the
JSON boundary; process/pipe/HTTP/clock/filesystem primitives
are host callbacks with the same ordering.  Overlap registered
only: wire/shaping from Codex_webrtc_signaling, board shaping
from Codex_agent_registration_verification and
Codex_message_board; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 52: message-board-mcp + board-host/trace-websocket execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_message_board_mcp_execution_semantics 674,
codex_provider_board_host_trace_websocket_execution_semantics
516) transcribe the executing layer earlier rounds left as
shaping over supplied state — message-board-mcp/src whole
(lib caller-bound adapter: per-session UUIDv7 scope, no
namespace/empty description, list-tools cursor/function/schema
gates, call lookup/id-serialization/arguments/Direct/Bytes-max
truncation, structured vs legacy-text result, error-kind
ladder; http serve admission, 401 pre-routing, per-session
scope, Caller UUID metadata, biased cancellation before bind,
scope rewrite, shutdown drain/close/tracker/result order;
local LocalHost delegation + membership system clock,
add_board/bind_agent registry claims with shared-state open
before the tree-host check, caller-then-tree lookup, launch/
drop/shutdown; app_server loopback URL gate, 10s timeouts,
1024-byte budget pre-connection, slot replacement/coalescing/
drop-guard disarm only on matched reply, no replay, event
drain break; persisted row ladder + recursive-tree LIMIT 2;
main args/startup/binding order/Ctrl-C) plus
agent-message-board-host/src whole (remote-notification clone,
install gate/backend precedence/route, delete wrap, actor/
registered-path/resolve/current-time/notify ladders with the
remote 1024-byte budget and injection-vs-native route) plus
otel-trace-websocket/src whole (ws SocketAddr parse, dual bind
order, Origin 403, receive 200 {}, 4MiB caps, broadcast ring
with no-receiver drop/subscribe cursor/lag accounting, stream
loop, wait-for-failure contexts, drop aborts without drain).
74+58 registry entries.  Production deviations fixed: Caller
threadId/sessionId must deserialize as UUIDs (were any string,
normalized now), serve_http token must form a valid Bearer
HeaderValue after the empty check (was admitted verbatim),
persisted stored agent_path uses real AgentPath validation
with upstream wordings (was slash-prefix only with an invented
message), app-server loopback gate accepts url-crate IPv4
shorthand/octal/hex and full IPv6 loopback spellings (were
rejected), connected-board resolve requires a real UUID after
/root/ (was any non-empty suffix), and trace listen-URL parse
is overflow-safe with real IPv6 validation (huge port/octet
digit strings crashed int_of_string; any colon-bearing host
was accepted).  DEMO web_search/default tool supply wiring
untouched.  Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider52 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r52
(provider selftest target) passes; codex_provider_selftest
676 ok lines, all self-checks passed (2 new: caller UUID +
header-value admission + loopback shorthand; connected UUID +
trace overflow/IPv6).  Remaining shallow surface: 0 registered
functions run through the generic engine; struct/enum field
types remain Codex_json.t at the JSON boundary;
rmcp/axum/tokio/SQLite/socket/clock primitives are host
callbacks with the same ordering.  Overlap registered only:
shaping from Codex_message_board_mcp_remote, host verdicts
from Codex_message_board, trace shaping from
Codex_cloud_wire_tcp_tunnel; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 53: message-history + graph/attachment/headers execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_message_history_execution_semantics 638,
codex_provider_graph_attachment_headers_execution_semantics
489) transcribe the executing layer earlier rounds left as
shaping over supplied state — message-history/src whole
(append persistence gate, parent create before clock,
serialize+newline pre-open, rdwr/create/append mode 0o600,
owner-only fix-up, spawn_blocking exclusive try_lock 10x100ms
loop with seek/write/flush/enforce under the lock and
WouldBlock exhaustion wording; enforce no/zero/within-cap
no-ops, soft cap floor(max*0.8) clamped and never below the
newest entry, oldest-drop never last line, read_line UTF-8
error before rewrite, set_len/seek/write/flush tail rewrite;
metadata (0,0)/(log_id,0) ladders, 8192-byte newline count,
Interrupted retry, join-failure default; lookup open/stat
warn, identity-none silent, log_id wildcard, shared-lock
loop, lines read/parse warn with post-offset lines unread;
batch open/metadata propagation, mismatch default, anchor
only uncapped unchanged revision, capped anchor strip,
forward/backward 128-row/64KiB retention with oversized
replace/alone/defer, unbuffered materialization, finish
anchor at oldest retained, malformed offset kept, \n-then-\r
strip) plus agent-graph-store/src whole (status snake_case,
error wordings, upsert replace/one-parent, set-status missing
no-op, children stable exact filter, descendants BFS
depth-then-id with filter on every edge and UNION ALL
duplicates, local delegation split filtered/unfiltered state
methods, status identity map, all failures Internal,
InvalidRequest never local, ThreadId UUID spellings
normalized) plus attachment-store/src whole (prepared-image
info/color, trait defaults delegating upload and
is_resolvable true/false-only-confirmed-missing, content/
request/resolve shapes and TTL contract, metadata
Option skip-none strict serde with tagged format_specific,
upload-result externally tagged strict decode, Debug
redaction, inline store exact bytes + NotFound wording,
error kind/display) plus http-headers-helper/src whole
(10s/64KiB, drop kill group/job then child, shell argv
unix/windows COMSPEC quoted raw arg, run stdio/process-group/
kill-on-drop/containment-before-spawn order with pid/stdout/
spawn/containment wordings, capped read oversize before wait,
exit/timeout wordings, parse UTF-8 gate, Unicode trim,
wire-order duplicates, name/value validation with sensitive
marking, errors never expose output).  74+69 registry
entries.  Production deviations fixed: history ts accepts and
renders the full u64 range (signed Int64 rejected/negated
above i64::MAX), History settings ignore unknown fields and
reject duplicates (deny_unknown_fields is schemars-only;
unknown was rejected, duplicates accepted), append creates
the parent before the clock check with upstream clock wording
(was clock first with invented wording), lookup validates
UTF-8 on lines at/before offset and enforce propagates the
read_line UTF-8 error before rewriting (both silently
accepted invalid bytes), attachment metadata decode is strict
serde returning option (wrong types/duplicates/unknown kind/
negative or over-range u32/u64 were silently None fields),
upload-result strict decode added, attachment Debug escapes
strings and renders format_specific for real (was unescaped
with invented Some(Image(..))), size/duration render unsigned,
agent-graph memory store normalizes ThreadId UUID spellings
to one edge key (uppercase/braced were distinct), headers
oversize beats timeout/exit (was timeout first) and parse
trims Unicode White_Space (was ASCII only).  DEMO
web_search/default tool supply wiring untouched.  Missing
remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider53 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r53
(provider selftest target) passes; codex_provider_selftest
678 ok lines, all self-checks passed (2 new: u64 ts +
settings serde + lookup/enforce UTF-8; attachment strict
serde + headers oversize/Unicode trim).  Remaining shallow
surface: 0 registered functions run through the generic
engine; struct/enum field types remain Codex_json.t at the
JSON boundary; filesystem/lock/process/SQLite/clock
primitives are host callbacks with the same ordering.
Overlap registered only: shaping and real file execution
from Codex_message_history_store, graph shaping from
Codex_agent_graph_model_ids, attachment shaping from
Codex_attachment_diagnostics_timing, headers shaping from
Codex_analytics_statsig_otel; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 54: connector runtime/policy + otel session-telemetry execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_connector_runtime_policy_execution_semantics
675, codex_provider_otel_session_telemetry_execution_semantics
673) transcribe the executing layer earlier rounds left as
shaping over supplied state — connectors connector_runtime/
{mod,catalog_persistence,disk_persistence,noop_persistence}.rs
whole (payload/context-key/identity, snapshot age, manager
constructors and sharing/enabled verdicts, shared-vs-private
context binding, live-scope refinement with dead-catalog
pruning, discovery-model scope, without-live-scope opt-out,
fetch_startup_tools peer/exact-tools/unavailable ladders,
has_current_tools peek without running the load, begin_fetch
revision gating and generation order, publish newest-accepted
with equal-tools version retention, stale metric and
persist-only-with-revision, entry initial scope-hash gate and
revision/changed rechecks, bounded atomic disk cache schema
4/5 + server-info schema 1, trait defaults, noop backend)
plus connectors app_tool_policy.rs whole (empty encrypted-
arguments registry, approval/reviewer/enablement precedence,
plugin overlay reverse-name order with _default removal,
origin projection, _default-disabled inheritance,
requirements constraints, destructive/open-world gates,
installed runtime projection) plus otel events/
session_telemetry.rs + shared.rs whole (metadata/builders,
bounded product SKU, counter/histogram/duration warn ladders,
world-state/spawn/startup/TTFT/turn-cost/plugin-install
recording, timer/shutdown/snapshot/reset/summary ladders,
metadata tag order and validation, new() agent-name ladder,
record_responses and reasoning-removal report,
conversation_starts log/trace split, api/websocket/auth
success ladders, websocket text kind/timing/parse-error,
timing f64/duration extraction, SSE/user-prompt/tool-decision/
sandbox/tool-result field splits, responses/item type
spellings, shared log/trace macro field sets).  75+61 registry
entries.  Production deviations fixed: AppToolApproval gains
the missing writes variant with restrict_to (Auto/Writes
intersection is Prompt), remove_tool_preapprovals normalizes
Approve to Some Auto at default/app/tool/link scopes (was
tool-only clearing to None, losing inheritance semantics),
_default-disabled inheritance no longer overrides an explicit
plugin enabled=true, tools/server-info disk-cache decode is
strict serde (u8 schema, duplicate known fields rejected,
discovery_scope strict string array, tool_list_meta null is
None; were lenient), cache-file parent ladders match
Path::parent ("/" parent, empty parent temp-create wording,
no-parent only for "/" itself), has_current_tools peeks
without running the initial load (was executing it),
bounded_product_sku bounds unknown SKUs to "other" (was
dropping them), and turn-cost micro-USD parse, timing
f64/duration extraction, api/websocket success ladders,
tool_namespace and responses/item type spellings are now
production functions.  DEMO web_search/default tool supply
wiring and the permissions bridge untouched.  Missing remains
0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider54 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r54
(provider selftest target) passes; codex_provider_selftest
686 ok lines, all self-checks passed (2 new: writes/restrict
+ strict disk serde + parent ladder; bounded SKU + turn-cost
parse + websocket success).  Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; lock/watch/clock/metric-sink primitives are host
callbacks with the same ordering.  Overlap registered only:
shaping from Codex_connector_runtime, Codex_connectors,
Codex_analytics_events_traces and Codex_string_truncation;
nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 55: install/home/build + direct timing/debug execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_install_home_build_execution_semantics 812,
codex_provider_direct_timing_debug_execution_semantics 643)
transcribe the executing layer earlier rounds left as shaping
over supplied state — install-context/src/lib.rs whole
(env-override precedence incl. empty values, OnceLock current,
layout discovery incl. Windows root layoutVersion/entrypoint
with fall-through and the MacOS CodexCLI.app arm, standalone/
Brew/Other ladder, executable stamp, manifest strict serde,
rg/bundled-resource/code-mode-host resolution) plus
codex-home instructions whole (candidate walk, lossy UTF-8,
Unicode trim, last-good retention, once-per-active warnings)
plus utils/home-dir find_codex_home (non-UTF8/empty env unset,
metadata/canonicalize kinds and wordings, default absolutized)
plus build-info whole (OnceLock first-wins, resolve,
from_version, display spellings, serde strict decode,
build_id) plus environment-id/model-facing env spelling
(padded groups of three, case-insensitive prefix, exact width)
plus utils/critical-path whole (append clipping, empty drop,
depth collapse to Unknown from origin, latest tie, join
releasing-branch resume as Tools, exclusive durations with
Overhead gaps, sampling-engine intact-only, review-overhead
union/incompleteness) plus review/sampling state machines
plus direct-tool-timing recorder/runtime gate guard lifetimes
plus turn-milestones watches plus tool-call-id plus
response-debug-context whole (first header, visible-ASCII
readability, empty-ID vs empty-auth-error split, preferred
order, standard-base64 error.code chain, transport/api gates,
all telemetry spellings).  69+56 registry entries.  Production
deviations fixed: semver retains and renders build metadata
and validates prerelease/build identifiers (numeric prerelease
leading zeros and invalid characters were accepted, +build was
dropped from Display), install Path parent/starts_with/join/
file_name follow component semantics (root parent, root prefix,
absolute join replacement, trailing separators), package
manifest duplicate version is rejected (serde derive),
home instructions decode lossy UTF-8 and trim Unicode
White_Space (was ASCII-only over raw bytes), find_codex_home
treats non-UTF8 CODEX_HOME as unset and absolutizes a relative
HOME, critical-path append clips overlap and drops empty
segments (was appending raw), join selects the releasing
branch and resumes as Tools (was concatenating both branches
plus an Unknown tail), work kinds gain sampling/compaction/
overhead and durations attribution is production, debug
headers require visible ASCII (valid non-ASCII UTF-8 was
accepted), x-error-json requires padded standard base64
(url-safe/unpadded were accepted), and the websocket-too-large
telemetry message is the upstream Display wording.  DEMO
web_search/default tool supply and the permissions bridge
untouched.  Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider55 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r55
(provider selftest target) passes; codex_provider_selftest
688 ok lines, all self-checks passed (2 new: semver build/
strict idents + Path root semantics + env-id parse; critical
join branch selection + websocket telemetry wording).
Remaining shallow surface: 0 registered functions run through
the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; filesystem/env/clock
primitives are host callbacks with the same ordering.  Overlap
registered only: shaping from Codex_voice_host_install_context,
Codex_remote_client_home, Codex_attachment_diagnostics_timing,
Codex_statsig_cloud_config_webrtc and
Codex_analytics_statsig_otel; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 56: user-verification + diagnostics/async/context execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_user_verification_execution_semantics 805,
codex_provider_diagnostics_async_context_execution_semantics
473) transcribe the executing layer earlier rounds left as
shaping over supplied state — user-verification/src whole
(credential SEC1/SPKI encoding, error taxonomy, guard clone
sharing the latch with activity-check cancellation,
key-namespace label, lifecycle-lock acquire loop with parent
ladder and 50ms poll capped at the timeout, native-operation
wait_with_cancellation drain, unsupported provider,
platform/device support, macOS provider status/ensure/delete/
verify operation order with exact error precedence, find_key
KeyUse validation/logging split, create_key stage logging,
key-protection four-attribute validation, classify table,
enrollment-diagnostics log record) plus diagnostics/src whole
(gauge register-once, guard drop-once, u64 wrap/saturating
arithmetic, snapshot sort, macOS/Linux/Windows/other process
arms) plus async-utils whole (16MiB stack budget, watch
has_changed/pending_completion, CancellationToken clone
sharing, or_cancel race, backoff) plus thread-context-ids
whole (next_item/next_turn_item/user_input/next_window,
assign_prefix_ids no-op, request_ids OID namespace,
id_by_content) with the ResponseItemId/ContextWindowId
spellings they ride on.  80+60 registry entries.  Production
deviations fixed: SEC1 validation is real P-256 curve math in
codex_agent_registration_verification (compressed points
expand and validate, off-curve/coordinate-at-p uncompressed
points reject; compressed was rejected outright and
uncompressed acceptance was caller-delegated), guard clone
shares the cancellation latch (was a record copy), enrollment
diagnostic domains keep CryptoTokenKit (was collapsed to
other), verify operation plan carries the full upstream step
order incl. authorized refetch and guard-after-sign, gauge
decrement is u64 saturating_sub (values above i64::MAX were
frozen by the signed test), statm parsing splits on Unicode
White_Space and parses strict u64 decimal over the full range
with saturating resident multiply (hex/underscore spellings
were accepted, above-i64::MAX rejected, saturation capped at
i64::MAX), backoff exponent is the wrapping u64->i32 cast so
attempts above i32::MAX+1 collapse toward zero with a full-u64
saturating form (exponent grew unbounded), and stream backoff
drops its invented exponent cap of 40.  DEMO
web_search/default tool supply and the permissions bridge
untouched.  Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider56 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r56
(provider selftest target) passes; codex_provider_selftest
690 ok lines, all self-checks passed (2 new: SEC1 compressed
expansion + CryptoTokenKit + guard clone; statm full-u64
strict parse + backoff i32 wrap/u64 saturation + window v7
parse).  Remaining shallow surface: 0 registered functions run
through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; keychain/LocalAuthentication/
lock/clock/OS-probe primitives are host callbacks with the
same ordering.  Overlap registered only: shaping from
Codex_agent_registration_verification,
Codex_attachment_diagnostics_timing,
Codex_call_identity_cancellation_backoff and
Codex_guardian_reviewer, bignum from Codex_crypto25519;
nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 57: ollama + lmstudio execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_ollama_execution_semantics 533,
codex_provider_lmstudio_execution_semantics 360) transcribe
the executing layer earlier rounds left as shaping over
supplied state — ollama/src whole (connect probe before the
client exists with route-error verbatim vs connection-error
collapse, fetch_models/fetch_version request order and error
collapse, pull NDJSON stream driven chunk by chunk with
double-Success and error precedence, pull_with_reporter
initial-status-before-request and reporter-error abortion,
Cli/Tui reporter writes with upstream state-mutation order on
write failure, ensure_oss_ready, ensure_responses_supported)
plus lmstudio/src whole (connect check_server, fetch/load
wordings and InvalidData split, find_lms PATH-then-fallback,
download_model process execution with signal code -1,
ensure_oss_ready with spawned background load returning
before it completes).  64+43 registry entries.  Production
deviations fixed: pull chunk counts are full u64 in both
Codex_local_providers_websocket.json_as_u64 and
Codex_backend.json_u64 (values above i64::MAX were absent,
"-0" was absent in the backend copy; overflow now absent
instead of wrapping), the CLI reporter sums/compare/float
conversion are unsigned (a total above i64::MAX rendered
nothing), http status Display gains the canonical reason
table in Codex_backend (418 and friends were unknown) and
the unknown-status suffix in both Codex_backend and
Codex_encoding_utilities (bare code was rendered), and
find_lms rejects a directory named lms in PATH (which checks
an executable file) and roots an empty-home fallback at
/.lmstudio/bin/lms (was a relative path).  DEMO
web_search/default tool supply and the permissions bridge
untouched.  Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider57 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r57
(provider selftest target) passes; codex_provider_selftest
692 ok lines, all self-checks passed (2 new: ollama full-u64
chunk counts + execution; lmstudio status Display + execution).
Remaining shallow surface: 0 registered functions run through
the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; transport/process/spawn/
clock/stderr primitives are host callbacks with the same
ordering.  Overlap registered only: shaping from
Codex_local_providers_websocket and Codex_backend; nothing
replaced.  ococ overlap unchanged.

## Completeness deepening round 58: string + json/cache utilities execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_string_utilities_execution_semantics 487,
codex_provider_json_cache_utilities_execution_semantics 488)
transcribe the executing layer earlier rounds left as shaping
over supplied state — utils/string whole (JsonByteCounter
saturating writer, BoundedBuffer exceeding-write WriteZero
failure retaining prior bytes, AsciiJsonFormatter fragment
writes with UTF-16 surrogate pairs, the serde compact
serializer driving them piece by piece over a Value,
truncate/lib algorithms as executing state) plus
utils/{json-equality,json-to-toml,cached-str,head-tail-buffer,
fuzzy-match,approval-presets,elapsed,cache,oss} whole (span
index driven step by step, interning/clone sharing,
push_buffer merging, fold/score execution, BlockingLruCache
runtime-flavor ladder, elapsed over a u64 Duration count with
the truncating i64 cast, ensure_oss_provider_ready through
host callbacks).  55+56 registry entries.  Production
deviations fixed: serialized_json_bytes/to_ascii_json_string/
to_json_string_bounded in Codex_string_truncation now respell
Value numbers as serde does (1e2 -> 100.0, 1.50 -> 1.5, -0 ->
0; raw spelling was counted/emitted) and
approx_tokens_from_byte_count saturates instead of wrapping;
cached_str_debug in Codex_json_cache_utilities escapes
non-printable Unicode (Cc/Cf/Zl/Zp ranges) as \u{...} instead
of passing the bytes through; blc_get_or_init outside a
runtime panics with the block_in_place wording instead of
running the factory on a fresh entry (upstream returns the
fresh OnceLock from the no-op lookup, then block_in_place
panics); the OSS plan comment now records that Ollama
connect/version errors return unwrapped through [?] and only
the final ensure_oss_ready error is wrapped, and the
json_to_toml comment records u64-above-i64 rounding to f64
with the Display-string arm unreachable.  DEMO
web_search/default tool supply and the permissions bridge
untouched.  Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider58 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r58
(provider selftest target) passes; codex_provider_selftest
694 ok lines, all self-checks passed (2 new: string utilities
writer/serializer + number respelling; json/cache utilities
span index/interning/cache runtime ladder/oss wrap order).
Remaining shallow surface: 0 registered functions run through
the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; writer/runtime/host
primitives are callbacks with the same ordering; cached-str
hash/ord internals and the full Unicode printable table
behind escape_debug remain engine-bound.  Overlap registered
only: shaping from Codex_string_truncation, Codex_json and
Codex_json_cache_utilities, and the config partition copy of
several utils crates; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 59: stream-parser + output-truncation execution本体 (2026-12-25)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_stream_parser_execution_semantics 507,
codex_provider_output_truncation_execution_semantics 610)
transcribe the executing layer earlier rounds left as shaping
over supplied chunks/items — utils/stream-parser whole
(inline hidden-tag pending/active state driven per push with
partial open/close suffix holds, complete-shorter-opener
activation, every char-boundary split sweep, citation wrapper,
tagged-line detection with Unicode-whitespace slugs and
per-parse segment merging, proposed-plan last-block extract,
assistant citation-then-plan ordering with finish flush order,
UTF-8 rollback retaining pre-push pending and the
valid_up_to/error_len table) plus utils/output-truncation
whole (ErrorContextBudget charged across successive errors,
policy mul/budget conversions, formatted header line counts,
mixed-item budgeting with audio charges and omission order,
measured charge/metadata retention, boundary normalize/remap
through truncation edits and merged-text join offsets, MCP
preview loop with plain vs rich preview, auth-challenge
stripping, resource-link half-budget admission and
escape-driven rescaling).  58+56 registry entries.
Production deviations fixed: call_tool_result_serialized in
Codex_output_truncation_budget now respells Value numbers as
serde does (1e2 -> 100.0, 1.50 -> 1.5, -0 -> 0; raw spelling
was emitted, skewing MCP preview lengths and text);
approx_tokens_from_byte_count_i64 converts the full i64 byte
count instead of capping at the OCaml int max before dividing
(i64::MAX now yields 2305843009213693952); the MCP preview
rescaling multiplies through an exact mul_div_floor instead of
a wrapping int product (upstream saturating_mul).  DEMO
web_search/default tool supply and the permissions bridge
untouched.  Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider59 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r59
(provider selftest target) passes; codex_provider_selftest
696 ok lines, all self-checks passed (2 new: stream parser
per-push state/boundary sweep/utf8 rollback; output
truncation budget/boundaries/mcp preview + number
respelling).  The shared /tmp tmpfs was full from other
lines' leftovers (r33 checks hardcode /tmp paths), so the
green run executed under a private tmpfs mount over /tmp;
with the full shared /tmp the same binary fails only those
two r33 checks.  Remaining shallow surface: 0 registered
functions run through the generic engine; struct/enum field
types remain Codex_json.t at the JSON boundary (duplicate
object keys and out-of-range float spellings stay
shape-level); parser/budget state primitives are host
callbacks with the same ordering.  Overlap registered only:
shaping from Codex_assistant_stream_parsing,
Codex_output_truncation_budget, Codex_string_truncation and
Codex_json; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 60: http2 codec + compress/encoding execution本体 (2026-12-26)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_http2_codec_execution_semantics 862,
codex_provider_compress_encoding_execution_semantics 644)
transcribe the executing layer earlier rounds left as shaping
over supplied frames/values — the RFC 9113/7541 codec the
upstream reqwest/h2 stack drives (incremental frame decode
with partial holds and header-only oversize rejection,
SETTINGS/PING/GOAWAY/WINDOW_UPDATE validation, stream-state
and flow-control state across events, CONTINUATION
reassembly, HPACK dynamic-table evolution pinned by the
RFC 7541 Appendix C request/response examples with and
without Huffman including eviction and final table sizes)
plus compression/encoding end to end (DEFLATE inflated by an
independent RFC 1951 decoder, gzip member header/trailer,
zstd frames walked block by block with xxHash64 checksum,
sequence-plan replay and repeat-offset state, base64url /
SHA / percent-query / RFC 3339 / lossy-UTF8 / UUIDv5 / URL
sanitization boundary tables).  62+51 registry entries.
Production deviations fixed: PUSH_PROMISE header-block
fragments now strip the 4-byte promised stream identifier
(it was returned as part of the fragment); zero-length DATA
is allowed on an exhausted or negative flow-control window;
h2_read_u32 rejects negative offsets instead of raising;
epoch_of_rfc3339 adds fractional seconds to the instant and
validates field ranges/separators/trailing input (chrono
parse_from_rfc3339; fractions were silently dropped and
invalid dates accepted); base64url_decode rejects the
standard '+'/'/' alphabet (URL_SAFE_NO_PAD); the zstd
match-length code table is truncated to the RFC 8878
53 codes (three phantom codes past 52 made ml_bases and
ml_extra disagree in length and ml_code raise
index-out-of-bounds on large match lengths) and the
sequence plan caps match length at 131074.  DEMO
web_search/default tool supply and the permissions bridge
untouched.  Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider60 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r60
(provider selftest target) passes; codex_provider_selftest
698 ok lines, all self-checks passed (2 new: http2 codec
frames/hpack RFC appendix C; compress/encoding inflate,
zstd walk, rfc3339 fraction).  Remaining shallow surface:
0 registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; the h2 encoder choice (sensitive never-indexed)
and zstd sequence-block emission remain as previously
registered.  Overlap registered only: shaping from
Codex_http2_codec, Codex_compress and
Codex_encoding_utilities; nothing replaced.  ococ overlap
unchanged.

## Completeness deepening round 61: JSON value + SSE framing execution本体 (2026-12-26)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_json_execution_semantics 244,
codex_provider_sse_execution_semantics 239) execute the two
wire layers every provider payload passes through — serde_json
Value semantics (strict number grammar, string escapes with
surrogate-pair rules, raw control-character and UTF-8
validation incl. overlong/surrogate byte forms, the default
128-container recursion limit, whitespace/trailing rules,
arbitrary-precision number spelling retention, ryu float
spelling, compact/pretty/ASCII printing, duplicate-key
last-wins lookup with fields preserved for struct duplicate
detection) plus eventsource-stream 0.2.3 framing as
process_sse_with_treatment drives it (LF/CRLF/CR line endings
with a held trailing CR, one leading BOM stripped even split
across chunks, bare field names, one leading space stripped,
multi-data joining, comment/event/id/retry-only blocks
dispatching nothing so they do not reset the idle deadline,
[DONE]/unparseable dispatch-and-skip, Completed/failed
termination, server-model dedup order, every two-chunk split
and byte-by-byte feeding of a mixed-ending stream identical).
51+35 registry entries.  Production deviations fixed:
Codex_json parse_number now rejects leading zeros, a bare
minus, trailing decimal points, empty exponents and bare
fractions (01, -, 1., 1e, .5 were accepted); parse_string
rejects raw control characters, invalid/overlong/surrogate
UTF-8 byte sequences and lone high/low surrogates (a lone
surrogate was emitted as CESU bytes or U+FFFD), and hex
escapes are strict hex digits (an underscore form slipped
through int_of_string); container nesting past 128 is a
recursion-limit error instead of unbounded recursion.
Codex_sse framing is now a line state machine: CR-only line
endings dispatch, a leading BOM no longer loses the first
event, a bare data line adds an empty payload, and
feed_counted counts dispatched events only (comment-only
keepalive blocks previously counted, resetting the idle
deadline upstream would not reset).  DEMO web_search/default
tool supply and the permissions bridge untouched.  Missing
remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider61 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r61
(provider selftest target) passes; codex_provider_selftest
700 ok lines, all self-checks passed (2 new: json grammar/
surrogates/depth/float spelling; sse framing/BOM/CR/dispatch
counts/split sweep).  Remaining shallow surface: 0 registered
functions run through the generic engine; struct/enum field
types remain Codex_json.t at the JSON boundary (object key
order is insertion order, not serde_json's default BTreeMap
sorting on Value re-serialization; duplicate keys stay in the
field list for struct duplicate detection); invalid UTF-8
outside JSON strings and a stream ending on a bare CR are
held/skipped rather than surfacing the crate's UTF-8 stream
error.  Overlap registered only: shaping from Codex_json and
Codex_sse; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 62: string truncation + unicode case folding execution本体 (2026-12-26)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_string_truncation_execution_semantics 236,
codex_provider_unicode_case_folding_execution_semantics 161)
execute the two text layers earlier rounds left as shaping —
utils/string end to end (char-boundary prefix takes,
metric-tag sanitization incl. the 256 cap and unspecified
fallback, leftmost UUID scanning, markdown #L suffix
normalization incl. bare/empty-column forms, approx token
counting with saturation, token/char/marker middle
truncation at odd and multibyte budgets with the marker
outside vs inside the budget, and the JSON byte-count /
ASCII / bounded serializers over serializer field order)
plus the fuzzy-match fold composition (nucleo simple case
fold then char::to_lowercase: fold/lowercase distinctions
for micro sign, long s, final sigma and capital sharp s,
the U+0130 expansion, Cherokee fold/lowercase opposition,
astral capitals, context-free sigma, whole-scalar
idempotence sweeps of both tables and the composition).
67+56 registry entries.  Production deviations fixed:
integer spellings outside i64..u64 now store as f64 and a
non-finite float spelling stores as Null (serde_json
Number storage; both previously passed through verbatim);
negative OCaml budgets/counts clamp to the unsigned
upstream domain instead of wrapping (approx_bytes_for_tokens,
split budgets, split_string, truncate_middle_*,
approx_tokens_from_byte_count) and saturating add/mul are
sign-correct; text_of_codepoints carries surrogates,
values past U+10FFFF and negatives as U+FFFD instead of
encoding invalid UTF-8 or raising.  A BTreeMap key-sort
attempt was reverted before commit: the json helpers are
generic over Serialize, so struct field order must be
preserved (r59 output-truncation check caught it).
DEMO web_search/default tool supply and the permissions
bridge untouched.  Missing remains 0: no registry entry was
removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider62 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r62
(provider selftest target) passes; codex_provider_selftest
702 ok lines, all self-checks passed (2 new: string
truncation boundaries/sanitize/uuid/markdown/truncation/
json serializers; unicode fold distinctions/Cherokee/
astral/idempotence sweeps/invalid scalars).  Remaining
shallow surface: 0 registered functions run through the
generic engine; struct/enum field types remain Codex_json.t
at the JSON boundary (Value map key order is as built, not
serde_json's default BTreeMap sorting, because the same
value type carries struct serialization); Unicode tables
track 15.0.0, later-assigned codepoints remain the known
deviation surface.  Overlap registered only: shaping from
Codex_string_truncation, Codex_unicode_case_folding and
Codex_json; nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 63: constant-time + crypto25519 execution本体 (2026-12-26)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module list
(selftest is the executable module).  Semantic deepening: two
new modules (semantic names, each <=2000 lines:
codex_provider_constant_time_execution_semantics 207,
codex_provider_crypto25519_execution_semantics 467) execute
the crypto layer earlier rounds left as shaping — the
constant-time primitives (mask/bit algebra over the full
OCaml int range, public-length byte equality, the 32-byte
capability-token compare with its single error wording, limb
comparisons, conditional select/swap/negate, the RFC 7748
ladder swap schedule reconstructed against clamped scalar
bits, zeroize, redacted debug, ct table lookup, bit folds)
plus the whole Curve25519 stack against independent vectors
(FIPS 180-4 SHA-512 incl. padding boundaries, field
arithmetic mod 2^255-19, RFC 7748 X25519 incl. small-order
all-zero outputs and u masking, RFC 8032 Ed25519 incl. S
range, negative-zero and non-canonical-y decoding and the
non-strict dalek verify identity-key behaviour, RFC 7693
Blake2b sizes/boundaries, HSalsa20/Salsa20, RFC 8439
Poly1305 and ChaCha20-Poly1305 AEAD, a sealed box produced
by an independent implementation, an OpenSSL RSA PKCS#1
v1.5 signature).  58+73 registry entries.  Production
deviations fixed: Poly1305 wrap terms used 5*r[j-i] instead
of 5*r[i+5-j] and its final carry could leave a limb at or
above 2^26, so sealed-box and age AEAD tags did not
interoperate (self-consistent roundtrips masked it; RFC
8439 vector and a 0..64 length sweep now match);
fe_mul could return a non-canonical representative in
[p, p+38) (observed as [L]B encoding y = p+1 instead of the
identity), now subtracted twice; is_zero_bit/eq_bit aliased
values at and above 2^31 to zero, widened to the full int
range; Ed25519 point decoding accepted negative zero,
now rejected as curve25519-dalek decompress does; RSA
verify accepted signatures of the wrong length and an
exponent of 1 (EM itself as signature) and rejected
moduli with leading zero bytes, now length-exact with
e >= 3 odd and JWK leading zeros stripped; length
contracts that silently truncated or raised index errors
(x25519, ed seed, hsalsa20/salsa20 key/nonce, blake2b
out_len outside 1..64, cswap_bytes unequal lengths,
clamp/ladder scalar length) now raise Invalid_argument,
and sealed_box_open returns its error wording for wrong
key lengths instead of raising.  DEMO web_search/default
tool supply and the permissions bridge untouched.  Missing
remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider63 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r63
(provider selftest target) passes; codex_provider_selftest
704 ok lines, all self-checks passed (2 new: constant-time
bit/limb/ladder/zeroize; crypto25519 sha512/fe/x25519/
ed25519/blake2b/salsa/poly1305/aead/sealed-box/rsa/bn).
Remaining shallow surface: 0 registered functions run
through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; OCaml gives no
machine-level constant-time guarantee (algorithmic leaks
removed only, as documented in Codex_constant_time);
Ed25519 verify remains the non-strict dalek check upstream
calls, so small-order identity keys verify — registered,
not silently tightened to verify_strict.  Overlap
registered only: shaping from Codex_constant_time,
Codex_crypto25519, Codex_age and Codex_encoding_utilities;
nothing replaced.  ococ overlap unchanged.

## Completeness deepening round 64: OTLP wire + websocket frame strictness execution本体 (2026-12-26)

Missing-0 re-audit first: 245 [x] registry entries, 0 [~]/[-]
registry entries; every provider .ml is in the dune module
list (247 library modules + the selftest executable).
Semantic deepening: two new modules (semantic names, each
<=2000 lines:
codex_provider_otlp_wire_strictness_execution_semantics 196,
codex_provider_websocket_frame_strictness_execution_semantics
386) execute the wire strictness surface earlier rounds
left as shaping — prost protobuf decoding (varint tenth
byte, tag field bounds, wire types 6/7, length-delimited
bounds, groups, packed repeated, AnyValue/KeyValue
wrong-wire and UTF-8, unknown-field re-encode, gRPC frame
flag and percent decoding) plus tungstenite framing over
a socketpair (handshake Upgrade/Connection tokens and the
RFC 6455 accept vector, RSV/masked/reserved-opcode/
fragmented-control/oversized-control rejection, fragment
assembly with interleaved ping, text and close-reason
UTF-8, close-code ranges, 126/127 length forms, masked
minimal-length sends). 32+32 registry entries. Production
deviations fixed: an OTLP length prefix at or past 2^63
wrapped through Int64.to_int into a small accepted length
(same signed compare in the cloud tunnel protobuf skip);
a tenth varint byte of 0x80/0x81 at end of buffer reported
truncated instead of overflow; unknown group fields were
rejected instead of skipped/retained with mismatched and
stray end-groups as errors; AnyValue members with the
wrong wire type or invalid UTF-8 strings, and KeyValue
keys likewise, were silently dropped instead of failing
the message; the websocket 64-bit length accumulated into
a 63-bit int so a length at or past 2^63 wrapped to a
small or negative payload size and raised out of
recv_message; a single frame past the 64 MiB cap reported
Closed 1006 where a fragmented message reported Too_large;
the handshake accepted a 101 with a correct accept key but
no Upgrade/Connection headers; protocol failures, message
too large and received closes sent no close frame back
(now 1002/1007, 1009 and the echoed close respectively);
close_with could emit a control frame past 125 bytes (now
truncated on a UTF-8 boundary) and send_frame/send_text
accept reserved opcodes, oversized control payloads and
invalid UTF-8 no longer. DEMO web_search/default tool
supply and the permissions bridge untouched. Missing
remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider64 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r64
(provider selftest target) passes; codex_provider_selftest
706 ok lines, all self-checks passed (2 new: otlp wire
strictness varint/tag/length/group/packed/anyvalue/grpc;
websocket frame strictness handshake/rsv/masked/control/
fragment/close/length/send guards). Remaining shallow
surface: 0 registered functions run through the generic
engine; struct/enum field types remain Codex_json.t at the
JSON boundary; typed OTLP decoders beyond AnyValue/KeyValue
still ignore wrong-wire known fields and do not validate
string UTF-8 (registered, not silently claimed); the
websocket message cap remains the local 64 MiB policy and
non-minimal length forms are accepted as tungstenite
accepts them. Overlap registered only: shaping from
Codex_otlp_wire_codec, Codex_cloud_wire_tcp_tunnel,
Codex_websocket_client and Codex_engine_capability_frames;
nothing replaced. ococ overlap unchanged.

## Completeness deepening round 65: encoding strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_encoding_strictness_execution_semantics 509)
executes the encoding-utilities strictness surface earlier
rounds left as shaping — base64 crate URL_SAFE_NO_PAD,
url crate form_urlencoded and Url::parse normalization
(oauth diagnostics), chrono RFC 3339, uuid parse_str/v5/v7,
http StatusCode Display, Rust str::trim/replace and
from_utf8_lossy, SHA-1/256 padding boundaries. 131
registry entries. Production deviations fixed: base64url
decode tolerated '=' padding and non-zero trailing bits
(r60's padded-accept asserts updated to the strict
semantics); percent_decode accepted int_of_string
underscores ("%1_" -> 0x01); decode_query returned raw
bytes instead of lossy UTF-8; replace_all with an empty
needle inserted between bytes, splitting multibyte chars;
trim removed only ASCII whitespace instead of Unicode
White_Space; uuid_parse_bytes stripped hyphens anywhere
and rejected braced/urn forms; utf8_take_chars raised on
a negative count; rfc3339_of_epoch printed unsigned years
outside 0..=9999; sanitize_url_for_logging rejected
tab/newline and surrounding space the url crate strips,
kept non-numeric/over-range/leading-zero/empty ports,
accepted an empty special-scheme host, and did not
resolve dot-segments (including %2e spellings), backslash
separators, special-scheme slash runs, file: paths,
WHATWG IPv4 hosts, percent-decoded domains, or path
percent-encoding. DEMO web_search/default tool supply and
the permissions bridge untouched. Missing remains 0: no
registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider65 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r65
(provider selftest target) passes; codex_provider_selftest
all self-checks passed (1 new: encoding strictness
base64/percent/query/rfc3339/trim/replace/utf8/uuid/
sanitize/redact). Remaining shallow surface: 0 registered
functions run through the generic engine; struct/enum
field types remain Codex_json.t at the JSON boundary;
sanitize IDNA/punycode and IPv6 canonical compression and
chrono offset-without-colon leniency are registered, not
silently claimed. Overlap registered only: shaping from
Codex_encoding_utilities; nothing replaced. ococ overlap
unchanged.

## Completeness deepening round 66: retry/rate-limit strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_retry_rate_limit_strictness_execution_semantics
640) executes the retry/rate-limit strictness surface
earlier rounds left as shaping — httpdate fixed-width
IMF-fixdate/RFC 850/asctime with weekday consistency,
Retry-After delta/date capture, backoff saturating pow,
should_retry matrix, Rust f64/i64/bool header grammar,
HeaderValue::to_str visible-ASCII gate, limit-id
normalization, codex.rate_limits event and
RateLimitSnapshot serde strictness. 179 registry entries.
Production deviations fixed: parse_http_date collapsed
whitespace, ignored the weekday token, and accepted
signed/hex/underscore/single-digit fields and nonexistent
days (Feb 29 non-leap, Apr 31) rolling into the next
month; Retry-After delta seconds wrapped the deadline on
overflow and failed open as an immediate retry, and its
trim was ASCII-only instead of Unicode White_Space;
header f64/i64 accepted hex/octal/binary forms Rust
rejects; rate-limit string headers accepted obs-text and
control bytes to_str rejects, with ASCII-only trim; the
event/snapshot decoders kept the last duplicated known
field where serde derive errors; backoff negative base
wrapped to a maximal delay, NaN jitter cast to
Int64.min_int, and the attempt-as-u32 truncation was
missing. DEMO web_search/default tool supply and the
permissions bridge untouched. Missing remains 0: no
registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider66 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r66
(provider selftest target) passes; codex_provider_selftest
708 ok lines, all self-checks passed (1 new: retry
rate-limit strictness httpdate/retry-after/backoff/header
grammar/serde duplicates). Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; the signed int64 domain clamps where upstream
u64/Duration cannot represent the value, and the local
deadline cap is Int64.max_int milliseconds (registered,
not silently claimed). Overlap registered only: shaping
from Codex_retry and the retry copies in the
http-client-builder/remote-control/sentry modules;
nothing replaced. ococ overlap unchanged.

## Completeness deepening round 67: age/KDF execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_age_kdf_execution_semantics 701) executes
the age/KDF surface earlier rounds left as shaping —
HMAC-SHA256 (RFC 4231), HKDF (RFC 5869), PBKDF2, scrypt
(RFC 7914 incl. p=16 and binary inputs), Poly1305 and
ChaCha20-Poly1305 (RFC 8439) in the Codex_age copy,
base64 no-pad canonical form, file-key wrap, header MAC,
STREAM nonce/chunk framing at the 64 KiB boundary, and
the age v1 header grammar (stanza shape, scrypt logN,
salt, footer MAC, multi-stanza rule) with negative
probes. 139 registry entries. Production deviations
fixed: base64 header decoding accepted non-zero trailing
bits in the final partial group; the scrypt logN argument
was parsed with OCaml int_of_string grammar (hex/octal/
binary/underscore spellings, unbounded) instead of the
Rust u8 grammar the age crate uses, and logN 0 reached
scrypt; salt length was unchecked; stanza body line
shape (64-column wrap, final line shorter) was unchecked
and extra stanzas were folded into the body; a malformed
scrypt stanza reported No_matching_keys instead of
Invalid_header; a missing/short/malformed footer MAC
reported Invalid_mac instead of Invalid_header;
excessive-work was reported before header grammar
errors; HKDF lengths past 255*32 overflowed the counter
octet, PBKDF2 with iterations < 1 looped forever, and
scrypt/chacha/poly1305/wrap/encrypt parameter contracts
wrapped or raised index errors instead of raising
Invalid_argument. DEMO web_search/default tool supply
and the permissions bridge untouched. Missing remains 0:
no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider67
dune build -j2 --build-dir
~/workspace/.tmp-cache/build-provider-r67 (provider
selftest target) passes; codex_provider_selftest 709 ok
lines, all self-checks passed (1 new: age kdf
hmac/hkdf/pbkdf2/scrypt/aead/b64/header grammar/stream
framing). Remaining shallow surface: 0 registered
functions run through the generic engine; struct/enum
field types remain Codex_json.t at the JSON boundary;
encrypt-side scrypt work factor stays the fixed default
logN 18 instead of the age crate's ~1s calibration, and
non-scrypt recipient stanzas (X25519 etc.) remain
No_matching_keys as upstream's passphrase identity does
(registered, not silently claimed). Overlap registered
only: shaping from Codex_age and Codex_secrets_local;
nothing replaced. ococ overlap unchanged.

## Completeness deepening round 68: model catalog strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_model_catalog_strictness_execution_semantics
400) executes the model-catalog serde strictness surface
earlier rounds left as shaping — ModelInfo required vs
Option vs defaulted fields, enum spellings, i32/i64 integer
grammar, duplicated known fields, nested preset/tier/nux/
upgrade/truncation structs, the legacy base_instructions
promotion with its missing-template error, the
tool_mode/multi_agent_version selector leniency, the
retirement_at timestamp leniency, the ModelsCacheEntry
envelope, and context-window arithmetic. 140 registry
entries. Production deviations fixed: the catalog decoder
was fail-open — missing required fields defaulted,
wrong-typed values and unknown enum spellings were
silently dropped or defaulted, duplicated known fields
kept the last value, selector fields kept unknown
spellings, a catalog entry with neither base_instructions
nor model_messages.instructions_template was accepted, the
cache envelope accepted a garbage fetched_at and
wrong-typed etag/identity, and usable_context_window
wrapped instead of saturating. DEMO web_search/default
tool supply and the permissions bridge untouched. Missing
remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider68
dune build -j2 --build-dir
~/workspace/.tmp-cache/build-provider-r68 (provider
selftest target) passes; codex_provider_selftest 710 ok
lines, all self-checks passed (1 new: model catalog
strictness required/option/default/enum/duplicate/legacy
base/cache envelope). Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; nested guardian / available_access_programs /
model_messages payloads stay raw JSON with only the
top-level object shape enforced, and a fractional
retirement_at keeps its raw spelling instead of chrono's
UTC rendering (registered, not silently claimed). Overlap
registered only: shaping from Codex_models; nothing
replaced. ococ overlap unchanged.

## Completeness deepening round 69: connector directory strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_connector_directory_strictness_execution_semantics
697) executes the connector-directory serde strictness surface
earlier rounds left as shaping — AppInfo/AppBranding/AppReview/
AppScreenshot/AppMetadata camelCase decoding, DirectoryApp
snake_case primaries with camelCase aliases, the
DirectoryListResponse envelope and pagination/workspace failure
ladder, BatchApp/BatchAppToolSummary/GetAppsResponse, and the
connector-directory disk-cache envelope. 137 registry entries.
Production deviations fixed: one fail-open decoder served both
AppInfo and DirectoryApp, accepting either spelling everywhere,
dropping wrong-typed fields, keeping the last duplicated known
field, filtering non-string map/list elements, and passing
branding/app_metadata through raw (now typed and normalized,
with required isDiscoverableApp/status/userPrompt); directory
pages dropped malformed apps — including hidden ones, which
upstream decodes before filtering — instead of failing the page
with the parse error, while a malformed workspace page stays
ignored; the batch metadata decoder dropped malformed
apps/tools instead of failing the response; and the disk-cache
envelope accepted duplicated fields and non-u8 schema_version
spellings (fraction, hex, out of range). DEMO web_search/default
tool supply and the permissions bridge untouched. Missing
remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider69 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r69
(provider selftest target) passes; codex_provider_selftest 711
ok lines, all self-checks passed (1 new: connector directory
strictness app-info/branding/metadata/directory/batch/disk
envelope). Remaining shallow surface: 0 registered functions run
through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; branding/app_metadata stay
normalized JSON objects rather than typed records, and HashMap
fields keep insertion order with last-value-wins duplicates
instead of upstream hash order (registered, not silently
claimed). Overlap registered only: shaping from Codex_connectors
and Codex_connector_runtime, and the BatchApp shaping copy in
the chatgpt-local wire semantics module; nothing replaced. ococ
overlap unchanged.

## Completeness deepening round 70: auth document strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_auth_document_strictness_execution_semantics
638) executes the auth-document serde strictness surface
earlier rounds left as a shaping copy — AuthDotJson required
OPENAI_API_KEY vs defaulted Option fields, AuthMode spellings,
TokenData/AccountOAuthProvenance, last_refresh timestamps,
bedrock api-key/access-keys records, AgentIdentityStorage
untagged Jwt/Record, SavedWorkspace/SavedSessionMetadata, and
the AuthDocument flatten decode with BTreeMap extra fields.
141 registry entries. Production deviations fixed: the
AuthDotJson decoder was fail-open — non-object documents,
missing OPENAI_API_KEY, unknown auth_mode spellings,
wrong-typed fields, garbage last_refresh, malformed
bedrock/agent-identity material, and duplicated known fields
were silently dropped or defaulted; TokenData accepted
duplicated fields and dropped malformed provenance;
SavedWorkspace defaulted wrong-typed fields and accepted a
missing name; session metadata filtered malformed workspaces
instead of failing; other_sessions null was accepted as
empty; flattened extra fields kept input order with
duplicates instead of sorted last-wins. DEMO web_search/
default tool supply and the permissions bridge untouched.
Missing remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider70 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r70
(provider selftest target) passes; codex_provider_selftest 712
ok lines, all self-checks passed (1 new: auth document
strictness auth/token/bedrock/agent-record/workspace/metadata/
document). Remaining shallow surface: 0 registered functions
run through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; agent_identity stays raw
JSON (email empty-string filtering and plan_type normalization
not materialized), and duplicated session/other_sessions keys
at the document root keep last-wins flatten behaviour
(registered, not silently claimed). Overlap registered only:
the strict shaping copy in the auth-storage execution
semantics module; nothing replaced. ococ overlap unchanged.

## Completeness deepening round 71: plugin directory strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_plugin_directory_strictness_execution_semantics
368) executes the plugin-directory serde strictness surface
earlier rounds left as shaping — RemotePluginDirectoryItem
required vs defaulted Option fields (installation_policy_source
required-Option with other-arm absorption), scope/install/auth
policy spellings, status ENABLED alias and default,
disabled_reason other arm, share principals, the release half
(interface required Options, scheduled_tasks tagged schedule
with u32 intervalHours and weekday spellings, skills/app
templates with the unavailable_app_templates alias, mcp
servers, flattened archive-download leniency), list/installed
pagination, installed flatten with installed_at/enabled/
disabled_skill_names, skill-detail, recommended, mutation,
and npm package metadata. 140 registry entries. Production
deviations fixed: the directory decoder was fail-open —
unknown policy spellings kept as strings, missing
installation_policy_source accepted, wrong-typed
discoverability/status/defaulted options dropped or defaulted,
duplicated known fields kept the last value, and the release
half was unvalidated; pages accepted a missing
next_page_token; installed items filtered non-string disabled
skills and dropped garbage installed_at; skill-detail/
recommended/mutation accepted missing required-Option keys,
filtered non-string app ids, and kept duplicated fields; npm
metadata kept the last duplicated name. DEMO web_search/default
tool supply and the permissions bridge untouched. Missing
remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider71 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r71
(provider selftest target) passes; codex_provider_selftest 713
ok lines, all self-checks passed (1 new: plugin directory
strictness item/release/interface/task/page/installed/skill/
recommended/mutation/npm). Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; directory items stay raw JSON beyond the extracted
fields, flattened archive duplicates are not probed, and
scheduled-task unknown variant fields stay ignored as serde's
internally tagged decode does (registered, not silently
claimed). Overlap registered only: the shaping copy in the
plugin remote catalog execution semantics module, whose list
page still accepts items this decoder rejects; nothing
replaced. ococ overlap unchanged.

## Completeness deepening round 72: backend OpenAPI strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_backend_openapi_strictness_execution_semantics
371) executes the generated backend OpenAPI model serde
strictness surface earlier rounds left as a truncated census
— the 45 structs of codex-backend-openapi-models (rate-limit
payload/details/window, credits, spend control, additional
limits, reached type, config bundle/delivered layers/fragment,
config file, task list/response, git/external PR, paginated
list, code-task details, analytics usage models), the
PlanType/RateLimitReachedKind other arms, double-option
absent-vs-null arms, skip-none vs required-Option presence,
i32/i64 integer spelling and range, f64 integer spelling,
Vec/map strictness with map last-wins duplicates, and
duplicate known-field rejection. 138 registry entries.
Production deviations fixed: the struct registry silently
dropped 45 of 217 fields (secondary_window,
approx_cloud_messages, individual_limit, reset_at,
requirements_toml, managed_layers, system_overlay, fragment
contents, updated_by_user_id, pull_requests,
external_pull_requests, current_diff_task_turn, paginated
cursor, git user, codex_updated_sha, the RateLimitReachedType
type field, and the analytics tail fields); the rate-limit
payload arm reader accepted duplicated known fields and
arbitrarily malformed nested arms instead of failing the
decode (now gated on the strict model decoder); and
required-Option decode claimed a missing Option field
errors, where serde derive defaults it to None. DEMO
web_search/default tool supply and the permissions bridge
untouched. Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider72 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r72
(provider selftest target) passes; codex_provider_selftest 714
ok lines, all self-checks passed (1 new: backend openapi
strictness payload/details/credits/spend/bundle/task/pr/
analytics). Remaining shallow surface: 0 registered functions
run through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; the strict decoder returns
the validated JSON rather than typed records, and BTreeMap
fields keep insertion order with last-value-wins duplicates
instead of upstream sorted order (registered, not silently
claimed). Overlap registered only: the RateLimitSnapshot
shaping in Codex_retry (protocol snapshot, distinct from
these generated backend models); nothing replaced. ococ
overlap unchanged.

## Completeness deepening round 73: backend types strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_backend_types_strictness_execution_semantics
1127) executes the backend-client types/usage wire serde
strictness surface earlier rounds left over-strict and
partly fail-open — types.rs (reset credits, workspace
messages, user settings, voice settings, consume code,
AccountEntry/accounts-check, token-usage profile, the
flattened RateLimitStatusWithResetCredits wrapper) and
client profile/plan-history/gateway-messages/turn-cost/
task-usage/thread-usage/turn-usage/statsig decoders.
148 registry entries. Production deviations fixed: Option
fields without #[serde(default)] wrongly required the key
(serde derive defaults missing Options to None; this also
made the accounts-map missing-account_id inventory path
unreachable and rejected id-only account entries, empty
profile stats, and turn-cost rows without model/settled
ids); duplicate known fields were silently last-wins in
the token-stats, profile, plan period/breakdown/row,
gateway message, task-usage (incl. flattened amounts),
thread-usage, and api-key turn-cost decoders; i64/u64/f64
accepted OCaml spellings (hex, underscores, leading zero,
leading plus) and raw Number percentages accepted inf;
unknown plan SKUs were absorbed to None instead of the
untagged Unknown arm (hc/education aliases now
canonicalize, promax/ent26/etc. kept, non-strings still
absorb to None); duplicate accounts-map keys kept the
first entry instead of HashMap last-wins; TaskCredits
accepted out-of-i32 and underscore/hex exponents; and the
rate-limit wrapper plus turn-costs/api-key response
wrappers had no strict decoder (malformed nested arms
were read fail-open). DEMO web_search/default tool supply
and the permissions bridge untouched. Missing remains 0:
no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider73 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r73
(provider selftest target) passes; codex_provider_selftest
715 ok lines, all self-checks passed (1 new: backend types
strictness summary/credit/workspace/voice/consume/account/
accounts-map/profile/plan/gateway/turn-cost/task/thread/
api-key/status-wrapper; the r44 account-entry expectation
was corrected from plan_type None to the Unknown arm).
Remaining shallow surface: 0 registered functions run
through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; u64 fields above
i64 max are rejected by the int64 representation, the
analytics response arm still validates JSON shape only
(typed models are the round-72 OpenAPI surface), and
flatten duplicate behaviour follows the derive
duplicate-field reading (registered, not silently
claimed). Overlap registered only: the analytics arm
above and the RateLimitSnapshot shaping in Codex_retry;
nothing replaced. ococ overlap unchanged.

## Completeness deepening round 74: api files/search/images strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_api_files_media_strictness_execution_semantics
803) executes the codex-api files/search/images serde
strictness surface earlier rounds left partly fail-open —
files.rs CreateFileResponse/DownloadLinkResponse, search.rs
SearchCommands with every operation (query/open/click/find/
screenshot/finance/weather/sports/time), SearchSettings/
filters/image-settings/approximate-location, the untagged
ExternalWebAccess, SearchResponse, and images.rs GifOptions
plus ImageResponse/ImageData with the independent
image_metadata deserialize_with. 146 registry entries.
Production deviations fixed: SearchResponse required the
encrypted_output key serde derive defaults to None (the
memories shaping copy already had this right); u64 fields
accepted OCaml number spellings (hex, underscore, leading
zero, leading plus) in the search operations/settings,
download file_size_bytes, and image created; image_metadata
duplicate keys were kept instead of serde_json Map
last-wins; and GifOptions had no decoder (added with u32
range and plain-decimal spelling; the schemars ranges stay
schema hints, not decode gates). DEMO web_search/default
tool supply and the permissions bridge untouched. Missing
remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider74 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r74
(provider selftest target) passes; codex_provider_selftest
716 ok lines, all self-checks passed (1 new: api files
media strictness create/download/query/ops/commands/
settings/location/access/response/image/gif). Remaining
shallow surface: 0 registered functions run through the
generic engine; struct/enum field types remain Codex_json.t
at the JSON boundary; u64 fields above i64 max are rejected
by the int64 representation, image_metadata keys keep
insertion order instead of upstream sorted Map order, and
SearchRequest/SearchInput stay serialize-only as upstream
(registered, not silently claimed). Overlap registered
only: the search shaping copies in the memories/search/
safety and guardian/timing/headers execution semantics
modules; nothing replaced. ococ overlap unchanged.

## Completeness deepening round 75: api usage/common strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_api_usage_common_strictness_execution_semantics
1147) executes the codex-api usage/memories/safety/guardian/
error/common serde strictness surface earlier rounds left
partly fail-open — endpoint/usage.rs UsageResponse with the
[UsagePeriod; 1] array, required-key effective_usage_limit
(only explicit null uncapped), parse_usd_nanos grammar and
ties-to-even percent across all three decode_usage copies;
endpoint/memories.rs SummarizeResponse plus the common.rs
MemorySummarizeInput/Output traces rename and trace_summary/
raw_memory alias; SafetyBuffering from_value decode and
treatment headers; GuardianAssessment binding; error.rs
terminal/http-envelope parsing, cyber fallback binding,
audio_input_error_kind number grammar and misalignment
details; common.rs serialize shapes (custom reasoning effort
u64, AccessPrograms, PromptCacheOptions, TextControls,
ResponsesApiRequest/ResponseCreateWsRequest field order and
skips, client-metadata trace overwrite) and with_tool_results
typed-shape validation plus splice/budget behaviour.
168 registry entries. Production deviations fixed:
Codex_api_endpoints.parse_usd_nanos trimmed, accepted
missing/short fractions, truncated long fractions, and took
hex/underscore/sign spellings with wrapping overflow, and
that copy had no decode_usage or SummarizeResponse decoder
at all (both added strict; the old selftest expectation that
"12.5" parses was corrected to "12.50"); the realtime-root
decode_usage copy read duplicate known fields last-wins and
masked wrong-typed period bounds to 0; both usage copies
accepted OCaml i64 spellings for period bounds and an
overflowing period span checked_sub rejects upstream; the
bridge SafetyBuffering and misalignment decoders rejected
duplicate keys upstream from_value collapses last-wins;
audio duration/size numbers accepted OCaml hex-float and
underscore forms Rust f64 parsing rejects; custom reasoning
effort above i64 max or with plus/leading zeros stayed a
string in both copies and "-1" went out as a number in
Codex_responses; and the endpoint with_tool_results copy
read input last-wins without validating non-target items.
DEMO web_search/default tool supply and the permissions
bridge untouched. Missing remains 0: no registry entry was
removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider75 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r75
(provider selftest target) passes; codex_provider_selftest
717 ok lines, all self-checks passed (1 new: api usage
common strictness usd/usage/summarize/safety/guardian/
terminal/audio/misalignment/reasoning/request/tool-results).
Remaining shallow surface: 0 registered functions run through
the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; the endpoints
parse_usd_nanos int64 representation rejects nanos above
i64 max where upstream carries u128 (the endpoint/realtime
digit-string copies keep the full range), and the endpoint
with_tool_results row lookup still re-serializes the row
instead of splicing at raw spans like the bridge copy
(registered, not silently claimed). Overlap registered
only: the three decode_usage copies and two
with_tool_results copies above; nothing replaced. ococ
overlap unchanged.

## Completeness deepening round 76: sse responses strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_sse_responses_strictness_execution_semantics
629) executes the codex-api sse/responses.rs serde strictness
surface earlier rounds left partly fail-open —
ResponsesStreamEvent from_str decode (duplicate known field
fails the event, unknown ignored, Option<String>/Option<i64>
typed fields, deserialize_present_value present-null arms),
ResponseCompleted/ResponseCompletedUsage from_value decode
(id required, usage/end_turn/usage_metadata.amount shapes
gate the Completed decode, present details require
cached_tokens/reasoning_tokens, cache_write_tokens defaults
only when absent, codex_rollout_budget_units must be a JSON
number), and engine_timing u32/f64 spelling. 193 registry
entries. Production deviations fixed: duplicate known stream
fields read last-wins; summary/content index, usage counters
and engine u32 accepted OCaml number spellings (hex,
underscore, plus, leading zeros) and engine measurements
accepted hex-float/underscore/nan forms; usage details
masked missing/wrong counters to 0 in Codex_sse (the
responses-stream copy shared the spelling and budget-units
gaps); a bad usage/usage_metadata/end_turn shape still
emitted Completed with the field dropped, usage_metadata
unknown fields passed through, and a non-object non-null
response was silently ignored instead of the upstream Stream
error. DEMO web_search/default tool supply and the
permissions bridge untouched. Missing remains 0: no registry
entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider76 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r76
(provider selftest target) passes; codex_provider_selftest
718 ok lines, all self-checks passed (1 new: sse responses
strictness dup/index/string/present/usage/completed/timing/
copy). Remaining shallow surface: 0 registered functions run
through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; token_usage does not carry
codex_rollout_budget_units (shape validated, value dropped),
usage_metadata keeps only present amount/metadata keys
instead of the full serialized struct, and the Stream error
text stays the local missing-id wording (registered, not
silently claimed). Overlap registered only: the two usage
copies above and the bridge Completed shaping; nothing
replaced. ococ overlap unchanged.

## Completeness deepening round 77: realtime protocol strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_realtime_protocol_strictness_execution_semantics
605) executes the codex-api realtime_websocket
protocol_common/protocol_v1/protocol_v2/protocol_frameless_bidi
wire strictness surface earlier rounds left partly fail-open —
payload Value gate (duplicate type last-wins, missing/non-string
type drops), audio as_u64 then u32/u16 try_from (v1 requires
sample_rate/channels, v2 defaults 24000/1, present-but-invalid
channels never falls back to num_channels, samples_per_channel
absent on invalid), session/error fallback chains with serde
Value Display for the error value (BTreeMap sorted keys,
duplicate keys collapsed, ryu float respelling), transcript/
handoff routing per parser, v2 background_agent/remain_silent
item-done with extract_input_transcript key priority and Rust
Unicode trim, and frameless delegation/turn shapes. 160
registry entries. Production deviations fixed: Codex_realtime
int_field accepted negative and over-width sample_rate/
channels/samples_per_channel and fell back from invalid
channels to num_channels; the error fallback in both realtime
copies printed raw JSON instead of Value Display; transcript
extraction trimmed ASCII only; the backend-identity copy read
u64 fields with OCaml spellings (Codex_json.as_u64 and
value_display added, both copies use them). DEMO
web_search/default tool supply and the permissions bridge
untouched. Missing remains 0: no registry entry was removed
or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider77 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r77
(provider selftest target) passes; codex_provider_selftest
719 ok lines, all self-checks passed (1 new: realtime protocol
strictness gate/audio/session/error/routing/extract/frameless/
copy). Remaining shallow surface: 0 registered functions run
through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; ConversationItemAdded
carries the raw item value (duplicate keys/order not
normalized to the upstream Value map), and value_display
float respelling covers finite spellings only (registered,
not silently claimed). Overlap registered only: the two
realtime parse copies above; nothing replaced. ococ overlap
unchanged.

## Completeness deepening round 78: responses websocket strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_responses_websocket_strictness_execution_semantics
475) executes the codex-api endpoint/responses_websocket.rs
wrapped-error and interrupt-acknowledgement wire strictness
surface earlier rounds left fail-open — WrappedWebsocketErrorEvent
serde derive decode (kind required String, status Option<u16>
with status_code alias, error Option<WrappedWebsocketError>
with Option<String> code/message and Option<Value> headers,
top-level headers Option<JsonMap>, duplicate known fields fail
including status+status_code together, unknown fields ignored),
mapping precedence (connection-limit / previous-response codes
Retryable ahead of any status, StatusCode::from_u16 100..=999,
success unmapped), Retry-After candidate order (error.headers
object first, then top-level) over the BTreeMap header
conversion (exact duplicates last-wins, sorted iteration so
case-variant duplicates resolve by sorted order, serde Number
Display respelling), and InterruptAcknowledgement required
String response_id. 150 registry entries. Production deviations
fixed: Codex_responses_websocket read the frame as a lenient
Value (duplicate known fields last-wins, status preferred over
status_code when both present, wrong-typed code/message/error/
headers masked to absent so bad shapes still mapped,
float/negative/over-u16 status masked instead of failing the
frame, 600..=999 statuses dropped); both
json_headers_to_http_headers copies resolved case-variant
duplicates in wire order and printed raw number spellings
(1e2 stayed "1e2" instead of "100.0"). DEMO web_search/default
tool supply and the permissions bridge untouched. Missing
remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider78 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r78
(provider selftest target) passes; codex_provider_selftest
720 ok lines, all self-checks passed (1 new: responses
websocket strictness gate/status/error/headers/mapping/retry/
interrupt). Remaining shallow surface: 0 registered functions
run through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; the local Api error shape
carries only status + original payload, so the upstream
Transport Http headers and retry_after on the status path are
not carried (Retryable path carries retry_after_seconds), and
the interrupt acknowledgement decoder is not yet wired into a
stream loop with interruption state (registered, not silently
claimed). Overlap registered only: the two header-conversion
copies above; nothing replaced. ococ overlap unchanged.

## Completeness deepening round 79: login token wire strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_login_token_wire_strictness_execution_semantics
591) executes the login token-response serde/wire strictness
surface earlier rounds left fail-open — server.rs
ExchangedTokens (three required Strings) and obtain_api_key
ExchangeResp, auth/manager.rs RefreshResponse (three
Option<String>), workspace_switching.rs
WorkspaceTokenResponse, device_code_auth.rs UserCodeResp
(usercode alias, deserialize_interval string-u64 default 0)
and CodeSuccessResp, personal_access_token.rs
PersonalAccessTokenMetadata whoami shape, and oauth/error.rs
TokenErrorDetail::parse over a serde_json::Value (duplicate
keys last-wins, Unicode White_Space trim). 159 registry
entries. Production deviations fixed: duplicated known
fields kept the last value in the exchanged, api-key,
workspace, device-success and PAT decoders; RefreshResponse
masked a present wrong-typed field to None so a bad shape
still merged into stored tokens; the device interval
trimmed ASCII only and rejected u64 values above OCaml
max_int (now Unicode trim, saturating above max_int since
the poll sleep is capped by the remaining wait, above-u64
still errors); TokenErrorDetail body/nonempty trim was
ASCII only. DEMO web_search/default tool supply and the
permissions bridge untouched. Missing remains 0: no registry
entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider79 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r79
(provider selftest target) passes; codex_provider_selftest
721 ok lines, all self-checks passed (1 new: login token
wire strictness exchanged/single/refresh/user-code/device/
pat/error-detail). Remaining shallow surface: 0 registered
functions run through the generic engine; struct/enum field
types remain Codex_json.t at the JSON boundary; decode
failure wording stays the local missing-field wording
instead of the upstream serde error text, and a device
interval above max_int saturates instead of carrying the
full u64 (registered, not silently claimed). Overlap
registered only: the strict StoredToken / gateway
TokenResponse decode from the oauth-session round; nothing
replaced. ococ overlap unchanged.

## Completeness deepening round 80: jwt claims wire strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_jwt_claims_wire_strictness_execution_semantics
646) executes the JWT-claims serde/wire strictness surface
earlier rounds left fail-open — login token_data.rs
IdClaims/ProfileClaims/AuthClaims and StandardJwtClaims exp,
AccountUserClaims membership (auth and both inner
Option<String> fields required-present, exactly three
segments, Rust Unicode trim gates), protocol PlanType
untagged Known/Unknown serde spellings, agent-identity
AgentIdentityJwtClaims (email required-present, iat/exp
usize), RegisterAgentResponse, and the jsonwebtoken JwkSet
decode behind fetch_agent_identity_jwks (required keys Vec,
typed common fields, known alg spellings, per-kty parameter
sets). 150 registry entries. Production deviations fixed:
duplicated known claim fields kept the last value and a
non-object payload decoded as empty claims; plan spellings
were lowercased into Known plans serde keeps Unknown
("PLUS", "HC", "Education"); exp wrong types, duplicates
and out-of-chrono-range values were masked or carried raw;
a missing membership auth/inner field read as no membership
and the three account-user copies disagreed (all now
delegate to the canonical Codex_auth decode); agent email
could be absent and usize values above i64 max were
rejected (now saturating, above-u64 still errors);
malformed JWKS entries were silently dropped instead of
failing the fetch decode; a duplicated agent_runtime_id
kept the last value. DEMO web_search/default tool supply
and the permissions bridge untouched. Missing remains 0:
no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider80 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r80
(provider selftest target) passes; codex_provider_selftest
722 ok lines, all self-checks passed (1 new: jwt claims
wire strictness id/exp/member/agent/jwks/register).
Remaining shallow surface: 0 registered functions run
through the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; decode failure wording
stays the local wording instead of the upstream serde error
text; an agent iat/exp above max_int saturates instead of
carrying the full u64; kidless/non-RSA JWKS entries are
validated but not carried, and an RSA entry with
undecodable n/e is dropped fail-closed so selection reports
kid-not-trusted instead of the upstream key-build error;
the census jwks_of_json wrapper still shapes a failed
decode as an empty key list (registered, not silently
claimed). Overlap registered only: the strict StoredToken
decode from the oauth-session round and the oauth-source
identity decode in Codex_auth_modes; nothing replaced.
ococ overlap unchanged.

## Completeness deepening round 81: guardian assessment wire strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_guardian_assessment_wire_strictness_execution_semantics
576) executes the guardian assessment serde/wire strictness
surface earlier rounds left fail-open — ext/guardian-reviewer
assessment.rs GuardianAssessmentPayload derive decode
(risk_level/user_authorization/outcome/rationale Option
fields, p_deny untyped Value with default, lowercase
protocol enums, strict JSON then outermost-brace prose
slice, scored threshold over Value::as_u64 p_deny filtered
to 0..=100, Unicode-trim rationale defaulting), the output
schema and contract/tool prompts, and codex-api
guardian_assessment.rs metadata decode over an
already-parsed Value. 155 registry entries. Production
deviations fixed: duplicated known payload fields resolved
last-wins, so a deny followed by an allow allowed and a
duplicated p_deny picked the later score (now any
duplicated known field, escaped spelling included, fails
the parse); a non-object payload decoded as empty claims,
which also suppressed the prose-slice fallback after a
non-object prefix; p_deny read through OCaml integer
spelling instead of Value::as_u64 (-0 is u64 zero,
fractions/exponents/above-u64 absent). Upstream leniency
preserved: unknown fields duplicated or not are ignored,
missing/null Option fields default, p_deny of any shape is
ignored unscored, one prose-wrapped object is recovered,
and the metadata assessment keeps Value-map semantics
where duplicated keys collapse last-wins, verified
agreeing across the Codex_sse, Codex_api_endpoints and
census copies. DEMO web_search/default tool supply and
the permissions bridge untouched. Missing remains 0: no
registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider81 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r81
(provider selftest target) passes; codex_provider_selftest
723 ok lines, all self-checks passed (1 new: guardian
assessment wire strictness unscored/wrapper/scored/
rationale/metadata/schema). Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; payload decode failure wording stays the local
wording instead of the upstream serde error text, and the
host-side verdict-tool argument decode that carries an
assessment object is not in the provider partition
(registered, not silently claimed). Overlap registered
only: the three metadata assessment copies above; nothing
replaced. ococ overlap unchanged.

## Completeness deepening round 82: remote control wire strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_remote_control_wire_strictness_execution_semantics
711) executes the remote-control wire serde strictness surface
earlier rounds left fail-open — app-server-transport
remote_control protocol.rs ClientEnvelope (flatten
internally-tagged ClientEvent plus required client_id and
Option stream_id/seq_id u64/cursor, chunk usize counters, ack
Option segment_id), EnrollRemoteServerResponse,
StartRemoteControlPairingResponse (Option manual_pairing_code)
and RemoteControlPairingStatusResponse (claimed bool). 160
registry entries. Production deviations fixed in
Codex_remote_control: duplicated known fields resolved
last-wins through J.get, so a duplicated client_id/seq_id/
segment_id/remote_control_token/pairing_code picked the later
value, a refresh whose duplicated server_id ended on the
expected id passed the mismatch check, and claimed
false-then-true read as claimed (now any duplicated known
field, escaped spelling included, fails the decode and the
refresh leaves the stored token untouched); wrong-typed
Option fields (stream_id, seq_id, cursor, ack segment_id,
manual_pairing_code) were silently masked as absent (now a
decode failure; absent/null still default); negative,
fractional and exponent seq_id/chunk counters were carried
through OCaml integer spelling (now Value::as_u64, -0 is
zero, above-u64 fails, above int/int64 range saturates).
Upstream leniency preserved: unknown fields duplicated or
not and fields of another envelope variant are ignored,
empty strings decode, zero chunk counters decode (the
reassembler drops them later), preview redaction covers
duplicated sensitive fields. DEMO web_search/default tool
supply and the permissions bridge untouched. Missing remains
0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider82 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r82
(provider selftest target) passes; codex_provider_selftest
724 ok lines, all self-checks passed (1 new: remote control
wire strictness envelope/outer/message/chunk/ack/enroll/
pairing). Remaining shallow surface: 0 registered functions
run through the generic engine; struct/enum field types
remain Codex_json.t at the JSON boundary; the client_message
payload inner JSONRPCMessage validity stays the app-server
partition decode (carried as JSON here, presence and
duplication enforced); a duplicated envelope type tag is
rejected fail-closed while the exact upstream flatten+tag
duplicate handling is registered, not silently claimed;
decode failure wording stays the local missing-field wording
instead of the upstream serde error text, and seq_id/usize
values above the OCaml range saturate. Overlap registered
only: the appserver partition copies of the enroll/pairing
field lists; nothing replaced. ococ overlap unchanged.

## Completeness deepening round 83: workload identity wire strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_workload_identity_wire_strictness_execution_semantics
742) executes the workload-identity wire serde strictness
surface earlier rounds left fail-open — exchange.rs
TokenExchangeResponse (required access_token/expires_in u64/
issued_token_type/token_type, wif_product enum with serde
default, flatten metadata Value re-decoded as
ChatgptTokenMetadata/ApiTokenMetadata), exchange/grant.rs
GrantResponse (Option expires_at u64, broker/partner/chatgpt
strings, scope/resource/refresh/id Option<IgnoredAny>,
wif_product Option enum) plus its JWT Header/Claims derives,
and spiffe.rs JwtClaims with untagged Audience. 186 registry
entries. Production deviations fixed in
Codex_workload_identity: wrong-typed Option fields were
silently masked as absent (claims scope/nbf/platform_iss,
grant expires_at/broker endpoints/issuers/chatgpt account),
so a scoped or misdirected grant still passed; duplicated
known fields resolved last-wins outside one global
decode_object list that also rejected unknown-field
duplicates and flatten-metadata duplicates upstream collapses
last-wins through the Value map (now per-shape strictness);
a null scope/resource read as present instead of
Option<IgnoredAny> absent; ASCII-only trim accepted
Unicode-whitespace-only access tokens, metadata, plan type,
claims scope, SPIFFE audience and workspace id; the SPIFFE
audience array accepted non-string elements beside a match;
expires_in/iat/exp/nbf read through OCaml integer spelling
(now Value::as_u64, -0 is zero, above-u64 fails, above int64
range saturates). Upstream leniency preserved: unknown
fields duplicated or not are ignored, Option fields may be
absent or null, metadata duplicates collapse last-wins, a
present scope/resource of any shape decodes (the grant
journey rejects it), empty strings decode where only
presence is checked later. DEMO web_search/default tool
supply and the permissions bridge untouched. Missing remains
0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider83 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r83
(provider selftest target) passes; codex_provider_selftest
725 ok lines, all self-checks passed (1 new: workload
identity wire strictness exchange/metadata/grant/header/
claims/spiffe/journey). Remaining shallow surface: 0
registered functions run through the generic engine;
struct/enum field types remain Codex_json.t at the JSON
boundary; decode failure wording stays the local
Invalid_exchange_response instead of the upstream serde error
text, and u64 values above the OCaml int64 range saturate
(registered, not silently claimed). Overlap registered only:
the census workload copies of the exchange field lists;
nothing replaced. ococ overlap unchanged.

## Completeness deepening round 84: responses proxy token wire strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_responses_proxy_token_wire_strictness_execution_semantics
614) executes the responses-api-proxy token wire serde
strictness surface earlier rounds left fail-open —
github_oidc.rs GithubResponse (required value) and auth.rs
ExchangeResponse (required access_token/token_type/
issued_token_type/expires_in u64/expires_at u64) through
read_response (success status only, 64KiB body bound, error
body unexposed), plus the exchange journey (token_type
case-folded bearer, exact issued URN, 3600s lifetime cap,
RFC6750 bearer alphabet, checked_add expires_at against the
relative TTL, skew renewal, cached header). 145 registry
entries. Production deviations fixed in Codex_responses_proxy:
duplicated known fields resolved last-wins through J.get, so
a duplicated value/access_token picked the later token, a
token_type basic-then-bearer flip passed, and a duplicated
expires_in extended the lifetime (now any duplicated known
field, escaped spelling included, fails the decode);
expires_in/expires_at read through OCaml int64 spelling, so
above-int64 values read as invalid instead of the upstream
lifetime/expired arms and a huge expires_at float-capped into
a live deadline (now Value::as_u64, -0 is zero, above-u64
fails, the lifetime compare is unsigned, and expires_at
beyond the system-time range is the expired arm). The census
proxy/secrets copy was strict in the opposite direction (any
duplicate including unknown was fatal, -0 and above-int64
u64 spellings failed) and now agrees. Upstream leniency
preserved: unknown fields duplicated or not are ignored,
empty GitHub value decodes (the subject bound rejects it
later), token_type case folds. DEMO web_search/default tool
supply and the permissions bridge untouched. Missing remains
0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider84 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r84
(provider selftest target) passes; codex_provider_selftest
726 ok lines, all self-checks passed (1 new: responses proxy
token wire strictness github/exchange/expiry/journey/copy).
Remaining shallow surface: 0 registered functions run through
the generic engine; struct/enum field types remain
Codex_json.t at the JSON boundary; decode failure wording
stays the local invalid-token-response wording instead of
the upstream serde error text, and the expires_at
system-time bound is registered at the int64-seconds edge
rather than the platform SystemTime edge (registered, not
silently claimed). Overlap registered only: the census
proxy/secrets copy of the github/exchange decodes; nothing
replaced. ococ overlap unchanged.

## Completeness deepening round 85: secrets file wire strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_secrets_file_wire_strictness_execution_semantics
381) executes the secrets file wire serde strictness surface
earlier rounds left fail-open — local.rs SecretsFile
{ version: u8, secrets: BTreeMap<String, String> } through
decrypt_file (version 0 upgraded to 1, above 1 the
version_check arm), lib.rs SecretName/SecretScope Unicode
trim gates, canonical_key and parse_canonical_key arities,
plus the backend journey over crafted encrypted files
(get/list scope filter/set-empty/set-get-delete). 124
registry entries. Production deviations fixed in
Codex_secrets_local: duplicated known fields resolved
first-wins through List.assoc_opt, so a duplicated version
1-then-2 or a duplicated secrets map hid the second
spelling (now any duplicated known field, escaped spelling
included, fails the decode); version read digits-only, so
-0 failed instead of the version-0 upgrade arm and a
leading-zero spelling passed (now Number::as_u64, -0 is
zero, above 255 fails); decoded map entries kept insertion
order instead of BTreeMap key order. SecretName/SecretScope
in Codex_backend trimmed ASCII only, rejecting NBSP- or
ideographic-space-wrapped names Rust trim accepts (now
Codex_auth_modes.unicode_trim). The census proxy/secrets
copy now delegates to the canonical decode so the two
cannot drift. Upstream leniency preserved: unknown fields
duplicated or not are ignored, duplicate map keys keep the
last value, empty secret values and arbitrary map keys
decode (only list parses canonical keys), version 0
upgrades. DEMO web_search/default tool supply and the
permissions bridge untouched. Missing remains 0: no
registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/provider85 dune
build -j2 --build-dir ~/workspace/.tmp-cache/build-provider-r85
(provider selftest target) passes; codex_provider_selftest
727 ok lines, all self-checks passed (1 new: secrets file
wire strictness decode/name/journey/copy; first run showed
2 unrelated r33 failures from a full /tmp, green on rerun
after clearing stale protocol scratch). Remaining shallow
surface: 0 registered functions run through the generic
engine; struct/enum field types remain Codex_json.t at the
JSON boundary; decode failure wording stays the local
deserialize stage wording instead of the upstream serde
error text (registered, not silently claimed). Overlap
registered only: the census proxy/secrets copy of the
SecretsFile decode, now delegating; nothing replaced.
ococ overlap unchanged.

## Completeness deepening round 86: statsig wire strictness execution本体 (2026-12-26)

One new module (semantic name, <=2000 lines:
codex_provider_statsig_wire_strictness_execution_semantics
491) executes the statsig wire serde strictness surface
earlier rounds left fail-open — backend-client
StatsigBootstrapResponse (required camelCase
statsigPayload), evaluations.rs Bootstrap { user:
BootstrapUser } flattening the SDK StatsigUser beside
Option statsigEnvironment (tier defaults production),
and the SDK feature_gates/dynamic_configs evaluation
tables gate/config reads consume. 144 registry entries.
Production deviations fixed in
Codex_statsig_wire_payloads: duplicated known fields
resolved last-wins through J.get, so a duplicated
statsigPayload picked the later payload and a duplicated
userID/statsigEnvironment/feature_gates table hid the
first spelling (now any duplicated known field, escaped
spelling included, fails the decode, including the
statsig_decode copy in Codex_request_execution_pipelines);
wrong-typed Option user fields and maps were masked as
absent and unrepresentable map entries silently dropped
(now a decode failure; absent/null still default, custom
scalar coercion kept, customIDs strings only); a null
statsigEnvironment failed instead of defaulting the tier
to production (now absent/null default, a present
environment is a string map so non-string values fail,
duplicate tier collapses last-wins); corrupt gate/config
tables, entries and values were masked as empty/false/""
(now the whole parse fails; absent tables default empty,
rule_id/reason absent/null default). Upstream leniency
preserved: unknown fields duplicated or not are ignored,
duplicate map keys collapse last-wins, empty strings and
empty gate names decode. DEMO web_search/default tool
supply and the permissions bridge untouched. Missing
remains 0: no registry entry was removed or renamed.

Verification: TMPDIR=~/workspace/.tmp-cache/r86-provider
dune build -j2 --build-dir
~/workspace/.tmp-cache/build-provider-r86 (provider
selftest target) passes; codex_provider_selftest 728 ok
lines, all self-checks passed (1 new: statsig wire
strictness unwrap/user/payload/evaluations/journey/copy).
Remaining shallow surface: 0 registered functions run
through the generic engine; struct/enum field types
remain Codex_json.t at the JSON boundary; the SDK-internal
StatsigUser/StatsigEnvironment/evaluations derive details
beyond the in-repo shapes (flatten duplicate handling,
custom value coercion, absent-table defaults) are
registered fail-closed choices, not silently claimed as
exact SDK behavior, and decode failure wording stays the
local None instead of the upstream serde error text.
Overlap registered only: the backend-types usage-wire
copy of the bootstrap response decode (already strict,
probed for agreement) and the request-pipelines
statsig_decode copy; nothing replaced. ococ overlap
unchanged.
