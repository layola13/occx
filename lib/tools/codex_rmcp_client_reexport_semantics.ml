(* Completeness deepening round 21 (2026-12-25, tools
   line): remaining named surface is 0 and the fn,
   non-fn item, impl-block and module-declaration
   layers are closed, so this round opens the
   re-export layer -- every [pub use] / [pub(crate)
   use] / [pub(super) use] declaration, the public
   type/name surface each owning crate presents.
   Masked census over the 18 owning crates (upstream
   52baeae; registry/selftest/named-surface text
   excluded; string/comment/char-literal masked)
   finds 688 re-export declarations (590 pub, 94
   pub(crate), 4 pub(super); 53 source files; 9 glob,
   21 aliased, no grouped use trees -- rustfmt has
   split every group into single-leaf declarations,
   so 688 leaves; 3 with an immediately preceding
   attribute/doc line), every header absent verbatim
   from occx/lib/tools body text, and an anywhere
   (not only line-start) recount also finds 688, so
   the denominator has no inline remainder.  This
   module bodies the rmcp-client share
   (111 occurrences) semantic 1:1: each
   declaration is a real binding returning its
   source, visibility, attributes verbatim,
   declaration header verbatim (whitespace
   collapsed), the use-tree root segment and the
   expanded leaf paths (alias kept as [path as
   name], glob kept as [path::*]).  Host effects
   stay with the caller via [run]'s check callback.
   ococ overlap: ococ has no re-export surface;
   registered only, no replacement.  Private [use]
   imports are the next, much larger layer and are
   not claimed here. *)

type reexport_decl = {
  source : string; visibility : string;
  attributes : string list; header : string;
  root : string; leaves : string list; }
let bodied_occurrences = 111
let run ~check decl = check decl
let count_visibility vis decls =
  List.length (List.filter (fun d -> d.visibility = vis) decls)
let public_decls decls =
  List.filter (fun d -> d.visibility = "pub") decls
let crate_decls decls =
  List.filter (fun d -> d.visibility = "pub(crate)") decls
let find_root root decls =
  List.filter (fun d -> d.root = root) decls
let exported_name decl =
  match decl.leaves with
  | [] -> ""
  | leaf :: _ ->
      let base =
        let rec find_as i =
          if i + 4 > String.length leaf then None
          else if String.sub leaf i 4 = " as " then Some i
          else find_as (i + 1)
        in
        match find_as 0 with
        | Some i ->
            String.sub leaf (i + 4) (String.length leaf - i - 4)
        | None -> leaf
      in
      (match String.rindex_opt base ':' with
       | Some i -> String.sub base (i + 1) (String.length base - i - 1)
       | None -> base)
let find_export name decls =
  List.filter (fun d -> exported_name d = name) decls
let is_glob decl =
  List.exists
    (fun l ->
      let n = String.length l in
      n >= 3 && String.sub l (n - 3) 3 = "::*")
    decl.leaves
let is_alias decl =
  List.exists
    (fun l ->
      let rec go i =
        i + 4 <= String.length l
        && (String.sub l i 4 = " as " || go (i + 1))
      in
      go 0)
    decl.leaves
let total_leaves_of decls =
  List.fold_left (fun acc d -> acc + List.length d.leaves) 0 decls


module RmcpClientSrcHttpClientAdapter = struct
  let use_recoveryhandshakecleanup () : reexport_decl =
    { source = "rmcp-client/src/http_client_adapter.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use recovery_handshake_cleanup::RecoveryHandshakeCleanup;";
      root = "recovery_handshake_cleanup"; leaves = ["recovery_handshake_cleanup::RecoveryHandshakeCleanup"] }
  let use_recoveryhandshakeguard () : reexport_decl =
    { source = "rmcp-client/src/http_client_adapter.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use recovery_handshake_cleanup::RecoveryHandshakeGuard;";
      root = "recovery_handshake_cleanup"; leaves = ["recovery_handshake_cleanup::RecoveryHandshakeGuard"] }
  let all = [
    use_recoveryhandshakecleanup ();
    use_recoveryhandshakeguard ();
  ]
end

