(* Completeness deepening round 82 (2026-12-26, tools
   line): body-level remaining statement let bindings
   with a computed initializer head -- a closure, a
   top-level operator expression or a macro
   invocation -- the initializer-head shapes the
   earlier call/place/literal/struct/match/await/
   combinator partitions expressly deferred, 510
   occurrences in all (see
   codex_body_let_computed_initializer_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the codex-mcp share: 99 (codex-mcp 99)
   occurrences semantic 1:1, each occurrence a record
   of source, line, end_line, initializer_kind
   ([closure] / [operator] / [macro]), head_leaf (the
   operator symbol, the macro leaf, or [closure]),
   pattern_kind ([ident] / [mut-ident] / [tuple]) and
   statement text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  The initializer evaluates first, in full,
   and the pattern binds only after it completes: a
   closure captures without running its body,
   [&&] / [||] short-circuit closed, a comparison
   binds exactly what the operands decide, a macro
   binds exactly its written arms, and a fallible
   [?] inside any of them propagates before any name
   exists.  ococ overlap: OCaml [let] / [fun] has no
   Rust capture, [move] / [async] closure or
   macro-expansion surface to reuse; registered only,
   no replacement.  *)

open Codex_body_let_computed_initializer_semantics

let bodied_occurrences = 99

let all_occurrences : computed_initializer_let list =
  [
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 159;
      end_line = 162;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let has_windows_path_prefix = matches!( \
      Path::new(&command).components().next(), \
      Some(std::path::Component::Prefix(_)) );" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 165;
      end_line = 168;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let is_bare_command = !command.is_empty() && \
      !command.contains('/') && !command.contains('\\\\') && \
      !has_windows_path_prefix;" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 169;
      end_line = 170;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let is_plugin_relative_command = command.starts_with(\"./\") && \
      is_portable_relative_path(&command);" };
    { source = "codex-mcp/src/auth_tests.rs"; line = 59;
      end_line = 72;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let oauth = |session, token| { let claims = json!({ \"iss\": \
      \"https://auth.openai.com/\", \"session_id\": session, \"jti\": \
      token, \"https://api.openai.com/auth\": {\"user_id\": \
      \"user-a\", \"chatgpt_account_id\": \"workspace-a\"} }); let \
      payload = \
      base64::engine::general_purpose::URL_SAFE_NO_PAD.encode(claims.to_string()); \
      CodexAuth::from_external_chatgpt_tokens( \
      &format!(\"header.{payload}.signature\"), \"workspace-a\", None, \
      ) .unwrap() };" };
    { source = "codex-mcp/src/auth_tests.rs"; line = 158;
      end_line = 167;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let request = || HttpRequestParams { method: \"GET\".into(), \
      url: format!(\"{}/mcp\", server.uri()), headers: Vec::new(), \
      body: None, timeout_ms: Some(1000), redirect_policy: \
      HttpRedirectPolicy::Stop, request_id: \
      \"mcp-policy-test\".into(), stream_response: false, };" };
    { source = "codex-mcp/src/binding.rs"; line = 563;
      end_line = 566;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let admit = move || { let _catalog_permit = &permit; admit() };" };
    { source = "codex-mcp/src/catalog.rs"; line = 574;
      end_line = 577;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let replaces_plugin = matches!(previous, \
      CatalogAction::Register(previous) if matches!(previous.source, \
      McpServerSource::Plugin(_) | McpServerSource::SelectedPlugin(_)) \
      && previous.config.environment_id == \
      registration.config.environment_id);" };
    { source = "codex-mcp/src/catalog.rs"; line = 643;
      end_line = 651;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let persist_disabled_name = \
      key.scoped_environment_id().is_none() && \
      registration.source.disabled_registration_is_name_veto() && \
      !(matches!( registration.source, McpServerSource::Plugin(_) | \
      McpServerSource::SelectedPlugin(_) ) && matches!( \
      registration.config.auth, codex_config::McpServerAuth::EmaAuth \
      ));" };
    { source = "codex-mcp/src/catalog.rs"; line = 688;
      end_line = 691;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let allowed = matches!(&registration.source, \
      McpServerSource::Config) && ema_idp.as_ref().is_some_and(|idp| { \
      registration.config.resolve_ema_registration(idp).is_ok() });" };
    { source = "codex-mcp/src/catalog_tests.rs"; line = 213;
      end_line = 222;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let catalog_for_root = |root| { let mut builder = \
      ResolvedMcpCatalog::builder(); \
      builder.register(McpServerRegistration::from_plugin( \
      \"docs\".to_string(), \
      plugin(\"plugin@test\").with_host_root(root), 0, \
      server(\"https://plugin.example/mcp\"), )); builder.build() };" };
    { source = "codex-mcp/src/client_capabilities.rs"; line = 26;
      end_line = 29;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let network_policy = advertise_network_policy && \
      server.is_some_and(|server| { \
      crate::mcp::is_trusted_chatgpt_mcp_server(&server.config().transport, \
      chatgpt_base_url) });" };
    { source = "codex-mcp/src/client_tool_catalog.rs"; line = 178;
      end_line = 178;
      initializer_kind = "operator";
      head_leaf = "!=";
      pattern_kind = "ident";
      text = "let changed = *tools_version != version;" };
    { source = "codex-mcp/src/client_tool_catalog.rs"; line = 215;
      end_line = 215;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = Instant::now() + timeout;" };
    { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 131;
      end_line = 133;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_object_schema = \
      schema.get(\"type\").and_then(JsonValue::as_str) == \
      Some(\"object\") || properties.is_some() || \
      schema.contains_key(\"additionalProperties\");" };
    { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 137;
      end_line = 140;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let accepts_additional_properties = !matches!( \
      schema.get(\"additionalProperties\"), \
      Some(JsonValue::Bool(false) | JsonValue::Object(_)) );" };
    { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 205;
      end_line = 206;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_array = object.get(\"type\").and_then(JsonValue::as_str) \
      == Some(\"array\") || object.get(\"items\").is_some();" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 617;
      end_line = 618;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let uses_ema_auth = config.xaa_enabled && \
      matches!(configured_config.auth, McpServerAuth::EmaAuth);" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 660;
      end_line = 664;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let eligible_for_apps_cache = is_host_owned_codex_apps && \
      server.request_hook().is_none() && \
      server.request_auth_provider().is_none() && \
      !server.requires_read_only_mcp_tools() && \
      should_share_codex_apps_tools_cache(&server_name, \
      uses_env_bearer_token);" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 676;
      end_line = 728;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let apps_cache_context = || { if !eligible_for_apps_cache || \
      !codex_apps_tools_cache.is_enabled() { return None; } let mut \
      transport = codex_apps_tools_cache .shares_account_snapshot() \
      .then(|| configured_config.transport.clone()); if let \
      Some(McpServerTransportConfig::StreamableHttp { http_headers: \
      Some(headers), .. }) = &mut transport { headers.retain(|name, _| \
      !name.eq_ignore_ascii_case(\"originator\")); } let mut scope = \
      serde_json::json!([ transport, &configured_config.auth, \
      runtime_auth_mode, \
      protocol_mode.preferred_protocol_version().as_str(), \
      catalog_item_limit, &client_elicitation_capability, \
      client_mcp_extensions .iter() \
      .collect::<std::collections::BTreeMap<_, _>>(), ]); \
      scope.sort_all_objects(); let context = \
      codex_apps_tools_cache.context( ConnectorRuntimeIdentity { \
      codex_home: codex_home.clone(), key: \
      codex_apps_tools_cache_key.clone(), }, Some(AppsMcpConfig { \
      server: configured_config.clone(), client_scope: \
      scope.to_string(), }), )?; if let Some(model) = \
      runtime_context.apps_discovery_model.as_deref() && \
      codex_apps_tools_cache.shares_account_snapshot() && \
      crate::mcp::is_trusted_chatgpt_mcp_server( \
      &configured_config.transport, &config.client.chatgpt_base_url, ) \
      { return Some(context.with_discovery_model(model)); } \
      Some(context) };" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 757;
      end_line = 758;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let discover_local_stdio = config.client.discover_local_stdio && \
      server.can_discover_local_stdio(&server_name, \
      runtime_auth_provider.as_ref());" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 841;
      end_line = 853;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let defer_startup = previous.is_some() && allow_deferred_startup \
      && !tool_plugin_context.is_selected_plugin_server(&server_key) \
      && tool_catalog_cache_context .as_ref() .and_then(|context| { \
      context.current_revision_if(|tools| { tools .iter() .any(|tool| \
      configured_tool_filter.allows(&tool.tool.name)) }) }) \
      .is_some();" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 886;
      end_line = 889;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let pending = \
      !connection.client.startup_complete.load(Ordering::Acquire) && \
      connection.startup_timeout == startup_timeout && \
      !connection.startup_is_dormant() && \
      !connection.client.cancel_token.is_cancelled();" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 946;
      end_line = 947;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let can_reuse = retained_legacy || \
      connection.client.connection_slot.is_some() == \
      connection_pool.is_some();" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 948;
      end_line = 956;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let reusable_pending_startup = connection.identity.as_ref() == \
      Some(&connection_identity) && \
      !connection.client.startup_complete.load(Ordering::Acquire) && \
      connection.startup_timeout == startup_timeout && \
      !connection.startup_is_dormant() && \
      !connection.client.cancel_token.is_cancelled() && \
      previous_view.catalog_item_limit == catalog_item_limit && \
      expected_protocol_mode.is_some() && previous_view.protocol_mode \
      == protocol_mode;" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 1337;
      end_line = 1342;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let legacy_name = |key: McpServerKey| { summary_config \
      .mcp_server_catalog .legacy_server_name(&key) \
      .map(str::to_owned) };" };
    { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 191;
      end_line = 196;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let forged_meta = || { Some(json!({ \
      \"codex/network-policy-meta\": {\"enabled\": true, \"forged\": \
      true}, \"keep\": \"caller metadata\", })) };" };
    { source = "codex-mcp/src/connection_manager/resources.rs"; line = 260;
      end_line = 265;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let response = tokio::select! { biased; _ = \
      self.client.cancel_token.cancelled() => anyhow::bail!(\"Apps \
      startup cancelled\"), Err(error) = self.client.client.clone() => \
      return Err(error.into()), response = request(client, timeout) => \
      response?, };" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 209;
      end_line = 209;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let cache_eligible = startup_pending && \
      view.cached_tool_revision().is_some();" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 210;
      end_line = 214;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let explicitly_required = required_servers.contains(server_name) \
      || (self.is_selected_plugin_server(server_name) && self \
      .plugin_id_for_server(server_name) .is_some_and(|plugin_id| \
      required_plugins.contains(plugin_id)));" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 463;
      end_line = 472;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let must_wait_for_startup = (required && \
      (!view.allows_cached_startup() || !has_cached_tools)) || \
      required_servers .iter() .any(|required| required == \
      server_name) || (self.is_selected_plugin_server(server_name) && \
      self .plugin_id_for_server(server_name) .is_some_and(|plugin_id| \
      required_plugins.contains(plugin_id))) || (server_name.name() == \
      CODEX_APPS_MCP_SERVER_NAME && !has_cached_tools);" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 520;
      end_line = 523;
      initializer_kind = "macro";
      head_leaf = "enabled";
      pattern_kind = "ident";
      text = "let catalog_log_enabled = tracing::enabled!( target: \
      \"codex_otel.trace_safe\", tracing::Level::INFO );" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 557;
      end_line = 559;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let accepts_cached_catalog = view.startup_readiness == \
      McpStartupReadiness::Catalog || \
      (view.connection.client.is_codex_apps_mcp_server && \
      !view.connection.client.cancel_token.is_cancelled());" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 806;
      end_line = 806;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let unavailable = || \
      advertised_tool.unavailable_to_model_error();" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 769;
      end_line = 769;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let configured = |config| \
      crate::McpServerRegistration::from_config(name.to_string(), \
      config);" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 988;
      end_line = 989;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let expected = |status| \
      HashMap::from([(McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \
      status)]);" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1395;
      end_line = 1404;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let response = tokio::select! { biased; event = rx_event.recv() \
      => { panic!(\"elicitation unexpectedly reached the user: \
      {event:?}\"); } response = sender( NumberOrString::Number(1), \
      codex_rmcp_client::Elicitation::Mcp(elicitation), ) => \
      response.expect(\"elicitation should be declined\"), };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1439;
      end_line = 1454;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let response = tokio::select! { biased; event = rx_event.recv() \
      => { panic!(\"user-input form unexpectedly reached the user: \
      {event:?}\"); } response = sender( NumberOrString::Number(1), \
      codex_rmcp_client::Elicitation::Mcp( \
      ElicitRequestParams::FormElicitationParams { meta: None, \
      message: \"What should I say?\".to_string(), requested_schema: \
      requested_user_input_schema(), }, ), ) => \
      response.expect(\"restricted user-input request should \
      decline\"), };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1527;
      end_line = 1537;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let request = tokio::select! { event = rx_event.recv() => { let \
      EventMsg::ElicitationRequest(request) = \
      event.expect(\"user-input event\").msg else { panic!(\"expected \
      MCP user-input elicitation\"); }; request } response = &mut \
      pending => { panic!(\"user input resolved without reaching the \
      user: {response:?}\"); } };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2098;
      end_line = 2098;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let namespace_len = namespace.len() + \"__\".len();" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2937;
      end_line = 2942;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let prepared = tokio::select! { result = \
      manager.prepare_app_hook_call(Arc::clone(&config), \
      \"calendar.read_context\") => { result.expect(\"prepare the \
      current Apps call\") } _ = &mut started => panic!(\"App hook \
      preparation started an unrelated server\"), };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3111;
      end_line = 3119;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let replace_environment = |url: &str| { environment_manager \
      .upsert_environment( \"remote\".to_string(), url.to_string(), \
      None, ) .expect(\"replace environment\"); };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3128;
      end_line = 3133;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let resolve_environment = || { runtime_context \
      .resolve_server_environment(\"docs\", &config) .expect(\"resolve \
      environment\") .expect(\"remote environment\") };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3134;
      end_line = 3148;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let cache_context = |environment: \
      &Arc<codex_exec_server::Environment>| { cache .context( \
      \"docs\", &config, &runtime_context, Some(environment), ( \
      &ElicitationCapability::default(), \
      &ClientMcpExtensions::default(), ), None, ) .expect(\"cache \
      context\") };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3248;
      end_line = 3264;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let context = |config: &McpServerConfig, identity: \
      &McpServerConnectionIdentity| { cache.context( \"docs\", config, \
      &runtime_context, None, ( &ElicitationCapability::default(), \
      &ClientMcpExtensions::default(), ), Some(( identity, \
      crate::McpProtocolMode::Legacy, false, )), ) };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3841;
      end_line = 3867;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let create_connection_set = || { let mut manager = \
      McpConnectionSet::new_uninitialized( &approval_policy, \
      &permission_profile, true, ); manager.insert_test_client( \
      \"pending\", AsyncManagedClient { ema_auth: None, client: \
      futures::future::pending::<Result<ManagedClient, \
      StartupOutcomeError>>() .boxed() .shared(), \
      is_codex_apps_mcp_server: false, server_capabilities: \
      Arc::new(std::sync::Mutex::new(None)), cached_server_info: None, \
      codex_apps_tools_cache_context: None, \
      tool_catalog_cache_context: Some(cache_context.clone()), \
      startup_complete: Arc::new(AtomicBool::new(false)), \
      startup_warning_emitted: None, connection_slot: None, \
      startup_reconnect: None, cancel_token: CancellationToken::new(), \
      }, ); Arc::new(manager) };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3938;
      end_line = 3938;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline_after_publication = tokio::time::Instant::now() + \
      Duration::from_secs(1);" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3990;
      end_line = 4002;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let catalog = |mode| { cache.context( \"pending\", \
      &server_config, &runtime_context, None, ( \
      &ElicitationCapability::default(), \
      &ClientMcpExtensions::default(), ), Some((&identity, mode, \
      false)), ) };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5532;
      end_line = 5550;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let connection_identity = |keyring_backend_kind| { \
      McpServerConnectionIdentity::new( \"fake-first-party\", \
      remote_server, None, OAuthCredentialsStoreMode::File, \
      keyring_backend_kind, McpOAuthRefreshMode::Legacy, \
      &resolved_environment, &runtime_context, None, None, \
      Some(&hosted_auth), None, ElicitationCapability::default(), \
      ClientMcpExtensions::default(), None, ) };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6768;
      end_line = 6777;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let rebind = || { reconciled.rebind_catalog( \
      Arc::clone(&new_step.catalog), &revisions, new_step.config(), \
      new_step.plugins_available(), &[], &required_plugins, ) };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6787;
      end_line = 6787;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "mut-ident";
      text = "let mut scan = \
      std::pin::pin!(reconciled.stable_catalog_revisions(&[], \
      &required_plugins));" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7023;
      end_line = 7052;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let identity = |oauth: serde_json::Value| { let config: \
      McpServerConfig = serde_json::from_value(serde_json::json!({ \
      \"url\": \"http://127.0.0.1:1\", \"http_headers\": \
      authorization.map(|value| HashMap::from([ (\"Authorization\", \
      value) ])), \"oauth\": oauth })) .expect(\"valid OAuth \
      configuration\"); let debug = format!(\"{config:?}\"); \
      assert!(!debug.contains(\"old-secret\")); \
      assert!(!debug.contains(\"new-secret\")); \
      McpServerConnectionIdentity::new( \"docs\", \
      &EffectiveMcpServer::from_host_config(config), None, \
      OAuthCredentialsStoreMode::File, AuthKeyringBackendKind::Direct, \
      McpOAuthRefreshMode::Legacy, &Ok(None), &runtime_context, None, \
      None, None, None, ElicitationCapability::default(), \
      ClientMcpExtensions::default(), None, ) };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7118;
      end_line = 7136;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let identity = |keyring_backend_kind, oauth_refresh_mode| { \
      McpServerConnectionIdentity::new( \"docs\", &server, None, \
      OAuthCredentialsStoreMode::File, keyring_backend_kind, \
      oauth_refresh_mode, &Ok(None), &runtime_context, None, None, \
      None, None, ElicitationCapability::default(), \
      ClientMcpExtensions::default(), None, ) };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7583;
      end_line = 7598;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let with_helper = |granted| { let mut server = config.clone(); \
      let McpServerTransportConfig::StreamableHttp { \
      http_headers_helper, .. } = &mut server.transport else { \
      unreachable!() }; let mut helper = \
      codex_config::McpHttpHeadersHelper::new(\"helper\"); if granted \
      { helper.env_vars = \
      Some(vec![\"HTTPS_PROXY\".to_string().into()]); } \
      *http_headers_helper = Some(helper); server };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7665;
      end_line = 7677;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let config_for_root = |root| { let mut config = \
      crate::mcp::tests::test_mcp_config(codex_home.path().to_path_buf()); \
      let mut catalog = crate::ResolvedMcpCatalog::builder(); \
      catalog.register(crate::McpServerRegistration::from_plugin( \
      \"docs\".to_string(), \
      crate::McpPluginAttribution::new(\"docs@test\".to_string(), \
      \"Docs\".to_string()) .with_host_root(root), 0, \
      server_config.clone(), )); config.mcp_server_catalog = \
      catalog.build(); config };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7717;
      end_line = 7736;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let connection_identity = |auth: &CodexAuth| { let provider = \
      codex_model_provider::auth_provider_from_auth(auth); \
      McpServerConnectionIdentity::new( \"docs\", &server, None, \
      OAuthCredentialsStoreMode::default(), \
      AuthKeyringBackendKind::default(), McpOAuthRefreshMode::Legacy, \
      &Ok(None), &runtime_context, \
      Some(&crate::auth::McpAuthProvider::Credentials(provider)), \
      None, Some(auth), None, ElicitationCapability::default(), \
      ClientMcpExtensions::default(), None, ) };" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7772;
      end_line = 7791;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let connection_identity = |auth: &CodexAuth| { let provider = \
      codex_model_provider::auth_provider_from_auth(auth); \
      McpServerConnectionIdentity::new( CODEX_APPS_MCP_SERVER_NAME, \
      &server, None, OAuthCredentialsStoreMode::default(), \
      AuthKeyringBackendKind::default(), McpOAuthRefreshMode::Legacy, \
      &Ok(None), &runtime_context, \
      Some(&crate::auth::McpAuthProvider::Credentials(provider)), \
      None, Some(auth), None, ElicitationCapability::default(), \
      ClientMcpExtensions::default(), None, ) };" };
    { source = "codex-mcp/src/connection_pool.rs"; line = 282;
      end_line = 286;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let outcome = tokio::select! { outcome = \
      lease.entry.client.clone() => Some(outcome), () = \
      lease.entry.sharing_declined.cancelled(), if role == \
      AcquisitionRole::Joiner => None, () = cancellation.cancelled() \
      => return Err(StartupOutcomeError::Cancelled), };" };
    { source = "codex-mcp/src/connection_pool_tests.rs"; line = 378;
      end_line = 381;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let request = tokio::select! { result = &mut call => \
      panic!(\"call completed without a reply: {result:?}\"), frame = \
      peer.next(\"tools/call\") => frame, };" };
    { source = "codex-mcp/src/connection_pool_tests.rs"; line = 394;
      end_line = 407;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (result, ()) = tokio::join!( other.call_tool( \
      \"test\".into(), None, |_| Ok(None), \
      ToolCallTimeout::Overall(None), || Ok(()), ), async { let \
      request = peer.next(\"tools/call\").await; \
      assert_eq!(request.message[\"params\"][\"_meta\"][LEASE_META_KEY], \
      other_id); request.reply(json!({\"content\": []})); } );" };
    { source = "codex-mcp/src/connection_pool_tests.rs"; line = 617;
      end_line = 669;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let launch = |name| { let launch = startup( \
      ConnectionSharing::Private, Arc::clone(&starts), \
      Arc::clone(&started), Arc::clone(&release), \
      TestServer::default(), ); let callbacks = \
      Arc::clone(&callbacks); let second_callback = \
      Arc::clone(&second_callback); let release_second = \
      Arc::clone(&release_second); move |cancellation, \
      sharing_declined: Option<CancellationToken>| { let startup = \
      launch(cancellation, sharing_declined.clone()); let callbacks = \
      Arc::clone(&callbacks); let second_callback = \
      Arc::clone(&second_callback); let release_second = \
      Arc::clone(&release_second); async move { let mut client = \
      startup.await?; let (negotiation, callback) = \
      SharingNegotiation::new( Box::new(move |_, _| { \
      callbacks.lock().unwrap().push(name); \
      futures::future::ready(Ok(ElicitationResponse { action: \
      ElicitationAction::Decline, content: None, meta: None, })) \
      .boxed() }), sharing_declined.unwrap_or_default(), ); callback( \
      rmcp::model::RequestId::Number(0), Elicitation::OpenAiForm { \
      meta: None, message: \"startup prompt\".to_string(), \
      requested_schema: json!({}), }, ) .await .unwrap(); if name == \
      \"first\" { second_callback.notified().await; } else { \
      second_callback.notify_one(); release_second.notified().await; } \
      client.connection_sharing = \
      negotiation.finish(&ProtocolVersion::V_2026_07_28); Ok(client) } \
      .boxed() .shared() } };" };
    { source = "codex-mcp/src/elicitation.rs"; line = 640;
      end_line = 661;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let should_surface_form_in_full_access = \
      router.full_access_form_input_enabled() && \
      permission_prompt_is_auto_approved && !elicitation .meta() \
      .is_some_and(|meta| meta.contains_key(APPROVAL_KIND_KEY)) && \
      match &elicitation { Elicitation::Mcp( \
      rmcp::model::ElicitRequestParams::FormElicitationParams { \
      requested_schema, .. }, ) => \
      !requested_schema.properties.is_empty(), \
      Elicitation::OpenAiElicitationForm { requested_schema, .. } => \
      requested_schema .get(\"properties\") \
      .and_then(Value::as_object) .is_some_and(|properties| \
      !properties.is_empty()), Elicitation::Mcp(_) | \
      Elicitation::OpenAiForm { .. } | Elicitation::UserVerification { \
      .. } => false, };" };
    { source = "codex-mcp/src/elicitation_tests.rs"; line = 540;
      end_line = 540;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let expected_reviews = requests.len() + 1;" };
    { source = "codex-mcp/src/elicitation_tests.rs"; line = 665;
      end_line = 668;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let explicitly_denied = matches!( policy, \
      AskForApproval::Granular(config) if \
      !config.allows_mcp_elicitations() );" };
    { source = "codex-mcp/src/elicitation_tests.rs"; line = 795;
      end_line = 809;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let attachment = |permissions| { let sandbox = \
      codex_exec_server::FileSystemSandboxContext::from_permission_profile( \
      permissions, \
      codex_utils_path_uri::PathUri::from_host_native_path(std::env::temp_dir()).unwrap(), \
      ); let sandbox = Arc::new(sandbox); [ (\"attached\".to_string(), \
      Arc::clone(&sandbox)), ( \
      codex_config::DEFAULT_MCP_SERVER_ENVIRONMENT_ID.to_string(), \
      sandbox, ), ] };" };
    { source = "codex-mcp/src/ema_auth.rs"; line = 170;
      end_line = 170;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let now_disabled = store_mode == \
      OAuthCredentialsStoreMode::Disabled;" };
    { source = "codex-mcp/src/ema_auth.rs"; line = 173;
      end_line = 173;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let using_account = ready && (was_disabled || \
      self.local_grant.get().is_none());" };
    { source = "codex-mcp/src/ema_token_source.rs"; line = 390;
      end_line = 394;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let result = tokio::select! { biased; () = \
      self.auth.config.mcp_ema_cancellation.cancelled() => \
      Err(EmaAuthFailure::ReauthenticationRequired.into()), result = \
      self.acquire_token() => result, };" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 342;
      end_line = 350;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let has_runtime_auth = matches!(config.auth, \
      McpServerAuth::ChatGpt) && \
      auth.is_some_and(CodexAuth::uses_codex_backend) && matches!( \
      &config.transport, McpServerTransportConfig::StreamableHttp { \
      bearer_token_env_var: None, .. } );" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 562;
      end_line = 565;
      initializer_kind = "macro";
      head_leaf = "anyhow";
      pattern_kind = "ident";
      text = "let provider_error = anyhow!(OAuthProviderError::new( \
      Some(\"invalid_scope\".to_string()), Some(\"scope \
      rejected\".to_string()), ));" };
    { source = "codex-mcp/src/mcp/mod.rs"; line = 887;
      end_line = 887;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let include_server = |key: &McpServerKey| \
      server_keys.contains(key);" };
    { source = "codex-mcp/src/mcp/mod.rs"; line = 888;
      end_line = 916;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let ((server_infos, (tools, tools_errors, tool_list_meta)), \
      resources, resource_templates) = tokio::join!( async { let \
      server_infos = mcp_connection_manager \
      .list_available_server_infos(include_server) .await; let tools = \
      mcp_connection_manager \
      .list_catalogs_with_errors(include_server) .await; \
      (server_infos, tools) }, async { if detail.include_resources() { \
      mcp_connection_manager .list_all_resources(include_server) \
      .await } else { HashMap::new() } }, async { if \
      detail.include_resources() { mcp_connection_manager \
      .list_all_resource_templates(include_server) .await } else { \
      HashMap::new() } }, );" };
    { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 331;
      end_line = 331;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let eligible = name == \"configured\" && xaa_enabled;" };
    { source = "codex-mcp/src/parent_socket_tests.rs"; line = 30;
      end_line = 37;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let plugin = |id: &str, config| { \
      McpServerRegistration::from_plugin( \"server\".to_string(), \
      McpPluginAttribution::new(id.to_string(), \
      \"Plugin\".to_string()), 0, config, ) };" };
    { source = "codex-mcp/src/parent_socket_tests.rs"; line = 38;
      end_line = 51;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let resolve = |runtime: &crate::McpConfig, registrations: \
      Vec<McpServerRegistration>| { let mut builder = \
      ResolvedMcpCatalog::builder(); for registration in registrations \
      { builder.register(registration); } let catalog = \
      builder.build(); effective_mcp_server( runtime, None, \
      catalog.server_by_name(\"server\").unwrap(), ) .unwrap() \
      .parent_socket };" };
    { source = "codex-mcp/src/parent_socket_tests.rs"; line = 76;
      end_line = 76;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let endpoint = |plugin, server, id, path| json!({\"plugin_id\": \
      plugin, \"server_name\": server, \"id\": id, \"path\": path, \
      \"pid\": 1});" };
    { source = "codex-mcp/src/parent_socket_tests.rs"; line = 94;
      end_line = 96;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let resolve = |bindings: &ParentMcpBindings, name| { \
      bindings.for_registration(catalog.server_by_name(name).unwrap()) \
      };" };
    { source = "codex-mcp/src/resource_client.rs"; line = 307;
      end_line = 307;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let catalog = matches!(params.mime_type.as_str(), \"mcp/plugin\" \
      | \"mcp/skill\");" };
    { source = "codex-mcp/src/resource_client.rs"; line = 311;
      end_line = 316;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let list = async move |client: Arc<RmcpClient>, timeout| { \
      client .send_custom_request_with_timeout(\"resources/list\", \
      Some(params), timeout) .await .context(\"resources/list failed \
      for `codex_apps`\") };" };
    { source = "codex-mcp/src/resource_origin.rs"; line = 206;
      end_line = 214;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let origin = |uri: &str| McpResourceOrigin { call_id: \
      call_id.to_owned(), turn_id: turn_id.map(str::to_owned), tool: \
      tool.to_owned(), connector_id: connector_id.to_owned(), link_id: \
      link_id.map(str::to_owned), uri: uri.to_owned(), \
      ambiguous_account, };" };
    { source = "codex-mcp/src/resource_origin.rs"; line = 322;
      end_line = 338;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let call = |id: &str, account: &str| -> anyhow::Result<EventMsg> \
      { Ok(EventMsg::McpToolCallEnd(serde_json::from_value(json!({ \
      \"call_id\": id, \"invocation\": {\"server\": \"codex_apps\", \
      \"tool\": \"export\"}, \"connector_id\": \"app\", \"link_id\": \
      account, \"mcp_app_resource_uri\": \"ui://widget\", \
      \"duration\": {\"secs\": 0, \"nanos\": 0}, \"result\": {\"Ok\": \
      {\"content\": [ {\"type\": \"resource_link\", \"uri\": \
      \"package://one\", \"name\": \"one\"}, {\"type\": \
      \"resource_link\", \"uri\": \"package://two\", \"name\": \
      \"two\"}, {\"type\": \"resource_link\", \"uri\": \
      \"plugin://manifest\", \"name\": \"manifest\"}, {\"type\": \
      \"resource_link\", \"uri\": \"SKILL://example\", \"name\": \
      \"skill\"}, {\"type\": \"text\", \"text\": \"package://other\"} \
      ]}} }))?)) };" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 382;
      end_line = 382;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_codex_apps_mcp_server = server_name == \
      CODEX_APPS_MCP_SERVER_NAME;" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 589;
      end_line = 589;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_codex_apps_mcp_server = server_name == \
      CODEX_APPS_MCP_SERVER_NAME;" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 960;
      end_line = 960;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_codex_apps_mcp_server = server_name == \
      CODEX_APPS_MCP_SERVER_NAME;" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 1073;
      end_line = 1073;
      initializer_kind = "operator";
      head_leaf = "-";
      pattern_kind = "ident";
      text = "let remaining = plugin_names.len() - index - 1;" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 1153;
      end_line = 1154;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let has_connector_metadata = connector_id.is_some() || \
      connector_name.is_some() || connector_description.is_some();" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 1347;
      end_line = 1354;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let server_disables_tool_catalog_cache = initialize_result \
      .capabilities .experimental .as_ref() .and_then(|experimental| \
      experimental.get(MCP_TOOL_CATALOG_CACHE_CAPABILITY)) \
      .and_then(|capability| \
      capability.get(MCP_TOOL_CATALOG_CACHEABLE_PROPERTY)) \
      .and_then(serde_json::Value::as_bool) == Some(false);" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 1596;
      end_line = 1604;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let valid_transport = matches!( &config.transport, \
      McpServerTransportConfig::StreamableHttp { env_http_headers, \
      http_headers_helper: None, http_headers_helper_env_vars: None, \
      .. } if env_http_headers.as_ref().is_none_or(HashMap::is_empty) \
      );" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 1627;
      end_line = 1640;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let authorized_transport = matches!( &config.transport, \
      McpServerTransportConfig::StreamableHttp { bearer_token_env_var: \
      None, http_headers, env_http_headers, http_headers_helper: None, \
      .. } if [http_headers, \
      env_http_headers].into_iter().all(|headers| { \
      headers.as_ref().is_none_or(|headers| { \
      !headers.keys().any(|name| \
      name.eq_ignore_ascii_case(\"authorization\")) }) }) );" };
    { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 47;
      end_line = 96;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let start = |tool_name: &str| { let (publish, mut initialized) = \
      watch::channel(None); let params = StartServerTaskParams { \
      server_key: McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \
      publish_apps: Some(publish), sharing_declined: None, \
      server_capabilities: Arc::default(), is_codex_apps_mcp_server: \
      true, session_tags: Default::default(), startup_timeout, \
      tx_event: None, elicitation_requests: \
      elicitation_requests.clone(), codex_apps_tools_cache_context: \
      Some(cache.clone()), tool_catalog_cache_context: None, \
      tool_catalog_fetch_ticket: None, client_elicitation_capability: \
      ElicitationCapability::default(), client_mcp_extensions: \
      ClientMcpExtensions::default(), auth_changes: None, \
      catalog_item_limit: \
      crate::pagination::MAX_CODEX_APPS_TOOL_CATALOG_ITEMS, }; let \
      tool = create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \
      tool_name).tool; async move { let list_started = \
      Arc::new(Notify::new()); let release_list = \
      Arc::new(Notify::new()); let list_requests = \
      Arc::new(AtomicUsize::new(0)); let client = \
      create_test_apps_client( tool, Some(Arc::clone(&list_started)), \
      Some(Arc::clone(&release_list)), Arc::clone(&list_requests), ) \
      .await?; let mut startup = Box::pin(start_server_task( \
      CODEX_APPS_MCP_SERVER_NAME.into(), client, params, )); \
      tokio::select! { biased; _ = &mut startup => \
      anyhow::bail!(\"startup finished before the listing was \
      released\"), ready = initialized.changed() => ready?, } Ok::<_, \
      anyhow::Error>(AppsStartup { task: tokio::spawn(startup), \
      list_started, release_list, list_requests, }) } };" };
    { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 157;
      end_line = 157;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let interval = DEFAULT_STARTUP_TIMEOUT / 3;" };
    { source = "codex-mcp/src/rmcp_client/managed_client.rs"; line = 65;
      end_line = 65;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "ident";
      text = "let operation = std::pin::pin!(operation);" };
    { source = "codex-mcp/src/rmcp_client/managed_client.rs"; line = 83;
      end_line = 95;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let meta_for_session = |caps: &ServerCapabilities| { let mut \
      meta = meta_for_session(caps)?; if let Some(lease) = \
      self.connection_sharing.server_lease() { \
      meta.get_or_insert_with(|| serde_json::json!({})) \
      .as_object_mut() .ok_or_else(|| anyhow!(\"MCP tool metadata must \
      be an object\"))? .insert( \
      crate::connection_pool::LEASE_META_KEY.to_owned(), \
      serde_json::json!(lease.id), ); } Ok(meta) };" };
    { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 73;
      end_line = 73;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let shown = note.matches('`').count() / 2;" };
    { source = "codex-mcp/src/runtime.rs"; line = 555;
      end_line = 563;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let hosted_event_server_retained = \
      connections.contains_server(CODEX_APPS_MCP_SERVER_NAME) && \
      config .mcp_server_catalog \
      .server(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) \
      .is_some_and(|registration| { registration .source() \
      .is_host_owned_apps(CODEX_APPS_MCP_SERVER_NAME, \
      registration.config()) });" };
    { source = "codex-mcp/src/runtime.rs"; line = 987;
      end_line = 1000;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let validate = || { let publication = self .catalog_publication \
      .lock() .unwrap_or_else(std::sync::PoisonError::into_inner); let \
      auth = auth_changes.as_ref().map(watch::Receiver::borrow); \
      (*publication == generation && Arc::ptr_eq(&self.current.load(), \
      &current) && auth_changes .as_ref() .is_none_or(|changes| \
      matches!(changes.has_changed(), Ok(false)))) \
      .then_some((publication, auth)) };" };
    { source = "codex-mcp/src/server.rs"; line = 250;
      end_line = 254;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let valid_http_header_value = |value: &str| { value .bytes() \
      .all(|byte| byte == b'\\t' || (byte >= b' ' && byte != 0x7f)) };" };
    { source = "codex-mcp/src/server_tests.rs"; line = 193;
      end_line = 208;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let context = |server: &EffectiveMcpServer| { let identity = \
      connection_identity(server, &runtime_context); cache .context( \
      \"docs\", server.config(), &runtime_context, None, ( \
      &ElicitationCapability::default(), \
      &ClientMcpExtensions::default(), ), Some((&identity, \
      McpProtocolMode::Legacy, false)), ) .expect(\"explicit \
      authorization permits catalog caching\") };" };
    { source = "codex-mcp/src/tools.rs"; line = 357;
      end_line = 357;
      initializer_kind = "operator";
      head_leaf = "-";
      pattern_kind = "ident";
      text = "let prefix_len = max_tool_len - suffix.len();" };
    { source = "codex-mcp/src/trusted_access_tests.rs"; line = 621;
      end_line = 648;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (metadata, auth_change) = tokio::join!(context.add_context( \
      None), async { let (requested, release) = \
      client.response_gate.as_ref().expect(\"gated response\"); \
      tokio::time::timeout(Duration::from_secs(5), \
      requested.notified()).await?; { let requests = \
      client.requests.lock().expect(\"inspect request\"); \
      assert_eq!(requests.len(), 1); \
      assert!(requests[0].headers.iter().any(|header| { \
      header.name.eq_ignore_ascii_case(\"chatgpt-account-id\") && \
      header.value == \"account-a\" })); assert_eq!( requests[0] \
      .headers .iter() .any(|header| \
      header.name.eq_ignore_ascii_case(\"x-openai-fedramp\")), \
      request_is_fedramp ); } if let Some(auth) = selected_auth { \
      auth_manager \
      .set_external_auth(Arc::new(StaticExternalAuth(auth))) .await?; \
      } else { auth_manager.clear_external_auth(); } \
      release.notify_one(); Ok::<(), anyhow::Error>(()) });" };
  ]
