(* Completeness deepening round 35 (2026-12-25, tools
   line): body-level [async move] blocks (417
   occurrences over the 18 owning crates; see
   codex_body_async_move_block_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies
   codex-mcp + rmcp-client' share: 215 occurrences
   (test-file 114;
   codex-mcp 91, rmcp-client 124) semantic 1:1, each occurrence a record
   of source, line, end_line, context (what immediately
   precedes the block), suffix (what immediately
   follows it) and block text verbatim with whitespace
   outside string literals collapsed (line comments
   keep their terminating newline), in source order.
   ococ overlap: none (OCaml has no Rust [async move]
   surface); registered only, no replacement. *)

open Codex_body_async_move_block_semantics

let bodied_occurrences = 215

let all_occurrences : async_move_block list = [
  { source = "codex-mcp/src/auth.rs"; line = 186; end_line = 198;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let selected = self.auth.resolve(headers).await?; let factory = \
      selected.bind_http_client_factory(self.http_client_factory.clone())?; // Reuse the connection's \
      transport, including its original account-policy binding.\n// A newly selected policy must not \
      revive a connection that was already revoked.\nif factory != self.http_client_factory { return \
      Err(AuthError::Build( \"runtime authentication changed the MCP connection's network policy\" \
      .to_string(), )); } Ok(selected.auth) }" };
  { source = "codex-mcp/src/auth_changes.rs"; line = 33; end_line = 41;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { while changes.changed().await.is_ok() { if notify(&client, &mut \
      changes).await.is_err() { tracing::warn!(\"MCP auth invalidation delivery failed; closing \
      connection\"); client.shutdown().await; break; } } }" };
  { source = "codex-mcp/src/auth_changes_tests.rs"; line = 30; end_line = 37;
    context = "tail"; suffix = "boxed";
    text =
      "async move { let (client, transport) = tokio::io::duplex(/*max_buf_size*/ 4096); \
      tokio::spawn(async move { let service = server.serve(transport).await.unwrap(); \
      service.waiting().await.unwrap(); }); Ok(client) }" };
  { source = "codex-mcp/src/auth_changes_tests.rs"; line = 32; end_line = 35;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let service = server.serve(transport).await.unwrap(); \
      service.waiting().await.unwrap(); }" };
  { source = "codex-mcp/src/binding.rs"; line = 464; end_line = 464;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { Ok((arguments, meta)) }" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 117; end_line = 127;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { let resources = collect_paginated(\"resources/list\", timeout, |params| { let \
      client = Arc::clone(&client); async move { let response = client.list_resources(params, \
      timeout).await?; Ok((response.resources, response.next_cursor)) } }) .await; (server_name, \
      resources) }" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 120; end_line = 123;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let response = client.list_resources(params, timeout).await?; \
      Ok((response.resources, response.next_cursor)) }" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 148; end_line = 158;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { let templates = collect_paginated(\"resources/templates/list\", timeout, |params| \
      { let client = Arc::clone(&client); async move { let response = \
      client.list_resource_templates(params, timeout).await?; Ok((response.resource_templates, \
      response.next_cursor)) } }) .await; (server_name, templates) }" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 151; end_line = 154;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let response = client.list_resource_templates(params, timeout).await?; \
      Ok((response.resource_templates, response.next_cursor)) }" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 425; end_line = 428;
    context = "closure"; suffix = "comma";
    text =
      "async move { marker.store(true, Ordering::SeqCst); Ok((None, None)) }" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 453; end_line = 461;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { prepared .call_with_preparation(/*requested_timeout*/ None, || async move { \
      started.notify_one(); finish.notified().await; Err(anyhow::anyhow!(\"stop after preparation\")) \
      }) .await }" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 455; end_line = 459;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { started.notify_one(); finish.notified().await; Err(anyhow::anyhow!(\"stop after \
      preparation\")) }" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 141; end_line = 161;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { let Err(error @ StartupOutcomeError::Failed { .. }) = &outcome else { return \
      outcome; }; if error.is_authentication_required() { return outcome; } \
      error.wait_for_shutdown().await; let Some(client) = previous.client.ready_client() else { \
      return outcome; }; if client.client.is_closed().await { return outcome; } if \
      cancellation.is_cancelled() || previous.client.cancel_token.is_cancelled() { return \
      Err(StartupOutcomeError::Cancelled); } // The connection owns the startup token and the \
      capabilities for this transport.\nselected.get_or_init(|| previous); Ok(client) }" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 924; end_line = 924;
    context = "call:push"; suffix = "boxed";
    text =
      "async move { (server_key, client.client().await) }" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1023; end_line = 1040;
    context = "call:push"; suffix = "boxed";
    text =
      "async move { if let Some(tx_event) = tx_event.as_ref() { let _ = emit_update( \
      submit_id.as_str(), tx_event, McpStartupUpdateEvent { server: server_name.clone(), \
      environment_id: server_key .scoped_environment_id() .map(str::to_owned), status, duration_ms: \
      None, }, ) .await; } (server_key, Err(error)) }" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1045; end_line = 1045;
    context = "call:push"; suffix = "boxed";
    text =
      "async move { (server_key, client.client().await) }" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1172; end_line = 1285;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { if let Some(mut startup_receiver) = startup_receiver && tokio::select! { started = \
      startup_receiver.wait_for(|started| *started) => started.is_err(), () = \
      cancel_token.cancelled() => true, } { return (server_key, Err(StartupOutcomeError::Cancelled)); \
      } if defer_startup && let Some(tx_event) = tx_event.as_ref() { let _ = emit_update( \
      submit_id.as_str(), tx_event, McpStartupUpdateEvent { server: server_name.clone(), \
      environment_id: server_key.scoped_environment_id().map(str::to_owned), status: \
      McpStartupStatus::Starting, duration_ms: None, }, ) .await; } let mut outcome = \
      async_managed_client.client().await; if cancel_token.is_cancelled() { outcome = \
      Err(StartupOutcomeError::Cancelled); } if let Some(tx_event) = tx_event.as_ref() { let \
      auth_state = match &outcome { Err(error) if error.is_authentication_required() && \
      !has_runtime_auth && !matches!(configured_config.auth, McpServerAuth::EmaAuth) => { match \
      &configured_config.transport { McpServerTransportConfig::StreamableHttp { url, \
      bearer_token_env_var, http_headers, env_http_headers, .. } => { match \
      determine_streamable_http_auth_status_from_credentials( configured_config \
      .oauth_credential_name(&server_name) .as_ref(), url, bearer_token_env_var.as_deref(), \
      http_headers.clone(), env_http_headers.clone(), store_mode, keyring_backend_kind, ) { \
      Ok(auth_state) => auth_state, Err(error) => { warn!( \"failed to read stored auth status for \
      MCP server `{server_name}`: {error:?}\" ); None } } } McpServerTransportConfig::Stdio { .. } => \
      None, } } Ok(_) | Err(_) => None, }; if cancel_token.is_cancelled() { outcome = \
      Err(StartupOutcomeError::Cancelled); } let status = match &outcome { Ok(_) => \
      McpStartupStatus::Ready, Err(StartupOutcomeError::Cancelled) => McpStartupStatus::Cancelled, \
      Err(error) => { let reason = mcp_startup_failure_reason(auth_state, error); let error_str = \
      mcp_init_error_display( server_name.as_str(), Some(&configured_config), error, reason, ); \
      McpStartupStatus::Failed { error: error_str, reason, } } }; let duration_ms = \
      initial_measurement .get() .and_then(|measurement| measurement.duration_ms_for(&status)); let _ \
      = emit_update( submit_id.as_str(), tx_event, McpStartupUpdateEvent { server: \
      server_name.clone(), environment_id: server_key.scoped_environment_id().map(str::to_owned), \
      status, duration_ms, }, ) .await; } if cancel_token.is_cancelled() { outcome = \
      Err(StartupOutcomeError::Cancelled); } if startup_policy != \
      McpStartupPolicy::EagerWithoutAppsReconnect && matches!(&outcome, \
      Err(StartupOutcomeError::Failed { .. })) { \
      async_managed_client.reconnect_failed_startup().await; } (server_key, outcome) }" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1309; end_line = 1384;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { if !publication_gate.wait().await { return; } // Announce the complete eager batch \
      before a fast helper can report Ready.\n// Dormant helpers announce themselves separately when \
      their first caller arrives.\nif let Some(tx_event) = &tx_event { for server in eager_starts { \
      let _ = emit_update( startup_submit_id.as_str(), tx_event, McpStartupUpdateEvent { server: \
      server.name().to_owned(), environment_id: server.scoped_environment_id().map(str::to_owned), \
      status: McpStartupStatus::Starting, duration_ms: None, }, ) .await; } } for worker in \
      deferred_workers { tokio::spawn(worker); } let outcomes = \
      JoinSet::from_iter(eager_workers).join_all().await; if retry_only { return; } let legacy_name = \
      |key: McpServerKey| { summary_config .mcp_server_catalog .legacy_server_name(&key) \
      .map(str::to_owned) }; if let Some(tx_event) = tx_event { let mut summary = \
      McpStartupCompleteEvent::default(); for key in reused_ready { let Some(server_name) = \
      legacy_name(key.clone()) else { continue; }; summary.ready.push(server_name); let _ = \
      emit_update( startup_submit_id.as_str(), &tx_event, McpStartupUpdateEvent { server: \
      key.name().to_owned(), environment_id: key.scoped_environment_id().map(str::to_owned), status: \
      McpStartupStatus::Ready, duration_ms: None, }, ) .await; } for (key, outcome) in outcomes { let \
      Some(server_name) = legacy_name(key) else { continue; }; match outcome { Ok(_) => \
      summary.ready.push(server_name), Err(StartupOutcomeError::Cancelled) => \
      summary.cancelled.push(server_name), Err(StartupOutcomeError::Failed { error, .. }) => { \
      summary.failed.push(McpStartupFailure { server: server_name, error, }) } } } let _ = tx_event \
      .send(Event { id: startup_submit_id, msg: EventMsg::McpStartupComplete(summary), }) .await; } }" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1516; end_line = 1518;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { join_all(connections.iter().map(|connection| connection.shutdown())).await; }" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 51; end_line = 61;
    context = "tail"; suffix = "boxed";
    text =
      "async move { let (client_stream, server_stream) = tokio::io::duplex(4096); tokio::spawn(async \
      move { let server = server .serve(server_stream) .await .expect(\"serve metadata echo\"); \
      server.waiting().await }); Ok(client_stream) }" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 53; end_line = 59;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let server = server .serve(server_stream) .await .expect(\"serve metadata echo\"); \
      server.waiting().await }" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 61; end_line = 71;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { let resources = collect_paginated(\"resources/list\", timeout, |params| { let \
      client = client.clone(); async move { let response = client.list_resources(params, \
      timeout).await?; Ok((response.resources, response.next_cursor)) } }) .await; (server_name, \
      resources) }" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 64; end_line = 67;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let response = client.list_resources(params, timeout).await?; \
      Ok((response.resources, response.next_cursor)) }" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 107; end_line = 117;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { let templates = collect_paginated(\"resources/templates/list\", timeout, |params| \
      { let client = client.clone(); async move { let response = \
      client.list_resource_templates(params, timeout).await?; Ok((response.resource_templates, \
      response.next_cursor)) } }) .await; (server_name, templates) }" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 110; end_line = 113;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let response = client.list_resource_templates(params, timeout).await?; \
      Ok((response.resource_templates, response.next_cursor)) }" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 343; end_line = 373;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { view.connection.client.reconnect_failed_startup().await; let has_cached_tools = \
      view.connection.client.has_cached_tools(); let startup_complete = view .connection .client \
      .startup_complete .load(Ordering::Acquire); let server_tools = view \
      .listed_catalog(server_name.name(), &self.tool_plugin_context, exposure) \
      .instrument(trace_span!( \"list_tools_for_server\", server_name = %server_name, \
      has_cached_tools, startup_complete )) .await; let result = match server_tools { Ok(catalog) => \
      Ok(catalog), Err(error) => { trace!( server_name = %server_name, has_cached_tools, \
      startup_complete, \"MCP server tools unavailable while building tool list\" ); Err(error) } }; \
      (server_name.to_owned(), result) }" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 533; end_line = 544;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { let cached_tools = self .wait_for_binding_startup( server_name, view, \
      required_servers, required_plugins, optional_mcp_startup_grace, ) .await; (server_name, view, \
      cached_tools) }" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 548; end_line = 641;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { let startup_pending = !view .connection .client .startup_complete \
      .load(Ordering::Acquire); // A transient Apps startup failure must not remove functions already \
      discovered\n// by the model. Keep retrying even when the cached catalog supplies this \
      step.\nview.connection.client.reconnect_failed_startup().await; let accepts_cached_catalog = \
      view.startup_readiness == McpStartupReadiness::Catalog || \
      (view.connection.client.is_codex_apps_mcp_server && \
      !view.connection.client.cancel_token.is_cancelled()); let cached_tools = if startup_pending || \
      (accepts_cached_catalog && view.connection.client.ready_client().is_none()) { \
      view.cached_startup_tools(cached_tools).await } else { None }; let (client, mut server_tools, \
      catalog_source) = if let Some(cached_tools) = cached_tools { (None, cached_tools, \"cached\") } \
      else { // A server may opt out of caching after the first pass. Required catalog\n// readiness \
      must then wait for discovery rather than silently omit its tools.\n// Apps always needs a \
      catalog, including when its snapshot became stale between passes.\nif startup_pending && \
      server_name.name() != CODEX_APPS_MCP_SERVER_NAME && !(accepts_cached_catalog && \
      self.required_servers.binary_search(server_name).is_ok()) { if let Some(warning_emitted) = \
      &view.connection.client.startup_warning_emitted && !warning_emitted.swap(true, \
      Ordering::Relaxed) { warn!(target: \"codex_mcp_startup\", server_name = ?server_name.name(), \
      reason = \"startup still pending; omitted from this turn\", \"MCP server unavailable\"); } \
      return None; } let Ok(mut client) = view.connection.client().await else { trace!(server_name = \
      %server_name, \"omitting MCP server without an exact ready client\"); return None; }; let \
      raw_name = catalog.server(server_name) .map_or(server_name.name(), |server| server.name()); \
      view.refresh_notified_catalog(raw_name, &client).await; client.tool_timeout = \
      view.tool_timeout; let snapshot = client.tool_catalog.read(Arc::new).await; let server_tools = \
      snapshot.tools.to_vec(); ( Some((Arc::new(client), snapshot)), server_tools, \"live\", ) }; // \
      Keep the original definition and its invocation settings on a transient\n// failure. Don't \
      memoize that fallback as a successful model switch.\nlet mut cacheable = true; if let \
      Some(model) = model && server_name.name() == CODEX_APPS_MCP_SERVER_NAME && let Err(error) = \
      view.select_search_tools(model, &mut server_tools).await { warn!(\"keeping current Search tools \
      after discovery failure: {error:#}\"); cacheable = false; } if client.is_none() { for tool in \
      &mut server_tools { if let Some(annotations) = tool.tool.annotations.as_mut() { \
      annotations.read_only_hint = None; } } } if catalog_log_enabled { let plugin_id = \
      self.plugin_id_for_server(server_name); let server_kind = if server_name.name() == \
      CODEX_APPS_MCP_SERVER_NAME { \"codex_apps\" } else if plugin_id.is_some() { \"plugin\" } else { \
      \"configured\" }; tracing::event!( target: \"codex_otel.trace_safe\", tracing::Level::INFO, \
      event.name = \"mcp.binding_catalog\", product_sku, server_kind, plugin_id = \
      plugin_id.unwrap_or(\"\"), catalog_source, tool_count = server_tools.len(), \"MCP binding \
      catalog materialized\" ); } let server_tools = view.prepare_tools_for_model(server_tools, \
      &self.tool_plugin_context, catalog.exposure()); Some((server_name.clone(), client, \
      server_tools, cacheable)) }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 413; end_line = 423;
    context = "tail"; suffix = "boxed";
    text =
      "async move { let (client_stream, server_stream) = tokio::io::duplex(4096); tokio::spawn(async \
      move { let server = server .serve(server_stream) .await .expect(\"serve test MCP server\"); \
      server.waiting().await.expect(\"wait for test MCP server\"); }); Ok(client_stream) }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 415; end_line = 421;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let server = server .serve(server_stream) .await .expect(\"serve test MCP \
      server\"); server.waiting().await.expect(\"wait for test MCP server\"); }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 479; end_line = 491;
    context = "tail"; suffix = "boxed";
    text =
      "async move { let (client_stream, server_stream) = tokio::io::duplex(4096); tokio::spawn(async \
      move { server .serve(server_stream) .await .expect(\"serve mutable MCP tools\") .waiting() \
      .await .expect(\"mutable MCP tools server completes\"); }); Ok(client_stream) }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 481; end_line = 489;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { server .serve(server_stream) .await .expect(\"serve mutable MCP tools\") \
      .waiting() .await .expect(\"mutable MCP tools server completes\"); }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 522; end_line = 538;
    context = "tail"; suffix = "boxed";
    text =
      "async move { let (client_stream, server_stream) = tokio::io::duplex(4096); tokio::spawn(async \
      move { let server = server .serve(server_stream) .await .expect(\"serve disconnecting MCP \
      tools\"); let cancellation = server.cancellation_token(); tokio::select! { () = \
      disconnect.cancelled() => cancellation.cancel(), result = server.waiting() => { \
      result.expect(\"disconnecting MCP server should complete\"); } } }); Ok(client_stream) }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 524; end_line = 536;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let server = server .serve(server_stream) .await .expect(\"serve disconnecting MCP \
      tools\"); let cancellation = server.cancellation_token(); tokio::select! { () = \
      disconnect.cancelled() => cancellation.cancel(), result = server.waiting() => { \
      result.expect(\"disconnecting MCP server should complete\"); } } }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 965; end_line = 980;
    context = "tail"; suffix = "boxed";
    text =
      "async move { started.notify_one(); release.notified().await; finished.notify_one(); match \
      attempt { 0 | 1 => Err(StartupOutcomeError::Failed { error: \"retry failed\".to_string(), \
      is_authentication_required: attempt == 0, http_status: None, retryable_since: None, \
      is_ema_authentication_required: false, shutdown: None, }), _ => Ok(recovered), } }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1025; end_line = 1030;
    context = "bound"; suffix = "boxed";
    text =
      "async move { started_tx.send(()).expect(\"signal client startup\"); \
      release_rx.await.expect(\"release client startup\"); startup_complete_for_client.store(true, \
      std::sync::atomic::Ordering::Release); Ok(client) }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1698; end_line = 1719;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { for _ in 0..1_000 { assert!(updating_manager.update( test_elicitation_config( \
      \"server\", AskForApproval::OnRequest, PermissionProfile::Disabled ), /*reviewer*/ None, \
      /*lifecycle*/ None, )); assert!(updating_manager.update( test_elicitation_config( \"server\", \
      AskForApproval::Never, PermissionProfile::default() ), /*reviewer*/ None, /*lifecycle*/ None, \
      )); } }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2988; end_line = 2992;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { manager_a_for_refresh .refresh_codex_apps_tools_for_discovery() .await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3049; end_line = 3053;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { manager_a_for_refresh .refresh_codex_apps_client_catalog(&config_for_refresh, || \
      Some(())) .await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3375; end_line = 3384;
    context = "bound"; suffix = "boxed";
    text =
      "async move { startup_started.send(()).expect(\"signal client startup\"); \
      startup_released.await.expect(\"release client startup\"); \
      startup_complete_for_client.store(true, std::sync::atomic::Ordering::Release); \
      Ok(create_test_managed_client(vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \
      \"client_local_tool\", )]) .await) }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3463; end_line = 3467;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { manager_for_startup \
      .wait_for_server_startup(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) .await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3728; end_line = 3737;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { manager .capture_binding_with_metadata( Arc::new(config), /*plugins_available*/ \
      false, /*required_servers*/ &[], /*required_plugins*/ &HashSet::new(), ) .await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4276; end_line = 4280;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { manager_for_startup \
      .wait_for_server_startup(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) .await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4287; end_line = 4287;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { capture_binding(&manager_for_binding).await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4356; end_line = 4360;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { manager_for_startup \
      .wait_for_server_startup(&McpServerKey::unscoped(\"optional\")) .await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4439; end_line = 4439;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { startup_client.client().await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4562; end_line = 4562;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { manager_for_listing.list_all_tools().await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4683; end_line = 4687;
    context = "bound"; suffix = "boxed";
    text =
      "async move { let _ = started_tx.send(()); cancel_token_for_startup.cancelled().await; \
      Err(StartupOutcomeError::Cancelled) }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4716; end_line = 4716;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { manager_for_list.list_all_tools().await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4732; end_line = 4737;
    context = "bound"; suffix = "boxed";
    text =
      "async move { let _ = started_tx.send(()); release_for_client.notified().await; let _ = \
      completed_tx.send(()); Err(StartupOutcomeError::Cancelled) }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4767; end_line = 4767;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { manager.shutdown().await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4915; end_line = 4918;
    context = "tail"; suffix = "boxed";
    text =
      "async move { reconnect_finished.notify_one(); Ok(recovered_client) }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5011; end_line = 5026;
    context = "tail"; suffix = "boxed";
    text =
      "async move { let result = if attempt < 2 { Err(StartupOutcomeError::Failed { error: \"recreated \
      startup failed\".to_string(), is_authentication_required: false, http_status: None, \
      retryable_since: None, is_ema_authentication_required: false, shutdown: None, }) } else { \
      Ok(recovered_client) }; reconnect_finished.notify_one(); result }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5138; end_line = 5143;
    context = "tail"; suffix = "boxed";
    text =
      "async move { attempts.fetch_add(1, std::sync::atomic::Ordering::SeqCst); \
      reconnect_started.notify_one(); release_reconnect.notified().await; Ok(recovered_client) }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6752; end_line = 6760;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { prepared .call_with_preparation(/*requested_timeout*/ None, || async { \
      entered.send(()).unwrap(); resumed.await?; anyhow::bail!(\"stop after preparation\") }) .await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6904; end_line = 6904;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { pending_client.client().await }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6951; end_line = 6951;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { pending_client.client().await }" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 448; end_line = 457;
    context = "bound"; suffix = "boxed";
    text =
      "async move { client .send_custom_request( \"codex/connection/open\", \
      Some(serde_json::json!({\"leaseId\": id})), ) .await .map(|_| ()) \
      .map_err(StartupOutcomeError::from) }" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 508; end_line = 529;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { match (entry.client.clone().await, server_lease) { (Ok(client), None) => \
      client.client.shutdown().await, (Ok(client), Some(lease)) => { let release = lease \
      .release(&client.client, &entry) .or_cancel(&entry.cancellation); tokio::pin!(release); if \
      tokio::time::timeout(LEASE_REQUEST_TIMEOUT, &mut release) .await .is_err() { // Let the chat \
      unload. A late open reply or cancellation write\n// must still precede release while other \
      chats own the connection.\nentry.remove_from_pool(); drop(completion); let _ = release.await; } \
      } (Err(error), _) => error.wait_for_shutdown().await, } }" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 135; end_line = 147;
    context = "tail"; suffix = "boxed";
    text =
      "async move { let (client, transport) = tokio::io::duplex(4096); tokio::spawn(async move { \
      server .serve(transport) .await .unwrap() .waiting() .await .unwrap(); }); Ok(client) }" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 137; end_line = 145;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { server .serve(transport) .await .unwrap() .waiting() .await .unwrap(); }" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 189; end_line = 241;
    context = "tail"; suffix = "boxed";
    text =
      "async move { async { if starts.fetch_add(1, Ordering::SeqCst) == 0 { \
      first_started.notify_one(); release_first.notified().await; } let mut client = \
      create_ready_async_managed_client(Vec::new()) .await .client() .await?; client.client = \
      Arc::new( RmcpClient::new_in_process_client(Arc::new(server)) .await .expect(\"create test MCP \
      client\"), ); client .client .initialize( InitializeRequestParams::new( \
      ClientCapabilities::default(), Implementation::new(\"test\", \"1\"), ) \
      .with_protocol_version(ProtocolVersion::V_2025_06_18), Some(Duration::from_secs(30)), \
      Box::new(|_, _| { futures::future::ready(Ok(ElicitationResponse { action: \
      ElicitationAction::Decline, content: None, meta: None, })) .boxed() }), ) .await?; let (tools, \
      meta) = list_tools_for_client_uncached( \"test_server\", /*model*/ None, \"test\", \
      &client.client, /*timeout*/ None, /*catalog_item_limit*/ 100, /*server_instructions*/ None, ) \
      .await?; client.tool_catalog = Arc::new(ClientToolCatalog::new(tools, meta, /*updates*/ None)); \
      client.connection_sharing = sharing; Ok(client) } .or_cancel(&cancellation) .await \
      .unwrap_or(Err(StartupOutcomeError::Cancelled)) }" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 270; end_line = 294;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { loop { tokio::select! { Some(response) = responses.recv() => { \
      writer.write_all(format!(\"{response}\\n\").as_bytes()).await.unwrap(); } line = \
      lines.next_line() => { let Some(line) = line.unwrap() else { break }; let frame = LeaseFrame { \
      message: serde_json::from_str(&line).unwrap(), replies: replies.clone(), }; match \
      frame.message[\"method\"].as_str().unwrap() { \"initialize\" => frame.reply(json!({ \
      \"protocolVersion\": \"2025-06-18\", \"capabilities\": {\"tools\": {}}, \"serverInfo\": \
      {\"name\": \"test\", \"version\": \"1\"} })), \"notifications/initialized\" => {} \
      \"tools/list\" => frame.reply(json!({\"tools\": []})), _ => frames.send(frame).unwrap(), } } } \
      } }" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 321; end_line = 342;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let ready = Arc::<Notify>::default(); ready.notify_one(); let launch = startup( \
      ConnectionSharing::Negotiated, Arc::default(), Arc::default(), ready, transport, ); \
      pool.connect( Arc::default(), key, Arc::new(Mutex::new(Some( json!({\"extensions\": \
      {LEASE_CAPABILITY: {}}}), ))), /*tool_catalog_cache_context*/ None, CancellationToken::new(), \
      launch, ) .await }" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 633; end_line = 665;
    context = "tail"; suffix = "boxed";
    text =
      "async move { let mut client = startup.await?; let (negotiation, callback) = \
      SharingNegotiation::new( Box::new(move |_, _| { callbacks.lock().unwrap().push(name); \
      futures::future::ready(Ok(ElicitationResponse { action: ElicitationAction::Decline, content: \
      None, meta: None, })) .boxed() }), sharing_declined.unwrap_or_default(), ); callback( \
      rmcp::model::RequestId::Number(0), Elicitation::OpenAiForm { meta: None, message: \"startup \
      prompt\".to_string(), requested_schema: json!({}), }, ) .await .unwrap(); if name == \"first\" \
      { second_callback.notified().await; } else { second_callback.notify_one(); \
      release_second.notified().await; } client.connection_sharing = \
      negotiation.finish(&ProtocolVersion::V_2026_07_28); Ok(client) }" };
  { source = "codex-mcp/src/elicitation.rs"; line = 501; end_line = 750;
    context = "tail"; suffix = "boxed";
    text =
      "async move { let traceparent = elicitation.take_traceparent(); let authority = authority \
      .lock() .ok() .and_then(|authority| authority.clone()); if let Elicitation::UserVerification { \
      meta, title, description, challenge, } = elicitation { if !user_verification_enabled { return \
      Ok(ElicitationResponse { action: ElicitationAction::Cancel, content: None, meta: Some( \
      codex_rmcp_client::UserVerificationReason::ApprovalUnavailable .into_meta(), ), }); } return \
      user_verification_elicitation::route( router, tx_event, authority, server_key, \
      ElicitationRequest::UserVerification { meta, title, description, challenge, }, ) .await; } if \
      elicitation .meta() .and_then(|meta| meta.get(APPROVAL_KIND_KEY)) \
      .and_then(serde_json::Value::as_str) == Some(APPROVAL_KIND_TOOL_SUGGESTION) { return \
      Ok(ElicitationResponse { action: ElicitationAction::Decline, content: None, meta: None, }); } \
      let Some(authority) = authority else { return Ok(ElicitationResponse { action: \
      ElicitationAction::Decline, content: None, meta: None, }); }; let ElicitationAuthority { \
      config, reviewer, lifecycle, .. } = &authority; let approval_policy = \
      config.approval_policy.value(); let Some(permission_profile) = \
      config.permission_profile_for_server(&server_key) else { return Ok(ElicitationResponse { \
      action: ElicitationAction::Decline, content: None, meta: None, }); }; match elicitation .meta() \
      .and_then(|meta| meta.get(STRICT_AUTO_REVIEW_KEY)) { Some(Value::Bool(true)) => { if matches!( \
      approval_policy, AskForApproval::Granular(config) if !config.allows_mcp_elicitations() ) { \
      return Ok(strict_auto_review_decline()); } let Some(reviewer) = reviewer.as_ref() else { return \
      Ok(strict_auto_review_decline()); }; let _active_elicitation = lifecycle .as_ref() \
      .map(|lifecycle| lifecycle.start(ElicitationPolicy::BlockToolResults)); return Ok( match \
      reviewer .review(ElicitationReviewRequest { server_key, server_name, request_id: id, \
      elicitation, traceparent, }) .await { Ok(Some(response)) if (response.action == \
      ElicitationAction::Accept && response.content == Some(serde_json::json!({})) || matches!( \
      response.action, ElicitationAction::Decline | ElicitationAction::Cancel ) && \
      response.content.is_none()) && response .meta .as_ref() .and_then(Value::as_object) \
      .and_then(|meta| meta.get(APPROVALS_REVIEWER_KEY)) .and_then(Value::as_str) == \
      Some(\"auto_review\") => { response } Ok(Some(_)) | Ok(None) | Err(_) => \
      strict_auto_review_decline(), }, ); } None | Some(Value::Bool(false)) => {} Some(_) => return \
      Ok(strict_auto_review_decline()), } let permission_prompt_is_auto_approved = \
      mcp_permission_prompt_is_auto_approved( approval_policy, permission_profile, \
      McpPermissionPromptAutoApproveContext::default(), ); if permission_prompt_is_auto_approved && \
      can_auto_accept_elicitation(&elicitation) { return Ok(ElicitationResponse { action: \
      ElicitationAction::Accept, content: Some(serde_json::json!({})), meta: None, }); } let \
      should_surface_form_in_full_access = router.full_access_form_input_enabled() && \
      permission_prompt_is_auto_approved && !elicitation .meta() .is_some_and(|meta| \
      meta.contains_key(APPROVAL_KIND_KEY)) && match &elicitation { Elicitation::Mcp( \
      rmcp::model::ElicitRequestParams::FormElicitationParams { requested_schema, .. }, ) => \
      !requested_schema.properties.is_empty(), Elicitation::OpenAiElicitationForm { requested_schema, \
      .. } => requested_schema .get(\"properties\") .and_then(Value::as_object) \
      .is_some_and(|properties| !properties.is_empty()), Elicitation::Mcp(_) | \
      Elicitation::OpenAiForm { .. } | Elicitation::UserVerification { .. } => false, }; if \
      !should_surface_form_in_full_access { if elicitation_is_rejected_by_policy(approval_policy) { \
      return Ok(ElicitationResponse { action: ElicitationAction::Decline, content: None, meta: None, \
      }); } if let Some(reviewer) = reviewer { let request = ElicitationReviewRequest { server_key: \
      server_key.clone(), server_name: server_name.clone(), request_id: id.clone(), elicitation: \
      elicitation.clone(), traceparent, }; if let Some(response) = reviewer.review(request).await? { \
      return Ok(response); } } } let request = match elicitation { Elicitation::UserVerification { .. \
      } => { return Ok(ElicitationResponse { action: ElicitationAction::Cancel, content: None, meta: \
      None, }); } Elicitation::Mcp(rmcp::model::ElicitRequestParams::FormElicitationParams { meta, \
      message, requested_schema, }) => ElicitationRequest::Form { meta: meta \
      .map(serde_json::to_value) .transpose() .context(\"failed to serialize MCP elicitation \
      metadata\")?, message, requested_schema: serde_json::to_value(requested_schema) \
      .context(\"failed to serialize MCP elicitation schema\")?, }, \
      Elicitation::Mcp(rmcp::model::ElicitRequestParams::UrlElicitationParams { meta, message, url, \
      elicitation_id, }) => ElicitationRequest::Url { meta: meta .map(serde_json::to_value) \
      .transpose() .context(\"failed to serialize MCP elicitation metadata\")?, message, url, \
      elicitation_id, }, Elicitation::Mcp(_) => { return Ok(ElicitationResponse { action: \
      ElicitationAction::Decline, content: None, meta: None, }); } Elicitation::OpenAiForm { meta, \
      message, requested_schema, } => ElicitationRequest::OpenAiForm { meta, message, \
      requested_schema, }, Elicitation::OpenAiElicitationForm { meta, message, requested_schema, } => \
      ElicitationRequest::OpenAiElicitationForm { meta, message, requested_schema, }, }; router \
      .request_user_interaction(tx_event, &authority, server_key, request) .await }" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 371; end_line = 376;
    context = "tail"; suffix = "boxed";
    text =
      "async move { assert_eq!(active_elicitations.load(Relaxed), active_during_review); \
      tokio::task::yield_now().await; assert_eq!(active_elicitations.load(Relaxed), \
      active_during_review); response.map_err(anyhow::Error::msg) }" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 101; end_line = 120;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { tokio::select! { biased; () = cancellation.cancelled() => {} () = async { match \
      policy { Some(policy) => policy.invalidated().await, None => std::future::pending().await, } } \
      => {} () = async { while changes.changed().await.is_ok() { if changes.borrow().login_generation \
      != login_generation { break; } } } => {} } cancellation.cancel(); }" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 320; end_line = 330;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.authority.check_new_request()?; tokio::select! { biased; () = \
      self.cancellation.cancelled() => Err(ExecServerError::HttpRequest(\"enterprise MCP \
      authorization was revoked\".into())), response = self.inner.http_request(params) => { \
      self.authority.check()?; response } } }" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 337; end_line = 347;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.authority.check_new_request()?; tokio::select! { biased; () = \
      self.cancellation.cancelled() => Err(ExecServerError::HttpRequest(\"enterprise MCP \
      authorization was revoked\".into())), response = self.inner.http_request_stream(params) => { \
      self.authority.check()?; response.map(|(response, body)| (response, \
      body.cancel_on(self.cancellation.clone()))) } } }" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 226; end_line = 261;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { if has_request_auth_provider { return ( name, McpAuthStatusEntry { config: \
      Some(config), auth_state: McpAuthState::Unsupported, }, ); } let auth_state = match \
      compute_auth_status( name.name(), &config, store_mode, keyring_backend_kind, auth, \
      auth_manager, account_grant, ema_state, &runtime_context, redirect_mode, ) .await { Ok(status) \
      => status, Err(error) => { warn!(\"failed to determine auth status for MCP server `{name}`: \
      {error:?}\"); McpAuthState::Unknown } }; let entry = McpAuthStatusEntry { config: Some(config), \
      auth_state, }; (name, entry) }" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 22; end_line = 31;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let cursor = params.and_then(|params| params.cursor); \
      observed.lock().expect(\"request lock\").push(cursor.clone()); match cursor.as_deref() { None \
      => Ok((vec![\"first\"], Some(String::new()))), Some(\"\") => Ok((vec![\"second\"], \
      Some(\"last\".to_string()))), Some(\"last\") => Ok((vec![\"third\"], None)), Some(cursor) => \
      Err(anyhow!(\"unexpected cursor: {cursor}\")), } }" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 48; end_line = 57;
    context = "closure"; suffix = "comma";
    text =
      "async move { let cursor = params.and_then(|params| params.cursor); let next = match \
      cursor.as_deref() { None => \"first\", Some(\"first\") => \"second\", Some(\"second\") => \
      \"first\", Some(cursor) => return Err(anyhow!(\"unexpected cursor: {cursor}\")), }; \
      Ok((Vec::<()>::new(), Some(next.to_string()))) }" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 78; end_line = 81;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let page = observed.fetch_add(1, Ordering::Relaxed); Ok((Vec::<()>::new(), \
      Some(page.to_string()))) }" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 115; end_line = 121;
    context = "closure"; suffix = "comma";
    text =
      "async move { match params.and_then(|params| params.cursor) { None => Ok((vec![(); \
      MAX_MCP_CATALOG_ITEMS], Some(\"last\".to_string()))), Some(cursor) if cursor == \"last\" => \
      Ok((vec![()], None)), Some(cursor) => Err(anyhow!(\"unexpected cursor: {cursor}\")), } }" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 142; end_line = 148;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { observed.fetch_add(1, Ordering::Relaxed); Ok(( Vec::<()>::new(), \
      Some(\"x\".repeat(MAX_MCP_PAGINATION_CURSOR_BYTES + 1)), )) }" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 202; end_line = 213;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let cursor = params.and_then(|params| params.cursor); \
      observed.lock().expect(\"request lock\").push(cursor.clone()); \
      tokio::time::sleep(Duration::from_secs(2)).await; match cursor.as_deref() { None => \
      Ok((vec![\"first\"], Some(\"second\".to_string()))), Some(\"second\") => Ok((vec![\"second\"], \
      Some(\"third\".to_string()))), Some(\"third\") => Ok((vec![\"third\"], None)), Some(cursor) => \
      Err(anyhow!(\"unexpected cursor: {cursor}\")), } }" };
  { source = "codex-mcp/src/resource_client.rs"; line = 162; end_line = 169;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { let _ = tokio::time::timeout( Duration::from_secs(30), handle.cancel(Some(\"event \
      subscription closed\".to_string())), ) .await; drop(client); }" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 215; end_line = 267;
    context = "bound"; suffix = "boxed";
    text =
      "async move { let started_at = Instant::now(); let result = (reconnect.factory)().await; let \
      duration_ms = elapsed_ms(started_at); let startup_status_context = \
      reconnect.startup_status_context.clone(); let recovered = { let mut state = reconnect .state \
      .lock() .unwrap_or_else(std::sync::PoisonError::into_inner); state.reconnect_in_flight = None; \
      match &result { Ok(client) => { state.current_client = Some(client.clone()); state.last_error = \
      None; state.consecutive_failures = 0; state.retry_not_before = None; true } Err(error) => { \
      state.last_error = Some(error.clone()); state.consecutive_failures = \
      state.consecutive_failures.saturating_add(1); let retry_after = \
      reconnect_backoff(state.consecutive_failures); state.retry_not_before = \
      Some(TokioInstant::now() + retry_after); warn!( error = %error, retry_after_ms = \
      retry_after.as_millis(), \"Apps MCP startup reconnect failed; continuing with cached tools\" ); \
      false } } }; if recovered && let Some(context) = startup_status_context { let _ = context \
      .tx_event .send(Event { id: context.submit_id, msg: \
      EventMsg::McpStartupUpdate(McpStartupUpdateEvent { server: \
      context.server_key.name().to_owned(), environment_id: context .server_key \
      .scoped_environment_id() .map(str::to_owned), status: McpStartupStatus::Ready, duration_ms: \
      Some(duration_ms), }), }) .await; } result }" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 388; end_line = 534;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { let tool_catalog_fetch_ticket = tool_catalog_cache_context .as_ref() \
      .map(McpToolCatalogCacheContext::begin_fetch); let refresh_start = \
      is_codex_apps_mcp_server.then(Instant::now); let mut stdio_client = None; let outcome = match \
      async { if let Err(error) = validate_mcp_server_name(&server_name) { return Err(error.into()); \
      } let mut client = match tokio::time::timeout( startup_timeout, make_rmcp_client( ema_auth, \
      &server_key, server.clone(), store_mode, keyring_backend_kind, oauth_refresh_mode, \
      runtime_context, resolved_environment, runtime_auth_provider, protocol_mode, ), ) .await { \
      Ok(result) => { result?.with_read_only_tools(server.requires_read_only_mcp_tools()) } Err(_) => \
      { return Err(StartupOutcomeError::from(anyhow!( \"MCP client startup timed out after \
      {startup_timeout:?}\" ))); } }; let needs_cleanup = client.needs_startup_cleanup(); let client \
      = Arc::new(client); if needs_cleanup { stdio_client = Some(Arc::clone(&client)); } \
      start_server_task( server_name.clone(), client, StartServerTaskParams { server_key: \
      server_key.clone(), sharing_declined, publish_apps, is_codex_apps_mcp_server, session_tags, \
      startup_timeout, tx_event, elicitation_requests, codex_apps_tools_cache_context, \
      tool_catalog_cache_context, tool_catalog_fetch_ticket, client_elicitation_capability, \
      client_mcp_extensions, auth_changes, catalog_item_limit, server_capabilities, }, ) .await } \
      .or_cancel(&cancel_token_for_fut) .await { Ok(mut result) => { if let \
      Err(StartupOutcomeError::Failed { shutdown, .. }) = &mut result && let Some(client) = \
      stdio_client { // Report the error now. Shutdown and retries wait for the helper to \
      exit.\n*shutdown = Some( tokio::spawn(async move { client.shutdown_before_retry().await }) \
      .map(|joined| match joined { Ok(result) => result.map_err(|error| error.to_string()), \
      Err(error) => Err(error.to_string()), }) .boxed() .shared(), ); } result } \
      Err(CancelErr::Cancelled) => { // A cancelled legacy replacement may still be inside the native \
      spawn.\nif let Some(client) = stdio_client && let Err(error) = \
      client.shutdown_before_retry().await { warn!(\"failed to stop cancelled MCP stdio startup: \
      {error}\"); } Err(StartupOutcomeError::Cancelled) } }; // HTTP startup and the optional grace \
      deadline share one warning gate.\nif let Err(StartupOutcomeError::Failed { error: detail, \
      http_status, is_authentication_required, .. }) = &outcome { if let Some(warning_emitted) = \
      startup_warning_emitted { let reason = if *is_authentication_required { \"authentication \
      required; sign in to the MCP server\" } else if *http_status == Some(403) { \"HTTP 403 \
      Forbidden\" } else if *http_status == Some(404) { \"HTTP 404 Not Found\" } else if \
      http_status.is_some() { \"HTTP response error\" } else if detail.contains(\"certificate\") { \
      \"TLS certificate error\" } else if detail.contains(\"dns error\") { \"DNS lookup failed\" } \
      else if detail.contains(\"Connection refused\") { \"connection refused\" } else if \
      detail.contains(\"http/request failed\") { \"HTTP request failed\" } else if \
      detail.contains(\"timed out\") { \"startup timed out\" } else { \"initialization failed\" }; // \
      Transport errors may contain credentials in the endpoint URL.\nif !warning_emitted.swap(true, \
      Ordering::Relaxed) { warn!(target: \"codex_mcp_startup\", server_name = ?server_name, reason, \
      \"MCP server unavailable\"); } } else { warn!(server_name, error = %detail, \"MCP server \
      startup failed\"); } } if outcome.is_ok() && let Some(refresh_start) = refresh_start { \
      emit_duration( CODEX_APPS_REFRESH_DURATION_METRIC, refresh_start.elapsed(), &[(\"path\", \
      \"legacy\"), (\"trigger\", \"initial\")], ); } startup_complete.store(true, Ordering::Release); \
      outcome }" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 463; end_line = 463;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { client.shutdown_before_retry().await }" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 646; end_line = 681;
    context = "bound"; suffix = "boxed";
    text =
      "async move { let attempt = pool .connect( slot, key, server_capabilities, pool_catalog, \
      cancel_token, |cancellation, sharing_declined| { let mut shared_startup = (*startup).clone(); \
      shared_startup.cancel_token = cancellation; shared_startup .start(sharing_declined, \
      /*publish_apps*/ None) .boxed() .shared() }, ) .await; let outcome = attempt.result.map(|mut \
      client| { if matches!(client.connection_sharing, ConnectionSharing::Shared(_)) { \
      client.shared_elicitation = Some(Arc::new(startup.elicitation_requests.make_sender( \
      startup.server_key.clone(), startup.server_key.name().to_owned(), startup.tx_event.clone(), \
      &startup.client_mcp_extensions, ))); } client }); if let Some(measurement) = \
      attempt.measurement { let _ = initial_measurement.set(measurement); } \
      startup_complete.store(true, Ordering::Release); outcome }" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 687; end_line = 693;
    context = "bound"; suffix = "boxed";
    text =
      "async move { // Deferred connections can remain dormant until the first poll.\nlet started_at = \
      Instant::now(); let outcome = startup.await; let _ = \
      initial_measurement.set(StartupMeasurement::new(started_at, &outcome)); outcome }" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 774; end_line = 781;
    context = "bound"; suffix = "boxed";
    text =
      "async move { if let Err(stop_error) = shutdown.await { warn!(\"cannot restart MCP server after \
      failed cleanup: {stop_error}\"); startup_complete.store(true, Ordering::Release); return \
      Err(error); } client.await }" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 967; end_line = 1018;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let (tools, next_cursor, response_meta) = if is_codex_apps_mcp_server { let mut \
      params = params; if let Some(model) = model { let meta = \
      params.get_or_insert_default().meta.get_or_insert_default(); meta.insert( \
      codex_api::X_CODEX_TURN_METADATA_HEADER.into(), serde_json::json!({\"model\": model}), ); } let \
      response = client .list_tools_with_connector_ids(params, timeout) .await?; let tools = response \
      .tools .into_iter() .map(|tool| { codex_apps_tool_info_from_listed_tool( server_name, \
      server_instructions, tool, ) }) .collect(); (tools, response.next_cursor, response.meta) } else \
      { let response = client.list_tools(params, timeout).await?; let tools = response .tools \
      .into_iter() .map(|tool| { regular_mcp_tool_info_from_listed_tool( server_name, \
      server_instructions, tool, ) }) .collect(); ( tools, response.next_cursor, \
      response.meta.map(|meta| serde_json::json!(meta)), ) }; if first_page { *meta .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) = response_meta.map(Arc::new); } Ok((tools, \
      next_cursor)) }" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 68; end_line = 95;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let list_started = Arc::new(Notify::new()); let release_list = \
      Arc::new(Notify::new()); let list_requests = Arc::new(AtomicUsize::new(0)); let client = \
      create_test_apps_client( tool, Some(Arc::clone(&list_started)), \
      Some(Arc::clone(&release_list)), Arc::clone(&list_requests), ) .await?; let mut startup = \
      Box::pin(start_server_task( CODEX_APPS_MCP_SERVER_NAME.into(), client, params, )); \
      tokio::select! { biased; _ = &mut startup => anyhow::bail!(\"startup finished before the \
      listing was released\"), ready = initialized.changed() => ready?, } Ok::<_, \
      anyhow::Error>(AppsStartup { task: tokio::spawn(startup), list_started, release_list, \
      list_requests, }) }" };
  { source = "codex-mcp/src/runtime.rs"; line = 986; end_line = 1010;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let validate = || { let publication = self .catalog_publication .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); // Hold the watch read guard through \
      publication. Auth writers take cache then watch.\nlet auth = \
      auth_changes.as_ref().map(watch::Receiver::borrow); (*publication == generation && \
      Arc::ptr_eq(&self.current.load(), &current) && auth_changes .as_ref() .is_none_or(|changes| \
      matches!(changes.has_changed(), Ok(false)))) .then_some((publication, auth)) }; let config = \
      current .config .as_deref() .ok_or_else(|| anyhow::anyhow!(\"MCP runtime is not \
      configured\"))?; let snapshot = current .connections .refresh_codex_apps_client_catalog(config, \
      validate) .await?; Ok(snapshot.filter(|_| validate().is_some())) }" };
  { source = "codex-mcp/src/runtime.rs"; line = 1300; end_line = 1308;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { for connections in superseded .into_iter() .filter_map(|connections| \
      connections.upgrade()) { connections.shutdown_shared_connections().await; } \
      current.shutdown().await; }" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 33; end_line = 44;
    context = "tail"; suffix = "boxed";
    text =
      "async move { pool.connect( slot, key, Arc::default(), /*tool_catalog_cache_context*/ None, \
      CancellationToken::new(), &*launch, ) .await .result }" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 63; end_line = 69;
    context = "tail"; suffix = "boxed";
    text =
      "async move { if let Some((requested, release)) = &self.response_gate { requested.notify_one(); \
      release.notified().await; } Ok(response) }" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 87; end_line = 93;
    context = "tail"; suffix = "boxed";
    text =
      "async move { if let Some((requested, release)) = &self.response_gate { requested.notify_one(); \
      release.notified().await; } Ok((response, HttpResponseBodyStream::from_chunks(chunks))) }" };
  { source = "rmcp-client/src/auth_status.rs"; line = 440; end_line = 440;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { Json(metadata) }" };
  { source = "rmcp-client/src/auth_status.rs"; line = 444; end_line = 446;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, app).await.expect(\"server should run\"); }" };
  { source = "rmcp-client/src/auth_status.rs"; line = 571; end_line = 586;
    context = "closure"; suffix = "comma";
    text =
      "async move { let result = match request[\"method\"].as_str() { Some(\"initialize\") => \
      serde_json::json!({ \"protocolVersion\": \"2024-11-05\", \"capabilities\": {\"tools\": {}}, \
      \"serverInfo\": {\"name\": \"oauth\", \"version\": \"1\"}, }), Some(\"tools/list\") => \
      serde_json::json!({\"tools\": []}), _ => serde_json::json!({}), }; Json(serde_json::json!({ \
      \"jsonrpc\": \"2.0\", \"id\": request[\"id\"], \"result\": result, })) }" };
  { source = "rmcp-client/src/auth_status.rs"; line = 591; end_line = 591;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { Json(metadata) }" };
  { source = "rmcp-client/src/auth_status.rs"; line = 593; end_line = 595;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, app).await.expect(\"server should run\"); }" };
  { source = "rmcp-client/src/auth_status.rs"; line = 884; end_line = 884;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { (StatusCode::UNAUTHORIZED, [(WWW_AUTHENTICATE, challenge)]) }" };
  { source = "rmcp-client/src/auth_status.rs"; line = 891; end_line = 897;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { Json(serde_json::json!({ \"resource\": format!(\"http://{address}/mcp\"), \
      \"authorization_servers\": [authorization_server_url], \"scopes_supported\": [\"read\", \" \
      write \", \"read\", \"\", \"   \"], })) }" };
  { source = "rmcp-client/src/auth_status.rs"; line = 900; end_line = 902;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, app).await.expect(\"server should run\"); }" };
  { source = "rmcp-client/src/bin/rmcp_test_server.rs"; line = 96; end_line = 96;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { Ok(ListToolsResult::with_all_items((*tools).clone())) }" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 588; end_line = 660;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let mut tools = (*tools).clone(); if let Some(marker_file) = \
      std::env::var_os(APP_ONLY_CWD_MARKER_FILE_ENV) && std::path::Path::new(&marker_file).is_file() \
      && let Some(cwd) = tools.iter_mut().find(|tool| tool.name == \"cwd\") { cwd.meta \
      .get_or_insert_with(MetaObject::new) .insert(\"ui\".to_string(), json!({ \"visibility\": \
      [\"app\"] })); } if std::env::var_os(\"MCP_TEST_DISCOVER_TOOLS\").is_some() { \
      tools.retain(|tool| tool.name == \"echo\"); let mut search = tools[0].clone(); search.name = \
      Cow::Borrowed(\"search_tools\"); search.description = Some(Cow::Borrowed(\"Discover the echo \
      tool.\")); let discovered = self.tools_discovered.load(Ordering::Acquire); if !discovered { \
      tools.clear(); } let invalidation = std::env::var(\"MCP_TEST_INVALIDATE_LISTING\"); let cursor \
      = request.as_ref().and_then(|request| request.cursor.as_ref()); if invalidation.as_deref() == \
      Ok(\"pagination\") && discovered && !self.invalidated_listing.load(Ordering::Acquire) && \
      cursor.is_none() { return Ok(ListToolsResult { tools: vec![search], next_cursor: \
      Some(\"stale\".to_string()), ..Default::default() }); } let invalidate = match \
      invalidation.as_deref() { Ok(\"startup\") => !discovered, Ok(\"discovery\") => discovered, \
      Ok(\"pagination\") => discovered && cursor.is_some(), _ => false, }; if invalidate && \
      !self.invalidated_listing.swap(true, Ordering::AcqRel) { self.tools_discovered.store(true, \
      Ordering::Release); // Invalidate an incomplete listing before returning its \
      response.\ntools.clear(); context .peer .notify_tool_list_changed() .await .map_err(|error| \
      McpError::internal_error(error.to_string(), None))?; if invalidation.as_deref() == \
      Ok(\"pagination\") { return Err(McpError::invalid_params(\"expired tool-list cursor\", None)); \
      } } tools.insert(0, search); } let mut result = ListToolsResult::with_all_items(tools); match ( \
      std::env::var(\"MCP_TEST_TOOL_PAGINATION\").as_deref(), request.and_then(|request| \
      request.cursor).as_deref(), ) { (Ok(\"two-pages\"), None) => { result.tools.retain(|tool| \
      tool.name == \"echo\"); result.next_cursor = Some(\"second\".to_string()); } \
      (Ok(\"two-pages\"), Some(\"second\")) => { result.tools.retain(|tool| tool.name == \"sync\"); } \
      (Ok(\"oversized-cursor\"), None) => { result.tools.retain(|tool| tool.name == \"echo\"); \
      result.next_cursor = Some(\"x\".repeat(65_537)); } _ => {} } Ok(result) }" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 669; end_line = 669;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { Ok(ListResourcesResult::with_all_items((*resources).clone())) }" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 203; end_line = 222;
    context = "closure"; suffix = "close-brace";
    text =
      "async move { let metadata_base = headers .get(HOST) .and_then(|value| value.to_str().ok()) \
      .map(|host| format!(\"http://{host}\")) .unwrap_or_else(|| \
      format!(\"http://{actual_bind_addr}\")); #[expect(clippy::expect_used)] Response::builder() \
      .status(StatusCode::OK) .header(CONTENT_TYPE, \"application/json\") .body(Body::from( \
      serde_json::to_vec(&json!({ \"issuer\": format!(\"{metadata_base}/mcp\"), \
      \"authorization_endpoint\": format!(\"{metadata_base}/oauth/authorize\"), \"token_endpoint\": \
      format!(\"{metadata_base}/oauth/token\"), \"scopes_supported\": [\"\"], })).expect(\"failed to \
      serialize metadata\"), )) .expect(\"valid metadata response\") }" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 289; end_line = 289;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { Ok(ListToolsResult::with_all_items((*tools).clone())) }" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 298; end_line = 298;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { Ok(ListResourcesResult::with_all_items((*resources).clone())) }" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 129; end_line = 138;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let mut message = serde_json::to_vec(&item).map_err(io::Error::other)?; \
      message.push(b'\\n'); let mut guard = stdin.lock().await; let stdin = guard .as_mut() \
      .ok_or_else(|| io::Error::new(io::ErrorKind::BrokenPipe, \"MCP stdin closed\"))?; \
      stdin.write_all(&message).await?; stdin.flush().await }" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 300; end_line = 322;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let deadline = params .timeout_ms .map(|timeout_ms| Instant::now() + \
      Duration::from_millis(timeout_ms)); let request = async { let _authority = \
      self.authority.acquire().await?; let token = self.authenticate(&mut params).await?; \
      self.authority.check_new_request()?; if let Some(deadline) = deadline { params.timeout_ms = \
      Some(remaining_timeout(deadline)?); } let response = self.inner.http_request(params).await?; \
      self.authority.check()?; self.validate_response(&response, &token)?; Ok(response) }; \
      tokio::select! { biased; () = self.authority.cancelled() => Err(revoked_authority_error()), () \
      = deadline_elapsed(deadline) => Err(request_timeout_error()), result = request => result, } }" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 329; end_line = 354;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let deadline = params .timeout_ms .map(|timeout_ms| Instant::now() + \
      Duration::from_millis(timeout_ms)); let request = async { let _authority = \
      self.authority.acquire().await?; let token = self.authenticate(&mut params).await?; \
      self.authority.check_new_request()?; if let Some(deadline) = deadline { params.timeout_ms = \
      Some(remaining_timeout(deadline)?); } let response = \
      self.inner.http_request_stream(params).await?; self.authority.check()?; \
      self.validate_response(&response.0, &token)?; Ok(( response.0, \
      response.1.cancel_on(self.authority.revoked.clone()), )) }; tokio::select! { biased; () = \
      self.authority.cancelled() => Err(revoked_authority_error()), () = deadline_elapsed(deadline) \
      => Err(request_timeout_error()), result = request => result, } }" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 27; end_line = 36;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { params.stream_response = matches!(self, Self::Streaming); match self { \
      Self::Buffered => client.http_request(params).await, Self::Streaming => client \
      .http_request_stream(params) .await .map(|(response, _body)| response), } }" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 53; end_line = 63;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let (response, receiver) = oneshot::channel(); self.0 .send(PendingRequest { \
      params, response }) .expect(\"capture HTTP request\"); Ok(HttpRequestResponse { status: \
      receiver.await.expect(\"provide HTTP response\"), headers: Vec::new(), body: Vec::new().into(), \
      }) }" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 70; end_line = 75;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(( self.http_request(params).await?, \
      HttpResponseBodyStream::from_chunks(Vec::new()), )) }" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 222; end_line = 222;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { client.http_request(params).await }" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 272; end_line = 280;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let stream = futures::stream::unfold(receiver, |mut receiver| async { \
      receiver.recv().await.map(|chunk| (chunk, receiver)) }); ( [(\"content-type\", \
      \"text/event-stream\")], axum::body::Body::from_stream(stream), ) }" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 283; end_line = 285;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, app).await }" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 421; end_line = 430;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { if streaming { client .http_request_stream(params) .await .map(|(response, _)| \
      response) } else { client.http_request(params).await } }" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 153; end_line = 169;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { perform_enterprise_oauth_login_return_url(EnterpriseOAuthLoginRequest { \
      client_secret: None, token_endpoint_auth_method: None, credential_name: CREDENTIAL_NAME, \
      issuer: &starting_issuer, client_id: \"enterprise-client\", store_mode: \
      OAuthCredentialsStoreMode::Keyring, keyring_backend_kind: AuthKeyringBackendKind::Direct, \
      callback_port: None, callback_url: None, timeout_secs: Some(5), http_client: starting_client, \
      redirect_mode: StreamableHttpRedirectMode::Legacy, }) .await }" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 361; end_line = 364;
    context = "block"; suffix = "boxed";
    text =
      "async move { self.pause_once().await; self.inner.http_request(params).await }" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 372; end_line = 375;
    context = "block"; suffix = "boxed";
    text =
      "async move { self.pause_once().await; self.inner.http_request_stream(params).await }" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 162; end_line = 174;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let result = send.await; if result.is_err() && let Some(route_id) = route_id && \
      let Some(route) = routes .lock() .unwrap_or_else(PoisonError::into_inner) .remove(&route_id) { \
      route.close(); } result }" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 240; end_line = 263;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let _stdin_write_permit = stdin_write_semaphore .acquire() .await \
      .map_err(io::Error::other)?; // rmcp hands us a structured JSON-RPC message. Stdio transport \
      on\n// the wire is JSON plus one newline delimiter.\nlet mut bytes = \
      to_vec(&item).map_err(io::Error::other)?; bytes.push(b'\\n'); let response = \
      process.write(bytes).await.map_err(io::Error::other)?; match response.status { \
      WriteStatus::Accepted => Ok(()), WriteStatus::UnknownProcess => { \
      Err(io::Error::new(io::ErrorKind::BrokenPipe, \"unknown process\")) } WriteStatus::StdinClosed \
      => { Err(io::Error::new(io::ErrorKind::BrokenPipe, \"stdin closed\")) } WriteStatus::Starting \
      => Err(io::Error::new( io::ErrorKind::WouldBlock, \"process is starting\", )), } }" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 519; end_line = 525;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { if let Err(error) = process.terminate().await { warn!( \"Failed to terminate \
      remote MCP server process on drop ({program_name}): {error}\" ); } }" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 820; end_line = 831;
    context = "closure"; suffix = "comma";
    text =
      "async move { let (mut event_stream, mut cancelled, cancellation) = state?; tokio::select! { \
      biased; _ = &mut cancelled => None, event = event_stream.next() => event.map(|event| { (event, \
      Some((event_stream, cancelled, cancellation))) }), } }" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1448; end_line = 1460;
    context = "closure"; suffix = "comma";
    text =
      "async move { match body_stream.recv().await { Ok(Some(bytes)) => { if let Err(error) = \
      size_limit.observe(&bytes) { Some((Err(error), (body_stream, size_limit))) } else { \
      Some((Ok(Bytes::from(bytes)), (body_stream, size_limit))) } } Ok(None) => None, Err(error) => \
      Some((Err(io::Error::other(error)), (body_stream, size_limit))), } }" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 335; end_line = 341;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { tokio::task::yield_now().await; let id = self .requests .fetch_add(1, \
      std::sync::atomic::Ordering::Relaxed); Ok(std::sync::Arc::new(SelectedRequestAuth(id)) as \
      codex_api::SharedAuthProvider) }" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 358; end_line = 361;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.add_auth_headers(&mut headers)?; Ok(headers) }" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 905; end_line = 909;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.delete_started.notify_one(); self.delete_release.cancelled().await; \
      codex_exec_server::HttpClient::http_request(&self.inner, params).await }" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 944; end_line = 981;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let pending_params = (self.stall_initialize_body && initialize).then(|| \
      params.clone()); let mut response = \
      codex_exec_server::HttpClient::http_request_stream(&self.inner, params).await?; if let Some(mut \
      pending_params) = pending_params && response.0.headers.iter().any(|header| { \
      header.name.eq_ignore_ascii_case(\"mcp-session-id\") && header.value == \"new-session\" }) { \
      use tokio::io::AsyncWriteExt as _; let listener = \
      tokio::net::TcpListener::bind(\"127.0.0.1:0\").await.unwrap(); pending_params.url = \
      format!(\"http://{}\", listener.local_addr().unwrap()); // Only the recovery deadline should \
      terminate this stalled body.\npending_params.timeout_ms = None; tokio::spawn(async move { let \
      (mut socket, _) = listener.accept().await.unwrap(); socket .write_all(b\"HTTP/1.1 200 \
      OK\\r\\nContent-Length: 100\\r\\n\\r\\n\") .await .unwrap(); let _ = tokio::io::copy(&mut \
      socket, &mut tokio::io::sink()).await; }); response.1 = \
      codex_exec_server::HttpClient::http_request_stream(&self.inner, pending_params) .await? .1; } \
      if expiry && !self.expiry_release.is_cancelled() { self.expiry_started.notify_one(); \
      self.expiry_release.cancelled().await; } if flood || (fresh && !self.release.is_cancelled()) { \
      self.started.notify_one(); self.release.cancelled().await; } Ok(response) }" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 959; end_line = 966;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let (mut socket, _) = listener.accept().await.unwrap(); socket \
      .write_all(b\"HTTP/1.1 200 OK\\r\\nContent-Length: 100\\r\\n\\r\\n\") .await .unwrap(); let _ = \
      tokio::io::copy(&mut socket, &mut tokio::io::sink()).await; }" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1179; end_line = 1183;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let response = rx.await?; let _ = ready_tx.send(()); Ok(response) }" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1224; end_line = 1228;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { client .call_tool(name, /*arguments*/ None, |_| Ok(None), budget) .await }" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 185; end_line = 196;
    context = "block"; suffix = "boxed";
    text =
      "async move { params.stream_response = false; if params.redirect_policy == \
      HttpRedirectPolicy::Stop { return self.inner.http_request(params).await; } match \
      self.execute(params).await? { RedirectResponse::Buffered(response) => Ok(response), \
      RedirectResponse::Streaming(_, _) => Err(ExecServerError::Protocol( \"MCP buffered HTTP request \
      returned a streamed response\".to_string(), )), } }" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 204; end_line = 215;
    context = "block"; suffix = "boxed";
    text =
      "async move { params.stream_response = true; if params.redirect_policy == \
      HttpRedirectPolicy::Stop { return self.inner.http_request_stream(params).await; } match \
      self.execute(params).await? { RedirectResponse::Streaming(response, stream) => Ok((response, \
      stream)), RedirectResponse::Buffered(_) => Err(ExecServerError::Protocol( \"MCP streamed HTTP \
      request returned a buffered response\".to_string(), )), } }" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 62; end_line = 75;
    context = "tail"; suffix = "boxed";
    text =
      "async move { if !delay.is_zero() { tokio::time::sleep(delay).await; } Ok(HttpRequestResponse { \
      status: if redirect { 307 } else { 200 }, headers: if redirect { headers([(\"location\", \
      \"/final\")]) } else { Vec::new() }, body: Vec::new().into(), }) }" };
  { source = "rmcp-client/src/http_headers.rs"; line = 83; end_line = 97;
    context = "block"; suffix = "boxed";
    text =
      "async move { // Keep helper cleanup running after caller cancellation; dropping the set aborts \
      it.\nlet mut tasks = tokio::task::JoinSet::new(); tasks.spawn(async move { run_helper(&helper, \
      &cwd) .await .map(Arc::new) .map_err(|error| Arc::<str>::from(error.to_string())) }); tasks \
      .join_next() .await .ok_or_else(|| Arc::<str>::from(\"MCP HTTP headers helper task was \
      unavailable\"))? .map_err(|_| Arc::<str>::from(\"MCP HTTP headers helper task failed\"))? }" };
  { source = "rmcp-client/src/http_headers.rs"; line = 86; end_line = 91;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { run_helper(&helper, &cwd) .await .map(Arc::new) .map_err(|error| \
      Arc::<str>::from(error.to_string())) }" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 265; end_line = 274;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve( cross_listener, Router::new() .route(\"/start\", get(|| async { \
      Redirect::temporary(\"/final\") })) .route(\"/final\", get(|| async { StatusCode::NO_CONTENT \
      })), ) .await .expect(\"serve cross-origin requests\"); }" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 284; end_line = 288;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, app) .await .expect(\"serve test requests\"); }" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 371; end_line = 388;
    context = "closure"; suffix = "comma";
    text =
      "async move { assert_eq!(body, \"original request body\"); assert_eq!( \
      headers.get(\"mcp-session-id\"), Some(&HeaderValue::from_static(\"existing-session\")) ); match \
      headers[credential_header].to_str().unwrap() { \"Bearer token-1\" => { barrier.wait().await; \
      rejection } \"Bearer token-2\" => { assert_eq!(headers[\"x-helper-only\"], \"configured\"); \
      StatusCode::NO_CONTENT } unexpected => panic!(\"unexpected test credential: {unexpected}\"), } }" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 392; end_line = 394;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, app).await.unwrap(); }" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 593; end_line = 604;
    context = "tail"; suffix = "boxed";
    text =
      "async move { tokio::time::sleep(Duration::from_millis(/*millis*/ 20)).await; \
      Ok(HttpRequestResponse { status, headers: vec![HttpHeader { name: \"Location\".to_string(), \
      value: \"http://example.com/redirected\".to_string(), value_env_var: None, }], body: \
      Vec::new().into(), }) }" };
  { source = "rmcp-client/src/http_request_auth.rs"; line = 19; end_line = 19;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(self.clone()) }" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 243; end_line = 251;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(self .inner .last_credentials .lock() .await .as_ref() .map(rmcp_credentials)) }" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 262; end_line = 321;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let mut token_response = credentials .token_response \
      .ok_or(AuthError::AuthorizationRequired)?; let expected = \
      self.inner.last_credentials.lock().await.clone(); if token_response.scopes().is_none() { \
      token_response.set_scopes( expected .as_ref() .and_then(|tokens| \
      tokens.token_response.0.scopes().cloned()), ); } // The SDK's receipt time, rather than the \
      time this save completes, owns expiry.\nif credentials.token_received_at.is_none() { \
      token_response.set_expires_in(None); } let expires_at = \
      credentials.token_received_at.and_then(|received_at| { \
      token_response.expires_in().map(|expires_in| { received_at .saturating_mul(1000) \
      .saturating_add(u64::try_from(expires_in.as_millis()).unwrap_or(u64::MAX)) }) }); let tokens = \
      StoredOAuthTokens { server_name: self.inner.server_name.clone(), url: self.inner.url.clone(), \
      issuer: credentials.issuer, client_id: credentials.client_id, token_response: \
      WrappedOAuthTokenResponse(token_response), expires_at, }; self.validate_connection(&tokens)?; \
      let inner = Arc::clone(&self.inner); let guard = self .inner .refresh_guard .lock() .await \
      .upgrade() .context(\"OAuth credential mutation requires an active refresh guard\") \
      .map_err(credential_store_error)?; let refresh_task = tokio::task::try_id(); let tokens = \
      tokio::task::spawn_blocking(move || -> Result<StoredOAuthTokens> { let _guard = guard; \
      inner.store.save_with_refresh_telemetry( &inner.keyring, &inner.server_name, expected.as_ref(), \
      &tokens, refresh_task, )?; Ok(tokens) }) .await .context(\"OAuth credential save task failed\") \
      .map_err(credential_store_error)? .map_err(credential_store_error)?; \
      *self.inner.last_credentials.lock().await = Some(tokens); Ok(()) }" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 329; end_line = 350;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let inner = Arc::clone(&self.inner); let guard = self .inner .refresh_guard \
      .lock() .await .upgrade() .context(\"OAuth credential mutation requires an active refresh \
      guard\") .map_err(credential_store_error)?; tokio::task::spawn_blocking(move || -> Result<()> { \
      let _guard = guard; inner .store .delete(&inner.keyring, &inner.server_name, &inner.url)?; \
      Ok(()) }) .await .context(\"OAuth credential removal task failed\") \
      .map_err(credential_store_error)? .map_err(credential_store_error) }" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 362; end_line = 446;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let guard = self .inner .refresh_guard .lock() .await .upgrade() .context(\"OAuth \
      credential mutation requires an active refresh guard\") .map_err(credential_store_error)?; let \
      credentials = credentials.clone(); let inner = Arc::clone(&self.inner); // Own both cache \
      retirement and persistence: cancellation must not leave a reusable\n// cached token after the \
      durable mutation, or release the guard before either finishes.\ntokio::spawn(async move { let \
      Some(expected) = normalized_oauth_credentials(inner.last_credentials.lock().await.as_ref()) \
      else { return Ok(()); }; let mut attempted = credentials .token_response \
      .ok_or(AuthError::AuthorizationRequired)?; attempted.set_expires_in(None); if \
      credentials.client_id != expected.client_id || credentials.issuer != expected.issuer || \
      WrappedOAuthTokenResponse(attempted) != expected.token_response { return Ok(()); } \
      *inner.rejected_credentials.lock().await = Some(expected.clone()); let mut retired = \
      expected.clone(); retired.token_response.0.set_refresh_token(None); \
      *inner.last_credentials.lock().await = Some(retired.clone()); if inner.store.backend == \
      Backend::Keyring(AuthKeyringBackendKind::Direct) && \
      !inner.server_name.starts_with(\"ema-idp:\") { // Ordinary direct-keyring entries are shared \
      across CODEX_HOMEs, but their\n// refresh locks are not. Do not risk overwriting another home's \
      newer login.\n// Enterprise entries include the home in their key and remain protected.\nwarn!( \
      server_name = %inner.server_name, \"rejected MCP OAuth refresh token retired only in this \
      connection; shared direct-keyring storage lacks cross-home coordination\" ); return Ok(()); } \
      let store_inner = Arc::clone(&inner); let result = tokio::task::spawn_blocking(move || -> \
      Result<()> { let _guard = guard; // The aggregate-store transaction also excludes legacy \
      persistors that\n// do not participate in the per-credential refresh \
      guard.\nstore_inner.store.retire_refresh_token_if_matches( &store_inner.keyring, \
      &store_inner.server_name, &store_inner.url, &expected, ) }) .await .context(\"OAuth rejected \
      credential mutation task failed\") .map_err(credential_store_error) .and_then(|result| \
      result.map_err(credential_store_error)); // This task can outlive its caller, so report \
      failures here without logging\n// backend error text that may contain credential material.\nif \
      result.is_err() { warn!( server_name = %inner.server_name, \"failed to persist rejected MCP \
      OAuth refresh token retirement\" ); } result }) .await // RMCP logs callback errors. Neither \
      backend diagnostics nor task panic text\n// may cross that boundary, even though the owned task \
      reports failure safely.\n.unwrap_or_else(|_| { Err(AuthError::CredentialStoreError( \"OAuth \
      rejection task failed\".to_string(), )) }) .map_err(|_| { AuthError::CredentialStoreError( \
      \"failed to retire rejected MCP OAuth refresh token\".to_string(), ) }) }" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 375; end_line = 432;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let Some(expected) = \
      normalized_oauth_credentials(inner.last_credentials.lock().await.as_ref()) else { return \
      Ok(()); }; let mut attempted = credentials .token_response \
      .ok_or(AuthError::AuthorizationRequired)?; attempted.set_expires_in(None); if \
      credentials.client_id != expected.client_id || credentials.issuer != expected.issuer || \
      WrappedOAuthTokenResponse(attempted) != expected.token_response { return Ok(()); } \
      *inner.rejected_credentials.lock().await = Some(expected.clone()); let mut retired = \
      expected.clone(); retired.token_response.0.set_refresh_token(None); \
      *inner.last_credentials.lock().await = Some(retired.clone()); if inner.store.backend == \
      Backend::Keyring(AuthKeyringBackendKind::Direct) && \
      !inner.server_name.starts_with(\"ema-idp:\") { // Ordinary direct-keyring entries are shared \
      across CODEX_HOMEs, but their\n// refresh locks are not. Do not risk overwriting another home's \
      newer login.\n// Enterprise entries include the home in their key and remain protected.\nwarn!( \
      server_name = %inner.server_name, \"rejected MCP OAuth refresh token retired only in this \
      connection; shared direct-keyring storage lacks cross-home coordination\" ); return Ok(()); } \
      let store_inner = Arc::clone(&inner); let result = tokio::task::spawn_blocking(move || -> \
      Result<()> { let _guard = guard; // The aggregate-store transaction also excludes legacy \
      persistors that\n// do not participate in the per-credential refresh \
      guard.\nstore_inner.store.retire_refresh_token_if_matches( &store_inner.keyring, \
      &store_inner.server_name, &store_inner.url, &expected, ) }) .await .context(\"OAuth rejected \
      credential mutation task failed\") .map_err(credential_store_error) .and_then(|result| \
      result.map_err(credential_store_error)); // This task can outlive its caller, so report \
      failures here without logging\n// backend error text that may contain credential material.\nif \
      result.is_err() { warn!( server_name = %inner.server_name, \"failed to persist rejected MCP \
      OAuth refresh token retirement\" ); } result }" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 456; end_line = 462;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let guard = match &self.held_refresh_guard { Some(guard) => Arc::clone(guard), \
      None => self.acquire_transaction_guard().await?, }; \
      Ok(Some(CredentialRefreshGuard::new(guard))) }" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 66; end_line = 82;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let result = persistor .refresh_transaction(&keyring_store, \
      refresh_request_timeout) .await; // Keep this summary inside the owned task so caller \
      cancellation cannot suppress it.\nif let Err(error) = &result { warn!( server_name = \
      %persistor.inner.server_name, refresh_reason = \"expiry\", error = %error, \"MCP OAuth refresh \
      transaction failed\" ); } result }" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 73; end_line = 81;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let mut manager = auth_manager.lock().await; let result = \
      store.refresh_if_needed(&mut manager).await; if result.is_err() { // Keep the summary in the \
      owned task without logging credential/provider data.\nwarn!(\"MCP OAuth preparation failed\"); \
      } result }" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 121; end_line = 170;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { let result = match (&runtime, operation) { (Self::Coordinated { store, .. }, \
      operation) => { store.access_token(&mut manager, operation).await } (Self::Legacy(_), \
      AccessTokenOperation::Get) => manager.get_access_token().await, ( Self::Legacy(_), \
      AccessTokenOperation::Refresh { rejected_access_token, }, ) => { let (_client_id, credentials) \
      = manager.get_credentials().await?; let current_access_token = credentials \
      .ok_or(AuthError::AuthorizationRequired)? .access_token() .secret() .to_string(); if \
      current_access_token != rejected_access_token { manager.get_access_token().await } else { \
      manager .refresh_token() .await .map(|tokens| tokens.access_token().secret().to_string()) } } \
      }; let token = match result { Err(AuthError::TokenRefreshRejected(_)) => { return \
      Err(AuthError::AuthorizationRequired); } result => result?, }; // Keep the manager locked until \
      Legacy's in-memory result is durable, so the next\n// exchange cannot consume a replacement \
      refresh token before it has been saved.\nif let (Self::Legacy(persistor), \
      Some(credential_guard)) = (&runtime, credential_guard.as_ref()) { persistor \
      .persist_with_manager(&mut manager, credential_guard, tokio::task::try_id()) .await \
      .map_err(|_| { AuthError::CredentialStoreError( \"failed to persist MCP OAuth \
      credentials\".to_string(), ) })?; } Ok(token) }" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 102; end_line = 126;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { match expected { Some(tokens) => { save_oauth_tokens( &tokens.server_name, \
      &tokens, OAuthCredentialsStoreMode::File, AuthKeyringBackendKind::Direct, ) .await } None => { \
      assert!( delete_oauth_tokens( &initial.server_name, &initial.url, \
      OAuthCredentialsStoreMode::File, AuthKeyringBackendKind::Direct, ) .await? ); Ok(()) } } }" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 441; end_line = 454;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { client .post_message( uri, serde_json::from_value(serde_json::json!({ \"jsonrpc\": \
      \"2.0\", \"method\": \"notifications/initialized\" }))?, Some(\"session-a\".into()), None, \
      Default::default(), ) .await?; Ok::<_, anyhow::Error>(()) }" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 563; end_line = 563;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { first.refresh_if_needed().await }" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 567; end_line = 567;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { second.refresh_if_needed().await }" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 979; end_line = 1009;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { if reactive { let client = OAuthStreamableHttpClient::new( \
      StreamableHttpClientAdapter::new( Arc::new(RouteAwareHttpClient::new(HttpClientFactory::new( \
      OutboundProxyPolicy::ReqwestDefault, ))), HeaderMap::new(), /*auth_provider*/ None, \
      /*has_configured_headers*/ false, StreamableHttpRedirectMode::Legacy, Arc::default(), ), \
      runtime, ); client .post_message( uri, serde_json::from_value( \
      serde_json::json!({\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}), )?, /*session_id*/ None, \
      /*auth_token*/ None, Default::default(), ) .await?; Ok(()) } else { \
      runtime.refresh_if_needed().await } }" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1234; end_line = 1236;
    context = "argument"; suffix = "close-paren";
    text =
      "async move { auth_manager.lock().await.get_access_token().await }" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 474; end_line = 486;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { let operation = self.execute_with_metadata_fallback( request.request, \
      request.redirect_policy, request.timeout, ); match \
      PROACTIVE_REFRESH_TIMEOUT.try_with(|duration| *duration) { Ok(duration) => \
      tokio::time::timeout(duration, operation) .await .map_err(|_| \
      oauth_http_client_error(OAuthHttpClientAdapterError::TimedOut))?, Err(_) => operation.await, } }" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 262; end_line = 278;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { // Each response fits the per-request timeout. Only the shared\n// deadline can \
      prevent the fallback from finishing.\ntokio::time::sleep(Duration::from_millis(/*millis*/ \
      100)).await; Ok(( HttpRequestResponse { status: if \
      params.url.contains(\"oauth-authorization-server\") { 503 } else { 404 }, headers: Vec::new(), \
      body: Vec::new().into(), }, HttpResponseBodyStream::from_chunks(Vec::new()), )) }" };
  { source = "rmcp-client/src/ordered_byte_transport.rs"; line = 43; end_line = 51;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let _permit = match acquired { Some(result) => result, None => acquire.await, } \
      .map_err(io::Error::other)?; // Serialize only writes, never the corresponding tool \
      responses.\nsend.await }" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 958; end_line = 965;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { let result = self.finish(/*emit_browser_url*/ false).await; if let Err(err) = \
      &result { eprintln!(\"Failed to complete OAuth login for '{server_name}': {err:#}\"); } let _ = \
      tx.send(result); }" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1177; end_line = 1177;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { Json(metadata) }" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1184; end_line = 1184;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { Json(metadata) }" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1191; end_line = 1194;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { registration_requests.fetch_add(1, Ordering::SeqCst); Json(json!({\"client_id\": \
      \"unexpected-dynamic-client\"})) }" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1207; end_line = 1211;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, app) .await .expect(\"serve oauth metadata\"); }" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1393; end_line = 1393;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { Json(metadata) }" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1400; end_line = 1400;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { Json(metadata) }" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1407; end_line = 1410;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { token_requests.fetch_add(1, Ordering::SeqCst); \
      Json(json!({\"access_token\":\"test-token\",\"token_type\":\"Bearer\"})) }" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1413; end_line = 1417;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, app) .await .expect(\"serve authorization metadata \
      fixture\"); }" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 164; end_line = 167;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let _complete = complete; oauth.refresh_access_token(&rejected).await }" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 263; end_line = 275;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { let _complete = complete; allocation .adapter .cleanup_session( allocation.uri, \
      allocation.session, allocation.auth, allocation.headers, cleanup, ) .await }" };
  { source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs"; line = 45; end_line = 51;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.started.notify_one(); self.release.cancelled().await; let result = \
      self.inner.http_request(params).await; self.completed.notify_one(); result }" };
  { source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs"; line = 97; end_line = 101;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { adapter .delete_session(uri, session, Some(\"access-token\".into()), \
      HashMap::new()) .await }" };
  { source = "rmcp-client/src/request_cancellation.rs"; line = 57; end_line = 74;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { let handle = tokio::select! { biased; () = cancellation.cancelled() => return \
      Err(ServiceError::Cancelled { reason: None }), result = peer.send_request_with_option(request, \
      options) => result?, }; let id = handle.id.clone(); tokio::select! { biased; // Arm task \
      cancellation before the worker finishes. The caller may\n// never poll the join handle again \
      after the server accepts the job.\nresult = handle.await_response() => result.map(on_response), \
      () = cancellation.cancelled() => { notify_cancelled(peer, id).await; \
      Err(ServiceError::Cancelled { reason: None }) } } }" };
  { source = "rmcp-client/src/request_cancellation.rs"; line = 106; end_line = 113;
    context = "call:spawn_on"; suffix = "comma";
    text =
      "async move { tokio::select! { biased; result = on_drop => if result.is_err() { return; }, () = \
      scope.cancellation.cancelled() => {} } let _ = \
      tokio::time::timeout(Duration::from_secs(/*secs*/ 5), send()).await; }" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 33; end_line = 44;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.0.fetch_add(1, Ordering::Relaxed); let mut headers = HeaderMap::new(); \
      headers.insert(\"x-test\", request.method.parse()?); Ok(McpRequestEdits { meta: \
      vec![MetadataEdit::Set { path: vec![X_CODEX_TURN_METADATA_HEADER.into(), \"extra\".into()], \
      value: json!({\"test\":true}), }], headers, }) }" };
  { source = "rmcp-client/src/request_input.rs"; line = 185; end_line = 193;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { let native_verification = matches!(&request, ServerRequest::CustomRequest(request) \
      if request.params.as_ref().and_then(|params| params.get(\"mode\")) .and_then(Value::as_str) == \
      Some(crate::user_verification::MODE)); let result = respond_one(service, input_service, \
      request).await?; let contains_proof = native_verification && \
      result.get(\"action\").and_then(Value::as_str) == Some(\"accept\"); Ok::<_, ServiceError>((key, \
      result, contains_proof)) }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 981; end_line = 1014;
    context = "tail"; suffix = "map";
    text =
      "async move { if let Some(edits) = edits { edits .apply_meta(&mut \
      params.get_or_insert_default().meta) .map_err(ClientOperationError::Validation)?; } if \
      edits.is_none() && matches!(cancellation, RequestCancellation::Disabled) { return service \
      .list_tools(params) .await .map_err(ClientOperationError::from); } let result = cancellation \
      .send( service.peer(), ClientRequest::ListToolsRequest({ let mut request = ListToolsRequest { \
      method: Default::default(), params, extensions: Default::default(), }; if let Some(edits) = \
      edits { request.extensions.insert(Arc::clone(edits)); } request }), \
      rmcp::service::PeerRequestOptions::no_options(), ) .await?; match result { \
      ServerResult::ListToolsResult(result) => Ok(result), _ => \
      Err(ServiceError::UnexpectedResponse.into()), } }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1107; end_line = 1126;
    context = "tail"; suffix = "map";
    text =
      "async move { if matches!(cancellation, RequestCancellation::Disabled) { return \
      service.list_resources(params).await; } let result = cancellation .send( service.peer(), \
      ClientRequest::ListResourcesRequest(ListResourcesRequest { method: Default::default(), params, \
      extensions: Default::default(), }), rmcp::service::PeerRequestOptions::no_options(), ) .await?; \
      match result { ServerResult::ListResourcesResult(result) => Ok(result), _ => \
      Err(ServiceError::UnexpectedResponse), } }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1152; end_line = 1173;
    context = "tail"; suffix = "map";
    text =
      "async move { if matches!(cancellation, RequestCancellation::Disabled) { return \
      service.list_resource_templates(params).await; } let result = cancellation .send( \
      service.peer(), ClientRequest::ListResourceTemplatesRequest( ListResourceTemplatesRequest { \
      method: Default::default(), params, extensions: Default::default(), }, ), \
      rmcp::service::PeerRequestOptions::no_options(), ) .await?; match result { \
      ServerResult::ListResourceTemplatesResult(result) => Ok(result), _ => \
      Err(ServiceError::UnexpectedResponse), } }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1195; end_line = 1214;
    context = "tail"; suffix = "boxed";
    text =
      "async move { if matches!(cancellation, RequestCancellation::OnDrop) { return \
      crate::request_input::read_resource( &service, service.service(), params, cancellation, ) \
      .await; } let modern_session = requested_modern && \
      service.peer().peer_info().is_some_and(|info| { info.protocol_version == \
      ProtocolVersion::V_2026_07_28 }); if modern_session { service.read_resource(params).await } \
      else { service.peer().read_resource(params).await } }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1244; end_line = 1260;
    context = "tail"; suffix = "boxed";
    text =
      "async move { if !service.peer().peer_info().is_some_and(|info| { info.protocol_version == \
      ProtocolVersion::V_2026_07_28 }) { return \
      Err(ServiceError::McpError(rmcp::ErrorData::invalid_request( \"request-scoped MCP inputs \
      require protocol 2026-07-28\", /*data*/ None, ))); } crate::request_input::read_resource( \
      &service, &input_service, params, cancellation, ) .await }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1391; end_line = 1491;
    context = "tail"; suffix = "boxed";
    text =
      "async move { // Resolve from this service, not a cached startup capability or another\n// \
      service observed before recovery. Local policy failures never send a call.\nlet meta = (|| { \
      let info = service .peer() .peer_info() .context(\"MCP session has no negotiated server \
      capabilities\")?; let mut meta = match meta_for_session(&info.capabilities)? { \
      Some(Value::Object(map)) => Some(RequestMetaObject::from(map)), Some(other) => { return \
      Err(anyhow!( \"MCP tool request _meta must be a JSON object, got {other}\" )); } None => None, \
      }; self.apply_read_only_tools_meta(&mut meta); \
      Ok(crate::trace_context::with_current_trace(meta)) })(); let mut meta = match meta { Ok(meta) \
      => meta, Err(error) => return Ok(Err(error)), }; let modern_session = requested_modern && \
      service.peer().peer_info().is_some_and(|info| { info.protocol_version == \
      ProtocolVersion::V_2026_07_28 }); if !modern_session && send_elicitation.is_some() { return \
      Err(ServiceError::McpError(rmcp::ErrorData::invalid_request( \"request-scoped MCP inputs \
      require protocol 2026-07-28\", /*data*/ None, ))); } let mut request = \
      rmcp::model::CallToolRequest::new(rmcp_params); // Each task RPC gets its own hook edits on top \
      of the caller's\n// original metadata. Only tools/call retries reuse these edits.\nlet \
      task_meta = if modern_session { meta.clone() } else { None }; if let Some(hook) = \
      self.request_hook() { let edits = prepared .get_or_try_init(|| { hook.prepare( \"tools/call\", \
      Some(&request.params.name), meta.as_ref(), ) }) .await; let edits = match edits { Ok(edits) => \
      edits, Err(error) => return Ok(Err(error)), }; if let Err(error) = edits.apply_meta(&mut meta) \
      { return Ok(Err(error)); } request.extensions.insert(Arc::clone(edits)); } { let admission = \
      admit.lock().unwrap_or_else(PoisonError::into_inner); let check = \
      admission.as_ref().ok_or(ServiceError::UnexpectedResponse)?; if let Err(error) = check() { \
      return Ok(Err(error)); } } if modern_session { request.params.meta = meta; let input_service = \
      send_elicitation .map(|sender| service.service().for_request(sender, pause_state)); let inputs \
      = input_service.unwrap_or_else(|| service.service().clone()); let response = \
      crate::tool_task::call(service, inputs, request, task_meta, oauth) .await?; if \
      matches!(&response, ToolResponse::Pending(_)) { \
      admit.lock().unwrap_or_else(PoisonError::into_inner).take(); } // Keep explicit deadlines on \
      the existing pause-aware timer. Poll\n// failures are final tool errors, never retryable \
      session errors.\nreturn match (follow_up_timeout, response) { (None, \
      ToolResponse::Pending(task)) => { Ok(task .finish(/*timeout*/ None, shutdown, on_progress) \
      .await .map(ToolResponse::Complete)) } (_, response) => Ok(Ok(response)), }; } let mut options \
      = rmcp::service::PeerRequestOptions::no_options(); options.meta = meta; let result = \
      RequestCancellation::OnDrop .send( service.peer(), ClientRequest::CallToolRequest(request), \
      options, ) .await?; crate::request_input::complete_tool_result(result) \
      .map(ToolResponse::Complete) .map(Ok) }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1548; end_line = 1558;
    context = "tail"; suffix = "boxed";
    text =
      "async move { service .send_notification(ClientNotification::CustomNotification( \
      CustomNotification { method: method.to_string(), params, extensions: Extensions::new(), }, )) \
      .await }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1587; end_line = 1596;
    context = "tail"; suffix = "boxed";
    text =
      "async move { let request = crate::trace_context::traced_custom_request(method, params); \
      cancellation .send( service.peer(), ClientRequest::CustomRequest(request), \
      rmcp::service::PeerRequestOptions::no_options(), ) .await }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2655; end_line = 2658;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { time::sleep(Duration::from_millis(75)).await; drop(pause); }" };
  { source = "rmcp-client/src/session_expiry_transport.rs"; line = 59; end_line = 73;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let result = send.await; if response && matches!( &result, \
      Err(StreamableHttpError::Client( StreamableHttpClientAdapterError::SessionExpired404 )) ) { \
      session_expired.cancel(); service_cancellation.cancel(); } result }" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 174; end_line = 174;
    context = "call:Some"; suffix = "close-paren";
    text =
      "async move { result.await.map_err(io::Error::other) }" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 361; end_line = 369;
    context = "tail"; suffix = "boxed";
    text =
      "async move { // Cancel queued launches when startup is dropped. A worker that already \
      started\n// drops its transport and cleans up the child when it \
      finishes.\nAbortOnDropHandle::new(tokio::task::spawn_blocking(move || { \
      Self::launch_server(command, fallback_cwd) })) .await .map_err(io::Error::other)? }" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 588; end_line = 624;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { // A non-UTF-8 diagnostic must not close the server's stderr pipe.\nlet mut reader \
      = BufReader::new(stderr).split(b'\\n'); // Give queued diagnostics time to reach the logs \
      without waiting\n// indefinitely for a descendant that still has stderr open.\nlet \
      drain_deadline = tokio::time::sleep(STDERR_READER_DRAIN_GRACE_PERIOD); \
      tokio::pin!(drain_deadline); let mut draining = false; loop { tokio::select! { biased; _ = &mut \
      drain_deadline, if draining => break, _ = stop_rx.changed(), if !draining => { draining = true; \
      drain_deadline.as_mut().reset( Instant::now() + STDERR_READER_DRAIN_GRACE_PERIOD ); } line = \
      reader.next_segment() => { match line { Ok(Some(line)) => { let line = \
      line.strip_suffix(b\"\\r\").unwrap_or(&line); info!( \"MCP server stderr ({program_name}): \
      {}\", String::from_utf8_lossy(line) ); } Ok(None) => break, Err(error) => { warn!(\"Failed to \
      read MCP server stderr ({program_name}): {error}\"); break; } } }, } } }" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 713; end_line = 716;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { let _ = wait.await; drop(on_runtime_exit); }" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 851; end_line = 857;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { if let Err(error) = process.terminate().await { warn!( \"Failed to terminate \
      remote MCP server process on drop ({program_name}): {error}\" ); } }" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 896; end_line = 896;
    context = "tail"; suffix = "boxed";
    text =
      "async move { Self::launch_server(command, exec_backend).await }" };
  { source = "rmcp-client/src/tool_input_tests.rs"; line = 48; end_line = 48;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(rx.await?) }" };
  { source = "rmcp-client/src/tool_task.rs"; line = 127; end_line = 135;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { let _ = RequestCancellation::OnDrop .send( self.service.peer(), \
      ClientRequest::CancelTaskRequest(CancelTaskRequest::new(params)), options, ) .await; }" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 67; end_line = 71;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let (client, server) = tokio::io::duplex(/*max_buf_size*/ 4096); \
      servers.send(server).map_err(std::io::Error::other)?; Ok(client) }" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 256; end_line = 260;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { while let Some(server) = transport_rx.recv().await { let _ = \
      ready_tx.send(ElicitationTestServer.serve(server).await); } }" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 359; end_line = 359;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(response_rx.await?) }" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 456; end_line = 456;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(response_rx.await?) }" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 512; end_line = 512;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(response_rx.await?) }" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 571; end_line = 571;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(response_rx.await?) }" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 155; end_line = 185;
    context = "tail"; suffix = "boxed";
    text =
      "async move { let Elicitation::Mcp(request) = request else { anyhow::bail!(\"MRTR input must be \
      a standard MCP elicitation\"); }; let mode = match request { \
      ElicitRequestParams::FormElicitationParams { meta, .. } => { assert_eq!( meta.and_then(|meta| \
      meta.get(\"inputContext\").cloned()), Some(json!(\"server-context\")) ); \"form\" } \
      ElicitRequestParams::UrlElicitationParams { meta, .. } => { assert_eq!( meta.and_then(|meta| \
      meta.get(\"inputContext\").cloned()), Some(json!(\"server-context\")) ); \"url\" } _ => \
      anyhow::bail!(\"unsupported elicitation mode\"), }; elicitation_modes .lock() .map_err(|_| \
      anyhow::anyhow!(\"elicitation lock was poisoned\"))? .push(mode.to_owned()); \
      Ok(ElicitationResponse { action: ElicitationAction::Accept, content: Some(json!({\"confirmed\": \
      true})), meta: Some(json!({\"clientContext\": \"preserved\"})), }) }" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 220; end_line = 220;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(response) }" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 410; end_line = 410;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(response) }" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 566; end_line = 581;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let sender: SendElicitation = Box::new(move |id, _| { let (reply_tx, reply_rx) = \
      oneshot::channel(); tx.send((caller, id, reply_tx)).unwrap(); Box::pin(async move { \
      Ok(reply_rx.await?) }) }); client .call_tool_with_elicitation( \"verified_operation\".into(), \
      /*arguments*/ None, |_| Ok(None), Some(Duration::from_secs(5)), Arc::new(sender), ) .await }" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 570; end_line = 570;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(reply_rx.await?) }" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 28; end_line = 40;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let mut edits = McpRequestEdits::default(); edits .headers \
      .insert(\"x-test-method\", request.method.parse()?); if request.method == \"tools/call\" { \
      edits.meta.push(MetadataEdit::Set { path: vec![\"example.com/tool\".into()], value: \
      json!(true), }); } Ok(edits) }" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 368; end_line = 376;
    context = "tail"; suffix = "boxed";
    text =
      "async move { let _response = response; notify.notified().await; Ok(ElicitationResponse { \
      action: ElicitationAction::Accept, content: Some(json!({\"confirmed\": true})), meta: None, }) }" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 986; end_line = 995;
    context = "tail"; suffix = "boxed";
    text =
      "async move { if index == 0 { return std::future::pending().await; } Ok(ElicitationResponse { \
      action: ElicitationAction::Accept, content: Some(json!({\"confirmed\": index == 1})), meta: \
      None, }) }" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 109; end_line = 152;
    context = "tail"; suffix = "boxed";
    text =
      "async move { observed_elicitations.fetch_add(1, Ordering::Relaxed); let \
      Elicitation::Mcp(ElicitRequestParams::FormElicitationParams { requested_schema, .. }) = request \
      else { anyhow::bail!(\"expected a standard MCP form elicitation\"); }; let content = if \
      legacy_session { assert_eq!( serde_json::to_value(requested_schema)?, json!({ \"type\": \
      \"object\", \"properties\": { \"name\": {\"type\": \"string\", \"default\": \"John Doe\"}, \
      \"age\": {\"type\": \"integer\", \"default\": 30}, \"score\": {\"type\": \"number\", \
      \"default\": 95.5}, \"status\": { \"type\": \"string\", \"enum\": [\"active\", \"inactive\"], \
      \"default\": \"active\", }, \"verified\": {\"type\": \"boolean\", \"default\": true}, }, \
      \"required\": [], }), ); json!({ \"name\": \"John Doe\", \"age\": 30, \"score\": 95.5, \
      \"status\": \"active\", \"verified\": true, }) } else { json!({\"approved\": true}) }; \
      Ok(ElicitationResponse { action: ElicitationAction::Accept, content: Some(content), meta: None, \
      }) }" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 113; end_line = 156;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { match message[\"method\"].as_str() { Some(\"initialize\") => \
      initialize_response(&message), Some(\"notifications/initialized\") => \
      StatusCode::ACCEPTED.into_response(), Some(\"events/stream\") => { let event_name = \
      message[\"params\"][\"name\"] .as_str() .expect(\"event stream request must contain a name\") \
      .to_string(); assert_eq!( message.pointer(\"/params/arguments\"), Some(&json!({\"project\": \
      \"codex\"})) ); assert!(message[\"params\"].get(\"cursor\").is_none()); let closed = \
      StreamClosed { event_name: event_name.clone(), closed: stream_closed_tx, }; let events = \
      stream::iter( plugin_runtime_notifications(&event_name, message[\"id\"].clone()) .into_iter() \
      .map(|notification| { Ok::<_, Infallible>( Event::default() .event(\"message\") \
      .data(notification.to_string()), ) }), ) .chain(stream::pending()) .map(move |event| { let _ = \
      &closed; event }); Sse::new(events).into_response() } Some(\"notifications/cancelled\") => { \
      panic!(\"event cancellation should close the local stream without a POST\") } method => \
      panic!(\"unexpected Plugin Runtime request: {method:?}\"), } }" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 162; end_line = 162;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, router).await }" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 249; end_line = 259;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { match message[\"method\"].as_str() { Some(\"initialize\") => \
      initialize_response(&message), Some(\"notifications/initialized\") => \
      StatusCode::ACCEPTED.into_response(), Some(\"events/stream\") => { \
      request_started.notify_one(); std::future::pending().await } method => panic!(\"unexpected \
      Plugin Runtime request: {method:?}\"), } }" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 265; end_line = 265;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, router).await }" };
  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 163; end_line = 172;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { call_client .call_tool( \"sync\".to_string(), Some(json!({ \"sleep_after_ms\": \
      300_000 })), |_| Ok(None), Some(Duration::from_secs(300)), ) .await }" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 82; end_line = 94;
    context = "tail"; suffix = "boxed";
    text =
      "async move { if is_initialize_post(&params) { initialize_attempts.fetch_add(1, \
      Ordering::SeqCst); if failures_remaining.swap(0, Ordering::SeqCst) > 0 { return \
      Err(ExecServerError::Server { code: JSON_RPC_INTERNAL_ERROR_CODE, message: \
      SIMULATED_NO_RESPONSE_MESSAGE.to_string(), }); } } inner.http_request_stream(params).await }" };
]
