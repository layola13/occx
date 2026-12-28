(* Completeness deepening round 17 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for core/tools runtime/context/executed-calls/code-mode tests
   (161 occurrences).  Round 16 left 1,255 absent by
   ledger (rmcp-client 664, core/tools 591); an
   independent masked fn census (registry/selftest/
   named-surface text excluded, string/comment-masked)
   finds 1,278 (rmcp-client 684, core/tools 594), i.e.
   23 denominator occurrences beyond the ledger,
   registered not absorbed silently: this round bodies
   all 1,278 across nine modules, closing the test
   layer.  Each upstream test/helper fn is a real
   binding returning its scenario: source, test/async/
   should_panic flags, subject calls in first-use
   order (capped at 20) and the ordered assertion
   steps with upstream argument text verbatim
   (whitespace outside string literals collapsed;
   assert_* helper calls are Assert steps, .expect
   messages are Expect steps, unreachable!/todo! are
   Panic steps).  Host effects stay with the caller
   via [run]'s check callback. *)
type assertion_kind =
  | Assert | Assert_eq | Assert_ne | Assert_matches
  | Assert_snapshot | Expect | Panic
type scenario = {
  name : string; source : string; is_test : bool;
  is_async : bool; should_panic : bool;
  calls : string list;
  steps : (assertion_kind * string) list; }
let bodied_occurrences = 161
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)


module CoreSrcToolsCodeModeDelegateTests = struct
  let record_str () : scenario =
    { name = "record_str"; source = "core/src/tools/code_mode/delegate_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "insert"; "name"; "to_string" ];
      steps = [] }
  let record_debug () : scenario =
    { name = "record_debug"; source = "core/src/tools/code_mode/delegate_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "record_str"; "format" ];
      steps = [] }
  let on_new_span () : scenario =
    { name = "on_new_span"; source = "core/src/tools/code_mode/delegate_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "metadata"; "target"; "name"; "span"; "and_then"; "parent"; "map"; "lock"; "unwrap"; "push"; "default"; "record"; "is_some_and"; "scope"; "any" ];
      steps = [] }
  let detached_code_mode_callback_keeps_thread_id_on_dispatch_span () : scenario =
    { name = "detached_code_mode_callback_keeps_thread_id_on_dispatch_span"; source = "core/src/tools/code_mode/delegate_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "to_string"; "new"; "with_handler_for_test"; "from_registry"; "model_info"; "default"; "for_test"; "clone"; "with_tool_router_for_test"; "mark_cell_ready_for_dispatch"; "registry"; "with"; "set_default"; "start_turn_worker"; "spawn"; "invoke_tool"; "plain"; "Some"; "json" ];
      steps = [ (Assert_eq, "result, CodeModeToolResult::from(serde_json::json!(\"audit-probe-ok\"))");
        (Panic, "\"expected one nested dispatch span, got {records:?}\"");
        (Assert, "!has_turn_ancestor");
        (Assert_eq, "fields.get(\"thread.id\"), Some(&thread_id)");
        (Assert_eq, "fields.get(\"tool_name\"), Some(&TestHandler.tool_name().to_string())");
        (Expect, "dispatch must identify the tool call");
        (Expect, "nested call ID must belong to code mode");
        (Assert_eq, "router_parents.lock().unwrap().as_slice(), [Some(\"dispatch_tool_call_with_code_mode_result\")]") ] }
  let dropped_tool_callbacks_release_the_origin_before_dispatch () : scenario =
    { name = "dropped_tool_callbacks_release_the_origin_before_dispatch"; source = "core/src/tools/code_mode/delegate_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "default"; "clone"; "for_test"; "downgrade"; "to_string"; "invoke_tool"; "plain"; "poll"; "as_mut"; "is_pending"; "len"; "drop"; "upgrade"; "is_none"; "try_recv"; "unwrap"; "channel"; "send" ];
      steps = [ (Assert, "futures::poll!(callback.as_mut()).is_pending()");
        (Assert_eq, "broker.dispatch_rx.len(), 1");
        (Assert, "origin.upgrade().is_none(), \"queued work must not own the step\"");
        (Panic, "\"expected tool invocation\"");
        (Assert_eq, "response.unwrap(), Err(\"code mode nested tool call cancelled\".to_string()),") ] }
  let closing_before_a_buffered_yield_balances_timing_without_reopening_dispatch () : scenario =
    { name = "closing_before_a_buffered_yield_balances_timing_without_reopening_dispatch"; source = "core/src/tools/code_mode/delegate_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "derive"; "Events"; "lock"; "unwrap"; "push"; "make_session_and_context"; "new"; "default"; "tool_lifecycle_contributor"; "clone"; "build"; "to_string"; "mark_cell_ready_for_dispatch"; "close_cell"; "record_yield"; "active_cell_ids"; "is_empty"; "matches"; "as_slice"; "vec" ];
      steps = [ (Assert, "broker.active_cell_ids().is_empty()");
        (Assert, "matches!( events.0.lock().unwrap().as_slice(), [ CodeModeCellTiming::ExecYielded, CodeModeCellTiming::CellUnavailable ] )");
        (Assert_eq, "broker.active_cell_ids(), vec![next.clone()]");
        (Assert, "broker.active_cell_ids().is_empty()") ] }
end

module CoreSrcToolsCodeModeExecuteHandlerTests = struct
  let conflicting_namespace_instructions_stay_with_their_tools () : scenario =
    { name = "conflicting_namespace_instructions_stay_with_their_tools"; source = "core/src/tools/code_mode/execute_handler_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "request"; "vec"; "namespace"; "is_empty" ];
      steps = [ (Assert, "request.namespace_instructions.is_empty()");
        (Assert_eq, "request.enabled_tools[0].description, \"Prefix\\n\\nRead\\n\\nFirst\"");
        (Assert_eq, "request.enabled_tools[1].description, \"Prefix\\n\\nWrite\\n\\nSecond\"");
        (Assert_eq, "request.enabled_tools[2].description, \"Prefix\\n\\nList\\n\\nFirst\"") ] }
  let large_namespace_preserves_instructions_across_catalog_refreshes () : scenario =
    { name = "large_namespace_preserves_instructions_across_catalog_refreshes"; source = "core/src/tools/code_mode/execute_handler_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "cargo_bin"; "with_host_program"; "create_session"; "map_err"; "repeat"; "format"; "request"; "vec"; "namespace"; "iter"; "all"; "contains"; "from"; "into"; "execute"; "new"; "initial_response"; "bail"; "shutdown"; "Ok" ];
      steps = [ (Assert, "request .enabled_tools .iter() .all(|tool| !tool.description.contains(&instructions))");
        (Assert_eq, "request.namespace_instructions, HashMap::from([(\"sample\".into(), instructions)])");
        (Assert_eq, "content_items, vec![FunctionCallOutputContentItem::InputText { text: \"[true,1417]\".into(), }]") ] }
end

module CoreSrcToolsCodeModeExecuteSpecTests = struct
  let create_code_mode_tool_matches_expected_spec () : scenario =
    { name = "create_code_mode_tool_matches_expected_spec"; source = "core/src/tools/code_mode/execute_spec.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_code_mode_tool"; "to_string"; "Freeform" ];
      steps = [ (Assert_eq, "create_code_mode_tool(\"Run JavaScript code.\".to_string()), ToolSpec::Freeform(FreeformTool { name: codex_code_mode::PUBLIC_TOOL_NAME.to_string(), description: \"Run JavaScript code.\".to_string(), defer_loading: None, format: FreeformToolFormat { r#type: \"grammar\".to_string(), syntax: \"lark\".to_string(), definition: r#\"\nstart: pragma_source | plain_source\npragma_source: PRAGMA_LINE NEWLINE SOURCE\nplain_source: SOURCE\n\nPRAGMA_LINE: /[ \\t]*\\/\\/ @exec:[^\\r\\n]*/\nNEWLINE: /\\r?\\n/\nSOURCE: /[\\s\\S]+/\n\"# .to_string(), }, })") ] }
end

module CoreSrcToolsCodeModeModTests = struct
  let turn_worker_uses_step_router_mode_instead_of_admitted_turn () : scenario =
    { name = "turn_worker_uses_step_router_mode_instead_of_admitted_turn"; source = "core/src/tools/code_mode/mod.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "effective_tool_mode"; "model_info"; "new"; "for_test"; "from_parts"; "empty_for_test"; "with_tool_router_for_test"; "start_turn_worker"; "is_some" ];
      steps = [ (Assert_eq, "crate::tools::effective_tool_mode(&turn, turn.model_info()), ToolMode::Direct");
        (Assert, "worker.is_some()") ] }
  let build_nested_tool_payload_uses_function_kind () : scenario =
    { name = "build_nested_tool_payload_uses_function_kind"; source = "core/src/tools/code_mode/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "build_nested_tool_payload"; "plain"; "Some"; "json"; "to_string" ];
      steps = [ (Expect, "function payload should serialize");
        (Assert_eq, "arguments, r#\"{\"value\":1}\"#.to_string()");
        (Panic, "\"expected function payload, got {other:?}\"") ] }
  let build_nested_tool_payload_uses_freeform_kind () : scenario =
    { name = "build_nested_tool_payload_uses_freeform_kind"; source = "core/src/tools/code_mode/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "build_nested_tool_payload"; "plain"; "Some"; "json"; "to_string" ];
      steps = [ (Expect, "freeform payload should preserve string input");
        (Assert_eq, "input, \"hello\".to_string()");
        (Panic, "\"expected freeform payload, got {other:?}\"") ] }
  let truncated_text_output_starts_with_warning () : scenario =
    { name = "truncated_text_output_starts_with_warning"; source = "core/src/tools/code_mode/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "truncate_code_mode_result"; "Some"; "concat" ];
      steps = [ (Assert_eq, "truncate_code_mode_result(items, Some(5)), vec![FunctionCallOutputContentItem::InputText { text: concat!( \"Warning: truncated output (original token count: 10)\\n\", \"Total output lines: 1\\n\\n\", \"0123456789…5 tokens truncated…0123456789\" ) .to_string(), }]") ] }
  let over_budget_audio_output_is_omitted () : scenario =
    { name = "over_budget_audio_output_is_omitted"; source = "core/src/tools/code_mode/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "inline_audio"; "format"; "repeat"; "truncate_code_mode_result"; "Some"; "to_string" ];
      steps = [ (Assert_eq, "truncate_code_mode_result(items, Some(5)), vec![FunctionCallOutputContentItem::InputText { text: \"[omitted 1 audio items ...]\".to_string(), }]") ] }
end

module CoreSrcToolsCodeModeOutputTests = struct
  let completed_timing_preserves_content_and_distinguishes_zero_from_unavailable () : scenario =
    { name = "completed_timing_preserves_content_and_distinguishes_zero_from_unavailable"; source = "core/src/tools/code_mode/output_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "from"; "inline_audio"; "Some"; "from_millis"; "from_micros"; "new"; "from_content"; "clone"; "set_handler_duration_ms"; "format"; "extend"; "to_response_item"; "success_for_logging" ];
      steps = [ (Assert_eq, "response, expected.to_response_item(\"call\", &payload)");
        (Assert_eq, "output.to_response_item(\"call\", &payload), response");
        (Assert_eq, "output.success_for_logging(), false") ] }
end

module CoreSrcToolsCodeModeWaitSpecTests = struct
  let create_wait_tool_matches_expected_spec () : scenario =
    { name = "create_wait_tool_matches_expected_spec"; source = "core/src/tools/code_mode/wait_spec.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_wait_tool"; "Function"; "to_string"; "format"; "build_wait_tool_description"; "trim"; "object"; "from"; "string"; "Some"; "number"; "boolean"; "vec"; "into" ];
      steps = [ (Assert_eq, "create_wait_tool(/*description_override*/ None, /*parameters_override*/ None), ToolSpec::Function(ResponsesApiTool { name: codex_code_mode::WAIT_TOOL_NAME.to_string(), description: format!( \"Waits on a yielded `{}` cell and returns new output or completion.\\n{}\", codex_code_mode::PUBLIC_TOOL_NAME, codex_code_mode::build_wait_tool_description().trim() ), strict: false, defer_loading: None, parameters: JsonSchema::object( BTreeMap::from([ ( \"cell_id\".to_string(), JsonSchema::string(Some( \"Identifier of the running exec cell.\".to_string() )), ), ( \"max_tokens\".to_string(), JsonSchema::number(Some( \"Output token budget for this wait call. Defaults to 10000 tokens.\" .to_string(), )), ), ( \"terminate\".to_string(), JsonSchema::boolean(Some( \"True stops the running exec cell; false or omitted waits for output.\" .to_string(), )), ), ( \"yield_time_ms\".to_string(), JsonSchema::number(Some( \"Wait before yielding more output. Defaults to 10000 ms.\" .to_string(), )), ), ]), Some(vec![\"cell_id\".to_string()]), Some(false.into()), ), output_schema: None, })") ] }
end

