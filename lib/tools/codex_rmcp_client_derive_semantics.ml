(* Completeness deepening round 22 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export layers are closed, so this round opens
   the derive layer -- every #[derive(...)] and
   #[cfg_attr(..., derive(...))] attribute, the
   trait surface each owning-crate type declares.
   Masked census over the 18 owning crates (upstream
   52baeae; string/comment/char-literal masked)
   finds 823 derive declarations (813 direct, 10
   cfg_attr(test, ...); 276 source files; 2,492
   trait slots over 19 distinct trait paths;
   owners 603 struct / 220 enum; Clone 526, Debug
   523, PartialEq 368, Eq 277, Deserialize 254,
   Serialize 203, Default 148, Copy 142), every one
   a single line at line start (after indent), so
   the denominator has no inline remainder.  This
   module bodies the rmcp-client share (141
   occurrences) semantic 1:1: each declaration is
   a real binding returning its source, attribute
   header verbatim, cfg condition ("" when direct),
   ordered trait paths, owner kind and owner
   declaration header verbatim (whitespace
   collapsed).  Nine identical (source, header,
   owner) triples in multi_agents_tests.rs are
   bodied as nine bindings.  Host effects stay
   with the caller via [run]'s check callback.
   ococ overlap: ococ has no derive surface;
   registered only, no replacement.  Private [use]
   imports and sibling attributes (serde/cfg) are
   later layers and are not claimed here. *)

type derive_decl = {
  source : string; header : string;
  condition : string; traits : string list;
  owner_kind : string; owner : string; }
let bodied_occurrences = 141
let run ~check decl = check decl
let count_kind kind decls =
  List.length (List.filter (fun d -> d.owner_kind = kind) decls)
let has_trait trait decl = List.mem trait decl.traits
let count_trait trait decls =
  List.length (List.filter (has_trait trait) decls)
let conditional decls =
  List.filter (fun d -> d.condition <> "") decls
let total_traits_of decls =
  List.fold_left (fun acc d -> acc + List.length d.traits) 0 decls
let owner_name decl =
  let o = decl.owner in
  let rec find kw i =
    let k = String.length kw in
    if i + k > String.length o then None
    else if String.sub o i k = kw then Some (i + k)
    else find kw (i + 1)
  in
  let start =
    match find "struct " 0 with
    | Some i -> i
    | None -> (match find "enum " 0 with Some i -> i | None -> 0)
  in
  let rec stop i =
    if i >= String.length o then i
    else
      match o.[i] with
      | ' ' | '<' | '(' | '{' | ';' -> i
      | _ -> stop (i + 1)
  in
  String.sub o start (stop start - start)
let find_owner name decls =
  List.filter (fun d -> owner_name d = name) decls


module RmcpClientSrcAuthStatus = struct
  let derive_o_auth_discovery_timeout () : derive_decl =
    { source = "rmcp-client/src/auth_status.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum OAuthDiscoveryTimeout {" }
  let derive_streamable_http_o_auth_discovery () : derive_decl =
    { source = "rmcp-client/src/auth_status.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct StreamableHttpOAuthDiscovery {" }
  let derive_mcp_login_requirement () : derive_decl =
    { source = "rmcp-client/src/auth_status.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum McpLoginRequirement {" }
  let derive_mcp_auth_state () : derive_decl =
    { source = "rmcp-client/src/auth_status.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum McpAuthState {" }
  let derive_recording_http_client () : derive_decl =
    { source = "rmcp-client/src/auth_status.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RecordingHttpClient {" }
  let all = [
    derive_o_auth_discovery_timeout (); derive_streamable_http_o_auth_discovery (); derive_mcp_login_requirement (); derive_mcp_auth_state ();
    derive_recording_http_client ();
  ]
end

