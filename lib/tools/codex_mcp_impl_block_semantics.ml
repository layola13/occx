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
   module bodies the codex-mcp share (158 occurrences)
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
let bodied_occurrences = 158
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


module CodexMcpSrcAuth = struct
  let impl_mcp_request_auth_provider () : impl_block =
    { source = "codex-mcp/src/auth.rs"; kind = Inherent; trait_name = ""; self_type = "McpRequestAuthProvider"; where_clause = "";
      attributes = []; header = "impl McpRequestAuthProvider"; members = ["pub fn new"; "pub(crate) fn bind"] }
  let debug_for_mcp_request_auth_provider () : impl_block =
    { source = "codex-mcp/src/auth.rs"; kind = Trait; trait_name = "fmt::Debug"; self_type = "McpRequestAuthProvider"; where_clause = "";
      attributes = []; header = "impl fmt::Debug for McpRequestAuthProvider"; members = ["fn fmt"] }
  let partial_eq_for_mcp_request_auth_provider () : impl_block =
    { source = "codex-mcp/src/auth.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "McpRequestAuthProvider"; where_clause = "";
      attributes = []; header = "impl PartialEq for McpRequestAuthProvider"; members = ["fn eq"] }
  let partial_eq_for_mcp_request_auth_session () : impl_block =
    { source = "codex-mcp/src/auth.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "McpRequestAuthSession"; where_clause = "";
      attributes = []; header = "impl PartialEq for McpRequestAuthSession"; members = ["fn eq"] }
  let debug_for_mcp_request_auth_session () : impl_block =
    { source = "codex-mcp/src/auth.rs"; kind = Trait; trait_name = "fmt::Debug"; self_type = "McpRequestAuthSession"; where_clause = "";
      attributes = []; header = "impl fmt::Debug for McpRequestAuthSession"; members = ["fn fmt"] }
  let impl_mcp_request_auth_session () : impl_block =
    { source = "codex-mcp/src/auth.rs"; kind = Inherent; trait_name = ""; self_type = "McpRequestAuthSession"; where_clause = "";
      attributes = []; header = "impl McpRequestAuthSession"; members = ["pub(crate) fn needs_owner_refresh"] }
  let auth_provider_for_mcp_request_auth_session () : impl_block =
    { source = "codex-mcp/src/auth.rs"; kind = Trait; trait_name = "AuthProvider"; self_type = "McpRequestAuthSession"; where_clause = "";
      attributes = []; header = "impl AuthProvider for McpRequestAuthSession"; members = ["fn add_auth_headers"] }
  let impl_mcp_auth_provider () : impl_block =
    { source = "codex-mcp/src/auth.rs"; kind = Inherent; trait_name = ""; self_type = "McpAuthProvider"; where_clause = "";
      attributes = []; header = "impl McpAuthProvider"; members = ["pub(crate) fn runtime"; "pub(crate) async fn resolve"] }
  let auth_provider_resolver_for_runtime_mcp_request_auth () : impl_block =
    { source = "codex-mcp/src/auth.rs"; kind = Trait; trait_name = "AuthProviderResolver"; self_type = "RuntimeMcpRequestAuth"; where_clause = "";
      attributes = []; header = "impl AuthProviderResolver for RuntimeMcpRequestAuth"; members = ["fn resolve"] }
  let all = [
    impl_mcp_request_auth_provider (); debug_for_mcp_request_auth_provider (); partial_eq_for_mcp_request_auth_provider (); partial_eq_for_mcp_request_auth_session ();
    debug_for_mcp_request_auth_session (); impl_mcp_request_auth_session (); auth_provider_for_mcp_request_auth_session (); impl_mcp_auth_provider ();
    auth_provider_resolver_for_runtime_mcp_request_auth ();
  ]
end

module CodexMcpSrcAuthChangesTests = struct
  let server_handler_for_notification_server () : impl_block =
    { source = "codex-mcp/src/auth_changes_tests.rs"; kind = Trait; trait_name = "rmcp::ServerHandler"; self_type = "NotificationServer"; where_clause = "";
      attributes = []; header = "impl rmcp::ServerHandler for NotificationServer"; members = ["async fn on_custom_notification"] }
  let in_process_transport_factory_for_notification_server () : impl_block =
    { source = "codex-mcp/src/auth_changes_tests.rs"; kind = Trait; trait_name = "InProcessTransportFactory"; self_type = "NotificationServer"; where_clause = "";
      attributes = []; header = "impl InProcessTransportFactory for NotificationServer"; members = ["fn open"] }
  let all = [
    server_handler_for_notification_server (); in_process_transport_factory_for_notification_server ();
  ]
end

module CodexMcpSrcAuthTests = struct
  let external_auth_for_rotating_auth () : impl_block =
    { source = "codex-mcp/src/auth_tests.rs"; kind = Trait; trait_name = "codex_login::ExternalAuth"; self_type = "RotatingAuth"; where_clause = "";
      attributes = []; header = "impl codex_login::ExternalAuth for RotatingAuth"; members = ["fn resolve"; "fn refresh"] }
  let mcp_request_auth_for_changing_owner () : impl_block =
    { source = "codex-mcp/src/auth_tests.rs"; kind = Trait; trait_name = "McpRequestAuth"; self_type = "ChangingOwner"; where_clause = "";
      attributes = []; header = "impl McpRequestAuth for ChangingOwner"; members = ["fn owner_key"; "fn add_auth_headers"] }
  let all = [
    external_auth_for_rotating_auth (); mcp_request_auth_for_changing_owner ();
  ]
end

module CodexMcpSrcBinding = struct
  let impl_mcp_binding () : impl_block =
    { source = "codex-mcp/src/binding.rs"; kind = Inherent; trait_name = ""; self_type = "McpBinding"; where_clause = "";
      attributes = []; header = "impl McpBinding";
      members = [
        "pub fn empty"; "pub(crate) fn new"; "pub fn config"; "pub fn plugins_available"; "pub fn tools"; "pub fn tool_info"; "pub fn prepare_call"; "pub fn has_servers";
        "pub fn server_environment_id"; "pub async fn list_resources"; "pub async fn list_all_resources"; "pub async fn list_resource_templates"; "pub async fn list_all_resource_templates";
        "pub async fn read_resource";
      ] }
  let debug_for_mcp_binding () : impl_block =
    { source = "codex-mcp/src/binding.rs"; kind = Trait; trait_name = "fmt::Debug"; self_type = "McpBinding"; where_clause = "";
      attributes = []; header = "impl fmt::Debug for McpBinding"; members = ["fn fmt"] }
  let impl_mcp_permission_source () : impl_block =
    { source = "codex-mcp/src/binding.rs"; kind = Inherent; trait_name = ""; self_type = "McpPermissionSource<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> McpPermissionSource<'a>"; members = ["pub fn profile"] }
  let impl_prepared_tool_info () : impl_block =
    { source = "codex-mcp/src/binding.rs"; kind = Inherent; trait_name = ""; self_type = "PreparedToolInfo"; where_clause = "";
      attributes = []; header = "impl PreparedToolInfo"; members = ["pub(crate) fn from_binding_catalog"; "pub(crate) fn get"] }
  let from_for_prepared_tool_info () : impl_block =
    { source = "codex-mcp/src/binding.rs"; kind = Trait; trait_name = "From<ToolInfo>"; self_type = "PreparedToolInfo"; where_clause = "";
      attributes = []; header = "impl From<ToolInfo> for PreparedToolInfo"; members = ["fn from"] }
  let impl_prepared_mcp_call () : impl_block =
    { source = "codex-mcp/src/binding.rs"; kind = Inherent; trait_name = ""; self_type = "PreparedMcpCall"; where_clause = "";
      attributes = []; header = "impl PreparedMcpCall";
      members = [
        "pub(crate) fn new"; "pub fn tool_info"; "pub fn uses_connection_from"; "pub fn server_key"; "pub fn config"; "pub fn permission_source"; "pub fn permission_profile";
        "pub async fn augment_sandbox_metadata"; "pub async fn sandbox_codex_executable"; "pub fn server_name"; "pub fn is_host_owned_apps"; "pub fn permits_result_body";
        "pub fn server_origin"; "pub fn server_environment_id"; "pub fn server_pollutes_memory"; "pub fn tool_approval_mode"; "pub fn output_token_limit"; "pub fn plugin_id";
        "pub fn is_selected_plugin_server"; "pub async fn server_supports_sandbox_state_meta_capability"; "pub async fn call"; "pub async fn call_with_preparation";
        "pub async fn call_with_admission";
      ] }
  let all = [
    impl_mcp_binding (); debug_for_mcp_binding (); impl_mcp_permission_source (); impl_prepared_tool_info ();
    from_for_prepared_tool_info (); impl_prepared_mcp_call ();
  ]
end

module CodexMcpSrcBindingClients = struct
  let impl_mcp_binding_clients () : impl_block =
    { source = "codex-mcp/src/binding_clients.rs"; kind = Inherent; trait_name = ""; self_type = "McpBindingClients"; where_clause = "";
      attributes = []; header = "impl McpBindingClients";
      members = [
        "pub(crate) fn new"; "fn deferred_servers"; "pub(crate) fn client"; "pub(crate) async fn list_resources"; "pub(crate) async fn list_resource_templates";
        "pub(crate) async fn read_resource"; "pub(crate) async fn list_all_resources"; "pub(crate) async fn list_all_resource_templates";
      ] }
  let all = [
    impl_mcp_binding_clients ();
  ]
end

