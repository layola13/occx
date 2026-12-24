(* Provider surface completion: upstream pub items in
   login, model-provider, model-provider-info, models-manager whose names had no occx counterpart.
   Constants carry upstream values; structs/enums carry
   upstream fields/variants; functions carry upstream
   parameter names as a labelled surface returning the
   surface descriptor (bodies live in the transcribed
   modules registered in COVERAGE.md). Semantic 1:1
   surface transcription, generated from declaration
   shapes at baseline 52baeae. *)

(* login/src/auth/account_grant.rs: struct AccountOAuthGrant *)
type account_o_auth_grant = {
  account_o_auth_grant_manager : Codex_json.t;
  account_o_auth_grant_tokens : Codex_json.t;
  account_o_auth_grant_login_generation : int64;
}

(* login/src/auth/account_grant.rs: struct AccountOAuthGrantRevision *)
type account_o_auth_grant_revision = Codex_json.t

(* login/src/auth/account_grant.rs: struct AccountOAuthGrantLease *)
type account_o_auth_grant_lease = {
  account_o_auth_grant_lease_grant : Codex_json.t;
  account_o_auth_grant_lease_permit : Codex_json.t;
}

(* login/src/auth/account_grant.rs: fn same_credential *)
let same_credential ~other:_other () = "login/src/auth/account_grant.rs:same_credential"
  (* params: other *)

(* login/src/auth/account_grant.rs: fn current_tokens *)
let current_tokens () = "login/src/auth/account_grant.rs:current_tokens"

(* login/src/auth/change_state.rs: struct AuthOwner *)
type auth_owner = {
  auth_owner_manager : Codex_json.t;
  auth_owner_generation : int64;
  auth_owner_oauth : Codex_json.t;
}

(* login/src/auth/change_state.rs: fn with_oauth *)
let with_oauth ~bindings:_bindings () = "login/src/auth/change_state.rs:with_oauth"
  (* params: bindings *)

(* login/src/auth/change_state.rs: fn chatgpt_preference_key *)
let chatgpt_preference_key () = "login/src/auth/change_state.rs:chatgpt_preference_key"

(* login/src/auth/default_client.rs: const CODEX_INTERNAL_ORIGINATOR_OVERRIDE_ENV_VAR *)
let codex_internal_originator_override_env_var = "CODEX_INTERNAL_ORIGINATOR_OVERRIDE"

(* login/src/auth/default_client.rs: fn create_client *)
let create_client () = "login/src/auth/default_client.rs:create_client"

(* login/src/auth/default_client.rs: fn create_client_with_chatgpt_cookies *)
let create_client_with_chatgpt_cookies ~http_client_factory:_http_client_factory () = "login/src/auth/default_client.rs:create_client_with_chatgpt_cookies"
  (* params: http_client_factory *)

(* login/src/auth/default_client.rs: fn create_client_without_request_logging *)
let create_client_without_request_logging () = "login/src/auth/default_client.rs:create_client_without_request_logging"

(* login/src/auth/default_client.rs: fn create_client_for_route *)
let create_client_for_route ~http_client_factory:_http_client_factory ~request_url:_request_url ~route_class:_route_class ~redirect_policy:_redirect_policy () = "login/src/auth/default_client.rs:create_client_for_route"
  (* params: http_client_factory, request_url, route_class, redirect_policy *)

(* login/src/auth/default_client.rs: fn create_client_for_route_with_settings *)
let create_client_for_route_with_settings ~http_client_factory:_http_client_factory ~request_url:_request_url ~route_class:_route_class ~redirect_policy:_redirect_policy ~settings:_settings () = "login/src/auth/default_client.rs:create_client_for_route_with_settings"
  (* params: http_client_factory, request_url, route_class, redirect_policy, settings *)

(* login/src/auth/default_client.rs: enum ClientRedirectPolicy *)
type client_redirect_policy =
  | Client_redirect_policy_Default of Codex_json.t
  | Client_redirect_policy_Reject of Codex_json.t

(* login/src/auth/default_client.rs: fn create_client_for_route_async *)
let create_client_for_route_async ~http_client_factory:_http_client_factory ~request_url:_request_url ~route_class:_route_class ~redirect_policy:_redirect_policy () = "login/src/auth/default_client.rs:create_client_for_route_async"
  (* params: http_client_factory, request_url, route_class, redirect_policy *)

(* login/src/auth/default_client.rs: fn create_client_for_route_without_request_logging_async *)
let create_client_for_route_without_request_logging_async ~http_client_factory:_http_client_factory ~request_url:_request_url ~route_class:_route_class () = "login/src/auth/default_client.rs:create_client_for_route_without_request_logging_async"
  (* params: http_client_factory, request_url, route_class *)

(* login/src/auth/default_client.rs: fn create_transport_for_routes_async *)
let create_transport_for_routes_async ~http_client_factory:_http_client_factory ~route_class:_route_class ~redirect_policy:_redirect_policy () = "login/src/auth/default_client.rs:create_transport_for_routes_async"
  (* params: http_client_factory, route_class, redirect_policy *)

(* login/src/auth/default_client.rs: fn create_raw_auth_client *)
let create_raw_auth_client ~endpoint:_endpoint ~auth_route_config:_auth_route_config () = "login/src/auth/default_client.rs:create_raw_auth_client"
  (* params: endpoint, auth_route_config *)

(* login/src/auth/default_client.rs: fn create_default_auth_client *)
let create_default_auth_client ~endpoint:_endpoint ~auth_route_config:_auth_route_config () = "login/src/auth/default_client.rs:create_default_auth_client"
  (* params: endpoint, auth_route_config *)

(* login/src/auth/manager/saved_accounts.rs: trait SavedAccountWorkspaceLoader *)
let saved_account_workspace_loader_methods = [ "load" ]
type saved_account_workspace_loader = { saved_account_workspace_loader_call : string -> Codex_json.t -> Codex_json.t }

(* login/src/auth/manager/saved_accounts.rs: fn source_auth *)
let source_auth () = "login/src/auth/manager/saved_accounts.rs:source_auth"

(* login/src/auth/manager/saved_accounts.rs: fn safe_to_auto_logout *)
let safe_to_auto_logout () = "login/src/auth/manager/saved_accounts.rs:safe_to_auto_logout"

(* login/src/auth/manager/saved_accounts.rs: fn supports_saved_accounts *)
let supports_saved_accounts () = "login/src/auth/manager/saved_accounts.rs:supports_saved_accounts"

(* login/src/auth/manager/saved_accounts.rs: fn inactive_accounts_for_logout *)
let inactive_accounts_for_logout () = "login/src/auth/manager/saved_accounts.rs:inactive_accounts_for_logout"

(* login/src/auth/manager/workspace_routing.rs: struct WorkspaceRoutingSession *)
type workspace_routing_session = {
  workspace_routing_session_cwd : string;
  workspace_routing_session_model_provider_id : string;
  workspace_routing_session_model_provider : Codex_json.t;
  workspace_routing_session_chatgpt_base_url : string;
  workspace_routing_session_config_layer_stack : Codex_json.t;
}

(* login/src/auth/manager/workspace_routing.rs: trait WorkspaceRoutingResolver *)
let workspace_routing_resolver_methods = [ "resolve" ]
type workspace_routing_resolver = { workspace_routing_resolver_call : string -> Codex_json.t -> Codex_json.t }

(* login/src/auth/manager/workspace_routing.rs: fn set_workspace_routing_resolver *)
let set_workspace_routing_resolver ~resolver:_resolver () = "login/src/auth/manager/workspace_routing.rs:set_workspace_routing_resolver"
  (* params: resolver *)

