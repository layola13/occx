(*
   Completeness deepening round 55 (2026-12-25, tools line):
   body-level remaining error-supplying combinator let
   bindings [let <pat> = <expr>.map_err(..)?;] /
   [.ok_or_else(..)?;] / [.ok_or(..)?;] (501 occurrences
   over 15 of the 18 owning crates; see
   codex_body_let_error_combinator_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies
   core 108 occurrences (test-file 13; core/tools 93, core/unified_exec 15)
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

let bodied_occurrences = 108

let all_occurrences : error_combinator_let list = [
  { source = "core/src/tools/code_mode/delegate.rs"; line = 549; end_line = 557;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let invocation = submit_nested_tool( Arc::clone(&self.session), \
     step_context, self.tool_runtime.clone(), invocation, call_id, \
     cancellation_token, ) .map_err(|error| error.to_string());" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 160; end_line = 175;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = tokio::spawn(async move { delegate .invoke_tool( \
     CodeModeNestedToolCall { cell_id, runtime_tool_call_id: \
     \"runtime-audit-call\".to_string(), tool_name: \
     ToolName::plain(\"audit_probe\"), tool_kind: \
     CodeModeToolKind::Function, input: Some(serde_json::json!({})), }, \
     CancellationToken::new(), ) .await }) .await? \
     .map_err(anyhow::Error::msg)?;" };
  { source = "core/src/tools/code_mode/execute_handler.rs"; line = 76; end_line = 77;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let args = codex_code_mode::parse_exec_source(code).map_err(Functi\
     onCallError::RespondToModel)?;" };
  { source = "core/src/tools/code_mode/execute_handler.rs"; line = 131; end_line = 134;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prefixes = step_context .tool_router \
     .indirect_namespace_prefixes(model_messages.indirect_description_p\
     refixes()) .map_err(|error| \
     FunctionCallError::Fatal(error.to_string()))?;" };
  { source = "core/src/tools/code_mode/execute_handler.rs"; line = 145; end_line = 148;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started_cell = code_mode .execute(request, \
     Arc::clone(&step_context)) .await \
     .map_err(FunctionCallError::RespondToModel)?;" };
  { source = "core/src/tools/code_mode/execute_handler.rs"; line = 179; end_line = 182;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = started_cell .initial_response() .await \
     .map_err(FunctionCallError::RespondToModel)?;" };
  { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 90; end_line = 93;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = provider .create_session() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 122; end_line = 132;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = session .execute( request, \
     Arc::new(NoopCodeModeSessionDelegate), None, ) .await \
     .map_err(anyhow::Error::msg)? .initial_response() .await \
     .map_err(anyhow::Error::msg)?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 368; end_line = 370;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let args = codex_apply_patch::parse_patch(input).map_err(|err| { \
     FunctionCallError::RespondToModel(format!(\"apply_patch \
     verification failed: {err}\")) })?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 371; end_line = 380;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment = invocation .step_context .environments \
     .resolve_env(args.environment_id.as_deref()) .map_err(|err| match \
     err { ResolveEnvError::TargetRequired => \
     FunctionCallError::RespondToModel( \"Multiple environments are \
     attached. Add `*** Environment ID: <id>` on its own line \
     immediately after `*** Begin Patch` with an ID from \
     `<environment_context>`.\".to_string(), ), err => err.into(), })?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 405; end_line = 407;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let args = codex_apply_patch::parse_patch(patch).map_err(|err| { \
     FunctionCallError::RespondToModel(format!(\"apply_patch \
     verification failed: {err}\")) })?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 548; end_line = 551;
    pattern_kind = "tuple"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (patch_cwd, physical_cwd) = \
     codex_apply_patch::checked_patch_cwd(cwd, workdir.as_deref(), \
     fs.as_ref(), Some(&sandbox)) .await \
     .map_err(patch_verification_error)?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 556; end_line = 571;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pre_outcome = run_pre_tool_use_hooks( &tool_ctx.session, \
     &tool_ctx.step_context, &hook_use_id, Some(&tool_ctx.call_id), \
     &PreToolUsePayload { tool_name: HookToolName::apply_patch(), \
     tool_input: serde_json::json!({ \"command\": args.patch }), }, \
     tool_cwd, &target_environments, context_policy, ) \
     .or_cancel(&tool_ctx.cancellation_token) .await .map_err(|_| \
     FunctionCallError::Blocked(\"tool call cancelled\".to_string()))?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 583; end_line = 584;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let updated_args = codex_apply_patch::parse_patch(updated_patch).m\
     ap_err(patch_verification_error)?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 618; end_line = 618;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let args = codex_apply_patch::parse_patch(patch_input).map_err(pat\
     ch_verification_error)?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 630; end_line = 632;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let action = codex_apply_patch::verify_apply_patch_args(args, cwd, \
     fs.as_ref(), Some(&sandbox)) .await \
     .map_err(patch_verification_error)?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 661; end_line = 667;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let matching = sandbox_route \
     .prepare_matching(&file_system_sandbox_policy, &policy_context) \
     .map_err(|error| { FunctionCallError::RespondToModel(format!( \
     \"failed to prepare patch permissions: {error}\" )) })?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 668; end_line = 671;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let additional_permissions = \
     write_permissions_for_paths(&file_paths, \
     &matching).map_err(|error| { \
     FunctionCallError::RespondToModel(format!(\"failed to check patch \
     permissions: {error}\")) })?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 710; end_line = 713;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let roots = crate::session::turn::turn_diff_display_roots(step, \
     environment_id) .or_cancel(&tool_ctx.cancellation_token) .await \
     .map_err(|_| FunctionCallError::Blocked(\"tool call \
     cancelled\".to_string()))?;" };
  { source = "core/src/tools/handlers/config.rs"; line = 269; end_line = 273;
    pattern_kind = "mut-ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut target = session .live_turn_settings(&turn.sub_id) .await \
     .filter(|target| Arc::ptr_eq(&target.turn, turn)) .ok_or_else(|| \
     RespondToModel(\"This turn is no longer active.\".into()))?;" };
  { source = "core/src/tools/handlers/config.rs"; line = 405; end_line = 417;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let outcome = tokio::spawn(async move { session \
     .apply_confirmed_settings( &target, &change, defaults, \
     &invocation.cancellation_token, ) .await }) .await .map_err(|_| \
     RespondToModel(\"Could not verify the settings update.\".into()))? \
     .map_err(RespondToModel)?;" };
  { source = "core/src/tools/handlers/current_time.rs"; line = 98; end_line = 118;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let current_time = invocation .session .services .time_provider \
     .current_time(invocation.session.thread_id) .map_err(|err| { if \
     invocation.step_context.turn .config .features \
     .enabled(Feature::NonfatalClockReadErrors) { tracing::error!( \
     thread_id = %invocation.session.thread_id, turn_id = \
     %invocation.step_context.turn.sub_id, \"failed to read current \
     time for the clock tool; the clock provider may be stalled\" ); \
     FunctionCallError::RespondToModel(CurrentTimeUnavailable::MESSAGE.\
     to_string()) } else { FunctionCallError::Fatal(format!(\"failed to \
     read current time: {err:#}\")) } })?;" };
  { source = "core/src/tools/handlers/dynamic.rs"; line = 149; end_line = 162;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = request_dynamic_tool( &session, turn.as_ref(), \
     call_id.into(), self.tool_name.clone(), args, cancellation_token, \
     ) .await .ok_or_else(|| { FunctionCallError::RespondToModel( \
     \"dynamic tool call was cancelled before receiving a \
     response\".to_string(), ) })?;" };
  { source = "core/src/tools/handlers/environment_info.rs"; line = 47; end_line = 51;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let selection = invocation .step_context .environments \
     .get(environment_id.as_str()) .ok_or_else(|| \
     ResolveEnvError::NotSelected(environment_id.to_string()))?;" };
  { source = "core/src/tools/handlers/environment_info.rs"; line = 92; end_line = 94;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let value = serde_json::to_value(state.into_info(&id, \
     domains)).map_err(|err| { \
     FunctionCallError::Fatal(format!(\"failed to serialize environment \
     info: {err}\")) })?;" };
  { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; line = 90; end_line = 94;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let content = serde_json::to_string(&self.result()).map_err(|err| \
     { FunctionCallError::Fatal(format!( \"failed to serialize \
     {LIST_AVAILABLE_PLUGINS_TO_INSTALL_TOOL_NAME} response: {err}\" )) \
     })?;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 320; end_line = 332;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let namespace = specs .iter() .find_map(|spec| match spec { \
     ToolSpec::Namespace(ns) if ns.name == \
     self.tool_info().callable_namespace => { Some(ns) } _ => None, }) \
     .ok_or_else(|| { FunctionCallError::RespondToModel( \"Missing \
     encrypted MCP declaration\".to_owned(), ) })?;" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 131; end_line = 133;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment_id = \
     step.mcp.server_environment_id(server_key).ok_or_else(|| { \
     FunctionCallError::RespondToModel(format!(\"unknown MCP server \
     '{server}'\")) })?;" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 521; end_line = 525;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let content = serde_json::to_string(&payload).map_err(|err| { \
     FunctionCallError::RespondToModel(format!( \"failed to serialize \
     MCP resource response: {err}\" )) })?;" };
  { source = "core/src/tools/handlers/mcp_resource/list_mcp_resource_templates.rs"; line = 94; end_line = 101;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let result = mcp .list_resource_templates(server_key, params) \
     .await .map_err(|err| { FunctionCallError::RespondToModel(format!( \
     \"resources/templates/list failed: {err:#}\" )) })?;" };
  { source = "core/src/tools/handlers/mcp_resource/list_mcp_resources.rs"; line = 90; end_line = 95;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let result = mcp .list_resources(server_key, params) .await \
     .map_err(|err| { FunctionCallError::RespondToModel(format!(\"resou\
     rces/list failed: {err:#}\")) })?;" };
  { source = "core/src/tools/handlers/multi_agents.rs"; line = 49; end_line = 50;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let environment = selected_executor(environments, \
     &step.environments).map_err(|err| err.to_string())?;" };
  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 92; end_line = 92;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let config = build_agent_resume_config(&turn).map_err(FunctionCall\
     Error::RespondToModel)?;" };
  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 55; end_line = 59;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let resolved = ResolvedUserInput::resolve_in_executor(item, || { \
     delegated_media_source(&step_context, &environments) }) .await \
     .map_err(FunctionCallError::RespondToModel)?;" };
  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 72; end_line = 73;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resume_config = build_agent_resume_config(turn.as_ref()) \
     .map_err(FunctionCallError::RespondToModel)?;" };
  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 82; end_line = 85;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let thread = local_agent_control \
     .owned_live_thread(receiver_thread_id) .await .map_err(|err| \
     collab_agent_error(receiver_thread_id, err))?;" };
  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 152; end_line = 152;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let submission_id = result.map_err(|err| \
     collab_agent_error(receiver_thread_id, err))?;" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 87; end_line = 91;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let resolved = ResolvedUserInput::resolve_in_executor(item, || { \
     delegated_media_source(&step_context, &environments) }) .await \
     .map_err(FunctionCallError::RespondToModel)?;" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 94; end_line = 107;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let prepared = prepare_agent_spawn_config( &session, \
     step_context.as_ref(), SpawnConfigOptions { version: \
     SpawnConfigVersion::V1, full_history_fork: args.fork_context, \
     role_name, model: args.model.as_deref(), reasoning_effort: \
     args.reasoning_effort.clone(), service_tier: args.service_tier, }, \
     ) .await .map_err(FunctionCallError::RespondToModel)?;" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 127; end_line = 170;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = session .services .agent_control .spawn(SpawnRequest \
     { caller: session.thread_id, config, input: \
     AgentInput::UserInput(resolved_items), source: \
     thread_spawn_source( session.thread_id, &turn.session_source, \
     child_depth, prepared.role_name.as_deref(), None, )?, options: \
     SpawnAgentOptions { service_tier: prepared.service_tier, \
     request_country: step_context.settings.request_country().clone(), \
     fork_parent_spawn_call_id: fork_mode.as_ref().map(|_| \
     call_id.to_string()), fork_mode: fork_mode.clone(), \
     parent_thread_id: Some(session.thread_id), parent_turn_id: \
     Some(turn.sub_id.clone()), root_turn_id: \
     turn.turn_metadata_state.root_turn_id(), \
     inherited_client_metadata: \
     turn.turn_metadata_state.client_metadata_for_child(), \
     turn_trigger: turn.turn_metadata_state.current_turn_trigger(), \
     environments: Some(step_context.inherited_environments.clone()), \
     disabled_plugin_ids: Some(turn.disabled_plugin_ids.clone()), \
     multi_agent_v2_usage_hints: None, cyber_access_program: \
     explicit_program_for_agent(turn), cyber_access_program_source: \
     SpawnProgramSource::ParentTurn, }, }) .await .map_err(|err| { \
     record_collab_spawn_failure( &turn.session_telemetry, \
     turn.config.apps_mcp_product_sku.as_deref(), &err, &call_id, \
     &turn.sub_id, fork_mode.as_ref(), MultiAgentVersion::V1, ); \
     collab_spawn_error(err) });" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 136; end_line = 140;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial = updates .next() .await .transpose()? \
     .ok_or(CodexErr::InternalAgentDied)?;" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 316; end_line = 316;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let snapshot = snapshot.map_err(|err| \
     collab_agent_error(thread_id, err))?;" };
  { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; line = 101; end_line = 110;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let snapshot = session .services .agent_control .interrupt( \
     session.thread_id, AgentTarget::Id(agent_id), \
     turn.multi_agent_version, ) .await .map_err(|err| \
     collab_v2_agent_error(agent_id, err))?;" };
  { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; line = 111; end_line = 113;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_path = snapshot.metadata().agent_path.clone().ok_or_else\
     (|| { FunctionCallError::RespondToModel(\"target agent is missing \
     an agent_path\".to_string()) })?;" };
  { source = "core/src/tools/handlers/multi_agents_v2/list_agents.rs"; line = 45; end_line = 55;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agents = session .services .agent_control .list( \
     session.thread_id, turn.parent_thread_id, &turn.session_source, \
     args.path_prefix.as_deref(), ) .await \
     .map_err(collab_spawn_error)?;" };
  { source = "core/src/tools/handlers/multi_agents_v2/message_tool.rs"; line = 58; end_line = 59;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resume_config = build_agent_resume_config(&turn).map_err(Funct\
     ionCallError::RespondToModel)?;" };
  { source = "core/src/tools/handlers/multi_agents_v2/message_tool.rs"; line = 60; end_line = 87;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let receipt = session .services .agent_control .send(SendRequest { \
     caller: session.thread_id, target: \
     AgentTarget::Id(receiver_thread_id), resume_config, input: \
     AgentInput::Message { message: agent_message_from_tool(message, \
     &source), mode, source_response_id: \
     step_context.source_response_id.get().cloned(), \
     source_tool_call_id: session .services .rollout_thread_trace \
     .is_enabled() .then(|| call_id.clone()), }, start_options: \
     TurnStartOptions { parent_turn_id: (mode != \
     MessageDeliveryMode::QueueOnly) .then(|| turn.sub_id.clone()), \
     root_turn_id: turn.turn_metadata_state.root_turn_id(), \
     turn_trigger: turn.turn_metadata_state.current_turn_trigger(), \
     cyber_access_program: explicit_program_for_agent(&turn), \
     ..Default::default() }, }) .await .map_err(|err| \
     collab_v2_agent_error(receiver_thread_id, err))?;" };
  { source = "core/src/tools/handlers/multi_agents_v2/message_tool.rs"; line = 88; end_line = 90;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let receiver_agent_path = \
     receipt.metadata.agent_path.ok_or_else(|| { \
     FunctionCallError::RespondToModel(\"target agent is missing an \
     agent_path\".to_string()) })?;" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 130; end_line = 160;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let spawned = crate::thread_spawn::spawn( &session, &step_context, \
     &call_id, ThreadSpawnRequest { task_name: args.task_name, message: \
     agent_message_from_tool(message, &source), fork_mode: \
     fork_mode.clone(), agent_type: args.agent_type.clone(), model: \
     args.model, reasoning_effort: args.reasoning_effort, service_tier: \
     args.service_tier, }, args.environment_ids, ) .await \
     .map_err(|err| match err { ThreadSpawnError::Preparation(message) \
     => FunctionCallError::RespondToModel(message), \
     ThreadSpawnError::Backend(err) => { record_collab_spawn_failure( \
     &turn.session_telemetry, \
     turn.config.apps_mcp_product_sku.as_deref(), &err, &call_id, \
     &turn.sub_id, fork_mode.as_ref(), turn.multi_agent_version, ); \
     collab_spawn_error(err) } })?;" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 132; end_line = 144;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = session .request_permissions_for_environment( \
     &step_context, call_id.into(), request, cancellation_token, ) \
     .await .ok_or_else(|| { FunctionCallError::RespondToModel( \
     \"request_permissions was cancelled before receiving a \
     response\".to_string(), ) })?;" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 146; end_line = 150;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let content = serde_json::to_string(&response).map_err(|err| { \
     FunctionCallError::Fatal(format!( \"failed to serialize \
     request_permissions response: {err}\" )) })?;" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 248; end_line = 252;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let convention = cwd.infer_path_convention().ok_or_else(|| { \
     FunctionCallError::RespondToModel(format!( \"request_permissions \
     cwd `{cwd}` has no path convention\" )) })?;" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 155; end_line = 184;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool = discoverable_tools .into_iter() .find(|tool| { \
     tool.id() == requested_tool_id && match self.presentation { \
     ToolSuggestPresentation::ListTool => { Some(tool.tool_type()) == \
     requested_tool_type } \
     ToolSuggestPresentation::RecommendationContext => { matches!(tool, \
     DiscoverableTool::Plugin(_)) } } }) .ok_or_else(|| { let \
     (argument_name, source) = match self.presentation { \
     ToolSuggestPresentation::ListTool => ( \"tool_id\", format!( \"the \
     discoverable tools returned by \
     {LIST_AVAILABLE_PLUGINS_TO_INSTALL_TOOL_NAME}\" ), ), \
     ToolSuggestPresentation::RecommendationContext => ( \"plugin_id\", \
     \"the entries in the <recommended_plugins> list\".to_string(), ), \
     }; FunctionCallError::RespondToModel(format!( \"{argument_name} \
     must match one of {source}\" )) })?;" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 311; end_line = 324;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let content = serde_json::to_string(&RequestPluginInstallResult { \
     completed, user_confirmed, tool_type, action_type: \
     DiscoverableToolAction::Install, tool_id: tool.id().to_string(), \
     tool_name: tool.name().to_string(), suggest_reason: \
     suggest_reason.to_string(), }) .map_err(|err| { \
     FunctionCallError::Fatal(format!( \"failed to serialize \
     {REQUEST_PLUGIN_INSTALL_TOOL_NAME} response: {err}\" )) })?;" };
  { source = "core/src/tools/handlers/request_user_input.rs"; line = 75; end_line = 76;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let args = normalize_request_user_input_tool_args(args) \
     .map_err(FunctionCallError::RespondToModel)?;" };
  { source = "core/src/tools/handlers/request_user_input.rs"; line = 84; end_line = 91;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = session .prompt_user(turn.as_ref(), call_id.into(), \
     args, verify) .await .ok_or_else(|| { \
     FunctionCallError::RespondToModel(format!( \
     \"{REQUEST_USER_INPUT_TOOL_NAME} was cancelled before receiving a \
     response\" )) })?;" };
  { source = "core/src/tools/handlers/request_user_input.rs"; line = 93; end_line = 97;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let content = serde_json::to_string(&response).map_err(|err| { \
     FunctionCallError::Fatal(format!( \"failed to serialize \
     {REQUEST_USER_INPUT_TOOL_NAME} response: {err}\" )) })?;" };
  { source = "core/src/tools/handlers/sleep.rs"; line = 132; end_line = 143;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let interrupted = sleep_result.map_err(|err| { if \
     turn.config.features.enabled(Feature::NonfatalClockReadErrors) { \
     tracing::error!( thread_id = %session.thread_id, turn_id = \
     %turn.sub_id, \"failed to read current time for the sleep tool; \
     the clock provider may be stalled\" ); \
     FunctionCallError::RespondToModel(CurrentTimeUnavailable::MESSAGE.\
     to_string()) } else { FunctionCallError::Fatal(format!(\"failed to \
     sleep: {err:#}\")) } })?;" };
  { source = "core/src/tools/handlers/test_sync.rs"; line = 182; end_line = 186;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wait_result = tokio::time::timeout(timeout, barrier.wait()) \
     .await .map_err(|_| { \
     FunctionCallError::RespondToModel(\"test_sync_tool barrier wait \
     timed out\".to_string()) })?;" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 263; end_line = 266;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let indirect_prefixes = step_context .tool_router \
     .indirect_namespace_prefixes(model_messages.indirect_description_p\
     refixes()) .map_err(|error| \
     FunctionCallError::Fatal(error.to_string()))?;" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 413; end_line = 422;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let index = index .wait_for(Option::is_some) .await .map_err(|err| \
     { FunctionCallError::Fatal(format!(\"tool search index task \
     failed: {err}\")) })? .clone() .ok_or_else(|| { \
     FunctionCallError::Fatal(\"tool search index task returned no \
     index\".into()) })?;" };
  { source = "core/src/tools/handlers/unified_exec.rs"; line = 50; end_line = 61;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let terminal = invocation .session .services .unified_exec_manager \
     .resolve_terminal(args.session_id) .await .map_err(|err| { \
     FunctionCallError::RespondToModel(format!( \"{} failed: {err}\", \
     invocation.tool_name.name )) })?;" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 272; end_line = 274;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let resolved_command = get_command(&args, shell, \
     turn_environment.config().allow_login_shell) \
     .map_err(FunctionCallError::RespondToModel)?;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 56; end_line = 61;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = get_command( &args, Arc::new(default_user_shell()), \
     true, ) .map_err(anyhow::Error::msg)?;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 77; end_line = 82;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = get_command( &args, Arc::new(default_user_shell()), \
     true, ) .map_err(anyhow::Error::msg)?;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 121; end_line = 122;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = get_command(&args, Arc::clone(&shell), true) \
     .map_err(anyhow::Error::msg)?;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 182; end_line = 183;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = get_command(&args, shell, \
     true).map_err(anyhow::Error::msg)?;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 239; end_line = 240;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = get_command(&args, Arc::clone(&shell), true) \
     .map_err(anyhow::Error::msg)?;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 269; end_line = 270;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = get_command(&args, Arc::clone(&shell), true) \
     .map_err(anyhow::Error::msg)?;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 301; end_line = 309;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = get_command( &args, Arc::new(Shell { shell_type: \
     ShellType::Cmd, shell_path: \"cmd\".into(), }), true, ) \
     .map_err(anyhow::Error::msg)?;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 328; end_line = 333;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = get_command( &args, Arc::new(default_user_shell()), \
     true, ) .map_err(anyhow::Error::msg)?;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 147; end_line = 152;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path_uri = turn_environment.cwd().join(&path).map_err(|err| { \
     FunctionCallError::RespondToModel(format!( \"unable to resolve \
     image path `{path}` against environment cwd `{}`: {err}\", \
     turn_environment.cwd(), )) })?;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 157; end_line = 164;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = fs .get_metadata(&path_uri, \
     GetMetadataOptions::default(), Some(&sandbox)) .await \
     .map_err(|error| { FunctionCallError::RespondToModel(format!( \
     \"unable to locate image at `{model_visible_path}`: {error}\" )) \
     })?;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 181; end_line = 188;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let file_bytes = fs .read_file(&path_uri, \
     ReadFileOptions::default(), Some(&sandbox)) .await \
     .map_err(|error| { FunctionCallError::RespondToModel(format!( \
     \"unable to read image at `{model_visible_path}`: {error}\" )) \
     })?;" };
  { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 140; end_line = 143;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = selected .wait_for_readiness() .await .map_err(|e| \
     environment_failure(&environment_id, &e))?;" };
  { source = "core/src/tools/multi_agent_tool.rs"; line = 61; end_line = 65;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "block-head"; terminator = "semicolon";
    text = "let property = parameters .properties .as_mut() \
     .and_then(|properties| properties.get_mut(&name)) .ok_or(\"schema \
     omits an encrypted parameter\")?;" };
  { source = "core/src/tools/native_tool_review.rs"; line = 69; end_line = 86;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decision = spawn_approval_decision( \
     invocation.session.clone(), context, new_guardian_review_id(), \
     request, ApprovalRequestReasons::default(), GuardianReviewOptions \
     { require_guardian, require_synchronous_review: true, \
     plugin_attribution_override: None, approval_request_source: \
     GuardianApprovalRequestSource::MainTurn, external_cancel: \
     Some(invocation.cancellation_token.clone()), }, ) .await \
     .map_err(|_| { FunctionCallError::RespondToModel(\"automatic \
     approval review did not complete\".to_owned()) })?;" };
  { source = "core/src/tools/network_approval.rs"; line = 1294; end_line = 1318;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let owner_spec = network_policy .map(|policy| { \
     NetworkProxySpec::for_environment( controller, policy, \
     permission_profile, session.services.exec_policy.current().as_ref(\
     ), environment.map_or( \
     codex_network_proxy::LocalBindingPolicy::DefaultFalse, \
     |environment| { crate::windows_sandbox::local_binding_policy_for_s\
     andbox( environment.config().windows_sandbox_type, \
     environment.executor_platform_os.as_deref(), ) }, ), ) }) \
     .transpose() .map_err(|error| { ToolError::Rejected(format!( \
     \"failed to resolve environment network policy: {error}\" )) })?;" };
  { source = "core/src/tools/network_approval.rs"; line = 1360; end_line = 1372;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let execution_proxy = network .for_execution( environment_id, \
     registration_id, attribution_token, environment_policy, \
     fallback_policy_decider, ) .map_err(|err| { \
     ToolError::Codex(CodexErr::Io(io::Error::other(format!( \"failed \
     to create execution-scoped network proxy: {err}\" )))) })?;" };
  { source = "core/src/tools/network_approval.rs"; line = 1398; end_line = 1407;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let launch = network .remote_launch_config( \
     crate::windows_sandbox::local_binding_policy_for_sandbox( \
     environment.config().windows_sandbox_type, \
     environment.executor_platform_os.as_deref(), ), \
     credential_masking, ) .await .map_err(|err| \
     ToolError::Codex(CodexErr::Io(io::Error::other(err))))?;" };
  { source = "core/src/tools/orchestrator.rs"; line = 202; end_line = 206;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let action = tool .approval_action(req, &tool_ctx.call_id) \
     .map_err(|err| { ToolError::Rejected(format!(\"could not prepare \
     approval action: {err}\")) })?;" };
  { source = "core/src/tools/orchestrator.rs"; line = 446; end_line = 450;
    pattern_kind = "mut-ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut action = tool .approval_action(req, &tool_ctx.call_id) \
     .map_err(|err| { ToolError::Rejected(format!(\"could not prepare \
     approval action: {err}\")) })?;" };
  { source = "core/src/tools/registry.rs"; line = 278; end_line = 283;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let arguments = serde_json::to_string(&updated_input).map_err(|err\
     | { FunctionCallError::RespondToModel(format!( \"failed to \
     serialize rewritten {} arguments: {err}\", \
     flat_tool_name(&invocation.tool_name) )) })?;" };
  { source = "core/src/tools/registry.rs"; line = 293; end_line = 297;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let object = input.as_object_mut().ok_or_else(|| { \
     FunctionCallError::RespondToModel( \"expected an object for \
     rewritten tool arguments\".to_string(), ) })?;" };
  { source = "core/src/tools/registry.rs"; line = 1273; end_line = 1275;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = tool .pre_tool_use_cwd(invocation) \
     .map_err(PreToolUseError::Failed)?;" };
  { source = "core/src/tools/registry.rs"; line = 1276; end_line = 1288;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = run_pre_tool_use_hooks( &invocation.session, \
     &invocation.step_context, &invocation.call_id, None, &payload, \
     cwd, &invocation.environments.hook_ids(), context_policy, ) \
     .or_cancel_tool(&invocation.cancellation_token) .await \
     .map_err(PreToolUseError::Cancelled)?;" };
  { source = "core/src/tools/registry.rs"; line = 1298; end_line = 1300;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let updated = tool .with_updated_hook_input(invocation, input) \
     .map_err(PreToolUseError::Failed)?;" };
  { source = "core/src/tools/router.rs"; line = 361; end_line = 365;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let arguments = SearchToolCallParams::deserialize(arguments).map_e\
     rr(|err| { FunctionCallError::RespondToModel(format!( \"failed to \
     parse tool_search arguments: {err}\" )) })?;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1797; end_line = 1799;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = env .get(\"PATH\") .ok_or_else(|| \
     anyhow::anyhow!(\"PATH should be set\"))?;" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 271; end_line = 274;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let native_cwd = prepared .cwd .to_abs_path() .map_err(|err| \
     ToolError::Rejected(err.to_string()))?;" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 345; end_line = 357;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "block-head"; terminator = "semicolon";
    text = "let child_environment = snapshot_credential_context \
     .unwrap_or_default() .prepare_child_environment( network, env, \
     Some(&prepared.turn_environment.selection.environment_id), ) \
     .map_err(|err| { ToolError::Codex(CodexErr::Io(io::Error::other(fo\
     rmat!( \"failed to prepare network proxy for environment `{}`: \
     {err}\", prepared.turn_environment.selection.environment_id )))) \
     })?;" };
  { source = "core/src/tools/sandboxing.rs"; line = 302; end_line = 306;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let info = environment.info().await.map_err(|err| { \
     ToolError::Rejected(format!( \"could not verify exec-server \
     support for escalation with denied reads: {err}\" )) })?;" };
  { source = "core/src/tools/spec_plan.rs"; line = 678; end_line = 680;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let indirect_prefixes = registry \
     .indirect_namespace_prefixes(model_messages.indirect_description_p\
     refixes()) .map_err(|error| \
     CodexErrorDetails::InvalidRequest(error.to_string()))?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 524; end_line = 528;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self .startup_publications \
     .spawn(task.in_current_span()) .await .map_err(|err| \
     UnifiedExecError::process_failed(err.to_string()))?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 753; end_line = 755;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deadline = start .checked_add(wait) .ok_or_else(|| \
     UnifiedExecError::process_failed(\"timeout_ms is too \
     large\".into()))?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1022; end_line = 1026;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let entry = store .processes .get(&process_id) .filter(|entry| \
     Arc::ptr_eq(&entry.process, locked_process)) \
     .ok_or(UnifiedExecError::UnknownProcessId { process_id })?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1035; end_line = 1043;
    pattern_kind = "mut-ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut reviewed = codex_guardian_reviewer::guardian_approval_requ\
     est_to_json( &approval .clone() .into_guardian_request( None) \
     .map_err(|err| { UnifiedExecError::StdinApproval(ToolError::Reject\
     ed(err.to_string())) })?, ) .map_err(|_| \
     unreviewable_input_error())?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1048; end_line = 1049;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let reviewed = serde_json::to_string_pretty(&reviewed).map_err(|_| \
     unreviewable_input_error())?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1303; end_line = 1306;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let entry = store .processes .get_mut(&process_id) \
     .ok_or(UnifiedExecError::UnknownProcessId { process_id })?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1483; end_line = 1491;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = backend .start_with_options(params, start_options) \
     .await .map_err(|err| match err { \
     codex_exec_server::ExecServerError::StartCancelled => { \
     UnifiedExecError::Cancelled } err => \
     UnifiedExecError::create_process(err.to_string()), })?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1504; end_line = 1510;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let native_cwd = request .cwd() .to_abs_path() .map_err(|_| \
     UnifiedExecError::ForeignPath { path: request.cwd().clone(), })?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1512; end_line = 1514;
    pattern_kind = "tuple"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (program, args) = request .program_and_args() \
     .ok_or(UnifiedExecError::MissingCommandLine)?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1569; end_line = 1570;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let spawned = spawn_result.map_err(|err| \
     UnifiedExecError::create_process(err.to_string()))?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1631; end_line = 1656;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = orchestrator .run(&mut runtime, &req, &tool_ctx) \
     .await .map(|result| (result.output, \
     result.deferred_network_approval)) .map_err(|err| match err { \
     ToolError::Codex(err) => match err.details() { \
     CodexErrorDetails::TurnAborted if \
     prepared.completion_timeout.is_none() && \
     context.cancellation_token.is_cancelled() => { \
     UnifiedExecError::Cancelled } \
     CodexErrorDetails::Sandbox(SandboxErr::Denied { output, .. }) => { \
     let output = output.as_ref().clone(); let message = if \
     output.aggregated_output.text.is_empty() { let exit_code = \
     output.exit_code; format!(\"Process exited with code \
     {exit_code}\") } else { output.aggregated_output.text.clone() }; \
     UnifiedExecError::sandbox_denied(message, output) } _ => \
     UnifiedExecError::create_process(format!(\"{err:?}\")), }, other \
     => UnifiedExecError::create_process(format!(\"{other:?}\")), });" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1932; end_line = 1935;
    pattern_kind = "ident"; tail_kind = "ok_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let entry = store .processes .get(&process_id) \
     .ok_or(UnifiedExecError::UnknownProcessId { process_id })?;" };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 206; end_line = 215;
    pattern_kind = "ident"; tail_kind = "ok_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let environment = context .step_context .environments \
     .turn_environments() .find(|environment| \
     environment.selection.environment_id == self.environment_id) \
     .ok_or_else(|| { approval_error( \"cannot access the terminal's \
     original environment; select it before retrying\", ) })?;" };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 226; end_line = 228;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox_permissions = permissions \
     .review_requirement(&current, environment.permission_profile()) \
     .map_err(approval_error)?;" };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 238; end_line = 240;
    pattern_kind = "ident"; tail_kind = "map_err";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let reason = permissions .approval_reason(sandbox_permissions) \
     .map_err(approval_error)?;" };
]