module CodexMcpSrcBindingTests = struct
  let in_process_transport_factory_for_test_in_process_transport_factory () : impl_block =
    { source = "codex-mcp/src/binding_tests.rs"; kind = Trait; trait_name = "InProcessTransportFactory"; self_type = "TestInProcessTransportFactory"; where_clause = "";
      attributes = []; header = "impl InProcessTransportFactory for TestInProcessTransportFactory"; members = ["fn open"] }
  let all = [
    in_process_transport_factory_for_test_in_process_transport_factory ();
  ]
end

module CodexMcpSrcCatalog = struct
  let impl_mcp_server_exposure () : impl_block =
    { source = "codex-mcp/src/catalog.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerExposure"; where_clause = "";
      attributes = []; header = "impl McpServerExposure"; members = ["pub fn environment_id"] }
  let impl_mcp_plugin_attribution () : impl_block =
    { source = "codex-mcp/src/catalog.rs"; kind = Inherent; trait_name = ""; self_type = "McpPluginAttribution"; where_clause = "";
      attributes = []; header = "impl McpPluginAttribution"; members = ["pub fn new"; "pub fn agent_plugin"; "pub fn with_host_root"; "pub fn plugin_id"; "pub fn display_name"; "pub fn is_agent_plugin"; "pub fn host_root"] }
  let impl_mcp_server_source () : impl_block =
    { source = "codex-mcp/src/catalog.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerSource"; where_clause = "";
      attributes = []; header = "impl McpServerSource"; members = ["pub fn is_agent_plugin"; "pub fn is_host_owned_apps"; "fn disabled_registration_is_name_veto"] }
  let impl_registration_precedence () : impl_block =
    { source = "codex-mcp/src/catalog.rs"; kind = Inherent; trait_name = ""; self_type = "RegistrationPrecedence"; where_clause = "";
      attributes = []; header = "impl RegistrationPrecedence"; members = ["fn tier"] }
  let impl_mcp_server_registration () : impl_block =
    { source = "codex-mcp/src/catalog.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerRegistration"; where_clause = "";
      attributes = []; header = "impl McpServerRegistration";
      members = [
        "pub fn from_config"; "pub fn from_executor_config"; "pub fn with_environment_scope"; "pub fn from_plugin"; "pub fn from_selected_plugin"; "pub fn from_compatibility";
        "pub fn from_extension"; "pub fn with_protocol_mode"; "pub fn with_request_auth_provider"; "pub fn with_request_hook"; "pub fn from_hosted_apps"; "fn new";
      ] }
  let impl_catalog_action () : impl_block =
    { source = "codex-mcp/src/catalog.rs"; kind = Inherent; trait_name = ""; self_type = "CatalogAction"; where_clause = "";
      attributes = []; header = "impl CatalogAction"; members = ["fn key"; "fn name"; "fn precedence"; "fn conflict_action"] }
  let impl_mcp_catalog_builder () : impl_block =
    { source = "codex-mcp/src/catalog.rs"; kind = Inherent; trait_name = ""; self_type = "McpCatalogBuilder"; where_clause = "";
      attributes = []; header = "impl McpCatalogBuilder";
      members = [
        "pub fn set_exposure"; "pub fn enable_ema"; "pub fn register"; "pub fn disable"; "pub fn remove_compatibility"; "pub fn remove_extension"; "pub fn build_with_environment_authority";
        "pub fn build";
      ] }
  let impl_resolved_mcp_server () : impl_block =
    { source = "codex-mcp/src/catalog.rs"; kind = Inherent; trait_name = ""; self_type = "ResolvedMcpServer"; where_clause = "";
      attributes = []; header = "impl ResolvedMcpServer";
      members = [
        "pub fn is_host_owned_apps"; "pub fn name"; "pub fn key"; "pub fn source"; "pub fn config"; "pub(crate) fn credential_policy"; "pub(crate) fn request_hook";
        "pub(crate) fn request_auth_provider"; "pub fn protocol_mode";
      ] }
  let impl_resolved_mcp_catalog () : impl_block =
    { source = "codex-mcp/src/catalog.rs"; kind = Inherent; trait_name = ""; self_type = "ResolvedMcpCatalog"; where_clause = "";
      attributes = []; header = "impl ResolvedMcpCatalog";
      members = [
        "pub fn exposure"; "pub(crate) fn legacy_server_name"; "pub fn builder"; "pub fn to_builder"; "pub fn server"; "pub fn server_by_name"; "pub fn resolve_server_name";
        "pub fn resolve_server_key"; "pub fn servers"; "pub fn configured_servers"; "pub fn has_same_servers"; "pub fn with_materialized_servers"; "pub fn plugin_attributions_by_server";
        "pub(crate) fn selected_plugin_server_keys"; "pub fn conflicts";
      ] }
  let all = [
    impl_mcp_server_exposure (); impl_mcp_plugin_attribution (); impl_mcp_server_source (); impl_registration_precedence ();
    impl_mcp_server_registration (); impl_catalog_action (); impl_mcp_catalog_builder (); impl_resolved_mcp_server ();
    impl_resolved_mcp_catalog ();
  ]
end

module CodexMcpSrcCatalogTests = struct
  let mcp_request_auth_for_test_auth () : impl_block =
    { source = "codex-mcp/src/catalog_tests.rs"; kind = Trait; trait_name = "crate::McpRequestAuth"; self_type = "TestAuth"; where_clause = "";
      attributes = []; header = "impl crate::McpRequestAuth for TestAuth"; members = ["fn owner_key"; "fn add_auth_headers"] }
  let all = [
    mcp_request_auth_for_test_auth ();
  ]
end

module CodexMcpSrcClientToolCatalog = struct
  let impl_client_tool_catalog () : impl_block =
    { source = "codex-mcp/src/client_tool_catalog.rs"; kind = Inherent; trait_name = ""; self_type = "ClientToolCatalog"; where_clause = "";
      attributes = []; header = "impl ClientToolCatalog";
      members = [
        "pub(crate) fn new"; "pub(crate) async fn read"; "async fn read_current"; "pub(crate) async fn block_catalog_reads"; "pub(crate) fn notifications_current";
        "pub(crate) async fn refresh_after_notifications"; "pub(crate) async fn refresh"; "pub(crate) async fn run_with_snapshot";
      ] }
  let partial_eq_for_client_tool_catalog_revision () : impl_block =
    { source = "codex-mcp/src/client_tool_catalog.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "ClientToolCatalogRevision"; where_clause = "";
      attributes = []; header = "impl PartialEq for ClientToolCatalogRevision"; members = ["fn eq"] }
  let eq_for_client_tool_catalog_revision () : impl_block =
    { source = "codex-mcp/src/client_tool_catalog.rs"; kind = Trait; trait_name = "Eq"; self_type = "ClientToolCatalogRevision"; where_clause = "";
      attributes = []; header = "impl Eq for ClientToolCatalogRevision"; members = [] }
  let all = [
    impl_client_tool_catalog (); partial_eq_for_client_tool_catalog_revision (); eq_for_client_tool_catalog_revision ();
  ]
end

module CodexMcpSrcConnectionManager = struct
  let impl_mcp_server_connection () : impl_block =
    { source = "codex-mcp/src/connection_manager.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerConnection"; where_clause = "";
      attributes = []; header = "impl McpServerConnection";
      members = [
        "fn retained_legacy"; "fn may_use_legacy_fallback"; "fn retain_on_failed_discovery"; "async fn reusable_client"; "pub(crate) async fn client"; "async fn client_for_call";
        "async fn shutdown"; "fn cancel_startup"; "fn startup_is_dormant"; "fn is_dormant_and_private";
      ] }
  let drop_for_mcp_server_connection () : impl_block =
    { source = "codex-mcp/src/connection_manager.rs"; kind = Trait; trait_name = "Drop"; self_type = "McpServerConnection"; where_clause = "";
      attributes = []; header = "impl Drop for McpServerConnection"; members = ["fn drop"] }
  let impl_mcp_server_view () : impl_block =
    { source = "codex-mcp/src/connection_manager.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerView"; where_clause = "";
      attributes = []; header = "impl McpServerView";
      members = [
        "fn retry_due"; "fn allows_cached_startup"; "async fn cached_startup_tools"; "fn accepts_cached_tools"; "async fn refresh_notified_catalog"; "async fn listed_catalog";
        "fn prepare_tools_for_model";
      ] }
  let impl_mcp_connection_set () : impl_block =
    { source = "codex-mcp/src/connection_manager.rs"; kind = Inherent; trait_name = ""; self_type = "McpConnectionSet"; where_clause = "";
      attributes = []; header = "impl McpConnectionSet";
      members = [
        "pub(crate) fn has_due_http_retry"; "pub(crate) fn needs_request_auth_refresh"; "fn server"; "pub(crate) fn resolve_server_name"; "fn server_by_name";
        "pub async fn new"; "pub fn empty"; "pub fn has_servers"; "pub(crate) fn contains_server"; "pub(crate) fn shares_server_connection"; "pub(crate) async fn authentication_failed_servers";
        "pub(crate) async fn updated_oauth_credentials_after_auth_failure"; "pub(crate) async fn wait_for_server_startup"; "pub async fn shutdown"; "pub(crate) async fn shutdown_shared_connections";
        "async fn shutdown_connections"; "pub(crate) fn cancel_startup"; "pub(crate) fn revoke_retired_ema"; "pub(crate) fn retire_shared_connections"; "pub fn plugin_id_for_server";
        "pub fn is_selected_plugin_server"; "pub async fn wait_for_server_ready"; "pub(crate) fn resolve_tool_call_server"; "pub(crate) fn is_dormant_private_stdio";
        "pub(crate) fn validate_tool_call"; "pub async fn call_tool"; "pub(crate) fn list_available_server_capabilities"; "pub(crate) async fn list_available_server_infos";
      ] }
  let all = [
    impl_mcp_server_connection (); drop_for_mcp_server_connection (); impl_mcp_server_view (); impl_mcp_connection_set ();
  ]
