(*
   Completeness deepening round 64 (2026-12-26, tools line): body-level
   await-chain let bindings [let x = <expr>.await.<chain>;] /
   [let x = <expr>.await?.<chain>;] (61 of 517 occurrences; see
   codex_body_let_await_chain_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies codex-mcp 61 occurrences semantic 1:1
   (codex-mcp 61),
   each occurrence a record of source, line, end_line, pattern_kind
   ([ident] / [mut-ident] / [tuple]), chain_kind (the first step
   after the top-level [.await]), context (what immediately
   precedes the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them swallow
   code), in source order.  ococ overlap: OCaml binds a
   synchronously produced value with no [.await] suspension point
   or post-await chain; registered only, no replacement.
*)


open Codex_body_let_await_chain_semantics

let bodied_occurrences = 61

let all_occurrences : await_chain_let list = [
  { source = "codex-mcp/src/auth_tests.rs"; line = 117; end_line = 121;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = deferred .resolve(context.clone(), \
      \"https://future.openai.com/mcp\") .await .err() \
      .expect(\"unsupported OpenAI destination must fail before registration\");" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 890; end_line = 896;
    pattern_kind = "ident"; chain_kind = "is_some_and";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ready = !pending && connection \
      .reusable_client(&connection_identity) .await \
      .is_some_and(|client| { expected_protocol_mode == \
      Some(client.client.protocol_mode()) });" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 971; end_line = 974;
    pattern_kind = "ident"; chain_kind = "filter";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ready = connection .reusable_client(&connection_identity) \
      .await .filter(|_| previous_view.catalog_item_limit == \
      catalog_item_limit);" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 54; end_line = 57;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let server = server .serve(server_stream) .await \
      .expect(\"serve metadata echo\");" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 230; end_line = 237;
    pattern_kind = "ident"; chain_kind = "inspect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = view .connection .client() .await .inspect_err( |_| \
      tracing::error!(server = %key, \
      \"MCP resource operation failed during startup\"), ) \
      .context(\"failed to get client\")?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 815; end_line = 822;
    pattern_kind = "mut-ident"; chain_kind = "inspect_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut client = view .connection .client() .await .inspect_err( \
      |_| tracing::error!(server = ?server_name, \
      \"MCP tool call failed during startup\"), ) .with_context(|| \
      format!(\"Could not start MCP server `{server_name}`\"))?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 867; end_line = 871;
    pattern_kind = "mut-ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut client = view .connection .client() .await \
      .context(\"Could not start Apps server\")?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 975; end_line = 978;
    pattern_kind = "tuple"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_, tools) = self .refresh_codex_apps_tool_catalog(|| \
      Some(())) .await? \
      .context(\"Apps discovery refresh skipped publication\")?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1029; end_line = 1034;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let managed_client = view .connection .client() \
      .instrument(tracing::info_span!(\"mcp.apps.client_ready_wait\")) \
      .await .context(\"failed to get client\")?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1045; end_line = 1062;
    pattern_kind = "tuple"; chain_kind = "with_context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (client_tools, meta) = list_tools_for_client_uncached( \
      CODEX_APPS_MCP_SERVER_NAME, managed_client \
      .codex_apps_tools_cache_context .as_ref() \
      .and_then(ConnectorRuntimeContext::discovery_model), \
      \"explicit\", &managed_client.client, view.tool_timeout, \
      view.catalog_item_limit, \
      managed_client.server_instructions.as_deref(), ) .await \
      .with_context(|| { format!( \
      \"failed to refresh tools for MCP server '{CODEX_APPS_MCP_SERVER_NAME}'\" \
      ) })?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 416; end_line = 419;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let server = server .serve(server_stream) .await \
      .expect(\"serve test MCP server\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 525; end_line = 528;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let server = server .serve(server_stream) .await \
      .expect(\"serve disconnecting MCP tools\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 916; end_line = 921;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let statuses = tokio::time::timeout( Duration::from_millis( \
      100), manager.connection_statuses(), ) .await \
      .expect(\"status must not await startup\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1260; end_line = 1271;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = sender( NumberOrString::Number(1), \
      codex_rmcp_client::Elicitation::Mcp(ElicitRequestParams::FormElicitationParams \
      { meta: None, message: \"Confirm?\".to_string(), \
      requested_schema: rmcp::model::ElicitationSchema::builder() \
      .build() .expect(\"schema should build\"), }), ) .await \
      .expect(\"elicitation should auto accept\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1299; end_line = 1317;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = sender( NumberOrString::Number(1), \
      codex_rmcp_client::Elicitation::Mcp(ElicitRequestParams::FormElicitationParams \
      { meta: None, message: \"What should I say?\".to_string(), \
      requested_schema: rmcp::model::ElicitationSchema::builder() \
      .required_property( \"message\", \
      rmcp::model::PrimitiveSchemaDefinition::String( \
      rmcp::model::StringSchema::new(), ), ) .build() \
      .expect(\"schema should build\"), }), ) .await \
      .expect(\"elicitation should auto decline\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1664; end_line = 1673;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = sender( NumberOrString::Number(1), \
      codex_rmcp_client::Elicitation::Mcp(ElicitRequestParams::FormElicitationParams \
      { meta: None, message: \"What should I say?\".to_string(), \
      requested_schema: requested_user_input_schema(), }), ) .await \
      .expect(\"headless user-input request should decline\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1736; end_line = 1738;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let response = sender(NumberOrString::Number(1), \
      elicitation.clone()) .await \
      .expect(\"elicitation should resolve\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3057; end_line = 3057;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot_a = \
      refresh_a.await??.expect(\"Apps catalog was published\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3089; end_line = 3092;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot_b = manager_b \
      .refresh_codex_apps_client_catalog(&config, || Some(())) .await? \
      .expect(\"Apps catalog was published\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3612; end_line = 3622;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = tokio::time::timeout( Duration::from_millis(500), \
      manager.capture_binding_with_metadata( Arc::new(plugin_config), \
      false, &[], &HashSet::new(), ), ) .await \
      .expect(\"all optional servers should share the configured startup grace\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3626; end_line = 3628;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = tokio::time::timeout(Duration::from_millis(1), \
      capture_binding(&manager)) .await \
      .expect(\"later bindings must not restart the optional startup grace\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3748; end_line = 3748;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = capture.await.expect(\"capture binding task\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3870; end_line = 3875;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = tokio::time::timeout( Duration::from_millis(1500), \
      capture_binding(&create_connection_set()), ) .await \
      .expect(\"the first thread should receive the optional startup grace\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3879; end_line = 3884;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = tokio::time::timeout( Duration::from_millis(1), \
      capture_binding(&create_connection_set()), ) .await \
      .expect(\"the next thread must not restart the same server's startup grace\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3906; end_line = 3911;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let restored = tokio::time::timeout( \
      Duration::from_millis(1500), \
      capture_binding(&create_connection_set()), ) .await \
      .expect(\"restoring the startup grace should create a fresh deadline\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3919; end_line = 3929;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let updated = tokio::time::timeout( Duration::from_millis(500), \
      updated_manager.capture_binding_with_metadata( \
      Arc::new(updated_config), false, &[], &HashSet::new(), ), ) \
      .await \
      .expect(\"a changed startup grace should receive its newly configured deadline\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3945; end_line = 3947;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cached = tokio::time::timeout(Duration::from_millis(1), \
      capture_binding(&cached_manager)) .await \
      .expect(\"cached tools should be immediately available to later threads\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3968; end_line = 3973;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = tokio::time::timeout( Duration::from_millis(1500), \
      capture_binding(&create_connection_set()), ) .await \
      .expect(\"non-cacheable servers should keep their per-thread startup grace\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4057; end_line = 4060;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let revisions = manager .stable_catalog_revisions(&[], \
      &HashSet::new()) .await .expect(\"cached catalog\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4156; end_line = 4158;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = tokio::time::timeout(Duration::from_secs( 1), \
      binding) .await \
      .expect(\"cached server A should not need startup\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4300; end_line = 4300;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = \
      binding.await.expect(\"binding capture should complete\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4573; end_line = 4573;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = \
      listing.await.expect(\"tool listing should complete\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4665; end_line = 4668;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let managed = client .client() .await \
      .expect(\"startup cancellation should not disable a ready client\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4722; end_line = 4722;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = \
      list_task.await.expect(\"tool listing task should not panic\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5165; end_line = 5167;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_tools = \
      tokio::time::timeout(Duration::from_millis(10), \
      manager.list_all_tools()) .await \
      .expect(\"cached tools should not wait for reconnect\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5170; end_line = 5172;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_tools = \
      tokio::time::timeout(Duration::from_millis(10), \
      manager.list_all_tools()) .await \
      .expect(\"concurrent cached tools should not wait for reconnect\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5188; end_line = 5190;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pending_step = \
      tokio::time::timeout(Duration::from_millis(10), \
      capture_binding(&manager)) .await \
      .expect(\"step capture should not wait for reconnect\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6763; end_line = 6766;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let revisions = reconciled .stable_catalog_revisions(&[], \
      &HashSet::new()) .await .expect(\"stable before notification\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6816; end_line = 6818;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failed = tokio::time::timeout(Duration::from_secs(3), \
      capture_binding(&reconciled)) .await \
      .expect(\"refresh must use the reconciled timeout\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6834; end_line = 6838;
    pattern_kind = "tuple"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first, second) = \
      tokio::time::timeout(Duration::from_secs(1), async { \
      tokio::join!(capture_binding(&previous), \
      capture_binding(&reconciled)) }) .await \
      .expect(\"notification refresh must not wait for a running call\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6919; end_line = 6924;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = tokio::time::timeout( \
      Duration::from_millis(100), reconcile_reusable_server(&previous, \
      config, runtime_context), ) .await \
      .expect(\"reconciliation must not wait for an unchanged pending MCP server\");" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 543; end_line = 546;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = \
      tokio::time::timeout(std::time::Duration::from_secs(1), \
      events.recv()) .await .expect(\"elicitation should prompt\") \
      .expect(\"event channel should remain open\");" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 75; end_line = 78;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let lease = manager .lease_account_oauth_grant() .await? \
      .context(\"account grant\")?;" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 102; end_line = 115;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let statuses = tokio::time::timeout( Duration::from_secs(5), \
      compute_auth_statuses( servers.iter(), \
      OAuthCredentialsStoreMode::Disabled, \
      AuthKeyringBackendKind::default(), Some(&auth), Some(&manager), \
      &crate::EmaState::default(), &runtime_context, ), ) .await \
      .context(\"MCP auth status waited for the held account lease\")?;" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 20; end_line = 34;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pages = collect_paginated(\"tools/list\", None, move \
      |params| { let observed = Arc::clone(&observed); async move { \
      let cursor = params.and_then(|params| params.cursor); \
      observed.lock().expect(\"request lock\").push(cursor.clone()); \
      match cursor.as_deref() { None => Ok((vec![\"first\"], \
      Some(String::new()))), Some(\"\") => Ok((vec![\"second\"], \
      Some(\"last\".to_string()))), Some(\"last\") => \
      Ok((vec![\"third\"], None)), Some(cursor) => \
      Err(anyhow!(\"unexpected cursor: {cursor}\")), } } }) .await \
      .expect(\"paginated request succeeds\");" };
  { source = "codex-mcp/src/resource_client.rs"; line = 103; end_line = 106;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let request = client .send_event_stream_request(Some(params)) \
      .await .context(\"events/stream request failed\")?;" };
  { source = "codex-mcp/src/resource_client.rs"; line = 370; end_line = 374;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = managed .client \
      .send_custom_request_with_timeout(\"events/list\", None, \
      request_timeout) .await \
      .context(\"events/list request failed\")?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 1630; end_line = 1637;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let before = McpRuntime::binding_from_published_runtime( \
      Arc::clone(&published), None, &[], &HashSet::new(), ) .await \
      .expect(\"initial binding\");" };
  { source = "codex-mcp/src/runtime.rs"; line = 1638; end_line = 1645;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let repeated = McpRuntime::binding_from_published_runtime( \
      Arc::clone(&published), None, &[], &HashSet::new(), ) .await \
      .expect(\"cached initial binding\");" };
  { source = "codex-mcp/src/runtime.rs"; line = 1650; end_line = 1657;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refreshed = McpRuntime::binding_from_published_runtime( \
      Arc::clone(&published), None, &[], &HashSet::new(), ) .await \
      .expect(\"refreshed binding\");" };
  { source = "codex-mcp/src/runtime.rs"; line = 1676; end_line = 1683;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let repeated = McpRuntime::binding_from_published_runtime( \
      Arc::clone(&published), None, &[], &HashSet::new(), ) .await \
      .expect(\"cached refreshed binding\");" };
  { source = "codex-mcp/src/runtime.rs"; line = 1693; end_line = 1700;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rebound = McpRuntime::binding_from_published_runtime( \
      Arc::clone(&published), None, &[], &HashSet::new(), ) .await \
      .expect(\"rebound catalog\");" };
  { source = "codex-mcp/src/runtime.rs"; line = 1750; end_line = 1757;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = McpRuntime::binding_from_published_runtime( \
      Arc::clone(&published), None, &[], &HashSet::new(), ) .await \
      .expect(\"first binding\");" };
  { source = "codex-mcp/src/runtime.rs"; line = 1758; end_line = 1765;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let repeated = McpRuntime::binding_from_published_runtime( \
      Arc::clone(&published), None, &[], &HashSet::new(), ) .await \
      .expect(\"repeated binding\");" };
  { source = "codex-mcp/src/runtime.rs"; line = 1773; end_line = 1780;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refreshed = McpRuntime::binding_from_published_runtime( \
      republished, None, &[], &HashSet::new(), ) .await \
      .expect(\"republished binding\");" };
  { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs"; line = 34; end_line = 37;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let revision = connections .stable_catalog_revisions( &[], \
      &HashSet::new()) .await .expect(\"Apps catalog is ready\");" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 157; end_line = 157;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = \
      binding.await.expect(\"binding from the old publication\");" };
  { source = "codex-mcp/src/trusted_access.rs"; line = 222; end_line = 225;
    pattern_kind = "tuple"; chain_kind = "ok";
    context = "block-head"; terminator = "semicolon";
    text = "let (resolver, context) = resolver .resolve(context.clone(), \
      &self.chatgpt_base_url) .await .ok()?;" };
  { source = "codex-mcp/src/trusted_access.rs"; line = 236; end_line = 248;
    pattern_kind = "ident"; chain_kind = "ok";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let headers = provider .apply_auth_headers(Default::default()) \
      .await .ok()? .iter() .map(|(name, value)| { Some(HttpHeader { \
      name: name.as_str().to_string(), value: \
      value.to_str().ok()?.to_string(), value_env_var: None, }) }) \
      .collect::<Option<Vec<_>>>()?;" };
  { source = "codex-mcp/src/trusted_access.rs"; line = 249; end_line = 264;
    pattern_kind = "tuple"; chain_kind = "ok";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (response, mut response_body) = http_client \
      .http_request_stream(HttpRequestParams { method: \
      \"GET\".to_string(), url: format!( \
      \"{}/accounts/verified_access\", \
      self.chatgpt_base_url.trim_end_matches('/') ), headers, body: \
      None, timeout_ms: Some(TRUSTED_ACCESS_TIMEOUT.as_millis() as \
      u64), redirect_policy: HttpRedirectPolicy::Stop, request_id: \
      \"trusted-access-status\".to_string(), stream_response: true, }) \
      .await .ok()?;" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 388; end_line = 388;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = context.add_context( \
      None).await.expect(\"metadata\");" };
]