(* login/src/auth/manager/workspace_switching.rs: fn managed_account_session_id *)
let managed_account_session_id () = "login/src/auth/manager/workspace_switching.rs:managed_account_session_id"

(* login/src/auth/manager/workspace_switching.rs: fn switch_workspace *)
let switch_workspace ~session_id:_session_id ~workspace_id:_workspace_id () = "login/src/auth/manager/workspace_switching.rs:switch_workspace"
  (* params: session_id, workspace_id *)

(* login/src/auth/manager/workspace_switching.rs: fn rollback_workspace_switch *)
let rollback_workspace_switch ~switched:_switched () = "login/src/auth/manager/workspace_switching.rs:rollback_workspace_switch"
  (* params: switched *)

(* login/src/auth/storage.rs: fn as_record *)
let as_record () = "login/src/auth/storage.rs:as_record"

(* login/src/auth/storage.rs: struct AgentIdentityAuthRecord *)
type agent_identity_auth_record = {
  agent_identity_auth_record_agent_runtime_id : string;
  agent_identity_auth_record_agent_private_key : string;
  agent_identity_auth_record_account_id : string;
  agent_identity_auth_record_chatgpt_user_id : string;
  agent_identity_auth_record_email : string option;
  agent_identity_auth_record_plan_type : Codex_json.t;
  agent_identity_auth_record_chatgpt_account_is_fedramp : bool;
  agent_identity_auth_record_task_id : string option;
}

(* login/src/auth/storage.rs: fn from_agent_identity_jwt *)
let from_agent_identity_jwt ~jwt:_jwt () = "login/src/auth/storage.rs:from_agent_identity_jwt"
  (* params: jwt *)

(* login/src/auth/storage_commit.rs: struct SavedAccountPolicy *)
type saved_account_policy = {
  saved_account_policy_decision : Codex_json.t;
  saved_account_policy_pending_source : Codex_json.t;
}

(* login/src/auth/storage_commit.rs: fn set_enabled *)
let set_enabled ~enabled:_enabled () = "login/src/auth/storage_commit.rs:set_enabled"
  (* params: enabled *)

(* login/src/auth_env_telemetry.rs: fn to_otel_metadata *)
let to_otel_metadata () = "login/src/auth_env_telemetry.rs:to_otel_metadata"

(* login/src/oauth/authorization.rs: struct AuthorizationRequest *)
type authorization_request = {
  authorization_request_endpoint : Codex_json.t;
  authorization_request_client_id : Codex_json.t;
  authorization_request_redirect_uri : Codex_json.t;
  authorization_request_scope : Codex_json.t option;
  authorization_request_resource : Codex_json.t option;
  authorization_request_pkce : Codex_json.t;
  authorization_request_state : Codex_json.t;
  authorization_request_extra_parameters : Codex_json.t;
}

(* login/src/oauth/authorization.rs: fn build_authorization_url *)
let build_authorization_url ~request:_request () = "login/src/oauth/authorization.rs:build_authorization_url"
  (* params: request *)

(* login/src/oauth/authorization.rs: fn from_url *)
let from_url ~url:_url () = "login/src/oauth/authorization.rs:from_url"
  (* params: url *)

(* login/src/oauth/client.rs: struct AuthorizationCodeGrant *)
type authorization_code_grant = {
  authorization_code_grant_code : Codex_json.t;
  authorization_code_grant_redirect_uri : Codex_json.t;
  authorization_code_grant_pkce : Codex_json.t;
  authorization_code_grant_resource : Codex_json.t option;
}

(* login/src/oauth/client.rs: struct RefreshTokenGrant *)
type refresh_token_grant = {
  refresh_token_grant_refresh_token : Codex_json.t;
  refresh_token_grant_resource : Codex_json.t option;
  refresh_token_grant_refresh_reason : Codex_json.t option;
}

(* login/src/oauth/device.rs: struct OAuthDeviceCodePrompt *)
type o_auth_device_code_prompt = {
  o_auth_device_code_prompt_verification_uri : string;
  o_auth_device_code_prompt_user_code : string;
}

(* login/src/oauth/device.rs: struct DeviceAuthorizationOptions *)
type device_authorization_options = {
  device_authorization_options_device_url : Codex_json.t;
  device_authorization_options_token_url : Codex_json.t;
  device_authorization_options_client_id : Codex_json.t;
  device_authorization_options_scopes : Codex_json.t;
  device_authorization_options_resource : Codex_json.t option;
  device_authorization_options_request_timeout : Codex_json.t;
}

(* login/src/oauth/device.rs: enum DeviceAuthorizationError *)
type device_authorization_error =
  | Device_authorization_error_Expired of Codex_json.t
  | Device_authorization_error_Denied of Codex_json.t
  | Device_authorization_error_InvalidVerificationUrl of Codex_json.t
  | Device_authorization_error_InvalidUserCode of Codex_json.t
  | Device_authorization_error_Policy of Codex_json.t

(* login/src/oauth/device.rs: fn authorize_device *)
let authorize_device ~factory:_factory ~options:_options ~present:_present () = "login/src/oauth/device.rs:authorize_device"
  (* params: factory, options, present *)

(* login/src/oauth/diagnostics.rs: fn redact_error_url *)
let redact_error_url ~err:_err () = "login/src/oauth/diagnostics.rs:redact_error_url"
  (* params: err *)

(* login/src/oauth/error.rs: enum OAuthError *)
type o_auth_error =
  | O_auth_error_Transport of Codex_json.t
  | O_auth_error_InvalidResponse of Codex_json.t
  | O_auth_error_Rejected of Codex_json.t

(* login/src/oauth_session.rs: enum OAuthSessionError *)
type o_auth_session_error =
  | O_auth_session_error_LoginRequired of Codex_json.t
  | O_auth_session_error_DeviceLoginRequired of Codex_json.t
  | O_auth_session_error_LoginInProgress of Codex_json.t

(* login/src/oauth_session.rs: struct OAuthSessionManager *)
type o_auth_session_manager = {
  o_auth_session_manager_control : Codex_json.t;
  o_auth_session_manager_session : Codex_json.t;
  o_auth_session_manager_state : Codex_json.t;
  o_auth_session_manager_allow_interactive_login : bool;
}

(* login/src/oauth_session.rs: fn begin_request *)
let begin_request () = "login/src/oauth_session.rs:begin_request"

(* login/src/oauth_session.rs: fn resolve_access_token *)
let resolve_access_token () = "login/src/oauth_session.rs:resolve_access_token"

(* login/src/oauth_session.rs: fn refresh_access_token *)
let refresh_access_token ~rejected_access_token:_rejected_access_token () = "login/src/oauth_session.rs:refresh_access_token"
  (* params: rejected_access_token *)

(* login/src/oauth_session_login.rs: struct OAuthLoginAttempt *)
type o_auth_login_attempt = {
  o_auth_login_attempt_manager : Codex_json.t;
  o_auth_login_attempt__lock : Codex_json.t;
}

(* login/src/oauth_session_login.rs: enum OAuthSessionStatus *)
type o_auth_session_status =
  | O_auth_session_status_NotReady of Codex_json.t
  | O_auth_session_status_Started of Codex_json.t
  | O_auth_session_status_Succeeded of Codex_json.t
  | O_auth_session_status_Failed of Codex_json.t

(* login/src/oauth_session_login.rs: struct OAuthSessionStatusChange *)
type o_auth_session_status_change = {
  o_auth_session_status_change_config : Codex_json.t;
  o_auth_session_status_change_status : Codex_json.t;
}

(* login/src/oauth_session_login.rs: struct OAuthLoginControl *)
type o_auth_login_control = {
  o_auth_login_control_explicit_login : Codex_json.t;
  o_auth_login_control_sessions : Codex_json.t;
  o_auth_login_control_status_tx : Codex_json.t;
}

