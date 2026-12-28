(*
   Completeness deepening round 61 (2026-12-26, tools line): body-level
   non-plain-pattern await let bindings -- tuple destructures
   [let (a, b) = <expr>.await;], mutable bindings
   [let mut x = <expr>.await;] and struct destructures
   [let S { f, .. } = <expr>.await;], optionally fallible
   (504 occurrences over 7 of the 18 owning crates; see
   codex_body_let_await_pattern_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies codex-mcp 55 (test-file 38; codex-mcp 55)
   occurrences semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([tuple] / [mut-ident] / [struct]),
   await_kind ([plain-call] / [method-call] / [path-call] /
   [place]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments dropped
   where collapsing would let them swallow code), in source order.
   ococ overlap: OCaml destructures or mutates a synchronously
   produced value with no [.await] suspension point; registered
   only, no replacement.
*)


open Codex_body_let_await_pattern_semantics

let bodied_occurrences = 55

let all_occurrences : await_pattern_let list = [
  { source = "codex-mcp/src/auth_tests.rs"; line = 131; end_line = 131;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (provider, selected_context) = \
      deferred.resolve(context.clone(), &server.uri()).await?;" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 175; end_line = 175;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_, current_context) = current.resolve(context, \
      &server.uri()).await?;" };
  { source = "codex-mcp/src/binding.rs"; line = 514; end_line = 514;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (arguments, meta) = prepare().await?;" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 274; end_line = 276;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (tools, meta, context) = fetch() \
      .instrument(tracing::info_span!(\"mcp.catalog.fetch\")) .await?;" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 282; end_line = 286;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut current = self .current .write() \
      .instrument(tracing::info_span!(\"mcp.catalog.publication_lock_wait\")) \
      .await;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1194; end_line = 1194;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut outcome = async_managed_client.client().await;" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 151; end_line = 151;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut managed = \
      create_test_managed_client(vec![create_test_tool(\"docs\", \
      \"echo\")]).await;" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 244; end_line = 244;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut client = create_test_managed_client(Vec::new()).await;" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 184; end_line = 184;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut client = \
      create_ready_async_managed_client(vec![]).await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 157; end_line = 167;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (listed, _) = list_tools_for_client_uncached( \
      CODEX_APPS_MCP_SERVER_NAME, Some(model), \"model\", &client.client, \
      Some(self.refresh_timeout.min(SEARCH_MODEL_SWITCH_TIMEOUT)), \
      self.catalog_item_limit, client.server_instructions.as_deref(), ) \
      .boxed() .await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 718; end_line = 718;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut client = \
      create_ready_async_managed_client(Vec::new()).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 894; end_line = 894;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut client = \
      create_ready_async_managed_client(Vec::new()).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 899; end_line = 899;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut pending = \
      create_ready_async_managed_client(Vec::new()).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2558; end_line = 2561;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut manager = create_test_manager_with_ready_apps_client( \
      cache, \"test\", None, None, ) .await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2805; end_line = 2812;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut ready_client = create_test_managed_client(vec![ \
      create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"client_local_tool\"), \
      create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \
      \"client_local_blocked\"), visible_collision, hidden_collision, \
      app_only, ]) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2979; end_line = 2985;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut manager_b = \
      create_test_manager_with_ready_apps_client( cache_context_b, \
      \"b_only\", None, None, ) .await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4612; end_line = 4612;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (tools, errors, metadata) = \
      manager.list_catalogs_with_errors(|_| true).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6482; end_line = 6488;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut previous = create_test_manager_with_ready_apps_client( \
      cache_context, \"refreshed\", None, None, ) .await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6606; end_line = 6615;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (initial_tools, initial_meta) = \
      list_tools_for_client_uncached( \"docs\", None, \"test\", &client, \
      None, crate::pagination::MAX_MCP_CATALOG_ITEMS, \
      initialize.instructions.as_deref(), ) .await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6897; end_line = 6898;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut previous = manager_with_reusable_ready_server(&config, \
      &runtime_context, tools.clone()).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6943; end_line = 6944;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut previous = manager_with_reusable_ready_server(&config, \
      &runtime_context, tools.clone()).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6993; end_line = 6994;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut previous = manager_with_reusable_ready_server(&config, \
      &runtime_context, Vec::new()).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7376; end_line = 7381;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut previous = manager_with_reusable_ready_server( \
      &config, &runtime_context, vec![create_test_tool(\"docs\", \
      \"search\")], ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7498; end_line = 7503;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut previous = manager_with_reusable_ready_server( \
      &config, &runtime_context, vec![create_test_tool(\"docs\", \
      \"search\")], ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7534; end_line = 7534;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut connected_client = view.connection.client().await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7622; end_line = 7627;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut previous = manager_with_reusable_ready_server( \
      &server_config, &runtime_context, vec![create_test_tool(\"docs\", \
      \"search\")], ) .await;" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 156; end_line = 165;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (tools, meta) = list_tools_for_client_uncached( \
      &self.key.server_name, None, \"shared_connection\", &client.client, \
      Some(self.key.startup_timeout), self.key.catalog_item_limit, \
      client.server_instructions.as_deref(), ) .await?;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 195; end_line = 198;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut client = create_ready_async_managed_client(Vec::new()) \
      .await .client() .await?;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 223; end_line = 232;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (tools, meta) = list_tools_for_client_uncached( \
      \"test_server\", None, \"test\", &client.client, None, 100, None, ) \
      .await?;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 368; end_line = 368;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first, first_id) = peer.chat().await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 369; end_line = 369;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (other, other_id) = peer.chat().await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 414; end_line = 414;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_other, _) = peer.chat().await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 415; end_line = 415;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (chat, id) = peer.chat().await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 443; end_line = 443;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_other, _) = peer.chat().await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 568; end_line = 568;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut owned = \
      create_ready_async_managed_client(Vec::new()).await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 571; end_line = 571;
    pattern_kind = "tuple"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (resources, templates) = waiting.await;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 634; end_line = 634;
    pattern_kind = "mut-ident"; await_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let mut client = startup.await?;" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 711; end_line = 711;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut owner = \
      create_ready_async_managed_client(Vec::new()).await;" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 246; end_line = 246;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut source = EnterpriseTokenSource::new(registration, \
      self, exchange_client).await?;" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 243; end_line = 265;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (token, receipt) = exchange_ema_auth_token( \
      EmaAuthTokenExchangeRequest { server_url: \
      self.registration.server_url(), resource: \
      self.registration.resource(), scopes: self.registration.scopes(), \
      mcp_client_id: self.registration.client_id(), mcp_client_secret: \
      self.registration.client_secret(), token_endpoint_auth_method: \
      self.registration.token_endpoint_auth_method(), \
      expected_authorization_server_issuer: self .registration \
      .authorization_server_issuer(), idp_issuer: &idp.issuer, \
      idp_client_id: client_id, idp_identity: identity, idp_http_client: \
      Arc::clone(&self.http_client), resource_http_client: \
      Arc::clone(&self.http_client), }, |lease| match lease { \
      IdpLease::Account(lease) => \
      ExchangeReceipt::Account(lease.release()), IdpLease::Keyring(lease) \
      => ExchangeReceipt::Keyring(lease), }, ) .await?;" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 174; end_line = 174;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut client = \
      create_ready_async_managed_client(Vec::new()).await;" };
  { source = "codex-mcp/src/pagination.rs"; line = 53; end_line = 53;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (items, next_cursor) = fetch(params).await?;" };
  { source = "codex-mcp/src/resource_client.rs"; line = 323; end_line = 325;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (managed, timeout) = connections \
      .client_by_name(CODEX_APPS_MCP_SERVER_NAME) .await?;" };
  { source = "codex-mcp/src/resource_client.rs"; line = 367; end_line = 369;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (managed, request_timeout) = connections \
      .client_by_name(CODEX_APPS_MCP_SERVER_NAME) .await?;" };
  { source = "codex-mcp/src/resource_client.rs"; line = 398; end_line = 400;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (managed, _) = connections \
      .client_by_name(CODEX_APPS_MCP_SERVER_NAME) .await?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1412; end_line = 1412;
    pattern_kind = "tuple"; await_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let (tools, meta) = list.await?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1748; end_line = 1748;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (provider, context) = provider.resolve(runtime_context, \
      &url).await?;" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 107; end_line = 108;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first, second) = \
      start_overlapping_apps_clients(home.path(), \
      DEFAULT_STARTUP_TIMEOUT).await?;" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 137; end_line = 138;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first, second) = \
      start_overlapping_apps_clients(home.path(), \
      Duration::from_secs(5)).await?;" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 155; end_line = 156;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first, second) = \
      start_overlapping_apps_clients(home.path(), \
      DEFAULT_STARTUP_TIMEOUT).await?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 719; end_line = 726;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (binding, cacheable) = \
      Box::pin(current.connections.capture_binding_for_model( model, \
      config, current.plugins_available, required_servers, \
      required_plugins, )) .await;" };
  { source = "codex-mcp/src/runtime.rs"; line = 1212; end_line = 1212;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut statuses = \
      current.connections.connection_statuses().await;" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 61; end_line = 61;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut owner = \
      create_ready_async_managed_client(Vec::new()).await;" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 176; end_line = 176;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut other_owner = \
      create_ready_async_managed_client(Vec::new()).await;" };
  { source = "codex-mcp/src/sandbox_executable.rs"; line = 21; end_line = 21;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut probes = PROBES.lock().await;" };
]
