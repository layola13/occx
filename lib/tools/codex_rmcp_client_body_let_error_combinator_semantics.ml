(*
   Completeness deepening round 55 (2026-12-25, tools line):
   body-level remaining error-supplying combinator let
   bindings [let <pat> = <expr>.map_err(..)?;] /
   [.ok_or_else(..)?;] / [.ok_or(..)?;] (501 occurrences
   over 15 of the 18 owning crates; see
   codex_body_let_error_combinator_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies
   rmcp_client 105 occurrences (test-file 14; rmcp-client 105)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple]), tail_kind ([map_err] / [ok_or_else] /
   [ok_or]), context (what immediately precedes
   the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string
   literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order. ococ overlap: OCaml [Result.map_error] /
   [Option.to_result] supply the same error value but
   there is no method-tail combinator grammar or eager
   [ok_or] argument surface; registered only, no
   replacement.
*)

open Codex_body_let_error_combinator_semantics

let bodied_occurrences = 105

let all_occurrences : error_combinator_let list = [
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 75; end_line = 77;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let pending_call = pending_legacy_call .take() .ok_or_else(|| \
     anyhow::anyhow!(\"unexpected server-request response\"))?;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 691; end_line = 696;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = context .meta .0 .0 \
     .get(\"com.openai/codex-statusline-state\") .ok_or_else(|| \
     McpError::invalid_params(\"missing statusline state\", None))?;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 763; end_line = 767;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let id = request .params .as_ref() .and_then(|params| \
     params.get(\"leaseId\")) .ok_or_else(|| \
     McpError::invalid_params(\"missing lease ID\", None))?;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 772; end_line = 774;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let delay = delay .parse() .map_err(|_| \
     McpError::invalid_params(\"invalid lease delay\", None))?;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 821; end_line = 822;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let text = serde_json::from_str::<String>(text) .map_err(|error| \
     McpError::invalid_params(error.to_string(), None))?;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 845; end_line = 847;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let cwd = std::env::current_dir() .map(|path| \
     path.to_string_lossy().into_owned()) .map_err(|err| \
     McpError::internal_error(err.to_string(), None))?;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 851; end_line = 858;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let thread_id = context .meta .0 .get(\"threadId\") \
     .and_then(serde_json::Value::as_str) .ok_or_else(|| { \
     McpError::invalid_params(\"missing threadId \
     metadata\".to_string(), None) })?;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 884; end_line = 886;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let answer = responses[\"confirmation\"][\"content\"][\"answer\"] \
     .as_str() .ok_or_else(|| McpError::invalid_params(\"missing answer \
     text\", None))?;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 934; end_line = 939;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let data_url = std::env::var(\"MCP_TEST_IMAGE_DATA_URL\").map_err(\
     |_| { McpError::invalid_params( \"missing MCP_TEST_IMAGE_DATA_URL \
     env var for image tool\", None, ) })?;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 941; end_line = 946;
    pattern_kind = "tuple"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mime_type, data_b64) = \
     parse_data_url(&data_url).ok_or_else(|| { \
     McpError::invalid_params( format!(\"invalid data URL for image \
     tool: {data_url}\"), None, ) })?;" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 48; end_line = 53;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let stdin = self .stdin .try_lock() .map_err(io::Error::other)? \
     .take() .ok_or_else(|| io::Error::new(io::ErrorKind::BrokenPipe, \
     \"MCP stdin closed\"))?;" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 130; end_line = 130;
    pattern_kind = "mut-ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let mut message = serde_json::to_vec(&item).map_err(io::Error::oth\
     er)?;" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 133; end_line = 135;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdin = guard .as_mut() .ok_or_else(|| \
     io::Error::new(io::ErrorKind::BrokenPipe, \"MCP stdin closed\"))?;" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 184; end_line = 202;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = tokio::select! { biased; _ = ct.cancelled() => { \
     return Ok(ElicitationResponse { action: ElicitationAction::Cancel, \
     content: None, meta: user_verification.then(|| \
     crate::UserVerificationReason::Interrupted.into_meta()), }); } _ = \
     cancel_rx => { return Ok(ElicitationResponse { action: \
     ElicitationAction::Cancel, content: None, meta: \
     user_verification.then(|| \
     crate::UserVerificationReason::Interrupted.into_meta()), }); } \
     response = (self.send_elicitation)(id, request) => response, } \
     .map_err(|err| rmcp::ErrorData::internal_error(err.to_string(), \
     None))?;" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 358; end_line = 360;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let raw_params = request .params .ok_or_else(|| \
     rmcp::ErrorData::invalid_params(\"missing params\", None))?;" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 367; end_line = 370;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let params = request .params_as::<OpenAiFormRequestParams>() \
     .map_err(|err| rmcp::ErrorData::invalid_params(err.to_string(), \
     None))? .ok_or_else(|| rmcp::ErrorData::invalid_params(\"missing \
     params\", None))?;" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 381; end_line = 384;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let params = request \
     .params_as::<OpenAiElicitationRequestParams>() .map_err(|err| \
     rmcp::ErrorData::invalid_params(err.to_string(), None))? \
     .ok_or_else(|| rmcp::ErrorData::invalid_params(\"missing params\", \
     None))?;" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 79; end_line = 86;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client_id = request .mcp_client_id .filter(|value| \
     !value.trim().is_empty()) .ok_or_else(|| { anyhow!( \"ema_auth \
     requires the OAuth client ID registered with the MCP authorization \
     server\" ) })?;" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 103; end_line = 106;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = metadata .issuer .as_deref() .ok_or_else(|| \
     anyhow!(\"MCP authorization metadata is missing an issuer\"))?;" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 286; end_line = 290;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let advertised_methods = advertised_methods.ok_or_else(|| { \
     anyhow!( \"{issuer_description} does not explicitly advertise \
     public-client token endpoint authentication\" ) })?;" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 291; end_line = 293;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let methods = advertised_methods.as_array().ok_or_else(|| { \
     anyhow!(\"{issuer_description} advertised malformed token endpoint \
     authentication methods\") })?;" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 328; end_line = 330;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let values = value .as_array() .ok_or_else(|| \
     anyhow!(\"{description} is malformed\"))?;" };
  { source = "rmcp-client/src/ema_exchange.rs"; line = 110; end_line = 114;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let assertion = exchange \
     .with_scopes(request.scopes.iter().cloned()) \
     .exchange_id_jag(&idp_http) .await .map_err(exchange_error)?;" };
  { source = "rmcp-client/src/ema_exchange.rs"; line = 121; end_line = 124;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token = assertion .exchange(&resource_http) .await \
     .map_err(exchange_error)?;" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 187; end_line = 189;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let target = Url::parse(&params.url).map_err(|_| { \
     ExecServerError::HttpRequest(\"invalid enterprise MCP \
     destination\".to_string()) })?;" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 366; end_line = 369;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let remaining = deadline .checked_duration_since(Instant::now()) \
     .filter(|remaining| !remaining.is_zero()) \
     .ok_or_else(request_timeout_error)?;" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 213; end_line = 219;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let credential_lock = RefreshCredentialLock::acquire_for_server( \
     &credentials.credentials.credentials().server_name, \
     request.issuer, ) .with_subscriber(tracing::subscriber::NoSubscrib\
     er::default()) .await .map_err(|_| \
     anyhow!(EmaErrorDetail::new(\"failed to lock enterprise \
     credentials\")))?;" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 106; end_line = 109;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remaining = self .deadline \
     .checked_duration_since(Instant::now()) .ok_or_else(|| \
     anyhow!(\"enterprise metadata discovery timed out\"))?;" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 115; end_line = 121;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = self .inner .execute_request(request, \
     OAuthHttpRedirectPolicy::Stop, Some(remaining)) .await \
     .map_err(|error| { anyhow!(\"enterprise metadata discovery request \
     failed: {error}\") })?;" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 78; end_line = 81;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let lock = RefreshCredentialLock::acquire_for_server(credential_na\
     me, issuer) .with_subscriber(tracing::subscriber::NoSubscriber::de\
     fault()) .await .map_err(|_| anyhow!(\"failed to lock enterprise \
     credentials\"))?;" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 82; end_line = 88;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let generation_file = EnterpriseOAuthGenerationFile::open( \
     credential_name, issuer, \
     EnterpriseOAuthGenerationKind::LoginAttempt, &lock, ) .map_err(|_| \
     anyhow!(\"failed to open enterprise login generation\"))?;" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 161; end_line = 166;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let stored = self .flow .complete( false) \
     .with_subscriber(tracing::subscriber::NoSubscriber::default()) \
     .await .map_err(|_| anyhow!(EmaErrorDetail::new(\"enterprise IdP \
     authorization failed\")))?;" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 199; end_line = 203;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let generation = guard.generation_file.current().map_err(|_| { \
     anyhow!(EmaErrorDetail::new( \"failed to read enterprise login \
     generation\" )) })?;" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 250; end_line = 286;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let flow = OauthLoginFlow::new( request.credential_name, \
     request.issuer, OAuthCredentialsStoreMode::Keyring, \
     request.keyring_backend_kind, OAuthHttpContext { http_headers: \
     None, env_http_headers: None, http_client: request.http_client, \
     redirect_mode: request.redirect_mode, }, &[\"openid\".to_string(), \
     \"offline_access\".to_string()], \
     Some(&codex_config::McpServerOAuthConfig { client_id: \
     Some(request.client_id.to_string()), client_secret: \
     request.client_secret.map(Into::into), token_endpoint_auth_method: \
     request.token_endpoint_auth_method, ..Default::default() }), \
     OAuthLoginPurpose::EnterpriseIdp, \
     McpOAuthClientRegistration::Auto, None, false, \
     request.callback_port, request.callback_url, None, \
     request.timeout_secs, ) \
     .with_subscriber(tracing::subscriber::NoSubscriber::default()) \
     .await .map_err(|error| { if \
     error.downcast_ref::<EmaErrorDetail>().is_some() { return \
     EmaErrorDetail::from_error(&error); } \
     EmaErrorDetail::from_error(&error.context(EmaErrorDetail::new( \
     \"failed to start enterprise IdP authorization\", ))) })?;" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 296; end_line = 299;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current_generation = guard .generation_file .current() \
     .map_err(|_| anyhow!(\"failed to read enterprise login \
     generation\"))?;" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 358; end_line = 365;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let assertion = stored .token_response .0 .extra_fields() .0 \
     .get(\"id_token\") .and_then(serde_json::Value::as_str) \
     .ok_or_else(|| anyhow!(\"enterprise IdP login did not return an \
     OIDC identity assertion\"))?;" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let bytes = u32::try_from(notification_bytes).map_err(|_| ())?;" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 60; end_line = 62;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let permit = Arc::clone(&self.available_bytes) \
     .try_acquire_many_owned(bytes) .map_err(|_| ())?;" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 247; end_line = 247;
    pattern_kind = "mut-ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut bytes = to_vec(&item).map_err(io::Error::other)?;" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 249; end_line = 249;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = process.write(bytes).await.map_err(io::Error::other\
     )?;" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 347; end_line = 355;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let response = self .process .read( Some(self.last_seq), None, \
     Some(0), ) .await .map_err(io::Error::other)?;" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 279; end_line = 293;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = self .http_client .http_request(HttpRequestParams { \
     method: \"DELETE\".to_string(), url: uri.to_string(), headers: \
     protocol_headers(&headers), body: None, timeout_ms: None, \
     redirect_policy, request_id: \"buffered-request\".to_string(), \
     stream_response: false, }) .await \
     .map_err(StreamableHttpClientAdapterError::from) \
     .map_err(StreamableHttpError::Client)?;" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 366; end_line = 366;
    pattern_kind = "mut-ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut body = serde_json::to_value(&message).map_err(StreamableHt\
     tpError::Deserialize)?;" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 453; end_line = 453;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let body = serde_json::to_vec(&body).map_err(StreamableHttpError::\
     Deserialize)?;" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 779; end_line = 779;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let event = event.map_err(StreamableHttpError::Sse)?;" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 996; end_line = 1010;
    pattern_kind = "tuple"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (response, body_stream) = self .http_client \
     .http_request_stream(HttpRequestParams { method: \
     \"GET\".to_string(), url: uri.to_string(), headers: \
     protocol_headers(&headers), body: None, timeout_ms: None, \
     redirect_policy, request_id: \"buffered-request\".to_string(), \
     stream_response: true, }) .await \
     .map_err(StreamableHttpClientAdapterError::from) \
     .map_err(StreamableHttpError::Client)?;" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1053; end_line = 1057;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let provider = resolver .resolve(headers) .await \
     .map_err(StreamableHttpClientAdapterError::from) \
     .map_err(StreamableHttpError::Client)?;" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 47; end_line = 48;
    pattern_kind = "mut-ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut current_url = Url::parse(&params.url) .map_err(|error| \
     ExecServerError::HttpRequest(error.to_string()))?;" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 103; end_line = 105;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let next_url = current_url .join(location) .map_err(|error| \
     ExecServerError::HttpRequest(error.to_string()))?;" };
  { source = "rmcp-client/src/http_headers.rs"; line = 386; end_line = 388;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let headers = codex_http_headers_helper::run(process) .await \
     .map_err(|err| anyhow!(\"MCP HTTP {err}\"))?;" };
  { source = "rmcp-client/src/local_stdio_io/mod.rs"; line = 47; end_line = 50;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdin = child .stdin .take() .ok_or_else(|| \
     io::Error::other(\"MCP server stdin was not piped\"))?;" };
  { source = "rmcp-client/src/local_stdio_io/mod.rs"; line = 51; end_line = 54;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout = child .stdout .take() .ok_or_else(|| \
     io::Error::other(\"MCP server stdout was not piped\"))?;" };
  { source = "rmcp-client/src/oauth.rs"; line = 486; end_line = 486;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let codex_home = find_codex_home().map_err(anyhow::Error::from)?;" };
  { source = "rmcp-client/src/oauth.rs"; line = 893; end_line = 900;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = RefreshCredentialLock::acquire_for_server(&self.inner.\
     server_name, &self.inner.url) .await .map_err(|_| { \
     AuthError::CredentialStoreError( \"failed to lock MCP OAuth \
     credentials\".to_string(), ) })?;" };
  { source = "rmcp-client/src/oauth.rs"; line = 902; end_line = 915;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current = tokio::task::spawn_blocking(move || { inner \
     .credential_store .load(&DefaultKeyringStore, &inner.server_name, \
     &inner.url) }) .await .map_err(|_| { \
     AuthError::CredentialStoreError( \"MCP OAuth credential validation \
     task failed\".to_string(), ) })? .map_err(|_| { \
     AuthError::CredentialStoreError(\"failed to validate MCP OAuth \
     credentials\".to_string()) })?;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 138; end_line = 138;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens = cache.as_ref().ok_or(AuthError::AuthorizationRequired\
     )?;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 193; end_line = 202;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens = tokio::task::spawn_blocking(move || { inner .store \
     .load(&inner.keyring, &inner.server_name, &inner.url) }) .await \
     .context(\"OAuth credential load task failed\") \
     .map_err(credential_store_error)? \
     .map_err(credential_store_error)? \
     .ok_or(AuthError::AuthorizationRequired)?;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 263; end_line = 265;
    pattern_kind = "mut-ident"; tail_kind = "ok_or";
    context = "block-head"; terminator = "semicolon";
    text = "let mut token_response = credentials .token_response \
     .ok_or(AuthError::AuthorizationRequired)?;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 295; end_line = 302;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = self .inner .refresh_guard .lock() .await .upgrade() \
     .context(\"OAuth credential mutation requires an active refresh \
     guard\") .map_err(credential_store_error)?;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 304; end_line = 318;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens = tokio::task::spawn_blocking(move || -> \
     Result<StoredOAuthTokens> { let _guard = guard; \
     inner.store.save_with_refresh_telemetry( &inner.keyring, \
     &inner.server_name, expected.as_ref(), &tokens, refresh_task, )?; \
     Ok(tokens) }) .await .context(\"OAuth credential save task \
     failed\") .map_err(credential_store_error)? \
     .map_err(credential_store_error)?;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 331; end_line = 338;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = self .inner .refresh_guard .lock() .await .upgrade() \
     .context(\"OAuth credential mutation requires an active refresh \
     guard\") .map_err(credential_store_error)?;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 363; end_line = 370;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = self .inner .refresh_guard .lock() .await .upgrade() \
     .context(\"OAuth credential mutation requires an active refresh \
     guard\") .map_err(credential_store_error)?;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 381; end_line = 383;
    pattern_kind = "mut-ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut attempted = credentials .token_response \
     .ok_or(AuthError::AuthorizationRequired)?;" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 58; end_line = 69;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let assertion = tokens .token_response .0 .extra_fields() .0 \
     .get(\"id_token\") .and_then(serde_json::Value::as_str) \
     .ok_or_else(|| { ema_reauthentication_required( \"enterprise IdP \
     session has no OIDC ID token; sign in again\", ) })?;" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 105; end_line = 111;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let lock = RefreshCredentialLock::acquire_for_server( \
     &self.credentials.server_name, &self.credentials.url, ) \
     .with_subscriber(tracing::subscriber::NoSubscriber::default()) \
     .await .map_err(|_| anyhow!(EmaErrorDetail::new(\"failed to lock \
     enterprise credentials\")))?;" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 147; end_line = 153;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let credential_lock = RefreshCredentialLock::acquire_for_server( \
     &self.snapshot.credentials.server_name, \
     &self.snapshot.credentials.url, ) \
     .with_subscriber(tracing::subscriber::NoSubscriber::default()) \
     .await .map_err(|_| anyhow!(EmaErrorDetail::new(\"failed to lock \
     enterprise credentials\")))?;" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 199; end_line = 205;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let credential_lock = RefreshCredentialLock::acquire_for_server( \
     &self.snapshot.credentials.server_name, \
     &self.snapshot.credentials.url, ) \
     .with_subscriber(tracing::subscriber::NoSubscriber::default()) \
     .await .map_err(|_| anyhow!(EmaErrorDetail::new(\"failed to lock \
     enterprise credentials\")))?;" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 266; end_line = 276;
    pattern_kind = "mut-ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut latest = tracing::subscriber::with_default(tracing::subscr\
     iber::NoSubscriber::default(), || { self.store \
     .load(keyring_store, &previous.server_name, &previous.url) }) \
     .map_err(|_| anyhow!(\"failed to read enterprise IdP credentials \
     from keyring\"))? .ok_or_else(|| { ema_reauthentication_required( \
     \"enterprise IdP credentials were removed; sign in again\", ) })?;" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 207; end_line = 209;
    pattern_kind = "tuple"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (key, current) = \
     load_oauth_tokens_from_file_with_lock_held(server_name, \
     &tokens.url)? .ok_or(AuthError::AuthorizationRequired)?;" };
  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 123; end_line = 124;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let codex_home = find_codex_home() .map_err(|source| \
     OAuthStoreLockFailure::CodexHome { store, source })?;" };
  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 143; end_line = 153;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let file = OpenOptions::new() .read(true) .write(true) \
     .create(true) .truncate(false) .open(&path) .map_err(|source| \
     OAuthStoreLockFailure::Open { store, path: path.clone(), source, \
     })?;" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 120; end_line = 125;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let position = response_params .iter() .position(|param| param == \
     expected_param) .ok_or_else(|| { anyhow!(\"OAuth callback URL does \
     not match this login's redirect URI\") })?;" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 146; end_line = 149;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let state = params .remove(\"state\") .filter(|state| \
     !state.is_empty()) .ok_or_else(|| anyhow!(\"OAuth callback URL is \
     missing state\"))?;" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 166; end_line = 169;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let code = params .remove(\"code\") .filter(|code| \
     !code.is_empty()) .ok_or_else(|| anyhow!(\"OAuth callback URL is \
     missing an authorization code\"))?;" };
  { source = "rmcp-client/src/oauth_client_registration.rs"; line = 124; end_line = 126;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let session = AuthorizationSession::new(auth_manager, request) \
     .await .map_err(|(_auth_manager, error)| error)?;" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 107; end_line = 108;
    pattern_kind = "mut-ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut candidate_url = \
     Url::parse(&request.uri().to_string()).map_err(oauth_http_client_e\
     rror)?;" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 234; end_line = 235;
    pattern_kind = "mut-ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut request_url = \
     Url::parse(&parts.uri.to_string()).map_err(oauth_http_client_error\
     )?;" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 307; end_line = 311;
    pattern_kind = "tuple"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (response, mut body_stream) = self .http_client \
     .http_request_stream(params.clone()) .await \
     .map_err(oauth_http_client_error)?;" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 383; end_line = 388;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let remaining = deadline .checked_duration_since(Instant::now()) \
     .ok_or_else(|| { oauth_http_client_error(OAuthHttpClientAdapterErr\
     or::TimedOut) })?;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 231; end_line = 241;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = adapter .execute_with_metadata_fallback( \
     oauth2::http::Request::builder() .method(verb) \
     .uri(format!(\"{}{request_path}\", server.uri())) \
     .body(Vec::new())?, OAuthHttpRedirectPolicy::Stop, \
     Some(Duration::from_secs( 5)), ) .await .map_err(|error| \
     anyhow::anyhow!(error))?;" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 365; end_line = 376;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = adapter .execute_request( \
     oauth2::http::Request::builder() .method(\"POST\") \
     .uri(format!(\"{}/register\", resource_server.uri())) \
     .header(\"content-type\", \"application/json\") \
     .body(br#\"{\"client_name\":\"Codex\"}\"#.to_vec())?, \
     OAuthHttpRedirectPolicy::Follow, None, ) .await .map_err(|error| \
     anyhow::anyhow!(error))?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 936; end_line = 937;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let credentials = credentials_opt .ok_or_else(|| anyhow!(\"OAuth \
     provider did not return credentials\"))?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1218; end_line = 1220;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let host = callback_url .host_str() .ok_or_else(|| \
     anyhow::anyhow!(\"callback URL should include a host\"))?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1221; end_line = 1223;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let port = callback_url .port() .ok_or_else(|| \
     anyhow::anyhow!(\"callback URL should include a port\"))?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1280; end_line = 1282;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let redirect_uri = query .get(\"redirect_uri\") .ok_or_else(|| \
     anyhow::anyhow!(\"authorization URL should include \
     redirect_uri\"))?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1283; end_line = 1285;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = query .get(\"state\") .ok_or_else(|| \
     anyhow::anyhow!(\"authorization URL should include state\"))?;" };
  { source = "rmcp-client/src/request_input.rs"; line = 99; end_line = 116;
    pattern_kind = "tuple"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (result, guard) = response.map_err(|error| { if \
     submitted_verification_proof && let \
     ServiceError::TransportSend(transport) = &error && !matches!( \
     transport .error .downcast_ref::<StreamableHttpError<StreamableHtt\
     pClientAdapterError>>(), \
     Some(StreamableHttpError::AuthRequired(_)) ) { invalid(\"MCP \
     continuation failed; the operation was not restarted\") } else { \
     error } })?;" };
  { source = "rmcp-client/src/request_input.rs"; line = 219; end_line = 222;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = input_service .handle_request(request, context) \
     .await .map_err(ServiceError::McpError)?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 662; end_line = 664;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let transport = Self::create_pending_transport(&transport_recipe) \
     .await .map_err(io::Error::other)?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 732; end_line = 734;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transport = Self::create_pending_transport(&transport_recipe) \
     .await .map_err(io::Error::other)?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 907; end_line = 911;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initialize_result_rmcp = session .service .peer() .peer_info() \
     .ok_or_else(|| anyhow!(\"handshake succeeded but server info was \
     missing\"))?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1450; end_line = 1451;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let check = admission.as_ref().ok_or(ServiceError::UnexpectedRespo\
     nse)?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2453; end_line = 2457;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let recovery_guard = self .session_recovery_lock .acquire() .await \
     .map_err(|_| anyhow!(\"MCP client recovery semaphore closed\"))?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2480; end_line = 2485;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initialize_context = self .initialize_context .lock() .await \
     .clone() .ok_or_else(|| anyhow!(\"MCP client cannot recover before \
     initialize succeeds\"))?;" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 479; end_line = 479;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let envs = create_env_for_mcp_server(env, \
     &env_vars).map_err(io::Error::other)?;" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 481; end_line = 482;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved_program = program_resolver::resolve(program, &envs, \
     &cwd).map_err(io::Error::other)?;" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 660; end_line = 662;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let child = self .take_leader() .ok_or_else(|| \
     io::Error::other(\"Unix MCP group leader already released\"))?;" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 678; end_line = 680;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let pid = child .id() .ok_or_else(|| io::Error::other(\"missing \
     Unix MCP group leader PID\"))?;" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 933; end_line = 933;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let argv = Self::process_api_argv(&program, \
     &args).map_err(io::Error::other)?;" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 934; end_line = 934;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env = Self::process_api_env(envs).map_err(io::Error::other)?;" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 939; end_line = 957;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = exec_backend .start(ExecParams { metadata: \
     Default::default(), process_id, argv, cwd, shell_snapshot: None, \
     env_policy: Some(Self::remote_env_policy(&remote_env_vars, &env)), \
     env, tty: false, pipe_stdin: true, arg0: None, sandbox: None, \
     enforce_managed_network: false, managed_network: None, \
     network_proxy: None, }) .await .map_err(io::Error::other)?;" };
  { source = "rmcp-client/src/tool_task.rs"; line = 318; end_line = 324;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let ack = self .send( \
     ClientRequest::UpdateTaskRequest(UpdateTaskRequest::new(update)), \
     timeout, ) .await .map_err(ClientOperationError::redact_task_http_\
     error)?;" };
  { source = "rmcp-client/src/user_verification.rs"; line = 66; end_line = 70;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let params = request .params_as::<RequestParams>() .ok() \
     .flatten() .ok_or_else(invalid_request)?;" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 126; end_line = 128;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let notification = timeout(Duration::from_secs(1), \
     server.receive()) .await .map_err(|_| anyhow::anyhow!(\"dropping \
     the call did not cancel the server request\"))?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 622; end_line = 625;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let authorization_requests = authorization_server \
     .received_requests() .await .ok_or_else(|| \
     anyhow::anyhow!(\"authorization server should record \
     requests\"))?;" };
]
