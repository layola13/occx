(*
   Completeness deepening round 55 (2026-12-25, tools line):
   body-level remaining error-supplying combinator let
   bindings [let <pat> = <expr>.map_err(..)?;] /
   [.ok_or_else(..)?;] / [.ok_or(..)?;] (501 occurrences
   over 15 of the 18 owning crates; see
   codex_body_let_error_combinator_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies
   tools 242 occurrences (test-file 109; code-mode-host 100, code-mode-runtime 62, ext/goal 35, code-mode 20, execpolicy 12, shell-command 4, apply-patch 3, exec-server-protocol 3, code-mode-protocol 1, file-watcher 1, tools 1)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple]), tail_kind ([map_err] / [ok_or_else] /
   [ok_or]), context (what immediately precedes
   the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string
   literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order. ococ overlap: OCaml [Result.map_error] /
   [Option.to_result] supply the same error value but
   there is no method-tail combinator grammar or eager
   [ok_or] argument surface; registered only, no
   replacement.
*)

open Codex_body_let_error_combinator_semantics

let bodied_occurrences = 242

let all_occurrences : error_combinator_let list = [
  { source = "apply-patch/src/file_update.rs"; line = 32; end_line = 43;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let original_contents = fs .read_file_text(path, ReadFileOptions { \
     follow_symlinks }, sandbox) .await .map_err(|err| { \
     ApplyPatchError::IoError(IoError { context: format!( \"Failed to \
     read file to update {}\", path.inferred_native_path_string() ), \
     source: err, }) })?;" };
  { source = "apply-patch/src/invocation.rs"; line = 194; end_line = 205;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let content = fs .read_file_text(&path, Default::default(), \
     sandbox) .await .map_err(|source| { \
     ApplyPatchError::IoError(IoError { context: format!( \"Failed to \
     read {}\", path.inferred_native_path_string() ), source, }) })?;" };
  { source = "apply-patch/src/invocation.rs"; line = 417; end_line = 419;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tree = parser .parse(src, None) \
     .ok_or(ExtractHeredocError::FailedToParsePatchIntoAst)?;" };
  { source = "code-mode-host/src/grpc/conversions.rs"; line = 75; end_line = 77;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let name = definition .tool_name .ok_or_else(|| \
     Status::invalid_argument(\"tool definition is missing its tool \
     name\"))?;" };
  { source = "code-mode-host/src/grpc/conversions.rs"; line = 157; end_line = 157;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let code_mode_host_duration = \
     code_mode_host_duration.ok_or(MissingCodeModeHostDuration)?;" };
  { source = "code-mode-host/src/grpc/delegate.rs"; line = 33; end_line = 36;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let session = self .session .upgrade() .ok_or_else(|| \"code-mode \
     session is closed\".to_string())?;" };
  { source = "code-mode-host/src/grpc/delegate.rs"; line = 41; end_line = 46;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let input_json = invocation .input .as_ref() \
     .map(serde_json::to_vec) .transpose() .map_err(|error| \
     format!(\"failed to encode code-mode tool input: {error}\"))?;" };
  { source = "code-mode-host/src/grpc/delegate.rs"; line = 89; end_line = 92;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let session = self .session .upgrade() .ok_or_else(|| \"code-mode \
     session is closed\".to_string())?;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 275; end_line = 282;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = response.and_then(|response| { let response = \
     response.with_code_mode_host_duration(code_mode_host_duration); \
     let outcome = conversions::execution_outcome(response) \
     .map_err(|error| error.to_string())?; Ok(proto::ExecuteEvent { \
     event: Some(proto::execute_event::Event::Outcome(outcome)), }) \
     }).map_err(Status::internal);" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 277; end_line = 278;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = conversions::execution_outcome(response) \
     .map_err(|error| error.to_string())?;" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 111; end_line = 113;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sequence = execution.tool_call_sequence.checked_add(1).ok_or_e\
     lse(|| { \"code-mode execution tool-call sequence was \
     exhausted\".to_string() })?;" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 191; end_line = 193;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sequence = execution.tool_call_sequence.checked_add(1).ok_or_e\
     lse(|| { \"code-mode execution tool-call sequence was \
     exhausted\".to_string() })?;" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 180; end_line = 185;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = self .sessions .lock() \
     .unwrap_or_else(PoisonError::into_inner) .remove(&session_id) \
     .ok_or_else(|| Status::not_found(format!(\"unknown code-mode \
     session {id}\")))?;" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 437; end_line = 439;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let client = Arc::clone(&self.client_delegate_permits) \
     .try_acquire_owned() .map_err(|_| \"code-mode session has too many \
     pending delegate calls\".to_string())?;" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 440; end_line = 442;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let host = Arc::clone(&self.delegate_permits) .try_acquire_owned() \
     .map_err(|_| \"code-mode host has too many pending delegate \
     calls\".to_string())?;" };
  { source = "code-mode-host/src/process_metrics.rs"; line = 39; end_line = 43;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let permit = self .permits .clone() .try_acquire_owned() \
     .map_err(|_| Status::resource_exhausted(\"process metrics \
     collector is busy\"))?;" };
  { source = "code-mode-host/src/process_metrics.rs"; line = 57; end_line = 61;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = receiver .await .map_err(|_| \
     Status::internal(\"process metrics worker ended\"))? .map_err(|_| \
     Status::internal(\"process metrics collector panicked\"))? \
     .map_err(|_| Status::internal(\"process metrics collection \
     failed\"))?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 225; end_line = 228;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = GrpcCodeModeSessionProvider::new(host.endpoint) \
     .create_session() .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 326; end_line = 332;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider \
     .create_session_with_options(CodeModeSessionOptions { \
     heartbeat_interval_s: 1, ..CodeModeSessionOptions::default() }) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 408; end_line = 411;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = GrpcCodeModeSessionProvider::new(host.endpoint) \
     .create_session() .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 421; end_line = 424;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell = session .execute(execute, delegate.clone(), \
     Some(signal)) .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 426; end_line = 428;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = timeout(TEST_TIMEOUT, cell.initial_response()) \
     .await? .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 445; end_line = 447;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = timeout(TEST_TIMEOUT, wait) .await? \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 454; end_line = 466;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = timeout( TEST_TIMEOUT, session.wait( WaitRequest { \
     cell_id: cell_id.clone(), yield_time_ms: 60_000, \
     max_output_tokens: None, }, None, ), ) .await? \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 487; end_line = 490;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 532; end_line = 535;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 612; end_line = 615;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 618; end_line = 621;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute(pending, delegate.clone(), None) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 709; end_line = 712;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 715; end_line = 718;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute(pending, delegate.clone(), None) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 759; end_line = 762;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 807; end_line = 810;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 839; end_line = 842;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 845; end_line = 852;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute( pending, \
     Arc::new(NoopCodeModeSessionDelegate), None, ) .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 854; end_line = 857;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = started .initial_response() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 895; end_line = 898;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = timeout(TEST_TIMEOUT, first_wait) .await \
     .context(\"active wait was displaced by the rejected observer\")?? \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 907; end_line = 910;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = session .terminate(running_cell.clone().into()) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 928; end_line = 931;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 934; end_line = 941;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute( pending, \
     Arc::new(NoopCodeModeSessionDelegate), None, ) .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 943; end_line = 946;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = started .initial_response() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 968; end_line = 981;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = timeout( TEST_TIMEOUT, session.wait( WaitRequest { \
     cell_id: running_cell.clone(), yield_time_ms: 1, \
     max_output_tokens: None, }, None, ), ) .await \
     .context(\"replacement wait did not observe cancellation \
     retirement\")? .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 990; end_line = 993;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = session .terminate(running_cell.clone().into()) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1011; end_line = 1014;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1058; end_line = 1061;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let slow_session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1062; end_line = 1065;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fast_session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1071; end_line = 1074;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let slow_cell = slow_session .execute(slow_request, \
     delegate.clone(), None) .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1105; end_line = 1107;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = slow_response .context(\"large unary tool response \
     did not complete\")? .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1133; end_line = 1136;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1142; end_line = 1145;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let slow_cell = session .execute(slow, delegate.clone(), None) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1160; end_line = 1163;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = timeout(TEST_TIMEOUT, slow_cell.initial_response()) \
     .await .context(\"slow tool did not finish\")? \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1184; end_line = 1190;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let limited = provider \
     .create_session_with_limits(CodeModeSessionCellExecutionLimits { \
     max_yield_time_ms: Some( 1), max_heap_size_bytes: Some( 16 * 1024 \
     * 1024), }) .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1191; end_line = 1197;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other = provider \
     .create_session_with_limits(CodeModeSessionCellExecutionLimits { \
     max_yield_time_ms: Some( 1_000), max_heap_size_bytes: None, }) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1210; end_line = 1223;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = timeout( TEST_TIMEOUT, limited.wait( WaitRequest { \
     cell_id: cell_id(\"1\"), yield_time_ms: 60_000, max_output_tokens: \
     None, }, None, ), ) .await .context(\"session yield limit did not \
     bound an explicit wait\")? .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1242; end_line = 1245;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = limited .terminate(cell_id(\"1\").into()) .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1350; end_line = 1353;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1367; end_line = 1371;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .clone() .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1387; end_line = 1390;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute(pending, delegate.clone(), None) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1552; end_line = 1555;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute(pending, delegate.clone(), None) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1558; end_line = 1561;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = started .initial_response() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1570; end_line = 1580;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = session .wait( WaitRequest { cell_id: \
     replacement_cell_id.clone(), yield_time_ms: 1, max_output_tokens: \
     None, }, None, ) .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1589; end_line = 1592;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = session \
     .terminate(replacement_cell_id.clone().into()) .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1636; end_line = 1639;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let session = GrpcCodeModeSessionProvider::new(endpoint) \
     .create_session() .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1661; end_line = 1664;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1704; end_line = 1707;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 133; end_line = 135;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = timeout(TEST_TIMEOUT, provider.create_session()) \
     .await? .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 231; end_line = 234;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parent = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 235; end_line = 238;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 251; end_line = 258;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute( req, \
     Arc::new(NoopCodeModeSessionDelegate), None, ) .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 267; end_line = 277;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = session .wait( WaitRequest { cell_id: id.clone(), \
     yield_time_ms: 1, max_output_tokens: None, }, None, ) .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/image_cancellation_tests.rs"; line = 28; end_line = 31;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/image_cancellation_tests.rs"; line = 32; end_line = 35;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other_session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/image_cancellation_tests.rs"; line = 50; end_line = 53;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute(pending, delegate.clone(), None) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/image_cancellation_tests.rs"; line = 60; end_line = 63;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = timeout(Duration::from_secs(1), \
     session.terminate(id.clone().into())) .await .context(\"workload \
     did not stop within the cancellation deadline\")? \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/image_cancellation_tests.rs"; line = 73; end_line = 76;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial = timeout(TEST_TIMEOUT, started.initial_response()) \
     .await .context(\"initial termination response did not arrive\")? \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/network_policy_tests.rs"; line = 56; end_line = 59;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/network_policy_tests.rs"; line = 62; end_line = 69;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute( pending, \
     Arc::new(NoopCodeModeSessionDelegate), None, ) .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/network_policy_tests.rs"; line = 83; end_line = 86;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let replacement = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 72; end_line = 75;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 47; end_line = 50;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = GrpcCodeModeSessionProvider::new(endpoint) \
     .create_session() .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 107; end_line = 110;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 111; end_line = 114;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let last = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 178; end_line = 181;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = GrpcCodeModeSessionProvider::new(endpoint) \
     .create_session() .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 302; end_line = 308;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = GrpcCodeModeSessionProvider::new(endpoint) \
     .create_session_with_options(CodeModeSessionOptions { \
     output_truncation: Server, ..CodeModeSessionOptions::default() }) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 146; end_line = 149;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 204; end_line = 207;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 209; end_line = 212;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell = session .execute(pending, delegate.clone(), None) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 213; end_line = 213;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = cell.initial_response().await.map_err(anyhow::Error::\
     msg)?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 273; end_line = 276;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 279; end_line = 282;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell = session .execute(pending, delegate.clone(), None) \
     .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 288; end_line = 288;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = cell.initial_response().await.map_err(anyhow::Error::\
     msg)?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 297; end_line = 300;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = session .terminate(cell_id(\"1\").into()) .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 327; end_line = 330;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 127; end_line = 130;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 135; end_line = 153;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute( ExecuteRequest { tool_call_id: \
     format!(\"call-{index}\"), source: format!( \"const until = \
     Date.now() + 150; while (Date.now() < until) {{}} \\\n             \
             await new Promise(resolve => setTimeout(resolve, 150)); \
     \\\n                     notify('finished'); {suffix}\" ), \
     namespace_instructions: HashMap::new(), enabled_tools: Vec::new(), \
     yield_time_ms: Some( 5_000), max_output_tokens: Some( 1_000), }, \
     delegate.clone(), None, ) .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 160; end_line = 162;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = timeout(TEST_TIMEOUT, started.initial_response()) \
     .await? .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 196; end_line = 199;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 200; end_line = 214;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute( ExecuteRequest { tool_call_id: \
     \"call-1\".to_string(), source: \"await new Promise(() => \
     {});\".to_string(), namespace_instructions: HashMap::new(), \
     enabled_tools: Vec::new(), yield_time_ms: Some( 200), \
     max_output_tokens: Some( 1_000), }, \
     Arc::new(NoopCodeModeSessionDelegate), None, ) .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 216; end_line = 219;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial = started .initial_response() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 234; end_line = 244;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = session .wait( WaitRequest { cell_id: \
     cell_id.clone(), yield_time_ms: 50, max_output_tokens: None, }, \
     None, ) .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 264; end_line = 267;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let terminated = session .terminate(cell_id.clone().into()) .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 282; end_line = 292;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let missing = session .wait( WaitRequest { cell_id: \
     cell_id.clone(), yield_time_ms: 50, max_output_tokens: None, }, \
     None, ) .await .map_err(anyhow::Error::msg)?;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 113; end_line = 117;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let permit = self .slow_tool_started .acquire() .await \
     .map_err(|_| \"slow tool barrier closed\".to_string())?;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 134; end_line = 138;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let permit = self .fast_tool_release .acquire() .await \
     .map_err(|_| \"fast tool release closed\".to_string())?;" };
  { source = "code-mode-protocol/src/description.rs"; line = 247; end_line = 250;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let object = value.as_object().ok_or_else(|| { \"exec pragma must \
     be a JSON object with supported fields `yield_time_ms` and \
     `max_output_tokens`\" .to_string() })?;" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 201; end_line = 202;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let object = v8::Local::<v8::Object>::try_from(value) .map_err(|_| \
     \"generatedImage expects an image generation result \
     object\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 203; end_line = 204;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = v8::String::new(scope, \"output_hint\") .ok_or_else(|| \
     \"failed to allocate generatedImage helper keys\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 205; end_line = 207;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output_hint = object .get(scope, key.into()) .ok_or_else(|| \
     \"failed to read generatedImage output_hint\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 46; end_line = 47;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let key = v8::String::new(scope, name).ok_or_else(|| \
     format!(\"failed to allocate {name}\"))?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 75; end_line = 77;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let state = scope .get_slot::<super::RuntimeState>() \
     .ok_or_else(|| \"code-mode catalog is unavailable\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 105; end_line = 106;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = v8::String::new(&tc, helpers).ok_or_else(|| \
     format!(\"failed to allocate {label}\"))?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 107; end_line = 108;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let script = v8::Script::compile(&tc, source, None) .ok_or_else(|| \
     format!(\"failed to compile {label}\"))?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 142; end_line = 144;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let prototype = v8::Object::new(scope) .get_prototype(scope) \
     .ok_or_else(|| \"failed to get tool object \
     prototype\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 149; end_line = 150;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let name = v8::String::new(scope, &tool.global_name) \
     .ok_or_else(|| \"failed to allocate tool name\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 165; end_line = 166;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let name_key = v8::String::new(scope, \"name\") .ok_or_else(|| \
     \"failed to allocate ALL_TOOLS name key\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 167; end_line = 168;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let description_key = v8::String::new(scope, \"description\") \
     .ok_or_else(|| \"failed to allocate ALL_TOOLS description \
     key\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 170; end_line = 171;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let signature_key = v8::String::new(scope, \"signature\") \
     .ok_or_else(|| \"failed to allocate ALL_TOOLS signature \
     key\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 178; end_line = 179;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let name = v8::String::new(scope, &tool.global_name) \
     .ok_or_else(|| \"failed to allocate ALL_TOOLS \
     name\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 191; end_line = 192;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let text = v8::String::new(scope, text) .ok_or_else(|| \"failed to \
     allocate ALL_TOOLS description\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 193; end_line = 194;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shared = shared.ok_or_else(|| \"failed to allocate namespace \
     instructions\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 195; end_line = 196;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let combined = v8::String::concat(scope, text, shared) \
     .ok_or_else(|| \"failed to append namespace \
     instructions\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 217; end_line = 218;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let signature = v8::String::new(scope, signature) .ok_or_else(|| \
     \"failed to allocate ALL_TOOLS signature\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 239; end_line = 240;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let name = v8::String::new(scope, name).ok_or_else(|| \"failed to \
     allocate helper name\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 253; end_line = 254;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let data = v8::String::new(scope, &tool_index.to_string()) \
     .ok_or_else(|| \"failed to allocate tool callback \
     data\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 269; end_line = 270;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let key = v8::String::new(scope, name) .ok_or_else(|| \
     format!(\"failed to allocate global `{name}`\"))?;" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 283; end_line = 284;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let key = v8::String::new(scope, name) .ok_or_else(|| \
     format!(\"failed to allocate global `{name}`\"))?;" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 128; end_line = 130;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let isolate_handle = isolate_handle_rx .recv() .map_err(|_| \
     \"failed to initialize code mode runtime\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 14; end_line = 15;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = v8::String::new(&tc, source_text) .ok_or_else(|| \
     \"failed to allocate exec source\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 18; end_line = 22;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let module = v8::script_compiler::compile_module(&tc, &mut \
     source).ok_or_else(|| { tc.exception() .map(|exception| \
     value_to_error_text(&mut tc, exception)) .unwrap_or_else(|| \
     \"unknown code mode exception\".to_string()) })?;" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 42; end_line = 43;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let promise = v8::Local::<v8::Promise>::try_from(result) \
     .map_err(|_| \"failed to read exec promise\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 56; end_line = 58;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let state = scope .get_slot_mut::<RuntimeState>() .ok_or_else(|| \
     \"runtime state unavailable\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 71; end_line = 72;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let value = json_to_v8(&mut tc, &result.into_json()) \
     .ok_or_else(|| \"failed to serialize tool \
     response\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 79; end_line = 80;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let value = v8::String::new(&tc, &error_text) .ok_or_else(|| \
     \"failed to allocate tool error\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 127; end_line = 128;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let resource_name = v8::String::new(scope, resource_name_) \
     .ok_or_else(|| \"failed to allocate script origin\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 129; end_line = 130;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source_map_url = v8::String::new(scope, resource_name_) \
     .ok_or_else(|| \"failed to allocate source map \
     url\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 23; end_line = 24;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let callback = v8::Local::<v8::Function>::try_from(callback) \
     .map_err(|_| \"setTimeout expects a function \
     callback\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 33; end_line = 35;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = scope .get_slot_mut::<RuntimeState>() .ok_or_else(|| \
     \"runtime state unavailable\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 81; end_line = 83;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let state = scope .get_slot_mut::<RuntimeState>() .ok_or_else(|| \
     \"runtime state unavailable\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 45; end_line = 47;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let block = v8_value_to_json(scope, value)? \
     .filter(JsonValue::is_object) .ok_or_else(|| \
     CONTENT_HELPER_EXPECTS_MESSAGE.to_string())?;" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 77; end_line = 78;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let object = v8::Local::<v8::Object>::try_from(value) .map_err(|_| \
     IMAGE_HELPER_EXPECTS_MESSAGE.to_string())?;" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 134; end_line = 135;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let image_url_key = v8::String::new(scope, \"image_url\") \
     .ok_or_else(|| \"failed to allocate image helper \
     keys\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 145; end_line = 146;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let detail_key = v8::String::new(scope, \"detail\") .ok_or_else(|| \
     \"failed to allocate image helper keys\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 209; end_line = 210;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let object = v8::Local::<v8::Object>::try_from(value) .map_err(|_| \
     AUDIO_HELPER_EXPECTS_MESSAGE.to_string())?;" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 258; end_line = 259;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let audio_url_key = v8::String::new(scope, \"audio_url\") \
     .ok_or_else(|| \"failed to allocate audio helper \
     keys\".to_string())?;" };
  { source = "code-mode-runtime/src/service.rs"; line = 185; end_line = 194;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = self .runtime .execute( \
     self.runtime_request(request, catalog_revision)?, \
     runtime::ObserveMode::YieldAfter(self.resolve_yield_timeout(yield_\
     time_ms)) .with_yield_signal(preempt.unwrap_or_default()), \
     Arc::new(ProtocolDelegate { delegate }), ) .await .map_err(|error| \
     error.to_string())?;" };
  { source = "code-mode-runtime/src/service.rs"; line = 222; end_line = 230;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = self .runtime .execute( \
     self.runtime_request(request, None)?, \
     runtime::ObserveMode::PendingFrontier, Arc::new(ProtocolDelegate { \
     delegate }), ) .await .map_err(|error| error.to_string())?;" };
  { source = "code-mode-runtime/src/service.rs"; line = 232; end_line = 235;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = started .initial_event() .await .map_err(|error| \
     error.to_string())?;" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 115; end_line = 122;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let handle = self .inner .cells .lock() .await .get(cell_id) \
     .cloned() .ok_or_else(|| Error::MissingCell(cell_id.clone()))?;" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 129; end_line = 136;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let handle = self .inner .cells .lock() .await .get(cell_id) \
     .cloned() .ok_or_else(|| Error::MissingCell(cell_id.clone()))?;" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 186; end_line = 194;
    pattern_kind = "tuple"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (handle, initial_event, task) = CellActor::prepare( request, \
     stored_values, host, initial_observation, cell_state, \
     self.inner.task_failure_handler.clone(), ) \
     .map_err(Error::Runtime)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 57; end_line = 58;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let key = v8::String::new(scope, name) .ok_or_else(|| \
     io::Error::other(\"V8 allocation failed\"))?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 124; end_line = 124;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "block-head"; terminator = "semicolon";
    text = "let source = v8::String::new(&tc, \
     source).ok_or(ErrorCode::QuotaExceeded)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 125; end_line = 125;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let name = v8::String::new(&tc, \
     \"plugin.mjs\").ok_or(ErrorCode::QuotaExceeded)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 140; end_line = 141;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let module = v8::script_compiler::compile_module(&tc, &mut source) \
     .ok_or(ErrorCode::InvalidProgram)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 144; end_line = 145;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "block-head"; terminator = "semicolon";
    text = "let text = v8::String::new(&tc, \"module imports are \
     unavailable\") .ok_or(ErrorCode::QuotaExceeded)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 154; end_line = 154;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = module.evaluate(&tc).ok_or(ErrorCode::ExecutionFa\
     iled)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 155; end_line = 156;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = v8::Local::<v8::Promise>::try_from(evaluation) \
     .map_err(|_| ErrorCode::InvalidProgram)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 161; end_line = 162;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let namespace = v8::Local::<v8::Object>::try_from(module.get_modul\
     e_namespace()) .map_err(|_| ErrorCode::InvalidProgram)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 195; end_line = 195;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = v8::String::new(&tc, \
     export).ok_or(ErrorCode::QuotaExceeded)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 196; end_line = 198;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let function = namespace .get(&tc, key.into()) \
     .ok_or(ErrorCode::InvalidProgram)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 199; end_line = 200;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let function = v8::Local::<v8::Function>::try_from(function) \
     .map_err(|_| ErrorCode::InvalidProgram)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 202; end_line = 204;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = function .call(&tc, receiver, &[]) \
     .ok_or(ErrorCode::ExecutionFailed)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 209; end_line = 210;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let promise = v8::Local::<v8::Promise>::try_from(result) \
     .map_err(|_| ErrorCode::InvalidResult)?;" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 266; end_line = 266;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let value = v8::Local::<v8::String>::try_from(result).map_err(|_| \
     ErrorCode::InvalidResult)?;" };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 53; end_line = 55;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "block-head"; terminator = "semicolon";
    text = "let state = scope .get_slot_mut::<Failures>() \
     .ok_or(ErrorCode::ExecutionFailed)?;" };
  { source = "code-mode-runtime/src/ui/transport.rs"; line = 109; end_line = 111;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let permit = Arc::clone(&self.instance.output_slots) \
     .try_acquire_owned() .map_err(|_| io::Error::other(\"plugin \
     instance output full\"))?;" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 99; end_line = 100;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let permit = block_on(Arc::clone(&rejected_slot).acquire_owned()) \
     .map_err(io::Error::other)?;" };
  { source = "code-mode/src/grpc_session/completion.rs"; line = 27; end_line = 28;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output_json = serde_json::to_vec(&value) .map_err(|error| \
     format!(\"failed to encode code-mode tool result: {error}\"))?;" };
  { source = "code-mode/src/grpc_session/conversion.rs"; line = 101; end_line = 103;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let name = call .tool_name .ok_or_else(|| \"code-mode tool \
     invocation omitted its tool name\".to_string())?;" };
  { source = "code-mode/src/grpc_session/conversion.rs"; line = 114; end_line = 118;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let input = call .input_json .map(|input| \
     serde_json::from_slice(&input)) .transpose() .map_err(|error| \
     format!(\"code-mode tool invocation contains invalid JSON: \
     {error}\"))?;" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 198; end_line = 263;
    pattern_kind = "tuple"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (lease, first, route) = deadline::enforce(operation, \
     Duration::ZERO, async { let mut retries = 0; loop { let mut \
     request = tonic::Request::new(grpc::OpenSessionRequest { \
     heartbeat_interval_s: options.heartbeat_interval_s, \
     max_pending_delegate_calls: Some( \
     codex_code_mode_protocol::host::MAX_PENDING_DELEGATE_CALLS as u32, \
     ), cell_execution_limits, output_truncation: match requested_mode \
     { CodeModeOutputTruncation::Client => None, \
     CodeModeOutputTruncation::Server => { \
     Some(grpc::OutputTruncation::Server.into()) } }, }); \
     request.extensions_mut().insert(GrpcCallKind::Admission); \
     inject_span_traceparent(&mut request, &open_session_span); let \
     result = async { let response = \
     client.as_ref().clone().open_session(request).await?; let route = \
     response.metadata().get(ROUTE_HEADER).cloned(); if route .as_ref() \
     .is_some_and(|value| value.as_bytes().len() > 256) { return \
     Err(tonic::Status::invalid_argument( \"session routing token is \
     too long\", )); } let mut lease = response.into_inner(); let first \
     = lease.message().await?.ok_or_else(|| { \
     tonic::Status::unavailable(\"session lease ended before opening\") \
     })?; Ok::<_, tonic::Status>((lease, first, route)) } .await; let \
     Err(error) = &result else { return result }; if retries == 4 || \
     !matches!( error.code(), tonic::Code::Unavailable | \
     tonic::Code::ResourceExhausted ) { return result; } \
     tracing::warn!(%error, retry = retries + 1, \"retrying code-mode \
     session admission\"); if retries > 0 { let delay_ms = 50_u64 << \
     (retries - 1); let jitter = rand::rng().random_range(0.9..1.1); \
     let delay = Duration::from_millis((delay_ms as f64 * jitter) as \
     u64); tokio::time::sleep(delay).await; } retries += 1; } }) \
     .instrument(open_session_span.clone()) .await .map_err(|error| \
     match error { RequestError::Failed(status) => \
     GrpcSessionOpenError::AdmissionStatus { code: status.code(), \
     message: deadline::failure(operation, status), }, \
     RequestError::TimedOut(reason) => \
     GrpcSessionOpenError::AdmissionTimeout(reason), })?;" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 228; end_line = 230;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = lease.message().await?.ok_or_else(|| { \
     tonic::Status::unavailable(\"session lease ended before opening\") \
     })?;" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 268; end_line = 270;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let host_mode = grpc::OutputTruncation::try_from(opened.output_tru\
     ncation.unwrap_or_default()) .map_err(|_| \"gRPC code-mode host \
     returned an unknown output truncation mode\")?;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 146; end_line = 148;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = started_rx .await .map_err(|_| \"gRPC code-mode \
     execution driver ended unexpectedly\".to_string())??;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 181; end_line = 190;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = deadline::session_request( &self, \"execution starting \
     event\", Duration::ZERO, stream.message(), ) .await? \
     .ok_or_else(|| { \"gRPC code-mode execution ended before its \
     starting event\".to_string() })?;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 240; end_line = 242;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let response = response_rx .await .map_err(|_| \"exec runtime \
     ended unexpectedly\".to_string())??;" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 127; end_line = 130;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let binding = self .inner .binding() .ok_or_else(|| \
     SHUTDOWN_ERROR.to_string())?;" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 155; end_line = 158;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let binding = self .get_or_open_binding() .await .map_err(|error| \
     error.to_string())?;" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 153; end_line = 156;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let name = definition .tool_name .as_ref() .ok_or_else(|| \
     \"code-mode enabled tool omitted its tool name\".to_string())?;" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 189; end_line = 192;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let execution = self .executions .get_mut(execution_id) \
     .ok_or_else(|| format!(\"unknown code-mode execution \
     {execution_id}\"))?;" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 206; end_line = 209;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let execution = self .executions .get_mut(execution_id) \
     .ok_or_else(|| format!(\"unknown code-mode execution \
     {execution_id}\"))?;" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 224; end_line = 225;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation_id = Uuid::parse_str(&call.invocation_id) \
     .map_err(|_| \"code-mode tool invocation ID must be a \
     UUID\".to_string())?;" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 338; end_line = 339;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let parsed = Uuid::parse_str(invocation_id) .map_err(|_| \
     \"code-mode tool invocation ID must be a UUID\".to_string())?;" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 46; end_line = 46;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let transport = channel.map_err(|error| \
     Status::from_error(Box::new(error)));" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 90; end_line = 90;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transport = channel.map_err(|error| \
     Status::from_error(Box::new(error)));" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 93; end_line = 94;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let target = reqwest::Url::parse(endpoint) .map_err(|error| \
     format!(\"invalid gRPC code-mode host URL: {error}\"))?;" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 127; end_line = 128;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = reqwest::Request::try_from(request) .map_err(|error| \
     Status::invalid_argument(error.to_string()))?;" };
  { source = "exec-server-protocol/src/rpc.rs"; line = 71; end_line = 73;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let object = value .as_object() .ok_or_else(|| \
     de::Error::custom(\"expected a JSON-RPC object\"))?;" };
  { source = "exec-server-protocol/src/rpc.rs"; line = 196; end_line = 196;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let number = encoded.parse::<Number>().map_err(de::Error::custom)?\
     ;" };
  { source = "exec-server-protocol/src/rpc.rs"; line = 205; end_line = 209;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let value = (&mut deserializer) \
     .deserialize_any(BoundedValueVisitor { remaining: &mut \
     *self.remaining, }) .map_err(de::Error::custom)?;" };
  { source = "execpolicy/src/amend.rs"; line = 73; end_line = 77;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let tokens = prefix .iter() .map(serde_json::to_string) \
     .collect::<Result<Vec<_>, _>>() .map_err(|source| \
     AmendError::SerializePrefix { source })?;" };
  { source = "execpolicy/src/amend.rs"; line = 92; end_line = 93;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let host = normalize_network_rule_host(host) .map_err(|err| \
     AmendError::InvalidNetworkRule(err.to_string()))?;" };
  { source = "execpolicy/src/amend.rs"; line = 102; end_line = 103;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let host = serde_json::to_string(&host) .map_err(|source| \
     AmendError::SerializeNetworkRule { source })?;" };
  { source = "execpolicy/src/amend.rs"; line = 104; end_line = 105;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let protocol = serde_json::to_string(protocol.as_policy_string()) \
     .map_err(|source| AmendError::SerializeNetworkRule { source })?;" };
  { source = "execpolicy/src/amend.rs"; line = 106; end_line = 116;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decision = serde_json::to_string(match decision { \
     Decision::Allow => \"allow\", Decision::Prompt => \"prompt\", \
     Decision::PromptUser => { return \
     Err(AmendError::InvalidNetworkRule( \"prompt-user is only \
     supported in managed command rules\".to_string(), )); } \
     Decision::Forbidden => \"deny\", }) .map_err(|source| \
     AmendError::SerializeNetworkRule { source })?;" };
  { source = "execpolicy/src/amend.rs"; line = 124; end_line = 125;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let justification = serde_json::to_string(justification) \
     .map_err(|source| AmendError::SerializeNetworkRule { source })?;" };
  { source = "execpolicy/src/amend.rs"; line = 133; end_line = 137;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = policy_path .parent() .ok_or_else(|| \
     AmendError::MissingParent { path: policy_path.to_path_buf(), })?;" };
  { source = "execpolicy/src/amend.rs"; line = 153; end_line = 161;
    pattern_kind = "mut-ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let mut file = OpenOptions::new() .create(true) .read(true) \
     .append(true) .open(policy_path) .map_err(|source| \
     AmendError::OpenPolicyFile { path: policy_path.to_path_buf(), \
     source, })?;" };
  { source = "execpolicy/src/parser.rs"; line = 63; end_line = 68;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ast = AstModule::parse( policy_identifier, \
     policy_file_contents.to_string(), &dialect, ) \
     .map_err(crate::Error::Starlark)?;" };
  { source = "execpolicy/src/parser.rs"; line = 283; end_line = 285;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let tokens = shlex::split(raw).ok_or_else(|| { \
     Error::InvalidExample(\"example string has invalid shell \
     syntax\".to_string()) })?;" };
  { source = "execpolicy/src/parser.rs"; line = 371; end_line = 373;
    pattern_kind = "tuple"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first_token, remaining_tokens) = pattern_tokens \
     .split_first() .ok_or_else(|| Error::InvalidPattern(\"pattern \
     cannot be empty\".to_string()))?;" };
  { source = "execpolicy/src/parser.rs"; line = 434; end_line = 439;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let raw = value.unpack_str().ok_or_else(|| { \
     Error::InvalidRule(format!( \"host_executable paths must be \
     strings (got {})\", value.get_type() )) })?;" };
  { source = "ext/goal/src/api.rs"; line = 198; end_line = 204;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let existing_goal = state_db .thread_goals() \
     .get_thread_goal(thread_id) .await .map_err(|err| { \
     GoalServiceError::Internal(format!(\"failed to read thread goal: \
     {err}\")) })?;" };
  { source = "ext/goal/src/api.rs"; line = 252; end_line = 256;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let existing_goal = existing_goal.ok_or_else(|| { \
     GoalServiceError::InvalidRequest(format!( \"cannot update goal for \
     thread {thread_id}: no goal exists\" )) })?;" };
  { source = "ext/goal/src/api.rs"; line = 324; end_line = 330;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cleared_goal = state_db .thread_goals() \
     .delete_thread_goal(thread_id) .await .map_err(|err| { \
     GoalServiceError::Internal(format!(\"failed to clear thread goal: \
     {err}\")) })?;" };
  { source = "ext/goal/src/runtime.rs"; line = 424; end_line = 430;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let goal = self .inner .state_dbs .thread_goals() \
     .get_thread_goal(self.thread_id()) .await .map_err(|err| \
     err.to_string())?;" };
  { source = "ext/goal/src/runtime.rs"; line = 570; end_line = 582;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = self .inner .state_dbs .thread_goals() \
     .account_thread_goal_usage( self.thread_id(), \
     snapshot.time_delta_seconds, snapshot.token_delta, mode, \
     Some(snapshot.expected_goal_id.as_str()), ) .await .map_err(|err| \
     err.to_string())?;" };
  { source = "ext/goal/src/runtime.rs"; line = 632; end_line = 644;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = self .inner .state_dbs .thread_goals() \
     .account_thread_goal_usage( self.thread_id(), \
     snapshot.time_delta_seconds, snapshot.token_delta, mode, \
     Some(snapshot.expected_goal_id.as_str()), ) .await .map_err(|err| \
     err.to_string())?;" };
  { source = "ext/goal/src/runtime.rs"; line = 683; end_line = 689;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let goal = self .inner .state_dbs .thread_goals() \
     .get_thread_goal(self.thread_id()) .await .map_err(|err| \
     err.to_string())?;" };
  { source = "ext/goal/src/tool.rs"; line = 201; end_line = 209;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = self .state_db .thread_goals() \
     .get_thread_goal(self.thread_id) .await .map(|goal| \
     goal.map(protocol_goal_from_state)) .map_err(|err| { \
     FunctionCallError::RespondToModel(format!(\"failed to read goal: \
     {err}\")) })?;" };
  { source = "ext/goal/src/tool.rs"; line = 230; end_line = 246;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = self .state_db .thread_goals() .insert_thread_goal( \
     self.thread_id, request.objective.as_str(), \
     codex_state::ThreadGoalStatus::Active, request.token_budget, ) \
     .await .map_err(|err| \
     FunctionCallError::RespondToModel(format!(\"failed to create goal: \
     {err}\")))? .ok_or_else(|| { FunctionCallError::RespondToModel( \
     \"cannot create a new goal because this thread has an unfinished \
     goal; complete the existing goal first\" .to_string(), ) })?;" };
  { source = "ext/goal/src/tool.rs"; line = 303; end_line = 323;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = self .state_db .thread_goals() .update_thread_goal( \
     self.thread_id, codex_state::GoalUpdate { objective: None, status: \
     Some(state_status_from_protocol(args.status)), token_budget: None, \
     expected_goal_id: None, }, ) .await .map_err(|err| { \
     FunctionCallError::RespondToModel(format!(\"failed to update goal: \
     {err}\")) })? .ok_or_else(|| { FunctionCallError::RespondToModel( \
     \"cannot update goal because this thread has no \
     goal\".to_string(), ) })?;" };
  { source = "ext/goal/src/tool.rs"; line = 378; end_line = 391;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = self .state_db .thread_goals() \
     .account_thread_goal_usage( self.thread_id, \
     snapshot.time_delta_seconds, snapshot.token_delta, mode, \
     Some(snapshot.expected_goal_id.as_str()), ) .await .map_err(|err| \
     { FunctionCallError::RespondToModel(format!(\"failed to account \
     goal progress: {err}\")) })?;" };
  { source = "ext/goal/src/tool.rs"; line = 425; end_line = 434;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let goal = self .state_db .thread_goals() \
     .get_thread_goal(self.thread_id) .await .map_err(|err| { \
     FunctionCallError::RespondToModel(format!( \"failed to read goal \
     metrics status: {err}\" )) })?;" };
  { source = "ext/goal/src/tool.rs"; line = 475; end_line = 476;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let value = serde_json::to_value(GoalToolResponse::new(goal, \
     completion_budget_report)) .map_err(|err| \
     FunctionCallError::Fatal(err.to_string()))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 91; end_line = 94;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = runtime .get_thread(thread_id) .await? \
     .ok_or_else(|| anyhow::anyhow!(\"seeded thread metadata should \
     exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 325; end_line = 329;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 367; end_line = 371;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 430; end_line = 434;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 502; end_line = 506;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 543; end_line = 547;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 619; end_line = 623;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"replacement goal should \
     exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 676; end_line = 680;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 753; end_line = 757;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 795; end_line = 799;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 835; end_line = 839;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 866; end_line = 870;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 919; end_line = 923;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 988; end_line = 992;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1042; end_line = 1046;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1079; end_line = 1083;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1165; end_line = 1169;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1279; end_line = 1283;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1381; end_line = 1385;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1460; end_line = 1464;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = runtime .thread_goals() .get_thread_goal(thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1513; end_line = 1516;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let get = api .get_thread_goal(runtime.as_ref(), thread_id) \
     .await? .ok_or_else(|| anyhow::anyhow!(\"goal should exist\"))?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1517; end_line = 1520;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = runtime .get_thread(thread_id) .await? \
     .ok_or_else(|| anyhow::anyhow!(\"seeded thread metadata should \
     exist\"))?;" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 748; end_line = 753;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = watcher .inner .as_ref() .ok_or(\"missing watcher \
     backend\")? .lock() .map_err(|_| \"poisoned watcher lock\")?;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 40; end_line = 42;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tree = parser .parse(&parse_source, None) .ok_or_else(|| \
     \"tree-sitter returned no tree\".to_string())?;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 62; end_line = 64;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let text = node .utf8_text(script.as_bytes()) .map_err(|_| \
     \"command source is not UTF-8\".to_string())?;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 377; end_line = 379;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let escaped = *chars .get(index + 1) .ok_or_else(|| \"trailing \
     PowerShell escape\".to_string())?;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 419; end_line = 421;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let escaped = *chars .get(index + 1) .ok_or_else(|| \"trailing \
     PowerShell escape\".to_string())?;" };
  { source = "tools/src/catalog_tool_message.rs"; line = 24; end_line = 28;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "block-head"; terminator = "semicolon";
    text = "let property = parameters .properties .as_mut() \
     .and_then(|properties| properties.get_mut(name)) .ok_or(\"schema \
     omits an encrypted parameter\")?;" };
]
