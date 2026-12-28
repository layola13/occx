(*
   Completeness deepening round 56 (2026-12-25, tools line):
   body-level remaining value-combinator let bindings
   [let <pat> = <expr>.map(f);] / [.and_then(f);] /
   [.unwrap_or(v);] / [.unwrap_or_else(f);] /
   [.unwrap_or_default();] (486 occurrences over 17 of the
   18 owning crates; see
   codex_body_let_value_combinator_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies
   rmcp-client 106 occurrences (test-file 30)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple] / [slice]), tail_kind ([map] / [and_then] /
   [unwrap_or] / [unwrap_or_else] / [unwrap_or_default]),
   context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim
   with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order. ococ overlap: OCaml
   [Option.map] / [Option.bind] / [Option.value] supply
   the same values but there is no method-tail
   combinator grammar, eager [unwrap_or] argument or
   [Default] trait surface; registered only, no
   replacement.
*)

open Codex_body_let_value_combinator_semantics

let bodied_occurrences = 106

let all_occurrences : value_combinator_let list = [
  { source = "rmcp-client/src/auth_status.rs"; line = 276; end_line = 277;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let callback_mode = \
     callback_mode(&metadata).unwrap_or(McpOAuthCallbackMode::CallbackSpecific);" };
  { source = "rmcp-client/src/bin/rmcp_test_server.rs"; line = 120; end_line = 120;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env_name = \
     args.env_var.as_deref().unwrap_or(\"MCP_TEST_VALUE\");" };
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 42; end_line = 42;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let mode = std::env::args().nth(1).unwrap_or_default();" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 608; end_line = 608;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cursor = request.as_ref().and_then(|request| \
     request.cursor.as_ref());" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 703; end_line = 703;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread = state[\"thread\"][\"id\"].as_str().unwrap_or_default();" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 704; end_line = 704;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mode = \
     state[\"app\"][\"display_mode\"].as_str().unwrap_or_default();" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 907; end_line = 907;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env_name = \
     args.env_var.as_deref().unwrap_or(\"MCP_TEST_VALUE\");" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 908; end_line = 909;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let echo = dynamic_server_process_label() .unwrap_or_else(|| \
     format!(\"ECHOING: {}\", args.message));" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 918; end_line = 919;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let ciphertext = std::env::var(\"MCP_TEST_ENCRYPTED_OUTPUT\") \
     .unwrap_or_else(|_| \"gAAAA-test\".to_string());" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1002; end_line = 1004;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let caption = args .caption .unwrap_or_else(|| \"Here is the \
     image:\".to_string());" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1042; end_line = 1045;
    pattern_kind = "tuple"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mime_type, valid_data_b64) = \
     std::env::var(\"MCP_TEST_IMAGE_DATA_URL\") .ok() \
     .and_then(|data_url| parse_data_url(&data_url)) \
     .unwrap_or((mime_type, valid_data_b64));" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1168; end_line = 1168;
    pattern_kind = "tuple"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mime, _opts) = \
     mime_and_opts.split_once(';').unwrap_or((mime_and_opts, \"\"));" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 130; end_line = 130;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let mut log = fs::read_to_string(&invocations).unwrap_or_default();" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 204; end_line = 208;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let metadata_base = headers .get(HOST) .and_then(|value| \
     value.to_str().ok()) .map(|host| format!(\"http://{host}\")) \
     .unwrap_or_else(|| format!(\"http://{actual_bind_addr}\"));" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 444; end_line = 446;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bind_addr = std::env::var(\"MCP_STREAMABLE_HTTP_BIND_ADDR\") \
     .or_else(|_| std::env::var(\"BIND_ADDR\")) .unwrap_or_else(|_| \
     default_addr.to_string());" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 578; end_line = 581;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let body = failure .body .clone() .unwrap_or_else(|| \
     format!(\"forced session failure with status {status}\"));" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 79; end_line = 79;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let content_len = newline.unwrap_or(bytes.len());" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 103; end_line = 103;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let line = line.strip_suffix(b\"\\r\").unwrap_or(&line);" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 159; end_line = 162;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut cancellations = self .pending_verifications .lock() \
     .unwrap_or_else(PoisonError::into_inner);" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 326; end_line = 329;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut cancellations = self .pending_verifications .lock() \
     .unwrap_or_else(PoisonError::into_inner);" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 257; end_line = 257;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let registered_method = \
     token_endpoint_auth_method.unwrap_or_default();" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 168; end_line = 171;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_method = idp_method.map(|method| match method { \
     ClientSecretBasic => ClientSecretPost, ClientSecretPost => \
     ClientSecretBasic, });" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 186; end_line = 211;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = exchange_id_jag( EmaIdJagExchangeRequest { \
     idp_client_authentication: authentication(idp_method, idp_secret)?, \
     resource_client_authentication: authentication(resource_method, \
     resource_secret)?, resource: &resource, scopes, mcp_client_id: \
     \"mcp-client\", authorization_server_issuer: &audience, \
     authorization_server_token_endpoint: &format!(\"{audience}/token\"), \
     idp_token_endpoint: &format!(\"{issuer}/token\"), idp_issuer: \
     &issuer, idp_client_id: \"idp-client\", subject_token: if \
     subject_type == \"id_token\" { \
     EmaSubjectToken::IdToken(subject_token.to_owned()) } else { \
     EmaSubjectToken::RefreshToken(RefreshToken::new(subject_token.to_owned())) \
     }, idp_http_client: Arc::clone(&client), resource_http_client: \
     Arc::clone(&client), }, (), std::convert::identity, ) .boxed() \
     .await .map(|(token, ())| token);" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 245; end_line = 248;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let authorization = requests[index] .headers .get(\"authorization\") \
     .map(|value| value.to_str().unwrap());" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 301; end_line = 303;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let deadline = params .timeout_ms .map(|timeout_ms| Instant::now() + \
     Duration::from_millis(timeout_ms));" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 330; end_line = 332;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let deadline = params .timeout_ms .map(|timeout_ms| Instant::now() + \
     Duration::from_millis(timeout_ms));" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 91; end_line = 91;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client_secret = idp.client_secret.as_ref().map(|secret| \
     secret.as_str());" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 409; end_line = 412;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization = token_request .headers .get(\"authorization\") \
     .map(|value| value.to_str().unwrap());" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 147; end_line = 149;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let route_id = request_route .as_ref() .map(|(request_id, _)| \
     request_id.clone());" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 217; end_line = 219;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let notification_bytes = serde_json::to_vec(&message) .map(|message| \
     message.len()) .unwrap_or(usize::MAX);" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 237; end_line = 246;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = tokio::time::timeout( \
     RECOVERY_HANDSHAKE_CLEANUP_TIMEOUT, self.delete_session_inner(uri, \
     session, auth, headers), ) .await .unwrap_or_else(|_| { \
     Err(StreamableHttpError::UnexpectedServerResponse( \"timed out \
     deleting cancelled MCP initialization session\".into(), )) });" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 345; end_line = 348;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self .handshake .lock() \
     .unwrap_or_else(PoisonError::into_inner);" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 354; end_line = 365;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recovery_allocation = self .handshake_cleanup .as_ref() \
     .filter(|_| mcp_method.as_deref() == Some(\"initialize\")) \
     .map(|cleanup| { ( cleanup.clone(), Arc::clone(&uri), \
     auth_token.clone(), custom_headers.clone(), ) });" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 630; end_line = 632;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let retry_after = response_header(&response.headers, RETRY_AFTER) \
     .as_deref() .and_then(RetryAfter::from_header);" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 670; end_line = 674;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let auth = challenge .as_deref() .filter(|_| discovery_bad_request) \
     .map(|value| format!(\" (WWW-Authenticate: {})\", \
     body_preview(value))) .unwrap_or_default();" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 852; end_line = 852;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let content_type = content_type.unwrap_or_else(|| \
     \"missing-content-type\".into());" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 928; end_line = 931;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let body = params .body .as_ref() .and_then(|body| \
     serde_json::from_slice::<serde_json::Value>(&body.0).ok());" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1039; end_line = 1039;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = \
     request.headers.get(\"mcp-session-id\").and_then(|value| \
     value.to_str().ok());" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 51; end_line = 53;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deadline = params .timeout_ms .map(|timeout_ms| Instant::now() + \
     Duration::from_millis(timeout_ms));" };
  { source = "rmcp-client/src/http_headers.rs"; line = 174; end_line = 176;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let deadline = params .timeout_ms .map(|timeout_ms| Instant::now() + \
     Duration::from_millis(timeout_ms));" };
  { source = "rmcp-client/src/http_headers.rs"; line = 300; end_line = 306;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = original_headers .filter(|_| headers.is_some()) \
     .map(|headers| { let mut original = params.clone(); original.headers \
     = headers; original });" };
  { source = "rmcp-client/src/oauth.rs"; line = 745; end_line = 763;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = compute_store_key(server_name, url).and_then(|key| { \
     let keyring_result = delete_oauth_tokens_from_keyring(keyring_store, \
     keyring_backend_kind, server_name, url); let keyring_removed = match \
     keyring_result { Ok(removed) => removed, Err(error) => { \
     warn!(\"failed to delete OAuth tokens from keyring\"); match \
     store_mode { EnabledStoreMode::Auto | EnabledStoreMode::Keyring => { \
     return Err(error).context(\"failed to delete OAuth tokens from \
     keyring\"); } EnabledStoreMode::File => false, } } }; let \
     file_removed = delete_oauth_tokens_from_file(server_name, url, \
     &key)?; Ok(keyring_removed || file_removed) });" };
  { source = "rmcp-client/src/oauth.rs"; line = 977; end_line = 980;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let same_token = last_credentials .as_ref() .map(|previous| \
     previous.token_response == new_token_response) .unwrap_or(false);" };
  { source = "rmcp-client/src/oauth.rs"; line = 989; end_line = 992;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous_scopes = last_credentials .as_ref() .filter(|previous| \
     previous.client_id == client_id) .and_then(|previous| \
     previous.token_response.0.scopes());" };
  { source = "rmcp-client/src/oauth.rs"; line = 1097; end_line = 1097;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let local_server_name = \
     server_name.strip_prefix(\"local:\").unwrap_or(server_name);" };
  { source = "rmcp-client/src/oauth.rs"; line = 1155; end_line = 1155;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut store = read_fallback_file_unlocked()?.unwrap_or_default();" };
  { source = "rmcp-client/src/oauth.rs"; line = 1230; end_line = 1232;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let now = SystemTime::now() .duration_since(UNIX_EPOCH) \
     .unwrap_or_else(|_| Duration::from_secs(0));" };
  { source = "rmcp-client/src/oauth.rs"; line = 1243; end_line = 1245;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let now = SystemTime::now() .duration_since(UNIX_EPOCH) \
     .unwrap_or_else(|_| Duration::from_secs(0));" };
  { source = "rmcp-client/src/oauth.rs"; line = 1271; end_line = 1271;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_name = \
     server_name.strip_prefix(\"local:\").unwrap_or(server_name);" };
  { source = "rmcp-client/src/oauth.rs"; line = 1970; end_line = 1972;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let now = SystemTime::now() .duration_since(UNIX_EPOCH) \
     .unwrap_or_else(|_| Duration::from_secs(0));" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 278; end_line = 284;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let expires_at = \
     credentials.token_received_at.and_then(|received_at| { \
     token_response.expires_in().map(|expires_in| { received_at \
     .saturating_mul(1000) \
     .saturating_add(u64::try_from(expires_in.as_millis()).unwrap_or(u64::MAX)) \
     }) });" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 408; end_line = 422;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = tokio::task::spawn_blocking(move || -> Result<()> { let \
     _guard = guard; store_inner.store.retire_refresh_token_if_matches( \
     &store_inner.keyring, &store_inner.server_name, &store_inner.url, \
     &expected, ) }) .await .context(\"OAuth rejected credential mutation \
     task failed\") .map_err(credential_store_error) .and_then(|result| \
     result.map_err(credential_store_error));" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 473; end_line = 478;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token_received_at = tokens.expires_at.map(|expires_at| { let \
     remaining = \
     tokens.token_response.0.expires_in().unwrap_or_default(); \
     expires_at.saturating_sub(u64::try_from(remaining.as_millis()).unwrap_or(u64::MAX)) \
     / 1000 });" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 474; end_line = 474;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let remaining = \
     tokens.token_response.0.expires_in().unwrap_or_default();" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 26; end_line = 30;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer_bound_callbacks = metadata .additional_fields \
     .get(\"authorization_response_iss_parameter_supported\") \
     .and_then(serde_json::Value::as_bool) .unwrap_or(false);" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 147; end_line = 147;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_issuer = \
     previous.as_ref().and_then(StoredOAuthTokens::bound_issuer);" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 375; end_line = 378;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token_received_at = SystemTime::now() \
     .duration_since(UNIX_EPOCH) .ok() .map(|duration| \
     duration.as_secs());" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 64; end_line = 67;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let expires_at = store .stored_credentials() .await \
     .and_then(|tokens| tokens.expires_at);" };
  { source = "rmcp-client/src/oauth/test_support.rs"; line = 54; end_line = 57;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = LOCK .get_or_init(Mutex::default) .lock() \
     .unwrap_or_else(PoisonError::into_inner);" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 354; end_line = 365;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = [\"save\", \"refresh_persist\"].map(|operation| { \
     expected_metric( 1, &[ (\"operation\", operation), \
     (\"storage_phase\", \"pinned\"), (\"secure_outcome\", outcome), \
     (\"outcome\", outcome), (\"secure_error\", if fail_save { \
     \"timeout\" } else { \"none\" }), ], ) });" };
  { source = "rmcp-client/src/oauth_callback.rs"; line = 53; end_line = 57;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let issuer_response_supported = metadata .additional_fields \
     .get(\"authorization_response_iss_parameter_supported\") \
     .and_then(serde_json::Value::as_bool) .unwrap_or(false);" };
  { source = "rmcp-client/src/oauth_callback.rs"; line = 75; end_line = 75;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let callback_url = \
     callback_url.unwrap_or(\"http://127.0.0.1/callback\");" };
  { source = "rmcp-client/src/oauth_client_credentials.rs"; line = 24; end_line = 26;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client_secret = config .and_then(|config| \
     config.client_secret.as_ref()) .map(|secret| \
     ClientSecret::new(secret.to_string()));" };
  { source = "rmcp-client/src/oauth_client_registration.rs"; line = 51; end_line = 55;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cimd_advertised = metadata .additional_fields \
     .get(\"client_id_metadata_document_supported\") \
     .and_then(serde_json::Value::as_bool) .unwrap_or(false);" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 283; end_line = 287;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout_ms = timeout.map(|timeout| { \
     u64::try_from(timeout.as_millis()) .unwrap_or(u64::MAX) .max(1) });" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 288; end_line = 288;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deadline = timeout.map(|timeout| Instant::now() + timeout);" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 73; end_line = 81;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handle = (!process.is_null()) .then(|| { unsafe { \
     OwnedHandle::from_raw_handle(process) } }) .filter(|process| { \
     creation_time(process.as_raw_handle()).is_ok_and(|ticks| Some(ticks) \
     == expected) }) .map(Arc::new);" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 129; end_line = 132;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let name = self .path .to_str() .and_then(|path| \
     path.strip_prefix(r\"\\\\.\\pipe\\codex-mcp-\"));" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 752; end_line = 753;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bind_ip = enterprise_bind_ip.unwrap_or_else(|| \
     callback_bind_ip(callback_url, callback_port));" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 224; end_line = 224;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let current = std::env::var_os(\"PATHEXT\").unwrap_or_default();" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 77; end_line = 81;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self .cleanup .state .lock() \
     .unwrap_or_else(PoisonError::into_inner);" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 298; end_line = 304;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let done = self .state .lock() \
     .unwrap_or_else(PoisonError::into_inner) .allocation .as_ref() \
     .and_then(|allocation| allocation.done.clone());" };
  { source = "rmcp-client/src/request_hook.rs"; line = 141; end_line = 141;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_default";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut next = meta.clone().unwrap_or_default();" };
  { source = "rmcp-client/src/request_hook.rs"; line = 142; end_line = 144;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original_turn_metadata = meta .as_ref() .and_then(|m| \
     m.get(X_CODEX_TURN_METADATA_HEADER));" };
  { source = "rmcp-client/src/request_hook.rs"; line = 162; end_line = 165;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let before = decoded .as_ref() .or(original_turn_metadata) \
     .and_then(|turn| turn.get(\"mcp_request_meta\"));" };
  { source = "rmcp-client/src/request_hook.rs"; line = 166; end_line = 168;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let after = next .get(X_CODEX_TURN_METADATA_HEADER) .and_then(|turn| \
     turn.get(\"mcp_request_meta\"));" };
  { source = "rmcp-client/src/request_input.rs"; line = 135; end_line = 135;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = input.input_requests.unwrap_or_default();" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 966; end_line = 966;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let meta = params.as_ref().and_then(|p| p.meta.as_ref());" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1449; end_line = 1449;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let admission = \
     admit.lock().unwrap_or_else(PoisonError::into_inner);" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1458; end_line = 1459;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let input_service = send_elicitation .map(|sender| \
     service.service().for_request(sender, pause_state));" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1460; end_line = 1460;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inputs = input_service.unwrap_or_else(|| \
     service.service().clone());" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2254; end_line = 2254;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let deadline = timeout.map(|duration| Instant::now() + duration);" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2338; end_line = 2338;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let retry_deadline = timeout.map(|duration| Instant::now() + \
     duration);" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 405; end_line = 408;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut leader = self .0 .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 480; end_line = 480;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = cwd.map(PathBuf::from).unwrap_or(fallback_cwd);" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 513; end_line = 513;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let slot = replacement_slot.as_ref().map(|slot| \
     slot.blocking_lock());" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 577; end_line = 580;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let terminator = process_id.map(|_| LocalProcessTerminator { leader: \
     Mutex::new(transport.take_child()), runtime: Handle::current(), });" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 584; end_line = 584;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-attribute"; terminator = "semicolon";
    text = "let terminator = process_id.map(|_| LocalProcessTerminator);" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 585; end_line = 626;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stderr_reader = stderr.map(|stderr| { let program_name = \
     program_name.clone(); let (stop_tx, mut stop_rx) = \
     watch::channel(()); std::mem::drop(tokio::spawn(async move { let mut \
     reader = BufReader::new(stderr).split(b'\\n'); let drain_deadline = \
     tokio::time::sleep(STDERR_READER_DRAIN_GRACE_PERIOD); \
     tokio::pin!(drain_deadline); let mut draining = false; loop { \
     tokio::select! { biased; _ = &mut drain_deadline, if draining => \
     break, _ = stop_rx.changed(), if !draining => { draining = true; \
     drain_deadline.as_mut().reset( Instant::now() + \
     STDERR_READER_DRAIN_GRACE_PERIOD ); } line = reader.next_segment() \
     => { match line { Ok(Some(line)) => { let line = \
     line.strip_suffix(b\"\\r\").unwrap_or(&line); info!( \"MCP server \
     stderr ({program_name}): {}\", String::from_utf8_lossy(line) ); } \
     Ok(None) => break, Err(error) => { warn!(\"Failed to read MCP server \
     stderr ({program_name}): {error}\"); break; } } }, } } })); stop_tx \
     });" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 609; end_line = 609;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let line = line.strip_suffix(b\"\\r\").unwrap_or(&line);" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 73; end_line = 73;
    pattern_kind = "mut-ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut retry_deadline = timeout.map(|duration| Instant::now() + \
     duration);" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 99; end_line = 99;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = \
     handshake.0.lock().unwrap_or_else(PoisonError::into_inner);" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 267; end_line = 267;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let duration = timeout.unwrap_or(fallback);" };
  { source = "rmcp-client/src/tool_task.rs"; line = 235; end_line = 235;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let deadline = remaining.map(|budget| std::time::Instant::now() + \
     budget);" };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 19; end_line = 22;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let millis = [Some(17), None, Some(0), None, Some(120_000), \
     None].map(|hint| { task.poll_interval_ms = hint; \
     schedule.next_delay(&task, Duration::ZERO).as_millis() });" };
  { source = "rmcp-client/src/trace_context.rs"; line = 87; end_line = 87;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_default";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut params = params.unwrap_or_default();" };
  { source = "rmcp-client/src/trace_context.rs"; line = 94; end_line = 100;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let existing_meta = request .params .as_mut() .and_then(|params| \
     params.get_mut(\"_meta\")) .and_then(Value::as_object_mut) \
     .map(std::mem::take) .map(RequestMetaObject::from);" };
  { source = "rmcp-client/src/trace_context.rs"; line = 114; end_line = 123;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let trace = merged_request_meta(message).map(|meta| W3cTraceContext \
     { traceparent: meta .get(\"traceparent\") .and_then(Value::as_str) \
     .map(str::to_owned), tracestate: meta .get(\"tracestate\") \
     .and_then(Value::as_str) .map(str::to_owned), });" };
  { source = "rmcp-client/src/trace_context.rs"; line = 131; end_line = 134;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let method = message .get(\"method\") .and_then(Value::as_str) \
     .unwrap_or(\"unknown\");" };
  { source = "rmcp-client/src/user_verification.rs"; line = 93; end_line = 96;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let proof = response .content .as_ref() .and_then(|content| \
     Proof::deserialize(content).ok());" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 732; end_line = 735;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let state = body .pointer(\"/params/requestState\") \
     .and_then(Value::as_str) .map(str::to_owned);" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 633; end_line = 637;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let oauth_config = oauth_client_id.map(|client_id| \
     codex_config::McpServerOAuthConfig { client_id: \
     Some(client_id.to_string()), ..Default::default() });" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 132; end_line = 147;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let events = stream::iter( plugin_runtime_notifications(&event_name, \
     message[\"id\"].clone()) .into_iter() .map(|notification| { Ok::<_, \
     Infallible>( Event::default() .event(\"message\") \
     .data(notification.to_string()), ) }), ) .chain(stream::pending()) \
     .map(move |event| { let _ = &closed; event });" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 614; end_line = 614;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = server.received_requests().await.unwrap_or_default();" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 730; end_line = 730;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer_b_requests = \
     issuer_b.received_requests().await.unwrap_or_default();" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1121; end_line = 1127;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let oauth_config = std::env::var(CHILD_CONFIDENTIAL_CLIENT_ID_ENV) \
     .ok() .map(|client_id| McpServerOAuthConfig { client_id: \
     Some(client_id), client_secret: Some(CLIENT_SECRET.into()), \
     ..Default::default() });" };
]
