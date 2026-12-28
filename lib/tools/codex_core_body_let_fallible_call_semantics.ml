(*
   Completeness deepening round 67 (2026-12-26, tools line): body-level
   fallible non-method call let bindings
   [let x = f(<args>)?;] / [let x = Path::f(<args>)?;] /
   [let x = <chain>.collect::<Result<..>>()?;] /
   [let x = value?;]
   (72 of 469 occurrences; see
   codex_body_let_fallible_call_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core).  This module bodies core 72 (core/tools 71, core/unified_exec 1)
   occurrences semantic 1:1 (core/tools 71, core/unified_exec 1), each occurrence a
   record of source, line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple] / [struct]), call_kind ([plain-call] /
   [path-call] / [turbofish-call] / [macro-call] / [place] /
   [block]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments
   dropped where collapsing would let them swallow code), in
   source order.  ococ overlap: OCaml [let x = f ()] binds a
   synchronously produced value and raises or returns a result
   explicitly; there is no [?] propagation operator that exits
   the enclosing function before the name binds; registered
   only, no replacement.
*)


open Codex_body_let_fallible_call_semantics

let bodied_occurrences = 72

let all_occurrences : fallible_call_let list = [
  { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 88; end_line = 88;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host = \
      codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\")?;"; };
  { source = "core/src/tools/code_mode/mod.rs"; line = 476; end_line = 476;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let arguments = serialize_function_tool_arguments(tool_name, \
      input)?;"; };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 274; end_line = 274;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let overflow = serde_json::to_value(&history[capacity])?;"; };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 344; end_line = 344;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn_environment = selected_executor(&environments, \
      &step_context.environments)?;"; };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 404; end_line = 404;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let patch = updated_hook_command(&updated_input)?;"; };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 582; end_line = 582;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let updated_patch = updated_hook_command(&input)?;"; };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 679; end_line = 684;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec_approval_requirement = \
      apply_patch::patch_approval_requirement( step_context, \
      &turn_environment, &matching, &action, )?;"; };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 685; end_line = 685;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let changes = convert_apply_patch_to_protocol(&action)?;"; };
  { source = "core/src/tools/handlers/environment_info.rs"; line = 46; end_line = 46;
    pattern_kind = "struct"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EnvironmentInfoArgs { environment_id } = \
      parse_arguments(arguments)?;"; };
  { source = "core/src/tools/handlers/environment_info.rs"; line = 89; end_line = 89;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (id, selection) = selected_environment(&invocation)?;"; };
  { source = "core/src/tools/handlers/environment_info.rs"; line = 105; end_line = 105;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, selection) = selected_environment(invocation)?;"; };
  { source = "core/src/tools/handlers/environment_info.rs"; line = 118; end_line = 118;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (id, _) = selected_environment(invocation)?;"; };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 141; end_line = 142;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = \
      crate::tools::registry::with_updated_function_input(invocation, \
      updated_input)?;"; };
  { source = "core/src/tools/handlers/get_additional_context.rs"; line = 100; end_line = 100;
    pattern_kind = "struct"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let Read { key } = parse_arguments(&arguments)?;"; };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let arguments = resource_arguments(&invocation.payload)?;"; };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 114; end_line = 114;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let args = ListResourceArgs::parse(arguments)?;"; };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 118; end_line = 118;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let args = ReadResourceArgs::parse(arguments)?;"; };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 130; end_line = 130;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_key = resolve_resource_server(step, &server, \
      environment_id.as_deref())?;"; };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 177; end_line = 178;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server_key = resolve_resource_server(step, server, \
      self.environment_id.as_deref())?;"; };
  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 211; end_line = 216;
    pattern_kind = "struct"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let Self { server, uri, origin_call_id, environment_id, } = \
      parse_args(arguments)?;"; };
  { source = "core/src/tools/handlers/mcp_resource/list_mcp_resource_templates.rs"; line = 76; end_line = 76;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = resource_arguments(&payload)?;"; };
  { source = "core/src/tools/handlers/mcp_resource/list_mcp_resource_templates.rs"; line = 77; end_line = 77;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let args = ListResourceArgs::parse(arguments.clone())?;"; };
  { source = "core/src/tools/handlers/mcp_resource/list_mcp_resources.rs"; line = 72; end_line = 72;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = resource_arguments(&payload)?;"; };
  { source = "core/src/tools/handlers/mcp_resource/list_mcp_resources.rs"; line = 73; end_line = 73;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let args = ListResourceArgs::parse(arguments.clone())?;"; };
  { source = "core/src/tools/handlers/mcp_resource/read_mcp_resource.rs"; line = 80; end_line = 80;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = resource_arguments(&payload)?;"; };
  { source = "core/src/tools/handlers/mcp_resource/read_mcp_resource.rs"; line = 81; end_line = 86;
    pattern_kind = "struct"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ReadResourceArgs { server, uri, origin_call_id, \
      environment_id, } = ReadResourceArgs::parse(arguments.clone())?;"; };
  { source = "core/src/tools/handlers/mcp_resource/read_mcp_resource.rs"; line = 101; end_line = 101;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let server_key = server_key?;"; };
  { source = "core/src/tools/handlers/mod.rs"; line = 267; end_line = 268;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let normalized = \
      normalize_additional_permissions_with_context(additional_permissions, \
      context)?;"; };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 44; end_line = 44;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = function_arguments(payload)?;"; };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 46; end_line = 46;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = parse_agent_id_target(&args.target)?;"; };
  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 44; end_line = 44;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = function_arguments(payload)?;"; };
  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 93; end_line = 99;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = thread_spawn_source( session.thread_id(), \
      &turn.session_source, child_depth, None, None, )?;"; };
  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 48; end_line = 48;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = function_arguments(payload)?;"; };
  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let receiver_thread_id = parse_agent_id_target(&args.target)?;"; };
  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 51; end_line = 51;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let input_items = parse_collab_input(args.message, args.items)?;"; };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 68; end_line = 68;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = function_arguments(payload)?;"; };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 75; end_line = 75;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let input_items = parse_collab_input(args.message, args.items)?;"; };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 223; end_line = 223;
    pattern_kind = "tuple"; call_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (spawned_agent, _) = result?;"; };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 63; end_line = 63;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = function_arguments(payload)?;"; };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 65; end_line = 65;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let receiver_thread_ids = parse_agent_id_targets(args.targets)?;"; };
  { source = "core/src/tools/handlers/multi_agents_v2/followup_task.rs"; line = 36; end_line = 36;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let arguments = function_arguments(invocation.payload.clone())?;"; };
  { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; line = 64; end_line = 64;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = function_arguments(payload)?;"; };
  { source = "core/src/tools/handlers/multi_agents_v2/list_agents.rs"; line = 43; end_line = 43;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = function_arguments(payload)?;"; };
  { source = "core/src/tools/handlers/multi_agents_v2/message_tool.rs"; line = 47; end_line = 47;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let message = message_content(message)?;"; };
  { source = "core/src/tools/handlers/multi_agents_v2/send_message.rs"; line = 36; end_line = 36;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let arguments = function_arguments(invocation.payload.clone())?;"; };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 110; end_line = 110;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = function_arguments(payload)?;"; };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 123; end_line = 123;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let message = message_content(args.message)?;"; };
  { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arguments = function_arguments(payload)?;"; };
  { source = "core/src/tools/handlers/plan.rs"; line = 92; end_line = 92;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let args = parse_update_plan_arguments(&arguments)?;"; };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 130; end_line = 130;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn_environment = selected_executor(&environments, \
      &step_context.environments)?;"; };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 131; end_line = 131;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = PreparedPermissionRequest::parse(&arguments, \
      turn_environment)?;"; };
  { source = "core/src/tools/handlers/send_message_to_user_async.rs"; line = 104; end_line = 104;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let message = Self::parse_message(&payload)?;"; };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 214; end_line = 214;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn_environment = selected_executor(&environments, \
      &step_context.environments)?;"; };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 215; end_line = 216;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed = ParsedExecCommand::parse(&arguments, &session, \
      &step_context, turn_environment)?;"; };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 436; end_line = 439;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment = selected_executor( &invocation.environments, \
      &invocation.step_context.environments, )?;"; };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 220; end_line = 221;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let sandbox_permissions = \
      resolve_sandbox_permissions(args.sandbox_permissions, \
      args.justification.as_deref())?;"; };
  { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; line = 88; end_line = 88;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let args = WriteStdinArgs::parse(&payload)?;"; };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 234; end_line = 234;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path_dir = PathUri::parse(path)?;"; };
  { source = "core/src/tools/handlers/view_image.rs"; line = 133; end_line = 133;
    pattern_kind = "struct"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ViewImageArgs { path, detail } = \
      parse_arguments(&arguments)?;"; };
  { source = "core/src/tools/handlers/view_image.rs"; line = 146; end_line = 146;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn_environment = selected_executor(&environments, \
      &step_context.environments)?;"; };
  { source = "core/src/tools/multi_agent_tool.rs"; line = 29; end_line = 29;
    pattern_kind = "mut-ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut parameters = \
      codex_tools::parse_catalog_tool_parameters(parameters)?;"; };
  { source = "core/src/tools/native_tool_review.rs"; line = 62; end_line = 62;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let request = prepare_native_review_request(invocation)?;"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1741; end_line = 1742;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (stdout, package_path_dir) = \
      run_snapshot_path_probe_with_runtime_path_prepend(HashMap::new())?;"; };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1756; end_line = 1758;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (stdout, package_path_dir) = \
      run_snapshot_path_probe_with_runtime_path_prepend( \
      HashMap::from([(\"PATH\".to_string(), \
      \"/worktree/bin\".to_string())]), )?;"; };
  { source = "core/src/tools/spec_plan.rs"; line = 271; end_line = 277;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = finalize_tool_router( turn_context, model_info, \
      registry, hosted_specs, \
      &session.services.tool_search_handler_cache, )?;"; };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 177; end_line = 177;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let replayed = \
      codex_rollout_trace::replay_bundle(single_bundle_dir(temp.path())?)?;"; };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 249; end_line = 249;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let replayed = \
      codex_rollout_trace::replay_bundle(single_bundle_dir(temp.path())?)?;"; };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 288; end_line = 288;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let replayed = \
      codex_rollout_trace::replay_bundle(single_bundle_dir(temp.path())?)?;"; };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 342; end_line = 342;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let replayed = \
      codex_rollout_trace::replay_bundle(single_bundle_dir(temp.path())?)?;"; };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 405; end_line = 422;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rollout_thread_trace = \
      codex_rollout_trace::ThreadTraceContext::start_root_in_root_for_test( \
      root, ThreadStartedTraceMetadata { thread_id: \
      thread_id.to_string(), agent_path: \"/root\".to_string(), \
      task_name: None, nickname: None, agent_role: None, \
      session_source: SessionSource::Exec, cwd: \
      PathBuf::from(\"/workspace\"), rollout_path: None, model: \
      \"gpt-test\".to_string(), provider_name: \
      \"test-provider\".to_string(), approval_policy: \
      \"never\".to_string(), permissions_profile: \
      \"danger-full-access\".to_string(), }, )?;"; };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 429; end_line = 431;
    pattern_kind = "mut-ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut entries = fs::read_dir(root)? .map(|entry| \
      entry.map(|entry| entry.path())) .collect::<Result<Vec<_>, \
      _>>()?;"; };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1037; end_line = 1037;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::parse(\"file:///C:/workspace\")?;"; };
]
