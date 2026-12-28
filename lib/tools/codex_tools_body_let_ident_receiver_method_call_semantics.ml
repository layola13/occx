(*
   Completeness deepening round 68 (2026-12-26, tools line): body-level
   plain-identifier-receiver argument-carrying method-call let
   bindings [let x = recv.method(<args>);] with at least one
   argument (174 of 496 occurrences; see
   codex_body_let_ident_receiver_method_call_semantics for the
   census definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies remaining crates 174 (git-utils 33, code-mode-runtime 31, file-watcher 25, execpolicy 24, code-mode-host 15, shell-command 13, file-search 12, apply-patch 11, code-mode 4, code-mode-protocol 3, ext/goal 3)
   occurrences semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments
   dropped where collapsing would let them swallow code), in
   source order.  ococ overlap: OCaml method calls go through
   objects ([recv#method arg]) or module functions; there is no
   Rust dot-method receiver surface to reuse; registered only,
   no replacement.
*)

open Codex_body_let_ident_receiver_method_call_semantics

let bodied_occurrences = 174

let all_occurrences : ident_receiver_method_call_let list = [
  { source = "apply-patch/src/invocation.rs"; line = 422; end_line = 422;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut matches = cursor.matches(&APPLY_PATCH_QUERY, \
      tree.root_node(), src.as_bytes());"; };
  { source = "apply-patch/src/invocation.rs"; line = 911; end_line = 911;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source_path = worktree_dir.join(source_name);"; };
  { source = "apply-patch/src/lib.rs"; line = 1081; end_line = 1081;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let src = source_dir.join(\"src.txt\");"; };
  { source = "apply-patch/src/lib.rs"; line = 1082; end_line = 1082;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dest = dest_dir.join(\"dst.txt\");"; };
  { source = "apply-patch/src/parser.rs"; line = 196; end_line = 196;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = patch_lines.join(\"\\n\");"; };
  { source = "apply-patch/tests/suite/no_follow.rs"; line = 27; end_line = 27;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let work = root.join(\"work\");"; };
  { source = "apply-patch/tests/suite/no_follow.rs"; line = 28; end_line = 28;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outside = root.join(\"outside\");"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 36; end_line = 36;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let input_dir = dir.join(\"input\");"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 42; end_line = 42;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let patch_path = dir.join(\"patch.txt\");"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 56; end_line = 56;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_dir = dir.join(\"expected\");"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 116; end_line = 116;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dest_path = dst.join(entry.file_name());"; };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 276; end_line = 276;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let response = \
      response.with_code_mode_host_duration(code_mode_host_duration);"; };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 346; end_line = 346;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = \
      outcome.with_code_mode_host_duration(received_at.elapsed());"; };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 397; end_line = 397;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = \
      outcome.with_code_mode_host_duration(received_at.elapsed());"; };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 263; end_line = 267;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let termination = \
      host.terminate(Request::new(proto::TerminateRequest { session_id, \
      cell_id, max_output_tokens: None, }));"; };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 466; end_line = 473;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dispatch = session.dispatch_tool( invocation(&cell_id, \
      \"echo\"), \"execution-retry\".to_string(), invocation_id, None, \
      response, &cancellation, );"; };
  { source = "code-mode-host/tests/grpc.rs"; line = 185; end_line = 185;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut wait = session.wait(request, None);"; };
  { source = "code-mode-host/tests/grpc.rs"; line = 435; end_line = 442;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut wait = session.wait( WaitRequest { cell_id: \
      cell_id.clone(), yield_time_ms: 60_000, max_output_tokens: None, \
      }, Some(wait_signal.clone()), );"; };
  { source = "code-mode-host/tests/grpc.rs"; line = 1452; end_line = 1452;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = session.execute(rejected.clone(), delegate.clone(), \
      None);"; };
  { source = "code-mode-host/tests/grpc.rs"; line = 1453; end_line = 1453;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let concurrent = session.execute(rejected.clone(), \
      delegate.clone(), None);"; };
  { source = "code-mode-host/tests/grpc.rs"; line = 1454; end_line = 1454;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let queued = session.execute(rejected, delegate.clone(), None);"; };
  { source = "code-mode-host/tests/grpc.rs"; line = 1455; end_line = 1462;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let queued_wait = session.wait( WaitRequest { cell_id: \
      old_cell_id.clone(), yield_time_ms: 1, max_output_tokens: None, }, \
      None, );"; };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 303; end_line = 303;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let opens_before = opens.load(Ordering::SeqCst);"; };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 304; end_line = 304;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failures_before = rejected_executions.load(Ordering::SeqCst);"; };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 208; end_line = 208;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shutdown_started = \
      shutdown_marker.with_extension(\"started\");"; };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 202; end_line = 202;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests_before_rejection = \
      request_count.load(Ordering::SeqCst);"; };
  { source = "code-mode-protocol/src/description.rs"; line = 220; end_line = 220;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut lines = input.splitn(2, '\\n');"; };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 55; end_line = 55;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rendered = renderer.render(schema);"; };
  { source = "code-mode-protocol/src/shared_catalog.rs"; line = 52; end_line = 52;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let hash = HASHER.hash_one(name(&tool));"; };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 60; end_line = 60;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let omitted = \
      tail.ceil_char_boundary(bytes_to_evict.min(tail.len()));"; };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 72; end_line = 72;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let end = \
      suffix.floor_char_boundary(suffix.len().min(TEXT_BLOCK_BYTES));"; };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 282; end_line = 282;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let split = text.floor_char_boundary(remaining);"; };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 339; end_line = 339;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remaining = old_bytes.saturating_sub(excess);"; };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 348; end_line = 349;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let removed = front.ceil_char_boundary((text.bytes - \
      remaining).min(front.len()));"; };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 384; end_line = 384;
    pattern_kind = "tuple";
    context = "block-head"; terminator = "semicolon";
    text = "let (prior, rest) = slots.split_at_mut(i);"; };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 446; end_line = 446;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let head_end = \
      error.ceil_char_boundary(error.len().min(MAX_OUTPUT_BYTES - \
      LABEL.len()));"; };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 447; end_line = 448;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tail_start = \
      error.floor_char_boundary(error.len().saturating_sub(MAX_OUTPUT_BYTES).max(head_end));"; };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 119; end_line = 119;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let head = original.floor_char_boundary(half);"; };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 120; end_line = 120;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tail = original.ceil_char_boundary(original.len() - \
      (MAX_OUTPUT_BYTES - head - 10_001));"; };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 60; end_line = 60;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let promise = resolver.get_promise(scope);"; };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 229; end_line = 229;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let value = args.get(1);"; };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 21; end_line = 23;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let result = \
      tx.blocking_send(RuntimeEvent::ContentItem(OutputItem::InputText { \
      text: producer_text, }));"; };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 321; end_line = 321;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error_text = error_text.filter(|_| !state.is_some_and(|state| \
      state.exit_requested));"; };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 115; end_line = 115;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let result = promise.result(scope);"; };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 153; end_line = 153;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let specifier = specifier.to_rust_string_lossy(scope);"; };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 164; end_line = 164;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let specifier = specifier.to_rust_string_lossy(scope);"; };
  { source = "code-mode-runtime/src/runtime/module_loader_tests.rs"; line = 42; end_line = 42;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let promise = resolver.get_promise(scope);"; };
  { source = "code-mode-runtime/src/runtime/module_loader_tests.rs"; line = 61; end_line = 61;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = promise.result(scope);"; };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 19; end_line = 19;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let callback = args.get(0);"; };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 58; end_line = 58;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = BASE64_STANDARD.encode(pcm16_wav(sample_rate, \
      frames));"; };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 191; end_line = 191;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let payload = BASE64_STANDARD.encode(wav);"; };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 110; end_line = 117;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let commit = host.commit_completion( HashMap::from([( \
      \"candidate\".to_string(), \
      Arc::new(JsonValue::String(\"lost\".to_string())), )]), || \
      panic!(\"terminated cell must not construct completion output\"), \
      Arc::clone(&cell_state), );"; };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 210; end_line = 214;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let execution = runtime.execute( execute_request(\"while (true) \
      {}\"), ObserveMode::YieldAfter(Duration::from_millis( 1)), \
      Arc::new(RecordingDelegate), );"; };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 35; end_line = 35;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let global = context.global(scope);"; };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 232; end_line = 232;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let value = promise.result(&tc);"; };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 73; end_line = 73;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let reason = promise.result(scope);"; };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 80; end_line = 80;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let text = message.get(scope);"; };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 81; end_line = 81;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let full_len = text.utf8_length(scope);"; };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 83; end_line = 83;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let len = text.write_utf8_v2(scope, &mut bytes, \
      v8::WriteFlags::kReplaceInvalidUtf8, None);"; };
  { source = "code-mode-runtime/src/ui/watchdog_tests.rs"; line = 20; end_line = 29;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let disarming = scope.spawn(move || { watchdog.disarm_with(|lock| \
      { assert!(matches!( lock.try_lock(), \
      Err(std::sync::TryLockError::WouldBlock) )); \
      attempt_tx.send(()).unwrap(); lock.lock().unwrap() }) });"; };
  { source = "code-mode/src/grpc_session/callbacks_tests.rs"; line = 107; end_line = 111;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completion = session.complete_tool_call( \
      \"queued\".to_string(), cancellation.clone(), \
      Ok(CodeModeToolResult::from(serde_json::Value::Null)), );"; };
  { source = "code-mode/src/grpc_session/deadline.rs"; line = 111; end_line = 111;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let boundary = message.floor_char_boundary(MAX_ERROR_BYTES - \
      \"...\".len());"; };
  { source = "code-mode/src/grpc_session/deadline.rs"; line = 123; end_line = 123;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let timeout = runtime_timeout.saturating_add(TRANSPORT_TIMEOUT);"; };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 318; end_line = 322;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut request = inner.request(grpc::SubscribeToToolCallsRequest \
      { heartbeat_interval_s: options.heartbeat_interval_s, session_id: \
      inner.id.clone(), tool_names: Vec::new(), });"; };
  { source = "execpolicy/src/execpolicycheck.rs"; line = 45; end_line = 51;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let matched_rules = policy.matches_for_command_with_options( \
      &self.command, None, &MatchOptions { resolve_host_executables: \
      self.resolve_host_executables, }, );"; };
  { source = "execpolicy/src/sandbox_migration.rs"; line = 21; end_line = 21;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let marker_path = codex_home.join(MIGRATION_MARKER_FILENAME);"; };
  { source = "execpolicy/tests/basic.rs"; line = 154; end_line = 154;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = policy.check(&cmd, &allow_all);"; };
  { source = "execpolicy/tests/basic.rs"; line = 183; end_line = 186;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = policy.check( &tokens(&[\"rm\", \"-rf\", \
      \"/some/important/folder\"]), &allow_all, );"; };
  { source = "execpolicy/tests/basic.rs"; line = 215; end_line = 215;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = policy.check(&tokens(&[\"ls\", \"-l\"]), \
      &prompt_all);"; };
  { source = "execpolicy/tests/basic.rs"; line = 269; end_line = 269;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = policy.check(&tokens(&[\"ls\", \"-l\", \
      \"/some/important/folder\"]), &allow_all);"; };
  { source = "execpolicy/tests/basic.rs"; line = 288; end_line = 288;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = policy.add_prefix_rule(&[], Decision::Allow);"; };
  { source = "execpolicy/tests/basic.rs"; line = 341; end_line = 341;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status_eval = policy.check(&tokens(&[\"git\", \"status\"]), \
      &allow_all);"; };
  { source = "execpolicy/tests/basic.rs"; line = 355; end_line = 355;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let commit_eval = policy.check(&tokens(&[\"git\", \"commit\", \
      \"-m\", \"hi\"]), &allow_all);"; };
  { source = "execpolicy/tests/basic.rs"; line = 422; end_line = 422;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bash_eval = policy.check(&tokens(&[\"bash\", \"-c\", \"echo\", \
      \"hi\"]), &allow_all);"; };
  { source = "execpolicy/tests/basic.rs"; line = 436; end_line = 436;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sh_eval = policy.check(&tokens(&[\"sh\", \"-l\", \"echo\", \
      \"hi\"]), &allow_all);"; };
  { source = "execpolicy/tests/basic.rs"; line = 484; end_line = 484;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let npm_i = policy.check(&tokens(&[\"npm\", \"i\", \
      \"--legacy-peer-deps\"]), &allow_all);"; };
  { source = "execpolicy/tests/basic.rs"; line = 498; end_line = 501;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let npm_install = policy.check( &tokens(&[\"npm\", \"install\", \
      \"--no-save\", \"leftpad\"]), &allow_all, );"; };
  { source = "execpolicy/tests/basic.rs"; line = 532; end_line = 532;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let match_eval = policy.check(&tokens(&[\"git\", \"status\"]), \
      &allow_all);"; };
  { source = "execpolicy/tests/basic.rs"; line = 546; end_line = 549;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let no_match_eval = policy.check( &tokens(&[\"git\", \"--config\", \
      \"color.status=always\", \"status\"]), &allow_all, );"; };
  { source = "execpolicy/tests/basic.rs"; line = 579; end_line = 579;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let commit = policy.check(&tokens(&[\"git\", \"commit\", \"-m\", \
      \"hi\"]), &allow_all);"; };
  { source = "execpolicy/tests/basic.rs"; line = 624; end_line = 624;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = policy.check_multiple(&commands, &allow_all);"; };
  { source = "execpolicy/tests/basic.rs"; line = 659; end_line = 659;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = policy.check(&command, &prompt_all);"; };
  { source = "execpolicy/tests/basic.rs"; line = 791; end_line = 797;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = policy.check_with_options( &[git_path.clone(), \
      \"status\".to_string()], &allow_all, &MatchOptions { \
      resolve_host_executables: true, }, );"; };
  { source = "execpolicy/tests/basic.rs"; line = 846; end_line = 846;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let managed = managed.merge_overlay(&parser.build());"; };
  { source = "execpolicy/tests/basic.rs"; line = 937; end_line = 943;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = policy.check_with_options( &[git_path.clone(), \
      \"status\".to_string()], &allow_all, &MatchOptions { \
      resolve_host_executables: true, }, );"; };
  { source = "execpolicy/tests/basic.rs"; line = 972; end_line = 978;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = policy.check_with_options( &[other_git.clone(), \
      \"status\".to_string()], &allow_all, &MatchOptions { \
      resolve_host_executables: true, }, );"; };
  { source = "execpolicy/tests/basic.rs"; line = 1002; end_line = 1008;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = policy.check_with_options( &[git_path.clone(), \
      \"status\".to_string()], &allow_all, &MatchOptions { \
      resolve_host_executables: true, }, );"; };
  { source = "execpolicy/tests/basic.rs"; line = 1039; end_line = 1045;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let evaluation = policy.check_with_options( &[git_path.clone(), \
      \"status\".to_string()], &allow_all, &MatchOptions { \
      resolve_host_executables: true, }, );"; };
  { source = "ext/goal/src/accounting.rs"; line = 412; end_line = 413;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let descendant_token_delta = current_descendant_token_usage \
      .saturating_sub(inner.last_accounted_descendant_token_usage);"; };
  { source = "ext/goal/src/accounting.rs"; line = 440; end_line = 441;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token_delta = current_descendant_token_usage \
      .saturating_sub(inner.last_accounted_descendant_token_usage);"; };
  { source = "ext/goal/tests/accounting.rs"; line = 51; end_line = 57;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recorded = state.record_token_usage( \"turn-1\", &token_usage( \
      20, 5, 8, 2, 30, ), );"; };
  { source = "file-search/src/lib.rs"; line = 565; end_line = 565;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let append = query.starts_with(&last_query);"; };
  { source = "file-search/src/lib.rs"; line = 598; end_line = 598;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let status = nucleo.tick(TICK_TIMEOUT_MS);"; };
  { source = "file-search/src/lib_tests.rs"; line = 26; end_line = 26;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let score = pattern.score(haystack, &mut matcher);"; };
  { source = "file-search/src/lib_tests.rs"; line = 58; end_line = 58;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let filename = source.join(\"ChatViewModel.kt\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 98; end_line = 98;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = parent.join(\"👩‍💻target.txt\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 127; end_line = 127;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child = parent.join(\"sub\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 194; end_line = 194;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let remaining = \
      deadline.saturating_duration_since(Instant::now());"; };
  { source = "file-search/src/lib_tests.rs"; line = 442; end_line = 442;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completed = \
      reporter_b.wait_for_complete(Duration::from_secs(5));"; };
  { source = "file-search/src/lib_tests.rs"; line = 459; end_line = 459;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completed = \
      reporter.wait_for_complete(Duration::from_secs(5));"; };
  { source = "file-search/src/lib_tests.rs"; line = 465; end_line = 465;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completed = \
      reporter.wait_for_complete(Duration::from_secs(5));"; };
  { source = "file-search/src/lib_tests.rs"; line = 622; end_line = 622;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let repo = parent.join(\"repo\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 679; end_line = 679;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let repo = parent.join(\"repo\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 27; end_line = 27;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let staging = cache.join(\"team/.staging\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 28; end_line = 28;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let staged = staging.join(\"entry\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 29; end_line = 29;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let live = cache.join(\"team/plugin\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 32; end_line = 32;
    pattern_kind = "tuple";
    context = "block-head"; terminator = "semicolon";
    text = "let (filtered, mut rx) = \
      watcher.add_subscriber_excluding(vec![staging.clone()]);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 56; end_line = 56;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requested = cache.join(\"../cache\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 59; end_line = 62;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (subscriber, mut rx) = watcher.add_subscriber_excluding(vec![ \
      requested.join(\"team/.staging\"), \
      requested.join(\"other/.staging\"), ]);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 253; end_line = 253;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registration = subscriber.register_path(skills.clone(), true);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 284; end_line = 284;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registration = subscriber.register_path(missing_file.clone(), \
      false);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 329; end_line = 329;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let non_recursive = subscriber.register_path(root.clone(), false);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 330; end_line = 330;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recursive = subscriber.register_path(root.clone(), true);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 365; end_line = 365;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registration = subscriber.register_path(root.clone(), false);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 368; end_line = 368;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let changed_path = root.join(\"changed.txt\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 393; end_line = 393;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registration = \
      unregister_subscriber.register_path(root.clone(), true);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 413; end_line = 414;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let registration = \
      register_subscriber.register_path(register_root, false);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 485; end_line = 485;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rust_dir = skills_dir.join(\"rust\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 486; end_line = 486;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let skill_file = rust_dir.join(\"SKILL.md\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 591; end_line = 591;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let skill_file = skills_dir.join(\"SKILL.md\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 692; end_line = 692;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let first = subscriber.register_path(path.clone(), true);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 693; end_line = 693;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shared = other_subscriber.register_path(path.clone(), false);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 711; end_line = 711;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let missing = root.join(\"a-missing\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 712; end_line = 712;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watched = root.join(\"b-watched\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 742; end_line = 742;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let repeated = subscriber.register_paths(paths);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 745; end_line = 745;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let successful = subscriber.register_path(watched.clone(), true);"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 773; end_line = 774;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registration = \
      subscriber.register_path(directory.path().to_path_buf(), true);"; };
  { source = "file-watcher/src/lib.rs"; line = 529; end_line = 533;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = inner_guard.get_or_insert_with(|| { inner .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) });"; };
  { source = "git-utils/src/apply.rs"; line = 326; end_line = 326;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let joined = git_root.join(&p);"; };
  { source = "git-utils/src/baseline.rs"; line = 99; end_line = 99;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let git_dir = root.join(\".git\");"; };
  { source = "git-utils/src/baseline.rs"; line = 187; end_line = 187;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let git_dir = root.join(\".git\");"; };
  { source = "git-utils/src/baseline.rs"; line = 204; end_line = 204;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let signature = signature.to_ref(&mut time);"; };
  { source = "git-utils/src/baseline.rs"; line = 350; end_line = 350;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = prefix.join(file_name);"; };
  { source = "git-utils/src/baseline.rs"; line = 490; end_line = 490;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let old_entry = head_entries.get(&change.path);"; };
  { source = "git-utils/src/baseline.rs"; line = 491; end_line = 491;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let new_entry = current_entries.get(&change.path);"; };
  { source = "git-utils/src/baseline.rs"; line = 555; end_line = 555;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let path = root.join(relative_path);"; };
  { source = "git-utils/src/baseline.rs"; line = 679; end_line = 679;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let oversized = root.join(\"large-output\");"; };
  { source = "git-utils/src/baseline.rs"; line = 797; end_line = 797;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let hooks_dir = root.join(\".git/hooks-path-test\");"; };
  { source = "git-utils/src/baseline.rs"; line = 798; end_line = 798;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let marker_path = root.join(\"hook-ran\");"; };
  { source = "git-utils/src/baseline.rs"; line = 799; end_line = 799;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let hook_path = hooks_dir.join(\"post-index-change\");"; };
  { source = "git-utils/src/baseline.rs"; line = 936; end_line = 936;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = root.join(\"MEMORY.md\");"; };
  { source = "git-utils/src/baseline_recovery_tests.rs"; line = 107; end_line = 107;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let memory = root.join(\"MEMORY.md\");"; };
  { source = "git-utils/src/diff_tests.rs"; line = 169; end_line = 169;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ready = gates.remove(0);"; };
  { source = "git-utils/src/info.rs"; line = 243; end_line = 243;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let path = components.join(\"/\");"; };
  { source = "git-utils/src/info.rs"; line = 308; end_line = 308;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut parts = line.split('\\u{001f}');"; };
  { source = "git-utils/src/info.rs"; line = 423; end_line = 423;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let origin = remotes.remove(pos);"; };
  { source = "git-utils/src/info.rs"; line = 767; end_line = 767;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let dot_git = dir.join(\".git\");"; };
  { source = "git-utils/src/info.rs"; line = 806; end_line = 806;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let base_branch = branches.remove(pos);"; };
  { source = "git-utils/src/info/remotes.rs"; line = 80; end_line = 80;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (key, value) = entry.split_at(separator);"; };
  { source = "git-utils/src/info/remotes.rs"; line = 127; end_line = 127;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let origin = pending.remove_entry(\"origin\");"; };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 50; end_line = 50;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let repo = root.join(\"partial\");"; };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 246; end_line = 246;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let repo = root.join(\"repo\");"; };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 253; end_line = 253;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let foreign = root.join(\"foreign.gitconfig\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 115; end_line = 115;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let module = repository.join(\"module\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 131; end_line = 131;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tracked_file = module.join(\"tracked.txt\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 217; end_line = 217;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = root.join(\"nested\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 223; end_line = 223;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let candidate = root.join(\"[recent]\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 275; end_line = 275;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let nested = root.join(\"nested\");"; };
  { source = "git-utils/src/worktree.rs"; line = 45; end_line = 45;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let git_entry = checkout_root.join(\".git\");"; };
  { source = "git-utils/src/worktree.rs"; line = 76; end_line = 76;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let primary_git_entry = primary_root.join(\".git\");"; };
  { source = "git-utils/src/worktree_tests.rs"; line = 61; end_line = 61;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let logical_cwd = alias.join(\"nested\");"; };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 75; end_line = 75;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parse_result = parser_process.parse(script);"; };
  { source = "shell-command/src/parse_command.rs"; line = 17; end_line = 17;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let normalized = command.replace('\\\\', \"/\");"; };
  { source = "shell-command/src/parse_command.rs"; line = 1712; end_line = 1712;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let normalized = path.replace('\\\\', \"/\");"; };
  { source = "shell-command/src/parse_command.rs"; line = 1713; end_line = 1713;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let trimmed = normalized.trim_end_matches('/');"; };
  { source = "shell-command/src/parse_command.rs"; line = 1852; end_line = 1852;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let query = pattern.or_else(|| \
      operands.first().cloned().map(String::from));"; };
  { source = "shell-command/src/parse_command.rs"; line = 1968; end_line = 1968;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let option = short.trim_start_matches(|c: char| \
      \"HIusigFalLp01q\".contains(c));"; };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 85; end_line = 85;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut restored = value.replace(dummy, real);"; };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 97; end_line = 97;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let in_double_quotes = context.is_some_and(|parent| parent.kind() \
      == \"string\");"; };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 151; end_line = 151;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let quoted = delimiter.contains(['\\'', '\"', '\\\\']);"; };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 289; end_line = 289;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let end = continued.map_or(argument.end_byte(), |(range, _)| \
      range.end);"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 799; end_line = 799;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first, last) = captured_value.split_at( 10);"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1374; end_line = 1374;
    pattern_kind = "tuple";
    context = "block-head"; terminator = "semicolon";
    text = "let (first, second) = value.split_at(value.len() / 2);"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1688; end_line = 1688;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invokes_inner = body.contains(\"inner=\");"; };
]