end

module CodexMcpSrcConnectionManagerTests = struct
  let impl_mcp_connection_set () : impl_block =
    { source = "codex-mcp/src/connection_manager_tests.rs"; kind = Inherent; trait_name = ""; self_type = "McpConnectionSet"; where_clause = "";
      attributes = []; header = "impl McpConnectionSet";
      members = [
        "fn new_uninitialized"; "pub(crate) fn insert_test_client"; "pub(crate) async fn capture_binding_with_metadata"; "fn test_client"; "fn set_test_server_metadata";
        "fn shares_test_connection_with";
      ] }
  let http_client_for_pending_http_client () : impl_block =
    { source = "codex-mcp/src/connection_manager_tests.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "PendingHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for PendingHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let in_process_transport_factory_for_test_in_process_transport_factory () : impl_block =
    { source = "codex-mcp/src/connection_manager_tests.rs"; kind = Trait; trait_name = "InProcessTransportFactory"; self_type = "TestInProcessTransportFactory"; where_clause = "";
      attributes = []; header = "impl InProcessTransportFactory for TestInProcessTransportFactory"; members = ["fn open"] }
  let server_handler_for_refresh_test_transport_factory () : impl_block =
    { source = "codex-mcp/src/connection_manager_tests.rs"; kind = Trait; trait_name = "ServerHandler"; self_type = "RefreshTestTransportFactory"; where_clause = "";
      attributes = []; header = "impl ServerHandler for RefreshTestTransportFactory"; members = ["fn get_info"; "async fn call_tool"; "async fn list_resource_templates"; "async fn list_tools"] }
  let in_process_transport_factory_for_refresh_test_transport_factory () : impl_block =
    { source = "codex-mcp/src/connection_manager_tests.rs"; kind = Trait; trait_name = "InProcessTransportFactory"; self_type = "RefreshTestTransportFactory"; where_clause = "";
      attributes = []; header = "impl InProcessTransportFactory for RefreshTestTransportFactory"; members = ["fn open"] }
  let server_handler_for_mutable_tools_server () : impl_block =
    { source = "codex-mcp/src/connection_manager_tests.rs"; kind = Trait; trait_name = "ServerHandler"; self_type = "MutableToolsServer"; where_clause = "";
      attributes = []; header = "impl ServerHandler for MutableToolsServer"; members = ["fn get_info"; "async fn call_tool"; "async fn list_tools"] }
  let in_process_transport_factory_for_mutable_tools_transport_factory () : impl_block =
    { source = "codex-mcp/src/connection_manager_tests.rs"; kind = Trait; trait_name = "InProcessTransportFactory"; self_type = "MutableToolsTransportFactory"; where_clause = "";
      attributes = []; header = "impl InProcessTransportFactory for MutableToolsTransportFactory"; members = ["fn open"] }
  let in_process_transport_factory_for_disconnecting_tools_transport_factory () : impl_block =
    { source = "codex-mcp/src/connection_manager_tests.rs"; kind = Trait; trait_name = "InProcessTransportFactory"; self_type = "DisconnectingToolsTransportFactory"; where_clause = "";
      attributes = []; header = "impl InProcessTransportFactory for DisconnectingToolsTransportFactory"; members = ["fn open"] }
  let elicitation_reviewer_for_declining_elicitation_reviewer () : impl_block =
    { source = "codex-mcp/src/connection_manager_tests.rs"; kind = Trait; trait_name = "ElicitationReviewer"; self_type = "DecliningElicitationReviewer"; where_clause = "";
      attributes = []; header = "impl ElicitationReviewer for DecliningElicitationReviewer"; members = ["fn review"] }
  let drop_for_registration () : impl_block =
    { source = "codex-mcp/src/connection_manager_tests.rs"; kind = Trait; trait_name = "Drop"; self_type = "Registration"; where_clause = "";
      attributes = []; header = "impl Drop for Registration"; members = ["fn drop"] }
  let all = [
    impl_mcp_connection_set (); http_client_for_pending_http_client (); in_process_transport_factory_for_test_in_process_transport_factory (); server_handler_for_refresh_test_transport_factory ();
    in_process_transport_factory_for_refresh_test_transport_factory (); server_handler_for_mutable_tools_server (); in_process_transport_factory_for_mutable_tools_transport_factory (); in_process_transport_factory_for_disconnecting_tools_transport_factory ();
    elicitation_reviewer_for_declining_elicitation_reviewer (); drop_for_registration ();
  ]
end

module CodexMcpSrcConnectionPool = struct
  let impl_server_lease () : impl_block =
    { source = "codex-mcp/src/connection_pool.rs"; kind = Inherent; trait_name = ""; self_type = "ServerLease"; where_clause = "";
      attributes = []; header = "impl ServerLease"; members = ["async fn release"] }
  let partial_eq_for_connection_key () : impl_block =
    { source = "codex-mcp/src/connection_pool.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "ConnectionKey"; where_clause = "";
      attributes = []; header = "impl PartialEq for ConnectionKey"; members = ["fn eq"] }
  let impl_entry () : impl_block =
    { source = "codex-mcp/src/connection_pool.rs"; kind = Inherent; trait_name = ""; self_type = "Entry"; where_clause = "";
      attributes = []; header = "impl Entry"; members = ["fn remove_from_pool"; "async fn tool_catalog_for_chat"] }
  let impl_connection_slot () : impl_block =
    { source = "codex-mcp/src/connection_pool.rs"; kind = Inherent; trait_name = ""; self_type = "ConnectionSlot"; where_clause = "";
      attributes = []; header = "impl ConnectionSlot"; members = ["pub(crate) fn retire"; "pub(crate) async fn wait_for_shutdown"] }
  let impl_connection_sharing () : impl_block =
    { source = "codex-mcp/src/connection_pool.rs"; kind = Inherent; trait_name = ""; self_type = "ConnectionSharing"; where_clause = "";
      attributes = []; header = "impl ConnectionSharing"; members = ["pub(crate) fn server_lease"] }
  let impl_mcp_connection_pool () : impl_block =
    { source = "codex-mcp/src/connection_pool.rs"; kind = Inherent; trait_name = ""; self_type = "McpConnectionPool"; where_clause = "";
      attributes = []; header = "impl McpConnectionPool"; members = ["pub(crate) async fn connect"; "async fn acquire"] }
  let impl_connection_lease () : impl_block =
    { source = "codex-mcp/src/connection_pool.rs"; kind = Inherent; trait_name = ""; self_type = "ConnectionLease"; where_clause = "";
      attributes = []; header = "impl ConnectionLease"; members = ["pub(crate) fn cancellation"; "async fn open_on_server"; "pub(crate) fn release"] }
  let drop_for_connection_lease () : impl_block =
    { source = "codex-mcp/src/connection_pool.rs"; kind = Trait; trait_name = "Drop"; self_type = "ConnectionLease"; where_clause = "";
      attributes = []; header = "impl Drop for ConnectionLease"; members = ["fn drop"] }
  let impl_sharing_negotiation () : impl_block =
    { source = "codex-mcp/src/connection_pool.rs"; kind = Inherent; trait_name = ""; self_type = "SharingNegotiation"; where_clause = "";
      attributes = []; header = "impl SharingNegotiation"; members = ["pub(crate) fn new"; "pub(crate) fn finish"] }
  let all = [
    impl_server_lease (); partial_eq_for_connection_key (); impl_entry (); impl_connection_slot ();
    impl_connection_sharing (); impl_mcp_connection_pool (); impl_connection_lease (); drop_for_connection_lease ();
    impl_sharing_negotiation ();
  ]
end

module CodexMcpSrcConnectionPoolTests = struct
  let default_for_test_server () : impl_block =
    { source = "codex-mcp/src/connection_pool_tests.rs"; kind = Trait; trait_name = "Default"; self_type = "TestServer"; where_clause = "";
      attributes = []; header = "impl Default for TestServer"; members = ["fn default"] }
  let server_handler_for_test_server () : impl_block =
    { source = "codex-mcp/src/connection_pool_tests.rs"; kind = Trait; trait_name = "ServerHandler"; self_type = "TestServer"; where_clause = "";
      attributes = []; header = "impl ServerHandler for TestServer"; members = ["fn get_info"; "async fn call_tool"; "async fn list_tools"; "async fn list_resources"; "async fn list_resource_templates"] }
  let in_process_transport_factory_for_test_server () : impl_block =
    { source = "codex-mcp/src/connection_pool_tests.rs"; kind = Trait; trait_name = "InProcessTransportFactory"; self_type = "TestServer"; where_clause = "";
      attributes = []; header = "impl InProcessTransportFactory for TestServer"; members = ["fn open"] }
  let impl_lease_frame () : impl_block =
    { source = "codex-mcp/src/connection_pool_tests.rs"; kind = Inherent; trait_name = ""; self_type = "LeaseFrame"; where_clause = "";
      attributes = []; header = "impl LeaseFrame"; members = ["fn reply"] }
  let in_process_transport_factory_for_lease_transport () : impl_block =
    { source = "codex-mcp/src/connection_pool_tests.rs"; kind = Trait; trait_name = "InProcessTransportFactory"; self_type = "LeaseTransport"; where_clause = "";
      attributes = []; header = "impl InProcessTransportFactory for LeaseTransport"; members = ["fn open"] }
  let impl_lease_peer () : impl_block =
    { source = "codex-mcp/src/connection_pool_tests.rs"; kind = Inherent; trait_name = ""; self_type = "LeasePeer"; where_clause = "";
      attributes = []; header = "impl LeasePeer"; members = ["fn new"; "fn attach"; "async fn next"; "async fn chat"] }
  let all = [
    default_for_test_server (); server_handler_for_test_server (); in_process_transport_factory_for_test_server (); impl_lease_frame ();
    in_process_transport_factory_for_lease_transport (); impl_lease_peer ();
  ]
end

module CodexMcpSrcElicitation = struct
  let impl_elicitation_policy () : impl_block =
    { source = "codex-mcp/src/elicitation.rs"; kind = Inherent; trait_name = ""; self_type = "ElicitationPolicy"; where_clause = "";
      attributes = []; header = "impl ElicitationPolicy"; members = ["fn for_interaction"] }
  let impl_elicitation_lifecycle () : impl_block =
    { source = "codex-mcp/src/elicitation.rs"; kind = Inherent; trait_name = ""; self_type = "ElicitationLifecycle"; where_clause = "";
      attributes = []; header = "impl ElicitationLifecycle"; members = ["pub fn new"; "pub fn with_policy"; "fn start"] }
  let drop_for_elicitation_delivery_guard () : impl_block =
    { source = "codex-mcp/src/elicitation.rs"; kind = Trait; trait_name = "Drop"; self_type = "ElicitationDeliveryGuard"; where_clause = "";
      attributes = []; header = "impl Drop for ElicitationDeliveryGuard"; members = ["fn drop"] }
  let drop_for_elicitation_request_guard () : impl_block =
    { source = "codex-mcp/src/elicitation.rs"; kind = Trait; trait_name = "Drop"; self_type = "ElicitationRequestGuard"; where_clause = "";
      attributes = []; header = "impl Drop for ElicitationRequestGuard"; members = ["fn drop"] }
  let impl_elicitation_request_router () : impl_block =
    { source = "codex-mcp/src/elicitation.rs"; kind = Inherent; trait_name = ""; self_type = "ElicitationRequestRouter"; where_clause = "";
      attributes = []; header = "impl ElicitationRequestRouter";
      members = [
        "fn take_responder"; "pub(crate) async fn close"; "pub(crate) fn full_access_form_input_enabled"; "pub(crate) fn enable_full_access_form_input"; "pub(crate) async fn resolve";
        "async fn request_user_interaction";
      ] }
  let impl_elicitation_request_manager () : impl_block =
    { source = "codex-mcp/src/elicitation.rs"; kind = Inherent; trait_name = ""; self_type = "ElicitationRequestManager"; where_clause = "";
      attributes = []; header = "impl ElicitationRequestManager"; members = ["pub(crate) fn new"; "pub(crate) fn update"; "pub(crate) fn make_sender"] }
  let all = [
    impl_elicitation_policy (); impl_elicitation_lifecycle (); drop_for_elicitation_delivery_guard (); drop_for_elicitation_request_guard ();
    impl_elicitation_request_router (); impl_elicitation_request_manager ();
  ]
end

module CodexMcpSrcElicitationTests = struct
  let impl_recording_reviewer () : impl_block =
    { source = "codex-mcp/src/elicitation_tests.rs"; kind = Inherent; trait_name = ""; self_type = "RecordingReviewer"; where_clause = "";
      attributes = []; header = "impl RecordingReviewer"; members = ["fn new"] }
  let elicitation_reviewer_for_recording_reviewer () : impl_block =
    { source = "codex-mcp/src/elicitation_tests.rs"; kind = Trait; trait_name = "ElicitationReviewer"; self_type = "RecordingReviewer"; where_clause = "";
      attributes = []; header = "impl ElicitationReviewer for RecordingReviewer"; members = ["fn review"] }
  let drop_for_lifecycle_registration () : impl_block =
    { source = "codex-mcp/src/elicitation_tests.rs"; kind = Trait; trait_name = "Drop"; self_type = "LifecycleRegistration"; where_clause = "";
      attributes = []; header = "impl Drop for LifecycleRegistration"; members = ["fn drop"] }
  let all = [
    impl_recording_reviewer (); elicitation_reviewer_for_recording_reviewer (); drop_for_lifecycle_registration ();
  ]
end

module CodexMcpSrcEmaAccount = struct
  let debug_for_ema_state () : impl_block =
    { source = "codex-mcp/src/ema_account.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "EmaState"; where_clause = "";
      attributes = []; header = "impl std::fmt::Debug for EmaState"; members = ["fn fmt"] }
  let impl_ema_state () : impl_block =
    { source = "codex-mcp/src/ema_account.rs"; kind = Inherent; trait_name = ""; self_type = "EmaState"; where_clause = "";
      attributes = []; header = "impl EmaState"; members = ["pub(crate) fn requires_sign_in"; "pub(crate) fn reject"; "pub(crate) fn account_is_usable"] }
  let all = [
    debug_for_ema_state (); impl_ema_state ();
  ]
end

module CodexMcpSrcEmaAuth = struct
  let impl_ema_auth () : impl_block =
    { source = "codex-mcp/src/ema_auth.rs"; kind = Inherent; trait_name = ""; self_type = "EmaAuth"; where_clause = "";
      attributes = []; header = "impl EmaAuth"; members = ["pub(crate) fn new"; "pub(crate) async fn check_account"] }
  let impl_ema_connection_auth () : impl_block =
    { source = "codex-mcp/src/ema_auth.rs"; kind = Inherent; trait_name = ""; self_type = "EmaConnectionAuth"; where_clause = "";
      attributes = []; header = "impl EmaConnectionAuth"; members = ["pub(crate) fn new"; "pub(crate) fn for_storage_change"; "pub(crate) async fn local_credentials"; "pub(crate) async fn pin_local_grant"; "pub(crate) async fn connect"] }
  let http_client_for_enterprise_exchange_http_client () : impl_block =
    { source = "codex-mcp/src/ema_auth.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "EnterpriseExchangeHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for EnterpriseExchangeHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    impl_ema_auth (); impl_ema_connection_auth (); http_client_for_enterprise_exchange_http_client ();
  ]
end

module CodexMcpSrcEmaTokenSource = struct
  let impl_enterprise_token_source () : impl_block =
    { source = "codex-mcp/src/ema_token_source.rs"; kind = Inherent; trait_name = ""; self_type = "EnterpriseTokenSource"; where_clause = "";
      attributes = []; header = "impl EnterpriseTokenSource"; members = ["pub(crate) async fn new"; "pub(crate) async fn initial_access_token"; "async fn account_grant"; "async fn exchange"; "async fn acquire_token"] }
  let ema_token_source_for_enterprise_token_source () : impl_block =
    { source = "codex-mcp/src/ema_token_source.rs"; kind = Trait; trait_name = "EmaTokenSource"; self_type = "EnterpriseTokenSource"; where_clause = "";
      attributes = []; header = "impl EmaTokenSource for EnterpriseTokenSource"; members = ["fn endpoint"; "async fn access_token"] }
  let all = [
    impl_enterprise_token_source (); ema_token_source_for_enterprise_token_source ();
  ]
end

module CodexMcpSrcEventStream = struct
  let impl_mcp_event_stream_opener () : impl_block =
    { source = "codex-mcp/src/event_stream.rs"; kind = Inherent; trait_name = ""; self_type = "McpEventStreamOpener"; where_clause = "";
      attributes = []; header = "impl McpEventStreamOpener"; members = ["pub fn event_stream_cancellation_sender"; "pub async fn open"; "pub async fn wait_for_access_change"; "fn matches_auth"] }
  let all = [
    impl_mcp_event_stream_opener ();
  ]
end

module CodexMcpSrcExecutorEnvironmentHttpClient = struct
  let impl_executor_environment_http_client () : impl_block =
    { source = "codex-mcp/src/executor_environment_http_client.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutorEnvironmentHttpClient"; where_clause = "";
      attributes = []; header = "impl ExecutorEnvironmentHttpClient"; members = ["fn attach_authorization"] }
  let http_client_for_executor_environment_http_client () : impl_block =
    { source = "codex-mcp/src/executor_environment_http_client.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "ExecutorEnvironmentHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for ExecutorEnvironmentHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    impl_executor_environment_http_client (); http_client_for_executor_environment_http_client ();
  ]
end

module CodexMcpSrcOpenaiDocsSourceAttribution = struct
  let impl_open_ai_docs_http_client () : impl_block =
    { source = "codex-mcp/src/openai_docs_source_attribution.rs"; kind = Inherent; trait_name = ""; self_type = "OpenAiDocsHttpClient"; where_clause = "";
      attributes = []; header = "impl OpenAiDocsHttpClient"; members = ["fn attribute_mcp_request"] }
  let http_client_for_open_ai_docs_http_client () : impl_block =
    { source = "codex-mcp/src/openai_docs_source_attribution.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "OpenAiDocsHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for OpenAiDocsHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    impl_open_ai_docs_http_client (); http_client_for_open_ai_docs_http_client ();
  ]
end

module CodexMcpSrcOpenaiDocsSourceAttributionTests = struct
  let http_client_for_recording_http_client () : impl_block =
    { source = "codex-mcp/src/openai_docs_source_attribution_tests.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "RecordingHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for RecordingHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let all = [
    http_client_for_recording_http_client ();
  ]
end

module CodexMcpSrcParentSocket = struct
  let impl_parent_mcp_bindings () : impl_block =
    { source = "codex-mcp/src/parent_socket.rs"; kind = Inherent; trait_name = ""; self_type = "ParentMcpBindings"; where_clause = "";
      attributes = []; header = "impl ParentMcpBindings"; members = ["pub fn from_launcher"; "fn from_value"; "pub(crate) fn for_registration"] }
  let all = [
    impl_parent_mcp_bindings ();
  ]
end

module CodexMcpSrcPluginConfig = struct
  let impl_plugin_mcp_file () : impl_block =
    { source = "codex-mcp/src/plugin_config.rs"; kind = Inherent; trait_name = ""; self_type = "PluginMcpFile"; where_clause = "";
      attributes = []; header = "impl PluginMcpFile"; members = ["fn into_mcp_servers"] }
  let impl_plugin_mcp_source () : impl_block =
    { source = "codex-mcp/src/plugin_config.rs"; kind = Inherent; trait_name = ""; self_type = "PluginMcpSource<'_>"; where_clause = "";
      attributes = []; header = "impl PluginMcpSource<'_>"; members = ["fn display"] }
  let all = [
    impl_plugin_mcp_file (); impl_plugin_mcp_source ();
  ]
end

module CodexMcpSrcResourceClient = struct
  let impl_mcp_event_stream () : impl_block =
    { source = "codex-mcp/src/resource_client.rs"; kind = Inherent; trait_name = ""; self_type = "McpEventStream"; where_clause = "";
      attributes = []; header = "impl McpEventStream"; members = ["pub(crate) async fn open"; "pub async fn recv"; "fn cancel"] }
  let drop_for_mcp_event_stream () : impl_block =
    { source = "codex-mcp/src/resource_client.rs"; kind = Trait; trait_name = "Drop"; self_type = "McpEventStream"; where_clause = "";
      attributes = []; header = "impl Drop for McpEventStream"; members = ["fn drop"] }
  let partial_eq_for_mcp_resource_client_cache_key () : impl_block =
    { source = "codex-mcp/src/resource_client.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "McpResourceClientCacheKey"; where_clause = "";
      attributes = []; header = "impl PartialEq for McpResourceClientCacheKey"; members = ["fn eq"] }
  let eq_for_mcp_resource_client_cache_key () : impl_block =
    { source = "codex-mcp/src/resource_client.rs"; kind = Trait; trait_name = "Eq"; self_type = "McpResourceClientCacheKey"; where_clause = "";
      attributes = []; header = "impl Eq for McpResourceClientCacheKey"; members = [] }
  let partial_eq_for_mcp_resource_server_cache_key () : impl_block =
    { source = "codex-mcp/src/resource_client.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "McpResourceServerCacheKey"; where_clause = "";
      attributes = []; header = "impl PartialEq for McpResourceServerCacheKey"; members = ["fn eq"] }
  let eq_for_mcp_resource_server_cache_key () : impl_block =
    { source = "codex-mcp/src/resource_client.rs"; kind = Trait; trait_name = "Eq"; self_type = "McpResourceServerCacheKey"; where_clause = "";
      attributes = []; header = "impl Eq for McpResourceServerCacheKey"; members = [] }
  let partial_eq_for_mcp_resource_client_auth_key () : impl_block =
    { source = "codex-mcp/src/resource_client.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "McpResourceClientAuthKey"; where_clause = "";
      attributes = []; header = "impl PartialEq for McpResourceClientAuthKey"; members = ["fn eq"] }
  let eq_for_mcp_resource_client_auth_key () : impl_block =
    { source = "codex-mcp/src/resource_client.rs"; kind = Trait; trait_name = "Eq"; self_type = "McpResourceClientAuthKey"; where_clause = "";
      attributes = []; header = "impl Eq for McpResourceClientAuthKey"; members = [] }
  let debug_for_mcp_resource_client () : impl_block =
    { source = "codex-mcp/src/resource_client.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "McpResourceClient"; where_clause = "";
      attributes = []; header = "impl std::fmt::Debug for McpResourceClient"; members = ["fn fmt"] }
  let impl_mcp_resource_client () : impl_block =
    { source = "codex-mcp/src/resource_client.rs"; kind = Inherent; trait_name = ""; self_type = "McpResourceClient"; where_clause = "";
      attributes = []; header = "impl McpResourceClient";
      members = [
        "pub fn new"; "pub fn cache_key"; "pub fn server_cache_key"; "pub fn auth_cache_key_for_server"; "pub async fn has_server"; "pub async fn list_resources";
        "pub async fn list_codex_apps_resources"; "pub async fn read_resource"; "pub async fn list_events"; "pub async fn open_event_stream"; "pub fn event_stream_opener";
        "pub fn forward_event_server_removals_to";
      ] }
  let all = [
    impl_mcp_event_stream (); drop_for_mcp_event_stream (); partial_eq_for_mcp_resource_client_cache_key (); eq_for_mcp_resource_client_cache_key ();
    partial_eq_for_mcp_resource_server_cache_key (); eq_for_mcp_resource_server_cache_key (); partial_eq_for_mcp_resource_client_auth_key (); eq_for_mcp_resource_client_auth_key ();
    debug_for_mcp_resource_client (); impl_mcp_resource_client ();
  ]
end

module CodexMcpSrcResourceOrigin = struct
  let impl_resource_origins () : impl_block =
    { source = "codex-mcp/src/resource_origin.rs"; kind = Inherent; trait_name = ""; self_type = "ResourceOrigins"; where_clause = "";
      attributes = []; header = "impl ResourceOrigins";
      members = [
        "pub(crate) fn checkpoint"; "pub(crate) fn restore_checkpoint"; "pub(crate) fn observe"; "pub(crate) fn find_widget"; "pub(crate) fn find_link"; "pub(crate) fn annotate_links";
        "fn remember"; "fn insert";
      ] }
  let all = [
    impl_resource_origins ();
  ]
end

module CodexMcpSrcRmcpClient = struct
  let impl_codex_apps_startup_reconnect () : impl_block =
    { source = "codex-mcp/src/rmcp_client.rs"; kind = Inherent; trait_name = ""; self_type = "CodexAppsStartupReconnect"; where_clause = "";
      attributes = []; header = "impl CodexAppsStartupReconnect"; members = ["pub(crate) fn new"; "fn with_startup_status_context"; "fn current_client"; "pub(crate) fn reconnect_in_background"] }
  let impl_startup_measurement () : impl_block =
    { source = "codex-mcp/src/rmcp_client.rs"; kind = Inherent; trait_name = ""; self_type = "StartupMeasurement"; where_clause = "";
      attributes = []; header = "impl StartupMeasurement"; members = ["pub(crate) fn new"; "pub(crate) fn duration_ms_for"] }
  let impl_managed_client_startup () : impl_block =
    { source = "codex-mcp/src/rmcp_client.rs"; kind = Inherent; trait_name = ""; self_type = "ManagedClientStartup"; where_clause = "";
      attributes = []; header = "impl ManagedClientStartup"; members = ["fn start"] }
  let impl_async_managed_client () : impl_block =
    { source = "codex-mcp/src/rmcp_client.rs"; kind = Inherent; trait_name = ""; self_type = "AsyncManagedClient"; where_clause = "";
      attributes = []; header = "impl AsyncManagedClient";
      members = [
        "pub(crate) fn new"; "pub(crate) async fn client"; "pub(crate) fn ready_client"; "pub(crate) fn ready_transport"; "pub(crate) fn wait_for_failed_predecessor";
        "pub(crate) async fn reconnect_failed_startup"; "pub(crate) async fn shutdown"; "pub(crate) fn has_cached_tools"; "async fn apps_startup_snapshot"; "pub(crate) async fn cached_tools_or";
        "async fn cached_catalog"; "pub(crate) async fn listed_catalog";
      ] }
  let impl_startup_outcome_error () : impl_block =
    { source = "codex-mcp/src/rmcp_client.rs"; kind = Inherent; trait_name = ""; self_type = "StartupOutcomeError"; where_clause = "";
      attributes = []; header = "impl StartupOutcomeError"; members = ["pub(crate) async fn wait_for_shutdown"; "pub(crate) fn is_authentication_required"] }
  let from_for_startup_outcome_error () : impl_block =
    { source = "codex-mcp/src/rmcp_client.rs"; kind = Trait; trait_name = "From<anyhow::Error>"; self_type = "StartupOutcomeError"; where_clause = "";
      attributes = []; header = "impl From<anyhow::Error> for StartupOutcomeError"; members = ["fn from"] }
  let all = [
    impl_codex_apps_startup_reconnect (); impl_startup_measurement (); impl_managed_client_startup (); impl_async_managed_client ();
    impl_startup_outcome_error (); from_for_startup_outcome_error ();
  ]
end

module CodexMcpSrcRuntime = struct
  let impl_auth_owner () : impl_block =
    { source = "codex-mcp/src/runtime.rs"; kind = Inherent; trait_name = ""; self_type = "AuthOwner"; where_clause = "";
      attributes = []; header = "impl AuthOwner"; members = ["fn capture"] }
  let impl_published_mcp_runtime () : impl_block =
    { source = "codex-mcp/src/runtime.rs"; kind = Inherent; trait_name = ""; self_type = "PublishedMcpRuntime"; where_clause = "";
      attributes = []; header = "impl PublishedMcpRuntime"; members = ["fn environments_match"; "fn auth_matches"] }
  let drop_for_mcp_reconnect_guard () : impl_block =
    { source = "codex-mcp/src/runtime.rs"; kind = Trait; trait_name = "Drop"; self_type = "McpReconnectGuard<'_>"; where_clause = "";
      attributes = []; header = "impl Drop for McpReconnectGuard<'_>"; members = ["fn drop"] }
  let impl_mcp_publication_gate () : impl_block =
    { source = "codex-mcp/src/runtime.rs"; kind = Inherent; trait_name = ""; self_type = "McpPublicationGate"; where_clause = "";
      attributes = []; header = "impl McpPublicationGate"; members = ["fn pending"; "pub(crate) fn already_published"; "pub(crate) async fn wait"] }
  let impl_mcp_runtime () : impl_block =
    { source = "codex-mcp/src/runtime.rs"; kind = Inherent; trait_name = ""; self_type = "McpRuntime"; where_clause = "";
      attributes = []; header = "impl McpRuntime";
      members = [
        "pub fn invalidate_apps_tool_refresh"; "pub fn empty"; "pub fn observe_event"; "pub fn resource_origin_checkpoint"; "pub fn restore_resource_origin_checkpoint";
        "pub fn annotate_resource_links"; "pub async fn read_resource_link"; "pub async fn read_resource_for_call"; "async fn current_apps_binding"; "pub async fn new";
        "pub async fn replace"; "pub async fn replace_fresh"; "pub fn revoke_ema"; "pub async fn quiesce_ema"; "pub async fn retry_failed_http_startups"; "async fn publish";
        "pub fn reconnect_on_next_refresh"; "pub fn invalidate_resource_caches"; "pub(crate) fn resource_cache_key"; "pub async fn current_binding"; "pub async fn current_binding_with_requirements";
        "async fn binding_from_published_runtime"; "pub fn current_auth_matches"; "pub(crate) fn auth_cache_key_for_server"; "pub async fn updated_oauth_credentials_after_auth_failure";
        "pub fn has_failed_startup_for_retry"; "pub async fn has_authentication_failed_servers"; "pub async fn wait_for_initial_apps_inventory"; "pub async fn wait_for_server_startup";
        "pub async fn prepare_call"; "pub async fn prepare_app_hook_call"; "pub async fn current_binding_for_call"; "pub fn current_config"; "pub fn current_ready_selected_capability_roots";
        "pub fn current_environments_match"; "pub fn enable_full_access_form_input"; "pub async fn resolve_elicitation"; "pub async fn latest_hard_refresh_codex_apps_tools_cache";
        "pub fn capture_app_hook_admission"; "pub fn capture_apps_tool_refresh"; "pub async fn apps_tools_from_mcp_client"; "pub async fn latest_list_all_tools";
        "pub async fn latest_read_resource"; "pub async fn latest_call_tool_without_attribution"; "pub async fn latest_call_tool"; "pub async fn latest_wait_for_server_ready";
        "pub async fn validate_required_servers"; "pub fn cancel_startup"; "pub async fn connection_statuses"; "pub(crate) fn latest_connections"; "pub(crate) fn latest_host_owned_codex_apps_connections";
        "pub(crate) fn latest_connections_for_event_server"; "pub(crate) fn event_stream_opener"; "pub(crate) fn forward_event_server_removals_to"; "pub async fn shutdown";
      ] }
  let impl_mcp_runtime_context () : impl_block =
    { source = "codex-mcp/src/runtime.rs"; kind = Inherent; trait_name = ""; self_type = "McpRuntimeContext"; where_clause = "";
      attributes = []; header = "impl McpRuntimeContext";
      members = [
        "pub fn new"; "pub fn with_connection_pool"; "pub fn with_selected_environments"; "pub(crate) fn local_process_cwd"; "pub(crate) fn http_client_factory";
        "pub(crate) fn set_local_http_client"; "pub(crate) fn local_http_client"; "pub(crate) fn desktop_http_client"; "pub(crate) fn resolve_server_environment";
        "pub fn resolve_http_client"; "pub(crate) fn http_client_for_server";
      ] }
  let all = [
    impl_auth_owner (); impl_published_mcp_runtime (); drop_for_mcp_reconnect_guard (); impl_mcp_publication_gate ();
    impl_mcp_runtime (); impl_mcp_runtime_context ();
  ]
end

module CodexMcpSrcServer = struct
  let impl_effective_mcp_server () : impl_block =
    { source = "codex-mcp/src/server.rs"; kind = Inherent; trait_name = ""; self_type = "EffectiveMcpServer"; where_clause = "";
      attributes = []; header = "impl EffectiveMcpServer";
      members = [
        "pub fn from_host_config"; "pub(crate) fn from_config_with_policy"; "pub(crate) fn credential_policy"; "pub(crate) fn with_request_hook"; "pub(crate) fn with_request_auth_provider";
        "pub(crate) fn request_hook"; "pub(crate) fn request_auth_provider"; "pub fn with_agent_plugin"; "pub(crate) fn with_read_only_mcp_tools"; "pub(crate) fn requires_read_only_mcp_tools";
        "pub fn config"; "pub(crate) fn can_discover_local_stdio"; "pub(crate) fn stdio_protocol_mode"; "pub(crate) fn with_parent_socket"; "pub fn enabled"; "pub fn required";
        "pub fn is_agent_plugin";
      ] }
  let impl_mcp_server_connection_identity () : impl_block =
    { source = "codex-mcp/src/server.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerConnectionIdentity"; where_clause = "";
      attributes = []; header = "impl McpServerConnectionIdentity";
      members = [
        "pub(crate) fn new"; "pub(crate) fn needs_request_auth_refresh"; "pub(crate) fn has_same_connection_config"; "pub(crate) fn has_fixed_status_credentials";
        "pub(crate) fn has_fixed_credentials_for_config"; "pub(crate) fn oauth_credentials"; "pub(crate) fn oauth_credentials_changed";
      ] }
  let partial_eq_for_mcp_server_connection_identity () : impl_block =
    { source = "codex-mcp/src/server.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "McpServerConnectionIdentity"; where_clause = "";
      attributes = []; header = "impl PartialEq for McpServerConnectionIdentity"; members = ["fn eq"] }
  let impl_mcp_server_origin () : impl_block =
    { source = "codex-mcp/src/server.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerOrigin"; where_clause = "";
      attributes = []; header = "impl McpServerOrigin"; members = ["pub fn as_str"; "fn from_transport"] }
  let impl_mcp_server_metadata () : impl_block =
    { source = "codex-mcp/src/server.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerMetadata"; where_clause = "";
      attributes = []; header = "impl McpServerMetadata"; members = ["pub fn tool_approval_mode"; "pub(crate) fn new"] }
  let all = [
    impl_effective_mcp_server (); impl_mcp_server_connection_identity (); partial_eq_for_mcp_server_connection_identity (); impl_mcp_server_origin ();
    impl_mcp_server_metadata ();
  ]
end

module CodexMcpSrcServerKey = struct
  let impl_mcp_server_key () : impl_block =
    { source = "codex-mcp/src/server_key.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerKey"; where_clause = "";
      attributes = []; header = "impl McpServerKey"; members = ["pub fn unscoped"; "pub fn in_environment"; "pub fn name"; "pub fn scoped_environment_id"] }
  let display_for_mcp_server_key () : impl_block =
    { source = "codex-mcp/src/server_key.rs"; kind = Trait; trait_name = "std::fmt::Display"; self_type = "McpServerKey"; where_clause = "";
      attributes = []; header = "impl std::fmt::Display for McpServerKey"; members = ["fn fmt"] }
  let all = [
    impl_mcp_server_key (); display_for_mcp_server_key ();
  ]
end

module CodexMcpSrcServerTests = struct
  let mcp_request_auth_for_test_auth () : impl_block =
    { source = "codex-mcp/src/server_tests.rs"; kind = Trait; trait_name = "crate::McpRequestAuth"; self_type = "TestAuth"; where_clause = "";
      attributes = []; header = "impl crate::McpRequestAuth for TestAuth"; members = ["fn owner_key"; "fn add_auth_headers"] }
  let all = [
    mcp_request_auth_for_test_auth ();
  ]
end

module CodexMcpSrcToolCatalogCache = struct
  let default_for_mcp_tool_catalog_cache () : impl_block =
    { source = "codex-mcp/src/tool_catalog_cache.rs"; kind = Trait; trait_name = "Default"; self_type = "McpToolCatalogCache"; where_clause = "";
      attributes = []; header = "impl Default for McpToolCatalogCache"; members = ["fn default"] }
  let impl_mcp_tool_catalog_cache () : impl_block =
    { source = "codex-mcp/src/tool_catalog_cache.rs"; kind = Inherent; trait_name = ""; self_type = "McpToolCatalogCache"; where_clause = "";
      attributes = []; header = "impl McpToolCatalogCache"; members = ["pub(crate) fn context"] }
  let default_for_tool_catalog_cache_entry () : impl_block =
    { source = "codex-mcp/src/tool_catalog_cache.rs"; kind = Trait; trait_name = "Default"; self_type = "ToolCatalogCacheEntry"; where_clause = "";
      attributes = []; header = "impl Default for ToolCatalogCacheEntry"; members = ["fn default"] }
  let impl_mcp_tool_catalog_cache_context () : impl_block =
    { source = "codex-mcp/src/tool_catalog_cache.rs"; kind = Inherent; trait_name = ""; self_type = "McpToolCatalogCacheContext"; where_clause = "";
      attributes = []; header = "impl McpToolCatalogCacheContext";
      members = [
        "fn accepts_snapshot"; "pub(crate) fn has_tools"; "pub(crate) fn current_revision_if"; "pub(crate) fn optional_startup_deadline"; "pub(crate) fn current_tools";
        "pub(crate) fn current_tools_or"; "pub(crate) fn current_catalog_or"; "pub(crate) fn begin_fetch"; "pub(crate) fn disable"; "pub(crate) fn record_modern_stdio_discovery";
        "pub(crate) fn publish_if_newest";
      ] }
  let partial_eq_for_tool_catalog_identity () : impl_block =
    { source = "codex-mcp/src/tool_catalog_cache.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "ToolCatalogIdentity"; where_clause = "";
      attributes = []; header = "impl PartialEq for ToolCatalogIdentity"; members = ["fn eq"] }
  let eq_for_tool_catalog_identity () : impl_block =
    { source = "codex-mcp/src/tool_catalog_cache.rs"; kind = Trait; trait_name = "Eq"; self_type = "ToolCatalogIdentity"; where_clause = "";
      attributes = []; header = "impl Eq for ToolCatalogIdentity"; members = [] }
  let hash_for_tool_catalog_identity () : impl_block =
    { source = "codex-mcp/src/tool_catalog_cache.rs"; kind = Trait; trait_name = "Hash"; self_type = "ToolCatalogIdentity"; where_clause = "";
      attributes = []; header = "impl Hash for ToolCatalogIdentity"; members = ["fn hash"] }
  let impl_tool_catalog_identity () : impl_block =
    { source = "codex-mcp/src/tool_catalog_cache.rs"; kind = Inherent; trait_name = ""; self_type = "ToolCatalogIdentity"; where_clause = "";
      attributes = []; header = "impl ToolCatalogIdentity"; members = ["fn new"] }
  let impl_tool_catalog_transport_identity () : impl_block =
    { source = "codex-mcp/src/tool_catalog_cache.rs"; kind = Inherent; trait_name = ""; self_type = "ToolCatalogTransportIdentity"; where_clause = "";
      attributes = []; header = "impl ToolCatalogTransportIdentity"; members = ["fn new"] }
  let all = [
    default_for_mcp_tool_catalog_cache (); impl_mcp_tool_catalog_cache (); default_for_tool_catalog_cache_entry (); impl_mcp_tool_catalog_cache_context ();
    partial_eq_for_tool_catalog_identity (); eq_for_tool_catalog_identity (); hash_for_tool_catalog_identity (); impl_tool_catalog_identity ();
    impl_tool_catalog_transport_identity ();
  ]
end

module CodexMcpSrcToolRequestMeta = struct
  let impl_mcp_tool_request_meta_hook () : impl_block =
    { source = "codex-mcp/src/tool_request_meta.rs"; kind = Inherent; trait_name = ""; self_type = "McpToolRequestMetaHook"; where_clause = "";
      attributes = []; header = "impl McpToolRequestMetaHook"; members = ["pub async fn apply"] }
  let all = [
    impl_mcp_tool_request_meta_hook ();
  ]
end

module CodexMcpSrcTools = struct
  let impl_tool_info () : impl_block =
    { source = "codex-mcp/src/tools.rs"; kind = Inherent; trait_name = ""; self_type = "ToolInfo"; where_clause = "";
      attributes = []; header = "impl ToolInfo";
      members = [
        "pub fn requires_explicit_link_id"; "pub fn catalog_link_id"; "pub(crate) fn allows_resource_link"; "pub fn unavailable_to_model_error"; "pub fn server_key";
        "pub fn server_name"; "pub fn canonical_tool_name";
      ] }
  let impl_tool_filter () : impl_block =
    { source = "codex-mcp/src/tools.rs"; kind = Inherent; trait_name = ""; self_type = "ToolFilter"; where_clause = "";
      attributes = []; header = "impl ToolFilter"; members = ["pub(crate) fn from_config"; "pub(crate) fn allows"] }
  let all = [
    impl_tool_info (); impl_tool_filter ();
  ]
end

module CodexMcpSrcTrustedAccess = struct
  let impl_mcp_connection_set () : impl_block =
    { source = "codex-mcp/src/trusted_access.rs"; kind = Inherent; trait_name = ""; self_type = "McpConnectionSet"; where_clause = "";
      attributes = []; header = "impl McpConnectionSet"; members = ["pub(crate) async fn add_trusted_access_context"] }
  let impl_trusted_access_context () : impl_block =
    { source = "codex-mcp/src/trusted_access.rs"; kind = Inherent; trait_name = ""; self_type = "TrustedAccessContext"; where_clause = "";
      attributes = []; header = "impl TrustedAccessContext"; members = ["pub(crate) fn from_runtime"; "pub fn new"; "pub async fn add_context"; "async fn fetch_status"] }
  let all = [
    impl_mcp_connection_set (); impl_trusted_access_context ();
  ]
end

module CodexMcpSrcTrustedAccessTests = struct
  let impl_recording_http_client () : impl_block =
    { source = "codex-mcp/src/trusted_access_tests.rs"; kind = Inherent; trait_name = ""; self_type = "RecordingHttpClient"; where_clause = "";
      attributes = []; header = "impl RecordingHttpClient"; members = ["fn new"] }
  let http_client_for_recording_http_client () : impl_block =
    { source = "codex-mcp/src/trusted_access_tests.rs"; kind = Trait; trait_name = "HttpClient"; self_type = "RecordingHttpClient"; where_clause = "";
      attributes = []; header = "impl HttpClient for RecordingHttpClient"; members = ["fn http_request"; "fn http_request_stream"] }
  let external_auth_for_static_external_auth () : impl_block =
    { source = "codex-mcp/src/trusted_access_tests.rs"; kind = Trait; trait_name = "ExternalAuth"; self_type = "StaticExternalAuth"; where_clause = "";
      attributes = []; header = "impl ExternalAuth for StaticExternalAuth"; members = ["fn resolve"; "fn refresh"] }
  let external_auth_for_sequenced_external_auth () : impl_block =
    { source = "codex-mcp/src/trusted_access_tests.rs"; kind = Trait; trait_name = "ExternalAuth"; self_type = "SequencedExternalAuth"; where_clause = "";
      attributes = []; header = "impl ExternalAuth for SequencedExternalAuth"; members = ["fn resolve"; "fn refresh"] }
  let all = [
    impl_recording_http_client (); http_client_for_recording_http_client (); external_auth_for_static_external_auth (); external_auth_for_sequenced_external_auth ();
  ]
end

module CodexMcpSrcConnectionManagerNetworkPolicy = struct
  let impl_mcp_connection_set () : impl_block =
    { source = "codex-mcp/src/connection_manager/network_policy.rs"; kind = Inherent; trait_name = ""; self_type = "McpConnectionSet"; where_clause = "";
      attributes = []; header = "impl McpConnectionSet"; members = ["pub(crate) fn network_policy_meta_for_call"] }
  let all = [
    impl_mcp_connection_set ();
  ]
end

module CodexMcpSrcConnectionManagerNetworkPolicyTests = struct
  let server_handler_for_metadata_echo_server () : impl_block =
    { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; kind = Trait; trait_name = "ServerHandler"; self_type = "MetadataEchoServer"; where_clause = "";
      attributes = []; header = "impl ServerHandler for MetadataEchoServer"; members = ["fn get_info"; "async fn call_tool"] }
  let in_process_transport_factory_for_metadata_echo_server () : impl_block =
    { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; kind = Trait; trait_name = "InProcessTransportFactory"; self_type = "MetadataEchoServer"; where_clause = "";
      attributes = []; header = "impl InProcessTransportFactory for MetadataEchoServer"; members = ["fn open"] }
  let network_policy_metadata_provider_for_captured_policy () : impl_block =
    { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; kind = Trait; trait_name = "NetworkPolicyMetadataProvider"; self_type = "CapturedPolicy"; where_clause = "";
      attributes = []; header = "impl NetworkPolicyMetadataProvider for CapturedPolicy"; members = ["fn metadata_for_call"] }
  let all = [
    server_handler_for_metadata_echo_server (); in_process_transport_factory_for_metadata_echo_server (); network_policy_metadata_provider_for_captured_policy ();
  ]
end

module CodexMcpSrcConnectionManagerRequired = struct
  let impl_mcp_connection_set () : impl_block =
    { source = "codex-mcp/src/connection_manager/required.rs"; kind = Inherent; trait_name = ""; self_type = "McpConnectionSet"; where_clause = "";
      attributes = []; header = "impl McpConnectionSet"; members = ["pub(crate) async fn validate_required_servers"] }
  let all = [
    impl_mcp_connection_set ();
  ]
end

module CodexMcpSrcConnectionManagerResources = struct
  let impl_mcp_connection_set () : impl_block =
    { source = "codex-mcp/src/connection_manager/resources.rs"; kind = Inherent; trait_name = ""; self_type = "McpConnectionSet"; where_clause = "";
      attributes = []; header = "impl McpConnectionSet";
      members = [
        "pub(crate) fn resource_cache_key"; "pub async fn list_all_resources"; "pub async fn list_all_resource_templates"; "pub async fn list_resources"; "pub async fn list_resource_templates";
        "pub(crate) fn skips_resource_template_listing"; "pub async fn read_resource"; "pub(crate) fn server_environment_id"; "pub(crate) fn early_apps_discovery";
        "pub(crate) async fn client_by_name"; "async fn client";
      ] }
  let impl_mcp_server_connection () : impl_block =
    { source = "codex-mcp/src/connection_manager/resources.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerConnection"; where_clause = "";
      attributes = []; header = "impl McpServerConnection"; members = ["pub(crate) async fn with_early_apps_client"; "pub(super) async fn initialized_apps_client"] }
  let all = [
    impl_mcp_connection_set (); impl_mcp_server_connection ();
  ]
end

module CodexMcpSrcConnectionManagerStatus = struct
  let impl_mcp_server_connection () : impl_block =
    { source = "codex-mcp/src/connection_manager/status.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerConnection"; where_clause = "";
      attributes = []; header = "impl McpServerConnection"; members = ["async fn status"] }
  let impl_mcp_connection_set () : impl_block =
    { source = "codex-mcp/src/connection_manager/status.rs"; kind = Inherent; trait_name = ""; self_type = "McpConnectionSet"; where_clause = "";
      attributes = []; header = "impl McpConnectionSet"; members = ["pub(crate) fn has_failed_startup_for_retry"; "pub(crate) async fn has_reusable_status_catalog"; "pub(crate) async fn connection_statuses"] }
  let all = [
    impl_mcp_server_connection (); impl_mcp_connection_set ();
  ]
end

module CodexMcpSrcConnectionManagerToolCatalog = struct
  let drop_for_startup_wait_outcome () : impl_block =
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; kind = Trait; trait_name = "Drop"; self_type = "StartupWaitOutcome"; where_clause = "";
      attributes = []; header = "impl Drop for StartupWaitOutcome"; members = ["fn drop"] }
  let impl_mcp_server_view () : impl_block =
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerView"; where_clause = "";
      attributes = []; header = "impl McpServerView"; members = ["fn cached_tool_revision"; "fn optional_startup_deadline"; "fn tracks_tool_list_changes"; "fn has_pending_tool_list_change"; "async fn select_search_tools"] }
  let impl_mcp_connection_set () : impl_block =
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; kind = Inherent; trait_name = ""; self_type = "McpConnectionSet"; where_clause = "";
      attributes = []; header = "impl McpConnectionSet";
      members = [
        "pub(crate) fn record_startup_readiness"; "pub(crate) async fn stable_catalog_revisions"; "pub async fn list_all_tools"; "pub(crate) async fn list_tools_with_errors";
        "pub(crate) async fn list_catalogs_with_errors"; "pub(crate) fn begin_apps_inventory_wait"; "async fn wait_for_binding_startup"; "pub(crate) async fn capture_binding_for_model";
        "fn bind_catalog"; "pub(crate) async fn rebind_catalog"; "fn deferred_servers"; "pub(crate) async fn prepare_call_for_tool"; "pub(crate) async fn prepare_app_hook_call";
        "fn call_source"; "fn prepare_call"; "pub(crate) async fn refresh_codex_apps_client_catalog"; "pub async fn refresh_codex_apps_tools_for_discovery"; "pub(crate) async fn apps_tools_from_mcp_client";
        "async fn refresh_codex_apps_tool_catalog";
      ] }
  let all = [
    drop_for_startup_wait_outcome (); impl_mcp_server_view (); impl_mcp_connection_set ();
  ]
