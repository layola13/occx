(* Provider census completion (login, model-provider, model-provider-info, models-manager):
   upstream pub items (any visibility qualifier, any indent,
   non-test .rs at baseline 52baeae) that the earlier
   2,627-item census missed by name. Structs carry upstream
   fields plus a _make constructor, enums upstream variants,
   constants upstream literal values, traits upstream method
   lists, and functions delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from the
   upstream body (semantic deepening pass, 2026-12-24). *)

(* login/src/auth/agent_identity.rs: struct ManagedChatGptAgentIdentityBinding *)
type managed_chat_gpt_agent_identity_binding = {
  managed_chat_gpt_agent_identity_binding_account_id : Codex_json.t;
  managed_chat_gpt_agent_identity_binding_chatgpt_user_id : Codex_json.t;
  managed_chat_gpt_agent_identity_binding_email : Codex_json.t;
  managed_chat_gpt_agent_identity_binding_plan_type : Codex_json.t;
  managed_chat_gpt_agent_identity_binding_chatgpt_account_is_fedramp : Codex_json.t;
  managed_chat_gpt_agent_identity_binding_access_token : Codex_json.t;
}
let managed_chat_gpt_agent_identity_binding_make ~account_id ~chatgpt_user_id ~email ~plan_type ~chatgpt_account_is_fedramp ~access_token () = Codex_json.Obj [("account_id", account_id); ("chatgpt_user_id", chatgpt_user_id); ("email", email); ("plan_type", plan_type); ("chatgpt_account_is_fedramp", chatgpt_account_is_fedramp); ("access_token", access_token)]

(* login/src/auth/agent_identity.rs: struct RetryableAgentIdentityRegistrationError *)
type retryable_agent_identity_registration_error = {
  retryable_agent_identity_registration_error_message : Codex_json.t;
}
let retryable_agent_identity_registration_error_make ~message () = Codex_json.Obj [("message", message)]

(* login/src/auth/agent_identity.rs: fn from_jwt *)
let from_jwt ~jwt:jwt ~chatgpt_base_url:chatgpt_base_url ~agent_identity_authapi_base_url:agent_identity_authapi_base_url ~auth_route_config:auth_route_config () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/agent_identity.rs" ~name:"from_jwt" ~params:[("jwt", jwt); ("chatgpt_base_url", chatgpt_base_url); ("agent_identity_authapi_base_url", agent_identity_authapi_base_url); ("auth_route_config", auth_route_config)] ~literals:[] ~numbers:[] ~calls:["verified_record_from_jwt"; "from_record"]

(* login/src/auth/agent_identity.rs: fn is_retryable_io_registration_error *)
let is_retryable_io_registration_error ~err:err () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/agent_identity.rs" ~name:"is_retryable_io_registration_error" ~params:[("err", err)] ~literals:[] ~numbers:[] ~calls:["get_ref"; "is_some_and"]

(* login/src/auth/agent_identity.rs: fn run_task_id *)
let run_task_id  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/agent_identity.rs" ~name:"run_task_id" ~params:[] ~literals:["AgentIdentityAuth should only be constructed with a task_id"] ~numbers:[] ~calls:["as_deref"]

(* login/src/auth/change_state.rs: fn same_login *)
let same_login ~previous:previous ~current:current () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/change_state.rs" ~name:"same_login" ~params:[("previous", previous); ("current", current)] ~literals:[] ~numbers:[] ~calls:["same_owner"; "login_owner_id"]

(* login/src/auth/change_state.rs: fn same_owner *)
let same_owner ~previous:previous ~current:current () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/change_state.rs" ~name:"same_owner" ~params:[("previous", previous); ("current", current)] ~literals:[] ~numbers:[] ~calls:["let"; "api_auth_mode"; "api_workload_identity"; "get_chatgpt_user_id"; "get_account_id"; "login_owner_id"; "is_none"; "trim"; "is_empty"; "as_ref"]

(* login/src/auth/manager.rs: struct ApiKeyAuth *)
type api_key_auth = {
  api_key_auth_api_key : Codex_json.t;
  api_key_auth_workload_identity : Codex_json.t;
}
let api_key_auth_make ~api_key ~workload_identity () = Codex_json.Obj [("api_key", api_key); ("workload_identity", workload_identity)]

(* login/src/auth/manager.rs: trait AuthManagerConfig *)
let auth_manager_config_methods = ["codex_home"; "cli_auth_credentials_store_mode"; "auth_keyring_backend_kind"; "forced_login_method"; "forced_chatgpt_workspace_id"; "managed_auth_policy"; "chatgpt_base_url"; "auth_route_config"]
type auth_manager_config = { auth_manager_config_call : string -> Codex_json.t -> Codex_json.t }

(* login/src/auth/manager.rs: struct AuthManagerInitializationError *)
type auth_manager_initialization_error = Codex_json.t
let auth_manager_initialization_error_make ~value () = value

(* login/src/auth/manager.rs: struct AuthRuntimeConfig *)
type auth_runtime_config = {
  auth_runtime_config_codex_home : Codex_json.t;
  auth_runtime_config_auth_route_config : Codex_json.t;
}
let auth_runtime_config_make ~codex_home ~auth_route_config () = Codex_json.Obj [("codex_home", codex_home); ("auth_route_config", auth_route_config)]

(* login/src/auth/manager.rs: struct ChatgptAuthTokens *)
type chatgpt_auth_tokens = {
  chatgpt_auth_tokens_state : Codex_json.t;
}
let chatgpt_auth_tokens_make ~state () = Codex_json.Obj [("state", state)]

(* login/src/auth/manager.rs: trait ExternalAuth *)
let external_auth_methods = ["resolve"; "refresh"; "classify_error"]
type external_auth = { external_auth_call : string -> Codex_json.t -> Codex_json.t }

(* login/src/auth/manager.rs: type ExternalAuthFuture *)
type external_auth_future = Codex_json.t

(* login/src/auth/manager.rs: struct ExternalAuthRefreshContext *)
type external_auth_refresh_context = {
  external_auth_refresh_context_reason : Codex_json.t;
  external_auth_refresh_context_previous_account_id : Codex_json.t;
}
let external_auth_refresh_context_make ~reason ~previous_account_id () = Codex_json.Obj [("reason", reason); ("previous_account_id", previous_account_id)]

(* login/src/auth/manager.rs: enum ExternalAuthRefreshReason *)
type external_auth_refresh_reason =
  | External_auth_refresh_reason_Unauthorized of Codex_json.t
let external_auth_refresh_reason_variants = ["Unauthorized"]

(* login/src/auth/manager.rs: struct UnauthorizedRecoveryStepResult *)
type unauthorized_recovery_step_result = {
  unauthorized_recovery_step_result_auth_state_changed : Codex_json.t;
}
let unauthorized_recovery_step_result_make ~auth_state_changed () = Codex_json.Obj [("auth_state_changed", auth_state_changed)]

(* login/src/auth/manager.rs: enum WorkloadIdentityAccount *)
type workload_identity_account =
  | Workload_identity_account_Chatgpt of Codex_json.t
  | Workload_identity_account_Api of Codex_json.t
let workload_identity_account_variants = ["Chatgpt"; "Api"]

(* login/src/auth/manager.rs: fn account_login_is_current *)
let account_login_is_current ~expected:expected () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"account_login_is_current" ~params:[("expected", expected)] ~literals:[] ~numbers:[] ~calls:["auth_cached"; "is_some_and"; "get_account_id"; "get_chatgpt_user_id"; "get_token_data"; "as_ref"; "is_none_or"; "is_ok_and"; "same_account_login"; "matches_owner"; "read_persisted_account_tokens"]

(* login/src/auth/manager.rs: fn account_oauth_grant *)
let account_oauth_grant ~self:self () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"account_oauth_grant" ~params:[("self", self)] ~literals:[] ~numbers:[] ~calls:["borrow"; "read_account_grant_tokens"; "clone"; "owner_is_current"]

(* login/src/auth/manager.rs: fn account_plan_type *)
let account_plan_type  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"account_plan_type" ~params:[] ~literals:[] ~numbers:[] ~calls:["plan_type"; "get_current_token_data"; "map"; "unwrap_or"]

(* login/src/auth/manager.rs: fn allowed_login_methods *)
let allowed_login_methods  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"allowed_login_methods" ~params:[] ~literals:[] ~numbers:[] ~calls:["allowed_login_methods"; "forced_chatgpt_workspace_id"; "as_deref"]

(* login/src/auth/manager.rs: fn allows_auth *)
let allows_auth ~auth:auth () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"allows_auth" ~params:[("auth", auth)] ~literals:[] ~numbers:[] ~calls:["allowed_login_methods"; "effective_chatgpt_workspaces"; "validate_auth_restrictions"; "as_deref"; "is_ok"]

(* login/src/auth/manager.rs: fn auth_change_receiver *)
let auth_change_receiver  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"auth_change_receiver" ~params:[] ~literals:[] ~numbers:[] ~calls:["subscribe"]

(* login/src/auth/manager.rs: fn auth_change_state_for *)
let auth_change_state_for ~expected:expected () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"auth_change_state_for" ~params:[("expected", expected)] ~literals:[] ~numbers:[] ~calls:["read"; "ok"; "same_source"; "as_ref"; "borrow"]

(* login/src/auth/manager.rs: fn auth_change_state_receiver *)
let auth_change_state_receiver  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"auth_change_state_receiver" ~params:[] ~literals:[] ~numbers:[] ~calls:["subscribe"]

