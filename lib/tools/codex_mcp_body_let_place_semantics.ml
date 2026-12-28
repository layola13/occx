(*
   Completeness deepening round 53 (2026-12-25, tools line):
   body-level remaining plain place-expression let bindings
   [let <pat> = <place>;] (495 occurrences over 16 of
   the 18 owning crates; see codex_body_let_place_semantics
   for the census definition, the 64,250 primary-lens total
   and the shared semantic core). This module bodies
   codex-mcp 56 occurrences (test-file 11)
   semantic 1:1, each occurrence a record of source, line,
   end_line, pattern_kind ([ident] / [mut-ident] / [struct] /
   [tuple] / [slice] / [ctor]), place_kind (prefix and shape:
   [plain]/[ref]/[ref-mut]/[reborrow]/[deref] over
   [ident]/[field]/[path]/[index]), context (what immediately
   precedes the binding), terminator ([semicolon]) and
   binding text verbatim with whitespace outside string
   literals collapsed (comments dropped where collapsing
   would let them swallow code), in source order. ococ
   overlap: OCaml rebinds values and record fields with
   [let] too but has no Rust place/borrow distinction,
   [&mut] exclusive reborrow or index-place surface;
   registered only, no replacement.
*)

open Codex_body_let_place_semantics

let bodied_occurrences = 56

let all_occurrences : place_let list = [
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 378; end_line = 378;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut remaining = value;" };
  { source = "codex-mcp/src/auth_elicitation.rs"; line = 354; end_line = 354;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut successful_result = result;" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 116; end_line = 116;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout = managed.tool_timeout;" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 147; end_line = 147;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout = managed.tool_timeout;" };
  { source = "codex-mcp/src/catalog.rs"; line = 641; end_line = 641;
    pattern_kind = "mut-ident"; place_kind = "deref-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut registration = *registration;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 273; end_line = 273;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "block-head"; terminator = "semicolon";
    text = "let client = &self.connection.client;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 369; end_line = 369;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "block-head"; terminator = "semicolon";
    text = "let environment = &self.metadata.environment_id;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 459; end_line = 479;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpRuntimeInput { startup_policy, config, \
     network_policy_metadata, plugins_available: _, \
     ready_selected_capability_roots: _, mcp_servers, submit_id, \
     tx_event, startup_cancellation_token, runtime_context, \
     codex_apps_tools_cache, tool_catalog_cache, \
     codex_apps_tools_cache_key, client_mcp_extensions, auth, \
     auth_manager, runtime_auth, elicitation_reviewer, \
     elicitation_lifecycle, } = input;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 480; end_line = 480;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let store_mode = config.mcp_oauth_credentials_store_mode;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 481; end_line = 481;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let keyring_backend_kind = config.auth_keyring_backend_kind;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 482; end_line = 482;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let oauth_refresh_mode = config.oauth_refresh_mode;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 484; end_line = 484;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prefix_mcp_tool_names = config.prefix_mcp_tool_names;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 486; end_line = 486;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let default_protocol_mode = config.client.protocol_mode;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 487; end_line = 487;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let host_owned_apps_protocol_mode = \
     config.host_owned_apps_protocol_mode;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 542; end_line = 542;
    pattern_kind = "ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup_submit_id = submit_id;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 874; end_line = 874;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connection = &previous_view.connection;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1611; end_line = 1611;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let view = &self.servers[key];" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1691; end_line = 1691;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let environment_id = &view.metadata.environment_id;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1769; end_line = 1769;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = &view.connection.client;" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 60; end_line = 60;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout = view.tool_timeout;" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 106; end_line = 106;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout = view.tool_timeout;" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 206; end_line = 206;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connection = &view.connection;" };
  { source = "codex-mcp/src/connection_manager/status.rs"; line = 25; end_line = 25;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "block-head"; terminator = "semicolon";
    text = "let client = &view.connection.client;" };
  { source = "codex-mcp/src/connection_manager/status.rs"; line = 47; end_line = 47;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connection = &view.connection;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 143; end_line = 143;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "block-head"; terminator = "semicolon";
    text = "let apps = &self.connection.client;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 152; end_line = 152;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let catalog = &client.tool_catalog;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 207; end_line = 207;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let client = &view.connection.client;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 418; end_line = 418;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "block-head"; terminator = "semicolon";
    text = "let client = &view.connection.client;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 531; end_line = 531;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let optional_mcp_startup_grace = \
     config.optional_mcp_startup_grace;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 547; end_line = 547;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let catalog = &config.mcp_server_catalog;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2551; end_line = 2551;
    pattern_kind = "ident"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let name = CODEX_APPS_MCP_SERVER_NAME;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3487; end_line = 3487;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let grace = config.optional_mcp_startup_grace;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5264; end_line = 5264;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool = &tools[0];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5334; end_line = 5334;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut remote_config = local_config;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5379; end_line = 5379;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let local = \
     &servers[&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5521; end_line = 5521;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remote_server = \
     &mcp_servers[&McpServerKey::unscoped(\"fake-first-party\")];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6380; end_line = 6380;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut restored = original;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7852; end_line = 7852;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut new_config = old_config;" };
  { source = "codex-mcp/src/elicitation.rs"; line = 558; end_line = 563;
    pattern_kind = "struct"; place_kind = "ref-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ElicitationAuthority { config, reviewer, lifecycle, .. } \
     = &authority;" };
  { source = "codex-mcp/src/event_stream.rs"; line = 71; end_line = 71;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "block-head"; terminator = "semicolon";
    text = "let connection = &self.connection;" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 216; end_line = 216;
    pattern_kind = "ident"; place_kind = "ref-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let account_grant = &account_grant;" };
  { source = "codex-mcp/src/resource_client.rs"; line = 130; end_line = 130;
    pattern_kind = "mut-ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut params = notification.params;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 387; end_line = 387;
    pattern_kind = "ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancel_token_for_fut = cancel_token;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 965; end_line = 965;
    pattern_kind = "ident"; place_kind = "ref-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let meta = &meta;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 969; end_line = 969;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut params = params;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1136; end_line = 1136;
    pattern_kind = "mut-ident"; place_kind = "plain-field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut tool_def = tool.tool;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1137; end_line = 1137;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connector_id = tool.connector_id;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1138; end_line = 1138;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connector_name = tool.connector_name;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1139; end_line = 1139;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connector_description = tool.connector_description;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1259; end_line = 1276;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let StartServerTaskParams { server_key, sharing_declined, \
     publish_apps, is_codex_apps_mcp_server, session_tags, \
     startup_timeout, tx_event, elicitation_requests, \
     codex_apps_tools_cache_context, mut \
     tool_catalog_cache_context, tool_catalog_fetch_ticket, \
     client_elicitation_capability, client_mcp_extensions, \
     auth_changes, catalog_item_limit, server_capabilities, } = \
     params;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1683; end_line = 1683;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerConfig { transport, .. } = config;" };
  { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 78; end_line = 78;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut expected = original;" };
  { source = "codex-mcp/src/runtime.rs"; line = 531; end_line = 531;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plugins_available = input.plugins_available;" };
  { source = "codex-mcp/src/sandbox_metadata_tests.rs"; line = 58; end_line = 58;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut extended = serialized;" };
  { source = "codex-mcp/src/tool_catalog_cache.rs"; line = 368; end_line = 368;
    pattern_kind = "tuple"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let (client_elicitation_capability, client_mcp_extensions) = \
     client_context;" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 616; end_line = 616;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_manager = &context.auth_manager;" };
]
