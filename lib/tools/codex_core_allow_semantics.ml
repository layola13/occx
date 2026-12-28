(* Completeness deepening round 25 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde/cfg layers are closed, so
   this round opens the next sibling-attribute layer
   -- every #[allow(...)] / #![allow(...)] lint
   suppression, the surface each owning-crate fn,
   item, module, import, statement, block, expression,
   variant, field and file declares.  Masked census
   over the 18 owning crates (upstream 52baeae;
   string/comment/char-literal masked) finds 81 allow
   attributes (70 outer + 11 inner, 44 source files;
   lints clippy::too_many_arguments 35, deprecated
   15, clippy::expect_used 9, clippy::unwrap_used 8,
   dead_code 7, clippy::large_enum_variant 2, five
   singletons; owners fn 41, inner 11, statement 14,
   block 4, item 3, module 2, use 2, expression 2,
   variant 1, field 1; every attribute single-line at
   line start after indent, one with a trailing
   comment, one carrying a reason; 76 headers absent
   verbatim from prior body text, 5 already present
   in production bodies and re-bodied here so the
   layer denominator closes; 4 duplicate (source,
   header, owner) triples bodied as separate
   bindings).  This module bodies the core/tools + core/unified_exec share
   (27 occurrences, 11 files,
   1 inner; owners fn 14, statement 8, block 3, expression 1, inner 1;
   lints clippy::too_many_arguments 13, deprecated 12, dead_code 1, clippy::module_inception 1)
   semantic 1:1: each suppression is a real binding
   returning its source, header verbatim (whitespace
   collapsed), ordered suppressed lints, optional
   reason, owner kind and owner declaration line
   verbatim (whitespace collapsed; inner attributes
   own their file).  [suppresses] is the lint-level
   decision rustc/clippy makes at that scope; host
   effects stay with the caller via [run]'s check
   callback.  ococ overlap: ococ has no
   allow-attribute surface; registered only, no
   replacement.  expect/error/from/source/
   instrument/cfg_attr attributes and private [use]
   imports are later layers, not claimed. *)


type allow_attr = {
  source : string; header : string; lints : string list;
  reason : string option; owner_kind : string; owner : string; }
let bodied_occurrences = 27
let run ~check attr = check attr
let count_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let has_lint lint attr = List.mem lint attr.lints
let count_lint lint attrs =
  List.length (List.filter (has_lint lint) attrs)
let total_lints_of attrs =
  List.fold_left (fun acc a -> acc + List.length a.lints) 0 attrs
let is_inner attr =
  String.length attr.header >= 2
  && String.sub attr.header 0 2 = "#!"
let scope attr = if is_inner attr then "file" else attr.owner_kind
let suppresses ~lint attr = has_lint lint attr
let is_clippy_lint lint =
  String.length lint > 8 && String.sub lint 0 8 = "clippy::"
let clippy_lints attr = List.filter is_clippy_lint attr.lints
let has_reason attr = attr.reason <> None


module CoreSrcToolsHandlersApplyPatch = struct
  let allow_intercept_apply_patch () : allow_attr =
    { source = "core/src/tools/handlers/apply_patch.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) async fn intercept_apply_patch(" }
  let all = [
    allow_intercept_apply_patch ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsTests = struct
  let allow_block () : allow_attr =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "block";
      owner = "{" }
  let allow_let_turn_cwd () : allow_attr =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "statement";
      owner = "let turn_cwd = turn.cwd.clone();" }
  let allow_block_2 () : allow_attr =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "block";
      owner = "{" }
  let allow_block_3 () : allow_attr =
    { source = "core/src/tools/handlers/multi_agents_tests.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "block";
      owner = "{" }
  let all = [
    allow_block ();
    allow_let_turn_cwd ();
    allow_block_2 ();
    allow_block_3 ();
  ]
end

module CoreSrcToolsNetworkApproval = struct
  let allow_turn_context_cwd_clone () : allow_attr =
    { source = "core/src/tools/network_approval.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "expression";
      owner = "turn_context.cwd.clone()" }
  let allow_execution_network_proxy () : allow_attr =
    { source = "core/src/tools/network_approval.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) fn execution_network_proxy(" }
  let all = [
    allow_turn_context_cwd_clone ();
    allow_execution_network_proxy ();
  ]
end

