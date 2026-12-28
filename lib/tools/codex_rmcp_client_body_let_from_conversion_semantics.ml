(* Completeness deepening round 47 (2026-12-25, tools
   line): body-level remaining conversion-constructor
   let bindings [let <pat> = <Path>::from..(<args>);]
   (490 occurrences over 17 of the 18 owning crates;
   see codex_body_let_from_conversion_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the rmcp-client share: 72 occurrences
   (test-file 37; rmcp-client 72)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple] / [struct-pattern]),
   ctor_kind (the conversion family of the
   [::from..] head), context (what immediately
   precedes the binding), terminator ([semicolon])
   and binding text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  ococ overlap: OCaml conversions are plain
   functions with no [From] trait or [::from..]
   constructor convention to transcribe, registered
   only, no replacement. *)

open Codex_body_let_from_conversion_semantics

let bodied_occurrences = 72

let all_occurrences : let_from_conversion list = [
  { source = "rmcp-client/src/auth_status.rs"; line = 488; end_line = 488;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let headers = HashMap::from([(\"Authorization\".to_string(), \
      \"Bearer host\".to_string())]);" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 514; end_line = 514;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let status = StatusCode::from_u16(request.status).map_err(|_| \
      StatusCode::BAD_REQUEST)?;" };
  { source = "rmcp-client/src/ema_claims.rs"; line = 43; end_line = 44;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let claims = serde_json::from_slice(&URL_SAFE_NO_PAD.decode(pa\
      yload)?) .map_err(|_| anyhow!(\"invalid identity assertion JWT\
       claims\"))?;" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 535; end_line = 535;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let detail = EmaErrorDetail::from_error(&error.context(SENTINE\
      L));" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 154; end_line = 154;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let skew = Duration::from_secs(30).min(lifetime / 2);" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 164; end_line = 167;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut events = SseStream::from_bytes_stream(futures::stream:\
      :iter([Ok::<_, std::convert::Infallible>( response.body().as_s\
      lice(), )]));" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 176; end_line = 176;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let message = serde_json::from_str(&data).ok()?;" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 642; end_line = 642;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let home = std::path::PathBuf::from(std::env::var(\"CODEX_HOME\
      \")?);" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 99; end_line = 99;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let home = PathBuf::from(std::env::var(\"CODEX_HOME\")?);" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 369; end_line = 369;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let terminal_event_count = u64::from(response.exited) + u64::f\
      rom(response.closed);" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 790; end_line = 791;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let response = serde_json::from_slice(data.as_bytes()) .map_er\
      r(StreamableHttpError::Deserialize)?;" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 839; end_line = 840;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response_message = serde_json::from_slice(&body).map_err(S\
      treamableHttpError::Deserialize)?;" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1158; end_line = 1159;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let value = HeaderValue::from_str(&value) .map_err(|error| Str\
      eamableHttpError::Client(map_error(error.to_string())))?;" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1683; end_line = 1683;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let budget = Duration::from_secs(9);" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 81; end_line = 81;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = StatusCode::from_u16(response.status).ok();" };
  { source = "rmcp-client/src/local_stdio_io/windows_tests.rs"; line = 30; end_line = 30;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transfer_timeout = Duration::from_secs(5);" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 203; end_line = 203;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "block-head"; terminator = "semicolon";
    text = "let probe_timeout = Duration::from_secs(3).clamp(limit / 2, li\
      mit - limit / 4);" };
  { source = "rmcp-client/src/oauth.rs"; line = 429; end_line = 429;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "block-head"; terminator = "semicolon";
    text = "let duration = Duration::from_secs(seconds);" };
  { source = "rmcp-client/src/oauth.rs"; line = 1887; end_line = 1887;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let entry = FallbackTokenEntry::from(&tokens);" };
  { source = "rmcp-client/src/oauth.rs"; line = 1976; end_line = 1976;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let duration = Duration::from_secs(600);" };
  { source = "rmcp-client/src/oauth.rs"; line = 2115; end_line = 2115;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expires_in = Duration::from_secs(3600);" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 280; end_line = 282;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconstructed_deadline = Duration::from_secs(reloaded.toke\
      n_received_at.expect(\"token receipt time\")) + expires_in;" };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 283; end_line = 283;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_deadline = Duration::from_millis(expected_deadlin\
      e);" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 109; end_line = 109;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expires_in = Duration::from_secs(3600);" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 561; end_line = 561;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let originator = AuthStorageOriginator::from_client_name(\"cod\
      ex_vscode\");" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 686; end_line = 699;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut tags = BTreeMap::from([ (\"store\".into(), store.into(\
      )), ( \"lock_mode\".into(), if operation == \"load\" { \"share\
      d\" } else { \"exclusive\" } .into(), ), (\"operation\".into()\
      , operation.into()), (\"originator\".into(), \"codex_vscode\".\
      into()), ]);" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 36; end_line = 46;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = AuthStorageOriginator::from_client_name(\"codex\
      _vscode\") .sync_scope(|| { resolve_oauth_tokens_from_store_po\
      licy( &store, &tokens.server_name, &tokens.url, OAuthCredentia\
      lsStoreMode::Auto, AuthKeyringBackendKind::Direct, ) })? .unwr\
      ap();" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 167; end_line = 179;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let mut attributes = BTreeMap::from([ (\"credential_kind\", \"\
      mcp\"), (\"store_mode\", \"auto\"), (\"selected_store\", \"dir\
      ect_keyring\"), (\"actual_store\", \"direct_keyring\"), (\"ope\
      ration\", \"load\"), (\"secure_outcome\", \"success\"), (\"out\
      come\", \"success\"), (\"fallback_reason\", \"none\"), (\"secu\
      re_error\", \"none\"), (\"storage_phase\", \"policy\"), (\"ori\
      ginator\", \"codex_vscode\"), ]);" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 319; end_line = 329;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = AuthStorageOriginator::from_client_name(\"codex\
      _vscode\") .sync_scope(|| { resolve_oauth_tokens_from_store_po\
      licy( &keyring, &tokens.server_name, &tokens.url, OAuthCredent\
      ialsStoreMode::Auto, AuthKeyringBackendKind::Direct, ) })? .un\
      wrap();" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 407; end_line = 408;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authority = AuthStorageOriginator::from_client_name(\"code\
      x_vscode\") .sync_scope(ResolvedOAuthCredentialStore::file);" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 439; end_line = 439;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let form = std::str::from_utf8(params.body.as_ref()?.as_ref())\
      .ok()?;" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 204; end_line = 204;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let token = OwnedHandle::from_raw_handle(token);" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 388; end_line = 390;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let response = Response::from_string( \"Authentication complet\
      e. You may close this window.\", );" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 407; end_line = 407;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let response = Response::from_string(error.to_string()).with_s\
      tatus_code(400);" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 417; end_line = 418;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let response = Response::from_string(\"Invalid OAuth callback\
      \").with_status_code(400);" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 843; end_line = 843;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout = Duration::from_secs(timeout_secs as u64);" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 143; end_line = 143;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let program = OsString::from(&env.program_name);" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 212; end_line = 212;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let mut path = OsString::from(dir.as_os_str());" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 232; end_line = 232;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let mut path_ext = OsString::from(\".CMD;\");" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 111; end_line = 113;
    pattern_kind = "mut-ident"; ctor_kind = "json-deserialize";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut conflicting = serde_json::from_value( json!({\"x-codex\
      -turn-metadata\":{\"turn_id\":\"one\",\"extra\":\"core-owned\"\
      }}), )?;" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 133; end_line = 133;
    pattern_kind = "mut-ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut meta = serde_json::from_value(json!({(turn):original.t\
      o_string()}))?;" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 140; end_line = 140;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = serde_json::from_value(json!({(turn):{\"mcp_req\
      uest_meta\":enriched}}))?;" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 267; end_line = 267;
    pattern_kind = "mut-ident"; ctor_kind = "json-deserialize";
    context = "block-head"; terminator = "semicolon";
    text = "let mut meta = serde_json::from_value(json!({(turn): original}\
      )).unwrap();" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 293; end_line = 293;
    pattern_kind = "mut-ident"; ctor_kind = "json-deserialize";
    context = "block-head"; terminator = "semicolon";
    text = "let mut meta = serde_json::from_value(json!({(turn): invalid})\
      ).unwrap();" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2360; end_line = 2360;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delay = Duration::from_millis(retry_delay_ms);" };
  { source = "rmcp-client/src/service_error_tests.rs"; line = 20; end_line = 26;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let transport = DynamicTransportError::from_parts( \"streamabl\
      e_http\", TypeId::of::<()>(), Box::new(StreamableHttpError::Cl\
      ient( StreamableHttpClientAdapterError::HttpRequest(cause), ))\
      , );" };
  { source = "rmcp-client/src/service_error_tests.rs"; line = 29; end_line = 29;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = Error::from(error.redact_task_http_error());" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 1187; end_line = 1191;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let overrides = HashMap::from([ (\"SYSTEMDRIVE\".to_string(), \
      \"D:\".to_string()), (\"LOCALAPPDATA\".to_string(), r\"D:\\Mcp\
      Profile\".to_string()), (\"EXPLICIT_ONLY\".to_string(), \"conf\
      igured\".to_string()), ]);" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 126; end_line = 126;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delay = Duration::from_millis(delay_ms);" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 179; end_line = 179;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "block-head"; terminator = "semicolon";
    text = "let delay = Duration::from_millis(*STREAMABLE_HTTP_RETRY_DELAY\
      S_MS.get(attempt)?);" };
  { source = "rmcp-client/src/tool_task.rs"; line = 391; end_line = 393;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "block-head"; terminator = "semicolon";
    text = "let error = serde_json::from_value(Value::Object(error)).map_e\
      rr(|_| { ClientOperationError::Service(ServiceError::Unexpecte\
      dResponse) })?;" };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 33; end_line = 33;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let near_expiry = Duration::from_millis( 350);" };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 35; end_line = 35;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expired = Duration::from_millis( 400);" };
  { source = "rmcp-client/src/user_verification.rs"; line = 89; end_line = 89;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let reason = UserVerificationReason::from_meta(response.meta.a\
      s_ref());" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 185; end_line = 188;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = DiscoverResult::from_server_info( vec![ProtocolVe\
      rsion::V_2026_07_28], InitializeResult::default(), );" };
  { source = "rmcp-client/src/utils.rs"; line = 224; end_line = 224;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = OsString::from(&value);" };
  { source = "rmcp-client/src/utils.rs"; line = 245; end_line = 245;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = OsString::from(value);" };
  { source = "rmcp-client/src/utils.rs"; line = 257; end_line = 257;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let custom_value = OsString::from(\"from-env\");" };
  { source = "rmcp-client/src/utils.rs"; line = 280; end_line = 280;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let local_value = OsString::from(\"from-local-env\");" };
  { source = "rmcp-client/src/utils.rs"; line = 348; end_line = 348;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let raw_path = std::ffi::OsStr::from_bytes(b\"/tmp/codex-\\xFF\
      /bin\");" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1744; end_line = 1747;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let env = HashMap::from([( OsString::from(\"CODEX_MCP_PROTOCOL\
      _VERSION\"), OsString::from(\"1999-01-01\"), )]);" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 439; end_line = 439;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout = Duration::from_secs( 5);" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 479; end_line = 479;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout = Duration::from_secs( 5);" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 515; end_line = 515;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "block-head"; terminator = "semicolon";
    text = "let minute = Duration::from_secs( 60);" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 76; end_line = 79;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let npm_override = HashMap::from([( OsString::from(\"NPM_CONFI\
      G_CAFILE\"), OsString::from(\"explicit/custom-ca.pem\"), )]);" };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 83; end_line = 86;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut env = HashMap::from([( OsString::from(\"MCP_TEST_OVERS\
      IZED_TOOL_DESCRIPTION\"), OsString::from(\"1\"), )]);" };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 149; end_line = 162;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env = HashMap::from([ ( OsString::from(\"MCP_TEST_CONSOLE_\
      STATE_FILE\"), console_state_file.clone().into_os_string(), ),\
       ( OsString::from(\"MCP_TEST_PID_FILE\"), server_pid_file.clon\
      e().into_os_string(), ), ( OsString::from(\"MCP_TEST_SERVER_BI\
      NARY\"), server.clone().into(), ), ]);" };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 231; end_line = 244;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut env = HashMap::from([ ( OsString::from(\"MCP_TEST_PID_\
      FILE\"), server_pid_file.clone().into(), ), ( OsString::from(\
      \"MCP_TEST_DESCENDANT_PID_FILE\"), descendant_pid_file.clone()\
      .into(), ), ( OsString::from(\"MCP_TEST_BREAKAWAY_DENIED_FILE\
      \"), breakaway_denied_file.clone().into(), ), ]);" };
  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 212; end_line = 216;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let captured_logs = String::from_utf8(std::mem::take( &mut *lo\
      gs .lock() .map_err(|_| anyhow::anyhow!(\"log buffer lock\"))?\
      , ))?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1082; end_line = 1084;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "block-head"; terminator = "semicolon";
    text = "let file = codex_config::AbsolutePathBuf::from_absolute_path( \
      std::env::current_dir()?.join(\"config.toml\"), )?;" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 398; end_line = 398;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let home = std::path::PathBuf::from(std::env::var_os(\"CODEX_H\
      OME\").context(\"isolated home\")?);" };
  { source = "rmcp-client/tests/streamable_http_recovery/telemetry_tests.rs"; line = 53; end_line = 70;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = AuthStorageOriginator::from_client_name(\"codex_v\
      scode\") .scope(async { let client = RmcpClient::new_streamabl\
      e_http_client( \"recovery-telemetry\", &url, None, None, None,\
       OAuthCredentialsStoreMode::File, AuthKeyringBackendKind::Dire\
      ct, Environment::default_for_tests().get_http_client(), None, \
      ) .await?; initialize_client(&client).await?; anyhow::Ok(clien\
      t) }) .await?;" };
]
