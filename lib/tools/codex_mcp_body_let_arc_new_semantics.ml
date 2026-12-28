(* Completeness deepening round 46 (2026-12-25, tools
   line): body-level remaining Arc::new let bindings
   [let <name> = Arc::new(<inner>);] (547
   occurrences over 13 of the 18 owning crates; see
   codex_body_let_arc_new_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   codex-mcp share: 143 occurrences (test-file 120)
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

let bodied_occurrences = 143

let all_occurrences : let_arc_new list = [

  { source = "codex-mcp/src/auth_changes_tests.rs"; line = 45; end_line = 47;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new( RmcpClient::new_in_process_client(Arc::new(\
      NotificationServer(notifications))).await?, );" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 75; end_line = 75;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = Arc::new(RotatingAuth(std::sync::RwLock::new(initial.\
      clone())));" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 80; end_line = 91;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let credentials = Arc::new( AuthManager::new( home.path().to_path_\
      buf(), false, AuthCredentialsStoreMode::Ephemeral, None, None, Aut\
      hKeyringBackendKind::Direct, AuthRouteConfig::from_http_client_fac\
      tory(factory.clone()), ) .await, );" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 229; end_line = 229;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let provider = Arc::new(ChangingOwner(std::sync::Mutex::new(Some(\
      \"alice\"))));" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 246; end_line = 246;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let provider = Arc::new(ChangingOwner(std::sync::Mutex::new(None))\
      );" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 82; end_line = 86;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new( RmcpClient::new_in_process_client(Arc::new(\
      TestInProcessTransportFactory)) .await .expect(\"create in-process\
       MCP client\"), );" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 87; end_line = 91;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool_catalog = Arc::new(ClientToolCatalog::new( vec![tool.clon\
      e()], None, None, ));" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 92; end_line = 111;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let managed_client = Arc::new(ManagedClient { connection_sharing: \
      Default::default(), shared_elicitation: None, _auth_change_notific\
      ations: None, client: Arc::clone(&client), server_info: McpServerI\
      nfo { name: label.to_string(), title: Some(format!(\"{label} serve\
      r\")), version: \"1.0.0\".to_string(), description: None, icons: N\
      one, website_url: None, }, tool_catalog: Arc::clone(&tool_catalog)\
      , tool_timeout: None, server_instructions: None, server_supports_s\
      andbox_state_meta_capability: supports_sandbox_state_meta, client_\
      supports_network_policy_meta_capability: false, codex_apps_tools_c\
      ache_context: None, });" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 112; end_line = 118;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let clients = Arc::new(McpBindingClients::new( HashMap::from([( Mc\
      pServerKey::unscoped(SERVER_NAME), Arc::clone(&managed_client), )]\
      ), Vec::new(), ));" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 119; end_line = 119;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connections = Arc::new(McpConnectionSet::empty( true));" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 157; end_line = 157;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = Arc::new(config);" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 413; end_line = 413;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prepared_side_effect_ran = Arc::new(AtomicBool::new(false));" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 449; end_line = 449;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let preparation_started = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 450; end_line = 450;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let finish_preparation = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 135; end_line = 135;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fallback = Arc::new(OnceLock::new());" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 540; end_line = 540;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool_plugin_context = Arc::new(tool_plugin_context);" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 541; end_line = 541;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let optional_startup_deadline = Arc::new(OnceLock::new());" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1093; end_line = 1093;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial_measurement = Arc::new(OnceLock::new());" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 137; end_line = 140;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new( RmcpClient::new_in_process_client(Arc::new(\
      MetadataEchoServer { supports_policy })) .await?, );" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 156; end_line = 156;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy = Arc::new(CapturedPolicy::default());" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 168; end_line = 168;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = Arc::new(config);" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 179; end_line = 179;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 246; end_line = 246;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy = Arc::new(CapturedPolicy::default());" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 87; end_line = 87;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 232; end_line = 232;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 168; end_line = 172;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listing = Arc::new(SearchListing { model: model.to_owned(), re\
      vision, tools: listed.into_iter().filter(is_search_tool).collect()\
      , });" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 707; end_line = 707;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let catalog = Arc::new(McpBindingCatalog { tools, calls });" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 545; end_line = 545;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let requests = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 546; end_line = 555;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new( RmcpClient::new_in_process_client(Arc::new(\
      RefreshTestTransportFactory { tool: create_test_tool(\"legacy\", \
      \"first-page\").tool, list_started: None, release_list: None, next\
      _cursor: Some(\"next-page\".to_string()), list_requests: Arc::clon\
      e(&requests), })) .await?, );" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 652; end_line = 652;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 662; end_line = 662;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new(create_test_managed_client(vec![tool.clone()\
      ]).await);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 950; end_line = 950;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempts = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 951; end_line = 951;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 952; end_line = 952;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 953; end_line = 953;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let finished = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1023; end_line = 1023;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup_complete = Arc::new(AtomicBool::new(false));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1380; end_line = 1380;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let reviewer = Arc::new(DecliningElicitationReviewer::default());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1504; end_line = 1504;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reviewer = Arc::new(DecliningElicitationReviewer::default());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1763; end_line = 1763;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outstanding = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2587; end_line = 2587;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = Arc::new(config);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2859; end_line = 2859;
    pattern_kind = "mut-ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2970; end_line = 2970;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let list_started = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2971; end_line = 2971;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release_list = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3110; end_line = 3110;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment_manager = Arc::new(environment_manager_without_env\
      ironments());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3371; end_line = 3371;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup_complete = Arc::new(std::sync::atomic::AtomicBool::new\
      (false));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3423; end_line = 3423;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3488; end_line = 3488;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = Arc::new(config);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3505; end_line = 3505;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3601; end_line = 3601;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3727; end_line = 3727;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4027; end_line = 4027;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4139; end_line = 4139;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4215; end_line = 4215;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4273; end_line = 4273;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4342; end_line = 4342;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let warning_emitted = Arc::new(AtomicBool::new(false));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4354; end_line = 4354;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4560; end_line = 4560;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4714; end_line = 4714;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4730; end_line = 4730;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release = Arc::new(tokio::sync::Notify::new());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4764; end_line = 4764;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4862; end_line = 4862;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup_complete = Arc::new(std::sync::atomic::AtomicBool::new\
      (true));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4907; end_line = 4907;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempts = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4909; end_line = 4909;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconnect_finished = Arc::new(tokio::sync::Notify::new());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4911; end_line = 4921;
    pattern_kind = "ident"; inner_kind = "closure";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconnect_factory = Arc::new(move || { attempts_for_reconnect.\
      fetch_add(1, std::sync::atomic::Ordering::SeqCst); let reconnect_f\
      inished = Arc::clone(&reconnect_finished_for_factory); let recover\
      ed_client = recovered_client.clone(); async move { reconnect_finis\
      hed.notify_one(); Ok(recovered_client) } .boxed() .shared() });" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4936; end_line = 4936;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5003; end_line = 5003;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempts = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5005; end_line = 5005;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconnect_finished = Arc::new(tokio::sync::Notify::new());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5007; end_line = 5029;
    pattern_kind = "ident"; inner_kind = "closure";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconnect_factory = Arc::new(move || { let attempt = attempts_\
      for_reconnect.fetch_add(1, std::sync::atomic::Ordering::SeqCst); l\
      et reconnect_finished = Arc::clone(&reconnect_finished_for_factory\
      ); let recovered_client = recovered_client.clone(); async move { l\
      et result = if attempt < 2 { Err(StartupOutcomeError::Failed { err\
      or: \"recreated startup failed\".to_string(), is_authentication_re\
      quired: false, http_status: None, retryable_since: None, is_ema_au\
      thentication_required: false, shutdown: None, }) } else { Ok(recov\
      ered_client) }; reconnect_finished.notify_one(); result } .boxed()\
       .shared() });" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5030; end_line = 5036;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(create_test_manager_with_failed_apps_startu\
      p( vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \"cached_dri\
      ve_search\", )], reconnect_factory, ));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5127; end_line = 5127;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempts = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5129; end_line = 5129;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconnect_started = Arc::new(tokio::sync::Notify::new());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5131; end_line = 5131;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release_reconnect = Arc::new(tokio::sync::Notify::new());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5133; end_line = 5146;
    pattern_kind = "ident"; inner_kind = "closure";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconnect_factory = Arc::new(move || { let recovered_client = \
      recovered_client.clone(); let attempts = Arc::clone(&attempts_for_\
      reconnect); let reconnect_started = Arc::clone(&reconnect_started_\
      for_factory); let release_reconnect = Arc::clone(&release_reconnec\
      t_for_factory); async move { attempts.fetch_add(1, std::sync::atom\
      ic::Ordering::SeqCst); reconnect_started.notify_one(); release_rec\
      onnect.notified().await; Ok(recovered_client) } .boxed() .shared()\
       });" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5163; end_line = 5163;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Arc::new(manager);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5416; end_line = 5416;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment_manager = Arc::new(environment_manager_without_env\
      ironments());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5657; end_line = 5657;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environments = Arc::new(environment_manager_without_environmen\
      ts());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6531; end_line = 6540;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let republished = Arc::new( reconcile_reusable_server_with_mcp_con\
      fig( &previous, CODEX_APPS_MCP_SERVER_NAME, config, runtime_contex\
      t, crate::mcp::tests::test_mcp_config(codex_home.path().to_path_bu\
      f()), ) .await, );" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6571; end_line = 6575;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = Arc::new(tokio::sync::RwLock::new(vec![Tool::new( \"ol\
      d_search\", \"old search\", Arc::new(JsonObject::default()), )]));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6576; end_line = 6576;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let block_tool_listing = Arc::new(AtomicBool::new(false));" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6577; end_line = 6585;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new( RmcpClient::new_in_process_client(Arc::new(\
      MutableToolsTransportFactory { server: MutableToolsServer { tools:\
       Arc::clone(&tools), block_tool_listing: Arc::clone(&block_tool_li\
      sting), }, })) .await?, );" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6682; end_line = 6682;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = Arc::new(previous);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6720; end_line = 6727;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = Arc::new( tokio::time::timeout( Duration::from_se\
      cs(1), reconcile_reusable_server(&previous, config, runtime_contex\
      t), ) .await .expect(\"connection reuse must not wait for a tool-l\
      ist request\"), );" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7188; end_line = 7188;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let environment_manager = Arc::new(environment_manager_without_env\
      ironments());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7505; end_line = 7518;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new( RmcpClient::new_in_process_client(Arc::new(\
      DisconnectingToolsTransportFactory { server: MutableToolsServer { \
      tools: Arc::new(tokio::sync::RwLock::new(vec![Tool::new( \"search\
      \", \"search\", Arc::new(JsonObject::default()), )])), block_tool_\
      listing: Arc::new(AtomicBool::new(false)), }, disconnect: disconne\
      ct.clone(), })) .await?, );" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7836; end_line = 7846;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous = Arc::new( manager_with_reusable_ready_server( &old_\
      config, &runtime_context, vec![ create_test_tool(\"docs\", \"searc\
      h\"), create_test_tool(\"docs\", \"write\"), ], ) .await, );" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7855; end_line = 7856;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reconciled = Arc::new(reconcile_reusable_server(previous.as_re\
      f(), new_config, runtime_context).await);" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 402; end_line = 402;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let owner = Arc::new(LeaseOwners);" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 403; end_line = 413;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let entry = Arc::new(Entry { runtime: tokio::runtime::Handle::curr\
      ent(), key: key.clone(), client, capabilities: Arc::clone(&capabil\
      ities), catalog: Mutex::new(None), cancellation: startup_cancellat\
      ion, sharing_declined, owners: Arc::downgrade(&owner), pool: Arc::\
      downgrade(&self.entries), });" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 417; end_line = 423;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let lease = Arc::new(ConnectionLease { entry, owner: Mutex::new(So\
      me(owner)), cancellation: lease_cancellation, slot: Arc::clone(slo\
      t), server_lease: OnceLock::new(), });" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 551; end_line = 551;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let callback = Arc::new(Mutex::new(Some(sender)));" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 469; end_line = 469;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let starts = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 470; end_line = 470;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 471; end_line = 471;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 611; end_line = 611;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let starts = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 612; end_line = 612;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 613; end_line = 613;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 614; end_line = 614;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_callback = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 615; end_line = 615;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release_second = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 616; end_line = 616;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let callbacks = Arc::new(Mutex::new(Vec::new()));" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 758; end_line = 758;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let starts = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 759; end_line = 759;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 603; end_line = 603;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let active_elicitations = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 800; end_line = 800;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox = Arc::new(sandbox);" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 1053; end_line = 1053;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let active_elicitations = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 248; end_line = 253;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let http_client = Arc::new(EmaAuthenticatedHttpClient::new( http_c\
      lient, source, token, self.authority.clone(), ));" };
  { source = "codex-mcp/src/event_stream.rs"; line = 81; end_line = 92;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new(tokio::time::timeout(startup_timeout, make_r\
      mcp_client( None, &crate::McpServerKey::unscoped(CODEX_APPS_MCP_SE\
      RVER_NAME), connection.server.clone(), connection.store_mode, conn\
      ection.keyring_backend_kind, connection.oauth_refresh_mode, connec\
      tion.runtime_context.clone(), connection.resolved_environment.clon\
      e(), connection.auth_provider.clone(), connection.protocol_mode, )\
      ).await??);" };
  { source = "codex-mcp/src/openai_docs_source_attribution_tests.rs"; line = 56; end_line = 56;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let recording_client = Arc::new(RecordingHttpClient::default());" };
  { source = "codex-mcp/src/openai_docs_source_attribution_tests.rs"; line = 82; end_line = 82;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let recording_client = Arc::new(RecordingHttpClient::default());" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 17; end_line = 17;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let requests = Arc::new(Mutex::new(Vec::new()));" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 70; end_line = 70;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let requests = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 134; end_line = 134;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let requests = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 197; end_line = 197;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let requests = Arc::new(Mutex::new(Vec::new()));" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 426; end_line = 426;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new(client);" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 595; end_line = 595;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup_complete = Arc::new(AtomicBool::new(false));" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 601; end_line = 601;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_capabilities = Arc::new(StdMutex::new(None));" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 613; end_line = 638;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup = Arc::new(ManagedClientStartup { ema_auth: ema_auth.c\
      lone(), originator: AuthStorageOriginator::current(), server_key, \
      server, store_mode, keyring_backend_kind, oauth_refresh_mode, tx_e\
      vent, elicitation_requests, codex_apps_tools_cache_context: codex_\
      apps_tools_cache_context.clone(), tool_catalog_cache_context, runt\
      ime_context, resolved_environment, runtime_auth_provider, client_e\
      licitation_capability, client_mcp_extensions, auth_changes, protoc\
      ol_mode, session_tags, catalog_item_limit, cancel_token: cancel_to\
      ken.clone(), startup_complete: Arc::clone(&startup_complete), star\
      tup_warning_emitted: startup_warning_emitted.clone(), server_capab\
      ilities: Arc::clone(&server_capabilities), });" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 640; end_line = 640;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let slot = Arc::new(ConnectionSlot::default());" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 69; end_line = 69;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let list_started = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 70; end_line = 70;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release_list = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 71; end_line = 71;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let list_requests = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/runtime.rs"; line = 541; end_line = 554;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connections = Arc::new( Box::pin(McpConnectionSet::new( ema_au\
      th, retain_ema.then_some(current.connections.as_ref()), reuse_prev\
      ious.then_some(PreviousMcpConnections { connections: &current.conn\
      ections, same_owner, }), publication_gate, input, self.elicitation\
      _router.clone(), )) .await, );" };
  { source = "codex-mcp/src/runtime.rs"; line = 740; end_line = 740;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = Arc::new(binding);" };
  { source = "codex-mcp/src/runtime.rs"; line = 1376; end_line = 1379;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let local_http_client = Arc::new( RouteAwareHttpClient::new(enviro\
      nment_manager.http_client_factory().clone()) .with_tls_backend_fal\
      lback(), );" };
  { source = "codex-mcp/src/runtime.rs"; line = 1603; end_line = 1617;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let published = Arc::new(PublishedMcpRuntime { startup_input: None\
      , connections: Arc::clone(&connections), config: Some(Arc::new(con\
      fig)), auth: None, auth_token: None, auth_manager: None, auth_owne\
      r: None, auth_generation: Arc::new(()), plugins_available: false, \
      ready_selected_capability_roots: Vec::new(), environment_selection\
      s: Arc::default(), ready_environments: HashMap::new(), cached_bind\
      ing: Mutex::new(None), });" };
  { source = "codex-mcp/src/runtime.rs"; line = 1733; end_line = 1749;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let published = Arc::new(PublishedMcpRuntime { startup_input: None\
      , connections: Arc::new(McpConnectionSet::empty( true)), config: S\
      ome(Arc::new(crate::mcp::tests::test_mcp_config( std::env::temp_di\
      r(), ))), auth: None, auth_token: None, auth_manager: None, auth_o\
      wner: None, auth_generation: Arc::new(()), plugins_available: fals\
      e, ready_selected_capability_roots: Vec::new(), environment_select\
      ions: Arc::default(), ready_environments: HashMap::new(), cached_b\
      inding: Mutex::new(None), });" };
  { source = "codex-mcp/src/runtime.rs"; line = 1769; end_line = 1772;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let republished = Arc::new(PublishedMcpRuntime { cached_binding: M\
      utex::new(None), ..previous });" };
  { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs"; line = 24; end_line = 24;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs"; line = 25; end_line = 25;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 17; end_line = 17;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let starts = Arc::new(AtomicUsize::new(0));" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 18; end_line = 18;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 19; end_line = 19;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release = Arc::new(Notify::new());" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 20; end_line = 26;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let launch = Arc::new(fixture::startup( ConnectionSharing::Negotia\
      ted, Arc::clone(&starts), Arc::clone(&started), Arc::clone(&releas\
      e), fixture::TestServer::default(), ));" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 27; end_line = 27;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let slot = Arc::new(ConnectionSlot::default());" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 66; end_line = 66;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connections = Arc::new(connections);" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 67; end_line = 67;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = Arc::new(crate::mcp::tests::test_mcp_config(std::env:\
      :temp_dir()));" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 191; end_line = 200;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = Arc::new(RecordingHttpClient::new( 200, cyber_respons\
      e( \"active\", json!([ { \"level\": \"tac2\", \"source\": \"indivi\
      dual\" }, { \"level\": \"government\", \"source\": \"organization\
      \" } ]), ), ));" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 277; end_line = 283;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new(RecordingHttpClient::new( 200, cyber_respons\
      e( \"active\", json!([{ \"level\": \"tac1\", \"source\": \"individ\
      ual\" }]), ), ));" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 298; end_line = 301;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = Arc::new(RecordingHttpClient::new( 200, json!({ \"pro\
      grams\": [] }), ));" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 319; end_line = 325;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = Arc::new(RecordingHttpClient::new( 200, cyber_respons\
      e( \"active\", json!([{ \"level\": \"tac1\", \"source\": \"individ\
      ual\" }]), ), ));" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 445; end_line = 445;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new(client);" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 510; end_line = 516;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = Arc::new(RecordingHttpClient::new( 200, cyber_respons\
      e( \"active\", json!([{ \"level\": \"tac1\", \"source\": \"individ\
      ual\" }]), ), ));" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 533; end_line = 536;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = Arc::new(RecordingHttpClient::new( 200, cyber_respons\
      e(\"inactive\", json!([])), ));" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 613; end_line = 613;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new(client);" };
]
