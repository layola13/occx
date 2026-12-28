(*
   Completeness deepening round 61 (2026-12-26, tools line): body-level
   non-plain-pattern await let bindings -- tuple destructures
   [let (a, b) = <expr>.await;], mutable bindings
   [let mut x = <expr>.await;] and struct destructures
   [let S { f, .. } = <expr>.await;], optionally fallible
   (504 occurrences over 7 of the 18 owning crates; see
   codex_body_let_await_pattern_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies remaining crates 61 (test-file 55; code-mode-host 55, apply-patch 5, code-mode 1)
   occurrences semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([tuple] / [mut-ident] / [struct]),
   await_kind ([plain-call] / [method-call] / [path-call] /
   [place]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments dropped
   where collapsing would let them swallow code), in source order.
   ococ overlap: OCaml destructures or mutates a synchronously
   produced value with no [.await] suspension point; registered
   only, no replacement.
*)


open Codex_body_let_await_pattern_semantics

let bodied_occurrences = 61

let all_occurrences : await_pattern_let list = [
  { source = "apply-patch/src/file_update.rs"; line = 192; end_line = 196;
    pattern_kind = "struct"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let AppliedPatch { original_contents, new_contents, } = \
      derive_new_contents_from_chunks(path, chunks, fs, true, sandbox) \
      .await?;" };
  { source = "apply-patch/src/invocation.rs"; line = 150; end_line = 151;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (cwd, physical_cwd) = checked_patch_cwd(cwd, \
      workdir.as_deref(), fs, sandbox).await?;" };
  { source = "apply-patch/src/invocation.rs"; line = 211; end_line = 215;
    pattern_kind = "struct"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let ApplyPatchFileUpdate { unified_diff, content: contents, .. \
      } = unified_diff_from_chunks(&path, &chunks, fs, sandbox).await?;" };
  { source = "apply-patch/src/invocation.rs"; line = 251; end_line = 251;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (dir, physical) = checked_directory(dir, fs, \
      sandbox).await?;" };
  { source = "apply-patch/src/lib.rs"; line = 572; end_line = 582;
    pattern_kind = "struct"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let AppliedPatch { original_contents, new_contents, } = \
      derive_new_contents_from_chunks( &path_uri, chunks, fs, \
      follow_symlinks, sandbox, ) .await?;" };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 18; end_line = 18;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (legacy_id, _legacy_lease) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 53; end_line = 53;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, _events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 133; end_line = 133;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, _events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 159; end_line = 159;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, mut events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 204; end_line = 204;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, _events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 237; end_line = 237;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, lease) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 251; end_line = 251;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, _events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 252; end_line = 260;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, mut execution) = execute_events( &host, \
      execute_request( &session_id, \"execution-termination\", \"await new \
      Promise(() => {});\", ), ) .await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 282; end_line = 282;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, _events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 292; end_line = 300;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, mut execution) = execute_events( &host, \
      execute_request( &session_id, \"execution-oversized\", \"await new \
      Promise(() => {});\", ), ) .await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 342; end_line = 342;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, _events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 355; end_line = 363;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, mut execution) = execute_events( &host, \
      execute_request( &session_id, \"execution-unmatched\", \"await new \
      Promise(() => {});\", ), ) .await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 418; end_line = 418;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, _events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 437; end_line = 445;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, mut execution) = execute_events( &host, \
      execute_request( &session_id, \"execution-retry\", \"await new \
      Promise(() => {});\", ), ) .await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 509; end_line = 509;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, _events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 534; end_line = 542;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, mut execution) = execute_events( &host, \
      execute_request( &session_id, \"execution-backpressure\", \"await \
      new Promise(() => {});\", ), ) .await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 617; end_line = 617;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, _events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 664; end_line = 664;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_cell_id, mut execution) = execute_events(&host, \
      request).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 19; end_line = 19;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (opened, stream) = open_session_with_truncation(host, \
      None).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 26; end_line = 26;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, mut lease) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 179; end_line = 179;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (broken, _broken_lease) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 180; end_line = 180;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (healthy, _healthy_lease) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 200; end_line = 200;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_, mut events) = execute_events(&host, request).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 218; end_line = 218;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, mut session_events) = \
      open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 225; end_line = 225;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, mut execution) = execute_events(&host, \
      request).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 322; end_line = 322;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, _events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 347; end_line = 347;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_cell_id, mut execution) = execute_events(&host, \
      request).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 390; end_line = 390;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, mut session_events) = \
      open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 422; end_line = 422;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, mut execution) = execute_events(&host, \
      request).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 474; end_line = 474;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, _events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 475; end_line = 483;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, mut execution) = execute_events( &host, \
      execute_request( &session_id, \"execution-wait\", \"await new \
      Promise(() => {});\", ), ) .await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 516; end_line = 516;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, _events) = open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 538; end_line = 538;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session_id, mut session_events) = \
      open_session(&host).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 545; end_line = 545;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, mut execution) = execute_events(&host, \
      request).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 590; end_line = 590;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (opened, _lease) = open_session_with_truncation(&host, \
      output_truncation).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 601; end_line = 601;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_, mut execution) = execute_events(&host, request).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 640; end_line = 641;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (opened, mut lease) = open_session_with_truncation(&host, \
      Some(proto::OutputTruncation::Server.into())).await;" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 646; end_line = 646;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, mut execution) = execute_events(&host, \
      request).await;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1344; end_line = 1344;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut original = \
      HostHarness::start(\"grpc://127.0.0.1:0\").await?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 122; end_line = 122;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut stream, _) = listener.accept().await?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 99; end_line = 99;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut client, _) = listener.accept().await?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 40; end_line = 40;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut client = \
      CodeModeHostClient::connect(host.endpoint).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 16; end_line = 17;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut child = PluginProcess::spawn(&program, \
      &tokio_util::sync::CancellationToken::new()).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 61; end_line = 62;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut child = PluginProcess::spawn(&program, \
      &tokio_util::sync::CancellationToken::new()).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 91; end_line = 91;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (id, error) = receive(&mut child).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 118; end_line = 119;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut child = PluginProcess::spawn(&program, \
      &tokio_util::sync::CancellationToken::new()).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 154; end_line = 155;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut child = PluginProcess::spawn(&program, \
      &tokio_util::sync::CancellationToken::new()).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 203; end_line = 203;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (instance, reply) = receive(&mut child).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 223; end_line = 224;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut child = PluginProcess::spawn(&program, \
      &tokio_util::sync::CancellationToken::new()).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 232; end_line = 232;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (id, error) = receive(&mut child).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 262; end_line = 262;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (id, error) = receive(&mut child).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 282; end_line = 283;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut child = PluginProcess::spawn(&program, \
      &tokio_util::sync::CancellationToken::new()).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 365; end_line = 366;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut child = PluginProcess::spawn(&program, \
      &tokio_util::sync::CancellationToken::new()).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 420; end_line = 420;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (id, error) = receive(&mut child).await?;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 482; end_line = 483;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut child = PluginProcess::spawn(&program, \
      &tokio_util::sync::CancellationToken::new()).await?;" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 79; end_line = 79;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cached = client.lock().await;" };
]
