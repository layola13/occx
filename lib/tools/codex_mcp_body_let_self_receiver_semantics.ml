(*
   Completeness deepening round 50 (2026-12-25, tools line):
   body-level remaining self-receiver let bindings
   [let <pat> = self.<member>...;] (465 occurrences over 17 of
   the 18 owning crates; see
   codex_body_let_self_receiver_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core). This module bodies the codex-mcp 98 occurrences (test-file 17) semantic 1:1,
   each occurrence a record of source, line, end_line,
   pattern_kind ([ident] / [mut-ident] / [tuple] / [struct]),
   member_kind ([field] / [method] / [self-clone] /
   [tuple-field]), context (what immediately precedes the
   binding), terminator ([semicolon]) and binding text
   verbatim with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them swallow
   code), in source order. ococ overlap: OCaml records and
   objects spell receiver access without a Rust [self]
   surface; registered only, no replacement.
*)

open Codex_body_let_self_receiver_semantics

let bodied_occurrences = 98

let all_occurrences : self_receiver_let list = [
  { source = "codex-mcp/src/auth.rs"; line = 95; end_line = 95;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let session_owner = self.owner.as_ref().map_err(Clone::clone)?\
      ;" };
  { source = "codex-mcp/src/auth.rs"; line = 96; end_line = 96;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request_owner = self.provider.0.add_auth_headers(headers)?\
      ;" };
  { source = "codex-mcp/src/auth.rs"; line = 187; end_line = 187;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let selected = self.auth.resolve(headers).await?;" };
  { source = "codex-mcp/src/auth_changes_tests.rs"; line = 29; end_line = 29;
    pattern_kind = "ident"; member_kind = "self-clone";
    context = "block-head"; terminator = "semicolon";
    text = "let server = self.clone();" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 217; end_line = 217;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let owner = self.owner_key()?;" };
  { source = "codex-mcp/src/binding.rs"; line = 119; end_line = 119;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let source = self.sources.get(server)?;" };
  { source = "codex-mcp/src/binding.rs"; line = 120; end_line = 120;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let info = self.catalog.calls.get(server)?.get(tool)?;" };
  { source = "codex-mcp/src/binding.rs"; line = 508; end_line = 508;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_name = self.server_name();" };
  { source = "codex-mcp/src/binding.rs"; line = 509; end_line = 509;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool_name = self.tool_info().tool.name.to_string();" };
  { source = "codex-mcp/src/binding.rs"; line = 510; end_line = 577;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let operation = self.client .tool_catalog .run_with_snapshot(&\
      self.catalog_snapshot, |permit| async { let (arguments, meta) \
      = prepare().await?; let timeout_deadline = effective_timeout.m\
      ap(|timeout| tokio::time::Instant::now() + timeout); let add_t\
      rusted_access_context = self.connections.add_trusted_access_co\
      ntext( self.tool_info(), &self.server_metadata, arguments.as_r\
      ef(), meta, ); let meta = match effective_timeout.zip(timeout_\
      deadline) { Some((timeout, deadline)) => { tokio::time::timeou\
      t_at(deadline, add_trusted_access_context) .await .map_err(|_|\
       { codex_rmcp_client::request_timeout_error(\"tools/call\", ti\
      meout) })? } None => add_trusted_access_context.await, }; let \
      timeout = match effective_timeout.zip(timeout_deadline) { Some\
      ((timeout, deadline)) => { let remaining = deadline.saturating\
      _duration_since(tokio::time::Instant::now()); if remaining.is_\
      zero() { return Err(codex_rmcp_client::request_timeout_error( \
      \"tools/call\", timeout, )); } if requested_timeout.is_some() \
      { ToolCallTimeout::Overall(Some(remaining)) } else { ToolCallT\
      imeout::PerRequest { initial: remaining, follow_up: timeout, }\
       } } None => ToolCallTimeout::Overall(None), }; let policy_met\
      a = self.connections.network_policy_meta_for_call( &self.clien\
      t, Some(self.permission_profile()), self.server_environment_id\
      (), meta, ); let admit = move || { let _catalog_permit = &perm\
      it; admit() }; let options = ToolCallOptions { timeout, on_pro\
      gress, }; self.client .call_tool(tool_name.clone(), arguments,\
       policy_meta, options, admit) .await .with_context(|| { format\
      !(\"tool call failed for `{server_name}/{tool_name}`\") }) });" };
  { source = "codex-mcp/src/binding.rs"; line = 517; end_line = 522;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let add_trusted_access_context = self.connections.add_trusted_\
      access_context( self.tool_info(), &self.server_metadata, argum\
      ents.as_ref(), meta, );" };
  { source = "codex-mcp/src/binding.rs"; line = 555; end_line = 560;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy_meta = self.connections.network_policy_meta_for_cal\
      l( &self.client, Some(self.permission_profile()), self.server_\
      environment_id(), meta, );" };
  { source = "codex-mcp/src/catalog.rs"; line = 634; end_line = 634;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut disabled_server_names = self.disabled_server_names;" };
  { source = "codex-mcp/src/catalog.rs"; line = 635; end_line = 635;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut requirements_disabled_server_names = self.requirements\
      _disabled_server_names;" };
  { source = "codex-mcp/src/catalog.rs"; line = 636; end_line = 636;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ema_idp = self.ema_idp;" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 133; end_line = 133;
    pattern_kind = "tuple"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let (_current, snapshot) = self.read_current().await;" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 142; end_line = 142;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.read().await;" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 168; end_line = 168;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut current = self.current.write().await;" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 220; end_line = 220;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut retry_after = self.retry_after.lock().await;" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 233; end_line = 233;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut current = self.current.write().await;" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 327; end_line = 327;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let admission = self.calls.acquire().await.ok()?;" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 329; end_line = 329;
    pattern_kind = "tuple"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let (current, snapshot) = self.read_current().await;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 171; end_line = 171;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.identity.as_ref()?;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 178; end_line = 178;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let client = self.client.client().await.ok()?;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 212; end_line = 212;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let result = self.client().await;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 274; end_line = 274;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let retries = self.connection.startup_retries;" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 313; end_line = 313;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let timeout = self.refresh_timeout;" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; member_kind = "self-clone";
    context = "block-head"; terminator = "semicolon";
    text = "let server = self.clone();" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 145; end_line = 145;
    pattern_kind = "tuple"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let (managed, timeout) = self.client(server).await?;" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 157; end_line = 157;
    pattern_kind = "tuple"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let (managed, timeout) = self.client(server).await?;" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 183; end_line = 183;
    pattern_kind = "tuple"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let (managed, timeout) = self.client(server).await?;" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 259; end_line = 259;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = self.initialized_apps_client().await?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 317; end_line = 317;
    pattern_kind = "tuple"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let (tools, errors, _) = self.list_catalogs_with_errors(includ\
      e_server).await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 409; end_line = 409;
    pattern_kind = "tuple"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let (connection, _) = self.early_apps_discovery()?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 415; end_line = 415;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let grace = self.config.as_ref()?.optional_mcp_startup_grace;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 459; end_line = 459;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let required = self.required_servers.binary_search(server_name\
      ).is_ok();" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 619; end_line = 619;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let plugin_id = self.plugin_id_for_server(server_name);" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 760; end_line = 760;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let view = self.servers.get(key)?;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 779; end_line = 779;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let binding = self.bind_catalog(catalog, clients, Arc::clone(c\
      onfig), plugins_available);" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 915; end_line = 915;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = self.call_source(tool_info.get().server_key(), to\
      ol_catalog_snapshot)?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 412; end_line = 412;
    pattern_kind = "ident"; member_kind = "self-clone";
    context = "block-head"; terminator = "semicolon";
    text = "let server = self.clone();" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 478; end_line = 478;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let server = self.server.clone();" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 520; end_line = 520;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let server = self.server.clone();" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 521; end_line = 521;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let disconnect = self.disconnect.clone();" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 506; end_line = 506;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tasks = self.slot.shutdown_tasks.get_or_init(TaskTracker::\
      new);" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 134; end_line = 134;
    pattern_kind = "ident"; member_kind = "self-clone";
    context = "block-head"; terminator = "semicolon";
    text = "let server = self.clone();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 268; end_line = 268;
    pattern_kind = "ident"; member_kind = "tuple-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let frames = self.0.clone();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 318; end_line = 318;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let pool = self.pool.clone();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 319; end_line = 319;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = self.key.clone();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 320; end_line = 320;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transport = self.transport.clone();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 355; end_line = 355;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let attach = self.attach();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 356; end_line = 356;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let open = self.next(\"codex/connection/open\").await;" };
  { source = "codex-mcp/src/elicitation.rs"; line = 286; end_line = 286;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let notified = self.terminal_actions_finished.notified();" };
  { source = "codex-mcp/src/elicitation.rs"; line = 493; end_line = 493;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = self.router.clone();" };
  { source = "codex-mcp/src/elicitation.rs"; line = 494; end_line = 494;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authority = self.authority.clone();" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 363; end_line = 363;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let active_elicitations = self.active_elicitations.clone();" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 370; end_line = 370;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = self.response.clone();" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 169; end_line = 169;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let was_disabled = self.store_mode == OAuthCredentialsStoreMod\
      e::Disabled;" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 179; end_line = 179;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let idp = self.registration.idp();" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 304; end_line = 304;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut grant = self.account_grant(client_id).await?;" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 316; end_line = 316;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.account_grant(client_id).await?;" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 357; end_line = 357;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let result = self.exchange( None).await;" };
  { source = "codex-mcp/src/event_stream.rs"; line = 120; end_line = 120;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut cancellation_receiver = self.cancellation_receiver.clo\
      ne();" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 252; end_line = 252;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let server = self.mcp_server_catalog.server(server_key)?;" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 311; end_line = 311;
    pattern_kind = "mut-ident"; member_kind = "self-clone";
    context = "block-head"; terminator = "semicolon";
    text = "let mut config = self.clone();" };
  { source = "codex-mcp/src/parent_socket.rs"; line = 71; end_line = 75;
    pattern_kind = "mut-ident"; member_kind = "tuple-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut matches = self.0.iter().filter(|binding| { plugin.plug\
      in_id() == binding.plugin_id && registration.name() == binding\
      .server_name && *id == binding.id });" };
  { source = "codex-mcp/src/resource_client.rs"; line = 161; end_line = 161;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = self.client.take();" };
  { source = "codex-mcp/src/resource_client.rs"; line = 286; end_line = 286;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connections = self.runtime.latest_connections();" };
  { source = "codex-mcp/src/resource_client.rs"; line = 310; end_line = 310;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connections = self.runtime.latest_host_owned_codex_apps_co\
      nnections()?;" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 109; end_line = 109;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let turn_id = self.current_turn_id.clone();" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 355; end_line = 380;
    pattern_kind = "struct"; member_kind = "self-clone";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let Self { ema_auth, originator, server_key, server, store_mod\
      e, keyring_backend_kind, oauth_refresh_mode, tx_event, elicita\
      tion_requests, codex_apps_tools_cache_context, tool_catalog_ca\
      che_context, runtime_context, resolved_environment, runtime_au\
      th_provider, client_elicitation_capability, client_mcp_extensi\
      ons, auth_changes, protocol_mode, session_tags, catalog_item_l\
      imit, cancel_token, startup_complete, startup_warning_emitted,\
       server_capabilities, } = self.clone();" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 772; end_line = 772;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = self.client.clone();" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 837; end_line = 837;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let context = self.codex_apps_tools_cache_context.as_ref()?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 406; end_line = 406;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = self.current_apps_binding().await?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 422; end_line = 422;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = self.current_apps_binding().await?;" };
  { source = "codex-mcp/src/runtime.rs"; line = 472; end_line = 472;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime.rs"; line = 485; end_line = 485;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime.rs"; line = 626; end_line = 626;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let generation = self.resource_cache_generation.load(Ordering:\
      :Acquire);" };
  { source = "codex-mcp/src/runtime.rs"; line = 648; end_line = 648;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime.rs"; line = 765; end_line = 765;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load();" };
  { source = "codex-mcp/src/runtime.rs"; line = 773; end_line = 773;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load();" };
  { source = "codex-mcp/src/runtime.rs"; line = 783; end_line = 783;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime.rs"; line = 843; end_line = 843;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime.rs"; line = 858; end_line = 858;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime.rs"; line = 872; end_line = 872;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime.rs"; line = 1034; end_line = 1034;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime.rs"; line = 1055; end_line = 1055;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime.rs"; line = 1097; end_line = 1097;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime.rs"; line = 1184; end_line = 1184;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime.rs"; line = 1208; end_line = 1208;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime.rs"; line = 1229; end_line = 1229;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load();" };
  { source = "codex-mcp/src/runtime.rs"; line = 1245; end_line = 1245;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current = self.current.load();" };
  { source = "codex-mcp/src/runtime.rs"; line = 1298; end_line = 1298;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current = self.latest_connections();" };
  { source = "codex-mcp/src/runtime.rs"; line = 1493; end_line = 1493;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let environment = self.resolve_server_environment(server_name,\
       config)?;" };
  { source = "codex-mcp/src/runtime/status.rs"; line = 42; end_line = 42;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/runtime/status.rs"; line = 86; end_line = 86;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let current = self.current.load_full();" };
  { source = "codex-mcp/src/trusted_access.rs"; line = 198; end_line = 198;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let auth = self.auth_manager.auth().await?;" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 115; end_line = 115;
    pattern_kind = "mut-ident"; member_kind = "tuple-field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut sequence = self.0.lock().expect(\"auth sequence\");" };
]
