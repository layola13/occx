(* Completeness deepening round 34 (2026-12-25, tools
   line): body-level loop-transfer keywords
   [break]/[continue] (439 occurrences over the 18
   owning crates; see codex_body_loop_transfer_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the core/tools + core/unified_exec share: 108
   occurrences (break 36, continue 72; test-file 9)
   semantic 1:1, each occurrence a record of source,
   line, kind and transfer text verbatim with whitespace
   collapsed (terminator [;]/[,] not part of the text),
   in source order.  ococ overlap: none (OCaml has no
   Rust [break]/[continue] surface); registered only,
   no replacement. *)

open Codex_body_loop_transfer_semantics

let bodied_occurrences = 108

let all_occurrences : loop_transfer list = [
  { source = "core/src/tools/code_mode/delegate.rs"; line = 225; kind = "break"; text = "break" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 229; kind = "break"; text = "break" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 277; kind = "continue"; text = "continue" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 285; kind = "continue"; text = "continue" };
  { source = "core/src/tools/events.rs"; line = 717; kind = "break"; text = "break unified_diff" };
  { source = "core/src/tools/events.rs"; line = 795; kind = "break"; text = "break unified_diff" };
  { source = "core/src/tools/events.rs"; line = 849; kind = "break"; text = "break" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 218; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 396; kind = "break"; text = "break" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 414; kind = "break"; text = "break" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 613; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 616; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 623; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 58; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 64; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 71; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 234; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 252; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 320; kind = "break"; text = "break" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 324; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 327; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 337; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 422; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 466; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 469; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 473; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 528; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 531; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 542; kind = "continue"; text = "continue" };
  { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; line = 51; kind = "break"; text = "break" };
  { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; line = 59; kind = "break"; text = "break" };
  { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; line = 65; kind = "break"; text = "break \
      'history" };
  { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; line = 70; kind = "break"; text = "break \
      'history" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 261; kind = "continue"; text = "continue" };
  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 18; kind = "continue"; text = "continue" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 80; kind = "continue"; text = "continue" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 191; kind = "break"; text = "break" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 193; kind = "continue"; text = "continue" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 195; kind = "break"; text = "break" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 202; kind = "continue"; text = "continue" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 204; kind = "break"; text = "break" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2099; kind = "break"; text = "break \
      notifications" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 201; kind = "continue"; text = "continue" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 205; kind = "continue"; text = "continue" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 338; kind = "continue"; text = "continue" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 341; kind = "continue"; text = "continue" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 353; kind = "continue"; text = "continue" };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 64; kind = "continue"; text = "continue" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 111; kind = "break"; text = "break approval" };
  { source = "core/src/tools/registry.rs"; line = 228; kind = "continue"; text = "continue" };
  { source = "core/src/tools/registry.rs"; line = 724; kind = "continue"; text = "continue" };
  { source = "core/src/tools/registry.rs"; line = 727; kind = "continue"; text = "continue" };
  { source = "core/src/tools/registry.rs"; line = 731; kind = "continue"; text = "continue" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 224; kind = "continue"; text = "continue" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 875; kind = "continue"; text = "continue" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 399; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 328; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 335; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 402; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 409; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 420; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 731; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 748; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 751; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 880; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 926; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 1406; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 1418; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 1450; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 2141; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 2155; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 2200; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan.rs"; line = 2205; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 894; kind = "continue"; text = "continue" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2005; kind = "continue"; text = "continue" };
  { source = "core/src/tools/tool_namespaces_info.rs"; line = 59; kind = "continue"; text = "continue" };
  { source = "core/src/tools/tool_namespaces_info.rs"; line = 84; kind = "continue"; text = "continue" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 91; kind = "break"; text = "break" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 94; kind = "break"; text = "break" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 99; kind = "continue"; text = "continue" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 100; kind = "break"; text = "break" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 113; kind = "continue"; text = "continue" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 117; kind = "break"; text = "break" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 506; kind = "break"; text = "break \
      approval.effective_approval_id()" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 831; kind = "break"; text = "break" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1101; kind = "continue"; text = "continue" };
  { source = "core/src/unified_exec/process.rs"; line = 538; kind = "break"; text = "break" };
  { source = "core/src/unified_exec/process.rs"; line = 572; kind = "break"; text = "break" };
  { source = "core/src/unified_exec/process.rs"; line = 595; kind = "break"; text = "break" };
  { source = "core/src/unified_exec/process.rs"; line = 606; kind = "break"; text = "break" };
  { source = "core/src/unified_exec/process.rs"; line = 611; kind = "continue"; text = "continue" };
  { source = "core/src/unified_exec/process.rs"; line = 615; kind = "continue"; text = "continue" };
  { source = "core/src/unified_exec/process.rs"; line = 620; kind = "continue"; text = "continue" };
  { source = "core/src/unified_exec/process.rs"; line = 636; kind = "continue"; text = "continue" };
  { source = "core/src/unified_exec/process.rs"; line = 649; kind = "continue"; text = "continue" };
  { source = "core/src/unified_exec/process.rs"; line = 651; kind = "break"; text = "break" };
  { source = "core/src/unified_exec/process.rs"; line = 655; kind = "break"; text = "break" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1716; kind = "break"; text = "break \
      StopReason::OutputClosed" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1720; kind = "break"; text = "break \
      StopReason::Deadline" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1729; kind = "break"; text = "break \
      StopReason::PostExitDeadline" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1734; kind = "break"; text = "break \
      StopReason::PostExitDeadline" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1737; kind = "continue"; text = "continue" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1743; kind = "break"; text = "break \
      StopReason::Deadline" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1746; kind = "continue"; text = "continue" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1752; kind = "break"; text = "break \
      StopReason::Deadline" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1785; kind = "break"; text = "break" };
  { source = "core/src/unified_exec/shell_snapshot.rs"; line = 78; kind = "continue"; text = "continue" };
  { source = "core/src/unified_exec/shell_snapshot.rs"; line = 86; kind = "continue"; text = "continue" };
]
