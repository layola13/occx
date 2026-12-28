(*
   Completeness deepening round 63 (2026-12-26, tools line): body-level
   plain-identifier await let bindings with a receiver expression
   [let x = <recv>.<method>(<args>).await;] /
   [let x = <Path>::<fn>(<args>).await;] / [let x = <place>.await;]
   (125 of 757 occurrences; see
   codex_body_let_await_receiver_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies core 125 (core/tools 93, core/unified_exec 32) occurrences semantic 1:1,
   each occurrence a record of source, line, end_line, pattern_kind
   ([ident]), await_kind ([method-call] / [path-call] / [place] /
   [paren-callee]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments dropped
   where collapsing would let them swallow code), in source order.
   ococ overlap: OCaml binds a synchronously produced value with no
   [.await] suspension point; registered only, no replacement.
*)


open Codex_body_let_await_receiver_semantics

let bodied_occurrences = 125

let all_occurrences : await_receiver_let list = [
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 257; end_line = 257;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = response_rx.await;" };
  { source = "core/src/tools/code_mode/execute_handler.rs"; line = 255; end_line = 255;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let originating_call = invocation.originating_call().await;" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 446; end_line = 446;
    pattern_kind = "ident"; await_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let output = result.await?;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 697; end_line = 697;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale_owner = session.get_config().await;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 755; end_line = 755;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let current_config = session.get_config().await;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 813; end_line = 813;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current_config = session.get_config().await;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 844; end_line = 844;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let current_config = session.get_config().await;" };
  { source = "core/src/tools/handlers/get_context_remaining.rs"; line = 93; end_line = 97;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let token_status = \
      crate::session::context_window::context_window_token_status( \
      invocation.session.as_ref(), \
      invocation.step_context.turn.as_ref(), ) .await;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 254; end_line = 257;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let prepared_mcp_call = invocation .session \
      .prepare_mcp_call(&self.definition.tool_info) .await;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 280; end_line = 280;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let originating_call = invocation.originating_call().await;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 360; end_line = 381;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = Box::pin(handle_mcp_tool_call( \
      Arc::clone(&session), &step_context, &cancellation_token, \
      &call_id, originating_call, &self.definition.tool_info, \
      prepared_mcp_call, conversation_history, self.hook_tool_name(), \
      tool_name, &source, payload, encrypted_call, |call, raw| { \
      result_capture = capture.and_then(|capture| { \
      capture.record(raw, |session_auth| \
      call.permits_result_body(session_auth)) }); }, )) .await;" };
  { source = "core/src/tools/handlers/mcp_resource/list_mcp_resource_templates.rs"; line = 106; end_line = 110;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let templates = mcp .list_all_resource_templates(|server_key| { \
      model_can_access_mcp_server(turn.as_ref(), server_key.name()) }) \
      .await;" };
  { source = "core/src/tools/handlers/mcp_resource/list_mcp_resources.rs"; line = 100; end_line = 104;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resources = mcp .list_all_resources(|server_key| { \
      model_can_access_mcp_server(turn.as_ref(), server_key.name()) }) \
      .await;" };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 87; end_line = 87;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = \
      local_agent_control.close_unloaded_agent(agent_id).await;" };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 95; end_line = 95;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = local_agent_control.close_agent(agent_id).await;" };
  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 91; end_line = 105;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = async { let config = \
      build_agent_resume_config(&turn).map_err(FunctionCallError::RespondToModel)?; \
      let source = thread_spawn_source( session.thread_id(), \
      &turn.session_source, child_depth, None, None, )?; \
      local_agent_control .resume_agent(config, receiver_thread_id, \
      source) .await .map_err(|err| \
      collab_agent_error(receiver_thread_id, err)) } .await;" };
  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 109; end_line = 121;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = local_agent_control .send_input_to_thread( &thread, \
      resolved_items, crate::TurnStartOptions { parent_turn_id: \
      Some(turn.sub_id.clone()), root_turn_id: \
      turn.turn_metadata_state.root_turn_id(), turn_trigger: \
      turn.turn_metadata_state.current_turn_trigger(), \
      cyber_access_program: explicit_program_for_agent(&turn), \
      ..Default::default() }, ) .await;" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 74; end_line = 76;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let thread = local_agent_control \
      .owned_live_thread(*receiver_thread_id) .await;" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 134; end_line = 143;
    pattern_kind = "ident"; await_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let subscription = async { let mut updates = \
      local_agent_control.subscribe_thread_status(thread?).await; let \
      initial = updates .next() .await .transpose()? \
      .ok_or(CodexErr::InternalAgentDied)?; Ok::<_, \
      CodexErr>((initial, updates)) } .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 467; end_line = 472;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = manager .get_thread(agent_id) .await \
      .expect(\"spawned agent thread should exist\") \
      .config_snapshot() .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 647; end_line = 652;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = manager \
      .get_thread(parse_agent_id(&result.agent_id)) .await \
      .expect(\"spawned agent thread should exist\") \
      .config_snapshot() .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 704; end_line = 709;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = manager \
      .get_thread(parse_agent_id(&result.agent_id)) .await \
      .expect(\"spawned agent thread should exist\") \
      .config_snapshot() .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 767; end_line = 772;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = manager \
      .get_thread(parse_agent_id(&result.agent_id)) .await \
      .expect(\"spawned agent thread should exist\") \
      .config_snapshot() .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 844; end_line = 849;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = manager \
      .get_thread(parse_agent_id(&result.agent_id)) .await \
      .expect(\"spawned agent thread should exist\") \
      .config_snapshot() .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 901; end_line = 906;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = manager \
      .get_thread(parse_agent_id(&result.agent_id)) .await \
      .expect(\"spawned agent thread should exist\") \
      .config_snapshot() .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 974; end_line = 979;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = manager .get_thread(child_thread_id) .await \
      .expect(\"spawned agent thread should exist\") \
      .config_snapshot() .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1032; end_line = 1037;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = manager .get_thread(agent_id) .await \
      .expect(\"spawned agent thread should exist\") \
      .config_snapshot() .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1217; end_line = 1222;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_snapshot = manager .get_thread(child_thread_id) .await \
      .expect(\"child thread should exist\") .config_snapshot() \
      .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1553; end_line = 1553;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_turn = child_thread.session.new_default_turn().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1993; end_line = 1993;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_turn = thread.session.new_default_turn().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2037; end_line = 2037;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_turn = thread.session.new_default_turn().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2202; end_line = 2202;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let aborted_turn = thread.session.new_default_turn().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2330; end_line = 2330;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = \
      core_test_support::responses::start_mock_server().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2429; end_line = 2434;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = manager .get_thread(agent_id) .await \
      .expect(\"spawned agent thread should exist\") \
      .config_snapshot() .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2442; end_line = 2442;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_turn = child_thread.session.new_default_turn().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2820; end_line = 2820;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status_before = \
      manager.agent_control().get_status(agent_id).await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2838; end_line = 2838;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread_ids = manager.list_thread_ids().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4391; end_line = 4391;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status_before = \
      manager.agent_control().get_status(agent_id).await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4415; end_line = 4415;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status_after = \
      manager.agent_control().get_status(agent_id).await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4469; end_line = 4469;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parent_turn = parent_session.new_default_turn().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4486; end_line = 4486;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_turn = parent_session.new_default_turn().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4661; end_line = 4663;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shutdown_report = manager \
      .shutdown_all_threads_bounded(Duration::from_secs(5)) .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4799; end_line = 4807;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = session .new_turn_with_default_settings( \
      \"parent-turn\".into(), \
      crate::session::turn_context::NewTurnContextOptions { \
      direct_only_tool_namespaces: \
      Some(vec![\"user_message\".into()]), ..Default::default() }, ) \
      .await;" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 256; end_line = 263;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = session .request_mcp_server_elicitation( \
      turn.as_ref(), \
      McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), request_id, \
      request, ) .await;" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 413; end_line = 413;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let current_auth = session.services.auth_manager.auth().await;" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 463; end_line = 463;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = session.get_config().await;" };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 51; end_line = 66;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = RequestPluginInstallHandler::new(Vec::new(), \
      presentation) .handle(ToolInvocation { session: \
      Arc::new(session), step_context: \
      StepContext::for_test(Arc::clone(&turn)), cancellation_token: \
      tokio_util::sync::CancellationToken::new(), tracker: \
      Arc::new(Mutex::new(TurnDiffTracker::default())), call_id: \
      \"call-1\".into(), tool_name: \
      codex_tools::ToolName::plain(REQUEST_PLUGIN_INSTALL_TOOL_NAME), \
      source: crate::tools::context::ToolCallSource::Direct, \
      native_call: None, environments: Default::default(), payload: \
      ToolPayload::Function { arguments: arguments.to_string(), }, }) \
      .await;" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 102; end_line = 102;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original_history = \
      session.conversation_history_snapshot().await;" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 178; end_line = 178;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let history = session.conversation_history_snapshot().await;" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 269; end_line = 277;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = self .search_code_mode( query, limit, \
      &step_context.tool_router, \
      code_mode_schema_options(&step_context.turn.config), \
      &indirect_prefixes, ) .await?;" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 292; end_line = 306;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = self .search(query, limit, |entry| { if model_only \
      && !entry.tool_names().all(|name| { router \
      .registered_tool(&name) .is_some_and(|tool| tool.exposure == \
      ToolExposure::DeferredModelOnly) }) { return None; } \
      budget.select(entry, router, &indirect_prefixes) }) .await?;" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 288; end_line = 288;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let reservation = manager.reserve_process_id().await;" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 84; end_line = 108;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requirement = session .services .exec_policy \
      .create_exec_approval_requirement_for_shell( ExecApprovalRequest \
      { command: &self.resolved.command, approval_policy, \
      permission_profile: profile.clone(), environment_policy: \
      environment.config().exec_policy.as_ref(), \
      windows_sandbox_level: windows_sandbox_level_for_legacy_checks( \
      environment.config().windows_sandbox_type, \
      environment.config().windows_sandbox_level, ), \
      sandbox_permissions: if self.permissions.permissions_preapproved \
      { SandboxPermissions::UseDefault } else { sandbox_permissions }, \
      prefix_rule: self.prefix_rule.clone(), allow_prefix_rules: \
      step.turn.allow_prefix_rules(), }, configured_shell, \
      command_platform, ) .await;" };
  { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; line = 96; end_line = 118;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = session .services .unified_exec_manager \
      .write_stdin( &context, WriteStdinRequest { terminal: &terminal, \
      input: &args.chars, yield_time_ms: args.yield_time_ms, \
      max_output_tokens: args.max_output_tokens, truncation_policy: \
      context .step_context .settings .model_info .truncation_policy \
      .into(), interaction_event: Some(WriteStdinInteractionEvent { \
      session: &session, turn: &turn, }), }, ) .await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 449; end_line = 470;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = ExecCommandHandler::default() \
      .handle(ToolInvocation { session: Arc::clone(&session), \
      step_context, cancellation_token: \
      tokio_util::sync::CancellationToken::new(), tracker: \
      Arc::new(Mutex::new(TurnDiffTracker::new())), call_id: \
      \"foreign-windows-grant\".into(), tool_name: \
      codex_tools::ToolName::plain(\"exec_command\"), source: \
      ToolCallSource::Direct, native_call: None, environments: \
      Default::default(), payload: ToolPayload::Function { arguments: \
      serde_json::json!({ \"cmd\": \"*** Begin Patch\\n*** Add File: \
      granted/file.txt\\n+text\\n*** End Patch\", \"workdir\": \
      \"nested\", \"sandbox_permissions\": \
      \"with_additional_permissions\", \"additional_permissions\": \
      granted_permissions, }) .to_string(), }, }) .await;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 407; end_line = 422;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = ViewImageHandler::default() .handle(ToolInvocation \
      { session: Arc::new(session), step_context: \
      StepContext::for_test(Arc::clone(&turn)), cancellation_token: \
      tokio_util::sync::CancellationToken::new(), tracker: \
      Arc::new(Mutex::new(TurnDiffTracker::new())), call_id: \
      \"call-view-image\".into(), tool_name: \
      codex_tools::ToolName::plain(\"view_image\"), source: \
      ToolCallSource::Direct, native_call: None, environments: \
      Default::default(), payload: ToolPayload::Function { arguments: \
      json!({ \"path\": \"image.png\" }).to_string(), }, }) .await;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 438; end_line = 453;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = ViewImageHandler::default() .handle(ToolInvocation \
      { session: Arc::new(session), step_context: \
      StepContext::for_test(Arc::clone(&turn)), cancellation_token: \
      tokio_util::sync::CancellationToken::new(), tracker: \
      Arc::new(Mutex::new(TurnDiffTracker::new())), call_id: \
      \"call-view-image\".into(), tool_name: \
      codex_tools::ToolName::plain(\"view_image\"), source: \
      ToolCallSource::Direct, native_call: None, environments: \
      Default::default(), payload: ToolPayload::Function { arguments: \
      json!({ \"path\": \"image.png\", \"detail\": \"low\" \
      }).to_string(), }, }) .await;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 478; end_line = 493;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = ViewImageHandler::default() .handle(ToolInvocation \
      { session: Arc::new(session), step_context: \
      StepContext::for_test(Arc::clone(&turn)), cancellation_token: \
      tokio_util::sync::CancellationToken::new(), tracker: \
      Arc::new(Mutex::new(TurnDiffTracker::new())), call_id: \
      \"call-view-image\".into(), tool_name: \
      codex_tools::ToolName::plain(\"view_image\"), source: \
      ToolCallSource::Direct, native_call: None, environments: \
      Default::default(), payload: ToolPayload::Function { arguments: \
      json!({ \"path\": \"image.png\", \"detail\": \"high\" \
      }).to_string(), }, }) .await;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 513; end_line = 531;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = ViewImageHandler::default() .handle(ToolInvocation \
      { session: Arc::new(session), step_context: \
      StepContext::for_test(Arc::clone(&turn)), cancellation_token: \
      tokio_util::sync::CancellationToken::new(), tracker: \
      Arc::new(Mutex::new(TurnDiffTracker::new())), call_id: \
      \"call-view-image\".into(), tool_name: \
      codex_tools::ToolName::plain(\"view_image\"), source: \
      ToolCallSource::CodeMode { cell_id: \"cell-1\".to_string(), \
      runtime_tool_call_id: \"tool-1\".to_string(), }, native_call: \
      None, environments: Default::default(), payload: \
      ToolPayload::Function { arguments: json!({ \"path\": \
      \"not-an-image.txt\" }).to_string(), }, }) .await;" };
  { source = "core/src/tools/lifecycle.rs"; line = 40; end_line = 40;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let conversation_history = \
      invocation.session.conversation_history_snapshot().await;" };
  { source = "core/src/tools/network_approval.rs"; line = 597; end_line = 599;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let call = self \
      .resolve_active_call_by_execution_id(execution_id) .await?;" };
  { source = "core/src/tools/network_approval.rs"; line = 794; end_line = 794;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let active_turn = \
      session.active_turn_context_and_strict_auto_review().await;" };
  { source = "core/src/tools/network_approval.rs"; line = 1075; end_line = 1081;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let saved = session .persist_network_policy_amendment( \
      &network_policy_amendment, &network_approval_context, || \
      pending_owner.set_decision_on_drop(applied_decision), ) .await;" };
  { source = "core/src/tools/orchestrator.rs"; line = 94; end_line = 96;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let run_result = tool .run(req, &attempt_with_network_approval, \
      &attempt_tool_ctx) .await;" };
  { source = "core/src/tools/orchestrator.rs"; line = 180; end_line = 183;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let approval = tool_ctx .session .request_approval(action, \
      context, tool.command_approval()) .await;" };
  { source = "core/src/tools/parallel.rs"; line = 164; end_line = 164;
    pattern_kind = "ident"; await_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let result = future.await;" };
  { source = "core/src/tools/parallel.rs"; line = 399; end_line = 409;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = router .dispatch_tool_call_with_state( session, \
      step_context, invocation_cancellation_token, tracker, \
      dispatch_call, source, Arc::clone(&dispatch_call_state), ) \
      .await;" };
  { source = "core/src/tools/parallel.rs"; line = 1187; end_line = 1189;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bill = session .record_rollout_budget_usage(\"peer-turn\", \
      &usage.into()) .await;" };
  { source = "core/src/tools/parallel.rs"; line = 1197; end_line = 1197;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let held_reply = tokio::time::timeout(Duration::from_secs(1), \
      held).await??;" };
  { source = "core/src/tools/parallel.rs"; line = 1215; end_line = 1215;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = tokio::time::timeout(Duration::from_secs(1), \
      response).await??;" };
  { source = "core/src/tools/registry.rs"; line = 995; end_line = 995;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let conversation_history = \
      invocation.session.conversation_history_snapshot().await;" };
  { source = "core/src/tools/registry.rs"; line = 1159; end_line = 1159;
    pattern_kind = "ident"; await_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let outcome = post.await?;" };
  { source = "core/src/tools/registry.rs"; line = 1230; end_line = 1230;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = tool.handle(invocation.clone()).await?;" };
  { source = "core/src/tools/registry.rs"; line = 1319; end_line = 1326;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = run_post_tool_use_hooks( &invocation.session, \
      invocation.step_context.as_ref(), payload, \
      &invocation.environments.hook_ids(), ) \
      .or_cancel_tool(&invocation.cancellation_token) .await?;" };
  { source = "core/src/tools/registry_tests.rs"; line = 1230; end_line = 1240;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let partial = registry .dispatch_any_with_state( \
      test_invocation( Arc::clone(&session), Arc::clone(&turn), \
      \"partial-call\", partial_tool.clone().with_default_namespace(), \
      ), None, ) .await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 1251; end_line = 1256;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let denied = registry .dispatch_any_with_state( \
      test_invocation(session, turn, \"reviewed-call\", \
      reviewed_tool.clone()), None, ) .await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 1550; end_line = 1550;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let finish = tokio::time::timeout(deadline, \
      finish_rx.recv()).await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 1555; end_line = 1555;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = tokio::time::timeout(deadline, completion).await??;" };
  { source = "core/src/tools/router.rs"; line = 498; end_line = 501;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self .registry .dispatch_any_with_state(invocation, \
      call_state) .await;" };
  { source = "core/src/tools/router_tests.rs"; line = 732; end_line = 741;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = router .dispatch_tool_call_with_code_mode_result( \
      Arc::new(session), step_context, CancellationToken::new(), \
      Arc::new(tokio::sync::Mutex::new(TurnDiffTracker::new())), call, \
      ToolCallSource::Direct, ) .await?;" };
  { source = "core/src/tools/runtimes/apply_patch.rs"; line = 186; end_line = 198;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = codex_apply_patch::apply_patch_with_options( \
      &req.action.patch, ApplyPatchOptions { follow_symlinks: \
      !attempt.is_escalated(), }, &req.action.cwd, &mut stdout, &mut \
      stderr, fs.as_ref(), sandbox.as_ref(), ) .await;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 179; end_line = 183;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let output = crate::sandboxing::execute_env( \
      request.into_exec_request(), None, ) .await?;" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 804; end_line = 804;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reservation = manager.reserve_process_id().await;" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 832; end_line = 832;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reservation = manager.reserve_process_id().await;" };
  { source = "core/src/tools/sandboxing.rs"; line = 98; end_line = 98;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let store = services.tool_approvals.lock().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1564; end_line = 1568;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let model = turn .provider .models_manager_without_cache( None) \
      .get_model_info(\"future-model\", &Default::default()) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3817; end_line = 3817;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = \
      core_test_support::responses::start_mock_server().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3818; end_line = 3820;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let apps = \
      core_test_support::apps_test_server::AppsTestServer::mount_search_mcp(&server, \
      \"web_run\") .await?;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3879; end_line = 3879;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = \
      core_test_support::responses::start_mock_server().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3880; end_line = 3882;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let apps = \
      core_test_support::apps_test_server::AppsTestServer::mount_search_mcp(&server, \
      \"web_run\") .await?;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3972; end_line = 3979;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let step = session \
      .capture_step_context_with_required_mcp_servers( turn, \
      &tokio_util::sync::CancellationToken::new(), &[], \
      &Default::default(), ) .await?;" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 233; end_line = 245;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = registry .dispatch_any_with_state( test_invocation( \
      session, turn, \"unsupported-call\", \"missing_tool\", \
      ToolCallSource::Direct, \"{}\", ), None, ) .await;" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 270; end_line = 284;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = registry .dispatch_any_with_state( \
      test_invocation_with_payload( session, turn, \
      \"incompatible-call\", \
      codex_tools::ToolName::plain(codex_code_mode::PUBLIC_TOOL_NAME), \
      ToolCallSource::Direct, ToolPayload::Custom { input: \
      \"{}\".to_string(), }, ), None, ) .await;" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 441; end_line = 441;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = output_buffer.lock().await;" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 110; end_line = 110;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = tokio::time::timeout(budget, collect).await?;" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 144; end_line = 149;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let model_output = \
      UnifiedExecProcessManager::collect_output_until_deadline( \
      process.output_handles(), None, Instant::now(), ) .await;" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 172; end_line = 181;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let item = tokio::time::timeout(Duration::from_secs(2), async { \
      loop { if let EventMsg::ItemCompleted(completed) = \
      rx_event.recv().await?.msg && let \
      TurnItem::CommandExecution(item) = completed.item { return \
      Ok::<_, async_channel::RecvError>(item); } } }) .await??;" };
  { source = "core/src/unified_exec/command_sessions.rs"; line = 13; end_line = 13;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let store = manager.process_store.lock().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 102; end_line = 102;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reservation = manager.reserve_process_id().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 172; end_line = 177;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let collected_output = \
      UnifiedExecProcessManager::collect_output_until_deadline( \
      process.output_handles(), \
      Some(session.subscribe_elicitation_pause_state()), deadline, ) \
      .await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 320; end_line = 320;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let terminal = manager.resolve_terminal(process_id).await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 530; end_line = 530;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let store = manager.process_store.lock().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 680; end_line = 680;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reservation = manager.reserve_process_id().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 770; end_line = 770;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reservation = manager.reserve_process_id().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 840; end_line = 845;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let replacement = super::process_tests::remote_process( \
      WriteStatus::Accepted, None, SandboxType::None, ) .await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 937; end_line = 947;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = UnifiedExecProcessManager::default() \
      .open_session_with_prepared_exec_env( 1234, &request, None, \
      codex_sandboxing::WindowsSandboxProxySettingsMode::Reconcile, \
      codex_exec_server::ExecStartOptions::default(), tty, \
      &environment, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 979; end_line = 989;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = manager .open_session_with_prepared_exec_env( \
      1234, &request, None, \
      codex_sandboxing::WindowsSandboxProxySettingsMode::Reconcile, \
      codex_exec_server::ExecStartOptions::default(), true, \
      remote_test_env.environment(), ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1054; end_line = 1054;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let original = manager.resolve_terminal(process_id).await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1119; end_line = 1124;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let replacement = super::process_tests::remote_process( \
      WriteStatus::Accepted, None, SandboxType::None, ) .await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1162; end_line = 1174;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale = manager .write_stdin( &context, WriteStdinRequest { \
      terminal: &original, input: \"\", yield_time_ms: 250, \
      max_output_tokens: None, truncation_policy: \
      TruncationPolicy::Tokens(10_000), interaction_event: None, }, ) \
      .await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1207; end_line = 1207;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let terminal = manager.resolve_terminal(process_id).await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1214; end_line = 1214;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let interaction = \
      terminal.process.interaction_lock().lock_owned().await;" };
  { source = "core/src/unified_exec/process.rs"; line = 266; end_line = 266;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = handle.terminate_gracefully().await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 759; end_line = 765;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let output = Self::collect_one_shot_output( &process, delivery, \
      elicitations.command_timeouts.subscribe(), deadline, ) .await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1157; end_line = 1158;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let collected_output = \
      Self::collect_output_until_deadline(&output, pause_state, \
      deadline).await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1185; end_line = 1187;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let status = self .refresh_process_state(process_id, \
      locked_process, OutputRetention::UntilCollected) .await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1556; end_line = 1568;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let spawn_result = \
      codex_sandboxing::spawn_process(codex_sandboxing::SpawnRequest { \
      program, args, cwd: native_cwd.as_path(), env: request.env(), \
      arg0: request.arg0(), sandbox: request.sandbox(), \
      windows_sandbox, tty, stdin_open: tty, inherited_fds: \
      codex_utils_pty::ChildFds::Attached(request.attachments()), }) \
      .await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1611; end_line = 1613;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec_approval_requirement = prepared \
      .approval_requirement(&context.session, &context.step_context) \
      .await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1702; end_line = 1702;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let paused_for = Self::wait_while_paused(receiver).await;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 458; end_line = 463;
    pattern_kind = "ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let collected = \
      UnifiedExecProcessManager::collect_output_until_deadline( \
      &output, None, Instant::now() + Duration::from_secs(1), ) \
      .await;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 618; end_line = 618;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reservation = manager.reserve_process_id().await;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 733; end_line = 733;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let write = manager.write_stdin(&context, \
      request(\"stale\")).await;" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 397; end_line = 397;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = process.check_for_sandbox_denial().await;" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 433; end_line = 433;
    pattern_kind = "ident"; await_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = check.await;" };
  { source = "core/src/unified_exec/shell_snapshot.rs"; line = 161; end_line = 165;
    pattern_kind = "ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = environment .environment() .get_exec_backend() \
      .prewarm_shell_snapshot(params) .await;" };
]
