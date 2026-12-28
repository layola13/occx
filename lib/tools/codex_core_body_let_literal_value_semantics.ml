(*
   Completeness deepening round 52 (2026-12-25, tools line):
   body-level remaining literal-value let bindings
   [let <pat> = <literal>;] (476 occurrences over 17 of
   the 18 owning crates; see
   codex_body_let_literal_value_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core). This module bodies core 121 occurrences (test-file 82; core/tools 111,
   core/unified_exec 10)
   semantic 1:1, each occurrence a record of source, line,
   end_line, pattern_kind ([ident] / [mut-ident] / [tuple]),
   literal_kind ([string] / [byte-string] / [array] /
   [tuple] / [numeric] / [bool]), context (what immediately
   precedes the binding), terminator ([semicolon]) and
   binding text verbatim with whitespace outside string
   literals collapsed (comments dropped where collapsing
   would let them swallow code), in source order. ococ
   overlap: OCaml spells these values with its own string,
   array, tuple, numeric and boolean literals and has no
   Rust byte-string or raw-string surface; registered
   only, no replacement.
*)

open Codex_body_let_literal_value_semantics

let bodied_occurrences = 121

let all_occurrences : literal_value_let list = [
  { source = "core/src/tools/approvals.rs"; line = 888; end_line = 888;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let tool_name = \"unified_exec\";" };
  { source = "core/src/tools/code_mode/telemetry.rs"; line = 52; end_line = 52;
    pattern_kind = "mut-ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let mut outcome = \"failed\";" };
  { source = "core/src/tools/context_tests.rs"; line = 233; end_line = 233;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = \"Wall time: 0.0000 seconds\\nOutput:\\n{\\\"changed\
      \\\":true}\\nAdditional details\";" };
  { source = "core/src/tools/context_tests.rs"; line = 278; end_line = 278;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let image_url = \"data:image/png;base64,AAA\";" };
  { source = "core/src/tools/context_tests.rs"; line = 627; end_line = 627;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_header = \"Chunk ID: abc123\\nWall time: 1.2500 seconds\
      \\nProcess exited with code 0\\nOriginal token count: 42000\\nOutput\
      :\\n\";" };
  { source = "core/src/tools/events.rs"; line = 117; end_line = 123;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let metric_tags = [ (\"skill\", operation.plugin_name), (\"artifact_\
      type\", operation.artifact_type), (\"operation_kind\", operation.ope\
      ration_kind), (\"output_format\", operation.output_format), (\"execu\
      tion_backend\", \"unified_exec\"), ];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 236; end_line = 236;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = (std::mem::discriminant(item), call_id.to_string());" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 317; end_line = 317;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut attached = false;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 329; end_line = 329;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = (std::mem::discriminant(item), call_id.to_string());" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 471; end_line = 471;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = (std::mem::discriminant(item), call_id.to_string());" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 533; end_line = 533;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = (std::mem::discriminant(&*item), call_id.to_string());" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 157; end_line = 157;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut pending = [exec_input(\"exec\"), exec_output(\"exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 220; end_line = 220;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = [\"normalized_alias__lookup\".to_owned()];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 241; end_line = 251;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut items = [ output(\"shell\"), exec_output(\"exec\"), output(\
      \"wait\"), ResponseItem::from(ResponseInputItem::ToolSearchOutput { \
      call_id: \"search\".into(), status: \"completed\".into(), execution:\
       \"client\".into(), tools: vec![json!({\"type\": \"function\", \"nam\
      e\": \"existing_tool\"})], }), ];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 331; end_line = 331;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut items = [exec_input(\"exec\"), output];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 920; end_line = 920;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut items = [exec_input(\"bounded-output\"), exec_output(\"bound\
      ed-output\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 964; end_line = 964;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut replayed_items = [exec_output(\"bounded-output\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1008; end_line = 1008;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut items = [exec_input(\"output\"), exec_output(\"output\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1028; end_line = 1028;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let mut items = [exec_input(\"output\"), exec_output(\"output\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1277; end_line = 1277;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut prompt = [exec_input(origin), exec_output(origin)];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1292; end_line = 1292;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut retry = [exec_output(origin)];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1309; end_line = 1309;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut prompt = [wait_input(\"wait\", &cell), output(\"wait\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1316; end_line = 1316;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut compacted = [output(\"wait\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1364; end_line = 1364;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut last = [wait_input(\"last-wait\", &cell), output(\"last-wait\
      \")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1377; end_line = 1377;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut original = [exec_input(\"reused-exec\"), exec_output(\"reuse\
      d-exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1386; end_line = 1386;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut prompt = [exec_input(\"reused-exec\"), exec_output(\"reused-\
      exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1405; end_line = 1405;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut prompt = [exec_input(\"reused\"), exec_output(\"reused\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1433; end_line = 1433;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut collision = [exec_input(\"exec-collision\"), exec_output(\"e\
      xec-collision\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1442; end_line = 1442;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut first = [exec_input(\"exec-late\"), exec_output(\"exec-late\
      \")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1446; end_line = 1446;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut late = [exec_input(\"exec-late\"), exec_output(\"exec-late\"\
      )];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1470; end_line = 1470;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut initial = [exec_input(\"exec\"), exec_output(\"exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1483; end_line = 1483;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut wait = [wait_input(\"wait\", &cell), output(\"wait\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1601; end_line = 1601;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut history = [exec_input(\"exec\"), exec_output(\"exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1644; end_line = 1644;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut retry = [exec_output(\"exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1657; end_line = 1657;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut retry = [exec_output(\"exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1680; end_line = 1680;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let history = [exec_input(\"exec\"), exec_output(\"exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1926; end_line = 1926;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let history = [exec_input(\"exec\"), exec_output(\"exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1975; end_line = 1975;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut duplicate = [exec_input(\"exec\"), exec_output(\"exec\"), ex\
      ec_output(\"exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1987; end_line = 1987;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut retry = [exec_input(\"exec\"), exec_output(\"exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1999; end_line = 1999;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let history = [exec_input(\"exec\"), exec_output(\"exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2043; end_line = 2043;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let history = [exec_input(\"exec\"), exec_output(\"exec\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2099; end_line = 2108;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut items = [ exec_input(\"late-output\"), exec_output(\"late-ou\
      tput\"), exec_input(\"active-output\"), exec_output(\"active-output\
      \"), exec_input(\"finished-output\"), exec_output(\"finished-output\
      \"), exec_input(\"fresh-output\"), exec_output(\"fresh-output\"), ];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2164; end_line = 2164;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut items = [exec_input(\"fresh-output\"), exec_output(\"fresh-o\
      utput\")];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2184; end_line = 2184;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut original = [exec_input(\"exec-a\"), exec_output(\"exec-a\")]\
      ;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2223; end_line = 2223;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut terminal = [wait_input(\"wait-a\", &cell), output(\"wait-a\"\
      )];" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2233; end_line = 2233;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut other = [exec_input(\"exec-b\"), exec_output(\"exec-b\")];" };
  { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; line = 119; end_line = 119;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut fresh = false;" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 164; end_line = 164;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut first = [attach(\"first\", json!({\"argument\": \"x\".repeat\
      (1024)}))];" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 175; end_line = 175;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut retry = [first, attach(\"second\", json!({}))];" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 286; end_line = 290;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let history = [ history[0].clone(), attach(\"replacement\"), attach(\
      \"over-cap\"), ];" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 292; end_line = 292;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut foreign = [output(\"replacement\")];" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 338; end_line = 338;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = [json!({\"result\": \"first\"}), json!({\"result\": \
      \"second\"})];" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 347; end_line = 347;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut outputs = [output(\"reused\"), output(\"reused\")];" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 348; end_line = 351;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_ids = [ ResponseItemId::with_suffix(\"fco\", \"first\")\
      , ResponseItemId::with_suffix(\"fco\", \"second\"), ];" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 406; end_line = 406;
    pattern_kind = "ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let available = 512;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 554; end_line = 554;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let target_environments = [turn_environment.selection.environment_id\
      .as_str()];" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 244; end_line = 250;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = r#\"*** Begin Patch\n*** Update File: old/name.txt\n*** \
      Move to: renamed/dir/name.txt\n@@\n-old content\n+new content\n*** E\
      nd Patch\"#;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 545; end_line = 545;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut captured_image_bytes = 0_usize;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 1046; end_line = 1049;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut items = [serde_json::from_value(json!({ \"type\": \"custom_t\
      ool_call_output\", \"call_id\": \"exec-mcp-post\", \"output\": \"not\
      es\", })) .expect(\"Code Mode output\")];" };
  { source = "core/src/tools/handlers/mod.rs"; line = 643; end_line = 643;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let empty_temporary_directories = [];" };
  { source = "core/src/tools/handlers/mod.rs"; line = 653; end_line = 653;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let temporary_directories = [temporary_directory];" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 84; end_line = 85;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let return_value_description = \"Returns the spawned agent id plus t\
      he user-facing nickname when available.\";" };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 293; end_line = 293;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let connectors = [calendar, gmail];" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 555; end_line = 555;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut considered = 0;" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 628; end_line = 641;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dynamic_tools = [DynamicToolFunctionSpec { name: \"automation_up\
      date\".to_string(), description: \"Create, update, view, or delete r\
      ecurring automations.\".to_string(), input_schema: serde_json::json!\
      ({ \"type\": \"object\", \"properties\": { \"mode\": { \"type\": \"s\
      tring\" }, }, \"required\": [\"mode\"], \"additionalProperties\": fa\
      lse, }), output_schema: None, defer_loading: true, }];" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 642; end_line = 645;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mcp_tools = [ tool_info(\"calendar\", \"create_event\", \"Create\
       events\"), tool_info(\"calendar\", \"list_events\", \"List events\"\
      ), ];" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 662; end_line = 666;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let results = [ &handler.search_infos[0].entry, &handler.search_info\
      s[2].entry, &handler.search_infos[1].entry, ];" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 310; end_line = 310;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let tags = [shell_snapshot_mode_tag(&session)];" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let json = r#\"{\"cmd\": \"echo hello\"}\"#;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 71; end_line = 71;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let json = r#\"{\"cmd\": \"echo hello\", \"shell\": \"/bin/bash\"}\"\
      #;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 113; end_line = 116;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path_dirs = [ PathUri::from_host_native_path(&path_dir)?, PathUr\
      i::from_host_native_path(&extra_path_dir)?, ];" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 322; end_line = 322;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let json = r#\"{\"cmd\": \"echo hello\", \"shell\": \"cmd\"}\"#;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 342; end_line = 342;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let json = r#\"{\"cmd\": \"echo hello\", \"login\": true}\"#;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 773; end_line = 776;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let payloads = [ handler.post_tool_use_payload(&invocation_b, &outpu\
      t_b), handler.post_tool_use_payload(&invocation_a, &output_a), ];" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 927; end_line = 927;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rejection = \"approval client unavailable\";" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 945; end_line = 945;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rejection = \"specific approval rejection\";" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 963; end_line = 963;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let denial = \"approval client unavailable\";" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 980; end_line = 980;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let disconnect = \"network disconnected\";" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 981; end_line = 981;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let denial = \"explicit approval denial\";" };
  { source = "core/src/tools/parallel.rs"; line = 1198; end_line = 1198;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_denial = \"rollout budget exhausted\";" };
  { source = "core/src/tools/registry_tests.rs"; line = 240; end_line = 240;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let namespace = \"mcp__codex_apps__gmail\";" };
  { source = "core/src/tools/registry_tests.rs"; line = 241; end_line = 241;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool_name = \"gmail_get_recent_emails\";" };
  { source = "core/src/tools/registry_tests.rs"; line = 637; end_line = 637;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = \"{\\n  \\\"message\\\": \\\"hello\\\"\\n}\";" };
  { source = "core/src/tools/registry_tests.rs"; line = 638; end_line = 638;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let compact_input = r#\"{\"message\":\"hello\"}\"#;" };
  { source = "core/src/tools/registry_tests.rs"; line = 639; end_line = 639;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let repaired_plan = r#\"{\"plan\":[{\"status\":\"pending\",\"step\":\
      \"Inspect\"}]}\"#;" };
  { source = "core/src/tools/registry_tests.rs"; line = 1412; end_line = 1412;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: cancelled-patch.txt\
      \\n@@\\n-before\\n+after\\n*** Add File: unexpected.txt\\n+unexpecte\
      d\\n*** End Patch\";" };
  { source = "core/src/tools/registry_tests.rs"; line = 1501; end_line = 1501;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call_id = \"cancelled-patch\";" };
  { source = "core/src/tools/router.rs"; line = 520; end_line = 520;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "block-head"; terminator = "semicolon";
    text = "let mut direct = 0usize;" };
  { source = "core/src/tools/router.rs"; line = 521; end_line = 521;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut direct_model_only = 0usize;" };
  { source = "core/src/tools/router.rs"; line = 522; end_line = 522;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut deferred = 0usize;" };
  { source = "core/src/tools/router.rs"; line = 523; end_line = 523;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut deferred_model_only = 0usize;" };
  { source = "core/src/tools/router.rs"; line = 524; end_line = 524;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut code_mode_only = 0usize;" };
  { source = "core/src/tools/router.rs"; line = 525; end_line = 525;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut hidden = 0usize;" };
  { source = "core/src/tools/router_tests.rs"; line = 388; end_line = 388;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let name = \"list_mcp_resources\";" };
  { source = "core/src/tools/router_tests.rs"; line = 568; end_line = 568;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let hidden_tool = \"hidden_dynamic_tool\";" };
  { source = "core/src/tools/router_tests.rs"; line = 569; end_line = 569;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let visible_tool = \"visible_dynamic_tool\";" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 557; end_line = 562;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let proxy_blocks = ( format!(\"{captures}\\n__CODEX_SNAPSHOT_PROXY_E\
      NV_SET=\\\"${{{key}+x}}\\\"\"), format!( \"if [ -n \\\"$__CODEX_SNAP\
      SHOT_PROXY_ENV_SET\\\" ] || [ -n \\\"${{{key}+x}}\\\" ]; then\\n{res\
      tores}\\nfi\" ), );" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 833; end_line = 833;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut discovery_called = false;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1114; end_line = 1114;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let changed_startup_script = \"export ENV='$ORIGINAL_STARTUP_FILE'\\\
      nexport SNAPSHOT_STARTUP_FILE='/different-startup.sh'\\n\";" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1179; end_line = 1179;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let injection = \"\\\"; printf CODEX_ENV_INJECTED; __codex_env_file=\
      \\\"\";" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1504; end_line = 1504;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let custom_command = \"ssh -o ProxyCommand='tsh proxy ssh --cluster=\
      dev %r@%h:%p'\";" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 465; end_line = 465;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut snapshot_used = false;" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 491; end_line = 491;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let message = \"Credential masking is unavailable because a protecte\
      d shell snapshot could not be created. This command will run with un\
      masked credentials.\";" };
  { source = "core/src/tools/runtimes/unified_exec/snapshot_metrics.rs"; line = 64; end_line = 68;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let tags = [ (\"version\", \"v1\"), (\"state\", self.state), (\"outc\
      ome\", outcome), ];" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 625; end_line = 625;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let duplicates = [tools[0].clone(), tools[0].clone()];" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2207; end_line = 2212;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_source_order = [ \"exec_command\", \"mcp__registry\", \
      \"registry_extension\", \"registry_dynamic\", ];" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2246; end_line = 2341;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let cases = [ ( \"mcp__registry.lookup\", ToolPlanInputs { tool_runt\
      imes: vec![mcp_runtime( \"registry\", \"mcp__registry\", \"lookup\",\
       ToolExposure::Direct, )], extension_tool_executors: vec![Arc::new(T\
      estNamespaceExtensionTool { namespace: \"mcp__registry\", tool_name:\
       \"lookup\", })], ..ToolPlanInputs::default() }, false, false, ), ( \
      \"functions.update_plan\", ToolPlanInputs { dynamic_tools: vec![dyna\
      mic_tool( None, \"update_plan\", false, )], ..ToolPlanInputs::defaul\
      t() }, false, false, ), ( \"functions.exec\", ToolPlanInputs { dynam\
      ic_tools: vec![dynamic_tool( None, codex_code_mode::PUBLIC_TOOL_NAME\
      , false, )], ..ToolPlanInputs::default() }, true, false, ), ( \"func\
      tions.tool_search\", ToolPlanInputs { tool_runtimes: vec![mcp_runtim\
      e( \"registry\", \"mcp__registry\", \"lookup\", ToolExposure::Deferr\
      ed, )], dynamic_tools: vec![dynamic_tool( None, codex_tools::TOOL_SE\
      ARCH_TOOL_NAME, false, )], ..ToolPlanInputs::default() }, false, tru\
      e, ), ( \"tool_search.tool_search_tool\", ToolPlanInputs { tool_runt\
      imes: vec![mcp_runtime( \"reserved\", \"tool_search\", \"tool_search\
      _tool\", ToolExposure::Deferred, )], ..ToolPlanInputs::default() }, \
      false, true, ), ( \"tool_search.inspect\", ToolPlanInputs { tool_run\
      times: vec![ mcp_runtime(\"reserved\", \"tool_search\", \"inspect\",\
       ToolExposure::Direct), mcp_runtime( \"searchable\", \"mcp__searchab\
      le\", \"lookup\", ToolExposure::Deferred, ), ], ..ToolPlanInputs::de\
      fault() }, false, true, ), ];" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2938; end_line = 2938;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let features = [Feature::CodeMode, Feature::ConfigTools];" };
  { source = "core/src/tools/tool_namespaces_info.rs"; line = 24; end_line = 24;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut native_tool_search_visible = false;" };
  { source = "core/src/tools/user_messaging_tests.rs"; line = 38; end_line = 38;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let name = \"mcp__codex_apps__user_message__send_message\";" };
  { source = "core/src/tools/user_messaging_tests.rs"; line = 40; end_line = 43;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inputs = [ json!({\"text\": rewritten}), json!({\"text\": \"Repl\
      ace the question?\"}), ];" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 463; end_line = 463;
    pattern_kind = "ident"; literal_kind = "byte-string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bytes = b\"\\xff\\xff\\xff\\xff\\xff\\xff\\xf0\\x9f\\x98\\x80\\x\
      ff\\xff\\xff\\xc3\\xa9\";" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 495; end_line = 495;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let command = r#\"read -r code && exit \"$code\"\"#;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1031; end_line = 1031;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = \"while IFS= read -r line; do printf 'received:%s\\\\n\
      ' \\\"$line\\\"; done\";" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1063; end_line = 1063;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let input = \"rejected\\n\";" };
  { source = "core/src/unified_exec/process.rs"; line = 518; end_line = 518;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut final_drain = false;" };
  { source = "core/src/unified_exec/process.rs"; line = 684; end_line = 684;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut stdout_open = true;" };
  { source = "core/src/unified_exec/process.rs"; line = 685; end_line = 685;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut stderr_open = true;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 579; end_line = 579;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut stopped = false;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 595; end_line = 595;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut attribution_interrupted = false;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1840; end_line = 1840;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut found_locked_exited_process = false;" };
]
