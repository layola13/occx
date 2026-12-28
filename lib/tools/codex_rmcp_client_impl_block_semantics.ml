(* Completeness deepening round 19 (2026-12-25, tools
   line): remaining named surface is 0 and the fn and
   non-fn item layers are closed, so this round opens
   the impl-block layer.  Masked census over the 18
   owning crates (upstream 52baeae; registry/selftest/
   named-surface text excluded) finds 1,045 line-start
   impl tokens: 2 are impl-Trait return types, leaving
   1,043 impl blocks (525 trait, 518 inherent, 10 with
   where clauses, 6 cfg-gated, 35 empty marker/default
   impls, one macro_rules template pair), every header
   absent verbatim from occx/lib/tools body text.  This
   module bodies the rmcp-client share (224 occurrences)
   semantic 1:1: each impl is a real binding returning
   its source, kind, trait, self type, where clause,
   attributes, declaration header verbatim (whitespace
   outside string literals collapsed) and ordered
   direct members with visibility/qualifiers (2,989 fn,
   20 associated type, 3 associated const across all
   modules; member bodies were bodied in earlier fn
   rounds).  Host effects stay with the caller via
   [run]'s check callback.  ococ overlap: ococ has no
   impl-block surface; registered only, no
   replacement. *)

type impl_kind = Trait | Inherent
type impl_block = {
  source : string; kind : impl_kind; trait_name : string;
  self_type : string; where_clause : string;
  attributes : string list; header : string;
  members : string list; }
let bodied_occurrences = 224
let run ~check block = check block
let count_kind kind blocks =
  List.length (List.filter (fun b -> b.kind = kind) blocks)
let trait_impls blocks =
  List.filter (fun b -> b.kind = Trait) blocks
let inherent_impls blocks =
  List.filter (fun b -> b.kind = Inherent) blocks
let find_self self_type blocks =
  List.filter (fun b -> b.self_type = self_type) blocks
let find_trait trait_name blocks =
  List.filter (fun b -> b.trait_name = trait_name) blocks
let has_member block member = List.mem member block.members
let is_empty block = block.members = []
let total_members_of blocks =
  List.fold_left (fun acc b -> acc + List.length b.members) 0 blocks


module RmcpClientSrcAuthStatus = struct
  let impl_o_auth_discovery_timeout () : impl_block =
    { source = "rmcp-client/src/auth_status.rs"; kind = Inherent; trait_name = ""; self_type = "OAuthDiscoveryTimeout"; where_clause = "";
      attributes = []; header = "impl OAuthDiscoveryTimeout"; members = ["pub const LOCAL"] }
  let from_for_mcp_auth_status () : impl_block =
    { source = "rmcp-client/src/auth_status.rs"; kind = Trait; trait_name = "From<McpAuthState>"; self_type = "McpAuthStatus"; where_clause = "";
      attributes = []; header = "impl From<McpAuthState> for McpAuthStatus"; members = ["fn from"] }
  let drop_for_test_server () : impl_block =
    { source = "rmcp-client/src/auth_status.rs"; kind = Trait; trait_name = "Drop"; self_type = "TestServer"; where_clause = "";
      attributes = []; header = "impl Drop for TestServer"; members = ["fn drop"] }
  let http_client_for_recording_http_client () : impl_block =
    { source = "rmcp-client/src/auth_status.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "RecordingHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for RecordingHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let impl_env_var_guard () : impl_block =
    { source = "rmcp-client/src/auth_status.rs"; kind = Inherent; trait_name = ""; self_type = "EnvVarGuard"; where_clause = "";
      attributes = []; header = "impl EnvVarGuard"; members = ["fn set"] }
  let drop_for_env_var_guard () : impl_block =
    { source = "rmcp-client/src/auth_status.rs"; kind = Trait; trait_name = "Drop"; self_type = "EnvVarGuard"; where_clause = "";
      attributes = []; header = "impl Drop for EnvVarGuard"; members = ["fn drop"] }
  let all = [
    impl_o_auth_discovery_timeout (); from_for_mcp_auth_status (); drop_for_test_server (); http_client_for_recording_http_client ();
    impl_env_var_guard (); drop_for_env_var_guard ();
  ]
end

module RmcpClientSrcBoundedStdioTransport = struct
  let impl_bounded_stdio_transport () : impl_block =
    { source = "rmcp-client/src/bounded_stdio_transport.rs"; kind = Inherent; trait_name = ""; self_type = "BoundedStdioTransport"; where_clause = "";
      attributes = []; header = "impl BoundedStdioTransport"; members = ["pub(super) fn new"; "pub(super) fn into_legacy_pipes"; "async fn receive_message"; "fn decode_pending_message"] }
  let transport_for_bounded_stdio_transport () : impl_block =
    { source = "rmcp-client/src/bounded_stdio_transport.rs"; kind = Trait; trait_name = "Transport<RoleClient>"; self_type = "BoundedStdioTransport"; where_clause = "";
      attributes = []; header = "impl Transport<RoleClient> for BoundedStdioTransport"; members = ["type Error"; "fn send"; "fn receive"; "async fn close"] }
  let all = [
    impl_bounded_stdio_transport (); transport_for_bounded_stdio_transport ();
  ]
end

module RmcpClientSrcElicitationClientService = struct
  let drop_for_pending_verification () : impl_block =
    { source = "rmcp-client/src/elicitation_client_service.rs"; kind = Trait; trait_name = "Drop"; self_type = "PendingVerification"; where_clause = "";
      attributes = []; header = "impl Drop for PendingVerification"; members = ["fn drop"] }
  let impl_elicitation_client_service () : impl_block =
    { source = "rmcp-client/src/elicitation_client_service.rs"; kind = Inherent; trait_name = ""; self_type = "ElicitationClientService"; where_clause = "";
      attributes = []; header = "impl ElicitationClientService"; members = ["pub(crate) fn for_request"; "pub(crate) fn new"; "async fn create_elicitation"] }
  let service_for_elicitation_client_service () : impl_block =
    { source = "rmcp-client/src/elicitation_client_service.rs"; kind = Trait; trait_name = "Service<RoleClient>"; self_type = "ElicitationClientService"; where_clause = "";
      attributes = []; header = "impl Service<RoleClient> for ElicitationClientService"; members = ["async fn handle_request"; "async fn handle_notification"; "fn get_info"] }
  let all = [
    drop_for_pending_verification (); impl_elicitation_client_service (); service_for_elicitation_client_service ();
  ]
end

module RmcpClientSrcEmaAuth = struct
  let from_for_ema_discovery_request () : impl_block =
    { source = "rmcp-client/src/ema_auth.rs"; kind = Trait; trait_name = "From<&EmaAuthTokenExchangeRequest<'a, L>>"; self_type = "EmaDiscoveryRequest<'a>"; where_clause = "";
      attributes = []; header = "impl<'a, L> From<&EmaAuthTokenExchangeRequest<'a, L>> for EmaDiscoveryRequest<'a>"; members = ["fn from"] }
  let all = [
    from_for_ema_discovery_request ();
  ]
end

module RmcpClientSrcEmaAuthPolicy = struct
  let impl_ema_error_detail () : impl_block =
    { source = "rmcp-client/src/ema_auth_policy.rs"; kind = Inherent; trait_name = ""; self_type = "EmaErrorDetail"; where_clause = "";
      attributes = []; header = "impl EmaErrorDetail"; members = ["pub fn new"; "pub fn from_error"] }
  let display_for_ema_error_detail () : impl_block =
    { source = "rmcp-client/src/ema_auth_policy.rs"; kind = Trait; trait_name = "std::fmt::Display"; self_type = "EmaErrorDetail"; where_clause = "";
      attributes = []; header = "impl std::fmt::Display for EmaErrorDetail"; members = ["fn fmt"] }
  let error_for_ema_error_detail () : impl_block =
    { source = "rmcp-client/src/ema_auth_policy.rs"; kind = Trait; trait_name = "std::error::Error"; self_type = "EmaErrorDetail"; where_clause = "";
      attributes = []; header = "impl std::error::Error for EmaErrorDetail"; members = [] }
  let impl_ema_token_source_error () : impl_block =
    { source = "rmcp-client/src/ema_auth_policy.rs"; kind = Inherent; trait_name = ""; self_type = "EmaTokenSourceError"; where_clause = "";
      attributes = []; header = "impl EmaTokenSourceError"; members = ["pub fn new"; "pub fn unexpected"; "fn credential"; "fn failure"; "pub fn is_authentication_required"] }
  let display_for_ema_token_source_error () : impl_block =
    { source = "rmcp-client/src/ema_auth_policy.rs"; kind = Trait; trait_name = "std::fmt::Display"; self_type = "EmaTokenSourceError"; where_clause = "";
      attributes = []; header = "impl std::fmt::Display for EmaTokenSourceError"; members = ["fn fmt"] }
  let error_for_ema_token_source_error () : impl_block =
    { source = "rmcp-client/src/ema_auth_policy.rs"; kind = Trait; trait_name = "std::error::Error"; self_type = "EmaTokenSourceError"; where_clause = "";
      attributes = []; header = "impl std::error::Error for EmaTokenSourceError"; members = [] }
  let all = [
    impl_ema_error_detail (); display_for_ema_error_detail (); error_for_ema_error_detail (); impl_ema_token_source_error ();
    display_for_ema_token_source_error (); error_for_ema_token_source_error ();
  ]
end

module RmcpClientSrcEmaExchange = struct
  let debug_for_ema_access_token () : impl_block =
    { source = "rmcp-client/src/ema_exchange.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "EmaAccessToken"; where_clause = "";
      attributes = []; header = "impl std::fmt::Debug for EmaAccessToken"; members = ["fn fmt"] }
  let all = [
    debug_for_ema_access_token ();
  ]
end

module RmcpClientSrcEmaHttpClient = struct
  let default_for_ema_request_authority () : impl_block =
    { source = "rmcp-client/src/ema_http_client.rs"; kind = Trait; trait_name = "Default"; self_type = "EmaRequestAuthority"; where_clause = "";
      attributes = []; header = "impl Default for EmaRequestAuthority"; members = ["fn default"] }
  let impl_ema_request_authority () : impl_block =
    { source = "rmcp-client/src/ema_http_client.rs"; kind = Inherent; trait_name = ""; self_type = "EmaRequestAuthority"; where_clause = "";
      attributes = []; header = "impl EmaRequestAuthority";
      members = [
        "pub fn new"; "pub fn with_policy"; "pub fn child"; "pub fn revoke"; "pub fn is_revoked"; "pub fn check"; "pub fn check_new_request"; "pub async fn quiesce";
        "async fn acquire"; "async fn cancelled";
      ] }
  let impl_cached_token () : impl_block =
    { source = "rmcp-client/src/ema_http_client.rs"; kind = Inherent; trait_name = ""; self_type = "CachedToken"; where_clause = "";
      attributes = []; header = "impl CachedToken"; members = ["fn new"] }
  let impl_ema_authenticated_http_client () : impl_block =
    { source = "rmcp-client/src/ema_http_client.rs"; kind = Inherent; trait_name = ""; self_type = "EmaAuthenticatedHttpClient<S>"; where_clause = "";
      attributes = []; header = "impl<S: EmaTokenSource> EmaAuthenticatedHttpClient<S>"; members = ["pub fn new"; "fn cached_token"; "async fn authenticate"; "fn clear_rejected_token"; "fn validate_response"] }
  let http_client_for_ema_authenticated_http_client () : impl_block =
    { source = "rmcp-client/src/ema_http_client.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "EmaAuthenticatedHttpClient<S>"; where_clause = "";
      attributes = []; header = "impl<S: EmaTokenSource> HttpClient for EmaAuthenticatedHttpClient<S>"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    default_for_ema_request_authority (); impl_ema_request_authority (); impl_cached_token (); impl_ema_authenticated_http_client ();
    http_client_for_ema_authenticated_http_client ();
  ]
end

module RmcpClientSrcEmaHttpClientRegressionTests = struct
  let impl_request_mode () : impl_block =
    { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; kind = Inherent; trait_name = ""; self_type = "RequestMode"; where_clause = "";
      attributes = []; header = "impl RequestMode"; members = ["fn start"] }
  let http_client_for_controlled_http_client () : impl_block =
    { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "ControlledHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for ControlledHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    impl_request_mode (); http_client_for_controlled_http_client ();
  ]
end

module RmcpClientSrcEmaHttpClientTests = struct
  let impl_credential_gate () : impl_block =
    { source = "rmcp-client/src/ema_http_client_tests.rs"; kind = Inherent; trait_name = ""; self_type = "CredentialGate"; where_clause = "";
      attributes = []; header = "impl CredentialGate"; members = ["fn new"; "async fn wait"] }
  let drop_for_credential_lease () : impl_block =
    { source = "rmcp-client/src/ema_http_client_tests.rs"; kind = Trait; trait_name = "Drop"; self_type = "CredentialLease"; where_clause = "";
      attributes = []; header = "impl Drop for CredentialLease"; members = ["fn drop"] }
  let ema_token_source_for_arc () : impl_block =
    { source = "rmcp-client/src/ema_http_client_tests.rs"; kind = Trait; trait_name = "EmaTokenSource"; self_type = "Arc<Source>"; where_clause = "";
      attributes = []; header = "impl EmaTokenSource for Arc<Source>"; members = ["fn endpoint"; "async fn access_token"] }
  let all = [
    impl_credential_gate (); drop_for_credential_lease (); ema_token_source_for_arc ();
  ]
end

module RmcpClientSrcEmaIdentity = struct
  let impl_ema_idp_identity () : impl_block =
    { source = "rmcp-client/src/ema_identity.rs"; kind = Inherent; trait_name = ""; self_type = "EmaIdpIdentity<L>"; where_clause = "";
      attributes = []; header = "impl<L> EmaIdpIdentity<L>"; members = ["pub fn map_credentials"] }
  let all = [
    impl_ema_idp_identity ();
  ]
end

module RmcpClientSrcEmaResource = struct
  let impl_ema_discovery_client () : impl_block =
    { source = "rmcp-client/src/ema_resource.rs"; kind = Inherent; trait_name = ""; self_type = "EmaDiscoveryClient"; where_clause = "";
      attributes = []; header = "impl EmaDiscoveryClient"; members = ["pub(super) async fn get"; "async fn post"; "async fn execute"] }
  let all = [
    impl_ema_discovery_client ();
  ]
end

module RmcpClientSrcEnterpriseOauthLogin = struct
  let impl_enterprise_o_auth_credential_guard () : impl_block =
    { source = "rmcp-client/src/enterprise_oauth_login.rs"; kind = Inherent; trait_name = ""; self_type = "EnterpriseOAuthCredentialGuard"; where_clause = "";
      attributes = []; header = "impl EnterpriseOAuthCredentialGuard"; members = ["pub async fn acquire_for_logout"; "async fn acquire"; "pub fn delete_tokens"] }
  let impl_enterprise_o_auth_login_handle () : impl_block =
    { source = "rmcp-client/src/enterprise_oauth_login.rs"; kind = Inherent; trait_name = ""; self_type = "EnterpriseOAuthLoginHandle"; where_clause = "";
      attributes = []; header = "impl EnterpriseOAuthLoginHandle"; members = ["pub fn authorization_url"; "pub fn callback_closed"; "pub async fn wait"] }
  let impl_enterprise_o_auth_credentials () : impl_block =
    { source = "rmcp-client/src/enterprise_oauth_login.rs"; kind = Inherent; trait_name = ""; self_type = "EnterpriseOAuthCredentials"; where_clause = "";
      attributes = []; header = "impl EnterpriseOAuthCredentials"; members = ["pub async fn commit_if"] }
  let o_auth_http_client_for_enterprise_o_auth_http_client () : impl_block =
    { source = "rmcp-client/src/enterprise_oauth_login.rs"; kind = Trait; trait_name = "OAuthHttpClient"; self_type = "EnterpriseOAuthHttpClient"; where_clause = "";
      attributes = []; header = "impl OAuthHttpClient for EnterpriseOAuthHttpClient"; members = ["fn execute"] }
  let all = [
    impl_enterprise_o_auth_credential_guard (); impl_enterprise_o_auth_login_handle (); impl_enterprise_o_auth_credentials (); o_auth_http_client_for_enterprise_o_auth_http_client ();
  ]
end

module RmcpClientSrcEnterpriseOauthLoginTests = struct
  let credential_api_for_test_credential () : impl_block =
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; kind = Trait; trait_name = "CredentialApi"; self_type = "TestCredential"; where_clause = "";
      attributes = []; header = "impl CredentialApi for TestCredential"; members = ["fn set_secret"; "fn get_secret"; "fn delete_credential"; "fn as_any"] }
  let credential_builder_api_for_test_keyring () : impl_block =
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; kind = Trait; trait_name = "CredentialBuilderApi"; self_type = "TestKeyring"; where_clause = "";
      attributes = []; header = "impl CredentialBuilderApi for TestKeyring"; members = ["fn build"; "fn as_any"; "fn persistence"] }
  let all = [
    credential_api_for_test_credential (); credential_builder_api_for_test_keyring ();
  ]
