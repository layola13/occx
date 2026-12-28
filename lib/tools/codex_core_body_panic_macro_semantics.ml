(* Completeness deepening round 32 (2026-12-25, tools
   line): body-level panic macros [panic!]/
   [unreachable!] (509 occurrences over the 18 owning
   crates; see codex_body_panic_macro_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the core/tools + core/unified_exec share:
   177 occurrences (panic 170, unreachable 7,
   test-file 154, in 35 files) semantic 1:1, each
   occurrence a record of source, line, kind and
   invocation text verbatim with whitespace outside
   string literals collapsed, in source order; nested
   invocations are separate occurrences.  ococ
   overlap: none (OCaml has no Rust panic macro
   surface); registered only, no replacement. *)

open Codex_body_panic_macro_semantics

let bodied_occurrences = 177

let all_occurrences : panic_macro list = [
  { source = "core/src/tools/approvals.rs"; line = 1019; kind = "unreachable"; text = "unreachable!(\"permission requests are routed directly to Guardian\")" };
  { source = "core/src/tools/approvals_tests.rs"; line = 164; kind = "panic"; text = "panic!(\"expected a user prompt, got {resolution:?}\")" };
  { source = "core/src/tools/approvals_tests.rs"; line = 169; kind = "panic"; text = "panic!(\"expected a command approval prompt\")" };
  { source = "core/src/tools/approvals_tests.rs"; line = 236; kind = "panic"; text = "panic!(\"expected a user approval request, got {resolution:?}\")" };
  { source = "core/src/tools/approvals_tests.rs"; line = 242; kind = "panic"; text = "panic!(\"expected an MCP user approval request\")" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 182; kind = "panic"; text = "panic!(\"expected one nested dispatch span, got {records:?}\")" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 247; kind = "panic"; text = "panic!(\"expected tool invocation\")" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 566; kind = "panic"; text = "panic!(\"expected function payload, got {other:?}\")" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 583; kind = "panic"; text = "panic!(\"expected freeform payload, got {other:?}\")" };
  { source = "core/src/tools/context_tests.rs"; line = 28; kind = "panic"; text = "panic!(\"expected CustomToolCallOutput, got {other:?}\")" };
  { source = "core/src/tools/context_tests.rs"; line = 47; kind = "panic"; text = "panic!(\"expected FunctionCallOutput, got {other:?}\")" };
  { source = "core/src/tools/context_tests.rs"; line = 205; kind = "panic"; text = "panic!(\"expected FunctionCallOutput, got {other:?}\")" };
  { source = "core/src/tools/context_tests.rs"; line = 330; kind = "panic"; text = "panic!(\"expected FunctionCallOutput, got {other:?}\")" };
  { source = "core/src/tools/context_tests.rs"; line = 434; kind = "panic"; text = "panic!(\"expected CustomToolCallOutput, got {other:?}\")" };
  { source = "core/src/tools/context_tests.rs"; line = 487; kind = "panic"; text = "panic!(\"expected ToolSearchOutput, got {other:?}\")" };
  { source = "core/src/tools/context_tests.rs"; line = 551; kind = "panic"; text = "panic!(\"expected FunctionCallOutput, got {other:?}\")" };
  { source = "core/src/tools/context_tests.rs"; line = 584; kind = "panic"; text = "panic!(\"expected FunctionCallOutput\")" };
  { source = "core/src/tools/context_tests.rs"; line = 642; kind = "panic"; text = "panic!(\"expected FunctionCallOutput\")" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 725; kind = "panic"; text = "panic!(\"recording must not read the diagnostic output\")" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 729; kind = "panic"; text = "panic!(\"recording must not inspect execution success\")" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 733; kind = "panic"; text = "panic!(\"recording must not rebuild the tool result\")" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1059; kind = "unreachable"; text = "unreachable!()" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1627; kind = "panic"; text = "panic!(\"expected the second call's result\")" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1960; kind = "unreachable"; text = "unreachable!()" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2191; kind = "panic"; text = "panic!(\"expected exec output metadata\")" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2205; kind = "panic"; text = "panic!(\"expected exec output metadata\")" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2218; kind = "unreachable"; text = "unreachable!()" };
  { source = "core/src/tools/handlers/apply_patch_spec_tests.rs"; line = 28; kind = "panic"; text = "panic!(\"expected freeform tool\")" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 263; kind = "panic"; text = "panic!(\"expected patch body, got: {other:?}\")" };
  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 125; kind = "panic"; text = "panic!(\"native reply lost its MCP result tag\")" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 511; kind = "panic"; text = "panic!(\"expected raw response item event\")" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 584; kind = "panic"; text = "panic!(\"expected function payload, got {payload:?}\")" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 589; kind = "panic"; text = "panic!(\"expected item started event\")" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 592; kind = "panic"; text = "panic!(\"expected extension web search item\")" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 682; kind = "panic"; text = "panic!(\"expected item started event\")" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 685; kind = "panic"; text = "panic!(\"expected extension item\")" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 691; kind = "panic"; text = "panic!(\"expected item completed event\")" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 694; kind = "panic"; text = "panic!(\"expected extension item\")" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 941; kind = "panic"; text = "panic!(\"builtin-like MCP tool should stay function-shaped\")" };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 49; kind = "panic"; text = "panic!(\"expected namespace search output\")" };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 77; kind = "panic"; text = "panic!(\"expected namespace search output\")" };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 103; kind = "panic"; text = "panic!(\"expected namespace search output\")" };
  { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 125; kind = "panic"; text = "panic!(\"expected namespace search output\")" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 29; kind = "panic"; text = "panic!(\"spawn_agent should be a function tool\")" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 88; kind = "panic"; text = "panic!(\"spawn_agent should be a function tool\")" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 93; kind = "panic"; text = "panic!(\"spawn_agent should be a function tool\")" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 128; kind = "panic"; text = "panic!(\"spawn_agent v1 should be a namespace tool\")" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 134; kind = "panic"; text = "panic!(\"spawn_agent should be a namespace function tool\")" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 193; kind = "panic"; text = "panic!(\"spawn_agent should be a function tool\")" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 232; kind = "panic"; text = "panic!(\"spawn_agent should be a function tool\")" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 254; kind = "panic"; text = "panic!(\"send_message should be a function tool\")" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 297; kind = "panic"; text = "panic!(\"followup_task should be a function tool\")" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 341; kind = "panic"; text = "panic!(\"wait_agent should be a function tool\")" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 379; kind = "panic"; text = "panic!(\"list_agents should be a function tool\")" };
  { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 407; kind = "panic"; text = "panic!(\"list_agents should be a function tool\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 231; kind = "panic"; text = "panic!(\"expected function output, got {other:?}\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 263; kind = "panic"; text = "panic!(\"payload should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 283; kind = "panic"; text = "panic!(\"empty message should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 309; kind = "panic"; text = "panic!(\"ambiguous attachment should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 332; kind = "panic"; text = "panic!(\"message+items should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 372; kind = "panic"; text = "panic!(\"spawn_agent should respect the thread limit\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 388; kind = "panic"; text = "panic!(\"expected spawn failure counter\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1097; kind = "panic"; text = "panic!(\"missing task_name should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1100; kind = "panic"; text = "panic!(\"missing task_name should surface as a model-facing error\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1133; kind = "panic"; text = "panic!(\"legacy items field should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1136; kind = "panic"; text = "panic!(\"legacy items field should surface as a model-facing error\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1151; kind = "panic"; text = "panic!(\"spawn should fail without a manager\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1491; kind = "panic"; text = "panic!(\"followup_task should reject the root target\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1868; kind = "panic"; text = "panic!(\"legacy items field should be rejected in v2\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1871; kind = "panic"; text = "panic!(\"legacy items field should surface as a model-facing error\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1923; kind = "panic"; text = "panic!(\"send_message interrupt parameter should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1926; kind = "panic"; text = "panic!(\"expected model-facing parse error\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2155; kind = "panic"; text = "panic!(\"legacy items field should be rejected in v2\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2158; kind = "panic"; text = "panic!(\"legacy items field should surface as a model-facing error\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2309; kind = "panic"; text = "panic!(\"invalid agent name should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2480; kind = "panic"; text = "panic!(\"spawn should fail when depth limit exceeded\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2600; kind = "panic"; text = "panic!(\"empty message should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2622; kind = "panic"; text = "panic!(\"message+items should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2642; kind = "panic"; text = "panic!(\"invalid id should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2645; kind = "panic"; text = "panic!(\"expected respond-to-model error\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2663; kind = "panic"; text = "panic!(\"missing agent should be reported\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2780; kind = "panic"; text = "panic!(\"invalid id should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2783; kind = "panic"; text = "panic!(\"expected respond-to-model error\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2801; kind = "panic"; text = "panic!(\"missing agent should be reported\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2955; kind = "panic"; text = "panic!(\"resume should fail when depth limit exceeded\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2978; kind = "panic"; text = "panic!(\"non-positive timeout should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2996; kind = "panic"; text = "panic!(\"invalid id should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2999; kind = "panic"; text = "panic!(\"expected respond-to-model error\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3014; kind = "panic"; text = "panic!(\"empty ids should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3311; kind = "panic"; text = "panic!(\"timeout above configured maximum should be rejected\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3396; kind = "panic"; text = "panic!(\"expected wait start and completion\")" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4046; kind = "panic"; text = "panic!(\"subagent lifecycle metric should be a counter\")" };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 69; kind = "panic"; text = "panic!(\"restricted request_plugin_install should fail\")" };
  { source = "core/src/tools/handlers/request_user_input_spec_tests.rs"; line = 27; kind = "panic"; text = "panic!(\"expected a namespace\")" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 67; kind = "panic"; text = "panic!(\"restricted request_user_input should fail\")" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 149; kind = "panic"; text = "panic!(\"expected request_user_input event\")" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 272; kind = "panic"; text = "panic!(\"expected request_user_input event\")" };
  { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 119; kind = "panic"; text = "panic!(\"expected a function tool\")" };
  { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 181; kind = "panic"; text = "panic!(\"expected permissions namespace\")" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 498; kind = "panic"; text = "panic!(\"namespace\")" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 501; kind = "panic"; text = "panic!(\"function\")" };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 169; kind = "panic"; text = "panic!(\"expected tool search spec\")" };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 191; kind = "panic"; text = "panic!(\"expected tool search spec\")" };
  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 365; kind = "unreachable"; text = "unreachable!(\"exec_command has a function schema\")" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 385; kind = "panic"; text = "panic!(\"expected login-shell rejection\")" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 473; kind = "panic"; text = "panic!(\"raw patch should stop before remote execution\")" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 425; kind = "panic"; text = "panic!(\"expected sandboxed filesystem error\")" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 456; kind = "panic"; text = "panic!(\"expected unsupported detail error\")" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 534; kind = "panic"; text = "panic!(\"expected invalid image error\")" };
  { source = "core/src/tools/metadata_metrics_tests.rs"; line = 29; kind = "panic"; text = "panic!(\"expected shed-byte histogram\")" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 108; kind = "panic"; text = "panic!(\"expected pending approval, got {result:?}\")" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 265; kind = "panic"; text = "panic!(\"unexpected review after cancellation\")" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 889; kind = "panic"; text = "panic!(\"multiple active calls should be ambiguous\")" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1023; kind = "panic"; text = "panic!(\"approval denial should produce a rejected tool error\")" };
  { source = "core/src/tools/registry_tests.rs"; line = 526; kind = "panic"; text = "panic!(\"an unmatched hook must not build the tool response\")" };
  { source = "core/src/tools/registry_tests.rs"; line = 530; kind = "panic"; text = "panic!(\"an unmatched hook must not convert the model response\")" };
  { source = "core/src/tools/registry_tests.rs"; line = 583; kind = "panic"; text = "panic!(\"generic rewritten function payload should remain function-shaped\")" };
  { source = "core/src/tools/registry_tests.rs"; line = 841; kind = "panic"; text = "panic!(\"{case}: function hook must retain a function payload\")" };
  { source = "core/src/tools/registry_tests.rs"; line = 1226; kind = "panic"; text = "panic!(\"failing handler should return an error\")" };
  { source = "core/src/tools/router_tests.rs"; line = 296; kind = "panic"; text = "panic!(\"expected function payload, got {other:?}\")" };
  { source = "core/src/tools/router_tests.rs"; line = 750; kind = "panic"; text = "panic!(\"expected text function call output\")" };
  { source = "core/src/tools/router_tests.rs"; line = 764; kind = "panic"; text = "panic!(\"expected function call output, got {other:?}\")" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1399; kind = "panic"; text = "panic!(\"unexpected system startup output: {stdout}\")" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 795; kind = "panic"; text = "panic!(\"expected timeout-or-cancellation expiration, got {other:?}\")" };
  { source = "core/src/tools/spec_plan.rs"; line = 470; kind = "unreachable"; text = "unreachable!(\"direct and deferred exposure are mutually exclusive\")" };
  { source = "core/src/tools/spec_plan.rs"; line = 1398; kind = "unreachable"; text = "unreachable!(\"namespace index must point to a namespace spec\")" };
  { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 81; kind = "panic"; text = "panic!(\"expected exec\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 204; kind = "panic"; text = "panic!(\"expected visible spec `{name}` in {:?}\", self.visible_names)" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 211; kind = "panic"; text = "panic!(\"expected registered tool `{name}`\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 378; kind = "panic"; text = "panic!(\"spec planning should not execute extension tools\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 637; kind = "panic"; text = "panic!(\"expected only the supplied function\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 902; kind = "panic"; text = "panic!(\"expected wait_for_environment function spec\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 963; kind = "panic"; text = "panic!(\"expected wait_for_environment function spec\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1061; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1312; kind = "panic"; text = "panic!(\"expected one function in {name}\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1316; kind = "panic"; text = "panic!(\"expected {name} function\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1471; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1769; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1825; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1877; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1962; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2236; kind = "panic"; text = "panic!(\"expected the MCP namespace to stay visible\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2239; kind = "panic"; text = "panic!(\"expected exactly one MCP tool after the extension collision\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2451; kind = "panic"; text = "panic!(\"expected the shared namespace to stay visible\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2497; kind = "panic"; text = "panic!(\"expected the shared namespace to stay visible\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2604; kind = "panic"; text = "panic!(\"expected the shadowed dynamic tool to remain directly visible\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2607; kind = "panic"; text = "panic!(\"expected exactly one shadowed dynamic tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2613; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2723; kind = "panic"; text = "panic!(\"expected first tool_search spec\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2733; kind = "panic"; text = "panic!(\"expected second tool_search spec\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2784; kind = "panic"; text = "panic!(\"expected visible tool_search spec\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2913; kind = "panic"; text = "panic!(\"expected request_plugin_install function spec\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3051; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3077; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3120; kind = "panic"; text = "panic!(\"expected direct-only namespace spec\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3123; kind = "panic"; text = "panic!(\"expected direct-only namespace function tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3127; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3147; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3177; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3213; kind = "panic"; text = "panic!(\"expected code mode exec tool\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3250; kind = "panic"; text = "panic!(\"expected v1 multi-agent namespace\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3260; kind = "panic"; text = "panic!(\"expected v1 spawn_agent function\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3313; kind = "panic"; text = "panic!(\"expected {MULTI_AGENT_V2_NAMESPACE} namespace\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3323; kind = "panic"; text = "panic!(\"expected spawn_agent in {MULTI_AGENT_V2_NAMESPACE} namespace\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3371; kind = "panic"; text = "panic!(\"expected {MULTI_AGENT_V2_NAMESPACE} namespace\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3380; kind = "panic"; text = "panic!(\"expected {tool_name} in {MULTI_AGENT_V2_NAMESPACE} namespace\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3483; kind = "panic"; text = "panic!(\"expected visible tool_search spec\")" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4053; kind = "panic"; text = "panic!(\"expected the winning browser namespace\")" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 219; kind = "panic"; text = "panic!(\"expected ExecCommandOutputDelta\")" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 326; kind = "panic"; text = "panic!(\"expected ExecCommandOutputDelta\")" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 398; kind = "panic"; text = "panic!(\"expected ItemCompleted\")" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 401; kind = "panic"; text = "panic!(\"expected CommandExecution\")" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 471; kind = "panic"; text = "panic!(\"expected ExecCommandOutputDelta\")" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 504; kind = "panic"; text = "panic!(\"launch ended before approval: {result:?}\")" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 659; kind = "panic"; text = "panic!(\"expected UnknownProcessId, got {other:?}\")" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 811; kind = "panic"; text = "panic!(\"expected ItemCompleted event\")" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 814; kind = "panic"; text = "panic!(\"expected CommandExecution item\")" };
]
