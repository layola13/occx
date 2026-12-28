(*
   Completeness deepening round 66 (2026-12-26, tools line): body-level
   chained-receiver message-annotated extraction let bindings
   [let x = <recv>.method(..).expect(msg);] /
   [let x = <recv>?.context(msg)?;] /
   [let x = <place>.with_context(|| ..)?;]
   (92 of 410 occurrences; see
   codex_body_let_chained_message_extraction_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core).  This module bodies remaining crates 92 (apply-patch 3, code-mode 1, code-mode-host 29, exec-server-protocol 4, ext/goal 4, file-search 4, file-watcher 9, git-utils 28, tools 3)
   occurrences semantic 1:1, each occurrence a
   record of source, line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple]), receiver_kind ([method-call] / [try] /
   [field] / [place] / [macro-call] / [turbofish-call]), tail_kind
   ([expect] / [context] / [with_context]), context (what
   immediately precedes the binding), terminator ([semicolon]) and
   binding text verbatim with whitespace outside string literals
   collapsed (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap: OCaml binds a
   synchronously produced value and raises or returns a result
   explicitly; there is no [.expect(msg)] / anyhow [context]
   extraction convention; registered only, no replacement.
*)


open Codex_body_let_chained_message_extraction_semantics

let bodied_occurrences = 92

