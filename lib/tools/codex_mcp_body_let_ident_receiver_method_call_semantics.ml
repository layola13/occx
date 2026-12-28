(*
   Completeness deepening round 68 (2026-12-26, tools line): body-level
   plain-identifier-receiver argument-carrying method-call let
   bindings [let x = recv.method(<args>);] with at least one
   argument (96 of 496 occurrences; see
   codex_body_let_ident_receiver_method_call_semantics for the
   census definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies codex-mcp 96
   occurrences semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments
   dropped where collapsing would let them swallow code), in
   source order.  ococ overlap: OCaml method calls go through
   objects ([recv#method arg]) or module functions; there is no
   Rust dot-method receiver surface to reuse; registered only,
   no replacement.
*)

open Codex_body_let_ident_receiver_method_call_semantics

let bodied_occurrences = 96

let all_occurrences : ident_receiver_method_call_let list = [
  { source = "codex-mcp/src/binding.rs"; line = 535; end_line = 536;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let remaining = \
      deadline.saturating_duration_since(tokio::time::Instant::now());"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 268; end_line = 268;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let materialized = original.with_materialized_servers(servers);"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 320; end_line = 320;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let materialized = \
      catalog.with_materialized_servers(catalog.configured_servers());"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 616; end_line = 617;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let catalog = \
      catalog.with_materialized_servers(HashMap::from([(\"docs\".to_string(), \
      refreshed.clone())]));"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 866; end_line = 867;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let materialized = with_override \
      .with_materialized_servers(HashMap::from([(\"apps\".to_string(), \
      refreshed.clone())]));"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 915; end_line = 915;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rebuilt = \
      catalog.with_materialized_servers(catalog.configured_servers());"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 925; end_line = 926;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let retargeted = \
      catalog.with_materialized_servers(HashMap::from([(name.to_owned(), \
      changed_url.clone())]));"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 967; end_line = 968;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let denied = builder .build_with_environment_authority(|_| \
      McpEnvironmentAuthority::Restricted(&policy));"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 971; end_line = 972;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let catalog = builder .build_with_environment_authority(|_| \
      McpEnvironmentAuthority::Restricted(&policy));"; };
  { source = "codex-mcp/src/client_capabilities.rs"; line = 21; end_line = 25;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let plugin_service = server.is_some_and(|server| { server \
      .source() .is_host_owned_apps(server_name, server.config()) });"; };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 30; end_line = 37;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refresh = catalog.refresh( || async { fetched.set(true); \
      Ok((Vec::new(), None, ())) }, || Some(()), |_, _, ()| {}, );"; };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 53; end_line = 57;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let task = catalog.run_with_snapshot(&snapshot, async |permit| { \
      accepted.notified().await; drop(permit); \
      std::future::pending::<()>().await });"; };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 60; end_line = 64;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refresh = catalog.refresh( || async { Ok((Vec::new(), None, \
      ())) }, || Some(()), |_, _, ()| {}, );"; };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 71; end_line = 71;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = catalog.run_with_snapshot(&latest, async |_permit| {});"; };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 80; end_line = 87;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outer = catalog.run_with_snapshot(&snapshot, async |_permit| { \
      sender.send_replace(None); let latest = \
      catalog.read(Arc::new).await; catalog .run_with_snapshot(&latest, \
      async |_permit| {}) .await .expect(\"current tools must be \
      usable\"); });"; };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 155; end_line = 155;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut segments = pointer.split('/');"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 491; end_line = 491;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let retry = previous.filter(|_| startup_policy == \
      McpStartupPolicy::RetryFailedHttp);"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 529; end_line = 529;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reusable_previous = previous.filter(|_| \
      elicitation_previous.is_some());"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 563; end_line = 564;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = \
      server.with_read_only_mcp_tools(config.client.requires_read_only_mcp_tools);"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 582; end_line = 586;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let is_host_owned_codex_apps = registration.is_some_and(|server| { \
      server .source() .is_host_owned_apps(&server_name, \
      server.config()) });"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 646; end_line = 647;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved_environment = \
      runtime_context.resolve_server_environment(&server_name, \
      &configured_config);"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 985; end_line = 986;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let pending_client = reusable_pending_startup.then(|| \
      connection.client.clone());"; };
  { source = "codex-mcp/src/connection_manager/network_policy.rs"; line = 59; end_line = 70;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let policy = policy.get_or_init(|| -> anyhow::Result<Value> { let \
      provider = self .network_policy_metadata .as_ref() .context(\"MCP \
      network policy metadata source is unavailable\")?; let \
      permission_profile = permission_profile .context(\"MCP server has \
      no captured permission authority\")?; serde_json::to_value( \
      provider.metadata_for_call(permission_profile, environment_id)?, ) \
      .map_err(Into::into) });"; };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 250; end_line = 255;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = manager.network_policy_meta_for_call( &client, \
      Some(&profile), \"owner-environment\", \
      Some(json!({\"codex/network-policy-meta\": {\"forged\": true}, \
      \"keep\": \"caller\"})), );"; };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 281; end_line = 286;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = missing_provider.network_policy_meta_for_call( \
      &client, Some(&profile), \"owner-environment\", None, );"; };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 251; end_line = 251;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let auth = \
      runtime.auth_cache_key_for_server(CODEX_APPS_MCP_SERVER_NAME);"; };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 480; end_line = 480;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let startup_deadline = \
      view.optional_startup_deadline(optional_mcp_startup_grace);"; };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 639; end_line = 639;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let server_tools = view.prepare_tools_for_model(server_tools, \
      &self.tool_plugin_context, catalog.exposure());"; };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 880; end_line = 881;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = view.prepare_tools_for_model(vec![info.clone()], \
      &self.tool_plugin_context, exposure);"; };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 984; end_line = 984;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = view.prepare_tools_for_model(tools, \
      &self.tool_plugin_context, exposure);"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 960; end_line = 960;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let attempt = attempts.fetch_add(1, Ordering::SeqCst);"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 986; end_line = 986;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = manager.test_client(CODEX_APPS_MCP_SERVER_NAME);"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1253; end_line = 1258;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(\"server\"), \"server\".to_string(), \
      Some(tx_event), &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1292; end_line = 1297;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(\"server\"), \"server\".to_string(), \
      Some(tx_event), &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1388; end_line = 1393;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(server_name), server_name.to_string(), \
      Some(tx_event), &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1432; end_line = 1437;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(\"server\"), \"server\".to_string(), \
      Some(tx_event), &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1512; end_line = 1517;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(\"server\"), \"server\".to_string(), \
      Some(tx_event), &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1657; end_line = 1662;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(\"server\"), \"server\".to_string(), None, \
      &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1720; end_line = 1725;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(\"server\"), \"server\".to_string(), None, \
      &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1792; end_line = 1797;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender_a = manager_a.make_sender( \
      McpServerKey::unscoped(\"server\"), \"server\".to_string(), \
      Some(tx_event.clone()), &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1798; end_line = 1803;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender_b = manager_b.make_sender( \
      McpServerKey::unscoped(\"server\"), \"server\".to_string(), \
      Some(tx_event), &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1898; end_line = 1903;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(\"server\"), \"server\".to_string(), \
      Some(tx_event), &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2377; end_line = 2383;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cache_context = cache.context( ConnectorRuntimeIdentity { \
      codex_home: codex_home.path().to_path_buf(), key: \
      cache_key.clone(), }, None, );"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2701; end_line = 2701;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = manager.test_client(CODEX_APPS_MCP_SERVER_NAME);"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5008; end_line = 5008;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let attempt = attempts_for_reconnect.fetch_add(1, \
      std::sync::atomic::Ordering::SeqCst);"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5530; end_line = 5531;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved_environment = \
      runtime_context.resolve_server_environment(\"fake-first-party\", \
      remote_server.config());"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6149; end_line = 6149;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved_environment = \
      runtime_context.resolve_server_environment(server_name, config);"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6328; end_line = 6338;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let running = catalog.run_with_snapshot(&snapshot, async |_permit| \
      { store_current_tools(&context, updated.clone()); let latest = \
      catalog.read(Arc::new).await; let stale = \
      catalog.run_with_snapshot(&snapshot, async |_permit| \
      panic!(\"stale preparation\")); assert_eq!(stale.await, \
      None::<()>); catalog .run_with_snapshot(&latest, async |_permit| \
      {}) .await .expect(\"current tools must be usable\"); });"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6331; end_line = 6332;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale = catalog.run_with_snapshot(&snapshot, async |_permit| \
      panic!(\"stale preparation\"));"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6446; end_line = 6446;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let older_ticket = \
      context.begin_fetch(ConnectorRuntimeFetchSource::HardRefresh);"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7629; end_line = 7629;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved_environment = \
      runtime_context.resolve_server_environment(\"docs\", \
      &server_config);"; };
  { source = "codex-mcp/src/connection_pool.rs"; line = 182; end_line = 182;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let catalog = catalog.get_or_insert_with(|| listed.clone());"; };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 370; end_line = 376;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = first.call_tool( \"wait\".into(), None, |_| Ok(None), \
      ToolCallTimeout::Overall(None), || Ok(()), );"; };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 480; end_line = 487;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = pool.connect( Arc::default(), key.clone(), \
      Arc::default(), None, first_cancel.clone(), &launch, );"; };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 488; end_line = 495;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = pool.connect( Arc::default(), key.clone(), \
      Arc::default(), None, CancellationToken::new(), &launch, );"; };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 670; end_line = 677;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = pool.connect( Arc::default(), key.clone(), \
      Arc::default(), None, CancellationToken::new(), launch(\"first\"), \
      );"; };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 678; end_line = 685;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = pool.connect( Arc::default(), key, Arc::default(), \
      None, CancellationToken::new(), launch(\"second\"), );"; };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 888; end_line = 888;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sharing = negotiation.finish(&protocol_version);"; };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 422; end_line = 427;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(\"independent-mcp\"), \
      \"independent-mcp\".to_string(), Some(tx_event), \
      &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 685; end_line = 690;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(server_name), server_name.into(), None, \
      &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 818; end_line = 823;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attached = manager.make_sender( \
      McpServerKey::unscoped(\"attached\"), \"attached\".to_string(), \
      None, &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 824; end_line = 829;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let hosted = manager.make_sender( \
      McpServerKey::unscoped(crate::CODEX_APPS_MCP_SERVER_NAME), \
      crate::CODEX_APPS_MCP_SERVER_NAME.to_string(), None, \
      &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 911; end_line = 919;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(crate::CODEX_APPS_MCP_SERVER_NAME), \
      crate::CODEX_APPS_MCP_SERVER_NAME.into(), Some(tx), \
      &ClientMcpExtensions::new([( \
      OPENAI_ELICITATION_EXTENSION_ID.to_string(), \
      json!({\"userVerification\": {}}), )]), );"; };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 983; end_line = 991;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(crate::CODEX_APPS_MCP_SERVER_NAME), \
      crate::CODEX_APPS_MCP_SERVER_NAME.into(), None, \
      &ClientMcpExtensions::new([( \
      OPENAI_ELICITATION_EXTENSION_ID.to_string(), \
      json!({\"userVerification\": {}}), )]), );"; };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 1016; end_line = 1021;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( \
      McpServerKey::unscoped(crate::CODEX_APPS_MCP_SERVER_NAME), \
      crate::CODEX_APPS_MCP_SERVER_NAME.into(), Some(tx), \
      &ClientMcpExtensions::default(), );"; };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 1102; end_line = 1110;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender = manager.make_sender( McpServerKey::unscoped(name), \
      name.into(), Some(tx), &ClientMcpExtensions::new([( \
      OPENAI_ELICITATION_EXTENSION_ID.to_string(), \
      json!({\"userVerification\": {}}), )]), );"; };
  { source = "codex-mcp/src/ema_auth.rs"; line = 283; end_line = 283;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let name = idp.credential_name(scope);"; };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 396; end_line = 396;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let oauth_credential_name = \
      config.oauth_credential_name(server_name);"; };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 519; end_line = 519;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime_config = \
      config.for_threadless_operations(&mcp_servers);"; };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 616; end_line = 616;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime_config = \
      config.for_threadless_operations(&mcp_servers);"; };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 918; end_line = 919;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_capabilities = \
      mcp_connection_manager.list_available_server_capabilities(include_server);"; };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 391; end_line = 391;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = config.for_threadless_operations(&servers);"; };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 79; end_line = 79;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let page = observed.fetch_add(1, Ordering::Relaxed);"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 365; end_line = 365;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outside_directory = outside.join(\"directory\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 366; end_line = 366;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved_plugin_root = outside.join(\"plugin\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 376; end_line = 376;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plugin_root = base.join(\"link/../plugin\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 476; end_line = 476;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let data_root = plugin_root.join(\"data\");"; };
  { source = "codex-mcp/src/resource_origin.rs"; line = 200; end_line = 200;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let link_id = link_id.filter(|value| !value.trim().is_empty());"; };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 392; end_line = 392;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refresh_start = is_codex_apps_mcp_server.then(Instant::now);"; };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 686; end_line = 686;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let startup = startup.start( None, publish_apps);"; };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 698; end_line = 713;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup_reconnect = is_codex_apps_mcp_server.then(|| { let \
      startup = Arc::clone(&startup); Arc::new( \
      CodexAppsStartupReconnect::new(Arc::new(move || { startup .start( \
      None, None) .boxed() .shared() })) .with_startup_status_context( \
      startup_submit_id, reconnect_server_key, reconnect_tx_event, ), ) \
      });"; };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1123; end_line = 1123;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let plugin_names = \
      tool_plugin_context.plugin_display_names_for_server(tool.server_key());"; };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1277; end_line = 1282;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let send_elicitation = elicitation_requests.make_sender( \
      server_key, server_name.clone(), tx_event, &client_mcp_extensions, \
      );"; };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1283; end_line = 1284;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client_supports_network_policy_meta = \
      client_mcp_extensions.contains(MCP_NETWORK_POLICY_META_CAPABILITY);"; };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1682; end_line = 1682;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let oauth_credential_name = \
      config.oauth_credential_name(server_name);"; };
  { source = "codex-mcp/src/rmcp_client/status.rs"; line = 29; end_line = 29;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = reconnect_outcome.or_else(|| \
      self.client.peek().cloned());"; };
  { source = "codex-mcp/src/runtime.rs"; line = 512; end_line = 512;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let auth_matches = current.auth_matches(auth.as_ref());"; };
  { source = "codex-mcp/src/runtime/status.rs"; line = 157; end_line = 160;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime_context = runtime_context.with_selected_environments( \
      Arc::clone(&self.environment_selections), \
      self.ready_environments.clone(), );"; };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 50; end_line = 57;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other = pool.connect( Arc::default(), key.clone(), \
      Arc::default(), None, CancellationToken::new(), &*launch, );"; };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 108; end_line = 108;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = runtime.current_binding_for_call(&server_key);"; };
  { source = "codex-mcp/src/server.rs"; line = 288; end_line = 311;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let oauth_credentials = stored_oauth_url.map_or(Ok(None), |url| { \
      let credential_name = config.oauth_credential_name(server_name); \
      StoredOAuthCredentialSnapshot::for_runtime_refresh( \
      previous_identity.and_then(|previous_identity| { previous_identity \
      .oauth_credentials .as_ref() .ok() .and_then(Option::as_ref) \
      .filter(|_| { previous_identity.oauth_store == Some((store_mode, \
      keyring_backend_kind)) }) }), credential_name.as_ref(), url, \
      store_mode, keyring_backend_kind, ) .map_err(|error| { \
      warn!(server_name, %error, \"failed to read stored MCP OAuth \
      credentials\"); error.to_string() }) });"; };
  { source = "codex-mcp/src/server.rs"; line = 289; end_line = 289;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let credential_name = config.oauth_credential_name(server_name);"; };
  { source = "codex-mcp/src/server.rs"; line = 476; end_line = 476;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let credential_name = config.oauth_credential_name(server_name);"; };
  { source = "codex-mcp/src/tools.rs"; line = 355; end_line = 355;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let max_tool_len = \
      MAX_TOOL_NAME_LENGTH.saturating_sub(namespace.len() + \
      reserved_len);"; };
  { source = "codex-mcp/src/tools.rs"; line = 364; end_line = 364;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let max_namespace_len = \
      MAX_TOOL_NAME_LENGTH.saturating_sub(suffix.len() + reserved_len);"; };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 447; end_line = 447;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let lookup = context.add_context( None);"; };
]
