(*
   Completeness deepening round 62 (2026-12-26, tools line): body-level
   plain-identifier await let bindings with a plain-call receiver
   [let x = <callee>(<args>).await;] / [.await?;] (633 occurrences;
   see codex_body_let_await_plain_call_semantics for the census
   definition, the 64,250 primary-lens total and the shared semantic
   core).  This module bodies codex-mcp 81 occurrences semantic 1:1,
   each occurrence a record of source, line, end_line, pattern_kind
   ([ident]), await_kind ([plain-call]), context (what immediately
   precedes the binding), terminator ([semicolon]) and binding text
   verbatim with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them swallow code),
   in source order.  ococ overlap: OCaml binds a synchronously
   produced value with no [.await] suspension point; registered only,
   no replacement.
*)


open Codex_body_let_await_plain_call_semantics

let bodied_occurrences = 81

let all_occurrences : await_plain_call_let list = [
  { source = "codex-mcp/src/binding_clients.rs"; line = 118; end_line = 125;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resources = collect_paginated(\"resources/list\", timeout, \
      |params| { let client = Arc::clone(&client); async move { let \
      response = client.list_resources(params, timeout).await?; \
      Ok((response.resources, response.next_cursor)) } }) .await;" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 149; end_line = 156;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let templates = \
      collect_paginated(\"resources/templates/list\", timeout, \
      |params| { let client = Arc::clone(&client); async move { let \
      response = client.list_resource_templates(params, \
      timeout).await?; Ok((response.resource_templates, \
      response.next_cursor)) } }) .await;" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 196; end_line = 201;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let old = test_step( \"old\", AppToolApproval::Prompt, true, ) \
      .await;" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 208; end_line = 213;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let new = test_step( \"new\", AppToolApproval::Approve, false, \
      ) .await;" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 323; end_line = 328;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let old = test_step( \"old\", AppToolApproval::Prompt, true, ) \
      .await;" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 333; end_line = 338;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let new = test_step( \"new\", AppToolApproval::Approve, false, \
      ) .await;" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 359; end_line = 364;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let step = test_step( \"old\", AppToolApproval::Prompt, true, \
      ) .await;" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 395; end_line = 400;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let step = test_step( \"old\", AppToolApproval::Prompt, true, \
      ) .await;" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 439; end_line = 444;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let step = test_step( \"old\", AppToolApproval::Prompt, true, \
      ) .await;" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 497; end_line = 502;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let step = test_step( \"old\", AppToolApproval::Approve, true, \
      ) .await;" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 232; end_line = 232;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = fetch().await;" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 62; end_line = 69;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resources = collect_paginated(\"resources/list\", timeout, \
      |params| { let client = client.clone(); async move { let \
      response = client.list_resources(params, timeout).await?; \
      Ok((response.resources, response.next_cursor)) } }) .await;" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 108; end_line = 115;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let templates = \
      collect_paginated(\"resources/templates/list\", timeout, \
      |params| { let client = client.clone(); async move { let \
      response = client.list_resource_templates(params, \
      timeout).await?; Ok((response.resource_templates, \
      response.next_cursor)) } }) .await;" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 190; end_line = 190;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let binding = capture_binding(&Arc::new(manager)).await;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 339; end_line = 375;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_results = join_all( self.servers .iter() \
      .filter(|(name, _)| include_server(name)) .map(|(server_name, \
      view)| async move { \
      view.connection.client.reconnect_failed_startup().await; let \
      has_cached_tools = view.connection.client.has_cached_tools(); \
      let startup_complete = view .connection .client \
      .startup_complete .load(Ordering::Acquire); let server_tools = \
      view .listed_catalog(server_name.name(), \
      &self.tool_plugin_context, exposure) .instrument(trace_span!( \
      \"list_tools_for_server\", server_name = %server_name, \
      has_cached_tools, startup_complete )) .await; let result = \
      match server_tools { Ok(catalog) => Ok(catalog), Err(error) => \
      { trace!( server_name = %server_name, has_cached_tools, \
      startup_complete, \"MCP server tools unavailable while \
      building tool list\" ); Err(error) } }; \
      (server_name.to_owned(), result) }), ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 862; end_line = 862;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ready = \
      create_ready_async_managed_client(Vec::new()).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 949; end_line = 949;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recovered = create_test_managed_client(Vec::new()).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1061; end_line = 1067;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_test_apps_client( tool.tool.clone(), \
      list_started, release_list, Arc::default(), ) .await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2870; end_line = 2870;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let step = capture_binding(&manager).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2972; end_line = 2978;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager_a = create_test_manager_with_ready_apps_client( \
      cache_context_a.clone(), \"a_only\", \
      Some(Arc::clone(&list_started)), \
      Some(Arc::clone(&release_list)), ) .await?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3324; end_line = 3325;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let managed_client = \
      create_ready_async_managed_client(vec![create_test_tool(\"rmcp\", \
      \"echo\")]).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3424; end_line = 3424;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cached_binding = capture_binding(&manager).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3473; end_line = 3473;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let step = capture_binding(&manager).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3516; end_line = 3516;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = capture_binding(&manager).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3765; end_line = 3765;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ready = \
      create_ready_async_managed_client(vec![create_test_tool(\"ready\", \
      \"echo\")]).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3807; end_line = 3807;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = capture_binding(&Arc::new(manager)).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4245; end_line = 4249;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ready_apps_client = \
      create_test_managed_client(vec![create_test_tool( \
      CODEX_APPS_MCP_SERVER_NAME, \"client_local_tool\", )]) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4254; end_line = 4255;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_client = \
      create_test_managed_client(vec![create_test_tool(\"first\", \
      \"first_tool\")]).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4256; end_line = 4257;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_client = \
      create_test_managed_client(vec![create_test_tool(\"second\", \
      \"second_tool\")]).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4380; end_line = 4381;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let managed_client = \
      create_ready_async_managed_client(vec![create_test_tool(\"rmcp\", \
      \"echo\")]).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4411; end_line = 4411;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = \
      create_test_managed_client(vec![create_test_tool(\"docs\", \
      \"search\")]).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4463; end_line = 4463;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = \
      create_ready_async_managed_client(vec![create_test_tool(\"docs\", \
      \"search\")]).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4497; end_line = 4497;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = \
      create_test_managed_client(vec![create_test_tool(\"docs\", \
      \"search\")]).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4544; end_line = 4544;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let first_client = \
      create_test_managed_client(vec![create_test_tool(\"first\", \
      \"search\")]).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4545; end_line = 4546;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_client = \
      create_test_managed_client(vec![create_test_tool(\"second\", \
      \"lookup\")]).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4661; end_line = 4661;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = \
      create_ready_async_managed_client(vec![create_test_tool(\"ready\", \
      \"search\")]).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4902; end_line = 4906;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let recovered_client = \
      create_test_managed_client(vec![create_test_tool( \
      CODEX_APPS_MCP_SERVER_NAME, \"drive_search\", )]) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4971; end_line = 4971;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let step = capture_binding(&manager).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4998; end_line = 5002;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let recovered_client = \
      create_test_managed_client(vec![create_test_tool( \
      CODEX_APPS_MCP_SERVER_NAME, \"drive_search\", )]) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5050; end_line = 5050;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failed_binding = capture_binding(&manager).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5122; end_line = 5126;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let recovered_client = \
      create_test_managed_client(vec![create_test_tool( \
      CODEX_APPS_MCP_SERVER_NAME, \"drive_search\", )]) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5214; end_line = 5214;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recovered_step = capture_binding(&manager).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5237; end_line = 5238;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let managed_client = \
      create_ready_async_managed_client(vec![create_test_tool(server_name, \
      \"search\")]).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6281; end_line = 6286;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = manager_with_reusable_ready_server( &config, \
      &runtime_context, vec![create_test_tool(\"docs\", \"write\")], \
      ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6290; end_line = 6297;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = reconcile_reusable_server_with_mcp_config( \
      &previous, \"docs\", config.clone(), runtime_context.clone(), \
      mcp_config, ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6518; end_line = 6518;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let old_binding = capture_binding(&previous).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6683; end_line = 6683;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let old_step = capture_binding(&previous).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6728; end_line = 6728;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let new_step = capture_binding(&reconciled).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6829; end_line = 6829;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let retry = capture_binding(&reconciled).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6873; end_line = 6878;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = manager_with_reusable_ready_server( &config, \
      &runtime_context, vec![create_test_tool(\"docs\", \
      \"search\")], ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6880; end_line = 6880;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = reconcile_reusable_server(&previous, config, \
      runtime_context.clone()).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6899; end_line = 6899;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let managed_client = create_test_managed_client(tools).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6945; end_line = 6945;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let managed_client = create_test_managed_client(tools).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6964; end_line = 6965;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reused = reconcile_reusable_server(&previous, \
      config.clone(), runtime_context.clone()).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6969; end_line = 6969;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let removed = reconcile_reusable_server(&reused, config, \
      runtime_context).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7014; end_line = 7014;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = reconcile_reusable_server(&previous, config, \
      runtime_context).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7174; end_line = 7179;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = manager_with_reusable_ready_server( &config, \
      &runtime_context, vec![create_test_tool(\"docs\", \
      \"search\")], ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7181; end_line = 7181;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = reconcile_reusable_server(&previous, config, \
      runtime_context).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7214; end_line = 7219;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = manager_with_reusable_ready_server( &config, \
      &runtime_context, vec![create_test_tool(\"docs\", \
      \"search\")], ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7221; end_line = 7221;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = reconcile_reusable_server(&previous, \
      refreshed_config, runtime_context).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7256; end_line = 7261;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = manager_with_reusable_ready_server( &config, \
      &runtime_context, vec![create_test_tool(\"docs\", \
      \"search\")], ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7321; end_line = 7326;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = manager_with_reusable_ready_server( &config, \
      &runtime_context, vec![create_test_tool(\"docs\", \
      \"search\")], ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7415; end_line = 7422;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = reconcile_reusable_server_with_mcp_config( \
      &previous, \"docs\", config.clone(), runtime_context.clone(), \
      mcp_config.as_ref().clone(), ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7478; end_line = 7483;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = manager_with_reusable_ready_server( &config, \
      &runtime_context, vec![create_test_tool(\"docs\", \
      \"search\")], ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7486; end_line = 7486;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = reconcile_reusable_server(&previous, config, \
      runtime_context).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7574; end_line = 7574;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = reconcile_reusable_server(&previous, config, \
      runtime_context).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7604; end_line = 7609;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = manager_with_reusable_ready_server( \
      &previous_config, &runtime_context, \
      vec![create_test_tool(\"docs\", \"search\")], ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7610; end_line = 7610;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = reconcile_reusable_server(&previous, \
      next_config, runtime_context).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7679; end_line = 7686;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let unchanged = reconcile_reusable_server_with_mcp_config( \
      &previous, \"docs\", server_config.clone(), \
      runtime_context.clone(), config_for_root(original_root), ) \
      .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7690; end_line = 7697;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let replacement = reconcile_reusable_server_with_mcp_config( \
      &unchanged, \"docs\", server_config, runtime_context, \
      replacement_config, ) .await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7847; end_line = 7847;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let old_step = capture_binding(&previous).await;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7859; end_line = 7859;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let new_step = capture_binding(&reconciled).await;" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 191; end_line = 200;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let identity = resolve_ema_account_idp_identity( idp, \
      client_id, &tokens.id_token.raw_jwt, \
      tokens.refresh_token.clone(), (), \
      Arc::clone(&self.http_client), \
      StreamableHttpRedirectMode::Legacy, ) .await?;" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 602; end_line = 611;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let auth_status_entries = compute_auth_statuses( \
      mcp_servers.iter(), config.mcp_oauth_credentials_store_mode, \
      config.auth_keyring_backend_kind, auth, auth_manager, \
      &config.ema_state, &runtime_context, ) .await;" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 647; end_line = 653;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = \
      collect_mcp_server_status_snapshot_from_manager( \
      &mcp_connection_manager, auth_status_entries, server_keys, \
      detail, ) .await;" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 194; end_line = 200;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = \
      collect_mcp_server_status_snapshot_from_manager( &manager, \
      auth_status_entries, server_keys, \
      McpSnapshotDetail::ToolsAndAuthOnly, ) .await;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 963; end_line = 1020;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = collect_paginated_with_limit(\"tools/list\", \
      timeout, catalog_item_limit, |params| { let client = \
      Arc::clone(client); let meta = &meta; let first_page = \
      params.as_ref().is_none_or(|params| params.cursor.is_none()); \
      async move { let (tools, next_cursor, response_meta) = if \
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
      serde_json::json!(meta)), ) }; if first_page { *meta .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) = \
      response_meta.map(Arc::new); } Ok((tools, next_cursor)) } }) \
      .await?;" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 72; end_line = 78;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_test_apps_client( tool, \
      Some(Arc::clone(&list_started)), \
      Some(Arc::clone(&release_list)), Arc::clone(&list_requests), ) \
      .await?;" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 97; end_line = 97;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = start(\"lookup\").await?;" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 99; end_line = 99;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = start(\"peer_lookup\").await?;" };
  { source = "codex-mcp/src/runtime/status.rs"; line = 161; end_line = 170;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_statuses = compute_auth_statuses( servers.iter(), \
      config.mcp_oauth_credentials_store_mode, \
      config.auth_keyring_backend_kind, self.auth.as_ref(), \
      self.auth_manager.as_ref(), &config.ema_state, \
      &runtime_context, ) .await;" };
]