end

module RmcpClientSrcEnterpriseOauthLogoutTests = struct
  let impl_paused_setup_http_client () : impl_block =
    { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; kind = Inherent; trait_name = ""; self_type = "PausedSetupHttpClient"; where_clause = "";
      attributes = []; header = "impl PausedSetupHttpClient"; members = ["async fn pause_once"] }
  let http_client_for_paused_setup_http_client () : impl_block =
    { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "PausedSetupHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for PausedSetupHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let credential_builder_api_for_file_keyring () : impl_block =
    { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; kind = Trait; trait_name = "CredentialBuilderApi"; self_type = "FileKeyring"; where_clause = "";
      attributes = []; header = "impl CredentialBuilderApi for FileKeyring"; members = ["fn build"; "fn as_any"] }
  let credential_api_for_file_credential () : impl_block =
    { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; kind = Trait; trait_name = "CredentialApi"; self_type = "FileCredential"; where_clause = "";
      attributes = []; header = "impl CredentialApi for FileCredential"; members = ["fn set_secret"; "fn get_secret"; "fn delete_credential"; "fn as_any"] }
  let all = [
    impl_paused_setup_http_client (); http_client_for_paused_setup_http_client (); credential_builder_api_for_file_keyring (); credential_api_for_file_credential ();
  ]
end

module RmcpClientSrcEventNotificationTransport = struct
  let impl_event_notification_sender () : impl_block =
    { source = "rmcp-client/src/event_notification_transport.rs"; kind = Inherent; trait_name = ""; self_type = "EventNotificationSender"; where_clause = "";
      attributes = []; header = "impl EventNotificationSender"; members = ["fn send"; "fn close"] }
  let impl_event_notification_receiver () : impl_block =
    { source = "rmcp-client/src/event_notification_transport.rs"; kind = Inherent; trait_name = ""; self_type = "EventNotificationReceiver"; where_clause = "";
      attributes = []; header = "impl EventNotificationReceiver"; members = ["pub async fn recv"] }
  let drop_for_event_notification_receiver () : impl_block =
    { source = "rmcp-client/src/event_notification_transport.rs"; kind = Trait; trait_name = "Drop"; self_type = "EventNotificationReceiver"; where_clause = "";
      attributes = []; header = "impl Drop for EventNotificationReceiver"; members = ["fn drop"] }
  let transport_for_event_notification_transport () : impl_block =
    { source = "rmcp-client/src/event_notification_transport.rs"; kind = Trait; trait_name = "Transport<RoleClient>"; self_type = "EventNotificationTransport<T>"; where_clause = "where T: Transport<RoleClient> + 'static,";
      attributes = []; header = "impl<T> Transport<RoleClient> for EventNotificationTransport<T> where T: Transport<RoleClient> + 'static,"; members = ["type Error"; "fn send"; "async fn receive"; "async fn close"] }
  let all = [
    impl_event_notification_sender (); impl_event_notification_receiver (); drop_for_event_notification_receiver (); transport_for_event_notification_transport ();
  ]
end

module RmcpClientSrcExecutorProcessTransport = struct
  let default_for_line_buffer () : impl_block =
    { source = "rmcp-client/src/executor_process_transport.rs"; kind = Trait; trait_name = "Default"; self_type = "LineBuffer"; where_clause = "";
      attributes = []; header = "impl Default for LineBuffer"; members = ["fn default"] }
  let impl_line_buffer () : impl_block =
    { source = "rmcp-client/src/executor_process_transport.rs"; kind = Inherent; trait_name = ""; self_type = "LineBuffer"; where_clause = "";
      attributes = []; header = "impl LineBuffer"; members = ["fn new"; "fn extend_from_slice"; "fn discard_pending_line"; "fn take_line"; "fn take_remaining"; "fn clear"] }
  let impl_executor_process_transport () : impl_block =
    { source = "rmcp-client/src/executor_process_transport.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutorProcessTransport"; where_clause = "";
      attributes = []; header = "impl ExecutorProcessTransport"; members = ["pub(super) fn new"; "pub(super) fn next_process_id"] }
  let transport_for_executor_process_transport () : impl_block =
    { source = "rmcp-client/src/executor_process_transport.rs"; kind = Trait; trait_name = "Transport<RoleClient>"; self_type = "ExecutorProcessTransport"; where_clause = "";
      attributes = []; header = "impl Transport<RoleClient> for ExecutorProcessTransport"; members = ["type Error"; "fn send"; "fn receive"; "async fn close"] }
  let impl_executor_process_transport_2 () : impl_block =
    { source = "rmcp-client/src/executor_process_transport.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutorProcessTransport"; where_clause = "";
      attributes = []; header = "impl ExecutorProcessTransport";
      members = [
        "async fn receive_message"; "fn note_seq"; "fn should_accept_seq"; "async fn recover_lagged_events"; "fn close_for_lost_output"; "fn push_process_output_if_new";
        "fn push_process_output"; "fn close_for_oversized_line"; "fn take_stdout_message"; "fn push_stderr"; "fn flush_stderr"; "fn trim_trailing_carriage_return";
      ] }
  let drop_for_executor_process_transport () : impl_block =
    { source = "rmcp-client/src/executor_process_transport.rs"; kind = Trait; trait_name = "Drop"; self_type = "ExecutorProcessTransport"; where_clause = "";
      attributes = []; header = "impl Drop for ExecutorProcessTransport"; members = ["fn drop"] }
  let all = [
    default_for_line_buffer (); impl_line_buffer (); impl_executor_process_transport (); transport_for_executor_process_transport ();
    impl_executor_process_transport_2 (); drop_for_executor_process_transport ();
  ]
end

module RmcpClientSrcExecutorProcessTransportTests = struct
  let impl_blocking_first_write_process () : impl_block =
    { source = "rmcp-client/src/executor_process_transport_tests.rs"; kind = Inherent; trait_name = ""; self_type = "BlockingFirstWriteProcess"; where_clause = "";
      attributes = []; header = "impl BlockingFirstWriteProcess"; members = ["fn writes"] }
  let exec_process_for_blocking_first_write_process () : impl_block =
    { source = "rmcp-client/src/executor_process_transport_tests.rs"; kind = Trait; trait_name = "ExecProcess"; self_type = "BlockingFirstWriteProcess"; where_clause = "";
      attributes = []; header = "impl ExecProcess for BlockingFirstWriteProcess"; members = ["fn process_id"; "fn subscribe_wake"; "fn subscribe_events"; "fn read"; "fn write"; "fn signal"; "fn terminate"] }
  let exec_process_for_retained_read_process () : impl_block =
    { source = "rmcp-client/src/executor_process_transport_tests.rs"; kind = Trait; trait_name = "ExecProcess"; self_type = "RetainedReadProcess"; where_clause = "";
      attributes = []; header = "impl ExecProcess for RetainedReadProcess"; members = ["fn process_id"; "fn subscribe_wake"; "fn subscribe_events"; "fn read"; "fn write"; "fn signal"; "fn terminate"] }
  let all = [
    impl_blocking_first_write_process (); exec_process_for_blocking_first_write_process (); exec_process_for_retained_read_process ();
  ]
end

module RmcpClientSrcHttpClientAdapter = struct
  let drop_for_event_stream_cancellation () : impl_block =
    { source = "rmcp-client/src/http_client_adapter.rs"; kind = Trait; trait_name = "Drop"; self_type = "EventStreamCancellation"; where_clause = "";
      attributes = []; header = "impl Drop for EventStreamCancellation"; members = ["fn drop"] }
  let impl_streamable_http_client_adapter () : impl_block =
    { source = "rmcp-client/src/http_client_adapter.rs"; kind = Inherent; trait_name = ""; self_type = "StreamableHttpClientAdapter"; where_clause = "";
      attributes = []; header = "impl StreamableHttpClientAdapter";
      members = [
        "pub(crate) fn new"; "pub(crate) fn set_request_hook"; "pub(crate) fn enable_recovery_cancellation"; "pub(crate) fn set_recovery_cleanup_oauth"; "pub(crate) fn recovery_cleanup";
        "async fn cleanup_session"; "async fn delete_session_inner"; "fn redirect_policy";
      ] }
  let impl_streamable_http_client_adapter_2 () : impl_block =
    { source = "rmcp-client/src/http_client_adapter.rs"; kind = Inherent; trait_name = ""; self_type = "StreamableHttpClientAdapter"; where_clause = "";
      attributes = []; header = "impl StreamableHttpClientAdapter"; members = ["async fn post_message_inner"] }
  let streamable_http_client_for_streamable_http_client_adapter () : impl_block =
    { source = "rmcp-client/src/http_client_adapter.rs"; kind = Trait; trait_name = "StreamableHttpClient"; self_type = "StreamableHttpClientAdapter"; where_clause = "";
      attributes = []; header = "impl StreamableHttpClient for StreamableHttpClientAdapter"; members = ["type Error"; "async fn post_message"; "async fn delete_session"; "async fn get_stream"] }
  let impl_streamable_http_client_adapter_3 () : impl_block =
    { source = "rmcp-client/src/http_client_adapter.rs"; kind = Inherent; trait_name = ""; self_type = "StreamableHttpClientAdapter"; where_clause = "";
      attributes = []; header = "impl StreamableHttpClientAdapter"; members = ["async fn add_auth_headers"] }
  let impl_sse_event_size_limit () : impl_block =
    { source = "rmcp-client/src/http_client_adapter.rs"; kind = Inherent; trait_name = ""; self_type = "SseEventSizeLimit"; where_clause = "";
      attributes = []; header = "impl SseEventSizeLimit"; members = ["fn new"; "fn observe"; "fn finish_line"; "fn check_limit"] }
  let all = [
    drop_for_event_stream_cancellation (); impl_streamable_http_client_adapter (); impl_streamable_http_client_adapter_2 (); streamable_http_client_for_streamable_http_client_adapter ();
    impl_streamable_http_client_adapter_3 (); impl_sse_event_size_limit ();
  ]
end

module RmcpClientSrcHttpClientAdapterTests = struct
  let auth_provider_resolver_for_async_request_auth () : impl_block =
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; kind = Trait; trait_name = "crate::AuthProviderResolver"; self_type = "AsyncRequestAuth"; where_clause = "";
      attributes = []; header = "impl crate::AuthProviderResolver for AsyncRequestAuth"; members = ["fn resolve"] }
  let auth_provider_for_selected_request_auth () : impl_block =
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; kind = Trait; trait_name = "codex_api::AuthProvider"; self_type = "SelectedRequestAuth"; where_clause = "";
      attributes = []; header = "impl codex_api::AuthProvider for SelectedRequestAuth"; members = ["fn add_auth_headers"; "fn apply_auth_headers"] }
  let http_client_for_flood_gate_http_client () : impl_block =
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; kind = Trait; trait_name = "codex_exec_server::HttpClient"; self_type = "FloodGateHttpClient"; where_clause = "";
      attributes = []; header = "impl codex_exec_server::HttpClient for FloodGateHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let impl_reply404_fixture () : impl_block =
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; kind = Inherent; trait_name = ""; self_type = "Reply404Fixture"; where_clause = "";
      attributes = []; header = "impl Reply404Fixture";
      members = [
        "fn spawn_tool_on"; "fn spawn_tool"; "fn accept"; "fn accept_parent_reply"; "async fn assert_parent_closed"; "async fn expire_parent"; "async fn fresh";
        "fn assert_fresh_succeeded"; "async fn assert_fresh_timeout"; "async fn assert_followup_succeeds"; "async fn wait_for_new_session_delete"; "async fn assert_new_session_delete";
        "async fn assert_no_new_session_delete"; "async fn assert_transcript";
      ] }
  let all = [
    auth_provider_resolver_for_async_request_auth (); auth_provider_for_selected_request_auth (); http_client_for_flood_gate_http_client (); impl_reply404_fixture ();
  ]
