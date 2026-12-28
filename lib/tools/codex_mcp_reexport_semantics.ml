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
   module bodies the codex-mcp share
   (140 occurrences) semantic 1:1: each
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
let bodied_occurrences = 140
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


module CodexMcpSrcCodexApps = struct
  let use_declared_openai_file_input_param_names () : reexport_decl =
    { source = "codex-mcp/src/codex_apps.rs"; visibility = "pub";
      attributes = [];
      header = "pub use file_params::declared_openai_file_input_param_names;";
      root = "file_params"; leaves = ["file_params::declared_openai_file_input_param_names"] }
  let use_prepare_openai_file_params_for_model () : reexport_decl =
    { source = "codex-mcp/src/codex_apps.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use file_params::prepare_openai_file_params_for_model;";
      root = "file_params"; leaves = ["file_params::prepare_openai_file_params_for_model"] }
  let all = [
    use_declared_openai_file_input_param_names ();
    use_prepare_openai_file_params_for_model ();
  ]
end

module CodexMcpSrcConnectionManager = struct
  let use_networkpolicymetadata () : reexport_decl =
    { source = "codex-mcp/src/connection_manager.rs"; visibility = "pub";
      attributes = [];
      header = "pub use network_policy::NetworkPolicyMetadata;";
      root = "network_policy"; leaves = ["network_policy::NetworkPolicyMetadata"] }
  let use_networkpolicymetadataprovider () : reexport_decl =
    { source = "codex-mcp/src/connection_manager.rs"; visibility = "pub";
      attributes = [];
      header = "pub use network_policy::NetworkPolicyMetadataProvider;";
      root = "network_policy"; leaves = ["network_policy::NetworkPolicyMetadataProvider"] }
  let use_bindingcatalogrevision () : reexport_decl =
    { source = "codex-mcp/src/connection_manager.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use tool_catalog::BindingCatalogRevision;";
      root = "tool_catalog"; leaves = ["tool_catalog::BindingCatalogRevision"] }
  let use_tool_is_model_visible () : reexport_decl =
    { source = "codex-mcp/src/connection_manager.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_catalog::tool_is_model_visible;";
      root = "tool_catalog"; leaves = ["tool_catalog::tool_is_model_visible"] }
  let all = [
    use_networkpolicymetadata ();
    use_networkpolicymetadataprovider ();
    use_bindingcatalogrevision ();
    use_tool_is_model_visible ();
  ]
end

