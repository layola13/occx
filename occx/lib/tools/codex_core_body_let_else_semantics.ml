(* Completeness deepening round 40 (2026-12-25, tools
   line): body-level Option/Result constructor
   let-else bindings [let Some/Ok/Err(..) = .. else
   { .. };] (482 occurrences over the 18 owning
   crates; see codex_body_let_else_semantics for the
   census definition, the 64,250 primary-lens total
   and the shared semantic core).  This module bodies
   the core share: 123 occurrences
   (test-file 35; core/src/tools 116, core/src/unified_exec 7) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   ([Some]/[Ok]/[Err]), context (what immediately
   precedes the binding), terminator ([;] throughout)
   and binding text verbatim with whitespace outside
   string literals collapsed (line comments dropped
   where collapsing would let them swallow code), in
   source order.  ococ
   overlap: none (OCaml has no Rust let-else surface;
   its refutable bindings go through [match] and
   exceptions); registered only, no replacement. *)

open Codex_body_let_else_semantics

let bodied_occurrences = 123

let all_occurrences : let_else list = [
  { source = "core/src/tools/code_mode/delegate.rs"; line = 228; end_line = 230;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(message) = message else { break; };" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 279; end_line = 286;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(step_context) = step_context .upgrade() .filter(|_| \
      !cancellation_token.is_cancelled()) else { let _ = response_tx \
      .send(Err(\"code mode nested tool call cancelled\".to_string())); \
      continue; };" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 185; end_line = 187;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(session) = self.session.get() else { return; };" };
  { source = "core/src/tools/code_mode/output.rs"; line = 56; end_line = 58;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(host_duration) = self.host_duration else { return; };" };
  { source = "core/src/tools/code_mode/telemetry.rs"; line = 72; end_line = 74;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Ok(code_mode_host_duration_ns) = \
      u64::try_from(duration.as_nanos()) else { return; };" };
  { source = "core/src/tools/code_mode/telemetry.rs"; line = 145; end_line = 147;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(outcome) = self.interruption.take() else { return; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 214; end_line = 219;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(calls) = item .executed_tool_call_metadata() \
      .and_then(|metadata| metadata.executed_tool_calls.as_deref()) \
      else { continue; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 413; end_line = 415;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((id, pending_calls)) = finished_cell else { break; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 607; end_line = 609;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = state.as_mut() else { return; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 612; end_line = 614;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(metadata) = original.executed_tool_call_metadata() else \
      { continue; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 615; end_line = 617;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(origin) = metadata.cell_id.as_deref() else { continue; \
      };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 618; end_line = 624;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(calls) = metadata .executed_tool_calls .as_deref() \
      .filter(|calls| !calls.is_empty()) else { continue; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 692; end_line = 705;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((mut call, permit)) = prepared else { if \
      self.captures_result_bodies && let Some(state) = \
      self.lock_state().as_mut() && state.body_turn.strong_count() != \
      0 && let Some(id) = output_call_id(item).and_then(|id| \
      state.output_cells.get(id)) && let Some(cell) = \
      state.cells.get_mut(id) && cell.truncated_metadata_binding_valid \
      { crate::session::assign_missing_item_id(item, context_ids); \
      cell.output_item_id = item.id().cloned(); } return; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 707; end_line = 709;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = state.as_mut() else { return; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 767; end_line = 769;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(call_id) = input_call_id(item) else { return; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 771; end_line = 773;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = state.as_mut() else { return; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 789; end_line = 795;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(turn) = self .lock_state() .as_ref() .map(|state| \
      state.body_turn.clone()) else { return; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 816; end_line = 818;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = state.as_mut() else { return; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 875; end_line = 877;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = state.as_mut() else { return; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 945; end_line = 947;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = state.as_mut() else { return false; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 987; end_line = 989;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((retained, index)) = candidates.next() else { return \
      false; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 1004; end_line = 1006;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = state.as_mut() else { return; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 1015; end_line = 1017;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = state.as_mut() else { return; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 1048; end_line = 1050;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = state.as_mut() else { return; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 1133; end_line = 1135;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(call_id) = input_call_id(call) else { return false; };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 136; end_line = 140;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = state.as_mut() else { \
      clear_direct_call_metadata(items); return; };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 233; end_line = 235;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(call_id) = output_call_id(item) else { continue; };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 251; end_line = 253;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((cell_id, origin, previously_retained)) = binding else \
      { continue; };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 326; end_line = 328;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(call_id) = output_call_id(item) else { continue; };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 468; end_line = 470;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(call_id) = output_call_id(item) else { continue; };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 472; end_line = 474;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(retained) = state.retained_calls.get_mut(&key) else { \
      continue; };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 530; end_line = 532;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(call_id) = output_call_id(item) else { continue; };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 542; end_line = 542;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(retained) = retained else { continue };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 36; end_line = 38;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = state.as_mut() else { return false; };" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 474; end_line = 490;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(prepared) = prepare_intercepted_patch( command, cwd, \
      turn_environment, &mut tool_ctx, \
      PreToolUseContextPolicy::Publish, ) .await .map_err(|error| \
      match error { FunctionCallError::RespondToModel(message) => { \
      FunctionCallError::FailedBeforeExecution(message) } error => \
      error, })? else { return Ok(None); };" };
  { source = "core/src/tools/handlers/config.rs"; line = 314; end_line = 321;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(proposal) = proposal else { return \
      Ok(boxed_tool_output(JsonToolOutput::new(json!({ \
      \"reasoning_effort\": target.current.effective_reasoning_effort(), \
      \"supported_reasoning_efforts\": model.supported_reasoning_levels, \
      \"max_concurrent_subagents\": target.subagent_limit, \"updatable\": \
      updatable, })))); };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 528; end_line = 530;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(Value::Array(content)) = output.remove(\"content\") else \
      { return; };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 632; end_line = 635;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(cell_id) = cell_id else { \
      evidence.record_direct_images(&tool_name, &invocation.call_id, \
      items); return; };" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 123; end_line = 128;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(server) = server else { return Ok(ToolEnvironments::Mcp \
      { server: None, owner: None, }); };" };
  { source = "core/src/tools/handlers/mod.rs"; line = 261; end_line = 266;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(additional_permissions) = additional_permissions else { \
      return Err( \
      \"missing `additional_permissions`; provide at least one of `network` or `file_system` when using `with_additional_permissions`\" \
      .to_string(), ); };" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 131; end_line = 135;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(ResponsesApiNamespaceTool::Function(ResponsesApiTool { \
      parameters, .. })) = namespace.tools.first() else { \
      panic!(\"spawn_agent should be a namespace function tool\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 262; end_line = 264;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = \
      SpawnAgentHandler::default().handle(invocation).await else { \
      panic!(\"payload should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 282; end_line = 284;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = \
      SpawnAgentHandler::default().handle(invocation).await else { \
      panic!(\"empty message should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 308; end_line = 310;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = \
      SpawnAgentHandler::default().handle(invocation).await else { \
      panic!(\"ambiguous attachment should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 331; end_line = 333;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = \
      SpawnAgentHandler::default().handle(invocation).await else { \
      panic!(\"message+items should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 363; end_line = 373;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = SpawnAgentHandler::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"spawn_agent\", \
      function_payload(json!({\"message\": \"inspect this repo\"})), )) \
      .await else { \
      panic!(\"spawn_agent should respect the thread limit\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1096; end_line = 1098;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = \
      SpawnAgentHandlerV2::default().handle(invocation).await else { \
      panic!(\"missing task_name should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1132; end_line = 1134;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = \
      SpawnAgentHandlerV2::default().handle(invocation).await else { \
      panic!(\"legacy items field should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1150; end_line = 1152;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = \
      SpawnAgentHandler::default().handle(invocation).await else { \
      panic!(\"spawn should fail without a manager\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1479; end_line = 1492;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = FollowupTaskHandlerV2 .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"followup_task\", \
      function_payload(json!({ \"target\": \"/root\", \"message\": \
      \"run this\", })), )) .await else { \
      panic!(\"followup_task should reject the root target\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1867; end_line = 1869;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = SendMessageHandlerV2.handle(invocation).await \
      else { panic!(\"legacy items field should be rejected in v2\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1922; end_line = 1924;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = SendMessageHandlerV2.handle(invocation).await \
      else { \
      panic!(\"send_message interrupt parameter should be rejected\"); \
      };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2154; end_line = 2156;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = FollowupTaskHandlerV2.handle(invocation).await \
      else { panic!(\"legacy items field should be rejected in v2\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2308; end_line = 2310;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = \
      SpawnAgentHandlerV2::default().handle(invocation).await else { \
      panic!(\"invalid agent name should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2479; end_line = 2481;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = \
      SpawnAgentHandler::default().handle(invocation).await else { \
      panic!(\"spawn should fail when depth limit exceeded\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2599; end_line = 2601;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = SendInputHandler.handle(invocation).await else { \
      panic!(\"empty message should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2621; end_line = 2623;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = SendInputHandler.handle(invocation).await else { \
      panic!(\"message+items should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2641; end_line = 2643;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = SendInputHandler.handle(invocation).await else { \
      panic!(\"invalid id should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2662; end_line = 2664;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = SendInputHandler.handle(invocation).await else { \
      panic!(\"missing agent should be reported\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2779; end_line = 2781;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = ResumeAgentHandler.handle(invocation).await else \
      { panic!(\"invalid id should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2800; end_line = 2802;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = ResumeAgentHandler.handle(invocation).await else \
      { panic!(\"missing agent should be reported\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2954; end_line = 2956;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = ResumeAgentHandler.handle(invocation).await else \
      { panic!(\"resume should fail when depth limit exceeded\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2977; end_line = 2979;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = \
      WaitAgentHandler::default().handle(invocation).await else { \
      panic!(\"non-positive timeout should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2995; end_line = 2997;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = \
      WaitAgentHandler::default().handle(invocation).await else { \
      panic!(\"invalid id should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3013; end_line = 3015;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = \
      WaitAgentHandler::default().handle(invocation).await else { \
      panic!(\"empty ids should be rejected\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3302; end_line = 3312;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = WaitAgentHandlerV2::default() .handle(invocation( \
      Arc::new(session), Arc::new(turn), \"wait_agent\", \
      function_payload(json!({\"timeout_ms\": 500})), )) .await else { \
      panic!(\"timeout above configured maximum should be rejected\"); \
      };" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 191; end_line = 196;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(file_system) = arguments \
      .pointer_mut(\"/permissions/file_system\") \
      .and_then(Value::as_object_mut) else { return Ok(()); };" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 244; end_line = 246;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(path) = value.as_str() else { return Ok(()); };" };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 68; end_line = 70;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = result else { \
      panic!(\"restricted request_plugin_install should fail\"); };" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 66; end_line = 68;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(err) = result else { \
      panic!(\"restricted request_user_input should fail\"); };" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 330; end_line = 339;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(tool_name) = router .code_mode_tool_names() .get(&name) \
      .filter(|tool_name| { \
      (*tool_name).clone().with_default_namespace() == candidate_name \
      }) else { continue; };" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 340; end_line = 342;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(tool) = router.registered_tool(tool_name) else { \
      continue; };" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 350; end_line = 354;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(definition) = definitions.iter().find(|definition| { \
      definition.tool_name.clone().with_default_namespace() == \
      candidate_name }) else { continue; };" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 258; end_line = 263;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(remote_shell) = turn_environment.shell.as_ref() else { \
      return Err(FunctionCallError::RespondToModel(format!( \
      \"environment `{}` does not report a shell\", \
      turn_environment.selection.environment_id ))); };" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 382; end_line = 386;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(FunctionCallError::RespondToModel(message)) = \
      ExecCommandHandler::default().handle(invocation).await else { \
      panic!(\"expected login-shell rejection\"); };" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 472; end_line = 474;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(FunctionCallError::FailedBeforeExecution(message)) = \
      response else { \
      panic!(\"raw patch should stop before remote execution\"); };" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 424; end_line = 426;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(FunctionCallError::RespondToModel(message)) = result \
      else { panic!(\"expected sandboxed filesystem error\"); };" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 455; end_line = 457;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(FunctionCallError::RespondToModel(message)) = result \
      else { panic!(\"expected unsupported detail error\"); };" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 533; end_line = 535;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(FunctionCallError::RespondToModel(message)) = result \
      else { panic!(\"expected invalid image error\"); };" };
  { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 135; end_line = 139;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(selected) = \
      step_context.environments.get(&environment_id) else { return \
      Err(FunctionCallError::RespondToModel(format!( \
      \"environment `{environment_id}` is neither ready nor starting\" \
      ))); };" };
  { source = "core/src/tools/metadata_metrics.rs"; line = 26; end_line = 28;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(metrics) = metrics else { return; };" };
  { source = "core/src/tools/network_approval.rs"; line = 411; end_line = 414;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(permit) = Arc::clone(queue).acquire_owned().await else { \
      return ApprovalResolution::user(ReviewDecision::Approved); };" };
  { source = "core/src/tools/network_approval.rs"; line = 525; end_line = 528;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(_commit_permit) = \
      self.session_policy_commit.acquire().await else { \
      other.session_approved_hosts.lock().await.clear(); return; };" };
  { source = "core/src/tools/network_approval.rs"; line = 663; end_line = 665;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(_commit_permit) = \
      self.session_policy_commit.try_acquire() else { return false; };" };
  { source = "core/src/tools/network_approval.rs"; line = 676; end_line = 678;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(_commit_permit) = \
      self.session_policy_commit.acquire().await else { return \
      Some(NetworkDecision::deny(REASON_NOT_ALLOWED)); };" };
  { source = "core/src/tools/network_approval.rs"; line = 727; end_line = 729;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(call) = \
      calls.active_calls.get(registration_id).cloned() else { return; \
      };" };
  { source = "core/src/tools/network_approval.rs"; line = 742; end_line = 744;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(message) = denied_network_policy_message(&blocked) else \
      { return; };" };
  { source = "core/src/tools/network_approval.rs"; line = 751; end_line = 753;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(owner_call) = owner_call else { return; };" };
  { source = "core/src/tools/network_approval.rs"; line = 780; end_line = 787;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(NetworkRequestAttribution { owner_call, environment_id: \
      active_environment_id, reviewed_action_root_turn_id, }) = \
      self.resolve_request_attribution(&request).await else { return \
      NetworkDecision::deny(REASON_NOT_ALLOWED); };" };
  { source = "core/src/tools/network_approval.rs"; line = 795; end_line = 802;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(environment_id) = active_environment_id.or_else(|| { \
      active_turn .as_ref() .and_then(|(_, _, environments, _)| \
      environments.resolve_env(/*target*/ None).ok()) \
      .map(|environment| environment.selection.environment_id.clone()) \
      }) else { return NetworkDecision::deny(REASON_NOT_ALLOWED); };" };
  { source = "core/src/tools/network_approval.rs"; line = 814; end_line = 820;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((turn_context, settings, active_environments, \
      strict_auto_review)) = active_turn else { if let \
      Some(owner_call) = owner_call.as_ref() { \
      self.record_call_outcome(&owner_call.registration_id, \
      policy_denial_message); } return \
      NetworkDecision::deny(REASON_NOT_ALLOWED); };" };
  { source = "core/src/tools/network_approval.rs"; line = 958; end_line = 965;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(result) = owner_call .cancellation_token \
      .run_until_cancelled(approval) .await else { \
      pending_owner.complete(PendingApprovalDecision::Deny); return \
      NetworkDecision::deny(REASON_NOT_ALLOWED); };" };
  { source = "core/src/tools/network_approval.rs"; line = 1035; end_line = 1038;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(permit) = self.session_policy_commit.acquire().await else \
      { pending_owner.complete(PendingApprovalDecision::Deny); return \
      NetworkDecision::deny(REASON_NOT_ALLOWED); };" };
  { source = "core/src/tools/network_approval.rs"; line = 1192; end_line = 1194;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(session) = \
      network_policy_decider_session.read().await.upgrade() else { \
      return NetworkDecision::ask(\"not_allowed\"); };" };
  { source = "core/src/tools/network_approval.rs"; line = 1235; end_line = 1248;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(proxy) = execution_network_proxy( session, turn, \
      environment, network, &environment_id, &permission_profile, \
      network_policy.as_ref(), &registration_id, \
      fallback_policy_decider, )? else { return Ok(None); };" };
  { source = "core/src/tools/network_approval.rs"; line = 1428; end_line = 1430;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(deferred) = deferred else { return Ok(()); };" };
  { source = "core/src/tools/orchestrator.rs"; line = 98; end_line = 100;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(network_approval) = network_approval else { return \
      (run_result, None); };" };
  { source = "core/src/tools/registry.rs"; line = 726; end_line = 728;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(namespace) = &name.namespace else { continue; };" };
  { source = "core/src/tools/registry.rs"; line = 1270; end_line = 1272;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(payload) = tool.pre_tool_use_payload(invocation) else { \
      return Ok(()); };" };
  { source = "core/src/tools/registry.rs"; line = 1316; end_line = 1318;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(payload) = payload else { return Ok(None); };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 133; end_line = 139;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(path_dir) = InstallContext::current() .package_layout \
      .as_ref() .and_then(|package_layout| \
      package_layout.path_dir.as_ref()) else { return; };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 298; end_line = 300;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(snapshot) = shell_snapshot else { return \
      command.to_vec(); };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 630; end_line = 632;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(first) = chars.next() else { return false; };" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 604; end_line = 608;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((program, args)) = command.split_first() else { return \
      Err(ToolError::Rejected( \
      \"missing command line for PTY\".to_string(), )); };" };
  { source = "core/src/tools/spec_plan.rs"; line = 331; end_line = 336;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(server) = catalog.server(tool.server_key()) else { if \
      encrypted { registry.remove(&tool_name); } continue; };" };
  { source = "core/src/tools/spec_plan.rs"; line = 401; end_line = 403;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(omitted_exposures) = \
      omitted_exposures_by_tool.get(&tool_name) else { continue; };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1527; end_line = 1529;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(environment) = environments.next() else { return false; \
      };" };
  { source = "core/src/tools/spec_plan.rs"; line = 2136; end_line = 2142;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(handler) = DynamicToolHandler::new(tool) else { \
      tracing::error!( \
      \"Failed to convert dynamic tool {:?} to OpenAI tool\", tool.name \
      ); continue; };" };
  { source = "core/src/tools/spec_plan.rs"; line = 2148; end_line = 2156;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(handler) = \
      DynamicToolHandler::new_in_namespace(namespace, tool) else { \
      tracing::error!( \
      \"Failed to convert dynamic tool {:?}.{:?} to OpenAI tool\", \
      namespace.name, tool.name ); continue; };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2000; end_line = 2006;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(namespaces) = plan.tool_namespaces_info else { assert!( \
      !enabled || !use_responses_lite, \
      \"opted-in Responses Lite planning should return namespaces\" ); \
      continue; };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3252; end_line = 3261;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(ResponsesApiNamespaceTool::Function(spawn_agent)) = \
      namespace.tools.iter().find(|tool| { matches!( tool, \
      ResponsesApiNamespaceTool::Function(tool) if tool.name == \
      \"spawn_agent\" ) }) else { \
      panic!(\"expected v1 spawn_agent function\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3315; end_line = 3324;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(ResponsesApiNamespaceTool::Function(spawn_agent)) = \
      namespace.tools.iter().find(|tool| { matches!( tool, \
      ResponsesApiNamespaceTool::Function(tool) if tool.name == \
      \"spawn_agent\" ) }) else { \
      panic!(\"expected spawn_agent in {MULTI_AGENT_V2_NAMESPACE} namespace\"); \
      };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3374; end_line = 3381;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(ResponsesApiNamespaceTool::Function(tool)) = \
      namespace.tools.iter().find(|tool| { matches!( tool, \
      ResponsesApiNamespaceTool::Function(tool) if tool.name == \
      tool_name ) }) else { \
      panic!(\"expected {tool_name} in {MULTI_AGENT_V2_NAMESPACE} namespace\"); \
      };" };
  { source = "core/src/tools/tool_dispatch_trace.rs"; line = 46; end_line = 53;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(result_payload) = tool_dispatch_result( invocation, \
      &result.call_id, &result.payload, result.result.as_ref(), ) else \
      { return; };" };
  { source = "core/src/tools/user_messaging.rs"; line = 64; end_line = 66;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(message) = \
      SendMessageToUserAsyncHandler::parse_message(&invocation.payload) \
      else { return; };" };
  { source = "core/src/tools/user_messaging.rs"; line = 128; end_line = 130;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(text) = tool_input.get(\"text\").and_then(Value::as_str) \
      else { return; };" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 284; end_line = 286;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(remaining) = remaining_deltas.checked_sub(1) else { \
      return false; };" };
  { source = "core/src/unified_exec/process.rs"; line = 614; end_line = 616;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(event) = event else { continue; };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1254; end_line = 1260;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(entry) = store .processes .get_mut(&process_id) \
      .filter(|entry| Arc::ptr_eq(&entry.process, expected_process)) \
      else { return ProcessStatus::Unknown; };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1282; end_line = 1284;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(entry) = store.processes.remove(&process_id) else { \
      return ProcessStatus::Unknown; };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1966; end_line = 1968;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(entry) = store.processes.get(&process_id) else { return \
      false; };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1981; end_line = 1983;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(entry) = store.processes.get(&process_id) else { return \
      true; };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1990; end_line = 1992;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(entry) = store.processes.remove(&process_id) else { \
      return false; };" }
]