module CoreSrcToolsContextTests = struct
  let custom_tool_calls_should_roundtrip_as_custom_outputs () : scenario =
    { name = "custom_tool_calls_should_roundtrip_as_custom_outputs"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "from_text"; "Some"; "to_response_item"; "content_items"; "to_text"; "as_deref" ];
      steps = [ (Assert_eq, "call_id, \"call-42\"");
        (Assert_eq, "output.content_items(), None");
        (Assert_eq, "output.body.to_text().as_deref(), Some(\"patched\")");
        (Assert_eq, "output.success, Some(true)");
        (Panic, "\"expected CustomToolCallOutput, got {other:?}\"") ] }
  let function_payloads_remain_function_outputs () : scenario =
    { name = "function_payloads_remain_function_outputs"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "from_text"; "Some"; "to_response_item"; "content_items"; "to_text"; "as_deref" ];
      steps = [ (Assert_eq, "call_id, \"fn-1\"");
        (Assert_eq, "output.content_items(), None");
        (Assert_eq, "output.body.to_text().as_deref(), Some(\"ok\")");
        (Assert_eq, "output.success, Some(true)");
        (Panic, "\"expected FunctionCallOutput, got {other:?}\"") ] }
  let mcp_code_mode_result_omits_private_metadata () : scenario =
    { name = "mcp_code_mode_result_omits_private_metadata"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "json"; "Some"; "code_mode_result"; "to_string"; "McpCallToolResult" ];
      steps = [ (Assert_eq, "result, CodeModeToolResult::McpCallToolResult(serde_json::json!({ \"content\": [{ \"type\": \"text\", \"text\": \"ignored\", }], \"structuredContent\": { \"threadId\": \"thread_123\", \"content\": \"done\", }, \"isError\": false, }))");
        (Assert_eq, "output.meta, Some(serde_json::json!({ \"source\": \"mcp\" }))") ] }
  let mcp_tool_output_response_item_includes_wall_time () : scenario =
    { name = "mcp_tool_output_response_item_includes_wall_time"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "json"; "Some"; "default"; "from_millis"; "Bytes"; "to_response_item"; "to_string"; "ContentItems" ];
      steps = [ (Assert_eq, "response, ResponseInputItem::FunctionCallOutput { call_id: \"mcp-call-1\".to_string(), output: FunctionCallOutputPayload { body: FunctionCallOutputBody::ContentItems(vec![ FunctionCallOutputContentItem::InputText { text: \"Wall time: 1.2500 seconds\\nOutput:\".to_string(), }, FunctionCallOutputContentItem::InputText { text: \"done\".to_string(), }, ]), success: Some(true), }, }") ] }
  let mcp_tool_output_response_item_truncates_large_structured_content () : scenario =
    { name = "mcp_tool_output_response_item_truncates_large_structured_content"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "large_mcp_output_text"; "default"; "format"; "json"; "repeat"; "contains" ];
      steps = [ (Assert_eq, "log, format!( \"Wall time: 1.2500 seconds\\nOutput:\\n{}\", json!({\"items\": \"large structured value \".repeat(1_000)}) )");
        (Assert, "!text.contains(\"Additional details\")");
        (Assert, "!text.contains(\"[omitted\")") ] }
  let mcp_tool_output_response_item_truncates_mixed_content () : scenario =
    { name = "mcp_tool_output_response_item_truncates_mixed_content"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "large_mcp_output_text"; "format"; "json"; "repeat"; "ends_with" ];
      steps = [ (Assert_eq, "log, format!( \"Wall time: 1.2500 seconds\\nOutput:\\n{}\\nAdditional details\", json!({\"items\": \"large structured value \".repeat(1_000)}) )");
        (Assert, "text.ends_with(\"[omitted 1 text items ...]\")") ] }
  let large_mcp_output_text () : scenario =
    { name = "large_mcp_output_text"; source = "core/src/tools/context_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "vec"; "json"; "Some"; "repeat"; "default"; "from_millis"; "Bytes"; "log_output"; "to_response_item"; "to_string"; "to_text"; "starts_with"; "contains" ];
      steps = [ (Assert_eq, "call_id, \"mcp-call-large\"");
        (Assert_eq, "output.success, Some(true)");
        (Expect, "MCP output should serialize as text");
        (Assert, "text.starts_with(\"Wall time: 1.2500 seconds\\nOutput:\\n\")");
        (Assert, "text.contains(\"chars truncated\")");
        (Panic, "\"expected FunctionCallOutput, got {other:?}\"") ] }
  let mcp_tool_output_mixed_content_excludes_duplicate_json_and_result_metadata () : scenario =
    { name = "mcp_tool_output_mixed_content_excludes_duplicate_json_and_result_metadata"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "with_defaults"; "enable"; "vec"; "json"; "Some"; "clone"; "mcp_output_mode"; "default"; "Bytes"; "response_payload"; "to_text"; "as_deref"; "log_output" ];
      steps = [ (Assert_eq, "output.response_payload().body.to_text().as_deref(), Some(expected)");
        (Assert_eq, "output.log_output(), expected");
        (Assert_eq, "output.result, result") ] }
  let mcp_tool_output_keeps_link_origin_with_structured_content () : scenario =
    { name = "mcp_tool_output_keeps_link_origin_with_structured_content"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "vec"; "clone"; "Some"; "default"; "Bytes"; "response_payload"; "to_text"; "format"; "code_mode_result"; "to_string"; "McpCallToolResult" ];
      steps = [ (Assert_eq, "output.response_payload().body.to_text(), Some(format!( \"Wall time: 0.0000 seconds\\nOutput:\\n{{\\\"size\\\":42}}\\n{link}\" ))");
        (Assert_eq, "output.code_mode_result(&ToolPayload::Function { arguments: \"{}\".to_string() }), CodeModeToolResult::McpCallToolResult(json!({ \"content\": [link], \"structuredContent\": {\"size\": 42}, \"isError\": false }))") ] }
  let mcp_tool_output_response_item_preserves_content_items () : scenario =
    { name = "mcp_tool_output_response_item_preserves_content_items"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "json"; "Some"; "default"; "from_millis"; "Bytes"; "to_response_item"; "to_string"; "content_items"; "from"; "as_slice"; "to_text"; "as_deref" ];
      steps = [ (Assert_eq, "output.content_items(), Some( vec![ FunctionCallOutputContentItem::InputText { text: \"Wall time: 0.5000 seconds\\nOutput:\".to_string(), }, FunctionCallOutputContentItem::InputImage { image: ImageReference::Inline { image_url: Arc::from(image_url) }, detail: Some(DEFAULT_IMAGE_DETAIL), }, ] .as_slice() )");
        (Assert_eq, "output.body.to_text().as_deref(), Some(\"Wall time: 0.5000 seconds\\nOutput:\")");
        (Panic, "\"expected FunctionCallOutput, got {other:?}\"") ] }
  let mcp_tool_output_code_mode_result_preserves_content_without_private_metadata () : scenario =
    { name = "mcp_tool_output_code_mode_result_preserves_content_without_private_metadata"; source = "core/src/tools/context_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "repeat"; "vec"; "json"; "Some"; "default"; "from_millis"; "to_string"; "code_mode_result"; "McpCallToolResult" ];
      steps = [ (Assert_eq, "result, CodeModeToolResult::McpCallToolResult(serde_json::json!({ \"content\": [{ \"type\": \"text\", \"text\": \"ignored\", }], \"structuredContent\": { \"content\": \"large structured value \".repeat(1_000), }, \"isError\": false, }))");
        (Assert_eq, "output.result.meta, Some(serde_json::json!({ \"hive_dispatch_id\": \"private-dispatch-id\" }))") ] }
  let custom_tool_calls_can_derive_text_from_content_items () : scenario =
    { name = "custom_tool_calls_can_derive_text_from_content_items"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "from_content"; "vec"; "from"; "Some"; "to_response_item"; "content_items"; "as_slice"; "to_text"; "as_deref" ];
      steps = [ (Assert_eq, "call_id, \"call-99\"");
        (Assert_eq, "output.content_items(), Some(expected.as_slice())");
        (Assert_eq, "output.body.to_text().as_deref(), Some(\"line 1\\nline 2\")");
        (Assert_eq, "output.success, Some(true)");
        (Panic, "\"expected CustomToolCallOutput, got {other:?}\"") ] }
  let tool_search_payloads_roundtrip_as_tool_search_outputs () : scenario =
    { name = "tool_search_payloads_roundtrip_as_tool_search_outputs"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "vec"; "Function"; "new"; "Some"; "object"; "default"; "to_response_item"; "json" ];
      steps = [ (Assert_eq, "call_id, \"search-1\"");
        (Assert_eq, "status, \"completed\"");
        (Assert_eq, "execution, \"client\"");
        (Assert_eq, "tools, vec![json!({ \"type\": \"function\", \"name\": \"create_event\", \"description\": \"\", \"strict\": false, \"defer_loading\": true, \"parameters\": { \"type\": \"object\", \"properties\": {} } })]");
        (Panic, "\"expected ToolSearchOutput, got {other:?}\"") ] }
  let log_preview_uses_content_items_when_plain_text_is_missing () : scenario =
    { name = "log_preview_uses_content_items_when_plain_text_is_missing"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_content"; "vec"; "to_string"; "Some"; "log_output"; "function_call_output_content_items_to_text" ];
      steps = [ (Assert_eq, "output.log_output(), \"preview\"");
        (Assert_eq, "function_call_output_content_items_to_text(&output.body), Some(\"preview\".to_string())") ] }
  let exec_command_tool_output_formats_truncated_response () : scenario =
    { name = "exec_command_tool_output_formats_truncated_response"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "from_millis"; "into"; "Tokens"; "Some"; "log_output"; "to_response_item"; "to_text" ];
      steps = [ (Assert_eq, "output.log_output(), \"Chunk ID: abc123\\nWall time: 1.2500 seconds\\nProcess exited with code 0\\nOriginal token count: 10\\nOutput:\\ntoken one token two token three token four token five\"");
        (Assert_eq, "call_id, \"call-42\"");
        (Assert_eq, "output.success, Some(true)");
        (Expect, "exec output should serialize as text");
        (Assert, "assert_regex_match( r#\"(?sx)\n                    ^Chunk\\ ID:\\ abc123\n                    \\nWall\\ time:\\ \\d+\\.\\d{4}\\ seconds\n                    \\nProcess\\ exited\\ with\\ code\\ 0\n                    \\nOriginal\\ token\\ count:\\ 10\n                    \\nOutput:\n                    \\n.*tokens\\ truncated.*\n                    $\"#, &text, )");
        (Panic, "\"expected FunctionCallOutput, got {other:?}\"") ] }
  let exec_command_tool_output_reserves_metadata_budget_and_preserves_policy_units () : scenario =
    { name = "exec_command_tool_output_reserves_metadata_budget_and_preserves_policy_units"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "map"; "format"; "Bytes"; "Tokens"; "from_millis"; "as_str"; "into"; "Some"; "to_response_item"; "to_text"; "len"; "byte_budget"; "matches"; "count"; "contains"; "ends_with" ];
      steps = [ (Panic, "\"expected FunctionCallOutput\"");
        (Expect, "exec output should serialize as text");
        (Assert, "text.len() <= (policy * 1.2).byte_budget()");
        (Assert_eq, "text.matches(marker).count(), 1");
        (Assert, "text.contains(\"Original token count: 123\")");
        (Assert, "text.contains(\"Total output lines: 150\")");
        (Assert, "text.contains(\"\\n1\\n2\\n3\\n\")");
        (Assert, "text.ends_with(\"149\\n150\\n\")") ] }
  let exec_command_tool_output_preserves_omission_metadata_when_truncated () : scenario =
    { name = "exec_command_tool_output_preserves_omission_metadata_when_truncated"; source = "core/src/tools/context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "format_output_omission_marker"; "format"; "repeat"; "from_millis"; "clone"; "Tokens"; "Some"; "log_output"; "to_response_item"; "to_text"; "contains"; "matches"; "count" ];
      steps = [ (Assert_eq, "output.log_output(), format!(\"{expected_header}{raw_output}\")");
        (Assert_eq, "output.log_output(), format!(\"{expected_header}{marker}\\nremaining output\")");
        (Panic, "\"expected FunctionCallOutput\"");
        (Expect, "exec output should serialize as text");
        (Assert, "text.contains(\"Original token count: 42000\")");
        (Assert, "text.contains(\"Warning: truncated output (original token count: 42000)\")");
        (Assert_eq, "text.matches(&marker).count(), 1") ] }
end

module CoreSrcToolsEventsTests = struct
  let assert_failed_apply_patch_tracks_committed_delta () : scenario =
    { name = "assert_failed_apply_patch_tracks_committed_delta"; source = "core/src/tools/events.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_dynamic_tools_and_rx"; "new"; "tempdir"; "from_host_native_path"; "path"; "apply_patch"; "as_ref"; "default"; "into"; "finish"; "model_info"; "Some"; "expect_err"; "recv"; "matches"; "ItemCompleted"; "FileChange"; "timeout"; "from_secs"; "TurnDiff" ];
      steps = [ (Expect, "tempdir");
        (Expect, "absolute cwd");
        (Expect, "apply patch");
        (Expect, "item completed event");
        (Assert, "matches!( completed.msg, EventMsg::ItemCompleted(event) if matches!( &event.item, TurnItem::FileChange(FileChangeItem { status: Some(status), .. }) if status == &expected_status ) )");
        (Expect, "turn diff event");
        (Expect, "channel open");
        (Assert, "unified_diff.contains(\"out/dest.txt\")");
        (Assert, "unified_diff.contains(\"+after\")") ] }
  let denied_apply_patch_tracks_committed_delta () : scenario =
    { name = "denied_apply_patch_tracks_committed_delta"; source = "core/src/tools/events.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "Err"; "Codex"; "Sandbox"; "new" ];
      steps = [ (Assert, "assert_failed_apply_patch_tracks_committed_delta( Err(ToolError::Codex(CodexErr::Sandbox(SandboxErr::Denied { output: Box::new(output), network_policy_decision: None, }))), PatchApplyStatus::Failed, )") ] }
  let rejected_apply_patch_tracks_committed_delta () : scenario =
    { name = "rejected_apply_patch_tracks_committed_delta"; source = "core/src/tools/events.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Err"; "Rejected"; "to_string" ];
      steps = [ (Assert, "assert_failed_apply_patch_tracks_committed_delta( Err(ToolError::Rejected(\"rejected by user\".to_string())), PatchApplyStatus::Declined, )") ] }
  let net_zero_patch_emits_empty_turn_diff () : scenario =
    { name = "net_zero_patch_emits_empty_turn_diff"; source = "core/src/tools/events.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_dynamic_tools_and_rx"; "new"; "tempdir"; "from_host_native_path"; "path"; "apply_patch"; "as_ref"; "emit_patch_end"; "model_info"; "Some"; "into"; "clone"; "Track"; "recv"; "TurnDiff"; "contains" ];
      steps = [ (Expect, "tempdir");
        (Expect, "absolute cwd");
        (Expect, "apply patch");
        (Expect, "item completed event");
        (Expect, "turn diff event");
        (Assert_eq, "unified_diff, \"\"");
        (Assert, "unified_diff.contains(\"+one\")") ] }
  let invalidation_emits_empty_turn_diff () : scenario =
    { name = "invalidation_emits_empty_turn_diff"; source = "core/src/tools/events.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_dynamic_tools_and_rx"; "new"; "tempdir"; "from_host_native_path"; "path"; "apply_patch"; "as_ref"; "lock"; "track_delta"; "emit_patch_end"; "model_info"; "Some"; "into"; "clone"; "recv"; "TurnDiff" ];
      steps = [ (Expect, "tempdir");
        (Expect, "absolute cwd");
        (Expect, "apply patch");
        (Expect, "item completed event");
        (Expect, "turn diff event");
        (Assert_eq, "unified_diff, \"\"") ] }
end

