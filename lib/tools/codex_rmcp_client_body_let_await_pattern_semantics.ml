(*
   Completeness deepening round 61 (2026-12-26, tools line): body-level
   non-plain-pattern await let bindings -- tuple destructures
   [let (a, b) = <expr>.await;], mutable bindings
   [let mut x = <expr>.await;] and struct destructures
   [let S { f, .. } = <expr>.await;], optionally fallible
   (504 occurrences over 7 of the 18 owning crates; see
   codex_body_let_await_pattern_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies rmcp-client 120 (test-file 97; rmcp-client 120)
   occurrences semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([tuple] / [mut-ident] / [struct]),
   await_kind ([plain-call] / [method-call] / [path-call] /
   [place]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments dropped
   where collapsing would let them swallow code), in source order.
   ococ overlap: OCaml destructures or mutates a synchronously
   produced value with no [.await] suspension point; registered
   only, no replacement.
*)


open Codex_body_let_await_pattern_semantics

let bodied_occurrences = 120

let all_occurrences : await_pattern_let list = [
  { source = "rmcp-client/src/auth_status.rs"; line = 251; end_line = 252;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut authorization_manager = \
      AuthorizationManager::new_with_oauth_http_client(url, \
      Arc::new(oauth_http_client)).await?;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1111; end_line = 1111;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut map = sync_barrier_map().lock().await;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1157; end_line = 1157;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut map = sync_barrier_map().lock().await;" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 561; end_line = 561;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut armed_failure = state.armed_failure.lock().await;" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 132; end_line = 132;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut guard = stdin.lock().await;" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 107; end_line = 112;
    pattern_kind = "struct"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EmaIdpIdentity { token_endpoint, subject_token, \
      credentials, client_authentication: idp_client_authentication, } = \
      request.idp_identity.await?;" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 141; end_line = 146;
    pattern_kind = "struct"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EmaResource { server_url: server, resource, \
      authorization_servers: issuers, client, } = \
      discover_ema_resource(request).await?;" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 214; end_line = 219;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (metadata, actual_resource, _) = \
      discover_ema_authorization_metadata( \
      EmaDiscoveryRequest::from(&exchange), None, None, ) .await?;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 254; end_line = 254;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_response, mut body) = \
      client.http_request_stream(params).await?;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 290; end_line = 290;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_, mut body) = client.http_request_stream(params).await?;" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 256; end_line = 262;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_, metadata, authentication) = \
      resolve_ema_idp_authorization_manager( issuer, Arc::new(client), \
      client_secret, token_endpoint_auth_method, ) .await?;" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 182; end_line = 182;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_server, issuer) = discovery().await;" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 254; end_line = 254;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_server, issuer) = discovery().await;" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 274; end_line = 274;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_server, issuer) = discovery().await;" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 318; end_line = 318;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (server, issuer) = discovery().await;" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 292; end_line = 294;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut response = client .post(&server, &discover, \
      ProtocolVersion::V_2026_07_28) .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 380; end_line = 386;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (manager, mut metadata, _) = \
      resolve_ema_idp_authorization_manager( issuer, \
      Arc::new(EnterpriseOAuthHttpClient(http_client)), client_secret, \
      token_endpoint_auth_method, ) .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 131; end_line = 131;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut stream = \
      tokio::net::TcpStream::connect((\"127.0.0.1\", port)).await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 459; end_line = 461;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut authority = credentials .commit_if(|| async { \
      Some(attempt.lock().await) }) .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 442; end_line = 450;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut stream = adapter .get_stream( uri.clone(), \
      Some(\"session-a\".into()), None, None, HashMap::new(), ) .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 657; end_line = 657;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut socket, _) = listener.accept().await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 946; end_line = 947;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut response = \
      codex_exec_server::HttpClient::http_request_stream(&self.inner, \
      params).await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1378; end_line = 1378;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut fixture = \
      start_reply_404_fixture(Reply404FixtureConfig::default()).await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1390; end_line = 1394;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut fixture = \
      start_reply_404_fixture(Reply404FixtureConfig { handshake: \
      RecoveryHandshake::InitializedSse, ..Default::default() }) .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1413; end_line = 1413;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut fixture = start_reply_404_fixture(config).await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1432; end_line = 1432;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut fixture = start_reply_404_fixture(config).await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1454; end_line = 1458;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut fixture = \
      start_reply_404_fixture(Reply404FixtureConfig { handshake: \
      RecoveryHandshake::DelayedInitialize, ..Default::default() }) \
      .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1473; end_line = 1477;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut fixture = \
      start_reply_404_fixture(Reply404FixtureConfig { handshake: \
      RecoveryHandshake::DelayedInitialized, ..Default::default() }) \
      .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1495; end_line = 1499;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut fixture = \
      start_reply_404_fixture(Reply404FixtureConfig { handshake, \
      ..Default::default() }) .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1528; end_line = 1532;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut fixture = \
      start_reply_404_fixture(Reply404FixtureConfig { handshake: \
      RecoveryHandshake::HealthyInitializeSse, ..Default::default() }) \
      .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1546; end_line = 1551;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut fixture = \
      start_reply_404_fixture(Reply404FixtureConfig { handshake: \
      RecoveryHandshake::InitializedSse, protocol_mode: \
      crate::McpProtocolMode::V20260728, ..Default::default() }) .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1574; end_line = 1578;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut fixture = \
      start_reply_404_fixture(Reply404FixtureConfig { expire_replacement: \
      true, ..Default::default() }) .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1610; end_line = 1614;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut fixture = \
      start_reply_404_fixture(Reply404FixtureConfig { expire_replacement: \
      true, ..Default::default() }) .await?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1645; end_line = 1649;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut fixture = \
      start_reply_404_fixture(Reply404FixtureConfig { saturated_queue: \
      true, ..Default::default() }) .await?;" };
  { source = "rmcp-client/src/oauth.rs"; line = 935; end_line = 935;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (client_id, maybe_credentials) = \
      manager.get_credentials().await?;" };
  { source = "rmcp-client/src/oauth.rs"; line = 954; end_line = 954;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (client_id, maybe_credentials) = \
      manager.get_credentials().await?;" };
  { source = "rmcp-client/src/oauth.rs"; line = 971; end_line = 971;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (client_id, maybe_credentials) = \
      manager.get_credentials().await?;" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 144; end_line = 144;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut guard = manager.lock().await;" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 177; end_line = 177;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut guard = manager.lock().await;" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 74; end_line = 74;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut manager = auth_manager.lock().await;" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 133; end_line = 133;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_client_id, credentials) = \
      manager.get_credentials().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 76; end_line = 76;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, _server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 148; end_line = 148;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (env, server, mut initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 181; end_line = 181;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, _server, mut tokens) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 207; end_line = 207;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 243; end_line = 243;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, mut initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 368; end_line = 368;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, mut initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 534; end_line = 534;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 615; end_line = 615;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, _server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 640; end_line = 640;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_client_id, token_response) = \
      guard.get_credentials().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 650; end_line = 650;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, _server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 670; end_line = 670;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 701; end_line = 701;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 733; end_line = 733;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 763; end_line = 763;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 765; end_line = 765;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (auth_manager, store) = \
      coordinated_manager_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 814; end_line = 814;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, mut initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 836; end_line = 836;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, mut initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 858; end_line = 858;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 885; end_line = 885;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, mut initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 938; end_line = 938;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, mut initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1058; end_line = 1058;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1102; end_line = 1102;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1146; end_line = 1146;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1190; end_line = 1190;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1224; end_line = 1224;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1227; end_line = 1227;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (auth_manager, _) = \
      coordinated_manager_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1268; end_line = 1268;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (auth_manager, store) = \
      coordinated_manager_for(tokens).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1280; end_line = 1280;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut manager = authorization_manager_for(tokens).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1320; end_line = 1322;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut manager = \
      AuthorizationManager::new_with_oauth_http_client(tokens.url.clone(), \
      oauth_http_client) .await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1389; end_line = 1389;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, mut initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1451; end_line = 1451;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1486; end_line = 1486;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1556; end_line = 1556;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, mut initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 389; end_line = 389;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_env, server, initial) = test_context().await?;" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 51; end_line = 73;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut flow = OauthLoginFlow::new( server_name, server_url, \
      store_mode, keyring_backend_kind, OAuthHttpContext { http_headers, \
      env_http_headers, http_client, redirect_mode: \
      StreamableHttpRedirectMode::Legacy, }, scopes, oauth_config, \
      OAuthLoginPurpose::Mcp, client_registration, oauth_resource, false, \
      callback_port, callback_url, global_callback_url, None, ) .await?;" };
  { source = "rmcp-client/src/oauth_client_registration.rs"; line = 45; end_line = 46;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut auth_manager, metadata) = \
      resolve_mcp_authorization_manager(server_url, http_client).await?;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 157; end_line = 158;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut state, query) = authorization(&server, &redirect, \
      McpOAuthClientRegistration::Auto).await?;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 230; end_line = 230;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_, query) = authorization(&server, redirect, \
      registration).await?;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 346; end_line = 351;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut state, query) = authorization( &issuer_server, \
      &redirect_uri, McpOAuthClientRegistration::Dcr, ) .await?;" };
  { source = "rmcp-client/src/oauth_discovery.rs"; line = 44; end_line = 44;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut scopes = manager.select_initial_scopes(&[]).await;" };
  { source = "rmcp-client/src/parent_socket_tests.rs"; line = 27; end_line = 27;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut peer, _) = listener.accept().await?;" };
  { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 54; end_line = 54;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut client = socket.connect().await?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 988; end_line = 988;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (manager, metadata) = \
      resolve_mcp_authorization_manager(server_url, http_client).await?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 997; end_line = 998;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut auth_manager = \
      AuthorizationManager::new_with_oauth_http_client(server_url, \
      http_client).await?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1248; end_line = 1248;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (base_url, _registration_requests) = \
      spawn_oauth_metadata_server().await;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1309; end_line = 1309;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (base_url, registration_requests) = \
      spawn_oauth_metadata_server().await;" };
  { source = "rmcp-client/src/request_input.rs"; line = 146; end_line = 146;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (responses, contains_proof) = respond(service, \
      input_service, requests).await?;" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 1072; end_line = 1072;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut transport = launcher.launch(command).await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 169; end_line = 170;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut client = \
      RmcpClient::new_in_process_client(Arc::new(ElicitationTestTransport \
      { servers })).await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 660; end_line = 670;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (server, initialized) = timeout(LIFECYCLE_TIMEOUT, async { \
      tokio::join!( ElicitationTestServer.serve(stream), \
      client.initialize( \
      ClientConfig::default().with_protocol_version(ProtocolVersion::V_2025_06_18), \
      Some(LIFECYCLE_TIMEOUT), Box::new(|_, _| Box::pin(async { \
      anyhow::bail!(\"unexpected elicitation\") })), ), ) }) .await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 681; end_line = 681;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (client, _server) = lifecycle_client().await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 683; end_line = 683;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (replacement_client, _replacement_server) = \
      lifecycle_client().await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 686; end_line = 686;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = client.state.lock().await;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 712; end_line = 712;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (client, _server) = lifecycle_client().await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 435; end_line = 435;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (server, polled, cancelled) = \
      cancellable_task_server().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 463; end_line = 463;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (server, polled, cancelled) = \
      cancellable_task_server().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 496; end_line = 496;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (server, polled, cancelled) = \
      cancellable_task_server().await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 554; end_line = 557;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (result, ()) = tokio::time::timeout(Duration::from_secs( \
      5), async { tokio::join!(call, shutdown) }) .await?;" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 179; end_line = 184;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut first = client .send_event_stream_request(Some(json!({ \
      \"name\": \"github.pull_request.opened\", \"arguments\": \
      {\"project\": \"codex\"}, }))) .await?;" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 185; end_line = 190;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut second = client \
      .send_event_stream_request(Some(json!({ \"name\": \
      \"gmail.message.received\", \"arguments\": {\"project\": \"codex\"}, \
      }))) .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 199; end_line = 199;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 242; end_line = 242;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 115; end_line = 115;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 132; end_line = 132;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 146; end_line = 146;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 160; end_line = 160;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 180; end_line = 180;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 211; end_line = 211;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 233; end_line = 233;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 258; end_line = 258;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 280; end_line = 280;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 308; end_line = 308;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 340; end_line = 340;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 371; end_line = 371;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 397; end_line = 397;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 426; end_line = 426;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 455; end_line = 455;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery/telemetry_tests.rs"; line = 51; end_line = 51;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_remote.rs"; line = 48; end_line = 48;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_server, base_url) = \
      spawn_streamable_http_server().await?;" };
]
