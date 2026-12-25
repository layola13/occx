(* Completeness deepening round 42 (2026-12-25, tools
   line): body-level let conditional/block bindings
   [let <pattern> = if <condition> { .. } else
   { .. };] and [let <pattern> = { .. };]
   (514 occurrences over 17 of the 18 owning crates;
   see codex_body_let_conditional_semantics for the
   census definition, the 64,250 primary-lens total
   and the shared semantic core).  This module bodies
   the rmcp-client share: 134 occurrences
   (test-file 68; rmcp-client 134) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   (right-hand side head: [if]/[block]), pattern_kind
   ([ident]/[ident-mut]/[ident-typed]/[tuple]/
   [struct]), context (what immediately precedes the
   binding), terminator (what follows the conditional/
   block: [semicolon]/[method-chain]/[try-semicolon])
   and binding text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  ococ overlap: none (OCaml [let .. = if ..
   then .. else ..] has no branch braces, its block
   form is [begin .. end], and it has no [if let]
   condition); registered only, no replacement. *)

open Codex_body_let_conditional_semantics

let bodied_occurrences = 134

let all_occurrences : let_conditional list = [

  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 93; end_line = 97;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = if mode == \"legacy-init-first\" && !initialized \
      { \"initialize\" } else { method };" };
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 265; end_line = 269;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let description = if oversized { \
      \"x\".repeat(MAX_MESSAGE_BYTES + 1) } else { \"echo a \
      value\".to_owned() };" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 991; end_line = 1000;
    kind = "if"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (mime_type, valid_data_b64) = if let Some(data_url) = \
      &args.data_url { parse_data_url(data_url).ok_or_else(|| { \
      McpError::invalid_params( format!(\"invalid data_url for \
      image_scenario tool: {data_url}\"), None, ) })? } else { \
      (\"image/png\".to_string(), SMALL_PNG_BASE64.to_string()) };" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1110; end_line = 1135;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let barrier = { let mut map = \
      sync_barrier_map().lock().await; match \
      map.entry(barrier_id.clone()) { Entry::Occupied(entry) => { \
      let state = entry.get(); if state.participants != \
      args.participants { let existing = state.participants; return \
      Err(McpError::invalid_params( format!( \"barrier {barrier_id} \
      already registered with {existing} participants\" ), None, \
      )); } state.barrier.clone() } Entry::Vacant(entry) => { let \
      barrier = Arc::new(Barrier::new(args.participants)); \
      entry.insert(SyncBarrierState { barrier: barrier.clone(), \
      participants: args.participants, }); barrier } } };" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 124; end_line = 128;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let invocations = if path_only_helper { \
      Some(executable.with_file_name(\"helper-invocations\")) } \
      else { args.next().map(std::path::PathBuf::from) };" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 138; end_line = 143;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let header = if args.next().as_deref() == \
      Some(std::ffi::OsStr::new(\"--authorization\")) { \
      \"Authorization\" } else { \"Proxy-Authorization\" };" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 251; end_line = 256;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let router = if let Ok(token) = \
      std::env::var(\"MCP_EXPECT_BEARER\") { let expected = \
      Arc::new(format!(\"Bearer {token}\")); \
      router.layer(middleware::from_fn_with_state(expected, \
      require_bearer)) } else { router };" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 257; end_line = 265;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let router = if let Ok(token) = \
      std::env::var(\"MCP_EXPECT_GATEWAY_BEARER\") { let expected = \
      Arc::new(format!(\"Bearer {token}\")); \
      router.layer(middleware::from_fn_with_state( expected, \
      require_gateway_bearer, )) } else { router };" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 524; end_line = 535;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let armed_failure = if request.remaining == 0 { None } else { \
      Some(ArmedFailure { target, status, remaining: \
      request.remaining, www_authenticate_headers, content_type, \
      body: request.body, }) };" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 158; end_line = 182;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let _pending = { let mut cancellations = self \
      .pending_verifications .lock() \
      .unwrap_or_else(PoisonError::into_inner); if \
      cancellations.saturated || cancellations.early.remove(&id) { \
      return Ok(ElicitationResponse { action: \
      ElicitationAction::Cancel, content: None, meta: \
      user_verification.then(|| { if cancellations.saturated { \
      crate::UserVerificationReason::ApprovalUnavailable } else { \
      crate::UserVerificationReason::Interrupted } .into_meta() }), \
      }); } cancellations.pending.insert(id.clone(), cancel_tx); \
      PendingVerification { request_id: id.clone(), cancellations: \
      Arc::clone(&self.pending_verifications), } };" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 163; end_line = 167;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let suffix = if path.is_empty() { String::new() } else { \
      format!(\"/{path}\") };" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 99; end_line = 103;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let advertised_resource = if resource_matches { \
      resource.clone() } else { resource.replace(\"one\", \"two\") \
      };" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 299; end_line = 313;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let rejection = if code == -1 { ResponseTemplate::new(status) \
      } else { let body = json!({ \"jsonrpc\": \"2.0\", \"id\": id, \
      \"error\": {\"code\": code, \"message\": message}, }); if sse \
      { ResponseTemplate::new(status).set_body_raw( format!(\": \
      keepalive\\n\\nevent: message\\ndata: {body}\\n\\n\"), \
      \"text/event-stream\", ) } else { \
      ResponseTemplate::new(status).set_body_json(body) } };" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 325; end_line = 334;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let scopes = if let Some(scope) = grant { \
      assertion[\"scope\"] = json!(scope); requested.as_slice() } \
      else { assertion .as_object_mut() .expect(\"ID-JAG claims\") \
      .remove(\"scope\"); &[] };" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 501; end_line = 507;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let response = if code == \"malformed\" { \
      ResponseTemplate::new(200).set_body_json(json!({\"expires_in\": \
      SENTINEL})) } else { \
      ResponseTemplate::new(400).set_body_json(json!({ \
      \"error\":code,\"error_description\":SENTINEL, })) };" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 542; end_line = 546;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let stage = if endpoint == \"/idp/token\" { \
      \"IdentityProvider\" } else { \"ResourceAuthorizationServer\" \
      };" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 206; end_line = 234;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let value = if let Some(value) = current_token() { value } \
      else { let _renewal = \
      self.renewal.acquire().await.map_err(|_| { \
      ExecServerError::HttpRequest(\"enterprise token renewal gate \
      closed\".to_string()) })?; if let Some(value) = \
      current_token() { value } else { let renewed = \
      self.source.access_token().await.map_err(|error| { if let \
      Err(refusal) = self.authority.check_new_request() { return \
      refusal; } if is_authentication_required_error(&error) { \
      self.authority.revoke(); } auth_error(error) })?; let token = \
      CachedToken::new(renewed); if Instant::now() >= \
      token.refresh_at { return Err(ExecServerError::HttpRequest( \
      \"enterprise MCP bearer expired during credential \
      validation\".to_string(), )); } let value = \
      token.value.clone(); *self.cached_token() = Some(token); \
      value } };" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 329; end_line = 339;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let result = if streaming { client \
      .http_request_stream(params.clone()) .await .map(|response| \
      response.0.status) } else { client \
      .http_request(params.clone()) .await .map(|response| \
      response.status) };" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 419; end_line = 431;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let request = { let client = Arc::clone(&client); \
      tokio::spawn(async move { if streaming { client \
      .http_request_stream(params) .await .map(|(response, _)| \
      response) } else { client.http_request(params).await } }) };" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 269; end_line = 350;
    kind = "if"; pattern_kind = "ident-mut"; context = "block-head";
    terminator = "semicolon";
    text = "let mut response = if url == server { let mut discover = \
      DiscoverRequest::new(DiscoverRequestParams {}); discover \
      .extensions .insert(RequestMetaObject::with_client_context( \
      ProtocolVersion::V_2026_07_28, Implementation::new(\"codex\", \
      env!(\"CARGO_PKG_VERSION\")), ClientCapabilities::builder() \
      .enable_extensions_with( [( \
      ENTERPRISE_MANAGED_AUTHORIZATION_EXTENSION_ID.to_string(), \
      Default::default(), )] .into(), ) .build(), )); let discover \
      = JsonRpcRequest::new( \
      RequestId::String(\"ema-auth-discover\".into()), \
      discover.into(), ); let mut response = client .post(&server, \
      &discover, ProtocolVersion::V_2026_07_28) .await?; let legacy \
      = response.status() != StatusCode::UNAUTHORIZED && match \
      discovery_response_message(&response).await { Some(message) \
      => matches!( legacy_discovery_fallback_response( \
      &ClientJsonRpcMessage::Request(discover), message, \
      response.status() == StatusCode::BAD_REQUEST, ), \
      Ok(JsonRpcMessage::Error(error)) if error.error.code == \
      ErrorCode::METHOD_NOT_FOUND ), None => matches!( \
      response.status(), StatusCode::NOT_FOUND | \
      StatusCode::METHOD_NOT_ALLOWED ), }; if legacy { response = \
      client .execute( oauth2::http::Request::builder() \
      .uri(server.as_str()) .header(ACCEPT, \"text/event-stream\") \
      .body(Vec::new())?, ) .await?; if matches!( \
      response.status(), StatusCode::BAD_REQUEST | \
      StatusCode::NOT_FOUND | StatusCode::METHOD_NOT_ALLOWED | \
      StatusCode::NOT_ACCEPTABLE ) { response = client .post( \
      &server, &JsonRpcRequest::new( \
      RequestId::String(\"ema-auth-initialize\".into()), \
      InitializeRequest::new( InitializeRequestParams::new( \
      ClientCapabilities::default(), Implementation::new(\"codex\", \
      env!(\"CARGO_PKG_VERSION\")), ) \
      .with_protocol_version(ProtocolVersion::V_2025_06_18), ) \
      .into(), ), ProtocolVersion::V_2025_06_18, ) .await?; } } \
      response } else { client.get(url).await? };" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 238; end_line = 249;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let observed_generation = { let guard = \
      EnterpriseOAuthCredentialGuard::acquire( \
      request.credential_name, request.issuer, \
      request.keyring_backend_kind, ) .await?; guard \
      .generation_file .current() .map_err(|_| anyhow!(\"failed to \
      read enterprise login generation\"))? };" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 335; end_line = 347;
    kind = "if"; pattern_kind = "tuple"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let (ip, registered_port) = if let Some(callback_url) = \
      callback_url { validate_ema_oauth_endpoint(callback_url, \
      \"enterprise IdP callback URL\")?; let callback = \
      Url::parse(callback_url)?; let ip = match (callback.scheme(), \
      callback.host()) { (\"http\", \
      Some(Host::Domain(\"localhost\"))) => \
      Ipv4Addr::LOCALHOST.into(), (\"http\", Some(Host::Ipv4(ip))) \
      if ip.is_loopback() => ip.into(), (\"http\", \
      Some(Host::Ipv6(ip))) if ip.is_loopback() => ip.into(), _ => \
      bail!(\"enterprise IdP callback URL must use an HTTP loopback \
      address\"), }; (ip, callback.port()) } else { \
      (Ipv4Addr::LOCALHOST.into(), None) };" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 176; end_line = 183;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let response = if token_success { \
      ResponseTemplate::new(200).set_body_json(json!({ \
      \"access_token\": SECRET, \"refresh_token\": SECRET, \
      \"id_token\": SECRET, \"token_type\": \"Bearer\", })) } else \
      { ResponseTemplate::new(400) .set_body_json(json!({\"error\": \
      \"invalid_grant\", \"error_description\": SECRET})) };" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 66; end_line = 70;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let first_write = { let mut writes = \
      self.writes.lock().expect(\"writes lock\"); \
      writes.push(chunk); writes.len() == 1 };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 344; end_line = 353;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handshake = if is_handshake_request { let mut state = \
      self .handshake .lock() \
      .unwrap_or_else(PoisonError::into_inner); \
      state.last_error_status = None; *state } else { \
      HttpHandshake::default() };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 380; end_line = 389;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prepared = if let JsonRpcMessage::Request(request) = \
      &message && let Some(edits) = \
      rmcp::model::GetExtensions::extensions(&request.request) \
      .get::<Arc<crate::McpRequestEdits>>() { \
      Some(Arc::clone(edits)) } else if let Some(hook) = \
      &self.request_hook { hook.prepare_message(&mut \
      body).await.map_err(hook_error)? } else { None };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 432; end_line = 436;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let maximum_response_bytes = if is_event_stream_request { \
      Some(MAX_EVENT_NOTIFICATION_BYTES) } else { \
      (is_discovery_request || \
      uses_modern_protocol).then_some(MAX_MCP_STDIO_LINE_BYTES) };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 437; end_line = 441;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let redirect_policy = if is_discovery_request { \
      HttpRedirectPolicy::Stop } else { \
      self.redirect_policy(&headers) };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 442; end_line = 447;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handshake_trace = if is_discovery_request || \
      mcp_method.as_deref() == Some(\"initialize\") { \
      self.handshake_trace.as_ref() } else { None };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 455; end_line = 468;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let timeout_ms = if let Some(deadline) = handshake.deadline { \
      let remaining = \
      deadline.saturating_duration_since(Instant::now()); let \
      millis = if self.initialize_cancellation.is_some() { if \
      remaining.is_zero() { return \
      Err(StreamableHttpError::TransportChannelClosed); } \
      remaining.as_nanos().div_ceil( 1_000_000) } else { \
      remaining.as_millis().max(1) }; \
      Some(u64::try_from(millis).unwrap_or(u64::MAX)) } else { None \
      };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 457; end_line = 464;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let millis = if self.initialize_cancellation.is_some() { if \
      remaining.is_zero() { return \
      Err(StreamableHttpError::TransportChannelClosed); } \
      remaining.as_nanos().div_ceil( 1_000_000) } else { \
      remaining.as_millis().max(1) };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 483; end_line = 493;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let response = if is_event_stream_request { \
      tokio::time::timeout(EVENT_STREAM_RESPONSE_TIMEOUT, request) \
      .await .map_err(|_| { \
      StreamableHttpError::UnexpectedServerResponse( \"timed out \
      waiting for MCP event stream response headers\".into(), ) })? \
      } else { request.await };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 504; end_line = 508;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let error = if is_handshake_request { \
      StreamableHttpClientAdapterError::HandshakeHttpRequest(error) \
      } else { StreamableHttpClientAdapterError::HttpRequest(error) \
      };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 899; end_line = 909;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let result = if handshake { tokio::select! { biased; _ = \
      initialize_cancellation.cancelled() => { \
      Err(StreamableHttpError::TransportChannelClosed) } result = \
      post => result, } } else { post.await };" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1050; end_line = 1050;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let result = if n == 1 && matches!(config.handshake, \
      RecoveryHandshake::StalledInitializeSse | \
      RecoveryHandshake::HealthyInitializeSse) { \
      result.set_body_raw(format!(\"event: message\\ndata: \
      {body}\\n\\n\"), \"text/event-stream\") } else { \
      result.set_body_json(body) };" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1187; end_line = 1191;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let parent_timeout = if config.saturated_queue { \
      Duration::from_secs(20) } else { Duration::from_secs(5) };" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 70; end_line = 75;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let result = if params.stream_response { let (response, \
      stream) = \
      self.inner.http_request_stream(params.clone()).await?; \
      RedirectResponse::Streaming(response, stream) } else { \
      RedirectResponse::Buffered(self.inner.http_request(params.clone()).await?) \
      };" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 201; end_line = 205;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let status = if method == \"DELETE\" { \
      client.http_request(params).await?.status } else { \
      client.http_request_stream(params).await?.0.status };" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 256; end_line = 265;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let inner = if helper_enabled { with_http_headers_helper( \
      inner, url, \
      &codex_config::McpHttpHeadersHelper::new(PROXY_HEADERS_HELPER), \
      directory.path().to_path_buf(), )? } else { inner };" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 370; end_line = 380;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let error = if method == \"DELETE\" { client \
      .http_request(params) .await .expect_err(\"cross-origin \
      DELETE redirect must fail\") } else { match \
      client.http_request_stream(params).await { Ok(_) => \
      panic!(\"cross-origin {method} redirect must fail\"), \
      Err(error) => error, } };" };
  { source = "rmcp-client/src/http_headers.rs"; line = 103; end_line = 106;
    kind = "block"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (refresh_epoch, current) = { let cache = \
      self.cache.lock().unwrap_or_else(PoisonError::into_inner); \
      (cache.refresh_epoch, cache.current.clone()) };" };
  { source = "rmcp-client/src/http_headers.rs"; line = 117; end_line = 129;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let attempt = { let mut cache = \
      self.cache.lock().unwrap_or_else(PoisonError::into_inner); if \
      cache.refresh_epoch != rejected_epoch { cache.current.clone() \
      } else { cache .refresh .get_or_insert_with(|| { \
      Self::helper_attempt(self.helper.clone(), self.cwd.clone()) \
      }) .clone() } };" };
  { source = "rmcp-client/src/http_headers.rs"; line = 374; end_line = 378;
    kind = "if"; pattern_kind = "ident-mut"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut process = if helper.env_vars.is_some() { \
      codex_http_headers_helper::executable_command(command) } else \
      { codex_http_headers_helper::shell_command(command) };" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 10; end_line = 14;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let command = if cfg!(windows) { \"type headers.json\" } else \
      { \"cat headers.json\" };" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 182; end_line = 192;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let command = if cfg!(windows) { format!( r#\"echo x>>\"{0}\" \
      & echo {{\"X-Gateway\":\"valid\"}} & exit /b 23\"#, \
      failed_invocations.display() ) } else { format!( \"echo x >> \
      '{0}'; printf '{{\\\"X-Gateway\\\":\\\"valid\\\"}}'; exit \
      23\", failed_invocations.display() ) };" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 474; end_line = 481;
    kind = "if"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (challenge, expected_helper_invocations) = if status == \
      403 { ( r#\"Bearer error=\"insufficient_scope\", \
      scope=\"tools:write\"\"#, \"x\", ) } else { (r#\"Bearer \
      realm=\"oauth\"\"#, \"xx\") };" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 524; end_line = 541;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (response, body) = if streamed { let (response, mut body) \
      = client .http_request_stream(params) .await \
      .expect(\"original OAuth response\"); let mut bytes = \
      Vec::new(); while let Some(chunk) = \
      body.recv().await.expect(\"response body chunk\") { \
      bytes.extend(chunk); } (response, bytes) } else { let \
      response = client .http_request(params) .await \
      .expect(\"original OAuth response\"); let bytes = \
      response.body.clone().into_inner(); (response, bytes) };" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 591; end_line = 591;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let status = if requests.is_empty() { 401 } else { 307 };" };
  { source = "rmcp-client/src/oauth.rs"; line = 981; end_line = 987;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expires_at = if same_token { last_credentials .as_ref() \
      .and_then(|previous| previous.expires_at) } else { \
      compute_expires_at_millis(&credentials) };" };
  { source = "rmcp-client/src/oauth.rs"; line = 1100; end_line = 1108;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let matches_credential = if stored_key != &key { \
      entry.matches_legacy_key(server_name, url) } else if \
      server_name.starts_with(\"executor:\") { entry.executor_owned \
      && entry.server_name == server_name && entry.server_url == \
      url } else { !entry.executor_owned && entry.server_url == url \
      && (entry.server_name == local_server_name || \
      entry.server_name == server_name) };" };
  { source = "rmcp-client/src/oauth.rs"; line = 1279; end_line = 1292;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let payload = if enterprise_owned { let codex_home = \
      find_codex_home()?; fs::create_dir_all(&codex_home)?; \
      payload.insert( \"codex_home\".to_string(), \
      serde_json::to_value(codex_home.as_path().canonicalize()?)?, \
      ); \
      serde_json::to_value(payload.into_iter().collect::<BTreeMap<_, \
      _>>())? } else { Value::Object(payload) };" };
  { source = "rmcp-client/src/oauth.rs"; line = 1294; end_line = 1294;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let separator = if executor_owned { ':' } else { '|' };" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 136; end_line = 149;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let reuse = { let cache = \
      self.inner.last_credentials.lock().await; let tokens = \
      cache.as_ref().ok_or(AuthError::AuthorizationRequired)?; let \
      current = tokens.token_response.0.access_token().secret(); \
      match &operation { AccessTokenOperation::Get if \
      !token_needs_refresh(tokens.expires_at) => { return \
      Ok(current.clone()); } AccessTokenOperation::Get => None, \
      AccessTokenOperation::Refresh { rejected_access_token, } => \
      (current != rejected_access_token).then(|| current.clone()), \
      } };" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 158; end_line = 166;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let result = if matches!(operation, \
      AccessTokenOperation::Refresh { .. }) && reuse.is_none() { \
      manager .refresh_token() .await .map(|tokens| \
      tokens.access_token().secret().clone()) } else { \
      manager.get_access_token().await };" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 50; end_line = 53;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let expires_at = { let guard = \
      self.inner.last_credentials.lock().await; \
      guard.as_ref().and_then(|tokens| tokens.expires_at) };" };
  { source = "rmcp-client/src/oauth/telemetry.rs"; line = 36; end_line = 40;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let kind = if acquire_timeout.is_zero() { \
      ErrorKind::WouldBlock } else { ErrorKind::TimedOut };" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 53; end_line = 57;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let result = if clear { store.clear().await } else { \
      store.save(credentials.clone()).await };" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 76; end_line = 80;
    kind = "if"; pattern_kind = "ident-mut"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut mutation = if clear { store.clear() } else { \
      store.save(credentials) };" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1390; end_line = 1398;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let rejected = if expired_replacement { \
      \"previous-access-token\".to_string() } else { let fresh = \
      sample_tokens(); initial.token_response = \
      fresh.token_response; initial.expires_at = fresh.expires_at; \
      initial.token_response.0.access_token().secret().clone() };" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1502; end_line = 1508;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let replacement = if logout { None } else { let mut next = \
      initial.clone(); next.client_id = \"new-login\".to_string(); \
      Some(next) };" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1558; end_line = 1563;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let legacy_key = if requested_name == stored_name { \
      \"!legacy-oauth-key\".to_string() } else { \
      compute_store_key(requested_name, &initial.url)? };" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 685; end_line = 685;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let count = if operation == \"save\" { 2 } else { 1 };" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 270; end_line = 274;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let error = if wrapped { \
      Error::from(OAuthKeyringLoadError::StoreLock(error)).context(\"private \
      context\") } else { Error::from(error) };" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 353; end_line = 353;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = if fail_save { \"error\" } else { \"success\" \
      };" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 417; end_line = 422;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let result = if proactive { \
      persistor.refresh_if_needed().await } else { \
      manager.lock().await.refresh_token().await?; \
      persistor.persist_if_needed().await };" };
  { source = "rmcp-client/src/oauth_callback.rs"; line = 118; end_line = 122;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let new_path = if path.ends_with('/') { \
      format!(\"{path}{callback_id}\") } else { \
      format!(\"{path}/{callback_id}\") };" };
  { source = "rmcp-client/src/oauth_client_registration.rs"; line = 63; end_line = 67;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let redirect_uri = if uses_shared_callback { \
      redirect_uri.to_string() } else { \
      append_callback_id_to_redirect_uri(redirect_uri, \
      callback_id)? };" };
  { source = "rmcp-client/src/oauth_client_registration.rs"; line = 69; end_line = 73;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected_callback_path = if uses_shared_callback { \
      \"/callback\".to_string() } else { \
      format!(\"/callback/{callback_id}\") };" };
  { source = "rmcp-client/src/oauth_client_registration.rs"; line = 117; end_line = 121;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let client_metadata_url = if uses_shared_callback { \
      \"https://chatgpt.com/oauth/codex/client.json\".to_string() } \
      else { \
      format!(\"https://chatgpt.com/oauth/codex/{callback_id}/client.json\") \
      };" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 240; end_line = 244;
    kind = "if"; pattern_kind = "ident-mut"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut headers = if is_resource_origin { \
      self.default_headers.clone() } else { HeaderMap::new() };" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 345; end_line = 355;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let configured_headers = if has_resource_only_headers { \
      HashMap::from([ (\"X-Api-Key\".to_string(), \
      RESOURCE_API_KEY.to_string()), (\"User-Agent\".to_string(), \
      RESOURCE_USER_AGENT.to_string()), ]) } else { \
      HashMap::from([( \"Content-Type\".to_string(), \
      \"resource-only-content-type\".to_string(), )]) };" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 409; end_line = 413;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let redirect = if oversized_redirect_body { \
      redirect.set_body_bytes(vec![0; \
      MAX_OAUTH_HTTP_RESPONSE_BODY_BYTES + 1]) } else { \
      redirect.set_delay(Duration::from_millis( 400)) };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 667; end_line = 677;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (enterprise_bind_ip, callback_port) = if \
      is_enterprise_idp { let (ip, port) = \
      enterprise_callback_settings( server_url, oauth_client_id, \
      callback_url, callback_port, )?; (Some(ip), port) } else { \
      (None, callback_port) };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 679; end_line = 688;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let configured_callback = if oauth_client_id.is_some() { \
      callback_url .map(|callback_url| { Url::parse(callback_url) \
      .with_context(|| format!(\"invalid MCP OAuth callback URL \
      `{callback_url}`\")) }) .transpose()? } else { None };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 711; end_line = 727;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let registered_authorization = if oauth_client_id.is_some() { \
      Some( resolve_authorization_manager( server_url, \
      Arc::clone(&oauth_http_client), purpose, credentials \
      .client_secret .as_ref() .map(|secret| \
      secret.secret().as_str()), oauth_config.and_then(|config| \
      config.token_endpoint_auth_method), ) .await?, ) } else { \
      None };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 740; end_line = 750;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let callback_url = if use_legacy_fallback { \
      global_callback_url } else { callback_url };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 780; end_line = 793;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let redirect_uri = if is_enterprise_idp { let listener_port = \
      server .server_addr() .to_ip() .ok_or_else(|| \
      anyhow!(\"unable to determine enterprise callback listener \
      port\"))? .port(); let mut redirect = \
      Url::parse(&redirect_uri)?; redirect \
      .set_port(Some(listener_port)) .map_err(|()| \
      anyhow!(\"invalid enterprise callback port\"))?; \
      redirect.to_string() } else { redirect_uri };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 796; end_line = 835;
    kind = "if"; pattern_kind = "struct"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let PreparedOAuthLogin { oauth_state, \
      authorization_server_issuer, redirect_uri, } = if let \
      Some((oauth_client_id, (auth_manager, metadata))) = \
      oauth_client_id.zip(registered_authorization) { let \
      redirect_uri = if is_enterprise_idp { \
      resolve_mcp_oauth_callback_url( server_url, \
      Some(&redirect_uri), callback_mode(&metadata)?, )? } else if \
      callback_url.is_some() && !use_legacy_fallback { redirect_uri \
      } else { append_callback_id_to_redirect_uri(&redirect_uri, \
      &callback_id)? }; start_authorization( auth_manager, \
      metadata, &scope_refs, &redirect_uri, &callback_id, \
      oauth_client_id, credentials.client_secret.as_ref(), purpose, \
      ) .await? } else { start_client_registration( server_url, \
      oauth_http_client, &scope_refs, &redirect_uri, &callback_id, \
      client_registration, ) .await? };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 803; end_line = 813;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let redirect_uri = if is_enterprise_idp { \
      resolve_mcp_oauth_callback_url( server_url, \
      Some(&redirect_uri), callback_mode(&metadata)?, )? } else if \
      callback_url.is_some() && !use_legacy_fallback { redirect_uri \
      } else { append_callback_id_to_redirect_uri(&redirect_uri, \
      &callback_id)? };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1030; end_line = 1034;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let auth_url = if strict_enterprise_idp { \
      enterprise_authorization_url(&auth_url)? } else { auth_url };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1060; end_line = 1060;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let separator = if url.contains('?') { \"&\" } else { \"?\" \
      };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1418; end_line = 1422;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let redirect_uri = if supports_issuer { \
      \"http://127.0.0.1/callback\" } else { \
      \"http://127.0.0.1/callback/test-callback\" };" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 134; end_line = 142;
    kind = "block"; pattern_kind = "ident"; context = "after-attribute";
    terminator = "semicolon";
    text = "let env = { let mut env = env; let path = env .mcp_env \
      .remove(std::ffi::OsStr::new(\"PATH\")) .expect(\"test \
      environment should include PATH\"); \
      env.mcp_env.insert(OsString::from(\"Path\"), path); env };" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 214; end_line = 214;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let sep = if cfg!(windows) { \";\" } else { \":\" };" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 183; end_line = 203;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cancelled = { let mut state = \
      self.state.lock().unwrap_or_else(PoisonError::into_inner); if \
      state.completed { return; } debug_assert!( state .allocation \
      .as_ref() .is_none_or(|allocation| allocation.session == \
      session) ); state.allocation.get_or_insert(Allocation { \
      adapter, uri, session, auth, headers, done: None, }); \
      state.cancelled };" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 238; end_line = 260;
    kind = "block"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (allocation, done, runtime) = { let mut state = \
      self.state.lock().unwrap_or_else(PoisonError::into_inner); \
      let Some(allocation) = state .allocation .as_mut() \
      .filter(|allocation| allocation.session == *session) else { \
      return SdkDeleteClaim::Untracked; }; if let Some(done) = \
      &allocation.done { return \
      SdkDeleteClaim::AlreadyClaimed(done.clone()); } let \
      Some(runtime) = self .runtime .clone() .or_else(|| \
      tokio::runtime::Handle::try_current().ok()) else { return \
      SdkDeleteClaim::Untracked; }; let done = \
      CancellationToken::new(); allocation.done = \
      Some(done.clone()); (allocation.clone(), done, runtime) };" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 279; end_line = 286;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let session = { let mut state = \
      self.state.lock().unwrap_or_else(PoisonError::into_inner); \
      state.cancelled = true; state .allocation .as_ref() \
      .map(|allocation| Arc::clone(&allocation.session)) };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 887; end_line = 897;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let pending_transport = { let mut guard = \
      self.state.lock().await; match &mut *guard { \
      ClientState::Connecting { transport } => match \
      transport.take() { Some(transport) => transport, None => \
      return Err(anyhow!(\"client already initializing\")), }, \
      ClientState::Ready(_) => return Err(anyhow!(\"client already \
      initialized\")), ClientState::Closed => return \
      Err(anyhow!(\"MCP client is shut down\")), } };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 965; end_line = 970;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let edits = if let Some(hook) = self.request_hook() { let \
      meta = params.as_ref().and_then(|p| p.meta.as_ref()); \
      Some(hook.prepare(\"tools/list\", None, meta).await?) } else \
      { None };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1366; end_line = 1370;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let pause_state = if send_elicitation.is_some() { \
      ElicitationPauseState::new() } else { \
      self.elicitation_pause_state.clone() };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1428; end_line = 1428;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let task_meta = if modern_session { meta.clone() } else { \
      None };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1710; end_line = 1713;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let previous_state = { let mut guard = \
      self.state.lock().await; std::mem::replace(&mut *guard, \
      ClientState::Closed) };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1814; end_line = 1819;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let auth_provider = if bearer_token.is_some() || \
      default_headers.contains_key(AUTHORIZATION) { None } else { \
      auth_provider.clone() };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1821; end_line = 1881;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let resolved_oauth_tokens = if *store_mode != \
      OAuthCredentialsStoreMode::Disabled && bearer_token.is_none() \
      && auth_provider.is_none() && \
      !default_headers.contains_key(AUTHORIZATION) { \
      OAuthClientCredentials::resolve(oauth_config.as_deref())?; \
      let oauth_server_name = server_name.clone(); let oauth_url = \
      url.clone(); let oauth_store_mode = *store_mode; let \
      oauth_keyring_backend_kind = *keyring_backend_kind; let \
      pinned_credential_store = \
      Arc::clone(pinned_credential_store); let originator = \
      *originator; let load = move || -> \
      Result<Option<ResolvedOAuthTokens>> { if let Some(store) = \
      pinned_credential_store.get().copied() { return store \
      .load(&DefaultKeyringStore, &oauth_server_name, &oauth_url) \
      .map(|tokens| { tokens.map(|tokens| ResolvedOAuthTokens { \
      tokens, store }) }); } match \
      resolve_oauth_tokens_from_store_policy( &DefaultKeyringStore, \
      &oauth_server_name, &oauth_url, oauth_store_mode, \
      oauth_keyring_backend_kind, ) { Ok(tokens) => { if let \
      Some(resolved) = tokens.as_ref() { \
      pinned_credential_store.set(resolved.store).map_err(|_| { \
      anyhow!( \"OAuth credential store pinned concurrently for MCP \
      server `{oauth_server_name}`\" ) })?; } Ok(tokens) } Err(err) \
      => { warn!( \"failed to read tokens for server \
      `{oauth_server_name}`: {err}\" ); Ok(None) } } }; \
      tokio::task::spawn_blocking(move || \
      originator.sync_scope(load)) .await .map_err(|error| { \
      anyhow!(\"OAuth credential loading task failed: {error}\") \
      })?? } else { None };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2095; end_line = 2112;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let mode = if let Some((reply, _)) = discovery.as_mut() { let \
      outcome = reply.try_recv(); match &initial { Ok(Err(error)) \
      => stdio_handshake::restart_mode(error, outcome.ok())?, \
      Err(_) if matches!( outcome, \
      Ok(DiscoveryOutcome::RetryLegacy) | \
      Err(tokio::sync::oneshot::error::TryRecvError::Closed) ) => { \
      Some(McpProtocolMode::Legacy) } _ => None, } } else { None };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2127; end_line = 2132;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let retry_timeout = if mode == McpProtocolMode::Legacy { \
      timeout } else { timeout.map(|limit| \
      limit.saturating_sub(started.elapsed())) };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2253; end_line = 2291;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let operation_timeout = if reply_expired { let deadline = \
      timeout.map(|duration| Instant::now() + duration); let \
      _remaining = remaining_operation_timeout(label, timeout, \
      deadline)?; let recovery = \
      self.reinitialize_after_session_expiry_inner(&session, \
      deadline); let recovered = match timeout { Some(duration) => \
      time::timeout(duration, recovery).await.map_err(|_| { \
      ClientOperationError::Timeout { label: label.to_string(), \
      duration, } })?, None => recovery.await, }; let recovered = \
      match recovered { Ok(recovered) => recovered, Err(error) => { \
      if let Some(duration) = timeout && \
      deadline.is_some_and(|deadline| Instant::now() >= deadline) { \
      return Err(ClientOperationError::Timeout { label: \
      label.to_string(), duration, } .into()); } return Err(error); \
      } }; if recovered.is_expired() { return \
      Err(ClientOperationError::Service( \
      rmcp::service::ServiceError::TransportClosed, ) .into()); } \
      session = recovered; remaining_operation_timeout(label, \
      timeout, deadline)? } else { timeout };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2459; end_line = 2474;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mode = { let guard = self.state.lock().await; match \
      &*guard { ClientState::Ready(session) if \
      !Arc::ptr_eq(session, failed_session) => None, \
      ClientState::Ready(session) if session.is_expired() => { \
      Some(InitializeMode::ExpiredReplyRecovery(deadline)) } \
      ClientState::Ready(_) => Some(InitializeMode::Normal), \
      ClientState::Connecting { .. } => { return Err(anyhow!(\"MCP \
      client not initialized\")); } ClientState::Closed => { return \
      Err(anyhow!(\"MCP client is shut down\")); } } };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 543; end_line = 549;
    kind = "if"; pattern_kind = "ident"; context = "after-attribute";
    terminator = "semicolon";
    text = "let protocol_mode = if job.is_none() && protocol_mode == \
      McpProtocolMode::DiscoverLocalStdio { McpProtocolMode::Legacy \
      } else { protocol_mode };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 575; end_line = 582;
    kind = "block"; pattern_kind = "tuple"; context = "after-attribute";
    terminator = "semicolon";
    text = "let (transport, terminator) = { let mut transport = \
      transport; let terminator = process_id.map(|_| \
      LocalProcessTerminator { leader: \
      Mutex::new(transport.take_child()), runtime: \
      Handle::current(), }); (transport, terminator) };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 1008; end_line = 1024;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let include_only = if remote_env_vars.is_empty() { Vec::new() \
      } else { crate::utils::DEFAULT_ENV_VARS .iter() \
      .chain([\"SYSTEMROOT\", \"TEMP\", \"TMP\", \"SYSTEMDRIVE\", \
      \"LOCALAPPDATA\"].iter()) .map(|name| (*name).to_string()) \
      .chain(remote_env_vars.iter().cloned()) .collect() };" };
  { source = "rmcp-client/src/tool_task.rs"; line = 294; end_line = 341;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let result = if prompts.is_empty() { \
      tokio::time::sleep(interval).await; self.poll(interval, \
      timeout).await? } else { let mut ready = \
      try_join_all(prompts.values_mut()); if let Ok(done) = \
      tokio::time::timeout(interval, &mut ready).await { done?; \
      drop(ready); let mut responses = BTreeMap::new(); for (key, \
      prompt) in std::mem::take(&mut prompts) { let \
      TryMaybeDone::Done(value) = prompt else { \
      anyhow::bail!(\"missing MCP task input response\"); }; \
      responses.insert(key, value); } schedule.fallback = \
      Duration::ZERO; answered.extend(responses.keys().cloned()); \
      let mut update = UpdateTaskParams::new(&self.task.task_id, \
      responses); update.meta = self.meta.clone(); if let \
      Some(oauth) = &self.oauth { oauth.refresh_if_needed().await?; \
      } let ack = self .send( \
      ClientRequest::UpdateTaskRequest(UpdateTaskRequest::new(update)), \
      timeout, ) .await \
      .map_err(ClientOperationError::redact_task_http_error)?; \
      match ack { ServerResult::TaskAckResult(_) | \
      ServerResult::EmptyResult(_) => continue, _ => \
      anyhow::bail!(\"unexpected MCP task acknowledgement\"), } } \
      let poll = self.poll(interval, timeout); tokio::pin!(poll); \
      tokio::select! { result = &mut poll => result?, done = ready \
      => { done?; poll.await? } } };" };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 76; end_line = 87;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = if eof { assert!(futures::poll!(&mut \
      result).is_pending()); drop(server); \"transport_closed\" } \
      else { tokio::select! { early = &mut result => panic!(\"poll \
      finished before the write: {early:?}\"), byte = \
      server.read_u8() => { byte?; } } \"request_timeout\" };" };
  { source = "rmcp-client/src/user_verification_tests.rs"; line = 55; end_line = 64;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = if mcp_request.is_ok() { \
      Ok(Elicitation::UserVerification { meta: \
      meta.filter(serde_json::Value::is_object), title: \
      \"Approve\".into(), description: \"Review operation\".into(), \
      challenge: \"AQID\".into(), }) } else { \
      Err(invalid_request()) };" };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 29; end_line = 34;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let value = if raw.starts_with('\"') { \
      parse_auth_param_value(raw)? } else { \
      raw.split_ascii_whitespace().next()?.to_owned() };" };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 35; end_line = 49;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let value = if \
      name.eq_ignore_ascii_case(\"resource_metadata\") { let value \
      = value.trim(); let url = Url::parse(value).or_else(|_| \
      resource.join(value)).ok()?; if value.is_empty() || \
      !matches!(url.scheme(), \"http\" | \"https\") || url.origin() \
      != resource.origin() { return None; } url.to_string() } else \
      if name.eq_ignore_ascii_case(\"scope\") { value } else { \
      return None; };" };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 91; end_line = 97;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let parameter = if name.eq_ignore_ascii_case(\"error\") { \
      &mut self.error } else if \
      name.eq_ignore_ascii_case(\"scope\") { &mut self.scope } else \
      { return; };" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 665; end_line = 669;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let attempt = { let mut requests = \
      recorded.lock().expect(\"requests lock\"); \
      requests.push(body.clone()); requests.len() };" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 866; end_line = 870;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let id = if stringify_id { json!(body[\"id\"].to_string()) } \
      else { body[\"id\"].clone() };" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 872; end_line = 876;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let response = if challenge { \
      response.insert_header(\"www-authenticate\", \"Bearer\") } \
      else { response };" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1019; end_line = 1026;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let initialize_attempt = { let mut requests = \
      recorded.lock().expect(\"requests lock\"); \
      requests.push(method.into()); requests .iter() \
      .filter(|request| request.as_str() == \"initialize\") \
      .count() };" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 104; end_line = 108;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let supports_policy = if initial { initial_support } else { \
      recovered_support };" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 113; end_line = 120;
    kind = "if"; pattern_kind = "ident-mut"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let mut result = if body[\"method\"] == \"server/discover\" { \
      modern_discover_result(&body) } else { json!({\"jsonrpc\": \
      \"2.0\", \"id\": body[\"id\"], \"result\": { \
      \"protocolVersion\": LEGACY_VERSION, \"serverInfo\": \
      {\"name\": \"recovery-test\", \"version\": \"1.0\"}, }}) };" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 251; end_line = 257;
    kind = "if"; pattern_kind = "ident-typed"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let launcher: Arc<dyn StdioServerLauncher> = if executor { \
      Arc::new(ExecutorStdioServerLauncher::new( \
      Environment::default_for_tests().get_exec_backend(), )) } \
      else { \
      Arc::new(LocalStdioServerLauncher::new(std::env::current_dir()?)) \
      };" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 258; end_line = 262;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let fixture_mode = if modern { \"oversized-stdout\" } else { \
      \"oversized-stdout-legacy\" };" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 425; end_line = 429;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let attempt = { let mut calls = \
      recorded_calls.lock().expect(\"requests lock\"); \
      calls.push(body.clone()); calls.len() };" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 312; end_line = 320;
    kind = "if"; pattern_kind = "ident-mut"; context = "block-head";
    terminator = "semicolon";
    text = "let mut status = if round == ROUNDS { let mut status = \
      task_status(\"completed\"); status[\"result\"] = \
      json!({\"content\":[]}); status } else { let mut status = \
      task_status(\"input_required\"); status[\"inputRequests\"] = \
      json!({(key): elicitation_request(\"form\")}); status };" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 466; end_line = 470;
    kind = "if"; pattern_kind = "ident-mut"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut pending = if shared { \
      lease.scope(call(&client)).boxed() } else { \
      call(&client).boxed() };" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 871; end_line = 875;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let response = if expired { \
      ResponseTemplate::new(401).insert_header(\"WWW-Authenticate\", \
      \"Bearer realm=warehouse\") } else { \
      ResponseTemplate::new(200).set_delay(Duration::from_secs( 5)) \
      };" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 36; end_line = 42;
    kind = "if"; pattern_kind = "ident-typed"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let launcher: Arc<dyn StdioServerLauncher> = if use_executor \
      { Arc::new(ExecutorStdioServerLauncher::new( \
      Environment::default_for_tests().get_exec_backend(), )) } \
      else { \
      Arc::new(LocalStdioServerLauncher::new(std::env::current_dir()?)) \
      };" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 51; end_line = 55;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cwd = if use_executor { std::env::current_dir()? } else { \
      root.path().to_path_buf() };" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 57; end_line = 65;
    kind = "if"; pattern_kind = "ident"; context = "after-attribute";
    terminator = "semicolon";
    text = "let server = if use_executor { server } else { let wrapper = \
      root.path().join(\"server\"); let script = \
      \"#!/bin/sh\\nprintf '%s' \\\"$0\\\" > argv0\\nexec \
      \\\"$MCP_SERVER\\\" \\\"$@\\\"\\n\"; \
      codex_utils_cargo_bin::write_executable(&wrapper, script)?; \
      env.insert(OsString::from(\"MCP_SERVER\"), \
      server.into_os_string()); \
      std::path::PathBuf::from(\"./server\") };" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 118; end_line = 146;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let content = if legacy_session { assert_eq!( \
      serde_json::to_value(requested_schema)?, json!({ \"type\": \
      \"object\", \"properties\": { \"name\": {\"type\": \
      \"string\", \"default\": \"John Doe\"}, \"age\": {\"type\": \
      \"integer\", \"default\": 30}, \"score\": {\"type\": \
      \"number\", \"default\": 95.5}, \"status\": { \"type\": \
      \"string\", \"enum\": [\"active\", \"inactive\"], \
      \"default\": \"active\", }, \"verified\": {\"type\": \
      \"boolean\", \"default\": true}, }, \"required\": [], }), ); \
      json!({ \"name\": \"John Doe\", \"age\": 30, \"score\": 95.5, \
      \"status\": \"active\", \"verified\": true, }) } else { \
      json!({\"approved\": true}) };" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 158; end_line = 162;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected_version = if legacy_session { \
      ProtocolVersion::V_2025_06_18 } else { \
      ProtocolVersion::V_2026_07_28 };" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 153; end_line = 159;
    kind = "if"; pattern_kind = "ident-typed"; context = "block-head";
    terminator = "semicolon";
    text = "let launcher: Arc<dyn StdioServerLauncher> = if executor { \
      Arc::new(ExecutorStdioServerLauncher::new( \
      Environment::default_for_tests().get_exec_backend(), )) } \
      else { \
      Arc::new(LocalStdioServerLauncher::new(std::env::current_dir()?)) \
      };" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 220; end_line = 226;
    kind = "if"; pattern_kind = "ident-typed"; context = "block-head";
    terminator = "semicolon";
    text = "let launcher: Arc<dyn StdioServerLauncher> = if executor { \
      Arc::new(ExecutorStdioServerLauncher::new( \
      Environment::default_for_tests().get_exec_backend(), )) } \
      else { \
      Arc::new(LocalStdioServerLauncher::new(std::env::current_dir()?)) \
      };" };
  { source = "rmcp-client/tests/stdio_descriptor_boundary.rs"; line = 95; end_line = 99;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let script_body = if cfg!(target_env = \"musl\") { \
      \"#!/bin/sh\\nexec \\\"$@\\\"\\n\" } else { \"exec \
      \\\"$@\\\"\\n\" };" };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 76; end_line = 82;
    kind = "if"; pattern_kind = "ident-typed"; context = "block-head";
    terminator = "semicolon";
    text = "let launcher: Arc<dyn StdioServerLauncher> = if executor { \
      Arc::new(ExecutorStdioServerLauncher::new( \
      Environment::default_for_tests().get_exec_backend(), )) } \
      else { \
      Arc::new(LocalStdioServerLauncher::new(std::env::current_dir()?)) \
      };" };
  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 58; end_line = 62;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let directory = if cfg!(target_os = \"linux\") { \
      \"/proc/self/fd\" } else { \"/dev/fd\" };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 355; end_line = 359;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let token_server = if same_origin_gateway { &server } else { \
      &authorization_server };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 791; end_line = 795;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let issuer = if discovery_count.fetch_add(1, \
      Ordering::SeqCst) == 0 { &issuer_a_url } else { &issuer_b_url \
      };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1046; end_line = 1050;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let refresh_mode = if \
      std::env::var(CHILD_REFRESH_MODE_ENV).as_deref() == \
      Ok(\"coordinated\") { McpOAuthRefreshMode::Coordinated } else \
      { McpOAuthRefreshMode::Legacy };" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 132; end_line = 132;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = if poll { \"Bearer poll-token\" } else { \
      \"Bearer tool-token\" };" };
  { source = "rmcp-client/tests/streamable_http_remote.rs"; line = 105; end_line = 130;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let timeout = if protocol_mode == McpProtocolMode::V20260728 \
      { Mock::given(method(\"GET\")) .and(path(\"/ready\")) \
      .respond_with(ResponseTemplate::new(204)) \
      .mount(&http_server) .await; let ready = exec_server .client \
      .http_request(HttpRequestParams { method: \"GET\".into(), \
      url: format!(\"{}/ready\", http_server.uri()), headers: \
      Vec::new(), body: None, timeout_ms: Some(15_000), \
      redirect_policy: HttpRedirectPolicy::Stop, request_id: \
      \"ready\".into(), stream_response: false, }) .await?; \
      assert_eq!(ready.status, 204); Duration::from_secs(5) } else \
      { Duration::from_secs(15) };" };
]
