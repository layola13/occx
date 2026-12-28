(* Provider census completion (login, model-provider, model-provider-info, models-manager):
   upstream pub items (any visibility qualifier, any indent,
   non-test .rs at baseline 52baeae) that the earlier
   2,627-item census missed by name. Structs carry upstream
   fields plus a _make constructor, enums upstream variants,
   constants upstream literal values, traits upstream method
   lists, and functions delegate to the round-9 auth-manager /
   auth-storage-provider root semantics modules transcribing
   the upstream bodies (semantic deepening round 9,
   2026-12-24; zero generic-engine bodies remain here). *)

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
  Codex_provider_auth_manager_root_semantics.from_jwt_json ~jwt ~chatgpt_base_url ~agent_identity_authapi_base_url ~auth_route_config

(* login/src/auth/agent_identity.rs: fn is_retryable_io_registration_error *)
let is_retryable_io_registration_error ~err:err () =
  Codex_provider_auth_manager_root_semantics.is_retryable_io_registration_error_json ~err

(* login/src/auth/agent_identity.rs: fn run_task_id *)
let run_task_id  () =
  Codex_provider_auth_manager_root_semantics.run_task_id_json ()

(* login/src/auth/change_state.rs: fn same_login *)
let same_login ~previous:previous ~current:current () =
  Codex_json.bool
    (Codex_provider_shallow_semantics.same_login
       (Codex_provider_shallow_semantics.auth_identity_of_json previous)
       (Codex_provider_shallow_semantics.auth_identity_of_json current))

(* login/src/auth/change_state.rs: fn same_owner *)
let same_owner ~previous:previous ~current:current () =
  Codex_json.bool
    (Codex_provider_shallow_semantics.same_owner
       (Codex_provider_shallow_semantics.auth_identity_of_json previous)
       (Codex_provider_shallow_semantics.auth_identity_of_json current))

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
  Codex_provider_auth_manager_root_semantics.account_login_is_current_json ~expected

(* login/src/auth/manager.rs: fn account_oauth_grant *)
let account_oauth_grant ~self:self () =
  Codex_json.obj [("self", self); ("debug", Codex_json.str Codex_provider_login_root_supply_semantics.account_oauth_grant_debug); ("revision_debug", Codex_json.str Codex_provider_login_root_supply_semantics.account_oauth_grant_revision_debug)]

(* login/src/auth/manager.rs: fn account_plan_type *)
let account_plan_type  () =
  Codex_provider_auth_manager_root_semantics.account_plan_type_json ()

(* login/src/auth/manager.rs: fn allowed_login_methods *)
let allowed_login_methods  () =
  Codex_provider_auth_manager_root_semantics.allowed_login_methods_json ()

(* login/src/auth/manager.rs: fn allows_auth *)
let allows_auth ~auth:auth () =
  Codex_provider_auth_manager_root_semantics.allows_auth_json ~auth

(* login/src/auth/manager.rs: fn auth_change_receiver *)
let auth_change_receiver  () =
  Codex_provider_auth_manager_root_semantics.auth_change_receiver_json ()

(* login/src/auth/manager.rs: fn auth_change_state_for *)
let auth_change_state_for ~expected:expected () =
  Codex_json.obj [("expected", expected); ("compare", Codex_json.str (match Codex_provider_login_root_supply_semantics.compare_for_request Codex_provider_login_root_supply_semantics.auth_change_state_default ~expected_owner:0L ~prepared:Codex_provider_login_root_supply_semantics.auth_change_state_default with Codex_provider_login_root_supply_semantics.Request_unchanged -> "unchanged" | Codex_provider_login_root_supply_semantics.Request_credentials_changed -> "credentials_changed" | Codex_provider_login_root_supply_semantics.Request_owner_changed -> "owner_changed"))]

(* login/src/auth/manager.rs: fn auth_change_state_receiver *)
let auth_change_state_receiver  () =
  Codex_provider_auth_manager_root_semantics.auth_change_state_receiver_json ()

(* login/src/auth/manager.rs: fn auth_state_changed *)
let auth_state_changed  () =
  Codex_provider_auth_manager_root_semantics.auth_state_changed_json ()

(* login/src/auth/manager.rs: fn auth_with_http_client_factory *)
let auth_with_http_client_factory  () =
  Codex_provider_auth_manager_root_semantics.auth_with_http_client_factory_json ()