let all_occurrences : chained_message_extraction_let list = [
  { source = "apply-patch/src/invocation.rs"; line = 943; end_line = 946;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let change = action .changes() .get(&source_path) \
      .expect(\"source file change present\");"; };
  { source = "apply-patch/src/lib.rs"; line = 195; end_line = 195;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-attribute";
    terminator = "semicolon";
    text = "let filename = \
      path.basename().expect(\"path should not be empty\");"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 14; end_line = 16;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let scenarios_dir = scenarios_marker .parent() \
      .context(\"scenario marker should have a parent directory\")?;"; };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 19; end_line = 19;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let legacy = \
      host.state.session(&legacy_id).expect(\"legacy session\");"; };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 40; end_line = 40;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session = \
      host.state.session(&opened.session_id).expect(\"session\");"; };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 41; end_line = 41;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let first = \
      session.delegate_permit().expect(\"first callback\");"; };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 42; end_line = 42;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let second = \
      session.delegate_permit().expect(\"second callback\");"; };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 49; end_line = 49;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let replacement = \
      session.delegate_permit().expect(\"reused callback capacity\");"; };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 51; end_line = 51;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let legacy_replacement = \
      legacy.delegate_permit().expect(\"reused legacy capacity\");"; };
  { source = "code-mode-host/src/grpc/conversions_tests.rs"; line = 120; end_line = 120;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let state = \
      response.into_inner().state.expect(\"wait outcome\");"; };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 134; end_line = 134;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session = \
      host.state.session(&session_id).expect(\"open session\");"; };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 205; end_line = 205;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session = \
      host.state.session(&session_id).expect(\"open session\");"; };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 238; end_line = 238;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session = \
      host.state.session(&session_id).expect(\"open session\");"; };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 262; end_line = 262;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session = \
      host.state.session(&session_id).expect(\"open session\");"; };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 447; end_line = 447;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session = \
      host.state.session(&session_id).expect(\"open session\");"; };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 60; end_line = 60;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let next = \
      stream.next().now_or_never().expect(\"idle heartbeat due\");"; };
  { source = "code-mode-host/src/grpc_transport.rs"; line = 29; end_line = 31;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let local_address = listener .local_addr() \
      .context(\"failed to read code-mode gRPC listen address\")?;"; };
  { source = "code-mode-host/src/transport_tests.rs"; line = 11; end_line = 13;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let bind_address = \"127.0.0.1:0\" .parse() \
      .expect(\"gRPC test listener should have a valid bind address\");"; };
  { source = "code-mode-host/src/transport_tests.rs"; line = 17; end_line = 19;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let local_addr = listener .local_addr() \
      .expect(\"gRPC test listener should have a local address\");"; };
  { source = "code-mode-host/tests/grpc.rs"; line = 1466; end_line = 1466;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let reset = \
      first.err().expect(\"first call must report the reset\");"; };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 73; end_line = 76;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let request = Request::builder() \
      .uri(format!(\"{}/healthz\", host.endpoint)) \
      .body(Body::empty()) \
      .context(\"failed to build gRPC code-mode host health request\")?;"; };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 96; end_line = 98;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let address = endpoint .strip_prefix(\"http://\") \
      .context(\"gRPC code-mode host URL should use http://\")?;"; };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 123; end_line = 129;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let mut host = \
      Command::new(codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\")?) .args([\"--listen\", \"grpc://127.0.0.1:0\"]) .stdout(Stdio::piped()) .stderr(Stdio::piped()) .kill_on_drop( true) .spawn() .context(\"failed to start gRPC code-mode host\")?;"; };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 130; end_line = 133;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stdout = host .stdout .take() \
      .context(\"gRPC code-mode host stdout is unavailable\")?;"; };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 163; end_line = 165;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let duration = response .code_mode_host_duration() \
      .context(\"missing stdio exec timing\")?;"; };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 220; end_line = 222;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let duration = initial .code_mode_host_duration() \
      .context(\"missing exec timing\")?;"; };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 245; end_line = 247;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let duration = outcome .code_mode_host_duration() \
      .context(\"missing wait timing\")?;"; };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 268; end_line = 270;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let duration = terminated .code_mode_host_duration() \
      .context(\"missing termination timing\")?;"; };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 293; end_line = 295;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let duration = missing .code_mode_host_duration() \
      .context(\"missing absent-cell timing\")?;"; };
  { source = "code-mode-host/tests/stdio.rs"; line = 1094; end_line = 1097;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let kill_status = std::process::Command::new(\"kill\") \
      .args([\"-KILL\", &pid.to_string()]) .status() \
      .expect(\"kill host process\");"; };
  { source = "code-mode-host/tests/support/host.rs"; line = 20; end_line = 27;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut child = Command::new(host_program) \
      .args([\"--listen\", listen_url]) .stdin(Stdio::null()) \
      .stdout(Stdio::piped()) .stderr(Stdio::piped()) \
      .kill_on_drop( true) .spawn() \
      .context(\"failed to start code-mode host\")?;"; };
  { source = "code-mode-host/tests/support/host.rs"; line = 28; end_line = 31;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stdout = child .stdout .take() \
      .context(\"code-mode host stdout was not captured\")?;"; };
  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 82; end_line = 84;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let command = runtime_rx \
      .recv_timeout(Duration::from_secs(1)) \
      .expect(\"tool error command\");"; };
  { source = "code-mode-runtime/src/runtime/callbacks_tests.rs"; line = 176; end_line = 176;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let state = \
      tc.get_slot::<RuntimeState>().expect(\"runtime state\");"; };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 249; end_line = 249;
    pattern_kind = "ident"; receiver_kind = "place";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let diagnostic = \
      error_text.expect(\"overflowed diagnostics still report failure\");"; };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 254; end_line = 264;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let notice = content_items .iter() .find_map(|item| match \
      item { FunctionCallOutputContentItem::InputText { text } if \
      text.starts_with(\"[Code Mode session output limit reached: omitted \") => { Some(text) } _ => None, }) .expect(\"terminal overflow notice\");"; };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 318; end_line = 318;
    pattern_kind = "ident"; receiver_kind = "place";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let diagnostic = \
      error_text.expect(\"errors remain failures at all budgets\");"; };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1544; end_line = 1545;
    pattern_kind = "ident"; receiver_kind = "turbofish-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let globals = serde_json::from_str::<Vec<String>>(text) \
      .expect(\"global scope inspection should return a JSON array\");"; };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 93; end_line = 95;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let failure = failure_rx .try_recv() \
      .expect(\"shutdown should wait for the cell failure watcher\");"; };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 107; end_line = 109;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let first = state \
      .admit_invocation(&tool_call(\"execution\", 1)) \
      .expect(\"accept early invocation\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1860; end_line = 1868;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let status = \
      std::process::Command::new(std::env::current_exe().expect(\"test binary\")) .arg(\"--exact\") .arg( \"protocol::tests::local_environment_info_resolves_relative_temporary_directory\", ) .env(\"CODEX_TEST_RELATIVE_TMPDIR\", \"1\") .env(\"TMPDIR\", \"relative-temp\") .status() .expect(\"run relative TMPDIR subprocess\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2058; end_line = 2058;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let path = cwd.join(\"note.txt\").expect(\"read path\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2074; end_line = 2079;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let request = wire .try_into_request(|wire| { let cwd = \
      wire.cwd().expect(\"explicit policy cwd\").clone(); \
      Ok(wire.into_context(cwd)) }) \
      .expect(\"strict executor read\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2107; end_line = 2107;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let path = cwd.join(\"note.txt\").expect(\"read path\");"; };
  { source = "ext/goal/tests/accounting.rs"; line = 31; end_line = 40;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let recorded = state .record_token_usage( \"turn-1\", \
      &token_usage( 120, 14, 42, 8, 162, ), ) \
      .expect(\"token delta should be recorded\");"; };
  { source = "ext/goal/tests/accounting.rs"; line = 252; end_line = 254;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let first = state .progress_snapshot(\"turn-1\") \
      .expect(\"descendant usage should create a progress snapshot\");"; };
  { source = "ext/goal/tests/accounting.rs"; line = 268; end_line = 270;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let second = state .progress_snapshot(\"turn-1\") \
      .expect(\"usage received during accounting should remain pending\");"; };
  { source = "ext/goal/tests/steering.rs"; line = 23; end_line = 30;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let original = \
      Template::parse(include_str!(\"../templates/goals/continuation.md\")) .expect(\"original continuation template\") .render([ (\"tokens_used\", \"100\"), (\"token_budget\", \"10000\"), (\"remaining_tokens\", \"9900\"), ]) .expect(\"render original continuation prompt\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 375; end_line = 375;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let last_update = updates.last().cloned().expect(\"update\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 602; end_line = 604;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let result = rx .recv_timeout(Duration::from_secs(2)) \
      .expect(\"run should exit after cancellation\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 607; end_line = 607;
    pattern_kind = "ident"; receiver_kind = "place";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let results = result.expect(\"run ok\");"; };
  { source = "file-search/src/main.rs"; line = 35; end_line = 38;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-attribute";
    terminator = "semicolon";
    text = "let indices = file_match .indices .as_ref() \
      .expect(\"--compute-indices was specified\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 333; end_line = 333;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let inner = watcher.inner.as_ref().expect(\"watcher inner\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 334; end_line = 334;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let inner = inner.lock().expect(\"inner lock\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 344; end_line = 344;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let inner = watcher.inner.as_ref().expect(\"watcher inner\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 345; end_line = 345;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let inner = inner.lock().expect(\"inner lock\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 395; end_line = 395;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let inner = watcher.inner.as_ref().expect(\"watcher inner\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 396; end_line = 396;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let inner_guard = inner.lock().expect(\"inner lock\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 421; end_line = 421;
    pattern_kind = "tuple"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (register_subscriber, non_recursive) = \
      register_thread.join().expect(\"register join\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 425; end_line = 425;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let inner = watcher.inner.as_ref().expect(\"watcher inner\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 426; end_line = 426;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let inner = inner.lock().expect(\"inner lock\");"; };
  { source = "git-utils/src/apply.rs"; line = 612; end_line = 616;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let out = std::process::Command::new(args[0]) \
      .args(&args[1..]) .current_dir(cwd) .output() \
      .expect(\"spawn ok\");"; };
  { source = "git-utils/src/baseline.rs"; line = 286; end_line = 288;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "with_context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tree = repo .find_tree(oid) .with_context(|| \
      format!(\"load tree {}\", path.display()))?;"; };
  { source = "git-utils/src/baseline.rs"; line = 334; end_line = 334;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let tree_id = \
      repo.head_tree_id().context(\"load HEAD tree id\")?;"; };
  { source = "git-utils/src/baseline.rs"; line = 335; end_line = 335;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tree = \
      repo.find_tree(tree_id.detach()).context(\"load HEAD tree\")?;"; };
  { source = "git-utils/src/baseline.rs"; line = 352; end_line = 354;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let tree = repo .find_tree(entry.inner.oid.to_owned()) \
      .context(\"load child tree\")?;"; };
  { source = "git-utils/src/baseline.rs"; line = 492; end_line = 495;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "with_context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let old_bytes = old_entry .map(|entry| read_head_blob(repo, \
      entry)) .transpose() .with_context(|| \
      format!(\"read HEAD content for {}\", change.path))?;"; };
  { source = "git-utils/src/baseline.rs"; line = 496; end_line = 499;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "with_context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let new_bytes = new_entry .map(|_| \
      read_current_file_bytes(root, &change.path)) .transpose() \
      .with_context(|| format!(\"read current content for {}\", \
      change.path))?;"; };
  { source = "git-utils/src/baseline.rs"; line = 658; end_line = 662;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let output = Command::new(\"git\") .current_dir(root) \
      .args(args) .output() .expect(\"run git command\");"; };
  { source = "git-utils/src/baseline.rs"; line = 902; end_line = 902;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let commit = \
      repo.find_commit(head).expect(\"find head commit\");"; };
  { source = "git-utils/src/branch.rs"; line = 129; end_line = 133;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let status = Command::new(\"git\") .current_dir(repo_path) \
      .args(args) .status() .expect(\"git command\");"; };
  { source = "git-utils/src/branch.rs"; line = 138; end_line = 142;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let output = Command::new(\"git\") .current_dir(repo_path) \
      .args(args) .output() .expect(\"git command\");"; };
  { source = "git-utils/src/diff_tests.rs"; line = 10; end_line = 14;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let output = background_command(\"git\") .args(args) \
      .current_dir(cwd) .output() .expect(\"run Git\");"; };
  { source = "git-utils/src/diff_tests.rs"; line = 152; end_line = 155;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let output = background_command(\"mkfifo\") .args(&paths) \
      .output() .expect(\"create FIFO gates\");"; };
  { source = "git-utils/src/diff_tests.rs"; line = 170; end_line = 170;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let input = \
      ready.try_clone().expect(\"clone readiness FIFO\");"; };
  { source = "git-utils/src/diff_tests.rs"; line = 228; end_line = 228;
    pattern_kind = "ident"; receiver_kind = "place";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let task = task.expect(\"read thread entry\");"; };
  { source = "git-utils/src/info.rs"; line = 870; end_line = 876;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let mut child = \
      Command::new(std::env::current_exe().expect(\"find current test executable\")) .args([\"git_metadata_commands_do_not_inherit_stdin\", \"--nocapture\"]) .env(CHILD_ENV, \"1\") .stdin(Stdio::piped()) .spawn() .expect(\"spawn child test process\");"; };
  { source = "git-utils/src/info.rs"; line = 877; end_line = 877;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stdin = \
      child.stdin.take().expect(\"hold child stdin open\");"; };
  { source = "git-utils/src/info.rs"; line = 927; end_line = 931;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let status = std::process::Command::new(\"git\") \
      .args([\"init\", \"-q\"]) .current_dir(repo) .status() \
      .expect(\"initialize test repository\");"; };
  { source = "git-utils/src/info.rs"; line = 934; end_line = 942;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let status = std::process::Command::new(\"git\") .args([ \
      \"config\", \
      \"url.https://alice:secret-token@example.invalid/.insteadOf\", \"https://short.invalid/\", ]) .current_dir(repo) .status() .expect(\"configure credential-bearing remote rewrite\");"; };
  { source = "git-utils/src/info.rs"; line = 948; end_line = 957;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let status = std::process::Command::new(\"git\") .args([ \
      \"remote\", \"add\", \"origin\", \
      \"https://short.invalid/org/repo.git\", ]) \
      .current_dir(repo) .status() \
      .expect(\"configure rewritten remote\");"; };
  { source = "git-utils/src/info.rs"; line = 1004; end_line = 1009;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let status = std::process::Command::new(\"git\") \
      .envs(envs.clone()) .args(args) .current_dir(repo) .status() \
      .expect(\"run Git command\");"; };
  { source = "git-utils/src/info.rs"; line = 1091; end_line = 1095;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let init_status = std::process::Command::new(\"git\") \
      .args([\"init\", \"-q\"]) .current_dir(&repo) .status() \
      .expect(\"initialize test repository\");"; };
  { source = "git-utils/src/info.rs"; line = 1116; end_line = 1125;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let global_status = std::process::Command::new(\"git\") \
      .args([ \"config\", \"--file\", \
      global_config.to_str().expect(\"global config path\"), \
      \"core.fsmonitor\", \"/tmp/fsmonitor-helper\", ]) .status() \
      .expect(\"write global fsmonitor helper\");"; };
  { source = "git-utils/src/info.rs"; line = 1131; end_line = 1135;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let local_status = std::process::Command::new(\"git\") \
      .args([\"config\", \"core.fsmonitor\", \"true\"]) \
      .current_dir(&repo) .status() \
      .expect(\"write local built-in fsmonitor config\");"; };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 153; end_line = 153;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let verified = \
      updates.first().expect(\"publish unambiguous fetch URLs\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 64; end_line = 84;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let output = Command::new(\"git\") .args([ \"-c\", \
      \"user.name=Status Test\", \"-c\", \
      \"user.email=status@example.com\", \"-c\", \
      \"commit.gpgsign=false\", \"-c\", \"core.autocrlf=false\", \
      \"-c\", if cfg!(windows) { \"core.hooksPath=NUL\" } else { \
      \"core.hooksPath=/dev/null\" }, ]) .args(args) \
      .current_dir(cwd) .output() .expect(\"run git\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 148; end_line = 153;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(\"git\") .args([\"-c\", \
      \"core.fsmonitor=false\", \"status\", \"--porcelain\"]) \
      .env(\"GIT_OPTIONAL_LOCKS\", \"0\") \
      .current_dir(&repository) .output() \
      .expect(\"run status without the fix\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 450; end_line = 455;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let retained_result = git_status_runs() .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) \
      .get(&key) .and_then(WeakShared::upgrade) \
      .expect(\"retain the pending shared status scan\");"; };
  { source = "tools/benches/tool_catalog.rs"; line = 32; end_line = 32;
    pattern_kind = "ident"; receiver_kind = "macro-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let path = \
      codex_utils_cargo_bin::find_resource!(path).expect(\"resolve connector fixture\");"; };
  { source = "tools/tests/json_schema_policy_fixtures.rs"; line = 124; end_line = 127;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let fixture_tool = fixture .tools .first() \
      .expect(\"oversized fixture should contain a tool\");"; };
  { source = "tools/tests/json_schema_policy_fixtures.rs"; line = 187; end_line = 187;
    pattern_kind = "ident"; receiver_kind = "macro-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let path = \
      codex_utils_cargo_bin::find_resource!(path).expect(\"fixture should resolve\");"; }
]