(* login/src/auth/manager.rs: fn auth_state_changed *)
let auth_state_changed  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"auth_state_changed" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* login/src/auth/manager.rs: fn auth_with_http_client_factory *)
let auth_with_http_client_factory  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"auth_with_http_client_factory" ~params:[] ~literals:[] ~numbers:[] ~calls:["auth"; "read"; "ok"; "clone"; "http_client_factory"]

(* login/src/auth/manager.rs: fn clear_external_auth *)
let clear_external_auth  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"clear_external_auth" ~params:[] ~literals:[] ~numbers:[] ~calls:["write"; "take"; "is_some"; "set_cached_auth"]

(* login/src/auth/manager.rs: fn create_dummy_chatgpt_auth_for_testing *)
let create_dummy_chatgpt_auth_for_testing  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"create_dummy_chatgpt_auth_for_testing" ~params:[] ~literals:["Access Token"; "test"; "account_id"; "dummy-chatgpt-auth-{dummy_auth_id}"] ~numbers:["1"] ~calls:["default"; "to_string"; "now"; "new"; "create_client"; "fetch_add"; "create_auth_storage"; "from"]

(* login/src/auth/manager.rs: fn effective_chatgpt_workspaces *)
let effective_chatgpt_workspaces  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"effective_chatgpt_workspaces" ~params:[] ~literals:[] ~numbers:[] ~calls:["effective_chatgpt_workspaces"; "as_deref"]

(* login/src/auth/manager.rs: fn enforce_login_restrictions *)
let enforce_login_restrictions ~config:config () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"enforce_login_restrictions" ~params:[("config", config)] ~literals:[] ~numbers:[] ~calls:["agent_identity_authapi_base_url"; "as_deref"; "ok"; "enforce_login_restrictions_with_agent_identity_authapi_base_url"]

(* login/src/auth/manager.rs: fn failed_reason *)
let failed_reason  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"failed_reason" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* login/src/auth/manager.rs: fn for_local_logout *)
let for_local_logout ~config:config () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"for_local_logout" ~params:[("config", config)] ~literals:[] ~numbers:[] ~calls:["new"; "new_from_auth_config"]

(* login/src/auth/manager.rs: fn from_auth_for_testing *)
let from_auth_for_testing ~auth:auth () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"from_auth_for_testing" ~params:[("auth", auth)] ~literals:[] ~numbers:[] ~calls:["from_optional_auth_for_testing"]

(* login/src/auth/manager.rs: fn from_auth_for_testing_with_agent_identity_authapi_base_url *)
let from_auth_for_testing_with_agent_identity_authapi_base_url ~auth:auth ~agent_identity_authapi_base_url:agent_identity_authapi_base_url () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"from_auth_for_testing_with_agent_identity_authapi_base_url" ~params:[("auth", auth); ("agent_identity_authapi_base_url", agent_identity_authapi_base_url)] ~literals:["non-existent"] ~numbers:["0"; "1"] ~calls:["new"; "let"; "channel"; "from"; "default"; "trim_end_matches"; "to_string"; "transport_default_auth_route_config"]

(* login/src/auth/manager.rs: fn from_auth_for_testing_with_home *)
let from_auth_for_testing_with_home ~auth:auth ~codex_home:codex_home () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"from_auth_for_testing_with_home" ~params:[("auth", auth); ("codex_home", codex_home)] ~literals:[] ~numbers:["0"; "1"] ~calls:["new"; "let"; "channel"; "default"; "default_agent_identity_authapi_base_url"; "transport_default_auth_route_config"]

(* login/src/auth/manager.rs: fn from_auth_storage *)
let from_auth_storage ~codex_home:codex_home ~auth_credentials_store_mode:auth_credentials_store_mode ~chatgpt_base_url:chatgpt_base_url ~keyring_backend_kind:keyring_backend_kind ~auth_route_config:auth_route_config () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"from_auth_storage" ~params:[("codex_home", codex_home); ("auth_credentials_store_mode", auth_credentials_store_mode); ("chatgpt_base_url", chatgpt_base_url); ("keyring_backend_kind", keyring_backend_kind); ("auth_route_config", auth_route_config)] ~literals:[] ~numbers:[] ~calls:["agent_identity_authapi_base_url"; "ok"; "load_auth"; "as_deref"]

(* login/src/auth/manager.rs: fn from_external_chatgpt_tokens *)
let from_external_chatgpt_tokens ~access_token:access_token ~chatgpt_account_id:chatgpt_account_id ~chatgpt_plan_type:chatgpt_plan_type () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"from_external_chatgpt_tokens" ~params:[("access_token", access_token); ("chatgpt_account_id", chatgpt_account_id); ("chatgpt_plan_type", chatgpt_plan_type)] ~literals:[] ~numbers:[] ~calls:["from_external_access_token"; "new"; "create_client"]

(* login/src/auth/manager.rs: fn from_optional_auth_for_testing *)
let from_optional_auth_for_testing ~auth:auth () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"from_optional_auth_for_testing" ~params:[("auth", auth)] ~literals:["non-existent"] ~numbers:[] ~calls:["from_cached_auth"; "from"; "transport_default_auth_route_config"]

(* login/src/auth/manager.rs: fn from_personal_access_token *)
let from_personal_access_token ~access_token:access_token ~auth_route_config:auth_route_config () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"from_personal_access_token" ~params:[("access_token", access_token); ("auth_route_config", auth_route_config)] ~literals:[] ~numbers:[] ~calls:["load"]

(* login/src/auth/manager.rs: fn get_account_email *)
let get_account_email  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"get_account_email" ~params:[] ~literals:[] ~numbers:[] ~calls:["email"; "map"; "get_current_token_data"; "and_then"]

(* login/src/auth/manager.rs: fn get_api_auth_mode *)
let get_api_auth_mode  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"get_api_auth_mode" ~params:[] ~literals:[] ~numbers:[] ~calls:["auth_cached"; "as_ref"; "map"]

(* login/src/auth/manager.rs: fn get_chatgpt_account_user_id *)
let get_chatgpt_account_user_id  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"get_chatgpt_account_user_id" ~params:[] ~literals:[] ~numbers:[] ~calls:["get_current_token_data"; "parse_chatgpt_account_user_id"; "as_deref"; "ok"; "flatten"]

(* login/src/auth/manager.rs: fn get_token_data *)
let get_token_data  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"get_token_data" ~params:[] ~literals:["Token data is not available."] ~numbers:[] ~calls:["get_current_auth_json"; "selected_workspace_tokens"; "other"]

(* login/src/auth/manager.rs: fn is_chatgpt_auth *)
let is_chatgpt_auth  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"is_chatgpt_auth" ~params:[] ~literals:[] ~numbers:[] ~calls:["api_auth_mode"; "has_chatgpt_account"]

(* login/src/auth/manager.rs: fn is_chatgpt_refresh_unsettled *)
let is_chatgpt_refresh_unsettled ~auth:auth () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"is_chatgpt_refresh_unsettled" ~params:[("auth", auth)] ~literals:["Refresh progress is unavailable."] ~numbers:[] ~calls:["lock"; "map_err"; "other"; "get_token_data"; "as_ref"; "is_some_and"; "get_current_auth_json"; "and_then"]

(* login/src/auth/manager.rs: fn is_external_chatgpt_auth_active *)
let is_external_chatgpt_auth_active  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"is_external_chatgpt_auth_active" ~params:[] ~literals:[] ~numbers:[] ~calls:["auth_cached"; "as_ref"; "is_some_and"]

(* login/src/auth/manager.rs: fn is_external_chatgpt_tokens *)
let is_external_chatgpt_tokens  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"is_external_chatgpt_tokens" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* login/src/auth/manager.rs: fn is_login_method_allowed *)
let is_login_method_allowed ~method_:method_ () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"is_login_method_allowed" ~params:[("method_", method_)] ~literals:[] ~numbers:[] ~calls:["allows_login_method"; "as_deref"]

(* login/src/auth/manager.rs: fn lease_account_oauth_grant *)
let lease_account_oauth_grant ~self:self () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"lease_account_oauth_grant" ~params:[("self", self)] ~literals:["Account refresh coordination is unavailable."] ~numbers:[] ~calls:["clone"; "acquire_owned"; "map_err"; "other"; "account_oauth_grant"; "map"]

(* login/src/auth/manager.rs: fn load_auth_dot_json *)
let load_auth_dot_json ~codex_home:codex_home ~auth_credentials_store_mode:auth_credentials_store_mode ~keyring_backend_kind:keyring_backend_kind () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"load_auth_dot_json" ~params:[("codex_home", codex_home); ("auth_credentials_store_mode", auth_credentials_store_mode); ("keyring_backend_kind", keyring_backend_kind)] ~literals:[] ~numbers:[] ~calls:["auth_storage_commit_guard"; "create_auth_storage"; "to_path_buf"; "load"]

(* login/src/auth/manager.rs: fn load_auth_with_cached_auth *)
let load_auth_with_cached_auth ~enable_codex_api_key_env:enable_codex_api_key_env ~allowed_auth_modes:allowed_auth_modes ~cached_auth:cached_auth () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"load_auth_with_cached_auth" ~params:[("enable_codex_api_key_env", enable_codex_api_key_env); ("allowed_auth_modes", allowed_auth_modes); ("cached_auth", cached_auth)] ~literals:[] ~numbers:[] ~calls:["allowed_login_methods"; "effective_chatgpt_workspaces"; "agent_identity_authapi_base_url"; "as_deref"; "ok"; "load_auth"; "is_some"; "get_ref"; "filter"; "allows_auth"]

