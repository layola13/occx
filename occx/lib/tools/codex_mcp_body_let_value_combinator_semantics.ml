(*
   Completeness deepening round 56 (2026-12-25, tools line):
   body-level remaining value-combinator let bindings
   [let <pat> = <expr>.map(f);] / [.and_then(f);] /
   [.unwrap_or(v);] / [.unwrap_or_else(f);] /
   [.unwrap_or_default();] (486 occurrences over 17 of the
   18 owning crates; see
   codex_body_let_value_combinator_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies
   codex-mcp 94 occurrences (test-file 8)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple] / [slice]), tail_kind ([map] / [and_then] /
   [unwrap_or] / [unwrap_or_else] / [unwrap_or_default]),
   context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim
   with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order. ococ overlap: OCaml
   [Option.map] / [Option.bind] / [Option.value] supply
   the same values but there is no method-tail
   combinator grammar, eager [unwrap_or] argument or
   [Default] trait surface; registered only, no
   replacement.
*)

open Codex_body_let_value_combinator_semantics

let bodied_occurrences = 94

let all_occurrences : value_combinator_let list = [
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 217; end_line = 217;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let cwd = cwd.as_deref().unwrap_or(\"${PLUGIN_ROOT}\");" };
  { source = "codex-mcp/src/binding.rs"; line = 515; end_line = 516;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout_deadline = effective_timeout.map(|timeout| \
     tokio::time::Instant::now() + timeout);" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 229; end_line = 251;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = tokio::time::timeout_at(deadline, async { for _ in 0..2 \
     { let revision = notifications.current(); let tools = fetch().await; \
     let mut current = self.current.write().await; if \
     notifications.current() != revision { continue; } let (tools, meta) \
     = tools?; current.source = CatalogSource::Local { tools: \
     tools.into(), meta, }; current.revision += 1; \
     self.listed_notification_revision .store(revision, \
     Ordering::Release); return Ok(()); } bail!(\"MCP tool list changed \
     during catalog refresh\") }) .await .context(\"MCP tool catalog \
     refresh timed out\") .and_then(std::convert::identity);" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 68; end_line = 71;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = tool .input_schema .get(\"properties\") \
     .and_then(JsonValue::as_object);" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 76; end_line = 89;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let optional_fields = properties .and_then(|properties| \
     properties.get(field_name)) .map(|schema| { let schema_info = \
     openai_file_schema_info(schema, tool.input_schema.as_ref()); let mut \
     optional_fields = Vec::new(); if schema_info.accepts_mime_type { \
     optional_fields.push(\"mime_type\".to_string()); } if \
     schema_info.accepts_file_name { \
     optional_fields.push(\"file_name\".to_string()); } optional_fields \
     }) .unwrap_or_default();" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 130; end_line = 130;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let properties = \
     schema.get(\"properties\").and_then(JsonValue::as_object);" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 193; end_line = 197;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut description = object .get(\"description\") \
     .and_then(JsonValue::as_str) .map(str::to_string) \
     .unwrap_or_default();" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 457; end_line = 457;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = previous.map(|state| state.connections);" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 493; end_line = 493;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut servers = retry.map(|set| \
     set.servers.clone()).unwrap_or_default();" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 494; end_line = 494;
    pattern_kind = "mut-ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut event_stream_connection = retry.and_then(|set| \
     set.event_stream_connection.clone());" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 543; end_line = 545;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let static_chatgpt_auth_provider = auth .filter(|auth| \
     auth.uses_codex_backend()) \
     .map(codex_model_provider::auth_provider_from_auth);" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 546; end_line = 553;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let codex_apps_auth_provider = \
     auth_manager.as_ref().and_then(|auth_manager| { auth.filter(|auth| \
     auth.uses_codex_backend()).map(|auth| { \
     codex_model_provider::auth_provider_from_auth_manager( \
     Arc::clone(auth_manager), auth, ) }) });" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 587; end_line = 593;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let host_plugin_root = registration.and_then(|server| match \
     server.source() { McpServerSource::Plugin(plugin) => \
     plugin.host_root(), McpServerSource::SelectedPlugin(_) | \
     McpServerSource::Config | McpServerSource::Compatibility { .. } | \
     McpServerSource::Extension { .. } => None, });" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 638; end_line = 640;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup_timeout = configured_config .startup_timeout_sec \
     .unwrap_or(DEFAULT_STARTUP_TIMEOUT);" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 675; end_line = 675;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime_auth_mode = openai_runtime.map(|(_, mode)| *mode);" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 854; end_line = 854;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let protocol_mode = expected_protocol_mode.unwrap_or(protocol_mode);" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1006; end_line = 1010;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let reason = connection_identity .oauth_credentials() .ok() \
     .flatten() .map(|_| \
     McpStartupFailureReason::ReauthenticationRequired);" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1067; end_line = 1084;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connection_pool = connection_pool.map(|pool| { ( pool.clone(), \
     ConnectionKey { server_name: server_name.clone(), identity: \
     connection_identity.clone(), account: \
     codex_apps_tools_cache_key.clone(), auth_state: \
     auth_manager.as_ref().map(|manager| { ( Arc::clone(manager), \
     *manager.auth_change_state_receiver().borrow(), ) }), \
     startup_timeout, catalog_item_limit, }, ) });" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1133; end_line = 1134;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let legacy_fallback = legacy_to_upgrade .map(|connection| \
     connection.retain_on_failed_discovery(&mut async_managed_client));" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1259; end_line = 1261;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let duration_ms = initial_measurement .get() .and_then(|measurement| \
     measurement.duration_ms_for(&status));" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1692; end_line = 1695;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let permission_profile = self .config .as_ref() .and_then(|config| \
     config.permission_profile_for_server(server_key));" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 144; end_line = 147;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial = apps .codex_apps_tools_cache_context .as_ref() \
     .and_then(ConnectorRuntimeContext::discovery_model);" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 334; end_line = 338;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exposure = self .config .as_ref() .map(|config| \
     config.mcp_server_catalog.exposure()) .unwrap_or_default();" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 524; end_line = 530;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let product_sku = codex_otel::bounded_product_sku(Some( config \
     .apps_mcp_product_sku .as_deref() \
     .unwrap_or(crate::mcp::DEFAULT_CODEX_APPS_MCP_PRODUCT_SKU), )) \
     .unwrap_or(\"unknown\");" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 979; end_line = 983;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exposure = self .config .as_ref() .map(|config| \
     config.mcp_server_catalog.exposure()) .unwrap_or_default();" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1040; end_line = 1044;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fetch_ticket = \
     managed_client.codex_apps_tools_cache_context.as_ref().map( \
     |cache_context| { \
     cache_context.begin_fetch(ConnectorRuntimeFetchSource::HardRefresh) \
     }, );" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6234; end_line = 6238;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let key = mcp_config .mcp_server_catalog \
     .resolve_server_name(server_name) .cloned() .unwrap_or_else(|| \
     McpServerKey::unscoped(server_name));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7197; end_line = 7213;
    pattern_kind = "slice"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [config, refreshed_config] = [McpServerAuth::OAuth, \
     McpServerAuth::ChatGpt].map(|auth| { let mut config = \
     reusable_server_config(\"https://chatgpt.com/backend-api/ps/mcp\"); \
     config.environment_id = \"customer-executor\".to_string(); \
     config.auth = auth; let mut mcp_config = mcp_config.clone(); let mut \
     catalog = crate::ResolvedMcpCatalog::builder(); \
     catalog.register(crate::McpServerRegistration::from_config( \
     \"docs\".to_string(), config, )); mcp_config.mcp_server_catalog = \
     catalog.build(); crate::effective_mcp_servers(&mcp_config, None) \
     .remove(&McpServerKey::unscoped(\"docs\")) .expect(\"configured \
     server should survive auth projection\") .config() .clone() });" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 155; end_line = 155;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let fetch_ticket = cache_context.map(|context| (context, \
     context.begin_fetch()));" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 178; end_line = 181;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut catalog = self .catalog .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 220; end_line = 223;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self .state .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 277; end_line = 281;
    pattern_kind = "tuple"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let (lease, role) = self .acquire(key, &slot, \
     Arc::clone(&capabilities), &cancellation, &start) \
     .or_cancel(&cancellation) .await \
     .unwrap_or(Err(StartupOutcomeError::Cancelled))?;" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 363; end_line = 366;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = slot .state .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 370; end_line = 373;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut entries = self .entries .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 462; end_line = 465;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let owner = self .owner .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 493; end_line = 496;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut owner = self .owner .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 557; end_line = 559;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let callback = callback .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 577; end_line = 580;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut callback = self .callback .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/elicitation.rs"; line = 198; end_line = 202;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self .0 .requests .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/elicitation.rs"; line = 262; end_line = 265;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self .requests .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/elicitation.rs"; line = 503; end_line = 506;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authority = authority .lock() .ok() .and_then(|authority| \
     authority.clone());" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 402; end_line = 408;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let lifecycle = reviewer.as_ref().map(|reviewer| { let \
     active_elicitations = reviewer.active_elicitations.clone(); \
     ElicitationLifecycle::new(move || { active_elicitations.fetch_add( \
     1, Relaxed); LifecycleRegistration(active_elicitations.clone()) }) \
     });" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 585; end_line = 585;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reviewer = response.map(RecordingReviewer::new);" };
  { source = "codex-mcp/src/ema_account.rs"; line = 41; end_line = 44;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut rejected = self .rejected .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 71; end_line = 81;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client_id = account .as_ref() .filter(|lease| { \
     account_grant_is_usable(lease.tokens(), registration.idp()) && !auth \
     .config .ema_state .requires_sign_in(&registration, lease.tokens()) \
     }) .and_then(|lease| lease.tokens().oauth_provenance.as_ref()) \
     .map(|provenance| provenance.client_id.clone());" };
  { source = "codex-mcp/src/event_stream.rs"; line = 79; end_line = 80;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let startup_timeout = connection.server.config().startup_timeout_sec \
     .unwrap_or(DEFAULT_STARTUP_TIMEOUT);" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 215; end_line = 262;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let futures = servers.into_iter().map(|(name, server)| { let \
     account_grant = &account_grant; let name = name.clone(); let \
     redirect_mode = if server.is_agent_plugin() { \
     StreamableHttpRedirectMode::AgentPluginV1 } else { \
     StreamableHttpRedirectMode::Legacy }; let config = \
     server.config().clone(); let has_request_auth_provider = \
     server.request_auth_provider().is_some(); let runtime_context = \
     runtime_context.clone(); async move { if has_request_auth_provider { \
     return ( name, McpAuthStatusEntry { config: Some(config), \
     auth_state: McpAuthState::Unsupported, }, ); } let auth_state = \
     match compute_auth_status( name.name(), &config, store_mode, \
     keyring_backend_kind, auth, auth_manager, account_grant, ema_state, \
     &runtime_context, redirect_mode, ) .await { Ok(status) => status, \
     Err(error) => { warn!(\"failed to determine auth status for MCP \
     server `{name}`: {error:?}\"); McpAuthState::Unknown } }; let entry \
     = McpAuthStatusEntry { config: Some(config), auth_state, }; (name, \
     entry) } });" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 738; end_line = 738;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let product_sku = \
     apps_mcp_product_sku.unwrap_or(DEFAULT_CODEX_APPS_MCP_PRODUCT_SKU);" };
  { source = "codex-mcp/src/pagination.rs"; line = 50; end_line = 52;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let params = cursor.as_ref().map(|next: &String| { \
     PaginatedRequestParams::default().with_cursor(Some(next.clone())) \
     });" };
  { source = "codex-mcp/src/pagination.rs"; line = 76; end_line = 76;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout = \
     overall_timeout.unwrap_or(DEFAULT_MCP_PAGINATION_TIMEOUT);" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 23; end_line = 23;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let cursor = params.and_then(|params| params.cursor);" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 49; end_line = 49;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let cursor = params.and_then(|params| params.cursor);" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 203; end_line = 203;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let cursor = params.and_then(|params| params.cursor);" };
  { source = "codex-mcp/src/resource_client.rs"; line = 284; end_line = 285;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let params = cursor.map(|cursor| \
     PaginatedRequestParams::default().with_cursor(Some(cursor)));" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 199; end_line = 202;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self .state .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 221; end_line = 224;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = reconnect .state .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 383; end_line = 386;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup_timeout = server .config() .startup_timeout_sec \
     .unwrap_or(DEFAULT_STARTUP_TIMEOUT);" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 389; end_line = 391;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let tool_catalog_fetch_ticket = tool_catalog_cache_context .as_ref() \
     .map(McpToolCatalogCacheContext::begin_fetch);" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 592; end_line = 594;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cached_server_info = codex_apps_tools_cache_context .as_ref() \
     .and_then(ConnectorRuntimeContext::cached_server_info);" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 664; end_line = 675;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = attempt.result.map(|mut client| { if \
     matches!(client.connection_sharing, ConnectionSharing::Shared(_)) { \
     client.shared_elicitation = \
     Some(Arc::new(startup.elicitation_requests.make_sender( \
     startup.server_key.clone(), startup.server_key.name().to_owned(), \
     startup.tx_event.clone(), &startup.client_mcp_extensions, ))); } \
     client });" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1034; end_line = 1036;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let meta = meta .into_inner() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1101; end_line = 1106;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let description = tool .tool .description .as_deref() \
     .map(str::trim) .unwrap_or(\"\");" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1331; end_line = 1333;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let connection_sharing = sharing_negotiation .map(|negotiation| \
     negotiation.finish(&initialize_result.protocol_version)) \
     .unwrap_or_default();" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1368; end_line = 1384;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let codex_apps_tools_cache_context = \
     codex_apps_tools_cache_context.map(|context| { if \
     server_disables_tool_catalog_cache { context.without_live_scope() } \
     else { let mut scope = serde_json::json!([ requested_capabilities, \
     initialize_result.protocol_version, initialize_result.capabilities, \
     initialize_result.instructions, initialize_result.server_info, ]); \
     scope.sort_all_objects(); context.with_live_scope(scope.to_string()) \
     } });" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1542; end_line = 1542;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let server_info = server_info.unwrap_or_else(|| \
     Implementation::new(server_name, \"\"));" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1703; end_line = 1707;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env_os = env.map(|env| { env.into_iter() .map(|(key, value)| \
     (key.into(), value.into())) .collect::<HashMap<_, _>>() });" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1726; end_line = 1726;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = \
     cwd.map(codex_utils_path_uri::LegacyAppPathString::into_string);" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1816; end_line = 1822;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let token = resolve_bearer_token( server_name, \
     bearer_token_env_var.as_deref(), server.credential_policy(), ) \
     .map_err(StartupOutcomeError::from)? \
     .map(StreamableHttpBearerToken::Resolved);" };
  { source = "codex-mcp/src/rmcp_client/status.rs"; line = 14; end_line = 17;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let state = reconnect .state .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime.rs"; line = 309; end_line = 312;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut generation = self .catalog_publication .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime.rs"; line = 508; end_line = 508;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_token = auth.as_ref().and_then(|auth| \
     auth.get_token().ok());" };
  { source = "codex-mcp/src/runtime.rs"; line = 564; end_line = 567;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cancellation = self .event_stream_cancellation .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime.rs"; line = 569; end_line = 572;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut superseded = self .superseded_connections .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime.rs"; line = 576; end_line = 579;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let publication = self .catalog_publication .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime.rs"; line = 742; end_line = 745;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut cached = current .cached_binding .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime.rs"; line = 815; end_line = 818;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let pending = self .latest_host_owned_codex_apps_connections() .ok() \
     .and_then(|connections| connections.begin_apps_inventory_wait());" };
  { source = "codex-mcp/src/runtime.rs"; line = 933; end_line = 936;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let generation = self .catalog_publication .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime.rs"; line = 939; end_line = 945;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_changes = current.auth_manager.as_ref().map(|manager| { let \
     mut changes = manager.auth_change_state_receiver(); if \
     !current.auth_matches(manager.auth_cached().as_ref()) { \
     changes.mark_changed(); } changes });" };
  { source = "codex-mcp/src/runtime.rs"; line = 947; end_line = 950;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let publication = self .catalog_publication .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime.rs"; line = 972; end_line = 975;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let generation = self .catalog_publication .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime.rs"; line = 978; end_line = 985;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_changes = current.auth_manager.as_ref().map(|manager| { let \
     mut changes = manager.auth_change_state_receiver(); if \
     !current.auth_matches(manager.auth_cached().as_ref()) { \
     changes.mark_changed(); } changes });" };
  { source = "codex-mcp/src/runtime.rs"; line = 988; end_line = 991;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let publication = self .catalog_publication .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime.rs"; line = 993; end_line = 993;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth = auth_changes.as_ref().map(watch::Receiver::borrow);" };
  { source = "codex-mcp/src/runtime.rs"; line = 1238; end_line = 1241;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let cancellation = self .event_stream_cancellation .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime.rs"; line = 1256; end_line = 1259;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let cancellation = self .event_stream_cancellation .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime.rs"; line = 1280; end_line = 1283;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut cancellation = self .event_stream_cancellation .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "codex-mcp/src/runtime/status.rs"; line = 52; end_line = 60;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = config .mcp_server_catalog .server(&key) \
     .filter(|registration| { expected_registration.is_none_or(|expected| \
     expected == *registration) }) .and_then(|registration| { \
     effective_mcp_server(&config, current.auth.as_ref(), registration) \
     });" };
  { source = "codex-mcp/src/server.rs"; line = 140; end_line = 142;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let version = env .as_ref() .and_then(|env| \
     env.get(\"CODEX_MCP_PROTOCOL_VERSION\"));" };
  { source = "codex-mcp/src/server.rs"; line = 332; end_line = 332;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime_auth_token = runtime_auth.as_ref().and_then(|auth| \
     auth.get_token().ok());" };
  { source = "codex-mcp/src/tool_catalog_cache.rs"; line = 463; end_line = 467;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env = env.as_ref().map(|env| { env.iter() .map(|(key, value)| \
     (key.as_str(), value.as_str())) .collect::<BTreeMap<_, _>>() });" };
  { source = "codex-mcp/src/tools.rs"; line = 133; end_line = 136;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let enabled = cfg .enabled_tools .as_ref() .map(|tools| \
     tools.iter().cloned().collect::<HashSet<_>>());" };
  { source = "codex-mcp/src/tools.rs"; line = 137; end_line = 141;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let disabled = cfg .disabled_tools .as_ref() .map(|tools| \
     tools.iter().cloned().collect::<HashSet<_>>()) .unwrap_or_default();" };
  { source = "codex-mcp/src/trusted_access.rs"; line = 175; end_line = 186;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = tokio::time::timeout(TRUSTED_ACCESS_TIMEOUT, \
     self.fetch_status()) .await .ok() .flatten() .unwrap_or_else(|| { \
     json!({ \"schemaVersion\": 1, \"status\": \"unknown\", \"grants\": \
     [], \"stale\": false }) });" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 83; end_line = 86;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let chunks = self .response_chunks .clone() .unwrap_or_else(|| \
     vec![self.response.clone()]);" };
]
