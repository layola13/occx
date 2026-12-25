(* Completeness deepening round 41 (2026-12-25, tools
   line): body-level let-match bindings
   [let <pattern> = match <scrutinee> { <arms> };]
   (532 occurrences over 16 of the 18 owning crates;
   see codex_body_let_match_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   core share: 153 occurrences
   (test-file 11; core/src/tools 142, core/src/unified_exec 11) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   (pattern form: [ident]/[ident-mut]/[ident-typed]/
   [tuple]/[struct]), context (what immediately
   precedes the binding), terminator (what follows
   the match block: [semicolon]/[method-chain]/
   [try-semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap:
   none (OCaml [let .. = match ..] is spelled
   [let .. = match .. with] and its exhaustiveness
   checking differs in surface); registered only, no
   replacement. *)

open Codex_body_let_match_semantics

let bodied_occurrences = 153

let all_occurrences : let_match list = [

  { source = "core/src/tools/approvals.rs"; line = 204; end_line = 292;
    kind = "ident-mut"; context = "block-head"; terminator = "semicolon";
    text = "let mut payload = match self { Self::ExecCommand { \
      hook_command, justification, cwd, sandbox_permissions, .. } \
      => { let mut payload = PermissionRequestPayload::bash( \
      hook_command.clone(), justification.clone(), cwd.clone(), ); \
      if sandbox_permissions.requires_escalated_permissions() { \
      payload.tool_input[\"sandbox_permissions\"] = \
      serde_json::json!(sandbox_permissions); } payload } \
      Self::WriteStdin { id, approval_id, environment_id, \
      process_id, original_command: _, input, cwd, tty, \
      sandbox_permissions, additional_permissions, \
      additional_permissions_preapproved: _, } => \
      PermissionRequestPayload { tool_name: \
      HookToolName::new(\"write_stdin\"), tool_cwd: \
      Some(cwd.clone()), tool_input: serde_json::json!({ \
      \"session_id\": process_id, \"chars\": input, \
      \"parent_call_id\": id, \"approval_id\": approval_id, \
      \"environment_id\": environment_id, \"cwd\": cwd, \"tty\": \
      tty, \"sandbox_permissions\": sandbox_permissions, \
      \"additional_permissions\": additional_permissions, }), }, \
      Self::ApplyPatch { patch, .. } => PermissionRequestPayload { \
      tool_name: HookToolName::apply_patch(), tool_cwd: None, \
      tool_input: serde_json::json!({ \"command\": patch }), }, \
      Self::McpToolCall { hook_tool_name, arguments, .. } => \
      PermissionRequestPayload { tool_name: hook_tool_name.clone(), \
      tool_cwd: None, tool_input: arguments .clone() \
      .unwrap_or_else(|| \
      serde_json::Value::Object(serde_json::Map::new())), }, \
      Self::NetworkAccess { hook_command, target, cwd, trigger, .. \
      } => PermissionRequestPayload::bash( hook_command.clone(), \
      Some(format!(\"network-access {target}\")), \
      trigger.as_ref().map_or_else( || PathUri::from_abs_path(cwd), \
      |trigger| trigger.cwd.clone(), ), ), Self::RequestPermissions \
      { reason, permissions, .. } => PermissionRequestPayload { \
      tool_name: HookToolName::new(\"request_permissions\"), \
      tool_cwd: None, tool_input: serde_json::json!({ \"reason\": \
      reason, \"permissions\": permissions, }), }, };" };
  { source = "core/src/tools/approvals.rs"; line = 526; end_line = 532;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let rejection = match source { ApprovalResolutionSource::Hook \
      => \"rejected by configuration\", \
      ApprovalResolutionSource::Guardian => { \"automatic approval \
      review denied the action\" } ApprovalResolutionSource::User \
      => \"rejected by user\", };" };
  { source = "core/src/tools/approvals.rs"; line = 618; end_line = 622;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let permission_request_run_id = match action { \
      ApprovalAction::NetworkAccess { hook_run_id, .. } => \
      hook_run_id.clone(), _ if ctx.retry_reason.is_some() => \
      format!(\"{}:retry\", ctx.call_id), _ => ctx.call_id.clone(), \
      };" };
  { source = "core/src/tools/approvals.rs"; line = 628; end_line = 651;
    kind = "ident-mut"; context = "after-semicolon"; terminator = "semicolon";
    text = "let mut resolution = match run_permission_request_hooks( \
      self, &ctx.review_context, &permission_request_run_id, \
      action.permission_request_payload(), \
      action.hook_environment_id(), ) .await { \
      Some(PermissionRequestDecision::Allow) if !needs_verdict => \
      ApprovalResolution { decision: ReviewDecision::Approved, \
      source: ApprovalResolutionSource::Hook, cancellation_reason: \
      None, }, Some(PermissionRequestDecision::Deny { message }) => \
      ApprovalResolution { decision: \
      ReviewDecision::denied(message), source: \
      ApprovalResolutionSource::Hook, cancellation_reason: None, }, \
      Some(PermissionRequestDecision::Allow) | None => { \
      self.request_reviewer_approval(action, ctx, user_prompt) \
      .await } };" };
  { source = "core/src/tools/approvals.rs"; line = 747; end_line = 751;
    kind = "ident"; context = "after-semicolon"; terminator = "method-chain";
    text = "let review_id = match &action { ApprovalAction::ExecCommand { \
      .. } => ctx.new_command_approval_id(), _ => None, } \
      .unwrap_or_else(new_guardian_review_id);" };
  { source = "core/src/tools/approvals.rs"; line = 821; end_line = 1021;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let decision = match action { ApprovalAction::ExecCommand { \
      environment_id, command, cwd, additional_permissions, \
      justification, proposed_execpolicy_amendment, .. } => { let \
      reason = ctx .retry_reason .clone() .or_else(|| \
      ctx.approval_reason.clone()) .or_else(|| \
      justification.clone()); let human_once = \
      ctx.requires_human_approval(); let environment = ctx \
      .review_context .environments() .turn_environments() \
      .find(|environment| environment.selection.environment_id == \
      *environment_id); let request = || async { \
      self.request_command_approval( ctx.review_context.turn(), if \
      human_once { ExecApprovalKind::HumanCommand } else { \
      ExecApprovalKind::Command }, \
      ctx.review_context.model_context(), ctx.call_id.clone(), \
      Some(&ctx.call_id), ctx.new_command_approval_id(), \
      Some(environment_id.clone()), command.clone(), cwd.clone(), \
      reason, if human_once { None } else { \
      ctx.network_approval_context .clone() .map(|context| \
      (context, NetworkApprovalTurn::AnyActive)) }, if human_once { \
      None } else { proposed_execpolicy_amendment.clone() }, \
      additional_permissions.clone(), human_once.then(|| { vec![ \
      ReviewDecision::Approved, ReviewDecision::denied(\"rejected \
      by user\"), ReviewDecision::Abort, ] }), environment \
      .filter(|_| !human_once && \
      ctx.network_approval_context.is_none()), command_approval, ) \
      .await }; if human_once || \
      ctx.network_approval_context.is_some() { request().await } \
      else { let tool_name = \"unified_exec\"; let \
      policy_fingerprint = environment .and_then(|environment| \
      environment.config().exec_policy.as_ref()) \
      .map(codex_execpolicy::RequirementsExecPolicy::fingerprint); \
      let cache_keys = action .cache_keys() .into_iter() .map(|key| \
      (key, &policy_fingerprint)) .collect(); \
      with_cached_approval(&self.services, tool_name, cache_keys, \
      request).await } } ApprovalAction::WriteStdin { id, \
      approval_id, environment_id, process_id, input, cwd, \
      additional_permissions, .. } => { \
      self.request_command_approval( ctx.review_context.turn(), \
      ExecApprovalKind::WriteStdin, \
      ctx.review_context.model_context(), id.clone(), \
      Some(&ctx.call_id), Some(approval_id.clone()), \
      Some(environment_id.clone()), vec![ \
      \"write_stdin\".to_string(), \"--session-id\".to_string(), \
      process_id.to_string(), input.clone(), ], cwd.clone(), \
      ctx.approval_reason.clone(), None, None, \
      additional_permissions.clone(), \
      Some(vec![ReviewDecision::Approved, ReviewDecision::Abort]), \
      None, command_approval, ) .await } ApprovalAction::ApplyPatch \
      { changes, environment_id, cwd, permissions_preapproved, .. } \
      => { let reason = ctx .retry_reason .clone() .or_else(|| \
      ctx.approval_reason.clone()); let needs_prompt = \
      reason.is_some(); let ask = || async { let directory = \
      RegisteredPath::new(environment_id.clone(), cwd.clone()); let \
      reason = if changes .keys() .all(|path| \
      directory.resolve_uri(path).is_some()) { reason } else { let \
      action = reason.as_deref().unwrap_or(\"Apply proposed file \
      edits\"); Some(format!(\"{action} on {environment_id:?} in \
      {cwd}\")) }; self.request_patch_approval( \
      ctx.review_context.turn(), ctx.call_id.clone(), \
      changes.as_ref().clone(), Some(directory), reason, None, ) \
      .await }; if needs_prompt { ask().await } else if \
      *permissions_preapproved { ReviewDecision::Approved } else { \
      with_cached_approval(&self.services, \"apply_patch\", \
      action.cache_keys(), ask) .await } } \
      ApprovalAction::McpToolCall { .. } => { return \
      request_mcp_tool_user_approval( self, \
      ctx.review_context.turn(), &ctx.call_id, action, false, ) \
      .await; } ApprovalAction::NetworkAccess { environment_id, \
      command, cwd, trigger, .. } => { \
      self.request_command_approval( ctx.review_context.turn(), \
      ExecApprovalKind::Command, \
      ctx.review_context.model_context(), ctx.call_id.clone(), \
      trigger.as_ref().map(|trigger| trigger.call_id.as_str()), \
      None, Some(environment_id.clone()), command.clone(), \
      cwd.clone().into(), ctx.approval_reason.clone(), \
      ctx.network_approval_context .clone() .map(|context| \
      (context, NetworkApprovalTurn::Originating)), None, None, \
      None, None, command_approval, ) .await } \
      ApprovalAction::RequestPermissions { .. } => { \
      unreachable!(\"permission requests are routed directly to \
      Guardian\") } };" };
  { source = "core/src/tools/approvals.rs"; line = 1027; end_line = 1031;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let source = match resolution.source { \
      ApprovalResolutionSource::Hook => ToolDecisionSource::Config, \
      ApprovalResolutionSource::Guardian => \
      ToolDecisionSource::AutomatedReviewer, \
      ApprovalResolutionSource::User => ToolDecisionSource::User, \
      };" };
  { source = "core/src/tools/call_trace.rs"; line = 40; end_line = 46;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (turn_id, source, cell_id, runtime_tool_call_id) = match \
      receipt { Receipt::ModelTurn(turn_id) => (Some(turn_id), \
      Source::Direct, None, None), Receipt::CodeModeBroker { \
      cell_id, runtime_tool_call_id, } => (None, Source::CodeMode, \
      cell_id, runtime_tool_call_id), };" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 345; end_line = 348;
    kind = "ident-mut"; context = "block-head"; terminator = "semicolon";
    text = "let mut dispatch_gates = match dispatch_gates.lock() { \
      Ok(dispatch_gates) => dispatch_gates, Err(poisoned) => \
      poisoned.into_inner(), };" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 364; end_line = 367;
    kind = "ident-mut"; context = "block-head"; terminator = "semicolon";
    text = "let mut dispatch_gates = match dispatch_gates.lock() { \
      Ok(dispatch_gates) => dispatch_gates, Err(poisoned) => \
      poisoned.into_inner(), };" };
  { source = "core/src/tools/code_mode/execute_handler.rs"; line = 274; end_line = 289;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match payload { ToolPayload::Custom { input } if \
      is_exec_tool_name(&tool_name) => self .execute( session, \
      step_context, call_id.into(), originating_call, input, &mut \
      telemetry, ) .await .map(boxed_tool_output), _ => \
      Err(FunctionCallError::RespondToModel(format!( \
      \"{PUBLIC_TOOL_NAME} expects raw JavaScript source text\" \
      ))), };" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 126; end_line = 129;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let behavior = match tool_mode { ToolMode::Direct => \
      \"Falling back to direct tools\", ToolMode::CodeMode | \
      ToolMode::CodeModeOnly => \"Code mode will fail closed\", };" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 297; end_line = 305;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (content_items, error_text) = match response { \
      RuntimeResponse::Yielded { content_items, .. } | \
      RuntimeResponse::Terminated { content_items, .. } => \
      (content_items, None), RuntimeResponse::Result { \
      content_items, error_text, .. } => (content_items, \
      error_text), };" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 397; end_line = 410;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let payload = match payload { Ok(payload) => payload, \
      Err(error) => { call_trace::result_ready( thread_id, \
      &turn_id, &tool_name, &call_id, call_trace::Source::CodeMode, \
      dispatch_started.elapsed(), ); return \
      Err(FunctionCallError::RespondToModel(error)); } };" };
  { source = "core/src/tools/code_mode/telemetry.rs"; line = 148; end_line = 152;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = match outcome { DispatchInterruption::Cancelled \
      => \"cancelled\", DispatchInterruption::CellClosed => \
      \"cell_closed\", DispatchInterruption::Abandoned => \
      \"abandoned\", };" };
  { source = "core/src/tools/code_mode/wait_handler.rs"; line = 114; end_line = 228;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match payload { ToolPayload::Function { \
      arguments } if tool_name.is_default_namespace() && \
      tool_name.name.as_str() == WAIT_TOOL_NAME => { let args: \
      ExecWaitArgs = \
      parse_arguments(&arguments).inspect_err(|_error| { \
      telemetry.finish( false); })?; let exec = ExecContext { \
      session, turn }; let started_at = std::time::Instant::now(); \
      telemetry.cell_id = Some(args.cell_id.clone()); let cell_id = \
      codex_code_mode::CellId::new(args.cell_id); let code_mode = \
      &exec.session.services.code_mode_service; let yielded = \
      code_mode.dispatch_broker.yielded_cell(&cell_id); let \
      wait_response = if args.terminate { code_mode \
      .terminate(codex_code_mode::TerminateRequest { cell_id: \
      cell_id.clone(), max_output_tokens: args.max_tokens, }) \
      .await } else { code_mode .wait( codex_code_mode::WaitRequest \
      { cell_id: cell_id.clone(), yield_time_ms: \
      args.yield_time_ms, max_output_tokens: args.max_tokens, }, \
      step_context.preempt.clone(), ) .await } .map_err(|error| { \
      telemetry.finish( false); \
      FunctionCallError::RespondToModel(error) })?; if let \
      codex_code_mode::WaitOutcome::LiveCell(response) = \
      &wait_response { let runtime_cell_id = match response { \
      RuntimeResponse::Yielded { cell_id, .. } | \
      RuntimeResponse::Terminated { cell_id, .. } | \
      RuntimeResponse::Result { cell_id, .. } => cell_id, }; let \
      cell_trace = exec .session .services .rollout_thread_trace \
      .code_cell_trace_context( exec.turn.sub_id.as_str(), \
      runtime_cell_id.as_str(), ); \
      cell_trace.record_wait_target(&call_id); \
      tracing::Span::current().record(\"cell.id\", \
      trace_id(runtime_cell_id.as_str())); telemetry.cell_id = \
      Some(runtime_cell_id.to_string()); exec.session .services \
      .executed_tool_calls .register_cell(runtime_cell_id, \
      &call_id); if !matches!(response, RuntimeResponse::Yielded { \
      .. }) { telemetry.record_cell_timing( runtime_cell_id, \
      CodeModeCellTiming::WaitFinished { result_buffered_for: \
      wait_response .result_buffered_for() .unwrap_or_default(), }, \
      ); cell_trace.record_ended(response); \
      code_mode.finish_cell_dispatch(runtime_cell_id); exec.session \
      .services .analytics_events_client \
      .track_code_mode_tool_call( \
      codex_analytics::CodeModeToolCallFact::CellClosed { \
      thread_id: exec.session.thread_id.to_string(), turn_id: \
      exec.turn.sub_id.clone(), cell_id: \
      runtime_cell_id.to_string(), }, ); } } else { \
      telemetry.record_cell_timing(&cell_id, \
      CodeModeCellTiming::CellUnavailable); } if let Some(cell) = \
      yielded && !matches!( &wait_response, \
      codex_code_mode::WaitOutcome::LiveCell(RuntimeResponse::Yielded \
      { .. }) ) { cell.collected .store(true, \
      std::sync::atomic::Ordering::Relaxed); } if let \
      Some(code_mode_host_duration) = \
      wait_response.code_mode_host_duration() { \
      telemetry.record_code_mode_host_duration(code_mode_host_duration); \
      } \
      exec.session.services.elicitations.wait_until_clear().await; \
      let wall_time = wait_response .code_mode_host_duration() \
      .unwrap_or_else(|| started_at.elapsed()); \
      Ok(boxed_tool_output(handle_runtime_response( \
      &step_context.settings.model_info, wait_response.into(), \
      args.max_tokens, code_mode.output_truncation(), wall_time, \
      exec.turn.config.code_mode.experimental_show_cell_overhead, \
      ))) } _ => Err(FunctionCallError::RespondToModel(format!( \
      \"{WAIT_TOOL_NAME} expects JSON arguments\" ))), };" };
  { source = "core/src/tools/code_mode/wait_handler.rs"; line = 155; end_line = 159;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let runtime_cell_id = match response { \
      RuntimeResponse::Yielded { cell_id, .. } | \
      RuntimeResponse::Terminated { cell_id, .. } | \
      RuntimeResponse::Result { cell_id, .. } => cell_id, };" };
  { source = "core/src/tools/context.rs"; line = 694; end_line = 699;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let body = match body.as_slice() { \
      [FunctionCallOutputContentItem::InputText { text }] => { \
      FunctionCallOutputBody::Text(text.clone()) } _ => \
      FunctionCallOutputBody::ContentItems(body), };" };
  { source = "core/src/tools/events.rs"; line = 386; end_line = 458;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (event, result) = match out { Ok(output) => { let content \
      = self.format_exec_output_for_model(&output, ctx); let \
      exit_code = output.exit_code; let event = \
      ToolEventStage::Success { output, applied_patch_delta, }; let \
      result = if exit_code == 0 { Ok(content) } else { \
      Err(FunctionCallError::RespondToModel(content)) }; (event, \
      result) } Err(ToolError::Codex(err)) => match err.details() { \
      CodexErrorDetails::Sandbox(SandboxErr::Timeout { output }) => \
      { let output = output.as_ref().clone(); let response = \
      self.format_exec_output_for_model(&output, ctx); let event = \
      ToolEventStage::Failure(ToolEventFailure::Output(output)); \
      let result = \
      Err(FunctionCallError::RespondToModel(response)); (event, \
      result) } CodexErrorDetails::Sandbox(SandboxErr::Denied { \
      output, .. }) => { let output = output.as_ref().clone(); let \
      response = self.format_exec_output_for_model(&output, ctx); \
      let event = match (self, applied_patch_delta) { \
      (Self::ApplyPatch { .. }, Some(delta)) => \
      ToolEventStage::Success { output, applied_patch_delta: \
      Some(delta), }, _ => \
      ToolEventStage::Failure(ToolEventFailure::Output(output)), }; \
      let result = \
      Err(FunctionCallError::RespondToModel(response)); (event, \
      result) } _ => { let message = format!(\"execution error: \
      {err:?}\"); let event = \
      ToolEventStage::Failure(ToolEventFailure::Message(message.clone())); \
      let result = Err(FunctionCallError::RespondToModel(message)); \
      (event, result) } }, Err(ToolError::Rejected(msg)) => { let \
      normalized = if msg == \"rejected by user\" { match self { \
      Self::UnifiedExec { .. } => \"exec command rejected by \
      user\".to_string(), Self::ApplyPatch { .. } => \"patch \
      rejected by user\".to_string(), } } else { msg }; let \
      normalized = truncate_rejection_message(&normalized); let \
      event = ToolEventStage::Failure(ToolEventFailure::Rejected { \
      message: normalized.clone(), applied_patch_delta, }); let \
      result = Err(FunctionCallError::RespondToModel(normalized)); \
      (event, result) } };" };
  { source = "core/src/tools/events.rs"; line = 415; end_line = 421;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let event = match (self, applied_patch_delta) { \
      (Self::ApplyPatch { .. }, Some(delta)) => \
      ToolEventStage::Success { output, applied_patch_delta: \
      Some(delta), }, _ => \
      ToolEventStage::Failure(ToolEventFailure::Output(output)), };" };
  { source = "core/src/tools/events.rs"; line = 616; end_line = 626;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let tracker_changed = match tracker_update { \
      TurnDiffTrackerUpdate::Track(delta) => { \
      guard.track_delta(cwd.environment_id.as_str(), delta); true } \
      TurnDiffTrackerUpdate::Invalidate => { guard.invalidate(); \
      true } TurnDiffTrackerUpdate::None => false, };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 1093; end_line = 1099;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let original_bytes = match &call.payload { \
      ToolPayload::Function { arguments } => arguments.len(), \
      ToolPayload::Custom { input } => \
      serialized_json_bytes(input).unwrap_or(usize::MAX), \
      ToolPayload::ToolSearch { arguments } => { \
      serialized_json_bytes(arguments).unwrap_or(usize::MAX) } };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 1101; end_line = 1109;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = match &call.payload { ToolPayload::Function { \
      arguments } => { \
      serde_json::from_str(arguments).unwrap_or_else(|_| \
      JsonValue::String(arguments.clone())) } ToolPayload::Custom { \
      input } => JsonValue::String(input.clone()), \
      ToolPayload::ToolSearch { arguments } => { \
      serde_json::to_value(arguments).unwrap_or_default() } };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 257; end_line = 268;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let matches_input = match input_indices.get(call_id) { None \
      => previously_retained, Some(input_index) => \
      input_index.is_some_and(|input_index| { input_index < index \
      && code_mode_input_matches_output( &items[input_index], item, \
      origin, cell_id, ) }), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1333; end_line = 1345;
    kind = "ident-mut"; context = "after-semicolon"; terminator = "semicolon";
    text = "let mut prompt = match scenario { \"missing_exec\" => \
      vec![exec_output(\"exec\")], \"changed_exec\" => \
      vec![exec_input(\"exec\"), exec_output(\"exec\")], \
      \"wrong_wait_cell\" => { recorder.register_cell(&cell, \
      \"first-wait\"); vec![ wait_input(\"first-wait\", \
      &CellId::new(\"other-runtime\".to_string())), \
      output(\"first-wait\"), ] } _ => vec![exec_input(\"exec\"), \
      output(\"exec\")], };" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 176; end_line = 189;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let change = match hunk { Hunk::AddFile { contents, .. } => \
      FileChange::Add { content: contents.clone(), }, \
      Hunk::DeleteFile { .. } => FileChange::Delete { content: \
      String::new(), }, Hunk::UpdateFile { chunks, move_path, .. } \
      => FileChange::Update { unified_diff: \
      format_update_chunks_for_progress(chunks), move_path: \
      move_path.clone(), }, };" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 517; end_line = 532;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (mut args, workdir) = match \
      codex_apply_patch::maybe_parse_apply_patch(command, cwd) { \
      codex_apply_patch::MaybeApplyPatch::Body { args, workdir } => \
      (args, workdir), \
      codex_apply_patch::MaybeApplyPatch::ImplicitInvocation => { \
      return Err(patch_verification_error( \
      codex_apply_patch::ApplyPatchError::ImplicitInvocation, )); } \
      codex_apply_patch::MaybeApplyPatch::PatchParseError(error) => \
      { return Err(patch_verification_error(error)); } \
      codex_apply_patch::MaybeApplyPatch::ShellParseError(error) => \
      { tracing::trace!(\"Failed to parse apply_patch input, \
      {error:?}\"); return Ok(None); } \
      codex_apply_patch::MaybeApplyPatch::NotApplyPatch => return \
      Ok(None), };" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 741; end_line = 744;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (result, delta) = match result { Ok(output) => \
      (Ok(output.exec_output), Some(output.delta)), Err(error) => \
      (Err(error), Some(runtime.committed_delta().clone())), };" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 254; end_line = 264;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let action = match \
      codex_apply_patch::maybe_parse_apply_patch_verified( &argv, \
      &cwd, LOCAL_FS.as_ref(), None, ) .await { \
      MaybeApplyPatchVerified::Body(action) => action, other => \
      panic!(\"expected patch body, got: {other:?}\"), };" };
  { source = "core/src/tools/handlers/config.rs"; line = 161; end_line = 164;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let title = match destination { SettingsDestination::User(_) \
      => \"Apply and save as defaults\", \
      SettingsDestination::Thread(_) => \"Apply and save for this \
      chat\", };" };
  { source = "core/src/tools/handlers/config.rs"; line = 207; end_line = 229;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (description, properties) = match self { Self::List => ( \
      \"Read current settings, supported reasoning levels and which \
      fields can change. A null subagent limit means subagents are \
      disabled or the limit is unavailable.\", BTreeMap::new(), ), \
      Self::Update => ( \"Propose settings for the user to approve. \
      On hosted sessions, request a subagent limit increase \
      separately. The user can decline, apply for this session, or \
      save where offered. Yield the cell to keep working. Check the \
      result for the scope and any save failure.\", \
      BTreeMap::from([ ( EFFORT.into(), JsonSchema::string(Some( \
      \"A supported reasoning level, starting with the next model \
      request.\".into(), )), ), ( LIMIT.into(), \
      JsonSchema::integer(Some( \"Positive limit on concurrent \
      subagents, excluding you. Shared with your workers.\".into(), \
      )), ), ]), ), };" };
  { source = "core/src/tools/handlers/config.rs"; line = 261; end_line = 264;
    kind = "ident-typed"; context = "after-semicolon"; terminator = "semicolon";
    text = "let proposal: Option<ProposedSettings> = match self { \
      Self::List => None, Self::Update => \
      Some(parse_arguments(arguments)?), };" };
  { source = "core/src/tools/handlers/config.rs"; line = 323; end_line = 336;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let destination = match session .services \
      .thread_extension_data .get::<Arc<dyn \
      ThreadSettingsPersistence>>() { Some(store) => \
      (!turn.config.ephemeral) .then(|| \
      SettingsDestination::Thread(Arc::clone(store.as_ref()))), \
      None => turn .config .config_layer_stack \
      .get_user_config_file() .cloned() \
      .map(SettingsDestination::User), };" };
  { source = "core/src/tools/handlers/config.rs"; line = 339; end_line = 350;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let minimum_limit = match (local, target.subagent_limit) { \
      (None, Some(current)) if destination.is_some() && proposal \
      .max_concurrent_subagents .is_some_and(|next| next.get() == \
      current) => { current } (None, Some(current)) => \
      current.saturating_add(1), _ => 1, };" };
  { source = "core/src/tools/handlers/config.rs"; line = 367; end_line = 378;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let defaults = match (scope.as_ref().and_then(Value::as_str), \
      destination) { (Some(\"now\"), _) => None, (Some(value), \
      Some(destination)) if value == destination.scope() => { \
      Some(destination) } _ => { return \
      Ok(boxed_tool_output(JsonToolOutput::new(json!({ \"updated\": \
      null, \"reason\": \"No change was approved. Do not ask again \
      unless requested.\", })))); } };" };
  { source = "core/src/tools/handlers/dynamic.rs"; line = 68; end_line = 79;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let spec = match namespace { Some(namespace) => \
      ToolSpec::Namespace(ResponsesApiNamespace { name: \
      namespace.name.clone(), description: if \
      namespace.description.trim().is_empty() { \
      default_namespace_description(&namespace.name) } else { \
      namespace.description.clone() }, tools: \
      vec![ResponsesApiNamespaceTool::Function(output_tool)], }), \
      None => ToolSpec::Function(output_tool), };" };
  { source = "core/src/tools/handlers/dynamic.rs"; line = 139; end_line = 146;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = match payload { ToolPayload::Function { \
      arguments } => arguments, _ => { return \
      Err(FunctionCallError::RespondToModel( \"dynamic tool handler \
      received unsupported payload\".to_string(), )); } };" };
  { source = "core/src/tools/handlers/dynamic.rs"; line = 354; end_line = 391;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (output, item) = match response { Some(response) => { let \
      success = response.success(); let (output, content_items) = \
      DynamicToolOutput::from_response(response); let item = \
      DynamicToolCallItem { id: call_id, namespace, tool, \
      arguments, status: if success { \
      DynamicToolCallStatus::Completed } else { \
      DynamicToolCallStatus::Failed }, content_items: \
      Some(content_items), success: Some(success), error: None, \
      duration: Some(started_at.elapsed()), }; (Some(output), item) \
      } None => ( None, DynamicToolCallItem { id: call_id, \
      namespace, tool, arguments, status: \
      DynamicToolCallStatus::Failed, content_items: \
      Some(Vec::new()), success: Some(false), error: Some( \
      \"dynamic tool call was cancelled before receiving a \
      response\".to_string(), ), duration: \
      Some(started_at.elapsed()), }, ), };" };
  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 15; end_line = 19;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let item = match receiver.recv().await.expect(\"event channel \
      open\").msg { EventMsg::ItemStarted(event) => event.item, \
      EventMsg::ItemCompleted(event) => event.item, _ => continue, \
      };" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 64; end_line = 72;
    kind = "ident-typed"; context = "after-semicolon"; terminator = "semicolon";
    text = "let selected: Vec<_> = match &invocation.environments { \
      ToolEnvironments::Arguments(environments) => { \
      environments.iter().map(|(_, env)| env.as_ref()).collect() } \
      ToolEnvironments::All if \
      self.0.uses_only_default_environment() => { \
      default.into_iter().collect() } _ => \
      step.environments.turn_environments().collect(), };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 293; end_line = 300;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let payload = match payload { ToolPayload::Function { \
      arguments } => arguments, _ => { return \
      Err(FunctionCallError::RespondToModel( \"mcp handler received \
      unsupported payload\".to_string(), )); } };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 383; end_line = 389;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (result, tool_input) = match result { \
      Ok(CompletedMcpToolCall { result, tool_input }) => (result, \
      tool_input), Err(FunctionCallError::RespondToModel(message)) \
      => { return Ok(boxed_tool_output(AbortedToolOutput { message \
      })); } Err(error) => return Err(error), };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 430; end_line = 433;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let cache = match format { \
      codex_code_mode::ToolCatalogFormat::Legacy => \
      &self.code_mode_tool_definitions, \
      codex_code_mode::ToolCatalogFormat::Structured => \
      &self.signature_tool_definitions, };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 478; end_line = 484;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let cell_id = match &invocation.source { \
      ToolCallSource::CodeMode { cell_id, .. } => \
      Some(cell_id.as_str()), ToolCallSource::Direct if \
      evidence_mode == NodeReplReviewEvidenceMode::Multimodal => { \
      None } ToolCallSource::Direct | \
      ToolCallSource::DirectPlaintextMessage => return, };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 501; end_line = 537;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (content, structured_content) = match result.mcp_result() \
      { Some(output) => { let structured_content = output \
      .structured_content .as_ref() .filter(|value| \
      !value.is_null()); if direct && structured_content.is_some() \
      && output \
      .as_function_call_output_payload(mcp_output_mode(features)) \
      .content_items() .is_none() { return; } ( \
      Cow::Borrowed(output.content.as_slice()), \
      structured_content.map(Cow::Borrowed), ) } None if !direct => \
      { let Value::Object(mut output) = \
      result.code_mode_result(&invocation.payload).into_json() else \
      { return; }; let Some(Value::Array(content)) = \
      output.remove(\"content\") else { return; }; ( \
      Cow::Owned(content), \
      output.remove(\"structuredContent\").map(Cow::Owned), ) } \
      None => return, };" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 82; end_line = 93;
    kind = "ident"; context = "after-semicolon"; terminator = "method-chain";
    text = "let registration = match environment_id { \
      Some(environment_id) => catalog \
      .server(&McpServerKey::in_environment(environment_id, \
      server)) .or_else(|| catalog.server_by_name(server)) \
      .filter(|registration| registration.config().environment_id \
      == environment_id), None => catalog.server_by_name(server), } \
      .ok_or_else(|| { FunctionCallError::RespondToModel(format!( \
      \"unknown MCP server '{server}' for the selected \
      environment\" )) })?;" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 112; end_line = 121;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (server, environment_id) = match operation { \
      ResourceOperation::List => { let args = \
      ListResourceArgs::parse(arguments)?; (args.server, \
      args.environment_id) } ResourceOperation::Read => { let args \
      = ReadResourceArgs::parse(arguments)?; (Some(args.server), \
      args.environment_id) } };" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 437; end_line = 447;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let event_result = match &result { Ok(output) => { let \
      content = \
      function_call_output_content_items_to_text(&output.bounded.body) \
      .unwrap_or_default(); Ok(call_tool_result_from_content( \
      &content, output.bounded.success, )) } Err(error) => \
      Err(error.to_string()), };" };
  { source = "core/src/tools/handlers/mod.rs"; line = 410; end_line = 421;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let unchanged = match (effective.file_system, \
      granted.file_system) { (Some(effective), Some(granted)) => { \
      effective.glob_scan_max_depth == granted.glob_scan_max_depth \
      && effective.entries.len() == granted.entries.len() && \
      effective .entries .iter() .all(|entry| \
      granted.entries.contains(entry)) } (None, None) => true, \
      (Some(_), None) | (None, Some(_)) => false, };" };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 91; end_line = 94;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let previous_status = match \
      local_agent_control.owned_live_thread(agent_id).await { \
      Ok(thread) => thread.agent_status().await, Err(_) => \
      AgentStatus::NotFound, };" };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 98; end_line = 117;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (status, receiver_agent) = match &result { Ok(snapshot) \
      => { if snapshot.metadata().agent_id.is_some() && agent_id != \
      ThreadId::from(session.session_id()) { \
      turn.session_telemetry.record_multi_agent_stop_accepted( \
      session.session_id(), agent_id, &call_id, \
      SubagentStopAction::Close, snapshot.status(), ); } ( \
      snapshot.status().cloned().unwrap_or(AgentStatus::NotFound), \
      snapshot.metadata().clone(), ) } Err(_) => (previous_status, \
      receiver_agent), };" };
  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 106; end_line = 118;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (status, receiver_agent, error) = match result { \
      Ok((agent, _)) => (agent.status, agent.metadata, None), \
      Err(err) => { let status = match local_agent_control \
      .owned_live_thread(receiver_thread_id) .await { Ok(thread) => \
      thread.agent_status().await, Err(_) => AgentStatus::NotFound, \
      }; (status, receiver_agent, Some(err)) } };" };
  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 109; end_line = 115;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let status = match local_agent_control \
      .owned_live_thread(receiver_thread_id) .await { Ok(thread) => \
      thread.agent_status().await, Err(_) => AgentStatus::NotFound, \
      };" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 171; end_line = 181;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (new_thread_id, status) = match &result { \
      Ok((spawned_agent, _)) => { \
      turn.session_telemetry.record_multi_agent_spawned( \
      session.session_id(), &turn.sub_id, spawned_agent.thread_id, \
      ); (Some(spawned_agent.thread_id), \
      spawned_agent.status.clone()) } Err(_) => (None, \
      AgentStatus::NotFound), };" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 101; end_line = 108;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout_ms = match timeout_ms { ms if ms <= 0 => { return \
      Err(FunctionCallError::RespondToModel( \"timeout_ms must be \
      greater than zero\".to_owned(), )); } ms => \
      ms.clamp(MIN_WAIT_TIMEOUT_MS, MAX_WAIT_TIMEOUT_MS), };" };
  { source = "core/src/tools/handlers/multi_agents_common.rs"; line = 119; end_line = 125;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let reason = match err.details() { \
      CodexErrorDetails::AgentLimitReached { .. } => \
      \"limit_reached\", CodexErrorDetails::InvalidRequest(_) => \
      \"invalid_request\", CodexErrorDetails::ThreadNotFound(_) => \
      \"thread_not_found\", \
      CodexErrorDetails::UnsupportedOperation(_) => \
      \"unsupported_operation\", _ => \"internal\", };" };
  { source = "core/src/tools/handlers/multi_agents_common.rs"; line = 126; end_line = 129;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let fork_mode = match fork_mode { None => \"none\", \
      Some(SpawnAgentForkMode::FullHistory) => \"all\", };" };
  { source = "core/src/tools/handlers/multi_agents_common.rs"; line = 130; end_line = 135;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let multi_agent_version = match multi_agent_version { \
      MultiAgentVersion::Disabled => \"disabled\", \
      MultiAgentVersion::V1 => \"v1\", MultiAgentVersion::V2 => \
      \"v2\", MultiAgentVersion::V3 => \"v3\", };" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 889; end_line = 895;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let effort = match effort .char_indices() \
      .nth(MAX_REASONING_EFFORT_CHARS_IN_SPAWN_AGENT_DESCRIPTION) { \
      Some((index, _)) => &effort[..index], None => effort, };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 222; end_line = 228;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let content = match output.body { \
      FunctionCallOutputBody::Text(text) => text, \
      FunctionCallOutputBody::ContentItems(items) => { \
      codex_protocol::models::function_call_output_content_items_to_text(&items) \
      .unwrap_or_default() } };" };
  { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; line = 39; end_line = 42;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let tool = match self { Self::Interrupt => \
      CollabAgentTool::InterruptAgent, Self::Stop => \
      CollabAgentTool::CloseAgent, };" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 52; end_line = 63;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (status, receiver_thread_ids, agents_states) = match \
      &result { Ok((_, thread_id, agent_status, _)) => ( \
      collab_tool_call_status(agent_status, Some(*thread_id)), \
      vec![*thread_id], [(*thread_id, \
      agent_status.clone())].into_iter().collect(), ), Err(_) => ( \
      CollabAgentToolCallStatus::Failed, Vec::new(), \
      Default::default(), ), };" };
  { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; line = 56; end_line = 64;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout_ms = match requested_timeout_ms { Some(ms) if ms \
      > max_timeout_ms => { return \
      Err(FunctionCallError::RespondToModel(format!( \"timeout_ms \
      must be at most {max_timeout_ms}\" ))); } Some(ms) => \
      ms.max(min_timeout_ms), None => default_timeout_ms, };" };
  { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; line = 156; end_line = 160;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let message = match outcome { WaitOutcome::MailboxActivity => \
      \"Wait completed.\", WaitOutcome::Steered => \"Wait \
      interrupted by new input.\", WaitOutcome::TimedOut => \"Wait \
      timed out.\", };" };
  { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; line = 161; end_line = 166;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let message = match requested_timeout_ms { \
      Some(requested_timeout_ms) if requested_timeout_ms < \
      timeout_ms => format!( \"{message}\\n\\nRequested timeout of \
      {requested_timeout_ms}ms was clamped to the minimum of \
      {timeout_ms}ms.\" ), Some(_) | None => message.to_string(), \
      };" };
  { source = "core/src/tools/handlers/plan.rs"; line = 77; end_line = 84;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = match payload { ToolPayload::Function { \
      arguments } => arguments, _ => { return \
      Err(FunctionCallError::RespondToModel( \"update_plan handler \
      received unsupported payload\".to_string(), )); } };" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 121; end_line = 128;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = match payload { ToolPayload::Function { \
      arguments } => arguments, _ => { return \
      Err(FunctionCallError::RespondToModel( \"request_permissions \
      handler received unsupported payload\".to_string(), )); } };" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 104; end_line = 111;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = match payload { ToolPayload::Function { \
      arguments } => arguments, _ => { return \
      Err(FunctionCallError::Fatal(format!( \
      \"{REQUEST_PLUGIN_INSTALL_TOOL_NAME} handler received \
      unsupported payload\" ))); } };" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 119; end_line = 134;
    kind = "tuple"; context = "after-close-brace"; terminator = "semicolon";
    text = "let (requested_tool_id, requested_tool_type, suggest_reason) \
      = match self.presentation { ToolSuggestPresentation::ListTool \
      => { let args: RequestPluginInstallArgs = \
      parse_arguments(&arguments)?; if args.action_type != \
      DiscoverableToolAction::Install { return \
      Err(FunctionCallError::RespondToModel( \"plugin install \
      requests currently support only action_type=\\\"install\\\"\" \
      .to_string(), )); } (args.tool_id, Some(args.tool_type), \
      args.suggest_reason) } \
      ToolSuggestPresentation::RecommendationContext => { let args: \
      RecommendedPluginInstallArgs = parse_arguments(&arguments)?; \
      (args.plugin_id, None, args.suggest_reason) } };" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 169; end_line = 180;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (argument_name, source) = match self.presentation { \
      ToolSuggestPresentation::ListTool => ( \"tool_id\", format!( \
      \"the discoverable tools returned by \
      {LIST_AVAILABLE_PLUGINS_TO_INSTALL_TOOL_NAME}\" ), ), \
      ToolSuggestPresentation::RecommendationContext => ( \
      \"plugin_id\", \"the entries in the <recommended_plugins> \
      list\".to_string(), ), };" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 185; end_line = 190;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let install_auth = match &tool { \
      DiscoverableTool::Plugin(plugin) if \
      plugin.remote_plugin_id.is_some() => { \
      session.services.auth_manager.auth().await } \
      DiscoverableTool::Plugin(_) | DiscoverableTool::Connector(_) \
      => None, };" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 223; end_line = 228;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let source = match self.presentation { \
      ToolSuggestPresentation::ListTool => \
      PluginInstallRequestSource::LegacyDiscovery, \
      ToolSuggestPresentation::RecommendationContext => { \
      PluginInstallRequestSource::EndpointRecommendation } };" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 289; end_line = 292;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let telemetry_tool_type = match tool_type { \
      DiscoverableToolType::Connector => \"connector\", \
      DiscoverableToolType::Plugin => \"plugin\", };" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 293; end_line = 299;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let response_action = match response.as_ref().map(|response| \
      &response.action) { Some(ElicitationAction::Accept) => \
      \"accept\", Some(ElicitationAction::Decline) => \"decline\", \
      Some(ElicitationAction::Cancel) => \"cancel\", Some(_) => \
      \"unknown\", None => \"unavailable\", };" };
  { source = "core/src/tools/handlers/request_plugin_install_spec.rs"; line = 13; end_line = 71;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (properties, required, description) = match presentation \
      { ToolSuggestPresentation::ListTool => ( BTreeMap::from([ ( \
      \"tool_type\".to_string(), JsonSchema::string(Some( \"Type of \
      discoverable tool to suggest. Use \\\"connector\\\" or \
      \\\"plugin\\\".\" .to_string(), )), ), ( \
      \"action_type\".to_string(), JsonSchema::string(Some( \
      \"Suggested action for the tool. Use \
      \\\"install\\\".\".to_string(), )), ), ( \
      \"tool_id\".to_string(), JsonSchema::string(Some(\"Connector \
      or plugin id to suggest.\".to_string())), ), ( \
      \"suggest_reason\".to_string(), JsonSchema::string(Some( \
      \"Concise one-line user-facing reason why this plugin or \
      connector can help with the current request.\" .to_string(), \
      )), ), ]), vec![ \"tool_type\".to_string(), \
      \"action_type\".to_string(), \"tool_id\".to_string(), \
      \"suggest_reason\".to_string(), ], format!( \"# Request \
      plugin/connector install\\n\\nUse this tool only after \
      `{LIST_AVAILABLE_PLUGINS_TO_INSTALL_TOOL_NAME}` returns a \
      plugin or connector that exactly matches the user's explicit \
      request.\\n\\nDo not use it for adjacent capabilities, broad \
      recommendations, or tools that merely seem useful. Pass the \
      returned `tool_type` through directly, and pass the returned \
      `id` as `tool_id`.\\n\\nIMPORTANT: DO NOT call this tool in \
      parallel with other tools.\" ), ), \
      ToolSuggestPresentation::RecommendationContext => ( \
      BTreeMap::from([ ( \"plugin_id\".to_string(), \
      JsonSchema::string(Some( \"The parenthesized plugin ID from \
      the `<recommended_plugins>` list.\" .to_string(), )), ), ( \
      \"suggest_reason\".to_string(), JsonSchema::string(Some( \
      \"Concise one-line user-facing reason why this plugin can \
      help with the current request.\" .to_string(), )), ), ]), \
      vec![\"plugin_id\".to_string(), \
      \"suggest_reason\".to_string()], \"# Suggest a recommended \
      plugin installation\\n\\nUse this tool only when all of the \
      following are true:\\n- The user explicitly asks to use a \
      specific plugin that is not already available in the current \
      context or active `tools` list.\\n- Tool search has already \
      been exhausted and did not find or make the requested tool \
      callable.\\n- The plugin is listed in \
      `<recommended_plugins>`.\\n\\nDo not use it for adjacent \
      capabilities, broad recommendations, or plugins that merely \
      seem useful. Briefly explain why the plugin can help with the \
      current request in `suggest_reason`.\\n\\nIMPORTANT: DO NOT \
      call this tool in parallel with other tools.\".to_string(), \
      ), };" };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 38; end_line = 49;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = match presentation { \
      ToolSuggestPresentation::ListTool => json!({ \"tool_type\": \
      \"connector\", \"action_type\": \"install\", \"tool_id\": \
      \"connector_calendar\", \"suggest_reason\": \"Read the \
      calendar for this request\" }), \
      ToolSuggestPresentation::RecommendationContext => json!({ \
      \"plugin_id\": \"google-calendar@openai-curated-remote\", \
      \"suggest_reason\": \"Read the calendar for this request\" \
      }), };" };
  { source = "core/src/tools/handlers/request_user_input.rs"; line = 54; end_line = 61;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = match payload { ToolPayload::Function { \
      arguments } => arguments, _ => { return \
      Err(FunctionCallError::RespondToModel(format!( \
      \"{REQUEST_USER_INPUT_TOOL_NAME} handler received unsupported \
      payload\" ))); } };" };
  { source = "core/src/tools/handlers/shell_spec.rs"; line = 20; end_line = 27;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let description = match self { Self::Direct => { \"Output \
      token budget. Defaults to 10000 tokens; larger requests may \
      be capped by policy.\" } Self::CodeMode => { \"Output token \
      budget. If omitted, return all captured output up to policy \
      limits.\" } };" };
  { source = "core/src/tools/handlers/test_sync.rs"; line = 93; end_line = 100;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = match payload { ToolPayload::Function { \
      arguments } => arguments, _ => { return \
      Err(FunctionCallError::RespondToModel( \"test_sync_tool \
      handler received unsupported payload\".to_string(), )); } };" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 238; end_line = 246;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let args = match payload { ToolPayload::ToolSearch { \
      arguments } => arguments, ToolPayload::Function { arguments } \
      if nested => super::parse_arguments(&arguments)?, _ => { \
      return Err(FunctionCallError::Fatal(format!( \
      \"{TOOL_SEARCH_TOOL_NAME} handler received unsupported \
      payload\" ))); } };" };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 34; end_line = 91;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let source_section = match source_listing { \
      ToolSearchSourceListing::Include => { let mut \
      source_descriptions = BTreeMap::new(); for source in \
      searchable_sources { source_descriptions \
      .entry(source.name.clone()) .and_modify(|existing: &mut \
      Option<String>| { if existing.is_none() { *existing = \
      source.description.clone(); } }) \
      .or_insert(source.description.clone()); } let \
      source_descriptions = if source_descriptions.is_empty() { \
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
      }; format!( \"\\n\\nYou have access to tools from the \
      following sources:\\n{source_descriptions}\\n\" ) } \
      ToolSearchSourceListing::Omit => \"\\n\\n\".to_string(), };" };
  { source = "core/src/tools/handlers/unified_exec.rs"; line = 163; end_line = 171;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let use_login_shell = match args.login { Some(true) if \
      !allow_login_shell => { return Err( \"login shell is disabled \
      by config; omit `login` or set it to false.\".to_string(), ); \
      } Some(use_login_shell) => use_login_shell, None => \
      allow_login_shell, };" };
  { source = "core/src/tools/handlers/unified_exec.rs"; line = 173; end_line = 178;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let shell = match args.shell.as_deref() { Some(requested) if \
      detect_shell_type(requested) != \
      Some(session_shell.shell_type) => { \
      get_shell_by_model_provided_path(&PathBuf::from(requested)) } \
      _ => Arc::unwrap_or_clone(session_shell), };" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 147; end_line = 150;
    kind = "ident-mut"; context = "after-semicolon"; terminator = "semicolon";
    text = "let mut spec = match self.lifetime { \
      ExecCommandLifetime::Interactive => spec, \
      ExecCommandLifetime::OneShot => \
      one_shot_exec_command_spec(spec), };" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 198; end_line = 205;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = match payload { ToolPayload::Function { \
      arguments } => arguments, _ => { return \
      Err(FunctionCallError::RespondToModel( \"exec_command handler \
      received unsupported payload\".to_string(), )); } };" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 246; end_line = 251;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let intercepted_patch = match intercepted_patch { \
      Err(FunctionCallError::Blocked(_)) if \
      context.cancellation_token.is_cancelled() => { return \
      Ok(aborted()); } result => result?, };" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 301; end_line = 307;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match request.prepared.completion_timeout { \
      Some(timeout) => { \
      UnifiedExecProcessManager::exec_command_to_completion(request, \
      &context, timeout) .await } None => \
      manager.exec_command(request, &context).await, };" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 76; end_line = 80;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let command_platform = match \
      environment.executor_platform_os.as_deref() { Some(\"linux\" \
      | \"macos\") => DangerousCommandPlatform::Posix, \
      Some(\"windows\") | Some(_) => \
      DangerousCommandPlatform::Windows, None => \
      DangerousCommandPlatform::host(), };" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 193; end_line = 203;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let native_cwd = match cwd.to_abs_path() { Ok(cwd) if \
      cwd_uses_native_convention => Some(cwd), _ if \
      !requires_host_native_cwd => None, Err(err) => return \
      Err(FunctionCallError::RespondToModel(err.to_string())), \
      Ok(_) => { return \
      Err(FunctionCallError::RespondToModel(format!( \"path URI \
      `{cwd}` does not use the host's native {} path convention\", \
      PathConvention::native() ))); } };" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 204; end_line = 214;
    kind = "ident-typed"; context = "after-semicolon"; terminator = "semicolon";
    text = "let args: ExecCommandArgs = match native_cwd.as_ref() { \
      Some(native_cwd) => { \
      parse_arguments_with_base_path(arguments, native_cwd)? } None \
      => { parse_arguments(arguments)? } };" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 275; end_line = 283;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let completion_timeout = match lifetime { \
      ExecCommandLifetime::Interactive => None, \
      ExecCommandLifetime::OneShot => { args.tty = false; \
      Some(Duration::from_millis( \
      args.timeout_ms.unwrap_or(DEFAULT_EXEC_COMMAND_TIMEOUT_MS), \
      )) } };" };
  { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; line = 119; end_line = 132;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let message = match result { Ok(response) => return \
      Ok(boxed_tool_output(response)), \
      Err(UnifiedExecError::Cancelled) => { let secs = \
      started.elapsed().as_secs_f32().max(0.1); return \
      Ok(boxed_tool_output(AbortedToolOutput::user(secs))); } \
      Err(UnifiedExecError::StdinApproval(ToolError::Rejected(reason))) \
      => { format!(\"write_stdin rejected: {reason}\") } \
      Err(UnifiedExecError::StdinApproval(ToolError::Codex(err))) \
      => { format!(\"write_stdin approval failed: {err}\") } \
      Err(err) => format!(\"write_stdin failed: {err}\"), };" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 124; end_line = 131;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = match payload { ToolPayload::Function { \
      arguments } => arguments, _ => { return \
      Err(FunctionCallError::RespondToModel( \"view_image handler \
      received unsupported payload\".to_string(), )); } };" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 135; end_line = 144;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let detail = match detail.as_deref() { None => None, \
      Some(\"high\") => Some(ViewImageDetail::High), \
      Some(\"original\") => Some(ViewImageDetail::Original), \
      Some(detail) => { return \
      Err(FunctionCallError::RespondToModel(format!( \
      \"view_image.detail only supports `high` or `original`; omit \
      `detail` for default high resized behavior, got `{detail}`\" \
      ))); } };" };
  { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 125; end_line = 132;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = match payload { ToolPayload::Function { \
      arguments } => arguments, _ => { return \
      Err(FunctionCallError::Fatal(format!( \
      \"{WAIT_FOR_ENVIRONMENT_TOOL_NAME} handler received \
      unsupported payload\" ))); } };" };
  { source = "core/src/tools/hosted_spec.rs"; line = 15; end_line = 20;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (external_web_access, indexed_web_access) = match \
      options.web_search_mode { Some(WebSearchMode::Cached) => \
      (false, None), Some(WebSearchMode::Indexed) => (true, \
      Some(true)), Some(WebSearchMode::Live) => (true, None), \
      Some(WebSearchMode::Disabled) | None => return None, };" };
  { source = "core/src/tools/hosted_spec.rs"; line = 22; end_line = 30;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let search_content_types = match options.web_search_tool_type \
      { WebSearchToolType::Text => None, \
      WebSearchToolType::TextAndImage => Some( \
      WEB_SEARCH_TEXT_AND_IMAGE_CONTENT_TYPES .into_iter() \
      .map(str::to_string) .collect(), ), };" };
  { source = "core/src/tools/network_approval.rs"; line = 612; end_line = 618;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let owner_call = match \
      self.resolve_active_call_attribution().await { \
      ActiveNetworkApprovalAttribution::Single(call) => { \
      (call.environment_id == environment_id).then_some(call) } \
      ActiveNetworkApprovalAttribution::None | \
      ActiveNetworkApprovalAttribution::Ambiguous => None, };" };
  { source = "core/src/tools/network_approval.rs"; line = 774; end_line = 779;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let protocol = match request.protocol { NetworkProtocol::Http \
      => NetworkApprovalProtocol::Http, \
      NetworkProtocol::HttpsConnect => \
      NetworkApprovalProtocol::Https, NetworkProtocol::Socks5Tcp => \
      NetworkApprovalProtocol::Socks5Tcp, \
      NetworkProtocol::Socks5Udp => \
      NetworkApprovalProtocol::Socks5Udp, };" };
  { source = "core/src/tools/network_approval.rs"; line = 970; end_line = 1014;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let approval_decision = match approval_result.result { \
      Ok(decision) => decision, Err(ToolError::Rejected(rejection)) \
      => { if let Some(owner_call) = owner_call.as_ref() { \
      self.record_call_outcome(&owner_call.registration_id, \
      rejection); } turn_context.session_telemetry.tool_decision( \
      &telemetry_tool_name, &telemetry_call_id, \
      &ReviewDecision::denied(\"network approval was rejected\"), \
      None, ); \
      pending_owner.complete(PendingApprovalDecision::Deny); return \
      NetworkDecision::deny(REASON_NOT_ALLOWED); } \
      Err(ToolError::Codex(err)) => { let telemetry_decision = if \
      matches!( err.details(), \
      codex_protocol::error::CodexErrorDetails::TurnAborted ) { \
      ReviewDecision::Abort } else { \
      ReviewDecision::denied(\"network approval failed\") }; if let \
      Some(owner_call) = owner_call.as_ref() { let rejection = if \
      matches!( err.details(), \
      codex_protocol::error::CodexErrorDetails::TurnAborted ) { \
      \"rejected by user\".to_string() } else { format!(\"Error \
      while requesting approval: {err}\") }; \
      self.record_call_outcome(&owner_call.registration_id, \
      rejection); } turn_context.session_telemetry.tool_decision( \
      &telemetry_tool_name, &telemetry_call_id, \
      &telemetry_decision, None, ); \
      pending_owner.complete(PendingApprovalDecision::Deny); return \
      NetworkDecision::deny(REASON_NOT_ALLOWED); } };" };
  { source = "core/src/tools/network_approval.rs"; line = 1043; end_line = 1155;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (resolved, telemetry_decision) = match approval_decision \
      { ReviewDecision::Approved | \
      ReviewDecision::ApprovedExecpolicyAmendment { .. } | \
      ReviewDecision::ApprovedForSession => { if \
      self.session_denied_hosts.lock().await.contains(&key) { if \
      let Some(owner_call) = owner_call.as_ref() { \
      self.record_call_outcome( &owner_call.registration_id, \
      policy_denial_message, ); } ( PendingApprovalDecision::Deny, \
      ReviewDecision::denied(\"network approval was not applied\"), \
      ) } else if approval_decision == \
      ReviewDecision::ApprovedForSession { \
      self.session_approved_hosts.lock().await.insert(key); \
      (PendingApprovalDecision::AllowForSession, approval_decision) \
      } else { (PendingApprovalDecision::AllowOnce, \
      approval_decision) } } ReviewDecision::NetworkPolicyAmendment \
      { network_policy_amendment, } => { let action = \
      network_policy_amendment.action; let applied_decision = match \
      action { NetworkPolicyRuleAction::Allow => \
      PendingApprovalDecision::AllowForSession, \
      NetworkPolicyRuleAction::Deny => \
      PendingApprovalDecision::Deny, }; let saved = session \
      .persist_network_policy_amendment( &network_policy_amendment, \
      &network_approval_context, || \
      pending_owner.set_decision_on_drop(applied_decision), ) \
      .await; let resolved = pending_owner.decision_on_drop; let \
      telemetry_decision = match saved { Ok(()) => { session \
      .record_network_policy_amendment_message( \
      &turn_context.sub_id, &network_policy_amendment, ) .await; \
      ReviewDecision::NetworkPolicyAmendment { \
      network_policy_amendment, } } Err(err) => { let message = \
      format!(\"Failed to apply network policy amendment: {err}\"); \
      warn!(\"{message}\"); session .send_event_raw(Event { id: \
      turn_context.sub_id.clone(), msg: \
      EventMsg::Warning(WarningEvent { message }), }) .await; if \
      resolved == PendingApprovalDecision::AllowForSession { \
      ReviewDecision::ApprovedForSession } else { \
      ReviewDecision::denied(\"network approval was not applied\") \
      } } }; match action { NetworkPolicyRuleAction::Allow if \
      resolved == PendingApprovalDecision::AllowForSession => { \
      self.session_denied_hosts.lock().await.remove(&key); \
      self.session_approved_hosts.lock().await.insert(key); } \
      NetworkPolicyRuleAction::Allow => { if let Some(owner_call) = \
      owner_call.as_ref() { self.record_call_outcome( \
      &owner_call.registration_id, policy_denial_message, ); } } \
      NetworkPolicyRuleAction::Deny => { if let Some(owner_call) = \
      owner_call.as_ref() { self.record_call_outcome( \
      &owner_call.registration_id, \"rejected by \
      user\".to_string(), ); } \
      self.session_approved_hosts.lock().await.remove(&key); \
      self.session_denied_hosts.lock().await.insert(key); } } \
      (resolved, telemetry_decision) } \
      ReviewDecision::ApprovedMcpPolicyAmendment | \
      ReviewDecision::Denied { .. } | ReviewDecision::TimedOut | \
      ReviewDecision::Abort => { error!(\"centralized network \
      approval returned an invalid decision\"); if let \
      Some(owner_call) = owner_call.as_ref() { \
      self.record_call_outcome( &owner_call.registration_id, \
      \"Error while requesting approval\".to_string(), ); } ( \
      PendingApprovalDecision::Deny, \
      ReviewDecision::denied(\"network approval was not applied\"), \
      ) } };" };
  { source = "core/src/tools/network_approval.rs"; line = 1069; end_line = 1072;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let applied_decision = match action { \
      NetworkPolicyRuleAction::Allow => \
      PendingApprovalDecision::AllowForSession, \
      NetworkPolicyRuleAction::Deny => \
      PendingApprovalDecision::Deny, };" };
  { source = "core/src/tools/network_approval.rs"; line = 1083; end_line = 1110;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let telemetry_decision = match saved { Ok(()) => { session \
      .record_network_policy_amendment_message( \
      &turn_context.sub_id, &network_policy_amendment, ) .await; \
      ReviewDecision::NetworkPolicyAmendment { \
      network_policy_amendment, } } Err(err) => { let message = \
      format!(\"Failed to apply network policy amendment: {err}\"); \
      warn!(\"{message}\"); session .send_event_raw(Event { id: \
      turn_context.sub_id.clone(), msg: \
      EventMsg::Warning(WarningEvent { message }), }) .await; if \
      resolved == PendingApprovalDecision::AllowForSession { \
      ReviewDecision::ApprovedForSession } else { \
      ReviewDecision::denied(\"network approval was not applied\") \
      } } };" };
  { source = "core/src/tools/network_approval.rs"; line = 1209; end_line = 1220;
    kind = "struct"; context = "block-head"; terminator = "semicolon";
    text = "let NetworkApprovalSpec { network, trigger, tool_name, \
      command, environment_id, permission_profile, network_policy, \
      } = match spec { Some(spec) => spec, None => return Ok(None), \
      };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 123; end_line = 213;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_decision = match timing { \
      ExecutionCancellationTiming::TurnFinished => { \
      finish_turn.cancel(); assert_eq!( \
      timeout(Duration::from_secs(5), decision) .await \
      .expect(\"turn completion should release the waiting \
      process\"), NetworkDecision::deny(\"not_allowed\"), ); \
      assert!(!*session.subscribe_elicitation_pause_state().borrow()); \
      return; } ExecutionCancellationTiming::PendingReview => { \
      service.record_call_outcome(\"execution-1\", \"original \
      execution denial\".to_string()); \
      NetworkDecision::deny(\"not_allowed\") } \
      ExecutionCancellationTiming::AcceptedReview => { let started \
      = Instant::now(); let timing = turn .turn_timing_state \
      .direct_tool_timings .start_turn_direct_call( \
      \"execution-2\", &turn.sub_id, ToolBatchTiming::default(), \
      started, Some(CriticalPath::default()), ); let (registration, \
      _) = register_call_with_default_shell_trigger(service, \
      \"execution-2\").await; _queued_registration = \
      Some(registration); let mut waiter = \
      Box::pin(service.handle_inline_policy_request( \
      Arc::clone(&session), NetworkPolicyRequest { execution_id: \
      Some(\"execution-2\".to_string()), ..request.clone() }, )); \
      let queue = Arc::downgrade( &service .pending_host_approvals \
      .lock() .unwrap() .manual_prompts[&key], ); let \
      initial_owners = queue.strong_count(); timeout( \
      Duration::from_secs(5), poll_fn(|cx| { \
      assert!(waiter.as_mut().poll(cx).is_pending()); if \
      queue.strong_count() > initial_owners { Poll::Ready(()) } \
      else { Poll::Pending } }), ) .await .expect(\"second \
      execution joins the prompt queue\"); let wakes = \
      Arc::new(WakeCount::default()); { let waker = \
      Waker::from(Arc::clone(&wakes)); let mut cx = \
      Context::from_waker(&waker); assert!( \
      std::pin::pin!(tokio::task::unconstrained(waiter.as_mut())) \
      .poll(&mut cx) .is_pending() ); } let commit_permit = \
      service.session_policy_commit.acquire().await.unwrap(); \
      session .notify_approval( &approval.effective_approval_id(), \
      ReviewDecision::ApprovedForSession, ) .await; \
      assert!(poll!(decision.as_mut()).is_pending()); \
      assert!(*session.subscribe_elicitation_pause_state().borrow()); \
      service.record_call_outcome(\"execution-1\", \"original \
      execution denial\".to_string()); \
      assert!(poll!(decision.as_mut()).is_pending()); \
      assert_eq!(wakes.0.load(Ordering::Relaxed), 0); queued = \
      Some((waiter, timing, started, wakes)); drop(commit_permit); \
      NetworkDecision::Allow } };" };
  { source = "core/src/tools/orchestrator.rs"; line = 67; end_line = 76;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let network_approval = match begin_network_approval( \
      &tool_ctx.session, &tool_ctx.step_context.turn, \
      &tool_ctx.step_context.environments, \
      attempt.enforce_managed_network, network_approval_spec, ) { \
      Ok(network_approval) => network_approval, Err(err) => return \
      (Err(err), None), };" };
  { source = "core/src/tools/orchestrator.rs"; line = 186; end_line = 209;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let initial_approval_source = match &requirement { \
      ExecApprovalRequirement::Skip { .. } if !strict_auto_review \
      => { otel.tool_decision( &tool_ctx.tool_name, otel_ci, \
      &ReviewDecision::Approved, Some(ToolDecisionSource::Config), \
      ); None } ExecApprovalRequirement::Forbidden { reason } => { \
      return Err(ToolError::Rejected(reason.clone())); } \
      ExecApprovalRequirement::Skip { .. } | \
      ExecApprovalRequirement::NeedsApproval { .. } | \
      ExecApprovalRequirement::NeedsHumanApproval { .. } => { let \
      action = tool .approval_action(req, &tool_ctx.call_id) \
      .map_err(|err| { ToolError::Rejected(format!(\"could not \
      prepare approval action: {err}\")) })?; \
      request_approval(tool, action, approval_context()).await? } \
      };" };
  { source = "core/src/tools/parallel.rs"; line = 167; end_line = 178;
    kind = "ident-mut"; context = "after-semicolon"; terminator = "semicolon";
    text = "let mut response = match result { Ok(result) => { if let \
      Some((call, _)) = recorded_call.as_mut() { \
      call.set_tool_result_metadata(result.result.tool_result_metadata()); \
      } result.into_response(file_backed_tool_audio) } \
      Err(FunctionCallError::Fatal(message)) => return \
      Err(CodexErr::Fatal(message)), Err(other) => { \
      ResponseItemEnvelope::new(Self::failure_response(error_call, \
      other).into()) } };" };
  { source = "core/src/tools/parallel.rs"; line = 289; end_line = 294;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let trace_source = match &source { ToolCallSource::Direct | \
      ToolCallSource::DirectPlaintextMessage => { \
      call_trace::Source::Direct } ToolCallSource::CodeMode { .. } \
      => call_trace::Source::CodeMode, };" };
  { source = "core/src/tools/parallel.rs"; line = 473; end_line = 489;
    kind = "ident-mut"; context = "after-close-brace"; terminator = "semicolon";
    text = "let mut result = match result { Ok(output) => Ok(output), \
      Err(ToolDispatchError::Call(error)) => Err(error), \
      Err(ToolDispatchError::Aborted(stop)) => { if \
      call_state.terminal_outcome.set(ToolCallOutcome::Aborted).is_ok() \
      { notify_tool_aborted( &abort_session, &abort_turn, \
      &call.call_id, &call.tool_name, abort_source, ) .await; } \
      Ok(Self::stopped_response(&call, stop)) } };" };
  { source = "core/src/tools/parallel.rs"; line = 547; end_line = 552;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let output = match stop { ToolAbort::BeforeDispatch => \
      AbortedToolOutput { message: \"aborted before \
      dispatch\".to_string(), }, ToolAbort::User(secs) => \
      AbortedToolOutput::by_user(&call.tool_name, secs), };" };
  { source = "core/src/tools/registry.rs"; line = 740; end_line = 746;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let description = match spec { ToolSpec::Namespace(namespace) \
      => namespace.description.as_str(), ToolSpec::Function(_) | \
      ToolSpec::Freeform(_) | ToolSpec::ToolSearch { .. } | \
      ToolSpec::WebSearch { .. } => \"\", };" };
  { source = "core/src/tools/registry.rs"; line = 865; end_line = 886;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let registered_tool = match self.registered_tool(&tool_name) \
      { Some(tool) => tool, None => { let message = \
      unsupported_tool_call_message(&invocation.payload, \
      &tool_name); let log_payload = \
      tool_log_payload(&invocation.payload, &invocation.source); \
      let mut tool_result_tags = Vec::with_capacity(2); \
      sandbox_tags.append_metric_tags(&mut tool_result_tags); \
      otel.tool_result_with_tags( &tool_name, &call_id_owned, \
      log_payload.as_ref(), Duration::ZERO, false, &message, \
      &tool_result_tags, &[], ); let err = \
      FunctionCallError::RespondToModel(message); \
      dispatch_trace.record_failed(&err); return Err(err); } };" };
  { source = "core/src/tools/registry.rs"; line = 947; end_line = 950;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let environments = match tool.live_environment_resolver() { \
      Some(resolve) => resolve(&invocation).await, None => \
      tool.environments_for_input(&invocation), };" };
  { source = "core/src/tools/registry.rs"; line = 1038; end_line = 1044;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let reason = match start_denial { Ok(reason) => reason, \
      Err(error) => { let err = \
      FunctionCallError::Fatal(error.to_string()); return \
      Err(fail_before_execution(dispatch_trace, &invocation, \
      err).await); } };" };
  { source = "core/src/tools/registry.rs"; line = 1077; end_line = 1081;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let category = match categories.next() { Some(first) if \
      categories.all(|category| category == first) => first, \
      Some(_) => \"mixed\", None => \"unknown\", };" };
  { source = "core/src/tools/registry.rs"; line = 1104; end_line = 1107;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let success = match &result { Ok(result) => \
      result.result.success_for_logging(), Err(_) => false, };" };
  { source = "core/src/tools/registry.rs"; line = 1117; end_line = 1127;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let lifecycle_outcome = match &result { Ok(result) if \
      result.result.was_aborted() => ToolCallOutcome::Aborted, \
      Ok(_) => ToolCallOutcome::Completed { success }, \
      Err(FunctionCallError::Blocked(_)) => \
      ToolCallOutcome::Blocked, \
      Err(FunctionCallError::FailedBeforeExecution(_)) => \
      ToolCallOutcome::Failed { handler_executed: false, }, Err(_) \
      => ToolCallOutcome::Failed { handler_executed: true, }, };" };
  { source = "core/src/tools/registry_tests.rs"; line = 796; end_line = 804;
    kind = "ident-typed"; context = "after-semicolon"; terminator = "semicolon";
    text = "let handler: Box<dyn CoreToolRuntime> = match name { \
      \"update_plan\" => \
      Box::new(crate::tools::handlers::PlanHandler), \"wait_agent\" \
      => { \
      Box::new(crate::tools::handlers::multi_agents_v2::WaitAgentHandler::default()) \
      } _ => Box::new(TestHandler { tool_name: tool_name.clone(), \
      }), };" };
  { source = "core/src/tools/registry_tests.rs"; line = 1214; end_line = 1228;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let err = match registry .dispatch_any_with_state( \
      test_invocation( Arc::clone(&session), Arc::clone(&turn), \
      \"failing-call\", failing_tool.clone(), ), None, ) .await { \
      Ok(_) => panic!(\"failing handler should return an error\"), \
      Err(err) => err, };" };
  { source = "core/src/tools/router.rs"; line = 537; end_line = 541;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let tool_mode = match router.tool_mode { ToolMode::Direct => \
      \"direct\", ToolMode::CodeMode => \"code_mode\", \
      ToolMode::CodeModeOnly => \"code_mode_only\", };" };
  { source = "core/src/tools/runtimes/apply_patch.rs"; line = 201; end_line = 204;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (exit_code, delta) = match result { Ok(delta) => (0, \
      delta), Err(failure) => (1, failure.into_parts().1), };" };
  { source = "core/src/tools/runtimes/apply_patch.rs"; line = 207; end_line = 210;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let move_path = match &change.change { \
      AppliedPatchFileChange::Update { move_path, .. } => \
      move_path.as_ref(), AppliedPatchFileChange::Add { .. } | \
      AppliedPatchFileChange::Delete { .. } => None, };" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 72; end_line = 81;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let updated_path = match env.get(\"PATH\") { Some(path) if \
      !path.is_empty() => std::iter::once(path_entry) .chain( \
      path.split(':') .filter(|entry| !entry.is_empty() && *entry \
      != path_entry), ) .collect::<Vec<_>>() .join(\":\"), _ => \
      path_entry.to_string(), };" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 306; end_line = 365;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut env, prepared_route, network_proxy_launch) = match \
      managed_network { Some(network) if environment_is_remote => { \
      let (mut launch, credential_masking) = \
      remote_network_proxy_launch( &prepared.turn_environment, \
      network, &ctx.step_context.turn, ) .await?; \
      warn_if_remote_credential_masking_unavailable( ctx, req, \
      credential_masking, &launch.proxy, ) .await; if \
      routes_approval_policy_to_guardian( \
      ctx.step_context.settings.approval_policy(), \
      ctx.step_context.settings.approvals_reviewer(), ) && network \
      .remote_policy_decider(launch.proxy.allow_local_binding) \
      .is_some() { let timeout = ctx .session .hooks() \
      .max_permission_request_timeout() \
      .saturating_add(GUARDIAN_REVIEW_TIMEOUT) \
      .saturating_add(REMOTE_NETWORK_POLICY_DECISION_MARGIN); \
      launch.policy_decision_timeout_ms = \
      Some(u64::try_from(timeout.as_millis()).map_err(|_| { \
      ToolError::Rejected( \"remote network policy decision timeout \
      exceeds protocol limit\" .to_string(), ) })?); } (env, None, \
      Some(launch)) } Some(network) => { let child_environment = \
      snapshot_credential_context .unwrap_or_default() \
      .prepare_child_environment( network, env, \
      Some(&prepared.turn_environment.selection.environment_id), ) \
      .map_err(|err| { \
      ToolError::Codex(CodexErr::Io(io::Error::other(format!( \
      \"failed to prepare network proxy for environment `{}`: \
      {err}\", prepared.turn_environment.selection.environment_id \
      )))) })?; ( child_environment.env, \
      Some(child_environment.sandbox_context), None, ) } None => \
      (env, None, None), };" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 401; end_line = 404;
    kind = "tuple"; context = "after-close-brace"; terminator = "semicolon";
    text = "let (prefix, value) = match env.get(key) { Some(value) => \
      (super::SNAPSHOT_BROKERED_VALUE_ENV_PREFIX, value.clone()), \
      None => (super::SNAPSHOT_BROKERED_UNSET_ENV_PREFIX, \
      \"1\".to_string()), };" };
  { source = "core/src/tools/runtimes/unified_exec/launch.rs"; line = 38; end_line = 44;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match launch.await { Ok(process) if \
      !command_approval.has_denial() => { sandbox_type = \
      process.sandbox_type(); \
      process.check_for_early_sandbox_denial().await } result => \
      result, };" };
  { source = "core/src/tools/runtimes/unified_exec/launch.rs"; line = 51; end_line = 58;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let error = match result { Ok(mut process) => { \
      process.executor_environment_id = executor_environment_id; \
      return Ok(process); } Err(UnifiedExecError::Cancelled) => \
      return Err(ToolError::Codex(CodexErr::TurnAborted)), \
      Err(error) => error, };" };
  { source = "core/src/tools/sandboxing.rs"; line = 212; end_line = 221;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let needs_approval = match policy { AskForApproval::Never => \
      false, AskForApproval::OnRequest | \
      AskForApproval::Granular(_) => { matches!( \
      file_system_sandbox_policy.kind, \
      FileSystemSandboxKind::Restricted ) } \
      AskForApproval::UnlessTrusted => true, };" };
  { source = "core/src/tools/spec_plan.rs"; line = 194; end_line = 197;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let tool_policy = match restriction { \
      Some(ToolRestriction::Remove(policy)) => \
      Arc::new(session.tool_policy.intersect(&policy)), None => \
      Arc::clone(&session.tool_policy), };" };
  { source = "core/src/tools/spec_plan.rs"; line = 727; end_line = 732;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let namespace_name = match spec { \
      ToolSpec::Namespace(namespace) => namespace.name.as_str(), \
      ToolSpec::Function(_) | ToolSpec::Freeform(_) => \
      DEFAULT_FUNCTION_NAMESPACE, ToolSpec::ToolSearch { .. } => \
      TOOL_SEARCH_TOOL_NAME, ToolSpec::WebSearch { .. } => \
      continue, };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1080; end_line = 1103;
    kind = "tuple"; context = "after-close-brace"; terminator = "semicolon";
    text = "let (namespace, names): (_, &[&str]) = match \
      turn_context.multi_agent_version { \
      MultiAgentVersion::Disabled => return Vec::new(), \
      MultiAgentVersion::V1 => ( Some(MULTI_AGENT_V1_NAMESPACE), \
      &[\"send_input\", \"wait_agent\", \"resume_agent\", \
      \"close_agent\"], ), MultiAgentVersion::V3 => ( \
      turn_context.config.multi_agent_v2.tool_namespace.as_deref(), \
      &[v3_report_tool(turn_context), \"stop_agent\", \
      \"list_agents\"], ), MultiAgentVersion::V2 => ( \
      turn_context.config.multi_agent_v2.tool_namespace.as_deref(), \
      if turn_context.config.multi_agent_v2.disable_direct_message \
      { &[\"interrupt_agent\", \"list_agents\"] } else { &[ \
      \"send_message\", \"followup_task\", \"interrupt_agent\", \
      \"list_agents\", ] }, ), };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1258; end_line = 1276;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let code_mode_name = match spec.as_ref() { \
      ToolSpec::Function(_) | ToolSpec::Freeform(_) => { \
      codex_tools::code_mode_name_for_tool_name(&tool_name) } \
      ToolSpec::Namespace(namespace) if !namespace.tools.is_empty() \
      => { codex_tools::code_mode_name_for_tool_name(&tool_name) } \
      ToolSpec::ToolSearch { .. } if turn_context .config .features \
      .enabled(Feature::CodeModeToolSearch) => { \
      codex_tools::code_mode_name_for_tool_name(&tool_name) } \
      ToolSpec::Namespace(_) | ToolSpec::ToolSearch { .. } | \
      ToolSpec::WebSearch { .. } => { return None; } };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1422; end_line = 1425;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let left_name = match left { \
      ResponsesApiNamespaceTool::Function(tool) => &tool.name, \
      ResponsesApiNamespaceTool::Custom(tool) => &tool.name, };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1426; end_line = 1429;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let right_name = match right { \
      ResponsesApiNamespaceTool::Function(tool) => &tool.name, \
      ResponsesApiNamespaceTool::Custom(tool) => &tool.name, };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1634; end_line = 1639;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let exposure = match namespace { \
      McpResourceToolNamespace::Functions => ToolExposure::Direct, \
      McpResourceToolNamespace::McpUtils => { \
      context.exposure_when_discoverable(registry, \
      &handler.tool_name()) } };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1727; end_line = 1734;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let exposure = match ( can_defer_user_messages, \
      features.async_messages_in_code_mode, ) { (true, true) => \
      ToolExposure::Deferred, (false, true) => \
      ToolExposure::Direct, (_, false) => \
      model_only_message_exposure, };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1307; end_line = 1317;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let tool = match plan.visible_spec(name) { \
      ToolSpec::Function(tool) => tool, \
      ToolSpec::Namespace(namespace) => { let \
      [ResponsesApiNamespaceTool::Function(tool)] = \
      namespace.tools.as_slice() else { panic!(\"expected one \
      function in {name}\"); }; tool } _ => panic!(\"expected \
      {name} function\"), };" };
  { source = "core/src/tools/tool_dispatch_trace.rs"; line = 63; end_line = 76;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let requester = match &invocation.source { \
      ToolCallSource::Direct | \
      ToolCallSource::DirectPlaintextMessage => { \
      ToolDispatchRequester::Model { model_visible_call_id: \
      invocation.call_id.to_string(), } } ToolCallSource::CodeMode \
      { cell_id, runtime_tool_call_id, } => \
      ToolDispatchRequester::CodeCell { runtime_cell_id: \
      cell_id.clone(), runtime_tool_call_id: \
      runtime_tool_call_id.clone(), }, };" };
  { source = "core/src/tools/tool_namespaces_info.rs"; line = 32; end_line = 35;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let function_name = match tool { \
      ResponsesApiNamespaceTool::Function(tool) => \
      tool.name.as_str(), ResponsesApiNamespaceTool::Custom(tool) \
      => tool.name.as_str(), };" };
  { source = "core/src/tools/user_messaging.rs"; line = 89; end_line = 100;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let delivery = match invocation .step_context .turn .config \
      .guardian_context_budgeting() { ContextBudgeting::Fixed => { \
      guardian_truncate_text(text.as_ref(), \
      GUARDIAN_MAX_ROOT_MESSAGE_TOKENS).0 } \
      ContextBudgeting::Elastic => text.into(), };" };
  { source = "core/src/tools/user_messaging_tests.rs"; line = 45; end_line = 54;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = match budgeting { ContextBudgeting::Fixed => { \
      crate::guardian::guardian_truncate_text( &rewritten, \
      crate::guardian::GUARDIAN_MAX_ROOT_MESSAGE_TOKENS, ) .0 } \
      ContextBudgeting::Elastic => rewritten, };" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 97; end_line = 101;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let chunk = match received { Ok(chunk) => chunk, \
      Err(RecvError::Lagged(_)) => continue, Err(RecvError::Closed) \
      => break, };" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 111; end_line = 118;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let chunk = match receiver.try_recv() { Ok(chunk) => chunk, \
      Err(tokio::sync::broadcast::error::TryRecvError::Lagged(_)) \
      => continue, Err( \
      tokio::sync::broadcast::error::TryRecvError::Empty | \
      tokio::sync::broadcast::error::TryRecvError::Closed, ) => \
      break, };" };
  { source = "core/src/unified_exec/oneshot.rs"; line = 118; end_line = 124;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (result, outcome) = match \
      tokio::spawn(task.in_current_span()).await { Ok(result) => \
      result, Err(err) => ( \
      Err(UnifiedExecError::process_failed(err.to_string())), \
      \"failed\", ), };" };
  { source = "core/src/unified_exec/output.rs"; line = 40; end_line = 47;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let truncated = match policy { Some(policy) if \
      self.omitted_bytes == 0 => { return \
      formatted_truncate_text(&self.text, policy); } Some(policy) \
      => truncate_text(&self.text, policy), None if \
      self.omitted_bytes == 0 => return self.text.clone(), None => \
      self.text.clone(), };" };
  { source = "core/src/unified_exec/process.rs"; line = 531; end_line = 540;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let event = match received { Some(Ok(event)) => Some(event), \
      Some(Err(broadcast::error::RecvError::Lagged(_))) | None => \
      None, Some(Err(broadcast::error::RecvError::Closed)) => { \
      state_tx.send_modify(|state| { state.failed(\"exec-server \
      process event stream closed\".to_string()); }); break; } };" };
  { source = "core/src/unified_exec/process.rs"; line = 561; end_line = 574;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let response = match process .read( Some(last_seq), None, \
      Some(0), ) .await { Ok(response) => response, Err(err) => { \
      state_tx.send_modify(|state| state.failed(err.to_string())); \
      break; } };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 529; end_line = 534;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = match &result { Ok(output) if \
      output.process_id.is_some() => \"yielded\", Ok(_) => \
      \"exited\", Err(_) if \
      context.cancellation_token.is_cancelled() => \"cancelled\", \
      Err(_) => \"failed\", };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 545; end_line = 548;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (mut completion, publishing) = match mode { \
      ExecMode::Resumable { publishing } => (None, \
      Some(publishing)), ExecMode::OneShot(completion) => \
      (Some(completion), None), };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 995; end_line = 1001;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = match &result { Ok(output) if \
      output.process_id.is_some() => \"yielded\", Ok(_) => \
      \"exited\", Err(UnifiedExecError::Cancelled) => \
      \"cancelled\", Err(_) if \
      context.cancellation_token.is_cancelled() => \"cancelled\", \
      Err(_) => \"failed\", };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1188; end_line = 1211;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (process_id, exit_code, event_call_id) = match status { \
      ProcessStatus::Alive { call_id, process_id, } => \
      (Some(process_id), None, call_id), ProcessStatus::Exited { \
      exit_code, entry } => { \
      entry.process.cancellation_token().cancel(); let call_id = \
      entry.call_id.clone(); if let Err(message) = \
      finish_network_approval_after_process_exit_for_entry(&entry).await \
      { return \
      Err(fail_process_with_message(entry.process.as_ref(), \
      message)); } (None, exit_code, call_id) } \
      ProcessStatus::Unknown => { if process.has_exited() { \
      process.wait_for_graceful_termination().await; (None, \
      process.exit_code(), call_id) } else { return \
      Err(UnifiedExecError::UnknownProcessId { process_id }); } } \
      };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1660; end_line = 1664;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let outcome = match &result { Ok(_) => \"completed\", Err(_) \
      if context.cancellation_token.is_cancelled() => \
      \"cancelled\", Err(_) => \"failed\", };" };
]