end

module RmcpClientSrcHttpClientRedirect = struct
  let impl_same_origin_redirect_http_client () : impl_block =
    { source = "rmcp-client/src/http_client_redirect.rs"; kind = Inherent; trait_name = ""; self_type = "SameOriginRedirectHttpClient"; where_clause = "";
      attributes = []; header = "impl SameOriginRedirectHttpClient"; members = ["pub(crate) fn new"; "async fn execute"] }
  let http_client_for_same_origin_redirect_http_client () : impl_block =
    { source = "rmcp-client/src/http_client_redirect.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "SameOriginRedirectHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for SameOriginRedirectHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    impl_same_origin_redirect_http_client (); http_client_for_same_origin_redirect_http_client ();
  ]
end

module RmcpClientSrcHttpClientRedirectTests = struct
  let http_client_for_recording_redirect_http_client () : impl_block =
    { source = "rmcp-client/src/http_client_redirect_tests.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "RecordingRedirectHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for RecordingRedirectHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    http_client_for_recording_redirect_http_client ();
  ]
end

module RmcpClientSrcHttpHeaders = struct
  let impl_http_headers_provider () : impl_block =
    { source = "rmcp-client/src/http_headers.rs"; kind = Inherent; trait_name = ""; self_type = "HttpHeadersProvider"; where_clause = "";
      attributes = []; header = "impl HttpHeadersProvider"; members = ["fn new"; "fn helper_attempt"; "async fn headers"; "async fn refresh"] }
  let impl_http_headers_client () : impl_block =
    { source = "rmcp-client/src/http_headers.rs"; kind = Inherent; trait_name = ""; self_type = "HttpHeadersClient"; where_clause = "";
      attributes = []; header = "impl HttpHeadersClient"; members = ["async fn prepare_request"; "fn apply_headers"; "fn reject_proxy_authorization_redirect"; "async fn retry_request"; "async fn request"] }
  let http_client_for_http_headers_client () : impl_block =
    { source = "rmcp-client/src/http_headers.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "HttpHeadersClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for HttpHeadersClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    impl_http_headers_provider (); impl_http_headers_client (); http_client_for_http_headers_client ();
  ]
end

module RmcpClientSrcHttpRequestAuth = struct
  let auth_provider_resolver_for_shared_auth_provider () : impl_block =
    { source = "rmcp-client/src/http_request_auth.rs"; kind = Trait; trait_name = "AuthProviderResolver"; self_type = "SharedAuthProvider"; where_clause = "";
      attributes = []; header = "impl AuthProviderResolver for SharedAuthProvider"; members = ["fn resolve"] }
  let all = [
    auth_provider_resolver_for_shared_auth_provider ();
  ]
end

module RmcpClientSrcLocalStdioTransport = struct
  let drop_for_discovery () : impl_block =
    { source = "rmcp-client/src/local_stdio_transport.rs"; kind = Trait; trait_name = "Drop"; self_type = "Discovery"; where_clause = "";
      attributes = []; header = "impl Drop for Discovery"; members = ["fn drop"] }
  let impl_discovery () : impl_block =
    { source = "rmcp-client/src/local_stdio_transport.rs"; kind = Inherent; trait_name = ""; self_type = "Discovery"; where_clause = "";
      attributes = []; header = "impl Discovery"; members = ["fn handle_reply"] }
  let impl_local_stdio_transport () : impl_block =
    { source = "rmcp-client/src/local_stdio_transport.rs"; kind = Inherent; trait_name = ""; self_type = "LocalStdioTransport"; where_clause = "";
      attributes = []; header = "impl LocalStdioTransport"; members = ["pub(super) fn new"; "pub(super) fn watch_discovery"; "pub(super) fn take_child"] }
  let transport_for_local_stdio_transport () : impl_block =
    { source = "rmcp-client/src/local_stdio_transport.rs"; kind = Trait; trait_name = "Transport<RoleClient>"; self_type = "LocalStdioTransport"; where_clause = "";
      attributes = []; header = "impl Transport<RoleClient> for LocalStdioTransport"; members = ["type Error"; "fn send"; "async fn receive"; "async fn close"] }
  let all = [
    drop_for_discovery (); impl_discovery (); impl_local_stdio_transport (); transport_for_local_stdio_transport ();
  ]
end

module RmcpClientSrcLoggingClientHandler = struct
  let impl_logging_client_handler () : impl_block =
    { source = "rmcp-client/src/logging_client_handler.rs"; kind = Inherent; trait_name = ""; self_type = "LoggingClientHandler"; where_clause = "";
      attributes = []; header = "impl LoggingClientHandler"; members = ["pub(crate) fn new"] }
  let client_handler_for_logging_client_handler () : impl_block =
    { source = "rmcp-client/src/logging_client_handler.rs"; kind = Trait; trait_name = "ClientHandler"; self_type = "LoggingClientHandler"; where_clause = "";
      attributes = []; header = "impl ClientHandler for LoggingClientHandler";
      members = [
        "async fn create_elicitation"; "async fn on_cancelled"; "async fn on_progress"; "async fn on_resource_updated"; "async fn on_resource_list_changed"; "async fn on_tool_list_changed";
        "async fn on_prompt_list_changed"; "fn get_info"; "async fn on_logging_message";
      ] }
  let all = [
    impl_logging_client_handler (); client_handler_for_logging_client_handler ();
  ]
end

module RmcpClientSrcOauth = struct
  let impl_enabled_store_mode () : impl_block =
    { source = "rmcp-client/src/oauth.rs"; kind = Inherent; trait_name = ""; self_type = "EnabledStoreMode"; where_clause = "";
      attributes = []; header = "impl EnabledStoreMode"; members = ["fn from_config"; "pub(crate) fn require"] }
  let impl_stored_o_auth_tokens () : impl_block =
    { source = "rmcp-client/src/oauth.rs"; kind = Inherent; trait_name = ""; self_type = "StoredOAuthTokens"; where_clause = "";
      attributes = []; header = "impl StoredOAuthTokens"; members = ["fn granted_scopes"; "pub(crate) fn has_refresh_token"; "pub(crate) fn bound_issuer"; "pub(crate) fn access_token_is_usable_without_refresh"] }
  let partial_eq_for_stored_o_auth_credential_snapshot () : impl_block =
    { source = "rmcp-client/src/oauth.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "StoredOAuthCredentialSnapshot"; where_clause = "";
      attributes = []; header = "impl PartialEq for StoredOAuthCredentialSnapshot"; members = ["fn eq"] }
  let impl_stored_o_auth_credential_snapshot () : impl_block =
    { source = "rmcp-client/src/oauth.rs"; kind = Inherent; trait_name = ""; self_type = "StoredOAuthCredentialSnapshot"; where_clause = "";
      attributes = []; header = "impl StoredOAuthCredentialSnapshot"; members = ["pub(crate) fn new"; "pub fn credentials"; "pub fn store_was_contended"; "pub fn for_runtime_refresh"; "pub fn reload"] }
  let partial_eq_for_wrapped_o_auth_token_response () : impl_block =
    { source = "rmcp-client/src/oauth.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "WrappedOAuthTokenResponse"; where_clause = "";
      attributes = []; header = "impl PartialEq for WrappedOAuthTokenResponse"; members = ["fn eq"] }
  let impl_o_auth_persistor_inner () : impl_block =
    { source = "rmcp-client/src/oauth.rs"; kind = Inherent; trait_name = ""; self_type = "OAuthPersistorInner"; where_clause = "";
      attributes = []; header = "impl OAuthPersistorInner"; members = ["fn refreshed_server_name"] }
  let impl_o_auth_persistor () : impl_block =
    { source = "rmcp-client/src/oauth.rs"; kind = Inherent; trait_name = ""; self_type = "OAuthPersistor"; where_clause = "";
      attributes = []; header = "impl OAuthPersistor";
      members = [
        "pub(crate) fn new"; "pub(crate) async fn stored_credentials"; "pub(crate) async fn persist_if_needed"; "pub(super) async fn acquire_persistence_guard";
        "pub(super) async fn fresh_access_token"; "async fn credentials_changed"; "pub(super) async fn persist_with_manager";
      ] }
  let impl_fallback_token_entry () : impl_block =
    { source = "rmcp-client/src/oauth.rs"; kind = Inherent; trait_name = ""; self_type = "FallbackTokenEntry"; where_clause = "";
      attributes = []; header = "impl FallbackTokenEntry"; members = ["fn matches_legacy_key"] }
  let from_for_fallback_token_entry () : impl_block =
    { source = "rmcp-client/src/oauth.rs"; kind = Trait; trait_name = "From<&StoredOAuthTokens>"; self_type = "FallbackTokenEntry"; where_clause = "";
      attributes = []; header = "impl From<&StoredOAuthTokens> for FallbackTokenEntry"; members = ["fn from"] }
  let all = [
    impl_enabled_store_mode (); impl_stored_o_auth_tokens (); partial_eq_for_stored_o_auth_credential_snapshot (); impl_stored_o_auth_credential_snapshot ();
    partial_eq_for_wrapped_o_auth_token_response (); impl_o_auth_persistor_inner (); impl_o_auth_persistor (); impl_fallback_token_entry ();
    from_for_fallback_token_entry ();
  ]