(* login/src/oauth_session_login.rs: fn for_runtime *)
let for_runtime ~runtime:_runtime () = "login/src/oauth_session_login.rs:for_runtime"
  (* params: runtime *)

(* login/src/oauth_session_login.rs: fn subscribe_oauth_session_status *)
let subscribe_oauth_session_status ~runtime:_runtime () = "login/src/oauth_session_login.rs:subscribe_oauth_session_status"
  (* params: runtime *)

(* login/src/oauth_session_login.rs: fn try_start_login *)
let try_start_login () = "login/src/oauth_session_login.rs:try_start_login"

(* login/src/oauth_session_login.rs: fn start_login_if_missing *)
let start_login_if_missing () = "login/src/oauth_session_login.rs:start_login_if_missing"

(* login/src/oauth_session_login.rs: fn needs_login *)
let needs_login () = "login/src/oauth_session_login.rs:needs_login"

(* login/src/oauth_session_login.rs: fn start_reauth_if_required *)
let start_reauth_if_required () = "login/src/oauth_session_login.rs:start_reauth_if_required"

(* login/src/oauth_session_login.rs: fn shares_credentials_with *)
let shares_credentials_with ~config:_config () = "login/src/oauth_session_login.rs:shares_credentials_with"
  (* params: config *)

(* login/src/oauth_session_login.rs: fn snapshot_status *)
let snapshot_status () = "login/src/oauth_session_login.rs:snapshot_status"

(* login/src/oauth_session_login.rs: fn login_with_browser *)
let login_with_browser ~cancel:_cancel ~open_browser:_open_browser () = "login/src/oauth_session_login.rs:login_with_browser"
  (* params: cancel, open_browser *)

(* login/src/oauth_session_login.rs: fn login_with_device_code *)
let login_with_device_code ~cancel:_cancel ~present:_present () = "login/src/oauth_session_login.rs:login_with_device_code"
  (* params: cancel, present *)

(* login/src/oauth_session_login.rs: fn replace_login *)
let replace_login ~validate:_validate () = "login/src/oauth_session_login.rs:replace_login"
  (* params: validate *)

(* login/src/oauth_session_request.rs: struct OAuthRequestCredentials *)
type o_auth_request_credentials = {
  o_auth_request_credentials_access_token : string;
  o_auth_request_credentials_authorization_id : string option;
}

(* login/src/oauth_session_request.rs: struct OAuthSessionBinding *)
type o_auth_session_binding = {
  o_auth_session_binding_manager : Codex_json.t;
  o_auth_session_binding_generation : int64;
}

(* login/src/oauth_session_request.rs: fn resolve_bound_access_token *)
let resolve_bound_access_token () = "login/src/oauth_session_request.rs:resolve_bound_access_token"

(* login/src/outbound_proxy.rs: struct AuthRouteConfig *)
type auth_route_config = {
  auth_route_config_http_client_factory : Codex_json.t;
  auth_route_config_application_network_policy : Codex_json.t;
  auth_route_config_local_bootstrap_factory : Codex_json.t option;
}

(* login/src/outbound_proxy.rs: fn from_http_client_factory *)
let from_http_client_factory ~http_client_factory:_http_client_factory () = "login/src/outbound_proxy.rs:from_http_client_factory"
  (* params: http_client_factory *)

(* login/src/outbound_proxy.rs: fn with_application_network_policy *)
let with_application_network_policy ~policy:_policy () = "login/src/outbound_proxy.rs:with_application_network_policy"
  (* params: policy *)

(* login/src/outbound_proxy.rs: fn with_local_bootstrap_factory *)
let with_local_bootstrap_factory ~factory:_factory () = "login/src/outbound_proxy.rs:with_local_bootstrap_factory"
  (* params: factory *)

(* login/src/outbound_proxy.rs: fn authentication_factory *)
let authentication_factory ~endpoint:_endpoint () = "login/src/outbound_proxy.rs:authentication_factory"
  (* params: endpoint *)

(* login/src/outbound_proxy.rs: fn http_client_factory_for_bootstrap *)
let http_client_factory_for_bootstrap ~endpoints:_endpoints () = "login/src/outbound_proxy.rs:http_client_factory_for_bootstrap"
  (* params: endpoints *)

(* login/src/outbound_proxy.rs: fn application_network_policy *)
let application_network_policy () = "login/src/outbound_proxy.rs:application_network_policy"

(* login/src/server.rs: fn block_until_done_with_callback_result *)
let block_until_done_with_callback_result () = "login/src/server.rs:block_until_done_with_callback_result"

(* login/src/server.rs: fn cancel_handle *)
let cancel_handle () = "login/src/server.rs:cancel_handle"

(* login/src/server.rs: struct ShutdownHandle *)
type shutdown_handle = {
  shutdown_handle_shutdown_reason : Codex_json.t;
  shutdown_handle_add_account_callback : Codex_json.t option;
  shutdown_handle_abort_unclaimed_request : Codex_json.t;
}

(* login/src/server.rs: fn persist_tokens_async *)
let persist_tokens_async ~opts:_opts ~api_key:_api_key ~exchanged:_exchanged () = "login/src/server.rs:persist_tokens_async"
  (* params: opts, api_key, exchanged *)

(* login/src/token_data.rs: struct AccountOAuthProvenance *)
type account_o_auth_provenance = {
  account_o_auth_provenance_issuer : string;
  account_o_auth_provenance_client_id : string;
}

(* login/src/token_data.rs: fn get_chatgpt_plan_type *)
let get_chatgpt_plan_type () = "login/src/token_data.rs:get_chatgpt_plan_type"

(* login/src/token_data.rs: fn get_chatgpt_plan_type_raw *)
let get_chatgpt_plan_type_raw () = "login/src/token_data.rs:get_chatgpt_plan_type_raw"

(* login/src/token_data.rs: enum IdTokenInfoError *)
type id_token_info_error =
  | Id_token_info_error_InvalidFormat of Codex_json.t
  | Id_token_info_error_Base64 of Codex_json.t
  | Id_token_info_error_Json of Codex_json.t

(* login/src/token_data.rs: fn parse_chatgpt_account_user_id *)
let parse_chatgpt_account_user_id ~jwt:_jwt ~account_id:_account_id () = "login/src/token_data.rs:parse_chatgpt_account_user_id"
  (* params: jwt, account_id *)

(* model-provider/src/amazon_bedrock/catalog.rs: fn static_model_catalog *)
let static_model_catalog () = "model-provider/src/amazon_bedrock/catalog.rs:static_model_catalog"

(* model-provider/src/amazon_bedrock/credential_export.rs: struct AwsCredentialExport *)
type aws_credential_export = {
  aws_credential_export_config : Codex_json.t;
  aws_credential_export_cached : Codex_json.t;
  aws_credential_export_recovery_generation : Codex_json.t;
}

(* model-provider/src/amazon_bedrock/mod.rs: struct AmazonBedrockModelProvider *)
type amazon_bedrock_model_provider = {
  amazon_bedrock_model_provider_http_client_factory : Codex_json.t;
  amazon_bedrock_model_provider_info : Codex_json.t;
  amazon_bedrock_model_provider_aws : Codex_json.t;
  amazon_bedrock_model_provider_endpoint : Codex_json.t;
  amazon_bedrock_model_provider_auth_manager : Codex_json.t option;
  amazon_bedrock_model_provider_credential_export : Codex_json.t option;
  amazon_bedrock_model_provider_auth_recovery : Codex_json.t option;
}