module CodexMcpSrcLib = struct
  let use_mcprequestauth () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::McpRequestAuth;";
      root = "auth"; leaves = ["auth::McpRequestAuth"] }
  let use_mcprequestauthprovider () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::McpRequestAuthProvider;";
      root = "auth"; leaves = ["auth::McpRequestAuthProvider"] }
  let use_mcpbinding () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use binding::McpBinding;";
      root = "binding"; leaves = ["binding::McpBinding"] }
  let use_mcppermissionsource () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use binding::McpPermissionSource;";
      root = "binding"; leaves = ["binding::McpPermissionSource"] }
  let use_preparedmcpcall () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use binding::PreparedMcpCall;";
      root = "binding"; leaves = ["binding::PreparedMcpCall"] }
  let use_mcpresourcelisting () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use binding_clients::McpResourceListing;";
      root = "binding_clients"; leaves = ["binding_clients::McpResourceListing"] }
  let use_client_mcp_extensions () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use client_capabilities::client_mcp_extensions;";
      root = "client_capabilities"; leaves = ["client_capabilities::client_mcp_extensions"] }
  let use_codexappstoolsnapshot () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use client_tool_catalog::CodexAppsToolSnapshot;";
      root = "client_tool_catalog"; leaves = ["client_tool_catalog::CodexAppsToolSnapshot"] }
  let use_mcpprotocolmode () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_rmcp_client::McpProtocolMode;";
      root = "codex_rmcp_client"; leaves = ["codex_rmcp_client::McpProtocolMode"] }
  let use_networkpolicymetadata () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use connection_manager::NetworkPolicyMetadata;";
      root = "connection_manager"; leaves = ["connection_manager::NetworkPolicyMetadata"] }
  let use_networkpolicymetadataprovider () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use connection_manager::NetworkPolicyMetadataProvider;";
      root = "connection_manager"; leaves = ["connection_manager::NetworkPolicyMetadataProvider"] }
  let use_tool_is_model_visible () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use connection_manager::tool_is_model_visible;";
      root = "connection_manager"; leaves = ["connection_manager::tool_is_model_visible"] }
  let use_mcp_connection_lease_meta_key () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use connection_pool::LEASE_META_KEY as MCP_CONNECTION_LEASE_META_KEY;";
      root = "connection_pool"; leaves = ["connection_pool::LEASE_META_KEY as MCP_CONNECTION_LEASE_META_KEY"] }
  let use_mcpconnectionpool () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use connection_pool::McpConnectionPool;";
      root = "connection_pool"; leaves = ["connection_pool::McpConnectionPool"] }
  let use_elicitationlifecycle () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use elicitation::ElicitationLifecycle;";
      root = "elicitation"; leaves = ["elicitation::ElicitationLifecycle"] }
  let use_elicitationpolicy () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use elicitation::ElicitationPolicy;";
      root = "elicitation"; leaves = ["elicitation::ElicitationPolicy"] }
  let use_elicitationreviewrequest () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use elicitation::ElicitationReviewRequest;";
      root = "elicitation"; leaves = ["elicitation::ElicitationReviewRequest"] }
  let use_elicitationreviewer () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use elicitation::ElicitationReviewer;";
      root = "elicitation"; leaves = ["elicitation::ElicitationReviewer"] }
  let use_elicitationreviewerhandle () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use elicitation::ElicitationReviewerHandle;";
      root = "elicitation"; leaves = ["elicitation::ElicitationReviewerHandle"] }
  let use_ema_auth_scope () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_auth::ema_auth_scope;";
      root = "ema_auth"; leaves = ["ema_auth::ema_auth_scope"] }
  let use_mcpeventstreamopener () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use event_stream::McpEventStreamOpener;";
      root = "event_stream"; leaves = ["event_stream::McpEventStreamOpener"] }
  let use_parentmcpbindings () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use parent_socket::ParentMcpBindings;";
      root = "parent_socket"; leaves = ["parent_socket::ParentMcpBindings"] }
  let use_codexappsresourcelistparams () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use resource_client::CodexAppsResourceListParams;";
      root = "resource_client"; leaves = ["resource_client::CodexAppsResourceListParams"] }
  let use_mcpeventcatalogsnapshot () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use resource_client::McpEventCatalogSnapshot;";
      root = "resource_client"; leaves = ["resource_client::McpEventCatalogSnapshot"] }
  let use_mcpeventdefinition () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use resource_client::McpEventDefinition;";
      root = "resource_client"; leaves = ["resource_client::McpEventDefinition"] }
  let use_mcpeventnotification () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use resource_client::McpEventNotification;";
      root = "resource_client"; leaves = ["resource_client::McpEventNotification"] }
  let use_mcpeventstream () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use resource_client::McpEventStream;";
      root = "resource_client"; leaves = ["resource_client::McpEventStream"] }
  let use_mcpresourceclient () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use resource_client::McpResourceClient;";
      root = "resource_client"; leaves = ["resource_client::McpResourceClient"] }
  let use_mcpresourceclientauthkey () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use resource_client::McpResourceClientAuthKey;";
      root = "resource_client"; leaves = ["resource_client::McpResourceClientAuthKey"] }
  let use_mcpresourceclientcachekey () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use resource_client::McpResourceClientCacheKey;";
      root = "resource_client"; leaves = ["resource_client::McpResourceClientCacheKey"] }
  let use_mcpresourcepage () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use resource_client::McpResourcePage;";
      root = "resource_client"; leaves = ["resource_client::McpResourcePage"] }
  let use_mcpresourcereadresult () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use resource_client::McpResourceReadResult;";
      root = "resource_client"; leaves = ["resource_client::McpResourceReadResult"] }
  let use_mcpresourceservercachekey () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use resource_client::McpResourceServerCacheKey;";
      root = "resource_client"; leaves = ["resource_client::McpResourceServerCacheKey"] }
  let use_set_resource_target () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use resource_origin::set_resource_target;";
      root = "resource_origin"; leaves = ["resource_origin::set_resource_target"] }
  let use_readresourcerequestparams () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp::model::ReadResourceRequestParams;";
      root = "rmcp"; leaves = ["rmcp::model::ReadResourceRequestParams"] }
  let use_mcp_network_policy_meta_capability () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rmcp_client::MCP_NETWORK_POLICY_META_CAPABILITY;";
      root = "rmcp_client"; leaves = ["rmcp_client::MCP_NETWORK_POLICY_META_CAPABILITY"] }
  let use_mcpruntime () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::McpRuntime;";
      root = "runtime"; leaves = ["runtime::McpRuntime"] }
  let use_mcpruntimecontext () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::McpRuntimeContext;";
      root = "runtime"; leaves = ["runtime::McpRuntimeContext"] }
  let use_mcpruntimeinput () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::McpRuntimeInput;";
      root = "runtime"; leaves = ["runtime::McpRuntimeInput"] }
  let use_mcpstartuppolicy () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::McpStartupPolicy;";
      root = "runtime"; leaves = ["runtime::McpStartupPolicy"] }
  let use_mcpstatusselection () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::McpStatusSelection;";
      root = "runtime"; leaves = ["runtime::McpStatusSelection"] }
  let use_mcptoolcallresult () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::McpToolCallResult;";
      root = "runtime"; leaves = ["runtime::McpToolCallResult"] }
  let use_mcptoolstartup () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::McpToolStartup;";
      root = "runtime"; leaves = ["runtime::McpToolStartup"] }
  let use_apply_http_headers_helper () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::apply_http_headers_helper;";
      root = "runtime"; leaves = ["runtime::apply_http_headers_helper"] }
  let use_mcp_sandbox_launcher_meta_key () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use sandbox_metadata::MCP_SANDBOX_LAUNCHER_META_KEY;";
      root = "sandbox_metadata"; leaves = ["sandbox_metadata::MCP_SANDBOX_LAUNCHER_META_KEY"] }
  let use_mcp_sandbox_state_capability () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use sandbox_metadata::MCP_SANDBOX_STATE_CAPABILITY;";
      root = "sandbox_metadata"; leaves = ["sandbox_metadata::MCP_SANDBOX_STATE_CAPABILITY"] }
  let use_mcp_sandbox_state_meta_capability () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use sandbox_metadata::MCP_SANDBOX_STATE_META_CAPABILITY;";
      root = "sandbox_metadata"; leaves = ["sandbox_metadata::MCP_SANDBOX_STATE_META_CAPABILITY"] }
  let use_sandboxstate () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use sandbox_metadata::SandboxState;";
      root = "sandbox_metadata"; leaves = ["sandbox_metadata::SandboxState"] }
  let use_mcpserverkey () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use server_key::McpServerKey;";
      root = "server_key"; leaves = ["server_key::McpServerKey"] }
  let use_mcptoolcatalogcache () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_catalog_cache::McpToolCatalogCache;";
      root = "tool_catalog_cache"; leaves = ["tool_catalog_cache::McpToolCatalogCache"] }
  let use_mcptoolrequestmetahook () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_request_meta::McpToolRequestMetaHook;";
      root = "tool_request_meta"; leaves = ["tool_request_meta::McpToolRequestMetaHook"] }
  let use_mcptoolrequestmetaprovider () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_request_meta::McpToolRequestMetaProvider;";
      root = "tool_request_meta"; leaves = ["tool_request_meta::McpToolRequestMetaProvider"] }
  let use_toolinfo () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tools::ToolInfo;";
      root = "tools"; leaves = ["tools::ToolInfo"] }
  let use_trustedaccesscontext () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use trusted_access::TrustedAccessContext;";
      root = "trusted_access"; leaves = ["trusted_access::TrustedAccessContext"] }
  let use_mcpcatalogbuilder () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use catalog::McpCatalogBuilder;";
      root = "catalog"; leaves = ["catalog::McpCatalogBuilder"] }
  let use_mcpenvironmentauthority () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use catalog::McpEnvironmentAuthority;";
      root = "catalog"; leaves = ["catalog::McpEnvironmentAuthority"] }
  let use_mcppluginattribution () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use catalog::McpPluginAttribution;";
      root = "catalog"; leaves = ["catalog::McpPluginAttribution"] }
  let use_mcpserverconflict () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use catalog::McpServerConflict;";
      root = "catalog"; leaves = ["catalog::McpServerConflict"] }
  let use_mcpserverconflictaction () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use catalog::McpServerConflictAction;";
      root = "catalog"; leaves = ["catalog::McpServerConflictAction"] }
  let use_mcpserverexposure () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use catalog::McpServerExposure;";
      root = "catalog"; leaves = ["catalog::McpServerExposure"] }
  let use_mcpserverregistration () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use catalog::McpServerRegistration;";
      root = "catalog"; leaves = ["catalog::McpServerRegistration"] }
  let use_mcpserversource () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use catalog::McpServerSource;";
      root = "catalog"; leaves = ["catalog::McpServerSource"] }
  let use_resolvedmcpcatalog () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use catalog::ResolvedMcpCatalog;";
      root = "catalog"; leaves = ["catalog::ResolvedMcpCatalog"] }
  let use_resolvedmcpserver () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use catalog::ResolvedMcpServer;";
      root = "catalog"; leaves = ["catalog::ResolvedMcpServer"] }
  let use_codex_apps_mcp_server_name () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::CODEX_APPS_MCP_SERVER_NAME;";
      root = "mcp"; leaves = ["mcp::CODEX_APPS_MCP_SERVER_NAME"] }
  let use_default_optional_mcp_startup_grace () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::DEFAULT_OPTIONAL_MCP_STARTUP_GRACE;";
      root = "mcp"; leaves = ["mcp::DEFAULT_OPTIONAL_MCP_STARTUP_GRACE"] }
  let use_mcpclientconfig () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::McpClientConfig;";
      root = "mcp"; leaves = ["mcp::McpClientConfig"] }
  let use_mcpconfig () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::McpConfig;";
      root = "mcp"; leaves = ["mcp::McpConfig"] }
  let use_mcpserverpermissions () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::McpServerPermissions;";
      root = "mcp"; leaves = ["mcp::McpServerPermissions"] }
  let use_toolplugincontext () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::ToolPluginContext;";
      root = "mcp"; leaves = ["mcp::ToolPluginContext"] }
  let use_effectivemcpserver () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use server::EffectiveMcpServer;";
      root = "server"; leaves = ["server::EffectiveMcpServer"] }
  let use_codexappsauthelicitation () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_elicitation::CodexAppsAuthElicitation;";
      root = "auth_elicitation"; leaves = ["auth_elicitation::CodexAppsAuthElicitation"] }
  let use_codexappsauthelicitationplan () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_elicitation::CodexAppsAuthElicitationPlan;";
      root = "auth_elicitation"; leaves = ["auth_elicitation::CodexAppsAuthElicitationPlan"] }
  let use_codexappsconnectorauthfailure () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_elicitation::CodexAppsConnectorAuthFailure;";
      root = "auth_elicitation"; leaves = ["auth_elicitation::CodexAppsConnectorAuthFailure"] }
  let use_mcp_tool_codex_apps_meta_key () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_elicitation::MCP_TOOL_CODEX_APPS_META_KEY;";
      root = "auth_elicitation"; leaves = ["auth_elicitation::MCP_TOOL_CODEX_APPS_META_KEY"] }
  let use_auth_elicitation_completed_result () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_elicitation::auth_elicitation_completed_result;";
      root = "auth_elicitation"; leaves = ["auth_elicitation::auth_elicitation_completed_result"] }
  let use_auth_elicitation_id () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_elicitation::auth_elicitation_id;";
      root = "auth_elicitation"; leaves = ["auth_elicitation::auth_elicitation_id"] }
  let use_build_auth_elicitation () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_elicitation::build_auth_elicitation;";
      root = "auth_elicitation"; leaves = ["auth_elicitation::build_auth_elicitation"] }
  let use_build_auth_elicitation_plan () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_elicitation::build_auth_elicitation_plan;";
      root = "auth_elicitation"; leaves = ["auth_elicitation::build_auth_elicitation_plan"] }
  let use_connector_auth_failure_from_tool_result () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_elicitation::connector_auth_failure_from_tool_result;";
      root = "auth_elicitation"; leaves = ["auth_elicitation::connector_auth_failure_from_tool_result"] }
  let use_is_connector_auth_failure_from_tool_result () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth_elicitation::is_connector_auth_failure_from_tool_result;";
      root = "auth_elicitation"; leaves = ["auth_elicitation::is_connector_auth_failure_from_tool_result"] }
  let use_codex_apps_tools_cache_key () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = ["/// Backward-compatible name for the Codex Apps runtime context key builder."];
      header = "pub use codex_connectors::connector_runtime_context_key as codex_apps_tools_cache_key;";
      root = "codex_connectors"; leaves = ["codex_connectors::connector_runtime_context_key as codex_apps_tools_cache_key"] }
  let use_codex_apps_mcp_server_config () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::codex_apps_mcp_server_config;";
      root = "mcp"; leaves = ["mcp::codex_apps_mcp_server_config"] }
  let use_configured_mcp_servers () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::configured_mcp_servers;";
      root = "mcp"; leaves = ["mcp::configured_mcp_servers"] }
  let use_effective_mcp_servers () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::effective_mcp_servers;";
      root = "mcp"; leaves = ["mcp::effective_mcp_servers"] }
  let use_host_owned_codex_apps_enabled () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::host_owned_codex_apps_enabled;";
      root = "mcp"; leaves = ["mcp::host_owned_codex_apps_enabled"] }
  let use_hosted_plugin_runtime_mcp_server_config () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::hosted_plugin_runtime_mcp_server_config;";
      root = "mcp"; leaves = ["mcp::hosted_plugin_runtime_mcp_server_config"] }
  let use_tool_plugin_context () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::tool_plugin_context;";
      root = "mcp"; leaves = ["mcp::tool_plugin_context"] }
  let use_pluginmcpconfigparseoutcome () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use plugin_config::PluginMcpConfigParseOutcome;";
      root = "plugin_config"; leaves = ["plugin_config::PluginMcpConfigParseOutcome"] }
  let use_pluginmcpserverparseerror () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use plugin_config::PluginMcpServerParseError;";
      root = "plugin_config"; leaves = ["plugin_config::PluginMcpServerParseError"] }
  let use_normalize_executor_plugin_mcp_declarations () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use plugin_config::normalize_executor_plugin_mcp_declarations;";
      root = "plugin_config"; leaves = ["plugin_config::normalize_executor_plugin_mcp_declarations"] }
  let use_parse_agent_plugin_mcp_config () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use plugin_config::parse_agent_plugin_mcp_config;";
      root = "plugin_config"; leaves = ["plugin_config::parse_agent_plugin_mcp_config"] }
  let use_parse_executor_plugin_mcp_config () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use plugin_config::parse_executor_plugin_mcp_config;";
      root = "plugin_config"; leaves = ["plugin_config::parse_executor_plugin_mcp_config"] }
  let use_parse_plugin_mcp_config () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use plugin_config::parse_plugin_mcp_config;";
      root = "plugin_config"; leaves = ["plugin_config::parse_plugin_mcp_config"] }
  let use_parse_plugin_mcp_declarations () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use plugin_config::parse_plugin_mcp_declarations;";
      root = "plugin_config"; leaves = ["plugin_config::parse_plugin_mcp_declarations"] }
  let use_mcpserverstatussnapshot () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::McpServerStatusSnapshot;";
      root = "mcp"; leaves = ["mcp::McpServerStatusSnapshot"] }
  let use_mcpsnapshotdetail () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::McpSnapshotDetail;";
      root = "mcp"; leaves = ["mcp::McpSnapshotDetail"] }
  let use_collect_mcp_server_status_snapshot_with_detail () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::collect_mcp_server_status_snapshot_with_detail;";
      root = "mcp"; leaves = ["mcp::collect_mcp_server_status_snapshot_with_detail"] }
  let use_read_mcp_resource () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::read_mcp_resource;";
      root = "mcp"; leaves = ["mcp::read_mcp_resource"] }
  let use_mcpauthstatusentry () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::McpAuthStatusEntry;";
      root = "mcp"; leaves = ["mcp::McpAuthStatusEntry"] }
  let use_mcpoauthloginconfig () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::McpOAuthLoginConfig;";
      root = "mcp"; leaves = ["mcp::McpOAuthLoginConfig"] }
  let use_mcpoauthloginsupport () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::McpOAuthLoginSupport;";
      root = "mcp"; leaves = ["mcp::McpOAuthLoginSupport"] }
  let use_mcpoauthscopessource () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::McpOAuthScopesSource;";
      root = "mcp"; leaves = ["mcp::McpOAuthScopesSource"] }
  let use_resolvedmcpoauthscopes () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::ResolvedMcpOAuthScopes;";
      root = "mcp"; leaves = ["mcp::ResolvedMcpOAuthScopes"] }
  let use_compute_auth_statuses () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::compute_auth_statuses;";
      root = "mcp"; leaves = ["mcp::compute_auth_statuses"] }
  let use_discover_supported_scopes () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::discover_supported_scopes;";
      root = "mcp"; leaves = ["mcp::discover_supported_scopes"] }
  let use_oauth_login_support () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::oauth_login_support;";
      root = "mcp"; leaves = ["mcp::oauth_login_support"] }
  let use_resolve_oauth_callback () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::resolve_oauth_callback;";
      root = "mcp"; leaves = ["mcp::resolve_oauth_callback"] }
  let use_resolve_oauth_scopes () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::resolve_oauth_scopes;";
      root = "mcp"; leaves = ["mcp::resolve_oauth_scopes"] }
  let use_should_retry_without_scopes () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::should_retry_without_scopes;";
      root = "mcp"; leaves = ["mcp::should_retry_without_scopes"] }
  let use_declared_openai_file_input_param_names () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_apps::declared_openai_file_input_param_names;";
      root = "codex_apps"; leaves = ["codex_apps::declared_openai_file_input_param_names"] }
  let use_mcppermissionpromptautoapprovecontext () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::McpPermissionPromptAutoApproveContext;";
      root = "mcp"; leaves = ["mcp::McpPermissionPromptAutoApproveContext"] }
  let use_mcp_permission_prompt_is_auto_approved () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::mcp_permission_prompt_is_auto_approved;";
      root = "mcp"; leaves = ["mcp::mcp_permission_prompt_is_auto_approved"] }
  let use_qualified_mcp_tool_name_prefix () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::qualified_mcp_tool_name_prefix;";
      root = "mcp"; leaves = ["mcp::qualified_mcp_tool_name_prefix"] }
  let use_emastate () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ema_account::EmaState;";
      root = "ema_account"; leaves = ["ema_account::EmaState"] }
  let use_mcprequestedits () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_rmcp_client::McpRequestEdits;";
      root = "codex_rmcp_client"; leaves = ["codex_rmcp_client::McpRequestEdits"] }
  let use_mcprequesthook () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_rmcp_client::McpRequestHook;";
      root = "codex_rmcp_client"; leaves = ["codex_rmcp_client::McpRequestHook"] }
  let use_mcprequesthookprovider () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_rmcp_client::McpRequestHookProvider;";
      root = "codex_rmcp_client"; leaves = ["codex_rmcp_client::McpRequestHookProvider"] }
  let use_mcprequestlike () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_rmcp_client::McpRequestLike;";
      root = "codex_rmcp_client"; leaves = ["codex_rmcp_client::McpRequestLike"] }
  let use_metadataedit () : reexport_decl =
    { source = "codex-mcp/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_rmcp_client::MetadataEdit;";
      root = "codex_rmcp_client"; leaves = ["codex_rmcp_client::MetadataEdit"] }
  let all = [
    use_mcprequestauth ();
    use_mcprequestauthprovider ();
    use_mcpbinding ();
    use_mcppermissionsource ();
    use_preparedmcpcall ();
    use_mcpresourcelisting ();
    use_client_mcp_extensions ();
    use_codexappstoolsnapshot ();
    use_mcpprotocolmode ();
    use_networkpolicymetadata ();
    use_networkpolicymetadataprovider ();
    use_tool_is_model_visible ();
    use_mcp_connection_lease_meta_key ();
    use_mcpconnectionpool ();
    use_elicitationlifecycle ();
    use_elicitationpolicy ();
    use_elicitationreviewrequest ();
    use_elicitationreviewer ();
    use_elicitationreviewerhandle ();
    use_ema_auth_scope ();
    use_mcpeventstreamopener ();
    use_parentmcpbindings ();
    use_codexappsresourcelistparams ();
    use_mcpeventcatalogsnapshot ();
    use_mcpeventdefinition ();
    use_mcpeventnotification ();
    use_mcpeventstream ();
    use_mcpresourceclient ();
    use_mcpresourceclientauthkey ();
    use_mcpresourceclientcachekey ();
    use_mcpresourcepage ();
    use_mcpresourcereadresult ();
    use_mcpresourceservercachekey ();
    use_set_resource_target ();
    use_readresourcerequestparams ();
    use_mcp_network_policy_meta_capability ();
    use_mcpruntime ();
    use_mcpruntimecontext ();
    use_mcpruntimeinput ();
    use_mcpstartuppolicy ();
    use_mcpstatusselection ();
    use_mcptoolcallresult ();
    use_mcptoolstartup ();
    use_apply_http_headers_helper ();
    use_mcp_sandbox_launcher_meta_key ();
    use_mcp_sandbox_state_capability ();
    use_mcp_sandbox_state_meta_capability ();
    use_sandboxstate ();
    use_mcpserverkey ();
    use_mcptoolcatalogcache ();
    use_mcptoolrequestmetahook ();
    use_mcptoolrequestmetaprovider ();
    use_toolinfo ();
    use_trustedaccesscontext ();
    use_mcpcatalogbuilder ();
    use_mcpenvironmentauthority ();
    use_mcppluginattribution ();
    use_mcpserverconflict ();
    use_mcpserverconflictaction ();
    use_mcpserverexposure ();
    use_mcpserverregistration ();
    use_mcpserversource ();
    use_resolvedmcpcatalog ();
    use_resolvedmcpserver ();
    use_codex_apps_mcp_server_name ();
    use_default_optional_mcp_startup_grace ();
    use_mcpclientconfig ();
    use_mcpconfig ();
    use_mcpserverpermissions ();
    use_toolplugincontext ();
    use_effectivemcpserver ();
    use_codexappsauthelicitation ();
    use_codexappsauthelicitationplan ();
    use_codexappsconnectorauthfailure ();
    use_mcp_tool_codex_apps_meta_key ();
    use_auth_elicitation_completed_result ();
    use_auth_elicitation_id ();
    use_build_auth_elicitation ();
    use_build_auth_elicitation_plan ();
    use_connector_auth_failure_from_tool_result ();
    use_is_connector_auth_failure_from_tool_result ();
    use_codex_apps_tools_cache_key ();
    use_codex_apps_mcp_server_config ();
    use_configured_mcp_servers ();
    use_effective_mcp_servers ();
    use_host_owned_codex_apps_enabled ();
    use_hosted_plugin_runtime_mcp_server_config ();
    use_tool_plugin_context ();
    use_pluginmcpconfigparseoutcome ();
    use_pluginmcpserverparseerror ();
    use_normalize_executor_plugin_mcp_declarations ();
    use_parse_agent_plugin_mcp_config ();
    use_parse_executor_plugin_mcp_config ();
    use_parse_plugin_mcp_config ();
    use_parse_plugin_mcp_declarations ();
    use_mcpserverstatussnapshot ();
    use_mcpsnapshotdetail ();
    use_collect_mcp_server_status_snapshot_with_detail ();
    use_read_mcp_resource ();
    use_mcpauthstatusentry ();
    use_mcpoauthloginconfig ();
    use_mcpoauthloginsupport ();
    use_mcpoauthscopessource ();
    use_resolvedmcpoauthscopes ();
    use_compute_auth_statuses ();
    use_discover_supported_scopes ();
    use_oauth_login_support ();
    use_resolve_oauth_callback ();
    use_resolve_oauth_scopes ();
    use_should_retry_without_scopes ();
    use_declared_openai_file_input_param_names ();
    use_mcppermissionpromptautoapprovecontext ();
    use_mcp_permission_prompt_is_auto_approved ();
    use_qualified_mcp_tool_name_prefix ();
    use_emastate ();
    use_mcprequestedits ();
    use_mcprequesthook ();
    use_mcprequesthookprovider ();
    use_mcprequestlike ();
    use_metadataedit ();
  ]
