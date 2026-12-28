(* Completeness deepening round 78 (2026-12-26, tools
   line): body-level remaining method-call let
   bindings -- the method-call forms the earlier
   receiver, pattern and zero-argument partitions
   deferred: [let <pattern> =
   <receiver>.<method>(<args>);] and its fallible
   form [<receiver>.<method>(<args>)?;], 441
   occurrences in all (see
   codex_body_let_remaining_method_call_semantics
   for the census definition, the 64,250
   primary-lens total and the shared semantic core).
   This module bodies rmcp-client 69 occurrences
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind, context (what
   immediately precedes the binding), terminator
   ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let
   them swallow code), in source order.  ococ
   overlap: OCaml method invocation is object
   dispatch with no Rust receiver-resolution or [?]
   propagation surface to reuse; registered only, no
   replacement.  *)

open Codex_body_let_remaining_method_call_semantics

let bodied_occurrences = 69

let all_occurrences : remaining_method_call_let list =
  [
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1166;
      end_line = 1166;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let rest = url.strip_prefix(\"data:\")?;" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1167;
      end_line = 1167;
      pattern_kind = "tuple";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let (mime_and_opts, data) = rest.split_once(',')?;" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1183;
      end_line = 1186;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut log = std::fs::OpenOptions::new() .create(true) \
      .append(true) .open(path)?;" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1229;
      end_line = 1234;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let child = std::process::Command::new(std::env::current_exe()?) \
      .env(\"MCP_TEST_DESCENDANT_ROLE\", \"1\") \
      .stdin(std::process::Stdio::null()) \
      .stdout(std::process::Stdio::null()) \
      .stderr(std::process::Stdio::null()) .spawn()?;" };
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 172;
      end_line = 172;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let actual_bind_addr = listener.local_addr()?;" };
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 520;
      end_line = 523;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let content_type = request .content_type .map(|value| \
      HeaderValue::from_str(&value).map_err(|_| StatusCode::BAD_REQUEST)) \
      .transpose()?;" };
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 557;
      end_line = 557;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let has_session_id = \
      parts.headers.contains_key(MCP_SESSION_ID_HEADER);" };
    { source = "rmcp-client/src/ema_claims.rs"; line = 100;
      end_line = 100;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let now = SystemTime::now().duration_since(UNIX_EPOCH)?.as_secs();" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 158;
      end_line = 158;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let valid = !subject_token.trim().is_empty();" };
    { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 420;
      end_line = 420;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let pending = RequestMode::Buffered.start(Arc::clone(&client), \
      params.clone());" };
    { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 425;
      end_line = 425;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let renewal = RequestMode::Streaming.start(Arc::clone(&client), \
      params.clone());" };
    { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 460;
      end_line = 460;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let pending = RequestMode::Buffered.start(fresh_client, \
      fresh_params);" };
    { source = "rmcp-client/src/ema_identity.rs"; line = 224;
      end_line = 226;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let latest = credentials .credentials \
      .load_ema_credentials(&keyring_store)?;" };
    { source = "rmcp-client/src/ema_identity_tests.rs"; line = 277;
      end_line = 277;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let now = SystemTime::now().duration_since(UNIX_EPOCH)?.as_secs();" };
    { source = "rmcp-client/src/ema_identity_tests.rs"; line = 319;
      end_line = 319;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let now = SystemTime::now().duration_since(UNIX_EPOCH)?.as_secs();" };
    { source = "rmcp-client/src/ema_resource.rs"; line = 110;
      end_line = 113;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut request = oauth2::http::Request::builder() \
      .method(parts.method.clone()) .uri(url.as_str()) \
      .body(body.clone())?;" };
    { source = "rmcp-client/src/ema_resource.rs"; line = 141;
      end_line = 141;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let next = url.join(location.to_str()?)?;" };
    { source = "rmcp-client/src/ema_resource.rs"; line = 169;
      end_line = 169;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let event = event.ok()?;" };
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 510;
      end_line = 510;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let accesses = keyring.accesses.load(Ordering::SeqCst);" };
    { source = "rmcp-client/src/executor_process_transport.rs"; line = 370;
      end_line = 370;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let next_output_seq = \
      response.next_seq.saturating_sub(terminal_event_count);" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 337;
      end_line = 339;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let id = self .requests .fetch_add(1, \
      std::sync::atomic::Ordering::Relaxed);" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 945;
      end_line = 945;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let pending_params = (self.stall_initialize_body && \
      initialize).then(|| params.clone());" };
    { source = "rmcp-client/src/local_stdio_io/mod.rs"; line = 46;
      end_line = 46;
      pattern_kind = "mut-ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let mut child = command.spawn()?;" };
    { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 110;
      end_line = 110;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let child = client.open(&name)?;" };
    { source = "rmcp-client/src/local_stdio_io/windows_tests.rs"; line = 25;
      end_line = 27;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let runtime = tokio::runtime::Builder::new_current_thread() \
      .enable_all() .build()?;" };
    { source = "rmcp-client/src/oauth.rs"; line = 1156;
      end_line = 1156;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let executor_owned = tokens.server_name.starts_with(\"executor:\");" };
    { source = "rmcp-client/src/oauth.rs"; line = 1229;
      end_line = 1229;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let expires_in = response.expires_in()?;" };
    { source = "rmcp-client/src/oauth.rs"; line = 1233;
      end_line = 1233;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let expiry = now.checked_add(expires_in)?;" };
    { source = "rmcp-client/src/oauth.rs"; line = 1355;
      end_line = 1355;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let file = options.open(path)?;" };
    { source = "rmcp-client/src/oauth.rs"; line = 1624;
      end_line = 1632;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let status = std::process::Command::new(\"/bin/sh\") .args([\"-c\", \
      \"umask 000; exec \\\"$@\\\"\", \"sh\"]) \
      .arg(std::env::current_exe()?) .args([ \"--exact\", \
      \"oauth::tests::fallback_file_is_private_at_creation\", ]) \
      .env(CHILD, \"1\") .status()?;" };
    { source = "rmcp-client/src/oauth/enterprise_generation.rs"; line = 45;
      end_line = 45;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let path = find_codex_home()?.join(\"mcp-oauth-locks\").join(name);" };
    { source = "rmcp-client/src/oauth/enterprise_generation.rs"; line = 61;
      end_line = 61;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let file = options.open(path)?;" };
    { source = "rmcp-client/src/oauth/runtime.rs"; line = 134;
      end_line = 138;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let current_access_token = credentials \
      .ok_or(AuthError::AuthorizationRequired)? .access_token() .secret() \
      .to_string();" };
    { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 250;
      end_line = 250;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let future_received_at = \
      SystemTime::now().duration_since(UNIX_EPOCH)?.as_secs();" };
    { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 477;
      end_line = 484;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = Command::new(std::env::current_exe()?) .args([ \
      \"--exact\", std::thread::current().name().unwrap(), \
      \"--nocapture\", ]) .env(\"CODEX_AUTH_STORAGE_TEST_CHILD\", \"1\") \
      .output()?;" };
    { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 596;
      end_line = 596;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let snapshot = metrics.snapshot()?;" };
    { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 117;
      end_line = 124;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = std::process::Command::new(std::env::current_exe()?) \
      .args([ \"--exact\", std::thread::current().name().unwrap(), \
      \"--nocapture\", ]) .env(\"CODEX_AUTH_STORAGE_TEST_CHILD\", \"1\") \
      .output()?;" };
    { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 137;
      end_line = 137;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let snapshot = metrics.snapshot()?;" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 122;
      end_line = 125;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let query = Url::parse(&state.get_authorization_url().await?)? \
      .query_pairs() .into_owned() .collect();" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 490;
      end_line = 495;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let csrf_state = Url::parse(&state.get_authorization_url().await?)? \
      .query_pairs() .find(|(name, _)| name == \"state\") \
      .expect(\"authorization request should contain a CSRF state\") .1 \
      .into_owned();" };
    { source = "rmcp-client/src/parent_socket.rs"; line = 62;
      end_line = 62;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let peer = stream.peer_cred()?;" };
    { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 51;
      end_line = 53;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut listener = ServerOptions::new() .first_pipe_instance(true) \
      .create(&socket.path)?;" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 578;
      end_line = 582;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let listener_port = server .server_addr() .to_ip() .ok_or_else(|| \
      anyhow!(\"unable to determine OAuth callback listener port\"))? \
      .port();" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 728;
      end_line = 731;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let registered_callback_mode = registered_authorization .as_ref() \
      .map(|(_, metadata)| callback_mode(metadata)) .transpose()?;" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 781;
      end_line = 785;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let listener_port = server .server_addr() .to_ip() .ok_or_else(|| \
      anyhow!(\"unable to determine enterprise callback listener port\"))? \
      .port();" };
    { source = "rmcp-client/src/request_input.rs"; line = 140;
      end_line = 140;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let millis = (50_u64 << state_only_rounds.min( 3)).min( 250);" };
    { source = "rmcp-client/src/request_input.rs"; line = 148;
      end_line = 148;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let input_responses = (!responses.is_empty()).then_some(responses);" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 720;
      end_line = 720;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let protocol_mode = \
      protocol_mode.stdio_mode(requested_stdio_version.as_deref())?;" };
    { source = "rmcp-client/src/stdio_handshake.rs"; line = 72;
      end_line = 72;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let supported = error.data.as_ref()?.get(\"supported\")?;" };
    { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 1052;
      end_line = 1056;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let runtime = tokio::runtime::Builder::new_multi_thread() \
      .worker_threads(1) .max_blocking_threads(1) .enable_all() .build()?;" };
    { source = "rmcp-client/src/streamable_http_retry.rs"; line = 183;
      end_line = 183;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let error = transport.error.downcast_ref()?;" };
    { source = "rmcp-client/src/utils.rs"; line = 34;
      end_line = 34;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let value = std::path::absolute(value)?.into_os_string();" };
    { source = "rmcp-client/src/www_authenticate.rs"; line = 19;
      end_line = 19;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let scheme = segments.first()?.split_ascii_whitespace().next()?;" };
    { source = "rmcp-client/src/www_authenticate.rs"; line = 26;
      end_line = 26;
      pattern_kind = "tuple";
      context = "block-head";
      terminator = "semicolon";
      text = "let (key, raw) = segment.split_once('=')?;" };
    { source = "rmcp-client/src/www_authenticate.rs"; line = 27;
      end_line = 27;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let name = key.split_ascii_whitespace().last()?;" };
    { source = "rmcp-client/src/www_authenticate.rs"; line = 37;
      end_line = 37;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let url = Url::parse(value).or_else(|_| resource.join(value)).ok()?;" };
    { source = "rmcp-client/src/www_authenticate.rs"; line = 205;
      end_line = 205;
      pattern_kind = "tuple";
      context = "block-head";
      terminator = "semicolon";
      text = "let (name, value) = segment.trim().split_once('=')?;" };
    { source = "rmcp-client/src/www_authenticate.rs"; line = 212;
      end_line = 212;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let quoted_value = quoted_value.strip_suffix('\"')?;" };
    { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 245;
      end_line = 250;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let env = (mode == McpProtocolMode::V20260728).then(|| { \
      HashMap::from([( OsString::from(\"CODEX_MCP_PROTOCOL_VERSION\"), \
      OsString::from(\"2026-07-28\"), )]) });" };
    { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 537;
      end_line = 537;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let permit = catalog.try_acquire()?;" };
    { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 45;
      end_line = 58;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(std::env::current_exe()?) \
      .arg(\"--exact\") \
      .arg(\"local_stdio_inherits_ca_certificate_variables_child\") \
      .arg(\"--ignored\") .current_dir(&source_dir) .envs( \
      CUSTOM_CA_ENV_KEYS .into_iter() .map(|name| (name, \
      \"certs/custom-ca.pem\")), ) .env(\"CODEX_CA_CERTIFICATE\", \"\") \
      .env(\"REQUESTS_CA_BUNDLE\", requests_ca_bundle) \
      .env(\"CODEX_MCP_TEST_SERVER_CWD\", &server_dir) .output()?;" };
    { source = "rmcp-client/tests/stdio_descriptor_boundary.rs"; line = 83;
      end_line = 87;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let control = Command::new(&python) .arg(&script) .arg(\"probe\") \
      .arg(&sentinel_arg) .output()?;" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 435;
      end_line = 438;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let authorization_server_issuer = authorization_metadata[\"issuer\"] \
      .as_str() .ok_or_else(|| anyhow::anyhow!(\"authorization metadata \
      should include issuer\"))? .to_string();" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 473;
      end_line = 474;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let encoded = base64::engine::general_purpose::STANDARD \
      .encode(format!(\"test-client-id:{CLIENT_SECRET}\"));" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1106;
      end_line = 1108;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut server = \
      stack.effective_config()[\"mcp_servers\"][SERVER_NAME] .clone() \
      .try_into()?;" };
    { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 420;
      end_line = 420;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let calls_after_seed = state.entries_built.load(Ordering::SeqCst);" };
    { source = "rmcp-client/tests/streamable_http_recovery/telemetry_tests.rs"; line = 118;
      end_line = 118;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let snapshot = metrics.snapshot()?;" };
    { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 318;
      end_line = 322;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut child = Command::new(streamable_http_server_bin()?) \
      .kill_on_drop(true) .env(\"MCP_STREAMABLE_HTTP_BIND_ADDR\", \
      \"127.0.0.1:0\") .env(\"MCP_STREAMABLE_HTTP_BOUND_ADDR_FILE\", \
      &bound_addr_path) .spawn()?;" };
    { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 350;
      end_line = 357;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut child = \
      Command::new(codex_utils_cargo_bin::cargo_bin(\"codex\")?) \
      .args([\"exec-server\", \"--listen\", \"ws://127.0.0.1:0\"]) \
      .stdin(Stdio::null()) .stdout(Stdio::piped()) \
      .stderr(Stdio::inherit()) .kill_on_drop(true) .env(\"CODEX_HOME\", \
      codex_home.path()) .spawn()?;" };
  ]