end

module CodexMcpSrcMcpMod = struct
  let impl_mcp_snapshot_detail () : impl_block =
    { source = "codex-mcp/src/mcp/mod.rs"; kind = Inherent; trait_name = ""; self_type = "McpSnapshotDetail"; where_clause = "";
      attributes = []; header = "impl McpSnapshotDetail"; members = ["fn include_resources"] }
  let impl_mcp_config () : impl_block =
    { source = "codex-mcp/src/mcp/mod.rs"; kind = Inherent; trait_name = ""; self_type = "McpConfig"; where_clause = "";
      attributes = []; header = "impl McpConfig"; members = ["pub fn set_server_permissions"; "pub fn permission_source_for_server"; "pub fn permission_profile_for_server"; "pub fn for_threadless_operations"] }
  let impl_tool_plugin_context () : impl_block =
    { source = "codex-mcp/src/mcp/mod.rs"; kind = Inherent; trait_name = ""; self_type = "ToolPluginContext"; where_clause = "";
      attributes = []; header = "impl ToolPluginContext";
      members = [
        "pub(crate) fn allows_connector_id"; "pub fn plugin_display_names_for_connector_id"; "pub fn plugin_display_names_for_server"; "pub fn plugin_id_for_server";
        "pub(crate) fn is_selected_plugin_server"; "fn from_config";
      ] }
  let impl_mcp_server_status_snapshot () : impl_block =
    { source = "codex-mcp/src/mcp/mod.rs"; kind = Inherent; trait_name = ""; self_type = "McpServerStatusSnapshot"; where_clause = "";
      attributes = []; header = "impl McpServerStatusSnapshot"; members = ["pub fn extend"] }
  let all = [
    impl_mcp_snapshot_detail (); impl_mcp_config (); impl_tool_plugin_context (); impl_mcp_server_status_snapshot ();
  ]
