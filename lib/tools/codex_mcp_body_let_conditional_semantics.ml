(* Completeness deepening round 42 (2026-12-25, tools
   line): body-level let conditional/block bindings
   [let <pattern> = if <condition> { .. } else
   { .. };] and [let <pattern> = { .. };]
   (514 occurrences over 17 of the 18 owning crates;
   see codex_body_let_conditional_semantics for the
   census definition, the 64,250 primary-lens total
   and the shared semantic core).  This module bodies
   the codex-mcp share: 73 occurrences
   (test-file 8; codex-mcp 73) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   (right-hand side head: [if]/[block]), pattern_kind
   ([ident]/[ident-mut]/[ident-typed]/[tuple]/
   [struct]), context (what immediately precedes the
   binding), terminator (what follows the conditional/
   block: [semicolon]/[method-chain]/[try-semicolon])
   and binding text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  ococ overlap: none (OCaml [let .. = if ..
   then .. else ..] has no branch braces, its block
   form is [begin .. end], and it has no [if let]
   condition); registered only, no replacement. *)

open Codex_body_let_conditional_semantics

let bodied_occurrences = 73

let all_occurrences : let_conditional list = [

  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 399; end_line = 405;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "try-semicolon";
    text = "let absolute = if path.is_absolute() { Ok(path.to_path_buf()) \
      } else { std::env::current_dir() .map(|cwd| cwd.join(path)) \
      .map_err(|err| format!(\"failed to resolve plugin path: \
      {err}\")) }?;" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 415; end_line = 419;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let path = if value.is_absolute() { value.to_path_buf() } \
      else { root.join(value) };" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 136; end_line = 150;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let server_permissions = if label == \"old\" { \
      config.approval_policy = \
      Constrained::allow_any(AskForApproval::Never); \
      config.permission_profile = PermissionProfile::Disabled; let \
      mut sandbox = \
      FileSystemSandboxContext::from_permission_profile( \
      PermissionProfile::read_only(), \
      PathUri::from_abs_path(&config.host_cwd.join(\"executor\")), \
      ); sandbox.user_home_dir = \
      Some(PathUri::from_abs_path(&config.host_cwd.join(\"home\"))); \
      sandbox.temporary_directories = \
      Some(vec![PathUri::from_abs_path(&config.host_cwd.join(\"tmp\"))]); \
      McpServerPermissions::Environment(Arc::new(sandbox)) } else { \
      config.approvals_reviewer = ApprovalsReviewer::AutoReview; \
      McpServerPermissions::Thread };" };
  { source = "codex-mcp/src/catalog.rs"; line = 231; end_line = 239;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let credential_policy = if source_environment_id != \
      DEFAULT_MCP_SERVER_ENVIRONMENT_ID && matches!( \
      &config.transport, McpServerTransportConfig::StreamableHttp { \
      .. } ) { McpCredentialPolicy::ExecutorOnly } else { \
      McpCredentialPolicy::HostFallbackAllowed };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 343; end_line = 348;
    kind = "if"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (tools, meta) = if let Some(client) = \
      self.connection.client.ready_client() { \
      self.refresh_notified_catalog(server_name, &client).await; \
      client.listed_catalog().await } else { \
      self.connection.client.listed_catalog().await? };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 530; end_line = 539;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let elicitation_requests = if let Some(previous) = \
      elicitation_previous { previous.elicitation_requests.clone() \
      } else { ElicitationRequestManager::new( Arc::clone(&config), \
      elicitation_reviewer, elicitation_lifecycle, \
      elicitation_router, ) };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 594; end_line = 598;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let catalog_item_limit = if is_host_owned_codex_apps { \
      MAX_CODEX_APPS_TOOL_CATALOG_ITEMS } else { \
      MAX_MCP_CATALOG_ITEMS };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 603; end_line = 616;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let protocol_mode = if matches!( \
      &configured_config.transport, \
      McpServerTransportConfig::StreamableHttp { .. } ) { \
      registration \
      .and_then(crate::ResolvedMcpServer::protocol_mode) \
      .unwrap_or(if is_host_owned_codex_apps { \
      host_owned_apps_protocol_mode } else { default_protocol_mode \
      }) } else { default_protocol_mode };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 619; end_line = 623;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let protocol_mode = if uses_ema_auth { \
      McpProtocolMode::V20260728 } else { protocol_mode };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 624; end_line = 636;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let client_mcp_extensions = if uses_ema_auth { \
      ClientMcpExtensions::new( client_mcp_extensions .iter() \
      .map(|(id, settings)| (id.to_string(), settings.clone())) \
      .chain(std::iter::once(( \
      ENTERPRISE_MANAGED_AUTHORIZATION_EXTENSION_ID.to_string(), \
      serde_json::json!({}), ))), ) } else { client_mcp_extensions \
      };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 733; end_line = 739;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let chatgpt_auth_provider = if server_name == \
      CODEX_APPS_MCP_SERVER_NAME { codex_apps_auth_provider \
      .clone() .or_else(|| static_chatgpt_auth_provider.clone()) } \
      else { static_chatgpt_auth_provider.clone() };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 740; end_line = 756;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let runtime_auth_provider = if let Some(provider) = \
      server.request_auth_provider() { \
      Some(crate::auth::McpAuthProvider::Credentials(Arc::new( \
      provider.clone(), ))) } else if server_name == \
      CODEX_APPS_MCP_SERVER_NAME && uses_env_bearer_token { None } \
      else { chatgpt_auth_provider_for_server(&server, \
      chatgpt_auth_provider).map(|provider| { match \
      (openai_runtime, auth) { (Some(runtime), Some(auth)) => { \
      crate::auth::McpAuthProvider::runtime(runtime.clone(), \
      auth.clone()) } _ => \
      crate::auth::McpAuthProvider::Credentials(provider), } }) };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 759; end_line = 763;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let protocol_mode = if discover_local_stdio { \
      McpProtocolMode::DiscoverLocalStdio } else { protocol_mode };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 861; end_line = 935;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let connection_auth = if !uses_ema_auth { if \
      matches!(configured_config.auth, McpServerAuth::EmaAuth) && \
      existing_ema.is_some() { continue; } None } else if let \
      Some(previous) = existing_ema { let Some(previous_view) = \
      previous.servers.get(&server_key) else { continue; }; let \
      connection = &previous_view.connection; let Some(auth) = \
      &connection.client.ema_auth else { continue; }; if \
      elicitation_previous.is_none() || \
      connection.identity.as_ref() != Some(&connection_identity) || \
      previous_view.catalog_item_limit != catalog_item_limit || \
      previous_view.protocol_mode != protocol_mode || \
      auth.authority.check_new_request().is_err() { continue; } let \
      pending = \
      !connection.client.startup_complete.load(Ordering::Acquire) \
      && connection.startup_timeout == startup_timeout && \
      !connection.startup_is_dormant() && \
      !connection.client.cancel_token.is_cancelled(); let ready = \
      !pending && connection .reusable_client(&connection_identity) \
      .await .is_some_and(|client| { expected_protocol_mode == \
      Some(client.client.protocol_mode()) }); if let \
      Some(replacement) = auth.for_storage_change(store_mode, \
      ready) { Some(Ok(replacement)) } else { if pending || ready \
      || auth.store_mode == \
      codex_config::types::OAuthCredentialsStoreMode::Disabled { \
      servers.insert( server_key.clone(), McpServerView { \
      connection: Arc::clone(connection), \
      optional_startup_deadline: \
      Arc::clone(&optional_startup_deadline), protocol_mode, \
      startup_readiness: configured_config.startup_readiness, \
      refresh_tool_list: config.client.mcp_tool_list_changed, \
      refresh_timeout: startup_timeout, metadata, tool_filter: \
      configured_tool_filter, tool_timeout: \
      configured_tool_timeout, catalog_item_limit, }, ); if !ready \
      { let client = connection.client.clone(); eager_workers \
      .push(async move { (server_key, client.client().await) \
      }.boxed()); } else { reused_ready.push(server_key); } } \
      continue; } } else { ema_auth.clone().map(|auth| { \
      auth.map(|owner| \
      crate::ema_auth::EmaConnectionAuth::new(owner, store_mode)) \
      }) };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 957; end_line = 970;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let unchanged_auth_failure = if connection.identity.as_ref() \
      == Some(&connection_identity) && \
      connection_identity.oauth_store_was_contended && \
      previous_view.protocol_mode == protocol_mode && \
      connection.client.startup_complete.load(Ordering::Acquire) { \
      connection .client() .await .err() \
      .filter(StartupOutcomeError::is_authentication_required) } \
      else { None };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1085; end_line = 1091;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (publish_apps, initialized_apps) = if \
      is_host_owned_codex_apps && \
      config.apps_early_resource_discovery { let (tx, rx) = \
      watch::channel(None); (Some(tx), Some(rx)) } else { (None, \
      None) };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1135; end_line = 1140;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (startup_trigger, startup_receiver) = if defer_startup { \
      let (trigger, receiver) = watch::channel(false); \
      (Some(trigger), Some(receiver)) } else { (None, None) };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1656; end_line = 1676;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let client = if wait_for_server { view.connection .client() \
      .await .inspect_err(|_| tracing::error!(server = %server_key, \
      tool = ?tool, \"MCP tool call failed during startup\")) \
      .context(\"failed to get client\")? } else { let client = \
      view .connection .client .ready_client() .ok_or_else(|| { \
      tracing::error!(server = %server_key, tool = ?tool, \"MCP \
      tool call failed: server is not connected\"); anyhow!(\"MCP \
      server '{server_key}' is not connected\") })?; if \
      client.client.is_closed().await { tracing::error!(server = \
      %server_key, tool = ?tool, \"MCP tool call failed: server is \
      not connected\"); bail!(\"MCP server '{server_key}' is not \
      connected\"); } client };" };
  { source = "codex-mcp/src/connection_manager/startup.rs"; line = 89; end_line = 97;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let server_key = if !server_name.is_empty() && server_name \
      .chars() .all(|c| c.is_ascii_alphanumeric() || c == '_' || c \
      == '-') { server_name.to_string() } else { \
      serde_json::Value::String(server_name.to_string()).to_string() \
      };" };
  { source = "codex-mcp/src/connection_manager/startup.rs"; line = 112; end_line = 119;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let recovery_hint = if config.is_some_and(|config| \
      matches!(config.auth, McpServerAuth::EmaAuth)) { \"Sign in to \
      your enterprise provider in Codex, then start a new \
      thread.\".to_string() } else if config.is_some_and(|config| \
      !config.is_local_environment()) { \"Use your client's MCP \
      OAuth sign-in flow.\".to_string() } else { format!(\"Run \
      `codex mcp login {server_name}`.\") };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 112; end_line = 118;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let deadline = if self.connection.startup_is_dormant() { \
      tokio::time::Instant::now() + grace } else { *self \
      .optional_startup_deadline .get_or_init(|| \
      tokio::time::Instant::now() + grace) };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 479; end_line = 500;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let result = if !must_wait_for_startup && \
      !optional_mcp_startup_grace.is_zero() { let startup_deadline \
      = view.optional_startup_deadline(optional_mcp_startup_grace); \
      match tokio::time::timeout_at(startup_deadline, \
      view.connection.client()).await { Ok(result) => result, \
      Err(_) => { trace!(server_name = %server_name, \"omitting \
      pending optional MCP server\"); outcome.value = \"timeout\"; \
      return cached_tools; } } } else { if !must_wait_for_startup { \
      if let Some(cache) = \
      view.connection.client.tool_catalog_cache_context.as_ref() { \
      cache.optional_startup_deadline( tokio::time::Instant::now(), \
      optional_mcp_startup_grace, ); } let _ = \
      view.connection.client().await; } \
      view.connection.client().await };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 560; end_line = 566;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cached_tools = if startup_pending || \
      (accepts_cached_catalog && \
      view.connection.client.ready_client().is_none()) { \
      view.cached_startup_tools(cached_tools).await } else { None \
      };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 567; end_line = 600;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (client, mut server_tools, catalog_source) = if let \
      Some(cached_tools) = cached_tools { (None, cached_tools, \
      \"cached\") } else { if startup_pending && server_name.name() \
      != CODEX_APPS_MCP_SERVER_NAME && !(accepts_cached_catalog && \
      self.required_servers.binary_search(server_name).is_ok()) { \
      if let Some(warning_emitted) = \
      &view.connection.client.startup_warning_emitted && \
      !warning_emitted.swap(true, Ordering::Relaxed) { \
      warn!(target: \"codex_mcp_startup\", server_name = \
      ?server_name.name(), reason = \"startup still pending; \
      omitted from this turn\", \"MCP server unavailable\"); } \
      return None; } let Ok(mut client) = \
      view.connection.client().await else { trace!(server_name = \
      %server_name, \"omitting MCP server without an exact ready \
      client\"); return None; }; let raw_name = \
      catalog.server(server_name) .map_or(server_name.name(), \
      |server| server.name()); \
      view.refresh_notified_catalog(raw_name, &client).await; \
      client.tool_timeout = view.tool_timeout; let snapshot = \
      client.tool_catalog.read(Arc::new).await; let server_tools = \
      snapshot.tools.to_vec(); ( Some((Arc::new(client), \
      snapshot)), server_tools, \"live\", ) };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 620; end_line = 626;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let server_kind = if server_name.name() == \
      CODEX_APPS_MCP_SERVER_NAME { \"codex_apps\" } else if \
      plugin_id.is_some() { \"plugin\" } else { \"configured\" };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 681; end_line = 687;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let pending_tool_info = if model_visible { let tool_index = \
      tools.len(); tools.push(tool_info); \
      PendingCallToolInfo::BindingCatalog(tool_index) } else { \
      PendingCallToolInfo::Owned(tool_info.into()) };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 954; end_line = 984;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let factory = { let attempts = Arc::clone(&attempts); let \
      started = Arc::clone(&started); let release = \
      Arc::clone(&release); let finished = Arc::clone(&finished); \
      Arc::new(move || { let attempt = attempts.fetch_add(1, \
      Ordering::SeqCst); let recovered = recovered.clone(); let \
      started = Arc::clone(&started); let release = \
      Arc::clone(&release); let finished = Arc::clone(&finished); \
      async move { started.notify_one(); release.notified().await; \
      finished.notify_one(); match attempt { 0 | 1 => \
      Err(StartupOutcomeError::Failed { error: \"retry \
      failed\".to_string(), is_authentication_required: attempt == \
      0, http_status: None, retryable_since: None, \
      is_ema_authentication_required: false, shutdown: None, }), _ \
      => Ok(recovered), } } .boxed() .shared() }) };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2372; end_line = 2376;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let cache = if shared { \
      ConnectorRuntimeManager::new_without_cache() } else { \
      ConnectorRuntimeManager::without_shared_snapshot() };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5012; end_line = 5023;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let result = if attempt < 2 { Err(StartupOutcomeError::Failed \
      { error: \"recreated startup failed\".to_string(), \
      is_authentication_required: false, http_status: None, \
      retryable_since: None, is_ema_authentication_required: false, \
      shutdown: None, }) } else { Ok(recovered_client) };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5574; end_line = 5578;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected_auth_state = if allows_executor_auth { \
      McpAuthState::BearerToken } else { McpAuthState::Unsupported \
      };" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 152; end_line = 177;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let listed = if matches!(role, AcquisitionRole::Creator(_)) { \
      client.tool_catalog.read(|snapshot| snapshot).await } else { \
      let fetch_ticket = cache_context.map(|context| (context, \
      context.begin_fetch())); let (tools, meta) = \
      list_tools_for_client_uncached( &self.key.server_name, None, \
      \"shared_connection\", &client.client, \
      Some(self.key.startup_timeout), self.key.catalog_item_limit, \
      client.server_instructions.as_deref(), ) .await?; if let \
      Some((context, mut ticket)) = fetch_ticket { if \
      context.track_tool_list_changes { ticket.tool_list_revision = \
      Some(client.client.tool_list_revision()); } \
      context.publish_if_newest(ticket, &tools, meta.clone()); } \
      ToolCatalogSnapshot { revision: 0, tools: tools.into(), meta, \
      } };" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 362; end_line = 426;
    kind = "block"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (lease, role) = { let mut state = slot .state .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); if \
      matches!(&*state, SlotState::Retired) { return \
      Err(StartupOutcomeError::Cancelled); } let mut entries = self \
      .entries .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); \
      entries.retain(|entry| entry.strong_count() > 0); let \
      lease_cancellation = cancellation.child_token(); let existing \
      = entries .iter() .filter_map(Weak::upgrade) .filter(|entry| \
      { entry.key == key && !entry.sharing_declined.is_cancelled() \
      && entry.client.peek().is_none_or(|result| { \
      result.as_ref().is_ok_and(|client| { matches!( \
      client.connection_sharing, ConnectionSharing::Negotiated ) }) \
      }) }) .find_map(|entry| entry.owners.upgrade().map(|owner| \
      (entry, owner))); let (entry, owner, role) = if let \
      Some((entry, owner)) = existing { (entry, owner, \
      AcquisitionRole::Joiner) } else { let startup_cancellation = \
      CancellationToken::new(); let sharing_declined = \
      CancellationToken::new(); let started_at = Instant::now(); \
      let client = start(startup_cancellation.clone(), \
      Some(sharing_declined.clone())); \
      tokio::spawn(client.clone()); let owner = \
      Arc::new(LeaseOwners); let entry = Arc::new(Entry { runtime: \
      tokio::runtime::Handle::current(), key: key.clone(), client, \
      capabilities: Arc::clone(&capabilities), catalog: \
      Mutex::new(None), cancellation: startup_cancellation, \
      sharing_declined, owners: Arc::downgrade(&owner), pool: \
      Arc::downgrade(&self.entries), }); \
      entries.push(Arc::downgrade(&entry)); (entry, owner, \
      AcquisitionRole::Creator(started_at)) }; let lease = \
      Arc::new(ConnectionLease { entry, owner: \
      Mutex::new(Some(owner)), cancellation: lease_cancellation, \
      slot: Arc::clone(slot), server_lease: OnceLock::new(), }); \
      *state = SlotState::Acquired(Arc::downgrade(&lease.entry)); \
      (lease, role) };" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 392; end_line = 416;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (entry, owner, role) = if let Some((entry, owner)) = \
      existing { (entry, owner, AcquisitionRole::Joiner) } else { \
      let startup_cancellation = CancellationToken::new(); let \
      sharing_declined = CancellationToken::new(); let started_at = \
      Instant::now(); let client = \
      start(startup_cancellation.clone(), \
      Some(sharing_declined.clone())); \
      tokio::spawn(client.clone()); let owner = \
      Arc::new(LeaseOwners); let entry = Arc::new(Entry { runtime: \
      tokio::runtime::Handle::current(), key: key.clone(), client, \
      capabilities: Arc::clone(&capabilities), catalog: \
      Mutex::new(None), cancellation: startup_cancellation, \
      sharing_declined, owners: Arc::downgrade(&owner), pool: \
      Arc::downgrade(&self.entries), }); \
      entries.push(Arc::downgrade(&entry)); (entry, owner, \
      AcquisitionRole::Creator(started_at)) };" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 460; end_line = 480;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let opened = { let owner = self .owner .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); if \
      owner.is_none() { return Err(StartupOutcomeError::Cancelled); \
      } self.server_lease .get_or_init(|| ServerLease { id, opened, \
      requests: RequestScope::new( self.entry.runtime.clone(), \
      self.cancellation.clone(), ), }) .opened .clone() };" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 497; end_line = 503;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let server_lease = if \
      Arc::into_inner(owner.take()?).is_some() { \
      self.entry.cancellation.cancel(); \
      self.entry.remove_from_pool(); None } else { \
      Some(self.server_lease.get()?.clone()) };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 261; end_line = 278;
    kind = "block"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (pending, _terminal_action) = { let mut state = self \
      .requests .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); if \
      state.phase == RouterPhase::Closed { return; } if state.phase \
      == RouterPhase::Open { state.phase = RouterPhase::Closing; } \
      let pending = state .pending .extract_if(|_, responder| \
      responder.abandonment_events.is_some()) \
      .collect::<ResponderMap>(); state.terminal_actions += 1; \
      (pending, ElicitationDeliveryGuard(self.clone())) };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 347; end_line = 358;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (delivery_context, response_context) = if \
      matches!(&request, ElicitationRequest::UserVerification { .. \
      }) { ( \"failed to deliver user-verification request\", \
      \"user-verification response channel closed\", ) } else { ( \
      \"failed to deliver MCP elicitation request\", \"elicitation \
      request channel closed unexpectedly\", ) };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 383; end_line = 421;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let legacy_event = if abandonment_events.is_some() { let mut \
      state = self .requests .lock() .map_err(|_| \
      anyhow!(\"elicitation request router unavailable\"))?; \
      anyhow::ensure!( state.phase == RouterPhase::Open, \
      \"elicitation request router closed\" ); let mut responder = \
      state .pending .entry(request_key.clone()) \
      .insert_entry(ElicitationResponder { response: tx, \
      abandonment_events: None, }); if let Err(error) = \
      events.try_send(event) { responder.remove(); return \
      Err(error).context(delivery_context); } \
      responder.get_mut().abandonment_events = abandonment_events; \
      None } else { self.requests .lock() .map_err(|_| \
      anyhow!(\"elicitation request router unavailable\"))? \
      .pending .insert( request_key.clone(), ElicitationResponder { \
      response: tx, abandonment_events: None, }, ); Some(event) };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 499; end_line = 506;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = if expected_reviews == 0 { ElicitationResponse \
      { meta: None, ..approved_response() } } else { response };" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 218; end_line = 222;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let redirect_mode = if server.is_agent_plugin() { \
      StreamableHttpRedirectMode::AgentPluginV1 } else { \
      StreamableHttpRedirectMode::Legacy };" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 391; end_line = 395;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let discovery_timeout = if config.is_local_environment() { \
      OAuthDiscoveryTimeout::LOCAL } else { \
      OAuthDiscoveryTimeout::Requested };" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 253; end_line = 268;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let permissions = if server .source() \
      .is_host_owned_apps(server_key.name(), server.config()) { \
      McpServerPermissions::Thread } else if let Some(sandbox) = \
      environment_sandboxes.get(&server.config().environment_id) { \
      McpServerPermissions::Environment(Arc::clone(sandbox)) } else \
      if server.config().is_local_environment() || \
      matches!(server.source(), McpServerSource::SelectedPlugin(_)) \
      { McpServerPermissions::Thread } else { return None; };" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 702; end_line = 706;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let base_url = if base_url.contains(\"/backend-api\") || \
      base_url.contains(\"/api/codex\") { base_url } else { \
      format!(\"{base_url}/api/codex\") };" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 332; end_line = 336;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let key = if name == \"configured\" { \
      McpServerKey::unscoped(name) } else { \
      McpServerKey::in_environment(DEFAULT_MCP_SERVER_ENVIRONMENT_ID, \
      name) };" };
  { source = "codex-mcp/src/resource_client.rs"; line = 317; end_line = 327;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let result = if catalog && let Some((connection, timeout)) = \
      connections.early_apps_discovery() { connection \
      .with_early_apps_client(&self.runtime, timeout, list) .await? \
      } else { let (managed, timeout) = connections \
      .client_by_name(CODEX_APPS_MCP_SERVER_NAME) .await?; \
      list(managed.client, timeout).await? };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 220; end_line = 247;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let recovered = { let mut state = reconnect .state .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); \
      state.reconnect_in_flight = None; match &result { Ok(client) \
      => { state.current_client = Some(client.clone()); \
      state.last_error = None; state.consecutive_failures = 0; \
      state.retry_not_before = None; true } Err(error) => { \
      state.last_error = Some(error.clone()); \
      state.consecutive_failures = \
      state.consecutive_failures.saturating_add(1); let retry_after \
      = reconnect_backoff(state.consecutive_failures); \
      state.retry_not_before = Some(TokioInstant::now() + \
      retry_after); warn!( error = %error, retry_after_ms = \
      retry_after.as_millis(), \"Apps MCP startup reconnect failed; \
      continuing with cached tools\" ); false } } };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 493; end_line = 513;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let reason = if *is_authentication_required { \
      \"authentication required; sign in to the MCP server\" } else \
      if *http_status == Some(403) { \"HTTP 403 Forbidden\" } else \
      if *http_status == Some(404) { \"HTTP 404 Not Found\" } else \
      if http_status.is_some() { \"HTTP response error\" } else if \
      detail.contains(\"certificate\") { \"TLS certificate error\" \
      } else if detail.contains(\"dns error\") { \"DNS lookup \
      failed\" } else if detail.contains(\"Connection refused\") { \
      \"connection refused\" } else if \
      detail.contains(\"http/request failed\") { \"HTTP request \
      failed\" } else if detail.contains(\"timed out\") { \"startup \
      timed out\" } else { \"initialization failed\" };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 608; end_line = 612;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let advertised_catalog = if defer_startup { \
      tool_catalog_cache_context.clone() } else { \
      pool_catalog.clone() };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 639; end_line = 697;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (client, connection_slot) = if let Some((pool, key)) = \
      connection_pool { let slot = \
      Arc::new(ConnectionSlot::default()); let connection_slot = \
      Arc::clone(&slot); let startup = Arc::clone(&startup); let \
      cancel_token = cancel_token.clone(); let startup_complete = \
      Arc::clone(&startup_complete); let server_capabilities = \
      Arc::clone(&server_capabilities); let client = async move { \
      let attempt = pool .connect( slot, key, server_capabilities, \
      pool_catalog, cancel_token, |cancellation, sharing_declined| \
      { let mut shared_startup = (*startup).clone(); \
      shared_startup.cancel_token = cancellation; shared_startup \
      .start(sharing_declined, None) .boxed() .shared() }, ) \
      .await; let outcome = attempt.result.map(|mut client| { if \
      matches!(client.connection_sharing, \
      ConnectionSharing::Shared(_)) { client.shared_elicitation = \
      Some(Arc::new(startup.elicitation_requests.make_sender( \
      startup.server_key.clone(), \
      startup.server_key.name().to_owned(), \
      startup.tx_event.clone(), &startup.client_mcp_extensions, \
      ))); } client }); if let Some(measurement) = \
      attempt.measurement { let _ = \
      initial_measurement.set(measurement); } \
      startup_complete.store(true, Ordering::Release); outcome } \
      .boxed() .shared(); (client, Some(connection_slot)) } else { \
      let startup = startup.start( None, publish_apps); let client \
      = async move { let started_at = Instant::now(); let outcome = \
      startup.await; let _ = \
      initial_measurement.set(StartupMeasurement::new(started_at, \
      &outcome)); outcome } .boxed() .shared(); (client, None) };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 968; end_line = 1010;
    kind = "if"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (tools, next_cursor, response_meta) = if \
      is_codex_apps_mcp_server { let mut params = params; if let \
      Some(model) = model { let meta = \
      params.get_or_insert_default().meta.get_or_insert_default(); \
      meta.insert( codex_api::X_CODEX_TURN_METADATA_HEADER.into(), \
      serde_json::json!({\"model\": model}), ); } let response = \
      client .list_tools_with_connector_ids(params, timeout) \
      .await?; let tools = response .tools .into_iter() .map(|tool| \
      { codex_apps_tool_info_from_listed_tool( server_name, \
      server_instructions, tool, ) }) .collect(); (tools, \
      response.next_cursor, response.meta) } else { let response = \
      client.list_tools(params, timeout).await?; let tools = \
      response .tools .into_iter() .map(|tool| { \
      regular_mcp_tool_info_from_listed_tool( server_name, \
      server_instructions, tool, ) }) .collect(); ( tools, \
      response.next_cursor, response.meta.map(|meta| \
      serde_json::json!(meta)), ) };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1068; end_line = 1068;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let plural = if plugin_names.len() == 1 { \"\" } else { \"s\" \
      };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1072; end_line = 1072;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let separator = if index == 0 { \"\" } else { \", \" };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1074; end_line = 1078;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let ending = if remaining == 0 { \".\".to_string() } else { \
      format!(\", and {remaining} more.\") };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1107; end_line = 1113;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let annotated_description = if description.is_empty() { \
      plugin_source_note } else if \
      matches!(description.chars().last(), Some('.' | '!' | '?')) { \
      format!(\"{description} {plugin_source_note}\") } else { \
      format!(\"{description}. {plugin_source_note}\") };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1155; end_line = 1159;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let namespace_description = if has_connector_metadata { \
      connector_description } else { \
      server_instructions.map(str::to_string) };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1285; end_line = 1290;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (sharing_negotiation, send_elicitation) = if let \
      Some(sharing_declined) = sharing_declined { let (negotiation, \
      sender) = SharingNegotiation::new(send_elicitation, \
      sharing_declined); (Some(negotiation), sender) } else { \
      (None, send_elicitation) };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1708; end_line = 1724;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let launcher = if is_local_environment { \
      Arc::new(LocalStdioServerLauncher::new( \
      runtime_context.local_process_cwd(), )) as Arc<dyn \
      StdioServerLauncher> } else { let Some(environment) = \
      resolved_environment.as_ref() else { unreachable!( \
      \"non-local stdio MCP servers resolve an environment before \
      launch\" ); }; Arc::new(ExecutorStdioServerLauncher::new( \
      environment.get_exec_backend(), )) as Arc<dyn \
      StdioServerLauncher> };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1788; end_line = 1804;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let executor_resolves_bearer_token = if !is_local_environment \
      && bearer_token_env_var.is_some() { let Some(environment) = \
      resolved_environment.as_ref() else { return \
      Err(StartupOutcomeError::from(anyhow!( \"non-local HTTP MCP \
      server `{server_name}` did not resolve an execution \
      environment\" ))); }; environment .info() .await \
      .map_err(|error| StartupOutcomeError::from(anyhow!(error)))? \
      .capabilities .http_header_env_vars } else { false };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1805; end_line = 1824;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (http_client, resolved_bearer_token) = if \
      executor_resolves_bearer_token && let Some(env_var) = \
      bearer_token_env_var.as_ref() { ( \
      Arc::new(ExecutorEnvironmentHttpClient { \
      bearer_token_env_var: env_var.clone(), http_client, }) as \
      Arc<dyn codex_exec_server::HttpClient>, \
      Some(StreamableHttpBearerToken::ProvidedByHttpClient), ) } \
      else { let token = resolve_bearer_token( server_name, \
      bearer_token_env_var.as_deref(), server.credential_policy(), \
      ) .map_err(StartupOutcomeError::from)? \
      .map(StreamableHttpBearerToken::Resolved); (http_client, \
      token) };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1825; end_line = 1831;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let redirect_mode = if has_request_auth_provider || has_hook \
      { StreamableHttpRedirectMode::Disabled } else if \
      server.is_agent_plugin() { \
      StreamableHttpRedirectMode::AgentPluginV1 } else { \
      StreamableHttpRedirectMode::Legacy };" };
  { source = "codex-mcp/src/rmcp_client/status.rs"; line = 13; end_line = 28;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let reconnect_outcome = if let Some(reconnect) = \
      &self.startup_reconnect { let state = reconnect .state \
      .lock() .unwrap_or_else(std::sync::PoisonError::into_inner); \
      if state.reconnect_in_flight.is_some() { return \
      Status::Starting; } state .current_client .clone() .map(Ok) \
      .or_else(|| state.last_error.clone().map(Err)) } else { None \
      };" };
  { source = "codex-mcp/src/runtime.rs"; line = 526; end_line = 530;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let auth_generation = if auth_matches { \
      Arc::clone(&current.auth_generation) } else { Arc::new(()) };" };
  { source = "codex-mcp/src/runtime.rs"; line = 535; end_line = 539;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let startup_input = if input.startup_policy == \
      McpStartupPolicy::RetryFailedHttp { \
      current.startup_input.clone() } else { \
      Some(Arc::new(input.clone())) };" };
  { source = "codex-mcp/src/runtime.rs"; line = 700; end_line = 739;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let binding = if let (Some(catalog), Some(revisions)) = \
      (catalog, &stable_catalog_revisions) && let Some(binding) = \
      current .connections .rebind_catalog( catalog, revisions, \
      &config, current.plugins_available, required_servers, \
      required_plugins, ) .await { \
      tracing::Span::current().record(\"cache_hit\", true); \
      tracing::Span::current().record(\"catalog_reused\", true); \
      binding } else { \
      tracing::Span::current().record(\"cache_hit\", false); let \
      (binding, cacheable) = \
      Box::pin(current.connections.capture_binding_for_model( \
      model, config, current.plugins_available, required_servers, \
      required_plugins, )) .await; if !cacheable || \
      stable_catalog_revisions.is_none() || current .connections \
      .stable_catalog_revisions(required_servers, required_plugins) \
      .await != stable_catalog_revisions { return \
      Some(Arc::new(binding)); } binding };" };
  { source = "codex-mcp/src/runtime.rs"; line = 932; end_line = 938;
    kind = "block"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (generation, current) = { let generation = self \
      .catalog_publication .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); \
      (*generation, self.current.load_full()) };" };
  { source = "codex-mcp/src/runtime.rs"; line = 971; end_line = 977;
    kind = "block"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (generation, current) = { let generation = self \
      .catalog_publication .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); \
      (*generation, self.current.load_full()) };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1115; end_line = 1144;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let attribution = if current .connections \
      .wait_for_server_startup(server_key) .await && let \
      Some(revisions) = current .connections \
      .stable_catalog_revisions( &[], &HashSet::new(), ) .await { \
      Self::binding_from_published_runtime( Arc::clone(&current), \
      None, &[], &HashSet::new(), ) .await .map(|binding| \
      (revisions, binding)) } else { current .cached_binding \
      .lock() .unwrap_or_else(std::sync::PoisonError::into_inner) \
      .as_ref() .and_then(|cached| { \
      Some((cached.catalog_revisions.clone(), \
      cached.binding.upgrade()?)) }) };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1160; end_line = 1176;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let namespace = if let Some((revisions, binding)) = \
      attribution && current .connections \
      .stable_catalog_revisions( &[], &HashSet::new(), ) .await \
      .as_ref() == Some(&revisions) { binding \
      .tool_info(server_key, tool) .map(|info| \
      info.callable_namespace.clone()) } else { None };" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 28; end_line = 47;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let first = { let pool = pool.clone(); let key = key.clone(); \
      let slot = Arc::clone(&slot); let launch = \
      Arc::clone(&launch); async move { pool.connect( slot, key, \
      Arc::default(), None, CancellationToken::new(), &*launch, ) \
      .await .result } .boxed() .shared() };" };
  { source = "codex-mcp/src/sandbox_executable.rs"; line = 20; end_line = 23;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let probe = { let mut probes = PROBES.lock().await; \
      Arc::clone(probes.entry(executable.clone()).or_default()) };" };
  { source = "codex-mcp/src/server.rs"; line = 255; end_line = 287;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored_oauth_url = if runtime_auth_provider.is_none() && \
      !matches!(config.auth, McpServerAuth::EmaAuth) && \
      (!matches!(config.auth, McpServerAuth::ChatGpt) || \
      config.is_local_environment()) { match &config.transport { \
      McpServerTransportConfig::StreamableHttp { url, \
      bearer_token_env_var: None, http_headers, env_http_headers, \
      .. } if !http_headers.as_ref().is_some_and(|headers| { \
      headers.iter().any(|(name, value)| { \
      name.eq_ignore_ascii_case(\"authorization\") && \
      valid_http_header_value(value) }) }) && \
      !env_http_headers.as_ref().is_some_and(|headers| { \
      server.credential_policy() == \
      McpCredentialPolicy::HostFallbackAllowed && \
      headers.iter().any(|(name, env_var)| { \
      name.eq_ignore_ascii_case(\"authorization\") && \
      std::env::var(env_var).is_ok_and(|value| { \
      !value.trim().is_empty() && valid_http_header_value(&value) \
      }) }) }) => { Some(url) } \
      McpServerTransportConfig::StreamableHttp { .. } | \
      McpServerTransportConfig::Stdio { .. } => None, } } else { \
      None };" };
  { source = "codex-mcp/src/server.rs"; line = 326; end_line = 331;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let runtime_auth = if \
      server.request_auth_provider().is_none() { \
      runtime_auth_provider.and(auth).cloned() } else { None };" };
  { source = "codex-mcp/src/tools.rs"; line = 382; end_line = 386;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let hash_input = if attempt == 0 { raw_identity.to_string() } \
      else { format!(\"{raw_identity}\\0{attempt}\") };" };
]
