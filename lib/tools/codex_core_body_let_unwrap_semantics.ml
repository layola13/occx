(*
   Completeness deepening round 54 (2026-12-25, tools line):
   body-level remaining panic-variant extraction let
   bindings [let <pat> = <expr>.unwrap();] /
   [.unwrap_err();] / [.expect_err(msg);] (517 occurrences
   over 16 of the 18 owning crates; see
   codex_body_let_unwrap_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies
   core 72 occurrences (test-file 66; core/tools 62,
   core/unified_exec 10)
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

let bodied_occurrences = 72

let all_occurrences : unwrap_let list = [
  { source = "core/src/tools/approvals_tests.rs"; line = 257; end_line = 257;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let local_cwd = \
     AbsolutePathBuf::try_from(std::env::temp_dir()).unwrap();" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 180; end_line = 180;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let records = records.lock().unwrap();" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 240; end_line = 240;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut message = broker.dispatch_rx.try_recv().unwrap();" };
  { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prefixes = IndirectNamespacePrefixes::new(Some(&config), [], \
     []).unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 303; end_line = 303;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let capture = recorder.begin_turn(&turn).unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 459; end_line = 459;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let direct_wire = serde_json::to_value(&compact[0]).unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 460; end_line = 460;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let code_wire = serde_json::to_value(&compact[2]).unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 526; end_line = 526;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let encoded = serde_json::to_value(&trimmed_attempt[1]).unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 907; end_line = 907;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = state.as_ref().unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 953; end_line = 953;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = state.as_ref().unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 978; end_line = 978;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = state.as_ref().unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1092; end_line = 1092;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = state.as_ref().unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1096; end_line = 1096;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let empty = state.cells.get(&cell).unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1250; end_line = 1250;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = state.as_ref().unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1513; end_line = 1513;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let capture = recorder.begin_turn(&turn).unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1568; end_line = 1568;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let output = serde_json::to_value(&history[1]).unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1585; end_line = 1585;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let capture = recorder.begin_turn(&turn).unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1654; end_line = 1654;
    pattern_kind = "mut-ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected = serde_json::to_value(&retry).unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1867; end_line = 1867;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = state.as_ref().unwrap();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2015; end_line = 2015;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = serde_json::to_value(&retry[1]).unwrap();" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 33; end_line = 33;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let permit = recorder.reserve_direct_call().unwrap();" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 82; end_line = 85;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let serialized = \
     serde_json::to_string(&codex_history::RolloutItem::ResponseItem( \
     current.clone().into(), )) .unwrap();" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 92; end_line = 92;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let encoded = serde_json::to_value(item).unwrap();" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 135; end_line = 135;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let capture = recorder.begin_turn(&turn).unwrap();" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 232; end_line = 232;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let capture = recorder.begin_turn(&turn).unwrap();" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 324; end_line = 324;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let next = recorder.begin_turn(&turn).unwrap();" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 379; end_line = 379;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let encoded = serde_json::to_value(item).unwrap();" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 523; end_line = 523;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wire_bytes = \
     serialized_json_bytes(&JsonValue::String(invalid_json.clone())).unwrap();" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 541; end_line = 541;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wire = serde_json::to_value(&item).unwrap();" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 1084; end_line = 1089;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let with_signature = handler .cached_code_mode_definitions( \
     CodeModeSchemaOptions::default(), \
     codex_code_mode::ToolCatalogFormat::Structured, ) .unwrap();" };
  { source = "core/src/tools/handlers/mod.rs"; line = 513; end_line = 521;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = normalize_and_validate_additional_permissions( false, \
     AskForApproval::OnRequest, \
     SandboxPermissions::WithAdditionalPermissions, \
     Some(network_permissions()), false, &local_context(&cwd), ) \
     .expect_err(\"fresh inline permission requests should remain \
     disabled\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3903; end_line = 3906;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metrics = MetricsClient::new( \
     MetricsConfig::in_memory(\"test\", \"core\", \"1\", \
     Default::default()).with_runtime_reader(), ) .unwrap();" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3908; end_line = 3908;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let context = Arc::get_mut(&mut turn).unwrap();" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4034; end_line = 4034;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = metrics.snapshot().unwrap();" };
  { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 121; end_line = 121;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let schema = serde_json::to_value(tool.parameters).unwrap();" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 535; end_line = 535;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let tool = McpHandler::new_agent_plugin(tool_info(name, \
     \"report\", \"Reports\")).unwrap();" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 553; end_line = 553;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prefixes = \
     router.indirect_namespace_prefixes(Some(&config)).unwrap();" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 556; end_line = 562;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let results = handler .search(\"primary report\", 1, |entry| { \
     considered += 1; budget.select(entry, &router, &prefixes) }) \
     .await .unwrap();" };
  { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 18; end_line = 21;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let info = McpHandler::new(tool_info(\"calendar\", \
     \"create_event\", \"Create events\")) .unwrap() .search_info() \
     .unwrap();" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 345; end_line = 350;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = get_command( &args, Arc::new(default_user_shell()), \
     false, ) .expect_err(\"explicit login should be rejected\");" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 53; end_line = 67;
    pattern_kind = "tuple"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut turn, _) = session .new_turn_with_sub_id( \
     \"active-turn\".to_string(), \
     crate::session::SessionSettingsUpdate { step_settings: \
     crate::session::step_settings::StepSettingsUpdate { \
     approval_policy: Some(AskForApproval::OnRequest), \
     approvals_reviewer: \
     Some(codex_config::types::ApprovalsReviewer::User), \
     ..Default::default() }, ..Default::default() }, \
     crate::session::turn_context::NewTurnContextOptions::default(), \
     ) .await .unwrap();" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 105; end_line = 118;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let approval = timeout(Duration::from_secs(5), async { loop { \
     tokio::select! { result = &mut decision => panic!(\"expected \
     pending approval, got {result:?}\"), event = events.recv() => { \
     if let EventMsg::ExecApprovalRequest(approval) = \
     event.unwrap().msg { break approval; } } } } }) .await \
     .unwrap();" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 195; end_line = 195;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let commit_permit = \
     service.session_policy_commit.acquire().await.unwrap();" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 230; end_line = 230;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let work = timing.finish().unwrap();" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 256; end_line = 256;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "block-head"; terminator = "semicolon";
    text = "let pending = service.pending_host_approvals.lock().unwrap();" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 512; end_line = 512;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let permit = source.session_policy_commit.acquire().await.unwrap();" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 630; end_line = 632;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = deferred .finish() .expect_err(\"abandoned approval \
     should fail its execution closed\");" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 934; end_line = 936;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = \
     network_approval_outcome_to_result(service.take_call_outcome(\"registration-1\").await) \
     .expect_err(\"approval denial should remain an error\");" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 952; end_line = 954;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = \
     network_approval_outcome_to_result(service.take_call_outcome(\"registration-1\").await) \
     .expect_err(\"specific approval denial should replace blocked \
     policy denial\");" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1007; end_line = 1009;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = \
     network_approval_outcome_to_result(service.take_call_outcome(\"registration-1\").await) \
     .expect_err(\"latest approval rejection should remain an \
     error\");" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1020; end_line = 1021;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = network_approval_outcome_to_result(Some(rejection)) \
     .expect_err(\"approval denial should remain an error\");" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1042; end_line = 1044;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = deferred .finish() .expect_err(\"first consumer \
     should see denial\");" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1047; end_line = 1049;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = observer .finish() .expect_err(\"second consumer \
     should reuse denial\");" };
  { source = "core/src/tools/parallel.rs"; line = 731; end_line = 731;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let registered = registry.registered_tool(&name).unwrap();" };
  { source = "core/src/tools/parallel_observation_tests.rs"; line = 33; end_line = 42;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guard = ToolCallTimingGuard::capture( Instant::now(), \
     &\"thread\", \"turn\", &call, &ToolCallSource::Direct, \
     Arc::new(ToolCallState::default()), \
     Arc::new(extensions.build()), ) .unwrap();" };
  { source = "core/src/tools/parallel_trace_tests.rs"; line = 86; end_line = 86;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let scopes = scopes.0.lock().unwrap();" };
  { source = "core/src/tools/registry_tests.rs"; line = 1038; end_line = 1041;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = result .into_response(file_backed_tool_audio) \
     .metadata .unwrap();" };
  { source = "core/src/tools/registry_tests.rs"; line = 1044; end_line = 1044;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let serialized = serde_json::to_value(&metadata).unwrap();" };
  { source = "core/src/tools/router_tests.rs"; line = 92; end_line = 92;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = router.build_tool_call(&item).unwrap().unwrap();" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 142; end_line = 144;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = prepare_proxy_capture(&cwd, &proxy, Some(\"other\")) \
     .await .expect_err(\"a proxy scoped to owner must reject \
     other\");" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 350; end_line = 358;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = attempt .env_for( command(), options(), None, None, \
     ) .await .expect_err(\"restricted-token Windows sandbox cannot \
     enforce deny-read restrictions\");" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1524; end_line = 1524;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handler = McpHandler::new_agent_plugin(info).unwrap();" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 518; end_line = 518;
    pattern_kind = "ident"; tail_kind = "unwrap_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let denied = launch.await.unwrap_err();" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 651; end_line = 653;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = write_stdin(&session, &turn, process_id, \"\", 100) \
     .await .expect_err(\"expected unknown process error\");" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 847; end_line = 847;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let entry = store.processes.get_mut(&process_id).unwrap();" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1040; end_line = 1040;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let entry = store.processes.get_mut(&process_id).unwrap();" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 648; end_line = 648;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let terminal = \
     manager.resolve_terminal(reservation.id).await.unwrap();" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 686; end_line = 686;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = write.await.unwrap();" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 738; end_line = 738;
    pattern_kind = "ident"; tail_kind = "unwrap";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let poll = manager.write_stdin(&context, \
     request(\"\")).await.unwrap();" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 198; end_line = 201;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = process .write(b\"hello\") .await \
     .expect_err(\"expected write failure\");" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 216; end_line = 219;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = process .write(b\"hello\") .await \
     .expect_err(\"expected write failure\");" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 336; end_line = 339;
    pattern_kind = "ident"; tail_kind = "expect_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = process .terminate_confirmed() .await \
     .expect_err(\"expected terminate failure\");" };
]
