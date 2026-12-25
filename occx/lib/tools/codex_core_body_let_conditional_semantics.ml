(* Completeness deepening round 42 (2026-12-25, tools
   line): body-level let conditional/block bindings
   [let <pattern> = if <condition> { .. } else
   { .. };] and [let <pattern> = { .. };]
   (514 occurrences over 17 of the 18 owning crates;
   see codex_body_let_conditional_semantics for the
   census definition, the 64,250 primary-lens total
   and the shared semantic core).  This module bodies
   the core share: 175 occurrences
   (test-file 23; core/tools 146, core/unified_exec 29) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   (right-hand side head: [if]/[block]), pattern_kind
   ([ident]/[ident-mut]/[ident-typed]/[tuple]/
   [struct]), context (what immediately precedes the
   binding), terminator (what follows the conditional/
   block: [semicolon]/[method-chain]/[try-semicolon])
   and binding text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  ococ overlap: none (OCaml [let .. = if ..
   then .. else ..] has no branch braces, its block
   form is [begin .. end], and it has no [if let]
   condition); registered only, no replacement. *)

open Codex_body_let_conditional_semantics

let bodied_occurrences = 175

let all_occurrences : let_conditional list = [

  { source = "core/src/tools/approvals.rs"; line = 951; end_line = 959;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let reason = if changes .keys() .all(|path| \
      directory.resolve_uri(path).is_some()) { reason } else { let \
      action = reason.as_deref().unwrap_or(\"Apply proposed file \
      edits\"); Some(format!(\"{action} on {environment_id:?} in \
      {cwd}\")) };" };
  { source = "core/src/tools/approvals_tests.rs"; line = 162; end_line = 187;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = if reviewer == ApprovalsReviewer::User { \
      tokio::select! { resolution = &mut approval => \
      panic!(\"expected a user prompt, got {resolution:?}\"), event \
      = events.recv() => { let \
      codex_protocol::protocol::EventMsg::ExecApprovalRequest(request) \
      = event.context(\"receive user prompt\")?.msg else { \
      panic!(\"expected a command approval prompt\"); }; \
      assert_eq!(request.cwd, \
      codex_utils_path_uri::LegacyAppPathString::from(cwd)); \
      assert_eq!(request.command, vec![\"npm\", \"install\"]); \
      session.notify_approval(&request.call_id, \
      ReviewDecision::Approved).await; } } ApprovalResolution { \
      decision: ReviewDecision::Approved, source: \
      ApprovalResolutionSource::User, cancellation_reason: None, } \
      } else { ApprovalResolution { decision: \
      ReviewDecision::Approved, source: \
      ApprovalResolutionSource::Guardian, cancellation_reason: \
      None, } };" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 240; end_line = 252;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let response = if wait_until_cell_ready_for_dispatch( \
      &dispatch_gates, &cell_id, &cancellation_token, ) .await { \
      host.notify(call_id, cell_id, text, output_token_limit) \
      .await } else { remove_dispatch_gate(&dispatch_gates, \
      &cell_id); Err(\"code mode notification \
      cancelled\".to_string()) };" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 270; end_line = 274;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let outcome = if cancellation_token.is_cancelled() { \
      DispatchInterruption::Cancelled } else { \
      DispatchInterruption::CellClosed };" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 293; end_line = 322;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let invocation = { let dispatch_gate = \
      track_completeness.then(|| { dispatch_gates .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) }); if \
      dispatch_gate.as_ref().is_some_and(|gates| { \
      cancellation_token.is_cancelled() || \
      !gates.contains_key(&cell_id) }) { let outcome = if \
      cancellation_token.is_cancelled() { \
      DispatchInterruption::Cancelled } else { \
      DispatchInterruption::CellClosed }; \
      dispatch_trace.interruption = Some(outcome); return; } \
      span.in_scope(|| { dispatch_trace.interruption = None; \
      host.submit_tool( invocation, step_context, \
      dispatch_trace.call_id.clone(), cancellation_token.clone(), ) \
      }) .instrument(span) };" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 303; end_line = 307;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let outcome = if cancellation_token.is_cancelled() { \
      DispatchInterruption::Cancelled } else { \
      DispatchInterruption::CellClosed };" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 392; end_line = 396;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let payload = if is_exec_tool_name(&tool_name) { \
      Err(format!(\"{PUBLIC_TOOL_NAME} cannot invoke itself\")) } \
      else { build_nested_tool_payload(tool_kind, &tool_name, \
      input) };" };
  { source = "core/src/tools/code_mode/wait_handler.rs"; line = 128; end_line = 150;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "method-chain";
    text = "let wait_response = if args.terminate { code_mode \
      .terminate(codex_code_mode::TerminateRequest { cell_id: \
      cell_id.clone(), max_output_tokens: args.max_tokens, }) \
      .await } else { code_mode .wait( codex_code_mode::WaitRequest \
      { cell_id: cell_id.clone(), yield_time_ms: \
      args.yield_time_ms, max_output_tokens: args.max_tokens, }, \
      step_context.preempt.clone(), ) .await } .map_err(|error| { \
      telemetry.finish( false); \
      FunctionCallError::RespondToModel(error) })?;" };
  { source = "core/src/tools/events.rs"; line = 266; end_line = 270;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let status = if output.exit_code == 0 { \
      PatchApplyStatus::Completed } else { PatchApplyStatus::Failed \
      };" };
  { source = "core/src/tools/events.rs"; line = 394; end_line = 398;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let result = if exit_code == 0 { Ok(content) } else { \
      Err(FunctionCallError::RespondToModel(content)) };" };
  { source = "core/src/tools/events.rs"; line = 442; end_line = 449;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let normalized = if msg == \"rejected by user\" { match self \
      { Self::UnifiedExec { .. } => \"exec command rejected by \
      user\".to_string(), Self::ApplyPatch { .. } => \"patch \
      rejected by user\".to_string(), } } else { msg };" };
  { source = "core/src/tools/events.rs"; line = 613; end_line = 632;
    kind = "block"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (should_emit_turn_diff, unified_diff) = { let mut guard = \
      tracker.lock().await; let had_unified_diff = \
      guard.has_unified_diff(); let tracker_changed = match \
      tracker_update { TurnDiffTrackerUpdate::Track(delta) => { \
      guard.track_delta(cwd.environment_id.as_str(), delta); true } \
      TurnDiffTrackerUpdate::Invalidate => { guard.invalidate(); \
      true } TurnDiffTrackerUpdate::None => false, }; let \
      unified_diff = guard.get_unified_diff(); ( tracker_changed && \
      (had_unified_diff || unified_diff.is_some()), \
      unified_diff.unwrap_or_default(), ) };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 908; end_line = 912;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let call = if at_pending_call_limit { \
      ExecutedToolCall::truncated(call.name, original_bytes, 0) } \
      else { call };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 333; end_line = 440;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let calls = if let Some(cached) = \
      retry_cache.get(&key).or_else(|| retained.map(|r| &r.calls)) \
      { if !pending_outputs.remove(&key) { continue; } \
      cached.clone() } else { let mut runtime_cell_id = None; let \
      mut output_item_id = None; let mut calls = Vec::new(); let \
      mut call_index_by_id = HashMap::new(); let mut \
      truncated_call_index_by_id = HashMap::new(); if let \
      Some(output_cell_id) = state.output_cells.remove(call_id) && \
      let Some(cell) = state.cells.get_mut(&output_cell_id) { \
      cell_id = cell.originating_call_id.clone(); runtime_cell_id = \
      Some(output_cell_id.clone()); let matches_input = \
      input_indices .get(call_id) .copied() .flatten() \
      .is_some_and(|input_index| { input_index < index && \
      cell_id.as_deref().is_some_and(|origin| { \
      code_mode_input_matches_output( &items[input_index], item, \
      origin, &output_cell_id, ) }) }); let valid_output = \
      output_counts.get(call_id) == Some(&1) && matches_input; if \
      !valid_output { cell.completion = CellCompletion::Incomplete; \
      cell.truncated_metadata_binding_valid = false; } if \
      cell.truncated_metadata_binding_valid && \
      cell.output_item_id.as_ref() == item.id() { output_item_id = \
      cell.output_item_id.take(); } let pending_calls = \
      cell.pending_calls.len(); for (call_id, mut call) in \
      cell.pending_calls.drain(..) { if matches!(call.arguments(), \
      ExecutedToolCallArguments::Raw(_)) { \
      call_index_by_id.insert(call_id, calls.len()); } else if \
      cell.truncated_metadata_binding_valid && \
      !call.has_tool_result_metadata() { \
      truncated_call_index_by_id.insert(call_id, calls.len()); } if \
      output_item_id.is_none() { \
      ResultBodyTurn::discard_call(&state.body_turn, &mut call); } \
      calls.push(call); } complete = cell.completion == \
      CellCompletion::Complete && (state.can_prove_wait_completion \
      || matches!(item, ResponseItem::CustomToolCallOutput { .. \
      })); let has_retained_truncated_calls = \
      state.retained_calls.values().any(|retained| { \
      retained.runtime_cell_id.as_ref() == Some(&output_cell_id) && \
      !retained.truncated_call_index_by_id.is_empty() }); let \
      keep_truncated_binding = \
      cell.truncated_metadata_binding_valid && \
      cell.observed_truncated_call && (!cell.dispatch_closed || \
      !truncated_call_index_by_id.is_empty() || \
      has_retained_truncated_calls); if matches!( cell.completion, \
      CellCompletion::Complete | CellCompletion::Incomplete ) && \
      !keep_truncated_binding { \
      state.cells.remove(&output_cell_id); } \
      state.pending_nested_calls = \
      state.pending_nested_calls.saturating_sub(pending_calls); \
      state .output_cells .retain(|_, registered_cell_id| \
      registered_cell_id != &output_cell_id); } if calls.is_empty() \
      && !complete { continue; } retry_cache.insert(key.clone(), \
      calls.clone()); state.retained_calls.insert( key, \
      RetainedToolCalls { output_item_id, calls: calls.clone(), \
      complete, cell_id: cell_id.clone(), runtime_cell_id, \
      call_index_by_id, truncated_call_index_by_id, \
      late_truncated_indices: HashSet::new(), \
      result_metadata_updated: false, }, ); calls };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 143; end_line = 147;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = if omit { \
      ExecutedToolCall::truncated(recorded.name, bytes, 0) } else { \
      recorded };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1069; end_line = 1073;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let history = if fresh { InitialHistory::New } else { \
      InitialHistory::Forked(Vec::new()) };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1163; end_line = 1167;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let input = if index == 0 { exec_input(call_id) } else { \
      wait_input(call_id, &cell_id) };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1168; end_line = 1172;
    kind = "if"; pattern_kind = "ident-mut"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut expected_output = if index == 0 { \
      exec_output(call_id) } else { output(call_id) };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1178; end_line = 1178;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let original_bytes = if truncated && index == 1 { 9_000 } \
      else { 2 };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1179; end_line = 1187;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let call = if truncated && index == 1 { \
      ExecutedToolCall::truncated( \"nested_tool\".to_string(), \
      original_bytes, 8_192, ) } else { \
      ExecutedToolCall::new(\"nested_tool\".to_string(), json!({})) \
      };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1740; end_line = 1747;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let later_call = if call_before_wait { let call = \
      record_nested_call(&recorder, &cell, \"later\"); \
      recorder.register_cell(&cell, \"wait-1\"); call } else { \
      recorder.register_cell(&cell, \"wait-1\"); \
      record_nested_call(&recorder, &cell, \"later\") };" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 643; end_line = 650;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let sandbox_route = if \
      turn_environment.environment().is_remote() { \
      PatchSandboxRoute::ExecutorManaged } else { \
      PatchSandboxRoute::Platform(windows_sandbox_level_for_legacy_checks( \
      turn_environment.config().windows_sandbox_type, \
      turn_environment.config().windows_sandbox_level, )) };" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 704; end_line = 708;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let needs_root = { let mut diff = tracker.lock().await; \
      diff.update_environment_count(step.environments.turn_environments().count()); \
      diff.needs_display_root(environment_id) };" };
  { source = "core/src/tools/handlers/apply_patch_spec.rs"; line = 10; end_line = 17;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let definition = if include_environment_id { \
      APPLY_PATCH_LARK_GRAMMAR.replace( \"start: begin_patch hunk+ \
      end_patch\", \"start: begin_patch environment_id? hunk+ \
      end_patch\\nenvironment_id: \\\"*** Environment ID: \\\" \
      filename LF\", ) } else { \
      APPLY_PATCH_LARK_GRAMMAR.to_string() };" };
  { source = "core/src/tools/handlers/dynamic.rs"; line = 314; end_line = 326;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prev_entry = { let mut active = \
      session.active_turn.lock().await; if \
      cancellation_token.is_cancelled() { return None; } match \
      active.as_mut() { Some(at) => { let mut ts = \
      at.turn_state.lock().await; \
      ts.insert_pending_dynamic_tool(call_id.clone(), tx_response) \
      } None => return None, } };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 219; end_line = 228;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let source_name = if self .definition .exposure \
      .environment_id(self.definition.tool_info.server_key()) \
      .is_some() { \
      self.definition.tool_info.callable_namespace.as_str() } else \
      { source_name };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 304; end_line = 340;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let encrypted_call = if let Some(call) = native_call { if \
      !matches!(call.as_ref(), \
      codex_protocol::models::ResponseItem::FunctionCall { name, \
      namespace, arguments, call_id: original_id, .. } if arguments \
      == &payload && original_id == call_id.as_str() && \
      ToolName::new(namespace.clone(), \
      name).with_default_namespace() == self.tool_name()) || \
      prepared.is_some_and(|p| { p.tool_info().tool.input_schema != \
      self.definition.tool_info.tool.input_schema }) { return \
      Err(FunctionCallError::RespondToModel( \"Encrypted MCP call \
      or schema changed before approval\".to_owned(), )); } let \
      specs = step_context.tool_router.model_visible_specs(); let \
      namespace = specs .iter() .find_map(|spec| match spec { \
      ToolSpec::Namespace(ns) if ns.name == \
      self.tool_info().callable_namespace => { Some(ns) } _ => \
      None, }) .ok_or_else(|| { FunctionCallError::RespondToModel( \
      \"Missing encrypted MCP declaration\".to_owned(), ) })?; \
      Some(crate::guardian::EncryptedMcpCall { call, connector_id: \
      self.tool_info().connector_id.clone(), declaration: \
      Arc::new(namespace.clone()), }) } else { None };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 578; end_line = 582;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prefix_bytes = if is_inline_url { 0 } else { \
      \"data:;base64,\".len() + mime_type.len() };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 588; end_line = 592;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let image_url = if is_inline_url { payload.to_owned() } else \
      { format!(\"data:{};base64,{payload}\", \
      mime_type.to_ascii_lowercase()) };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 726; end_line = 730;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool = if agent_plugin { \
      agent_plugin_mcp_tool_to_responses_api_tool(&tool_name, \
      &tool_info.tool)? } else { \
      mcp_tool_to_responses_api_tool(&tool_name, &tool_info.tool, \
      schema_max_bytes)? };" };
  { source = "core/src/tools/handlers/mcp_resource/read_mcp_resource.rs"; line = 103; end_line = 122;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "method-chain";
    text = "let result = if let Some(origin_call_id) = origin_call_id { \
      if !self.include_origin_call_id || server_key != \
      &codex_mcp::McpServerKey::unscoped(codex_mcp::CODEX_APPS_MCP_SERVER_NAME) \
      { return Err(FunctionCallError::RespondToModel( \
      \"origin_call_id requires codex_apps\".to_string(), )); } \
      session .services .mcp_runtime \
      .read_resource_link(session.thread_id, &origin_call_id, \
      params) .await } else { mcp.read_resource(server_key, \
      params).await } .map_err(|err| { \
      FunctionCallError::RespondToModel(format!(\"resources/read \
      failed: {err:#}\")) })?;" };
  { source = "core/src/tools/handlers/mcp_resource_spec.rs"; line = 119; end_line = 129;
    kind = "if"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (server, uri) = if include_origin_call_id { ( \"MCP \
      server name exactly as configured.\", \"Resource URI from a \
      resource listing or resource_link.\", ) } else { ( \"MCP \
      server name exactly as configured. Must match the 'server' \
      field returned by list_mcp_resources.\", \"Resource URI to \
      read. Must be one of the URIs returned by \
      list_mcp_resources.\", ) };" };
  { source = "core/src/tools/handlers/mod.rs"; line = 358; end_line = 363;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let sandbox_permissions = if effective_permissions.is_some() \
      && !sandbox_permissions.uses_additional_permissions() { \
      SandboxPermissions::WithAdditionalPermissions } else { \
      sandbox_permissions };" };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 52; end_line = 62;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "method-chain";
    text = "let owner = if receiver_agent.is_some() { local_agent_control \
      .resolve_agent_session_id(agent_id, None) .await } else { \
      local_agent_control .owned_live_thread(agent_id) .await \
      .map(|thread| Some(thread.session.session_id())) } \
      .map_err(|err| collab_agent_error(agent_id, err))?;" };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 86; end_line = 97;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (previous_status, result) = if close_unloaded { let \
      result = \
      local_agent_control.close_unloaded_agent(agent_id).await; \
      (AgentStatus::NotFound, result) } else { let previous_status \
      = match local_agent_control.owned_live_thread(agent_id).await \
      { Ok(thread) => thread.agent_status().await, Err(_) => \
      AgentStatus::NotFound, }; let result = \
      local_agent_control.close_agent(agent_id).await; \
      (previous_status, result) };" };
  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 67; end_line = 80;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let residency_pin = if receiver_agent.is_some() { \
      local_agent_control \
      .ensure_agent_in_session(receiver_thread_id) .await \
      .map_err(|err| collab_agent_error(receiver_thread_id, err))?; \
      let resume_config = build_agent_resume_config(turn.as_ref()) \
      .map_err(FunctionCallError::RespondToModel)?; \
      local_agent_control .ensure_v2_agent_loaded(resume_config, \
      receiver_thread_id, None) .await .map_err(|err| \
      collab_agent_error(receiver_thread_id, err))? } else { None \
      };" };
  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 123; end_line = 130;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let status = if result .as_ref() .is_err_and(|err| \
      matches!(err.details(), \
      CodexErrorDetails::InternalAgentDied)) { \
      AgentStatus::NotFound } else { thread.agent_status().await };" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 178; end_line = 209;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let statuses = if !initial_final_statuses.is_empty() { \
      initial_final_statuses } else { let mut futures = \
      FuturesUnordered::new(); for (id, rx) in \
      status_rxs.into_iter() { \
      futures.push(wait_for_final_status(id, rx)); } let mut \
      results = Vec::new(); let deadline = Instant::now() + \
      Duration::from_millis(timeout_ms as u64); loop { match \
      timeout_at(deadline, futures.next()).await { \
      Ok(Some(Ok(Some(result)))) => { results.push(result); break; \
      } Ok(Some(Ok(None))) => continue, Ok(Some(Err(err))) => \
      return Err(err), Ok(None) | Err(_) => break, } } if \
      !results.is_empty() { loop { match \
      futures.next().now_or_never() { Some(Some(Ok(Some(result)))) \
      => results.push(result), Some(Some(Ok(None))) => continue, \
      Some(Some(Err(err))) => return Err(err), Some(None) | None => \
      break, } } } results };" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 128; end_line = 135;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let inherited_model_guidance = if \
      options.model_catalog_in_context { options \
      .expose_spawn_agent_model_overrides \
      .then_some(SPAWN_AGENT_INHERITED_MODEL_GUIDANCE_V2) } else { \
      (options.expose_spawn_agent_model_overrides && \
      !options.hide_agent_type_model_reasoning) \
      .then_some(SPAWN_AGENT_INHERITED_MODEL_GUIDANCE) };" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 748; end_line = 761;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool_description = if model_catalog_in_context { format!( \
      r#\"\n        Spawn a sub-agent for a well-scoped task. \
      {return_value_description} \
      {inherited_model_guidance}\n{model_catalog_guidance}\"# ) } \
      else { let available_models_description = \
      available_models_description.unwrap_or_default(); format!( \
      r#\"\n        {available_models_description}\n        Spawn a \
      sub-agent for a well-scoped task. {return_value_description} \
      {inherited_model_guidance}\"# ) };" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 770; end_line = 776;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let agent_role_usage_hint = if model_catalog_in_context { \
      \"\" } else if available_models_description.is_some() { \
      \"\\nAgent-role guidance below only helps choose which agent \
      to use after spawning is already authorized; it never \
      authorizes spawning by itself.\" } else { \"\\n\" };" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 827; end_line = 835;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (catalog_prefix, catalog_suffix) = if \
      model_catalog_in_context { (String::new(), \
      format!(\"\\n{model_catalog_guidance}\")) } else { let \
      available_models_description = \
      available_models_description.unwrap_or_default(); ( \
      format!(\"        {available_models_description}\\n\"), \
      String::new(), ) };" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 836; end_line = 854;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool_description = if let Some(description) = description \
      { format!( r#\"\n{catalog_prefix}        \
      {description}\n{inherited_model_guidance}{catalog_suffix}\"# \
      ) } else { format!( r#\"\n{catalog_prefix}        Spawns an \
      agent to work on the specified task. If your current task is \
      `/root/task1` and you spawn_agent with task_name \"task_3\" \
      the agent will have canonical task name \
      `/root/task1/task_3`.\nYou are then able to refer to this \
      agent as `task_3` or `/root/task1/task_3` interchangeably. \
      However an agent `/root/task2/task_3` would only be able to \
      communicate with this agent via its canonical name \
      `/root/task1/task_3`.\nThe spawned agent will have the same \
      tools as you and the ability to spawn its own \
      subagents.\n{inherited_model_guidance}{catalog_suffix}\nIt \
      will be able to send you and other running agents messages, \
      and its final answer will be provided to you when it \
      finishes.\nThe new agent's canonical task name will be \
      provided to it along with the message.\n\nNote that passing \
      `fork_turns=\"none\"` will not pass any surrounding context \
      to the spawned subagent, which may cause the agent to lack \
      the context it needs to complete its task, whereas \
      `fork_turns=\"all\"` will provide the subagent with all \
      surrounding context.\"# ) };" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 904; end_line = 908;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let reasoning_efforts_suffix = if efforts.is_empty() { \
      String::new() } else { format!(\" Reasoning efforts: \
      {efforts}.\") };" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 915; end_line = 919;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let service_tiers_suffix = if service_tiers.is_empty() { \
      String::new() } else { format!(\" Service tiers: \
      {service_tiers}.\") };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4838; end_line = 4843;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let environment_permission_profile = if \
      turn.permission_profile() == PermissionProfile::read_only() { \
      PermissionProfile::workspace_write() } else { \
      PermissionProfile::read_only() };" };
  { source = "core/src/tools/handlers/multi_agents_v2/send_message.rs"; line = 38; end_line = 44;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mode = if \
      invocation.step_context.turn.multi_agent_version == \
      codex_protocol::protocol::MultiAgentVersion::V3 { \
      MessageDeliveryMode::WakeWorker } else { \
      MessageDeliveryMode::QueueOnly };" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 192; end_line = 199;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = if hide_agent_metadata { \
      SpawnAgentResult::HiddenMetadata { task_name } } else { \
      SpawnAgentResult::WithNickname { task_name, nickname, } };" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 192; end_line = 218;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool = if self.presentation == \
      ToolSuggestPresentation::RecommendationContext { let \
      plugin_id = tool.id().to_string(); let plugins_config = \
      turn.config.plugins_config_input(); match \
      codex_core_plugins::hydrate_selected_recommended_plugin_install_metadata( \
      &session .services .plugins_manager \
      .remote_plugin_service_config(&plugins_config), install_auth, \
      tool, ) .await { Ok(Some(tool)) => tool, Ok(None) => return \
      Err(recommended_plugins_no_longer_available()), Err(err) => { \
      warn!( plugin_id, error = %err, \"failed to hydrate selected \
      recommended plugin install metadata\" ); return \
      Err(recommended_plugin_metadata_retryable()); } } } else { \
      tool };" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 271; end_line = 275;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let completed = if user_confirmed { \
      verify_request_plugin_install_completed(&session, &turn, mcp, \
      &tool, install_auth).await } else { false };" };
  { source = "core/src/tools/handlers/shell_spec.rs"; line = 36; end_line = 40;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let yield_time_ms_description = if cfg!(windows) { \"Maximum \
      time to wait before returning a session ID for a \
      still-running command. Commands that finish sooner return \
      immediately. For ordinary commands, omit this parameter to \
      use the 10000 ms default. Effective range on Windows is \
      10000-30000 ms.\" } else { \"Wait before yielding output. \
      Defaults to 10000 ms; effective range is 250-30000 ms.\" };" };
  { source = "core/src/tools/handlers/shell_spec.rs"; line = 157; end_line = 167;
    kind = "if"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (targeting, id_description) = if per_environment_context \
      { ( \"`environment_id` is required when more than one \
      environment is attached.\", ENVIRONMENT_ID_DESCRIPTION, ) } \
      else { ( \"Use environment_id to target a specific attached \
      environment; omit it to use the primary environment.\", \
      LEGACY_ENVIRONMENT_ID_DESCRIPTION, ) };" };
  { source = "core/src/tools/handlers/shell_spec.rs"; line = 245; end_line = 249;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let sandbox_permissions_description = if \
      exec_permission_approvals_enabled { \"Per-command sandbox \
      override. Defaults to `use_default`; use \
      `with_additional_permissions` with `additional_permissions`, \
      or `require_escalated` for unsandboxed execution.\" } else { \
      \"Per-command sandbox override. Defaults to `use_default`; \
      use `require_escalated` for unsandboxed execution.\" };" };
  { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 21; end_line = 29;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let description = if cfg!(windows) { format!( \"Runs a \
      command in a PTY, returning output or a session ID for \
      ongoing interaction.{}\", \
      windows_shell_guidance_description() ) } else { \"Runs a \
      command in a PTY, returning output or a session ID for \
      ongoing interaction.\" .to_string() };" };
  { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 30; end_line = 34;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let yield_time_ms_description = if cfg!(windows) { \"Maximum \
      time to wait before returning a session ID for a \
      still-running command. Commands that finish sooner return \
      immediately. For ordinary commands, omit this parameter to \
      use the 10000 ms default. Effective range on Windows is \
      10000-30000 ms.\" } else { \"Wait before yielding output. \
      Defaults to 10000 ms; effective range is 250-30000 ms.\" };" };
  { source = "core/src/tools/handlers/sleep.rs"; line = 110; end_line = 130;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let sleep_result = if pending_activity.is_some() { Ok(true) } \
      else { let sleep = \
      session.services.time_provider.sleep(SleepRequest { \
      thread_id: session.thread_id, turn_id: turn.sub_id.clone(), \
      call_id: item.id(), duration: \
      Duration::from_millis(args.duration_ms), }); \
      tokio::pin!(sleep); tokio::select! { result = &mut sleep => \
      result.map(|()| false), result = activity_rx.changed() => { \
      if result.is_ok() { Ok(true) } else { sleep.await.map(|()| \
      false) } } } };" };
  { source = "core/src/tools/handlers/sleep.rs"; line = 145; end_line = 149;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let message = if interrupted { \"Sleep interrupted by new \
      input.\" } else { \"Sleep completed.\" };" };
  { source = "core/src/tools/handlers/test_sync.rs"; line = 157; end_line = 179;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let barrier = { let mut map = barrier_map().lock().await; \
      match map.entry(barrier_id.clone()) { Entry::Occupied(entry) \
      => { let state = entry.get(); if state.participants != \
      args.participants { let existing = state.participants; return \
      Err(FunctionCallError::RespondToModel(format!( \"barrier \
      {barrier_id} already registered with {existing} \
      participants\" ))); } state.barrier.clone() } \
      Entry::Vacant(entry) => { let barrier = \
      Arc::new(Barrier::new(args.participants)); \
      entry.insert(BarrierState { barrier: barrier.clone(), \
      participants: args.participants, }); barrier } } };" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 356; end_line = 366;
    kind = "if"; pattern_kind = "ident-mut"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut description = if let ToolSpec::Namespace(namespace) = \
      spec.as_ref() && !namespace.description.trim().is_empty() { \
      codex_code_mode::description_with_instructions( \
      &definition.description, definition.signature.as_deref(), \
      namespace.description.trim(), ) } else { \
      definition.description.clone() };" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 396; end_line = 424;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let matches = if self.search_infos.is_empty() { Vec::new() } \
      else { let mut index = self .index .get_or_init(|| { let \
      (index_tx, index_rx) = watch::channel(None); let search_infos \
      = Arc::clone(&self.search_infos); \
      tokio::task::spawn_blocking(move || { let index = \
      Arc::new(ToolSearchIndex::new(&search_infos)); let _ = \
      index_tx.send(Some(index)); }); index_rx }) .clone(); let \
      index = index .wait_for(Option::is_some) .await \
      .map_err(|err| { FunctionCallError::Fatal(format!(\"tool \
      search index task failed: {err}\")) })? .clone() \
      .ok_or_else(|| { FunctionCallError::Fatal(\"tool search index \
      task returned no index\".into()) })?; \
      index.scorer.matches(&index.embedder.embed(query)) };" };
  { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 35; end_line = 39;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let first_build = { let mut search = \
      pin!(handler.search(\"Create events\", 1, select)); \
      assert!(futures::poll!(&mut search).is_pending()); \
      handler.index.get().unwrap().clone() };" };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 48; end_line = 85;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let source_descriptions = if source_descriptions.is_empty() { \
      \"None currently enabled.\".to_string() } else { let \
      reserved_name_bytes = source_descriptions.keys().fold( \
      source_descriptions.len().saturating_sub(1), |reserved, name| \
      reserved.saturating_add(2).saturating_add(name.len()), ); let \
      mut description_budget = \
      MAX_TOOL_SEARCH_SOURCE_DESCRIPTION_BYTES.saturating_sub(reserved_name_bytes); \
      let mut rendered = String::new(); for (name, description) in \
      source_descriptions { let separator_bytes = \
      usize::from(!rendered.is_empty()); let required = \
      separator_bytes.saturating_add(2).saturating_add(name.len()); \
      if required > \
      MAX_TOOL_SEARCH_SOURCE_DESCRIPTION_BYTES.saturating_sub(rendered.len()) \
      { continue; } if !rendered.is_empty() { rendered.push('\\n'); \
      } rendered.push_str(\"- \"); rendered.push_str(&name); if let \
      Some(description) = description && description_budget >= 2 { \
      rendered.push_str(\": \"); description_budget -= 2; let \
      bounded_description = \
      take_bytes_at_char_boundary(&description, \
      description_budget); rendered.push_str(bounded_description); \
      description_budget -= bounded_description.len(); } } rendered \
      };" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 478; end_line = 484;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let mode = if session.enabled(Feature::ShellSnapshotV2) { \
      \"v2\" } else if session.enabled(Feature::ShellSnapshot) { \
      \"v1\" } else { \"disabled\" };" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 200; end_line = 204;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let image_detail = if use_original_detail { \
      ImageDetail::Original } else { DEFAULT_IMAGE_DETAIL };" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 278; end_line = 285;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let value = if self.unified_image_budget { \
      serde_json::json!({ \"image_url\": self.image_url }) } else { \
      serde_json::json!({ \"image_url\": self.image_url, \
      \"detail\": self.image_detail }) };" };
  { source = "core/src/tools/network_approval.rs"; line = 384; end_line = 403;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let queued = { let mut approvals = self .service \
      .pending_host_approvals .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); let \
      queue = approvals .manual_prompts \
      .entry(self.key.host.clone()) .or_insert_with(|| \
      Arc::new(Semaphore::new( 1))); if let Ok(permit) = \
      Arc::clone(queue).try_acquire_owned() { self.prompt_permit = \
      Some(permit); None } else { Some(( Arc::clone(queue), \
      session.hold_queued_network_approval(turn, timing_call_id), \
      )) } };" };
  { source = "core/src/tools/network_approval.rs"; line = 746; end_line = 750;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let owner_call = if let Some(execution_id) = \
      blocked.execution_id.as_deref() { \
      self.resolve_active_call_by_execution_id(execution_id).await \
      } else { self.resolve_single_active_call().await };" };
  { source = "core/src/tools/network_approval.rs"; line = 892; end_line = 906;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cwd = if let Some(cwd) = owner_call .as_ref() \
      .and_then(|owner_call| \
      owner_call.trigger.cwd.to_abs_path().ok()) { cwd } else { \
      review_environments .turn_environments() .find(|environment| \
      environment.selection.environment_id == environment_id) \
      .and_then(|environment| environment.cwd().to_abs_path().ok()) \
      .unwrap_or_else(|| { #[allow(deprecated)] \
      turn_context.cwd.clone() }) };" };
  { source = "core/src/tools/network_approval.rs"; line = 956; end_line = 969;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let approval_result = if let Some(owner_call) = &owner_call { \
      let Some(result) = owner_call .cancellation_token \
      .run_until_cancelled(approval) .await else { \
      pending_owner.complete(PendingApprovalDecision::Deny); return \
      NetworkDecision::deny(REASON_NOT_ALLOWED); }; result } else { \
      approval.await };" };
  { source = "core/src/tools/network_approval.rs"; line = 986; end_line = 993;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let telemetry_decision = if matches!( err.details(), \
      codex_protocol::error::CodexErrorDetails::TurnAborted ) { \
      ReviewDecision::Abort } else { \
      ReviewDecision::denied(\"network approval failed\") };" };
  { source = "core/src/tools/network_approval.rs"; line = 995; end_line = 1002;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let rejection = if matches!( err.details(), \
      codex_protocol::error::CodexErrorDetails::TurnAborted ) { \
      \"rejected by user\".to_string() } else { format!(\"Error \
      while requesting approval: {err}\") };" };
  { source = "core/src/tools/network_approval.rs"; line = 1028; end_line = 1042;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let _commit_permit = if matches!( &approval_decision, \
      ReviewDecision::Approved | \
      ReviewDecision::ApprovedExecpolicyAmendment { .. } | \
      ReviewDecision::ApprovedForSession | \
      ReviewDecision::NetworkPolicyAmendment { .. } ) { let \
      Ok(permit) = self.session_policy_commit.acquire().await else \
      { pending_owner.complete(PendingApprovalDecision::Deny); \
      return NetworkDecision::deny(REASON_NOT_ALLOWED); }; \
      Some(permit) } else { None };" };
  { source = "core/src/tools/network_approval.rs"; line = 1319; end_line = 1357;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let network = if let Some(owner_spec) = owner_spec.as_ref() { \
      if controller.is_some() { network .or_else(|| { session \
      .services .network_proxy .load_full() .map(|controller| \
      controller.proxy()) }) .ok_or_else(|| { ToolError::Rejected( \
      \"environment network policy requires its configured \
      controller proxy\" .to_string(), ) })? } else { let \
      executor_os = Platform::from_platform_os( \
      environment.and_then(|environment| \
      environment.executor_platform_os.as_deref()), ); owner_spec \
      .executor_proxy( executor_os, \
      session.services.network_proxy_audit_metadata.clone(), None, \
      ) .map_err(|error| { ToolError::Rejected(format!( \"failed to \
      build environment network policy: {error}\" )) })? } } else \
      if let Some(network) = network { network } else { return \
      Ok(None); };" };
  { source = "core/src/tools/network_approval.rs"; line = 1393; end_line = 1397;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let credential_masking = if \
      turn.config.features.enabled(Feature::CredentialMasking) { \
      network_proxy.credential_masking } else { \
      RemoteCredentialMasking::Disabled };" };
  { source = "core/src/tools/orchestrator.rs"; line = 149; end_line = 154;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let permissions = if executor_managed_process_sandbox { \
      permission_profile.clone() } else { \
      environment.permission_profile_with_workspace_roots() };" };
  { source = "core/src/tools/orchestrator.rs"; line = 220; end_line = 247;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (escalated_profile, writable_root_metadata) = if \
      sandbox_override == \
      SandboxOverride::EscalatedSandboxWithRestrictions { let \
      context = environment.sandbox_context( None); let \
      policy_context = context.policy_context(); let baseline = \
      permission_profile.file_system_sandbox_policy(); let \
      file_system = baseline.for_approved_command(&policy_context); \
      let writable_root_metadata = \
      file_system_root(&policy_context).is_some_and(|root| { \
      file_system.can_write_path(&root, &policy_context) && \
      PROTECTED_METADATA_PATH_NAMES.iter().any(|name| { \
      root.join_descendant(name) .is_ok_and(|path| \
      file_system.can_write_path(&path, &policy_context)) }) }); \
      let escalated_profile = (file_system != baseline && \
      file_system != \
      baseline.materialize_project_roots_with_path_uris(workspace_roots)) \
      .then(|| { \
      PermissionProfile::from_runtime_permissions_with_enforcement( \
      permission_profile.enforcement(), &file_system, \
      permission_profile.network_sandbox_policy(), ) }); \
      (escalated_profile, writable_root_metadata) } else { (None, \
      false) };" };
  { source = "core/src/tools/orchestrator.rs"; line = 269; end_line = 293;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let managed_network_active = if owner_network_policy { \
      turn_ctx .config .permissions .network .as_ref() \
      .is_some_and(NetworkProxySpec::enabled) || sandbox_config \
      .network_policy .as_ref() .is_some_and(|policy| \
      policy.requires_proxy) || (network_approval_spec.is_some() || \
      tool .sandbox_permissions(req) \
      .requires_escalated_permissions()) && \
      effective_network_sandbox_policy( \
      permission_profile.network_sandbox_policy(), \
      network_approval_spec .as_ref() .and_then(|spec| \
      spec.trigger.additional_permissions.as_ref()), ) \
      .is_enabled() } else { \
      turn_ctx.network_for(permission_profile).is_some() };" };
  { source = "core/src/tools/orchestrator.rs"; line = 310; end_line = 314;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let local_selection = if sandbox_requested { \
      platform_selection } else { \
      SandboxSelection::Explicit(SandboxType::None) };" };
  { source = "core/src/tools/orchestrator.rs"; line = 331; end_line = 335;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let codex_sandbox_exe = if cfg!(windows) { \
      turn_ctx.config.codex_self_exe.as_ref() } else { \
      turn_ctx.config.codex_linux_sandbox_exe.as_ref() };" };
  { source = "core/src/tools/orchestrator.rs"; line = 384; end_line = 390;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let network_approval_context = if managed_network_active { \
      network_policy_decision .as_ref() \
      .and_then(network_approval_context_from_payload) } else { \
      None };" };
  { source = "core/src/tools/orchestrator.rs"; line = 436; end_line = 444;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let retry_reason = if let Some(network_approval_context) = \
      network_approval_context.as_ref() { format!( \"Network access \
      to \\\"{}\\\" is blocked by policy.\", \
      network_approval_context.host ) } else { \
      build_denial_reason_from_output(output.as_ref()) };" };
  { source = "core/src/tools/orchestrator.rs"; line = 461; end_line = 481;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let retry_attempt = if !has_denied_reads { if let \
      ApprovalAction::ExecCommand { sandbox_permissions, \
      additional_permissions, .. } = &mut action { \
      *sandbox_permissions = SandboxPermissions::RequireEscalated; \
      *additional_permissions = None; } SandboxAttempt { \
      local_selection: \
      SandboxSelection::Explicit(SandboxType::None), \
      sandbox_requested: false, sandbox_exe: None, \
      ..initial_attempt } } else { initial_attempt };" };
  { source = "core/src/tools/parallel.rs"; line = 347; end_line = 359;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let guard = if supports_parallel { Either::Left( lock.read() \
      .instrument(trace_span!(\"tool_dispatch.parallel_lock\")) \
      .await, ) } else { Either::Right( lock.write() \
      .instrument(trace_span!(\"tool_dispatch.exclusive_lock\")) \
      .await, ) };" };
  { source = "core/src/tools/parallel.rs"; line = 882; end_line = 899;
    kind = "if"; pattern_kind = "ident-typed"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handler: Arc<dyn CoreToolRuntime> = if dynamic { \
      Arc::new( crate::tools::handlers::DynamicToolHandler::new( \
      &codex_protocol::dynamic_tools::DynamicToolFunctionSpec { \
      name: \"test_tool\".into(), description: \
      \"test\".to_string(), input_schema: \
      serde_json::json!({\"type\": \"object\"}), output_schema: \
      None, defer_loading: false, }, ) .expect(\"dynamic \
      handler\"), ) } else { \
      Arc::new(crate::tools::code_mode::CodeModeWaitHandler::new( \
      None, None, )) };" };
  { source = "core/src/tools/registry.rs"; line = 734; end_line = 739;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let spec = if let Some(spec) = tool.runtime.immutable_spec() \
      { spec.as_ref() } else { owned_spec = tool.runtime.spec(); \
      &owned_spec };" };
  { source = "core/src/tools/registry.rs"; line = 813; end_line = 823;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let reservation = if let Some(state) = &call_state { \
      &state.invocation } else { standalone = \
      crate::agent::host::InvocationReservation::default(); \
      standalone.reserve( &invocation.session, \
      &invocation.step_context.turn, &invocation.call_id, )?; \
      &standalone };" };
  { source = "core/src/tools/registry.rs"; line = 1129; end_line = 1133;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let outcome = if tool.finishes_on_cancellation() && \
      cancellation_token.is_cancelled() { ToolCallOutcome::Aborted \
      } else { lifecycle_outcome };" };
  { source = "core/src/tools/registry.rs"; line = 1137; end_line = 1141;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let payload = if success && let Ok(output) = &mut result { \
      output.post_tool_use_payload.take() } else { None };" };
  { source = "core/src/tools/registry.rs"; line = 1143; end_line = 1162;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let post_tool_use_outcome = if let Ok(output) = &mut result \
      && output.result.committed_tool_name().is_some() { \
      finish.await; match post.await { Ok(outcome) => outcome, \
      Err(_) => { output.result = \
      Box::new(AbortedToolOutput::by_user( &tool_name, \
      handler_started_at.elapsed().as_secs_f32().max(0.1), )); None \
      } } } else { let outcome = post.await?; finish.await; outcome \
      };" };
  { source = "core/src/tools/registry.rs"; line = 1190; end_line = 1194;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let status = if success { ExecutionStatus::Completed } else { \
      ExecutionStatus::Failed };" };
  { source = "core/src/tools/registry_tests.rs"; line = 849; end_line = 853;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let expected_rewrite = if expected == arguments { \
      hook_rewrote_input } else { true };" };
  { source = "core/src/tools/registry_tests.rs"; line = 1425; end_line = 1429;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let pre_hooks = if post_hook { vec![] } else { \
      vec![hook.clone()] };" };
  { source = "core/src/tools/registry_tests.rs"; line = 1532; end_line = 1536;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = if post_hook { ToolCallOutcome::Completed { \
      success: true } } else { ToolCallOutcome::Aborted };" };
  { source = "core/src/tools/router.rs"; line = 318; end_line = 326;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let alternate = if tool_name.is_default_namespace() { \
      request_tool_namespace(name) .or_else(|| \
      mcp_resource_tool_namespace(name)) .map(|namespace| \
      ToolName::namespaced(namespace, name)) } else { \
      mcp_resource_tool_namespace(name) .filter(|namespace| \
      tool_name.namespace.as_deref() == Some(*namespace)) .map(|_| \
      ToolName::plain(name).with_default_namespace()) };" };
  { source = "core/src/tools/router.rs"; line = 542; end_line = 542;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let incremental_tools = if incremental_tools { \"true\" } \
      else { \"false\" };" };
  { source = "core/src/tools/runtimes/apply_patch.rs"; line = 169; end_line = 178;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let local_backend = if attempt.sandbox_requested && !remote { \
      attempt.manager.select_initial( attempt.permissions, \
      SandboxablePreference::Auto, attempt.windows_sandbox_type, \
      attempt.enforce_managed_network, ) } else { SandboxType::None \
      };" };
  { source = "core/src/tools/runtimes/apply_patch.rs"; line = 236; end_line = 244;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let sandbox_denied = if local_backend == SandboxType::None { \
      attempt.sandbox_requested && \
      is_likely_executor_managed_sandbox_denied(&output) } else { \
      SandboxDenial::detect(local_backend, &output) \
      .inspect(SandboxDenial::record) .is_some() };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 328; end_line = 328;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let brokered_zsh_flag = if flag == \"-lc\" { \"-lfc\" } else \
      { \"-fc\" };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 329; end_line = 333;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let original_shell_flag = if brokered && \
      original_shell_is_zsh { brokered_zsh_flag } else { \"-c\" };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 365; end_line = 447;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (env_captures, replayed_startup_capture, env_exports) = \
      if brokered { let bash_env_key = \
      SNAPSHOT_ORIGINAL_BASH_ENV_ENV_KEY; let posix_env_key = \
      SNAPSHOT_ORIGINAL_POSIX_ENV_ENV_KEY; let startup_env_key = if \
      session_shell.shell_type == ShellType::Sh && \
      env.contains_key(posix_env_key) { posix_env_key } else { \
      bash_env_key }; let alternate_startup_env_key = if \
      startup_env_key == posix_env_key { bash_env_key } else { \
      posix_env_key }; let zdotdir_key = \
      SNAPSHOT_ORIGINAL_ZDOTDIR_ENV_KEY; let expand_env_function = \
      posix_env_path_expansion_function(); ( format!( \
      r#\"__CODEX_SNAPSHOT_ORIGINAL_ENV_SET=\"${{ENV+x}}\"\n__CODEX_SNAPSHOT_ORIGINAL_ENV=\"${{ENV-}}\"\n{expand_env_function}\n__codex_snapshot_expand_env_with_zdotdir() \
      (\n  if [ -n \"${{{zdotdir_key}+x}}\" ]; then\n    export \
      ZDOTDIR=\"${{{zdotdir_key}}}\"\n  elif [ -n \
      \"${{ZSH_VERSION-}}\" ] && [ \"${{ZDOTDIR-}}\" = /dev/null ]; \
      then\n    unset ZDOTDIR\n  fi\n  __codex_snapshot_expand_env \
      \"$1\"\n)\n__CODEX_SNAPSHOT_PROTECTED_ENV=$(\n  \
      __codex_snapshot_expand_env_with_zdotdir \
      \"${{{startup_env_key}-}}\"\n)\n__CODEX_SNAPSHOT_ALTERNATE_PROTECTED_ENV=$(\n \
       __codex_snapshot_expand_env_with_zdotdir \
      \"${{{alternate_startup_env_key}-}}\"\n)\"# ), \
      \"__CODEX_SNAPSHOT_REPLAYED_BASH_ENV=\\\"${BASH_ENV-}\\\"\".to_string(), \
      format!( r#\"__CODEX_SNAPSHOT_CURRENT_ENV=$(\n  \
      __codex_snapshot_expand_env_with_zdotdir \
      \"${{ENV-}}\"\n)\n__CODEX_SNAPSHOT_ORIGINAL_EXPANDED_ENV=$(\n \
       __codex_snapshot_expand_env_with_zdotdir \
      \"$__CODEX_SNAPSHOT_ORIGINAL_ENV\"\n)\n__CODEX_SNAPSHOT_REPLAYED_PROTECTED_ENV=$(\n \
       __codex_snapshot_expand_env_with_zdotdir \
      \"$__CODEX_SNAPSHOT_REPLAYED_BASH_ENV\"\n)\nunset -f \
      __codex_snapshot_expand_env \
      __codex_snapshot_expand_env_with_zdotdir\n__codex_snapshot_env_is_protected() \
      (\n  for __codex_protected_env in \\\n    \
      \"$__CODEX_SNAPSHOT_PROTECTED_ENV\" \\\n    \
      \"$__CODEX_SNAPSHOT_ALTERNATE_PROTECTED_ENV\" \\\n    \
      \"$__CODEX_SNAPSHOT_REPLAYED_PROTECTED_ENV\"; do\n    if [ -n \
      \"$__codex_protected_env\" ] &&\n      {{ [ \"$1\" = \
      \"$__codex_protected_env\" ] ||\n        [ \"$1\" -ef \
      \"$__codex_protected_env\" ] 2>/dev/null; }}; then\n      \
      return 0\n    fi\n  done\n  return 1\n)\nif \
      __codex_snapshot_env_is_protected \
      \"$__CODEX_SNAPSHOT_CURRENT_ENV\"; then\n  if [ -n \
      \"$__CODEX_SNAPSHOT_ORIGINAL_ENV_SET\" ] &&\n    ! \
      __codex_snapshot_env_is_protected \
      \"$__CODEX_SNAPSHOT_ORIGINAL_EXPANDED_ENV\"; then\n    \
      builtin export ENV=\"$__CODEX_SNAPSHOT_ORIGINAL_ENV\" \
      2>/dev/null ||\n      command export \
      ENV=\"$__CODEX_SNAPSHOT_ORIGINAL_ENV\" || exit 1\n    [ \
      \"${{ENV-}}\" = \"$__CODEX_SNAPSHOT_ORIGINAL_ENV\" ] || exit \
      1\n  else\n    builtin unset ENV 2>/dev/null || command unset \
      ENV || exit 1\n    [ -z \"${{ENV+x}}\" ] || exit 1\n  \
      fi\nfi\nunset -f __codex_snapshot_env_is_protected\nunset \
      __CODEX_SNAPSHOT_ORIGINAL_ENV_SET \
      __CODEX_SNAPSHOT_ORIGINAL_ENV \\\n  \
      __CODEX_SNAPSHOT_PROTECTED_ENV \
      __CODEX_SNAPSHOT_ALTERNATE_PROTECTED_ENV \\\n  \
      __CODEX_SNAPSHOT_REPLAYED_BASH_ENV \
      __CODEX_SNAPSHOT_REPLAYED_PROTECTED_ENV \\\n  \
      __CODEX_SNAPSHOT_CURRENT_ENV \
      __CODEX_SNAPSHOT_ORIGINAL_EXPANDED_ENV \\\n  {bash_env_key} \
      {posix_env_key}\"# ), ) } else { (String::new(), \
      String::new(), String::new()) };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 368; end_line = 373;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let startup_env_key = if session_shell.shell_type == \
      ShellType::Sh && env.contains_key(posix_env_key) { \
      posix_env_key } else { bash_env_key };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 374; end_line = 378;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let alternate_startup_env_key = if startup_env_key == \
      posix_env_key { bash_env_key } else { posix_env_key };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 448; end_line = 455;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let zsh_startup_exports = if brokered && \
      session_shell.shell_type == ShellType::Zsh { let key = \
      SNAPSHOT_ORIGINAL_ZDOTDIR_ENV_KEY; format!( \"if [ -n \
      \\\"${{{key}+x}}\\\" ]; then\\n  export \
      ZDOTDIR=\\\"${{{key}}}\\\"\\nelif [ \\\"${{ZDOTDIR-}}\\\" = \
      /dev/null ]; then\\n  unset ZDOTDIR\\nfi\\nunset {key}\" ) } \
      else { String::new() };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 458; end_line = 462;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outer_brokered_credential_exports = if brokered { \
      build_brokered_credential_exports(env, false) } else { \
      String::new() };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 463; end_line = 467;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let inner_brokered_credential_exports = if brokered { \
      build_brokered_credential_exports(env, true) } else { \
      String::new() };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 468; end_line = 472;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let original_script = if \
      !inner_brokered_credential_exports.is_empty() { \
      format!(\"{inner_brokered_credential_exports}\\n{}\", \
      command[2]) } else { command[2].clone() };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 491; end_line = 496;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let run_original = if reuse_session_shell { original_script } \
      else { let original_script = \
      shell_single_quote(&original_script); format!(\"exec \
      '{original_shell}' {original_shell_flag} \
      '{original_script}'{trailing_args}\") };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 497; end_line = 503;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let rewritten_script = if override_exports.is_empty() { \
      format!(\"if . '{snapshot_path}' >/dev/null 2>&1; then :; \
      fi\\n\\n{run_original}\") } else { format!( \
      \"{override_captures}\\n\\nif . '{snapshot_path}' >/dev/null \
      2>&1; then :; \
      fi\\n\\n{override_exports}\\n\\n{run_original}\" ) };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 505; end_line = 509;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let wrapper_flag = if brokered && session_shell.shell_type == \
      ShellType::Zsh { brokered_zsh_flag } else { \"-c\" };" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 257; end_line = 261;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let shell = if credential_broker_available { requested_shell \
      } else { environment_shell };" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 264; end_line = 290;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let shell_snapshot = if environment_is_remote || \
      credential_broker_available && \
      launch_sandbox_permissions.requires_escalated_permissions() { \
      None } else { let native_cwd = prepared .cwd .to_abs_path() \
      .map_err(|err| ToolError::Rejected(err.to_string()))?; \
      prepared .turn_environment .shell_snapshot( &native_cwd, \
      base_command, shell, &ctx.step_context.turn.config, \
      Some(ShellSnapshotSandbox::new( attempt, managed_network, \
      &prepared.turn_environment.selection.environment_id, \
      prepared.permissions.additional_permissions.as_ref(), )), ) \
      .await };" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 296; end_line = 305;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let snapshot_credential_context = if let Some(snapshot) = \
      shell_snapshot.as_ref() && (managed_network.is_some() || \
      prepared.resolved.shell.is_posix_login()) { \
      Some(snapshot.restore_credentials( &mut env, \
      prepared.turn_environment.shell_environment_policy(), )) } \
      else { None };" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 436; end_line = 445;
    kind = "block"; pattern_kind = "ident"; context = "after-attribute";
    terminator = "semicolon";
    text = "let runtime_path_prepends = { let mut runtime_path_prepends = \
      RuntimePathPrepends::default(); if !environment_is_remote { \
      crate::tools::runtimes::apply_package_path_prepend( &mut env, \
      &mut runtime_path_prepends, ); } runtime_path_prepends };" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 505; end_line = 505;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let outcome = if snapshot_used { \"used\" } else { \
      \"fallback\" };" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 540; end_line = 553;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let command = if matches!(requested_shell.shell_type, \
      ShellType::PowerShell) { if attempt.sandbox_requested && \
      windows_sandbox == WindowsSandboxSelection::Mxc && let [_, \
      .., flag, script] = command.as_mut_slice() && \
      flag.eq_ignore_ascii_case(\"-Command\") { \
      script.insert_str(0, \
      include_str!(\"../../../assets/tools/mxc_pwsh_cwd.ps1\")); } \
      prefix_powershell_script_with_utf8(&command) } else { command \
      };" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 595; end_line = 602;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let permissions = if attempt.sandbox_override == \
      SandboxOverride::EscalatedSandboxWithRestrictions && \
      attempt.exec_server_permissions != \
      prepared.turn_environment.permission_profile() { \
      permissions.with_filesystem_escalation() } else { permissions \
      };" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 610; end_line = 640;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "method-chain";
    text = "let request = if executor_managed { attempt \
      .env_for_exec_server( command, prepared.cwd.clone(), env, \
      prepared_route.map(|route| route.portable), \
      network_proxy_launch, additional_permissions.as_ref(), \
      options, ) .await } else { let command = SandboxCommand { \
      program: program.as_str().into(), args: args.to_vec(), cwd: \
      prepared.cwd.clone(), env, managed_network: prepared_route, \
      additional_permissions, }; attempt .env_for( command, \
      options, managed_network, \
      Some(&prepared.turn_environment.selection.environment_id), ) \
      .await } .map_err(ToolError::Codex)?;" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 685; end_line = 711;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let message = if credential_masking == \
      RemoteCredentialMasking::Disabled { format!( \"Credential \
      masking is unavailable on environment `{environment_id}` \
      because its exec-server does not support it. This command \
      will run with unmasked credentials.\" ) } else if \
      !proxy_config.credential_masking_enabled() { format!( \
      \"Credential masking is unavailable for this network proxy \
      configuration on environment `{environment_id}`. This command \
      will run with unmasked credentials.\" ) } else if !matches!( \
      prepared.resolved.shell.shell.shell_type, ShellType::Bash | \
      ShellType::Zsh ) { format!( \"Credential masking is \
      unavailable for shell `{}` on environment `{environment_id}`. \
      This command will run with unmasked credentials.\", \
      prepared.resolved.shell.shell.name(), ) } else if match \
      prepared.resolved.shell.shell.shell_type { ShellType::Bash => \
      prepared.resolved.shell.use_login_shell || \
      req.shell_snapshot.is_some(), ShellType::Zsh => \
      !prepared.resolved.shell.use_login_shell || \
      req.shell_snapshot.is_none(), ShellType::Sh | \
      ShellType::PowerShell | ShellType::Cmd => true, } { format!( \
      \"Credential masking is unavailable for this shell startup on \
      environment `{environment_id}`. This command will run with \
      unmasked credentials.\" ) } else { return; };" };
  { source = "core/src/tools/runtimes/unified_exec/launch.rs"; line = 110; end_line = 129;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let plugin_attribution = if \
      req.turn_environment.environment().is_remote() { let \
      file_system = req .turn_environment .environment() \
      .get_filesystem_without_reconnect(); ctx.step_context .turn \
      .plugin_attribution_for_executor_command( \
      &req.resolved.command, &req.cwd, file_system.as_ref(), ) \
      .await } else { req.cwd.to_abs_path().ok().and_then(|cwd| { \
      ctx.step_context .turn \
      .plugin_attribution_for_command(&req.resolved.command, &cwd) \
      }) };" };
  { source = "core/src/tools/runtimes/unified_exec/snapshot_metrics.rs"; line = 37; end_line = 51;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let state = if brokered { \"protected\" } else { match \
      prepared.turn_environment.shell_snapshot.peek() { None => \
      \"prewarm_pending\", Some(Some(snapshot)) if \
      &snapshot.shell_environment_policy == \
      prepared.turn_environment.shell_environment_policy() => { \
      \"prewarm_ready\" } Some(_) => \"unavailable\", } };" };
  { source = "core/src/tools/sandboxing.rs"; line = 97; end_line = 101;
    kind = "block"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let already_approved = { let store = \
      services.tool_approvals.lock().await; keys.iter() .all(|key| \
      matches!(store.get(key), \
      Some(ReviewDecision::ApprovedForSession))) };" };
  { source = "core/src/tools/spec_plan.rs"; line = 595; end_line = 619;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let search_exposure = if tool_search_enabled(model_info, \
      &registry) && registry.entries().any(|tool| { \
      tool.runtime.tool_name() != tool_search_name && \
      tool.exposure.is_deferred() && (!search_owned || \
      !is_request_or_resource_tool(tool)) && \
      tool.runtime.search_info().is_some() }) { Some( if \
      turn_context .config .features \
      .enabled(Feature::CodeModeToolSearch) { \
      tool_exposure_with_namespace_override( turn_context, \
      tool_search_name.clone(), ToolExposure::Direct, ) } else { \
      ToolExposure::Direct }, ) } else { None };" };
  { source = "core/src/tools/spec_plan.rs"; line = 646; end_line = 651;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let spec = if let Some(spec) = tool.runtime.immutable_spec() \
      { spec.as_ref() } else { owned_spec = tool.runtime.spec(); \
      &owned_spec };" };
  { source = "core/src/tools/spec_plan.rs"; line = 720; end_line = 725;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let spec = if let Some(spec) = tool.runtime.immutable_spec() \
      { spec.as_ref() } else { owned_spec = tool.runtime.spec(); \
      &owned_spec };" };
  { source = "core/src/tools/spec_plan.rs"; line = 765; end_line = 782;
    kind = "if"; pattern_kind = "tuple"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let (model_visible_specs, child_management_tools) = if \
      registry.tool_policy.dynamic_tools_only { let specs = \
      registry .entries() .map(|tool| \
      Arc::unwrap_or_clone(tool.spec())) .collect(); (specs, \
      Vec::new()) } else { ( build_model_visible_specs( \
      turn_context, model_info, &registry, &code_mode_tool_names, \
      hosted_specs, ), \
      required_child_management_tool_names(turn_context, \
      model_info), ) };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1322; end_line = 1329;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let deferred_tool_discovery = if code_mode_nested_tool_specs \
      .iter() .any(|(spec, _)| matches!(spec.as_ref(), \
      ToolSpec::ToolSearch { .. })) { \
      codex_code_mode::DeferredToolDiscovery::RankedSearch } else { \
      codex_code_mode::DeferredToolDiscovery::Catalog };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1340; end_line = 1345;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let image_detail_visibility = if \
      unified_image_budget_enabled(&turn_context.config.features, \
      model_info) { codex_code_mode::ImageDetailVisibility::Hidden \
      } else { codex_code_mode::ImageDetailVisibility::Visible };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1351; end_line = 1358;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let catalog_format = if model_info \
      .code_mode_all_tools_schema .unwrap_or_else(|| \
      features.enabled(Feature::CodeModeAllToolsSchema)) { \
      codex_code_mode::ToolCatalogFormat::Structured } else { \
      codex_code_mode::ToolCatalogFormat::Legacy };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1530; end_line = 1534;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let executor_platform_os = if environments.next().is_none() { \
      environment.executor_platform_os.as_deref() } else { None };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1590; end_line = 1604;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let namespace = if context .model_info \
      .experimental_supported_tools .iter() .any(|tool| tool == \
      DEFERRED_MCP_RESOURCE_TOOLS) && !context .mcp .tools() \
      .iter() .any(|tool| tool.callable_namespace == \
      MCP_RESOURCE_NAMESPACE) { McpResourceToolNamespace::McpUtils \
      } else { McpResourceToolNamespace::Functions };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1676; end_line = 1680;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let message_namespace = if catalog_uses_message_user { \
      AsyncUserToolNamespace::MessageUser } else { \
      AsyncUserToolNamespace::Functions };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1684; end_line = 1688;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let model_only_message_exposure = if can_defer_user_messages \
      { ToolExposure::DeferredModelOnly } else { \
      ToolExposure::DirectModelOnly };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1749; end_line = 1753;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handler = if exposure == ToolExposure::Deferred { \
      code_mode } else { GetAdditionalContext::NativeSearch };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1810; end_line = 1817;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let exposure = if \
      features.enabled(Feature::DeferCurrentTimeTool) && \
      exec_enabled(mode, registry) && \
      !is_excluded_from_code_mode(turn_context, \
      &handler.tool_name()) { ToolExposure::Deferred } else { \
      ToolExposure::Direct };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1943; end_line = 1947;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let exposure = if tools_in_code_mode { ToolExposure::Direct } \
      else { ToolExposure::DirectModelOnly };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1949; end_line = 1956;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let native_review = if turn_context .config \
      .guardian_native_multi_agent_history_enabled() { \
      NativeReview::Required } else { NativeReview::Disabled };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1958; end_line = 1968;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let spawn_allowed = if native_tools { \
      context.tool_policy.allows(&ToolName::new( \
      tool_namespace.map(str::to_owned), \"spawn_agent\", )) } else \
      { context.mcp.tools().iter().any(|tool| { tool.tool.name == \
      \"spawn_agent\" && \
      context.tool_policy.allows(&tool.canonical_tool_name()) }) };" };
  { source = "core/src/tools/spec_plan.rs"; line = 2063; end_line = 2067;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let stop = if v3 { StopAgentHandler } else { \
      InterruptAgentHandler };" };
  { source = "core/src/tools/spec_plan.rs"; line = 2090; end_line = 2094;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let exposure = if context.can_defer_tools { \
      ToolExposure::Deferred } else { ToolExposure::Direct };" };
  { source = "core/src/tools/spec_plan.rs"; line = 2171; end_line = 2179;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let source_listing = if turn_context .config .features \
      .enabled(Feature::DeferredToolWorldState) { \
      ToolSearchSourceListing::Omit } else { \
      ToolSearchSourceListing::Include };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1189; end_line = 1189;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let opposite_host_os = if cfg!(windows) { \"linux\" } else { \
      \"windows\" };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1324; end_line = 1330;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected_description = if per_environment { \
      Some(ENVIRONMENT_ID_DESCRIPTION) } else if tool.name == \
      \"request_permissions\" || environment_count > 1 { \
      Some(LEGACY_ENVIRONMENT_ID_DESCRIPTION) } else { None };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1443; end_line = 1447;
    kind = "if"; pattern_kind = "ident-typed"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected_clock_functions: &[&str] = if defer_current_time \
      || code_mode_only { &[\"sleep\"] } else { &[\"curr_time\", \
      \"sleep\"] };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1538; end_line = 1542;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected_admitted = if direct_only { \
      ToolExposure::DirectModelOnly } else { ToolExposure::Deferred \
      };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1943; end_line = 1947;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (registered, absent, exposure) = if \
      deferred_resource_tools { (namespaced, plain, \
      ToolExposure::Deferred) } else { (plain, namespaced, \
      ToolExposure::Direct) };" };
  { source = "core/src/tools/tool_namespaces_info.rs"; line = 65; end_line = 75;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (namespace_name, function_name) = if is_tool_search { \
      (TOOL_SEARCH_TOOL_NAME, TOOL_SEARCH_FUNCTION_NAME) } else { ( \
      tool_name .namespace .as_deref() \
      .unwrap_or(DEFAULT_FUNCTION_NAMESPACE), \
      tool_name.name.as_str(), ) };" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 375; end_line = 379;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let stdout = if fallback_output.is_empty() { \
      resolve_aggregated_output(&output_buffer, \
      &fallback_output).await } else { fallback_output };" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 380; end_line = 384;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let aggregated_output = if stdout.is_empty() { \
      message.clone() } else { format!(\"{stdout}\\n{message}\") };" };
  { source = "core/src/unified_exec/mod.rs"; line = 246; end_line = 250;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let yield_time_ms = if cfg!(windows) { \
      yield_time_ms.max(WINDOWS_INITIAL_EXEC_YIELD_TIME_FLOOR_MS) } \
      else { yield_time_ms };" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 186; end_line = 191;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let response_process_id = if process_started_alive && \
      !has_exited { Some(process_id) } else { \
      manager.release_process(process_id, &process).await; None };" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 899; end_line = 934;
    kind = "if"; pattern_kind = "ident"; context = "after-attribute";
    terminator = "semicolon";
    text = "let request = if tty { use std::ffi::OsStr; use \
      std::os::unix::ffi::OsStrExt; use \
      std::os::unix::fs::PermissionsExt; let helper = \
      dir.path().join(OsStr::from_bytes(b\"helper-\\xff\")); \
      std::fs::write(&helper, \"#!/bin/sh\\nexit 17\\n\")?; \
      std::fs::set_permissions(&helper, \
      std::fs::Permissions::from_mode(0o700))?; \
      std::os::unix::fs::symlink(\"/bin/false\", \
      helper.to_string_lossy().as_ref())?; \
      crate::exec::build_exec_request( crate::exec::ExecParams { \
      command: vec![\"/bin/false\".to_owned()], cwd: cwd.clone(), \
      expiration: request.expiration, capture_policy: \
      request.capture_policy, env: shell_env(), network: None, \
      network_environment_id: None, sandbox_permissions: \
      SandboxPermissions::UseDefault, windows_sandbox_level: \
      turn.windows_sandbox_level, justification: None, arg0: None, \
      }, &codex_protocol::models::PermissionProfile::read_only(), \
      &cwd, &[], &Some(helper), &None, SandboxType::None, false, ) \
      .await? .into_exec_request() } else { request };" };
  { source = "core/src/unified_exec/oneshot.rs"; line = 78; end_line = 101;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let result = { let mode = ExecMode::OneShot(&mut completion); \
      let mut execution = \
      Box::pin(manager.exec_command_inner(request, &context, \
      mode)); tokio::select! { biased; _ = \
      context.cancellation_token.cancelled() => { if let \
      Some(process) = process.get() { if !process.has_exited() && \
      let Err(err) = process.terminate_confirmed().await { \
      process.fail_and_terminate(err.to_string()); } \
      process.cancellation_token().cancel(); let _ = \
      execution.await; } return ( \
      Err(UnifiedExecError::process_failed(\"command \
      cancelled\".into())), \"cancelled\", ); } result = &mut \
      execution => result, } };" };
  { source = "core/src/unified_exec/oneshot.rs"; line = 103; end_line = 109;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = if completion.timed_out { \"timed_out\" } else \
      if result.is_ok() { \"exited\" } else { \"failed\" };" };
  { source = "core/src/unified_exec/output.rs"; line = 49; end_line = 53;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let notice = if truncated.contains(&marker) { String::new() } \
      else { format!(\"{marker}\\n\") };" };
  { source = "core/src/unified_exec/process.rs"; line = 425; end_line = 429;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let message = if snippet.is_empty() { format!(\"Process \
      exited with code {exit_code}\") } else { snippet };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 445; end_line = 450;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let id = if should_use_deterministic_process_ids() { \
      store.last_deterministic_id = \
      store.last_deterministic_id.max(999) + 1; \
      store.last_deterministic_id } else { \
      rand::rng().random_range(1_000..100_000) };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 462; end_line = 471;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let removed = { let mut store = \
      self.process_store.lock().await; let Entry::Occupied(entry) = \
      store.processes.entry(process_id) else { return; }; if \
      !Arc::ptr_eq(&entry.get().process, expected_process) { \
      return; } entry.remove() };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 596; end_line = 620;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let plugin_attribution = if \
      prepared.turn_environment.environment().is_remote() { let \
      file_system = \
      prepared.turn_environment.environment().get_filesystem(); let \
      lookup = context .step_context .turn \
      .plugin_attribution_for_executor_command(command, &cwd, \
      file_system.as_ref()); tokio::select! { biased; _ = \
      context.cancellation_token.cancelled(), if \
      completion.is_some() || publication.is_some() => { \
      attribution_interrupted = true; metrics_sidecar = None; None \
      } attribution = lookup => attribution, true = \
      stop_on_cancel(), if resumable => None, } } else { \
      cwd.to_abs_path().ok().and_then(|cwd| { context .step_context \
      .turn .plugin_attribution_for_command(command, &cwd) }) };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 632; end_line = 672;
    kind = "block"; pattern_kind = "ident-mut"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut begin = { let context = context.clone(); let process \
      = Arc::clone(&process); Box::pin(async move { let \
      model_context = context.step_context.model_context(); let mut \
      event_ctx = ToolEventCtx::new( context.session.as_ref(), \
      context.step_context.turn.as_ref(), \
      &context.step_context.settings.model_info, &context.call_id, \
      None, ); event_ctx.model_context = Some(&model_context); \
      event_ctx.proposal_started_at_ms = started_at_ms; if \
      started_at_ms.is_none() && matches!( process.sandbox_type(), \
      Some(SandboxType::WindowsRestrictedToken | \
      SandboxType::WindowsMxc) ) { event_ctx .turn \
      .turn_timing_state \
      .record_item_started(context.call_id.clone(), \
      launch_started_at_ms) .await; } \
      emitter.begin(event_ctx).await; let interaction = if \
      process.output_handles().drain_policy == \
      OutputDrainPolicy::WaitForOutputClosure { \
      Some(process.interaction_lock().lock_owned().await) } else { \
      None }; start_streaming_output(&process, &context); \
      interaction }) };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 662; end_line = 668;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let interaction = if process.output_handles().drain_policy == \
      OutputDrainPolicy::WaitForOutputClosure { \
      Some(process.interaction_lock().lock_owned().await) } else { \
      None };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 690; end_line = 698;
    kind = "if"; pattern_kind = "ident-mut"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut store = if process_stored { tokio::select! { biased; \
      true = stop_on_cancel(), if resumable => None, store = \
      self.process_store.lock() => Some(store), } } else { None };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 758; end_line = 783;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let collected_output = if let Some(completion) = \
      completion.as_mut() { let output = \
      Self::collect_one_shot_output( &process, delivery, \
      elicitations.command_timeouts.subscribe(), deadline, ) \
      .await; completion.timed_out = process.timed_out(); output } \
      else if let Some(output) = tokio::select! { biased; _ = \
      context.cancellation_token.cancelled() => None, output = \
      Self::collect_output_until_deadline( \
      process.output_handles(), delivery, deadline, ) => \
      Some(output), } { output } else if process_stored { return \
      Err(UnifiedExecError::Cancelled); } else { \
      process.output_drained_notify().notified().await; \
      HeadTailBuffer::default() };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 839; end_line = 950;
    kind = "if"; pattern_kind = "tuple"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let (response_process_id, exit_code) = if process_stored { \
      let retention = if completion.is_some() { \
      OutputRetention::UntilExit } else { \
      OutputRetention::UntilCollected }; match self \
      .refresh_process_state(process_id, &process, retention) \
      .await { ProcessStatus::Alive { process_id, .. } => \
      (Some(process_id), None), ProcessStatus::Exited { exit_code, \
      entry } => { entry.process.cancellation_token().cancel(); if \
      let Err(message) = \
      finish_deferred_network_approval_after_process_exit( \
      deferred_network_approval.take(), ) .await { return \
      Err(fail_process_with_message(entry.process.as_ref(), \
      message)); } if !completion .as_ref() \
      .is_some_and(|completion| completion.timed_out) { process \
      .check_for_sandbox_denial_with_text(&collected.text) .await \
      .map_err(|err| { err.with_output_collection_metadata( \
      original_token_count, output_omitted_bytes, ) })?; } let \
      metrics_sidecar = entry .plugin_metrics_sidecar .as_ref() \
      .and_then(take_plugin_metrics_sidecar); \
      finish_and_track_measurements( metrics_sidecar, \
      exit_code.unwrap_or(-1), &context.session, \
      &context.step_context.turn, \
      &context.step_context.model_context(), &context.call_id, ) \
      .await; (None, exit_code) } ProcessStatus::Unknown => { \
      return Err(UnifiedExecError::UnknownProcessId { process_id \
      }); } } } else { let finish_result = \
      finish_deferred_network_approval_after_process_exit( \
      deferred_network_approval.take(), ) .await; if let \
      Err(message) = finish_result { \
      emit_failed_initial_exec_end_if_unstored( process_stored, \
      &process, context, &request, cwd.clone(), \
      plugin_attribution.clone(), Arc::clone(&output_buffer), \
      collected.text, message.clone(), wall_time, ) .await; return \
      Err(fail_process_with_message(process.as_ref(), message)); } \
      let exit_code = process.exit_code(); let exit = \
      exit_code.unwrap_or(-1); tokio::select! { biased; _ = \
      context.cancellation_token.cancelled(), if resumable => {} () \
      = initial_exec_command_guard.finish_plugin_metrics(context, \
      exit) => {} } emit_exec_end_for_unified_exec( &process, \
      Arc::clone(&context.session), \
      Arc::clone(&context.step_context.turn), \
      Arc::clone(&context.step_context.settings.model_info), \
      context.call_id.clone(), command.clone(), cwd.clone(), \
      Some(process_id.to_string()), plugin_attribution.clone(), \
      Arc::clone(&output_buffer), &collected.text, exit, wall_time, \
      process.timed_out(), ) .await; if resumable && \
      context.cancellation_token.is_cancelled() { return \
      Err(UnifiedExecError::Cancelled); } process \
      .check_for_sandbox_denial_with_text(&collected.text) .await \
      .map_err(|err| { \
      err.with_output_collection_metadata(original_token_count, \
      output_omitted_bytes) })?; (None, exit_code) };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 840; end_line = 844;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let retention = if completion.is_some() { \
      OutputRetention::UntilExit } else { \
      OutputRetention::UntilCollected };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1020; end_line = 1028;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let approval = { let store = self.process_store.lock().await; \
      let entry = store .processes .get(&process_id) \
      .filter(|entry| Arc::ptr_eq(&entry.process, locked_process)) \
      .ok_or(UnifiedExecError::UnknownProcessId { process_id })?; \
      entry.stdin_approval(context, request.input, \
      strict_auto_review)? };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1054; end_line = 1058;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let size_check_result = if oversized { \"over_limit\" } else \
      { \"within_limit\" };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1059; end_line = 1063;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let input_kind = if \
      request.input.chars().all(char::is_control) { \"control\" } \
      else { \"text\" };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1145; end_line = 1154;
    kind = "block"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let yield_time_ms = { let time_ms = \
      request.yield_time_ms.max(MIN_YIELD_TIME_MS); if !has_input { \
      time_ms.clamp(MIN_EMPTY_YIELD_TIME_MS, \
      self.max_write_stdin_yield_time_ms) } else { \
      time_ms.min(MAX_YIELD_TIME_MS) } };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1492; end_line = 1496;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output_drain_policy = if environment.is_remote() { \
      OutputDrainPolicy::WaitForOutputClosure } else { \
      OutputDrainPolicy::BoundedAfterExit };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1515; end_line = 1543;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let network_proxy_restricting_sid = { #[cfg(target_os = \
      \"windows\")] { if let Some(launch) = \
      request.native_windows() { launch .network .as_ref() \
      .map(|network| { network .network_proxy_restricting_sid( \
      launch.network_environment_id.as_deref(), ) .ok_or_else(|| { \
      UnifiedExecError::create_process( \"managed Windows proxy \
      route is missing its restricting SID\" .to_string(), ) }) }) \
      .transpose()? } else { None } } #[cfg(not(target_os = \
      \"windows\"))] { None::<String> } };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1645; end_line = 1650;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let message = if output.aggregated_output.text.is_empty() { \
      let exit_code = output.exit_code; format!(\"Process exited \
      with code {exit_code}\") } else { \
      output.aggregated_output.text.clone() };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1910; end_line = 1914;
    kind = "block"; pattern_kind = "ident-typed"; context = "block-head";
    terminator = "semicolon";
    text = "let entries: Vec<ProcessEntry> = { let mut store = \
      self.process_store.lock().await; store.last_deterministic_id \
      = 0; store.processes.drain().map(|(_, entry)| \
      entry).collect() };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1964; end_line = 1970;
    kind = "block"; pattern_kind = "tuple"; context = "block-head";
    terminator = "semicolon";
    text = "let (process, already_exited) = { let store = \
      self.process_store.lock().await; let Some(entry) = \
      store.processes.get(&process_id) else { return false; }; \
      (Arc::clone(&entry.process), entry.process.has_exited()) };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1979; end_line = 1994;
    kind = "block"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let entry = { let mut store = \
      self.process_store.lock().await; let Some(entry) = \
      store.processes.get(&process_id) else { return true; }; if \
      !Arc::ptr_eq(&entry.process, &process) { return true; } if \
      entry.initial_exec_command_active.load(Ordering::Acquire) { \
      return true; } let Some(entry) = \
      store.processes.remove(&process_id) else { return false; }; \
      entry };" };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 156; end_line = 172;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let authority = if \
      self.launch_permissions.requires_escalated_permissions() { \
      \"This terminal was launched outside the sandbox, bypassing \
      any managed network proxy.\" } else if \
      self.filesystem_escalated { \"This terminal has approved \
      broader filesystem access; denied reads are still enforced.\" \
      } else if self.policy.sandbox.permissions == \
      PermissionProfile::Disabled { \"This terminal runs without a \
      filesystem sandbox.\" } else { match sandbox_permissions { \
      SandboxPermissions::UseDefault => \"This terminal uses the \
      current permissions.\", \
      SandboxPermissions::WithAdditionalPermissions => { \"This \
      terminal retains additional permissions.\" } \
      SandboxPermissions::RequireEscalated => { \"This terminal \
      retains sandbox or network settings that differ from the \
      current permissions.\" } } };" };
]
