(*
   Completeness deepening round 64 (2026-12-26, tools line): body-level
   await-chain let bindings [let x = <expr>.await.<chain>;] /
   [let x = <expr>.await?.<chain>;] (165 of 517 occurrences; see
   codex_body_let_await_chain_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies remaining crates 165 occurrences semantic 1:1
   (apply-patch 1, code-mode 2, code-mode-host 96, code-mode-runtime 13, file-watcher 19, git-utils 34),
   each occurrence a record of source, line, end_line, pattern_kind
   ([ident] / [mut-ident] / [tuple]), chain_kind (the first step
   after the top-level [.await]), context (what immediately
   precedes the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them swallow
   code), in source order.  ococ overlap: OCaml binds a
   synchronously produced value with no [.await] suspension point
   or post-await chain; registered only, no replacement.
*)


open Codex_body_let_await_chain_semantics

let bodied_occurrences = 165

let all_occurrences : await_chain_let list = [
  { source = "apply-patch/src/lib.rs"; line = 510; end_line = 513;
    pattern_kind = "ident"; chain_kind = "ok";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deleted_content = fs .read_file_text(&path_uri, \
      ReadFileOptions { follow_symlinks }, sandbox) .await .ok();" };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 28; end_line = 35;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut lease = host \
      .open_session(Request::new(proto::OpenSessionRequest { \
      max_pending_delegate_calls: Some(2), ..Default::default() })) \
      .await .expect(\"open capacity-limited session\") .into_inner();" };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 36; end_line = 36;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = \
      lease.next().await.expect(\"opened event\").expect(\"event\");" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 160; end_line = 168;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let execution = host .execute(Request::new(execute_request( \
      &session_id, \"execution-abandoned\", \
      \"await new Promise(() => {});\", ))) .await \
      .expect(\"start execution\") .into_inner();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 283; end_line = 291;
    pattern_kind = "mut-ident"; chain_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut subscription = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: 0, session_id: session_id.clone(), \
      tool_names: Vec::new(), })) .await .unwrap() .into_inner();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 385; end_line = 396;
    pattern_kind = "mut-ident"; chain_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut matching = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: 0, session_id, tool_names: \
      vec![proto::ToolName { name: \"echo\".to_string(), namespace: \
      None, }], })) .await .unwrap() .into_inner();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 419; end_line = 427;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut first = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: 0, session_id: session_id.clone(), \
      tool_names: Vec::new(), })) .await \
      .expect(\"subscribe first tool stream\") .into_inner();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 428; end_line = 436;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut second = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: 0, session_id: session_id.clone(), \
      tool_names: Vec::new(), })) .await \
      .expect(\"subscribe second tool stream\") .into_inner();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 510; end_line = 521;
    pattern_kind = "mut-ident"; chain_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut slow = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: 0, session_id: session_id.clone(), \
      tool_names: vec![proto::ToolName { name: \"slow\".to_string(), \
      namespace: None, }], })) .await .unwrap() .into_inner();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 522; end_line = 533;
    pattern_kind = "mut-ident"; chain_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut fast = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: 0, session_id: session_id.clone(), \
      tool_names: vec![proto::ToolName { name: \"fast\".to_string(), \
      namespace: None, }], })) .await .unwrap() .into_inner();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 618; end_line = 626;
    pattern_kind = "ident"; chain_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let idle = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: 0, session_id: session_id.clone(), \
      tool_names: Vec::new(), })) .await .unwrap() .into_inner();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 639; end_line = 647;
    pattern_kind = "ident"; chain_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: 0, session_id: session_id.clone(), \
      tool_names: Vec::new(), })) .await .unwrap() .into_inner();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 648; end_line = 656;
    pattern_kind = "mut-ident"; chain_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut second = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: 0, session_id: session_id.clone(), \
      tool_names: Vec::new(), })) .await .unwrap() .into_inner();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 27; end_line = 35;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut calls = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { session_id, tool_names: Vec::new(), heartbeat_interval_s: 0, \
      })) .await .expect(\"subscribe to tool calls\") .into_inner();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 77; end_line = 86;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let mut stream = host \
      .open_session(Request::new(proto::OpenSessionRequest { \
      heartbeat_interval_s: 0, max_pending_delegate_calls: None, \
      cell_execution_limits: None, output_truncation, })) .await \
      .expect(\"open code-mode session\") .into_inner();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 87; end_line = 91;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = stream .next() .await \
      .expect(\"session opened event\") .expect(\"session event\");" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 135; end_line = 139;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let mut stream = host .execute(Request::new(request)) .await \
      .expect(\"execute cell\") .into_inner();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 140; end_line = 144;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = stream .next() .await \
      .expect(\"execution started event\") \
      .expect(\"execution event\");" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 250; end_line = 260;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completed = host .wait(Request::new(proto::WaitRequest { \
      session_id: session_id.clone(), cell_id: cell_id.clone(), \
      wait_id: \"wait-1\".to_string(), yield_time_ms: 60_000, \
      max_output_tokens: None, })) .await \
      .expect(\"wait for completion\") .into_inner();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 294; end_line = 304;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let missing = host .wait(Request::new(proto::WaitRequest { \
      session_id, cell_id: \"missing-cell\".to_string(), wait_id: \
      \"wait-missing\".to_string(), yield_time_ms: 1, \
      max_output_tokens: None, })) .await \
      .expect(\"missing cells remain successful wait outcomes\") \
      .into_inner();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 323; end_line = 334;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut subscription = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: 0, session_id: session_id.clone(), \
      tool_names: vec![proto::ToolName { name: \"echo\".to_string(), \
      namespace: filter_namespace, }], })) .await \
      .expect(\"subscribe with a default-namespace alias\") \
      .into_inner();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 349; end_line = 353;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation = subscription .next() .await \
      .expect(\"matching default-namespace invocation\") \
      .expect(\"tool invocation\");" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 391; end_line = 402;
    pattern_kind = "mut-ident"; chain_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut matching = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: 0, session_id: session_id.clone(), \
      tool_names: vec![proto::ToolName { name: \"echo\".to_string(), \
      namespace: None, }], })) .await .unwrap() .into_inner();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 403; end_line = 414;
    pattern_kind = "mut-ident"; chain_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut unrelated = host \
      .subscribe_to_tool_calls(Request::new(proto::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: 0, session_id: session_id.clone(), \
      tool_names: vec![proto::ToolName { name: \"other\".to_string(), \
      namespace: None, }], })) .await .unwrap() .into_inner();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 602; end_line = 606;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = execution .next() .await \
      .expect(\"outcome event\") .expect(\"outcome\");" };
  { source = "code-mode-host/src/grpc_transport.rs"; line = 67; end_line = 69;
    pattern_kind = "ident"; chain_kind = "with_context";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(bind_address) .await \
      .with_context(|| \
      format!(\"failed to bind code-mode gRPC host to {bind_address}\"))?;" };
  { source = "code-mode-host/src/transport_tests.rs"; line = 14; end_line = 16;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut listener = bind_tcp_listener(bind_address) .await \
      .expect(\"gRPC test listener should bind\");" };
  { source = "code-mode-host/src/transport_tests.rs"; line = 23; end_line = 29;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let nodelay = listener .next() .await \
      .expect(\"gRPC test listener should accept a connection\") \
      .expect(\"gRPC test listener should return a valid socket\") \
      .nodelay() \
      .expect(\"accepted gRPC socket should expose TCP_NODELAY\");" };
  { source = "code-mode-host/tests/capacity.rs"; line = 113; end_line = 113;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = \
      started.initial_response().await.expect(\"initial response\");" };
  { source = "code-mode-host/tests/capacity.rs"; line = 128; end_line = 145;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let probe = sessions[0] .execute( ExecuteRequest { tool_call_id: \
      \"unrelated-probe\".to_string(), namespace_instructions: \
      HashMap::new(), enabled_tools: Vec::new(), source: \
      \"text('ready');\".to_string(), yield_time_ms: Some(60_000), \
      max_output_tokens: None, }, delegate.clone(), None, ) .await \
      .expect(\"unrelated work admitted\") .initial_response() .await \
      .expect(\"unrelated work completed\");" };
  { source = "code-mode-host/tests/capacity.rs"; line = 159; end_line = 169;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let result = session .wait( WaitRequest { cell_id, \
      yield_time_ms: 60_000, max_output_tokens: None, }, None, ) \
      .await .expect(\"collect callback results\");" };
  { source = "code-mode-host/tests/capacity.rs"; line = 203; end_line = 205;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let host = host::HostHarness::start(\"grpc://127.0.0.1:0\") \
      .await .expect(\"host\");" };
  { source = "code-mode-host/tests/capacity.rs"; line = 213; end_line = 215;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let host = host::HostHarness::start(\"grpc://127.0.0.1:0\") \
      .await .expect(\"host\");" };
  { source = "code-mode-host/tests/grpc.rs"; line = 210; end_line = 214;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = provider .create_session() .await .err() \
      .expect(\"gRPC credentials should be rejected\");" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1276; end_line = 1278;
    pattern_kind = "mut-ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut client = CodeModeHostClient::connect(host.endpoint) \
      .await .context(\"connect raw gRPC client\")?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1279; end_line = 1288;
    pattern_kind = "mut-ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut lease = client .open_session(grpc::OpenSessionRequest { \
      heartbeat_interval_s: 1, max_pending_delegate_calls: None, \
      cell_execution_limits: None, output_truncation: None, }) .await \
      .context(\"open raw gRPC session\")? .into_inner();" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1289; end_line = 1293;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = lease .message() .await \
      .context(\"read raw gRPC session opening\")? \
      .context(\"raw gRPC session ended before its opening event\")?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1297; end_line = 1304;
    pattern_kind = "mut-ident"; chain_kind = "into_inner";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut subscription = client \
      .subscribe_to_tool_calls(grpc::SubscribeToToolCallsRequest { \
      heartbeat_interval_s: 1, session_id: opened.session_id.clone(), \
      tool_names: Vec::new(), }) .await? .into_inner();" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1305; end_line = 1309;
    pattern_kind = "tuple"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (event, call) = timeout(TEST_TIMEOUT, async { \
      tokio::try_join!(lease.message(), subscription.message()) }) \
      .await \
      .context(\"missing an idle Code Mode stream heartbeat\")??;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1463; end_line = 1465;
    pattern_kind = "tuple"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first, concurrent) = timeout(TEST_TIMEOUT, async { \
      tokio::join!(first, concurrent) }) .await \
      .context(\"concurrent recovery calls did not finish\")?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 167; end_line = 169;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = timeout(TEST_TIMEOUT, completion) .await \
      .context(\"completed cell did not finish after notification delivery\")???;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 243; end_line = 245;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = timeout(TEST_TIMEOUT, completion) .await \
      .context(\"wait did not finish after notification delivery\")???;" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 78; end_line = 88;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = timeout(TEST_TIMEOUT, async { poll_fn(|context| \
      channel.poll_ready(context)) .await \
      .context(\"gRPC code-mode host health channel is unavailable\")?; \
      channel .call(request) .await \
      .context(\"failed to request gRPC code-mode host health\") }) \
      .await \
      .context(\"timed out requesting gRPC code-mode host health\")??;" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 101; end_line = 103;
    pattern_kind = "mut-ident"; chain_kind = "context";
    context = "block-head"; terminator = "semicolon";
    text = "let mut stream = TcpStream::connect(address) .await \
      .context(\"failed to connect to gRPC code-mode host\")?;" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 144; end_line = 146;
    pattern_kind = "mut-ident"; chain_kind = "context";
    context = "block-head"; terminator = "semicolon";
    text = "let mut client = CodeModeHostClient::connect(endpoint.clone()) \
      .await .context(\"failed to connect to gRPC code-mode host\")?;" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 150; end_line = 158;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let response = client .open_session(grpc::OpenSessionRequest { \
      heartbeat_interval_s: 0, max_pending_delegate_calls: None, \
      cell_execution_limits: None, output_truncation: None, }) .await \
      .context(\"failed to open gRPC code-mode session\")?;" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 168; end_line = 172;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = timeout(TEST_TIMEOUT, events.message()) .await \
      .context(\"timed out waiting for gRPC code-mode session event\")? \
      .context(\"failed to read gRPC code-mode session event\")? \
      .context(\"gRPC code-mode session ended before opening\")?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 41; end_line = 49;
    pattern_kind = "mut-ident"; chain_kind = "into_inner";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut events = client .open_session(grpc::OpenSessionRequest { \
      heartbeat_interval_s: 0, max_pending_delegate_calls: None, \
      cell_execution_limits: None, output_truncation: None, }) .await? \
      .into_inner();" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 50; end_line = 52;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let opened = timeout(TEST_TIMEOUT, events.message()) .await?? \
      .context(\"session ended\")?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 60; end_line = 76;
    pattern_kind = "mut-ident"; chain_kind = "into_inner";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut execution = client .execute(grpc::ExecuteRequest { \
      catalog_revision: None, session_id: opened.session_id.clone(), \
      execution_id: format!(\"execution-{index}\"), tool_call_id: \
      format!(\"call-{index}\"), source: format!( \
      \"const until = Date.now() + 150; while (Date.now() < until) {{}} \\
                     await new Promise(resolve => setTimeout(resolve, 150)); {suffix}\" \
      ), namespace_instructions: HashMap::new(), enabled_tools: \
      Vec::new(), yield_time_ms: Some( 5_000), max_output_tokens: \
      Some( 1_000), }) .await? .into_inner();" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 77; end_line = 79;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = timeout(TEST_TIMEOUT, execution.message()) \
      .await?? .context(\"execution ended\")?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 83; end_line = 85;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let closed = timeout(TEST_TIMEOUT, events.message()) .await?? \
      .context(\"session ended\")?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 93; end_line = 95;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = timeout(TEST_TIMEOUT, execution.message()) .await?? \
      .context(\"execution ended\")?;" };
  { source = "code-mode-host/tests/settled.rs"; line = 71; end_line = 71;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = \
      provider.create_session().await.expect(\"create session\");" };
  { source = "code-mode-host/tests/settled.rs"; line = 72; end_line = 94;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute(ExecuteRequest { tool_call_id: \
      \"settled\".to_string(), namespace_instructions: HashMap::new(), \
      enabled_tools: vec![ToolDefinition { name: \"slow\".to_string(), \
      tool_name: ToolName::plain(\"slow\"), description: \
      String::new(), kind: CodeModeToolKind::Function, input_schema: \
      None, signature: None, input_schema_max_bytes: None, \
      output_schema: None, }], source: format!( \
      r#\"const promises = [tools.slow({{}}), Promise.resolve(\"fast\"), Promise.reject(\"failed\")];
{consumer}\"# \
      ), yield_time_ms: Some( 10), max_output_tokens: None, }, \
      delegate.clone(), None) .await .expect(\"start cell\");" };
  { source = "code-mode-host/tests/settled.rs"; line = 96; end_line = 96;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut response = \
      started.initial_response().await.expect(\"initial response\");" };
  { source = "code-mode-host/tests/settled.rs"; line = 136; end_line = 146;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completed = session .wait( WaitRequest { cell_id: \
      cell_id.clone(), yield_time_ms: 5_000, max_output_tokens: None, \
      }, None, ) .await .expect(\"wait for completion\");" };
  { source = "code-mode-host/tests/settled.rs"; line = 180; end_line = 182;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let host = host::HostHarness::start(\"grpc://127.0.0.1:0\") \
      .await .expect(\"start gRPC host\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 191; end_line = 194;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let started = session .execute(request, delegate.clone(), None) \
      .await .expect(\"start execution\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 195; end_line = 195;
    pattern_kind = "mut-ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut response = \
      started.initial_response().await.expect(\"initial response\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 235; end_line = 235;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = \
      provider.create_session().await.expect(\"create session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 250; end_line = 253;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute(request, delegate.clone(), \
      Some(signal.clone())) .await .expect(\"start execution\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 260; end_line = 263;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial = tokio::time::timeout(Duration::from_secs(5), \
      started.initial_response()) .await \
      .expect(\"yield initial observation\") \
      .expect(\"initial response\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 272; end_line = 276;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = tokio::time::timeout(Duration::from_secs(5), \
      session.wait(request, Some(signal))) .await \
      .expect(\"yield wait observation\") .expect(\"wait response\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 283; end_line = 296;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = tokio::time::timeout( Duration::from_secs(5), \
      session.wait( WaitRequest { cell_id, yield_time_ms: 60_000, \
      max_output_tokens: None, }, None, ), ) .await \
      .expect(\"cell completes\") .expect(\"completion response\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 313; end_line = 319;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let limited = provider \
      .create_session_with_limits(CodeModeSessionCellExecutionLimits { \
      max_yield_time_ms: Some(1), max_heap_size_bytes: None, }) .await \
      .expect(\"create limited session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 320; end_line = 326;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other = provider \
      .create_session_with_limits(CodeModeSessionCellExecutionLimits { \
      max_yield_time_ms: Some(1_000), max_heap_size_bytes: None, }) \
      .await .expect(\"create independently limited session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 328; end_line = 337;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = tokio::time::timeout( Duration::from_secs(5), \
      execute( &limited, \
      execute_request(\"await new Promise(() => {});\"), \
      Arc::new(RecordingDelegate::default()), ), ) .await \
      .expect(\"session limit should bound the default execution wait\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 346; end_line = 359;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = tokio::time::timeout( Duration::from_secs(5), \
      limited.wait( WaitRequest { cell_id: cell_id(\"1\"), \
      yield_time_ms: 60_000, max_output_tokens: None, }, None, ), ) \
      .await .expect(\"session limit should bound explicit waits\") \
      .expect(\"wait for yielded cell\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 387; end_line = 390;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
      .expect(\"create remote session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 410; end_line = 413;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
      .expect(\"create replacement session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 497; end_line = 507;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = session .wait( WaitRequest { cell_id: \
      cell_id(\"g2:3\"), yield_time_ms: 1, max_output_tokens: None, }, \
      None, ) .await .expect(\"wait for cell\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 516; end_line = 519;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = session .terminate(cell_id(\"g2:3\").into()) .await \
      .expect(\"terminate cell\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 548; end_line = 551;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
      .expect(\"create remote session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 554; end_line = 561;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute( request, \
      Arc::new(RecordingDelegate::default()), None, ) .await \
      .expect(\"start execution\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 563; end_line = 563;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = \
      started.initial_response().await.expect(\"initial response\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 591; end_line = 604;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = tokio::time::timeout( Duration::from_secs(2), \
      session.wait( WaitRequest { cell_id: running_cell_id.clone(), \
      yield_time_ms: 1, max_output_tokens: None, }, None, ), ) .await \
      .expect(\"second wait timeout\") .expect(\"second wait\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 626; end_line = 629;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
      .expect(\"create remote session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 665; end_line = 668;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute(request, delegate.clone(), None) \
      .await .expect(\"start execution\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 670; end_line = 670;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = \
      started.initial_response().await.expect(\"initial response\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 720; end_line = 723;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = wait_task .await .expect(\"wait task\") \
      .expect(\"wait for terminal response\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 744; end_line = 747;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
      .expect(\"create remote session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 748; end_line = 756;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = session .execute( \
      execute_request(&\"x\".repeat(MAX_FRAME_BYTES)), \
      Arc::new(RecordingDelegate::default()), None, ) .await .err() \
      .expect(\"oversized execute should fail\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 788; end_line = 791;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
      .expect(\"create remote session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 889; end_line = 892;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
      .expect(\"create remote session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 893; end_line = 900;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute( \
      execute_request(&format!(r#\"text(\"x\".repeat({MAX_FRAME_BYTES}));\"#)), \
      Arc::new(RecordingDelegate::default()), None, ) .await \
      .expect(\"start oversized response\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 936; end_line = 942;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider \
      .create_session_with_options(CodeModeSessionOptions { \
      output_truncation: CodeModeOutputTruncation::Server, \
      ..Default::default() }) .await \
      .expect(\"open server-truncated session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 989; end_line = 992;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session_a = provider .create_session() .await \
      .expect(\"create first remote session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 993; end_line = 996;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session_b = provider .create_session() .await \
      .expect(\"create second remote session\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 1010; end_line = 1013;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started_a = session_a .execute(request_a, \
      delegate_a.clone(), None) .await .expect(\"start first cell\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 1015; end_line = 1018;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = started_a .initial_response() .await \
      .expect(\"first initial response\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 1034; end_line = 1037;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started_b = session_b .execute(request_b, \
      delegate_b.clone(), None) .await .expect(\"start second cell\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 1039; end_line = 1042;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = started_b .initial_response() .await \
      .expect(\"second initial response\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 1082; end_line = 1093;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pid = tokio::time::timeout(Duration::from_secs(5), async { \
      loop { if let Ok(pid) = std::fs::read_to_string(&pid_path) && \
      let Ok(pid) = pid.trim().parse::<u32>() { break pid; } \
      tokio::time::sleep(Duration::from_millis(10)).await; } }) .await \
      .expect(\"host pid timeout\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 1137; end_line = 1145;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reset = session_b .execute( \
      execute_request(\"text('must not replay');\"), \
      delegate_b.clone(), None, ) .await .err() \
      .expect(\"report the lost session\");" };
  { source = "code-mode-host/tests/support/host.rs"; line = 32; end_line = 38;
    pattern_kind = "ident"; chain_kind = "context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let endpoint = timeout( Duration::from_secs( 10), \
      BufReader::new(stdout).lines().next_line(), ) .await \
      .context(\"timed out waiting for code-mode host endpoint\")?? \
      .context(\"code-mode host exited before publishing its endpoint\")?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 325; end_line = 327;
    pattern_kind = "tuple"; chain_kind = "with_context";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (id, error) = receive(&mut child) .await .with_context(|| \
      format!(\"loading {source}\"))?;" };
  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 113; end_line = 113;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failure_reason = \
      failure_rx.recv().await.expect(\"notification failure\");" };
  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 130; end_line = 130;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failure_reason = \
      failure_rx.recv().await.expect(\"wrapper failure\");" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 215; end_line = 218;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = tokio::time::timeout(Duration::from_secs(1), \
      termination) .await \
      .expect(\"termination must finish after draining\") \
      .expect(\"termination event\");" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 28; end_line = 42;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sent = \
      tokio::time::timeout(std::time::Duration::from_secs(5), async { \
      let mut slot = permits.next().unwrap(); loop { let mut next = \
      std::pin::pin!(raw.reserve()); \
      assert!(futures::poll!(next.as_mut()).is_pending()); drop(slot); \
      tokio::select! { result = &mut done_rx => break result.unwrap(), \
      permit = &mut next => slot = permit.unwrap(), } \
      tokio::task::yield_now().await; } }) .await \
      .expect(\"the producer must eventually acquire the released slot\");" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 109; end_line = 112;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = \
      tokio::time::timeout(std::time::Duration::from_secs(1), \
      producer) .await \
      .expect(\"receiver drop must wake the blocked producer\") \
      .expect(\"producer task\");" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 74; end_line = 81;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = runtime .execute( \
      execute_request(r#\"text(\"done\");\"#), \
      ObserveMode::YieldAfter(Duration::from_secs(1)), \
      Arc::new(PanickingClosedDelegate), ) .await \
      .expect(\"start cell\");" };
  { source = "code-mode-runtime/tests/array_sort.rs"; line = 18; end_line = 69;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = service .execute( ExecuteRequest { tool_call_id: \
      \"call_1\".to_string(), namespace_instructions: HashMap::new(), \
      enabled_tools: Vec::new(), source: \
      r#\"
function sortTopTier(values) {
    return values.sort(() => {
        values.fill(0);
        return 0;
    });
}
function sortMaglev(values) {
    return values.sort(() => {
        values.fill(0);
        return 0;
    });
}
function prepare(sort) {
    %PrepareFunctionForOptimization(sort);
    for (let i = 0; i < 100; ++i) {
        sort([1, 2]);
        sort([{}, {}]);
    }
}
function check(sort) {
    sort([1, 2]);
    const object = {};
    const values = [object, {}];
    sort(values);
    if (%HasSmiElements(values) && values[0] === object) {
        throw new Error(\"sort \
      stored an object in an integer-elements \
      array\");
    }
}
prepare(sortTopTier);
%OptimizeFunctionOnNextCall(sortTopTier);
check(sortTopTier);
prepare(sortMaglev);
%OptimizeMaglevOnNextCall(sortMaglev);
check(sortMaglev);
text(JSON.stringify([3, 1, 2].sort((a, b) => a - b)));
\"# \
      .to_string(), yield_time_ms: None, max_output_tokens: None, }, \
      Arc::new(NoopCodeModeSessionDelegate), None, ) .await \
      .expect(\"start code-mode cell\");" };
  { source = "code-mode-runtime/tests/array_sort.rs"; line = 71; end_line = 74;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = started .initial_response() .await \
      .expect(\"execute code-mode cell\");" };
  { source = "code-mode-runtime/tests/jit.rs"; line = 16; end_line = 30;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = service .execute( ExecuteRequest { tool_call_id: \
      \"call_1\".to_string(), namespace_instructions: HashMap::new(), \
      enabled_tools: Vec::new(), source: \"21 * 2;\".to_string(), \
      yield_time_ms: None, max_output_tokens: None, }, \
      Arc::new(NoopCodeModeSessionDelegate), None, ) .await \
      .expect(\"start code-mode cell\");" };
  { source = "code-mode-runtime/tests/jit.rs"; line = 32; end_line = 35;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = started .initial_response() .await \
      .expect(\"execute code-mode cell\");" };
  { source = "code-mode-runtime/tests/settled.rs"; line = 21; end_line = 35;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute( ExecuteRequest { tool_call_id: \
      \"settled\".to_string(), namespace_instructions: HashMap::new(), \
      enabled_tools: Vec::new(), source: source.to_string(), \
      yield_time_ms: Some( 5_000), max_output_tokens: None, }, \
      Arc::new(NoopCodeModeSessionDelegate), None, ) .await \
      .expect(\"start cell\");" };
  { source = "code-mode-runtime/tests/settled.rs"; line = 36; end_line = 36;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = \
      started.initial_response().await.expect(\"execute cell\");" };
  { source = "code-mode-runtime/tests/settled.rs"; line = 228; end_line = 241;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let response = session .execute_to_pending( ExecuteRequest { \
      tool_call_id: \"settled\".to_string(), namespace_instructions: \
      HashMap::new(), enabled_tools: Vec::new(), source: \
      source.to_string(), yield_time_ms: None, max_output_tokens: \
      None, }, Arc::new(NoopCodeModeSessionDelegate), ) .await \
      .expect(\"execute to pending\");" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 173; end_line = 180;
    pattern_kind = "mut-ident"; chain_kind = "into_inner";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut stream = deadline::session_request( &self, \
      \"execution\", Duration::ZERO, client.execute(request), ) \
      .await? .into_inner();" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 129; end_line = 147;
    pattern_kind = "ident"; chain_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = client .execute(request) .await .map_err(|error| \
      { let mut status = if matches!( &error, \
      codex_http_client::HttpError::Request(error) if \
      error.is_connect() || error.is_request() ) { \
      Status::unavailable(error.to_string()) } else { \
      Status::unknown(error.to_string()) }; \
      status.set_source(Arc::new(error)); status })? \
      .into_http_response();" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 85; end_line = 87;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = timeout(Duration::from_secs(1), throttled.recv()) \
      .await .expect(\"first emit timeout\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 99; end_line = 101;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = timeout(TEST_THROTTLE_INTERVAL * 2, \
      throttled.recv()) .await .expect(\"second emit timeout\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 116; end_line = 118;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = timeout(Duration::from_secs(1), throttled.recv()) \
      .await .expect(\"first emit timeout\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 129; end_line = 131;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = timeout(Duration::from_secs(1), throttled.recv()) \
      .await .expect(\"shutdown flush timeout\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 139; end_line = 141;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let closed = timeout(Duration::from_secs(1), throttled.recv()) \
      .await .expect(\"closed recv timeout\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 151; end_line = 153;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = timeout(TEST_THROTTLE_INTERVAL * 2, \
      debounced.recv()) .await .expect(\"first emit timeout\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 166; end_line = 168;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = timeout(TEST_THROTTLE_INTERVAL * 2, \
      debounced.recv()) .await .expect(\"second emit timeout\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 185; end_line = 187;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let flushed = timeout(Duration::from_secs(1), debounced.recv()) \
      .await .expect(\"shutdown flush timeout\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 195; end_line = 197;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let closed = timeout(Duration::from_secs(1), debounced.recv()) \
      .await .expect(\"closed recv timeout\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 315; end_line = 317;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let closed = timeout(Duration::from_secs(1), rx.recv()) .await \
      .expect(\"closed recv timeout\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 370; end_line = 372;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = timeout(Duration::from_secs(10), rx.recv()) .await \
      .expect(\"native watch event timeout\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 451; end_line = 454;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let skills_event = timeout(Duration::from_secs(1), \
      skills_rx.recv()) .await .expect(\"skills change timeout\") \
      .expect(\"skills change\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 498; end_line = 501;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = timeout(Duration::from_secs(1), rx.recv()) .await \
      .expect(\"ancestor event timeout\") .expect(\"ancestor event\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 532; end_line = 535;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = timeout(Duration::from_secs(1), rx.recv()) .await \
      .expect(\"missing file change timeout\") \
      .expect(\"missing file change\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 559; end_line = 562;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let created = timeout(Duration::from_secs(1), rx.recv()) .await \
      .expect(\"created event timeout\") .expect(\"created event\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 574; end_line = 577;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deleted = timeout(Duration::from_secs(1), rx.recv()) .await \
      .expect(\"deleted event timeout\") .expect(\"deleted event\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 606; end_line = 609;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let created = timeout(Duration::from_secs(1), rx.recv()) .await \
      .expect(\"created dir event timeout\") \
      .expect(\"created dir event\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 622; end_line = 625;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let changed_child = timeout(Duration::from_secs(1), rx.recv()) \
      .await .expect(\"changed child event timeout\") \
      .expect(\"changed child event\");" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 658; end_line = 661;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = timeout(Duration::from_secs(1), rx.recv()) .await \
      .expect(\"create event timeout\") .expect(\"create event\");" };
  { source = "git-utils/src/baseline.rs"; line = 689; end_line = 689;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = diff_since_latest_init(&root).await.expect(\"diff\");" };
  { source = "git-utils/src/baseline.rs"; line = 724; end_line = 726;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = diff_since_latest_init(&root) .await \
      .expect(\"diff after migration\");" };
  { source = "git-utils/src/baseline.rs"; line = 751; end_line = 753;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = diff_since_latest_init(&root) .await \
      .expect(\"diff after input synchronization\");" };
  { source = "git-utils/src/baseline.rs"; line = 777; end_line = 777;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = diff_since_latest_init(&root).await.expect(\"diff\");" };
  { source = "git-utils/src/baseline.rs"; line = 847; end_line = 847;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = diff_since_latest_init(&root).await.expect(\"diff\");" };
  { source = "git-utils/src/baseline.rs"; line = 904; end_line = 904;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = diff_since_latest_init(&root).await.expect(\"diff\");" };
  { source = "git-utils/src/baseline.rs"; line = 917; end_line = 917;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = diff_since_latest_init(&root).await.expect(\"diff\");" };
  { source = "git-utils/src/baseline.rs"; line = 943; end_line = 943;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = diff_since_latest_init(&root).await.expect(\"diff\");" };
  { source = "git-utils/src/diff_tests.rs"; line = 41; end_line = 41;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let release = \
      super::get_head_commit_hash(cwd).await.expect(\"release SHA\");" };
  { source = "git-utils/src/diff_tests.rs"; line = 46; end_line = 46;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = \
      super::git_diff_to_remote(cwd).await.expect(\"remote diff\");" };
  { source = "git-utils/src/diff_tests.rs"; line = 91; end_line = 96;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = tokio::spawn(async move { \
      diff_against_sha(Path::new(\"git\"), &cwd, \
      &GitSha::new(\"HEAD\")).await }) .await \
      .expect(\"join collection\") .expect(\"collect patch\");" };
  { source = "git-utils/src/git_process_tests.rs"; line = 84; end_line = 96;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_pid = tokio::time::timeout(Duration::from_secs(30), \
      async { loop { if let Ok(child_pid) = \
      std::fs::read_to_string(&child_pid_file) && \
      !child_pid.trim().is_empty() && child_ready_file.exists() { \
      break child_pid.trim().to_string(); } \
      tokio::time::sleep(Duration::from_millis(25)).await; } }) .await \
      .expect(\"wait for Git wrapper child readiness\");" };
  { source = "git-utils/src/info.rs"; line = 516; end_line = 526;
    pattern_kind = "ident"; chain_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let current_branch = \
      run_git_command_with_timeout(&[\"rev-parse\", \"--abbrev-ref\", \
      \"HEAD\"], cwd) .await .and_then(|o| { if o.status.success() { \
      String::from_utf8(o.stdout).ok() } else { None } }) .map(|s| \
      s.trim().to_string()) .filter(|s| s != \"HEAD\");" };
  { source = "git-utils/src/info.rs"; line = 838; end_line = 844;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = Command::new(\"git\") .args([\"init\", \"-q\"]) \
      .current_dir(temp_dir.path()) .stdin(Stdio::null()) .status() \
      .await .expect(\"initialize test repository\");" };
  { source = "git-utils/src/info.rs"; line = 878; end_line = 878;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = \
      child.wait().await.expect(\"wait for child test process\");" };
  { source = "git-utils/src/info.rs"; line = 960; end_line = 960;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let git_info = \
      collect_git_info(repo).await.expect(\"collect git info\");" };
  { source = "git-utils/src/info.rs"; line = 966; end_line = 968;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failed = run_git_command_with_timeout(&[\"rev-parse\", \
      \"HEAD\"], repo) .await .expect(\"run rev-parse\");" };
  { source = "git-utils/src/info.rs"; line = 1056; end_line = 1063;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = run_git_command_with_timeout_from( &git, \
      &[\"status\", \"--porcelain\"], temp_dir.path(), fsmonitor, ) \
      .await .expect(\"run fake Git\");" };
  { source = "git-utils/src/info.rs"; line = 1143; end_line = 1150;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = run_git_command_with_timeout_from( &git, \
      &[\"status\", \"--porcelain\"], repo.as_path(), fsmonitor, ) \
      .await .expect(\"run Git with layered config\");" };
  { source = "git-utils/src/info/remotes.rs"; line = 22; end_line = 25;
    pattern_kind = "ident"; chain_kind = "field:status";
    context = "block-head"; terminator = "semicolon";
    text = "let is_git_repo = run_git_command_with_timeout(&[\"rev-parse\", \
      \"--git-dir\"], cwd) .await? .status .success();" };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 14; end_line = 28;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let status = \
      Command::new(std::env::current_exe().expect(\"find test executable\")) \
      .args([ \"--exact\", \
      \"info::remotes::tests::git_remote_urls_keep_filtered_fetch_remotes\", \
      \"--nocapture\", ]) .env(CHILD_ENV, \"1\") \
      .env(\"GIT_CONFIG_GLOBAL\", root.join(\"empty.gitconfig\")) \
      .env(\"GIT_CONFIG_NOSYSTEM\", \"1\") .env_remove(\"GIT_CONFIG\") \
      .env_remove(\"GIT_CONFIG_COUNT\") \
      .env_remove(\"GIT_CONFIG_PARAMETERS\") .status() .await \
      .expect(\"run test with isolated Git configuration\");" };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 210; end_line = 215;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let native = Command::new(\"git\") .args([\"remote\", \"-v\"]) \
      .current_dir(&repo) .output() .await \
      .expect(\"read installed Git's fetch remotes\");" };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 221; end_line = 223;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let collected = get_git_remote_urls_assume_git_repo(&repo) \
      .await .expect(\"collect rewritten remotes\");" };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 259; end_line = 273;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = \
      Command::new(std::env::current_exe().expect(\"find test executable\")) \
      .args([ \"--exact\", \
      \"info::remotes::tests::git_remote_urls_ignore_git_config_file_override\", \
      \"--nocapture\", ]) .env(CHILD_REPO, &repo) .env(\"GIT_CONFIG\", \
      &foreign) .env(\"GIT_CONFIG_GLOBAL\", \
      root.join(\"empty.gitconfig\")) .env(\"GIT_CONFIG_NOSYSTEM\", \
      \"1\") .env_remove(\"GIT_CONFIG_COUNT\") \
      .env_remove(\"GIT_CONFIG_PARAMETERS\") .status() .await \
      .expect(\"run test with foreign config override\");" };
  { source = "git-utils/src/status.rs"; line = 100; end_line = 100;
    pattern_kind = "mut-ident"; chain_kind = "ok";
    context = "block-head"; terminator = "semicolon";
    text = "let mut entries = tokio::fs::read_dir(root).await.ok()?;" };
  { source = "git-utils/src/status_tests.rs"; line = 48; end_line = 50;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let hash = crate::get_head_commit_hash(repository.path()) .await \
      .expect(\"read commit\");" };
  { source = "git-utils/src/status_tests.rs"; line = 182; end_line = 182;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let head = \
      crate::get_head_commit_hash(root).await.expect(\"read HEAD\");" };
  { source = "git-utils/src/status_tests.rs"; line = 219; end_line = 219;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let head = \
      crate::get_head_commit_hash(root).await.expect(\"read HEAD\");" };
  { source = "git-utils/src/trust.rs"; line = 157; end_line = 160;
    pattern_kind = "ident"; chain_kind = "ok";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dot_git_metadata = fs .get_metadata(&dot_git_uri, \
      Default::default(), None) .await .ok()?;" };
  { source = "git-utils/src/trust.rs"; line = 176; end_line = 179;
    pattern_kind = "ident"; chain_kind = "ok";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let git_dir_metadata = fs .get_metadata(&git_dir_uri, \
      Default::default(), None) .await .ok()?;" };
  { source = "git-utils/src/trust.rs"; line = 184; end_line = 184;
    pattern_kind = "ident"; chain_kind = "ok";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let canonical_git_dir_uri = fs.canonicalize(&git_dir_uri, \
      None).await.ok()?;" };
  { source = "git-utils/src/trust.rs"; line = 237; end_line = 240;
    pattern_kind = "ident"; chain_kind = "ok";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let main_metadata = fs .get_metadata(&main_dot_git_uri, \
      Default::default(), None) .await .ok()?;" };
  { source = "git-utils/src/trust.rs"; line = 268; end_line = 271;
    pattern_kind = "ident"; chain_kind = "ok";
    context = "block-head"; terminator = "semicolon";
    text = "let metadata = fs .get_metadata(path, Default::default(), None) \
      .await .ok()?;" };
  { source = "git-utils/src/trust.rs"; line = 277; end_line = 280;
    pattern_kind = "ident"; chain_kind = "ok";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let bytes = fs .read_file(path, Default::default(), None) .await \
      .ok()?;" };
]