end

module CodexMcpSrcMcpMod = struct
  let use_mcpauthstatusentry () : reexport_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::McpAuthStatusEntry;";
      root = "auth"; leaves = ["auth::McpAuthStatusEntry"] }
  let use_mcpoauthloginconfig () : reexport_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::McpOAuthLoginConfig;";
      root = "auth"; leaves = ["auth::McpOAuthLoginConfig"] }
  let use_mcpoauthloginsupport () : reexport_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::McpOAuthLoginSupport;";
      root = "auth"; leaves = ["auth::McpOAuthLoginSupport"] }
  let use_mcpoauthscopessource () : reexport_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::McpOAuthScopesSource;";
      root = "auth"; leaves = ["auth::McpOAuthScopesSource"] }
  let use_resolvedmcpoauthscopes () : reexport_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::ResolvedMcpOAuthScopes;";
      root = "auth"; leaves = ["auth::ResolvedMcpOAuthScopes"] }
  let use_compute_auth_statuses () : reexport_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::compute_auth_statuses;";
      root = "auth"; leaves = ["auth::compute_auth_statuses"] }
  let use_discover_supported_scopes () : reexport_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::discover_supported_scopes;";
      root = "auth"; leaves = ["auth::discover_supported_scopes"] }
  let use_oauth_login_support () : reexport_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::oauth_login_support;";
      root = "auth"; leaves = ["auth::oauth_login_support"] }
  let use_resolve_oauth_callback () : reexport_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::resolve_oauth_callback;";
      root = "auth"; leaves = ["auth::resolve_oauth_callback"] }
  let use_resolve_oauth_scopes () : reexport_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::resolve_oauth_scopes;";
      root = "auth"; leaves = ["auth::resolve_oauth_scopes"] }
  let use_should_retry_without_scopes () : reexport_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use auth::should_retry_without_scopes;";
      root = "auth"; leaves = ["auth::should_retry_without_scopes"] }
  let all = [
    use_mcpauthstatusentry ();
    use_mcpoauthloginconfig ();
    use_mcpoauthloginsupport ();
    use_mcpoauthscopessource ();
    use_resolvedmcpoauthscopes ();
    use_compute_auth_statuses ();
    use_discover_supported_scopes ();
    use_oauth_login_support ();
    use_resolve_oauth_callback ();
    use_resolve_oauth_scopes ();
    use_should_retry_without_scopes ();
  ]