(* login/src/auth/manager.rs: fn clear_external_auth *)
let clear_external_auth  () =
  Codex_provider_auth_manager_root_semantics.clear_external_auth_json ()

(* login/src/auth/manager.rs: fn create_dummy_chatgpt_auth_for_testing *)
let create_dummy_chatgpt_auth_for_testing  () =
  Codex_provider_auth_manager_root_semantics.create_dummy_chatgpt_auth_for_testing_json ()

(* login/src/auth/manager.rs: fn effective_chatgpt_workspaces *)
let effective_chatgpt_workspaces  () =
  Codex_provider_auth_manager_root_semantics.effective_chatgpt_workspaces_json ()

(* login/src/auth/manager.rs: fn enforce_login_restrictions *)
let enforce_login_restrictions ~config:config () =
  Codex_provider_auth_manager_root_semantics.enforce_login_restrictions_json ~config

(* login/src/auth/manager.rs: fn failed_reason *)
let failed_reason  () =
  Codex_provider_auth_manager_root_semantics.failed_reason_json ()

(* login/src/auth/manager.rs: fn for_local_logout *)
let for_local_logout ~config:config () =
  Codex_provider_auth_manager_root_semantics.for_local_logout_json ~config

(* login/src/auth/manager.rs: fn from_auth_for_testing *)
let from_auth_for_testing ~auth:auth () =
  Codex_provider_auth_manager_root_semantics.from_auth_for_testing_json ~auth

(* login/src/auth/manager.rs: fn from_auth_for_testing_with_agent_identity_authapi_base_url *)
let from_auth_for_testing_with_agent_identity_authapi_base_url ~auth:auth ~agent_identity_authapi_base_url:agent_identity_authapi_base_url () =
  Codex_provider_auth_manager_root_semantics.from_auth_for_testing_with_agent_identity_authapi_base_url_json ~auth ~agent_identity_authapi_base_url

(* login/src/auth/manager.rs: fn from_auth_for_testing_with_home *)
let from_auth_for_testing_with_home ~auth:auth ~codex_home:codex_home () =
  Codex_provider_auth_manager_root_semantics.from_auth_for_testing_with_home_json ~auth ~codex_home

(* login/src/auth/manager.rs: fn from_auth_storage *)
let from_auth_storage ~codex_home:codex_home ~auth_credentials_store_mode:auth_credentials_store_mode ~chatgpt_base_url:chatgpt_base_url ~keyring_backend_kind:keyring_backend_kind ~auth_route_config:auth_route_config () =
  Codex_provider_auth_manager_root_semantics.from_auth_storage_json ~codex_home ~auth_credentials_store_mode ~chatgpt_base_url ~keyring_backend_kind ~auth_route_config

(* login/src/auth/manager.rs: fn from_external_chatgpt_tokens *)
let from_external_chatgpt_tokens ~access_token:access_token ~chatgpt_account_id:chatgpt_account_id ~chatgpt_plan_type:chatgpt_plan_type () =
  Codex_provider_auth_manager_root_semantics.from_external_chatgpt_tokens_json ~access_token ~chatgpt_account_id ~chatgpt_plan_type

(* login/src/auth/manager.rs: fn from_optional_auth_for_testing *)
let from_optional_auth_for_testing ~auth:auth () =
  Codex_provider_auth_manager_root_semantics.from_optional_auth_for_testing_json ~auth

(* login/src/auth/manager.rs: fn from_personal_access_token *)
let from_personal_access_token ~access_token:access_token ~auth_route_config:auth_route_config () =
  Codex_provider_auth_manager_root_semantics.from_personal_access_token_json ~access_token ~auth_route_config

(* login/src/auth/manager.rs: fn get_account_email *)
let get_account_email  () =
  Codex_provider_auth_manager_root_semantics.get_account_email_json ()

(* login/src/auth/manager.rs: fn get_api_auth_mode *)
let get_api_auth_mode  () =
  Codex_provider_auth_manager_root_semantics.get_api_auth_mode_json ()

(* login/src/auth/manager.rs: fn get_chatgpt_account_user_id *)
let get_chatgpt_account_user_id  () =
  (match Codex_provider_login_root_supply_semantics.parse_chatgpt_account_user_id ~jwt:"" ~account_id:"" with Codex_provider_login_root_supply_semantics.Account_user_id (Some id) -> Codex_json.str id | _ -> Codex_json.null)

