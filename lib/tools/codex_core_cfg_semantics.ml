(* Completeness deepening round 24 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde layers are closed, so this
   round opens the next sibling-attribute layer --
   every #[cfg(...)] / #![cfg(...)] gate, the
   conditional-compilation surface each owning-crate
   module, fn, import, item, field and statement
   declares.  Masked census over the 18 owning crates
   (upstream 52baeae; string/comment/char-literal
   masked) finds 543 cfg attributes (514 outer + 29
   inner, 258 source files; conditions test 272,
   unix 118, windows 83, not(windows) 19,
   target_os = "macos" 15, target_os = "linux" 10,
   the rest nested all/any/not or codex_bazel;
   owners module 222, fn 120, use 48, statement 47,
   inner 29, item 26, block 20, expression 14,
   field 13, arm 3, variant 1; every attribute
   single-line at line start after indent, no inline
   remainder; 94 headers absent verbatim from prior
   body text, 449 already present in production
   bodies and re-bodied here so the layer denominator
   closes; 1 duplicate (source, header, owner)
   triple bodied as separate bindings).  This module
   bodies the core/tools + core/unified_exec share
   (121 occurrences, 65 files, 5 inner;
   owners module 60, fn 33, use 10, statement 7, inner 5, block 3, item 1, field 1, expression 1; predicate slots
   123: test 80, unix 20, target_os = "macos" 13, windows 6, target_os = "linux" 2, target_os = "windows" 2)
   semantic 1:1: each gate is a real binding
   returning its source, header verbatim (whitespace
   outside string literals collapsed), condition,
   ordered leaf predicates, top combinator, owner
   kind and owner declaration line verbatim
   (whitespace collapsed; inner gates own their
   file).  [eval] evaluates the condition under a
   caller-supplied leaf predicate, as rustc does.
   Host effects stay with the caller via [run]'s
   check callback.  ococ overlap: ococ has no
   cfg-attribute surface; registered only, no
   replacement.  allow/expect/error/instrument/
   cfg_attr attributes and private [use] imports are
   later layers, not claimed. *)

type cfg_gate = {
  source : string; header : string; condition : string;
  predicates : string list; combinator : string;
  owner_kind : string; owner : string; }
let bodied_occurrences = 121
let run ~check gate = check gate
let count_kind kind gates =
  List.length (List.filter (fun g -> g.owner_kind = kind) gates)
let count_combinator comb gates =
  List.length (List.filter (fun g -> g.combinator = comb) gates)
let has_predicate pred gate = List.mem pred gate.predicates
let count_predicate pred gates =
  List.length (List.filter (has_predicate pred) gates)
let total_predicates_of gates =
  List.fold_left (fun acc g -> acc + List.length g.predicates) 0 gates
let is_test_gate gate = has_predicate "test" gate
let is_platform_gate gate =
  List.exists
    (fun p ->
      p = "unix" || p = "windows"
      || (String.length p > 9 && String.sub p 0 9 = "target_os"))
    gate.predicates

(* cfg condition evaluation, upstream grammar: a leaf
   predicate ([test], [unix], [target_os = "macos"]) or
   [all(...)] / [any(...)] / [not(...)] over nested
   conditions.  The caller supplies leaf truth, exactly
   as rustc supplies the target/test configuration. *)
type cfg_expr =
  | Leaf of string
  | All of cfg_expr list
  | Any of cfg_expr list
  | Not of cfg_expr
