(*
   Completeness deepening round 48 (2026-12-25, tools line):
   body-level remaining let-else bindings [let <pat> = <expr>
   else { <diverge> };] with constructor, struct, slice or
   tuple patterns (336 occurrences over 14 of the 18 owning
   crates, closing the let-else lens; see
   codex_body_let_else_destructure_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core). This module bodies the core 145 occurrences
   (test-file 92; core/tools 136, core/unified_exec 9)
   semantic 1:1, each occurrence a record of source, line,
   end_line, pattern_kind ([ctor] / [struct] / [slice] /
   [tuple]), divergence_kind (the else block's first statement
   head), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments
   dropped where collapsing would let them swallow code), in
   source order. ococ overlap: OCaml has no Rust let-else
   surface; registered only, no replacement.
*)

open Codex_body_let_else_destructure_semantics

let bodied_occurrences = 145

let all_occurrences : let_else_destructure list = [
  { source = "core/src/tools/approvals_tests.rs"; line = 166; end_line = 170;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let codex_protocol::protocol::EventMsg::ExecApprovalReque\
      st(request) = event.context(\"receive user prompt\")?.msg else \
      { panic!(\"expected a command approval prompt\"); };" };
  { source = "core/src/tools/approvals_tests.rs"; line = 239; end_line = 243;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let codex_protocol::protocol::EventMsg::ElicitationReques\
      t(request) = event.expect(\"receive user approval request\").m\
      sg else { panic!(\"expected an MCP user approval request\"); }\
      ;" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 181; end_line = 183;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [(fields, has_turn_ancestor)] = records.as_slice() el\
      se { panic!(\"expected one nested dispatch span, got {records:\
      ?}\"); };" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 242; end_line = 248;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let DispatchMessage::InvokeTool { response_tx: queued_res\
      ponse, .. } = &mut message else { panic!(\"expected tool invoc\
      ation\"); };" };
  { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 133; end_line = 140;
    pattern_kind = "struct"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text: \
      None, .. } = response else { anyhow::bail!(\"unexpected catalo\
      g response: {response:?}\"); };" };
  { source = "core/src/tools/context_tests.rs"; line = 583; end_line = 585;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ResponseInputItem::FunctionCallOutput { output, .. } \
      = response else { panic!(\"expected FunctionCallOutput\"); };" };
  { source = "core/src/tools/context_tests.rs"; line = 641; end_line = 643;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ResponseInputItem::FunctionCallOutput { output, .. } \
      = response else { panic!(\"expected FunctionCallOutput\"); };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 570; end_line = 572;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ResponseItem::CustomToolCallOutput { call_id, .. } = \
      output else { return false; };" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 938; end_line = 940;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolCallSource::CodeMode { cell_id, .. } = source els\
      e { return false; };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 45; end_line = 59;
    pattern_kind = "tuple"; divergence_kind = "continue";
    context = "block-head"; terminator = "semicolon";
    text = "let (ResponseItem::FunctionCallOutput { internal_chat_mes\
      sage_metadata_passthrough: Some(metadata), .. } | ResponseItem\
      ::CustomToolCallOutput { internal_chat_message_metadata_passth\
      rough: Some(metadata), .. } | ResponseItem::ToolSearchOutput { \
      internal_chat_message_metadata_passthrough: Some(metadata), .. \
      }) = item else { continue; };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1626; end_line = 1628;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [(1, 1, body)] = bodies.as_slice() else { panic!(\"ex\
      pected the second call's result\") };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2186; end_line = 2192;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ResponseItem::CustomToolCallOutput { internal_chat_me\
      ssage_metadata_passthrough: Some(metadata), .. } = &mut origin\
      al[1] else { panic!(\"expected exec output metadata\"); };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2200; end_line = 2206;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ResponseItem::CustomToolCallOutput { internal_chat_me\
      ssage_metadata_passthrough: Some(metadata), .. } = &mut bounde\
      d[1] else { panic!(\"expected exec output metadata\"); };" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 339; end_line = 343;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolPayload::Custom { input: patch_input } = payload \
      else { return Err(FunctionCallError::RespondToModel( \"apply_p\
      atch handler received unsupported payload\".to_string(), )); }\
      ;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 363; end_line = 367;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Custom { input } = &invocation.payload e\
      lse { return Err(FunctionCallError::Fatal( \"expected apply_pa\
      tch input\".to_string(), )); };" };
  { source = "core/src/tools/handlers/apply_patch_spec_tests.rs"; line = 25; end_line = 29;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(tool) = create_apply_patch_freefor\
      m_tool( true) else { panic!(\"expected freeform tool\"); };" };
  { source = "core/src/tools/handlers/config.rs"; line = 256; end_line = 258;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = &invocation.pay\
      load else { return Err(RespondToModel(\"Expected function argu\
      ments.\".into())); };" };
  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 120; end_line = 126;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let CodeModeToolResult::McpCallToolResult(result) = outpu\
      t.into_code_mode_result(&ToolPayload::Function { arguments: \"\
      {}\".to_owned(), }) else { panic!(\"native reply lost its MCP \
      result tag\"); };" };
  { source = "core/src/tools/handlers/environment_info.rs"; line = 41; end_line = 45;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = &invocation.pay\
      load else { return Err(FunctionCallError::Fatal( \"environment\
      _info requires function arguments\".to_string(), )); };" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 194; end_line = 196;
    pattern_kind = "tuple"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let (Some(session), Some(turn)) = (self.session.upgrade()\
      , self.turn.upgrade()) else { return; };" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 209; end_line = 211;
    pattern_kind = "tuple"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let (Some(session), Some(turn)) = (self.session.upgrade()\
      , self.turn.upgrade()) else { return; };" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 510; end_line = 512;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::RawResponseItem(raw_history_item) = raw_his\
      tory_event.msg else { panic!(\"expected raw response item even\
      t\"); };" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 588; end_line = 590;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ItemStarted(started) = started.msg else { p\
      anic!(\"expected item started event\"); };" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 591; end_line = 593;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let TurnItem::Extension(ExtensionItem::WebSearch(started_\
      item)) = started.item else { panic!(\"expected extension web s\
      earch item\"); };" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 681; end_line = 683;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ItemStarted(started) = started.msg else { p\
      anic!(\"expected item started event\"); };" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 684; end_line = 686;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let TurnItem::Extension(started_item) = started.item else \
      { panic!(\"expected extension item\"); };" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 690; end_line = 692;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ItemCompleted(completed) = completed.msg el\
      se { panic!(\"expected item completed event\"); };" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 693; end_line = 695;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let TurnItem::Extension(completed_item) = completed.item \
      else { panic!(\"expected extension item\"); };" };
  { source = "core/src/tools/handlers/get_additional_context.rs"; line = 97; end_line = 99;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = invocation.payl\
      oad else { return Err(FunctionCallError::RespondToModel(\"Expe\
      cted a key.\".into())); };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 523; end_line = 527;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let Value::Object(mut output) = result.code_mode_result(&\
      invocation.payload).into_json() else { return; };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 667; end_line = 669;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = &invocation.pay\
      load else { return None; };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 703; end_line = 705;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { .. } = &invocation.payload el\
      se { return None; };" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 940; end_line = 942;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = payload else { \
      panic!(\"builtin-like MCP tool should stay function-shaped\"); \
      };" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 141; end_line = 145;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = payload else { \
      return Err(FunctionCallError::Fatal( \"expected function argum\
      ents for MCP resource operation\".to_string(), )); };" };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 48; end_line = 50;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let LoadableToolSpec::Namespace(namespace) = search_info.\
      entry.to_loadable_spec() else { panic!(\"expected namespace se\
      arch output\"); };" };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 76; end_line = 78;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let LoadableToolSpec::Namespace(namespace) = search_info.\
      entry.to_loadable_spec() else { panic!(\"expected namespace se\
      arch output\"); };" };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 102; end_line = 104;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let LoadableToolSpec::Namespace(namespace) = search_info.\
      entry.to_loadable_spec() else { panic!(\"expected namespace se\
      arch output\"); };" };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 124; end_line = 126;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let LoadableToolSpec::Namespace(namespace) = search_info.\
      entry.to_loadable_spec() else { panic!(\"expected namespace se\
      arch output\"); };" };
  { source = "core/src/tools/handlers/mod.rs"; line = 148; end_line = 152;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let Value::Object(arguments) = &mut arguments else { retu\
      rn Err(FunctionCallError::RespondToModel(format!( \"{tool_name\
      } arguments must be an object\" ))); };" };
  { source = "core/src/tools/handlers/mod.rs"; line = 197; end_line = 201;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = &invocation.pay\
      load else { return Err(FunctionCallError::Fatal( \"expected fu\
      nction arguments for environment selection\".to_string(), )); \
      };" };
  { source = "core/src/tools/handlers/mod.rs"; line = 401; end_line = 406;
    pattern_kind = "tuple"; divergence_kind = "return";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (Ok(effective), Ok(granted)) = ( materialize_addition\
      al_permissions_with_context(effective_permissions.clone(), con\
      text), materialize_additional_permissions_with_context(granted\
      _permissions.clone(), context), ) else { return None; };" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 22; end_line = 30;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Function(ResponsesApiTool { description, pa\
      rameters, output_schema, .. }) = tool else { panic!(\"spawn_ag\
      ent should be a function tool\"); };" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 85; end_line = 89;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Function(default_tool) = create_spawn_agent\
      _tool_v2(options.clone(), None) else { panic!(\"spawn_agent sh\
      ould be a function tool\"); };" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 90; end_line = 94;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Function(mut configured_tool) = create_spaw\
      n_agent_tool_v2(options, Some(\"Catalog spawning guidance.\")) \
      else { panic!(\"spawn_agent should be a function tool\"); };" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 127; end_line = 129;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = tool else { panic!(\
      \"spawn_agent v1 should be a namespace tool\"); };" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 187; end_line = 194;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Function(ResponsesApiTool { description, pa\
      rameters, .. }) = tool else { panic!(\"spawn_agent should be a \
      function tool\"); };" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 226; end_line = 233;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Function(ResponsesApiTool { description, pa\
      rameters, .. }) = tool else { panic!(\"spawn_agent should be a \
      function tool\"); };" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 248; end_line = 255;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Function(ResponsesApiTool { parameters, out\
      put_schema, .. }) = create_send_message_tool() else { panic!(\
      \"send_message should be a function tool\"); };" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 289; end_line = 298;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Function(ResponsesApiTool { name, descripti\
      on, parameters, output_schema, .. }) = create_followup_task_to\
      ol() else { panic!(\"followup_task should be a function tool\"\
      ); };" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 330; end_line = 342;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Function(ResponsesApiTool { description, pa\
      rameters, output_schema, .. }) = create_wait_agent_tool_v2(Wai\
      tAgentTimeoutOptions { default_timeout_ms: 30_000, min_timeout\
      _ms: 10_000, max_timeout_ms: 3_600_000, }) else { panic!(\"wai\
      t_agent should be a function tool\"); };" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 373; end_line = 380;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Function(ResponsesApiTool { parameters, out\
      put_schema, .. }) = create_list_agents_tool() else { panic!(\"\
      list_agents should be a function tool\"); };" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 405; end_line = 408;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Function(ResponsesApiTool { output_schema, \
      .. }) = create_list_agents_tool() else { panic!(\"list_agents \
      should be a function tool\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 387; end_line = 389;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let AggregatedMetrics::U64(MetricData::Sum(sum)) = failur\
      e_metric.data() else { panic!(\"expected spawn failure counter\
      \"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1099; end_line = 1101;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let FunctionCallError::RespondToModel(message) = err else \
      { panic!(\"missing task_name should surface as a model-facing \
      error\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1135; end_line = 1137;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let FunctionCallError::RespondToModel(message) = err else \
      { panic!(\"legacy items field should surface as a model-facing \
      error\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1870; end_line = 1872;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let FunctionCallError::RespondToModel(message) = err else \
      { panic!(\"legacy items field should surface as a model-facing \
      error\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1925; end_line = 1927;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let FunctionCallError::RespondToModel(message) = err else \
      { panic!(\"expected model-facing parse error\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2157; end_line = 2159;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let FunctionCallError::RespondToModel(message) = err else \
      { panic!(\"legacy items field should surface as a model-facing \
      error\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2644; end_line = 2646;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let FunctionCallError::RespondToModel(msg) = err else { p\
      anic!(\"expected respond-to-model error\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2782; end_line = 2784;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let FunctionCallError::RespondToModel(msg) = err else { p\
      anic!(\"expected respond-to-model error\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2998; end_line = 3000;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let FunctionCallError::RespondToModel(msg) = err else { p\
      anic!(\"expected respond-to-model error\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3393; end_line = 3397;
    pattern_kind = "tuple"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (Some(TurnItem::CollabAgentToolCall(start)), Some(Tur\
      nItem::CollabAgentToolCall(end))) = (items.next(), items.next(\
      )) else { panic!(\"expected wait start and completion\"); };" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4045; end_line = 4047;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let AggregatedMetrics::U64(MetricData::Sum(sum)) = metric\
      .data() else { panic!(\"subagent lifecycle metric should be a \
      counter\"); };" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 203; end_line = 206;
    pattern_kind = "ctor"; divergence_kind = "other";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let Value::Array(paths) = paths else { file_system.insert\
      (field.to_string(), paths); continue; };" };
  { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 100; end_line = 104;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = payload else { \
      return Err(FunctionCallError::RespondToModel(format!( \"{TOOL_\
      NAME} handler received unsupported payload\" ))); };" };
  { source = "core/src/tools/handlers/request_user_input_spec_tests.rs"; line = 24; end_line = 28;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = create_request_user_\
      input_tool(\"Ask the user to choose.\".to_string()) else { pan\
      ic!(\"expected a namespace\"); };" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 148; end_line = 150;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::RequestUserInput(request_event) = event.msg \
      else { panic!(\"expected request_user_input event\"); };" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 271; end_line = 273;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::RequestUserInput(request_event) = event.msg \
      else { panic!(\"expected request_user_input event\"); };" };
  { source = "core/src/tools/handlers/send_message_to_user_async.rs"; line = 39; end_line = 43;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = payload else { \
      return Err(FunctionCallError::RespondToModel(format!( \"{TOOL_\
      NAME} handler received unsupported payload\" ))); };" };
  { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 112; end_line = 120;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Function(tool) = create_exec_command_tool( \
      ExecCommandHandlerOptions { has_powershell, ..Default::default\
      () }, ShellToolContext::Direct, ) else { panic!(\"expected a f\
      unction tool\") };" };
  { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 178; end_line = 182;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = create_request_permi\
      ssions_tool( true) else { panic!(\"expected permissions namesp\
      ace\"); };" };
  { source = "core/src/tools/handlers/sleep.rs"; line = 89; end_line = 93;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = payload else { \
      return Err(FunctionCallError::RespondToModel(format!( \"{TOOL_\
      NAME} handler received unsupported payload\" ))); };" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 497; end_line = 499;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let LoadableToolSpec::Namespace(namespace) = &mut expecte\
      d[0] else { panic!(\"namespace\") };" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 500; end_line = 502;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ResponsesApiNamespaceTool::Function(tool) = &mut name\
      space.tools[0] else { panic!(\"function\") };" };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 161; end_line = 170;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::ToolSearch { description, .. } = create_too\
      l_search_tool( &[ToolSearchSourceInfo { name: \"Google Drive\"\
      .to_string(), description: Some(\"Search files and documents.\
      \".to_string()), }], 8, ToolSearchSourceListing::Omit, ) else \
      { panic!(\"expected tool search spec\"); };" };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 186; end_line = 192;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::ToolSearch { description, .. } = create_too\
      l_search_tool( &sources, 8, ToolSearchSourceListing::Include, \
      ) else { panic!(\"expected tool search spec\"); };" };
  { source = "core/src/tools/handlers/unified_exec.rs"; line = 40; end_line = 44;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = &invocation.pay\
      load else { return Err(FunctionCallError::Fatal( \"expected fu\
      nction arguments for terminal session\".to_string(), )); };" };
  { source = "core/src/tools/handlers/unified_exec.rs"; line = 136; end_line = 138;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { .. } = &invocation.payload el\
      se { return None; };" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 364; end_line = 366;
    pattern_kind = "ctor"; divergence_kind = "unreachable";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Function(mut spec) = spec else { unreachabl\
      e!(\"exec_command has a function schema\"); };" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 416; end_line = 418;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = &invocation.pay\
      load else { return None; };" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 432; end_line = 434;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = &invocation.pay\
      load else { return Ok(None); };" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 451; end_line = 455;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = &invocation.pay\
      load else { return Err(FunctionCallError::RespondToModel( \"ho\
      ok input rewrite received unsupported exec_command payload\".t\
      o_string(), )); };" };
  { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; line = 38; end_line = 42;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = payload else { \
      return Err(FunctionCallError::RespondToModel( \"write_stdin ha\
      ndler received unsupported payload\".to_string(), )); };" };
  { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; line = 83; end_line = 87;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolEnvironments::Terminal(terminal) = environments e\
      lse { return Err(FunctionCallError::Fatal( \"write_stdin requi\
      res a terminal session\".to_string(), )); };" };
  { source = "core/src/tools/metadata_metrics_tests.rs"; line = 28; end_line = 30;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let AggregatedMetrics::F64(MetricData::Histogram(histogra\
      m)) = metric.data() else { panic!(\"expected shed-byte histogr\
      am\"); };" };
  { source = "core/src/tools/native_tool_review.rs"; line = 20; end_line = 24;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = &invocation.pay\
      load else { return Err(FunctionCallError::RespondToModel( \"Na\
      tive review requires a function call\".to_owned(), )); };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1022; end_line = 1024;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolError::Rejected(message) = error else { panic!(\"\
      approval denial should produce a rejected tool error\"); };" };
  { source = "core/src/tools/orchestrator.rs"; line = 367; end_line = 383;
    pattern_kind = "ctor"; divergence_kind = "other";
    context = "block-head"; terminator = "semicolon";
    text = "let CodexErrorDetails::Sandbox(SandboxErr::Denied { outpu\
      t, network_policy_decision, }) = err.details() else { let err \
      = ToolError::Codex(err); if let Some(outcome) = sandbox_outcom\
      e_from_tool_error(&err) { otel.sandbox_outcome( &otel_tn, otel\
      _ci, outcome, initial_duration, None, ); } return Err(err); };" };
  { source = "core/src/tools/registry.rs"; line = 172; end_line = 174;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = &invocation.pay\
      load else { return None; };" };
  { source = "core/src/tools/registry.rs"; line = 214; end_line = 218;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = &invocation.pay\
      load else { return Err(FunctionCallError::RespondToModel( \"ho\
      ok input rewrite received unsupported function tool payload\".\
      to_string(), )); };" };
  { source = "core/src/tools/registry.rs"; line = 1341; end_line = 1343;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = &invocation.pay\
      load else { return None; };" };
  { source = "core/src/tools/registry.rs"; line = 1374; end_line = 1380;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ResponseInputItem::FunctionCallOutput { output: Funct\
      ionCallOutputPayload { body, .. }, .. } = result.to_response_i\
      tem(&invocation.call_id, &invocation.payload) else { return No\
      ne; };" };
  { source = "core/src/tools/registry_tests.rs"; line = 582; end_line = 584;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments } = payload else { \
      panic!(\"generic rewritten function payload should remain func\
      tion-shaped\"); };" };
  { source = "core/src/tools/registry_tests.rs"; line = 840; end_line = 842;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolPayload::Function { arguments: actual } = &invoca\
      tion.payload else { panic!(\"{case}: function hook must retain \
      a function payload\"); };" };
  { source = "core/src/tools/router_tests.rs"; line = 749; end_line = 751;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let FunctionCallOutputBody::Text(text) = output.body else \
      { panic!(\"expected text function call output\") };" };
  { source = "core/src/tools/spec_plan.rs"; line = 652; end_line = 654;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = spec else { return N\
      one; };" };
  { source = "core/src/tools/spec_plan.rs"; line = 747; end_line = 749;
    pattern_kind = "ctor"; divergence_kind = "continue";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = spec else { continue\
      ; };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1397; end_line = 1399;
    pattern_kind = "ctor"; divergence_kind = "unreachable";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(existing_namespace) = &mut merged\
      _specs[index] else { unreachable!(\"namespace index must point \
      to a namespace spec\"); };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1417; end_line = 1419;
    pattern_kind = "ctor"; divergence_kind = "continue";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = spec else { continue\
      ; };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1449; end_line = 1451;
    pattern_kind = "ctor"; divergence_kind = "continue";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = spec.as_ref() else { \
      continue; };" };
  { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 80; end_line = 82;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(\"exec\"\
      ) else { panic!(\"expected exec\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 483; end_line = 485;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Function(tool) = spec else { return false; \
      };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 636; end_line = 638;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [ToolSpec::Function(tool)] = specs.as_ref() else { pa\
      nic!(\"expected only the supplied function\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 896; end_line = 903;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let ToolSpec::Function(ResponsesApiTool { description, pa\
      rameters, .. }) = plan.visible_spec(\"wait_for_environment\") \
      else { panic!(\"expected wait_for_environment function spec\")\
      ; };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 957; end_line = 964;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Function(ResponsesApiTool { description, pa\
      rameters, .. }) = plan.visible_spec(\"wait_for_environment\") \
      else { panic!(\"expected wait_for_environment function spec\")\
      ; };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1060; end_line = 1062;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1310; end_line = 1313;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let [ResponsesApiNamespaceTool::Function(tool)] = namespa\
      ce.tools.as_slice() else { panic!(\"expected one function in {\
      name}\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1470; end_line = 1472;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1766; end_line = 1770;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1824; end_line = 1826;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1876; end_line = 1878;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1961; end_line = 1963;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2235; end_line = 2237;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = plan.visible_spec(\"\
      mcp__registry\") else { panic!(\"expected the MCP namespace to \
      stay visible\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2238; end_line = 2240;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [ResponsesApiNamespaceTool::Function(tool)] = namespa\
      ce.tools.as_slice() else { panic!(\"expected exactly one MCP t\
      ool after the extension collision\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2450; end_line = 2452;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = plan.visible_spec(\"\
      shared\") else { panic!(\"expected the shared namespace to sta\
      y visible\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2496; end_line = 2498;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = plan.visible_spec(\"\
      shared\") else { panic!(\"expected the shared namespace to sta\
      y visible\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2603; end_line = 2605;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = plan.visible_spec(\"\
      normalized_alias\") else { panic!(\"expected the shadowed dyna\
      mic tool to remain directly visible\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2606; end_line = 2608;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [ResponsesApiNamespaceTool::Function(shadow)] = names\
      pace.tools.as_slice() else { panic!(\"expected exactly one sha\
      dowed dynamic tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2612; end_line = 2614;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2718; end_line = 2724;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::ToolSearch { description: first_description\
      , .. } = first_plan.visible_spec(\"tool_search\") else { panic\
      !(\"expected first tool_search spec\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2728; end_line = 2734;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::ToolSearch { description: second_descriptio\
      n, .. } = second_plan.visible_spec(\"tool_search\") else { pan\
      ic!(\"expected second tool_search spec\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2783; end_line = 2785;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::ToolSearch { description, .. } = plan.visib\
      le_spec(\"tool_search\") else { panic!(\"expected visible tool\
      _search spec\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2908; end_line = 2914;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Function(ResponsesApiTool { description: re\
      quest_description, .. }) = request_spec else { panic!(\"expect\
      ed request_plugin_install function spec\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3050; end_line = 3052;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3076; end_line = 3078;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3119; end_line = 3121;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = plan.visible_spec(\"\
      direct_only\") else { panic!(\"expected direct-only namespace \
      spec\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3122; end_line = 3124;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ResponsesApiNamespaceTool::Function(tool) = &namespac\
      e.tools[0] else { panic!(\"expected direct-only namespace func\
      tion tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3126; end_line = 3128;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3146; end_line = 3148;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3176; end_line = 3178;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3212; end_line = 3214;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Freeform(exec) = plan.visible_spec(codex_co\
      de_mode::PUBLIC_TOOL_NAME) else { panic!(\"expected code mode \
      exec tool\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3249; end_line = 3251;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = v1.visible_spec(MULT\
      I_AGENT_V1_NAMESPACE) else { panic!(\"expected v1 multi-agent \
      namespace\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3312; end_line = 3314;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = v2.visible_spec(MULT\
      I_AGENT_V2_NAMESPACE) else { panic!(\"expected {MULTI_AGENT_V2\
      _NAMESPACE} namespace\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3370; end_line = 3372;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = plan.visible_spec(MU\
      LTI_AGENT_V2_NAMESPACE) else { panic!(\"expected {MULTI_AGENT_\
      V2_NAMESPACE} namespace\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3482; end_line = 3484;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let ToolSpec::ToolSearch { description, .. } = plan.visib\
      le_spec(\"tool_search\") else { panic!(\"expected visible tool\
      _search spec\"); };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4052; end_line = 4054;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ToolSpec::Namespace(namespace) = plan.visible_spec(\"\
      web\") else { panic!(\"expected the winning browser namespace\
      \"); };" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 218; end_line = 220;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ExecCommandOutputDelta(delta) = event.msg e\
      lse { panic!(\"expected ExecCommandOutputDelta\"); };" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 325; end_line = 327;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ExecCommandOutputDelta(delta) = event.msg e\
      lse { panic!(\"expected ExecCommandOutputDelta\"); };" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 397; end_line = 399;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ItemCompleted(completed) = event.msg else { \
      panic!(\"expected ItemCompleted\"); };" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 400; end_line = 402;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let TurnItem::CommandExecution(item) = completed.item els\
      e { panic!(\"expected CommandExecution\"); };" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 470; end_line = 472;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let EventMsg::ExecCommandOutputDelta(delta) = event.msg e\
      lse { panic!(\"expected ExecCommandOutputDelta\"); };" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1100; end_line = 1102;
    pattern_kind = "ctor"; divergence_kind = "continue";
    context = "block-head"; terminator = "semicolon";
    text = "let EventMsg::ExecApprovalRequest(approval) = events.recv\
      ().await?.msg else { continue; };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 464; end_line = 466;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let Entry::Occupied(entry) = store.processes.entry(proces\
      s_id) else { return; };" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 810; end_line = 812;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let codex_protocol::protocol::EventMsg::ItemCompleted(com\
      pleted_event) = event.msg else { panic!(\"expected ItemComplet\
      ed event\"); };" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 813; end_line = 815;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let codex_protocol::items::TurnItem::CommandExecution(ite\
      m) = completed_event.item else { panic!(\"expected CommandExec\
      ution item\"); };" };
]
