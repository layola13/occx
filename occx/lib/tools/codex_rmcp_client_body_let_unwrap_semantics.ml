(*
   Completeness deepening round 54 (2026-12-25, tools line):
   body-level remaining panic-variant extraction let
   bindings [let <pat> = <expr>.unwrap();] /
   [.unwrap_err();] / [.expect_err(msg);] (517 occurrences
   over 16 of the 18 owning crates; see
   codex_body_let_unwrap_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies
   rmcp-client 131 occurrences (test-file 121)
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

let bodied_occurrences = 131

let all_occurrences : unwrap_let list = [
  { source = "rmcp-client/src/auth_status.rs"; line = 415; end_line = 415;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = discovery.expect_err(\"the recording HTTP client \
     rejects OAuth discovery\");" };
  { source = "rmcp-client/src/auth_status.rs"; line = 637; end_line = 649;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = discover_streamable_http_oauth( &format!(\"{}/mcp\", \
     resource_server.uri()), Some(HashMap::from([( \
     \"x-api-key\".to_string(), \"sensitive-key\".to_string(), )])), \
     None, test_http_client().await, OAuthDiscoveryTimeout::LOCAL, \
     StreamableHttpRedirectMode::Legacy, ) .await \
     .expect_err(\"cross-origin OAuth discovery redirects must be \
     rejected\");" };
  { source = "rmcp-client/src/auth_status.rs"; line = 677; end_line = 690;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = determine_streamable_http_auth_status( \
     \"transient-http-error\", &format!(\"{}/mcp\", server.uri()), \
     None, None, None, OAuthCredentialsStoreMode::File, \
     AuthKeyringBackendKind::default(), test_http_client().await, \
     OAuthDiscoveryTimeout::LOCAL, \
     StreamableHttpRedirectMode::Legacy, ) .await \
     .expect_err(\"transient OAuth discovery failures must not become \
     unsupported access\");" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 686; end_line = 691;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = typed_elicitation_result(ElicitationResponse { \
     action: ElicitationAction::Accept, content: None, meta: \
     Some(json!([\"invalid\"])), }) .expect_err(\"modern elicitation \
     metadata must be an object\");" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 469; end_line = 471;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = exchange_ema_auth_token(exchange, \
     std::convert::identity) .await .expect_err(\"invalid grant\");" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 354; end_line = 354;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = result.expect_err(\"resource AS widened the IdP grant\");" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 411; end_line = 413;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let error = exchange(&server, \"refresh-token\", &[]) .await \
     .expect_err(\"SDK must reject unsupported authorization\");" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 514; end_line = 516;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = exchange(&server, SENTINEL, &[]) .await \
     .expect_err(\"provider error should fail\");" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 341; end_line = 341;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = result.expect_err(\"unauthorized operation fails \
     without replay\");" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 618; end_line = 622;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let save_error = complete_login(&issuer) .await? .commit_if(|| \
     async { Some(()) }) .await .unwrap_err();" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 623; end_line = 630;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delete_error = delete_enterprise_oauth_tokens( \
     CREDENTIAL_NAME, &issuer, OAuthCredentialsStoreMode::Keyring, \
     AuthKeyringBackendKind::Direct, ) .await .unwrap_err();" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 650; end_line = 657;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let lock_error = delete_enterprise_oauth_tokens( \
     CREDENTIAL_NAME, &issuer, OAuthCredentialsStoreMode::Keyring, \
     AuthKeyringBackendKind::Direct, ) .await .unwrap_err();" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 228; end_line = 231;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = transport .recover_lagged_events() .await \
     .expect_err(\"evicted output must close the transport\");" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 253; end_line = 256;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = transport .recover_lagged_events() .await \
     .expect_err(\"missing retained output must close the \
     transport\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 220; end_line = 222;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = limit .observe(b\"data: b\\n\") .expect_err(\"a \
     comment must not reset previously retained data\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 241; end_line = 243;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = limit .observe(b\"!\") .expect_err(\"an unterminated \
     comment must not bypass the limit\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 258; end_line = 260;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = limit .observe(b\"data: aaa\\ndata: bbb\\n\\n\") \
     .expect_err(\"joined multiline event data must remain size \
     limited\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 299; end_line = 301;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = limit .observe(b\"\") .expect_err(\"a rejected event \
     must not be resumed\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 318; end_line = 320;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = limit .observe(b\"x\") .expect_err(\"saturating \
     counts must still reject an oversized event\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 473; end_line = 473;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = server.received_requests().await.unwrap();" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 955; end_line = 955;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = \
     tokio::net::TcpListener::bind(\"127.0.0.1:0\").await.unwrap();" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 960; end_line = 960;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut socket, _) = listener.accept().await.unwrap();" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1251; end_line = 1253;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = timeout(limit, self.parent.take().expect(\"parent \
     call is pending\")) .await?? .expect_err(\"expired reply cannot \
     replay the original call\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1275; end_line = 1278;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = self .fresh(Some(budget)) .await \
     .expect_err(\"recovery must respect fresh call timeout\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1440; end_line = 1442;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = timeout(Duration::from_secs(1), fresh) .await?? \
     .expect_err(\"caller timeout must not wait for DELETE\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1557; end_line = 1557;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = fixture.server.received_requests().await.unwrap();" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1585; end_line = 1587;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = timeout(Duration::from_secs(3), fresh) .await?? \
     .expect_err(\"replacement expired\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1594; end_line = 1597;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = timeout(Duration::from_secs(8), sibling) .await \
     .context(\"expired replacement left an unbounded sibling \
     pending\")?? .expect_err(\"expired replacement must fail \
     sibling\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1626; end_line = 1628;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = timeout(Duration::from_secs(3), fresh) .await?? \
     .expect_err(\"stale replacement expired\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1630; end_line = 1633;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = timeout(Duration::from_secs(8), sibling) .await \
     .context(\"stale replacement left an unbounded sibling \
     pending\")?? .expect_err(\"expired stale replacement must fail \
     sibling\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1687; end_line = 1689;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = timeout(Duration::from_secs(1), flood) .await?? \
     .expect_err(\"concurrent old-session call must fail\");" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 114; end_line = 114;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = response.expect_err(\"plaintext hostname redirects \
     must fail\");" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 138; end_line = 146;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = client .http_request(HttpRequestParams { method: \
     \"GET\".to_string(), body: None, timeout_ms: Some(timeout_ms), \
     ..request(\"https://mcp.example/loop\") }) .await \
     .expect_err(\"redirect loops must respect both limits\");" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 15; end_line = 17;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = run_helper(&McpHttpHeadersHelper::new(command), \
     dir.path()) .await .expect_err(\"reserved header\");" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 225; end_line = 225;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale = provider.refresh(original.refresh_epoch).await.unwrap();" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 361; end_line = 361;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(\"127.0.0.1:0\").await.unwrap();" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 577; end_line = 610;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = client .request( HttpRequestParams { method: \
     \"POST\".to_string(), url: \
     \"http://example.com/mcp\".to_string(), headers: Vec::new(), \
     body: Some(b\"original request\".to_vec().into()), timeout_ms: \
     Some(5_000), redirect_policy: HttpRedirectPolicy::Stop, \
     request_id: \"mcp-request\".to_string(), stream_response: false, \
     }, |params| { let mut requests = \
     requests.lock().expect(\"requests lock\"); let status = if \
     requests.is_empty() { 401 } else { 307 }; requests.push(params); \
     async move { tokio::time::sleep(Duration::from_millis( \
     20)).await; Ok(HttpRequestResponse { status, headers: \
     vec![HttpHeader { name: \"Location\".to_string(), value: \
     \"http://example.com/redirected\".to_string(), value_env_var: \
     None, }], body: Vec::new().into(), }) } .boxed() }, |response| \
     response, ) .await .expect_err(\"refreshed proxy redirect must \
     fail\");" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 176; end_line = 178;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = acquisition .await .expect_err(\"cached grant must \
     not survive a change\");" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 271; end_line = 273;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = snapshot .load_ema_credentials(&keyring) \
     .expect_err(\"keyring failure must be terminal\");" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 301; end_line = 303;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = snapshot .load_ema_credentials(&keyring) \
     .expect_err(\"backend read must fail\");" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 334; end_line = 337;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = pinned \
     .invalidate_ema_credentials_if_current_in(&keyring, \
     std::future::ready(true)) .await .unwrap_err();" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 48; end_line = 48;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let credentials = store.load().await?.unwrap();" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 257; end_line = 257;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut credentials = store.load().await?.unwrap();" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 265; end_line = 265;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let durable = load_oauth_tokens_from_file(&initial.server_name, \
     &initial.url)?.unwrap();" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 275; end_line = 275;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reloaded = store.load().await?.unwrap();" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 309; end_line = 309;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let credentials = store.load().await?.unwrap();" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 337; end_line = 337;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let durable = load_oauth_tokens_from_file(&initial.server_name, \
     &initial.url)?.unwrap();" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 228; end_line = 231;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = runtime .refresh_if_needed() .await \
     .expect_err(\"missing resource\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 464; end_line = 464;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let requests = server.received_requests().await.unwrap();" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 629; end_line = 632;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = persistor .refresh_if_needed_in(&keyring_store, \
     Duration::from_secs( 45)) .await .expect_err(\"the resolved \
     keyring read error should abort refresh\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 653; end_line = 656;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = persistor .refresh_if_needed() .await \
     .expect_err(\"a removed authoritative credential should abort \
     refresh\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 748; end_line = 751;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = persistor .refresh_if_needed() .await \
     .expect_err(\"a provider-rejected refresh token should require \
     reauthorization\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 825; end_line = 828;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = persistor .refresh_if_needed() .await \
     .expect_err(\"a changed issuer must abort refresh\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 847; end_line = 850;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = persistor .refresh_if_needed() .await \
     .expect_err(\"a missing issuer must abort refresh\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 873; end_line = 876;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = persistor .refresh_if_needed() .await \
     .expect_err(\"an issuer-less refresh token must not be \
     adopted\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 905; end_line = 908;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = persistor .refresh_if_needed() .await \
     .expect_err(\"a transient provider failure should not erase \
     valid credentials\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1124; end_line = 1127;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = persistor .refresh_if_needed() .await \
     .expect_err(\"an unbound replacement must not enter the \
     authorization manager\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1156; end_line = 1159;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = persistor .refresh_if_needed() .await \
     .expect_err(\"refresh failed\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1195; end_line = 1201;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = persistor .refresh_if_needed_in( \
     &MockKeyringStore::default(), Duration::from_millis( 50), ) \
     .await .expect_err(\"provider request should reach its explicit \
     timeout\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1246; end_line = 1248;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = refresh .await? .expect_err(\"the scoped provider \
     request must time out\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1255; end_line = 1255;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stored = load_oauth_tokens_from_file(&initial.server_name, \
     &initial.url)?.unwrap();" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1420; end_line = 1420;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let saved = load_oauth_tokens_from_file(&initial.server_name, \
     &initial.url)?.unwrap();" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 286; end_line = 292;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = \
     save_oauth_tokens_with_keyring_with_fallback_to_file( \
     &keyring_store, AuthKeyringBackendKind::Secrets, \
     &tokens.server_name, &tokens, ) .expect_err(\"aggregate-store \
     lock failure must abort Auto persistence\");" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 312; end_line = 319;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = resolve_oauth_tokens_from_store_policy( \
     &keyring_store, &tokens.server_name, &tokens.url, \
     OAuthCredentialsStoreMode::Auto, \
     AuthKeyringBackendKind::Secrets, ) .expect_err(\"aggregate-store \
     lock failure must abort Auto resolution\");" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 337; end_line = 337;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut credentials = store.load().await?.unwrap();" };
  { source = "rmcp-client/src/oauth_callback_input_tests.rs"; line = 42; end_line = 43;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = parse_callback_url(input, redirect, \
     \"https://issuer.example?state=csrf\").unwrap_err();" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 125; end_line = 125;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = authorization.received_requests().await.unwrap();" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 189; end_line = 192;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = manager .resolve_metadata() .await \
     .expect_err(\"discovery must fail closed\");" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 289; end_line = 299;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = adapter .execute_with_metadata_fallback( \
     oauth2::http::Request::builder() .method(\"GET\") \
     .uri(\"https://issuer.example/.well-known/oauth-authorization-server/adfs\") \
     .body(Vec::new())?, OAuthHttpRedirectPolicy::Stop, \
     Some(Duration::from_millis( 150)), ) .await \
     .expect_err(\"fallback requests must share the original \
     deadline\");" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 451; end_line = 461;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = adapter .execute_request( \
     oauth2::http::Request::builder() .method(\"POST\") \
     .uri(format!(\"{}/register\", server.uri())) .body(Vec::new())?, \
     OAuthHttpRedirectPolicy::Follow, \
     (!oversized_redirect_body).then_some(Duration::from_millis( \
     700)), ) .await .expect_err(\"redirects must preserve request \
     timeout and response body limits\");" };
  { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 12; end_line = 12;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let created = creation_time(unsafe { GetCurrentProcess() }).unwrap();" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1496; end_line = 1513;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = perform_oauth_login( \"configured-client\", \
     \"http://127.0.0.1:1/mcp\", OAuthCredentialsStoreMode::Disabled, \
     AuthKeyringBackendKind::default(), None, None, &[], None, \
     McpOAuthClientRegistration::Auto, None, \
     Some(listener.local_addr()?.port()), None, None, \
     http_client.clone(), ) .await .expect_err(\"local login should \
     be disabled\");" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1524; end_line = 1524;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let url = \
     Url::parse(\"https://example.com/metadata?key=private\").unwrap();" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1575; end_line = 1592;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = perform_oauth_login( \"configured-client\", \
     \"http://127.0.0.1:1/mcp?key=private\", \
     OAuthCredentialsStoreMode::default(), \
     AuthKeyringBackendKind::default(), None, None, &[], None, \
     McpOAuthClientRegistration::Auto, None, None, None, None, \
     http_client.clone(), ) .await .expect_err(\"OAuth metadata \
     discovery should fail through the supplied client\");" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1625; end_line = 1645;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = perform_oauth_login_silent( \"plugin-login\", \
     &format!(\"{}/mcp\", server.uri()), \
     OAuthCredentialsStoreMode::File, \
     AuthKeyringBackendKind::default(), None, None, &[], \
     oauth_config, McpOAuthClientRegistration::Auto, None, None, \
     None, None, \
     Arc::new(RouteAwareHttpClient::new(HttpClientFactory::new( \
     OutboundProxyPolicy::ReqwestDefault, ))), \
     StreamableHttpRedirectMode::Legacy, ) .await .expect_err(\"the \
     metadata document has no resource\");" };
  { source = "rmcp-client/src/protocol_mode.rs"; line = 122; end_line = 124;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = McpProtocolMode::V20260728 \
     .stdio_mode(Some(OsStr::new(\"1999-01-01\"))) .expect_err(\"an \
     unknown protocol marker must fail\");" };
  { source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs"; line = 109; end_line = 109;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = server.received_requests().await.unwrap();" };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 88; end_line = 90;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = tokio::time::timeout(Duration::from_secs( 2), \
     result) .await? .unwrap_err();" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 279; end_line = 281;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = timeout(Duration::from_secs( 5), server_rx.recv()) \
     .await? .unwrap()?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 315; end_line = 317;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recovered_server = timeout(Duration::from_secs( 5), \
     server_rx.recv()) .await? .unwrap()?;" };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 64; end_line = 66;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = timeout(Duration::from_secs( 5), \
     server.receive()) .await? .unwrap();" };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 107; end_line = 109;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = timeout(Duration::from_secs( 5), \
     server.receive()) .await? .unwrap();" };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 176; end_line = 178;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = timeout(Duration::from_secs( 5), \
     server.receive()) .await? .unwrap();" };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 203; end_line = 205;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = timeout(Duration::from_secs( 5), \
     server.receive()) .await? .unwrap();" };
  { source = "rmcp-client/src/utils.rs"; line = 327; end_line = 334;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let err = create_env_for_mcp_server( None, \
     &[McpServerEnvVar::Config { name: \"REMOTE\".to_string(), \
     source: Some(\"remote\".to_string()), }], ) .expect_err(\"remote \
     source should require remote stdio\");" };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 16; end_line = 16;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let resource = \
     Url::parse(\"https://mcp.example/mcp?test-resource-canary\").unwrap();" };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 34; end_line = 34;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let resource = Url::parse(\"https://mcp.example/mcp\").unwrap();" };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 58; end_line = 58;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let resource = Url::parse(\"https://mcp.example/mcp\").unwrap();" };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 68; end_line = 68;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let resource = Url::parse(\"https://mcp.example\").unwrap();" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 277; end_line = 280;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = client .list_resources( None, \
     Some(Duration::from_secs(5))) .await .expect_err(\"malformed \
     resource list must fail\");" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 390; end_line = 392;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = initialize_client(&client) .await \
     .expect_err(\"modern MCP discovery must not follow redirects\");" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 486; end_line = 494;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = client .call_tool( \"query_logs_sql\".to_string(), \
     Some(json!({\"query\": \"sensitive-query\"})), |_| Ok(None), \
     Some(Duration::from_secs(5)), ) .await \
     .expect_err(\"cross-origin tools/call redirect must fail\");" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 943; end_line = 945;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = initialize_client(&client) .await .expect_err(\"both \
     handshakes failed\");" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 994; end_line = 996;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = initialize_client(&client) .await \
     .expect_err(\"legacy fallback should surface the authentication \
     challenge\");" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1263; end_line = 1265;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = initialize_client(&client) .await .expect_err(\"an \
     unrelated error must not authorize protocol downgrade\");" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1548; end_line = 1548;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = initialize_client(&client).await.unwrap_err();" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1595; end_line = 1595;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = initialize_client(&client).await.unwrap_err();" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1731; end_line = 1733;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = initialize_client(&client) .await \
     .expect_err(\"modern discovery errors must not silently \
     downgrade\");" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 71; end_line = 71;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let requests = server.received_requests().await.unwrap();" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 170; end_line = 172;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = initialize(&client) .await .expect_err(\"oversized \
     discovery must be rejected\");" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 176; end_line = 179;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = client .list_tools( None, \
     Some(Duration::from_secs(5))) .await .expect_err(\"oversized \
     tools response must be rejected\");" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 277; end_line = 285;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = client .call_tool( \"echo\".to_owned(), None, |_| \
     Ok(None), Some(Duration::from_secs(10)), ) .await \
     .expect_err(\"an oversized reply must fail the pending call\");" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 350; end_line = 350;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let inputs = inputs.lock().unwrap();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 268; end_line = 268;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call(&client).await.unwrap_err();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 343; end_line = 343;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call(&client).await.unwrap_err();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 466; end_line = 466;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call(&client).await.unwrap_err();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 515; end_line = 515;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call(&client).await.unwrap_err();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 584; end_line = 587;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first_caller, first_id, mut first_reply) = \
     timeout(Duration::from_secs( 5), rx.recv()) .await? .unwrap();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 589; end_line = 592;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (second_caller, second_id, second_reply) = \
     timeout(Duration::from_secs( 5), rx.recv()) .await? .unwrap();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 595; end_line = 604;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout_error = client .call_tool_with_elicitation( \
     \"slow\".into(), None, |_| Ok(None), \
     Some(Duration::from_millis(100)), Arc::new(Box::new(|_, _| \
     panic!(\"slow call must not ask for input\"))), ) .await \
     .unwrap_err();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 580; end_line = 580;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call(&client).await.expect_err(\"must match accepted \
     handle\");" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 612; end_line = 612;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call(&client).await.expect_err(\"unnegotiated task\");" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 645; end_line = 645;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = result.expect_err(\"working task must time out\");" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 717; end_line = 717;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call(&client).await.unwrap_err();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 746; end_line = 746;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call(&client).await.unwrap_err();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 767; end_line = 767;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call(&client).await.unwrap_err();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 827; end_line = 827;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call(&client).await.unwrap_err();" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 848; end_line = 848;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call(&client).await.unwrap_err();" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 299; end_line = 306;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = exercise_stdio_server( \"legacy-tool-success\", \
     McpProtocolMode::DiscoverLocalStdio, false, false, ) .await \
     .expect_err(\"a successful tool result is not a discovery \
     error\");" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 279; end_line = 283;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = request .handle .rx .await? .expect_err(\"stalled \
     response headers must time out\");" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1215; end_line = 1217;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = initialize_client(&client) .await \
     .expect_err(\"expired token without a refresh token should fail \
     startup\");" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 247; end_line = 247;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = initialization.expect_err(\"expired credentials must \
     require reconnect\");" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 431; end_line = 431;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = result.expect_err(\"early refresh failures must \
     remain ordinary errors\");" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 220; end_line = 226;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = client .list_tools( None, \
     Some(Duration::from_secs(5)), ) .await .expect_err(\"listing \
     tools should fail\");" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 322; end_line = 322;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_error = call_echo_tool(&client, \
     \"unauthorized\").await.unwrap_err();" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 325; end_line = 327;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_error = call_echo_tool(&client, \
     \"still-unauthorized\") .await .unwrap_err();" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 386; end_line = 386;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call_echo_tool(&client, \"forbidden\").await.unwrap_err();" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 415; end_line = 415;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call_echo_tool(&client, \"forbidden\").await.unwrap_err();" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 440; end_line = 440;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = call_echo_tool(&client, \
     \"double-404\").await.unwrap_err();" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 469; end_line = 469;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_error = call_echo_tool(&client, \
     \"server-error\").await.unwrap_err();" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 472; end_line = 474;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_error = call_echo_tool(&client, \
     \"still-server-error\") .await .unwrap_err();" };
]
