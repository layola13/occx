(* Completeness deepening round 78 (2026-12-26, tools
   line): body-level remaining method-call let
   bindings -- the method-call forms the earlier
   receiver, pattern and zero-argument partitions
   deferred: [let <pattern> =
   <receiver>.<method>(<args>);] and its fallible
   form [<receiver>.<method>(<args>)?;], 441
   occurrences in all (see
   codex_body_let_remaining_method_call_semantics
   for the census definition, the 64,250
   primary-lens total and the shared semantic core).
   This module bodies codex-mcp 59 occurrences
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind, context (what
   immediately precedes the binding), terminator
   ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let
   them swallow code), in source order.  ococ
   overlap: OCaml method invocation is object
   dispatch with no Rust receiver-resolution or [?]
   propagation surface to reuse; registered only, no
   replacement.  *)

open Codex_body_let_remaining_method_call_semantics

let bodied_occurrences = 59

let all_occurrences : remaining_method_call_let list =
  [
    { source = "codex-mcp/src/auth.rs"; line = 165;
      end_line = 165;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let factory = \
      selected.bind_http_client_factory(context.http_client_factory())?;" };
    { source = "codex-mcp/src/auth.rs"; line = 188;
      end_line = 188;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let factory = \
      selected.bind_http_client_factory(self.http_client_factory.clone())?;" };
    { source = "codex-mcp/src/auth_elicitation.rs"; line = 69;
      end_line = 71;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let connector_id = connector_id .map(str::trim) \
      .filter(|connector_id| !connector_id.is_empty())?;" };
    { source = "codex-mcp/src/auth_elicitation.rs"; line = 117;
      end_line = 124;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let auth_failure = result .meta .as_ref()? .as_object()? \
      .get(MCP_TOOL_CODEX_APPS_META_KEY)? .as_object()? \
      .get(CONNECTOR_AUTH_FAILURE_META_KEY)? .as_object()?;" };
    { source = "codex-mcp/src/auth_tests.rs"; line = 64;
      end_line = 65;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let payload = \
      base64::engine::general_purpose::URL_SAFE_NO_PAD.encode(claims.to_string());" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 264;
      end_line = 264;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let old_root = AbsolutePathBuf::current_dir()?.join(\"old\");" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 465;
      end_line = 472;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let refresh = step.tool_catalog.refresh( || async { \
      Ok((step.step.tools().to_vec(), None, ())) }, || { \
      validation_reached.store(true, Ordering::SeqCst); Some(()) }, |_, _, \
      ()| {}, );" };
    { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 154;
      end_line = 154;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let pointer = schema_ref.strip_prefix(\"#/\")?;" };
    { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 156;
      end_line = 156;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let first_segment = segments.next()?.replace(\"~1\", \
      \"/\").replace(\"~0\", \"~\");" };
    { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 157;
      end_line = 157;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut referenced_schema = root_schema.get(&first_segment)?;" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 565;
      end_line = 565;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let registration = config.mcp_server_catalog.server(&server_key);" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 708;
      end_line = 717;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let context = codex_apps_tools_cache.context( \
      ConnectorRuntimeIdentity { codex_home: codex_home.clone(), key: \
      codex_apps_tools_cache_key.clone(), }, Some(AppsMcpConfig { server: \
      configured_config.clone(), client_scope: scope.to_string(), }), )?;" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 814;
      end_line = 814;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let environment = resolved_environment.as_ref().ok()?;" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 821;
      end_line = 828;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut context = tool_catalog_cache.context( &server_name, \
      &configured_config, &runtime_context, environment.as_ref(), \
      (&client_elicitation_capability, &client_mcp_extensions), \
      Some((&connection_identity, cache_mode, server.is_agent_plugin())), \
      )?;" };
    { source = "codex-mcp/src/connection_manager/resources.rs"; line = 203;
      end_line = 205;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let view = self .servers \
      .get(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME))?;" };
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 123;
      end_line = 123;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let spans = exported.get_finished_spans()?;" };
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 191;
      end_line = 191;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let spans = exported.get_finished_spans()?;" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 208;
      end_line = 208;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let startup_pending = \
      !client.startup_complete.load(Ordering::Acquire);" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 238;
      end_line = 242;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let startup_complete = view .connection .client .startup_complete \
      .load(Ordering::Acquire);" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 260;
      end_line = 260;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let revision = view.cached_tool_revision()?;" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 346;
      end_line = 350;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let startup_complete = view .connection .client .startup_complete \
      .load(Ordering::Acquire);" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 549;
      end_line = 553;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let startup_pending = !view .connection .client .startup_complete \
      .load(Ordering::Acquire);" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 761;
      end_line = 761;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut client = view.connection.client.ready_client()?;" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1025;
      end_line = 1032;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let client = async move { started_tx.send(()).expect(\"signal client \
      startup\"); release_rx.await.expect(\"release client startup\"); \
      startup_complete_for_client.store(true, \
      std::sync::atomic::Ordering::Release); Ok(client) } .boxed() \
      .shared();" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3375;
      end_line = 3386;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let pending_client = async move { \
      startup_started.send(()).expect(\"signal client startup\"); \
      startup_released.await.expect(\"release client startup\"); \
      startup_complete_for_client.store(true, \
      std::sync::atomic::Ordering::Release); \
      Ok(create_test_managed_client(vec![create_test_tool( \
      CODEX_APPS_MCP_SERVER_NAME, \"client_local_tool\", )]) .await) } \
      .boxed() .shared();" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4683;
      end_line = 4689;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let pending_client = async move { let _ = started_tx.send(()); \
      cancel_token_for_startup.cancelled().await; \
      Err(StartupOutcomeError::Cancelled) } .boxed() .shared();" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4732;
      end_line = 4739;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let blocking_client = async move { let _ = started_tx.send(()); \
      release_for_client.notified().await; let _ = completed_tx.send(()); \
      Err(StartupOutcomeError::Cancelled) } .boxed() .shared();" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7390;
      end_line = 7395;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let sender = previous.elicitation_requests.make_sender( \
      McpServerKey::unscoped(\"docs\"), \"docs\".to_string(), \
      Some(tx_event), &ClientMcpExtensions::default(), );" };
    { source = "codex-mcp/src/connection_pool.rs"; line = 448;
      end_line = 459;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let opened = async move { client .send_custom_request( \
      \"codex/connection/open\", Some(serde_json::json!({\"leaseId\": \
      id})), ) .await .map(|_| ()) .map_err(StartupOutcomeError::from) } \
      .boxed() .shared();" };
    { source = "codex-mcp/src/connection_pool_tests.rs"; line = 782;
      end_line = 784;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let call = first .tool_catalog .run_with_snapshot(&before, async \
      |_permit| release_call.notified().await);" };
    { source = "codex-mcp/src/ema_account.rs"; line = 96;
      end_line = 96;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let tokens = auth.get_token_data().ok()?;" };
    { source = "codex-mcp/src/ema_token_source.rs"; line = 128;
      end_line = 132;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let rejected = self .auth .config .ema_state \
      .requires_sign_in(&self.registration, lease.tokens());" };
    { source = "codex-mcp/src/mcp/mod.rs"; line = 513;
      end_line = 515;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let server_key = config .mcp_server_catalog \
      .resolve_server_key(server, environment_id);" };
    { source = "codex-mcp/src/parent_socket.rs"; line = 70;
      end_line = 70;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let id = env.get(\"CODEX_MCP_PARENT_BINDING_ID\")?;" };
    { source = "codex-mcp/src/parent_socket.rs"; line = 76;
      end_line = 76;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let binding = matches.next()?;" };
    { source = "codex-mcp/src/resource_client.rs"; line = 363;
      end_line = 365;
      pattern_kind = "tuple";
      context = "block-head";
      terminator = "semicolon";
      text = "let (connections, _) = self .runtime \
      .latest_connections_for_event_server(CODEX_APPS_MCP_SERVER_NAME)?;" };
    { source = "codex-mcp/src/resource_client.rs"; line = 395;
      end_line = 397;
      pattern_kind = "tuple";
      context = "block-head";
      terminator = "semicolon";
      text = "let (connections, cancel_event_streams_on_server_removal) = self \
      .runtime \
      .latest_connections_for_event_server(CODEX_APPS_MCP_SERVER_NAME)?;" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 215;
      end_line = 269;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let attempt = async move { let started_at = Instant::now(); let \
      result = (reconnect.factory)().await; let duration_ms = \
      elapsed_ms(started_at); let startup_status_context = \
      reconnect.startup_status_context.clone(); let recovered = { let mut \
      state = reconnect .state .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); \
      state.reconnect_in_flight = None; match &result { Ok(client) => { \
      state.current_client = Some(client.clone()); state.last_error = \
      None; state.consecutive_failures = 0; state.retry_not_before = None; \
      true } Err(error) => { state.last_error = Some(error.clone()); \
      state.consecutive_failures = \
      state.consecutive_failures.saturating_add(1); let retry_after = \
      reconnect_backoff(state.consecutive_failures); \
      state.retry_not_before = Some(TokioInstant::now() + retry_after); \
      warn!( error = %error, retry_after_ms = retry_after.as_millis(), \
      \"Apps MCP startup reconnect failed; continuing with cached tools\" \
      ); false } } }; if recovered && let Some(context) = \
      startup_status_context { let _ = context .tx_event .send(Event { id: \
      context.submit_id, msg: \
      EventMsg::McpStartupUpdate(McpStartupUpdateEvent { server: \
      context.server_key.name().to_owned(), environment_id: context \
      .server_key .scoped_environment_id() .map(str::to_owned), status: \
      McpStartupStatus::Ready, duration_ms: Some(duration_ms), }), }) \
      .await; } result } .boxed() .shared();" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 596;
      end_line = 600;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let startup_warning_emitted = matches!( server.config().transport, \
      McpServerTransportConfig::StreamableHttp { .. } ) .then(|| \
      Arc::new(AtomicBool::new(false)));" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 646;
      end_line = 683;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let client = async move { let attempt = pool .connect( slot, key, \
      server_capabilities, pool_catalog, cancel_token, |cancellation, \
      sharing_declined| { let mut shared_startup = (*startup).clone(); \
      shared_startup.cancel_token = cancellation; shared_startup \
      .start(sharing_declined, None) .boxed() .shared() }, ) .await; let \
      outcome = attempt.result.map(|mut client| { if \
      matches!(client.connection_sharing, ConnectionSharing::Shared(_)) { \
      client.shared_elicitation = \
      Some(Arc::new(startup.elicitation_requests.make_sender( \
      startup.server_key.clone(), startup.server_key.name().to_owned(), \
      startup.tx_event.clone(), &startup.client_mcp_extensions, ))); } \
      client }); if let Some(measurement) = attempt.measurement { let _ = \
      initial_measurement.set(measurement); } startup_complete.store(true, \
      Ordering::Release); outcome } .boxed() .shared();" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 687;
      end_line = 695;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let client = async move { let started_at = Instant::now(); let \
      outcome = startup.await; let _ = \
      initial_measurement.set(StartupMeasurement::new(started_at, \
      &outcome)); outcome } .boxed() .shared();" };
    { source = "codex-mcp/src/runtime.rs"; line = 417;
      end_line = 421;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let origin = self .resource_origins .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) \
      .find_widget(call_id)?;" };
    { source = "codex-mcp/src/runtime.rs"; line = 487;
      end_line = 503;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let ema_auth = (input.config.xaa_enabled && \
      input.mcp_servers.values().any(|server| { server.config().enabled && \
      matches!(server.config().auth, codex_config::McpServerAuth::EmaAuth) \
      })) .then(|| { self.ema_auth .get_or_init(|| { \
      crate::ema_auth::EmaAuth::new( Arc::clone(&input.config), \
      input.auth.as_ref(), input.auth_manager.as_ref(), ) \
      .map_err(Into::into) }) .clone() });" };
    { source = "codex-mcp/src/runtime.rs"; line = 682;
      end_line = 687;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let cached = \
      tracing::info_span!(\"mcp.binding.cache_lock_wait\").in_scope(|| { \
      current .cached_binding .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) });" };
    { source = "codex-mcp/src/runtime.rs"; line = 1098;
      end_line = 1101;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let server_key = current .connections \
      .resolve_tool_call_server(server, tool, environment_id)?;" };
    { source = "codex-mcp/src/runtime.rs"; line = 1429;
      end_line = 1430;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let path = \
      codex_uds::prepare_shared_daemon_socket_directory()?.join(format!(\"desktop-{id}.sock\"));" };
    { source = "codex-mcp/src/runtime/status.rs"; line = 49;
      end_line = 51;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let key = config .mcp_server_catalog .resolve_server_key(server, \
      environment_id);" };
    { source = "codex-mcp/src/runtime/status.rs"; line = 87;
      end_line = 87;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let config = current.config.as_ref()?;" };
    { source = "codex-mcp/src/sandbox_metadata.rs"; line = 62;
      end_line = 62;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let server = config.mcp_server_catalog.server(server_key)?.config();" };
    { source = "codex-mcp/src/sandbox_metadata.rs"; line = 73;
      end_line = 76;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let executable = config .codex_self_exe .as_deref() .filter(|path| \
      path.is_absolute() && path.to_str().is_some())?;" };
    { source = "codex-mcp/src/sandbox_metadata.rs"; line = 89;
      end_line = 91;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let launcher = executable .map(|codex_executable| \
      serde_json::to_value(SandboxLauncher { codex_executable })) \
      .transpose()?;" };
    { source = "codex-mcp/src/server.rs"; line = 312;
      end_line = 321;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let local_stdio_fallback_cwd = (config.is_local_environment() && \
      matches!( config.transport, McpServerTransportConfig::Stdio { cwd: \
      None, .. } | McpServerTransportConfig::StreamableHttp { \
      http_headers_helper: Some(_), .. } )) .then(|| \
      runtime_context.local_process_cwd());" };
    { source = "codex-mcp/src/server.rs"; line = 572;
      end_line = 572;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let parsed = url::Url::parse(url).ok()?;" };
    { source = "codex-mcp/src/tool_catalog_cache.rs"; line = 160;
      end_line = 160;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let snapshot = state.snapshot.as_ref()?;" };
    { source = "codex-mcp/src/tool_catalog_cache.rs"; line = 183;
      end_line = 189;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let cached_deadline = state .optional_startup_deadline \
      .get_or_insert(OptionalStartupDeadline { grace: startup_grace, \
      deadline: default_deadline, });" };
    { source = "codex-mcp/src/trusted_access.rs"; line = 122;
      end_line = 122;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let auth = input.auth.as_ref()?;" };
    { source = "codex-mcp/src/trusted_access.rs"; line = 199;
      end_line = 202;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let expected_account_id = self .auth .get_account_id() \
      .filter(|account_id| !account_id.trim().is_empty())?;" };
    { source = "codex-mcp/src/trusted_access.rs"; line = 203;
      end_line = 205;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let account_id = auth .get_account_id() .filter(|account_id| \
      !account_id.trim().is_empty())?;" };
    { source = "codex-mcp/src/trusted_access.rs"; line = 280;
      end_line = 280;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let program = programs.next()?;" };
  ]
