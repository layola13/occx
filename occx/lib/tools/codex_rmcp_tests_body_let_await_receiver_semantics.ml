(*
   Completeness deepening round 63 (2026-12-26, tools line): body-level
   plain-identifier await let bindings with a receiver expression
   [let x = <recv>.<method>(<args>).await;] /
   [let x = <Path>::<fn>(<args>).await;] / [let x = <place>.await;]
   (183 of 757 occurrences; see
   codex_body_let_await_receiver_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies rmcp-client tests 183 occurrences semantic 1:1,
   each occurrence a record of source, line, end_line, pattern_kind
   ([ident]), await_kind ([method-call] / [path-call] / [place] /
   [paren-callee]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments dropped
   where collapsing would let them swallow code), in source order.
   ococ overlap: OCaml binds a synchronously produced value with no
   [.await] suspension point; registered only, no replacement.
*)


open Codex_body_let_await_receiver_semantics

let bodied_occurrences = 183

let all_occurrences : await_receiver_let list = [
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 127; end_line = 127;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 220; end_line = 220;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 241; end_line = 241;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = client.list_tools(page.clone(), None).await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 247; end_line = 247;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let resources = client.list_resources(page.clone(), None).await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 249; end_line = 249;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let templates = client.list_resource_templates(page, \
      None).await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 259; end_line = 259;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 290; end_line = 290;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 335; end_line = 337;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = client .list_tools( None, \
      Some(Duration::from_secs(5))) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 353; end_line = 353;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let redirect_target = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 362; end_line = 362;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 374; end_line = 389;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_streamable_http_client_with_protocol_mode( \
      \"discovery-redirect-test\", &format!(\"{}/mcp\", \
      resource_server.uri()), None, Some(HashMap::from([( \
      \"x-api-key\".to_string(), \"sensitive-key\".to_string(), )])), \
      None, OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      Environment::default_for_tests().get_http_client(), None, \
      McpProtocolMode::V20260728, ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 406; end_line = 406;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 429; end_line = 444;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_streamable_http_client_with_protocol_mode( \
      \"legacy-redirect-test\", &format!(\"{}/mcp\", server.uri()), \
      None, Some(HashMap::from([( \"x-api-key\".to_string(), \
      \"sensitive-key\".to_string(), )])), None, \
      OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      Environment::default_for_tests().get_http_client(), None, \
      McpProtocolMode::Legacy, ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 454; end_line = 454;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let destination = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 455; end_line = 455;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 508; end_line = 508;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 532; end_line = 532;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 564; end_line = 564;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 589; end_line = 589;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 614; end_line = 614;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 656; end_line = 656;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 705; end_line = 705;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 789; end_line = 791;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = client .list_tools( None, \
      Some(Duration::from_secs(5))) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 795; end_line = 802;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool( \"echo\".to_string(), \
      Some(json!({\"tenant\": \"acme\"})), |_| Ok(None), \
      Some(Duration::from_secs(5)), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 813; end_line = 813;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 858; end_line = 858;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 921; end_line = 921;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 966; end_line = 966;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1010; end_line = 1010;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1065; end_line = 1065;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1129; end_line = 1129;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1167; end_line = 1167;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1208; end_line = 1208;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1246; end_line = 1246;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1324; end_line = 1324;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1352; end_line = 1352;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = client.list_tools( None, None).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1410; end_line = 1410;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1541; end_line = 1541;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1566; end_line = 1566;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::builder().start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1629; end_line = 1629;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1662; end_line = 1662;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1709; end_line = 1709;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 12; end_line = 12;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 39; end_line = 46;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = client .call_tool( \"record\".into(), \
      Some(reply.clone()), |_| Ok(None), None, ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 61; end_line = 68;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = client .call_tool( \"record\".into(), \
      Some(reply.clone()), |_| Ok(None), None, ) .await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 92; end_line = 92;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 151; end_line = 171;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = client .call_tool( \"echo\".to_string(), \
      Some(json!({\"message\": phase})), |capabilities| { let mut meta \
      = json!({\"callId\": phase, \"openai/readOnly\": false}); if \
      capabilities .experimental .as_ref() .is_some_and(|experimental| \
      { experimental.contains_key(\"codex/network-policy-meta\") }) { \
      anyhow::ensure!(!fail_policy, \"policy source unavailable\"); \
      meta[\"codex/network-policy-meta\"] = json!({\"enabled\": \
      false}); } Ok(Some(meta)) }, None, ) .await;" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 129; end_line = 129;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 195; end_line = 195;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 223; end_line = 225;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = client .list_tools( None, \
      Some(Duration::from_secs(15))) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 264; end_line = 273;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = RmcpClient::new_stdio_client_with_protocol_mode( \
      server.clone().into(), vec![OsString::from(fixture_mode)], env, \
      &[], \
      Some(std::env::current_dir()?.to_string_lossy().into_owned()), \
      launcher, mode, ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 288; end_line = 290;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = client .list_tools( None, \
      Some(Duration::from_secs(10))) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 121; end_line = 137;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_streamable_http_client_with_protocol_mode_and_redirect_mode( \
      \"mrtr-test\", &format!(\"{}/mcp\", server.uri()), None, None, \
      None, None, OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      Environment::default_for_tests().get_http_client(), None, \
      McpProtocolMode::V20260728, \
      codex_rmcp_client::StreamableHttpRedirectMode::Legacy, \
      codex_rmcp_client::McpOAuthRefreshMode::Legacy, hook, ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 195; end_line = 195;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 218; end_line = 224;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .send_custom_request_with_timeout( \
      \"tools/call\", Some(json!({\"name\": \"confirm\", \
      \"arguments\": {}})), Some(Duration::from_secs(5)), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 241; end_line = 241;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 310; end_line = 341;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let results = \
      futures::future::try_join_all(callers.map(|(client, caller)| { \
      let inputs = Arc::clone(&inputs); let sender: SendElicitation = \
      Box::new(move |id, request| { \
      inputs.lock().unwrap().push((caller, id)); let \
      Elicitation::Mcp(request) = request else { panic!(\"expected \
      standard MCP input\"); }; let meta = match request { \
      ElicitRequestParams::FormElicitationParams { meta, .. } | \
      ElicitRequestParams::UrlElicitationParams { meta, .. } => meta, \
      _ => panic!(\"expected form or URL input\"), }; assert_eq!( \
      meta.and_then(|meta| meta.get(\"inputContext\").cloned()), \
      Some(json!(\"server-context\")) ); \
      futures::future::ready(Ok(ElicitationResponse { action: \
      ElicitationAction::Accept, content: Some(json!({\"confirmed\": \
      true, \"caller\": caller})), meta: \
      Some(json!({\"clientContext\": \"preserved\"})), })) .boxed() \
      }); client.call_tool_with_elicitation( \"confirm\".into(), \
      Some(json!({\"mode\": mode})), move |_| \
      Ok(Some(json!({\"requestContext\": caller}))), \
      Some(Duration::from_secs(5)), Arc::new(sender), ) })) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 364; end_line = 364;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 499; end_line = 510;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool( \"confirm\".into(), \
      Some(json!({})), |_| { Ok(Some( json!({\"requestContext\": \
      \"caller-context\", \"openai/readOnly\": false}), )) }, \
      Some(Duration::from_secs(5)), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 531; end_line = 531;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 606; end_line = 612;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .read_resource_with_elicitation( \
      ReadResourceRequestParams::new(\"memo://requires-confirmation\"), \
      Some(Duration::from_secs(5)), Arc::new(sender), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 631; end_line = 631;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 697; end_line = 704;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool( \"confirm\".to_owned(), \
      Some(json!({})), |_| Ok(None), Some(Duration::from_secs(5)), ) \
      .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 721; end_line = 721;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 773; end_line = 780;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool( \"state-only\".into(), \
      Some(json!({})), |_| Ok(None), Some(Duration::from_secs(5)), ) \
      .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 53; end_line = 65;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_streamable_http_client_with_protocol_mode( \
      \"native-mrtr-test\", &format!(\"{}/mcp\", server.uri()), None, \
      None, None, OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      Environment::default_for_tests().get_http_client(), None, \
      McpProtocolMode::V20260728, ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 125; end_line = 125;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 241; end_line = 241;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 288; end_line = 288;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 317; end_line = 317;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 377; end_line = 377;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 436; end_line = 436;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 479; end_line = 479;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 529; end_line = 529;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 78; end_line = 78;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::builder().start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 221; end_line = 236;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool_with_admission( \
      \"research\".into(), None, |_| \
      Ok(Some(json!({\"requestContext\": \"caller\"}))), \
      ToolCallOptions { timeout: \
      ToolCallTimeout::Overall(Some(Duration::from_secs( 5))), \
      on_progress: Some(&|message| { \
      updates.lock().unwrap().push(message); Box::pin(async {}) }), }, \
      None, || Ok(()), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 380; end_line = 397;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = tokio::time::timeout( Duration::from_secs( 5), \
      client.call_tool_with_admission( \"research\".into(), None, |_| \
      Ok(Some(json!({\"requestContext\": \"caller\"}))), \
      ToolCallOptions { timeout: ToolCallTimeout::Overall(None), \
      on_progress: Some(&|message| { \
      updates.lock().unwrap().push(message); Box::pin(async {}) }), }, \
      Some(Arc::new(elicit)), || Ok(()), ), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 588; end_line = 588;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 635; end_line = 644;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = tokio::time::timeout( Duration::from_secs( 5), \
      client.call_tool( \"research\".into(), None, |_| \
      Ok(Some(json!({\"requestContext\": \"caller\"}))), \
      Some(Duration::from_millis( 500)), ), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 674; end_line = 686;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool_with_admission( \
      \"research\".into(), None, |_| \
      Ok(Some(json!({\"requestContext\": \"caller\"}))), \
      ToolCallTimeout::PerRequest { initial: Duration::from_secs( 1), \
      follow_up: Duration::from_secs( 5), }, None, || Ok(()), ) \
      .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 786; end_line = 800;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = tokio::time::timeout( Duration::from_secs( 5), \
      client.call_tool_with_admission( \"research\".into(), None, |_| \
      Ok(Some(json!({\"requestContext\": \"caller\"}))), \
      ToolCallTimeout::PerRequest { initial: Duration::from_secs( 1), \
      follow_up: Duration::from_secs( 1), }, None, || Ok(()), ), ) \
      .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 883; end_line = 895;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool_with_admission( \
      \"research\".into(), None, |_| \
      Ok(Some(json!({\"requestContext\": \"caller\"}))), \
      ToolCallTimeout::PerRequest { initial: Duration::from_secs( 1), \
      follow_up: Duration::from_secs( 1), }, None, || Ok(()), ) \
      .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 928; end_line = 942;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = tokio::time::timeout( Duration::from_secs( 5), \
      client.call_tool_with_admission( \"research\".into(), None, |_| \
      Ok(Some(json!({\"requestContext\": \"caller\"}))), \
      ToolCallTimeout::PerRequest { initial: Duration::from_millis( \
      500), follow_up: Duration::from_millis( 500), }, None, || \
      Ok(()), ), ) .await??;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 124; end_line = 124;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resource_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 125; end_line = 125;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 273; end_line = 273;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resource_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 274; end_line = 274;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 275; end_line = 275;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let redirect_target = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 346; end_line = 346;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resource_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 347; end_line = 347;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 409; end_line = 409;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resource_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 410; end_line = 410;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let redirect_target = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 497; end_line = 497;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resource_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 558; end_line = 558;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resource_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 559; end_line = 559;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 560; end_line = 560;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attacker_token_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 31; end_line = 43;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_streamable_http_client_with_protocol_mode( \
      \"sse-discovery-test\", &format!(\"{}/mcp\", server.uri()), \
      None, None, None, OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      Environment::default_for_tests().get_http_client(), None, \
      McpProtocolMode::V20260728, ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 80; end_line = 80;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 117; end_line = 117;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 169; end_line = 169;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 66; end_line = 75;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = RmcpClient::new_stdio_client_with_protocol_mode( \
      server.into(), vec![OsString::from(server_mode)], Some(env), \
      &[], Some(cwd.to_string_lossy().into_owned()), launcher, \
      protocol_mode, ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 99; end_line = 156;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initialized = client .initialize( \
      InitializeRequestParams::new( capabilities, \
      Implementation::new(\"codex-mcp-client\", \"0.0.0-test\"), ) \
      .with_protocol_version(ProtocolVersion::V_2025_06_18), \
      Some(handshake_timeout), Box::new(move |_request_id, request| { \
      let observed_elicitations = Arc::clone(&observed_elicitations); \
      async move { observed_elicitations.fetch_add(1, \
      Ordering::Relaxed); let \
      Elicitation::Mcp(ElicitRequestParams::FormElicitationParams { \
      requested_schema, .. }) = request else { \
      anyhow::bail!(\"expected a standard MCP form elicitation\"); }; \
      let content = if legacy_session { assert_eq!( \
      serde_json::to_value(requested_schema)?, json!({ \"type\": \
      \"object\", \"properties\": { \"name\": {\"type\": \"string\", \
      \"default\": \"John Doe\"}, \"age\": {\"type\": \"integer\", \
      \"default\": 30}, \"score\": {\"type\": \"number\", \"default\": \
      95.5}, \"status\": { \"type\": \"string\", \"enum\": \
      [\"active\", \"inactive\"], \"default\": \"active\", }, \
      \"verified\": {\"type\": \"boolean\", \"default\": true}, }, \
      \"required\": [], }), ); json!({ \"name\": \"John Doe\", \
      \"age\": 30, \"score\": 95.5, \"status\": \"active\", \
      \"verified\": true, }) } else { json!({\"approved\": true}) }; \
      Ok(ElicitationResponse { action: ElicitationAction::Accept, \
      content: Some(content), meta: None, }) } .boxed() }), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 175; end_line = 177;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = client .list_tools( None, \
      Some(Duration::from_secs(5))) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 186; end_line = 193;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool( \"echo\".to_owned(), \
      Some(json!({\"message\": \"hello stdio\"})), |_| Ok(None), \
      Some(Duration::from_secs(5)), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 100; end_line = 108;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = RmcpClient::new_stdio_client( \
      server.clone().into(), Vec::new(), overrides, &[], \
      Some(server_dir.clone()), \
      Arc::new(LocalStdioServerLauncher::new(source_dir.clone())), ) \
      .await?;" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 129; end_line = 136;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool( \"echo\".to_string(), \
      Some(json!({ \"message\": \"ca inheritance\", \"env_var\": \
      env_name })), |_| Ok(None), Some(Duration::from_secs(10)), ) \
      .await?;" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 160; end_line = 172;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = RmcpClient::new_stdio_client_with_protocol_mode( \
      server.clone().into(), Vec::new(), Some(HashMap::from([( \
      OsString::from(\"CODEX_MCP_PROTOCOL_VERSION\"), \
      OsString::from(\"2026-07-28\"), )])), &[], \
      Some(std::env::current_dir()?.to_string_lossy().into_owned()), \
      launcher, McpProtocolMode::V20260728, ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 194; end_line = 196;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = client .list_tools( None, \
      Some(Duration::from_secs(10))) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 198; end_line = 200;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resources = client .list_resources( None, \
      Some(Duration::from_secs(10))) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 202; end_line = 204;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let templates = client .list_resource_templates( None, \
      Some(Duration::from_secs(10))) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 227; end_line = 239;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = RmcpClient::new_stdio_client_with_protocol_mode( \
      server.clone().into(), Vec::new(), Some(HashMap::from([( \
      OsString::from(\"CODEX_MCP_PROTOCOL_VERSION\"), \
      OsString::from(version), )])), &[], \
      Some(std::env::current_dir()?.to_string_lossy().into_owned()), \
      launcher, McpProtocolMode::Legacy, ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 262; end_line = 272;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool( \"echo\".to_string(), \
      Some(json!({ \"message\": \"legacy environment\", \"env_var\": \
      \"CODEX_MCP_PROTOCOL_VERSION\", })), |_| Ok(None), \
      Some(Duration::from_secs(10)), ) .await?;" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 160; end_line = 160;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 165; end_line = 176;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = RmcpClient::new_streamable_http_client( \
      \"test-streamable-http\", &format!(\"{base_url}/mcp\"), None, \
      None, None, OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      Environment::default_for_tests().get_http_client(), \
      Some(Arc::new(request_auth)), ) .await?;" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 263; end_line = 263;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 267; end_line = 272;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = client .send_event_stream_request(Some(json!({ \
      \"name\": \"github.pull_request.opened\", \"arguments\": {}, \
      }))) .await?;" };
  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 94; end_line = 105;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = RmcpClient::new_stdio_client( \
      OsString::from(\"./wrapper\"), vec![], Some(HashMap::from([( \
      OsString::from(\"CHILD_PID_FILE\"), \
      OsString::from(child_pid_file_str), )])), &[], \
      Some(temp_dir.path().to_string_lossy().into_owned()), \
      Arc::new(LocalStdioServerLauncher::new(std::env::current_dir()?)), \
      ) .await?;" };
  { source = "rmcp-client/tests/resources.rs"; line = 43; end_line = 51;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = RmcpClient::new_stdio_client( \
      stdio_server_bin()?.into(), Vec::<OsString>::new(), None, &[], \
      None, \
      Arc::new(LocalStdioServerLauncher::new(std::env::current_dir()?)), \
      ) .await?;" };
  { source = "rmcp-client/tests/resources.rs"; line = 76; end_line = 78;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let list = client .list_resources( None, \
      Some(Duration::from_secs(5))) .await?;" };
  { source = "rmcp-client/tests/resources.rs"; line = 91; end_line = 93;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let templates = client .list_resource_templates( None, \
      Some(Duration::from_secs(5))) .await?;" };
  { source = "rmcp-client/tests/resources.rs"; line = 103; end_line = 108;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let read = client .read_resource( \
      ReadResourceRequestParams::new(RESOURCE_URI), \
      Some(Duration::from_secs(5)), ) .await?;" };
  { source = "rmcp-client/tests/stdio_descriptor_boundary.rs"; line = 115; end_line = 123;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = RmcpClient::new_stdio_client( program, args, None, \
      &[], Some(temporary.path().to_string_lossy().into_owned()), \
      Arc::new(LocalStdioServerLauncher::new(std::env::current_dir()?)), \
      ) .await?;" };
  { source = "rmcp-client/tests/stdio_descriptor_boundary.rs"; line = 144; end_line = 151;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool( \"probe\".to_string(), None, |_| \
      Ok(None), Some(Duration::from_secs( 5)), ) .await?;" };
  { source = "rmcp-client/tests/stdio_descriptor_boundary.rs"; line = 180; end_line = 188;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = RmcpClient::new_stdio_client( \
      script.into_os_string(), Vec::new(), None, &[], None, \
      Arc::new(LocalStdioServerLauncher::new(std::env::current_dir()?)), \
      ) .await;" };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 93; end_line = 102;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let client = RmcpClient::new_stdio_client_with_protocol_mode( \
      server.clone().into(), Vec::new(), Some(env), &[], \
      Some(std::env::current_dir()?.to_string_lossy().into_owned()), \
      launcher, protocol_mode, ) .await?;" };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 124; end_line = 126;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .list_tools( None, \
      Some(Duration::from_secs(10))) .await;" };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 173; end_line = 181;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = RmcpClient::new_stdio_client( program, args, \
      Some(env.clone()), &[], \
      Some(temp_dir.path().to_string_lossy().into_owned()), \
      Arc::new(LocalStdioServerLauncher::new(temp_dir.path().to_path_buf())), \
      ) .await?;" };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 207; end_line = 209;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = client .list_tools( None, \
      Some(Duration::from_secs(10))) .await;" };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 252; end_line = 261;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let client = RmcpClient::new_stdio_client_with_protocol_mode( \
      server.clone().into(), Vec::new(), Some(env), &[], \
      Some(std::env::current_dir()?.to_string_lossy().into_owned()), \
      Arc::new(LocalStdioServerLauncher::new(std::env::current_dir()?)), \
      protocol_mode, ) .await?;" };
  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 142; end_line = 157;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = RmcpClient::new_stdio_client( \
      which::which(\"python3\")?.into(), vec![ \
      script.into_os_string(), \
      server_pid_file.clone().into_os_string(), \
      child_pid_file.clone().into_os_string(), \
      trigger_file.clone().into_os_string(), \
      written_file.clone().into_os_string(), diagnostic.into(), ], \
      None, &[], None, \
      Arc::new(LocalStdioServerLauncher::new(std::env::current_dir()?)), \
      ) .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 92; end_line = 92;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 157; end_line = 168;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = Command::new(std::env::current_exe()?) .args([ \
      \"oauth_tool_call_child\", \"--exact\", \"--ignored\", \
      \"--nocapture\", ]) .env(\"CODEX_HOME\", codex_home.path()) \
      .env(CHILD_SERVER_URL_ENV, server_url) \
      .env(CHILD_REFRESH_SUCCEEDS_ENV, refresh_succeeds.to_string()) \
      .status() .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 216; end_line = 227;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = RmcpClient::new_streamable_http_client( \
      SERVER_NAME, &server_url, None, None, None, \
      OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      Environment::default_for_tests().get_http_client(), None, ) \
      .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 229; end_line = 236;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool( \"probe\".to_string(), None, |_| \
      Ok(None), Some(Duration::from_secs( 5)), ) .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 284; end_line = 284;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 286; end_line = 294;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = Command::new(std::env::current_exe()?) \
      .args([\"oauth_startup_child\", \"--exact\", \"--ignored\", \
      \"--nocapture\"]) .env(\"CODEX_HOME\", codex_home.path()) \
      .env(CHILD_SERVER_URL_ENV, format!(\"{}/mcp\", server.uri())) \
      .env(CHILD_STORED_ISSUER_ENV, server.uri()) \
      .env(CHILD_RESOURCE_API_KEY_ENV, RESOURCE_API_KEY) \
      .env(CHILD_CONFIDENTIAL_CLIENT_ID_ENV, \"different-client-id\") \
      .status() .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 349; end_line = 349;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 350; end_line = 350;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 603; end_line = 603;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let status = command.status().await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 663; end_line = 663;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let issuer_a = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 664; end_line = 664;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer_b = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 665; end_line = 665;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mcp_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 765; end_line = 765;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let issuer_a = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 766; end_line = 766;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer_b = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 767; end_line = 767;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mcp_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 873; end_line = 882;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = Command::new(std::env::current_exe()?) .args([ \
      \"persisted_credentials_auth_status_child\", \"--exact\", \
      \"--ignored\", \"--nocapture\", ]) .env(\"CODEX_HOME\", \
      codex_home.path()) .status() .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 893; end_line = 893;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 905; end_line = 915;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = Command::new(std::env::current_exe()?) .args([ \
      \"expired_unrefreshable_startup_child\", \"--exact\", \
      \"--ignored\", \"--nocapture\", ]) .env(\"CODEX_HOME\", \
      codex_home.path()) .env(CHILD_SERVER_URL_ENV, \
      format!(\"{}/mcp\", server.uri())) .status() .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 928; end_line = 928;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let first_login_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1131; end_line = 1153;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_streamable_http_client_with_protocol_mode_and_redirect_mode( \
      SERVER_NAME, &server_url, None, Some(HashMap::from([( \
      \"User-Agent\".to_string(), RESOURCE_USER_AGENT.to_string(), \
      )])), Some(HashMap::from([( \"X-Api-Key\".to_string(), \
      CHILD_RESOURCE_API_KEY_ENV.to_string(), )])), oauth_config, \
      OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), http_client, None, \
      McpProtocolMode::Legacy, StreamableHttpRedirectMode::Legacy, \
      refresh_mode, None, ) .await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1202; end_line = 1213;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = RmcpClient::new_streamable_http_client( \
      SERVER_NAME, &server_url, None, None, None, \
      OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      Environment::default_for_tests().get_http_client(), None, ) \
      .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1260; end_line = 1271;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = RmcpClient::new_streamable_http_client( \
      SERVER_NAME, &server_url, None, None, None, \
      OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      Environment::default_for_tests().get_http_client(), None, ) \
      .await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 201; end_line = 217;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_streamable_http_client_with_protocol_mode_and_redirect_mode( \
      \"transport-provided-bearer-token\", \
      &format!(\"{base_url}/mcp\"), \
      Some(StreamableHttpBearerToken::ProvidedByHttpClient), None, \
      None, None, OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::Direct, Arc::new(http_client.clone()), \
      None, McpProtocolMode::Legacy, \
      StreamableHttpRedirectMode::AgentPluginV1, \
      codex_rmcp_client::McpOAuthRefreshMode::Legacy, None, ) .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 245; end_line = 255;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = Command::new(std::env::current_exe()?) .args([ \
      \"auto_store_remains_pinned_across_session_recovery_child\", \
      \"--exact\", \"--ignored\", \"--nocapture\", ]) \
      .env(\"CODEX_HOME\", codex_home.path()) \
      .env(CHILD_SERVER_URL_ENV, &base_url) .status() .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 315; end_line = 326;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = RmcpClient::new_streamable_http_client( \
      SERVER_NAME, &server_url, None, None, None, \
      OAuthCredentialsStoreMode::Auto, AuthKeyringBackendKind::Direct, \
      Arc::new(http_client.clone()), None, ) .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 376; end_line = 385;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = Command::new(std::env::current_exe()?) .args([ \
      \"--exact\", \
      \"disabled_oauth_store_bypasses_local_credentials\", \
      \"--nocapture\", ]) .env(CHILD, \"1\") .env(\"CODEX_HOME\", \
      home.path()) .status() .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 81; end_line = 86;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = Command::new(std::env::current_exe()?) \
      .args([\"runtime_oauth_child\", \"--exact\", \"--ignored\", \
      \"--nocapture\"]) .env(\"CODEX_HOME\", home.path()) \
      .env(SCENARIO_ENV, scenario) .output() .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 101; end_line = 101;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mcp = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 102; end_line = 102;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 189; end_line = 193;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bootstrap = Mock::given(method(\"POST\")) \
      .and(path(\"/token\")) .respond_with(bootstrap_response) \
      .mount_as_scoped(&authorization) .await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 221; end_line = 237;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_streamable_http_client_with_protocol_mode( \
      SERVER_NAME, &server_url, None, None, None, \
      OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      Environment::default_for_tests().get_http_client(), None, if \
      task { McpProtocolMode::V20260728 } else { \
      McpProtocolMode::Legacy }, ) .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 242; end_line = 244;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = client .list_tools( None, \
      Some(Duration::from_secs(5))) .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 331; end_line = 343;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = client .call_tool_with_admission( \
      \"echo\".to_string(), None, |_| Ok(None), \
      ToolCallTimeout::PerRequest { initial: Duration::from_secs( 1), \
      follow_up: Duration::from_secs( 1), }, None, || Ok(()), ) \
      .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 396; end_line = 403;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .call_tool( \"echo\".to_string(), None, |_| \
      Ok(None), Some(Duration::from_secs(5)), ) .await;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 183; end_line = 188;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = client .list_tools( None, \
      Some(Duration::from_secs(5)), ) .await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 197; end_line = 202;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .list_tools( None, \
      Some(Duration::from_secs(5)), ) .await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 236; end_line = 241;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = client .list_tools( None, \
      Some(Duration::from_secs(5)), ) .await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 244; end_line = 249;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .list_tools( None, \
      Some(Duration::from_secs(5)), ) .await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery/telemetry_tests.rs"; line = 30; end_line = 39;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = \
      tokio::process::Command::new(std::env::current_exe()?) .args([ \
      \"--exact\", \
      \"telemetry_tests::recovery_retains_originator_without_initial_credentials\", \
      \"--nocapture\", ]) \
      .env(\"CODEX_MCP_RECOVERY_TELEMETRY_TEST_CHILD\", \"1\") \
      .env(\"CODEX_HOME\", home.path()) .output() .await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery/telemetry_tests.rs"; line = 55; end_line = 66;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = RmcpClient::new_streamable_http_client( \
      \"recovery-telemetry\", &url, None, None, None, \
      OAuthCredentialsStoreMode::File, AuthKeyringBackendKind::Direct, \
      Environment::default_for_tests().get_http_client(), None, ) \
      .await?;" };
  { source = "rmcp-client/tests/streamable_http_remote.rs"; line = 79; end_line = 79;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let http_server = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_remote.rs"; line = 87; end_line = 99;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_streamable_http_client_with_protocol_mode( \
      \"stalled-remote-http\", &format!(\"{}/mcp\", \
      http_server.uri()), Some(\"test-bearer\".to_string()), None, \
      None, OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      Arc::new(exec_server.client.clone()), None, protocol_mode, ) \
      .await?;" };
  { source = "rmcp-client/tests/streamable_http_remote.rs"; line = 112; end_line = 124;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ready = exec_server .client .http_request(HttpRequestParams \
      { method: \"GET\".into(), url: format!(\"{}/ready\", \
      http_server.uri()), headers: Vec::new(), body: None, timeout_ms: \
      Some(15_000), redirect_policy: HttpRedirectPolicy::Stop, \
      request_id: \"ready\".into(), stream_response: false, }) \
      .await?;" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 90; end_line = 101;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = RmcpClient::new_streamable_http_client( \
      \"test-streamable-http\", &format!(\"{base_url}/mcp\"), \
      Some(\"test-bearer\".to_string()), None, None, \
      OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), http_client, None, ) .await?;" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 141; end_line = 152;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = RmcpClient::new_streamable_http_client( \
      \"test-streamable-http-remote\", &format!(\"{base_url}/mcp\"), \
      Some(\"test-bearer\".to_string()), None, None, \
      OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), Arc::new(http_client), None, \
      ) .await?;" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 198; end_line = 206;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = control_client()? \
      .post(format!(\"{base_url}{SESSION_POST_FAILURE_CONTROL_PATH}\")) \
      .json(&json!({ \"status\": status, \"remaining\": remaining, \
      \"www_authenticate_headers\": www_authenticate_headers, })) \
      .send() .await?;" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 217; end_line = 233;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = control_client()? \
      .post(format!(\"{base_url}{SESSION_POST_FAILURE_CONTROL_PATH}\")) \
      .json(&json!({ \"status\": status, \"remaining\": remaining, \
      \"content_type\": \"application/json\", \"body\": json!({ \
      \"jsonrpc\": \"2.0\", \"id\": 1, \"error\": { \"code\": -32000, \
      \"message\": \"transient session failure\", }, }).to_string(), \
      })) .send() .await?;" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 244; end_line = 262;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = control_client()? .post(format!( \
      \"{base_url}{INITIALIZED_NOTIFICATION_POST_FAILURE_CONTROL_PATH}\" \
      )) .json(&json!({ \"status\": status, \"remaining\": remaining, \
      \"content_type\": \"application/json\", \"body\": json!({ \
      \"jsonrpc\": \"2.0\", \"id\": 1, \"error\": { \"code\": -32000, \
      \"message\": \"transient session failure\", }, }).to_string(), \
      })) .send() .await?;" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 273; end_line = 280;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = control_client()? \
      .post(format!(\"{base_url}{INITIALIZE_POST_FAILURE_CONTROL_PATH}\")) \
      .json(&json!({ \"status\": status, \"remaining\": remaining, })) \
      .send() .await?;" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 291; end_line = 307;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = control_client()? \
      .post(format!(\"{base_url}{INITIALIZE_POST_FAILURE_CONTROL_PATH}\")) \
      .json(&json!({ \"status\": status, \"remaining\": remaining, \
      \"content_type\": \"application/json\", \"body\": json!({ \
      \"jsonrpc\": \"2.0\", \"id\": 1, \"error\": { \"code\": -32000, \
      \"message\": \"transient initialize failure\", }, \
      }).to_string(), })) .send() .await?;" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 360; end_line = 365;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = \
      ExecServerClient::connect_websocket(RemoteExecServerConnectArgs::new( \
      websocket_url, \"rmcp-client-remote-http-test\".to_string(), \
      HttpClientFactory::new(OutboundProxyPolicy::ReqwestDefault), )) \
      .await?;" };
  { source = "rmcp-client/tests/streamable_http_user_agent.rs"; line = 23; end_line = 23;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/tests/streamable_http_user_agent.rs"; line = 51; end_line = 65;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let custom_client = RmcpClient::new_streamable_http_client( \
      \"test-streamable-http\", &format!(\"{}/mcp\", server.uri()), \
      Some(\"test-bearer\".to_string()), Some(HashMap::from([( \
      \"user-agent\".to_string(), custom_user_agent.to_string(), )])), \
      None, OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      Environment::default_for_tests().get_http_client(), None, ) \
      .await?;" };
]