module RmcpClientSrcLib = struct
  let use_mcpauthstate () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_status::McpAuthState;";
      root = "auth_status"; leaves = ["auth_status::McpAuthState"] }
  let use_mcploginrequirement () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_status::McpLoginRequirement;";
      root = "auth_status"; leaves = ["auth_status::McpLoginRequirement"] }
  let use_oauthdiscoverytimeout () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_status::OAuthDiscoveryTimeout;";
      root = "auth_status"; leaves = ["auth_status::OAuthDiscoveryTimeout"] }
  let use_streamablehttpoauthdiscovery () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_status::StreamableHttpOAuthDiscovery;";
      root = "auth_status"; leaves = ["auth_status::StreamableHttpOAuthDiscovery"] }
  let use_determine_streamable_http_auth_status () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_status::determine_streamable_http_auth_status;";
      root = "auth_status"; leaves = ["auth_status::determine_streamable_http_auth_status"] }
  let use_determine_streamable_http_auth_status_from_credentials () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_status::determine_streamable_http_auth_status_from_credentials;";
      root = "auth_status"; leaves = ["auth_status::determine_streamable_http_auth_status_from_credentials"] }
  let use_discover_streamable_http_oauth () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_status::discover_streamable_http_oauth;";
      root = "auth_status"; leaves = ["auth_status::discover_streamable_http_oauth"] }
  let use_mcpauthstatus () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_protocol::protocol::McpAuthStatus;";
      root = "codex_protocol"; leaves = ["codex_protocol::protocol::McpAuthStatus"] }
  let use_emaauthtokenexchangerequest () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_auth::EmaAuthTokenExchangeRequest;";
      root = "ema_auth"; leaves = ["ema_auth::EmaAuthTokenExchangeRequest"] }
  let use_exchange_ema_auth_token () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_auth::exchange_ema_auth_token;";
      root = "ema_auth"; leaves = ["ema_auth::exchange_ema_auth_token"] }
  let use_emaauthfailure () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_auth_policy::EmaAuthFailure;";
      root = "ema_auth_policy"; leaves = ["ema_auth_policy::EmaAuthFailure"] }
  let use_emacredentialkind () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_auth_policy::EmaCredentialKind;";
      root = "ema_auth_policy"; leaves = ["ema_auth_policy::EmaCredentialKind"] }
  let use_emaerrordetail () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_auth_policy::EmaErrorDetail;";
      root = "ema_auth_policy"; leaves = ["ema_auth_policy::EmaErrorDetail"] }
  let use_emainvalidgrantsource () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_auth_policy::EmaInvalidGrantSource;";
      root = "ema_auth_policy"; leaves = ["ema_auth_policy::EmaInvalidGrantSource"] }
  let use_ematokensourceerror () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_auth_policy::EmaTokenSourceError;";
      root = "ema_auth_policy"; leaves = ["ema_auth_policy::EmaTokenSourceError"] }
  let use_validate_ema_auth_resource () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_auth_policy::validate_ema_auth_resource;";
      root = "ema_auth_policy"; leaves = ["ema_auth_policy::validate_ema_auth_resource"] }
  let use_emaaccesstoken () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_exchange::EmaAccessToken;";
      root = "ema_exchange"; leaves = ["ema_exchange::EmaAccessToken"] }
  let use_emaauthenticatedhttpclient () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_http_client::EmaAuthenticatedHttpClient;";
      root = "ema_http_client"; leaves = ["ema_http_client::EmaAuthenticatedHttpClient"] }
  let use_emarequestauthority () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_http_client::EmaRequestAuthority;";
      root = "ema_http_client"; leaves = ["ema_http_client::EmaRequestAuthority"] }
  let use_ematokensource () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_http_client::EmaTokenSource;";
      root = "ema_http_client"; leaves = ["ema_http_client::EmaTokenSource"] }
  let use_emaidpidentity () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_identity::EmaIdpIdentity;";
      root = "ema_identity"; leaves = ["ema_identity::EmaIdpIdentity"] }
  let use_emaidpidentityrequest () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_identity::EmaIdpIdentityRequest;";
      root = "ema_identity"; leaves = ["ema_identity::EmaIdpIdentityRequest"] }
  let use_account_oidc_identity_is_usable () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_identity::account_oidc_identity_is_usable;";
      root = "ema_identity"; leaves = ["ema_identity::account_oidc_identity_is_usable"] }
  let use_account_oidc_issuer_hint () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_identity::account_oidc_issuer_hint;";
      root = "ema_identity"; leaves = ["ema_identity::account_oidc_issuer_hint"] }
  let use_resolve_ema_account_idp_identity () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_identity::resolve_ema_account_idp_identity;";
      root = "ema_identity"; leaves = ["ema_identity::resolve_ema_account_idp_identity"] }
  let use_resolve_ema_idp_identity () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_identity::resolve_ema_idp_identity;";
      root = "ema_identity"; leaves = ["ema_identity::resolve_ema_idp_identity"] }
  let use_stored_ema_identity_is_usable () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_identity::stored_ema_identity_is_usable;";
      root = "ema_identity"; leaves = ["ema_identity::stored_ema_identity_is_usable"] }
  let use_enterpriseoauthcredentialguard () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use enterprise_oauth_login::EnterpriseOAuthCredentialGuard;";
      root = "enterprise_oauth_login"; leaves = ["enterprise_oauth_login::EnterpriseOAuthCredentialGuard"] }
  let use_enterpriseoauthcredentials () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use enterprise_oauth_login::EnterpriseOAuthCredentials;";
      root = "enterprise_oauth_login"; leaves = ["enterprise_oauth_login::EnterpriseOAuthCredentials"] }
  let use_enterpriseoauthloginhandle () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use enterprise_oauth_login::EnterpriseOAuthLoginHandle;";
      root = "enterprise_oauth_login"; leaves = ["enterprise_oauth_login::EnterpriseOAuthLoginHandle"] }
  let use_enterpriseoauthloginrequest () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use enterprise_oauth_login::EnterpriseOAuthLoginRequest;";
      root = "enterprise_oauth_login"; leaves = ["enterprise_oauth_login::EnterpriseOAuthLoginRequest"] }
  let use_delete_enterprise_oauth_tokens () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use enterprise_oauth_login::delete_enterprise_oauth_tokens;";
      root = "enterprise_oauth_login"; leaves = ["enterprise_oauth_login::delete_enterprise_oauth_tokens"] }
  let use_perform_enterprise_oauth_login_return_url () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use enterprise_oauth_login::perform_enterprise_oauth_login_return_url;";
      root = "enterprise_oauth_login"; leaves = ["enterprise_oauth_login::perform_enterprise_oauth_login_return_url"] }
  let use_eventnotificationreceiver () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use event_notification_transport::EventNotificationReceiver;";
      root = "event_notification_transport"; leaves = ["event_notification_transport::EventNotificationReceiver"] }
  let use_streamablehttpredirectmode () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use http_client_adapter::StreamableHttpRedirectMode;";
      root = "http_client_adapter"; leaves = ["http_client_adapter::StreamableHttpRedirectMode"] }
  let use_with_http_headers_helper () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use http_headers::with_http_headers_helper;";
      root = "http_headers"; leaves = ["http_headers::with_http_headers_helper"] }
  let use_authproviderresolver () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use http_request_auth::AuthProviderResolver;";
      root = "http_request_auth"; leaves = ["http_request_auth::AuthProviderResolver"] }
  let use_inprocesstransportfactory () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use in_process_transport::InProcessTransportFactory;";
      root = "in_process_transport"; leaves = ["in_process_transport::InProcessTransportFactory"] }
  let use_emacredentiallease () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth::EmaCredentialLease;";
      root = "oauth"; leaves = ["oauth::EmaCredentialLease"] }
  let use_emacredentialsnapshot () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth::EmaCredentialSnapshot;";
      root = "oauth"; leaves = ["oauth::EmaCredentialSnapshot"] }
  let use_storedoauthcredentialsnapshot () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth::StoredOAuthCredentialSnapshot;";
      root = "oauth"; leaves = ["oauth::StoredOAuthCredentialSnapshot"] }
  let use_storedoauthtokens () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth::StoredOAuthTokens;";
      root = "oauth"; leaves = ["oauth::StoredOAuthTokens"] }
  let use_wrappedoauthtokenresponse () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth::WrappedOAuthTokenResponse;";
      root = "oauth"; leaves = ["oauth::WrappedOAuthTokenResponse"] }
  let use_delete_oauth_tokens () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth::delete_oauth_tokens;";
      root = "oauth"; leaves = ["oauth::delete_oauth_tokens"] }
  let use_ensure_oauth_storage_enabled () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth::ensure_oauth_storage_enabled;";
      root = "oauth"; leaves = ["oauth::ensure_oauth_storage_enabled"] }
  let use_save_oauth_tokens () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth::save_oauth_tokens;";
      root = "oauth"; leaves = ["oauth::save_oauth_tokens"] }
  let use_stored_oauth_credential_snapshot () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth::stored_oauth_credential_snapshot;";
      root = "oauth"; leaves = ["oauth::stored_oauth_credential_snapshot"] }
  let use_stored_oauth_credentials () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth::stored_oauth_credentials;";
      root = "oauth"; leaves = ["oauth::stored_oauth_credentials"] }
  let use_mcpoauthcallbackmode () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth_callback::McpOAuthCallbackMode;";
      root = "oauth_callback"; leaves = ["oauth_callback::McpOAuthCallbackMode"] }
  let use_resolve_mcp_oauth_callback_url () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth_callback::resolve_mcp_oauth_callback_url;";
      root = "oauth_callback"; leaves = ["oauth_callback::resolve_mcp_oauth_callback_url"] }
  let use_mcpoauthclientregistration () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth_client_registration::McpOAuthClientRegistration;";
      root = "oauth_client_registration"; leaves = ["oauth_client_registration::McpOAuthClientRegistration"] }
  let use_discover_authorization_metadata () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth_discovery::discover_authorization_metadata;";
      root = "oauth_discovery"; leaves = ["oauth_discovery::discover_authorization_metadata"] }
  let use_mcpoauthrefreshmode () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth_refresh_mode::McpOAuthRefreshMode;";
      root = "oauth_refresh_mode"; leaves = ["oauth_refresh_mode::McpOAuthRefreshMode"] }
  let use_trace_mcp_oauth_shutdown () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use oauth_refresh_telemetry::trace_mcp_oauth_shutdown;";
      root = "oauth_refresh_telemetry"; leaves = ["oauth_refresh_telemetry::trace_mcp_oauth_shutdown"] }
  let use_parentsocket () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use parent_socket::ParentSocket;";
      root = "parent_socket"; leaves = ["parent_socket::ParentSocket"] }
  let use_oauthprovidererror () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use perform_oauth_login::OAuthProviderError;";
      root = "perform_oauth_login"; leaves = ["perform_oauth_login::OAuthProviderError"] }
  let use_oauthloginhandle () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use perform_oauth_login::OauthLoginHandle;";
      root = "perform_oauth_login"; leaves = ["perform_oauth_login::OauthLoginHandle"] }
  let use_perform_oauth_login () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use perform_oauth_login::perform_oauth_login;";
      root = "perform_oauth_login"; leaves = ["perform_oauth_login::perform_oauth_login"] }
  let use_perform_oauth_login_return_url () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use perform_oauth_login::perform_oauth_login_return_url;";
      root = "perform_oauth_login"; leaves = ["perform_oauth_login::perform_oauth_login_return_url"] }
  let use_perform_oauth_login_silent () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use perform_oauth_login::perform_oauth_login_silent;";
      root = "perform_oauth_login"; leaves = ["perform_oauth_login::perform_oauth_login_silent"] }
  let use_perform_oauth_login_with_callback_input () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use perform_oauth_login::perform_oauth_login_with_callback_input;";
      root = "perform_oauth_login"; leaves = ["perform_oauth_login::perform_oauth_login_with_callback_input"] }
  let use_mcpprotocolmode () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use protocol_mode::McpProtocolMode;";
      root = "protocol_mode"; leaves = ["protocol_mode::McpProtocolMode"] }
  let use_requestscope () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_cancellation::RequestScope;";
      root = "request_cancellation"; leaves = ["request_cancellation::RequestScope"] }
  let use_elicitationaction () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp::model::ElicitationAction;";
      root = "rmcp"; leaves = ["rmcp::model::ElicitationAction"] }
  let use_cancellableeventstreamrequest () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp_client::CancellableEventStreamRequest;";
      root = "rmcp_client"; leaves = ["rmcp_client::CancellableEventStreamRequest"] }
  let use_elicitation () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp_client::Elicitation;";
      root = "rmcp_client"; leaves = ["rmcp_client::Elicitation"] }
  let use_elicitationresponse () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp_client::ElicitationResponse;";
      root = "rmcp_client"; leaves = ["rmcp_client::ElicitationResponse"] }
  let use_listtoolswithconnectoridresult () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp_client::ListToolsWithConnectorIdResult;";
      root = "rmcp_client"; leaves = ["rmcp_client::ListToolsWithConnectorIdResult"] }
  let use_rmcpclient () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp_client::RmcpClient;";
      root = "rmcp_client"; leaves = ["rmcp_client::RmcpClient"] }
  let use_sendelicitation () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp_client::SendElicitation;";
      root = "rmcp_client"; leaves = ["rmcp_client::SendElicitation"] }
  let use_streamablehttpbearertoken () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp_client::StreamableHttpBearerToken;";
      root = "rmcp_client"; leaves = ["rmcp_client::StreamableHttpBearerToken"] }
  let use_taskprogress () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp_client::TaskProgress;";
      root = "rmcp_client"; leaves = ["rmcp_client::TaskProgress"] }
  let use_toolcalloptions () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp_client::ToolCallOptions;";
      root = "rmcp_client"; leaves = ["rmcp_client::ToolCallOptions"] }
  let use_toolcalltimeout () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp_client::ToolCallTimeout;";
      root = "rmcp_client"; leaves = ["rmcp_client::ToolCallTimeout"] }
  let use_toolwithconnectorid () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp_client::ToolWithConnectorId;";
      root = "rmcp_client"; leaves = ["rmcp_client::ToolWithConnectorId"] }
  let use_mcp_error () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use service_error::mcp_error;";
      root = "service_error"; leaves = ["service_error::mcp_error"] }
  let use_request_error_code () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use service_error::request_error_code;";
      root = "service_error"; leaves = ["service_error::request_error_code"] }
  let use_request_timeout_error () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use service_error::request_timeout_error;";
      root = "service_error"; leaves = ["service_error::request_timeout_error"] }
  let use_is_authentication_required_error () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use startup_error::is_authentication_required_error;";
      root = "startup_error"; leaves = ["startup_error::is_authentication_required_error"] }
  let use_startup_http_status () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use startup_error::startup_http_status;";
      root = "startup_error"; leaves = ["startup_error::startup_http_status"] }
  let use_executorstdioserverlauncher () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use stdio_server_launcher::ExecutorStdioServerLauncher;";
      root = "stdio_server_launcher"; leaves = ["stdio_server_launcher::ExecutorStdioServerLauncher"] }
  let use_localstdioserverlauncher () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use stdio_server_launcher::LocalStdioServerLauncher;";
      root = "stdio_server_launcher"; leaves = ["stdio_server_launcher::LocalStdioServerLauncher"] }
  let use_stdioserverlauncher () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use stdio_server_launcher::StdioServerLauncher;";
      root = "stdio_server_launcher"; leaves = ["stdio_server_launcher::StdioServerLauncher"] }
  let use_toollistrevision () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_list_changes::ToolListRevision;";
      root = "tool_list_changes"; leaves = ["tool_list_changes::ToolListRevision"] }
  let use_mcprequesttrace () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use trace_context::McpRequestTrace;";
      root = "trace_context"; leaves = ["trace_context::McpRequestTrace"] }
  let use_userverificationreason () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use user_verification::UserVerificationReason;";
      root = "user_verification"; leaves = ["user_verification::UserVerificationReason"] }
  let use_mcprequestedits () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_hook::McpRequestEdits;";
      root = "request_hook"; leaves = ["request_hook::McpRequestEdits"] }
  let use_mcprequesthook () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_hook::McpRequestHook;";
      root = "request_hook"; leaves = ["request_hook::McpRequestHook"] }
  let use_mcprequesthookprovider () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_hook::McpRequestHookProvider;";
      root = "request_hook"; leaves = ["request_hook::McpRequestHookProvider"] }
  let use_mcprequestlike () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_hook::McpRequestLike;";
      root = "request_hook"; leaves = ["request_hook::McpRequestLike"] }
  let use_metadataedit () : reexport_decl =
    { source = "rmcp-client/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_hook::MetadataEdit;";
      root = "request_hook"; leaves = ["request_hook::MetadataEdit"] }
  let all = [
    use_mcpauthstate ();
    use_mcploginrequirement ();
    use_oauthdiscoverytimeout ();
    use_streamablehttpoauthdiscovery ();
    use_determine_streamable_http_auth_status ();
    use_determine_streamable_http_auth_status_from_credentials ();
    use_discover_streamable_http_oauth ();
    use_mcpauthstatus ();
    use_emaauthtokenexchangerequest ();
    use_exchange_ema_auth_token ();
    use_emaauthfailure ();
    use_emacredentialkind ();
    use_emaerrordetail ();
    use_emainvalidgrantsource ();
    use_ematokensourceerror ();
    use_validate_ema_auth_resource ();
    use_emaaccesstoken ();
    use_emaauthenticatedhttpclient ();
    use_emarequestauthority ();
    use_ematokensource ();
    use_emaidpidentity ();
    use_emaidpidentityrequest ();
    use_account_oidc_identity_is_usable ();
    use_account_oidc_issuer_hint ();
    use_resolve_ema_account_idp_identity ();
    use_resolve_ema_idp_identity ();
    use_stored_ema_identity_is_usable ();
    use_enterpriseoauthcredentialguard ();
    use_enterpriseoauthcredentials ();
    use_enterpriseoauthloginhandle ();
    use_enterpriseoauthloginrequest ();
    use_delete_enterprise_oauth_tokens ();
    use_perform_enterprise_oauth_login_return_url ();
    use_eventnotificationreceiver ();
    use_streamablehttpredirectmode ();
    use_with_http_headers_helper ();
    use_authproviderresolver ();
    use_inprocesstransportfactory ();
    use_emacredentiallease ();
    use_emacredentialsnapshot ();
    use_storedoauthcredentialsnapshot ();
    use_storedoauthtokens ();
    use_wrappedoauthtokenresponse ();
    use_delete_oauth_tokens ();
    use_ensure_oauth_storage_enabled ();
    use_save_oauth_tokens ();
    use_stored_oauth_credential_snapshot ();
    use_stored_oauth_credentials ();
    use_mcpoauthcallbackmode ();
    use_resolve_mcp_oauth_callback_url ();
    use_mcpoauthclientregistration ();
    use_discover_authorization_metadata ();
    use_mcpoauthrefreshmode ();
    use_trace_mcp_oauth_shutdown ();
    use_parentsocket ();
    use_oauthprovidererror ();
    use_oauthloginhandle ();
    use_perform_oauth_login ();
    use_perform_oauth_login_return_url ();
    use_perform_oauth_login_silent ();
    use_perform_oauth_login_with_callback_input ();
    use_mcpprotocolmode ();
    use_requestscope ();
    use_elicitationaction ();
    use_cancellableeventstreamrequest ();
    use_elicitation ();
    use_elicitationresponse ();
    use_listtoolswithconnectoridresult ();
    use_rmcpclient ();
    use_sendelicitation ();
    use_streamablehttpbearertoken ();
    use_taskprogress ();
    use_toolcalloptions ();
    use_toolcalltimeout ();
    use_toolwithconnectorid ();
    use_mcp_error ();
    use_request_error_code ();
    use_request_timeout_error ();
    use_is_authentication_required_error ();
    use_startup_http_status ();
    use_executorstdioserverlauncher ();
    use_localstdioserverlauncher ();
    use_stdioserverlauncher ();
    use_toollistrevision ();
    use_mcprequesttrace ();
    use_userverificationreason ();
    use_mcprequestedits ();
    use_mcprequesthook ();
    use_mcprequesthookprovider ();
    use_mcprequestlike ();
    use_metadataedit ();
  ]