end

module RmcpClientSrcOauthClientCredentials = struct
  let impl_o_auth_client_credentials () : impl_block =
    { source = "rmcp-client/src/oauth_client_credentials.rs"; kind = Inherent; trait_name = ""; self_type = "OAuthClientCredentials"; where_clause = "";
      attributes = []; header = "impl OAuthClientCredentials"; members = ["pub(crate) fn resolve"; "pub(crate) fn validate_stored_client_id"; "pub(crate) fn configure_for_refresh"] }
  let all = [
    impl_o_auth_client_credentials ();
  ]
end

module RmcpClientSrcOauthHttpClient = struct
  let impl_o_auth_http_client_adapter () : impl_block =
    { source = "rmcp-client/src/oauth_http_client.rs"; kind = Inherent; trait_name = ""; self_type = "OAuthHttpClientAdapter"; where_clause = "";
      attributes = []; header = "impl OAuthHttpClientAdapter";
      members = [
        "async fn execute_with_metadata_fallback"; "pub(crate) fn new"; "pub(crate) fn new_with_redirect_mode"; "pub(crate) fn new_with_max_timeout_and_redirect_mode";
        "pub(crate) async fn execute_request";
      ] }
  let o_auth_http_client_for_o_auth_http_client_adapter () : impl_block =
    { source = "rmcp-client/src/oauth_http_client.rs"; kind = Trait; trait_name = "OAuthHttpClient"; self_type = "OAuthHttpClientAdapter"; where_clause = "";
      attributes = []; header = "impl OAuthHttpClient for OAuthHttpClientAdapter"; members = ["fn execute"] }
  let all = [
    impl_o_auth_http_client_adapter (); o_auth_http_client_for_o_auth_http_client_adapter ();
  ]
end

module RmcpClientSrcOauthHttpClientSecurityTests = struct
  let http_client_for_delayed_metadata_http_client () : impl_block =
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "DelayedMetadataHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for DelayedMetadataHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    http_client_for_delayed_metadata_http_client ();
  ]
end

module RmcpClientSrcOauthRefreshTelemetry = struct
  let drop_for_refresh_request () : impl_block =
    { source = "rmcp-client/src/oauth_refresh_telemetry.rs"; kind = Trait; trait_name = "Drop"; self_type = "RefreshRequest"; where_clause = "";
      attributes = []; header = "impl Drop for RefreshRequest"; members = ["fn drop"] }
  let all = [
    drop_for_refresh_request ();
  ]
end

module RmcpClientSrcOrderedByteTransport = struct
  let impl_ordered_byte_transport () : impl_block =
    { source = "rmcp-client/src/ordered_byte_transport.rs"; kind = Inherent; trait_name = ""; self_type = "OrderedByteTransport<T>"; where_clause = "";
      attributes = []; header = "impl<T> OrderedByteTransport<T>"; members = ["pub(crate) fn new"] }
  let transport_for_ordered_byte_transport () : impl_block =
    { source = "rmcp-client/src/ordered_byte_transport.rs"; kind = Trait; trait_name = "Transport<RoleClient>"; self_type = "OrderedByteTransport<T>"; where_clause = "";
      attributes = []; header = "impl<T: Transport<RoleClient, Error = io::Error>> Transport<RoleClient> for OrderedByteTransport<T>"; members = ["type Error"; "fn send"; "async fn receive"; "async fn close"] }
  let all = [
    impl_ordered_byte_transport (); transport_for_ordered_byte_transport ();
  ]
end

module RmcpClientSrcParentSocket = struct
  let impl_parent_socket () : impl_block =
    { source = "rmcp-client/src/parent_socket.rs"; kind = Inherent; trait_name = ""; self_type = "ParentSocket"; where_clause = "";
      attributes = []; header = "impl ParentSocket"; members = ["pub fn is_launcher"; "pub(crate) async fn connect"; "pub(crate) async fn connect"] }
  let all = [
    impl_parent_socket ();
  ]
end

module RmcpClientSrcParentSocketWindows = struct
  let from_for_host_process () : impl_block =
    { source = "rmcp-client/src/parent_socket_windows.rs"; kind = Trait; trait_name = "From<HostIdentity>"; self_type = "HostProcess"; where_clause = "";
      attributes = []; header = "impl From<HostIdentity> for HostProcess"; members = ["fn from"] }
  let partial_eq_for_host_process () : impl_block =
    { source = "rmcp-client/src/parent_socket_windows.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "HostProcess"; where_clause = "";
      attributes = []; header = "impl PartialEq for HostProcess"; members = ["fn eq"] }
  let eq_for_host_process () : impl_block =
    { source = "rmcp-client/src/parent_socket_windows.rs"; kind = Trait; trait_name = "Eq"; self_type = "HostProcess"; where_clause = "";
      attributes = []; header = "impl Eq for HostProcess"; members = [] }
  let impl_parent_socket () : impl_block =
    { source = "rmcp-client/src/parent_socket_windows.rs"; kind = Inherent; trait_name = ""; self_type = "ParentSocket"; where_clause = "";
      attributes = []; header = "impl ParentSocket"; members = ["pub(crate) async fn connect"] }
  let all = [
    from_for_host_process (); partial_eq_for_host_process (); eq_for_host_process (); impl_parent_socket ();
  ]
end

module RmcpClientSrcPerformOauthLogin = struct
  let drop_for_callback_server_guard () : impl_block =
    { source = "rmcp-client/src/perform_oauth_login.rs"; kind = Trait; trait_name = "Drop"; self_type = "CallbackServerGuard"; where_clause = "";
      attributes = []; header = "impl Drop for CallbackServerGuard"; members = ["fn drop"] }
  let impl_o_auth_provider_error () : impl_block =
    { source = "rmcp-client/src/perform_oauth_login.rs"; kind = Inherent; trait_name = ""; self_type = "OAuthProviderError"; where_clause = "";
      attributes = []; header = "impl OAuthProviderError"; members = ["pub fn new"] }
  let display_for_o_auth_provider_error () : impl_block =
    { source = "rmcp-client/src/perform_oauth_login.rs"; kind = Trait; trait_name = "std::fmt::Display"; self_type = "OAuthProviderError"; where_clause = "";
      attributes = []; header = "impl std::fmt::Display for OAuthProviderError"; members = ["fn fmt"] }
  let error_for_o_auth_provider_error () : impl_block =
    { source = "rmcp-client/src/perform_oauth_login.rs"; kind = Trait; trait_name = "std::error::Error"; self_type = "OAuthProviderError"; where_clause = "";
      attributes = []; header = "impl std::error::Error for OAuthProviderError"; members = [] }
  let impl_oauth_login_handle () : impl_block =
    { source = "rmcp-client/src/perform_oauth_login.rs"; kind = Inherent; trait_name = ""; self_type = "OauthLoginHandle"; where_clause = "";
      attributes = []; header = "impl OauthLoginHandle"; members = ["fn new"; "pub fn authorization_url"; "pub fn into_parts"; "pub async fn wait"] }
  let impl_oauth_login_flow () : impl_block =
    { source = "rmcp-client/src/perform_oauth_login.rs"; kind = Inherent; trait_name = ""; self_type = "OauthLoginFlow"; where_clause = "";
      attributes = []; header = "impl OauthLoginFlow";
      members = [
        "pub(crate) async fn new"; "pub(crate) fn authorization_url"; "pub(crate) fn callback_closed"; "async fn finish"; "pub(crate) async fn complete"; "async fn complete_callback";
        "fn spawn";
      ] }
  let http_client_for_recording_http_client () : impl_block =
    { source = "rmcp-client/src/perform_oauth_login.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "RecordingHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for RecordingHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    drop_for_callback_server_guard (); impl_o_auth_provider_error (); display_for_o_auth_provider_error (); error_for_o_auth_provider_error ();
    impl_oauth_login_handle (); impl_oauth_login_flow (); http_client_for_recording_http_client ();
  ]
end

module RmcpClientSrcProgramResolver = struct
  let impl_test_executable_env () : impl_block =
    { source = "rmcp-client/src/program_resolver.rs"; kind = Inherent; trait_name = ""; self_type = "TestExecutableEnv"; where_clause = "";
      attributes = []; header = "impl TestExecutableEnv"; members = ["const TEST_PROGRAM"; "fn new"; "fn create_executable"; "fn build_path_env_var"; "fn ensure_cmd_extension"] }
  let all = [
    impl_test_executable_env ();
  ]
end

module RmcpClientSrcProtocolMode = struct
  let impl_mcp_protocol_mode () : impl_block =
    { source = "rmcp-client/src/protocol_mode.rs"; kind = Inherent; trait_name = ""; self_type = "McpProtocolMode"; where_clause = "";
      attributes = []; header = "impl McpProtocolMode"; members = ["pub fn preferred_protocol_version"; "pub(crate) fn client_lifecycle"; "pub fn stdio_mode"] }
  let all = [
    impl_mcp_protocol_mode ();
  ]
end

module RmcpClientSrcRecoveryHandshakeCleanup = struct
  let impl_recovery_handshake_guard () : impl_block =
    { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; kind = Inherent; trait_name = ""; self_type = "RecoveryHandshakeGuard"; where_clause = "";
      attributes = []; header = "impl RecoveryHandshakeGuard"; members = ["pub(crate) fn new"; "pub(crate) fn handle"; "pub(crate) fn complete"] }
  let drop_for_recovery_handshake_guard () : impl_block =
    { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; kind = Trait; trait_name = "Drop"; self_type = "RecoveryHandshakeGuard"; where_clause = "";
      attributes = []; header = "impl Drop for RecoveryHandshakeGuard"; members = ["fn drop"] }
  let impl_recovery_handshake_cleanup () : impl_block =
    { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; kind = Inherent; trait_name = ""; self_type = "RecoveryHandshakeCleanup"; where_clause = "";
      attributes = []; header = "impl RecoveryHandshakeCleanup";
      members = [
        "pub(super) async fn resolve_token"; "fn authorization_state"; "fn current_cleanup_token"; "pub(super) fn reject"; "pub(super) fn set_oauth"; "pub(crate) async fn refresh";
        "pub(super) fn register"; "pub(super) fn update_auth_and_headers"; "pub(crate) fn tracks"; "pub(super) fn claim_sdk_delete"; "fn cancel"; "pub(crate) async fn wait_after_failure";
      ] }
  let all = [
    impl_recovery_handshake_guard (); drop_for_recovery_handshake_guard (); impl_recovery_handshake_cleanup ();
  ]
end

module RmcpClientSrcRecoveryHandshakeCleanupTests = struct
  let http_client_for_gated_delete_client () : impl_block =
    { source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "GatedDeleteClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for GatedDeleteClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    http_client_for_gated_delete_client ();
  ]
end

module RmcpClientSrcRequestCancellation = struct
  let impl_request_scope () : impl_block =
    { source = "rmcp-client/src/request_cancellation.rs"; kind = Inherent; trait_name = ""; self_type = "RequestScope"; where_clause = "";
      attributes = []; header = "impl RequestScope"; members = ["pub fn new"; "pub(crate) fn for_task"; "async fn send"; "pub async fn scope"; "pub async fn cancel_and_wait"] }
  let impl_task_cancellation () : impl_block =
    { source = "rmcp-client/src/request_cancellation.rs"; kind = Inherent; trait_name = ""; self_type = "TaskCancellation"; where_clause = "";
      attributes = []; header = "impl TaskCancellation"; members = ["pub(crate) fn register"; "pub(crate) fn disarm"] }
  let drop_for_task_cancellation () : impl_block =
    { source = "rmcp-client/src/request_cancellation.rs"; kind = Trait; trait_name = "Drop"; self_type = "TaskCancellation"; where_clause = "";
      attributes = []; header = "impl Drop for TaskCancellation"; members = ["fn drop"] }
  let impl_request_cancellation () : impl_block =
    { source = "rmcp-client/src/request_cancellation.rs"; kind = Inherent; trait_name = ""; self_type = "RequestCancellation"; where_clause = "";
      attributes = []; header = "impl RequestCancellation"; members = ["pub(crate) async fn send"; "pub(crate) async fn send_with"] }
  let drop_for_cancel_on_drop () : impl_block =
    { source = "rmcp-client/src/request_cancellation.rs"; kind = Trait; trait_name = "Drop"; self_type = "CancelOnDrop"; where_clause = "";
      attributes = []; header = "impl Drop for CancelOnDrop"; members = ["fn drop"] }
  let all = [
    impl_request_scope (); impl_task_cancellation (); drop_for_task_cancellation (); impl_request_cancellation ();
    drop_for_cancel_on_drop ();
  ]
