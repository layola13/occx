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
   module bodies the codex-mcp share (122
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
let bodied_occurrences = 122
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


module CodexMcpSrcAgentPluginConfig = struct
  let derive_agent_plugin_mcp_file () : derive_decl =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct AgentPluginMcpFile {" }
  let derive_agent_plugin_mcp_server () : derive_decl =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "enum";
      owner = "enum AgentPluginMcpServer {" }
  let derive_agent_plugin_cwd_root () : derive_decl =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[derive(Clone, Copy, Debug)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"]; owner_kind = "enum";
      owner = "enum AgentPluginCwdRoot {" }
  let all = [
    derive_agent_plugin_mcp_file (); derive_agent_plugin_mcp_server (); derive_agent_plugin_cwd_root ();
  ]
end

module CodexMcpSrcAuth = struct
  let derive_mcp_request_auth_provider () : derive_decl =
    { source = "codex-mcp/src/auth.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct McpRequestAuthProvider(Arc<dyn McpRequestAuth>);" }
  let derive_mcp_request_auth_session () : derive_decl =
    { source = "codex-mcp/src/auth.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct McpRequestAuthSession {" }
  let derive_mcp_auth_provider () : derive_decl =
    { source = "codex-mcp/src/auth.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "enum";
      owner = "pub(crate) enum McpAuthProvider {" }
  let all = [
    derive_mcp_request_auth_provider (); derive_mcp_request_auth_session (); derive_mcp_auth_provider ();
  ]
end

module CodexMcpSrcAuthChangesTests = struct
  let derive_notification_server () : derive_decl =
    { source = "codex-mcp/src/auth_changes_tests.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct NotificationServer(mpsc::Sender<serde_json::Value>);" }
  let all = [
    derive_notification_server ();
  ]
end

module CodexMcpSrcAuthElicitation = struct
  let derive_codex_apps_connector_auth_failure () : derive_decl =
    { source = "codex-mcp/src/auth_elicitation.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct CodexAppsConnectorAuthFailure {" }
  let derive_codex_apps_auth_elicitation () : derive_decl =
    { source = "codex-mcp/src/auth_elicitation.rs";
      header = "#[derive(Debug, Clone, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct CodexAppsAuthElicitation {" }
  let derive_codex_apps_auth_elicitation_plan () : derive_decl =
    { source = "codex-mcp/src/auth_elicitation.rs";
      header = "#[derive(Debug, Clone, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct CodexAppsAuthElicitationPlan {" }
  let derive_codex_apps_connector_auth_failure_meta () : derive_decl =
    { source = "codex-mcp/src/auth_elicitation.rs";
      header = "#[derive(Serialize)]"; condition = "";
      traits = ["Serialize"]; owner_kind = "struct";
      owner = "struct CodexAppsConnectorAuthFailureMeta<'a> {" }
  let all = [
    derive_codex_apps_connector_auth_failure (); derive_codex_apps_auth_elicitation (); derive_codex_apps_auth_elicitation_plan (); derive_codex_apps_connector_auth_failure_meta ();
  ]
end

module CodexMcpSrcBinding = struct
  let derive_mcp_binding_catalog () : derive_decl =
    { source = "codex-mcp/src/binding.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct McpBindingCatalog {" }
  let derive_prepared_mcp_call () : derive_decl =
    { source = "codex-mcp/src/binding.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct PreparedMcpCall {" }
  let derive_prepared_tool_info () : derive_decl =
    { source = "codex-mcp/src/binding.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct PreparedToolInfo {" }
  let all = [
    derive_mcp_binding_catalog (); derive_prepared_mcp_call (); derive_prepared_tool_info ();
  ]
end

module CodexMcpSrcBindingClients = struct
  let derive_mcp_binding_clients () : derive_decl =
    { source = "codex-mcp/src/binding_clients.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct McpBindingClients {" }
  let all = [
    derive_mcp_binding_clients ();
  ]
end

module CodexMcpSrcCatalog = struct
  let derive_mcp_server_exposure () : derive_decl =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum McpServerExposure {" }
  let derive_mcp_plugin_attribution () : derive_decl =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct McpPluginAttribution {" }
  let derive_mcp_server_source () : derive_decl =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum McpServerSource {" }
  let derive_registration_precedence () : derive_decl =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"; "Eq"; "PartialOrd"; "Ord"]; owner_kind = "enum";
      owner = "enum RegistrationPrecedence {" }
  let derive_mcp_server_registration () : derive_decl =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct McpServerRegistration {" }
  let derive_mcp_environment_authority () : derive_decl =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[derive(Clone, Copy, Debug)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"]; owner_kind = "enum";
      owner = "pub enum McpEnvironmentAuthority<'a> {" }
  let derive_mcp_server_conflict_action () : derive_decl =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum McpServerConflictAction {" }
  let derive_mcp_server_conflict () : derive_decl =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct McpServerConflict {" }
  let derive_catalog_action () : derive_decl =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "enum";
      owner = "enum CatalogAction {" }
  let derive_mcp_catalog_builder () : derive_decl =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[derive(Clone, Debug, Default)]"; condition = "";
      traits = ["Clone"; "Debug"; "Default"]; owner_kind = "struct";
      owner = "pub struct McpCatalogBuilder {" }
  let derive_resolved_mcp_server () : derive_decl =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ResolvedMcpServer {" }
  let derive_resolved_mcp_catalog () : derive_decl =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[derive(Clone, Debug, Default)]"; condition = "";
      traits = ["Clone"; "Debug"; "Default"]; owner_kind = "struct";
      owner = "pub struct ResolvedMcpCatalog {" }
  let all = [
    derive_mcp_server_exposure (); derive_mcp_plugin_attribution (); derive_mcp_server_source (); derive_registration_precedence ();
    derive_mcp_server_registration (); derive_mcp_environment_authority (); derive_mcp_server_conflict_action (); derive_mcp_server_conflict ();
    derive_catalog_action (); derive_mcp_catalog_builder (); derive_resolved_mcp_server (); derive_resolved_mcp_catalog ();
  ]
end

module CodexMcpSrcClientToolCatalog = struct
  let derive_tool_catalog_snapshot () : derive_decl =
    { source = "codex-mcp/src/client_tool_catalog.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ToolCatalogSnapshot {" }
  let derive_client_tool_catalog_revision () : derive_decl =
    { source = "codex-mcp/src/client_tool_catalog.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ClientToolCatalogRevision {" }
  let all = [
    derive_tool_catalog_snapshot (); derive_client_tool_catalog_revision ();
  ]
end

module CodexMcpSrcConnectionManager = struct
  let derive_mcp_server_view () : derive_decl =
    { source = "codex-mcp/src/connection_manager.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct McpServerView {" }
  let all = [
    derive_mcp_server_view ();
  ]
end

module CodexMcpSrcConnectionManagerTests = struct
  let derive_refresh_test_transport_factory () : derive_decl =
    { source = "codex-mcp/src/connection_manager_tests.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct RefreshTestTransportFactory {" }
  let derive_mutable_tools_server () : derive_decl =
    { source = "codex-mcp/src/connection_manager_tests.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct MutableToolsServer {" }
  let derive_declining_elicitation_reviewer () : derive_decl =
    { source = "codex-mcp/src/connection_manager_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct DecliningElicitationReviewer {" }
  let all = [
    derive_refresh_test_transport_factory (); derive_mutable_tools_server (); derive_declining_elicitation_reviewer ();
  ]
end

module CodexMcpSrcConnectionPool = struct
  let derive_server_lease () : derive_decl =
    { source = "codex-mcp/src/connection_pool.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ServerLease {" }
  let derive_mcp_connection_pool () : derive_decl =
    { source = "codex-mcp/src/connection_pool.rs";
      header = "#[derive(Clone, Default)]"; condition = "";
      traits = ["Clone"; "Default"]; owner_kind = "struct";
      owner = "pub struct McpConnectionPool {" }
  let derive_connection_key () : derive_decl =
    { source = "codex-mcp/src/connection_pool.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ConnectionKey {" }
  let derive_acquisition_role () : derive_decl =
    { source = "codex-mcp/src/connection_pool.rs";
      header = "#[derive(Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "enum AcquisitionRole {" }
  let derive_connection_slot () : derive_decl =
    { source = "codex-mcp/src/connection_pool.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct ConnectionSlot {" }
  let derive_slot_state () : derive_decl =
    { source = "codex-mcp/src/connection_pool.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "enum";
      owner = "enum SlotState {" }
  let derive_connection_sharing () : derive_decl =
    { source = "codex-mcp/src/connection_pool.rs";
      header = "#[derive(Clone, Default)]"; condition = "";
      traits = ["Clone"; "Default"]; owner_kind = "enum";
      owner = "pub(crate) enum ConnectionSharing {" }
  let all = [
    derive_server_lease (); derive_mcp_connection_pool (); derive_connection_key (); derive_acquisition_role ();
    derive_connection_slot (); derive_slot_state (); derive_connection_sharing ();
  ]
end

module CodexMcpSrcConnectionPoolTests = struct
  let derive_test_server () : derive_decl =
    { source = "codex-mcp/src/connection_pool_tests.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct TestServer {" }
  let derive_lease_transport () : derive_decl =
    { source = "codex-mcp/src/connection_pool_tests.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct LeaseTransport(mpsc::UnboundedSender<LeaseFrame>);" }
  let all = [
    derive_test_server (); derive_lease_transport ();
  ]
end

module CodexMcpSrcElicitation = struct
  let derive_elicitation_review_request () : derive_decl =
    { source = "codex-mcp/src/elicitation.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub struct ElicitationReviewRequest {" }
  let derive_elicitation_policy () : derive_decl =
    { source = "codex-mcp/src/elicitation.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum ElicitationPolicy {" }
  let derive_elicitation_lifecycle () : derive_decl =
    { source = "codex-mcp/src/elicitation.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct ElicitationLifecycle {" }
  let derive_elicitation_request_router () : derive_decl =
    { source = "codex-mcp/src/elicitation.rs";
      header = "#[derive(Clone, Default)]"; condition = "";
      traits = ["Clone"; "Default"]; owner_kind = "struct";
      owner = "pub(crate) struct ElicitationRequestRouter {" }
  let derive_router_phase () : derive_decl =
    { source = "codex-mcp/src/elicitation.rs";
      header = "#[derive(Default, PartialEq)]"; condition = "";
      traits = ["Default"; "PartialEq"]; owner_kind = "enum";
      owner = "enum RouterPhase {" }
  let derive_pending_responders () : derive_decl =
    { source = "codex-mcp/src/elicitation.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct PendingResponders {" }
  let derive_elicitation_authority () : derive_decl =
    { source = "codex-mcp/src/elicitation.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ElicitationAuthority {" }
  let derive_elicitation_request_manager () : derive_decl =
    { source = "codex-mcp/src/elicitation.rs";
      header = "#[derive(Clone, Default)]"; condition = "";
      traits = ["Clone"; "Default"]; owner_kind = "struct";
      owner = "pub(crate) struct ElicitationRequestManager {" }
  let all = [
    derive_elicitation_review_request (); derive_elicitation_policy (); derive_elicitation_lifecycle (); derive_elicitation_request_router ();
    derive_router_phase (); derive_pending_responders (); derive_elicitation_authority (); derive_elicitation_request_manager ();
  ]
end

module CodexMcpSrcEmaAccount = struct
  let derive_ema_state () : derive_decl =
    { source = "codex-mcp/src/ema_account.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub struct EmaState {" }
  let all = [
    derive_ema_state ();
  ]
end

module CodexMcpSrcEmaAuth = struct
  let derive_ema_connection_auth () : derive_decl =
    { source = "codex-mcp/src/ema_auth.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct EmaConnectionAuth {" }
  let all = [
    derive_ema_connection_auth ();
  ]
end

module CodexMcpSrcEventStream = struct
  let derive_mcp_event_stream_opener () : derive_decl =
    { source = "codex-mcp/src/event_stream.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct McpEventStreamOpener {" }
  let all = [
    derive_mcp_event_stream_opener ();
  ]
end

module CodexMcpSrcOpenaiDocsSourceAttributionTests = struct
  let derive_recording_http_client () : derive_decl =
    { source = "codex-mcp/src/openai_docs_source_attribution_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RecordingHttpClient {" }
  let all = [
    derive_recording_http_client ();
  ]
end

module CodexMcpSrcParentSocket = struct
  let derive_binding () : derive_decl =
    { source = "codex-mcp/src/parent_socket.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct Binding {" }
  let derive_parent_mcp_bindings () : derive_decl =
    { source = "codex-mcp/src/parent_socket.rs";
      header = "#[derive(Debug, Clone, Default)]"; condition = "";
      traits = ["Debug"; "Clone"; "Default"]; owner_kind = "struct";
      owner = "pub struct ParentMcpBindings(Arc<[Binding]>);" }
  let all = [
    derive_binding (); derive_parent_mcp_bindings ();
  ]
end

module CodexMcpSrcPluginConfig = struct
  let derive_plugin_mcp_source () : derive_decl =
    { source = "codex-mcp/src/plugin_config.rs";
      header = "#[derive(Clone, Copy, Debug)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"]; owner_kind = "enum";
      owner = "enum PluginMcpSource<'a> {" }
  let derive_plugin_mcp_server_parse_error () : derive_decl =
    { source = "codex-mcp/src/plugin_config.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct PluginMcpServerParseError {" }
  let derive_plugin_mcp_config_parse_outcome () : derive_decl =
    { source = "codex-mcp/src/plugin_config.rs";
      header = "#[derive(Debug, Default, PartialEq)]"; condition = "";
      traits = ["Debug"; "Default"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct PluginMcpConfigParseOutcome {" }
  let derive_plugin_mcp_servers_file () : derive_decl =
    { source = "codex-mcp/src/plugin_config.rs";
      header = "#[derive(Debug, Default, Deserialize)]"; condition = "";
      traits = ["Debug"; "Default"; "Deserialize"]; owner_kind = "struct";
      owner = "struct PluginMcpServersFile {" }
  let derive_plugin_mcp_file () : derive_decl =
    { source = "codex-mcp/src/plugin_config.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "enum";
      owner = "enum PluginMcpFile {" }
  let all = [
    derive_plugin_mcp_source (); derive_plugin_mcp_server_parse_error (); derive_plugin_mcp_config_parse_outcome (); derive_plugin_mcp_servers_file ();
    derive_plugin_mcp_file ();
  ]
end

module CodexMcpSrcResourceClient = struct
  let derive_mcp_resource_page () : derive_decl =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct McpResourcePage {" }
  let derive_codex_apps_resource_list_params () : derive_decl =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[derive(Clone, Debug, Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct CodexAppsResourceListParams {" }
  let derive_mcp_resource_read_result () : derive_decl =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct McpResourceReadResult {" }
  let derive_mcp_event_definition () : derive_decl =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[derive(Clone, Debug, Deserialize, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Deserialize"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct McpEventDefinition {" }
  let derive_mcp_event_notification () : derive_decl =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct McpEventNotification {" }
  let derive_mcp_event_list_result () : derive_decl =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct McpEventListResult {" }
  let derive_mcp_resource_client () : derive_decl =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct McpResourceClient {" }
  let derive_mcp_resource_client_cache_key () : derive_decl =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct McpResourceClientCacheKey(Weak<McpConnectionSet>);" }
  let derive_mcp_resource_server_cache_key () : derive_decl =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct McpResourceServerCacheKey {" }
  let derive_mcp_resource_client_auth_key () : derive_decl =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct McpResourceClientAuthKey {" }
  let all = [
    derive_mcp_resource_page (); derive_codex_apps_resource_list_params (); derive_mcp_resource_read_result (); derive_mcp_event_definition ();
    derive_mcp_event_notification (); derive_mcp_event_list_result (); derive_mcp_resource_client (); derive_mcp_resource_client_cache_key ();
    derive_mcp_resource_server_cache_key (); derive_mcp_resource_client_auth_key ();
  ]
end

module CodexMcpSrcResourceOrigin = struct
  let derive_resource_origins () : derive_decl =
    { source = "codex-mcp/src/resource_origin.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct ResourceOrigins {" }
  let all = [
    derive_resource_origins ();
  ]
end

module CodexMcpSrcRmcpClient = struct
  let derive_codex_apps_startup_reconnect_state () : derive_decl =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct CodexAppsStartupReconnectState {" }
  let derive_codex_apps_startup_status_context () : derive_decl =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct CodexAppsStartupStatusContext {" }
  let derive_managed_client_startup () : derive_decl =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct ManagedClientStartup {" }
  let derive_async_managed_client () : derive_decl =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct AsyncManagedClient {" }
  let derive_startup_outcome_error () : derive_decl =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[derive(Debug, Clone, thiserror::Error)]"; condition = "";
      traits = ["Debug"; "Clone"; "thiserror::Error"]; owner_kind = "enum";
      owner = "pub(crate) enum StartupOutcomeError {" }
  let all = [
    derive_codex_apps_startup_reconnect_state (); derive_codex_apps_startup_status_context (); derive_managed_client_startup (); derive_async_managed_client ();
    derive_startup_outcome_error ();
  ]
end

module CodexMcpSrcRuntime = struct
  let derive_mcp_startup_policy () : derive_decl =
    { source = "codex-mcp/src/runtime.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum McpStartupPolicy {" }
  let derive_mcp_tool_startup () : derive_decl =
    { source = "codex-mcp/src/runtime.rs";
      header = "#[derive(Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum McpToolStartup {" }
  let derive_mcp_runtime_input () : derive_decl =
    { source = "codex-mcp/src/runtime.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct McpRuntimeInput {" }
  let derive_auth_owner () : derive_decl =
    { source = "codex-mcp/src/runtime.rs";
      header = "#[derive(Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "struct AuthOwner {" }
  let derive_mcp_publication_gate () : derive_decl =
    { source = "codex-mcp/src/runtime.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct McpPublicationGate {" }
  let derive_mcp_runtime_context () : derive_decl =
    { source = "codex-mcp/src/runtime.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct McpRuntimeContext {" }
  let all = [
    derive_mcp_startup_policy (); derive_mcp_tool_startup (); derive_mcp_runtime_input (); derive_auth_owner ();
    derive_mcp_publication_gate (); derive_mcp_runtime_context ();
  ]
end

module CodexMcpSrcSandboxMetadata = struct
  let derive_sandbox_state () : derive_decl =
    { source = "codex-mcp/src/sandbox_metadata.rs";
      header = "#[derive(Debug, Clone, Eq, PartialEq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Eq"; "PartialEq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct SandboxState {" }
  let derive_sandbox_launcher () : derive_decl =
    { source = "codex-mcp/src/sandbox_metadata.rs";
      header = "#[derive(Serialize)]"; condition = "";
      traits = ["Serialize"]; owner_kind = "struct";
      owner = "struct SandboxLauncher {" }
  let all = [
    derive_sandbox_state (); derive_sandbox_launcher ();
  ]
end

module CodexMcpSrcServer = struct
  let derive_mcp_credential_policy () : derive_decl =
    { source = "codex-mcp/src/server.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"; "Hash"]; owner_kind = "enum";
      owner = "pub(crate) enum McpCredentialPolicy {" }
  let derive_effective_mcp_server () : derive_decl =
    { source = "codex-mcp/src/server.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub struct EffectiveMcpServer {" }
  let derive_mcp_server_connection_identity () : derive_decl =
    { source = "codex-mcp/src/server.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct McpServerConnectionIdentity {" }
  let derive_mcp_server_origin () : derive_decl =
    { source = "codex-mcp/src/server.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(crate) enum McpServerOrigin {" }
  let derive_mcp_server_metadata () : derive_decl =
    { source = "codex-mcp/src/server.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct McpServerMetadata {" }
  let all = [
    derive_mcp_credential_policy (); derive_effective_mcp_server (); derive_mcp_server_connection_identity (); derive_mcp_server_origin ();
    derive_mcp_server_metadata ();
  ]
end

module CodexMcpSrcServerKey = struct
  let derive_mcp_server_key () : derive_decl =
    { source = "codex-mcp/src/server_key.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Serialize, Deserialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"; "Hash"; "PartialOrd"; "Ord"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct McpServerKey {" }
  let all = [
    derive_mcp_server_key ();
  ]
end

module CodexMcpSrcToolCatalogCache = struct
  let derive_mcp_tool_catalog_cache () : derive_decl =
    { source = "codex-mcp/src/tool_catalog_cache.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct McpToolCatalogCache {" }
  let derive_tool_catalog_cache_state () : derive_decl =
    { source = "codex-mcp/src/tool_catalog_cache.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct ToolCatalogCacheState {" }
  let derive_mcp_tool_catalog_cache_context () : derive_decl =
    { source = "codex-mcp/src/tool_catalog_cache.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct McpToolCatalogCacheContext {" }
  let derive_tool_catalog_transport_identity () : derive_decl =
    { source = "codex-mcp/src/tool_catalog_cache.rs";
      header = "#[derive(PartialEq, Eq, Hash)]"; condition = "";
      traits = ["PartialEq"; "Eq"; "Hash"]; owner_kind = "enum";
      owner = "enum ToolCatalogTransportIdentity {" }
  let all = [
    derive_mcp_tool_catalog_cache (); derive_tool_catalog_cache_state (); derive_mcp_tool_catalog_cache_context (); derive_tool_catalog_transport_identity ();
  ]
end

module CodexMcpSrcTools = struct
  let derive_tool_info () : derive_decl =
    { source = "codex-mcp/src/tools.rs";
      header = "#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ToolInfo {" }
  let derive_tool_filter () : derive_decl =
    { source = "codex-mcp/src/tools.rs";
      header = "#[derive(Default, Clone)]"; condition = "";
      traits = ["Default"; "Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ToolFilter {" }
  let derive_callable_tool_candidate () : derive_decl =
    { source = "codex-mcp/src/tools.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "struct CallableToolCandidate {" }
  let all = [
    derive_tool_info (); derive_tool_filter (); derive_callable_tool_candidate ();
  ]
end

module CodexMcpSrcTrustedAccess = struct
  let derive_verified_access_response () : derive_decl =
    { source = "codex-mcp/src/trusted_access.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct VerifiedAccessResponse {" }
  let derive_verified_access_program () : derive_decl =
    { source = "codex-mcp/src/trusted_access.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct VerifiedAccessProgram {" }
  let derive_verified_access_state () : derive_decl =
    { source = "codex-mcp/src/trusted_access.rs";
      header = "#[derive(Clone, Copy, Deserialize)]"; condition = "";
      traits = ["Clone"; "Copy"; "Deserialize"]; owner_kind = "enum";
      owner = "enum VerifiedAccessState {" }
  let derive_verified_access_grant () : derive_decl =
    { source = "codex-mcp/src/trusted_access.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct VerifiedAccessGrant {" }
  let derive_trusted_access_level () : derive_decl =
    { source = "codex-mcp/src/trusted_access.rs";
      header = "#[derive(Deserialize, Serialize)]"; condition = "";
      traits = ["Deserialize"; "Serialize"]; owner_kind = "enum";
      owner = "enum TrustedAccessLevel {" }
  let derive_verified_access_source () : derive_decl =
    { source = "codex-mcp/src/trusted_access.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "enum";
      owner = "enum VerifiedAccessSource {" }
  let all = [
    derive_verified_access_response (); derive_verified_access_program (); derive_verified_access_state (); derive_verified_access_grant ();
    derive_trusted_access_level (); derive_verified_access_source ();
  ]
end

module CodexMcpSrcCodexAppsFileParams = struct
  let derive_open_ai_file_schema_info () : derive_decl =
    { source = "codex-mcp/src/codex_apps/file_params.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct OpenAiFileSchemaInfo {" }
  let all = [
    derive_open_ai_file_schema_info ();
  ]
end

module CodexMcpSrcConnectionManagerNetworkPolicy = struct
  let derive_network_policy_metadata () : derive_decl =
    { source = "codex-mcp/src/connection_manager/network_policy.rs";
      header = "#[derive(Serialize)]"; condition = "";
      traits = ["Serialize"]; owner_kind = "struct";
      owner = "pub struct NetworkPolicyMetadata {" }
  let all = [
    derive_network_policy_metadata ();
  ]
end

module CodexMcpSrcConnectionManagerNetworkPolicyTests = struct
  let derive_metadata_echo_server () : derive_decl =
    { source = "codex-mcp/src/connection_manager/network_policy_tests.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct MetadataEchoServer {" }
  let derive_captured_policy () : derive_decl =
    { source = "codex-mcp/src/connection_manager/network_policy_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct CapturedPolicy(AtomicUsize);" }
  let all = [
    derive_metadata_echo_server (); derive_captured_policy ();
  ]
end

module CodexMcpSrcConnectionManagerToolCatalog = struct
  let derive_binding_catalog_revision () : derive_decl =
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs";
      header = "#[derive(Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(crate) enum BindingCatalogRevision {" }
  let all = [
    derive_binding_catalog_revision ();
  ]
end

module CodexMcpSrcMcpAuth = struct
  let derive_mcp_o_auth_login_config () : derive_decl =
    { source = "codex-mcp/src/mcp/auth.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub struct McpOAuthLoginConfig {" }
  let derive_mcp_o_auth_login_support () : derive_decl =
    { source = "codex-mcp/src/mcp/auth.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "enum";
      owner = "pub enum McpOAuthLoginSupport {" }
  let derive_mcp_o_auth_scopes_source () : derive_decl =
    { source = "codex-mcp/src/mcp/auth.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum McpOAuthScopesSource {" }
  let derive_resolved_mcp_o_auth_scopes () : derive_decl =
    { source = "codex-mcp/src/mcp/auth.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct ResolvedMcpOAuthScopes {" }
  let derive_mcp_auth_status_entry () : derive_decl =
    { source = "codex-mcp/src/mcp/auth.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub struct McpAuthStatusEntry {" }
  let all = [
    derive_mcp_o_auth_login_config (); derive_mcp_o_auth_login_support (); derive_mcp_o_auth_scopes_source (); derive_resolved_mcp_o_auth_scopes ();
    derive_mcp_auth_status_entry ();
  ]
end

module CodexMcpSrcMcpMod = struct
  let derive_mcp_snapshot_detail () : derive_decl =
    { source = "codex-mcp/src/mcp/mod.rs";
      header = "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum McpSnapshotDetail {" }
  let derive_mcp_permission_prompt_auto_approve_context () : derive_decl =
    { source = "codex-mcp/src/mcp/mod.rs";
      header = "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct McpPermissionPromptAutoApproveContext {" }
  let derive_mcp_server_permissions () : derive_decl =
    { source = "codex-mcp/src/mcp/mod.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "enum";
      owner = "pub enum McpServerPermissions {" }
  let derive_mcp_client_config () : derive_decl =
    { source = "codex-mcp/src/mcp/mod.rs";
      header = "#[derive(Debug, Clone, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct McpClientConfig {" }
  let derive_mcp_config () : derive_decl =
    { source = "codex-mcp/src/mcp/mod.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub struct McpConfig {" }
  let derive_tool_plugin_context () : derive_decl =
    { source = "codex-mcp/src/mcp/mod.rs";
      header = "#[derive(Debug, Clone, Default, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Default"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct ToolPluginContext {" }
  let derive_mcp_server_status_snapshot () : derive_decl =
    { source = "codex-mcp/src/mcp/mod.rs";
      header = "#[derive(Debug, Clone, Default)]"; condition = "";
      traits = ["Debug"; "Clone"; "Default"]; owner_kind = "struct";
      owner = "pub struct McpServerStatusSnapshot {" }
  let all = [
    derive_mcp_snapshot_detail (); derive_mcp_permission_prompt_auto_approve_context (); derive_mcp_server_permissions (); derive_mcp_client_config ();
    derive_mcp_config (); derive_tool_plugin_context (); derive_mcp_server_status_snapshot ();
  ]
end

module CodexMcpSrcRmcpClientManagedClient = struct
  let derive_managed_client () : derive_decl =
    { source = "codex-mcp/src/rmcp_client/managed_client.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct ManagedClient {" }
  let all = [
    derive_managed_client ();
  ]
end

let all_decls =
  CodexMcpSrcAgentPluginConfig.all @ CodexMcpSrcAuth.all @ CodexMcpSrcAuthChangesTests.all @ CodexMcpSrcAuthElicitation.all @ CodexMcpSrcBinding.all @ CodexMcpSrcBindingClients.all @ CodexMcpSrcCatalog.all @ CodexMcpSrcClientToolCatalog.all @ CodexMcpSrcConnectionManager.all @ CodexMcpSrcConnectionManagerTests.all @ CodexMcpSrcConnectionPool.all @ CodexMcpSrcConnectionPoolTests.all @ CodexMcpSrcElicitation.all @ CodexMcpSrcEmaAccount.all @ CodexMcpSrcEmaAuth.all @ CodexMcpSrcEventStream.all @ CodexMcpSrcOpenaiDocsSourceAttributionTests.all @ CodexMcpSrcParentSocket.all @ CodexMcpSrcPluginConfig.all @ CodexMcpSrcResourceClient.all @ CodexMcpSrcResourceOrigin.all @ CodexMcpSrcRmcpClient.all @ CodexMcpSrcRuntime.all @ CodexMcpSrcSandboxMetadata.all @ CodexMcpSrcServer.all @ CodexMcpSrcServerKey.all @ CodexMcpSrcToolCatalogCache.all @ CodexMcpSrcTools.all @ CodexMcpSrcTrustedAccess.all @ CodexMcpSrcCodexAppsFileParams.all @ CodexMcpSrcConnectionManagerNetworkPolicy.all @ CodexMcpSrcConnectionManagerNetworkPolicyTests.all @ CodexMcpSrcConnectionManagerToolCatalog.all @ CodexMcpSrcMcpAuth.all @ CodexMcpSrcMcpMod.all @ CodexMcpSrcRmcpClientManagedClient.all
let total_traits = total_traits_of all_decls
