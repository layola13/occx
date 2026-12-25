(*
   Completeness deepening round 62 (2026-12-26, tools line): body-level
   plain-identifier await let bindings with a plain-call receiver
   [let x = <callee>(<args>).await;] / [.await?;] (633 occurrences;
   see codex_body_let_await_plain_call_semantics for the census
   definition, the 64,250 primary-lens total and the shared semantic
   core).  This module bodies rmcp-client 215 occurrences semantic 1:1,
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

let bodied_occurrences = 215

let all_occurrences : await_plain_call_let list = [
  { source = "rmcp-client/src/auth_status.rs"; line = 597; end_line = 605;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovery = discover_streamable_http_oauth( &url, None, \
      None, test_http_client().await, OAuthDiscoveryTimeout::LOCAL, \
      StreamableHttpRedirectMode::Legacy, ) .await;" };
  { source = "rmcp-client/src/auth_status.rs"; line = 703; end_line = 709;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = spawn_oauth_discovery_server(serde_json::json!({ \
      \"authorization_endpoint\": \"https://example.com/authorize\", \
      \"token_endpoint\": \"https://example.com/token\", \
      \"authorization_response_iss_parameter_supported\": true, \
      \"scopes_supported\": [\"profile\", \" email \", \"profile\", \
      \"\", \"   \"], })) .await;" };
  { source = "rmcp-client/src/auth_status.rs"; line = 734; end_line = 740;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = spawn_oauth_discovery_server(serde_json::json!({ \
      \"issuer\": null, \"authorization_endpoint\": \
      \"https://example.com/authorize\", \"token_endpoint\": \
      \"https://example.com/token\", \
      \"authorization_response_iss_parameter_supported\": true, })) \
      .await;" };
  { source = "rmcp-client/src/auth_status.rs"; line = 767; end_line = 775;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovery = discover_streamable_http_oauth( \
      \"http://example.com/mcp\", None, None, http_client.clone(), \
      OAuthDiscoveryTimeout::LOCAL, \
      StreamableHttpRedirectMode::Legacy, ) .await;" };
  { source = "rmcp-client/src/auth_status.rs"; line = 794; end_line = 802;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovery = discover_streamable_http_oauth( \
      \"http://example.com/mcp\", None, None, http_client.clone(), \
      OAuthDiscoveryTimeout::Requested, \
      StreamableHttpRedirectMode::Legacy, ) .await;" };
  { source = "rmcp-client/src/auth_status.rs"; line = 818; end_line = 829;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovery = discover_streamable_http_oauth( \
      \"http://example.com/mcp\", Some(HashMap::from([( \
      \"X-Mcp-Discovery\".to_string(), \
      \"configured-value\".to_string(), )])), None, \
      http_client.clone(), OAuthDiscoveryTimeout::LOCAL, \
      StreamableHttpRedirectMode::AgentPluginV1, ) .await;" };
  { source = "rmcp-client/src/auth_status.rs"; line = 856; end_line = 861;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let authorization_server = \
      spawn_oauth_discovery_server(serde_json::json!({ \
      \"authorization_endpoint\": \"https://example.com/authorize\", \
      \"token_endpoint\": \"https://example.com/token\", \
      \"scopes_supported\": [\"unrelated:admin\", \
      \"offline_access\"], })) .await;" };
  { source = "rmcp-client/src/auth_status.rs"; line = 929; end_line = 933;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = spawn_oauth_discovery_server(serde_json::json!({ \
      \"authorization_endpoint\": \"https://example.com/authorize\", \
      \"token_endpoint\": \"https://example.com/token\", })) .await;" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 354; end_line = 354;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovered = \
      discover_ema_resource(EmaDiscoveryRequest::from(&exchange)).await;" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 350; end_line = 350;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = exchange(&server, \"refresh-token\", \
      scopes).await;" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 147; end_line = 153;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shared = resolve_ema_idp_authorization_manager( &issuer, \
      client.clone(), None, None, ) .await;" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 261; end_line = 261;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let identity = resolve_ema_idp_identity_in(request(&issuer, \
      &snapshot), &keyring).await?;" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 289; end_line = 289;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let identity = resolve_ema_idp_identity_in(request(&issuer, \
      &snapshot), &keyring).await;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 89; end_line = 92;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let handle = login( issuer, None, None, ) .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 190; end_line = 193;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let login = login( &issuer, None, None, ) .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 308; end_line = 311;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let login = login( &issuer, None, None, ) .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 386; end_line = 386;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let login = login(&issuer, Some(callback_url), \
      auth_method).await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 566; end_line = 566;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let canceled = complete_login(&issuer).await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 587; end_line = 587;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let retained = complete_login(&issuer).await?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 601; end_line = 601;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let old = complete_login(&issuer).await?;" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 195; end_line = 198;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let pending = login( &issuer, None, None, ) .await?;" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 199; end_line = 199;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let staged = complete_login(&issuer).await?;" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 275; end_line = 275;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let stale = complete_login(&issuer).await?;" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 296; end_line = 296;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale = complete_login(&issuer).await?;" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 838; end_line = 838;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let body = collect_body(&mut body_stream, \
      maximum_response_bytes).await?;" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 851; end_line = 851;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let body = collect_body(&mut body_stream, \
      maximum_response_bytes).await?;" };
  { source = "rmcp-client/src/http_headers.rs"; line = 316; end_line = 316;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = send(params).await?;" };
  { source = "rmcp-client/src/http_headers.rs"; line = 327; end_line = 327;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = send(retry).await?;" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 35; end_line = 35;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let headers = run_helper(&helper, dir.path()).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 164; end_line = 164;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = runtime_for(&initial, mode).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 190; end_line = 190;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = runtime_for(&tokens, \
      crate::McpOAuthRefreshMode::Legacy).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 209; end_line = 209;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = runtime_for(&initial, mode).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 248; end_line = 248;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = runtime_for(&initial, \
      crate::McpOAuthRefreshMode::Coordinated).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 559; end_line = 559;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = runtime_for(&initial, mode).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 560; end_line = 560;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = runtime_for(&initial, mode).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 651; end_line = 651;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let persistor = persistor_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 672; end_line = 672;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = runtime_for(&initial, mode).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 724; end_line = 724;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = runtime_for(&initial, \
      crate::McpOAuthRefreshMode::Coordinated).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 746; end_line = 746;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let persistor = persistor_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 823; end_line = 823;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let persistor = persistor_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 845; end_line = 845;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let persistor = persistor_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 866; end_line = 866;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let persistor = persistor_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 903; end_line = 903;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let persistor = persistor_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 977; end_line = 977;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = runtime_for(&initial, mode).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1071; end_line = 1071;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let persistor = persistor_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1111; end_line = 1111;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let persistor = persistor_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1148; end_line = 1148;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let persistor = persistor_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1193; end_line = 1193;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let persistor = persistor_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1413; end_line = 1413;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = runtime_for(&initial, mode).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1453; end_line = 1453;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = runtime_for(&initial, mode).await?;" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1488; end_line = 1488;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let persistor = persistor_for(&initial).await?;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 106; end_line = 120;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let prepared = start_authorization( &format!(\"{}/mcp\", \
      server.uri()), Arc::new(OAuthHttpClientAdapter::new( \
      Arc::new(RouteAwareHttpClient::new(HttpClientFactory::new( \
      OutboundProxyPolicy::ReqwestDefault, ))), HeaderMap::new(), \
      &format!(\"{}/mcp\", server.uri()), )), &[\"read\"], \
      redirect_uri, CALLBACK_ID, registration, ) .await?;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 152; end_line = 155;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = oauth_server(json!({ \
      \"authorization_response_iss_parameter_supported\": \
      supports_issuer, })) .await;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 173; end_line = 173;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token_requests = requests_to(&server, \"/token\").await;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 229; end_line = 229;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = oauth_server(metadata).await;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 233; end_line = 233;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registrations = requests_to(&server, \"/register\").await;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 361; end_line = 361;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token_requests = requests_to(&endpoint_server, \
      \"/token\").await;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 470; end_line = 484;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prepared = start_authorization( &resource_url, \
      Arc::new(OAuthHttpClientAdapter::new( \
      Arc::new(RouteAwareHttpClient::new(HttpClientFactory::new( \
      OutboundProxyPolicy::ReqwestDefault, ))), default_headers, \
      &resource_url, )), &[], &redirect_uri, CALLBACK_ID, \
      McpOAuthClientRegistration::Dcr, ) .await?;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 555; end_line = 555;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = oauth_server(metadata).await;" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 565; end_line = 565;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let server = oauth_server(json!({\"registration_endpoint\": \
      null})).await;" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 103; end_line = 103;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = discover_authorization_metadata(&issuer, \
      http_client()).await;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 88; end_line = 88;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = metadata_manager(&resource, &authorization, \
      issuer_path).await?;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 152; end_line = 152;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = metadata_manager(&resource, &authorization, \
      \"/adfs\").await?;" };
  { source = "rmcp-client/src/request_input.rs"; line = 189; end_line = 189;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = respond_one(service, input_service, \
      request).await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2091; end_line = 2091;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let initial = handshake_timeout(timeout, transport).await;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2660; end_line = 2665;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = active_time_timeout(Duration::from_millis(50), \
      pause_state.subscribe(), async { \
      time::sleep(Duration::from_millis(90)).await; \"done\" }) \
      .await;" };
  { source = "rmcp-client/src/tool_input_tests.rs"; line = 100; end_line = 100;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = timeout(Duration::from_secs( 5), call).await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 105; end_line = 105;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initialized = timeout(Duration::from_secs(5), \
      server.receive()).await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 121; end_line = 121;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = timeout(Duration::from_secs(5), \
      server.receive()).await?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 485; end_line = 485;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reason = timeout(Duration::from_secs( 1), \
      client.waiting()).await??;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 239; end_line = 239;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 275; end_line = 275;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::Legacy).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 333; end_line = 333;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 484; end_line = 484;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, mode).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 520; end_line = 520;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 521; end_line = 521;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_info = initialize_client(&client).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 549; end_line = 549;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 550; end_line = 550;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_info = initialize_client(&client).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 580; end_line = 580;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 605; end_line = 605;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 636; end_line = 636;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 688; end_line = 688;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 787; end_line = 787;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 836; end_line = 836;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::Legacy).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 898; end_line = 898;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 942; end_line = 942;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 993; end_line = 993;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1045; end_line = 1045;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1105; end_line = 1105;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1154; end_line = 1154;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1195; end_line = 1195;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1227; end_line = 1227;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1262; end_line = 1262;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1350; end_line = 1350;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1459; end_line = 1459;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1460; end_line = 1460;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initialized = initialize_client(&client).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1547; end_line = 1547;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1594; end_line = 1594;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1649; end_line = 1649;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1685; end_line = 1685;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1730; end_line = 1730;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 29; end_line = 29;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, mode).await?;" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 168; end_line = 168;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = http_client(&server, \
      McpProtocolMode::V20260728).await?;" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 221; end_line = 221;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = http_client(&server, \
      McpProtocolMode::Legacy).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 217; end_line = 217;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      Arc::new(Mutex::new(Vec::new()))).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 302; end_line = 302;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 303; end_line = 303;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other_client = create_client(&server, \
      Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 591; end_line = 591;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 696; end_line = 696;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      Arc::clone(&elicitation_modes)).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 772; end_line = 772;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      Arc::clone(&elicitation_modes)).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 172; end_line = 223;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = client( &server, capabilities, Box::new(move |_, \
      request| { if let Elicitation::OpenAiElicitationForm { meta, \
      message, requested_schema } = request { let expected = \
      rich_form_request(); assert_eq!( json!({\"_meta\": meta, \
      \"message\": message, \"requestedSchema\": requested_schema}), \
      json!({ \"_meta\": expected[\"params\"][\"_meta\"], \
      \"message\": expected[\"params\"][\"message\"], \
      \"requestedSchema\": expected[\"params\"][\"requestedSchema\"] \
      }) ); return Box::pin(async { Ok(ElicitationResponse { action: \
      ElicitationAction::Accept, content: Some(json!({\"confirmed\": \
      true})), meta: None, }) }); } if let \
      Elicitation::Mcp(ElicitRequestParams::FormElicitationParams { \
      meta, .. }) = request { assert_eq!( meta.and_then(|meta| \
      meta.get(\"inputContext\").cloned()), \
      Some(json!(\"server-context\")) ); return Box::pin(async { \
      Ok(ElicitationResponse { action: ElicitationAction::Accept, \
      content: Some(json!({\"confirmed\": true})), meta: None, }) \
      }); } assert_eq!( request, Elicitation::UserVerification { \
      meta: Some(json!({\"example/display\": {\"label\": \
      \"Operation\"}})), title: \"Verify action\".into(), \
      description: \"Verify the requested operation\".into(), \
      challenge: \"AQID\".into(), } ); let response = \
      response(action.clone(), content.clone()); Box::pin(async move \
      { Ok(response) }) }), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 255; end_line = 267;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = client( &server, capabilities(), Box::new(|_, _| \
      { Box::pin(async { Ok(response( ElicitationAction::Accept, \
      json!({\"credentialId\": \"test\", \"signature\": \"BAUG\"}), \
      )) }) }), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 302; end_line = 307;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = client( &server, capabilities, Box::new(|_, _| \
      panic!(\"must not prompt\")), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 337; end_line = 342;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = client( &server, capabilities(), Box::new(|_, _| \
      panic!(\"must not prompt\")), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 405; end_line = 413;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = client( &server, capabilities, Box::new(move |_, \
      _| { let response = response(action.clone(), content.clone()); \
      Box::pin(async move { Ok(response) }) }), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 453; end_line = 465;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = client( &server, capabilities(), Box::new(|_, _| \
      { Box::pin(async { Ok(response( ElicitationAction::Accept, \
      json!({\"credentialId\": \"test\", \"signature\": \"BAUG\"}), \
      )) }) }), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 502; end_line = 514;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = client( &server, capabilities(), Box::new(|_, _| \
      { Box::pin(async { Ok(response( ElicitationAction::Accept, \
      json!({\"credentialId\": \"test\", \"signature\": \"BAUG\"}), \
      )) }) }), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 557; end_line = 562;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = client( &server, capabilities(), Box::new(|_, _| \
      panic!(\"shared input must use the calling chat's \
      callback\")), ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 136; end_line = 167;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = server( move |body| match \
      (body[\"method\"].as_str(), step.fetch_add(1, \
      Ordering::SeqCst)) { (Some(\"tasks/get\"), 0 | 2) => { let mut \
      status = task_status(\"input_required\"); \
      status[\"inputRequests\"] = json!({\"confirm\": \
      elicitation_request(\"form\")}); status } \
      (Some(\"tasks/update\"), 1) => { assert_eq!( \
      body[\"params\"][\"inputResponses\"], json!({\"confirm\": { \
      \"action\":\"accept\", \"content\":{\"confirmed\":true}, \
      \"_meta\":{\"clientContext\":\"preserved\"}, }}) ); json!({ \
      \"resultType\": \"complete\", \"_meta\": \
      {\"io.modelcontextprotocol/serverInfo\": \
      {\"name\":\"mrtr-test\",\"version\":\"1.0.0\"}}, }) } \
      (Some(\"tasks/get\"), 3) => { let mut status = \
      task_status(\"completed\"); status[\"result\"] = \
      json!({\"content\":[],\"structuredContent\":{\"answer\":42},\"isError\":false}); \
      status } other => panic!(\"unexpected task RPC or order: \
      {other:?}\"), }, ) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 169; end_line = 174;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client_with_hook( &server, \
      Arc::clone(&inputs), \
      Some(McpRequestHookProvider::new(Arc::new(MethodHook))), ) \
      .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 175; end_line = 175;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = call(&client).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 187; end_line = 217;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = server( move |body| match \
      (body[\"method\"].as_str(), step.fetch_add(1, \
      Ordering::SeqCst)) { (Some(\"tasks/get\"), 0 | 1) => { let mut \
      status = task_status(\"working\"); status[\"statusMessage\"] = \
      json!(\"Scanning\"); status } (Some(\"tasks/get\"), 2 | 6) => \
      task_status(\"working\"), (Some(\"tasks/get\"), 3) => { let \
      mut status = task_status(\"input_required\"); \
      status[\"inputRequests\"] = json!({\"confirm\": \
      elicitation_request(\"form\")}); status } \
      (Some(\"tasks/update\"), 4) => \
      json!({\"resultType\":\"complete\"}), (Some(\"tasks/get\"), 5) \
      => { let mut status = task_status(\"input_required\"); \
      status[\"inputRequests\"] = json!({\"confirm\": \
      elicitation_request(\"form\")}); status[\"statusMessage\"] = \
      json!(\"Applying answer\"); status } (Some(\"tasks/get\"), 7) \
      => { let mut status = task_status(\"completed\"); \
      status[\"statusMessage\"] = json!(\"Finished\"); \
      status[\"result\"] = \
      json!({\"content\":[],\"structuredContent\":{\"answer\":42}}); \
      status } other => panic!(\"unexpected task RPC or order: \
      {other:?}\"), }, ) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 219; end_line = 219;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      Arc::clone(&inputs)).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 281; end_line = 287;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = server(move |body| { assert_eq!(body[\"method\"], \
      \"tasks/get\"); let mut status = task_status(\"completed\"); \
      status[\"result\"] = reply.clone(); status }) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 288; end_line = 288;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 289; end_line = 289;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = call(&client).await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 307; end_line = 332;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = server_with_id(\"opaque/\".repeat(700), move \
      |body| { let round = next.load(Ordering::SeqCst); let key = \
      format!(\"confirm-{round}\"); match body[\"method\"].as_str() \
      { Some(\"tasks/get\") => { let mut status = if round == ROUNDS \
      { let mut status = task_status(\"completed\"); \
      status[\"result\"] = json!({\"content\":[]}); status } else { \
      let mut status = task_status(\"input_required\"); \
      status[\"inputRequests\"] = json!({(key): \
      elicitation_request(\"form\")}); status }; status[\"taskId\"] \
      = body[\"params\"][\"taskId\"].clone(); status } \
      Some(\"tasks/update\") => { \
      assert_eq!(body[\"params\"][\"inputResponses\"][&key][\"action\"], \
      \"accept\"); next.fetch_add(1, Ordering::SeqCst); \
      json!({\"resultType\":\"complete\"}) } other => \
      panic!(\"unexpected task RPC: {other:?}\"), } }) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 334; end_line = 334;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, \
      Arc::clone(&inputs)).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 348; end_line = 362;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = server(move |body| { assert_eq!(body[\"method\"], \
      \"tasks/get\"); let poll = polls.fetch_add(1, \
      Ordering::SeqCst); if poll == 2 { if answer_during_poll { \
      notify.notify_one(); } return task_status(\"cancelled\"); } \
      let mut status = task_status(\"input_required\"); \
      status[\"statusMessage\"] = json!(format!(\"Confirm step \
      {poll}\")); status[\"inputRequests\"] = json!({\"confirm\": \
      elicitation_request(\"form\")}); status }) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 363; end_line = 363;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 413; end_line = 428;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = server({ let polled = Arc::clone(&polled); let \
      cancelled = Arc::clone(&cancelled); move |body| match \
      body[\"method\"].as_str() { Some(\"tasks/get\") => { \
      polled.notify_one(); task_status(\"working\") } \
      Some(\"tasks/cancel\") => { cancelled.notify_one(); \
      json!({\"resultType\":\"complete\"}) } other => \
      panic!(\"unexpected RPC: {other:?}\"), } }) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 436; end_line = 436;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 464; end_line = 464;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 497; end_line = 502;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client_with_hook( &server, Arc::default(), \
      Some(McpRequestHookProvider::new(Arc::new(MethodHook))), ) \
      .await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 535; end_line = 535;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 569; end_line = 578;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = server(|body| { if body[\"method\"] == \
      \"tasks/cancel\" { return \
      json!({\"resultType\":\"complete\"}); } let mut status = \
      task_status(\"completed\"); status[\"taskId\"] = \
      json!(\"someone-else\"); status[\"result\"] = \
      json!({\"content\":[]}); status }) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 579; end_line = 579;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 611; end_line = 611;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 622; end_line = 633;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = server({ let cancelled = Arc::clone(&cancelled); \
      move |body| match body[\"method\"].as_str() { \
      Some(\"tasks/get\") => task_status(\"working\"), \
      Some(\"tasks/cancel\") => { cancelled.notify_one(); \
      json!({\"resultType\":\"complete\"}) } other => \
      panic!(\"unexpected RPC: {other:?}\"), } }) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 634; end_line = 634;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 654; end_line = 659;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = server(|_| { let mut status = \
      task_status(\"completed\"); status[\"result\"] = \
      json!({\"content\":[],\"structuredContent\":{\"answer\":42}}); \
      status }) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 670; end_line = 670;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 706; end_line = 706;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = server(|_| \
      json!({\"resultType\":\"complete\"})).await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 716; end_line = 716;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 730; end_line = 734;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = server(|body| { assert_eq!(body[\"method\"], \
      \"tasks/cancel\"); json!({\"resultType\": \"complete\"}) }) \
      .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 745; end_line = 745;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 756; end_line = 756;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = server(|_| \
      json!({\"resultType\":\"complete\"})).await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 766; end_line = 766;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 778; end_line = 778;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = server(|_| \
      json!({\"resultType\":\"complete\"})).await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 785; end_line = 785;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 812; end_line = 812;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = server(|_| \
      json!({\"resultType\":\"complete\"})).await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 826; end_line = 826;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 840; end_line = 846;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = server(move |body| { assert_eq!(body[\"method\"], \
      \"tasks/get\"); let mut status = task_status(\"failed\"); \
      status[\"error\"] = response.clone(); status }) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 847; end_line = 847;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 861; end_line = 870;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = server(|body| { if body[\"method\"] == \
      \"tasks/cancel\" { return \
      json!({\"resultType\":\"complete\"}); } \
      assert_eq!(body[\"method\"], \"tasks/get\"); let mut status = \
      task_status(\"input_required\"); status[\"inputRequests\"] = \
      json!({\"confirm\": elicitation_request(\"form\")}); status }) \
      .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 882; end_line = 882;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 915; end_line = 926;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = server(move |body| { assert_eq!(body[\"method\"], \
      \"tasks/get\"); if polls.fetch_add(1, Ordering::SeqCst) == 0 { \
      let mut status = task_status(\"working\"); \
      status[\"pollIntervalMs\"] = json!(750); return status; } let \
      mut status = task_status(\"completed\"); status[\"result\"] = \
      json!({\"content\":[],\"structuredContent\":{\"done\":true}}); \
      status }) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 927; end_line = 927;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 953; end_line = 982;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = server(move |body| { let mut status = \
      task_status(\"input_required\"); let form = \
      elicitation_request(\"form\"); match (step.fetch_add(1, \
      Ordering::SeqCst), body[\"method\"].as_str()) { (0, \
      Some(\"tasks/get\")) => status[\"inputRequests\"] = \
      json!({\"a\": form}), (1, Some(\"tasks/get\")) => \
      status[\"inputRequests\"] = json!({\"a\": form, \"b\": form}), \
      (2, Some(\"tasks/get\")) => { \
      assert_eq!(shown.load(Ordering::SeqCst), 2); \
      status[\"inputRequests\"] = json!({\"b\": form, \"c\": form}); \
      } (3, Some(\"tasks/update\")) => { assert_eq!( \
      body[\"params\"][\"inputResponses\"], json!({ \"b\": \
      {\"action\": \"accept\", \"content\": {\"confirmed\": true}}, \
      \"c\": {\"action\": \"accept\", \"content\": {\"confirmed\": \
      false}}, }) ); return json!({\"resultType\": \"complete\"}); } \
      (4, Some(\"tasks/get\")) => { status = \
      task_status(\"completed\"); status[\"result\"] = \
      json!({\"content\": []}); } other => panic!(\"unexpected task \
      RPC or order: {other:?}\"), } status }) .await;" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 983; end_line = 983;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&server, Arc::default()).await?;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 222; end_line = 222;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let discovery = discover_with_local_http_client(&resource_url, \
      redirect_mode).await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 324; end_line = 325;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovery = discover_with_local_http_client(&resource_url, \
      StreamableHttpRedirectMode::Legacy).await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 446; end_line = 447;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovery = discover_with_local_http_client(&resource_url, \
      StreamableHttpRedirectMode::Legacy).await;" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 500; end_line = 508;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let local_discovery = discover_streamable_http_oauth( \
      &server_url, None, None, local_http_client(), \
      OAuthDiscoveryTimeout::LOCAL, \
      StreamableHttpRedirectMode::Legacy, ) .await?;" };
  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 110; end_line = 110;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = initialize_modern_client(&server).await?;" };
  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 157; end_line = 157;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = initialize_modern_client(&server).await?;" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 266; end_line = 266;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 107; end_line = 107;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let grandchild_pid = \
      wait_for_pid_file(&child_pid_file).await?;" };
  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 156; end_line = 156;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_pid = wait_for_pid_file(&server_pid_file).await?;" };
  { source = "rmcp-client/tests/resources.rs"; line = 75; end_line = 75;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = resource_client().await?;" };
  { source = "rmcp-client/tests/resources.rs"; line = 125; end_line = 125;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = resource_client().await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 716; end_line = 724;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = run_issuer_startup_child( &server_url, \
      &stored_issuer, match access_token { \
      IssuerMismatchAccessToken::Expired => \"expired\", \
      IssuerMismatchAccessToken::Unexpired => \"unexpired\", }, ) \
      .await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 857; end_line = 857;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = run_issuer_startup_child(&server_url, \
      &issuer_a_url, \"unexpired\").await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 939; end_line = 939;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = auth_status(&format!(\"{}/mcp\", \
      first_login_server.uri())).await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 965; end_line = 965;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = \
      auth_status(LEGACY_REFRESHABLE_SERVER_URL).await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 996; end_line = 996;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = auth_status(UNEXPIRED_SERVER_URL).await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1021; end_line = 1021;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = auth_status(REFRESHABLE_SERVER_URL).await?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 463; end_line = 469;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = save_oauth_tokens( SERVER_NAME, \
      &stored_tokens(url, \"replacement\"), mode, backend, ) .await;" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 238; end_line = 238;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initialization = initialize_client(&client).await;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 121; end_line = 121;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client_with_http_client(&base_url, \
      Arc::new(http_client.clone())).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 122; end_line = 122;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = call_echo_tool(&client, \
      \"after-init-retry\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 136; end_line = 136;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 137; end_line = 137;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = call_echo_tool(&client, \
      \"after-status-retry\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 150; end_line = 150;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 151; end_line = 151;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = call_echo_tool(&client, \
      \"after-json-status-retry\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 167; end_line = 167;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 168; end_line = 168;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = call_echo_tool(&client, \
      \"after-notification-status-retry\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 181; end_line = 181;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 212; end_line = 212;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 234; end_line = 234;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 259; end_line = 259;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 261; end_line = 261;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let warmup = call_echo_tool(&client, \"warmup\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 272; end_line = 272;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recovered = call_echo_tool(&client, \"recovered\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 285; end_line = 285;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client_with_http_client(&base_url, \
      Arc::new(http_client.clone())).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 287; end_line = 287;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let warmup = call_echo_tool(&client, \"warmup\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 299; end_line = 299;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recovered = call_echo_tool(&client, \
      \"recovered-after-retry\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 309; end_line = 309;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 311; end_line = 311;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let warmup = call_echo_tool(&client, \"warmup\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 341; end_line = 341;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 351; end_line = 351;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = call_echo_tool(&client, \"rejected\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 372; end_line = 372;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 374; end_line = 374;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let warmup = call_echo_tool(&client, \"warmup\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 398; end_line = 398;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 400; end_line = 400;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let warmup = call_echo_tool(&client, \"warmup\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 427; end_line = 427;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 429; end_line = 429;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let warmup = call_echo_tool(&client, \"warmup\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 447; end_line = 447;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recovered = call_echo_tool(&client, \
      \"after-double-404\").await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 456; end_line = 456;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_client(&base_url).await?;" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 458; end_line = 458;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let warmup = call_echo_tool(&client, \"warmup\").await?;" };
  { source = "rmcp-client/tests/streamable_http_remote.rs"; line = 49; end_line = 49;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec_server = spawn_exec_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_remote.rs"; line = 53; end_line = 53;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = create_remote_client(&base_url, \
      exec_server.client.clone()).await?;" };
  { source = "rmcp-client/tests/streamable_http_remote.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = call_echo_tool(&client, \"remote\").await?;" };
  { source = "rmcp-client/tests/streamable_http_remote.rs"; line = 86; end_line = 86;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec_server = spawn_exec_server().await?;" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 324; end_line = 329;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let address = wait_for_streamable_http_server( &mut child, \
      &bound_addr_path, Duration::from_secs( 20), ) .await?;" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 359; end_line = 359;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let websocket_url = read_exec_server_listen_url(&mut \
      child).await?;" };
]