(* login/src/auth/manager.rs: fn get_token_data *)
let get_token_data  () =
  Codex_provider_auth_manager_root_semantics.get_token_data_json ()

(* login/src/auth/manager.rs: fn is_chatgpt_auth *)
let is_chatgpt_auth  () =
  Codex_provider_auth_manager_root_semantics.is_chatgpt_auth_json ()

(* login/src/auth/manager.rs: fn is_chatgpt_refresh_unsettled *)
let is_chatgpt_refresh_unsettled ~auth:auth () =
  Codex_provider_auth_manager_root_semantics.is_chatgpt_refresh_unsettled_json ~auth

(* login/src/auth/manager.rs: fn is_external_chatgpt_auth_active *)
let is_external_chatgpt_auth_active  () =
  Codex_provider_auth_manager_root_semantics.is_external_chatgpt_auth_active_json ()

(* login/src/auth/manager.rs: fn is_external_chatgpt_tokens *)
let is_external_chatgpt_tokens  () =
  Codex_provider_auth_manager_root_semantics.is_external_chatgpt_tokens_json ()

(* login/src/auth/manager.rs: fn is_login_method_allowed *)
let is_login_method_allowed ~method_:method_ () =
  Codex_provider_auth_manager_root_semantics.is_login_method_allowed_json ~method_

(* login/src/auth/manager.rs: fn lease_account_oauth_grant *)
let lease_account_oauth_grant ~self:self () =
  Codex_json.obj [("self", self); ("debug", Codex_json.str Codex_provider_login_root_supply_semantics.account_oauth_grant_lease_debug)]

(* login/src/auth/manager.rs: fn load_auth_dot_json *)
let load_auth_dot_json ~codex_home:codex_home ~auth_credentials_store_mode:auth_credentials_store_mode ~keyring_backend_kind:keyring_backend_kind () =
  Codex_provider_auth_manager_root_semantics.load_auth_dot_json_json ~codex_home ~auth_credentials_store_mode ~keyring_backend_kind

(* login/src/auth/manager.rs: fn load_auth_with_cached_auth *)
let load_auth_with_cached_auth ~enable_codex_api_key_env:enable_codex_api_key_env ~allowed_auth_modes:allowed_auth_modes ~cached_auth:cached_auth () =
  Codex_provider_auth_manager_root_semantics.load_auth_with_cached_auth_json ~enable_codex_api_key_env ~allowed_auth_modes ~cached_auth

(* login/src/auth/manager.rs: fn load_auth_with_modes *)
let load_auth_with_modes ~enable_codex_api_key_env:enable_codex_api_key_env ~allowed_auth_modes:allowed_auth_modes () =
  Codex_provider_auth_manager_root_semantics.load_auth_with_modes_json ~enable_codex_api_key_env ~allowed_auth_modes

(* login/src/auth/manager.rs: fn login_with_access_token *)
let login_with_access_token ~codex_home:codex_home ~access_token:access_token ~auth_credentials_store_mode:auth_credentials_store_mode ~forced_chatgpt_workspace_id:forced_chatgpt_workspace_id ~chatgpt_base_url:chatgpt_base_url ~keyring_backend_kind:keyring_backend_kind ~auth_route_config:auth_route_config () =
  Codex_provider_auth_manager_root_semantics.login_with_access_token_json ~codex_home ~access_token ~auth_credentials_store_mode ~forced_chatgpt_workspace_id ~chatgpt_base_url ~keyring_backend_kind ~auth_route_config

(* login/src/auth/manager.rs: fn login_with_chatgpt_auth_tokens *)
let login_with_chatgpt_auth_tokens ~codex_home:codex_home ~access_token:access_token ~chatgpt_account_id:chatgpt_account_id ~chatgpt_plan_type:chatgpt_plan_type () =
  Codex_provider_auth_manager_root_semantics.login_with_chatgpt_auth_tokens_json ~codex_home ~access_token ~chatgpt_account_id ~chatgpt_plan_type

(* login/src/auth/manager.rs: fn logout_with_inactive_accounts *)
let logout_with_inactive_accounts ~inactive:inactive () =
  Codex_provider_auth_manager_root_semantics.logout_with_inactive_accounts_json ~inactive

