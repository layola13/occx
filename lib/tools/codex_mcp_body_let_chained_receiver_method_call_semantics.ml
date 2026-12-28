(*
   Completeness deepening round 70 (2026-12-26, tools line): body-level
   argument-carrying chained-receiver method-call let bindings
   [let x = recv.inner(..).method(<args>);] (527 occurrences;
   see codex_body_let_chained_receiver_method_call_semantics for
   the census definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies codex-mcp 54
   occurrences semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind, context (what immediately
   precedes the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string literals
   collapsed (comments dropped where collapsing would let them
   swallow code), in source order.  Patterns here: [ident] 50, [mut-ident] 4.
   ococ overlap: OCaml method calls go through objects
   ([recv#method ()]) or module functions; there is no Rust
   dot-method receiver surface to reuse; registered only, no
   replacement.
*)

open Codex_body_let_chained_receiver_method_call_semantics

let bodied_occurrences = 54

let all_occurrences : chained_receiver_method_call_let list = [
  { source = "codex-mcp/src/auth_tests.rs"; line = 78; end_line = 79;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let factory = HttpClientFactory::new(OutboundProxyPolicy::ReqwestDefault) .with_network_policy(policy.clone());"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 1020; end_line = 1022;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let resolved = builder .clone() .build_with_environment_authority(|_| McpEnvironmentAuthority::Restricted(policy));"; };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 104; end_line = 107;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let tools_version = updates .borrow_and_update() .as_ref() .map_or(0, |snapshot| snapshot.tools_version());"; };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 174; end_line = 177;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let version = updates .borrow_and_update() .as_ref() .map_or(0, |snapshot| snapshot.tools_version());"; };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 160; end_line = 160;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let segment = segment.replace(\"~1\", \"/\").replace(\"~0\", \"~\");"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 456; end_line = 456;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let same_owner = previous.as_ref().is_some_and(|state| state.same_owner);"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 512; end_line = 528;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let elicitation_previous = previous .or_else(|| { existing_ema.filter(|previous| { previous .servers .values() .any(|view| view.connection.client.ema_auth.is_some()) }) }) .filter(|previous| { !previous.servers.is_empty() && previous.elicitation_requests.update( Arc::clone(&config), elicitation_reviewer.clone(), elicitation_lifecycle.clone(), ) });"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 571; end_line = 574;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let report_startup = config .mcp_server_catalog .resolve_server_name(&server_name) .is_none_or(|key| key == &server_key);"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 665; end_line = 674;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let openai_runtime = runtime_auth.as_ref().filter(|_| { !uses_env_bearer_token && configured_config.is_local_environment() && matches!(configured_config.auth, codex_config::McpServerAuth::ChatGpt) && auth.is_some_and(codex_login::CodexAuth::uses_codex_backend) && matches!(&configured_config.transport, McpServerTransportConfig::StreamableHttp { url, .. } if codex_http_client::classify_openai_api_url(url) != codex_http_client::OpenAiDestination::Other) });"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 684; end_line = 686;
    pattern_kind = "mut-ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut transport = codex_apps_tools_cache .shares_account_snapshot() .then(|| configured_config.transport.clone());"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 855; end_line = 860;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connection_pool = runtime_context.connection_pool.as_ref().filter(|_| { discover_local_stdio && protocol_mode != McpProtocolMode::Legacy && (auth.is_none() || auth_manager.is_some()) });"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1020; end_line = 1020;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tx_event = tx_event.clone().filter(|_| report_startup);"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1165; end_line = 1165;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tx_event = tx_event.clone().filter(|_| report_startup);"; };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1286; end_line = 1286;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup = AuthStorageOriginator::current().scope(startup);"; };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 134; end_line = 136;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client_supports_policy = extensions .iter() .any(|(id, _)| id == MCP_NETWORK_POLICY_META_CAPABILITY);"; };
  { source = "codex-mcp/src/connection_manager/required.rs"; line = 55; end_line = 59;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let details = failures .iter() .map(|failure| format!(\"{}: {}\", failure.server, failure.error)) .collect::<Vec<_>>() .join(\"; \");"; };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 24; end_line = 31;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let subscriber = tracing_subscriber::registry().with( tracing_opentelemetry::layer() .with_tracer(provider.tracer(\"mcp-startup-test\")) .with_filter(tracing_subscriber::filter::filter_fn(|meta| { *meta.level() <= tracing::Level::INFO && codex_otel::OtelProvider::trace_export_filter(meta) })), );"; };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 589; end_line = 590;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let raw_name = catalog.server(server_name) .map_or(server_name.name(), |server| server.name());"; };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 876; end_line = 876;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut matches = snapshot.tools.iter().filter(|info| info.tool.name == tool);"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2778; end_line = 2783;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cache_context = create_codex_apps_tools_cache_context( codex_home.path().to_path_buf(), Some(\"account-one\"), Some(\"user-one\"), ) .with_live_scope(\"apps\".to_string());"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3356; end_line = 3361;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cache_context = create_codex_apps_tools_cache_context( codex_home.path().to_path_buf(), Some(\"account-one\"), Some(\"user-one\"), ) .with_discovery_model(\"initial\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4598; end_line = 4603;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let context = connection .client .codex_apps_tools_cache_context .take() .expect(\"Apps cache\") .with_live_scope(\"endpoint\".to_string());"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5675; end_line = 5676;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let runtime_context = McpRuntimeContext::new(environments, codex_home.path().to_path_buf()) .with_selected_environments(selections.into(), ready);"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6309; end_line = 6314;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let context = create_codex_apps_tools_cache_context( codex_home.path().to_path_buf(), None, None, ) .with_live_scope(\"apps\".to_string());"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6356; end_line = 6361;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let context = create_codex_apps_tools_cache_context( codex_home.path().to_path_buf(), None, None, ) .with_live_scope(\"apps\".to_string());"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6409; end_line = 6416;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let context = shared_apps_context( &ConnectorRuntimeManager::new_without_cache(), PathBuf::from(\"unused\"), ConnectorRuntimeContextKey::personal( None, None, ), ) .with_live_scope(\"apps\".into());"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6438; end_line = 6443;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let context = create_codex_apps_tools_cache_context( codex_home.path().to_path_buf(), None, None, ) .with_live_scope(\"apps\".to_string());"; };
  { source = "codex-mcp/src/connection_pool.rs"; line = 376; end_line = 391;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let existing = entries .iter() .filter_map(Weak::upgrade) .filter(|entry| { entry.key == key && !entry.sharing_declined.is_cancelled() && entry.client.peek().is_none_or(|result| { result.as_ref().is_ok_and(|client| { matches!( client.connection_sharing, ConnectionSharing::Negotiated ) }) }) }) .find_map(|entry| entry.owners.upgrade().map(|owner| (entry, owner)));"; };
  { source = "codex-mcp/src/connection_pool.rs"; line = 512; end_line = 514;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let release = lease .release(&client.client, &entry) .or_cancel(&entry.cancellation);"; };
  { source = "codex-mcp/src/elicitation.rs"; line = 346; end_line = 346;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let abandonment_events = events.capacity().is_none().then(|| events.clone());"; };
  { source = "codex-mcp/src/elicitation.rs"; line = 392; end_line = 399;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut responder = state .pending .entry(request_key.clone()) .insert_entry(ElicitationResponder { response: tx, abandonment_events: None, });"; };
  { source = "codex-mcp/src/elicitation.rs"; line = 489; end_line = 492;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let user_verification_enabled = client_mcp_extensions .get(OPENAI_ELICITATION_EXTENSION_ID) .and_then(|settings| settings.get(\"userVerification\")) .is_some_and(Value::is_object);"; };
  { source = "codex-mcp/src/ema_auth.rs"; line = 91; end_line = 99;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authority = EmaRequestAuthority::new(cancellation.token(), { let cancellation = cancellation.clone(); let changes = changes.clone(); move || { !cancellation.is_cancelled() && changes.borrow().login_generation == login_generation } }) .with_policy(policy.clone());"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 32; end_line = 32;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let plugin_root = plugin_root().join(\"${PLUGIN_DATA}\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 33; end_line = 36;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plugin_data_root = plugin_root .parent() .expect(\"plugin root parent\") .join(\"plugin-data\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 67; end_line = 67;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plugin_data_root = plugin_root.parent().expect(\"parent\").join(\"plugin-data\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 133; end_line = 133;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plugin_data_root = plugin_root.parent().expect(\"parent\").join(\"plugin-data\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 363; end_line = 363;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let base = temp.path().join(\"base\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 364; end_line = 364;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outside = temp.path().join(\"outside\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 367; end_line = 367;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plugin_data_root = temp.path().join(\"plugin-data\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 409; end_line = 409;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plugin_root = temp.path().join(\"plugin\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 410; end_line = 410;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plugin_data_root = temp.path().join(\"plugin-data\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 411; end_line = 411;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outside = temp.path().join(\"outside\");"; };
  { source = "codex-mcp/src/resource_origin.rs"; line = 201; end_line = 205;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ambiguous_account = arguments .get(\"link_id\") .and_then(serde_json::Value::as_str) .filter(|value| !value.trim().is_empty()) .is_some_and(|argument_link_id| Some(argument_link_id) != link_id);"; };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 310; end_line = 310;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let exponent = consecutive_failures.saturating_sub(1).min(5);"; };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 966; end_line = 966;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_page = params.as_ref().is_none_or(|params| params.cursor.is_none());"; };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1360; end_line = 1367;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let server_supports_sandbox_state_meta_capability = initialize_result .capabilities .experimental .as_ref() .is_some_and(|exp| { exp.contains_key(crate::MCP_SANDBOX_STATE_CAPABILITY) || exp.contains_key(crate::MCP_SANDBOX_STATE_META_CAPABILITY) });"; };
  { source = "codex-mcp/src/server.rs"; line = 333; end_line = 337;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let oauth_store_was_contended = oauth_credentials .as_ref() .ok() .and_then(Option::as_ref) .is_some_and(StoredOAuthCredentialSnapshot::store_was_contended);"; };
  { source = "codex-mcp/src/server_tests.rs"; line = 143; end_line = 145;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let with_provider = server .clone() .with_request_auth_provider(Some(provider.clone()));"; };
  { source = "codex-mcp/src/server_tests.rs"; line = 146; end_line = 146;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let same_provider = server.clone().with_request_auth_provider(Some(provider));"; };
  { source = "codex-mcp/src/server_tests.rs"; line = 147; end_line = 149;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let different_provider = server .clone() .with_request_auth_provider(Some(crate::McpRequestAuthProvider::new(Arc::new(TestAuth))));"; };
  { source = "codex-mcp/src/trusted_access.rs"; line = 276; end_line = 279;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut programs = response .programs .into_iter() .filter(|program| program.get(\"program\").and_then(Value::as_str) == Some(\"cyber\"));"; };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 556; end_line = 559;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization = requests[0] .headers .iter() .find(|header| header.name == \"authorization\");"; };
  { source = "codex-mcp/src/user_verification_elicitation.rs"; line = 12; end_line = 22;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let plugin_service = authority.as_ref().is_some_and(|authority| { authority .config .mcp_server_catalog .server(&server_key) .is_some_and(|server| { server .source() .is_host_owned_apps(server_key.name(), server.config()) }) });"; };
]
