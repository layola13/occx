(* Completeness deepening round 38 (2026-12-25, tools
   line): body-level [return Err(..)] error-constructor
   early returns (619 occurrences over the 18 owning
   crates; see codex_body_error_return_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the core share: 181 occurrences (test-file
   5; core/tools 155, core/unified_exec 26) semantic
   1:1, each occurrence a record of source, line,
   end_line, kind ([Err] throughout), context (what
   immediately precedes the return), terminator ([;]
   or match-arm [,]) and return text verbatim with
   whitespace outside string literals collapsed, in
   source order.  ococ overlap: none (OCaml has no
   Rust [Result::Err] constructor-return surface);
   registered only, no replacement. *)

open Codex_body_error_return_semantics

let bodied_occurrences = 181

let all_occurrences : error_return list = [
  { source = "core/src/tools/approvals.rs"; line = 555; end_line = 555;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ToolError::Rejected(reason.to_string()))" };
  { source = "core/src/tools/approvals.rs"; line = 567; end_line = 567;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ToolError::Rejected(\"Managed command policy \
      requires human approval, but this session requires automatic \
      review.\".to_string()))" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 433; end_line = 433;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(\"code mode nested tool call \
      cancelled\".to_string())" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 467; end_line = 467;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code mode notification cancelled\".to_string())" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 249; end_line = 249;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code mode session is shutting down\".to_string())" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 254; end_line = 254;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code mode session is shutting down\".to_string())" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 259; end_line = 259;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code mode session is shutting down\".to_string())" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 274; end_line = 274;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(\"code mode session is shutting down\".to_string())" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 408; end_line = 408;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(error))" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 340; end_line = 342;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"apply_patch \
      handler received unsupported payload\".to_string(), ))" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 364; end_line = 366;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::Fatal( \"expected apply_patch \
      input\".to_string(), ))" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 411; end_line = 413;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"PreToolUse \
      hook cannot change the tool environment\".to_string(), ))" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 492; end_line = 494;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::Blocked( \"tool call \
      cancelled\".to_string(), ))" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 520; end_line = 522;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(patch_verification_error( \
      codex_apply_patch::ApplyPatchError::ImplicitInvocation, ))" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 525; end_line = 525;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(patch_verification_error(error))" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 538; end_line = 540;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"apply_patch \
      environment does not match the tool environment\".to_string(), ))" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 574; end_line = 574;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::Blocked(reason))" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 592; end_line = 594;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"PreToolUse \
      hook cannot change the tool environment\".to_string(), ))" };
  { source = "core/src/tools/handlers/config.rs"; line = 71; end_line = 71;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(RespondToModel(\"Propose at least one \
      setting.\".into()))" };
  { source = "core/src/tools/handlers/config.rs"; line = 76; end_line = 78;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(RespondToModel( \"Live effort changes are \
      unavailable in this session.\".into(), ))" };
  { source = "core/src/tools/handlers/config.rs"; line = 92; end_line = 94;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(RespondToModel( \"Live subagent limit changes are \
      unavailable in this session.\".into(), ))" };
  { source = "core/src/tools/handlers/config.rs"; line = 101; end_line = 103;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(RespondToModel( \"Change the hosted subagent limit \
      separately from reasoning effort.\".into(), ))" };
  { source = "core/src/tools/handlers/config.rs"; line = 105; end_line = 107;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(RespondToModel( \"This host only supports \
      increasing the subagent limit.\".into(), ))" };
  { source = "core/src/tools/handlers/config.rs"; line = 251; end_line = 254;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(RespondToModel( \"Use tools.codex_settings__list \
      or tools.codex_settings__update inside exec.\" .into(), ))" };
  { source = "core/src/tools/handlers/config.rs"; line = 257; end_line = 257;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(RespondToModel(\"Expected function \
      arguments.\".into()))" };
  { source = "core/src/tools/handlers/config.rs"; line = 302; end_line = 302;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(RespondToModel(error))" };
  { source = "core/src/tools/handlers/config.rs"; line = 387; end_line = 389;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(RespondToModel( \"The confirmed fields do not \
      match the proposal.\".into(), ))" };
  { source = "core/src/tools/handlers/current_time.rs"; line = 93; end_line = 95;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"{TOOL_NAME} handler received unsupported payload\" )))" };
  { source = "core/src/tools/handlers/dynamic.rs"; line = 142; end_line = 144;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"dynamic tool \
      handler received unsupported payload\".to_string(), ))" };
  { source = "core/src/tools/handlers/environment_info.rs"; line = 42; end_line = 44;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::Fatal( \"environment_info \
      requires function arguments\".to_string(), ))" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 147; end_line = 149;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(codex_tools::FunctionCallError::RespondToModel( \
      \"hook input rewrite cannot add environment selectors\".into(), ))" };
  { source = "core/src/tools/handlers/get_additional_context.rs"; line = 98; end_line = 98;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(\"Expected a \
      key.\".into()))" };
  { source = "core/src/tools/handlers/get_context_remaining.rs"; line = 88; end_line = 90;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \
      \"get_context_remaining handler received unsupported \
      payload\".to_string(), ))" };
  { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; line = 84; end_line = 86;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::Fatal(format!( \
      \"{LIST_AVAILABLE_PLUGINS_TO_INSTALL_TOOL_NAME} handler received \
      unsupported payload\" )))" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 296; end_line = 298;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"mcp handler \
      received unsupported payload\".to_string(), ))" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 313; end_line = 315;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"Encrypted MCP \
      call or schema changed before approval\".to_owned(), ))" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 388; end_line = 388;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(error)" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 691; end_line = 694;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \"tool \
      {} does not support hook input rewriting for payload {payload:?}\", \
      self.tool_name() )))" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 100; end_line = 102;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"environment_id is required for MCP server '{server}' when \
      multiple environments are selected\" )))" };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 142; end_line = 144;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::Fatal( \"expected function \
      arguments for MCP resource operation\".to_string(), ))" };
  { source = "core/src/tools/handlers/mcp_resource/read_mcp_resource.rs"; line = 108; end_line = 110;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \
      \"origin_call_id requires codex_apps\".to_string(), ))" };
  { source = "core/src/tools/handlers/mod.rs"; line = 123; end_line = 125;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \
      \"`justification` requires an explicit `sandbox_permissions`; use \
      `sandbox_permissions: \\\"require_escalated\\\"` for unsandboxed \
      execution, or omit `justification`.\".to_string(), ))" };
  { source = "core/src/tools/handlers/mod.rs"; line = 149; end_line = 151;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"{tool_name} arguments must be an object\" )))" };
  { source = "core/src/tools/handlers/mod.rs"; line = 198; end_line = 200;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::Fatal( \"expected function \
      arguments for environment selection\".to_string(), ))" };
  { source = "core/src/tools/handlers/mod.rs"; line = 249; end_line = 252;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"additional permissions are disabled; enable \
      `features.exec_permission_approvals` before using \
      `with_additional_permissions`\" .to_string(), )" };
  { source = "core/src/tools/handlers/mod.rs"; line = 257; end_line = 259;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"approval policy is {approval_policy:?}; \
      reject command — you cannot request additional permissions unless \
      the approval policy is OnRequest\" ))" };
  { source = "core/src/tools/handlers/mod.rs"; line = 262; end_line = 265;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"missing `additional_permissions`; provide at \
      least one of `network` or `file_system` when using \
      `with_additional_permissions`\" .to_string(), )" };
  { source = "core/src/tools/handlers/mod.rs"; line = 270; end_line = 273;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"`additional_permissions` must include at least \
      one requested permission in `network` or `file_system`\" \
      .to_string(), )" };
  { source = "core/src/tools/handlers/multi_agents.rs"; line = 47; end_line = 47;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"Local attachments require exactly one selected \
      environment.\".to_string())" };
  { source = "core/src/tools/handlers/multi_agents.rs"; line = 64; end_line = 66;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"agent ids \
      must be non-empty\".to_string(), ))" };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 66; end_line = 66;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(collab_agent_error(agent_id, error))" };
  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 59; end_line = 61;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"Agent depth \
      limit reached. Solve the task yourself.\".to_string(), ))" };
  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 142; end_line = 142;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(err)" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 81; end_line = 83;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"Agent depth \
      limit reached. Solve the task yourself.\".to_string(), ))" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 103; end_line = 105;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"timeout_ms \
      must be greater than zero\".to_owned(), ))" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 173; end_line = 173;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(collab_agent_error(*id, err))" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 194; end_line = 194;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(err)" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 203; end_line = 203;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(err)" };
  { source = "core/src/tools/handlers/multi_agents_common.rs"; line = 213; end_line = 215;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"Empty message \
      can't be sent to an agent\".to_string(), ))" };
  { source = "core/src/tools/handlers/multi_agents_common.rs"; line = 224; end_line = 226;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"Items can't \
      be empty\".to_string(), ))" };
  { source = "core/src/tools/handlers/multi_agents_v2/message_tool.rs"; line = 32; end_line = 34;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"Empty message \
      can't be sent to an agent\".to_string(), ))" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 118; end_line = 120;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \
      \"environment_ids is disabled\".to_string(), ))" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 234; end_line = 236;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"fork_context \
      is not supported in MultiAgentV2; use fork_turns \
      instead\".to_string(), ))" };
  { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; line = 58; end_line = 60;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"timeout_ms must be at most {max_timeout_ms}\" )))" };
  { source = "core/src/tools/handlers/new_context_window.rs"; line = 40; end_line = 42;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"new_context \
      handler received unsupported payload\".to_string(), ))" };
  { source = "core/src/tools/handlers/new_context_window.rs"; line = 46; end_line = 48;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"Context \
      resets are disabled for this thread.\".to_string(), ))" };
  { source = "core/src/tools/handlers/plan.rs"; line = 80; end_line = 82;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"update_plan \
      handler received unsupported payload\".to_string(), ))" };
  { source = "core/src/tools/handlers/plan.rs"; line = 87; end_line = 89;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"update_plan \
      is a TODO/checklist tool and is not allowed in Plan \
      mode\".to_string(), ))" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 64; end_line = 66;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \
      \"request_permissions requires at least one \
      permission\".to_string(), ))" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 124; end_line = 126;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \
      \"request_permissions handler received unsupported \
      payload\".to_string(), ))" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 179; end_line = 181;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"duplicate \
      field `environment_id`\".to_string(), ))" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 257; end_line = 259;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"permission \
      path cannot be represented losslessly\".to_string(), ))" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 107; end_line = 109;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::Fatal(format!( \
      \"{REQUEST_PLUGIN_INSTALL_TOOL_NAME} handler received unsupported \
      payload\" )))" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 114; end_line = 116;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \
      \"request_plugin_install can only be used by the root \
      thread\".to_string(), ))" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 123; end_line = 126;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"plugin \
      install requests currently support only \
      action_type=\\\"install\\\"\" .to_string(), ))" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 137; end_line = 139;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \
      \"suggest_reason must not be empty\".to_string(), ))" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 145; end_line = 147;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"plugin \
      install requests are not available in codex-tui yet\".to_string(), \
      ))" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 206; end_line = 206;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(recommended_plugins_no_longer_available())" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 213; end_line = 213;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(recommended_plugin_metadata_retryable())" };
  { source = "core/src/tools/handlers/request_user_input.rs"; line = 57; end_line = 59;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"{REQUEST_USER_INPUT_TOOL_NAME} handler received unsupported \
      payload\" )))" };
  { source = "core/src/tools/handlers/request_user_input.rs"; line = 64; end_line = 66;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \
      \"request_user_input can only be used by the root \
      thread\".to_string(), ))" };
  { source = "core/src/tools/handlers/request_user_input.rs"; line = 71; end_line = 71;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(message))" };
  { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 101; end_line = 103;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"{TOOL_NAME} handler received unsupported payload\" )))" };
  { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 107; end_line = 109;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"questions \
      must not be empty\".to_string(), ))" };
  { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 114; end_line = 116;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"question \
      titles must not be empty\".to_string(), ))" };
  { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 121; end_line = 123;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"options must \
      contain at least one non-empty answer\".to_string(), ))" };
  { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 149; end_line = 149;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"request_user_input requires non-empty options \
      for every question\".to_string())" };
  { source = "core/src/tools/handlers/send_message_to_user_async.rs"; line = 40; end_line = 42;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"{TOOL_NAME} handler received unsupported payload\" )))" };
  { source = "core/src/tools/handlers/send_message_to_user_async.rs"; line = 47; end_line = 49;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"message must \
      not be empty\".to_string(), ))" };
  { source = "core/src/tools/handlers/sleep.rs"; line = 90; end_line = 92;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"{TOOL_NAME} handler received unsupported payload\" )))" };
  { source = "core/src/tools/handlers/sleep.rs"; line = 96; end_line = 98;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"duration_ms must be between 1 and {MAX_SLEEP_DURATION_MS}\" )))" };
  { source = "core/src/tools/handlers/test_sync.rs"; line = 96; end_line = 98;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \
      \"test_sync_tool handler received unsupported \
      payload\".to_string(), ))" };
  { source = "core/src/tools/handlers/test_sync.rs"; line = 145; end_line = 147;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"barrier \
      participants must be greater than zero\".to_string(), ))" };
  { source = "core/src/tools/handlers/test_sync.rs"; line = 151; end_line = 153;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"barrier \
      timeout must be greater than zero\".to_string(), ))" };
  { source = "core/src/tools/handlers/test_sync.rs"; line = 164; end_line = 166;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"barrier {barrier_id} already registered with {existing} \
      participants\" )))" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 242; end_line = 244;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::Fatal(format!( \
      \"{TOOL_SEARCH_TOOL_NAME} handler received unsupported payload\" )))" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 250; end_line = 252;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"query must \
      not be empty\".to_string(), ))" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 257; end_line = 259;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"limit must be \
      greater than zero\".to_string(), ))" };
  { source = "core/src/tools/handlers/unified_exec.rs"; line = 41; end_line = 43;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::Fatal( \"expected function \
      arguments for terminal session\".to_string(), ))" };
  { source = "core/src/tools/handlers/unified_exec.rs"; line = 165; end_line = 167;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"login shell is disabled by config; omit `login` \
      or set it to false.\".to_string(), )" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 201; end_line = 203;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"exec_command \
      handler received unsupported payload\".to_string(), ))" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 452; end_line = 454;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"hook input \
      rewrite received unsupported exec_command payload\".to_string(), ))" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 196; end_line = 196;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(FunctionCallError::RespondToModel(err.to_string()))" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 198; end_line = 201;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \"path \
      URI `{cwd}` does not use the host's native {} path convention\", \
      PathConvention::native() )))" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 216; end_line = 218;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"TTY execution \
      is disabled by config; omit `tty` or set it to \
      false.\".to_string(), ))" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 259; end_line = 262;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"environment `{}` does not report a shell\", \
      turn_environment.selection.environment_id )))" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 265; end_line = 269;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"environment `{}` only supports `{}`\", \
      turn_environment.selection.environment_id, remote_shell.name() )))" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 309; end_line = 311;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"approval policy is {approval_policy:?}; reject command — you \
      cannot ask for escalated permissions if the approval policy is \
      {approval_policy:?}\" )))" };
  { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; line = 39; end_line = 41;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"write_stdin \
      handler received unsupported payload\".to_string(), ))" };
  { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; line = 84; end_line = 86;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::Fatal( \"write_stdin requires a \
      terminal session\".to_string(), ))" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 109; end_line = 111;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \
      VIEW_IMAGE_UNSUPPORTED_MESSAGE.to_string(), ))" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 127; end_line = 129;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"view_image \
      handler received unsupported payload\".to_string(), ))" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 140; end_line = 142;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"view_image.detail only supports `high` or `original`; omit \
      `detail` for default high resized behavior, got `{detail}`\" )))" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 167; end_line = 169;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \"image \
      path `{model_visible_path}` is not a file\" )))" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 179; end_line = 179;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(invalid_image())" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 193; end_line = 193;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(invalid_image())" };
  { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 128; end_line = 130;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::Fatal(format!( \
      \"{WAIT_FOR_ENVIRONMENT_TOOL_NAME} handler received unsupported \
      payload\" )))" };
  { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 136; end_line = 138;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"environment `{environment_id}` is neither ready nor starting\" )))" };
  { source = "core/src/tools/native_tool_review.rs"; line = 21; end_line = 23;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"Native review \
      requires a function call\".to_owned(), ))" };
  { source = "core/src/tools/network_approval.rs"; line = 1412; end_line = 1414;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ToolError::Rejected( \"network policy requires an \
      executor-hosted proxy\".to_string(), ))" };
  { source = "core/src/tools/network_approval.rs"; line = 1417; end_line = 1420;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ToolError::Rejected( \"selected exec-server does \
      not support executor-local network proxy launches\" .to_string(), ))" };
  { source = "core/src/tools/orchestrator.rs"; line = 197; end_line = 197;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ToolError::Rejected(reason.clone()))" };
  { source = "core/src/tools/orchestrator.rs"; line = 382; end_line = 382;
    kind = "Err"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Err(err)" };
  { source = "core/src/tools/orchestrator.rs"; line = 399; end_line = 399;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(ToolError::Codex(err))" };
  { source = "core/src/tools/orchestrator.rs"; line = 423; end_line = 423;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(ToolError::Codex(err))" };
  { source = "core/src/tools/orchestrator.rs"; line = 434; end_line = 434;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(ToolError::Codex(err))" };
  { source = "core/src/tools/parallel.rs"; line = 174; end_line = 174;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(CodexErr::Fatal(message))" };
  { source = "core/src/tools/parallel.rs"; line = 334; end_line = 334;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return \
      Err(ToolDispatchError::Aborted(ToolAbort::BeforeDispatch))" };
  { source = "core/src/tools/parallel.rs"; line = 372; end_line = 372;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return \
      Err(ToolDispatchError::Aborted(ToolAbort::BeforeDispatch))" };
  { source = "core/src/tools/registry.rs"; line = 215; end_line = 217;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"hook input \
      rewrite received unsupported function tool payload\".to_string(), ))" };
  { source = "core/src/tools/registry.rs"; line = 301; end_line = 303;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"PreToolUse hook cannot change the tool environment ({field})\" )))" };
  { source = "core/src/tools/registry.rs"; line = 884; end_line = 884;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(err)" };
  { source = "core/src/tools/registry.rs"; line = 914; end_line = 914;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(err)" };
  { source = "core/src/tools/registry.rs"; line = 953; end_line = 953;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(fail_before_execution(dispatch_trace, &invocation, \
      err).await)" };
  { source = "core/src/tools/registry.rs"; line = 976; end_line = 976;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(err)" };
  { source = "core/src/tools/registry.rs"; line = 979; end_line = 979;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(fail_before_execution(dispatch_trace, &invocation, \
      err).await)" };
  { source = "core/src/tools/registry.rs"; line = 981; end_line = 981;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(err)" };
  { source = "core/src/tools/registry.rs"; line = 1022; end_line = 1022;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(fail_before_execution(dispatch_trace, &invocation, \
      err).await)" };
  { source = "core/src/tools/registry.rs"; line = 1042; end_line = 1042;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(fail_before_execution(dispatch_trace, &invocation, \
      err).await)" };
  { source = "core/src/tools/registry.rs"; line = 1177; end_line = 1177;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(err)" };
  { source = "core/src/tools/router.rs"; line = 469; end_line = 471;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel(format!( \
      \"{tool_name} requires code mode\" )))" };
  { source = "core/src/tools/runtimes/apply_patch.rs"; line = 246; end_line = 249;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return \
      Err(ToolError::Codex(CodexErr::Sandbox(SandboxErr::Denied { output: \
      Box::new(output), network_policy_decision: None, })))" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 605; end_line = 607;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ToolError::Rejected( \"missing command line for \
      PTY\".to_string(), ))" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 642; end_line = 642;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ToolError::Codex(CodexErr::TurnAborted))" };
  { source = "core/src/tools/runtimes/unified_exec/launch.rs"; line = 56; end_line = 56;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(ToolError::Codex(CodexErr::TurnAborted))" };
  { source = "core/src/tools/runtimes/unified_exec/launch.rs"; line = 100; end_line = 103;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return \
      Err(ToolError::Codex(CodexErr::Sandbox(SandboxErr::Denied { output: \
      Box::new(output), network_policy_decision: None, })))" };
  { source = "core/src/tools/runtimes/unified_exec/launch.rs"; line = 108; end_line = 108;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ToolError::Rejected(message))" };
  { source = "core/src/tools/runtimes/unified_exec/launch.rs"; line = 138; end_line = 138;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ToolError::Rejected(message))" };
  { source = "core/src/tools/sandboxing.rs"; line = 253; end_line = 256;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ToolError::Rejected( \"command escalation with \
      denied reads requires an available filesystem sandbox\" \
      .to_string(), ))" };
  { source = "core/src/tools/sandboxing.rs"; line = 312; end_line = 315;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ToolError::Rejected( \"this exec-server cannot \
      safely escalate with denied reads; upgrade the exec-server and \
      retry\" .to_string(), ))" };
  { source = "core/src/tools/spec_plan.rs"; line = 203; end_line = 206;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(CodexErrorDetails::InvalidRequest( \"dynamic-only \
      tool selection must be established at startup\".into(), ) .into())" };
  { source = "core/src/tools/spec_plan.rs"; line = 713; end_line = 713;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(CodexErrorDetails::ToolCollision(name).into())" };
  { source = "core/src/tools/spec_plan.rs"; line = 736; end_line = 738;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \
      CodexErrorDetails::ToolCollision(namespace_name.to_string()).into() \
      )" };
  { source = "core/src/tools/spec_plan.rs"; line = 758; end_line = 758;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return \
      Err(CodexErrorDetails::ToolCollision(entry.key().clone()).into())" };
  { source = "core/src/tools/spec_plan.rs"; line = 811; end_line = 814;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(CodexErrorDetails::InvalidRequest(format!( \"V3 \
      worker needs `{name}`. Check the multi-agent configuration, model \
      and tool policy.\" )) .into())" };
  { source = "core/src/unified_exec/process.rs"; line = 430; end_line = 430;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::sandbox_denied(message, \
      exec_output))" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 504; end_line = 504;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::Cancelled)" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 516; end_line = 516;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::Cancelled)" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 730; end_line = 730;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::Cancelled)" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 738; end_line = 738;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::Cancelled)" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 779; end_line = 779;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::Cancelled)" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 814; end_line = 814;
    kind = "Err"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Err(fail_process_with_message(process.as_ref(), \
      message))" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 835; end_line = 835;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(fail_process_with_message(process.as_ref(), \
      message))" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 837; end_line = 837;
    kind = "Err"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::process_failed(message))" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 857; end_line = 857;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(fail_process_with_message(entry.process.as_ref(), \
      message))" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 889; end_line = 889;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::UnknownProcessId { process_id })" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 913; end_line = 913;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(fail_process_with_message(process.as_ref(), \
      message))" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 941; end_line = 941;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::Cancelled)" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1070; end_line = 1070;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(unreviewable_input_error())" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1122; end_line = 1122;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::Cancelled)" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1132; end_line = 1132;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::StdinClosed)" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1141; end_line = 1141;
    kind = "Err"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Err(err)" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1173; end_line = 1173;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(fail_process_with_message(process.as_ref(), \
      message))" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1179; end_line = 1179;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(fail_process_with_message(process.as_ref(), \
      message))" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1181; end_line = 1181;
    kind = "Err"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::process_failed(message))" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1199; end_line = 1199;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(fail_process_with_message(entry.process.as_ref(), \
      message))" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1208; end_line = 1208;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::UnknownProcessId { process_id })" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1308; end_line = 1308;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(UnifiedExecError::UnknownProcessId { process_id })" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 60; end_line = 60;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExecServerError::Protocol(message.clone()))" };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 133; end_line = 135;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"this terminal cannot enforce the current \
      denied-read restrictions; start a new terminal\", )" };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 234; end_line = 236;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(approval_error( \"terminal input contains a NUL \
      byte and cannot be reviewed safely\", ))" };
]
