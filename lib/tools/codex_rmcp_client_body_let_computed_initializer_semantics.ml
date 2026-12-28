(* Completeness deepening round 82 (2026-12-26, tools
   line): body-level remaining statement let bindings
   with a computed initializer head -- a closure, a
   top-level operator expression or a macro
   invocation -- the initializer-head shapes the
   earlier call/place/literal/struct/match/await/
   combinator partitions expressly deferred, 510
   occurrences in all (see
   codex_body_let_computed_initializer_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the rmcp-client share: 108 (rmcp-client 108)
   occurrences semantic 1:1, each occurrence a record
   of source, line, end_line, initializer_kind
   ([closure] / [operator] / [macro]), head_leaf (the
   operator symbol, the macro leaf, or [closure]),
   pattern_kind ([ident] / [mut-ident] / [tuple]) and
   statement text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  The initializer evaluates first, in full,
   and the pattern binds only after it completes: a
   closure captures without running its body,
   [&&] / [||] short-circuit closed, a comparison
   binds exactly what the operands decide, a macro
   binds exactly its written arms, and a fallible
   [?] inside any of them propagates before any name
   exists.  ococ overlap: OCaml [let] / [fun] has no
   Rust capture, [move] / [async] closure or
   macro-expansion surface to reuse; registered only,
   no replacement.  *)

open Codex_body_let_computed_initializer_semantics

let bodied_occurrences = 108

let all_occurrences : computed_initializer_let list =
  [
    { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 65;
      end_line = 65;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let is_legacy = mode.starts_with(\"legacy\") || \
      mode.ends_with(\"-legacy\");" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1033;
      end_line = 1033;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let oversized = \
      std::env::var(\"MCP_TEST_OVERSIZED_INVALID_IMAGE\") == \
      Ok(\"1\".into());" };
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 117;
      end_line = 117;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let path_only_helper = executable.file_stem() == \
      Some(std::ffi::OsStr::new(\"header helper\"));" };
    { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 90;
      end_line = 90;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let consumed = content_len + usize::from(newline.is_some());" };
    { source = "rmcp-client/src/elicitation_client_service.rs"; line = 156;
      end_line = 156;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let user_verification = matches!(&request, \
      Elicitation::UserVerification { .. });" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 295;
      end_line = 295;
      initializer_kind = "operator";
      head_leaf = "!=";
      pattern_kind = "ident";
      text = "let initialize = get_status != 401;" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 172;
      end_line = 183;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let authentication = |method: Option<_>, secret| { \
      crate::ema_auth_policy::resolve_ema_client_auth( Some(&json!([ \
      \"none\", \"client_secret_basic\", \"client_secret_post\" ])), \
      method.map(|_| secret), method, \"test issuer\", ) };" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 399;
      end_line = 399;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let resource_requested = location == \"resource response\";" };
    { source = "rmcp-client/src/ema_http_client.rs"; line = 200;
      end_line = 205;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let current_token = || { self.cached_token() .as_ref() \
      .filter(|token| Instant::now() < token.refresh_at) .map(|token| \
      token.value.clone()) };" };
    { source = "rmcp-client/src/ema_identity_tests.rs"; line = 290;
      end_line = 290;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let valid = asserted_issuer == issuer && expires_at > now;" };
    { source = "rmcp-client/src/ema_resource.rs"; line = 193;
      end_line = 201;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let loopback = |url: &Url| match url.host() { \
      Some(Host::Domain(host)) => { let host = \
      host.trim_end_matches('.'); host == \"localhost\" || \
      host.ends_with(\".localhost\") } Some(Host::Ipv4(ip)) => \
      ip.is_loopback(), Some(Host::Ipv6(ip)) => ip.is_loopback(), None \
      => false, };" };
    { source = "rmcp-client/src/ema_resource.rs"; line = 253;
      end_line = 257;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let metadata_url = |path: &str| { let mut url = \
      resource.clone(); url.set_path(path); url };" };
    { source = "rmcp-client/src/ema_resource.rs"; line = 295;
      end_line = 309;
      initializer_kind = "operator";
      head_leaf = "!=";
      pattern_kind = "ident";
      text = "let legacy = response.status() != StatusCode::UNAUTHORIZED && \
      match discovery_response_message(&response).await { \
      Some(message) => matches!( legacy_discovery_fallback_response( \
      &ClientJsonRpcMessage::Request(discover), message, \
      response.status() == StatusCode::BAD_REQUEST, ), \
      Ok(JsonRpcMessage::Error(error)) if error.error.code == \
      ErrorCode::METHOD_NOT_FOUND ), None => matches!( \
      response.status(), StatusCode::NOT_FOUND | \
      StatusCode::METHOD_NOT_ALLOWED ), };" };
    { source = "rmcp-client/src/executor_process_transport.rs"; line = 96;
      end_line = 96;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let segment_len = newline_index + 1;" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 337;
      end_line = 337;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_discovery_request = mcp_method.as_deref() == \
      Some(DiscoverRequestMethod::VALUE);" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 338;
      end_line = 341;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let is_handshake_request = matches!( mcp_method.as_deref(), \
      Some(\"initialize\" | \"notifications/initialized\") ) || \
      is_discovery_request;" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 367;
      end_line = 377;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let hook_error = |error: anyhow::Error| { if \
      mcp_method.as_deref() == Some(\"notifications/initialized\") && \
      let Some(rejection) = &self.handshake_rejection { let _ = \
      rejection.set(error.to_string()); } \
      StreamableHttpError::Client(StreamableHttpClientAdapterError::RequestHook( \
      error.to_string(), )) };" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 427;
      end_line = 427;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_event_stream_request = mcp_method.as_deref() == \
      Some(\"events/stream\");" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 428;
      end_line = 431;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let uses_modern_protocol = headers \
      .get(HEADER_MCP_PROTOCOL_VERSION) .and_then(|value| \
      value.to_str().ok()) == \
      Some(ProtocolVersion::V_2026_07_28.as_str());" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 513;
      end_line = 513;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_task_poll = mcp_method.as_deref() == Some(\"tasks/get\");" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 514;
      end_line = 514;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let task_request = is_task_poll || mcp_method.as_deref() == \
      Some(\"tasks/update\");" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 589;
      end_line = 589;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let is_reoffer = is_discovery_request && \
      handshake.modern_version_offered;" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 590;
      end_line = 600;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let remember_version_offer = |reply: &ServerJsonRpcMessage| { if \
      is_discovery_request && let JsonRpcMessage::Error(error) = reply \
      && error.error.code == ErrorCode::UNSUPPORTED_PROTOCOL_VERSION { \
      self.handshake .lock() .unwrap_or_else(PoisonError::into_inner) \
      .modern_version_offered = true; } };" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 601;
      end_line = 621;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let classify = |reply, allow_uncorrelated_http_rejection| { let \
      reply = legacy_discovery_fallback_response( &message, reply, \
      allow_uncorrelated_http_rejection, )?; \
      remember_version_offer(&reply); if is_discovery_request && let \
      JsonRpcMessage::Error(error) = &reply { if is_reoffer && \
      !is_modern_discovery_error(error.error.code) { return \
      Err(StreamableHttpError::UnexpectedServerResponse( format!( \
      \"server rejected discovery after offering a modern protocol: \
      {}\", error.error ) .into(), )); } } Ok(reply) };" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 629;
      end_line = 629;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let transient = matches!(status, 408 | 429 | 500 | 502 | 503 | \
      504);" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 657;
      end_line = 658;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let sessionless_discovery = is_discovery_request && \
      !headers.contains_key(HEADER_SESSION_ID);" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 659;
      end_line = 659;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let initial_discovery = sessionless_discovery && !is_reoffer;" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 660;
      end_line = 660;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let discovery_bad_request = sessionless_discovery && status == \
      400;" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 662;
      end_line = 668;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let preview = || { if task_request { \"MCP task request \
      failed\".to_string() } else { \
      body_preview(String::from_utf8_lossy(&body).into_owned()) } };" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 669;
      end_line = 681;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let http_error = || { let auth = challenge .as_deref() \
      .filter(|_| discovery_bad_request) .map(|value| format!(\" \
      (WWW-Authenticate: {})\", body_preview(value))) \
      .unwrap_or_default(); \
      StreamableHttpError::Client(StreamableHttpClientAdapterError::HttpStatus \
      { status, body: format!(\"{}{auth}\", preview()), retryable: \
      false, retry_after: None, }) };" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 682;
      end_line = 701;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let retry = || { if is_discovery_request && let \
      HttpRejection::RpcError(error) = classify_http_rejection(status, \
      &body) && let Ok(reply) = legacy_discovery_fallback_response( \
      &message, JsonRpcMessage::Error(error), false, ) { \
      remember_version_offer(&reply); } \
      StreamableHttpError::Client(StreamableHttpClientAdapterError::HttpStatus \
      { status, body: preview(), retryable: true, retry_after, }) };" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 706;
      end_line = 707;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let can_retry = is_handshake_request || is_task_poll || \
      mcp_method.as_deref() == Some(\"tools/list\");" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 708;
      end_line = 708;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let final_server_error = initial_discovery && \
      handshake.final_attempt && status >= 500;" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 891;
      end_line = 892;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let handshake = matches!(method, Some(\"initialize\" | \
      \"notifications/initialized\")) || method == \
      Some(DiscoverRequestMethod::VALUE);" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 1212;
      end_line = 1221;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let looks_like_rpc = |value: &serde_json::Value| { \
      value.get(\"jsonrpc\").is_some() || \
      value.get(\"result\").is_some() || \
      value.get(\"method\").is_some() || \
      value.pointer(\"/error/code\").is_some_and(|code| { \
      code.is_number() && (value.get(\"id\").is_some() || \
      code.as_u64() != Some(u64::from(status))) }) };" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 665;
      end_line = 665;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (result, served) = tokio::join!(poll, \
      timeout(Duration::from_secs( 5), peer));" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 704;
      end_line = 715;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let post = |uri: Arc<str>| { adapter.post_message( uri, \
      serde_json::from_value( json!({\"jsonrpc\": \"2.0\", \"id\": 7, \
      \"method\": \"server/discover\", \"params\": {}}), ) \
      .expect(\"discovery request\"), None, None, Default::default(), \
      ) };" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 815;
      end_line = 823;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let post = |path: &str, message| { adapter.post_message( \
      format!(\"{}{path}\", server.uri()).into(), message, \
      Some(\"same-session\".into()), None, Default::default(), ) };" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 829;
      end_line = 839;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (request, rejected, json, sse) = tokio::join!( post( \
      \"/reject\", serde_json::from_value(json!({ \"jsonrpc\": \
      \"2.0\", \"id\": 7, \"method\": \"ping\", }))? ), \
      post(\"/reject\", reply.clone()), post(\"/json\", \
      reply.clone()), post(\"/sse\", reply.clone()), );" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1684;
      end_line = 1684;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = tokio::time::Instant::now() + budget;" };
    { source = "rmcp-client/src/http_client_redirect.rs"; line = 131;
      end_line = 135;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let drop_body = matches!( status, \
      Some(StatusCode::MOVED_PERMANENTLY | StatusCode::FOUND) ) && \
      params.method.eq_ignore_ascii_case(\"POST\") || status == \
      Some(StatusCode::SEE_OTHER);" };
    { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 59;
      end_line = 59;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let redirect = requests.is_empty() || self.loop_redirects;" };
    { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 211;
      end_line = 211;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let body_preserved = redirected_method == \"POST\";" };
    { source = "rmcp-client/src/http_headers.rs"; line = 274;
      end_line = 279;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let differs = |left: &HeaderMap, right: &HeaderMap| { \
      left.iter().any(|(name, value)| { (!explicit_authorization || \
      name != http::header::AUTHORIZATION) && right.get(name) != \
      Some(value) }) };" };
    { source = "rmcp-client/src/http_headers.rs"; line = 293;
      end_line = 294;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let mcp_redirect_was_stopped = params.redirect_policy == \
      HttpRedirectPolicy::Stop && \
      !params.request_id.starts_with(\"oauth-request-\");" };
    { source = "rmcp-client/src/http_headers.rs"; line = 307;
      end_line = 314;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let needs_redirect_check = |params: &HttpRequestParams| { \
      mcp_redirect_was_stopped && \
      Url::parse(&params.url).is_ok_and(|url| url.scheme() == \
      \"http\") && params .headers .iter() .any(|header| \
      header.name.eq_ignore_ascii_case(\"proxy-authorization\")) };" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 303;
      end_line = 312;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let request = |session: &str| HttpRequestParams { method: \
      \"POST\".to_string(), url: url.clone(), headers: Vec::new(), \
      body: None, timeout_ms: Some(5_000), redirect_policy: \
      HttpRedirectPolicy::Follow, request_id: session.to_string(), \
      stream_response: true, };" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 328;
      end_line = 331;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (left, right) = tokio::join!( \
      client.http_request_stream(request(\"session-a\")), \
      client.http_request_stream(request(\"session-b\")) );" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 412;
      end_line = 432;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let request = |request_id: &str| HttpRequestParams { method: \
      \"POST\".to_string(), url: url.clone(), headers: vec![ \
      HttpHeader { name: \"X-Helper-Only\".to_string(), value: \
      \"configured\".to_string(), value_env_var: None, }, HttpHeader { \
      name: \"mcp-session-id\".to_string(), value: \
      \"existing-session\".to_string(), value_env_var: None, }, ], \
      body: Some(b\"original request body\".to_vec().into()), \
      timeout_ms: Some(5_000), redirect_policy: \
      HttpRedirectPolicy::Follow, request_id: request_id.to_string(), \
      stream_response: true, };" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 434;
      end_line = 437;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (left, right) = tokio::join!( \
      client.http_request(request(\"left\")), \
      client.http_request_stream(request(\"right\")), );" };
    { source = "rmcp-client/src/local_stdio_transport.rs"; line = 90;
      end_line = 90;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let matches_id = |sent: &RequestId| id.is_some_and(|id| \
      matches_response_id(sent, id));" };
    { source = "rmcp-client/src/oauth.rs"; line = 993;
      end_line = 993;
      initializer_kind = "operator";
      head_leaf = "!=";
      pattern_kind = "ident";
      text = "let scopes_changed = credentials.scopes() != previous_scopes;" };
    { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 70;
      end_line = 72;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let invalid_identity = || { \
      ema_reauthentication_required(\"stored enterprise IdP identity \
      is invalid; sign in again\") };" };
    { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 238;
      end_line = 241;
      initializer_kind = "macro";
      head_leaf = "anyhow";
      pattern_kind = "ident";
      text = "let error = anyhow::anyhow!( \"timed out after \
      {refresh_request_timeout:?} refreshing OAuth tokens for server \
      {}\", self.inner.server_name );" };
    { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 492;
      end_line = 501;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "mut-ident";
      text = "let mut load = |store: ResolvedOAuthCredentialStore| { let \
      result = store.try_load(keyring_store, server_name, url); \
      observation.record_load_attempt(telemetry::store(store), \
      &result); if matches!(store.backend, Backend::Keyring(_)) && let \
      Err(error) = &result { telemetry::record_secure_error(&mut \
      observation, error.as_ref()); } result.map(|tokens| \
      tokens.map(|tokens| ResolvedOAuthTokens { tokens, store })) };" };
    { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 251;
      end_line = 251;
      initializer_kind = "operator";
      head_leaf = "*";
      pattern_kind = "ident";
      text = "let future_deadline = (future_received_at + 120) * 1000;" };
    { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 340;
      end_line = 347;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let reload = |store_mode, keyring_backend_kind| { \
      snapshot.reload( &tokens.server_name, &tokens.url, store_mode, \
      keyring_backend_kind, ) };" };
    { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 348;
      end_line = 356;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let probe = |store_mode, keyring_backend_kind| { \
      StoredOAuthCredentialSnapshot::for_runtime_refresh( None, \
      &tokens.server_name, &tokens.url, store_mode, \
      keyring_backend_kind, ) };" };
    { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 357;
      end_line = 365;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let refresh = |url| { \
      StoredOAuthCredentialSnapshot::for_runtime_refresh( \
      Some(&snapshot), &tokens.server_name, url, file, direct, ) };" };
    { source = "rmcp-client/src/oauth_callback.rs"; line = 132;
      end_line = 135;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let has_expected_callback_id = Url::parse(redirect_uri)? \
      .path_segments() .and_then(|mut segments| segments.next_back()) \
      == Some(callback_id);" };
    { source = "rmcp-client/src/oauth_client_registration.rs"; line = 62;
      end_line = 62;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let uses_shared_callback = callback_mode == \
      McpOAuthCallbackMode::IssuerBound;" };
    { source = "rmcp-client/src/oauth_client_registration.rs"; line = 74;
      end_line = 84;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let native_redirect_supported = parsed_redirect_uri.scheme() == \
      \"http\" && matches!( parsed_redirect_uri.host_str(), \
      Some(\"127.0.0.1\" | \"localhost\") ) && \
      parsed_redirect_uri.port().is_some_and(|port| port > 0) && \
      parsed_redirect_uri.path() == expected_callback_path && \
      parsed_redirect_uri.query().is_none() && \
      parsed_redirect_uri.fragment().is_none() && \
      parsed_redirect_uri.username().is_empty() && \
      parsed_redirect_uri.password().is_none();" };
    { source = "rmcp-client/src/oauth_http_client.rs"; line = 236;
      end_line = 236;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_resource_origin = request_url.origin() == \
      self.resource_origin;" };
    { source = "rmcp-client/src/oauth_http_client.rs"; line = 237;
      end_line = 239;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_discovery = parts.method == Method::GET && \
      parts.headers.contains_key(HEADER_MCP_PROTOCOL_VERSION) && \
      is_resource_origin;" };
    { source = "rmcp-client/src/oauth_http_client.rs"; line = 248;
      end_line = 251;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let has_resource_only_headers = is_resource_origin && \
      headers.iter().any(|(name, value)| { name != USER_AGENT || value \
      != HeaderValue::from_static(MCP_USER_AGENT) });" };
    { source = "rmcp-client/src/oauth_http_client.rs"; line = 264;
      end_line = 265;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let follow_same_origin_redirects = has_resource_only_headers && \
      redirect_policy == HttpRedirectPolicy::Follow;" };
    { source = "rmcp-client/src/oauth_http_client.rs"; line = 468;
      end_line = 473;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let refresh = request.request.method() == Method::POST && \
      request .request .body() .split(|b| *b == b'&') .any(|field| \
      field == b\"grant_type=refresh_token\");" };
    { source = "rmcp-client/src/parent_socket_windows.rs"; line = 158;
      end_line = 158;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = tokio::time::Instant::now() + \
      Duration::from_secs(1);" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 666;
      end_line = 666;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let is_enterprise_idp = matches!(purpose, \
      OAuthLoginPurpose::EnterpriseIdp);" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 696;
      end_line = 701;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let has_configured_headers = http_headers .as_ref() \
      .is_some_and(|headers| !headers.is_empty()) || env_http_headers \
      .as_ref() .is_some_and(|headers| !headers.is_empty());" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 732;
      end_line = 739;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let use_legacy_fallback = !is_enterprise_idp && \
      registered_callback_mode == \
      Some(McpOAuthCallbackMode::CallbackSpecific) && \
      configured_callback.as_ref().is_some_and(|callback_url| { \
      callback_url .path_segments() .and_then(|mut segments| \
      segments.next_back()) != Some(callback_id.as_str()) });" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 757;
      end_line = 757;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let bind_deadline = tokio::time::Instant::now() + \
      Duration::from_secs( 1);" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1019;
      end_line = 1019;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let strict_enterprise_idp = matches!(purpose, \
      OAuthLoginPurpose::EnterpriseIdp);" };
    { source = "rmcp-client/src/request_cancellation.rs"; line = 58;
      end_line = 62;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let handle = tokio::select! { biased; () = \
      cancellation.cancelled() => return Err(ServiceError::Cancelled { \
      reason: None }), result = peer.send_request_with_option(request, \
      options) => result?, };" };
    { source = "rmcp-client/src/request_input.rs"; line = 186;
      end_line = 188;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let native_verification = matches!(&request, \
      ServerRequest::CustomRequest(request) if \
      request.params.as_ref().and_then(|params| params.get(\"mode\")) \
      .and_then(Value::as_str) == \
      Some(crate::user_verification::MODE));" };
    { source = "rmcp-client/src/request_input.rs"; line = 190;
      end_line = 191;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let contains_proof = native_verification && \
      result.get(\"action\").and_then(Value::as_str) == \
      Some(\"accept\");" };
    { source = "rmcp-client/src/request_input.rs"; line = 194;
      end_line = 198;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let responses = tokio::select! { biased; () = \
      wait_for_close(service) => return \
      Err(ServiceError::TransportClosed), responses = responses => \
      responses?, };" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 976;
      end_line = 980;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let optional = first_page && service .peer() .peer_info() \
      .is_some_and(|info| info.capabilities.tools.is_none());" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1102;
      end_line = 1106;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let optional = first_page && service .peer() .peer_info() \
      .is_some_and(|info| info.capabilities.resources.is_none());" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1147;
      end_line = 1151;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let optional = first_page && service .peer() .peer_info() \
      .is_some_and(|info| info.capabilities.resources.is_none());" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1205;
      end_line = 1208;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let modern_session = requested_modern && \
      service.peer().peer_info().is_some_and(|info| { \
      info.protocol_version == ProtocolVersion::V_2026_07_28 });" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1329;
      end_line = 1346;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let authentication_required_result = |error| { if \
      !is_authentication_required_error(&error) { return Err(error); } \
      let mut result = CallToolResult::error(vec![ContentBlock::text( \
      \"MCP authentication required. Reconnect to continue using this \
      server.\", )]); result.meta = Some( \
      serde_json::Map::from_iter([( \
      \"mcp/www_authenticate\".to_string(), Value::String(\"Bearer \
      error=\\\"invalid_token\\\"\".to_string()), )]) .into(), ); \
      Ok(result) };" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1415;
      end_line = 1418;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let modern_session = requested_modern && \
      service.peer().peer_info().is_some_and(|info| { \
      info.protocol_version == ProtocolVersion::V_2026_07_28 });" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1803;
      end_line = 1811;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let has_configured_headers = matches!( bearer_token, \
      Some(StreamableHttpBearerToken::ProvidedByHttpClient) ) || \
      http_headers .as_ref() .is_some_and(|headers| \
      !headers.is_empty()) || env_http_headers .as_ref() \
      .is_some_and(|headers| !headers.is_empty());" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1836;
      end_line = 1873;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let load = move || -> Result<Option<ResolvedOAuthTokens>> { if \
      let Some(store) = pinned_credential_store.get().copied() { \
      return store .load(&DefaultKeyringStore, &oauth_server_name, \
      &oauth_url) .map(|tokens| { tokens.map(|tokens| \
      ResolvedOAuthTokens { tokens, store }) }); } match \
      resolve_oauth_tokens_from_store_policy( &DefaultKeyringStore, \
      &oauth_server_name, &oauth_url, oauth_store_mode, \
      oauth_keyring_backend_kind, ) { Ok(tokens) => { if let \
      Some(resolved) = tokens.as_ref() { \
      pinned_credential_store.set(resolved.store).map_err(|_| { \
      anyhow!( \"OAuth credential store pinned concurrently for MCP \
      server `{oauth_server_name}`\" ) })?; } Ok(tokens) } Err(err) => \
      { warn!( \"failed to read tokens for server \
      `{oauth_server_name}`: {err}\" ); Ok(None) } } };" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1983;
      end_line = 1994;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let client_service = || { let send_elicitation = \
      Arc::clone(&initialize_context.send_elicitation); let mut info = \
      initialize_context.client_info.clone(); if self.protocol_mode == \
      McpProtocolMode::DiscoverLocalStdio { info.protocol_version = \
      McpProtocolMode::Legacy.preferred_protocol_version(); } \
      ElicitationClientService::new( info, Box::new(move |id, request| \
      send_elicitation(id, request)), \
      self.elicitation_pause_state.clone(), ) };" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1997;
      end_line = 2007;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let connect_stdio = |transport: StdioServerTransport, lifecycle| \
      { client_service() .serve_with_lifecycle( \
      track_tool_list_changes( OrderedByteTransport::new(transport), \
      Arc::clone(&self.tool_list_revision), ), lifecycle, ) .boxed() \
      };" };
    { source = "rmcp-client/src/session_expiry_transport.rs"; line = 52;
      end_line = 55;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let response = matches!( &message, JsonRpcMessage::Response(_) | \
      JsonRpcMessage::Error(_) );" };
    { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 484;
      end_line = 495;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let build_command = || { let mut command = \
      Command::new(&resolved_program); \
      command.current_dir(&cwd).envs(&envs).args(&args); \
      command.process_mode(ProcessMode::NewGroup); #[cfg(unix)] \
      command.descriptor_policy(DescriptorPolicy::Explicit); command \
      };" };
    { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 552;
      end_line = 555;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let wait_for_cleanup = process_id.is_some() && (cfg!(unix) || \
      protocol_mode == McpProtocolMode::DiscoverLocalStdio || \
      replacement_slot.is_some());" };
    { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 99;
      end_line = 109;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let transport_error = || { DynamicTransportError::from_parts( \
      \"streamable_http\", TypeId::of::<()>(), Box::new( \
      StreamableHttpError::<StreamableHttpClientAdapterError>::AuthRequired( \
      AuthRequiredError::new(\"Bearer \
      error=\\\"invalid_token\\\"\".to_string()), ), ), ) };" };
    { source = "rmcp-client/src/tool_input_tests.rs"; line = 67;
      end_line = 70;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let request = tokio::select! { result = &mut call => \
      panic!(\"tool completed before input: {result:?}\"), request = \
      timeout(Duration::from_secs( 5), server.receive()) => request?, \
      };" };
    { source = "rmcp-client/src/tool_input_tests.rs"; line = 90;
      end_line = 93;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let reply = tokio::select! { result = &mut call => panic!(\"tool \
      completed before prompting: {result:?}\"), reply = \
      timeout(Duration::from_secs( 5), route_rx.recv()) => \
      reply?.unwrap(), };" };
    { source = "rmcp-client/src/trace_context.rs"; line = 135;
      end_line = 135;
      initializer_kind = "macro";
      head_leaf = "info_span";
      pattern_kind = "ident";
      text = "let span = tracing::info_span!(\"mcp.http.request\", mcp.method \
      = method);" };
    { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 88;
      end_line = 91;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let request = tokio::select! { result = &mut initialize => \
      panic!(\"client initialized before handshake: {result:?}\"), \
      request = timeout(Duration::from_secs(5), server.receive()) => \
      request?, };" };
    { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 144;
      end_line = 147;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let request = tokio::select! { result = &mut next => \
      panic!(\"tool completed before response: {result:?}\"), request \
      = timeout(Duration::from_secs(5), server.receive()) => request?, \
      };" };
    { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 174;
      end_line = 197;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (initialized, discovery) = tokio::join!( client.initialize( \
      ClientConfig::default(), Some(Duration::from_secs(5)), \
      Box::new(|_, _| panic!(\"unexpected startup elicitation\")), ), \
      async { let Some(ClientJsonRpcMessage::Request(request)) = \
      server.receive().await else { anyhow::bail!(\"expected \
      discovery\"); }; assert!(matches!(request.request, \
      ClientRequest::DiscoverRequest(_))); let result = \
      DiscoverResult::from_server_info( \
      vec![ProtocolVersion::V_2026_07_28], \
      InitializeResult::default(), ); server \
      .send(ServerJsonRpcMessage::response( \
      ServerResult::DiscoverResult(result), request.id, )) .await?; \
      anyhow::Ok(()) }, );" };
    { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 215;
      end_line = 218;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let request = tokio::select! { result = &mut pending => \
      panic!(\"request completed before a response: {result:?}\"), \
      message = timeout(Duration::from_secs(5), server.receive()) => \
      message?, };" };
    { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1277;
      end_line = 1281;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let rejection = |id: Value, code: i64, message: &str| { \
      ResponseTemplate::new(400).set_body_json(json!({ \"jsonrpc\": \
      \"2.0\", \"id\": id, \"error\": {\"code\": code, \"message\": \
      message} })) };" };
    { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 103;
      end_line = 103;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let initial = observed_handshakes.fetch_add(1, Ordering::SeqCst) \
      == 0;" };
    { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 563;
      end_line = 582;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let launch = |caller| { let client = Arc::clone(&client); let tx \
      = tx.clone(); tokio::spawn(async move { let sender: \
      SendElicitation = Box::new(move |id, _| { let (reply_tx, \
      reply_rx) = oneshot::channel(); tx.send((caller, id, \
      reply_tx)).unwrap(); Box::pin(async move { Ok(reply_rx.await?) \
      }) }); client .call_tool_with_elicitation( \
      \"verified_operation\".into(), None, |_| Ok(None), \
      Some(Duration::from_secs(5)), Arc::new(sender), ) .await }) };" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 351;
      end_line = 354;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let same_origin_gateway = matches!( scenario, \
      OAuthStartupScenario::SameOriginGatewayHeadersHelper );" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 562;
      end_line = 566;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let with_headers_helper = matches!( scenario, \
      OAuthStartupScenario::GatewayHeadersHelper | \
      OAuthStartupScenario::SameOriginGatewayHeadersHelper );" };
    { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 105;
      end_line = 105;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let revoked = scenario == \"revoked\";" };
    { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 106;
      end_line = 106;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let task = scenario == \"task\";" };
    { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 131;
      end_line = 131;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let poll = body[\"method\"] == \"tasks/get\";" };
    { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 381;
      end_line = 381;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = Instant::now() + Duration::from_secs(10);" };
    { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 405;
      end_line = 405;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = Instant::now() + timeout;" };
  ]