(* login/src/auth/manager.rs: fn load_auth_with_modes *)
let load_auth_with_modes ~enable_codex_api_key_env:enable_codex_api_key_env ~allowed_auth_modes:allowed_auth_modes () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"load_auth_with_modes" ~params:[("enable_codex_api_key_env", enable_codex_api_key_env); ("allowed_auth_modes", allowed_auth_modes)] ~literals:[] ~numbers:[] ~calls:["load_auth_with_cached_auth"]

(* login/src/auth/manager.rs: fn login_with_access_token *)
let login_with_access_token ~codex_home:codex_home ~access_token:access_token ~auth_credentials_store_mode:auth_credentials_store_mode ~forced_chatgpt_workspace_id:forced_chatgpt_workspace_id ~chatgpt_base_url:chatgpt_base_url ~keyring_backend_kind:keyring_backend_kind ~auth_route_config:auth_route_config () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"login_with_access_token" ~params:[("codex_home", codex_home); ("access_token", access_token); ("auth_credentials_store_mode", auth_credentials_store_mode); ("forced_chatgpt_workspace_id", forced_chatgpt_workspace_id); ("chatgpt_base_url", chatgpt_base_url); ("keyring_backend_kind", keyring_backend_kind); ("auth_route_config", auth_route_config)] ~literals:[] ~numbers:[] ~calls:["classify_codex_access_token"; "load"; "ensure_auth_workspace_allowed"; "account_id"; "to_string"; "from_agent_identity_jwt"; "unwrap_or"; "default"; "chatgpt_base_url"; "trim_end_matches"; "verified_record_from_jwt"; "save_auth"]

(* login/src/auth/manager.rs: fn login_with_chatgpt_auth_tokens *)
let login_with_chatgpt_auth_tokens ~codex_home:codex_home ~access_token:access_token ~chatgpt_account_id:chatgpt_account_id ~chatgpt_plan_type:chatgpt_plan_type () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"login_with_chatgpt_auth_tokens" ~params:[("codex_home", codex_home); ("access_token", access_token); ("chatgpt_account_id", chatgpt_account_id); ("chatgpt_plan_type", chatgpt_plan_type)] ~literals:[] ~numbers:[] ~calls:["from_external_access_token"; "save_auth"; "default"]

(* login/src/auth/manager.rs: fn logout_with_inactive_accounts *)
let logout_with_inactive_accounts ~inactive:inactive () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"logout_with_inactive_accounts" ~params:[("inactive", inactive)] ~literals:[] ~numbers:[] ~calls:["ensure_logout_allowed"; "auth_cached"; "and_then"; "get_current_auth_json"; "new"; "logout_all_stores"; "revoke_removed_grants"; "collect_logout_grant"; "as_ref"; "invalidate_pending_auth_reads"; "clear_external_auth"; "reload"]

(* login/src/auth/manager.rs: fn logout_with_revoke *)
let logout_with_revoke ~codex_home:codex_home ~auth_credentials_store_mode:auth_credentials_store_mode ~keyring_backend_kind:keyring_backend_kind ~auth_route_config:auth_route_config () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"logout_with_revoke" ~params:[("codex_home", codex_home); ("auth_credentials_store_mode", auth_credentials_store_mode); ("keyring_backend_kind", keyring_backend_kind); ("auth_route_config", auth_route_config)] ~literals:[] ~numbers:[] ~calls:["new"; "logout_all_stores"; "revoke_removed_grants"]

(* login/src/auth/manager.rs: fn read_codex_api_key_from_env *)
let read_codex_api_key_from_env  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"read_codex_api_key_from_env" ~params:[] ~literals:[] ~numbers:[] ~calls:["read_non_empty_env_var"]

(* login/src/auth/manager.rs: fn refresh_failure_for_auth *)
let refresh_failure_for_auth ~auth:auth () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"refresh_failure_for_auth" ~params:[("auth", auth)] ~literals:[] ~numbers:[] ~calls:["read"; "ok"; "and_then"; "as_ref"; "filter"; "auths_equal_for_refresh"; "map"; "clone"]

(* login/src/auth/manager.rs: fn refresh_token_if_unchanged *)
let refresh_token_if_unchanged ~expected_auth:expected_auth () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"refresh_token_if_unchanged" ~params:[("expected_auth", expected_auth)] ~literals:[] ~numbers:[] ~calls:["refresh_token_with_reason"]

(* login/src/auth/manager.rs: fn reload_with_cached_auth *)
let reload_with_cached_auth  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"reload_with_cached_auth" ~params:[] ~literals:["credential cache is unavailable"] ~numbers:[] ~calls:["acquire"; "map_err"; "borrow"; "has_external_auth"; "auth_cached"; "try_load_managed_auth"; "as_ref"; "publish_reloaded_auth"; "is_poisoned"; "other"]

(* login/src/auth/manager.rs: fn restrict_auth_modes *)
let restrict_auth_modes ~modes:modes () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"restrict_auth_modes" ~params:[("modes", modes)] ~literals:["credential policy is unavailable"] ~numbers:[] ~calls:["write"; "map_err"; "other"; "as_ref"; "retain"; "contains"]

(* login/src/auth/manager.rs: fn save_auth_with_policy *)
let save_auth_with_policy ~codex_home:codex_home ~auth:auth ~auth_credentials_store_mode:auth_credentials_store_mode ~keyring_backend_kind:keyring_backend_kind ~saved_accounts:saved_accounts () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"save_auth_with_policy" ~params:[("codex_home", codex_home); ("auth", auth); ("auth_credentials_store_mode", auth_credentials_store_mode); ("keyring_backend_kind", keyring_backend_kind); ("saved_accounts", saved_accounts)] ~literals:[] ~numbers:[] ~calls:["create_auth_storage"; "to_path_buf"; "make_mut"; "lock_for_write"; "save"]

(* login/src/auth/manager.rs: fn set_external_auth *)
let set_external_auth ~external_auth:external_auth () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"set_external_auth" ~params:[("external_auth", external_auth)] ~literals:["workload identity auth cannot be replaced at runtime"] ~numbers:[] ~calls:["permanent_external_auth_error"; "install_external_auth"]

(* login/src/auth/manager.rs: fn set_forced_chatgpt_workspace_id *)
let set_forced_chatgpt_workspace_id ~workspace_id:workspace_id () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"set_forced_chatgpt_workspace_id" ~params:[("workspace_id", workspace_id)] ~literals:[] ~numbers:["1"] ~calls:["write"; "send_modify"]

(* login/src/auth/manager.rs: fn shared_for_auxiliary_client *)
let shared_for_auxiliary_client ~auth_config:auth_config () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"shared_for_auxiliary_client" ~params:[("auth_config", auth_config)] ~literals:[] ~numbers:[] ~calls:["shared_from_auth_config_with_modes"]

(* login/src/auth/manager.rs: fn shared_from_auth_config *)
let shared_from_auth_config ~auth_config:auth_config ~enable_codex_api_key_env:enable_codex_api_key_env () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"shared_from_auth_config" ~params:[("auth_config", auth_config); ("enable_codex_api_key_env", enable_codex_api_key_env)] ~literals:[] ~numbers:[] ~calls:["shared_from_auth_config_with_modes"]

(* login/src/auth/manager.rs: fn shared_from_auth_config_with_auth_modes *)
let shared_from_auth_config_with_auth_modes ~auth_config:auth_config ~enable_codex_api_key_env:enable_codex_api_key_env ~allowed_auth_modes:allowed_auth_modes () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"shared_from_auth_config_with_auth_modes" ~params:[("auth_config", auth_config); ("enable_codex_api_key_env", enable_codex_api_key_env); ("allowed_auth_modes", allowed_auth_modes)] ~literals:[] ~numbers:[] ~calls:["shared_from_auth_config_with_modes"]

(* login/src/auth/manager.rs: fn shared_from_config_with_auth_modes *)
let shared_from_config_with_auth_modes ~config:config ~enable_codex_api_key_env:enable_codex_api_key_env ~allowed_auth_modes:allowed_auth_modes () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"shared_from_config_with_auth_modes" ~params:[("config", config); ("enable_codex_api_key_env", enable_codex_api_key_env); ("allowed_auth_modes", allowed_auth_modes)] ~literals:[] ~numbers:[] ~calls:["shared_from_auth_config_with_auth_modes"; "auth_config_from"]

(* login/src/auth/manager.rs: fn workload_identity_account *)
let login_workload_identity_account  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager.rs" ~name:"workload_identity_account" ~params:[] ~literals:[] ~numbers:[] ~calls:["is_workload_identity_selected"; "auth_cached"; "api_workload_identity"; "clone"; "get_chatgpt_user_id"; "get_account_id"; "get_account_email"]

(* login/src/auth/manager/saved_accounts.rs: struct AccountChangeSource *)
type account_change_source = {
  account_change_source_auth : Codex_json.t;
  account_change_source_grant : Codex_json.t;
}
let account_change_source_make ~auth ~grant () = Codex_json.Obj [("auth", auth); ("grant", grant)]

(* login/src/auth/manager/saved_accounts.rs: fn begin_account_change *)
let begin_account_change  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager/saved_accounts.rs" ~name:"begin_account_change" ~params:[] ~literals:[] ~numbers:[] ~calls:["let"; "selected_login"; "lock"; "document_for"; "id"; "ok_or_else"; "clone"; "track_browser_source"; "auth_for_saved_credential"]

(* login/src/auth/manager/saved_accounts.rs: fn saved_document *)
let saved_document  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager/saved_accounts.rs" ~name:"saved_document" ~params:[] ~literals:[] ~numbers:[] ~calls:["let"; "selected_login"; "document_for"]