end

module RmcpClientSrcOauth = struct
  let use_oauthcredentialstore () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::credential_store::OAuthCredentialStore;";
      root = "self"; leaves = ["self::credential_store::OAuthCredentialStore"] }
  let use_emacredentiallease () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub";
      attributes = [];
      header = "pub use self::ema_identity::EmaCredentialLease;";
      root = "self"; leaves = ["self::ema_identity::EmaCredentialLease"] }
  let use_emacredentialsnapshot () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub";
      attributes = [];
      header = "pub use self::ema_identity::EmaCredentialSnapshot;";
      root = "self"; leaves = ["self::ema_identity::EmaCredentialSnapshot"] }
  let use_stored_ema_subject () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::ema_identity::stored_ema_subject;";
      root = "self"; leaves = ["self::ema_identity::stored_ema_subject"] }
  let use_enterpriseoauthgeneration () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::enterprise_generation::EnterpriseOAuthGeneration;";
      root = "self"; leaves = ["self::enterprise_generation::EnterpriseOAuthGeneration"] }
  let use_enterpriseoauthgenerationfile () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::enterprise_generation::EnterpriseOAuthGenerationFile;";
      root = "self"; leaves = ["self::enterprise_generation::EnterpriseOAuthGenerationFile"] }
  let use_enterpriseoauthgenerationkind () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::enterprise_generation::EnterpriseOAuthGenerationKind;";
      root = "self"; leaves = ["self::enterprise_generation::EnterpriseOAuthGenerationKind"] }
  let use_validate_authorization_server_endpoints () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::issuer_binding::validate_authorization_server_endpoints;";
      root = "self"; leaves = ["self::issuer_binding::validate_authorization_server_endpoints"] }
  let use_validate_refresh_token_issuer () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::issuer_binding::validate_refresh_token_issuer;";
      root = "self"; leaves = ["self::issuer_binding::validate_refresh_token_issuer"] }
  let use_refreshcredentiallock () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::refresh_lock::RefreshCredentialLock;";
      root = "self"; leaves = ["self::refresh_lock::RefreshCredentialLock"] }
  let use_install_tokens_in_manager () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::refresh_transaction::install_tokens_in_manager;";
      root = "self"; leaves = ["self::refresh_transaction::install_tokens_in_manager"] }
  let use_resolvedoauthcredentialstore () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::resolved_store::ResolvedOAuthCredentialStore;";
      root = "self"; leaves = ["self::resolved_store::ResolvedOAuthCredentialStore"] }
  let use_resolvedoauthtokens () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::resolved_store::ResolvedOAuthTokens;";
      root = "self"; leaves = ["self::resolved_store::ResolvedOAuthTokens"] }
  let use_resolve_oauth_tokens_from_store_policy () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::resolved_store::resolve_oauth_tokens_from_store_policy;";
      root = "self"; leaves = ["self::resolved_store::resolve_oauth_tokens_from_store_policy"] }
  let use_oauthruntime () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::runtime::OAuthRuntime;";
      root = "self"; leaves = ["self::runtime::OAuthRuntime"] }
  let use_oauthstreamablehttpclient () : reexport_decl =
    { source = "rmcp-client/src/oauth.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::transport::OAuthStreamableHttpClient;";
      root = "self"; leaves = ["self::transport::OAuthStreamableHttpClient"] }
  let all = [
    use_oauthcredentialstore ();
    use_emacredentiallease ();
    use_emacredentialsnapshot ();
    use_stored_ema_subject ();
    use_enterpriseoauthgeneration ();
    use_enterpriseoauthgenerationfile ();
    use_enterpriseoauthgenerationkind ();
    use_validate_authorization_server_endpoints ();
    use_validate_refresh_token_issuer ();
    use_refreshcredentiallock ();
    use_install_tokens_in_manager ();
    use_resolvedoauthcredentialstore ();
    use_resolvedoauthtokens ();
    use_resolve_oauth_tokens_from_store_policy ();
    use_oauthruntime ();
    use_oauthstreamablehttpclient ();
  ]
end

module RmcpClientSrcPerformOauthLogin = struct
  let use_perform_oauth_login_with_callback_input () : reexport_decl =
    { source = "rmcp-client/src/perform_oauth_login.rs"; visibility = "pub";
      attributes = [];
      header = "pub use callback_input::perform_oauth_login_with_callback_input;";
      root = "callback_input"; leaves = ["callback_input::perform_oauth_login_with_callback_input"] }
  let all = [
    use_perform_oauth_login_with_callback_input ();
  ]
end

module RmcpClientSrcRmcpClient = struct
  let use_handshakeerror () : reexport_decl =
    { source = "rmcp-client/src/rmcp_client.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::streamable_http_retry::HandshakeError;";
      root = "self"; leaves = ["self::streamable_http_retry::HandshakeError"] }
  let all = [
    use_handshakeerror ();
  ]
end

let all_decls =
  List.concat [
    RmcpClientSrcHttpClientAdapter.all;
    RmcpClientSrcLib.all;
    RmcpClientSrcOauth.all;
    RmcpClientSrcPerformOauthLogin.all;
    RmcpClientSrcRmcpClient.all;
  ]
let total_leaves = total_leaves_of all_decls