let parse_condition condition =
  let n = String.length condition in
  let pos = ref 0 in
  let skip () =
    while !pos < n && condition.[!pos] = ' ' do incr pos done
  in
  let ident () =
    skip ();
    let start = !pos in
    while !pos < n
          && (match condition.[!pos] with
              | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' -> true
              | _ -> false)
    do incr pos done;
    String.sub condition start (!pos - start)
  in
  let expect c =
    skip ();
    if !pos < n && condition.[!pos] = c then incr pos
    else failwith ("cfg condition: expected " ^ String.make 1 c)
  in
  let rec expr () =
    let name = ident () in
    skip ();
    if !pos < n && condition.[!pos] = '(' then begin
      incr pos;
      let args = args () in
      expect ')';
      match name with
      | "all" -> All args
      | "any" -> Any args
      | "not" ->
        (match args with
         | [ single ] -> Not single
         | _ -> failwith "cfg condition: not takes one argument")
      | _ -> failwith ("cfg condition: unknown combinator " ^ name)
    end else if !pos < n && condition.[!pos] = '=' then begin
      incr pos; skip (); expect '"';
      let start = !pos in
      while !pos < n && condition.[!pos] <> '"' do incr pos done;
      let value = String.sub condition start (!pos - start) in
      expect '"';
      Leaf (name ^ " = \"" ^ value ^ "\"")
    end else Leaf name
  and args () =
    skip ();
    if !pos < n && condition.[!pos] = ')' then []
    else
      let first = expr () in
      skip ();
      if !pos < n && condition.[!pos] = ',' then begin
        incr pos; first :: args ()
      end else [ first ]
  in
  let parsed = expr () in
  skip ();
  if !pos <> n then failwith "cfg condition: trailing input";
  parsed
let rec eval_expr ~predicate = function
  | Leaf leaf -> predicate leaf
  | All args -> List.for_all (eval_expr ~predicate) args
  | Any args -> List.exists (eval_expr ~predicate) args
  | Not arg -> not (eval_expr ~predicate arg)
let eval ~predicate gate =
  eval_expr ~predicate (parse_condition gate.condition)
let find_owner name gates =
  List.filter
    (fun g ->
      let o = g.owner in
      let rec contains i =
        i + String.length name <= String.length o
        && (String.sub o i (String.length name) = name
            || contains (i + 1))
      in
      contains 0)
    gates

module CoreSrcToolsApprovals = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/approvals.rs";
      header = "#[cfg(all(test, unix))]";
      condition = "all(test, unix)";
      predicates = ["test"; "unix"]; combinator = "all";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsApprovalsTests = struct
  let cfg_non_utf8_cwd_preserves_approval_routing () : cfg_gate =
    { source = "core/src/tools/approvals_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn non_utf8_cwd_preserves_approval_routing(" }
  let all = [
    cfg_non_utf8_cwd_preserves_approval_routing ();
  ]
end

module CoreSrcToolsContext = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/context.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsEvents = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/events.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsExecutedToolCalls = struct
  let cfg_direct_tests () : cfg_gate =
    { source = "core/src/tools/executed_tool_calls.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod direct_tests;" }
  let all = [
    cfg_direct_tests ();
  ]
end

module CoreSrcToolsHostedSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/hosted_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsMetadataMetrics = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/metadata_metrics.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsNetworkApproval = struct
  let cfg_take_call_outcome () : cfg_gate =
    { source = "core/src/tools/network_approval.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn take_call_outcome(&self, registration_id: &str) -> Option<String> {" }
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/network_approval.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_take_call_outcome (); cfg_tests ();
  ]
end

module CoreSrcToolsOrchestrator = struct
  let cfg_sandbox_manager () : cfg_gate =
    { source = "core/src/tools/orchestrator.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let sandbox_manager = sandbox_manager.with_allowed_symlinked_codex_home(" }
  let all = [
    cfg_sandbox_manager ();
  ]
end

module CoreSrcToolsParallel = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/parallel.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_observation_tests () : cfg_gate =
    { source = "core/src/tools/parallel.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod observation_tests;" }
  let cfg_trace_tests () : cfg_gate =
    { source = "core/src/tools/parallel.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod trace_tests;" }
  let all = [
    cfg_tests (); cfg_observation_tests (); cfg_trace_tests ();
  ]
end