module CoreSrcToolsRouter = struct
  let allow_dispatch_tool_call_with_code_mode_result () : allow_attr =
    { source = "core/src/tools/router.rs";
      header = "#[allow(dead_code)]";
      lints = ["dead_code"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn dispatch_tool_call_with_code_mode_result(" }
  let allow_dispatch_tool_call_with_state () : allow_attr =
    { source = "core/src/tools/router.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) async fn dispatch_tool_call_with_state(" }
  let allow_dispatch_tool_call_with_code_mode_result_inner () : allow_attr =
    { source = "core/src/tools/router.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "async fn dispatch_tool_call_with_code_mode_result_inner(" }
  let all = [
    allow_dispatch_tool_call_with_code_mode_result ();
    allow_dispatch_tool_call_with_state ();
    allow_dispatch_tool_call_with_code_mode_result_inner ();
  ]
end

module CoreSrcToolsSandboxing = struct
  let allow_env_for_exec_server () : allow_attr =
    { source = "core/src/tools/sandboxing.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn env_for_exec_server(" }
  let all = [
    allow_env_for_exec_server ();
  ]
end

module CoreSrcToolsSpecPlan = struct
  let allow_build_tool_router () : allow_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) fn build_tool_router(" }
  let all = [
    allow_build_tool_router ();
  ]
end

module CoreSrcUnifiedExecAsyncWatcher = struct
  let allow_exit_watcher () : allow_attr =
    { source = "core/src/unified_exec/async_watcher.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) fn exit_watcher(" }
  let allow_emit_exec_end_for_unified_exec () : allow_attr =
    { source = "core/src/unified_exec/async_watcher.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) async fn emit_exec_end_for_unified_exec(" }
  let allow_emit_failed_exec_end_for_unified_exec () : allow_attr =
    { source = "core/src/unified_exec/async_watcher.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) async fn emit_failed_exec_end_for_unified_exec(" }
  let all = [
    allow_exit_watcher ();
    allow_emit_exec_end_for_unified_exec ();
    allow_emit_failed_exec_end_for_unified_exec ();
  ]
end

module CoreSrcUnifiedExecAsyncWatcherTests = struct
  let allow_let_cwd () : allow_attr =
    { source = "core/src/unified_exec/async_watcher_tests.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "statement";
      owner = "let cwd = context.step_context.turn.cwd.clone().into();" }
  let allow_let_cwd_2 () : allow_attr =
    { source = "core/src/unified_exec/async_watcher_tests.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "statement";
      owner = "let cwd = context.step_context.turn.cwd.clone().into();" }
  let all = [
    allow_let_cwd ();
    allow_let_cwd_2 ();
  ]
end

module CoreSrcUnifiedExecModTests = struct
  let allow_let_cwd () : allow_attr =
    { source = "core/src/unified_exec/mod_tests.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "statement";
      owner = "let cwd = workdir" }
  let allow_let_cwd_2 () : allow_attr =
    { source = "core/src/unified_exec/mod_tests.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "statement";
      owner = "let cwd = turn.cwd.clone();" }
  let allow_let_cwd_3 () : allow_attr =
    { source = "core/src/unified_exec/mod_tests.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "statement";
      owner = "let cwd = turn.cwd.clone();" }
  let allow_let_cwd_4 () : allow_attr =
    { source = "core/src/unified_exec/mod_tests.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "statement";
      owner = "let cwd = turn.cwd.clone();" }
  let allow_let_cwd_5 () : allow_attr =
    { source = "core/src/unified_exec/mod_tests.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "statement";
      owner = "let cwd = turn.cwd.clone();" }
  let all = [
    allow_let_cwd ();
    allow_let_cwd_2 ();
    allow_let_cwd_3 ();
    allow_let_cwd_4 ();
    allow_let_cwd_5 ();
  ]
end

module CoreSrcUnifiedExecProcess = struct
  let allow_process_inner () : allow_attr =
    { source = "core/src/unified_exec/process.rs";
      header = "#![allow(clippy::module_inception)]";
      lints = ["clippy::module_inception"]; reason = None;
      owner_kind = "inner";
      owner = "core/src/unified_exec/process.rs" }
  let all = [
    allow_process_inner ();
  ]
end

module CoreSrcUnifiedExecProcessManager = struct
  let allow_emit_failed_initial_exec_end_if_unstored () : allow_attr =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "async fn emit_failed_initial_exec_end_if_unstored(" }
  let allow_handoff_to_exit_watcher () : allow_attr =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "fn handoff_to_exit_watcher(" }
  let allow_open_session_with_exec_env () : allow_attr =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) async fn open_session_with_exec_env(" }
  let allow_open_session_with_prepared_exec_env () : allow_attr =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) async fn open_session_with_prepared_exec_env(" }
  let all = [
    allow_emit_failed_initial_exec_end_if_unstored ();
    allow_handoff_to_exit_watcher ();
    allow_open_session_with_exec_env ();
    allow_open_session_with_prepared_exec_env ();
  ]
end

let all_attrs =
  CoreSrcToolsHandlersApplyPatch.all @ CoreSrcToolsHandlersMultiAgentsTests.all @ CoreSrcToolsNetworkApproval.all @ CoreSrcToolsRouter.all @ CoreSrcToolsSandboxing.all @ CoreSrcToolsSpecPlan.all @ CoreSrcUnifiedExecAsyncWatcher.all @ CoreSrcUnifiedExecAsyncWatcherTests.all @ CoreSrcUnifiedExecModTests.all @ CoreSrcUnifiedExecProcess.all @ CoreSrcUnifiedExecProcessManager.all
let total_lints = total_lints_of all_attrs
