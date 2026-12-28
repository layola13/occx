(*
   Completeness deepening round 56 (2026-12-25, tools line):
   body-level remaining value-combinator let bindings
   [let <pat> = <expr>.map(f);] / [.and_then(f);] /
   [.unwrap_or(v);] / [.unwrap_or_else(f);] /
   [.unwrap_or_default();] (486 occurrences over 17 of the
   18 owning crates; see
   codex_body_let_value_combinator_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies
   core 142 occurrences (test-file 15; core/tools 121, core/unified_exec 21)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple] / [slice]), tail_kind ([map] / [and_then] /
   [unwrap_or] / [unwrap_or_else] / [unwrap_or_default]),
   context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim
   with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order. ococ overlap: OCaml
   [Option.map] / [Option.bind] / [Option.value] supply
   the same values but there is no method-tail
   combinator grammar, eager [unwrap_or] argument or
   [Default] trait surface; registered only, no
   replacement.
*)

open Codex_body_let_value_combinator_semantics

let bodied_occurrences = 142

let all_occurrences : value_combinator_let list = [
  { source = "core/src/tools/approvals.rs"; line = 794; end_line = 799;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decision = review.await.unwrap_or_else(|err| { warn!(\"network \
     Guardian review task failed: {err}\"); Some(ReviewDecision::denied( \
     \"automatic approval review could not complete\", )) });" };
  { source = "core/src/tools/approvals.rs"; line = 889; end_line = 891;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy_fingerprint = environment .and_then(|environment| \
     environment.config().exec_policy.as_ref()) \
     .map(codex_execpolicy::RequirementsExecPolicy::fingerprint);" };
  { source = "core/src/tools/approvals.rs"; line = 957; end_line = 957;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let action = reason.as_deref().unwrap_or(\"Apply proposed file \
     edits\");" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 103; end_line = 107;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut gates = self .broker .dispatch_gates .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 151; end_line = 154;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut dispatch_gates = self .dispatch_gates .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 189; end_line = 192;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut dispatch_gates = self .dispatch_gates .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 64; end_line = 67;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let parent = context .span(id) .and_then(|span| span.parent()) \
     .map(|parent| parent.metadata().name());" };
  { source = "core/src/tools/code_mode/execute_handler.rs"; line = 207; end_line = 209;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wall_time = response .code_mode_host_duration() \
     .unwrap_or_else(|| started_at.elapsed());" };
  { source = "core/src/tools/code_mode/wait_handler.rs"; line = 213; end_line = 215;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wall_time = wait_response .code_mode_host_duration() \
     .unwrap_or_else(|| started_at.elapsed());" };
  { source = "core/src/tools/context.rs"; line = 97; end_line = 99;
    pattern_kind = "mut-ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let mut ids = args .iter() .map(|(_, env)| \
     env.selection.environment_id.as_str());" };
  { source = "core/src/tools/context.rs"; line = 213; end_line = 218;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let output = self .result \
     .as_function_call_output_payload(self.output_mode) .body .to_text() \
     .unwrap_or_default();" };
  { source = "core/src/tools/context.rs"; line = 255; end_line = 259;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result_id = self .result_capture .as_ref() .filter(|_| \
     self.result.success()) .and_then(|capture| capture.accept());" };
  { source = "core/src/tools/context.rs"; line = 608; end_line = 610;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let value = serde_json::to_value(result).unwrap_or_else(|err| { \
     JsonValue::String(format!(\"failed to serialize exec result: \
     {err}\")) });" };
  { source = "core/src/tools/events.rs"; line = 271; end_line = 273;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tracker_update = applied_patch_delta \
     .map(tracker_update_for_known_delta) \
     .unwrap_or(TurnDiffTrackerUpdate::Invalidate);" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 332; end_line = 332;
    pattern_kind = "mut-ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cell_id = retained.and_then(|retained| \
     retained.cell_id.clone());" };
  { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; line = 97; end_line = 99;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec_origin = item .executed_tool_call_metadata() \
     .and_then(|metadata| metadata.cell_id.as_deref());" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 369; end_line = 369;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let ids = outputs.clone().map(|item| item.id().unwrap().clone());" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 125; end_line = 134;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment_cwd = step .environments \
     .resolve_env(self.parser.environment_id()) .ok() .map(|environment| \
     { RegisteredPath::new( environment.selection.environment_id.clone(), \
     environment.cwd().clone(), ) });" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 263; end_line = 273;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let parent = path .parent() .or_else(|| match sandbox_route { \
     PatchSandboxRoute::Platform(_) => { \
     path.to_abs_path().ok()?.parent().map(PathUri::from) } \
     PatchSandboxRoute::ExecutorManaged => None, }) .unwrap_or_else(|| \
     path.clone());" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 737; end_line = 740;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = orchestrator .run(&mut runtime, request, &tool_ctx) \
     .await .map(|result| result.output);" };
  { source = "core/src/tools/handlers/config.rs"; line = 289; end_line = 289;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let host = admission.and_then(|provider| \
     provider.concurrency_limit());" };
  { source = "core/src/tools/handlers/config.rs"; line = 352; end_line = 363;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut response = session .request_elicitation( turn, \
     McpServerKey::unscoped(Self::NAMESPACE), \
     RequestId::String(invocation.call_id.to_string().into()), \
     proposal.confirmation(&target, destination.as_ref(), minimum_limit), \
     Some(&target), ) .await .filter(|reply| reply.action == \
     ElicitationAction::Accept) .and_then(|reply| reply.content) \
     .unwrap_or_default();" };
  { source = "core/src/tools/handlers/config.rs"; line = 364; end_line = 366;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let scope = response .as_object_mut() .and_then(|fields| \
     fields.remove(\"scope\"));" };
  { source = "core/src/tools/handlers/dynamic.rs"; line = 348; end_line = 352;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = rx_response .or_cancel(&cancellation_token) .await \
     .ok() .and_then(Result::ok);" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 239; end_line = 246;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let codex_turn_metadata = invocation .step_context .turn \
     .turn_metadata_state \
     .current_meta_value_for_extension_request(ExecutionMetadata::from_settings( \
     &invocation.step_context.settings, )) .and_then(|metadata| \
     to_ascii_json_string(&metadata).ok());" };
  { source = "core/src/tools/handlers/get_additional_context.rs"; line = 102; end_line = 106;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let context = invocation .session \
     .turn_context_for_sub_id(&invocation.step_context.turn.sub_id) \
     .await .and_then(|turn| \
     turn.extension_data.get::<DeferredWorldState>());" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 211; end_line = 218;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source_name = self .definition .tool_info .connector_name \
     .as_deref() .map(str::trim) .filter(|connector_name| \
     !connector_name.is_empty()) .unwrap_or_else(|| \
     self.definition.tool_info.server_name().trim());" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 266; end_line = 277;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mcp_tool = prepared.map(|call| { \
     McpToolContext::from_prepared_call( call, invocation .step_context \
     .turn .config .mcp_servers .get() .get(call.server_name()), ) });" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 343; end_line = 346;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let truncation_policy = prepared \
     .and_then(codex_mcp::PreparedMcpCall::output_token_limit) \
     .map(TruncationPolicy::Tokens) \
     .unwrap_or(step_context.settings.model_info.truncation_policy.into());" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 348; end_line = 357;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let capture = prepared .filter(|_| result_metadata_capture_allowed) \
     .and_then(|call| { let child_id = matches!(source, \
     ToolCallSource::CodeMode { .. }).then_some(call_id.as_str()); \
     session .services .executed_tool_calls \
     .start_mcp_result_capture(&step_context.turn, call, child_id) });" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 565; end_line = 565;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = item.get(\"data\").and_then(Value::as_str)?;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 566; end_line = 566;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mime_type = item.get(\"mimeType\").and_then(Value::as_str)?;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 593; end_line = 596;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let detail = item .get(\"_meta\") .and_then(|meta| \
     meta.get(\"codex/imageDetail\")) .and_then(|detail| \
     serde_json::from_value(detail.clone()).ok());" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 731; end_line = 743;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let description = effective_namespace_description(tool_info, \
     agent_plugin) .map(str::trim) .filter(|description| \
     !description.is_empty()) .map(str::to_string) .or_else(|| { \
     tool_info .connector_name .as_deref() .map(str::trim) \
     .filter(|connector_name| !connector_name.is_empty()) \
     .map(|connector_name| format!(\"Tools for working with \
     {connector_name}.\")) }) .unwrap_or_default();" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 775; end_line = 781;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut schema_properties = info .tool .input_schema \
     .get(\"properties\") .and_then(serde_json::Value::as_object) \
     .map(|map| map.keys().cloned().collect::<Vec<_>>()) \
     .unwrap_or_default();" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 179; end_line = 182;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let params = self .cursor .clone() .map(|cursor| \
     PaginatedRequestParams::default().with_cursor(Some(cursor)));" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 430; end_line = 435;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = operation.await.and_then(|payload| { \
     serialize_function_output( payload, \
     step_context.settings.model_info.truncation_policy.into(), ) });" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 439; end_line = 440;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let content = \
     function_call_output_content_items_to_text(&output.bounded.body) \
     .unwrap_or_default();" };
  { source = "core/src/tools/handlers/mod.rs"; line = 344; end_line = 352;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let preapproved_permissions = \
     granted_permissions.as_ref().and_then(|granted| { if \
     additional_permissions.is_none() { Some(granted.clone()) } else { \
     effective_permissions .as_ref() .and_then(|effective| \
     preapproved_permission_profile(effective, granted, &context)) } });" };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 68; end_line = 68;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let receiver_agent = receiver_agent.unwrap_or_default();" };
  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 53; end_line = 55;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let receiver_agent = local_agent_control \
     .get_agent_metadata(receiver_thread_id) .unwrap_or_default();" };
  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 81; end_line = 81;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let receiver_agent = receiver_agent.unwrap_or_default();" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 182; end_line = 182;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_snapshot = result.as_ref().ok().map(|(_, config)| config);" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 183; end_line = 184;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let new_agent_nickname = agent_snapshot.and_then(|snapshot| \
     snapshot.session_source.get_nickname());" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 185; end_line = 186;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let new_agent_role = agent_snapshot.and_then(|snapshot| \
     snapshot.session_source.get_agent_role());" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 187; end_line = 189;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let effective_model = agent_snapshot .map(|snapshot| \
     snapshot.model.clone()) .unwrap_or_else(|| \
     args.model.clone().unwrap_or_default());" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 190; end_line = 192;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let effective_reasoning_effort = agent_snapshot .and_then(|snapshot| \
     snapshot.reasoning_effort.clone()) \
     .unwrap_or(args.reasoning_effort.unwrap_or_default());" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 203; end_line = 205;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agents_states = new_thread_id .map(|thread_id| [(thread_id, \
     status.clone())].into_iter().collect()) .unwrap_or_default();" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 225; end_line = 225;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let role_tag = role_name.unwrap_or(DEFAULT_ROLE_NAME);" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 82; end_line = 84;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let agent_metadata = local_agent_control \
     .get_agent_metadata(*receiver_thread_id) .unwrap_or_default();" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 100; end_line = 100;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let timeout_ms = args.timeout_ms.unwrap_or(DEFAULT_WAIT_TIMEOUT_MS);" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 146; end_line = 146;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let status = \
     initial.status().cloned().unwrap_or(AgentStatus::NotFound);" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 317; end_line = 317;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = \
     snapshot.status().cloned().unwrap_or(AgentStatus::NotFound);" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 745; end_line = 745;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let model_catalog_guidance = \
     model_catalog_guidance.unwrap_or_default();" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 746; end_line = 746;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inherited_model_guidance = \
     inherited_model_guidance.unwrap_or_default();" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 755; end_line = 755;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let available_models_description = \
     available_models_description.unwrap_or_default();" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 824; end_line = 824;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let model_catalog_guidance = \
     model_catalog_guidance.unwrap_or_default();" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 825; end_line = 825;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inherited_model_guidance = \
     inherited_model_guidance.unwrap_or_default();" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 830; end_line = 830;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let available_models_description = \
     available_models_description.unwrap_or_default();" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2919; end_line = 2922;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let submission_id = result .get(\"submission_id\") .and_then(|value| \
     value.as_str()) .unwrap_or_default();" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4706; end_line = 4721;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let permission_profile = [ PermissionProfile::read_only(), \
     PermissionProfile::workspace_write() \
     .materialize_project_roots_with_workspace_roots(&[turn_cwd]), \
     PermissionProfile::Disabled, ] .into_iter() .find(|candidate| { \
     *candidate != base_profile && turn .config .permissions \
     .can_set_permission_profile(candidate) .is_ok() }) \
     .unwrap_or(base_profile);" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 64; end_line = 64;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_snapshot = result.as_ref().ok().map(|(_, _, _, snapshot)| \
     snapshot);" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 183; end_line = 183;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let role_tag = role_name.unwrap_or(DEFAULT_ROLE_NAME);" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 239; end_line = 244;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let fork_turns = self .fork_turns .as_deref() .map(str::trim) \
     .filter(|fork_turns| !fork_turns.is_empty()) .unwrap_or(\"all\");" };
  { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; line = 88; end_line = 93;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = tokio::time::timeout( Duration::from_millis(timeout_ms \
     as u64), wait_for_activity(activity_rx, pending_activity), ) .await \
     .unwrap_or(WaitOutcome::TimedOut);" };
  { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 68; end_line = 77;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let preapproved = [FileSystemAccessMode::Read, \
     FileSystemAccessMode::Write].map(|access| { let requested = \
     file_system_permissions(vec![FileSystemSandboxEntry::new( \
     root.join(\"secrets/token.txt\").into(), access, )]); let effective \
     = merge_permission_profiles(Some(&requested), \
     Some(&granted)).expect(\"permissions\"); \
     preapproved_permission_profile(&effective, &granted, &context) });" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 254; end_line = 254;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let limit = args.limit.unwrap_or(TOOL_SEARCH_DEFAULT_LIMIT);" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 331; end_line = 332;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original_token_count = original_token_count.unwrap_or_else(|| \
     approx_token_count(&output_text));" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 73; end_line = 73;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let configured_shell = \
     environment.shell.as_ref().unwrap_or(session_shell.as_ref());" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 248; end_line = 252;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shell = turn_environment .shell .clone() .map(Arc::new) \
     .unwrap_or_else(|| session.user_shell());" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 310; end_line = 311;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_shell = get_shell(ShellType::PowerShell) \
     .unwrap_or_else(|| \
     codex_shell_command::shell_detect::ultimate_fallback_shell().into());" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 574; end_line = 579;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = handler .environments_for_input(&invocation) \
     .and_then(|environments| { invocation.environments = environments; \
     handler.pre_tool_use_cwd(&invocation) });" };
  { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let id_description = \
     id_override.unwrap_or(&config.environment_id_description);" };
  { source = "core/src/tools/lifecycle.rs"; line = 46; end_line = 49;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let originating_item_id = invocation .originating_call() .await \
     .and_then(|origin| origin.item_id);" };
  { source = "core/src/tools/multi_agent_tool.rs"; line = 28; end_line = 71;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let parameters_override = parameters_override.map(|parameters| -> \
     Result<JsonSchema, &str> { let mut parameters = \
     codex_tools::parse_catalog_tool_parameters(parameters)?; if let \
     ToolSpec::Function(tool) = handler.spec() && let Some(mut \
     properties) = tool.parameters.properties { if tool.name == \
     \"spawn_agent\" && let Some(catalog) = \
     parameters.properties.as_mut() { if let Some(schema) = \
     properties.remove(\"environment_ids\") { \
     catalog.insert(\"environment_ids\".to_string(), schema); } else { \
     catalog.remove(\"environment_ids\"); } if let Some(tier) = \
     properties.remove(\"service_tier\") && \
     catalog.contains_key(\"model\") { \
     catalog.entry(\"service_tier\".to_string()).or_insert(tier); } else \
     { catalog.remove(\"service_tier\"); } if let Some(required) = \
     parameters.required.take() { let mut required = required.into_vec(); \
     required.retain(|name| { name != \"environment_ids\" && (name != \
     \"service_tier\" || catalog.contains_key(name)) }); \
     parameters.required = Some(required.into_boxed_slice()); } } for \
     (name, schema) in *properties { if schema.encrypted == Some(true) { \
     let property = parameters .properties .as_mut() \
     .and_then(|properties| properties.get_mut(&name)) .ok_or(\"schema \
     omits an encrypted parameter\")?; property.encrypted = Some(true); } \
     } } Ok(parameters) });" };
  { source = "core/src/tools/multi_agent_tool.rs"; line = 75; end_line = 75;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let parameters_override = parameters_override.and_then(Result::ok);" };
  { source = "core/src/tools/native_tool_review.rs"; line = 25; end_line = 43;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut item = invocation .native_call .as_deref() .cloned() \
     .unwrap_or_else(|| ResponseItem::FunctionCall { id: None, name: \
     invocation.tool_name.name.clone(), namespace: \
     invocation.tool_name.namespace.clone(), arguments: \
     arguments.clone(), call_id: invocation.call_id.to_string(), \
     encrypted_content: None, status: None, encrypted_function_args: \
     matches!( invocation.source, ToolCallSource::DirectPlaintextMessage \
     | ToolCallSource::CodeMode { .. } ) .then(Vec::new), \
     internal_chat_message_metadata_passthrough: None, });" };
  { source = "core/src/tools/network_approval.rs"; line = 97; end_line = 99;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut calls = calls .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/network_approval.rs"; line = 385; end_line = 389;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut approvals = self .service .pending_host_approvals .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/network_approval.rs"; line = 447; end_line = 451;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut approvals = self .service .pending_host_approvals .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/network_approval.rs"; line = 541; end_line = 544;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut calls = self .calls .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/network_approval.rs"; line = 552; end_line = 555;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let calls = self .calls .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/network_approval.rs"; line = 578; end_line = 581;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let calls = self .calls .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/network_approval.rs"; line = 600; end_line = 603;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment_id = request .environment_id .clone() \
     .unwrap_or_else(|| call.environment_id.clone());" };
  { source = "core/src/tools/network_approval.rs"; line = 648; end_line = 651;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut pending = self .pending_host_approvals .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/network_approval.rs"; line = 691; end_line = 694;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut calls = self .calls .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/network_approval.rs"; line = 709; end_line = 712;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut calls = self .calls .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/network_approval.rs"; line = 723; end_line = 726;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut calls = self .calls .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/tools/network_approval.rs"; line = 1225; end_line = 1230;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let fallback_policy_decider = network_policy.as_ref().map(|_| { \
     build_network_policy_decider( \
     Arc::clone(&session.services.network_approval), \
     Arc::new(RwLock::new(Arc::downgrade(session))), ) });" };
  { source = "core/src/tools/network_approval.rs"; line = 1358; end_line = 1358;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment_policy = owner_spec.map(|spec| \
     spec.environment_policy());" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 563; end_line = 563;
    pattern_kind = "mut-ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut owners = [\"second\", \"third\", \"fourth\"].map(owner);" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 564; end_line = 572;
    pattern_kind = "mut-ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut waiters = owners.each_mut().map(|owner| { \
     Box::pin(owner.review_user_prompt( &session, &turn, None, \
     \"denied\", std::future::pending(), )) });" };
  { source = "core/src/tools/orchestrator.rs"; line = 156; end_line = 158;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requirement = \
     tool.exec_approval_requirement(req).unwrap_or_else(|| { \
     default_exec_approval_requirement(approval_policy, \
     &file_system_sandbox_policy) });" };
  { source = "core/src/tools/orchestrator.rs"; line = 251; end_line = 258;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let escalated_local_profile = escalated_profile .as_ref() \
     .filter(|_| !executor_managed_process_sandbox) .map(|profile| { \
     profile .clone() \
     .materialize_project_roots_with_path_uris(workspace_roots) });" };
  { source = "core/src/tools/orchestrator.rs"; line = 259; end_line = 262;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial_permissions = escalated_local_profile .as_ref() \
     .or(escalated_profile.as_ref()) .unwrap_or(&permissions);" };
  { source = "core/src/tools/orchestrator.rs"; line = 327; end_line = 330;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let sandbox_policy_cwd = tool .sandbox_cwd(req) .cloned() \
     .unwrap_or_else(|| environment.cwd().clone());" };
  { source = "core/src/tools/parallel.rs"; line = 221; end_line = 221;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool_runtime = registered_tool.map(|tool| \
     Arc::clone(&tool.runtime));" };
  { source = "core/src/tools/parallel.rs"; line = 242; end_line = 244;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let nested_blocker = reason .filter(|_| matches!(source, \
     ToolCallSource::CodeMode { .. })) .map(|reason| \
     session.services.critical_path_blockers.start(reason));" };
  { source = "core/src/tools/parallel.rs"; line = 376; end_line = 386;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let admitted_timing = work_timing.map(|(gate, work)| { gate.admit( \
     work, if supports_parallel { ToolAdmission::Parallel } else { \
     ToolAdmission::Exclusive }, admission_started, ) });" };
  { source = "core/src/tools/registry.rs"; line = 509; end_line = 513;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let registered = self .tools .iter() .filter(|(_, tool)| \
     tool.exposure != ToolExposure::Hidden) .map(|(name, _)| \
     name.clone());" };
  { source = "core/src/tools/registry.rs"; line = 536; end_line = 539;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let model_spec = self .functions_namespace_function_prefixes \
     .prepare(&runtime.tool_name(), || runtime.spec()) .map(Arc::new);" };
  { source = "core/src/tools/registry.rs"; line = 705; end_line = 709;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let builtin_tools = self .tools .iter() .filter(|(_, tool)| \
     !tool.runtime.is_third_party_tool()) .map(|(name, _)| name);" };
  { source = "core/src/tools/registry.rs"; line = 1071; end_line = 1076;
    pattern_kind = "mut-ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut categories = parsed.iter().map(|command| match command { \
     ParsedCommand::Read { .. } => \"read\", ParsedCommand::ListFiles { \
     .. } => \"list_files\", ParsedCommand::Search { .. } => \"search\", \
     ParsedCommand::Unknown { .. } => \"unknown\", });" };
  { source = "core/src/tools/registry.rs"; line = 1172; end_line = 1174;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let message = outcome.feedback_message.unwrap_or_else(|| { \
     \"PostToolUse hook blocked the tool result\".to_string() });" };
  { source = "core/src/tools/registry_tests.rs"; line = 332; end_line = 333;
    pattern_kind = "slice"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [first_name, second_name, synthetic_name] = [\"first\", \
     \"second\", \"synthetic\"].map(codex_tools::ToolName::plain);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 785; end_line = 789;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let env = live_value .map(|value| { \
     HashMap::from([(PLUGIN_METRICS_OUTPUT_ENV_VAR.to_string(), \
     value.to_string())]) }) .unwrap_or_default();" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1395; end_line = 1399;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exported_env = stdout .strip_prefix(&format!( \
     \"{expected_canonical}\\n{expected_alias}\\nunset\\nunset\\nunset\\n\" \
     )) .unwrap_or_else(|| panic!(\"unexpected system startup output: \
     {stdout}\"));" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 230; end_line = 234;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment_shell = prepared .turn_environment .shell .as_ref() \
     .unwrap_or(session_shell.as_ref());" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 291; end_line = 293;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot_wait = snapshot_metrics .as_ref() .map(|metrics| \
     metrics.started_at.elapsed());" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 294; end_line = 294;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shell_snapshot_location = shell_snapshot.as_ref().map(|snapshot| \
     snapshot.path());" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 554; end_line = 556;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sidecar_permissions = metrics_sidecar .as_ref() \
     .map(PluginMetricsSidecar::additional_permissions);" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 557; end_line = 571;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot_permissions = shell_snapshot_location .as_ref() \
     .filter(|_| { \
     env.get(codex_network_proxy::CREDENTIAL_BROKER_ACTIVE_ENV_KEY) \
     .is_some_and(|active| active == \"1\") }) .and_then(|path| { \
     snapshot_read_permissions( path, &prepared .turn_environment \
     .permission_profile_with_workspace_roots(), attempt.sandbox_cwd, ) \
     });" };
  { source = "core/src/tools/runtimes/unified_exec/launch.rs"; line = 47; end_line = 50;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let executor_environment_id = target .environment() \
     .last_ready_info() .map(|_| \
     target.selection.environment_id.clone());" };
  { source = "core/src/tools/spec_plan.rs"; line = 183; end_line = 193;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let restriction = session .services .extensions .host_tool_policy() \
     .and_then(|provider| { provider( &turn_context.config, \
     &turn_context.session_source, \
     &session.services.session_extension_data, ) });" };
  { source = "core/src/tools/spec_plan.rs"; line = 340; end_line = 345;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let connector_omissions = (tool.server_name() == \
     CODEX_APPS_MCP_SERVER_NAME) .then_some(tool.connector_id.as_deref()) \
     .flatten() .and_then(|id| apps_config.as_ref()?.apps.get(id)) \
     .and_then(|app| app.omit_tools_from.as_deref()) \
     .unwrap_or_default();" };
  { source = "core/src/tools/spec_plan.rs"; line = 711; end_line = 711;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let namespace = \
     tool_name.namespace.as_deref().unwrap_or(\"functions\");" };
  { source = "core/src/tools/spec_plan.rs"; line = 1253; end_line = 1256;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let spec = tool .code_mode_spec_override() .map(Arc::new) \
     .unwrap_or_else(|| tool.spec());" };
  { source = "core/src/tools/spec_plan.rs"; line = 1939; end_line = 1942;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools_in_code_mode = context .model_info \
     .multi_agent_tools_in_code_mode \
     .unwrap_or(!turn_context.config.multi_agent_v2.non_code_mode_only);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 603; end_line = 604;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = [\"update_plan\", \"excluded\"] .map(|name| \
     dynamic_tool( None, name, false));" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2343; end_line = 2362;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let namespace_cases = [ (ToolExposure::Direct, ToolExposure::Direct, \
     false), (ToolExposure::Direct, ToolExposure::Deferred, true), \
     (ToolExposure::Deferred, ToolExposure::Deferred, true), \
     (ToolExposure::Deferred, ToolExposure::Deferred, false), ] \
     .map(|(first_exposure, second_exposure, search_enabled)| { ( \
     \"shared\", ToolPlanInputs { tool_runtimes: vec![ \
     mcp_runtime(\"first\", \"shared\", \"lookup\", first_exposure), \
     mcp_runtime(\"second\", \"shared\", \"list\", second_exposure), ], \
     ..ToolPlanInputs::default() }, false, search_enabled, ) });" };
  { source = "core/src/tools/tool_namespaces_info.rs"; line = 77; end_line = 79;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let code_mode_name = code_mode_names_by_tool .get(&tool_name) \
     .map(|name| (*name).clone());" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 168; end_line = 170;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plugin_metrics_sidecar = plugin_metrics_sidecar .as_ref() \
     .and_then(take_plugin_metrics_sidecar);" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 190; end_line = 190;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let exit_code = process.exit_code().unwrap_or(-1);" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 248; end_line = 248;
    pattern_kind = "tuple"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (prefix, rest) = bytes.split_at_checked(space).unwrap_or((bytes, \
     &[]));" };
  { source = "core/src/unified_exec/mod.rs"; line = 161; end_line = 164;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut launch_ids = self .launch_ids .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 179; end_line = 182;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original_token_count = \
     usize::try_from(approx_tokens_from_byte_count( \
     collected_output.total_bytes(), )) .unwrap_or(usize::MAX);" };
  { source = "core/src/unified_exec/oneshot.rs"; line = 110; end_line = 115;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = result.map(|mut output| { if completion.timed_out { \
     output.process_id = None; } output });" };
  { source = "core/src/unified_exec/output.rs"; line = 60; end_line = 60;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let tokens = original_tokens.unwrap_or_else(|| \
     approx_token_count(&self.text));" };
  { source = "core/src/unified_exec/process.rs"; line = 541; end_line = 547;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event_seq = event.as_ref().and_then(|event| match event { \
     ExecProcessEvent::Output(chunk) => Some(chunk.seq), \
     ExecProcessEvent::Exited { seq, .. } | ExecProcessEvent::Closed { \
     seq } => { Some(*seq) } ExecProcessEvent::Failed(_) => None, });" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 228; end_line = 231;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox = request.exec_server_sandbox.clone().map(|mut sandbox| \
     { sandbox.windows_sandbox_proxy_settings_mode = \
     Some(windows_sandbox_proxy_settings_mode); sandbox });" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 572; end_line = 574;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let network_denial_monitor = deferred_network_approval .as_ref() \
     .map(|deferred| terminate_process_on_network_denial(&process, \
     deferred.clone()));" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 786; end_line = 789;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original_token_count = \
     usize::try_from(approx_tokens_from_byte_count( \
     collected_output.total_bytes(), )) .unwrap_or(usize::MAX);" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 873; end_line = 876;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let metrics_sidecar = entry .plugin_metrics_sidecar .as_ref() \
     .and_then(take_plugin_metrics_sidecar);" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 916; end_line = 916;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exit = exit_code.unwrap_or(-1);" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1161; end_line = 1164;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original_token_count = \
     usize::try_from(approx_tokens_from_byte_count( \
     collected_output.total_bytes(), )) .unwrap_or(usize::MAX);" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1312; end_line = 1315;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pause_state = entry .session .upgrade() .map(|session| \
     session.subscribe_elicitation_pause_state());" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1355; end_line = 1356;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plugin_metrics_sidecar = metrics_sidecar.map(|sidecar| \
     Arc::new(std::sync::Mutex::new(Some(sidecar))));" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1373; end_line = 1378;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pruned_entry = store.and_then(|mut store| { let pruned_entry = \
     Self::prune_processes_if_needed(&mut store); \
     store.processes.insert(process_id, entry); process.mark_managed(); \
     pruned_entry });" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1429; end_line = 1433;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let network_policy_decider = request .exec_server_network_proxy \
     .as_ref() .filter(|launch| \
     launch.policy_decision_timeout_ms.is_some()) .and_then(|launch| \
     network?.remote_policy_decider(launch.proxy.allow_local_binding));" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1544; end_line = 1555;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let windows_sandbox = request .native_windows() .map(|launch| \
     codex_sandboxing::WindowsSandboxSpawnRequest { permission_profile: \
     &launch.permission_profile, workspace_roots: \
     &request.windows_sandbox_workspace_roots, windows_sandbox_level: \
     launch.windows_sandbox_level, proxy_enforced: \
     request.has_network_proxy(), network_proxy_restricting_sid: \
     network_proxy_restricting_sid.as_deref(), proxy_settings_mode: \
     windows_sandbox_proxy_settings_mode, filesystem_overrides: \
     request.windows_sandbox_filesystem_overrides.as_ref(), });" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1843; end_line = 1846;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let candidate_process = store .processes .get(&process_id) \
     .map(|entry| Arc::clone(&entry.process));" };
  { source = "core/src/unified_exec/shell_snapshot.rs"; line = 81; end_line = 81;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let shell = \
     environment.shell.as_ref().unwrap_or(user_shell.as_ref());" };
]