end

module RmcpClientSrcRequestHook = struct
  let impl_metadata_edit () : impl_block =
    { source = "rmcp-client/src/request_hook.rs"; kind = Inherent; trait_name = ""; self_type = "MetadataEdit"; where_clause = "";
      attributes = []; header = "impl MetadataEdit"; members = ["fn path"] }
  let debug_for_mcp_request_hook_provider () : impl_block =
    { source = "rmcp-client/src/request_hook.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "McpRequestHookProvider"; where_clause = "";
      attributes = []; header = "impl std::fmt::Debug for McpRequestHookProvider"; members = ["fn fmt"] }
  let partial_eq_for_mcp_request_hook_provider () : impl_block =
    { source = "rmcp-client/src/request_hook.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "McpRequestHookProvider"; where_clause = "";
      attributes = []; header = "impl PartialEq for McpRequestHookProvider"; members = ["fn eq"] }
  let eq_for_mcp_request_hook_provider () : impl_block =
    { source = "rmcp-client/src/request_hook.rs"; kind = Trait; trait_name = "Eq"; self_type = "McpRequestHookProvider"; where_clause = "";
      attributes = []; header = "impl Eq for McpRequestHookProvider"; members = [] }
  let impl_mcp_request_hook_provider () : impl_block =
    { source = "rmcp-client/src/request_hook.rs"; kind = Inherent; trait_name = ""; self_type = "McpRequestHookProvider"; where_clause = "";
      attributes = []; header = "impl McpRequestHookProvider"; members = ["pub fn new"; "pub(crate) async fn prepare_message"; "pub(crate) async fn prepare"] }
  let impl_mcp_request_edits () : impl_block =
    { source = "rmcp-client/src/request_hook.rs"; kind = Inherent; trait_name = ""; self_type = "McpRequestEdits"; where_clause = "";
      attributes = []; header = "impl McpRequestEdits"; members = ["pub(crate) fn apply_meta"; "pub(crate) fn apply_headers"] }
  let all = [
    impl_metadata_edit (); debug_for_mcp_request_hook_provider (); partial_eq_for_mcp_request_hook_provider (); eq_for_mcp_request_hook_provider ();
    impl_mcp_request_hook_provider (); impl_mcp_request_edits ();
  ]
end

module RmcpClientSrcRequestHookTests = struct
  let mcp_request_hook_for_prepare_once () : impl_block =
    { source = "rmcp-client/src/request_hook_tests.rs"; kind = Trait; trait_name = "McpRequestHook"; self_type = "PrepareOnce"; where_clause = "";
      attributes = []; header = "impl McpRequestHook for PrepareOnce"; members = ["fn prepare"] }
  let all = [
    mcp_request_hook_for_prepare_once ();
  ]
end

module RmcpClientSrcRmcpClient = struct
  let impl_initialize_mode () : impl_block =
    { source = "rmcp-client/src/rmcp_client.rs"; kind = Inherent; trait_name = ""; self_type = "InitializeMode"; where_clause = "";
      attributes = []; header = "impl InitializeMode"; members = ["fn cancellation"] }
  let byte_stream_for_t () : impl_block =
    { source = "rmcp-client/src/rmcp_client.rs"; kind = Trait; trait_name = "ByteStream"; self_type = "T"; where_clause = "";
      attributes = []; header = "impl<T: tokio::io::AsyncRead + tokio::io::AsyncWrite + Send + Unpin> ByteStream for T"; members = [] }
  let impl_ready_session () : impl_block =
    { source = "rmcp-client/src/rmcp_client.rs"; kind = Inherent; trait_name = ""; self_type = "ReadySession"; where_clause = "";
      attributes = []; header = "impl ReadySession"; members = ["fn is_expired"; "fn expire"] }
  let impl_elicitation_pause_state () : impl_block =
    { source = "rmcp-client/src/rmcp_client.rs"; kind = Inherent; trait_name = ""; self_type = "ElicitationPauseState"; where_clause = "";
      attributes = []; header = "impl ElicitationPauseState"; members = ["pub(crate) fn new"; "pub(crate) fn enter"; "fn subscribe"] }
  let drop_for_elicitation_pause_guard () : impl_block =
    { source = "rmcp-client/src/rmcp_client.rs"; kind = Trait; trait_name = "Drop"; self_type = "ElicitationPauseGuard"; where_clause = "";
      attributes = []; header = "impl Drop for ElicitationPauseGuard"; members = ["fn drop"] }
  let from_for_tool_call_timeout () : impl_block =
    { source = "rmcp-client/src/rmcp_client.rs"; kind = Trait; trait_name = "From<Option<Duration>>"; self_type = "ToolCallTimeout"; where_clause = "";
      attributes = []; header = "impl From<Option<Duration>> for ToolCallTimeout"; members = ["fn from"] }
  let from_for_tool_call_options () : impl_block =
    { source = "rmcp-client/src/rmcp_client.rs"; kind = Trait; trait_name = "From<ToolCallTimeout>"; self_type = "ToolCallOptions<'_>"; where_clause = "";
      attributes = []; header = "impl From<ToolCallTimeout> for ToolCallOptions<'_>"; members = ["fn from"] }
  let from_for_tool_call_options_2 () : impl_block =
    { source = "rmcp-client/src/rmcp_client.rs"; kind = Trait; trait_name = "From<Option<Duration>>"; self_type = "ToolCallOptions<'_>"; where_clause = "";
      attributes = []; header = "impl From<Option<Duration>> for ToolCallOptions<'_>"; members = ["fn from"] }
  let impl_elicitation () : impl_block =
    { source = "rmcp-client/src/rmcp_client.rs"; kind = Inherent; trait_name = ""; self_type = "Elicitation"; where_clause = "";
      attributes = []; header = "impl Elicitation"; members = ["pub fn meta"; "pub fn take_traceparent"] }
  let from_for_elicitation_response () : impl_block =
    { source = "rmcp-client/src/rmcp_client.rs"; kind = Trait; trait_name = "From<ElicitResult>"; self_type = "ElicitationResponse"; where_clause = "";
      attributes = []; header = "impl From<ElicitResult> for ElicitationResponse"; members = ["fn from"] }
  let from_for_elicit_result () : impl_block =
    { source = "rmcp-client/src/rmcp_client.rs"; kind = Trait; trait_name = "From<ElicitationResponse>"; self_type = "ElicitResult"; where_clause = "";
      attributes = []; header = "impl From<ElicitationResponse> for ElicitResult"; members = ["fn from"] }
  let impl_rmcp_client () : impl_block =
    { source = "rmcp-client/src/rmcp_client.rs"; kind = Inherent; trait_name = ""; self_type = "RmcpClient"; where_clause = "";
      attributes = []; header = "impl RmcpClient";
      members = [
        "pub fn enable_request_cancellation"; "fn request_cancellation"; "pub fn tool_list_revision"; "fn request_hook"; "pub fn with_read_only_tools"; "fn apply_read_only_tools_meta";
        "pub fn protocol_mode"; "pub fn needs_startup_cleanup"; "pub fn matches_result_body_source"; "pub async fn new_in_process_client"; "pub async fn new_parent_socket_client";
        "async fn new_byte_stream_client"; "pub async fn new_stdio_client"; "pub async fn new_stdio_client_with_protocol_mode"; "pub async fn new_streamable_http_client";
        "pub async fn new_streamable_http_client_with_protocol_mode"; "pub async fn new_streamable_http_client_with_protocol_mode_and_redirect_mode"; "pub async fn initialize";
        "fn listing_result"; "pub async fn list_tools"; "pub async fn list_tools_with_connector_ids"; "fn meta_string"; "pub async fn list_resources"; "pub async fn list_resource_templates";
        "pub async fn read_resource"; "pub async fn read_resource_with_elicitation"; "pub async fn call_tool"; "pub async fn call_tool_with_elicitation"; "pub async fn call_tool_with_admission";
        "pub async fn send_custom_notification"; "pub async fn send_custom_request"; "pub async fn send_custom_request_with_timeout"; "pub async fn send_event_stream_request";
        "async fn install_ready_session"; "async fn current_session"; "async fn service"; "async fn oauth_runtime"; "pub async fn managed_oauth_credentials"; "pub async fn is_closed";
        "pub async fn shutdown"; "pub async fn shutdown_before_retry"; "async fn shutdown_for"; "async fn persist_oauth_tokens"; "async fn refresh_oauth_if_needed";
        "fn create_pending_transport"; "fn pending_transport_for"; "async fn create_pending_transport_inner"; "async fn connect_pending_transport"; "async fn launch_stdio_replacement";
        "async fn run_service_operation"; "async fn run_service_operation_with_pause_state"; "async fn run_service_operation_with_transient_retries"; "async fn run_service_operation_once";
        "fn is_retryable_tools_list_error"; "fn is_session_expired_404"; "fn reinitialize_after_session_expiry"; "async fn reinitialize_after_session_expiry_inner";
      ] }
  let all = [
    impl_initialize_mode (); byte_stream_for_t (); impl_ready_session (); impl_elicitation_pause_state ();
    drop_for_elicitation_pause_guard (); from_for_tool_call_timeout (); from_for_tool_call_options (); from_for_tool_call_options_2 ();
    impl_elicitation (); from_for_elicitation_response (); from_for_elicit_result (); impl_rmcp_client ();
  ]
end

module RmcpClientSrcServiceError = struct
  let debug_for_task_error () : impl_block =
    { source = "rmcp-client/src/service_error.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "TaskError"; where_clause = "";
      attributes = []; header = "impl std::fmt::Debug for TaskError"; members = ["fn fmt"] }
  let impl_client_operation_error () : impl_block =
    { source = "rmcp-client/src/service_error.rs"; kind = Inherent; trait_name = ""; self_type = "ClientOperationError"; where_clause = "";
      attributes = []; header = "impl ClientOperationError"; members = ["pub(crate) fn redact_task_http_error"] }
  let all = [
    debug_for_task_error (); impl_client_operation_error ();
  ]
end

module RmcpClientSrcSessionExpiryTransport = struct
  let transport_for_session_expiry_transport () : impl_block =
    { source = "rmcp-client/src/session_expiry_transport.rs"; kind = Trait; trait_name = "Transport<RoleClient>"; self_type = "SessionExpiryTransport<T>"; where_clause = "where T: Transport<RoleClient, Error = StreamableHttpError<StreamableHttpClientAdapterError>> + 'static,";
      attributes = []; header = "impl<T> Transport<RoleClient> for SessionExpiryTransport<T> where T: Transport<RoleClient, Error = StreamableHttpError<StreamableHttpClientAdapterError>> + 'static,"; members = ["type Error"; "fn send"; "async fn receive"; "async fn close"] }
  let all = [
    transport_for_session_expiry_transport ();
  ]
end

