(*
   Completeness deepening round 63 (2026-12-26, tools line): body-level
   plain-identifier await let bindings with a receiver expression
   [let x = <recv>.<method>(<args>).await;] /
   [let x = <Path>::<fn>(<args>).await;] / [let x = <place>.await;]
   (200 of 757 occurrences; see
   codex_body_let_await_receiver_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies rmcp-client src 200 occurrences semantic 1:1,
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

let bodied_occurrences = 200

let all_occurrences : await_receiver_let list = [
  { source = "rmcp-client/src/auth_status.rs"; line = 616; end_line = 616;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let redirect_target = MockServer::start().await;" };
  { source = "rmcp-client/src/auth_status.rs"; line = 626; end_line = 626;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_server = MockServer::start().await;" };
  { source = "rmcp-client/src/auth_status.rs"; line = 669; end_line = 669;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/bin/rmcp_test_server.rs"; line = 144; end_line = 144;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let running = service.serve(stdio()).await?;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1246; end_line = 1246;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let running = service.serve(stdio()).await?;" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 227; end_line = 229;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = self \
      .create_elicitation(Elicitation::Mcp(request.params), context) \
      .await?;" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 247; end_line = 249;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = self \
      .create_elicitation(custom_mcp_elicitation(request)?, context) \
      .await?;" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 270; end_line = 272;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = self \
      .create_elicitation(crate::user_verification::parse_request(request)?, \
      context) .await?;" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 280; end_line = 282;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = self \
      .create_elicitation(openai_form_elicitation(request)?, context) \
      .await?;" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 291; end_line = 293;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = self \
      .create_elicitation(openai_elicitation_form(request)?, context) \
      .await?;" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 177; end_line = 177;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = client.get(url).await?;" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 93; end_line = 93;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 172; end_line = 172;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 173; end_line = 173;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 174; end_line = 174;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attacker = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 296; end_line = 296;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 407; end_line = 407;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 148; end_line = 148;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 319; end_line = 319;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 376; end_line = 376;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::builder().start().await;" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 487; end_line = 487;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::builder().start().await;" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 172; end_line = 172;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 350; end_line = 354;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = tokio::time::timeout( Duration::from_secs( 1), \
      mode.start(Arc::clone(&client), params), ) .await??;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 177; end_line = 177;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 210; end_line = 210;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 244; end_line = 244;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 264; end_line = 264;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = \
      tokio::net::TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 314; end_line = 314;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 358; end_line = 359;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let results = futures::future::join_all((0..8).map(|_| \
      client.http_request(params.clone()))).await;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 372; end_line = 372;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 411; end_line = 411;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 435; end_line = 435;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = request.await?;" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 80; end_line = 80;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 107; end_line = 107;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 154; end_line = 157;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let login = \
      crate::enterprise_oauth_login::resolve_enterprise_authorization_manager( \
      &issuer, client, None, None, ) .await;" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 193; end_line = 198;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = EnterpriseOAuthCredentialGuard::acquire( \
      &self.stored.server_name, &self.stored.url, \
      self.keyring_backend, ) .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 239; end_line = 244;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = EnterpriseOAuthCredentialGuard::acquire( \
      request.credential_name, request.issuer, \
      request.keyring_backend_kind, ) .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 289; end_line = 308;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let generation = async { let guard = \
      EnterpriseOAuthCredentialGuard::acquire( \
      request.credential_name, request.issuer, \
      request.keyring_backend_kind, ) .await?; let current_generation \
      = guard .generation_file .current() .map_err(|_| \
      anyhow!(\"failed to read enterprise login generation\"))?; if \
      current_generation != observed_generation { bail!(\"enterprise \
      login changed during replacement setup\"); } guard \
      .generation_file .replace() .map_err(|_| anyhow!(\"failed to \
      start enterprise login generation\")) } .await;" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 290; end_line = 295;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = EnterpriseOAuthCredentialGuard::acquire( \
      request.credential_name, request.issuer, \
      request.keyring_backend_kind, ) .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 48; end_line = 54;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = \
      tokio::process::Command::new(std::env::current_exe()?) \
      .args([\"--exact\", test_name, \"--nocapture\"]) .env(CHILD, \
      \"1\") .env(\"CODEX_HOME\", home.path()) \
      .current_dir(home.path()) .output() .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 156; end_line = 156;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 173; end_line = 173;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 274; end_line = 274;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 355; end_line = 355;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 394; end_line = 394;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let credentials = login.wait().await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 509; end_line = 509;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pinned = snapshot.clone().pin_ema_credentials().await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 512; end_line = 515;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let leases = futures::future::try_join_all( (0..32).map(|_| \
      pinned.acquire_current_ema_credentials()), ) .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 522; end_line = 522;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let pinned = snapshot.clone().pin_ema_credentials().await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 524; end_line = 530;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let saved = crate::save_oauth_tokens( &lease_tokens.server_name, \
      &lease_tokens, OAuthCredentialsStoreMode::Keyring, \
      AuthKeyringBackendKind::Direct, ) .await;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 535; end_line = 535;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let pinned = snapshot.pin_ema_credentials().await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 536; end_line = 536;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = pinned.acquire_current_ema_credentials().await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 537; end_line = 537;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = pinned.acquire_current_ema_credentials().await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 567; end_line = 572;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = EnterpriseOAuthCredentialGuard::acquire( \
      CREDENTIAL_NAME, &issuer, AuthKeyringBackendKind::Direct, ) \
      .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 45; end_line = 49;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let snapshot = \
      crate::stored_oauth_credential_snapshot(CREDENTIAL_NAME, issuer, \
      mode, backend)? .expect(\"stored grant\") .pin_ema_credentials() \
      .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 79; end_line = 83;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fresh = \
      crate::stored_oauth_credential_snapshot(CREDENTIAL_NAME, issuer, \
      mode, backend)? .expect(\"surviving grant\") \
      .pin_ema_credentials() .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 123; end_line = 123;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 200; end_line = 204;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = \
      tokio::process::Command::new(std::env::current_exe()?) \
      .args([\"--exact\", TEST, \"--nocapture\"]) .env(LOGOUT_ISSUER, \
      &issuer) .output() .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 243; end_line = 251;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cached = crate::stored_oauth_credential_snapshot( \
      CREDENTIAL_NAME, &issuer, OAuthCredentialsStoreMode::Keyring, \
      AuthKeyringBackendKind::Direct, )? .expect(\"keyring-backed \
      snapshot\") .pin_ema_credentials() .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 261; end_line = 261;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let output = child.output().await?;" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 314; end_line = 314;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let saved = crate::save_oauth_tokens(CREDENTIAL_NAME, \
      &replacement, mode, backend).await;" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 317; end_line = 317;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deleted = crate::delete_oauth_tokens(CREDENTIAL_NAME, \
      &issuer, mode, backend).await;" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 163; end_line = 163;
    pattern_kind = "ident"; await_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let result = send.await;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 380; end_line = 380;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 504; end_line = 504;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 554; end_line = 569;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = crate::RmcpClient::new_streamable_http_client( \
      \"reconnect-test\", &format!(\"{}/mcp\", server.uri()), None, \
      None, None, Default::default(), Default::default(), \
      Arc::new(RouteAwareHttpClient::new(HttpClientFactory::new( \
      OutboundProxyPolicy::ReqwestDefault, ))), \
      Some(Arc::new(AsyncRequestAuth { requests: Default::default(), \
      })), ) .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 583; end_line = 598;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let streams = tokio::time::timeout(Duration::from_secs(10), \
      async { loop { let streams: Vec<_> = server .received_requests() \
      .await .unwrap() .into_iter() .filter(|request| request.method \
      == \"GET\") .collect(); if streams.len() >= 2 { break streams; } \
      tokio::time::sleep(Duration::from_millis(10)).await; } }) \
      .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 613; end_line = 620;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = client .call_tool( \"echo\".to_string(), \
      Some(json!({\"message\": \"after reconnect\"})), |_| Ok(None), \
      Some(Duration::from_secs(5)), ) .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 646; end_line = 646;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 694; end_line = 694;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 779; end_line = 779;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1030; end_line = 1030;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1180; end_line = 1180;
    pattern_kind = "ident"; await_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let response = rx.await?;" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 106; end_line = 111;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = client .http_request(HttpRequestParams { headers: \
      headers([(\"authorization\", \"Bearer sensitive-token\")]), \
      ..request(url) }) .await;" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 166; end_line = 166;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 267; end_line = 276;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = client .http_request(HttpRequestParams { headers: \
      if helper_enabled { Vec::new() } else { \
      headers([(\"Proxy-Authorization\", \"Bearer proxy-token\")]) }, \
      ..request(url) }) .await?;" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 308; end_line = 308;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 324; end_line = 331;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = client .http_request_stream(HttpRequestParams { \
      request_id: request_id.to_string(), redirect_policy, \
      stream_response: true, ..request(url) }) .await;" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 349; end_line = 349;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let destination = MockServer::start().await;" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 350; end_line = 350;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/http_headers.rs"; line = 130; end_line = 130;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = attempt.clone().await;" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 484; end_line = 484;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth.rs"; line = 534; end_line = 534;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let lock = \
      RefreshCredentialLock::acquire_for_server(server_name, \
      &tokens.url).await?;" };
  { source = "rmcp-client/src/oauth.rs"; line = 714; end_line = 714;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let lock = \
      RefreshCredentialLock::acquire_for_server(server_name, \
      url).await?;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 120; end_line = 122;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = PROACTIVE_REFRESH_TIMEOUT \
      .scope(REFRESH_REQUEST_TIMEOUT, manager.refresh_token()) .await;" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 68; end_line = 69;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let writer = \
      RefreshCredentialLock::acquire_for_server(&tokens.server_name, \
      &tokens.url).await?;" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 152; end_line = 154;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = \
      StoredOAuthCredentialSnapshot::new(tokens.clone(), store) \
      .pin_ema_credentials_in(&keyring) .await?;" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 163; end_line = 164;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let writer = \
      RefreshCredentialLock::acquire_for_server(&tokens.server_name, \
      &tokens.url).await?;" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 203; end_line = 204;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let writer = \
      RefreshCredentialLock::acquire_for_server(&tokens.server_name, \
      &tokens.url).await?;" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 218; end_line = 220;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current = StoredOAuthCredentialSnapshot::new(replacement, \
      store) .pin_ema_credentials_in(&keyring) .await?;" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 233; end_line = 233;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pinned = \
      snapshot.clone().pin_ema_credentials_in(&keyring).await?;" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 236; end_line = 240;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let concurrent = tokio::time::timeout( \
      std::time::Duration::from_secs(1), \
      snapshot.pin_ema_credentials_in(&keyring), ) .await??;" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 330; end_line = 330;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pinned = \
      snapshot.clone().pin_ema_credentials_in(&keyring).await?;" };
  { source = "rmcp-client/src/oauth/refresh_lock_tests.rs"; line = 10; end_line = 15;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let held_lock = RefreshCredentialLock::acquire_in( \
      codex_home.path(), store_key, Duration::from_millis( 100), ) \
      .await?;" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 67; end_line = 69;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = persistor .refresh_transaction(&keyring_store, \
      refresh_request_timeout) .await;" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 75; end_line = 75;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = store.refresh_if_needed(&mut manager).await;" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 105; end_line = 105;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let manager = \
      Arc::clone(self.authorization_manager()).lock_owned().await;" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let credential_guard = \
      persistor.acquire_persistence_guard().await?;" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 112; end_line = 112;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = \
      Arc::clone(self.authorization_manager()).lock_owned().await;" };
  { source = "rmcp-client/src/oauth/test_support.rs"; line = 26; end_line = 26;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = wiremock::MockServer::start().await;" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 47; end_line = 47;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = store.acquire_transaction_guard().await?;" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 133; end_line = 133;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = store.save(credentials).await;" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 206; end_line = 206;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original_snapshot = store.stored_credentials().await;" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 226; end_line = 226;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = store.acquire_transaction_guard().await?;" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 256; end_line = 256;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = store.acquire_transaction_guard().await?;" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 314; end_line = 314;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = store.acquire_transaction_guard().await?;" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 363; end_line = 363;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = store.acquire_transaction_guard().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 94; end_line = 95;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let held_lock = \
      RefreshCredentialLock::acquire_for_server(&initial.server_name, \
      &initial.url).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 165; end_line = 166;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let held_lock = \
      RefreshCredentialLock::acquire_for_server(&initial.server_name, \
      &initial.url).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 191; end_line = 191;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = runtime.get_access_token().await;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 437; end_line = 438;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let held_lock = \
      RefreshCredentialLock::acquire_for_server(&initial.server_name, \
      &initial.url).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 462; end_line = 471;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = tokio::time::timeout(Duration::from_secs(2), \
      async { loop { let requests = \
      server.received_requests().await.unwrap(); if \
      requests.iter().any(|request| request.method == \"DELETE\") { \
      break requests; } \
      tokio::time::sleep(Duration::from_millis(10)).await; } }) \
      .await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 553; end_line = 554;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let held_lock = \
      RefreshCredentialLock::acquire_for_server(&initial.server_name, \
      &initial.url).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 639; end_line = 639;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = manager.lock().await;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 684; end_line = 690;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let refresh = Mock::given(method(\"POST\")) \
      .and(path(\"/oauth/token\")) \
      .and(body_string_contains(format!(\"scope={expected}\"))) \
      .respond_with(ResponseTemplate::new(200).set_body_json(response)) \
      .expect(1) .mount_as_scoped(&server) .await;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1149; end_line = 1154;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failure = Mock::given(method(\"POST\")) \
      .and(path(\"/oauth/token\")) \
      .respond_with(ResponseTemplate::new(200).set_body_string(\"invalid \
      JSON\")) .expect(1) .mount_as_scoped(&server) .await;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1228; end_line = 1229;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let held_lock = \
      RefreshCredentialLock::acquire_for_server(&initial.server_name, \
      &initial.url).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1304; end_line = 1304;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1458; end_line = 1458;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = manager.lock().await;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1490; end_line = 1493;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refresh = \
      Mock::given(method(\"POST\")).and(path(\"/oauth/token\")) \
      .respond_with(ResponseTemplate::new(200).set_body_json(serde_json::json!({ \
      \"access_token\": \"refreshed\", \"refresh_token\": \"rotated\", \
      \"token_type\": \"Bearer\", \"expires_in\": 3600 \
      }))).expect(1).mount_as_scoped(&server).await;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1576; end_line = 1587;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mock = Mock::given(method(\"POST\")) \
      .and(path(\"/oauth/token\")) \
      .respond_with(ResponseTemplate::new(200).set_body_json(serde_json::json!({ \
      \"access_token\": access, \"refresh_token\": refresh, \
      \"token_type\": \"Bearer\", \"expires_in\": 3600, \"id_token\": \
      \"vendor-id-token\", }))) .expect(1) .mount_as_scoped(&server) \
      .await;" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 95; end_line = 95;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let stored = flow.complete_callback(callback).await?;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 35; end_line = 35;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 305; end_line = 305;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let issuer_server = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 306; end_line = 306;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let endpoint_server = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 385; end_line = 385;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 386; end_line = 386;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization_server = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_discovery.rs"; line = 34; end_line = 34;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = \
      AuthorizationManager::new_with_oauth_http_client(url, \
      Arc::new(client)).await?;" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 39; end_line = 39;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 81; end_line = 81;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 110; end_line = 110;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resource = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 116; end_line = 116;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 112; end_line = 114;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let original = self .execute_request(request.clone(), \
      redirect_policy, timeout) .await?;" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 128; end_line = 130;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = self .execute_request(candidate, \
      OAuthHttpRedirectPolicy::Stop, timeout) .await?;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 86; end_line = 86;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resource = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 87; end_line = 87;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 119; end_line = 119;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = manager.resolve_metadata().await?;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 150; end_line = 150;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resource = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 151; end_line = 151;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 153; end_line = 153;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let redirect_target = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 218; end_line = 218;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 314; end_line = 314;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resource_server = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 315; end_line = 315;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let redirect_target = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 400; end_line = 400;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/oauth_refresh_telemetry.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = request.await;" };
  { source = "rmcp-client/src/parent_socket.rs"; line = 54; end_line = 54;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dir = tokio::fs::symlink_metadata(parent).await?;" };
  { source = "rmcp-client/src/parent_socket.rs"; line = 61; end_line = 61;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let stream = tokio::net::UnixStream::connect(&self.path).await?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 269; end_line = 286;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let flow = OauthLoginFlow::new( server_name, server_url, \
      store_mode, keyring_backend_kind, http_context, scopes, \
      oauth_config, OAuthLoginPurpose::Mcp, client_registration, \
      oauth_resource, false, callback_port, callback_url, \
      global_callback_url, timeout_secs, ) .await?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 916; end_line = 948;
    pattern_kind = "ident"; await_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let result = async { let OauthCallbackResult { code, state: \
      csrf_state, issuer, } = match callback { \
      CallbackResult::Success(callback) => callback, \
      CallbackResult::Error(error) => return Err(anyhow!(error)), }; \
      self.oauth_state .handle_callback_with_issuer(&code, \
      &csrf_state, issuer.as_deref()) .await .context(\"failed to \
      handle OAuth callback\")?; let (client_id, credentials_opt) = \
      self .oauth_state .get_credentials() .await .context(\"failed to \
      retrieve OAuth credentials\")?; let credentials = \
      credentials_opt .ok_or_else(|| anyhow!(\"OAuth provider did not \
      return credentials\"))?; let expires_at = \
      compute_expires_at_millis(&credentials); Ok(StoredOAuthTokens { \
      server_name: self.server_name.clone(), url: \
      self.server_url.clone(), issuer: \
      self.authorization_server_issuer.clone(), client_id, \
      token_response: WrappedOAuthTokenResponse(credentials), \
      expires_at, }) } .await;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1029; end_line = 1029;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_url = \
      auth_manager.get_authorization_url(scopes).await?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1250; end_line = 1277;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let flow = OauthLoginFlow::new( \"issuer-persistence-test\", \
      &server_url, OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::Direct, OAuthHttpContext { http_headers: \
      None, env_http_headers: None, http_client: \
      Arc::new(RouteAwareHttpClient::new(HttpClientFactory::new( \
      OutboundProxyPolicy::ReqwestDefault, ))), redirect_mode: \
      StreamableHttpRedirectMode::Legacy, }, &[], \
      Some(&McpServerOAuthConfig { client_id: \
      Some(\"test-client\".to_string()), ..Default::default() }), \
      OAuthLoginPurpose::Mcp, McpOAuthClientRegistration::Auto, None, \
      false, None, None, None, Some( 5), ) .await?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1467; end_line = 1469;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = state .handle_callback_with_issuer(\"test-code\", \
      &csrf_state, callback_issuer) .await;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1494; end_line = 1494;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1604; end_line = 1604;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 83; end_line = 86;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = Command::new(&env.program_name) .envs(&env.mcp_env) \
      .output() .await;" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 103; end_line = 103;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = cmd.output().await;" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 121; end_line = 121;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = cmd.output().await;" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 151; end_line = 151;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = cmd.output().await;" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token = oauth.cleanup_access_token().await;" };
  { source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs"; line = 64; end_line = 64;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/request_cancellation.rs"; line = 163; end_line = 163;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let handle = peer.send_request_with_option(request, \
      options).await?;" };
  { source = "rmcp-client/src/request_cancellation.rs"; line = 168; end_line = 168;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = handle.await_response().await;" };
  { source = "rmcp-client/src/request_hook.rs"; line = 87; end_line = 89;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let edits = self .prepare(method, None, meta.as_ref()) .await?;" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 99; end_line = 101;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let edits = prepared .get_or_try_init(|| \
      provider.prepare(\"tools/call\", Some(\"test\"), meta.as_ref())) \
      .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 855; end_line = 855;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transport = \
      Self::create_pending_transport(&transport_recipe).await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 899; end_line = 905;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = self \
      .connect_pending_transport_with_initialize_retries( \
      pending_transport, &context, InitializeMode::Normal, ) .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 973; end_line = 1019;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self .run_service_operation(\"tools/list\", \
      timeout, move |service| { let mut params = params.clone(); let \
      optional = first_page && service .peer() .peer_info() \
      .is_some_and(|info| info.capabilities.tools.is_none()); async \
      move { if let Some(edits) = edits { edits .apply_meta(&mut \
      params.get_or_insert_default().meta) \
      .map_err(ClientOperationError::Validation)?; } if \
      edits.is_none() && matches!(cancellation, \
      RequestCancellation::Disabled) { return service \
      .list_tools(params) .await .map_err(ClientOperationError::from); \
      } let result = cancellation .send( service.peer(), \
      ClientRequest::ListToolsRequest({ let mut request = \
      ListToolsRequest { method: Default::default(), params, \
      extensions: Default::default(), }; if let Some(edits) = edits { \
      request.extensions.insert(Arc::clone(edits)); } request }), \
      rmcp::service::PeerRequestOptions::no_options(), ) .await?; \
      match result { ServerResult::ListToolsResult(result) => \
      Ok(result), _ => Err(ServiceError::UnexpectedResponse.into()), } \
      } .map(move |result| Self::listing_result(optional, result)) }) \
      .boxed() .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 993; end_line = 1009;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = cancellation .send( service.peer(), \
      ClientRequest::ListToolsRequest({ let mut request = \
      ListToolsRequest { method: Default::default(), params, \
      extensions: Default::default(), }; if let Some(edits) = edits { \
      request.extensions.insert(Arc::clone(edits)); } request }), \
      rmcp::service::PeerRequestOptions::no_options(), ) .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1099; end_line = 1130;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self .run_service_operation(\"resources/list\", \
      timeout, move |service| { let params = params.clone(); let \
      optional = first_page && service .peer() .peer_info() \
      .is_some_and(|info| info.capabilities.resources.is_none()); \
      async move { if matches!(cancellation, \
      RequestCancellation::Disabled) { return \
      service.list_resources(params).await; } let result = \
      cancellation .send( service.peer(), \
      ClientRequest::ListResourcesRequest(ListResourcesRequest { \
      method: Default::default(), params, extensions: \
      Default::default(), }), \
      rmcp::service::PeerRequestOptions::no_options(), ) .await?; \
      match result { ServerResult::ListResourcesResult(result) => \
      Ok(result), _ => Err(ServiceError::UnexpectedResponse), } } \
      .map(move |result| Self::listing_result(optional, result)) \
      .boxed() }) .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1111; end_line = 1121;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = cancellation .send( service.peer(), \
      ClientRequest::ListResourcesRequest(ListResourcesRequest { \
      method: Default::default(), params, extensions: \
      Default::default(), }), \
      rmcp::service::PeerRequestOptions::no_options(), ) .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1144; end_line = 1177;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self \
      .run_service_operation(\"resources/templates/list\", timeout, \
      move |service| { let params = params.clone(); let optional = \
      first_page && service .peer() .peer_info() .is_some_and(|info| \
      info.capabilities.resources.is_none()); async move { if \
      matches!(cancellation, RequestCancellation::Disabled) { return \
      service.list_resource_templates(params).await; } let result = \
      cancellation .send( service.peer(), \
      ClientRequest::ListResourceTemplatesRequest( \
      ListResourceTemplatesRequest { method: Default::default(), \
      params, extensions: Default::default(), }, ), \
      rmcp::service::PeerRequestOptions::no_options(), ) .await?; \
      match result { ServerResult::ListResourceTemplatesResult(result) \
      => Ok(result), _ => Err(ServiceError::UnexpectedResponse), } } \
      .map(move |result| Self::listing_result(optional, result)) \
      .boxed() }) .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1156; end_line = 1168;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = cancellation .send( service.peer(), \
      ClientRequest::ListResourceTemplatesRequest( \
      ListResourceTemplatesRequest { method: Default::default(), \
      params, extensions: Default::default(), }, ), \
      rmcp::service::PeerRequestOptions::no_options(), ) .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1192; end_line = 1217;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self .run_service_operation(\"resources/read\", \
      timeout, move |service| { let params = params.clone(); async \
      move { if matches!(cancellation, RequestCancellation::OnDrop) { \
      return crate::request_input::read_resource( &service, \
      service.service(), params, cancellation, ) .await; } let \
      modern_session = requested_modern && \
      service.peer().peer_info().is_some_and(|info| { \
      info.protocol_version == ProtocolVersion::V_2026_07_28 }); if \
      modern_session { service.read_resource(params).await } else { \
      service.peer().read_resource(params).await } } .boxed() }) \
      .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1233; end_line = 1264;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self .run_service_operation_with_pause_state( \
      \"resources/read\", timeout, pause_state.clone(), move |session| \
      { let service = Arc::clone(&session.service); let params = \
      params.clone(); let input_service = service .service() \
      .for_request(Arc::clone(&send_elicitation), \
      pause_state.clone()); async move { if \
      !service.peer().peer_info().is_some_and(|info| { \
      info.protocol_version == ProtocolVersion::V_2026_07_28 }) { \
      return \
      Err(ServiceError::McpError(rmcp::ErrorData::invalid_request( \
      \"request-scoped MCP inputs require protocol 2026-07-28\", None, \
      ))); } crate::request_input::read_resource( &service, \
      &input_service, params, cancellation, ) .await } .boxed() }, ) \
      .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1430; end_line = 1438;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let edits = prepared .get_or_try_init(|| { hook.prepare( \
      \"tools/call\", Some(&request.params.name), meta.as_ref(), ) }) \
      .await;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1461; end_line = 1463;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = crate::tool_task::call(service, inputs, request, \
      task_meta, oauth) .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1481; end_line = 1487;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = RequestCancellation::OnDrop .send( service.peer(), \
      ClientRequest::CallToolRequest(request), options, ) .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1584; end_line = 1599;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = self .run_service_operation(\"requests/custom\", \
      timeout, move |service| { let params = params.clone(); async \
      move { let request = \
      crate::trace_context::traced_custom_request(method, params); \
      cancellation .send( service.peer(), \
      ClientRequest::CustomRequest(request), \
      rmcp::service::PeerRequestOptions::no_options(), ) .await } \
      .boxed() }) .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1613; end_line = 1619;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handle = service .peer() .send_cancellable_request( \
      ClientRequest::CustomRequest(request), \
      rmcp::service::PeerRequestOptions::no_options(), ) .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1771; end_line = 1771;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let transport = factory.open().await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1780; end_line = 1780;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let transport = launcher.launch(command.clone()).await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2159; end_line = 2159;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let service_result = handshake.await;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2486; end_line = 2486;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pending_transport = \
      Self::pending_transport_for(&self.transport_recipe, \
      mode).await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2487; end_line = 2493;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = self \
      .connect_pending_transport_with_initialize_retries( \
      pending_transport, &initialize_context, mode, ) .await?;" };
  { source = "rmcp-client/src/session_expiry_transport.rs"; line = 60; end_line = 60;
    pattern_kind = "ident"; await_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let result = send.await;" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 1076; end_line = 1077;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = tokio::time::timeout(Duration::from_secs(5), \
      tokio::fs::metadata(&cwd)).await;" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 174; end_line = 174;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = MockServer::start().await;" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 202; end_line = 214;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_streamable_http_client_with_protocol_mode( \
      \"test\", &server.uri(), None, None, None, \
      OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), \
      codex_exec_server::Environment::default_for_tests().get_http_client(), \
      None, McpProtocolMode::V20260728, ) .await?;" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 223; end_line = 223;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transport = \
      RmcpClient::create_pending_transport(&client.transport_recipe).await?;" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 224; end_line = 231;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = client .connect_with_retries( transport, &context, \
      InitializeMode::Normal, &[0, 0], ) .await;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 80; end_line = 81;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_in_process_client(Arc::new(ElicitationTestTransport \
      { servers })) .await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 261; end_line = 263;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_in_process_client(Arc::new(ElicitationTestTransport \
      { servers })) .await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 285; end_line = 287;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = server .send_request_with_option(request.clone(), \
      PeerRequestOptions::no_options()) .await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 313; end_line = 313;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = client.current_session().await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 318; end_line = 320;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recovered = recovered_server \
      .send_request_with_option(request, \
      PeerRequestOptions::no_options()) .await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 657; end_line = 658;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = \
      RmcpClient::new_in_process_client(Arc::new(ElicitationTestTransport \
      { servers })).await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 682; end_line = 682;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failed = client.current_session().await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 684; end_line = 684;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let replacement = replacement_client.current_session().await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 724; end_line = 724;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = client.current_session().await?;" };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 158; end_line = 163;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = service.handle_request( \
      ServerRequest::CustomRequest(CustomRequest::new(OPENAI_ELICITATION_METHOD, \
      Some(json!({ \"mode\": crate::user_verification::MODE, \
      \"title\": \"Approve\", \"description\": \"\", \"challenge\": \
      \"AQID\" })))), RequestContext::new(RequestId::Number(5000), \
      client.peer().clone()), ).await?;" };
]
