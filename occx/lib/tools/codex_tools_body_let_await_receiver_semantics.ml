(*
   Completeness deepening round 63 (2026-12-26, tools line): body-level
   plain-identifier await let bindings with a receiver expression
   [let x = <recv>.<method>(<args>).await;] /
   [let x = <Path>::<fn>(<args>).await;] / [let x = <place>.await;]
   (130 of 757 occurrences; see
   codex_body_let_await_receiver_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies remaining crates 130 (apply-patch 2, code-mode 14, code-mode-host 54, code-mode-runtime 14, ext/goal 46) occurrences semantic 1:1,
   each occurrence a record of source, line, end_line, pattern_kind
   ([ident]), await_kind ([method-call] / [path-call] / [place] /
   [paren-callee]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments dropped
   where collapsing would let them swallow code), in source order.
   ococ overlap: OCaml binds a synchronously produced value with no
   [.await] suspension point; registered only, no replacement.
*)


open Codex_body_let_await_receiver_semantics

let bodied_occurrences = 130

let all_occurrences : await_receiver_let list = [
  { source = "apply-patch/src/invocation.rs"; line = 149; end_line = 156;
    pattern_kind = "ident"; await_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let result = async { let (cwd, physical_cwd) = \
      checked_patch_cwd(cwd, workdir.as_deref(), fs, sandbox).await?; \
      args.check_patch_parents(&cwd, &physical_cwd, fs, sandbox) \
      .await?; verify_apply_patch_args(args, &cwd, fs, sandbox).await \
      } .await;" };
  { source = "apply-patch/src/lib.rs"; line = 698; end_line = 700;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let metadata = fs .get_metadata(path, GetMetadataOptions { \
      follow_symlinks }, sandbox) .await?;" };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 68; end_line = 73;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = host \
      .open_session(Request::new(proto::OpenSessionRequest { \
      max_pending_delegate_calls: Some(0), ..Default::default() })) \
      .await;" };
  { source = "code-mode-host/src/grpc/delegate.rs"; line = 38; end_line = 40;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let execution_id = session \
      .execution_id(invocation.cell_id.as_str(), &cancellation) \
      .await?;" };
  { source = "code-mode-host/src/grpc/delegate.rs"; line = 94; end_line = 96;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let execution_id = session .execution_id(cell_id.as_str(), \
      &cancellation) .await?;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 391; end_line = 396;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = session .terminate(TerminateRequest { cell_id: \
      CellId::new(request.cell_id), max_output_tokens, }) .await?;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 723; end_line = 730;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = host \
      .open_session(Request::new(proto::OpenSessionRequest { \
      heartbeat_interval_s: 0, max_pending_delegate_calls: None, \
      cell_execution_limits: None, output_truncation: Some(42), })) \
      .await;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 224; end_line = 224;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 321; end_line = 321;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 407; end_line = 407;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 485; end_line = 485;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 529; end_line = 529;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 609; end_line = 609;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 706; end_line = 706;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 757; end_line = 757;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 805; end_line = 805;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 837; end_line = 837;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 926; end_line = 926;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1008; end_line = 1008;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1052; end_line = 1052;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1127; end_line = 1127;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1182; end_line = 1182;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1275; end_line = 1275;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1659; end_line = 1659;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1702; end_line = 1702;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 79; end_line = 79;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = \
      tokio::net::TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 117; end_line = 117;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = \
      tokio::net::TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 223; end_line = 223;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = \
      tokio::net::TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/image_cancellation_tests.rs"; line = 26; end_line = 26;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/network_policy_tests.rs"; line = 14; end_line = 14;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = \
      tokio::net::TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/network_policy_tests.rs"; line = 45; end_line = 45;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 48; end_line = 48;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = \
      tokio::net::TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 127; end_line = 127;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = \
      tokio::net::TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 172; end_line = 172;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = \
      tokio::net::TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 35; end_line = 35;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 96; end_line = 96;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 171; end_line = 171;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 295; end_line = 295;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = TcpListener::bind(\"127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 143; end_line = 143;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 201; end_line = 201;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 270; end_line = 270;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 324; end_line = 324;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 33; end_line = 33;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 43; end_line = 43;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 65; end_line = 65;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 39; end_line = 39;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 188; end_line = 188;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 18; end_line = 30;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = async { let source = format!(\"/*{}*/ export \
      default () => 'x'.repeat(5000);\", \"p\".repeat(40 * 1024)); for \
      (message, expected) in [ (json!({\"type\": \"initialize\", \
      \"source\": source}), json!({\"type\": \"initialized\"})), \
      (json!({\"type\": \"dispatch\", \"id\": 0, \"export\": \
      \"default\", \"returnMode\": \"maybeAsync\"}), json!({\"type\": \
      \"reply\", \"id\": 0, \"value\": \"x\".repeat(5000)})), \
      (json!({\"type\": \"close\"}), json!({\"type\": \"closed\"})), ] \
      { send(&mut child, 7, message).await?; assert_eq!(receive(&mut \
      child).await?, (7, expected)); } anyhow::Ok(()) } .await;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 63; end_line = 110;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = async { let source = r#\"\n            export \
      function run() {\n                const promise = \
      Promise.reject(Error('tracked failure'));\n                \
      promise.catch(() => {});\n                return promise;\n      \
            }\n        \"#; for (instance, return_mode, code) in [ (1, \
      \"sync\", \"invalid_result\"), (2, \"maybeAsync\", \
      \"execution_failed\"), ] { send( &mut child, instance, \
      json!({\"type\": \"initialize\", \"source\": source}), ) \
      .await?; assert_eq!( receive(&mut child).await?, (instance, \
      json!({\"type\": \"initialized\"})) ); send( &mut child, \
      instance, json!({\"type\": \"dispatch\", \"id\": 0, \"export\": \
      \"run\", \"returnMode\": return_mode}), ) .await?; let (id, \
      error) = receive(&mut child).await?; assert_eq!( (id, \
      error[\"type\"].as_str(), error[\"code\"].as_str()), (instance, \
      Some(\"error\"), Some(code)) ); if return_mode == \"maybeAsync\" \
      { assert!( error[\"scriptError\"][\"message\"] .as_str() \
      .is_some_and(|diagnostic| diagnostic.contains(\"tracked \
      failure\")) ); } assert_eq!( receive(&mut child).await?, \
      (instance, json!({\"type\": \"closed\"})) ); } anyhow::Ok(()) } \
      .await;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 120; end_line = 146;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = async { let source = \"export function run() { \
      return new Promise(() => {}); }\"; send( &mut child, 1, \
      json!({\"type\": \"initialize\", \"source\": source}), ) \
      .await?; assert_eq!( receive(&mut child).await?, (1, \
      json!({\"type\": \"initialized\"})) ); send( &mut child, 1, \
      json!({\"type\": \"dispatch\", \"id\": 0, \"export\": \"run\", \
      \"returnMode\": \"maybeAsync\"}), ) .await?; assert_eq!( \
      receive(&mut child).await?, (1, json!({\"type\": \"pending\", \
      \"id\": 0})) ); send(&mut child, 1, json!({\"type\": \
      \"close\"})).await?; assert_eq!(receive(&mut child).await?, (1, \
      json!({\"type\": \"closed\"}))); anyhow::Ok(()) } .await;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 156; end_line = 215;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = async { let source = r#\"\n            const \
      resolvers = [];\n            export function wait() { return new \
      Promise(resolve => resolvers.push(resolve)); }\n            \
      export function finish() {\n                for (const resolve \
      of resolvers) resolve('done');\n                return \
      'finished';\n            }\n        \"#; send( &mut child, 1, \
      json!({\"type\": \"initialize\", \"source\": source}), ) \
      .await?; assert_eq!( receive(&mut child).await?, (1, \
      json!({\"type\": \"initialized\"})) ); let sync_id = \
      MAX_PENDING_PROMISES as u64; for id in 0..sync_id { send( &mut \
      child, 1, json!({\"type\": \"dispatch\", \"id\": id, \"export\": \
      \"wait\", \"returnMode\": \"maybeAsync\"}), ) .await?; \
      assert_eq!( receive(&mut child).await?, (1, json!({\"type\": \
      \"pending\", \"id\": id})) ); } send( &mut child, 1, \
      json!({\"type\": \"dispatch\", \"id\": sync_id, \"export\": \
      \"finish\", \"returnMode\": \"sync\"}), ) .await?; assert_eq!( \
      receive(&mut child).await?, ( 1, json!({\"type\": \"reply\", \
      \"id\": sync_id, \"value\": \"finished\"}) ) ); let mut resolved \
      = Vec::new(); for _ in 0..sync_id { let (instance, reply) = \
      receive(&mut child).await?; let id = \
      reply[\"id\"].as_u64().unwrap(); assert_eq!( (instance, reply), \
      (1, json!({\"type\": \"reply\", \"id\": id, \"value\": \
      \"done\"})) ); resolved.push(id); } resolved.sort_unstable(); \
      assert_eq!(resolved, (0..sync_id).collect::<Vec<_>>()); \
      anyhow::Ok(()) } .await;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 225; end_line = 274;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = async { send( &mut child, 1, json!({\"type\": \
      \"initialize\", \"source\": \"export default => ;\"}), ) \
      .await?; let (id, error) = receive(&mut child).await?; \
      assert_eq!(id, 1); assert_eq!(error[\"code\"], \
      \"invalid_program\"); \
      assert_eq!(error[\"scriptError\"][\"line\"], 1); \
      assert!(error[\"scriptError\"][\"column\"].is_number()); \
      assert_eq!(error[\"scriptError\"][\"truncated\"], false); \
      assert_eq!( receive(&mut child).await?, (1, json!({\"type\": \
      \"closed\"})) ); let source = format!( r#\"export function \
      fail() {{ throw Error('xxx\\u001b[31m' + \
      'x'.repeat({MAX_SCRIPT_ERROR_BYTES})); }}\"# ); send( &mut \
      child, 2, json!({\"type\": \"initialize\", \"source\": source}), \
      ) .await?; assert_eq!( receive(&mut child).await?, (2, \
      json!({\"type\": \"initialized\"})) ); send( &mut child, 2, \
      json!({\"type\": \"dispatch\", \"id\": 0, \"export\": \"fail\", \
      \"returnMode\": \"sync\"}), ) .await?; let (id, error) = \
      receive(&mut child).await?; assert_eq!(id, 2); let message = \
      error[\"scriptError\"][\"message\"].as_str().unwrap(); \
      assert!(message.contains(\"Error: xxx\\u{001b}[31m\")); \
      assert!(message.len() <= MAX_SCRIPT_ERROR_BYTES); \
      assert_eq!(error[\"scriptError\"][\"truncated\"], true); \
      assert_eq!( receive(&mut child).await?, (2, json!({\"type\": \
      \"closed\"})) ); anyhow::Ok(()) } .await;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 284; end_line = 347;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = async { let cases = [ ( \"import 'forbidden';\", \
      \"invalid_program\", \"module imports are unavailable\", ), ( \
      \"await import('forbidden');\", \"execution_failed\", \"Not \
      supported\", ), (\"eval('1 + 1');\", \"execution_failed\", \
      \"EvalError\"), ( \"new Function('return 1')();\", \
      \"execution_failed\", \"EvalError\", ), ( \"WebAssembly;\", \
      \"execution_failed\", \"WebAssembly is not defined\", ), ( \"new \
      ArrayBuffer(1);\", \"execution_failed\", \"ArrayBuffer is not \
      defined\", ), ( \"new Uint8Array(1);\", \"execution_failed\", \
      \"Uint8Array is not defined\", ), ]; for (instance, (source, \
      code, diagnostic)) in (1_u64..).zip(cases) { send( &mut child, \
      instance, json!({\"type\": \"initialize\", \"source\": source}), \
      ) .await?; let (id, error) = receive(&mut child) .await \
      .with_context(|| format!(\"loading {source}\"))?; assert_eq!( \
      (id, error[\"type\"].as_str(), error[\"code\"].as_str()), \
      (instance, Some(\"error\"), Some(code)), \"{source}\" ); \
      assert!( error[\"scriptError\"][\"message\"] .as_str() \
      .is_some_and(|message| message.contains(diagnostic)), \
      \"{source}: {error}\" ); assert_eq!( receive(&mut child).await?, \
      (instance, json!({\"type\": \"closed\"})), \"{source}\" ); } \
      anyhow::Ok(()) } .await;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 348; end_line = 348;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exit = child.close().await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 367; end_line = 474;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = async { let source = r#\"\n            let n = 0;\n \
                 export function count() { return String(++n); }\n     \
             export function caught() {\n                const p = \
      Promise.reject('handled');\n                p.catch(() => {});\n \
                     return 'ok';\n            }\n            export \
      function detached() {\n                Promise.resolve().then(() \
      => { throw Error('detached failure'); });\n                \
      return 'ok';\n            }\n        \"#; for instance in \
      [HEALTHY, REJECTING] { send( &mut child, instance, \
      json!({\"type\": \"initialize\", \"source\": source}), ) \
      .await?; assert_eq!( receive(&mut child).await?, (instance, \
      json!({\"type\": \"initialized\"})) ); } for (instance, export, \
      expected) in [ (HEALTHY, \"count\", \"1\"), (HEALTHY, \"count\", \
      \"2\"), (REJECTING, \"caught\", \"ok\"), (REJECTING, \"count\", \
      \"1\"), ] { send( &mut child, instance, json!({\"type\": \
      \"dispatch\", \"id\": 0, \"export\": export, \"returnMode\": \
      \"maybeAsync\"}), ) .await?; assert_eq!( receive(&mut \
      child).await?, ( instance, json!({\"type\": \"reply\", \"id\": \
      0, \"value\": expected}) ) ); } send( &mut child, REJECTING, \
      json!({\"type\": \"dispatch\", \"id\": 0, \"export\": \
      \"detached\", \"returnMode\": \"maybeAsync\"}), ) .await?; let \
      (id, error) = receive(&mut child).await?; assert_eq!(id, \
      REJECTING); assert_eq!(error[\"code\"], \"execution_failed\"); \
      assert!( error[\"scriptError\"][\"message\"] .as_str() .unwrap() \
      .contains(\"detached failure\") ); assert_eq!( receive(&mut \
      child).await?, (REJECTING, json!({\"type\": \"closed\"})) ); let \
      source = \"export function loop() { while (true) {} }\"; send( \
      &mut child, LOOPING, json!({\"type\": \"initialize\", \
      \"source\": source}), ) .await?; assert_eq!( receive(&mut \
      child).await?, (LOOPING, json!({\"type\": \"initialized\"})) ); \
      send( &mut child, LOOPING, json!({\"type\": \"dispatch\", \
      \"id\": 0, \"export\": \"loop\", \"returnMode\": \
      \"maybeAsync\"}), ) .await?; send( &mut child, HEALTHY, \
      json!({\"type\": \"dispatch\", \"id\": 0, \"export\": \"count\", \
      \"returnMode\": \"maybeAsync\"}), ) .await?; assert_eq!( \
      receive(&mut child).await?, ( LOOPING, json!({\"type\": \
      \"error\", \"code\": \"execution_timed_out\", \"scriptError\": \
      null}) ) ); assert_eq!( receive(&mut child).await?, (LOOPING, \
      json!({\"type\": \"closed\"})) ); assert_eq!( receive(&mut \
      child).await?, (HEALTHY, json!({\"type\": \"reply\", \"id\": 0, \
      \"value\": \"3\"})) ); anyhow::Ok(()) } .await;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 484; end_line = 503;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = async { let limit = \
      codex_plugin_host::MAX_INSTANCES as u64; let initialize = \
      json!({\"type\":\"initialize\", \"source\":\"export default () \
      => 'ok'\"}); for instance in 0..limit { send(&mut child, \
      instance, initialize.clone()).await?; assert_eq!( receive(&mut \
      child).await?, (instance, json!({\"type\":\"initialized\"})) ); \
      } send(&mut child, 0, json!({\"type\":\"close\"})).await?; \
      assert_eq!(receive(&mut child).await?, (0, \
      json!({\"type\":\"closed\"}))); send(&mut child, limit, \
      initialize).await?; assert_eq!( receive(&mut child).await?, \
      (limit, json!({\"type\":\"initialized\"})) ); anyhow::Ok(()) } \
      .await;" };
  { source = "code-mode-runtime/src/cell_actor/callbacks.rs"; line = 29; end_line = 32;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let callback = AssertUnwindSafe(async move { \
      host.notify(call_id, text, cancellation_token).await }) \
      .catch_unwind() .await;" };
  { source = "code-mode-runtime/src/cell_actor/callbacks.rs"; line = 54; end_line = 57;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let callback = AssertUnwindSafe(async move { \
      host.invoke_tool(invocation, cancellation_token).await }) \
      .catch_unwind() .await;" };
  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 119; end_line = 122;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let task_result = tokio::spawn(async { panic!(\"callback wrapper \
      panic probe\"); }) .await;" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 555; end_line = 555;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let repeated_termination = \
      service.terminate(cell_id(\"1\").into()).await;" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 597; end_line = 606;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_observer = service .begin_wait( WaitRequest { cell_id: \
      cell_id(\"1\"), yield_time_ms: 60_000, max_output_tokens: None, \
      }, None, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 223; end_line = 232;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wait_response = service .begin_wait( WaitRequest { cell_id: \
      cell_id(\"1\"), yield_time_ms: 10_000, max_output_tokens: None, \
      }, None, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 246; end_line = 255;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completion = service .begin_wait( WaitRequest { cell_id: \
      cell_id(\"1\"), yield_time_ms: 10_000, max_output_tokens: None, \
      }, None, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 295; end_line = 304;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = service .begin_wait( WaitRequest { cell_id: \
      cell_id(\"1\"), yield_time_ms: 10_000, max_output_tokens: None, \
      }, None, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 371; end_line = 380;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let zero_wait = zero_session .begin_wait( WaitRequest { cell_id: \
      cell_id(\"1\"), yield_time_ms: 60_000, max_output_tokens: None, \
      }, None, ) .await;" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 88; end_line = 95;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial_event = self .start_cell( cell_id.clone(), request, \
      initial_observation.into(), delegate, ) .await?;" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 109; end_line = 109;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stored_values = runtime.inner.stored_values.lock().await;" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 208; end_line = 208;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cells = runtime.inner.cells.lock().await;" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 261; end_line = 261;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cells = inner.cells.lock().await;" };
  { source = "code-mode-runtime/tests/tool_preloads.rs"; line = 79; end_line = 92;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let started = session .execute( ExecuteRequest { tool_call_id: \
      \"test\".to_string(), namespace_instructions: HashMap::new(), \
      enabled_tools: tools, source: source.to_string(), yield_time_ms: \
      None, max_output_tokens: None, }, delegate, None, ) .await?;" };
  { source = "code-mode/src/grpc_session/deadline.rs"; line = 97; end_line = 97;
    pattern_kind = "ident"; await_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let result = rpc.await;" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 182; end_line = 182;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = deadline::startup(\"transport connection\", \
      self.transport.client()).await?;" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 216; end_line = 233;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = async { let response = \
      client.as_ref().clone().open_session(request).await?; let route \
      = response.metadata().get(ROUTE_HEADER).cloned(); if route \
      .as_ref() .is_some_and(|value| value.as_bytes().len() > 256) { \
      return Err(tonic::Status::invalid_argument( \"session routing \
      token is too long\", )); } let mut lease = \
      response.into_inner(); let first = \
      lease.message().await?.ok_or_else(|| { \
      tonic::Status::unavailable(\"session lease ended before \
      opening\") })?; Ok::<_, tonic::Status>((lease, first, route)) } \
      .await;" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 217; end_line = 217;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = \
      client.as_ref().clone().open_session(request).await?;" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 533; end_line = 533;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = inner.drive_shutdown().await;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 165; end_line = 216;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let opening = async { let mut client = self.client()?; let mut \
      request = self.request(request); if let Some(traceparent) = \
      trace.and_then(|trace| trace.traceparent) && let Ok(traceparent) \
      = traceparent.parse() { \
      request.metadata_mut().insert(\"traceparent\", traceparent); } \
      let mut stream = deadline::session_request( &self, \
      \"execution\", Duration::ZERO, client.execute(request), ) \
      .await? .into_inner(); let first = deadline::session_request( \
      &self, \"execution starting event\", Duration::ZERO, \
      stream.message(), ) .await? .ok_or_else(|| { \"gRPC code-mode \
      execution ended before its starting event\".to_string() })?; let \
      Some(grpc::execute_event::Event::Started(started)) = first.event \
      else { return Err(\"gRPC code-mode execution omitted its \
      starting event\".to_string()); }; \
      super::validate_identifier(&started.execution_id, \"execution \
      ID\")?; if started.execution_id != ownership.execution_id { let \
      error = format!( \"gRPC code-mode execution returned ID {} \
      instead of {}\", started.execution_id, ownership.execution_id ); \
      self.fail(error.clone()); return Err(error); } let admission = \
      self .state .lock() .unwrap_or_else(PoisonError::into_inner) \
      .admit_execution(&ownership.execution_id, &started.cell_id); if \
      let Err(error) = admission { self.fail(error.clone()); return \
      Err(error); } Ok((CellId::new(started.cell_id), stream)) } \
      .await;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 343; end_line = 343;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let permit = lock.lock_owned().await;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 368; end_line = 374;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = deadline::session_request( self, \"wait\", \
      runtime_timeout, client.wait(self.request(request)), ) .await;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 411; end_line = 424;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = deadline::session_request( self, \"termination\", \
      Duration::ZERO, \
      client.terminate(self.request(grpc::TerminateRequest { \
      session_id: self.id.clone(), cell_id: \
      request.cell_id.as_str().to_string(), max_output_tokens: \
      conversion::output_budget( self.output_truncation, \
      request.max_output_tokens, )?, })), ) .await?;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 523; end_line = 532;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = deadline::request( &session, \"wait cancellation\", \
      Duration::ZERO, \
      client.cancel_wait(session.request(grpc::CancelWaitRequest { \
      session_id: session.id.clone(), wait_id, })), ) .await;" };
  { source = "code-mode/src/grpc_session/process_metrics.rs"; line = 20; end_line = 20;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = provider.transport.client().await?;" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 98; end_line = 98;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = binding.session.execute(request, delegate, \
      preempt).await?;" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 116; end_line = 116;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = binding.session.wait(request, preempt).await?;" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 132; end_line = 135;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = binding .session .terminate(TerminateRequest { \
      cell_id, ..request }) .await?;" };
  { source = "ext/goal/src/metrics.rs"; line = 55; end_line = 55;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let settings = thread.thread_settings_snapshot().await;" };
  { source = "ext/goal/src/runtime.rs"; line = 567; end_line = 569;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous_status = self \
      .current_goal_status_for_metrics(Some(snapshot.expected_goal_id.as_str())) \
      .await?;" };
  { source = "ext/goal/src/runtime.rs"; line = 629; end_line = 631;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous_status = self \
      .current_goal_status_for_metrics(Some(snapshot.expected_goal_id.as_str())) \
      .await?;" };
  { source = "ext/goal/src/tool.rs"; line = 300; end_line = 302;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous_status = self .current_goal_status_for_metrics( \
      None) .await?;" };
  { source = "ext/goal/src/tool.rs"; line = 375; end_line = 377;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous_status = self \
      .current_goal_status_for_metrics(Some(snapshot.expected_goal_id.as_str())) \
      .await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 71; end_line = 71;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = create_tool.handle(invocation.clone()).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 107; end_line = 107;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 116; end_line = 122;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = create_tool .handle(tool_call( \"create_goal\", \
      \"call-oversized-goal\", json!({ \"objective\": \"oversized \
      goal\", \"token_budget\": 101 }), )) .await;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 144; end_line = 144;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = create_tool.handle(invocation.clone()).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 210; end_line = 210;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime, \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 253; end_line = 253;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = create_tool.handle(invocation.clone()).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 267; end_line = 267;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 340; end_line = 340;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 391; end_line = 391;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 454; end_line = 454;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 457; end_line = 457;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child = harness.spawn_child(ThreadId::new()).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 459; end_line = 461;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let grandchild = child .spawn_child_with_source(ThreadId::new(), \
      SubAgentSource::Review) .await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 517; end_line = 517;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 529; end_line = 529;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child = harness.spawn_child(ThreadId::new()).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 531; end_line = 531;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let grandchild = child.spawn_child(ThreadId::new()).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 557; end_line = 557;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 559; end_line = 559;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child = harness.spawn_child(ThreadId::new()).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 588; end_line = 590;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completed = tool_by_name(&tools, \"update_goal\") \
      .handle(completion.clone()) .await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 634; end_line = 634;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 710; end_line = 710;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 768; end_line = 768;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 850; end_line = 850;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 883; end_line = 883;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 941; end_line = 941;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1020; end_line = 1020;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1057; end_line = 1057;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1114; end_line = 1114;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1144; end_line = 1144;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = update_tool.handle(invocation.clone()).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1224; end_line = 1230;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = update_tool .handle(tool_call( \"update_goal\", \
      \"call-update-goal\", json!({ \"status\": status }), )) .await;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1250; end_line = 1250;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1302; end_line = 1302;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1323; end_line = 1323;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child = harness.spawn_child(ThreadId::new()).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1337; end_line = 1350;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = harness .goal_service .set_thread_goal( \
      runtime.as_ref(), GoalSetRequest { thread_id, objective: \
      GoalObjectiveUpdate::Set(\"new objective\"), status: \
      Some(ThreadGoalStatus::Active), token_budget: \
      GoalTokenBudgetUpdate::Keep, max_goal_token_budget: None, }, \
      std::future::ready(Ok(())), ) .await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1395; end_line = 1395;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1444; end_line = 1444;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let harness = GoalExtensionHarness::new(runtime.clone(), \
      thread_id).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1447; end_line = 1447;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child = harness.spawn_child(ThreadId::new()).await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1498; end_line = 1504;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = api .set_thread_goal( runtime.as_ref(), request, \
      std::future::ready(Err(failure.clone())), ) .await;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1510; end_line = 1512;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let set = api .set_thread_goal(runtime.as_ref(), request, \
      std::future::ready(Ok(()))) .await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1565; end_line = 1577;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = service .set_thread_goal( runtime.as_ref(), \
      GoalSetRequest { thread_id, objective: \
      GoalObjectiveUpdate::Set(\"bounded goal\"), status: None, \
      token_budget: GoalTokenBudgetUpdate::Keep, \
      max_goal_token_budget: Some(100), }, std::future::ready(Ok(())), \
      ) .await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1607; end_line = 1619;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = service .set_thread_goal( runtime.as_ref(), \
      GoalSetRequest { thread_id, objective: \
      GoalObjectiveUpdate::Keep, status: None, token_budget: \
      GoalTokenBudgetUpdate::Set(Some(99)), max_goal_token_budget: \
      Some(100), }, std::future::ready(Ok(())), ) .await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1622; end_line = 1634;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = service .set_thread_goal( runtime.as_ref(), \
      GoalSetRequest { thread_id, objective: \
      GoalObjectiveUpdate::Keep, status: None, token_budget: \
      GoalTokenBudgetUpdate::Set(None), max_goal_token_budget: \
      Some(100), }, std::future::ready(Ok(())), ) .await?;" };
]