module RmcpClientSrcStdioServerLauncher = struct
  let impl_stdio_process_registration () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Inherent; trait_name = ""; self_type = "StdioProcessRegistration"; where_clause = "";
      attributes = []; header = "impl StdioProcessRegistration"; members = ["pub(super) fn close"] }
  let impl_local_process_cleanup () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Inherent; trait_name = ""; self_type = "LocalProcessCleanup"; where_clause = "";
      attributes = []; header = "impl LocalProcessCleanup"; members = ["fn start"] }
  let impl_stdio_process_ref () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Inherent; trait_name = ""; self_type = "StdioProcessRef"; where_clause = "";
      attributes = []; header = "impl StdioProcessRef"; members = ["pub(super) fn start_local_cleanup"; "pub(super) async fn terminate"] }
  let transport_for_stdio_server_transport () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Trait; trait_name = "Transport<RoleClient>"; self_type = "StdioServerTransport"; where_clause = "";
      attributes = []; header = "impl Transport<RoleClient> for StdioServerTransport"; members = ["type Error"; "fn send"; "fn receive"; "async fn close"] }
  let drop_for_stdio_server_transport () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Trait; trait_name = "Drop"; self_type = "StdioServerTransport"; where_clause = "";
      attributes = []; header = "impl Drop for StdioServerTransport"; members = ["fn drop"] }
  let impl_stdio_server_transport () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Inherent; trait_name = ""; self_type = "StdioServerTransport"; where_clause = "";
      attributes = []; header = "impl StdioServerTransport";
      members = [
        "fn start_cleanup"; "pub(super) fn protocol_mode"; "pub(super) fn has_local_cleanup"; "pub(super) fn watch_discovery"; "pub(super) fn process_ref"; "pub(super) fn process_slot";
      ] }
  let impl_stdio_server_command () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Inherent; trait_name = ""; self_type = "StdioServerCommand"; where_clause = "";
      attributes = []; header = "impl StdioServerCommand"; members = ["pub(super) fn new"; "pub(super) fn for_restart"] }
  let impl_local_stdio_server_launcher () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Inherent; trait_name = ""; self_type = "LocalStdioServerLauncher"; where_clause = "";
      attributes = []; header = "impl LocalStdioServerLauncher"; members = ["pub fn new"] }
  let stdio_server_launcher_for_local_stdio_server_launcher () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Trait; trait_name = "StdioServerLauncher"; self_type = "LocalStdioServerLauncher"; where_clause = "";
      attributes = []; header = "impl StdioServerLauncher for LocalStdioServerLauncher"; members = ["fn launch"] }
  let impl_kill_process_group_on_drop () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Inherent; trait_name = ""; self_type = "KillProcessGroupOnDrop"; where_clause = "";
      attributes = ["#[cfg(unix)]"]; header = "impl KillProcessGroupOnDrop"; members = ["fn new"; "fn kill"] }
  let drop_for_kill_process_group_on_drop () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Trait; trait_name = "Drop"; self_type = "KillProcessGroupOnDrop"; where_clause = "";
      attributes = ["#[cfg(unix)]"]; header = "impl Drop for KillProcessGroupOnDrop"; members = ["fn drop"] }
  let sealed_for_local_stdio_server_launcher () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Trait; trait_name = "private::Sealed"; self_type = "LocalStdioServerLauncher"; where_clause = "";
      attributes = []; header = "impl private::Sealed for LocalStdioServerLauncher"; members = [] }
  let impl_local_stdio_server_launcher_2 () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Inherent; trait_name = ""; self_type = "LocalStdioServerLauncher"; where_clause = "";
      attributes = []; header = "impl LocalStdioServerLauncher"; members = ["fn launch_server"] }
  let impl_local_process_terminator () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Inherent; trait_name = ""; self_type = "LocalProcessTerminator"; where_clause = "";
      attributes = []; header = "impl LocalProcessTerminator"; members = ["fn take_leader"; "fn terminate_and_wait"; "fn terminate"; "fn terminate_and_wait"; "fn terminate"; "fn terminate_and_wait"; "fn terminate"] }
  let impl_stdio_server_process_handle () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Inherent; trait_name = ""; self_type = "StdioServerProcessHandle"; where_clause = "";
      attributes = []; header = "impl StdioServerProcessHandle"; members = ["fn local"; "pub(crate) fn executor"; "fn begin_termination"; "fn terminate_and_wait"; "pub(crate) async fn terminate"] }
  let drop_for_stdio_server_process_handle () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Trait; trait_name = "Drop"; self_type = "StdioServerProcessHandle"; where_clause = "";
      attributes = []; header = "impl Drop for StdioServerProcessHandle"; members = ["fn drop"] }
  let impl_executor_stdio_server_launcher () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutorStdioServerLauncher"; where_clause = "";
      attributes = []; header = "impl ExecutorStdioServerLauncher"; members = ["pub fn new"] }
  let stdio_server_launcher_for_executor_stdio_server_launcher () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Trait; trait_name = "StdioServerLauncher"; self_type = "ExecutorStdioServerLauncher"; where_clause = "";
      attributes = []; header = "impl StdioServerLauncher for ExecutorStdioServerLauncher"; members = ["fn launch"] }
  let sealed_for_executor_stdio_server_launcher () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Trait; trait_name = "private::Sealed"; self_type = "ExecutorStdioServerLauncher"; where_clause = "";
      attributes = []; header = "impl private::Sealed for ExecutorStdioServerLauncher"; members = [] }
  let impl_executor_stdio_server_launcher_2 () : impl_block =
    { source = "rmcp-client/src/stdio_server_launcher.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutorStdioServerLauncher"; where_clause = "";
      attributes = []; header = "impl ExecutorStdioServerLauncher"; members = ["async fn launch_server"; "fn process_api_argv"; "fn process_api_env"; "fn os_string_to_process_api_string"; "fn remote_env_policy"] }
  let all = [
    impl_stdio_process_registration (); impl_local_process_cleanup (); impl_stdio_process_ref (); transport_for_stdio_server_transport ();
    drop_for_stdio_server_transport (); impl_stdio_server_transport (); impl_stdio_server_command (); impl_local_stdio_server_launcher ();
    stdio_server_launcher_for_local_stdio_server_launcher (); impl_kill_process_group_on_drop (); drop_for_kill_process_group_on_drop (); sealed_for_local_stdio_server_launcher ();
    impl_local_stdio_server_launcher_2 (); impl_local_process_terminator (); impl_stdio_server_process_handle (); drop_for_stdio_server_process_handle ();
    impl_executor_stdio_server_launcher (); stdio_server_launcher_for_executor_stdio_server_launcher (); sealed_for_executor_stdio_server_launcher (); impl_executor_stdio_server_launcher_2 ();
  ]
end

module RmcpClientSrcStreamableHttpRetry = struct
  let drop_for_http_handshake_guard () : impl_block =
    { source = "rmcp-client/src/streamable_http_retry.rs"; kind = Trait; trait_name = "Drop"; self_type = "HttpHandshakeGuard<'_>"; where_clause = "";
      attributes = []; header = "impl Drop for HttpHandshakeGuard<'_>"; members = ["fn drop"] }
  let impl_rmcp_client () : impl_block =
    { source = "rmcp-client/src/streamable_http_retry.rs"; kind = Inherent; trait_name = ""; self_type = "RmcpClient"; where_clause = "";
      attributes = []; header = "impl RmcpClient";
      members = [
        "pub(super) fn connect_pending_transport_with_initialize_retries"; "async fn connect_with_retries"; "pub fn is_transient_http_initialize_error"; "fn is_retryable_initialize_error";
        "fn is_retryable_client_initialize_error"; "pub(crate) fn task_poll_retry_delay"; "pub(super) fn is_retryable_streamable_http_error";
      ] }
  let all = [
    drop_for_http_handshake_guard (); impl_rmcp_client ();
  ]
end

module RmcpClientSrcToolListChanges = struct
  let impl_tool_list_revision () : impl_block =
    { source = "rmcp-client/src/tool_list_changes.rs"; kind = Inherent; trait_name = ""; self_type = "ToolListRevision"; where_clause = "";
      attributes = []; header = "impl ToolListRevision"; members = ["pub fn current"] }
  let transport_for_tool_list_changes () : impl_block =
    { source = "rmcp-client/src/tool_list_changes.rs"; kind = Trait; trait_name = "Transport<RoleClient>"; self_type = "ToolListChanges<T>"; where_clause = "";
      attributes = []; header = "impl<T: Transport<RoleClient> + 'static> Transport<RoleClient> for ToolListChanges<T>"; members = ["type Error"; "fn send"; "async fn receive"; "fn close"] }
  let all = [
    impl_tool_list_revision (); transport_for_tool_list_changes ();
  ]
end

module RmcpClientSrcToolTask = struct
  let impl_task_options () : impl_block =
    { source = "rmcp-client/src/tool_task.rs"; kind = Inherent; trait_name = ""; self_type = "TaskOptions"; where_clause = "";
      attributes = []; header = "impl TaskOptions"; members = ["pub(crate) fn cancel_on_drop"] }
  let impl_poll_schedule () : impl_block =
    { source = "rmcp-client/src/tool_task.rs"; kind = Inherent; trait_name = ""; self_type = "PollSchedule"; where_clause = "";
      attributes = []; header = "impl PollSchedule"; members = ["fn next_delay"] }
  let impl_progress () : impl_block =
    { source = "rmcp-client/src/tool_task.rs"; kind = Inherent; trait_name = ""; self_type = "Progress<'_>"; where_clause = "";
      attributes = []; header = "impl Progress<'_>"; members = ["async fn report"] }
  let impl_pending_task () : impl_block =
    { source = "rmcp-client/src/tool_task.rs"; kind = Inherent; trait_name = ""; self_type = "PendingTask"; where_clause = "";
      attributes = []; header = "impl PendingTask"; members = ["async fn send"; "async fn poll"; "pub(crate) async fn finish"; "async fn drive"] }
  let drop_for_pending_task () : impl_block =
    { source = "rmcp-client/src/tool_task.rs"; kind = Trait; trait_name = "Drop"; self_type = "PendingTask"; where_clause = "";
      attributes = []; header = "impl Drop for PendingTask"; members = ["fn drop"] }
  let all = [
    impl_task_options (); impl_poll_schedule (); impl_progress (); impl_pending_task ();
    drop_for_pending_task ();
  ]
end

module RmcpClientSrcTraceContext = struct
  let impl_mcp_request_trace () : impl_block =
    { source = "rmcp-client/src/trace_context.rs"; kind = Inherent; trait_name = ""; self_type = "McpRequestTrace"; where_clause = "";
      attributes = []; header = "impl McpRequestTrace"; members = ["pub fn from_w3c"; "pub fn current"; "pub async fn scope"] }
  let all = [
    impl_mcp_request_trace ();
  ]
end

module RmcpClientSrcUserVerification = struct
  let impl_user_verification_reason () : impl_block =
    { source = "rmcp-client/src/user_verification.rs"; kind = Inherent; trait_name = ""; self_type = "UserVerificationReason"; where_clause = "";
      attributes = []; header = "impl UserVerificationReason"; members = ["pub fn from_meta"; "pub fn into_meta"] }
  let all = [
    impl_user_verification_reason ();
  ]
end

module RmcpClientSrcUserVerificationCancellationTests = struct
  let server_handler_for_elicitation_test_server () : impl_block =
    { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; kind = Trait; trait_name = "ServerHandler"; self_type = "ElicitationTestServer"; where_clause = "";
      attributes = []; header = "impl ServerHandler for ElicitationTestServer"; members = [] }
  let in_process_transport_factory_for_elicitation_test_transport () : impl_block =
    { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; kind = Trait; trait_name = "InProcessTransportFactory"; self_type = "ElicitationTestTransport"; where_clause = "";
      attributes = []; header = "impl InProcessTransportFactory for ElicitationTestTransport"; members = ["fn open"] }
  let all = [
    server_handler_for_elicitation_test_server (); in_process_transport_factory_for_elicitation_test_transport ();
  ]
end

module RmcpClientSrcUtils = struct
  let impl_env_var_guard () : impl_block =
    { source = "rmcp-client/src/utils.rs"; kind = Inherent; trait_name = ""; self_type = "EnvVarGuard"; where_clause = "";
      attributes = []; header = "impl EnvVarGuard"; members = ["fn set"] }
  let drop_for_env_var_guard () : impl_block =
    { source = "rmcp-client/src/utils.rs"; kind = Trait; trait_name = "Drop"; self_type = "EnvVarGuard"; where_clause = "";
      attributes = []; header = "impl Drop for EnvVarGuard"; members = ["fn drop"] }
  let all = [
    impl_env_var_guard (); drop_for_env_var_guard ();
  ]
end

module RmcpClientSrcWwwAuthenticate = struct
  let impl_bearer_challenge () : impl_block =
    { source = "rmcp-client/src/www_authenticate.rs"; kind = Inherent; trait_name = ""; self_type = "BearerChallenge"; where_clause = "";
      attributes = []; header = "impl BearerChallenge"; members = ["fn add_parameter"; "fn into_insufficient_scope"] }
  let all = [
    impl_bearer_challenge ();
  ]
end

module RmcpClientSrcBinRmcpTestServer = struct
  let impl_test_tool_server () : impl_block =
    { source = "rmcp-client/src/bin/rmcp_test_server.rs"; kind = Inherent; trait_name = ""; self_type = "TestToolServer"; where_clause = "";
      attributes = []; header = "impl TestToolServer"; members = ["fn new"; "fn echo_tool"] }
  let server_handler_for_test_tool_server () : impl_block =
    { source = "rmcp-client/src/bin/rmcp_test_server.rs"; kind = Trait; trait_name = "ServerHandler"; self_type = "TestToolServer"; where_clause = "";
      attributes = []; header = "impl ServerHandler for TestToolServer"; members = ["fn get_info"; "fn list_tools"; "async fn call_tool"] }
  let all = [
    impl_test_tool_server (); server_handler_for_test_tool_server ();
  ]
end

