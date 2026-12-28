(*
   Completeness deepening round 68 (2026-12-26, tools line): body-level
   plain-identifier-receiver argument-carrying method-call let
   bindings [let x = recv.method(<args>);] with at least one
   argument (82 of 496 occurrences; see
   codex_body_let_ident_receiver_method_call_semantics for the
   census definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies rmcp-client 82
   occurrences semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments
   dropped where collapsing would let them swallow code), in
   source order.  ococ overlap: OCaml method calls go through
   objects ([recv#method arg]) or module functions; there is no
   Rust dot-method receiver surface to reuse; registered only,
   no replacement.
*)

open Codex_body_let_ident_receiver_method_call_semantics

let bodied_occurrences = 82

let all_occurrences : ident_receiver_method_call_let list = [
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 66; end_line = 66;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let oversized = mode.starts_with(\"oversized-stdout\");"; };
  { source = "rmcp-client/src/ema_claims.rs"; line = 29; end_line = 29;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut parts = token.split('.');"; };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 152; end_line = 152;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = mode.start(client, params);"; };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 252; end_line = 252;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let retry = mode.start(client, params);"; };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 269; end_line = 269;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = mode.start(Arc::clone(&client), params.clone());"; };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 271; end_line = 271;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delayed = mode.start(Arc::clone(&client), params.clone());"; };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 283; end_line = 283;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let renewed = mode.start(Arc::clone(&client), params.clone());"; };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 300; end_line = 300;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let next = mode.start(Arc::clone(&client), params);"; };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 384; end_line = 384;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = mode.start(client, params);"; };
  { source = "rmcp-client/src/ema_resource.rs"; line = 195; end_line = 195;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let host = host.trim_end_matches('.');"; };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 647; end_line = 647;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let locks = home.join(\"mcp-oauth-locks\");"; };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 306; end_line = 306;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let version_path = \
      generation_path.with_extension(\"enterprise-credential-version\");"; };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 226; end_line = 226;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let index = PROCESS_COUNTER.fetch_add(1, Ordering::Relaxed);"; };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 167; end_line = 167;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_send = transport.send(first_message);"; };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 175; end_line = 175;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_send = transport.send(second_message);"; };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 454; end_line = 454;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let has_authorization_header = \
      headers.contains_key(AUTHORIZATION);"; };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 456; end_line = 456;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let remaining = \
      deadline.saturating_duration_since(Instant::now());"; };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1042; end_line = 1042;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let maximum_response_bytes = \
      uses_modern_protocol.then_some(MAX_MCP_STDIO_LINE_BYTES);"; };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 647; end_line = 655;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let poll = adapter.post_message( format!(\"http://{}/mcp\", \
      listener.local_addr()?).into(), serde_json::from_value(json!({ \
      \"jsonrpc\": \"2.0\", \"id\": 7, \"method\": \"tasks/get\", \
      \"params\": {\"taskId\": \"t\"} }))?, None, None, \
      Default::default(), );"; };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1043; end_line = 1043;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let n = count.fetch_add(1, Ordering::Relaxed);"; };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1415; end_line = 1415;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut fresh = fixture.spawn_tool(\"fresh\", \
      Some(Duration::from_secs(5)));"; };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1434; end_line = 1434;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fresh = fixture.spawn_tool(\"fresh\", \
      Some(Duration::from_millis(250)));"; };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1580; end_line = 1580;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fresh = fixture.spawn_tool(\"fresh\", \
      Some(Duration::from_secs(2)));"; };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1582; end_line = 1582;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sibling = fixture.spawn_tool(\"sibling\", None);"; };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1616; end_line = 1616;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fresh = fixture.spawn_tool(\"fresh\", \
      Some(Duration::from_secs(10)));"; };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1618; end_line = 1618;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sibling = fixture.spawn_tool(\"sibling\", None);"; };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1621; end_line = 1621;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let advance = fixture.spawn_tool(\"advance\", \
      Some(Duration::from_secs(5)));"; };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1654; end_line = 1654;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let flood = fixture.spawn_tool(\"flood\", \
      Some(Duration::from_secs(20)));"; };
  { source = "rmcp-client/src/http_headers.rs"; line = 219; end_line = 219;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let remaining = \
      deadline.saturating_duration_since(Instant::now());"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 61; end_line = 61;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancelled_invocations = cwd.join(\"cancelled-invocations\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 62; end_line = 62;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancelled_finished = cwd.join(\"cancelled-helper-finished\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 120; end_line = 120;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dropped_started = cwd.join(\"dropped-helper-started\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 121; end_line = 121;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dropped_finished = cwd.join(\"dropped-helper-finished\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1007; end_line = 1007;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let updated_grant = scopes_changed.then(|| stored.clone());"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1221; end_line = 1221;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enterprise_scoped = server_name.starts_with(\"ema-idp:\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1269; end_line = 1269;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let executor_owned = server_name.starts_with(\"executor:\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1270; end_line = 1270;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enterprise_owned = server_name.starts_with(\"ema-idp:\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1963; end_line = 1963;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = actual.abs_diff(expected);"; };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 380; end_line = 380;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ordinary_name = \
      ordinary.oauth_credential_name(enterprise_name);"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 284; end_line = 287;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = store_lock.insert(OAuthStoreLock::acquire_for_write( \
      OAuthStore::Secrets, OAuthStoreWriteOperation::RetireRefreshToken, \
      )?);"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 493; end_line = 493;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let result = store.try_load(keyring_store, server_name, url);"; };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 317; end_line = 317;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut mutation = store.on_refresh_token_rejected(&credentials);"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 135; end_line = 135;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_name = \
      config.oauth_credential_name(\"local:local:foo\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 456; end_line = 458;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let worker = scope.spawn(move || { \
      tracing::subscriber::with_default(LockContentionSubscriber { \
      contended_tx }, operation) });"; };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 305; end_line = 305;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let request_id = NEXT_OAUTH_REQUEST_ID.fetch_add(1, \
      Ordering::Relaxed);"; };
  { source = "rmcp-client/src/ordered_byte_transport_tests.rs"; line = 39; end_line = 39;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let first = client.send(request.clone());"; };
  { source = "rmcp-client/src/ordered_byte_transport_tests.rs"; line = 40; end_line = 40;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discarded = client.send(request.clone());"; };
  { source = "rmcp-client/src/program_resolver.rs"; line = 197; end_line = 197;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let file = dir.join(format!(\"{}.cmd\", Self::TEST_PROGRAM));"; };
  { source = "rmcp-client/src/program_resolver.rs"; line = 203; end_line = 203;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let file = dir.join(Self::TEST_PROGRAM);"; };
  { source = "rmcp-client/src/request_input.rs"; line = 85; end_line = 94;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let send = cancellation.send_with(service.peer(), request.clone(), \
      options, move |response| { let guard = match (&response, tasks) { \
      (ServerResult::CreateTaskResult(result), Some(tasks)) => { \
      Some(tasks.cancel_on_drop(&result.task)) } _ => None, }; \
      (response, guard) });"; };
  { source = "rmcp-client/src/request_input.rs"; line = 214; end_line = 214;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let id = NEXT_INPUT_ID.fetch_add(1, Ordering::Relaxed);"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 152; end_line = 152;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancellation = \
      adapter.enable_recovery_cancellation(guard.handle());"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 422; end_line = 422;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remaining = \
      deadline.saturating_duration_since(Instant::now());"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1931; end_line = 1932;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handshake_rejection = \
      adapter.set_request_hook(request_hook.clone());"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1933; end_line = 1934;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (initialize_cancellation, handshake_cleanup) = \
      mode.cancellation(&mut adapter);"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1960; end_line = 1960;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handshake_rejection = \
      adapter.set_request_hook(request_hook.clone());"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1961; end_line = 1962;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (initialize_cancellation, handshake_cleanup) = \
      mode.cancellation(&mut adapter);"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2578; end_line = 2578;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handshake_rejection = \
      http_client.set_request_hook(request_hook);"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2579; end_line = 2579;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (initialize_cancellation, handshake_cleanup) = \
      mode.cancellation(&mut http_client);"; };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 629; end_line = 634;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let local_cleanup = wait_for_cleanup.then(|| { \
      Arc::new(LocalProcessCleanup { process: Arc::downgrade(&process), \
      result: OnceLock::new(), }) });"; };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 90; end_line = 90;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let remaining = \
      deadline.saturating_duration_since(Instant::now());"; };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 258; end_line = 258;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remaining = \
      deadline.saturating_duration_since(Instant::now());"; };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 273; end_line = 273;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let remaining = \
      deadline.saturating_duration_since(Instant::now());"; };
  { source = "rmcp-client/src/tool_task.rs"; line = 161; end_line = 161;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let remaining = ttl.saturating_sub(elapsed);"; };
  { source = "rmcp-client/src/tool_task.rs"; line = 245; end_line = 245;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delay = interval.max(backoff);"; };
  { source = "rmcp-client/src/tool_task.rs"; line = 293; end_line = 293;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let interval = schedule.next_delay(&self.task, started.elapsed());"; };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 30; end_line = 30;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = schedule.next_delay(&task, Duration::ZERO);"; };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 40; end_line = 40;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = schedule.next_delay(&task, Duration::ZERO);"; };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 41; end_line = 41;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let task = task.with_ttl_ms(1_400);"; };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 43; end_line = 43;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let task = task.with_poll_interval_ms(750);"; };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 70; end_line = 74;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = task.finish( Some(Duration::from_secs( 1)), \
      &shutdown, None, );"; };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 192; end_line = 192;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parameter_start = segment.find(char::is_whitespace);"; };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 198; end_line = 198;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial_policy = initial_support.then(|| json!({\"enabled\": \
      false}));"; };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 199; end_line = 199;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recovered_policy = recovered_support.then(|| \
      json!({\"enabled\": false}));"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 308; end_line = 308;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let round = next.load(Ordering::SeqCst);"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 350; end_line = 350;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let poll = polls.fetch_add(1, Ordering::SeqCst);"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 538; end_line = 548;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = client.call_tool_with_admission( \"research\".into(), \
      None, |_| Ok(Some(json!({\"requestContext\": \"caller\"}))), \
      timeout, None, move || { let _catalog_permit = &permit; Ok(()) }, \
      );"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 985; end_line = 985;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let index = prompts.fetch_add(1, Ordering::SeqCst);"; };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 82; end_line = 82;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let legacy_session = server_mode.starts_with(\"legacy\");"; };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 418; end_line = 418;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let locks = home.join(\"mcp-oauth-locks\");"; };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 104; end_line = 104;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup = scenario.starts_with(\"startup-\");"; };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 384; end_line = 384;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let remaining = \
      deadline.saturating_duration_since(Instant::now());"; };
]