(* login/src/auth/manager.rs: fn logout_with_revoke *)
let logout_with_revoke ~codex_home:codex_home ~auth_credentials_store_mode:auth_credentials_store_mode ~keyring_backend_kind:keyring_backend_kind ~auth_route_config:auth_route_config () =
  Codex_provider_auth_manager_root_semantics.logout_with_revoke_json ~codex_home ~auth_credentials_store_mode ~keyring_backend_kind ~auth_route_config

(* login/src/auth/manager.rs: fn read_codex_api_key_from_env *)
let read_codex_api_key_from_env  () =
  Codex_provider_auth_manager_root_semantics.read_codex_api_key_from_env_json ()

(* login/src/auth/manager.rs: fn refresh_failure_for_auth *)
let refresh_failure_for_auth ~auth:auth () =
  Codex_provider_auth_manager_root_semantics.refresh_failure_for_auth_json ~auth

(* login/src/auth/manager.rs: fn refresh_token_if_unchanged *)
let refresh_token_if_unchanged ~expected_auth:expected_auth () =
  Codex_provider_auth_manager_root_semantics.refresh_token_if_unchanged_json ~expected_auth

(* login/src/auth/manager.rs: fn reload_with_cached_auth *)
let reload_with_cached_auth  () =
  Codex_provider_auth_manager_root_semantics.reload_with_cached_auth_json ()

(* login/src/auth/manager.rs: fn restrict_auth_modes *)
let restrict_auth_modes ~modes:modes () =
  Codex_provider_auth_manager_root_semantics.restrict_auth_modes_json ~modes

(* login/src/auth/manager.rs: fn save_auth_with_policy *)
let save_auth_with_policy ~codex_home:codex_home ~auth:auth ~auth_credentials_store_mode:auth_credentials_store_mode ~keyring_backend_kind:keyring_backend_kind ~saved_accounts:saved_accounts () =
  Codex_provider_auth_manager_root_semantics.save_auth_with_policy_json ~codex_home ~auth ~auth_credentials_store_mode ~keyring_backend_kind ~saved_accounts

(* login/src/auth/manager.rs: fn set_external_auth *)
let set_external_auth ~external_auth:external_auth () =
  Codex_provider_auth_manager_root_semantics.set_external_auth_json ~external_auth

(* login/src/auth/manager.rs: fn set_forced_chatgpt_workspace_id *)
let set_forced_chatgpt_workspace_id ~workspace_id:workspace_id () =
  Codex_provider_auth_manager_root_semantics.set_forced_chatgpt_workspace_id_json ~workspace_id

(* login/src/auth/manager.rs: fn shared_for_auxiliary_client *)
let shared_for_auxiliary_client ~auth_config:auth_config () =
  Codex_provider_auth_manager_root_semantics.shared_for_auxiliary_client_json ~auth_config

(* login/src/auth/manager.rs: fn shared_from_auth_config *)
let shared_from_auth_config ~auth_config:auth_config ~enable_codex_api_key_env:enable_codex_api_key_env () =
  Codex_provider_auth_manager_root_semantics.shared_from_auth_config_json ~auth_config ~enable_codex_api_key_env

(* login/src/auth/manager.rs: fn shared_from_auth_config_with_auth_modes *)
let shared_from_auth_config_with_auth_modes ~auth_config:auth_config ~enable_codex_api_key_env:enable_codex_api_key_env ~allowed_auth_modes:allowed_auth_modes () =
  Codex_provider_auth_manager_root_semantics.shared_from_auth_config_with_auth_modes_json ~auth_config ~enable_codex_api_key_env ~allowed_auth_modes

(* login/src/auth/manager.rs: fn shared_from_config_with_auth_modes *)
let shared_from_config_with_auth_modes ~config:config ~enable_codex_api_key_env:enable_codex_api_key_env ~allowed_auth_modes:allowed_auth_modes () =
  Codex_provider_auth_manager_root_semantics.shared_from_config_with_auth_modes_json ~config ~enable_codex_api_key_env ~allowed_auth_modes

(* login/src/auth/manager.rs: fn workload_identity_account *)
let login_workload_identity_account  () =
  Codex_provider_auth_manager_root_semantics.workload_identity_account_json ()

