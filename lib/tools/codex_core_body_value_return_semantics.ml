(* Completeness deepening round 39 (2026-12-25, tools
   line): body-level plain-value early returns
   [return <expr>] (575 occurrences over the 18
   owning crates; see codex_body_value_return_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the core share: 136 occurrences
   (test-file 5; core/src/tools 111, core/src/unified_exec 25) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   ([value] throughout), context (what immediately
   precedes the return), terminator ([;], match-arm
   [,] or the enclosing [}]) and return text verbatim
   with whitespace outside string literals collapsed,
   in source order.  ococ overlap: none (OCaml has no
   Rust [return] keyword surface; its early exits are
   tail expressions and exceptions); registered only,
   no replacement. *)

open Codex_body_value_return_semantics

let bodied_occurrences = 136

let all_occurrences : value_return list = [
  { source = "core/src/tools/approvals.rs"; line = 594; end_line = 598;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ApprovalResult { result: Err(err), source: None, \
      cancellation_reason: None, }" };
  { source = "core/src/tools/approvals.rs"; line = 610; end_line = 614;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ApprovalResult { result: \
      Err(ToolError::Rejected(reason.to_string())), source: \
      None, cancellation_reason: None, }" };
  { source = "core/src/tools/approvals.rs"; line = 672; end_line = 676;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ApprovalResult { result: Ok(resolution.decision), \
      source, cancellation_reason, }" };
  { source = "core/src/tools/approvals.rs"; line = 686; end_line = 690;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ApprovalResult { result: Ok(resolution.decision), \
      source, cancellation_reason, }" };
  { source = "core/src/tools/approvals.rs"; line = 693; end_line = 699;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ApprovalResult { result: Err(ToolError::Rejected( \
      \"automatic approval review was cancelled\".to_string(), \
      )), source, cancellation_reason, }" };
  { source = "core/src/tools/approvals.rs"; line = 980; end_line = 987;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return request_mcp_tool_user_approval( self, \
      ctx.review_context.turn(), &ctx.call_id, action, \
      /*allow_conversation_grant*/ false, ) .await" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 382; end_line = 382;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 387; end_line = 387;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 392; end_line = 392;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 395; end_line = 395;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return false" };
  { source = "core/src/tools/code_mode/tool_definitions.rs"; line = 33; end_line = 33;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Cow::Borrowed(definitions)" };
  { source = "core/src/tools/context.rs"; line = 111; end_line = 111;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return vec![id]" };
  { source = "core/src/tools/context.rs"; line = 156; end_line = 160;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return self .session .services .code_mode_service \
      .cell_originating_call(&codex_code_mode::CellId::new(cell_id.clone()))" };
  { source = "core/src/tools/context.rs"; line = 253; end_line = 253;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ToolResultMetadata::default()" };
  { source = "core/src/tools/context.rs"; line = 460; end_line = 460;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Self::exec_command(secs)" };
  { source = "core/src/tools/context.rs"; line = 702; end_line = 706;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ResponseInputItem::CustomToolCallOutput { call_id: \
      call_id.to_string(), name: None, output: \
      FunctionCallOutputPayload { body, success }, }" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 207; end_line = 207;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return results" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 211; end_line = 211;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return results" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 571; end_line = 571;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 939; end_line = 939;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 942; end_line = 942;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 946; end_line = 946;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 962; end_line = 962;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return true" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 978; end_line = 978;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return true" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 988; end_line = 988;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 991; end_line = 991;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 1134; end_line = 1134;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 198; end_line = 198;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 37; end_line = 37;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; line = 102; end_line = 102;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; line = 112; end_line = 112;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 21; end_line = 21;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return item" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 767; end_line = 767;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Value::Object(Map::new())" };
  { source = "core/src/tools/handlers/mod.rs"; line = 329; end_line = 333;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return EffectiveAdditionalPermissions { \
      sandbox_permissions, additional_permissions, \
      permissions_preapproved: false, }" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 266; end_line = 266;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Vec::new()" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 474; end_line = 484;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return json!({ \"type\": \"object\", \"properties\": { \
      \"task_name\": { \"type\": \"string\", \"description\": \
      \"Canonical task name for the spawned agent.\" } }, \
      \"required\": [\"task_name\"], \"additionalProperties\": \
      false })" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 764; end_line = 768;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return format!( r#\"
        \
      {tool_description}
{usage_hint_text}\"# )" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 857; end_line = 861;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return format!( r#\"
        \
      {tool_description}
{usage_hint_text}\"# )" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 877; end_line = 877;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return \"No picker-visible model overrides are currently \
      loaded.\".to_string()" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 373; end_line = 373;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 454; end_line = 459;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return \
      accessible_connectors.is_some_and(|accessible_connectors| \
      { all_requested_connectors_picked_up( \
      &plugin.app_connector_ids, &accessible_connectors, ) })" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 104; end_line = 104;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Arc::clone(&cached.handler)" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 124; end_line = 124;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Arc::clone(&cached.handler)" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 125; end_line = 128;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return default_exec_approval_requirement( approval_policy, \
      &profile.file_system_sandbox_policy(), )" };
  { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 72; end_line = 72;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return handler" };
  { source = "core/src/tools/mod.rs"; line = 68; end_line = 68;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Cow::Borrowed(tool_name.name.as_str())" };
  { source = "core/src/tools/multi_agent_tool.rs"; line = 77; end_line = 77;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Arc::new(handler)" };
  { source = "core/src/tools/network_approval.rs"; line = 276; end_line = 276;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return *decision" };
  { source = "core/src/tools/network_approval.rs"; line = 413; end_line = 413;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ApprovalResolution::user(ReviewDecision::Approved)" };
  { source = "core/src/tools/network_approval.rs"; line = 559; end_line = 559;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return calls.active_calls.values().next().cloned()" };
  { source = "core/src/tools/network_approval.rs"; line = 604; end_line = 608;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return (call.environment_id == \
      environment_id).then_some(NetworkRequestAttribution { \
      reviewed_action_root_turn_id: call.root_turn_id.clone(), \
      owner_call: Some(call), environment_id: \
      Some(environment_id), })" };
  { source = "core/src/tools/network_approval.rs"; line = 653; end_line = 653;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return (existing, false)" };
  { source = "core/src/tools/network_approval.rs"; line = 664; end_line = 664;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/network_approval.rs"; line = 786; end_line = 786;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return NetworkDecision::deny(REASON_NOT_ALLOWED)" };
  { source = "core/src/tools/network_approval.rs"; line = 792; end_line = 792;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return NetworkDecision::deny(REASON_NOT_ALLOWED)" };
  { source = "core/src/tools/network_approval.rs"; line = 801; end_line = 801;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return NetworkDecision::deny(REASON_NOT_ALLOWED)" };
  { source = "core/src/tools/network_approval.rs"; line = 806; end_line = 806;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return decision" };
  { source = "core/src/tools/network_approval.rs"; line = 819; end_line = 819;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return NetworkDecision::deny(REASON_NOT_ALLOWED)" };
  { source = "core/src/tools/network_approval.rs"; line = 832; end_line = 832;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return pending.wait_for_decision().await.to_network_decision()" };
  { source = "core/src/tools/network_approval.rs"; line = 863; end_line = 863;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return NetworkDecision::deny(REASON_NOT_ALLOWED)" };
  { source = "core/src/tools/network_approval.rs"; line = 876; end_line = 876;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return NetworkDecision::deny(REASON_NOT_ALLOWED)" };
  { source = "core/src/tools/network_approval.rs"; line = 964; end_line = 964;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return NetworkDecision::deny(REASON_NOT_ALLOWED)" };
  { source = "core/src/tools/network_approval.rs"; line = 983; end_line = 983;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return NetworkDecision::deny(REASON_NOT_ALLOWED)" };
  { source = "core/src/tools/network_approval.rs"; line = 1012; end_line = 1012;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return NetworkDecision::deny(REASON_NOT_ALLOWED)" };
  { source = "core/src/tools/network_approval.rs"; line = 1037; end_line = 1037;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return NetworkDecision::deny(REASON_NOT_ALLOWED)" };
  { source = "core/src/tools/network_approval.rs"; line = 1193; end_line = 1193;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return NetworkDecision::ask(\"not_allowed\")" };
  { source = "core/src/tools/orchestrator.rs"; line = 75; end_line = 75;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return (Err(err), None)" };
  { source = "core/src/tools/orchestrator.rs"; line = 99; end_line = 99;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return (run_result, None)" };
  { source = "core/src/tools/orchestrator.rs"; line = 106; end_line = 106;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return (Err(err), None)" };
  { source = "core/src/tools/orchestrator.rs"; line = 108; end_line = 108;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return (run_result, None)" };
  { source = "core/src/tools/parallel.rs"; line = 204; end_line = 204;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Either::Left(std::future::ready(Err(err)))" };
  { source = "core/src/tools/registry.rs"; line = 646; end_line = 646;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/registry.rs"; line = 655; end_line = 655;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/registry.rs"; line = 1212; end_line = 1212;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/registry.rs"; line = 1394; end_line = 1394;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return HookToolName::new(name.as_str())" };
  { source = "core/src/tools/registry.rs"; line = 1400; end_line = 1400;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return HookToolName::spawn_agent()" };
  { source = "core/src/tools/registry.rs"; line = 1405; end_line = 1405;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return HookToolName::new(name.as_str())" };
  { source = "core/src/tools/registry.rs"; line = 1413; end_line = 1413;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Value::Object(serde_json::Map::new())" };
  { source = "core/src/tools/router.rs"; line = 100; end_line = 100;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Cow::Borrowed(\"[plaintext arguments]\")" };
  { source = "core/src/tools/router.rs"; line = 240; end_line = 240;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 111; end_line = 111;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return String::new()" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 177; end_line = 177;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return command.to_vec()" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 190; end_line = 190;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return command" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 295; end_line = 295;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return command.to_vec()" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 299; end_line = 299;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return command.to_vec()" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 303; end_line = 303;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return command.to_vec()" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 307; end_line = 307;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return command.to_vec()" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 315; end_line = 315;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return command.to_vec()" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 591; end_line = 591;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return (String::new(), String::new())" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 631; end_line = 631;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 634; end_line = 634;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/sandboxing.rs"; line = 94; end_line = 94;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return fetch().await" };
  { source = "core/src/tools/sandboxing.rs"; line = 104; end_line = 104;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ReviewDecision::ApprovedForSession" };
  { source = "core/src/tools/sandboxing.rs"; line = 270; end_line = 274;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return if \
      sandbox_permissions.requires_escalated_permissions() && \
      already_approved { \
      SandboxOverride::EscalatedSandboxWithRestrictions } else { \
      SandboxOverride::NoOverride }" };
  { source = "core/src/tools/sandboxing.rs"; line = 286; end_line = 286;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return SandboxOverride::BypassSandboxFirstAttempt" };
  { source = "core/src/tools/sandboxing.rs"; line = 467; end_line = 467;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return WindowsSandboxSelection::Disabled" };
  { source = "core/src/tools/spec_plan.rs"; line = 209; end_line = 217;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return assemble_tool_router( turn_context, model_info, \
      registry, Vec::new(), ToolMode::Direct, BTreeMap::new(), \
      /*exec_definitions*/ None, )" };
  { source = "core/src/tools/spec_plan.rs"; line = 977; end_line = 977;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return spec" };
  { source = "core/src/tools/spec_plan.rs"; line = 994; end_line = 994;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Vec::new()" };
  { source = "core/src/tools/spec_plan.rs"; line = 1077; end_line = 1077;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Vec::new()" };
  { source = "core/src/tools/spec_plan.rs"; line = 1081; end_line = 1081;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return Vec::new()" };
  { source = "core/src/tools/spec_plan.rs"; line = 1122; end_line = 1122;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/spec_plan.rs"; line = 1132; end_line = 1132;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/spec_plan.rs"; line = 1136; end_line = 1136;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/spec_plan.rs"; line = 1140; end_line = 1140;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/spec_plan.rs"; line = 1154; end_line = 1158;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return WaitAgentTimeoutOptions { default_timeout_ms: \
      turn_context.config.multi_agent_v2.default_wait_timeout_ms, \
      min_timeout_ms: \
      turn_context.config.multi_agent_v2.min_wait_timeout_ms, \
      max_timeout_ms: \
      turn_context.config.multi_agent_v2.max_wait_timeout_ms, }" };
  { source = "core/src/tools/spec_plan.rs"; line = 1304; end_line = 1304;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return (BTreeMap::new(), None)" };
  { source = "core/src/tools/spec_plan.rs"; line = 1528; end_line = 1528;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/spec_plan.rs"; line = 1915; end_line = 1915;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return catalog" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 484; end_line = 484;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 91; end_line = 99;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Box::pin(async move { \
      Ok(codex_code_mode::WaitOutcome::LiveCell( \
      codex_code_mode::RuntimeResponse::Yielded { cell_id: \
      request.cell_id, content_items: Vec::new(), \
      code_mode_host_duration: None, }, )) })" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 285; end_line = 285;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 423; end_line = 423;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return boundary + s.len()" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 429; end_line = 429;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return boundary" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 443; end_line = 443;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return fallback.to_owned()" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1129; end_line = 1129;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return anyhow::Ok(())" };
  { source = "core/src/unified_exec/oneshot.rs"; line = 64; end_line = 69;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ( Err(UnifiedExecError::process_failed( \
      \"timeout_ms is too large\".into(), )), \"failed\", )" };
  { source = "core/src/unified_exec/oneshot.rs"; line = 94; end_line = 97;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return ( Err(UnifiedExecError::process_failed(\"command \
      cancelled\".into())), \"cancelled\", )" };
  { source = "core/src/unified_exec/output.rs"; line = 42; end_line = 42;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return formatted_truncate_text(&self.text, policy)" };
  { source = "core/src/unified_exec/output.rs"; line = 45; end_line = 45;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return self.text.clone()" };
  { source = "core/src/unified_exec/output.rs"; line = 56; end_line = 56;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return truncated" };
  { source = "core/src/unified_exec/output.rs"; line = 58; end_line = 58;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return format!(\"{notice}{truncated}\")" };
  { source = "core/src/unified_exec/process.rs"; line = 349; end_line = 349;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 370; end_line = 370;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return UnifiedExecError::process_failed(message)" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 452; end_line = 452;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return reservation" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1259; end_line = 1259;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ProcessStatus::Unknown" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1277; end_line = 1280;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ProcessStatus::Alive { call_id: \
      entry.call_id.clone(), process_id, }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1283; end_line = 1283;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ProcessStatus::Unknown" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1813; end_line = 1813;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Duration::ZERO" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1864; end_line = 1864;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return store.processes.remove(&process_id)" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1967; end_line = 1967;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1976; end_line = 1976;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1982; end_line = 1982;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1985; end_line = 1985;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1988; end_line = 1988;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1991; end_line = 1991;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" }
]