module RmcpClientSrcBinTestStdioServer = struct
  let impl_test_tool_server () : impl_block =
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; kind = Inherent; trait_name = ""; self_type = "TestToolServer"; where_clause = "";
      attributes = []; header = "impl TestToolServer";
      members = [
        "fn new"; "fn echo_tool"; "fn echo_dash_tool"; "fn build_echo_tool"; "fn cwd_tool"; "fn client_capabilities_tool"; "fn sync_tool"; "fn sync_readonly_tool";
        "fn image_tool"; "fn image_scenario_tool"; "fn memo_resource"; "fn memo_template"; "fn memo_text";
      ] }
  let server_handler_for_test_tool_server () : impl_block =
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; kind = Trait; trait_name = "ServerHandler"; self_type = "TestToolServer"; where_clause = "";
      attributes = []; header = "impl ServerHandler for TestToolServer"; members = ["fn get_info"; "fn list_tools"; "fn list_resources"; "async fn list_resource_templates"; "async fn read_resource"; "async fn on_custom_request"; "async fn call_tool"] }
  let impl_test_tool_server_2 () : impl_block =
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; kind = Inherent; trait_name = ""; self_type = "TestToolServer"; where_clause = "";
      attributes = []; header = "impl TestToolServer"; members = ["fn parse_call_args"; "fn image_scenario_result"; "async fn sync_result"; "fn structured_result"] }
  let all = [
    impl_test_tool_server (); server_handler_for_test_tool_server (); impl_test_tool_server_2 ();
  ]
end

module RmcpClientSrcBinTestStreamableHttpServer = struct
  let server_handler_for_test_tool_server () : impl_block =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; kind = Trait; trait_name = "ServerHandler"; self_type = "TestToolServer"; where_clause = "";
      attributes = []; header = "impl ServerHandler for TestToolServer"; members = ["fn get_info"; "fn list_tools"; "fn list_resources"; "async fn list_resource_templates"; "async fn read_resource"; "async fn call_tool"] }
  let impl_test_tool_server () : impl_block =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; kind = Inherent; trait_name = ""; self_type = "TestToolServer"; where_clause = "";
      attributes = []; header = "impl TestToolServer"; members = ["fn new"; "fn echo_tool"; "fn memo_resource"; "fn memo_template"; "fn memo_text"] }
  let all = [
    server_handler_for_test_tool_server (); impl_test_tool_server ();
  ]
end

module RmcpClientSrcLocalStdioIoWindows = struct
  let impl_stdio () : impl_block =
    { source = "rmcp-client/src/local_stdio_io/windows.rs"; kind = Inherent; trait_name = ""; self_type = "Stdio"; where_clause = "";
      attributes = []; header = "impl Stdio"; members = ["pub(super) fn configure"] }
  let impl_pipe_security () : impl_block =
    { source = "rmcp-client/src/local_stdio_io/windows.rs"; kind = Inherent; trait_name = ""; self_type = "PipeSecurity"; where_clause = "";
      attributes = []; header = "impl PipeSecurity"; members = ["fn new"] }
  let drop_for_pipe_security () : impl_block =
    { source = "rmcp-client/src/local_stdio_io/windows.rs"; kind = Trait; trait_name = "Drop"; self_type = "PipeSecurity"; where_clause = "";
      attributes = []; header = "impl Drop for PipeSecurity"; members = ["fn drop"] }
  let all = [
    impl_stdio (); impl_pipe_security (); drop_for_pipe_security ();
  ]
end

module RmcpClientSrcOauthCredentialStore = struct
  let impl_o_auth_credential_store () : impl_block =
    { source = "rmcp-client/src/oauth/credential_store.rs"; kind = Inherent; trait_name = ""; self_type = "OAuthCredentialStore<K>"; where_clause = "";
      attributes = []; header = "impl<K: KeyringStore + Clone + 'static> OAuthCredentialStore<K>";
      members = [
        "pub(crate) fn new"; "pub(crate) async fn refresh_if_needed"; "pub(super) async fn access_token"; "pub(crate) async fn stored_credentials"; "pub(crate) async fn acquire_transaction_guard";
        "async fn lock_credentials"; "fn validate_connection";
      ] }
  let credential_store_for_o_auth_credential_store () : impl_block =
    { source = "rmcp-client/src/oauth/credential_store.rs"; kind = Trait; trait_name = "CredentialStore"; self_type = "OAuthCredentialStore<K>"; where_clause = "";
      attributes = []; header = "impl<K: KeyringStore + Clone + 'static> CredentialStore for OAuthCredentialStore<K>"; members = ["fn load"; "fn save"; "fn clear"; "fn on_refresh_token_rejected"; "fn acquire_refresh_guard"] }
  let all = [
    impl_o_auth_credential_store (); credential_store_for_o_auth_credential_store ();
  ]
end

module RmcpClientSrcOauthEmaIdentity = struct
  let debug_for_ema_credential_lease () : impl_block =
    { source = "rmcp-client/src/oauth/ema_identity.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "EmaCredentialLease"; where_clause = "";
      attributes = []; header = "impl std::fmt::Debug for EmaCredentialLease"; members = ["fn fmt"] }
  let impl_stored_o_auth_credential_snapshot () : impl_block =
    { source = "rmcp-client/src/oauth/ema_identity.rs"; kind = Inherent; trait_name = ""; self_type = "StoredOAuthCredentialSnapshot"; where_clause = "";
      attributes = []; header = "impl StoredOAuthCredentialSnapshot"; members = ["pub async fn pin_ema_credentials"; "async fn pin_ema_credentials_in"] }
  let impl_ema_credential_snapshot () : impl_block =
    { source = "rmcp-client/src/oauth/ema_identity.rs"; kind = Inherent; trait_name = ""; self_type = "EmaCredentialSnapshot"; where_clause = "";
      attributes = []; header = "impl EmaCredentialSnapshot"; members = ["pub async fn acquire_current_ema_credentials"; "pub async fn invalidate_ema_credentials_if_current"; "async fn invalidate_ema_credentials_if_current_in"] }
  let impl_stored_o_auth_credential_snapshot_2 () : impl_block =
    { source = "rmcp-client/src/oauth/ema_identity.rs"; kind = Inherent; trait_name = ""; self_type = "StoredOAuthCredentialSnapshot"; where_clause = "";
      attributes = []; header = "impl StoredOAuthCredentialSnapshot"; members = ["pub(crate) fn load_ema_credentials"] }
  let all = [
    debug_for_ema_credential_lease (); impl_stored_o_auth_credential_snapshot (); impl_ema_credential_snapshot (); impl_stored_o_auth_credential_snapshot_2 ();
  ]
end

module RmcpClientSrcOauthEmaIdentityTests = struct
  let keyring_store_for_tracing_keyring_store () : impl_block =
    { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; kind = Trait; trait_name = "KeyringStore"; self_type = "TracingKeyringStore"; where_clause = "";
      attributes = []; header = "impl KeyringStore for TracingKeyringStore"; members = ["fn load"; "fn save"; "fn delete"] }
  let all = [
    keyring_store_for_tracing_keyring_store ();
  ]
end

module RmcpClientSrcOauthEnterpriseGeneration = struct
  let impl_enterprise_o_auth_generation_file () : impl_block =
    { source = "rmcp-client/src/oauth/enterprise_generation.rs"; kind = Inherent; trait_name = ""; self_type = "EnterpriseOAuthGenerationFile"; where_clause = "";
      attributes = []; header = "impl EnterpriseOAuthGenerationFile"; members = ["pub(crate) fn open"; "pub(crate) fn current"; "pub(crate) fn replace"] }
  let all = [
    impl_enterprise_o_auth_generation_file ();
  ]
end

module RmcpClientSrcOauthRefreshLock = struct
  let impl_refresh_credential_lock () : impl_block =
    { source = "rmcp-client/src/oauth/refresh_lock.rs"; kind = Inherent; trait_name = ""; self_type = "RefreshCredentialLock"; where_clause = "";
      attributes = []; header = "impl RefreshCredentialLock"; members = ["pub(crate) async fn acquire_for_server"; "async fn acquire_in"] }
  let all = [
    impl_refresh_credential_lock ();
  ]
end

module RmcpClientSrcOauthRefreshTransaction = struct
  let impl_o_auth_persistor () : impl_block =
    { source = "rmcp-client/src/oauth/refresh_transaction.rs"; kind = Inherent; trait_name = ""; self_type = "OAuthPersistor"; where_clause = "";
      attributes = []; header = "impl OAuthPersistor"; members = ["pub(crate) async fn refresh_if_needed"; "pub(super) async fn refresh_if_needed_in"; "async fn refresh_transaction"; "async fn recover_after_failed_refresh"] }
  let all = [
    impl_o_auth_persistor ();
  ]
end

module RmcpClientSrcOauthResolvedStore = struct
  let partial_eq_for_resolved_o_auth_credential_store () : impl_block =
    { source = "rmcp-client/src/oauth/resolved_store.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "ResolvedOAuthCredentialStore"; where_clause = "";
      attributes = []; header = "impl PartialEq for ResolvedOAuthCredentialStore"; members = ["fn eq"] }
  let eq_for_resolved_o_auth_credential_store () : impl_block =
    { source = "rmcp-client/src/oauth/resolved_store.rs"; kind = Trait; trait_name = "Eq"; self_type = "ResolvedOAuthCredentialStore"; where_clause = "";
      attributes = []; header = "impl Eq for ResolvedOAuthCredentialStore"; members = [] }
  let impl_resolved_o_auth_credential_store () : impl_block =
    { source = "rmcp-client/src/oauth/resolved_store.rs"; kind = Inherent; trait_name = ""; self_type = "ResolvedOAuthCredentialStore"; where_clause = "";
      attributes = []; header = "impl ResolvedOAuthCredentialStore";
      members = [
        "pub(crate) fn file"; "pub(crate) fn keyring"; "fn with_policy"; "pub(crate) fn load"; "pub(crate) fn try_load"; "pub(crate) fn save"; "pub(crate) fn save_with_refresh_telemetry";
        "pub(crate) fn retire_refresh_token_if_matches"; "pub(crate) fn delete";
      ] }
  let all = [
    partial_eq_for_resolved_o_auth_credential_store (); eq_for_resolved_o_auth_credential_store (); impl_resolved_o_auth_credential_store ();
  ]
end

module RmcpClientSrcOauthRuntime = struct
  let impl_o_auth_runtime () : impl_block =
    { source = "rmcp-client/src/oauth/runtime.rs"; kind = Inherent; trait_name = ""; self_type = "OAuthRuntime"; where_clause = "";
      attributes = []; header = "impl OAuthRuntime";
      members = [
        "pub(crate) async fn cleanup_access_token"; "pub(crate) async fn refresh_if_needed"; "pub(crate) async fn get_access_token"; "pub(crate) async fn refresh_access_token";
        "async fn access_token"; "fn authorization_manager";
      ] }
  let all = [
    impl_o_auth_runtime ();
  ]
end

module RmcpClientSrcOauthStoreLock = struct
  let impl_o_auth_store () : impl_block =
    { source = "rmcp-client/src/oauth/store_lock.rs"; kind = Inherent; trait_name = ""; self_type = "OAuthStore"; where_clause = "";
      attributes = []; header = "impl OAuthStore"; members = ["fn lock_filename"] }
  let display_for_o_auth_store () : impl_block =
    { source = "rmcp-client/src/oauth/store_lock.rs"; kind = Trait; trait_name = "std::fmt::Display"; self_type = "OAuthStore"; where_clause = "";
      attributes = []; header = "impl std::fmt::Display for OAuthStore"; members = ["fn fmt"] }
  let drop_for_lock_hold_telemetry () : impl_block =
    { source = "rmcp-client/src/oauth/store_lock.rs"; kind = Trait; trait_name = "Drop"; self_type = "LockHoldTelemetry"; where_clause = "";
      attributes = []; header = "impl Drop for LockHoldTelemetry"; members = ["fn drop"] }
  let impl_o_auth_store_lock () : impl_block =
    { source = "rmcp-client/src/oauth/store_lock.rs"; kind = Inherent; trait_name = ""; self_type = "OAuthStoreLock"; where_clause = "";
      attributes = []; header = "impl OAuthStoreLock"; members = ["pub(super) fn acquire_for_write"; "pub(super) fn acquire_for_read"; "pub(super) fn try_acquire_for_read"; "fn acquire_with_timeout"; "fn acquire_in_with_mode"] }
  let all = [
    impl_o_auth_store (); display_for_o_auth_store (); drop_for_lock_hold_telemetry (); impl_o_auth_store_lock ();
  ]
end

