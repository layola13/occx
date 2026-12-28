(*
   Completeness deepening round 62 (2026-12-26, tools line): body-level
   plain-identifier await let bindings with a plain-call receiver
   [let x = <callee>(<args>).await;] / [.await?;] (633 occurrences;
   see codex_body_let_await_plain_call_semantics for the census
   definition, the 64,250 primary-lens total and the shared semantic
   core).  This module bodies core 159 occurrences semantic 1:1,
   each occurrence a record of source, line, end_line, pattern_kind
   ([ident]), await_kind ([plain-call]), context (what immediately
   precedes the binding), terminator ([semicolon]) and binding text
   verbatim with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them swallow code),
   in source order.  ococ overlap: OCaml binds a synchronously
   produced value with no [.await] suspension point; registered only,
   no replacement.
*)


open Codex_body_let_await_plain_call_semantics

let bodied_occurrences = 159

let all_occurrences : await_plain_call_let list = [
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 299; end_line = 299;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let turn = connector_result_turn().await;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1511; end_line = 1511;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let turn = connector_result_turn().await;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1582; end_line = 1582;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let turn = connector_result_turn().await;" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 133; end_line = 133;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let turn = connector_result_turn().await;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 345; end_line = 345;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = prepare_patch_request(&patch_input, \
      turn_environment, &step_context).await?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 353; end_line = 353;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let content = execute_prepared_patch(&request, Some(&tracker), \
      tool_ctx).await?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 497; end_line = 497;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let content = execute_prepared_patch(&request, tracker, \
      tool_ctx).await?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 605; end_line = 606;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = prepare_parsed_patch(args, &patch_cwd, \
      turn_environment, &tool_ctx.step_context).await?;" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 67; end_line = 67;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation = invocation_for_payload(payload).await;" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 85; end_line = 85;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation = invocation_for_payload(payload).await;" };
  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 61; end_line = 61;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let item = next_item(&receiver).await;" };
  { source = "core/src/tools/handlers/list_agent_models.rs"; line = 51; end_line = 56;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listing = agent_model_listing( &invocation.session, \
      &invocation.step_context.turn, RefreshStrategy::Offline, ) \
      .await;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 278; end_line = 278;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let conversation_history = notify_tool_start(&invocation, \
      mcp_tool.as_ref()).await;" };
  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 27; end_line = 27;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = handle_close_agent(invocation).await?;" };
  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 27; end_line = 27;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = handle_resume_agent(invocation).await?;" };
  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let result = handle_spawn_agent(invocation).await?;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 484; end_line = 484;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let role_name = install_role_with_model_override(&mut \
      turn).await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 518; end_line = 518;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let role_name = install_role_with_model_override(&mut \
      turn).await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 990; end_line = 990;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let role_name = install_role_with_model_override(&mut \
      turn).await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2378; end_line = 2378;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let role_name = install_role_with_model_override(&mut \
      turn).await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3209; end_line = 3218;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let early = timeout( Duration::from_millis( 20), \
      WaitAgentHandlerV2::default().handle(invocation( \
      session.clone(), turn.clone(), \"wait_agent\", \
      function_payload(json!({})), )), ) .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3471; end_line = 3475;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let early = timeout( Duration::from_millis(50), \
      WaitAgentHandler::default().handle(invocation), ) .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4439; end_line = 4439;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state_db = init_state_db(&config).await;" };
  { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; line = 44; end_line = 44;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = handle_interrupt_agent(*self, invocation, &mut \
      analytics).await;" };
  { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; line = 66; end_line = 66;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let agent_id = resolve_agent_target(&session, &turn, \
      &args.target).await?;" };
  { source = "core/src/tools/handlers/multi_agents_v2/message_tool.rs"; line = 56; end_line = 56;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let receiver_thread_id = resolve_agent_target(&session, &turn, \
      &target).await?;" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = handle_spawn_agent(invocation).await;" };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 97; end_line = 97;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = load_plugins_config(codex_home.path()).await;" };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 121; end_line = 121;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refreshed_config = \
      load_plugins_config(codex_home.path()).await;" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 234; end_line = 245;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let intercepted_patch = intercept_apply_patch( \
      &prepared.resolved.command, &prepared.cwd, \
      &prepared.turn_environment, context.session.clone(), \
      Arc::clone(&context.step_context), \
      context.cancellation_token.clone(), Some(&tracker), \
      &context.call_id, \"exec_command\", ) .await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 628; end_line = 628;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation = invocation_for_payload(\"exec_command\", \
      \"call-43\", payload).await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 661; end_line = 661;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation = invocation_for_payload(\"exec_command\", \
      \"call-44\", payload).await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 695; end_line = 695;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation = invocation_for_payload(\"exec_command\", \
      \"call-45\", payload).await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 722; end_line = 722;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation = invocation_for_payload(\"write_stdin\", \
      \"write-stdin-call\", payload).await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 769; end_line = 769;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation_b = invocation_for_payload(\"write_stdin\", \
      \"write-call-b\", payload.clone()).await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 770; end_line = 770;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation_a = invocation_for_payload(\"write_stdin\", \
      \"write-call-a\", payload).await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 819; end_line = 824;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = apply_pre_tool_use( handler.as_ref(), &mut \
      invocation, \
      crate::hook_runtime::PreToolUseContextPolicy::Publish, ) \
      .await;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 162; end_line = 166;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let proxy = test_network_proxy_with_config(NetworkProxyConfig \
      { enabled: true, ..Default::default() }) .await?;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 167; end_line = 167;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let before_reload = prepare_proxy_capture(&cwd, &proxy, \
      None).await?;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 177; end_line = 177;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let after_reload = prepare_proxy_capture(&cwd, &proxy, \
      None).await?;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 194; end_line = 194;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let proxy = test_network_proxy().await?;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 862; end_line = 862;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let proxy = test_credential_broker_network_proxy().await?;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 907; end_line = 907;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let proxy = test_credential_broker_network_proxy().await?;" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 425; end_line = 431;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let metrics_sidecar = sidecar_for_command( ctx, \
      &prepared.resolved.command, &prepared.cwd, \
      prepared.turn_environment.environment().as_ref(), ) .await;" };
  { source = "core/src/tools/sandboxing.rs"; line = 107; end_line = 107;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let decision = fetch().await;" };
  { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 23; end_line = 70;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_features( turn, &[ \
      Feature::CodeMode, Feature::CodeModeOnly, \
      Feature::CodeModeOnlyStrictThirdPartyTools, ], ); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      supports_search_tool; }); update_config(turn, |config| { \
      config.update_plan_enabled = true; \
      config.code_mode.direct_only_tool_namespaces = \
      vec![\"direct_client\".to_string()]; \
      config.code_mode.excluded_tool_namespaces = \
      vec![\"excluded_client\".to_string()]; }); }, ToolPlanInputs { \
      dynamic_tools: vec![ dynamic_tool(Some(\"client\"), \"eager\", \
      false), dynamic_tool(Some(\"client\"), \"deferred\", true), \
      dynamic_tool(Some(\"direct_client\"), \"eager\", false), \
      dynamic_tool( Some(\"excluded_client\"), \"eager\", false, ), \
      dynamic_tool( None, \"client_echo\", false, ), dynamic_tool( \
      None, \"update_plan\", false, ), ], \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 780; end_line = 785;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { update_turn_settings_for_test(turn, \
      |settings| { Arc::make_mut(&mut \
      settings.model_info).defer_environment_context = true; }); }) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 875; end_line = 884;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_feature(turn, \
      Feature::DeferredExecutor, deferred_executor_enabled); }, \
      ToolPlanInputs { wait_for_environment_tool_config, \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 941; end_line = 953;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_feature(turn, \
      Feature::DeferredExecutor, true); }, ToolPlanInputs { \
      wait_for_environment_tool_config: \
      Some(Arc::new(WaitForEnvironmentToolConfig { tool_description, \
      environment_id_description, })), ..ToolPlanInputs::default() \
      }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 988; end_line = 993;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enabled = probe(|turn| { \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      false; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 998; end_line = 1003;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let disabled = probe(|turn| { update_config(turn, |config| { \
      config.experimental_request_user_input_enabled = false; }); }) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1010; end_line = 1010;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let disabled = probe(|_| {}).await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1014; end_line = 1019;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enabled = probe(|turn| { update_config(turn, |config| { \
      config.update_plan_enabled = true; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1027; end_line = 1037;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plan = probe(|turn| { update_turn_settings_for_test(turn, \
      |settings| { let model = Arc::make_mut(&mut \
      settings.model_info); model.tool_mode = \
      Some(ToolMode::Direct); model.supports_search_tool = true; }); \
      update_config(turn, |config| { \
      config.code_mode.direct_only_tool_namespaces = \
      vec![\"message_user\".to_string()]; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1045; end_line = 1051;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_features(turn, \
      &[Feature::CodeMode, Feature::CodeModeOnly]); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1070; end_line = 1090;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_feature(turn, \
      Feature::RequestPermissionsTool, true); set_feature(turn, \
      Feature::Collab, false); update_turn_settings_for_test(turn, \
      |settings| { let model = Arc::make_mut(&mut \
      settings.model_info); model.tool_mode = Some(mode); \
      model.supports_search_tool = true; }); }, ToolPlanInputs { \
      tool_runtimes: vec![mcp_runtime( \"reserved\", \
      \"tool_search\", \"inspect\", ToolExposure::Direct, )], \
      ..Default::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1173; end_line = 1179;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_features(turn, \
      &[Feature::ShellTool]); update_turn_settings_for_test(turn, \
      |settings| { Arc::make_mut(&mut \
      settings.model_info).shell_type = \
      ConfigShellToolType::UnifiedExec; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1196; end_line = 1208;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_features(turn, \
      &[Feature::ShellTool, Feature::UnifiedExec]); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).shell_type = \
      ConfigShellToolType::UnifiedExec; }); let environment = \
      turn.initial_environments.ready_mut( 0); \
      environment.executor_platform_os = \
      platform_os.map(str::to_string); if multiple_environments { \
      duplicate_default_environment(turn); } }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1229; end_line = 1239;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remote_environment = probe(|turn| { set_feature(turn, \
      Feature::ShellTool, false); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).shell_type = \
      ConfigShellToolType::UnifiedExec; }); let environment = \
      turn.initial_environments.ready_mut( 0); \
      environment.selection.environment_id = \"remote\".to_string(); \
      environment.attachment = attachment; }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1244; end_line = 1251;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let multiple_local_environments = probe(|turn| { \
      set_feature(turn, Feature::ShellTool, false); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).shell_type = \
      ConfigShellToolType::UnifiedExec; }); \
      duplicate_default_environment(turn); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1258; end_line = 1272;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( duplicate_default_environment, \
      ToolPlanInputs { dynamic_tools: vec![ dynamic_tool( None, \
      \"exec_command\", false, ), dynamic_tool(Some(\"client\"), \
      \"exec_command\", false), ], ..ToolPlanInputs::default() }, ) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1289; end_line = 1304;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_feature(turn, \
      Feature::PerEnvironmentContext, per_environment); if \
      environment_count == 2 { duplicate_default_environment(turn); \
      } else { \
      turn.initial_environments.truncate(environment_count); } \
      set_feature(turn, Feature::ShellTool, true); set_feature(turn, \
      Feature::RequestPermissionsTool, true); \
      update_turn_settings_for_test(turn, |settings| { let model = \
      Arc::make_mut(&mut settings.model_info); \
      model.supports_search_tool = false; \
      model.apply_patch_tool_type = \
      Some(ApplyPatchToolType::Freeform); }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1391; end_line = 1394;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let disabled = probe(|turn| { set_feature(turn, \
      Feature::CurrentTimeReminder, true); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1397; end_line = 1406;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enabled = probe(|turn| { set_feature(turn, \
      Feature::CurrentTimeReminder, true); let mut config = \
      (*turn.config).clone(); config.current_time_reminder = \
      Some(CurrentTimeReminderConfig { sleep_tool: true, \
      ..CurrentTimeReminderConfig::default() }); turn.config = \
      Arc::new(config); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1418; end_line = 1441;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_features( turn, &[ \
      Feature::CodeMode, Feature::CurrentTimeReminder, \
      Feature::MultiAgentV2, ], ); if code_mode_only { \
      set_feature(turn, Feature::CodeModeOnly, true); } if \
      defer_current_time { set_feature(turn, \
      Feature::DeferCurrentTimeTool, true); } update_config(turn, \
      |config| { config.current_time_reminder = \
      Some(CurrentTimeReminderConfig { sleep_tool: true, \
      ..CurrentTimeReminderConfig::default() }); \
      config.multi_agent_v2.wait_agent_enabled = false; }); }) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1589; end_line = 1601;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let direct_mcp = probe_with( |_| {}, ToolPlanInputs { \
      tool_runtimes: vec![mcp_runtime( \"direct\", \"mcp__direct\", \
      \"lookup\", ToolExposure::Direct, )], \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1617; end_line = 1625;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let missing_model_capability = probe_with( |turn| { \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      false; }); }, searchable_mcp(), ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1628; end_line = 1637;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let missing_deferred_tools = probe(|turn| { \
      update_config(turn, |config| { \
      config.experimental_request_user_input_enabled = false; }); \
      set_feature(turn, Feature::Collab, false); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1640; end_line = 1649;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bedrock_namespace_capability = probe_with( |turn| { \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; }); use_bedrock_provider(turn); }, searchable_mcp(), ) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1652; end_line = 1660;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enabled = probe_with( |turn| { \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; }); }, searchable_mcp(), ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1667; end_line = 1698;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reserved_namespace = probe_with( |turn| { \
      set_feature(turn, Feature::CodeMode, true); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; }); }, ToolPlanInputs { tool_runtimes: vec![ \
      mcp_runtime( \"reserved_direct\", \"tool_search\", \
      \"inspect\", ToolExposure::Direct, ), mcp_runtime( \
      \"reserved_deferred\", \"tool_search\", \"tool_search_tool\", \
      ToolExposure::Deferred, ), mcp_runtime( \"searchable\", \
      \"mcp__searchable\", \"lookup\", ToolExposure::Deferred, ), ], \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1719; end_line = 1744;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_feature(turn, \
      Feature::Collab, false); set_feature(turn, \
      Feature::CodeModeToolSearch, experiment_enabled); \
      set_feature(turn, Feature::CodeMode, tool_mode != \
      ToolMode::Direct); set_feature( turn, Feature::CodeModeOnly, \
      tool_mode == ToolMode::CodeModeOnly, ); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      supports_search_tool; }); }, ToolPlanInputs { tool_runtimes: \
      vec![mcp_runtime( \"searchable\", \"mcp__searchable\", \
      \"lookup\", ToolExposure::Deferred, )], \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1786; end_line = 1809;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_feature(turn, \
      Feature::Collab, false); set_feature(turn, Feature::CodeMode, \
      true); set_feature(turn, Feature::CodeModeOnly, \
      code_mode_only); set_feature(turn, \
      Feature::CodeModeToolSearch, nested_search_enabled); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; }); update_config(turn, |config| { \
      config.code_mode.direct_only_tool_namespaces = \
      vec![\"functions\".to_string()]; }); }, ToolPlanInputs { \
      tool_runtimes: vec![mcp_runtime( \"searchable\", \
      \"mcp__searchable\", \"lookup\", ToolExposure::Deferred, )], \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1838; end_line = 1870;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { update_config(turn, |config| { \
      config.experimental_request_user_input_enabled = false; }); \
      set_features(turn, &[Feature::CodeMode, \
      Feature::CodeModeOnly]); set_feature(turn, Feature::Collab, \
      false); set_feature(turn, Feature::CodeModeToolSearch, \
      experiment_enabled); update_turn_settings_for_test(turn, \
      |settings| { Arc::make_mut(&mut \
      settings.model_info).supports_search_tool = \
      supports_search_tool; }); }, ToolPlanInputs { dynamic_tools: \
      vec![dynamic_tool( None, \"tool_search\", false, )], \
      tool_runtimes: if has_deferred_tools { vec![mcp_runtime( \
      \"searchable\", \"mcp__searchable\", \"lookup\", \
      ToolExposure::Deferred, )] } else { Vec::new() }, \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1891; end_line = 1932;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { update_config(turn, |config| { \
      config.experimental_request_user_input_enabled = false; if \
      exclude_functions { config.code_mode.excluded_tool_namespaces \
      = vec![\"functions\".to_string()]; } }); set_features( turn, \
      &[ Feature::CodeMode, Feature::CodeModeOnly, \
      Feature::CodeModeToolSearch, ], ); set_feature(turn, \
      Feature::Collab, false); update_turn_settings_for_test(turn, \
      |settings| { let model = Arc::make_mut(&mut \
      settings.model_info); model.supports_search_tool = true; if \
      deferred_resource_tools { model .experimental_supported_tools \
      .push(\"deferred_mcp_resource_tools\".to_string()); } }); }, \
      ToolPlanInputs { tool_runtimes: if deferred_server_tools { \
      vec![mcp_runtime( \"searchable\", \"mcp__searchable\", \
      \"lookup\", ToolExposure::Deferred, )] } else { Vec::new() }, \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1974; end_line = 1998;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { update_config(turn, |config| { \
      config.tool_registry.turn_metadata_includes_tool_info = \
      enabled; }); set_feature(turn, Feature::CodeMode, true); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; Arc::make_mut(&mut \
      settings.model_info).use_responses_lite = use_responses_lite; \
      }); }, ToolPlanInputs { tool_runtimes: vec![ \
      mcp_runtime(\"registry\", \"mcp__registry\", \"direct\", \
      ToolExposure::Direct), mcp_runtime( \"registry\", \
      \"mcp__registry\", \"deferred\", ToolExposure::Deferred, ), ], \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2172; end_line = 2205;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_features(turn, \
      &[Feature::ShellTool]); update_turn_settings_for_test(turn, \
      |settings| { Arc::make_mut(&mut \
      settings.model_info).shell_type = \
      ConfigShellToolType::UnifiedExec; }); }, ToolPlanInputs { \
      tool_runtimes: vec![mcp_runtime( \"registry\", \
      \"mcp__registry\", \"lookup\", ToolExposure::Direct, )], \
      extension_tool_executors: vec![ \
      Arc::new(TestNamespaceExtensionTool { namespace: \
      \"mcp__registry\", tool_name: \"lookup\", }), \
      Arc::new(TestNamespaceExtensionTool { namespace: \
      \"registry_extension\", tool_name: \"lookup\", }), ], \
      dynamic_tools: vec![dynamic_tool( Some(\"registry_dynamic\"), \
      \"lookup\", false, )], ..ToolPlanInputs::default() }, ) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2421; end_line = 2444;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { update_config(turn, |config| { \
      config.tool_registry.error_on_tool_collisions = true; }); }, \
      ToolPlanInputs { tool_runtimes: vec![ RegisteredTool { \
      runtime: Arc::new( \
      McpHandler::new(undocumented_tool).expect(\"MCP tool spec \
      should build\"), ), exposure: ToolExposure::Direct, \
      native_review: Default::default(), is_trusted: false, \
      model_spec: None, }, mcp_runtime(\"shared\", \"shared\", \
      \"lookup\", ToolExposure::Direct), mcp_runtime(\"shared\", \
      \"shared\", \"list\", ToolExposure::Direct), ], \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2483; end_line = 2493;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plan = probe_with( |_| {}, ToolPlanInputs { tool_runtimes: \
      vec![ runtime(\"lookup\", first_description), \
      runtime(\"list\", second_description), ], \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2505; end_line = 2520;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { update_config(turn, |config| { \
      config.tool_registry.error_on_tool_collisions = true; }); \
      set_features(turn, &[Feature::CodeMode, \
      Feature::CodeModeOnly]); }, ToolPlanInputs { dynamic_tools: \
      vec![ dynamic_tool(Some(\"first\"), \"lookup\", false), \
      dynamic_tool(Some(\"second\"), \"lookup\", false), ], \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2536; end_line = 2565;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { update_config(turn, |config| { \
      config.tool_registry.turn_metadata_includes_tool_info = true; \
      }); set_feature(turn, Feature::CodeMode, true); if \
      code_mode_only { set_feature(turn, Feature::CodeModeOnly, \
      true); } update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; Arc::make_mut(&mut \
      settings.model_info).use_responses_lite = true; }); }, \
      ToolPlanInputs { tool_runtimes: vec![mcp_runtime( \"winner\", \
      \"normalized-alias\", \"lookup\", winner_exposure, )], \
      dynamic_tools: vec![dynamic_tool( Some(\"normalized_alias\"), \
      \"lookup\", shadow_is_deferred, )], \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2625; end_line = 2636;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; }); }, ToolPlanInputs { extension_tool_executors: \
      vec![Arc::new(DeferredExtensionTool)], \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2798; end_line = 2811;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_features( turn, \
      &[Feature::ToolSuggest, Feature::Apps, Feature::Plugins], ); \
      set_feature(turn, disabled_feature, false); }, ToolPlanInputs \
      { tool_suggest_candidates: \
      Some(plugin_candidates(ToolSuggestPresentation::ListTool)), \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2825; end_line = 2837;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_features( turn, \
      &[Feature::ToolSuggest, Feature::Apps, Feature::Plugins], ); \
      }, ToolPlanInputs { tool_suggest_candidates, \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2844; end_line = 2856;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let enabled = probe_with( |turn| { set_features( turn, \
      &[Feature::ToolSuggest, Feature::Apps, Feature::Plugins], ); \
      }, ToolPlanInputs { tool_suggest_candidates: \
      Some(plugin_candidates(ToolSuggestPresentation::ListTool)), \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2865; end_line = 2880;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      false; }); set_features( turn, &[Feature::ToolSuggest, \
      Feature::Apps, Feature::Plugins], ); }, ToolPlanInputs { \
      tool_suggest_candidates: \
      Some(plugin_candidates(ToolSuggestPresentation::ListTool)), \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2891; end_line = 2905;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_features( turn, \
      &[Feature::ToolSuggest, Feature::Apps, Feature::Plugins], ); \
      }, ToolPlanInputs { tool_suggest_candidates: \
      Some(plugin_candidates( \
      ToolSuggestPresentation::RecommendationContext, )), \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2935; end_line = 2935;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let direct = probe(|turn| set_features(turn, \
      &[Feature::ConfigTools])).await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2939; end_line = 2943;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child = probe(|turn| { set_features(turn, &features); \
      turn.root_capabilities_restricted = true; }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2946; end_line = 2956;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = probe(|turn| { set_features(turn, &features); \
      set_feature(turn, Feature::Collab, false); update_config(turn, \
      |config| { config.experimental_request_user_input_enabled = \
      false; }); update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2961; end_line = 2965;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec = probe(|turn| { set_features(turn, &features); \
      turn.app_server_client_name = Some(\"codex_exec\".into()); }) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2969; end_line = 2975;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let excluded = probe(|turn| { set_features(turn, &features); \
      update_config(turn, |config| { \
      config.code_mode.excluded_tool_namespaces = \
      vec![\"codex_settings\".into()]; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2989; end_line = 2989;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plain = probe_with(|_| {}, input).await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3003; end_line = 3016;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let code_mode_only = probe_with( |turn| { set_features(turn, \
      &[Feature::CodeMode, Feature::CodeModeOnly]); }, \
      ToolPlanInputs { dynamic_tools: vec![dynamic_tool( \
      Some(\"codex_app\"), \"lookup\", false, )], \
      ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3042; end_line = 3049;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_features(turn, \
      &[Feature::CodeMode]); set_feature(turn, \
      Feature::CodeModeAllToolsSchema, runtime_feature); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut \
      settings.model_info).code_mode_all_tools_schema = \
      model_override; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3066; end_line = 3074;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_features(turn, \
      &[Feature::CodeMode]); if let Some(yield_time_ms) = \
      configured_yield_time_ms { update_config(turn, |config| { \
      config.code_mode.default_exec_yield_time_ms = yield_time_ms; \
      }); } }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3088; end_line = 3107;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_features(turn, \
      &[Feature::CodeMode, Feature::CodeModeOnly]); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; }); update_config(turn, |config| { \
      config.code_mode.direct_only_tool_namespaces = \
      vec![\"direct_only\".to_string()]; }); }, ToolPlanInputs { \
      dynamic_tools: vec![dynamic_tool( Some(\"direct_only\"), \
      \"lookup\", true, )], ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3134; end_line = 3141;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_features(turn, \
      &[Feature::CodeMode, Feature::CodeModeOnly]); \
      update_config(turn, |config| { config.update_plan_enabled = \
      true; config.code_mode.direct_only_tool_namespaces = \
      vec![\"functions\".to_string()]; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3154; end_line = 3174;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_features(turn, \
      &[Feature::CodeMode, Feature::CodeModeOnly]); \
      set_feature(turn, Feature::Collab, false); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; }); update_config(turn, |config| { \
      config.code_mode.excluded_tool_namespaces = \
      vec![\"excluded\".to_string()]; }); }, ToolPlanInputs { \
      dynamic_tools: vec![dynamic_tool( Some(\"excluded\"), \
      \"lookup\", true, )], ..ToolPlanInputs::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3192; end_line = 3203;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_features(turn, \
      &[Feature::CodeMode, Feature::RequestPermissionsTool]); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      false; }); update_config(turn, |config| { \
      config.update_plan_enabled = true; \
      config.code_mode.excluded_tool_namespaces = \
      vec![\"functions\".to_string(), \"permissions\".to_string()]; \
      }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3220; end_line = 3224;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let v1 = probe(|turn| { set_feature(turn, Feature::Collab, \
      true); set_feature(turn, Feature::MultiAgentV2, false); }) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3276; end_line = 3282;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let v2 = probe(|turn| { set_feature(turn, \
      Feature::MultiAgentV2, true); update_config(turn, |config| { \
      config.multi_agent_v2.max_concurrent_threads_per_session = 17; \
      }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3341; end_line = 3354;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let direct_model_only = probe(|turn| { set_features( turn, &[ \
      Feature::CodeMode, Feature::CodeModeOnly, \
      Feature::MultiAgentV2, ], ); update_config(turn, |config| { \
      config.multi_agent_v2.non_code_mode_only = true; }); }) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3366; end_line = 3369;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_feature(turn, \
      Feature::MultiAgentV2, true); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3398; end_line = 3404;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_feature(turn, \
      Feature::MultiAgentV2, true); update_config(turn, |config| { \
      config.multi_agent_v2.wait_agent_enabled = false; }); }) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3423; end_line = 3429;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let direct = probe(|turn| { set_features(turn, \
      &[Feature::CodeMode, Feature::CodeModeOnly]); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).tool_mode = \
      Some(ToolMode::Direct); }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3438; end_line = 3450;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_feature( turn, \
      Feature::DeferredToolWorldState, false, ); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).supports_search_tool = \
      true; }); set_feature(turn, Feature::Collab, true); \
      set_feature(turn, Feature::MultiAgentV2, false); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3490; end_line = 3496;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_feature(turn, \
      Feature::MultiAgentV2, true); update_config(turn, |config| { \
      config.multi_agent_v2.expose_spawn_agent_model_overrides = \
      false; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3503; end_line = 3509;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let namespaced = probe(|turn| { set_feature(turn, \
      Feature::MultiAgentV2, true); update_config(turn, |config| { \
      config.multi_agent_v2.tool_namespace = \
      Some(\"agents\".to_string()); }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3559; end_line = 3566;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_feature(turn, \
      Feature::MultiAgentV2, true); update_config(turn, |config| { \
      config.multi_agent_v2.tool_namespace = \
      Some(\"agents\".to_string()); }); use_bedrock_provider(turn); \
      }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3596; end_line = 3615;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_feature(turn, \
      Feature::MultiAgentV2, true); update_config(turn, |config| { \
      config.multi_agent_v2.tool_namespace = \
      Some(\"agents\".to_string()); }); use_bedrock_provider(turn); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).slug = \
      model.to_string(); Arc::make_mut(&mut \
      settings.model_info).multi_agent_version = \
      model_multi_agent_version; }); turn.session_source = \
      SessionSource::SubAgent(SubAgentSource::ThreadSpawn { \
      parent_thread_id: ThreadId::new(), depth: 1, agent_path: \
      Some(AgentPath::try_from(\"/root/worker\").expect(\"valid \
      agent path\")), agent_nickname: None, agent_role: None, }); }) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3639; end_line = 3651;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_feature(turn, \
      Feature::MultiAgentV2, true); update_config(turn, |config| { \
      config.multi_agent_v2.non_code_mode_only = non_code_mode_only; \
      config.multi_agent_v2.tool_namespace = \
      Some(\"agents\".to_string()); }); \
      update_turn_settings_for_test(turn, |settings| { let model = \
      Arc::make_mut(&mut settings.model_info); model.tool_mode = \
      Some(tool_mode); model.multi_agent_tools_in_code_mode = \
      catalog; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3681; end_line = 3695;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe(|turn| { set_features( turn, &[ \
      Feature::CodeMode, Feature::CodeModeOnly, \
      Feature::MultiAgentV2, ], ); update_config(turn, |config| { \
      config.multi_agent_v2.non_code_mode_only = true; \
      config.multi_agent_v2.tool_namespace = \
      Some(\"agents\".to_string()); }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3782; end_line = 3798;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { use_chatgpt_auth(turn); \
      set_feature(turn, Feature::Apps, true); set_feature(turn, \
      Feature::StandaloneWebSearch, standalone); \
      set_web_search_mode(turn, WebSearchMode::Live); \
      update_config(turn, |config| config.use_search_mcp = choice); \
      }, ToolPlanInputs { extension_tool_executors: \
      vec![Arc::new(TestNamespaceExtensionTool { namespace: \"web\", \
      tool_name: \"run\", })], ..Default::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3835; end_line = 3852;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let step = search_mcp_plan(&apps.chatgpt_base_url, \
      ToolMode::Direct, |config| { if let Some(policy) = policy { \
      let connector = codex_api::SEARCH_MCP_CONNECTOR_ID; let layer \
      = toml::from_str(&format!(\"[apps.{connector}]\\n{policy}\")) \
      .expect(\"valid Search app policy\"); \
      config.config_layer_stack = config .config_layer_stack \
      .clone() .with_session_config(layer) .expect(\"apply Search \
      app policy\"); } else { config .features \
      .disable(Feature::Apps) .expect(\"disable Apps\"); } }) \
      .await?;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3884; end_line = 3900;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let step = search_mcp_plan(&apps.chatgpt_base_url, \
      ToolMode::CodeModeOnly, |config| { for feature in \
      [Feature::CodeMode, Feature::CodeModeOnly] { \
      config.features.enable(feature).expect(\"enable Code Mode\"); \
      } if strict { config .features \
      .enable(Feature::CodeModeOnlyStrictThirdPartyTools) \
      .expect(\"enable strict third-party tool exposure\"); } else { \
      config .features \
      .disable(Feature::CodeModeOnlyStrictThirdPartyTools) \
      .expect(\"disable strict third-party tool exposure\"); } }) \
      .await?;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4031; end_line = 4050;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let plan = probe_with( |turn| { set_feature(turn, \
      Feature::StandaloneWebSearch, true); set_web_search_mode(turn, \
      WebSearchMode::Live); }, ToolPlanInputs { tool_runtimes: \
      vec![mcp_runtime( \"browser_collision\", \"web\", \"run\", \
      ToolExposure::Direct, )], extension_tool_executors: \
      vec![Arc::new(TestNamespaceExtensionTool { namespace: \"web\", \
      tool_name: \"run\", })], ..ToolPlanInputs::default() }, ) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4065; end_line = 4078;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let image_generation = probe_with( |turn| { \
      use_chatgpt_auth(turn); update_turn_settings_for_test(turn, \
      |settings| { Arc::make_mut(&mut \
      settings.model_info).input_modalities = \
      vec![InputModality::Image]; }); }, ToolPlanInputs { \
      extension_tool_executors: vec![image_generation_tool.clone()], \
      ..Default::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4081; end_line = 4095;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let extension_disabled = probe_with( |turn| { \
      use_chatgpt_auth(turn); set_feature(turn, \
      Feature::ImageGeneration, false); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).input_modalities = \
      vec![InputModality::Image]; }); }, ToolPlanInputs { \
      extension_tool_executors: vec![image_generation_tool.clone()], \
      ..Default::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4098; end_line = 4110;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let text_only_model = probe_with( |turn| { \
      use_chatgpt_auth(turn); update_turn_settings_for_test(turn, \
      |settings| { Arc::make_mut(&mut \
      settings.model_info).input_modalities = vec![]; }); }, \
      ToolPlanInputs { extension_tool_executors: \
      vec![image_generation_tool.clone()], ..Default::default() }, ) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4113; end_line = 4126;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let unsupported_provider = probe_with( |turn| { \
      use_bedrock_provider(turn); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).input_modalities = \
      vec![InputModality::Image]; }); }, ToolPlanInputs { \
      extension_tool_executors: vec![image_generation_tool], \
      ..Default::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4129; end_line = 4136;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let live_web_search = probe(|turn| { set_web_search_mode(turn, \
      WebSearchMode::Live); update_turn_settings_for_test(turn, \
      |settings| { Arc::make_mut(&mut \
      settings.model_info).web_search_tool_type = \
      WebSearchToolType::TextAndImage; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4149; end_line = 4157;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let code_mode_only = probe(|turn| { use_chatgpt_auth(turn); \
      set_features(turn, &[Feature::CodeModeOnly, \
      Feature::MultiAgentV2]); set_web_search_mode(turn, \
      WebSearchMode::Live); update_turn_settings_for_test(turn, \
      |settings| { Arc::make_mut(&mut \
      settings.model_info).input_modalities = \
      vec![InputModality::Image]; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4172; end_line = 4176;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let standalone_web_search_without_web_run = probe(|turn| { \
      set_feature(turn, Feature::StandaloneWebSearch, true); \
      set_web_search_mode(turn, WebSearchMode::Live); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4179; end_line = 4193;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let standalone_web_search_with_dynamic_web_run = probe_with( \
      |turn| { set_feature(turn, Feature::StandaloneWebSearch, \
      true); set_web_search_mode(turn, WebSearchMode::Live); }, \
      ToolPlanInputs { dynamic_tools: vec![dynamic_tool( \
      Some(\"web\"), \"run\", false, )], ..Default::default() }, ) \
      .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4196; end_line = 4211;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let standalone_web_search_with_mcp_web_run = probe_with( \
      |turn| { set_feature(turn, Feature::StandaloneWebSearch, \
      true); set_web_search_mode(turn, WebSearchMode::Live); }, \
      ToolPlanInputs { tool_runtimes: vec![mcp_runtime( \
      \"web_server\", \"web\", \"run\", ToolExposure::Direct, )], \
      ..Default::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4214; end_line = 4227;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let standalone_web_search = probe_with( |turn| { \
      set_feature(turn, Feature::StandaloneWebSearch, true); \
      set_web_search_mode(turn, WebSearchMode::Live); }, \
      ToolPlanInputs { extension_tool_executors: \
      vec![Arc::new(TestNamespaceExtensionTool { namespace: \"web\", \
      tool_name: \"run\", })], ..Default::default() }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4230; end_line = 4237;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bedrock_cached_web_search = probe(|turn| { \
      set_web_search_mode(turn, WebSearchMode::Cached); \
      use_bedrock_provider(turn); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).web_search_tool_type = \
      WebSearchToolType::Text; }); }) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4250; end_line = 4258;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bedrock_with_standalone_web_search = probe(|turn| { \
      set_feature(turn, Feature::StandaloneWebSearch, true); \
      set_web_search_mode(turn, WebSearchMode::Cached); \
      use_bedrock_provider(turn); \
      update_turn_settings_for_test(turn, |settings| { \
      Arc::make_mut(&mut settings.model_info).web_search_tool_type = \
      WebSearchToolType::Text; }); }) .await;" };
  { source = "core/src/tools/user_messaging_tests.rs"; line = 28; end_line = 28;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let state = capture_messages(name, [input], success, \
      ContextBudgeting::Fixed).await;" };
  { source = "core/src/tools/user_messaging_tests.rs"; line = 44; end_line = 44;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = capture_messages(name, inputs, true, \
      budgeting).await;" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 324; end_line = 324;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let aggregated_output = \
      resolve_aggregated_output(&output_buffer, \
      fallback_output).await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 349; end_line = 352;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let open_shell = exec_command( &session, &turn, \"bash -i\", \
      2_500, None, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 373; end_line = 380;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let out_2 = write_stdin( &session, &turn, process_id, \"echo \
      $CODEX_INTERACTIVE_SHELL_VAR\\n\", 2_500, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 401; end_line = 404;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shell_a = exec_command( &session, &turn, \"bash -i\", \
      2_500, None, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 416; end_line = 423;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let out_2 = exec_command( &session, &turn, \"echo \
      $CODEX_INTERACTIVE_SHELL_VAR\", 2_500, None, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 436; end_line = 443;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let out_3 = write_stdin( &session, &turn, \
      shell_a.process_id.expect(\"expected process id\"), \"echo \
      $CODEX_INTERACTIVE_SHELL_VAR\\n\", 2_500, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 496; end_line = 499;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let opened = exec_command( &session, &turn, command, 250, \
      None, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 543; end_line = 546;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let open_shell = exec_command( &session, &turn, \"bash -i\", \
      2_500, None, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 558; end_line = 565;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let out_2 = write_stdin( &session, &turn, process_id, \"sleep \
      5 && echo $CODEX_INTERACTIVE_SHELL_VAR\\n\", 10, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 575; end_line = 575;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let out_3 = write_stdin(&session, &turn, process_id, \"\", \
      100).await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 600; end_line = 607;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = exec_command( &session, &turn, \"sleep 1 && \
      echo unified-exec-done\", 250, None, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 633; end_line = 636;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let open_shell = exec_command( &session, &turn, \"bash -i\", \
      2_500, None, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 684; end_line = 689;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = blocking_terminate_unified_process( process_id, \
      terminate_started_tx, Arc::clone(&allow_terminate), ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 774; end_line = 779;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = blocking_terminate_unified_process( process_id, \
      terminate_started_tx, Arc::clone(&allow_terminate), ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 969; end_line = 969;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remote_test_env = remote_test_env().await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1032; end_line = 1035;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let opened = exec_command( &session, &turn, command, 250, \
      None, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1064; end_line = 1067;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let denied = write_stdin( &session, &turn, process_id, input, \
      250, ) .await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1202; end_line = 1205;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let opened = exec_command( &session, &turn, \"cat\", 250, \
      None, ) .await?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 895; end_line = 898;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let finish_result = \
      finish_deferred_network_approval_after_process_exit( \
      deferred_network_approval.take(), ) .await;" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 191; end_line = 196;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let process = remote_process( WriteStatus::UnknownProcess, \
      None, codex_sandboxing::SandboxType::None, ) .await;" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 209; end_line = 214;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let process = remote_process( WriteStatus::StdinClosed, None, \
      codex_sandboxing::SandboxType::None, ) .await;" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 227; end_line = 232;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let process = remote_process( WriteStatus::StdinClosed, None, \
      codex_sandboxing::SandboxType::None, ) .await;" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 329; end_line = 334;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let process = remote_process( WriteStatus::Accepted, \
      Some(\"terminate unavailable\".to_string()), \
      codex_sandboxing::SandboxType::None, ) .await;" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 344; end_line = 349;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = remote_process( WriteStatus::Accepted, None, \
      codex_sandboxing::SandboxType::None, ) .await;" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 367; end_line = 372;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let process = remote_process( WriteStatus::Accepted, None, \
      sandbox_type, ) .await;" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 381; end_line = 386;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let process = remote_process( WriteStatus::Accepted, None, \
      sandbox_type, ) .await;" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 414; end_line = 419;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let process = remote_process( WriteStatus::Accepted, None, \
      sandbox_type, ) .await;" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 448; end_line = 453;
    pattern_kind = "ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let process = remote_process( WriteStatus::Accepted, None, \
      codex_sandboxing::SandboxType::None, ) .await;" };
]