module CoreSrcToolsParallelTraceTests = struct
  let cfg_parallel_trace_tests_inner () : cfg_gate =
    { source = "core/src/tools/parallel_trace_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "core/src/tools/parallel_trace_tests.rs" }
  let all = [
    cfg_parallel_trace_tests_inner ();
  ]
end

module CoreSrcToolsRegistry = struct
  let cfg_from_tools () : cfg_gate =
    { source = "core/src/tools/registry.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn from_tools(tools: impl IntoIterator<Item = Arc<dyn CoreToolRuntime>>) -> Self {" }
  let cfg_empty_for_test () : cfg_gate =
    { source = "core/src/tools/registry.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn empty_for_test() -> Self {" }
  let cfg_with_handler_for_test () : cfg_gate =
    { source = "core/src/tools/registry.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn with_handler_for_test<T>(handler: Arc<T>) -> Self" }
  let cfg_tool_names_for_test () : cfg_gate =
    { source = "core/src/tools/registry.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn tool_names_for_test(&self) -> Vec<ToolName> {" }
  let cfg_tool_exposure () : cfg_gate =
    { source = "core/src/tools/registry.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn tool_exposure(&self, name: &ToolName) -> Option<ToolExposure> {" }
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/registry.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "pub(super) mod tests;" }
  let all = [
    cfg_from_tools (); cfg_empty_for_test (); cfg_with_handler_for_test ();
    cfg_tool_names_for_test (); cfg_tool_exposure (); cfg_tests ();
  ]
end

module CoreSrcToolsRouter = struct
  let cfg_turn_context () : cfg_gate =
    { source = "core/src/tools/router.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use crate::session::turn_context::TurnContext;" }
  let cfg_tool_search_handler_cache () : cfg_gate =
    { source = "core/src/tools/router.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use crate::tools::handlers::ToolSearchHandlerCache;" }
  let cfg_finalize_tool_router () : cfg_gate =
    { source = "core/src/tools/router.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use crate::tools::spec_plan::finalize_tool_router;" }
  let cfg_model_info () : cfg_gate =
    { source = "core/src/tools/router.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_protocol::openai_models::ModelInfo;" }
  let cfg_from_registry () : cfg_gate =
    { source = "core/src/tools/router.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn from_registry(" }
  let cfg_registered_tool_names_for_test () : cfg_gate =
    { source = "core/src/tools/router.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn registered_tool_names_for_test(&self) -> Vec<ToolName> {" }
  let cfg_tool_exposure_for_test () : cfg_gate =
    { source = "core/src/tools/router.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn tool_exposure_for_test(" }
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/router.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_turn_context (); cfg_tool_search_handler_cache ();
    cfg_finalize_tool_router (); cfg_model_info (); cfg_from_registry ();
    cfg_registered_tool_names_for_test (); cfg_tool_exposure_for_test ();
    cfg_tests ();
  ]
end

