(*
   Completeness deepening round 62 (2026-12-26, tools line): body-level
   plain-identifier await let bindings with a plain-call receiver
   [let x = <callee>(<args>).await;] / [.await?;] (633 occurrences;
   see codex_body_let_await_plain_call_semantics for the census
   definition, the 64,250 primary-lens total and the shared semantic
   core).  This module bodies remaining crates 178 occurrences semantic 1:1,
   each occurrence a record of source, line, end_line, pattern_kind
   ([ident]), await_kind ([plain-call]), context (what immediately
   precedes the binding), terminator ([semicolon]) and binding text
   verbatim with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them swallow code),
   in source order.  ococ overlap: OCaml binds a synchronously
   produced value with no [.await] suspension point; registered only,
   no replacement.
*)


open Codex_body_let_await_plain_call_semantics

let bodied_occurrences = 178

let all_occurrences : await_plain_call_let list = [
  { source = "apply-patch/src/invocation.rs"; line = 245; end_line = 245;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let start = checked_directory(cwd.clone(), fs, \
      sandbox).await?;" };
  { source = "apply-patch/src/invocation.rs"; line = 869; end_line = 875;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = maybe_parse_apply_patch_verified( &argv, \
      &PathUri::from_host_native_path(session_dir.path()).expect(\"absolute \
      test path\"), LOCAL_FS.as_ref(), None, ) .await;" };
  { source = "apply-patch/src/invocation.rs"; line = 924; end_line = 930;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = maybe_parse_apply_patch_verified( \
      &args_bash(&shell_script), &cwd, LOCAL_FS.as_ref(), None, ) \
      .await;" };
  { source = "apply-patch/src/invocation.rs"; line = 963; end_line = 969;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = maybe_parse_apply_patch_verified( \
      &args_bash(&ambiguous), &cwd, LOCAL_FS.as_ref(), None, ) \
      .await;" };
  { source = "apply-patch/src/invocation.rs"; line = 993; end_line = 999;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = maybe_parse_apply_patch_verified( &argv, &cwd, \
      LOCAL_FS.as_ref(), None, ) .await;" };
  { source = "apply-patch/src/invocation.rs"; line = 1022; end_line = 1028;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = maybe_parse_apply_patch_verified( &argv, \
      &PathUri::from_host_native_path(session_dir.path()).expect(\"absolute \
      test path\"), LOCAL_FS.as_ref(), None, ) .await;" };
  { source = "apply-patch/src/lib.rs"; line = 474; end_line = 481;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let overwritten_content = read_optional_file_text_for_delta( \
      &path_uri, fs, follow_symlinks, sandbox, &mut delta.exact, ) \
      .await;" };
  { source = "apply-patch/src/lib.rs"; line = 585; end_line = 592;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let overwritten_move_content = \
      read_optional_file_text_for_delta( &dest_uri, fs, \
      follow_symlinks, sandbox, &mut delta.exact, ) .await;" };
  { source = "apply-patch/src/lib.rs"; line = 1338; end_line = 1346;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = apply_patch( &patch, \
      &PathUri::from_host_native_path(dir.path()).expect(\"absolute \
      test path\"), &mut stdout, &mut stderr, LOCAL_FS.as_ref(), \
      None, ) .await;" };
  { source = "apply-patch/tests/suite/no_follow.rs"; line = 72; end_line = 78;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let action = verify_apply_patch_args( parse_patch(patch)?, \
      &cwd, LOCAL_FS.as_ref(), None, ) .await?;" };
  { source = "code-mode-host/src/grpc_transport.rs"; line = 28; end_line = 28;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let listener = bind_tcp_listener(bind_address).await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 279; end_line = 279;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute(&session, req, \
      delegate.clone()).await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 334; end_line = 339;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, request(r#\"store(\"key\", \
      \"persisted\");\"#), first_delegate.clone(), ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 358; end_line = 358;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute(&session, callback, \
      delegate.clone()).await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 592; end_line = 597;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, request(r#\"text(\"still \
      alive\");\"#), delegate.clone(), ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 690; end_line = 695;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, request(r#\"text(\"still \
      alive\");\"#), delegate.clone(), ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 741; end_line = 746;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, request(r#\"text(\"still \
      alive\");\"#), delegate.clone(), ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 768; end_line = 768;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute(&session, tool_panic, \
      Arc::new(PanickingDelegate)).await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 774; end_line = 779;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, request(r#\"notify(\"panic\"); \
      text(\"notification recovered\");\"#), \
      Arc::new(PanickingDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 788; end_line = 793;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, request(r#\"text(\"still \
      alive\");\"#), Arc::new(PanickingDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 815; end_line = 815;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute(&session, callback, \
      Arc::new(SelfCancellingToolDelegate)).await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 820; end_line = 825;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, request(r#\"text(\"still \
      alive\");\"#), Arc::new(SelfCancellingToolDelegate), ) \
      .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 867; end_line = 875;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_wait = start_active_wait( Arc::clone(&session), \
      WaitRequest { cell_id: running_cell.clone(), yield_time_ms: \
      100, max_output_tokens: None, }, ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 956; end_line = 964;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_wait = start_active_wait( Arc::clone(&session), \
      WaitRequest { cell_id: running_cell.clone(), yield_time_ms: \
      60_000, max_output_tokens: None, }, ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1017; end_line = 1017;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute(&session, pending, \
      delegate.clone()).await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1080; end_line = 1085;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &fast_session, \
      request(r#\"text(\"fast-before\");\"#), \
      Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1153; end_line = 1153;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute(&session, fast, delegate.clone()).await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1201; end_line = 1201;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute(&limited, pending, \
      Arc::new(NoopCodeModeSessionDelegate)).await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1232; end_line = 1237;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &other, request(r#\"await new \
      Promise(resolve => setTimeout(resolve, 25)); \
      text(\"isolated\");\"#), \
      Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1254; end_line = 1259;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &limited, request(\"await new Promise(() \
      => {});\"), Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1355; end_line = 1360;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, request(r#\"text(\"before \
      reload\");\"#), Arc::new(NoopCodeModeSessionDelegate), ) \
      .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1373; end_line = 1378;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let saved = execute( &session, request(r#\"store(\"saved\", \
      \"before restart\"); text(load(\"saved\"));\"#), \
      delegate.clone(), ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1398; end_line = 1406;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let interrupted_wait = start_active_wait( \
      Arc::clone(&session), WaitRequest { cell_id: \
      old_cell_id.clone(), yield_time_ms: 60_000, max_output_tokens: \
      None, }, ) .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1640; end_line = 1645;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, request(r#\"text(\"unix \
      socket\")\"#), Arc::new(NoopCodeModeSessionDelegate), ) \
      .await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1670; end_line = 1670;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute(&session, request, \
      Arc::new(RecordingDelegate::default())).await?;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1726; end_line = 1726;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute(&session, request, \
      Arc::new(NoopCodeModeSessionDelegate)).await?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 87; end_line = 87;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = timeout(TEST_TIMEOUT, \
      provider.open_session(Default::default())).await?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 96; end_line = 101;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = execute( &session, request(\"text(42);\"), \
      Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 136; end_line = 141;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &session, request(\"text(42);\"), \
      Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 244; end_line = 244;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute(session, req, \
      Arc::new(RecordingDelegate::default())).await?;" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 339; end_line = 344;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let actual = execute( session, \
      request(r#\"text(String(load(\"preserved\")));\"#), \
      Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc/image_cancellation_tests.rs"; line = 36; end_line = 41;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other_response = execute( &other_session, \
      request(r#\"store(\"alive\", \"yes\"); text(\"yes\");\"#), \
      Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc/image_cancellation_tests.rs"; line = 85; end_line = 90;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other_response = execute( &other_session, \
      request(r#\"text(load(\"alive\"));\"#), \
      Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc/network_policy_tests.rs"; line = 87; end_line = 92;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &replacement, \
      request(r#\"text(\"replacement\")\"#), \
      Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 98; end_line = 103;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let response = execute( &session, \
      request(\"text(load('survives'));\"), \
      Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 62; end_line = 67;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = execute( &session, \
      request(r#\"text(load(\"key\"));\"#), \
      Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 116; end_line = 121;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = execute( &last, request(\"text('still live')\"), \
      Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 233; end_line = 238;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let actual = execute( &session, \
      request(r#\"text(String(load(\"before\")))\"#), \
      Arc::new(NoopCodeModeSessionDelegate), ) .await?;" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 346; end_line = 346;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute(&session, observation, \
      delegate).await?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 184; end_line = 189;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, request(r#\"text(\"still \
      alive\");\"#), delegate.clone(), ) .await?;" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 335; end_line = 335;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute(&session, execution, \
      delegate.clone()).await?;" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 35; end_line = 35;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = http1_response(&host.endpoint, \
      request.as_bytes()).await?;" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 54; end_line = 54;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = http1_response(&host.endpoint, \
      &request).await?;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 392; end_line = 397;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, execute_request(\"\"), \
      Arc::new(RecordingDelegate::default()), ) .await;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 415; end_line = 420;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, \
      execute_request(r#\"store(\"key\", \"persisted\");\"#), \
      first_delegate.clone(), ) .await;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 452; end_line = 452;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute(&session, callback_request, \
      delegate.clone()).await;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 488; end_line = 488;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute(&session, pending_request, \
      delegate.clone()).await;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 762; end_line = 767;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, \
      execute_request(r#\"text(\"still alive\");\"#), \
      Arc::new(RecordingDelegate::default()), ) .await;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 814; end_line = 819;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute_to_terminal( &session, \
      oversized_argument, Arc::new(OversizedResultDelegate), ) \
      .await;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 844; end_line = 849;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute_to_terminal( &session, oversized_result, \
      Arc::new(OversizedResultDelegate), ) .await;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 863; end_line = 868;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, \
      execute_request(r#\"text(\"still alive\");\"#), \
      Arc::new(OversizedResultDelegate), ) .await;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 911; end_line = 920;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session, ExecuteRequest { \
      max_output_tokens: Some(5), yield_time_ms: Some(60_000), \
      ..execute_request(\"text('x'.repeat(2 * 1024 * 1024));\") }, \
      Arc::new(RecordingDelegate::default()), ) .await;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 946; end_line = 946;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute(&session, request, \
      Arc::new(RecordingDelegate::default())).await;" };
  { source = "code-mode-host/tests/stdio.rs"; line = 1151; end_line = 1156;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = execute( &session_b, \
      execute_request(r#\"text(\"replacement\");\"#), \
      delegate_b.clone(), ) .await;" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 61; end_line = 73;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      format!( r#\"audio({audio_url:?}); \
      audio({{audio_url:{audio_url:?}}});\nconst block = \
      {{type:\"audio\",mimeType:\"audio/wav\",data:{payload:?}}};\naudio(block); \
      content(block);\"# ), yield_time_ms: None, \
      ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 122; end_line = 133;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      format!( \"text('before'); await yield_control(); \\\n         \
      for (const audio_url of {audio_urls}) audio({{audio_url}}); \
      text('after');\" ), yield_time_ms: None, \
      ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 195; end_line = 203;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &session, ExecuteRequest { \
      yield_time_ms: Some(60_000), max_output_tokens: Some(0), \
      ..execute_request(&source) }, ) .await;" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 60; end_line = 64;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = start( &session, &format!(\"text('begin'); for \
      (let i = 0; i < {emitted}; i++) text(i); text('end');\"), ) \
      .await;" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 99; end_line = 103;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = start( &session, r#\"text('😀'.repeat(1000000)); \
      yield_control(); text('after yield');\"#, ) .await;" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 162; end_line = 166;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = start( &session, &format!(\"text('before'); \
      image('data:image/png;base64,' + \
      'A'.repeat({MAX_IMAGE_BYTES})); text('after');\"), ) .await;" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 198; end_line = 207;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = start( &session, &format!( \"for (let i = 0; ; \
      i++) {{\n                text('output');\n                if \
      (i === {emitted}) yield_control();\n            }}\" ), ) \
      .await;" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 236; end_line = 240;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = start( &session, \"text('before'); throw \
      'error-start:' + 'x'.repeat(2 * 1024 * 1024) + \
      ':error-end';\", ) .await;" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 296; end_line = 296;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = start(&session, source).await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 629; end_line = 637;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      r#\"text(\"before\"); exit(); text(\"after\");\"#.to_string(), \
      yield_time_ms: None, ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 749; end_line = 756;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { \
      yield_time_ms: None, \
      ..execute_request(r#\"text(load(\"phase\"));\"#) }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 862; end_line = 870;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let write_response = execute( &first_session, ExecuteRequest { \
      source: r#\"store(\"key\", \"visible\");\"#.to_string(), \
      yield_time_ms: None, ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 872; end_line = 880;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let same_session = execute( &first_session, ExecuteRequest { \
      source: r#\"text(String(load(\"key\")));\"#.to_string(), \
      yield_time_ms: None, ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 881; end_line = 889;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other_session = execute( &second_session, ExecuteRequest { \
      source: r#\"text(String(load(\"key\")));\"#.to_string(), \
      yield_time_ms: None, ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 931; end_line = 948;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      r#\"\nstore(\"key\", null);\ntry {\n  store(\"key\", \
      undefined);\n} catch (error) {\n  \
      text(String(error));\n}\ntext(load(\"key\"));\n\"# \
      .to_string(), yield_time_ms: None, ..execute_request(\"\") }, \
      ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1041; end_line = 1048;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = execute( session, ExecuteRequest { \
      yield_time_ms: None, ..execute_request(source) }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1439; end_line = 1447;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { \
      enabled_tools: vec![echo_tool()], yield_time_ms: None, \
      ..execute_request(source) }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1492; end_line = 1500;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { \
      enabled_tools: vec![echo_tool()], yield_time_ms: None, \
      ..execute_request(source) }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1521; end_line = 1531;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { \
      enabled_tools: vec![echo_tool()], source: \
      \"text(JSON.stringify(Object.getOwnPropertyNames(globalThis).sort()));\" \
      .to_string(), yield_time_ms: None, ..execute_request(\"\") }, \
      ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1642; end_line = 1650;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      r#\"text(String(Object.hasOwn(globalThis, \
      \"console\")));\"#.to_string(), yield_time_ms: None, \
      ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1670; end_line = 1692;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      r#\"\nconst value = new Date(\"2025-01-02T03:04:05Z\")\n  \
      .toLocaleString(\"fr-FR\", {\n    weekday: \"long\",\n    \
      month: \"long\",\n    day: \"numeric\",\n    hour: \
      \"2-digit\",\n    minute: \"2-digit\",\n    second: \
      \"2-digit\",\n    hour12: false,\n    timeZone: \"UTC\",\n  \
      });\ntext(value);\n\"# .to_string(), yield_time_ms: None, \
      ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1712; end_line = 1733;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      r#\"\nconst formatter = new Intl.DateTimeFormat(\"fr-FR\", {\n \
      weekday: \"long\",\n  month: \"long\",\n  day: \"numeric\",\n  \
      hour: \"2-digit\",\n  minute: \"2-digit\",\n  second: \
      \"2-digit\",\n  hour12: false,\n  timeZone: \
      \"UTC\",\n});\ntext(formatter.format(new \
      Date(\"2025-01-02T03:04:05Z\")));\n\"# .to_string(), \
      yield_time_ms: None, ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1753; end_line = 1770;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      r#\"\nconst returnsUndefined = [\n  text(\"first\"),\n  \
      image(\"data:image/png;base64,AAA\"),\n  \
      audio(\"data:audio/wav;base64,YXVkaW8=\"),\n  \
      notify(\"ping\"),\n].map((value) => value === \
      undefined);\ntext(JSON.stringify(returnsUndefined));\n\"# \
      .to_string(), yield_time_ms: None, ..execute_request(\"\") }, \
      ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1802; end_line = 1814;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      r#\"const block = {type: \"text\", text: \"caption\", json: \
      true};\ntext(block);\ntext(block.text);\ncontent(block);\"# \
      .to_string(), yield_time_ms: None, ..execute_request(\"\") }, \
      ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1859; end_line = 1866;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { \
      yield_time_ms: None, ..execute_request(source) }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1897; end_line = 1915;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      r#\"\naudio({\n  audio_url: \
      \"data:audio/mpeg;base64,YXVkaW8=\",\n});\naudio({\n  type: \
      \"audio\",\n  data: \"YXVkaW8=\",\n  mimeType: \
      \"audio/wav\",\n});\n\"# .to_string(), yield_time_ms: None, \
      ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1947; end_line = 1955;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      source.to_string(), yield_time_ms: None, \
      ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1977; end_line = 1992;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute(&service, ExecuteRequest { source: \
      r#\"\nconst block = {\n  type: \"image\",\n  data: \
      \"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==\",\n \
      mime_type: \"image/png\",\n  _meta: { \"codex/imageDetail\": \
      \"original\" },\n};\nimage(block);\ncontent(block);\n\"# \
      .to_string(), yield_time_ms: None, ..execute_request(\"\") }) \
      .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2011; end_line = 2024;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = execute( &InProcessCodeModeSession::new(), \
      ExecuteRequest { yield_time_ms: None, ..execute_request( \
      r#\"\nimage({type: \"image\", data: \"YQ==\", mimeType: \
      \"image/png\", mime_type: \"image/jpeg\"});\naudio({type: \
      \"audio\", data: \"YQ==\", mimeType: 1, mime_type: \
      \"audio/wav\"});\nimage({type: \"image\", data: \
      \"DaTa:image/png;base64,YQ==\", mimeType: \"\"}, \
      \"LOW\");\n\"#, ) }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2071; end_line = 2078;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &InProcessCodeModeSession::new(), \
      ExecuteRequest { yield_time_ms: None, \
      ..execute_request(&format!(\"content({blocks})\")) }, ) \
      .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2113; end_line = 2150;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = execute( &InProcessCodeModeSession::new(), \
      ExecuteRequest { yield_time_ms: None, ..execute_request( \
      r#\"\nconst block = (text) => ({type: \"text\", \
      text});\ncontent([]);\n[block(\"single\")].forEach(content);\ncontent(new \
      Set([block(\"set\")]));\n\nconst failure = new \
      Error(\"iterator failed\");\nfunction* generator() { yield \
      block(\"generator\"); throw failure; }\ntry { \
      content(generator()); } catch (error) {\n  if (error !== \
      failure) throw error;\n  text(\"caught iterator \
      error\");\n}\n\nlet reads = 0;\nconst iterable = {\n  get \
      [Symbol.iterator]() {\n    if (++reads !== 1) throw new \
      Error(\"iterator getter read twice\");\n    return function () \
      {\n      if (this !== iterable) throw new Error(\"wrong \
      iterator receiver\");\n      const items = [block(\"first\"), \
      {type: \"image\"}, block(\"past error\")].values();\n      \
      return {\n        next() { text(\"next\"); return \
      items.next(); },\n        return() { text(\"closed\"); return \
      {}; },\n      };\n    };\n  },\n};\ntry { content(iterable); } \
      catch (error) { text(error); }\n\"#, ) }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2179; end_line = 2204;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let response = execute( &InProcessCodeModeSession::new(), \
      ExecuteRequest { yield_time_ms: None, ..execute_request( \
      r#\"\nfor (const block of [\n  undefined, \"\", {content: []}, \
      [[{type: \"text\", text: \"nested\"}]], [\"text\", \
      \"nested\"],\n  {type: \"unknown\"}, {type: \"text\", text: \
      1}, {type: \"image\"},\n  {type: \"resource\", resource: {uri: \
      \"file:///notes\"}}, {type: \"resource_link\"},\n  {type: \
      \"text\", text: \"opaque\", _meta: \
      {\"codex/encryptedContent\": true}},\n]) {\n  try { \
      content(block); } catch (error) {\n    const expected = \
      block?._meta?.[\"codex/encryptedContent\"]\n      ? \"content \
      cannot emit encrypted MCP text\"\n      : \"content expects \
      one MCP ContentBlock\";\n    if (error === expected) \
      continue;\n    throw error;\n  }\n  throw new Error(\"expected \
      content to reject the block\");\n}\n\"#, ) }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2221; end_line = 2235;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      r#\"\ngeneratedImage({\n  image_url: \
      \"data:image/png;base64,AAA\",\n  output_hint: \"generated \
      image save hint\",\n});\n\"# .to_string(), yield_time_ms: \
      None, ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2261; end_line = 2278;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      r#\"\nimage(\n  {\n    image_url: \
      \"data:image/png;base64,AAA\",\n    detail: \"high\",\n  },\n  \
      \"original\",\n);\n\"# .to_string(), yield_time_ms: None, \
      ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2299; end_line = 2315;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute(&service, ExecuteRequest { source: \
      r#\"\nimage(\n  {\n    type: \"image\",\n    data: \
      \"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==\",\n \
      mimeType: \"image/png\",\n    _meta: { \"codex/imageDetail\": \
      \"original\" },\n  },\n  \"high\",\n);\n\"# .to_string(), \
      yield_time_ms: None, ..execute_request(\"\") }) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2336; end_line = 2350;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      r#\"\nimage({\n  image_url: \"data:image/png;base64,AAA\",\n  \
      detail: \"low\",\n});\n\"# .to_string(), yield_time_ms: None, \
      ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2379; end_line = 2387;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source, \
      yield_time_ms: None, ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2415; end_line = 2423;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source, \
      yield_time_ms: None, ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2445; end_line = 2459;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute( &service, ExecuteRequest { source: \
      r#\"\nimage({\n  image_url: \"data:image/png;base64,AAA\",\n  \
      detail: \"medium\",\n});\n\"# .to_string(), yield_time_ms: \
      None, ..execute_request(\"\") }, ) .await;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2477; end_line = 2495;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = execute(&service, ExecuteRequest { source: \
      r#\"\nimage({\n  content: [\n    {\n      type: \"image\",\n   \
      data: \
      \"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==\",\n \
      mimeType: \"image/png\",\n      _meta: { \
      \"codex/imageDetail\": \"original\" },\n    },\n  ],\n  \
      isError: false,\n});\n\"# .to_string(), yield_time_ms: None, \
      ..execute_request(\"\") }) .await;" };
  { source = "code-mode/src/grpc_session/deadline_tests.rs"; line = 74; end_line = 77;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = enforce(\"wait\", Duration::ZERO, async { \
      Err::<(), _>(tonic::Status::not_found(\"missing\")) }) .await;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 60; end_line = 60;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = installed_tools(runtime.clone(), thread_id).await;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 104; end_line = 104;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 154; end_line = 154;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 156; end_line = 162;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = installed_tools_with_start( runtime.clone(), \
      thread_id, SessionSource::Cli, false, ) .await;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 164; end_line = 164;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parent_tools = installed_tools(runtime, \
      ThreadId::new()).await;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 191; end_line = 191;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 193; end_line = 199;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = installed_tools_with_start( runtime, thread_id, \
      SessionSource::SubAgent(SubAgentSource::Review), true, ) \
      .await;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 207; end_line = 207;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 264; end_line = 264;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 337; end_line = 337;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 388; end_line = 388;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 451; end_line = 451;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 514; end_line = 514;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 554; end_line = 554;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 631; end_line = 631;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 707; end_line = 707;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 765; end_line = 765;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 847; end_line = 847;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 880; end_line = 880;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 938; end_line = 938;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1017; end_line = 1017;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1054; end_line = 1054;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1111; end_line = 1111;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1218; end_line = 1218;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1221; end_line = 1221;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = installed_tools(runtime, thread_id).await;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1247; end_line = 1247;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1299; end_line = 1299;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1392; end_line = 1392;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1432; end_line = 1432;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1485; end_line = 1485;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1560; end_line = 1560;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = test_runtime().await?;" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 96; end_line = 96;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let blocked = timeout(TEST_THROTTLE_INTERVAL / 2, \
      throttled.recv()).await;" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 162; end_line = 162;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let blocked = timeout(TEST_THROTTLE_INTERVAL / 2, \
      debounced.recv()).await;" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 462; end_line = 462;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plugins_event = timeout(TEST_THROTTLE_INTERVAL, \
      plugins_rx.recv()).await;" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 477; end_line = 477;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = timeout(TEST_THROTTLE_INTERVAL, rx.recv()).await;" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 524; end_line = 524;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sibling_event = timeout(TEST_THROTTLE_INTERVAL, \
      rx.recv()).await;" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 649; end_line = 649;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let blocked = timeout(TEST_THROTTLE_INTERVAL, \
      rx.recv()).await;" };
  { source = "git-utils/src/baseline_recovery_tests.rs"; line = 98; end_line = 98;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = diff_since_latest_init(root).await?;" };
  { source = "git-utils/src/baseline_recovery_tests.rs"; line = 123; end_line = 123;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = diff_since_latest_init(root).await?;" };
  { source = "git-utils/src/fsmonitor_tests.rs"; line = 100; end_line = 100;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = detect_fsmonitor_override(&mut runner).await;" };
  { source = "git-utils/src/git_process.rs"; line = 68; end_line = 68;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = timeout(timeout_duration, \
      child.wait_with_output()).await;" };
  { source = "git-utils/src/git_process_tests.rs"; line = 116; end_line = 118;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let output = wait_for_git_command_with_timeout_output(wrapper, \
      process_tree, Duration::from_millis(100)) .await;" };
  { source = "git-utils/src/info.rs"; line = 72; end_line = 72;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let output = run_git_command_with_timeout(&[\"remote\", \
      \"get-url\", \"origin\"], cwd).await?;" };
  { source = "git-utils/src/info.rs"; line = 330; end_line = 330;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remotes = get_git_remotes(cwd).await?;" };
  { source = "git-utils/src/info.rs"; line = 331; end_line = 331;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let branches = branch_ancestry(cwd).await?;" };
  { source = "git-utils/src/info.rs"; line = 332; end_line = 332;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let base_sha = find_closest_sha(cwd, &branches, \
      &remotes).await?;" };
  { source = "git-utils/src/info.rs"; line = 333; end_line = 333;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = diff_against_sha(Path::new(\"git\"), cwd, \
      &base_sha).await?;" };
  { source = "git-utils/src/info.rs"; line = 413; end_line = 413;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let output = run_git_command_with_timeout(&[\"remote\"], \
      cwd).await?;" };
  { source = "git-utils/src/info.rs"; line = 529; end_line = 529;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let default_branch = get_default_branch(cwd).await;" };
  { source = "git-utils/src/info.rs"; line = 692; end_line = 692;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let fsmonitor = detect_local_fsmonitor_override(git, \
      cwd).await;" };
  { source = "git-utils/src/info.rs"; line = 693; end_line = 699;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = run_git_command_with_timeout_from( git, \
      &[\"diff\", \"--no-textconv\", \"--no-ext-diff\", &sha.0], \
      cwd, fsmonitor, ) .await?;" };
  { source = "git-utils/src/info.rs"; line = 815; end_line = 815;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let out = run_git_command_with_timeout(&[\"branch\", \
      \"--show-current\"], cwd).await?;" };
  { source = "git-utils/src/info.rs"; line = 961; end_line = 961;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remotes = get_git_remote_urls_assume_git_repo(repo).await;" };
  { source = "git-utils/src/info.rs"; line = 1055; end_line = 1055;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fsmonitor = detect_local_fsmonitor_override(&git, \
      temp_dir.path()).await;" };
  { source = "git-utils/src/info.rs"; line = 1142; end_line = 1142;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fsmonitor = detect_local_fsmonitor_override(&git, \
      repo.as_path()).await;" };
  { source = "git-utils/src/info/remotes.rs"; line = 66; end_line = 66;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = run_git_command_with_timeout_output(&mut command, \
      GIT_COMMAND_TIMEOUT).await?;" };
  { source = "git-utils/src/info/remotes.rs"; line = 140; end_line = 142;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let output = run_git_command_with_timeout(&[\"ls-remote\", \
      \"--get-url\", \"--\", &name], cwd) .await?;" };
  { source = "git-utils/src/info/remotes.rs"; line = 194; end_line = 194;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = run_git_command_with_timeout_output(&mut command, \
      GIT_COMMAND_TIMEOUT).await?;" };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 150; end_line = 151;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let complete = get_git_remote_urls_with_progress(&repo, |urls| \
      updates.push(urls.clone())).await;" };
  { source = "git-utils/src/status.rs"; line = 55; end_line = 55;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = canonical_worktree_root(repo_root).await;" };
  { source = "git-utils/src/status.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let fsmonitor = detect_local_fsmonitor_override(&git, \
      &cwd).await;" };
  { source = "git-utils/src/status.rs"; line = 60; end_line = 72;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = run_git_command_with_timeout_from( &git, &[ \
      \"status\", \"--porcelain=v2\", \"--branch\", \
      \"--no-ahead-behind\", \"--ignore-submodules=dirty\", ], &cwd, \
      fsmonitor, ) .await?;" };
  { source = "git-utils/src/status.rs"; line = 137; end_line = 137;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fsmonitor = detect_local_fsmonitor_override(git, \
      cwd).await;" };
  { source = "git-utils/src/status.rs"; line = 138; end_line = 138;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = run_git_command_with_timeout_from(git, &args, \
      cwd, fsmonitor).await?;" };
  { source = "git-utils/src/status_tests.rs"; line = 331; end_line = 331;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = canonical_worktree_root(&repository).await;" };
  { source = "git-utils/src/status_tests.rs"; line = 332; end_line = 332;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let alias_key = \
      canonical_worktree_root(&repository_alias).await;" };
  { source = "git-utils/src/status_tests.rs"; line = 343; end_line = 352;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let results = join_all((0..32).map(|_| { let key = \
      key.clone(); let scan_count = Arc::clone(&scan_count); \
      share_git_status_run(key, move || async move { \
      scan_count.fetch_add(1, Ordering::Relaxed); \
      tokio::time::sleep(Duration::from_millis(25)).await; \
      DIRTY_STATUS }) })) .await;" };
  { source = "git-utils/src/status_tests.rs"; line = 363; end_line = 363;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_key = \
      canonical_worktree_root(first_repository.path()).await;" };
  { source = "git-utils/src/status_tests.rs"; line = 364; end_line = 364;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_key = \
      canonical_worktree_root(second_repository.path()).await;" };
  { source = "git-utils/src/trust.rs"; line = 101; end_line = 101;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let checkout = find_checkout(fs, base).await?;" };
  { source = "git-utils/src/trust.rs"; line = 171; end_line = 171;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let git_dir_uri = read_gitdir_file(fs, &dot_git_uri).await?;" };
  { source = "git-utils/src/trust.rs"; line = 259; end_line = 259;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let contents = read_metadata_file(fs, path).await?;" };
]
