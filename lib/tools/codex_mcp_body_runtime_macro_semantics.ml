(* Completeness deepening round 33 (2026-12-25, tools
   line): body-level runtime macros -- tracing
   observability + async coordination (553 occurrences
   over the 18 owning crates; see
   codex_body_runtime_macro_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   codex-mcp + rmcp-client share: 310 occurrences
   (warn 89, debug 17, info 13, error 7, trace 10,
   event 1, enabled 2, info_span 11, trace_span 1,
   select 53, join 12, try_join 2, pin 29, poll 63;
   test-file 127) semantic 1:1, each occurrence a
   record of source, line, macro path and invocation
   text verbatim with whitespace outside string
   literals collapsed, in source order; nested
   invocations are separate occurrences.  ococ
   overlap: none (OCaml has no Rust tracing/tokio
   macro surface); registered only, no replacement. *)

open Codex_body_runtime_macro_semantics

let bodied_occurrences = 310

let all_occurrences : runtime_macro list = [
  { source = "codex-mcp/src/auth_changes.rs"; line = 36; path = "tracing::warn"; text = "tracing::warn!(\"MCP auth invalidation delivery failed; closing connection\")" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 178; path = "warn"; text = "warn!(\"Failed to list {kind} for MCP server '{server}': {error:#}\")" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 181; path = "warn"; text = "warn!(\"Task panic when listing {kind} for MCP server: {error:#}\")" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 473; path = "tokio::pin"; text = "tokio::pin!(refresh)" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 475; path = "futures::poll"; text = "futures::poll!(&mut refresh)" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 272; path = "tracing::info_span"; text = "tracing::info_span!(\"mcp.catalog.refresh_lock_wait\")" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 275; path = "tracing::info_span"; text = "tracing::info_span!(\"mcp.catalog.fetch\")" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 280; path = "tracing::info_span"; text = "tracing::info_span!(\"mcp.catalog.active_calls_wait\")" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 285; path = "tracing::info_span"; text = "tracing::info_span!(\"mcp.catalog.publication_lock_wait\")" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 290; path = "tracing::info_span"; text = "tracing::info_span!(\"mcp.catalog.publish\")" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 18; path = "futures::poll"; text = "futures::poll!(&mut fetching)" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 22; path = "futures::poll"; text = "futures::poll!(&mut call)" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 38; path = "tokio::pin"; text = "tokio::pin!(refresh)" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 39; path = "futures::poll"; text = "futures::poll!(&mut refresh)" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 42; path = "futures::poll"; text = "futures::poll!(&mut refresh)" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 58; path = "tokio::pin"; text = "tokio::pin!(task)" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 59; path = "futures::poll"; text = "futures::poll!(&mut task)" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 65; path = "tokio::pin"; text = "tokio::pin!(refresh)" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 66; path = "futures::poll"; text = "futures::poll!(&mut refresh)" };
  { source = "codex-mcp/src/client_tool_catalog_tests.rs"; line = 68; path = "futures::poll"; text = "futures::poll!(&mut task)" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 330; path = "tracing::warn"; text = "tracing::warn!( server_name, \"MCP tool catalog refresh failed; retaining \
      the previous catalog\" )" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1174; path = "tokio::select"; text = "tokio::select! { started = startup_receiver.wait_for(|started| *started) \
      => started.is_err(), () = cancel_token.cancelled() => true, }" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1226; path = "warn"; text = "warn!( \"failed to read stored auth status for MCP server `{server_name}`: \
      {error:?}\" )" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1479; path = "warn"; text = "warn!(%error, \"failed to inspect stored MCP OAuth credentials\")" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1520; path = "warn"; text = "warn!(\"MCP client shutdown task failed: {error}\")" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1660; path = "tracing::error"; text = "tracing::error!(server = %server_key, tool = ?tool, \"MCP tool call \
      failed during startup\")" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1668; path = "tracing::error"; text = "tracing::error!(server = %server_key, tool = ?tool, \"MCP tool call \
      failed: server is not connected\")" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1672; path = "tracing::error"; text = "tracing::error!(server = %server_key, tool = ?tool, \"MCP tool call \
      failed: server is not connected\")" };
  { source = "codex-mcp/src/connection_manager/required.rs"; line = 45; path = "info_span"; text = "info_span!( \"session_init.required_mcp_wait\", otel.name = \"session_init.required_mcp_wait\", \
      session_init.required_mcp_server_count = self.required_servers.len(), )" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 82; path = "warn"; text = "warn!(\"Failed to list resources for MCP server '{server_name}': \
      {error:#}\")" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 85; path = "warn"; text = "warn!(\"Task panic when listing resources for MCP server: {error:#}\")" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 128; path = "warn"; text = "warn!( \"Failed to list resource templates for MCP server '{server_name}': \
      {error:#}\" )" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 133; path = "warn"; text = "warn!(\"Task panic when listing resource templates for MCP server: \
      {error:#}\")" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 235; path = "tracing::error"; text = "tracing::error!(server = %key, \"MCP resource operation failed during \
      startup\")" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 260; path = "tokio::select"; text = "tokio::select! { biased; _ = self.client.cancel_token.cancelled() \
      => anyhow::bail!(\"Apps startup cancelled\"), Err(error) = self.client.client.clone() => return Err(error.into()), \
      response = request(client, timeout) => response?, }" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 287; path = "tokio::select"; text = "tokio::select! { biased; ready = self.client.client.clone() => Ok(ready?.client), \
      Some(client) = initialized_transport => Ok(client), }" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 102; path = "futures::poll"; text = "futures::poll!(&mut capture)" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 106; path = "futures::poll"; text = "futures::poll!(&mut capture)" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 234; path = "futures::poll"; text = "futures::poll!(&mut capture)" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 200; path = "tracing::enabled"; text = "tracing::enabled!(tracing::Level::INFO)" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 215; path = "tracing::info"; text = "tracing::info!( event.name = \"mcp.startup_readiness\", server_name \
      = %server_name, phase, startup_pending, startup_readiness = \"catalog\", cache_eligible, required = \
      self.required_servers.binary_search(server_name).is_ok(), explicitly_required, \"MCP startup readiness \
      observed\" )" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 353; path = "trace_span"; text = "trace_span!( \"list_tools_for_server\", server_name = %server_name, \
      has_cached_tools, startup_complete )" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 363; path = "trace"; text = "trace!( server_name = %server_name, has_cached_tools, startup_complete, \
      \"MCP server tools unavailable while building tool list\" )" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 397; path = "trace"; text = "trace!( available_server_count, unavailable_server_count, tool_count \
      = tools.len(), \"built MCP tool list\" )" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 474; path = "trace"; text = "trace!(server_name = %server_name, \"using cached MCP catalog without \
      waiting for startup\")" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 484; path = "trace"; text = "trace!(server_name = %server_name, \"omitting pending optional MCP \
      server\")" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 520; path = "tracing::enabled"; text = "tracing::enabled!( target: \"codex_otel.trace_safe\", tracing::Level::INFO \
      )" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 545; path = "tracing::info_span"; text = "tracing::info_span!(\"mcp.binding.startup_wait\")" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 581; path = "warn"; text = "warn!(target: \"codex_mcp_startup\", server_name = ?server_name.name(), \
      reason = \"startup still pending; omitted from this turn\", \"MCP server unavailable\")" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 586; path = "trace"; text = "trace!(server_name = %server_name, \"omitting MCP server without \
      an exact ready client\")" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 608; path = "warn"; text = "warn!(\"keeping current Search tools after discovery failure: {error:#}\")" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 627; path = "tracing::event"; text = "tracing::event!( target: \"codex_otel.trace_safe\", tracing::Level::INFO, \
      event.name = \"mcp.binding_catalog\", product_sku, server_kind, plugin_id = plugin_id.unwrap_or(\"\"), \
      catalog_source, tool_count = server_tools.len(), \"MCP binding catalog materialized\" )" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 642; path = "tracing::info_span"; text = "tracing::info_span!(\"mcp.binding.catalog_capture\")" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 674; path = "trace"; text = "trace!( server_name = %tool_info.server_name(), tool_name = %tool_info.tool.name, \
      \"omitting MCP tool without an exact ready client\" )" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 820; path = "tracing::error"; text = "tracing::error!(server = ?server_name, \"MCP tool call failed during \
      startup\")" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1032; path = "tracing::info_span"; text = "tracing::info_span!(\"mcp.apps.client_ready_wait\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 530; path = "tokio::select"; text = "tokio::select! { () = disconnect.cancelled() => cancellation.cancel(), \
      result = server.waiting() => { result.expect(\"disconnecting MCP server should complete\"); } }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 732; path = "futures::poll"; text = "futures::poll!(&mut borrow)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 734; path = "futures::poll"; text = "futures::poll!(&mut borrow)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 736; path = "futures::poll"; text = "futures::poll!(&mut borrow)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 836; path = "futures::poll"; text = "futures::poll!(&mut startup)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 845; path = "futures::poll"; text = "futures::poll!(&mut status)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1395; path = "tokio::select"; text = "tokio::select! { biased; event = rx_event.recv() => { panic!(\"elicitation \
      unexpectedly reached the user: {event:?}\"); } response = sender( NumberOrString::Number(1), codex_rmcp_client::Elicitation::Mcp(elicitation), \
      ) => response.expect(\"elicitation should be declined\"), }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1439; path = "tokio::select"; text = "tokio::select! { biased; event = rx_event.recv() => { panic!(\"user-input \
      form unexpectedly reached the user: {event:?}\"); } response = sender( NumberOrString::Number(1), codex_rmcp_client::Elicitation::Mcp( \
      ElicitRequestParams::FormElicitationParams { meta: None, message: \"What should I say?\".to_string(), \
      requested_schema: requested_user_input_schema(), }, ), ) => response.expect(\"restricted user-input \
      request should decline\"), }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1527; path = "tokio::select"; text = "tokio::select! { event = rx_event.recv() => { let EventMsg::ElicitationRequest(request) \
      = event.expect(\"user-input event\").msg else { panic!(\"expected MCP user-input elicitation\"); }; \
      request } response = &mut pending => { panic!(\"user input resolved without reaching the user: {response:?}\"); \
      } }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2937; path = "tokio::select"; text = "tokio::select! { result = manager.prepare_app_hook_call(Arc::clone(&config), \
      \"calendar.read_context\") => { result.expect(\"prepare the current Apps call\") } _ = &mut started \
      => panic!(\"App hook preparation started an unrelated server\"), }" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3512; path = "futures::poll"; text = "futures::poll!(&mut inventory)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4030; path = "tokio::pin"; text = "tokio::pin!(binding)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4031; path = "futures::poll"; text = "futures::poll!(&mut binding)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4142; path = "tokio::pin"; text = "tokio::pin!(binding)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4143; path = "futures::poll"; text = "futures::poll!(&mut binding)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4218; path = "tokio::pin"; text = "tokio::pin!(binding)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4219; path = "futures::poll"; text = "futures::poll!(&mut binding)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4363; path = "tokio::pin"; text = "tokio::pin!(binding)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4364; path = "futures::poll"; text = "futures::poll!(&mut binding)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4367; path = "futures::poll"; text = "futures::poll!(&mut binding)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5195; path = "futures::poll"; text = "futures::poll!(&mut ready)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6787; path = "std::pin::pin"; text = "std::pin::pin!(reconciled.stable_catalog_revisions(&[], &required_plugins))" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6788; path = "futures::poll"; text = "futures::poll!(&mut scan)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6835; path = "tokio::join"; text = "tokio::join!(capture_binding(&previous), capture_binding(&reconciled))" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7438; path = "futures::poll"; text = "futures::poll!(pending.as_mut())" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 71; path = "tracing::warn"; text = "tracing::warn!(%error, \"failed to release a server-side MCP lease\")" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 282; path = "tokio::select"; text = "tokio::select! { outcome = lease.entry.client.clone() => Some(outcome), \
      () = lease.entry.sharing_declined.cancelled(), if role == AcquisitionRole::Joiner => None, () = cancellation.cancelled() \
      => return Err(StartupOutcomeError::Cancelled), }" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 515; path = "tokio::pin"; text = "tokio::pin!(release)" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 272; path = "tokio::select"; text = "tokio::select! { Some(response) = responses.recv() => { writer.write_all(format!(\"{response}\\n\").as_bytes()).await.unwrap(); \
      } line = lines.next_line() => { let Some(line) = line.unwrap() else { break }; let frame = LeaseFrame \
      { message: serde_json::from_str(&line).unwrap(), replies: replies.clone(), }; match frame.message[\"method\"].as_str().unwrap() \
      { \"initialize\" => frame.reply(json!({ \"protocolVersion\": \"2025-06-18\", \"capabilities\": {\"tools\": \
      {}}, \"serverInfo\": {\"name\": \"test\", \"version\": \"1\"} })), \"notifications/initialized\" => \
      {} \"tools/list\" => frame.reply(json!({\"tools\": []})), _ => frames.send(frame).unwrap(), } } }" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 377; path = "tokio::pin"; text = "tokio::pin!(call)" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 378; path = "tokio::select"; text = "tokio::select! { result = &mut call => panic!(\"call completed without \
      a reply: {result:?}\"), frame = peer.next(\"tools/call\") => frame, }" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 394; path = "tokio::join"; text = "tokio::join!( other.call_tool( \"test\".into(), /*arguments*/ None, \
      |_| Ok(None), ToolCallTimeout::Overall(None), || Ok(()), ), async { let request = peer.next(\"tools/call\").await; \
      assert_eq!(request.message[\"params\"][\"_meta\"][LEASE_META_KEY], other_id); request.reply(json!({\"content\": \
      []})); } )" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 496; path = "tokio::pin"; text = "tokio::pin!(first, second)" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 497; path = "futures::poll"; text = "futures::poll!(&mut first)" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 498; path = "futures::poll"; text = "futures::poll!(&mut second)" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 558; path = "tokio::join"; text = "tokio::join!( bindings.list_resources(&server, /*params*/ None), \
      bindings.list_resource_templates(&server, /*params*/ None), )" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 563; path = "tokio::pin"; text = "tokio::pin!(waiting)" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 564; path = "tokio::select"; text = "tokio::select! { _ = &mut waiting => panic!(\"resource listings must \
      wait for cancellation\"), permits = server.started_listings.acquire_many(2) => permits.unwrap().forget(), \
      }" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 686; path = "tokio::pin"; text = "tokio::pin!(first, second)" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 687; path = "futures::poll"; text = "futures::poll!(&mut first)" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 688; path = "futures::poll"; text = "futures::poll!(&mut second)" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 692; path = "tokio::select"; text = "tokio::select! { first = &mut first => first, _ = &mut second => \
      panic!(\"the joining chat should still be starting\"), }" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 785; path = "tokio::pin"; text = "tokio::pin!(call)" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 786; path = "futures::poll"; text = "futures::poll!(&mut call)" };
  { source = "codex-mcp/src/elicitation.rs"; line = 287; path = "tokio::pin"; text = "tokio::pin!(notified)" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 43; path = "futures::poll"; text = "futures::poll!(&mut first)" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 47; path = "futures::poll"; text = "futures::poll!(&mut sibling)" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 130; path = "futures::poll"; text = "futures::poll!(&mut pending)" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 134; path = "futures::poll"; text = "futures::poll!(&mut pending)" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 176; path = "futures::poll"; text = "futures::poll!(&mut pending)" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 207; path = "futures::poll"; text = "futures::poll!(&mut pending)" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 220; path = "futures::poll"; text = "futures::poll!(&mut close)" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 223; path = "futures::poll"; text = "futures::poll!(&mut repeated_close)" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 284; path = "futures::poll"; text = "futures::poll!(&mut pending)" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 102; path = "tokio::select"; text = "tokio::select! { biased; () = cancellation.cancelled() => {} () = \
      async { match policy { Some(policy) => policy.invalidated().await, None => std::future::pending().await, \
      } } => {} () = async { while changes.changed().await.is_ok() { if changes.borrow().login_generation \
      != login_generation { break; } } } => {} }" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 322; path = "tokio::select"; text = "tokio::select! { biased; () = self.cancellation.cancelled() => Err(ExecServerError::HttpRequest(\"enterprise \
      MCP authorization was revoked\".into())), response = self.inner.http_request(params) => { self.authority.check()?; \
      response } }" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 339; path = "tokio::select"; text = "tokio::select! { biased; () = self.cancellation.cancelled() => Err(ExecServerError::HttpRequest(\"enterprise \
      MCP authorization was revoked\".into())), response = self.inner.http_request_stream(params) => { self.authority.check()?; \
      response.map(|(response, body)| (response, body.cancel_on(self.cancellation.clone()))) } }" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 372; path = "tracing::warn"; text = "tracing::warn!(\"failed to clear rejected enterprise credentials\")" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 390; path = "tokio::select"; text = "tokio::select! { biased; () = self.auth.config.mcp_ema_cancellation.cancelled() \
      => Err(EmaAuthFailure::ReauthenticationRequired.into()), result = self.acquire_token() => result, }" };
  { source = "codex-mcp/src/event_stream.rs"; line = 67; path = "tokio::select"; text = "tokio::select! { biased; () = self.wait_for_access_change() => bail!(\"event \
      subscription access changed\"), result = async { let connection = &self.connection; if let Some(manager) \
      = &connection.auth_manager { let auth = manager.auth().await; if !self.matches_auth(auth.as_ref()) \
      { bail!(\"event subscription account changed\"); } } let startup_timeout = connection.server.config().startup_timeout_sec \
      .unwrap_or(DEFAULT_STARTUP_TIMEOUT); let client = Arc::new(tokio::time::timeout(startup_timeout, make_rmcp_client( \
      /*ema_auth*/ None, &crate::McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), connection.server.clone(), \
      connection.store_mode, connection.keyring_backend_kind, connection.oauth_refresh_mode, connection.runtime_context.clone(), \
      connection.resolved_environment.clone(), connection.auth_provider.clone(), connection.protocol_mode, \
      )).await??); client.initialize( mcp_initialize_request_params( ElicitationCapability::default(), connection.client_mcp_extensions.clone(), \
      ), Some(startup_timeout), Box::new(|_, _| Box::pin(async { Ok(ElicitationResponse { action: ElicitationAction::Decline, \
      content: None, meta: None, }) })), ).await?; McpEventStream::open( client, self.cancellation_receiver.clone(), \
      event_name, arguments, request_meta, ).await } => result, }" };
  { source = "codex-mcp/src/event_stream.rs"; line = 135; path = "tokio::select"; text = "tokio::select! { Ok(()) = cancellation_receiver.changed() => {}, \
      () = auth_change => {}, }" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 252; path = "warn"; text = "warn!(\"failed to determine auth status for MCP server `{name}`: \
      {error:?}\")" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 782; path = "tracing::warn"; text = "tracing::warn!(\"Failed to convert MCP tool '{name}': {err}\")" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 787; path = "tracing::warn"; text = "tracing::warn!(\"Failed to serialize MCP tool '{name}': {err}\")" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 824; path = "tracing::warn"; text = "tracing::warn!( \"Failed to convert MCP resource (uri={uri:?}, name={resource_name:?}): \
      {err}\" )" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 831; path = "tracing::warn"; text = "tracing::warn!(\"Failed to serialize MCP resource: {err}\")" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 864; path = "tracing::warn"; text = "tracing::warn!( \"Failed to convert MCP resource template (uri_template={uri_template:?}, \
      name={template_name:?}): {err}\" )" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 871; path = "tracing::warn"; text = "tracing::warn!(\"Failed to serialize MCP resource template: {err}\")" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 888; path = "tokio::join"; text = "tokio::join!( async { let server_infos = mcp_connection_manager .list_available_server_infos(include_server) \
      .await; let tools = mcp_connection_manager .list_catalogs_with_errors(include_server) .await; (server_infos, \
      tools) }, async { if detail.include_resources() { mcp_connection_manager .list_all_resources(include_server) \
      .await } else { HashMap::new() } }, async { if detail.include_resources() { mcp_connection_manager \
      .list_all_resource_templates(include_server) .await } else { HashMap::new() } }, )" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 288; path = "warn"; text = "warn!( plugin = %plugin_display, transport = other, \"plugin MCP \
      server uses an unknown transport type\" )" };
  { source = "codex-mcp/src/resource_client.rs"; line = 121; path = "tokio::select"; text = "tokio::select! { biased; Ok(()) = self.cancel_event_streams_on_server_removal.changed() \
      => { self.cancel(); Err(anyhow!(\"hosted MCP event server was removed\")) } Some(notification) = request.notifications.recv() \
      => { let metadata = notification.get_meta().0.0.clone(); let mut params = notification.params; if !metadata.is_empty() \
      { params.get_or_insert_with(|| json!({}))[\"_meta\"] = Value::Object(metadata); } Ok(Some(McpEventNotification \
      { method: notification.method, params, })) } response = &mut request.handle.rx => { self.request = \
      None; self.client = None; match response { Ok(Ok(_)) | Ok(Err(ServiceError::Cancelled { .. })) | Ok(Err(ServiceError::TransportClosed)) \
      | Err(_) => Ok(None), Ok(Err(error)) => Err(error.into()), } } }" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 239; path = "warn"; text = "warn!( error = %error, retry_after_ms = retry_after.as_millis(), \
      \"Apps MCP startup reconnect failed; continuing with cached tools\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 479; path = "warn"; text = "warn!(\"failed to stop cancelled MCP stdio startup: {error}\")" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 516; path = "warn"; text = "warn!(target: \"codex_mcp_startup\", server_name = ?server_name, \
      reason, \"MCP server unavailable\")" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 519; path = "warn"; text = "warn!(server_name, error = %detail, \"MCP server startup failed\")" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 776; path = "warn"; text = "warn!(\"cannot restart MCP server after failed cleanup: {stop_error}\")" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 817; path = "warn"; text = "warn!(\"failed to initialize MCP client during shutdown: {error:#}\")" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 838; path = "tokio::select"; text = "tokio::select! { biased; snapshot = context.load_snapshot() => snapshot, \
      // A failed startup can still advertise the pending persisted catalog. // Publication by a successful \
      reconnect wakes this reader as well. Ok(_) | Err(StartupOutcomeError::Cancelled) = self.client() => \
      None, _ = self.cancel_token.cancelled() => None, }" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 917; path = "warn"; text = "warn!(\"failed to stop MCP server after startup failed: {error}\")" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1403; path = "tokio::select"; text = "tokio::select! { // If the lock and deadline become ready together, \
      skip the expired request. biased; () = tokio::time::sleep(startup_timeout) => { return Err(anyhow!(\"tools/list \
      startup timed out after {startup_timeout:?}\").into()); } result = context.fetch_startup_tools(&server_info, \
      list) => result?, }" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 84; path = "tokio::select"; text = "tokio::select! { biased; _ = &mut startup => anyhow::bail!(\"startup \
      finished before the listing was released\"), ready = initialized.changed() => ready?, }" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 141; path = "tokio::try_join"; text = "tokio::try_join!(first.task, second.task)" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 158; path = "tokio::select"; text = "tokio::select! { biased; () = second.list_started.notified() => anyhow::bail!(\"peer \
      listed before cancellation\"), () = tokio::time::sleep(interval) => {} }" };
  { source = "codex-mcp/src/rmcp_client/managed_client.rs"; line = 50; path = "tokio::select"; text = "tokio::select! { biased; () = lease.cancellation().cancelled() => \
      { Err(anyhow!(\"MCP connection lease has been released\")) } result = operation => Ok(result), }" };
  { source = "codex-mcp/src/rmcp_client/managed_client.rs"; line = 65; path = "std::pin::pin"; text = "std::pin::pin!(operation)" };
  { source = "codex-mcp/src/runtime.rs"; line = 682; path = "tracing::info_span"; text = "tracing::info_span!(\"mcp.binding.cache_lock_wait\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 1310; path = "warn"; text = "warn!(\"MCP runtime shutdown task failed: {error}\")" };
  { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs"; line = 58; path = "tokio::pin"; text = "tokio::pin!(refresh)" };
  { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs"; line = 59; path = "tokio::select"; text = "tokio::select! { _ = started.notified() => {} _ = &mut refresh => \
      panic!(\"refresh completed before tools/list was released\"), }" };
  { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs"; line = 77; path = "tokio::pin"; text = "tokio::pin!(refresh)" };
  { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs"; line = 78; path = "tokio::select"; text = "tokio::select! { _ = started.notified() => {} _ = &mut refresh => \
      panic!(\"refresh completed before tools/list was released\"), }" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 49; path = "futures::poll"; text = "futures::poll!(&mut poll_first)" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 58; path = "tokio::pin"; text = "tokio::pin!(other)" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 59; path = "futures::poll"; text = "futures::poll!(&mut other)" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 109; path = "tokio::pin"; text = "tokio::pin!(binding)" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 110; path = "futures::poll"; text = "futures::poll!(&mut binding)" };
  { source = "codex-mcp/src/server.rs"; line = 308; path = "warn"; text = "warn!(server_name, %error, \"failed to read stored MCP OAuth credentials\")" };
  { source = "codex-mcp/src/server.rs"; line = 500; path = "warn"; text = "warn!(server_name, %error, \"failed to read stored MCP OAuth credentials\")" };
  { source = "codex-mcp/src/tools.rs"; line = 201; path = "warn"; text = "warn!(\"skipping duplicated tool {}\", tool.tool.name)" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 448; path = "tokio::pin"; text = "tokio::pin!(lookup)" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 450; path = "futures::poll"; text = "futures::poll!(lookup.as_mut())" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 453; path = "futures::poll"; text = "futures::poll!(lookup.as_mut())" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 621; path = "tokio::join"; text = "tokio::join!(context.add_context(/*meta*/ None), async { let (requested, \
      release) = client.response_gate.as_ref().expect(\"gated response\"); tokio::time::timeout(Duration::from_secs(5), \
      requested.notified()).await?; { let requests = client.requests.lock().expect(\"inspect request\"); \
      assert_eq!(requests.len(), 1); assert!(requests[0].headers.iter().any(|header| { header.name.eq_ignore_ascii_case(\"chatgpt-account-id\") \
      && header.value == \"account-a\" })); assert_eq!( requests[0] .headers .iter() .any(|header| header.name.eq_ignore_ascii_case(\"x-openai-fedramp\")), \
      request_is_fedramp ); } if let Some(auth) = selected_auth { auth_manager .set_external_auth(Arc::new(StaticExternalAuth(auth))) \
      .await?; } else { auth_manager.clear_external_auth(); } release.notify_one(); Ok::<(), anyhow::Error>(()) \
      })" };
  { source = "rmcp-client/src/auth_status.rs"; line = 195; path = "debug"; text = "debug!( \"failed to detect OAuth support for MCP server `{server_name}` \
      at {url}: {error:?}\" )" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1250; path = "tokio::select"; text = "tokio::select! { result = running.waiting() => { result?; } _ = async \
      { let Some(exit_file) = exit_file else { return std::future::pending::<()>().await; }; while !std::path::Path::new(&exit_file).exists() \
      { sleep(Duration::from_millis(/*millis*/ 20)).await; } } => std::process::exit(0), }" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 63; path = "warn"; text = "warn!( \"Failed to read MCP server stdout ({}): {error}\", self.program_name \
      )" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 81; path = "warn"; text = "warn!( \"MCP stdio line exceeds {MAX_MCP_STDIO_LINE_BYTES} bytes \
      ({}); closing transport\", self.program_name )" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 107; path = "debug"; text = "debug!( \"Failed to parse local MCP server message ({}): {error}\", \
      self.program_name )" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 184; path = "tokio::select"; text = "tokio::select! { biased; _ = ct.cancelled() => { return Ok(ElicitationResponse \
      { action: ElicitationAction::Cancel, content: None, meta: user_verification.then(|| crate::UserVerificationReason::Interrupted.into_meta()), \
      }); } _ = cancel_rx => { return Ok(ElicitationResponse { action: ElicitationAction::Cancel, content: \
      None, meta: user_verification.then(|| crate::UserVerificationReason::Interrupted.into_meta()), }); \
      } response = (self.send_elicitation)(id, request) => response, }" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 316; path = "tokio::select"; text = "tokio::select! { biased; () = self.authority.cancelled() => Err(revoked_authority_error()), \
      () = deadline_elapsed(deadline) => Err(request_timeout_error()), result = request => result, }" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 348; path = "tokio::select"; text = "tokio::select! { biased; () = self.authority.cancelled() => Err(revoked_authority_error()), \
      () = deadline_elapsed(deadline) => Err(request_timeout_error()), result = request => result, }" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 293; path = "futures::poll"; text = "futures::poll!(&mut next)" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 197; path = "tokio::select"; text = "tokio::select! { result = &mut identity => { result?; bail!(\"credential \
      reread completed before its gate was released\"); } entered = tokio::time::timeout(REREAD_TEST_TIMEOUT, \
      entered_rx) => { entered??; } }" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 195; path = "tracing::trace"; text = "tracing::trace!(target: \"rmcp::transport::auth\", \"SDK trace capture \
      enabled\")" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 574; path = "futures::poll"; text = "futures::poll!(&mut commit)" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 221; path = "warn"; text = "warn!( notification_bytes, \"discarding oversized MCP event notification\" \
      )" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 308; path = "warn"; text = "warn!( \"Remote MCP server process failed ({}): {message}\", self.program_name \
      )" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 315; path = "warn"; text = "warn!( \"Remote MCP server output stream lagged ({}): skipped {skipped} \
      events\", self.program_name )" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 320; path = "warn"; text = "warn!( \"Failed to recover remote MCP server output stream ({}): \
      {error}\", self.program_name )" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 377; path = "warn"; text = "warn!( \"Remote MCP server process failed ({}): {message}\", self.program_name \
      )" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 431; path = "warn"; text = "warn!( \"Remote MCP server {stream_name} line exceeds {max_line_bytes} \
      bytes ({}); closing transport\", self.program_name )" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 456; path = "debug"; text = "debug!( \"Failed to parse remote MCP server message ({}): {error}\", \
      self.program_name )" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 471; path = "info"; text = "info!( \"MCP server stderr ({}): {}\", self.program_name, String::from_utf8_lossy(&line) \
      )" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 484; path = "info"; text = "info!( \"MCP server stderr ({}): {}\", self.program_name, String::from_utf8_lossy(&line) \
      )" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 512; path = "warn"; text = "warn!( \"Could not schedule remote MCP server process termination \
      on drop ({}): no Tokio runtime is available\", self.program_name )" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 521; path = "warn"; text = "warn!( \"Failed to terminate remote MCP server process on drop ({program_name}): \
      {error}\" )" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 168; path = "tokio::pin"; text = "tokio::pin!(first_send)" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 169; path = "futures::poll"; text = "futures::poll!(first_send.as_mut())" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 176; path = "tokio::pin"; text = "tokio::pin!(second_send)" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 178; path = "futures::poll"; text = "futures::poll!(second_send.as_mut())" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 188; path = "futures::poll"; text = "futures::poll!(first_send.as_mut())" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 192; path = "futures::poll"; text = "futures::poll!(second_send.as_mut())" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 231; path = "tracing::warn"; text = "tracing::warn!(\"timed out waiting for MCP cleanup credentials\")" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 248; path = "tracing::warn"; text = "tracing::warn!(\"failed to clean up cancelled MCP initialization \
      session\")" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 823; path = "tokio::select"; text = "tokio::select! { biased; _ = &mut cancelled => None, event = event_stream.next() \
      => event.map(|event| { (event, Some((event_stream, cancelled, cancellation))) }), }" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 900; path = "tokio::select"; text = "tokio::select! { biased; _ = initialize_cancellation.cancelled() \
      => { Err(StreamableHttpError::TransportChannelClosed) } result = post => result, }" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1127; path = "tracing::warn"; text = "tracing::warn!( endpoint_scheme = parsed_url .as_ref() .map(url::Url::scheme) \
      .unwrap_or(\"<invalid>\"), endpoint_host = parsed_url .as_ref() .and_then(url::Url::host_str) .unwrap_or(\"<invalid>\"), \
      endpoint_path = parsed_url .as_ref() .map(url::Url::path) .unwrap_or(\"<invalid>\"), endpoint_has_query \
      = parsed_url.as_ref().is_some_and(|url| url.query().is_some()), mcp_method = mcp_method.unwrap_or(\"<none>\"), \
      mcp_request_id = mcp_request_id.unwrap_or(\"<none>\"), has_session_id = has_session_id, has_authorization_header \
      = has_authorization_header, \"streamable HTTP post_message failed\" )" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 665; path = "tokio::join"; text = "tokio::join!(poll, timeout(Duration::from_secs(/*secs*/ 5), peer))" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 829; path = "tokio::join"; text = "tokio::join!( post( \"/reject\", serde_json::from_value(json!({ \"jsonrpc\": \
      \"2.0\", \"id\": 7, \"method\": \"ping\", }))? ), post(\"/reject\", reply.clone()), post(\"/json\", \
      reply.clone()), post(\"/sse\", reply.clone()), )" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 135; path = "tokio::select"; text = "tokio::select! { _ = dropped.headers() => panic!(\"helper completed \
      before cancellation\"), pid = async { loop { match std::fs::read_to_string(&dropped_started) { Ok(pid) \
      if pid.ends_with('\\n') => { break pid.trim().parse::<libc::pid_t>().expect(\"helper PID\"); } Ok(_) \
      => {} Err(error) if error.kind() == std::io::ErrorKind::NotFound => {} Err(error) => panic!(\"failed \
      to read helper PID: {error}\"), } tokio::time::sleep(Duration::from_millis(10)).await; } } => pid, \
      }" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 328; path = "tokio::join"; text = "tokio::join!( client.http_request_stream(request(\"session-a\")), \
      client.http_request_stream(request(\"session-b\")) )" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 434; path = "tokio::join"; text = "tokio::join!( client.http_request(request(\"left\")), client.http_request_stream(request(\"right\")), \
      )" };
  { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 148; path = "tracing::warn"; text = "tracing::warn!( \"Failed to release MCP pipe security descriptor: \
      {}\", io::Error::last_os_error() )" };
  { source = "rmcp-client/src/logging_client_handler.rs"; line = 57; path = "info"; text = "info!( \"MCP server cancelled request (request_id: {:?}, reason: \
      {:?})\", params.request_id, params.reason )" };
  { source = "rmcp-client/src/logging_client_handler.rs"; line = 68; path = "info"; text = "info!( \"MCP server progress notification (token: {:?}, progress: \
      {}, total: {:?}, message: {:?})\", params.progress_token, params.progress, params.total, params.message \
      )" };
  { source = "rmcp-client/src/logging_client_handler.rs"; line = 79; path = "info"; text = "info!(\"MCP server resource updated (uri: {})\", params.uri)" };
  { source = "rmcp-client/src/logging_client_handler.rs"; line = 83; path = "info"; text = "info!(\"MCP server resource list changed\")" };
  { source = "rmcp-client/src/logging_client_handler.rs"; line = 87; path = "info"; text = "info!(\"MCP server tool list changed\")" };
  { source = "rmcp-client/src/logging_client_handler.rs"; line = 91; path = "info"; text = "info!(\"MCP server prompt list changed\")" };
  { source = "rmcp-client/src/logging_client_handler.rs"; line = 116; path = "error"; text = "error!( \"MCP server log message (level: {:?}, logger: {:?}, data: \
      {})\", level, logger, data )" };
  { source = "rmcp-client/src/logging_client_handler.rs"; line = 122; path = "warn"; text = "warn!( \"MCP server log message (level: {:?}, logger: {:?}, data: \
      {})\", level, logger, data )" };
  { source = "rmcp-client/src/logging_client_handler.rs"; line = 128; path = "info"; text = "info!( \"MCP server log message (level: {:?}, logger: {:?}, data: \
      {})\", level, logger, data )" };
  { source = "rmcp-client/src/logging_client_handler.rs"; line = 134; path = "debug"; text = "debug!( \"MCP server log message (level: {:?}, logger: {:?}, data: \
      {})\", level, logger, data )" };
  { source = "rmcp-client/src/oauth.rs"; line = 661; path = "warn"; text = "warn!(\"failed to remove OAuth tokens from fallback storage\")" };
  { source = "rmcp-client/src/oauth.rs"; line = 751; path = "warn"; text = "warn!(\"failed to delete OAuth tokens from keyring\")" };
  { source = "rmcp-client/src/oauth.rs"; line = 922; path = "warn"; text = "warn!( server_name = %self.inner.server_name, \"stored MCP OAuth \
      credentials changed; authorization must be rebuilt\" )" };
  { source = "rmcp-client/src/oauth.rs"; line = 1029; path = "warn"; text = "warn!( server_name = %self.inner.server_name, error = %error, \"failed \
      to remove MCP OAuth credentials from the resolved store\" )" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 221; path = "warn"; text = "warn!( server_name = %self.inner.server_name, \"stored OAuth credentials \
      no longer match this connection's client and issuer; authorization must be rebuilt\" )" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 401; path = "warn"; text = "warn!( server_name = %inner.server_name, \"rejected MCP OAuth refresh \
      token retired only in this connection; shared direct-keyring storage lacks cross-home coordination\" \
      )" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 426; path = "warn"; text = "warn!( server_name = %inner.server_name, \"failed to persist rejected \
      MCP OAuth refresh token retirement\" )" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 27; path = "tracing::trace"; text = "tracing::trace!(account, \"reading enterprise keyring entry\")" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 45; path = "tracing::trace"; text = "tracing::trace!(account, \"deleting enterprise keyring entry\")" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 293; path = "tracing::trace"; text = "tracing::trace!(\"enterprise keyring privacy test capture enabled\")" };
  { source = "rmcp-client/src/oauth/refresh_lock.rs"; line = 77; path = "tracing::debug"; text = "tracing::debug!( target: LOCK_CONTENTION_EVENT_TARGET, lock_path \
      = %path.display(), \"waiting for another process to finish refreshing MCP OAuth credentials\" )" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 73; path = "warn"; text = "warn!( server_name = %persistor.inner.server_name, refresh_reason \
      = \"expiry\", error = %error, \"MCP OAuth refresh transaction failed\" )" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 109; path = "debug"; text = "debug!(\"waiting for the MCP OAuth credential transaction lock\")" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 113; path = "debug"; text = "debug!(\"acquired the MCP OAuth credential transaction lock\")" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 117; path = "debug"; text = "debug!(\"rereading authoritative MCP OAuth credentials\")" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 142; path = "debug"; text = "debug!(\"adopting newer MCP OAuth credentials without contacting \
      the provider\")" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 191; path = "debug"; text = "debug!( timeout_ms = refresh_request_timeout.as_millis(), \"requesting \
      refreshed MCP OAuth credentials from the provider\" )" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 197; path = "debug"; text = "debug!(\"received refreshed MCP OAuth credentials from the provider\")" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 203; path = "warn"; text = "warn!( error = %error, \"MCP OAuth refresh token was rejected; reauthorization \
      required\" )" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 215; path = "warn"; text = "warn!( error = %error, \"MCP OAuth provider refresh failed\" )" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 234; path = "warn"; text = "warn!( timeout_ms = refresh_request_timeout.as_millis(), \"MCP OAuth \
      provider refresh timed out; the outcome is unknown and a later serialized retry is permitted\" )" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 255; path = "debug"; text = "debug!(\"persisting refreshed MCP OAuth credentials to the resolved \
      store\")" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 264; path = "warn"; text = "warn!( \"failed to persist refreshed MCP OAuth credentials; returning \
      the error and restoring the previous in-process credentials\" )" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 285; path = "debug"; text = "debug!(\"persisted refreshed MCP OAuth credentials and completed \
      the transaction\")" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 330; path = "debug"; text = "debug!(\"adopting new MCP OAuth credentials after a failed refresh\")" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 337; path = "warn"; text = "warn!(\"MCP OAuth access token is expired and refresh failed; reauthorization \
      required\")" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 78; path = "warn"; text = "warn!(\"MCP OAuth preparation failed\")" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 173; path = "warn"; text = "warn!(\"MCP OAuth access-token operation failed\")" };
  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 213; path = "tracing::debug"; text = "tracing::debug!( target: LOCK_CONTENTION_EVENT_TARGET, store = %store, \
      lock_path = %path.display(), \"waiting for another process to finish updating MCP OAuth store state\" \
      )" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 81; path = "futures::poll"; text = "futures::poll!(&mut mutation)" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 90; path = "futures::poll"; text = "futures::poll!(&mut contender)" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 318; path = "futures::poll"; text = "futures::poll!(&mut mutation)" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 325; path = "futures::poll"; text = "futures::poll!(&mut contender)" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1414; path = "tokio::try_join"; text = "tokio::try_join!( runtime.refresh_access_token(&rejected), runtime.refresh_access_token(&rejected), \
      )" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1460; path = "futures::poll"; text = "futures::poll!(refresh.as_mut())" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 76; path = "tokio::select"; text = "tokio::select! { callback = &mut flow.rx => callback.context(\"OAuth \
      callback was cancelled\"), input = read_callback(authorization_url.clone()) => { parse_callback_url(&input?, \
      &flow.redirect_uri, &authorization_url) } }" };
  { source = "rmcp-client/src/oauth_refresh_telemetry.rs"; line = 18; path = "tracing::info"; text = "tracing::info!( target: \"codex_otel.mcp_oauth\", parent: None, pid \
      = std::process::id(), event.name = \"codex.mcp.oauth.shutdown\", reason, )" };
  { source = "rmcp-client/src/oauth_refresh_telemetry.rs"; line = 28; path = "tracing::info"; text = "tracing::info!( target: \"codex_otel.mcp_oauth\", parent: None, pid \
      = std::process::id(), event.name = \"codex.mcp.oauth.refresh\", attempt = task.map(tracing::field::display), \
      stage, trace_id = (stage == \"request\").then(codex_otel::current_span_trace_id).flatten(), )" };
  { source = "rmcp-client/src/ordered_byte_transport_tests.rs"; line = 43; path = "futures::poll"; text = "futures::poll!(second.as_mut())" };
  { source = "rmcp-client/src/ordered_byte_transport_tests.rs"; line = 45; path = "futures::poll"; text = "futures::poll!(second.as_mut())" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 56; path = "tracing::debug"; text = "tracing::debug!(\"Resolved {program:?} to {resolved:?}\")" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 60; path = "tracing::debug"; text = "tracing::debug!(\"Failed to resolve {program:?}: {e}. Using original \
      path\")" };
  { source = "rmcp-client/src/request_cancellation.rs"; line = 58; path = "tokio::select"; text = "tokio::select! { biased; () = cancellation.cancelled() => return \
      Err(ServiceError::Cancelled { reason: None }), result = peer.send_request_with_option(request, options) \
      => result?, }" };
  { source = "rmcp-client/src/request_cancellation.rs"; line = 64; path = "tokio::select"; text = "tokio::select! { biased; // Arm task cancellation before the worker \
      finishes. The caller may // never poll the join handle again after the server accepts the job. result \
      = handle.await_response() => result.map(on_response), () = cancellation.cancelled() => { notify_cancelled(peer, \
      id).await; Err(ServiceError::Cancelled { reason: None }) } }" };
  { source = "rmcp-client/src/request_cancellation.rs"; line = 107; path = "tokio::select"; text = "tokio::select! { biased; result = on_drop => if result.is_err() { \
      return; }, () = scope.cancellation.cancelled() => {} }" };
  { source = "rmcp-client/src/request_input.rs"; line = 194; path = "tokio::select"; text = "tokio::select! { biased; () = wait_for_close(service) => return Err(ServiceError::TransportClosed), \
      responses = responses => responses?, }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 365; path = "tokio::pin"; text = "tokio::pin!(operation)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 369; path = "tokio::select"; text = "tokio::select! { result = &mut operation => return Ok(result), changed \
      = pause_state.changed() => { if changed.is_err() { return time::timeout(remaining, operation).await.map_err(|_| \
      ()); } let _paused = *pause_state.borrow_and_update(); } }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 382; path = "tokio::select"; text = "tokio::select! { result = &mut operation => return Ok(result), _ \
      = time::sleep(remaining) => { return Err(()); } changed = pause_state.changed() => { if changed.is_err() \
      { return time::timeout(remaining, operation).await.map_err(|_| ()); } if *pause_state.borrow_and_update() \
      { remaining = remaining.saturating_sub(active_start.elapsed()); if remaining.is_zero() { return Err(()); \
      } } } }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 923; path = "warn"; text = "warn!(\"failed to persist OAuth tokens after initialize: {error}\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1698; path = "warn"; text = "warn!(\"failed to terminate MCP stdio server process: {error}\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1739; path = "warn"; text = "warn!(\"failed to persist OAuth tokens: {error}\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1867; path = "warn"; text = "warn!( \"failed to read tokens for server `{oauth_server_name}`: \
      {err}\" )" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1917; path = "warn"; text = "warn!( \"OAuth metadata discovery is unavailable for MCP server `{server_name}`; \
      falling back to stored bearer token authentication\" )" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2166; path = "warn"; text = "warn!( \"failed to persist OAuth tokens after failed initialize: \
      {persist_error}\" )" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2311; path = "tracing::error"; text = "tracing::error!(server = ?server_name, operation = label, \"MCP operation \
      failed during session recovery\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2361; path = "warn"; text = "warn!( attempt = attempt + 1, max_attempts = STREAMABLE_HTTP_RETRY_DELAYS_MS.len() \
      + 1, delay_ms = delay.as_millis(), error = %error, \"streamable HTTP MCP tools/list failed with a retryable \
      error; retrying\" )" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2504; path = "warn"; text = "warn!(\"failed to persist OAuth tokens after session recovery: {error}\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2581; path = "warn"; text = "warn!( \"stored OAuth refresh credentials could not be bound to their \
      issuer for MCP server `{server_name}`; using the stored access token without refresh\" )" };
  { source = "rmcp-client/src/session_expiry_transport.rs"; line = 88; path = "warn"; text = "warn!(\"timed out closing expired MCP session\")" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 413; path = "warn"; text = "warn!(\"Failed to kill MCP process group {pid}: {error}\")" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 507; path = "warn"; text = "warn!(\"Windows MCP process job containment unavailable: {error}\")" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 532; path = "warn"; text = "warn!( \"Windows MCP process job containment failed; retrying without \
      it: {error}\" )" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 568; path = "warn"; text = "warn!(\"Windows MCP process handle unavailable: {error}\")" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 594; path = "tokio::pin"; text = "tokio::pin!(drain_deadline)" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 597; path = "tokio::select"; text = "tokio::select! { biased; _ = &mut drain_deadline, if draining => \
      break, _ = stop_rx.changed(), if !draining => { draining = true; drain_deadline.as_mut().reset( Instant::now() \
      + STDERR_READER_DRAIN_GRACE_PERIOD ); } line = reader.next_segment() => { match line { Ok(Some(line)) \
      => { let line = line.strip_suffix(b\"\\r\").unwrap_or(&line); info!( \"MCP server stderr ({program_name}): \
      {}\", String::from_utf8_lossy(line) ); } Ok(None) => break, Err(error) => { warn!(\"Failed to read \
      MCP server stderr ({program_name}): {error}\"); break; } } }, }" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 610; path = "info"; text = "info!( \"MCP server stderr ({program_name}): {}\", String::from_utf8_lossy(line) \
      )" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 617; path = "warn"; text = "warn!(\"Failed to read MCP server stderr ({program_name}): {error}\")" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 703; path = "warn"; text = "warn!(\"Failed to terminate MCP process group {pid}: {error}\")" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 747; path = "warn"; text = "warn!(\"Failed to terminate Windows MCP process: {error}\")" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 844; path = "warn"; text = "warn!( \"Could not schedule remote MCP server process termination \
      on drop ({}): no Tokio runtime is available\", self.program_name )" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 853; path = "warn"; text = "warn!( \"Failed to terminate remote MCP server process on drop ({program_name}): \
      {error}\" )" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 119; path = "warn"; text = "warn!( attempt = attempt + 1, max_attempts = retry_delays_ms.len() \
      + 1, delay_ms, error = %error, \"streamable HTTP MCP initialize failed with a retryable error; retrying\" \
      )" };
  { source = "rmcp-client/src/tool_input_tests.rs"; line = 66; path = "tokio::pin"; text = "tokio::pin!(call)" };
  { source = "rmcp-client/src/tool_input_tests.rs"; line = 67; path = "tokio::select"; text = "tokio::select! { result = &mut call => panic!(\"tool completed before \
      input: {result:?}\"), request = timeout(Duration::from_secs(/*secs*/ 5), server.receive()) => request?, \
      }" };
  { source = "rmcp-client/src/tool_input_tests.rs"; line = 90; path = "tokio::select"; text = "tokio::select! { result = &mut call => panic!(\"tool completed before \
      prompting: {result:?}\"), reply = timeout(Duration::from_secs(/*secs*/ 5), route_rx.recv()) => reply?.unwrap(), \
      }" };
  { source = "rmcp-client/src/tool_task.rs"; line = 266; path = "tokio::select"; text = "tokio::select! { biased; () = shutdown.cancelled() => {} result = \
      self.drive(timeout, on_progress) => return result, () = request_input::wait_for_close(&service) => \
      {} }" };
  { source = "rmcp-client/src/tool_task.rs"; line = 333; path = "tokio::pin"; text = "tokio::pin!(poll)" };
  { source = "rmcp-client/src/tool_task.rs"; line = 334; path = "tokio::select"; text = "tokio::select! { result = &mut poll => result?, done = ready => { \
      done?; poll.await? } }" };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 75; path = "tokio::pin"; text = "tokio::pin!(result)" };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 77; path = "futures::poll"; text = "futures::poll!(&mut result)" };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 82; path = "tokio::select"; text = "tokio::select! { early = &mut result => panic!(\"poll finished before \
      the write: {early:?}\"), byte = server.read_u8() => { byte?; } }" };
  { source = "rmcp-client/src/trace_context.rs"; line = 135; path = "tracing::info_span"; text = "tracing::info_span!(\"mcp.http.request\", mcp.method = method)" };
  { source = "rmcp-client/src/user_verification.rs"; line = 104; path = "tracing::warn"; text = "tracing::warn!(\"user-verification acceptance omitted a valid proof; \
      cancelling\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 88; path = "tokio::select"; text = "tokio::select! { result = &mut initialize => panic!(\"client initialized \
      before handshake: {result:?}\"), request = timeout(Duration::from_secs(5), server.receive()) => request?, \
      }" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 119; path = "futures::poll"; text = "futures::poll!(call.as_mut())" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 144; path = "tokio::select"; text = "tokio::select! { result = &mut next => panic!(\"tool completed before \
      response: {result:?}\"), request = timeout(Duration::from_secs(5), server.receive()) => request?, }" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 174; path = "tokio::join"; text = "tokio::join!( client.initialize( ClientConfig::default(), Some(Duration::from_secs(5)), \
      Box::new(|_, _| panic!(\"unexpected startup elicitation\")), ), async { let Some(ClientJsonRpcMessage::Request(request)) \
      = server.receive().await else { anyhow::bail!(\"expected discovery\"); }; assert!(matches!(request.request, \
      ClientRequest::DiscoverRequest(_))); let result = DiscoverResult::from_server_info( vec![ProtocolVersion::V_2026_07_28], \
      InitializeResult::default(), ); server .send(ServerJsonRpcMessage::response( ServerResult::DiscoverResult(result), \
      request.id, )) .await?; anyhow::Ok(()) }, )" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 215; path = "tokio::select"; text = "tokio::select! { result = &mut pending => panic!(\"request completed \
      before a response: {result:?}\"), message = timeout(Duration::from_secs(5), server.receive()) => message?, \
      }" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 661; path = "tokio::join"; text = "tokio::join!( ElicitationTestServer.serve(stream), client.initialize( \
      ClientConfig::default().with_protocol_version(ProtocolVersion::V_2025_06_18), Some(LIFECYCLE_TIMEOUT), \
      Box::new(|_, _| Box::pin(async { anyhow::bail!(\"unexpected elicitation\") })), ), )" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 690; path = "futures::poll"; text = "futures::poll!(recovery.as_mut())" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 692; path = "futures::poll"; text = "futures::poll!(shutdown.as_mut())" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 696; path = "futures::poll"; text = "futures::poll!(recovery.as_mut())" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 738; path = "futures::poll"; text = "futures::poll!(persistence.as_mut())" };
  { source = "rmcp-client/src/utils.rs"; line = 115; path = "tracing::warn"; text = "tracing::warn!(\"invalid HTTP header name `{name}`: {err}\")" };
  { source = "rmcp-client/src/utils.rs"; line = 122; path = "tracing::warn"; text = "tracing::warn!(\"invalid HTTP header value for `{name}`: {err}\")" };
  { source = "rmcp-client/src/utils.rs"; line = 140; path = "tracing::warn"; text = "tracing::warn!(\"invalid HTTP header name `{name}`: {err}\")" };
  { source = "rmcp-client/src/utils.rs"; line = 148; path = "tracing::warn"; text = "tracing::warn!( \"invalid HTTP header value read from {env_var} for \
      `{name}`: {err}\" )" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 440; path = "tokio::select"; text = "tokio::select! { result = &mut pending => anyhow::bail!(\"unexpected \
      completion: {result:?}\"), result = tokio::time::timeout(timeout, polled.notified()) => result?, }" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 503; path = "tokio::select"; text = "tokio::select! { result = call(&client) => anyhow::bail!(\"unexpected \
      completion: {result:?}\"), result = tokio::time::timeout(Duration::from_secs(/*secs*/ 5), polled.notified()) \
      => result?, }" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 555; path = "tokio::join"; text = "tokio::join!(call, shutdown)" };
]
