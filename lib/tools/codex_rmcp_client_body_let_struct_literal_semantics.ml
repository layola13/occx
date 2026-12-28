(* Completeness deepening round 45 (2026-12-25, tools
   line): body-level remaining struct-literal let
   bindings [let <name> = <Path> { .. };] (534
   occurrences over 17 of the 18 owning crates; see
   codex_body_let_struct_literal_semantics for the
   census definition, the 64,250 primary-lens total
   and the shared semantic core).  This module bodies
   the rmcp-client share: 50 occurrences (test-file 27)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] /
   [mut-ident]), head_kind ([plain] / [qualified] /
   [self] / [turbofish]), context (what immediately
   precedes the binding), terminator ([semicolon] /
   [try-semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap:
   OCaml record construction [{ field = value; .. }]
   has no struct-update spread and no variant
   struct-literal form; registered only, no
   replacement. *)

open Codex_body_let_struct_literal_semantics

let bodied_occurrences = 50

let all_occurrences : let_struct_literal list = [

  { source = "rmcp-client/src/auth_status.rs"; line = 903; end_line = 906;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_server = TestServer { url: format!(\"http://{addres\
      s}/mcp\"), handle, };" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 891; end_line = 898;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let form = ElicitRequestParams::FormElicitationParams { meta: So\
      me(meta.into()), message: args.message, requested_schema: Elicit\
      ationSchema::builder() .required_string_property(\"answer\", |s|\
       s) .build() .map_err(|error| McpError::internal_error(error.to_\
      string(), None))?, };" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 440; end_line = 444;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = CreateElicitationResultWithMeta { action, content, \
      meta, };" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 536; end_line = 539;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transport_error = EmaTokenSourceError::Unexpected { credenti\
      al: EmaCredentialKind::Keyring, detail, };" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 410; end_line = 414;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = CloudConfigBundleSnapshot { bundle: Ok(None),\
       binding: None, config_server: None, };" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 158; end_line = 171;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let params = HttpRequestParams { method: \"POST\".to_string(), u\
      rl: endpoint.to_string(), headers: vec![HttpHeader { name: \"Aut\
      horization\".to_string(), value: \"discard-me\".to_string(), val\
      ue_env_var: None, }], body: Some(br#\"{\"method\":\"tools/call\"\
      }\"#.to_vec().into()), timeout_ms: Some(5000), redirect_policy: \
      HttpRedirectPolicy::Follow, request_id: \"operation\".to_string(\
      ), stream_response: false, };" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 239; end_line = 248;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let client = EmaDiscoveryClient { inner: OAuthHttpClientAdapter:\
      :new_with_redirect_mode( request.http_client, build_default_head\
      ers(  None,   None)?, request.server_url,   false, StreamableHtt\
      pRedirectMode::Legacy, )?, deadline: Instant::now() + EMA_DISCOV\
      ERY_TIMEOUT, };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 808; end_line = 811;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancellation = EventStreamCancellation { request_id: request\
      .id.clone(), cancellations: Arc::clone(&self.event_stream_cancel\
      lations), };" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1409; end_line = 1412;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let config = Reply404FixtureConfig { handshake: RecoveryHandshak\
      e::InitializedFailure, ..Default::default() };" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 183; end_line = 193;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut params = HttpRequestParams { method: method.to_string(),\
       headers: headers([ (\"x-api-key\", \"sensitive-key\"), (\"proxy\
      -authorization\", \"sensitive-proxy-credentials\"), (\"referer\"\
      , \"https://stale.example/\"), ]), body: (method == \"POST\").th\
      en(|| b\"sensitive-body\".to_vec().into()), stream_response: met\
      hod != \"DELETE\", ..request(format!(\"{}/start\", server.uri())\
      ) };" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 363; end_line = 369;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let params = HttpRequestParams { method: method.to_string(), hea\
      ders: headers([(\"x-api-key\", \"sensitive-key\")]), body: (meth\
      od == \"POST\").then(|| b\"sensitive-body\".to_vec().into()), st\
      ream_response: method != \"DELETE\", ..request(format!(\"{}/star\
      t\", server.uri())) };" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 510; end_line = 523;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let params = HttpRequestParams { method: \"POST\".to_string(), u\
      rl: url.clone(), headers: vec![HttpHeader { name: \"aUtHoRiZaTiO\
      n\".to_string(), value: \"Bearer oauth-token\".to_string(), valu\
      e_env_var: None, }], body: None, timeout_ms: Some(5_000), redire\
      ct_policy: HttpRedirectPolicy::Follow, request_id: \"oauth-chall\
      enge\".to_string(), stream_response: streamed, };" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 565; end_line = 575;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = HttpHeadersClient { inner: Arc::new(RouteAwareHttpC\
      lient::new(HttpClientFactory::new( OutboundProxyPolicy::ReqwestD\
      efault, ))), provider: HttpHeadersProvider::new( \"http://exampl\
      e.com/mcp\", &McpHttpHeadersHelper::new(command), temp.path().to\
      _path_buf(), ) .expect(\"provider\"), };" };
  { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 84; end_line = 88;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attributes = SECURITY_ATTRIBUTES { nLength: u32::try_from(si\
      ze_of::<SECURITY_ATTRIBUTES>()).map_err(io::Error::other)?, lpSe\
      curityDescriptor: security.0, bInheritHandle: 0, };" };
  { source = "rmcp-client/src/oauth.rs"; line = 997; end_line = 1006;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let stored = StoredOAuthTokens { server_name: self.inner.refresh\
      ed_server_name(last_credentials.as_ref()), url: self.inner.url.c\
      lone(), issuer: last_credentials .as_ref() .and_then(|previous| \
      previous.issuer.clone()), client_id, token_response: new_token_r\
      esponse, expires_at, };" };
  { source = "rmcp-client/src/oauth.rs"; line = 1128; end_line = 1135;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut stored = StoredOAuthTokens { server_name: entry.server_n\
      ame.clone(), url: entry.server_url.clone(), issuer: entry.issuer\
      .clone(), client_id: entry.client_id.clone(), token_response: Wr\
      appedOAuthTokenResponse(token_response), expires_at: entry.expir\
      es_at, };" };
  { source = "rmcp-client/src/oauth.rs"; line = 1858; end_line = 1861;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other = StoredOAuthTokens { server_name: \"other\".into(), .\
      .tokens.clone() };" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 285; end_line = 292;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens = StoredOAuthTokens { server_name: self.inner.server_\
      name.clone(), url: self.inner.url.clone(), issuer: credentials.i\
      ssuer, client_id: credentials.client_id, token_response: Wrapped\
      OAuthTokenResponse(token_response), expires_at, };" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 76; end_line = 79;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = EmaCredentialSnapshot { snapshot: StoredOAuthCred\
      entialSnapshot::new(tokens.clone(), store), version: versions.re\
      place()?, };" };
  { source = "rmcp-client/src/oauth/test_support.rs"; line = 106; end_line = 111;
    pattern_kind = "ident"; head_kind = "self";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let keyring = Self { inner, executor_thread: thread::current().i\
      d(), entered: Arc::new(Mutex::new(Some(entered_tx))), release: A\
      rc::new(Mutex::new(release_rx)), };" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 782; end_line = 788;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = OAuthRuntime::Coordinated { auth_manager, store: sto\
      re.clone(), } .refresh_if_needed() .await .expect_err(\"rejected\
       credentials must still require reauthentication\");" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 265; end_line = 269;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let error = OAuthStoreLockFailure::Timeout { store: OAuthStore::\
      Secrets, path: \"private-lock-path\".into(), acquire_timeout: du\
      ration, };" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 289; end_line = 302;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut params = HttpRequestParams { method: parts.method.to_str\
      ing(), url: parts.uri.to_string(), headers, body: (!body.is_empt\
      y()).then_some(body.into()), timeout_ms, redirect_policy: if fol\
      low_same_origin_redirects { HttpRedirectPolicy::Stop } else { re\
      direct_policy }, request_id: String::new(), stream_response: tru\
      e, };" };
  { source = "rmcp-client/src/oauth_refresh_telemetry.rs"; line = 51; end_line = 55;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let mut refresh = RefreshRequest { task: tokio::task::try_id(), \
      started: Instant::now(), outcome: \"request_dropped\", };" };
  { source = "rmcp-client/src/parent_socket_tests.rs"; line = 22; end_line = 22;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut socket = ParentSocket { path, pid: pid + 1 };" };
  { source = "rmcp-client/src/parent_socket_tests.rs"; line = 38; end_line = 41;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let socket = ParentSocket { path: dir.path().join(\"mcp\"), pid:\
       std::process::id().cast_signed(), };" };
  { source = "rmcp-client/src/parent_socket_tests.rs"; line = 65; end_line = 68;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let socket = ParentSocket { path: link.join(\"mcp\"), pid: std::\
      process::id().cast_signed(), };" };
  { source = "rmcp-client/src/parent_socket_tests.rs"; line = 78; end_line = 81;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let socket = ParentSocket { path: \"mcp\".into(), pid: std::proc\
      ess::id().cast_signed(), };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 216; end_line = 221;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let http_context = OAuthHttpContext { http_headers, env_http_hea\
      ders, http_client, redirect_mode, };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 263; end_line = 268;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let http_context = OAuthHttpContext { http_headers, env_http_hea\
      ders, http_client, redirect_mode, };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 776; end_line = 778;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = CallbackServerGuard { server: Arc::clone(&server), }\
      ;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1620; end_line = 1623;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = McpServerOAuthConfig { client_id: Some(\"test-clien\
      t\".to_string()), ..Default::default() };" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 15; end_line = 20;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let edits = McpRequestEdits { meta: vec![MetadataEdit::Remove { \
      path: vec![\"progressToken\".into()], }], ..Default::default() }\
      ;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 721; end_line = 731;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transport_recipe = TransportRecipe::Stdio { command: StdioSe\
      rverCommand::new( program, args, env, env_vars.to_vec(), cwd, pr\
      otocol_mode, ), launcher, };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 837; end_line = 854;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let transport_recipe = TransportRecipe::StreamableHttp { server_\
      name: server_name.to_string(), url: url.to_string(), bearer_toke\
      n, http_headers, env_http_headers, oauth_config: oauth_config.ma\
      p(Arc::new), store_mode, keyring_backend_kind, pinned_credential\
      _store: Arc::new(OnceLock::new()), originator: AuthStorageOrigin\
      ator::current(), http_client, auth_provider, redirect_mode, oaut\
      h_refresh_mode, request_hook, handshake: Arc::default(), };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 882; end_line = 886;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let context = InitializeContext { timeout, client_info: params, \
      send_elicitation: Arc::new(send_elicitation), };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 997; end_line = 1001;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let mut request = ListToolsRequest { method: Default::default(),\
       params, extensions: Default::default(), };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2643; end_line = 2646;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let error = ClientOperationError::Timeout { label: \"tools/list\
      \".to_string(), duration: Duration::from_nanos(29_999_999_875), \
      };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 635; end_line = 640;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transport = StdioServerTransport { inner: StdioServerTranspo\
      rtInner::Local(transport), process, local_cleanup, protocol_mode\
      , };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 1121; end_line = 1136;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut policy = ShellEnvironmentPolicy { inherit: exec_policy.i\
      nherit, ignore_default_excludes: exec_policy.ignore_default_excl\
      udes, exclude: exec_policy .exclude .iter() .map(|pattern| Envir\
      onmentVariablePattern::new_case_insensitive(pattern)) .collect()\
      , r#set: exec_policy.r#set, include_only: exec_policy .include_o\
      nly .iter() .map(|pattern| EnvironmentVariablePattern::new_case_\
      insensitive(pattern)) .collect(), use_profile: false, };" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 215; end_line = 222;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let context = InitializeContext { timeout: Some(Duration::from_s\
      ecs(5)), client_info: InitializeRequestParams::new( ClientCapabi\
      lities::default(), Implementation::new(\"test\", \"1\"), ), send\
      _elicitation: Arc::new(Box::new(|_, _| panic!(\"unexpected elici\
      tation\"))), };" };
  { source = "rmcp-client/src/tool_task.rs"; line = 287; end_line = 290;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut progress = Progress { on_progress, previous: None, };" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 128; end_line = 131;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let closed = StreamClosed { event_name: event_name.clone(), clos\
      ed: stream_closed_tx, };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 949; end_line = 956;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens = StoredOAuthTokens { server_name: SERVER_NAME.to_str\
      ing(), url: LEGACY_REFRESHABLE_SERVER_URL.to_string(), issuer: N\
      one, client_id: \"test-client-id\".to_string(), token_response: \
      WrappedOAuthTokenResponse(response), expires_at: Some(0), };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 980; end_line = 987;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens = StoredOAuthTokens { server_name: SERVER_NAME.to_str\
      ing(), url: UNEXPIRED_SERVER_URL.to_string(), issuer: None, clie\
      nt_id: \"test-client-id\".to_string(), token_response: WrappedOA\
      uthTokenResponse(response), expires_at: Some(now.saturating_add(\
        60_000)), };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1005; end_line = 1012;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens = StoredOAuthTokens { server_name: SERVER_NAME.to_str\
      ing(), url: REFRESHABLE_SERVER_URL.to_string(), issuer: Some(\"h\
      ttps://issuer.example.test\".to_string()), client_id: \"test-cli\
      ent-id\".to_string(), token_response: WrappedOAuthTokenResponse(\
      response), expires_at: Some(0), };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1061; end_line = 1068;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens = StoredOAuthTokens { server_name: SERVER_NAME.to_str\
      ing(), url: server_url.clone(), issuer: Some(std::env::var(CHILD\
      _STORED_ISSUER_ENV)?), client_id: \"test-client-id\".to_string()\
      , token_response: WrappedOAuthTokenResponse(response), expires_a\
      t: Some(0), };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1186; end_line = 1193;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens = StoredOAuthTokens { server_name: SERVER_NAME.to_str\
      ing(), url: server_url.clone(), issuer: None, client_id: \"test-\
      client-id\".to_string(), token_response: WrappedOAuthTokenRespon\
      se(response), expires_at: Some(0), };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1244; end_line = 1251;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens = StoredOAuthTokens { server_name: SERVER_NAME.to_str\
      ing(), url: server_url.clone(), issuer: Some(std::env::var(CHILD\
      _STORED_ISSUER_ENV)?), client_id: \"test-client-id\".to_string()\
      , token_response: WrappedOAuthTokenResponse(response), expires_a\
      t, };" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 202; end_line = 213;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let tokens = StoredOAuthTokens { server_name: SERVER_NAME.to_str\
      ing(), url: server_url.clone(), issuer: Some(server_url.clone())\
      , client_id: \"test-client\".to_string(), token_response: Wrappe\
      dOAuthTokenResponse(response), expires_at: Some(if revoked { u64\
      ::try_from(SystemTime::now().duration_since(UNIX_EPOCH)?.as_mill\
      is())? + 3_600_000 } else { 0 }), };" };
]
