(*
   Completeness deepening round 68 (2026-12-26, tools line): body-level
   plain-identifier-receiver argument-carrying method-call let
   bindings [let x = recv.method(<args>);] with at least one
   argument (144 of 496 occurrences; see
   codex_body_let_ident_receiver_method_call_semantics for the
   census definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies core 144 (core/tools 137, core/unified_exec 7)
   occurrences semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments
   dropped where collapsing would let them swallow code), in
   source order.  ococ overlap: OCaml method calls go through
   objects ([recv#method arg]) or module functions; there is no
   Rust dot-method receiver surface to reuse; registered only,
   no replacement.
*)

open Codex_body_let_ident_receiver_method_call_semantics

let bodied_occurrences = 144

let all_occurrences : ident_receiver_method_call_let list = [
  { source = "core/src/tools/approvals_tests.rs"; line = 159; end_line = 159;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prompt = session.request_user_approval(&action, &context, \
      None);"; };
  { source = "core/src/tools/approvals_tests.rs"; line = 160; end_line = 160;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let approval = session.request_reviewer_approval(&action, \
      &context, prompt);"; };
  { source = "core/src/tools/approvals_tests.rs"; line = 233; end_line = 233;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prompt = session.request_user_approval(&action, &context, \
      None);"; };
  { source = "core/src/tools/approvals_tests.rs"; line = 268; end_line = 271;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let expected_cwd = uri.map_or_else( || \
      PathUri::from_abs_path(&local_cwd), |uri| \
      PathUri::parse(uri).unwrap(), );"; };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 193; end_line = 193;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let gate = dispatch_gates.remove(cell_id);"; };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 294; end_line = 298;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let dispatch_gate = track_completeness.then(|| { dispatch_gates \
      .lock() .unwrap_or_else(std::sync::PoisonError::into_inner) });"; };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 220; end_line = 229;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut callback = delegate.invoke_tool( CodeModeNestedToolCall { \
      cell_id: cell_id.clone(), runtime_tool_call_id: \
      \"call-a\".to_string(), tool_name: \
      codex_tools::ToolName::plain(\"test-tool\"), tool_kind: \
      codex_code_mode::CodeModeToolKind::Function, input: None, }, \
      cancellation_token.clone(), );"; };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 286; end_line = 286;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let start = broker.mark_cell_ready_for_dispatch(&id, None);"; };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 299; end_line = 299;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pending = broker.mark_cell_ready_for_dispatch(&next, None);"; };
  { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 96; end_line = 96;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let instructions = marker.repeat(56_000);"; };
  { source = "core/src/tools/code_mode/mod.rs"; line = 435; end_line = 444;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = tool_runtime.handle_tool_call_with_source( \
      step_context, call, ToolCallSource::CodeMode { cell_id: \
      cell_id.to_string(), runtime_tool_call_id, }, cancellation_token, \
      Arc::default(), );"; };
  { source = "core/src/tools/code_mode/mod.rs"; line = 541; end_line = 541;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let step_context = step_context.with_tool_router_for_test(router);"; };
  { source = "core/src/tools/code_mode/output_tests.rs"; line = 57; end_line = 57;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let response = output.to_response_item(\"call\", &payload);"; };
  { source = "core/src/tools/context_tests.rs"; line = 68; end_line = 70;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = output.code_mode_result(&ToolPayload::Function { \
      arguments: \"{}\".to_string(), });"; };
  { source = "core/src/tools/context_tests.rs"; line = 110; end_line = 115;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = output.to_response_item( \"mcp-call-1\", \
      &ToolPayload::Function { arguments: \"{}\".to_string(), }, );"; };
  { source = "core/src/tools/context_tests.rs"; line = 186; end_line = 191;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = output.to_response_item( \"mcp-call-large\", \
      &ToolPayload::Function { arguments: \"{}\".to_string(), }, );"; };
  { source = "core/src/tools/context_tests.rs"; line = 299; end_line = 304;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = output.to_response_item( \"mcp-call-2\", \
      &ToolPayload::Function { arguments: \"{}\".to_string(), }, );"; };
  { source = "core/src/tools/context_tests.rs"; line = 366; end_line = 366;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = output.code_mode_result(&payload);"; };
  { source = "core/src/tools/context_tests.rs"; line = 529; end_line = 529;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = output.to_response_item(\"call-42\", &payload);"; };
  { source = "core/src/tools/context_tests.rs"; line = 632; end_line = 632;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = output.to_response_item(\"call-omitted\", \
      &payload);"; };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 636; end_line = 636;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let include_general_metadata = \
      features.enabled(Feature::ExecutedToolCallMetadata);"; };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 731; end_line = 731;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let available = \
      MAX_RETAINED_DIRECT_METADATA_BYTES.saturating_sub(retained);"; };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 1019; end_line = 1019;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let unique_origin = state.observe_cell_origin(output_call_id);"; };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 269; end_line = 280;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let matches_retry = retained.is_none_or(|retained| { retry_cache \
      .get(&key) .filter(|_| !retained.result_metadata_updated) \
      .is_none_or(|cached| { cached.len() == retained.calls.len() && \
      cached.iter().zip(&retained.calls).all(|(cached, current)| { \
      cached.name == current.name && cached.arguments() == \
      current.arguments() }) }) });"; };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 331; end_line = 331;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut complete = retained.is_some_and(|retained| \
      retained.complete);"; };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 281; end_line = 281;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let saved = recorder.scope_request_metadata_for_reuse(&mut items);"; };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 345; end_line = 345;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let saved = recorder.scope_request_metadata_for_reuse(&mut items);"; };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 782; end_line = 782;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prepared = calls.prepare_direct_call(&call, \
      &ToolCallSource::Direct, &step);"; };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 812; end_line = 812;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let prepared = calls.prepare_direct_call(&call, \
      &ToolCallSource::Direct, &step);"; };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1625; end_line = 1625;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bodies = capture.for_input(&history, \
      &turn.auth_manager.as_ref().unwrap().auth_owner());"; };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 547; end_line = 547;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox = turn_environment.sandbox_context(grants);"; };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 629; end_line = 629;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox = turn_environment.sandbox_context( None);"; };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 641; end_line = 641;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let sandbox_context = turn_environment.sandbox_context( None);"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 275; end_line = 275;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let nested = cwd_path.join(\"nested\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 355; end_line = 355;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let file_path = cwd.join(\"protected.txt\");"; };
  { source = "core/src/tools/handlers/mcp.rs"; line = 170; end_line = 170;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let namespace = namespace.trim_end_matches('_');"; };
  { source = "core/src/tools/handlers/mcp.rs"; line = 434; end_line = 445;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (cached_options, definitions) = cache.get_or_init(|| { let mut \
      definitions = codex_tools::collect_code_mode_tool_definitions( \
      std::iter::once(self.definition.spec.as_ref()), schema_options, \
      format, ); for definition in &mut definitions { \
      definition.input_schema = None; definition.output_schema = None; } \
      (schema_options, definitions) });"; };
  { source = "core/src/tools/handlers/mcp.rs"; line = 584; end_line = 584;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let next_image_bytes = \
      captured_image_bytes.saturating_add(image_bytes);"; };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 81; end_line = 81;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment_id = environment_id.filter(|_| multi_environment);"; };
  { source = "core/src/tools/handlers/mcp_resource/list_mcp_resource_templates.rs"; line = 78; end_line = 78;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let target = args.target(&step_context);"; };
  { source = "core/src/tools/handlers/mcp_resource/list_mcp_resources.rs"; line = 74; end_line = 74;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let target = args.target(&step_context);"; };
  { source = "core/src/tools/handlers/mod.rs"; line = 342; end_line = 342;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox_context = environment.sandbox_context( None);"; };
  { source = "core/src/tools/handlers/mod.rs"; line = 356; end_line = 356;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let effective_permissions = \
      preapproved_permissions.or(effective_permissions);"; };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 51; end_line = 51;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let receiver_agent = \
      local_agent_control.get_agent_metadata(agent_id);"; };
  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 66; end_line = 66;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let receiver_agent = \
      local_agent_control.get_agent_metadata(receiver_thread_id);"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 213; end_line = 218;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let response = output.to_response_item( \"call-1\", \
      &ToolPayload::Function { arguments: \"{}\".to_string(), }, );"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1581; end_line = 1581;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let code_mode_result = \
      output.code_mode_result(&function_payload(json!({})));"; };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 48; end_line = 49;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let sandbox_context = turn_environment.sandbox_context( None);"; };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 461; end_line = 461;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = cache.get_or_build(&registry, \
      ToolSearchSourceListing::Include);"; };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 462; end_line = 462;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = cache.get_or_build(&registry, \
      ToolSearchSourceListing::Include);"; };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 476; end_line = 476;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let without_sources = cache.get_or_build(&registry, \
      ToolSearchSourceListing::Omit);"; };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 483; end_line = 483;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let replacement = cache.get_or_build(&replacement_registry, \
      ToolSearchSourceListing::Omit);"; };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 489; end_line = 489;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prefixed = cache.get_or_build(&registry, \
      ToolSearchSourceListing::Include);"; };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 490; end_line = 490;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reused = cache.get_or_build(&registry, \
      ToolSearchSourceListing::Include);"; };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 512; end_line = 512;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cleared = cache.get_or_build(&registry, \
      ToolSearchSourceListing::Include);"; };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 526; end_line = 526;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let disabled = cache.get_or_build(&disabled_registry, \
      ToolSearchSourceListing::Omit);"; };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 592; end_line = 592;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = cache.get_or_build(&first_registry, \
      ToolSearchSourceListing::Include);"; };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 601; end_line = 601;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let equivalent = cache.get_or_build(&equivalent_registry, \
      ToolSearchSourceListing::Include);"; };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 611; end_line = 611;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refreshed = cache.get_or_build(&refreshed_registry, \
      ToolSearchSourceListing::Include);"; };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 55; end_line = 56;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut description_budget = \
      MAX_TOOL_SEARCH_SOURCE_DESCRIPTION_BYTES.saturating_sub(reserved_name_bytes);"; };
  { source = "core/src/tools/handlers/unified_exec.rs"; line = 141; end_line = 141;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool_use_id = result.post_tool_use_id(&invocation.call_id);"; };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 288; end_line = 289;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox_context = turn_environment.sandbox_context( None);"; };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 104; end_line = 104;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rg = directory.join(\"rg\");"; };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 107; end_line = 107;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let rg = path_dir.join(\"rg\");"; };
  { source = "core/src/tools/handlers/view_image.rs"; line = 154; end_line = 154;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox = turn_environment.sandbox_context( None);"; };
  { source = "core/src/tools/handlers/view_image.rs"; line = 390; end_line = 390;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let image_path = image_cwd.join(\"image.png\");"; };
  { source = "core/src/tools/handlers/view_image.rs"; line = 471; end_line = 471;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let image_path = image_cwd.join(\"image.png\");"; };
  { source = "core/src/tools/handlers/view_image.rs"; line = 505; end_line = 505;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let image_path = image_cwd.join(\"not-an-image.txt\");"; };
  { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 56; end_line = 57;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let id_override = id_only_context.then_some(\"The ID of an \
      environment whose status is `starting`.\");"; };
  { source = "core/src/tools/metadata_metrics.rs"; line = 29; end_line = 29;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shed = before.saturating_sub(after);"; };
  { source = "core/src/tools/network_approval.rs"; line = 941; end_line = 953;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let user_prompt = pending_owner.review_user_prompt( &session, \
      &turn_context, owner_call .as_ref() .map(|call| \
      call.trigger.call_id.as_str()), &policy_denial_message, \
      session.request_user_approval( &action, &approval_context, None, \
      ), );"; };
  { source = "core/src/tools/network_approval.rs"; line = 954; end_line = 955;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let approval = session.request_approval_with_user_prompt(&action, \
      &approval_context, user_prompt);"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 103; end_line = 103;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decision = \
      service.handle_inline_policy_request(Arc::clone(&session), \
      request.clone());"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 308; end_line = 308;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first, first_is_owner) = \
      service.get_or_create_pending_approval(key.clone());"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 309; end_line = 309;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (second, second_is_owner) = \
      service.get_or_create_pending_approval(key);"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 330; end_line = 331;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first, first_is_owner) = \
      service.get_or_create_pending_approval(pending_key(first_host, \
      \"turn-1\", \"execution-1\"));"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 332; end_line = 333;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (second, second_is_owner) = \
      service.get_or_create_pending_approval(pending_key(second_host, \
      \"turn-1\", \"execution-1\"));"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 354; end_line = 355;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first, first_is_owner) = \
      service.get_or_create_pending_approval(pending_key(first_host, \
      \"turn-1\", \"execution-1\"));"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 356; end_line = 357;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (second, second_is_owner) = \
      service.get_or_create_pending_approval(pending_key(second_host, \
      \"turn-1\", \"execution-1\"));"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 374; end_line = 375;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first, first_is_owner) = \
      service.get_or_create_pending_approval(pending_key(host.clone(), \
      \"turn-1\", \"execution-1\"));"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 376; end_line = 377;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (second, second_is_owner) = \
      service.get_or_create_pending_approval(pending_key(host.clone(), \
      \"turn-1\", \"execution-2\"));"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 378; end_line = 379;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (third, third_is_owner) = \
      service.get_or_create_pending_approval(pending_key(host, \
      \"turn-2\", \"execution-1\"));"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 514; end_line = 514;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decision = source.session_host_decision(&key);"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 515; end_line = 515;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = source.sync_session_approved_hosts_to(&target);"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 550; end_line = 550;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (pending, _) = \
      service.get_or_create_pending_approval(key.clone());"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 604; end_line = 604;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (pending, is_owner) = \
      service.get_or_create_pending_approval(key.clone());"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 638; end_line = 638;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (replacement, is_owner) = \
      service.get_or_create_pending_approval(key.clone());"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 660; end_line = 660;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (current, is_owner) = \
      service.get_or_create_pending_approval(key);"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 683; end_line = 683;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (pending, is_owner) = \
      service.get_or_create_pending_approval(key.clone());"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 702; end_line = 702;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (pending, is_owner) = \
      service.get_or_create_pending_approval(key.clone());"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 782; end_line = 802;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registration = service.register_call(ActiveNetworkApprovalCall \
      { registration_id: registration_id.to_string(), turn_id: \
      \"turn-1\".to_string(), root_turn_id: None, tool_name: \
      ToolName::plain(\"exec_command\"), trigger: \
      GuardianNetworkAccessTrigger { call_id: \
      registration_id.to_string(), tool_name: \
      \"exec_command\".to_string(), command: vec![\"curl\".to_string(), \
      \"https://example.com\".to_string()], cwd: \
      PathUri::from_abs_path(&test_path_buf(\"/tmp\").abs()), \
      sandbox_permissions: SandboxPermissions::UseDefault, \
      additional_permissions: None, justification: None, tty: None, }, \
      command: \"curl https://example.com\".to_string(), environment_id: \
      \"local\".to_string(), permission_profile: \
      PermissionProfile::workspace_write(), environments: \
      TurnEnvironmentSnapshot::default(), cancellation_token: \
      cancellation_token.clone(), });"; };
  { source = "core/src/tools/orchestrator.rs"; line = 130; end_line = 130;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment = tool.turn_environment(req);"; };
  { source = "core/src/tools/orchestrator.rs"; line = 138; end_line = 143;
    pattern_kind = "ident";
    context = "after-close-bracket"; terminator = "semicolon";
    text = "let sandbox_manager = \
      sandbox_manager.with_allowed_symlinked_codex_home( environment \
      .environment() .local_runtime_paths() .and_then(|paths| \
      paths.allowed_symlinked_codex_home.clone()), );"; };
  { source = "core/src/tools/orchestrator.rs"; line = 147; end_line = 147;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let executor_managed_process_sandbox = \
      tool.uses_executor_managed_process_sandbox(req);"; };
  { source = "core/src/tools/orchestrator.rs"; line = 212; end_line = 213;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let has_denied_reads = file_system_sandbox_policy \
      .has_denied_read_restrictions_for_convention(environment.executor_path_convention());"; };
  { source = "core/src/tools/orchestrator.rs"; line = 223; end_line = 223;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let context = environment.sandbox_context( None);"; };
  { source = "core/src/tools/orchestrator.rs"; line = 226; end_line = 226;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let file_system = baseline.for_approved_command(&policy_context);"; };
  { source = "core/src/tools/orchestrator.rs"; line = 263; end_line = 263;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let network_approval_spec = tool.network_approval_spec(req, \
      tool_ctx);"; };
  { source = "core/src/tools/orchestrator.rs"; line = 295; end_line = 299;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy_requires_sandbox = sandbox_manager.should_sandbox( \
      initial_permissions, sandbox_preference, managed_network_active, \
      );"; };
  { source = "core/src/tools/orchestrator.rs"; line = 318; end_line = 323;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let available = sandbox_manager.select_initial( \
      initial_permissions, sandbox_preference, windows_sandbox_type, \
      managed_network_active, );"; };
  { source = "core/src/tools/orchestrator.rs"; line = 507; end_line = 507;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let network_approval_spec = tool.network_approval_spec(req, \
      tool_ctx);"; };
  { source = "core/src/tools/parallel.rs"; line = 92; end_line = 92;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let trusted = registered_tool.is_some_and(|tool| tool.is_trusted);"; };
  { source = "core/src/tools/parallel.rs"; line = 153; end_line = 153;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recorded_call = recorder.prepare_direct_call(&call, &source, \
      &self.step_context);"; };
  { source = "core/src/tools/parallel.rs"; line = 165; end_line = 166;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut recorded_call = recorded_call.filter(|(_, recording)| \
      recording.strong_count() > 0);"; };
  { source = "core/src/tools/parallel.rs"; line = 220; end_line = 220;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let supports_parallel = router.tool_supports_parallel(&call);"; };
  { source = "core/src/tools/parallel.rs"; line = 619; end_line = 622;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dispatch_duration_ms = execution_started_at.map_or_else( || \
      total_duration_ms, |execution_started_at| \
      duration_ms(execution_started_at.duration_since(started_at)), );"; };
  { source = "core/src/tools/parallel.rs"; line = 623; end_line = 625;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handler_duration_ms = execution_started_at.map_or(Some(0), \
      |execution_started_at| { \
      duration_ms(completed_at.duration_since(execution_started_at)) });"; };
  { source = "core/src/tools/parallel.rs"; line = 911; end_line = 911;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let step_context = step_context.with_tool_router_for_test(router);"; };
  { source = "core/src/tools/parallel.rs"; line = 1130; end_line = 1130;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let step_context = step_context.with_tool_router_for_test(router);"; };
  { source = "core/src/tools/parallel.rs"; line = 1161; end_line = 1161;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let held = runtime.handle_tool_call(held_call, \
      CancellationToken::new());"; };
  { source = "core/src/tools/parallel.rs"; line = 1175; end_line = 1175;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let queued = queued_runtime.handle_tool_call(queued_call, \
      CancellationToken::new());"; };
  { source = "core/src/tools/registry.rs"; line = 888; end_line = 888;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let telemetry_tags = tool.telemetry_tags(&invocation);"; };
  { source = "core/src/tools/registry_tests.rs"; line = 253; end_line = 253;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plain = registry.tool(&plain_name);"; };
  { source = "core/src/tools/registry_tests.rs"; line = 254; end_line = 257;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let default_namespaced = \
      registry.tool(&codex_tools::ToolName::namespaced( \
      DEFAULT_FUNCTION_NAMESPACE, tool_name, ));"; };
  { source = "core/src/tools/registry_tests.rs"; line = 258; end_line = 258;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let empty_namespaced = \
      registry.tool(&codex_tools::ToolName::namespaced(\"\", \
      tool_name));"; };
  { source = "core/src/tools/registry_tests.rs"; line = 259; end_line = 259;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let namespaced = registry.tool(&namespaced_name);"; };
  { source = "core/src/tools/registry_tests.rs"; line = 260; end_line = 263;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let missing_namespaced = \
      registry.tool(&codex_tools::ToolName::namespaced( \
      \"mcp__codex_apps__calendar\", tool_name, ));"; };
  { source = "core/src/tools/registry_tests.rs"; line = 1503; end_line = 1522;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completion = runtime.handle_tool_call_with_source( step, \
      crate::tools::router::ToolCall { tool_name: \
      codex_tools::ToolName::plain(\"exec_command\"), call_id: \
      call_id.into(), payload: ToolPayload::Function { arguments: \
      serde_json::json!({ \"cmd\": format!(\"apply_patch \
      <<'PATCH'\\n{patch}\\nPATCH\"), \"workdir\": workspace.path(), \
      \"login\": false, }) .to_string(), }, encrypted_function_args: \
      None, native_call: None, }, ToolCallSource::Direct, token.clone(), \
      Arc::clone(&state), );"; };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 99; end_line = 99;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let approval_action = request.approval_action(\"call-1\");"; };
  { source = "core/src/tools/runtimes/mod.rs"; line = 237; end_line = 237;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let bash_env = env.remove(\"BASH_ENV\");"; };
  { source = "core/src/tools/runtimes/mod.rs"; line = 473; end_line = 474;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime_path_prepend_exports = \
      runtime_path_prepends.shell_exports_after_snapshot(explicit_env_overrides);"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 913; end_line = 913;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = snapshot_dir.join(\"snapshot.sh\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1351; end_line = 1351;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let system_startup_zsh = system_startup_dir.join(\"zsh\");"; };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 242; end_line = 245;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let managed_network = \
      attempt.network_proxy(managed_network_for_sandbox_permissions( \
      req.network.as_ref(), launch_sandbox_permissions, ));"; };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 412; end_line = 412;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let broker = network.credential_broker_environment(&env);"; };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 509; end_line = 510;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let exports = \
      runtime_path_prepends.shell_exports_after_snapshot(&explicit_env_overrides);"; };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 267; end_line = 267;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let denied_path = cwd.join(\"blocked\");"; };
  { source = "core/src/tools/spec_plan.rs"; line = 1373; end_line = 1373;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec_definitions = incremental_exec_enabled.then(|| \
      Arc::new(exec_definitions));"; };
  { source = "core/src/tools/spec_plan.rs"; line = 1671; end_line = 1671;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exposure = context.exposure_when_discoverable(registry, \
      &handler.tool_name());"; };
  { source = "core/src/tools/spec_plan.rs"; line = 1748; end_line = 1748;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exposure = context.exposure_when_discoverable(registry, \
      &code_mode.tool_name());"; };
  { source = "core/src/tools/spec_plan.rs"; line = 1765; end_line = 1765;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exposure = context.exposure_when_discoverable(registry, \
      &handler.tool_name());"; };
  { source = "core/src/tools/spec_plan.rs"; line = 1801; end_line = 1801;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let current_time_reminder_enabled = \
      features.enabled(Feature::CurrentTimeReminder);"; };
  { source = "core/src/tools/spec_plan.rs"; line = 1910; end_line = 1910;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let catalog = \
      model_messages.multi_agent_tool_description_override(tool_name);"; };
  { source = "core/src/tools/spec_plan.rs"; line = 2180; end_line = 2180;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handler = tool_search_handler_cache.get_or_build(registry, \
      source_listing);"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 869; end_line = 874;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let wait_for_environment_tool_config = config_present.then(|| { \
      Arc::new(WaitForEnvironmentToolConfig { tool_description: \
      TOOL_DESCRIPTION.to_string(), environment_id_description: \
      ENVIRONMENT_ID_DESCRIPTION.to_string(), }) });"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2907; end_line = 2907;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request_spec = plan.visible_spec(\"request_plugin_install\");"; };
  { source = "core/src/tools/tool_namespaces_info.rs"; line = 76; end_line = 76;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let direct = direct_functions.contains(&(namespace_name, \
      function_name));"; };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 247; end_line = 247;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let space = MAX_BYTES.saturating_sub(pending.len());"; };
  { source = "core/src/unified_exec/process_manager.rs"; line = 631; end_line = 631;
    pattern_kind = "mut-ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut publication = publication.filter(|_| \
      attribution_interrupted);"; };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1718; end_line = 1718;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let remaining = \
      deadline.saturating_duration_since(Instant::now());"; };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1727; end_line = 1727;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let close_wait_remaining = \
      close_wait_deadline.saturating_duration_since(now);"; };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1797; end_line = 1797;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let drain_deadline = deadline.max(Instant::now() + \
      POST_EXIT_CLOSE_WAIT_CAP);"; };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 560; end_line = 562;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let observer = register_shared_listener.then(|| { \
      build_blocked_request_observer(Arc::clone(&session.services.network_approval)) \
      });"; };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 59; end_line = 59;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut sandbox = \
      environment.sandbox_context(additional_permissions);"; };
]