module RmcpClientSrcElicitationClientService = struct
  let derive_open_ai_elicitation_request_params () : derive_decl =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "enum";
      owner = "enum OpenAiElicitationRequestParams {" }
  let derive_open_ai_form_request_params () : derive_decl =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct OpenAiFormRequestParams {" }
  let derive_elicitation_client_service () : derive_decl =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ElicitationClientService {" }
  let derive_verification_cancellations () : derive_decl =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct VerificationCancellations {" }
  let derive_create_elicitation_result_with_meta () : derive_decl =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[derive(Serialize)]"; condition = "";
      traits = ["Serialize"]; owner_kind = "struct";
      owner = "struct CreateElicitationResultWithMeta {" }
  let all = [
    derive_open_ai_elicitation_request_params (); derive_open_ai_form_request_params (); derive_elicitation_client_service (); derive_verification_cancellations ();
    derive_create_elicitation_result_with_meta ();
  ]
end

module RmcpClientSrcEmaAuth = struct
  let derive_ema_authorization_metadata () : derive_decl =
    { source = "rmcp-client/src/ema_auth.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct EmaAuthorizationMetadata {" }
  let all = [
    derive_ema_authorization_metadata ();
  ]
end

module RmcpClientSrcEmaAuthPolicy = struct
  let derive_ema_auth_failure () : derive_decl =
    { source = "rmcp-client/src/ema_auth_policy.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq, Eq, thiserror::Error)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"; "Eq"; "thiserror::Error"]; owner_kind = "enum";
      owner = "pub enum EmaAuthFailure {" }
  let derive_ema_invalid_grant_source () : derive_decl =
    { source = "rmcp-client/src/ema_auth_policy.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum EmaInvalidGrantSource {" }
  let derive_ema_credential_kind () : derive_decl =
    { source = "rmcp-client/src/ema_auth_policy.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum EmaCredentialKind {" }
  let derive_ema_error_detail () : derive_decl =
    { source = "rmcp-client/src/ema_auth_policy.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct EmaErrorDetail {" }
  let derive_ema_token_source_error () : derive_decl =
    { source = "rmcp-client/src/ema_auth_policy.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum EmaTokenSourceError {" }
  let all = [
    derive_ema_auth_failure (); derive_ema_invalid_grant_source (); derive_ema_credential_kind (); derive_ema_error_detail ();
    derive_ema_token_source_error ();
  ]
end

module RmcpClientSrcEmaClaims = struct
  let derive_jwt_header () : derive_decl =
    { source = "rmcp-client/src/ema_claims.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct JwtHeader {" }
  let derive_o_auth_resource () : derive_decl =
    { source = "rmcp-client/src/ema_claims.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "enum";
      owner = "enum OAuthResource {" }
  let derive_oidc_claims () : derive_decl =
    { source = "rmcp-client/src/ema_claims.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "pub(crate) struct OidcClaims {" }
  let all = [
    derive_jwt_header (); derive_o_auth_resource (); derive_oidc_claims ();
  ]
end

module RmcpClientSrcEmaExchange = struct
  let derive_ema_access_token () : derive_decl =
    { source = "rmcp-client/src/ema_exchange.rs";
      header = "#[derive(Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct EmaAccessToken {" }
  let all = [
    derive_ema_access_token ();
  ]
end

module RmcpClientSrcEmaHttpClient = struct
  let derive_ema_request_authority () : derive_decl =
    { source = "rmcp-client/src/ema_http_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct EmaRequestAuthority {" }
  let all = [
    derive_ema_request_authority ();
  ]
end

module RmcpClientSrcEmaHttpClientRegressionTests = struct
  let derive_request_mode () : derive_decl =
    { source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum RequestMode {" }
  let derive_pending_request () : derive_decl =
    { source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "struct PendingRequest {" }
  let derive_wait () : derive_decl =
    { source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum Wait {" }
  let all = [
    derive_request_mode (); derive_pending_request (); derive_wait ();
  ]
end

module RmcpClientSrcEmaResource = struct
  let derive_ema_resource_metadata () : derive_decl =
    { source = "rmcp-client/src/ema_resource.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct EmaResourceMetadata {" }
  let all = [
    derive_ema_resource_metadata ();
  ]
end

module RmcpClientSrcEnterpriseOauthLoginTests = struct
  let derive_test_keyring () : derive_decl =
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      header = "#[derive(Clone, Default)]"; condition = "";
      traits = ["Clone"; "Default"]; owner_kind = "struct";
      owner = "struct TestKeyring {" }
  let all = [
    derive_test_keyring ();
  ]
end

module RmcpClientSrcEventNotificationTransport = struct
  let derive_event_notification_sender () : derive_decl =
    { source = "rmcp-client/src/event_notification_transport.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct EventNotificationSender {" }
  let all = [
    derive_event_notification_sender ();
  ]
end

module RmcpClientSrcExecutorProcessTransport = struct
  let derive_line_buffer () : derive_decl =
    { source = "rmcp-client/src/executor_process_transport.rs";
      header = "#[cfg_attr(test, derive(Debug, PartialEq, Eq))]"; condition = "test";
      traits = ["Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "struct LineBuffer {" }
  let derive_line_too_long () : derive_decl =
    { source = "rmcp-client/src/executor_process_transport.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "struct LineTooLong {" }
  let all = [
    derive_line_buffer (); derive_line_too_long ();
  ]
end

module RmcpClientSrcHttpClientAdapter = struct
  let derive_streamable_http_redirect_mode () : derive_decl =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum StreamableHttpRedirectMode {" }
  let derive_http_handshake () : derive_decl =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[derive(Clone, Copy, Default)]"; condition = "";
      traits = ["Clone"; "Copy"; "Default"]; owner_kind = "struct";
      owner = "pub(crate) struct HttpHandshake {" }
  let derive_streamable_http_client_adapter () : derive_decl =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct StreamableHttpClientAdapter {" }
  let derive_streamable_http_client_adapter_error () : derive_decl =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[derive(Debug, thiserror::Error)]"; condition = "";
      traits = ["Debug"; "thiserror::Error"]; owner_kind = "enum";
      owner = "pub(crate) enum StreamableHttpClientAdapterError {" }
  let all = [
    derive_streamable_http_redirect_mode (); derive_http_handshake (); derive_streamable_http_client_adapter (); derive_streamable_http_client_adapter_error ();
  ]
end

module RmcpClientSrcHttpClientAdapterTests = struct
  let derive_recovery_handshake () : derive_decl =
    { source = "rmcp-client/src/http_client_adapter_tests.rs";
      header = "#[derive(Clone, Copy, Default, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Default"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "enum RecoveryHandshake {" }
  let derive_reply404_fixture_config () : derive_decl =
    { source = "rmcp-client/src/http_client_adapter_tests.rs";
      header = "#[derive(Clone, Copy, Default)]"; condition = "";
      traits = ["Clone"; "Copy"; "Default"]; owner_kind = "struct";
      owner = "struct Reply404FixtureConfig {" }
  let all = [
    derive_recovery_handshake (); derive_reply404_fixture_config ();
  ]
end

module RmcpClientSrcHttpClientRedirectTests = struct
  let derive_recording_redirect_http_client () : derive_decl =
    { source = "rmcp-client/src/http_client_redirect_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RecordingRedirectHttpClient {" }
  let all = [
    derive_recording_redirect_http_client ();
  ]
end

module RmcpClientSrcLoggingClientHandler = struct
  let derive_logging_client_handler () : derive_decl =
    { source = "rmcp-client/src/logging_client_handler.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct LoggingClientHandler {" }
  let all = [
    derive_logging_client_handler ();
  ]
end

module RmcpClientSrcOauth = struct
  let derive_enabled_store_mode () : derive_decl =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[derive(Debug, Clone, Copy)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"]; owner_kind = "enum";
      owner = "pub(crate) enum EnabledStoreMode {" }
  let derive_stored_o_auth_tokens () : derive_decl =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "Deserialize"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct StoredOAuthTokens {" }
  let derive_stored_o_auth_credential_snapshot () : derive_decl =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub struct StoredOAuthCredentialSnapshot {" }
  let derive_wrapped_o_auth_token_response () : derive_decl =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[derive(Debug, Clone, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WrappedOAuthTokenResponse(pub OAuthTokenResponse);" }
  let derive_stored_o_auth_token_status () : derive_decl =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[derive(Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(crate) enum StoredOAuthTokenStatus {" }
  let derive_o_auth_keyring_load_error () : derive_decl =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[derive(Debug, thiserror::Error)]"; condition = "";
      traits = ["Debug"; "thiserror::Error"]; owner_kind = "enum";
      owner = "enum OAuthKeyringLoadError {" }
  let derive_o_auth_persistor () : derive_decl =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct OAuthPersistor {" }
  let derive_fallback_token_entry () : derive_decl =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[derive(Debug, Clone, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "struct FallbackTokenEntry {" }
  let all = [
    derive_enabled_store_mode (); derive_stored_o_auth_tokens (); derive_stored_o_auth_credential_snapshot (); derive_wrapped_o_auth_token_response ();
    derive_stored_o_auth_token_status (); derive_o_auth_keyring_load_error (); derive_o_auth_persistor (); derive_fallback_token_entry ();
  ]
end

module RmcpClientSrcOauthCallback = struct
  let derive_mcp_o_auth_callback_mode () : derive_decl =
    { source = "rmcp-client/src/oauth_callback.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum McpOAuthCallbackMode {" }
  let all = [
    derive_mcp_o_auth_callback_mode ();
  ]
end

module RmcpClientSrcOauthClientCredentials = struct
  let derive_o_auth_client_credentials () : derive_decl =
    { source = "rmcp-client/src/oauth_client_credentials.rs";
      header = "#[derive(Debug, Default)]"; condition = "";
      traits = ["Debug"; "Default"]; owner_kind = "struct";
      owner = "pub(crate) struct OAuthClientCredentials {" }
  let all = [
    derive_o_auth_client_credentials ();
  ]
end

module RmcpClientSrcOauthClientRegistration = struct
  let derive_mcp_o_auth_client_registration () : derive_decl =
    { source = "rmcp-client/src/oauth_client_registration.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"; "Default"]; owner_kind = "enum";
      owner = "pub enum McpOAuthClientRegistration {" }
  let all = [
    derive_mcp_o_auth_client_registration ();
  ]
end

module RmcpClientSrcOauthHttpClient = struct
  let derive_o_auth_http_client_adapter_error () : derive_decl =
    { source = "rmcp-client/src/oauth_http_client.rs";
      header = "#[derive(Debug, thiserror::Error)]"; condition = "";
      traits = ["Debug"; "thiserror::Error"]; owner_kind = "enum";
      owner = "pub(super) enum OAuthHttpClientAdapterError {" }
  let derive_o_auth_http_client_adapter () : derive_decl =
    { source = "rmcp-client/src/oauth_http_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct OAuthHttpClientAdapter {" }
  let all = [
    derive_o_auth_http_client_adapter_error (); derive_o_auth_http_client_adapter ();
  ]
end

module RmcpClientSrcOauthRefreshMode = struct
  let derive_mcp_o_auth_refresh_mode () : derive_decl =
    { source = "rmcp-client/src/oauth_refresh_mode.rs";
      header = "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum McpOAuthRefreshMode {" }
  let all = [
    derive_mcp_o_auth_refresh_mode ();
  ]
end

module RmcpClientSrcParentSocket = struct
  let derive_parent_socket () : derive_decl =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ParentSocket {" }
  let all = [
    derive_parent_socket ();
  ]
end

module RmcpClientSrcParentSocketWindows = struct
  let derive_host_identity () : derive_decl =
    { source = "rmcp-client/src/parent_socket_windows.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct HostIdentity {" }
  let derive_host_process () : derive_decl =
    { source = "rmcp-client/src/parent_socket_windows.rs";
      header = "#[derive(Debug, Clone, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Deserialize"]; owner_kind = "struct";
      owner = "pub(super) struct HostProcess {" }
  let all = [
    derive_host_identity (); derive_host_process ();
  ]
end

module RmcpClientSrcPerformOauthLogin = struct
  let derive_o_auth_login_purpose () : derive_decl =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "pub(crate) enum OAuthLoginPurpose {" }
  let derive_o_auth_provider_error () : derive_decl =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct OAuthProviderError {" }
  let derive_oauth_callback_result () : derive_decl =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "struct OauthCallbackResult {" }
  let derive_callback_result () : derive_decl =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "enum";
      owner = "enum CallbackResult {" }
  let derive_callback_outcome () : derive_decl =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[derive(Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "enum CallbackOutcome {" }
  let derive_recording_http_client () : derive_decl =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RecordingHttpClient {" }
  let all = [
    derive_o_auth_login_purpose (); derive_o_auth_provider_error (); derive_oauth_callback_result (); derive_callback_result ();
    derive_callback_outcome (); derive_recording_http_client ();
  ]
end

module RmcpClientSrcProtocolMode = struct
  let derive_mcp_protocol_mode () : derive_decl =
    { source = "rmcp-client/src/protocol_mode.rs";
      header = "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum McpProtocolMode {" }
  let all = [
    derive_mcp_protocol_mode ();
  ]
end

module RmcpClientSrcRecoveryHandshakeCleanup = struct
  let derive_recovery_handshake_cleanup () : derive_decl =
    { source = "rmcp-client/src/recovery_handshake_cleanup.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct RecoveryHandshakeCleanup {" }
  let derive_state () : derive_decl =
    { source = "rmcp-client/src/recovery_handshake_cleanup.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct State {" }
  let derive_allocation () : derive_decl =
    { source = "rmcp-client/src/recovery_handshake_cleanup.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct Allocation {" }
  let all = [
    derive_recovery_handshake_cleanup (); derive_state (); derive_allocation ();
  ]
end

module RmcpClientSrcRequestCancellation = struct
  let derive_request_scope () : derive_decl =
    { source = "rmcp-client/src/request_cancellation.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct RequestScope {" }
  let derive_request_cancellation () : derive_decl =
    { source = "rmcp-client/src/request_cancellation.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "pub(crate) enum RequestCancellation {" }
  let all = [
    derive_request_scope (); derive_request_cancellation ();
  ]
end

module RmcpClientSrcRequestHook = struct
  let derive_metadata_edit () : derive_decl =
    { source = "rmcp-client/src/request_hook.rs";
      header = "#[derive(Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum MetadataEdit {" }
  let derive_mcp_request_edits () : derive_decl =
    { source = "rmcp-client/src/request_hook.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub struct McpRequestEdits {" }
  let derive_mcp_request_hook_provider () : derive_decl =
    { source = "rmcp-client/src/request_hook.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct McpRequestHookProvider(Arc<dyn McpRequestHook>);" }
  let all = [
    derive_metadata_edit (); derive_mcp_request_edits (); derive_mcp_request_hook_provider ();
  ]
end

module RmcpClientSrcRequestHookTests = struct
  let derive_prepare_once () : derive_decl =
    { source = "rmcp-client/src/request_hook_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct PrepareOnce(AtomicUsize);" }
  let all = [
    derive_prepare_once ();
  ]
end

module RmcpClientSrcRequestInput = struct
  let derive_required_input () : derive_decl =
    { source = "rmcp-client/src/request_input.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct RequiredInput {" }
  let all = [
    derive_required_input ();
  ]
end

module RmcpClientSrcRmcpClient = struct
  let derive_initialize_mode () : derive_decl =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum InitializeMode {" }
  let derive_streamable_http_bearer_token () : derive_decl =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "enum";
      owner = "pub enum StreamableHttpBearerToken {" }
  let derive_transport_recipe () : derive_decl =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "enum";
      owner = "enum TransportRecipe {" }
  let derive_initialize_context () : derive_decl =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct InitializeContext {" }
  let derive_elicitation_pause_state () : derive_decl =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ElicitationPauseState {" }
  let derive_tool_call_timeout () : derive_decl =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[derive(Clone, Copy, Debug)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"]; owner_kind = "enum";
      owner = "pub enum ToolCallTimeout {" }
  let derive_client_operation_error () : derive_decl =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[derive(Debug, thiserror::Error)]"; condition = "";
      traits = ["Debug"; "thiserror::Error"]; owner_kind = "enum";
      owner = "pub(crate) enum ClientOperationError {" }
  let derive_elicitation () : derive_decl =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[derive(Debug, Clone, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum Elicitation {" }
  let derive_elicitation_response () : derive_decl =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ElicitationResponse {" }
  let all = [
    derive_initialize_mode (); derive_streamable_http_bearer_token (); derive_transport_recipe (); derive_initialize_context ();
    derive_elicitation_pause_state (); derive_tool_call_timeout (); derive_client_operation_error (); derive_elicitation ();
    derive_elicitation_response ();
  ]
end

module RmcpClientSrcStdioServerLauncher = struct
  let derive_stdio_server_command () : derive_decl =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct StdioServerCommand {" }
  let derive_stdio_process_ref () : derive_decl =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(super) struct StdioProcessRef {" }
  let derive_local_stdio_server_launcher () : derive_decl =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct LocalStdioServerLauncher {" }
  let derive_kill_process_group_on_drop () : derive_decl =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct KillProcessGroupOnDrop(Arc<Mutex<Option<Box<Child>>>>);" }
  let derive_stdio_termination () : derive_decl =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "pub(super) enum StdioTermination {" }
  let derive_executor_stdio_server_launcher () : derive_decl =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct ExecutorStdioServerLauncher {" }
  let all = [
    derive_stdio_server_command (); derive_stdio_process_ref (); derive_local_stdio_server_launcher (); derive_kill_process_group_on_drop ();
    derive_stdio_termination (); derive_executor_stdio_server_launcher ();
  ]
end

module RmcpClientSrcStreamableHttpRetry = struct
  let derive_handshake_error () : derive_decl =
    { source = "rmcp-client/src/streamable_http_retry.rs";
      header = "#[derive(Debug, thiserror::Error)]"; condition = "";
      traits = ["Debug"; "thiserror::Error"]; owner_kind = "struct";
      owner = "pub(crate) struct HandshakeError {" }
  let all = [
    derive_handshake_error ();
  ]
end

module RmcpClientSrcToolListChanges = struct
  let derive_tool_list_revision () : derive_decl =
    { source = "rmcp-client/src/tool_list_changes.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct ToolListRevision(pub(crate) Arc<AtomicU64>);" }
  let all = [
    derive_tool_list_revision ();
  ]
end

module RmcpClientSrcToolTask = struct
  let derive_task_options () : derive_decl =
    { source = "rmcp-client/src/tool_task.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct TaskOptions {" }
  let derive_poll_schedule () : derive_decl =
    { source = "rmcp-client/src/tool_task.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct PollSchedule {" }
  let all = [
    derive_task_options (); derive_poll_schedule ();
  ]
end

module RmcpClientSrcTraceContext = struct
  let derive_mcp_request_trace () : derive_decl =
    { source = "rmcp-client/src/trace_context.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct McpRequestTrace {" }
  let all = [
    derive_mcp_request_trace ();
  ]
end

module RmcpClientSrcUserVerification = struct
  let derive_user_verification_reason () : derive_decl =
    { source = "rmcp-client/src/user_verification.rs";
      header = "#[derive(Clone, Copy, Deserialize, Serialize)]"; condition = "";
      traits = ["Clone"; "Copy"; "Deserialize"; "Serialize"]; owner_kind = "enum";
      owner = "pub enum UserVerificationReason {" }
  let derive_request_params () : derive_decl =
    { source = "rmcp-client/src/user_verification.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct RequestParams {" }
  let derive_proof () : derive_decl =
    { source = "rmcp-client/src/user_verification.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct Proof<'a> {" }
  let all = [
    derive_user_verification_reason (); derive_request_params (); derive_proof ();
  ]
end

module RmcpClientSrcWwwAuthenticate = struct
  let derive_insufficient_scope_challenge () : derive_decl =
    { source = "rmcp-client/src/www_authenticate.rs";
      header = "#[derive(Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub(crate) struct InsufficientScopeChallenge {" }
  let derive_bearer_insufficient_scope () : derive_decl =
    { source = "rmcp-client/src/www_authenticate.rs";
      header = "#[derive(Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "struct BearerInsufficientScope {" }
  let derive_parameter () : derive_decl =
    { source = "rmcp-client/src/www_authenticate.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "enum";
      owner = "enum Parameter {" }
  let derive_bearer_challenge () : derive_decl =
    { source = "rmcp-client/src/www_authenticate.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct BearerChallenge {" }
  let all = [
    derive_insufficient_scope_challenge (); derive_bearer_insufficient_scope (); derive_parameter (); derive_bearer_challenge ();
  ]
end

module RmcpClientSrcBinRmcpTestServer = struct
  let derive_test_tool_server () : derive_decl =
    { source = "rmcp-client/src/bin/rmcp_test_server.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct TestToolServer {" }
  let derive_echo_args () : derive_decl =
    { source = "rmcp-client/src/bin/rmcp_test_server.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct EchoArgs {" }
  let all = [
    derive_test_tool_server (); derive_echo_args ();
  ]
end

module RmcpClientSrcBinTestStdioServer = struct
  let derive_test_tool_server () : derive_decl =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct TestToolServer {" }
  let derive_echo_args () : derive_decl =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct EchoArgs {" }
  let derive_js_args () : derive_decl =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct JsArgs {" }
  let derive_sync_barrier_args () : derive_decl =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SyncBarrierArgs {" }
  let derive_sync_args () : derive_decl =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct SyncArgs {" }
  let derive_image_scenario () : derive_decl =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[derive(Deserialize, Debug)]"; condition = "";
      traits = ["Deserialize"; "Debug"]; owner_kind = "enum";
      owner = "enum ImageScenario {" }
  let derive_image_scenario_args () : derive_decl =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[derive(Deserialize, Debug)]"; condition = "";
      traits = ["Deserialize"; "Debug"]; owner_kind = "struct";
      owner = "struct ImageScenarioArgs {" }
  let all = [
    derive_test_tool_server (); derive_echo_args (); derive_js_args (); derive_sync_barrier_args ();
    derive_sync_args (); derive_image_scenario (); derive_image_scenario_args ();
  ]
end

module RmcpClientSrcBinTestStreamableHttpServer = struct
  let derive_test_tool_server () : derive_decl =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct TestToolServer {" }
  let derive_post_failure_state () : derive_decl =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      header = "#[derive(Clone, Default)]"; condition = "";
      traits = ["Clone"; "Default"]; owner_kind = "struct";
      owner = "struct PostFailureState {" }
  let derive_armed_failure_target () : derive_decl =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      header = "#[derive(Clone, Copy, Debug)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"]; owner_kind = "enum";
      owner = "enum ArmedFailureTarget {" }
  let derive_armed_failure () : derive_decl =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "struct ArmedFailure {" }
  let derive_arm_session_post_failure_request () : derive_decl =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct ArmSessionPostFailureRequest {" }
  let derive_echo_args () : derive_decl =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct EchoArgs {" }
  let all = [
    derive_test_tool_server (); derive_post_failure_state (); derive_armed_failure_target (); derive_armed_failure ();
    derive_arm_session_post_failure_request (); derive_echo_args ();
  ]
end

module RmcpClientSrcOauthCredentialStore = struct
  let derive_o_auth_credential_store () : derive_decl =
    { source = "rmcp-client/src/oauth/credential_store.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct OAuthCredentialStore<K = DefaultKeyringStore> {" }
  let all = [
    derive_o_auth_credential_store ();
  ]
end

module RmcpClientSrcOauthEmaIdentity = struct
  let derive_ema_credential_snapshot () : derive_decl =
    { source = "rmcp-client/src/oauth/ema_identity.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct EmaCredentialSnapshot {" }
  let all = [
    derive_ema_credential_snapshot ();
  ]
end

module RmcpClientSrcOauthEmaIdentityTests = struct
  let derive_tracing_keyring_store () : derive_decl =
    { source = "rmcp-client/src/oauth/ema_identity_tests.rs";
      header = "#[derive(Clone, Debug, Default)]"; condition = "";
      traits = ["Clone"; "Debug"; "Default"]; owner_kind = "struct";
      owner = "struct TracingKeyringStore(MockKeyringStore);" }
  let all = [
    derive_tracing_keyring_store ();
  ]
end

module RmcpClientSrcOauthEnterpriseGeneration = struct
  let derive_enterprise_o_auth_generation () : derive_decl =
    { source = "rmcp-client/src/oauth/enterprise_generation.rs";
      header = "#[derive(Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub(crate) struct EnterpriseOAuthGeneration([u8; 32]);" }
  let all = [
    derive_enterprise_o_auth_generation ();
  ]
end

module RmcpClientSrcOauthResolvedStore = struct
  let derive_resolved_o_auth_credential_store () : derive_decl =
    { source = "rmcp-client/src/oauth/resolved_store.rs";
      header = "#[derive(Debug, Clone, Copy)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"]; owner_kind = "struct";
      owner = "pub(crate) struct ResolvedOAuthCredentialStore {" }
  let derive_backend () : derive_decl =
    { source = "rmcp-client/src/oauth/resolved_store.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(super) enum Backend {" }
  let derive_resolved_o_auth_tokens () : derive_decl =
    { source = "rmcp-client/src/oauth/resolved_store.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct ResolvedOAuthTokens {" }
  let all = [
    derive_resolved_o_auth_credential_store (); derive_backend (); derive_resolved_o_auth_tokens ();
  ]
end

module RmcpClientSrcOauthRuntime = struct
  let derive_o_auth_runtime () : derive_decl =
    { source = "rmcp-client/src/oauth/runtime.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "enum";
      owner = "pub(crate) enum OAuthRuntime {" }
  let all = [
    derive_o_auth_runtime ();
  ]
end

module RmcpClientSrcOauthStoreLock = struct
  let derive_o_auth_store () : derive_decl =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[derive(Clone, Copy, Debug)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"]; owner_kind = "enum";
      owner = "pub(super) enum OAuthStore {" }
  let derive_o_auth_store_lock_mode () : derive_decl =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[derive(Clone, Copy, Debug)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"]; owner_kind = "enum";
      owner = "enum OAuthStoreLockMode {" }
  let derive_o_auth_store_write_operation () : derive_decl =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[derive(Clone, Copy, Debug)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"]; owner_kind = "enum";
      owner = "pub(super) enum OAuthStoreWriteOperation {" }
  let derive_o_auth_store_lock_failure () : derive_decl =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[derive(Debug, thiserror::Error)]"; condition = "";
      traits = ["Debug"; "thiserror::Error"]; owner_kind = "enum";
      owner = "pub(super) enum OAuthStoreLockFailure {" }
  let all = [
    derive_o_auth_store (); derive_o_auth_store_lock_mode (); derive_o_auth_store_write_operation (); derive_o_auth_store_lock_failure ();
  ]
end

module RmcpClientSrcOauthTestSupport = struct
  let derive_read_outcome () : derive_decl =
    { source = "rmcp-client/src/oauth/test_support.rs";
      header = "#[derive(Clone, Copy, Debug)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"]; owner_kind = "enum";
      owner = "pub(crate) enum ReadOutcome {" }
  let derive_gated_keyring_store () : derive_decl =
    { source = "rmcp-client/src/oauth/test_support.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct GatedKeyringStore {" }
  let all = [
    derive_read_outcome (); derive_gated_keyring_store ();
  ]
end

module RmcpClientSrcOauthTransport = struct
  let derive_o_auth_streamable_http_client () : derive_decl =
    { source = "rmcp-client/src/oauth/transport.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct OAuthStreamableHttpClient {" }
  let all = [
    derive_o_auth_streamable_http_client ();
  ]
end

module RmcpClientTestsForeignStdioCwd = struct
  let derive_recording_exec_backend () : derive_decl =
    { source = "rmcp-client/tests/foreign_stdio_cwd.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RecordingExecBackend {" }
  let all = [
    derive_recording_exec_backend ();
  ]
end

module RmcpClientTestsMcp2026MessageLimits = struct
  let derive_oversized_http_response () : derive_decl =
    { source = "rmcp-client/tests/mcp_2026_message_limits.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "enum OversizedHttpResponse {" }
  let all = [
    derive_oversized_http_response ();
  ]
end

module RmcpClientTestsMcp2026OauthDiscovery = struct
  let derive_authorization_metadata_issuer () : derive_decl =
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum AuthorizationMetadataIssuer {" }
  let derive_metadata_delivery () : derive_decl =
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum MetadataDelivery {" }
  let all = [
    derive_authorization_metadata_issuer (); derive_metadata_delivery ();
  ]
end

module RmcpClientTestsMcpEvents = struct
  let derive_revocable_auth () : derive_decl =
    { source = "rmcp-client/tests/mcp_events.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RevocableAuth {" }
  let all = [
    derive_revocable_auth ();
  ]
end

module RmcpClientTestsStdioStderrCleanup = struct
  let derive_test_log_writer () : derive_decl =
    { source = "rmcp-client/tests/stdio_stderr_cleanup.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct TestLogWriter(Arc<Mutex<Vec<u8>>>);" }
  let all = [
    derive_test_log_writer ();
  ]
end

module RmcpClientTestsStreamableHttpOauthStartup = struct
  let derive_o_auth_startup_scenario () : derive_decl =
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum OAuthStartupScenario {" }
  let derive_issuer_mismatch_access_token () : derive_decl =
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum IssuerMismatchAccessToken {" }
  let all = [
    derive_o_auth_startup_scenario (); derive_issuer_mismatch_access_token ();
  ]
end

module RmcpClientTestsStreamableHttpOauthStorePinning = struct
  let derive_recording_http_client () : derive_decl =
    { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct RecordingHttpClient {" }
  let derive_test_keyring_state () : derive_decl =
    { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs";
      header = "#[derive(Debug, Default)]"; condition = "";
      traits = ["Debug"; "Default"]; owner_kind = "struct";
      owner = "struct TestKeyringState {" }
  let derive_test_credential () : derive_decl =
    { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "struct TestCredential {" }
  let derive_test_credential_builder () : derive_decl =
    { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "struct TestCredentialBuilder {" }
  let all = [
    derive_recording_http_client (); derive_test_keyring_state (); derive_test_credential (); derive_test_credential_builder ();
  ]
end

module RmcpClientTestsStreamableHttpRecovery = struct
  let derive_fail_first_initialize_http_client () : derive_decl =
    { source = "rmcp-client/tests/streamable_http_recovery.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct FailFirstInitializeHttpClient {" }
  let all = [
    derive_fail_first_initialize_http_client ();
  ]
end

let all_decls =
  RmcpClientSrcAuthStatus.all @ RmcpClientSrcElicitationClientService.all @ RmcpClientSrcEmaAuth.all @ RmcpClientSrcEmaAuthPolicy.all @ RmcpClientSrcEmaClaims.all @ RmcpClientSrcEmaExchange.all @ RmcpClientSrcEmaHttpClient.all @ RmcpClientSrcEmaHttpClientRegressionTests.all @ RmcpClientSrcEmaResource.all @ RmcpClientSrcEnterpriseOauthLoginTests.all @ RmcpClientSrcEventNotificationTransport.all @ RmcpClientSrcExecutorProcessTransport.all @ RmcpClientSrcHttpClientAdapter.all @ RmcpClientSrcHttpClientAdapterTests.all @ RmcpClientSrcHttpClientRedirectTests.all @ RmcpClientSrcLoggingClientHandler.all @ RmcpClientSrcOauth.all @ RmcpClientSrcOauthCallback.all @ RmcpClientSrcOauthClientCredentials.all @ RmcpClientSrcOauthClientRegistration.all @ RmcpClientSrcOauthHttpClient.all @ RmcpClientSrcOauthRefreshMode.all @ RmcpClientSrcParentSocket.all @ RmcpClientSrcParentSocketWindows.all @ RmcpClientSrcPerformOauthLogin.all @ RmcpClientSrcProtocolMode.all @ RmcpClientSrcRecoveryHandshakeCleanup.all @ RmcpClientSrcRequestCancellation.all @ RmcpClientSrcRequestHook.all @ RmcpClientSrcRequestHookTests.all @ RmcpClientSrcRequestInput.all @ RmcpClientSrcRmcpClient.all @ RmcpClientSrcStdioServerLauncher.all @ RmcpClientSrcStreamableHttpRetry.all @ RmcpClientSrcToolListChanges.all @ RmcpClientSrcToolTask.all @ RmcpClientSrcTraceContext.all @ RmcpClientSrcUserVerification.all @ RmcpClientSrcWwwAuthenticate.all @ RmcpClientSrcBinRmcpTestServer.all @ RmcpClientSrcBinTestStdioServer.all @ RmcpClientSrcBinTestStreamableHttpServer.all @ RmcpClientSrcOauthCredentialStore.all @ RmcpClientSrcOauthEmaIdentity.all @ RmcpClientSrcOauthEmaIdentityTests.all @ RmcpClientSrcOauthEnterpriseGeneration.all @ RmcpClientSrcOauthResolvedStore.all @ RmcpClientSrcOauthRuntime.all @ RmcpClientSrcOauthStoreLock.all @ RmcpClientSrcOauthTestSupport.all @ RmcpClientSrcOauthTransport.all @ RmcpClientTestsForeignStdioCwd.all @ RmcpClientTestsMcp2026MessageLimits.all @ RmcpClientTestsMcp2026OauthDiscovery.all @ RmcpClientTestsMcpEvents.all @ RmcpClientTestsStdioStderrCleanup.all @ RmcpClientTestsStreamableHttpOauthStartup.all @ RmcpClientTestsStreamableHttpOauthStorePinning.all @ RmcpClientTestsStreamableHttpRecovery.all
let total_traits = total_traits_of all_decls