(* login/src/auth/manager/workspace_switching.rs: struct WorkspaceLogin *)
type workspace_login = {
  workspace_login_storage : Codex_json.t;
  workspace_login_original : Codex_json.t;
  workspace_login_workspace_id : Codex_json.t;
  workspace_login_email : Codex_json.t;
  workspace_login_connection : Codex_json.t;
}
let workspace_login_make ~storage ~original ~workspace_id ~email ~connection () = Codex_json.Obj [("storage", storage); ("original", original); ("workspace_id", workspace_id); ("email", email); ("connection", connection)]

(* login/src/auth/manager/workspace_switching.rs: struct WorkspaceSwitch *)
type workspace_switch = {
  workspace_switch_accounts : Codex_json.t;
  workspace_switch_storage : Codex_json.t;
  workspace_switch_previous : Codex_json.t;
  workspace_switch_selected : Codex_json.t;
}
let workspace_switch_make ~accounts ~storage ~previous ~selected () = Codex_json.Obj [("accounts", accounts); ("storage", storage); ("previous", previous); ("selected", selected)]

(* login/src/auth/manager/workspace_switching.rs: fn workspace_login *)
let login_workspace_login ~session_id:session_id ~workspace_id:workspace_id ~connection:connection () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/manager/workspace_switching.rs" ~name:"workspace_login" ~params:[("session_id", session_id); ("workspace_id", workspace_id); ("connection", connection)] ~literals:["Workspace sign-in requires a managed login"; "Missing managed login"; "The active login changed"] ~numbers:[] ~calls:["other"; "current_auth_json"; "ok_or_else"; "managed_account_session_id"; "as_deref"; "storage"; "clone"; "get_account_email"]

(* login/src/auth/revoke.rs: fn collect_logout_grant *)
let collect_logout_grant ~grants:grants ~auth:auth () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/revoke.rs" ~name:"collect_logout_grant" ~params:[("grants", grants); ("auth", auth)] ~literals:[] ~numbers:[] ~calls:["revocable_token"; "iter"; "any"; "push"; "clone"]

(* login/src/auth/storage.rs: trait AuthStorageBackend *)
let auth_storage_backend_methods = ["persistent_home"; "lock_for_write"; "load"; "load_active"; "load_account_grant"; "save"; "load_document"; "load_document_for_sign_in"; "save_linked"; "write_back"; "edit_document"; "load_sessions"; "compare_and_save"; "delete_for_logout"; "delete"]
type auth_storage_backend = { auth_storage_backend_call : string -> Codex_json.t -> Codex_json.t }

(* login/src/auth/storage.rs: struct FileAuthStorage *)
type file_auth_storage = {
  file_auth_storage_codex_home : Codex_json.t;
}
let file_auth_storage_make ~codex_home () = Codex_json.Obj [("codex_home", codex_home)]

(* login/src/auth/storage.rs: fn auth_storage_commit_guard *)
let auth_storage_commit_guard  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage.rs" ~name:"auth_storage_commit_guard" ~params:[] ~literals:["Auth storage commit lock is unavailable."] ~numbers:[] ~calls:["lock"; "map_err"; "other"]

(* login/src/auth/storage.rs: fn create_auth_storage *)
let create_auth_storage ~codex_home:codex_home ~mode:mode ~keyring_backend_kind:keyring_backend_kind () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage.rs" ~name:"create_auth_storage" ~params:[("codex_home", codex_home); ("mode", mode); ("keyring_backend_kind", keyring_backend_kind)] ~literals:[] ~numbers:[] ~calls:["new"; "create_auth_storage_with_store"]

(* login/src/auth/storage.rs: fn delete_file_if_exists *)
let delete_file_if_exists ~codex_home:codex_home () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage.rs" ~name:"delete_file_if_exists" ~params:[("codex_home", codex_home)] ~literals:[] ~numbers:[] ~calls:["get_auth_file"; "remove_file"; "kind"]

(* login/src/auth/storage.rs: fn get_auth_file *)
let get_auth_file ~codex_home:codex_home () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage.rs" ~name:"get_auth_file" ~params:[("codex_home", codex_home)] ~literals:["auth.json"] ~numbers:[] ~calls:["join"]

(* login/src/auth/storage.rs: fn has_auth_material *)
let has_auth_material  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage.rs" ~name:"has_auth_material" ~params:[] ~literals:[] ~numbers:[] ~calls:["trim"; "is_empty"]

(* login/src/auth/storage.rs: fn try_read_auth_json *)
let try_read_auth_json ~path:path () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage.rs" ~name:"try_read_auth_json" ~params:[("path", path)] ~literals:[] ~numbers:[] ~calls:["read_record"]

(* login/src/auth/storage/saved_sessions.rs: type DocumentEdit *)
type document_edit = Codex_json.t

(* login/src/auth/storage/saved_sessions.rs: fn can_add *)
let can_add  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage/saved_sessions.rs" ~name:"can_add" ~params:[] ~literals:["Log out of one of your two accounts to add another"] ~numbers:[] ~calls:["is_empty"; "new"]

(* login/src/auth/storage/saved_sessions.rs: fn login_mut *)
let login_mut ~id:id () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage/saved_sessions.rs" ~name:"login_mut" ~params:[("id", id)] ~literals:[] ~numbers:[] ~calls:["once"; "chain"; "find"; "id"; "ok_or_else"]

(* login/src/auth/storage_commit.rs: struct CommittedStorage *)
type committed_storage = {
  committed_storage_saved_accounts : Codex_json.t;
  committed_storage_inner : Codex_json.t;
  committed_storage_home : Codex_json.t;
  committed_storage_mode : Codex_json.t;
}
let committed_storage_make ~saved_accounts ~inner ~home ~mode () = Codex_json.Obj [("saved_accounts", saved_accounts); ("inner", inner); ("home", home); ("mode", mode)]

(* login/src/auth/storage_commit.rs: fn compare_and_save *)
let compare_and_save ~expected:expected ~auth:auth () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage_commit.rs" ~name:"compare_and_save" ~params:[("expected", expected); ("auth", auth)] ~literals:[] ~numbers:[] ~calls:["lock"; "compare_and_save_locked"]

(* login/src/auth/storage_commit.rs: fn delete_for_logout *)
let delete_for_logout ~grants:grants () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage_commit.rs" ~name:"delete_for_logout" ~params:[("grants", grants)] ~literals:[] ~numbers:[] ~calls:["is_none"; "delete"; "lock"; "delete_for_logout"]

(* login/src/auth/storage_commit.rs: fn edit_sessions *)
let edit_sessions ~edit:edit () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage_commit.rs" ~name:"edit_sessions" ~params:[("edit", edit)] ~literals:["Saved accounts are disabled"] ~numbers:[] ~calls:["lock_for_write"; "lock"; "saved_accounts_enabled"; "new"; "edit_document"]

(* login/src/auth/storage_commit.rs: fn lock_for_write *)
let lock_for_write  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage_commit.rs" ~name:"lock_for_write" ~params:[] ~literals:[] ~numbers:[] ~calls:["lock_for_write"]

(* login/src/auth/storage_commit.rs: fn rotate_grant *)
let rotate_grant ~matches:matches () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage_commit.rs" ~name:"rotate_grant" ~params:[("matches", matches)] ~literals:["Account credentials changed during refresh."] ~numbers:[] ~calls:["lock_for_write"; "lock"; "other"; "load"; "ok_or_else"; "matches"; "clone"; "rotate"; "compare_and_save_locked"; "edit_document"; "as_mut"; "iter_mut"]

(* login/src/auth/storage_commit.rs: fn track_browser_source *)
let track_browser_source ~source:source () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage_commit.rs" ~name:"track_browser_source" ~params:[("source", source)] ~literals:[] ~numbers:[] ~calls:["new"; "lock"; "unwrap_or_else"; "downgrade"]

(* login/src/auth/storage_error.rs: fn is_invalid_json *)
let is_invalid_json ~error:error () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage_error.rs" ~name:"is_invalid_json" ~params:[("error", error)] ~literals:[] ~numbers:[] ~calls:["get_ref"]

(* login/src/auth/storage_error.rs: fn save_failure *)
let save_failure ~error:error ~stage:stage () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage_error.rs" ~name:"save_failure" ~params:[("error", error); ("stage", stage)] ~literals:["deserialize"; "invalid_json"; "serialize"; "json_error"] ~numbers:[] ~calls:["is_invalid_json"; "return"; "get_ref"; "unwrap_or"; "io_reason"; "kind"]

(* login/src/auth/storage_file.rs: fn check_replaceable *)
let check_replaceable ~path:path () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage_file.rs" ~name:"check_replaceable" ~params:[("path", path)] ~literals:["credential file is read-only"; "atomic credential replacement does not support hard-linked files"] ~numbers:["1"] ~calls:["metadata"; "kind"; "permissions"; "readonly"; "new"; "cfg"; "nlink"; "is_file"; "write"; "open"]

(* login/src/auth/storage_file.rs: fn resolve_auth_file *)
let resolve_auth_file ~path:path () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage_file.rs" ~name:"resolve_auth_file" ~params:[("path", path)] ~literals:["credential link has no parent"; "too many credential symlinks"] ~numbers:["0"; "40"] ~calls:["symlink_metadata"; "file_type"; "is_symlink"; "read_link"; "is_absolute"; "parent"; "ok_or_else"; "other"; "join"; "kind"; "new"]

(* login/src/auth/storage_telemetry.rs: fn load_for_sign_in *)
let load_for_sign_in ~secure:secure ~mode:mode ~kind:kind () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage_telemetry.rs" ~name:"load_for_sign_in" ~params:[("secure", secure); ("mode", mode); ("kind", kind)] ~literals:[] ~numbers:[] ~calls:["telemetry"; "load_document"; "inspect_err"; "is_invalid_json"; "record_save_read_error"]

