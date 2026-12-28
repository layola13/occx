(* Completeness deepening round 82 (2026-12-26, tools
   line): body-level remaining statement let bindings
   with a computed initializer head -- a closure, a
   top-level operator expression or a macro
   invocation -- the initializer-head shapes the
   earlier call/place/literal/struct/match/await/
   combinator partitions expressly deferred, 510
   occurrences in all (see
   codex_body_let_computed_initializer_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the core share: 166 (core/tools 143, core/unified_exec 23)
   occurrences semantic 1:1, each occurrence a record
   of source, line, end_line, initializer_kind
   ([closure] / [operator] / [macro]), head_leaf (the
   operator symbol, the macro leaf, or [closure]),
   pattern_kind ([ident] / [mut-ident] / [tuple]) and
   statement text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  The initializer evaluates first, in full,
   and the pattern binds only after it completes: a
   closure captures without running its body,
   [&&] / [||] short-circuit closed, a comparison
   binds exactly what the operands decide, a macro
   binds exactly its written arms, and a fallible
   [?] inside any of them propagates before any name
   exists.  ococ overlap: OCaml [let] / [fun] has no
   Rust capture, [move] / [async] closure or
   macro-expansion surface to reuse; registered only,
   no replacement.  *)

open Codex_body_let_computed_initializer_semantics

let bodied_occurrences = 166

let all_occurrences : computed_initializer_let list =
  [
    { source = "core/src/tools/approvals.rs"; line = 616;
      end_line = 616;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let is_mcp_tool_call = matches!(action, \
      ApprovalAction::McpToolCall { .. });" };
    { source = "core/src/tools/approvals.rs"; line = 617;
      end_line = 617;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let is_network_approval = matches!(action, \
      ApprovalAction::NetworkAccess { .. });" };
    { source = "core/src/tools/approvals.rs"; line = 626;
      end_line = 627;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let needs_verdict = ctx.requires_human_approval() || \
      (ctx.strict_auto_review && \
      ctx.review_context.encrypted_mcp_call.is_some());" };
    { source = "core/src/tools/approvals.rs"; line = 746;
      end_line = 746;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let is_network_approval = matches!(&action, \
      ApprovalAction::NetworkAccess { .. });" };
    { source = "core/src/tools/approvals.rs"; line = 842;
      end_line = 883;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let request = || async { self.request_command_approval( \
      ctx.review_context.turn(), if human_once { \
      ExecApprovalKind::HumanCommand } else { \
      ExecApprovalKind::Command }, ctx.review_context.model_context(), \
      ctx.call_id.clone(), Some(&ctx.call_id), \
      ctx.new_command_approval_id(), Some(environment_id.clone()), \
      command.clone(), cwd.clone(), reason, if human_once { None } \
      else { ctx.network_approval_context .clone() .map(|context| \
      (context, NetworkApprovalTurn::AnyActive)) }, if human_once { \
      None } else { proposed_execpolicy_amendment.clone() }, \
      additional_permissions.clone(), human_once.then(|| { vec![ \
      ReviewDecision::Approved, ReviewDecision::denied(\"rejected by \
      user\"), ReviewDecision::Abort, ] }), environment .filter(|_| \
      !human_once && ctx.network_approval_context.is_none()), \
      command_approval, ) .await };" };
    { source = "core/src/tools/approvals.rs"; line = 947;
      end_line = 969;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let ask = || async { let directory = \
      RegisteredPath::new(environment_id.clone(), cwd.clone()); let \
      reason = if changes .keys() .all(|path| \
      directory.resolve_uri(path).is_some()) { reason } else { let \
      action = reason.as_deref().unwrap_or(\"Apply proposed file \
      edits\"); Some(format!(\"{action} on {environment_id:?} in \
      {cwd}\")) }; self.request_patch_approval( \
      ctx.review_context.turn(), ctx.call_id.clone(), \
      changes.as_ref().clone(), Some(directory), reason, None, ) \
      .await };" };
    { source = "core/src/tools/code_mode/delegate.rs"; line = 224;
      end_line = 227;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let message = tokio::select! { _ = &mut shutdown_rx => break, \
      message = dispatch_rx.recv() => message.ok(), };" };
    { source = "core/src/tools/code_mode/delegate.rs"; line = 324;
      end_line = 328;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let response = tokio::select! { biased; _ = \
      cancellation_token.cancelled() => invocation.await, response = \
      &mut invocation => response, };" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 256;
      end_line = 271;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let session = tokio::select! { biased; _ = \
      self.shutdown_token.cancelled() => { return Err(\"code mode \
      session is shutting down\".to_string()); } session = async { if \
      self.heartbeat_interval_s == 0 { \
      self.session_provider.create_session().await } else { \
      self.session_provider.create_session_with_options(CodeModeSessionOptions \
      { heartbeat_interval_s: self.heartbeat_interval_s, \
      ..self.session_provider.default_session_options() }).await } } \
      => session?, };" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 433;
      end_line = 434;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let is_write_stdin = call.tool_name.is_default_namespace() && \
      call.tool_name.name == \"write_stdin\";" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 447;
      end_line = 447;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let stdin_aborted = is_write_stdin && \
      output.result.was_aborted();" };
    { source = "core/src/tools/code_mode/output.rs"; line = 27;
      end_line = 27;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let wall_time_seconds = (wall_time.as_secs_f32() * 10.0).round() \
      / 10.0;" };
    { source = "core/src/tools/code_mode/output.rs"; line = 59;
      end_line = 59;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let total_seconds = handler_duration_ms as f64 / 1_000.0;" };
    { source = "core/src/tools/code_mode/output.rs"; line = 63;
      end_line = 63;
      initializer_kind = "operator";
      head_leaf = "-";
      pattern_kind = "ident";
      text = "let overhead_seconds = total_seconds - host_seconds;" };
    { source = "core/src/tools/context.rs"; line = 672;
      end_line = 672;
      initializer_kind = "operator";
      head_leaf = "-";
      pattern_kind = "ident";
      text = "let excess_bytes = output.len() - output_budget;" };
    { source = "core/src/tools/executed_tool_calls.rs"; line = 716;
      end_line = 720;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let keep_live_call = !self.captures_result_bodies || \
      state.direct_calls.len() < MAX_PENDING_EXECUTED_TOOL_CALLS || \
      item .id() .is_some_and(|id| \
      state.direct_calls.contains_key(id));" };
    { source = "core/src/tools/executed_tool_calls.rs"; line = 902;
      end_line = 902;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let at_pending_call_limit = state.pending_nested_calls == \
      MAX_PENDING_EXECUTED_TOOL_CALLS;" };
    { source = "core/src/tools/executed_tool_calls.rs"; line = 913;
      end_line = 916;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let truncated = matches!( call.arguments(), \
      ExecutedToolCallArguments::Truncated { .. } );" };
    { source = "core/src/tools/executed_tool_calls.rs"; line = 949;
      end_line = 957;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let update = |call: &mut ExecutedToolCall, can_bind_body: bool| \
      { if call.tool_result_id() != metadata.result_id() { \
      ResultBodyTurn::discard(turn, call.tool_result_id()); } \
      call.set_tool_result_metadata(metadata); if !can_bind_body { \
      ResultBodyTurn::discard_call(turn, call); } };" };
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 215;
      end_line = 227;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let has_truncated_bindings = state .retained_calls .values() \
      .any(|retained| !retained.truncated_call_index_by_id.is_empty()) \
      || state.cells.values().any(|cell| { \
      cell.truncated_metadata_binding_valid && \
      cell.pending_calls.values().any(|call| { matches!( \
      call.arguments(), ExecutedToolCallArguments::Truncated { .. } ) \
      && !call.has_tool_result_metadata() }) });" };
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 369;
      end_line = 369;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let valid_output = output_counts.get(call_id) == Some(&1) && \
      matches_input;" };
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 401;
      end_line = 405;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let keep_truncated_binding = \
      cell.truncated_metadata_binding_valid && \
      cell.observed_truncated_call && (!cell.dispatch_closed || \
      !truncated_call_index_by_id.is_empty() || \
      has_retained_truncated_calls);" };
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 497;
      end_line = 498;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let intact = output_counts.get(call_id) == Some(&1) && \
      matches_inventory && matches_input;" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 314;
      end_line = 322;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let record = |id: &str| { let source = ToolCallSource::CodeMode \
      { cell_id: cell.as_str().to_string(), runtime_tool_call_id: \
      id.into(), }; let output = captured_mcp_output(&capture, \
      json!({\"content\": [{\"type\": \"text\", \"text\": id}]})); \
      recorder.record_accepted_result(&source, &id.into(), &output); \
      };" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 335;
      end_line = 341;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let selected = |items: &[ResponseItem]| { capture \
      .for_input(items, \
      &turn.auth_manager.as_ref().unwrap().auth_owner()) .into_iter() \
      .map(|(item, row, _)| (item, row)) .collect::<Vec<_>>() };" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1196;
      end_line = 1199;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let source = |cell_id: &str| ToolCallSource::CodeMode { cell_id: \
      cell_id.to_string(), runtime_tool_call_id: \
      \"runtime-call\".to_string(), };" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1514;
      end_line = 1526;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let record = |origin: &str, id: &str, text_bytes: usize| { let \
      source = ToolCallSource::CodeMode { cell_id: origin.to_string(), \
      runtime_tool_call_id: id.to_string(), }; let output = \
      captured_mcp_output( &capture, json!({ \"content\": [{\"type\": \
      \"text\", \"text\": \"x\".repeat(text_bytes)}], \"_meta\": \
      {\"id\": id} }), ); recorder.record_accepted_result(&source, \
      &id.into(), &output); };" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1527;
      end_line = 1539;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let bind = |id: &str, text_bytes: usize| { let cell = \
      CellId::new(id.to_string()); recorder.start_cell(&cell, id); \
      record_nested_call(&recorder, &cell, id); record(id, id, \
      text_bytes); let mut output = exec_output(id); \
      recorder.attach_direct_call_to_output( &mut output, None, \
      &thread_context_ids(), ); [exec_input(id), output] };" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1540;
      end_line = 1546;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let selected = |items: &[ResponseItem]| { capture \
      .for_input(items, \
      &turn.auth_manager.as_ref().unwrap().auth_owner()) .into_iter() \
      .map(|(item, row, _)| (item, row)) .collect::<Vec<_>>() };" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1610;
      end_line = 1613;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let source = |cell_id: &str| ToolCallSource::CodeMode { cell_id: \
      cell_id.to_string(), runtime_tool_call_id: \
      \"runtime-call\".to_string(), };" };
    { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; line = 118;
      end_line = 118;
      initializer_kind = "operator";
      head_leaf = "|";
      pattern_kind = "ident";
      text = "let step = (hash >> 32) as usize | 1;" };
    { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; line = 121;
      end_line = 121;
      initializer_kind = "operator";
      head_leaf = "%";
      pattern_kind = "ident";
      text = "let bit = first.wrapping_add(probe.wrapping_mul(step)) % \
      (ID_FILTER_WORDS * 64);" };
    { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; line = 123;
      end_line = 123;
      initializer_kind = "operator";
      head_leaf = "<<";
      pattern_kind = "ident";
      text = "let mask = 1_u64 << (bit % 64);" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 66;
      end_line = 76;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let make_output = |id: &str| { let mut call = \
      ExecutedToolCall::new(\"connector_tool\".to_string(), \
      json!({})); \
      call.set_tool_result_metadata(ToolResultMetadata::new(&metadata)); \
      let mut item = output(id); \
      recorder.attach_direct_call_to_output( &mut item, Some((call, \
      recorder.reserve_direct_call().unwrap())), \
      &thread_context_ids(), ); item };" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 140;
      end_line = 142;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let bodies = |items: &[ResponseItem]| { capture.for_input(items, \
      &turn.auth_manager.as_ref().unwrap().auth_owner()) };" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 148;
      end_line = 163;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let attach = |id: &str, args| { let mut call = \
      ExecutedToolCall::new(\"read\".into(), args); let body_id = \
      capture .start_capture( None) .and_then(|call| \
      call.record(&result, |_| true)) .and_then(|pending| \
      pending.accept()) .expect(\"room for the Direct body\"); \
      call.set_tool_result_metadata(ToolResultMetadata::default().with_result_id(Some(body_id))); \
      let mut item = output(id); \
      recorder.attach_direct_call_to_output( &mut item, Some((call, \
      recorder.reserve_direct_call().unwrap())), \
      &thread_context_ids(), ); item };" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 202;
      end_line = 207;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let hosted = |token| { let mut headers = http::HeaderMap::new(); \
      headers.insert(\"authorization\", \
      http::HeaderValue::from_static(token)); \
      headers.insert(\"chatgpt-account-id\", \
      \"workspace-a\".parse().unwrap()); \
      CodexAuth::Headers(AuthHeaders::new(headers)) };" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 238;
      end_line = 238;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let bodies = |items: &[ResponseItem]| capture.for_input(items, \
      &owner);" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 243;
      end_line = 260;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let attach = |id: &str| { let mut call = \
      ExecutedToolCall::new(\"read\".into(), json!({\"id\": id})); \
      call.set_tool_result_metadata( \
      ToolResultMetadata::new(&metadata).with_result_id( capture \
      .start_capture( None) .and_then(|call| call.record(&result, |_| \
      true)) .and_then(|pending| pending.accept()), ), ); let mut item \
      = output(id); recorder.attach_direct_call_to_output( &mut item, \
      Some((call, recorder.reserve_direct_call().unwrap())), \
      &thread_context_ids(), ); item };" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 407;
      end_line = 407;
      initializer_kind = "operator";
      head_leaf = "-";
      pattern_kind = "ident";
      text = "let overage = executed_tool_call_metadata_bytes(&expected) - \
      available;" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 416;
      end_line = 416;
      initializer_kind = "operator";
      head_leaf = "-";
      pattern_kind = "ident";
      text = "let retained = MAX_RETAINED_DIRECT_METADATA_BYTES - available;" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 455;
      end_line = 457;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let prepare = |recorder: &ExecutedToolCalls| { \
      recorder.prepare_direct_call(&call, &ToolCallSource::Direct, \
      &step) };" };
    { source = "core/src/tools/handlers/config.rs"; line = 275;
      end_line = 279;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let can_confirm = invocation .step_context .tool_router \
      .exposes_tool(&Self::Update.tool_name()) && \
      allows_mcp_elicitation(target.current.approval_policy());" };
    { source = "core/src/tools/handlers/config.rs"; line = 392;
      end_line = 392;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let save_for_thread = matches!(defaults, \
      Some(SettingsDestination::Thread(_)));" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 260;
      end_line = 265;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let result_metadata_capture_allowed = invocation .session \
      .services .analytics_events_client .is_enabled() && \
      prepared.is_some_and(codex_mcp::PreparedMcpCall::is_host_owned_apps);" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 538;
      end_line = 543;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let is_encrypted = |item: &Value| { item.get(\"_meta\") \
      .and_then(|meta| meta.get(\"codex/encryptedContent\")) \
      .and_then(Value::as_bool) == Some(true) };" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 574;
      end_line = 577;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let is_inline_url = direct && payload .get(..\"data:\".len()) \
      .is_some_and(|prefix| prefix.eq_ignore_ascii_case(\"data:\"));" };
    { source = "core/src/tools/handlers/mcp_resource.rs"; line = 80;
      end_line = 80;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let multi_environment = catalog.exposure() == \
      McpServerExposure::EnvironmentQualified;" };
    { source = "core/src/tools/handlers/mod.rs"; line = 240;
      end_line = 243;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let uses_additional_permissions = matches!( sandbox_permissions, \
      SandboxPermissions::WithAdditionalPermissions );" };
    { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 63;
      end_line = 63;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let close_unloaded = owner.is_none() && \
      receiver_agent.is_some();" };
    { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 186;
      end_line = 186;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = Instant::now() + Duration::from_millis(timeout_ms \
      as u64);" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3359;
      end_line = 3359;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let start = || \
      manager.start_thread(StartThreadOptions::new(turn.config.as_ref().clone()));" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3907;
      end_line = 3914;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let attach_metrics = |mut turn: Arc<TurnContext>| { let context \
      = Arc::get_mut(&mut turn).unwrap(); context.session_telemetry = \
      context .session_telemetry .clone() \
      .with_metrics(metrics.clone()); turn };" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4049;
      end_line = 4055;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let label = |key| { point .attributes() .find(|a| a.key.as_str() \
      == key) .map(|a| a.value.as_str().into_owned()) \
      .unwrap_or_default() };" };
    { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; line = 68;
      end_line = 90;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let accepted = |status: Option<&AgentStatus>| { \
      turn.session_telemetry.record_multi_agent_stop_accepted( \
      session.session_id(), agent_id, &call_id, match action { \
      Handler::Interrupt => SubagentStopAction::Interrupt, \
      Handler::Stop => SubagentStopAction::Stop, }, status, ); match \
      action { Handler::Interrupt => agent_tool_output( action.name(), \
      InterruptAgentResult { previous_status: \
      status.cloned().unwrap_or(AgentStatus::NotFound), }, ), \
      Handler::Stop => { \
      boxed_tool_output(FunctionToolOutput::from_text(String::new(), \
      Some(true))) } } };" };
    { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 438;
      end_line = 453;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (_, accessible_connectors) = tokio::join!( \
      refresh_remote_installed_plugins_cache_after_install( session, \
      turn, auth, plugin.id.as_str(), ), \
      refresh_missing_requested_connectors( session, turn, mcp, auth, \
      &plugin.app_connector_ids, plugin.id.as_str(), ) );" };
    { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 204;
      end_line = 204;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let has_answer = matches!(&answer, Some((\"pick_one\", answer)) \
      if !answer.trim().is_empty());" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 236;
      end_line = 236;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let nested = matches!(source, ToolCallSource::CodeMode { .. });" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 285;
      end_line = 290;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let model_only = \
      router.registered_tool(&search_name).is_some_and(|tool| { \
      is_hidden_by_code_mode_only(router.tool_mode(), &search_name, \
      tool.exposure) }) && router .model_visible_specs() .iter() \
      .any(|spec| matches!(spec, ToolSpec::ToolSearch { .. }));" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 468;
      end_line = 468;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let select = |entry: &ToolSearchEntry| \
      Some(entry.to_loadable_spec());" };
    { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 34;
      end_line = 34;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let select = |entry: &super::ToolSearchEntry| \
      Some(entry.to_loadable_spec());" };
    { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 36;
      end_line = 36;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "mut-ident";
      text = "let mut search = pin!(handler.search(\"Create events\", 1, \
      select));" };
    { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 40;
      end_line = 40;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "mut-ident";
      text = "let mut search = pin!(handler.search(\"Create events\", 1, \
      select));" };
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 229;
      end_line = 233;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let aborted = || { \
      boxed_tool_output(AbortedToolOutput::exec_command( \
      started.elapsed().as_secs_f32().max(0.1), )) };" };
    { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 177;
      end_line = 188;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let requires_host_native_cwd = !environment.is_remote() && \
      SandboxManager::new().select_initial( \
      turn_environment.permission_profile(), \
      SandboxablePreference::Auto, \
      codex_protocol::sandbox::effective_windows_sandbox_type( \
      turn_environment.config().windows_sandbox_type, \
      turn_environment.config().windows_sandbox_level, ), step.turn \
      .network_for(turn_environment.permission_profile()) .is_some(), \
      ) != SandboxType::None;" };
    { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 191;
      end_line = 192;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let cwd_uses_native_convention = cwd.infer_path_convention() == \
      Some(PathConvention::native());" };
    { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 298;
      end_line = 300;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let additional_permissions_allowed = \
      exec_permission_approvals_enabled || \
      (session.features().enabled(Feature::RequestPermissionsTool) && \
      permissions.permissions_preapproved);" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 175;
      end_line = 175;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let sanitize = mode.decoder == PromptImageDecoder::Sanitizer;" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 176;
      end_line = 177;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let invalid_image = || \
      FunctionCallError::RespondToModel(VIEW_IMAGE_INVALID_MESSAGE.to_string());" };
    { source = "core/src/tools/mod.rs"; line = 113;
      end_line = 113;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let duration_seconds = ((exec_output.duration.as_secs_f32()) * \
      10.0).round() / 10.0;" };
    { source = "core/src/tools/network_approval.rs"; line = 1249;
      end_line = 1250;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let executor_owns_proxy = proxy.local_runtime().is_none() && \
      environment.is_some_and(|environment| \
      environment.environment().is_remote());" };
    { source = "core/src/tools/network_approval_tests.rs"; line = 527;
      end_line = 527;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (decision, ()) = tokio::join!(decision, snapshot);" };
    { source = "core/src/tools/network_approval_tests.rs"; line = 542;
      end_line = 552;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let owner = |id: &str| { let host = HostApprovalKey { \
      environment_id: \"local\".to_string(), host: \
      \"example.com\".to_string(), protocol: \"https\", port: 443, }; \
      let key = pending_key(host, &turn.sub_id, id); let (pending, _) \
      = service.get_or_create_pending_approval(key.clone()); \
      PendingHostApprovalOwner::new(service, key, pending, None) };" };
    { source = "core/src/tools/orchestrator.rs"; line = 159;
      end_line = 162;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let human_once = matches!( requirement, \
      ExecApprovalRequirement::NeedsHumanApproval { .. } );" };
    { source = "core/src/tools/orchestrator.rs"; line = 163;
      end_line = 178;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let approval_context = || ApprovalContext { exec_requirement: \
      Some(requirement.clone()), review_context: \
      GuardianReviewContext::from(&tool_ctx.step_context), \
      cancellation_token: Some(tool_ctx.cancellation_token.clone()), \
      call_id: tool_ctx.call_id.clone(), tool_name: \
      tool_ctx.tool_name.clone(), strict_auto_review, approval_reason: \
      match &requirement { ExecApprovalRequirement::NeedsApproval { \
      reason, .. } | ExecApprovalRequirement::NeedsHumanApproval { \
      reason } => reason.clone(), ExecApprovalRequirement::Skip { .. } \
      | ExecApprovalRequirement::Forbidden { .. } => None, }, \
      retry_reason: None, network_approval_context: None, };" };
    { source = "core/src/tools/orchestrator.rs"; line = 179;
      end_line = 185;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let request_approval = async |tool: &mut T, action, context| { \
      let approval = tool_ctx .session .request_approval(action, \
      context, tool.command_approval()) .await; \
      approval.result.map(|_| approval.source) };" };
    { source = "core/src/tools/orchestrator.rs"; line = 304;
      end_line = 305;
      initializer_kind = "operator";
      head_leaf = "!=";
      pattern_kind = "ident";
      text = "let sandbox_requested = sandbox_override != \
      SandboxOverride::BypassSandboxFirstAttempt && \
      policy_requires_sandbox;" };
    { source = "core/src/tools/orchestrator.rs"; line = 405;
      end_line = 414;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let allow_on_request_network_prompt = matches!(approval_policy, \
      AskForApproval::OnRequest) && network_approval_context.is_some() \
      && matches!( default_exec_approval_requirement( approval_policy, \
      &file_system_sandbox_policy ), \
      ExecApprovalRequirement::NeedsApproval { .. } );" };
    { source = "core/src/tools/orchestrator.rs"; line = 453;
      end_line = 460;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let same_scope = matches!( action, ApprovalAction::ApplyPatch { \
      .. } | ApprovalAction::ExecCommand { sandbox_permissions: \
      SandboxPermissions::RequireEscalated, .. } );" };
    { source = "core/src/tools/orchestrator.rs"; line = 483;
      end_line = 490;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let reuse_approval = same_scope && !human_once && \
      !strict_auto_review && network_approval_context.is_none() && \
      matches!( initial_approval_source, \
      Some(ApprovalResolutionSource::User | \
      ApprovalResolutionSource::Hook) );" };
    { source = "core/src/tools/parallel.rs"; line = 297;
      end_line = 307;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let record_result_ready = move |turn_id: &str, tool_name: \
      &codex_tools::ToolName, call_id: &str| { \
      call_trace::result_ready( thread_id, turn_id, tool_name, \
      call_id, trace_source, started.elapsed(), ); };" };
    { source = "core/src/tools/parallel.rs"; line = 310;
      end_line = 322;
      initializer_kind = "macro";
      head_leaf = "trace_span";
      pattern_kind = "ident";
      text = "let dispatch_span = trace_span!( \
      \"dispatch_tool_call_with_code_mode_result\", otel.name = \
      %call.tool_name, tool_name = %call.tool_name, thread.id = \
      %session.thread_id, conversation.id = %session.thread_id, \
      turn.id = %turn.sub_id, turn_id = %turn.sub_id, tool_source = \
      trace_source.as_str(), call_id = call.call_id.as_str(), \
      codex.tool.phase = \"dispatch\", aborted = false, );" };
    { source = "core/src/tools/parallel.rs"; line = 435;
      end_line = 438;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let join_error = |err| { drop(call_state.invocation.take()); \
      Self::tool_task_join_error(err) };" };
    { source = "core/src/tools/parallel.rs"; line = 439;
      end_line = 462;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "mut-ident";
      text = "let mut result = tokio::select! { res = &mut dispatch_handle => \
      res.map_err(join_error)?, _ = cancellation_token.cancelled() => \
      { if finishes_on_cancellation || \
      call_state.terminal_outcome.get().is_some() || \
      dispatch_handle.is_finished() { \
      dispatch_handle.await.map_err(join_error)? } else { let secs = \
      started.elapsed().as_secs_f32().max(0.1); \
      abort_dispatch_span.record(\"aborted\", true); \
      dispatch_handle.abort(); match dispatch_handle.await { \
      Ok(result) => result, Err(err) if err.is_cancelled() => { \
      record_result_ready(&abort_turn.sub_id, &call.tool_name, \
      &call.call_id); \
      Err(ToolDispatchError::Aborted(ToolAbort::User(secs))) } \
      Err(err) => Err(Self::tool_task_join_error(err).into()), } } }, \
      };" };
    { source = "core/src/tools/parallel.rs"; line = 617;
      end_line = 617;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let duration_ms = |duration: std::time::Duration| \
      u64::try_from(duration.as_millis()).ok();" };
    { source = "core/src/tools/parallel.rs"; line = 816;
      end_line = 816;
      initializer_kind = "operator";
      head_leaf = "-";
      pattern_kind = "ident";
      text = "let started_at = Instant::now() - Duration::from_secs( 5);" };
    { source = "core/src/tools/parallel.rs"; line = 979;
      end_line = 985;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let duration_field = |name: &str| { \
      timing_event.split_whitespace().find_map(|field| { field \
      .strip_prefix(&format!(\"{name}=\")) .and_then(|value| \
      value.parse::<u64>().ok()) }) };" };
    { source = "core/src/tools/registry.rs"; line = 341;
      end_line = 344;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let producer_bounded_tool_audio = file_backed_tool_audio && \
      result.output_budget_applied() && matches!(&item, \
      ResponseItem::FunctionCallOutput { output, .. } | \
      ResponseItem::CustomToolCallOutput { output, .. } if \
      output.contains_audio());" };
    { source = "core/src/tools/registry.rs"; line = 917;
      end_line = 946;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let fail_before_execution = async |dispatch_trace: \
      ToolDispatchTrace, invocation: &ToolInvocation, err: \
      FunctionCallError| { let log_payload = \
      tool_log_payload(&invocation.payload, &invocation.source); \
      otel.tool_result_with_tags( &tool_name, &call_id_owned, \
      log_payload.as_ref(), Duration::ZERO, false, &err.to_string(), \
      &tool_result_tags, &extra_trace_fields, ); if \
      tool.is_builtin_control_tool() { let mut analytics = \
      ControlToolCallGuard::new(invocation); \
      analytics.finish(ControlToolCallStatus::Failed); } \
      dispatch_trace.record_failed(&err); \
      notify_tool_finish_if_unclaimed( invocation, \
      call_state.as_deref(), ToolCallOutcome::Failed { \
      handler_executed: false, }, ) .await; err };" };
    { source = "core/src/tools/registry_tests.rs"; line = 331;
      end_line = 331;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let handler = |tool_name| Arc::new(TestHandler { tool_name }) as \
      Arc<dyn CoreToolRuntime>;" };
    { source = "core/src/tools/registry_tests.rs"; line = 359;
      end_line = 359;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let handler = |tool_name| Arc::new(TestHandler { tool_name }) as \
      Arc<dyn CoreToolRuntime>;" };
    { source = "core/src/tools/registry_tests.rs"; line = 429;
      end_line = 429;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let handler = |tool_name| Arc::new(TestHandler { tool_name }) as \
      Arc<dyn CoreToolRuntime>;" };
    { source = "core/src/tools/registry_tests.rs"; line = 1424;
      end_line = 1424;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let post_hook = matches!(point, \
      PatchCancellationPoint::DuringPostHook);" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 320;
      end_line = 321;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let command_uses_session_zsh = session_shell.shell_type == \
      ShellType::Zsh && command[0] == shell_path.as_ref();" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 322;
      end_line = 324;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let reuse_session_shell = brokered && command[0] == \
      shell_path.as_ref() && matches!(session_shell.shell_type, \
      ShellType::Bash | ShellType::Zsh);" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 325;
      end_line = 327;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let original_shell_is_zsh = command_uses_session_zsh || \
      codex_shell_command::shell_detect::detect_shell_type(&command[0]) \
      == Some(ShellType::Zsh);" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 979;
      end_line = 1000;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let wrap_brokered_snapshot = |shell: &Shell, snapshot: \
      &AbsolutePathBuf, env: &HashMap<String, String>, prepends: \
      &RuntimePathPrepends| { maybe_wrap_shell_lc_with_snapshot( &[ \
      shell.shell_path.to_string_lossy().into_owned(), if \
      shell.shell_type == ShellType::Sh { \"-lc\" } else { \"-c\" } \
      .to_string(), \"/bin/sh -ic 'printf \\\"%s|%s\\\" \
      \\\"$OPENAI_API_KEY\\\" \\\"${ENV-unset}\\\"'\".to_string(), ], \
      shell, Some(snapshot), &HashMap::new(), env, prepends, ) };" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1001;
      end_line = 1003;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let wrap_snapshot = |snapshot: &AbsolutePathBuf, env: \
      &HashMap<String, String>| { wrap_brokered_snapshot(&posix_shell, \
      snapshot, env, &no_prepends) };" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1005;
      end_line = 1015;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let run_nested = |command: &[String], env: &HashMap<String, \
      String>| -> anyhow::Result<String> { let output = \
      Command::new(&command[0]) .args(&command[1..]) \
      .current_dir(dir.path()) .env_clear() .envs(env) .output()?; \
      anyhow::ensure!(output.status.success(), \"nested shell failed: \
      {output:?}\"); Ok(String::from_utf8(output.stdout)?) };" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1041;
      end_line = 1043;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let wrap_bash_snapshot = |snapshot: &AbsolutePathBuf, env: \
      &HashMap<String, String>| { wrap_brokered_snapshot(&shell, \
      snapshot, env, &no_prepends) };" };
    { source = "core/src/tools/runtimes/unified_exec.rs"; line = 247;
      end_line = 256;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let credential_broker_available = !environment_is_remote && \
      req.network.is_some() && ctx .step_context .turn .config \
      .permissions .network .as_ref() \
      .is_some_and(crate::config::NetworkProxySpec::credential_broker_enabled);" };
    { source = "core/src/tools/runtimes/unified_exec.rs"; line = 478;
      end_line = 488;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let brokered_shell_snapshot_missing = !environment_is_remote && \
      managed_network.is_some() && env \
      .get(codex_network_proxy::CREDENTIAL_BROKER_ACTIVE_ENV_KEY) \
      .is_some_and(|active| active == \"1\") && command .get(1) \
      .is_some_and(|flag| matches!(flag.as_str(), \"-lc\" | \"-c\")) \
      && !shell_snapshot_location .as_ref() .is_some_and(|snapshot| \
      snapshot.exists());" };
    { source = "core/src/tools/runtimes/unified_exec.rs"; line = 805;
      end_line = 810;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let approval_key = |prepared: &PreparedExecCommand| { runtime \
      .approval_action(&test_request(prepared, &reservation), \
      \"call-1\") .expect(\"build approval action\") .cache_keys() };" };
    { source = "core/src/tools/sandboxing_tests.rs"; line = 319;
      end_line = 326;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let command = || SandboxCommand { program: \"cmd.exe\".into(), \
      args: vec![\"/C\".to_string(), \"echo sandboxed\".to_string()], \
      cwd: cwd_uri.clone(), env: HashMap::new(), managed_network: \
      None, additional_permissions: None, };" };
    { source = "core/src/tools/sandboxing_tests.rs"; line = 327;
      end_line = 330;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let options = || crate::sandboxing::ExecOptions { expiration: \
      crate::exec::ExecExpiration::DefaultTimeout, capture_policy: \
      crate::exec::ExecCapturePolicy::ShellTool, };" };
    { source = "core/src/tools/sandboxing_tests.rs"; line = 406;
      end_line = 421;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let prepare = async |attempt: &SandboxAttempt<'_>, route, \
      proxy_launch| { attempt .env_for_exec_server( argv.clone(), \
      cwd_uri.clone(), HashMap::new(), route, proxy_launch, None, \
      crate::sandboxing::ExecOptions { expiration: \
      crate::exec::ExecExpiration::DefaultTimeout, capture_policy: \
      crate::exec::ExecCapturePolicy::ShellTool, }, ) .await };" };
    { source = "core/src/tools/spec_plan.rs"; line = 220;
      end_line = 224;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let can_defer_tools = tool_search_enabled(model_info, &registry) \
      && !dynamic_tools.iter().any(|tool| match tool { \
      DynamicToolSpec::Function(tool) => tool.name == \
      TOOL_SEARCH_TOOL_NAME, DynamicToolSpec::Namespace(namespace) => \
      namespace.name == TOOL_SEARCH_TOOL_NAME, });" };
    { source = "core/src/tools/spec_plan.rs"; line = 285;
      end_line = 289;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let exposes = |tool: ConfigTool| { let name = tool.tool_name(); \
      let key = codex_tools::code_mode_name_for_tool_name(&name); \
      router.code_mode_tool_names().get(&key) == Some(&name) };" };
    { source = "core/src/tools/spec_plan.rs"; line = 319;
      end_line = 322;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let can_call_encrypted_tools = \
      turn_context.config.model_provider_id == \
      codex_model_provider_info::OPENAI_PROVIDER_ID && !strict && \
      !crate::guardian::is_basic_session_source(&turn_context.session_source);" };
    { source = "core/src/tools/spec_plan.rs"; line = 366;
      end_line = 370;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let supported_connector = server.is_host_owned_apps() && \
      codex_connectors::connector_supports_encrypted_arguments( \
      &mcp.config().plugins, tool.connector_id.as_deref(), );" };
    { source = "core/src/tools/spec_plan.rs"; line = 406;
      end_line = 406;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let native_only = tool.exposure == \
      ToolExposure::DeferredModelOnly;" };
    { source = "core/src/tools/spec_plan.rs"; line = 443;
      end_line = 446;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let needs_direct_hint = tool_name.is_default_namespace() && \
      (!can_exec || !exposures.contains(ToolExposures::CODE_MODE) || \
      is_excluded_from_code_mode(turn_context, &tool_name));" };
    { source = "core/src/tools/spec_plan.rs"; line = 447;
      end_line = 448;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let prefer_direct = exposures.contains(ToolExposures::DIRECT) && \
      (!tool.exposure.is_deferred() || needs_direct_hint);" };
    { source = "core/src/tools/spec_plan.rs"; line = 570;
      end_line = 570;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let code_mode_enabled = matches!(tool_mode, ToolMode::CodeMode | \
      ToolMode::CodeModeOnly);" };
    { source = "core/src/tools/spec_plan.rs"; line = 588;
      end_line = 594;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let is_request_or_resource_tool = |tool: &RegisteredTool| { let \
      name = tool.runtime.tool_name(); let namespace = \
      crate::tools::handlers::request_tool_namespace(&name.name) \
      .or_else(|| mcp_resource_tool_namespace(&name.name)); \
      tool.is_trusted && namespace.is_some_and(|namespace| \
      name.namespace.as_deref() == Some(namespace)) };" };
    { source = "core/src/tools/spec_plan.rs"; line = 703;
      end_line = 707;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let include_tool_namespaces_info = turn_context .config \
      .tool_registry .turn_metadata_includes_tool_info && \
      model_info.use_responses_lite;" };
    { source = "core/src/tools/spec_plan.rs"; line = 902;
      end_line = 917;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let needs_model_search = model_info.deferred_message_user_tools \
      && effective_tool_mode(turn_context, model_info) == \
      ToolMode::CodeModeOnly && [ REQUEST_USER_INPUT_ASYNC_TOOL_NAME, \
      SEND_MESSAGE_TO_USER_ASYNC_TOOL_NAME, ] .into_iter() .any(|name| \
      { registry \
      .registered_tool(&ToolName::namespaced(MESSAGE_USER_NAMESPACE, \
      name)) .is_some_and(|tool| { tool.is_trusted && tool.exposure == \
      ToolExposure::DeferredModelOnly && \
      tool.runtime.search_info().is_some() }) });" };
    { source = "core/src/tools/spec_plan.rs"; line = 920;
      end_line = 923;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let is_required_model_search = needs_model_search && tool_name \
      == ToolName::plain(TOOL_SEARCH_TOOL_NAME) && \
      tool.exposure.is_direct() && matches!(tool.spec().as_ref(), \
      ToolSpec::ToolSearch { .. });" };
    { source = "core/src/tools/spec_plan.rs"; line = 998;
      end_line = 999;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let standalone_web_search_available = \
      standalone_web_search_enabled(turn_context, model_info) && \
      registered_extension_tool_names.contains(&ToolName::namespaced(\"web\", \
      \"run\"));" };
    { source = "core/src/tools/spec_plan.rs"; line = 1347;
      end_line = 1350;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let incremental_exec_enabled = model_info.use_responses_lite && \
      features.enabled(Feature::IncrementalTools) && \
      features.enabled(Feature::IncrementalExecTools) && tool_mode == \
      ToolMode::CodeModeOnly;" };
    { source = "core/src/tools/spec_plan.rs"; line = 1471;
      end_line = 1473;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let id_only_context = \
      tool_environment_mode(context.environments).has_environment() && \
      config.include_environment_context && \
      context.model_info.defer_environment_context;" };
    { source = "core/src/tools/spec_plan.rs"; line = 1557;
      end_line = 1558;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let exec_permission_approvals_enabled = \
      features.enabled(Feature::ExecPermissionApprovals) && \
      context.tool_policy.expose_additional_permissions;" };
    { source = "core/src/tools/spec_plan.rs"; line = 1588;
      end_line = 1589;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let include_environment_id = \
      context.mcp.config().mcp_server_catalog.exposure() == \
      codex_mcp::McpServerExposure::EnvironmentQualified;" };
    { source = "core/src/tools/spec_plan.rs"; line = 1681;
      end_line = 1683;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let can_defer_user_messages = catalog_uses_message_user && \
      features.enabled(Feature::DeferAsyncUserMessaging) && \
      context.can_defer_tools;" };
    { source = "core/src/tools/spec_plan.rs"; line = 1717;
      end_line = 1723;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let root_messages = !turn_context.root_capabilities_restricted \
      && (features.enabled(Feature::SendMessageToUserAsync) || context \
      .model_info .experimental_supported_tools .iter() .any(|tool| \
      tool == \"send_message_to_user_async\"));" };
    { source = "core/src/tools/spec_plan.rs"; line = 1724;
      end_line = 1725;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let subagent_messages = features.subagent_async_messages_enabled \
      && turn_context.session_source.parent_thread_id().is_some();" };
    { source = "core/src/tools/spec_plan.rs"; line = 1857;
      end_line = 1857;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let include_environment_id = matches!(environment_mode, \
      ToolEnvironmentMode::Multiple);" };
    { source = "core/src/tools/spec_plan.rs"; line = 1888;
      end_line = 1889;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let can_spawn_v2 = multi_agent_v2_enabled(turn_context) && \
      model_allows_delegation(turn_context, context.model_info);" };
    { source = "core/src/tools/spec_plan.rs"; line = 1905;
      end_line = 1905;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let v3 = turn_context.multi_agent_version == \
      MultiAgentVersion::V3;" };
    { source = "core/src/tools/spec_plan.rs"; line = 1909;
      end_line = 1938;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let description = |tool_name| { let catalog = \
      model_messages.multi_agent_tool_description_override(tool_name); \
      if !v3 || (context.model_info.multi_agent_version == \
      Some(MultiAgentVersion::V3) && catalog.is_some()) { return \
      catalog; } match tool_name { \"spawn_agent\" if \
      disable_direct_message => Some( \"Spawn a worker. Its canonical \
      path is your path followed by its task name. Subscribe to a \
      channel and tell the worker to post results there. Use \
      fork_turns to choose how much history it inherits.\", ), \
      \"wait_agent\" if disable_direct_message => Some( \"Wait for a \
      notification, new user input or timeout. Read the agreed channel \
      for worker results.\", ), \"stop_agent\" if \
      disable_direct_message && catalog.is_none() => Some( \"Stop a \
      worker's current turn and release its slot. Before stopping \
      yourself, post your result and include your parent in \
      agents_to_notify. A failed post in the same batch or pending \
      input keeps your turn running. Posts do not resume stopped \
      workers.\", ), \"spawn_agent\" => Some( \"Spawn a worker to \
      handle the specified task. Its canonical path is your path \
      followed by its task name. Workers report results using \
      send_message. Use fork_turns to choose how much history they \
      inherit.\", ), \"send_message\" => Some( \"Send a message to an \
      agent. An idle worker starts a new turn in its existing \
      conversation. Messages to /root follow its wake policy.\", ), \
      \"wait_agent\" => Some( \"Wait for a message or a failure \
      notification. The wait also ends on new user input or timeout. \
      Reports which event ended the wait. Workers send their results \
      with send_message.\", ), _ => catalog, } };" };
    { source = "core/src/tools/spec_plan.rs"; line = 2191;
      end_line = 2192;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let standalone_web_search_enabled = !suppress_native && \
      standalone_web_search_enabled(turn_context, model_info);" };
    { source = "core/src/tools/spec_plan.rs"; line = 2193;
      end_line = 2193;
      initializer_kind = "operator";
      head_leaf = "!=";
      pattern_kind = "ident";
      text = "let web_search_mode_on = \
      turn_context.config.web_search_mode.value() != \
      WebSearchMode::Disabled;" };
    { source = "core/src/tools/spec_plan.rs"; line = 2198;
      end_line = 2198;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_standalone_web_search = tool_name == \
      ToolName::namespaced(\"web\", \"run\");" };
    { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 131;
      end_line = 148;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let inputs = || ToolPlanInputs { dynamic_tools: vec![ \
      dynamic_tool(Some(\"client\"), \"eager\", false), \
      dynamic_tool(Some(\"client\"), \"deferred\", true), \
      dynamic_tool( None, \"client_echo\", false, ), ], tool_runtimes: \
      vec![mcp_runtime( \"sample\", \"mcp__sample\", \"lookup\", \
      ToolExposure::Direct, )], ..ToolPlanInputs::default() };" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 605;
      end_line = 617;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let build = |session: &super::Session, tools: \
      &[DynamicToolSpec]| { super::build_tool_router( session, \
      &step.turn, &step.settings.model_info, &step.environments, \
      &step.mcp, false, &step.turn.extension_data, None, tools, ) };" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1607;
      end_line = 1615;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let searchable_mcp = || ToolPlanInputs { tool_runtimes: \
      vec![mcp_runtime( \"searchable\", \"mcp__searchable\", \
      \"lookup\", ToolExposure::Deferred, )], \
      ..ToolPlanInputs::default() };" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1746;
      end_line = 1747;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let nested_search_enabled = experiment_enabled && \
      supports_search_tool && tool_mode != ToolMode::Direct;" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1934;
      end_line = 1934;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let has_tool_search = deferred_server_tools || \
      deferred_resource_tools;" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1935;
      end_line = 1935;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let has_nested_tool_search = has_tool_search && \
      !exclude_functions;" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2472;
      end_line = 2482;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let runtime = |name, description: Option<&str>| { let mut tool = \
      mcp_tool(\"shared\", \"shared\", name); \
      tool.namespace_description = description.map(str::to_string); \
      RegisteredTool { runtime: \
      Arc::new(McpHandler::new(tool).expect(\"MCP tool spec should \
      build\")), exposure: ToolExposure::Direct, native_review: \
      Default::default(), is_trusted: false, model_spec: None, } };" };
    { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 316;
      end_line = 333;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let dispatch = |call_id, arguments| { let mut invocation = \
      test_invocation( Arc::clone(&session), Arc::clone(&turn), \
      call_id, WAIT_TOOL_NAME, ToolCallSource::Direct, arguments, ); \
      invocation.tool_name = \
      invocation.tool_name.with_default_namespace(); assert!( \
      super::tool_dispatch_invocation(&invocation) .expect(\"wait \
      calls should produce a trace invocation\") .tool_namespace \
      .is_none() ); registry.dispatch_any_with_state(invocation, None) \
      };" };
    { source = "core/src/tools/tool_namespaces_info.rs"; line = 63;
      end_line = 64;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_tool_search = tool_name.name == TOOL_SEARCH_TOOL_NAME && \
      matches!(runtime.spec(), ToolSpec::ToolSearch { .. });" };
    { source = "core/src/tools/tool_namespaces_info.rs"; line = 80;
      end_line = 82;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let deferred = exposure.is_deferred() && \
      native_tool_search_visible && \
      (runtime.immutable_spec().is_some() || \
      runtime.search_info().is_some());" };
    { source = "core/src/unified_exec/async_watcher.rs"; line = 82;
      end_line = 82;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = Instant::now() + TRAILING_OUTPUT_GRACE;" };
    { source = "core/src/unified_exec/async_watcher.rs"; line = 246;
      end_line = 258;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "mut-ident";
      text = "let mut next_chunk = || { let space = \
      MAX_BYTES.saturating_sub(pending.len()); let (prefix, rest) = \
      bytes.split_at_checked(space).unwrap_or((bytes, &[])); let mut \
      chunk = \
      Vec::with_capacity(pending.len().saturating_add(prefix.len())); \
      chunk.append(pending); chunk.extend_from_slice(prefix); bytes = \
      rest; let complete = utf8_boundary(&chunk); \
      pending.extend(chunk.drain(complete..)); chunk };" };
    { source = "core/src/unified_exec/mod_tests.rs"; line = 137;
      end_line = 137;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let process_started_alive = !process.has_exited() && \
      process.exit_code().is_none();" };
    { source = "core/src/unified_exec/mod_tests.rs"; line = 171;
      end_line = 171;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = started_at + \
      Duration::from_millis(yield_time_ms);" };
    { source = "core/src/unified_exec/mod_tests.rs"; line = 782;
      end_line = 782;
      initializer_kind = "operator";
      head_leaf = "-";
      pattern_kind = "ident";
      text = "let last_used = Instant::now() - Duration::from_secs(1);" };
    { source = "core/src/unified_exec/process.rs"; line = 521;
      end_line = 530;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let received = tokio::select! { received = events.recv() => \
      Some(received), guard = &mut drain, if output_drain_policy == \
      OutputDrainPolicy::WaitForOutputClosure && !final_drain => { \
      drop(guard); final_drain = true; None } };" };
    { source = "core/src/unified_exec/process.rs"; line = 548;
      end_line = 554;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let missing_sandbox_denial = matches!( event.as_ref(), \
      Some(ExecProcessEvent::Exited { sandbox_denied: None, .. }) );" };
    { source = "core/src/unified_exec/process.rs"; line = 687;
      end_line = 690;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "tuple";
      text = "let (stream, chunk) = tokio::select! { chunk = stdout.recv(), if \
      stdout_open => (ExecOutputStream::Stdout, chunk), chunk = \
      stderr.recv(), if stderr_open => (ExecOutputStream::Stderr, \
      chunk), };" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 421;
      end_line = 430;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let denied = tokio::select! { _ = network_cancelled.cancelled() \
      => true, _ = process_exited.cancelled() => { if \
      process.upgrade().is_none() { return; } \
      wait_for_late_network_denial(&network_cancelled).await } };" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 580;
      end_line = 590;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "mut-ident";
      text = "let mut stop_if_cancelled = || { if resumable && !stopped && \
      (self.startup_publications.is_closed() || \
      (context.cancellation_token.is_cancelled() && \
      !process.exit_reported())) { stopped = true; \
      process.abandon_start(); } stopped };" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 591;
      end_line = 594;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "mut-ident";
      text = "let mut stop_on_cancel = async || { \
      context.cancellation_token.cancelled().await; \
      stop_if_cancelled() };" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 675;
      end_line = 679;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "tuple";
      text = "let (pending_begin, _interaction_guard) = tokio::select! { \
      biased; true = stop_on_cancel(), if resumable => (Some(begin), \
      None), interaction = &mut begin => (None, interaction), };" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 682;
      end_line = 684;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let process_stored = (!process.has_exited() && \
      process.exit_code().is_none()) || \
      (process.output_handles().drain_policy == \
      OutputDrainPolicy::WaitForOutputClosure && \
      !process.output_handles().output_closed.is_cancelled());" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 1030;
      end_line = 1034;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let unreviewable_input_error = || { \
      UnifiedExecError::StdinApproval(ToolError::Rejected( \"terminal \
      input and permission details are too large to review safely; use \
      a smaller input or start a new terminal with fewer \
      grants\".to_string(), )) };" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 1052;
      end_line = 1053;
      initializer_kind = "operator";
      head_leaf = ">";
      pattern_kind = "ident";
      text = "let oversized = \
      reviewed.len().saturating_add(approval_reason.len()) > \
      MAX_STDIN_APPROVAL_BYTES;" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 1125;
      end_line = 1126;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let remote_exited = process.has_exited() && output.drain_policy \
      == OutputDrainPolicy::WaitForOutputClosure;" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 1156;
      end_line = 1156;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = start + Duration::from_millis(yield_time_ms);" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 1227;
      end_line = 1227;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let should_emit_interaction = has_input || \
      response.process_id.is_some();" };
    { source = "core/src/unified_exec/process_manager_tests.rs"; line = 268;
      end_line = 276;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let params_for_request = |request: &ExecRequest| { \
      exec_server_params_for_request( 123, request, None, \
      proxy_settings_mode, true, ) };" };
    { source = "core/src/unified_exec/process_manager_tests.rs"; line = 361;
      end_line = 361;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let above_max_yield_time_ms = \
      crate::unified_exec::MAX_YIELD_TIME_MS + 1;" };
    { source = "core/src/unified_exec/process_manager_tests.rs"; line = 719;
      end_line = 731;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let request = |input| WriteStdinRequest { terminal: &terminal, \
      input, yield_time_ms: MIN_YIELD_TIME_MS, max_output_tokens: \
      None, truncation_policy: context .step_context .turn \
      .model_info() .truncation_policy .into(), interaction_event: \
      None, };" };
    { source = "core/src/unified_exec/process_manager_tests.rs"; line = 930;
      end_line = 930;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_exited = process_id == 1;" };
    { source = "core/src/unified_exec/stdin_approval.rs"; line = 244;
      end_line = 273;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let additional_permissions_preapproved = matches!( \
      context.step_context.turn.approval_policy(), \
      AskForApproval::Granular(policy) if !policy.sandbox_approval ) \
      && sandbox_permissions == \
      SandboxPermissions::WithAdditionalPermissions && permissions \
      .additional_permissions .as_ref() .zip( context .step_context \
      .turn .granted_permissions(&self.environment_id), ) \
      .is_some_and(|(retained, current_grants)| { retained.file_system \
      == current_grants.file_system && (retained .network .as_ref() \
      .and_then(|network| network.enabled) != Some(true) || \
      current_grants .network .as_ref() .and_then(|network| \
      network.enabled) == Some(true)) });" };
  ]