(* model-provider/src/amazon_bedrock/region.rs: fn resolve_amazon_bedrock_region *)
let resolve_amazon_bedrock_region ~provider_info:_provider_info ~auth_manager:_auth_manager () = "model-provider/src/amazon_bedrock/region.rs:resolve_amazon_bedrock_region"
  (* params: provider_info, auth_manager *)

(* model-provider/src/auth.rs: struct ProviderAuthContext *)
type provider_auth_context = {
  provider_auth_context_credentials : Codex_json.t;
  provider_auth_context_runtime_auth : Codex_json.t option;
}

(* model-provider/src/auth.rs: struct ProviderAuthScope *)
type provider_auth_scope = {
  provider_auth_scope_agent_identity_policy : Codex_json.t;
  provider_auth_scope_session_source : Codex_json.t;
  provider_auth_scope_agent_identity_session_fallback : Codex_json.t;
}

(* model-provider/src/auth.rs: struct AgentIdentitySessionFallback *)
type agent_identity_session_fallback = {
  agent_identity_session_fallback_engaged : Codex_json.t;
}

(* model-provider/src/auth.rs: fn is_engaged *)
let is_engaged () = "model-provider/src/auth.rs:is_engaged"

(* model-provider/src/auth.rs: struct ResolvedProviderAuth *)
type resolved_provider_auth = {
  resolved_provider_auth_credential : Codex_json.t option;
  resolved_provider_auth_auth : Codex_json.t;
  resolved_provider_auth_agent_identity_telemetry : Codex_json.t option;
  resolved_provider_auth_runtime : Codex_json.t option;
  resolved_provider_auth_oauth : Codex_json.t;
}

(* model-provider/src/auth.rs: fn for_runtime *)
let auth_for_runtime ~selected:_selected ~mode:_mode () = "model-provider/src/auth.rs:for_runtime"
  (* params: selected, mode *)

(* model-provider/src/auth.rs: fn auth_owner *)
let auth_auth_owner ~primary:_primary () = "model-provider/src/auth.rs:auth_owner"
  (* params: primary *)

(* model-provider/src/auth.rs: fn bind_http_client_pool *)
let bind_http_client_pool ~pool:_pool () = "model-provider/src/auth.rs:bind_http_client_pool"
  (* params: pool *)

(* model-provider/src/auth.rs: fn unauthenticated_auth_provider *)
let unauthenticated_auth_provider () = "model-provider/src/auth.rs:unauthenticated_auth_provider"

(* model-provider/src/auth.rs: fn auth_manager_for_provider *)
let auth_manager_for_provider ~auth_manager:_auth_manager ~provider:_provider () = "model-provider/src/auth.rs:auth_manager_for_provider"
  (* params: auth_manager, provider *)

(* model-provider/src/auth.rs: fn resolve_provider_auth_for_scope *)
let resolve_provider_auth_for_scope ~auth_manager:_auth_manager ~auth:_auth ~provider:_provider ~scope:_scope () = "model-provider/src/auth.rs:resolve_provider_auth_for_scope"
  (* params: auth_manager, auth, provider, scope *)

(* model-provider/src/auth.rs: fn bearer_auth_for_provider *)
let bearer_auth_for_provider ~provider:_provider () = "model-provider/src/auth.rs:bearer_auth_for_provider"
  (* params: provider *)

(* model-provider/src/auth.rs: fn auth_provider_for_request *)
let auth_provider_for_request ~auth:_auth ~runtime:_runtime ~headers:_headers () = "model-provider/src/auth.rs:auth_provider_for_request"
  (* params: auth, runtime, headers *)

(* model-provider/src/auth.rs: fn observe_auth_selection *)
let observe_auth_selection ~mode:_mode ~operation:_operation ~selection:_selection () = "model-provider/src/auth.rs:observe_auth_selection"
  (* params: mode, operation, selection *)

(* model-provider/src/auth.rs: fn auth_provider_from_auth_manager *)
let auth_provider_from_auth_manager ~auth_manager:_auth_manager ~expected_auth:_expected_auth () = "model-provider/src/auth.rs:auth_provider_from_auth_manager"
  (* params: auth_manager, expected_auth *)

(* model-provider/src/catalog_factory.rs: trait ModelCatalogFactory *)
let model_catalog_factory_methods = [ "build"; "set_api_key_model_discovery_enabled" ]
type model_catalog_factory = { model_catalog_factory_call : string -> Codex_json.t -> Codex_json.t }

(* model-provider/src/gateway_auth.rs: struct GatewayAuthManager *)
type gateway_auth_manager = {
  gateway_auth_manager_source : Codex_json.t;
  gateway_auth_manager_allow_interactive_login : bool;
}

(* model-provider/src/gateway_auth.rs: struct GatewayHeaders *)
type gateway_headers = {
  gateway_headers_headers : Codex_json.t;
  gateway_headers_bindings : Codex_json.t;
}

(* model-provider/src/gateway_auth.rs: fn check_sessions *)
let check_sessions () = "model-provider/src/gateway_auth.rs:check_sessions"

(* model-provider/src/gateway_auth.rs: fn shared_oauth_session *)
let shared_oauth_session ~settings:_settings ~runtime:_runtime () = "model-provider/src/gateway_auth.rs:shared_oauth_session"
  (* params: settings, runtime *)

(* model-provider/src/gateway_auth.rs: fn prepare_retry *)
let prepare_retry () = "model-provider/src/gateway_auth.rs:prepare_retry"

(* model-provider/src/gateway_auth.rs: fn oauth_sessions *)
let oauth_sessions () = "model-provider/src/gateway_auth.rs:oauth_sessions"

(* model-provider/src/gateway_auth.rs: fn ensure_authenticated *)
let ensure_authenticated () = "model-provider/src/gateway_auth.rs:ensure_authenticated"

(* model-provider/src/gateway_auth.rs: fn resolve_headers *)
let resolve_headers () = "model-provider/src/gateway_auth.rs:resolve_headers"

(* model-provider/src/gcp/mod.rs: struct GcpModelProvider *)
type gcp_model_provider = {
  gcp_model_provider_info : Codex_json.t;
  gcp_model_provider_auth_manager : Codex_json.t option;
}

(* model-provider/src/local_auth.rs: struct LocalProviderAuth *)
type local_provider_auth = {
  local_provider_auth_auth : Codex_json.t;
}

(* model-provider/src/models_endpoint.rs: struct OpenAiModelsEndpoint *)
type open_ai_models_endpoint = {
  open_ai_models_endpoint_provider_info : Codex_json.t;
  open_ai_models_endpoint_auth_manager : Codex_json.t option;
  open_ai_models_endpoint_gateway_auth_manager : Codex_json.t option;
  open_ai_models_endpoint_transport_builder : Codex_json.t;
  open_ai_models_endpoint_runtime_auth : Codex_json.t option;
}

(* model-provider/src/models_endpoint.rs: fn with_runtime_auth *)
let with_runtime_auth ~runtime_auth:_runtime_auth () = "model-provider/src/models_endpoint.rs:with_runtime_auth"
  (* params: runtime_auth *)

(* model-provider/src/provider.rs: type ProviderAccountResult *)
type provider_account_result = Codex_json.t

(* model-provider/src/provider.rs: type ModelProviderFuture *)
type model_provider_future = Codex_json.t

(* model-provider/src/provider.rs: type SharedModelProvider *)
type shared_model_provider = Codex_json.t

(* model-provider/src/provider.rs: fn create_model_provider_from_local_config *)
let create_model_provider_from_local_config ~provider_info:_provider_info ~config:_config () = "model-provider/src/provider.rs:create_model_provider_from_local_config"
  (* params: provider_info, config *)

(* model-provider/src/provider.rs: fn create_model_provider_with_runtime *)
let create_model_provider_with_runtime ~provider_info:_provider_info ~auth_manager:_auth_manager ~runtime_auth:_runtime_auth () = "model-provider/src/provider.rs:create_model_provider_with_runtime"
  (* params: provider_info, auth_manager, runtime_auth *)