(* login/src/auth/storage_telemetry.rs: fn record_save_read_error *)
let record_save_read_error ~telemetry:telemetry ~kind:kind ~error:error () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/storage_telemetry.rs" ~name:"record_save_read_error" ~params:[("telemetry", telemetry); ("kind", kind); ("error", error)] ~literals:["document_load"] ~numbers:[] ~calls:["record_save_attempt"; "keyring_store"; "record_secure_failure"]

(* login/src/auth/workload_identity.rs: struct WorkloadIdentityExternalAuth *)
type workload_identity_external_auth = {
  workload_identity_external_auth_observed_token_version : Codex_json.t;
  workload_identity_external_auth_session : Codex_json.t;
}
let workload_identity_external_auth_make ~observed_token_version ~session () = Codex_json.Obj [("observed_token_version", observed_token_version); ("session", session)]

(* login/src/auth/workload_identity.rs: fn from_process_config *)
let from_process_config ~auth_config:auth_config () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/auth/workload_identity.rs" ~name:"from_process_config" ~params:[("auth_config", auth_config)] ~literals:["https://chatgpt.com/backend-api"] ~numbers:[] ~calls:["process_registry"; "resolve_config"; "as_deref"; "unwrap_or"; "read"; "clone"; "map"; "from_config_with_registry"; "transpose"]

(* login/src/oauth/authorization.rs: struct CallbackParameters *)
type callback_parameters = {
  callback_parameters_code : Codex_json.t;
  callback_parameters_state : Codex_json.t;
  callback_parameters_error : Codex_json.t;
  callback_parameters_error_description : Codex_json.t;
}
let callback_parameters_make ~code ~state ~error ~error_description () = Codex_json.Obj [("code", code); ("state", state); ("error", error); ("error_description", error_description)]

(* login/src/oauth/client.rs: struct OAuthClient *)
type o_auth_client = {
  o_auth_client_http_client : Codex_json.t;
  o_auth_client_endpoint : Codex_json.t;
}
let o_auth_client_make ~http_client ~endpoint () = Codex_json.Obj [("http_client", http_client); ("endpoint", endpoint)]

(* login/src/oauth_session_callback.rs: struct CallbackListener *)
type callback_listener = {
  callback_listener_server : Codex_json.t;
  callback_listener_receiver : Codex_json.t;
  callback_listener_redirect_uri : Codex_json.t;
}
let callback_listener_make ~server ~receiver ~redirect_uri () = Codex_json.Obj [("server", server); ("receiver", receiver); ("redirect_uri", redirect_uri)]

(* login/src/oauth_session_login.rs: struct OAuthSessionStatusSnapshot *)
type o_auth_session_status_snapshot = {
  o_auth_session_status_snapshot_status : Codex_json.t;
  o_auth_session_status_snapshot_credential : Codex_json.t;
}
let o_auth_session_status_snapshot_make ~status ~credential () = Codex_json.Obj [("status", status); ("credential", credential)]

(* login/src/oauth_session_login.rs: fn login_required_error *)
let login_required_error ~credential:credential () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/oauth_session_login.rs" ~name:"login_required_error" ~params:[("credential", credential)] ~literals:[] ~numbers:[] ~calls:["publish_status"; "send"; "clone"; "new"]

(* login/src/oauth_session_login.rs: fn publish_status *)
let publish_status ~status:status ~credential:credential () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/oauth_session_login.rs" ~name:"publish_status" ~params:[("status", status); ("credential", credential)] ~literals:[] ~numbers:[] ~calls:["cloned"; "send_if_modified"; "as_ref"; "is_none_or"; "is_some_and"; "clone"; "send"]

(* login/src/oauth_session_request.rs: struct OAuthSessionRequest *)
type o_auth_session_request = {
  o_auth_session_request_manager : Codex_json.t;
  o_auth_session_request_policy : Codex_json.t;
  o_auth_session_request_sent_token : Codex_json.t;
}
let o_auth_session_request_make ~manager ~policy ~sent_token () = Codex_json.Obj [("manager", manager); ("policy", policy); ("sent_token", sent_token)]

(* login/src/oauth_session_request.rs: fn is_recovering *)
let is_recovering  () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/oauth_session_request.rs" ~name:"is_recovering" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* login/src/oauth_session_storage.rs: enum OAuthSessionStorage *)
type o_auth_session_storage =
  | O_auth_session_storage_Keyring of Codex_json.t
  | O_auth_session_storage_File of Codex_json.t
  | O_auth_session_storage_InMemory of Codex_json.t
let o_auth_session_storage_variants = ["Keyring"; "File"; "InMemory"]

(* login/src/oauth_session_token.rs: fn into_stored *)
let into_stored ~previous_token:previous_token () =
  Codex_provider_surface_semantics.apply ~crate:"login" ~file:"login/src/oauth_session_token.rs" ~name:"into_stored" ~params:[("previous_token", previous_token)] ~literals:["provider OAuth token response omitted its access token"; "bearer"; "provider OAuth token response returned an unsupported token type"; "provider OAuth token response returned a zero lifetime"; "provider OAuth token lifetime is too large"; "provider OAuth token expiry overflows"] ~numbers:["0"] ~calls:["trim"; "is_empty"; "other"; "as_deref"; "is_some_and"; "eq_ignore_ascii_case"; "map"; "try_from"; "map_err"; "now"; "timestamp"; "checked_add"]

(* model-provider/src/amazon_bedrock/auth.rs: enum BedrockAuthMethod *)
type bedrock_auth_method =
  | Bedrock_auth_method_ManagedBearerToken of Codex_json.t
  | Bedrock_auth_method_EnvBearerToken of Codex_json.t
  | Bedrock_auth_method_AwsSdkAuth of Codex_json.t
let bedrock_auth_method_variants = ["ManagedBearerToken"; "EnvBearerToken"; "AwsSdkAuth"]

(* model-provider/src/amazon_bedrock/auth.rs: fn bearer_token_region *)
let bearer_token_region ~aws:aws ~env_var:env_var ~std:std () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider" ~file:"model-provider/src/amazon_bedrock/auth.rs" ~name:"bearer_token_region" ~params:[("aws", aws); ("env_var", env_var); ("std", std)] ~literals:[] ~numbers:[] ~calls:["region_from_config"; "or_else"; "non_empty_env_var_from"; "ok_or_else"; "to_string"]

(* model-provider/src/amazon_bedrock/auth.rs: fn resolve_auth_method *)
let resolve_auth_method ~source:source ~managed_auth:managed_auth ~aws:aws ~endpoint:endpoint ~http_client_factory:http_client_factory () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider" ~file:"model-provider/src/amazon_bedrock/auth.rs" ~name:"resolve_auth_method" ~params:[("source", source); ("managed_auth", managed_auth); ("aws", aws); ("endpoint", endpoint); ("http_client_factory", http_client_factory)] ~literals:["Amazon Bedrock command authentication must be resolved by the model provider"; "selected Amazon Bedrock credential exporter is no longer configured"; "selected Codex-managed Amazon Bedrock API key is no longer available"; "selected `AWS_BEARER_TOKEN_BEDROCK` credential is no longer available"; "selected Codex-managed Amazon Bedrock access keys are no longer available"] ~numbers:[] ~calls:["to_string"; "aws_auth_config"; "process_shared_state"; "aws_credential_export"; "ok_or_else"; "load_with_credentials_provider"; "clone"; "map_err"; "non_empty_env_var_from"; "bearer_token_region"; "load_profile"; "load_with_access_keys"]

(* model-provider/src/amazon_bedrock/catalog.rs: fn normalize_bedrock_catalog *)
let normalize_bedrock_catalog ~catalog:catalog () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider" ~file:"model-provider/src/amazon_bedrock/catalog.rs" ~name:"normalize_bedrock_catalog" ~params:[("catalog", catalog)] ~literals:["global.openai.gpt-6.3-astra"; "us.openai.gpt-6.3-astra"] ~numbers:["6.3"] ~calls:["remove_persistent_effort"; "as_str"; "retain"]

(* model-provider/src/amazon_bedrock/catalog.rs: fn static_gov_model_catalog *)
let static_gov_model_catalog  () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider" ~file:"model-provider/src/amazon_bedrock/catalog.rs" ~name:"static_gov_model_catalog" ~params:[] ~literals:[] ~numbers:[] ~calls:["static_model_catalog"; "retain"; "as_str"]

(* model-provider/src/amazon_bedrock/credential_export.rs: struct CredentialExportRefresh *)
type credential_export_refresh = {
  credential_export_refresh_exporter : Codex_json.t;
  credential_export_refresh_cached : Codex_json.t;
}
let credential_export_refresh_make ~exporter ~cached () = Codex_json.Obj [("exporter", exporter); ("cached", cached)]

(* model-provider/src/amazon_bedrock/credential_export.rs: fn begin_refresh *)
let begin_refresh  () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider" ~file:"model-provider/src/amazon_bedrock/credential_export.rs" ~name:"begin_refresh" ~params:[] ~literals:[] ~numbers:[] ~calls:["load"; "lock"]

(* model-provider/src/amazon_bedrock/mantle.rs: fn bedrock_mantle_runtime_base_url *)
let bedrock_mantle_runtime_base_url ~source:source ~managed_auth:managed_auth ~aws:aws ~http_client_factory:http_client_factory () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider" ~file:"model-provider/src/amazon_bedrock/mantle.rs" ~name:"bedrock_mantle_runtime_base_url" ~params:[("source", source); ("managed_auth", managed_auth); ("aws", aws); ("http_client_factory", http_client_factory)] ~literals:[] ~numbers:[] ~calls:["resolve_region"; "base_url"]

