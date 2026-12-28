(* Completeness deepening round 46 (2026-12-25, tools
   line): body-level remaining Arc::new let bindings
   [let <name> = Arc::new(<inner>);] (547
   occurrences over 13 of the 18 owning crates; see
   codex_body_let_arc_new_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   remaining crates share: 136 occurrences (test-file 117; code-mode-host 39, code-mode-runtime 32, file-watcher 23, file-search 15, code-mode 13, git-utils 6, ext/goal 5, tools 2, code-mode-protocol 1)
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

let bodied_occurrences = 136

let all_occurrences : let_arc_new list = [

  { source = "code-mode-host/src/grpc/session.rs"; line = 239; end_line = 244;
    pattern_kind = "ident"; inner_kind = "closure";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failure_handler = Arc::new(move |reason: String| { if let Some\
      (session) = failure_session.upgrade() { tracing::warn!(session_id \
      = %session.id, \"code-mode host session failed: {reason}\"); sessi\
      on.closed.cancel(); } });" };
  { source = "code-mode-host/tests/capacity.rs"; line = 73; end_line = 76;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let delegate = Arc::new(BlockingDelegate { started: Semaphore::new\
      ( 0), release: Semaphore::new( 0), });" };
  { source = "code-mode-host/tests/grpc.rs"; line = 266; end_line = 278;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(RecordingDelegate { results_by_input: Hash\
      Map::from([ ( json!({\"format\": \"mcp\"}), CodeModeToolResult::Mc\
      pCallToolResult(raw.clone()), ), ( json!({\"format\": \"json\"}), \
      CodeModeToolResult::Json(raw.clone()), ), ]), ..Default::default()\
       });" };
  { source = "code-mode-host/tests/grpc.rs"; line = 324; end_line = 324;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-host/tests/grpc.rs"; line = 325; end_line = 325;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-host/tests/grpc.rs"; line = 412; end_line = 415;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(LargeToolResultDelegate { started: Semapho\
      re::new(0), release: Semaphore::new(0), });" };
  { source = "code-mode-host/tests/grpc.rs"; line = 531; end_line = 531;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-host/tests/grpc.rs"; line = 611; end_line = 611;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-host/tests/grpc.rs"; line = 708; end_line = 708;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1010; end_line = 1010;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1054; end_line = 1057;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(LargeToolResultDelegate { started: Semapho\
      re::new( 0), release: Semaphore::new( 0), });" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1129; end_line = 1132;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(LargeToolResultDelegate { started: Semapho\
      re::new( 0), release: Semaphore::new( 0), });" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1349; end_line = 1349;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let attempts = Arc::new(AtomicUsize::new(0));" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 158; end_line = 162;
    pattern_kind = "ident"; inner_kind = "array-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let backends = Arc::new([\"a\", \"b\"].map(|_| { axum::Router::new\
      ().fallback_service(grpc::code_mode_host_server::CodeModeHostServe\
      r::new( codex_code_mode_host::GrpcCodeModeHost::new(), )) }));" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 163; end_line = 163;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let admissions = Arc::new(AtomicUsize::new(0));" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 164; end_line = 164;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rejection = Arc::new(std::sync::Mutex::new( None::<tonic::Stat\
      us>));" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 165; end_line = 165;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rejected_executions = Arc::new(AtomicUsize::new(0));" };
  { source = "code-mode-host/tests/grpc/image_cancellation_tests.rs"; line = 47; end_line = 47;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-host/tests/grpc/network_policy_tests.rs"; line = 22; end_line = 26;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let provider = Arc::new(GrpcCodeModeSessionProvider::with_http_cli\
      ent_factory( format!(\"https://{}\", listener.local_addr()?), Http\
      ClientFactory::new(OutboundProxyPolicy::ReqwestDefault) .with_netw\
      ork_policy(controller.policy()), ));" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 25; end_line = 25;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let calls = Arc::new(AtomicUsize::new(0));" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connections = Arc::new(AtomicUsize::new(0));" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 163; end_line = 163;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let calls = Arc::new(AtomicUsize::new(0));" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 37; end_line = 37;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connections = Arc::new(AtomicUsize::new(0));" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 78; end_line = 78;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let reject = Arc::new(AtomicBool::new(false));" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 157; end_line = 157;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let rejection = Arc::new(Mutex::new( None));" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 159; end_line = 159;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request_count = Arc::new(AtomicUsize::new( 0));" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 262; end_line = 262;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let opens = Arc::new(AtomicUsize::new(0));" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 263; end_line = 263;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let subscriptions = Arc::new(AtomicUsize::new(0));" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 311; end_line = 311;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(NoopCodeModeSessionDelegate);" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 145; end_line = 145;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(BlockingNotificationDelegate::new());" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 203; end_line = 203;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(BlockingNotificationDelegate::new());" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 272; end_line = 272;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(BlockingNotificationDelegate::new());" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 326; end_line = 326;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 126; end_line = 126;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-host/tests/settled.rs"; line = 70; end_line = 70;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let delegate = Arc::new(SlowDelegate::default());" };
  { source = "code-mode-host/tests/stdio.rs"; line = 385; end_line = 385;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-host/tests/stdio.rs"; line = 386; end_line = 386;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-host/tests/stdio.rs"; line = 988; end_line = 988;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate_b = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode-protocol/src/shared_catalog.rs"; line = 65; end_line = 65;
    pattern_kind = "ident"; inner_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shared = Arc::new(tool.into_owned());" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 149; end_line = 149;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell_state = Arc::new(CellState::new(CancellationToken::new())\
      );" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 280; end_line = 283;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let host = Arc::new(TestHost { resume_commit: Some(resume_commit.c\
      lone()), ..TestHost::default() });" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 429; end_line = 429;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = Arc::new(RecordingHost::default());" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 489; end_line = 489;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = Arc::new(RecordingHost::default());" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 555; end_line = 555;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = Arc::new(RecordingHost::default());" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 247; end_line = 247;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "block-head"; terminator = "semicolon";
    text = "let serialized = Arc::new(serialized);" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 490; end_line = 490;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let service = Arc::new(InProcessCodeModeSession::new());" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 524; end_line = 524;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let service = Arc::new(InProcessCodeModeSession::new());" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 65; end_line = 65;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(ReleasableToolDelegate::default());" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 155; end_line = 155;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(ReleasableToolDelegate::default());" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 190; end_line = 190;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(ReleasableToolDelegate::default());" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 274; end_line = 274;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(ReleasableToolDelegate::default());" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 328; end_line = 328;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let zero_delegate = Arc::new(ReleasableToolDelegate::default());" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 333; end_line = 333;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let limited_delegate = Arc::new(ReleasableToolDelegate::default())\
      ;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 408; end_line = 408;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(ReleasableToolDelegate::default());" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 439; end_line = 439;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(ReleasableToolDelegate::default());" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 775; end_line = 775;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let delegate = Arc::new(ReleasableToolDelegate::default());" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1303; end_line = 1303;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let delegate = Arc::new(ReleasableToolDelegate::default());" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1370; end_line = 1370;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let delegate = Arc::new(ReleasableToolDelegate::default());" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 172; end_line = 177;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let host = Arc::new(RuntimeCellHost { delegate, cell_id: cell_id.c\
      lone(), inner: Arc::clone(&self.inner), execution_context: opentel\
      emetry::Context::current(), });" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 185; end_line = 185;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let cell_state = Arc::new(CellState::new(self.inner.shutdown_token\
      .child_token()));" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 102; end_line = 102;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell_state = Arc::new(CellState::new(CancellationToken::new())\
      );" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 207; end_line = 207;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = Arc::new(SessionRuntime::new());" };
  { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 37; end_line = 37;
    pattern_kind = "ident"; inner_kind = "paren";
    context = "block-head"; terminator = "semicolon";
    text = "let shared = Arc::new((Mutex::new(Execution::default()), Condvar::\
      new()));" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 83; end_line = 83;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rejected_slot = Arc::new(Semaphore::new(1));" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 109; end_line = 109;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let instance = Arc::new(Instance::new(packet.instance));" };
  { source = "code-mode-runtime/src/ui/workers_tests.rs"; line = 12; end_line = 12;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let peer = Arc::new(Instance::new( 1));" };
  { source = "code-mode-runtime/src/ui/workers_tests.rs"; line = 13; end_line = 13;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let missing = Arc::new(Instance::new( 2));" };
  { source = "code-mode-runtime/src/ui/workers_tests.rs"; line = 72; end_line = 72;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let instance = Arc::new(Instance::new( 1));" };
  { source = "code-mode-runtime/src/ui/workers_tests.rs"; line = 89; end_line = 89;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let busy = Arc::new(Instance::new( 1));" };
  { source = "code-mode-runtime/src/ui/workers_tests.rs"; line = 90; end_line = 90;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let peer = Arc::new(Instance::new( 2));" };
  { source = "code-mode-runtime/tests/tool_preloads.rs"; line = 213; end_line = 213;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode/src/grpc_session/callbacks_tests.rs"; line = 75; end_line = 75;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "block-head"; terminator = "semicolon";
    text = "let client = Arc::new(client);" };
  { source = "code-mode/src/grpc_session/callbacks_tests.rs"; line = 122; end_line = 122;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let close_started = Arc::new(Notify::new());" };
  { source = "code-mode/src/grpc_session/callbacks_tests.rs"; line = 123; end_line = 123;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let finish_close = Arc::new(Notify::new());" };
  { source = "code-mode/src/grpc_session/deadline_tests.rs"; line = 103; end_line = 103;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let channel = Arc::new(tokio::sync::OnceCell::new());" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 113; end_line = 113;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let recording = Arc::new(RecordingDelegate::default());" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 173; end_line = 173;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let claimed = Arc::new(AtomicBool::new(false));" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 171; end_line = 171;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let session = Arc::new(reconnect::ReconnectableSession::new(self.c\
      lone(), options));" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 292; end_line = 308;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let inner = Arc::new(SessionInner { catalog: opened.supports_catal\
      og_revision.then(Default::default), supports_tool_catalog_signatur\
      e: opened.supports_tool_catalog_signature, supports_namespace_inst\
      ructions: opened.supports_namespace_instructions, id: opened.sessi\
      on_id, output_truncation, route, runtime: tokio::runtime::Handle::\
      current(), state: Mutex::new(SessionState::with_client(client)), w\
      ait_slots: Mutex::new(HashMap::new()), shutdown_requested: AtomicB\
      ool::new(false), shutdown_result: Mutex::new(None), stopped: Cance\
      llationToken::new(), stream_tasks: TaskTracker::new(), completion_\
      permits: Arc::clone(&self.completion_permits), _transport: Arc::cl\
      one(&self.transport), });" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 320; end_line = 323;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let slot = Arc::new(WaitSlot { lock: Arc::new(tokio::sync::Mutex::\
      new(())), active: AtomicBool::new(false), });" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 94; end_line = 97;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(GenerationDelegate { delegate, generation:\
       binding.generation, });" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 167; end_line = 167;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = Arc::new(client);" };
  { source = "code-mode/src/tool_catalog_tests.rs"; line = 10; end_line = 10;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let cache = Arc::new(Mutex::new(Catalog::default()));" };
  { source = "code-mode/src/tool_catalog_tests.rs"; line = 36; end_line = 36;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other = Arc::new(Mutex::new(Catalog::default()));" };
  { source = "ext/goal/src/extension.rs"; line = 648; end_line = 656;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let extension = Arc::new(GoalExtension::new_with_host_capabilities\
      ( state_dbs, analytics_events_client, registry.event_sink(), metri\
      cs_client, thread_manager, Arc::clone(&goal_service), goal_config,\
       ));" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1659; end_line = 1659;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal_service = Arc::new(GoalService::new());" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1717; end_line = 1717;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let sink = Arc::new(RecordingEventSink::default());" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1719; end_line = 1719;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal_service = Arc::new(GoalService::new());" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1733; end_line = 1733;
    pattern_kind = "ident"; inner_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registry = Arc::new(builder.build());" };
  { source = "file-search/src/lib.rs"; line = 201; end_line = 203;
    pattern_kind = "ident"; inner_kind = "closure";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let notify = Arc::new(move || { let _ = notify_tx.send(WorkSignal:\
      :NucleoNotify); });" };
  { source = "file-search/src/lib.rs"; line = 214; end_line = 224;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inner = Arc::new(SessionInner { search_directories, limit: lim\
      it.get(), threads: threads.get(), index_unit, respect_gitignore, c\
      ancelled, shutdown: Arc::new(AtomicBool::new(false)), reporter, wo\
      rk_tx, });" };
  { source = "file-search/src/lib.rs"; line = 319; end_line = 319;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let reporter = Arc::new(RunReporter::default());" };
  { source = "file-search/src/lib_tests.rs"; line = 267; end_line = 267;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reporter = Arc::new(RecordingReporter::default());" };
  { source = "file-search/src/lib_tests.rs"; line = 292; end_line = 292;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reporter = Arc::new(RecordingReporter::default());" };
  { source = "file-search/src/lib_tests.rs"; line = 304; end_line = 314;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inner = Arc::new(SessionInner { search_directories: vec![dir.p\
      ath().to_path_buf()], limit: 50, threads: 1, index_unit: None, res\
      pect_gitignore: true, cancelled: Arc::new(AtomicBool::new(false)),\
       shutdown: Arc::new(AtomicBool::new(false)), reporter: reporter.cl\
      one(), work_tx, });" };
  { source = "file-search/src/lib_tests.rs"; line = 358; end_line = 358;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reporter = Arc::new(RecordingReporter::default());" };
  { source = "file-search/src/lib_tests.rs"; line = 389; end_line = 389;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reporter = Arc::new(RecordingReporter::default());" };
  { source = "file-search/src/lib_tests.rs"; line = 416; end_line = 416;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancel_flag = Arc::new(AtomicBool::new(false));" };
  { source = "file-search/src/lib_tests.rs"; line = 418; end_line = 418;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reporter_a = Arc::new(RecordingReporter::default());" };
  { source = "file-search/src/lib_tests.rs"; line = 427; end_line = 427;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reporter_b = Arc::new(RecordingReporter::default());" };
  { source = "file-search/src/lib_tests.rs"; line = 449; end_line = 449;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reporter = Arc::new(RecordingReporter::default());" };
  { source = "file-search/src/lib_tests.rs"; line = 560; end_line = 560;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let cancelled = Arc::new(AtomicBool::new(false));" };
  { source = "file-search/src/lib_tests.rs"; line = 561; end_line = 571;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inner = Arc::new(SessionInner { search_directories: vec![dir.p\
      ath().to_path_buf()], limit: 50, threads: 1, index_unit: None, res\
      pect_gitignore: true, cancelled: cancelled.clone(), shutdown: Arc:\
      :new(AtomicBool::new(false)), reporter: Arc::new(RecordingReporter\
      ::default()), work_tx: unbounded().0, });" };
  { source = "file-search/src/lib_tests.rs"; line = 589; end_line = 589;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancel_flag = Arc::new(AtomicBool::new(true));" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 30; end_line = 30;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 58; end_line = 58;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 234; end_line = 234;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 251; end_line = 251;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 266; end_line = 266;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 282; end_line = 282;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 301; end_line = 301;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 310; end_line = 310;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 327; end_line = 327;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::new().expect(\"watcher\"));" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 359; end_line = 359;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::new().expect(\"watcher\"));" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 390; end_line = 390;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::new().expect(\"watcher\"));" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 439; end_line = 439;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 468; end_line = 468;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 491; end_line = 491;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 516; end_line = 516;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 550; end_line = 550;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 593; end_line = 593;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 636; end_line = 636;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 684; end_line = 684;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::new()?);" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 714; end_line = 714;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::new()?);" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 771; end_line = 771;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = Arc::new(FileWatcher::noop());" };
  { source = "file-watcher/src/lib.rs"; line = 191; end_line = 195;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = Arc::new(ReceiverInner { changed_paths: AsyncMutex::ne\
      w(BTreeSet::new()), notify: Notify::new(), sender_count: AtomicUsi\
      ze::new(1), });" };
  { source = "file-watcher/src/lib.rs"; line = 422; end_line = 422;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = Arc::new(RwLock::new(WatchState::default()));" };
  { source = "git-utils/src/status_tests.rs"; line = 341; end_line = 341;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let scan_count = Arc::new(AtomicUsize::new(0));" };
  { source = "git-utils/src/status_tests.rs"; line = 362; end_line = 362;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let scan_count = Arc::new(AtomicUsize::new(0));" };
  { source = "git-utils/src/status_tests.rs"; line = 389; end_line = 389;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let scan_count = Arc::new(AtomicUsize::new(0));" };
  { source = "git-utils/src/status_tests.rs"; line = 435; end_line = 435;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let scan_count = Arc::new(AtomicUsize::new(0));" };
  { source = "git-utils/src/status_tests.rs"; line = 477; end_line = 477;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let scan_count = Arc::new(AtomicUsize::new(0));" };
  { source = "git-utils/src/status_tests.rs"; line = 529; end_line = 529;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let scan_count = Arc::new(AtomicUsize::new(0));" };
  { source = "tools/src/output_schema_tests.rs"; line = 15; end_line = 15;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let raw = Arc::new(raw);" };
  { source = "tools/src/tool_search_tests.rs"; line = 69; end_line = 69;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let spec = Arc::new(spec);" };
]
