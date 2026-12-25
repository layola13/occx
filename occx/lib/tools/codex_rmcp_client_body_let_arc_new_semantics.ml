(* Completeness deepening round 46 (2026-12-25, tools
   line): body-level remaining Arc::new let bindings
   [let <name> = Arc::new(<inner>);] (547
   occurrences over 13 of the 18 owning crates; see
   codex_body_let_arc_new_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   rmcp-client share: 91 occurrences (test-file 78)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] /
   [mut-ident]), inner_kind (the shape of the value
   moved into the Arc), context (what immediately
   precedes the binding), terminator ([semicolon])
   and binding text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  ococ overlap: OCaml values are already
   heap-shared and the GC replaces the strong count;
   there is no Arc/Weak distinction to transcribe,
   registered only, no replacement. *)

open Codex_body_let_arc_new_semantics

let bodied_occurrences = 91

let all_occurrences : let_arc_new list = [

  { source = "rmcp-client/src/auth_status.rs"; line = 765; end_line = 765;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let http_client = Arc::new(RecordingHttpClient::default());" };
  { source = "rmcp-client/src/auth_status.rs"; line = 792; end_line = 792;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let http_client = Arc::new(RecordingHttpClient::default());" };
  { source = "rmcp-client/src/auth_status.rs"; line = 816; end_line = 816;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let http_client = Arc::new(RecordingHttpClient::default());" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1127; end_line = 1127;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let barrier = Arc::new(Barrier::new(args.participants));" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 252; end_line = 252;
    pattern_kind = "ident"; inner_kind = "macro";
    context = "block-head"; terminator = "semicolon";
    text = "let expected = Arc::new(format!(\"Bearer {token}\"));" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 258; end_line = 258;
    pattern_kind = "ident"; inner_kind = "macro";
    context = "block-head"; terminator = "semicolon";
    text = "let expected = Arc::new(format!(\"Bearer {token}\"));" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 127; end_line = 127;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let send_elicitation = Arc::new(send_elicitation);" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 134; end_line = 145;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let source = Arc::new(Source { endpoint: Url::parse(endpoint).expe\
      ct(\"endpoint\"), renewals: AtomicUsize::new(0), valid: AtomicBool\
      ::new(true), invalidate_on_refresh: AtomicBool::new(false), creden\
      tial_gate: Mutex::new( None), renewal_gate: Mutex::new( None), ren\
      ewal_error: Mutex::new( None), active_leases: AtomicUsize::new( 0)\
      , renewal_with_lease: AtomicBool::new( false), lock_identity: Mute\
      x::new(None), });" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 214; end_line = 214;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current = Arc::new(AtomicBool::new(true));" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 267; end_line = 267;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let receiver = Arc::new(Mutex::new(Some(receiver)));" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 415; end_line = 415;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new(client);" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 138; end_line = 146;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let client = Arc::new(OAuthHttpClientAdapter::new_with_redirect_mo\
      de( Arc::new(RouteAwareHttpClient::new(HttpClientFactory::new( Out\
      boundProxyPolicy::ReqwestDefault, ))), build_default_headers( None\
      , None)?, &issuer, false, StreamableHttpRedirectMode::Legacy, )?);" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 143; end_line = 150;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let paused_client = Arc::new(PausedSetupHttpClient { inner: Arc::n\
      ew(RouteAwareHttpClient::new(HttpClientFactory::new( OutboundProxy\
      Policy::ReqwestDefault, ))), should_pause: AtomicBool::new(true), \
      entered: Notify::new(), release: Notify::new(), });" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 43; end_line = 43;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let available_bytes = Arc::new(Semaphore::new(MAX_QUEUED_EVENT_NOT\
      IFICATION_BYTES));" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 152; end_line = 156;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let process = Arc::new(BlockingFirstWriteProcess { process_id: Pro\
      cessId::from(\"mcp-stdio-test\"), writes: StdMutex::new(Vec::new()\
      ), release_first_write: AtomicBool::new(false), });" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 206; end_line = 216;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let process = Arc::new(RetainedReadProcess { process_id: ProcessId\
      ::from(\"mcp-stdio-lost-output\"), response: retained_read_respons\
      e( vec![recovered_output( 6, ExecOutputStream::Stdout, br#\"{\"jso\
      nrpc\":\"2.0\",\"id\":1,\"result\":{}}\"#, )], 7, ), });" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 245; end_line = 248;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let process = Arc::new(RetainedReadProcess { process_id: ProcessId\
      ::from(\"mcp-stdio-evicted-output\"), response: retained_read_resp\
      onse(Vec::new(), 7), });" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 268; end_line = 290;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let process = Arc::new(RetainedReadProcess { process_id: ProcessId\
      ::from(\"mcp-stdio-duplicate-output\"), response: retained_read_re\
      sponse( vec![ recovered_output( 4, ExecOutputStream::Stdout, b\"du\
      plicate output\\n\", ), recovered_output( 5, ExecOutputStream::Std\
      out, b\"recovered stdout\\n\", ), recovered_output( 6, ExecOutputS\
      tream::Stderr, b\"recovered stderr\\n\", ), ], 7, ), });" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 330; end_line = 333;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = Arc::new(RetainedReadProcess { process_id: ProcessId\
      ::from(\"mcp-stdio-recovered-output\"), response, });" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 358; end_line = 361;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = Arc::new(RetainedReadProcess { process_id: ProcessId\
      ::from(\"mcp-stdio-failed-process\"), response, });" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1031; end_line = 1031;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initializations = Arc::new(AtomicUsize::new(0));" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1033; end_line = 1033;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let slow_started = Arc::new(Notify::new());" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1035; end_line = 1035;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sibling_started = Arc::new(Notify::new());" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1087; end_line = 1087;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resumed = Arc::new(Notify::new());" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1108; end_line = 1108;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deleted = Arc::new(Notify::new());" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1109; end_line = 1109;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let old_deleted = Arc::new(Notify::new());" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1129; end_line = 1144;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let http = Arc::new(FloodGateHttpClient { inner: RouteAwareHttpCli\
      ent::new(HttpClientFactory::new( OutboundProxyPolicy::ReqwestDefau\
      lt, )), started: Notify::new(), release: Default::default(), expir\
      y_started: Notify::new(), expiry_release: Default::default(), stal\
      l_initialize_body: matches!( config.handshake, RecoveryHandshake::\
      StalledInitializeJson | RecoveryHandshake::StalledInitializeSse ),\
       gate_recovery_delete: config.handshake == RecoveryHandshake::Init\
      ializedFailure, delete_started: Notify::new(), delete_release: Def\
      ault::default(), });" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1151; end_line = 1165;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let client = Arc::new( crate::RmcpClient::new_streamable_http_clie\
      nt_with_protocol_mode( \"fixture\", &format!(\"{}/mcp\", server.ur\
      i()), Some(\"fixture-token\".to_string()), None, None, Default::de\
      fault(), Default::default(), http.clone(), None, config.protocol_m\
      ode, ) .await?, );" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 104; end_line = 104;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let recorder = Arc::new(RecordingRedirectHttpClient::default());" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 132; end_line = 136;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let recorder = Arc::new(RecordingRedirectHttpClient { delay, loop_\
      redirects: true, ..Default::default() });" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 252; end_line = 252;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let recorder = Arc::new(RecordingRedirectHttpClient::default());" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 363; end_line = 363;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let barrier = Arc::new(Barrier::new( 2));" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 187; end_line = 191;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = Arc::new( RefreshCredentialLock::acquire_for_server(&s\
      elf.inner.server_name, &self.inner.url) .await .map_err(credential\
      _store_error)?, );" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 619; end_line = 619;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(TokioMutex::new(authorization_manager_for(&\
      initial).await?));" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 952; end_line = 952;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release_response_rx = Arc::new(std::sync::Mutex::new(release_r\
      esponse_rx));" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1313; end_line = 1319;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let oauth_http_client = Arc::new(OAuthHttpClientAdapter::new( Arc:\
      :new(RouteAwareHttpClient::new(HttpClientFactory::new( OutboundPro\
      xyPolicy::ReqwestDefault, ))), HeaderMap::new(), &tokens.url, ));" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 406; end_line = 406;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(Mutex::new(authorization_manager_for(&initi\
      al).await?));" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1169; end_line = 1169;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registration_requests = Arc::new(AtomicUsize::new(0));" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1378; end_line = 1378;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token_requests = Arc::new(AtomicUsize::new(0));" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1495; end_line = 1495;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let http_client = Arc::new(RecordingHttpClient::default());" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1574; end_line = 1574;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let http_client = Arc::new(RecordingHttpClient::default());" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1657; end_line = 1657;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let http_client = Arc::new(RecordingHttpClient::default());" };
  { source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs"; line = 69; end_line = 76;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let http = Arc::new(GatedDeleteClient { inner: RouteAwareHttpClien\
      t::new(HttpClientFactory::new( OutboundProxyPolicy::ReqwestDefault\
      , )), started: Notify::new(), release: CancellationToken::new(), c\
      ompleted: Notify::new(), });" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 92; end_line = 92;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let hook = Arc::new(PrepareOnce::default());" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2532; end_line = 2538;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let oauth_http_client = Arc::new(OAuthHttpClientAdapter::new_with_\
      redirect_mode( http_client.clone(), default_headers.clone(), url, \
      has_configured_headers, redirect_mode, )?);" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2595; end_line = 2595;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let auth_manager = Arc::new(Mutex::new(manager));" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 713; end_line = 715;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(Mutex::new( AuthorizationManager::new(\"htt\
      ps://example.test/mcp\").await?, ));" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 726; end_line = 730;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let replacement = Arc::new(ReadySession { service: Arc::clone(&pre\
      vious.service), oauth: Some(oauth), session_expired: previous.sess\
      ion_expired.clone(), });" };
  { source = "rmcp-client/tests/foreign_stdio_cwd.rs"; line = 48; end_line = 48;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let backend = Arc::new(RecordingExecBackend::default());" };
  { source = "rmcp-client/tests/foreign_stdio_cwd.rs"; line = 49; end_line = 49;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let launcher = Arc::new(ExecutorStdioServerLauncher::new(backend.c\
      lone()));" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 291; end_line = 291;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let observed = Arc::new(Mutex::new(Vec::<Value>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 657; end_line = 657;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let observed = Arc::new(Mutex::new(Vec::<Value>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 814; end_line = 814;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let observed = Arc::new(Mutex::new(Vec::<String>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 967; end_line = 967;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let observed = Arc::new(Mutex::new(Vec::<String>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1011; end_line = 1011;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let observed = Arc::new(Mutex::new(Vec::<String>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1066; end_line = 1066;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let observed = Arc::new(Mutex::new(Vec::<String>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1168; end_line = 1168;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let observed = Arc::new(Mutex::new(Vec::<String>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1411; end_line = 1411;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let observed = Arc::new(Mutex::new(Vec::<String>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1663; end_line = 1663;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let observed = Arc::new(Mutex::new(Vec::<String>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 93; end_line = 93;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handshakes = Arc::new(AtomicUsize::new(0));" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 94; end_line = 94;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let calls = Arc::new(AtomicUsize::new(0));" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 130; end_line = 130;
    pattern_kind = "ident"; inner_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let padding = Arc::new(\"x\".repeat(MAX_MCP_MESSAGE_BYTES + 1));" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 196; end_line = 196;
    pattern_kind = "ident"; inner_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let padding = Arc::new(\"x\".repeat(MAX_MCP_MESSAGE_BYTES + 1));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 304; end_line = 304;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inputs = Arc::new(Mutex::new(Vec::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 365; end_line = 365;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let calls = Arc::new(Mutex::new(Vec::<Value>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 366; end_line = 366;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sessions = Arc::new(Mutex::new(Vec::<String>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 495; end_line = 495;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let elicitation_modes = Arc::new(Mutex::new(Vec::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 532; end_line = 532;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let calls = Arc::new(Mutex::new(Vec::<Value>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 590; end_line = 590;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let elicitation_modes = Arc::new(Mutex::new(Vec::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 632; end_line = 632;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let calls = Arc::new(Mutex::new(Vec::<Value>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 695; end_line = 695;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let elicitation_modes = Arc::new(Mutex::new(Vec::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 722; end_line = 722;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let states = Arc::new(Mutex::new(Vec::<Option<String>>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 771; end_line = 771;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let elicitation_modes = Arc::new(Mutex::new(Vec::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 168; end_line = 168;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inputs = Arc::new(Mutex::new(Vec::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 218; end_line = 218;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inputs = Arc::new(Mutex::new(Vec::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 333; end_line = 333;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inputs = Arc::new(Mutex::new(Vec::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 346; end_line = 346;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prompts_ready = Arc::new(Notify::new());" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 411; end_line = 411;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let polled = Arc::new(Notify::new());" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 412; end_line = 412;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancelled = Arc::new(Notify::new());" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 471; end_line = 471;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ready = Arc::new(ResultReady(Notify::new()));" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 621; end_line = 621;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let cancelled = Arc::new(Notify::new());" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 950; end_line = 950;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let prompts = Arc::new(AtomicUsize::new(0));" };
  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 118; end_line = 118;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let observed = Arc::new(Mutex::new(Vec::<String>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 170; end_line = 170;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let observed = Arc::new(Mutex::new(Vec::<String>::new()));" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 80; end_line = 80;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let elicitation_count = Arc::new(AtomicUsize::new(0));" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 163; end_line = 163;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth = Arc::new(RevocableAuth::default());" };
  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 124; end_line = 137;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new( RmcpClient::new_stdio_client( stdio_server_\
      bin()?.into(), Vec::<OsString>::new(), Some(HashMap::from([( OsStr\
      ing::from(\"MCP_TEST_PID_FILE\"), OsString::from(server_pid_file_s\
      tr), )])), &[], None, Arc::new(LocalStdioServerLauncher::new(std::\
      env::current_dir()?)), ) .await?, );" };
  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 74; end_line = 74;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let logs = Arc::new(Mutex::new(Vec::new()));" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 770; end_line = 770;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovery_count = Arc::new(AtomicUsize::new(0));" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 267; end_line = 267;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let state = Arc::new(TestKeyringState::default());" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 394; end_line = 394;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let state = Arc::new(TestKeyringState::default());" };
]