module RmcpClientSrcOauthTestSupport = struct
  let impl_temp_codex_home () : impl_block =
    { source = "rmcp-client/src/oauth/test_support.rs"; kind = Inherent; trait_name = ""; self_type = "TempCodexHome"; where_clause = "";
      attributes = []; header = "impl TempCodexHome"; members = ["pub(crate) fn new"; "pub(super) fn path"] }
  let drop_for_temp_codex_home () : impl_block =
    { source = "rmcp-client/src/oauth/test_support.rs"; kind = Trait; trait_name = "Drop"; self_type = "TempCodexHome"; where_clause = "";
      attributes = []; header = "impl Drop for TempCodexHome"; members = ["fn drop"] }
  let impl_gated_keyring_store () : impl_block =
    { source = "rmcp-client/src/oauth/test_support.rs"; kind = Inherent; trait_name = ""; self_type = "GatedKeyringStore"; where_clause = "";
      attributes = []; header = "impl GatedKeyringStore"; members = ["pub(crate) fn new"] }
  let keyring_store_for_gated_keyring_store () : impl_block =
    { source = "rmcp-client/src/oauth/test_support.rs"; kind = Trait; trait_name = "KeyringStore"; self_type = "GatedKeyringStore"; where_clause = "";
      attributes = []; header = "impl KeyringStore for GatedKeyringStore"; members = ["fn load"; "fn save"; "fn delete"] }
  let all = [
    impl_temp_codex_home (); drop_for_temp_codex_home (); impl_gated_keyring_store (); keyring_store_for_gated_keyring_store ();
  ]
end

module RmcpClientSrcOauthTransport = struct
  let impl_o_auth_streamable_http_client () : impl_block =
    { source = "rmcp-client/src/oauth/transport.rs"; kind = Inherent; trait_name = ""; self_type = "OAuthStreamableHttpClient"; where_clause = "";
      attributes = []; header = "impl OAuthStreamableHttpClient"; members = ["pub(crate) fn new"; "async fn call_with_auth"] }
  let streamable_http_client_for_o_auth_streamable_http_client () : impl_block =
    { source = "rmcp-client/src/oauth/transport.rs"; kind = Trait; trait_name = "StreamableHttpClient"; self_type = "OAuthStreamableHttpClient"; where_clause = "";
      attributes = []; header = "impl StreamableHttpClient for OAuthStreamableHttpClient"; members = ["type Error"; "async fn post_message"; "async fn get_stream"; "async fn delete_session"] }
  let all = [
    impl_o_auth_streamable_http_client (); streamable_http_client_for_o_auth_streamable_http_client ();
  ]
end

module RmcpClientSrcOauthTestsPersistorTests = struct
  let subscriber_for_lock_contention_subscriber () : impl_block =
    { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; kind = Trait; trait_name = "Subscriber"; self_type = "LockContentionSubscriber"; where_clause = "";
      attributes = []; header = "impl Subscriber for LockContentionSubscriber"; members = ["fn enabled"; "fn register_callsite"; "fn max_level_hint"; "fn new_span"; "fn record"; "fn record_follows_from"; "fn event"; "fn enter"; "fn exit"] }
  let all = [
    subscriber_for_lock_contention_subscriber ();
  ]
end

module RmcpClientSrcOauthTestsStoreLockTests = struct
  let subscriber_for_lock_contention_subscriber () : impl_block =
    { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; kind = Trait; trait_name = "Subscriber"; self_type = "LockContentionSubscriber"; where_clause = "";
      attributes = []; header = "impl Subscriber for LockContentionSubscriber"; members = ["fn enabled"; "fn register_callsite"; "fn max_level_hint"; "fn new_span"; "fn record"; "fn record_follows_from"; "fn event"; "fn enter"; "fn exit"] }
  let all = [
    subscriber_for_lock_contention_subscriber ();
  ]
end

module RmcpClientTestsForeignStdioCwd = struct
  let exec_backend_for_recording_exec_backend () : impl_block =
    { source = "rmcp-client/tests/foreign_stdio_cwd.rs"; kind = Trait; trait_name = "ExecBackend"; self_type = "RecordingExecBackend"; where_clause = "";
      attributes = []; header = "impl ExecBackend for RecordingExecBackend"; members = ["fn start"] }
  let all = [
    exec_backend_for_recording_exec_backend ();
  ]
end

module RmcpClientTestsMcpEvents = struct
  let auth_provider_for_revocable_auth () : impl_block =
    { source = "rmcp-client/tests/mcp_events.rs"; kind = Trait; trait_name = "AuthProvider"; self_type = "RevocableAuth"; where_clause = "";
      attributes = []; header = "impl AuthProvider for RevocableAuth"; members = ["fn add_auth_headers"] }
  let drop_for_stream_closed () : impl_block =
    { source = "rmcp-client/tests/mcp_events.rs"; kind = Trait; trait_name = "Drop"; self_type = "StreamClosed"; where_clause = "";
      attributes = []; header = "impl Drop for StreamClosed"; members = ["fn drop"] }
  let all = [
    auth_provider_for_revocable_auth (); drop_for_stream_closed ();
  ]
end

module RmcpClientTestsStdioStderrCleanup = struct
  let write_for_test_log_writer () : impl_block =
    { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; kind = Trait; trait_name = "Write"; self_type = "TestLogWriter"; where_clause = "";
      attributes = []; header = "impl Write for TestLogWriter"; members = ["fn write"; "fn flush"] }
  let drop_for_escaped_child () : impl_block =
    { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; kind = Trait; trait_name = "Drop"; self_type = "EscapedChild"; where_clause = "";
      attributes = []; header = "impl Drop for EscapedChild"; members = ["fn drop"] }
  let all = [
    write_for_test_log_writer (); drop_for_escaped_child ();
  ]
end

module RmcpClientTestsStreamableHttpOauthStorePinning = struct
  let impl_recording_http_client () : impl_block =
    { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; kind = Inherent; trait_name = ""; self_type = "RecordingHttpClient"; where_clause = "";
      attributes = []; header = "impl RecordingHttpClient"; members = ["fn new"; "fn record_request"; "fn bearer_tokens"] }
  let http_client_for_recording_http_client () : impl_block =
    { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "RecordingHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for RecordingHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let credential_api_for_test_credential () : impl_block =
    { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; kind = Trait; trait_name = "CredentialApi"; self_type = "TestCredential"; where_clause = "";
      attributes = []; header = "impl CredentialApi for TestCredential"; members = ["fn set_secret"; "fn get_secret"; "fn delete_credential"; "fn as_any"] }
  let credential_builder_api_for_test_credential_builder () : impl_block =
    { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; kind = Trait; trait_name = "CredentialBuilderApi"; self_type = "TestCredentialBuilder"; where_clause = "";
      attributes = []; header = "impl CredentialBuilderApi for TestCredentialBuilder"; members = ["fn build"; "fn as_any"; "fn persistence"] }
  let all = [
    impl_recording_http_client (); http_client_for_recording_http_client (); credential_api_for_test_credential (); credential_builder_api_for_test_credential_builder ();
  ]
end

module RmcpClientTestsStreamableHttpRecovery = struct
  let impl_fail_first_initialize_http_client () : impl_block =
    { source = "rmcp-client/tests/streamable_http_recovery.rs"; kind = Inherent; trait_name = ""; self_type = "FailFirstInitializeHttpClient"; where_clause = "";
      attributes = []; header = "impl FailFirstInitializeHttpClient"; members = ["fn new"; "fn initialize_attempts"; "fn fail_next_initialize"] }
  let http_client_for_fail_first_initialize_http_client () : impl_block =
    { source = "rmcp-client/tests/streamable_http_recovery.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "FailFirstInitializeHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for FailFirstInitializeHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    impl_fail_first_initialize_http_client (); http_client_for_fail_first_initialize_http_client ();
  ]
end

module RmcpClientTestsStreamableHttpTestSupport = struct
  let drop_for_exec_server_process () : impl_block =
    { source = "rmcp-client/tests/streamable_http_test_support.rs"; kind = Trait; trait_name = "Drop"; self_type = "ExecServerProcess"; where_clause = "";
      attributes = []; header = "impl Drop for ExecServerProcess"; members = ["fn drop"] }
  let all = [
    drop_for_exec_server_process ();
  ]
end

module RmcpClientTestsMcp2026MrtrTasks = struct
  let mcp_request_hook_for_method_hook () : impl_block =
    { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; kind = Trait; trait_name = "McpRequestHook"; self_type = "MethodHook"; where_clause = "";
      attributes = []; header = "impl McpRequestHook for MethodHook"; members = ["fn prepare"] }
  let wake_for_result_ready () : impl_block =
    { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; kind = Trait; trait_name = "std::task::Wake"; self_type = "ResultReady"; where_clause = "";
      attributes = []; header = "impl std::task::Wake for ResultReady"; members = ["fn wake"] }
  let all = [
    mcp_request_hook_for_method_hook (); wake_for_result_ready ();
  ]
end

let all_impls =
  List.concat [
    RmcpClientSrcAuthStatus.all; RmcpClientSrcBoundedStdioTransport.all; RmcpClientSrcElicitationClientService.all; RmcpClientSrcEmaAuth.all;
    RmcpClientSrcEmaAuthPolicy.all; RmcpClientSrcEmaExchange.all; RmcpClientSrcEmaHttpClient.all; RmcpClientSrcEmaHttpClientRegressionTests.all;
    RmcpClientSrcEmaHttpClientTests.all; RmcpClientSrcEmaIdentity.all; RmcpClientSrcEmaResource.all; RmcpClientSrcEnterpriseOauthLogin.all;
    RmcpClientSrcEnterpriseOauthLoginTests.all; RmcpClientSrcEnterpriseOauthLogoutTests.all; RmcpClientSrcEventNotificationTransport.all; RmcpClientSrcExecutorProcessTransport.all;
    RmcpClientSrcExecutorProcessTransportTests.all; RmcpClientSrcHttpClientAdapter.all; RmcpClientSrcHttpClientAdapterTests.all; RmcpClientSrcHttpClientRedirect.all;
    RmcpClientSrcHttpClientRedirectTests.all; RmcpClientSrcHttpHeaders.all; RmcpClientSrcHttpRequestAuth.all; RmcpClientSrcLocalStdioTransport.all;
    RmcpClientSrcLoggingClientHandler.all; RmcpClientSrcOauth.all; RmcpClientSrcOauthClientCredentials.all; RmcpClientSrcOauthHttpClient.all;
    RmcpClientSrcOauthHttpClientSecurityTests.all; RmcpClientSrcOauthRefreshTelemetry.all; RmcpClientSrcOrderedByteTransport.all; RmcpClientSrcParentSocket.all;
    RmcpClientSrcParentSocketWindows.all; RmcpClientSrcPerformOauthLogin.all; RmcpClientSrcProgramResolver.all; RmcpClientSrcProtocolMode.all;
    RmcpClientSrcRecoveryHandshakeCleanup.all; RmcpClientSrcRecoveryHandshakeCleanupTests.all; RmcpClientSrcRequestCancellation.all; RmcpClientSrcRequestHook.all;
    RmcpClientSrcRequestHookTests.all; RmcpClientSrcRmcpClient.all; RmcpClientSrcServiceError.all; RmcpClientSrcSessionExpiryTransport.all;
    RmcpClientSrcStdioServerLauncher.all; RmcpClientSrcStreamableHttpRetry.all; RmcpClientSrcToolListChanges.all; RmcpClientSrcToolTask.all;
    RmcpClientSrcTraceContext.all; RmcpClientSrcUserVerification.all; RmcpClientSrcUserVerificationCancellationTests.all; RmcpClientSrcUtils.all;
    RmcpClientSrcWwwAuthenticate.all; RmcpClientSrcBinRmcpTestServer.all; RmcpClientSrcBinTestStdioServer.all; RmcpClientSrcBinTestStreamableHttpServer.all;
    RmcpClientSrcLocalStdioIoWindows.all; RmcpClientSrcOauthCredentialStore.all; RmcpClientSrcOauthEmaIdentity.all; RmcpClientSrcOauthEmaIdentityTests.all;
    RmcpClientSrcOauthEnterpriseGeneration.all; RmcpClientSrcOauthRefreshLock.all; RmcpClientSrcOauthRefreshTransaction.all; RmcpClientSrcOauthResolvedStore.all;
    RmcpClientSrcOauthRuntime.all; RmcpClientSrcOauthStoreLock.all; RmcpClientSrcOauthTestSupport.all; RmcpClientSrcOauthTransport.all;
    RmcpClientSrcOauthTestsPersistorTests.all; RmcpClientSrcOauthTestsStoreLockTests.all; RmcpClientTestsForeignStdioCwd.all; RmcpClientTestsMcpEvents.all;
    RmcpClientTestsStdioStderrCleanup.all; RmcpClientTestsStreamableHttpOauthStorePinning.all; RmcpClientTestsStreamableHttpRecovery.all; RmcpClientTestsStreamableHttpTestSupport.all;
    RmcpClientTestsMcp2026MrtrTasks.all;
  ]
let total_members = total_members_of all_impls