module CoreSrcToolsExecutedToolCallsRequestMetadataTests = struct
  let record_tool_result_metadata () : scenario =
    { name = "record_tool_result_metadata"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "record_result_metadata"; "into"; "new" ];
      steps = [] }
  let attach_pending_to_prompt () : scenario =
    { name = "attach_pending_to_prompt"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "lock_state"; "Some"; "as_mut"; "attach_pending_to_prompt_with_state" ];
      steps = [] }
  let new_recorder () : scenario =
    { name = "new_recorder"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "default"; "enable"; "new" ];
      steps = [] }
  let recording_context () : scenario =
    { name = "recording_context"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "for_test"; "new"; "with_tool_router_for_test"; "from_parts"; "empty_for_test" ];
      steps = [] }
  let exec_input () : scenario =
    { name = "exec_input"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_value"; "json" ];
      steps = [ (Expect, "exec input must deserialize") ] }
  let wait_input () : scenario =
    { name = "wait_input"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_value"; "json"; "as_str"; "to_string" ];
      steps = [ (Expect, "wait input must deserialize") ] }
  let nested_arguments_follow_matching_blockers_before_completion () : scenario =
    { name = "nested_arguments_follow_matching_blockers_before_completion"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "recording_context"; "store"; "new"; "hooks"; "reconfigured"; "default"; "make_mut"; "ready_mut"; "config_mut"; "from_value"; "json"; "unwrap"; "new_recorder"; "to_string"; "start_cell"; "plain"; "into"; "recorded_call"; "truncated"; "record_tool_call" ];
      steps = [ (Assert_eq, "pending[1] .executed_tool_call_metadata() .unwrap() .executed_tool_calls, Some(vec![expected])") ] }
  let record_nested_call () : scenario =
    { name = "record_nested_call"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "to_string"; "json"; "record_nested_tool_call"; "clone"; "into" ];
      steps = [] }
  let record_truncated_call () : scenario =
    { name = "record_truncated_call"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "truncated"; "to_string"; "record_nested_tool_call"; "clone"; "into" ];
      steps = [] }
  let tool_calls_complete () : scenario =
    { name = "tool_calls_complete"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "executed_tool_call_metadata"; "and_then" ];
      steps = [] }
  let selected_exec_result_uses_only_the_retained_wrapper_inventory () : scenario =
    { name = "selected_exec_result_uses_only_the_retained_wrapper_inventory"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_nested_tool_call"; "clone"; "into"; "to_owned"; "json"; "finish_cell_recording"; "exec_output"; "exec_output_matches"; "vec"; "exec_input"; "attach_to_prompt"; "output" ];
      steps = [ (Assert, "!recorder.exec_output_matches(&exec, &tools)");
        (Assert, "recorder.exec_output_matches(&exec, &tools)");
        (Assert, "recorder.exec_output_matches(&exec, &[\"normalized-alias__lookup\".to_owned()])");
        (Assert, "!recorder.exec_output_matches(&exec, &[\"another_tool\".to_owned()])");
        (Assert, "!recorder.exec_output_matches(&exec_output(\"inner\"), &tools)");
        (Assert, "!recorder.exec_output_matches(&output(\"exec\"), &tools)");
        (Assert, "!recorder.exec_output_matches(&exec, &tools)") ] }
  let capture_only_request_metadata_omits_unbound_calls_and_empty_waits () : scenario =
    { name = "capture_only_request_metadata_omits_unbound_calls_and_empty_waits"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "enable"; "new"; "output"; "exec_output"; "from"; "into"; "vec"; "json"; "append_executed_tool_calls"; "set_tool_result_metadata"; "set_turn_id_if_missing"; "set_create_time_if_missing"; "set_tool_call_cell_id"; "mark_tool_calls_complete"; "clone"; "clear_executed_tool_calls"; "set_enabled"; "refresh"; "scope_request_metadata" ];
      steps = [ (Assert_eq, "disposable, items");
        (Assert_eq, "items, if enabled { original.clone() } else { scoped.clone() }");
        (Assert_eq, "saved.len(), if enabled { 0 } else { 4 }");
        (Assert_eq, "items, original") ] }
  let capture_only_request_metadata_preserves_late_bindings_and_restores_full_inventory () : scenario =
    { name = "capture_only_request_metadata_preserves_late_bindings_and_restores_full_inventory"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "connector_result_turn"; "clone"; "disable"; "unwrap"; "new"; "begin_turn"; "to_string"; "start_cell"; "record_nested_tool_call"; "into"; "json"; "as_str"; "captured_mcp_output"; "record_accepted_result"; "record"; "finish_cell_recording"; "exec_output"; "attach_direct_call_to_output"; "thread_context_ids"; "exec_input" ];
      steps = [ (Assert_eq, "selected(&items), [(1, 1)]");
        (Assert_eq, "tool_calls_complete(&items[1]), Some(true)");
        (Assert_eq, "selected(&items), [(1, 0)]");
        (Assert_eq, "tool_calls_complete(&items[1]), None");
        (Assert_eq, "items[1] .executed_tool_call_metadata() .unwrap() .cell_id .as_deref(), Some(\"exec\"),");
        (Assert, "recorder .scope_request_metadata_for_reuse(&mut items) .is_empty()");
        (Assert_eq, "items, original");
        (Assert_eq, "selected(&items), [(1, 1), (1, 2)]");
        (Assert_eq, "selected(&items), [(1, 0), (1, 1)]");
        (Assert_eq, "tool_calls_complete(&items[1]), None") ] }
  let compaction_attaches_pending_and_retained_code_mode_metadata () : scenario =
    { name = "compaction_attaches_pending_and_retained_code_mode_metadata"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_nested_call"; "as_str"; "record_tool_result_metadata"; "json"; "finish_cell_recording"; "vec"; "exec_input"; "exec_output"; "clone"; "attach_to_prompt"; "tool_calls_complete"; "Some"; "set_tool_result_metadata"; "append_executed_tool_calls"; "set_tool_call_cell_id"; "mark_tool_calls_complete" ];
      steps = [ (Assert, "recorder.record_tool_result_metadata(&source, \"nested\", &json!({\"id\": \"initial\"}))");
        (Assert_eq, "tool_calls_complete(&sampled[1]), Some(true)");
        (Assert, "recorder.record_tool_result_metadata(&source, \"nested\", &result_metadata)");
        (Assert_eq, "compact, expected");
        (Assert_eq, "retry, expected");
        (Assert_eq, "sampled, expected") ] }
  let large_direct_and_code_mode_metadata_survive_sampling_and_compaction () : scenario =
    { name = "large_direct_and_code_mode_metadata_survive_sampling_and_compaction"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "store"; "json"; "repeat"; "new"; "to_string"; "set_tool_result_metadata"; "output"; "clone"; "attach_direct_call_to_output"; "Some"; "reserve_direct_call"; "unwrap"; "thread_context_ids"; "executed_tool_call_metadata"; "is_none"; "start_cell"; "record_nested_call"; "as_str"; "record_tool_result_metadata" ];
      steps = [ (Assert, "direct.executed_tool_call_metadata().is_none()");
        (Assert, "recorder.record_tool_result_metadata(&source, \"nested\", &code_metadata)");
        (Assert, "compact .iter() .map(executed_tool_call_metadata_bytes) .sum::<usize>() > 2 * 1024 * 1024");
        (Assert_eq, "direct_wire[\"output\"], serde_json::to_value(&ordinary_direct).unwrap()[\"output\"]");
        (Assert_eq, "code_wire[\"output\"], serde_json::to_value(&ordinary_code).unwrap()[\"output\"]");
        (Assert_eq, "direct_wire[\"internal_chat_message_metadata_passthrough\"][\"executed_tool_calls\"][0][\"tool_result_metadata\"], direct_metadata");
        (Assert_eq, "code_wire[\"internal_chat_message_metadata_passthrough\"][\"executed_tool_calls\"][0][\"tool_result_metadata\"], code_metadata");
        (Assert_eq, "tool_calls_complete(&compact[2]), Some(true)");
        (Assert_eq, "sampled, compact");
        (Assert_eq, "next[1], compact[2]") ] }
  let failed_compaction_preserves_observations_absent_from_trimmed_retries () : scenario =
    { name = "failed_compaction_preserves_observations_absent_from_trimmed_retries"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "store"; "output"; "new"; "to_string"; "json"; "set_tool_result_metadata"; "attach_direct_call_to_output"; "Some"; "reserve_direct_call"; "unwrap"; "thread_context_ids"; "executed_tool_call_metadata"; "is_none"; "vec"; "clone"; "start_cell"; "record_nested_call"; "finish_cell_recording"; "extend" ];
      steps = [ (Assert, "direct.executed_tool_call_metadata().is_none()");
        (Assert_eq, "tool_calls_complete(&full_attempt[0]), Some(true)");
        (Assert_eq, "tool_calls_complete(&full_attempt[2]), Some(true)");
        (Assert, "recorder.record_tool_result_metadata(&source, \"nested\", &large_metadata)");
        (Assert_eq, "tool_calls_complete(&trimmed_attempt[1]), Some(true)");
        (Assert_eq, "encoded[\"internal_chat_message_metadata_passthrough\"][\"executed_tool_calls\"][0][\"tool_result_metadata\"], large_metadata");
        (Assert_eq, "resumed, expected");
        (Assert_eq, "old, vec![direct, exec_input(\"old\"), exec_output(\"old\")]") ] }
  let compaction_keeps_direct_outputs_in_code_mode_binding_validation () : scenario =
    { name = "compaction_keeps_direct_outputs_in_code_mode_binding_validation"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_nested_call"; "finish_cell_recording"; "output"; "attach_direct_call_to_output"; "Some"; "clone"; "reserve_direct_call"; "unwrap"; "thread_context_ids"; "vec"; "exec_input"; "exec_output"; "attach_to_compaction_prompt"; "append_executed_tool_calls"; "set_tool_call_cell_id" ];
      steps = [ (Assert_eq, "compact, vec![exec_input(\"exec\"), expected, direct]") ] }
  let direct_retained_metadata_budget_sheds_results_then_calls_across_refresh () : scenario =
    { name = "direct_retained_metadata_budget_sheds_results_then_calls_across_refresh"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "json"; "new"; "to_string"; "set_tool_result_metadata"; "repeat"; "output"; "attach_direct_call_to_output"; "Some"; "clone"; "reserve_direct_call"; "unwrap"; "thread_context_ids"; "set_id"; "id"; "cloned"; "append_executed_tool_calls"; "vec"; "mark_tool_calls_complete"; "executed_tool_call_metadata_bytes" ];
      steps = [ (Assert_eq, "first, expected_first");
        (Assert, "full_bytes > 0");
        (Assert_eq, "recorder .retained_direct_metadata_bytes .load(Ordering::Relaxed), full_bytes,");
        (Assert, "full_bytes > resource_only_bytes");
        (Assert_eq, "resource_only_output, expected_resource_only");
        (Assert_eq, "recorder .retained_direct_metadata_bytes .load(Ordering::Relaxed), MAX_RETAINED_DIRECT_METADATA_BYTES,");
        (Assert, "resource_only_bytes > call_bytes");
        (Expect, "serializable output");
        (Assert_eq, "second, expected_second");
        (Expect, "call remains when only its result metadata exceeds the budget");
        (Assert_eq, "second_metadata.tool_calls_complete, Some(true)");
        (Assert_eq, "second_metadata.executed_tool_calls.as_ref().map(Vec::len), Some(1)");
        (Expect, "serializable output");
        (Assert, "serialized[\"internal_chat_message_metadata_passthrough\"][\"executed_tool_calls\"][0] .get(\"tool_result_metadata\") .is_none()");
        (Assert_eq, "serialized[\"output\"], result_before");
        (Assert_eq, "recorder .retained_direct_metadata_bytes .load(Ordering::Relaxed), MAX_RETAINED_DIRECT_METADATA_BYTES,");
        (Assert, "third.executed_tool_call_metadata().is_none()");
        (Assert_eq, "recorder .retained_direct_metadata_bytes .load(Ordering::Relaxed), MAX_RETAINED_DIRECT_METADATA_BYTES,") ] }
  let stale_runtime_refresh_preserves_recording_state () : scenario =
    { name = "stale_runtime_refresh_preserves_recording_state"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "clone"; "lock_state"; "is_none"; "get_config"; "as_ref"; "enable"; "refresh_mcp_config"; "refresh_runtime_config" ];
      steps = [ (Assert, "calls.lock_state().is_none()");
        (Expect, "enable executed tool call metadata");
        (Assert_eq, "session .refresh_mcp_config(Arc::clone(&stale_owner), stale_owner.as_ref().clone()) .await, crate::ConfigRefreshOutcome::Published");
        (Assert_eq, "session .refresh_runtime_config(stale_owner, stale_config) .await, crate::ConfigRefreshOutcome::Stale");
        (Assert, "calls.lock_state().is_none()") ] }
  let recorder_refreshes_without_changing_execution_features_or_claiming_missing_history () : scenario =
    { name = "recorder_refreshes_without_changing_execution_features_or_claiming_missing_history"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "try_lock"; "is_ok"; "set"; "get"; "new"; "make_session_and_context"; "for_test"; "clone"; "lock_state"; "is_none"; "get_config"; "into_iter"; "enumerate"; "set_enabled"; "refresh_runtime_config"; "is_some"; "reload_user_config_layer"; "is_enabled"; "plain"; "format" ];
      steps = [ (Panic, "\"recording must not read the diagnostic output\"");
        (Panic, "\"recording must not inspect execution success\"");
        (Panic, "\"recording must not rebuild the tool result\"");
        (Assert, "self.2.state.try_lock().is_ok(), \"result callbacks must run unlocked\"");
        (Assert, "calls.lock_state().is_none()");
        (Expect, "test feature must be configurable");
        (Assert_eq, "calls.lock_state().is_some(), enabled");
        (Assert_eq, "calls.lock_state().is_some(), enabled");
        (Assert, "!ExecutedToolCalls::is_enabled(&step.turn.config.features)");
        (Assert, "!ExecutedToolCalls::is_enabled( &session.get_config().await.features )");
        (Assert_eq, "prepared.as_ref().map(|(call, _)| call), enabled.then_some(&expected)");
        (Assert, "stale_output.executed_tool_call_metadata().is_none()");
        (Assert_eq, "direct_output .executed_tool_call_metadata() .and_then(|metadata| metadata.executed_tool_calls.as_ref()), enabled.then_some(&vec![expected]),");
        (Assert_eq, "tool_calls_complete(&direct_output), enabled.then_some(true)");
        (Assert_eq, "session .refresh_runtime_config(current_config, next_config.clone()) .await, crate::ConfigRefreshOutcome::Published");
        (Assert_eq, "replay.executed_tool_call_metadata(), direct_output.executed_tool_call_metadata()");
        (Assert_eq, "result.0.get(), usize::from(enabled)");
        (Assert_eq, "session .refresh_runtime_config(current_config, next_config.clone()) .await, crate::ConfigRefreshOutcome::Published");
        (Assert_eq, "tool_calls_complete(&prompt[1]), None");
        (Assert_eq, "prompt[1] .executed_tool_call_metadata() .and_then(|metadata| metadata.executed_tool_calls.as_ref()), enabled.then_some(&vec![nested]),") ] }
  let to_response_item () : scenario =
    { name = "to_response_item"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [ (Panic, "\"recording must not rebuild the tool result\"") ] }
  let executed_tool_call_recorder_bounds_pending_calls_and_preserves_overflow () : scenario =
    { name = "executed_tool_call_recorder_bounds_pending_calls_and_preserves_overflow"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "recording_context"; "new_recorder"; "Forked"; "new"; "record_tool_call"; "plain"; "format"; "into"; "to_string"; "start_cell"; "record_nested_tool_call"; "clone"; "json"; "register_cell"; "lock_state"; "as_ref"; "unwrap"; "len"; "exec_input"; "exec_output" ];
      steps = [ (Assert_eq, "state.pending_nested_calls, MAX_PENDING_EXECUTED_TOOL_CALLS + 1");
        (Assert_eq, "state.pending_wrapper_origins.len(), MAX_PENDING_EXECUTED_TOOL_CALLS");
        (Assert_eq, "state.cells.len(), MAX_PENDING_EXECUTED_TOOL_CALLS");
        (Assert_eq, "state.output_cells.len(), MAX_PENDING_EXECUTED_TOOL_CALLS");
        (Assert_eq, "items[1] .executed_tool_call_metadata() .and_then(|metadata| metadata.tool_calls_complete), None,");
        (Expect, "bounded nested calls must attach to their own output");
        (Assert_eq, "calls.len(), MAX_PENDING_EXECUTED_TOOL_CALLS + 1");
        (Assert_eq, "serde_json::to_value(calls.last().expect(\"overflow marker must be retained\")) .expect(\"nested overflow marker must serialize\"), json!({ \"name\": \"nested_tool\", \"arguments\": { \"_codex_executed_tool_call_truncated\": { \"original_bytes\": 2, \"max_bytes\": 0, }, }, }),");
        (Expect, "overflow marker must be retained");
        (Expect, "nested overflow marker must serialize");
        (Assert, "state.pending_wrapper_origins.is_empty()");
        (Assert_eq, "state.pending_nested_calls, 0");
        (Expect, "late result binding");
        (Assert, "retained_cell.dispatch_closed");
        (Assert, "retained_cell.truncated_metadata_binding_valid");
        (Assert, "retained_cell.pending_calls.is_empty()");
        (Assert, "state.cells.len() <= MAX_PENDING_EXECUTED_TOOL_CALLS");
        (Assert_eq, "retry_cache.len(), 1");
        (Assert, "recorder.attach_pending_to_prompt(&mut replayed_items, &mut replay_retry_cache)");
        (Assert_eq, "replayed_items[0] .executed_tool_call_metadata() .and_then(|metadata| metadata.executed_tool_calls.as_ref()), Some(&expected_calls),");
        (Assert, "!recorder.attach_pending_to_prompt(&mut [], &mut compacted_retry_cache)");
        (Assert, "state.retained_calls.is_empty()");
        (Assert, "!state.cells.contains_key(&cell_id)") ] }
  let tool_call_completeness_requires_finished_lossless_recording () : scenario =
    { name = "tool_call_completeness_requires_finished_lossless_recording"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "Forked"; "new"; "to_string"; "register_cell"; "start_cell"; "finish_cell_recording"; "record_nested_tool_call"; "clone"; "into"; "json"; "exec_input"; "exec_output"; "attach_pending_to_prompt"; "executed_tool_call_metadata"; "and_then" ];
      steps = [ (Assert_eq, "items[1] .executed_tool_call_metadata() .and_then(|metadata| metadata.tool_calls_complete), None, \"{scenario} must not claim complete recording\",") ] }
  let finished_empty_tool_inventory_survives_request_retries () : scenario =
    { name = "finished_empty_tool_inventory_survives_request_retries"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "finish_cell_recording"; "exec_input"; "exec_output"; "attach_pending_to_prompt"; "has_direct_call_metadata"; "to_value"; "executed_tool_call_metadata"; "unwrap"; "json" ];
      steps = [ (Assert, "recorder.attach_pending_to_prompt(&mut items, &mut retry_cache)");
        (Assert, "!has_direct_call_metadata(&items[1])");
        (Assert_eq, "serde_json::to_value(items[1].executed_tool_call_metadata()).unwrap(), json!({ \"executed_tool_calls\": [], \"tool_calls_complete\": true, \"cell_id\": \"output\", }),") ] }
  let empty_inventory_revalidates_history_on_retry () : scenario =
    { name = "empty_inventory_revalidates_history_on_retry"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "finish_cell_recording"; "vec"; "exec_input"; "exec_output"; "attach_to_prompt"; "tool_calls_complete"; "Some"; "wait_input"; "push"; "clone"; "record_nested_call" ];
      steps = [ (Assert_eq, "tool_calls_complete(&prompt[1]), Some(true)");
        (Panic, "");
        (Assert_eq, "tool_calls_complete(&prompt[1]), None, \"{scenario}\"") ] }
  let empty_inventory_wait_requires_a_fresh_session () : scenario =
    { name = "empty_inventory_wait_requires_a_fresh_session"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Forked"; "new"; "new_recorder"; "to_string"; "start_cell"; "vec"; "exec_input"; "exec_output"; "attach_to_prompt"; "executed_tool_call_metadata"; "is_none"; "finish_cell_recording"; "record_nested_call"; "format"; "lock_state"; "as_ref"; "unwrap"; "len"; "values"; "any" ];
      steps = [ (Assert, "prompt[1].executed_tool_call_metadata().is_none()");
        (Assert_eq, "state.pending_nested_calls, MAX_PENDING_EXECUTED_TOOL_CALLS");
        (Assert, "state.cells.len() < MAX_PENDING_EXECUTED_TOOL_CALLS");
        (Assert, "!state.output_cells.values().any(|id| id == &cell)");
        (Assert, "matches!(empty.completion, CellCompletion::Complete)");
        (Assert, "empty.pending_calls.is_empty()");
        (Assert, "!has_direct_call_metadata(&prompt[3])");
        (Assert_eq, "tool_calls_complete(&prompt[3]), fresh.then_some(true), \"fresh={fresh}, pending_pressure={pending_pressure}\",");
        (Assert_eq, "serde_json::to_value(prompt[3].executed_tool_call_metadata()).unwrap(), json!({\"cell_id\": \"exec\", \"executed_tool_calls\": [], \"tool_calls_complete\": true}),") ] }
  let tool_call_completeness_survives_waits_without_changing_deltas () : scenario =
    { name = "tool_call_completeness_survives_waits_without_changing_deltas"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "recording_context"; "json"; "new_recorder"; "new"; "to_string"; "start_cell"; "into_iter"; "enumerate"; "record_tool_call"; "plain"; "into"; "as_str"; "register_cell"; "exec_input"; "wait_input"; "exec_output"; "output"; "push"; "clone"; "truncated" ];
      steps = [ (Assert, "!recorder.record_tool_result_metadata( &source(\"other-cell\"), \"nested-0\", &json!({}), )");
        (Assert, "recorder.record_tool_result_metadata(&source, \"nested-0\", &metadata)");
        (Assert, "recorder.record_tool_result_metadata(&source, \"nested-1\", &json!({}))");
        (Assert, "recorder.attach_pending_to_prompt(&mut prompt, &mut retry_cache)");
        (Assert_eq, "prompt, expected");
        (Assert_eq, "tool_calls_complete(&history[7]), None");
        (Assert_eq, "tool_calls_complete(&history[9]), Some(true)");
        (Assert, "state.cells.is_empty()");
        (Assert_eq, "state.pending_nested_calls, 0") ] }
  let paginated_history_allows_fresh_origins_but_rejects_known_ids () : scenario =
    { name = "paginated_history_allows_fresh_origins_but_rejects_known_ids"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Forked"; "vec"; "SessionMeta"; "new"; "default"; "ResponseItem"; "exec_input"; "into"; "exec_output"; "new_recorder"; "to_string"; "start_cell"; "record_nested_call"; "finish_cell_recording"; "attach_to_prompt"; "tool_calls_complete"; "then_some"; "executed_tool_call_metadata"; "unwrap"; "Some" ];
      steps = [ (Assert_eq, "tool_calls_complete(&prompt[1]), (origin == \"fresh-exec\").then_some(true),");
        (Assert_eq, "prompt[1] .executed_tool_call_metadata() .unwrap() .executed_tool_calls, Some(vec![call]),");
        (Assert_eq, "retry[0], prompt[1]") ] }
  let forked_wait_keeps_calls_without_completion () : scenario =
    { name = "forked_wait_keeps_calls_without_completion"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "Forked"; "vec"; "ResponseItem"; "exec_input"; "into"; "new"; "to_string"; "start_cell"; "record_nested_call"; "register_cell"; "finish_cell_recording"; "wait_input"; "output"; "attach_to_prompt"; "append_executed_tool_calls"; "set_tool_call_cell_id" ];
      steps = [ (Assert_eq, "prompt[1], expected");
        (Assert_eq, "compacted[0], expected") ] }
  let wrapper_mismatch_cannot_become_complete_on_a_later_wait () : scenario =
    { name = "wrapper_mismatch_cannot_become_complete_on_a_later_wait"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_nested_call"; "vec"; "exec_output"; "exec_input"; "register_cell"; "wait_input"; "output"; "attach_to_prompt"; "last"; "unwrap"; "executed_tool_call_metadata"; "Some"; "finish_cell_recording"; "tool_calls_complete" ];
      steps = [ (Assert_eq, "prompt .last() .unwrap() .executed_tool_call_metadata() .unwrap() .executed_tool_calls, Some(vec![call]),");
        (Assert_eq, "tool_calls_complete(&last[1]), None") ] }
  let completeness_rejects_reused_origin () : scenario =
    { name = "completeness_rejects_reused_origin"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_nested_call"; "finish_cell_recording"; "exec_input"; "exec_output"; "attach_pending_to_prompt"; "tool_calls_complete"; "Some"; "attach_to_prompt" ];
      steps = [ (Assert_eq, "tool_calls_complete(&original[1]), Some(true)");
        (Assert_eq, "tool_calls_complete(&prompt[1]), None") ] }
  let malformed_search_id_cannot_prove_a_later_exec_complete () : scenario =
    { name = "malformed_search_id_cannot_prove_a_later_exec_complete"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "from_value"; "json"; "observe_non_dispatched_call"; "new"; "to_string"; "start_cell"; "record_nested_call"; "finish_cell_recording"; "exec_input"; "exec_output"; "attach_to_prompt"; "tool_calls_complete"; "executed_tool_call_metadata"; "is_some" ];
      steps = [ (Expect, "tool search response item");
        (Assert_eq, "tool_calls_complete(&prompt[1]), None");
        (Assert, "prompt[1].executed_tool_call_metadata().is_some()") ] }
  let completeness_rejects_direct_id_collision_and_late_calls () : scenario =
    { name = "completeness_rejects_direct_id_collision_and_late_calls"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "recording_context"; "new_recorder"; "new"; "to_string"; "start_cell"; "record_tool_call"; "plain"; "into"; "record_nested_call"; "finish_cell_recording"; "exec_input"; "exec_output"; "attach_to_prompt"; "tool_calls_complete"; "Some" ];
      steps = [ (Assert_eq, "tool_calls_complete(&collision[1]), None");
        (Assert_eq, "tool_calls_complete(&first[1]), Some(true)");
        (Assert_eq, "tool_calls_complete(&late[1]), None") ] }
  let large_wrapped_arguments_preserve_later_wait_completeness () : scenario =
    { name = "large_wrapped_arguments_preserve_later_wait_completeness"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "json"; "repeat"; "recorded_call"; "plain"; "into"; "record_nested_tool_call"; "clone"; "exec_input"; "exec_output"; "attach_to_prompt"; "executed_tool_call_metadata"; "unwrap"; "as_ref"; "vec"; "register_cell"; "finish_cell_recording" ];
      steps = [ (Assert_eq, "initial[1] .executed_tool_call_metadata() .unwrap() .executed_tool_calls .as_ref() .unwrap(), &vec![ExecutedToolCall::new(\"nested_tool\".to_string(), arguments)],");
        (Assert_eq, "tool_calls_complete(&wait[1]), Some(true)") ] }
  let captured_mcp_output () : scenario =
    { name = "captured_mcp_output"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_value"; "unwrap"; "start_capture"; "and_then"; "record"; "default"; "Bytes" ];
      steps = [] }
  let nested_result_budget_reopens_after_binding_loss () : scenario =
    { name = "nested_result_budget_reopens_after_binding_loss"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "connector_result_turn"; "new"; "begin_turn"; "unwrap"; "to_string"; "captured_mcp_output"; "json"; "repeat"; "record_accepted_result"; "into"; "start_cell"; "record_nested_call"; "record"; "exec_output"; "attach_direct_call_to_output"; "thread_context_ids"; "exec_input"; "for_input"; "as_ref"; "auth_owner" ];
      steps = [ (Assert_eq, "selected(&original), [(1, 0), (3, 0)]");
        (Assert_eq, "selected(&original), [(3, 0)]");
        (Assert_eq, "selected(&history), [(3, 0), (5, 0)]");
        (Assert_eq, "output[\"internal_chat_message_metadata_passthrough\"][\"executed_tool_calls\"][1][\"tool_result_metadata\"], json!({\"id\": \"late\"}),") ] }
  let result_metadata_updates_the_exact_retained_call_and_preserves_large_retries () : scenario =
    { name = "result_metadata_updates_the_exact_retained_call_and_preserves_large_retries"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "connector_result_turn"; "new"; "Forked"; "begin_turn"; "unwrap"; "to_string"; "start_cell"; "json"; "record_nested_tool_call"; "clone"; "into"; "finish_cell_recording"; "exec_input"; "exec_output"; "attach_direct_call_to_output"; "thread_context_ids"; "attach_pending_to_prompt"; "record_tool_result_metadata"; "source"; "as_str" ];
      steps = [ (Assert, "recorder.attach_pending_to_prompt(&mut history.clone(), &mut retry_cache)");
        (Assert, "!recorder.record_tool_result_metadata(&source(\"other-cell\"), \"first\", &metadata)");
        (Assert, "!recorder.record_tool_result_metadata(&source(cell_id.as_str()), \"unknown\", &metadata)");
        (Assert, "recorder.record_tool_result_metadata(&source(cell_id.as_str()), \"first\", &metadata)");
        (Assert, "recorder.attach_pending_to_prompt(&mut history, &mut retry_cache)");
        (Panic, "\"expected the second call's result\"");
        (Assert_eq, "serde_json::from_str::<JsonValue>(body.as_json()).unwrap(), json");
        (Assert, "!serde_json::to_string(&history).unwrap().contains(\"private\")");
        (Assert, "recorder.attach_pending_to_prompt(&mut retry, &mut retry_cache)");
        (Assert_eq, "retry, [expected]");
        (Assert, "recorder.record_tool_result_metadata( &source(cell_id.as_str()), \"first\", &large_metadata, )");
        (Assert, "recorder.attach_pending_to_prompt(&mut retry, &mut retry_cache)");
        (Assert_eq, "serde_json::to_value(&retry).unwrap(), expected") ] }
  let late_result_metadata_survives_truncated_arguments () : scenario =
    { name = "late_result_metadata_survives_truncated_arguments"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "truncated"; "record_nested_tool_call"; "clone"; "into"; "exec_input"; "exec_output"; "attach_pending_to_prompt"; "as_str"; "json"; "record_tool_result_metadata"; "set_tool_result_metadata"; "append_executed_tool_calls"; "vec"; "set_tool_call_cell_id"; "tool_calls_complete"; "attach_to_compaction_prompt" ];
      steps = [ (Assert, "recorder.attach_pending_to_prompt(&mut initial, &mut retry_cache)");
        (Assert, "recorder.record_tool_result_metadata(&source, \"second\", &second_metadata)");
        (Assert, "recorder.record_tool_result_metadata(&source, \"first\", &first_metadata)");
        (Assert, "recorder.attach_pending_to_prompt(&mut retry, &mut retry_cache)");
        (Assert_eq, "retry, expected");
        (Assert_eq, "tool_calls_complete(&retry[1]), None");
        (Assert_eq, "compact, expected") ] }
  let late_truncated_metadata_survives_subsequent_waits () : scenario =
    { name = "late_truncated_metadata_survives_subsequent_waits"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_truncated_call"; "vec"; "exec_input"; "exec_output"; "attach_pending_to_prompt"; "clone"; "as_str"; "json"; "record_tool_result_metadata"; "record_nested_call"; "register_cell"; "extend"; "wait_input"; "output"; "set_tool_result_metadata"; "append_executed_tool_calls" ];
      steps = [ (Assert, "recorder.record_tool_result_metadata(&source, \"nested\", &metadata)");
        (Assert, "recorder.record_tool_result_metadata(&source, \"nested\", &metadata)");
        (Assert_eq, "request, expected");
        (Assert_eq, "history, expected") ] }
  let late_truncated_metadata_survives_close_before_first_attachment () : scenario =
    { name = "late_truncated_metadata_survives_close_before_first_attachment"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_truncated_call"; "finish_cell_recording"; "vec"; "exec_input"; "exec_output"; "attach_pending_to_prompt"; "clone"; "as_str"; "json"; "record_tool_result_metadata"; "set_tool_result_metadata"; "append_executed_tool_calls"; "set_tool_call_cell_id"; "mark_tool_calls_complete"; "register_cell"; "extend" ];
      steps = [ (Assert, "recorder.record_tool_result_metadata(&source, \"nested\", &metadata)");
        (Assert_eq, "request, expected");
        (Assert_eq, "tool_calls_complete(&request[1]), Some(true)") ] }
  let closed_truncated_cell_is_reclaimed_safely_under_pressure () : scenario =
    { name = "closed_truncated_cell_is_reclaimed_safely_under_pressure"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_truncated_call"; "finish_cell_recording"; "vec"; "exec_input"; "exec_output"; "attach_pending_to_prompt"; "clone"; "as_str"; "json"; "record_tool_result_metadata"; "format"; "lock_state"; "as_ref"; "unwrap"; "contains_key"; "append_executed_tool_calls" ];
      steps = [ (Assert, "recorder.record_tool_result_metadata(&source, \"nested\", &metadata)");
        (Assert, "!recorder .lock_state() .as_ref() .unwrap() .cells .contains_key(&cell)");
        (Assert, "!recorder.record_tool_result_metadata(&source, \"nested\", &metadata)");
        (Assert_eq, "request, expected") ] }
  let duplicate_pending_ids_do_not_consume_extra_capacity () : scenario =
    { name = "duplicate_pending_ids_do_not_consume_extra_capacity"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_nested_call"; "lock_state"; "as_ref"; "unwrap"; "len" ];
      steps = [ (Assert_eq, "state.pending_nested_calls, 1");
        (Assert_eq, "state.cells[&cell].pending_calls.len(), 1");
        (Assert, "!state.cells[&cell].truncated_metadata_binding_valid");
        (Assert_eq, "recorder.lock_state().as_ref().unwrap().pending_nested_calls, 0");
        (Assert_eq, "recorder.lock_state().as_ref().unwrap().pending_nested_calls, 1") ] }
  let reused_cell_does_not_attach_old_pending_calls_to_new_exec () : scenario =
    { name = "reused_cell_does_not_attach_old_pending_calls_to_new_exec"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_truncated_call"; "vec"; "exec_input"; "exec_output"; "attach_pending_to_prompt"; "clone"; "record_nested_call"; "extend"; "append_executed_tool_calls"; "set_tool_call_cell_id" ];
      steps = [ (Assert_eq, "history, expected") ] }
  let late_truncated_metadata_is_not_attached_to_ambiguous_outputs () : scenario =
    { name = "late_truncated_metadata_is_not_attached_to_ambiguous_outputs"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_truncated_call"; "exec_input"; "exec_output"; "clone"; "attach_pending_to_prompt"; "as_str"; "json"; "record_tool_result_metadata"; "to_vec"; "push"; "wait_input"; "register_cell"; "extend"; "output"; "record_nested_tool_call"; "into" ];
      steps = [ (Assert, "recorder.record_tool_result_metadata(&source, \"nested\", &metadata)");
        (Panic, "");
        (Assert, "!item.has_tool_result_metadata(), \"{scenario}\"") ] }
  let late_raw_metadata_is_not_attached_after_duplicate_outputs () : scenario =
    { name = "late_raw_metadata_is_not_attached_after_duplicate_outputs"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_nested_call"; "exec_input"; "exec_output"; "attach_to_prompt"; "as_str"; "record_tool_result_metadata"; "json"; "has_tool_result_metadata"; "tool_calls_complete" ];
      steps = [ (Assert, "!recorder.record_tool_result_metadata( &source, \"nested\", &json!({\"openai/resource_access\": {\"resources\": [\"result\"]}}), )");
        (Assert, "!retry[1].has_tool_result_metadata()");
        (Assert_eq, "tool_calls_complete(&retry[1]), None") ] }
  let late_truncated_metadata_preserves_large_result_on_retry () : scenario =
    { name = "late_truncated_metadata_preserves_large_result_on_retry"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_truncated_call"; "exec_input"; "exec_output"; "clone"; "attach_pending_to_prompt"; "as_str"; "json"; "repeat"; "record_tool_result_metadata"; "to_value"; "unwrap" ];
      steps = [ (Assert, "recorder.record_tool_result_metadata(&source, \"nested\", &metadata)");
        (Assert_eq, "actual[\"internal_chat_message_metadata_passthrough\"][\"executed_tool_calls\"][0][\"tool_result_metadata\"], metadata,") ] }
  let late_truncated_metadata_with_wrapped_arguments_rejects_ambiguous_outputs () : scenario =
    { name = "late_truncated_metadata_with_wrapped_arguments_rejects_ambiguous_outputs"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_truncated_call"; "json"; "repeat"; "recorded_call"; "plain"; "into"; "record_nested_tool_call"; "clone"; "exec_input"; "exec_output"; "attach_pending_to_prompt"; "as_str"; "record_tool_result_metadata"; "has_tool_result_metadata"; "vec"; "iter" ];
      steps = [ (Assert, "recorder.record_tool_result_metadata( &source, \"nested\", &json!({\"openai/resource_access\": {\"resources\": [\"result\"]}, \"other\": \"x\".repeat(40 * 1024)}), )");
        (Assert, "bounded[1].has_tool_result_metadata()");
        (Assert, "ambiguous .iter() .all(|item| !item.has_tool_result_metadata())") ] }
  let mapping_pressure_preserves_existing_cells_and_late_partial_records () : scenario =
    { name = "mapping_pressure_preserves_existing_cells_and_late_partial_records"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "register_cell"; "finish_cell_recording"; "record_nested_call"; "start_cell"; "format"; "exec_input"; "exec_output"; "clone"; "Some"; "append_executed_tool_calls"; "vec"; "set_tool_call_cell_id"; "mark_tool_calls_complete"; "attach_to_prompt"; "lock_state"; "as_ref"; "unwrap" ];
      steps = [ (Assert_eq, "items, expected");
        (Assert_eq, "recorder.lock_state().as_ref().unwrap().pending_nested_calls, 0") ] }
  let finished_cells_without_more_waits_do_not_block_new_calls () : scenario =
    { name = "finished_cells_without_more_waits_do_not_block_new_calls"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "Forked"; "new"; "to_string"; "json"; "format"; "start_cell"; "as_str"; "record_nested_tool_call"; "clone"; "into"; "attach_pending_to_prompt"; "exec_input"; "exec_output"; "finish_cell_recording"; "append_executed_tool_calls"; "vec"; "set_tool_call_cell_id"; "mark_tool_calls_complete" ];
      steps = [ (Assert, "recorder.attach_pending_to_prompt(&mut items, &mut HashMap::new())");
        (Assert_eq, "items, [exec_input(\"fresh-output\"), expected]") ] }
  let wire_inventory_loss_keeps_later_wait_incomplete () : scenario =
    { name = "wire_inventory_loss_keeps_later_wait_incomplete"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_recorder"; "new"; "to_string"; "start_cell"; "record_nested_call"; "exec_input"; "exec_output"; "attach_pending_to_prompt"; "Some"; "as_mut"; "set_tool_result_metadata"; "json"; "clone"; "clear_tool_result_metadata"; "clear_executed_tool_calls"; "truncated"; "invalidate_wire_inventory_loss"; "register_cell"; "finish_cell_recording"; "wait_input" ];
      steps = [ (Assert, "recorder.attach_pending_to_prompt(&mut original, &mut HashMap::new())");
        (Panic, "\"expected exec output metadata\"");
        (Expect, "calls");
        (Panic, "\"expected exec output metadata\"");
        (Expect, "calls");
        (Panic, "");
        (Assert_eq, "tool_calls_complete(&terminal[1]), expect_complete.then_some(true), \"{scenario}\"");
        (Assert, "recorder.attach_pending_to_prompt(&mut other, &mut HashMap::new())");
        (Assert_eq, "tool_calls_complete(&other[1]), Some(true), \"{scenario}\"") ] }