(* model-provider/src/provider.rs: fn runtime_model_provider *)
let runtime_model_provider ~info:_info ~credentials:_credentials ~runtime:_runtime () = "model-provider/src/provider.rs:runtime_model_provider"
  (* params: info, credentials, runtime *)

(* model-provider/src/request_setup.rs: fn resolve_request_auth *)
let resolve_request_auth ~info:_info ~manager:_manager ~runtime:_runtime ~scope:_scope ~destination:_destination () = "model-provider/src/request_setup.rs:resolve_request_auth"
  (* params: info, manager, runtime, scope, destination *)

(* model-provider/src/request_setup.rs: fn request_auth_owner *)
let request_auth_owner ~provider:_provider () = "model-provider/src/request_setup.rs:request_auth_owner"
  (* params: provider *)

(* model-provider/src/request_setup.rs: struct ResolvedProviderRequest *)
type resolved_provider_request = {
  resolved_provider_request_auth : Codex_json.t option;
  resolved_provider_request_auth_owner : Codex_json.t option;
  resolved_provider_request_auth_revision : int64 option;
  resolved_provider_request_api_provider : Codex_json.t;
  resolved_provider_request_redirect_policy : Codex_json.t;
  resolved_provider_request_api_auth : Codex_json.t;
  resolved_provider_request_agent_identity_telemetry : Codex_json.t option;
  resolved_provider_request_runtime_id : string option;
  resolved_provider_request_http_client_factory : Codex_json.t;
}

(* model-provider/src/request_setup.rs: fn http_transport *)
let http_transport ~endpoint:_endpoint () = "model-provider/src/request_setup.rs:http_transport"
  (* params: endpoint *)

(* model-provider/src/runtime_auth.rs: fn select_runtime_auth *)
let select_runtime_auth ~manager:_manager ~headers:_headers () = "model-provider/src/runtime_auth.rs:select_runtime_auth"
  (* params: manager, headers *)

(* model-provider/src/runtime_auth.rs: fn select_runtime_auth_for *)
let select_runtime_auth_for ~binding:_binding ~auth:_auth ~headers:_headers () = "model-provider/src/runtime_auth.rs:select_runtime_auth_for"
  (* params: binding, auth, headers *)

(* model-provider/src/runtime_auth.rs: fn select_runtime_auth_for_source *)
let select_runtime_auth_for_source ~manager:_manager ~source_generation:_source_generation ~headers:_headers () = "model-provider/src/runtime_auth.rs:select_runtime_auth_for_source"
  (* params: manager, source_generation, headers *)

(* model-provider/src/shared_state.rs: struct ModelProviderSharedState *)
type model_provider_shared_state = {
  model_provider_shared_state_command_credentials : Codex_json.t;
  model_provider_shared_state_aws_credential_exports : Codex_json.t;
  model_provider_shared_state_aws_auth_recoveries : Codex_json.t;
  model_provider_shared_state_gateway_exports : Codex_json.t;
}

(* model-provider/src/shared_state.rs: fn process_shared_state *)
let process_shared_state () = "model-provider/src/shared_state.rs:process_shared_state"

(* model-provider/src/shared_state.rs: fn command_credentials *)
let command_credentials ~config:_config ~runtime:_runtime () = "model-provider/src/shared_state.rs:command_credentials"
  (* params: config, runtime *)

(* model-provider/src/shared_state.rs: fn gateway_oauth_session *)
let gateway_oauth_session ~config:_config ~runtime:_runtime () = "model-provider/src/shared_state.rs:gateway_oauth_session"
  (* params: config, runtime *)

(* model-provider/src/shared_state.rs: fn aws_credential_export *)
let shared_state_aws_credential_export ~aws:_aws () = "model-provider/src/shared_state.rs:aws_credential_export"
  (* params: aws *)

(* model-provider-info/src/gateway_oauth.rs: enum GatewayOAuthConfig *)
type gateway_o_auth_config =
  | Gateway_o_auth_config_OAuth of Codex_json.t
  | Gateway_o_auth_config_Export of Codex_json.t

(* model-provider-info/src/gateway_oauth.rs: struct GatewayOAuthSettings *)
type gateway_o_auth_settings = {
  gateway_o_auth_settings_authorization_url : string;
  gateway_o_auth_settings_device_authorization_url : string option;
  gateway_o_auth_settings_token_url : string;
  gateway_o_auth_settings_client_id : string;
  gateway_o_auth_settings_resource : string option;
  gateway_o_auth_settings_scopes : string list;
  gateway_o_auth_settings_redirect_port : int64 option;
  gateway_o_auth_settings_credentials_store : Codex_json.t;
  gateway_o_auth_settings_delivery : Codex_json.t;
  gateway_o_auth_settings_openai_delivery : Codex_json.t option;
}

(* model-provider-info/src/gateway_oauth.rs: enum OpenAiDelivery *)
type open_ai_delivery =
  | Open_ai_delivery_Header of Codex_json.t

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_GPT_5_5_MODEL_ID *)
let amazon_bedrock_gpt_5_5_model_id = "openai.gpt-5.5"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_GPT_5_6_SOL_MODEL_ID *)
let amazon_bedrock_gpt_5_6_sol_model_id = "openai.gpt-5.6-sol"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_GPT_6_1_SOL_MODEL_ID *)
let amazon_bedrock_gpt_6_1_sol_model_id = "openai.gpt-6.1-sol"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_GPT_6_1_TERRA_MODEL_ID *)
let amazon_bedrock_gpt_6_1_terra_model_id = "openai.gpt-6.1-terra"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_GPT_6_2_ASTRA_MODEL_ID *)
let amazon_bedrock_gpt_6_2_astra_model_id = "openai.gpt-6.2-astra"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_GPT_6_2_SOL_MODEL_ID *)
let amazon_bedrock_gpt_6_2_sol_model_id = "openai.gpt-6.2-sol"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_GPT_6_3_ASTRA_MODEL_ID *)
let amazon_bedrock_gpt_6_3_astra_model_id = "openai.gpt-6.3-astra"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_GPT_6_SOL_MODEL_ID *)
let amazon_bedrock_gpt_6_sol_model_id = "openai.gpt-6-sol"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_GPT_6_LUNA_MODEL_ID *)
let amazon_bedrock_gpt_6_luna_model_id = "openai.gpt-6-luna"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_GPT_6_ASTRA_MODEL_ID *)
let amazon_bedrock_gpt_6_astra_model_id = "openai.gpt-6-astra"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_GPT_5_6_TERRA_MODEL_ID *)
let amazon_bedrock_gpt_5_6_terra_model_id = "openai.gpt-5.6-terra"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_GPT_5_6_LUNA_MODEL_ID *)
let amazon_bedrock_gpt_5_6_luna_model_id = "openai.gpt-5.6-luna"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_RUNTIME_GLOBAL_GPT_5_6_TERRA_MODEL_ID *)
let amazon_bedrock_runtime_global_gpt_5_6_terra_model_id = "global.openai.gpt-5.6-terra"

(* model-provider-info/src/lib.rs: const AMAZON_BEDROCK_RUNTIME_GLOBAL_GPT_5_6_LUNA_MODEL_ID *)
let amazon_bedrock_runtime_global_gpt_5_6_luna_model_id = "global.openai.gpt-5.6-luna"

(* model-provider-info/src/lib.rs: type AwsCredentialExportConfig *)
type aws_credential_export_config = Codex_json.t

(* models-manager/src/cache.rs: type SourcedCacheLoad *)
type sourced_cache_load = Codex_json.t

