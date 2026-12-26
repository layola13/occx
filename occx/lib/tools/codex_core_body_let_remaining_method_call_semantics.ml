(* Completeness deepening round 78 (2026-12-26, tools
   line): body-level remaining method-call let
   bindings -- the method-call forms the earlier
   receiver, pattern and zero-argument partitions
   deferred: [let <pattern> =
   <receiver>.<method>(<args>);] and its fallible
   form [<receiver>.<method>(<args>)?;], 441
   occurrences in all (see
   codex_body_let_remaining_method_call_semantics
   for the census definition, the 64,250
   primary-lens total and the shared semantic core).
   This module bodies core 107 (core/tools 98, core/unified_exec 9) occurrences
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind, context (what
   immediately precedes the binding), terminator
   ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let
   them swallow code), in source order.  ococ
   overlap: OCaml method invocation is object
   dispatch with no Rust receiver-resolution or [?]
   propagation surface to reuse; registered only, no
   replacement.  *)

open Codex_body_let_remaining_method_call_semantics

let bodied_occurrences = 107

let all_occurrences : remaining_method_call_let list =
  [
    { source = "core/src/tools/code_mode/execute_handler.rs"; line = 57;
      end_line = 57;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let text = text.filter(|text| !text.is_empty())?;" };
    { source = "core/src/tools/code_mode/execute_handler.rs"; line = 166;
      end_line = 175;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let code_cell_trace = exec .session .services .rollout_thread_trace \
      .start_code_cell_trace( exec.turn.sub_id.as_str(), \
      runtime_cell_id.as_str(), call_id.as_str(), source.as_str(), );" };
    { source = "core/src/tools/code_mode/execute_handler.rs"; line = 176;
      end_line = 178;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let starting = code_mode .dispatch_broker \
      .mark_cell_ready_for_dispatch(&cell_id, originating_call);" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 428;
      end_line = 432;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let dedup_mcp_result = step_context .turn .config .features \
      .enabled(Feature::CodeModeMcpResultDedup);" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 544;
      end_line = 548;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let worker = session .services .code_mode_service \
      .start_turn_worker(&session, step_context, tracker);" };
    { source = "core/src/tools/code_mode/wait_handler.rs"; line = 127;
      end_line = 127;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let yielded = code_mode.dispatch_broker.yielded_cell(&cell_id);" };
    { source = "core/src/tools/code_mode/wait_handler.rs"; line = 160;
      end_line = 167;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let cell_trace = exec .session .services .rollout_thread_trace \
      .code_cell_trace_context( exec.turn.sub_id.as_str(), \
      runtime_cell_id.as_str(), );" };
    { source = "core/src/tools/context.rs"; line = 100;
      end_line = 100;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let first = ids.next()?;" };
    { source = "core/src/tools/context.rs"; line = 280;
      end_line = 282;
      pattern_kind = "mut-ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let mut payload = self .result \
      .as_function_call_output_payload(self.output_mode);" };
    { source = "core/src/tools/context.rs"; line = 532;
      end_line = 534;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = self .raw_output .render( None, \
      self.original_token_count);" };
    { source = "core/src/tools/executed_tool_calls.rs"; line = 476;
      end_line = 476;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let manager = turn.auth_manager.as_ref()?;" };
    { source = "core/src/tools/executed_tool_calls.rs"; line = 513;
      end_line = 513;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let auth_mode = manager.auth_mode().filter(|_| owner.is_current())?;" };
    { source = "core/src/tools/executed_tool_calls.rs"; line = 819;
      end_line = 819;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let fresh = state.seen_ids.observe_call_id(&call.call_id);" };
    { source = "core/src/tools/executed_tool_calls.rs"; line = 878;
      end_line = 878;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let unique_nested_id = \
      state.seen_nested_ids.observe_call_id(&call_id);" };
    { source = "core/src/tools/executed_tool_calls.rs"; line = 904;
      end_line = 904;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let duplicate_call_id = cell.pending_calls.contains_key(&call_id);" };
    { source = "core/src/tools/executed_tool_calls.rs"; line = 1018;
      end_line = 1018;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let unique_cell = state.seen_ids.observe_runtime_cell_id(cell_id);" };
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 237;
      end_line = 237;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let retained = state.retained_calls.get(&key);" };
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 247;
      end_line = 247;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let cell_id = state.output_cells.get(call_id)?;" };
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 248;
      end_line = 248;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let origin = \
      state.cells.get(cell_id)?.originating_call_id.as_deref()?;" };
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 330;
      end_line = 330;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let retained = state.retained_calls.get(&key);" };
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 534;
      end_line = 534;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let retained = state.retained_calls.get(&key);" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 116;
      end_line = 116;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let environment = Arc::make_mut(&mut step).environments.ready_mut( \
      0);" };
    { source = "core/src/tools/handlers/apply_patch.rs"; line = 428;
      end_line = 429;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let tool_response = \
      result.post_tool_use_response(&invocation.call_id, \
      &invocation.payload)?;" };
    { source = "core/src/tools/handlers/apply_patch.rs"; line = 543;
      end_line = 546;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let grants = tool_ctx .step_context .turn \
      .granted_permissions(&turn_environment.selection.environment_id);" };
    { source = "core/src/tools/handlers/apply_patch.rs"; line = 653;
      end_line = 653;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let granted_permissions = \
      step_context.turn.granted_permissions(environment_id);" };
    { source = "core/src/tools/handlers/dynamic.rs"; line = 65;
      end_line = 65;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut output_tool = \
      dynamic_tool_to_responses_api_tool(tool).ok()?;" };
    { source = "core/src/tools/handlers/extension_tools.rs"; line = 108;
      end_line = 111;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let env = invocation .step_context .environments \
      .resolve_env(id.as_deref())?;" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 171;
      end_line = 171;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let name = tool_name.name.trim_start_matches('_');" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 229;
      end_line = 235;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let source_info = (!source_name.is_empty()).then(|| \
      ToolSearchSourceInfo { name: source_name.to_string(), description: \
      effective_namespace_description(&self.definition.tool_info, \
      agent_plugin) .map(str::trim) .filter(|description| \
      !description.is_empty()) .map(str::to_string), });" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 351;
      end_line = 352;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let child_id = matches!(source, ToolCallSource::CodeMode { .. \
      }).then_some(call_id.as_str());" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 627;
      end_line = 631;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let evidence = invocation .session .services .thread_extension_data \
      .get_or_init(NodeReplReviewEvidence::default);" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 707;
      end_line = 708;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let tool_response = \
      result.post_tool_use_response(&invocation.call_id, \
      &invocation.payload)?;" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 754;
      end_line = 754;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let description = tool_info.namespace_description.as_deref()?;" };
    { source = "core/src/tools/handlers/mod.rs"; line = 203;
      end_line = 206;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let env = invocation .step_context .environments \
      .resolve_env(environment_id.as_deref())?;" };
    { source = "core/src/tools/handlers/mod.rs"; line = 337;
      end_line = 337;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let granted_permissions = \
      step_context.turn.granted_permissions(environment_id);" };
    { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 47;
      end_line = 50;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let local_agent_control = session .services .local_agent_runtime \
      .control(session.session_id());" };
    { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 49;
      end_line = 52;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let local_agent_control = session .services .local_agent_runtime \
      .control(session.session_id());" };
    { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 62;
      end_line = 65;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let local_agent_control = session .services .local_agent_runtime \
      .control(session.session_id());" };
    { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 126;
      end_line = 126;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let fork_mode = \
      args.fork_context.then_some(SpawnAgentForkMode::FullHistory);" };
    { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 66;
      end_line = 69;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let local_agent_control = session .services .local_agent_runtime \
      .control(session.session_id());" };
    { source = "core/src/tools/handlers/multi_agents_common.rs"; line = 181;
      end_line = 190;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let agent_path = task_name .as_deref() .map(|task_name| { \
      parent_session_source .get_agent_path() \
      .unwrap_or_else(AgentPath::root) .join(task_name) \
      .map_err(FunctionCallError::RespondToModel) }) .transpose()?;" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 77;
      end_line = 81;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let available_models_description = \
      (!options.model_catalog_in_context && \
      !options.hide_agent_type_model_reasoning) .then(|| { \
      spawn_agent_models_description(&options.available_models, \
      options.multi_agent_version) });" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 82;
      end_line = 83;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let inherited_model_guidance = \
      (!options.hide_agent_type_model_reasoning).then_some(SPAWN_AGENT_INHERITED_MODEL_GUIDANCE);" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 123;
      end_line = 127;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let available_models_description = \
      (!options.model_catalog_in_context && \
      options.expose_spawn_agent_model_overrides) .then(|| { \
      spawn_agent_models_description(&options.available_models, \
      options.multi_agent_version) });" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2383;
      end_line = 2383;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let environment = turn.initial_environments.ready_mut( 0);" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4844;
      end_line = 4844;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let environment = turn.initial_environments.ready_mut( 0);" };
    { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 122;
      end_line = 122;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let fork_mode = args.fork_mode()?;" };
    { source = "core/src/tools/handlers/request_user_input.rs"; line = 83;
      end_line = 83;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let verify = \
      turn.config.features.enabled(Feature::GuardianApproval);" };
    { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 200;
      end_line = 203;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let evidence = session .services .thread_extension_data \
      .get_or_init(GuardianReviewEvidence::default);" };
    { source = "core/src/tools/handlers/sleep.rs"; line = 113;
      end_line = 118;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let sleep = session.services.time_provider.sleep(SleepRequest { \
      thread_id: session.thread_id, turn_id: turn.sub_id.clone(), call_id: \
      item.id(), duration: Duration::from_millis(args.duration_ms), });" };
    { source = "core/src/tools/handlers/unified_exec.rs"; line = 140;
      end_line = 140;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let tool_input = result.post_tool_use_input(&invocation.payload)?;" };
    { source = "core/src/tools/handlers/unified_exec.rs"; line = 142;
      end_line = 142;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let tool_response = result.post_tool_use_response(&tool_use_id, \
      &invocation.payload)?;" };
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 226;
      end_line = 226;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let prepared = parsed.prepare(self.lifetime)?;" };
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 290;
      end_line = 291;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let tool_cwd = \
      (!prepared.turn_environment.environment().is_remote()).then(|| \
      prepared.cwd.clone());" };
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 440;
      end_line = 440;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let cwd = args.resolve_cwd(environment)?;" };
    { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 172;
      end_line = 172;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let cwd = workdir.resolve_cwd(turn_environment)?;" };
    { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 145;
      end_line = 151;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = std::process::Command::new(&execution_command[0]) \
      .args(&execution_command[1..]) .env(\"BASH_ENV\", &startup) \
      .env(\"CODEX_TEST_LOGIN_PATH\", login_path) \
      .env_remove(\"CODEX_TEST_LOGIN_PATH_RESET\") .env(\"PATH\", \
      &path_dir) .output()?;" };
    { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 188;
      end_line = 194;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = std::process::Command::new(&command[0]) \
      .args(&command[1..]) .env(\"HOME\", temp_dir.path()) \
      .env(\"BASH_ENV\", startup) .env(\"CODEX_TEST_LOGIN_HOME\", \
      temp_dir.path()) .env_remove(\"SHLVL\") .output()?;" };
    { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 363;
      end_line = 363;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let environment = turn.initial_environments.ready_mut( 0);" };
    { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 435;
      end_line = 435;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let environment = turn.initial_environments.ready_mut( 0);" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 396;
      end_line = 396;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let environment = turn.initial_environments.ready_mut( 0);" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 473;
      end_line = 473;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let environment = turn.initial_environments.ready_mut( 0);" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 508;
      end_line = 508;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let environment = turn.initial_environments.ready_mut( 0);" };
    { source = "core/src/tools/network_approval.rs"; line = 1252;
      end_line = 1266;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let registration = session .services .network_approval \
      .register_call(ActiveNetworkApprovalCall { registration_id, turn_id: \
      turn.sub_id.clone(), root_turn_id: \
      turn.turn_metadata_state.root_turn_id(), trigger, tool_name, \
      command, environment_id, permission_profile, environments: \
      environments.clone(), cancellation_token: \
      cancellation_token.clone(), });" };
    { source = "core/src/tools/network_approval_tests.rs"; line = 141;
      end_line = 150;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let timing = turn .turn_timing_state .direct_tool_timings \
      .start_turn_direct_call( \"execution-2\", &turn.sub_id, \
      ToolBatchTiming::default(), started, Some(CriticalPath::default()), \
      );" };
    { source = "core/src/tools/orchestrator.rs"; line = 234;
      end_line = 243;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let escalated_profile = (file_system != baseline && file_system != \
      baseline.materialize_project_roots_with_path_uris(workspace_roots)) \
      .then(|| { \
      PermissionProfile::from_runtime_permissions_with_enforcement( \
      permission_profile.enforcement(), &file_system, \
      permission_profile.network_sandbox_policy(), ) });" };
    { source = "core/src/tools/parallel.rs"; line = 145;
      end_line = 150;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let file_backed_tool_audio = self .step_context .turn .config \
      .features .enabled(codex_features::Feature::FileBackedToolAudio);" };
    { source = "core/src/tools/parallel.rs"; line = 206;
      end_line = 206;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let registered_tool = \
      step_context.tool_router.registered_tool(&call.tool_name);" };
    { source = "core/src/tools/parallel.rs"; line = 247;
      end_line = 256;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let work = turn .turn_timing_state .direct_tool_timings \
      .start_turn_direct_call( &call.call_id, &turn.sub_id, timing.batch, \
      started, turn.turn_timing_state.snapshot_path(started), );" };
    { source = "core/src/tools/parallel.rs"; line = 387;
      end_line = 398;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let code_mode_stage = (admitted_timing.is_some() && \
      dispatch_tool_name.is_default_namespace() && matches!( \
      dispatch_tool_name.name.as_str(), PUBLIC_TOOL_NAME | WAIT_TOOL_NAME \
      )) .then(|| { session.services.critical_path_blockers.observe( \
      &turn.turn_timing_state, \
      session.services.elicitations.tool_results.subscribe(), ) });" };
    { source = "core/src/tools/parallel.rs"; line = 433;
      end_line = 500;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let completion = async move { let mut tool_call_timing_guard = \
      tool_call_timing_guard; let join_error = |err| { \
      drop(call_state.invocation.take()); Self::tool_task_join_error(err) \
      }; let mut result = tokio::select! { res = &mut dispatch_handle => \
      res.map_err(join_error)?, _ = cancellation_token.cancelled() => { if \
      finishes_on_cancellation || \
      call_state.terminal_outcome.get().is_some() || \
      dispatch_handle.is_finished() { \
      dispatch_handle.await.map_err(join_error)? } else { let secs = \
      started.elapsed().as_secs_f32().max(0.1); \
      abort_dispatch_span.record(\"aborted\", true); \
      dispatch_handle.abort(); match dispatch_handle.await { Ok(result) => \
      result, Err(err) if err.is_cancelled() => { \
      record_result_ready(&abort_turn.sub_id, &call.tool_name, \
      &call.call_id); \
      Err(ToolDispatchError::Aborted(ToolAbort::User(secs))) } Err(err) => \
      Err(Self::tool_task_join_error(err).into()), } } }, }; let \
      _reservation = call_state.invocation.take(); if \
      cancellation_token.is_cancelled() && !matches!(result, \
      Err(ToolDispatchError::Aborted(_))) && \
      call_state.terminal_outcome.get().is_none() { result = \
      Err(ToolDispatchError::Aborted(ToolAbort::User( \
      started.elapsed().as_secs_f32().max(0.1), ))); } let mut result = \
      match result { Ok(output) => Ok(output), \
      Err(ToolDispatchError::Call(error)) => Err(error), \
      Err(ToolDispatchError::Aborted(stop)) => { if \
      call_state.terminal_outcome.set(ToolCallOutcome::Aborted).is_ok() { \
      notify_tool_aborted( &abort_session, &abort_turn, &call.call_id, \
      &call.tool_name, abort_source, ) .await; } \
      Ok(Self::stopped_response(&call, stop)) } }; if let Some(timing) = \
      tool_call_timing_guard.as_mut() && let Some(handler_duration_ms) = \
      timing.finish() && let Ok(result) = &mut result { \
      result.result.set_handler_duration_ms(handler_duration_ms); } result \
      } .instrument(dispatch_span.or_current());" };
    { source = "core/src/tools/registry.rs"; line = 491;
      end_line = 491;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let info = tool.runtime.search_info()?;" };
    { source = "core/src/tools/registry_tests.rs"; line = 580;
      end_line = 581;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let payload = handler .with_updated_hook_input(&invocation, \
      serde_json::json!({ \"message\": \"rewritten\" }))?;" };
    { source = "core/src/tools/registry_tests.rs"; line = 1461;
      end_line = 1461;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let environment = turn.initial_environments.ready_mut( 0);" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 702;
      end_line = 705;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(&rewritten[0]) .args(&rewritten[1..]) \
      .env_remove(key) .output()?;" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 893;
      end_line = 897;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(&rewritten[0]) .args(&rewritten[1..]) \
      .env_clear() .envs(&env) .output()?;" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 965;
      end_line = 969;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(&rewritten[0]) .args(&rewritten[1..]) \
      .env_clear() .envs(&env) .output()?;" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1007;
      end_line = 1012;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = Command::new(&command[0]) .args(&command[1..]) \
      .current_dir(dir.path()) .env_clear() .envs(env) .output()?;" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1063;
      end_line = 1068;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(&command[0]) .args(&command[1..]) \
      .current_dir(dir.path()) .env_clear() .envs(&case_env) .output()?;" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1338;
      end_line = 1342;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(&rewritten[0]) .args(&rewritten[1..]) \
      .env_clear() .envs(&env) .output()?;" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1356;
      end_line = 1356;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut permissions = \
      std::fs::metadata(&system_startup_zsh)?.permissions();" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1385;
      end_line = 1389;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(&system_rewritten[0]) \
      .args(&system_rewritten[1..]) .env_clear() .envs(&startup_env) \
      .output()?;" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1438;
      end_line = 1442;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(&rewritten[0]) .args(&rewritten[1..]) \
      .env_clear() .envs(env) .output()?;" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1800;
      end_line = 1803;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(&rewritten[0]) .args(&rewritten[1..]) \
      .env(\"PATH\", path) .output()?;" };
    { source = "core/src/tools/sandboxing.rs"; line = 60;
      end_line = 60;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let s = serde_json::to_string(key).ok()?;" };
    { source = "core/src/tools/spec_plan.rs"; line = 239;
      end_line = 247;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let registered_mcp_tools = \
      session.services.mcp_handler_cache.append_mcp_tools( mcp, \
      &turn_context.config, apps_enabled, \
      &mcp.config().mcp_server_catalog, can_defer_tools, \
      session.services.mcp_manager.shared_definitions(), &mut registry, );" };
    { source = "core/src/tools/spec_plan.rs"; line = 371;
      end_line = 371;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let direct_allowed = !omitted.contains(ToolExposures::DIRECT);" };
    { source = "core/src/tools/spec_plan.rs"; line = 424;
      end_line = 424;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut exposures = \
      ToolExposures::ALL.difference(*omitted_exposures);" };
    { source = "core/src/tools/spec_plan.rs"; line = 1002;
      end_line = 1005;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let web_search_mode = (!suppress_native && \
      !standalone_web_search_available && \
      turn_context.provider.capabilities().web_search) \
      .then_some(turn_context.config.web_search_mode.value());" };
    { source = "core/src/tools/spec_plan.rs"; line = 1891;
      end_line = 1894;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let lookup_enabled = turn_context .config .features \
      .enabled(Feature::ModelCatalogLookup);" };
    { source = "core/src/tools/spec_plan.rs"; line = 1899;
      end_line = 1902;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let hide_model_catalog_in_context = turn_context .config .features \
      .enabled(Feature::HideModelCatalogInContext);" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 823;
      end_line = 823;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let primary = turn.initial_environments.ready_mut( 0);" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 831;
      end_line = 831;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let secondary = turn.initial_environments.ready_mut( 1);" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1202;
      end_line = 1202;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let environment = turn.initial_environments.ready_mut( 0);" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1235;
      end_line = 1235;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let environment = turn.initial_environments.ready_mut( 0);" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4001;
      end_line = 4001;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let registration = step.mcp.prepare_call(&server, \
      \"search_service.web_run\")?;" };
    { source = "core/src/tools/tool_dispatch_trace.rs"; line = 28;
      end_line = 32;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let context = invocation .session .services .rollout_thread_trace \
      .start_tool_dispatch_trace(|| tool_dispatch_invocation(invocation));" };
    { source = "core/src/tools/user_messaging.rs"; line = 163;
      end_line = 163;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let text = payload.tool_input.get(\"text\")?.as_str()?;" };
    { source = "core/src/unified_exec/async_watcher.rs"; line = 288;
      end_line = 288;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let emit = !chunk.is_empty();" };
    { source = "core/src/unified_exec/mod_tests.rs"; line = 475;
      end_line = 475;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let environment = turn.initial_environments.resolve_env( None)?;" };
    { source = "core/src/unified_exec/mod_tests.rs"; line = 476;
      end_line = 481;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let prepared = ParsedExecCommand::parse( r#\"{\"cmd\":\"echo \
      pending\",\"sandbox_permissions\":\"require_escalated\",\"justification\":\"test\"}\"#, \
      &session, &context.step_context, environment, \
      )?.prepare(ExecCommandLifetime::Interactive)?;" };
    { source = "core/src/unified_exec/mod_tests.rs"; line = 1145;
      end_line = 1145;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = result?.truncated_output(DEFAULT_MAX_OUTPUT_TOKENS);" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 598;
      end_line = 601;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let lookup = context .step_context .turn \
      .plugin_attribution_for_executor_command(command, &cwd, \
      file_system.as_ref());" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 757;
      end_line = 757;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let delivery = (!attribution_interrupted).then(|| \
      elicitations.tool_results.subscribe());" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 1117;
      end_line = 1117;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let has_input = !request.input.is_empty();" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 1148;
      end_line = 1148;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let time_ms = request.yield_time_ms.max(MIN_YIELD_TIME_MS);" };
    { source = "core/src/unified_exec/stdin_approval_tests.rs"; line = 235;
      end_line = 235;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let snapshot = turn.config.cwd.join(\"shell-snapshot.sh\");" };
  ]
