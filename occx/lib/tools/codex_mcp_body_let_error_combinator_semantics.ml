(*
   Completeness deepening round 55 (2026-12-25, tools line):
   body-level remaining error-supplying combinator let
   bindings [let <pat> = <expr>.map_err(..)?;] /
   [.ok_or_else(..)?;] / [.ok_or(..)?;] (501 occurrences
   over 15 of the 18 owning crates; see
   codex_body_let_error_combinator_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies
   mcp 46 occurrences (test-file 0; codex-mcp 46)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple]), tail_kind ([map_err] / [ok_or_else] /
   [ok_or]), context (what immediately precedes
   the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string
   literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order. ococ overlap: OCaml [Result.map_error] /
   [Option.to_result] supply the same error value but
   there is no method-tail combinator grammar or eager
   [ok_or] argument surface; registered only, no
   replacement.
*)

open Codex_body_let_error_combinator_semantics

let bodied_occurrences = 46

let all_occurrences : error_combinator_let list = [
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 116; end_line = 118;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let object = value .as_object() .ok_or_else(|| \"Agent Plugins MCP \
     server must be an object\".to_string())?;" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 124; end_line = 125;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let server = serde_json::from_value::<AgentPluginMcpServer>(value)\
     .map_err(|err| err.to_string())?;" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 289; end_line = 290;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let parsed = url::Url::parse(raw_url) .map_err(|err| \
     format!(\"invalid Agent Plugins MCP URL `{raw_url}`: {err}\"))?;" };
  { source = "codex-mcp/src/auth.rs"; line = 148; end_line = 150;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = runtime.slot.get().ok_or_else(|| { \
     AuthError::Build(\"runtime authentication is not \
     initialized\".to_string()) })?;" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 66; end_line = 68;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let managed = self .client(server) .ok_or_else(|| anyhow!(\"MCP \
     server '{server}' was not ready for this step\"))?;" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 80; end_line = 82;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let managed = self .client(server) .ok_or_else(|| anyhow!(\"MCP \
     server '{server}' was not ready for this step\"))?;" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 94; end_line = 96;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let managed = self .client(server) .ok_or_else(|| anyhow!(\"MCP \
     server '{server}' was not ready for this step\"))?;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1632; end_line = 1634;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let view = self .server(server) .ok_or_else(|| anyhow!(\"unknown \
     MCP server '{server}'\"))?;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1653; end_line = 1655;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let view = self .server(server_key) .ok_or_else(|| \
     anyhow!(\"unknown MCP server '{server_key}'\"))?;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1663; end_line = 1670;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let client = view .connection .client .ready_client() \
     .ok_or_else(|| { tracing::error!(server = %server_key, tool = \
     ?tool, \"MCP tool call failed: server is not connected\"); \
     anyhow!(\"MCP server '{server_key}' is not connected\") })?;" };
  { source = "codex-mcp/src/connection_manager/network_policy.rs"; line = 71; end_line = 73;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy = policy .as_ref() .map_err(|error| \
     anyhow::anyhow!(\"{error:#}\"))?;" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 220; end_line = 222;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let key = self .resolve_server_name(name) .ok_or_else(|| \
     anyhow!(\"unknown MCP server '{name}'\"))?;" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 227; end_line = 229;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let view = self .server(key) .ok_or_else(|| anyhow!(\"unknown MCP \
     server '{key}'\"))?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 807; end_line = 810;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let view = self .servers .get(advertised_tool.server_key()) \
     .ok_or_else(unavailable)?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 825; end_line = 833;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current_tool = snapshot .tools .iter() .find(|tool| { \
     tool.server_name() == server_name && tool.tool.name == \
     advertised_tool.tool.name && tool.connector_id == \
     advertised_tool.connector_id }) .ok_or_else(unavailable)?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 834; end_line = 842;
    pattern_kind = "mut-ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut tool_info = view .prepare_tools_for_model( \
     vec![current_tool.clone()], &self.tool_plugin_context, \
     config.mcp_server_catalog.exposure(), ) .pop() \
     .filter(tool_is_model_visible) .ok_or_else(unavailable)?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 935; end_line = 938;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let view = self .servers \
     .get(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) \
     .ok_or_else(|| anyhow!(\"unknown MCP server \
     '{CODEX_APPS_MCP_SERVER_NAME}'\"))?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 971; end_line = 974;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let view = self .servers \
     .get(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) \
     .ok_or_else(|| anyhow!(\"unknown MCP server \
     '{CODEX_APPS_MCP_SERVER_NAME}'\"))?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1025; end_line = 1028;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let view = self .servers \
     .get(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) \
     .ok_or_else(|| anyhow!(\"unknown MCP server \
     '{CODEX_APPS_MCP_SERVER_NAME}'\"))?;" };
  { source = "codex-mcp/src/elicitation.rs"; line = 247; end_line = 250;
    pattern_kind = "mut-ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self .requests .lock() .map_err(|_| \
     anyhow!(\"elicitation request router unavailable\"))?;" };
  { source = "codex-mcp/src/elicitation.rs"; line = 318; end_line = 320;
    pattern_kind = "tuple"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (responder, _terminal_action) = self .take_responder(&key)? \
     .ok_or_else(|| anyhow!(\"elicitation request not found\"))?;" };
  { source = "codex-mcp/src/elicitation.rs"; line = 384; end_line = 387;
    pattern_kind = "mut-ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self .requests .lock() .map_err(|_| \
     anyhow!(\"elicitation request router unavailable\"))?;" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 79; end_line = 79;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "block-head"; terminator = "semicolon";
    text = "let scope = ema_auth_scope(auth).ok_or(EmaAuthFailure::Reauthentic\
     ationRequired)?;" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 66; end_line = 70;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let account = auth .manager .lease_account_oauth_grant() .await \
     .map_err(|_| EmaErrorDetail::new(\"enterprise MCP account \
     credential read failed\"))?;" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 86; end_line = 94;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let snapshot = connection .local_credentials(registration.idp()) \
     .await? .ok_or_else(|| { \
     anyhow::Error::new(EmaAuthFailure::ReauthenticationRequired).conte\
     xt( account_configuration_issue(&auth.account, registration.idp()) \
     .unwrap_or(\"Complete enterprise sign-in to use this MCP \
     server\"), ) })?;" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 149; end_line = 155;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let lease = self .auth .manager .lease_account_oauth_grant() \
     .await .map_err(|_| EmaErrorDetail::new(\"enterprise MCP account \
     credential read failed\"))? \
     .ok_or(EmaAuthFailure::ReauthenticationRequired)?;" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 188; end_line = 188;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "block-head"; terminator = "semicolon";
    text = "let grant = account.ok_or(EmaAuthFailure::ReauthenticationRequired\
     )?;" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 201; end_line = 209;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let lease = self .auth .manager .lease_account_oauth_grant() \
     .await .map_err(|_| { EmaErrorDetail::new(\"enterprise MCP account \
     credential read failed\") })? \
     .ok_or(EmaAuthFailure::ReauthenticationRequired)?;" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 388; end_line = 390;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let http_client = runtime_context \
     .resolve_http_client(server_name, config) \
     .map_err(anyhow::Error::msg)?;" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 188; end_line = 189;
    pattern_kind = "mut-ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut config = serde_json::from_value::<McpServerConfig>(JsonVal\
     ue::Object(object)) .map_err(|err| err.to_string())?;" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 209; end_line = 211;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::parse(configured_cwd) .or_else(|_| \
     root.join(configured_cwd)) .map_err(|err| format!(\"invalid cwd \
     `{configured_cwd}`: {err}\"))?;" };
  { source = "codex-mcp/src/resource_client.rs"; line = 287; end_line = 289;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = connections .resolve_server_name(server) .ok_or_else(|| \
     anyhow!(\"unknown MCP server '{server}'\"))?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1323; end_line = 1323;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initialize_result = \
     initialize_result.map_err(StartupOutcomeError::from)?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1339; end_line = 1345;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_change_notifications = crate::auth_changes::start( \
     Arc::clone(&client), &initialize_result.capabilities, \
     auth_changes, ) .await .map_err(StartupOutcomeError::from)?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1656; end_line = 1660;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let auth = ema_auth.ok_or_else(|| { \
     StartupOutcomeError::from(anyhow!( \"enterprise MCP requires a \
     thread with an account owner\" )) })??;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1679; end_line = 1680;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let resolved_environment = resolved_environment.map_err(|err| \
     StartupOutcomeError::from(anyhow!(err)))?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1694; end_line = 1696;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mode = server.stdio_protocol_mode(protocol_mode).ok_or_else(|| \
     { StartupOutcomeError::from(anyhow!(\"invalid parent socket \
     protocol mode\")) })?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1765; end_line = 1765;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let id = uuid::Uuid::parse_str(id).map_err(anyhow::Error::from)?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1766; end_line = 1768;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = runtime_context .desktop_http_client(id) \
     .map_err(anyhow::Error::from)?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1771; end_line = 1777;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = crate::runtime::apply_http_headers_helper_at( client, \
     server.config(), runtime_context.local_process_cwd(), Some(url), ) \
     .map_err(anyhow::Error::msg)?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1781; end_line = 1783;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let client = runtime_context \
     .http_client_for_server(server.config(), \
     resolved_environment.as_ref()) .map_err(|error| \
     StartupOutcomeError::from(anyhow!(error)))?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 844; end_line = 847;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = current .config .as_ref() .ok_or_else(|| \
     advertised_tool.unavailable_to_model_error())?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 1001; end_line = 1004;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = current .config .as_deref() .ok_or_else(|| \
     anyhow::anyhow!(\"MCP runtime is not configured\"))?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 1035; end_line = 1043;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = current .config .as_ref() .map(|config| { config \
     .mcp_server_catalog .resolve_server_key(server, environment_id) }) \
     .ok_or_else(|| anyhow::anyhow!(\"unknown MCP server \
     '{server}'\"))?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 1056; end_line = 1064;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_key = current .config .as_ref() .map(|config| { config \
     .mcp_server_catalog .resolve_server_key(server, environment_id) }) \
     .ok_or_else(|| anyhow::anyhow!(\"unknown MCP server \
     '{server}'\"))?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 1260; end_line = 1266;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connection = self .current .load() .connections \
     .event_stream_connection .clone() .ok_or_else(|| \
     anyhow::anyhow!(\"Event subscriptions are unavailable for this \
     task\"))?;" };
]