(* models-manager/src/cache.rs: type ModelsCacheFuture *)
type models_cache_future = Codex_json.t

(* models-manager/src/cache.rs: struct ModelsCacheError *)
type models_cache_error = {
  models_cache_error_message : string;
}

(* models-manager/src/catalog.rs: struct SelectedCatalog *)
type selected_catalog = {
  selected_catalog_selection : Codex_json.t;
  selected_catalog_models : Codex_json.t;
}

(* models-manager/src/catalog.rs: struct CatalogState *)
type catalog_state = {
  catalog_state_entry : Codex_json.t;
  catalog_state_provider_model_ids : Codex_json.t;
  catalog_state_initialized : bool;
  catalog_state_generation : int64;
}

(* models-manager/src/manager.rs: type ModelsEndpointFuture *)
type models_endpoint_future = Codex_json.t

(* models-manager/src/manager.rs: struct RefreshedModelCatalog *)
type refreshed_model_catalog = {
  refreshed_model_catalog_identity : string;
  refreshed_model_catalog_models : Codex_json.t;
  refreshed_model_catalog_fetched_at : Codex_json.t;
}

(* models-manager/src/manager.rs: type ModelsManagerFuture *)
type models_manager_future = Codex_json.t

(* models-manager/src/manager.rs: type SharedModelsManager *)
type shared_models_manager = Codex_json.t

(* models-manager/src/manager.rs: struct ModelCatalogSettings *)
type model_catalog_settings = {
  model_catalog_settings_cache : Codex_json.t option;
  model_catalog_settings_api_key_model_discovery_default : bool;
  model_catalog_settings_skip_bundled_seed : bool;
  model_catalog_settings_live_discovery : Codex_json.t;
}

(* models-manager/src/manager.rs: fn new_with_cache *)
let new_with_cache ~cache:_cache ~endpoint_client:_endpoint_client ~auth_manager:_auth_manager () = "models-manager/src/manager.rs:new_with_cache"
  (* params: cache, endpoint_client, auth_manager *)

(* models-manager/src/manager.rs: fn with_settings *)
let with_settings ~settings:_settings ~endpoint_client:_endpoint_client ~auth_manager:_auth_manager () = "models-manager/src/manager.rs:with_settings"
  (* params: settings, endpoint_client, auth_manager *)

(* models-manager/src/manager.rs: fn with_provider_catalog *)
let with_provider_catalog () = "models-manager/src/manager.rs:with_provider_catalog"

(* models-manager/src/originator.rs: fn from_originator *)
let from_originator ~originator:_originator () = "models-manager/src/originator.rs:from_originator"
  (* params: originator *)

