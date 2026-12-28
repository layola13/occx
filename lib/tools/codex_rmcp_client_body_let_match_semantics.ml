(* Completeness deepening round 41 (2026-12-25, tools
   line): body-level let-match bindings
   [let <pattern> = match <scrutinee> { <arms> };]
   (532 occurrences over 16 of the 18 owning crates;
   see codex_body_let_match_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   rmcp-client share: 146 occurrences
   (test-file 41; rmcp-client 146) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   (pattern form: [ident]/[ident-mut]/[ident-typed]/
   [tuple]/[struct]), context (what immediately
   precedes the binding), terminator (what follows
   the match block: [semicolon]/[method-chain]/
   [try-semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap:
   none (OCaml [let .. = match ..] is spelled
   [let .. = match .. with] and its exhaustiveness
   checking differs in surface); registered only, no
   replacement. *)

open Codex_body_let_match_semantics

let bodied_occurrences = 146

let all_occurrences : let_match list = [

  { source = "rmcp-client/src/auth_status.rs"; line = 96; end_line = 107;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let default_headers = match auth_status_before_discovery( \
      server_name, url, bearer_token_env_var, http_headers, \
      env_http_headers, store_mode, keyring_backend_kind, )? { \
      AuthStatusCheck::Complete(status) => return Ok(status), \
      AuthStatusCheck::Discover(default_headers) => \
      default_headers, };" };
  { source = "rmcp-client/src/auth_status.rs"; line = 232; end_line = 250;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let oauth_http_client = match discovery_timeout { \
      OAuthDiscoveryTimeout::Requested => \
      OAuthHttpClientAdapter::new_with_redirect_mode( http_client, \
      default_headers, url, has_configured_headers, redirect_mode, \
      )?, OAuthDiscoveryTimeout::Capped(max_timeout) => { \
      OAuthHttpClientAdapter::new_with_max_timeout_and_redirect_mode( \
      http_client, default_headers, url, max_timeout, \
      has_configured_headers, redirect_mode, )? } };" };
  { source = "rmcp-client/src/auth_status.rs"; line = 572; end_line = 580;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let result = match request[\"method\"].as_str() { \
      Some(\"initialize\") => serde_json::json!({ \
      \"protocolVersion\": \"2024-11-05\", \"capabilities\": \
      {\"tools\": {}}, \"serverInfo\": {\"name\": \"oauth\", \
      \"version\": \"1\"}, }), Some(\"tools/list\") => \
      serde_json::json!({\"tools\": []}), _ => \
      serde_json::json!({}), };" };
  { source = "rmcp-client/src/bin/rmcp_test_server.rs"; line = 106; end_line = 117;
    kind = "ident-typed"; context = "block-head"; terminator = "semicolon";
    text = "let args: EchoArgs = match request.arguments { \
      Some(arguments) => \
      serde_json::from_value(serde_json::Value::Object( \
      arguments.into_iter().collect(), )) .map_err(|err| \
      McpError::invalid_params(err.to_string(), None))?, None => { \
      return Err(McpError::invalid_params( \"missing arguments for \
      echo tool\", None, )); } };" };
  { source = "rmcp-client/src/bin/test_mcp_2026_discovery_stdio_server.rs"; line = 15; end_line = 57;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match request[\"method\"].as_str() { \
      Some(\"server/discover\") => { assert_eq!( \
      request[\"params\"][\"_meta\"][\"io.modelcontextprotocol/protocolVersion\"], \
      \"2026-07-28\" ); json!({ \"resultType\": \"complete\", \
      \"supportedVersions\": [\"2026-07-28\"], \"capabilities\": \
      {\"tools\": {}, \"resources\": {}}, \"_meta\": { \
      \"io.modelcontextprotocol/serverInfo\": { \"name\": \
      \"strict-stdio-discovery\", \"version\": \"1.0.0\", }, }, \
      \"ttlMs\": 0, \"cacheScope\": \"private\", }) } \
      Some(\"tools/list\") => json!({ \"resultType\": \"complete\", \
      \"tools\": [{ \"name\": \"stdio_echo\", \"inputSchema\": \
      {\"type\": \"object\"}, }], }), Some(\"resources/list\") => \
      json!({ \"resultType\": \"complete\", \"resources\": [{ \
      \"uri\": \"test://stdio/resource\", \"name\": \"stdio \
      resource\", }], }), Some(\"resources/templates/list\") => \
      json!({ \"resultType\": \"complete\", \"resourceTemplates\": \
      [{ \"uriTemplate\": \"test://stdio/{name}\", \"name\": \
      \"stdio resource template\", }], }), method => \
      anyhow::bail!(\"unexpected modern stdio discovery method: \
      {method:?}\"), };" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 565; end_line = 575;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let server_info = match dynamic_server_process_label() { \
      Some(process_label) => server_info .with_server_info( \
      Implementation::new(\"codex-rmcp-test-server\", \
      env!(\"CARGO_PKG_VERSION\")) \
      .with_title(process_label.clone()), ) \
      .with_instructions(format!(\"Use the tools from \
      {process_label}.\")), None => { \
      server_info.with_instructions(\"Use these tools to exercise \
      the rmcp test server.\") } };" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 620; end_line = 625;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let invalidate = match invalidation.as_deref() { \
      Ok(\"startup\") => !discovered, Ok(\"discovery\") => \
      discovered, Ok(\"pagination\") => discovered && \
      cursor.is_some(), _ => false, };" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 869; end_line = 880;
    kind = "ident-typed"; context = "block-head"; terminator = "semicolon";
    text = "let args: EchoArgs = match request.arguments { \
      Some(arguments) => \
      serde_json::from_value(serde_json::Value::Object( \
      arguments.into_iter().collect(), )) .map_err(|err| \
      McpError::invalid_params(err.to_string(), None))?, None => { \
      return Err(McpError::invalid_params( format!(\"missing \
      arguments for {} tool\", request.name), None, )); } };" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1137; end_line = 1147;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let wait_result = match \
      tokio::time::timeout(Duration::from_millis(args.timeout_ms), \
      barrier.wait()).await { Ok(wait_result) => wait_result, \
      Err(_) => { remove_sync_barrier_if_current(&barrier_id, \
      &barrier).await; return Err(McpError::invalid_params( \"sync \
      barrier wait timed out\", None, )); } };" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 341; end_line = 352;
    kind = "ident-typed"; context = "block-head"; terminator = "semicolon";
    text = "let args: EchoArgs = match request.arguments { \
      Some(arguments) => \
      serde_json::from_value(serde_json::Value::Object( \
      arguments.into_iter().collect(), )) .map_err(|err| \
      McpError::invalid_params(err.to_string(), None))?, None => { \
      return Err(McpError::invalid_params( \"missing arguments for \
      echo tool\", None, )); } };" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 549; end_line = 556;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let body_bytes = match to_bytes(body, \
      MAX_MCP_POST_BODY_BYTES).await { Ok(body_bytes) => \
      body_bytes, Err(_) => { let mut response = \
      Response::new(Body::from(\"failed to read request body\")); \
      *response.status_mut() = StatusCode::BAD_REQUEST; return \
      response; } };" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 60; end_line = 69;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let bytes = match self.stdout.fill_buf().await { Ok(bytes) => \
      bytes, Err(error) => { warn!( \"Failed to read MCP server \
      stdout ({}): {error}\", self.program_name ); return None; } \
      };" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 148; end_line = 155;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let issuer_url = match Url::parse(&issuer) { Ok(url) => url, \
      Err(error) if expected_issuer.is_some() => { return \
      Err(error) .context(\"configured enterprise authorization \
      server issuer is invalid\"); } Err(_) => continue, };" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 62; end_line = 76;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (stage, status, message) = match error { \
      EmaError::InvalidRequest(message) => (None, None, *message), \
      EmaError::InvalidResponse { stage, message } => \
      (Some(*stage), None, *message), \
      EmaError::RequestFailed(stage) => (Some(*stage), None, \
      \"request failed\"), EmaError::InvalidGrant(stage) => \
      (Some(*stage), None, \"invalid_grant\"), \
      EmaError::InsufficientUserAuthentication(stage) => { \
      (Some(*stage), None, \"insufficient_user_authentication\") } \
      EmaError::OAuthRejected { stage, status, code, } => \
      (Some(*stage), Some(*status), *code), _ => (None, None, \
      \"enterprise MCP token exchange failed\"), };" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 187; end_line = 233;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let message = match (self.credential(), self.failure()) { ( \
      _, Some(EmaAuthFailure::InsufficientUserAuthentication { \
      grant_source: EmaInvalidGrantSource::ResourceAuthorization, \
      }), ) => { \"The MCP authorization server requires additional \
      user authentication; contact your administrator\" } \
      (EmaCredentialKind::Keyring, \
      Some(EmaAuthFailure::IdentityClientRejected)) => { \"The \
      enterprise IdP rejected the configured MCP OAuth client; \
      contact your administrator\" } ( EmaCredentialKind::Account, \
      Some( EmaAuthFailure::InvalidGrant { grant_source: \
      EmaInvalidGrantSource::EnterpriseIdentity, } | \
      EmaAuthFailure::InsufficientUserAuthentication { \
      grant_source: EmaInvalidGrantSource::EnterpriseIdentity, } | \
      EmaAuthFailure::IdentityClientRejected, ), ) => \"Complete \
      enterprise sign-in for this MCP server\", \
      (EmaCredentialKind::Account, \
      Some(EmaAuthFailure::ReauthenticationRequired)) => { \"Sign \
      in to your Codex account to restore enterprise MCP access\" } \
      ( EmaCredentialKind::Keyring, Some( \
      EmaAuthFailure::InvalidGrant { grant_source: \
      EmaInvalidGrantSource::EnterpriseIdentity, } | \
      EmaAuthFailure::InsufficientUserAuthentication { \
      grant_source: EmaInvalidGrantSource::EnterpriseIdentity, } | \
      EmaAuthFailure::ReauthenticationRequired, ), ) => \"Complete \
      enterprise sign-in to restore MCP access\", ( _, \
      Some(EmaAuthFailure::InvalidGrant { grant_source: \
      EmaInvalidGrantSource::ResourceAuthorization, }), ) => \"The \
      MCP authorization server rejected the enterprise grant: \
      invalid_grant\", (_, None) => \"enterprise MCP token exchange \
      failed\", };" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 260; end_line = 267;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let supported = match advertised_methods { None => \
      registered_method == \
      McpEmaTokenEndpointAuthMethod::ClientSecretBasic, \
      Some(methods) => methods.as_array().is_some_and(|methods| { \
      methods .iter() .any(|method| method.as_str() == \
      Some(registered_method.as_str())) }), };" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 306; end_line = 311;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let loopback = match url.host() { Some(Host::Domain(host)) => \
      host.eq_ignore_ascii_case(\"localhost\"), \
      Some(Host::Ipv4(address)) => address.is_loopback(), \
      Some(Host::Ipv6(address)) => address.is_loopback(), None => \
      false, };" };
  { source = "rmcp-client/src/ema_claims.rs"; line = 69; end_line = 75;
    kind = "tuple"; context = "after-close-brace"; terminator = "semicolon";
    text = "let (audience_matches, multiple_audiences) = match \
      &claims.aud { OAuthResource::Single(value) => (value == \
      expected_audience, false), OAuthResource::Multiple(values) => \
      ( values.iter().any(|value| value == expected_audience), \
      values.len() > 1, ), };" };
  { source = "rmcp-client/src/ema_exchange.rs"; line = 102; end_line = 109;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let exchange = match &request.subject_token { \
      EmaSubjectToken::RefreshToken(token) => { \
      EmaExchangeRequest::new(idp, resource_as, request.resource, \
      token) } EmaSubjectToken::IdToken(token) => { \
      EmaExchangeRequest::new_with_id_token(idp, resource_as, \
      request.resource, token) } };" };
  { source = "rmcp-client/src/ema_exchange.rs"; line = 142; end_line = 170;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let failure = match &error { \
      EmaError::InvalidGrant(EmaExchangeStage::IdentityProvider) => \
      { Some(EmaAuthFailure::InvalidGrant { grant_source: \
      EmaInvalidGrantSource::EnterpriseIdentity, }) } \
      EmaError::InvalidGrant(EmaExchangeStage::ResourceAuthorizationServer) \
      => { Some(EmaAuthFailure::InvalidGrant { grant_source: \
      EmaInvalidGrantSource::ResourceAuthorization, }) } \
      EmaError::InsufficientUserAuthentication(EmaExchangeStage::IdentityProvider) \
      => { Some(EmaAuthFailure::InsufficientUserAuthentication { \
      grant_source: EmaInvalidGrantSource::EnterpriseIdentity, }) } \
      EmaError::InsufficientUserAuthentication(EmaExchangeStage::ResourceAuthorizationServer) \
      => { Some(EmaAuthFailure::InsufficientUserAuthentication { \
      grant_source: EmaInvalidGrantSource::ResourceAuthorization, \
      }) } EmaError::OAuthRejected { stage: \
      EmaExchangeStage::IdentityProvider, code: \
      \"unauthorized_client\" | \"invalid_client\", .. } => \
      Some(EmaAuthFailure::IdentityClientRejected), _ => None, };" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 517; end_line = 528;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = match code { \"invalid_grant\" => \
      Some(EmaAuthFailure::InvalidGrant { grant_source }), \
      \"insufficient_user_authentication\" => { \
      Some(EmaAuthFailure::InsufficientUserAuthentication { \
      grant_source }) } \"unauthorized_client\" | \
      \"invalid_client\" if grant_source == \
      EmaInvalidGrantSource::EnterpriseIdentity => { \
      Some(EmaAuthFailure::IdentityClientRejected) } _ => None, };" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 86; end_line = 91;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let lock = match identity { Some((name, issuer)) => { \
      Some(RefreshCredentialLock::acquire_for_server(&name, \
      &issuer).await?) } None => None, };" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 205; end_line = 216;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let disallowed = match issuer.host() { \
      Some(Host::Domain(host)) => { let host = \
      host.trim_end_matches('.').to_ascii_lowercase(); matches!( \
      host.as_str(), \"localhost\" | \"metadata\" | \
      \"metadata.google.internal\" | \"metadata.azure.internal\" ) \
      || host.ends_with(\".localhost\") } Some(Host::Ipv4(ip)) => \
      is_non_public_ip(IpAddr::V4(ip)), Some(Host::Ipv6(ip)) => \
      is_non_public_ip(IpAddr::V6(ip)), None => true, };" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 309; end_line = 317;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let generation = match generation { Ok(generation) => \
      generation, Err(error) => { let callback_closed = \
      flow.callback_closed(); drop(flow); callback_closed.await; \
      return Err(error); } };" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 338; end_line = 343;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let ip = match (callback.scheme(), callback.host()) { \
      (\"http\", Some(Host::Domain(\"localhost\"))) => \
      Ipv4Addr::LOCALHOST.into(), (\"http\", Some(Host::Ipv4(ip))) \
      if ip.is_loopback() => ip.into(), (\"http\", \
      Some(Host::Ipv6(ip))) if ip.is_loopback() => ip.into(), _ => \
      bail!(\"enterprise IdP callback URL must use an HTTP loopback \
      address\"), };" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 62; end_line = 68;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match operation { \"save\" => \
      crate::save_oauth_tokens(CREDENTIAL_NAME, &tokens, mode, \
      backend).await, \"delete\" => \
      crate::delete_oauth_tokens(CREDENTIAL_NAME, issuer, mode, \
      backend) .await .map(|_| ()), _ => unreachable!(), };" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 120; end_line = 145;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let request_route = match &mut message { \
      JsonRpcMessage::Request(envelope) => match &mut \
      envelope.request { ClientRequest::CustomRequest(request) if \
      request.method == \"events/stream\" => { request .extensions \
      .remove::<EventNotificationSender>() .map(|sender| \
      (envelope.id.clone(), sender)) } _ => None, }, \
      JsonRpcMessage::Notification(envelope) => { if let \
      rmcp::model::ClientNotification::CancelledNotification(cancelled) \
      = &envelope.notification && let Some(request_id) = \
      cancelled.params.request_id.as_ref() && let Some(route) = \
      self .routes .lock() .unwrap_or_else(PoisonError::into_inner) \
      .remove(request_id) { route.close(); } None } \
      JsonRpcMessage::Response(_) | JsonRpcMessage::Error(_) => \
      None, };" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 447; end_line = 451;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let line = match self.stdout.take_line() { Some(line) => \
      line, None if allow_partial => self.stdout.take_remaining()?, \
      None => return None, };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 225; end_line = 236;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let auth = match \
      tokio::time::timeout(RECOVERY_CLEANUP_AUTH_TIMEOUT, \
      cleanup.resolve_token(auth)) .await { Ok(auth) => auth, \
      Err(_) => { tracing::warn!(\"timed out waiting for MCP \
      cleanup credentials\"); return \
      Err(StreamableHttpError::UnexpectedServerResponse( \"timed \
      out waiting for MCP cleanup credentials\".into(), )); } };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 494; end_line = 511;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (response, mut body_stream) = match response { \
      Ok(response) => response, Err(error) => { \
      log_post_message_http_error( &uri, mcp_method.as_deref(), \
      mcp_request_id.as_deref(), has_session_id, \
      has_authorization_header, ); let error = if \
      is_handshake_request { \
      StreamableHttpClientAdapterError::HandshakeHttpRequest(error) \
      } else { StreamableHttpClientAdapterError::HttpRequest(error) \
      }; return Err(StreamableHttpError::Client(error)); } };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 633; end_line = 639;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let body = match collect_body(&mut body_stream, \
      maximum_response_bytes).await { Ok(body) => body, \
      Err(StreamableHttpError::Client( \
      StreamableHttpClientAdapterError::HttpRequest(_), )) if \
      is_task_poll => Vec::new(), Err(error) => return Err(error), \
      };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 712; end_line = 717;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let discovery_rejection = match status { 500..=599 => \
      final_server_error && transient, 300..=399 | 401 | 403 | 407 \
      if is_discovery_request => return Err(http_error()), \
      400..=499 => sessionless_discovery, _ => false, };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 721; end_line = 728;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let fallback_id = match &message { \
      JsonRpcMessage::Request(request) if initial_discovery && \
      discovery_rejection && challenge.is_none() => { \
      Some(&request.id) } _ => None, };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 729; end_line = 758;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let error = match (classify_http_rejection(status, &body), \
      fallback_id) { (HttpRejection::Http, Some(id)) => { return \
      Ok(StreamableHttpPostResponse::Json( \
      ServerJsonRpcMessage::error( ErrorData::invalid_request( \
      format!(\"server/discover rejected with HTTP {status}\"), \
      None, ), Some(id.clone()), ), None, )); } \
      (HttpRejection::RpcError(error), Some(id)) if \
      !is_modern_discovery_error(error.error.code) && \
      error.error.code != ErrorCode::METHOD_NOT_FOUND && \
      (error.id.is_none() || (discovery_bad_request && \
      matches!(&error.id, Some(RequestId::String(value)) if \
      value.as_ref() == \"server-error\"))) => { return \
      Ok(StreamableHttpPostResponse::Json( \
      ServerJsonRpcMessage::error(error.error, Some(id.clone())), \
      None, )); } (HttpRejection::RpcError(error), _) => error, \
      (HttpRejection::UnexpectedRpc | HttpRejection::Http, _) => \
      return Err(http_error()), };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 878; end_line = 890;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let method = match &message { \
      JsonRpcMessage::Request(request) => \
      Some(request.request.method()), \
      JsonRpcMessage::Notification(notification) => match \
      &notification.notification { \
      ClientNotification::InitializedNotification(notification) => \
      { Some(notification.method.as_str()) } \
      ClientNotification::CustomNotification(notification) => { \
      Some(notification.method.as_str()) } _ => None, }, \
      JsonRpcMessage::Response(_) | JsonRpcMessage::Error(_) => \
      None, };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1095; end_line = 1112;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let method = match &notification.notification { \
      ClientNotification::CancelledNotification(notification) => { \
      notification.method.as_str() } \
      ClientNotification::ProgressNotification(notification) => { \
      notification.method.as_str() } \
      ClientNotification::InitializedNotification(notification) => \
      { notification.method.as_str() } \
      ClientNotification::RootsListChangedNotification(notification) \
      => { notification.method.as_str() } \
      ClientNotification::CustomNotification(notification) => { \
      notification.method.as_str() } _ => return (None, None), };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1295; end_line = 1341;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let requires_legacy_initialization = match &response { \
      JsonRpcMessage::Response(response) if \
      matches_response_id(&request.id, &response.id) => { match \
      &response.result { ServerResult::DiscoverResult(result) => { \
      only_known_legacy_protocol_versions(&result.supported_versions) \
      } _ => false, } } JsonRpcMessage::Error(error) if error .id \
      .as_ref() .is_some_and(|id| matches_response_id(&request.id, \
      id)) && error.error.code == \
      ErrorCode::UNSUPPORTED_PROTOCOL_VERSION && let \
      Some(supported) = error .error .data .as_ref() \
      .and_then(|data| data.get(\"supported\")) => { \
      serde_json::from_value::<Vec<ProtocolVersion>>(supported.clone()) \
      .is_ok_and(|versions| \
      only_known_legacy_protocol_versions(&versions)) } \
      JsonRpcMessage::Error(error) if error .id .as_ref() \
      .is_some_and(|id| matches_response_id(&request.id, id)) => { \
      matches!( error.error.code, \
      ErrorCode::UNSUPPORTED_PROTOCOL_VERSION | \
      ErrorCode::INVALID_REQUEST | ErrorCode::INVALID_PARAMS ) && \
      explicitly_rejects_modern_protocol_version(&error.error.message) \
      } JsonRpcMessage::Error(error) if \
      allow_uncorrelated_http_rejection && error.id.is_none() && \
      error.error.code == LEGACY_HTTP_PREVALIDATION_ERROR_CODE => { \
      has_legacy_fallback_evidence(&error.error.message) } _ => \
      false, };" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 509; end_line = 519;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match body[\"method\"].as_str() { \
      Some(\"initialize\") => json!({ \"protocolVersion\": \
      body[\"params\"][\"protocolVersion\"], \"capabilities\": \
      {\"tools\": {}}, \"serverInfo\": {\"name\": \
      \"reconnect-test\", \"version\": \"1\"}, }), \
      Some(\"tools/call\") => json!({ \"content\": [], \
      \"structuredContent\": {\"echo\": \"after reconnect\"}, }), _ \
      => return ResponseTemplate::new(202), };" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 76; end_line = 80;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let response = match &result { \
      RedirectResponse::Buffered(response) | \
      RedirectResponse::Streaming(response, _) => { response } };" };
  { source = "rmcp-client/src/http_headers.rs"; line = 177; end_line = 184;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let headers = match deadline { Some(deadline) => \
      tokio::time::timeout_at(deadline, self.provider.headers()) \
      .await .map_err(|_| { ExecServerError::HttpRequest(\"HTTP \
      request timed out\".to_string()) })??, None => \
      self.provider.headers().await?, };" };
  { source = "rmcp-client/src/http_headers.rs"; line = 259; end_line = 267;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let refreshed = match deadline { Some(deadline) => { \
      tokio::time::timeout_at(deadline, \
      self.provider.refresh(rejected.refresh_epoch)) .await .ok()? \
      .ok()? } None => \
      self.provider.refresh(rejected.refresh_epoch).await.ok()?, };" };
  { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 73; end_line = 83;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let server_access = match direction { Direction::ChildReads \
      => { client.read(true); PIPE_ACCESS_OUTBOUND } \
      Direction::ChildWrites => { client.access_mode(GENERIC_WRITE \
      | FILE_READ_ATTRIBUTES); PIPE_ACCESS_INBOUND } };" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 74; end_line = 89;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (id, modern) = match reply { \
      JsonRpcMessage::Response(response) => ( Some(&response.id), \
      matches!(response.result, ServerResult::DiscoverResult(_)), \
      ), JsonRpcMessage::Error(error) => ( error.id.as_ref(), \
      matches!( error.error.code, \
      ErrorCode::UNSUPPORTED_PROTOCOL_VERSION | \
      ErrorCode::HEADER_MISMATCH | \
      ErrorCode::MISSING_REQUIRED_CLIENT_CAPABILITY ), ), _ => \
      return false, };" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 174; end_line = 181;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let transport = match protocol_mode { McpProtocolMode::Legacy \
      => { \
      StdioTransport::Legacy(AsyncRwTransport::new(Box::new(stdout), \
      stdin)) } McpProtocolMode::V20260728 | \
      McpProtocolMode::DiscoverLocalStdio => { \
      StdioTransport::Modern(BoundedStdioTransport::new(stdin, \
      stdout, program_name)) } };" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 280; end_line = 285;
    kind = "ident-mut"; context = "after-semicolon"; terminator = "semicolon";
    text = "let mut message = match \
      self.discovery.as_ref().and_then(|probe| probe.retry_at) { \
      Some(retry_at) => tokio::time::timeout_at(retry_at, receive) \
      .await .unwrap_or_default(), None => receive.await, };" };
  { source = "rmcp-client/src/oauth.rs"; line = 294; end_line = 298;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let credentials = match result { Ok(credentials) => \
      credentials, Err(error) if oauth_store_is_contended(&error) \
      => return Ok(None), Err(error) => return Err(error), };" };
  { source = "rmcp-client/src/oauth.rs"; line = 748; end_line = 759;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let keyring_removed = match keyring_result { Ok(removed) => \
      removed, Err(error) => { warn!(\"failed to delete OAuth \
      tokens from keyring\"); match store_mode { \
      EnabledStoreMode::Auto | EnabledStoreMode::Keyring => { \
      return Err(error).context(\"failed to delete OAuth tokens \
      from keyring\"); } EnabledStoreMode::File => false, } } };" };
  { source = "rmcp-client/src/oauth.rs"; line = 917; end_line = 920;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = match self.inner.credential_store.backend { \
      resolved_store::Backend::File => \
      normalized_file_oauth_credentials(expected.as_ref()), \
      resolved_store::Backend::Keyring(_) => expected, };" };
  { source = "rmcp-client/src/oauth.rs"; line = 973; end_line = 1037;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let updated_grant = match maybe_credentials { \
      Some(credentials) => { let mut last_credentials = \
      self.inner.last_credentials.lock().await; let mut \
      new_token_response = \
      WrappedOAuthTokenResponse(credentials.clone()); let \
      same_token = last_credentials .as_ref() .map(|previous| \
      previous.token_response == new_token_response) \
      .unwrap_or(false); let expires_at = if same_token { \
      last_credentials .as_ref() .and_then(|previous| \
      previous.expires_at) } else { \
      compute_expires_at_millis(&credentials) }; let \
      previous_scopes = last_credentials .as_ref() \
      .filter(|previous| previous.client_id == client_id) \
      .and_then(|previous| previous.token_response.0.scopes()); let \
      scopes_changed = credentials.scopes() != previous_scopes; if \
      credentials.scopes().is_none() { \
      new_token_response.0.set_scopes(previous_scopes.cloned()); } \
      let stored = StoredOAuthTokens { server_name: \
      self.inner.refreshed_server_name(last_credentials.as_ref()), \
      url: self.inner.url.clone(), issuer: last_credentials \
      .as_ref() .and_then(|previous| previous.issuer.clone()), \
      client_id, token_response: new_token_response, expires_at, }; \
      let updated_grant = scopes_changed.then(|| stored.clone()); \
      if last_credentials.as_ref() != Some(&stored) { \
      self.inner.credential_store.save_with_refresh_telemetry( \
      &DefaultKeyringStore, &self.inner.server_name, \
      last_credentials.as_ref(), &stored, refresh_task, )?; \
      *last_credentials = Some(stored); } updated_grant } None => { \
      let mut last_credentials = \
      self.inner.last_credentials.lock().await; if \
      last_credentials.take().is_some() && let Err(error) = \
      self.inner.credential_store.delete( &DefaultKeyringStore, \
      &self.inner.server_name, &self.inner.url, ) { warn!( \
      server_name = %self.inner.server_name, error = %error, \
      \"failed to remove MCP OAuth credentials from the resolved \
      store\" ); } None } };" };
  { source = "rmcp-client/src/oauth.rs"; line = 1193; end_line = 1196;
    kind = "ident-mut"; context = "after-semicolon"; terminator = "semicolon";
    text = "let mut store = match read_fallback_file_unlocked()? { \
      Some(store) => store, None => return Ok(false), };" };
  { source = "rmcp-client/src/oauth.rs"; line = 1319; end_line = 1328;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let contents = match fs::read_to_string(&path) { Ok(contents) \
      => contents, Err(err) if err.kind() == ErrorKind::NotFound => \
      return Ok(None), Err(err) => { return \
      Err(err).context(format!( \"failed to read credentials file \
      at {}\", path.display() )); } };" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 457; end_line = 460;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let guard = match &self.held_refresh_guard { Some(guard) => \
      Arc::clone(guard), None => \
      self.acquire_transaction_guard().await?, };" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 122; end_line = 125;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let version = match versions.current()? { Some(version) => \
      version, None => versions.replace()?, };" };
  { source = "rmcp-client/src/oauth/enterprise_generation.rs"; line = 40; end_line = 43;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let suffix = match kind { \
      EnterpriseOAuthGenerationKind::LoginAttempt => \
      \"enterprise-generation\", \
      EnterpriseOAuthGenerationKind::Credential => \
      \"enterprise-credential-version\", };" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 195; end_line = 246;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let refreshed = match timeout(refresh_request_timeout, \
      guard.refresh_token()).await { Ok(Ok(token_response)) => { \
      debug!(\"received refreshed MCP OAuth credentials from the \
      provider\"); refreshed_tokens(token_response, &latest, \
      &self.inner) } Ok(Err(error @ \
      AuthError::TokenRefreshRejected(_))) => { warn!( error = \
      %error, \"MCP OAuth refresh token was rejected; \
      reauthorization required\" ); return \
      Err(AuthError::AuthorizationRequired).with_context(|| { \
      format!( \"failed to refresh OAuth tokens for server {}: \
      {error}\", self.inner.server_name ) }); } Ok(Err(error)) => { \
      warn!( error = %error, \"MCP OAuth provider refresh failed\" \
      ); let error = Error::new(error).context(format!( \"failed to \
      refresh OAuth tokens for server {}\", self.inner.server_name \
      )); return self .recover_after_failed_refresh(keyring_store, \
      &mut guard, &latest, error) .await; } Err(_) => { if let \
      Some(metrics) = codex_otel::global() { let _ = \
      metrics.counter(\"codex.mcp.oauth.refresh_timeout\", 1, &[]); \
      } \
      crate::oauth_refresh_telemetry::event(tokio::task::try_id(), \
      \"refresh_timeout\"); warn!( timeout_ms = \
      refresh_request_timeout.as_millis(), \"MCP OAuth provider \
      refresh timed out; the outcome is unknown and a later \
      serialized retry is permitted\" ); let error = \
      anyhow::anyhow!( \"timed out after \
      {refresh_request_timeout:?} refreshing OAuth tokens for \
      server {}\", self.inner.server_name ); return self \
      .recover_after_failed_refresh(keyring_store, &mut guard, \
      &latest, error) .await; } };" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 199; end_line = 234;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match self.backend { Backend::File => { let mut \
      save = telemetry::resolved(self, Operation::Save); let result \
      = self.originator.sync_scope(|| { let _store_lock = \
      OAuthStoreLock::acquire_for_write( OAuthStore::File, \
      OAuthStoreWriteOperation::Save, )?; let (key, current) = \
      load_oauth_tokens_from_file_with_lock_held(server_name, \
      &tokens.url)? .ok_or(AuthError::AuthorizationRequired)?; if \
      normalized_oauth_credentials(Some(&current)) != \
      normalized_file_oauth_credentials(expected) { return \
      Err(AuthError::AuthorizationRequired.into()); } let mut store \
      = read_fallback_file_unlocked()?.context(\"OAuth file \
      disappeared\")?; let entry = store .get_mut(&key) \
      .context(\"OAuth file entry disappeared\")?; *entry = \
      FallbackTokenEntry { server_name: current.server_name, \
      server_url: current.url, executor_owned: \
      entry.executor_owned, ..FallbackTokenEntry::from(tokens) }; \
      write_fallback_file(&store) }); \
      save.record_save_attempt(Store::File, &result); result } \
      Backend::Keyring(_) => self.save(keyring_store, server_name, \
      tokens), };" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 316; end_line = 340;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match self.backend { Backend::File => { let mut \
      store = read_fallback_file_unlocked()?.context(\"OAuth file \
      disappeared\")?; let key = file_key.context(\"missing loaded \
      OAuth file key\")?; store .get_mut(&key) .context(\"OAuth \
      file entry disappeared\")? .refresh_token = None; \
      write_fallback_file(&store) } \
      Backend::Keyring(AuthKeyringBackendKind::Secrets) => { let \
      serialized = serde_json::to_string(&retired).context(\"failed \
      to serialize OAuth tokens\")?; \
      save_oauth_tokens_to_secrets_keyring_with_lock_held( \
      keyring_store, server_name, &retired, &serialized, ) } \
      Backend::Keyring(AuthKeyringBackendKind::Direct) => { \
      save_oauth_tokens_to_direct_keyring(keyring_store, \
      server_name, &retired) } };" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 46; end_line = 49;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let credentials = match self { Self::Legacy(persistor) => \
      persistor.stored_credentials().await, Self::Coordinated { \
      store, .. } => store.stored_credentials().await, };" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 102; end_line = 119;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (mut manager, credential_guard) = match self { \
      Self::Legacy(persistor) => { if matches!(&operation, \
      AccessTokenOperation::Get) { let manager = \
      Arc::clone(self.authorization_manager()).lock_owned().await; \
      if let Some(token) = \
      persistor.fresh_access_token(&manager).await? { return \
      Ok(token); } } let credential_guard = \
      persistor.acquire_persistence_guard().await?; let manager = \
      Arc::clone(self.authorization_manager()).lock_owned().await; \
      (manager, Some(credential_guard)) } Self::Coordinated { .. } \
      => ( \
      Arc::clone(self.authorization_manager()).lock_owned().await, \
      None, ), };" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 122; end_line = 148;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let result = match (&runtime, operation) { (Self::Coordinated \
      { store, .. }, operation) => { store.access_token(&mut \
      manager, operation).await } (Self::Legacy(_), \
      AccessTokenOperation::Get) => \
      manager.get_access_token().await, ( Self::Legacy(_), \
      AccessTokenOperation::Refresh { rejected_access_token, }, ) \
      => { let (_client_id, credentials) = \
      manager.get_credentials().await?; let current_access_token = \
      credentials .ok_or(AuthError::AuthorizationRequired)? \
      .access_token() .secret() .to_string(); if \
      current_access_token != rejected_access_token { \
      manager.get_access_token().await } else { manager \
      .refresh_token() .await .map(|tokens| \
      tokens.access_token().secret().to_string()) } } };" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 149; end_line = 154;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let token = match result { \
      Err(AuthError::TokenRefreshRejected(_)) => { return \
      Err(AuthError::AuthorizationRequired); } result => result?, \
      };" };
  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 189; end_line = 192;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let result = match mode { OAuthStoreLockMode::Shared => \
      file.try_lock_shared(), OAuthStoreLockMode::Exclusive(_) => \
      file.try_lock(), };" };
  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 233; end_line = 242;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let outcome = match &result { Ok(_) => \"acquired\", \
      Err(OAuthStoreLockFailure::Timeout { .. }) => \"timeout\", \
      Err( OAuthStoreLockFailure::CodexHome { .. } | \
      OAuthStoreLockFailure::CreateDir { .. } | \
      OAuthStoreLockFailure::Open { .. } | \
      OAuthStoreLockFailure::Lock { .. }, ) => \"error\", };" };
  { source = "rmcp-client/src/oauth/telemetry.rs"; line = 26; end_line = 31;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let lock = match \
      current.downcast_ref::<OAuthKeyringLoadError>() { \
      Some(OAuthKeyringLoadError::StoreLock(lock)) => Some(lock), \
      Some(OAuthKeyringLoadError::Backend(_)) | None => { \
      current.downcast_ref::<OAuthStoreLockFailure>() } };" };
  { source = "rmcp-client/src/oauth/test_support.rs"; line = 128; end_line = 137;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let outcome = match self .release .lock() \
      .unwrap_or_else(PoisonError::into_inner) \
      .recv_timeout(REREAD_TEST_TIMEOUT) { Ok(outcome) => outcome, \
      Err(mpsc::RecvTimeoutError::Disconnected) => \
      ReadOutcome::Stored, Err(mpsc::RecvTimeoutError::Timeout) => \
      panic!(\"credential reread gate timed out\"), };" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 369; end_line = 372;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_durable = match kind { \
      AuthKeyringBackendKind::Direct => &initial, \
      AuthKeyringBackendKind::Secrets => &retired, };" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 585; end_line = 588;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let live_credentials = match &first { \
      OAuthRuntime::Legacy(persistor) => \
      persistor.stored_credentials().await, \
      OAuthRuntime::Coordinated { store, .. } => \
      store.stored_credentials().await, };" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1454; end_line = 1457;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = match &runtime { \
      OAuthRuntime::Legacy(persistor) => \
      &persistor.inner.authorization_manager, \
      OAuthRuntime::Coordinated { auth_manager, .. } => \
      auth_manager, };" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 222; end_line = 232;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let error = match OAuthStoreLock::acquire_in_with_mode( \
      env.path(), OAuthStore::File, Duration::from_millis( 100), \
      OAuthStoreLockMode::Exclusive(OAuthStoreWriteOperation::Save), \
      ) { Ok(_) => { anyhow::bail!(\"live holder process should \
      keep the OAuth store lock unavailable\") } Err(error) => \
      error, };" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 262; end_line = 265;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let ready_file = match \
      std::env::var_os(LOCK_HOLDER_READY_PATH_ENV) { Some(path) => \
      std::path::PathBuf::from(path), None => return Ok(()), };" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 511; end_line = 519;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let writer_error = match \
      OAuthStoreLock::acquire_in_with_mode( env.path(), store, \
      Duration::from_millis( 100), \
      OAuthStoreLockMode::Exclusive(OAuthStoreWriteOperation::Save), \
      ) { Ok(_) => anyhow::bail!(\"an active OAuth store reader \
      must exclude writers\"), Err(error) => error, };" };
  { source = "rmcp-client/src/oauth/transport.rs"; line = 48; end_line = 55;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let auth_token = match auth_token { None => match \
      self.runtime.get_access_token().await { Ok(token) => \
      Some(token), Err(AuthError::AuthorizationRequired) => None, \
      Err(error) => return Err(error.into()), }, token => token, };" };
  { source = "rmcp-client/src/oauth/transport.rs"; line = 61; end_line = 66;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let refreshed = match \
      self.http_client.recovery_cleanup().filter(|cleanup| { \
      session_id.is_some_and(|session_id| \
      cleanup.tracks(session_id)) }) { Some(cleanup) => \
      cleanup.refresh(&self.runtime, &sent_token).await, None => \
      self.runtime.refresh_access_token(&sent_token).await, };" };
  { source = "rmcp-client/src/oauth/transport.rs"; line = 141; end_line = 144;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let token = match auth_token { Some(token) => Some(token), \
      None => self.runtime.cleanup_access_token().await, };" };
  { source = "rmcp-client/src/oauth_client_registration.rs"; line = 89; end_line = 107;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let offer_cimd = match client_registration { \
      McpOAuthClientRegistration::Auto => { cimd_advertised && \
      native_redirect_supported && public_client_auth_supported } \
      McpOAuthClientRegistration::Cimd => { if !cimd_advertised || \
      !public_client_auth_supported { bail!( \"MCP authorization \
      server does not advertise CIMD with token endpoint auth \
      method `none`\" ); } if !native_redirect_supported { bail!( \
      \"MCP OAuth CIMD requires an ephemeral loopback callback at \
      `{expected_callback_path}`\" ); } true } \
      McpOAuthClientRegistration::Dcr => false, };" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 153; end_line = 158;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout = match self.timeout { \
      OAuthDiscoveryTimeout::Requested => timeout, \
      OAuthDiscoveryTimeout::Capped(cap) => { \
      Some(timeout.map_or(cap, |timeout| timeout.min(cap))) } };" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 224; end_line = 232;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let redirect_policy = match redirect_policy { \
      OAuthHttpRedirectPolicy::Follow => \
      HttpRedirectPolicy::Follow, OAuthHttpRedirectPolicy::Stop => \
      HttpRedirectPolicy::Stop, _ => { return \
      Err(oauth_http_client_error( \
      OAuthHttpClientAdapterError::UnsupportedRedirectPolicy, )); } \
      };" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 277; end_line = 282;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout = match self.timeout { \
      OAuthDiscoveryTimeout::Requested => timeout, \
      OAuthDiscoveryTimeout::Capped(max_timeout) => { \
      Some(timeout.map_or(max_timeout, |timeout| \
      timeout.min(max_timeout))) } };" };
  { source = "rmcp-client/src/ordered_byte_transport.rs"; line = 44; end_line = 48;
    kind = "ident"; context = "block-head"; terminator = "method-chain";
    text = "let _permit = match acquired { Some(result) => result, None \
      => acquire.await, } .map_err(io::Error::other)?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 297; end_line = 326;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let source = match error { AuthError::DiscoveryRequestFailed \
      { source, .. } => source, \
      AuthError::ProtectedResourceMetadataInvalid { reason, .. } => \
      { let message = match reason.as_ref() { \
      ProtectedResourceMetadataInvalidReason::MissingResource => \
      \"missing resource field\", \
      ProtectedResourceMetadataInvalidReason::ResourceNotAUrl { .. \
      } => { \"invalid resource URL\" } \
      ProtectedResourceMetadataInvalidReason::ResourceHasFragment { \
      .. } => { \"resource URL contains a fragment\" } \
      ProtectedResourceMetadataInvalidReason::ResourceMismatch { .. \
      } => { \"resource mismatch\" } _ => \"invalid document\", }; \
      return anyhow!(\"Invalid OAuth protected resource metadata: \
      {message}\"); } AuthError::AuthorizationServersUnavailable { \
      .. } => { return anyhow!(\"No advertised OAuth authorization \
      server published usable metadata\"); } \
      AuthError::AuthorizationServerMismatch { .. } => { return \
      anyhow!(\"Authorization server issuer mismatch\"); } \
      AuthError::AuthorizationServerMissingIssuer { .. } => { \
      return anyhow!(\"Authorization server response missing \
      required issuer\"); } other => return other.into(), };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 301; end_line = 313;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let message = match reason.as_ref() { \
      ProtectedResourceMetadataInvalidReason::MissingResource => \
      \"missing resource field\", \
      ProtectedResourceMetadataInvalidReason::ResourceNotAUrl { .. \
      } => { \"invalid resource URL\" } \
      ProtectedResourceMetadataInvalidReason::ResourceHasFragment { \
      .. } => { \"resource URL contains a fragment\" } \
      ProtectedResourceMetadataInvalidReason::ResourceMismatch { .. \
      } => { \"resource mismatch\" } _ => \"invalid document\", };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 331; end_line = 366;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let reason = match source.downcast_ref::<ExecServerError>() { \
      Some( ExecServerError::RpcTimedOut { .. } | \
      ExecServerError::WebSocketConnectTimeout { .. }, ) => \
      \"executor request timed out\".to_string(), \
      Some(ExecServerError::ApplicationNetworkPolicy(denial)) => \
      denial.to_string(), \
      Some(ExecServerError::HttpRequest(message)) if *message == \
      format!(\"http/request failed: {}\", \
      NetworkPolicyDenied::Destination) => { \
      NetworkPolicyDenied::Destination.to_string() } Some(_) => \
      \"HTTP transport error\".to_string(), None => { let detail = \
      source.to_string(); if let Some(status) = detail \
      .strip_prefix(\"unexpected HTTP status \") .and_then(|s| \
      s.split_ascii_whitespace().next()) .and_then(|code| \
      code.parse::<StatusCode>().ok()) { format!(\"HTTP {status}\") \
      } else if detail.starts_with(\"OAuth request exceeded \") && \
      detail.ends_with(\" redirects\") { \"redirect limit \
      exceeded\".to_string() } else if detail .starts_with(\"OAuth \
      discovery redirect to non-same-origin URL rejected:\") { \
      \"cross-origin redirect rejected\".to_string() } else { \
      \"HTTP transport error\".to_string() } } };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 605; end_line = 610;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let ip = match url.host()? { Host::Ipv4(ip) => \
      IpAddr::V4(ip), Host::Ipv6(ip) => IpAddr::V6(ip), \
      Host::Domain(host) => host.parse().ok()?, };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 917; end_line = 924;
    kind = "struct"; context = "block-head"; terminator = "semicolon";
    text = "let OauthCallbackResult { code, state: csrf_state, issuer, } \
      = match callback { CallbackResult::Success(callback) => \
      callback, CallbackResult::Error(error) => return \
      Err(anyhow!(error)), };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1462; end_line = 1466;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let callback_issuer = match callback_issuer { \
      Some(\"matching\") => Some(authorization_issuer.as_str()), \
      Some(_) => Some(\"https://unexpected.example\"), None => \
      None, };" };
  { source = "rmcp-client/src/request_hook.rs"; line = 218; end_line = 225;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let entry = match edit { MetadataEdit::Set { .. } => object \
      .entry(key.clone()) .or_insert_with(|| \
      Value::Object(Default::default())), MetadataEdit::Remove { .. \
      } => { object.get_mut(key).context(\"Missing MCP metadata \
      parent\")? } };" };
  { source = "rmcp-client/src/request_input.rs"; line = 87; end_line = 92;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let guard = match (&response, tasks) { \
      (ServerResult::CreateTaskResult(result), Some(tasks)) => { \
      Some(tasks.cancel_on_drop(&result.task)) } _ => None, };" };
  { source = "rmcp-client/src/request_input.rs"; line = 95; end_line = 98;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let response = match &scope { Some(scope) => \
      scope.scope(send).await, None => send.await, };" };
  { source = "rmcp-client/src/request_input.rs"; line = 117; end_line = 129;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let input = match result { \
      ServerResult::InputRequiredResult(result) => { \
      serde_json::to_value(result).map_err(|_| invalid(\"invalid \
      MCP input request\"))? } ServerResult::CustomResult(result) \
      if result.0.get(\"resultType\").and_then(Value::as_str) == \
      Some(\"input_required\") => { result.0 } result => return \
      Ok((result, guard)), };" };
  { source = "rmcp-client/src/request_input.rs"; line = 268; end_line = 285;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (result_type, meta) = match result { \
      ServerResult::CallToolResult(result) => return Ok(result), \
      ServerResult::EmptyResult(_) => (None, None), \
      ServerResult::TaskAckResult(ack) => (Some(ack.result_type), \
      ack.meta), \
      ServerResult::CustomResult(CustomResult(Value::Object(mut \
      fields))) if \
      fields.get(\"_meta\").is_some_and(Value::is_object) => { if \
      fields.get(\"content\").is_none_or(Value::is_null) { \
      fields.insert(\"content\".to_string(), \
      Value::Array(Vec::new())); } return \
      serde_json::from_value(Value::Object(fields)) .map_err(|_| \
      ServiceError::UnexpectedResponse); } _ => return \
      Err(ServiceError::UnexpectedResponse), };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 467; end_line = 472;
    kind = "ident-typed"; context = "block-head"; terminator = "semicolon";
    text = "let meta: &mut serde_json::Map<String, Value> = match self { \
      Self::Mcp(request) => request.meta_mut().as_mut()?, \
      Self::OpenAiForm { meta, .. } | Self::OpenAiElicitationForm { \
      meta, .. } | Self::UserVerification { meta, .. } => \
      meta.as_mut()?.as_object_mut()?, };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 714; end_line = 719;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let requested_stdio_version = match protocol_mode { \
      McpProtocolMode::Legacy => None, McpProtocolMode::V20260728 | \
      McpProtocolMode::DiscoverLocalStdio => env .as_mut() \
      .and_then(|env| \
      env.remove(OsStr::new(\"CODEX_MCP_PROTOCOL_VERSION\"))), };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 735; end_line = 741;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let stdio_process = match &transport { \
      PendingTransport::Stdio { transport } => \
      Some(transport.process_slot()), PendingTransport::ByteStream \
      { .. } | PendingTransport::StreamableHttp { .. } | \
      PendingTransport::StreamableHttpWithOAuth { .. } | \
      PendingTransport::StreamableHttpWithAccessTokenOnly { .. } => \
      None, };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1350; end_line = 1358;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let arguments = match arguments { Some(Value::Object(map)) => \
      Some(map), Some(other) => { return Err(anyhow!( \"MCP tool \
      arguments must be a JSON object, got {other}\" )); } None => \
      None, };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1375; end_line = 1378;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (initial_timeout, follow_up_timeout) = match timeout { \
      ToolCallTimeout::Overall(duration) => (duration, None), \
      ToolCallTimeout::PerRequest { initial, follow_up } => \
      (Some(initial), Some(follow_up)), };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1380; end_line = 1508;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match self \
      .run_service_operation_with_pause_state( \"tools/call\", \
      initial_timeout, pause_state.clone(), move |session| { let \
      service = Arc::clone(&session.service); let oauth = \
      session.oauth.clone(); let rmcp_params = rmcp_params.clone(); \
      let send_elicitation = send_elicitation.clone(); let \
      pause_state = pause_state.clone(); async move { let meta = \
      (|| { let info = service .peer() .peer_info() .context(\"MCP \
      session has no negotiated server capabilities\")?; let mut \
      meta = match meta_for_session(&info.capabilities)? { \
      Some(Value::Object(map)) => \
      Some(RequestMetaObject::from(map)), Some(other) => { return \
      Err(anyhow!( \"MCP tool request _meta must be a JSON object, \
      got {other}\" )); } None => None, }; \
      self.apply_read_only_tools_meta(&mut meta); \
      Ok(crate::trace_context::with_current_trace(meta)) })(); let \
      mut meta = match meta { Ok(meta) => meta, Err(error) => \
      return Ok(Err(error)), }; let modern_session = \
      requested_modern && \
      service.peer().peer_info().is_some_and(|info| { \
      info.protocol_version == ProtocolVersion::V_2026_07_28 }); if \
      !modern_session && send_elicitation.is_some() { return \
      Err(ServiceError::McpError(rmcp::ErrorData::invalid_request( \
      \"request-scoped MCP inputs require protocol 2026-07-28\", \
      None, ))); } let mut request = \
      rmcp::model::CallToolRequest::new(rmcp_params); let task_meta \
      = if modern_session { meta.clone() } else { None }; if let \
      Some(hook) = self.request_hook() { let edits = prepared \
      .get_or_try_init(|| { hook.prepare( \"tools/call\", \
      Some(&request.params.name), meta.as_ref(), ) }) .await; let \
      edits = match edits { Ok(edits) => edits, Err(error) => \
      return Ok(Err(error)), }; if let Err(error) = \
      edits.apply_meta(&mut meta) { return Ok(Err(error)); } \
      request.extensions.insert(Arc::clone(edits)); } { let \
      admission = \
      admit.lock().unwrap_or_else(PoisonError::into_inner); let \
      check = \
      admission.as_ref().ok_or(ServiceError::UnexpectedResponse)?; \
      if let Err(error) = check() { return Ok(Err(error)); } } if \
      modern_session { request.params.meta = meta; let \
      input_service = send_elicitation .map(|sender| \
      service.service().for_request(sender, pause_state)); let \
      inputs = input_service.unwrap_or_else(|| \
      service.service().clone()); let response = \
      crate::tool_task::call(service, inputs, request, task_meta, \
      oauth) .await?; if matches!(&response, \
      ToolResponse::Pending(_)) { \
      admit.lock().unwrap_or_else(PoisonError::into_inner).take(); \
      } return match (follow_up_timeout, response) { (None, \
      ToolResponse::Pending(task)) => { Ok(task .finish( None, \
      shutdown, on_progress) .await .map(ToolResponse::Complete)) } \
      (_, response) => Ok(Ok(response)), }; } let mut options = \
      rmcp::service::PeerRequestOptions::no_options(); options.meta \
      = meta; let result = RequestCancellation::OnDrop .send( \
      service.peer(), ClientRequest::CallToolRequest(request), \
      options, ) .await?; \
      crate::request_input::complete_tool_result(result) \
      .map(ToolResponse::Complete) .map(Ok) } .boxed() }, ) .await \
      { Ok(Ok(result)) => { let result = match result { \
      ToolResponse::Complete(result) => Ok(result), \
      ToolResponse::Pending(task) => { \
      task.finish(follow_up_timeout, shutdown, on_progress).await } \
      }; self.persist_oauth_tokens().await; result } Ok(Err(error)) \
      | Err(error) => Err(error), };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1399; end_line = 1407;
    kind = "ident-mut"; context = "after-semicolon"; terminator = "semicolon";
    text = "let mut meta = match meta_for_session(&info.capabilities)? { \
      Some(Value::Object(map)) => \
      Some(RequestMetaObject::from(map)), Some(other) => { return \
      Err(anyhow!( \"MCP tool request _meta must be a JSON object, \
      got {other}\" )); } None => None, };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1411; end_line = 1414;
    kind = "ident-mut"; context = "after-semicolon"; terminator = "semicolon";
    text = "let mut meta = match meta { Ok(meta) => meta, Err(error) => \
      return Ok(Err(error)), };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1439; end_line = 1442;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let edits = match edits { Ok(edits) => edits, Err(error) => \
      return Ok(Err(error)), };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1498; end_line = 1503;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let result = match result { ToolResponse::Complete(result) => \
      Ok(result), ToolResponse::Pending(task) => { \
      task.finish(follow_up_timeout, shutdown, on_progress).await } \
      };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1715; end_line = 1718;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let process = match &self.stdio_process { Some(slot) => \
      Some(slot.lock().await.close()), None => None, };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2009; end_line = 2087;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (transport, oauth_runtime, handshake_cleanup, rejection) \
      = match pending_transport { PendingTransport::ByteStream { \
      transport } => ( client_service() .serve_with_lifecycle( \
      track_tool_list_changes( OrderedByteTransport::new( \
      IntoTransport::<RoleClient, _, _>::into_transport(transport), \
      ), Arc::clone(&self.tool_list_revision), ), lifecycle, ) \
      .boxed(), None, None, None, ), PendingTransport::Stdio { mut \
      transport } => { if transport.protocol_mode() == \
      McpProtocolMode::DiscoverLocalStdio { discovery = transport \
      .watch_discovery(timeout) .map(|reply| (reply, \
      transport.process_ref())); } let lifecycle = \
      transport.protocol_mode().client_lifecycle(); \
      (connect_stdio(*transport, lifecycle), None, None, None) } \
      PendingTransport::StreamableHttp { transport, \
      handshake_cleanup, handshake_rejection, } => ( \
      serve_http_transport( client_service(), \
      capture_event_notifications(transport), \
      Arc::clone(&self.tool_list_revision), lifecycle, \
      session_expired.clone(), ) .boxed(), None, handshake_cleanup, \
      handshake_rejection, ), \
      PendingTransport::StreamableHttpWithOAuth { transport, \
      oauth_runtime, handshake_cleanup, handshake_rejection, } => ( \
      serve_http_transport( client_service(), transport, \
      Arc::clone(&self.tool_list_revision), lifecycle, \
      session_expired.clone(), ) .boxed(), Some(oauth_runtime), \
      handshake_cleanup, handshake_rejection, ), \
      PendingTransport::StreamableHttpWithAccessTokenOnly { \
      transport, handshake_cleanup, handshake_rejection, } => ( \
      serve_http_transport( client_service(), transport, \
      Arc::clone(&self.tool_list_revision), lifecycle, \
      session_expired.clone(), ) .boxed(), None, handshake_cleanup, \
      handshake_rejection, ), };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2115; end_line = 2123;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let status = match &self.transport_recipe { \
      TransportRecipe::StreamableHttp { handshake, .. } => { \
      handshake .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) \
      .last_error_status } _ => None, };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2141; end_line = 2148;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let lifecycle = match fresh.protocol_mode() { \
      McpProtocolMode::DiscoverLocalStdio => { \
      rmcp::service::ClientLifecycleMode::Discover { \
      preferred_versions: vec![ProtocolVersion::V_2026_07_28], } } \
      mode => mode.client_lifecycle(), };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2160; end_line = 2183;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let service = match service_result { Ok(service) => service, \
      Err(error) => { if let Some(OAuthRuntime::Legacy(runtime)) = \
      oauth_runtime.as_ref() && let Err(persist_error) = \
      runtime.persist_if_needed().await { warn!( \"failed to \
      persist OAuth tokens after failed initialize: \
      {persist_error}\" ); } if let Some(handshake_cleanup) = \
      handshake_cleanup { let cleanup = handshake_cleanup.handle(); \
      drop(handshake_cleanup); match timeout.map(|limit| \
      limit.saturating_sub(started.elapsed())) { Some(remaining) if \
      !remaining.is_zero() => { let _ = time::timeout(remaining, \
      cleanup.wait_after_failure()).await; } Some(_) => {} None => \
      cleanup.wait_after_failure().await, } } return Err(error); } \
      };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2257; end_line = 2265;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let recovered = match timeout { Some(duration) => \
      time::timeout(duration, recovery).await.map_err(|_| { \
      ClientOperationError::Timeout { label: label.to_string(), \
      duration, } })?, None => recovery.await, };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2266; end_line = 2280;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let recovered = match recovered { Ok(recovered) => recovered, \
      Err(error) => { if let Some(duration) = timeout && \
      deadline.is_some_and(|deadline| Instant::now() >= deadline) { \
      return Err(ClientOperationError::Timeout { label: \
      label.to_string(), duration, } .into()); } return Err(error); \
      } };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2542; end_line = 2547;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let use_stored_access_token_only = match \
      validate_refresh_token_issuer(&metadata, &initial_tokens) { \
      Ok(()) => false, Err(_error) if \
      initial_tokens.access_token_is_usable_without_refresh() => \
      true, Err(error) => return Err(error), };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2555; end_line = 2567;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let coordinated_store = match oauth_refresh_mode { \
      McpOAuthRefreshMode::Coordinated if \
      !use_stored_access_token_only => { let store = \
      OAuthCredentialStore::new( initial_tokens.clone(), \
      credential_store, DefaultKeyringStore, oauth_config.cloned(), \
      ); manager.set_credential_store(store.clone()); Some(store) } \
      McpOAuthRefreshMode::Legacy | \
      McpOAuthRefreshMode::Coordinated => None, };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2596; end_line = 2609;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = match coordinated_store { Some(store) => \
      OAuthRuntime::Coordinated { auth_manager, store, }, None => \
      OAuthRuntime::Legacy(OAuthPersistor::new( \
      server_name.to_string(), url.to_string(), auth_manager, \
      credential_store, Some(initial_tokens), \
      oauth_config.cloned(), )), };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 501; end_line = 510;
    kind = "ident"; context = "after-attribute"; terminator = "semicolon";
    text = "let job = match \
      codex_utils_pty::JobObject::create_without_breakaway() { \
      Ok(job) => { command.prepare_suspended_spawn(&job); Some(job) \
      } Err(error) => { warn!(\"Windows MCP process job containment \
      unavailable: {error}\"); None } };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 522; end_line = 541;
    kind = "tuple"; context = "after-attribute"; terminator = "semicolon";
    text = "let (stdio, job) = match job { Some(job) => match stdio \
      .child .id() .ok_or_else(|| io::Error::other(\"missing \
      suspended MCP server process id\")) .and_then(|process_id| \
      job.assign_and_resume_process(process_id)) { Ok(Some(root)) \
      => (stdio, Some((job, root))), Ok(None) => (stdio, None), \
      Err(error) => { warn!( \"Windows MCP process job containment \
      failed; retrying without it: {error}\" ); drop(stdio); \
      drop(job); (local_stdio_io::spawn(build_command())?, None) } \
      }, None => (stdio, None), };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 559; end_line = 573;
    kind = "ident"; context = "after-attribute"; terminator = "semicolon";
    text = "let terminator = match job { Some((job, root)) => \
      Some(LocalProcessTerminator::Job { job, discovery_root: \
      wait_for_cleanup.then_some(root), }), None => \
      process_id.and_then(|process_id| { match \
      codex_utils_pty::JobObject::open_process_handle(process_id) { \
      Ok(handle) => Some(LocalProcessTerminator::Process(handle)), \
      Err(error) => { warn!(\"Windows MCP process handle \
      unavailable: {error}\"); None } } }), };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 663; end_line = 670;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let term_grace = match reason { StdioTermination::Restart => \
      { sleep(RESTART_DRAIN_GRACE_PERIOD); \
      RESTART_DRAIN_GRACE_PERIOD } StdioTermination::Shutdown => \
      PROCESS_GROUP_TERM_GRACE_PERIOD, };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 740; end_line = 745;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let result = match self { Self::Job { job, .. } => \
      job.terminate(), Self::Process(process_handle) => { \
      codex_utils_pty::JobObject::terminate_process_handle(process_handle) \
      } };" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 65; end_line = 72;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let handshake = match &self.transport_recipe { \
      TransportRecipe::StreamableHttp { handshake, .. } => { \
      Some(HttpHandshakeGuard(handshake)) } \
      TransportRecipe::InProcess { .. } | \
      TransportRecipe::ParentSocket(_) | TransportRecipe::Stdio { \
      .. } => None, };" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 105; end_line = 111;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let error = match self .connect_pending_transport(transport, \
      initialize_context, attempt_timeout) .await { Ok(result) => \
      return Ok(result), Err(error) => error, };" };
  { source = "rmcp-client/src/tool_input_tests.rs"; line = 74; end_line = 82;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let params = match mode { \"form\" => json!({ \"mode\": mode, \
      \"message\": \"Confirm\", \"requestedSchema\": {\"type\": \
      \"object\", \"properties\": {}}, }), _ => json!({ \"mode\": \
      mode, \"title\": \"Verify\", \"description\": \"\", \
      \"challenge\": \"AQID\", }), };" };
  { source = "rmcp-client/src/tool_task.rs"; line = 86; end_line = 103;
    kind = "tuple"; context = "after-close-brace"; terminator = "semicolon";
    text = "let (task, cancellation) = match request_input::request( \
      &service, &inputs, ClientRequest::CallToolRequest(request), \
      RequestCancellation::OnDrop, supports_tasks.then(|| \
      TaskOptions { service: Arc::clone(&service), meta: \
      meta.clone(), caps: caps.clone(), }), ) .await? { \
      (ServerResult::CreateTaskResult(result), Some(cancellation)) \
      => (result.task, cancellation), (result, _) => { return \
      request_input::complete_tool_result(result).map(ToolResponse::Complete); \
      } };" };
  { source = "rmcp-client/src/tool_task.rs"; line = 182; end_line = 186;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let fallback = match task.status { TaskStatus::Working => \
      \"Working\", TaskStatus::InputRequired => \"Waiting for \
      input\", _ => return, };" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 698; end_line = 701;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let error = match timeout(LIFECYCLE_TIMEOUT, recovery).await? \
      { Err(error) => error, Ok(_) => anyhow::bail!(\"recovery \
      unexpectedly survived shutdown\"), };" };
  { source = "rmcp-client/src/utils.rs"; line = 112; end_line = 118;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let header_name = match \
      HeaderName::from_bytes(name.as_bytes()) { Ok(name) => name, \
      Err(err) => { tracing::warn!(\"invalid HTTP header name \
      `{name}`: {err}\"); continue; } };" };
  { source = "rmcp-client/src/utils.rs"; line = 119; end_line = 125;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let header_value = match \
      HeaderValue::from_str(value.as_str()) { Ok(value) => value, \
      Err(err) => { tracing::warn!(\"invalid HTTP header value for \
      `{name}`: {err}\"); continue; } };" };
  { source = "rmcp-client/src/utils.rs"; line = 137; end_line = 143;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let header_name = match \
      HeaderName::from_bytes(name.as_bytes()) { Ok(name) => name, \
      Err(err) => { tracing::warn!(\"invalid HTTP header name \
      `{name}`: {err}\"); continue; } };" };
  { source = "rmcp-client/src/utils.rs"; line = 145; end_line = 153;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let header_value = match \
      HeaderValue::from_str(value.as_str()) { Ok(value) => value, \
      Err(err) => { tracing::warn!( \"invalid HTTP header value \
      read from {env_var} for `{name}`: {err}\" ); continue; } };" };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 193; end_line = 199;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (scheme, parameter) = match parameter_start { \
      Some(parameter_start) => ( &segment[..parameter_start], \
      parse_auth_param(&segment[parameter_start..]), ), None => \
      (segment, None), };" };
  { source = "rmcp-client/tests/foreign_stdio_cwd.rs"; line = 21; end_line = 24;
    kind = "ident-mut"; context = "block-head"; terminator = "semicolon";
    text = "let mut recorded_params = match self.params.lock() { \
      Ok(recorded_params) => recorded_params, Err(poisoned) => \
      poisoned.into_inner(), };" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 132; end_line = 139;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match body[\"method\"].as_str() { \
      Some(\"server/discover\") => return \
      modern_discover_response(&body), Some(\"initialize\") => \
      return legacy_initialize_response(&body), \
      Some(\"notifications/initialized\") => return \
      ResponseTemplate::new(202), Some(\"tools/list\") => \
      json!({\"resultType\": \"complete\", \"tools\": []}), \
      Some(\"tools/call\") => json!({\"resultType\": \"complete\", \
      \"content\": []}), other => panic!(\"unexpected request: \
      {other:?}\"), };" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 927; end_line = 933;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (status, error) = match body[\"method\"].as_str() { \
      Some(\"server/discover\") => (400, discovery_error.clone()), \
      Some(\"initialize\") => { (404, json!({\"code\": -32603, \
      \"message\": \"initialize failed\"})) } other => \
      panic!(\"unexpected request: {other:?}\"), };" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 86; end_line = 105;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let params = match mode { \"form\" => json!({ \"mode\": \
      \"form\", \"message\": \"Confirm the MCP request.\", \
      \"requestedSchema\": { \"type\": \"object\", \"properties\": \
      {\"confirmed\": {\"type\": \"boolean\"}}, \"required\": \
      [\"confirmed\"], }, \"_meta\": {\"inputContext\": \
      \"server-context\"}, }), \"url\" => json!({ \"mode\": \
      \"url\", \"message\": \"Approve the MCP request.\", \"url\": \
      \"https://example.test/approve\", \"elicitationId\": \
      \"approval-123\", \"_meta\": {\"inputContext\": \
      \"server-context\"}, }), other => panic!(\"unexpected \
      elicitation mode: {other}\"), };" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 159; end_line = 175;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let mode = match request { \
      ElicitRequestParams::FormElicitationParams { meta, .. } => { \
      assert_eq!( meta.and_then(|meta| \
      meta.get(\"inputContext\").cloned()), \
      Some(json!(\"server-context\")) ); \"form\" } \
      ElicitRequestParams::UrlElicitationParams { meta, .. } => { \
      assert_eq!( meta.and_then(|meta| \
      meta.get(\"inputContext\").cloned()), \
      Some(json!(\"server-context\")) ); \"url\" } _ => \
      anyhow::bail!(\"unsupported elicitation mode\"), };" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 317; end_line = 321;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let meta = match request { \
      ElicitRequestParams::FormElicitationParams { meta, .. } | \
      ElicitRequestParams::UrlElicitationParams { meta, .. } => \
      meta, _ => panic!(\"expected form or URL input\"), };" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 149; end_line = 181;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (resource_metadata_path, authorization_metadata_path) = \
      match metadata_delivery { MetadataDelivery::Direct => ( \
      \"/resource-metadata\", \
      \"/.well-known/oauth-authorization-server\", ), \
      MetadataDelivery::SameOriginRedirects => { \
      Mock::given(method(\"GET\")) \
      .and(path(\"/resource-metadata\")) \
      .and(header(\"authorization\", RESOURCE_AUTHORIZATION)) \
      .and(header(\"x-api-key\", RESOURCE_API_KEY)) \
      .and(header(\"user-agent\", RESOURCE_USER_AGENT)) \
      .respond_with( ResponseTemplate::new(302) \
      .insert_header(\"location\", \
      \"/redirected-resource-metadata\"), ) .expect(2) \
      .mount(&resource_server) .await; Mock::given(method(\"GET\")) \
      .and(path(\"/.well-known/oauth-authorization-server\")) \
      .respond_with( ResponseTemplate::new(302) \
      .insert_header(\"location\", \
      \"/redirected-authorization-metadata\"), ) .expect(2) \
      .mount(&authorization_server) .await; ( \
      \"/redirected-resource-metadata\", \
      \"/redirected-authorization-metadata\", ) } };" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 563; end_line = 576;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (issuer, expected_error) = match metadata_issuer { \
      AuthorizationMetadataIssuer::Missing => ( None, \"token \
      endpoint origin does not match the authorization server \
      origin\", ), AuthorizationMetadataIssuer::Mismatched => ( \
      Some(authorization_server.uri()), \"issuer does not match \
      authorization metadata origin\", ), \
      AuthorizationMetadataIssuer::Matching => ( \
      Some(resource_server.uri()), \"authorization endpoint origin \
      does not match the authorization server origin\", ), };" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 83; end_line = 98;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let handshake_timeout = match protocol_mode { \
      McpProtocolMode::DiscoverLocalStdio if server_mode == \
      \"legacy-slow\" => { Duration::from_secs(6) } \
      McpProtocolMode::DiscoverLocalStdio if matches!( server_mode, \
      \"legacy-ignore-initialize-after-discover\" | \
      \"legacy-delayed-init-first\" ) => { Duration::from_secs(2) } \
      McpProtocolMode::DiscoverLocalStdio => \
      Duration::from_secs(30), McpProtocolMode::Legacy | \
      McpProtocolMode::V20260728 => Duration::from_secs(5), };" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 33; end_line = 41;
    kind = "ident"; context = "after-attribute"; terminator = "semicolon";
    text = "let requests_ca_bundle = match source_dir.components().next() \
      { Some(std::path::Component::Prefix(prefix)) => match \
      prefix.kind() { std::path::Prefix::Disk(drive) | \
      std::path::Prefix::VerbatimDisk(drive) => { \
      format!(\"{}:certs\\\\custom-ca.pem\", char::from(drive)) } _ \
      => \"certs/custom-ca.pem\".to_string(), }, _ => \
      \"certs/custom-ca.pem\".to_string(), };" };
  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 95; end_line = 98;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let diagnostic = match &cleanup { Cleanup::Shutdown => \
      \"queued diagnostic before shutdown\", Cleanup::Drop => \
      \"queued diagnostic before drop\", };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 126; end_line = 147;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match body[\"method\"].as_str() { \
      Some(\"initialize\") => json!({ \"protocolVersion\": \
      body[\"params\"][\"protocolVersion\"], \"capabilities\": {}, \
      \"serverInfo\": {\"name\": \"oauth-tool-call-test\", \
      \"version\": \"1\"}, }), Some(\"notifications/initialized\") \
      => { return ResponseTemplate::new( 202); } \
      Some(\"tools/call\") => { if \
      request.headers.get(\"authorization\").unwrap() != \
      format!(\"Bearer {REFRESHED_ACCESS_TOKEN}\").as_str() { \
      return ResponseTemplate::new( 401).insert_header( \
      \"www-authenticate\", r#\"Bearer error=\"invalid_token\"\"#, \
      ); } json!({\"content\": [{\"type\": \"text\", \"text\": \
      \"refreshed\"}]}) } _ => return ResponseTemplate::new( 400), \
      };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 361; end_line = 381;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (server_url, mcp_path, authorization_metadata_path) = \
      match scenario { \
      OAuthStartupScenario::DirectAuthorizationMetadata | \
      OAuthStartupScenario::ClientSecretBasic | \
      OAuthStartupScenario::ClientSecretPost | \
      OAuthStartupScenario::GatewayHeadersHelper | \
      OAuthStartupScenario::SameOriginGatewayHeadersHelper => ( \
      resource_url.clone(), \"/mcp\", \
      \"/.well-known/oauth-authorization-server/mcp\", ), \
      OAuthStartupScenario::ProtectedResourceMetadata => ( \
      format!(\"{resource_url}/?oauth=initialize\"), \"/mcp/\", \
      \"/.well-known/oauth-authorization-server\", ), \
      OAuthStartupScenario::OidcMetadataAfter503 => ( \
      resource_url.clone(), \"/mcp\", \
      \"/mcp/.well-known/openid-configuration\", ), };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 423; end_line = 431;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let client_auth_method = match scenario { \
      OAuthStartupScenario::ClientSecretBasic => \
      Some(\"client_secret_basic\"), \
      OAuthStartupScenario::ClientSecretPost => \
      Some(\"client_secret_post\"), \
      OAuthStartupScenario::DirectAuthorizationMetadata | \
      OAuthStartupScenario::OidcMetadataAfter503 | \
      OAuthStartupScenario::GatewayHeadersHelper | \
      OAuthStartupScenario::SameOriginGatewayHeadersHelper | \
      OAuthStartupScenario::ProtectedResourceMetadata => None, };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 530; end_line = 535;
    kind = "ident-typed"; context = "block-head"; terminator = "semicolon";
    text = "let body: Value = match request.body_json() { Ok(body) => \
      body, Err(_) => { return \
      ResponseTemplate::new(400).set_body_string(\"invalid JSON-RPC \
      request\"); } };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1233; end_line = 1243;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let expires_at = match \
      std::env::var(CHILD_ACCESS_TOKEN_EXPIRY_ENV).as_deref() { \
      Ok(\"expired\") | Err(_) => Some(0), Ok(\"unexpired\") => { \
      let now = SystemTime::now() .duration_since(UNIX_EPOCH) \
      .unwrap_or_else(|_| Duration::from_secs(0)) .as_millis() as \
      u64; Some(now.saturating_add( 60_000)) } Ok(value) => \
      anyhow::bail!(\"unexpected access token expiry fixture: \
      {value}\"), };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1273; end_line = 1278;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let error = match client { Ok(client) => \
      initialize_client(&client) .await .expect_err(\"stored \
      refresh token must fail when startup cannot refresh \
      safely\"), Err(error) => error, };" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 173; end_line = 178;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let expires_in = match scenario.as_str() { \"unexpired\" | \
      \"startup-refreshable\" => Some(3600), \"early-malformed\" | \
      \"early-transient\" => Some(30), \"unknown-expiry\" => None, \
      _ => Some(0), };" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 179; end_line = 188;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let bootstrap_response = match scenario.as_str() { \
      \"startup-malformed\" => \
      ResponseTemplate::new(200).set_body_raw(\"{\", \
      \"application/json\"), \"startup-transient\" => { \
      ResponseTemplate::new(503).set_body_json(json!({\"error\": \
      \"temporarily_unavailable\"})) } _ => \
      ResponseTemplate::new(200).set_body_json(json!({ \
      \"access_token\": \"initial-token\", \"token_type\": \
      \"Bearer\", \"refresh_token\": \"refresh-token\", \
      \"expires_in\": expires_in, })), };" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 365; end_line = 378;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let refresh_response = match scenario.as_str() { \
      \"refreshable\" => \
      ResponseTemplate::new(200).set_body_json(json!({ \
      \"access_token\": \"renewed-token\", \"token_type\": \
      \"Bearer\", \"expires_in\": 3600, })), \"malformed\" | \
      \"early-malformed\" => { \
      ResponseTemplate::new(200).set_body_raw(\"{\", \
      \"application/json\") } \"transient\" | \"early-transient\" \
      => { \
      ResponseTemplate::new(503).set_body_json(json!({\"error\": \
      \"temporarily_unavailable\"})) } _ => \
      ResponseTemplate::new(400).set_body_json(json!({ \"error\": \
      \"invalid_grant\", \"error_description\": \"private provider \
      details\", })), };" };
]
