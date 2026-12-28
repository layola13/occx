(*
   Completeness deepening round 64 (2026-12-26, tools line): body-level
   await-chain let bindings [let x = <expr>.await.<chain>;] /
   [let x = <expr>.await?.<chain>;] (104 of 517 occurrences; see
   codex_body_let_await_chain_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies rmcp-client 104 occurrences semantic 1:1
   (rmcp-client 104),
   each occurrence a record of source, line, end_line, pattern_kind
   ([ident] / [mut-ident] / [tuple]), chain_kind (the first step
   after the top-level [.await]), context (what immediately
   precedes the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them swallow
   code), in source order.  ococ overlap: OCaml binds a
   synchronously produced value with no [.await] suspension point
   or post-await chain; registered only, no replacement.
*)


open Codex_body_let_await_chain_semantics

let bodied_occurrences = 104

let all_occurrences : await_chain_let list = [
  { source = "rmcp-client/src/auth_status.rs"; line = 424; end_line = 426;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = tokio::net::TcpListener::bind(\"127.0.0.1:0\") \
      .await .expect(\"listener should bind\");" };
  { source = "rmcp-client/src/auth_status.rs"; line = 510; end_line = 526;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let status = determine_streamable_http_auth_status( \"server\", \
      \"not-a-url\", None, Some(HashMap::from([( \
      \"Authorization\".to_string(), \"Bearer token\".to_string(), \
      )])), None, OAuthCredentialsStoreMode::Keyring, \
      AuthKeyringBackendKind::default(), \
      Arc::new(RecordingHttpClient::default()), \
      OAuthDiscoveryTimeout::Requested, \
      StreamableHttpRedirectMode::Legacy, ) .await \
      .expect(\"status should compute\");" };
  { source = "rmcp-client/src/auth_status.rs"; line = 535; end_line = 551;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = determine_streamable_http_auth_status( \"server\", \
      \"not-a-url\", None, None, Some(HashMap::from([( \
      \"Authorization\".to_string(), \
      \"CODEX_RMCP_CLIENT_AUTH_STATUS_TEST_TOKEN\".to_string(), )])), \
      OAuthCredentialsStoreMode::Keyring, \
      AuthKeyringBackendKind::default(), \
      Arc::new(RecordingHttpClient::default()), \
      OAuthDiscoveryTimeout::Requested, \
      StreamableHttpRedirectMode::Legacy, ) .await \
      .expect(\"status should compute\");" };
  { source = "rmcp-client/src/auth_status.rs"; line = 558; end_line = 560;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = tokio::net::TcpListener::bind(\"127.0.0.1:0\") \
      .await .expect(\"listener should bind\");" };
  { source = "rmcp-client/src/auth_status.rs"; line = 711; end_line = 721;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovery = discover_streamable_http_oauth( &server.url, \
      None, None, test_http_client().await, \
      OAuthDiscoveryTimeout::LOCAL, \
      StreamableHttpRedirectMode::Legacy, ) .await \
      .expect(\"discovery should succeed\") \
      .expect(\"oauth support should be detected\");" };
  { source = "rmcp-client/src/auth_status.rs"; line = 742; end_line = 752;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovery = discover_streamable_http_oauth( &server.url, \
      None, None, test_http_client().await, \
      OAuthDiscoveryTimeout::LOCAL, \
      StreamableHttpRedirectMode::Legacy, ) .await \
      .expect(\"discovery should succeed\") \
      .expect(\"oauth support should be detected\");" };
  { source = "rmcp-client/src/auth_status.rs"; line = 867; end_line = 869;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = tokio::net::TcpListener::bind(\"127.0.0.1:0\") \
      .await .expect(\"listener should bind\");" };
  { source = "rmcp-client/src/auth_status.rs"; line = 908; end_line = 918;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovery = discover_streamable_http_oauth( \
      &resource_server.url, None, None, test_http_client().await, \
      OAuthDiscoveryTimeout::LOCAL, \
      StreamableHttpRedirectMode::Legacy, ) .await \
      .expect(\"discovery should succeed\") \
      .expect(\"oauth support should be detected\");" };
  { source = "rmcp-client/src/auth_status.rs"; line = 935; end_line = 945;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let supported = discover_streamable_http_oauth( &server.url, \
      None, None, test_http_client().await, \
      OAuthDiscoveryTimeout::LOCAL, \
      StreamableHttpRedirectMode::Legacy, ) .await \
      .expect(\"support check should succeed\") .is_some();" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 94; end_line = 102;
    pattern_kind = "tuple"; chain_kind = "context";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (metadata, resource, resource_client_authentication) = \
      discover_ema_authorization_metadata( \
      EmaDiscoveryRequest::from(&request), request.mcp_client_secret, \
      request.token_endpoint_auth_method, ) .await \
      .context(EmaErrorDetail::new( \
      \"enterprise MCP authorization server discovery failed\", ))?;" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 142; end_line = 142;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = \
      server.received_requests().await.expect(\"requests\");" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 237; end_line = 240;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = exchange_ema_auth_token(exchange, \
      std::convert::identity) .await .err() \
      .context(\"cross-origin redirect must fail\")?;" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 232; end_line = 232;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = \
      server.received_requests().await.expect(\"requests\");" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 153; end_line = 153;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = \
      requests.recv().await.expect(\"authenticated request\");" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 253; end_line = 256;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = requests .recv() .await \
      .expect(\"retry after transient failure\");" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 270; end_line = 270;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_request = \
      requests.recv().await.expect(\"first request\");" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 272; end_line = 272;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delayed_request = \
      requests.recv().await.expect(\"delayed request\");" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 284; end_line = 284;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let renewed_request = \
      requests.recv().await.expect(\"renewed request\");" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 301; end_line = 301;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let next_request = \
      requests.recv().await.expect(\"next request\");" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 388; end_line = 388;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = \
      requests.recv().await.expect(\"authenticated request\");" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 421; end_line = 421;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dispatched = \
      requests.recv().await.expect(\"admitted request\");" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 194; end_line = 194;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = \
      server.received_requests().await.expect(\"recorded requests\");" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 400; end_line = 400;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let requests = \
      server.received_requests().await.expect(\"requests\");" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 93; end_line = 103;
    pattern_kind = "tuple"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (token_endpoint, client_authentication) = \
      resolve_ema_idp_token_endpoint( issuer, client_secret, \
      idp.token_endpoint_auth_method, http_client, redirect_mode, ) \
      .await .context(EmaErrorDetail::new( \
      \"enterprise IdP discovery or validation failed\", ))?;" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 145; end_line = 147;
    pattern_kind = "mut-ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut manager = \
      AuthorizationManager::new_with_oauth_http_client(issuer, \
      http_client) .await \
      .context(\"failed to create enterprise IdP metadata discovery client\")?;" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 149; end_line = 154;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolution = manager .resolve_metadata() .await \
      .context(EmaErrorDetail::new( \
      \"failed to discover enterprise IdP authorization metadata\", \
      ))?;" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 201; end_line = 211;
    pattern_kind = "tuple"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (token_endpoint, client_authentication) = \
      resolve_ema_idp_token_endpoint( request.issuer, \
      request.client_secret, request.token_endpoint_auth_method, \
      request.http_client, request.redirect_mode, ) .await \
      .context(EmaErrorDetail::new( \
      \"enterprise IdP discovery or validation failed\", ))?;" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 220; end_line = 223;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = tokio::time::timeout(REREAD_TEST_TIMEOUT, identity) \
      .await? .err() .context(\"credential reread should fail\")?;" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 362; end_line = 365;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let error = resolve_ema_idp_identity_in(request(&issuer, \
      &snapshot), &keyring) .await .err() \
      .expect(\"must not reuse the stale snapshot or fall back to its ID token\");" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 159; end_line = 164;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = login( &issuer, None, None, ) .await .err() \
      .expect(\"reject mismatched discovery issuer\");" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 196; end_line = 196;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = \
      login.wait().await.err().expect(\"reject provider response\");" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 395; end_line = 403;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token_requests = server .received_requests() .await \
      .expect(\"recorded OAuth requests\") .into_iter() \
      .filter(|request| { request.method == http::Method::POST && \
      request.url.path() == \"/idp/token\" }) .collect::<Vec<_>>();" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 183; end_line = 186;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = \
      tokio::time::timeout(std::time::Duration::from_secs(5), \
      starting) .await?? .err() \
      .expect(\"logout must invalidate a start during provider setup\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1193; end_line = 1195;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reply = timeout(Duration::from_secs(3), route_rx.recv()) \
      .await? .expect(\"elicitation reached user\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1283; end_line = 1293;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let followup = timeout( Duration::from_secs(1), \
      self.client.call_tool( \"followup\".into(), None, |_| Ok(None), \
      Some(Duration::from_secs(2)), ), ) .await \
      .expect(\"recovery must release worker and semaphore\")?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1650; end_line = 1653;
    pattern_kind = "tuple"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (second_reply, ready) = timeout(Duration::from_secs(3), \
      fixture.route_rx.recv()) .await \
      .context(\"second elicitation was not routed\")? \
      .expect(\"second elicitation reached user\");" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 208; end_line = 208;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = \
      server.received_requests().await.expect(\"recorded requests\");" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 95; end_line = 95;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let headers = \
      cancelled.headers().await.expect(\"cached headers\");" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 134; end_line = 153;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dropped_pid = tokio::time::timeout(Duration::from_secs(5), \
      async { tokio::select! { _ = dropped.headers() => \
      panic!(\"helper completed before cancellation\"), pid = async { \
      loop { match std::fs::read_to_string(&dropped_started) { Ok(pid) \
      if pid.ends_with('\\n') => { break \
      pid.trim().parse::<libc::pid_t>().expect(\"helper PID\"); } \
      Ok(_) => {} Err(error) if error.kind() == \
      std::io::ErrorKind::NotFound => {} Err(error) => \
      panic!(\"failed to read helper PID: {error}\"), } \
      tokio::time::sleep(Duration::from_millis(10)).await; } } => pid, \
      } }) .await .expect(\"helper started before cancellation\");" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 199; end_line = 199;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = \
      failed.headers().await.err().expect(\"failed helper\");" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 200; end_line = 200;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = \
      failed.headers().await.err().expect(\"cached failure\");" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 223; end_line = 223;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = \
      provider.headers().await.expect(\"initial helper headers\");" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 227; end_line = 227;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let next = \
      provider.headers().await.expect(\"preserved credentials\");" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 261; end_line = 263;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cross_listener = TcpListener::bind(\"127.0.0.1:0\") .await \
      .expect(\"bind cross-origin server\");" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 275; end_line = 277;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(\"127.0.0.1:0\") .await \
      .expect(\"bind test server\");" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 525; end_line = 528;
    pattern_kind = "tuple"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let (response, mut body) = client .http_request_stream(params) \
      .await .expect(\"original OAuth response\");" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 535; end_line = 538;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let response = client .http_request(params) .await \
      .expect(\"original OAuth response\");" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 101; end_line = 105;
    pattern_kind = "ident"; chain_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let metadata = manager .resolve_metadata() .await \
      .map_err(crate::perform_oauth_login::login_discovery_error)? \
      .metadata;" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 308; end_line = 313;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = snapshot .clone() .pin_ema_credentials_in(&keyring) \
      .await .err() .expect(\"backend pin must fail\");" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 318; end_line = 323;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let removed = snapshot .clone() \
      .pin_ema_credentials_in(&keyring) .await .err() \
      .expect(\"removed grant must fail\");" };
  { source = "rmcp-client/src/oauth/refresh_lock_tests.rs"; line = 17; end_line = 24;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = RefreshCredentialLock::acquire_in( \
      codex_home.path(), store_key, Duration::from_millis( 50), ) \
      .await .err() \
      .expect(\"contending lock acquisition should time out\");" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 178; end_line = 183;
    pattern_kind = "ident"; chain_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = guard .resolve_metadata() .await \
      .map_err(crate::perform_oauth_login::login_discovery_error) \
      .context(\"failed to resolve OAuth metadata before using stored refresh credentials\")? \
      .metadata;" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 68; end_line = 70;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = CredentialStore::acquire_refresh_guard(&store) \
      .await? .expect(\"coordinated refresh guard\");" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 120; end_line = 120;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut credentials = \
      store.load().await?.expect(\"stored credentials\");" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 179; end_line = 179;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cached = store.load().await?.expect(\"cached credentials\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1086; end_line = 1086;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let live = \
      persistor.stored_credentials().await.expect(\"adopted login\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1129; end_line = 1132;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let live = persistor .stored_credentials() .await \
      .expect(\"original credentials\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1606; end_line = 1609;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cached = persistor .stored_credentials() .await \
      .expect(\"cached credentials\");" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 848; end_line = 848;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = \
      reader.await??.expect(\"read captured the stored credential\");" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 75; end_line = 84;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let callback = timeout(flow.timeout, async { tokio::select! { \
      callback = &mut flow.rx => \
      callback.context(\"OAuth callback was cancelled\"), input = \
      read_callback(authorization_url.clone()) => { \
      parse_callback_url(&input?, &flow.redirect_uri, \
      &authorization_url) } } }) .await \
      .context(\"timed out waiting for OAuth callback\")??;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 500; end_line = 503;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization_requests = authorization_server \
      .received_requests() .await \
      .expect(\"authorization server should record requests\");" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 556; end_line = 559;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = authorization(&server, redirect, \
      McpOAuthClientRegistration::Cimd) .await .err() \
      .expect(\"invalid CIMD metadata or callback should fail\");" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 566; end_line = 569;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = authorization(&server, valid, \
      McpOAuthClientRegistration::Dcr) .await .err() \
      .expect(\"explicit DCR should require an advertised registration endpoint\");" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 63; end_line = 65;
    pattern_kind = "tuple"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (metadata, scopes) = \
      discover_authorization_metadata(&issuer, http_client()) .await? \
      .expect(\"the server published authorization metadata\");" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 150; end_line = 152;
    pattern_kind = "tuple"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (metadata, scopes) = \
      discover_authorization_metadata(&resource.uri(), http_client()) \
      .await? \
      .expect(\"the separate issuer published authorization metadata\");" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 908; end_line = 911;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let callback = timeout(self.timeout, &mut self.rx) .await \
      .context(\"timed out waiting for OAuth callback\")? \
      .context(\"OAuth callback was cancelled\")?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 931; end_line = 935;
    pattern_kind = "tuple"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (client_id, credentials_opt) = self .oauth_state \
      .get_credentials() .await \
      .context(\"failed to retrieve OAuth credentials\")?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1000; end_line = 1004;
    pattern_kind = "ident"; chain_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = auth_manager .resolve_metadata() .await \
      .map_err(login_discovery_error)? .metadata;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1157; end_line = 1159;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(\"127.0.0.1:0\") .await \
      .expect(\"bind metadata listener\");" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1311; end_line = 1325;
    pattern_kind = "tuple"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (auth_manager, metadata) = resolve_authorization_manager( \
      &format!(\"{base_url}/mcp\"), \
      Arc::new(OAuthHttpClientAdapter::new( \
      Arc::new(RouteAwareHttpClient::new(HttpClientFactory::new( \
      OutboundProxyPolicy::ReqwestDefault, ))), HeaderMap::new(), \
      &format!(\"{base_url}/mcp\"), )), OAuthLoginPurpose::Mcp, None, \
      None, ) .await \
      .expect(\"resolve pre-registered OAuth metadata\");" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1326; end_line = 1337;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prepared = start_authorization( auth_manager, metadata, \
      scopes, redirect_uri, \"configured-client\", \
      \"eci-prd-pub-codex-123\", None, OAuthLoginPurpose::Mcp, ) \
      .await .expect(\"start pre-registered OAuth authorization\");" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1340; end_line = 1343;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization_url = oauth_state .get_authorization_url() \
      .await .expect(\"read authorization URL\");" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1371; end_line = 1373;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(\"127.0.0.1:0\") .await \
      .expect(\"bind authorization metadata listener\");" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1423; end_line = 1437;
    pattern_kind = "tuple"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (auth_manager, metadata) = resolve_authorization_manager( \
      &format!(\"{issuer}/mcp\"), \
      Arc::new(OAuthHttpClientAdapter::new( \
      Arc::new(RouteAwareHttpClient::new(HttpClientFactory::new( \
      OutboundProxyPolicy::ReqwestDefault, ))), HeaderMap::new(), \
      &format!(\"{issuer}/mcp\"), )), OAuthLoginPurpose::Mcp, None, \
      None, ) .await \
      .expect(\"resolve issuer-aware authorization metadata\");" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1438; end_line = 1449;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prepared = start_authorization( auth_manager, metadata, &[], \
      redirect_uri, \"test-callback\", \"test-client\", None, \
      OAuthLoginPurpose::Mcp, ) .await \
      .expect(\"start issuer-aware authorization\");" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2539; end_line = 2541;
    pattern_kind = "tuple"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut manager, metadata) = \
      resolve_mcp_authorization_manager(url, oauth_http_client) .await \
      .context(\"failed to resolve OAuth metadata before using stored credentials\")?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 374; end_line = 376;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut response_tx = timeout(Duration::from_secs( 5), \
      route_rx.recv()) .await? \
      .expect(\"elicitation reached UI without user-verification capability\");" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 398; end_line = 400;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut response_tx = timeout(Duration::from_secs( 5), \
      route_rx.recv()) .await? \
      .expect(\"connection still accepts elicitations after cancellation\");" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 469; end_line = 471;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut response_tx = timeout(Duration::from_secs( 5), \
      route_rx.recv()) .await? \
      .expect(\"elicitation reached the UI\");" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 533; end_line = 535;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut response_tx = timeout(Duration::from_secs( 5), \
      route_rx.recv()) .await? \
      .expect(\"verification was routed to the UI\");" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 595; end_line = 597;
    pattern_kind = "tuple"; chain_kind = "expect";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (first_id, mut first) = timeout(Duration::from_secs( 5), \
      route_rx.recv()) .await? \
      .expect(\"first verification reached UI\");" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 598; end_line = 600;
    pattern_kind = "tuple"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (second_id, second) = timeout(Duration::from_secs( 5), \
      route_rx.recv()) .await? \
      .expect(\"second verification reached UI\");" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 633; end_line = 635;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let accepted = timeout(Duration::from_secs( 5), \
      server.receive()) .await? \
      .expect(\"second request survived cancellation\");" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 659; end_line = 659;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stream = streams.recv().await.expect(\"in-process stream\");" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 146; end_line = 148;
    pattern_kind = "ident"; chain_kind = "with_read_only_tools";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, mode) .await? \
      .with_read_only_tools(read_only);" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 167; end_line = 185;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = server .received_requests() .await \
      .expect(\"recorded requests\") .into_iter() .filter(|request| \
      request.method == \"POST\") .map(|request| \
      request.body_json::<Value>().expect(\"JSON-RPC request\")) \
      .filter(|body| matches!(body[\"method\"].as_str(), \
      Some(\"tools/list\" | \"tools/call\"))) .map(|body| { let params \
      = &body[\"params\"]; json!({ \"method\": body[\"method\"], \
      \"readOnly\": params[\"_meta\"][\"openai/readOnly\"], \
      \"callId\": params[\"_meta\"][\"callId\"], \"cursor\": \
      params[\"cursor\"], \"arguments\": params[\"arguments\"], }) }) \
      .collect::<Vec<_>>();" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1748; end_line = 1759;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = RmcpClient::new_stdio_client_with_protocol_mode( \
      OsString::from(\"never-launch\"), Vec::new(), Some(env), &[], \
      None, \
      Arc::new(LocalStdioServerLauncher::new(std::env::current_dir()?)), \
      McpProtocolMode::V20260728, ) .await .err() \
      .expect(\"an unsupported stdio protocol must fail before launch\");" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 146; end_line = 148;
    pattern_kind = "ident"; chain_kind = "with_read_only_tools";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, McpProtocolMode::Legacy) \
      .await? .with_read_only_tools( true);" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 183; end_line = 197;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let requests = \
      server.received_requests().await.expect(\"recorded requests\") \
      .into_iter() .filter(|request| request.method == \"POST\") \
      .filter_map(|request| { let body: Value = \
      request.body_json().expect(\"JSON-RPC request\"); \
      (body[\"method\"] == \"tools/call\").then(|| { let meta = \
      &body[\"params\"][\"_meta\"]; json!({ \"session\": \
      request.headers.get(\"mcp-session-id\").map(|value| \
      value.to_str().unwrap()), \"callId\": meta[\"callId\"], \
      \"policy\": meta[\"codex/network-policy-meta\"], \"readOnly\": \
      meta[\"openai/readOnly\"], }) }) }).collect::<Vec<_>>();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 496; end_line = 498;
    pattern_kind = "ident"; chain_kind = "with_read_only_tools";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      Arc::clone(&elicitation_modes)) .await? .with_read_only_tools( \
      true);" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 690; end_line = 696;
    pattern_kind = "ident"; chain_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let methods = server .received_requests() .await .unwrap() \
      .iter() .map(|request| \
      request.body_json::<Value>().unwrap()[\"method\"].clone()) \
      .collect::<Vec<_>>();" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 83; end_line = 86;
    pattern_kind = "ident"; chain_kind = "context";
    context = "block-head"; terminator = "semicolon";
    text = "let requests = authorization_server .received_requests() .await \
      .context(\"authorization-server request recording should be enabled\")?;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 387; end_line = 392;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovery = timeout( REDIRECT_DISCOVERY_TEST_TIMEOUT, \
      discover_with_local_http_client(&resource_url, \
      StreamableHttpRedirectMode::Legacy), ) .await \
      .context(\"OAuth metadata redirect cycles must fail within the bounded discovery timeout\")?;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 638; end_line = 658;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = perform_oauth_login_return_url( \
      \"untrusted-oauth-metadata\", &resource_url, \
      OAuthCredentialsStoreMode::File, AuthKeyringBackendKind::Direct, \
      None, None, &[], oauth_config.as_ref(), \
      McpOAuthClientRegistration::Dcr, None, Some( 5), None, None, \
      None, local_http_client(), StreamableHttpRedirectMode::Legacy, ) \
      .await .err() \
      .context(\"untrusted OAuth authorization metadata must fail\")?;" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 196; end_line = 198;
    pattern_kind = "ident"; chain_kind = "context";
    context = "block-head"; terminator = "semicolon";
    text = "let active = timeout(Duration::from_secs(5), \
      request.notifications.recv()) .await? \
      .context(\"event stream closed before activation\")?;" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 205; end_line = 207;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = timeout(Duration::from_secs(5), \
      request.notifications.recv()) .await? \
      .context(\"event stream closed before delivery\")?;" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 219; end_line = 221;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let closed = timeout(Duration::from_secs(5), \
      stream_closed_rx.recv()) .await? \
      .context(\"cancelled stream did not close\")?;" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 230; end_line = 232;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let closed = timeout(Duration::from_secs(5), \
      stream_closed_rx.recv()) .await? \
      .context(\"cancelled stream did not close\")?;" };
  { source = "rmcp-client/tests/resources.rs"; line = 127; end_line = 134;
    pattern_kind = "ident"; chain_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = client .read_resource( \
      ReadResourceRequestParams::new(uri), \
      Some(Duration::from_secs(5)), ) .await \
      .expect_err(\"missing resource must return a protocol error\") \
      .context(\"resources/read failed\");" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 171; end_line = 182;
    pattern_kind = "ident"; chain_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool_calls = server .received_requests() .await .unwrap() \
      .into_iter() .filter(|request| { request .body_json::<Value>() \
      .ok() .is_some_and(|body| body[\"method\"] == \"tools/call\") }) \
      .count();" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 250; end_line = 250;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let requests = \
      mcp.received_requests().await.expect(\"request recording\");" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 441; end_line = 452;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let tool_calls = mcp .received_requests() .await \
      .expect(\"request recording\") .iter() .filter(|request| { \
      request .body_json::<Value>() .ok() .is_some_and(|body| \
      body[\"method\"] == \"tools/call\") }) .count();" };
  { source = "rmcp-client/tests/streamable_http_remote.rs"; line = 131; end_line = 148;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = client .initialize( params, Some(timeout), \
      Box::new(|_, _| { async { Ok(ElicitationResponse { action: \
      ElicitationAction::Accept, content: None, meta: None, }) } \
      .boxed() }), ) .await .err() \
      .context(\"the stalled MCP handshake must time out\")?;" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 389; end_line = 392;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let line = tokio::time::timeout(remaining, lines.next_line()) \
      .await .context(\"timed out waiting for exec-server stdout\")?? \
      .context(\"exec-server stdout closed before emitting listen URL\")?;" };
]
