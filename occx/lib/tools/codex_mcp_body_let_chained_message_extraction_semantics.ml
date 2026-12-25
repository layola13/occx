(*
   Completeness deepening round 66 (2026-12-26, tools line): body-level
   chained-receiver message-annotated extraction let bindings
   [let x = <recv>.method(..).expect(msg);] /
   [let x = <recv>?.context(msg)?;] /
   [let x = <place>.with_context(|| ..)?;]
   (81 of 410 occurrences; see
   codex_body_let_chained_message_extraction_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core).  This module bodies codex-mcp 81
   occurrences semantic 1:1, each occurrence a
   record of source, line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple]), receiver_kind ([method-call] / [try] /
   [field] / [place] / [macro-call] / [turbofish-call]), tail_kind
   ([expect] / [context] / [with_context]), context (what
   immediately precedes the binding), terminator ([semicolon]) and
   binding text verbatim with whitespace outside string literals
   collapsed (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap: OCaml binds a
   synchronously produced value and raises or returns a result
   explicitly; there is no [.expect(msg)] / anyhow [context]
   extraction convention; registered only, no replacement.
*)


open Codex_body_let_chained_message_extraction_semantics

let bodied_occurrences = 81

let all_occurrences : chained_message_extraction_let list = [
  { source = "codex-mcp/src/binding_tests.rs"; line = 202; end_line = 205;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let old_call = old .step \
      .prepare_call(&McpServerKey::unscoped(SERVER_NAME), \
      TOOL_NAME) \
      .expect(\"old step should prepare the advertised tool\");"; };
  { source = "codex-mcp/src/binding_tests.rs"; line = 214; end_line = 217;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let new_call = new .step \
      .prepare_call(&McpServerKey::unscoped(SERVER_NAME), \
      TOOL_NAME) \
      .expect(\"new step should prepare the advertised tool\");"; };
  { source = "codex-mcp/src/binding_tests.rs"; line = 329; end_line = 332;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let old_call = old .step \
      .prepare_call(&McpServerKey::unscoped(SERVER_NAME), \
      TOOL_NAME) \
      .expect(\"old step should prepare the advertised tool\");"; };
  { source = "codex-mcp/src/binding_tests.rs"; line = 365; end_line = 368;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prepared = step .step \
      .prepare_call(&McpServerKey::unscoped(SERVER_NAME), \
      TOOL_NAME) \
      .expect(\"step should prepare the advertised tool\");"; };
  { source = "codex-mcp/src/binding_tests.rs"; line = 401; end_line = 404;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prepared = step .step \
      .prepare_call(&McpServerKey::unscoped(SERVER_NAME), \
      TOOL_NAME) \
      .expect(\"step should prepare the advertised tool\");"; };
  { source = "codex-mcp/src/binding_tests.rs"; line = 445; end_line = 448;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prepared = step .step \
      .prepare_call(&McpServerKey::unscoped(SERVER_NAME), \
      TOOL_NAME) \
      .expect(\"step should prepare the advertised tool\");"; };
  { source = "codex-mcp/src/binding_tests.rs"; line = 503; end_line = 506;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let call = step .step \
      .prepare_call(&McpServerKey::unscoped(SERVER_NAME), \
      TOOL_NAME) .expect(\"prepared call\");"; };
  { source = "codex-mcp/src/catalog.rs"; line = 887; end_line = 889;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-attribute";
    terminator = "semicolon";
    text = "let previous = self .server_by_name(&name) \
      .expect(\"materialized MCP server must have a catalog registration\");"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 263; end_line = 263;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let config = \
      servers.get_mut(\"enterprise\").expect(\"EMA server\");"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 273; end_line = 275;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let registration = config .ema_registration() \
      .expect(\"finalized EMA registration\");"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 375; end_line = 377;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let resolved = catalog \
      .server(&McpServerKey::unscoped(\"docs\")) \
      .expect(\"resolved server\");"; };
  { source = "codex-mcp/src/codex_apps/file_params_tests.rs"; line = 42; end_line = 42;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let meta = meta.as_object().expect(\"meta object\");"; };
  { source = "codex-mcp/src/connection_manager/network_policy.rs"; line = 60; end_line = 63;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let provider = self .network_policy_metadata .as_ref() \
      .context(\"MCP network policy metadata source is unavailable\")?;"; };
  { source = "codex-mcp/src/connection_manager/network_policy.rs"; line = 64; end_line = 65;
    pattern_kind = "ident"; receiver_kind = "place";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let permission_profile = permission_profile \
      .context(\"MCP server has no captured permission authority\")?;"; };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 174; end_line = 177;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let view = manager .servers \
      .get_mut(&McpServerKey::unscoped(\"docs\")) \
      .expect(\"docs server\");"; };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 188; end_line = 190;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prepared = binding \
      .prepare_call(&McpServerKey::unscoped(\"docs\"), \"echo\") \
      .expect(\"prepare advertised tool\");"; };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 226; end_line = 226;
    pattern_kind = "mut-ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let mut received = \
      result.structured_content.expect(\"echoed wire metadata\");"; };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 252; end_line = 254;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let key = runtime \
      .resource_cache_key(CODEX_APPS_MCP_SERVER_NAME) \
      .context(\"Apps registration was removed\")?;"; };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 275; end_line = 278;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let mut initialized = self .initialized_apps .clone() \
      .context(\"Apps discovery is disabled\")?;"; };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 44; end_line = 47;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let parent = spans .iter() .find(|span| span.name == \
      \"mcp.binding.startup_wait\") .expect(\"aggregate wait\");"; };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 50; end_line = 57;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let span = spans .iter() .find(|span| { span.name == \
      SERVER_WAIT && span.attributes.contains(&name) && \
      span.attributes.contains(&outcome) }) \
      .expect(\"server wait with expected name and outcome\");"; };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 151; end_line = 151;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let client = \
      apps.ready_client().context(\"Apps client is not ready\")?;"; };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 863; end_line = 866;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let view = self .servers .get(&server) \
      .context(\"Apps runtime is unavailable\")?;"; };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 877; end_line = 877;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let info = \
      matches.next().context(\"App hook tool is unavailable\")?;"; };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 882; end_line = 889;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let info = normalize_tools_for_model_with_prefix( tools, \
      self.prefix_mcp_tool_names, \
      &self.non_prefixed_mcp_tool_servers, exposure, ) .pop() \
      .context(\"App hook tool is unavailable\")?;"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 789; end_line = 789;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let view = \
      manager.servers.get_mut(&key).expect(\"registered REPL view\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 792; end_line = 792;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let view = \
      manager.servers.get_mut(&key).expect(\"registered REPL view\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2165; end_line = 2165;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool = \
      model_tools.into_iter().next().expect(\"one tool\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2200; end_line = 2200;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool = \
      model_tools.into_iter().next().expect(\"one tool\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2764; end_line = 2770;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool = tools .iter() .find(|tool| { \
      tool.canonical_tool_name() == \
      ToolName::namespaced(\"mcp__codex_apps\", \
      \"calendar_create_event\") }) \
      .expect(\"tool from shared cache\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2878; end_line = 2883;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prepared = step .prepare_call( \
      &McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \
      \"client_local_tool\", ) \
      .expect(\"client-local tool should be callable\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3315; end_line = 3315;
    pattern_kind = "ident"; receiver_kind = "place";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let server_infos = \
      timeout_result.expect(\"server info lookup should not block on startup\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3336; end_line = 3339;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool = tools .iter() .find(|tool| \
      tool.canonical_tool_name() == ToolName::namespaced(\"rmcp\", \
      \"echo\")) \
      .expect(\"split MCP tool namespace and name should resolve\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3425; end_line = 3434;
    pattern_kind = "tuple"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (switched, cacheable) = manager \
      .capture_binding_for_model( Some(\"alternate\"), \
      Arc::clone(cached_binding.config()), false, &[], \
      &HashSet::new(), ) .now_or_never() \
      .expect(\"switching models should not wait for Apps startup\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3827; end_line = 3839;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cache_context = cache .context( \"pending\", \
      &server_config, &runtime_context, None, ( \
      &ElicitationCapability::default(), \
      &ClientMcpExtensions::default(), ), None, ) \
      .expect(\"shared pending MCP catalog\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4092; end_line = 4104;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cache_context = McpToolCatalogCache::default() .context( \
      \"server_a\", &server_config, &runtime_context, None, ( \
      &ElicitationCapability::default(), \
      &ClientMcpExtensions::default(), ), None, ) \
      .expect(\"server A cache context\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4182; end_line = 4194;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cache_context = McpToolCatalogCache::default() .context( \
      \"cached\", &server_config, &runtime_context, None, ( \
      &ElicitationCapability::default(), \
      &ClientMcpExtensions::default(), ), None, ) \
      .expect(\"shared catalog\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4392; end_line = 4395;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool = tools .iter() .find(|tool| \
      tool.canonical_tool_name() == \
      ToolName::namespaced(\"mcp__rmcp\", \"echo\")) \
      .expect(\"legacy-prefixed MCP tool name should resolve\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4522; end_line = 4524;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let server = manager .resolve_tool_call_server(\"docs\", \
      \"search\", Some(\"executor-a\")) \
      .expect(\"the declared owner must resolve\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4823; end_line = 4823;
    pattern_kind = "ident"; receiver_kind = "place";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tools = \
      timeout_result.expect(\"shared empty cache should not block\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4882; end_line = 4888;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool = tools .iter() .find(|tool| { \
      tool.canonical_tool_name() == \
      ToolName::namespaced(\"mcp__codex_apps\", \
      \"calendar_create_event\") }) \
      .expect(\"tool from shared cache\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4972; end_line = 4977;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prepared = step .prepare_call( \
      &McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \
      \"drive_search\", ) \
      .expect(\"recovered tool should have a prepared call\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5664; end_line = 5664;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let executor = \
      environments.get_environment(id).expect(\"attached executor\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6520; end_line = 6525;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let old_call = old_binding .prepare_call( \
      &McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \
      \"startup\", ) .expect(\"startup call\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6526; end_line = 6528;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let unrelated_call = old_binding \
      .prepare_call(&McpServerKey::unscoped(\"docs\"), \
      \"unrelated\") .expect(\"unrelated call\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6685; end_line = 6705;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut cache = cache .context( \"docs\", &config, \
      &runtime_context, None, ( &ElicitationCapability::default(), \
      &ClientMcpExtensions::default(), ), Some(( \
      previous.servers[&McpServerKey::unscoped(\"docs\")] \
      .connection .identity .as_ref() .unwrap(), \
      crate::McpProtocolMode::Legacy, false, )), ) \
      .expect(\"cache context\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6747; end_line = 6749;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prepared = old_step \
      .prepare_call(&McpServerKey::unscoped(\"docs\"), \
      \"old_search\") .expect(\"prepared call\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6781; end_line = 6785;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let docs = \
      reconciled.servers[&McpServerKey::unscoped(\"docs\")] \
      .connection .client .ready_client() .expect(\"ready client\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7425; end_line = 7429;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let authority = reconciled .elicitation_requests .authority \
      .lock() .expect(\"elicitation authority lock\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7530; end_line = 7533;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let view = previous .servers \
      .get_mut(&McpServerKey::unscoped(\"docs\")) \
      .expect(\"test server should exist\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7657; end_line = 7660;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut view = previous .servers \
      .remove(&McpServerKey::unscoped(\"docs\")) \
      .expect(\"test server\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7848; end_line = 7850;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let old_call = old_step \
      .prepare_call(&McpServerKey::unscoped(\"docs\"), \"search\") \
      .expect(\"old step should prepare search\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7860; end_line = 7862;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let new_call = new_step \
      .prepare_call(&McpServerKey::unscoped(\"docs\"), \"search\") \
      .expect(\"new step should prepare search\");"; };
  { source = "codex-mcp/src/ema_auth.rs"; line = 80; end_line = 80;
    pattern_kind = "ident"; receiver_kind = "place";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let manager = \
      auth_manager.context(\"enterprise MCP requires an account owner\")?;"; };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 74; end_line = 74;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let auth = manager.auth_cached().context(\"account auth\")?;"; };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 893; end_line = 895;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let sample = effective \
      .get(&McpServerKey::unscoped(\"sample\")) \
      .expect(\"user server should exist\");"; };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 896; end_line = 898;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let docs = effective .get(&McpServerKey::unscoped(\"docs\")) \
      .expect(\"configured server should exist\");"; };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 899; end_line = 901;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let codex_apps = effective \
      .get(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) \
      .expect(\"codex apps server should exist\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 92; end_line = 92;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let local = \
      outcome.servers.get(\"local\").expect(\"local server\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 118; end_line = 118;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let remote = \
      outcome.servers.get(\"remote\").expect(\"remote server\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 372; end_line = 374;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let canonical_plugin_root = resolved_plugin_root \
      .canonicalize() .expect(\"canonical plugin root\");"; };
  { source = "codex-mcp/src/resource_client.rs"; line = 378; end_line = 380;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let result = result .result_as::<McpEventListResult>() \
      .context(\"events/list returned invalid event definitions\")?;"; };
  { source = "codex-mcp/src/resource_origin.rs"; line = 270; end_line = 272;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool_info = binding .tool_info(&server, &origin.tool) \
      .context(\"originating MCP tool is unavailable\")?;"; };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 2018; end_line = 2018;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let meta = tool.meta.as_ref().expect(\"meta\");"; };
  { source = "codex-mcp/src/runtime.rs"; line = 860; end_line = 863;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let config = current .config .as_ref() \
      .context(\"Apps runtime is unavailable\")?;"; };
  { source = "codex-mcp/src/runtime.rs"; line = 1659; end_line = 1664;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let call = refreshed .prepare_call( \
      &crate::McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \
      \"search\", ) .expect(\"refreshed call\");"; };
  { source = "codex-mcp/src/runtime.rs"; line = 1705; end_line = 1710;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let call = rebound .prepare_call( \
      &crate::McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \
      \"search\", ) .expect(\"rebound call\");"; };
  { source = "codex-mcp/src/runtime.rs"; line = 1863; end_line = 1865;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let client = local .resolve_http_client(\"http\", &config) \
      .expect(\"a local runtime permits the helper\");"; };
  { source = "codex-mcp/src/runtime.rs"; line = 1880; end_line = 1882;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let first_client = runtime_context \
      .resolve_http_client(\"http\", &config) \
      .expect(\"first local HTTP capability should resolve\");"; };
  { source = "codex-mcp/src/runtime.rs"; line = 1883; end_line = 1885;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let repeated_client = runtime_context \
      .resolve_http_client(\"http\", &config) \
      .expect(\"repeated local HTTP capability should resolve\");"; };
  { source = "codex-mcp/src/runtime.rs"; line = 1886; end_line = 1888;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let resolved_environment = runtime_context \
      .resolve_server_environment(\"http\", &config) \
      .expect(\"local HTTP environment should resolve\");"; };
  { source = "codex-mcp/src/runtime.rs"; line = 1889; end_line = 1891;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let startup_client = runtime_context \
      .http_client_for_server(&config, \
      resolved_environment.as_ref()) \
      .expect(\"startup local HTTP capability should resolve\");"; };
  { source = "codex-mcp/src/runtime.rs"; line = 1892; end_line = 1895;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cloned_client = runtime_context .clone() \
      .resolve_http_client(\"http\", &config) \
      .expect(\"cloned local HTTP capability should resolve\");"; };
  { source = "codex-mcp/src/runtime.rs"; line = 1971; end_line = 1974;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let remote_environment = runtime_context \
      .resolve_server_environment(\"http\", &remote_http) \
      .expect(\"remote HTTP MCP should resolve\") \
      .expect(\"remote HTTP MCP should have an environment\");"; };
  { source = "codex-mcp/src/runtime.rs"; line = 1975; end_line = 1977;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let remote_client = runtime_context \
      .resolve_http_client(\"http\", &remote_http) \
      .expect(\"remote HTTP capability should resolve\");"; };
  { source = "codex-mcp/src/sandbox_metadata_tests.rs"; line = 32; end_line = 35;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let entries = serialized \
      .pointer(\"/permissionProfile/file_system/entries\") \
      .and_then(Value::as_array) \
      .expect(\"workspace-write profile should contain filesystem entries\");"; };
  { source = "codex-mcp/src/tool_request_meta.rs"; line = 58; end_line = 61;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let meta = meta .as_mut() .and_then(Value::as_object_mut) \
      .context(\"missing MCP request metadata object\")?;"; };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 219; end_line = 219;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut requests = \
      client.requests.lock().expect(\"inspect recorded requests\");"; };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 554; end_line = 554;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let requests = \
      client.requests.lock().expect(\"recorded requests\");"; };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 622; end_line = 622;
    pattern_kind = "tuple"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let (requested, release) = \
      client.response_gate.as_ref().expect(\"gated response\");"; };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 625; end_line = 625;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let requests = \
      client.requests.lock().expect(\"inspect request\");"; }
]