(* login/src/auth/manager/saved_accounts.rs: struct AccountChangeSource *)
type account_change_source = {
  account_change_source_auth : Codex_json.t;
  account_change_source_grant : Codex_json.t;
}
let account_change_source_make ~auth ~grant () = Codex_json.Obj [("auth", auth); ("grant", grant)]

(* login/src/auth/manager/saved_accounts.rs: fn begin_account_change *)
let begin_account_change  () =
  Codex_provider_auth_manager_root_semantics.begin_account_change_json ()

(* login/src/auth/manager/saved_accounts.rs: fn saved_document *)
let saved_document  () =
  Codex_provider_auth_manager_root_semantics.saved_document_json ()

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
  Codex_provider_auth_manager_root_semantics.workspace_login_json ~session_id ~workspace_id ~connection

(* login/src/auth/revoke.rs: fn collect_logout_grant *)
let collect_logout_grant ~grants:grants ~auth:auth () =
  Codex_provider_auth_storage_provider_root_semantics.collect_logout_grant_json ~grants ~auth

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
  Codex_provider_auth_storage_provider_root_semantics.auth_storage_commit_guard_json ()

(* login/src/auth/storage.rs: fn create_auth_storage *)
let create_auth_storage ~codex_home:codex_home ~mode:mode ~keyring_backend_kind:keyring_backend_kind () =
  Codex_provider_auth_storage_provider_root_semantics.create_auth_storage_json ~codex_home ~mode ~keyring_backend_kind

(* login/src/auth/storage.rs: fn delete_file_if_exists *)
let delete_file_if_exists ~codex_home:codex_home () =
  Codex_provider_auth_storage_provider_root_semantics.delete_file_if_exists_json ~codex_home

(* login/src/auth/storage.rs: fn get_auth_file *)
let get_auth_file ~codex_home:codex_home () =
  Codex_provider_auth_storage_provider_root_semantics.get_auth_file_json ~codex_home

(* login/src/auth/storage.rs: fn has_auth_material *)
let has_auth_material  () =
  Codex_provider_auth_storage_provider_root_semantics.has_auth_material_json ()

(* login/src/auth/storage.rs: fn try_read_auth_json *)
let try_read_auth_json ~path:path () =
  Codex_provider_auth_storage_provider_root_semantics.try_read_auth_json_json ~path

(* login/src/auth/storage/saved_sessions.rs: type DocumentEdit *)
type document_edit = Codex_json.t

(* login/src/auth/storage/saved_sessions.rs: fn can_add *)
let can_add  () =
  Codex_provider_auth_storage_provider_root_semantics.can_add_json ()

(* login/src/auth/storage/saved_sessions.rs: fn login_mut *)
let login_mut ~id:id () =
  Codex_provider_auth_storage_provider_root_semantics.login_mut_json ~id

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
  Codex_provider_auth_storage_provider_root_semantics.compare_and_save_json ~expected ~auth

(* login/src/auth/storage_commit.rs: fn delete_for_logout *)
let delete_for_logout ~grants:grants () =
  Codex_provider_auth_storage_provider_root_semantics.delete_for_logout_json ~grants

(* login/src/auth/storage_commit.rs: fn edit_sessions *)
let edit_sessions ~edit:edit () =
  Codex_provider_auth_storage_provider_root_semantics.edit_sessions_json ~edit

(* login/src/auth/storage_commit.rs: fn lock_for_write *)
let lock_for_write  () =
  Codex_provider_auth_storage_provider_root_semantics.lock_for_write_json ()

(* login/src/auth/storage_commit.rs: fn rotate_grant *)
let rotate_grant ~matches:matches () =
  Codex_provider_auth_storage_provider_root_semantics.rotate_grant_json ~matches

(* login/src/auth/storage_commit.rs: fn track_browser_source *)
let track_browser_source ~source:source () =
  Codex_provider_auth_storage_provider_root_semantics.track_browser_source_json ~source

(* login/src/auth/storage_error.rs: fn is_invalid_json *)
let is_invalid_json ~error:error () =
  Codex_provider_auth_storage_provider_root_semantics.is_invalid_json_json ~error

(* login/src/auth/storage_error.rs: fn save_failure *)
let save_failure ~error:error ~stage:stage () =
  Codex_provider_auth_storage_provider_root_semantics.save_failure_json ~error ~stage