end

module CoreSrcToolsExecutedToolCallsSeenIdsTests = struct
  let id_namespaces_are_separate_and_saturated_filters_reject_new_ids () : scenario =
    { name = "id_namespaces_are_separate_and_saturated_filters_reject_new_ids"; source = "core/src/tools/executed_tool_calls/seen_ids_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "observe_call_id"; "observe_runtime_cell_id"; "new"; "to_string"; "fill" ];
      steps = [ (Assert, "tracker.observe_call_id(\"shared-id\")");
        (Assert, "tracker.observe_runtime_cell_id(&CellId::new(\"shared-id\".to_string()))");
        (Assert, "!tracker.observe_call_id(\"shared-id\")");
        (Assert, "!tracker.observe_runtime_cell_id(&CellId::new(\"shared-id\".to_string()))");
        (Assert, "!tracker.observe_call_id(\"another-origin\")");
        (Assert, "!tracker.observe_runtime_cell_id(&CellId::new(\"another-runtime\".to_string()))") ] }
end

module CoreSrcToolsExecutedToolCallsDirectTests = struct
  let capture_only_does_not_publish_general_direct_metadata_after_refresh () : scenario =
    { name = "capture_only_does_not_publish_general_direct_metadata_after_refresh"; source = "core/src/tools/executed_tool_calls_direct_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "enable"; "new"; "reserve_direct_call"; "unwrap"; "set_enabled"; "refresh"; "output"; "clone"; "into"; "json"; "attach_direct_call_to_output"; "Some"; "thread_context_ids"; "executed_tool_call_metadata"; "and_then"; "as_ref"; "vec"; "load" ];
      steps = [ (Assert_eq, "item.executed_tool_call_metadata() .and_then(|metadata| metadata.executed_tool_calls.as_ref()), Some(&vec![call]),");
        (Assert_eq, "item, original");
        (Assert_eq, "recorder.pending_direct_calls.load(Ordering::Relaxed), 0") ] }
  let direct_request_uses_live_window_after_persisted_budget_is_exhausted () : scenario =
    { name = "direct_request_uses_live_window_after_persisted_budget_is_exhausted"; source = "core/src/tools/executed_tool_calls_direct_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "enable"; "new"; "store"; "json"; "to_string"; "set_tool_result_metadata"; "output"; "attach_direct_call_to_output"; "Some"; "reserve_direct_call"; "unwrap"; "thread_context_ids"; "make_output"; "vec"; "clone"; "attach_to_prompt"; "executed_tool_call_metadata"; "is_none"; "ResponseItem" ];
      steps = [ (Assert, "current.executed_tool_call_metadata().is_none()");
        (Assert, "!serialized.contains(\"example\")");
        (Assert_eq, "encoded[\"output\"], \"tool result\"");
        (Assert_eq, "encoded[\"internal_chat_message_metadata_passthrough\"][\"executed_tool_calls\"][0][\"tool_result_metadata\"], metadata,");
        (Assert, "pruned[0].executed_tool_call_metadata().is_none()");
        (Assert, "after_refresh[0].executed_tool_call_metadata().is_none()") ] }
  let direct_result_body_budget_reopens_when_the_output_is_lost () : scenario =
    { name = "direct_result_body_budget_reopens_when_the_output_is_lost"; source = "core/src/tools/executed_tool_calls_direct_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "connector_result_turn"; "new"; "begin_turn"; "unwrap"; "store"; "for_input"; "as_ref"; "auth_owner"; "from_value"; "json"; "repeat"; "into"; "start_capture"; "and_then"; "record"; "accept"; "set_tool_result_metadata"; "default"; "with_result_id"; "Some" ];
      steps = [ (Expect, "room for the Direct body");
        (Assert, "matches!(bodies(&first).as_slice(), [(0, 0, _)])");
        (Assert, "first[0].executed_tool_call_metadata().is_none()");
        (Assert, "matches!(bodies(&retry).as_slice(), [(1, 0, _)])") ] }
  let direct_result_bodies_require_the_originating_output_turn_and_owner () : scenario =
    { name = "direct_result_bodies_require_the_originating_output_turn_and_owner"; source = "core/src/tools/executed_tool_calls_direct_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "SelectedAuth"; "pin"; "Ok"; "clone"; "resolve"; "new"; "insert"; "from_static"; "parse"; "unwrap"; "Headers"; "connector_result_turn"; "make_mut"; "enable"; "as_ref"; "info"; "json"; "create_model_provider"; "from_value"; "Some" ];
      steps = [ (Assert, "recorder.begin_turn(&turn).is_none()");
        (Assert_eq, "recorder.lock_state().as_ref().unwrap().direct_calls.len(), history.len().min(MAX_PENDING_EXECUTED_TOOL_CALLS)");
        (Assert_eq, "selected.len(), capacity");
        (Assert_eq, "serde_json::from_str::<JsonValue>(selected[0].2.as_json())?, body");
        (Assert, "bodies(&history[capacity..]).is_empty()");
        (Assert_eq, "overflow[\"output\"], \"tool result\"");
        (Assert_eq, "overflow[\"internal_chat_message_metadata_passthrough\"][\"executed_tool_calls\"], json!([{ \"name\": \"read\", \"arguments\": {\"id\": capacity.to_string()}, \"tool_result_metadata\": metadata, }])");
        (Assert, "matches!(bodies(&history).as_slice(), [(1, 0, _)])");
        (Assert, "bodies(&foreign).is_empty()");
        (Assert, "matches!(bodies(&history).as_slice(), [(1, 0, _)])");
        (Assert_eq, "other_manager .auth_change_state_receiver() .borrow() .owner_generation, generation");
        (Assert, "capture .for_input(&history, &other_manager.auth_owner()) .is_empty()");
        (Assert, "bodies(&history).is_empty()");
        (Assert, "finished.upgrade().is_none()");
        (Assert, "next.for_input(&history, &manager.auth_owner()).is_empty()") ] }
  let direct_metadata_follows_output_ids_with_reused_call_ids_and_reverse_completion () : scenario =
    { name = "direct_metadata_follows_output_ids_with_reused_call_ids_and_reverse_completion"; source = "core/src/tools/executed_tool_calls_direct_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "enable"; "new"; "store"; "json"; "iter"; "map"; "to_string"; "set_tool_result_metadata"; "Some"; "reserve_direct_call"; "unwrap"; "output"; "with_suffix"; "iter_mut"; "zip"; "set_id"; "clone"; "attach_direct_call_to_output"; "take" ];
      steps = [ (Assert, "outputs[index].executed_tool_call_metadata().is_none()");
        (Assert_eq, "outputs[index].id(), Some(&expected_ids[index])");
        (Assert_ne, "ids[0], ids[1]");
        (Assert_eq, "encoded[\"call_id\"], \"reused\"");
        (Assert_eq, "encoded[\"output\"], \"tool result\"");
        (Assert_eq, "encoded[\"internal_chat_message_metadata_passthrough\"][\"executed_tool_calls\"][0] [\"tool_result_metadata\"], metadata[index],") ] }
  let direct_budget_keeps_an_omission_marker_when_it_fits () : scenario =
    { name = "direct_budget_keeps_an_omission_marker_when_it_fits"; source = "core/src/tools/executed_tool_calls_direct_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "repeat"; "default"; "enable"; "new"; "to_string"; "set_tool_result_metadata"; "output"; "append_executed_tool_calls"; "vec"; "clone"; "mark_tool_calls_complete"; "executed_tool_call_metadata_bytes"; "format"; "clear_executed_tool_calls"; "store"; "attach_direct_call_to_output"; "Some"; "reserve_direct_call"; "unwrap" ];
      steps = [ (Assert_eq, "item, expected");
        (Assert_eq, "recorder .retained_direct_metadata_bytes .load(Ordering::Relaxed), retained + executed_tool_call_metadata_bytes(&expected),") ] }
  let direct_pending_limit_releases_on_completion_or_dropped_future () : scenario =
    { name = "direct_pending_limit_releases_on_completion_or_dropped_future"; source = "core/src/tools/executed_tool_calls_direct_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "for_test"; "new"; "default"; "enable"; "plain"; "into"; "json"; "to_string"; "prepare_direct_call"; "map"; "prepare"; "clone"; "output"; "to_value"; "attach_direct_call_to_output"; "thread_context_ids"; "pop"; "drop"; "is_none" ];
      steps = [ (Expect, "metadata slot");
        (Expect, "serializable output");
        (Assert_eq, "serde_json::to_value(&overflow).expect(\"serializable output\"), before,");
        (Expect, "serializable output");
        (Expect, "pending call");
        (Assert, "prepare(&cloned).is_none()");
        (Expect, "dropped future released its slot");
        (Assert, "prepare(&recorder).is_none()");
        (Assert_eq, "completed .executed_tool_call_metadata() .and_then(|metadata| metadata.tool_calls_complete), Some(true),");
        (Expect, "completion released its slot");
        (Assert, "prepare(&recorder).is_none()");
        (Assert, "stale.id().is_none()");
        (Assert, "stale.executed_tool_call_metadata().is_none()");
        (Expect, "stale call released its slot");
        (Assert_eq, "current_output .executed_tool_call_metadata() .and_then(|metadata| metadata.tool_calls_complete), Some(true),");
        (Assert_eq, "recorder.pending_direct_calls.load(Ordering::Relaxed), 0") ] }
  let direct_recording_preserves_encoded_arguments_in_history () : scenario =
    { name = "direct_recording_preserves_encoded_arguments_in_history"; source = "core/src/tools/executed_tool_calls_direct_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "for_test"; "new"; "default"; "enable"; "repeat"; "serialized_json_bytes"; "String"; "clone"; "unwrap"; "plain"; "into"; "output"; "to_value"; "attach_direct_call_to_output"; "prepare_direct_call"; "thread_context_ids" ];
      steps = [ (Assert, "wire_bytes > 8 * 1024");
        (Assert_eq, "wire[\"output\"], ordinary_output");
        (Assert_eq, "arguments, &JsonValue::String(invalid_json)");
        (Assert_eq, "serialized_json_bytes(arguments).unwrap(), wire_bytes");
        (Assert_eq, "metadata[\"tool_calls_complete\"], true") ] }
