(*
   Completeness deepening round 63 (2026-12-26, tools line): body-level
   plain-identifier await let bindings with a receiver expression
   [let x = <recv>.<method>(<args>).await;] /
   [let x = <Path>::<fn>(<args>).await;] / [let x = <place>.await;]
   (119 of 757 occurrences; see
   codex_body_let_await_receiver_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies codex-mcp 119 occurrences semantic 1:1,
   each occurrence a record of source, line, end_line, pattern_kind
   ([ident]), await_kind ([method-call] / [path-call] / [place] /
   [paren-callee]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments dropped
   where collapsing would let them swallow code), in source order.
   ococ overlap: OCaml binds a synchronously produced value with no
   [.await] suspension point; registered only, no replacement.
*)


open Codex_body_let_await_receiver_semantics

let bodied_occurrences = 119

let all_occurrences : await_receiver_let list = [
  { source = "codex-mcp/src/auth.rs"; line = 151; end_line = 163;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth = runtime .client_auth .get_or_try_init(|| async { \
      ClientAuth::for_auth( &runtime.auth, Some(&(Arc::clone(manager), \
      runtime.mode)), context.http_client_factory(), \
      &HeaderMap::new(), ) .await .map(|(auth, _)| auth) }) .await?;" };
  { source = "codex-mcp/src/auth.rs"; line = 164; end_line = 164;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let selected = auth.resolve(&HeaderMap::new()).await?;" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 46; end_line = 46;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 132; end_line = 136;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = provider .resolve(&Default::default()) .await? \
      .apply_auth_headers(Default::default()) .await?;" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 138; end_line = 142;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = provider .resolve(&Default::default()) .await? \
      .apply_auth_headers(Default::default()) .await?;" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 261; end_line = 264;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let headers = provider_handle .bind() \
      .apply_auth_headers(HeaderMap::new()) .await?;" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 121; end_line = 121;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = client.list_resources(params, timeout).await?;" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 152; end_line = 152;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = client.list_resource_templates(params, \
      timeout).await?;" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 16; end_line = 16;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 51; end_line = 51;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 70; end_line = 70;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let latest = catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 79; end_line = 79;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 82; end_line = 82;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let latest = catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 314; end_line = 328;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .tool_catalog \
      .refresh_after_notifications(&client.client.tool_list_revision(), \
      timeout, || async { let relist = \
      crate::rmcp_client::list_tools_for_client_uncached( server_name, \
      None, \"list_changed\", &client.client, Some(timeout), \
      self.catalog_item_limit, client.server_instructions.as_deref(), \
      ); client.with_active_shared_lease(relist.boxed()).await? }) \
      .await;" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 180; end_line = 187;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = manager .capture_binding_with_metadata( config, \
      false, &[], &HashSet::new(), ) .await;" };
  { source = "codex-mcp/src/connection_manager/required.rs"; line = 18; end_line = 50;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let failures = async { \
      self.record_startup_readiness(\"required_startup\", &[], \
      &HashSet::new()); let mut failures = Vec::new(); for server_name \
      in &self.required_servers { let Some(view) = \
      self.servers.get(server_name) else { \
      failures.push(McpStartupFailure { server: \
      server_name.name().to_owned(), error: format!(\"required MCP \
      server `{server_name}` was not initialized\"), }); continue; }; \
      if view.allows_cached_startup() && view.cached_startup_tools( \
      None).await.is_some() { continue; } match \
      view.connection.client().await { Ok(_) => {} Err(error) => \
      failures.push(McpStartupFailure { server: \
      server_name.name().to_owned(), error: \
      startup_outcome_error_message(error), }), } } failures } \
      .instrument(info_span!( \"session_init.required_mcp_wait\", \
      otel.name = \"session_init.required_mcp_wait\", \
      session_init.required_mcp_server_count = \
      self.required_servers.len(), )) .await;" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 65; end_line = 65;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = client.list_resources(params, timeout).await?;" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = client.list_resource_templates(params, \
      timeout).await?;" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 116; end_line = 116;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = capture.await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 153; end_line = 153;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let revision = catalog.read(|s| s.revision).await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 287; end_line = 287;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let revision = client.tool_catalog.read(|catalog| \
      catalog.revision).await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 351; end_line = 359;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_tools = view .listed_catalog(server_name.name(), \
      &self.tool_plugin_context, exposure) .instrument(trace_span!( \
      \"list_tools_for_server\", server_name = %server_name, \
      has_cached_tools, startup_complete )) .await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 461; end_line = 461;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cached_tools = view.cached_startup_tools( None).await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 532; end_line = 546;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_snapshots = \
      join_all(self.servers.iter().map(|(server_name, view)| async \
      move { let cached_tools = self .wait_for_binding_startup( \
      server_name, view, required_servers, required_plugins, \
      optional_mcp_startup_grace, ) .await; (server_name, view, \
      cached_tools) })) \
      .instrument(tracing::info_span!(\"mcp.binding.startup_wait\")) \
      .await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 534; end_line = 542;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let cached_tools = self .wait_for_binding_startup( server_name, \
      view, required_servers, required_plugins, \
      optional_mcp_startup_grace, ) .await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 593; end_line = 593;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = client.tool_catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 765; end_line = 765;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let snapshot = client.tool_catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 782; end_line = 784;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current = self .stable_catalog_revisions(required_servers, \
      required_plugins) .await?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 824; end_line = 824;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = client.tool_catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 875; end_line = 875;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = client.tool_catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1092; end_line = 1095;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client_tools = managed_client .tool_catalog .read(|catalog| \
      catalog.tools.to_vec()) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 502; end_line = 509;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_in_process_client(Arc::new(RefreshTestTransportFactory \
      { tool, list_started, release_list, next_cursor: None, \
      list_requests, })) .await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 663; end_line = 663;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let catalog_snapshot = client.tool_catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 848; end_line = 848;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = status.await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2403; end_line = 2434;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = McpConnectionSet::new( None, None, None, \
      McpPublicationGate::already_published(), McpRuntimeInput { \
      network_policy_metadata: None, runtime_auth: None, \
      startup_policy: McpStartupPolicy::Eager, config: \
      Arc::new(config), plugins_available: false, \
      ready_selected_capability_roots: Vec::new(), mcp_servers: \
      HashMap::from([( \
      McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \
      EffectiveMcpServer::from_host_config(server_config.clone()), \
      )]), submit_id: \"test\".to_string(), tx_event: None, \
      startup_cancellation_token: cancellation, runtime_context: \
      reusable_server_runtime_context(), codex_apps_tools_cache: \
      cache.clone(), tool_catalog_cache: \
      McpToolCatalogCache::default(), codex_apps_tools_cache_key: \
      cache_key.clone(), client_mcp_extensions: \
      ClientMcpExtensions::default(), auth: None, auth_manager: None, \
      elicitation_reviewer: None, elicitation_lifecycle: None, }, \
      ElicitationRequestRouter::default(), ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2435; end_line = 2435;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2484; end_line = 2526;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = McpConnectionSet::new( None, None, None, \
      McpPublicationGate::already_published(), McpRuntimeInput { \
      network_policy_metadata: None, runtime_auth: None, \
      startup_policy: McpStartupPolicy::Eager, config: \
      Arc::new(config), plugins_available: false, \
      ready_selected_capability_roots: Vec::new(), mcp_servers: \
      HashMap::from([ ( \
      McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \
      EffectiveMcpServer::from_host_config(server_config.clone()), ), \
      ( McpServerKey::unscoped(\"third_party\"), \
      EffectiveMcpServer::from_host_config(server_config.clone()), ), \
      ]), submit_id: \"protocol-mode-scope\".to_string(), tx_event: \
      None, startup_cancellation_token, runtime_context: \
      McpRuntimeContext::new( \
      Arc::new(environment_manager_without_environments()), \
      codex_home.path().to_path_buf(), ), codex_apps_tools_cache: \
      ConnectorRuntimeManager::default(), tool_catalog_cache: \
      McpToolCatalogCache::default(), codex_apps_tools_cache_key: \
      ConnectorRuntimeContextKey::personal( None, None, ), \
      client_mcp_extensions: ClientMcpExtensions::default(), auth: \
      None, auth_manager: None, elicitation_reviewer: None, \
      elicitation_lifecycle: None, }, \
      ElicitationRequestRouter::default(), ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2590; end_line = 2597;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = manager .capture_binding_with_metadata( config, \
      false, &[], &HashSet::new(), ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2605; end_line = 2605;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let all = binding.list_all_resource_templates(|_| true).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2665; end_line = 2699;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = McpConnectionSet::new( None, None, None, \
      McpPublicationGate::already_published(), McpRuntimeInput { \
      network_policy_metadata: None, runtime_auth: None, \
      startup_policy: McpStartupPolicy::Eager, config: \
      Arc::new(config), plugins_available: false, \
      ready_selected_capability_roots: Vec::new(), mcp_servers: \
      HashMap::from([( \
      McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \
      EffectiveMcpServer::from_host_config(server_config.clone()), \
      )]), submit_id: \"cache-ownership-test\".to_string(), tx_event: \
      None, startup_cancellation_token, runtime_context: \
      McpRuntimeContext::new( \
      Arc::new(environment_manager_without_environments()), \
      codex_home.path().to_path_buf(), ), codex_apps_tools_cache: \
      codex_apps_tools_cache.clone(), tool_catalog_cache: \
      McpToolCatalogCache::default(), codex_apps_tools_cache_key: \
      cache_key.clone(), client_mcp_extensions: \
      ClientMcpExtensions::default(), auth: None, auth_manager: None, \
      elicitation_reviewer: None, elicitation_lifecycle: None, }, \
      ElicitationRequestRouter::default(), ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2763; end_line = 2763;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2994; end_line = 2994;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools_b = \
      manager_b.refresh_codex_apps_tools_for_discovery().await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2996; end_line = 2996;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools_a = refresh_a.await??;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3310; end_line = 3314;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout_result = tokio::time::timeout( \
      Duration::from_millis(10), \
      manager.list_available_server_infos(|_| true), ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3335; end_line = 3335;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3661; end_line = 3670;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = tokio::time::timeout( Duration::from_millis(1), \
      manager.capture_binding_with_metadata( \
      Arc::new(crate::mcp::tests::test_mcp_config(std::env::temp_dir())), \
      false, &required_servers, &HashSet::new(), ), ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3680; end_line = 3689;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = tokio::time::timeout( Duration::from_millis(1), \
      manager.capture_binding_with_metadata( \
      Arc::new(crate::mcp::tests::test_mcp_config(std::env::temp_dir())), \
      false, &[], &required_plugins, ), ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4042; end_line = 4042;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = binding.await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4391; end_line = 4391;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4654; end_line = 4655;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout_result = \
      tokio::time::timeout(Duration::from_millis(10), \
      manager.list_all_tools()).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4821; end_line = 4822;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout_result = \
      tokio::time::timeout(Duration::from_millis(10), \
      manager.list_all_tools()).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4881; end_line = 4881;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4948; end_line = 4948;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4952; end_line = 4952;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4985; end_line = 4985;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5039; end_line = 5039;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5063; end_line = 5063;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5075; end_line = 5075;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5087; end_line = 5087;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5099; end_line = 5099;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5110; end_line = 5110;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5206; end_line = 5206;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5262; end_line = 5262;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = manager.list_all_tools().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5564; end_line = 5573;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_statuses = crate::compute_auth_statuses( \
      [(&McpServerKey::unscoped(\"fake-first-party\"), \
      remote_server)], OAuthCredentialsStoreMode::default(), \
      AuthKeyringBackendKind::default(), Some(&hosted_auth), None, \
      &crate::EmaState::default(), &runtime_context, ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5585; end_line = 5615;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = McpConnectionSet::new( None, None, None, \
      McpPublicationGate::already_published(), McpRuntimeInput { \
      network_policy_metadata: None, runtime_auth: None, \
      startup_policy: McpStartupPolicy::Eager, config: \
      Arc::new(runtime_config.clone()), plugins_available: false, \
      ready_selected_capability_roots: Vec::new(), mcp_servers, \
      submit_id: \"security-test\".to_string(), tx_event: None, \
      startup_cancellation_token: CancellationToken::new(), \
      runtime_context: runtime_context.clone(), \
      codex_apps_tools_cache: ConnectorRuntimeManager::default(), \
      tool_catalog_cache: McpToolCatalogCache::default(), \
      codex_apps_tools_cache_key: \
      ConnectorRuntimeContextKey::personal( None, None, ), \
      client_mcp_extensions: ClientMcpExtensions::default(), auth: \
      Some(hosted_auth.clone()), auth_manager: None, \
      elicitation_reviewer: None, elicitation_lifecycle: None, }, \
      ElicitationRequestRouter::default(), ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5754; end_line = 5786;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = McpConnectionSet::new( None, None, None, \
      McpPublicationGate::already_published(), McpRuntimeInput { \
      network_policy_metadata: None, runtime_auth: None, \
      startup_policy: McpStartupPolicy::Eager, config: \
      Arc::new(crate::mcp::tests::test_mcp_config( \
      codex_home.path().to_path_buf(), )), plugins_available: false, \
      ready_selected_capability_roots: Vec::new(), mcp_servers, \
      submit_id: String::new(), tx_event: None, \
      startup_cancellation_token: cancel_token.clone(), \
      runtime_context, codex_apps_tools_cache: \
      ConnectorRuntimeManager::<ToolInfo>::default(), \
      tool_catalog_cache: McpToolCatalogCache::default(), \
      codex_apps_tools_cache_key: \
      ConnectorRuntimeContextKey::personal( None, None, ), \
      client_mcp_extensions: ClientMcpExtensions::default(), auth: \
      None, auth_manager: None, elicitation_reviewer: None, \
      elicitation_lifecycle: None, }, \
      ElicitationRequestRouter::default(), ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5788; end_line = 5788;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = manager.test_client(\"helper\").client().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6319; end_line = 6319;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6330; end_line = 6330;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let latest = catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6368; end_line = 6368;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = catalog.read(Arc::new).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6507; end_line = 6507;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = connection.client().await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6586; end_line = 6605;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initialize = client .initialize( \
      InitializeRequestParams::new( ClientCapabilities::default(), \
      Implementation::new(\"codex-test\", \"0.0.0-test\"), ) \
      .with_protocol_version(ProtocolVersion::V_2025_06_18), None, \
      Box::new(|_, _| { async { Ok(ElicitationResponse { action: \
      ElicitationAction::Decline, content: None, meta: None, }) } \
      .boxed() }), ) .await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6786; end_line = 6786;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = docs.tool_catalog.block_catalog_reads().await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6857; end_line = 6857;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refreshed = previous.test_client(\"docs\").client().await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7222; end_line = 7228;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = reconciled .servers \
      .get(&McpServerKey::unscoped(\"docs\")) .expect(\"refreshed \
      server should exist\") .connection .client() .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7266; end_line = 7302;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = McpConnectionSet::new( None, None, \
      Some(PreviousMcpConnections { connections: &previous, \
      same_owner: true, }), McpPublicationGate::already_published(), \
      McpRuntimeInput { network_policy_metadata: None, runtime_auth: \
      None, startup_policy: McpStartupPolicy::Eager, config: \
      Arc::new(mcp_config), plugins_available: false, \
      ready_selected_capability_roots: Vec::new(), mcp_servers: \
      HashMap::from([( McpServerKey::unscoped(\"docs\"), \
      EffectiveMcpServer::from_host_config(config), )]), submit_id: \
      \"refresh\".to_string(), tx_event: None, \
      startup_cancellation_token: CancellationToken::new(), \
      runtime_context, codex_apps_tools_cache: \
      ConnectorRuntimeManager::default(), tool_catalog_cache: \
      McpToolCatalogCache::default(), codex_apps_tools_cache_key: \
      ConnectorRuntimeContextKey::personal( None, None, ), \
      client_mcp_extensions: ClientMcpExtensions::default(), auth: \
      None, auth_manager: None, elicitation_reviewer: None, \
      elicitation_lifecycle: None, }, \
      ElicitationRequestRouter::default(), ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7331; end_line = 7367;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = McpConnectionSet::new( None, None, \
      Some(PreviousMcpConnections { connections: &previous, \
      same_owner: true, }), McpPublicationGate::already_published(), \
      McpRuntimeInput { network_policy_metadata: None, runtime_auth: \
      None, startup_policy: McpStartupPolicy::Eager, config: \
      Arc::new(mcp_config), plugins_available: false, \
      ready_selected_capability_roots: Vec::new(), mcp_servers: \
      HashMap::from([( McpServerKey::unscoped(\"docs\"), \
      EffectiveMcpServer::from_host_config(config), )]), submit_id: \
      \"refresh\".to_string(), tx_event: None, \
      startup_cancellation_token: CancellationToken::new(), \
      runtime_context, codex_apps_tools_cache: \
      ConnectorRuntimeManager::default(), tool_catalog_cache: \
      McpToolCatalogCache::default(), codex_apps_tools_cache_key: \
      ConnectorRuntimeContextKey::personal( None, None, ), \
      client_mcp_extensions: ClientMcpExtensions::default(), auth: \
      None, auth_manager: None, elicitation_reviewer: None, \
      elicitation_lifecycle: None, }, \
      ElicitationRequestRouter::default(), ) .await;" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 276; end_line = 346;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = async { let (lease, role) = self .acquire(key, \
      &slot, Arc::clone(&capabilities), &cancellation, &start) \
      .or_cancel(&cancellation) .await \
      .unwrap_or(Err(StartupOutcomeError::Cancelled))?; let outcome = \
      tokio::select! { outcome = lease.entry.client.clone() => \
      Some(outcome), () = lease.entry.sharing_declined.cancelled(), if \
      role == AcquisitionRole::Joiner => None, () = \
      cancellation.cancelled() => return \
      Err(StartupOutcomeError::Cancelled), }; let mut client = match \
      (role, outcome) { (AcquisitionRole::Creator(start), \
      Some(result)) => { started_at = Some(start); result? } \
      (AcquisitionRole::Joiner, Some(Ok(client))) if \
      matches!(client.connection_sharing, \
      ConnectionSharing::Negotiated) => { client } _ => { drop(lease); \
      started_at = Some(Instant::now()); return start(cancellation, \
      None).await; } }; let shared_capabilities = lease .entry \
      .capabilities .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) .clone(); \
      let server_tracks_leases = shared_capabilities .as_ref() \
      .and_then(|caps| caps.get(\"extensions\")) .and_then(|caps| \
      caps.get(LEASE_CAPABILITY)) .is_some(); *capabilities .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) = \
      shared_capabilities; client.connection_sharing = if \
      matches!(client.connection_sharing, \
      ConnectionSharing::Negotiated) { \
      client.client.enable_request_cancellation(); client.tool_catalog \
      = lease .entry .tool_catalog_for_chat( &client, role, \
      tool_catalog_cache_context.as_ref(), ) .or_cancel(&cancellation) \
      .await .unwrap_or(Err(StartupOutcomeError::Cancelled))?; if \
      server_tracks_leases { lease \
      .open_on_server(Arc::clone(&client.client)) \
      .or_cancel(&cancellation) .await \
      .unwrap_or(Err(StartupOutcomeError::Cancelled))?; } \
      ConnectionSharing::Shared(lease) } else { \
      lease.entry.remove_from_pool(); ConnectionSharing::Owned(lease) \
      }; Ok(client) } .await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 387; end_line = 387;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancel = peer.next(\"notifications/cancelled\").await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 389; end_line = 389;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release = peer.next(\"codex/connection/release\").await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 403; end_line = 403;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let request = peer.next(\"tools/call\").await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 417; end_line = 417;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release = peer.next(\"codex/connection/release\").await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 445; end_line = 445;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let open = peer.next(\"codex/connection/open\").await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 456; end_line = 456;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release = peer.next(\"codex/connection/release\").await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 719; end_line = 719;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempt = second.await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 780; end_line = 780;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let before = first.tool_catalog.read(|snapshot| snapshot).await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 835; end_line = 844;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failed = pool .connect( Arc::default(), key, Arc::default(), \
      None, CancellationToken::new(), &launch, ) .await;" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 206; end_line = 206;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let grant = snapshot.pin_ema_credentials().await?;" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 247; end_line = 247;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token = source.initial_access_token(self).await?;" };
  { source = "codex-mcp/src/event_stream.rs"; line = 73; end_line = 73;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let auth = manager.auth().await;" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 520; end_line = 548;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = McpConnectionSet::new( None, None, None, \
      McpPublicationGate::already_published(), McpRuntimeInput { \
      network_policy_metadata: None, runtime_auth, startup_policy: \
      McpStartupPolicy::Eager, config: Arc::new(runtime_config), \
      plugins_available: false, ready_selected_capability_roots: \
      Vec::new(), mcp_servers, submit_id: String::new(), tx_event: \
      None, startup_cancellation_token: cancel_token.clone(), \
      runtime_context, codex_apps_tools_cache, tool_catalog_cache, \
      codex_apps_tools_cache_key: connector_runtime_context_key(auth), \
      client_mcp_extensions: ClientMcpExtensions::default(), auth: \
      auth.cloned(), auth_manager: None, elicitation_reviewer: None, \
      elicitation_lifecycle: None, }, \
      crate::elicitation::ElicitationRequestRouter::default(), ) \
      .await;" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 550; end_line = 550;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = manager.read_resource(&server_key, params).await;" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 617; end_line = 645;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mcp_connection_manager = McpConnectionSet::new( None, None, \
      None, McpPublicationGate::already_published(), McpRuntimeInput { \
      network_policy_metadata: None, runtime_auth, startup_policy: \
      McpStartupPolicy::Eager, config: Arc::new(runtime_config), \
      plugins_available: false, ready_selected_capability_roots: \
      Vec::new(), mcp_servers, submit_id: String::new(), tx_event: \
      None, startup_cancellation_token: cancel_token.clone(), \
      runtime_context, codex_apps_tools_cache, tool_catalog_cache, \
      codex_apps_tools_cache_key: connector_runtime_context_key(auth), \
      client_mcp_extensions: ClientMcpExtensions::default(), auth: \
      auth.cloned(), auth_manager: None, elicitation_reviewer: None, \
      elicitation_lifecycle: None, }, \
      crate::elicitation::ElicitationRequestRouter::default(), ) \
      .await;" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 890; end_line = 892;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server_infos = mcp_connection_manager \
      .list_available_server_infos(include_server) .await;" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 893; end_line = 895;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = mcp_connection_manager \
      .list_catalogs_with_errors(include_server) .await;" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 64; end_line = 73;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = AuthManager::shared( home.path().to_path_buf(), \
      false, AuthCredentialsStoreMode::File, None, None, \
      AuthKeyringBackendKind::default(), \
      codex_login::test_support::transport_default_auth_route_config(), \
      ) .await;" };
  { source = "codex-mcp/src/resource_client.rs"; line = 290; end_line = 290;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = connections.list_resources(key, params).await?;" };
  { source = "codex-mcp/src/resource_client.rs"; line = 349; end_line = 352;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self .runtime .latest_read_resource(server, None, \
      params) .await?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 217; end_line = 217;
    pattern_kind = "ident"; await_kind = "paren-callee";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = (reconnect.factory)().await;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 647; end_line = 663;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let attempt = pool .connect( slot, key, server_capabilities, \
      pool_catalog, cancel_token, |cancellation, sharing_declined| { \
      let mut shared_startup = (*startup).clone(); \
      shared_startup.cancel_token = cancellation; shared_startup \
      .start(sharing_declined, None) .boxed() .shared() }, ) .await;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 690; end_line = 690;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = startup.await;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 977; end_line = 979;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let response = client .list_tools_with_connector_ids(params, \
      timeout) .await?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 993; end_line = 993;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = client.list_tools(params, timeout).await?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1313; end_line = 1315;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initialize_result = client .initialize(params, \
      Some(startup_timeout), send_elicitation) .await;" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_client = first.task.await??;" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 112; end_line = 112;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_client = second.task.await??;" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 120; end_line = 128;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reply = second_client .call_tool( \"lookup\".into(), None, \
      |_| Ok(None), ToolCallTimeout::from(Some(DEFAULT_TOOL_TIMEOUT)), \
      || Ok(()), ) .await?;" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 168; end_line = 168;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recovered = second.task.await??;" };
  { source = "codex-mcp/src/runtime.rs"; line = 676; end_line = 679;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stable_catalog_revisions = current .connections \
      .stable_catalog_revisions(required_servers, required_plugins) \
      .await;" };
  { source = "codex-mcp/src/runtime.rs"; line = 1005; end_line = 1008;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = current .connections \
      .refresh_codex_apps_client_catalog(config, validate) .await?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 1145; end_line = 1155;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = current .connections .call_tool( server_key, tool, \
      arguments, meta, requested_timeout, true, ) .await?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 1588; end_line = 1595;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connections = \
      crate::connection_manager::tests::create_test_manager_with_ready_apps_client( \
      cache_context, \"search\", None, None, ) .await?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 1715; end_line = 1720;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let templates = rebound .list_resource_templates( \
      &crate::McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \
      None, ) .await?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 1859; end_line = 1859;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remote_only = \
      EnvironmentManager::create_for_tests(Some(remote_url), \
      Some(paths)).await;" };
  { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs"; line = 26; end_line = 32;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connections = \
      crate::connection_manager::tests::create_test_manager_with_ready_apps_client( \
      cache.clone(), \"search\", Some(started.clone()), \
      Some(release.clone()), ) .await?;" };
  { source = "codex-mcp/src/runtime/status.rs"; line = 72; end_line = 74;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = current .status_snapshot(&config, servers, \
      detail, runtime_context.clone()) .await;" };
  { source = "codex-mcp/src/tool_request_meta.rs"; line = 67; end_line = 70;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let value = self .provider .value(thread_id, turn_id, call_id, \
      arguments) .await?;" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 206; end_line = 208;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = context .add_context(Some(json!({ \"threadId\": \
      \"thread-1\" }))) .await;" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 304; end_line = 309;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = context .add_context(Some(json!({ \"threadId\": \
      \"thread-1\", \"openai/entitlementContext\": { \"forged\": true \
      } }))) .await;" };
]