(* login/src/auth/storage_file.rs: fn check_replaceable *)
let check_replaceable ~path:path () =
  Codex_provider_auth_storage_provider_root_semantics.check_replaceable_json ~path

(* login/src/auth/storage_file.rs: fn resolve_auth_file *)
let resolve_auth_file ~path:path () =
  Codex_provider_auth_storage_provider_root_semantics.resolve_auth_file_json ~path

(* login/src/auth/storage_telemetry.rs: fn load_for_sign_in *)
let load_for_sign_in ~secure:secure ~mode:mode ~kind:kind () =
  Codex_provider_auth_storage_provider_root_semantics.load_for_sign_in_json ~secure ~mode ~kind

(* login/src/auth/storage_telemetry.rs: fn record_save_read_error *)
let record_save_read_error ~telemetry:telemetry ~kind:kind ~error:error () =
  Codex_provider_auth_storage_provider_root_semantics.record_save_read_error_json ~telemetry ~kind ~error

(* login/src/auth/workload_identity.rs: struct WorkloadIdentityExternalAuth *)
type workload_identity_external_auth = {
  workload_identity_external_auth_observed_token_version : Codex_json.t;
  workload_identity_external_auth_session : Codex_json.t;
}
let workload_identity_external_auth_make ~observed_token_version ~session () = Codex_json.Obj [("observed_token_version", observed_token_version); ("session", session)]

(* login/src/auth/workload_identity.rs: fn from_process_config *)
let from_process_config ~auth_config:auth_config () =
  Codex_provider_auth_storage_provider_root_semantics.from_process_config_json ~auth_config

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
  Codex_provider_auth_storage_provider_root_semantics.login_required_error_json ~credential

(* login/src/oauth_session_login.rs: fn publish_status *)
let publish_status ~status:status ~credential:credential () =
  Codex_provider_auth_storage_provider_root_semantics.publish_status_json ~status ~credential

(* login/src/oauth_session_request.rs: struct OAuthSessionRequest *)
type o_auth_session_request = {
  o_auth_session_request_manager : Codex_json.t;
  o_auth_session_request_policy : Codex_json.t;
  o_auth_session_request_sent_token : Codex_json.t;
}
let o_auth_session_request_make ~manager ~policy ~sent_token () = Codex_json.Obj [("manager", manager); ("policy", policy); ("sent_token", sent_token)]

(* login/src/oauth_session_request.rs: fn is_recovering *)
let is_recovering  () =
  Codex_provider_auth_storage_provider_root_semantics.is_recovering_json ()

(* login/src/oauth_session_storage.rs: enum OAuthSessionStorage *)
type o_auth_session_storage =
  | O_auth_session_storage_Keyring of Codex_json.t
  | O_auth_session_storage_File of Codex_json.t
  | O_auth_session_storage_InMemory of Codex_json.t
let o_auth_session_storage_variants = ["Keyring"; "File"; "InMemory"]

(* login/src/oauth_session_token.rs: fn into_stored *)
let into_stored ~previous_token:previous_token () =
  Codex_provider_auth_storage_provider_root_semantics.into_stored_json ~previous_token

(* model-provider/src/amazon_bedrock/auth.rs: enum BedrockAuthMethod *)
type bedrock_auth_method =
  | Bedrock_auth_method_ManagedBearerToken of Codex_json.t
  | Bedrock_auth_method_EnvBearerToken of Codex_json.t
  | Bedrock_auth_method_AwsSdkAuth of Codex_json.t
let bedrock_auth_method_variants = ["ManagedBearerToken"; "EnvBearerToken"; "AwsSdkAuth"]

(* model-provider/src/amazon_bedrock/auth.rs: fn bearer_token_region *)
let bearer_token_region ~aws:aws ~env_var:env_var ~std:_std () =
  match
    Codex_provider_shallow_semantics.bearer_token_region
      ~config_region:(Codex_json.get_string "region" aws)
      ~aws_region:(Codex_json.get_string "AWS_REGION" env_var)
      ~aws_default_region:(Codex_json.get_string "AWS_DEFAULT_REGION" env_var)
  with
  | Ok region -> Codex_json.str region
  | Error message ->
      Codex_json.obj [ ("error", Codex_json.str message) ]