module CoreSrcToolsSandboxing = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/sandboxing.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsSpecPlan = struct
  let cfg_build_core_tool_registry () : cfg_gate =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn build_core_tool_registry(" }
  let cfg_append_source_tools () : cfg_gate =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn append_source_tools(" }
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "pub(super) mod tests;" }
  let all = [
    cfg_build_core_tool_registry (); cfg_append_source_tools ();
    cfg_tests ();
  ]
end

module CoreSrcToolsToolDispatchTrace = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/tool_dispatch_trace.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsUserMessaging = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/user_messaging.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsCodeModeDelegate = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/code_mode/delegate.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsCodeModeExecuteHandler = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/code_mode/execute_handler.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsCodeModeExecuteHandlerTests = struct
  let cfg_execute_handler_tests_inner () : cfg_gate =
    { source = "core/src/tools/code_mode/execute_handler_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "core/src/tools/code_mode/execute_handler_tests.rs" }
  let all = [
    cfg_execute_handler_tests_inner ();
  ]
end

module CoreSrcToolsCodeModeExecuteSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/code_mode/execute_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsCodeModeMod = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/code_mode/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsCodeModeOutput = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/code_mode/output.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsCodeModeWaitSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/code_mode/wait_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsExecutedToolCallsRequestMetadata = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsExecutedToolCallsSeenIds = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/executed_tool_calls/seen_ids.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersApplyPatch = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/apply_patch.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersApplyPatchSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/apply_patch_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersDynamic = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/dynamic.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersExtensionTools = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/extension_tools.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersListAvailablePluginsToInstall = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersListAvailablePluginsToInstallSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/list_available_plugins_to_install_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersMcp = struct
  let cfg_impl_mcp_handler () : cfg_gate =
    { source = "core/src/tools/handlers/mcp.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "item";
      owner = "impl McpHandler {" }
  let cfg_search_tests () : cfg_gate =
    { source = "core/src/tools/handlers/mcp.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod search_tests;" }
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/mcp.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_impl_mcp_handler (); cfg_search_tests (); cfg_tests ();
  ]
end

module CoreSrcToolsHandlersMcpResource = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersMcpResourceSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/mcp_resource_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersMod = struct
  let cfg_permission_preapproval_tests () : cfg_gate =
    { source = "core/src/tools/handlers/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod permission_preapproval_tests;" }
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_permission_preapproval_tests (); cfg_tests ();
  ]
end

module CoreSrcToolsHandlersMultiAgents = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/multi_agents.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/multi_agents_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersRequestPluginInstall = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/request_plugin_install.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersRequestPluginInstallSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/request_plugin_install_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersRequestUserInput = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/request_user_input.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersRequestUserInputSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/request_user_input_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersShellSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/shell_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersTestSyncSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/test_sync_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersToolSearch = struct
  let cfg_index_tests () : cfg_gate =
    { source = "core/src/tools/handlers/tool_search.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod index_tests;" }
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/tool_search.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_index_tests (); cfg_tests ();
  ]
end