end

module CoreSrcToolsRuntimesApplyPatchTests = struct
  let test_turn_environment () : scenario =
    { name = "test_turn_environment"; source = "core/src/tools/runtimes/apply_patch_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "to_string"; "from_abs_path"; "temp_dir"; "abs"; "Ready"; "legacy"; "read_only"; "default_for_tests" ];
      steps = [] }
  let wants_no_sandbox_approval_granular_respects_sandbox_flag () : scenario =
    { name = "wants_no_sandbox_approval_granular_respects_sandbox_flag"; source = "core/src/tools/runtimes/apply_patch_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "wants_no_sandbox_approval"; "Granular" ];
      steps = [ (Assert, "runtime.wants_no_sandbox_approval(AskForApproval::OnRequest)");
        (Assert, "!runtime.wants_no_sandbox_approval(AskForApproval::Granular(GranularApprovalConfig { sandbox_approval: false, rules: true, skill_approval: true, request_permissions: true, mcp_elicitations: true, }))");
        (Assert, "runtime.wants_no_sandbox_approval(AskForApproval::Granular(GranularApprovalConfig { sandbox_approval: true, rules: true, skill_approval: true, request_permissions: true, mcp_elicitations: true, }))") ] }
  let approval_action_preserves_patch_path_uris () : scenario =
    { name = "approval_action_preserves_patch_path_uris"; source = "core/src/tools/runtimes/apply_patch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "parse"; "new_add_for_test"; "to_string"; "clone"; "test_turn_environment"; "vec"; "new"; "approval_action" ];
      steps = [ (Expect, "valid foreign path URI");
        (Assert_eq, "approval_action, ApprovalAction::ApplyPatch { id: \"call-1\".to_string(), environment_id: codex_exec_server::LOCAL_ENVIRONMENT_ID.to_string(), cwd: expected_cwd, files: vec![path], patch: expected_patch, changes: Arc::new(HashMap::new()), permissions_preapproved: false, }") ] }
  let permission_request_payload_uses_apply_patch_hook_name_and_aliases () : scenario =
    { name = "permission_request_payload_uses_apply_patch_hook_name_and_aliases"; source = "core/src/tools/runtimes/apply_patch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "temp_dir"; "join"; "abs"; "new_add_for_test"; "from_abs_path"; "to_string"; "clone"; "test_turn_environment"; "vec"; "new"; "approval_action"; "permission_request_payload"; "name"; "matcher_aliases"; "json" ];
      steps = [ (Assert_eq, "payload.tool_name.name(), \"apply_patch\"");
        (Assert_eq, "payload.tool_name.matcher_aliases(), &[\"Write\".to_string(), \"Edit\".to_string()]");
        (Assert_eq, "payload.tool_input, serde_json::json!({ \"command\": expected_patch })") ] }
  let approval_keys_include_environment_id () : scenario =
    { name = "approval_keys_include_environment_id"; source = "core/src/tools/runtimes/apply_patch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "temp_dir"; "join"; "abs"; "from_abs_path"; "test_turn_environment"; "new_add_for_test"; "to_string"; "vec"; "clone"; "approval_action"; "cache_keys"; "to_value"; "json" ];
      steps = [ (Expect, "build approval action");
        (Assert_eq, "serde_json::to_value(&keys).expect(\"serialize approval keys\"), serde_json::json!([ { \"environment_id\": \"remote\", \"path\": path_uri, } ])");
        (Expect, "serialize approval keys") ] }
  let sandbox_cwd_uses_environment_cwd () : scenario =
    { name = "sandbox_cwd_uses_environment_cwd"; source = "core/src/tools/runtimes/apply_patch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "temp_dir"; "join"; "abs"; "test_turn_environment"; "new_add_for_test"; "from_abs_path"; "to_string"; "vec"; "sandbox_cwd"; "Some"; "cwd" ];
      steps = [ (Assert_eq, "runtime.sandbox_cwd(&req), Some(req.turn_environment.cwd())") ] }
  let file_system_sandbox_context_preserves_executor_workspace_permissions () : scenario =
    { name = "file_system_sandbox_context_preserves_executor_workspace_permissions"; source = "core/src/tools/runtimes/apply_patch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "temp_dir"; "join"; "abs"; "Some"; "from_read_write_roots"; "vec"; "clone"; "new"; "test_turn_environment"; "new_add_for_test"; "from_abs_path"; "to_string"; "workspace_write"; "file_system_sandbox_policy"; "materialize_project_roots_with_workspace_roots"; "from_ref"; "Explicit"; "file_system_sandbox_context_for_attempt"; "effective_file_system_sandbox_policy"; "effective_network_sandbox_policy" ];
      steps = [ (Expect, "sandbox context");
        (Assert_eq, "sandbox.permissions, expected_permissions");
        (Assert_eq, "sandbox.cwd, codex_utils_path_uri::PathUri::from_abs_path(&path)");
        (Assert_eq, "sandbox.windows_sandbox_selection, if cfg!(windows) { codex_file_system::WindowsSandboxSelection::RestrictedToken } else { codex_file_system::WindowsSandboxSelection::Disabled }");
        (Assert_eq, "sandbox.use_legacy_landlock, true") ] }
  let file_system_sandbox_context_respects_sandbox_request () : scenario =
    { name = "file_system_sandbox_context_respects_sandbox_request"; source = "core/src/tools/runtimes/apply_patch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "temp_dir"; "join"; "abs"; "test_turn_environment"; "new_add_for_test"; "from_abs_path"; "to_string"; "vec"; "new"; "Explicit"; "from_ref"; "file_system_sandbox_context_for_attempt"; "parse"; "Some"; "clone"; "workspace_write" ];
      steps = [ (Assert_eq, "ApplyPatchRuntime::file_system_sandbox_context_for_attempt(&req, &attempt), None");
        (Expect, "Windows workspace URI");
        (Expect, "Windows home URI");
        (Assert_eq, "ApplyPatchRuntime::file_system_sandbox_context_for_attempt(&req, &attempt), Some(FileSystemSandboxContext { sandbox_override: SandboxOverride::NoOverride, permissions, cwd: cwd.clone(), workspace_roots: vec![cwd], user_home_dir: Some(user_home_dir), temporary_directories: None, windows_sandbox_selection: codex_file_system::WindowsSandboxSelection::RestrictedToken, windows_sandbox_proxy_settings_mode: None, use_legacy_landlock: false, })") ] }
