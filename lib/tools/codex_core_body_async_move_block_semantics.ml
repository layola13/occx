(* Completeness deepening round 35 (2026-12-25, tools
   line): body-level [async move] blocks (417
   occurrences over the 18 owning crates; see
   codex_body_async_move_block_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies
   core/tools + core/unified_exec' share: 78 occurrences
   (test-file 23;
   core/tools 58, core/unified_exec 20) semantic 1:1, each occurrence a record
   of source, line, end_line, context (what immediately
   precedes the block), suffix (what immediately
   follows it) and block text verbatim with whitespace
   outside string literals collapsed (line comments
   keep their terminating newline), in source order.
   ococ overlap: none (OCaml has no Rust [async move]
   surface); registered only, no replacement. *)

open Codex_body_async_move_block_semantics

let bodied_occurrences = 78

let all_occurrences : async_move_block list = [
  { source = "core/src/tools/approvals_tests.rs"; line = 108; end_line = 111;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { assert_eq!(input.action[\"cwd\"], serde_json::json!(self.cwd)); \
      Some(self.decision.clone()) }" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 222; end_line = 334;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { loop { let message = tokio::select! { _ = &mut shutdown_rx => break, message = \
      dispatch_rx.recv() => message.ok(), }; let Some(message) = message else { break; }; match \
      message { DispatchMessage::Notify { call_id, cell_id, text, output_token_limit, \
      cancellation_token, response_tx, } => { let response = if wait_until_cell_ready_for_dispatch( \
      &dispatch_gates, &cell_id, &cancellation_token, ) .await { host.notify(call_id, cell_id, text, \
      output_token_limit) .await } else { remove_dispatch_gate(&dispatch_gates, &cell_id); Err(\"code \
      mode notification cancelled\".to_string()) }; let _ = response_tx.send(response); } \
      DispatchMessage::InvokeTool { invocation, step_context, mut dispatch_trace, cancellation_token, \
      response_tx, } => { let cell_id = invocation.cell_id.clone(); if \
      !wait_until_cell_ready_for_dispatch( &dispatch_gates, &cell_id, &cancellation_token, ) .await { \
      let outcome = if cancellation_token.is_cancelled() { DispatchInterruption::Cancelled } else { \
      DispatchInterruption::CellClosed }; dispatch_trace.interruption = Some(outcome); \
      remove_dispatch_gate(&dispatch_gates, &cell_id); continue; } let Some(step_context) = \
      step_context .upgrade() .filter(|_| !cancellation_token.is_cancelled()) else { let _ = \
      response_tx .send(Err(\"code mode nested tool call cancelled\".to_string())); continue; }; let \
      track_completeness = ExecutedToolCalls::is_enabled(&step_context.turn.config.features); let \
      host = Arc::clone(&host); let dispatch_gates = Arc::clone(&dispatch_gates); let span = \
      dispatch_trace.span.clone(); tokio::spawn(async move { let invocation = { let dispatch_gate = \
      track_completeness.then(|| { dispatch_gates .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) }); if \
      dispatch_gate.as_ref().is_some_and(|gates| { cancellation_token.is_cancelled() || \
      !gates.contains_key(&cell_id) }) { let outcome = if cancellation_token.is_cancelled() { \
      DispatchInterruption::Cancelled } else { DispatchInterruption::CellClosed }; \
      dispatch_trace.interruption = Some(outcome); return; } // Submission and cell closure share \
      this gate.\nspan.in_scope(|| { dispatch_trace.interruption = None; host.submit_tool( \
      invocation, step_context, dispatch_trace.call_id.clone(), cancellation_token.clone(), ) }) \
      .instrument(span) }; tokio::pin!(invocation); let response = tokio::select! { biased; _ = \
      cancellation_token.cancelled() => invocation.await, response = &mut invocation => response, }; \
      let _ = response_tx.send(response); }); } } } }" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 292; end_line = 330;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let invocation = { let dispatch_gate = track_completeness.then(|| { dispatch_gates \
      .lock() .unwrap_or_else(std::sync::PoisonError::into_inner) }); if \
      dispatch_gate.as_ref().is_some_and(|gates| { cancellation_token.is_cancelled() || \
      !gates.contains_key(&cell_id) }) { let outcome = if cancellation_token.is_cancelled() { \
      DispatchInterruption::Cancelled } else { DispatchInterruption::CellClosed }; \
      dispatch_trace.interruption = Some(outcome); return; } // Submission and cell closure share \
      this gate.\nspan.in_scope(|| { dispatch_trace.interruption = None; host.submit_tool( \
      invocation, step_context, dispatch_trace.call_id.clone(), cancellation_token.clone(), ) }) \
      .instrument(span) }; tokio::pin!(invocation); let response = tokio::select! { biased; _ = \
      cancellation_token.cancelled() => invocation.await, response = &mut invocation => response, }; \
      let _ = response_tx.send(response); }" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 418; end_line = 455;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let call_id = ToolCallId::from(format!(\"{PUBLIC_TOOL_NAME}-{}\", \
      uuid::Uuid::new_v4())); call_trace::received( self.broker.thread_id, &invocation.tool_name, \
      &call_id, call_trace::Receipt::CodeModeBroker { cell_id: trace_id(invocation.cell_id.as_str()), \
      runtime_tool_call_id: trace_id(&invocation.runtime_tool_call_id), }, ); let mut dispatch_trace \
      = Box::new(NestedToolDispatchTrace::new(self.broker.thread_id, call_id)); if \
      cancellation_token.is_cancelled() { dispatch_trace.interruption = \
      Some(DispatchInterruption::Cancelled); return Err(\"code mode nested tool call \
      cancelled\".to_string()); } let (response_tx, response_rx) = oneshot::channel(); // Only the \
      worker can tell whether dispatch beats cancellation once the call is queued.\nself.broker \
      .dispatch_tx .send(DispatchMessage::InvokeTool { invocation, step_context: \
      Arc::downgrade(&self.step_context), dispatch_trace, cancellation_token: \
      cancellation_token.clone(), response_tx, }) .await .map_err(|_| \"code mode nested tool \
      dispatcher is unavailable\".to_string())?; tokio::select! { response = response_rx => response \
      .map_err(|_| \"code mode nested tool dispatcher stopped\".to_string())?, _ = \
      cancellation_token.cancelled() => { Err(\"code mode nested tool call cancelled\".to_string()) } \
      } }" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 465; end_line = 496;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { if cancellation_token.is_cancelled() { return Err(\"code mode notification \
      cancelled\".to_string()); } let (response_tx, response_rx) = oneshot::channel(); self.broker \
      .dispatch_tx .send(DispatchMessage::Notify { call_id, cell_id, text, output_token_limit: \
      with_serialization_allowance( self.step_context .settings .model_info .truncation_policy \
      .into(), ) .token_budget(), cancellation_token: cancellation_token.clone(), response_tx, }) \
      .await .map_err(|_| \"code mode notification dispatcher is unavailable\".to_string())?; \
      tokio::select! { response = response_rx => response .map_err(|_| \"code mode notification \
      dispatcher stopped\".to_string())?, _ = cancellation_token.cancelled() => { Err(\"code mode \
      notification cancelled\".to_string()) } } }" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 558; end_line = 558;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { invocation?.await.map_err(|error| error.to_string()) }" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 160; end_line = 173;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { delegate .invoke_tool( CodeModeNestedToolCall { cell_id, runtime_tool_call_id: \
      \"runtime-audit-call\".to_string(), tool_name: ToolName::plain(\"audit_probe\"), tool_kind: \
      CodeModeToolKind::Function, input: Some(serde_json::json!({})), }, CancellationToken::new(), ) \
      .await }" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 192; end_line = 198;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { if let Err(error) = session.terminate(cell_id.clone().into()).await { \
      tracing::warn!(%cell_id, %error, \"failed to terminate interrupted code-mode cell\"); } else { \
      self.finish_cell_dispatch(&cell_id); } }" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 445; end_line = 458;
    context = "call:Ok"; suffix = "close-paren";
    text =
      "async move { let output = result.await?; let stdin_aborted = is_write_stdin && \
      output.result.was_aborted(); match output.code_mode_result() { // A surviving cell must not \
      treat the abort message as a successful \
      write.\nCodeModeToolResult::Json(JsonValue::String(message)) if stdin_aborted => { \
      Err(FunctionCallError::RespondToModel(message)) } CodeModeToolResult::McpCallToolResult(value) \
      if !dedup_mcp_result => { Ok(CodeModeToolResult::Json(value)) } result => Ok(result), } }" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 471; end_line = 474;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { std::future::pending::<()>().await; drop(canceled); }" };
  { source = "core/src/tools/handlers/config.rs"; line = 249; end_line = 435;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { if !matches!(invocation.source, ToolCallSource::CodeMode { .. }) { return \
      Err(RespondToModel( \"Use tools.codex_settings__list or tools.codex_settings__update inside \
      exec.\" .into(), )); } let ToolPayload::Function { arguments } = &invocation.payload else { \
      return Err(RespondToModel(\"Expected function arguments.\".into())); }; let turn = \
      &invocation.step_context.turn; let session = &invocation.session; let proposal: \
      Option<ProposedSettings> = match self { Self::List => None, Self::Update => \
      Some(parse_arguments(arguments)?), }; let admission = session.host_turn_admission(); let local \
      = admission .is_none() .then_some(&session.services.local_agent_runtime); let mut target = \
      session .live_turn_settings(&turn.sub_id) .await .filter(|target| Arc::ptr_eq(&target.turn, \
      turn)) .ok_or_else(|| RespondToModel(\"This turn is no longer active.\".into()))?; let model = \
      &target.current.model_info; let can_confirm = invocation .step_context .tool_router \
      .exposes_tool(&Self::Update.tool_name()) && \
      allows_mcp_elicitation(target.current.approval_policy()); let mut updatable = Vec::new(); if \
      can_confirm && session.enabled(Feature::StepModelSwitching) && \
      !model.supported_reasoning_levels.is_empty() && \
      target.matches_chat_effort(&session.collaboration_mode().await) { updatable.push(EFFORT); } if \
      turn.multi_agent_version.uses_v2_runtime() { let host = admission.and_then(|provider| \
      provider.concurrency_limit()); if let Some(host) = host && proposal .as_ref() \
      .is_none_or(|change| change.max_concurrent_subagents.is_some()) { match \
      await_settings_host(host.current()).await { Ok(limit) => { // Until the first spawn, the \
      startup value is authoritative.\ntarget.subagent_limit = limit.or(target.subagent_limit); } // \
      Keep independent settings available during a host outage.\nErr(_) if proposal.is_none() => \
      target.subagent_limit = None, Err(error) => return Err(RespondToModel(error)), } } if \
      can_confirm && target.subagent_limit.is_some() && \
      (host.is_some_and(AgentConcurrencyLimit::can_increase) || \
      local.is_some_and(LocalAgentRuntime::supports_subagent_limit_update)) { updatable.push(LIMIT); \
      } } let Some(proposal) = proposal else { return \
      Ok(boxed_tool_output(JsonToolOutput::new(json!({ \"reasoning_effort\": \
      target.current.effective_reasoning_effort(), \"supported_reasoning_efforts\": \
      model.supported_reasoning_levels, \"max_concurrent_subagents\": target.subagent_limit, \
      \"updatable\": updatable, })))); }; let destination = match session .services \
      .thread_extension_data .get::<Arc<dyn ThreadSettingsPersistence>>() { Some(store) => \
      (!turn.config.ephemeral) .then(|| SettingsDestination::Thread(Arc::clone(store.as_ref()))), \
      None => turn .config .config_layer_stack .get_user_config_file() .cloned() \
      .map(SettingsDestination::User), }; // A failed Save leaves the increase live. Allow a fresh \
      proposal\n// to save that value without requiring another increase.\nlet minimum_limit = match \
      (local, target.subagent_limit) { (None, Some(current)) if destination.is_some() && proposal \
      .max_concurrent_subagents .is_some_and(|next| next.get() == current) => { current } (None, \
      Some(current)) => current.saturating_add(1), _ => 1, }; proposal.validate(&target, &updatable, \
      local, minimum_limit)?; let mut response = session .request_elicitation( turn, \
      McpServerKey::unscoped(Self::NAMESPACE), \
      RequestId::String(invocation.call_id.to_string().into()), proposal.confirmation(&target, \
      destination.as_ref(), minimum_limit), Some(&target), ) .await .filter(|reply| reply.action == \
      ElicitationAction::Accept) .and_then(|reply| reply.content) .unwrap_or_default(); let scope = \
      response .as_object_mut() .and_then(|fields| fields.remove(\"scope\")); let defaults = match \
      (scope.as_ref().and_then(Value::as_str), destination) { (Some(\"now\"), _) => None, \
      (Some(value), Some(destination)) if value == destination.scope() => { Some(destination) } _ => \
      { return Ok(boxed_tool_output(JsonToolOutput::new(json!({ \"updated\": null, \"reason\": \"No \
      change was approved. Do not ask again unless requested.\", })))); } }; // The user can edit \
      values, but cannot add or omit a proposed field.\nlet change: ProposedSettings = \
      serde_json::from_value(response) .map_err(|_| RespondToModel(\"Invalid settings \
      confirmation.\".into()))?; if change.reasoning_effort.is_some() != \
      proposal.reasoning_effort.is_some() || change.max_concurrent_subagents.is_some() != \
      proposal.max_concurrent_subagents.is_some() { return Err(RespondToModel( \"The confirmed fields \
      do not match the proposal.\".into(), )); } change.validate(&target, &updatable, local, \
      minimum_limit)?; let save_for_thread = matches!(defaults, \
      Some(SettingsDestination::Thread(_))); // Once applied, finish the save and notify the client \
      even if the\n// caller drops its Code Mode cell during the write.\nlet session = \
      Arc::clone(session); let mut result = json!({ \"updated\": change, \"scope\": \"This session, \
      including later turns until the chat unloads.\", \"saved_as_default\": false, }); if \
      change.max_concurrent_subagents.is_some() && admission.is_some() { result[\"scope\"] = \
      json!(\"This hosted multi-agent session, including later turns.\"); } let outcome = \
      tokio::spawn(async move { session .apply_confirmed_settings( &target, &change, defaults, \
      &invocation.cancellation_token, ) .await }) .await .map_err(|_| RespondToModel(\"Could not \
      verify the settings update.\".into()))? .map_err(RespondToModel)?; match outcome { \
      SettingsOutcome::Session => {} SettingsOutcome::Saved => { result[\"saved_as_default\"] = \
      json!(true); result[\"default_scope\"] = if save_for_thread { json!(\"This chat, including \
      after reopening.\") } else { json!(\"User config. More specific settings can override these \
      defaults.\") }; } SettingsOutcome::SaveFailed => { result[\"warning\"] = json!( \"Applied for \
      this session, but could not confirm the defaults were saved. Tell the user.\" ); } } \
      Ok(boxed_tool_output(JsonToolOutput::new(result))) }" };
  { source = "core/src/tools/handlers/config.rs"; line = 405; end_line = 414;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { session .apply_confirmed_settings( &target, &change, defaults, \
      &invocation.cancellation_token, ) .await }" };
  { source = "core/src/tools/handlers/current_time.rs"; line = 91; end_line = 122;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { if !matches!(invocation.payload, ToolPayload::Function { .. }) { return \
      Err(FunctionCallError::RespondToModel(format!( \"{TOOL_NAME} handler received unsupported \
      payload\" ))); } let current_time = invocation .session .services .time_provider \
      .current_time(invocation.session.thread_id) .map_err(|err| { if invocation.step_context.turn \
      .config .features .enabled(Feature::NonfatalClockReadErrors) { tracing::error!( thread_id = \
      %invocation.session.thread_id, turn_id = %invocation.step_context.turn.sub_id, \"failed to read \
      current time for the clock tool; the clock provider may be stalled\" ); \
      FunctionCallError::RespondToModel(CurrentTimeUnavailable::MESSAGE.to_string()) } else { \
      FunctionCallError::Fatal(format!(\"failed to read current time: {err:#}\")) } })?; \
      Ok(boxed_tool_output(CurrentTimeOutput( CurrentTimeReminder::new(current_time), ))) }" };
  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 37; end_line = 47;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { request_dynamic_tool( &session, &turn, \"call-1\".to_string(), \
      ToolName::plain(\"gate\"), json!({}), cancellation, ) .await }" };
  { source = "core/src/tools/handlers/environment_info.rs"; line = 88; end_line = 96;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let (id, selection) = selected_environment(&invocation)?; let state = \
      EnvironmentState::for_lookup(selection); let domains = \
      network_from_turn_context(&invocation.step_context.turn); let value = \
      serde_json::to_value(state.into_info(&id, domains)).map_err(|err| { \
      FunctionCallError::Fatal(format!(\"failed to serialize environment info: {err}\")) })?; \
      Ok(boxed_tool_output(JsonToolOutput::new(value))) }" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 61; end_line = 92;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let step = &invocation.step_context; let default = \
      step.environments.resolve_env(/*target*/ None).ok(); let selected: Vec<_> = match \
      &invocation.environments { ToolEnvironments::Arguments(environments) => { \
      environments.iter().map(|(_, env)| env.as_ref()).collect() } ToolEnvironments::All if \
      self.0.uses_only_default_environment() => { default.into_iter().collect() } _ => \
      step.environments.turn_environments().collect(), }; let accessors: Vec<_> = selected \
      .into_iter() .map(|env| (env, step.fs_accessor(env))) .collect(); let environments = accessors \
      .iter() .map(|(environment, fs)| { let mut target = ToolEnvironment::new( \
      environment.selection.environment_id.clone(), environment.cwd().clone(), fs, ); \
      target.is_default = default.is_some(); target }) .collect(); self.0 \
      .handle(to_extension_call(&invocation, environments).await) .await }" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 193; end_line = 204;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let (Some(session), Some(turn)) = (self.session.upgrade(), self.turn.upgrade()) \
      else { return; }; let ExtensionTurnItem { item, legacy_events, } = item; let item = \
      TurnItem::Extension(item); session.emit_turn_item_started(turn.as_ref(), &item).await; \
      emit_legacy_events(session.as_ref(), turn.as_ref(), legacy_events).await; }" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 208; end_line = 219;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let (Some(session), Some(turn)) = (self.session.upgrade(), self.turn.upgrade()) \
      else { return; }; let ExtensionTurnItem { item, legacy_events, } = item; let item = \
      TurnItem::Extension(item); session.emit_turn_item_completed(turn.as_ref(), item).await; \
      emit_legacy_events(session.as_ref(), turn.as_ref(), legacy_events).await; }" };
  { source = "core/src/tools/handlers/get_additional_context.rs"; line = 96; end_line = 121;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let ToolPayload::Function { arguments } = invocation.payload else { return \
      Err(FunctionCallError::RespondToModel(\"Expected a key.\".into())); }; let Read { key } = \
      parse_arguments(&arguments)?; // A yielded Code Mode cell may resume after a steer or in a \
      different turn.\nlet context = invocation .session \
      .turn_context_for_sub_id(&invocation.step_context.turn.sub_id) .await .and_then(|turn| \
      turn.extension_data.get::<DeferredWorldState>()); if let Some(context) = context { if \
      context.is_empty() { return Ok(boxed_tool_output(FunctionToolOutput::from_text( String::new(), \
      Some(true), ))); } if let Some(value) = context.get(&key) { return \
      Ok(boxed_tool_output(ContextValue(value))); } } Err(FunctionCallError::RespondToModel( \
      \"Additional context key is unavailable.\".into(), )) }" };
  { source = "core/src/tools/handlers/get_context_remaining.rs"; line = 86; end_line = 102;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { if !matches!(invocation.payload, ToolPayload::Function { .. }) { return \
      Err(FunctionCallError::RespondToModel( \"get_context_remaining handler received unsupported \
      payload\".to_string(), )); } let token_status = \
      crate::session::context_window::context_window_token_status( invocation.session.as_ref(), \
      invocation.step_context.turn.as_ref(), ) .await; \
      Ok(boxed_tool_output(GetContextRemainingOutput::new( token_status.base_window_tokens_remaining, \
      ))) }" };
  { source = "core/src/tools/handlers/list_agent_models.rs"; line = 49; end_line = 61;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let _: ListAgentModelsArgs = \
      parse_arguments(&function_arguments(invocation.payload)?)?; let listing = agent_model_listing( \
      &invocation.session, &invocation.step_context.turn, RefreshStrategy::Offline, ) .await; \
      Ok(boxed_tool_output(FunctionToolOutput::from_text( listing, Some(true), ))) }" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 450; end_line = 454;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { session .wait_for_mcp_server(self.definition.tool_info.server_key()) .await; }" };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 26; end_line = 29;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let result = handle_close_agent(invocation).await?; \
      Ok(agent_tool_output(\"close_agent\", result)) }" };
  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 26; end_line = 29;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let result = handle_resume_agent(invocation).await?; \
      Ok(agent_tool_output(\"resume_agent\", result)) }" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 49; end_line = 52;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let result = handle_spawn_agent(invocation).await?; \
      Ok(agent_tool_output(\"spawn_agent\", result)) }" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3070; end_line = 3079;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { WaitAgentHandlerV2::default() .handle(invocation( session, turn, \"wait_agent\", \
      function_payload(json!({\"timeout_ms\": 10_000})), )) .await }" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3585; end_line = 3594;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { WaitAgentHandlerV2::default() .handle(invocation( session, turn, \"wait_agent\", \
      function_payload(json!({\"timeout_ms\": 10_000})), )) .await }" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3759; end_line = 3768;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { WaitAgentHandlerV2::default() .handle(invocation( session, turn, \"wait_agent\", \
      function_payload(json!({\"timeout_ms\": 10_000})), )) .await }" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3848; end_line = 3857;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { WaitAgentHandlerV2::default() .handle(invocation( session, turn, \"wait_agent\", \
      function_payload(json!({\"timeout_ms\": 10_000})), )) .await }" };
  { source = "core/src/tools/handlers/multi_agents_v2/followup_task.rs"; line = 21; end_line = 26;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let mut analytics = ToolCallAnalytics::new(&invocation, \
      CollabAgentTool::FollowupTask); let result = self.handle_call(invocation, &mut \
      analytics).await; analytics.finish(&result); result }" };
  { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; line = 38; end_line = 47;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let tool = match self { Self::Interrupt => CollabAgentTool::InterruptAgent, \
      Self::Stop => CollabAgentTool::CloseAgent, }; let mut analytics = \
      ToolCallAnalytics::new(&invocation, tool); let result = handle_interrupt_agent(*self, \
      invocation, &mut analytics).await; analytics.finish(&result); result }" };
  { source = "core/src/tools/handlers/multi_agents_v2/list_agents.rs"; line = 22; end_line = 27;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let analytics = ToolCallAnalytics::new(&invocation, CollabAgentTool::ListAgents); \
      let result = self.handle_call(invocation).await; analytics.finish(&result); result }" };
  { source = "core/src/tools/handlers/multi_agents_v2/send_message.rs"; line = 21; end_line = 26;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let mut analytics = ToolCallAnalytics::new(&invocation, \
      CollabAgentTool::SendMessage); let result = self.handle_call(invocation, &mut analytics).await; \
      analytics.finish(&result); result }" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 44; end_line = 86;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let analytics = invocation.session.services.analytics_events_client.clone(); let \
      sender_thread_id = invocation.session.thread_id; let turn_id = \
      invocation.step_context.turn.sub_id.clone(); let call_id = invocation.call_id.to_string(); let \
      started_at_ms = now_unix_timestamp_ms(); let result = handle_spawn_agent(invocation).await; let \
      completed_at_ms = now_unix_timestamp_ms(); let (status, receiver_thread_ids, agents_states) = \
      match &result { Ok((_, thread_id, agent_status, _)) => ( collab_tool_call_status(agent_status, \
      Some(*thread_id)), vec![*thread_id], [(*thread_id, \
      agent_status.clone())].into_iter().collect(), ), Err(_) => ( CollabAgentToolCallStatus::Failed, \
      Vec::new(), Default::default(), ), }; let agent_snapshot = result.as_ref().ok().map(|(_, _, _, \
      snapshot)| snapshot); analytics.track_collab_tool_call( turn_id, CollabAgentToolCallItem { id: \
      call_id, tool: CollabAgentTool::SpawnAgent, status, sender_thread_id, receiver_thread_ids, \
      receiver_agents: Vec::new(), prompt: None, model: agent_snapshot.map(|snapshot| \
      snapshot.model.clone()), reasoning_effort: agent_snapshot .and_then(|snapshot| \
      snapshot.reasoning_effort.clone()), agents_states, }, started_at_ms, completed_at_ms, ); \
      result.map(|(output, _, _, _)| agent_tool_output(\"spawn_agent\", output)) }" };
  { source = "core/src/tools/handlers/new_context_window.rs"; line = 38; end_line = 60;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { if !matches!(invocation.payload, ToolPayload::Function { .. }) { return \
      Err(FunctionCallError::RespondToModel( \"new_context handler received unsupported \
      payload\".to_string(), )); } if !invocation.session.allows_auto_compaction() { return \
      Err(FunctionCallError::RespondToModel( \"Context resets are disabled for this \
      thread.\".to_string(), )); } invocation .session \
      .request_new_context_window(&invocation.step_context.turn) .await; \
      Ok(boxed_tool_output(FunctionToolOutput::from_text( NEW_CONTEXT_WINDOW_MESSAGE.to_string(), \
      Some(true), ))) }" };
  { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 91; end_line = 151;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let ToolInvocation { session, step_context, call_id, payload, .. } = invocation; \
      let turn = step_context.turn.clone(); let ToolPayload::Function { arguments } = payload else { \
      return Err(FunctionCallError::RespondToModel(format!( \"{TOOL_NAME} handler received \
      unsupported payload\" ))); }; let args: RequestUserInputAsyncArgs = \
      parse_arguments(&arguments)?; if args.questions.is_empty() { return \
      Err(FunctionCallError::RespondToModel( \"questions must not be empty\".to_string(), )); } let \
      mut messages = Vec::with_capacity(args.questions.len()); for question in &args.questions { if \
      question.title.trim().is_empty() { return Err(FunctionCallError::RespondToModel( \"question \
      titles must not be empty\".to_string(), )); } let mut lines = vec![question.title.clone()]; if \
      let Some(options) = &question.options { if options.is_empty() || options.iter().any(|option| \
      option.trim().is_empty()) { return Err(FunctionCallError::RespondToModel( \"options must \
      contain at least one non-empty answer\".to_string(), )); } \
      lines.extend(options.iter().map(|option| format!(\"- {option}\"))); } \
      messages.push(lines.join(\"\\n\")); } let item = TurnItem::AgentMessage(AgentMessageItem { \
      file_environment: step_context.environments.message_file_environment(), moderation: None, id: \
      call_id.into(), content: vec![AgentMessageContent::Text { text: messages.join(\"\\n\\n\"), }], \
      phase: Some(MessagePhase::FinalAnswer), memory_citation: None, delivery: \
      Some(AgentMessageDelivery::Async), questions: Some(args.questions), content_format: None, \
      rendering: None, }); session.emit_turn_item_started(turn.as_ref(), &item).await; \
      session.emit_turn_item_completed(turn.as_ref(), item).await; \
      Ok(boxed_tool_output(FunctionToolOutput::from_text( r#\"{\"accepted\":true}\"#.to_string(), \
      /*success*/ Some(true), ))) }" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 108; end_line = 144;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { RequestUserInputHandler { available_modes: vec![ModeKind::Default], } \
      .handle(ToolInvocation { session, step_context: StepContext::for_test(Arc::clone(&turn)), \
      cancellation_token: tokio_util::sync::CancellationToken::new(), tracker: \
      Arc::new(Mutex::new(TurnDiffTracker::default())), call_id: \"call-1\".into(), tool_name: \
      codex_tools::ToolName::plain(REQUEST_USER_INPUT_TOOL_NAME), source: \
      crate::tools::context::ToolCallSource::Direct, native_call: None, environments: \
      Default::default(), payload: ToolPayload::Function { arguments: json!({ \"questions\": [{ \
      \"header\": \"Hdr\", \"question\": \"Pick one\", \"id\": \"pick_one\", \"options\": [ { \
      \"label\": \"A\", \"description\": \"A\" }, { \"label\": \"B\", \"description\": \"B\" } ] }] \
      }) .to_string(), }, }) .await }" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 231; end_line = 267;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { RequestUserInputHandler { available_modes: vec![ModeKind::Plan], } \
      .handle(ToolInvocation { session, step_context: StepContext::for_test(Arc::clone(&turn)), \
      cancellation_token: tokio_util::sync::CancellationToken::new(), tracker: \
      Arc::new(Mutex::new(TurnDiffTracker::default())), call_id: \"call-1\".into(), tool_name: \
      codex_tools::ToolName::plain(REQUEST_USER_INPUT_TOOL_NAME), source: \
      crate::tools::context::ToolCallSource::Direct, native_call: None, environments: \
      Default::default(), payload: ToolPayload::Function { arguments: json!({ \"questions\": [{ \
      \"header\": \"Hdr\", \"question\": \"Pick one\", \"id\": \"pick_one\", \"options\": [ { \
      \"label\": \"A\", \"description\": \"A\" }, { \"label\": \"B\", \"description\": \"B\" } ] }] \
      }) .to_string(), }, }) .await }" };
  { source = "core/src/tools/handlers/send_message_to_user_async.rs"; line = 95; end_line = 125;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let ToolInvocation { session, step_context, call_id, payload, .. } = invocation; \
      let turn = step_context.turn.clone(); let message = Self::parse_message(&payload)?; let item = \
      TurnItem::AgentMessage(AgentMessageItem { file_environment: \
      step_context.environments.message_file_environment(), moderation: None, id: call_id.into(), \
      content: vec![AgentMessageContent::Text { text: message }], phase: \
      Some(MessagePhase::FinalAnswer), memory_citation: None, delivery: \
      Some(AgentMessageDelivery::Async), questions: None, content_format: None, rendering: None, }); \
      session.emit_turn_item_started(turn.as_ref(), &item).await; \
      session.emit_turn_item_completed(turn.as_ref(), item).await; \
      Ok(boxed_tool_output(FunctionToolOutput::from_text( r#\"{\"accepted\":true}\"#.to_string(), \
      /*success*/ Some(true), ))) }" };
  { source = "core/src/tools/handlers/sleep.rs"; line = 80; end_line = 155;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let ToolInvocation { session, step_context, call_id, payload, .. } = invocation; \
      let turn = step_context.turn.clone(); let ToolPayload::Function { arguments } = payload else { \
      return Err(FunctionCallError::RespondToModel(format!( \"{TOOL_NAME} handler received \
      unsupported payload\" ))); }; let args: SleepArgs = parse_arguments(&arguments)?; if \
      !(1..=MAX_SLEEP_DURATION_MS).contains(&args.duration_ms) { return \
      Err(FunctionCallError::RespondToModel(format!( \"duration_ms must be between 1 and \
      {MAX_SLEEP_DURATION_MS}\" ))); } let started = Instant::now(); let item = \
      TurnItem::Extension(ExtensionItem::Sleep(SleepItem { id: call_id.into(), duration_ms: \
      args.duration_ms, })); session.emit_turn_item_started(turn.as_ref(), &item).await; let (mut \
      activity_rx, pending_activity) = session .subscribe_input_activity(|current| \
      current.same_execution(&turn)) .await; let sleep_result = if pending_activity.is_some() { \
      Ok(true) } else { let sleep = session.services.time_provider.sleep(SleepRequest { thread_id: \
      session.thread_id, turn_id: turn.sub_id.clone(), call_id: item.id(), duration: \
      Duration::from_millis(args.duration_ms), }); tokio::pin!(sleep); tokio::select! { result = &mut \
      sleep => result.map(|()| false), result = activity_rx.changed() => { if result.is_ok() { \
      Ok(true) } else { sleep.await.map(|()| false) } } } }; \
      session.emit_turn_item_completed(turn.as_ref(), item).await; let interrupted = \
      sleep_result.map_err(|err| { if turn.config.features.enabled(Feature::NonfatalClockReadErrors) \
      { tracing::error!( thread_id = %session.thread_id, turn_id = %turn.sub_id, \"failed to read \
      current time for the sleep tool; the clock provider may be stalled\" ); \
      FunctionCallError::RespondToModel(CurrentTimeUnavailable::MESSAGE.to_string()) } else { \
      FunctionCallError::Fatal(format!(\"failed to sleep: {err:#}\")) } })?; let message = if \
      interrupted { \"Sleep interrupted by new input.\" } else { \"Sleep completed.\" }; let \
      wall_time_seconds = started.elapsed().as_secs_f64(); \
      Ok(boxed_tool_output(FunctionToolOutput::from_text( format!(\"Wall time: {wall_time_seconds:.4} \
      seconds\\n{message}\"), /*success*/ Some(true), ))) }" };
  { source = "core/src/tools/handlers/unified_exec.rs"; line = 39; end_line = 64;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let ToolPayload::Function { arguments } = &invocation.payload else { return \
      Err(FunctionCallError::Fatal( \"expected function arguments for terminal session\".to_string(), \
      )); }; let args: TerminalSessionArgs = parse_arguments(arguments)?; let snapshot = \
      &invocation.step_context.environments; if snapshot.registrations().len() <= 1 { \
      snapshot.resolve_env(/*target*/ None)?; } let terminal = invocation .session .services \
      .unified_exec_manager .resolve_terminal(args.session_id) .await .map_err(|err| { \
      FunctionCallError::RespondToModel(format!( \"{} failed: {err}\", invocation.tool_name.name )) \
      })?; snapshot.resolve_env(Some(&terminal.environment_id))?; \
      Ok(ToolEnvironments::Terminal(terminal)) }" };
  { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 119; end_line = 149;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let ToolInvocation { payload, step_context, .. } = invocation; let arguments = \
      match payload { ToolPayload::Function { arguments } => arguments, _ => { return \
      Err(FunctionCallError::Fatal(format!( \"{WAIT_FOR_ENVIRONMENT_TOOL_NAME} handler received \
      unsupported payload\" ))); } }; let args: WaitForEnvironmentArgs = \
      parse_arguments(&arguments)?; let environment_id = args.environment_id; let Some(selected) = \
      step_context.environments.get(&environment_id) else { return \
      Err(FunctionCallError::RespondToModel(format!( \"environment `{environment_id}` is neither \
      ready nor starting\" ))); }; let status = selected .wait_for_readiness() .await .map_err(|e| \
      environment_failure(&environment_id, &e))?; Ok(boxed_tool_output(JsonToolOutput::new(json!({ \
      \"environment_id\": environment_id, \"status\": status.as_str(), })))) }" };
  { source = "core/src/tools/network_approval.rs"; line = 1177; end_line = 1180;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { record_network_sandbox_violation(&blocked); \
      network_approval.record_blocked_request(blocked).await; }" };
  { source = "core/src/tools/network_approval.rs"; line = 1191; end_line = 1198;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let Some(session) = network_policy_decider_session.read().await.upgrade() else { \
      return NetworkDecision::ask(\"not_allowed\"); }; network_approval \
      .handle_inline_policy_request(session, request) .await }" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 79; end_line = 85;
    context = "closure"; suffix = "comma";
    text =
      "async move { tokio::select! { () = finish.cancelled() => {} () = cancellation.cancelled() => {} \
      } Ok(()) }" };
  { source = "core/src/tools/parallel.rs"; line = 163; end_line = 187;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let result = future.await; let mut recorded_call = recorded_call.filter(|(_, \
      recording)| recording.strong_count() > 0); let mut response = match result { Ok(result) => { if \
      let Some((call, _)) = recorded_call.as_mut() { \
      call.set_tool_result_metadata(result.result.tool_result_metadata()); } \
      result.into_response(file_backed_tool_audio) } Err(FunctionCallError::Fatal(message)) => return \
      Err(CodexErr::Fatal(message)), Err(other) => { \
      ResponseItemEnvelope::new(Self::failure_response(error_call, other).into()) } }; if let \
      Some(text) = call_state.delivered_assistant_message.get() { response .metadata \
      .get_or_insert_default() .delivered_assistant_message = Some(text.clone()); } \
      recorder.attach_direct_call_to_output(&mut response.item, recorded_call, &context_ids); \
      Ok(response) }" };
  { source = "core/src/tools/parallel.rs"; line = 326; end_line = 429;
    context = "call:tokio::spawn"; suffix = "instrument";
    text =
      "async move { let _nested_blocker = nested_blocker; let _message_admission = message_admission?; \
      // A response replayed after settlement can already have exhausted the budget.\n// Record its \
      denial without waiting for a handler that will never start.\nif \
      session.work_budget().is_exhausted() { tracing::Span::current().record(\"aborted\", true); \
      record_result_ready(&turn.sub_id, &dispatch_tool_name, &dispatch_call_id); return \
      Err(ToolDispatchError::Aborted(ToolAbort::BeforeDispatch)); } // Readiness and admission remain \
      cancellable even when the handler must finish.\nlet (guard, admission_started) = async { if let \
      Some(tool_runtime) = tool_runtime && let Some(readiness) = \
      tool_runtime.wait_until_ready(&session) { readiness \
      .instrument(trace_span!(\"tool_dispatch.wait_until_ready\")) .await; } let admission_started = \
      Instant::now(); let guard = if supports_parallel { Either::Left( lock.read() \
      .instrument(trace_span!(\"tool_dispatch.parallel_lock\")) .await, ) } else { Either::Right( \
      lock.write() .instrument(trace_span!(\"tool_dispatch.exclusive_lock\")) .await, ) }; (guard, \
      admission_started) } .or_cancel_tool(&invocation_cancellation_token) .await?; // A peer may \
      have exhausted the account while this call waited for its slot.\nif session \
      .tool_start_denial() .map_err(|error| FunctionCallError::Fatal(error.to_string()))? .is_some() \
      { tracing::Span::current().record(\"aborted\", true); record_result_ready(&turn.sub_id, \
      &dispatch_tool_name, &dispatch_call_id); return \
      Err(ToolDispatchError::Aborted(ToolAbort::BeforeDispatch)); } // Publish the completed path \
      before releasing the admission lock,\n// including when cancellation drops the handler \
      future.\nlet admitted_timing = work_timing.map(|(gate, work)| { gate.admit( work, if \
      supports_parallel { ToolAdmission::Parallel } else { ToolAdmission::Exclusive }, \
      admission_started, ) }); let code_mode_stage = (admitted_timing.is_some() && \
      dispatch_tool_name.is_default_namespace() && matches!( dispatch_tool_name.name.as_str(), \
      PUBLIC_TOOL_NAME | WAIT_TOOL_NAME )) .then(|| { \
      session.services.critical_path_blockers.observe( &turn.turn_timing_state, \
      session.services.elicitations.tool_results.subscribe(), ) }); let result = router \
      .dispatch_tool_call_with_state( session, step_context, invocation_cancellation_token, tracker, \
      dispatch_call, source, Arc::clone(&dispatch_call_state), ) .await; drop(code_mode_stage); \
      drop(admitted_timing); drop(guard); // The sampling loop collects results in order only after \
      its stream ends.\n// Record readiness here, before either caller encodes or collects the \
      result.\n// A fatal error still propagates to the caller instead of producing a tool\n// \
      result; unlike a normal tool failure, it has no readiness event.\nif !matches!(&result, \
      Err(FunctionCallError::Fatal(_))) { record_result_ready(&turn.sub_id, &dispatch_tool_name, \
      &dispatch_call_id); } // Finished calls release their IDs even if their results have not been \
      collected.\n// Otherwise the outer task may still need the ID for its abort callback.\nif let \
      Some(outcome) = dispatch_call_state.terminal_outcome.get() { if *outcome == \
      ToolCallOutcome::Aborted { tracing::Span::current().record(\"aborted\", true); } \
      drop(dispatch_call_state.invocation.take()); } result.map_err(ToolDispatchError::Call) }" };
  { source = "core/src/tools/parallel.rs"; line = 433; end_line = 499;
    context = "bound"; suffix = "instrument";
    text =
      "async move { let mut tool_call_timing_guard = tool_call_timing_guard; let join_error = |err| { \
      drop(call_state.invocation.take()); Self::tool_task_join_error(err) }; let mut result = \
      tokio::select! { res = &mut dispatch_handle => res.map_err(join_error)?, _ = \
      cancellation_token.cancelled() => { // Dynamic handlers observe the token and publish their \
      terminal item themselves.\nif finishes_on_cancellation || \
      call_state.terminal_outcome.get().is_some() || dispatch_handle.is_finished() { \
      dispatch_handle.await.map_err(join_error)? } else { let secs = \
      started.elapsed().as_secs_f32().max(0.1); abort_dispatch_span.record(\"aborted\", true); \
      dispatch_handle.abort(); match dispatch_handle.await { Ok(result) => result, Err(err) if \
      err.is_cancelled() => { record_result_ready(&abort_turn.sub_id, &call.tool_name, \
      &call.call_id); Err(ToolDispatchError::Aborted(ToolAbort::User(secs))) } Err(err) => \
      Err(Self::tool_task_join_error(err).into()), } } }, }; let _reservation = \
      call_state.invocation.take(); // Cancellation outside the handler can return before the \
      registry reports an outcome.\nif cancellation_token.is_cancelled() && !matches!(result, \
      Err(ToolDispatchError::Aborted(_))) && call_state.terminal_outcome.get().is_none() { result = \
      Err(ToolDispatchError::Aborted(ToolAbort::User( started.elapsed().as_secs_f32().max(0.1), ))); \
      } let mut result = match result { Ok(output) => Ok(output), Err(ToolDispatchError::Call(error)) \
      => Err(error), Err(ToolDispatchError::Aborted(stop)) => { if \
      call_state.terminal_outcome.set(ToolCallOutcome::Aborted).is_ok() { notify_tool_aborted( \
      &abort_session, &abort_turn, &call.call_id, &call.tool_name, abort_source, ) .await; } \
      Ok(Self::stopped_response(&call, stop)) } }; // Use one completion measurement for logging and \
      response formatting.\n// Completion includes output processing after the handler returns.\nif \
      let Some(timing) = tool_call_timing_guard.as_mut() && let Some(handler_duration_ms) = \
      timing.finish() && let Ok(result) = &mut result { \
      result.result.set_handler_duration_ms(handler_duration_ms); } result }" };
  { source = "core/src/tools/parallel.rs"; line = 1057; end_line = 1062;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { if input.call_id == \"held-at-start\" { self.at_start.notify_one(); \
      self.release_start.notified().await; } }" };
  { source = "core/src/tools/parallel.rs"; line = 1069; end_line = 1078;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.finishes .lock() .unwrap_or_else(std::sync::PoisonError::into_inner) \
      .push((input.call_id.to_owned(), input.outcome)); if input.call_id == \"call-1\" { \
      self.at_finish.notify_one(); self.release_finish.notified().await; } }" };
  { source = "core/src/tools/registry_tests.rs"; line = 48; end_line = 66;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.calls.fetch_add(1, Ordering::Relaxed); Ok(codex_hooks::HookMcpOutput { \
      result: codex_protocol::mcp::CallToolResult { content: vec![serde_json::json!({ \"type\": \
      \"text\", \"text\": serde_json::json!({\"hookSpecificOutput\": { \"hookEventName\": \
      \"PreToolUse\", \"permissionDecision\": \"allow\", \"updatedInput\": call.input[\"value\"], \
      }}).to_string(), })], structured_content: None, meta: None, is_error: None, }, \
      source_tool_namespace: None, }) }" };
  { source = "core/src/tools/registry_tests.rs"; line = 211; end_line = 216;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { records .lock() .unwrap_or_else(std::sync::PoisonError::into_inner) .push(record); }" };
  { source = "core/src/tools/registry_tests.rs"; line = 229; end_line = 234;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { records .lock() .unwrap_or_else(std::sync::PoisonError::into_inner) .push(record); }" };
  { source = "core/src/tools/registry_tests.rs"; line = 1353; end_line = 1371;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.calls.lock().expect(\"hook calls\").push(call); let _stopped = \
      self.stopped.clone().drop_guard(); self.started.notify_one(); if let Some(token) = \
      &self.cancel_on_allow { // Make the allow reply ready in the same poll that cancels the \
      write.\ntoken.cancel(); return Ok(codex_hooks::HookMcpOutput { result: \
      codex_protocol::mcp::CallToolResult { content: Vec::new(), structured_content: None, meta: \
      None, is_error: None, }, source_tool_namespace: None, }); } std::future::pending().await }" };
  { source = "core/src/tools/registry_tests.rs"; line = 1380; end_line = 1384;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.finishes .send((input.call_id.to_string(), input.outcome)) .expect(\"record \
      tool finish\"); }" };
  { source = "core/src/tools/runtimes/unified_exec/launch.rs"; line = 154; end_line = 173;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { let model_context = step_context.model_context(); let mut event_ctx = \
      ToolEventCtx::new( session.as_ref(), step_context.turn.as_ref(), \
      &step_context.settings.model_info, &call_id, /*turn_diff_tracker*/ None, ); \
      event_ctx.proposal_started_at_ms = proposal_started_at_ms; event_ctx.model_context = \
      Some(&model_context); emitter.emit(event_ctx, ToolEventStage::Begin).await; emitter .emit( \
      event_ctx, ToolEventStage::Failure(ToolEventFailure::Message(message)), ) .await; drop(write); }" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 91; end_line = 99;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(codex_code_mode::WaitOutcome::LiveCell( \
      codex_code_mode::RuntimeResponse::Yielded { cell_id: request.cell_id, content_items: \
      Vec::new(), code_mode_host_duration: None, }, )) }" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 108; end_line = 119;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let cell_id = request.cell_id; Ok(codex_code_mode::WaitOutcome::MissingCell( \
      codex_code_mode::RuntimeResponse::Result { code_mode_host_duration: None, result_buffered_for: \
      std::time::Duration::ZERO, error_text: Some(format!(\"exec cell {cell_id} not found\")), \
      cell_id, content_items: Vec::new(), }, )) }" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 69; end_line = 126;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { use tokio::sync::broadcast::error::RecvError; let mut output: Buffer = Buffer { \
      pending: Vec::new(), emitter, }; let mut grace_sleep: Option<Pin<Box<Sleep>>> = None; loop { \
      tokio::select! { _ = exit_token.cancelled(), if grace_sleep.is_none() => { let deadline = \
      Instant::now() + TRAILING_OUTPUT_GRACE; \
      grace_sleep.replace(Box::pin(tokio::time::sleep_until(deadline))); } _ = async { if let \
      Some(sleep) = grace_sleep.as_mut() { sleep.as_mut().await; } }, if grace_sleep.is_some() => { \
      break; } _ = output_closed.cancelled(), if grace_sleep.is_some() => break, received = \
      receiver.recv() => { let chunk = match received { Ok(chunk) => chunk, Err(RecvError::Lagged(_)) \
      => continue, Err(RecvError::Closed) => break, }; output.push(chunk).await; } } } // Closure can \
      win the select while the receiver still has queued chunks.\nif output_closed.is_cancelled() { \
      loop { let chunk = match receiver.try_recv() { Ok(chunk) => chunk, \
      Err(tokio::sync::broadcast::error::TryRecvError::Lagged(_)) => continue, Err( \
      tokio::sync::broadcast::error::TryRecvError::Empty | \
      tokio::sync::broadcast::error::TryRecvError::Closed, ) => break, }; output.push(chunk).await; } \
      } output.finish().await; output_drained.notify_one(); }" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 154; end_line = 219;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let _publication = publication; exit_token.cancelled().await; \
      output_drained.notified().await; process.wait_for_graceful_termination().await; // Deferred \
      network denial deliberately remains observable for a short\n// window after process exit. Do \
      not classify the terminal event until\n// that monitor has settled, even when output closes \
      immediately.\nif let Some(network_denial_monitor) = network_denial_monitor { let _ = \
      network_denial_monitor.await; } let _interaction_guard = interaction_lock.lock_owned().await; \
      let duration = Instant::now().saturating_duration_since(started_at); let plugin_metrics_sidecar \
      = plugin_metrics_sidecar .as_ref() .and_then(take_plugin_metrics_sidecar); if let Some(message) \
      = process.failure_message() { drop(plugin_metrics_sidecar); \
      emit_failed_exec_end_for_unified_exec( &process, session_ref, turn_ref, model_info, call_id, \
      command, cwd, Some(process_id.to_string()), plugin_attribution, output_buffer, String::new(), \
      message, duration, ) .await; } else { let exit_code = process.exit_code().unwrap_or(-1); let \
      timed_out = process.timed_out(); finish_and_track_measurements( plugin_metrics_sidecar, \
      exit_code, &session_ref, &turn_ref, &model_context, &call_id, ) .await; \
      emit_exec_end_for_unified_exec( &process, session_ref, turn_ref, model_info, call_id, command, \
      cwd, Some(process_id.to_string()), plugin_attribution, output_buffer, \"\", exit_code, \
      duration, timed_out, ) .await; } }" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 260; end_line = 265;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { tokio::time::sleep(Duration::from_millis(50)).await; stdout_tx \
      .send(b\"LATE-OUTPUT-MARKER\\xc3\".to_vec()) .expect(\"send late output\"); }" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 359; end_line = 365;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let sleep = tokio::time::sleep(Duration::from_millis(10)); tokio::pin!(sleep); \
      late_denial_armed_tx.send(()).expect(\"arm late denial\"); sleep.await; \
      process_for_late_denial.fail_and_terminate(\"LATE_DENIAL\".to_string()); }" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 594; end_line = 597;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { tokio::time::sleep(Duration::from_secs(2)).await; drop(elicitation); }" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 722; end_line = 722;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { session.terminate_background_terminal(process_id).await }" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 814; end_line = 819;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { write_stdin( &session, &turn, process_id, \"\", /*yield_time_ms*/ 60_000, ) .await }" };
  { source = "core/src/unified_exec/oneshot.rs"; line = 61; end_line = 117;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { let manager = &context.session.services.unified_exec_manager; if \
      Instant::now().checked_add(timeout).is_none() { return ( Err(UnifiedExecError::process_failed( \
      \"timeout_ms is too large\".into(), )), \"failed\", ); } let process = OnceLock::new(); let mut \
      completion = Completion { timeout, timed_out: false, process: &process, }; let result = { let \
      mode = ExecMode::OneShot(&mut completion); let mut execution = \
      Box::pin(manager.exec_command_inner(request, &context, mode)); tokio::select! { biased; _ = \
      context.cancellation_token.cancelled() => { if let Some(process) = process.get() { if \
      !process.has_exited() && let Err(err) = process.terminate_confirmed().await { \
      process.fail_and_terminate(err.to_string()); } // An exited remote shell can still have open \
      output pipes.\nprocess.cancellation_token().cancel(); let _ = execution.await; } return ( \
      Err(UnifiedExecError::process_failed(\"command cancelled\".into())), \"cancelled\", ); } result \
      = &mut execution => result, } }; let outcome = if completion.timed_out { \"timed_out\" } else \
      if result.is_ok() { \"exited\" } else { \"failed\" }; let result = result.map(|mut output| { if \
      completion.timed_out { output.process_id = None; } output }); (result, outcome) }" };
  { source = "core/src/unified_exec/process.rs"; line = 265; end_line = 268;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let result = handle.terminate_gracefully().await; \
      process.complete_termination(result.map_err(|err| err.to_string())); }" };
  { source = "core/src/unified_exec/process.rs"; line = 285; end_line = 287;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let _ = process_handle.terminate().await; }" };
  { source = "core/src/unified_exec/process.rs"; line = 457; end_line = 461;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let exit_code = exit_rx.await.ok(); state_tx.send_modify(|state| \
      state.exited(exit_code)); cancellation_token.cancel(); }" };
  { source = "core/src/unified_exec/process.rs"; line = 509; end_line = 666;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let drain = async { collection_finished.cancelled().await; let _ = \
      state_rx.wait_for(|state| state.has_exited).await; \
      tokio::time::sleep(REMOTE_OUTPUT_DRAIN_GRACE).await; // An active poll keeps its own deadline, \
      including transport recovery.\ninteraction_lock.lock_owned().await }; tokio::pin!(drain); let \
      mut final_drain = false; let mut last_seq: u64 = 0; loop { let received = tokio::select! { \
      received = events.recv() => Some(received), guard = &mut drain, if output_drain_policy == \
      OutputDrainPolicy::WaitForOutputClosure && !final_drain => { // Later polls must remain able to \
      collect output while this read recovers.\ndrop(guard); final_drain = true; None } }; let event \
      = match received { Some(Ok(event)) => Some(event), \
      Some(Err(broadcast::error::RecvError::Lagged(_))) | None => None, \
      Some(Err(broadcast::error::RecvError::Closed)) => { state_tx.send_modify(|state| { \
      state.failed(\"exec-server process event stream closed\".to_string()); }); break; } }; let \
      event_seq = event.as_ref().and_then(|event| match event { ExecProcessEvent::Output(chunk) => \
      Some(chunk.seq), ExecProcessEvent::Exited { seq, .. } | ExecProcessEvent::Closed { seq } => { \
      Some(*seq) } ExecProcessEvent::Failed(_) => None, }); let missing_sandbox_denial = matches!( \
      event.as_ref(), Some(ExecProcessEvent::Exited { sandbox_denied: None, .. }) ); if \
      event.is_none() || event_seq.is_some_and(|seq| seq > last_seq.saturating_add(1)) || \
      missing_sandbox_denial { // The final drain read waits for transport recovery and collects \
      retained\n// output before closing an idle session with inherited pipes still open.\nlet \
      response = match process .read( Some(last_seq), /*max_bytes*/ None, /*wait_ms*/ Some(0), ) \
      .await { Ok(response) => response, Err(err) => { state_tx.send_modify(|state| \
      state.failed(err.to_string())); break; } }; let ExecReadResponse { chunks, next_seq, exited, \
      exit_code, closed, failure, sandbox_denied, } = response; for chunk in \
      chunks.into_iter().filter(|chunk| chunk.seq > last_seq) { let bytes = chunk.chunk.into_inner(); \
      let mut guard = output_buffer.lock().await; guard.push_chunk(chunk.stream, &bytes); \
      drop(guard); let _ = output_tx.send(bytes); output_notify.notify_waiters(); } last_seq = \
      last_seq.max(next_seq.saturating_sub(1)); if let Some(message) = failure { \
      state_tx.send_modify(|state| state.failed(message)); break; } if sandbox_denied || exited { \
      state_tx.send_modify(|state| { state.sandbox_denied |= sandbox_denied; if exited { \
      state.exited(exit_code); } }); } if closed || final_drain { break; } if exited && \
      output_drain_policy == OutputDrainPolicy::BoundedAfterExit { cancellation_token.cancel(); } \
      continue; } let Some(event) = event else { continue; }; match event { \
      ExecProcessEvent::Output(chunk) => { if chunk.seq <= last_seq { continue; } last_seq = \
      chunk.seq; let bytes = chunk.chunk.into_inner(); let mut guard = output_buffer.lock().await; \
      guard.push_chunk(chunk.stream, &bytes); drop(guard); let _ = output_tx.send(bytes); \
      output_notify.notify_waiters(); } ExecProcessEvent::Exited { seq, exit_code, sandbox_denied, } \
      => { if seq <= last_seq { continue; } last_seq = seq; state_tx.send_modify(|state| { \
      state.sandbox_denied |= sandbox_denied.unwrap_or(false); state.exited(Some(exit_code)); }); if \
      output_drain_policy == OutputDrainPolicy::BoundedAfterExit { cancellation_token.cancel(); } } \
      ExecProcessEvent::Closed { seq } => { if seq <= last_seq { continue; } break; } \
      ExecProcessEvent::Failed(message) => { state_tx.send_modify(|state| state.failed(message)); \
      break; } } } drop(close_output); cancellation_token.cancel(); if final_drain { \
      tokio::spawn(async move { let _ = process.terminate().await; }); } }" };
  { source = "core/src/unified_exec/process.rs"; line = 662; end_line = 664;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let _ = process.terminate().await; }" };
  { source = "core/src/unified_exec/process.rs"; line = 682; end_line = 701;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let _close_output = close_output; let mut stdout_open = true; let mut stderr_open \
      = true; while stdout_open || stderr_open { let (stream, chunk) = tokio::select! { chunk = \
      stdout.recv(), if stdout_open => (ExecOutputStream::Stdout, chunk), chunk = stderr.recv(), if \
      stderr_open => (ExecOutputStream::Stderr, chunk), }; if let Some(chunk) = chunk { \
      output_buffer.lock().await.push_chunk(stream, &chunk); let _ = output_tx.send(chunk); \
      output_notify.notify_waiters(); } else if stream == ExecOutputStream::Stdout { stdout_open = \
      false; } else { stderr_open = false; } } }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 420; end_line = 438;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let denied = tokio::select! { _ = network_cancelled.cancelled() => true, _ = \
      process_exited.cancelled() => { if process.upgrade().is_none() { return; } // A yielded process \
      stays registered until its next poll.\nwait_for_late_network_denial(&network_cancelled).await } \
      }; if !denied { return; } let message = network_denial_message(Some(deferred)); if let \
      Some(process) = process.upgrade() { process.fail_and_terminate(message); } }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 501; end_line = 523;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { let manager = &child.session.services.unified_exec_manager; if \
      manager.startup_publications.is_closed() { return Err(UnifiedExecError::Cancelled); } // Both \
      branches run on this task. The flag never crosses tasks.\nlet publishing = \
      AtomicBool::new(false); let mode = ExecMode::Resumable { publishing: &publishing, }; let mut \
      command = Box::pin(manager.exec_command_inner(request, &child, mode)); tokio::select! { biased; \
      _ = dropped.cancelled() => { if !publishing.load(Ordering::Relaxed) { return \
      Err(UnifiedExecError::Cancelled); } child.cancellation_token.cancel(); command.await } result = \
      &mut command => result, } }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 635; end_line = 671;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let model_context = context.step_context.model_context(); let mut event_ctx = \
      ToolEventCtx::new( context.session.as_ref(), context.step_context.turn.as_ref(), \
      &context.step_context.settings.model_info, &context.call_id, /*turn_diff_tracker*/ None, ); \
      event_ctx.model_context = Some(&model_context); event_ctx.proposal_started_at_ms = \
      started_at_ms; // Legacy waits for the child to spawn, while MXC returns a launcher.\n// Use \
      the same start for both without moving the output collection deadline.\nif \
      started_at_ms.is_none() && matches!( process.sandbox_type(), \
      Some(SandboxType::WindowsRestrictedToken | SandboxType::WindowsMxc) ) { event_ctx .turn \
      .turn_timing_state .record_item_started(context.call_id.clone(), launch_started_at_ms) .await; \
      } emitter.begin(event_ctx).await; // Serialize remote collection with later polls and final \
      transcript publication.\nlet interaction = if process.output_handles().drain_policy == \
      OutputDrainPolicy::WaitForOutputClosure { Some(process.interaction_lock().lock_owned().await) } \
      else { None }; start_streaming_output(&process, &context); interaction }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1394; end_line = 1400;
    context = "bound"; suffix = "semicolon";
    text =
      "async move { let _reservation = reservation; if let Some(begin) = pending_begin { begin.await; \
      } watcher.await; }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1916; end_line = 1923;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { unregister_network_approval_for_entry(&entry); if graceful { \
      entry.process.terminate_gracefully().await; } else { entry.process.terminate(); } }" };
  { source = "core/src/unified_exec/shell_snapshot.rs"; line = 69; end_line = 170;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { for environment in environments.turn_environments() { // Remote starts cannot \
      cancel an in-flight capture. Leave them, deferred\n// environments, and managed networking on \
      the normal lazy capture path.\nif environment.environment().is_remote() || \
      !environment.shell_snapshot_v2_supported || !environment.config().allow_login_shell || \
      environment.config().network_policy.is_some() { continue; } let shell = \
      environment.shell.as_ref().unwrap_or(user_shell.as_ref()); if !matches!( shell.shell_type, \
      ShellType::Bash | ShellType::Zsh | ShellType::Sh ) { continue; } let sandbox = \
      SandboxManager::new() .should_sandbox( environment.permission_profile(), \
      SandboxablePreference::Auto, /*has_managed_network_requirements*/ false, ) .then(|| \
      FileSystemSandboxContext { sandbox_override: SandboxOverride::NoOverride, permissions: \
      environment.permission_profile().clone(), cwd: environment.cwd().clone(), workspace_roots: \
      environment.workspace_roots().to_vec(), user_home_dir: None, temporary_directories: None, \
      windows_sandbox_selection: executor_windows_sandbox_selection( \
      environment.config().windows_sandbox_type, environment.config().windows_sandbox_level, \
      environment.cwd(), ), windows_sandbox_proxy_settings_mode: Some( \
      session.windows_sandbox_proxy_settings_mode, ), use_legacy_landlock: \
      environment.config().use_legacy_landlock, }); let mut env = \
      apply_unified_exec_env(HashMap::new()); env.insert( CODEX_THREAD_ID_ENV_VAR.to_string(), \
      session.thread_id().to_string(), ); inject_session_env(&mut env, session.session_id()); \
      inject_apply_patch_env(&mut env); inject_permission_profile_env( &mut env, \
      environment.active_permission_profile().as_ref(), ); #[cfg(unix)] if let Some(path) = \
      environment.shell_environment_policy().r#set.get(\"PATH\") { env.insert(\"PATH\".to_string(), \
      path.clone()); crate::tools::runtimes::apply_package_path_prepend( &mut env, &mut \
      crate::tools::runtimes::RuntimePathPrepends::default(), ); } let params = ExecParams { \
      process_id: format!(\"shell-snapshot-warmup-{}\", Uuid::new_v4()).into(), metadata: None, // \
      This capture-only operation never starts the command or routes\n// speculative work through \
      tool approvals or exec-policy bypass.\nargv: shell.derive_exec_args(\"\", /*use_login_shell*/ \
      true), cwd: environment.cwd().clone(), env_policy: Some(exec_env_policy_from_shell_policy( \
      environment.shell_environment_policy(), )), shell_snapshot: Some(ShellSnapshotRequest { \
      scope_id: format!( \"{}:{}\", session.thread_id(), environment.selection.environment_id ), \
      shell: ShellInfo { name: shell.name().to_string(), path: \
      shell.shell_path.to_string_lossy().into_owned(), }, }), env, tty: false, pipe_stdin: false, \
      arg0: None, sandbox, enforce_managed_network: false, managed_network: None, network_proxy: \
      None, }; let result = environment .environment() .get_exec_backend() \
      .prewarm_shell_snapshot(params) .await; if let Err(err) = result { tracing::debug!(\"failed to \
      warm shell snapshot: {err}\"); } } }" };
]