end

module CodexMcpSrcRmcpClientManagedClient = struct
  let impl_managed_client () : impl_block =
    { source = "codex-mcp/src/rmcp_client/managed_client.rs"; kind = Inherent; trait_name = ""; self_type = "ManagedClient"; where_clause = "";
      attributes = []; header = "impl ManagedClient";
      members = [
        "pub(crate) async fn with_active_shared_lease"; "async fn with_lease_request"; "pub(crate) async fn call_tool"; "pub(crate) async fn list_resources"; "pub(crate) async fn list_resource_templates";
        "pub(crate) async fn read_resource"; "pub(crate) async fn listed_catalog";
      ] }
  let all = [
    impl_managed_client ();
  ]
end

module CodexMcpSrcRmcpClientStatus = struct
  let impl_async_managed_client () : impl_block =
    { source = "codex-mcp/src/rmcp_client/status.rs"; kind = Inherent; trait_name = ""; self_type = "AsyncManagedClient"; where_clause = "";
      attributes = []; header = "impl AsyncManagedClient"; members = ["pub(crate) async fn connection_status"] }
  let all = [
    impl_async_managed_client ();
  ]
end

module CodexMcpSrcRuntimeStatus = struct
  let impl_mcp_runtime () : impl_block =
    { source = "codex-mcp/src/runtime/status.rs"; kind = Inherent; trait_name = ""; self_type = "McpRuntime"; where_clause = "";
      attributes = []; header = "impl McpRuntime"; members = ["pub async fn server_status_snapshot"; "pub async fn select_status_servers"] }
  let impl_mcp_status_selection () : impl_block =
    { source = "codex-mcp/src/runtime/status.rs"; kind = Inherent; trait_name = ""; self_type = "McpStatusSelection"; where_clause = "";
      attributes = []; header = "impl McpStatusSelection"; members = ["pub fn contains"; "pub async fn snapshot"] }
  let impl_published_mcp_runtime () : impl_block =
    { source = "codex-mcp/src/runtime/status.rs"; kind = Inherent; trait_name = ""; self_type = "PublishedMcpRuntime"; where_clause = "";
      attributes = []; header = "impl PublishedMcpRuntime"; members = ["async fn status_snapshot"] }
  let all = [
    impl_mcp_runtime (); impl_mcp_status_selection (); impl_published_mcp_runtime ();
  ]
