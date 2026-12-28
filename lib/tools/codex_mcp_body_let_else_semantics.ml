(* Completeness deepening round 40 (2026-12-25, tools
   line): body-level Option/Result constructor
   let-else bindings [let Some/Ok/Err(..) = .. else
   { .. };] (482 occurrences over the 18 owning
   crates; see codex_body_let_else_semantics for the
   census definition, the 64,250 primary-lens total
   and the shared semantic core).  This module bodies
   the mcp share: 153 occurrences
   (test-file 21; codex-mcp 70, rmcp-client 83) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   ([Some]/[Ok]/[Err]), context (what immediately
   precedes the binding), terminator ([;] throughout)
   and binding text verbatim with whitespace outside
   string literals collapsed (line comments dropped
   where collapsing would let them swallow code), in
   source order.  ococ
   overlap: none (OCaml has no Rust let-else surface;
   its refutable bindings go through [match] and
   exceptions); registered only, no replacement. *)

open Codex_body_let_else_semantics

let bodied_occurrences = 153

let all_occurrences : let_else list = [
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 218; end_line = 223;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(cwd_root) = parse_agent_plugin_cwd(cwd) else { return \
      Err( \
      \"Agent Plugins stdio `cwd` must be a contained `./`, `${PLUGIN_ROOT}`, or `${PLUGIN_DATA}` path\" \
      .to_string(), ); };" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 387; end_line = 390;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((index, placeholder, replacement)) = next else { \
      output.push_str(remaining); break; };" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 451; end_line = 456;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(component) = existing.components().next_back() else { \
      return Err(format!( \"failed to resolve path `{}`: {err}\", \
      path.display() )); };" };
  { source = "codex-mcp/src/auth_changes.rs"; line = 23; end_line = 30;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(mut changes) = changes.filter(|_| { capabilities \
      .experimental .as_ref() .is_some_and(|capabilities| \
      capabilities.contains_key(CAPABILITY)) }) else { return \
      Ok(None); };" };
  { source = "codex-mcp/src/binding.rs"; line = 331; end_line = 333;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(source) = \
      self.config.permission_source_for_server(self.server_key()) else \
      { unreachable!(\"prepared calls have a permission source\"); };" };
  { source = "codex-mcp/src/binding.rs"; line = 382; end_line = 384;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(server) = \
      self.config.mcp_server_catalog.server(self.server_key()) else { \
      return false; };" };
  { source = "codex-mcp/src/catalog.rs"; line = 617; end_line = 623;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(outcome) = winners .get(&key) .or_else(|| \
      winners.get(&McpServerKey::unscoped(actions[0].name()))) \
      .map(CatalogAction::conflict_action) else { continue; };" };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 226; end_line = 234;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(McpServerSource::Plugin(attribution)) = original \
      .server(&McpServerKey::in_environment( \
      DEFAULT_MCP_SERVER_ENVIRONMENT_ID, \"docs\", )) \
      .map(ResolvedMcpServer::source) else { \
      panic!(\"expected host-discovered plugin registration\"); };" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 287; end_line = 289;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(_validity) = validate() else { return Ok(None); };" };
  { source = "codex-mcp/src/codex_apps.rs"; line = 14; end_line = 19;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(connector_name) = connector_name .map(str::trim) \
      .filter(|name| !name.is_empty()) else { return \
      value.to_string(); };" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 30; end_line = 32;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(meta) = meta else { return Vec::new(); };" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 104; end_line = 106;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(schema) = schema.as_object() else { continue; };" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 172; end_line = 178;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(properties) = input_schema .as_object_mut() \
      .and_then(|schema| schema.get_mut(\"properties\")) \
      .and_then(JsonValue::as_object_mut) else { return; };" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 181; end_line = 183;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(property_schema) = properties.get_mut(field_name) else \
      { continue; };" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 189; end_line = 191;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(object) = schema.as_object_mut() else { return; };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 142; end_line = 144;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "let Err(error @ StartupOutcomeError::Failed { .. }) = &outcome \
      else { return outcome; };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 149; end_line = 151;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(client) = previous.client.ready_client() else { return \
      outcome; };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 192; end_line = 194;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Ok(desired_credentials) = desired.oauth_credentials() else { \
      return Some(client); };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 871; end_line = 873;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(previous_view) = previous.servers.get(&server_key) else \
      { continue; };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 875; end_line = 877;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(auth) = &connection.client.ema_auth else { continue; };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1346; end_line = 1348;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(server_name) = legacy_name(key.clone()) else { \
      continue; };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1363; end_line = 1365;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(server_name) = legacy_name(key) else { continue; };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1486; end_line = 1488;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(view) = self.server(server_name) else { return false; \
      };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1567; end_line = 1569;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(view) = self.server(server_name) else { return false; \
      };" };
  { source = "codex-mcp/src/connection_manager/required.rs"; line = 22; end_line = 28;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(view) = self.servers.get(server_name) else { \
      failures.push(McpStartupFailure { server: \
      server_name.name().to_owned(), error: \
      format!(\"required MCP server `{server_name}` was not initialized\"), \
      }); continue; };" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 57; end_line = 59;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(client) = view.connection.client().await else { continue; \
      };" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 103; end_line = 105;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(client) = view.connection.client().await else { continue; \
      };" };
  { source = "codex-mcp/src/connection_manager/status.rs"; line = 44; end_line = 46;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(view) = self.servers.get(key) else { return false; };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 58; end_line = 68;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(visibility) = tool .tool .meta .as_deref() \
      .and_then(|meta| meta.get(MCP_UI_META_KEY)) \
      .and_then(serde_json::Value::as_object) .and_then(|ui| \
      ui.get(MCP_UI_VISIBILITY_META_KEY)) \
      .and_then(serde_json::Value::as_array) else { return true; };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 182; end_line = 184;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(updated) = listing.tools.iter().find(|t| t.tool.name == \
      tool.tool.name) else { return false; };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 267; end_line = 275;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(client) = view.connection.client.ready_client() else { \
      if !view.connection.client.is_codex_apps_mcp_server && \
      self.required_servers.binary_search(server_name).is_err() && \
      matches!(view.connection.client.client.peek(), Some(Err(_))) { \
      continue; } return None; };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 585; end_line = 588;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Ok(mut client) = view.connection.client().await else { \
      trace!(server_name = %server_name, \
      \"omitting MCP server without an exact ready client\"); return \
      None; };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 939; end_line = 941;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((tools, _)) = \
      self.refresh_codex_apps_tool_catalog(validate).await? else { \
      return Ok(None); };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1000; end_line = 1013;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(client) = self .servers \
      .get(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) \
      .filter(|view| { view.connection .client \
      .codex_apps_tools_cache_context .as_ref() .is_none_or(|context| \
      !context.shares_account_snapshot()) }) .and_then(|view| \
      view.connection.client.ready_client()) else { return Vec::new(); \
      };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1035; end_line = 1091;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((tools, list_start)) = managed_client .tool_catalog \
      .refresh( || async { let list_start = Instant::now(); let \
      fetch_ticket = \
      managed_client.codex_apps_tools_cache_context.as_ref().map( \
      |cache_context| { \
      cache_context.begin_fetch(ConnectorRuntimeFetchSource::HardRefresh) \
      }, ); let (client_tools, meta) = list_tools_for_client_uncached( \
      CODEX_APPS_MCP_SERVER_NAME, managed_client \
      .codex_apps_tools_cache_context .as_ref() \
      .and_then(ConnectorRuntimeContext::discovery_model), \
      /*codex_apps_refresh_trigger*/ \"explicit\", \
      &managed_client.client, view.tool_timeout, \
      view.catalog_item_limit, \
      managed_client.server_instructions.as_deref(), ) .await \
      .with_context(|| { format!( \
      \"failed to refresh tools for MCP server '{CODEX_APPS_MCP_SERVER_NAME}'\" \
      ) })?; Ok((client_tools, meta, (fetch_ticket, list_start))) }, \
      validate, |client_tools, meta, (fetch_ticket, list_start)| { let \
      tools = match ( \
      managed_client.codex_apps_tools_cache_context.as_ref(), \
      fetch_ticket, ) { (Some(cache_context), Some(fetch_ticket)) => \
      cache_context .publish_runtime_if_newest_accepted( fetch_ticket, \
      &managed_client.server_info, client_tools.to_vec(), meta, ) \
      .tools() .to_vec(), (None, None) => client_tools.to_vec(), _ => \
      unreachable!(\"Codex Apps fetch ticket requires cache context\"), \
      }; (tools, list_start) }, ) .await? else { return Ok(None); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5790; end_line = 5792;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(StartupOutcomeError::Failed { error, .. }) = outcome \
      else { \
      panic!(\"HTTP helper startup should fail without a local runtime\"); \
      };" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 277; end_line = 277;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(line) = line.unwrap() else { break };" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 429; end_line = 431;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(StartupOutcomeError::Failed { error, .. }) = \
      attempt.result else { panic!(\"expected lease open to fail\"); };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 336; end_line = 342;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(events) = events else { return Ok(ElicitationResponse { \
      action: ElicitationAction::Decline, content: None, meta: None, \
      }); };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 469; end_line = 471;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(mut authority) = self.authority.lock() else { return \
      false; };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 551; end_line = 557;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(authority) = authority else { return \
      Ok(ElicitationResponse { action: ElicitationAction::Decline, \
      content: None, meta: None, }); };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 565; end_line = 572;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(permission_profile) = \
      config.permission_profile_for_server(&server_key) else { return \
      Ok(ElicitationResponse { action: ElicitationAction::Decline, \
      content: None, meta: None, }); };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 585; end_line = 587;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(reviewer) = reviewer.as_ref() else { return \
      Ok(strict_auto_review_decline()); };" };
  { source = "codex-mcp/src/event_stream.rs"; line = 122; end_line = 124;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(manager) = &self.connection.auth_manager else { return \
      std::future::pending().await; };" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 104; end_line = 106;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(mut config) = oauth_login_candidate(transport) else { \
      return McpOAuthLoginSupport::Unsupported; };" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 284; end_line = 286;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(registration) = config.ema_registration() else { return \
      Ok(McpAuthState::Unsupported); };" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 290; end_line = 292;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(scope) = crate::ema_auth_scope(auth) else { return \
      Ok(McpAuthState::LoggedOut(McpLoginRequirement::Login)); };" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 425; end_line = 427;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(server_url) = url::Url::parse(url) else { return false; \
      };" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 923; end_line = 925;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(tool) = protocol_tool_from_rmcp_tool(&raw_tool_name, \
      &tool_info.tool) else { continue; };" };
  { source = "codex-mcp/src/pagination.rs"; line = 61; end_line = 63;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(next_cursor) = next_cursor else { return Ok(collected); \
      };" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 206; end_line = 208;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(configured_cwd) = configured_cwd else { return \
      Ok(root.clone().into()); };" };
  { source = "codex-mcp/src/resource_client.rs"; line = 117; end_line = 119;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(request) = self.request.as_mut() else { return \
      Ok(None); };" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 128; end_line = 131;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(turn_id) = self.turns.pop_back() else { *self = \
      Self::default(); return; };" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 197; end_line = 199;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(connector_id) = connector_id.filter(|value| \
      !value.trim().is_empty()) else { return; };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 761; end_line = 769;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(Err( error @ StartupOutcomeError::Failed { shutdown: \
      Some(shutdown), .. }, )) = previous.client.peek() else { return; \
      };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 787; end_line = 789;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(startup_reconnect) = self.startup_reconnect.as_ref() \
      else { return; };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1213; end_line = 1215;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(env_var) = bearer_token_env_var else { return Ok(None); \
      };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1478; end_line = 1480;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(metrics) = codex_otel::global() else { return; };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1716; end_line = 1720;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(environment) = resolved_environment.as_ref() else { \
      unreachable!( \
      \"non-local stdio MCP servers resolve an environment before launch\" \
      ); };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1791; end_line = 1795;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(environment) = resolved_environment.as_ref() else { \
      return Err(StartupOutcomeError::from(anyhow!( \
      \"non-local HTTP MCP server `{server_name}` did not resolve an execution environment\" \
      ))); };" };
  { source = "codex-mcp/src/runtime.rs"; line = 292; end_line = 294;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(published) = self.published.as_mut() else { return \
      true; };" };
  { source = "codex-mcp/src/runtime.rs"; line = 784; end_line = 786;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(config) = current.config.as_ref() else { return \
      Vec::new(); };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1185; end_line = 1187;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(server_key) = \
      current.connections.resolve_server_name(server) else { return \
      false; };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1209; end_line = 1211;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(published_config) = current.config.as_ref() else { \
      return HashMap::new(); };" };
  { source = "codex-mcp/src/runtime/status.rs"; line = 61; end_line = 63;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(server) = server else { return Ok((config, \
      McpServerStatusSnapshot::default())); };" };
  { source = "codex-mcp/src/runtime/status.rs"; line = 105; end_line = 107;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(registration) = config.mcp_server_catalog.server(key) \
      else { continue; };" };
  { source = "codex-mcp/src/sandbox_metadata.rs"; line = 92; end_line = 97;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(metadata) = meta .get_or_insert_with(|| \
      Value::Object(Map::new())) .as_object_mut() else { return \
      Ok(()); };" };
  { source = "codex-mcp/src/server.rs"; line = 469; end_line = 471;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((store_mode, keyring_backend_kind)) = self.oauth_store \
      else { return false; };" };
  { source = "codex-mcp/src/tools.rs"; line = 86; end_line = 86;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(link_id) = link_id else { return false };" };
  { source = "codex-mcp/src/user_verification_elicitation.rs"; line = 23; end_line = 29;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((events, authority)) = events.zip(authority).filter(|_| \
      plugin_service) else { return Ok(ElicitationResponse { action: \
      ElicitationAction::Cancel, content: None, meta: \
      Some(codex_rmcp_client::UserVerificationReason::ApprovalUnavailable.into_meta()), \
      }); };" };
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 74; end_line = 90;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(method) = message.get(\"method\").and_then(Value::as_str) \
      else { let pending_call = pending_legacy_call .take() \
      .ok_or_else(|| \
      anyhow::anyhow!(\"unexpected server-request response\"))?; \
      assert_eq!(message[\"id\"], \"legacy-approval\"); \
      assert_eq!(message[\"result\"][\"action\"], \"accept\"); \
      assert_eq!(message[\"result\"][\"content\"], \
      legacy_schema_defaults()); write_message( &mut stdout, json!({ \
      \"jsonrpc\": \"2.0\", \"id\": pending_call, \"result\": {\"content\": \
      [{\"type\": \"text\", \"text\": \"legacy approved\"}]}, }), )?; \
      continue; };" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1253; end_line = 1255;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(exit_file) = exit_file else { return \
      std::future::pending::<()>().await; };" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 181; end_line = 184;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Ok(metadata) = \
      serde_json::from_slice::<EmaAuthorizationMetadata>(response.body()) \
      else { continue; };" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 340; end_line = 342;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(resource) = resource.filter(|resource| \
      !resource.trim().is_empty()) else { return Ok(()); };" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 138; end_line = 140;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(location) = response.headers().get(LOCATION) else { \
      return Ok(response); };" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 173; end_line = 175;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(data) = event.data.filter(|data| \
      !data.trim().is_empty()) else { continue; };" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 372; end_line = 379;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(EmaResourceMetadata { resource, authorization_server, \
      authorization_servers, }) = resource_metadata else { \
      bail!(\"enterprise MCP protected-resource metadata is missing or invalid\"); \
      };" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 209; end_line = 213;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(authority) = is_current().await else { \
      bail!(EmaErrorDetail::new( \
      \"enterprise sign-in no longer matches the active account or configuration\" \
      )); };" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 202; end_line = 206;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(subscription_id) = \
      rmcp::model::GetMeta::get_meta(notification).subscription_id() \
      else { continue; };" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 214; end_line = 216;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(route) = route else { continue; };" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 121; end_line = 124;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(relative_index) = memchr(b'\\n', \
      &self.bytes[self.scanned_len..]) else { self.scanned_len = \
      self.bytes.len(); return None; };" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 481; end_line = 483;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(line) = self.stderr.take_remaining() else { return; };" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 511; end_line = 517;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(handle) = Handle::try_current() else { warn!( \
      \"Could not schedule remote MCP server process termination on drop ({}): no Tokio runtime is available\", \
      self.program_name ); return; };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 783; end_line = 785;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(data) = event.data.as_deref() else { continue; };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 873; end_line = 877;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(initialize_cancellation) = \
      &self.initialize_cancellation else { return self \
      .post_message_inner(uri, message, session_id, auth_token, \
      custom_headers) .await; };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1391; end_line = 1399;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(supported) = message \
      .strip_prefix(\"Bad Request: Unsupported protocol version: 2026-07-28 (supported versions: \") \
      .or_else(|| { \
      message.strip_prefix(\"Bad Request: Unsupported protocol version (supported versions: \") \
      }) .and_then(|supported| supported.strip_suffix(')')) else { \
      return false; };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1493; end_line = 1495;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(maximum_bytes) = self.maximum_bytes else { return \
      Ok(()); };" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 667; end_line = 675;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let \
      Err(StreamableHttpError::Client(super::StreamableHttpClientAdapterError::HttpStatus \
      { status: actual, retryable, retry_after, .. })) = result else { \
      panic!(\"expected HTTP {status} despite the truncated response\"); \
      };" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 58; end_line = 62;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(remaining) = \
      deadline.checked_duration_since(Instant::now()) else { return \
      Err(ExecServerError::HttpRequest( \
      \"MCP HTTP request timed out\".to_string(), )); };" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 95; end_line = 102;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(location) = response .headers .iter() .find(|header| \
      header.name.eq_ignore_ascii_case(\"location\")) .map(|header| \
      header.value.as_str()) else { return Ok(result); };" };
  { source = "rmcp-client/src/http_headers.rs"; line = 167; end_line = 169;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(url) = Url::parse(&params.url) else { return Ok((params, \
      None, None)); };" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 70; end_line = 73;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(reply) = message.as_ref() else { \
      self.outcome.get_or_insert(DiscoveryOutcome::RetryLegacy); \
      return false; };" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 303; end_line = 305;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(child) = &mut self.child else { return Ok(()); };" };
  { source = "rmcp-client/src/oauth.rs"; line = 363; end_line = 372;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(resolved) = resolve_oauth_tokens_from_store_policy( \
      &DefaultKeyringStore, server_name, url, store_mode, \
      keyring_backend_kind, )? else { return Ok(None); };" };
  { source = "rmcp-client/src/oauth.rs"; line = 423; end_line = 425;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(expires_at) = tokens.expires_at else { return; };" };
  { source = "rmcp-client/src/oauth.rs"; line = 498; end_line = 500;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(snapshot) = snapshot else { return Ok(None); };" };
  { source = "rmcp-client/src/oauth.rs"; line = 711; end_line = 713;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(store_mode) = EnabledStoreMode::from_config(store_mode) \
      else { return Ok(false); };" };
  { source = "rmcp-client/src/oauth.rs"; line = 936; end_line = 938;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(credentials) = maybe_credentials else { return \
      Ok(None); };" };
  { source = "rmcp-client/src/oauth.rs"; line = 940; end_line = 942;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(last_credentials) = last_credentials.as_ref() else { \
      return Ok(None); };" };
  { source = "rmcp-client/src/oauth.rs"; line = 1092; end_line = 1094;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(store) = read_fallback_file_unlocked()? else { return \
      Ok(None); };" };
  { source = "rmcp-client/src/oauth.rs"; line = 1256; end_line = 1258;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(expires_at) = expires_at else { return false; };" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 376; end_line = 380;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(expected) = \
      normalized_oauth_credentials(inner.last_credentials.lock().await.as_ref()) \
      else { return Ok(()); };" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 92; end_line = 99;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(stored_issuer) = tokens.bound_issuer() else { return \
      Err(AuthError::AuthorizationRequired).with_context(|| { format!( \
      \"OAuth refresh credentials for server {} are missing an authorization server issuer; authorization required\", \
      tokens.server_name ) }); };" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 101; end_line = 112;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(current_issuer) = metadata .issuer .as_deref() \
      .filter(|issuer| !issuer.trim().is_empty()) else { return \
      Err(AuthError::AuthorizationRequired).with_context(|| { format!( \
      \"OAuth metadata for server {} did not include an authorization server issuer; authorization required\", \
      tokens.server_name ) }); };" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 126; end_line = 139;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(latest) = latest else { let manager = \
      self.inner.authorization_manager.clone(); manager .lock() .await \
      .set_credential_store(InMemoryCredentialStore::new()); \
      *self.inner.last_credentials.lock().await = None; return \
      Err(AuthError::AuthorizationRequired).with_context(|| { format!( \
      \"OAuth tokens for server {} were removed before refresh; authorization required\", \
      self.inner.server_name ) }); };" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 391; end_line = 393;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(store_mode) = EnabledStoreMode::from_config(store_mode) \
      else { return Ok(None); };" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 488; end_line = 490;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(store_mode) = EnabledStoreMode::from_config(store_mode) \
      else { return Ok(None); };" };
  { source = "rmcp-client/src/oauth/transport.rs"; line = 58; end_line = 60;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(sent_token) = auth_token else { return \
      Err(StreamableHttpError::AuthRequired(challenge)); };" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 95; end_line = 102;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(issuer_path) = issuer_path.filter(|_| { \
      request.method() == Method::GET && matches!(redirect_policy, \
      OAuthHttpRedirectPolicy::Stop) }) else { return self \
      .execute_request(request, redirect_policy, timeout) .await; };" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 323; end_line = 325;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Ok(status) = StatusCode::from_u16(response.status) else { \
      break (response, body); };" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 348; end_line = 356;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(next_url) = response .headers .iter() .find(|header| \
      header.name.eq_ignore_ascii_case(LOCATION.as_str())) \
      .and_then(|header| request_url.join(&header.value).ok()) \
      .filter(|url| url.origin() == self.resource_origin) else { break \
      (response, body); };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 457; end_line = 459;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((route, query)) = path.split_once('?') else { return \
      CallbackOutcome::Invalid; };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 471; end_line = 473;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((key, value)) = pair.split_once('=') else { continue; \
      };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 474; end_line = 476;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(decoded) = decode(value) else { continue; };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 563; end_line = 565;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(callback_url) = callback_url else { return \
      local_redirect_uri(server); };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 616; end_line = 618;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(raw) = callback_url else { return local; };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 619; end_line = 621;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(url) = Url::parse(raw) else { return local; };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1048; end_line = 1050;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(value) = value else { return url.to_string(); };" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 101; end_line = 103;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(oauth) = self.authorization_state().0 else { return \
      self.current_cleanup_token(fallback); };" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 240; end_line = 246;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(allocation) = state .allocation .as_mut() \
      .filter(|allocation| allocation.session == *session) else { \
      return SdkDeleteClaim::Untracked; };" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 250; end_line = 256;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(runtime) = self .runtime .clone() .or_else(|| \
      tokio::runtime::Handle::try_current().ok()) else { return \
      SdkDeleteClaim::Untracked; };" };
  { source = "rmcp-client/src/request_hook.rs"; line = 82; end_line = 84;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(method) = body[\"method\"].as_str() else { return \
      Ok(None); };" };
  { source = "rmcp-client/src/request_hook.rs"; line = 267; end_line = 269;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((namespace, name)) = key.split_once('/') else { \
      anyhow::bail!(\"MCP request hook changed protocol metadata\"); };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 419; end_line = 421;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(deadline) = deadline else { return Ok(None); };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1512; end_line = 1516;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let \
      Some(ClientOperationError::Service(ServiceError::TransportSend(transport))) \
      = error.downcast_ref() else { return \
      authentication_required_result(error); };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1517; end_line = 1523;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(StreamableHttpError::AuthRequired(challenge)) = \
      transport .error \
      .downcast_ref::<StreamableHttpError<StreamableHttpClientAdapterError>>() \
      else { return authentication_required_result(error); };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2357; end_line = 2359;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(retry_delay_ms) = retry_delay_ms else { return \
      Err(error); };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2475; end_line = 2478;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(mode) = mode else { drop(recovery_guard); return \
      self.current_session().await; };" };
  { source = "rmcp-client/src/stdio_handshake.rs"; line = 22; end_line = 28;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(DiscoveryOutcome::Late { reply, after_reoffer, }) = \
      discovery else { return Ok(should_restart_legacy(error, \
      discovery).then_some(McpProtocolMode::Legacy)); };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 693; end_line = 695;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(leader) = self.take_leader() else { return; };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 696; end_line = 698;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(pid) = leader.id() else { return; };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 843; end_line = 849;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(handle) = Handle::try_current() else { warn!( \
      \"Could not schedule remote MCP server process termination on drop ({}): no Tokio runtime is available\", \
      self.program_name ); return; };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 918; end_line = 922;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(cwd) = cwd else { return Err(io::Error::other( \
      \"executor stdio server requires an explicit cwd\", )); };" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 112; end_line = 114;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((attempt, delay_ms)) = retry else { return Err(error); \
      };" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 255; end_line = 257;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(deadline) = deadline else { return Ok(None); };" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 241; end_line = 243;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "let Err(error) = result else { \
      panic!(\"modern negotiation must not downgrade\"); };" };
  { source = "rmcp-client/src/tool_input_tests.rs"; line = 71; end_line = 73;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(ClientJsonRpcMessage::Request(request)) = request else \
      { anyhow::bail!(\"expected tool call\"); };" };
  { source = "rmcp-client/src/tool_task.rs"; line = 179; end_line = 181;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(on_progress) = self.on_progress else { return; };" };
  { source = "rmcp-client/src/tool_task.rs"; line = 242; end_line = 244;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(backoff) = RmcpClient::task_poll_retry_delay(&error, \
      attempt) else { return \
      Err(error.redact_task_http_error().into()); };" };
  { source = "rmcp-client/src/trace_context.rs"; line = 124; end_line = 130;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(context) = trace .as_ref() \
      .and_then(codex_otel::context_from_w3c_trace_context) \
      .or_else(|| \
      handshake_trace.and_then(codex_otel::context_from_w3c_trace_context)) \
      else { return Span::none(); };" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 92; end_line = 94;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(ClientJsonRpcMessage::Request(request)) = request else \
      { anyhow::bail!(\"expected initialize request\"); };" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 122; end_line = 124;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(ClientJsonRpcMessage::Request(request)) = request else \
      { anyhow::bail!(\"expected tool call before cancellation\"); };" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 129; end_line = 131;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(ClientJsonRpcMessage::Notification(notification)) = \
      notification else { \
      anyhow::bail!(\"expected cancellation notification\"); };" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 148; end_line = 150;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(ClientJsonRpcMessage::Request(request)) = request else \
      { anyhow::bail!(\"expected next tool call\"); };" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 181; end_line = 183;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(ClientJsonRpcMessage::Request(request)) = \
      server.receive().await else { \
      anyhow::bail!(\"expected discovery\"); };" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 219; end_line = 221;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(ClientJsonRpcMessage::Request(request)) = request else \
      { anyhow::bail!(\"expected pending request\"); };" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 223; end_line = 227;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(ClientJsonRpcMessage::Notification(notification)) = \
      timeout(Duration::from_secs(5), server.receive()).await? else { \
      anyhow::bail!(\"expected cancellation\"); };" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 732; end_line = 735;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(OAuthRuntime::Legacy(persistor)) = \
      client.install_ready_session(replacement).await? else { \
      anyhow::bail!(\"installed session did not return its OAuth runtime\"); \
      };" };
  { source = "rmcp-client/src/utils.rs"; line = 28; end_line = 30;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(value) = env::var_os(name) else { continue; };" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 956; end_line = 958;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(ClientInitializeError::JsonRpcError(data)) = discovery \
      else { panic!(\"missing original discovery error: {error:#}\"); };" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 83; end_line = 85;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(body) = request.body_json::<Value>() else { return \
      ResponseTemplate::new(400); };" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 592; end_line = 594;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(body) = request.body_json::<Value>() else { return \
      ResponseTemplate::new(400); };" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 77; end_line = 83;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(header) = params .headers .iter() .find(|header| \
      header.name.eq_ignore_ascii_case(\"authorization\")) else { \
      return; };" }
]
