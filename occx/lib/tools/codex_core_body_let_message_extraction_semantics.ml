(*
   Completeness deepening round 65 (2026-12-26, tools line): body-level
   message-annotated extraction let bindings
   [let x = f(<args>).expect(msg);] /
   [let x = Path::f(<args>).context(msg)?;] /
   [let x = Path::f(<args>).with_context(|| ..)?;]
   (139 of 482 occurrences; see
   codex_body_let_message_extraction_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core).  This module bodies core 139
   occurrences semantic 1:1 (core/tools 133, core/unified_exec 6), each occurrence a
   record of source, line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple]), receiver_kind ([plain-call] /
   [path-call]), tail_kind ([expect] / [context] /
   [with_context]), context (what immediately precedes the
   binding), terminator ([semicolon]) and binding text verbatim
   with whitespace outside string literals collapsed (comments
   dropped where collapsing would let them swallow code), in
   source order.  ococ overlap: OCaml binds a synchronously
   produced value and raises or returns a result explicitly;
   there is no [.expect(msg)] / anyhow [context] extraction
   convention; registered only, no replacement.
*)


open Codex_body_let_message_extraction_semantics

let bodied_occurrences = 139

let all_occurrences : message_extraction_let list = [
  { source = "core/src/tools/code_mode/mod.rs"; line = 555; end_line = 560;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let payload = build_nested_tool_payload( \
      CodeModeToolKind::Function, &ToolName::plain(\"example\"), \
      Some(json!({ \"value\": 1 })), ) .expect(\"function payload should \
      serialize\");"; };
  { source = "core/src/tools/code_mode/mod.rs"; line = 572; end_line = 577;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let payload = build_nested_tool_payload( \
      CodeModeToolKind::Freeform, &ToolName::plain(\"example\"), \
      Some(json!(\"hello\")), ) .expect(\"freeform payload should \
      preserve string input\");"; };
  { source = "core/src/tools/events.rs"; line = 664; end_line = 664;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"tempdir\");"; };
  { source = "core/src/tools/events.rs"; line = 754; end_line = 754;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"tempdir\");"; };
  { source = "core/src/tools/events.rs"; line = 811; end_line = 811;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"tempdir\");"; };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 659; end_line = 659;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let serialized = \
      serde_json::to_value(&second).expect(\"serializable output\");"; };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 463; end_line = 463;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let before = \
      serde_json::to_value(&overflow).expect(\"serializable output\");"; };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 477; end_line = 477;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let replacement = prepare(&cloned).expect(\"dropped future \
      released its slot\");"; };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 488; end_line = 488;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let after_completion = prepare(&recorder).expect(\"completion \
      released its slot\");"; };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 497; end_line = 497;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let current = prepare(&recorder).expect(\"stale call released \
      its slot\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 238; end_line = 238;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tmp = TempDir::new().expect(\"tmp\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 272; end_line = 272;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tmp = TempDir::new().expect(\"tmp\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 277; end_line = 278;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let file_path = \
      AbsolutePathBuf::try_from(nested.join(\"file.txt\")) \
      .expect(\"nested file path should be absolute\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 285; end_line = 291;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let permissions = write_permissions_for_paths( \
      &[file_path.into()], \
      &PatchSandboxRoute::Platform(WindowsSandboxLevel::Disabled) \
      .prepare_matching(&sandbox_policy, &local_context(&cwd.into())) \
      .expect(\"prepare patch matching\"), ) .expect(\"derive write \
      permissions\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 298; end_line = 298;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tmp = TempDir::new().expect(\"tmp\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 303; end_line = 304;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let file_path = \
      AbsolutePathBuf::try_from(outside.join(\"file.txt\")) \
      .expect(\"outside file path should be absolute\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 312; end_line = 318;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let permissions = write_permissions_for_paths( \
      &[file_path.into()], \
      &PatchSandboxRoute::Platform(WindowsSandboxLevel::Disabled) \
      .prepare_matching(&sandbox_policy, &local_context(&cwd_abs.into())) \
      .expect(\"prepare patch matching\"), ) .expect(\"derive write \
      permissions\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 332; end_line = 332;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tmp = TempDir::new().expect(\"tmp\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 340; end_line = 346;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let permissions = write_permissions_for_paths( \
      &[cwd.clone().into()], \
      &PatchSandboxRoute::Platform(WindowsSandboxLevel::Disabled) \
      .prepare_matching(&sandbox_policy, &local_context(&cwd.into())) \
      .expect(\"prepare patch matching\"), ) .expect(\"derive write \
      permissions\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 353; end_line = 353;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tmp = TempDir::new().expect(\"tmp\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 361; end_line = 367;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let permissions = write_permissions_for_paths( \
      &[file_path.into()], \
      &PatchSandboxRoute::Platform(WindowsSandboxLevel::Disabled) \
      .prepare_matching(&sandbox_policy, &local_context(&cwd.into())) \
      .expect(\"prepare patch matching\"), ) .expect(\"derive write \
      permissions\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 374; end_line = 374;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = \
      PathUri::parse(\"file:///C:/workspace\").expect(\"Windows cwd\");"; };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 381; end_line = 381;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outside = \
      PathUri::parse(\"file:///C:/outside/out.txt\").expect(\"outside\");"; };
  { source = "core/src/tools/handlers/mcp.rs"; line = 855; end_line = 856;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handler = McpHandler::new(tool_info(\"memory\", \
      \"memory\", \"create_entities\")) .expect(\"MCP tool spec should \
      build\");"; };
  { source = "core/src/tools/handlers/mcp.rs"; line = 889; end_line = 890;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handler = McpHandler::new(tool_info(\"foo\", \
      \"mcp__foo\", \"exec_command\")) .expect(\"MCP tool spec should \
      build\");"; };
  { source = "core/src/tools/handlers/mcp.rs"; line = 919; end_line = 920;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handler = McpHandler::new(tool_info(\"foo\", \
      \"mcp__foo\", \"exec_command\")) .expect(\"MCP tool spec should \
      build\");"; };
  { source = "core/src/tools/handlers/mcp.rs"; line = 986; end_line = 987;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handler = McpHandler::new(tool_info(\"filesystem\", \
      \"filesystem\", \"read_file\")) .expect(\"MCP tool spec should \
      build\");"; };
  { source = "core/src/tools/handlers/mcp.rs"; line = 1063; end_line = 1064;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let handler = McpHandler::new(tool_info(\"filesystem\", \
      \"mcp__filesystem\", \"read_file\")) .expect(\"MCP tool spec should \
      build\");"; };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 21; end_line = 21;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let value = serde_json::to_value(&entry).expect(\"serialize \
      resource\");"; };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 38; end_line = 38;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let value = serde_json::to_value(&payload).expect(\"serialize \
      payload\");"; };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 66; end_line = 66;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let value = serde_json::to_value(&payload).expect(\"serialize \
      payload\");"; };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 134; end_line = 134;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let value = serde_json::to_value(&entry).expect(\"serialize \
      template\");"; };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 189; end_line = 189;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = \
      serde_json::to_string(&payload).expect(\"serialize payload\");"; };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 212; end_line = 212;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let serialized = \
      serde_json::to_string(&payload).expect(\"serialize payload\");"; };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 215; end_line = 216;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output = serialize_function_output(payload, \
      truncation_policy) .expect(\"serialize bounded function output\");"; };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 10; end_line = 10;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let handler = McpHandler::new(tool_info()).expect(\"MCP tool \
      spec should build\");"; };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 28; end_line = 28;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handler = McpHandler::new(scoped).expect(\"scoped MCP \
      tool spec should build\");"; };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 45; end_line = 45;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handler = McpHandler::new(tool_info).expect(\"MCP tool \
      spec should build\");"; };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 66; end_line = 66;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handler = McpHandler::new(info).expect(\"MCP tool spec \
      should build\");"; };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 92; end_line = 92;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handler = McpHandler::new(info).expect(\"MCP tool spec \
      should build\");"; };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 114; end_line = 114;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let handler = McpHandler::new_agent_plugin(info).expect(\"MCP \
      tool spec should build\");"; };
  { source = "core/src/tools/handlers/mod.rs"; line = 486; end_line = 486;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = tempdir().expect(\"tempdir\");"; };
  { source = "core/src/tools/handlers/mod.rs"; line = 489; end_line = 503;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let normalized = \
      normalize_and_validate_additional_permissions(   false, \
      AskForApproval::Granular(GranularApprovalConfig { sandbox_approval: \
      true, rules: true, skill_approval: true, request_permissions: \
      false, mcp_elicitations: true, }), \
      SandboxPermissions::WithAdditionalPermissions, \
      Some(network_permissions()),   true, &local_context(&cwd), ) \
      .expect(\"preapproved permissions should be allowed\");"; };
  { source = "core/src/tools/handlers/mod.rs"; line = 510; end_line = 510;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = tempdir().expect(\"tempdir\");"; };
  { source = "core/src/tools/handlers/mod.rs"; line = 531; end_line = 531;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = tempdir().expect(\"tempdir\");"; };
  { source = "core/src/tools/handlers/mod.rs"; line = 548; end_line = 548;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = tempdir().expect(\"tempdir\");"; };
  { source = "core/src/tools/handlers/mod.rs"; line = 565; end_line = 565;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = tempdir().expect(\"tempdir\");"; };
  { source = "core/src/tools/handlers/mod.rs"; line = 594; end_line = 596;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let effective_permissions = \
      merge_permission_profiles(Some(&requested_permissions), \
      Some(&stored_grant)) .expect(\"merged permissions\");"; };
  { source = "core/src/tools/handlers/mod.rs"; line = 610; end_line = 610;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = \
      PathUri::parse(\"file:///C:/workspace\").expect(\"Windows cwd\");"; };
  { source = "core/src/tools/handlers/mod.rs"; line = 611; end_line = 611;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let temporary_directory = \
      PathUri::parse(\"file:///C:/Temp\").expect(\"Windows temp dir\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 344; end_line = 353;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let metrics = MetricsClient::new( MetricsConfig::in_memory( \
      \"test\", \"codex-core\", env!(\"CARGO_PKG_VERSION\"), \
      InMemoryMetricExporter::default(), ) .with_runtime_reader(), ) \
      .expect(\"create in-memory metrics client\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 552; end_line = 552;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let mut catalog = \
      codex_models_manager::bundled_models_response().expect(\"bundled \
      models\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1376; end_line = 1376;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let child_path = \
      AgentPath::try_from(\"/root/worker\").expect(\"agent path\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1450; end_line = 1450;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let child_path = \
      AgentPath::try_from(\"/root/worker\").expect(\"agent path\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1991; end_line = 1991;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let worker_path = \
      AgentPath::try_from(\"/root/worker\").expect(\"worker path\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2056; end_line = 2061;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let first_notification = \
      format_inter_agent_completion_message( AgentPath::root(), \
      worker_path.clone(), &AgentStatus::Completed(Some(\"first \
      done\".to_string())), ) .expect(\"completed status should render\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2062; end_line = 2067;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let second_notification = \
      format_inter_agent_completion_message( AgentPath::root(), \
      worker_path.clone(), &AgentStatus::Completed(Some(\"second \
      done\".to_string())), ) .expect(\"completed status should render\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2559; end_line = 2559;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let parent_path = \
      AgentPath::try_from(\"/root/parent\").expect(\"agent path\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3357; end_line = 3357;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut session = Arc::into_inner(session).expect(\"test \
      session\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4083; end_line = 4083;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempfile::tempdir().expect(\"create codex \
      home\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4091; end_line = 4091;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut session = Arc::into_inner(session).expect(\"unshared \
      test session\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4092; end_line = 4092;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut turn = Arc::into_inner(turn).expect(\"unshared test \
      turn\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4267; end_line = 4267;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let child_path = \
      AgentPath::try_from(\"/root/worker\").expect(\"agent path\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4332; end_line = 4332;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let child_path = \
      AgentPath::try_from(\"/root/worker\").expect(\"agent path\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4421; end_line = 4421;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempfile::tempdir().expect(\"create codex \
      home\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4698; end_line = 4698;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4768; end_line = 4769;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let config = build_agent_spawn_config(&base_instructions, \
      step_context.as_ref()).expect(\"spawn config\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4791; end_line = 4791;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let home = tempfile::tempdir().expect(\"create test home\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4812; end_line = 4812;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let resumed = \
      build_agent_resume_config(&turn).expect(\"resume config\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4814; end_line = 4815;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let spawned = \
      build_agent_spawn_config(&BaseInstructions::default(), \
      &step).expect(\"spawn config\");"; };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4848; end_line = 4848;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let config = build_agent_resume_config(&turn).expect(\"resume \
      config\");"; };
  { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 36; end_line = 36;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = tempdir().expect(\"tempdir\");"; };
  { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 48; end_line = 48;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let effective = merge_permission_profiles(Some(&replay), \
      Some(&granted)).expect(\"permissions\");"; };
  { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = tempdir().expect(\"tempdir\");"; };
  { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 73; end_line = 74;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let effective = merge_permission_profiles(Some(&requested), \
      Some(&granted)).expect(\"permissions\");"; };
  { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 84; end_line = 84;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = tempdir().expect(\"tempdir\");"; };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 91; end_line = 91;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir should succeed\");"; };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 185; end_line = 185;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir should succeed\");"; };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 192; end_line = 193;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let contents = \
      std::fs::read_to_string(codex_home.path().join(CONFIG_TOML_FILE)).ex\
      pect(\"read config\");"; };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 206; end_line = 206;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir should succeed\");"; };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 221; end_line = 222;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let contents = \
      std::fs::read_to_string(codex_home.path().join(CONFIG_TOML_FILE)).ex\
      pect(\"read config\");"; };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 235; end_line = 235;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir should succeed\");"; };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 268; end_line = 269;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let contents = \
      std::fs::read_to_string(codex_home.path().join(CONFIG_TOML_FILE)).ex\
      pect(\"read config\");"; };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 415; end_line = 415;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cwd = \
      PathUri::parse(\"file:///C:/workspace\").expect(\"valid Windows \
      cwd\");"; };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 434; end_line = 434;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let turn = Arc::get_mut(&mut turn).expect(\"turn should be \
      uniquely owned\");"; };
  { source = "core/src/tools/handlers/view_image.rs"; line = 386; end_line = 386;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let image_dir = tempfile::tempdir().expect(\"create image \
      temp dir\");"; };
  { source = "core/src/tools/handlers/view_image.rs"; line = 467; end_line = 467;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let image_dir = tempfile::tempdir().expect(\"create image \
      temp dir\");"; };
  { source = "core/src/tools/handlers/view_image.rs"; line = 501; end_line = 501;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let image_dir = tempfile::tempdir().expect(\"create image \
      temp dir\");"; };
  { source = "core/src/tools/parallel.rs"; line = 817; end_line = 826;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut timing = ToolCallTimingGuard::capture( started_at, \
      &\"conversation-id\", \"turn-id\", &call, &ToolCallSource::Direct, \
      Arc::new(ToolCallState::default()), \
      codex_extension_api::empty_extension_registry(), ) \
      .expect(\"model-visible timing must not depend on INFO logging\");"; };
  { source = "core/src/tools/parallel.rs"; line = 986; end_line = 987;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let dispatch_duration_ms = \
      duration_field(\"dispatch_duration_ms\") .expect(\"timing event \
      should include dispatch_duration_ms\");"; };
  { source = "core/src/tools/parallel.rs"; line = 988; end_line = 989;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let total_duration_ms = duration_field(\"total_duration_ms\") \
      .expect(\"timing event should include total_duration_ms\");"; };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 81; end_line = 82;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let path = \
      PathUri::parse(\"file:///C:/workspace/guardian-apply-patch-test.txt\
      \") .expect(\"valid foreign path URI\");"; };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 263; end_line = 264;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let sandbox = \
      ApplyPatchRuntime::file_system_sandbox_context_for_attempt(&req, \
      &attempt) .expect(\"sandbox context\");"; };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 336; end_line = 336;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cwd = \
      PathUri::parse(\"file:///C:/workspace\").expect(\"Windows workspace \
      URI\");"; };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 337; end_line = 337;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let user_home_dir = \
      PathUri::parse(\"file:///C:/Users/remote\").expect(\"Windows home \
      URI\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 195; end_line = 195;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 372; end_line = 372;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 400; end_line = 400;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 425; end_line = 425;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 453; end_line = 453;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 481; end_line = 481;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 511; end_line = 511;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 557; end_line = 557;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 596; end_line = 596;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 642; end_line = 642;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 714; end_line = 714;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 769; end_line = 769;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 813; end_line = 813;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1455; end_line = 1455;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1499; end_line = 1499;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1541; end_line = 1541;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1583; end_line = 1583;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1621; end_line = 1621;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1672; end_line = 1672;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1705; end_line = 1705;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1814; end_line = 1814;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1866; end_line = 1866;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create temp dir\");"; };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 821; end_line = 821;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd_dir = tempdir().expect(\"create process temp dir\");"; };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 822; end_line = 822;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let sandbox_dir = tempdir().expect(\"create sandbox temp \
      dir\");"; };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 823; end_line = 824;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cwd = \
      AbsolutePathBuf::try_from(cwd_dir.path().to_path_buf()).expect(\"abs\
      olute temp dir\");"; };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 825; end_line = 826;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let sandbox_cwd = \
      AbsolutePathBuf::try_from(sandbox_dir.path().to_path_buf()) \
      .expect(\"absolute sandbox temp dir\");"; };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 842; end_line = 843;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = \
      AbsolutePathBuf::try_from(std::env::current_dir().unwrap()) \
      .expect(\"current dir is absolute\");"; };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 86; end_line = 86;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = \
      PathUri::parse(\"file:///C:/workspace\").expect(\"Windows path \
      URI\");"; };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 262; end_line = 262;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::TempDir::new().expect(\"create \
      sandbox workspace\");"; };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 367; end_line = 372;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd_uri = PathUri::parse(if cfg!(windows) { \
      \"file:///workspace\" } else { \"file:///C:/workspace\" }) \
      .expect(\"foreign workspace\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 629; end_line = 629;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let router = build(&session, &tools).expect(\"a fixed catalog \
      can be restricted at each step\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 652; end_line = 663;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let router = super::build_tool_router( &session, \
      step_context.turn.as_ref(), &step_context.settings.model_info, \
      &step_context.environments, &step_context.mcp,   false, \
      &turn.extension_data,   None, \
      session.dynamic_tools().await.as_ref(), ) .expect(\"build internal \
      Guardian tool router\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 706; end_line = 717;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let router = super::build_tool_router( &session, \
      step_context.turn.as_ref(), &step_context.settings.model_info, \
      &step_context.environments, &step_context.mcp,   false, \
      &turn.extension_data,   None, \
      session.dynamic_tools().await.as_ref(), ) .expect(\"build internal \
      Guardian tool router\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 746; end_line = 757;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let router = super::build_tool_router( &session, \
      step_context.turn.as_ref(), &step_context.settings.model_info, \
      &step_context.environments, &step_context.mcp,   false, \
      &turn.extension_data,   None, \
      session.dynamic_tools().await.as_ref(), ) .expect(\"build internal \
      Guardian tool router\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 838; end_line = 849;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let router = super::build_tool_router( &session, \
      step_context.turn.as_ref(), &step_context.settings.model_info, \
      &step_context.environments, &step_context.mcp,   false, \
      &turn.extension_data,   None, \
      session.dynamic_tools().await.as_ref(), ) .expect(\"build internal \
      Guardian tool router\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1141; end_line = 1152;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let router = super::build_tool_router( &session, &step.turn, \
      &step.settings.model_info, &step.environments, &step.mcp,   false, \
      &step.turn.extension_data,   None, &dynamic_tools, ) \
      .expect(\"build tool router\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3901; end_line = 3901;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tool = registered_search_web_run(&step).expect(\"official \
      Search registration\");"; };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3958; end_line = 3958;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let context = Arc::get_mut(&mut turn).expect(\"new test \
      turn\");"; };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 370; end_line = 370;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let step = Arc::get_mut(&mut \
      context.step_context).expect(\"unshared test step\");"; };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 196; end_line = 196;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let policy_cwd = \
      PathUri::parse(\"file:///workspace\").expect(\"policy cwd\");"; };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 197; end_line = 197;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let command_cwd = \
      PathUri::parse(\"file:///workspace/subdir\").expect(\"command \
      cwd\");"; };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 579; end_line = 580;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = \
      crate::network_policy_decision::denied_network_policy_message(&block\
      ed) .expect(\"blocked request must describe the denied host\");"; };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 924; end_line = 924;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cwd = PathUri::parse(\"file:///tmp\").expect(\"test cwd \
      should be valid\");"; };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 926; end_line = 927;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let max_process_id = \
      i32::try_from(MAX_UNIFIED_EXEC_PROCESSES).expect(\"process cap \
      should fit in i32\");"; }
]
