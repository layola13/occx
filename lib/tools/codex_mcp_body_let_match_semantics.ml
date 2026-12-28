(* Completeness deepening round 41 (2026-12-25, tools
   line): body-level let-match bindings
   [let <pattern> = match <scrutinee> { <arms> };]
   (532 occurrences over 16 of the 18 owning crates;
   see codex_body_let_match_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   codex-mcp share: 80 occurrences
   (test-file 6; codex-mcp 80) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   (pattern form: [ident]/[ident-mut]/[ident-typed]/
   [tuple]/[struct]), context (what immediately
   precedes the binding), terminator (what follows
   the match block: [semicolon]/[method-chain]/
   [try-semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap:
   none (OCaml [let .. = match ..] is spelled
   [let .. = match .. with] and its exhaustiveness
   checking differs in surface); registered only, no
   replacement. *)

open Codex_body_let_match_semantics

let bodied_occurrences = 80

let all_occurrences : let_match list = [

  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 126; end_line = 146;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let object = match server { AgentPluginMcpServer::Stdio { \
      command, args, env, cwd, } => \
      normalize_agent_plugin_stdio_server( command, args, env, cwd, \
      plugin_root, plugin_data_root, )?, \
      AgentPluginMcpServer::StreamableHttp { url, headers } => { \
      normalize_agent_plugin_http_server(url, headers)? } \
      AgentPluginMcpServer::Sse { .. } => { return Err(\"Agent \
      Plugins legacy SSE transport is not supported by \
      Codex\".to_string()); } };" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 225; end_line = 228;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd_root = match cwd_root { AgentPluginCwdRoot::Package \
      => &root_path, AgentPluginCwdRoot::Data => &data_root_path, \
      };" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 299; end_line = 304;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let is_loopback = match parsed.host() { \
      Some(Host::Domain(host)) => host == \"localhost\", \
      Some(Host::Ipv4(address)) => address.is_loopback(), \
      Some(Host::Ipv6(address)) => address.is_loopback(), None => \
      false, };" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 380; end_line = 386;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let next = match (remaining.find(ROOT), remaining.find(DATA)) \
      { (Some(root), Some(data)) if root <= data => Some((root, \
      ROOT, plugin_root)), (Some(_), Some(data)) => Some((data, \
      DATA, plugin_data)), (Some(root), None) => Some((root, ROOT, \
      plugin_root)), (None, Some(data)) => Some((data, DATA, \
      plugin_data)), (None, None) => None, };" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 143; end_line = 146;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let assertion_header = match mode { \
      RuntimeAuthMode::DualHeader => \"x-openai-agent-assertion\", \
      RuntimeAuthMode::AssertionOnly => \"authorization\", };" };
  { source = "codex-mcp/src/binding.rs"; line = 502; end_line = 507;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let effective_timeout = match (self.client.tool_timeout, \
      requested_timeout) { (Some(server_timeout), \
      Some(requested_timeout)) => { \
      Some(server_timeout.min(requested_timeout)) } \
      (server_timeout, requested_timeout) => \
      server_timeout.or(requested_timeout), };" };
  { source = "codex-mcp/src/binding.rs"; line = 523; end_line = 532;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let meta = match effective_timeout.zip(timeout_deadline) { \
      Some((timeout, deadline)) => { \
      tokio::time::timeout_at(deadline, add_trusted_access_context) \
      .await .map_err(|_| { \
      codex_rmcp_client::request_timeout_error(\"tools/call\", \
      timeout) })? } None => add_trusted_access_context.await, };" };
  { source = "codex-mcp/src/binding.rs"; line = 533; end_line = 554;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout = match effective_timeout.zip(timeout_deadline) { \
      Some((timeout, deadline)) => { let remaining = \
      deadline.saturating_duration_since(tokio::time::Instant::now()); \
      if remaining.is_zero() { return \
      Err(codex_rmcp_client::request_timeout_error( \"tools/call\", \
      timeout, )); } if requested_timeout.is_some() { \
      ToolCallTimeout::Overall(Some(remaining)) } else { \
      ToolCallTimeout::PerRequest { initial: remaining, follow_up: \
      timeout, } } } None => ToolCallTimeout::Overall(None), };" };
  { source = "codex-mcp/src/catalog.rs"; line = 323; end_line = 333;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let key = match &source { McpServerSource::Plugin(_) | \
      McpServerSource::SelectedPlugin(_) => { \
      McpServerKey::in_environment(&config.environment_id, name) } \
      McpServerSource::Config if credential_policy == \
      McpCredentialPolicy::ExecutorOnly => { \
      McpServerKey::in_environment(&config.environment_id, name) } \
      McpServerSource::Config | McpServerSource::Compatibility { .. \
      } | McpServerSource::Extension { .. } => \
      McpServerKey::unscoped(name), };" };
  { source = "codex-mcp/src/catalog.rs"; line = 491; end_line = 532;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let allowed = match \
      authority_for_environment(&registration.config.environment_id) \
      { McpEnvironmentAuthority::Unrestricted => true, \
      McpEnvironmentAuthority::SelectedPluginsOnly => { \
      matches!(&registration.source, \
      McpServerSource::SelectedPlugin(_)) } \
      McpEnvironmentAuthority::Unavailable => false, \
      McpEnvironmentAuthority::Restricted(policy) => match \
      &registration.source { McpServerSource::Config | \
      McpServerSource::Compatibility { .. } | \
      McpServerSource::Extension { .. } => { \
      policy.servers.as_ref().is_none_or(|requirements| { \
      requirements .get(registration.key.name()) \
      .is_some_and(|requirement| { \
      registration.config.matches_requirement(requirement) }) }) } \
      McpServerSource::Plugin(attribution) | \
      McpServerSource::SelectedPlugin(attribution) => { \
      !policy.servers.as_ref().is_some_and(BTreeMap::is_empty) && \
      policy .plugins .as_ref() .filter(|plugins| { \
      plugins.values().any(|plugin| plugin.mcp_servers.is_some()) \
      }) .is_none_or(|plugins| { plugins \
      .get(attribution.plugin_id()) .and_then(|plugin| \
      plugin.mcp_servers.as_ref()) .and_then(|requirements| { \
      requirements.get(registration.key.name()) }) \
      .is_some_and(|requirement| { \
      registration.config.matches_requirement(requirement) }) }) } \
      }, };" };
  { source = "codex-mcp/src/catalog.rs"; line = 562; end_line = 565;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let key = match self.exposure { McpServerExposure::Legacy => \
      McpServerKey::unscoped(action.name()), \
      McpServerExposure::EnvironmentQualified => action.key(), };" };
  { source = "codex-mcp/src/catalog.rs"; line = 891; end_line = 899;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let precedence = match &source { McpServerSource::Plugin(_) \
      => RegistrationPrecedence::Plugin(Reverse(0)), \
      McpServerSource::SelectedPlugin(_) => { \
      RegistrationPrecedence::SelectedPlugin(Reverse(0)) } \
      McpServerSource::Config => RegistrationPrecedence::Config, \
      McpServerSource::Compatibility { .. } => \
      RegistrationPrecedence::Compatibility, \
      McpServerSource::Extension { .. } => \
      RegistrationPrecedence::Extension(0), };" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 102; end_line = 117;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let source = match updates { Some(mut updates) => { let \
      tools_version = updates .borrow_and_update() .as_ref() \
      .map_or(0, |snapshot| snapshot.tools_version()); \
      CatalogSource::Live { updates, tools_version, } } None => \
      CatalogSource::Local { tools: tools.into(), meta, }, };" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 143; end_line = 158;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let catalog = match &current.source { CatalogSource::Local { \
      tools, meta } => Some((Arc::clone(tools), meta.clone())), \
      CatalogSource::Live { updates, .. } => { let snapshot = \
      updates.borrow(); (!snapshot.has_changed()).then(|| { \
      snapshot .as_ref() .map(|snapshot| { \
      (snapshot.shared_tools(), snapshot.shared_tool_list_meta()) \
      }) .unwrap_or_default() }) } };" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 169; end_line = 183;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let changed = match &mut current.source { CatalogSource::Live \
      { updates, tools_version, } => { let version = updates \
      .borrow_and_update() .as_ref() .map_or(0, |snapshot| \
      snapshot.tools_version()); let changed = *tools_version != \
      version; *tools_version = version; changed } \
      CatalogSource::Local { .. } => false, };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 195; end_line = 200;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let reusable = match \
      client.client.managed_oauth_credentials().await { \
      Some(live_credentials) => live_credentials.as_ref() == \
      desired_credentials, None => current .oauth_credentials() \
      .is_ok_and(|startup_credentials| startup_credentials == \
      desired_credentials), };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 558; end_line = 562;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let startup_retries = match servers.get(&server_key) { \
      Some(view) if view.retry_due() => \
      view.connection.startup_retries.saturating_add(1), _ if \
      retry_only => continue, _ => 0, };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 651; end_line = 657;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let uses_env_bearer_token = match \
      &configured_config.transport { \
      McpServerTransportConfig::StreamableHttp { \
      bearer_token_env_var, .. } => bearer_token_env_var.is_some(), \
      McpServerTransportConfig::Stdio { .. } => false, };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 799; end_line = 802;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_protocol_mode = match \
      &configured_config.transport { \
      McpServerTransportConfig::StreamableHttp { .. } => \
      Some(protocol_mode), McpServerTransportConfig::Stdio { .. } \
      => server.stdio_protocol_mode(protocol_mode), };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 815; end_line = 820;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let cache_mode = match expected_protocol_mode? { \
      McpProtocolMode::DiscoverLocalStdio | McpProtocolMode::Legacy \
      => { McpProtocolMode::Legacy } McpProtocolMode::V20260728 => \
      McpProtocolMode::V20260728, };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 834; end_line = 839;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let allow_deferred_startup = match startup_policy { \
      McpStartupPolicy::Eager | \
      McpStartupPolicy::EagerWithoutAppsReconnect => false, \
      McpStartupPolicy::RetryFailedHttp => false, \
      McpStartupPolicy::DeferCachedStdio => \
      configured_config.can_defer_stdio_startup(), \
      McpStartupPolicy::DeferCachedServers => true, };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1199; end_line = 1237;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let auth_state = match &outcome { Err(error) if \
      error.is_authentication_required() && !has_runtime_auth && \
      !matches!(configured_config.auth, McpServerAuth::EmaAuth) => \
      { match &configured_config.transport { \
      McpServerTransportConfig::StreamableHttp { url, \
      bearer_token_env_var, http_headers, env_http_headers, .. } => \
      { match \
      determine_streamable_http_auth_status_from_credentials( \
      configured_config .oauth_credential_name(&server_name) \
      .as_ref(), url, bearer_token_env_var.as_deref(), \
      http_headers.clone(), env_http_headers.clone(), store_mode, \
      keyring_backend_kind, ) { Ok(auth_state) => auth_state, \
      Err(error) => { warn!( \"failed to read stored auth status \
      for MCP server `{server_name}`: {error:?}\" ); None } } } \
      McpServerTransportConfig::Stdio { .. } => None, } } Ok(_) | \
      Err(_) => None, };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1241; end_line = 1257;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let status = match &outcome { Ok(_) => \
      McpStartupStatus::Ready, Err(StartupOutcomeError::Cancelled) \
      => McpStartupStatus::Cancelled, Err(error) => { let reason = \
      mcp_startup_failure_reason(auth_state, error); let error_str \
      = mcp_init_error_display( server_name.as_str(), \
      Some(&configured_config), error, reason, ); \
      McpStartupStatus::Failed { error: error_str, reason, } } };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1585; end_line = 1596;
    kind = "tuple"; context = "block-head"; terminator = "method-chain";
    text = "let (server_key, view) = match environment_id { Some(id) => \
      self .servers \
      .get_key_value(&McpServerKey::in_environment(id, server)) \
      .or_else(|| \
      self.servers.get_key_value(&McpServerKey::unscoped(server))), \
      None => self .resolve_server_name(server) .and_then(|key| \
      self.servers.get_key_value(key)), } .ok_or_else(|| \
      anyhow!(\"unknown MCP server '{server}'\"))?;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1678; end_line = 1683;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let effective_timeout = match (view.tool_timeout, \
      requested_timeout) { (Some(server_timeout), \
      Some(requested_timeout)) => { \
      Some(server_timeout.min(requested_timeout)) } \
      (server_timeout, requested_timeout) => \
      server_timeout.or(requested_timeout), };" };
  { source = "codex-mcp/src/connection_manager/startup.rs"; line = 120; end_line = 125;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_status = match reason { \
      Some(McpStartupFailureReason::ReauthenticationRequired) => { \
      \"requires OAuth reauthentication\" } None => \"is not logged \
      in\", };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 154; end_line = 176;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let listing = match catalog.search_listing.load_full() { \
      Some(cached) if cached.model == model && cached.revision == \
      revision => cached, _ => { let (listed, _) = \
      list_tools_for_client_uncached( CODEX_APPS_MCP_SERVER_NAME, \
      Some(model), \"model\", &client.client, \
      Some(self.refresh_timeout.min(SEARCH_MODEL_SWITCH_TIMEOUT)), \
      self.catalog_item_limit, \
      client.server_instructions.as_deref(), ) .boxed() .await?; \
      let listing = Arc::new(SearchListing { model: \
      model.to_owned(), revision, tools: \
      listed.into_iter().filter(is_search_tool).collect(), }); \
      catalog.search_listing.store(Some(Arc::clone(&listing))); \
      listing } };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 360; end_line = 371;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match server_tools { Ok(catalog) => Ok(catalog), \
      Err(error) => { trace!( server_name = %server_name, \
      has_cached_tools, startup_complete, \"MCP server tools \
      unavailable while building tool list\" ); Err(error) } };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 693; end_line = 698;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let tool_info = match pending_tool_info { \
      PendingCallToolInfo::BindingCatalog(tool_index) => { \
      PreparedToolInfo::from_binding_catalog(Arc::clone(&tools), \
      tool_index) } PendingCallToolInfo::Owned(tool_info) => \
      tool_info, };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1069; end_line = 1084;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let tools = match ( \
      managed_client.codex_apps_tools_cache_context.as_ref(), \
      fetch_ticket, ) { (Some(cache_context), Some(fetch_ticket)) \
      => cache_context .publish_runtime_if_newest_accepted( \
      fetch_ticket, &managed_client.server_info, \
      client_tools.to_vec(), meta, ) .tools() .to_vec(), (None, \
      None) => client_tools.to_vec(), _ => unreachable!(\"Codex \
      Apps fetch ticket requires cache context\"), };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5616; end_line = 5619;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let error = match \
      manager.test_client(\"fake-first-party\").client().await { \
      Ok(_) => panic!(\"{case}: the unreachable fake executor must \
      not connect\"), Err(error) => error, };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5804; end_line = 5807;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let error = match \
      manager.test_client(\"stdio\").client().await { Ok(_) => \
      panic!(\"local stdio MCP startup should fail\"), Err(error) \
      => error, };" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 287; end_line = 304;
    kind = "ident-mut"; context = "after-semicolon"; terminator = "semicolon";
    text = "let mut client = match (role, outcome) { \
      (AcquisitionRole::Creator(start), Some(result)) => { \
      started_at = Some(start); result? } (AcquisitionRole::Joiner, \
      Some(Ok(client))) if matches!(client.connection_sharing, \
      ConnectionSharing::Negotiated) => { client } _ => { \
      drop(lease); started_at = Some(Instant::now()); return \
      start(cancellation, None).await; } };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 93; end_line = 101;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let meta = match request { ElicitationRequest::Form { meta: \
      Some(meta), .. } | ElicitationRequest::UserVerification { \
      meta: Some(meta), .. } => meta, _ => return \
      Self::BlockToolResults, };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 686; end_line = 746;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let request = match elicitation { \
      Elicitation::UserVerification { .. } => { return \
      Ok(ElicitationResponse { action: ElicitationAction::Cancel, \
      content: None, meta: None, }); } \
      Elicitation::Mcp(rmcp::model::ElicitRequestParams::FormElicitationParams \
      { meta, message, requested_schema, }) => \
      ElicitationRequest::Form { meta: meta \
      .map(serde_json::to_value) .transpose() .context(\"failed to \
      serialize MCP elicitation metadata\")?, message, \
      requested_schema: serde_json::to_value(requested_schema) \
      .context(\"failed to serialize MCP elicitation schema\")?, }, \
      Elicitation::Mcp(rmcp::model::ElicitRequestParams::UrlElicitationParams \
      { meta, message, url, elicitation_id, }) => \
      ElicitationRequest::Url { meta: meta \
      .map(serde_json::to_value) .transpose() .context(\"failed to \
      serialize MCP elicitation metadata\")?, message, url, \
      elicitation_id, }, Elicitation::Mcp(_) => { return \
      Ok(ElicitationResponse { action: ElicitationAction::Decline, \
      content: None, meta: None, }); } Elicitation::OpenAiForm { \
      meta, message, requested_schema, } => \
      ElicitationRequest::OpenAiForm { meta, message, \
      requested_schema, }, Elicitation::OpenAiElicitationForm { \
      meta, message, requested_schema, } => \
      ElicitationRequest::OpenAiElicitationForm { meta, message, \
      requested_schema, }, };" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 83; end_line = 97;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let credentials = match client_id { Some(client_id) => \
      CredentialSource::Account { client_id }, None => { let \
      snapshot = connection .local_credentials(registration.idp()) \
      .await? .ok_or_else(|| { \
      anyhow::Error::new(EmaAuthFailure::ReauthenticationRequired).context( \
      account_configuration_issue(&auth.account, \
      registration.idp()) .unwrap_or(\"Complete enterprise sign-in \
      to use this MCP server\"), ) })?; \
      CredentialSource::Keyring(connection.pin_local_grant(snapshot).await?) \
      } };" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 111; end_line = 114;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let error = match self.access_token().await { Ok(token) => \
      return Ok(token), Err(error) => error, };" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 180; end_line = 183;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let client_id = match &self.credentials { \
      CredentialSource::Account { client_id } => client_id, \
      CredentialSource::Keyring(_) => &idp.client_id, };" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 306; end_line = 309;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let error = match self.exchange(Some(&grant)).await { \
      Ok(token) => return Ok(token), Err(error) => error, };" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 386; end_line = 389;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let kind = match self.credentials { CredentialSource::Account \
      { .. } => EmaCredentialKind::Account, \
      CredentialSource::Keyring(_) => EmaCredentialKind::Keyring, \
      };" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 236; end_line = 255;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let auth_state = match compute_auth_status( name.name(), \
      &config, store_mode, keyring_backend_kind, auth, \
      auth_manager, account_grant, ema_state, &runtime_context, \
      redirect_mode, ) .await { Ok(status) => status, Err(error) => \
      { warn!(\"failed to determine auth status for MCP server \
      `{name}`: {error:?}\"); McpAuthState::Unknown } };" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 300; end_line = 314;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let account_usable = match auth_manager { Some(manager) => \
      match account_grant .get_or_init(|| \
      manager.account_oauth_grant()) .await .as_ref() \
      .map_err(|error| anyhow::anyhow!(\"{error}\"))? { Some(grant) \
      => { \
      crate::ema_account::account_grant_is_usable(grant.tokens(), \
      registration.idp()) && \
      !ema_state.requires_sign_in(registration, grant.tokens()) } \
      None => false, }, None => auth.is_some_and(|auth| \
      ema_state.account_is_usable(auth, registration)), };" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 814; end_line = 822;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (uri, resource_name) = match value { Value::Object(obj) \
      => ( obj.get(\"uri\") .and_then(|v| \
      v.as_str().map(ToString::to_string)), obj.get(\"name\") \
      .and_then(|v| v.as_str().map(ToString::to_string)), ), _ => \
      (None, None), };" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 853; end_line = 862;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (uri_template, template_name) = match value { \
      Value::Object(obj) => ( obj.get(\"uriTemplate\") .or_else(|| \
      obj.get(\"uri_template\")) .and_then(|v| \
      v.as_str().map(ToString::to_string)), obj.get(\"name\") \
      .and_then(|v| v.as_str().map(ToString::to_string)), ), _ => \
      (None, None), };" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 615; end_line = 618;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let url = match &config.transport { \
      McpServerTransportConfig::StreamableHttp { url, .. } => url, \
      _ => panic!(\"expected streamable http transport for codex \
      apps\"), };" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 50; end_line = 55;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let next = match cursor.as_deref() { None => \"first\", \
      Some(\"first\") => \"second\", Some(\"second\") => \"first\", \
      Some(cursor) => return Err(anyhow!(\"unexpected cursor: \
      {cursor}\")), };" };
  { source = "codex-mcp/src/parent_socket.rs"; line = 44; end_line = 47;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let entries = match value { Value::Array(entries) => entries, \
      single => vec![single], };" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 222; end_line = 242;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let env_vars = match &mut config.transport { \
      McpServerTransportConfig::Stdio { env_vars, .. } => env_vars, \
      McpServerTransportConfig::StreamableHttp { env_http_headers, \
      .. } => { if is_local_environment { return Ok(()); } if \
      env_http_headers .as_ref() .is_some_and(|headers| \
      !headers.is_empty()) { return Err( \"`env_http_headers` \
      requires executor-side environment resolution for an \
      executor-owned HTTP MCP\" .to_string(), ); } return Ok(()); } \
      };" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 278; end_line = 281;
    kind = "ident-mut"; context = "block-head"; terminator = "semicolon";
    text = "let mut object = match value { JsonValue::Object(object) => \
      object, _ => return JsonMap::new(), };" };
  { source = "codex-mcp/src/resource_client.rs"; line = 328; end_line = 334;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match result { \
      ServerResult::ListResourcesResult(result) => result, \
      ServerResult::CustomResult(result) => result \
      .result_as::<rmcp::model::ListResourcesResult>() \
      .context(\"resources/list returned invalid resources\")?, _ \
      => return Err(anyhow!(\"resources/list returned an unexpected \
      MCP result\")), };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 394; end_line = 483;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = match async { if let Err(error) = \
      validate_mcp_server_name(&server_name) { return \
      Err(error.into()); } let mut client = match \
      tokio::time::timeout( startup_timeout, make_rmcp_client( \
      ema_auth, &server_key, server.clone(), store_mode, \
      keyring_backend_kind, oauth_refresh_mode, runtime_context, \
      resolved_environment, runtime_auth_provider, protocol_mode, \
      ), ) .await { Ok(result) => { \
      result?.with_read_only_tools(server.requires_read_only_mcp_tools()) \
      } Err(_) => { return Err(StartupOutcomeError::from(anyhow!( \
      \"MCP client startup timed out after {startup_timeout:?}\" \
      ))); } }; let needs_cleanup = client.needs_startup_cleanup(); \
      let client = Arc::new(client); if needs_cleanup { \
      stdio_client = Some(Arc::clone(&client)); } \
      start_server_task( server_name.clone(), client, \
      StartServerTaskParams { server_key: server_key.clone(), \
      sharing_declined, publish_apps, is_codex_apps_mcp_server, \
      session_tags, startup_timeout, tx_event, \
      elicitation_requests, codex_apps_tools_cache_context, \
      tool_catalog_cache_context, tool_catalog_fetch_ticket, \
      client_elicitation_capability, client_mcp_extensions, \
      auth_changes, catalog_item_limit, server_capabilities, }, ) \
      .await } .or_cancel(&cancel_token_for_fut) .await { Ok(mut \
      result) => { if let Err(StartupOutcomeError::Failed { \
      shutdown, .. }) = &mut result && let Some(client) = \
      stdio_client { *shutdown = Some( tokio::spawn(async move { \
      client.shutdown_before_retry().await }) .map(|joined| match \
      joined { Ok(result) => result.map_err(|error| \
      error.to_string()), Err(error) => Err(error.to_string()), }) \
      .boxed() .shared(), ); } result } Err(CancelErr::Cancelled) \
      => { if let Some(client) = stdio_client && let Err(error) = \
      client.shutdown_before_retry().await { warn!(\"failed to stop \
      cancelled MCP stdio startup: {error}\"); } \
      Err(StartupOutcomeError::Cancelled) } };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 399; end_line = 424;
    kind = "ident-mut"; context = "after-close-brace"; terminator = "semicolon";
    text = "let mut client = match tokio::time::timeout( startup_timeout, \
      make_rmcp_client( ema_auth, &server_key, server.clone(), \
      store_mode, keyring_backend_kind, oauth_refresh_mode, \
      runtime_context, resolved_environment, runtime_auth_provider, \
      protocol_mode, ), ) .await { Ok(result) => { \
      result?.with_read_only_tools(server.requires_read_only_mcp_tools()) \
      } Err(_) => { return Err(StartupOutcomeError::from(anyhow!( \
      \"MCP client startup timed out after {startup_timeout:?}\" \
      ))); } };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1050; end_line = 1055;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let plugin_names = match tool.connector_id.as_deref() { \
      Some(connector_id) => { \
      tool_plugin_context.plugin_display_names_for_connector_id(connector_id) \
      } None => \
      tool_plugin_context.plugin_display_names_for_server(tool.server_key()), \
      };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1402; end_line = 1415;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (client_tools, meta) = match \
      &codex_apps_tools_cache_context { Some(context) => \
      tokio::select! { biased; () = \
      tokio::time::sleep(startup_timeout) => { return \
      Err(anyhow!(\"tools/list startup timed out after \
      {startup_timeout:?}\").into()); } result = \
      context.fetch_startup_tools(&server_info, list) => result?, \
      }, None => { let (tools, meta) = list.await?; (tools.into(), \
      meta) } };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1460; end_line = 1463;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let enabled = match default { McpProtocolMode::V20260728 => \
      \"true\", McpProtocolMode::Legacy | \
      McpProtocolMode::DiscoverLocalStdio => \"false\", };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1464; end_line = 1467;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let transport = match &server.transport { \
      McpServerTransportConfig::StreamableHttp { .. } => \"http\", \
      McpServerTransportConfig::Stdio { .. } => \"stdio\", };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1482; end_line = 1485;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let mode = match mode { McpProtocolMode::Legacy => \
      \"legacy\", McpProtocolMode::V20260728 | \
      McpProtocolMode::DiscoverLocalStdio => \"auto\", };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1486; end_line = 1490;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = match result { Ok(result) if \
      result.protocol_version == ProtocolVersion::V_2026_07_28 => \
      \"modern\", Ok(_) => \"legacy\", Err(_) => \"failure\", };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1746; end_line = 1752;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (runtime_auth_provider, runtime_context) = match \
      runtime_auth_provider { Some(provider) => { let (provider, \
      context) = provider.resolve(runtime_context, &url).await?; \
      (Some(provider), context) } None => (None, runtime_context), \
      };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1753; end_line = 1786;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (url, http_client) = match \
      url.strip_prefix(\"codex-desktop://\") { #[cfg(unix)] \
      Some(id) => { if server_name != \"codex_app\" || \
      !is_local_environment || \
      !has_explicit_http_authorization(server.config()) { return \
      Err(anyhow!( \"Desktop MCP requires a local, authenticated \
      codex_app server\" ) .into()); } let id = \
      uuid::Uuid::parse_str(id).map_err(anyhow::Error::from)?; let \
      client = runtime_context .desktop_http_client(id) \
      .map_err(anyhow::Error::from)?; let url = \
      \"http://127.0.0.1:0/mcp\"; let client = \
      crate::runtime::apply_http_headers_helper_at( client, \
      server.config(), runtime_context.local_process_cwd(), \
      Some(url), ) .map_err(anyhow::Error::msg)?; (url.to_owned(), \
      client) } _ => { let client = runtime_context \
      .http_client_for_server(server.config(), \
      resolved_environment.as_ref()) .map_err(|error| \
      StartupOutcomeError::from(anyhow!(error)))?; (url, client) } \
      };" };
  { source = "codex-mcp/src/rmcp_client_credential_policy_tests.rs"; line = 37; end_line = 48;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let expected = match std::env::var(\"PATH\") { Ok(value) if \
      value.is_empty() => { Err(\"Environment variable PATH for MCP \
      server 'docs' is empty\".to_string()) } Ok(value) => \
      Ok(Some(value)), Err(std::env::VarError::NotPresent) => { \
      Err(\"Environment variable PATH for MCP server 'docs' is not \
      set\".to_string()) } Err(std::env::VarError::NotUnicode(_)) \
      => Err( \"Environment variable PATH for MCP server 'docs' \
      contains invalid Unicode\".to_string(), ), };" };
  { source = "codex-mcp/src/runtime.rs"; line = 514; end_line = 525;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let same_owner = match (current.auth_owner, auth_owner) { \
      (Some(previous), Some(next)) => { previous == next && current \
      .auth_manager .as_ref() .zip(auth_manager.as_ref()) \
      .is_some_and(|(previous, next)| Arc::ptr_eq(previous, next)) \
      } (None, None) => auth_matches, _ => false, };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1502; end_line = 1505;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let client = match environment { Some(environment) if \
      environment.is_remote() => environment.get_http_client(), \
      Some(_) | None => self.local_http_client(), };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1807; end_line = 1812;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let error = match runtime_context \
      .resolve_server_environment(\"stdio\", \
      &stdio_server(DEFAULT_MCP_SERVER_ENVIRONMENT_ID)) { Ok(_) => \
      panic!(\"local stdio MCP should require a local \
      environment\"), Err(error) => error, };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1826; end_line = 1831;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved_runtime = match runtime_context \
      .resolve_server_environment(\"http\", \
      &http_server(DEFAULT_MCP_SERVER_ENVIRONMENT_ID)) { \
      Ok(resolved_runtime) => resolved_runtime, Err(error) => \
      panic!(\"local HTTP MCP should resolve: {error}\"), };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1910; end_line = 1914;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let error = match \
      runtime_context.resolve_server_environment(\"stdio\", \
      &stdio_server(\"remote\")) { Ok(_) => panic!(\"unknown MCP \
      environment should fail\"), Err(error) => error, };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1943; end_line = 1946;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let resolved_runtime = match resolved_runtime { \
      Ok(resolved_runtime) => resolved_runtime, Err(error) => \
      panic!(\"remote MCP should resolve: {error}\"), };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1961; end_line = 1964;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let error = match \
      runtime_context.resolve_http_client(\"http\", \
      &remote_http_with_helper) { Ok(_) => panic!(\"remote HTTP \
      helper should be rejected\"), Err(error) => error, };" };
  { source = "codex-mcp/src/runtime.rs"; line = 2006; end_line = 2010;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved_runtime = match \
      runtime_context.resolve_server_environment(\"stdio\", \
      &remote_stdio) { Ok(resolved_runtime) => resolved_runtime, \
      Err(error) => panic!(\"foreign cwd should resolve: \
      {error}\"), };" };
  { source = "codex-mcp/src/runtime.rs"; line = 2021; end_line = 2026;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved_runtime = match runtime_context \
      .resolve_server_environment(\"stdio\", \
      &stdio_server(DEFAULT_MCP_SERVER_ENVIRONMENT_ID)) { \
      Ok(resolved_runtime) => resolved_runtime, Err(error) => \
      panic!(\"local stdio MCP should resolve: {error}\"), };" };
  { source = "codex-mcp/src/server.rs"; line = 322; end_line = 325;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let referenced_environment_variables = match \
      server.credential_policy() { \
      McpCredentialPolicy::HostFallbackAllowed => \
      referenced_environment_variables(config), \
      McpCredentialPolicy::ExecutorOnly => Vec::new(), };" };
  { source = "codex-mcp/src/server.rs"; line = 377; end_line = 389;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let same_runtime_auth = match (&self.runtime_auth, \
      &other.runtime_auth) { (Some(CodexAuth::AgentIdentity(left)), \
      Some(CodexAuth::AgentIdentity(right))) => { left.record() == \
      right.record() } (Some(left), Some(right)) => { left == right \
      && left.get_account_id() == right.get_account_id() && \
      left.get_chatgpt_user_id() == right.get_chatgpt_user_id() && \
      left.is_fedramp_account() == right.is_fedramp_account() } \
      (None, None) => true, (Some(_), None) | (None, Some(_)) => \
      false, };" };
  { source = "codex-mcp/src/server.rs"; line = 477; end_line = 492;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let current_credentials = match \
      self.oauth_credentials.as_ref() { Ok(Some(credentials)) => \
      credentials.reload( credential_name.as_ref(), url, \
      store_mode, keyring_backend_kind, ), Ok(None) | Err(_) => \
      StoredOAuthCredentialSnapshot::for_runtime_refresh( None, \
      credential_name.as_ref(), url, store_mode, \
      keyring_backend_kind, ) .map(|snapshot| \
      snapshot.map(|snapshot| snapshot.credentials().clone())), };" };
  { source = "codex-mcp/src/server.rs"; line = 526; end_line = 542;
    kind = "ident-mut"; context = "block-head"; terminator = "semicolon";
    text = "let mut names = match &config.transport { \
      McpServerTransportConfig::Stdio { env_vars, .. } => env_vars \
      .iter() .filter(|env_var| !env_var.is_remote_source()) \
      .map(|env_var| env_var.name().to_string()) \
      .collect::<Vec<_>>(), \
      McpServerTransportConfig::StreamableHttp { \
      bearer_token_env_var, env_http_headers, .. } => \
      bearer_token_env_var .iter() .filter(|name| \
      config.is_local_environment() || \
      std::env::var_os(name).is_some()) \
      .chain(env_http_headers.iter().flat_map(|headers| \
      headers.values())) .cloned() .collect(), };" };
  { source = "codex-mcp/src/tools.rs"; line = 186; end_line = 189;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let namespace_server_identity = match \
      exposure.environment_id(tool.server_key()) { \
      Some(environment) => serde_json::json!([environment, \
      tool.server_name()]).to_string(), None => \
      tool.server_name().to_owned(), };" };
  { source = "codex-mcp/src/tools.rs"; line = 207; end_line = 214;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let namespace = match \
      exposure.environment_id(tool.server_key()) { \
      Some(environment) => format!( \
      \"{}{MCP_TOOL_NAME_DELIMITER}{}\", \
      &sha1_hex(environment)[..CALLABLE_NAME_HASH_LEN], \
      tool.callable_namespace, ), None => \
      tool.callable_namespace.clone(), };" };
  { source = "codex-mcp/src/trusted_access.rs"; line = 168; end_line = 172;
    kind = "ident-mut"; context = "block-head"; terminator = "semicolon";
    text = "let mut meta = match meta { Some(Value::Object(meta)) => \
      meta, None => Map::new(), other => return other, };" };
  { source = "codex-mcp/src/trusted_access.rs"; line = 220; end_line = 235;
    kind = "tuple"; context = "after-close-brace"; terminator = "semicolon";
    text = "let (provider, http_client) = match &self.runtime_auth { \
      Some((resolver, context)) => { let (resolver, context) = \
      resolver .resolve(context.clone(), &self.chatgpt_base_url) \
      .await .ok()?; ( \
      resolver.resolve(&Default::default()).await.ok()?, \
      context.local_http_client(), ) } None => ( \
      codex_model_provider::auth_provider_from_auth(&auth), \
      Arc::clone(&self.http_client), ), };" };
  { source = "codex-mcp/src/trusted_access.rs"; line = 298; end_line = 305;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let status = match program.state { \
      VerifiedAccessState::Active if !program.grants.is_empty() => \
      \"granted\", VerifiedAccessState::Inactive if \
      program.grants.is_empty() => \"not_granted\", \
      VerifiedAccessState::Unavailable if program.grants.is_empty() \
      => \"unknown\", VerifiedAccessState::Active | \
      VerifiedAccessState::Inactive | \
      VerifiedAccessState::Unavailable => return None, };" };
  { source = "codex-mcp/src/trusted_access.rs"; line = 310; end_line = 313;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let source = match grant.source { \
      VerifiedAccessSource::Individual => \"user\", \
      VerifiedAccessSource::Organization => \"current_account\", };" };
]