module CoreSrcToolsHandlersToolSearchIndexTests = struct
  let cfg_tool_search_index_tests_inner () : cfg_gate =
    { source = "core/src/tools/handlers/tool_search_index_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "core/src/tools/handlers/tool_search_index_tests.rs" }
  let all = [
    cfg_tool_search_index_tests_inner ();
  ]
end

module CoreSrcToolsHandlersToolSearchSpec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/tool_search_spec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersUnifiedExec = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsHandlersUnifiedExecTests = struct
  let cfg_environment () : cfg_gate =
    { source = "core/src/tools/handlers/unified_exec_tests.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "use";
      owner = "use codex_exec_server::Environment;" }
  let cfg_test_get_command_keeps_path_prepends_after_login_startup () : cfg_gate =
    { source = "core/src/tools/handlers/unified_exec_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn test_get_command_keeps_path_prepends_after_login_startup() -> anyhow::Result<()> {" }
  let cfg_test_get_command_runs_login_shell_when_path_is_readonly () : cfg_gate =
    { source = "core/src/tools/handlers/unified_exec_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn test_get_command_runs_login_shell_when_path_is_readonly() -> anyhow::Result<()> {" }
  let cfg_exec_command_reuses_foreign_windows_grant () : cfg_gate =
    { source = "core/src/tools/handlers/unified_exec_tests.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "fn";
      owner = "async fn exec_command_reuses_foreign_windows_grant() {" }
  let all = [
    cfg_environment ();
    cfg_test_get_command_keeps_path_prepends_after_login_startup ();
    cfg_test_get_command_runs_login_shell_when_path_is_readonly ();
    cfg_exec_command_reuses_foreign_windows_grant ();
  ]
end

module CoreSrcToolsHandlersViewImage = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/handlers/view_image.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsRuntimesApplyPatch = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/runtimes/apply_patch.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcToolsRuntimesMod = struct
  let cfg_install_context () : cfg_gate =
    { source = "core/src/tools/runtimes/mod.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_install_context::InstallContext;" }
  let cfg_codex_proxy_git_ssh_command_marker () : cfg_gate =
    { source = "core/src/tools/runtimes/mod.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_network_proxy::CODEX_PROXY_GIT_SSH_COMMAND_MARKER;" }
  let cfg_proxy_git_ssh_command_env_key () : cfg_gate =
    { source = "core/src/tools/runtimes/mod.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_network_proxy::PROXY_GIT_SSH_COMMAND_ENV_KEY;" }
  let cfg_prepend_path_entry () : cfg_gate =
    { source = "core/src/tools/runtimes/mod.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn prepend_path_entry(env: &mut HashMap<String, String>, path_entry: &str) -> Option<String> {" }
  let cfg_prepend () : cfg_gate =
    { source = "core/src/tools/runtimes/mod.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn prepend(&mut self, env: &mut HashMap<String, String>, path_entry: &Path) {" }
  let cfg_apply_package_path_prepend () : cfg_gate =
    { source = "core/src/tools/runtimes/mod.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn apply_package_path_prepend(" }
  let cfg_build_codex_proxy_git_ssh_command_exports () : cfg_gate =
    { source = "core/src/tools/runtimes/mod.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn build_codex_proxy_git_ssh_command_exports() -> (String, String) {" }
  let cfg_build_codex_proxy_git_ssh_command_exports_2 () : cfg_gate =
    { source = "core/src/tools/runtimes/mod.rs";
      header = "#[cfg(not(target_os = \"macos\"))]";
      condition = "not(target_os = \"macos\")";
      predicates = ["target_os = \"macos\""]; combinator = "not";
      owner_kind = "fn";
      owner = "fn build_codex_proxy_git_ssh_command_exports() -> (String, String) {" }
  let cfg_prepare_powershell_command_tests () : cfg_gate =
    { source = "core/src/tools/runtimes/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod prepare_powershell_command_tests {" }
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/runtimes/mod.rs";
      header = "#[cfg(all(test, unix))]";
      condition = "all(test, unix)";
      predicates = ["test"; "unix"]; combinator = "all";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_install_context (); cfg_codex_proxy_git_ssh_command_marker ();
    cfg_proxy_git_ssh_command_env_key (); cfg_prepend_path_entry ();
    cfg_prepend (); cfg_apply_package_path_prepend ();
    cfg_build_codex_proxy_git_ssh_command_exports ();
    cfg_build_codex_proxy_git_ssh_command_exports_2 ();
    cfg_prepare_powershell_command_tests (); cfg_tests ();
  ]
end