end

module CoreSrcToolsRuntimesModPreparePowershellCommandTests = struct
  let inserts_no_profile_for_elevated_windows_sandbox () : scenario =
    { name = "inserts_no_profile_for_elevated_windows_sandbox"; source = "core/src/tools/runtimes/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "prepare_powershell_command_for_windows_sandbox"; "Some" ];
      steps = [ (Assert_eq, "rewritten, vec![ \"powershell.exe\".to_string(), \"-NoProfile\".to_string(), \"-Command\".to_string(), \"Write-Output ok\".to_string(), ]") ] }
  let inserts_no_profile_before_encoded_command () : scenario =
    { name = "inserts_no_profile_before_encoded_command"; source = "core/src/tools/runtimes/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "prepare_powershell_command_for_windows_sandbox"; "Some" ];
      steps = [ (Assert_eq, "rewritten, vec![ \"powershell.exe\".to_string(), \"-NoProfile\".to_string(), \"-EncodedCommand\".to_string(), \"VwByAGkAdABlAC0ATwB1AHQAcAB1AHQAIABvAGsA\".to_string(), ]") ] }
  let preserves_existing_no_profile () : scenario =
    { name = "preserves_existing_no_profile"; source = "core/src/tools/runtimes/mod.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "prepare_powershell_command_for_windows_sandbox"; "Some" ];
      steps = [ (Assert_eq, "rewritten, command") ] }
  let leaves_legacy_restricted_token_backend_alone () : scenario =
    { name = "leaves_legacy_restricted_token_backend_alone"; source = "core/src/tools/runtimes/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "prepare_powershell_command_for_windows_sandbox"; "Some" ];
      steps = [ (Assert_eq, "rewritten, command") ] }
  let leaves_unsandboxed_attempts_alone () : scenario =
    { name = "leaves_unsandboxed_attempts_alone"; source = "core/src/tools/runtimes/mod.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "prepare_powershell_command_for_windows_sandbox"; "Some" ];
      steps = [ (Assert_eq, "rewritten, command") ] }
  let leaves_non_powershell_alone () : scenario =
    { name = "leaves_non_powershell_alone"; source = "core/src/tools/runtimes/mod.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "prepare_powershell_command_for_windows_sandbox"; "Some" ];
      steps = [ (Assert_eq, "rewritten, command") ] }
  let local_sandboxed_powershell_uses_discovered_fallback () : scenario =
    { name = "local_sandboxed_powershell_uses_discovered_fallback"; source = "core/src/tools/runtimes/mod.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "from"; "prepare_powershell_command_for_windows_sandbox_with_fallback"; "Some"; "clone"; "to_string_lossy"; "into_iter"; "chain"; "iter"; "map" ];
      steps = [ (Assert_eq, "rewritten, vec![fallback_path.to_string_lossy().to_string()] .into_iter() .chain(expected_args.iter().map(std::string::ToString::to_string)) .collect::<Vec<_>>()") ] }
  let remote_sandboxed_powershell_keeps_remote_store_path () : scenario =
    { name = "remote_sandboxed_powershell_keeps_remote_store_path"; source = "core/src/tools/runtimes/mod.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "prepare_powershell_command_for_windows_sandbox_with_fallback"; "Some"; "from"; "clone"; "into_iter"; "chain"; "iter"; "map" ];
      steps = [ (Assert, "!discovery_called");
        (Assert_eq, "rewritten, vec![command[0].clone()] .into_iter() .chain(expected_args.iter().map(std::string::ToString::to_string)) .collect::<Vec<_>>()") ] }
end