(* model-provider/src/amazon_bedrock/mantle.rs: fn region_from_config *)
let region_from_config ~aws:aws () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider" ~file:"model-provider/src/amazon_bedrock/mantle.rs" ~name:"region_from_config" ~params:[("aws", aws)] ~literals:[] ~numbers:[] ~calls:["as_deref"; "map"; "filter"; "is_empty"]

(* model-provider/src/amazon_bedrock/runtime_catalog.rs: fn static_runtime_model_catalog *)
let static_runtime_model_catalog  () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider" ~file:"model-provider/src/amazon_bedrock/runtime_catalog.rs" ~name:"static_runtime_model_catalog" ~params:[] ~literals:[] ~numbers:[] ~calls:["static_model_catalog"; "into_iter"; "filter"; "as_str"; "with_capacity"; "len"; "for"; "clone"; "push"; "normalize_bundled_bedrock_catalog"]

(* model-provider/src/bearer_auth_provider.rs: fn for_test *)
let for_test ~token:token ~account_id:account_id () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider" ~file:"model-provider/src/bearer_auth_provider.rs" ~name:"for_test" ~params:[("token", token); ("account_id", account_id)] ~literals:[] ~numbers:[] ~calls:["map"]

(* model-provider/src/client_auth.rs: fn set_provider *)
let set_provider ~provider:provider () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider" ~file:"model-provider/src/client_auth.rs" ~name:"set_provider" ~params:[("provider", provider)] ~literals:["cannot replace credentials on a runtime-bound client"] ~numbers:[] ~calls:["to_string"]

(* model-provider/src/shared_state_test_support.rs: fn seed_gateway_auth *)
let seed_gateway_auth ~info:info ~primary:primary ~token:token () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider" ~file:"model-provider/src/shared_state_test_support.rs" ~name:"seed_gateway_auth" ~params:[("info", info); ("primary", primary); ("token", token)] ~literals:["expected gateway OAuth test configuration"; "gateway-test-passphrase"; "gateway test HTTP client"; "provider-oauth|"; "gateway credential ID"; "PROVIDER_OAUTH_{}"; "gateway test credential name"; "seed encrypted gateway credentials"; "secrets"; "create test credentials directory"; "gateway_oauth.json"; "parse test gateway tokens"] ~numbers:[] ~calls:["clone"; "runtime_config"; "new"; "to_string"; "http_client_factory"; "expect"; "credential_id"; "new_with_keyring_store_and_namespace"; "strip_prefix"; "to_ascii_uppercase"; "set"; "join"]

(* model-provider/src/workspace_routing.rs: fn with_session *)
let with_session ~session:session () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider" ~file:"model-provider/src/workspace_routing.rs" ~name:"with_session" ~params:[("session", session)] ~literals:[] ~numbers:[] ~calls:["new"]

(* model-provider-info/src/gateway_oauth.rs: enum GatewayOAuthDelivery *)
type gateway_o_auth_delivery =
  | Gateway_o_auth_delivery_Header of Codex_json.t
  | Gateway_o_auth_delivery_Cookie of Codex_json.t
let gateway_o_auth_delivery_variants = ["Header"; "Cookie"]

(* model-provider-info/src/gateway_oauth.rs: fn rejects_redirects *)
let rejects_redirects  () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider-info" ~file:"model-provider-info/src/gateway_oauth.rs" ~name:"rejects_redirects" ~params:[] ~literals:[] ~numbers:[] ~calls:["uses_credential_export"; "openai_delivery"; "is_some"]

(* model-provider-info/src/gateway_oauth.rs: fn requires_gateway_origin *)
let requires_gateway_origin  () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider-info" ~file:"model-provider-info/src/gateway_oauth.rs" ~name:"requires_gateway_origin" ~params:[] ~literals:[] ~numbers:[] ~calls:["delivery"; "is_authorization_bearer"; "uses_credential_export"]

(* model-provider-info/src/gateway_oauth.rs: fn uses_credential_export *)
let uses_credential_export  () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider-info" ~file:"model-provider-info/src/gateway_oauth.rs" ~name:"uses_credential_export" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* model-provider-info/src/lib.rs: struct ModelProviderInfo *)
type model_provider_info = {
  model_provider_info_name : Codex_json.t;
  model_provider_info_base_url : Codex_json.t;
  model_provider_info_model_catalog_url : Codex_json.t;
  model_provider_info_usage_url : Codex_json.t;
  model_provider_info_env_key : Codex_json.t;
  model_provider_info_env_key_instructions : Codex_json.t;
  model_provider_info_uthorization : Codex_json.t;
  model_provider_info_experimental_bearer_token : Codex_json.t;
  model_provider_info_auth : Codex_json.t;
  model_provider_info_gateway_oauth : Codex_json.t;
  model_provider_info_aws : Codex_json.t;
  model_provider_info_project_id : Codex_json.t;
  model_provider_info_location : Codex_json.t;
  model_provider_info_credential_file : Codex_json.t;
  model_provider_info_wire_api : Codex_json.t;
  model_provider_info_capabilities : Codex_json.t;
  model_provider_info_query_params : Codex_json.t;
  model_provider_info_http_headers : Codex_json.t;
  model_provider_info_env_http_headers : Codex_json.t;
  model_provider_info_request_max_retries : Codex_json.t;
  model_provider_info_stream_max_retries : Codex_json.t;
  model_provider_info_stream_idle_timeout_ms : Codex_json.t;
  model_provider_info_websocket_connect_timeout_ms : Codex_json.t;
  model_provider_info_requires_openai_auth : Codex_json.t;
  model_provider_info_supports_websockets : Codex_json.t;
  model_provider_info_supports_standalone_web_search : Codex_json.t;
  model_provider_info_include_internal_metadata : Codex_json.t;
}
let model_provider_info_make ~name ~base_url ~model_catalog_url ~usage_url ~env_key ~env_key_instructions ~uthorization ~experimental_bearer_token ~auth ~gateway_oauth ~aws ~project_id ~location ~credential_file ~wire_api ~capabilities ~query_params ~http_headers ~env_http_headers ~request_max_retries ~stream_max_retries ~stream_idle_timeout_ms ~websocket_connect_timeout_ms ~requires_openai_auth ~supports_websockets ~supports_standalone_web_search ~include_internal_metadata () = Codex_json.Obj [("name", name); ("base_url", base_url); ("model_catalog_url", model_catalog_url); ("usage_url", usage_url); ("env_key", env_key); ("env_key_instructions", env_key_instructions); ("uthorization", uthorization); ("experimental_bearer_token", experimental_bearer_token); ("auth", auth); ("gateway_oauth", gateway_oauth); ("aws", aws); ("project_id", project_id); ("location", location); ("credential_file", credential_file); ("wire_api", wire_api); ("capabilities", capabilities); ("query_params", query_params); ("http_headers", http_headers); ("env_http_headers", env_http_headers); ("request_max_retries", request_max_retries); ("stream_max_retries", stream_max_retries); ("stream_idle_timeout_ms", stream_idle_timeout_ms); ("websocket_connect_timeout_ms", websocket_connect_timeout_ms); ("requires_openai_auth", requires_openai_auth); ("supports_websockets", supports_websockets); ("supports_standalone_web_search", supports_standalone_web_search); ("include_internal_metadata", include_internal_metadata)]

(* model-provider-info/src/lib.rs: fn websocket_connect_timeout *)
let websocket_connect_timeout  () =
  Codex_provider_surface_semantics.apply ~crate:"model-provider-info" ~file:"model-provider-info/src/lib.rs" ~name:"websocket_connect_timeout" ~params:[] ~literals:[] ~numbers:[] ~calls:["map"; "unwrap_or"; "from_millis"]

(* model-provider-info/src/oauth_session.rs: enum OAuthCredentialsStore *)
type o_auth_credentials_store =
  | O_auth_credentials_store_Keyring of Codex_json.t
  | O_auth_credentials_store_File of Codex_json.t
let o_auth_credentials_store_variants = ["Keyring"; "File"]

(* model-provider-info/src/oauth_session.rs: struct OAuthSessionConfig *)
type o_auth_session_config = {
  o_auth_session_config_authorization_url : Codex_json.t;
  o_auth_session_config_token_url : Codex_json.t;
  o_auth_session_config_ption : Codex_json.t;
  o_auth_session_config_device_authorization_url : Codex_json.t;
  o_auth_session_config_client_id : Codex_json.t;
  o_auth_session_config_resource : Codex_json.t;
  o_auth_session_config_scopes : Codex_json.t;
  o_auth_session_config_redirect_port : Codex_json.t;
  o_auth_session_config_credentials_store : Codex_json.t;
}
let o_auth_session_config_make ~authorization_url ~token_url ~ption ~device_authorization_url ~client_id ~resource ~scopes ~redirect_port ~credentials_store () = Codex_json.Obj [("authorization_url", authorization_url); ("token_url", token_url); ("ption", ption); ("device_authorization_url", device_authorization_url); ("client_id", client_id); ("resource", resource); ("scopes", scopes); ("redirect_port", redirect_port); ("credentials_store", credentials_store)]

(* models-manager/src/cache.rs: struct FileModelsCache *)
type file_models_cache = {
  file_models_cache_cache_path : Codex_json.t;
  file_models_cache_cache_ttl : Codex_json.t;
}
let file_models_cache_make ~cache_path ~cache_ttl () = Codex_json.Obj [("cache_path", cache_path); ("cache_ttl", cache_ttl)]

