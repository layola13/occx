(*
   Completeness deepening round 64 (2026-12-26, tools line): body-level
   await-chain let bindings [let x = <expr>.await.<chain>;] /
   [let x = <expr>.await?.<chain>;] (187 of 517 occurrences; see
   codex_body_let_await_chain_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies core 187 occurrences semantic 1:1
   (core 187),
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

let bodied_occurrences = 187

let all_occurrences : await_chain_let list = [
  { source = "core/src/tools/context.rs"; line = 163; end_line = 177;
    pattern_kind = "ident"; chain_kind = "raw_items";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let item_id = self .session .clone_history() .await .raw_items() \
      .rev() .find_map(|item| match item { ResponseItem::FunctionCall \
      { id, call_id, .. } | ResponseItem::CustomToolCall { id, \
      call_id, .. } if call_id == self.call_id.as_str() => { \
      id.clone() } _ => None, });" };
  { source = "core/src/tools/events.rs"; line = 668; end_line = 677;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delta = codex_apply_patch::apply_patch( \
      \"*** Begin Patch\\n*** Add File: out/dest.txt\\n+after\\n*** End Patch\", \
      &cwd, &mut stdout, &mut stderr, LOCAL_FS.as_ref(), None, ) \
      .await .expect(\"apply patch\");" };
  { source = "core/src/tools/events.rs"; line = 698; end_line = 698;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completed = \
      rx_event.recv().await.expect(\"item completed event\");" };
  { source = "core/src/tools/events.rs"; line = 712; end_line = 715;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let event = tokio::time::timeout(Duration::from_secs(1), \
      rx_event.recv()) .await .expect(\"turn diff event\") \
      .expect(\"channel open\");" };
  { source = "core/src/tools/events.rs"; line = 763; end_line = 772;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delta = codex_apply_patch::apply_patch( patch, &cwd, &mut \
      stdout, &mut stderr, LOCAL_FS.as_ref(), None, ) .await \
      .expect(\"apply patch\");" };
  { source = "core/src/tools/events.rs"; line = 793; end_line = 793;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let event = rx_event.recv().await.expect(\"turn diff event\");" };
  { source = "core/src/tools/events.rs"; line = 815; end_line = 824;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delta = codex_apply_patch::apply_patch( \
      \"*** Begin Patch\\n*** Add File: a.txt\\n+one\\n*** End Patch\", \
      &cwd, &mut stdout, &mut stderr, LOCAL_FS.as_ref(), None, ) \
      .await .expect(\"apply patch\");" };
  { source = "core/src/tools/events.rs"; line = 846; end_line = 846;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let event = rx_event.recv().await.expect(\"turn diff event\");" };
  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = lifecycle.await.expect(\"lifecycle joined\");" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 227; end_line = 231;
    pattern_kind = "ident"; chain_kind = "into_shared_annotated_items";
    context = "block-head"; terminator = "semicolon";
    text = "let history = invocation .session .clone_history() .await \
      .into_shared_annotated_items();" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 509; end_line = 509;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let raw_history_event = \
      rx.recv().await.expect(\"history raw response item event\");" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 549; end_line = 549;
    pattern_kind = "ident"; chain_kind = "clone";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let captured_call = \
      captured_call.lock().await.clone().expect(\"captured call\");" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 587; end_line = 587;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let started = rx.recv().await.expect(\"item started event\");" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 680; end_line = 680;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = rx.recv().await.expect(\"item started event\");" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 687; end_line = 687;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let begin = \
      rx.recv().await.expect(\"legacy image start event\");" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 689; end_line = 689;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completed = \
      rx.recv().await.expect(\"item completed event\");" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 696; end_line = 696;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let end = rx.recv().await.expect(\"legacy image end event\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 145; end_line = 148;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "block-head"; terminator = "semicolon";
    text = "let event = thread .next_event() .await \
      .expect(\"event stream should stay open\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 453; end_line = 456;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandler::default() .handle(invocation) \
      .await .expect(\"spawn_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 486; end_line = 489;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 492; end_line = 505;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = SpawnAgentHandler::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"spawn_agent\", \
      function_payload(json!({ \"message\": \"inspect this repo\", \
      \"agent_type\": role_name, \"fork_context\": true })), )) .await \
      .err() \
      .expect(\"fork_context should reject agent_type overrides\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 520; end_line = 523;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 575; end_line = 578;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new(config.clone())) .await \
      .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 613; end_line = 616;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 632; end_line = 643;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandler::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"spawn_agent\", \
      function_payload(json!({ \"message\": \"inspect this repo\", \
      \"service_tier\": \"default\" })), )) .await \
      .expect(\"spawn_agent should ignore a tier argument by default\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 670; end_line = 673;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 689; end_line = 700;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandler::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"spawn_agent\", \
      function_payload(json!({ \"message\": \"inspect this repo\", \
      \"model\": \"test-model-without-fast\" })), )) .await \
      .expect(\"spawn_agent should clear unsupported inherited service tier\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 745; end_line = 748;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 752; end_line = 763;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandler::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"spawn_agent\", \
      function_payload(json!({ \"message\": \"inspect this repo\", \
      \"agent_type\": role_name })), )) .await \
      .expect(\"spawn_agent should ignore the child role service tier\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 815; end_line = 818;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 829; end_line = 840;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandler::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"spawn_agent\", \
      function_payload(json!({ \"message\": \"inspect this repo\", \
      \"agent_type\": role_name })), )) .await \
      .expect(\"spawn_agent should fall back to the supported parent tier\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 872; end_line = 875;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 886; end_line = 897;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandler::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"spawn_agent\", \
      function_payload(json!({ \"message\": \"inspect this repo\", \
      \"fork_context\": true })), )) .await \
      .expect(\"full-history fork should inherit the root service tier\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 933; end_line = 936;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 949; end_line = 960;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandlerV2::default() .handle(invocation( \
      session.clone(), turn.clone(), \"spawn_agent\", \
      function_payload(json!({ \"message\": \"inspect this repo\", \
      \"task_name\": \"fork_with_tier\" })), )) .await \
      .expect(\"multi-agent v2 full-history fork should inherit the root service tier\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 964; end_line = 973;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_thread_id = session .services .local_agent_runtime \
      .resolve_agent_reference( session.thread_id, \
      &turn.session_source, result.task_name.as_str(), ) .await \
      .expect(\"spawned task name should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 992; end_line = 995;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1008; end_line = 1021;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandlerV2::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"spawn_agent\", \
      function_payload(json!({ \"message\": \"inspect this repo\", \
      \"task_name\": \"fresh_agent\", \"agent_type\": role_name, \
      \"fork_turns\": \"none\" })), )) .await \
      .expect(\"fresh agent should allow agent_type overrides\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1050; end_line = 1060;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandler::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"spawn_agent\", \
      function_payload(json!({ \"message\": \"inspect this repo\" })), \
      )) .await .expect(\"spawn_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1075; end_line = 1078;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1109; end_line = 1112;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1169; end_line = 1172;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1188; end_line = 1199;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let spawn_output = SpawnAgentHandlerV2::default() \
      .handle(invocation( session.clone(), turn.clone(), \
      \"spawn_agent\", function_payload(json!({ \"message\": \
      \"encrypted-spawn-message\", \"task_name\": \"test_process\" \
      })), )) .await .expect(\"spawn_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1206; end_line = 1216;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_thread_id = session .services .agent_control .resolve( \
      session.thread_id, turn.parent_thread_id, &turn.session_source, \
      \"test_process\", ) .await \
      .expect(\"relative path should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1242; end_line = 1245;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let world_state = session \
      .build_world_state_for_step(&step_context, true) .await \
      .expect(\"world state should build\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1283; end_line = 1286;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1296; end_line = 1309;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = SpawnAgentHandlerV2::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"spawn_agent\", \
      function_payload(json!({ \"message\": \"inspect this repo\", \
      \"task_name\": \"worker\", \"fork_context\": true })), )) .await \
      .err() .expect(\"legacy fork_context should be rejected\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1325; end_line = 1328;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1338; end_line = 1351;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = SpawnAgentHandlerV2::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"spawn_agent\", \
      function_payload(json!({ \"message\": \"inspect this repo\", \
      \"task_name\": \"worker\", \"fork_turns\": fork_turns })), )) \
      .await .err() \
      .expect(\"invalid fork_turns should be rejected\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1369; end_line = 1372;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1377; end_line = 1395;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_thread_id = session .services .local_agent_runtime \
      .control(session.session_id()) .spawn_agent_with_metadata( \
      (*turn.config).clone(), \
      vec![ResolvedUserInput::text(\"inspect this repo\".to_string())], \
      SessionSource::SubAgent(SubAgentSource::ThreadSpawn { \
      parent_thread_id: root.thread_id, depth: 1, agent_path: \
      Some(child_path.clone()), agent_nickname: None, agent_role: \
      None, }), crate::agent::types::SpawnAgentOptions::default(), ) \
      .await .expect(\"worker spawn should succeed\") .thread_id;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1443; end_line = 1446;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1451; end_line = 1469;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_thread_id = session .services .local_agent_runtime \
      .control(session.session_id()) .spawn_agent_with_metadata( \
      (*turn.config).clone(), \
      vec![ResolvedUserInput::text(\"inspect this repo\".to_string())], \
      SessionSource::SubAgent(SubAgentSource::ThreadSpawn { \
      parent_thread_id: root.thread_id, depth: 1, agent_path: \
      Some(child_path.clone()), agent_nickname: None, agent_role: \
      None, }), crate::agent::types::SpawnAgentOptions::default(), ) \
      .await .expect(\"worker spawn should succeed\") .thread_id;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1517; end_line = 1520;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1529; end_line = 1540;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let spawn_output = SpawnAgentHandlerV2::default() \
      .handle(invocation( session.clone(), turn.clone(), \
      \"spawn_agent\", function_payload(json!({ \"message\": \
      \"inspect this repo\", \"task_name\": \"worker\" })), )) .await \
      .expect(\"spawn_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1543; end_line = 1548;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker path should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1549; end_line = 1552;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_thread = manager .get_thread(agent_id) .await \
      .expect(\"child thread should exist\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1572; end_line = 1580;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = ListAgentsHandlerV2 .handle(invocation( session, \
      turn, \"list_agents\", function_payload(json!({})), )) .await \
      .expect(\"list_agents should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1614; end_line = 1617;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1668; end_line = 1678;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = ListAgentsHandlerV2 .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"list_agents\", \
      function_payload(json!({ \"path_prefix\": \"worker\" })), )) \
      .await .expect(\"list_agents should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1691; end_line = 1694;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1703; end_line = 1714;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let spawn_output = SpawnAgentHandlerV2::default() \
      .handle(invocation( session.clone(), turn.clone(), \
      \"spawn_agent\", function_payload(json!({ \"message\": \
      \"inspect this repo\", \"task_name\": \"worker\" })), )) .await \
      .expect(\"spawn_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1717; end_line = 1722;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker path should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1731; end_line = 1739;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = ListAgentsHandlerV2 .handle(invocation( session, \
      turn, \"list_agents\", function_payload(json!({})), )) .await \
      .expect(\"list_agents should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1752; end_line = 1755;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1764; end_line = 1775;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let spawn_output = SpawnAgentHandlerV2::default() \
      .handle(invocation( session.clone(), turn.clone(), \
      \"spawn_agent\", function_payload(json!({ \"message\": \
      \"inspect this repo\", \"task_name\": \"worker\" })), )) .await \
      .expect(\"spawn_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1778; end_line = 1783;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker path should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1791; end_line = 1799;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let interrupt_output = InterruptAgentHandler .handle(invocation( \
      session.clone(), turn.clone(), \"interrupt_agent\", \
      function_payload(json!({\"target\": \"worker\"})), )) .await \
      .expect(\"interrupt_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1802; end_line = 1810;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = ListAgentsHandlerV2 .handle(invocation( session, \
      turn, \"list_agents\", function_payload(json!({})), )) .await \
      .expect(\"list_agents should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1824; end_line = 1827;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1848; end_line = 1853;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1880; end_line = 1883;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1904; end_line = 1909;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1957; end_line = 1960;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1981; end_line = 1986;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1987; end_line = 1990;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread = manager .get_thread(agent_id) .await \
      .expect(\"worker thread should exist\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2069; end_line = 2105;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let notifications = timeout(Duration::from_secs(5), async { loop \
      { let notifications = manager .captured_ops() .into_iter() \
      .filter_map(|(id, op)| { (id == root.thread_id) .then_some(op) \
      .and_then(|op| match op { Op::InterAgentCommunication { \
      communication, .. } if communication.author == worker_path && \
      communication.recipient == AgentPath::root() && \
      communication.other_recipients.is_empty() && \
      !communication.trigger_turn => { Some(communication.content) } _ \
      => None, }) }) .collect::<Vec<_>>(); let first_count = \
      notifications .iter() .filter(|message| **message == \
      first_notification) .count(); let second_count = notifications \
      .iter() .filter(|message| **message == second_notification) \
      .count(); if first_count == 1 && second_count == 1 { break \
      notifications; } \
      tokio::time::sleep(Duration::from_millis(10)).await; } }) .await \
      .expect(\"parent should receive one completion notification per child turn\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2114; end_line = 2117;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2138; end_line = 2143;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2167; end_line = 2170;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2191; end_line = 2196;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2197; end_line = 2200;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread = manager .get_thread(agent_id) .await \
      .expect(\"worker thread should exist\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2247; end_line = 2250;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2260; end_line = 2271;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandlerV2::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"spawn_agent\", \
      function_payload(json!({ \"message\": \"inspect this repo\", \
      \"task_name\": \"test_process\" })), )) .await \
      .expect(\"spawn_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2286; end_line = 2289;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2331; end_line = 2334;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox_runtime = \
      core_test_support::test_codex::test_codex() \
      .build_with_auto_env(&server) .await \
      .expect(\"sandbox-capable test environment should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2414; end_line = 2417;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandler::default() .handle(invocation) \
      .await .expect(\"spawn_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2438; end_line = 2441;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_thread = manager .get_thread(agent_id) .await \
      .expect(\"spawned agent thread should exist\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2519; end_line = 2522;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandler::default() .handle(invocation) \
      .await \
      .expect(\"spawn should succeed within configured depth\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2552; end_line = 2555;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new(config.clone())) .await \
      .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2578; end_line = 2581;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SpawnAgentHandlerV2::default() .handle(invocation) \
      .await \
      .expect(\"multi-agent v2 spawn should ignore max depth\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2676; end_line = 2679;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread = manager \
      .start_thread(StartThreadOptions::new(config.clone())) .await \
      .expect(\"start thread\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2725; end_line = 2728;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread = manager \
      .start_thread(StartThreadOptions::new(config.clone())) .await \
      .expect(\"start thread\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2814; end_line = 2817;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread = manager \
      .start_thread(StartThreadOptions::new(config.clone())) .await \
      .expect(\"start thread\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2828; end_line = 2831;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = ResumeAgentHandler .handle(invocation) .await \
      .expect(\"resume_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2853; end_line = 2875;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread = manager .resume_thread_with_history( \
      config.clone(), \
      InitialHistory::Forked(vec![RolloutItem::ResponseItem( \
      ResponseItem::Message { status: None, encrypted_content: None, \
      id: None, role: \"user\".to_string(), content: \
      vec![ContentItem::InputText { text: \
      \"materialized\".to_string(), }], phase: None, \
      internal_chat_message_metadata_passthrough: None, } .into(), \
      )]), \
      AuthManager::from_auth_for_testing(CodexAuth::from_api_key(\"dummy\")), \
      None, ClientMcpExtensions::default(), ) .await \
      .expect(\"start thread\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2896; end_line = 2899;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = ResumeAgentHandler .handle(resume_invocation) \
      .await .expect(\"resume_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2912; end_line = 2915;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = SendInputHandler .handle(send_invocation) .await \
      .expect(\"send_input should succeed after resume\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3026; end_line = 3029;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3053; end_line = 3058;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3095; end_line = 3098;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = wait_task .await .expect(\"wait task should join\") \
      .expect(\"timeout-only args should be accepted in v2 mode\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3127; end_line = 3135;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = WaitAgentHandlerV2::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"wait_agent\", \
      function_payload(json!({\"timeout_ms\": 1})), )) .await \
      .expect(\"wait_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3172; end_line = 3180;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = WaitAgentHandlerV2::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"wait_agent\", \
      function_payload(json!({\"timeout_ms\": 1})), )) .await \
      .expect(\"wait_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3224; end_line = 3235;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = timeout( Duration::from_secs( 1), \
      WaitAgentHandlerV2::default().handle(invocation( session, turn, \
      \"wait_agent\", function_payload(json!({})), )), ) .await \
      .expect(\"configured default should be shorter than the test timeout\") \
      .expect(\"wait_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3264; end_line = 3275;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = timeout( Duration::from_secs( 1), \
      WaitAgentHandlerV2::default().handle(invocation( session, turn, \
      \"wait_agent\", function_payload(json!({})), )), ) .await \
      .expect(\"zero timeout should complete immediately\") \
      .expect(\"wait_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3332; end_line = 3340;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = WaitAgentHandlerV2::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"wait_agent\", \
      function_payload(json!({\"timeout_ms\": 1})), )) .await \
      .expect(\"wait_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3360; end_line = 3360;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let owned = start().await.expect(\"start owned thread\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3361; end_line = 3361;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let foreign = start().await.expect(\"start foreign thread\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3372; end_line = 3375;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = WaitAgentHandler::default() .handle(invocation) \
      .await .expect(\"wait_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3412; end_line = 3415;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread = manager \
      .start_thread(StartThreadOptions::new(config.clone())) .await \
      .expect(\"start thread\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3427; end_line = 3430;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = WaitAgentHandler::default() .handle(invocation) \
      .await .expect(\"wait_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3455; end_line = 3458;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread = manager \
      .start_thread(StartThreadOptions::new(config.clone())) .await \
      .expect(\"start thread\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3493; end_line = 3496;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread = manager \
      .start_thread(StartThreadOptions::new(config.clone())) .await \
      .expect(\"start thread\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3519; end_line = 3522;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = WaitAgentHandler::default() .handle(invocation) \
      .await .expect(\"wait_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3540; end_line = 3543;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3555; end_line = 3566;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let spawn_output = SpawnAgentHandlerV2::default() \
      .handle(invocation( session.clone(), turn.clone(), \
      \"spawn_agent\", function_payload(json!({ \"message\": \
      \"inspect this repo\", \"task_name\": \"test_process\" })), )) \
      .await .expect(\"spawn_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3569; end_line = 3574;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"test_process\") .await \
      .expect(\"relative path should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3610; end_line = 3613;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wait_output = wait_task .await \
      .expect(\"wait task should join\") \
      .expect(\"wait_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3631; end_line = 3634;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3658; end_line = 3663;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3684; end_line = 3695;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = timeout( Duration::from_millis(500), \
      WaitAgentHandlerV2::default().handle(invocation( session, turn, \
      \"wait_agent\", function_payload(json!({\"timeout_ms\": \
      10_000})), )), ) .await \
      .expect(\"already queued mail should complete wait_agent immediately\") \
      .expect(\"wait_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3713; end_line = 3716;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3742; end_line = 3747;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let worker_b_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker_b\") .await \
      .expect(\"worker_b should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3784; end_line = 3787;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = wait_task .await .expect(\"wait task should join\") \
      .expect(\"wait_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3805; end_line = 3808;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3832; end_line = 3837;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3873; end_line = 3876;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = wait_task .await .expect(\"wait task should join\") \
      .expect(\"wait_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3898; end_line = 3901;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new(config)) .await \
      .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3929; end_line = 3934;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker path should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3935; end_line = 3938;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let worker_thread = manager .get_thread(agent_id) .await \
      .expect(\"worker thread should be resident\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3953; end_line = 3958;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker/child\") .await \
      .expect(\"child path should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3960; end_line = 3968;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = InterruptAgentHandler .handle(invocation( \
      session.clone(), turn.clone(), \"interrupt_agent\", \
      function_payload(json!({\"target\": \"worker\"})), )) .await \
      .expect(\"interrupt_agent should succeed for v2 task names\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4103; end_line = 4105;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state_db = init_state_db(&config) .await \
      .expect(\"sqlite state db should initialize\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4113; end_line = 4116;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new(config.clone())) .await \
      .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4136; end_line = 4141;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = session .services .local_agent_runtime \
      .resolve_agent_reference(session.thread_id, \
      &turn.session_source, \"worker\") .await \
      .expect(\"worker path should resolve\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4142; end_line = 4145;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale_thread = manager .remove_thread(&agent_id) .await \
      .expect(\"worker thread should be loaded before removal\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4152; end_line = 4160;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = InterruptAgentHandler .handle(invocation( \
      session.clone(), turn.clone(), \"interrupt_agent\", \
      function_payload(json!({\"target\": \"worker\"})), )) .await \
      .expect(\"interrupt_agent should accept unloaded v2 task names\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4167; end_line = 4173;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let open_children = state_db \
      .list_thread_spawn_children_with_status( root.thread_id, \
      DirectionalThreadSpawnEdgeStatus::Open, ) .await \
      .expect(\"open children should load\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4175; end_line = 4181;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let closed_children = state_db \
      .list_thread_spawn_children_with_status( root.thread_id, \
      DirectionalThreadSpawnEdgeStatus::Closed, ) .await \
      .expect(\"closed children should load\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4184; end_line = 4192;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = ListAgentsHandlerV2 .handle(invocation( \
      session.clone(), turn.clone(), \"list_agents\", \
      function_payload(json!({})), )) .await \
      .expect(\"list_agents should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4204; end_line = 4207;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4219; end_line = 4228;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root_path_error = InterruptAgentHandler .handle(invocation( \
      session.clone(), turn.clone(), \"interrupt_agent\", \
      function_payload(json!({\"target\": \"/root\"})), )) .await \
      .err() .expect(\"interrupt_agent should reject the root path\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4234; end_line = 4243;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root_id_error = InterruptAgentHandler .handle(invocation( \
      session, turn, \"interrupt_agent\", \
      function_payload(json!({\"target\": \
      root.thread_id.to_string()})), )) .await .err() \
      .expect(\"interrupt_agent should reject the root thread id\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4260; end_line = 4263;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4268; end_line = 4286;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_thread_id = session .services .local_agent_runtime \
      .control(session.session_id()) .spawn_agent_with_metadata( \
      (*turn.config).clone(), \
      vec![ResolvedUserInput::text(\"inspect this repo\".to_string())], \
      SessionSource::SubAgent(SubAgentSource::ThreadSpawn { \
      parent_thread_id: root.thread_id, depth: 1, agent_path: \
      Some(child_path.clone()), agent_nickname: None, agent_role: \
      None, }), crate::agent::types::SpawnAgentOptions::default(), ) \
      .await .expect(\"worker spawn should succeed\") .thread_id;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4296; end_line = 4305;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = InterruptAgentHandler .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"interrupt_agent\", \
      function_payload(json!({\"target\": \
      child_thread_id.to_string()})), )) .await .err() \
      .expect(\"interrupt_agent should reject self-target by id\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4325; end_line = 4328;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = manager \
      .start_thread(StartThreadOptions::new((*turn.config).clone())) \
      .await .expect(\"root thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4333; end_line = 4351;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_thread_id = session .services .local_agent_runtime \
      .control(session.session_id()) .spawn_agent_with_metadata( \
      (*turn.config).clone(), \
      vec![ResolvedUserInput::text(\"inspect this repo\".to_string())], \
      SessionSource::SubAgent(SubAgentSource::ThreadSpawn { \
      parent_thread_id: root.thread_id, depth: 1, agent_path: \
      Some(child_path.clone()), agent_nickname: None, agent_role: \
      None, }), crate::agent::types::SpawnAgentOptions::default(), ) \
      .await .expect(\"worker spawn should succeed\") .thread_id;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4361; end_line = 4370;
    pattern_kind = "ident"; chain_kind = "err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err = InterruptAgentHandler .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"interrupt_agent\", \
      function_payload(json!({\"target\": child_path.to_string()})), \
      )) .await .err() \
      .expect(\"interrupt_agent should reject self-target by task name\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4385; end_line = 4388;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread = manager \
      .start_thread(StartThreadOptions::new(config.clone())) .await \
      .expect(\"start thread\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4399; end_line = 4402;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = CloseAgentHandler .handle(invocation) .await \
      .expect(\"close_agent should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4463; end_line = 4466;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parent = manager \
      .start_thread(StartThreadOptions::new(config.clone())) .await \
      .expect(\"parent thread should start\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4479; end_line = 4479;
    pattern_kind = "ident"; chain_kind = "remove";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parent_environment = \
      parent.thread.environment_selections().await.remove(0);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4487; end_line = 4495;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_spawn_output = SpawnAgentHandler::default() \
      .handle(invocation( parent_session.clone(), child_turn, \
      \"spawn_agent\", function_payload(json!({\"message\": \
      \"hello child\"})), )) .await \
      .expect(\"child spawn should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4507; end_line = 4510;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_thread = manager .get_thread(child_thread_id) .await \
      .expect(\"child thread should exist\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4512; end_line = 4520;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let grandchild_spawn_output = SpawnAgentHandler::default() \
      .handle(invocation( child_session.clone(), \
      child_session.new_default_turn().await, \"spawn_agent\", \
      function_payload(json!({\"message\": \"hello grandchild\"})), )) \
      .await .expect(\"grandchild spawn should succeed\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4532; end_line = 4540;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let close_output = CloseAgentHandler .handle(invocation( \
      parent_session.clone(), parent_session.new_default_turn().await, \
      \"close_agent\", function_payload(json!({\"target\": \
      child_thread_id.to_string()})), )) .await \
      .expect(\"close_agent should close the child subtree\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4558; end_line = 4566;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_resume_output = ResumeAgentHandler .handle(invocation( \
      parent_session.clone(), parent_session.new_default_turn().await, \
      \"resume_agent\", function_payload(json!({\"id\": \
      child_thread_id.to_string()})), )) .await \
      .expect(\"resume_agent should reopen the child subtree\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4594; end_line = 4602;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let close_again_output = CloseAgentHandler .handle(invocation( \
      parent_session.clone(), parent_session.new_default_turn().await, \
      \"close_agent\", function_payload(json!({\"target\": \
      child_thread_id.to_string()})), )) .await \
      .expect(\"close_agent should be repeatable for the child subtree\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4631; end_line = 4639;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parent_resume_output = ResumeAgentHandler \
      .handle(invocation( parent_session.clone(), \
      parent_session.new_default_turn().await, \"resume_agent\", \
      function_payload(json!({\"id\": parent_thread_id.to_string()})), \
      )) .await \
      .expect(\"resume_agent should reopen the parent thread\");" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 147; end_line = 147;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = \
      events.recv().await.expect(\"request_user_input event\");" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 173; end_line = 176;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = request .await \
      .expect(\"request_user_input handler task should finish\") \
      .expect(\"request_user_input handler should succeed\");" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 270; end_line = 270;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = \
      events.recv().await.expect(\"request_user_input event\");" };
  { source = "core/src/tools/network_approval.rs"; line = 1382; end_line = 1392;
    pattern_kind = "ident"; chain_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let network_proxy = environment .environment() .info() .await \
      .map_err(|err| { \
      ToolError::Codex(CodexErr::Io(io::Error::other(format!( \
      \"failed to query exec-server capabilities: {err}\" )))) })? \
      .capabilities .network_proxy();" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 451; end_line = 457;
    pattern_kind = "mut-ident"; chain_kind = "iter";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut copied = seeded .session_approved_hosts .lock() .await \
      .iter() .cloned() .collect::<Vec<_>>();" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 620; end_line = 624;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decisions = timeout(Duration::from_secs(1), async { \
      tokio::join!(first_waiter, second_waiter) }) .await \
      .expect(\"coalesced waiters should fail closed when their owner is dropped\");" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 847; end_line = 850;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attributed = service .resolve_request_attribution(&request) \
      .await .expect(\"tagged request should resolve\");" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 862; end_line = 868;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let untagged = service \
      .resolve_request_attribution(&NetworkPolicyRequest { \
      execution_id: None, ..request }) .await \
      .expect(\"untagged request can use current settings\");" };
  { source = "core/src/tools/registry_tests.rs"; line = 403; end_line = 406;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = registry .dispatch_any_with_state(invocation, \
      Some(Arc::clone(&state))) .await \
      .expect(\"external tool succeeds\");" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 135; end_line = 141;
    pattern_kind = "ident"; chain_kind = "for_execution";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let proxy = test_network_proxy().await?.for_execution( \
      \"owner\", \"capture\", \"test-token\".into(), None, None, )?;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 235; end_line = 246;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec_request = attempt .env_for( command, options, \
      managed_network_for_sandbox_permissions( Some(&proxy), \
      SandboxPermissions::RequireEscalated, ), None, ) .await \
      .expect(\"prepare exec request\");" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 332; end_line = 340;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = attempt .env_for( command(), options(), None, \
      None, ) .await \
      .expect(\"prepare elevated Windows sandbox request\");" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 422; end_line = 428;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = prepare( &attempt, Some(managed_network.clone()), \
      None, ) .await .expect(\"prepare remote exec request\");" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 459; end_line = 465;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let escalated_request = prepare( &attempt, \
      Some(managed_network.clone()), None, ) .await \
      .expect(\"prepare approved escalation with retained sandbox restrictions\");" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 480; end_line = 486;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = prepare( &attempt, None, \
      Some(RemoteNetworkProxyLaunchConfig::new(disabled_proxy)), ) \
      .await \
      .expect(\"prepare remote command with a controller-only proxy\");" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 491; end_line = 497;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = prepare( &attempt, Some(managed_network.clone()), \
      None, ) .await \
      .expect(\"prepare unsandboxed remote exec request\");" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 217; end_line = 217;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = \
      rx_event.recv().await.expect(\"receive output delta\");" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 394; end_line = 394;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = rx_event.recv().await.expect(\"command end event\");" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 745; end_line = 748;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let terminated = tokio::time::timeout(Duration::from_secs(2), \
      terminate_task) .await .expect(\"terminate should finish\") \
      .expect(\"terminate task should not panic\");" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 823; end_line = 829;
    pattern_kind = "ident"; chain_kind = "field:processes";
    context = "block-head"; terminator = "semicolon";
    text = "let poll_started = manager .process_store .lock() .await \
      .processes .get(&process_id) .is_some_and(|entry| \
      entry.last_used != last_used);" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 862; end_line = 865;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = tokio::time::timeout(Duration::from_secs(2), \
      poll_task) .await .expect(\"poll should finish\") \
      .expect(\"poll task should not panic\")?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 994; end_line = 1000;
    pattern_kind = "ident"; chain_kind = "to_bytes_with_omission_marker";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let collected = \
      UnifiedExecProcessManager::collect_output_until_deadline( \
      process.output_handles(), None, Instant::now() + \
      Duration::from_millis(2_500), ) .await \
      .to_bytes_with_omission_marker();" };
  { source = "core/src/unified_exec/process.rs"; line = 458; end_line = 458;
    pattern_kind = "ident"; chain_kind = "ok";
    context = "block-head"; terminator = "semicolon";
    text = "let exit_code = exit_rx.await.ok();" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; chain_kind = "field:id";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = manager.reserve_process_id().await.id;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 58; end_line = 58;
    pattern_kind = "ident"; chain_kind = "field:id";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = manager.reserve_process_id().await.id;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 78; end_line = 78;
    pattern_kind = "ident"; chain_kind = "field:id";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = manager.reserve_process_id().await.id;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 806; end_line = 809;
    pattern_kind = "ident"; chain_kind = "expect";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = tokio::time::timeout(Duration::from_secs(1), \
      rx_event.recv()) .await \
      .expect(\"timed out waiting for failed command execution item\") \
      .expect(\"event channel closed\");" };
]