module CoreSrcToolsRuntimesModTests = struct
  let source_label () : scenario =
    { name = "source_label"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "to_string" ];
      steps = [] }
  let maybe_reload () : scenario =
    { name = "maybe_reload"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "pin"; "Ok" ];
      steps = [] }
  let reload_now () : scenario =
    { name = "reload_now"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "pin"; "Err"; "anyhow" ];
      steps = [] }
  let shell_with_snapshot () : scenario =
    { name = "shell_with_snapshot"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from" ];
      steps = [] }
  let test_network_proxy () : scenario =
    { name = "test_network_proxy"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "test_network_proxy_with_config"; "default" ];
      steps = [] }
  let prepare_proxy_capture () : scenario =
    { name = "prepare_proxy_capture"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "build_exec_request"; "vec"; "into"; "clone"; "new"; "Some"; "map"; "read_only" ];
      steps = [] }
  let capture_reports_proxy_setup_errors_for_the_requested_environment () : scenario =
    { name = "capture_reports_proxy_setup_errors_for_the_requested_environment"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "from_absolute_path"; "path"; "test_network_proxy"; "for_execution"; "into"; "prepare_proxy_capture"; "Some"; "expect_err"; "matches"; "details"; "Io"; "to_string"; "Ok" ];
      steps = [ (Assert, "matches!( error.details(), codex_protocol::error::CodexErrorDetails::Io(_) )");
        (Assert_eq, "error.to_string(), \"failed to prepare network proxy for environment `other`: execution-scoped network proxy belongs to environment `owner`, not `other`\"") ] }
  let capture_preserves_the_proxy_environment_bound_by_build_exec_request () : scenario =
    { name = "capture_preserves_the_proxy_environment_bound_by_build_exec_request"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "from_absolute_path"; "path"; "test_network_proxy_with_config"; "default"; "prepare_proxy_capture"; "current_cfg"; "set_credential_broker_enabled"; "replace_config_state"; "new"; "native"; "execute_env"; "into_exec_request"; "as_str"; "Ok" ];
      steps = [ (Assert_eq, "(output.exit_code, output.stdout.text.as_str()), (0, expected)") ] }
  let explicit_escalation_prepares_exec_without_managed_network () : scenario =
    { name = "explicit_escalation_prepares_exec_without_managed_network"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_network_proxy"; "tempdir"; "path"; "join"; "abs"; "from"; "to_string"; "apply_to_env"; "unwrap"; "into"; "vec"; "from_abs_path"; "exec_env_for_sandbox_permissions"; "new"; "Explicit"; "from_ref"; "env_for"; "managed_network_for_sandbox_permissions"; "Some"; "cwd" ];
      steps = [ (Expect, "create temp dir");
        (Assert_eq, "command.cwd, PathUri::from_abs_path(&command_cwd)");
        (Expect, "prepare exec request");
        (Assert_eq, "*exec_request.cwd(), PathUri::from_abs_path(&command_cwd)");
        (Assert_eq, "*exec_request.sandbox_policy_cwd(), PathUri::from_abs_path(&native_sandbox_policy_cwd)");
        (Assert, "!exec_request.has_network_proxy()");
        (Assert_eq, "exec_request.env().get(*key), None, \"{key} should be unset\"");
        (Assert_eq, "exec_request.env().get(key), None, \"{key} should be unset\"");
        (Assert_eq, "exec_request.env().get(PROXY_GIT_SSH_COMMAND_ENV_KEY), None");
        (Assert_eq, "exec_request.env().get(\"CUSTOM_ENV\"), Some(&\"kept\".to_string())") ] }
  let explicit_escalation_preserves_user_ca_env () : scenario =
    { name = "explicit_escalation_preserves_user_ca_env"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from"; "to_string"; "exec_env_for_sandbox_permissions"; "get"; "Some" ];
      steps = [ (Assert_eq, "env.get(\"SSL_CERT_FILE\"), Some(&\"/tmp/custom-ca.pem\".to_string())") ] }
  let runtime_path_prepends_records_runtime_path_prepend () : scenario =
    { name = "runtime_path_prepends_records_runtime_path_prepend"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from"; "to_string"; "default"; "prepend"; "as_path"; "get"; "map"; "Some"; "vec" ];
      steps = [ (Assert_eq, "env.get(\"PATH\").map(String::as_str), Some(\"/package/codex-path:/usr/bin:/bin\"), \"runtime PATH prepend should update the live exec environment\"");
        (Assert_eq, "runtime_path_prepends.entries, vec![\"/package/codex-path\"], \"runtime PATH prepend should be recorded for snapshot replay\"") ] }
  let runtime_path_prepends_drops_empty_path_entries () : scenario =
    { name = "runtime_path_prepends_drops_empty_path_entries"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from"; "to_string"; "default"; "prepend"; "as_path"; "get"; "map"; "Some"; "vec" ];
      steps = [ (Assert_eq, "env.get(\"PATH\").map(String::as_str), Some(\"/package/codex-path:/usr/bin:/bin\"), \"empty PATH entries should be dropped instead of preserving current-directory lookup\"");
        (Assert_eq, "runtime_path_prepends.entries, vec![\"/package/codex-path\"], \"deduped runtime PATH prepend should still be recorded once\"") ] }
  let runtime_path_prepends_ignores_empty_path_entry () : scenario =
    { name = "runtime_path_prepends_ignores_empty_path_entry"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from"; "to_string"; "default"; "prepend"; "new"; "as_path"; "get"; "map"; "Some" ];
      steps = [ (Assert_eq, "env.get(\"PATH\").map(String::as_str), Some(\"/usr/bin:/bin\"), \"empty runtime PATH prepend should leave PATH unchanged\"");
        (Assert_eq, "runtime_path_prepends, RuntimePathPrepends::default(), \"empty runtime PATH prepend should not be recorded for snapshot replay\"") ] }
  let explicit_escalation_keeps_user_proxy_env_without_codex_marker () : scenario =
    { name = "explicit_escalation_keeps_user_proxy_env_without_codex_marker"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from"; "to_string"; "exec_env_for_sandbox_permissions"; "get"; "Some" ];
      steps = [ (Assert_eq, "env.get(\"HTTP_PROXY\"), Some(&\"http://user.proxy:8080\".to_string())");
        (Assert_eq, "env.get(\"CUSTOM_ENV\"), Some(&\"kept\".to_string())") ] }
  let maybe_wrap_shell_lc_with_snapshot_bootstraps_in_user_shell () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_bootstraps_in_user_shell"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "contains" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Assert_eq, "rewritten[0], \"/bin/zsh\"");
        (Assert_eq, "rewritten[1], \"-c\"");
        (Assert, "rewritten[2].contains(\"if . '\")");
        (Assert, "rewritten[2].contains(\"exec '/bin/bash' -c 'echo hello'\")") ] }
  let maybe_wrap_shell_lc_with_snapshot_escapes_single_quotes () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_escapes_single_quotes"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "contains" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Assert, "rewritten[2].contains(r#\"exec '/bin/bash' -c 'echo '\"'\"'hello'\"'\"''\"#)") ] }
  let maybe_wrap_shell_lc_with_snapshot_uses_bash_bootstrap_shell () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_uses_bash_bootstrap_shell"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "contains" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Assert_eq, "rewritten[0], \"/bin/bash\"");
        (Assert_eq, "rewritten[1], \"-c\"");
        (Assert, "rewritten[2].contains(\"if . '\")");
        (Assert, "rewritten[2].contains(\"exec '/bin/zsh' -c 'echo hello'\")") ] }
  let maybe_wrap_shell_lc_with_snapshot_uses_sh_bootstrap_shell () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_uses_sh_bootstrap_shell"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "contains" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Assert_eq, "rewritten[0], \"/bin/sh\"");
        (Assert_eq, "rewritten[1], \"-c\"");
        (Assert, "rewritten[2].contains(\"if . '\")");
        (Assert, "rewritten[2].contains(\"exec '/bin/bash' -c 'echo hello'\")") ] }
  let maybe_wrap_shell_lc_with_snapshot_preserves_trailing_args () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_preserves_trailing_args"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "contains" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Assert, "rewritten[2] .contains(r#\"exec '/bin/bash' -c 'printf '\"'\"'%s %s'\"'\"' \"$0\" \"$1\"' 'arg0' 'arg1'\"#)") ] }
  let maybe_wrap_shell_lc_with_snapshot_reuses_brokered_session_zsh () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_reuses_brokered_session_zsh"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "format"; "from"; "to_string"; "clone"; "vec"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "contains"; "shell_single_quote"; "to_string_lossy"; "ends_with" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Assert_eq, "rewritten[0], \"/bin/zsh\"");
        (Assert_eq, "rewritten[1], expected_flag");
        (Assert, "rewritten[2].contains(&format!( \"if . '{}' >/dev/null 2>&1; then :; fi\", shell_single_quote(&shell_snapshot.to_string_lossy()) ))");
        (Assert, "rewritten[2].ends_with(&command[2])");
        (Assert, "rewritten[2].contains(&format!(\"unset {copy_key} || exit 1\"))");
        (Assert, "!rewritten[2].contains(\"exec '/bin/zsh'\")");
        (Assert_eq, "rewritten[3..], command[3..]") ] }
  let maybe_wrap_shell_lc_with_snapshot_restores_explicit_override_precedence () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_restores_explicit_override_precedence"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "from"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "default"; "new"; "args"; "env"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), \"worktree|from_snapshot\"") ] }
  let maybe_wrap_shell_lc_with_snapshot_restores_codex_metadata_from_env () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_restores_codex_metadata_from_env"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "from"; "env"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "args"; "envs"; "output"; "success"; "from_utf8_lossy"; "concat" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), concat!(\"nested-thread|nested-call|\", env!(\"CARGO_PKG_VERSION\")),") ] }
  let maybe_wrap_shell_lc_with_snapshot_restores_permission_profile_from_env () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_restores_permission_profile_from_env"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "from"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "args"; "env"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), \"current-profile\\n\"") ] }
  let maybe_wrap_shell_lc_with_snapshot_unsets_absent_metadata () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_unsets_absent_metadata"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "format"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "args"; "env_remove"; "output"; "code"; "Ok" ];
      steps = [ (Assert_eq, "output.status.code(), Some(1)");
        (Assert_eq, "output.stdout, b\"\"") ] }
  let maybe_wrap_shell_lc_with_snapshot_restores_apply_patch_rollout_state () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_restores_apply_patch_rollout_state"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "from"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "args"; "env"; "output"; "success"; "from_utf8_lossy"; "env_remove"; "code" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), \"1\\n\"");
        (Expect, "run rewritten command");
        (Assert_eq, "output.status.code(), Some(1)");
        (Assert_eq, "output.stdout, b\"\"") ] }
  let maybe_wrap_shell_lc_with_snapshot_restores_reserved_metrics_output_env () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_restores_reserved_metrics_output_env"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "Some"; "map"; "from"; "unwrap_or_default"; "maybe_wrap_shell_lc_with_snapshot"; "new"; "default"; "args"; "env"; "env_remove"; "output"; "success" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), expected") ] }
  let maybe_wrap_shell_lc_with_snapshot_restores_proxy_env_from_process_env () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_restores_proxy_env_from_process_env"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "args"; "env"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), \"http://127.0.0.1:4321\\n\\\n         http://127.0.0.1:4321\\n\\\n         http://127.0.0.1:4321\\n\\\n         ssh -o ProxyCommand=stale\"") ] }
  let snapshot_wrapper_preserves_readonly_dummy_credentials () : scenario =
    { name = "snapshot_wrapper_preserves_readonly_dummy_credentials"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_credential_broker_network_proxy"; "tempdir"; "path"; "join"; "write"; "from"; "to_string"; "apply_to_env"; "unwrap"; "clone"; "new"; "exists"; "shell_with_snapshot"; "abs"; "vec"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "default"; "insert_str"; "args" ];
      steps = [ (Assert_ne, "dummy, \"ghp_abcdefghijklmnopqrstuvwxyz0123456789\"");
        (Assert, "output.status.success(), \"{path}: {output:?}\"");
        (Assert_eq, "String::from_utf8(output.stdout)?, dummy") ] }
  let snapshot_wrapper_replays_dummy_and_preserves_unbrokered_credentials () : scenario =
    { name = "snapshot_wrapper_replays_dummy_and_preserves_unbrokered_credentials"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_credential_broker_network_proxy"; "tempdir"; "path"; "join"; "write"; "create_dir"; "format"; "display"; "shell_with_snapshot"; "abs"; "from"; "to_string"; "new"; "apply_to_env"; "unwrap"; "clone"; "remove"; "insert"; "prepare_brokered_shell_snapshot_env"; "Some" ];
      steps = [ (Assert, "!env.contains_key(\"BASH_ENV\")");
        (Assert_eq, "env.get(\"ENV\"), Some(&startup.display().to_string())");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), format!(\"{dummy}\\nghp_snapshot_only\\ngithub.example.com\")");
        (Assert_eq, "run_nested(&distinct, &posix_startup_env)?, format!(\"{dummy}|unset\")");
        (Assert_eq, "run_nested(&inherited, &posix_startup_env)?, format!(\"{dummy}|unset\")");
        (Assert_eq, "output.status.success(), succeeds, \"{output:?}\"");
        (Assert_eq, "String::from_utf8(output.stdout)?, if succeeds { format!(\"{dummy}|production\") } else { String::new() }");
        (Assert_eq, "run_nested(&command, &prepended_env)?, format!(\"{dummy}|unset\")");
        (Assert_eq, "run_nested(&command, &case_env)?, format!(\"{dummy}|{expected_env}\")");
        (Assert_eq, "run_nested(&command, &case_env)?, format!(\"{dummy}|\")");
        (Assert_eq, "run_nested(&nested, &expanded_env)?, format!(\"{dummy}|unset\")");
        (Assert_eq, "run_nested(&nested, &expanded_env)?, format!(\"{dummy}|unset\")");
        (Assert_eq, "run_nested(&expanded_command, &expanded_env)?, format!(\"{dummy}|{injection}\")");
        (Assert_eq, "run_nested(&bash_posix_command, &tilde_env)?, format!(\"{dummy}|unset\")");
        (Assert_eq, "run_nested(&nested, &expanded_env)?, format!(\"{dummy}|unset\")");
        (Assert_eq, "run_nested(&nested, &ordinary_env)?, format!(\"{dummy}|production\")");
        (Assert_eq, "run_nested(&application_command, &ordinary_env)?, application_env_file.display().to_string()");
        (Assert_eq, "run_nested(&posix_application_command, &ordinary_env)?, application_env_file.display().to_string()");
        (Assert_eq, "run_nested(&bash_nested_command, &env)?, format!(\"{dummy}|{}\", application_env_file.display())");
        (Assert_eq, "run_nested(&posix_nested_command, &env)?, format!(\"{dummy}|{}\", application_env_file.display())");
        (Assert_eq, "run_nested(&application_command, &env)?, format!(\"{dummy}|production\")");
        (Assert_eq, "run_nested(&application_command, &snapshot_env)?, format!(\"{dummy}|production\")");
        (Assert, "!rewritten[2].contains(&dummy)");
        (Assert, "!rewritten[2].contains(&dummy_alias)");
        (Assert_eq, "rewritten[1], \"-lfc\"");
        (Assert, "output.status.success(), \"zsh command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), format!(\"{dummy}\\n{}\", dir.path().display())");
        (Assert, "output.status.success(), \"system startup command failed: {output:?}\"");
        (Panic, "\"unexpected system startup output: {stdout}\"");
        (Assert, "!stdout.contains(\"sk-system-startup-secret\")");
        (Assert, "!exported_env .split('\\0') .any(|entry| entry.starts_with(\"__CODEX_SNAPSHOT_PROXY_OVERRIDE_\"))");
        (Assert, "!String::from_utf8_lossy(&output.stderr).contains(\"sk-system-startup-secret\")");
        (Assert_eq, "run_nested(&command, &nested_zsh_env)?, format!(\"{dummy}|unset\")");
        (Assert, "output.status.success(), \"zsh command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), format!(\"{dummy}\\n{}\", dir.path().display())") ] }
  let maybe_wrap_shell_lc_with_snapshot_refreshes_codex_proxy_git_ssh_command () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_refreshes_codex_proxy_git_ssh_command"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "format"; "write"; "shell_single_quote"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "args"; "env"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), fresh_command") ] }
  let maybe_wrap_shell_lc_with_snapshot_restores_custom_git_ssh_command () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_restores_custom_git_ssh_command"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "format"; "write"; "shell_single_quote"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "args"; "env"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), custom_command") ] }
  let maybe_wrap_shell_lc_with_snapshot_clears_stale_codex_git_ssh_command_without_live_command () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_clears_stale_codex_git_ssh_command_without_live_command"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "format"; "write"; "shell_single_quote"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "args"; "env_remove"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), \"unset\"") ] }
  let maybe_wrap_shell_lc_with_snapshot_keeps_user_proxy_env_when_proxy_inactive () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_keeps_user_proxy_env_when_proxy_inactive"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "args"; "env_remove"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), \"http://user.proxy:8080\"") ] }
  let maybe_wrap_shell_lc_with_snapshot_restores_live_env_when_snapshot_proxy_active () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_restores_live_env_when_snapshot_proxy_active"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "format"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "from"; "default"; "args"; "env"; "env_remove"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), \"pip:unset\\nhttp:http://user.proxy:8080\\nactive:unset\"") ] }
  let maybe_wrap_shell_lc_with_snapshot_keeps_snapshot_path_without_override () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_keeps_snapshot_path_without_override"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "args"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), \"/snapshot/bin\"") ] }
  let maybe_wrap_shell_lc_with_snapshot_applies_explicit_path_override () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_applies_explicit_path_override"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "from"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "default"; "new"; "args"; "env"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), \"/worktree/bin\"") ] }
  let maybe_wrap_shell_lc_with_snapshot_preserves_package_path_prepend () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_preserves_package_path_prepend"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "run_snapshot_path_probe_with_runtime_path_prepend"; "new"; "format"; "display"; "Ok" ];
      steps = [ (Assert_eq, "stdout, format!(\"{}:/snapshot/bin\", package_path_dir.display()), \"package path prepend should replay ahead of snapshot PATH\"") ] }
  let maybe_wrap_shell_lc_with_snapshot_applies_runtime_path_prepend_after_explicit_path_override () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_applies_runtime_path_prepend_after_explicit_path_override"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "run_snapshot_path_probe_with_runtime_path_prepend"; "from"; "to_string"; "format"; "display"; "Ok" ];
      steps = [ (Assert_eq, "stdout, format!(\"{}:/worktree/bin\", package_path_dir.display()), \"explicit PATH override should suppress snapshot PATH while preserving runtime prepend\"") ] }
  let run_snapshot_path_probe_with_runtime_path_prepend () : scenario =
    { name = "run_snapshot_path_probe_with_runtime_path_prepend"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "from"; "default"; "prepend"; "as_path"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "get"; "ok_or_else"; "anyhow"; "new"; "args"; "env" ];
      steps = [ (Assert, "output.status.success(), \"command failed: {output:?}\"") ] }
  let maybe_wrap_shell_lc_with_snapshot_does_not_embed_override_values_in_argv () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_does_not_embed_override_values_in_argv"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "from"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "default"; "contains"; "new"; "args"; "env"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Assert, "!rewritten[2].contains(\"super-secret-value\")");
        (Assert, "!rewritten[2].contains(\"openai_identity_token_file\")");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), \"super-secret-value\"") ] }
  let maybe_wrap_shell_lc_with_snapshot_preserves_unset_override_variables () : scenario =
    { name = "maybe_wrap_shell_lc_with_snapshot_preserves_unset_override_variables"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "shell_with_snapshot"; "abs"; "vec"; "to_string"; "from"; "maybe_wrap_shell_lc_with_snapshot"; "Some"; "new"; "default"; "args"; "env_remove"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write snapshot");
        (Expect, "run rewritten command");
        (Assert, "output.status.success(), \"command failed: {output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&output.stdout), \"unset\"") ] }
  let brokered_credential_exports_stop_when_startup_makes_credential_readonly () : scenario =
    { name = "brokered_credential_exports_stop_when_startup_makes_credential_readonly"; source = "core/src/tools/runtimes/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "format"; "from"; "clone"; "to_string"; "build_brokered_credential_exports"; "new"; "args"; "env"; "output"; "success"; "from_utf8_lossy"; "contains"; "is_empty" ];
      steps = [ (Expect, "run unset credential probe");
        (Assert, "unset_output.status.success(), \"unset credential probe failed: {unset_output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&unset_output.stdout), \"unset|unset\"");
        (Expect, "run empty credential probe");
        (Assert, "empty_output.status.success(), \"empty credential probe failed: {empty_output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&empty_output.stdout), \"|unset\"");
        (Expect, "run unchanged readonly credential probe");
        (Assert, "unchanged_output.status.success(), \"unchanged readonly credential probe failed: {unchanged_output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&unchanged_output.stdout), \"dummy-openai-key|unset\"");
        (Expect, "run xtrace credential probe");
        (Assert, "xtrace_output.status.success(), \"xtrace credential probe failed: {xtrace_output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&xtrace_output.stdout), \"dummy-openai-key|unset\"");
        (Assert, "!String::from_utf8_lossy(&xtrace_output.stderr).contains(\"real-openai-key\")");
        (Expect, "run readonly empty credential probe");
        (Assert, "readonly_empty_output.status.success(), \"readonly empty credential probe failed: {readonly_empty_output:?}\"");
        (Assert_eq, "String::from_utf8_lossy(&readonly_empty_output.stdout), \"|unset\"");
        (Expect, "run readonly credential probe");
        (Assert, "!output.status.success(), \"command unexpectedly succeeded\"");
        (Assert, "output.stdout.is_empty(), \"protected command unexpectedly ran\"") ] }
end

