(* Completeness deepening round 36 (2026-12-25, tools
   line): body-level [return Ok(..)] / [return
   Some(..)] success-constructor early returns (463
   occurrences over the 18 owning crates; see
   codex_body_success_return_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   core share: 56 occurrences (test-file 2;
   core/tools 48, core/unified_exec 8) semantic 1:1,
   each occurrence a record of source, line, end_line,
   kind ([Ok]/[Some]), context (what immediately
   precedes the return), terminator ([;] or match-arm
   [,]) and return text verbatim with whitespace
   outside string literals collapsed, in source
   order.  ococ overlap: none (OCaml has no Rust
   [Result]/[Option] constructor-return surface);
   registered only, no replacement. *)

open Codex_body_success_return_semantics

let bodied_occurrences = 56

let all_occurrences : success_return list = [
  { source = "core/src/tools/approvals.rs"; line = 77; end_line = 80;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(format!( \"{SANDBOX_RETRY_APPROVAL_PREFIX}{}\", \
      uuid::Uuid::new_v4() ))" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 569; end_line = 569;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 282; end_line = 282;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 489; end_line = 489;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 529; end_line = 529;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 531; end_line = 531;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(None)" };
  { source = "core/src/tools/handlers/config.rs"; line = 315; end_line = 320;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(boxed_tool_output(JsonToolOutput::new(json!({ \
      \"reasoning_effort\": target.current.effective_reasoning_effort(), \
      \"supported_reasoning_efforts\": model.supported_reasoning_levels, \
      \"max_concurrent_subagents\": target.subagent_limit, \"updatable\": \
      updatable, }))))" };
  { source = "core/src/tools/handlers/config.rs"; line = 373; end_line = 376;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(boxed_tool_output(JsonToolOutput::new(json!({ \"updated\": \
      null, \"reason\": \"No change was approved. Do not ask again unless \
      requested.\", }))))" };
  { source = "core/src/tools/handlers/environment_info.rs"; line = 120; end_line = 120;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(invocation.payload.clone())" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 103; end_line = 103;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ToolEnvironments::All)" };
  { source = "core/src/tools/handlers/get_additional_context.rs"; line = 109; end_line = 112;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(boxed_tool_output(FunctionToolOutput::from_text( \
      String::new(), Some(true), )))" };
  { source = "core/src/tools/handlers/get_additional_context.rs"; line = 115; end_line = 115;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(boxed_tool_output(ContextValue(value)))" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 386; end_line = 386;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(boxed_tool_output(AbortedToolOutput { message }))" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 124; end_line = 127;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ToolEnvironments::Mcp { server: None, owner: None, })" };
  { source = "core/src/tools/handlers/mod.rs"; line = 275; end_line = 275;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok(Some(normalized))" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 319; end_line = 319;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(Some((thread_id, status)))" };
  { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; line = 99; end_line = 99;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(accepted(Some(&AgentStatus::Running)))" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 247; end_line = 247;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 251; end_line = 251;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(Some(SpawnAgentForkMode::FullHistory))" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 195; end_line = 195;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 245; end_line = 245;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 515; end_line = 515;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(Vec::new())" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 521; end_line = 521;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(accessible_connectors)" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 278; end_line = 280;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(boxed_tool_output(JsonToolOutput::new(serde_json::json!({ \
      \"tools\": tools, }))))" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 371; end_line = 371;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(tools)" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 248; end_line = 248;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(aborted())" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 253; end_line = 271;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(boxed_tool_output(InterceptedApplyPatchOutput { \
      hook_use_id: output.hook_use_id, output: ExecCommandToolOutput { \
      event_call_id: String::new(), chunk_id: String::new(), wall_time: \
      std::time::Duration::ZERO, raw_output: CapturedStream { text: \
      output.content, omitted_bytes: 0, }, truncation_policy: \
      step_context.settings.model_info.truncation_policy.into(), \
      max_output_tokens, process_id: None, exit_code: None, \
      original_token_count: None, hook_command: Some(output.patch), \
      tool_cwd: Some(output.cwd), }, }))" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 286; end_line = 286;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(aborted())" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 433; end_line = 433;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; line = 120; end_line = 120;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(boxed_tool_output(response))" };
  { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; line = 123; end_line = 123;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(boxed_tool_output(AbortedToolOutput::user(secs)))" };
  { source = "core/src/tools/network_approval.rs"; line = 619; end_line = 623;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Some(NetworkRequestAttribution { owner_call, environment_id: \
      Some(environment_id), reviewed_action_root_turn_id: None, })" };
  { source = "core/src/tools/network_approval.rs"; line = 677; end_line = 677;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(NetworkDecision::deny(REASON_NOT_ALLOWED))" };
  { source = "core/src/tools/network_approval.rs"; line = 680; end_line = 680;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(NetworkDecision::deny(REASON_NOT_ALLOWED))" };
  { source = "core/src/tools/network_approval.rs"; line = 1219; end_line = 1219;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(None)" };
  { source = "core/src/tools/network_approval.rs"; line = 1222; end_line = 1222;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "core/src/tools/network_approval.rs"; line = 1247; end_line = 1247;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "core/src/tools/network_approval.rs"; line = 1356; end_line = 1356;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "core/src/tools/network_approval.rs"; line = 1429; end_line = 1429;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "core/src/tools/registry.rs"; line = 1062; end_line = 1062;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(result)" };
  { source = "core/src/tools/registry.rs"; line = 1271; end_line = 1271;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "core/src/tools/registry.rs"; line = 1302; end_line = 1302;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "core/src/tools/registry.rs"; line = 1317; end_line = 1317;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "core/src/tools/registry_tests.rs"; line = 1360; end_line = 1368;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(codex_hooks::HookMcpOutput { result: \
      codex_protocol::mcp::CallToolResult { content: Vec::new(), \
      structured_content: None, meta: None, is_error: None, }, \
      source_tool_namespace: None, })" };
  { source = "core/src/tools/runtimes/unified_exec/launch.rs"; line = 54; end_line = 54;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(process)" };
  { source = "core/src/tools/sandboxing.rs"; line = 300; end_line = 300;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "core/src/tools/spec_plan.rs"; line = 153; end_line = 153;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(ENVIRONMENT_ID_DESCRIPTION)" };
  { source = "core/src/tools/user_messaging.rs"; line = 45; end_line = 45;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 177; end_line = 177;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok::<_, async_channel::RecvError>(item)" };
  { source = "core/src/unified_exec/process.rs"; line = 218; end_line = 218;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(124)" };
  { source = "core/src/unified_exec/process.rs"; line = 403; end_line = 403;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "core/src/unified_exec/process.rs"; line = 409; end_line = 409;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1497; end_line = 1500;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(UnifiedExecProcess::from_exec_server_started( started, \
      output_drain_policy, ))" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1895; end_line = 1895;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(*process_id)" };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 204; end_line = 204;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 230; end_line = 230;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
]