module CoreSrcToolsRuntimesModTests = struct
  let cfg_codex_proxy_git_ssh_command_marker () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_network_proxy::CODEX_PROXY_GIT_SSH_COMMAND_MARKER;" }
  let cfg_proxy_git_ssh_command_env_key () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_network_proxy::PROXY_GIT_SSH_COMMAND_ENV_KEY;" }
  let cfg_capture_preserves_the_proxy_environment_bound_by_build_exec_request () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn capture_preserves_the_proxy_environment_bound_by_build_exec_request() -> anyhow::Result<()>" }
  let cfg_assert_eq_exec_request () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "statement";
      owner = "assert_eq!(exec_request.env().get(PROXY_GIT_SSH_COMMAND_ENV_KEY), None);" }
  let cfg_runtime_path_prepends_records_runtime_path_prepend () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn runtime_path_prepends_records_runtime_path_prepend() {" }
  let cfg_runtime_path_prepends_drops_empty_path_entries () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn runtime_path_prepends_drops_empty_path_entries() {" }
  let cfg_runtime_path_prepends_ignores_empty_path_entry () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn runtime_path_prepends_ignores_empty_path_entry() {" }
  let cfg_target_os_macos_block () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_maybe_wrap_shell_lc_with_snapshot_refreshes_codex_proxy_git_ssh_command () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn maybe_wrap_shell_lc_with_snapshot_refreshes_codex_proxy_git_ssh_command() {" }
  let cfg_maybe_wrap_shell_lc_with_snapshot_restores_custom_git_ssh_command () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn maybe_wrap_shell_lc_with_snapshot_restores_custom_git_ssh_command() {" }
  let cfg_maybe_wrap_shell_lc_with_snapshot_clears_stale_codex_git_ssh_command_without_live_command () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(target_os = \"macos\")]";
      condition = "target_os = \"macos\"";
      predicates = ["target_os = \"macos\""]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn maybe_wrap_shell_lc_with_snapshot_clears_stale_codex_git_ssh_command_without_live_command() {" }
  let cfg_maybe_wrap_shell_lc_with_snapshot_preserves_package_path_prepend () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn maybe_wrap_shell_lc_with_snapshot_preserves_package_path_prepend() -> anyhow::Result<()> {" }
  let cfg_maybe_wrap_shell_lc_with_snapshot_applies_runtime_path_prepend_after_explicit_path_override () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn maybe_wrap_shell_lc_with_snapshot_applies_runtime_path_prepend_after_explicit_path_override()" }
  let cfg_run_snapshot_path_probe_with_runtime_path_prepend () : cfg_gate =
    { source = "core/src/tools/runtimes/mod_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn run_snapshot_path_probe_with_runtime_path_prepend(" }
  let all = [
    cfg_codex_proxy_git_ssh_command_marker ();
    cfg_proxy_git_ssh_command_env_key ();
    cfg_capture_preserves_the_proxy_environment_bound_by_build_exec_request ();
    cfg_assert_eq_exec_request ();
    cfg_runtime_path_prepends_records_runtime_path_prepend ();
    cfg_runtime_path_prepends_drops_empty_path_entries ();
    cfg_runtime_path_prepends_ignores_empty_path_entry ();
    cfg_target_os_macos_block ();
    cfg_maybe_wrap_shell_lc_with_snapshot_refreshes_codex_proxy_git_ssh_command ();
    cfg_maybe_wrap_shell_lc_with_snapshot_restores_custom_git_ssh_command ();
    cfg_maybe_wrap_shell_lc_with_snapshot_clears_stale_codex_git_ssh_command_without_live_command ();
    cfg_maybe_wrap_shell_lc_with_snapshot_preserves_package_path_prepend ();
    cfg_maybe_wrap_shell_lc_with_snapshot_applies_runtime_path_prepend_after_explicit_path_override ();
    cfg_run_snapshot_path_probe_with_runtime_path_prepend ();
  ]
end

module CoreSrcToolsRuntimesUnifiedExec = struct
  let cfg_runtime_path_prepends () : cfg_gate =
    { source = "core/src/tools/runtimes/unified_exec.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let runtime_path_prepends = {" }
  let cfg_runtime_path_prepends_2 () : cfg_gate =
    { source = "core/src/tools/runtimes/unified_exec.rs";
      header = "#[cfg(not(unix))]";
      condition = "not(unix)";
      predicates = ["unix"]; combinator = "not";
      owner_kind = "statement";
      owner = "let runtime_path_prepends = RuntimePathPrepends::default();" }
  let cfg_tests () : cfg_gate =
    { source = "core/src/tools/runtimes/unified_exec.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_runtime_path_prepends (); cfg_runtime_path_prepends_2 ();
    cfg_tests ();
  ]
end

module CoreSrcUnifiedExecAsyncWatcher = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/unified_exec/async_watcher.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcUnifiedExecAsyncWatcherTests = struct
  let cfg_tty () : cfg_gate =
    { source = "core/src/unified_exec/async_watcher_tests.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "field";
      owner = "tty: false," }
  let all = [
    cfg_tty ();
  ]
end

module CoreSrcUnifiedExecMod = struct
  let cfg_process_tests () : cfg_gate =
    { source = "core/src/unified_exec/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod process_tests;" }
  let cfg_tests () : cfg_gate =
    { source = "core/src/unified_exec/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let cfg_tests_2 () : cfg_gate =
    { source = "core/src/unified_exec/mod.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_process_tests (); cfg_tests (); cfg_tests_2 ();
  ]
end

module CoreSrcUnifiedExecModTests = struct
  let cfg_dir () : cfg_gate =
    { source = "core/src/unified_exec/mod_tests.rs";
      header = "#[cfg(target_os = \"linux\")]";
      condition = "target_os = \"linux\"";
      predicates = ["target_os = \"linux\""]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let dir = tempfile::tempdir()?;" }
  let cfg_request () : cfg_gate =
    { source = "core/src/unified_exec/mod_tests.rs";
      header = "#[cfg(target_os = \"linux\")]";
      condition = "target_os = \"linux\"";
      predicates = ["target_os = \"linux\""]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let request = if tty {" }
  let all = [
    cfg_dir (); cfg_request ();
  ]
end

module CoreSrcUnifiedExecOneshot = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/unified_exec/oneshot.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CoreSrcUnifiedExecOneshotTests = struct
  let cfg_oneshot_tests_inner () : cfg_gate =
    { source = "core/src/unified_exec/oneshot_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "core/src/unified_exec/oneshot_tests.rs" }
  let all = [
    cfg_oneshot_tests_inner ();
  ]
end

module CoreSrcUnifiedExecProcessManager = struct
  let cfg_target_os_windows_block () : cfg_gate =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[cfg(target_os = \"windows\")]";
      condition = "target_os = \"windows\"";
      predicates = ["target_os = \"windows\""]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_not_target_os_windows_block () : cfg_gate =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[cfg(not(target_os = \"windows\"))]";
      condition = "not(target_os = \"windows\")";
      predicates = ["target_os = \"windows\""]; combinator = "not";
      owner_kind = "block";
      owner = "{" }
  let cfg_env_retain () : cfg_gate =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "env.retain(|name, _| !name.eq_ignore_ascii_case(CODEX_THREAD_ID_ENV_VAR));" }
  let cfg_tests () : cfg_gate =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_target_os_windows_block (); cfg_not_target_os_windows_block ();
    cfg_env_retain (); cfg_tests ();
  ]
end

module CoreSrcUnifiedExecProcessManagerTests = struct
  let cfg_initial_exec_yield_time_uses_windows_floor () : cfg_gate =
    { source = "core/src/unified_exec/process_manager_tests.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn initial_exec_yield_time_uses_windows_floor() {" }
  let cfg_initial_exec_yield_time_has_no_platform_floor () : cfg_gate =
    { source = "core/src/unified_exec/process_manager_tests.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "fn";
      owner = "fn initial_exec_yield_time_has_no_platform_floor() {" }
  let cfg_pruning_does_not_evict_live_process_while_exited_process_is_finalizing () : cfg_gate =
    { source = "core/src/unified_exec/process_manager_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn pruning_does_not_evict_live_process_while_exited_process_is_finalizing() {" }
  let all = [
    cfg_initial_exec_yield_time_uses_windows_floor ();
    cfg_initial_exec_yield_time_has_no_platform_floor ();
    cfg_pruning_does_not_evict_live_process_while_exited_process_is_finalizing ();
  ]
end

module CoreSrcUnifiedExecProcessTests = struct
  let cfg_process_tests_inner () : cfg_gate =
    { source = "core/src/unified_exec/process_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "core/src/unified_exec/process_tests.rs" }
  let all = [
    cfg_process_tests_inner ();
  ]
end

module CoreSrcUnifiedExecShellSnapshot = struct
  let cfg_if_let () : cfg_gate =
    { source = "core/src/unified_exec/shell_snapshot.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "expression";
      owner = "if let Some(path) = environment.shell_environment_policy().r#set.get(\"PATH\") {" }
  let all = [
    cfg_if_let ();
  ]
end

module CoreSrcUnifiedExecStdinApproval = struct
  let cfg_tests () : cfg_gate =
    { source = "core/src/unified_exec/stdin_approval.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

let all_gates =
  CoreSrcToolsApprovals.all @ CoreSrcToolsApprovalsTests.all @ CoreSrcToolsContext.all @ CoreSrcToolsEvents.all @ CoreSrcToolsExecutedToolCalls.all @ CoreSrcToolsHostedSpec.all @ CoreSrcToolsMetadataMetrics.all @ CoreSrcToolsNetworkApproval.all @ CoreSrcToolsOrchestrator.all @ CoreSrcToolsParallel.all @ CoreSrcToolsParallelTraceTests.all @ CoreSrcToolsRegistry.all @ CoreSrcToolsRouter.all @ CoreSrcToolsSandboxing.all @ CoreSrcToolsSpecPlan.all @ CoreSrcToolsToolDispatchTrace.all @ CoreSrcToolsUserMessaging.all @ CoreSrcToolsCodeModeDelegate.all @ CoreSrcToolsCodeModeExecuteHandler.all @ CoreSrcToolsCodeModeExecuteHandlerTests.all @ CoreSrcToolsCodeModeExecuteSpec.all @ CoreSrcToolsCodeModeMod.all @ CoreSrcToolsCodeModeOutput.all @ CoreSrcToolsCodeModeWaitSpec.all @ CoreSrcToolsExecutedToolCallsRequestMetadata.all @ CoreSrcToolsExecutedToolCallsSeenIds.all @ CoreSrcToolsHandlersApplyPatch.all @ CoreSrcToolsHandlersApplyPatchSpec.all @ CoreSrcToolsHandlersDynamic.all @ CoreSrcToolsHandlersExtensionTools.all @ CoreSrcToolsHandlersListAvailablePluginsToInstall.all @ CoreSrcToolsHandlersListAvailablePluginsToInstallSpec.all @ CoreSrcToolsHandlersMcp.all @ CoreSrcToolsHandlersMcpResource.all @ CoreSrcToolsHandlersMcpResourceSpec.all @ CoreSrcToolsHandlersMod.all @ CoreSrcToolsHandlersMultiAgents.all @ CoreSrcToolsHandlersMultiAgentsSpec.all @ CoreSrcToolsHandlersRequestPluginInstall.all @ CoreSrcToolsHandlersRequestPluginInstallSpec.all @ CoreSrcToolsHandlersRequestUserInput.all @ CoreSrcToolsHandlersRequestUserInputSpec.all @ CoreSrcToolsHandlersShellSpec.all @ CoreSrcToolsHandlersTestSyncSpec.all @ CoreSrcToolsHandlersToolSearch.all @ CoreSrcToolsHandlersToolSearchIndexTests.all @ CoreSrcToolsHandlersToolSearchSpec.all @ CoreSrcToolsHandlersUnifiedExec.all @ CoreSrcToolsHandlersUnifiedExecTests.all @ CoreSrcToolsHandlersViewImage.all @ CoreSrcToolsRuntimesApplyPatch.all @ CoreSrcToolsRuntimesMod.all @ CoreSrcToolsRuntimesModTests.all @ CoreSrcToolsRuntimesUnifiedExec.all @ CoreSrcUnifiedExecAsyncWatcher.all @ CoreSrcUnifiedExecAsyncWatcherTests.all @ CoreSrcUnifiedExecMod.all @ CoreSrcUnifiedExecModTests.all @ CoreSrcUnifiedExecOneshot.all @ CoreSrcUnifiedExecOneshotTests.all @ CoreSrcUnifiedExecProcessManager.all @ CoreSrcUnifiedExecProcessManagerTests.all @ CoreSrcUnifiedExecProcessTests.all @ CoreSrcUnifiedExecShellSnapshot.all @ CoreSrcUnifiedExecStdinApproval.all
let total_predicates = total_predicates_of all_gates