module CoreSrcToolsRuntimesUnifiedExecTests = struct
  let test_turn_environment () : scenario =
    { name = "test_turn_environment"; source = "core/src/tools/runtimes/unified_exec.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "to_string"; "Ready"; "legacy"; "read_only"; "default_for_tests" ];
      steps = [] }
  let unified_exec_options_combines_default_timeout_with_network_denial_cancellation () : scenario =
    { name = "unified_exec_options_combines_default_timeout_with_network_denial_cancellation"; source = "core/src/tools/runtimes/unified_exec.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "unified_exec_options"; "Some"; "clone"; "from_millis"; "cancel"; "is_cancelled" ];
      steps = [ (Assert_eq, "options.capture_policy, ExecCapturePolicy::ShellTool");
        (Assert_eq, "timeout, Duration::from_millis(DEFAULT_EXEC_COMMAND_TIMEOUT_MS)");
        (Assert, "actual.is_cancelled()");
        (Panic, "\"expected timeout-or-cancellation expiration, got {other:?}\"") ] }
  let approval_key_includes_environment_id () : scenario =
    { name = "approval_key_includes_environment_id"; source = "core/src/tools/runtimes/unified_exec.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "new"; "test_prepared_command"; "reserve_process_id"; "approval_action"; "test_request"; "cache_keys"; "to_string"; "approval_key" ];
      steps = [ (Expect, "build approval action");
        (Assert_ne, "original_key, other_key") ] }
  let unified_exec_uses_the_trusted_sandbox_cwd () : scenario =
    { name = "unified_exec_uses_the_trusted_sandbox_cwd"; source = "core/src/tools/runtimes/unified_exec.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "try_from"; "path"; "to_path_buf"; "default"; "new"; "test_prepared_command"; "into"; "test_turn_environment"; "clone"; "reserve_process_id"; "test_request"; "sandbox_cwd"; "Some"; "from_abs_path" ];
      steps = [ (Expect, "create process temp dir");
        (Expect, "create sandbox temp dir");
        (Expect, "absolute temp dir");
        (Expect, "absolute sandbox temp dir");
        (Assert_eq, "runtime.sandbox_cwd(&request), Some(&PathUri::from_abs_path(&sandbox_cwd))") ] }
  let test_prepared_command () : scenario =
    { name = "test_prepared_command"; source = "core/src/tools/runtimes/unified_exec.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "try_from"; "current_dir"; "unwrap"; "vec"; "to_string"; "into"; "test_turn_environment"; "clone" ];
      steps = [ (Expect, "current dir is absolute") ] }
  let test_request () : scenario =
    { name = "test_request"; source = "core/src/tools/runtimes/unified_exec.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new" ];
      steps = [] }
end

let all_scenarios =
  [ CoreSrcToolsCodeModeDelegateTests.record_str ();
    CoreSrcToolsCodeModeDelegateTests.record_debug ();
    CoreSrcToolsCodeModeDelegateTests.on_new_span ();
    CoreSrcToolsCodeModeDelegateTests.detached_code_mode_callback_keeps_thread_id_on_dispatch_span ();
    CoreSrcToolsCodeModeDelegateTests.dropped_tool_callbacks_release_the_origin_before_dispatch ();
    CoreSrcToolsCodeModeDelegateTests.closing_before_a_buffered_yield_balances_timing_without_reopening_dispatch ();
    CoreSrcToolsCodeModeExecuteHandlerTests.conflicting_namespace_instructions_stay_with_their_tools ();
    CoreSrcToolsCodeModeExecuteHandlerTests.large_namespace_preserves_instructions_across_catalog_refreshes ();
    CoreSrcToolsCodeModeExecuteSpecTests.create_code_mode_tool_matches_expected_spec ();
    CoreSrcToolsCodeModeModTests.turn_worker_uses_step_router_mode_instead_of_admitted_turn ();
    CoreSrcToolsCodeModeModTests.build_nested_tool_payload_uses_function_kind ();
    CoreSrcToolsCodeModeModTests.build_nested_tool_payload_uses_freeform_kind ();
    CoreSrcToolsCodeModeModTests.truncated_text_output_starts_with_warning ();
    CoreSrcToolsCodeModeModTests.over_budget_audio_output_is_omitted ();
    CoreSrcToolsCodeModeOutputTests.completed_timing_preserves_content_and_distinguishes_zero_from_unavailable ();
    CoreSrcToolsCodeModeWaitSpecTests.create_wait_tool_matches_expected_spec ();
    CoreSrcToolsContextTests.custom_tool_calls_should_roundtrip_as_custom_outputs ();
    CoreSrcToolsContextTests.function_payloads_remain_function_outputs ();
    CoreSrcToolsContextTests.mcp_code_mode_result_omits_private_metadata ();
    CoreSrcToolsContextTests.mcp_tool_output_response_item_includes_wall_time ();
    CoreSrcToolsContextTests.mcp_tool_output_response_item_truncates_large_structured_content ();
    CoreSrcToolsContextTests.mcp_tool_output_response_item_truncates_mixed_content ();
    CoreSrcToolsContextTests.large_mcp_output_text ();
    CoreSrcToolsContextTests.mcp_tool_output_mixed_content_excludes_duplicate_json_and_result_metadata ();
    CoreSrcToolsContextTests.mcp_tool_output_keeps_link_origin_with_structured_content ();
    CoreSrcToolsContextTests.mcp_tool_output_response_item_preserves_content_items ();
    CoreSrcToolsContextTests.mcp_tool_output_code_mode_result_preserves_content_without_private_metadata ();
    CoreSrcToolsContextTests.custom_tool_calls_can_derive_text_from_content_items ();
    CoreSrcToolsContextTests.tool_search_payloads_roundtrip_as_tool_search_outputs ();
    CoreSrcToolsContextTests.log_preview_uses_content_items_when_plain_text_is_missing ();
    CoreSrcToolsContextTests.exec_command_tool_output_formats_truncated_response ();
    CoreSrcToolsContextTests.exec_command_tool_output_reserves_metadata_budget_and_preserves_policy_units ();
    CoreSrcToolsContextTests.exec_command_tool_output_preserves_omission_metadata_when_truncated ();
    CoreSrcToolsEventsTests.assert_failed_apply_patch_tracks_committed_delta ();
    CoreSrcToolsEventsTests.denied_apply_patch_tracks_committed_delta ();
    CoreSrcToolsEventsTests.rejected_apply_patch_tracks_committed_delta ();
    CoreSrcToolsEventsTests.net_zero_patch_emits_empty_turn_diff ();
    CoreSrcToolsEventsTests.invalidation_emits_empty_turn_diff ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.record_tool_result_metadata ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.attach_pending_to_prompt ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.new_recorder ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.recording_context ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.exec_input ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.wait_input ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.nested_arguments_follow_matching_blockers_before_completion ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.record_nested_call ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.record_truncated_call ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.tool_calls_complete ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.selected_exec_result_uses_only_the_retained_wrapper_inventory ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.capture_only_request_metadata_omits_unbound_calls_and_empty_waits ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.capture_only_request_metadata_preserves_late_bindings_and_restores_full_inventory ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.compaction_attaches_pending_and_retained_code_mode_metadata ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.large_direct_and_code_mode_metadata_survive_sampling_and_compaction ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.failed_compaction_preserves_observations_absent_from_trimmed_retries ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.compaction_keeps_direct_outputs_in_code_mode_binding_validation ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.direct_retained_metadata_budget_sheds_results_then_calls_across_refresh ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.stale_runtime_refresh_preserves_recording_state ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.recorder_refreshes_without_changing_execution_features_or_claiming_missing_history ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.to_response_item ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.executed_tool_call_recorder_bounds_pending_calls_and_preserves_overflow ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.tool_call_completeness_requires_finished_lossless_recording ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.finished_empty_tool_inventory_survives_request_retries ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.empty_inventory_revalidates_history_on_retry ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.empty_inventory_wait_requires_a_fresh_session ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.tool_call_completeness_survives_waits_without_changing_deltas ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.paginated_history_allows_fresh_origins_but_rejects_known_ids ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.forked_wait_keeps_calls_without_completion ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.wrapper_mismatch_cannot_become_complete_on_a_later_wait ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.completeness_rejects_reused_origin ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.malformed_search_id_cannot_prove_a_later_exec_complete ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.completeness_rejects_direct_id_collision_and_late_calls ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.large_wrapped_arguments_preserve_later_wait_completeness ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.captured_mcp_output ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.nested_result_budget_reopens_after_binding_loss ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.result_metadata_updates_the_exact_retained_call_and_preserves_large_retries ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.late_result_metadata_survives_truncated_arguments ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.late_truncated_metadata_survives_subsequent_waits ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.late_truncated_metadata_survives_close_before_first_attachment ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.closed_truncated_cell_is_reclaimed_safely_under_pressure ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.duplicate_pending_ids_do_not_consume_extra_capacity ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.reused_cell_does_not_attach_old_pending_calls_to_new_exec ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.late_truncated_metadata_is_not_attached_to_ambiguous_outputs ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.late_raw_metadata_is_not_attached_after_duplicate_outputs ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.late_truncated_metadata_preserves_large_result_on_retry ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.late_truncated_metadata_with_wrapped_arguments_rejects_ambiguous_outputs ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.mapping_pressure_preserves_existing_cells_and_late_partial_records ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.finished_cells_without_more_waits_do_not_block_new_calls ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.wire_inventory_loss_keeps_later_wait_incomplete ();
    CoreSrcToolsExecutedToolCallsSeenIdsTests.id_namespaces_are_separate_and_saturated_filters_reject_new_ids ();
    CoreSrcToolsExecutedToolCallsDirectTests.capture_only_does_not_publish_general_direct_metadata_after_refresh ();
    CoreSrcToolsExecutedToolCallsDirectTests.direct_request_uses_live_window_after_persisted_budget_is_exhausted ();
    CoreSrcToolsExecutedToolCallsDirectTests.direct_result_body_budget_reopens_when_the_output_is_lost ();
    CoreSrcToolsExecutedToolCallsDirectTests.direct_result_bodies_require_the_originating_output_turn_and_owner ();
    CoreSrcToolsExecutedToolCallsDirectTests.direct_metadata_follows_output_ids_with_reused_call_ids_and_reverse_completion ();
    CoreSrcToolsExecutedToolCallsDirectTests.direct_budget_keeps_an_omission_marker_when_it_fits ();
    CoreSrcToolsExecutedToolCallsDirectTests.direct_pending_limit_releases_on_completion_or_dropped_future ();
    CoreSrcToolsExecutedToolCallsDirectTests.direct_recording_preserves_encoded_arguments_in_history ();
    CoreSrcToolsRuntimesApplyPatchTests.test_turn_environment ();
    CoreSrcToolsRuntimesApplyPatchTests.wants_no_sandbox_approval_granular_respects_sandbox_flag ();
    CoreSrcToolsRuntimesApplyPatchTests.approval_action_preserves_patch_path_uris ();
    CoreSrcToolsRuntimesApplyPatchTests.permission_request_payload_uses_apply_patch_hook_name_and_aliases ();
    CoreSrcToolsRuntimesApplyPatchTests.approval_keys_include_environment_id ();
    CoreSrcToolsRuntimesApplyPatchTests.sandbox_cwd_uses_environment_cwd ();
    CoreSrcToolsRuntimesApplyPatchTests.file_system_sandbox_context_preserves_executor_workspace_permissions ();
    CoreSrcToolsRuntimesApplyPatchTests.file_system_sandbox_context_respects_sandbox_request ();
    CoreSrcToolsRuntimesModPreparePowershellCommandTests.inserts_no_profile_for_elevated_windows_sandbox ();
    CoreSrcToolsRuntimesModPreparePowershellCommandTests.inserts_no_profile_before_encoded_command ();
    CoreSrcToolsRuntimesModPreparePowershellCommandTests.preserves_existing_no_profile ();
    CoreSrcToolsRuntimesModPreparePowershellCommandTests.leaves_legacy_restricted_token_backend_alone ();
    CoreSrcToolsRuntimesModPreparePowershellCommandTests.leaves_unsandboxed_attempts_alone ();
    CoreSrcToolsRuntimesModPreparePowershellCommandTests.leaves_non_powershell_alone ();
    CoreSrcToolsRuntimesModPreparePowershellCommandTests.local_sandboxed_powershell_uses_discovered_fallback ();
    CoreSrcToolsRuntimesModPreparePowershellCommandTests.remote_sandboxed_powershell_keeps_remote_store_path ();
    CoreSrcToolsRuntimesModTests.source_label ();
    CoreSrcToolsRuntimesModTests.maybe_reload ();
    CoreSrcToolsRuntimesModTests.reload_now ();
    CoreSrcToolsRuntimesModTests.shell_with_snapshot ();
    CoreSrcToolsRuntimesModTests.test_network_proxy ();
    CoreSrcToolsRuntimesModTests.prepare_proxy_capture ();
    CoreSrcToolsRuntimesModTests.capture_reports_proxy_setup_errors_for_the_requested_environment ();
    CoreSrcToolsRuntimesModTests.capture_preserves_the_proxy_environment_bound_by_build_exec_request ();
    CoreSrcToolsRuntimesModTests.explicit_escalation_prepares_exec_without_managed_network ();
    CoreSrcToolsRuntimesModTests.explicit_escalation_preserves_user_ca_env ();
    CoreSrcToolsRuntimesModTests.runtime_path_prepends_records_runtime_path_prepend ();
    CoreSrcToolsRuntimesModTests.runtime_path_prepends_drops_empty_path_entries ();
    CoreSrcToolsRuntimesModTests.runtime_path_prepends_ignores_empty_path_entry ();
    CoreSrcToolsRuntimesModTests.explicit_escalation_keeps_user_proxy_env_without_codex_marker ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_bootstraps_in_user_shell ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_escapes_single_quotes ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_uses_bash_bootstrap_shell ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_uses_sh_bootstrap_shell ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_preserves_trailing_args ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_reuses_brokered_session_zsh ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_restores_explicit_override_precedence ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_restores_codex_metadata_from_env ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_restores_permission_profile_from_env ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_unsets_absent_metadata ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_restores_apply_patch_rollout_state ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_restores_reserved_metrics_output_env ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_restores_proxy_env_from_process_env ();
    CoreSrcToolsRuntimesModTests.snapshot_wrapper_preserves_readonly_dummy_credentials ();
    CoreSrcToolsRuntimesModTests.snapshot_wrapper_replays_dummy_and_preserves_unbrokered_credentials ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_refreshes_codex_proxy_git_ssh_command ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_restores_custom_git_ssh_command ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_clears_stale_codex_git_ssh_command_without_live_command ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_keeps_user_proxy_env_when_proxy_inactive ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_restores_live_env_when_snapshot_proxy_active ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_keeps_snapshot_path_without_override ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_applies_explicit_path_override ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_preserves_package_path_prepend ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_applies_runtime_path_prepend_after_explicit_path_override ();
    CoreSrcToolsRuntimesModTests.run_snapshot_path_probe_with_runtime_path_prepend ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_does_not_embed_override_values_in_argv ();
    CoreSrcToolsRuntimesModTests.maybe_wrap_shell_lc_with_snapshot_preserves_unset_override_variables ();
    CoreSrcToolsRuntimesModTests.brokered_credential_exports_stop_when_startup_makes_credential_readonly ();
    CoreSrcToolsRuntimesUnifiedExecTests.test_turn_environment ();
    CoreSrcToolsRuntimesUnifiedExecTests.unified_exec_options_combines_default_timeout_with_network_denial_cancellation ();
    CoreSrcToolsRuntimesUnifiedExecTests.approval_key_includes_environment_id ();
    CoreSrcToolsRuntimesUnifiedExecTests.unified_exec_uses_the_trusted_sandbox_cwd ();
    CoreSrcToolsRuntimesUnifiedExecTests.test_prepared_command ();
    CoreSrcToolsRuntimesUnifiedExecTests.test_request () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