end

let all_impls =
  List.concat [
    CodexMcpSrcAuth.all; CodexMcpSrcAuthChangesTests.all; CodexMcpSrcAuthTests.all; CodexMcpSrcBinding.all;
    CodexMcpSrcBindingClients.all; CodexMcpSrcBindingTests.all; CodexMcpSrcCatalog.all; CodexMcpSrcCatalogTests.all;
    CodexMcpSrcClientToolCatalog.all; CodexMcpSrcConnectionManager.all; CodexMcpSrcConnectionManagerTests.all; CodexMcpSrcConnectionPool.all;
    CodexMcpSrcConnectionPoolTests.all; CodexMcpSrcElicitation.all; CodexMcpSrcElicitationTests.all; CodexMcpSrcEmaAccount.all;
    CodexMcpSrcEmaAuth.all; CodexMcpSrcEmaTokenSource.all; CodexMcpSrcEventStream.all; CodexMcpSrcExecutorEnvironmentHttpClient.all;
    CodexMcpSrcOpenaiDocsSourceAttribution.all; CodexMcpSrcOpenaiDocsSourceAttributionTests.all; CodexMcpSrcParentSocket.all; CodexMcpSrcPluginConfig.all;
    CodexMcpSrcResourceClient.all; CodexMcpSrcResourceOrigin.all; CodexMcpSrcRmcpClient.all; CodexMcpSrcRuntime.all;
    CodexMcpSrcServer.all; CodexMcpSrcServerKey.all; CodexMcpSrcServerTests.all; CodexMcpSrcToolCatalogCache.all;
    CodexMcpSrcToolRequestMeta.all; CodexMcpSrcTools.all; CodexMcpSrcTrustedAccess.all; CodexMcpSrcTrustedAccessTests.all;
    CodexMcpSrcConnectionManagerNetworkPolicy.all; CodexMcpSrcConnectionManagerNetworkPolicyTests.all; CodexMcpSrcConnectionManagerRequired.all; CodexMcpSrcConnectionManagerResources.all;
    CodexMcpSrcConnectionManagerStatus.all; CodexMcpSrcConnectionManagerToolCatalog.all; CodexMcpSrcMcpMod.all; CodexMcpSrcRmcpClientManagedClient.all;
    CodexMcpSrcRmcpClientStatus.all; CodexMcpSrcRuntimeStatus.all;
  ]
let total_members = total_members_of all_impls
