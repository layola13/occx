(*
   Completeness deepening round 49 (2026-12-25, tools line):
   body-level remaining literal-construction macro let
   bindings [let <pat> = format!(..) / vec![..] / json!(..) /
   concat!(..);] (586 occurrences over 17 of the 18 owning
   crates; see codex_body_let_literal_macro_semantics for the
   census definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies the core 148
   occurrences (test-file 104; core/tools 142,
   core/unified_exec 6) semantic 1:1, each occurrence a
   record of source, line, end_line, pattern_kind ([ident] /
   [mut-ident]), macro_kind ([format] / [vec] / [json] /
   [concat]), context (what immediately precedes the
   binding), terminator ([semicolon]) and binding text
   verbatim with whitespace outside string literals
   collapsed (comments dropped where collapsing would let
   them swallow code), in source order. ococ overlap: OCaml
   has no Rust literal-macro surface; registered only, no
   replacement.
*)

open Codex_body_let_literal_macro_semantics

let bodied_occurrences = 148

let all_occurrences : literal_macro_let list = [
  { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 97; end_line = 104;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = format!( r#\"\010const instructions = \"{marker\
      }\".repeat(56000);\010const empty = ALL_TOOLS.find(t => t.na\
      me === \"sample__lookup_0\");\010const others = ALL_TOOLS.fi\
      lter(t => t.description === \"Prefix\\n\\nRead\\n\\n\" + ins\
      tructions);\010text([empty.description === \"Prefix\\n\\n\\n\
      \\n\" + instructions, others.length]);\010\"# );" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 589; end_line = 591;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let items = vec![FunctionCallOutputContentItem::InputText { \
      text: \"0123456789012345678901234567890123456789\".to_string\
      (), }];" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 608; end_line = 611;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let items = vec![FunctionCallOutputContentItem::inline_audio\
      (format!( \"data:audio/wav;base64,{}\", \"A\".repeat(100) ))\
      ];" };
  { source = "core/src/tools/code_mode/output_tests.rs"; line = 10; end_line = 21;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let content = vec![ FunctionCallOutputContentItem::InputText \
      { text: \"result\".to_string(), }, FunctionCallOutputConten\
      tItem::InputImage { image: ImageReference::Inline { image_ur\
      l: Arc::from(\"data:image/png;base64,image\"), }, detail: No\
      ne, }, FunctionCallOutputContentItem::inline_audio(\"data:au\
      dio/wav;base64,audio\".to_string()), ];" };
  { source = "core/src/tools/code_mode/output_tests.rs"; line = 44; end_line = 46;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected_content = vec![FunctionCallOutputContentIte\
      m::InputText { text: format!(\"Script failed\\n{expected_tim\
      ing}\\nOutput:\\n\"), }];" };
  { source = "core/src/tools/context.rs"; line = 220; end_line = 220;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let header = format!(\"Wall time: {wall_time_seconds:.4} sec\
      onds\\nOutput:\");" };
  { source = "core/src/tools/context.rs"; line = 288; end_line = 288;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let header = format!(\"Wall time: {wall_time_seconds:.4} sec\
      onds\\nOutput:\");" };
  { source = "core/src/tools/context_tests.rs"; line = 244; end_line = 244;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let link = json!({\"type\": \"resource_link\", \"uri\": \"pa\
      ckage://one\", \"origin_call_id\": \"first\"});" };
  { source = "core/src/tools/context_tests.rs"; line = 415; end_line = 428;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let expected = vec![ FunctionCallOutputContentItem::InputTex\
      t { text: \"line 1\".to_string(), }, FunctionCallOutputConte\
      ntItem::InputImage { image: ImageReference::Inline { image_u\
      rl: Arc::from(\"data:image/png;base64,AAA\"), }, detail: Som\
      e(DEFAULT_IMAGE_DETAIL), }, FunctionCallOutputContentItem::I\
      nputText { text: \"line 2\".to_string(), }, ];" };
  { source = "core/src/tools/context_tests.rs"; line = 606; end_line = 610;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let raw_output = format!( \"HEAD-{}\\n{marker}\\nTAIL-{}\", \
      \"a\".repeat( 100), \"z\".repeat( 100) );" };
  { source = "core/src/tools/events.rs"; line = 426; end_line = 426;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let message = format!(\"execution error: {err:?}\");" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 838; end_line = 838;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut names = vec![patch.name()];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 222; end_line = 222;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut prompt = vec![exec_input(\"exec\"), exec.clone()];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 387; end_line = 387;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let history = vec![exec_input(\"exec\"), exec_output(\"exec\
      \")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 393; end_line = 393;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result_metadata = json!({\"id\": \"latest\"});" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 421; end_line = 421;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let direct_metadata = json!({\"openai/resource_access\": {\"\
      data\": \"d\".repeat(900 * 1024)}});" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 436; end_line = 436;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let code_metadata = json!({\"openai/resource_access\": {\"da\
      ta\": \"c\".repeat(1400 * 1024)}});" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 448; end_line = 448;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let history = vec![direct, exec_input(\"exec\"), ordinary_co\
      de.clone()];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 504; end_line = 504;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut history = vec![direct.clone()];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 521; end_line = 521;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let large_metadata = json!({\"provider\": \"x\".repeat(2100 \
      * 1024)});" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 541; end_line = 541;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut old = vec![direct.clone(), exec_input(\"old\"), exec\
      _output(\"old\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 559; end_line = 559;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut compact = vec![exec_input(\"exec\"), exec_output(\"e\
      xec\"), direct.clone()];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 570; end_line = 570;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_access = json!({\"resource_coverage\": \"comple\
      te\", \"resources\": []});" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 831; end_line = 831;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let origin = format!(\"exec-{index}\");" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 853; end_line = 853;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut prompt = vec![exec_input(&origin), exec_output(&orig\
      in)];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1050; end_line = 1050;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut prompt = vec![exec_input(\"exec\"), exec_output(\"ex\
      ec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1077; end_line = 1077;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut prompt = vec![exec_input(\"exec\"), exec_output(\"ex\
      ec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1102; end_line = 1107;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut busy_prompt = vec![ exec_input(\"busy-exec\"), exec_\
      output(\"busy-exec\"), wait_input(\"busy-wait\", &busy_cell)\
      , output(\"busy-wait\"), ];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1132; end_line = 1132;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({ \"provider\": { \"ids\": [\"CLATE\"] \
      } });" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1456; end_line = 1459;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = json!({ \"_codex_executed_tool_call_truncate\
      d\": true, \"padding\": \"x\".repeat(40 * 1024), });" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1609; end_line = 1609;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({ \"all-keys\": { \"ids\": [\"R1\"] }, \
      \"other\": true });" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1619; end_line = 1619;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let json = json!({\"content\": [{\"type\": \"text\", \"text\
      \": \"private\".repeat(80 * 1024)}]});" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1648; end_line = 1648;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let large_metadata = json!({ \"oversized\": \"x\".repeat(40 \
      * 1024) });" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1689; end_line = 1689;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_metadata = json!({\"openai/resource_access\": {\"r\
      esources\": [\"first\"]}, \"other\": true});" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1690; end_line = 1690;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_metadata = json!({\"openai/resource_access\": {\"\
      resources\": [\"second\"]}});" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1728; end_line = 1728;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut history = vec![exec_input(\"exec\"), exec_output(\"e\
      xec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1736; end_line = 1736;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({\"openai/resource_access\": {\"resourc\
      es\": [\"result\"]}});" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1786; end_line = 1786;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut history = vec![exec_input(\"exec\"), exec_output(\"e\
      xec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1793; end_line = 1793;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({\"provider\": \"late\"});" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1822; end_line = 1822;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let history = vec![exec_input(\"old-exec\"), exec_output(\"o\
      ld-exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1829; end_line = 1829;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({\"provider\": \"late\"});" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1891; end_line = 1891;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut history = vec![exec_input(\"old-exec\"), exec_output\
      (\"old-exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1934; end_line = 1934;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({\"openai/resource_access\": {\"resourc\
      es\": [\"result\"]}});" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2007; end_line = 2010;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({ \"openai/resource_access\": {\"resour\
      ces\": [\"result\"]}, \"optional\": \"x\".repeat(2 * 1024 * \
      1024), });" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2030; end_line = 2034;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = json!({ \"_codex_executed_tool_call_truncate\
      d\": true, \"padding\": \"x\".repeat(8_120), }) .to_string()\
      ;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2059; end_line = 2059;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut ambiguous = vec![history[0].clone(), history[1].clon\
      e(), history[1].clone()];" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 65; end_line = 65;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({\"openai/resource_access\": {\"connect\
      or\": \"example\"}});" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 78; end_line = 78;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut first = vec![old.clone()];" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 89; end_line = 89;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut next = vec![current.clone()];" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 99; end_line = 99;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut pruned = vec![old];" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 106; end_line = 106;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut after_refresh = vec![current];" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 240; end_line = 240;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let body = json!({\"content\": [{\"type\": \"text\", \"text\
      \": \"x\".repeat(text_bytes)}]});" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 242; end_line = 242;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({\"provider\": \"observed\"});" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 251; end_line = 251;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let argv = vec![\"apply_patch\".to_string(), patch.to_string\
      ()];" };
  { source = "core/src/tools/handlers/config.rs"; line = 156; end_line = 159;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut choices = vec![ json!({\"const\": \"no\", \"title\": \
      \"Keep current settings\"}), json!({\"const\": \"now\", \"t\
      itle\": \"Apply for this session\"}), ];" };
  { source = "core/src/tools/handlers/config.rs"; line = 397; end_line = 401;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut result = json!({ \"updated\": change, \"scope\": \"T\
      his session, including later turns until the chat unloads.\"\
      , \"saved_as_default\": false, });" };
  { source = "core/src/tools/handlers/dynamic.rs"; line = 221; end_line = 224;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut result = serde_json::json!({ \"content\": [{\"type\"\
      : \"text\", \"text\": text}], \"isError\": !success, });" };
  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 81; end_line = 81;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let fields = json!({\"threads\": [{\"id\":\"abc\"}]});" };
  { source = "core/src/tools/handlers/list_available_plugins_to_install_spec.rs"; line = 8; end_line = 10;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let description = format!( \"# List plugin/connector install \
      candidates\\n\\nUse this tool only when both are true:\\n- \
      The user explicitly asks to use a specific plugin or connect\
      or that is not already available in the current context or a\
      ctive `tools` list.\\n- `{TOOL_SEARCH_TOOL_NAME}` is not ava\
      ilable, or it has already been called and did not find or ma\
      ke the requested tool callable.\\n\\nReturns known plugins a\
      nd connectors that can be passed to `{REQUEST_PLUGIN_INSTALL\
      _TOOL_NAME}`. When both a plugin and a connector match, pref\
      er the plugin; use the connector only when its corresponding \
      plugin is already installed.\\n\" );" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 626; end_line = 626;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool_name = format!(\"{}.{}\", tool.server_name(), tool.\
      tool.name);" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 656; end_line = 659;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let mut tags = vec![( \"mcp_server\", self.definition.tool_i\
      nfo.server_name().to_owned(), )];" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 783; end_line = 788;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut parts = vec![ flat_tool_name(&tool_name).into_owned(\
      ), info.callable_name.clone(), info.tool.name.to_string(), i\
      nfo.server_name().to_owned(), ];" };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 188; end_line = 188;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = json!({\"server\": \"hosted\", \"resources\": \
      []});" };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 63; end_line = 63;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let full_description = format!(\"{}\240\159\166\128keep the \
      complete app metadata\", \"\195\169\".repeat(499));" };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 89; end_line = 89;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let full_description = format!(\"{expected_description}\240\
      \159\166\128overflow\");" };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let full_description = format!(\"{expected_description}overf\
      low\");" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 221; end_line = 221;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let suggestion_id = format!(\"request_plugin_install_{call_i\
      d}\");" };
  { source = "core/src/tools/handlers/request_plugin_install_spec.rs"; line = 92; end_line = 97;
    pattern_kind = "ident"; macro_kind = "concat";
    context = "block-head"; terminator = "semicolon";
    text = "let expected_description = concat!( \"# Request plugin/conne\
      ctor install\\n\\n\", \"Use this tool only after `list_avail\
      able_plugins_to_install` returns a plugin or connector that \
      exactly matches the user's explicit request.\\n\\n\", \"Do n\
      ot use it for adjacent capabilities, broad recommendations, \
      or tools that merely seem useful. Pass the returned `tool_ty\
      pe` through directly, and pass the returned `id` as `tool_id\
      `.\\n\\n\", \"IMPORTANT: DO NOT call this tool in parallel w\
      ith other tools.\", );" };
  { source = "core/src/tools/handlers/request_plugin_install_spec.rs"; line = 148; end_line = 156;
    pattern_kind = "ident"; macro_kind = "concat";
    context = "block-head"; terminator = "semicolon";
    text = "let expected_description = concat!( \"# Suggest a recommende\
      d plugin installation\\n\\n\", \"Use this tool only when all \
      of the following are true:\\n\", \"- The user explicitly as\
      ks to use a specific plugin that is not already available in \
      the current context or active `tools` list.\\n\", \"- Tool \
      search has already been exhausted and did not find or make t\
      he requested tool callable.\\n\", \"- The plugin is listed i\
      n `<recommended_plugins>`.\\n\\n\", \"Do not use it for adja\
      cent capabilities, broad recommendations, or plugins that me\
      rely seem useful. Briefly explain why the plugin can help wi\
      th the current request in `suggest_reason`.\\n\\n\", \"IMPOR\
      TANT: DO NOT call this tool in parallel with other tools.\", \
      );" };
  { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 118; end_line = 118;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut lines = vec![question.title.clone()];" };
  { source = "core/src/tools/handlers/shell_spec.rs"; line = 240; end_line = 240;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let mut sandbox_permission_values = vec![json!(\"use_default\
      \")];" };
  { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 22; end_line = 22;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = vec![info.entry.to_loadable_spec()];" };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 93; end_line = 95;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let description = format!( \"# Tool discovery\\n\\nSearches \
      over deferred tool metadata with BM25 and exposes matching t\
      ools for the next model call.{source_section}Some of the too\
      ls may not have been provided to you upfront, and you should \
      use this tool (`{TOOL_SEARCH_TOOL_NAME}`) to search for the \
      required tools. For MCP tool discovery, always use `{TOOL_S\
      EARCH_TOOL_NAME}` instead of `list_mcp_resources` or `list_m\
      cp_resource_templates`.\" );" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 353; end_line = 353;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let message = format!(\"exec_command failed: {err:?}\");" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 134; end_line = 137;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let already_present = format!( \"{}:{path_dir}:{extra_path_d\
      ir}:/usr/bin:/bin\", temp_dir.path().display() );" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 288; end_line = 292;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let json = serde_json::json!({ \"cmd\": \"echo hello\", \"sh\
      ell\": powershell_path, }) .to_string();" };
  { source = "core/src/tools/handlers/view_image_spec.rs"; line = 51; end_line = 61;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut schema = json!({ \"type\": \"object\", \"properties\
      \": { \"image_url\": { \"type\": \"string\", \"description\"\
      : \"Data URL for the loaded image.\" } }, \"required\": [\"i\
      mage_url\"], \"additionalProperties\": false });" };
  { source = "core/src/tools/network_approval.rs"; line = 810; end_line = 811;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy_denial_message = format!(\"Network access to \\\"\
      {target}\\\" was blocked by policy.\");" };
  { source = "core/src/tools/network_approval.rs"; line = 812; end_line = 812;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prompt_reason = format!(\"Network access to {} requires \
      approval\", request.host);" };
  { source = "core/src/tools/network_approval.rs"; line = 888; end_line = 888;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prompt_command = vec![\"network-access\".to_string(), ta\
      rget.clone()];" };
  { source = "core/src/tools/network_approval.rs"; line = 907; end_line = 907;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let approval_call_id = format!(\"{guardian_approval_id}#{}\"\
      , Uuid::new_v4());" };
  { source = "core/src/tools/network_approval.rs"; line = 1096; end_line = 1096;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let message = format!(\"Failed to apply network policy amend\
      ment: {err}\");" };
  { source = "core/src/tools/registry.rs"; line = 900; end_line = 900;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let message = format!(\"tool {tool_name} invoked with incomp\
      atible payload\");" };
  { source = "core/src/tools/registry_tests.rs"; line = 1107; end_line = 1110;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let metadata = serde_json::json!({ \"openai/resource_access\
      \": { \"resources\": [] }, \"provider/custom\": { \"items\": \
      [1, null, { \"value\": true }] }, });" };
  { source = "core/src/tools/registry_tests.rs"; line = 1262; end_line = 1304;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = vec![ RecordedToolLifecycle::Start { call_id: \
      \"ok-call\".to_string(), tool_name: ok_tool.clone().with_de\
      fault_namespace(), root_turn_id: Some(\"root-turn\".to_strin\
      g()), }, RecordedToolLifecycle::Finish { call_id: \"ok-call\
      \".to_string(), tool_name: ok_tool.with_default_namespace(), \
      outcome: codex_extension_api::ToolCallOutcome::Completed { \
      success: false }, }, RecordedToolLifecycle::Start { call_id: \
      \"failing-call\".to_string(), tool_name: failing_tool.clone\
      (), root_turn_id: Some(\"root-turn\".to_string()), }, Record\
      edToolLifecycle::Finish { call_id: \"failing-call\".to_strin\
      g(), tool_name: failing_tool, outcome: codex_extension_api::\
      ToolCallOutcome::Failed { handler_executed: true, }, }, Reco\
      rdedToolLifecycle::Start { call_id: \"partial-call\".to_stri\
      ng(), tool_name: partial_tool.clone().with_default_namespace\
      (), root_turn_id: Some(\"root-turn\".to_string()), }, Record\
      edToolLifecycle::Finish { call_id: \"partial-call\".to_strin\
      g(), tool_name: partial_tool.with_default_namespace(), outco\
      me: codex_extension_api::ToolCallOutcome::Failed { handler_e\
      xecuted: true, }, }, RecordedToolLifecycle::Finish { call_id\
      : \"reviewed-call\".to_string(), tool_name: reviewed_tool, o\
      utcome: codex_extension_api::ToolCallOutcome::Failed { handl\
      er_executed: false, }, }, ];" };
  { source = "core/src/tools/registry_tests.rs"; line = 1413; end_line = 1423;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let hook = serde_json::json!({ \"matcher\": \"^apply_patch$\
      \", \"hooks\": [{ \"type\": \"mcp_tool\", \"server\": \"test\
      -hook\", \"tool\": \"wait\", \"input\": { \"command\": \"${t\
      ool_input.command}\", }, }], });" };
  { source = "core/src/tools/router_tests.rs"; line = 570; end_line = 597;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dynamic_tools = vec![DynamicToolSpec::Namespace(DynamicT\
      oolNamespaceSpec { name: \"codex_app\".to_string(), descript\
      ion: \"Codex app tools.\".to_string(), tools: vec![ DynamicT\
      oolNamespaceTool::Function(DynamicToolFunctionSpec { name: h\
      idden_tool.to_string(), description: \"Hidden until discover\
      ed.\".to_string(), input_schema: json!({ \"type\": \"object\
      \", \"properties\": {}, \"additionalProperties\": false, }), \
      output_schema: None, defer_loading: true, }), DynamicToolNa\
      mespaceTool::Function(DynamicToolFunctionSpec { name: visibl\
      e_tool.to_string(), description: \"Visible immediately.\".to\
      _string(), input_schema: json!({ \"type\": \"object\", \"pro\
      perties\": {}, \"additionalProperties\": false, }), output_s\
      chema: None, defer_loading: false, }), ], })];" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 510; end_line = 514;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut rewritten = vec![ shell_path.to_string(), wrapper_fl\
      ag.to_string(), rewritten_script, ];" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 573; end_line = 573;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let marker_pattern = format!(\"{}\\\\ *\", CODEX_PROXY_GIT_S\
      SH_COMMAND_MARKER.trim_end());" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 598; end_line = 598;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let set_var = format!(\"{variable_prefix}_SET_{idx}\");" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 599; end_line = 599;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let value_var = format!(\"{variable_prefix}_{idx}\");" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 608; end_line = 608;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let set_var = format!(\"{variable_prefix}_SET_{idx}\");" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 609; end_line = 609;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let value_var = format!(\"{variable_prefix}_{idx}\");" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 650; end_line = 654;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let command = vec![ \"powershell.exe\".to_string(), \"-Comma\
      nd\".to_string(), \"Write-Output ok\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 677; end_line = 681;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let command = vec![ \"powershell.exe\".to_string(), \"-Encod\
      edCommand\".to_string(), \"VwByAGkAdABlAC0ATwB1AHQAcAB1AHQAI\
      ABvAGsA\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 705; end_line = 710;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let command = vec![ \"pwsh.exe\".to_string(), \"-NoProfile\"\
      .to_string(), \"-Command\".to_string(), \"Write-Output ok\".\
      to_string(), ];" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 725; end_line = 730;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let command = vec![ r\"C:\\Program Files\\WindowsApps\\Micro\
      soft.PowerShell_7.6.4.0_x64__8wekyb3d8bbwe\\pwsh.exe\" .to_s\
      tring(), \"-Command\".to_string(), \"Write-Output ok\".to_st\
      ring(), ];" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 746; end_line = 751;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let command = vec![ r\"C:\\Program Files\\WindowsApps\\Micro\
      soft.PowerShell_7.6.4.0_x64__8wekyb3d8bbwe\\pwsh.exe\" .to_s\
      tring(), \"-Command\".to_string(), \"Write-Output ok\".to_st\
      ring(), ];" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 767; end_line = 771;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"echo ok\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 789; end_line = 794;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let command = vec![ r\"C:\\Program Files\\WindowsApps\\Micro\
      soft.PowerShell_7.6.4.0_x64__8wekyb3d8bbwe\\pwsh.exe\" .to_s\
      tring(), \"-Command\".to_string(), \"Write-Output ok\".to_st\
      ring(), ];" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 826; end_line = 831;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let command = vec![ r\"C:\\Program Files\\WindowsApps\\Micro\
      soft.PowerShell_7.6.4.0_x64__8wekyb3d8bbwe\\pwsh.exe\" .to_s\
      tring(), \"-Command\".to_string(), \"Write-Output ok\".to_st\
      ring(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 377; end_line = 381;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"echo hello\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 405; end_line = 409;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"echo 'hello'\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 430; end_line = 434;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/zsh\".to_string(), \"-lc\".to_str\
      ing(), \"echo hello\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 458; end_line = 462;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"echo hello\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 486; end_line = 492;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"printf '%s %s' \\\"$0\\\" \\\"$1\\\"\".to_string()\
      , \"arg0\".to_string(), \"arg1\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 516; end_line = 516;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let copy_key = format!(\"{SNAPSHOT_BROKERED_VALUE_ENV_PREFIX\
      }OPENAI_API_KEY\");" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 525; end_line = 531;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/zsh\".to_string(), flag.to_string\
      (), \"printf '%s %s' \\\"$0\\\" \\\"$1\\\"\".to_string(), \"\
      arg0\".to_string(), \"arg1\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 566; end_line = 570;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"printf '%s|%s' \\\"$TEST_ENV_SNAPSHOT\\\" \\\"${SN\
      APSHOT_ONLY-unset}\\\"\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 605; end_line = 610;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"printf '%s|%s|%s' \\\"$CODEX_THREAD_ID\\\" \\\"$CO\
      DEX_TOOL_CALL_ID\\\" \\\"$CODEX_VERSION\\\"\" .to_string(), \
      ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 651; end_line = 655;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"printenv CODEX_PERMISSION_PROFILE\".to_string(), ]\
      ;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 689; end_line = 693;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), format!(\"printenv {key}\"), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 723; end_line = 727;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"printenv CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS\"\
      .to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 778; end_line = 782;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"printf '%s' \\\"${CODEX_PLUGIN_METRICS_OUTPUT-unse\
      t}\\\"\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 826; end_line = 831;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"printf '%s\\\\n%s\\\\n%s\\\\n%s' \\\"$PIP_PROXY\\\
      \" \\\"$HTTP_PROXY\\\" \\\"$http_proxy\\\" \\\"$GIT_SSH_COMM\
      AND\\\"\" .to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 878; end_line = 882;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ path.to_string(), \"-c\".to_string(), \"\
      exec /bin/sh -c 'printf %s \\\"$GH_TOKEN\\\"'\".to_string(), \
      ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 950; end_line = 956;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-c\".to_str\
      ing(), \"corp_auth \\\"$1\\\"\".to_string(), \"brokered-shel\
      l\".to_string(), \"github.example.com\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1112; end_line = 1113;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let application_script = format!(\"export ENV='{startup_path\
      }'\\nexport SNAPSHOT_APPLICATION_FILE='{startup_path}'\\n\")\
      ;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1115; end_line = 1115;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let strict_script = format!(\"set -eu\\nexport ENV='{startup\
      _path}'\\n\");" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1198; end_line = 1204;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bash_posix_command = vec![ bash_posix_path.clone(), \"-c\
      \".to_string(), format!( \"'{bash_posix_path}' -ic 'printf \
      \\\"%s|%s\\\" \\\"$OPENAI_API_KEY\\\" \\\"${{ENV-unset}}\\\"\
      '\" ), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1245; end_line = 1249;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let application_command = vec![ \"/bin/bash\".to_string(), \
      \"-c\".to_string(), \"printf '%s' \\\"$ENV\\\"\".to_string()\
      , ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1322; end_line = 1326;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ renamed_zsh.display().to_string(), \"-lc\
      \".to_string(), \"printf '%s\\\\n%s' \\\"$OPENAI_API_KEY\\\" \
      \\\"$ZDOTDIR\\\"\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1370; end_line = 1376;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ system_startup_zsh.display().to_string()\
      , \"-c\".to_string(), format!( \"set +x\\nprintf '%s\\\\n%s\
      \\\\n%s\\\\n%s\\\\n%s\\\\n' \\\"${{OPENAI_API_KEY-unset}}\\\
      \" \\\"${{AUTH_HEADER-unset}}\\\" \\\"${{{SNAPSHOT_BROKERED_\
      VALUE_ENV_PREFIX}AUTH_HEADER-unset}}\\\" \\\"${{{SNAPSHOT_BR\
      OKERED_VALUE_ENV_PREFIX}OPENAI_API_KEY-unset}}\\\" \\\"${{{S\
      NAPSHOT_BROKERED_UNSET_ENV_PREFIX}OPENAI_API_KEY-unset}}\\\"\
      \\nenv -0\" ), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1457; end_line = 1459;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale_command = format!( \"{CODEX_PROXY_GIT_SSH_COMMAND_\
      MARKER}ssh -o ProxyCommand='nc -X 5 -x 127.0.0.1:8081 %h %p'\
      \" );" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1460; end_line = 1462;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fresh_command = format!( \"{CODEX_PROXY_GIT_SSH_COMMAND_\
      MARKER}ssh -o ProxyCommand='nc -X 5 -x 127.0.0.1:48081 %h %p\
      '\" );" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1473; end_line = 1477;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), format!(\"printf '%s' \\\"${PROXY_GIT_SSH_COMMAND_EN\
      V_KEY}\\\"\"), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1501; end_line = 1503;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale_command = format!( \"{CODEX_PROXY_GIT_SSH_COMMAND_\
      MARKER}ssh -o ProxyCommand='nc -X 5 -x 127.0.0.1:8081 %h %p'\
      \" );" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1515; end_line = 1519;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), format!(\"printf '%s' \\\"${PROXY_GIT_SSH_COMMAND_EN\
      V_KEY}\\\"\"), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1543; end_line = 1545;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale_command = format!( \"{CODEX_PROXY_GIT_SSH_COMMAND_\
      MARKER}ssh -o ProxyCommand='nc -X 5 -x 127.0.0.1:8081 %h %p'\
      \" );" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1556; end_line = 1562;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), format!( \"if [ \\\"${{{PROXY_GIT_SSH_COMMAND_ENV_KE\
      Y}+x}}\\\" = x ]; then printf 'set'; else printf 'unset'; fi\
      \" ), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1592; end_line = 1596;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"printf '%s' \\\"$HTTP_PROXY\\\"\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1635; end_line = 1643;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), format!( \"if [ \\\"${{PIP_PROXY+x}}\\\" = x ]; then \
      printf 'pip:%s\\\\n' \\\"$PIP_PROXY\\\"; else printf 'pip:u\
      nset\\\\n'; fi; \\\010             printf 'http:%s\\\\n' \\\
      \"$HTTP_PROXY\\\"; \\\010             if [ \\\"${{{PROXY_ACT\
      IVE_ENV_KEY}+x}}\\\" = x ]; then printf 'active:%s' \\\"${PR\
      OXY_ACTIVE_ENV_KEY}\\\"; else printf 'active:unset'; fi\" ), \
      ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1681; end_line = 1685;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"printf '%s' \\\"$PATH\\\"\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1714; end_line = 1718;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"printf '%s' \\\"$PATH\\\"\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1780; end_line = 1784;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"printf '%s' \\\"$PATH\\\"\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1823; end_line = 1827;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"printf '%s' \\\"$OPENAI_API_KEY\\\"\".to_string(), \
      ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1875; end_line = 1879;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![ \"/bin/bash\".to_string(), \"-lc\".to_st\
      ring(), \"if [ \\\"${CODEX_TEST_UNSET_OVERRIDE+x}\\\" = x ]; \
      then printf 'set:%s' \\\"$CODEX_TEST_UNSET_OVERRIDE\\\"; el\
      se printf 'unset'; fi\".to_string(), ];" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1904; end_line = 1904;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let copy_key = format!(\"{SNAPSHOT_BROKERED_VALUE_ENV_PREFIX\
      }OPENAI_API_KEY\");" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1979; end_line = 1979;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let unset_marker_key = format!(\"{SNAPSHOT_BROKERED_UNSET_EN\
      V_PREFIX}OPENAI_API_KEY\");" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 400; end_line = 405;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let argv = vec![ \"/bin/bash\".to_string(), \"-lc\".to_strin\
      g(), \"printf 'caf\195\169 au lait'\".to_string(), String::n\
      ew(), ];" };
  { source = "core/src/tools/spec_plan.rs"; line = 712; end_line = 712;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let name = format!(\"{namespace}.{}\", tool_name.name);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1115; end_line = 1115;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut allowed = vec![ToolName::namespaced(\"permissions\", \
      \"request_permissions\")];" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 108; end_line = 108;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = vec![\"bash\".to_string(), \"-lc\".to_string()\
      , cmd.to_string()];" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 234; end_line = 234;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec_server_process_id = format!(\"{process_id}-{}\", Uu\
      id::new_v4());" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 837; end_line = 848;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let meta = vec![ (1, now - Duration::from_secs(40), false), \
      (2, now - Duration::from_secs(30), true), (3, now - Duration\
      ::from_secs(20), false), (4, now - Duration::from_secs(19), \
      false), (5, now - Duration::from_secs(18), false), (6, now - \
      Duration::from_secs(17), false), (7, now - Duration::from_s\
      ecs(16), false), (8, now - Duration::from_secs(15), false), \
      (9, now - Duration::from_secs(14), false), (10, now - Durati\
      on::from_secs(13), false), ];" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 858; end_line = 869;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let meta = vec![ (1, now - Duration::from_secs(40), false), \
      (2, now - Duration::from_secs(30), false), (3, now - Duratio\
      n::from_secs(20), false), (4, now - Duration::from_secs(19), \
      false), (5, now - Duration::from_secs(18), false), (6, now \
      - Duration::from_secs(17), false), (7, now - Duration::from_\
      secs(16), false), (8, now - Duration::from_secs(15), false), \
      (9, now - Duration::from_secs(14), false), (10, now - Durat\
      ion::from_secs(13), false), ];" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 879; end_line = 890;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let meta = vec![ (1, now - Duration::from_secs(40), false), \
      (2, now - Duration::from_secs(30), false), (3, now - Duratio\
      n::from_secs(20), true), (4, now - Duration::from_secs(19), \
      false), (5, now - Duration::from_secs(18), false), (6, now - \
      Duration::from_secs(17), false), (7, now - Duration::from_s\
      ecs(16), false), (8, now - Duration::from_secs(15), false), \
      (9, now - Duration::from_secs(14), false), (10, now - Durati\
      on::from_secs(13), true), ];" };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 173; end_line = 173;
    pattern_kind = "mut-ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut reason = format!(\"Send input to an existing termina\
      l. {authority}\");" };
]