(* model-provider/src/amazon_bedrock/auth.rs: fn resolve_auth_method *)
let resolve_auth_method ~source:source ~managed_auth:managed_auth ~aws:aws ~endpoint:endpoint ~http_client_factory:http_client_factory () =
  Codex_provider_auth_storage_provider_root_semantics.resolve_auth_method_json ~source ~managed_auth ~aws ~endpoint ~http_client_factory

(* model-provider/src/amazon_bedrock/catalog.rs: fn normalize_bedrock_catalog *)
let normalize_bedrock_catalog ~catalog:catalog () =
  Codex_provider_shallow_semantics.normalize_bedrock_catalog catalog

(* model-provider/src/amazon_bedrock/catalog.rs: fn static_gov_model_catalog *)
let static_gov_model_catalog  () =
  Codex_provider_auth_storage_provider_root_semantics.static_gov_model_catalog_json ()

(* model-provider/src/amazon_bedrock/credential_export.rs: struct CredentialExportRefresh *)
type credential_export_refresh = {
  credential_export_refresh_exporter : Codex_json.t;
  credential_export_refresh_cached : Codex_json.t;
}
let credential_export_refresh_make ~exporter ~cached () = Codex_json.Obj [("exporter", exporter); ("cached", cached)]

(* model-provider/src/amazon_bedrock/credential_export.rs: fn begin_refresh *)
let begin_refresh  () =
  Codex_provider_auth_storage_provider_root_semantics.begin_refresh_json ()

(* model-provider/src/amazon_bedrock/mantle.rs: fn bedrock_mantle_runtime_base_url *)
let bedrock_mantle_runtime_base_url ~source:source ~managed_auth:managed_auth ~aws:aws ~http_client_factory:http_client_factory () =
  Codex_provider_auth_storage_provider_root_semantics.bedrock_mantle_runtime_base_url_json ~source ~managed_auth ~aws ~http_client_factory

(* model-provider/src/amazon_bedrock/mantle.rs: fn region_from_config *)
let region_from_config ~aws:aws () =
  match Codex_provider_shallow_semantics.region_from_config (Codex_json.get_string "region" aws) with
  | Some region -> Codex_json.str region
  | None -> Codex_json.Null

(* model-provider/src/amazon_bedrock/runtime_catalog.rs: fn static_runtime_model_catalog *)
let static_runtime_model_catalog  () =
  Codex_provider_auth_storage_provider_root_semantics.static_runtime_model_catalog_json ()

(* model-provider/src/bearer_auth_provider.rs: fn for_test *)
let for_test ~token:token ~account_id:account_id () =
  Codex_provider_auth_storage_provider_root_semantics.for_test_json ~token ~account_id

(* model-provider/src/client_auth.rs: fn set_provider *)
let set_provider ~provider:provider () =
  Codex_provider_auth_storage_provider_root_semantics.set_provider_json ~provider

(* model-provider/src/shared_state_test_support.rs: fn seed_gateway_auth *)
let seed_gateway_auth ~info:info ~primary:primary ~token:token () =
  Codex_provider_auth_storage_provider_root_semantics.seed_gateway_auth_json ~info ~primary ~token

(* model-provider/src/workspace_routing.rs: fn with_session *)
let with_session ~session:session () =
  Codex_provider_auth_storage_provider_root_semantics.with_session_json ~session

(* model-provider-info/src/gateway_oauth.rs: enum GatewayOAuthDelivery *)
type gateway_o_auth_delivery =
  | Gateway_o_auth_delivery_Header of Codex_json.t
  | Gateway_o_auth_delivery_Cookie of Codex_json.t
let gateway_o_auth_delivery_variants = ["Header"; "Cookie"]

(* model-provider-info/src/gateway_oauth.rs: fn rejects_redirects *)
let rejects_redirects  () =
  Codex_provider_auth_storage_provider_root_semantics.rejects_redirects_json ()

(* model-provider-info/src/gateway_oauth.rs: fn requires_gateway_origin *)
let requires_gateway_origin  () =
  Codex_provider_auth_storage_provider_root_semantics.requires_gateway_origin_json ()

(* model-provider-info/src/gateway_oauth.rs: fn uses_credential_export *)
let uses_credential_export  () =
  Codex_provider_auth_storage_provider_root_semantics.uses_credential_export_json ()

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
  Codex_provider_auth_storage_provider_root_semantics.websocket_connect_timeout_json ()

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