end

module CodexMcpSrcPluginConfig = struct
  let use_parse_agent_plugin_mcp_config () : reexport_decl =
    { source = "codex-mcp/src/plugin_config.rs"; visibility = "pub";
      attributes = [];
      header = "pub use agent_plugin_config::parse_agent_plugin_mcp_config;";
      root = "agent_plugin_config"; leaves = ["agent_plugin_config::parse_agent_plugin_mcp_config"] }
  let all = [
    use_parse_agent_plugin_mcp_config ();
  ]
end

module CodexMcpSrcRmcpClient = struct
  let use_managedclient () : reexport_decl =
    { source = "codex-mcp/src/rmcp_client.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use managed_client::ManagedClient;";
      root = "managed_client"; leaves = ["managed_client::ManagedClient"] }
  let all = [
    use_managedclient ();
  ]
end

module CodexMcpSrcRuntime = struct
  let use_mcpstatusselection () : reexport_decl =
    { source = "codex-mcp/src/runtime.rs"; visibility = "pub";
      attributes = [];
      header = "pub use status::McpStatusSelection;";
      root = "status"; leaves = ["status::McpStatusSelection"] }
  let all = [
    use_mcpstatusselection ();
  ]
end

let all_decls =
  List.concat [
    CodexMcpSrcCodexApps.all;
    CodexMcpSrcConnectionManager.all;
    CodexMcpSrcLib.all;
    CodexMcpSrcMcpMod.all;
    CodexMcpSrcPluginConfig.all;
    CodexMcpSrcRmcpClient.all;
    CodexMcpSrcRuntime.all;
  ]
let total_leaves = total_leaves_of all_decls
