(*
   Completeness deepening round 66 (2026-12-26, tools line): body-level
   chained-receiver message-annotated extraction let bindings
   [let x = <recv>.method(..).expect(msg);] /
   [let x = <recv>?.context(msg)?;] /
   [let x = <place>.with_context(|| ..)?;]
   (111 of 410 occurrences; see
   codex_body_let_chained_message_extraction_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core).  This module bodies core 111 (core/tools 96, core/unified_exec 15)
   occurrences semantic 1:1, each occurrence a
   record of source, line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple]), receiver_kind ([method-call] / [try] /
   [field] / [place] / [macro-call] / [turbofish-call]), tail_kind
   ([expect] / [context] / [with_context]), context (what
   immediately precedes the binding), terminator ([semicolon]) and
   binding text verbatim with whitespace outside string literals
   collapsed (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap: OCaml binds a
   synchronously produced value and raises or returns a result
   explicitly; there is no [.expect(msg)] / anyhow [context]
   extraction convention; registered only, no replacement.
*)


open Codex_body_let_chained_message_extraction_semantics

let bodied_occurrences = 111

let all_occurrences : chained_message_extraction_let list = [
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 190; end_line = 192;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let call_id = fields .get(\"call_id\") \
      .expect(\"dispatch must identify the tool call\");"; };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 193; end_line = 195;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let uuid = call_id .strip_prefix(\"exec-\") \
      .expect(\"nested call ID must belong to code mode\");"; };
  { source = "core/src/tools/context_tests.rs"; line = 197; end_line = 200;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let text = output .body .to_text() \
      .expect(\"MCP output should serialize as text\");"; };
  { source = "core/src/tools/context_tests.rs"; line = 535; end_line = 538;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let text = output .body .to_text() \
      .expect(\"exec output should serialize as text\");"; };
  { source = "core/src/tools/context_tests.rs"; line = 586; end_line = 589;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let text = output .body .to_text() \
      .expect(\"exec output should serialize as text\");"; };
  { source = "core/src/tools/context_tests.rs"; line = 644; end_line = 647;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let text = output .body .to_text() \
      .expect(\"exec output should serialize as text\");"; };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 651; end_line = 653;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let second_metadata = second .executed_tool_call_metadata() \
      .expect(\"call remains when only its result metadata exceeds the budget\");"; };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 931; end_line = 934;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let calls = items[1] .executed_tool_call_metadata() \
      .and_then(|metadata| metadata.executed_tool_calls.as_ref()) \
      .expect(\"bounded nested calls must attach to their own output\");"; };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 956; end_line = 956;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let retained_cell = \
      state.cells.get(&cell_id).expect(\"late result binding\");"; };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 150; end_line = 154;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let body_id = capture .start_capture( None) .and_then(|call| \
      call.record(&result, |_| true)) .and_then(|pending| \
      pending.accept()) .expect(\"room for the Direct body\");"; };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 470; end_line = 470;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let canceled = pending.pop().expect(\"pending call\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 113; end_line = 119;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let event = consumer .push_delta( &step, \
      \"call-1\".to_string(), \
      \"*** Add File: hello.txt\\n+hello\", ) \
      .expect(\"progress event\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 144; end_line = 147;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let event = consumer .finish_update_on_complete() \
      .expect(\"finish parser\") .expect(\"progress event\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 177; end_line = 183;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let event = consumer .push_delta( &step, \
      \"call-1\".to_string(), \
      \"*** Add File: hello.txt\\n+hello\", ) \
      .expect(\"progress event\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 203; end_line = 209;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let first = consumer .push_delta( &step, \
      \"call-1\".to_string(), \
      \"*** Add File: hello.txt\\n+hello\", ) \
      .expect(\"first progress event\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 222; end_line = 224;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let second = consumer .push_delta(&step, \
      \"call-1\".to_string(), \"\\n+world\") \
      .expect(\"second progress event\");"; };
  { source = "core/src/tools/handlers/mcp.rs"; line = 922; end_line = 938;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let payload = handler .with_updated_hook_input( \
      &ToolInvocation { session: session.into(), step_context: \
      StepContext::for_test(Arc::clone(&turn)), \
      cancellation_token: \
      tokio_util::sync::CancellationToken::new(), tracker: \
      Arc::new(Mutex::new(TurnDiffTracker::new())), call_id: \
      \"call-mcp-rewrite-builtin-like\".into(), tool_name: \
      codex_tools::ToolName::namespaced(\"mcp__foo\", \
      \"exec_command\"), source: ToolCallSource::Direct, payload, \
      native_call: None, environments: Default::default(), }, \
      json!({ \"message\": \"rewritten\" }), ) \
      .expect(\"MCP rewrite should succeed\");"; };
  { source = "core/src/tools/handlers/mcp.rs"; line = 1074; end_line = 1079;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let first = handler .cached_code_mode_definitions( \
      CodeModeSchemaOptions::default(), \
      codex_code_mode::ToolCatalogFormat::Legacy, ) \
      .expect(\"MCP definitions should be cached\");"; };
  { source = "core/src/tools/handlers/mcp.rs"; line = 1092; end_line = 1097;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let second = handler .cached_code_mode_definitions( \
      CodeModeSchemaOptions::default(), \
      codex_code_mode::ToolCatalogFormat::Legacy, ) \
      .expect(\"MCP definitions should be cached\");"; };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 42; end_line = 42;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let resources = \
      value[\"resources\"].as_array().expect(\"resources array\");"; };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 103; end_line = 105;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let value = parse_arguments(r#\"{\"server\":\"figma\"}\"#) \
      .expect(\"parse json\") .expect(\"value present\");"; };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 11; end_line = 11;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let search_info = \
      handler.search_info().expect(\"MCP search info\");"; };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 46; end_line = 46;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let search_info = \
      handler.search_info().expect(\"MCP search info\");"; };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 67; end_line = 67;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let search_info = \
      handler.search_info().expect(\"MCP search info\");"; };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 93; end_line = 93;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let search_info = \
      handler.search_info().expect(\"MCP search info\");"; };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 115; end_line = 115;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let search_info = \
      handler.search_info().expect(\"MCP search info\");"; };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 35; end_line = 38;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let properties = parameters .properties .as_ref() \
      .expect(\"spawn_agent should use object params\");"; };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 140; end_line = 143;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let properties = parameters .properties .as_ref() \
      .expect(\"spawn_agent should use object params\");"; };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 195; end_line = 198;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let properties = parameters .properties .as_ref() \
      .expect(\"spawn_agent should use object params\");"; };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 234; end_line = 237;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let properties = parameters .properties .as_ref() \
      .expect(\"spawn_agent should use object params\");"; };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 260; end_line = 263;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let properties = parameters .properties .as_ref() \
      .expect(\"send_message should use object params\");"; };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 308; end_line = 311;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let properties = parameters .properties .as_ref() \
      .expect(\"followup_task should use object params\");"; };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 347; end_line = 350;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let properties = parameters .properties .as_ref() \
      .expect(\"wait_agent should use object params\");"; };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 385; end_line = 388;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let properties = parameters .properties .as_ref() \
      .expect(\"list_agents should use object params\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 381; end_line = 381;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let snapshot = \
      metrics.snapshot().expect(\"snapshot spawn metrics\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 382; end_line = 386;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let failure_metric = snapshot .scope_metrics() \
      .flat_map(opentelemetry_sdk::metrics::data::ScopeMetrics::metrics) .find(|metric| metric.name() == MULTI_AGENT_SPAWN_FAILURE_METRIC) .expect(\"spawn failure metric\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1026; end_line = 1031;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let agent_id = manager .captured_ops() .into_iter() \
      .map(|(thread_id, _)| thread_id) .find(|thread_id| \
      *thread_id != root.thread_id) \
      .expect(\"spawned agent should receive an op\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1598; end_line = 1602;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let worker = result .agents .iter() .find(|agent| \
      agent.agent_name == \"/root/worker\") \
      .expect(\"worker agent should be listed\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1784; end_line = 1790;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let agent_path = session .services .local_agent_runtime \
      .ensure_agent_known(agent_id) \
      .expect(\"worker metadata should exist\") .agent_path \
      .expect(\"worker path should exist\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3059; end_line = 3065;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let worker_path = session .services .local_agent_runtime \
      .ensure_agent_known(agent_id) .expect(\"worker metadata\") \
      .agent_path .expect(\"worker path\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3575; end_line = 3581;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let worker_path = session .services .local_agent_runtime \
      .ensure_agent_known(agent_id) .expect(\"worker metadata\") \
      .agent_path .expect(\"worker path\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3664; end_line = 3670;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let worker_path = session .services .local_agent_runtime \
      .ensure_agent_known(agent_id) .expect(\"worker metadata\") \
      .agent_path .expect(\"worker path\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3748; end_line = 3754;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let worker_b_path = session .services .local_agent_runtime \
      .ensure_agent_known(worker_b_id) \
      .expect(\"worker_b metadata\") .agent_path \
      .expect(\"worker_b path\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3838; end_line = 3844;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let worker_path = session .services .local_agent_runtime \
      .ensure_agent_known(agent_id) .expect(\"worker metadata\") \
      .agent_path .expect(\"worker path\");"; };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 469; end_line = 473;
    pattern_kind = "tuple"; receiver_kind = "macro-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (first_results, second_results) = tokio::try_join!( \
      first.search(\"Create events\", 1, select), \
      second.search(\"Create events\", 1, select), ) \
      .expect(\"both initial searches should succeed\");"; };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 194; end_line = 196;
    pattern_kind = "tuple"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (_, source_section) = description \
      .split_once(\"You have access to tools from the following sources:\\n\") .expect(\"tool search should retain its source introduction\");"; };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 197; end_line = 199;
    pattern_kind = "tuple"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (source_descriptions, _) = source_section \
      .split_once(\"\\nSome of the tools may not have been provided to you upfront\") .expect(\"tool search should retain its discovery instructions\");"; };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 206; end_line = 208;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let source = line .strip_prefix(\"- \") \
      .expect(\"each source should be a complete list item\");"; };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 128; end_line = 131;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let execution_command = resolved .shell \
      .derive_exec_args_with_path_prepends(&args.cmd, &path_dirs) \
      .expect(\"login shell should restore PATH\");"; };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 184; end_line = 187;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let command = resolved .shell \
      .derive_exec_args_with_path_prepends(&args.cmd, &[path_dir]) \
      .expect(\"the reported directory can be put on PATH\");"; };
  { source = "core/src/tools/handlers/view_image.rs"; line = 318; end_line = 323;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let mut current = turn .initial_environments \
      .turn_environments() .next() .cloned() \
      .expect(\"default local turn environment\");"; };
  { source = "core/src/tools/metadata_metrics_tests.rs"; line = 24; end_line = 24;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let snapshot = \
      metrics.snapshot().expect(\"metrics snapshot\");"; };
  { source = "core/src/tools/network_approval_tests.rs"; line = 855; end_line = 855;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let call = \
      attributed.owner_call.expect(\"registered execution\");"; };
  { source = "core/src/tools/parallel.rs"; line = 832; end_line = 832;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handler_ms = \
      timing.finish().expect(\"completed handler duration\");"; };
  { source = "core/src/tools/parallel.rs"; line = 917; end_line = 919;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let execution_gate_guard = execution_gate .try_write_owned() \
      .expect(\"execution gate should be available before dispatch starts\");"; };
  { source = "core/src/tools/router_tests.rs"; line = 228; end_line = 241;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let parallel_tool_name = [\"exec_command\"] .into_iter() \
      .find(|name| { router.tool_supports_parallel(&ToolCall { \
      tool_name: ToolName::plain(*name), call_id: \
      \"call-parallel-tool\".into(), payload: \
      ToolPayload::Function { arguments: \"{}\".to_string(), }, \
      encrypted_function_args: None, native_call: None, }) }) \
      .expect(\"test session should expose a parallel shell-like tool\");"; };
  { source = "core/src/tools/router_tests.rs"; line = 280; end_line = 283;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let call = step .tool_router .build_tool_call(&call_item)? \
      .expect(\"function_call should produce a tool call\");"; };
  { source = "core/src/tools/router_tests.rs"; line = 318; end_line = 321;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let call = step .tool_router .build_tool_call(&call_item)? \
      .expect(\"custom_tool_call should produce a tool call\");"; };
  { source = "core/src/tools/router_tests.rs"; line = 355; end_line = 358;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let function_call = step .tool_router \
      .build_tool_call(&function_call_item)? \
      .expect(\"function_call should produce a tool call\");"; };
  { source = "core/src/tools/router_tests.rs"; line = 369; end_line = 372;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let custom_call = step .tool_router \
      .build_tool_call(&custom_call_item)? \
      .expect(\"custom_tool_call should produce a tool call\");"; };
  { source = "core/src/tools/router_tests.rs"; line = 414; end_line = 426;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let call = router \
      .build_tool_call(&ResponseItem::FunctionCall { status: None, \
      encrypted_content: None, id: None, name: name.to_string(), \
      namespace: Some(previous.to_string()), arguments: \
      \"{}\".to_string(), encrypted_function_args: None, call_id: \
      \"call-resource\".to_string(), \
      internal_chat_message_metadata_passthrough: None, })? \
      .expect(\"function call\");"; };
  { source = "core/src/tools/router_tests.rs"; line = 729; end_line = 731;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let call = router .build_tool_call(&call_item)? \
      .expect(\"function_call should produce a tool call\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 581; end_line = 585;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) .env(\"TEST_ENV_SNAPSHOT\", \
      \"worktree\") .output() .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 627; end_line = 631;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) .envs(env) .output() \
      .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 668; end_line = 672;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) \
      .env(CODEX_PERMISSION_PROFILE_ENV_VAR, \"current-profile\") \
      .output() .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 740; end_line = 744;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) \
      .env(CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS_ENV_VAR, \"1\") \
      .output() .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 757; end_line = 761;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) \
      .env_remove(CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS_ENV_VAR) \
      .output() .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 804; end_line = 804;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = \
      process.output().expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 840; end_line = 848;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) .env(PROXY_ACTIVE_ENV_KEY, \"1\") \
      .env(\"PIP_PROXY\", \"http://127.0.0.1:4321\") \
      .env(\"HTTP_PROXY\", \"http://127.0.0.1:4321\") \
      .env(\"http_proxy\", \"http://127.0.0.1:4321\") \
      .env(\"GIT_SSH_COMMAND\", \"ssh -o ProxyCommand=fresh\") \
      .output() .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1486; end_line = 1490;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) .env(PROXY_GIT_SSH_COMMAND_ENV_KEY, \
      &fresh_command) .output() .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1528; end_line = 1532;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) .env(PROXY_GIT_SSH_COMMAND_ENV_KEY, \
      custom_command) .output() .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1571; end_line = 1575;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) \
      .env_remove(PROXY_GIT_SSH_COMMAND_ENV_KEY) .output() \
      .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1610; end_line = 1610;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let output = \
      command.output().expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1655; end_line = 1661;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) .env(\"HTTP_PROXY\", \
      \"http://user.proxy:8080\") .env_remove(\"PIP_PROXY\") \
      .env_remove(PROXY_ACTIVE_ENV_KEY) .output() \
      .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1694; end_line = 1697;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) .output() \
      .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1728; end_line = 1732;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) .env(\"PATH\", \"/worktree/bin\") \
      .output() .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1852; end_line = 1856;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) .env(\"OPENAI_API_KEY\", \
      \"super-secret-value\") .output() \
      .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1893; end_line = 1897;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(&rewritten[0]) \
      .args(&rewritten[1..]) \
      .env_remove(\"CODEX_TEST_UNSET_OVERRIDE\") .output() \
      .expect(\"run rewritten command\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1908; end_line = 1917;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let unset_output = Command::new(\"/bin/bash\") .args([ \
      \"-c\", &format!( \
      \"unset OPENAI_API_KEY\\n{restore}\\nprintf '%s|%s' \\\"${{OPENAI_API_KEY-unset}}\\\" \\\"${{{copy_key}-unset}}\\\"\" ), ]) .env(&copy_key, \"dummy-openai-key\") .output() .expect(\"run unset credential probe\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1924; end_line = 1933;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let empty_output = Command::new(\"/bin/bash\") .args([ \
      \"-c\", &format!( \
      \"OPENAI_API_KEY=\\n{restore}\\nprintf '%s|%s' \\\"$OPENAI_API_KEY\\\" \\\"${{{copy_key}-unset}}\\\"\" ), ]) .env(&copy_key, \"dummy-openai-key\") .output() .expect(\"run empty credential probe\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1940; end_line = 1949;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let unchanged_output = Command::new(\"/bin/bash\") .args([ \
      \"-c\", &format!( \
      \"readonly OPENAI_API_KEY=dummy-openai-key\\n{restore}\\nprintf '%s|%s' \\\"$OPENAI_API_KEY\\\" \\\"${{{copy_key}-unset}}\\\"\" ), ]) .env(&copy_key, \"dummy-openai-key\") .output() .expect(\"run unchanged readonly credential probe\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1959; end_line = 1968;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let xtrace_output = Command::new(\"/bin/bash\") .args([ \
      \"-c\", &format!( \
      \"OPENAI_API_KEY=real-openai-key\\nset -x\\n{restore}\\nset +x\\nprintf '%s|%s' \\\"$OPENAI_API_KEY\\\" \\\"${{{copy_key}-unset}}\\\"\" ), ]) .env(&copy_key, \"dummy-openai-key\") .output() .expect(\"run xtrace credential probe\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1982; end_line = 1991;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let readonly_empty_output = Command::new(\"/bin/bash\") \
      .args([ \"-c\", &format!( \
      \"readonly OPENAI_API_KEY=\\n{unset_restore}\\nprintf '%s|%s' \\\"$OPENAI_API_KEY\\\" \\\"${{{unset_marker_key}-unset}}\\\"\" ), ]) .env(&unset_marker_key, \"1\") .output() .expect(\"run readonly empty credential probe\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 2001; end_line = 2008;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = Command::new(\"/bin/bash\") .args([ \"-c\", \
      &format!(\"readonly OPENAI_API_KEY=real-openai-key\\n{restore}\\nprintf should-not-run\"), ]) .env(copy_key, \"dummy-openai-key\") .output() .expect(\"run readonly credential probe\");"; };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 341; end_line = 344;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let overrides = request \
      .windows_sandbox_filesystem_overrides .as_ref() \
      .expect(\"elevated Windows sandbox should preserve deny-read overrides\");"; };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 466; end_line = 466;
    pattern_kind = "mut-ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut expected_context = \
      request.exec_server_sandbox.expect(\"sandbox context\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 631; end_line = 633;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let info = router .tool_namespaces_info() \
      .expect(\"requested tool metadata\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 965; end_line = 970;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let environment_id_description = parameters .properties \
      .as_ref() .and_then(|properties| \
      properties.get(\"environment_id\")) .and_then(|schema| \
      schema.description.as_deref()) \
      .expect(\"environment_id description should be present\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2009; end_line = 2011;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let namespace = namespaces .get(\"mcp__registry\") \
      .expect(\"MCP namespace should be included\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2159; end_line = 2159;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let error = \
      result.err().expect(\"mixed namespace ownership should fail\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2397; end_line = 2405;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let error = super::finalize_tool_router( \
      step_context.turn.as_ref(), step_context.turn.model_info(), \
      registry, hosted_specs, &Default::default(), ) .err() \
      .expect(\"strict tool collision should fail tool planning\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2580; end_line = 2583;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool_namespaces = plan .tool_namespaces_info .as_ref() \
      .expect(\"opted-in Responses Lite plan should contain the supported tools\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3262; end_line = 3266;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let properties = spawn_agent .parameters .properties \
      .as_ref() .expect(\"spawn_agent should use object params\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3325; end_line = 3329;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let spawn_agent_properties = spawn_agent .parameters \
      .properties .as_ref() \
      .expect(\"spawn_agent should use object params\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3382; end_line = 3386;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let properties = tool .parameters .properties .as_ref() \
      .expect(\"tool should use object params\");"; };
  { source = "core/src/tools/user_messaging_tests.rs"; line = 67; end_line = 67;
    pattern_kind = "tuple"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (namespace, action) = \
      name.rsplit_once(\"__\").expect(\"namespaced MCP tool\");"; };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 324; end_line = 324;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let event = \
      rx_event.try_recv().expect(\"receive final output delta\");"; };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 353; end_line = 353;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let process_id = \
      open_shell.process_id.expect(\"expected process_id\");"; };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 405; end_line = 405;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session_a = \
      shell_a.process_id.expect(\"expected process id\");"; };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 500; end_line = 500;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let process_id = \
      opened.process_id.expect(\"running terminal\");"; };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 547; end_line = 547;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let process_id = \
      open_shell.process_id.expect(\"expected process id\");"; };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 637; end_line = 637;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let process_id = \
      open_shell.process_id.expect(\"expected process id\");"; };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 734; end_line = 737;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let entry = store .processes .get_mut(&process_id) \
      .expect(\"process should remain stored until initial response returns\");"; };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1036; end_line = 1036;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let process_id = \
      opened.process_id.expect(\"running terminal\");"; };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1206; end_line = 1206;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let process_id = \
      opened.process_id.expect(\"running terminal\");"; };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 520; end_line = 522;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let remote = environments .resolve_env( None) \
      .expect(\"remote environment\");"; };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 525; end_line = 550;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let approval = begin_network_approval( &session, &turn, \
      &environments, true, Some(NetworkApprovalSpec { network: \
      None, environment_id: remote_id.to_string(), tool_name: \
      ToolName::plain(\"exec_command\"), command: \"pwd\".into(), \
      trigger: GuardianNetworkAccessTrigger { call_id: \
      \"exec\".into(), tool_name: \"exec_command\".into(), \
      command: vec![\"pwd\".into()], cwd: remote.cwd().clone(), \
      sandbox_permissions: \
      crate::sandboxing::SandboxPermissions::UseDefault, \
      additional_permissions: None, justification: None, tty: \
      None, }, permission_profile: \
      remote.permission_profile().clone(), network_policy: \
      remote.config().network_policy.clone(), }), ) \
      .expect(\"build network proxy\") \
      .expect(\"network approval\");"; };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 551; end_line = 554;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let callback = approval .execution_proxy() \
      .remote_policy_decider( true) \
      .expect(\"remote policy callback\");"; };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 607; end_line = 610;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let environment = turn .initial_environments .resolve_env( \
      None) .expect(\"default environment\");"; };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 756; end_line = 759;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let environment = turn .initial_environments .resolve_env( \
      None) .expect(\"default environment\");"; };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 760; end_line = 768;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prepared = ParsedExecCommand::parse( \
      r#\"{\"cmd\":\"echo before\"}\"#, &session, \
      &context.step_context, environment, ) \
      .expect(\"parse command\") \
      .prepare(ExecCommandLifetime::Interactive) \
      .expect(\"prepare command\");"; }
]