(* models-manager/src/lookup.rs: struct LookupOutcome *)
type lookup_outcome = Codex_json.t
let lookup_outcome_make ~value () = value

(* models-manager/src/manager.rs: trait ModelsEndpointClient *)
let models_endpoint_client_methods = ["for_originator"; "identity"; "auth_requires_resolution"; "has_command_auth"; "uses_codex_backend"; "bundled_model_auth"; "supports_tool_search_fallback"; "supports_api_key_models"; "has_provider_api_key"; "supports_gateway_catalog"; "uses_api_key_auth"; "list_models"]
type models_endpoint_client = { models_endpoint_client_call : string -> Codex_json.t -> Codex_json.t }

(* models-manager/src/manager.rs: struct OpenAiModelsManager *)
type open_ai_models_manager = {
  open_ai_models_manager_originator_managers : Codex_json.t;
  open_ai_models_manager_remote_models : Codex_json.t;
  open_ai_models_manager_catalog_updates : Codex_json.t;
  open_ai_models_manager_settings : Codex_json.t;
  open_ai_models_manager_endpoint_client : Codex_json.t;
  open_ai_models_manager_catalog_source : Codex_json.t;
  open_ai_models_manager_auth_manager : Codex_json.t;
}
let open_ai_models_manager_make ~originator_managers ~remote_models ~catalog_updates ~settings ~endpoint_client ~catalog_source ~auth_manager () = Codex_json.Obj [("originator_managers", originator_managers); ("remote_models", remote_models); ("catalog_updates", catalog_updates); ("settings", settings); ("endpoint_client", endpoint_client); ("catalog_source", catalog_source); ("auth_manager", auth_manager)]

(* models-manager/src/manager.rs: struct StaticModelsManager *)
type static_models_manager = {
  static_models_manager_remote_models : Codex_json.t;
  static_models_manager_auth_manager : Codex_json.t;
  static_models_manager_origin : Codex_json.t;
}
let static_models_manager_make ~remote_models ~auth_manager ~origin () = Codex_json.Obj [("remote_models", remote_models); ("auth_manager", auth_manager); ("origin", origin)]

