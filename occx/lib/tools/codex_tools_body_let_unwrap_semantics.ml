(*
   Completeness deepening round 54 (2026-12-25, tools line):
   body-level remaining panic-variant extraction let
   bindings [let <pat> = <expr>.unwrap();] /
   [.unwrap_err();] / [.expect_err(msg);] (517 occurrences
   over 16 of the 18 owning crates; see
   codex_body_let_unwrap_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies
   remaining crates 255 occurrences (test-file 190; code-
   mode-runtime 75, apply-patch 52, code-mode-host 37, shell-
   command 34, file-search 23, code-mode 10, tools 8,
   execpolicy 6, exec-server-protocol 5, code-mode-protocol
   2, file-watcher 2, ext/goal 1)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple]), tail_kind ([unwrap] / [unwrap_err] /
   [expect_err]), context (what immediately precedes
   the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string
   literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order. ococ overlap: OCaml [Option.get] /
   [Result.get_ok] panic on the wrong variant too but
   there is no [expect_err] message surface or
   method-tail extraction grammar; registered only,
   no replacement.
*)

open Codex_body_let_unwrap_semantics

let bodied_occurrences = 255

let all_occurrences : unwrap_let list = [
  { source = "apply-patch/src/file_update_tests.rs"; line = 18; end_line = 18;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 33; end_line = 33;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = parse_patch(&patch).unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 40; end_line = 47;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = unified_diff_from_chunks( &path_uri, \
     update_file_chunks, LOCAL_FS.as_ref(), None, ) .await .unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 67; end_line = 67;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 81; end_line = 81;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = parse_patch(&patch).unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 88; end_line = 95;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = unified_diff_from_chunks( &resolved_path, chunks, \
     LOCAL_FS.as_ref(), None, ) .await .unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 112; end_line = 112;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 127; end_line = 127;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = parse_patch(&patch).unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 134; end_line = 141;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = unified_diff_from_chunks( &resolved_path, chunks, \
     LOCAL_FS.as_ref(), None, ) .await .unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 158; end_line = 158;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 171; end_line = 171;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = parse_patch(&patch).unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 178; end_line = 181;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = unified_diff_from_chunks(&path_uri, chunks, \
     LOCAL_FS.as_ref(), None) .await .unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 197; end_line = 197;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 222; end_line = 222;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed = parse_patch(&patch).unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 229; end_line = 232;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = unified_diff_from_chunks(&path_uri, chunks, \
     LOCAL_FS.as_ref(), None) .await .unwrap();" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 266; end_line = 266;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let contents = fs::read_to_string(path).unwrap();" };
  { source = "apply-patch/src/invocation.rs"; line = 588; end_line = 588;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/invocation.rs"; line = 612; end_line = 612;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/invocation.rs"; line = 801; end_line = 801;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::parse(\"file:///workspace\").unwrap();" };
  { source = "apply-patch/src/invocation.rs"; line = 850; end_line = 850;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let session_dir = tempdir().unwrap();" };
  { source = "apply-patch/src/invocation.rs"; line = 904; end_line = 904;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let session_dir = tempdir().unwrap();" };
  { source = "apply-patch/src/invocation.rs"; line = 979; end_line = 979;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let session_dir = tempdir().unwrap();" };
  { source = "apply-patch/src/invocation.rs"; line = 1010; end_line = 1010;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session_dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 858; end_line = 858;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 887; end_line = 887;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let contents = fs::read_to_string(path).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 893; end_line = 893;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 965; end_line = 965;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 994; end_line = 994;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1026; end_line = 1026;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let contents = fs::read_to_string(&path).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1032; end_line = 1032;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1067; end_line = 1067;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let contents = fs::read_to_string(&dest).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1076; end_line = 1076;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1091; end_line = 1100;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failure = apply_patch( &patch, \
     &PathUri::from_host_native_path(dir.path()).expect(\"absolute \
     test path\"), &mut stdout, &mut stderr, LOCAL_FS.as_ref(), None, \
     ) .await .expect_err(\"source removal should fail after \
     destination write\");" };
  { source = "apply-patch/src/lib.rs"; line = 1131; end_line = 1131;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1169; end_line = 1169;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let contents = fs::read_to_string(&path).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1179; end_line = 1179;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1230; end_line = 1230;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let contents = fs::read_to_string(&path).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1236; end_line = 1236;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1263; end_line = 1263;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let contents = fs::read_to_string(path).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1278; end_line = 1278;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1309; end_line = 1309;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let contents = std::fs::read_to_string(&path).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1329; end_line = 1329;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1347; end_line = 1347;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failure = result.expect_err(\"write should fail\");" };
  { source = "apply-patch/src/lib.rs"; line = 1356; end_line = 1356;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1368; end_line = 1377;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delta = apply_patch( &patch, &cwd, &mut stdout, &mut stderr, \
     LOCAL_FS.as_ref(), None, ) .await .unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1388; end_line = 1388;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dir = tempdir().unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1395; end_line = 1404;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delta = apply_patch( &patch, \
     &PathUri::from_host_native_path(dir.path()).expect(\"absolute \
     test path\"), &mut stdout, &mut stderr, LOCAL_FS.as_ref(), None, \
     ) .await .unwrap();" };
  { source = "apply-patch/src/parser.rs"; line = 450; end_line = 450;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempfile::tempdir().unwrap();" };
  { source = "apply-patch/src/parser.rs"; line = 496; end_line = 496;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let cwd_dir = tempfile::tempdir().unwrap();" };
  { source = "apply-patch/src/parser.rs"; line = 498; end_line = 498;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let absolute_dir = tempfile::tempdir().unwrap();" };
  { source = "apply-patch/src/streaming_parser.rs"; line = 541; end_line = 541;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let updated_hunks = parser.push_delta(&ch.to_string()).unwrap();" };
  { source = "apply-patch/tests/suite/no_follow.rs"; line = 37; end_line = 49;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failure = apply_patch_with_options( &patch, \
     ApplyPatchOptions { follow_symlinks: false, }, \
     &PathUri::from_host_native_path(&work)?, &mut Vec::new(), &mut \
     Vec::new(), LOCAL_FS.as_ref(), None, ) .await \
     .expect_err(&body);" };
  { source = "code-mode-host/src/grpc/conversions_tests.rs"; line = 93; end_line = 111;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let response = \
     wait_response(WaitOutcome::LiveCell(RuntimeResponse::Result { \
     code_mode_host_duration: Some(Duration::from_nanos( \
     123_456_789)), cell_id: CellId::new(\"cell\".to_string()), \
     content_items: vec![ FunctionCallOutputContentItem::InputText { \
     text: \"hello\".to_string(), }, \
     FunctionCallOutputContentItem::InputImage { image_url: \
     \"data:image/png;base64,YQ==\".to_string(), detail: \
     Some(ImageDetail::Original), }, \
     FunctionCallOutputContentItem::InputAudio { audio_url: \
     \"data:audio/wav;base64,YQ==\".to_string(), }, ], \
     result_buffered_for: Duration::from_nanos(42), error_text: \
     Some(\"failed\".to_string()), })) .unwrap();" };
  { source = "code-mode-host/src/grpc/conversions_tests.rs"; line = 166; end_line = 166;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let response = wait_response(outcome).unwrap();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 145; end_line = 152;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = session .admit_execution( execution_id, \
     \"cell\".to_string(), host.state.cell_permit().expect(\"reserve \
     cell permit\"), None, ) .expect_err(\"abandoned execution must \
     not admit a runtime cell\");" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 272; end_line = 274;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = termination .await .expect_err(\"closed sessions \
     must bound termination\");" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 302; end_line = 302;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = host.state.session(&session_id).unwrap();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 306; end_line = 316;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = session .dispatch_tool( invocation(&cell_id, \
     \"echo\"), \"execution-oversized\".to_string(), Uuid::new_v4(), \
     Some(vec![0; MAX_FRAME_BYTES]), response, &cancellation, ) \
     .await .unwrap_err();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 334; end_line = 334;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delivered = subscription.next().await.unwrap().unwrap();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 365; end_line = 365;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = host.state.session(&session_id).unwrap();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 410; end_line = 410;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delivered = matching.next().await.unwrap().unwrap();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 544; end_line = 544;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = host.state.session(&session_id).unwrap();" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 629; end_line = 629;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = host.state.session(&session_id).unwrap();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 201; end_line = 201;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = events.next().await.unwrap().unwrap();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 227; end_line = 227;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let yielded = execution.next().await.unwrap().unwrap();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 425; end_line = 425;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let invocation = matching.next().await.unwrap().unwrap();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 449; end_line = 449;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let outcome = execution.next().await.unwrap().unwrap();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 492; end_line = 501;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancelled = host .wait(Request::new(proto::WaitRequest { \
     session_id: session_id.clone(), cell_id: cell_id.clone(), \
     wait_id: \"pre-cancelled\".to_string(), yield_time_ms: 60_000, \
     max_output_tokens: Some(0), })) .await .unwrap_err();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 517; end_line = 517;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = host.state.session(&session_id).unwrap();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 531; end_line = 531;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wait = super::waits::WaitRegistration::new(session, \
     \"wait\".to_string()).unwrap();" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 546; end_line = 546;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = session_events.next().await.unwrap().unwrap();" };
  { source = "code-mode-host/src/transport_tests.rs"; line = 52; end_line = 53;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let invalid_address = \
     parse_listen_url(\"grpc://localhost:9000\") .expect_err(\"gRPC \
     listener requires an IP address\");" };
  { source = "code-mode-host/src/transport_tests.rs"; line = 60; end_line = 61;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let unsupported = \
     parse_listen_url(\"http://127.0.0.1:9000\").expect_err(\"HTTP is \
     not a listen transport\");" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1602; end_line = 1612;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale_wait = session .wait( WaitRequest { cell_id: \
     old_cell_id.clone(), yield_time_ms: 1, max_output_tokens: None, \
     }, None, ) .await .unwrap_err();" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1614; end_line = 1614;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale_termination = \
     session.terminate(old_cell_id.into()).await.unwrap_err();" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 320; end_line = 326;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let reset = execute( &parent, request(r#\"store(\"preserved\", \
     \"must not run\");\"#), Arc::new(NoopCodeModeSessionDelegate), ) \
     .await .expect_err(\"route loss must report the reset before \
     executing new code\");" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 94; end_line = 94;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = provider.sample_process_metrics().await.unwrap_err();" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let busy = provider.sample_process_metrics().await.unwrap_err();" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 148; end_line = 148;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = provider.sample_process_metrics().await.unwrap_err();" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 185; end_line = 185;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let busy = provider.sample_process_metrics().await.unwrap_err();" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 128; end_line = 134;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = execute( &last, request(\"text('must not run')\"), \
     Arc::new(NoopCodeModeSessionDelegate), ) .await .unwrap_err();" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 203; end_line = 209;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failed = execute( &session, request(r#\"store(\"before\", \
     \"replayed\");\"#), Arc::new(NoopCodeModeSessionDelegate), ) \
     .await .unwrap_err();" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 220; end_line = 226;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "block-head"; terminator = "semicolon";
    text = "let reset = execute( &session, request(r#\"store(\"before\", \
     \"must not run\");\"#), Arc::new(NoopCodeModeSessionDelegate), ) \
     .await .unwrap_err();" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 312; end_line = 314;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failed = execute(&session, request(\"text('must not \
     run')\"), delegate.clone()) .await .unwrap_err();" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 316; end_line = 322;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reset = execute( &session, request(\"text('must not \
     replay')\"), delegate.clone(), ) .await .unwrap_err();" };
  { source = "code-mode-host/tests/stdio.rs"; line = 901; end_line = 904;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = started .initial_response() .await \
     .expect_err(\"oversized initial response should fail\");" };
  { source = "code-mode-host/tests/stdio.rs"; line = 1169; end_line = 1179;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale_error = session_b .wait( WaitRequest { cell_id: \
     cell_b.clone(), yield_time_ms: 1, max_output_tokens: None, }, \
     None, ) .await .expect_err(\"stale cell should be rejected\");" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 204; end_line = 204;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let id = reply[\"id\"].as_u64().unwrap();" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 264; end_line = 264;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let message = error[\"scriptError\"][\"message\"].as_str().unwrap();" };
  { source = "code-mode-protocol/src/description.rs"; line = 1066; end_line = 1066;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let catalog_start = description.find(\"## mcp__sample\\n\").unwrap();" };
  { source = "code-mode-protocol/src/description_override_tests.rs"; line = 408; end_line = 408;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let image_signature = \
     super::helper_signature(LEGACY_IMAGE_HELPER_DESCRIPTION).unwrap();" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 134; end_line = 147;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (runtime_tx, _runtime_control_tx, runtime_terminate_handle) \
     = spawn_runtime( HashMap::new(), CellRequest { tool_call_id: \
     \"call-1\".to_string(), enabled_tools: Default::default(), \
     tool_preloads: &[], source: \"await new Promise(() => \
     {});\".to_string(), output_truncation: \
     CodeModeOutputTruncation::Client, }, runtime_event_tx, \
     PendingRuntimeMode::PauseUntilResumed, None, ) .unwrap();" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 16; end_line = 16;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut permits = raw.reserve_many(EVENT_CAPACITY).await.unwrap();" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 29; end_line = 29;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let mut slot = permits.next().unwrap();" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 47; end_line = 47;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = rx.recv().await.unwrap();" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 429; end_line = 436;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_runtime_tx, _runtime_control_tx, runtime_terminate_handle) \
     = spawn_runtime( HashMap::new(), execute_request(source), \
     event_tx, PendingRuntimeMode::Continue, None, ) .unwrap();" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 438; end_line = 441;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started_event = tokio::time::timeout(Duration::from_secs(1), \
     event_rx.recv()) .await .unwrap() .unwrap();" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 453; end_line = 456;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result_event = tokio::time::timeout(Duration::from_secs(1), \
     event_rx.recv()) .await .unwrap() .unwrap();" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 474; end_line = 487;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (runtime_tx, runtime_control_tx, _runtime_terminate_handle) \
     = spawn_runtime( HashMap::new(), execute_request( r#\"
await new \
     Promise((resolve) => setTimeout(resolve, \
     60_000));
text(\"after\");
await new Promise(() => {});
\"#, ), \
     event_tx, PendingRuntimeMode::PauseUntilResumed, None, ) \
     .unwrap();" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 517; end_line = 520;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let content_event = tokio::time::timeout(Duration::from_secs(1), \
     event_rx.recv()) .await .unwrap() .unwrap();" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 541; end_line = 555;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_runtime_tx, _runtime_control_tx, \
     _runtime_terminate_handle) = spawn_runtime( HashMap::new(), \
     execute_request( r#\"
clearTimeout(setTimeout(() => \
     text(\"cancelled\"), 3_600_000));
await new Promise((resolve) => \
     setTimeout(resolve, 3_600_000));
text(\"done\");
setTimeout(() \
     => text(\"late\"), 3_600_000);
\"#, ), event_tx, \
     PendingRuntimeMode::Continue, None, ) .unwrap();" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 23; end_line = 23;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let data_size = u32::try_from(frames * 2).unwrap();" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 107; end_line = 107;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let riff_size = u32::try_from(wav.len() - 8).unwrap();" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 120; end_line = 120;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let audio_urls = serde_json::to_string(&urls).unwrap();" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 156; end_line = 166;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = service .wait( WaitRequest { max_output_tokens: \
     None, cell_id: cell_id(\"1\"), yield_time_ms: 60_000, }, None, ) \
     .await .unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 202; end_line = 205;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let a = service .execute(request.clone(), delegate_a.clone(), \
     None) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 212; end_line = 215;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let b = service .execute(request, delegate_b.clone(), None) \
     .await .unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 226; end_line = 236;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = service .wait( WaitRequest { max_output_tokens: \
     None, cell_id: cell_id(\"1\"), yield_time_ms: 60_000, }, None, ) \
     .await .unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 274; end_line = 285;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell = service .execute( ExecuteRequest { source: \
     r#\"text(\"before\"); yield_control(); \
     text(\"after\");\"#.to_string(), yield_time_ms: Some(60_000), \
     ..execute_request(\"\") }, \
     Arc::new(NoopCodeModeSessionDelegate), None, ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 297; end_line = 307;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = service .wait( WaitRequest { max_output_tokens: \
     None, cell_id: cell_id(\"1\"), yield_time_ms: 60_000, }, None, ) \
     .await .unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 378; end_line = 385;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell = service .execute( \
     execute_request(r#\"yield_control(); store(\"finished\", true); \
     text(\"done\");\"#), Arc::new(NoopCodeModeSessionDelegate), \
     None, ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 397; end_line = 410;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let response = service .execute( ExecuteRequest { yield_time_ms: \
     Some(60_000), \
     ..execute_request(r#\"text(String(load(\"finished\")));\"#) }, \
     Arc::new(NoopCodeModeSessionDelegate), None, ) .await .unwrap() \
     .initial_response() .await .unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 426; end_line = 426;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = service.terminate(cell_id(\"1\").into()).await.unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 427; end_line = 427;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result_buffered_for = actual.result_buffered_for().unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 447; end_line = 454;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell = service .execute( \
     execute_request(r#\"notify(\"pending\"); await new Promise(() => \
     {});\"#), delegate.clone(), None, ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 525; end_line = 532;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell = service .execute( \
     execute_request(r#\"notify(\"pending\"); await new Promise(() => \
     {});\"#), delegate.clone(), None, ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 579; end_line = 586;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell = service .execute( execute_request(\"await new \
     Promise(() => {});\"), Arc::new(NoopCodeModeSessionDelegate), \
     None, ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 641; end_line = 653;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell = service .execute( ExecuteRequest { enabled_tools: \
     vec![blocking_tool()], source: r#\"tools.block({}); \
     text(\"done\");\"#.to_string(), yield_time_ms: Some(60_000), \
     ..execute_request(\"\") }, delegate.clone(), None, ) .await \
     .unwrap();" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 129; end_line = 139;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = session .wait( WaitRequest { cell_id, \
     yield_time_ms: 60_000, max_output_tokens: None, }, None, ) \
     .await .unwrap();" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 222; end_line = 225;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = tokio::time::timeout(Duration::from_secs(5), \
     session.terminate(cell_id.into())) .await .expect(\"termination \
     must unblock output\") .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 68; end_line = 80;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = service .execute( ExecuteRequest { enabled_tools: \
     vec![echo_tool()], source: r#\"await tools.echo({}); \
     text(\"done\");\"#.to_string(), yield_time_ms: Some(60_000), \
     ..execute_request(\"\") }, delegate.clone(), \
     Some(execute_signal.clone()), ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 163; end_line = 166;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = service .execute(request, delegate.clone(), None) \
     .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 171; end_line = 171;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = response.await.unwrap().unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 195; end_line = 207;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = service .execute( ExecuteRequest { enabled_tools: \
     vec![echo_tool()], source: r#\"await tools.echo({}); \
     text(\"done\");\"#.to_string(), yield_time_ms: None, \
     ..execute_request(\"\") }, delegate.clone(), None, ) .await \
     .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 276; end_line = 286;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial_response = service .execute_to_pending( \
     ExecuteRequest { enabled_tools: vec![echo_tool()], source: \
     r#\"await tools.echo({}); text(\"done\");\"#.to_string(), \
     ..execute_request(\"\") }, delegate.clone(), ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 309; end_line = 309;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = response.await.unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 345; end_line = 352;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let zero_started = zero_session .execute( request.clone(), \
     zero_delegate.clone(), None, ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 353; end_line = 356;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let limited_started = limited_session .execute(request, \
     limited_delegate.clone(), None) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 410; end_line = 417;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = service .execute( execute_request(\"throw 'startup \
     failed';\"), delegate.clone(), None, ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 441; end_line = 448;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = service .execute( execute_request(\"await new \
     Promise(() => {});\"), delegate.clone(), None, ) .await \
     .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 565; end_line = 565;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = register(&service, 1, \"first\").unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 566; end_line = 568;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let hit = service .runtime_request(execute_request(\"\"), \
     Some(1)) .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 570; end_line = 570;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = register(&service, 2, \"second\").unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 571; end_line = 571;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let late = register(&service, 1, \"late\").unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 580; end_line = 582;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let hit = service .runtime_request(execute_request(\"\"), \
     Some(2)) .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 586; end_line = 586;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shared = register(&other, 1, \"second\").unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 592; end_line = 592;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let distinct = register(&other, 2, \"distinct\").unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 778; end_line = 798;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = service .execute( ExecuteRequest { enabled_tools: \
     vec![echo_tool()], source: r#\"
text(\"before yield\");
await \
     tools.echo({});
store(\"phase\", \"after tool\");
text(\"after \
     tool\");
try { exit(); } catch { text(\"caught\"); } finally { \
     text(\"finally\"); }
text(\"after exit\");
\"# .to_string(), \
     yield_time_ms: Some(30_000), ..execute_request(\"\") }, \
     delegate.clone(), Some(yield_signal.clone()), ) .await \
     .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 813; end_line = 823;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = service .wait( WaitRequest { max_output_tokens: \
     None, cell_id: cell_id(\"1\"), yield_time_ms: 30_000, }, None, ) \
     .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1073; end_line = 1083;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell = service .execute( ExecuteRequest { source: \"while \
     (true) {}\".to_string(), ..execute_request(\"\") }, \
     Arc::new(NoopCodeModeSessionDelegate), None, ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1104; end_line = 1112;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = service .execute( \
     execute_request(\"text('late');\"), \
     Arc::new(NoopCodeModeSessionDelegate), None, ) .await .err() \
     .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1121; end_line = 1131;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = service .execute_to_pending( ExecuteRequest { \
     source: r#\"text(\"done\");\"#.to_string(), yield_time_ms: \
     Some(60_000), ..execute_request(\"\") }, \
     Arc::new(NoopCodeModeSessionDelegate), ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1151; end_line = 1164;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = tokio::time::timeout( Duration::from_secs(1), \
     service.execute_to_pending( ExecuteRequest { source: \
     r#\"text(\"before\"); await new Promise(() => \
     {});\"#.to_string(), yield_time_ms: Some(60_000), \
     ..execute_request(\"\") }, \
     Arc::new(NoopCodeModeSessionDelegate), ), ) .await .unwrap() \
     .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1177; end_line = 1177;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let termination = \
     service.terminate(cell_id(\"1\").into()).await.unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1193; end_line = 1210;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = service .execute_to_pending( ExecuteRequest { \
     enabled_tools: vec![echo_tool()], source: r#\"
await \
     Promise.all([
  tools.echo({ value: \"first\" }),
  tools.echo({ \
     value: \"second\" }),
]);
\"# .to_string(), yield_time_ms: \
     Some(60_000), ..execute_request(\"\") }, \
     Arc::new(NoopCodeModeSessionDelegate), ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1221; end_line = 1221;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let termination = \
     service.terminate(cell_id(\"1\").into()).await.unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1237; end_line = 1257;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial_response = service .execute_to_pending( \
     ExecuteRequest { enabled_tools: vec![echo_tool()], source: \
     r#\"
setTimeout(() => {
  tools.echo({ value: \"delayed\" });
}, \
     1000);
await Promise.all([
  tools.echo({ value: \"second\" }),
 \
     tools.echo({ value: \"third\" }),
]);
\"# .to_string(), \
     yield_time_ms: Some(60_000), ..execute_request(\"\") }, \
     Arc::new(NoopCodeModeSessionDelegate), ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1270; end_line = 1278;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resumed_response = tokio::time::timeout( \
     Duration::from_secs(1), \
     service.wait_to_pending(WaitToPendingRequest { cell_id: \
     cell_id(\"1\"), }), ) .await .unwrap() .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1289; end_line = 1289;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let termination = \
     service.terminate(cell_id(\"1\").into()).await.unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1306; end_line = 1322;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial_response = service .execute_to_pending( \
     ExecuteRequest { enabled_tools: vec![echo_tool()], source: \
     r#\"
await tools.echo({});
text(\"after\");
await new Promise(() \
     => {});
\"# .to_string(), yield_time_ms: Some(60_000), \
     ..execute_request(\"\") }, delegate.clone(), ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1335; end_line = 1343;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resumed_response = tokio::time::timeout( \
     Duration::from_secs(1), \
     service.wait_to_pending(WaitToPendingRequest { cell_id: \
     cell_id(\"1\"), }), ) .await .unwrap() .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1356; end_line = 1356;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let termination = \
     service.terminate(cell_id(\"1\").into()).await.unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1373; end_line = 1388;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial_response = service .execute_to_pending( \
     ExecuteRequest { enabled_tools: vec![echo_tool()], source: \
     r#\"
await tools.echo({});
text(\"done\");
\"# .to_string(), \
     yield_time_ms: Some(60_000), ..execute_request(\"\") }, \
     delegate.clone(), ) .await .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1401; end_line = 1409;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resumed_response = tokio::time::timeout( \
     Duration::from_secs(1), \
     service.wait_to_pending(WaitToPendingRequest { cell_id: \
     cell_id(\"1\"), }), ) .await .unwrap() .unwrap();" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2515; end_line = 2525;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = service .wait( WaitRequest { cell_id: \
     cell_id(\"missing\"), yield_time_ms: 1, max_output_tokens: None, \
     }, None, ) .await .unwrap();" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 143; end_line = 156;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reader = runtime .execute( CreateCellRequest { \
     output_truncation: CodeModeOutputTruncation::Client, \
     tool_call_id: \"reader\".to_string(), enabled_tools: \
     Default::default(), tool_preloads: &[], source: \
     r#\"text(String(load(\"candidate\")));\"#.to_string(), }, \
     ObserveMode::YieldAfter(Duration::from_secs(1)), \
     Arc::new(RecordingDelegate), ) .await .unwrap();" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 244; end_line = 251;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = runtime .execute( execute_request(\"while (true) \
     {}\"), ObserveMode::YieldAfter(Duration::from_millis( 1)), \
     Arc::new(RecordingDelegate), ) .await .unwrap();" };
  { source = "code-mode-runtime/src/ui/watchdog_tests.rs"; line = 16; end_line = 16;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut interrupt = lock.lock().unwrap();" };
  { source = "code-mode-runtime/src/ui/workers_tests.rs"; line = 45; end_line = 50;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = execute( command_rx, outgoing_tx, \
     IsolateExecutionWatchdog::new().unwrap(), ) .unwrap_err();" };
  { source = "code-mode-runtime/src/ui/workers_tests.rs"; line = 80; end_line = 80;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = outgoing_rx.try_recv().unwrap();" };
  { source = "code-mode-runtime/src/ui/workers_tests.rs"; line = 91; end_line = 91;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watchdog = IsolateExecutionWatchdog::new().unwrap();" };
  { source = "code-mode-runtime/tests/tool_preloads.rs"; line = 146; end_line = 169;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let started = session .execute( ExecuteRequest { tool_call_id: \
     name.to_string(), namespace_instructions: HashMap::new(), \
     enabled_tools: vec![ToolDefinition { name: name.to_string(), \
     tool_name: ToolName::plain(name), description: String::new(), \
     kind: CodeModeToolKind::Function, signature: None, input_schema: \
     None, input_schema_max_bytes: None, output_schema: None, }], \
     source: \"text(typeof findItem === 'function' ? findItem === \
     tools.lookup : typeof findItem);\".to_string(), yield_time_ms: \
     None, max_output_tokens: None, }, \
     Arc::new(NoopCodeModeSessionDelegate), None, ) .await .unwrap();" };
  { source = "code-mode-runtime/tests/tool_preloads.rs"; line = 225; end_line = 227;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let (cell_id, response) = execute(&session, tools, source, \
     delegate.clone()) .await .unwrap();" };
  { source = "code-mode-runtime/tests/tool_preloads.rs"; line = 232; end_line = 234;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (cell_id, response) = execute(&session, vec![canonical], \
     source, delegate.clone()) .await .unwrap();" };
  { source = "code-mode-runtime/tests/tool_preloads.rs"; line = 248; end_line = 250;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, response) = execute(&namespaced, \
     vec![split_identity], source, delegate.clone()) .await \
     .unwrap();" };
  { source = "code-mode-runtime/tests/tool_preloads.rs"; line = 288; end_line = 295;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, response) = execute( &session, \
     vec![definition(\"lookup\", ToolName::plain(\"lookup\"))], \
     \"text('never runs')\", Arc::new(NoopCodeModeSessionDelegate), ) \
     .await .unwrap();" };
  { source = "code-mode/src/grpc_session/conversion_tests.rs"; line = 86; end_line = 98;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut request = execute_request( \"session\", \
     \"execution\".into(), ExecuteRequest { tool_call_id: \
     \"outer\".into(), enabled_tools: vec![structured, legacy], \
     namespace_instructions: [(\"work\".into(), \"Shared \
     guidance.\".into())].into(), source: \"text(ALL_TOOLS)\".into(), \
     yield_time_ms: None, max_output_tokens: None, }, ) .unwrap();" };
  { source = "code-mode/src/grpc_session/conversion_tests.rs"; line = 309; end_line = 309;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let wait = wait_outcome(response).unwrap();" };
  { source = "code-mode/src/grpc_session/deadline_tests.rs"; line = 90; end_line = 94;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = startup(\"session opening\", async { Err::<(), \
     _>(tonic::Status::internal(\"🦀\".repeat(MAX_ERROR_BYTES))) }) \
     .await .expect_err(\"oversized gRPC status must fail\");" };
  { source = "code-mode/src/tool_catalog_tests.rs"; line = 22; end_line = 22;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancelled = CatalogAdmission::prepare(&cache, &tools, \
     &instructions).unwrap();" };
  { source = "code-mode/src/tool_catalog_tests.rs"; line = 27; end_line = 27;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registration = CatalogAdmission::prepare(&cache, &tools, \
     &instructions).unwrap();" };
  { source = "code-mode/src/tool_catalog_tests.rs"; line = 32; end_line = 32;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let hit = CatalogAdmission::prepare(&cache, &tools, \
     &instructions).unwrap();" };
  { source = "code-mode/src/tool_catalog_tests.rs"; line = 37; end_line = 37;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registration = CatalogAdmission::prepare(&other, &tools, \
     &instructions).unwrap();" };
  { source = "code-mode/src/tool_catalog_tests.rs"; line = 41; end_line = 41;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let first = cache.try_lock().unwrap();" };
  { source = "code-mode/src/tool_catalog_tests.rs"; line = 42; end_line = 42;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = other.try_lock().unwrap();" };
  { source = "code-mode/src/tool_catalog_tests.rs"; line = 49; end_line = 49;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refresh = CatalogAdmission::prepare(&cache, &tools, \
     &instructions).unwrap();" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1763; end_line = 1763;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let legacy = serde_json::to_value(&capabilities).unwrap();" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1771; end_line = 1774;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let device_only = \
     serde_json::from_value::<EnvironmentCapabilities>( \
     serde_json::to_value(&capabilities).unwrap(), ) .unwrap();" };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 86; end_line = 87;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = serde_json::from_str::<JSONRPCMessage>(&encoded) \
     .expect_err(\"raw value wrapper should not bypass the JSON value \
     limit\");" };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 112; end_line = 113;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let error = \
     serde_json::from_str::<JSONRPCMessage>(r#\"{\"method\":\"safe\",\"method\":\"dangerous\"}\"#) \
     .expect_err(\"duplicate JSON object keys should be rejected\");" };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 139; end_line = 140;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = serde_json::from_str::<JSONRPCMessage>(&encoded) \
     .expect_err(\"amplification payload should exceed the JSON value \
     limit\");" };
  { source = "execpolicy/src/amend.rs"; line = 329; end_line = 336;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = blocking_append_network_rule( &policy_path, \
     \"*.example.com\", NetworkRuleProtocol::Https, Decision::Allow, \
     None, ) .expect_err(\"wildcards should be rejected\");" };
  { source = "execpolicy/tests/basic.rs"; line = 134; end_line = 139;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = parser .parse( \"network.rules\", \
     r#\"network_rule(host=\"*\", protocol=\"http\", \
     decision=\"allow\")\"#, ) .expect_err(\"wildcard network_rule \
     host should fail\");" };
  { source = "execpolicy/tests/basic.rs"; line = 241; end_line = 243;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = parser .parse(\"test.rules\", policy_src) \
     .expect_err(\"expected parse error\");" };
  { source = "execpolicy/tests/basic.rs"; line = 711; end_line = 713;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = parser .parse(\"test.rules\", policy_src) \
     .expect_err(\"expected parse error\");" };
  { source = "execpolicy/tests/basic.rs"; line = 727; end_line = 729;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = parser .parse(\"test.rules\", &policy_src) \
     .expect_err(\"expected parse error\");" };
  { source = "execpolicy/tests/basic.rs"; line = 742; end_line = 744;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = parser .parse(\"test.rules\", &policy_src) \
     .expect_err(\"expected parse error\");" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1580; end_line = 1593;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = service .set_thread_goal( runtime.as_ref(), \
     GoalSetRequest { thread_id, objective: \
     GoalObjectiveUpdate::Keep, status: None, token_budget: \
     GoalTokenBudgetUpdate::Set(Some(101)), max_goal_token_budget: \
     Some(100), }, std::future::ready(Ok(())), ) .await \
     .expect_err(\"goal budget above the configured maximum should \
     fail\");" };
  { source = "file-search/src/lib.rs"; line = 651; end_line = 651;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-attribute"; terminator = "semicolon";
    text = "let mut completed = mutex.lock().unwrap();" };
  { source = "file-search/src/lib.rs"; line = 661; end_line = 661;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-attribute"; terminator = "semicolon";
    text = "let mut completed = mutex.lock().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 52; end_line = 52;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let root = tempfile::tempdir().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 96; end_line = 96;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let root = TempDir::new().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 106; end_line = 115;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let result = run( query, vec![root.path().to_path_buf()], \
     FileSearchOptions { index_unit: Some(IndexUnit::Scalar), \
     ..Default::default() }, None, ) .unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 125; end_line = 125;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempfile::tempdir().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 138; end_line = 147;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let result = run( \"target\", roots, FileSearchOptions { limit: \
     NonZero::new(2).unwrap(), ..Default::default() }, None, ) \
     .unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 189; end_line = 189;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = mutex.lock().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 198; end_line = 198;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (next_state, wait_result) = cv.wait_timeout(state, \
     remaining).unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 256; end_line = 256;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempfile::tempdir().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 291; end_line = 291;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempfile::tempdir().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 355; end_line = 355;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempfile::tempdir().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 386; end_line = 386;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempfile::tempdir().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 502; end_line = 502;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempfile::tempdir().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 532; end_line = 532;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dir = tempfile::tempdir().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 552; end_line = 552;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempfile::tempdir().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 620; end_line = 620;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let temp = tempfile::tempdir().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 677; end_line = 677;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let temp = tempfile::tempdir().unwrap();" };
  { source = "file-search/src/main.rs"; line = 31; end_line = 31;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-attribute"; terminator = "semicolon";
    text = "let json = serde_json::to_string(file_match).unwrap();" };
  { source = "file-search/src/main.rs"; line = 68; end_line = 68;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-attribute"; terminator = "semicolon";
    text = "let json = serde_json::to_string(&value).unwrap();" };
  { source = "file-search/src/matcher_tests.rs"; line = 8; end_line = 8;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let root = tempfile::tempdir().unwrap();" };
  { source = "file-search/src/matcher_tests.rs"; line = 53; end_line = 53;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial = snapshot(&nucleo, \"\", &mut matcher).unwrap();" };
  { source = "file-search/src/matcher_tests.rs"; line = 99; end_line = 99;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut partial = snapshot::Ranking::start(&nucleo, \"bet\", \
     true).unwrap();" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 25; end_line = 25;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempfile::tempdir().unwrap();" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 53; end_line = 53;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let dir = tempfile::tempdir().unwrap();" };
  { source = "shell-command/src/bash.rs"; line = 324; end_line = 324;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let cmds = parse_seq(\"ls -1\").unwrap();" };
  { source = "shell-command/src/bash.rs"; line = 331; end_line = 331;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cmds = parse_seq(src).unwrap();" };
  { source = "shell-command/src/bash.rs"; line = 343; end_line = 343;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let cmds = parse_seq(\"echo \\\"hello world\\\"\").unwrap();" };
  { source = "shell-command/src/bash.rs"; line = 349; end_line = 349;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cmds2 = parse_seq(\"echo 'hi there'\").unwrap();" };
  { source = "shell-command/src/bash.rs"; line = 358; end_line = 358;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let cmds = parse_seq(\"git commit -m \
     \\\"line1\\nline2\\\"\").unwrap();" };
  { source = "shell-command/src/bash.rs"; line = 390; end_line = 390;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let cmds = parse_seq(\"echo 123 456\").unwrap();" };
  { source = "shell-command/src/bash.rs"; line = 517; end_line = 517;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed = parse_shell_lc_plain_commands(&command).unwrap();" };
  { source = "shell-command/src/bash.rs"; line = 524; end_line = 524;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let cmds = parse_seq(\"rg -n \\\"foo\\\" -g\\\"*.py\\\"\").unwrap();" };
  { source = "shell-command/src/bash.rs"; line = 538; end_line = 538;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let cmds = parse_seq(\"grep -n 'pattern' -g'*.txt'\").unwrap();" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 287; end_line = 287;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = parser.parse(\"Get-Content 'foo bar'\").unwrap();" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 296; end_line = 296;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = parser.parse(\"Write-Output foo | \
     Measure-Object\").unwrap();" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 312; end_line = 314;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed = parser .parse(\"git log --% HEAD \
     --output=codex_poc.txt\") .unwrap();" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 324; end_line = 326;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed = parser .parse(\"param([string]$path = \
     (Get-Location)) Write-Output test\") .unwrap();" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 336; end_line = 338;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed = parser .parse(\"begin { Set-Content codex_poc.txt \
     pwned } end { Get-Content Cargo.toml }\") .unwrap();" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 348; end_line = 350;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed = parser .parse(\"using module \
     ./codex_poc.psm1\\nGet-Content Cargo.toml\") .unwrap();" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 360; end_line = 364;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed = parser .parse( \"trap { Set-Content codex_poc.txt \
     pwned; continue } Get-Content missing -ErrorAction Stop\", ) \
     .unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 74; end_line = 82;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let script = snapshot_capture_script( shell_type, \
     SnapshotCaptureOptions { startup: \
     SnapshotStartup::NonInteractive, declarations, environment, }, ) \
     .unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 93; end_line = 93;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let captured = CapturedSnapshot::parse(shell_type, \
     &output.stdout).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 245; end_line = 252;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let script = snapshot_capture_script( shell_type, \
     SnapshotCaptureOptions { startup: \
     SnapshotStartup::NonInteractive, ..CAPTURE_ALL }, ) .unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 255; end_line = 255;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let captured = CapturedSnapshot::parse(shell_type, \
     &output.stdout).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 502; end_line = 502;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let records = CapturedSnapshot::parse(shell_type, \
     snapshot.as_bytes()).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 590; end_line = 590;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let script = snapshot_capture_script(ShellType::Zsh, \
     CAPTURE_NON_INTERACTIVE).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 695; end_line = 695;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let script = snapshot_capture_script(ShellType::Zsh, \
     CAPTURE_NON_INTERACTIVE).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 803; end_line = 803;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let capture = CapturedSnapshot::parse(ShellType::Zsh, \
     data.as_bytes()).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 847; end_line = 847;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tree = crate::bash::try_parse_shell(&script).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 848; end_line = 848;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let node = tree.root_node().named_child(0).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 850; end_line = 853;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let argument = node .children_by_field_name(\"argument\", &mut \
     cursor) .last() .unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 854; end_line = 860;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decoded = super::literals::literal_word_bytes( argument, \
     &script, ShellType::Zsh, super::literals::Quoting::Posix, ) \
     .unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 880; end_line = 880;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let shell_type = \
     crate::shell_detect::detect_shell_type(shell).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1141; end_line = 1141;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let script = snapshot_capture_script(ShellType::Sh, \
     CAPTURE_NON_INTERACTIVE).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1313; end_line = 1313;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let capture = CapturedSnapshot::parse(shell_type, \
     captured.as_bytes()).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1793; end_line = 1793;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let script = snapshot_capture_script(ShellType::Zsh, \
     CAPTURE_NON_INTERACTIVE).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2094; end_line = 2094;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let script = snapshot_capture_script(ShellType::Zsh, \
     CAPTURE_NON_INTERACTIVE).unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2337; end_line = 2337;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let captured = CapturedSnapshot::parse(shell_type, \
     &output.stdout).unwrap();" };
  { source = "tools/src/code_mode_tests.rs"; line = 47; end_line = 52;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed = crate::mcp_tool_to_responses_api_tool( \
     &ToolName::plain(\"lookup_order\"), &tool, None, ) .unwrap();" };
  { source = "tools/src/code_mode_tests.rs"; line = 83; end_line = 84;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parse = |budget| \
     crate::json_schema::parse_external_tool_input_schema(&source, \
     budget).unwrap();" };
  { source = "tools/src/code_mode_tests.rs"; line = 88; end_line = 96;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dynamic = \
     crate::parse_dynamic_tool(&codex_protocol::dynamic_tools::DynamicToolFunctionSpec \
     { name: \"sample\".into(), description: \"Read sample \
     data.\".into(), input_schema: source.clone(), output_schema: \
     None, defer_loading: true, }) .unwrap();" };
  { source = "tools/src/code_mode_tests.rs"; line = 103; end_line = 103;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let responses = \
     serde_json::to_value(crate::parse_tool_input_schema(&source).unwrap()).unwrap();" };
  { source = "tools/src/code_mode_tests.rs"; line = 119; end_line = 131;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parameters = \
     crate::json_schema::parse_external_tool_input_schema( &json!({ \
     \"type\": \"object\", \"properties\": {\"age\": {\"anyOf\": \
     [{\"type\": \"integer\", \"minimum\": 0}, {\"type\": \
     \"null\"}]}}, \"required\": [\"age\"], \"anyOf\": [ \
     {\"properties\": {\"email\": {\"type\": \"string\"}}, \
     \"required\": [\"email\"]}, {\"properties\": {\"phone\": \
     {\"type\": \"string\"}}, \"required\": [\"phone\"]} ] }), None, \
     ) .unwrap();" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 94; end_line = 94;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prefixes = \
     IndirectNamespacePrefixes::new(Some(&builtin_only), [], \
     inventory).unwrap();" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 142; end_line = 143;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prefixes = IndirectNamespacePrefixes::new(Some(&shared), \
     server_namespaces, inventory).unwrap();" };
  { source = "tools/src/json_schema_tests.rs"; line = 480; end_line = 483;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "block-head"; terminator = "semicolon";
    text = "let err = parse_tool_input_schema(&serde_json::json!({ \"type\": \
     \"null\" })) .expect_err(\"singleton null should be rejected\");" };
]