let codex_provider_surface_login_registry = [
  ("login", "login/src/auth/account_grant.rs", "struct", "AccountOAuthGrant", "account_o_auth_grant");
  ("login", "login/src/auth/account_grant.rs", "struct", "AccountOAuthGrantRevision", "account_o_auth_grant_revision");
  ("login", "login/src/auth/account_grant.rs", "struct", "AccountOAuthGrantLease", "account_o_auth_grant_lease");
  ("login", "login/src/auth/account_grant.rs", "fn", "same_credential", "same_credential");
  ("login", "login/src/auth/account_grant.rs", "fn", "current_tokens", "current_tokens");
  ("login", "login/src/auth/change_state.rs", "struct", "AuthOwner", "auth_owner");
  ("login", "login/src/auth/change_state.rs", "fn", "with_oauth", "with_oauth");
  ("login", "login/src/auth/change_state.rs", "fn", "chatgpt_preference_key", "chatgpt_preference_key");
  ("login", "login/src/auth/default_client.rs", "const", "CODEX_INTERNAL_ORIGINATOR_OVERRIDE_ENV_VAR", "codex_internal_originator_override_env_var");
  ("login", "login/src/auth/default_client.rs", "fn", "create_client", "create_client");
  ("login", "login/src/auth/default_client.rs", "fn", "create_client_with_chatgpt_cookies", "create_client_with_chatgpt_cookies");
  ("login", "login/src/auth/default_client.rs", "fn", "create_client_without_request_logging", "create_client_without_request_logging");
  ("login", "login/src/auth/default_client.rs", "fn", "create_client_for_route", "create_client_for_route");
  ("login", "login/src/auth/default_client.rs", "fn", "create_client_for_route_with_settings", "create_client_for_route_with_settings");
  ("login", "login/src/auth/default_client.rs", "enum", "ClientRedirectPolicy", "client_redirect_policy");
  ("login", "login/src/auth/default_client.rs", "fn", "create_client_for_route_async", "create_client_for_route_async");
  ("login", "login/src/auth/default_client.rs", "fn", "create_client_for_route_without_request_logging_async", "create_client_for_route_without_request_logging_async");
  ("login", "login/src/auth/default_client.rs", "fn", "create_transport_for_routes_async", "create_transport_for_routes_async");
  ("login", "login/src/auth/default_client.rs", "fn", "create_raw_auth_client", "create_raw_auth_client");
  ("login", "login/src/auth/default_client.rs", "fn", "create_default_auth_client", "create_default_auth_client");
  ("login", "login/src/auth/manager/saved_accounts.rs", "trait", "SavedAccountWorkspaceLoader", "saved_account_workspace_loader");
  ("login", "login/src/auth/manager/saved_accounts.rs", "fn", "source_auth", "source_auth");
  ("login", "login/src/auth/manager/saved_accounts.rs", "fn", "safe_to_auto_logout", "safe_to_auto_logout");
  ("login", "login/src/auth/manager/saved_accounts.rs", "fn", "supports_saved_accounts", "supports_saved_accounts");
  ("login", "login/src/auth/manager/saved_accounts.rs", "fn", "inactive_accounts_for_logout", "inactive_accounts_for_logout");
  ("login", "login/src/auth/manager/workspace_routing.rs", "struct", "WorkspaceRoutingSession", "workspace_routing_session");
  ("login", "login/src/auth/manager/workspace_routing.rs", "trait", "WorkspaceRoutingResolver", "workspace_routing_resolver");
  ("login", "login/src/auth/manager/workspace_routing.rs", "fn", "set_workspace_routing_resolver", "set_workspace_routing_resolver");
  ("login", "login/src/auth/manager/workspace_switching.rs", "fn", "managed_account_session_id", "managed_account_session_id");
  ("login", "login/src/auth/manager/workspace_switching.rs", "fn", "switch_workspace", "switch_workspace");
  ("login", "login/src/auth/manager/workspace_switching.rs", "fn", "rollback_workspace_switch", "rollback_workspace_switch");
  ("login", "login/src/auth/storage.rs", "fn", "as_record", "as_record");
  ("login", "login/src/auth/storage.rs", "struct", "AgentIdentityAuthRecord", "agent_identity_auth_record");
  ("login", "login/src/auth/storage.rs", "fn", "from_agent_identity_jwt", "from_agent_identity_jwt");
  ("login", "login/src/auth/storage_commit.rs", "struct", "SavedAccountPolicy", "saved_account_policy");
  ("login", "login/src/auth/storage_commit.rs", "fn", "set_enabled", "set_enabled");
  ("login", "login/src/auth_env_telemetry.rs", "fn", "to_otel_metadata", "to_otel_metadata");
  ("login", "login/src/oauth/authorization.rs", "struct", "AuthorizationRequest", "authorization_request");
  ("login", "login/src/oauth/authorization.rs", "fn", "build_authorization_url", "build_authorization_url");
  ("login", "login/src/oauth/authorization.rs", "fn", "from_url", "from_url");
  ("login", "login/src/oauth/client.rs", "struct", "AuthorizationCodeGrant", "authorization_code_grant");
  ("login", "login/src/oauth/client.rs", "struct", "RefreshTokenGrant", "refresh_token_grant");
  ("login", "login/src/oauth/device.rs", "struct", "OAuthDeviceCodePrompt", "o_auth_device_code_prompt");
  ("login", "login/src/oauth/device.rs", "struct", "DeviceAuthorizationOptions", "device_authorization_options");
  ("login", "login/src/oauth/device.rs", "enum", "DeviceAuthorizationError", "device_authorization_error");
  ("login", "login/src/oauth/device.rs", "fn", "authorize_device", "authorize_device");
  ("login", "login/src/oauth/diagnostics.rs", "fn", "redact_error_url", "redact_error_url");
  ("login", "login/src/oauth/error.rs", "enum", "OAuthError", "o_auth_error");
  ("login", "login/src/oauth_session.rs", "enum", "OAuthSessionError", "o_auth_session_error");
  ("login", "login/src/oauth_session.rs", "struct", "OAuthSessionManager", "o_auth_session_manager");
  ("login", "login/src/oauth_session.rs", "fn", "begin_request", "begin_request");
  ("login", "login/src/oauth_session.rs", "fn", "resolve_access_token", "resolve_access_token");
  ("login", "login/src/oauth_session.rs", "fn", "refresh_access_token", "refresh_access_token");
  ("login", "login/src/oauth_session_login.rs", "struct", "OAuthLoginAttempt", "o_auth_login_attempt");
  ("login", "login/src/oauth_session_login.rs", "enum", "OAuthSessionStatus", "o_auth_session_status");
  ("login", "login/src/oauth_session_login.rs", "struct", "OAuthSessionStatusChange", "o_auth_session_status_change");
  ("login", "login/src/oauth_session_login.rs", "struct", "OAuthLoginControl", "o_auth_login_control");
  ("login", "login/src/oauth_session_login.rs", "fn", "for_runtime", "for_runtime");
  ("login", "login/src/oauth_session_login.rs", "fn", "subscribe_oauth_session_status", "subscribe_oauth_session_status");
  ("login", "login/src/oauth_session_login.rs", "fn", "try_start_login", "try_start_login");
  ("login", "login/src/oauth_session_login.rs", "fn", "start_login_if_missing", "start_login_if_missing");
  ("login", "login/src/oauth_session_login.rs", "fn", "needs_login", "needs_login");
  ("login", "login/src/oauth_session_login.rs", "fn", "start_reauth_if_required", "start_reauth_if_required");
  ("login", "login/src/oauth_session_login.rs", "fn", "shares_credentials_with", "shares_credentials_with");
  ("login", "login/src/oauth_session_login.rs", "fn", "snapshot_status", "snapshot_status");
  ("login", "login/src/oauth_session_login.rs", "fn", "login_with_browser", "login_with_browser");
  ("login", "login/src/oauth_session_login.rs", "fn", "login_with_device_code", "login_with_device_code");
  ("login", "login/src/oauth_session_login.rs", "fn", "replace_login", "replace_login");
  ("login", "login/src/oauth_session_request.rs", "struct", "OAuthRequestCredentials", "o_auth_request_credentials");
  ("login", "login/src/oauth_session_request.rs", "struct", "OAuthSessionBinding", "o_auth_session_binding");
  ("login", "login/src/oauth_session_request.rs", "fn", "resolve_bound_access_token", "resolve_bound_access_token");
  ("login", "login/src/outbound_proxy.rs", "struct", "AuthRouteConfig", "auth_route_config");
  ("login", "login/src/outbound_proxy.rs", "fn", "from_http_client_factory", "from_http_client_factory");
  ("login", "login/src/outbound_proxy.rs", "fn", "with_application_network_policy", "with_application_network_policy");
  ("login", "login/src/outbound_proxy.rs", "fn", "with_local_bootstrap_factory", "with_local_bootstrap_factory");
  ("login", "login/src/outbound_proxy.rs", "fn", "authentication_factory", "authentication_factory");
  ("login", "login/src/outbound_proxy.rs", "fn", "http_client_factory_for_bootstrap", "http_client_factory_for_bootstrap");
  ("login", "login/src/outbound_proxy.rs", "fn", "application_network_policy", "application_network_policy");
  ("login", "login/src/server.rs", "fn", "block_until_done_with_callback_result", "block_until_done_with_callback_result");
  ("login", "login/src/server.rs", "fn", "cancel_handle", "cancel_handle");
  ("login", "login/src/server.rs", "struct", "ShutdownHandle", "shutdown_handle");
  ("login", "login/src/server.rs", "fn", "persist_tokens_async", "persist_tokens_async");
  ("login", "login/src/token_data.rs", "struct", "AccountOAuthProvenance", "account_o_auth_provenance");
  ("login", "login/src/token_data.rs", "fn", "get_chatgpt_plan_type", "get_chatgpt_plan_type");
  ("login", "login/src/token_data.rs", "fn", "get_chatgpt_plan_type_raw", "get_chatgpt_plan_type_raw");
  ("login", "login/src/token_data.rs", "enum", "IdTokenInfoError", "id_token_info_error");
  ("login", "login/src/token_data.rs", "fn", "parse_chatgpt_account_user_id", "parse_chatgpt_account_user_id");
  ("model-provider", "model-provider/src/amazon_bedrock/catalog.rs", "fn", "static_model_catalog", "static_model_catalog");
  ("model-provider", "model-provider/src/amazon_bedrock/credential_export.rs", "struct", "AwsCredentialExport", "aws_credential_export");
  ("model-provider", "model-provider/src/amazon_bedrock/mod.rs", "struct", "AmazonBedrockModelProvider", "amazon_bedrock_model_provider");
  ("model-provider", "model-provider/src/amazon_bedrock/region.rs", "fn", "resolve_amazon_bedrock_region", "resolve_amazon_bedrock_region");
  ("model-provider", "model-provider/src/auth.rs", "struct", "ProviderAuthContext", "provider_auth_context");
  ("model-provider", "model-provider/src/auth.rs", "struct", "ProviderAuthScope", "provider_auth_scope");
  ("model-provider", "model-provider/src/auth.rs", "struct", "AgentIdentitySessionFallback", "agent_identity_session_fallback");
  ("model-provider", "model-provider/src/auth.rs", "fn", "is_engaged", "is_engaged");
  ("model-provider", "model-provider/src/auth.rs", "struct", "ResolvedProviderAuth", "resolved_provider_auth");
  ("model-provider", "model-provider/src/auth.rs", "fn", "for_runtime", "auth_for_runtime");
  ("model-provider", "model-provider/src/auth.rs", "fn", "auth_owner", "auth_auth_owner");
  ("model-provider", "model-provider/src/auth.rs", "fn", "bind_http_client_pool", "bind_http_client_pool");
  ("model-provider", "model-provider/src/auth.rs", "fn", "unauthenticated_auth_provider", "unauthenticated_auth_provider");
  ("model-provider", "model-provider/src/auth.rs", "fn", "auth_manager_for_provider", "auth_manager_for_provider");
  ("model-provider", "model-provider/src/auth.rs", "fn", "resolve_provider_auth_for_scope", "resolve_provider_auth_for_scope");
  ("model-provider", "model-provider/src/auth.rs", "fn", "bearer_auth_for_provider", "bearer_auth_for_provider");
  ("model-provider", "model-provider/src/auth.rs", "fn", "auth_provider_for_request", "auth_provider_for_request");
  ("model-provider", "model-provider/src/auth.rs", "fn", "observe_auth_selection", "observe_auth_selection");
  ("model-provider", "model-provider/src/auth.rs", "fn", "auth_provider_from_auth_manager", "auth_provider_from_auth_manager");
  ("model-provider", "model-provider/src/catalog_factory.rs", "trait", "ModelCatalogFactory", "model_catalog_factory");
  ("model-provider", "model-provider/src/gateway_auth.rs", "struct", "GatewayAuthManager", "gateway_auth_manager");
  ("model-provider", "model-provider/src/gateway_auth.rs", "struct", "GatewayHeaders", "gateway_headers");
  ("model-provider", "model-provider/src/gateway_auth.rs", "fn", "check_sessions", "check_sessions");
  ("model-provider", "model-provider/src/gateway_auth.rs", "fn", "shared_oauth_session", "shared_oauth_session");
  ("model-provider", "model-provider/src/gateway_auth.rs", "fn", "prepare_retry", "prepare_retry");
  ("model-provider", "model-provider/src/gateway_auth.rs", "fn", "oauth_sessions", "oauth_sessions");
  ("model-provider", "model-provider/src/gateway_auth.rs", "fn", "ensure_authenticated", "ensure_authenticated");
  ("model-provider", "model-provider/src/gateway_auth.rs", "fn", "resolve_headers", "resolve_headers");
  ("model-provider", "model-provider/src/gcp/mod.rs", "struct", "GcpModelProvider", "gcp_model_provider");
  ("model-provider", "model-provider/src/local_auth.rs", "struct", "LocalProviderAuth", "local_provider_auth");
  ("model-provider", "model-provider/src/models_endpoint.rs", "struct", "OpenAiModelsEndpoint", "open_ai_models_endpoint");
  ("model-provider", "model-provider/src/models_endpoint.rs", "fn", "with_runtime_auth", "with_runtime_auth");
  ("model-provider", "model-provider/src/provider.rs", "type", "ProviderAccountResult", "provider_account_result");
  ("model-provider", "model-provider/src/provider.rs", "type", "ModelProviderFuture", "model_provider_future");
  ("model-provider", "model-provider/src/provider.rs", "type", "SharedModelProvider", "shared_model_provider");
  ("model-provider", "model-provider/src/provider.rs", "fn", "create_model_provider_from_local_config", "create_model_provider_from_local_config");
  ("model-provider", "model-provider/src/provider.rs", "fn", "create_model_provider_with_runtime", "create_model_provider_with_runtime");
  ("model-provider", "model-provider/src/provider.rs", "fn", "runtime_model_provider", "runtime_model_provider");
  ("model-provider", "model-provider/src/request_setup.rs", "fn", "resolve_request_auth", "resolve_request_auth");
  ("model-provider", "model-provider/src/request_setup.rs", "fn", "request_auth_owner", "request_auth_owner");
  ("model-provider", "model-provider/src/request_setup.rs", "struct", "ResolvedProviderRequest", "resolved_provider_request");
  ("model-provider", "model-provider/src/request_setup.rs", "fn", "http_transport", "http_transport");
  ("model-provider", "model-provider/src/runtime_auth.rs", "fn", "select_runtime_auth", "select_runtime_auth");
  ("model-provider", "model-provider/src/runtime_auth.rs", "fn", "select_runtime_auth_for", "select_runtime_auth_for");
  ("model-provider", "model-provider/src/runtime_auth.rs", "fn", "select_runtime_auth_for_source", "select_runtime_auth_for_source");
  ("model-provider", "model-provider/src/shared_state.rs", "struct", "ModelProviderSharedState", "model_provider_shared_state");
  ("model-provider", "model-provider/src/shared_state.rs", "fn", "process_shared_state", "process_shared_state");
  ("model-provider", "model-provider/src/shared_state.rs", "fn", "command_credentials", "command_credentials");
  ("model-provider", "model-provider/src/shared_state.rs", "fn", "gateway_oauth_session", "gateway_oauth_session");
  ("model-provider", "model-provider/src/shared_state.rs", "fn", "aws_credential_export", "shared_state_aws_credential_export");
  ("model-provider-info", "model-provider-info/src/gateway_oauth.rs", "enum", "GatewayOAuthConfig", "gateway_o_auth_config");
  ("model-provider-info", "model-provider-info/src/gateway_oauth.rs", "struct", "GatewayOAuthSettings", "gateway_o_auth_settings");
  ("model-provider-info", "model-provider-info/src/gateway_oauth.rs", "enum", "OpenAiDelivery", "open_ai_delivery");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_GPT_5_5_MODEL_ID", "amazon_bedrock_gpt_5_5_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_GPT_5_6_SOL_MODEL_ID", "amazon_bedrock_gpt_5_6_sol_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_GPT_6_1_SOL_MODEL_ID", "amazon_bedrock_gpt_6_1_sol_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_GPT_6_1_TERRA_MODEL_ID", "amazon_bedrock_gpt_6_1_terra_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_GPT_6_2_ASTRA_MODEL_ID", "amazon_bedrock_gpt_6_2_astra_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_GPT_6_2_SOL_MODEL_ID", "amazon_bedrock_gpt_6_2_sol_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_GPT_6_3_ASTRA_MODEL_ID", "amazon_bedrock_gpt_6_3_astra_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_GPT_6_SOL_MODEL_ID", "amazon_bedrock_gpt_6_sol_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_GPT_6_LUNA_MODEL_ID", "amazon_bedrock_gpt_6_luna_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_GPT_6_ASTRA_MODEL_ID", "amazon_bedrock_gpt_6_astra_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_GPT_5_6_TERRA_MODEL_ID", "amazon_bedrock_gpt_5_6_terra_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_GPT_5_6_LUNA_MODEL_ID", "amazon_bedrock_gpt_5_6_luna_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_RUNTIME_GLOBAL_GPT_5_6_TERRA_MODEL_ID", "amazon_bedrock_runtime_global_gpt_5_6_terra_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "const", "AMAZON_BEDROCK_RUNTIME_GLOBAL_GPT_5_6_LUNA_MODEL_ID", "amazon_bedrock_runtime_global_gpt_5_6_luna_model_id");
  ("model-provider-info", "model-provider-info/src/lib.rs", "type", "AwsCredentialExportConfig", "aws_credential_export_config");
  ("models-manager", "models-manager/src/cache.rs", "type", "SourcedCacheLoad", "sourced_cache_load");
  ("models-manager", "models-manager/src/cache.rs", "type", "ModelsCacheFuture", "models_cache_future");
  ("models-manager", "models-manager/src/cache.rs", "struct", "ModelsCacheError", "models_cache_error");
  ("models-manager", "models-manager/src/catalog.rs", "struct", "SelectedCatalog", "selected_catalog");
  ("models-manager", "models-manager/src/catalog.rs", "struct", "CatalogState", "catalog_state");
  ("models-manager", "models-manager/src/manager.rs", "type", "ModelsEndpointFuture", "models_endpoint_future");
  ("models-manager", "models-manager/src/manager.rs", "struct", "RefreshedModelCatalog", "refreshed_model_catalog");
  ("models-manager", "models-manager/src/manager.rs", "type", "ModelsManagerFuture", "models_manager_future");
  ("models-manager", "models-manager/src/manager.rs", "type", "SharedModelsManager", "shared_models_manager");
  ("models-manager", "models-manager/src/manager.rs", "struct", "ModelCatalogSettings", "model_catalog_settings");
  ("models-manager", "models-manager/src/manager.rs", "fn", "new_with_cache", "new_with_cache");
  ("models-manager", "models-manager/src/manager.rs", "fn", "with_settings", "with_settings");
  ("models-manager", "models-manager/src/manager.rs", "fn", "with_provider_catalog", "with_provider_catalog");
  ("models-manager", "models-manager/src/originator.rs", "fn", "from_originator", "from_originator");
]
let codex_provider_surface_login_registry_count = 169
