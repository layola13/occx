(* Completeness deepening round 45 (2026-12-25, tools
   line): body-level remaining struct-literal let
   bindings [let <name> = <Path> { .. };] (534
   occurrences over 17 of the 18 owning crates; see
   codex_body_let_struct_literal_semantics for the
   census definition, the 64,250 primary-lens total
   and the shared semantic core).  This module bodies
   the remaining crates share: 162 occurrences (test-file 95; tools 28, code-mode-runtime 24, code-mode 24, exec-server-protocol 20, code-mode-host 17, git-utils 15, code-mode-protocol 10, file-watcher 7, apply-patch 6, file-search 5, ext/goal 4, execpolicy 1, shell-command 1)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] /
   [mut-ident]), head_kind ([plain] / [qualified] /
   [self] / [turbofish]), context (what immediately
   precedes the binding), terminator ([semicolon] /
   [try-semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap:
   OCaml record construction [{ field = value; .. }]
   has no struct-update spread and no variant
   struct-literal form; registered only, no
   replacement. *)

open Codex_body_let_struct_literal_semantics

let bodied_occurrences = 162

let all_occurrences : let_struct_literal list = [

  { source = "apply-patch/src/file_update_tests.rs"; line = 56; end_line = 60;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = ApplyPatchFileUpdate { unified_diff: expected_dif\
      f.to_string(), original_content: \"foo\\nbar\\nbaz\\nqux\\n\".to\
      _string(), content: \"foo\\nBAR\\nbaz\\nQUX\\n\".to_string(), };" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 101; end_line = 105;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = ApplyPatchFileUpdate { unified_diff: expected_dif\
      f.to_string(), original_content: \"foo\\nbar\\nbaz\\n\".to_strin\
      g(), content: \"FOO\\nbar\\nbaz\\n\".to_string(), };" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 147; end_line = 151;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = ApplyPatchFileUpdate { unified_diff: expected_dif\
      f.to_string(), original_content: \"foo\\nbar\\nbaz\\n\".to_strin\
      g(), content: \"foo\\nbar\\nBAZ\\n\".to_string(), };" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 186; end_line = 190;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = ApplyPatchFileUpdate { unified_diff: expected_dif\
      f.to_string(), original_content: \"foo\\nbar\\nbaz\\n\".to_strin\
      g(), content: \"foo\\nbar\\nbaz\\nquux\\n\".to_string(), };" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 246; end_line = 250;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = ApplyPatchFileUpdate { unified_diff: expected_dif\
      f.to_string(), original_content: \"a\\nb\\nc\\nd\\ne\\nf\\n\".to\
      _string(), content: \"a\\nB\\nc\\nd\\nE\\nf\\ng\\n\".to_string()\
      , };" };
  { source = "apply-patch/src/invocation.rs"; line = 358; end_line = 360;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let options = GetMetadataOptions { follow_symlinks: false, };" };
  { source = "code-mode-host/src/grpc/conversions_tests.rs"; line = 24; end_line = 27;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let reply = proto::ToolCallSucceeded { output_json: serde_json::\
      to_vec(&value).unwrap(), result_format, };" };
  { source = "code-mode-host/src/grpc/conversions_tests.rs"; line = 37; end_line = 45;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let definition = proto::ToolDefinition { name: \"echo\".to_strin\
      g(), tool_name: None, description: String::new(), kind: proto::T\
      oolKind::Function as i32, signature: None, input_schema_json: No\
      ne, output_schema_json: None, };" };
  { source = "code-mode-host/src/grpc/conversions_tests.rs"; line = 64; end_line = 70;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let definition = proto::ToolDefinition { tool_name: Some(proto::\
      ToolName { name: \"echo\".to_string(), namespace: Some(\"tools\"\
      .to_string()), }), ..definition };" };
  { source = "code-mode-host/src/grpc/conversions_tests.rs"; line = 155; end_line = 161;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let result = RuntimeResponse::Result { cell_id: CellId::new(\"ce\
      ll\".to_string()), content_items: Vec::new(), error_text: None, \
      result_buffered_for: Duration::ZERO, code_mode_host_duration: So\
      me(Duration::ZERO), };" };
  { source = "code-mode-host/src/grpc/conversions_tests.rs"; line = 179; end_line = 183;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let response = RuntimeResponse::Terminated { cell_id: CellId::ne\
      w(\"cell\".to_string()), content_items: Vec::new(), code_mode_ho\
      st_duration: None, };" };
  { source = "code-mode-host/src/grpc/delegate.rs"; line = 59; end_line = 62;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut pending = PendingToolCall { session: Arc::clone(&session\
      ), id: Some(invocation_id), };" };
  { source = "code-mode-host/src/grpc/events.rs"; line = 144; end_line = 144;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let message = proto::SessionEvent { event: Some(event) };" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 234; end_line = 237;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut admission = ExecutionAdmission { session: Arc::clone(&se\
      ssion), execution_id: Some(execution_id.clone()), };" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 329; end_line = 333;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = WaitRequest { cell_id: CellId::new(request.cell_id\
      ), yield_time_ms: request.yield_time_ms, max_output_tokens, };" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 99; end_line = 102;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool_name = proto::ToolName { name: invocation.tool_name.nam\
      e, namespace: invocation.tool_name.namespace, };" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 138; end_line = 150;
    pattern_kind = "mut-ident"; head_kind = "qualified";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut message = proto::ToolCall { session_id: self.id.to_strin\
      g(), execution_id, cell_id: cell_id.clone(), invocation_id: invo\
      cation_id.to_string(), runtime_tool_call_id: invocation.runtime_\
      tool_call_id, tool_name: Some(tool_name.clone()), tool_kind: con\
      versions::tool_kind(invocation.tool_kind), input_json, sequence,\
       traceparent, heartbeat: None, };" };
  { source = "code-mode-host/src/grpc_stdio.rs"; line = 25; end_line = 28;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connection = StdioConnection { io: tokio::io::join(tokio::io\
      ::stdin(), tokio::io::stdout()), closed: closed.clone(), };" };
  { source = "code-mode-host/tests/capacity.rs"; line = 89; end_line = 107;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = ExecuteRequest { tool_call_id: format!(\"capacity-\
      {index}\"), namespace_instructions: HashMap::new(), enabled_tool\
      s: vec![ToolDefinition { name: \"block\".to_string(), tool_name:\
       ToolName::plain(\"block\"), description: String::new(), kind: C\
      odeModeToolKind::Function, signature: None, input_schema: None, \
      input_schema_max_bytes: None, output_schema: None, }], source: f\
      ormat!( \"const results = await Promise.all(Array.from({{length:\
       {calls_per_cell}}}, () => tools.block({{}}))); text(results.len\
      gth);\" ), yield_time_ms: Some(1), max_output_tokens: None, };" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1709; end_line = 1713;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let legacy = ToolDefinition { tool_name: ToolName::namespaced(\"\
      sample\", \"lookup\"), description: \"Look up a record.\".into()\
      , ..tool(\"sample__lookup\") };" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 18; end_line = 23;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let snapshot = CodeModeProcessMetrics { process_id: 42, process_\
      start_time_seconds: 1_700_000_000.0, cpu_seconds_total: 1.5, res\
      ident_memory_bytes: 4096, };" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 224; end_line = 228;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let yielded = RuntimeResponse::Yielded { cell_id: cell_id.clone(\
      ), content_items: Vec::new(), code_mode_host_duration: Some(dura\
      tion), };" };
  { source = "code-mode-host/tests/stdio.rs"; line = 267; end_line = 271;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = WaitRequest { cell_id: cell_id.clone(), yield_time\
      _ms: 60_000, max_output_tokens: None, };" };
  { source = "code-mode-protocol/src/description.rs"; line = 214; end_line = 218;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut args = ParsedExecSource { code: input.to_string(), yield\
      _time_ms: None, max_output_tokens: None, };" };
  { source = "code-mode-protocol/src/description.rs"; line = 805; end_line = 823;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let definition = ToolDefinition { name: \"hidden_dynamic_tool\".\
      to_string(), tool_name: ToolName::plain(\"hidden_dynamic_tool\")\
      , description: \"Test tool\".to_string(), kind: CodeModeToolKind\
      ::Function, input_schema: Some(json!({ \"type\": \"object\", \"p\
      roperties\": { \"city\": { \"type\": \"string\" } }, \"required\
      \": [\"city\"], \"additionalProperties\": false })), signature: \
      None, input_schema_max_bytes: None, output_schema: Some(json!({ \
      \"type\": \"object\", \"properties\": { \"ok\": { \"type\": \"bo\
      olean\" } }, \"required\": [\"ok\"] })), };" };
  { source = "code-mode-protocol/src/description.rs"; line = 837; end_line = 871;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let definition = ToolDefinition { name: \"weather_tool\".to_stri\
      ng(), tool_name: ToolName::plain(\"weather_tool\"), description:\
       \"Weather tool\".to_string(), kind: CodeModeToolKind::Function,\
       input_schema: Some(json!({ \"type\": \"object\", \"properties\"\
      : { \"weather\": { \"type\": \"array\", \"description\": \"look \
      up weather for a given list of locations\", \"items\": { \"type\
      \": \"object\", \"properties\": { \"location\": { \"type\": \"st\
      ring\" } }, \"required\": [\"location\"] } } }, \"required\": [\
      \"weather\"] })), signature: None, input_schema_max_bytes: None,\
       output_schema: Some(json!({ \"type\": \"object\", \"properties\
      \": { \"forecast\": { \"type\": \"string\", \"description\": \"h\
      uman readable weather forecast\" } }, \"required\": [\"forecast\
      \"] })), };" };
  { source = "code-mode-protocol/src/description.rs"; line = 888; end_line = 922;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let definition = ToolDefinition { name: \"mcp__sample__search\".\
      to_string(), tool_name: ToolName::namespaced(\"mcp__sample__\", \
      \"search\"), description: \"Search\".to_string(), kind: CodeMode\
      ToolKind::Function, input_schema: Some(json!({ \"type\": \"objec\
      t\", \"properties\": {}, \"additionalProperties\": false })), si\
      gnature: None, input_schema_max_bytes: None, output_schema: Some\
      (mcp_call_tool_result_schema(json!({ \"type\": \"object\", \"pro\
      perties\": { \"results\": { \"type\": \"array\", \"items\": { \"\
      $ref\": \"#/definitions/Result~1item~0v1\" } } }, \"required\": \
      [\"results\"], \"additionalProperties\": false, \"definitions\":\
       { \"Result/item~v1\": { \"type\": \"object\", \"properties\": {\
       \"id\": { \"type\": \"string\" }, \"score\": { \"type\": \"numb\
      er\" } }, \"required\": [\"id\", \"score\"], \"additionalPropert\
      ies\": false } } }))), };" };
  { source = "code-mode-protocol/src/description.rs"; line = 1155; end_line = 1190;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let first_tool = ToolDefinition { name: \"mcp__sample__alpha\".t\
      o_string(), tool_name: ToolName::namespaced(\"mcp__sample__\", \
      \"alpha\"), description: \"First tool\".to_string(), kind: CodeM\
      odeToolKind::Function, input_schema: Some(json!({ \"type\": \"ob\
      ject\", \"properties\": {}, \"additionalProperties\": false })),\
       signature: None, input_schema_max_bytes: None, output_schema: S\
      ome(json!({ \"type\": \"object\", \"properties\": { \"content\":\
       { \"type\": \"array\", \"items\": { \"type\": \"object\" } }, \
      \"structuredContent\": { \"type\": \"object\", \"properties\": {\
       \"echo\": { \"type\": \"string\" } }, \"required\": [\"echo\"],\
       \"additionalProperties\": false }, \"isError\": { \"type\": \"b\
      oolean\" }, \"_meta\": { \"type\": \"object\" } }, \"required\":\
       [\"content\"], \"additionalProperties\": false })), };" };
  { source = "code-mode-protocol/src/description.rs"; line = 1192; end_line = 1227;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_tool = ToolDefinition { name: \"mcp__sample__beta\".t\
      o_string(), tool_name: ToolName::namespaced(\"mcp__sample__\", \
      \"beta\"), description: \"Second tool\".to_string(), kind: CodeM\
      odeToolKind::Function, input_schema: Some(json!({ \"type\": \"ob\
      ject\", \"properties\": {}, \"additionalProperties\": false })),\
       signature: None, input_schema_max_bytes: None, output_schema: S\
      ome(json!({ \"type\": \"object\", \"properties\": { \"content\":\
       { \"type\": \"array\", \"items\": { \"type\": \"object\" } }, \
      \"structuredContent\": { \"type\": \"object\", \"properties\": {\
       \"count\": { \"type\": \"integer\" } }, \"required\": [\"count\
      \"], \"additionalProperties\": false }, \"isError\": { \"type\":\
       \"boolean\" }, \"_meta\": { \"type\": \"object\" } }, \"require\
      d\": [\"content\"], \"additionalProperties\": false })), };" };
  { source = "code-mode-protocol/src/description.rs"; line = 1276; end_line = 1293;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let deferred_tool = ToolDefinition { name: \"mcp__sample__alpha\
      \".to_string(), tool_name: ToolName::namespaced(\"mcp__sample__\
      \", \"alpha\"), description: \"Deferred tool\".to_string(), kind\
      : CodeModeToolKind::Function, input_schema: Some(json!({ \"type\
      \": \"object\", \"properties\": {}, \"additionalProperties\": fa\
      lse })), signature: None, input_schema_max_bytes: None, output_s\
      chema: Some(mcp_call_tool_result_schema(json!({ \"type\": \"obje\
      ct\", \"properties\": {}, \"additionalProperties\": false }))), \
      };" };
  { source = "code-mode-protocol/src/description.rs"; line = 1326; end_line = 1335;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let search_tool = ToolDefinition { name: \"tool_search\".to_stri\
      ng(), tool_name: ToolName::plain(\"tool_search\"), description: \
      super::TOOL_SEARCH_GUIDANCE.to_string(), kind: CodeModeToolKind:\
      :Function, input_schema: None, signature: None, input_schema_max\
      _bytes: None, output_schema: None, };" };
  { source = "code-mode-protocol/src/description_override_tests.rs"; line = 244; end_line = 253;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let mut tool = ToolDefinition { name: \"sample\".to_string(), to\
      ol_name: ToolName::plain(\"sample\"), description: \"Deferred to\
      ol\".to_string(), kind: CodeModeToolKind::Function, input_schema\
      : None, signature: None, input_schema_max_bytes: None, output_sc\
      hema: None, };" };
  { source = "code-mode-protocol/src/description_override_tests.rs"; line = 413; end_line = 419;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let messages = CodeModeToolMessages { exec: Some(ToolMessage { d\
      escription: Some(template.into()), ..Default::default() }), ..De\
      fault::default() };" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 520; end_line = 523;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let pending = CellEvent::Pending { content_items, pending_tool_c\
      all_ids: std::mem::take(pending_tool_call_ids), };" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 572; end_line = 574;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let item = OutputItem::InputText { text: \"before frontier\".to_\
      owned(), };" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 630; end_line = 634;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completion = CellEvent::Completed { content_items: OutputCol\
      lector::Client(Vec::new()), result_buffered_for: Duration::ZERO,\
       error_text: None, };" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 672; end_line = 674;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let terminated = CellEvent::Terminated { content_items: OutputCo\
      llector::Client(Vec::new()), };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 245; end_line = 253;
    pattern_kind = "mut-ident"; head_kind = "self";
    context = "block-head"; terminator = "semicolon";
    text = "let mut output = Self { head: Vec::new(), head_bytes: 0, tail: o\
      pen.items, cursor: 0, adjacent_gaps: 0, content_bytes: open.cont\
      ent_bytes, middle: OutputOmission::default(), };" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 63; end_line = 77;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let collected = CollectedOutput { items: vec![text(\"1234\"), te\
      xt(\"5678\")], gaps: vec![OutputGap { boundary: OutputBoundary {\
       item_index: 1, text_offset: 0, }, omitted: OutputOmission { tex\
      t_bytes: 11, text_items: 2, image_items: images, audio_items: au\
      dio, }, }], };" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 92; end_line = 106;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let collected = CollectedOutput { items: vec![text(\"\"); count]\
      , gaps: (0..count) .map(|item_index| OutputGap { boundary: Outpu\
      tBoundary { item_index, text_offset: 0, }, omitted: OutputOmissi\
      on { audio_items: 1, ..OutputOmission::default() }, }) .collect(\
      ), };" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 123; end_line = 139;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let collected = CollectedOutput { gaps: (0..items.len()) .map(|i\
      tem_index| OutputGap { boundary: OutputBoundary { item_index, te\
      xt_offset: 0, }, omitted: OutputOmission { text_bytes: 5, text_i\
      tems: 1, image_items: 2, audio_items: 3, }, }) .collect(), items\
      : items.clone(), };" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 198; end_line = 201;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let image = Item::InputImage { image_url: \"data:image/png;base6\
      4,AA==\".to_owned(), detail: Some(ImageDetail::Original), };" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 106; end_line = 112;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = RuntimeConfig { tool_call_id: request.tool_call_id,\
       enabled_tools: request.enabled_tools, tool_preloads: request.to\
      ol_preloads, source: request.source, stored_values, };" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 198; end_line = 201;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = ExecuteRequest { enabled_tools: vec![blocking_tool\
      ()], ..execute_request(\"await tools.block({}); await tools.bloc\
      k({});\") };" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 622; end_line = 626;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let terminated = RuntimeResponse::Terminated { code_mode_host_du\
      ration: None, cell_id: cell_id(\"1\"), content_items: Vec::new()\
      , };" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 157; end_line = 162;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = ExecuteRequest { enabled_tools: vec![echo_tool()],\
       source: r#\"await tools.echo({}); text(\"done\");\"#.to_string(\
      ), yield_time_ms: Some(10_000), ..execute_request(\"\") };" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 339; end_line = 344;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = ExecuteRequest { enabled_tools: vec![echo_tool()],\
       source: \"await tools.echo({});\".to_string(), yield_time_ms: S\
      ome(  60_000), ..execute_request(\"\") };" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 455; end_line = 459;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = RuntimeResponse::Terminated { code_mode_host_dura\
      tion: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), \
      };" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 103; end_line = 108;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let host = RuntimeCellHost { delegate: Arc::new(RecordingDelegat\
      e), cell_id: CellId::new(\"terminating-writer\"), inner: Arc::cl\
      one(&runtime.inner), execution_context: opentelemetry::Context::\
      new(), };" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 126; end_line = 128;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let terminated = CellEvent::Terminated { content_items: OutputCo\
      llector::Client(Vec::new()), };" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 65; end_line = 72;
    pattern_kind = "mut-ident"; head_kind = "self";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut runtime = Self { entered: true, transport, isolate, cont\
      ext, namespace: None, pending_promises: HashMap::new(), };" };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 84; end_line = 89;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let script_error = PluginScriptError { message: String::from_utf\
      8_lossy(&bytes[..len]).into_owned(), line: message.get_line_numb\
      er(scope), column: message.get_start_column().checked_add(1), tr\
      uncated: len < full_len, };" };
  { source = "code-mode-runtime/src/ui/transport_tests.rs"; line = 13; end_line = 16;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = Transport { instance: Arc::new(Instance::new(  1)), \
      outgoing_tx: outgoing_tx.clone(), };" };
  { source = "code-mode-runtime/src/ui/transport_tests.rs"; line = 17; end_line = 20;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let peer = Transport { instance: Arc::new(Instance::new(  2)), o\
      utgoing_tx, };" };
  { source = "code-mode-runtime/src/ui/watchdog_tests.rs"; line = 10; end_line = 13;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watchdog = IsolateExecutionWatchdog { observer: Observer(Arc\
      ::new((Mutex::new(Execution::default()), Condvar::new()))), thre\
      ad: None, };" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 189; end_line = 192;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let transport = Transport { instance: Arc::clone(&instance), out\
      going_tx: outgoing_tx.clone(), };" };
  { source = "code-mode-runtime/src/ui/workers_tests.rs"; line = 94; end_line = 101;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let packet = Packet { instance: instance.id, message: HostMessag\
      e::Dispatch { id, export: \"run\".into(), return_mode: ReturnMod\
      e::Sync, }, };" };
  { source = "code-mode/src/grpc_session/callbacks_tests.rs"; line = 59; end_line = 63;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let heartbeat = grpc::ToolCall { session_id: session.id.clone(),\
       heartbeat: Some(grpc::StreamHeartbeat {}), ..Default::default()\
       };" };
  { source = "code-mode/src/grpc_session/completion.rs"; line = 40; end_line = 44;
    pattern_kind = "mut-ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut request = grpc::CompleteToolCallRequest { session_id: se\
      ssion_id.to_string(), invocation_id: invocation_id.to_string(), \
      outcome: Some(outcome), };" };
  { source = "code-mode/src/grpc_session/conversion_tests.rs"; line = 23; end_line = 39;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let request = ExecuteRequest { tool_call_id: \"outer\".to_string\
      (), namespace_instructions: [(\"work\".into(), \"Shared guidance\
      .\".into())].into(), enabled_tools: vec![ToolDefinition { name: \
      \"search\".to_string(), tool_name: ToolName::namespaced(\"work\"\
      , \"search\"), description: \"search the workspace\".to_string()\
      , kind: CodeModeToolKind::Freeform, input_schema: Some(json!({\"\
      type\": \"object\"})), signature: Some(\"search(input: string): \
      Promise<string>;\".to_string()), input_schema_max_bytes: None, o\
      utput_schema: Some(json!({\"type\": \"string\"})), }], source: \
      \"text('hello')\".to_string(), yield_time_ms: Some(25), max_outp\
      ut_tokens: Some(128), };" };
  { source = "code-mode/src/grpc_session/conversion_tests.rs"; line = 114; end_line = 129;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let call = grpc::ToolCall { heartbeat: None, session_id: \"sessi\
      on\".to_string(), execution_id: \"execution\".to_string(), cell_\
      id: \"cell\".to_string(), invocation_id: \"invocation\".to_strin\
      g(), runtime_tool_call_id: \"runtime-call\".to_string(), tool_na\
      me: Some(grpc::ToolName { name: \"search\".to_string(), namespac\
      e: Some(\"work\".to_string()), }), tool_kind: grpc::ToolKind::Fu\
      nction as i32, input_json: Some(br#\"{\"query\":\"hello\"}\"#.to\
      _vec()), sequence: 1, traceparent: None, };" };
  { source = "code-mode/src/grpc_session/conversion_tests.rs"; line = 145; end_line = 171;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let outcome = grpc::ExecutionOutcome { code_mode_host_duration_n\
      s: 0, cell_id: \"cell\".to_string(), content_items: vec![ grpc::\
      ContentItem { item: Some(grpc::content_item::Item::Text(grpc::Te\
      xtContent { text: \"hello\".to_string(), })), }, grpc::ContentIt\
      em { item: Some(grpc::content_item::Item::Image(grpc::ImageConte\
      nt { image_url: \"data:image/png;base64,AA==\".to_string(), deta\
      il: Some(grpc::ImageDetail::Original as i32), })), }, grpc::Cont\
      entItem { item: Some(grpc::content_item::Item::Audio(grpc::Audio\
      Content { audio_url: \"data:audio/wav;base64,AA==\".to_string(),\
       })), }, ], outcome: Some(grpc::execution_outcome::Outcome::Comp\
      leted( grpc::ExecutionCompleted { error_text: Some(\"warning\".t\
      o_string()), }, )), };" };
  { source = "code-mode/src/grpc_session/conversion_tests.rs"; line = 198; end_line = 209;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let response = grpc::WaitResponse { state: Some(grpc::wait_respo\
      nse::State::MissingCell( grpc::ExecutionOutcome { code_mode_host\
      _duration_ns: 0, cell_id: \"missing\".to_string(), content_items\
      : Vec::new(), outcome: Some(grpc::execution_outcome::Outcome::Te\
      rminated( grpc::ExecutionTerminated {}, )), }, )), };" };
  { source = "code-mode/src/grpc_session/conversion_tests.rs"; line = 223; end_line = 230;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let response = grpc::ExecutionOutcome { code_mode_host_duration_\
      ns: 0, cell_id: \"x\".repeat(grpc::MAX_IDENTIFIER_BYTES + 1), co\
      ntent_items: Vec::new(), outcome: Some(grpc::execution_outcome::\
      Outcome::Yielded( grpc::ExecutionYielded {}, )), };" };
  { source = "code-mode/src/grpc_session/conversion_tests.rs"; line = 243; end_line = 255;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let invalid_image = grpc::ExecutionOutcome { code_mode_host_dura\
      tion_ns: 0, cell_id: \"cell\".to_string(), content_items: vec![g\
      rpc::ContentItem { item: Some(grpc::content_item::Item::Image(gr\
      pc::ImageContent { image_url: \"image\".to_string(), detail: Som\
      e(grpc::ImageDetail::Unspecified as i32), })), }], outcome: Some\
      (grpc::execution_outcome::Outcome::Yielded( grpc::ExecutionYield\
      ed {}, )), };" };
  { source = "code-mode/src/grpc_session/conversion_tests.rs"; line = 266; end_line = 273;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let outcome = grpc::ExecutionOutcome { cell_id: \"cell\".to_stri\
      ng(), content_items: Vec::new(), code_mode_host_duration_ns, out\
      come: Some(grpc::execution_outcome::Outcome::Yielded( grpc::Exec\
      utionYielded {}, )), };" };
  { source = "code-mode/src/grpc_session/conversion_tests.rs"; line = 274; end_line = 278;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = RuntimeResponse::Yielded { cell_id: CellId::new(\
      \"cell\".to_string()), content_items: Vec::new(), code_mode_host\
      _duration: Some(Duration::from_nanos(code_mode_host_duration_ns)\
      ), };" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 114; end_line = 117;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = GenerationDelegate { delegate: recording.clone(),\
       generation: 2, };" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 120; end_line = 126;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation = CodeModeNestedToolCall { cell_id: wire_id.clone\
      (), runtime_tool_call_id: \"runtime-call\".to_string(), tool_nam\
      e: ToolName::plain(\"echo\"), tool_kind: CodeModeToolKind::Funct\
      ion, input: Some(json!({ \"value\": true })), };" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 175; end_line = 183;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = RuntimeResponse::Result { code_mode_host_duration\
      : None, cell_id: wire_id.clone(), content_items: vec![FunctionCa\
      llOutputContentItem::InputText { text: \"result\".to_string(), }\
      ], result_buffered_for: Duration::ZERO, error_text: None, };" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 213; end_line = 217;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let yielded = RuntimeResponse::Yielded { code_mode_host_duration\
      : None, cell_id: CellId::new(\"42\".to_string()), content_items:\
       Vec::new(), };" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 218; end_line = 222;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let terminated = RuntimeResponse::Terminated { code_mode_host_du\
      ration: None, cell_id: CellId::new(\"42\".to_string()), content_\
      items: Vec::new(), };" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 248; end_line = 252;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = RuntimeResponse::Yielded { cell_id: cell_id.clone\
      (), content_items: Vec::new(), code_mode_host_duration, };" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 255; end_line = 259;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = RuntimeResponse::Yielded { cell_id: CellId::new(\
      \"g2:42\".to_string()), content_items: Vec::new(), code_mode_hos\
      t_duration, };" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 185; end_line = 192;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let limits = grpc::SessionCellExecutionLimits { max_yield_time_m\
      s: limits.max_yield_time_ms, max_heap_size_bytes: limits .max_he\
      ap_size_bytes .map(u64::try_from) .transpose() .map_err(|error| \
      format!(\"invalid code-mode heap size limit: {error}\"))?, };" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 309; end_line = 311;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut opening = OpeningSession { inner: Some(Arc::clone(&inner\
      )), };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 119; end_line = 123;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let ownership = ExecutionOwnership { session: Arc::clone(self), \
      execution_id: execution_id.clone(), armed: true, };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 337; end_line = 342;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cancellation = WaitCancellation { session: Arc::clone(se\
      lf), slot: Some(slot), wait_id: None, permit: None, };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 351; end_line = 360;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = grpc::WaitRequest { session_id: self.id.clone(), c\
      ell_id: expected_cell_id.as_str().to_string(), wait_id: wait_id.\
      clone(), yield_time_ms: request.yield_time_ms, max_output_tokens\
      : conversion::output_budget( self.output_truncation, request.max\
      _output_tokens, )?, };" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 111; end_line = 115;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = WaitRequest { max_output_tokens: request.max_outpu\
      t_tokens, cell_id: generation::remote_cell_id(binding.generation\
      , &request.cell_id)?, yield_time_ms: request.yield_time_ms, };" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 207; end_line = 210;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = SessionBinding { session, generation, };" };
  { source = "exec-server-protocol/src/capabilities_tests.rs"; line = 9; end_line = 13;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let request = DiscoverV2CapabilitiesRequest { force_reload: fals\
      e, cwd: PathUri::parse(\"file:///workspace\")?, sandbox: None, }\
      ;" };
  { source = "exec-server-protocol/src/capabilities_tests.rs"; line = 20; end_line = 23;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refreshed = DiscoverV2CapabilitiesRequest { force_reload: tr\
      ue, ..request };" };
  { source = "exec-server-protocol/src/capabilities_tests.rs"; line = 30; end_line = 33;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let text_file = CapabilityTextFile { path: PathUri::parse(\"file\
      :///plugin/config.json\")?, contents: \"{}\".to_string(), };" };
  { source = "exec-server-protocol/src/capabilities_tests.rs"; line = 34; end_line = 55;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let skill = ExecutorSkill { name: \"nested:example\".to_string()\
      , description: \"Example skill\".to_string(), short_description:\
       None, path: PathUri::parse(\"file:///plugin/skills/example/SKIL\
      L.md\")?, discovery_root: None, dependencies: Some(codex_skills:\
      :SkillDependencies { tools: vec![codex_skills::SkillToolDependen\
      cy { r#type: \"mcp\".into(), value: \"deploy\".into(), descripti\
      on: None, transport: Some(\"stdio\".into()), command: Some(\"dep\
      loy-mcp\".into()), url: None, oauth_callback_port: Some(3118), }\
      ], }), policy: Some(codex_skills::SkillPolicy { allow_implicit_i\
      nvocation: Some(false), products: vec![], }), };" };
  { source = "exec-server-protocol/src/capabilities_tests.rs"; line = 62; end_line = 78;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = DiscoverV2CapabilitiesResponse { plugins: vec![Ex\
      ecutorPlugin { id: \"example@company\".to_string(), display_name\
      : \"Example\".to_string(), remote_plugin_id: None, version: \"lo\
      cal\".to_string(), root: PathUri::parse(\"file:///plugin\")?, fi\
      les: DiscoveredPluginFiles { manifest: text_file.clone(), mcp_co\
      nfig: Some(text_file.clone()), apps_config: Some(text_file), }, \
      skills: vec![skill], }], skills: vec![standalone], warnings: Vec\
      ::new(), };" };
  { source = "exec-server-protocol/src/network_policy_tests.rs"; line = 13; end_line = 20;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let request = NetworkPolicyRequestParams { process_id: ProcessId\
      ::from(\"process-1\"), request: ExecServerNetworkPolicyRequest {\
       protocol: ExecServerNetworkProtocol::HttpsConnect, host: \"exam\
      ple.com\".to_string(), port: 443, }, };" };
  { source = "exec-server-protocol/src/network_policy_tests.rs"; line = 40; end_line = 42;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decision = NetworkPolicyRequestResponse { decision: ExecServ\
      erNetworkPolicyDecision::Allow, };" };
  { source = "exec-server-protocol/src/network_policy_tests.rs"; line = 70; end_line = 70;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let response = NetworkPolicyRequestResponse { decision };" };
  { source = "exec-server-protocol/src/network_policy_tests.rs"; line = 80; end_line = 93;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let notification = NetworkPolicyDecisionNotification { process_i\
      d: ProcessId::from(\"process-1\"), timestamp: \"2026-08-11T12:34\
      :56.789Z\".to_string(), scope: \"domain\".to_string(), decision:\
       \"deny\".to_string(), source: \"baseline_policy\".to_string(), \
      reason: \"not_allowed\".to_string(), protocol: ExecServerNetwork\
      Protocol::HttpsConnect, host: \"example.com\".to_string(), port:\
       443, method: Some(\"CONNECT\".to_string()), client: Some(\"127.\
      0.0.1\".to_string()), policy_override: false, };" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1457; end_line = 1491;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let params = ExecParams { process_id: ProcessId::from(\"managed-\
      network\"), metadata: Some(ExecMetadata { thread_id: Some(codex_\
      protocol::ThreadId::new()), tool_call_id: Some(\"call-1\".to_str\
      ing()), }), argv: vec![\"true\".to_string()], cwd, env_policy: N\
      one, shell_snapshot: None, env: HashMap::new(), tty: false, pipe\
      _stdin: false, arg0: None, sandbox: None, enforce_managed_networ\
      k: true, managed_network: Some(ManagedNetworkSandboxContext { tr\
      ansparent_tcp: false, loopback_ports: vec![43123, 48081], allow_\
      local_binding: false, allow_unix_sockets: vec![\"/tmp/allowed.so\
      ck\".to_string()], dangerously_allow_all_unix_sockets: true, }),\
       network_proxy: Some( RemoteNetworkProxyLaunchConfig::new( Remot\
      eNetworkProxyConfig::from_effective_config(&NetworkProxyConfig::\
      default()) .expect(\"supported remote config\"), ) .with_audit_m\
      etadata(NetworkProxyAuditMetadata { conversation_id: Some(\"conv\
      ersation-1\".to_string()), ..NetworkProxyAuditMetadata::default(\
      ) }) .for_execution(\"remote\".to_string(), \"execution-1\".to_s\
      tring()), ), };" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1918; end_line = 1942;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let file_system = ManagedFileSystemPermissions::Restricted { ent\
      ries: vec![ FileSystemSandboxEntry { path: FileSystemPath::Path \
      { path: cwd.clone() }, access: FileSystemAccessMode::Read, missi\
      ng_path_behavior: None, }, FileSystemSandboxEntry::skip_missing_\
      path( FileSystemPath::Path { path: PathUri::from_host_native_pat\
      h(native_cwd.join(\".git\")) .expect(\"absolute path\"), }, File\
      SystemAccessMode::Read, ), FileSystemSandboxEntry::skip_missing_\
      path( FileSystemPath::Special { value: FileSystemSpecialPath::Pr\
      ojectRoots { subpath: Some(\".codex\".into()), }, }, FileSystemA\
      ccessMode::Read, ), ], glob_scan_max_depth: Some(2.try_into().ex\
      pect(\"non-zero depth\")), };" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1943; end_line = 1946;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let permissions = PermissionProfile::Managed { file_system, netw\
      ork: NetworkSandboxPolicy::Restricted, };" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1987; end_line = 1990;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let preserve = FileSystemSandboxContext { windows_sandbox_proxy_\
      settings_mode: Some(WindowsSandboxProxySettingsMode::Preserve), \
      ..sandbox };" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2005; end_line = 2016;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let permissions = PermissionProfile::Managed { file_system: Mana\
      gedFileSystemPermissions::Restricted { entries: [cwd.clone(), un\
      c.clone()] .into_iter() .map(|path| { FileSystemSandboxEntry::ne\
      w(path.into(), FileSystemAccessMode::Read) }) .collect(), glob_s\
      can_max_depth: None, }, network: NetworkSandboxPolicy::Restricte\
      d, };" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2017; end_line = 2024;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let params = FsReadFileParams { path: unc, follow_symlinks: None\
      , sandbox: Some(FileSystemSandboxContext::from_permission_profil\
      e( permissions, cwd, )), };" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2059; end_line = 2063;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox = FileSystemSandboxContext { sandbox_override: Sandb\
      oxOverride::EscalatedSandboxWithRestrictions, workspace_roots: v\
      ec![workspace], ..FileSystemSandboxContext::from_permission_prof\
      ile(PermissionProfile::Disabled, cwd) };" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2064; end_line = 2068;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let params = FsReadFileParams { path, follow_symlinks: None, san\
      dbox: Some(sandbox), };" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2113; end_line = 2118;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let open = FsOpenParams { handle_id: \"handle\".to_owned(), path\
      : path.clone(), mode: FsOpenMode::Read, sandbox: Some(sandbox.cl\
      one()), };" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2119; end_line = 2123;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let capability = CapabilityRootDiscoverRequest { id: \"root\".to\
      _owned(), path, sandbox: Some(sandbox), };" };
  { source = "exec-server-protocol/src/rpc.rs"; line = 67; end_line = 70;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let value = BoundedValueSeed { remaining: &mut remaining, } .des\
      erialize(deserializer)?;" };
  { source = "execpolicy/src/execpolicycheck.rs"; line = 61; end_line = 64;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let output = ExecPolicyCheckOutput { matched_rules, decision: ma\
      tched_rules.iter().map(RuleMatch::decision).max(), };" };
  { source = "ext/goal/src/accounting.rs"; line = 552; end_line = 566;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let delta = TokenUsage { input_tokens: current.input_tokens.satu\
      rating_sub(last.input_tokens), cached_input_tokens: current .cac\
      hed_input_tokens .saturating_sub(last.cached_input_tokens), cach\
      e_write_input_tokens: current .cache_write_input_tokens .saturat\
      ing_sub(last.cache_write_input_tokens), output_tokens: current.o\
      utput_tokens.saturating_sub(last.output_tokens), reasoning_outpu\
      t_tokens: current .reasoning_output_tokens .saturating_sub(last.\
      reasoning_output_tokens), total_tokens: current.total_tokens.sat\
      urating_sub(last.total_tokens), codex_rollout_budget_units: None\
      , };" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1490; end_line = 1496;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = GoalSetRequest { thread_id, objective: GoalObjecti\
      veUpdate::Set(\" ship goal API ownership \"), status: None, toke\
      n_budget: GoalTokenBudgetUpdate::Set(Some(123)), max_goal_token_\
      budget: None, };" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1761; end_line = 1767;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let session_source = SubAgentSource::ThreadSpawn { parent_thread\
      _id: ThreadId::from_string(self.thread_store.level_id())?, depth\
      : 1, agent_path: None, agent_nickname: None, agent_role: None, }\
      ;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1863; end_line = 1868;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token_usage = TokenUsageInfo { total_token_usage: usage.clon\
      e(), last_usage_includes_reasoning: None, last_token_usage: last\
      _usage.clone(), model_context_window: None, };" };
  { source = "file-search/src/lib_tests.rs"; line = 315; end_line = 317;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = FileSearchSession { inner: inner.clone(), };" };
  { source = "file-search/src/lib_tests.rs"; line = 475; end_line = 481;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let options = FileSearchOptions { limit: NonZero::new(20).unwrap\
      (), exclude: Vec::new(), threads: NonZero::new(2).unwrap(), inde\
      x_unit: None, respect_gitignore: true, };" };
  { source = "file-search/src/lib_tests.rs"; line = 591; end_line = 594;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let options = FileSearchOptions { index_unit: None, ..Default::d\
      efault() };" };
  { source = "file-search/src/main.rs"; line = 14; end_line = 17;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reporter = StdioReporter { write_output_as_json: cli.json, s\
      how_indices: cli.compute_indices && std::io::stdout().is_termina\
      l(), };" };
  { source = "file-search/src/matcher_tests.rs"; line = 32; end_line = 42;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let inner = SessionInner { search_directories: vec![root.path().\
      to_path_buf()], limit: 50, threads: 1, index_unit: Some(IndexUni\
      t::Scalar), respect_gitignore: true, cancelled: Arc::new(AtomicB\
      ool::new(false)), shutdown: Arc::new(AtomicBool::new(false)), re\
      porter: Arc::new(tests::RecordingReporter::default()), work_tx, \
      };" };
  { source = "file-watcher/src/lib.rs"; line = 336; end_line = 336;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = SubscriberWatchKey { requested, matched };" };
  { source = "file-watcher/src/lib.rs"; line = 418; end_line = 421;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inner = FileWatcherInner { watcher, watched_paths: HashMap::\
      new(), };" };
  { source = "file-watcher/src/lib.rs"; line = 423; end_line = 426;
    pattern_kind = "ident"; head_kind = "self";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let file_watcher = Self { inner: Some(Arc::new(Mutex::new(inner)\
      )), state, };" };
  { source = "file-watcher/src/lib.rs"; line = 468; end_line = 471;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let subscriber = FileWatcherSubscriber { id: subscriber_id, file\
      _watcher: self.clone(), };" };
  { source = "file-watcher/src/lib.rs"; line = 874; end_line = 877;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let matched = WatchPath { path: matched_path, recursive: request\
      ed.recursive, };" };
  { source = "file-watcher/src/lib.rs"; line = 891; end_line = 894;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = WatchPath { path: path.to_path_buf(), recursive: fa\
      lse, };" };
  { source = "file-watcher/src/lib.rs"; line = 895; end_line = 898;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let matched = WatchPath { path: matched_path, recursive: request\
      ed.recursive, };" };
  { source = "git-utils/src/apply.rs"; line = 677; end_line = 682;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let req = ApplyGitRequest { cwd: root.to_path_buf(), diff: diff.\
      to_string(), revert: false, preflight: false, };" };
  { source = "git-utils/src/apply.rs"; line = 702; end_line = 707;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let req = ApplyGitRequest { cwd: root.to_path_buf(), diff: diff.\
      to_string(), revert: false, preflight: false, };" };
  { source = "git-utils/src/apply.rs"; line = 719; end_line = 724;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let req = ApplyGitRequest { cwd: root.to_path_buf(), diff: diff.\
      to_string(), revert: false, preflight: false, };" };
  { source = "git-utils/src/apply.rs"; line = 741; end_line = 746;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let apply_req = ApplyGitRequest { cwd: root.to_path_buf(), diff:\
       diff.to_string(), revert: false, preflight: false, };" };
  { source = "git-utils/src/apply.rs"; line = 753; end_line = 758;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let revert_req = ApplyGitRequest { cwd: root.to_path_buf(), diff\
      : diff.to_string(), revert: true, preflight: false, };" };
  { source = "git-utils/src/apply.rs"; line = 776; end_line = 781;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let apply_req = ApplyGitRequest { cwd: root.to_path_buf(), diff:\
       diff.to_string(), revert: false, preflight: false, };" };
  { source = "git-utils/src/apply.rs"; line = 790; end_line = 795;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let preflight_req = ApplyGitRequest { cwd: root.to_path_buf(), d\
      iff: diff.to_string(), revert: true, preflight: true, };" };
  { source = "git-utils/src/apply.rs"; line = 820; end_line = 825;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let req1 = ApplyGitRequest { cwd: root.to_path_buf(), diff: diff\
      .to_string(), revert: false, preflight: true, };" };
  { source = "git-utils/src/apply.rs"; line = 838; end_line = 843;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let req2 = ApplyGitRequest { cwd: root.to_path_buf(), diff: diff\
      .to_string(), revert: false, preflight: false, };" };
  { source = "git-utils/src/fsmonitor_tests.rs"; line = 96; end_line = 98;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let mut runner = FakeRunner { responses: responses.into(), };" };
  { source = "git-utils/src/git_process.rs"; line = 48; end_line = 55;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process_tree = KillGitProcessTreeOnDrop { #[cfg(unix)] proce\
      ss_id: child.id()?, #[cfg(windows)] job, #[cfg(unix)] armed: tru\
      e, };" };
  { source = "git-utils/src/info.rs"; line = 379; end_line = 379;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let mut runner = LocalFsmonitorProbeRunner { git, cwd };" };
  { source = "git-utils/src/info.rs"; line = 848; end_line = 851;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut runner = LocalFsmonitorProbeRunner { git, cwd: temp_dir.\
      path(), };" };
  { source = "git-utils/src/status_tests.rs"; line = 183; end_line = 186;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected = GitWorktreeStatus { head_commit_hash: Some(he\
      ad), has_changes: false, };" };
  { source = "git-utils/src/worktree_tests.rs"; line = 35; end_line = 45;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = RepositoryIdentity { common_dir: AbsolutePathBuf:\
      :from_absolute_path_checked( canonicalize_native(primary.join(\"\
      .git\")).expect(\"common git directory\"), ) .expect(\"absolute \
      common directory\"), relative_cwd: PathBuf::from(\"nested\"), pr\
      imary_root: AbsolutePathBuf::from_absolute_path_checked( canonic\
      alize_native(&primary).expect(\"primary checkout\"), ) .expect(\
      \"absolute primary checkout\"), };" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 153; end_line = 156;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let request = PowershellParserRequest { id: self.next_request_id\
      , payload: encode_powershell_base64(script), };" };
  { source = "tools/benches/tool_catalog.rs"; line = 52; end_line = 59;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let tool = ResponsesApiTool { name: format!(\"lookup_{i}\"), des\
      cription: \"Look up a file in the selected drive.\".to_string(),\
       strict: false, defer_loading: None, parameters: schema.clone(),\
       output_schema: None, };" };
  { source = "tools/src/catalog_tool_message_tests.rs"; line = 8; end_line = 23;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let bundled = ResponsesApiTool { name: \"example\".to_string(), \
      description: \"Bundled guidance.\".to_string(), strict: true, de\
      fer_loading: Some(true), parameters: serde_json::from_value(json\
      !({ \"type\": \"object\", \"properties\": { \"text\": {\"type\":\
       \"string\", \"encrypted\": true}, \"title\": {\"type\": \"strin\
      g\", \"encrypted\": true}, \"path\": {\"type\": \"string\"} } })\
      ) .unwrap(), output_schema: Some(json!({\"type\": \"string\"}).i\
      nto()), };" };
  { source = "tools/src/catalog_tool_message_tests.rs"; line = 69; end_line = 72;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let messages = ToolMessage { description: description.map(Into::\
      into), parameters: schema.map(Into::into), };" };
  { source = "tools/src/code_mode.rs"; line = 72; end_line = 87;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let definition = CodeModeToolDefinition { name: code_mode_name_f\
      or_tool_name(&tool_name), tool_name, description: tool.descripti\
      on.clone(), kind: CodeModeToolKind::Function, signature: None, i\
      nput_schema: schema_options.input_schema(&tool.parameters), inpu\
      t_schema_max_bytes: Some(effective_input_schema_max_bytes( tool.\
      parameters.mcp_input_schema_max_bytes, schema_options.input_sche\
      ma_max_bytes, )), output_schema: tool .output_schema .as_ref() .\
      map(ToolOutputSchema::to_value), };" };
  { source = "tools/src/code_mode.rs"; line = 97; end_line = 106;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let definition = CodeModeToolDefinition { name: code_mode_name_f\
      or_tool_name(&tool_name), tool_name, description: tool.descripti\
      on.clone(), kind: CodeModeToolKind::Freeform, input_schema: None\
      , signature: None, input_schema_max_bytes: None, output_schema: \
      None, };" };
  { source = "tools/src/code_mode_tests.rs"; line = 53; end_line = 56;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let eager = ResponsesApiTool { output_schema: Some(crate::mcp_ca\
      ll_tool_result_output_schema(output).into()), ..parsed.clone() }\
      ;" };
  { source = "tools/src/code_mode_tests.rs"; line = 79; end_line = 82;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let options = super::CodeModeSchemaOptions { composition: Schema\
      Composition::IntersectSiblings, ..Default::default() };" };
  { source = "tools/src/code_mode_tests.rs"; line = 151; end_line = 154;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let options = super::CodeModeSchemaOptions { composition, ..Defa\
      ult::default() };" };
  { source = "tools/src/dynamic_tool_tests.rs"; line = 11; end_line = 23;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let tool = DynamicToolFunctionSpec { name: \"lookup_ticket\".to_\
      string(), description: \"Fetch a ticket\".to_string(), input_sch\
      ema: serde_json::json!({ \"properties\": { \"id\": { \"descripti\
      on\": \"Ticket identifier\" } } }), output_schema: None, defer_l\
      oading: false, };" };
  { source = "tools/src/dynamic_tool_tests.rs"; line = 49; end_line = 58;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let tool = DynamicToolFunctionSpec { name: \"lookup_ticket\".to_\
      string(), description: \"Fetch a ticket\".to_string(), input_sch\
      ema: serde_json::json!({ \"type\": \"object\", \"properties\": {\
      } }), output_schema: None, defer_loading: true, };" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 71; end_line = 77;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let configured = IndirectDescriptionPrefixes { namespaces: Some(\
      BTreeMap::from([( \"functions\".into(), \"Catalog guidance.\".in\
      to(), )])), ..Default::default() };" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 89; end_line = 92;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let builtin_only = IndirectDescriptionPrefixes { builtin_tool_na\
      mespaces: configured.namespaces.clone(), ..Default::default() };" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 160; end_line = 163;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let overlapping = IndirectDescriptionPrefixes { namespaces: Some\
      (BTreeMap::from([(\"functions\".into(), \" \".into())])), ..buil\
      tin_only };" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 175; end_line = 181;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let configured = IndirectDescriptionPrefixes { namespaces: Some(\
      BTreeMap::from([( \"functions\".into(), \" \\nFunction guidance.\
      \\t \".into(), )])), ..Default::default() };" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 182; end_line = 191;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = ToolDefinition { name: \"inspect\".to_string(), t\
      ool_name: ToolName::plain(\"inspect\"), description: \"Inspect.\
      \".to_string(), kind: CodeModeToolKind::Function, input_schema: \
      None, signature: None, input_schema_max_bytes: None, output_sche\
      ma: None, };" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 212; end_line = 216;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let configured = IndirectDescriptionPrefixes { namespaces: Some(\
      exact), mcp_servers: Some(servers), ..Default::default() };" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 255; end_line = 265;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let configured = IndirectDescriptionPrefixes { namespaces: Some(\
      BTreeMap::from([( \"mcp__reports_one\".into(), namespace_prefix.\
      into(), )])), mcp_servers: Some(BTreeMap::from([( \"reports.one\
      \".into(), server_prefix.into(), )])), ..Default::default() };" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 283; end_line = 289;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let configured = IndirectDescriptionPrefixes { mcp_servers: Some\
      (BTreeMap::from([ (\"reports.one\".into(), \"First guidance.\".i\
      nto()), (\"reports.two\".into(), \"Second guidance.\".into()), ]\
      )), ..Default::default() };" };
  { source = "tools/src/responses_api_tests.rs"; line = 84; end_line = 97;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let tool = DynamicToolFunctionSpec { name: \"lookup_order\".to_s\
      tring(), description: \"Look up an order\".to_string(), input_sc\
      hema: json!({ \"type\": \"object\", \"properties\": { \"order_id\
      \": {\"type\": \"string\"} }, \"required\": [\"order_id\"], \"ad\
      ditionalProperties\": false, }), output_schema: None, defer_load\
      ing: true, };" };
  { source = "tools/src/tool_output.rs"; line = 228; end_line = 231;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let output = FunctionCallOutputPayload { body: FunctionCallOutpu\
      tBody::Text(self.value.to_string()), success: self.success, };" };
  { source = "tools/src/tool_output_tests.rs"; line = 12; end_line = 47;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let response = ResponseInputItem::Message { role: \"user\".to_st\
      ring(), content: vec![ ContentItem::InputText { text: \"Input te\
      xt\".to_string(), }, ContentItem::OutputText { text: \"Output te\
      xt\".to_string(), annotations: Some(vec![serde_json::json!({\"ty\
      pe\": \"citation\"})]), logprobs: Some(vec![serde_json::json!({\
      \"token\": \"Output\"})]), }, ContentItem::InputImage { image: I\
      mageReference::File { file_id: \"file_123\".to_string(), }, deta\
      il: None, }, ContentItem::InputImage { image: ImageReference::In\
      line { image_url: Arc::from(\"data:image/png;base64,abc\"), }, d\
      etail: None, }, ContentItem::InputAudio { audio: AudioReference:\
      :Inline { audio_url: \"data:audio/wav;base64,def\".to_string(), \
      }, }, ContentItem::InputAudio { audio: AudioReference::File { fi\
      le_id: \"file_audio\".to_string(), }, }, ], phase: None, };" };
  { source = "tools/src/tool_search_tests.rs"; line = 7; end_line = 18;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let function = ResponsesApiTool { name: \"lookup\".to_string(), \
      description: \"Look up an item\".to_string(), strict: true, defe\
      r_loading: None, parameters: JsonSchema::object( BTreeMap::new()\
      ,   None,   None, ), output_schema: Some(serde_json::json!({\"ty\
      pe\": \"object\"}).into()), };" };
  { source = "tools/src/tool_search_tests.rs"; line = 19; end_line = 28;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let custom = crate::FreeformTool { name: \"patch\".to_string(), \
      description: \"Apply a patch\".to_string(), defer_loading: None,\
       format: crate::FreeformToolFormat { r#type: \"grammar\".to_stri\
      ng(), syntax: \"lark\".to_string(), definition: \"start: \\\"pat\
      ch\\\"\".to_string(), }, };" };
  { source = "tools/src/tool_search_tests.rs"; line = 94; end_line = 105;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let function_tool = ResponsesApiTool { name: \"lookup_order\".to\
      _string(), description: \"Look up an order\".to_string(), strict\
      : false, defer_loading: None, parameters: JsonSchema::object( BT\
      reeMap::new(),   None,   None, ), output_schema: Some(serde_json\
      ::json!({ \"type\": \"object\" }).into()), };" };
  { source = "tools/src/tool_search_tests.rs"; line = 138; end_line = 147;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let custom_tool = crate::FreeformTool { name: \"apply_patch\".to\
      _string(), description: \"Apply a patch\".to_string(), defer_loa\
      ding: None, format: crate::FreeformToolFormat { r#type: \"gramma\
      r\".to_string(), syntax: \"lark\".to_string(), definition: \"sta\
      rt: \\\"patch\\\"\".to_string(), }, };" };
  { source = "tools/src/tool_search_tests.rs"; line = 220; end_line = 231;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let function_tool = ResponsesApiTool { name: \"lookup_order\".to\
      _string(), description: \"Look up an order\".to_string(), strict\
      : false, defer_loading: None, parameters: JsonSchema::object( BT\
      reeMap::new(),   None,   None, ), output_schema: Some(serde_json\
      ::json!({\"type\": \"object\"}).into()), };" };
  { source = "tools/src/tool_search_tests.rs"; line = 232; end_line = 241;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let custom_tool = crate::FreeformTool { name: \"apply_patch\".to\
      _string(), description: \"Apply a patch\".to_string(), defer_loa\
      ding: None, format: crate::FreeformToolFormat { r#type: \"gramma\
      r\".to_string(), syntax: \"lark\".to_string(), definition: \"sta\
      rt: \\\"patch\\\"\".to_string(), }, };" };
  { source = "tools/src/tool_spec_tests.rs"; line = 166; end_line = 175;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let custom = FreeformTool { name: \"exec\".to_string(), descript\
      ion: \"Run code\".to_string(), defer_loading: None, format: Free\
      formToolFormat { r#type: \"grammar\".to_string(), syntax: \"lark\
      \".to_string(), definition: \"start: /.+/\".to_string(), }, };" };
]