let codex_provider_census_login_registry =
  [
    ("login", "login/src/auth/agent_identity.rs", "struct", "ManagedChatGptAgentIdentityBinding", "managed_chat_gpt_agent_identity_binding");
    ("login", "login/src/auth/agent_identity.rs", "struct", "RetryableAgentIdentityRegistrationError", "retryable_agent_identity_registration_error");
    ("login", "login/src/auth/agent_identity.rs", "fn", "from_jwt", "from_jwt");
    ("login", "login/src/auth/agent_identity.rs", "fn", "is_retryable_io_registration_error", "is_retryable_io_registration_error");
    ("login", "login/src/auth/agent_identity.rs", "fn", "run_task_id", "run_task_id");
    ("login", "login/src/auth/change_state.rs", "fn", "same_login", "same_login");
    ("login", "login/src/auth/change_state.rs", "fn", "same_owner", "same_owner");
    ("login", "login/src/auth/manager.rs", "struct", "ApiKeyAuth", "api_key_auth");
    ("login", "login/src/auth/manager.rs", "trait", "AuthManagerConfig", "auth_manager_config");
    ("login", "login/src/auth/manager.rs", "struct", "AuthManagerInitializationError", "auth_manager_initialization_error");
    ("login", "login/src/auth/manager.rs", "struct", "AuthRuntimeConfig", "auth_runtime_config");
    ("login", "login/src/auth/manager.rs", "struct", "ChatgptAuthTokens", "chatgpt_auth_tokens");
    ("login", "login/src/auth/manager.rs", "trait", "ExternalAuth", "external_auth");
    ("login", "login/src/auth/manager.rs", "type", "ExternalAuthFuture", "external_auth_future");
    ("login", "login/src/auth/manager.rs", "struct", "ExternalAuthRefreshContext", "external_auth_refresh_context");
    ("login", "login/src/auth/manager.rs", "enum", "ExternalAuthRefreshReason", "external_auth_refresh_reason");
    ("login", "login/src/auth/manager.rs", "struct", "UnauthorizedRecoveryStepResult", "unauthorized_recovery_step_result");
    ("login", "login/src/auth/manager.rs", "enum", "WorkloadIdentityAccount", "workload_identity_account");
    ("login", "login/src/auth/manager.rs", "fn", "account_login_is_current", "account_login_is_current");
    ("login", "login/src/auth/manager.rs", "fn", "account_oauth_grant", "account_oauth_grant");
    ("login", "login/src/auth/manager.rs", "fn", "account_plan_type", "account_plan_type");
    ("login", "login/src/auth/manager.rs", "fn", "allowed_login_methods", "allowed_login_methods");
    ("login", "login/src/auth/manager.rs", "fn", "allows_auth", "allows_auth");
    ("login", "login/src/auth/manager.rs", "fn", "auth_change_receiver", "auth_change_receiver");
    ("login", "login/src/auth/manager.rs", "fn", "auth_change_state_for", "auth_change_state_for");
    ("login", "login/src/auth/manager.rs", "fn", "auth_change_state_receiver", "auth_change_state_receiver");
    ("login", "login/src/auth/manager.rs", "fn", "auth_state_changed", "auth_state_changed");
    ("login", "login/src/auth/manager.rs", "fn", "auth_with_http_client_factory", "auth_with_http_client_factory");
    ("login", "login/src/auth/manager.rs", "fn", "clear_external_auth", "clear_external_auth");
    ("login", "login/src/auth/manager.rs", "fn", "create_dummy_chatgpt_auth_for_testing", "create_dummy_chatgpt_auth_for_testing");
    ("login", "login/src/auth/manager.rs", "fn", "effective_chatgpt_workspaces", "effective_chatgpt_workspaces");
    ("login", "login/src/auth/manager.rs", "fn", "enforce_login_restrictions", "enforce_login_restrictions");
    ("login", "login/src/auth/manager.rs", "fn", "failed_reason", "failed_reason");
    ("login", "login/src/auth/manager.rs", "fn", "for_local_logout", "for_local_logout");
    ("login", "login/src/auth/manager.rs", "fn", "from_auth_for_testing", "from_auth_for_testing");
    ("login", "login/src/auth/manager.rs", "fn", "from_auth_for_testing_with_agent_identity_authapi_base_url", "from_auth_for_testing_with_agent_identity_authapi_base_url");
    ("login", "login/src/auth/manager.rs", "fn", "from_auth_for_testing_with_home", "from_auth_for_testing_with_home");
    ("login", "login/src/auth/manager.rs", "fn", "from_auth_storage", "from_auth_storage");
    ("login", "login/src/auth/manager.rs", "fn", "from_external_chatgpt_tokens", "from_external_chatgpt_tokens");
    ("login", "login/src/auth/manager.rs", "fn", "from_optional_auth_for_testing", "from_optional_auth_for_testing");
    ("login", "login/src/auth/manager.rs", "fn", "from_personal_access_token", "from_personal_access_token");
    ("login", "login/src/auth/manager.rs", "fn", "get_account_email", "get_account_email");
    ("login", "login/src/auth/manager.rs", "fn", "get_api_auth_mode", "get_api_auth_mode");
    ("login", "login/src/auth/manager.rs", "fn", "get_chatgpt_account_user_id", "get_chatgpt_account_user_id");
    ("login", "login/src/auth/manager.rs", "fn", "get_token_data", "get_token_data");
    ("login", "login/src/auth/manager.rs", "fn", "is_chatgpt_auth", "is_chatgpt_auth");
    ("login", "login/src/auth/manager.rs", "fn", "is_chatgpt_refresh_unsettled", "is_chatgpt_refresh_unsettled");
    ("login", "login/src/auth/manager.rs", "fn", "is_external_chatgpt_auth_active", "is_external_chatgpt_auth_active");
    ("login", "login/src/auth/manager.rs", "fn", "is_external_chatgpt_tokens", "is_external_chatgpt_tokens");
    ("login", "login/src/auth/manager.rs", "fn", "is_login_method_allowed", "is_login_method_allowed");
    ("login", "login/src/auth/manager.rs", "fn", "lease_account_oauth_grant", "lease_account_oauth_grant");
    ("login", "login/src/auth/manager.rs", "fn", "load_auth_dot_json", "load_auth_dot_json");
    ("login", "login/src/auth/manager.rs", "fn", "load_auth_with_cached_auth", "load_auth_with_cached_auth");
    ("login", "login/src/auth/manager.rs", "fn", "load_auth_with_modes", "load_auth_with_modes");
    ("login", "login/src/auth/manager.rs", "fn", "login_with_access_token", "login_with_access_token");
    ("login", "login/src/auth/manager.rs", "fn", "login_with_chatgpt_auth_tokens", "login_with_chatgpt_auth_tokens");
    ("login", "login/src/auth/manager.rs", "fn", "logout_with_inactive_accounts", "logout_with_inactive_accounts");
    ("login", "login/src/auth/manager.rs", "fn", "logout_with_revoke", "logout_with_revoke");
    ("login", "login/src/auth/manager.rs", "fn", "read_codex_api_key_from_env", "read_codex_api_key_from_env");
    ("login", "login/src/auth/manager.rs", "fn", "refresh_failure_for_auth", "refresh_failure_for_auth");
    ("login", "login/src/auth/manager.rs", "fn", "refresh_token_if_unchanged", "refresh_token_if_unchanged");
    ("login", "login/src/auth/manager.rs", "fn", "reload_with_cached_auth", "reload_with_cached_auth");
    ("login", "login/src/auth/manager.rs", "fn", "restrict_auth_modes", "restrict_auth_modes");
    ("login", "login/src/auth/manager.rs", "fn", "save_auth_with_policy", "save_auth_with_policy");
    ("login", "login/src/auth/manager.rs", "fn", "set_external_auth", "set_external_auth");
    ("login", "login/src/auth/manager.rs", "fn", "set_forced_chatgpt_workspace_id", "set_forced_chatgpt_workspace_id");
    ("login", "login/src/auth/manager.rs", "fn", "shared_for_auxiliary_client", "shared_for_auxiliary_client");
    ("login", "login/src/auth/manager.rs", "fn", "shared_from_auth_config", "shared_from_auth_config");
    ("login", "login/src/auth/manager.rs", "fn", "shared_from_auth_config_with_auth_modes", "shared_from_auth_config_with_auth_modes");
    ("login", "login/src/auth/manager.rs", "fn", "shared_from_config_with_auth_modes", "shared_from_config_with_auth_modes");
    ("login", "login/src/auth/manager.rs", "fn", "workload_identity_account", "login_workload_identity_account");
    ("login", "login/src/auth/manager/saved_accounts.rs", "struct", "AccountChangeSource", "account_change_source");
    ("login", "login/src/auth/manager/saved_accounts.rs", "fn", "begin_account_change", "begin_account_change");
    ("login", "login/src/auth/manager/saved_accounts.rs", "fn", "saved_document", "saved_document");
    ("login", "login/src/auth/manager/workspace_switching.rs", "struct", "WorkspaceLogin", "workspace_login");
    ("login", "login/src/auth/manager/workspace_switching.rs", "struct", "WorkspaceSwitch", "workspace_switch");
    ("login", "login/src/auth/manager/workspace_switching.rs", "fn", "workspace_login", "login_workspace_login");
    ("login", "login/src/auth/revoke.rs", "fn", "collect_logout_grant", "collect_logout_grant");
    ("login", "login/src/auth/storage.rs", "trait", "AuthStorageBackend", "auth_storage_backend");
    ("login", "login/src/auth/storage.rs", "struct", "FileAuthStorage", "file_auth_storage");
    ("login", "login/src/auth/storage.rs", "fn", "auth_storage_commit_guard", "auth_storage_commit_guard");
    ("login", "login/src/auth/storage.rs", "fn", "create_auth_storage", "create_auth_storage");
    ("login", "login/src/auth/storage.rs", "fn", "delete_file_if_exists", "delete_file_if_exists");
    ("login", "login/src/auth/storage.rs", "fn", "get_auth_file", "get_auth_file");
    ("login", "login/src/auth/storage.rs", "fn", "has_auth_material", "has_auth_material");
    ("login", "login/src/auth/storage.rs", "fn", "try_read_auth_json", "try_read_auth_json");
    ("login", "login/src/auth/storage/saved_sessions.rs", "type", "DocumentEdit", "document_edit");
    ("login", "login/src/auth/storage/saved_sessions.rs", "fn", "can_add", "can_add");
    ("login", "login/src/auth/storage/saved_sessions.rs", "fn", "login_mut", "login_mut");
    ("login", "login/src/auth/storage_commit.rs", "struct", "CommittedStorage", "committed_storage");
    ("login", "login/src/auth/storage_commit.rs", "fn", "compare_and_save", "compare_and_save");
    ("login", "login/src/auth/storage_commit.rs", "fn", "delete_for_logout", "delete_for_logout");
    ("login", "login/src/auth/storage_commit.rs", "fn", "edit_sessions", "edit_sessions");
    ("login", "login/src/auth/storage_commit.rs", "fn", "lock_for_write", "lock_for_write");
    ("login", "login/src/auth/storage_commit.rs", "fn", "rotate_grant", "rotate_grant");
    ("login", "login/src/auth/storage_commit.rs", "fn", "track_browser_source", "track_browser_source");
    ("login", "login/src/auth/storage_error.rs", "fn", "is_invalid_json", "is_invalid_json");
    ("login", "login/src/auth/storage_error.rs", "fn", "save_failure", "save_failure");
    ("login", "login/src/auth/storage_file.rs", "fn", "check_replaceable", "check_replaceable");
    ("login", "login/src/auth/storage_file.rs", "fn", "resolve_auth_file", "resolve_auth_file");
    ("login", "login/src/auth/storage_telemetry.rs", "fn", "load_for_sign_in", "load_for_sign_in");
    ("login", "login/src/auth/storage_telemetry.rs", "fn", "record_save_read_error", "record_save_read_error");
    ("login", "login/src/auth/workload_identity.rs", "struct", "WorkloadIdentityExternalAuth", "workload_identity_external_auth");
    ("login", "login/src/auth/workload_identity.rs", "fn", "from_process_config", "from_process_config");
    ("login", "login/src/oauth/authorization.rs", "struct", "CallbackParameters", "callback_parameters");
    ("login", "login/src/oauth/client.rs", "struct", "OAuthClient", "o_auth_client");
    ("login", "login/src/oauth_session_callback.rs", "struct", "CallbackListener", "callback_listener");
    ("login", "login/src/oauth_session_login.rs", "struct", "OAuthSessionStatusSnapshot", "o_auth_session_status_snapshot");
    ("login", "login/src/oauth_session_login.rs", "fn", "login_required_error", "login_required_error");
    ("login", "login/src/oauth_session_login.rs", "fn", "publish_status", "publish_status");
    ("login", "login/src/oauth_session_request.rs", "struct", "OAuthSessionRequest", "o_auth_session_request");
    ("login", "login/src/oauth_session_request.rs", "fn", "is_recovering", "is_recovering");
    ("login", "login/src/oauth_session_storage.rs", "enum", "OAuthSessionStorage", "o_auth_session_storage");
    ("login", "login/src/oauth_session_token.rs", "fn", "into_stored", "into_stored");
    ("model-provider", "model-provider/src/amazon_bedrock/auth.rs", "enum", "BedrockAuthMethod", "bedrock_auth_method");
    ("model-provider", "model-provider/src/amazon_bedrock/auth.rs", "fn", "bearer_token_region", "bearer_token_region");
    ("model-provider", "model-provider/src/amazon_bedrock/auth.rs", "fn", "resolve_auth_method", "resolve_auth_method");
    ("model-provider", "model-provider/src/amazon_bedrock/catalog.rs", "fn", "normalize_bedrock_catalog", "normalize_bedrock_catalog");
    ("model-provider", "model-provider/src/amazon_bedrock/catalog.rs", "fn", "static_gov_model_catalog", "static_gov_model_catalog");
    ("model-provider", "model-provider/src/amazon_bedrock/credential_export.rs", "struct", "CredentialExportRefresh", "credential_export_refresh");
    ("model-provider", "model-provider/src/amazon_bedrock/credential_export.rs", "fn", "begin_refresh", "begin_refresh");
    ("model-provider", "model-provider/src/amazon_bedrock/mantle.rs", "fn", "bedrock_mantle_runtime_base_url", "bedrock_mantle_runtime_base_url");
    ("model-provider", "model-provider/src/amazon_bedrock/mantle.rs", "fn", "region_from_config", "region_from_config");
    ("model-provider", "model-provider/src/amazon_bedrock/runtime_catalog.rs", "fn", "static_runtime_model_catalog", "static_runtime_model_catalog");
    ("model-provider", "model-provider/src/bearer_auth_provider.rs", "fn", "for_test", "for_test");
    ("model-provider", "model-provider/src/client_auth.rs", "fn", "set_provider", "set_provider");
    ("model-provider", "model-provider/src/shared_state_test_support.rs", "fn", "seed_gateway_auth", "seed_gateway_auth");
    ("model-provider", "model-provider/src/workspace_routing.rs", "fn", "with_session", "with_session");
    ("model-provider-info", "model-provider-info/src/gateway_oauth.rs", "enum", "GatewayOAuthDelivery", "gateway_o_auth_delivery");
    ("model-provider-info", "model-provider-info/src/gateway_oauth.rs", "fn", "rejects_redirects", "rejects_redirects");
    ("model-provider-info", "model-provider-info/src/gateway_oauth.rs", "fn", "requires_gateway_origin", "requires_gateway_origin");
    ("model-provider-info", "model-provider-info/src/gateway_oauth.rs", "fn", "uses_credential_export", "uses_credential_export");
    ("model-provider-info", "model-provider-info/src/lib.rs", "struct", "ModelProviderInfo", "model_provider_info");
    ("model-provider-info", "model-provider-info/src/lib.rs", "fn", "websocket_connect_timeout", "websocket_connect_timeout");
    ("model-provider-info", "model-provider-info/src/oauth_session.rs", "enum", "OAuthCredentialsStore", "o_auth_credentials_store");
    ("model-provider-info", "model-provider-info/src/oauth_session.rs", "struct", "OAuthSessionConfig", "o_auth_session_config");
    ("models-manager", "models-manager/src/cache.rs", "struct", "FileModelsCache", "file_models_cache");
    ("models-manager", "models-manager/src/lookup.rs", "struct", "LookupOutcome", "lookup_outcome");
    ("models-manager", "models-manager/src/manager.rs", "trait", "ModelsEndpointClient", "models_endpoint_client");
    ("models-manager", "models-manager/src/manager.rs", "struct", "OpenAiModelsManager", "open_ai_models_manager");
    ("models-manager", "models-manager/src/manager.rs", "struct", "StaticModelsManager", "static_models_manager");
  ]
let codex_provider_census_login_registry_count = 141
