(*
   Completeness deepening round 54 (2026-12-25, tools line):
   body-level remaining panic-variant extraction let
   bindings [let <pat> = <expr>.unwrap();] /
   [.unwrap_err();] / [.expect_err(msg);] (517 occurrences
   over 16 of the 18 owning crates; see
   codex_body_let_unwrap_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies
   codex-mcp 59 occurrences (test-file 58)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple]), tail_kind ([unwrap] / [unwrap_err] /
   [expect_err]), context (what immediately precedes
   the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string
   literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order. ococ overlap: OCaml [Option.get] /
   [Result.get_ok] panic on the wrong variant too but
   there is no [expect_err] message surface or
   method-tail extraction grammar; registered only,
   no replacement.
*)

open Codex_body_let_unwrap_semantics

let bodied_occurrences = 59

let all_occurrences : unwrap_let list = [
  { source = "codex-mcp/src/auth_changes_tests.rs"; line = 33; end_line = 33;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let service = server.serve(transport).await.unwrap();" };
  { source = "codex-mcp/src/auth_changes_tests.rs"; line = 72; end_line = 74;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = start(Arc::clone(&client), &capabilities, \
     Some(receiver)) .await? .unwrap();" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 184; end_line = 184;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = server.received_requests().await.unwrap();" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 343; end_line = 350;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = old_call .call( Some(serde_json::json!({\"query\": \
     \"codex\"})), None, None, ) .await .expect_err(\"a call bound to \
     a closed connection must fail\");" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 379; end_line = 386;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = prepared .call( Some(serde_json::json!({\"query\": \
     \"codex\"})), None, None, ) .await .expect_err(\"a call from an \
     older catalog must be rejected\");" };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 197; end_line = 197;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let registration = rebuilt.server(&key).unwrap();" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 79; end_line = 82;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut slow_view = manager .servers \
     .remove(&McpServerKey::unscoped(slow_name)) .unwrap();" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 568; end_line = 578;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = list_tools_for_client_uncached( \"legacy\", None, \
     \"test\", &client, Some(Duration::from_secs(5)), \
     crate::pagination::MAX_MCP_CATALOG_ITEMS, None, ) .await \
     .expect_err(\"repeated pagination cursor must fail discovery\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 677; end_line = 684;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = prepared .call( Some(serde_json::json!({})), None, \
     Some(Duration::from_secs(1)), ) .await .expect_err(\"trusted \
     access lookup should consume the call timeout\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 722; end_line = 725;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let view = manager .servers \
     .get_mut(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) \
     .unwrap();" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 726; end_line = 726;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connection = Arc::get_mut(&mut view.connection).unwrap();" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 822; end_line = 822;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connection = Arc::get_mut(&mut \
     manager.servers.get_mut(&key).unwrap().connection).unwrap();" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 905; end_line = 908;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut deferred = manager .servers \
     .remove(&McpServerKey::unscoped(\"deferred\")) .unwrap();" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1953; end_line = 1960;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = router .resolve( \"server\".to_string(), \
     NumberOrString::String(cancelled_id.into()), response.clone(), ) \
     .await .expect_err(\"cancelled request should be removed \
     immediately\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3498; end_line = 3498;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let apps_view = manager.servers.get_mut(&apps_key).unwrap();" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4423; end_line = 4436;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pending_call = tokio::time::timeout( \
     Duration::from_millis(50), manager.call_tool( \
     &McpServerKey::unscoped(\"docs\"), \"search\", None, None, \
     Some(Duration::from_secs(5)), false, ), ) .await \
     .expect(\"ready-only invocation must not wait for pending server \
     startup\") .expect_err(\"pending server must not accept \
     ready-only calls\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4447; end_line = 4457;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ready_error = manager .call_tool( \
     &McpServerKey::unscoped(\"docs\"), \"search\", None, None, \
     Some(Duration::from_secs(5)), false, ) .await \
     .expect_err(\"ready server should reach the uninitialized test \
     transport\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4481; end_line = 4491;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let filtered_error = manager .call_tool( \
     &McpServerKey::unscoped(\"docs\"), \"search\", None, None, \
     Some(Duration::from_secs(5)), false, ) .await \
     .expect_err(\"disabled tools should not be callable\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4514; end_line = 4516;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mismatched_environment = manager \
     .resolve_tool_call_server(\"docs\", \"search\", \
     Some(\"executor-b\")) .expect_err(\"calls must reject a server \
     from a different environment\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4525; end_line = 4538;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pending_call = tokio::time::timeout( \
     Duration::from_millis(50), manager.call_tool( server, \
     \"search\", None, None, Some(Duration::from_secs(5)), false, ), \
     ) .await .expect(\"environment-scoped calls must not wait for \
     pending server startup\") .expect_err(\"pending server must not \
     accept environment-scoped calls\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4772; end_line = 4774;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shutdown_error = shutdown_task .await .expect_err(\"caller \
     shutdown task should be aborted\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6548; end_line = 6553;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = old_call .call_with_preparation( None, || async { \
     panic!(\"stale call preparation must not run\"); }) .await \
     .expect_err(\"a call from the old catalog must be rejected\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6555; end_line = 6560;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = unrelated_call .call_with_preparation( None, || \
     async { Err(anyhow!(\"unrelated preparation reached\")) }) \
     .await .expect_err(\"stop before the unrelated tool executes\");" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 346; end_line = 349;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let frame = tokio::time::timeout(Duration::from_secs(2), \
     self.frames.recv()) .await .expect(\"expected a frame from the \
     client\") .unwrap();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 428; end_line = 428;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempt = attach.await.unwrap();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 436; end_line = 436;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let measurement = attempt.measurement.unwrap();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 447; end_line = 447;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempt = attach.await.unwrap();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 506; end_line = 506;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = second.await.result.unwrap();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 510; end_line = 521;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other = pool .connect( Arc::default(), key, Arc::default(), \
     None, CancellationToken::new(), &launch, ) .await .result \
     .unwrap();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 527; end_line = 547;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prepared = crate::binding::PreparedMcpCall::new( \
     Arc::new(crate::connection_manager::McpConnectionSet::empty( \
     true, )), Arc::new(client.clone()), Arc::new(config), \
     client.tool_catalog.read(Arc::new).await, \
     create_test_tool(\"test_server\", \"test\"), \
     crate::server::McpServerMetadata { environment_id: \
     \"local\".to_string(), server_key: \
     McpServerKey::unscoped(\"test_server\"), pollutes_memory: false, \
     origin: None, supports_parallel_tool_calls: true, \
     default_tools_approval_mode: None, tool_approval_modes: \
     Default::default(), }, None, false, ) .unwrap();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 582; end_line = 587;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prepared_error = prepared .call_with_preparation( None, || \
     async { panic!(\"released bindings must not perform irreversible \
     preparation\") }) .await .unwrap_err();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 691; end_line = 700;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = tokio::time::timeout(Duration::from_secs(10), async \
     { tokio::select! { first = &mut first => first, _ = &mut second \
     => panic!(\"the joining chat should still be starting\"), } }) \
     .await .expect(\"the joining chat must start before the first \
     finishes\") .result .unwrap();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 724; end_line = 724;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = attempt.result.unwrap();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 768; end_line = 779;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = pool .connect( Arc::default(), key.clone(), \
     Arc::default(), None, CancellationToken::new(), &launch, ) \
     .await .result .unwrap();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 789; end_line = 803;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = tokio::time::timeout( Duration::from_secs(1), \
     pool.connect( Arc::default(), key.clone(), Arc::default(), None, \
     CancellationToken::new(), &launch, ), ) .await .expect(\"new \
     chats must not wait for existing calls\") .result .unwrap();" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 893; end_line = 902;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = callback( rmcp::model::RequestId::Number(0), \
     Elicitation::OpenAiForm { meta: None, message: \
     \"unexpected\".to_string(), requested_schema: json!({}), }, ) \
     .await .unwrap();" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 23; end_line = 23;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authority = manager.authority.lock().unwrap().clone().unwrap();" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authority = manager.authority.lock().unwrap().clone().unwrap();" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 156; end_line = 156;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authority = manager.authority.lock().unwrap().clone().unwrap();" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 192; end_line = 192;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authority = manager.authority.lock().unwrap().clone().unwrap();" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 218; end_line = 218;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (responder, terminal_action) = \
     router.take_responder(&key).unwrap().unwrap();" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 271; end_line = 271;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authority = manager.authority.lock().unwrap().clone().unwrap();" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 630; end_line = 633;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = sender(RequestId::Number(7), elicitation) \
     .now_or_never() .expect(\"closed event channel must not leave an \
     elicitation pending\") .expect_err(\"closed event channel must \
     fail the elicitation\");" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 938; end_line = 938;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = events.recv().await.unwrap();" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 1022; end_line = 1036;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = tokio::time::timeout( \
     std::time::Duration::from_secs(1), sender( RequestId::Number(7), \
     Elicitation::UserVerification { meta: None, title: \
     \"Approve\".into(), description: String::new(), challenge: \
     \"AQID\".into(), }, ), ) .await .expect(\"an inactive host must \
     not wait for a response\") .unwrap();" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 1088; end_line = 1088;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let mut authority = manager.authority.lock().unwrap();" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 45; end_line = 60;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = collect_paginated( \"resources/list\", None, \
     |params| async move { let cursor = params.and_then(|params| \
     params.cursor); let next = match cursor.as_deref() { None => \
     \"first\", Some(\"first\") => \"second\", Some(\"second\") => \
     \"first\", Some(cursor) => return Err(anyhow!(\"unexpected \
     cursor: {cursor}\")), }; Ok((Vec::<()>::new(), \
     Some(next.to_string()))) }, ) .await .expect_err(\"a repeated \
     cursor must fail\");" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 73; end_line = 85;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = collect_paginated( \"tools/list\", None, move \
     |_params| { let observed = Arc::clone(&observed); async move { \
     let page = observed.fetch_add(1, Ordering::Relaxed); \
     Ok((Vec::<()>::new(), Some(page.to_string()))) } }, ) .await \
     .expect_err(\"unbounded pagination must fail\");" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 96; end_line = 102;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = collect_paginated( \"tools/list\", None, |_params| \
     async { Ok((vec![(); MAX_MCP_CATALOG_ITEMS + 1], None)) }, ) \
     .await .expect_err(\"an oversized catalog page must fail\");" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 112; end_line = 124;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = collect_paginated( \"tools/list\", None, |params| \
     async move { match params.and_then(|params| params.cursor) { \
     None => Ok((vec![(); MAX_MCP_CATALOG_ITEMS], \
     Some(\"last\".to_string()))), Some(cursor) if cursor == \"last\" \
     => Ok((vec![()], None)), Some(cursor) => \
     Err(anyhow!(\"unexpected cursor: {cursor}\")), } }, ) .await \
     .expect_err(\"catalog items must be bounded across pages\");" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 137; end_line = 152;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = collect_paginated( \"resources/list\", None, move \
     |_params| { let observed = Arc::clone(&observed); async move { \
     observed.fetch_add(1, Ordering::Relaxed); Ok(( Vec::<()>::new(), \
     Some(\"x\".repeat(MAX_MCP_PAGINATION_CURSOR_BYTES + 1)), )) } }, \
     ) .await .expect_err(\"an oversized pagination cursor must \
     fail\");" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 165; end_line = 171;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = collect_paginated( \"resources/templates/list\", \
     None, |_params| async { Err::<(Vec<()>, Option<String>), \
     _>(anyhow!(\"page failed\")) }, ) .await .expect_err(\"a page \
     error must fail\");" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 178; end_line = 187;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = collect_paginated( \"resources/list\", None, \
     |_params| async { \
     tokio::time::sleep(Duration::from_secs(31)).await; \
     Ok((Vec::<()>::new(), None)) }, ) .await \
     .expect_err(\"pagination without a configured timeout must still \
     be bounded\");" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 200; end_line = 216;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = collect_paginated(\"tools/list\", \
     Some(Duration::from_secs(5)), move |params| { let observed = \
     Arc::clone(&observed); async move { let cursor = \
     params.and_then(|params| params.cursor); \
     observed.lock().expect(\"request lock\").push(cursor.clone()); \
     tokio::time::sleep(Duration::from_secs(2)).await; match \
     cursor.as_deref() { None => Ok((vec![\"first\"], \
     Some(\"second\".to_string()))), Some(\"second\") => \
     Ok((vec![\"second\"], Some(\"third\".to_string()))), \
     Some(\"third\") => Ok((vec![\"third\"], None)), Some(cursor) => \
     Err(anyhow!(\"unexpected cursor: {cursor}\")), } } }) .await \
     .expect_err(\"the combined page duration must exceed the shared \
     timeout\");" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 507; end_line = 512;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = parse_agent_plugin_mcp_config( &plugin_root, \
     &plugin_root.join(\"data\"), \
     r#\"{\"$schema\":\"https://agent-plugins.org/schemas/2.0.0/mcp.schema.json\",\"mcpServers\":{}}\"#, \
     ) .expect_err(\"unsupported schema\");" };
  { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 60; end_line = 66;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let note = tool .tool .description .as_deref() .unwrap() \
     .strip_prefix(\"Search. \") .unwrap();" };
  { source = "codex-mcp/src/rmcp_client_credential_policy_tests.rs"; line = 10; end_line = 11;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = resolve_bearer_token(\"docs\", Some(env_var), \
     McpCredentialPolicy::ExecutorOnly) .expect_err(\"executor \
     credential names must never resolve on the host\");" };
  { source = "codex-mcp/src/runtime.rs"; line = 1665; end_line = 1670;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call .call_with_preparation( None, || async { \
     Err(anyhow::anyhow!(\"reached refreshed call preparation\")) }) \
     .await .expect_err(\"stop before dispatch\");" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 129; end_line = 129;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other = other.await.result.unwrap();" };
]
